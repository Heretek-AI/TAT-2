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

# PAR-24: newline-escape duplicate collision — scanner escape (raw `\n`
# two-char sequence in source) vs hand row with a real newline must collide.
esc_rows = [
    {
        "key": "hud.intel",
        "text": "Intel:\\n",  # scanner-captured raw escape
        "file": "game/src/ui/hud.gd",
        "line": 100,
    }
]
esc_entries = {
    "w3.hud.intel": {
        "text": "Intel:\n",  # hand row, real newline
        "translations": {},
        "sites": [{"file": "game/src/ui/hud.gd", "line": 100}],
    }
}
esc_payload = mod.build_payload(esc_rows, {}, esc_entries)
# Depth-1 closure (2026-12-09): the Wave-4 "preserved verbatim" pin flips.
# Census over st_port.json: exactly one norm-duplicate pair in 101 keys
# (contract_table_ui.intel_n raw-escape vs w3.contract_table_ui.intel
# real-LF, both translations {}); the generated key's text is now stored
# unescaped so it is the runtime-matchable slot in ui_strings.gd's exact
# _port_by_text lookup. The dead w3 row is dropped, not preserved.
check(
    "w3.hud.intel" not in esc_payload["strings"],
    "PAR-24 newline-escape duplicate dropped in favour of generated key",
)
check(
    esc_payload["strings"]["hud.intel"]["text"] == "Intel:\n",
    "generated row text stored decoded (runtime-matchable)",
)
check(
    mod.norm_text("Intel:\\n") == mod.norm_text("Intel:\n"),
    "PAR-24 norm_text canonicalizes escape vs LF",
)

# PAR-23: census enumerates UNMARKED loc() literals (decoded) and fails
# closed on any routed nowhere. Synthetic tree keeps the test hermetic.
import tempfile

with tempfile.TemporaryDirectory() as td:
    td_root = pathlib.Path(td)
    (td_root / "ui").mkdir()
    (td_root / "ui" / "hud.gd").write_text(
        'var a = loc("Covered")\n'
        'var b = loc("Unmarked Secret")  # no PORT COPY marker\n'
        'var c = loc("Line\\nBreak")\n',
        encoding="utf-8",
    )
    unrouted = mod.census_unrouted({"Covered"}, {"Line\nBreak"}, root=td_root)
    texts = {r["text"] for r in unrouted}
    check(
        texts == {"Unmarked Secret"},
        "PAR-23 census finds unmarked loc() literal, credits port+authored",
    )
    check(
        mod.gd_unescape("Line\\nBreak") == "Line\nBreak",
        "PAR-23 GDScript unescape decodes \\n to LF before compare",
    )

# PAR-24: corrupt st_port input must raise SystemExit from the census
# loader path (authored corpus missing/corrupt fails closed, no write).
try:
    saved_root = mod.AUTHORED_ST_ROOT
    mod.AUTHORED_ST_ROOT = ROOT / "does-not-exist-stringtables"
    mod.authored_values()
    corrupt_raised = False
except SystemExit:
    corrupt_raised = True
finally:
    mod.AUTHORED_ST_ROOT = saved_root
check(corrupt_raised, "PAR-24 missing authored corpus fails closed (SystemExit)")

# PAR-24: corrupt st_port.json raises SystemExit via load_existing seam
# (main returns 2 / no write; unit level checks the seam directly).
with tempfile.TemporaryDirectory() as td:
    bad = pathlib.Path(td) / "st_port.json"
    bad.write_text("{not json", encoding="utf-8")
    try:
        mod.load_existing(bad)
        corrupt_raised = False
    except SystemExit:
        corrupt_raised = True
    check(corrupt_raised, "PAR-24 corrupt st_port.json raises SystemExit (no write)")

# PAR-23: scan() stays marker-build (table = marked literals + w3 only);
# census_unrouted() is the marker-independent fail-closed gate --check
# runs separately (02-106/02-107). Absorbing unmarked literals into scan()
# would let build_payload self-satisfy the census.
with tempfile.TemporaryDirectory() as td:
    td_root = pathlib.Path(td)
    (td_root / "hud.gd").write_text(
        'var a = loc("Marked") ## PORT COPY (no authored row)\n'
        'var b = loc("Unmarked")\n',
        encoding="utf-8",
    )
    scan_rows = mod.scan(root=td_root)
    scan_texts = {r["text"] for r in scan_rows}
    check(
        scan_texts == {"Marked"},
        "PAR-23 scan() enumerates marked literals only (census gates unmarked)",
    )
    unmarked = mod.census_unrouted(set(), set(), root=td_root)
    check(
        {r["text"] for r in unmarked} == {"Marked", "Unmarked"},
        "PAR-23 census enumerates every loc() literal regardless of marker",
    )

sys.exit(1 if fails else 0)
