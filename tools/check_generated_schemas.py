#!/usr/bin/env python3
"""Fail-closed schema manifest check for generated JSON (BETA-03).

Reads tools/generated_schemas.json and asserts:

* every `required` file exists under game/data/generated and its top-level
  `schema` equals the expected value;
* every generated JSON file that carries a `schema` field names a schema in
  the manifest `allowed` list (unknown schemas fail);
* the manifest itself is versioned (`tat2.generated_schemas/1`).

Exit 0 only when all checks pass. Missing/unknown schemas fail closed, so a
coordinated baseline refresh cannot bless a wrong-schema output without this
gate failing (the four dedicated verifiers wired into `make audit` provide the
deep invariant checks for their files).
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GENERATED = ROOT / "game" / "data" / "generated"
MANIFEST = ROOT / "tools" / "generated_schemas.json"
EXPECTED_MANIFEST_SCHEMA = "tat2.generated_schemas/1"


def main() -> int:
    failures: list[str] = []
    if not MANIFEST.is_file():
        print(f"FAIL: missing schema manifest {MANIFEST}")
        return 1
    try:
        manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001
        print(f"FAIL: cannot parse {MANIFEST}: {exc}")
        return 1
    if manifest.get("schema") != EXPECTED_MANIFEST_SCHEMA:
        print(
            f"FAIL: schema manifest schema={manifest.get('schema')!r} "
            f"expected {EXPECTED_MANIFEST_SCHEMA!r}"
        )
        return 1
    required = manifest.get("required")
    allowed = manifest.get("allowed")
    if not isinstance(required, dict) or not isinstance(allowed, list):
        print("FAIL: schema manifest needs 'required' object and 'allowed' list")
        return 1
    for entry in allowed:
        if not isinstance(entry, str):
            print(f"FAIL: schema manifest 'allowed' entry is not a string: {entry!r}")
            return 1
    allowed_set = set(allowed)

    for rel, expected in sorted(required.items()):
        path = GENERATED / rel
        if not path.is_file():
            failures.append(f"missing required generated file {rel}")
            continue
        try:
            doc = json.loads(path.read_text(encoding="utf-8"))
        except Exception as exc:  # noqa: BLE001
            failures.append(f"{rel}: not valid JSON: {exc}")
            continue
        if not isinstance(doc, dict):
            failures.append(f"{rel}: top-level JSON is not an object")
            continue
        actual = doc.get("schema")
        if actual != expected:
            failures.append(f"{rel}: schema={actual!r} expected {expected!r}")
        elif actual not in allowed_set:
            failures.append(f"{rel}: schema {actual!r} not in allowed list")

    # S-RE-02 (#86): spawners.json `sources` is Array[String] of extracted
    # bucket paths (provenance only); spawn records live in `buckets`. A dict
    # record here must fail closed so a future consumer cannot crash on it.
    # Missing file, non-object document, or missing key all fail closed too.
    spawners = GENERATED / "gameplay" / "spawners.json"
    if not spawners.is_file():
        failures.append("missing required generated file gameplay/spawners.json")
    else:
        try:
            sdoc = json.loads(spawners.read_text(encoding="utf-8"))
        except Exception as exc:  # noqa: BLE001
            failures.append(f"gameplay/spawners.json: not valid JSON: {exc}")
            sdoc = None
        if sdoc is None:
            pass  # Parse failure already reported above.
        elif not isinstance(sdoc, dict):
            failures.append("gameplay/spawners.json: top-level JSON is not an object")
        elif "sources" not in sdoc:
            failures.append(
                "gameplay/spawners.json: missing required 'sources' key "
                "(Array[String] of extracted bucket paths)"
            )
        else:
            sources = sdoc.get("sources")
            if not isinstance(sources, list) or not all(
                isinstance(s, str) for s in sources
            ):
                failures.append(
                    "gameplay/spawners.json: 'sources' must be Array[String] "
                    "(extracted bucket paths; records live in 'buckets')"
                )

    # Reject unknown schemas anywhere under generated/. An unreadable file
    # outside `required` is a failure too (there is no schema to validate
    # it against); required files already reported their parse failure above.
    for path in sorted(GENERATED.rglob("*.json")):
        rel = str(path.relative_to(GENERATED))
        try:
            doc = json.loads(path.read_text(encoding="utf-8"))
        except Exception as exc:  # noqa: BLE001
            if rel not in required:
                failures.append(f"{rel}: not valid JSON ({exc})")
            continue
        if not isinstance(doc, dict) or "schema" not in doc:
            continue
        schema = doc.get("schema")
        if schema not in allowed_set:
            if rel not in required:
                failures.append(f"{rel}: unknown schema {schema!r}")
            elif required.get(rel) != schema:
                # Already reported above; keep the unknown-schema signal too.
                failures.append(f"{rel}: unknown schema {schema!r}")

    if failures:
        print(f"GENERATED_SCHEMAS FAILED: {len(failures)} failure(s)")
        for item in failures[:20]:
            print(f"FAIL: {item}")
        return 1
    print(f"GENERATED_SCHEMAS PASS files={len(required)} allowed={len(allowed_set)}")
    return check_key_contracts()


def check_key_contracts() -> int:
    """Top-level key contract for schema-less runtime payloads (#128).

    Schema stamping alone cannot catch a key rename: the schema field stays
    valid while the runtime reads a missing key. This pins the exact
    top-level key set of every schema-less fixed-shape payload in
    tools/generated_key_contracts.json. A rename, add, or drop fails here,
    not in Godot at runtime. Producer lanes that add keys extend the
    manifest deliberately. Census-shaped files (materials.json) and
    verifier-owned trees (tables/**, levels, localization, videos,
    mesh_materials*) are excluded on purpose; see the manifest note.
    """
    failures: list[str] = []
    manifest_path = MANIFEST.parent / "generated_key_contracts.json"
    if not manifest_path.is_file():
        print(f"FAIL: missing key-contract manifest {manifest_path}")
        return 1
    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001
        print(f"FAIL: cannot parse {manifest_path}: {exc}")
        return 1
    if manifest.get("schema") != "tat2.key_contracts/1":
        print(
            f"FAIL: key-contract manifest schema={manifest.get('schema')!r} "
            "expected 'tat2.key_contracts/1'"
        )
        return 1
    contracts = manifest.get("files")
    if not isinstance(contracts, dict) or not contracts:
        print("FAIL: key-contract manifest needs a non-empty 'files' object")
        return 1
    total_keys = 0
    for rel in sorted(contracts):
        expected = contracts[rel]
        if not isinstance(expected, list) or not all(
            isinstance(k, str) for k in expected
        ):
            failures.append(f"{rel}: contract entry is not a string list")
            continue
        path = GENERATED / rel
        if not path.is_file():
            failures.append(f"missing key-contracted file {rel}")
            continue
        try:
            doc = json.loads(path.read_text(encoding="utf-8"))
        except Exception as exc:  # noqa: BLE001
            failures.append(f"{rel}: not valid JSON ({exc})")
            continue
        if not isinstance(doc, dict):
            failures.append(f"{rel}: top-level JSON is not an object")
            continue
        actual = sorted(doc.keys())
        if actual != sorted(expected):
            missing = sorted(set(expected) - set(actual))
            extra = sorted(set(actual) - set(expected))
            failures.append(
                f"{rel}: top-level keys drifted "
                f"(missing={missing} extra={extra}); "
                "extend tools/generated_key_contracts.json deliberately"
            )
            continue
        total_keys += len(actual)
    if failures:
        print(f"KEY_CONTRACTS FAILED: {len(failures)} failure(s)")
        for item in failures[:20]:
            print(f"FAIL: {item}")
        return 1
    print(f"KEY_CONTRACTS PASS files={len(contracts)} keys={total_keys}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
