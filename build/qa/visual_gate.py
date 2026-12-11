#!/usr/bin/env python3
"""VIS-1TO1 visual gate: odiff pixel-diff + parity composite, NOREF=FAIL.

Implements gap_solutions_oracle_visual.md §2 BUILD spec + visual_pilot10_prep.md
§3 pilot-10 + PLAN.md §4 (starter floor 0.85, NOREF=FAIL, no row regressing
>0.02). ONE scorer of record: this wrapper composes odiff (vendored binary,
/tmp/opencode/bin/odiff 4.5.1, MIT) with build/qa/parity_score.py's composite
(hist 0.40 + corr 0.35 + MAD 0.15 + brightness 0.10 at 320x180, plus optional
--mask-out rects). No duplicate scorer is introduced.

Exit codes:
  0  every manifest row PASS (or --self-test PASS)
  1  a scored row FAILed its floor (below floor / odiff diff% above ceiling)
  2  NOREF / missing capture / missing reference / missing binary /
     unmapped row  (FAIL loudly, never skip)

Usage:
  python3 build/qa/visual_gate.py --self-test
  python3 build/qa/visual_gate.py --manifest build/qa/visual_gate_manifest.json \
      --capture-dir build/qa/p5_pilot [--record] [--json out.json]
  python3 build/qa/visual_gate.py --manifest build/qa/visual_gate_manifest.json \
      --capture-dir build/qa/e2e_parity --diagnostic [--json out.json]
  # Dir-pair mode (pilot capture dir vs UE reference dir, stem-matched):
  python3 build/qa/visual_gate.py --capture-dir build/qa/p5_pilot \
      --ref-dir docs/reference/clip_20261203_steam_full/clean \
      [--mask-dir <dir of <stem>.mask.json {"rects":[[x0,y0,x1,y1],...]}>] \
      [--floor 0.85] [--json out.json] [--contact-sheet sheet.html]

Dir-pair defaults: per-row floor is the STARTER floor 0.85 (v1 board),
marked PROVISIONAL in every output until Lane-O stamps replace it; pilot
captures must be taken at the authored FOV 54.54 deg (P5 rig
SHIPPED_FOV, build/qa/capture_p5_ui.gd:46; the e2e-parity rig uses
68/58 deg and is diagnostic only). Scores JSON defaults to
docs/reports/logs/visual_gate_last.json and the contact sheet to
docs/reports/logs/visual_gate_contact_sheet.html (both gitignored via
.gitignore `docs/reports/logs/*`). odiff CLI probed live this lane
(odiff 4.5.1): `--parsable-stdout` prints `<diffCount>;<diffPct>` (bare
`0` when identical), `-t` threshold, `-i x1:y1-x2:y2,...` ignore
regions (the ONLY mask input; there is no mask-image input), exit
0 identical / 21 layout (--fail-on-layout) / 22 pixel-diff. A capture
stem with no reference file is NOREF (exit 2), never skipped.

--self-test is the runner/ratchet-bound form (deterministic on a fresh
checkout: synthesises its own captures from tracked refs, needs only
ffmpeg + the odiff binary). Full scoring needs the capture dir to exist;
missing captures are NOREF (exit 2), never a silent pass. --diagnostic
scores whatever captures exist and reports verdicts without claiming the
gate green (exit still reflects failures; NOREF rows that have no capture
on disk are reported as NOREF-DIAG, not PASS).
"""

from __future__ import annotations

import argparse
import html
import json
import math
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "build" / "qa"))

import parity_score  # noqa: E402

REF_DIR = ROOT / "docs" / "reference" / "clip_20261203_steam_full" / "clean"
DEFAULT_MANIFEST = ROOT / "build" / "qa" / "visual_gate_manifest.json"
ODIFF_CANDIDATES = [
    Path("/tmp/opencode/bin/odiff"),
    ROOT / "tools" / "bin" / "odiff",
    ROOT / "tools" / "bin" / "odiff" / "odiff",
]
ODIFF_THRESHOLD = 0.1  # odiff default YIQ threshold; pinned so numbers compare
STARTER_FLOOR = 0.85  # v1 board starter composite floor (PLAN.md §4)
FLOOR_STATUS = (
    "PROVISIONAL starter floor 0.85 (v1 board) - Lane-O stamps pending; "
    "do not ratchet from mixed-age captures (audit_visual.md A7-61..70)"
)
AUTHORED_FOV_DEG = 54.54  # authored pilot-capture FOV (P5 SHIPPED_FOV)
IMAGE_EXTS = {".png", ".jpg", ".jpeg"}
DEFAULT_DIRPAIR_JSON = ROOT / "docs" / "reports" / "logs" / "visual_gate_last.json"
DEFAULT_DIRPAIR_SHEET = (
    ROOT / "docs" / "reports" / "logs" / "visual_gate_contact_sheet.html"
)


