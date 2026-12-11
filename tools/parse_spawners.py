#!/usr/bin/env python3
"""
Parse the four map-spawner buckets plus their referenced pickup/civilian
Blueprint JSON into game/data/generated/gameplay/spawners.json.

Buckets (extracted/json/Missions/Spawners/Buckets/):
  DA_SpawnBucket_Bottles      -> throwable distraction bottles
  DA_SpawnBucket_AmmoRefill   -> ammo/tool refill pickup
  DA_SpawnBucket_Health       -> health refill pickup
  DA_SpawnBucket_Civilians    -> civilian generator variants

Resolved meshes are existence-checked against game/assets/ue/Content/*.glb.
Values that only exist in cooked Blueprint graphs (ammo refill amount,
civilian walk speed) are NOT invented here; they are documented approximations
in docs/reports/spawners.md and implemented as clearly-labelled constants in
the GDScript side. The health-heal fraction, bottle throw speed and bottle
impact noise below ARE authored and parsed from the shipped JSON (see the
``authored`` block): GE_HealthPickup 0.33 x HealthMax, GA_HoldThrowable
MaxSpeed 2300 cm/s = 23.0 m/s, and the AI.Stim.Hearing.ProjectileImpact
DT_HearingStimProperties MaxRange 1500 cm = 15.0 m.
"""

import json
from pathlib import Path

import producer_cli

ROOT = Path(__file__).resolve().parent.parent
EX = ROOT / "extracted" / "json"
OUT = ROOT / "game" / "data" / "generated" / "gameplay" / "spawners.json"
ASSETS = ROOT / "game" / "assets" / "ue" / "Content"

BUCKET_DIR = EX / "Missions" / "Spawners" / "Buckets"

# Authored value sources (H-H25). All paths are relative to extracted/json.
GE_HEALTH = "Gameplay/Combat/Common/GE_HealthPickup.json"
GA_THROW = "Gameplay/Interactables/Throwables/Ability/GA_HoldThrowable.json"
BP_THROWABLE_BASE = (
    "Gameplay/Interactables/Throwables/Base/BP_Throwable_Base_Projectile.json"
)
DT_HEARING_STIM = "AI/Data/DT_HearingStimProperties.json"

# Expected authored constants (asserted, not defaulted: a mismatch fails
# closed so a re-export that changes the authored tuning cannot drift by).
EXPECTED_HEAL_FRACTION = 0.33
EXPECTED_HEAL_BASIS = "HealthMax"
EXPECTED_THROW_SPEED_M_S = 23.0
EXPECTED_THROW_MAX_SPEED_CM_S = 2300.0
EXPECTED_IMPACT_STIM_TAG = "AI.Stim.Hearing.ProjectileImpact"
EXPECTED_IMPACT_NOISE_M = 15.0
EXPECTED_IMPACT_MAX_RANGE_CM = 1500.0
CM_PER_M = 100.0


class AuthoredGap(SystemExit):
    """Fail-closed abort when an authored source is missing or changed shape."""


def _read_json(rel: str):
    path = EX / rel
    if not path.is_file():
        raise AuthoredGap(f"missing authored source: {rel}")
    try:
        return load_json(path)
    except Exception as e:  # noqa: BLE001 - fail closed with the path
        raise AuthoredGap(f"unparseable authored source {rel}: {e}")


def _walk_find(node, key: str) -> list:
    """All values stored under ``key`` anywhere in a nested JSON structure."""
    found: list = []

    def walk(v):
        if isinstance(v, dict):
            for k, vv in v.items():
                if k == key:
                    found.append(vv)
                walk(vv)
        elif isinstance(v, list):
            for vv in v:
                walk(vv)

    walk(node)
    return found


