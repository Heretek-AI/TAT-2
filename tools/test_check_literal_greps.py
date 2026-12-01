#!/usr/bin/env python3
"""Regression tests for tools/check_literal_greps.py flock allowlist (G-06).

The flock gate is an allowlist, not a `-c` denylist: a direct `-c` token is a
hit, and so is any dynamism (command substitution, backticks, ANSI-C quoting)
or the standalone expansion of a variable assigned through one of those
(`FLC="$(printf '%s' -c)"` produced `-c` with no literal token). Only static
tokens, attached values (`--tag=$TAG`, `$ROOT/tools/godot`) and standalone
expansions of statically-assigned variables (`$LOCK`, `${LAUNCH[@]}`,
integer-domain `$((...))`) pass.

Run with: ``python3 tools/test_check_literal_greps.py`` (also picked up by
``make test-producers``, which runs every ``tools/test_*.py``).
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from check_literal_greps import collect_tainted_vars, scan_flock_text


def _expect_hit(name: str, text: str, tag: str | None = None) -> None:
    hits = scan_flock_text(text)
    assert hits, f"{name}: expected a flock hit, got clean"
    if tag is not None:
        assert any(h[1].endswith(tag) for h in hits), (
            f"{name}: expected tag {tag}, got {[h[1] for h in hits]}"
        )


def _expect_clean(name: str, text: str) -> None:
    hits = scan_flock_text(text)
    assert not hits, f"{name}: expected clean, got {hits}"


def main() -> int:
    # Direct and literal-indirect forms (the old denylist, kept).
    _expect_hit("direct -c", 'LOCK=/tmp/x.lock\nflock "$LOCK" sh -c "echo hi"\n')
    _expect_hit(
        "indirect literal",
        'FLC=-c\nflock "$LOCK" "$FLC" timeout 10 true\n',
        "[indirect]",
    )
    # G-06 regression sample: the option is produced by command substitution,
    # so no literal `-c` exists anywhere; the old gate stayed green on this.
    _expect_hit(
        "indirect-dynamic FLC=$(...)",
        'FLC="$(printf \'%s\' -c)"\nflock "$LOCK" "$FLC" timeout 10 true\n',
        "[indirect-dynamic]",
    )
    assert "FLC" in collect_tainted_vars("FLC=\"$(printf '%s' -c)\"\n")
    _expect_hit(
        "direct command substitution",
        "flock \"$LOCK\" $(printf '%s' -c) timeout 10 true\n",
        "[dynamic]",
    )
    _expect_hit(
        "direct backticks",
        "flock \"$LOCK\" `printf '%s' -c` timeout 10 true\n",
        "[dynamic]",
    )
    _expect_hit(
        "direct ANSI-C",
        "flock \"$LOCK\" $'\\x2dc' timeout 10 true\n",
        "[dynamic]",
    )

    # Legitimate shapes must stay clean: static commands, attached values
    # (`--tag=$TAG`, `$ROOT/tools/godot`), static arrays, the ROOT idiom,
    # integer-domain arithmetic, and non-command mentions of `flock`.
    _expect_clean(
        "static command",
        'LOCK=/tmp/x.lock\nflock "$LOCK" timeout 600 tools/godot --headless\n',
    )
    _expect_clean(
        "static launcher array",
        'LAUNCH=(xvfb-run -a)\nflock /tmp/x.lock "${LAUNCH[@]}" timeout 30 tools/godot\n',
    )
    _expect_clean(
        "attached tainted value",
        'TAG="$(date -u +%Y%m%dT%H%M%SZ)"\n'
        'flock "$LOCK" timeout 10 tools/godot -- --tag="$TAG"\n',
    )
    _expect_clean(
        "ROOT idiom plus path prefix",
        'ROOT="$(cd "$(dirname "$0")" && pwd)"\n'
        'flock "$LOCK" timeout 10 "$ROOT/tools/godot"\n',
    )
    assert "ROOT" not in collect_tainted_vars('ROOT="$(cd "$(dirname "$0")" && pwd)"\n')
    _expect_clean(
        "integer arithmetic",
        'SECS=$((10#$SECS))\nflock "$LOCK" timeout "$SECS" tools/godot\n',
    )
    assert "SECS" not in collect_tainted_vars("SECS=$((10#$SECS))\n")
    _expect_clean(
        "chmod stub target is not an invocation",
        'P0B_STUB="$(mktemp -d)"\nchmod +x "$P0B_STUB/flock"\n',
    )
    _expect_clean(
        "redirection target is not an invocation",
        'STUB="$(mktemp -d)"\n} >"$STUB/flock"\n',
    )

    print("CHECK_LITERAL_GREPS_TEST PASS checks=15")
    return 0


if __name__ == "__main__":
    sys.exit(main())