def find_odiff() -> Path | None:
    for cand in ODIFF_CANDIDATES:
        if cand.is_file() and cand.name == "odiff":
            # tools/bin/odiff may be a dir in some layouts; only files count
            return cand
    found = shutil.which("odiff")
    return Path(found) if found else None


def odiff_version(odiff: Path) -> str:
    try:
        out = subprocess.run(
            [str(odiff), "--version"], capture_output=True, text=True, timeout=30
        )
        return (out.stdout or out.stderr or "").strip().splitlines()[0]
    except (OSError, subprocess.TimeoutExpired, IndexError):
        return "unknown"


def probe_size(path: Path) -> tuple[int, int] | None:
    out = subprocess.run(
        [
            "ffprobe",
            "-v",
            "error",
            "-select_streams",
            "v:0",
            "-show_entries",
            "stream=width,height",
            "-of",
            "csv=p=0",
            str(path),
        ],
        capture_output=True,
        text=True,
        timeout=60,
    )
    if out.returncode != 0:
        return None
    try:
        w, h = out.stdout.strip().split(",")[:2]
        return int(w), int(h)
    except (ValueError, IndexError):
        return None


def resize_to(src: Path, dst: Path, size: tuple[int, int]) -> None:
    subprocess.run(
        [
            "ffmpeg",
            "-v",
            "error",
            "-y",
            "-i",
            str(src),
            "-vf",
            f"scale={size[0]}:{size[1]}:flags=lanczos",
            str(dst),
        ],
        check=True,
        capture_output=True,
        timeout=180,
    )


def run_odiff(
    odiff: Path,
    ref: Path,
    cap: Path,
    mask_rects_norm: list[tuple[float, float, float, float]],
    cap_size: tuple[int, int],
) -> dict:
    """odiff at the capture's native resolution. Returns diff_count/pct.

    odiff compares at native pixel size; a 720p capture vs a 1080p ref
    would be a layout diff (exit 21 semantics), so the REFERENCE is
    resized to the capture size (captures are never upscaled). Mask rects
    (normalised 0..1) map to odiff ignoreRegions in capture pixels.
    """
    ref_size = probe_size(ref)
    with tempfile.TemporaryDirectory(prefix="visgate-odiff-") as td:
        ref_at_cap = Path(td) / "ref_at_cap.png"
        if ref_size == cap_size:
            ref_cmp = ref
        else:
            resize_to(ref, ref_at_cap, cap_size)
            ref_cmp = ref_at_cap
        cmd = [str(odiff), "--parsable-stdout", "-t", str(ODIFF_THRESHOLD)]
        if mask_rects_norm:
            w, h = cap_size
            regions = ",".join(
                f"{int(x0 * w)}:{int(y0 * h)}-{int(x1 * w)}:{int(y1 * h)}"
                for (x0, y0, x1, y1) in mask_rects_norm
            )
            cmd += ["-i", regions]
        cmd += [str(ref_cmp), str(cap)]
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    # Parsable format: "<diffCount>;<diffPercentage>" on stdout; odiff prints
    # a bare "0" when images are identical (verified live: same-file run).
    line = (out.stdout or "").strip().splitlines()
    diff_count, diff_pct = None, None
    if line and ";" in line[0]:
        a, b = line[0].split(";", 1)
        try:
            diff_count, diff_pct = int(a), float(b)
        except ValueError:
            diff_count, diff_pct = None, None
    elif line:
        try:
            diff_count, diff_pct = int(line[0].strip()), 0.0
        except ValueError:
            diff_count, diff_pct = None, None
    if diff_pct is None:
        raise RuntimeError(
            f"odiff unparsable output rc={out.returncode} stdout={out.stdout[:200]!r} "
            f"stderr={out.stderr[:200]!r}"
        )
    return {"diff_count": diff_count, "diff_pct": round(diff_pct, 4)}


def load_manifest(path: Path) -> dict:
    data = json.loads(path.read_text(encoding="utf-8"))
    if data.get("schema") != "tat2.visual_gate_manifest/1":
        raise ValueError(f"{path}: bad schema {data.get('schema')!r}")
    rows = data.get("rows")
    if not isinstance(rows, list) or not rows:
        raise ValueError(f"{path}: manifest has no rows")
    seen = set()
    for r in rows:
        shot = r.get("shot")
        if not shot or shot in seen:
            raise ValueError(f"{path}: duplicate/missing shot {shot!r}")
        seen.add(shot)
        if "floor_composite" not in r or "floor_corr" not in r:
            raise ValueError(f"{path}: row {shot} missing floors")
    return data