def authored_heal() -> dict:
    """Health-pickup heal amount from GE_HealthPickup (0.33 x HealthMax)."""
    data = _read_json(GE_HEALTH)
    coeffs = _walk_find(data, "AttributeBasedMagnitude")
    if len(coeffs) != 1 or not isinstance(coeffs[0], dict):
        raise AuthoredGap(
            f"{GE_HEALTH}: expected exactly one AttributeBasedMagnitude, "
            f"found {len(coeffs)}"
        )
    mag = coeffs[0]
    coeff = (mag.get("Coefficient") or {}).get("Value")
    backing = ((mag.get("BackingAttribute") or {}).get("AttributeToCapture") or {}).get(
        "AttributeName"
    )
    if coeff != EXPECTED_HEAL_FRACTION or backing != EXPECTED_HEAL_BASIS:
        raise AuthoredGap(
            f"{GE_HEALTH}: expected Coefficient {EXPECTED_HEAL_FRACTION} x "
            f"{EXPECTED_HEAL_BASIS}, found {coeff!r} x {backing!r}"
        )
    return {
        "heal_fraction": EXPECTED_HEAL_FRACTION,
        "heal_basis_attribute": EXPECTED_HEAL_BASIS,
        "source": f"extracted/json/{GE_HEALTH} "
        "(AttributeBasedMagnitude.Coefficient x BackingAttribute)",
    }


def authored_throw_speed() -> dict:
    """Bottle throw speed from GA_HoldThrowable MaxSpeed (2300 cm/s = 23 m/s)."""
    data = _read_json(GA_THROW)
    speeds = [
        v
        for v in _walk_find(data, "MaxSpeed")
        if isinstance(v, (int, float)) and not isinstance(v, bool)
    ]
    if len(speeds) != 1 or float(speeds[0]) != EXPECTED_THROW_MAX_SPEED_CM_S:
        raise AuthoredGap(
            f"{GA_THROW}: expected exactly one MaxSpeed "
            f"{EXPECTED_THROW_MAX_SPEED_CM_S}, found {speeds!r}"
        )
    return {
        "throw_speed_m_s": EXPECTED_THROW_SPEED_M_S,
        "throw_max_speed_cm_s": EXPECTED_THROW_MAX_SPEED_CM_S,
        "source": f"extracted/json/{GA_THROW} (MaxSpeed)",
    }


def authored_impact_noise() -> dict:
    """Bottle impact noise radius from the projectile stim tag.

    BP_Throwable_Base_Projectile serializes ``StimGameplayTag =
    AI.Stim.Hearing.ProjectileImpact``; DT_HearingStimProperties authors that
    row with MaxRange 1500 cm = 15.0 m.
    """
    bp = _read_json(BP_THROWABLE_BASE)
    tags = _walk_find(bp, "StimGameplayTag")
    stim_tags = sorted(
        {
            str(t.get("TagName", ""))
            for t in tags
            if isinstance(t, dict) and str(t.get("TagName", ""))
        }
    )
    if EXPECTED_IMPACT_STIM_TAG not in stim_tags:
        raise AuthoredGap(
            f"{BP_THROWABLE_BASE}: expected stim tag {EXPECTED_IMPACT_STIM_TAG}, "
            f"found {stim_tags!r}"
        )
    table = _read_json(DT_HEARING_STIM)
    rows: dict = {}
    for entry in table if isinstance(table, list) else []:
        if isinstance(entry, dict) and entry.get("Name") == "DT_HearingStimProperties":
            rows = entry.get("Rows") or {}
    row = rows.get("ProjectileImpact")
    if not isinstance(row, dict):
        raise AuthoredGap(
            f"{DT_HEARING_STIM}: ProjectileImpact row missing "
            f"(keys: {sorted(rows)[:5]!r}...)"
        )
    row_tag = str((row.get("Tag") or {}).get("TagName", ""))
    max_range = row.get("MaxRange")
    if row_tag != EXPECTED_IMPACT_STIM_TAG or max_range != EXPECTED_IMPACT_MAX_RANGE_CM:
        raise AuthoredGap(
            f"{DT_HEARING_STIM} ProjectileImpact: expected tag "
            f"{EXPECTED_IMPACT_STIM_TAG} MaxRange {EXPECTED_IMPACT_MAX_RANGE_CM}, "
            f"found {row_tag!r} {max_range!r}"
        )
    return {
        "impact_noise_m": EXPECTED_IMPACT_NOISE_M,
        "impact_noise_max_range_cm": EXPECTED_IMPACT_MAX_RANGE_CM,
        "stim_tag": EXPECTED_IMPACT_STIM_TAG,
        "source": (
            f"extracted/json/{BP_THROWABLE_BASE} (StimGameplayTag) + "
            f"extracted/json/{DT_HEARING_STIM} (ProjectileImpact.MaxRange)"
        ),
    }


