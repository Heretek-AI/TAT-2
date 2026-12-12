#!/usr/bin/env python3
"""A1 kept-ratio invention regression (parse_settings).

Live evidence (this session): `grep -rn KeptRatio extracted/json` = 0 hits;
Kept|Escape.*[Rr]atio|Capture.*[Rr]atio over loot/tuning dumps = 0 hits
(only hits anywhere: KeptCarriedLootValue=0 UI var on two BPUI dumps —
a displayed counter, not a ratio). parse_settings.py nevertheless
hardcoded "kept_on_escape": 1.0 / "kept_on_capture": 0.0, shipped as
authored-looking data and consumed by loot_inventory.gd.

Post-fix contract:
- payload carries NO numeric kept_on_escape/kept_on_capture literals
  (keys absent — consumer falls back to its labelled STILL_UNVERIFIED
  constants; see loot_inventory.gd kept_ratio doc).
- payload["kept_ratio_status"] records status=STILL_UNVERIFIED,
  dump_hits=0, closer=native payout leg; a counted warning prints.
- hud.gd no longer cites "authored kept_on_capture = 0.0".

Run: python3 tools/test_parse_settings_keptratio_a1.py
"""

from __future__ import annotations

import json
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

PASSED = 0


def check(condition, name, detail=""):
    global PASSED
    if not condition:
        print(f"FAIL: {name} ({detail})" if detail else f"FAIL: {name}")
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def main() -> int:
    import parse_settings

    src = (ROOT / "tools" / "parse_settings.py").read_text(encoding="utf-8")
    check(
        '"kept_on_escape": 1.0' not in src and '"kept_on_capture": 0.0' not in src,
        "producer source carries no hardcoded kept-ratio literals",
    )
    check(
        "KeptRatio" in src,
        "producer documents the 0-hit dump grep (KeptRatio) at the emit site",
    )

    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "loot_settings.json"
        rc = parse_settings._run(out)
        check(rc == 0, "parse_settings runs into temp dir", f"rc={rc}")
        payload = json.loads(out.read_text(encoding="utf-8"))
    check(
        "kept_on_escape" not in payload and "kept_on_capture" not in payload,
        "payload omits numeric kept-ratio keys (absent, not invented)",
        str({k: payload.get(k) for k in ("kept_on_escape", "kept_on_capture")}),
    )
    status = payload.get("kept_ratio_status") or {}
    check(
        status.get("status") == "STILL_UNVERIFIED" and status.get("dump_hits") == 0,
        "kept_ratio_status records STILL_UNVERIFIED + 0 dump hits",
        str(status),
    )
    check(
        "kept_ratio" in str(status.get("closer", "")),
        "kept_ratio_status names the native-payout closer",
        str(status.get("closer")),
    )
    check(
        status.get("warnings_counted", 0) >= 1,
        "kept-ratio gap is counted (warnings_counted >= 1)",
        str(status),
    )

    hud_live = ROOT / "game" / "src" / "ui" / "hud.gd"
    hud = hud_live.read_text(encoding="utf-8")
    # Clean-room M0 quarantine: hud.gd is a stub until M4 rebuilds the HUD;
    # the authored-kept-ratio labelling contract is checked against the
    # quarantined original (never edited, deleted in M9).
    hud_q = ROOT / "legacy_quarantine" / "src" / "ui" / "hud.gd"
    if hud_q.is_file():
        hud = hud_q.read_text(encoding="utf-8")
    check(
        "authored kept_on_capture" not in hud,
        "hud.gd no longer falsely cites authored kept_on_capture",
    )
    check(
        "STILL_UNVERIFIED" in hud,
        "hud.gd labels kept ratio STILL_UNVERIFIED",
    )

    print(f"PARSE_SETTINGS_KEPTRATIO_A1_TEST: PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
