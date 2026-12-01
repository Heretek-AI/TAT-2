#!/usr/bin/env bash
# Stop the live QA session and restore game/project.godot exactly.
#
# Operator-only teardown for the session started by session_start.sh: it kills
# only PIDs whose full command line contains the session's exact godot-bin
# pattern, one PID at a time. It never signals a process group (`kill -TERM
# -$pgid` could take siblings that share the group), and the bracket `pgrep -f
# '[g]odot-bin ...'` form keeps the pgrep itself out of the match set. Each
# PID is validated numeric before it is signalled.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
QA="$ROOT/build/qa"
cd "$ROOT" || exit 1

# TERM pass, then a KILL pass for stragglers. Both passes enumerate PIDs
# afresh (no cached list) so a respawn between passes is still covered.
for pass in TERM KILL; do
  if [ "$pass" = "KILL" ]; then
    sleep 3
  fi
  pids="$(pgrep -f '[g]odot-bin --path game' || true)"
  if [ -z "$pids" ]; then
    continue
  fi
  while IFS= read -r p; do
    case "$p" in
    '' | *[!0-9]*)
      echo "WARN: ignoring non-numeric pid: $p" >&2
      continue
      ;;
    esac
    echo "killing godot pid=$p ($pass)"
    kill "-$pass" "$p" 2>/dev/null || true
  done <<<"$pids"
done
sleep 1

xvfb_pids="$(pgrep -f '[X]vfb :99' || true)"
if [ -n "$xvfb_pids" ]; then
  while IFS= read -r p; do
    case "$p" in
    '' | *[!0-9]*)
      echo "WARN: ignoring non-numeric pid: $p" >&2
      continue
      ;;
    esac
    echo "killing xvfb pid=$p"
    kill -TERM "$p" 2>/dev/null || true
  done <<<"$xvfb_pids"
fi
sleep 1

cp "$QA/project.godot.bak" game/project.godot
echo "restored game/project.godot from $QA/project.godot.bak"
echo "git diff --stat game/project.godot:"
git diff --stat -- game/project.godot
echo "git status --short game/project.godot:"
git status --short -- game/project.godot
echo "remaining processes:"
pgrep -af "godot-bin --path game|Xvfb :99" | grep -v pgrep || true
