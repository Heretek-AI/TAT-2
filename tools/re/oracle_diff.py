#!/usr/bin/env python3
"""Lane O (cycle4 correctness): pure-offline oracle diff (plan §4.4/§5).

Inputs (all offline, re-runnable, deterministic):
  * live_dump.jsonl  — output of oracle_row_dump.py (read logs + results)
  * claim table      — docs/loop/cycle4_correctness/oracle_claims.jsonl (§2.1)
  * static lane      — extracted/json/** (expected values; defaults to the
                       claim's ue_static.path, read from disk when present)

For each claim emits one verdict record with oracle_result in the §2.1
vocabulary. P1 CONTRADICTION records carry both values, both file:line
citations, and the named authoritative object (§2.3 turret discipline):
a live value read from a different object than live.object is
WRONG-OBJECT, never a contradiction. PORT_ONLY / BP_BYTECODE_CONST claims
are never oracle-diffed. UNRESIDENT means the authoritative object/row
was absent from the live dump — a residency ticket, never a pass (§5.1).

Static-lane values are re-read from extracted/json at diff time when the
path exists (never trusted from the claim row alone); a mismatch between
the claim's recorded ue_static.value and the on-disk static value is
reported as a CONTRADICTION of the claim table itself (source noted).

Usage:
  oracle_diff.py live_dump.jsonl oracle_claims.jsonl \
      [--static-root extracted/json] [--out FILE] [--selftest]
"""

import argparse
import json
import math
import re
import sys
from pathlib import Path

VALID_RESULTS = ("UNRUN", "MATCH", "CONTRADICTION", "UNRESIDENT", "WRONG-OBJECT")
NON_ORACLE_CLASSES = ("PORT_ONLY", "BP_BYTECODE_CONST")


def load_jsonl(path):
    out = []
    for line in Path(path).read_text().splitlines():
        line = line.strip()
        if line:
            out.append(json.loads(line))
    return out


def within_tol(a, b, tolerance):
    if a is None or b is None:
        return False
    if tolerance == "exact_float" or tolerance == "exact":
        return a == b
    if isinstance(a, bool) or isinstance(b, bool):
        return a == b
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        if tolerance and tolerance.startswith("rel:"):
            try:
                rel = float(tolerance.split(":", 1)[1])
            except ValueError:
                rel = 1e-3
            return math.isclose(float(a), float(b), rel_tol=rel, abs_tol=1e-9)
        return float(a) == float(b)
    return a == b


def static_lookup(claim, static_root):
    """Re-read the static expected value from extracted/json when present."""
    us = claim.get("ue_static") or {}
    path = us.get("path")
    if not path or us.get("value") is None:
        return us.get("value"), "claim-row (no static path/value)"
    full = Path(static_root) / Path(path).name if False else Path(path)
    if not full.exists():
        alt = Path(static_root) / path
        full = alt if alt.exists() else full
    if not full.exists():
        return us.get("value"), f"claim-row (static file absent: {path})"
    try:
        data = json.loads(full.read_text())
    except (OSError, json.JSONDecodeError):
        return us.get("value"), f"claim-row (static unreadable: {path})"
    src = us.get("source", "")
    m = re.search(r"([A-Za-z0-9_]+)\.([A-Za-z0-9_]+)$", src)
    # DataTable dumps: [{"Rows": {RowName: {Field: value}}}]
    if (
        isinstance(data, list)
        and data
        and isinstance(data[0], dict)
        and "Rows" in data[0]
    ):
        rows = data[0]["Rows"]
        if m and m.group(1) in rows:
            val = rows[m.group(1)].get(m.group(2))
            if val is not None:
                return val, f"{path} {m.group(1)}.{m.group(2)} (re-read)"
    return us.get("value"), f"claim-row ({path} shape not walked)"


class LiveIndex:
    def __init__(self, records):
        self.results = [r for r in records if r.get("kind") == "result"]
        self.reads = [r for r in records if r.get("kind") == "read"]
        self.by_find = {}
        for r in self.results:
            self.by_find.setdefault(r.get("find_name"), []).append(r)

    def rows_of(self, find_name):
        rows = {}
        for r in self.by_find.get(find_name, []):
            for k, v in (r.get("rows") or {}).items():
                rows.setdefault(k, v)
        return rows

    def fields_of(self, find_name):
        out = {}
        for r in self.by_find.get(find_name, []):
            for k, v in (r.get("fields") or {}).items():
                out.setdefault(k, v)
        return out

    def present(self, find_name):
        return any(
            r.get("oracle_result") != "UNRESIDENT"
            for r in self.by_find.get(find_name, [])
        )


