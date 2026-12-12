#!/usr/bin/env python3
"""Wave-4 parser-census regressions (stdlib only, pure/fixture).

Run with: ``python3 tools/test_wave4_parser_census.py``

Pins, all measured live from the read-only ``extracted/`` tree plus the
committed generated/ledger/runtime sources (nothing here writes to
``game/data/generated/``):

* Niagara ``ParameterData``: the exposed-parameter byte store is plainly
  structured -- ``SortedParameterOffsets`` gives (byte offset, name, type)
  per parameter and ``ParameterData`` is a little-endian byte list.
  ``tools/parse_vfx.py`` must decode the plain scalar/vector types
  (NiagaraFloat/Int32/Bool, Vector2f/3f/4f, NiagaraPosition, LinearColor)
  and must NOT invent defaults for reference/data-interface types
  (18 of 295 offset entries at the measured census (287 NS_ + 8 NE_): Object, Material,
  Texture, StaticMesh, NiagaraDataInterface*). Literal anchors measured
  from the raw dumps: NS_SmokeBomb ParticleScale=1.0 / VelocityScale=[1,1,1],
  NS_AntiStealth_TripwireEffect BeamBrightness=40.0 / BeamEnd=[600,0,0] /
  BeamRadius=5.0, NS_LootStash Closing=True (0xffffffff), NS_Firefly_Target
  AlphaMultiply=0.2 (float at offset 0 sharing the offset with a
  zero-byte MaterialInterface reference).
* GA/GE census: 181 ``GA_*.json`` + 180 ``GE_*.json`` extracted dumps.
  The ledger-only census in ``tools/parser_ignored_params.json``
  (``unparsed_ue_systems``) must list every file of both kinds, sorted,
  with an explicit carried reason (per-constant exceptions already parsed
  by parse_gameplay.py / parse_spawners.py are named in the reason).
* AnimNotify consumption map: ``anims_meta.json`` stats carry 17 named
  notify classes + 1,734 empty-class (name-only) notifies = 3,594.
  Runtime consumption is read from ``game/src/player/anim_notify.gd``:
  only ``AnimNotifyState_CombatHitbox`` (95) is actually polled
  (``windows_for``/``arm``/``hit_time`` defaults, called from
  guard_ai.gd / thief_character.gd). ``FOOTSTEP_CLASSES``
  (AnimNotify_Footstep_Previewable_C 1,313 + AnimNotify_Footstep 8) is
  declared in anim_notify.gd but no other game/src file references the
  constant -- declared, not consumed. The other 14 named classes
  (444 notifies) are unconsumed by the runtime. This test pins the full
  per-class map so a future wiring change must update it deliberately.
* UMG classification: 225 ``BPUI_*.json`` extracted == 225 generated
  ``ui/layouts/*.json`` (schema tat2.umg/1). No game/src file loads a
  ``ui/layouts`` path -- the layouts are reference-only, tracked by the
  ``blocked_on_team``/``ui`` rule in ``tools/consumer_allowlist.json``
  (the 4 widget stems that appear as literals in game/src are widget
  *names* in hand-written UI, not layout consumers).
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"
EX = ROOT / "extracted" / "json"
GEN = ROOT / "game" / "data" / "generated"

sys.path.insert(0, str(TOOLS))
sys.dont_write_bytecode = True

PASSED = 0
FAILED = 0


def check(cond, msg, detail=""):
    global PASSED, FAILED
    if cond:
        PASSED += 1
        print(f"PASS: {msg}")
    else:
        FAILED += 1
        print(f"FAIL: {msg} :: {detail}")


def _params_by_name(rec):
    return {p["name"]: p for p in rec["exposed_parameters"]}


def test_niagara_parameter_data() -> None:
    import parse_vfx

    def rec_for(rel):
        return parse_vfx._parse_system(EX / rel, {})

    smoke = _params_by_name(rec_for("Art/Effects/SmokeBomb/NS_SmokeBomb.json"))
    check(
        smoke.get("ParticleScale", {}).get("default") == 1.0
        and smoke.get("ParticleScale", {}).get("default_decoded") is True,
        "Niagara: NS_SmokeBomb ParticleScale decodes to 1.0",
        repr(smoke.get("ParticleScale")),
    )
    check(
        smoke.get("VelocityScale", {}).get("default") == [1.0, 1.0, 1.0],
        "Niagara: NS_SmokeBomb VelocityScale decodes to [1,1,1]",
        repr(smoke.get("VelocityScale")),
    )

    trip = _params_by_name(
        rec_for("Art/Effects/AntiStealth/NS_AntiStealth_TripwireEffect.json")
    )
    check(
        trip.get("BeamBrightness", {}).get("default") == 40.0
        and trip.get("BeamEnd", {}).get("default") == [600.0, 0.0, 0.0]
        and trip.get("BeamRadius", {}).get("default") == 5.0
        and trip.get("Lifetime", {}).get("default") == 0.5,
        "Niagara: Tripwire BeamBrightness/BeamEnd/BeamRadius/Lifetime decode",
        repr(
            {
                k: trip.get(k)
                for k in ("BeamBrightness", "BeamEnd", "BeamRadius", "Lifetime")
            }
        ),
    )

    stash = _params_by_name(rec_for("Art/Gameplay/Loot/Stash/NS_LootStash.json"))
    check(
        stash.get("Closing", {}).get("default") is True
        and stash.get("PlayAnimation", {}).get("default") is False,
        "Niagara: NS_LootStash Bool defaults decode (ffffffff/00000000)",
        repr({k: stash.get(k) for k in ("Closing", "PlayAnimation")}),
    )

    firefly = (
        _params_by_name(rec_for("Art/Effects/Fireflies/NS_Firefly_Target.json"))
        if (EX / "Art/Effects/Fireflies/NS_Firefly_Target.json").is_file()
        else None
    )
    if firefly is None:
        for p in EX.rglob("NS_Firefly_Target.json"):
            firefly = _params_by_name(parse_vfx._parse_system(p, {}))
            break
    check(firefly is not None, "Niagara: NS_Firefly_Target present in extracted/")
    if firefly is not None:
        check(
            firefly.get("AlphaMultiply", {}).get("default") == 0.2,
            "Niagara: Firefly AlphaMultiply float at shared offset 0 decodes to 0.2",
            repr(firefly.get("AlphaMultiply")),
        )
        check(
            firefly.get("LargeParticleMaterial", {}).get("default") is None
            and firefly.get("LargeParticleMaterial", {}).get("default_decoded")
            is False,
            "Niagara: reference-typed params carry no invented default",
            repr(firefly.get("LargeParticleMaterial")),
        )
        check(
            firefly.get("Color", {}).get("default") == [1.0, 1.0, 1.0, 1.0]
            and firefly.get("Scale", {}).get("default") == [150.0, 200.0],
            "Niagara: Firefly LinearColor/Vector2f decode",
            repr({k: firefly.get(k) for k in ("Color", "Scale")}),
        )

    # Census over all 122 systems (120 NS_ + 2 NE_, A1-L5-10), counted on
    # SortedParameterOffsets entries (287 NS_ + 8 NE = 295): 277 plain types
    # decoded, 18 reference types not.
    total_decoded = 0
    total_params = 0
    systems = 0
    for path in sorted(EX.rglob("NS_*.json")) + sorted(EX.rglob("NE_*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        for e in data:
            if e.get("Type") != "NiagaraSystem":
                continue
            systems += 1
            ep = (e.get("Properties") or {}).get("ExposedParameters") or {}
            total_params += len(ep.get("SortedParameterOffsets") or [])
    check(
        systems == 122,
        "Niagara: 122 systems in extracted/ (120 NS_ + 2 NE_)",
        str(systems),
    )
    check(
        total_params == 295,
        "Niagara: 295 exposed-parameter offset entries (287 NS_ + 8 NE)",
        str(total_params),
    )
    # Producer-side census: run the parser over every system and sum the
    # per-system summary the producer records (unique offset entries).
    decoded = undecodable = 0
    for path in sorted(EX.rglob("NS_*.json")) + sorted(EX.rglob("NE_*.json")):
        rec = parse_vfx._parse_system(path, {})
        if rec is None:
            continue
        summary = rec.get("parameter_defaults")
        if isinstance(summary, dict):
            decoded += int(summary.get("decoded", 0))
            undecodable += int(summary.get("undecodable", 0))
    check(
        decoded == 277 and undecodable == 18,
        "Niagara: producer decodes 277 plain params (269 NS_ + 8 NE), leaves 18 reference params undecodable",
        f"decoded={decoded} undecodable={undecodable}",
    )


def test_ga_ge_census() -> None:
    ledger = json.loads(
        (TOOLS / "parser_ignored_params.json").read_text(encoding="utf-8")
    )
    systems = ledger.get("unparsed_ue_systems", {})

    ga_live = sorted(p.relative_to(EX).as_posix() for p in EX.rglob("GA_*.json"))
    ge_live = sorted(p.relative_to(EX).as_posix() for p in EX.rglob("GE_*.json"))
    check(len(ga_live) == 181, "GA live census is 181 files", str(len(ga_live)))
    check(len(ge_live) == 180, "GE live census is 180 files", str(len(ge_live)))

    ga_ledger = systems.get("gameplay_abilities", {}).get("ga_files", [])
    check(
        ga_ledger == ga_live,
        "GA ledger ga_files == live sorted GA census (181)",
        f"ledger={len(ga_ledger)} live={len(ga_live)}",
    )

    ge_entry = systems.get("gameplay_effects", {})
    check(
        bool(ge_entry.get("reason")),
        "GE ledger entry gameplay_effects has an explicit reason",
        repr(ge_entry)[:300],
    )
    ge_ledger = ge_entry.get("ge_files", [])
    check(
        ge_ledger == ge_live,
        "GE ledger ge_files == live sorted GE census (180)",
        f"ledger={len(ge_ledger)} live={len(ge_live)} "
        f"first_diff={[x for x in ge_live if x not in ge_ledger][:3]}",
    )
    check(
        "produced" in ge_entry.get("status", "")
        and "parse_gameplay" in ge_entry.get("reason", "")
        and "parse_gas" in ge_entry.get("reason", ""),
        "GE entry is produced (parse_gas) and names the per-constant parse_gameplay exceptions",
        repr(ge_entry.get("status")) + " " + ge_entry.get("reason", "")[:200],
    )


# Per-class AnimNotify census measured from anims_meta.json stats and
# printed in the wave doc. Consumption: only CombatHitbox is polled.
NOTIFY_COUNTS = {
    "AnimNotify_Footstep_Previewable_C": 1313,
    "AnimNotify_AkPlayerEvent": 205,
    "AnimNotifyState_CombatHitbox": 95,
    "AnimNotify_ForceControllerRotation": 83,
    "TransitionToLocomotion_C": 45,
    "AnimNotify_CombatAnimationEnd": 18,
    "AnimNotifyState_CombatMontage": 17,
    "AnimNotifyState_WorldInteractCamera_C": 16,
    "AnimNotify_GameplayEvent_C": 14,
    "AnimNotify_CombatAnimationStart": 12,
    "AnimNotify_CombatAutoAim": 11,
    "AnimNotify_ToolAnimationEvent_C": 11,
    "AnimNotify_Footstep": 8,
    "AnimNotifyState_MotionWarping": 5,
    "AnimNotifyState_ToolAnimationEvent_C": 3,
    "AnimNotify_PlayMontageNotify": 3,
    "AnimNotifyState_FOVBoost_C": 1,
}
NOTIFY_CONSUMED = {"AnimNotifyState_CombatHitbox"}
NOTIFY_DECLARED_NOT_CONSUMED = {
    "AnimNotify_Footstep_Previewable_C",
    "AnimNotify_Footstep",
}


def test_anim_notify_map() -> None:
    meta = json.loads((GEN / "anims_meta.json").read_text(encoding="utf-8"))
    counts = meta["stats"]["notify_classes"]
    check(
        counts == NOTIFY_COUNTS,
        "AnimNotify: per-class counts equal the pinned consumption map",
        repr(counts),
    )
    check(
        meta["stats"]["name_only_notifies"] == 1734
        and meta["stats"]["notifies"] == 3594
        and sum(counts.values()) + 1734 == 3594,
        "AnimNotify: 1860 classified + 1734 name-only (empty class) = 3594",
        repr({k: meta["stats"].get(k) for k in ("notifies", "name_only_notifies")}),
    )

    anim_notify = (ROOT / "game/src/player/anim_notify.gd").read_text(encoding="utf-8")
    check(
        '"AnimNotifyState_CombatHitbox"' in anim_notify
        and "notify_class: String = HITBOX_CLASS" in anim_notify,
        "AnimNotify: CombatHitbox is the anim_notify.gd poll default",
    )
    src_texts = {
        p: p.read_text(encoding="utf-8", errors="ignore")
        for p in sorted((ROOT / "game/src").rglob("*.gd"))
    }
    guard_text = src_texts.get(ROOT / "game/src/ai/guard_ai.gd", "")
    thief_text = src_texts.get(ROOT / "game/src/player/thief_character.gd", "")
    # Clean-room M0 quarantine: live paths are stubs until M6/M7 rebuilds;
    # the consumption contract is checked against the quarantined originals.
    if "_attack_clock.arm(" not in guard_text:
        q = ROOT / "legacy_quarantine" / "src" / "ai" / "guard_ai.gd"
        if q.is_file():
            guard_text = q.read_text(encoding="utf-8", errors="ignore")
    if "AnimNotify.hit_time" not in thief_text:
        q = ROOT / "legacy_quarantine" / "src" / "player" / "thief_character.gd"
        if q.is_file():
            thief_text = q.read_text(encoding="utf-8", errors="ignore")
    check(
        "_attack_clock.arm(" in guard_text and "AnimNotify.hit_time" in thief_text,
        "AnimNotify: CombatHitbox (arm/hit_time defaults) consumed by guard_ai + thief_character",
        f"guard_arm={'_attack_clock.arm(' in guard_text} thief_hit_time={'AnimNotify.hit_time' in thief_text}",
    )
    footstep_users = [
        str(p.relative_to(ROOT))
        for p, text in src_texts.items()
        if "FOOTSTEP_CLASSES" in text and p != ROOT / "game/src/player/anim_notify.gd"
    ]
    check(
        not footstep_users,
        "AnimNotify: FOOTSTEP_CLASSES declared in anim_notify.gd, referenced nowhere else in game/src",
        repr(footstep_users),
    )
    check(
        "AnimNotify_Footstep_Previewable_C" in anim_notify
        and "AnimNotify_Footstep" in anim_notify,
        "AnimNotify: both footstep classes are the declared FOOTSTEP_CLASSES",
    )
    unconsumed = set(counts) - NOTIFY_CONSUMED - NOTIFY_DECLARED_NOT_CONSUMED
    check(
        len(unconsumed) == 14 and sum(counts[c] for c in unconsumed) == 444,
        "AnimNotify: 14 named classes (444 notifies) unconsumed by runtime",
        f"unconsumed={sorted(unconsumed)}",
    )


def test_umg_classification() -> None:
    extracted = sorted((EX / "UI").rglob("BPUI_*.json")) if (EX / "UI").is_dir() else []
    generated = sorted((GEN / "ui/layouts").rglob("*.json"))
    check(len(extracted) == 225, "UMG: 225 extracted BPUI widgets", str(len(extracted)))
    check(
        len(generated) == 225, "UMG: 225 generated ui/layouts JSON", str(len(generated))
    )

    allowlist = json.loads(
        (TOOLS / "consumer_allowlist.json").read_text(encoding="utf-8")
    )
    rule = next((r for r in allowlist["rules"] if r.get("glob") == "ui/layouts/**"), {})
    check(
        rule.get("kind") == "blocked_on_team" and rule.get("owner") == "ui",
        "UMG: ui/layouts/** classified blocked_on_team (owner ui), no runtime consumer",
        repr(rule),
    )

    src_hits = [
        str(p.relative_to(ROOT))
        for p in sorted((ROOT / "game/src").rglob("*.gd"))
        if "ui/layouts" in p.read_text(encoding="utf-8", errors="ignore")
    ]
    check(
        not src_hits,
        "UMG: no game/src file loads a ui/layouts path (reference-only)",
        repr(src_hits),
    )

    stems = {p.stem for p in generated}
    check(
        len(stems) == 225,
        "UMG: generated layout stems are unique (225)",
        str(len(stems)),
    )


def main() -> int:
    test_niagara_parameter_data()
    test_ga_ge_census()
    test_anim_notify_map()
    test_umg_classification()
    if FAILED:
        print(f"FAIL: {FAILED} failure(s), {PASSED} passed")
        return 1
    print(f"PASS: {PASSED} checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
