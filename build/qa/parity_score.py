#!/usr/bin/env python3
"""Scored visual-parity comparison between a port capture and a Steam keyframe.

Part of the visual-parity capture loop (queue item 5 / blueprint §2 G-A). The
capture half already exists (`build/qa/capture_e2e_parity.sh`, Xvfb + Vulkan,
shots S01-S16); this is the missing scoring half.

It never invents a verdict from one number. It reports the measurements a human
(or a later gate) can threshold:

  luma_mean / luma_stddev   overall brightness and contrast
  hist_intersection         32-bin luma histogram overlap (0..1)
  mean_abs_diff             per-pixel |Δluma| normalised to 0..1
  structure_corr            Pearson correlation of the luma images (-1..1)
  score                     weighted composite in 0..1

Both images are decoded with ffmpeg to raw RGB at a common size, so JPEG
references and PNG captures are handled the same way with no extra dependency.

Usage:
  python3 build/qa/parity_score.py --capture shot.png --reference KF003.jpg
  python3 build/qa/parity_score.py --capture a.png --reference b.jpg --json out.json
  python3 build/qa/parity_score.py --self-test      # reference vs itself / vs other
"""

from __future__ import annotations

import argparse
import json
import math
import subprocess
import sys
from pathlib import Path

REF_DIR = Path("docs/reference/clip_20261203_steam_full/clean")


def decode(path: Path, size: tuple[int, int]) -> bytes:
    """Decode any ffmpeg-readable image to raw rgb24 at `size`."""
    w, h = size
    cmd = [
        "ffmpeg",
        "-v",
        "error",
        "-i",
        str(path),
        "-vf",
        f"scale={w}:{h}:flags=bilinear",
        "-f",
        "rawvideo",
        "-pix_fmt",
        "rgb24",
        "-",
    ]
    out = subprocess.run(cmd, capture_output=True, timeout=180)  # B8-08
    if out.returncode != 0:
        raise RuntimeError(f"ffmpeg failed for {path}: {out.stderr.decode()[:300]}")
    want = w * h * 3
    if len(out.stdout) != want:
        raise RuntimeError(f"{path}: decoded {len(out.stdout)} bytes, expected {want}")
    return out.stdout


def luma_planes(rgb: bytes) -> list[float]:
    # ITU-R BT.601 luma, matching build/qa/ui_pixel_stats.py's convention.
    out = []
    for i in range(0, len(rgb), 3):
        out.append(0.299 * rgb[i] + 0.587 * rgb[i + 1] + 0.114 * rgb[i + 2])
    return out


def stats(lum: list[float]) -> dict:
    n = len(lum)
    mean = sum(lum) / n
    var = sum((v - mean) ** 2 for v in lum) / n
    return {"mean": mean, "stddev": math.sqrt(var)}


def histogram(lum: list[float], bins: int = 32) -> list[int]:
    h = [0] * bins
    for v in lum:
        b = int(v / 256.0 * bins)
        h[min(max(b, 0), bins - 1)] += 1
    return h


def hist_intersection(a: list[int], b: list[int]) -> float:
    total = sum(a)
    if total == 0:
        return 0.0
    return sum(min(x, y) for x, y in zip(a, b)) / total


def correlation(a: list[float], b: list[float]) -> float:
    n = len(a)
    ma = sum(a) / n
    mb = sum(b) / n
    num = sum((x - ma) * (y - mb) for x, y in zip(a, b))
    da = math.sqrt(sum((x - ma) ** 2 for x in a))
    db = math.sqrt(sum((y - mb) ** 2 for y in b))
    # Epsilon guard instead of float equality (python:S1244): a (near-)
    # constant plane has ~zero variance and correlation is undefined there.
    if da < 1e-12 or db < 1e-12:
        return 0.0
    return num / (da * db)


def parse_mask_out(spec: str) -> list[tuple[float, float, float, float]]:
    """Parse 'x0:y0-x1:y1,...' normalised (0..1, top-left origin) rects.

    VIS-1TO1 (gap G2, visual_parity_plan.md §4.3): masks exclude
    authored-dynamic elements (timers, spinners, cursors) from the
    composite. Rects are validated fail-closed; anything malformed raises.
    """
    rects: list[tuple[float, float, float, float]] = []
    for part in spec.split(","):
        part = part.strip()
        if not part:
            continue
        try:
            lo, hi = part.split("-", 1)
            x0, y0 = (float(v) for v in lo.split(":"))
            x1, y1 = (float(v) for v in hi.split(":"))
        except ValueError as exc:
            raise ValueError(f"bad --mask-out rect {part!r}: {exc}") from exc
        if not (0.0 <= x0 < x1 <= 1.0 and 0.0 <= y0 < y1 <= 1.0):
            raise ValueError(f"--mask-out rect {part!r} outside 0..1 or inverted")
        rects.append((x0, y0, x1, y1))
    return rects


