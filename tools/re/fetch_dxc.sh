#!/usr/bin/env bash
# Install the pinned Microsoft DirectX Shader Compiler (DXC) v1.10.2611 Linux
# tarball used as the dxv/dxc disassembly oracle for UE shader archives
# (tools/re/shader_archive/*). Binaries are gitignored (tools/bin/); only this
# script + pins are tracked.
#
# Usage: ./tools/re/fetch_dxc.sh
#   DXC_TARBALL=/path/to/linux_dxc.tar.gz  use a local tarball instead of downloading
#   DXC_DEST_DIR=...                       override install dir (repo/TMPDIR only, test hook)
#
# Supply-chain pins: the tarball and both installed binaries are checked by
# SHA-256 before unpack and after install. A mismatch fails closed. Pins were
# measured on the tarball used for the evidence11 disassembly
# (libdxcompiler 1.10(5607-b6a4228f)(1.10.2611.19)).
set -euo pipefail

VERSION="v1.10.2611"
URL="https://github.com/microsoft/DirectXShaderCompiler/releases/download/${VERSION}/linux_dxc.tar.gz"
TAR_SHA256="71ee050836a94a9086dd8dfae37c7aa82e7bec55743f4601c3c38d6fb648f005"
DXC_BIN_SHA256="32d5dd277688863a94bbf36664505dbb84cffc8b744886e15cd3d0b36ba892e6"
DXV_BIN_SHA256="c127329a6762502410997afb4002c19aee74b095f5dac17bd102355ae90cb73e"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DEST_DIR="${DXC_DEST_DIR:-${ROOT}/tools/bin/dxc}"
# Destination sandbox, same discipline as tools/fetch_vgmstream.sh.
case "$DEST_DIR" in
  *..*)
    echo "ABORT: DXC_DEST_DIR must not contain '..'" >&2
    exit 2
    ;;
esac
DEST_DIR="$(realpath -m -- "$DEST_DIR")"
case "$DEST_DIR" in
  "$ROOT"/* | "${TMPDIR:-/tmp}"/*) ;;
  *)
    echo "ABORT: DXC_DEST_DIR must stay under the repo or TMPDIR ($DEST_DIR)" >&2
    exit 2
    ;;
esac
BIN_DIR="${DEST_DIR}/bin"

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  else
    echo "ERROR: no sha256sum/shasum on PATH; cannot verify DXC" >&2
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

if [ -x "${BIN_DIR}/dxc" ] && [ -x "${BIN_DIR}/dxv" ]; then
  # Already installed: never download over it, but never trust it either.
  verify_or_die "${BIN_DIR}/dxc" "${DXC_BIN_SHA256}" "dxc"
  verify_or_die "${BIN_DIR}/dxv" "${DXV_BIN_SHA256}" "dxv"
  echo "DXC ${VERSION} already present: ${BIN_DIR}"
  "${BIN_DIR}/dxc" --version 2>&1 | head -1 || true
  exit 0
fi

TMP_TAR=""
cleanup() { [ -n "${TMP_TAR}" ] && rm -f "${TMP_TAR}"; }
trap cleanup EXIT

if [ -n "${DXC_TARBALL:-}" ]; then
  TMP_TAR="${DXC_TARBALL}"
  echo "Using local tarball: ${TMP_TAR}"
else
  TMP_TAR="$(mktemp)"
  echo "Downloading DXC ${VERSION} ..."
  curl -fSL --proto '=https' --retry 3 -o "${TMP_TAR}" "${URL}"
fi
# Fail closed BEFORE unpacking anything.
verify_or_die "${TMP_TAR}" "${TAR_SHA256}" "linux_dxc.tar.gz"

mkdir -p "${DEST_DIR}"
tar xzf "${TMP_TAR}" -C "${DEST_DIR}"
chmod +x "${BIN_DIR}/dxc" "${BIN_DIR}/dxv"

# Fail closed AFTER install: the installed executables must be the pinned members.
verify_or_die "${BIN_DIR}/dxc" "${DXC_BIN_SHA256}" "installed dxc"
verify_or_die "${BIN_DIR}/dxv" "${DXV_BIN_SHA256}" "installed dxv"
echo "Installed DXC ${VERSION}: ${BIN_DIR}"
"${BIN_DIR}/dxc" --version 2>&1 | head -1 || true
