#!/usr/bin/env bash
# dump2: call APlayerController::ClientTravel(FString URL, ETravelType,
# bool bSeamless, FGuid) in-process via gdb ProcessEvent.
# Usage: gdb_clienttravel.sh <pid> <pc_hex> <ufn_hex> <url> [travel_type]
set -u
PID="$1"; PC="$2"; UFN="$3"; URL="$4"; TT="${5:-0}"
PE=0x14135d0b0
CMD="$(mktemp /tmp/opencode/gdb_ctravel_XXXX.gdb)"
cat >"$CMD" <<GDB
set pagination off
set confirm off
set debuginfod enabled off
set \$p = (void*)malloc(64)
set \$s = (void*)malloc(256)
python
import gdb, struct
inf = gdb.selected_inferior()
p = int(gdb.parse_and_eval('(unsigned long)\$p'))
s = int(gdb.parse_and_eval('(unsigned long)\$s'))
url = ${URL@Q}
wide = (url + chr(0)).encode('utf-16-le')
inf.write_memory(s, wide)
# FString 16 + enum 1 + bool 1 + FGuid 16 = 34, padded to 36
blob = struct.pack('<QII', s, len(wide)//2, len(wide)//2) + bytes([${TT}, 0]) + bytes(16) + bytes(2)
inf.write_memory(p, blob)
print('parms_ok p=%#x s=%#x chars=%d' % (p, s, len(wide)//2))
end
call ((void (*)(void*, void*, void*))${PE})((void*)${PC}, (void*)${UFN}, (void*)\$p)
printf "clienttravel_done\n"
detach
GDB
timeout 90 gdb -q -p "$PID" -batch -x "$CMD" 2>&1 | grep -E "parms_ok|clienttravel_done|Program received|No symbol|error" | head
rm -f "$CMD"