def masked_luma(
    lum: list[float],
    size: tuple[int, int],
    rects: list[tuple[float, float, float, float]],
) -> list[float]:
    """Luma plane with masked pixels dropped (score() stays mask-free by default)."""
    if not rects:
        return lum
    w, h = size
    keep: list[float] = []
    for y in range(h):
        ny = y / h
        row_active = [r for r in rects if r[1] <= ny < r[3]]
        base = y * w
        if not row_active:
            keep.extend(lum[base : base + w])
            continue
        for x in range(w):
            nx = x / w
            if any(r[0] <= nx < r[2] for r in row_active):
                continue
            keep.append(lum[base + x])
    return keep


def score(
    capture: Path,
    reference: Path,
    size: tuple[int, int],
    mask_out: list[tuple[float, float, float, float]] | None = None,
) -> dict:
    ca = decode(capture, size)
    rb = decode(reference, size)
    la = masked_luma(luma_planes(ca), size, mask_out or [])
    lb = masked_luma(luma_planes(rb), size, mask_out or [])
    if len(la) < 16 or len(lb) < 16:
        raise RuntimeError(f"mask-out {mask_out} leaves too few pixels to score")
    sa = stats(la)
    sb = stats(lb)
    hist = hist_intersection(histogram(la), histogram(lb))
    mad = sum(abs(x - y) for x, y in zip(la, lb)) / (len(la) * 255.0)
    corr = correlation(la, lb)
    # Composite: histogram overlap and structure dominate; brightness agreement
    # is a weak term because exposure differences are a known port variable.
    bright = 1.0 - min(abs(sa["mean"] - sb["mean"]) / 128.0, 1.0)
    comp = max(
        0.0,
        min(
            1.0,
            0.40 * hist + 0.35 * max(0.0, corr) + 0.15 * (1.0 - mad) + 0.10 * bright,
        ),
    )
    return {
        "capture": str(capture),
        "reference": str(reference),
        "size": f"{size[0]}x{size[1]}",
        "capture_luma_mean": round(sa["mean"], 3),
        "reference_luma_mean": round(sb["mean"], 3),
        "capture_luma_stddev": round(sa["stddev"], 3),
        "reference_luma_stddev": round(sb["stddev"], 3),
        "hist_intersection": round(hist, 4),
        "mean_abs_diff": round(mad, 4),
        "structure_corr": round(corr, 4),
        "score": round(comp, 4),
    }


def self_test() -> int:
    refs = sorted(REF_DIR.glob("KF*.jpg"))
    if len(refs) < 2:
        print(
            f"SELF_TEST FAIL: need >=2 reference frames in {REF_DIR}", file=sys.stderr
        )
        return 1
    same = score(refs[0], refs[0], (320, 180))
    other = score(refs[0], refs[-1], (320, 180))
    print("PARITY_SCORE self same=", json.dumps(same))
    print("PARITY_SCORE self other=", json.dumps(other))
    ok = same["score"] > 0.99 and other["score"] < same["score"]
    print(
        f"PARITY_SCORE SELF_TEST {'PASS' if ok else 'FAIL'} "
        f"same={same['score']:.3f} other={other['score']:.3f}"
    )
    return 0 if ok else 1


## Confident shot -> reference mappings only. A shot with no entry is reported
## as unmapped rather than scored against a guessed frame: a wrong pairing
## produces a meaningless number, which is worse than an honest gap.
SHOT_MAP: dict[str, str] = {
    "parity_startscreen.png": "KF001_00m01s_main_menu_neon.jpg",
    "parity_loading_screen.png": "KF003_00m04s_loading1.jpg",
    # #284: same camera/composition (den map table, castle pieces, ENTER MATCH,
    # prep card). The selected mission differs (port: Constables' Guildhall,
    # reference: Elway Manor), which is content, not scene lighting.
    "parity_thieves_den_map_table.png": "KF007_00m25s_map_table_guildhall.jpg",
    # #284 clean room poses (S10b/c/d in capture_e2e_parity.gd).
    "parity_guildhall_foyer.png": "KF074_15m45s_foyer_purple_lights.jpg",
    "parity_guildhall_street_clean.png": "KF046_06m05s_macneish_street_night.jpg",
    "parity_safe_room.png": "KF034_03m50s_saferoom_exit_alley.jpg",
    # VIS-1TO1 pilot-10 extension (visual_pilot10_prep.md §3; pairing per
    # visual_proof_boards.md §2). Prep pairing KF030/KF031 is unconfirmed by
    # eye (scores differ <=0.02) — visual_gate.py manifest is the gate of
    # record; this map keeps --batch comparable. Settings Controls tab has
    # NO reference in any clip -> deliberately unmapped (NOREF=FAIL there).
    "parity_thieves_den_wide.png": "KF004_00m05s_den_entry_moonshaft.jpg",
    "parity_mission_prep_manor.png": "KF030_03m25s_mission_prep_vault_heist.jpg",
    "parity_mission_prep_guildhall.png": "KF031_03m30s_mission_prep_countdown.jpg",
    "parity_start_letter.png": "KF033_03m40s_briefing_warburg_effigy.jpg",
    "parity_wardrobe.png": "KF018_02m00s_den_armoire_loadout.jpg",
    "parity_ledger_journal.png": "KF012_01m10s_ledger_journal.jpg",
    "parity_ledger_market.png": "KF013_01m15s_ledger_black_market_insult.jpg",
}