def score_row(
    row: dict, capture: Path | None, odiff: Path, cap_size: tuple[int, int]
) -> dict:
    """Score one manifest row. NOREF/missing => verdict NOREF (FAIL)."""
    shot = row["shot"]
    ref_name = row.get("reference")
    rec: dict = {
        "shot": shot,
        "reference": ref_name,
        "capture": str(capture) if capture else None,
        "floor_composite": row["floor_composite"],
        "floor_corr": row["floor_corr"],
        "floor_odiff_pct_max": row.get("floor_odiff_pct_max"),
        "masks": row.get("masks", []),
    }
    if not ref_name:
        rec.update(verdict="NOREF", reason="no reference declared (capture UE first)")
        return rec
    ref = ROOT / ref_name if not Path(ref_name).is_absolute() else Path(ref_name)
    if not ref.is_file():
        rec.update(verdict="NOREF", reason=f"reference file missing: {ref_name}")
        return rec
    if capture is None or not capture.is_file():
        rec.update(verdict="NOREF", reason="capture missing on disk")
        return rec
    mask_rects = (
        parity_score.parse_mask_out(row["mask_out"]) if row.get("mask_out") else []
    )
    comp = parity_score.score(capture, ref, (320, 180), mask_rects or None)
    od = run_odiff(odiff, ref, capture, mask_rects, cap_size)
    rec.update(
        composite=comp["score"],
        hist=comp["hist_intersection"],
        corr=comp["structure_corr"],
        mad=comp["mean_abs_diff"],
        luma_capture=comp["capture_luma_mean"],
        luma_reference=comp["reference_luma_mean"],
        odiff_diff_count=od["diff_count"],
        odiff_diff_pct=od["diff_pct"],
        odiff_threshold=ODIFF_THRESHOLD,
    )
    fails = []
    if comp["score"] < row["floor_composite"]:
        fails.append(f"composite {comp['score']:.3f} < floor {row['floor_composite']}")
    if comp["structure_corr"] < row["floor_corr"]:
        fails.append(f"corr {comp['structure_corr']:.3f} < floor {row['floor_corr']}")
    ceil = row.get("floor_odiff_pct_max")
    if ceil is not None and od["diff_pct"] > ceil:
        fails.append(f"odiff {od['diff_pct']:.2f}% > ceiling {ceil}%")
    if fails:
        rec.update(verdict="FAIL", reason="; ".join(fails))
    else:
        rec.update(verdict="PASS", reason="all floors met")
    return rec


def locate_capture(row: dict, capture_dir: Path) -> Path | None:
    """Find the capture file for a manifest row inside capture_dir.

    Row may pin an exact glob (capture_glob) or a bare shot name
    (PARITY pattern parity_<shot>.png, P5 pattern <shot>_*.png preferring
    the largest resolution). Missing => NOREF (caller decides diag vs gate).
    """
    glob = row.get("capture_glob")
    if glob:
        hits = sorted(capture_dir.glob(glob))
        return hits[-1] if hits else None
    shot = row["shot"]
    exact = capture_dir / f"parity_{shot}.png"
    if exact.is_file():
        return exact
    hits = sorted(capture_dir.glob(f"{shot}_*.png"))
    if not hits:
        hits = sorted(capture_dir.glob(f"*{shot}*.png"))
    return hits[-1] if hits else None