# Bucket asset -> gameplay kind.
BUCKET_KIND = {
    "DA_SpawnBucket_Bottles": "throwable",
    "DA_SpawnBucket_AmmoRefill": "ammo",
    "DA_SpawnBucket_Health": "health",
    "DA_SpawnBucket_Civilians": "civilian",
}


def load_json(path: Path):
    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)


def find_bp_file(asset_path_name: str) -> Path | None:
    """'/Game/Gameplay/.../BP_Foo.BP_Foo_C' -> extracted/json/.../BP_Foo.json.

    Fail-closed on ambiguity (#134): 91 colliding stems exist tree-wide, so a
    bare sorted()[0] can resolve to the wrong package. A candidate whose path
    under extracted/json mirrors the authored package path wins outright;
    otherwise multiple candidates raise SystemExit instead of guessing.
    """
    pkg = asset_path_name.split(".")[0]
    if pkg.startswith("/Game/"):
        pkg = pkg[len("/Game/") :]
    stem = pkg.split("/")[-1]
    matches = sorted((EX).rglob(stem + ".json"))
    if not matches:
        return None
    if len(matches) == 1:
        return matches[0]
    want = pkg + ".json"
    exact = [m for m in matches if m.relative_to(EX).as_posix() == want]
    if len(exact) == 1:
        return exact[0]
    raise SystemExit(
        f"ambiguous BP stem {stem!r} for {asset_path_name!r}: "
        + ", ".join(str(m.relative_to(EX)) for m in matches)
    )


def static_meshes_in(bp_data) -> list[str]:
    """All StaticMesh asset paths referenced by a Blueprint JSON (deduped)."""
    out: list[str] = []

    def walk(v):
        if isinstance(v, dict):
            sm = v.get("StaticMesh")
            if isinstance(sm, dict) and isinstance(sm.get("ObjectPath"), str):
                out.append(sm["ObjectPath"])
            for vv in v.values():
                walk(vv)
        elif isinstance(v, list):
            for vv in v:
                walk(vv)

    walk(bp_data)
    seen: set[str] = set()
    uniq: list[str] = []
    for p in out:
        name = p.split("'")[-2] if "'" in p else p
        if name not in seen:
            seen.add(name)
            uniq.append(p)
    return uniq


def skeletal_meshes_in(bp_data) -> list[str]:
    out: list[str] = []

    def walk(v):
        if isinstance(v, dict):
            for k, vv in v.items():
                if (
                    k == "ObjectName"
                    and isinstance(vv, str)
                    and vv.startswith("SkeletalMesh'")
                ):
                    out.append(vv)
                else:
                    walk(vv)
        elif isinstance(v, list):
            for vv in v:
                walk(vv)

    walk(bp_data)
    seen: set[str] = set()
    uniq: list[str] = []
    for p in out:
        if p not in seen:
            seen.add(p)
            uniq.append(p)
    return uniq


def ue_pkg_to_res(asset_object_path: str) -> tuple[str, bool]:
    """'/Game/Art/.../SM_Foo.N' -> ('res://assets/ue/Content/Art/.../SM_Foo.glb', exists)."""
    inner = (
        asset_object_path.split("'")[1]
        if "'" in asset_object_path
        else asset_object_path
    )
    pkg = inner.split(".")[0]
    if pkg.startswith("/Game/"):
        pkg = pkg[len("/Game/") :]
    res = f"res://assets/ue/Content/{pkg}.glb"
    rel = res[len("res://") :]
    # res:// maps to game/ for assets under game/.
    disk = ROOT / "game" / rel
    return res, disk.is_file()


