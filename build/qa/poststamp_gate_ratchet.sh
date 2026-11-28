#!/usr/bin/env bash
# Mechanically capture the post-stamp gate-ratchet run.
#
# The runner's in-run `docs/reports/logs/final/gate_ratchet.log` must not be
# overwritten. This wrapper produces the post-stamp artefact in ONE pass:
# `STARTED:` is stamped before the checker runs, the checker's real stdout and
# exit code are captured, and `FINISHED:` is stamped after it. Nothing is
# hand-assembled and no line is edited.
#
# The checker validates the poststamp artefact itself (it is a static evidence
# log). During generation it is therefore run with `--generating-poststamp`,
# which skips only that self-referential entry; a plain run afterwards validates
# the finished artefact (stamps + content). See tools/check_gate_ratchet.py.
#
# SEC-07: a bare `--generating-poststamp` is a footgun (it can skip the one
# binding it is meant to replace). The checker only accepts the flag when this
# wrapper has minted a fresh nonce into a canary file and exported
# TAT2_GATE_RATCHET_{CANARY,NONCE}; the checker consumes (deletes) the canary. A
# direct `python3 tools/check_gate_ratchet.py --generating-poststamp` therefore
# exits non-zero. This is an accident guard, not authentication: the env/file
# pair is caller-forgeable by design; it only stops a flag being dropped in by
# mistake.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="${1:-$ROOT/docs/reports/logs/final/gate_ratchet_poststamp.log}"
case "$OUT" in
/*) ;;
*) OUT="$ROOT/$OUT" ;;
esac

TMP="$(mktemp "${TMPDIR:-/tmp}/tat2-poststamp.XXXXXX")" || exit 2
NONCE="$(python3 -c 'import secrets,sys; sys.stdout.write(secrets.token_hex(16))')" || {
  rm -f "$TMP"
  exit 2
}
CANARY="$(mktemp "${TMPDIR:-/tmp}/tat2-poststamp-canary.XXXXXX")" || {
  rm -f "$TMP"
  exit 2
}
printf '%s\n' "$NONCE" >"$CANARY" || {
  rm -f "$TMP" "$CANARY"
  exit 2
}
export TAT2_GATE_RATCHET_CANARY="$CANARY"
export TAT2_GATE_RATCHET_NONCE="$NONCE"
trap 'rm -f "$TMP" "$CANARY"' EXIT

{
  printf '== POST_STAMP gate_ratchet\n'
  printf 'COMMAND: python3 -B tools/check_gate_ratchet.py --generating-poststamp\n'
  printf 'CWD: .\n'
  printf 'STARTED: %s\n\n' "$(date -Is)"
} >"$TMP"

python3 -B "$ROOT/tools/check_gate_ratchet.py" --generating-poststamp >>"$TMP" 2>&1
rc=$?

printf '\nEXIT: %d\nFINISHED: %s\n' "$rc" "$(date -Is)" >>"$TMP"

mv -f -- "$TMP" "$OUT"
trap - EXIT
exit "$rc"
