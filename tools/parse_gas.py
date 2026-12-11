#!/usr/bin/env python3
"""UE GAS census -> data: gameplay tags, abilities, effects, attributes.

Emits game/data/generated/gameplay/gas.json (schema tat2.gas/1) from the
extracted UE JSON dumps. Fail-closed: every scanned GA_/GE_/AbilitySet_/
EffectSet_ dump produces a record; absent source rows are counted in the
census and listed in `fail_closed`, never invented. Template-inherited
GE properties are resolved through the Template chain; values that
exist nowhere in the dump stay null with a STILL_UNVERIFIED blocker
(see MMC census).

Usage:
  python3 tools/parse_gas.py [--extracted extracted/json] [--out PATH] [--check]
Defaults: extracted/json -> game/data/generated/gameplay/gas.json.
Wired into Makefile NORMALIZERS (RE-5 Top-2, 2026-12-11): `make
normalize` regenerates it. `--check` rebuilds in memory and
byte-compares against --out (exit 1 on missing/drift, writes nothing).
Tests pass --out /tmp/... so the tree is never mutated by a test run.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_EXTRACTED_JSON = ROOT / "extracted" / "json"
DEFAULT_OUT = ROOT / "game" / "data" / "generated" / "gameplay" / "gas.json"
SCHEMA = "tat2.gas/1"

DURATION_POLICY_MAP = {
    "EGameplayEffectDurationType::HasDuration": "has_duration",
    "EGameplayEffectDurationType::Infinite": "infinite",
    "EGameplayEffectDurationType::Instant": "instant",
}

MOD_OP_MAP = {
    "EGameplayModOp::Override": "Override",
    "EGameplayModOp::Additive": "Additive",
    "EGameplayModOp::Multiplicitive": "Multiply",
    "EGameplayModOp::MultiplyCompound": "MultiplyCompound",
    "EGameplayModOp::Division": "Division",
}


def _load(path: Path) -> list:
    try:
        data = json.loads(path.read_text())
    except (OSError, json.JSONDecodeError) as exc:
        raise SystemExit(f"parse_gas: cannot read {path}: {exc}") from exc
    if not isinstance(data, list):
        raise SystemExit(f"parse_gas: {path} is not a JSON export list")
    return data


def _cdo(exports: list) -> dict | None:
    for e in exports:
        if str(e.get("Name", "")).startswith("Default__"):
            return e
    return None


def _class_name(ref: object) -> str | None:
    """Class ref -> class name.

    Handles both 'BlueprintGeneratedClass'GA_Dash_C'' and the Template
    form 'GE_CauseStagger_Base_C'Default__GE_CauseStagger_Base_C''.
    """
    if not isinstance(ref, dict):
        return None
    name = str(ref.get("ObjectName", ""))
    if "'" not in name:
        return None
    parts = name.split("'")
    head, inner = parts[0], parts[1] if len(parts) > 1 else ""
    if inner.startswith("Default__"):
        return head or None
    if "/" in inner and "." in inner:  # CDO Class path form
        inner = inner.rsplit(".", 1)[-1]
    return inner or None


def _owner_class(ref: object) -> str | None:
    if not isinstance(ref, dict):
        return None
    name = str(ref.get("ObjectName", ""))
    if "'" not in name:
        return None
    return name.split("'", 2)[1].removeprefix("Class'") or None


def _tag_value(value: object) -> str | None:
    if isinstance(value, dict):
        tag = value.get("TagName")
        if isinstance(tag, str) and tag and tag != "None":
            return tag
        return None
    if isinstance(value, str) and value and value != "None":
        return value
    return None


def _tag_list(value: object) -> list[str]:
    out: list[str] = []
    if isinstance(value, list):
        for item in value:
            tag = _tag_value(item)
            if tag is not None and tag not in out:
                out.append(tag)
    return out


def _scalable(block: dict) -> dict:
    curve = block.get("Curve") if isinstance(block, dict) else None
    row = None
    table = None
    if isinstance(curve, dict):
        row = curve.get("RowName")
        table = _owner_class(curve.get("CurveTable"))
        if table == "CurveTable":
            table = None
        tref = curve.get("CurveTable")
        if isinstance(tref, dict):
            oname = str(tref.get("ObjectName", ""))
            if oname:
                table = oname.split("'", 2)[1].split("'")[0] if "'" in oname else oname
    return {
        "value": block.get("Value") if isinstance(block, dict) else None,
        "curve_table": table,
        "curve_row": row if row and row != "None" else None,
    }


def _duration_parts(magnitude: object) -> dict:
    out = {
        "seconds": None,
        "mmc": None,
        "scalable": None,
    }
    if not isinstance(magnitude, dict):
        return out
    calc = str(magnitude.get("MagnitudeCalculationType", ""))
    if "CustomCalculationClass" in calc:
        custom = magnitude.get("CustomMagnitude") or {}
        coeff = _scalable(custom.get("Coefficient") or {})
        out["mmc"] = {
            "calculation_class": _class_name(custom.get("CalculationClassMagnitude")),
            "coefficient": coeff["value"],
        }
    else:
        scal = _scalable(magnitude.get("ScalableFloatMagnitude") or {})
        out["scalable"] = scal
        if scal["curve_row"] is None and isinstance(scal["value"], (int, float)):
            out["seconds"] = float(scal["value"])
    return out


def _modifiers(props: dict) -> list[dict]:
    rows = []
    for mod in props.get("Modifiers") or []:
        if not isinstance(mod, dict):
            continue
        attr = mod.get("Attribute") or {}
        scal = _scalable(
            (mod.get("ModifierMagnitude") or {}).get("ScalableFloatMagnitude") or {}
        )
        rows.append(
            {
                "attribute": attr.get("AttributeName"),
                "attribute_owner": _owner_class(attr.get("AttributeOwner")),
                "op": MOD_OP_MAP.get(str(mod.get("ModifierOp", ""))),
                "op_raw": mod.get("ModifierOp"),
                "scalable_value": scal["value"],
                "curve_table": scal["curve_table"],
                "curve_row": scal["curve_row"],
            }
        )
    return rows


def _granted_tags(exports: list, cdo: dict | None) -> list[str]:
    if cdo is None:
        return []
    props = cdo.get("Properties") or {}
    container = props.get("InheritableOwnedTagsContainer") or {}
    # TargetTagsGameplayEffectComponent grants tags to the target.
    for e in exports:
        if e.get("Type") == "TargetTagsGameplayEffectComponent":
            comp_props = e.get("Properties") or {}
            granted = comp_props.get("InheritableGrantedTagsContainer") or {}
            tags = _tag_list(granted.get("added")) or _tag_list(
                granted.get("CombinedTags")
            )
            if tags:
                return tags
    return _tag_list(container.get("added")) or _tag_list(container.get("CombinedTags"))


def _resolve_ge_properties(
    exports_by_name: dict, cdo: dict | None, seen: tuple[str, ...] = ()
) -> dict:
    """CDO Properties with Template-chain fallback (inherited GE values)."""
    if cdo is None:
        return {}
    props = dict(cdo.get("Properties") or {})
    template_ref = cdo.get("Template")
    template_label = _class_name(template_ref)
    if template_label and template_label not in seen:
        parent_cdo = exports_by_name.get(template_label)
        if parent_cdo is not None:
            parent_props = _resolve_ge_properties(
                exports_by_name, parent_cdo, seen + (template_label,)
            )
            # Deep merge: GE template overrides may author only a nested
            # leaf (e.g. AOE DurationMagnitude.CustomMagnitude.Coefficient)
            # over the base magnitude type/policy.
            props = _deep_merge(props, parent_props)
    return props


def _deep_merge(child: object, parent: object) -> dict:
    merged = dict(parent) if isinstance(parent, dict) else {}
    if isinstance(child, dict):
        for key, value in child.items():
            if isinstance(value, dict) and isinstance(merged.get(key), dict):
                merged[key] = _deep_merge(value, merged[key])
            else:
                merged[key] = value
    return merged


def build_payload(extracted_json: Path) -> dict:
    extracted_json = Path(extracted_json)
    if not extracted_json.is_dir():
        raise SystemExit(f"parse_gas: extracted json dir missing: {extracted_json}")

    ga_files = sorted(extracted_json.rglob("GA_*.json"))
    ge_files = sorted(extracted_json.rglob("GE_*.json"))
    set_files = sorted(extracted_json.rglob("*AbilitySet*.json"))
    effect_set_files = sorted(extracted_json.rglob("*EffectSet*.json"))
    curve_files = sorted(extracted_json.rglob("CT_*.json"))
    mmc_files = sorted(extracted_json.rglob("MMC_*.json"))

    fail_closed: list[str] = []
    tags_seen: set[str] = set()

    def harvest_tags(value: object) -> None:
        if isinstance(value, dict):
            if "TagName" in value:
                tag = _tag_value(value)
                if tag:
                    tags_seen.add(tag)
            for v in value.values():
                harvest_tags(v)
        elif isinstance(value, list):
            for v in value:
                if isinstance(v, str) and "." in v and " " not in v and "/" not in v:
                    tags_seen.add(v)
                harvest_tags(v)

    # --- Curve tables (CT_PlayerStats etc.): authored keys only. ---
    curve_tables: dict[str, dict] = {}
    for path in curve_files:
        exports = _load(path)
        for e in exports:
            if e.get("Type") == "CurveTable" and e.get("Name"):
                rows: dict[str, dict] = {}
                for row_name, row in (e.get("Rows") or {}).items():
                    keys = [
                        {"time": k.get("Time"), "value": k.get("Value")}
                        for k in (row.get("Keys") or [])
                        if isinstance(k, dict)
                    ]
                    rows[row_name] = {"keys": keys}
                curve_tables[str(e["Name"])] = rows

    # --- MMC census ---
    mmc: dict[str, dict] = {}
    for path in mmc_files:
        exports = _load(path)
        cdo = _cdo(exports)
        props = (cdo or {}).get("Properties") or {}
        name = str(path.stem)
        # Strip trailing _C suffix handling: file stem is the class base.
        cls = name if name.endswith("_C") else f"{name}_C"
        value_with = props.get("ValueWithTag")
        value_without = props.get("ValueWithoutTag")
        entry = {
            "tag_to_check": _tag_value(props.get("TagToCheck")),
            "value_with_tag": value_with,
            "value_without_tag": value_without,
            "status": "VERIFIED" if value_without is not None else "STILL_UNVERIFIED",
            "blocker": [],
            "source": str(path.relative_to(extracted_json)),
        }
        if value_without is None:
            entry["blocker"] = [
                f"{cls}: no-tag base magnitude absent from dump "
                f"(only TagToCheck/ValueWithTag authored); closer: "
                f"TATMMC_SwitchOnTargetTagPresence native body"
            ]
            fail_closed.append(entry["blocker"][0])
        mmc[cls] = entry

    # --- Abilities (GA_*) ---
    abilities: dict[str, dict] = {}
    ga_without_cdo = 0
    ga_with_cooldown = 0
    ga_cost_effects = 0
    for path in ga_files:
        exports = _load(path)
        cdo = _cdo(exports)
        cls = _class_name((cdo or {}).get("Class")) or f"{path.stem}_C"
        if cdo is None:
            ga_without_cdo += 1
            fail_closed.append(f"{path.stem}: no Default__ CDO export")
            abilities[cls] = {"source": str(path.relative_to(extracted_json))}
            continue
        props = cdo.get("Properties") or {}
        harvest_tags(props)
        info = props.get("AbilityInfo") or {}
        triggers = []
        for trig in props.get("AbilityTriggers") or []:
            if isinstance(trig, dict):
                triggers.append(
                    {
                        "tag": _tag_value(trig.get("TriggerTag")),
                        "source_raw": trig.get("TriggerSource"),
                    }
                )
        cooldown_effect = _class_name(props.get("CooldownGameplayEffectClass"))
        cost_effect = _class_name(props.get("CostGameplayEffectClass"))
        if cooldown_effect:
            ga_with_cooldown += 1
        if cost_effect:
            ga_cost_effects += 1
        abilities[cls] = {
            "source": str(path.relative_to(extracted_json)),
            "ability_tags": _tag_list(props.get("AbilityTags")),
            "activation_owned_tags": _tag_list(props.get("ActivationOwnedTags")),
            "activation_blocked_tags": _tag_list(props.get("ActivationBlockedTags")),
            "cancel_abilities_with_tag": _tag_list(props.get("CancelAbilitiesWithTag")),
            "triggers": triggers,
            "cooldown_effect": cooldown_effect,
            "cooldown_tag": _tag_value(info.get("cooldownTag")),
            "tool_category_tag": _tag_value(info.get("ToolCategory")),
            "cost_effect": cost_effect,
        }

    # --- Effects (GE_*), with Template resolution ---
    effects: dict[str, dict] = {}
    ge_without_cdo = 0
    unresolved_templates = 0
    attribute_rows = 0
    # Global CDO index: GE templates commonly live in a sibling asset
    # (e.g. GE_CauseStagger_AOE templates GE_CauseStagger_Base, another file).
    global_cdos: dict[str, dict] = {}
    ge_exports_by_path: dict[Path, list] = {}
    for path in ge_files:
        exports = _load(path)
        ge_exports_by_path[path] = exports
        cdo = _cdo(exports)
        if cdo is not None:
            label = _class_name(cdo.get("Class"))
            if label:
                global_cdos[label] = cdo
    for path in ge_files:
        exports = ge_exports_by_path[path]
        by_label = dict(global_cdos)
        cdo = _cdo(exports)
        cls = _class_name((cdo or {}).get("Class")) or f"{path.stem}_C"
        if cdo is None:
            ge_without_cdo += 1
            fail_closed.append(f"{path.stem}: no Default__ CDO export")
            effects[cls] = {"source": str(path.relative_to(extracted_json))}
            continue
        # Register this CDO under its own label too (self-template chains).
        by_label[cls] = cdo
        props = _resolve_ge_properties(by_label, cdo)
        harvest_tags(props)
        dur = _duration_parts(props.get("DurationMagnitude"))
        policy_raw = props.get("DurationPolicy")
        # Granted abilities from AbilitiesGameplayEffectComponent exports.
        granted_abilities = []
        for e in exports:
            if e.get("Type") == "AbilitiesGameplayEffectComponent":
                for cfg in (e.get("Properties") or {}).get("GrantAbilityConfigs") or []:
                    if isinstance(cfg, dict):
                        granted_abilities.append(
                            {
                                "ability_class": _class_name(cfg.get("Ability")),
                                "removal_policy_raw": cfg.get("RemovalPolicy"),
                            }
                        )
        mods = _modifiers(props)
        attribute_rows += len(mods)
        template_label = _class_name(cdo.get("Template"))
        if template_label and template_label not in by_label:
            unresolved_templates += 1
        effects[cls] = {
            "source": str(path.relative_to(extracted_json)),
            "template_class": template_label,
            "duration_policy_raw": policy_raw,
            "duration_policy": DURATION_POLICY_MAP.get(str(policy_raw))
            if policy_raw
            else None,
            "duration_seconds": dur["seconds"],
            "duration_mmc": dur["mmc"],
            "duration_scalable": dur["scalable"],
            "granted_tags": _granted_tags(exports, cdo),
            "granted_abilities": granted_abilities,
            "modifiers": mods,
        }

    # --- Ability sets (OSEGameplayAbilitySet assets) ---
    ability_sets: dict[str, dict] = {}
    for path in set_files:
        exports = _load(path)
        for e in exports:
            if e.get("Type") == "OSEGameplayAbilitySet":
                rows = []
                for entry in (e.get("Properties") or {}).get("Abilities") or []:
                    if not isinstance(entry, dict):
                        continue
                    req = entry.get("Requirements") or {}
                    rows.append(
                        {
                            "ability_class": _class_name(entry.get("AbilityClass")),
                            "input_command_raw": entry.get("inputCommand"),
                            "input_command": str(entry.get("inputCommand", "")).split(
                                "::"
                            )[-1],
                            "bind_to_input": entry.get("bBindToInput"),
                            "required_upgrade_tag": _tag_value(
                                req.get("RequiredUpgradeTag")
                            ),
                            "required_upgrade_level": req.get("RequiredUpgradeLevel"),
                        }
                    )
                ability_sets[str(e.get("Name"))] = {
                    "source": str(path.relative_to(extracted_json)),
                    "abilities": rows,
                }

    # --- Effect sets (OSEGameplayEffectSet assets, RE-5 Top-2): the
    # authored EffectEntries are an effect class ref plus per-entry
    # gating (custom stack count / requirements). Every field present
    # in the dump is carried verbatim: tag refs to their TagName
    # ("None" -> null, matching _tag_value), scalable-float blocks to
    # the same {value, curve_table, curve_row} shape GE MMCs use.
    # Entries are emitted in authored order; nothing is deduplicated
    # or resolved -- set membership only, no application semantics.
    effect_sets: dict[str, dict] = {}
    for path in effect_set_files:
        exports = _load(path)
        for e in exports:
            if e.get("Type") != "OSEGameplayEffectSet":
                continue
            rows = []
            for entry in (e.get("Properties") or {}).get("EffectEntries") or []:
                if not isinstance(entry, dict):
                    continue
                req = entry.get("Requirements") or {}
                outer = entry.get("StackCount") or {}
                stack = _scalable(outer.get("StackCount") or {})
                rows.append(
                    {
                        "effect_class": _class_name(entry.get("Effect")),
                        "use_custom_stack_count": entry.get("UseCustomStackCount"),
                        "stack_count": {
                            "value": stack["value"],
                            "curve_table": stack["curve_table"],
                            "curve_row": stack["curve_row"],
                            "upgrade_tag": _tag_value(
                                outer.get("StackCountUpgradeTag")
                            ),
                        },
                        "use_requirements": entry.get("UseRequirements"),
                        "required_upgrade_tag": _tag_value(req.get("UpgradeTag")),
                        "required_upgrade_level": req.get("RequiredUpgradeLevel"),
                        "use_upgrade_level_as_effect_level": req.get(
                            "UseUpgradeLevelAsEffectLevel"
                        ),
                    }
                )
            effect_sets[str(e.get("Name"))] = {
                "source": str(path.relative_to(extracted_json)),
                "effects": rows,
            }

    # --- Tag hierarchy: dotted parent implied by authored child tag ---
    tags: dict[str, dict] = {}
    for tag in sorted(tags_seen):
        if "." in tag:
            parent, _, leaf = tag.rpartition(".")
        else:
            parent, leaf = None, tag
        tags[tag] = {"parent": parent, "leaf": leaf}
    # Every implied parent must itself be present as a node.
    for tag in list(tags):
        parent = tags[tag]["parent"]
        while parent is not None and parent not in tags:
            p_parent, _, p_leaf = parent.rpartition(".")
            tags[parent] = {
                "parent": p_parent if p_parent else None,
                "leaf": p_leaf,
            }
            parent = p_parent if p_parent else None

    census = {
        "ga_scanned": len(ga_files),
        "ge_scanned": len(ge_files),
        "ability_sets_scanned": len(ability_sets),
        "effect_sets_scanned": len(effect_sets),
        "abilities": len(abilities),
        "effects": len(effects),
        "ga_without_cdo": ga_without_cdo,
        "ge_without_cdo": ge_without_cdo,
        "ga_with_cooldown_effect": ga_with_cooldown,
        "ga_with_cost_effect": ga_cost_effects,
        "tags_distinct": len(tags),
        "attribute_rows": attribute_rows,
        "mmc_rows": len(mmc),
        "curve_tables": len(curve_tables),
        "unresolved_template_effects": unresolved_templates,
        "duration_policies": {
            str(k): sum(
                1 for v in effects.values() if v.get("duration_policy_raw") == k
            )
            for k in {v.get("duration_policy_raw") for v in effects.values()}
        },
    }

    payload = {
        "schema": SCHEMA,
        "source": "extracted/json GA_/GE_/AbilitySet_/EffectSet_/CT_/MMC_ CDO dumps",
        "tags": tags,
        "abilities": abilities,
        "ability_sets": ability_sets,
        "effect_sets": effect_sets,
        "effects": effects,
        "attributes": {
            "rows": attribute_rows,
            "note": "attribute values are carried on effect modifiers; "
            "rows counts every authored modifier row",
        },
        "mmc": mmc,
        "curve_tables": curve_tables,
        "census": census,
        "fail_closed": fail_closed,
    }
    return {"payload": payload, "fail_closed": fail_closed}


def serialize_payload(result: dict) -> str:
    return json.dumps(result["payload"], indent=1, sort_keys=True) + "\n"


def write_payload(result: dict, out: Path) -> Path:
    out = Path(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(serialize_payload(result))
    return out


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--extracted", type=Path, default=DEFAULT_EXTRACTED_JSON)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    parser.add_argument(
        "--check",
        action="store_true",
        help="rebuild in memory and byte-compare against --out; "
        "exit 1 on missing/drift (writes nothing)",
    )
    args = parser.parse_args(argv)
    result = build_payload(args.extracted)
    if args.check:
        expected = serialize_payload(result)
        if not args.out.is_file():
            print(
                f"parse_gas --check: FAIL missing {args.out}; "
                "regenerate with `python3 tools/parse_gas.py`",
                file=sys.stderr,
            )
            return 1
        if args.out.read_text() != expected:
            print(
                f"parse_gas --check: FAIL drift at {args.out} "
                "(output does not match a fresh rebuild from extracted/json)",
                file=sys.stderr,
            )
            return 1
        cen = result["payload"]["census"]
        print(
            "parse_gas --check PASS ga={ga} ge={ge} ability_sets={aset} "
            "effect_sets={eset} tags={tags} mmc={mmc} -> {out}".format(
                ga=cen["ga_scanned"],
                ge=cen["ge_scanned"],
                aset=cen["ability_sets_scanned"],
                eset=cen["effect_sets_scanned"],
                tags=cen["tags_distinct"],
                mmc=cen["mmc_rows"],
                out=args.out,
            )
        )
        return 0
    write_payload(result, args.out)
    cen = result["payload"]["census"]
    print(
        "parse_gas: ga={ga} ge={ge} ability_sets={ability_sets} "
        "effect_sets={effect_sets} tags={tags} "
        "attribute_rows={attribute_rows} mmc={mmc} -> {out}".format(
            ga=cen["abilities"],
            ge=cen["effects"],
            ability_sets=cen["ability_sets_scanned"],
            effect_sets=cen["effect_sets_scanned"],
            tags=cen["tags_distinct"],
            attribute_rows=cen["attribute_rows"],
            mmc=cen["mmc_rows"],
            out=args.out,
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