def batch(capture_dir: Path, size: tuple[int, int], out_json: str | None) -> int:
    shots = sorted(capture_dir.glob("*.png"))
    if not shots:
        print(f"PARITY_BATCH FAIL: no PNGs in {capture_dir}", file=sys.stderr)
        return 2
    rows = []
    unmapped = []
    for shot in shots:
        ref_name = SHOT_MAP.get(shot.name)
        if ref_name is None:
            unmapped.append(shot.name)
            continue
        ref = REF_DIR / ref_name
        if not ref.exists():
            unmapped.append(shot.name + " (reference missing)")
            continue
        r = score(shot, ref, size)
        r["shot"] = shot.name
        r["reference"] = ref.name
        rows.append(r)
        print(
            f"PARITY_BATCH {shot.name} vs {ref.name} score={r['score']:.3f} "
            f"hist={r['hist_intersection']:.3f} corr={r['structure_corr']:.3f} "
            f"mad={r['mean_abs_diff']:.3f} luma={r['capture_luma_mean']:.1f}/{r['reference_luma_mean']:.1f}"
        )
    mean_score = sum(x["score"] for x in rows) / len(rows) if rows else 0.0
    print(
        f"PARITY_BATCH_SUMMARY scored={len(rows)} unmapped={len(unmapped)} "
        f"mean_score={mean_score:.3f} shots={len(shots)}"
    )
    if unmapped:
        print("PARITY_BATCH unmapped=" + ", ".join(unmapped))
    if out_json:
        Path(out_json).write_text(
            json.dumps(
                {
                    "schema": "tat2.parity_score/1",
                    "capture_dir": str(capture_dir),
                    "scored": len(rows),
                    "unmapped": unmapped,
                    "mean_score": round(mean_score, 4),
                    "rows": rows,
                },
                indent=2,
            )
            + "\n",
            encoding="utf-8",
        )
    return 0


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--capture")
    ap.add_argument("--reference")
    ap.add_argument("--width", type=int, default=320)
    ap.add_argument("--height", type=int, default=180)
    ap.add_argument("--json")
    ap.add_argument(
        "--mask-out",
        help="normalised rects to exclude, e.g. '0.4:0.45-0.6:0.55,0:0-0.1:0.1' (VIS-1TO1 G2)",
    )
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument(
        "--batch", help="score every capture in this directory using SHOT_MAP"
    )
    args = ap.parse_args(argv)

    if args.self_test:
        return self_test()
    if args.batch:
        return batch(Path(args.batch), (args.width, args.height), args.json)
    if not args.capture or not args.reference:
        ap.error("--capture and --reference are required (or use --self-test)")
    cap = Path(args.capture)
    ref = Path(args.reference)
    for p in (cap, ref):
        if not p.exists():
            print(f"PARITY_SCORE FAIL: missing {p}", file=sys.stderr)
            return 2
    try:
        mask_out = parse_mask_out(args.mask_out) if args.mask_out else []
    except ValueError as exc:
        print(f"PARITY_SCORE FAIL: {exc}", file=sys.stderr)
        return 2
    result = score(cap, ref, (args.width, args.height), mask_out or None)
    line = (
        f"PARITY_SCORE capture={cap.name} reference={ref.name} "
        f"score={result['score']:.3f} hist={result['hist_intersection']:.3f} "
        f"corr={result['structure_corr']:.3f} mad={result['mean_abs_diff']:.3f} "
        f"luma={result['capture_luma_mean']:.1f}/{result['reference_luma_mean']:.1f}"
    )
    print(line)
    if args.json:
        Path(args.json).write_text(
            json.dumps(result, indent=2) + "\n", encoding="utf-8"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
