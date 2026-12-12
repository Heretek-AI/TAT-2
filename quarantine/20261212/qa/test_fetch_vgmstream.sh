#!/usr/bin/env bash
# Contract test for tools/fetch_vgmstream.sh hash pins (#35).
#
# Covers the three fail-closed branches without a network call:
#   1. a pre-existing binary with the wrong hash -> exit 1, file untouched;
#   2. a re-rolled zip -> exit 1 BEFORE unzip, destination left empty;
#   3. the real pinned binary -> exit 0 (skipped when tools/bin is absent).
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="$ROOT/tools/fetch_vgmstream.sh"
CHECKS=0
FAILS=0

pass() {
  CHECKS=$((CHECKS + 1))
  printf 'ok   %s\n' "$1"
}
fail() {
  CHECKS=$((CHECKS + 1))
  FAILS=$((FAILS + 1))
  printf 'FAIL %s\n' "$1"
}

TMP="$(mktemp -d "${TMPDIR:-/tmp}/tat2-vgmstream-test.XXXXXX")" || exit 1
trap 'rm -rf "$TMP"' EXIT

# 1. Wrong pre-existing binary: the pinned hash must reject it.
DEST="$TMP/wrong"
mkdir -p "$DEST"
printf 'not the pinned r2168 build\n' >"$DEST/vgmstream-cli"
chmod +x "$DEST/vgmstream-cli"
VGMSTREAM_DEST_DIR="$DEST" bash "$SCRIPT" >"$TMP/wrong.log" 2>&1
if [ $? -eq 1 ]; then pass "wrong binary exits 1"; else fail "wrong binary exits 1"; fi
if grep -q 'sha256 mismatch' "$TMP/wrong.log"; then
  pass "wrong binary reports a hash mismatch"
else
  fail "wrong binary reports a hash mismatch"
fi
if grep -q 'not the pinned r2168 build' "$DEST/vgmstream-cli"; then
  pass "wrong binary is left untouched"
else
  fail "wrong binary is left untouched"
fi

# 2. A re-rolled zip: a stub curl writes garbage, so the zip hash must fail
#    before unzip ever runs.
STUB="$TMP/stub"
mkdir -p "$STUB"
cat >"$STUB/curl" <<'EOF'
#!/usr/bin/env bash
out=""
while [ $# -gt 0 ]; do
  case "$1" in
  -o)
    out="$2"
    shift 2
    ;;
  *)
    shift
    ;;
  esac
done
[ -n "$out" ] && printf 'garbage zip\n' >"$out"
exit 0
EOF
chmod +x "$STUB/curl"
DEST2="$TMP/zip"
mkdir -p "$DEST2"
PATH="$STUB:$PATH" VGMSTREAM_DEST_DIR="$DEST2" bash "$SCRIPT" >"$TMP/zip.log" 2>&1
if [ $? -eq 1 ]; then pass "zip mismatch exits 1"; else fail "zip mismatch exits 1"; fi
if [ ! -e "$DEST2/vgmstream-cli" ]; then
  pass "zip mismatch never unzips"
else
  fail "zip mismatch never unzips"
fi
if grep -q 'vgmstream-linux.zip sha256 mismatch' "$TMP/zip.log"; then
  pass "zip mismatch names the zip hash"
else
  fail "zip mismatch names the zip hash"
fi

# 3. The real pinned binary (gitignored): exit 0.
REAL="$ROOT/tools/bin/vgmstream/vgmstream-cli"
if [ -x "$REAL" ]; then
  DEST3="$TMP/ok"
  mkdir -p "$DEST3"
  cp "$REAL" "$DEST3/vgmstream-cli"
  chmod +x "$DEST3/vgmstream-cli"
  VGMSTREAM_DEST_DIR="$DEST3" bash "$SCRIPT" >"$TMP/ok.log" 2>&1
  if [ $? -eq 0 ]; then pass "pinned binary exits 0"; else fail "pinned binary exits 0"; fi
else
  printf 'skip pinned-binary positive control (tools/bin/vgmstream missing)\n'
fi

printf 'FETCH_VGMSTREAM_TEST checks=%d fails=%d\n' "$CHECKS" "$FAILS"
[ "$FAILS" -eq 0 ]
