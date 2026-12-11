#!/usr/bin/env bash
# dump2: call a live UFunction in-process via gdb ProcessEvent.
# Usage: gdb_call_ufunction.sh <pid> <obj_hex> <ufunction_hex> <parms_bytes>
# ProcessEvent VA 0x14135d0b0 (UE4SS log, ImageBase 0x140000000).
# read-only except the called function's own effects; parms buffer is malloc'd
# inside the process, 32 bytes, and dumped afterwards.
set -u
PID="$1"; OBJ="$2"; UFN="$3"
PE=0x14135d0b0
timeout 60 gdb -q -p "$PID" -batch \
  -ex "set pagination off" \
  -ex "set confirm off" \
  -ex "set \$buf = (void*)malloc(64)" \
  -ex "printf \"buf=%p\\n\", \$buf" \
  -ex "set {char[64]}\$buf = {0}" \
  -ex "call ((void (*)(void*, void*, void*))$PE)((void*)$OBJ, (void*)$UFN, \$buf)" \
  -ex "printf \"ret_byte=%d\\n\", *(unsigned char*)\$buf" \
  -ex "detach" 2>&1 | grep -vE "^\[|warning|Reading|^0x|Thread|^$"
