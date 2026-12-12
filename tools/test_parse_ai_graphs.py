#!/usr/bin/env python3
"""Tests for tools/parse_ai_graphs.py (dump2 AI/anim graph producer wiring).

Run with: ``python3 -m pytest tools/test_parse_ai_graphs.py -q``

Pins, against the live extraction (RE-5 Top-1: the producer now scans
``extracted/json`` directly -- the dump2 scan is inlined, so there is
no ``/tmp`` dependency; ``--src`` remains a legacy override for the
drift-refusal tests below):

* counts 1 BT / 1 BB / 11 EQS / 50 ABP (fail-closed on drift),
* every BB key carries a type and an ``instance_synced`` flag,
* every EQS has >= 1 option, enriched from the raw extracted entries
  (generator class + Distance band params for the ranged query),
* BT_WaitInfinite root selector -> BTTask_Wait with authored WaitTime 0.1,
* missing/malformed/short-count sources REFUSE (SystemExit), never
  silently emit empty output,
* the direct scan is byte-equal to the dump2 standalone extraction
  (``tools/re/offline_dump/dump2/extract_ai_graphs.py`` output),
* the port-consumption join lists the constants the port already spends
  on EQS-shaped questions (C7 handoff rows), each verified against the
  live source line it cites.
"""

from __future__ import annotations

import importlib.util
import json
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_ai_graphs.py"
# Legacy dump2 extraction output, kept only as the byte-equality oracle
# for the inlined direct scan below; the producer no longer needs it.
REAL_SRC = Path("/tmp/opencode/dump2/static_extract/ai_graphs.json")


