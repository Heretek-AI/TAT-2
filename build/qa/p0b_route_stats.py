#!/usr/bin/env python3
"""27-beat -> 120-row route scorer scaffold (Phase 3C instrument).

What this is
------------
`docs/reference/clip_1795033698901/row_route_matrix.md` defines 120 scorecard
rows and says which official beat situation each row needs. This tool:

  1. binds every one of the 120 rows to the official S01..S27 beat(s) where its
     subject appears,
  2. validates that binding against the tracked matrix (ids, pillars, the
     matrix's own YES/PARTIAL/NO tally), and
  3. refuses to emit any `PASS` / `DELTA` / `MISSING` / `HARD_LIMIT` /
     `N/A-route` token until a **played** route manifest exists.

The P0b staged capture and the short `route_driver.gd` segment are not played
routes (`route_claim` is `none`), so this version always reports
`tokens_emitted=0`. A later played-route task must supply real machine scores;
this tool will not invent them.

Usage
-----
  python3 build/qa/p0b_route_stats.py --self-test
  python3 build/qa/p0b_route_stats.py                     # mapping summary only
  python3 build/qa/p0b_route_stats.py \
      --manifest docs/reports/logs/p0b-route-driver/den_telescope/manifest.json \
      --out build/qa/p0b_route_stats/den_telescope.json

Exit codes: 0 = mapping/self-test valid, 1 = a check failed.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MATRIX = ROOT / "docs/reference/clip_1795033698901/row_route_matrix.md"

BEAT_IDS = [f"S{i:02d}" for i in range(1, 28)]
PILLAR_PREFIX = {"V": "visual", "AU": "audio", "UI": "hud_ui", "G": "gameplay"}
PILLAR_COUNTS = {"visual": 37, "audio": 31, "hud_ui": 27, "gameplay": 25}

TOKEN_VOCAB = ["PASS", "DELTA", "MISSING", "HARD_LIMIT", "N/A-route"]

# ---------------------------------------------------------------------------
# Beat -> row binding. Every value is the official beat(s) whose reference
# situation shows the row's subject. A row with several beats is visible in any
# of them (the scorer must require the played manifest to cover at least one).
# ---------------------------------------------------------------------------
ROW_BEATS: dict[str, list[str]] = {
    # Visual (37)
    "V1-01": ["S01"],
    "V1-02": ["S03"],
    "V1-03": ["S08"],
    "V1-04": ["S12", "S13"],
    "V1-05": ["S13", "S14"],
    "V1-06": ["S22"],
    "V1-07": ["S26"],
    "V2-01": ["S01", "S13"],
    "V2-02": ["S05"],
    "V2-03": ["S02", "S10"],
    "V2-04": ["S13", "S20"],
    "V2-05": ["S10", "S11", "S13"],
    "V3-01": ["S13"],
    "V3-02": ["S03", "S04", "S07"],
    "V3-03": ["S21"],
    "V3-04": ["S01"],
    "V4-01": ["S01"],
    "V4-02": ["S03"],
    "V4-03": ["S03", "S05"],
    "V4-04": ["S13"],
    "V4-05": ["S14", "S17"],
    "V4-06": ["S20"],
    "V4-07": ["S24"],
    "V5-01": ["S01"],
    "V5-02": ["S04"],
    "V5-03": ["S13", "S14", "S15"],
    "V5-04": ["S22"],
    "V5-05": ["S23"],
    "V6-01": ["S12"],
    "V6-02": ["S18"],
    "V6-03": ["S24"],
    "V6-04": ["S25"],
    "V7-01": ["S01"],
    "V7-02": ["S05"],
    "V7-03": ["S11"],
    "V7-04": ["S23"],
    "V7-05": ["S27"],
    # Audio (31)
    "AU1-01": ["S01"],
    "AU1-02": ["S03"],
    "AU1-03": ["S02", "S10"],
    "AU1-04": ["S05"],
    "AU1-05": ["S13", "S14", "S15", "S16", "S17", "S20"],
    "AU1-06": ["S22"],
    "AU2-01": ["S07"],
    "AU3-01": ["S03"],
    "AU3-02": ["S13"],
    "AU3-03": ["S16", "S17"],
    "AU3-04": ["S24", "S25", "S26"],
    "AU3-05": ["S26"],
    "AU4-01": ["S01", "S02"],
    "AU4-02": ["S04"],
    "AU4-03": ["S06"],
    "AU4-04": ["S09"],
    "AU4-05": ["S27"],
    "AU5-01": ["S13"],
    "AU5-02": ["S14", "S15", "S16"],
    "AU5-03": ["S18"],
    "AU5-04": ["S19"],
    "AU5-05": ["S25"],
    "AU5-06": ["S26"],
    "AU5-07": ["S22"],
    "AU5-08": ["S23"],
    "AU6-01": ["S12"],
    "AU6-02": ["S13"],
    "AU6-03": ["S14", "S15", "S16"],
    "AU6-04": ["S18"],
    "AU6-05": ["S24"],
    "AU6-06": ["S17", "S20"],
    # HUD/UI (27)
    "UI1-01": ["S01"],
    "UI1-02": ["S27"],
    "UI2-01": ["S03", "S05", "S08"],
    "UI2-02": ["S04"],
    "UI2-03": ["S13", "S14", "S15"],
    "UI2-04": ["S15"],
    "UI2-05": ["S21"],
    "UI2-06": ["S22", "S23"],
    "UI2-07": ["S07"],
    "UI3-01": ["S03"],
    "UI3-02": ["S12", "S13", "S14"],
    "UI3-03": ["S17"],
    "UI3-04": ["S22"],
    "UI3-05": ["S12", "S24"],
    "UI3-06": ["S08"],
    "UI4-01": ["S06"],
    "UI4-02": ["S06"],
    "UI4-03": ["S09"],
    "UI4-04": ["S11"],
    "UI4-05": ["S02", "S10"],
    "UI5-01": ["S13", "S19"],
    "UI5-02": ["S15"],
    "UI5-03": ["S14"],
    "UI5-04": ["S19"],
    "UI5-05": ["S09"],
    "UI5-06": ["S25", "S26"],
    "UI5-07": ["S20"],
    # Gameplay (25)
    "G1-01": ["S05"],
    "G1-02": ["S07"],
    "G1-03": ["S08", "S09"],
    "G1-04": ["S13"],
    "G1-05": ["S12"],
    "G1-06": ["S22"],
    "G2-01": ["S03"],
    "G2-02": ["S13"],
    "G2-03": ["S14", "S15", "S16"],
    "G2-04": ["S17"],
    "G2-05": ["S26"],
    "G3-01": ["S14"],
    "G3-02": ["S18"],
    "G3-03": ["S19"],
    "G3-04": ["S19"],
    "G4-01": ["S13", "S14"],
    "G4-02": ["S16"],
    "G4-03": ["S17", "S20"],
    "G4-04": ["S23"],
    "G4-05": ["S17"],
    "G5-01": ["S08", "S09", "S10"],
    "G5-02": ["S17"],
    "G5-03": ["S25"],
    "G5-04": ["S26"],
    "G5-05": ["S27"],
}

# Rows whose staged/prep form is the free-play substitute, not the official
# contract selection. Kept on the row so a later played score cannot silently
# treat the substitute as official.
FREE_PLAY_SUBSTITUTE_ROWS = {"UI3-02", "UI4-03", "G5-01"}

# NPC reach is a *measurement input*, not a hard-coded verdict. The driver
# manifest's S19/S20/S22/S23 evidence carries the authored anchor name
# ("portico"/"terrace"/"lounge") and `probe_measured_nearest_m`, so this scorer
# derives the partition from the manifest. The constants below are only the
# documented fallback for a report built without a manifest (and the
# `--self-test` fixture); they are the Phase 3C `probe_route_npcs.gd` reading:
#   * S22/S23 (Lounge constable) covered by the live guard on
#     BP_MissionSpawner_Character_C_20 (1.6 m);
#   * S19/S20 (portico/terrace) no spawned guard in the Novice 4-set (54.0 /
#     49.4 m) - the 4/6/8 PORT_DECISION + 10-120 m annulus selection, recorded
#     as a selection gap; no NPC is moved and the count is unchanged.
NPC_REACHABLE_BEATS = {"S22", "S23"}  # fallback only
NPC_SELECTION_GAP_BEATS = {"S19", "S20"}  # fallback only
NPC_UNREACHABLE_BEATS: set[str] = set()
NPC_ANCHOR_BEATS = {
    "S22": "lounge",
    "S23": "lounge",
    "S19": "portico",
    "S20": "terrace",
}
NPC_MEASUREMENT = {
    "source": "res://tests/probe_route_npcs.gd",
    "guards": 4,
    "civilians": 3,
    "spawn_distance_m": 85.4,
    "max_spawn_distance_m": 150.7,
    "anchor": "per-beat authored markers (Lounge C_20, portico C_80, terrace C_90)",
    "lounge_anchor_m": 1.6,
    "portico_nearest_m": 54.0,
    "terrace_nearest_m": 49.4,
    "reachable_beats": sorted(NPC_REACHABLE_BEATS),
    "selection_gap_beats": sorted(NPC_SELECTION_GAP_BEATS),
    "unreachable_beats": sorted(NPC_UNREACHABLE_BEATS),
    "note": "fallback when no manifest: S22/S23 are covered by the Lounge constable; S19/S20 record no spawned guard at the portico/terrace in the Novice 4-set. No NPC moved, 4/6/8 unchanged.",
}


def npc_breakdown(manifest: dict | None) -> dict:
    """Derive the NPC partition from the driver manifest when it carries the
    per-beat anchor evidence; otherwise use the documented probe fallback."""
    reachable: set[str] = set()
    gap: set[str] = set()
    probe_m: dict[str, float] = {}
    spawn = NPC_MEASUREMENT["spawn_distance_m"]
    if isinstance(manifest, dict) and isinstance(manifest.get("beats"), list):
        for row in manifest["beats"]:
            if not isinstance(row, dict):
                continue
            bid = str(row.get("id", ""))
            if bid not in NPC_ANCHOR_BEATS:
                continue
            ev = row.get("evidence")
            if not isinstance(ev, dict):
                continue
            anchor = str(ev.get("anchor", ""))
            if anchor != NPC_ANCHOR_BEATS[bid]:
                continue
            if bid in ("S22", "S23"):
                reachable.add(bid)
            else:
                gap.add(bid)
            if isinstance(ev.get("probe_measured_nearest_m"), (int, float)):
                probe_m[bid] = float(ev["probe_measured_nearest_m"])
            if isinstance(ev.get("spawn_distance_m"), (int, float)):
                spawn = float(ev["spawn_distance_m"])
    if not reachable and not gap:  # no manifest / no evidence: documented fallback
        reachable = set(NPC_REACHABLE_BEATS)
        gap = set(NPC_SELECTION_GAP_BEATS)
        probe_m = {
            "S22": NPC_MEASUREMENT["lounge_anchor_m"],
            "S23": NPC_MEASUREMENT["lounge_anchor_m"],
            "S19": NPC_MEASUREMENT["portico_nearest_m"],
            "S20": NPC_MEASUREMENT["terrace_nearest_m"],
        }
    measurement = dict(NPC_MEASUREMENT)
    measurement["spawn_distance_m"] = spawn
    measurement["reachable_beats"] = sorted(reachable)
    measurement["selection_gap_beats"] = sorted(gap)
    measurement["probe_measured_nearest_m"] = probe_m
    measurement["derived_from"] = "manifest" if manifest else "probe_fallback"
    return {"reachable": reachable, "gap": gap, "measurement": measurement}


BAD_MATRIX_REASON = (
    "row_route_matrix marks this row NO: the reference situation never occurs "
    "on this route, so the listed beat is where the subject would have to appear"
)


def _pillar(row_id: str) -> str:
    if row_id.startswith("AU"):
        return "audio"
    if row_id.startswith("UI"):
        return "hud_ui"
    return "visual" if row_id.startswith("V") else "gameplay"


def parse_matrix(path: Path = MATRIX) -> dict[str, dict]:
    """Parse the tracked matrix's four tables. Returns id -> row metadata."""
    rows: dict[str, dict] = {}
    text = path.read_text(encoding="utf-8")
    for line in text.splitlines():
        if not line.startswith("| "):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 5:
            continue
        row_id = cells[0]
        if not re.fullmatch(r"(?:AU[1-6]|UI[1-5]|V[1-7]|G[1-5])-\d{2}", row_id):
            continue
        scorable = cells[3]
        if scorable not in {"YES", "PARTIAL", "NO"}:
            continue
        rows[row_id] = {
            "criterion": cells[1],
            "lane": cells[2],
            "scorable": scorable,
            "anchor": cells[4],
            "absence": cells[5] if len(cells) > 5 else "",
            "pillar": _pillar(row_id),
        }
    return rows


