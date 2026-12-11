#!/usr/bin/env bash
# dump2: single gdb session that
#   1) calls KismetSystemLibrary::Conv_StringToName to obtain FNames,
#   2) builds TSoftObjectPtr<UWorld> parms (49 B),
#   3) calls UTATTravelMgr::ServerInitiateTravelToWorld.
# Usage: gdb_travel_world.sh <pid> <self_obj> <travel_ufn> <conv_ufn> <pkg> <asset> [type]
set -u
PID="$1"; SELF="$2"; TUFN="$3"; CUFN="$4"; PKG="$5"; ASSET="$6"; TT="${7:-0}"
PE=0x14135d0b0
CMD="$(mktemp /tmp/opencode/gdb_tw_XXXX.gdb)"
cat >"$CMD" <<GDB
set pagination off
set confirm off
set debuginfod enabled off
python
import gdb, struct
inf = gdb.selected_inferior()
def alloc(n):
    return int(gdb.parse_and_eval('(unsigned long)malloc(%d)' % n))
def write(addr, blob):
    inf.write_memory(addr, blob)
def call_pe(self_, func, parms):
    gdb.parse_and_eval('((void (*)(void*,void*,void*))%d)((void*)%d,(void*)%d,(void*)%d)'
                       % (${PE}, self_, func, parms))
def fstring(addr, s):
    wide = (s + chr(0)).encode('utf-16-le')
    sbuf = alloc(len(wide) + 8)
    write(sbuf, wide)
    write(addr, struct.pack('<QII', sbuf, len(wide)//2, len(wide)//2))

def to_name(s):
    # FName Conv_StringToName(const FString& InString): parms = FString* + FName
    p = alloc(64)
    write(p, bytes(64))
    fstr = alloc(64)
    write(fstr, bytes(64))
    fstring(fstr, s)
    write(p, struct.pack('<Q', fstr))
    # static UFUNCTION: Self must be an instance of the declaring class; use
    # its ClassDefaultObject (UClass+0x110) instead of the TravelMgr.
    outer_cls = struct.unpack('<Q', inf.read_memory(${CUFN} + 0x20, 8))[0]
    cdo = struct.unpack('<Q', inf.read_memory(outer_cls + 0x110, 8))[0]
    call_pe(cdo if cdo else ${SELF}, ${CUFN}, p)
    idx, num = struct.unpack_from('<II', inf.read_memory(p + 8, 8))
    return idx, num

pkg_idx, pkg_num = to_name(${PKG@Q})
ast_idx, ast_num = to_name(${ASSET@Q})
print('fnames pkg=%d/%d asset=%d/%d' % (pkg_idx, pkg_num, ast_idx, ast_num))

p = alloc(96)
write(p, bytes(96))
# contextObj
write(p, struct.pack('<Q', ${SELF}))
# FSoftObjectPath: PackageName(FName 8) AssetName(FName 8) SubPathString(16)
write(p + 8, struct.pack('<II', pkg_idx, pkg_num))
write(p + 16, struct.pack('<II', ast_idx, ast_num))
write(p + 24, struct.pack('<QII', 0, 0, 0))
# TWeakObjectPtr (8) + enum (1)
write(p + 40, struct.pack('<Q', 0))
write(p + 48, bytes([${TT}]) + bytes(16))
print('parms built, calling ServerInitiateTravelToWorld')
call_pe(${SELF}, ${TUFN}, p)
print('travel_world_done')
end
detach
GDB
timeout 120 gdb -q -p "$PID" -batch -x "$CMD" 2>&1 | grep -E "fnames|parms built|travel_world_done|Program received|No symbol|error" | head
rm -f "$CMD"