def hidden_static_meshes(bp_data) -> set[str]:
    """StaticMesh paths on components explicitly authored bVisible=false.

    The ammo pickup carries two hidden briefcase dressing meshes plus the
    visible SM_Toolbox interact mesh; the briefcases must not win the
    "first mesh" heuristic below.
    """
    hidden: set[str] = set()

    def walk(v):
        if isinstance(v, dict):
            if v.get("Type") == "StaticMeshComponent":
                props = v.get("Properties", {})
                if isinstance(props, dict) and props.get("bVisible") is False:
                    sm = props.get("StaticMesh")
                    if isinstance(sm, dict) and isinstance(sm.get("ObjectPath"), str):
                        hidden.add(sm["ObjectPath"])
            for vv in v.values():
                walk(vv)
        elif isinstance(v, list):
            for vv in v:
                walk(vv)

    walk(bp_data)
    return hidden


# Representative civilian body/head per generator class. The generator
# Blueprints reference several outfit/head variants each; these are the
# documented canonical pairs (present in each file's referenced set).
CIVILIAN_PREFERRED = {
    "BP_CivilianGeneratorMale_LowerClass1_C": (
        "SK_CivMale_Common_01",
        "SK_CivMale_Head_Adam_Fade01",
    ),
    "BP_CivilianGeneratorMale_LowerClass2_C": (
        "SK_CivMale_Common_01D",
        "SK_CivMale_Head_Adam_Fade02",
    ),
    "BP_CivilianGeneratorFemale_LowerClass1_C": (
        "SK_CivFemale_Common_01C",
        "SK_CivFemale_Head_Abby_Short01",
    ),
    "BP_CivilianGeneratorFemale_LowerClass2_C": (
        "SK_CivFemale_Common_01C",
        "SK_CivFemale_Head_Abby_Short01",
    ),
}


def cdo_props(bp_data, class_name: str) -> dict:
    """Top-level Properties of the ClassDefaultObject entry for a BP class."""
    short = class_name.split(".")[-1]
    for entry in bp_data:
        if not isinstance(entry, dict):
            continue
        if entry.get("Name") == f"Default__{short}" or entry.get("Type") == short:
            props = entry.get("Properties")
            if isinstance(props, dict) and "UberGraphFrame" in props:
                return props
    return {}


