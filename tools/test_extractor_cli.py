#!/usr/bin/env python3
"""Executed regression for tat-extract CLI parsing (issue #132).

Run with: ``python3 tools/test_extractor_cli.py``

``Opts.Parse`` used to index ``a[++i]`` with no bounds check (a trailing
flag threw ``IndexOutOfRangeException``), ``int.Parse`` on ``--threads``
(``FormatException`` on non-numeric input), and had no default case or
``--help`` (a mistyped flag was silently ignored and the extractor ran
with defaults). All three are usage errors now: exit 2 with
``error: <what>`` plus usage, ``--help`` exits 0, and no ``Unhandled
exception`` escapes ``Parse``.

The error paths fail inside ``Opts.Parse``, before ``EnsureOodle`` and
before any pak mount, so the live cases below need no game install, no
Oodle lib and no network. A valid flag set is proven to still parse by
``probe --threads 4 --overwrite --help`` exiting 0; a full extraction
run is deliberately not attempted here.
"""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BIN = ROOT / "tools" / "tat-extract" / "bin" / "Release" / "net10.0" / "tat-extract"
PROGRAM = ROOT / "tools" / "tat-extract" / "Program.cs"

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


def ensure_binary() -> None:
    # Freshness gate with its own shape: rebuild via make when the binary is
    # missing or older than Program.cs. (Deliberately not shared with the
    # face-mean harness: each producer test stays standalone.)
    if BIN.is_file() and BIN.stat().st_mtime >= PROGRAM.stat().st_mtime:
        return
    print("note: extractor binary missing/stale; running make build-extractor")
    proc = subprocess.run(
        ["make", "build-extractor"],
        cwd=str(ROOT),
        capture_output=True,
        text=True,
        timeout=600,
    )
    build_ok = proc.returncode == 0 and BIN.is_file()
    if not build_ok:
        print(proc.stdout[-2000:])
        print(proc.stderr[-2000:], file=sys.stderr)
        raise SystemExit("FAIL: build-extractor did not leave a binary behind")


def run_cli(*argv: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [str(BIN), *argv],
        cwd=str(ROOT),
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        timeout=60,
    )


def check_usage_error(argv: list[str], expect: str) -> None:
    proc = run_cli(*argv)
    label = " ".join(argv)
    check(proc.returncode == 2, f"{label} exits 2", f"rc={proc.returncode}")
    combined = proc.stdout + proc.stderr
    check(
        f"error: {expect}" in proc.stderr,
        f"{label} names the fault on stderr",
        combined[-400:],
    )
    check(
        "usage: tat-extract" in combined,
        f"{label} prints usage",
        combined[-400:],
    )
    check(
        "Unhandled exception" not in combined
        and "IndexOutOfRange" not in combined
        and "FormatException" not in combined,
        f"{label} never crashes out of Parse",
        combined[-400:],
    )