def run_gate(
    manifest_path: Path, capture_dir: Path, diagnostic: bool, record: bool
) -> dict:
    odiff = find_odiff()
    if odiff is None:
        print(
            "VISUAL_GATE FAIL: odiff binary not found "
            "(expected /tmp/opencode/bin/odiff; see gap_solutions_oracle_visual.md §2)",
            file=sys.stderr,
        )
        return 2
    manifest = load_manifest(manifest_path)
    results: list[dict] = []
    noref = fail = passed = 0
    for row in manifest["rows"]:
        cap = locate_capture(row, capture_dir)
        cap_size = probe_size(cap) if cap else None
        if cap is None or cap_size is None:
            rec = {
                "shot": row["shot"],
                "reference": row.get("reference"),
                "capture": None,
                "verdict": "NOREF",
                "reason": f"no capture for shot in {capture_dir} (fresh capture required)",
                "floor_composite": row["floor_composite"],
                "floor_corr": row["floor_corr"],
                "floor_odiff_pct_max": row.get("floor_odiff_pct_max"),
                "masks": row.get("masks", []),
            }
        else:
            try:
                rec = score_row(row, cap, odiff, cap_size)
            except (RuntimeError, ValueError, subprocess.SubprocessError) as exc:
                rec = {
                    "shot": row["shot"],
                    "reference": row.get("reference"),
                    "capture": str(cap),
                    "verdict": "FAIL",
                    "reason": f"scoring error: {exc}",
                    "floor_composite": row["floor_composite"],
                    "floor_corr": row["floor_corr"],
                    "floor_odiff_pct_max": row.get("floor_odiff_pct_max"),
                    "masks": row.get("masks", []),
                }
        results.append(rec)
        v = rec["verdict"]
        if v == "PASS":
            passed += 1
        elif v == "NOREF":
            noref += 1
        else:
            fail += 1
        comp_s = f"{rec['composite']:.3f}" if "composite" in rec else "n/a"
        od_s = f"{rec['odiff_diff_pct']:.2f}%" if "odiff_diff_pct" in rec else "n/a"
        print(
            f"VISUAL_GATE_ROW shot={rec['shot']} verdict={v} composite={comp_s} "
            f"odiff_pct={od_s} floor={row['floor_composite']} ref={row.get('reference')} "
            f"reason={rec.get('reason', '')}"
        )
    print(
        f"VISUAL_GATE_SUMMARY pass={passed} fail={fail} noref={noref} "
        f"rows={len(results)} diagnostic={int(diagnostic)} odiff={odiff_version(odiff)}"
    )
    payload = {
        "schema": "tat2.visual_gate/1",
        "manifest": str(manifest_path),
        "capture_dir": str(capture_dir),
        "diagnostic": diagnostic,
        "floor_status": FLOOR_STATUS,
        "authored_fov_deg": AUTHORED_FOV_DEG,
        "odiff_version": odiff_version(odiff),
        "pass": passed,
        "fail": fail,
        "noref": noref,
        "rows": results,
    }
    for r in results:
        r.setdefault("floor_status", FLOOR_STATUS)
    if record:
        out = ROOT / "docs" / "reports" / "logs" / "visual_gate_last.json"
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
        print(f"VISUAL_GATE recorded={out}")
    # Persist alongside captures for the ratchet log binding when asked via --json.
    return payload


def find_ref(ref_dir: Path, stem: str) -> Path | None:
    """Reference file for a capture stem: exact stem first, then the
    single file whose name starts with `<stem>_` (KF###_... pattern)."""
    for ext in (".png", ".jpg", ".jpeg"):
        hit = ref_dir / f"{stem}{ext}"
        if hit.is_file():
            return hit
    hits = sorted(
        p
        for p in ref_dir.iterdir()
        if p.is_file()
        and p.suffix.lower() in IMAGE_EXTS
        and p.name.startswith(f"{stem}_")
    )
    return hits[0] if hits else None


def load_mask_rects(
    mask_dir: Path | None, stem: str
) -> list[tuple[float, float, float, float]]:
    """Per-stem mask rects from `<stem>.mask.json` {"rects": [[x0,y0,x1,y1],...]}.

    Normalised 0..1, validated fail-closed via parity_score.parse_mask_out
    round-trip (bounds + ordering); malformed masks raise, never scored on.
    """
    if mask_dir is None:
        return []
    spec_file = mask_dir / f"{stem}.mask.json"
    if not spec_file.is_file():
        return []
    data = json.loads(spec_file.read_text(encoding="utf-8"))
    rects = data.get("rects")
    if not isinstance(rects, list):
        raise ValueError(f"{spec_file}: 'rects' must be a list")
    parts = []
    for r in rects:
        if not (isinstance(r, list) and len(r) == 4):
            raise ValueError(f"{spec_file}: bad rect {r!r}")
        parts.append(f"{r[0]}:{r[1]}-{r[2]}:{r[3]}")
    return parity_score.parse_mask_out(",".join(parts))


def write_png(path: Path, w: int, h: int, rgb: bytes) -> None:
    """Minimal dependency-free PNG writer (filter-0 rows) for self-test synth."""

    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    raw = b"".join(b"\x00" + rgb[y * w * 3 : (y + 1) * w * 3] for y in range(h))
    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw))
        + chunk(b"IEND", b"")
    )
    path.write_bytes(png)


