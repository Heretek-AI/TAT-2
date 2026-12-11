#!/usr/bin/env python3
"""Bounded dxv-oracle candidate trials for UE-framed DXIL blobs.

Moved into tools/re from the RE-validation scratch workspace (see
tools/re/README.md). Each candidate class is exactly ONE dxv run against a
required positive control (a known-good DXC-compiled container whose BC
wrapper is spliced into variants). This is the harness behind the
evidence8/9 candidate tables; on compressed-slice blobs every candidate
fails — the working path is entry_slice.py + oodle_decompress (evidence11).

Usage:
  dxbc_oracle.py --dxv <path-to-dxv> --control <ctrl.dxbc> --outdir <dir> \
                 <blob.bin> [<blob.bin> ...]
Blob labels come from each file's stem (e.g. entry3297 -> e3297_*).
"""

import argparse
import hashlib
import struct
import subprocess
import sys
from pathlib import Path


def u32(b, o):
    return struct.unpack_from("<I", b, o)[0]


def run(cmd, timeout=30):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        txt = (r.stdout or "") + (r.stderr or "")
        msg = ""
        for ln in txt.splitlines():
            ln = ln.strip()
            if ln:
                msg = ln
                break
        return r.returncode, (msg[:160] if msg else txt.strip()[:160])
    except subprocess.TimeoutExpired:
        return -99, "TIMEOUT"
    except Exception as e:
        return -98, f"EXC {e}"


def build_container(chunks, hash16=None):
    # chunks: list of (fourcc bytes4, payload bytes)
    n = len(chunks)
    hdrsize = 32 + 4 * n
    offs = []
    cur = hdrsize
    body = b""
    for fc, pay in chunks:
        offs.append(cur)
        rec = fc + struct.pack("<I", len(pay)) + pay
        body += rec
        cur += len(rec)
    total = cur
    if hash16 is None:
        hash16 = b"\x00" * 16
    hdr = b"DXBC" + hash16 + struct.pack("<III", 1, total, n)
    for o in offs:
        hdr += struct.pack("<I", o)
    assert len(hdr) == hdrsize
    return hdr + body


