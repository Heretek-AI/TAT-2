#!/usr/bin/env bash
# dump2: call UTATTravelMgr::ServerInitiateTravel(contextObj, FString MapName,
# ETATTravelType) in-process via gdb ProcessEvent (parms 25 bytes).
# Usage: gdb_travel.sh <pid> <travelmgr_hex> <ufn_hex> <map_path> [travel_type]
set -u
PID="$1"; MGR="$2"; UFN="$3"; MAP="$4"; TT="${5:-0}"
PE=0x14135d0b0
CMD="$(mktemp /tmp/opencode/gdb_travel_XXXX.gdb)"
cat >"$CMD" <<GDB
set pagination off
set confirm off
set debuginfod enabled off
set \$p = (void*)malloc(32)
set \$s = (void*)malloc(256)
python
import gdb, struct
inf = gdb.selected_inferior()
p = int(gdb.parse_and_eval('(unsigned long)\$p'))
s = int(gdb.parse_and_eval('(unsigned long)\$s'))
mp = ${MAP@Q}
wide = (mp + chr(0)).encode('utf-16-le')
inf.write_memory(s, wide)
blob = struct.pack('<Q', ${MGR}) + struct.pack('<QII', s, len(wide)//2, len(wide)//2) + bytes([${TT}]) + bytes(32-25)
inf.write_memory(p, blob)
print('parms_ok p=%#x s=%#x chars=%d' % (p, s, len(wide)//2))
end
call ((void (*)(void*, void*, void*))${PE})((void*)${MGR}, (void*)${UFN}, (void*)\$p)
printf "travel_call_done\n"
detach
GDB
timeout 90 gdb -q -p "$PID" -batch -x "$CMD" 2>&1 | grep -E "parms_ok|travel_call_done|Program received|No symbol|error" | head
rm -f "$CMD"
