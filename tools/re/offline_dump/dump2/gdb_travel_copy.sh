#!/usr/bin/env bash
# dump2: call ServerInitiateTravelToWorld with a TSoftObjectPtr copied verbatim
# from a live object (avoids FName construction). Parms 49 B.
# Usage: gdb_travel_copy.sh <pid> <travelmgr> <ufn> <src_obj> <src_off> [type]
set -u
PID="$1"; MGR="$2"; UFN="$3"; SRC="$4"; SOFF="$5"; TT="${6:-0}"
PE=0x14135d0b0
CMD="$(mktemp /tmp/opencode/gdb_tc_XXXX.gdb)"
cat >"$CMD" <<GDB
set pagination off
set confirm off
set debuginfod enabled off
python
import gdb, struct
inf = gdb.selected_inferior()
p = int(gdb.parse_and_eval('(unsigned long)malloc(96)'))
soft = inf.read_memory(${SRC} + ${SOFF}, 40).tobytes()
blob = struct.pack('<Q', ${MGR}) + soft + bytes([${TT}]) + bytes(16)
inf.write_memory(p, blob)
print('softpath', soft[:32].hex())
print('parms_ok p=%#x' % p)
end
call ((void (*)(void*, void*, void*))${PE})((void*)${MGR}, (void*)${UFN}, (void*)\$p)
printf "travel_copy_done\n"
detach
GDB
timeout 90 gdb -q -p "$PID" -batch -x "$CMD" 2>&1 | grep -E "softpath|parms_ok|travel_copy_done|Program received|error" | head
rm -f "$CMD"