def claim_live_value(claim, live):
    """Return (value, object_label, present) for a claim's live side."""
    lv = claim.get("live") or {}
    path = lv.get("path", "")
    find_name = lv.get("find_name")
    if claim.get("class") == "DT_ROW":
        m = re.match(r"RowMap\['([^']+)'\]\.([A-Za-z0-9_]+)", path)
        if m:
            row = live.rows_of(find_name).get(m.group(1))
            if row is None:
                return None, f"DataTable {find_name} row {m.group(1)}", False
            if m.group(2) not in row:
                return None, f"DataTable {find_name} row {m.group(1)}", False
            return row[m.group(2)], f"DataTable {find_name} row {m.group(1)}", True
    fields = live.fields_of(find_name)
    fm = re.search(r"([A-Za-z_][A-Za-z0-9_\[\]]*)\s*$", path)
    if fm and fm.group(1) in fields:
        return fields[fm.group(1)], lv.get("object", find_name), True
    # ENGINE_GLOBAL / NATIVE_CDO_FIELD reads surface as read log entries +
    # fields dict when the dumper was asked for them; fall back to logs.
    for rd in live.reads:
        if rd.get("object") and (find_name in str(rd.get("object"))):
            if fm and rd.get("field") == fm.group(1):
                return rd.get("value"), rd.get("object"), True
    return None, lv.get("object", find_name), live.present(find_name)


def diff_claim(claim, live, static_root):
    cid = claim.get("id")
    cls = claim.get("class")
    lv = claim.get("live") or {}
    port = claim.get("port") or {}
    base = {
        "id": cid,
        "claim": claim.get("claim"),
        "class": cls,
        "object": lv.get("object"),
        "port_ref": f"{port.get('file')}:{port.get('line')}"
        if port.get("file")
        else None,
        "ue_static_ref": (claim.get("ue_static") or {}).get("source"),
        "verdict_doc": claim.get("verdict_doc"),
    }
    if cls in NON_ORACLE_CLASSES or (lv.get("object") or "").startswith("NONE"):
        base["oracle_result"] = "UNRUN"
        base["reason"] = (
            "not oracle-checkable (PORT_ONLY/BYTECODE) — excluded from diff"
        )
        return base
    static_val, static_src = static_lookup(claim, static_root)
    recorded = (claim.get("ue_static") or {}).get("value")
    if (
        recorded is not None
        and static_val is not None
        and recorded != static_val
        and not (
            isinstance(recorded, (int, float))
            and isinstance(static_val, (int, float))
            and float(recorded) == float(static_val)
        )
    ):
        base["oracle_result"] = "CONTRADICTION"
        base["severity"] = "P1"
        base["reason"] = (
            "claim-table ue_static.value disagrees with on-disk static lane "
            f"(recorded={recorded!r} static={static_val!r} via {static_src})"
        )
        base["static_value"] = static_val
        return base
    live_val, live_obj, present = claim_live_value(claim, live)
    if not present:
        base["oracle_result"] = "UNRESIDENT"
        base["reason"] = f"authoritative object/row absent from live dump: {live_obj}"
        return base
    # Object discipline (§2.3): a value under a different object label is
    # WRONG-OBJECT, never MATCH/CONTRADICTION.
    want_obj = lv.get("object", "")
    if (
        live_obj
        and want_obj
        and not (want_obj in live_obj or live_obj in want_obj)
        and "DataTable" not in want_obj
    ):
        base["oracle_result"] = "WRONG-OBJECT"
        base["reason"] = f"live value read from {live_obj!r}, claim names {want_obj!r}"
        base["live_value"] = live_val
        base["live_object"] = live_obj
        return base
    tol = claim.get("tolerance") or "exact"
    # Port-consumption leg: when the claim declares a unit conversion
    # (e.g. ue cm -> port m, factor 0.01), the port value must equal the
    # authored value converted — the DRIFT-5/6 shape (right row, wrong
    # emit literal) is a CONTRADICTION even when live == static.
    conv = claim.get("conversion") or {}
    factor = conv.get("from_ue_to_port")
    port_drift = None
    if (
        factor is not None
        and port.get("value") is not None
        and isinstance(static_val, (int, float))
    ):
        expected_port = float(static_val) * float(factor)
        if not within_tol(port.get("value"), expected_port, tol):
            port_drift = (port.get("value"), expected_port)
    if port_drift is not None:
        base["oracle_result"] = "CONTRADICTION"
        base["severity"] = "P1"
        base["live_value"] = live_val
        base["static_value"] = static_val
        base["live_object"] = live_obj
        base["reason"] = (
            f"port consumption drift: port={port_drift[0]!r} @ {base['port_ref']} "
            f"!= authored {static_val!r} x {factor} = {port_drift[1]!r} "
            f"(live {live_val!r} on {live_obj}; static via {static_src})"
        )
        return base
    if within_tol(live_val, static_val, tol):
        base["oracle_result"] = "MATCH"
        base["live_value"] = live_val
        base["static_value"] = static_val
        base["live_object"] = live_obj
        base["reason"] = f"live == static within {tol} (static via {static_src})"
    else:
        base["oracle_result"] = "CONTRADICTION"
        base["severity"] = "P1"
        base["live_value"] = live_val
        base["static_value"] = static_val
        base["live_object"] = live_obj
        base["reason"] = (
            f"live != static outside {tol}; object={live_obj}; "
            f"port={port.get('value')!r} @ {base['port_ref']}; "
            f"static={static_val!r} via {static_src} "
            f"({base['ue_static_ref']})"
        )
    return base


