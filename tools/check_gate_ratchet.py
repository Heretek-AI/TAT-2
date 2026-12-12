#!/usr/bin/env python3
"""Non-Sonar GDScript gate ratchet.

SonarCloud has no GDScript analyzer, so the game code (the largest part of the
repo) is invisible to it. This checker pins the gate numbers that *do* cover
GDScript and fails when the tracked baseline is weakened.

Everything numeric comes from `tools/gate_ratchet.json`; there is no second
copy of a count in this file, so raising the ratchet after a real run never
leaves a checker that forces the old figure.

Floors are MINIMUMS
-------------------
A wave may add scripts or tests, so every count is read from the log and
compared with `>=` against the ratchet value: a log below a floor fails, a log
above it passes. Failure counts (`broken`, `fails`, `unexpected`, `offenders`)
are exact zeros, `e2e.passed` must equal `e2e.total`, and audit coverage must
satisfy `num <= den`. The ratchet value therefore never has to be bumped just
because a wave added a test.

Evidence layout
---------------
`gate_ratchet.evidence` names the directory and one log per gate:

    docs/reports/logs/<log>          # committed by the wave that measured it

For each gate with an evidence log this checker asserts the log matches the
summary pattern and that every captured count is at or above the floor; for
`run_tests`/`m2` it also requires at least `passes` lines starting with `PASS`.
`probe_leak` must contain `PROBE start` and no leak/script-error markers, and
the named probe logs must contain their PASS marker.

The parallel gate runner (`build/qa/run_gates_parallel.sh`) writes its logs to
`docs/reports/logs/final-parallel/` instead of the serial evidence directory,
so it points this checker at that directory for its own run with
`--evidence-dir DIR` (or the `TAT2_GATE_RATCHET_EVIDENCE_DIR` env var). The
flag/env override replaces `evidence.dir` for bare log names on this
invocation only; with neither set, behaviour is exactly the historical
`evidence.dir` (the serial `final/` directory) and every other invocation
(serial, `make gate-ratchet`, poststamp wrapper, hosted CI) is unchanged.
The checker ALSO binds the parallel runner (C3-P1-8): it parses the runner's
own `--list` enumeration (125 tasks pinned) and requires every task bound in
`PARALLEL_BINDINGS` — a deleted task, a deleted binding, or a count drift
fails closed. The serial binding is kept intact (74 gates); both runners bound.

`report` names the report that must quote the floors, the coverage and the
`measured_on` commit, so a stale report cannot claim a green gate. The default is
the W10 FINAL report; older baselines name their own report in the JSON.

The hosted CI job runs this plus the Python/tooling checks. The Godot gates
themselves need the private extract (`extracted/`, `game/assets/`) and run
locally.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RATCHET = ROOT / "tools" / "gate_ratchet.json"
DEFAULT_REPORT = "docs/reports/final-20261127.md"

# Runner gate logs (and the mechanically captured poststamp log) open with
# `STARTED: <iso>` and close with `FINISHED: <iso>`. A committed artifact whose
# finish predates its start, or whose file mtime predates its start, was
# assembled by hand rather than measured; the evidence chain rejects it.
STARTED_RE = re.compile(r"^STARTED:\s*(\S+)\s*$", re.MULTILINE)
FINISHED_RE = re.compile(r"^FINISHED:\s*(\S+)\s*$", re.MULTILINE)

# The poststamp artifact is a static evidence log that asserts the ratchet PASS.
# A bare `GATE_RATCHET: PASS` line is not proof; require the checker's own real
# output, bound to the ratchet's measured_on, and a body long enough to be that
# output. The current real artifact is 375 lines / 364 PASS lines; a 122-line
# stub or a marker-only body must fail.
POSTSTAMP_MIN_LINES = 300
POSTSTAMP_MIN_PASS = 300

# The three large gate logs keep their summary/footer even when gutted. Pin a
# minimum size so a 10-line e2e stub cannot pass on a matching summary and an
# allowlisted ERROR count. Current sizes: e2e ~4.3k, a2 ~250, run_tests 2,155
# (eliminating the 570 INF-C01 font errors and their backtraces shrank
# run_tests.log from ~3.6k to 2,155; 1800 keeps a strong anti-gutting floor
# with margin for the remaining #385 error cleanup).
LARGE_LOG_MIN_LINES = {"e2e": 4000, "run_tests": 1800, "e2e_a2": 200}

# The small-but-real gate logs have the same forgery shape: one summary line
# plus coherent STARTED/FINISHED stamps satisfies every other check, so a
# 5-line hand-assembled stub reads as a measurement. Pin each floor below its
# real size with headroom (audit 164, producer_tests 531, compile 36,
# gate_manifest 10, string_audit 35, texture_cap 18, literal_greps 10 at
# 1ceb67d); raise, never lower.
SMALL_LOG_MIN_LINES = {
    "audit": 100,
    "compile": 25,
    "gate_manifest": 8,
    "literal_greps": 8,
    "producer_tests": 400,
    "string_audit": 25,
    "texture_cap": 12,
}


class DuplicateKeyError(ValueError):
    """Raised when the ratchet JSON repeats a key (json's last-wins is unsafe)."""

    def __init__(self, key: str) -> None:
        self.key = key
        super().__init__(key)


def _no_duplicate_keys(pairs: list[tuple[str, object]]) -> dict:
    out: dict = {}
    for key, value in pairs:
        if key in out:
            raise DuplicateKeyError(key)
        out[key] = value
    return out


def _path_is_under(path: Path, root: Path) -> bool:
    try:
        path.resolve().relative_to(root.resolve())
        return True
    except (ValueError, OSError):
        return False


_MEASURED_ON_HEADER_PATTERNS = (
    re.compile(
        r"^\*\*Code commit \(`measured_on`\):\*\*\s*`([0-9a-f]{7,40})`",
        re.MULTILINE,
    ),
    re.compile(
        r"^\|\s*\*\*measured_on\*\*\s*\|\s*(?:\*\*)?`([0-9a-f]{7,40})`",
        re.MULTILINE,
    ),
)
_MEASURED_ON_FIELD_RE = re.compile(r"`?measured_on`?\s*(?:=|:)\s*`?([0-9a-f]{7,40})`?")


def _extract_measured_on(report_text: str) -> str | None:
    """Return the explicit measured_on SHA declared by a report, or None."""
    for pat in _MEASURED_ON_HEADER_PATTERNS:
        hits = pat.findall(report_text)
        if hits:
            return hits[-1] if len(set(hits)) == 1 else None
    field_hits = _MEASURED_ON_FIELD_RE.findall(report_text)
    if not field_hits:
        return None
    return field_hits[-1] if len(set(field_hits)) == 1 else None


def safe_join_under(root: Path, base: Path, name: str) -> Path | None:
    """Join `name` under `root`/`base`, rejecting absolute and `..` escapes."""
    raw = str(name)
    if raw.startswith(("/", "\\", "~")):
        return None
    if ".." in Path(raw).parts:
        return None
    candidate = root / raw if "/" in raw else base / raw
    if not _path_is_under(candidate, root):
        return None
    return candidate


# SEC-07: `--generating-poststamp` skips one self-referential binding (the static
# poststamp artifact it is about to write), so a bare direct call is a footgun
# that can be dropped into a script or CI step by mistake. The poststamp wrapper
# (`build/qa/poststamp_gate_ratchet.sh`) mints a fresh nonce and writes it to a
# canary file, exporting both; the checker consumes (deletes) the canary and
# refuses a missing/stale/mismatched one. This is an ACCIDENT GUARD, not
# authentication: anyone with shell access can forge the env/file pair, and it is
# not intended to stop a determined caller — only to make a bare
# `--generating-poststamp` fail fast.
POSTSTAMP_CANARY_ENV = "TAT2_GATE_RATCHET_CANARY"
POSTSTAMP_NONCE_ENV = "TAT2_GATE_RATCHET_NONCE"
# Parallel-runner evidence override (CR #34): `--evidence-dir DIR` wins, then
# this env var, then the ratchet JSON's `evidence.dir`. The parallel runner
# (`build/qa/run_gates_parallel.sh`) sets both for its tail `gate_ratchet`
# task so the check binds THIS run's `final-parallel/` logs; every other
# caller (serial runner, `make gate-ratchet`, poststamp wrapper, hosted CI)
# sets neither and keeps the historical `final/` behaviour byte-for-byte.
EVIDENCE_DIR_ENV = "TAT2_GATE_RATCHET_EVIDENCE_DIR"
POSTSTAMP_CANARY_MAX_AGE_S = 600
NONCE_RE = re.compile(r"^[0-9a-f]{16,128}$")


def _consume_poststamp_canary() -> str | None:
    """Validate and consume the wrapper's live canary; return an error or None."""
    path_env = os.environ.get(POSTSTAMP_CANARY_ENV, "")
    nonce = os.environ.get(POSTSTAMP_NONCE_ENV, "")
    if not path_env or not nonce:
        return (
            f"missing {POSTSTAMP_CANARY_ENV}/{POSTSTAMP_NONCE_ENV}; run "
            "build/qa/poststamp_gate_ratchet.sh instead of a bare "
            "--generating-poststamp"
        )
    if not NONCE_RE.match(nonce):
        return f"{POSTSTAMP_NONCE_ENV} is not a hex nonce"
    canary = Path(path_env)
    try:
        if canary.is_symlink() or not canary.is_file():
            return f"canary {path_env} is not a regular file"
        age = time.time() - canary.stat().st_mtime
        if age < 0 or age > POSTSTAMP_CANARY_MAX_AGE_S:
            return f"canary {path_env} is not live (age {age:.0f}s)"
        body = canary.read_text(errors="replace").strip()
    except OSError as exc:
        return f"cannot read canary {path_env}: {exc}"
    if body != nonce:
        return f"canary {path_env} does not match {POSTSTAMP_NONCE_ENV}"
    try:
        canary.unlink()
    except OSError as exc:
        # "Consume" must be real: a canary that cannot be deleted could be
        # replayed, so a failed unlink is an error, not a warning.
        return f"could not consume canary {path_env}: {exc}"
    return None


# Non-numeric wiring only: the log pattern each gate writes and the exact
# command that regenerates the log. All numbers come from the ratchet JSON.
# `minimums` maps a regex group to the ratchet key it must be >=.
LOG_GATES = {
    "compile": {
        "command": 'tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"',
        "pattern": lambda g: r"scripts checked: (\d+), broken: 0",
        "minimums": [(1, "checked")],
        "passes_key": None,
    },
    "run_tests": {
        "command": "make test",
        "pattern": lambda g: r"SUMMARY: fails=0",
        "minimums": [],
        "passes_key": "passes",
    },
    "m2": {
        "command": "tools/godot --headless --path game --script res://tests/test_m2_player.gd",
        "pattern": lambda g: r"M2_SUMMARY: fails=0",
        "minimums": [],
        "passes_key": "passes",
    },
    "e2e": {
        "command": "tools/godot --headless --path game --script res://tests/e2e/run_e2e_tests.gd",
        "pattern": lambda g: r"SUMMARY: fails=0 passed=(\d+) total=(\d+)",
        "minimums": [(1, "passed"), (2, "total")],
        "equal_groups": (1, 2),
        "passes_key": None,
        # Round-3 marker-gated exception (PR #349 Ni/Nl): the ONE documented
        # T1-22-E skip prints SUMMARY passed=310 total=311 with the SKIP
        # marker line in the same log. That exact summary passes IFF the
        # marker is present; an unmarked 310 still fails, and every other
        # summary still needs passed == total >= the 311 floor. The floor is
        # NOT lowered (owner-machine logs are 311/311). e2e ONLY — no other
        # spec carries this key.
        "skip_marker_exception": {
            "passed": 310,
            "total": 311,
            "marker": "SKIP: [T1-22-E]",
        },
    },
    # P0b acceptance tier a2: one real Contract 02 Novice mission. Standalone
    # (`--tier=a2`) until the integrator merges it into `all`; the log is its
    # own evidence so the full `e2e` floor stays the P0a measurement.
    "e2e_a2": {
        "command": "tools/godot --headless --path game --script res://tests/e2e/run_e2e_tests.gd -- --tier=a2",
        "pattern": lambda g: r"SUMMARY: fails=0 passed=(\d+) total=(\d+)",
        "minimums": [(1, "passed"), (2, "total")],
        "equal_groups": (1, 2),
        "passes_key": None,
    },
    # P0b parity tier p2: authored-data provenance. The W10-P2 data wave fixed
    # the last expected failure (civilian pants albedo), so expected_fail,
    # expected_delta and fixed are now exact zeros (`zero_groups`), not recorded
    # measurements. `unexpected_fail=0` remains part of the pattern.
    "e2e_p2": {
        "command": "tools/godot --headless --path game --script res://tests/e2e/run_e2e_tests.gd -- --tier=p2",
        "pattern": lambda g: (
            r"P2_SUMMARY: expected_fail=(\d+) expected_delta=(\d+) "
            r"fixed=(\d+) unexpected_fail=0"
        ),
        "minimums": [],
        "zero_groups": (
            (1, "expected_fail"),
            (2, "expected_delta"),
            (3, "fixed"),
        ),
        "passes_key": None,
    },
    # P0b parity-only governance: every content-override rule is classified and
    # `TAT2_PARITY_ONLY=1` excludes expansion content while keeping every
    # shipped marker/guard/GC/loot record. The standalone contract test.
    "parity_only": {
        "command": (
            "tools/godot --headless --path game "
            "--script res://tests/test_parity_only.gd"
        ),
        "pattern": lambda g: r"PARITY_ONLY_SUMMARY: fails=0 passed=(\d+)",
        "minimums": [(1, "passes")],
        "passes_key": None,
    },
    # P0b port capture: the headless dry-run writes the nine-pose manifest and
    # the ROI script validates its schema without a GPU. The validated manifest
    # is the same file the real capture run overwrites, so a schema regression
    # fails here before any capture time is spent. Each wave records its dry-run
    # under its own evidence dir via P0B_EVIDENCE_DIR (default stays the P0b path).
    "p0b_capture": {
        "command": (
            "P0B_EVIDENCE_DIR=docs/reports/logs/final "
            "build/qa/p0b_capture.sh --dry-run && "
            "build/qa/p0b_roi_stats.py --validate-manifest "
            "docs/reports/logs/final/dry-run/manifest.json"
        ),
        "pattern": lambda g: r"P0B_MANIFEST_OK [^\n]*poses=(\d+) dry_run=true",
        "minimums": [(1, "poses")],
        "passes_key": None,
    },
    # Phase 0a/0b port capture self-test: the four-pose audio-tap fallback,
    # manifest round-trip, FOV and settle-count rejection. Phase 1/2 adds the
    # seventh pose and raises the measured count 21 -> 23.
    "p0b_capture_self_test": {
        "command": "P0B_EVIDENCE_DIR=docs/reports/logs/final build/qa/p0b_capture.sh --self-test",
        "pattern": lambda g: r"P0B_SELFTEST PASS checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    # Phase 0a/0b route self-test: both QA wrappers must parse, then the
    # staged-route runner's headless table/schema/audio self-test must pass.
    # The floor is the measured check count (62); the PASS literal is part of
    # the pattern so a probe that silently drops checks cannot satisfy the gate.
    "p0b_route_self_test": {
        "command": (
            "bash -n build/qa/p0b_route.sh && "
            "bash -n build/qa/p0b_live_capture.sh && "
            "P0B_ROUTE_EVIDENCE_DIR=docs/reports/logs/final "
            "build/qa/p0b_route.sh --self-test"
        ),
        "pattern": lambda g: r"P0B_ROUTE_SELFTEST PASS checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    # W10-P2/P3/P5 suites and probes. Each prints a stable numeric summary, so
    # the measured count is a floor (a suite may add checks, never drop them).
    # Cream suite 119 is GREEN now; `expected_fail=0` is in the literal pattern
    # because the old RED proof is retired.
    "test_w10a2_cream": {
        "command": "tools/godot --headless --path game --script res://tests/test_w10a2_cream.gd",
        "pattern": lambda g: r"CREAM_PROOF: GREEN passes=(\d+) expected_fail=0",
        "minimums": [(1, "passes")],
        "passes_key": None,
    },
    "test_audio_control": {
        "command": "tools/godot --headless --path game --script res://tests/test_audio_control.gd",
        "pattern": lambda g: r"AUDIO_CONTROL_SUMMARY: fails=0 checks=(\d+)",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    # W11-A VO director (suite 122): the authored 645-line index, guard
    # transitions, cooldowns/priority and the zero-media refusal.
    "test_vo_director": {
        "command": "tools/godot --headless --path game --script res://tests/test_vo_director.gd",
        "pattern": lambda g: r"VO_DIRECTOR_SUMMARY: fails=0 checks=(\d+)",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    # P4.1a/b authored auto-exposure (suite 123): the model/meter data is pinned
    # by its own log; the AEM model block is no longer PENDING after the regen.
    "probe_auto_exposure": {
        "command": "tools/godot --headless --path game --script res://tests/probe_auto_exposure.gd",
        "pattern": lambda g: r"AEM_PROBE: fails=0 passed=(\d+)",
        "minimums": [(1, "passed")],
        "passes_key": None,
    },
    # P4.1 IBL cubemaps (suite 124): face mapping + CPU cosine irradiance with
    # the authored payload present (no PENDING block after the regen).
    "probe_cubemap": {
        "command": "tools/godot --headless --path game --script res://tests/probe_cubemap.gd",
        "pattern": lambda g: r"CUBEMAP_PROBE: fails=0 passed=(\d+)",
        "minimums": [(1, "passed")],
        "passes_key": None,
    },
    "probe_p5_ui": {
        "command": "tools/godot --headless --path game --script res://tests/probe_p5_ui.gd",
        "pattern": lambda g: r"P5_UI PASS checks=(\d+)",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "probe_den_spawn": {
        "command": "tools/godot --headless --path game --script res://tests/probe_den_spawn.gd",
        "pattern": lambda g: r"DEN_SPAWN PASS checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    # P1 route-content probes: one per lane, each prints a stable PASS line with
    # its measured check count. The counts are floors (a probe may add checks,
    # never drop them); the PASS literal is part of the pattern so a probe that
    # exits 0 without its summary fails here.
    "probe_p1_safe": {
        "command": (
            "tools/godot --headless --path game --script res://tests/probe_p1_safe.gd"
        ),
        "pattern": lambda g: r"P1_SAFE PASS checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "probe_p1_doors": {
        "command": (
            "tools/godot --headless --path game --script res://tests/probe_p1_doors.gd"
        ),
        "pattern": lambda g: r"P1_DOORS checks=(\d+) fails=0\s*\nP1_DOORS PASS",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "probe_p1_beams": {
        "command": (
            "tools/godot --headless --path game --script res://tests/probe_p1_beams.gd"
        ),
        "pattern": lambda g: r"P1_BEAMS PASS checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    # P4.4 landscape mask A/B (7 checks): the shipped `vis > 0.5` discard,
    # the diagnostic switch and the safe-room gap data assertion.
    "probe_landscape_mask": {
        "command": (
            "tools/godot --headless --path game --script res://tests/probe_landscape_mask.gd"
        ),
        "pattern": lambda g: r"LANDSCAPE_MASK_SUMMARY: PASS fails=0 checks=(\d+)",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "probe_p1_ward": {
        "command": (
            "tools/godot --headless --path game --script res://tests/probe_p1_ward.gd"
        ),
        "pattern": lambda g: r"P1_WARD PASS checks=(\d+)",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "probe_p1_street": {
        "command": (
            "tools/godot --headless --path game --script res://tests/probe_p1_street.gd"
        ),
        "pattern": lambda g: (
            r"P1_STREET SUMMARY checks=(\d+) fails=0 hard_limits=(\d+)"
            r"\s*\nP1_STREET PASS"
        ),
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "audit": {
        "command": "make audit",
        # Coverage and the unexpected count share one summary line.
        "pattern": lambda g: (
            r"Disk-backed content coverage: (\d+)/(\d+)[^\n]*unexpected 0"
        ),
        "minimums": [(1, "coverage_num"), (2, "coverage_den")],
        "num_le_den": (1, 2),
        "passes_key": None,
    },
    "texture_cap": {
        "command": "make texture-cap-check",
        # Three values on separate lines; the file is scanned as a whole.
        "pattern": lambda g: (
            r"capped: (\d+)[\s\S]*"
            r"alpha-critical \(kept full-res\): (\d+)[\s\S]*"
            r"offenders: 0"
        ),
        "minimums": [(1, "capped"), (2, "alpha_kept")],
        "passes_key": None,
    },
    "perf_guard_contract": {
        "command": "build/qa/test_perf_guard.sh",
        "pattern": lambda g: r"PERF_GUARD_TEST PASS checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    # Wave 3 + T5 (#73): the export-preset parser guard (BETA-04 exact-token +
    # BETA-12 every-preset enumeration; real preset + leading-# sabotage + narrow /
    # empty / safe-0-empty-1 / empty-0-safe-1 / safe-0-narrow-1 / missing-key /
    # literal-bang controls) and the S12 spawn-override matrix.
    "export_preset_guard": {
        "command": "tools/godot --headless --path game --script $PWD/build/qa/check_export_presets.gd && ... -- --selftest",
        "pattern": lambda g: r"EXPORT_PRESET_GUARD SELFTEST PASS checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "probe_s12_spawn_ab": {
        "command": "tools/godot --headless --path game --script res://tests/probe_s12_spawn_ab.gd -- --spawn=area7 --floor-grid",
        "pattern": lambda g: r"S12_OVERRIDE_MATRIX PASS checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "probe_den_script_leak": {
        "command": "tools/godot --headless --path game --script res://tests/probe_den_script_leak.gd",
        "pattern": lambda g: r"DEN_SCRIPT_LEAK PASS",
        "minimums": [],
        "passes_key": None,
    },
    "probe_scene_variant_overrides": {
        "command": "tools/godot --headless --path game --script res://tests/probe_scene_variant_overrides.gd",
        "pattern": lambda g: r"SV_OVERRIDES PROBE PASS",
        "minimums": [],
        "passes_key": None,
    },
    # W10-A: the three-map authored-collision gate. `COL_MAPS PASS` is printed
    # only when every map passed its own `COL_MAP_ASSERT` (coverage >= 95 %,
    # dropped == 0, non-zero shapes and placed meshes), so the PASS literal is
    # the real gate; the captured numbers are the ratchet's floors.
    "probe_collision": {
        "command": "tools/godot --headless --path game --script res://tests/probe_collision_authored.gd",
        "pattern": lambda g: (
            r"COL_MAPS PASS maps=(\d+) min_coverage=([0-9.]+) dropped=(\d+) "
            r"planar_skipped=(\d+) coverage_ppm=(\d+)"
        ),
        "minimums": [(1, "maps"), (5, "coverage_ppm")],
        "zero_groups": ((3, "dropped"),),
        "exact_groups": ((4, "planar_skipped"),),
        "passes_key": None,
    },
    # W10-A: the de-duplicated runtime lock count (raw record count is separate).
    "lock_inventory": {
        "command": "tools/godot --headless --path game --script res://tests/probe_lock_inventory.gd",
        "pattern": lambda g: (
            r"LOCK_INVENTORY runtime: .*applied=(\d+) containers=(\d+) "
            r"door_nodes=(\d+) .*state=APPLIED"
        ),
        "minimums": [(1, "applied"), (2, "containers"), (3, "door_nodes")],
        "passes_key": None,
    },
    # N-P1/N-P2 authored navmesh runtime: 80 links, door state rule and the
    # negative controls. The wrapper takes the Godot lock itself.
    "nav_runtime_probe": {
        "command": "build/qa/nav_runtime_probe.sh",
        "pattern": lambda g: r"NAV_RUNTIME_PROBE checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "string_audit": {
        "command": "make string-audit",
        "pattern": lambda g: (
            r"UI_STRINGS total=(\d+) routed=(\d+) authored=(\d+) "
            r"routed_authored=(\d+) invented=(\d+)"
        ),
        "minimums": [(2, "routed"), (3, "authored")],
        # `invented` is a documented ceiling (76), not a floor: it may shrink
        # but a new invented string must be reviewed, not silently accepted.
        "maximums": [(5, "invented")],
        "passes_key": None,
    },
    # W10-A literal-grep gate: both hit counts are exact zeros. This binds the
    # numbers to the ratchet; the PROBE_GATES marker alone only proved the line.
    "literal_greps": {
        "command": "make check-greps",
        "pattern": lambda g: (
            r"LITERAL_GREPS PASS code_hits=(\d+) ui_rating_literals=(\d+) "
            r"flock_c_hits=(\d+) files=\d+ sh_files=(\d+)"
        ),
        "minimums": [(4, "sh_files")],
        "zero_groups": (
            (1, "code_hits"),
            (2, "ui_rating_literals"),
            (3, "flock_c_hits"),
        ),
        "passes_key": None,
    },
    # W10-A D9: only exit 124 (the timeout kill) and a clean scan pass.
    "runtime_smoke": {
        "command": "build/qa/runtime_smoke.sh 90",
        "pattern": lambda g: (
            r"RUNTIME_SMOKE_SCAN PASS exit=124 errors=(\d+) .*mission_ready=(\d+) reason=ok"
        ),
        "minimums": [(2, "mission_ready")],
        "zero_groups": ((1, "errors"),),
        "passes_key": None,
    },
    # Phase 3 §2.5.2: numeric floors for the gates that previously had only an
    # exit code or a bare marker. Every gate `build/qa/run_final_gates.sh`
    # invokes now has a bound floor here or a marker in PROBE_GATES.
    "probe_guard_positions_guildhall": {
        "command": "tools/godot --headless --path game --script res://tests/probe_guard_positions.gd",
        "pattern": lambda g: (
            r"GUARD_CHECK PASS map=guildhall order=2 guards=(\d+) "
            r"buckets=(\d+)/(\d+) roster=(\d+)/(\d+) lounge=(\d+) "
            r"lounge_marker=C_20 "
        ),
        "minimums": [
            (1, "guards"),
            (2, "bucket_hit"),
            (3, "bucket_total"),
            (6, "lounge"),
        ],
        "passes_key": None,
    },
    "probe_guard_positions_old_manor": {
        "command": "tools/godot --headless --path game --script res://tests/probe_guard_positions.gd -- --map=old_manor --order=3",
        "pattern": lambda g: (
            r"GUARD_CHECK PASS map=old_manor order=3 guards=(\d+) "
            r"buckets=(\d+)/(\d+) roster=(\d+)/(\d+) lounge=(\d+) "
            r"lounge_marker=- "
        ),
        "minimums": [
            (1, "guards"),
            (2, "bucket_hit"),
            (3, "bucket_total"),
        ],
        "zero_groups": ((6, "lounge"),),
        "passes_key": None,
    },
    "probe_niagara": {
        "command": "tools/godot --headless --path game --script res://tests/probe_niagara.gd",
        "pattern": lambda g: (
            r"NIAGARA_PROBE files=(\d+) authored=(\d+) active=(\d+) "
            r"skipped=(\d+) systems=(\d+) "
        ),
        "minimums": [
            (1, "files"),
            (2, "authored"),
            (3, "active"),
            (5, "systems"),
        ],
        "passes_key": None,
    },
    "beam_geometry": {
        "command": "tools/godot --headless --path game --script res://tests/test_beam_geometry.gd",
        "pattern": lambda g: r"loader applied the beam fix (\d+) times",
        "minimums": [(1, "cards")],
        "passes_key": None,
    },
    # `make test-producers` + the parse_nav fixture. Each producer suite has an
    # exact summary line, and the seven nav cases are bound to their exact case
    # names (not a bare `^PASS`, which an unrelated added line could inflate).
    "producer_tests": {
        "command": "make test-producers && python3 build/qa/test_parse_nav.py",
        "pattern": lambda g: (
            r"STEALTHBALL_ARRAY_TEST PASS checks=(\d+)[\s\S]*"
            r"UI_PIXEL_STATS_TEST PASS checks=(\d+)[\s\S]*"
            r"PRODUCER_TESTS PASS"
        ),
        "minimums": [(1, "stealthball_checks"), (2, "ui_pixel_checks")],
        "count_patterns": [
            (
                r"(?m)^PASS (?:positive merge \+ per-map areas|missing supported_areas|"
                r"area 63 is not Default|7-vertex poly|NavArea_Null poly|"
                r"missing nav_data_config|one-way direction)$",
                "nav_checks",
            )
        ],
        "passes_key": None,
    },
    "probe_device_meshes": {
        "command": "tools/godot --headless --path game --script res://tests/probe_device_meshes.gd",
        "pattern": lambda g: (
            r"TURRET_PROBE PASS checks=(\d+) actors=(\d+) "
            r"visible_parts=(\d+) hidden_parts=(\d+)"
        ),
        "minimums": [
            (1, "checks"),
            (2, "actors"),
            (3, "visible_parts"),
        ],
        # hidden_parts is an exact-zero pin, not a floor: one hidden part is a
        # regression even though 1 >= 0.
        "zero_groups": ((4, "hidden_parts"),),
        "passes_key": None,
    },
    "probe_gc_destruction": {
        "command": "tools/godot --headless --path game --script res://tests/probe_gc_destruction.gd",
        "pattern": lambda g: r"GC_PROBE checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "test_gc_break_trigger": {
        "command": "tools/godot --headless --path game --script res://tests/test_gc_break_trigger.gd",
        "pattern": lambda g: r"GC_TRIGGER checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "test_w10a2_civilian": {
        "command": "tools/godot --headless --path game --script res://tests/test_w10a2_civilian.gd",
        "pattern": lambda g: r"W10A2_CIV_SUMMARY: fails=0 passed=(\d+) total=(\d+)",
        "minimums": [(1, "passed"), (2, "total")],
        "equal_groups": (1, 2),
        "passes_key": None,
    },
    "test_w10a2_guard_placement": {
        "command": "tools/godot --headless --path game --script res://tests/test_w10a2_guard_placement.gd",
        "pattern": lambda g: r"GUARD_PLACEMENT_SUMMARY: fails=0",
        "minimums": [],
        "passes_key": "passes",
    },
    "probe_geometry_placement": {
        "command": "tools/godot --headless --path game --script res://tests/probe_geometry_placement.gd",
        "pattern": lambda g: (
            r"GEOM_PROBE checks=(\d+) fails=0 pending_regeneration=(\d+)"
        ),
        "minimums": [(1, "checks")],
        # pending_regeneration is an exact-zero pin: any positive value is a
        # regeneration backlog, not a floor to exceed.
        "zero_groups": ((2, "pending_regeneration"),),
        "passes_key": None,
    },
    "test_capture_p5_filter": {
        "command": "build/qa/test_capture_p5_ui_filter.sh",
        "pattern": lambda g: r"CAPTURE_P5_FILTER_TEST PASS checks=(\d+)",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "p0b_capture_dry_run": {
        "command": "P0B_EVIDENCE_DIR=docs/reports/logs/final build/qa/p0b_capture.sh --dry-run",
        "pattern": lambda g: r"P0B_DRY_RUN [^\n]*poses=(\d+)",
        "minimums": [(1, "poses")],
        "passes_key": None,
    },
    "p0b_kf27_reference": {
        "command": "build/qa/p0b_roi_stats.py --port docs/reference/clip_1795033698901/clean/KF27_03m27s_foyer_security_beam.jpg --pose upper_foyer --reference-only",
        "pattern": lambda g: r"P0B_KF27_REF pose=upper_foyer met=(\d+)/(\d+)",
        "minimums": [(1, "met_num"), (2, "met_den")],
        "passes_key": None,
    },
    "runtime_smoke_scan": {
        "command": "build/qa/test_runtime_smoke_scan.sh",
        "pattern": lambda g: r"RUNTIME_SMOKE_SCAN_TEST PASS checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    # Phase 3 test-manifest: every game/tests/**/*.gd is reachable from
    # run_tests.gd, an E2E tier or the final runner, or is an explicit retired
    # entry. `tracked`/`retired` are floors (a new test must be classified;
    # dropping a retired entry must be reviewed); `orphans` is an exact zero.
    "gate_manifest": {
        "command": "python3 build/qa/gate_manifest.py",
        "pattern": lambda g: (
            r"GATE_MANIFEST: tracked=(\d+) reachable=(\d+) retired=(\d+) orphans=(\d+)"
        ),
        "minimums": [(1, "tracked"), (2, "reachable"), (3, "retired")],
        "zero_groups": ((4, "orphans"),),
        "passes_key": None,
    },
    # Cycle-4 Lane G G3 (gate_hardening_plan.md §3): anti-vacuity static lint
    # over game/tests/**/*.gd. `suites` is a floor (a new suite must be
    # classified by the lint, never silently dropped); `vacuous` is an
    # exact-zero pin. Parallel py shard only (PARALLEL_ONLY_BINDINGS).
    "test_anti_vacuity": {
        "command": "python3 build/qa/test_anti_vacuity.py",
        "pattern": lambda g: r"ANTI_VACUITY PASS suites=(\d+) vacuous=(\d+)",
        "minimums": [(1, "suites")],
        "zero_groups": ((2, "vacuous"),),
        "passes_key": None,
    },
    # Cycle-4 Lane G G2: Lane-O offline oracle diff over the tracked claim
    # corpus vs the saved live dump. `checks` floor = diffable claim census
    # (252 claims - 9 PORT_ONLY/BP_BYTECODE_CONST = 243 at 8c19e124);
    # contradictions/unresident/wrong_object are exact-zero pins. Fail-closed:
    # while the live dump is absent the script emits an UNRESIDENT FAIL line
    # that cannot match this pattern. Parallel py shard only.
    # GATE PURGE (Cycle-4 consumer wiring): the three pytest-bridged files
    # and the script-style niagara_events test get NUMERIC floors measured
    # live (producer_re 8 passed / ai_graphs 12 / gas 6 / niagara_events 72
    # checks, each executed this lane). `passed`/`checks` are floors (a new
    # test may add, never silently drop); a zero-collected pytest run exits
    # 5 and prints "no tests ran", matching no pattern (fail-closed).
    "test_parse_producer_re": {
        "command": "python3 tools/test_parse_producer_re.py",
        "pattern": lambda g: r"(\d+) passed",
        "minimums": [(1, "passed")],
        "passes_key": None,
    },
    "test_parse_ai_graphs": {
        "command": "python3 tools/test_parse_ai_graphs.py",
        "pattern": lambda g: r"(\d+) passed",
        "minimums": [(1, "passed")],
        "passes_key": None,
    },
    "test_parse_gas": {
        "command": "python3 tools/test_parse_gas.py",
        "pattern": lambda g: r"(\d+) passed",
        "minimums": [(1, "passed")],
        "passes_key": None,
    },
    "test_parse_niagara_events": {
        "command": "python3 tools/test_parse_niagara_events.py",
        "pattern": lambda g: r"ALL PASS \((\d+) checks\)",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    "test_a5_vo_rows_pytest": {
        "command": "python3 tools/test_a5_vo_rows_pytest.py",
        "pattern": lambda g: r"(\d+) passed",
        "minimums": [(1, "passed")],
        "passes_key": None,
    },
    "oracle_gate": {
        "command": "python3 build/qa/oracle_gate.py",
        "pattern": lambda g: (
            r"ORACLE_DIFF: checks=(\d+) contradictions=(\d+) "
            r"unresident=(\d+) wrong_object=(\d+)"
        ),
        "minimums": [(1, "checks")],
        "zero_groups": (
            (2, "contradictions"),
            (3, "unresident"),
            (4, "wrong_object"),
        ),
        "passes_key": None,
    },
    # Phase 3 engine-error ceiling scan. The allowlist and the 26/2/14
    # ceilings/minimum totals live in build/qa/e2e_errscan.sh + its allowlist;
    # the ceilings are pinned in gate_ratchet.json too, `new` (an unlisted
    # ERROR: message) is an exact zero, and the actual counts must stay at or
    # above the tamper minima (e2e 24, e2e_a2 0, run_tests 11).
    "e2e_errscan": {
        "command": "bash build/qa/e2e_errscan.sh --logdir docs/reports/logs/final",
        "pattern": lambda g: (
            r"E2E_ERRSCAN PASS e2e=(\d+)/(\d+) e2e_a2=(\d+)/(\d+) "
            r"run_tests=(\d+)/(\d+) new=(\d+)"
        ),
        "minimums": [(1, "e2e_min"), (3, "e2e_a2_min"), (5, "run_tests_min")],
        "exact_groups": [
            (2, "e2e_ceiling"),
            (4, "e2e_a2_ceiling"),
            (6, "run_tests_ceiling"),
        ],
        "zero_groups": ((7, "new"),),
        "passes_key": None,
    },
    # W5B/W6L roof collision policy, run under both loader modes as a policy
    # replay, NOT as mode coverage: the assertions are mode-independent by
    # construction (authored union through AuthoredCollision). The mode
    # integration control is probe_collision_authored in both modes. Each mode
    # prints its own `fails=0` summary; the wrapper marker proves both ran.
    "test_roof_collision": {
        "command": (
            "TAT2_COLLISION=authored tools/godot --headless --path game "
            "--script res://tests/test_roof_collision.gd && "
            "TAT2_COLLISION=aabb tools/godot --headless --path game "
            "--script res://tests/test_roof_collision.gd"
        ),
        "pattern": lambda g: (
            r"ROOF_COLLISION_SUMMARY: fails=0[\s\S]*"
            r"ROOF_COLLISION_SUMMARY: fails=0[\s\S]*"
            r"ROOF_COLLISION_MODES PASS authored=0 aabb=0"
        ),
        "minimums": [],
        "count_patterns": [(r"(?m)^PASS:", "checks")],
        "passes_key": None,
    },
    # W9-P2 B3 Den telescope/west-window probe. Phase 3C added the real-key
    # [F] PONDER/[F] EXIT block (34 -> 44 checks) and the InputContext gate.
    "probe_den_window": {
        "command": "tools/godot --headless --path game --script res://tests/probe_den_window.gd",
        "pattern": lambda g: r"(?m)^DEN_WINDOW PASS checks=(\d+)$",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    # Phase 3C C4-08/L4-08: route NPC population re-measure. Four guards + three
    # civilians at their authored Contract 2 distances; moves nothing.
    "probe_route_npcs": {
        "command": "tools/godot --headless --path game --script res://tests/probe_route_npcs.gd",
        "pattern": lambda g: r"(?m)^ROUTE_NPC PASS checks=(\d+) fails=0",
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    # P4.2 mirror-split data test (default fast Guildhall_Geometry gate).
    "probe_mirror_split": {
        "command": "tools/godot --headless --path game --script res://tests/probe_mirror_split.gd",
        "pattern": lambda g: (
            r"(?m)^MIRROR_DATA_SUMMARY: fails=0 checks=(\d+) mode=geometry$"
        ),
        "minimums": [(1, "checks")],
        "passes_key": None,
    },
    # Cycle-4 gdUnit4 pilot (docs/loop/cycle4_correctness/gdunit_pilot.md):
    # headless cmdline over res://tests/gdunit. `test_cases` is a floor
    # (a new suite may add cases, never drop them); errors/failures are
    # exact-zero pins, not a bare Statistics marker.
    "gdunit_pilot": {
        "command": (
            "tools/godot --headless --path game "
            "--script res://addons/gdUnit4/bin/GdUnitCmdTool.gd "
            "-a res://tests/gdunit"
        ),
        # ANSI colour codes sit between `Statistics:` and the counts in the
        # emitted line (measured via godot_locked pilot run), hence `.*?`.
        "pattern": lambda g: (
            r"Statistics:.*?(\d+) test cases \| (\d+) errors \| (\d+) failures"
        ),
        "minimums": [(1, "test_cases")],
        "zero_groups": (
            (2, "errors"),
            (3, "failures"),
        ),
        "passes_key": None,
    },
    # Cycle-4 VIS-1TO1 visual gate (visual_fidelity_v2.md): the runner task
    # is the deterministic --self-test (synthesises captures from tracked
    # refs; no GPU, no on-disk captures needed). Full pilot scoring is
    # manual/integrator-run per visual_parity_plan.md §8 pilot phase and
    # exits 2 (NOREF=FAIL) until fresh HEAD captures exist - it must never
    # be the CI-bound form. `checks` is a floor; `fails` is an exact-zero pin.
    "visual_gate": {
        "command": "python3 build/qa/visual_gate.py --self-test",
        "pattern": lambda g: (
            r"VISUAL_GATE_SELFTEST (?:PASS|FAIL) checks=(\d+) fails=(\d+)"
        ),
        "minimums": [(1, "checks")],
        "zero_groups": ((2, "fails"),),
        "passes_key": None,
    },
}


# Probe logs have no numeric floor: a named marker and a clean run are the gate.
# Marker-gated 310 exception (round-3, PR #349 Ni/Nl). Pure decision function
# so the tamper harness can assert it live without evidence logs:
#   "proven"   — captured (passed, total) is exactly the documented skip
#                summary AND the SKIP marker line is in the same log text;
#   "unmarked" — the documented skip summary WITHOUT the marker (reject);
#   None       — any other summary (normal floor/equality checks apply), or
#                the spec carries no skip_marker_exception (every gate but e2e).
def skip_marker_verdict(spec, passed: int, total: int, text: str):
    exc = spec.get("skip_marker_exception")
    if not exc:
        return None
    if (passed, total) != (exc["passed"], exc["total"]):
        return None
    if exc["marker"] in text:
        return "proven"
    return "unmarked"


PROBE_GATES = {
    # Wave 1/2 probe group: the wrapper runs nine standalone probes under the
    # lock and prints one summary. Bound here so the group gate cannot pass with
    # a missing or stale log (the hole an empty binding left).
    "wave2_probes": (
        "WAVE2_PROBES PASS",
        "bash build/qa/run_wave2_probes.sh docs/reports/logs/final",
    ),
    # Den UI (#301): bound after the d70d368 72/72 run regenerated the log at a
    # head containing the free-play `clue_facts` fix (66966e5); Wave 5
    # `16caf838` added the 11th check so the probe prints DEN_UI PASS checks=11 fails=0.
    # M10: M4 ponder-branch checks raised the probe to 13 (see NOTES M10).
    "probe_den_ui": (
        "DEN_UI PASS checks=20",
        "tools/godot --headless --path game --script res://tests/probe_den_ui.gd",
    ),
    "probe_door_walk": (
        "DOORWALK PASS",
        "tools/godot --headless --path game --script res://tests/probe_door_walk.gd",
    ),
    "probe_viewmodel_truth": (
        "VIEWMODEL_TRUTH PASS",
        "tools/godot --headless --path game --script res://tests/probe_viewmodel_truth.gd",
    ),
    "probe_niagara": (
        "NIAGARA_PROBE PASS",
        "tools/godot --headless --path game --script res://tests/probe_niagara.gd",
    ),
    # W9-P4 S1 shadow trace: the probe refuses to run unless the interpreter is
    # enabled, so the command pins TAT2_STATETREE=shadow explicitly.
    "probe_statetree_shadow": (
        "PROBE PASS fails=0",
        "TAT2_STATETREE=shadow tools/godot --headless --path game --script res://tests/probe_statetree_shadow.gd",
    ),
    "probe_blackjack_race": (
        "BLACKJACK_PROBE PASS",
        "tools/godot --headless --path game --script res://tests/probe_blackjack_race.gd",
    ),
    "probe_geometry_placement": (
        "GEOM_PROBE PASS",
        "tools/godot --headless --path game --script res://tests/probe_geometry_placement.gd",
    ),
    # W10-A: per-map collision assertion + the literal-grep gate. The collision
    # probe's own exit code is the enforcement; this marker proves every map
    # printed its `COL_MAP_ASSERT … PASS` before the summary line.
    "probe_collision_maps": (
        "COL_MAPS PASS",
        "tools/godot --headless --path game --script res://tests/probe_collision_authored.gd",
    ),
    # N-P2 aabb control (issue #71 R4): zero authored elements, COL_MAPS SKIP.
    "probe_collision_aabb": (
        "COL_MAPS SKIP",
        "TAT2_COLLISION=aabb tools/godot --headless --path game --script res://tests/probe_collision_authored.gd",
    ),
    "literal_greps": (
        "LITERAL_GREPS PASS",
        "make check-greps",
    ),
    # Phase 1/2 integration: producer unit tests and the P5 capture filter.
    "producer_tests": (
        "PRODUCER_TESTS PASS",
        "make test-producers && python3 build/qa/test_parse_nav.py && echo PRODUCER_TESTS PASS",
    ),
    "test_capture_p5_filter": (
        "CAPTURE_P5_FILTER_TEST PASS checks=12",
        "build/qa/test_capture_p5_ui_filter.sh",
    ),
    # P0a: guard bucket/layer selection, beam axis/length and the W10-A2/A3/B1
    # standalone gates. The full PASS lines are the marker on purpose: they pin
    # the authored Lounge C_20 / no-Hauntstable result and the Old Manor run,
    # not just "some guard probe passed".
    "probe_guard_positions_guildhall": (
        "GUARD_CHECK PASS map=guildhall order=2 guards=4 buckets=4/4 roster=4/4 "
        "lounge=1 lounge_marker=C_20 selection=parity_approx_layer_bucket difficulty=1",
        "tools/godot --headless --path game --script res://tests/probe_guard_positions.gd",
    ),
    "probe_guard_positions_old_manor": (
        "GUARD_CHECK PASS map=old_manor order=3 guards=4 buckets=4/4 roster=4/4 "
        "lounge=0 lounge_marker=- selection=parity_approx_layer_bucket difficulty=1",
        "tools/godot --headless --path game --script res://tests/probe_guard_positions.gd -- --map=old_manor --order=3",
    ),
    "beam_geometry": (
        "BEAM_GEOMETRY_SUMMARY: fails=0",
        "tools/godot --headless --path game --script res://tests/test_beam_geometry.gd",
    ),
    "probe_device_meshes": (
        "TURRET_PROBE PASS",
        "tools/godot --headless --path game --script res://tests/probe_device_meshes.gd",
    ),
    "probe_gc_destruction": (
        "GC_PROBE PASS",
        "tools/godot --headless --path game --script res://tests/probe_gc_destruction.gd",
    ),
    "test_gc_break_trigger": (
        "GC_TRIGGER PASS",
        "tools/godot --headless --path game --script res://tests/test_gc_break_trigger.gd",
    ),
    "test_w10a2_civilian": (
        "W10A2_CIV_SUMMARY: fails=0",
        "tools/godot --headless --path game --script res://tests/test_w10a2_civilian.gd",
    ),
    "test_w10a2_guard_placement": (
        "GUARD_PLACEMENT_SUMMARY: fails=0",
        "tools/godot --headless --path game --script res://tests/test_w10a2_guard_placement.gd",
    ),
    # P0b capture instruments: the tracked KF27 reference frame is scored with
    # the same criteria the port ROI script applies. The headless self-test now
    # has a numeric floor in LOG_GATES (checks=23).
    "p0b_kf27_reference": (
        "P0B_KF27_REF pose=upper_foyer met=9/9",
        "build/qa/p0b_roi_stats.py --port docs/reference/clip_1795033698901/clean/KF27_03m27s_foyer_security_beam.jpg --pose upper_foyer --reference-only",
    ),
    # The ratchet gate itself. It cannot bind to the runner's in-run
    # `gate_ratchet.log`: the runner truncates that file while opening the gate,
    # *before* this checker runs, so a self-read would be circular. It binds to
    # the static tracked `gate_ratchet_poststamp.log` (a real `make gate-ratchet`
    # PASS output) instead. The in-run gate is enforced by its exit code.
    "gate_ratchet": (
        "GATE_RATCHET: PASS",
        "make gate-ratchet",
    ),
}

# --- runner <-> ratchet binding self-check --------------------------------
# Every gate `build/qa/run_final_gates.sh` invokes must be bound here to the
# ratchet key(s) that prove it. This is a committed assertion, not a count
# derived at runtime: deleting a runner gate, deleting a binding, pointing a
# binding at the wrong log, or adding an unbound gate fails before the full
# suite runs (the checker parses the runner; see `check_runner_bindings`).
#
# `gate_ratchet` maps to no in-run key because the runner truncates
# `$OUT/gate_ratchet.log` *before* this checker reads it; the ratchet binds the
# static tracked `gate_ratchet_poststamp.log` instead (STATIC_BINDINGS below),
# and the in-run gate is enforced by its exit code.
# Raised 67 -> 70 for W2-A (#205/#206/#242): test_check_nav_census,
# test_analyze_counts, test_e2e_errscan_min_tamper (marker-only gates).
EXPECTED_RUNNER_GATE_COUNT = 74
RUNNER_PATH = ROOT / "build/qa" / "run_final_gates.sh"
PARALLEL_RUNNER_PATH = ROOT / "build" / "qa" / "run_gates_parallel.sh"
# Pinned parallel census (C3-4/5/6, re-derived live via --list): 144 tasks
# (py 79 / godot 56 / smoke 1 / tail 8). History: 126 at 6f1c4879 (py 61),
# +16 tools/test_*.py glob tasks landed since (anim_meta_a1, clues_a1,
# devices_breakable, locres, loot, materials_determinism_a1,
# niagara_events, niagara_overrides_a1, settings_keptratio_a1,
# tables_ability_tags_a1, vfx_fxparse, wwise_actions_a1 + pytest-bridged
# producer_re/ai_graphs/gas/a5_vo_rows_pytest) -> 142; +2 (parse_ping_system,
# parse_ui_colors, clean-room M1) -> 144. A new
# tools/test_*.py is globbed by the runner and therefore raises this count
# -- bump the pin AND add its binding in the same commit, never silently.
# Re-derived live at the GATE PURGE lane (tasks=142, py 77 / godot 56 /
# smoke 1 / tail 8); re-derived at clean-room M1 (tasks=144, py 79).
EXPECTED_PARALLEL_TASK_COUNT = 144
RUNNER_GATE_BINDINGS: dict[str, tuple[str, ...]] = {
    "gate_manifest": ("gate_manifest",),
    "compile": ("compile",),
    "run_tests": ("run_tests",),
    "m2": ("m2",),
    "probe_p1_safe": ("probe_p1_safe",),
    "probe_p1_doors": ("probe_p1_doors",),
    "probe_p1_beams": ("probe_p1_beams",),
    "probe_landscape_mask": ("probe_landscape_mask",),
    "probe_p1_ward": ("probe_p1_ward",),
    "probe_p1_street": ("probe_p1_street",),
    "probe_guard_positions_guildhall": ("probe_guard_positions_guildhall",),
    "probe_guard_positions_old_manor": ("probe_guard_positions_old_manor",),
    "probe_collision_authored": ("probe_collision", "probe_collision_maps"),
    "probe_collision_authored_aabb": ("probe_collision_aabb",),
    "probe_lock_inventory": ("lock_inventory",),
    "probe_safe_dressing": (),
    "probe_render_t07": (),
    "probe_turret_120_122": (),
    "probe_turret_tracking": (),
    "wave2_probes": ("wave2_probes",),
    "probe_den_ui": ("probe_den_ui",),
    "nav_runtime_probe": ("nav_runtime_probe",),
    "probe_niagara": ("probe_niagara",),
    "probe_statetree_shadow": ("probe_statetree_shadow",),
    "probe_door_walk": ("probe_door_walk",),
    "probe_viewmodel_truth": ("probe_viewmodel_truth",),
    "probe_geometry_placement": ("probe_geometry_placement",),
    "probe_mirror_split": ("probe_mirror_split",),
    "probe_blackjack_race": ("probe_blackjack_race",),
    "probe_device_meshes": ("probe_device_meshes",),
    "probe_gc_destruction": ("probe_gc_destruction",),
    "test_gc_break_trigger": ("test_gc_break_trigger",),
    "test_w10a2_civilian": ("test_w10a2_civilian",),
    "test_w10a2_guard_placement": ("test_w10a2_guard_placement",),
    "test_beam_geometry": ("beam_geometry",),
    "test_roof_collision": ("test_roof_collision",),
    "probe_leak": ("probe_leak",),
    "e2e": ("e2e",),
    "e2e_a2": ("e2e_a2",),
    "e2e_p2": ("e2e_p2",),
    "e2e_errscan": ("e2e_errscan",),
    "parity_only": ("parity_only",),
    "test_w10a2_cream": ("test_w10a2_cream",),
    "test_audio_control": ("test_audio_control",),
    "test_vo_director": ("test_vo_director",),
    "probe_auto_exposure": ("probe_auto_exposure",),
    "probe_cubemap": ("probe_cubemap",),
    "probe_p5_ui": ("probe_p5_ui",),
    "test_capture_p5_filter": ("test_capture_p5_filter",),
    "probe_den_spawn": ("probe_den_spawn",),
    "probe_den_window": ("probe_den_window",),
    "probe_route_npcs": ("probe_route_npcs",),
    "p0b_capture_dry_run": ("p0b_capture_dry_run",),
    "p0b_capture_self_test": ("p0b_capture_self_test",),
    "p0b_manifest_validate": ("p0b_capture",),
    "p0b_kf27_reference": ("p0b_kf27_reference",),
    "p0b_route_self_test": ("p0b_route_self_test",),
    "runtime_smoke": ("runtime_smoke",),
    "runtime_smoke_scan": ("runtime_smoke_scan",),
    "producer_tests": ("producer_tests",),
    "test_check_nav_census": (),
    "test_analyze_counts": (),
    "test_e2e_errscan_min_tamper": (),
    "string_audit": ("string_audit",),
    "literal_greps": ("literal_greps",),
    "audit": ("audit",),
    "texture_cap": ("texture_cap",),
    "perf_guard_contract": ("perf_guard_contract",),
    "export_preset_guard": ("export_preset_guard",),
    "probe_s12_spawn_ab": ("probe_s12_spawn_ab",),
    "probe_den_script_leak": ("probe_den_script_leak",),
    "probe_scene_variant_overrides": ("probe_scene_variant_overrides",),
    "gate_ratchet": (),
    "gdunit_pilot": ("gdunit_pilot",),
}
# Parallel-runner bindings (C3-P1-8): every task `run_gates_parallel.sh --list`
# enumerates must appear here. Partition of the 142 live tasks (re-derived
# live at the GATE PURGE lane by exact/alias/serial-only/parallel-only
# census of the binding dicts): 69 exact (name == ratchet key: 64 prior +
# 5 numeric-marker glob keys (producer_re, ai_graphs, gas, a5_vo_rows_pytest,
# niagara_events)) + 5 alias (probe_collision_authored ->
# probe_collision/probe_collision_maps, probe_lock_inventory ->
# lock_inventory, test_beam_geometry -> beam_geometry,
# probe_collision_authored_aabb -> probe_collision_aabb, p0b_manifest_validate
# -> p0b_capture) + 8 serial marker-only () (incl. gate_ratchet, bound via
# STATIC_BINDINGS) + 60 parallel-only () (57 tools/test_*.py glob still
# marker-none + test_parse_nav + test_fetch_vgmstream + probe_leak_env;
# exit-code/marker is their whole contract, mirroring the serial ()
# precedent; the 5 numeric-marker glob tasks -- producer_re, ai_graphs,
# gas, a5_vo_rows_pytest, niagara_events -- carry exact LOG_GATES bindings
# below instead). 69+5+8+60 = 142.
PARALLEL_MARKER_ONLY_PARALLEL_ONLY = frozenset(
    {
        "probe_leak_env",
        "test_anim_consumer_pins",
        "test_bughunt_m11_ini_progression",
        "test_build_port_copy_table",
        "test_census",
        "test_check_consumers",
        "test_check_consumers_umg",
        "test_check_literal_greps",
        "test_convert_wwise_stamp",
        "test_cubemap_export_check",
        "test_extractor_cli",
        "test_extractor_config",
        "test_extract_recipe",
        "test_face_mean",
        "test_fetch_vgmstream",
        "test_hygiene",
        "test_key_contracts",
        "test_ladder_truck",
        "test_manifest_audit",
        "test_parse_collision",
        "test_parse_contracts",
        "test_parse_cubemap",
        "test_parse_curves",
        "test_parse_devices",
        "test_parse_devices_coverage",
        "test_parse_ping_system",
        "test_parse_ui_colors",
        "test_parse_gameplay",
        "test_parse_input",
        "test_parse_interactables",
        "test_parse_level_splines",
        "test_parse_materials",
        "test_parse_materials_coverage",
        "test_parse_nav",
        "test_parse_project_ini",
        "test_parse_quests",
        "test_parse_scene_variants",
        "test_parse_tables_door_emit_0703",
        "test_parse_tables_lockdown_ambient_262",
        "test_parse_tables_require_variant",
        "test_parse_umg",
        "test_parse_anim_meta_a1",
        "test_parse_clues_a1",
        "test_parse_devices_breakable",
        "test_parse_locres",
        "test_parse_loot",
        "test_parse_materials_determinism_a1",
        "test_parse_niagara_overrides_a1",
        "test_parse_settings_keptratio_a1",
        "test_parse_tables_ability_tags_a1",
        "test_parse_vfx_fxparse",
        "test_parse_wwise_actions_a1",
        "test_producer_cli",
        "test_stealthball_array",
        "test_toolchain_pins",
        "test_turret_base_startson",
        "test_ui_pixel_stats",
        "test_usd_to_gltf_duration",
        "test_wave3_parser",
        "test_wave4_parser_census",
        "test_wave4_producers",
        "test_wave5_data_qa",
    }
)
PARALLEL_BINDINGS: dict[str, tuple[str, ...]] = {
    "test_anti_vacuity": ("test_anti_vacuity",),
    "oracle_gate": ("oracle_gate",),
    "test_parse_producer_re": ("test_parse_producer_re",),
    "test_parse_ai_graphs": ("test_parse_ai_graphs",),
    "test_parse_gas": ("test_parse_gas",),
    "test_parse_niagara_events": ("test_parse_niagara_events",),
    "test_a5_vo_rows_pytest": ("test_a5_vo_rows_pytest",),
    "test_anim_consumer_pins": (),
    "test_bughunt_m11_ini_progression": (),
    "test_build_port_copy_table": (),
    "test_census": (),
    "test_check_consumers": (),
    "test_check_consumers_umg": (),
    "test_check_literal_greps": (),
    "test_convert_wwise_stamp": (),
    "test_cubemap_export_check": (),
    "test_extractor_cli": (),
    "test_extractor_config": (),
    "test_extract_recipe": (),
    "test_face_mean": (),
    "test_hygiene": (),
    "test_key_contracts": (),
    "test_ladder_truck": (),
    "test_manifest_audit": (),
    "test_parse_collision": (),
    "test_parse_contracts": (),
    "test_parse_cubemap": (),
    "test_parse_curves": (),
    "test_parse_devices_coverage": (),
    "test_parse_devices": (),
    "test_parse_gameplay": (),
    "test_parse_input": (),
    "test_parse_interactables": (),
    "test_parse_level_splines": (),
    "test_parse_ping_system": (),
    "test_parse_ui_colors": (),
    "test_parse_materials_coverage": (),
    "test_parse_materials": (),
    "test_parse_project_ini": (),
    "test_parse_quests": (),
    "test_parse_scene_variants": (),
    "test_parse_tables_door_emit_0703": (),
    "test_parse_tables_lockdown_ambient_262": (),
    "test_parse_tables_require_variant": (),
    "test_parse_umg": (),
    "test_parse_anim_meta_a1": (),
    "test_parse_clues_a1": (),
    "test_parse_devices_breakable": (),
    "test_parse_locres": (),
    "test_parse_loot": (),
    "test_parse_materials_determinism_a1": (),
    "test_parse_niagara_overrides_a1": (),
    "test_parse_settings_keptratio_a1": (),
    "test_parse_tables_ability_tags_a1": (),
    "test_parse_vfx_fxparse": (),
    "test_parse_wwise_actions_a1": (),
    "test_producer_cli": (),
    "test_stealthball_array": (),
    "test_toolchain_pins": (),
    "test_turret_base_startson": (),
    "test_ui_pixel_stats": (),
    "test_usd_to_gltf_duration": (),
    "test_wave3_parser": (),
    "test_wave4_parser_census": (),
    "test_wave4_producers": (),
    "test_wave5_data_qa": (),
    "test_parse_nav": (),
    "test_check_nav_census": (),
    "gate_manifest": ("gate_manifest",),
    "compile": ("compile",),
    "m2": ("m2",),
    "probe_p1_doors": ("probe_p1_doors",),
    "probe_p1_street": ("probe_p1_street",),
    "probe_guard_positions_guildhall": ("probe_guard_positions_guildhall",),
    "probe_collision_authored": ("probe_collision", "probe_collision_maps"),
    "probe_lock_inventory": ("lock_inventory",),
    "probe_niagara": ("probe_niagara",),
    "probe_door_walk": ("probe_door_walk",),
    "probe_viewmodel_truth": ("probe_viewmodel_truth",),
    "probe_geometry_placement": ("probe_geometry_placement",),
    "probe_blackjack_race": ("probe_blackjack_race",),
    "probe_device_meshes": ("probe_device_meshes",),
    "probe_gc_destruction": ("probe_gc_destruction",),
    "test_gc_break_trigger": ("test_gc_break_trigger",),
    "test_w10a2_civilian": ("test_w10a2_civilian",),
    "test_w10a2_guard_placement": ("test_w10a2_guard_placement",),
    "test_beam_geometry": ("beam_geometry",),
    "probe_leak": ("probe_leak",),
    "test_w10a2_cream": ("test_w10a2_cream",),
    "probe_den_script_leak": ("probe_den_script_leak",),
    "probe_scene_variant_overrides": ("probe_scene_variant_overrides",),
    "probe_collision_authored_aabb": ("probe_collision_aabb",),
    "probe_guard_positions_old_manor": ("probe_guard_positions_old_manor",),
    "probe_statetree_shadow": ("probe_statetree_shadow",),
    "probe_leak_env": (),
    "probe_p1_safe": ("probe_p1_safe",),
    "probe_p1_beams": ("probe_p1_beams",),
    "probe_landscape_mask": ("probe_landscape_mask",),
    "probe_p1_ward": ("probe_p1_ward",),
    "probe_safe_dressing": (),
    "probe_turret_120_122": (),
    "probe_turret_tracking": (),
    "probe_render_t07": (),
    "probe_den_ui": ("probe_den_ui",),
    "probe_mirror_split": ("probe_mirror_split",),
    "e2e_p2": ("e2e_p2",),
    "parity_only": ("parity_only",),
    "test_audio_control": ("test_audio_control",),
    "test_vo_director": ("test_vo_director",),
    "probe_auto_exposure": ("probe_auto_exposure",),
    "probe_cubemap": ("probe_cubemap",),
    "probe_p5_ui": ("probe_p5_ui",),
    "probe_den_spawn": ("probe_den_spawn",),
    "probe_den_window": ("probe_den_window",),
    "probe_route_npcs": ("probe_route_npcs",),
    "test_capture_p5_filter": ("test_capture_p5_filter",),
    "wave2_probes": ("wave2_probes",),
    "nav_runtime_probe": ("nav_runtime_probe",),
    "export_preset_guard": ("export_preset_guard",),
    "probe_s12_spawn_ab": ("probe_s12_spawn_ab",),
    "test_roof_collision": ("test_roof_collision",),
    "runtime_smoke": ("runtime_smoke",),
    "run_tests": ("run_tests",),
    "e2e": ("e2e",),
    "e2e_a2": ("e2e_a2",),
    "e2e_errscan": ("e2e_errscan",),
    "producer_tests": ("producer_tests",),
    "audit": ("audit",),
    "test_analyze_counts": (),
    "gate_ratchet": (),
    "p0b_manifest_validate": ("p0b_capture",),
    "p0b_kf27_reference": ("p0b_kf27_reference",),
    "runtime_smoke_scan": ("runtime_smoke_scan",),
    "test_e2e_errscan_min_tamper": (),
    "p0b_route_self_test": ("p0b_route_self_test",),
    "test_fetch_vgmstream": (),
    "perf_guard_contract": ("perf_guard_contract",),
    "string_audit": ("string_audit",),
    "literal_greps": ("literal_greps",),
    "texture_cap": ("texture_cap",),
    "p0b_capture_dry_run": ("p0b_capture_dry_run",),
    "p0b_capture_self_test": ("p0b_capture_self_test",),
    "gdunit_pilot": ("gdunit_pilot",),
    "visual_gate": ("visual_gate",),
}
# Ratchet keys that are deliberately bound to a static tracked log instead of a
# runner gate's `$OUT` log.
STATIC_BINDINGS: dict[str, str] = {
    "gate_ratchet": (
        "the runner truncates gate_ratchet.log before this checker reads it; "
        "bound to the static tracked gate_ratchet_poststamp.log run"
    ),
}
# Ratchet keys bound ONLY to parallel-runner tasks (no serial
# run_final_gates.sh gate exists for them), mirroring STATIC_BINDINGS: the
# serial-used check in check_runner_bindings exempts exactly these names,
# and check_parallel_bindings still requires each to be a real parallel
# task mapped to a LOG_GATES/PROBE_GATES key with a matching evidence log.
# Cycle-4 Lane G: G3 anti-vacuity lint + G2 oracle diff (numeric floors,
# never marker-only). Adding a name here without a parallel task fails
# closed in check_parallel_bindings; adding a LOG_GATES key without naming
# it here (or binding it serially) fails closed in check_runner_bindings.
PARALLEL_ONLY_BINDINGS: dict[str, str] = {
    "test_anti_vacuity": (
        "parallel py-shard task test_anti_vacuity (gate_hardening_plan.md G3); "
        "no serial gate"
    ),
    "oracle_gate": (
        "parallel py-shard task oracle_gate (gate_hardening_plan.md G2); "
        "no serial gate, fail-closed UNRESIDENT while the live dump is absent"
    ),
    "visual_gate": (
        "parallel py-shard task visual_gate (VIS-1TO1, visual_fidelity_v2.md); "
        "no serial gate. CI-bound form is --self-test only; full pilot "
        "scoring is manual until fresh HEAD captures exist (NOREF=FAIL)"
    ),
    "test_parse_producer_re": (
        "parallel py-shard task test_parse_producer_re (__main__ pytest "
        "bridge; numeric marker R:[0-9]+ passed, floor 8 collected -- a "
        "zero-collected run exits 5 and matches no marker); no serial gate "
        "beyond qa_producer_tests folding it into producer_tests"
    ),
    "test_parse_ai_graphs": (
        "parallel py-shard task test_parse_ai_graphs (__main__ pytest bridge; "
        "floor 12 collected); no serial gate beyond producer_tests fold"
    ),
    "test_parse_gas": (
        "parallel py-shard task test_parse_gas (__main__ pytest bridge; "
        "floor 6 collected); no serial gate beyond producer_tests fold"
    ),
    "test_a5_vo_rows_pytest": (
        "parallel py-shard task test_a5_vo_rows_pytest (__main__ pytest "
        "bridge; floor 3 collected, measured live); no serial gate beyond "
        "producer_tests fold"
    ),
    "test_parse_niagara_events": (
        "parallel py-shard task test_parse_niagara_events (script-style with "
        "__main__; numeric marker R:ALL PASS \\([0-9]+ checks\\), floor 72 "
        "checks measured live); no serial gate beyond producer_tests fold"
    ),
}

RUNNER_GATE_RE = re.compile(
    r'^\s*(?:gate|gate_marker|gate_marker_re)\s+([a-z0-9_]+)\s+"\$OUT/([A-Za-z0-9_.-]+)"',
    re.MULTILINE,
)

_PARALLEL_LIST_HEADER = "shard\tname\ttimeout\tmarker\tcommand"


def parse_parallel_tasks(text: str) -> dict[str, tuple[str, str]]:
    """Parse `--list` TSV output into {name: (shard, marker)}.

    Pure function (tamper-testable). Fails closed (ValueError) on a missing/
    wrong header, a malformed row, or a duplicate task name — the caller turns
    that into a checker FAIL, never a silent pass.
    """
    lines = text.splitlines()
    if not lines or lines[0] != _PARALLEL_LIST_HEADER:
        raise ValueError(
            f"parallel --list header is {lines[0] if lines else '<empty>'!r}, "
            f"expected {_PARALLEL_LIST_HEADER!r}"
        )
    tasks: dict[str, tuple[str, str]] = {}
    for lineno, line in enumerate(lines[1:], start=2):
        if not line:
            continue
        parts = line.split("\t")
        if len(parts) < 5:
            raise ValueError(f"parallel --list line {lineno} has {len(parts)} fields")
        shard, name, _timeout, marker = parts[0], parts[1], parts[2], parts[3]
        if not shard or not name:
            raise ValueError(f"parallel --list line {lineno} has an empty shard/name")
        if name in tasks:
            raise ValueError(f"parallel --list declares task {name!r} more than once")
        tasks[name] = (shard, marker)
    return tasks


def list_parallel_tasks() -> dict[str, tuple[str, str]]:
    """Enumerate the parallel runner via its own --list (single source of truth)."""
    proc = subprocess.run(
        ["bash", str(PARALLEL_RUNNER_PATH), "--list"],
        capture_output=True,
        text=True,
        cwd=ROOT,
        timeout=60,
    )
    if proc.returncode != 0:
        raise ValueError(
            f"parallel runner --list exited {proc.returncode}: {proc.stderr.strip()[:200]}"
        )
    return parse_parallel_tasks(proc.stdout)


def check_parallel_bindings(
    evidence: dict,
    binding_keys: set[str],
    expected_count: int = EXPECTED_PARALLEL_TASK_COUNT,
    bindings: dict[str, tuple[str, ...]] | None = None,
    tasks: dict[str, tuple[str, str]] | None = None,
) -> None:
    """Assert the parallel task set and PARALLEL_BINDINGS agree (fail closed).

    Every parallel task must be bound: exact/alias keys must be real ratchet
    keys with an evidence entry whose log name is `<key>.log` or the task's
    own log; marker-only () tasks must be in the explicit allowlist with a
    reason (serial marker-only set or PARALLEL_MARKER_ONLY_PARALLEL_ONLY).
    `bindings`/`tasks` are injectable for the tamper harness.
    """
    bound = PARALLEL_BINDINGS if bindings is None else bindings
    if not PARALLEL_RUNNER_PATH.is_file():
        fail(f"missing parallel runner {PARALLEL_RUNNER_PATH.relative_to(ROOT)}")
        return
    if tasks is None:
        try:
            tasks = list_parallel_tasks()
        except (ValueError, subprocess.SubprocessError, OSError) as exc:
            fail(f"cannot enumerate parallel tasks: {exc}")
            return
    if len(tasks) != expected_count:
        fail(
            f"parallel runner declares {len(tasks)} tasks, expected "
            f"{expected_count}; a task was deleted or added without "
            "updating check_gate_ratchet.py (pin + binding in one commit)"
        )
    declared = set(bound)
    parsed = set(tasks)
    for name in sorted(parsed - declared):
        fail(
            f"parallel task {name!r} has no binding in check_gate_ratchet.py "
            "(add it to PARALLEL_BINDINGS with its ratchet key, or to "
            "PARALLEL_MARKER_ONLY_PARALLEL_ONLY with a reason)"
        )
    for name in sorted(declared - parsed):
        fail(
            f"PARALLEL_BINDINGS names {name!r} but the parallel runner no "
            "longer declares that task"
        )
    for name in sorted(parsed & declared):
        keys = bound[name]
        if not keys:
            if name in STATIC_BINDINGS:
                continue
            if name in RUNNER_GATE_BINDINGS and not RUNNER_GATE_BINDINGS[name]:
                continue
            if name in PARALLEL_MARKER_ONLY_PARALLEL_ONLY:
                continue
            fail(
                f"parallel task {name!r} is marker-only () but is neither a "
                "serial marker-only gate nor in "
                "PARALLEL_MARKER_ONLY_PARALLEL_ONLY (explicit allowlist)"
            )
            continue
        for key in keys:
            if key not in binding_keys:
                fail(
                    f"parallel task {name!r} maps to unknown ratchet key {key!r} "
                    "(no LOG_GATES/PROBE_GATES binding)"
                )
                continue
            log_name = evidence.get(key)
            if not log_name:
                fail(
                    f"parallel task {name!r} maps to ratchet key {key!r} "
                    f"but evidence has no entry for it (add evidence.{key})"
                )
                continue
            expected_log = Path(str(log_name)).name
            # Parallel tasks write $OUT/<name>.log by construction; the bound
            # evidence log must be that file or the key's own <key>.log.
            if expected_log not in (f"{name}.log", f"{key}.log"):
                fail(
                    f"parallel task {name!r} writes {name + '.log'!r} but ratchet "
                    f"key {key!r} binds {expected_log!r}"
                )
    print(
        f"PASS: parallel runner/binding self-check {len(tasks)} tasks, "
        f"{len(bound)} bindings"
    )


def check_runner_bindings(
    evidence: dict, binding_keys: set[str], log_dir: Path
) -> None:
    """Assert the runner gate set and the ratchet binding set agree."""
    if not RUNNER_PATH.is_file():
        fail(f"missing runner {RUNNER_PATH.relative_to(ROOT)}")
        return
    text = RUNNER_PATH.read_text()
    runner: dict[str, str] = {}
    for match in RUNNER_GATE_RE.finditer(text):
        name, log_name = match.group(1), match.group(2)
        if name in runner:
            fail(f"runner declares gate {name!r} more than once")
        runner[name] = log_name

    if len(runner) != EXPECTED_RUNNER_GATE_COUNT:
        fail(
            f"runner declares {len(runner)} gates, expected "
            f"{EXPECTED_RUNNER_GATE_COUNT}; a gate was deleted or added without "
            "updating check_gate_ratchet.py"
        )

    declared = set(RUNNER_GATE_BINDINGS)
    parsed = set(runner)
    for name in sorted(parsed - declared):
        fail(
            f"runner gate {name!r} has no binding in check_gate_ratchet.py "
            "(add it to RUNNER_GATE_BINDINGS with its ratchet key)"
        )
    for name in sorted(declared - parsed):
        fail(
            f"RUNNER_GATE_BINDINGS names {name!r} but the runner no longer "
            "declares that gate"
        )

    for name in sorted(parsed & declared):
        for key in RUNNER_GATE_BINDINGS[name]:
            if key not in binding_keys:
                fail(
                    f"runner gate {name!r} maps to unknown ratchet key {key!r} "
                    "(no LOG_GATES/PROBE_GATES binding)"
                )
                continue
            log_name = evidence.get(key)
            if not log_name:
                # Fail here (not only in the log loop): in logless CI the
                # LOG_GATES/PROBE_GATES loops do not run, so a deleted
                # evidence entry would otherwise PASS.
                fail(
                    f"runner gate {name!r} maps to ratchet key {key!r} "
                    "but evidence has no entry for it "
                    f"(add evidence.{key})"
                )
                continue
            expected_log = Path(str(log_name)).name
            if expected_log != runner[name]:
                fail(
                    f"runner gate {name!r} writes {runner[name]!r} but ratchet "
                    f"key {key!r} binds {expected_log!r}"
                )

    used = {key for keys in RUNNER_GATE_BINDINGS.values() for key in keys}
    for key in sorted(
        binding_keys - used - set(STATIC_BINDINGS) - set(PARALLEL_ONLY_BINDINGS)
    ):
        fail(
            f"ratchet binding {key!r} is not bound to any runner gate "
            "and is not a declared static/parallel-only binding"
        )
    for key in sorted(set(STATIC_BINDINGS) - binding_keys):
        fail(f"static binding {key!r} is not a LOG_GATES/PROBE_GATES key")
    for key in sorted(set(PARALLEL_ONLY_BINDINGS) - binding_keys):
        fail(f"parallel-only binding {key!r} is not a LOG_GATES/PROBE_GATES key")

    # Static bindings must stay inside the repo root (existence is checked in
    # the log-verification phase when logs are present or required; the
    # missing-entry check below runs on every invocation so logless CI
    # still fails when the entry is deleted).
    for key in sorted(STATIC_BINDINGS):
        log_name = evidence.get(key)
        if not log_name:
            fail(f"static binding {key!r} has no evidence entry (add evidence.{key})")
            continue
        path = safe_join_under(ROOT, log_dir, str(log_name))
        if path is None:
            fail(f"static binding {key!r} path {log_name!r} escapes the repo root")

    print(
        f"PASS: runner/binding self-check {len(runner)} gates, "
        f"{len(binding_keys)} ratchet bindings"
    )


fails: list[str] = []


def fail(msg: str) -> None:
    fails.append(msg)
    print(f"FAIL: {msg}")


# Per-gate summary verification: the body of the LOG_GATES evidence loop in
# main(), factored so the tamper harness can drive it live with synthetic log
# text (marked-310 accepted / unmarked-310 rejected / plain-311 required).
# `get` is main's fail-closed ratchet reader; `match` is the spec-pattern
# match against the log text. Appends via fail(); returns None.
def verify_gate_summary(
    gate, spec, get, gates, match, text: str, log_name: str, command: str
) -> None:
    print(f"PASS: {log_name} proves {gate} ({spec['pattern'](gates[gate])!r})")
    # Round-3 marker-gated 310 exception (e2e ONLY): the documented T1-22-E
    # skip summary passes IFF the SKIP marker is in the same log.
    marker_verdict = None
    if spec.get("skip_marker_exception"):
        marker_verdict = skip_marker_verdict(
            spec, int(match.group(1)), int(match.group(2)), text
        )
        if marker_verdict == "proven":
            print(
                f"PASS: {log_name} records the documented T1-22-E skip "
                f"({match.group(1)}/{match.group(2)}) with the "
                f"{spec['skip_marker_exception']['marker']!r} marker"
            )
        elif marker_verdict == "unmarked":
            fail(
                f"{log_name} claims passed=310 total=311 without the "
                f"{spec['skip_marker_exception']['marker']!r} marker; "
                "an unmarked skip cannot prove the gate"
            )
            return
    for group, key in spec.get("minimums", []):
        captured = int(match.group(group))
        floor = get(gate, key)
        if marker_verdict == "proven" and (group, key) == (1, "passed"):
            # The exception IS the documented 310: the 311 floor stands for
            # every other run, this one log is proven by the marker.
            print(
                f"PASS: {log_name} records {gate}.{key}={captured} "
                "(marker-gated T1-22-E skip; floor 311 unchanged)"
            )
            continue
        if captured < floor:
            fail(
                f"{log_name} records {gate}.{key}={captured}, below the floor {floor} — "
                f"run `{command}` and commit the fresh log"
            )
        else:
            print(f"PASS: {log_name} records {gate}.{key}={captured} >= {floor}")
    equal = spec.get("equal_groups")
    if equal:
        left, right = int(match.group(equal[0])), int(match.group(equal[1]))
        if marker_verdict == "proven":
            print(
                f"PASS: {log_name}: {gate} passed {left} != total {right} "
                "accepted (marker-gated T1-22-E skip)"
            )
        elif left != right:
            fail(f"{log_name}: {gate} passed {left} != total {right}")
    for group, key in spec.get("zero_groups", ()):
        captured = int(match.group(group))
        if captured != 0:
            fail(
                f"{log_name} records {gate} group {group}={captured}, expected 0 — "
                f"run `{command}` and commit the fresh log"
            )
        else:
            # The pinned==0 side is enforced unconditionally above, so a
            # log-side 0 here only needs the measurement message.
            print(
                f"PASS: {log_name} records {gate} group {group}=0 "
                f"(pinned {gate}.{key}=0)"
            )
    # An exact pin: the log value must equal the ratchet value (not a floor).
    for group, key in spec.get("exact_groups", ()):
        captured = int(match.group(group))
        pinned = get(gate, key)
        if captured != pinned:
            fail(
                f"{log_name} records {gate}.{key}={captured}, expected exactly "
                f"{pinned} — run `{command}` and commit the fresh log"
            )
        else:
            print(f"PASS: {log_name} records {gate}.{key}={captured} == {pinned}")
    # A maximum pin: the log value may fall but not exceed the ceiling.
    for group, key in spec.get("maximums", ()):
        captured = int(match.group(group))
        ceiling = get(gate, key)
        if captured > ceiling:
            fail(
                f"{log_name} records {gate}.{key}={captured}, above the ceiling "
                f"{ceiling} — run `{command}` and commit the fresh log"
            )
        else:
            print(f"PASS: {log_name} records {gate}.{key}={captured} <= {ceiling}")
    # A gate whose log proves N separate cases by one PASS line each (rather
    # than one numeric summary) can bind the case count with a regex.
    for count_re, key in spec.get("count_patterns", ()):
        captured = len(re.findall(count_re, text))
        floor = get(gate, key)
        if captured < floor:
            fail(
                f"{log_name} records {gate}.{key}={captured}, below the floor "
                f"{floor} — run `{command}` and commit the fresh log"
            )
        else:
            print(f"PASS: {log_name} records {gate}.{key}={captured} >= {floor}")
    num_le_den = spec.get("num_le_den")
    if num_le_den:
        left, right = (
            int(match.group(num_le_den[0])),
            int(match.group(num_le_den[1])),
        )
        if right <= 0 or left > right:
            fail(f"{log_name}: {gate} coverage {left}/{right} is impossible")
    passes_key = spec["passes_key"]
    if passes_key:
        floor = get(gate, passes_key)
        passes = len(re.findall(r"^PASS\b", text, flags=re.MULTILINE))
        if passes >= floor:
            print(f"PASS: {log_name} records {passes} PASS >= {floor}")
        else:
            fail(
                f"{log_name} records {passes} PASS, below the {gate} floor {floor} — "
                f"run `{command}` and commit the fresh log"
            )


def main() -> int:
    generating_poststamp = False
    require_logs = False
    evidence_dir_arg = ""
    unknown: list[str] = []
    argv = sys.argv[1:]
    i = 0
    while i < len(argv):
        arg = argv[i]
        if arg == "--generating-poststamp":
            generating_poststamp = True
        elif arg == "--require-logs":
            require_logs = True
        elif arg == "--evidence-dir":
            i += 1
            if i >= len(argv):
                unknown.append(arg)
            else:
                evidence_dir_arg = argv[i]
        elif arg.startswith("--evidence-dir="):
            evidence_dir_arg = arg.split("=", 1)[1]
        else:
            unknown.append(arg)
        i += 1
    if unknown:
        print(f"FAIL: unknown argument(s) {unknown!r}")
        return 1
    if generating_poststamp:
        canary_error = _consume_poststamp_canary()
        if canary_error:
            print(f"FAIL: --generating-poststamp refused: {canary_error}")
            return 1
    if not RATCHET.exists():
        print(f"FAIL: missing {RATCHET.relative_to(ROOT)}")
        return 1
    try:
        data = json.loads(RATCHET.read_text(), object_pairs_hook=_no_duplicate_keys)
    except DuplicateKeyError as exc:
        print(
            f"FAIL: duplicate key {exc.key!r} in {RATCHET.relative_to(ROOT)} "
            "(last-wins would silently replace a pin)"
        )
        return 1
    except json.JSONDecodeError as exc:
        print(f"FAIL: {RATCHET.relative_to(ROOT)} is not valid JSON: {exc}")
        return 1
    if data.get("schema") != "tat2.gate_ratchet/1":
        fail(f"schema is {data.get('schema')!r}, expected tat2.gate_ratchet/1")
    measured_on = str(data.get("measured_on") or "")
    if not re.fullmatch(r"[0-9a-f]{7,40}", measured_on):
        fail(f"measured_on is {measured_on!r}, expected a commit SHA")
    else:
        print(f"PASS: measured_on={measured_on}")

    gates = data.get("gates") or {}
    if not isinstance(gates, dict) or not gates:
        fail("gates is missing or empty")
        return 1

    # Every gate value must be a non-negative int; no silent strings/bools.
    for gate, values in sorted(gates.items()):
        if not isinstance(values, dict):
            fail(f"gate {gate!r} is not an object")
            continue
        for key, value in sorted(values.items()):
            if not isinstance(value, int) or isinstance(value, bool) or value < 0:
                fail(f"{gate}.{key} is {value!r}, expected a non-negative int")
            else:
                print(f"PASS: {gate}.{key}={value}")
    if fails:
        print("\nGATE_RATCHET: FAIL (unusable baseline)")
        return 1

    # Structural invariants, derived from the gate names (not from counts).
    def get(gate: str, key: str) -> int:
        group = gates.get(gate)
        if not isinstance(group, dict) or key not in group:
            # Fail closed: a deleted pinned key must never fall through to a
            # -1 default that makes every `captured >= floor` comparison pass.
            fail(
                f"missing pinned key {gate}.{key} in gate_ratchet.json "
                "(fail closed; restore the key or re-measure the gate)"
            )
            return 0
        return int(group[key])

    for gate in ("compile", "run_tests", "m2", "e2e"):
        if get(gate, "broken" if gate == "compile" else "fails") != 0:
            fail(f"{gate} records a non-zero failure/broken count")
    if get("e2e", "passed") != get("e2e", "total"):
        fail(f"e2e passed {get('e2e', 'passed')} != total {get('e2e', 'total')}")
    if get("audit", "unexpected") != 0 or get("texture_cap", "offenders") != 0:
        fail("audit.unexpected/texture_cap.offenders must be 0")
    if get("perf_guard_contract", "fails") != 0:
        fail("perf_guard_contract.fails must be 0")
    den = get("audit", "coverage_den")
    num = get("audit", "coverage_num")
    if den <= 0 or num > den:
        fail(f"audit coverage {num}/{den} is impossible (num > den or den <= 0)")
    else:
        print(f"PASS: audit coverage {num}/{den} ({100.0 * num / den:.1f} %)")

    # Committed log evidence, one log per entry in `evidence`. A value with a
    # "/" is a repo-root-relative path (a later wave's own log directory); a
    # bare filename lives in `evidence.dir`, so older baselines are unchanged.
    evidence = data.get("evidence") or {}
    raw_dir = str(evidence.get("dir") or "docs/reports/logs")
    if raw_dir.startswith(("/", "\\", "~")) or ".." in Path(raw_dir).parts:
        fail(f"evidence.dir {raw_dir!r} escapes the repo root")
        log_dir = ROOT / "docs/reports/logs"
    else:
        log_dir = ROOT / raw_dir
        if not _path_is_under(log_dir, ROOT):
            fail(f"evidence.dir {raw_dir!r} escapes the repo root")
            log_dir = ROOT / "docs/reports/logs"

    # Parallel-runner override (CR #34): `--evidence-dir` beats the
    # TAT2_GATE_RATCHET_EVIDENCE_DIR env var, which beats `evidence.dir`
    # above. An absolute override is accepted (the parallel runner's $OUT
    # is absolute) iff it resolves under the repo root; a relative one is
    # taken relative to the repo root. An escaping override fails the run
    # closed (the fail() above already dooms the exit) and falls back to
    # the JSON dir so no other check reads a forged tree.
    override_dir = evidence_dir_arg or os.environ.get(EVIDENCE_DIR_ENV, "")
    if override_dir:
        candidate = Path(override_dir)
        if not candidate.is_absolute():
            candidate = ROOT / candidate
        if _path_is_under(candidate, ROOT):
            log_dir = candidate.resolve()
            print(
                f"PASS: evidence dir override {override_dir!r} -> "
                f"{log_dir.relative_to(ROOT)}"
            )
        else:
            fail(f"evidence dir override {override_dir!r} escapes the repo root")

    def evidence_path(log_name: str) -> Path | None:
        return safe_join_under(ROOT, log_dir, str(log_name))

    # Unconditional evidence-binding validation: required evidence names and
    # their repo-root-relative paths are enforced on EVERY run, including
    # logless CI (no local logs, no --require-logs). Only file existence and
    # log-content checks stay conditional on `verify_logs` below.
    _binding_keys = set(LOG_GATES) | set(PROBE_GATES) | {"probe_leak"}
    for _gate in sorted(_binding_keys):
        _log_name = evidence.get(_gate)
        if not _log_name:
            _command = (
                LOG_GATES.get(_gate, {}).get("command")
                or PROBE_GATES.get(_gate, ("", ""))[1]
            )
            fail(
                f"no evidence log named for {_gate!r} in gate_ratchet.json "
                f"(add evidence.{_gate}); run `{_command}` and commit its log"
            )
            continue
        if evidence_path(str(_log_name)) is None:
            fail(
                f"evidence.{_gate} path {_log_name!r} is absolute or contains '..' "
                "(it must stay under the repo root)"
            )
    for _key in sorted(STATIC_BINDINGS):
        _log_name = evidence.get(_key)
        if not _log_name:
            # check_runner_bindings already fails this; keep the ratchet-side
            # message stable without duplicating it here.
            continue
        if evidence_path(str(_log_name)) is None:
            fail(f"static binding {_key!r} path {_log_name!r} escapes the repo root")

    # Unconditional exact-zero pins (`zero_groups`): these are ratchet values,
    # not log measurements, so CI must enforce them even with no local logs.
    # The log loop below only checks the measured `captured != 0` side.
    for _gate, _spec in LOG_GATES.items():
        for _group, _key in _spec.get("zero_groups", ()):
            _pinned = get(_gate, _key) if _key else 0
            if _pinned != 0:
                fail(
                    f"{_gate}.{_key}={_pinned} must be an exact zero, not a floor — "
                    "restore the 0 pin"
                )
            else:
                print(f"PASS: {_gate}.{_key}=0 (exact-zero pin)")

    # Evidence-log timestamp coherence. The runner writes STARTED: before a gate
    # and FINISHED: after it; the file mtime is the final write. EVERY bound log
    # must carry both stamps: a log without them (or whose FINISHED predates
    # STARTED, or whose mtime predates STARTED) is an assembled artifact, not a
    # measurement. When the poststamp log itself is being generated
    # (`--generating-poststamp`), it is skipped here because the checker is
    # reading the previous artifact; a plain run after the mechanical capture
    # validates the new one.
    poststamp_log = str(evidence.get("gate_ratchet") or "")

    def verify_stamps(path: Path, log_name: str) -> None:
        if generating_poststamp and log_name == poststamp_log:
            print(f"SKIP: {log_name} timestamp self-check (generating artifact)")
            return
        text = path.read_text(errors="replace")
        starts = STARTED_RE.findall(text)
        finishes = FINISHED_RE.findall(text)
        if not starts or not finishes:
            fail(
                f"{log_name}: missing stamp pair (both STARTED: and FINISHED: "
                "are required) — an assembled artifact cannot prove a measurement"
            )
            return
        try:
            t0 = datetime.fromisoformat(starts[0])
            t1 = datetime.fromisoformat(finishes[-1])
        except ValueError as exc:
            fail(f"{log_name}: unparseable STARTED/FINISHED stamp ({exc})")
            return
        if t0.timestamp() > t1.timestamp():
            fail(
                f"{log_name}: STARTED {starts[0]} is after FINISHED {finishes[-1]} "
                "— the artifact was assembled, not measured"
            )
            return
        mtime = path.stat().st_mtime
        if mtime < t0.timestamp():
            fail(
                f"{log_name}: mtime {datetime.fromtimestamp(mtime).isoformat()} "
                f"predates STARTED {starts[0]} — the artifact was assembled, not measured"
            )
            return
        print(
            f"PASS: {log_name} stamps coherent (STARTED <= FINISHED, mtime >= STARTED)"
        )

    has_logs = log_dir.is_dir() and any(log_dir.glob("*.log"))
    verify_logs = require_logs or generating_poststamp or has_logs

    if verify_logs:
        if not log_dir.is_dir():
            rel_dir = (
                log_dir.relative_to(ROOT) if _path_is_under(log_dir, ROOT) else log_dir
            )
            fail(
                f"missing gate log directory {rel_dir} — "
                "run build/qa/run_final_gates.sh to generate local gate logs"
            )
        for key in sorted(STATIC_BINDINGS):
            if generating_poststamp and key == "gate_ratchet":
                continue
            log_name = evidence.get(key)
            if not log_name:
                continue
            path = evidence_path(str(log_name))
            if path is not None and not path.is_file():
                fail(f"static binding {key!r} points at a missing log {path}")

    for gate, spec in LOG_GATES.items() if verify_logs else ():
        log_name = evidence.get(gate)
        command = spec["command"]
        if not log_name:
            # Already failed in the unconditional binding check above.
            continue
        path = evidence_path(log_name)
        if path is None:
            # Already failed in the unconditional path check above.
            continue
        if not path.exists():
            fail(
                f"missing gate log {path.relative_to(ROOT)} for {gate!r} — "
                f"run `{command}` and commit the log"
            )
            continue
        text = path.read_text(errors="replace")
        verify_stamps(path, log_name)
        match = re.search(spec["pattern"](gates[gate]), text)
        if match is None:
            fail(
                f"{log_name} is stale or mismatched for {gate!r}: no "
                f"/{spec['pattern'](gates[gate])}/ — run `{command}` and commit the fresh log"
            )
            continue
        verify_gate_summary(gate, spec, get, gates, match, text, log_name, command)

    # Probe clean-ness (no count in the ratchet; a clean marker + no leaks).
    leak_name = evidence.get("probe_leak") if verify_logs else None
    if leak_name:
        path = evidence_path(leak_name)
        if path is None:
            # Already failed in the unconditional path check above.
            pass
        elif not path.exists():
            fail(
                f"missing gate log {path.relative_to(ROOT)} for probe_leak — run "
                "`TAT2_NO_DEN_PROBE=1 tools/godot --headless --path game --script res://probe_leak.gd` "
                "and commit the log"
            )
        else:
            text = path.read_text(errors="replace")
            verify_stamps(path, leak_name)
            if "PROBE start" not in text:
                fail(f"{leak_name} is not a probe_leak run (no 'PROBE start')")
            elif re.search(r"leaked at exit|SCRIPT ERROR", text):
                fail(
                    f"{leak_name} contains a leak or script error; the probe must be clean"
                )
            else:
                print(f"PASS: {leak_name} clean")

    for gate, (marker, command) in PROBE_GATES.items() if verify_logs else ():
        if generating_poststamp and gate == "gate_ratchet":
            print("SKIP: gate_ratchet poststamp self-check (generating artifact)")
            continue
        log_name = evidence.get(gate)
        if not log_name:
            # Already failed in the unconditional binding check above.
            continue
        path = evidence_path(log_name)
        if path is None:
            # Already failed in the unconditional path check above.
            continue
        if not path.exists():
            fail(
                f"missing gate log {path.relative_to(ROOT)} for {gate!r} — "
                f"run `{command}` and commit the log"
            )
            continue
        text = path.read_text(errors="replace")
        verify_stamps(path, log_name)
        if marker not in text:
            fail(f"{log_name} does not contain {marker!r} — run `{command}`")
        elif re.search(r"SCRIPT ERROR", text):
            fail(f"{log_name} contains a SCRIPT ERROR; the probe must be clean")
        else:
            print(f"PASS: {log_name} records {marker}")

    # A gate log that keeps its summary/footer but is otherwise gutted is not a
    # measurement. Pin a minimum size for the large logs and for the
    # small-but-real logs; a 5-line audit stub fails even if its summary and
    # stamps look right.
    for log_name, min_lines in (
        sorted({**LARGE_LOG_MIN_LINES, **SMALL_LOG_MIN_LINES}.items())
        if verify_logs
        else ()
    ):
        filename = f"{log_name}.log"
        lpath = log_dir / filename
        if not lpath.is_file():
            continue  # the evidence loops already fail a missing bound log
        n = len(lpath.read_text(errors="replace").splitlines())
        if n < min_lines:
            fail(
                f"{filename} has {n} line(s), below the pinned {min_lines}-line "
                "minimum — a gutted gate log is not a measurement"
            )
        else:
            print(f"PASS: {filename} has {n} lines >= {min_lines}")

    # The poststamp artifact must carry the checker's real output, not a bare
    # marker, and it must be bound to THIS ratchet: the measured_on lines must
    # equal the ratchet's measured_on, the runner/binding line must name the
    # exact committed counts, and the body must have the structural size of a
    # real run. Skipped while generating (the file is then the previous
    # artifact); a plain run after capture enforces it.
    if verify_logs and not generating_poststamp:
        poststamp_name = evidence.get("gate_ratchet")
        if poststamp_name:
            path = evidence_path(str(poststamp_name))
            if path is not None and path.exists():
                text = path.read_text(errors="replace")
                lines = text.count("\n") + (0 if text.endswith("\n") else 1)
                pass_lines = len(re.findall(r"^PASS:", text, re.MULTILINE))
                measured_lines = re.findall(
                    r"^PASS: measured_on=(\S+)$", text, re.MULTILINE
                )
                report_lines = re.findall(
                    r"^PASS: report names measured_on=(\S+)$", text, re.MULTILINE
                )
                binding_count = len(set(LOG_GATES) | set(PROBE_GATES) | {"probe_leak"})
                expected_binding = (
                    f"PASS: runner/binding self-check "
                    f"{EXPECTED_RUNNER_GATE_COUNT} gates, "
                    f"{binding_count} ratchet bindings"
                )
                expected_coverage = (
                    f"PASS: audit coverage "
                    f"{get('audit', 'coverage_num')}/{get('audit', 'coverage_den')}"
                )
                problems = []
                if measured_lines != [measured_on]:
                    problems.append(
                        f"measured_on lines {measured_lines!r} != [{measured_on!r}]"
                    )
                if report_lines != [measured_on]:
                    problems.append(
                        f"report measured_on lines {report_lines!r} != "
                        f"[{measured_on!r}]"
                    )
                if expected_binding not in text.splitlines():
                    problems.append(f"missing exact line {expected_binding!r}")
                if expected_coverage not in text:
                    problems.append(f"missing {expected_coverage!r}")
                if lines < POSTSTAMP_MIN_LINES:
                    problems.append(f"{lines} line(s) < {POSTSTAMP_MIN_LINES} minimum")
                if pass_lines < POSTSTAMP_MIN_PASS:
                    problems.append(
                        f"{pass_lines} PASS line(s) < {POSTSTAMP_MIN_PASS} minimum"
                    )
                if problems:
                    fail(
                        f"{poststamp_name} is not real checker output bound to "
                        f"measured_on={measured_on}: " + "; ".join(problems)
                    )
                else:
                    print(
                        f"PASS: {poststamp_name} carries real checker output "
                        f"bound to measured_on={measured_on} "
                        f"({lines} lines, {pass_lines} PASS, exact bindings)"
                    )

    if not verify_logs:
        rel_dir = (
            log_dir.relative_to(ROOT) if _path_is_under(log_dir, ROOT) else log_dir
        )
        print(
            f"SKIP: local gate logs absent under {rel_dir} "
            "(run build/qa/run_final_gates.sh locally for log verification)"
        )

    # Committed self-check: the runner gate set and the ratchet binding set must
    # agree. This runs before the report check and needs no Godot run, so a gate
    # or binding deleted on one side fails immediately.
    check_runner_bindings(
        evidence,
        set(LOG_GATES) | set(PROBE_GATES) | {"probe_leak"},
        log_dir,
    )
    check_parallel_bindings(
        evidence,
        set(LOG_GATES) | set(PROBE_GATES) | {"probe_leak"},
    )

    # The report must quote the ratchet values, so a stale report cannot claim a
    # green gate. Regexes are built from the JSON numbers.
    report_name = str(data.get("report") or DEFAULT_REPORT)
    report = safe_join_under(ROOT, ROOT, report_name)
    if report is None:
        fail(f"report path {report_name!r} is absolute or escapes the repo root")
    elif not report.exists():
        fail(f"missing {report.relative_to(ROOT)}")
    else:
        text = report.read_text()
        report_checks = {
            "compile": rf"compile\s*\|\s*{get('compile', 'checked')}\s*/\s*{get('compile', 'broken')}",
            "run_tests": rf"run_tests\s*\|\s*{get('run_tests', 'passes')}",
            "M2": rf"M2\s*\|\s*{get('m2', 'passes')}",
            "E2E": rf"E2E\s*\|\s*{get('e2e', 'passed')}\s*/\s*{get('e2e', 'total')}",
            "coverage": rf"{num}\s*/\s*{den}",
        }
        for label, pattern in report_checks.items():
            if re.search(pattern, text):
                print(f"PASS: report records {label} ({pattern!r})")
            else:
                fail(
                    f"report does not record {label}: no /{pattern}/ — update "
                    f"{report.relative_to(ROOT)} from the ratchet JSON"
                )
        report_measured_on = _extract_measured_on(text)
        if measured_on and report_measured_on == measured_on:
            print(f"PASS: report names measured_on={measured_on}")
        else:
            fail(
                f"report measured_on={report_measured_on!r} does not match "
                f"ratchet measured_on={measured_on!r}"
            )

    if fails:
        print(f"\nGATE_RATCHET: FAIL ({len(fails)} problem(s))")
        return 1
    print(
        "\nGATE_RATCHET: PASS (baseline and committed evidence agree; Godot gates run locally)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
