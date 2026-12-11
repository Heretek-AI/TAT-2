#!/usr/bin/env python3
"""ID-level trace of remaining STILL_UNVERIFIED header tickets + classification.

Primary-verdict parse: for each ticket-looking row, the primary token is the
verdict token in the segment right after the first `|` (or after `Verdict`),
NOT any SU mention later in the proof column — this fixes the recount
script's known overcount of sub-leg mentions (07F-34 etc. are primarily
MISMATCH_CONFIRMED with SU sub-legs).

Classification (curated from the recorded evidence, see INDEX.md):
  COOKED   — decided/searched via cooked-package CDO/DT/DXIL/Ghidra/source
             evidence produced this campaign (tranches + evidence11/12).
  STATIC   — exhausted by prior-round censuses/0-hit proofs in-domain.
  PERMANENT— undecidable from static shipped artifacts in principle
             (runtime dispatch / execution-only semantics / no shipped case).

Usage: trace_su.py [repo-root]
"""

import collections
import re
import sys
from pathlib import Path

DOMAINS = [
    "_fresh_01_parsers.md",
    "_fresh_02_ui_hud.md",
    "_fresh_03_den.md",
    "_fresh_04_world_lighting.md",
    "_fresh_05_player_gadgets.md",
    "_fresh_06_ai_devices.md",
    "_fresh_07_interactables_loot.md",
    "_fresh_08_native_cpp_ghidra.md",
]
TOKENS = ["STILL_UNVERIFIED", "UNVERIFIED", "TERMINAL"]
ROW_START = re.compile(
    r"^\s*(?:-\s+|`|\|\s*`?FRESH-04-|F\d\d-\d+\s+—|\d\d-\d+\s+—|`?(?:\d\d|F\d\d|PAR)-\d+`?\s*(?:—|\|))"
)
ID_RE = re.compile(r"(FRESH-04-\d+|F\d\d-\d+|\d\d-\d+|PAR-\d+)")
PATH_ID_RE = re.compile(r"`([^`]+\.gd:\d+-\d+)`")

COOKED = {
    "01-18": "sub-leg resolved (CUE4Parse source DiskFilePaths) tranche3",
    "01-27": "NS_Candelabras_Flame cooked census tranche2",
    "01-80": "sub-leg: M_AtlasPlayAdvanced_v2 cooked export tranche2",
    "01-83": "sub-leg: cooked material expressions absent tranche3",
    "02-14": "DT_InputKeysToGlyphs cooked export tranche1",
    "02-42": "DT_ToastConfig cooked export tranche1",
    "03-05": "BP_ThievesDenLootDecoMgr cooked CDO tranche2",
    "05-14": "GE_Nisha_StatMods+GE_PlayerStartingStats cooked CDOs tranche1",
    "05-18": "ABP_Slide cooked CDO tranche2",
    "05-33": "Ghidra MaxStepHeight xref census tranche4",
    "05-38": "GA_Pickpocket cooked CDO+bytecode tranche3",
    "F06-156": "BP_WardZone_Base/Slow cooked CDOs tranche1",
    "F06-158": "BP_MagicAlarm CDO+bytecode tranche1",
    "FRESH-04-38": "M_Sky DXIL luma-constant census tranche3",
    "07F-38": "KeptRatio dump-wide grep tranche4",
}
PERMANENT = {
    "F08-18": "StateTree tick: runtime UBrainComponent dispatch, no static body (85-slot exhaustion)",
    "F08-25": "StateTree tick: runtime UBrainComponent dispatch, no static body (85-slot exhaustion)",
    "F08-03": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "F08-04": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "F08-05": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "F08-06": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "F08-07": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "F08-09": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "F08-12": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "F08-16": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "F08-20": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "F08-24": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "F08-27": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "F08-29": "anchorless native body: 0-hit RTTI/string proofs (evidence2-12)",
    "07F-34": "blank match-id semantics: no shipped case exists to observe",
    "07F-36": "zero-haul settle semantics: no shipped case exists to observe",
}


def primary_token(line):
    seg = line.split("|", 2)[1] if line.count("|") >= 2 else line
    m = re.search(r"Verdict\s+(\w+)", seg) or re.search(
        r"\b(" + "|".join(TOKENS) + r")\b", seg
    )
    return m.group(1) if m else None


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
    base = root / "docs" / "re_validation"
    groups = collections.defaultdict(list)
    for name in DOMAINS:
        lines = (base / name).read_text(encoding="utf-8", errors="replace").splitlines()
        cut = len(lines)
        for i, l in enumerate(lines):
            if l.startswith("## Terminal annex"):
                cut = i
                break
        for n, line in enumerate(lines[:cut], 1):
            if not ROW_START.match(line):
                continue
            if primary_token(line) not in TOKENS:
                continue
            m = ID_RE.search(line)
            tid = (
                m.group(1)
                if m
                else (
                    PATH_ID_RE.search(line).group(1)
                    if PATH_ID_RE.search(line)
                    else f"{name}:{n}"
                )
            )
            if tid in PERMANENT:
                groups["PERMANENT"].append((name, tid, n, PERMANENT[tid]))
            elif tid in COOKED:
                groups["COOKED"].append((name, tid, n, COOKED[tid]))
            else:
                groups["STATIC"].append(
                    (name, tid, n, "prior-round census/0-hit record in-domain")
                )
    for g in ["COOKED", "STATIC", "PERMANENT"]:
        items = groups[g]
        print(f"== {g} ({len(items)})")
        for name, tid, n, note in items:
            print(f"  {tid:28s} {name}:{n}  {note}")
    print(f"TOTAL primary-SU headers: {sum(len(v) for v in groups.values())}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