def dxil_payload_ctrlheader(bc_bytes):
    # control 24B payload header: [0x60][B=BCsize/4+6]['DXIL'][0x100][0x10][BCsize] then BC
    bcsize = len(bc_bytes)
    return (
        struct.pack("<II", 0x60, bcsize // 4 + 6)
        + b"DXIL"
        + struct.pack("<III", 0x100, 0x10, bcsize)
        + bc_bytes
    )


def md5hash16(data):
    # DXBC container header hash: the 16-byte field at offset 4 of every
    # DXBC/DXIL container is defined by the DirectX container format as the
    # MD5 digest of the whole container with that field zeroed. It is a
    # format checksum validated by dxv, not a security hash: trial N11
    # below submits it and the positive-control check in main() must
    # validate. SHA-256 cannot substitute -- the field is fixed at 16
    # bytes (build_container's hash16; spliced blobhash in main()).
    # Offline RE oracle only; nothing shipped or networked. python:S4790
    # false positive, protocol-mandated MD5; see Appendix in
    # docs/loop/cycle_2/audit/sonar_premerge_triage.md.
    return hashlib.md5(data, usedforsecurity=False).digest()  # NOSONAR


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument(
        "--dxv", required=True, help="path to dxv (see tools/re/fetch_dxc.sh)"
    )
    ap.add_argument(
        "--control",
        required=True,
        type=Path,
        help="known-good DXC container used as positive control + BC wrapper donor",
    )
    ap.add_argument("--outdir", required=True, type=Path)
    ap.add_argument("blobs", nargs="+", type=Path)
    args = ap.parse_args()
    args.outdir.mkdir(parents=True, exist_ok=True)
    results = []

    def trial(entry, label, data):
        path = args.outdir / f"e{entry}_{label}.bin"
        path.write_bytes(data)
        rc, msg = run([args.dxv, str(path)])
        ok = "ACCEPT" if rc == 0 else ""
        results.append((entry, label, rc, msg, len(data)))
        print(f"e{entry} {label:38s} len={len(data):5d} rc={rc} {msg} {ok}", flush=True)
        return rc == 0

    ctrl = args.control.read_bytes()
    cbc = ctrl.find(b"BC\xc0\xde", 1500)
    ctrl_bc = ctrl[cbc:]
    ctrl_wrap24 = ctrl_bc[:24]
    # Positive control: the donor container itself must validate.
    crc, cmsg = run([args.dxv, str(args.control)])
    print(f"CONTROL {args.control.name} rc={crc} {cmsg}")
    if crc != 0:
        print(
            "ABORT: positive control failed; oracle results would be meaningless",
            file=sys.stderr,
        )
        return 1

    for blobpath in args.blobs:
        entry = blobpath.stem.removeprefix("msky_entry").removeprefix("entry")
        blob = blobpath.read_bytes()
        dx = blob.find(b"DXIL")
        bc = blob.find(b"BC\xc0\xde")
        bcbytes = blob[bc:]
        suf_off = blob.find(b"\x81\x23\x91", bc)
        bc_suffix = blob[suf_off:]
        declared = u32(blob, dx + 4) & 0xFFFF
        need = declared - (len(blob) - dx)
        print(
            f"== e{entry}: bc@{bc} suf@{suf_off} (suf rel {suf_off - bc}) declared={declared} DXIL..EOF={len(blob) - dx} short={need}"
        )
        blobhash = blob[65 + 4 : 65 + 20]  # cont[4:20] 16B
        trial(entry, "N1_bareBC", bcbytes)
        trial(entry, "N2_ctrlwrap24+suffix", ctrl_wrap24 + bc_suffix)
        trial(entry, "N3_ctrlwrap12+suffix", ctrl_bc[:12] + bc_suffix)
        patched = bcbytes[:4] + struct.pack("<I", 0xC21) + bcbytes[8:]
        trial(entry, "N4_bc_word4patched", patched)
        trial(entry, "N5_bareBC_zpad-req", bcbytes + b"\x00" * max(0, need))
        trial(
            entry,
            "N6_minDXIL_ctrlhdr_h0",
            build_container(
                [(b"DXIL", dxil_payload_ctrlheader(bcbytes))], b"\x00" * 16
            ),
        )
        trial(
            entry,
            "N7_minDXIL_blobpay_h0",
            build_container([(b"DXIL", blob[dx + 8 :])], b"\x00" * 16),
        )
        trial(
            entry,
            "N8_minDXIL_ctrlhdr_splicedBC",
            build_container(
                [(b"DXIL", dxil_payload_ctrlheader(ctrl_wrap24 + bc_suffix))],
                b"\x00" * 16,
            ),
        )
        ch = [
            (b"SFI0", blob[blob.find(b"SFI0") + 4 : blob.find(b"ISG1")]),
            (b"ISG1", blob[blob.find(b"ISG1") + 4 : blob.find(b"OSG1")]),
            (b"OSG1", blob[blob.find(b"OSG1") + 4 : blob.find(b"PSV0")]),
            (b"PSV0", blob[blob.find(b"PSV0") + 4 : blob.find(b"HASH")]),
            (b"HASH", blob[blob.find(b"HASH") + 4 : blob.find(b"DXIL")][:20]),
            (b"DXIL", dxil_payload_ctrlheader(bcbytes)),
        ]
        trial(entry, "N9_fullcanon_blobchunks_h0", build_container(ch, b"\x00" * 16))
        trial(entry, "N10_fullcanon_blobhash", build_container(ch, blobhash))
        c6 = build_container(
            [(b"DXIL", dxil_payload_ctrlheader(bcbytes))], b"\x00" * 16
        )
        c11 = build_container(
            [(b"DXIL", dxil_payload_ctrlheader(bcbytes))], md5hash16(c6)
        )
        trial(entry, "N11_minDXIL_ctrlhdr_md5", c11)
        trial(
            entry, "N12_spliced_zpad", ctrl_wrap24 + bc_suffix + b"\x00" * max(0, need)
        )

    accepted = [r for r in results if r[2] == 0]
    print(f"TOTAL trials: {len(results)} accepted: {accepted}")
    (args.outdir / "oracle_results.txt").write_text(
        "\n".join(f"e{r[0]} {r[1]} rc={r[2]} len={r[4]} :: {r[3]}" for r in results)
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
