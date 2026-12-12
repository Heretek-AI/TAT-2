#!/usr/bin/env bash
# setup_byof.sh — BYOF (bring-your-own-game) setup for TAT-2.
#
# Finds your own local Thick As Thieves install, verifies the toolchain pins
# (.NET SDK 10.0.404 via tools/tat-extract/global.json, usmap, python3,
# Blender, Godot wrapper), builds the extractor, dumps game content into the
# gitignored extracted/ tree, and runs `make normalize`.
#
# This script redistributes nothing: all game data stays on your machine
# under extracted/ (gitignored, see .gitignore). See docs/SETUP.md.
set -euo pipefail

usage() {
  cat <<'EOF'
setup_byof.sh — BYOF setup: find your own Thick As Thieves install, extract, normalize.

Usage:
  ./tools/setup_byof.sh [--check] [--extract] [--normalize]
                        [--stage list|raw|tables|json|anims|census]
                        [--game DIR] [--usmap FILE]

Modes (composable; run in this order when combined: check, extract, normalize):
  --check       Verify game layout, usmap, .NET SDK pin, python3, Blender, Godot.
                Default when no mode is given. Giving --stage without a mode
                implies --extract.
  --extract     Build the extractor and dump game content into extracted/.
                With --stage subset(s): run only those extractor stages, in
                canonical order list, raw, tables, json, anims, census.
                Without --stage: full `make extract`.
  --normalize   Run `make normalize` (all generated-data producers).

Options:
  --stage V     Extractor stage(s): list, raw, census, tables, anims, json.
                Repeatable and/or comma-separated. Only with --extract
                (warns and is ignored otherwise; with no mode it implies
                --extract, see above).
  --game DIR    Game install root. Overrides $TAT_GAME and auto-discovery.
                An explicit --game/$TAT_GAME that does not qualify FAILS
                CLOSED (exit 1); it never silently falls through to a
                candidate directory. A relative DIR resolves against the
                repo root (this script cds there before parsing args).
  --usmap FILE  UE4SS usmap file. Same slot as env USMAP (which beats
                TAT_USMAP); mirrors Makefile USMAP=.
  -h, --help    Print this help and exit 0.

Game discovery order: --game > $TAT_GAME > candidates:
  $HOME/.local/share/Steam/steamapps/common/Thick As Thieves
  $HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/common/Thick As Thieves
  C:/Program Files (x86)/Steam/steamapps/common/Thick As Thieves
  C:/Program Files/Steam/steamapps/common/Thick As Thieves
  /c/Program Files (x86)/Steam/steamapps/common/Thick As Thieves
  /c/Program Files/Steam/steamapps/common/Thick As Thieves
A candidate qualifies only if it contains
TAT/Binaries/Win64/TAT-Win64-Shipping.exe and at least one
TAT/Content/Paks/*.pak.

Usmap resolution: --usmap > $USMAP > $TAT_USMAP >
tools/ue4ss/output/*.usmap (first match), then as an extra, clearly-labelled
fallback the main checkout's tools/ue4ss/output/*.usmap (the Makefile derives
MAIN_CHECKOUT from the shared git dir but its USMAP wildcard is local-only).
The usmap is required only by decoding stages (tables/json/anims and full
extract); list/raw/census run without it.

Exit codes:
  0  success (for --check: no FAIL lines; WARN lines do not fail the check)
  1  failure: game missing/disqualified, python3 missing, a decoding stage
     requested without a resolvable usmap, unexpected lines in errors.log,
     or --normalize without an extracted/ tree
  2  usage error: unknown argument, missing option value, unknown --stage

Environment:
  TAT_GAME      game install root (same slot as --game)
  USMAP         explicit .usmap file (same slot as --usmap)
  TAT_USMAP     fallback .usmap file
  DOTNET_ROOT   .NET install root (default $HOME/.dotnet10, as in the Makefile)

Notes:
  * Safe to re-run: builds and extraction are overwrite-aware (see Makefile).
  * Extracted game content is private BYOF data (extracted/ is gitignored);
    this script redistributes nothing. See docs/SETUP.md.
EOF
}

# --- repo root (works from any cwd) -----------------------------------------
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 1
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)" || exit 1
cd "${REPO_ROOT}" || exit 1

# --- globals -----------------------------------------------------------------
MODE_CHECK=0
MODE_EXTRACT=0
MODE_NORMALIZE=0
MODE_GIVEN=0
GAME_OPT=""
USMAP_OPT=""
STAGES_REQUESTED=""
FAIL_COUNT=0

GAME_CANDIDATES=(
  "${HOME:-}/.local/share/Steam/steamapps/common/Thick As Thieves"
  "${HOME:-}/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/common/Thick As Thieves"
  "C:/Program Files (x86)/Steam/steamapps/common/Thick As Thieves"
  "C:/Program Files/Steam/steamapps/common/Thick As Thieves"
  "/c/Program Files (x86)/Steam/steamapps/common/Thick As Thieves"
  "/c/Program Files/Steam/steamapps/common/Thick As Thieves"
)

GAME_DIR=""
GAME_SOURCE=""
GAME_EXPLICIT=""
GAME_EXPLICIT_SRC=""
USMAP_RESOLVED=""
USMAP_SOURCE=""
USMAP_WANTED=""
DOTNET_ROOT_RESOLVED=""
DOTNET_BIN=""

# --- small helpers ------------------------------------------------------------
say_ok() { printf 'OK    %s\n' "$*"; }
say_warn() { printf 'WARN  %s\n' "$*"; }
say_fail() {
  printf 'FAIL  %s\n' "$*"
  FAIL_COUNT=$((FAIL_COUNT + 1))
}

# Count files matching <dir>/TAT/Content/Paks/*.<ext>.
count_ext() {
  local dir="$1" ext="$2"
  local -a matches=()
  shopt -s nullglob
  matches=("${dir}"/TAT/Content/Paks/*."${ext}")
  shopt -u nullglob
  printf '%s' "${#matches[@]}"
}

# First *.usmap in a directory (lexicographic order, like make's firstword).
first_usmap_in() {
  local dir="$1"
  local -a matches=()
  shopt -s nullglob
  matches=("${dir}"/*.usmap)
  shopt -u nullglob
  if [ "${#matches[@]}" -ge 1 ]; then
    printf '%s' "${matches[0]}"
  fi
}

# Human-readable list of what is missing for a candidate game dir ("" = OK).
game_problems() {
  local dir="$1" problems=""
  if [ ! -f "${dir}/TAT/Binaries/Win64/TAT-Win64-Shipping.exe" ]; then
    problems="missing TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
  fi
  if [ ! -d "${dir}/TAT/Content/Paks" ]; then
    problems="${problems:+${problems}; }missing TAT/Content/Paks directory"
  elif [ "$(count_ext "${dir}" pak)" -lt 1 ]; then
    problems="${problems:+${problems}; }no *.pak under TAT/Content/Paks"
  fi
  printf '%s' "${problems}"
}

game_qualifies() {
  [ -z "$(game_problems "$1")" ]
}

print_candidates_tried() {
  local c problems
  for c in "${GAME_CANDIDATES[@]}"; do
    problems="$(game_problems "${c}")"
    if [ -z "${problems}" ]; then
      printf '      %s — qualifies\n' "${c}"
    else
      printf '      %s — %s\n' "${c}" "${problems}"
    fi
  done
}

# Sets GAME_DIR/GAME_SOURCE on success. Returns non-zero when nothing
# qualifies; an explicit --game/$TAT_GAME never falls through to candidates.
discover_game() {
  GAME_DIR=""
  GAME_SOURCE=""
  GAME_EXPLICIT=""
  GAME_EXPLICIT_SRC=""
  if [ -n "${GAME_OPT}" ]; then
    GAME_EXPLICIT="${GAME_OPT}"
    GAME_EXPLICIT_SRC="--game"
  elif [ -n "${TAT_GAME:-}" ]; then
    GAME_EXPLICIT="${TAT_GAME}"
    GAME_EXPLICIT_SRC="TAT_GAME env var"
  fi
  if [ -n "${GAME_EXPLICIT}" ]; then
    if game_qualifies "${GAME_EXPLICIT}"; then
      GAME_DIR="${GAME_EXPLICIT}"
      GAME_SOURCE="${GAME_EXPLICIT_SRC}"
      return 0
    fi
    return 1
  fi
  local c
  for c in "${GAME_CANDIDATES[@]}"; do
    if game_qualifies "${c}"; then
      GAME_DIR="${c}"
      GAME_SOURCE="auto-discovered candidate"
      return 0
    fi
  done
  return 1
}

# Usmap resolution replicating the Makefile (USMAP ?= TAT_USMAP, then the
# local tools/ue4ss/output/*.usmap wildcard), plus a clearly-labelled extra
# fallback: the main checkout's tools/ue4ss/output/*.usmap via the shared git
# dir (the Makefile computes MAIN_CHECKOUT the same way, lines 27-28, but its
# USMAP wildcard does not use it). An explicitly set --usmap/$USMAP/$TAT_USMAP
# wins even when the file is missing (USMAP_WANTED records it), matching make.
resolve_usmap() {
  USMAP_RESOLVED=""
  USMAP_SOURCE=""
  USMAP_WANTED=""
  local wanted="" src=""
  if [ -n "${USMAP_OPT}" ]; then
    wanted="${USMAP_OPT}"
    src="--usmap"
  elif [ -n "${USMAP:-}" ]; then
    wanted="${USMAP}"
    src="USMAP env var"
  elif [ -n "${TAT_USMAP:-}" ]; then
    wanted="${TAT_USMAP}"
    src="TAT_USMAP env var"
  fi
  if [ -n "${wanted}" ]; then
    USMAP_WANTED="${wanted}"
    if [ -f "${wanted}" ]; then
      USMAP_RESOLVED="${wanted}"
      USMAP_SOURCE="${src}"
    fi
    return 0
  fi
  local found
  found="$(first_usmap_in "tools/ue4ss/output")"
  if [ -n "${found}" ]; then
    USMAP_RESOLVED="${found}"
    USMAP_SOURCE="tools/ue4ss/output/*.usmap (first match)"
    return 0
  fi
  local git_common main_checkout
  git_common="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
  if [ -n "${git_common}" ]; then
    main_checkout="$(dirname -- "${git_common}")"
    found="$(first_usmap_in "${main_checkout}/tools/ue4ss/output")"
    if [ -n "${found}" ]; then
      USMAP_RESOLVED="${found}"
      USMAP_SOURCE="main checkout tools/ue4ss/output/*.usmap (extra fallback; the Makefile wildcard is local-only)"
      return 0
    fi
  fi
  return 0
}

resolve_dotnet() {
  DOTNET_ROOT_RESOLVED="${DOTNET_ROOT:-${HOME:-}/.dotnet10}"
  if [ -x "${DOTNET_ROOT_RESOLVED}/dotnet" ]; then
    DOTNET_BIN="${DOTNET_ROOT_RESOLVED}/dotnet"
  elif command -v dotnet >/dev/null 2>&1; then
    DOTNET_BIN="$(command -v dotnet)"
  else
    DOTNET_BIN=""
  fi
}

print_usmap_fix() {
  cat >&2 <<'EOF'
  Fix: produce the UE4SS usmap (CXX header dump emits a TAT-*.usmap file) and
  either place it in tools/ue4ss/output/ in this checkout, or point USMAP at it:
    USMAP="/path/to/TAT-....usmap" ./tools/setup_byof.sh --extract
  Worktree caveat: tools/ue4ss/output/ is gitignored and usually missing in a
  linked worktree; symlink it read-only from the main checkout
  (ln -s <main-checkout>/tools/ue4ss/output tools/ue4ss/output) or rely on the
  main-checkout fallback this script applies. list/raw/census stages do not
  need a usmap; decoding stages (tables/json/anims, full extract) do.
EOF
}

# --- --check ------------------------------------------------------------------
check_game() {
  if [ -n "${GAME_DIR}" ]; then
    local pak_count utoc_count ucas_count detail
    pak_count="$(count_ext "${GAME_DIR}" pak)"
    utoc_count="$(count_ext "${GAME_DIR}" utoc)"
    ucas_count="$(count_ext "${GAME_DIR}" ucas)"
    detail="${pak_count} *.pak under TAT/Content/Paks"
    if [ "${utoc_count}" -gt 0 ] || [ "${ucas_count}" -gt 0 ]; then
      detail="${detail} (+ ${utoc_count} .utoc / ${ucas_count} .ucas IoStore companions)"
    fi
    say_ok "game: ${GAME_DIR} (${GAME_SOURCE}); exe present, ${detail}"
  elif [ -n "${GAME_EXPLICIT}" ]; then
    say_fail "game: explicit ${GAME_EXPLICIT_SRC} '${GAME_EXPLICIT}' does not qualify: $(game_problems "${GAME_EXPLICIT}"); failing closed (explicit overrides never fall through to candidates)"
  else
    say_fail "game: no qualifying Thick As Thieves install found. Candidates tried:"
    print_candidates_tried
    printf '      fix: install the game via Steam, or pass --game "<path>" / set TAT_GAME=<path> (see docs/SETUP.md)\n'
  fi
}

check_usmap() {
  if [ -n "${USMAP_RESOLVED}" ]; then
    say_ok "usmap: ${USMAP_RESOLVED} (source: ${USMAP_SOURCE})"
  elif [ -n "${USMAP_WANTED}" ]; then
    say_warn "usmap: '${USMAP_WANTED}' is set but the file does not exist; decoding stages (tables/json/anims, full extract) cannot run. Fix:"
    print_usmap_fix
  else
    say_warn "usmap: none found (checked --usmap/USMAP/TAT_USMAP, then tools/ue4ss/output/*.usmap, then the main-checkout fallback); list/raw/census can run without it, decoding stages cannot. Fix:"
    print_usmap_fix
  fi
}

check_dotnet() {
  resolve_dotnet
  if [ -z "${DOTNET_BIN}" ]; then
    say_warn "dotnet: no dotnet found (looked for ${DOTNET_ROOT_RESOLVED}/dotnet, then PATH). The extractor pins .NET SDK 10.0.404 exactly (tools/tat-extract/global.json, rollForward=disable). Fix: install SDK 10.0.404 into ${DOTNET_ROOT_RESOLVED} or set DOTNET_ROOT=<dir>; a newer SDK alone fails the pin."
    return 0
  fi
  local ver=""
  # Run inside tools/tat-extract so global.json is honoured (as the Makefile's
  # build-extractor target does); a mismatched SDK exits non-zero here.
  ver="$(cd tools/tat-extract && "${DOTNET_BIN}" --version 2>/dev/null)" || true
  ver="${ver%%$'\n'*}"
  ver="${ver//[[:space:]]/}"
  if [ "${ver}" = "10.0.404" ]; then
    say_ok "dotnet: ${DOTNET_BIN} reports SDK 10.0.404 inside tools/tat-extract (global.json pin satisfied)"
  else
    say_warn "dotnet: ${DOTNET_BIN} reports '${ver:-<none or error>}' inside tools/tat-extract; expected exactly 10.0.404 (global.json rollForward=disable). Fix: install exact SDK 10.0.404 to ${DOTNET_ROOT_RESOLVED} or set DOTNET_ROOT; newer SDKs alone fail the pin."
  fi
  return 0
}

check_python3() {
  if command -v python3 >/dev/null 2>&1; then
    say_ok "python3: $(command -v python3) (required by --normalize and tools/check_census.py)"
  else
    say_fail "python3: not found on PATH; required by --normalize and tools/check_census.py. Fix: install python3 and re-run."
  fi
}

check_blender() {
  if [ -x /usr/bin/blender ]; then
    say_ok "blender: /usr/bin/blender (only needed for the anims USD->GLTF step)"
  elif command -v blender >/dev/null 2>&1; then
    say_ok "blender: $(command -v blender) (only needed for the anims USD->GLTF step)"
  else
    say_warn "blender: not found (checked /usr/bin/blender and PATH); only needed for the anims USD->GLTF step (make anims / --stage anims). Fix: install Blender or skip the anims stage."
  fi
}

check_godot() {
  if [ -x tools/godot ]; then
    say_ok "godot: tools/godot wrapper present (pins Godot 4.7.2.stable.official.ed1daf0bf; native binary preferred, Flatpak fallback) — used by make run"
  else
    say_warn "godot: tools/godot wrapper missing; make run needs it (Godot 4.7.2 pin). Fix: restore tools/godot from the repository."
  fi
}

run_check() {
  FAIL_COUNT=0
  discover_game || true
  resolve_usmap
  printf 'setup_byof.sh --check (repo: %s)\n' "${REPO_ROOT}"
  check_game
  check_usmap
  check_dotnet
  check_python3
  check_blender
  check_godot
  if [ "${FAIL_COUNT}" -gt 0 ]; then
    printf 'check: %s FAIL line(s) — see above\n' "${FAIL_COUNT}"
    return 1
  fi
  printf 'check: no FAIL lines (WARN lines above are advisory)\n'
  return 0
}

# --- --extract ----------------------------------------------------------------
stage_requested() {
  case ",${STAGES_REQUESTED}," in
  *",$1,"*) return 0 ;;
  *) return 1 ;;
  esac
}

# Mirrors the Makefile `anims` target's Blender step (line 130). Blender is
# only needed for USD->GLTF conversion, so absence warns and skips instead of
# failing the whole extract; the exact command to run later is printed.
run_blender_step() {
  local blender_bin=""
  if [ -x /usr/bin/blender ]; then
    blender_bin="/usr/bin/blender"
  elif command -v blender >/dev/null 2>&1; then
    blender_bin="$(command -v blender)"
  fi
  if [ -n "${blender_bin}" ]; then
    printf '==> %s --background --python tools/usd_to_gltf.py ... (mirrors Makefile anims)\n' "${blender_bin}"
    "${blender_bin}" --background --python tools/usd_to_gltf.py -- extracted/anims/usd game/assets/ue/Anims --manifest game/data/generated/anims_manifest.json
  else
    printf 'WARN  blender: not found (/usr/bin/blender and PATH checked); skipping USD->GLTF conversion. Run it later with:\n' >&2
    printf '  /usr/bin/blender --background --python tools/usd_to_gltf.py -- extracted/anims/usd game/assets/ue/Anims --manifest game/data/generated/anims_manifest.json\n' >&2
    printf '  (or run make anims once Blender is installed). The anims decode itself succeeded; only GLTF conversion is pending.\n' >&2
  fi
}

run_stages() {
  local exe="tools/tat-extract/bin/Release/net10.0/tat-extract"
  if [ ! -x "${exe}" ]; then
    printf 'FAIL  extract: %s missing after make build-extractor\n' "${exe}" >&2
    exit 1
  fi
  local stage
  # Canonical Makefile order, restricted to the requested set. Census runs
  # last so earlier stages have already written errors.log via Report()
  # (the census command itself skips Report()).
  for stage in list raw tables json anims census; do
    stage_requested "${stage}" || continue
    case "${stage}" in
    list)
      printf '==> %s list --game "%s"\n' "${exe}" "${GAME_DIR}"
      "${exe}" list --game "${GAME_DIR}"
      ;;
    raw)
      printf '==> %s raw --game "%s"\n' "${exe}" "${GAME_DIR}"
      "${exe}" raw --game "${GAME_DIR}"
      ;;
    tables)
      printf '==> %s tables --game "%s" --usmap "%s" --fail-on-error\n' "${exe}" "${GAME_DIR}" "${USMAP_RESOLVED}"
      "${exe}" tables --game "${GAME_DIR}" --usmap "${USMAP_RESOLVED}" --fail-on-error
      ;;
    json)
      # Mirrors the Makefile `json` target exactly (line 64).
      printf '==> %s json --game "%s" --overwrite --usmap "%s" --fail-on-error --filter Destructibles/\n' "${exe}" "${GAME_DIR}" "${USMAP_RESOLVED}"
      "${exe}" json --game "${GAME_DIR}" --overwrite --usmap "${USMAP_RESOLVED}" --fail-on-error --filter 'Destructibles/'
      ;;
    anims)
      # Mirrors the Makefile `anims` target (line 129): NO --fail-on-error
      # there. (The full `make extract` sequence passes --fail-on-error to
      # anims at line 104; the named anims target — the one this stage
      # mirrors — does not.) Blender conversion follows, as in `make anims`.
      printf '==> %s anims --game "%s" --usmap "%s" (no --fail-on-error, mirroring Makefile anims target)\n' "${exe}" "${GAME_DIR}" "${USMAP_RESOLVED}"
      "${exe}" anims --game "${GAME_DIR}" --usmap "${USMAP_RESOLVED}"
      run_blender_step
      ;;
    census)
      printf '==> %s census --game "%s" --fail-on-error\n' "${exe}" "${GAME_DIR}"
      "${exe}" census --game "${GAME_DIR}" --fail-on-error
      ;;
    esac
  done
}

print_extract_summary() {
  local census_file="extracted/census.json"
  local errors_file="extracted/errors.log"
  printf '\n--- post-extract summary ---\n'
  if [ -f "${census_file}" ]; then
    local total="" dumped=""
    local -a vals=()
    if command -v python3 >/dev/null 2>&1; then
      mapfile -t vals < <(python3 -c 'import json,sys; d=json.load(open(sys.argv[1], encoding="utf-8")); print(d.get("total_packages", "")); print(d.get("dumped_packages", ""))' "${census_file}" 2>/dev/null)
      total="${vals[0]:-}"
      dumped="${vals[1]:-}"
    fi
    if [ -z "${total}" ]; then
      total="$(sed -n 's/.*"total_packages"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' "${census_file}" | head -n 1)" || true
    fi
    if [ -z "${dumped}" ]; then
      dumped="$(sed -n 's/.*"dumped_packages"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' "${census_file}" | head -n 1)" || true
    fi
    printf 'census: total_packages=%s dumped_packages=%s (target total 12560; tools/check_census.py floors: total >= 12560, dumped >= 12451)\n' "${total:-?}" "${dumped:-?}"
    if [ "${total}" = "12560" ]; then
      printf 'OK    census total matches 12560\n'
    elif [ -n "${total}" ]; then
      printf 'WARN  census total_packages=%s != 12560 — possible game version drift (updated install?); re-extract after game updates and expect the total to move. Not fatal here; tools/check_census.py remains the floor gate.\n' "${total}"
    else
      printf 'WARN  census.json: could not parse total_packages\n'
    fi
  else
    printf 'WARN  census: extracted/census.json not found (expected unless the census stage ran)\n'
  fi
  if [ -f "${errors_file}" ]; then
    local total_err known_err unexpected_err
    total_err="$(awk '!/^# run/ && NF {c++} END {print c+0}' "${errors_file}")"
    known_err="$(awk '!/^# run/ && /is not supported for conversion/ && (/UBlendSpace/ || /UAimOffsetBlendSpace/) {c++} END {print c+0}' "${errors_file}")"
    unexpected_err=$((total_err - known_err))
    printf 'errors.log: %s error line(s) total, %s known BlendSpace, %s unexpected\n' "${total_err}" "${known_err}" "${unexpected_err}"
    if [ "${known_err}" -gt 0 ]; then
      printf 'note: on the current game build a clean run shows 14 known BlendSpace lines (CUE4Parse has no UBlendSpace/UAimOffsetBlendSpace conversion; see KNOWN_UNSUPPORTED_ANIM in tools/manifest_audit.py). Expect a bare "errors 0" only after BlendSpace support lands.\n'
    fi
    if [ "${unexpected_err}" -gt 0 ]; then
      printf 'FAIL  errors.log: %s unexpected line(s); last 20 lines:\n' "${unexpected_err}" >&2
      tail -n 20 "${errors_file}" >&2
      return 1
    fi
    printf 'OK    errors.log: 0 unexpected lines\n'
  else
    printf 'WARN  errors.log: extracted/errors.log not found (a census-only run skips Report() and does not write it); treating as non-fatal\n'
  fi
  return 0
}

do_extract() {
  if ! discover_game; then
    if [ -n "${GAME_EXPLICIT}" ]; then
      printf 'FAIL  game: explicit %s "%s" does not qualify: %s\n' "${GAME_EXPLICIT_SRC}" "${GAME_EXPLICIT}" "$(game_problems "${GAME_EXPLICIT}")" >&2
      printf 'Explicit overrides fail closed; fix the path or unset it (no fall-through to candidates).\n' >&2
    else
      printf 'FAIL  game: no qualifying Thick As Thieves install found. Candidates tried:\n' >&2
      print_candidates_tried >&2
      printf 'Fix: install the game via Steam, or pass --game "<path>" / set TAT_GAME=<path> (see docs/SETUP.md).\n' >&2
    fi
    exit 1
  fi
  resolve_usmap
  local full_extract=0 needs_usmap=0
  if [ -z "${STAGES_REQUESTED}" ]; then
    full_extract=1
    needs_usmap=1
  elif stage_requested tables || stage_requested json || stage_requested anims; then
    needs_usmap=1
  fi
  if [ "${needs_usmap}" -eq 1 ] && [ -z "${USMAP_RESOLVED}" ]; then
    if [ -n "${USMAP_WANTED}" ]; then
      printf 'FAIL  usmap: "%s" is set but the file does not exist; decoding stages cannot run without a mapping.\n' "${USMAP_WANTED}" >&2
    else
      printf 'FAIL  usmap: no .usmap resolvable; decoding stages cannot run without a mapping.\n' >&2
    fi
    print_usmap_fix
    exit 1
  fi
  export TAT_GAME="${GAME_DIR}"
  printf 'setup_byof.sh --extract: game=%s (source: %s)\n' "${GAME_DIR}" "${GAME_SOURCE}"
  if [ -n "${USMAP_RESOLVED}" ]; then
    printf 'usmap: %s (source: %s)\n' "${USMAP_RESOLVED}" "${USMAP_SOURCE}"
  else
    printf 'usmap: none (list/raw/census only)\n'
  fi
  printf '==> make build-extractor\n'
  make build-extractor || {
    printf 'FAIL  extract: make build-extractor failed\n' >&2
    exit 1
  }
  if [ "${full_extract}" -eq 1 ]; then
    printf '==> make extract (full)\n'
    if [ -n "${USMAP_RESOLVED}" ]; then
      # Pass USMAP= explicitly: if this script resolved the mapping via the
      # main-checkout fallback, the Makefile's own (local-only) wildcard
      # would not find it.
      TAT_GAME="${GAME_DIR}" make extract "USMAP=${USMAP_RESOLVED}" || {
        printf 'FAIL  extract: make extract failed\n' >&2
        exit 1
      }
    else
      TAT_GAME="${GAME_DIR}" make extract || {
        printf 'FAIL  extract: make extract failed\n' >&2
        exit 1
      }
    fi
  else
    run_stages
  fi
  print_extract_summary || exit 1
}

# --- --normalize --------------------------------------------------------------
do_normalize() {
  if [ ! -d extracted ]; then
    printf 'FAIL  normalize: extracted/ not found; run --extract first (./tools/setup_byof.sh --extract).\n' >&2
    exit 1
  fi
  if [ -L game/data/generated ]; then
    local target=""
    target="$(readlink game/data/generated || true)"
    printf 'FAIL  normalize: refusing to run where game/data/generated is a symlink (-> %s).\n' "${target}" >&2
    printf "  Producers would mutate the main checkout's generated data (Makefile guard). Regenerate only at merged HEAD, or recreate this worktree with tools/setup_worktree.sh --private-data (copies game/data/generated).\n" >&2
    exit 1
  fi
  printf '==> make normalize\n'
  make normalize || {
    printf 'FAIL  normalize: make normalize failed\n' >&2
    exit 1
  }
}

# --- argument parsing -----------------------------------------------------------
add_stages() {
  local rest="$1" item=""
  while [ -n "${rest}" ]; do
    case "${rest}" in
    *,*)
      item="${rest%%,*}"
      rest="${rest#*,}"
      ;;
    *)
      item="${rest}"
      rest=""
      ;;
    esac
    [ -n "${item}" ] || continue
    case "${item}" in
    list | raw | census | tables | anims | json) ;;
    *)
      printf 'error: unknown stage "%s" (valid: list, raw, census, tables, anims, json)\n' "${item}" >&2
      usage >&2
      exit 2
      ;;
    esac
    case ",${STAGES_REQUESTED}," in
    *",${item},"*) ;;
    *) STAGES_REQUESTED="${STAGES_REQUESTED:+${STAGES_REQUESTED},}${item}" ;;
    esac
  done
}

missing_value() {
  printf 'error: %s needs a value\n' "$1" >&2
  usage >&2
  exit 2
}

while [ "$#" -gt 0 ]; do
  case "$1" in
  --check)
    MODE_CHECK=1
    MODE_GIVEN=1
    ;;
  --extract)
    MODE_EXTRACT=1
    MODE_GIVEN=1
    ;;
  --normalize)
    MODE_NORMALIZE=1
    MODE_GIVEN=1
    ;;
  --stage)
    [ "$#" -ge 2 ] || missing_value "--stage"
    case "$2" in
    --*)
      printf 'error: --stage needs a value (got flag "%s")\n' "$2" >&2
      usage >&2
      exit 2
      ;;
    esac
    add_stages "$2"
    shift
    ;;
  --game)
    [ "$#" -ge 2 ] || missing_value "--game"
    case "$2" in
    --* | -h)
      printf 'error: --game needs a value (got flag "%s")\n' "$2" >&2
      usage >&2
      exit 2
      ;;
    esac
    GAME_OPT="$2"
    shift
    ;;
  --usmap)
    [ "$#" -ge 2 ] || missing_value "--usmap"
    case "$2" in
    --* | -h)
      printf 'error: --usmap needs a value (got flag "%s")\n' "$2" >&2
      usage >&2
      exit 2
      ;;
    esac
    USMAP_OPT="$2"
    shift
    ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    printf 'error: unknown argument: %s\n' "$1" >&2
    usage >&2
    exit 2
    ;;
  esac
  shift
done

if [ "${MODE_GIVEN}" -eq 0 ]; then
  if [ -n "${STAGES_REQUESTED}" ]; then
    MODE_EXTRACT=1
    printf 'note: --stage given without a mode; implying --extract (use --check for a dry verification).\n'
  else
    MODE_CHECK=1
  fi
fi

if [ -n "${STAGES_REQUESTED}" ] && [ "${MODE_EXTRACT}" -eq 0 ]; then
  printf 'note: --stage "%s" ignored -- stages only run with --extract.\n' "${STAGES_REQUESTED}" >&2
fi

if [ "${MODE_CHECK}" -eq 1 ]; then
  check_rc=0
  run_check || check_rc=$?
  if [ "${check_rc}" -ne 0 ]; then
    if [ "${MODE_EXTRACT}" -eq 1 ] || [ "${MODE_NORMALIZE}" -eq 1 ]; then
      printf 'check reported FAIL; not continuing.\n' >&2
      exit 1
    fi
    exit "${check_rc}"
  fi
fi

if [ "${MODE_EXTRACT}" -eq 1 ]; then
  do_extract
fi

if [ "${MODE_NORMALIZE}" -eq 1 ]; then
  do_normalize
fi

exit 0