def _run(OUT: Path) -> int:
    entries: list[dict] = []
    civilian_meshes: dict[str, dict] = {}
    for bucket_name in sorted(BUCKET_KIND.keys()):
        bucket_file = BUCKET_DIR / (bucket_name + ".json")
        if not bucket_file.is_file():
            raise SystemExit(f"missing bucket file: {bucket_file}")
        kind = BUCKET_KIND[bucket_name]
        bucket = bucket_name
        data = load_json(bucket_file)
        for asset in data:
            for e in asset.get("Properties", {}).get("Entries", []) or []:
                cts = e.get("ClassToSpawn") or {}
                apn = str(cts.get("AssetPathName", ""))
                if not apn:
                    continue
                bp_file = find_bp_file(apn)
                rec: dict = {
                    "kind": kind,
                    "bucket": bucket,
                    "class": apn,
                    "bucket_source": str(bucket_file.relative_to(ROOT)),
                    "bp_source": str(bp_file.relative_to(ROOT)) if bp_file else "",
                }
                if bp_file is not None:
                    bp = load_json(bp_file)
                    short = apn.split(".")[-1]
                    cdo = cdo_props(bp, short)
                    if "InteractDuration" in cdo:
                        rec["interact_duration_s"] = float(cdo["InteractDuration"])
                    if "SphereRadius" in cdo:
                        # UE centimetres on the component; 35.0 cm = 0.35 m.
                        rec["trigger_radius_cm"] = float(cdo["SphereRadius"])
                    meshes = static_meshes_in(bp)
                    if meshes:
                        # Prefer the first mesh NOT authored bVisible=false
                        # (ammo pickup: hidden briefcase dressing loses to
                        # the visible SM_Toolbox interact mesh).
                        hidden = hidden_static_meshes(bp)
                        visible = [m for m in meshes if m not in hidden]
                        ue_path = visible[0] if visible else meshes[0]
                        res, exists = ue_pkg_to_res(ue_path)
                        rec["mesh_ue_path"] = ue_path
                        rec["mesh_res_path"] = res
                        rec["mesh_exists"] = exists
                        if kind == "ammo":
                            rec["mesh_role"] = "interact_mesh"
                            rec["hidden_decor"] = [m for m in meshes if m != ue_path]
                    if kind == "civilian":
                        sk = skeletal_meshes_in(bp)
                        # Full referenced outfit/head set for the report.
                        rec["skeletal_meshes"] = sk
                        # Representative pair: preferred canonical names when
                        # present in the file, else first body/head found.
                        sk_names = [(s.split("'")[-2] if "'" in s else s) for s in sk]
                        pref_body, pref_head = CIVILIAN_PREFERRED.get(short, ("", ""))
                        body_name = (
                            pref_body
                            if pref_body in sk_names
                            else next((n for n in sk_names if "_Head_" not in n), "")
                        )
                        head_name = (
                            pref_head
                            if pref_head in sk_names
                            else next((n for n in sk_names if "_Head_" in n), "")
                        )

                        def sk_to_res(name: str) -> tuple[str, bool]:
                            # Mesh stem -> res path via Content-tree stem match.
                            ms = sorted(
                                (ROOT / "game" / "assets" / "ue" / "Content").rglob(
                                    name + ".glb"
                                )
                            )
                            if ms:
                                return "res://assets/ue/Content/" + str(
                                    ms[0].relative_to(
                                        ROOT / "game" / "assets" / "ue" / "Content"
                                    )
                                ).replace("\\", "/"), True
                            return "", False

                        body_res, body_ok = (
                            sk_to_res(body_name) if body_name else ("", False)
                        )
                        head_res, head_ok = (
                            sk_to_res(head_name) if head_name else ("", False)
                        )
                        rec["body_res_path"] = body_res
                        rec["body_exists"] = body_ok
                        rec["head_res_path"] = head_res
                        rec["head_exists"] = head_ok
                        civilian_meshes[short] = {
                            "body_res_path": body_res,
                            "body_exists": body_ok,
                            "head_res_path": head_res,
                            "head_exists": head_ok,
                        }
                entries.append(rec)

    missing = [e for e in entries if "mesh_res_path" in e and not e.get("mesh_exists")]
    # P1-7: fail-closed AND optimization-proof. `assert` vanishes under
    # `python -O`; a validator that disappears in optimized builds is no
    # validator. UE path is logged per missing mesh (sentinel discipline).
    if missing:
        for e in missing:
            print(
                f"[spawner-mesh-missing] kind={e.get('kind')} class={e.get('class')} ue={e.get('mesh_ue_path')}"
            )
        raise SystemExit(f"resolved spawner meshes missing on disk: {len(missing)}")
    missing_civ = [
        k
        for k, v in civilian_meshes.items()
        if not (v["body_exists"] and v["head_exists"])
    ]
    if missing_civ:
        for k in missing_civ:
            print(
                f"[spawner-mesh-missing] civilian generator {k}: {civilian_meshes[k]}"
            )
        raise SystemExit(f"civilian meshes missing on disk: {missing_civ}")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    try:
        heal = authored_heal()
        throw = authored_throw_speed()
        noise = authored_impact_noise()
    except AuthoredGap as e:
        print(f"parse_spawners: FAIL-CLOSED: {e}")
        raise SystemExit(1)
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(
            {
                "sources": [
                    str(p.relative_to(ROOT))
                    for p in sorted(BUCKET_DIR.glob("DA_SpawnBucket_*.json"))
                ],
                "buckets": entries,
                # R-16: per-map DA_*_SpawnData (additive — game_data.gd
                # reads spawners.json by key: buckets/civilian_meshes).
                "spawn_data": collect_spawn_data(EX),
                "civilian_meshes": civilian_meshes,
                "authored": {
                    "health_heal": heal,
                    "bottle_throw": throw,
                    "bottle_impact_noise": noise,
                },
                "approximations": {
                    "ammo_refill_amount": "NOT SERIALIZED in cooked graphs; implemented as refill-all-charges (documented).",
                    "civilian_walk_speed_m_s": "Authored BP_NPC_Base MaxWalkSpeed 200 cm/s = 2.0 m/s (const WALK_SPEED_M_S).",
                    "civfemale_clips": "NO CivFemale clips in the animation manifest; generic MM_Unarmed_* clips retargeted by bone name, else rest pose.",
                },
            },
            f,
            indent=2,
        )
        f.write("\n")
    print(
        f"wrote {OUT} ({len(entries)} bucket entries, {len(civilian_meshes)} civilian variants)"
    )
    return 0


