#!/usr/bin/env bash
# Download the pinned prebuilt vgmstream CLI (Linux x86_64) used to decode
# the extracted Wwise Vorbis-in-RIFF chunks (codec tag 0xFFFF), which
# neither Godot nor FFmpeg can decode.
#
# Pinned release: r2168
# URL: https://github.com/vgmstream/vgmstream/releases/download/r2168/vgmstream-linux.zip
# Usage: ./tools/fetch_vgmstream.sh   (or: make audio-tools)
#
# Supply-chain pins (#35): both the release zip and the extracted CLI are
# checked by SHA-256, before unzip and again after chmod. A mismatch fails
# closed instead of installing an unpinned binary. The pins were measured on
# 2026-11-29 from a real r2168 download; the zip's `vgmstream-cli` member and
# the local `tools/bin/vgmstream/vgmstream-cli` hash to the same value.
#
# `VGMSTREAM_DEST_DIR` exists only so a test can point the checker at a temp
# directory (including a deliberately wrong binary) without touching the real
# tools/bin tree or the network.
set -euo pipefail

VERSION="r2168"
URL="https://github.com/vgmstream/vgmstream/releases/download/${VERSION}/vgmstream-linux.zip"
ZIP_SHA256="2dfdfddda68e0e36e62f20dc050a4e45f4bc3318c7efeadf8a063df646d57c84"
BIN_SHA256="e736da315053bf91796d01eca18b54cbcc2d5b328eecdaf15786e7838251f581"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST_DIR="${VGMSTREAM_DEST_DIR:-${ROOT}/tools/bin/vgmstream}"
# SEC (Lane D audit F2): the destination is a write root. Reject a `..`
# component and require the resolved path under the repo or TMPDIR.
case "$DEST_DIR" in
  *..*) echo "ABORT: VGMSTREAM_DEST_DIR must not contain '..'" >&2; exit 2 ;;
esac
DEST_DIR="$(realpath -m -- "$DEST_DIR")"
case "$DEST_DIR" in
  "$ROOT"/*|"${TMPDIR:-/tmp}"/*) ;;
  *) echo "ABORT: VGMSTREAM_DEST_DIR must stay under the repo or TMPDIR ($DEST_DIR)" >&2; exit 2 ;;
esac
BIN="${DEST_DIR}/vgmstream-cli"

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  else
    echo "ERROR: no sha256sum/shasum on PATH; cannot verify vgmstream" >&2
    return 1
  fi
}

verify_or_die() {
  local file="$1" want="$2" what="$3"
  local got
  if ! got="$(sha256_of "${file}")"; then
    exit 1
  fi
  if [ "${got}" != "${want}" ]; then
    echo "ERROR: ${what} sha256 mismatch" >&2
    echo "  expected: ${want}" >&2
    echo "  actual:   ${got}" >&2
    echo "  file:     ${file}" >&2
    return 1
  fi
  echo "sha256 OK (${what}): ${got}"
}

mkdir -p "${DEST_DIR}"

if [ -x "${BIN}" ]; then
  # Already installed: never download over it, but never trust it either.
  if verify_or_die "${BIN}" "${BIN_SHA256}" "vgmstream-cli"; then
    echo "vgmstream already present: ${BIN} ($("${BIN}" -h 2>&1 | head -1))"
    exit 0
  fi
  echo "ERROR: existing ${BIN} is not the pinned r2168 build; delete it and re-run" >&2
  exit 1
fi

TMP_ZIP="$(mktemp)"
trap 'rm -f "${TMP_ZIP}"' EXIT

echo "Downloading vgmstream ${VERSION} ..."
curl -fSL --proto '=https' --retry 3 -o "${TMP_ZIP}" "${URL}"
# Fail closed BEFORE unpacking anything.
verify_or_die "${TMP_ZIP}" "${ZIP_SHA256}" "vgmstream-linux.zip"

unzip -o -j "${TMP_ZIP}" "vgmstream-cli" -d "${DEST_DIR}"
chmod +x "${BIN}"

# Fail closed AFTER chmod: the installed executable must be the pinned member.
if ! verify_or_die "${BIN}" "${BIN_SHA256}" "installed vgmstream-cli"; then
  rm -f "${BIN}"
  echo "ERROR: removed the mismatched install; nothing was left behind" >&2
  exit 1
fi
echo "Installed: ${BIN}"
"${BIN}" -h 2>&1 | sed -n '1,2p' || true
