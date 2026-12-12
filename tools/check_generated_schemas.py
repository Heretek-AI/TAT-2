#!/usr/bin/env python3
"""Fail-closed producer-key census for generated artifacts (RC-E).

Verifies the required keys exist before merge so a stale or partial
regeneration cannot slip through:

* ``cull_distance_m`` present on every ``vfx/systems.json`` record
  (``null`` = authored no-cull is legal; a *missing* key is not).
* ``SkyAtmosphereAmbientContributionColorScale`` emitted (non-null where
  authored) on weather presets — sourced from the authored
  ``BP_WeatherPreset_*`` dumps; presets whose dumps lack the property keep
  an explicit null (UE engine default), never a missing key.
* ``hearing.json`` acoustic portals cover all 287 tatlevel actors
  (285 raw Maps dumps + 2 FTUE level-instance portals).

Regenerate first (see docs/SETUP.md / Makefile normalize); this gate only
checks. Exit 0 = census satisfied; exit 1 = drift found.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GEN = ROOT / "game" / "data" / "generated"
# Test-seam aliases (tools/test_key_contracts.py sabotages these module
# globals to point at isolated copies; keep the names stable).
GENERATED = GEN
MANIFEST = ROOT / "tools" / "generated_key_contracts.json"


def load(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def check_vfx() -> list[str]:
    errors: list[str] = []
    path = GEN / "vfx" / "systems.json"
    if not path.is_file():
        return [f"missing {path.relative_to(ROOT)} (run make normalize)"]
    records = load(path).get("systems") or []
    missing = [r.get("name", "?") for r in records if "cull_distance_m" not in r]
    if missing:
        errors.append(
            f"vfx/systems.json: {len(missing)}/{len(records)} records lack "
            f"cull_distance_m key (e.g. {missing[:3]})"
        )
    print(
        f"vfx/systems.json: {len(records)} records, "
        f"cull key present on {len(records) - len(missing)}/{len(records)}, "
        f"non-null authored on {sum(1 for r in records if r.get('cull_distance_m') is not None)}"
    )
    return errors


def check_weather() -> list[str]:
    errors: list[str] = []
    authored_total = 0
    authored_ok = 0
    for path in sorted((GEN / "weather").glob("*.json")):
        if path.name == "map_weather.json":
            continue
        data = load(path)
        fog = data.get("fog")
        if not isinstance(fog, dict) or "sky_atmosphere_ambient_color_scale" not in fog:
            errors.append(
                f"weather/{path.name}: fog.sky_atmosphere_ambient_color_scale key missing"
            )
            continue
        if fog.get("sky_atmosphere_ambient_color_scale") is not None:
            authored_ok += 1
        authored_total += 1
    print(
        f"weather presets: {authored_total} files, "
        f"SkyAtmosphereAmbientContributionColorScale non-null on {authored_ok} "
        f"(authored in dumps); explicit null elsewhere is the UE default"
    )
    return errors


def check_hearing() -> list[str]:
    errors: list[str] = []
    path = GEN / "gameplay" / "hearing.json"
    if not path.is_file():
        return [f"missing {path.relative_to(ROOT)} (run make normalize)"]
    portals = (load(path).get("acoustic_portals") or {}).get("portals") or []
    if len(portals) != 287:
        errors.append(f"hearing.json: {len(portals)} acoustic portals, expected 287")
    ids = [p.get("id") for p in portals]
    if len(set(ids)) != len(ids):
        errors.append("hearing.json: duplicate acoustic-portal ids")
    print(f"hearing.json: {len(portals)} acoustic portals (287 expected)")
    return errors


def check_key_contracts() -> int:
    """Top-level key contracts (tat2.key_contracts/1) for schema-less
    fixed-shape runtime payloads. A silent top-level rename/add/drop fails
    here; deliberate producer changes must extend
    tools/generated_key_contracts.json deliberately.

    Returns 0 on pass, 1 on any drift (test seam: tools/test_key_contracts.py
    sabotages GENERATED/MANIFEST module globals and asserts rc == 1)."""
    manifest_path = MANIFEST
    if not manifest_path.is_file():
        print(f"key contracts: missing {manifest_path.relative_to(ROOT)}")
        return 1
    manifest = load(manifest_path)
    files = manifest.get("files") or {}
    errors: list[str] = []
    for rel, expected_keys in sorted(files.items()):
        path = GENERATED / rel
        if not path.is_file():
            errors.append(f"{rel}: missing (run make normalize)")
            continue
        payload = load(path)
        if not isinstance(payload, dict):
            errors.append(
                f"{rel}: top level is not a dict (got {type(payload).__name__})"
            )
            continue
        actual = set(payload.keys())
        expected = set(expected_keys)
        if actual != expected:
            missing = sorted(expected - actual)
            extra = sorted(actual - expected)
            errors.append(
                f"{rel}: key contract drift (missing={missing or '-'} "
                f"extra={extra or '-'})"
            )
    print(
        f"key contracts: {len(files)} payloads checked against "
        f"tools/generated_key_contracts.json"
    )
    for e in errors:
        print(f"  - {e}")
    return 1 if errors else 0


def main() -> int:
    errors: list[str] = []
    errors += check_vfx()
    errors += check_weather()
    errors += check_hearing()
    if check_key_contracts() != 0:
        errors.append("key contracts: drift detected (see lines above)")
    if errors:
        print("SCHEMA CENSUS FAILED:")
        for e in errors:
            print(f"  - {e}")
        return 1
    print("KEY_CONTRACTS PASS")
    print("SCHEMA CENSUS OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
