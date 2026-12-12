#!/usr/bin/env python3
"""
Emit guard_combat.json from the shipped DA_CombatCombos asset.

Source (field-verbatim, no invented values):
  extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json
  -> [0].Properties.Combos[] = 3x {ComboName "L L",
     AbilityTags [Ability.Melee.Attack.Light, Ability.Melee.Attack.Light]}

The 3 rows are identical in the shipped dump, so step order and row choice
cannot change behaviour yet; they are still emitted in authored order so a
future distinct row fails loudly instead of being silently dropped (the
producer pins count==3 and steps==2 today, fail-closed on drift).

Consumer: game/src/ai/guard_combat.gd (combo-step selector) driven by
game/src/ai/guard_ai.gd's melee path. Selection law among the identical rows
is unproven in the shipped binary (see team02.md T02-04); the consumer
advances step 0 -> 1 -> ... mod row length and wraps, which is a no-op while
every step is Ability.Melee.Attack.Light.

Run: python3 tools/parse_guard_combat.py [--check]
"""

import json
import sys
from pathlib import Path

import producer_cli

ROOT = Path(__file__).resolve().parent.parent
SOURCE = (
    ROOT
    / "extracted"
    / "json"
    / "AI"
    / "Utility"
    / "Behaviors"
    / "Combat"
    / "DA_CombatCombos.json"
)
SCHEMA = "tat2.guard_combat/1"
PACKAGE = "/Game/AI/Utility/Behaviors/Combat/DA_CombatCombos"
EXPECTED_ROWS = 3
EXPECTED_STEPS = 2
EXPECTED_TAG = "Ability.Melee.Attack.Light"


class Fail(Exception):
    pass


def _run(out_dir: Path) -> int:
    try:
        data = json.loads(SOURCE.read_text())
    except Exception as exc:
        print(
            f"parse_guard_combat: FAIL-CLOSED unreadable source: {exc}", file=sys.stderr
        )
        return 1
    try:
        asset = data[0]
        if asset.get("Name") != "DA_CombatCombos" or asset.get("Package") != PACKAGE:
            raise Fail(
                f"unexpected asset identity: {asset.get('Name')!r} {asset.get('Package')!r}"
            )
        combos = (asset.get("Properties") or {}).get("Combos") or []
        rows = []
        for i, combo in enumerate(combos):
            tags = [
                str((t or {}).get("TagName", ""))
                for t in combo.get("AbilityTags") or []
            ]
            rows.append(
                {"combo_name": str(combo.get("ComboName", "")), "ability_tags": tags}
            )
        if len(rows) != EXPECTED_ROWS:
            raise Fail(f"Combos count drift: expected {EXPECTED_ROWS}, got {len(rows)}")
        for i, row in enumerate(rows):
            if len(row["ability_tags"]) != EXPECTED_STEPS:
                raise Fail(
                    f"combo row {i} steps drift: expected {EXPECTED_STEPS}, "
                    f"got {len(row['ability_tags'])}"
                )
            if any(t != EXPECTED_TAG for t in row["ability_tags"]):
                raise Fail(
                    f"combo row {i} tags drift from {EXPECTED_TAG}: {row['ability_tags']}"
                )
    except Fail as exc:
        print(f"parse_guard_combat: FAIL-CLOSED: {exc}", file=sys.stderr)
        return 1

    payload = {
        "schema": SCHEMA,
        "source": "extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json",
        "source_asset": PACKAGE,
        "combos": rows,
    }
    out_dir.mkdir(parents=True, exist_ok=True)
    dest = out_dir / "guard_combat.json"
    dest.write_text(json.dumps(payload, indent=2) + "\n")
    print(f"wrote {dest} rows={len(rows)} steps={EXPECTED_STEPS} tag={EXPECTED_TAG}")
    return 0


def main(argv=None) -> int:
    args = producer_cli.parse_args(
        "Emit guard_combat.json from DA_CombatCombos.",
        default_out=ROOT / "game" / "data" / "generated" / "gameplay",
        argv=argv,
    )
    if args.check:
        return producer_cli.check_build(_run, args.out_dir, "parse_guard_combat")
    return _run(args.out_dir)


if __name__ == "__main__":
    sys.exit(main())