def selftest():
    print("selftest oracle_diff: exercise CONTRADICTION P1 shape")
    claim = {
        "id": "T-1",
        "claim": "Phonograph MaxRange == 2000 cm",
        "class": "DT_ROW",
        "port": {
            "value": 10.0,
            "unit": "m",
            "file": "game/src/core/audio_manager.gd",
            "line": 439,
        },
        "ue_static": {
            "value": 2000.0,
            "source": "DT_HearingStimProperties.json Phonograph.MaxRange",
            "path": "extracted/json/AI/Data/DT_HearingStimProperties.json",
        },
        "live": {
            "object": "DataTable DT_HearingStimProperties",
            "find_name": "DT_HearingStimProperties",
            "path": "RowMap['Phonograph'].MaxRange @ +0x18 (FTATHearingEventStimSettings)",
        },
        "tolerance": "exact_float",
        "verdict_doc": "VERIFIED_EXACT",
    }
    live = LiveIndex(
        [
            {
                "kind": "result",
                "find_name": "DT_HearingStimProperties",
                "oracle_result": "UNRUN",
                "rows": {"Phonograph": {"MaxRange": 1800.0, "Severity": 1}},
            },
        ]
    )
    out = diff_claim(claim, live, static_root=".")
    print(json.dumps(out, indent=1, sort_keys=True))
    assert out["oracle_result"] == "CONTRADICTION" and out["severity"] == "P1", out
    assert out["static_value"] == 2000.0 and out["live_value"] == 1800.0, out
    assert (
        "audio_manager.gd:439" in out["reason"]
        and "DT_HearingStimProperties" in out["reason"]
    ), out
    # UNRESIDENT path
    missing = diff_claim(claim, LiveIndex([]), static_root=".")
    assert missing["oracle_result"] == "UNRESIDENT", missing
    # PORT_ONLY exclusion
    po = dict(claim)
    po["class"] = "PORT_ONLY"
    po["live"] = {"object": "NONE — PORT_DECISION", "find_name": None, "path": ""}
    assert diff_claim(po, LiveIndex([]), ".")["oracle_result"] == "UNRUN"
    print(
        "SELFTEST PASS: P1 CONTRADICTION carries both values + file:line + object; "
        "UNRESIDENT and PORT_ONLY-exclusion paths verified"
    )
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("live_dump", nargs="?")
    ap.add_argument("claims", nargs="?")
    ap.add_argument("--static-root", default="extracted/json")
    ap.add_argument("--out")
    ap.add_argument("--selftest", action="store_true")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if not args.live_dump or not args.claims:
        ap.error("live_dump + claims required (or --selftest)")
    live = LiveIndex(load_jsonl(args.live_dump))
    claims = load_jsonl(args.claims)
    verdicts = [diff_claim(c, live, args.static_root) for c in claims]
    text = "\n".join(json.dumps(v, sort_keys=True) for v in verdicts) + "\n"
    if args.out:
        Path(args.out).write_text(text)
    else:
        sys.stdout.write(text)
    from collections import Counter

    print(
        f"verdicts: {dict(Counter(v['oracle_result'] for v in verdicts))} "
        f"of {len(verdicts)} claims (live={args.live_dump})",
        file=sys.stderr,
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
