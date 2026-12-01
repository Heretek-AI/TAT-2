#!/usr/bin/env python3
"""Shared --help/--check/--out-dir CLI for tools/parse_*.py (#134).

Before this module, 20 of 29 producers took no argv and ran the full
pipeline under ``__main__``: ``--help``, typos, and bare runs all silently
regenerated the shared generated tree (this audit dirtied main-checkout
mtimes this way). Every producer now funnels through here:

* ``--help`` prints usage and runs nothing (argparse default);
* unknown flags exit 2 and run nothing (argparse default);
* bare runs keep today's behavior (regenerate into the default out dir),
  because ``make normalize`` invokes every producer with no argv and the
  integrator owns that path;
* ``--check`` is read-only: the producer builds into a temp dir and each
  produced file is byte-compared against the real out dir. Any missing or
  differing file exits 1 and writes nothing to the tree;
* ``--out-dir`` redirects all writes, so tests and worktrees can run a
  producer without touching the shared tree.

Producers keep their exact serialization (indent/sort_keys/trailing
newline): audit stamps hash bytes, so this module never re-serializes and
only ever byte-compares.
"""

from __future__ import annotations

import argparse
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def parse_args(
    description: str, default_out: Path, argv: list[str] | None = None
) -> argparse.Namespace:
    """Standard producer argv: --out-dir + --check (plus free --help)."""
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=default_out,
        help=f"output directory (default: {default_out})",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help=(
            "read-only: build into a temp dir and byte-compare every "
            "produced file against --out-dir; exit 1 on any missing or "
            "differing file, write nothing"
        ),
    )
    return parser.parse_args(argv)


def check_tree(built: Path, real: Path, label: str) -> int:
    """Byte-compare every file built under *built* against *real*."""
    built_files = sorted(p for p in built.rglob("*") if p.is_file())
    if not built_files:
        print(f"{label}: CHECK FAILED: producer wrote no files")
        return 1
    drift: list[str] = []
    for src in built_files:
        rel = src.relative_to(built)
        dst = real / rel
        if not dst.is_file():
            drift.append(f"{rel}: missing in {real}")
        elif src.read_bytes() != dst.read_bytes():
            drift.append(f"{rel}: differs from {real / rel}")
    if drift:
        print(f"{label}: CHECK FAILED: {len(drift)} drifted file(s)")
        for line in drift[:20]:
            print(f"  {line}")
        return 1
    print(f"{label}: CHECK PASS ({len(built_files)} file(s) identical)")
    return 0


def display(path: Path) -> str:
    """Repo-relative display label that stays valid under --check temp dirs."""
    try:
        return str(Path(path).relative_to(ROOT))
    except ValueError:
        return str(path)


def check_build(run_fn, real_root: Path, label: str) -> int:
    """Run *run_fn* into a temp dir, then byte-compare against *real_root*."""
    with tempfile.TemporaryDirectory(prefix="producer_check_") as tmp:
        rc = run_fn(Path(tmp))
        if isinstance(rc, int) and rc != 0:
            return rc
        return check_tree(Path(tmp), real_root, label)
