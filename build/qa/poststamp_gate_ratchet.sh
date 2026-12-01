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
# SEC-06: OUT is allowlisted to repo-contained paths. This helper runs with
# the operator's privileges, but the publish target must still canonicalize
# under the repo root: an absolute OUT pointing anywhere else is refused
# (exit 2), as are multi-line values and non-plain characters. The raw value
# is checked for a symlink first: realpath would silently resolve it to its
# target. No parent is created here: a missing parent must fail the publish
# closed (exit 3), not be conjured.
if [ -L "$OUT" ]; then
  echo "ABORT: refusing to publish through symlink: $OUT" >&2
  exit 2
fi
case "$OUT" in
*$'\n'* | *$'\r'*)
  echo "ABORT: OUT must be a single line" >&2
  exit 2
  ;;
esac
# Traversal components are rejected even when they resolve inside the repo
# (`docs/../docs/x` normalizes in-root but is still rejected as input).
case "$OUT" in
*..*)
  echo "ABORT: OUT must not contain '..'" >&2
  exit 2
  ;;
esac
OUT="$(realpath -m -- "$OUT")"
case "$OUT" in
"$ROOT"/*) ;;
*)
  echo "ABORT: OUT must stay under the repo root ($ROOT)" >&2
  exit 2
  ;;
esac
case "$OUT" in
*[!A-Za-z0-9._/+@:=,-]*)
  echo "ABORT: OUT contains a character outside [A-Za-z0-9._/+@:=,-]" >&2
  exit 2
  ;;
esac
# If the parent exists, it must still resolve under the root (a planted link
# in the parent chain). A missing parent is left missing: the publish below
# then fails closed.
if [ -e "$(dirname "$OUT")" ]; then
  OUT_DIR_RESOLVED="$(realpath -- "$(dirname "$OUT")")"
  case "$OUT_DIR_RESOLVED" in
  "$ROOT" | "$ROOT"/*) ;;
  *)
    echo "ABORT: OUT dir resolves outside the repo root ($OUT_DIR_RESOLVED)" >&2
    exit 2
    ;;
  esac
fi
# Never publish through a link or over a non-regular file.
if [ -L "$OUT" ]; then
  echo "ABORT: refusing to publish through symlink: $OUT" >&2
  exit 2
fi
if [ -e "$OUT" ] && [ ! -f "$OUT" ]; then
  echo "ABORT: existing OUT is not a regular file: $OUT" >&2
  exit 2
fi

# The temp lives next to OUT on the same filesystem: the publish below is
# then an atomic rename, never a cross-filesystem copy that could follow a
# planted destination link. A missing parent fails here (mktemp reports
# "No such file or directory") instead of at the publish.
TMP="$(mktemp "$(dirname "$OUT")/.tat2-poststamp.XXXXXX")" || {
  echo "ABORT: cannot create temp file next to $OUT" >&2
  exit 2
}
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

printf '\nEXIT: %d\nFINISHED: %s\n' "$rc" "$(date -Is)" >>"$TMP" || {
  echo "FAIL: could not finalize poststamp temp file" >&2
  rm -f -- "$TMP" "$CANARY"
  trap - EXIT
  exit 3
}

# SEC-07: a failed publish must not exit 0 with a success marker and must not
# leave the temp files behind.
# Late re-verification immediately before the publish: OUT must not have
# become a symlink and must be absent or a regular non-hard-linked file.
# (With the temp on the same filesystem the move is an atomic rename, so
# this is defense in depth against a plant racing the earlier checks.
# The EXIT trap is still armed here, so an abort cleans both temp files.)
if [ -L "$OUT" ]; then
  echo "ABORT: refusing to publish through symlink: $OUT" >&2
  exit 2
fi
if [ -e "$OUT" ] && [ ! -f "$OUT" ]; then
  echo "ABORT: existing OUT is not a regular file: $OUT" >&2
  exit 2
fi
if [ -e "$OUT" ]; then
  _post_nlink="$(stat -c %h -- "$OUT" 2>/dev/null)" || {
    echo "ABORT: cannot determine link count for: $OUT" >&2
    exit 2
  }
  if [ "$_post_nlink" -gt 1 ]; then
    echo "ABORT: refusing to publish through hard-linked file: $OUT" >&2
    exit 2
  fi
fi
if ! mv -f -- "$TMP" "$OUT"; then
  echo "FAIL: could not publish poststamp $OUT" >&2
  rm -f -- "$TMP" "$CANARY"
  trap - EXIT
  exit 3
fi
trap - EXIT
# The checker consumes (deletes) the canary; remove it in case it survived so
# neither temp file litters the temp dir on success or failure.
rm -f -- "$CANARY"
# The published artefact must be a regular file, never a link.
if [ -L "$OUT" ] || [ ! -f "$OUT" ]; then
  echo "FAIL: published poststamp $OUT is not a regular file" >&2
  exit 3
fi
exit "$rc"