def _short_ref_name(ref) -> str:
    """UE object ref -> short asset name (``TATSceneSetAsset'SS_X'`` -> ``SS_X``)."""
    if not isinstance(ref, dict):
        return ""
    obj = ref.get("ObjectName")
    if isinstance(obj, str) and "'" in obj:
        return obj.rsplit("'", 2)[-2]
    path = ref.get("ObjectPath") or ""
    return Path(path.rsplit(".", 1)[0]).name


def collect_spawn_data(json_root: Path) -> dict:
    """DA_*_SpawnData maps (R-16): TATSpawnDataAsset SpawnGroups +
    SceneSets (+ verbatim LayerSceneRequirements where authored).

    Sources: extracted/json/Maps/**/DA_*_SpawnData.json (FTUE,
    Guildhall, OldManor). spawn_groups ship as {tag, min, max,
    modifiers} in authored order; scene_sets ship as short names.
    Modifiers ride verbatim (authored structs, no interpretation).
    """
    out: dict = {}
    for jf in sorted(Path(json_root).rglob("DA_*_SpawnData.json")):
        doc = load_json(jf)
        exp = None
        for e in doc if isinstance(doc, list) else []:
            if isinstance(e, dict) and e.get("Type") == "TATSpawnDataAsset":
                exp = e
                break
        if exp is None:
            continue
        props = exp.get("Properties") or {}
        groups = []
        for g in props.get("SpawnGroups") or []:
            if not isinstance(g, dict):
                continue
            count = g.get("SpawnCount") or {}
            tag_block = g.get("SpawnGroupTag") or {}
            groups.append(
                {
                    "tag": str(tag_block.get("TagName", "")),
                    "min": count.get("min"),
                    "max": count.get("max"),
                    "modifiers": g.get("Modifiers") or [],
                }
            )
        out[jf.stem] = {
            "spawn_groups": groups,
            "scene_sets": [_short_ref_name(s) for s in props.get("SceneSets") or []],
            "layer_scene_requirements": props.get("LayerSceneRequirements"),
        }
    return out


def _parse_args(argv: list[str] | None = None):
    return producer_cli.parse_args(
        "Emit spawners.json from spawn-bucket tables.",
        default_out=OUT.parent,
        argv=argv,
    )


def main(argv: list[str] | None = None) -> int:
    args = _parse_args(argv)
    if args.check:
        return producer_cli.check_build(
            lambda tmp: _run(tmp / OUT.name), args.out_dir, "parse_spawners"
        )
    return _run(args.out_dir / OUT.name)


if __name__ == "__main__":
    raise SystemExit(main())