def emit_tokens(manifest: dict | None, row_report: list[dict]) -> dict:
    """Tokens are gated on a *played* run. No played run exists in this lane, so
    the answer is always zero here; even a future played manifest may only be
    scored from explicit per-row machine scores (not implemented)."""
    if not manifest or str(manifest.get("route_claim", "none")) != "played":
        return {
            "tokens": {},
            "tokens_emitted": 0,
            "reason": "route_claim is not 'played' (staged capture / short driver segment): no row token may be emitted",
        }
    return {
        "tokens": {},
        "tokens_emitted": 0,
        "reason": "played manifest present but this instrument has no per-row machine score input; refusing to invent tokens",
    }


## Capture status a row inherits from the beats it is bound to, strongest first.
## `driven`/`driven_partial` are the only states that put a row's subject in
## front of a driven camera; `blocked` means the driver attempted the beat and
## measured a blocker; `unreachable` is the measured NPC precondition.
CAPTURE_RANK = ["driven", "driven_partial", "blocked", "unreachable", "not_attempted"]


def beat_statuses(manifest: dict | None) -> dict[str, str]:
    """beat id -> driver status, from the manifest's `beats[]` (tat2.route_driver/2)."""
    out: dict[str, str] = {}
    if not manifest:
        return out
    beats = manifest.get("beats")
    if not isinstance(beats, list):
        return out
    for row in beats:
        if isinstance(row, dict):
            bid = str(row.get("id", ""))
            if bid:
                out[bid] = str(row.get("status", "not_attempted"))
    return out


