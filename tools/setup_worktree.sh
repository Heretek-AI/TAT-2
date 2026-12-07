#!/usr/bin/env bash
# Provision or hydrate a TAT-2 git worktree for parallel agent lanes.
#
# Usage:
#   tools/setup_worktree.sh <name> [--branch <branch>] [--base <ref>] [--private-data]
#   tools/setup_worktree.sh --hydrate <existing-worktree-dir> [--private-data]
#
# What it does (per AGENTS.md "Parallel worktrees"):
#   - Symlinks extracted/, game/assets/, tools/bin/, and game/data/generated/
#     from the main checkout into the target worktree.
#   - With --private-data (for M11 / make normalize lanes), copies
#     game/data/generated/ instead of symlinking so the main checkout stays read-only.
#   - Copies game/.godot/ so each worktree has an independent Godot import cache.
#   - Refuses to create worktrees under /tmp or /var/tmp.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  tools/setup_worktree.sh <name> [--branch <branch>] [--base <ref>] [--private-data]
  tools/setup_worktree.sh --hydrate <worktree-dir> [--private-data]

Options:
  --hydrate <dir>   Hydrate an already-created worktree (e.g. from Orca IDE,
                    Claude Code --worktree, or OpenCode) instead of calling git worktree add.
  --branch <name>   Branch name for new worktree (default: feat/<name>).
  --base <ref>      Base ref for new worktree (default: origin/main).
  --private-data    Copy game/data/generated instead of symlinking (required if the
                    lane will run make normalize or tools/parse_*.py).
  -h, --help        Show this help.
EOF
}

HYDRATE_DIR=""
WT_NAME=""
BRANCH=""
BASE_REF="origin/main"
PRIVATE_DATA=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --hydrate)
      [ "$#" -ge 2 ] || { echo "ERROR: --hydrate requires a directory" >&2; exit 2; }
      HYDRATE_DIR="$2"
      shift 2
      ;;
    --branch)
      [ "$#" -ge 2 ] || { echo "ERROR: --branch requires a name" >&2; exit 2; }
      BRANCH="$2"
      shift 2
      ;;
    --base)
      [ "$#" -ge 2 ] || { echo "ERROR: --base requires a git ref" >&2; exit 2; }
      BASE_REF="$2"
      shift 2
      ;;
    --private-data)
      PRIVATE_DATA=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      echo "ERROR: unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
    *)
      if [ -z "$WT_NAME" ]; then
        WT_NAME="$1"
      else
        echo "ERROR: unexpected argument: $1" >&2
        usage >&2
        exit 2
      fi
      shift
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Resolve the main repository checkout from git-common-dir so this script works
# whether invoked from the main checkout or from inside an existing worktree.
GIT_COMMON="$(git -C "$SCRIPT_DIR/.." rev-parse --path-format=absolute --git-common-dir)"
MAIN_REPO="$(cd "$GIT_COMMON/.." && pwd -P)"

if [ -n "$HYDRATE_DIR" ]; then
  if [ ! -d "$HYDRATE_DIR" ]; then
    echo "ERROR: hydrate target does not exist: $HYDRATE_DIR" >&2
    exit 2
  fi
  TARGET_DIR="$(cd "$HYDRATE_DIR" && pwd -P)"
else
  if [ -z "$WT_NAME" ]; then
    echo "ERROR: provide <name> or --hydrate <dir>" >&2
    usage >&2
    exit 2
  fi
  if [[ "$WT_NAME" == */* ]] || [[ "$WT_NAME" == *".."* ]]; then
    echo "ERROR: worktree name must be a simple directory basename: $WT_NAME" >&2
    exit 2
  fi
  WT_ROOT="$(cd "$MAIN_REPO/.." && pwd -P)/TAT-2-wt"
  TARGET_DIR="$WT_ROOT/$WT_NAME"
  case "$TARGET_DIR" in
    /tmp/*|/var/tmp/*)
      echo "ERROR: refusing to create worktree under /tmp or /var/tmp: $TARGET_DIR" >&2
      exit 2
      ;;
  esac
  if [ -z "$BRANCH" ]; then
    BRANCH="feat/$WT_NAME"
  fi
  mkdir -p "$WT_ROOT"
  if [ ! -e "$TARGET_DIR" ]; then
    if git -C "$MAIN_REPO" show-ref --verify --quiet "refs/heads/$BRANCH"; then
      git -C "$MAIN_REPO" worktree add "$TARGET_DIR" "$BRANCH"
    else
      git -C "$MAIN_REPO" worktree add -b "$BRANCH" "$TARGET_DIR" "$BASE_REF"
    fi
  else
    echo "INFO: worktree directory already exists, hydrating: $TARGET_DIR"
  fi
  TARGET_DIR="$(cd "$TARGET_DIR" && pwd -P)"
fi

if [ "$TARGET_DIR" = "$MAIN_REPO" ]; then
  echo "ERROR: target directory is the main checkout; refusing to mutate it" >&2
  exit 2
fi

link_path() {
  local rel="$1"
  local src="$MAIN_REPO/$rel"
  local dst="$TARGET_DIR/$rel"
  if [ ! -e "$src" ]; then
    echo "WARN: source missing in main repo, skipping: $rel"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ]; then
    rm -f "$dst"
  elif [ -d "$dst" ]; then
    if [ -z "$(ls -A "$dst" 2>/dev/null)" ]; then
      rmdir "$dst"
    else
      echo "INFO: keeping existing non-empty directory: $rel"
      return 0
    fi
  elif [ -e "$dst" ]; then
    echo "ERROR: refusing to overwrite existing file: $dst" >&2
    exit 1
  fi
  ln -s "$src" "$dst"
  echo "LINK: $rel -> $src"
}

copy_dir() {
  local rel="$1"
  local src="$MAIN_REPO/$rel"
  local dst="$TARGET_DIR/$rel"
  if [ ! -d "$src" ]; then
    echo "WARN: source directory missing in main repo, skipping: $rel"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ]; then
    rm -f "$dst"
  fi
  if [ -d "$dst" ] && [ -n "$(ls -A "$dst" 2>/dev/null)" ]; then
    echo "INFO: keeping existing non-empty directory copy: $rel"
    return 0
  fi
  rm -rf "$dst"
  cp -a "$src" "$dst"
  echo "COPY: $rel"
}

link_path "extracted"
link_path "game/assets"
link_path "tools/bin"

if [ "$PRIVATE_DATA" -eq 1 ]; then
  copy_dir "game/data/generated"
else
  link_path "game/data/generated"
fi

copy_dir "game/.godot"

echo "WORKTREE_READY: $TARGET_DIR (private_data=$PRIVATE_DATA)"
