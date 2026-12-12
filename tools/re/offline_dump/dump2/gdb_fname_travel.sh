#!/usr/bin/env bash
# dump2: construct two FNames with FUN_141137140(desc, out), build the
# 49-byte TSoftObjectPtr<UWorld> parms, and call ServerInitiateTravelToWorld.
# ABI (r2 @0x141137140; T04-01): FUN_141137140(Desc* desc, FName* out)
#   rcx = descriptor {TCHAR* @0x0 (bit63-tagged: string path iff sign bit set,
#         callee masks it off @0x141137185), u32 len @0x8, byte wide @0xC}
#   rdx = out FName {idx @0x0, num @0x4}
#   (D2E113 passed ctor(out, desc) with an untagged ptr -> copy path -> 0/0.)
# Usage: gdb_fname_travel.sh <pid> <self> <travel_ufn> <fname_ctor> <pkg> <asset> [type]
set -u
PID="$1"
SELF="$2"
TUFN="$3"
CTOR="$4"
PKG="$5"
ASSET="$6"
TT="${7:-0}"
PE=0x14135d0b0
CMD="$(mktemp /tmp/opencode/gdb_ft_XXXX.gdb)"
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
def make_name(s, wide=True):
    # FUN_141137140(out, in): in = {TCHAR* @0, wide byte @0xC}; returns FName
    # written into BOTH out[0] and *in; read the result from out.
    out = alloc(16); write(out, bytes(16))
    desc = alloc(16); write(desc, bytes(16))
    if wide:
        buf = (s + chr(0)).encode('utf-16-le')
        bufaddr = alloc(len(buf) + 8)
        write(bufaddr, buf)
        # Q1: wide loop sets uStack_c._0_3_ flag byte0 = ((chars&0xff80)!=0),
        # then FUN_141135630(&out, &buf, 1, wideKind). Descriptor here mirrors
        # the FUN_141137140 caller layout: ptr@0, wide flag byte @0xC.
        # T04-01 (r2): the string path is entered only via js on bit63
        # (@0x14113715e); the callee masks it off (@0x141137185) before
        # dereferencing. An untagged pointer takes the copy path and copies
        # the pointer's low dword as the index -> fnames 0/0 (D2E113).
        write(desc, struct.pack('<Q', bufaddr | 0x8000000000000000))
        write(desc + 8, struct.pack('<I', nchars))
        write(desc + 0xC, bytes([1]))
    else:
        buf = s.encode('utf-8') + b'\x00'
        bufaddr = alloc(len(buf) + 8)
        write(bufaddr, buf)
        write(desc, struct.pack('<Q', bufaddr | 0x8000000000000000))
        write(desc + 8, struct.pack('<I', len(s)))
        write(desc + 0xC, bytes([0]))
    # T04-01 (r2 @0x141137152/155): rcx = descriptor, rdx = out FName.
    # The old ctor(out, desc) call read the zeroed out buffer as the
    # descriptor (ptr@0=0 -> copy path) and wrote 0/0 into desc.
    gdb.parse_and_eval('((unsigned int* (*)(unsigned int*, void*))%d)((unsigned int*)%d, (void*)%d)'
                       % (${CTOR}, desc, out))
    idx, num = struct.unpack_from('<II', inf.read_memory(out, 8))
    print('fname_ctor %r -> %d/%d' % (s, idx, num))
    return idx, num

pidx, pnum = make_name(${PKG@Q}, wide=False)
aidx, anum = make_name(${ASSET@Q}, wide=False)
print('fnames pkg=%d/%d asset=%d/%d' % (pidx, pnum, aidx, anum))

p = alloc(96); write(p, bytes(96))
write(p, struct.pack('<Q', ${SELF}))
write(p + 8, struct.pack('<II', pidx, pnum))
write(p + 16, struct.pack('<II', aidx, anum))
write(p + 24, struct.pack('<QII', 0, 0, 0))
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