def row_capture_status(beats: list[str], statuses: dict[str, str]) -> str:
    declared = [statuses.get(b, "absent") for b in beats]
    if not declared:
        return "absent"
    for state in CAPTURE_RANK:
        if state in declared:
            return state
    return "absent"


def build_report(manifest: dict | None) -> dict:
    matrix = parse_matrix()
    statuses = beat_statuses(manifest)
    npc_data = npc_breakdown(manifest)
    npc_reachable: set[str] = npc_data["reachable"]
    npc_gap: set[str] = npc_data["gap"]
    rows: list[dict] = []
    for row_id, meta in matrix.items():
        beats = ROW_BEATS[row_id]
        reasons: list[str] = []
        if meta["scorable"] == "NO":
            reasons.append(BAD_MATRIX_REASON)
        if row_id in FREE_PLAY_SUBSTITUTE_ROWS:
            reasons.append(
                "staged/prep form is the free-play substitute, not the official mission selection"
            )
        npc = [b for b in beats if b in npc_reachable or b in npc_gap]
        if npc:
            if any(b in npc_reachable for b in npc):
                reasons.append(
                    "NPC-dependent: %s; the live Lounge constable spawns on the authored C_20 "
                    "marker (probe_route_npcs.gd / driver evidence) - a driver plan gap, not an NPC reach gap"
                    % ",".join(b for b in npc if b in npc_reachable)
                )
            gap = [b for b in npc if b in npc_gap]
            if gap:
                reasons.append(
                    "NPC-dependent: %s; no spawned guard at the portico/terrace in the Novice "
                    "4-set (probe_route_npcs.gd; 4/6/8 PORT_DECISION selection, no NPC moved)"
                    % ",".join(gap)
                )
        rows.append(
            {
                "row_id": row_id,
                "pillar": meta["pillar"],
                "lane": meta["lane"],
                "criterion": meta["criterion"],
                "scorable": meta["scorable"],
                "beats": beats,
                "npc_dependent": bool(npc),
                "npc_reachable": any(b in npc_reachable for b in npc),
                "npc_selection_gap": any(b in npc_gap for b in npc),
                "mission_binding": "free_play_substitute"
                if row_id in FREE_PLAY_SUBSTITUTE_ROWS
                else "official",
                "explicit_reason": " | ".join(reasons),
                "capture_status": row_capture_status(beats, statuses),
                "capture_note": (
                    "frame-beat coverage only; headless audio tap disabled — no audio measurement"
                    if meta["pillar"] == "audio"
                    else ""
                ),
                "beat_statuses": {b: statuses.get(b, "absent") for b in beats},
                "token": None,
            }
        )
    tokens = emit_tokens(manifest, rows)
    coverage = {state: 0 for state in CAPTURE_RANK + ["absent"]}
    for row in rows:
        coverage[row["capture_status"]] = coverage.get(row["capture_status"], 0) + 1
    return {
        "schema": "tat2.route_row_map/2",
        "route_claim": "none"
        if not manifest
        else str(manifest.get("route_claim", "none")),
        "manifest": str(manifest.get("_source", "")) if manifest else "",
        "manifest_status": "" if not manifest else str(manifest.get("status", "")),
        "rows": rows,
        "row_count": len(rows),
        "beat_count": len(BEAT_IDS),
        "rows_with_beats": sum(1 for r in rows if r["beats"]),
        "rows_without_beats": sum(1 for r in rows if not r["beats"]),
        "beat_statuses": statuses,
        "row_coverage": coverage,
        "rows_covered": coverage["driven"] + coverage["driven_partial"],
        "rows_covered_non_audio": sum(
            1
            for r in rows
            if r["pillar"] != "audio"
            and r["capture_status"] in ("driven", "driven_partial")
        ),
        "audio": {
            "enabled": bool((manifest or {}).get("audio", {}).get("enabled", False))
            if manifest
            else False,
            "reason": str(
                (manifest or {}).get("audio", {}).get("reason", "no_manifest")
            )
            if manifest
            else "no_manifest",
            "note": "The capture tap was removed (proof_census STRIP): manifests record enabled=false and no WAV/PCM, so every AU row's beat coverage is frame-coverage only, never an audio measurement.",
        },
        "npc_measurement": npc_data["measurement"],
        "tokens_emitted": tokens["tokens_emitted"],
        "token_policy": tokens["reason"],
        "tokens": tokens["tokens"],
    }