def synth_pair(td: Path, name: str, kind: str) -> tuple[Path, Path]:
    """Synthetic (ref, capture) PNG pair in td. kind: same|diff|noref.

    'diff' flips half the capture to black (odiff ~50%, composite < floor).
    'noref' writes only the capture; the caller scores it against a
    reference stem that does not exist.
    """
    w, h = 160, 90
    grad_ba = bytearray()
    for y in range(h):
        for x in range(w):
            grad_ba.extend((x * 255 // w, y * 255 // h, (x + y) * 255 // (w + h)))
    grad = bytes(grad_ba)
    # Dir-pair mode matches captures to references by stem (see
    # dirpair_rows/find_ref), so the synthetic capture must carry the
    # reference's stem, not a cap_-prefixed one — otherwise every case
    # NOREFs and the exit-code checks pass vacuously on NOREF class.
    ref = td / f"{name}.png"
    cap_dir = td / f".synth_cap_{name}"
    cap_dir.mkdir()
    cap = cap_dir / f"{name}.png"
    write_png(ref, w, h, grad)
    if kind == "diff":
        mod = bytearray(grad)
        for y in range(h):
            for x in range(w // 2):
                i = (y * w + x) * 3
                mod[i : i + 3] = b"\x00\x00\x00"
        write_png(cap, w, h, bytes(mod))
    else:
        write_png(cap, w, h, grad)
    return ref, cap


def dirpair_rows(
    capture_dir: Path,
    ref_dir: Path,
    mask_dir: Path | None,
    floor: float,
    odiff: Path,
) -> tuple[list[dict], dict]:
    """Stem-major dir-pair scoring. Returns (rows, extra-file inventory)."""
    rows: list[dict] = []
    caps = sorted(
        p
        for p in capture_dir.iterdir()
        if p.is_file() and p.suffix.lower() in IMAGE_EXTS
    )
    used_refs: set[Path] = set()
    for cap in caps:
        stem = cap.stem
        ref = find_ref(ref_dir, stem)
        rec: dict = {
            "shot": stem,
            "reference": str(ref) if ref else None,
            "capture": str(cap),
            "floor_composite": floor,
            "floor_status": FLOOR_STATUS,
        }
        if ref is None:
            rec.update(
                verdict="NOREF", reason="no reference file for stem (NOREF=FAIL)"
            )
            rows.append(rec)
            continue
        used_refs.add(ref)
        cap_size = probe_size(cap)
        if cap_size is None:
            rec.update(verdict="NOREF", reason="capture unreadable by ffprobe")
            rows.append(rec)
            continue
        try:
            mask_rects = load_mask_rects(mask_dir, stem)
            row = {
                "shot": stem,
                "reference": str(ref),
                "floor_composite": floor,
                "floor_corr": 0.30,
                "mask_out": (
                    ",".join(f"{a}:{b}-{c}:{d}" for a, b, c, d in mask_rects)
                    if mask_rects
                    else None
                ),
            }
            scored = score_row(row, cap, odiff, cap_size)
        except (RuntimeError, ValueError, subprocess.SubprocessError, OSError) as exc:
            scored = None
            rec.update(verdict="FAIL", reason=f"scoring error: {exc}")
        if scored is not None:
            rec.update(scored)
            rec["floor_status"] = FLOOR_STATUS
            if "composite" in rec:
                rec["score"] = rec["composite"]
        rows.append(rec)
    orphan_refs = sorted(
        str(p)
        for p in ref_dir.iterdir()
        if p.is_file() and p.suffix.lower() in IMAGE_EXTS and p not in used_refs
    )
    return rows, {"orphan_references_unmatched_by_capture": orphan_refs}


def write_contact_sheet(path: Path, payload: dict) -> None:
    """HTML contact sheet: per-row ref/capture thumb + verdict. data: URIs."""
    import base64

    def data_uri(p: str | None) -> str:
        if not p or not Path(p).is_file():
            return ""
        raw = Path(p).read_bytes()
        mime = "image/png" if p.lower().endswith(".png") else "image/jpeg"
        return f"data:{mime};base64," + base64.b64encode(raw).decode()

    lines = [
        "<!DOCTYPE html><html><head><meta charset=utf-8>",
        "<title>visual_gate contact sheet (dir-pair)</title>",
        "<style>body{font-family:monospace;background:#111;color:#ddd}"
        "table{border-collapse:collapse}td,th{border:1px solid #555;padding:4px}"
        "img{max-width:320px}.PASS{color:#3d6}.FAIL,.NOREF{color:#f66}</style></head><body>",
        f"<h1>visual_gate dir-pair contact sheet</h1>"
        f"<p>floor_status: {html.escape(payload.get('floor_status', ''))}<br>"
        f"authored_fov_deg (pilot captures): {payload.get('authored_fov_deg')}<br>"
        f"captures={payload.get('capture_dir')} refs={payload.get('ref_dir')}<br>"
        f"pass={payload['pass']} fail={payload['fail']} noref={payload['noref']}</p>",
        "<table><tr><th>shot</th><th>reference</th><th>capture</th><th>verdict</th>"
        "<th>score</th><th>odiff_pct</th><th>floor</th><th>reason</th></tr>",
    ]
    for r in payload["rows"]:
        lines.append(
            "<tr>"
            f"<td>{html.escape(str(r['shot']))}</td>"
            f"<td><img src='{data_uri(r.get('reference'))}'></td>"
            f"<td><img src='{data_uri(r.get('capture'))}'></td>"
            f"<td class='{r['verdict']}'>{r['verdict']}</td>"
            f"<td>{r.get('score', r.get('composite', 'n/a'))}</td>"
            f"<td>{r.get('odiff_diff_pct', 'n/a')}</td>"
            f"<td>{r.get('floor_composite')}<br><small>PROVISIONAL</small></td>"
            f"<td>{html.escape(str(r.get('reason', '')))}</td>"
            "</tr>"
        )
    lines.append("</table></body></html>")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def run_dirpair(
    capture_dir: Path,
    ref_dir: Path,
    mask_dir: Path | None,
    floor: float,
    json_out: Path,
    sheet_out: Path,
) -> int:
    odiff = find_odiff()
    if odiff is None:
        print(
            "VISUAL_GATE FAIL: odiff binary not found "
            "(expected /tmp/opencode/bin/odiff; see gap_solutions_oracle_visual.md §2)",
            file=sys.stderr,
        )
        return 2
    if not capture_dir.is_dir():
        print(f"VISUAL_GATE FAIL: capture dir missing: {capture_dir}", file=sys.stderr)
        return 2
    if not ref_dir.is_dir():
        print(
            f"VISUAL_GATE FAIL: NOREF ref dir missing: {ref_dir} "
            "(missing reference = FAIL, never skip-pass)",
            file=sys.stderr,
        )
        return 2
    rows, extra = dirpair_rows(capture_dir, ref_dir, mask_dir, floor, odiff)
    passed = sum(1 for r in rows if r["verdict"] == "PASS")
    failed = sum(1 for r in rows if r["verdict"] == "FAIL")
    noref = sum(1 for r in rows if r["verdict"] == "NOREF")
    for r in rows:
        comp_s = f"{r['composite']:.3f}" if "composite" in r else "n/a"
        od_s = f"{r['odiff_diff_pct']:.2f}%" if "odiff_diff_pct" in r else "n/a"
        print(
            f"VISUAL_GATE_ROW shot={r['shot']} verdict={r['verdict']} "
            f"composite={comp_s} odiff_pct={od_s} floor={floor} "
            f"ref={r.get('reference')} reason={r.get('reason', '')}"
        )
    print(
        f"VISUAL_GATE_SUMMARY pass={passed} fail={failed} noref={noref} "
        f"rows={len(rows)} mode=dirpair odiff={odiff_version(odiff)}"
    )
    payload = {
        "schema": "tat2.visual_gate/1",
        "mode": "dirpair",
        "floor_status": FLOOR_STATUS,
        "authored_fov_deg": AUTHORED_FOV_DEG,
        "capture_dir": str(capture_dir),
        "ref_dir": str(ref_dir),
        "mask_dir": str(mask_dir) if mask_dir else None,
        "pass": passed,
        "fail": failed,
        "noref": noref,
        "rows": rows,
        **extra,
    }
    json_out.parent.mkdir(parents=True, exist_ok=True)
    json_out.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    print(f"VISUAL_GATE json={json_out}")
    write_contact_sheet(sheet_out, payload)
    print(f"VISUAL_GATE contact_sheet={sheet_out}")
    if noref:
        return 2
    if failed:
        return 1
    return 0


def self_test() -> int:
    """Deterministic proof: synth captures from tracked refs.

    Checks: (1) identical images score composite 1.0 / odiff 0%;
    (2) a different frame scores strictly lower; (3) NOREF row (Controls,
    no reference) is FAIL-class, never skipped; (4) mask-out changes the
    composite path without error. Prints VISUAL_GATE_SELFTEST PASS checks=N.
    """
    odiff = find_odiff()
    if odiff is None:
        print("VISUAL_GATE_SELFTEST FAIL: odiff binary missing", file=sys.stderr)
        return 2
    checks = fails = 0

    def check(name: str, ok: bool, detail: str = "") -> None:
        nonlocal checks, fails
        checks += 1
        if not ok:
            fails += 1
        print(f"VISUAL_GATE_SELFTEST {'PASS' if ok else 'FAIL'} check={name} {detail}")

    def run_dirpair_case(
        td: Path, name: str, kind: str, floor: float = STARTER_FLOOR
    ) -> tuple[int, dict]:
        """One isolated dir-pair run via the real CLI (exit code is the proof)."""
        ref, cap = synth_pair(td, name, kind)
        capdir = td / f"case_{name}_caps"
        refdir = td / f"case_{name}_refs"
        capdir.mkdir()
        refdir.mkdir()
        cap.rename(capdir / cap.name)
        if kind != "noref":
            ref.rename(refdir / ref.name)
        out_json = td / f"case_{name}.json"
        out_sheet = td / f"case_{name}.html"
        proc = subprocess.run(
            [
                sys.executable,
                str(Path(__file__).resolve()),
                "--capture-dir",
                str(capdir),
                "--ref-dir",
                str(refdir),
                "--floor",
                str(floor),
                "--json",
                str(out_json),
                "--contact-sheet",
                str(out_sheet),
            ],
            capture_output=True,
            text=True,
            timeout=300,
        )
        payload = (
            json.loads(out_json.read_text(encoding="utf-8"))
            if out_json.is_file()
            else {}
        )
        return proc.returncode, payload

    refs = sorted(REF_DIR.glob("KF*.jpg"))
    if len(refs) < 2:
        print(f"VISUAL_GATE_SELFTEST FAIL: need >=2 refs in {REF_DIR}", file=sys.stderr)
        return 2
    with tempfile.TemporaryDirectory(prefix="visgate-selftest-") as td:
        tmp = Path(td)
        # Synthesise a 720p capture identical to ref[0] (downscale via ffmpeg).
        same_cap = tmp / "same.png"
        resize_to(refs[0], same_cap, (1280, 720))
        size = probe_size(same_cap) or (1280, 720)
        row_same = {
            "shot": "selftest_same",
            "reference": str(refs[0].relative_to(ROOT)),
            "floor_composite": 0.85,
            "floor_corr": 0.30,
            "floor_odiff_pct_max": 5.0,
            "capture_glob": "same.png",
        }
        rec_same = score_row(row_same, same_cap, odiff, size)
        check(
            "identical-composite",
            rec_same.get("composite", 0) > 0.99,
            f"composite={rec_same.get('composite')}",
        )
        check(
            "identical-odiff",
            rec_same.get("odiff_diff_pct", 99) < 1.0,
            f"odiff_pct={rec_same.get('odiff_diff_pct')}",
        )
        check("identical-verdict", rec_same["verdict"] == "PASS", rec_same["reason"])
        # Discrimination: a DIFFERENT frame's capture scored against ref[0]
        # must score strictly lower / diff more than the identical pair.
        other_cap = tmp / "other.png"
        resize_to(refs[-1], other_cap, (1280, 720))
        row_other = dict(row_same, shot="selftest_other")
        rec_other = score_row(row_other, other_cap, odiff, size)
        check_other_ok = rec_other.get("composite", 1) < rec_same.get(
            "composite", 0
        ) and rec_same.get("odiff_diff_pct", 99) < rec_other.get("odiff_diff_pct", 0)
        check(
            "discriminates-other-frame",
            check_other_ok,
            f"other_composite={rec_other.get('composite')} other_odiff={rec_other.get('odiff_diff_pct')}",
        )
        # NOREF row: Controls-tab shape (reference null) must be NOREF, not PASS.
        row_noref = {
            "shot": "settings_controls",
            "reference": None,
            "floor_composite": 0.85,
            "floor_corr": 0.30,
        }
        rec_noref = score_row(row_noref, same_cap, odiff, size)
        check(
            "noref-is-fail-class", rec_noref["verdict"] == "NOREF", rec_noref["reason"]
        )
        # Mask path: centre mask on identical images still scores 1.0.
        row_mask = dict(row_same, shot="selftest_mask", mask_out="0.45:0.45-0.55:0.55")
        rec_mask = score_row(row_mask, same_cap, odiff, size)
        check(
            "mask-out-path",
            rec_mask.get("composite", 0) > 0.99,
            f"composite={rec_mask.get('composite')} odiff_pct={rec_mask.get('odiff_diff_pct')}",
        )
        # Brief-mandated synthetic exit-code cases (dir-pair CLI, /tmp only):
        # identical -> exit 0 score 1.0-class; differing -> !=0; missing ref
        # -> !=0 NOREF; below-floor -> !=0. Synth via stdlib PNG writer
        # (PIL is absent from the gate's python3.15; python3.12 has PIL but
        # the runner binds python3, so the self-test must not depend on it).
        rc_same, pl_same = run_dirpair_case(tmp, "same", "same")
        row_same_pl = (pl_same.get("rows") or [{}])[0]
        check(
            "synthetic-identical-exit0",
            rc_same == 0
            and row_same_pl.get("verdict") == "PASS"
            and row_same_pl.get("score", 0) > 0.99
            and row_same_pl.get("odiff_diff_pct", 99) < 1.0,
            f"exit={rc_same} score={row_same_pl.get('score')} "
            f"odiff_pct={row_same_pl.get('odiff_diff_pct')}",
        )
        rc_diff, _pl_diff = run_dirpair_case(tmp, "diff", "diff")
        check("synthetic-differing-exit-nonzero", rc_diff != 0, f"exit={rc_diff}")
        rc_noref, pl_noref = run_dirpair_case(tmp, "noref", "noref")
        row_noref_pl = (pl_noref.get("rows") or [{}])[0]
        check(
            "synthetic-missing-ref-noref",
            rc_noref != 0 and row_noref_pl.get("verdict") == "NOREF",
            f"exit={rc_noref} verdict={row_noref_pl.get('verdict')}",
        )
        rc_low, _pl_low = run_dirpair_case(tmp, "lowfloor", "same", floor=1.01)
        check("synthetic-below-floor-exit-nonzero", rc_low != 0, f"exit={rc_low}")
    print(
        f"VISUAL_GATE_SELFTEST {'PASS' if fails == 0 else 'FAIL'} checks={checks} fails={fails}"
    )
    return 0 if fails == 0 else 1


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--manifest", default=str(DEFAULT_MANIFEST))
    ap.add_argument("--capture-dir")
    ap.add_argument("--ref-dir", help="UE reference dir (dir-pair mode)")
    ap.add_argument(
        "--mask-dir",
        help='dir of <stem>.mask.json {"rects": [[x0,y0,x1,y1], ...]} (dir-pair mode)',
    )
    ap.add_argument(
        "--floor",
        type=float,
        default=STARTER_FLOOR,
        help="dir-pair composite floor (default 0.85 starter, PROVISIONAL)",
    )
    ap.add_argument("--contact-sheet", help="HTML contact sheet path (dir-pair mode)")
    ap.add_argument("--json")
    ap.add_argument(
        "--record",
        action="store_true",
        help="write docs/reports/visual_gate_last.json (gitignored logs tree)",
    )
    ap.add_argument(
        "--diagnostic",
        action="store_true",
        help="score existing captures; NOREF rows reported, gate never claimed green",
    )
    ap.add_argument("--self-test", action="store_true")
    args = ap.parse_args(argv)

    if args.self_test:
        return self_test()
    if args.ref_dir:
        if not args.capture_dir:
            ap.error("--capture-dir is required with --ref-dir (or use --self-test)")
        return run_dirpair(
            Path(args.capture_dir),
            Path(args.ref_dir),
            Path(args.mask_dir) if args.mask_dir else None,
            args.floor,
            Path(args.json) if args.json else DEFAULT_DIRPAIR_JSON,
            Path(args.contact_sheet) if args.contact_sheet else DEFAULT_DIRPAIR_SHEET,
        )
    if not args.capture_dir:
        ap.error("--capture-dir is required (or use --self-test)")
    capture_dir = Path(args.capture_dir)
    if not capture_dir.is_dir():
        print(f"VISUAL_GATE FAIL: capture dir missing: {capture_dir}", file=sys.stderr)
        print("VISUAL_GATE_SUMMARY pass=0 fail=0 noref=1 rows=0 diagnostic=1")
        return 2
    try:
        payload = run_gate(
            Path(args.manifest), capture_dir, args.diagnostic, args.record
        )
    except (ValueError, OSError, json.JSONDecodeError) as exc:
        print(f"VISUAL_GATE FAIL: {exc}", file=sys.stderr)
        return 2
    if args.json:
        Path(args.json).parent.mkdir(parents=True, exist_ok=True)
        Path(args.json).write_text(
            json.dumps(payload, indent=2) + "\n", encoding="utf-8"
        )
    if payload["noref"]:
        return 2
    if payload["fail"]:
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
