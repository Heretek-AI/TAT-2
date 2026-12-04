#!/usr/bin/env python3
"""Pins for the Lane 8 zipwire reload / player-anim consumer contract.

Run with: ``python3 tools/test_anim_consumer_pins.py``

Covers, against the real generated data (stdlib only, no Godot):

* every 1P/gear/3P-crank clip referenced by the consumer tables in
  ``game/src/core/animation_library.gd`` (``FP_CLIPS``, ``FP_TOOL_CLIPS``,
  ``GEAR_CLIPS``, ``TP_CRANK_CLIPS``) exists in both
  ``anims_manifest.json`` and ``anims_meta.json``;
* the authored reload pairings the crank code path depends on: the 1P
  ``AN_ThiefNisha_Zipwire__Reload_Montage`` (UpperBody, CrankStart/Loop/
  Finish) drives ``AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Montage``
  through its ``ToolAnimationEvent`` notify, and ``GEAR_CLIPS`` start is
  exactly that tool montage; the 3P ``AN_Zipwire_Crank_Montage`` drives the
  Thief-path gear montage of the same shape;
* the Lane 8 verdict inputs: ``AN_ThiefNisha_Zipwire_Dangle_Idle`` and the
  full 1P ``AN_ThiefNisha_Zipwire__Reload_Montage`` are parsed (manifest +
  meta present) but bound by no consumer table. The ``#277`` census/metadata
  tables (``PLAYED_MONTAGE_LENGTHS`` / ``UNUSED_MONTAGE_FAMILIES``) describe a
  clip, so they are excluded from the consumer scan; the full 1P montage is
  pinned as a census entry while remaining unconsumed.

Value pins use the exact authored numbers so a silent producer or table
change fails here, not in Godot at runtime. Guard tables (``CLUB_CLIPS`` /
``HA_CLIPS`` / ``LANTERN_CLIPS``) are out of scope: the known
``AN_GuardEnforcer_Lantern_VigilantSuspicious_Search`` manifest gap belongs
to the guard lane and is reported in the Lane 8 write-up, not pinned here.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LIB = ROOT / "game" / "src" / "core" / "animation_library.gd"
MANIFEST = ROOT / "game" / "data" / "generated" / "anims_manifest.json"
META = ROOT / "game" / "data" / "generated" / "anims_meta.json"

PASSED = 0


def check(condition: bool, name: str, detail: str = "") -> None:
    global PASSED
    if not condition:
        message = f"FAIL: {name}"
        if detail:
            message += f" ({detail})"
        print(message)
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def _table_block(src: str, name: str) -> str:
    """Raw text of a ``const NAME := { ... }`` table block."""
    start = src.find(f"const {name}")
    if start < 0:
        raise SystemExit(f"FAIL: table {name} not found in animation_library.gd")
    brace = src.find("{", start)
    depth = 0
    for i in range(brace, len(src)):
        if src[i] == "{":
            depth += 1
        elif src[i] == "}":
            depth -= 1
            if depth == 0:
                return src[brace : i + 1]
    raise SystemExit(f"FAIL: table {name} block does not terminate")


def _strip_metadata_tables(src: str, names: tuple[str, ...]) -> str:
    """Source with the ``#277`` census/metadata tables removed.

    ``PLAYED_MONTAGE_LENGTHS`` and ``UNUSED_MONTAGE_FAMILIES`` name clips to
    describe or verify them; they are not consumers. Leaving them in the scan
    made the parsed-but-unconsumed assertion fail once the lane recorded the 1P
    reload montage in the census, even though no consumer table binds it.
    """
    for name in names:
        src = src.replace(_table_block(src, name), "")
    return src


def main() -> int:
    src = LIB.read_text(encoding="utf-8")
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    meta = json.loads(META.read_text(encoding="utf-8"))

    manifest_names = {
        e["animation"]
        for e in manifest.get("entries", [])
        if isinstance(e, dict) and isinstance(e.get("animation"), str)
    }
    meta_clips = meta.get("clips", {})
    check(isinstance(meta_clips, dict) and len(meta_clips) > 0, "meta clips present")

    consumed_all = set(
        re.findall(
            r'"(AN_[^"]+)"',
            _strip_metadata_tables(
                src, ("PLAYED_MONTAGE_LENGTHS", "UNUSED_MONTAGE_FAMILIES")
            ),
        )
    )
    played_census = _table_block(src, "PLAYED_MONTAGE_LENGTHS")

    lane_tables = ["FP_CLIPS", "FP_TOOL_CLIPS", "GEAR_CLIPS", "TP_CRANK_CLIPS"]
    lane_clips: dict[str, str] = {}
    for table in lane_tables:
        for clip in re.findall(r'"(AN_[^"]+)"', _table_block(src, table)):
            lane_clips.setdefault(clip, table)
    check(len(lane_clips) > 0, "lane tables parsed")

    for clip in sorted(lane_clips):
        check(clip in manifest_names, f"table clip in manifest: {clip}")
        check(clip in meta_clips, f"table clip in meta: {clip}")

    # 1P crank role resolves to the loop excerpt, played looped.
    fp_tools = _table_block(src, "FP_TOOL_CLIPS")
    check(
        "zipwire_crank" in fp_tools
        and '"clip": "AN_ThiefNisha_Zipwire__Reload_Loop"' in fp_tools
        and '"loop": true' in fp_tools,
        "zipwire_crank role maps to Reload_Loop looped",
    )
    loop_meta = meta_clips.get("AN_ThiefNisha_Zipwire__Reload_Loop", {})
    check(loop_meta.get("kind") == "sequence", "Reload_Loop is a sequence")
    check(
        abs(float(loop_meta.get("length", -1.0)) - 1.333333) < 1e-6,
        "Reload_Loop length 1.333333",
    )

    # Authored 1P reload montage: sections, slot, and the gear-driving notify.
    montage = meta_clips.get("AN_ThiefNisha_Zipwire__Reload_Montage", {})
    check(montage.get("kind") == "montage", "1P Reload_Montage is a montage")
    check(
        abs(float(montage.get("length", -1.0)) - 4.353333) < 1e-6,
        "1P Reload_Montage length 4.353333",
    )
    check(montage.get("slots") == ["UpperBody"], "1P Reload_Montage slot UpperBody")
    sections = [
        (
            s.get("name"),
            round(float(s.get("start", -1)), 6),
            round(float(s.get("end", -1)), 6),
        )
        for s in montage.get("sections", [])
        if isinstance(s, dict)
    ]
    check(
        sections
        == [
            ("CrankStart", 0.0, 2.416667),
            ("CrankLoop", 2.416667, 3.416667),
            ("CrankFinish", 3.416667, 4.353333),
        ],
        "1P Reload_Montage sections CrankStart/Loop/Finish",
        str(sections),
    )
    notifies = montage.get("notifies", [])
    check(len(notifies) == 1, "1P Reload_Montage has one notify")
    notify = notifies[0] if notifies else {}
    check(
        notify.get("class") == "AnimNotifyState_ToolAnimationEvent_C"
        and abs(float(notify.get("time", -1.0)) - 0.0) < 1e-6
        and abs(float(notify.get("duration", -1.0)) - 3.416667) < 1e-6,
        "1P Reload_Montage ToolAnimationEvent at 0 dur 3.416667",
        str(notify),
    )
    payload = notify.get("payload", {}) if isinstance(notify, dict) else {}
    tool_montage = payload.get("ToolMontage", "")
    check(
        tool_montage == "AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Montage"
        and payload.get("FinishMontageSectionName") == "Finish",
        "1P Reload_Montage drives ThiefNisha gear montage to Finish",
        str(payload),
    )

    # Consumer gear start must be exactly the notify-driven tool montage.
    gear = _table_block(src, "GEAR_CLIPS")
    check(
        "zipwire_gear_reload_start" in gear
        and '"clip": "AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Montage"' in gear,
        "GEAR_CLIPS start is the notify-driven gear montage",
    )
    check(
        "AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Loop" in gear,
        "GEAR_CLIPS loop is the gear Reload_Loop",
    )
    gear_start_meta = meta_clips.get(
        "AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Montage", {}
    )
    check(
        abs(float(gear_start_meta.get("length", -1.0)) - 4.353333) < 1e-6,
        "gear start montage length 4.353333",
    )
    gear_sections = [
        (
            s.get("name"),
            round(float(s.get("start", -1)), 6),
            round(float(s.get("end", -1)), 6),
        )
        for s in gear_start_meta.get("sections", [])
        if isinstance(s, dict)
    ]
    check(
        gear_sections
        == [
            ("Default", 0.0, 2.416667),
            ("Loop", 2.416667, 3.416667),
            ("Finish", 3.416667, 4.353333),
        ],
        "gear start montage sections Default/Loop/Finish",
        str(gear_sections),
    )

    # 3P crank montage: same contract shape on the Thief-path pair.
    crank3p = meta_clips.get("AN_Zipwire_Crank_Montage", {})
    check(
        abs(float(crank3p.get("length", -1.0)) - 4.666666) < 1e-6,
        "3P Crank_Montage length 4.666666",
    )
    check(crank3p.get("slots") == ["UpperBody"], "3P Crank_Montage slot UpperBody")
    crank_sections = [
        (
            s.get("name"),
            round(float(s.get("start", -1)), 6),
            round(float(s.get("end", -1)), 6),
        )
        for s in crank3p.get("sections", [])
        if isinstance(s, dict)
    ]
    check(
        crank_sections
        == [
            ("CrankStart", 0.0, 2.240913),
            ("CrankLoop", 2.240913, 3.6),
            ("CrankFinish", 3.6, 4.666666),
        ],
        "3P Crank_Montage sections CrankStart/Loop/Finish",
        str(crank_sections),
    )
    crank_notifies = crank3p.get("notifies", [])
    check(len(crank_notifies) == 1, "3P Crank_Montage has one notify")
    crank_payload = crank_notifies[0].get("payload", {}) if crank_notifies else {}
    check(
        crank_payload.get("ToolMontage") == "AN_Zipwire__Gear_Zipwire_Reload_Montage"
        and crank_payload.get("FinishMontageSectionName") == "Finish",
        "3P Crank_Montage drives Thief-path gear montage to Finish",
        str(crank_payload),
    )

    # Parsed-but-unconsumed: hang pose and full 1P montage exist but no
    # consumer table references them (the port holds CastIdle on hang and
    # loops the Reload_Loop excerpt for the whole 6 s crank). The full 1P
    # montage is named by the played-montage census (it is the source montage
    # whose Loop section plays), which is why the census tables are excluded
    # from the consumer scan above.
    for clip in (
        "AN_ThiefNisha_Zipwire_Dangle_Idle",
        "AN_ThiefNisha_Zipwire__Reload_Montage",
    ):
        check(clip in manifest_names, f"parsed: {clip} in manifest")
        check(clip in meta_clips, f"parsed: {clip} in meta")
        check(clip not in consumed_all, f"unconsumed: {clip} in no consumer table")
    check(
        '"AN_ThiefNisha_Zipwire__Reload_Montage"' in played_census,
        "full 1P montage is a played-montage census entry, not a consumer",
    )
    check(
        '"AN_ThiefNisha_Zipwire_Dangle_Idle"' not in played_census,
        "Dangle_Idle is absent from the played-montage census",
    )

    print(f"ANIM_CONSUMER_PINS SUMMARY: passed={PASSED}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