def self_test() -> int:
    checks = 0
    fails = 0

    def check(cond: bool, what: str, detail: str = "") -> None:
        nonlocal checks, fails
        checks += 1
        if cond:
            print("PASS: [stats] " + what)
        else:
            fails += 1
            print("FAIL: [stats] %s %s" % (what, detail), file=sys.stderr)

    matrix = parse_matrix()
    check(len(matrix) == 120, "matrix parses 120 rows", "got %d" % len(matrix))
    by_pillar = {p: 0 for p in PILLAR_COUNTS}
    by_scorable = {"YES": 0, "PARTIAL": 0, "NO": 0}
    for meta in matrix.values():
        by_pillar[meta["pillar"]] += 1
        by_scorable[meta["scorable"]] += 1
    check(
        by_pillar == PILLAR_COUNTS,
        "pillar counts match the template (37/31/27/25)",
        str(by_pillar),
    )
    check(
        by_scorable == {"YES": 43, "PARTIAL": 21, "NO": 56},
        "scorable tally matches the matrix (43/21/56)",
        str(by_scorable),
    )

    mapped = set(ROW_BEATS)
    check(
        mapped == set(matrix),
        "mapping ids exactly equal the matrix ids",
        "missing=%s extra=%s"
        % (sorted(set(matrix) - mapped), sorted(mapped - set(matrix))),
    )
    check(len(ROW_BEATS) == 120, "mapping has 120 rows", "got %d" % len(ROW_BEATS))
    check(
        all(len(v) > 0 for v in ROW_BEATS.values()), "every row has at least one beat"
    )
    bad_beats = sorted({b for v in ROW_BEATS.values() for b in v if b not in BEAT_IDS})
    check(not bad_beats, "every mapped beat is an official S01..S27 id", str(bad_beats))
    used = {b for v in ROW_BEATS.values() for b in v}
    check(
        used == set(BEAT_IDS),
        "all 27 beats are referenced by at least one row",
        "unused=%s" % sorted(set(BEAT_IDS) - used),
    )
    # No duplicate row ids inside a binding.
    dup = [r for r, v in ROW_BEATS.items() if len(v) != len(set(v))]
    check(not dup, "no duplicate beat inside one row binding", str(dup))

    # Explicit reason coverage: every NO row carries one; every NPC row carries one.
    no_rows = [r for r, m in matrix.items() if m["scorable"] == "NO"]
    check(
        all(
            BAD_MATRIX_REASON in build_report(None)["rows"][i]["explicit_reason"]
            for i, row in enumerate(build_report(None)["rows"])
            if row["row_id"] in no_rows
        ),
        "every matrix NO row carries an explicit no-route reason",
    )
    report = build_report(None)
    npc_rows = [r for r in report["rows"] if r["npc_dependent"]]
    check(
        bool(npc_rows) and all(r["explicit_reason"] for r in npc_rows),
        "every NPC-dependent row carries the per-beat anchor reason",
    )
    check(
        NPC_REACHABLE_BEATS == {"S22", "S23"}
        and NPC_SELECTION_GAP_BEATS == {"S19", "S20"}
        and not NPC_UNREACHABLE_BEATS,
        "documented probe fallback: S22/S23 reachable via C_20, S19/S20 the selection gap",
        "reachable=%s gap=%s unreachable=%s"
        % (
            sorted(NPC_REACHABLE_BEATS),
            sorted(NPC_SELECTION_GAP_BEATS),
            sorted(NPC_UNREACHABLE_BEATS),
        ),
    )
    # Data-driven partition: a manifest with per-beat anchor evidence overrides
    # the fallback and carries the probe-measured distances.
    npc_manifest = {
        "beats": [
            {
                "id": "S22",
                "status": "not_attempted",
                "evidence": {
                    "anchor": "lounge",
                    "spawn_distance_m": 85.4,
                    "probe_measured_nearest_m": 1.6,
                },
            },
            {
                "id": "S23",
                "status": "not_attempted",
                "evidence": {
                    "anchor": "lounge",
                    "spawn_distance_m": 85.4,
                    "probe_measured_nearest_m": 1.6,
                },
            },
            {
                "id": "S19",
                "status": "not_attempted",
                "evidence": {
                    "anchor": "portico",
                    "spawn_distance_m": 85.4,
                    "probe_measured_nearest_m": 54.0,
                },
            },
            {
                "id": "S20",
                "status": "not_attempted",
                "evidence": {
                    "anchor": "terrace",
                    "spawn_distance_m": 85.4,
                    "probe_measured_nearest_m": 49.4,
                },
            },
        ]
    }
    npc_bd = npc_breakdown(npc_manifest)
    check(
        npc_bd["reachable"] == {"S22", "S23"}
        and npc_bd["gap"] == {"S19", "S20"}
        and npc_bd["measurement"]["derived_from"] == "manifest",
        "manifest anchor evidence derives the NPC reachable/selection-gap partition",
        "reachable=%s gap=%s derived=%s"
        % (
            sorted(npc_bd["reachable"]),
            sorted(npc_bd["gap"]),
            npc_bd["measurement"]["derived_from"],
        ),
    )
    # The manifest records one-decimal probe distances; closeness within half a
    # decimal step proves the values survived (exact float == is avoided).
    s19_m = npc_bd["measurement"]["probe_measured_nearest_m"].get("S19")
    s20_m = npc_bd["measurement"]["probe_measured_nearest_m"].get("S20")
    check(
        isinstance(s19_m, (int, float))
        and isinstance(s20_m, (int, float))
        and abs(s19_m - 54.0) < 0.051
        and abs(s20_m - 49.4) < 0.051,
        "manifest probe distances survive into the measurement (54.0 / 49.4 m)",
        str(npc_bd["measurement"]["probe_measured_nearest_m"]),
    )
    check(
        {b for r in report["rows"] for b in r["beats"]} == set(BEAT_IDS),
        "report preserves the full 27-beat coverage",
    )

    # Token gate: nothing may be emitted without a played run.
    none_tokens = emit_tokens({"route_claim": "none"}, [])
    check(
        none_tokens["tokens_emitted"] == 0 and none_tokens["tokens"] == {},
        "staged/driver run emits zero tokens",
    )
    played_tokens = emit_tokens({"route_claim": "played"}, [])
    check(
        played_tokens["tokens_emitted"] == 0 and played_tokens["tokens"] == {},
        "played claim alone still emits no invented tokens",
    )
    check(
        all(t not in TOKEN_VOCAB for r in report["rows"] for t in [r["token"]] if t),
        "no row carries a PASS/DELTA/MISSING/HARD_LIMIT/N/A-route token",
    )

    # ---- manifest coverage (tat2.route_driver/2 beats[]) -------------------
    def manifest_with(status: str, beats: list[str] | None = None) -> dict:
        ids = beats if beats is not None else BEAT_IDS
        return {
            "beats": [{"id": b, "status": status} for b in ids],
            "route_claim": "none",
        }

    rep_all = build_report(manifest_with("driven"))
    check(
        rep_all["rows_covered"] == 120
        and rep_all["row_coverage"]["not_attempted"] == 0,
        "a 27/27 driven manifest covers all 120 rows",
        str(rep_all["row_coverage"]),
    )
    rep_none = build_report(manifest_with("not_attempted"))
    check(
        rep_none["rows_covered"] == 0
        and rep_none["row_coverage"]["not_attempted"] == 120,
        "a not_attempted manifest covers zero rows",
        str(rep_none["row_coverage"]),
    )
    rep_empty = build_report(None)
    check(
        rep_empty["rows_covered"] == 0 and rep_empty["row_coverage"]["absent"] == 120,
        "no manifest reports every row absent (not covered)",
        str(rep_empty["row_coverage"]),
    )
    rep_s24 = build_report(manifest_with("driven", ["S24"]))
    expect_s24 = {r for r, beats in ROW_BEATS.items() if "S24" in beats}
    got_s24 = {r["row_id"] for r in rep_s24["rows"] if r["capture_status"] == "driven"}
    check(
        got_s24 == expect_s24,
        "one driven beat covers exactly the rows bound to it (S24)",
        "got=%s expect=%s" % (sorted(got_s24), sorted(expect_s24)),
    )
    rep_partial = build_report(
        {
            "beats": [
                {"id": "S24", "status": "driven_partial"},
                {"id": "S13", "status": "blocked"},
            ],
            "route_claim": "none",
        }
    )
    check(
        rep_partial["row_coverage"]["driven_partial"] > 0
        and rep_partial["row_coverage"]["blocked"] > 0
        and rep_partial["row_coverage"]["driven"] == 0,
        "partial ranks below driven and blocked below partial",
        str(rep_partial["row_coverage"]),
    )
    check(
        all(r["capture_status"] in CAPTURE_RANK + ["absent"] for r in rep_all["rows"]),
        "every row carries a capture status from the fixed vocabulary",
    )
    check(
        sum(rep_all["row_coverage"].values()) == 120
        and sum(rep_partial["row_coverage"].values()) == 120,
        "coverage tallies sum to 120 rows",
    )

    ok = fails == 0
    print(
        "P0B_ROUTE_STATS_SELFTEST %s checks=%d fails=%d rows=%d beats=%d"
        % ("PASS" if ok else "FAIL", checks, fails, len(ROW_BEATS), len(BEAT_IDS))
    )
    return 0 if ok else 1


