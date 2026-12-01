#!/usr/bin/env bash
# Hold w for N seconds on the live :99 session, then capture a root frame.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SECS="${1:?usage: walk_step.sh <seconds> <out.png>}"
OUT="${2:?usage: walk_step.sh <seconds> <out.png>}"

# #133: OUT is written directly (import creates it), so a caller-supplied path
# must stay under the repo root or the shared capture scratch root. Mirrors
# route_driver.sh: plain-character class + realpath containment, fail closed
# before any xdotool/import invocation; the parent re-resolve is the t29
# symlink backstop (a planted symlink component cannot redirect the write).
case "$OUT" in
*..*)
  echo "ABORT: OUT must not contain .." >&2
  exit 2
  ;;
esac
case "$OUT" in
*[!A-Za-z0-9._/+@:=,-]*)
  echo "ABORT: OUT contains a character outside [A-Za-z0-9._/+@:=,-]" >&2
  exit 2
  ;;
esac
case "$OUT" in
/*) ;;
*) OUT="$ROOT/$OUT" ;;
esac
OUT="$(realpath -m -- "$OUT")"
case "$OUT" in
"$ROOT"/* | /tmp/opencode/*) ;;
*)
  echo "ABORT: OUT must stay under the repo root or /tmp/opencode" >&2
  exit 2
  ;;
esac
if [ -e "$(dirname -- "$OUT")" ]; then
  PARENT_RESOLVED="$(realpath -- "$(dirname -- "$OUT")")"
  case "$PARENT_RESOLVED" in
  "$ROOT" | "$ROOT"/* | /tmp/opencode | /tmp/opencode/*) ;;
  *)
    echo "ABORT: OUT parent resolves outside the repo root or /tmp/opencode ($PARENT_RESOLVED)" >&2
    exit 2
    ;;
  esac
fi

DISPLAY=:99 xdotool keydown w
sleep "$SECS"
DISPLAY=:99 xdotool keyup w
sleep 1
DISPLAY=:99 import -window root "$OUT"
echo "saved $OUT after ${SECS}s walk"
