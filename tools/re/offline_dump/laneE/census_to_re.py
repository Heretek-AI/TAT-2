#!/usr/bin/env python3
"""Lane E Rung-5 converter: LaneB live_census + LaneC gu_census + st_dumper
series JSONL -> RE-usable per-map JSON + coverage comparison.

Usage:
  census_to_re.py --label <tag> --outdir <dir> \
      [--census census_s120.json] [--gucensus gucensus_s120.json] \
      [--series series_s120.jsonl] [--enum enum_s120.txt]
  census_to_re.py --compare <baseline.json> <mission.json> --out coverage.json

Fails soft per-input (missing file = recorded null, never invented data).
"""

import argparse, json
from collections import Counter
from pathlib import Path


def load_json(p):
    try:
        return json.loads(Path(p).read_text())
    except Exception as e:
        return {"_error": f"{p}: {e}"}


def series_summary(p):
    rows = []
    try:
        for line in Path(p).read_text().splitlines():
            if line.strip():
                rows.append(json.loads(line))
    except Exception as e:
        return {"error": f"{p}: {e}", "rows": 0}
    by_cls = Counter(r.get("cls") for r in rows)
    runs = Counter(str(r.get("run")) for r in rows if "run" in r)
    locs = [r["loc"] for r in rows if r.get("loc")]
    return {
        "rows": len(rows),
        "by_class": dict(by_cls),
        "run_status_counter": dict(runs),
        "distinct_objs": len({r.get("obj") for r in rows}),
        "loc_samples": locs[:10],
        "any_ticking": any(
            (r.get("run") not in (None, 4)) or r.get("changes", 0) for r in rows
        ),
    }


def convert(args):
    out = {"label": args.label}
    if args.census:
        c = load_json(args.census)
        out["live_census"] = {
            k: c.get(k)
            for k in (
                "pid",
                "gu_info",
                "fname_pool_blocks",
                "total_objects",
                "distinct_classes",
                "uclass_instances",
                "cdo_count_named",
                "cdo_sample",
                "datatable_class_instances",
                "world_class_instances",
            )
            if k in c
        }
        out["live_census"]["top_classes"] = (
            c.get("top_classes") or c.get("top30_classes") or c.get("top30") or []
        )
        out["live_census"]["raw_keys"] = sorted(c.keys())
        if "_error" in c:
            out["live_census"]["error"] = c["_error"]
    if args.gucensus:
        g = load_json(args.gucensus)
        out["gu_census"] = {
            "gu_numobj": g.get("gu_numobj"),
            "total_objects_read": g.get("total_objects_read"),
            "distinct_classes": g.get("distinct_classes"),
            "slot_classes": g.get("slot_classes"),
            "probes": g.get("probes"),
            "per_class_top_named": [
                r for r in (g.get("per_class_top") or []) if r.get("label")
            ],
            "per_class_top_count": len(g.get("per_class_top") or []),
        }
    if args.series:
        out["st_series"] = series_summary(args.series)
    if args.enum:
        try:
            txt = Path(args.enum).read_text()
            out["enumerate_tail"] = txt.splitlines()[-25:]
        except Exception as e:
            out["enumerate_tail"] = [f"error: {e}"]
    dest = Path(args.outdir) / f"re_{args.label}.json"
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(json.dumps(out, indent=1))
    lc = out.get("live_census") or {}
    ss = out.get("st_series") or {}
    print(
        f"wrote {dest}: total_objects={lc.get('total_objects')} "
        f"distinct={lc.get('distinct_classes')} worlds={lc.get('world_class_instances')} "
        f"st_rows={ss.get('rows')} ticking={ss.get('any_ticking')}"
    )
    return 0


def compare(args):
    a = load_json(args.compare[0])
    b = load_json(args.compare[1])

    def keyed(d):
        # FName pool unresolved in all cycle3 runs (names null) -> key by
        # class_ptr so the comparison still says something true.
        out = {}
        for r in (d.get("live_census") or {}).get("top_classes") or []:
            k = r.get("name") or r.get("class_ptr")
            if k:
                out[k] = r.get("instances")
        return out

    ta = keyed(a)
    tb = keyed(b)
    cov = {
        "baseline": args.compare[0],
        "mission": args.compare[1],
        "only_in_top30_mission": sorted(set(tb) - set(ta)),
        "only_in_top30_baseline": sorted(set(ta) - set(tb)),
        "both_top30": sorted(set(ta) & set(tb)),
        "baseline_total": (a.get("live_census") or {}).get("total_objects"),
        "mission_total": (b.get("live_census") or {}).get("total_objects"),
        "baseline_worlds": (a.get("live_census") or {}).get("world_class_instances"),
        "mission_worlds": (b.get("live_census") or {}).get("world_class_instances"),
        "note": "top30-name comparison only; full per-class tables in re_*.json",
    }
    dest = Path(args.out)
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(json.dumps(cov, indent=1))
    print(f"wrote {dest}: mission-only top30 = {cov['only_in_top30_mission']}")
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--label")
    ap.add_argument("--outdir", default="/tmp/opencode/huntE")
    ap.add_argument("--census")
    ap.add_argument("--gucensus")
    ap.add_argument("--series")
    ap.add_argument("--enum")
    ap.add_argument("--compare", nargs=2, metavar=("BASE", "MISSION"))
    ap.add_argument("--out")
    args = ap.parse_args()
    if args.compare:
        return compare(args)
    return convert(args)


if __name__ == "__main__":
    raise SystemExit(main())