def summary(manifest: dict | None) -> int:
    report = build_report(manifest)
    print(
        "P0B_ROUTE_STATS rows=%d beats=%d rows_with_beats=%d rows_without=%d tokens_emitted=%d route_claim=%s"
        % (
            report["row_count"],
            report["beat_count"],
            report["rows_with_beats"],
            report["rows_without_beats"],
            report["tokens_emitted"],
            report["route_claim"],
        )
    )
    measurement = report["npc_measurement"]
    print(
        "P0B_ROUTE_STATS npc_measurement guards=%d civilians=%d spawn_distance_m=%.1f reachable=%s selection_gap=%s derived_from=%s"
        % (
            measurement["guards"],
            measurement["civilians"],
            measurement["spawn_distance_m"],
            ",".join(measurement["reachable_beats"]),
            ",".join(measurement["selection_gap_beats"]),
            measurement["derived_from"],
        )
    )
    cov = report["row_coverage"]
    print(
        "P0B_ROUTE_STATS coverage driven=%d partial=%d blocked=%d unreachable=%d not_attempted=%d absent=%d rows_covered=%d"
        % (
            cov["driven"],
            cov["driven_partial"],
            cov["blocked"],
            cov["unreachable"],
            cov["not_attempted"],
            cov["absent"],
            report["rows_covered"],
        )
    )
    by_pillar = {p: {"covered": 0, "total": 0} for p in PILLAR_COUNTS}
    for row in report["rows"]:
        by_pillar[row["pillar"]]["total"] += 1
        if row["capture_status"] in ("driven", "driven_partial"):
            by_pillar[row["pillar"]]["covered"] += 1
    print(
        "P0B_ROUTE_STATS coverage_by_pillar "
        + " ".join(
            "%s=%d/%d" % (p, v["covered"], v["total"]) for p, v in by_pillar.items()
        )
    )
    print("P0B_ROUTE_STATS token_policy %s" % report["token_policy"])
    return 0


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(
        description="27-beat -> 120-row route scorer scaffold (emits no tokens without a played run)"
    )
    ap.add_argument(
        "--self-test",
        action="store_true",
        help="validate the mapping and the zero-token gate",
    )
    ap.add_argument(
        "--manifest", help="route driver/capture manifest to read (optional)"
    )
    ap.add_argument("--out", help="write the mapping report JSON here")
    args = ap.parse_args(argv)

    if args.self_test:
        return self_test()

    manifest = None
    if args.manifest:
        p = Path(args.manifest)
        if not p.is_file():
            print("P0B_ROUTE_STATS FAIL: manifest not found: %s" % p, file=sys.stderr)
            return 1
        manifest = json.loads(p.read_text(encoding="utf-8"))
        manifest["_source"] = str(p)
    if args.out:
        report = build_report(manifest)
        out = Path(args.out)
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
        print(
            "P0B_ROUTE_STATS wrote %s rows=%d tokens_emitted=0"
            % (out, report["row_count"])
        )
    return summary(manifest)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
