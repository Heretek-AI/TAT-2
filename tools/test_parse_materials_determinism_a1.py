#!/usr/bin/env python3
"""A1-L1-04 regression: parse_materials filesystem-order determinism.

Pre-fix: tex_by_stem built by setdefault over unsorted rglob (80 colliding
stems live, first-wins by fs order), dumps/sidecars scanned unsorted, outputs
json.dumps without sort_keys. Post-fix contract: scans are sorted() and all
three outputs dump with sort_keys=True (byte-stable across checkouts).

Run: python3 tools/test_parse_materials_determinism_a1.py
"""

from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_materials.py"
SRC = PRODUCER.read_text()

PASSED = 0


def check(condition, name, detail=""):
    global PASSED
    if not condition:
        print(f"FAIL: {name} ({detail})" if detail else f"FAIL: {name}")
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def load_producer():
    sys.path.insert(0, str(ROOT / "tools"))
    spec = importlib.util.spec_from_file_location("parse_materials_det_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    mod = load_producer()

    check(
        "sorted(EX_ASSETS.rglob" in SRC,
        "A1-L1-04: PNG scan sorted (tex_by_stem first-wins is deterministic)",
    )
    check(
        "sorted(EX_JSON.rglob" in SRC,
        "A1-L1-04: material dump scan sorted",
    )
    check(
        'sorted(EX_ASSETS.rglob("*.materials.json")' in SRC,
        "A1-L1-04: mesh sidecar scan sorted",
    )
    for name in ("materials.json", "mesh_materials", "provenance"):
        pass
    dumps = [
        ln
        for ln in SRC.splitlines()
        if "json.dumps(out" in ln or "json.dumps(mesh_mats" in ln
    ]
    check(
        len(dumps) == 3 and all("sort_keys=True" in ln for ln in dumps),
        "A1-L1-04: all three outputs dump sort_keys=True",
        str(dumps),
    )

    # Behavioural leg: tex_by_stem tie-break helper picks deterministically.
    helper = getattr(mod, "build_tex_by_stem", None)
    check(callable(helper), "A1-L1-04: build_tex_by_stem helper exists")
    import tempfile

    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        (root / "b").mkdir(parents=True)
        (root / "a").mkdir(parents=True)
        (root / "b" / "T_White.png").write_bytes(b"x")
        (root / "a" / "T_White.png").write_bytes(b"x")
        (root / "a" / "T_Other.png").write_bytes(b"x")
        got = helper(root)
        check(
            got.get("t_white", "").endswith("/a/T_White.png"),
            "A1-L1-04: colliding stem resolves to lexicographically-first path",
            str(got),
        )
        check("t_other" in got, "A1-L1-04: non-colliding stem present")

    print(f"PARSE_MATERIALS_DETERMINISM_A1_TEST: PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