def main() -> None:
    src = PROGRAM.read_text()

    # 1. Source pins: the three crash/ignore classes cannot come back.
    check("a[++i]" not in src, "no unchecked argv indexing remains in Program.cs")
    check("int.Parse(" not in src, "no int.Parse remains in Program.cs")
    check("int.TryParse(raw" in src, "--threads parses with TryParse")
    check("unknown option" in src, "unknown flags get a diagnostic")
    check("missing value for" in src, "trailing flags get a missing-value error")
    check("UsageException" in src, "usage failures are a structured exception")
    check('"--help"' in src, "--help is a recognised flag")
    check("PrintUsage()" in src, "usage text is printed for --help and errors")
    check(
        "public bool ShowHelp" in src,
        "ShowHelp is carried on Opts for the option-position --help",
    )
    # Path options must not swallow a following flag (review: --out
    # --overwrite); --filter/--threads handling is unchanged.
    check(
        src.count("rejectFlagLike: true") == 3,
        "only --game/--out/--usmap reject flag-like values",
    )
    check('Take(i, "--filter")' in src, "--filter value handling is unchanged")
    check('Take(i, "--threads")' in src, "--threads value handling is unchanged")
    # Defaults a valid invocation relies on are unchanged.
    check('Out = "extracted"' in src, 'default --out is still "extracted"')
    check(
        "Threads = Environment.ProcessorCount" in src,
        "default --threads is still the CPU count",
    )
    check("TAT_GAME" in src, "default --game still honours $TAT_GAME")

    # 2. Live error paths (Parse fails before Oodle/mount: offline-safe).
    ensure_binary()
    check_usage_error(["probe", "--game"], "missing value for --game")
    check_usage_error(["probe", "--out"], "missing value for --out")
    check_usage_error(
        ["probe", "--threads", "abc"], "invalid value for --threads: 'abc'"
    )
    check_usage_error(["probe", "--threads", "0"], "invalid value for --threads: '0'")
    check_usage_error(["probe", "--threads"], "missing value for --threads")
    check_usage_error(["probe", "--threds", "4"], "unknown option '--threds'")
    check_usage_error(["probe", "--filter", "(["], "invalid value for --filter")
    check_usage_error(["probe", "extra"], "unknown option 'extra'")
    # A following flag is not a path value: same missing-value error.
    check_usage_error(["probe", "--game", "--out"], "missing value for --game")
    check_usage_error(["probe", "--out", "--overwrite"], "missing value for --out")
    check_usage_error(["probe", "--usmap", "--overwrite"], "missing value for --usmap")
    # Short help flags are flags too, not paths.
    check_usage_error(["probe", "--out", "-h"], "missing value for --out")
    check_usage_error(["probe", "--game", "-?"], "missing value for --game")

    # 3. --help exits 0 with usage (both positions); valid flags still parse.
    for argv in (["--help"], ["-h"], ["probe", "--help"]):
        proc = run_cli(*argv)
        label = " ".join(argv)
        check(proc.returncode == 0, f"{label} exits 0", f"rc={proc.returncode}")
        check(
            "usage: tat-extract" in proc.stdout and "--threads N" in proc.stdout,
            f"{label} prints the full usage",
            proc.stdout[-300:],
        )
    proc = run_cli("probe", "--threads", "4", "--overwrite", "--help")
    check(proc.returncode == 0, "valid flags with --help exit 0")

    # Ordinary hyphen-prefixed values are still accepted (the guard only
    # rejects `--*` and the short help flags); --help short-circuits before
    # Oodle init, so acceptance is proven offline by exit 0, while a
    # rejected value would exit 2 via check_usage_error above.
    for argv in (
        ["probe", "--out", "-foo", "--help"],
        ["probe", "--filter", "--foo", "--help"],
    ):
        proc = run_cli(*argv)
        label = " ".join(argv)
        check(proc.returncode == 0, f"{label} exits 0", f"rc={proc.returncode}")
        check(
            "usage: tat-extract" in proc.stdout,
            f"{label} keeps the hyphen-prefixed value valid",
            proc.stdout[-300:],
        )

    # selftest-face-mean --help prints usage instead of running the
    # regression; the bare command still runs it (no Oodle init either way).
    for argv in (["selftest-face-mean", "--help"], ["selftest-face-mean", "-h"]):
        proc = run_cli(*argv)
        label = " ".join(argv)
        check(proc.returncode == 0, f"{label} exits 0", f"rc={proc.returncode}")
        check(
            "usage: tat-extract" in proc.stdout,
            f"{label} prints usage instead of running the self-test",
            proc.stdout[-300:],
        )
    proc = run_cli("selftest-face-mean")
    check(proc.returncode == 0, "bare selftest-face-mean still exits 0")
    check(
        "FACE_MEAN" in proc.stdout,
        "bare selftest-face-mean still runs the regression",
        proc.stdout[-300:],
    )

    # 4. Pre-existing behaviour is unchanged: no args and unknown commands.
    proc = run_cli()
    check(proc.returncode == 1, "no args still exits 1", f"rc={proc.returncode}")
    check("usage: tat-extract" in proc.stdout, "no args still prints usage")

    # 5. Post-rewrite audit 01 P1 (#458): `audio` decodes packages
    # (Exporter.Audio -> LoadPackage) and must fail closed without a usmap,
    # like the other decoding commands. The check now runs before the
    # Oodle/pak setup, so an empty cwd + throwaway --game proves it offline.
    import tempfile

    with tempfile.TemporaryDirectory() as scratch:
        empty_game = Path(scratch) / "game"
        empty_game.mkdir()
        rc_audio = subprocess.run(
            [str(BIN), "audio", "--game", str(empty_game)],
            cwd=scratch,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            timeout=60,
        )
        check(
            rc_audio.returncode == 2,
            "audio without usmap exits 2 (fail closed)",
            f"rc={rc_audio.returncode}",
        )
        check(
            "no .usmap found" in rc_audio.stderr,
            "audio without usmap names the missing mapping on stderr",
            rc_audio.stderr[-300:],
        )
        # `list` with an empty --game aborts inside DefaultFileProvider
        # (missing pak dir) long before the usmap decision, so the
        # enumerate-without-mapping path is only meaningful with a real
        # install; it is covered by the extract recipe test, not here.

    print(f"EXTRACTOR_CLI_TEST: PASS checks={PASSED}")


if __name__ == "__main__":
    main()