def load_producer():
    spec = importlib.util.spec_from_file_location("parse_ai_graphs_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


@pytest.fixture(scope="module")
def built():
    mod = load_producer()
    # RE-5: build straight from extracted/json (no /tmp source needed).
    return mod, mod.build(ROOT)


def test_counts_exactly_1_1_11_50(built):
    _, out = built
    assert out["source"]["counts"] == {
        "behavior_trees": 1,
        "blackboards": 1,
        "env_queries": 11,
        "anim_blueprints": 50,
    }
    assert out["validation"]["counts_ok"] is True
    assert out["source"]["errors_counted"] == 0


def test_bb_keys_typed_and_synced_flagged(built):
    _, out = built
    bb = out["blackboards"]["AI/Blackboards/BB_NPC_Base.json"]
    assert bb["name"] == "BB_NPC_Base"
    assert len(bb["keys"]) == 40
    for key in bb["keys"]:
        assert key["name"], key
        assert key["type"], key
        assert isinstance(key["instance_synced"], bool), key
    # Dump2 truth at bed8e3a4: no BB_NPC_Base key is instance-synced.
    assert [k["name"] for k in bb["keys"] if k["instance_synced"]] == []
    assert out["validation"]["all_bb_keys_typed"] is True


def test_every_eqs_has_at_least_one_option(built):
    _, out = built
    assert len(out["env_queries"]) == 11
    for rel, query in out["env_queries"].items():
        assert len(query["options"]) >= 1, rel
        assert query["query_name"], rel
    assert out["validation"]["all_eqs_have_options"] is True


def test_ranged_attack_eqs_distance_band_and_trace(built):
    _, out = built
    query = out["env_queries"][
        "AI/EQS/EnvironmentQuery/EQS_FindRangedAttackLocation.json"
    ]
    (option,) = query["options"]
    assert option["generator"]["class"] == "EnvQueryGenerator_SimpleGrid"
    by_class = {t["class"]: t for t in option["tests"]}
    dist = by_class["EnvQueryTest_Distance"]
    assert dist["params"]["FloatValueMin"] == 200.0
    assert dist["params"]["FloatValueMax"] == 1000.0
    trace = by_class["EnvQueryTest_Trace"]
    assert trace["params"]["BoolValue"] is False


def test_bt_wait_infinite_root_selector_wait_task(built):
    _, out = built
    bt = out["behavior_trees"]["AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.json"]
    assert bt["name"] == "BT_WaitInfinite"
    assert bt["blackboard"] == "BB_NPC_Base"
    assert bt["root"]["class"] == "BTComposite_Selector"
    (child,) = bt["root"]["children"]
    assert child["decorators"] == []
    assert child["task"]["class"] == "BTTask_Wait"
    assert child["task"]["params"]["WaitTime"] == 0.1


def test_handoff_rows_name_invented_constants_with_live_lines(built):
    _, out = built
    rows = {r["symbol"]: r for r in out["port_join"]["handoff_rows"]}
    wander = rows["WANDER_RADIUS_M"]
    assert wander["file"] == "game/src/ai/civilian_npc.gd"
    assert wander["kind"] == "invented"
    assert wander["substitutes_for"] == "EQS_FindCivilianCowerPoint"
    assert wander["verified"] is True
    line = (ROOT / wander["file"]).read_text().splitlines()[wander["line"] - 1]
    assert "WANDER_RADIUS_M" in line
    inv = rows["investigation_point"]
    assert inv["file"] == "game/src/ai/hearing_data.gd"
    assert inv["kind"] == "invented_selection"
    assert inv["substitutes_for"] == "EQS_FindInitialInvestigationLocation"
    assert inv["verified"] is True
    band = rows["EQS_MIN_RANGE_M"]
    assert band["file"] == "game/src/ai/ranged_attack.gd"
    assert band["kind"] == "authored_value_transcribed"
    assert band["substitutes_for"] == "EQS_FindRangedAttackLocation"
    assert band["verified"] is True


def test_blackboard_join_covers_all_40_keys(built):
    _, out = built
    join = out["port_join"]
    referenced = join["blackboard_key_refs"]
    unreferenced = join["blackboard_keys_unreferenced"]
    assert len(referenced) + len(unreferenced) == 40
    assert not (set(referenced) & set(unreferenced))


def test_missing_source_refuses(tmp_path):
    mod = load_producer()
    with pytest.raises(SystemExit):
        mod.build(ROOT, tmp_path / "does-not-exist.json")
    # Direct scan of a tree without extracted/json refuses too.
    with pytest.raises(SystemExit):
        mod.build(tmp_path)


def test_malformed_source_refuses(tmp_path):
    mod = load_producer()
    bad = tmp_path / "bad.json"
    bad.write_text("{not json")
    with pytest.raises(SystemExit):
        mod.build(ROOT, bad)
    wrong = tmp_path / "wrong.json"
    wrong.write_text(json.dumps({"schema": "tat2.other/9"}))
    with pytest.raises(SystemExit):
        mod.build(ROOT, wrong)


def test_count_drift_refuses(tmp_path):
    if not REAL_SRC.exists():
        pytest.skip(f"dump2 source missing: {REAL_SRC}")
    mod = load_producer()
    data = json.loads(REAL_SRC.read_text())
    data["counts"]["env_queries"] = 10
    shrunk = tmp_path / "ai_graphs.json"
    shrunk.write_text(json.dumps(data))
    with pytest.raises(SystemExit):
        mod.build(ROOT, shrunk)


def test_untyped_bb_key_refuses(tmp_path):
    if not REAL_SRC.exists():
        pytest.skip(f"dump2 source missing: {REAL_SRC}")
    mod = load_producer()
    data = json.loads(REAL_SRC.read_text())
    first = next(iter(data["blackboards"].values()))
    first["keys"][0]["type"] = None
    shrunk = tmp_path / "ai_graphs.json"
    shrunk.write_text(json.dumps(data))
    with pytest.raises(SystemExit):
        mod.build(ROOT, shrunk)


def test_direct_scan_matches_dump2_extraction(built):
    """RE-5: the inlined scan must reproduce the dump2 standalone output."""
    if not REAL_SRC.exists():
        pytest.skip(f"dump2 oracle missing: {REAL_SRC}")
    mod, out = built
    scan = mod.scan_dump2(ROOT)
    oracle = json.loads(REAL_SRC.read_text())
    assert scan == oracle
    # And the payload built from the scan equals the legacy --src build.
    assert out == mod.build(ROOT, REAL_SRC)


def test_cli_writes_generated_output(tmp_path):
    mod = load_producer()
    dest = tmp_path / "ai" / "ai_graphs.json"
    # No --src: the default path scans extracted/json directly (RE-5).
    rc = mod.main(["--repo", str(ROOT), "--out", str(dest)])
    assert rc == 0
    out = json.loads(dest.read_text())
    assert out["schema"] == "tat2.ai_graphs/1"
    assert out["validation"]["counts_ok"] is True
    # --check passes against the fresh output and refuses on drift.
    assert mod.main(["--repo", str(ROOT), "--out", str(dest), "--check"]) == 0
    dest.write_text("{}")
    assert mod.main(["--repo", str(ROOT), "--out", str(dest), "--check"]) == 1


if __name__ == "__main__":
    raise SystemExit(pytest.main([__file__, "-q"]))
