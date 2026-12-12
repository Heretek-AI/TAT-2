#!/usr/bin/env bash
# Permanent SEC-07 regression controls for TAT-2 issue #74 (evidence
# containment + fail-closed finalization).
#
# Exercises the four finalization negatives with stubbed
# flock/godot/xvfb-run/pgrep/nvidia-smi/python3 (no engine, no GPU):
#   1. route_driver.sh with driver.log replaced by a directory
#   2. p0b_route.sh --dry-run with dry-run.log replaced by a directory
#   3. p0b_capture.sh --dry-run with dry-run.log replaced by a directory
#   4. poststamp_gate_ratchet.sh with a missing parent directory
# plus a poststamp outside-root refusal and an allowed-root positive.
# Each negative must exit non-zero with no success wall/marker line and no
# regular final file (and no temp litter for poststamp).
#
#   bash build/qa/test_gamma74_evidence_failclosed.sh
#
# Wiring into run_final_gates.sh is intentionally left to the integrator:
# adding a gate changes every committed final log and needs a full re-stamp.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PASS=0
FAIL=0

note() { printf '%s\n' "$*"; }
ok() { PASS=$((PASS + 1)); note "PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); note "FAIL: $1" >&2; }

SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/tat2-gamma74-failclosed.XXXXXX")" || exit 2
trap 'rm -rf -- "$SCRATCH"' EXIT

STUBBIN="$SCRATCH/stubbin"
mkdir -p "$STUBBIN"
write_stub() {
  printf '%s\n' "$2" >"$STUBBIN/$1"
  chmod +x "$STUBBIN/$1"
}
write_stub flock 'printf "FLOCK_STUB\n"; exit 0'
write_stub godot 'printf "GODOT_STUB\n"; exit 0'
write_stub pgrep 'exit 1'
write_stub xvfb-run 'exit 0'
write_stub nvidia-smi 'printf "GPU_STUB\n"; exit 0'
# The $1 below belongs to the stub being written, not to this script.
# shellcheck disable=SC2016
write_stub python3 'case "${1:-}" in -c) printf "0123456789abcdef0123456789abcdef\n" ;; -B) printf "STUB_CHECKER\n" ;; *) exit 2 ;; esac'

fake_root() {
  local name="$1"
  shift
  local r="$SCRATCH/$name"
  mkdir -p "$r/build/qa" "$r/tools" "$r/game"
  local s
  for s in "$@"; do
    cp "$ROOT/build/qa/$s" "$r/build/qa/$s"
  done
  cp "$STUBBIN/godot" "$r/tools/godot"
  printf '%s' "$r"
}

# 1. route_driver tee failure: LOG path is a directory.
R="$(fake_root route route_driver.sh)"
mkdir -p "$SCRATCH/route-outside" "$R/evidence/tag" "$R/evidence/tag/driver.log"
if PATH="$STUBBIN:$PATH" bash "$R/build/qa/route_driver.sh" --tag=tag --seed=1 --out=evidence >"$R/stdout.log" 2>"$R/stderr.log"; then
  RC=0
else
  RC=$?
fi
if [ "$RC" -ne 0 ] && ! grep -q "ROUTE_DRIVER_WALL" "$R/stdout.log" && [ ! -f "$R/evidence/tag/driver.log" ]; then
  ok "route_driver tee failure exits $RC with no wall line and no regular log"
else
  bad "route_driver tee failure must fail closed (rc=$RC)"
fi

# 2. p0b_route append/mv failure: LOG path is a directory.
R="$(fake_root p0b-route p0b_route.sh)"
mkdir -p "$SCRATCH/p0b-route-outside" "$R/evidence/dry-run/dry-run.log"
if PATH="$STUBBIN:$PATH" P0B_ROUTE_EVIDENCE_DIR=evidence bash "$R/build/qa/p0b_route.sh" --dry-run --tag=t >"$R/stdout.log" 2>"$R/stderr.log"; then
  RC=0
else
  RC=$?
fi
if [ "$RC" -ne 0 ] && ! grep -q "P0B_ROUTE_WALL" "$R/stdout.log" && [ ! -f "$R/evidence/dry-run/dry-run.log" ] && [ ! -e "$R/evidence/dry-run/dry-run.log/dry-run.log.tmp" ]; then
  ok "p0b_route append/mv failure exits $RC with no wall line, no log, no nested tmp"
else
  bad "p0b_route append/mv failure must fail closed (rc=$RC)"
fi

# 3. p0b_capture mv failure: LOG path is a directory.
R="$(fake_root p0b-capture p0b_capture.sh)"
mkdir -p "$SCRATCH/p0b-capture-outside" "$R/evidence/dry-run/dry-run.log"
if PATH="$STUBBIN:$PATH" P0B_EVIDENCE_DIR=evidence bash "$R/build/qa/p0b_capture.sh" --dry-run --tag=t >"$R/stdout.log" 2>"$R/stderr.log"; then
  RC=0
else
  RC=$?
fi
if [ "$RC" -ne 0 ] && ! grep -q "P0B_CAPTURE_WALL" "$R/stdout.log" && [ ! -f "$R/evidence/dry-run/dry-run.log" ]; then
  ok "p0b_capture mv failure exits $RC with no wall line and no regular log"
else
  bad "p0b_capture mv failure must fail closed (rc=$RC)"
fi

# 4. poststamp mv failure: parent directory is missing; plus outside-root
# refusal and an allowed-root positive control.
R="$(fake_root poststamp poststamp_gate_ratchet.sh)"
TMPD="$SCRATCH/poststamp-tmp"
mkdir -p "$TMPD"
if PATH="$STUBBIN:$PATH" TMPDIR="$TMPD" bash "$R/build/qa/poststamp_gate_ratchet.sh" "$R/missing-parent/x.log" >"$R/stdout.log" 2>"$R/stderr.log"; then
  RC=0
else
  RC=$?
fi
LITTER="$(find "$TMPD" -name 'tat2-poststamp*' | wc -l)"
if [ "$RC" -ne 0 ] && [ ! -e "$R/missing-parent/x.log" ] && [ "$LITTER" -eq 0 ] && grep -q "No such file or directory" "$R/stderr.log"; then
  ok "poststamp missing-parent failure exits $RC with no output and no temp litter"
else
  bad "poststamp missing-parent failure must fail closed (rc=$RC litter=$LITTER)"
fi
mkdir -p "$SCRATCH/poststamp-outside"
if PATH="$STUBBIN:$PATH" TMPDIR="$TMPD" bash "$R/build/qa/poststamp_gate_ratchet.sh" "$SCRATCH/poststamp-outside/x.log" >"$R/stdout2.log" 2>"$R/stderr2.log"; then
  RC=0
else
  RC=$?
fi
if [ "$RC" -ne 0 ] && [ ! -e "$SCRATCH/poststamp-outside/x.log" ]; then
  ok "poststamp outside-root OUT refused with rc=$RC"
else
  bad "poststamp outside-root OUT must be refused (rc=$RC)"
fi
mkdir -p "$R/ok"
if PATH="$STUBBIN:$PATH" TMPDIR="$TMPD" bash "$R/build/qa/poststamp_gate_ratchet.sh" "$R/ok/x.log" >"$R/stdout3.log" 2>"$R/stderr3.log"; then
  RC=0
else
  RC=$?
fi
OUT_LITTER="$(find "$R/ok" -maxdepth 1 -name '.tat2-poststamp.*' | wc -l)"
TMPD_LITTER="$(find "$TMPD" -name 'tat2-poststamp*' | wc -l)"
if [ "$RC" -eq 0 ] && [ -f "$R/ok/x.log" ] && [ ! -L "$R/ok/x.log" ] && grep -q "STUB_CHECKER" "$R/ok/x.log" && grep -q "EXIT: 0" "$R/ok/x.log" && [ "$OUT_LITTER" -eq 0 ] && [ "$TMPD_LITTER" -eq 0 ]; then
  ok "poststamp allowed-root positive publishes rc=0 regular output with no temp litter"
else
  bad "poststamp allowed-root positive must stay functional (rc=$RC out_litter=$OUT_LITTER tmpd_litter=$TMPD_LITTER)"
fi

note "GAMMA74_FAILCLOSED cases=$((PASS + FAIL)) pass=$PASS fail=$FAIL"
if [ "$FAIL" -ne 0 ]; then
  exit 1
fi
exit 0
