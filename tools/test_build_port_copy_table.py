#!/usr/bin/env python3
"""Sprint Wave-3: build_port_copy_table preserves hand-registered entries.

`w3.`-prefixed entries in st_port.json cover live `loc()` literals that carry
no `## PORT COPY (no authored row)` marker, so the scanner cannot see them.
Regeneration must preserve them (text + translations + sites) instead of
silently dropping routed strings; a hand entry whose exact text is also
scanner-produced under a generated key is a duplicate and is dropped in
favour of the generated key.
"""

from __future__ import annotations

import importlib.util
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location(
    "build_port_copy_table", ROOT / "tools" / "build_port_copy_table.py"
)
mod = importlib.util.module_from_spec(spec)
assert spec is not None and spec.loader is not None
spec.loader.exec_module(mod)

fails = 0


def check(cond: bool, msg: str) -> None:
    global fails
    if cond:
        print("PASS:", msg)
    else:
        fails += 1
        print("FAIL:", msg)


# Scanner sees one marked literal; the table also carries two hand entries:
# one unique (unmarked literal) and one duplicate of the generated text.
rows = [
    {
        "key": "hud.clue_s_s",
        "text": "CLUE — %s: %s",
        "file": "game/src/ui/hud.gd",
        "line": 3500,
    }
]
existing_entries = {
    "hud.clue_s_s": {
        "text": "CLUE — %s: %s",
        "translations": {},
        "sites": [{"file": "game/src/ui/hud.gd", "line": 3500}],
    },
    "w3.hud.lv_d": {
        "text": " — LV %d",
        "translations": {"fr": " — NV %d"},
        "sites": [{"file": "game/src/ui/hud.gd", "line": 4123}],
    },
    "w3.hud.dup_of_generated": {
        "text": "CLUE — %s: %s",
        "translations": {},
        "sites": [{"file": "game/src/ui/hud.gd", "line": 3501}],
    },
}
translations = {"hud.clue_s_s": {"fr": "INDICE — %s : %s"}}
payload = mod.build_payload(rows, translations, existing_entries)
strings = payload["strings"]

check("w3.hud.lv_d" in strings, "unique hand entry preserved across regeneration")
check(
    strings.get("w3.hud.lv_d", {}).get("translations") == {"fr": " — NV %d"},
    "hand entry translations preserved",
)
check(
    strings.get("w3.hud.lv_d", {}).get("sites")
    == [{"file": "game/src/ui/hud.gd", "line": 4123}],
    "hand entry sites preserved",
)
check(
    "w3.hud.dup_of_generated" not in strings, "exact-text duplicate hand entry dropped"
)
check(
    strings.get("hud.clue_s_s", {}).get("translations") == {"fr": "INDICE — %s : %s"},
    "generated entry translation still preserved",
)
check(payload["count"] == len(strings), "count equals key count")
check(
    payload["sites"] == sum(len(v["sites"]) for v in strings.values()),
    "sites equals total site count",
)

# Idempotence: rebuilding from the payload itself changes nothing.
payload2 = mod.build_payload(
    rows,
    {k: v["translations"] for k, v in strings.items()},
    strings,
)
check(payload2 == payload, "regeneration from own output is idempotent")

sys.exit(1 if fails else 0)
