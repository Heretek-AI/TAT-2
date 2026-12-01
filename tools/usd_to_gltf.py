#!/usr/bin/env python3
"""Convert CUE4Parse USD animation exports (.usda) to GLB via headless Blender.

Usage (single file):
    blender --background --python tools/usd_to_gltf.py -- <in.usda> <out.glb>

Usage (batch, preserving relative paths):
    blender --background --python tools/usd_to_gltf.py -- <src_dir> <dst_dir> [--filter REGEX]

Batch mode walks <src_dir> for *.usda files and writes *.glb under <dst_dir>,
mirroring the relative path. Prints a JSON summary line per file to stdout.
"""

import json
import math
import re
import sys
from pathlib import Path


def read_usd_header(usda_path: str) -> dict:
    """Parse the USDA header for its authored sample rate and timecode range."""
    header = {"tps": None, "start": None, "end": None}
    with open(usda_path, "r", errors="ignore") as fh:
        for i, line in enumerate(fh):
            if i > 25:
                break
            m = re.search(r"timeCodesPerSecond\s*=\s*([0-9.]+)", line)
            if m:
                header["tps"] = float(m.group(1))
                continue
            m = re.search(r"startTimeCode\s*=\s*(-?\d+)", line)
            if m:
                header["start"] = int(m.group(1))
                continue
            m = re.search(r"endTimeCode\s*=\s*(-?\d+)", line)
            if m:
                header["end"] = int(m.group(1))
    return header


def _candidate_json_paths(in_usda: str, json_root=None) -> list:
    """Ordered extracted/json candidates for a .usda path (no disk scan).

    The extractor lays out ``extracted/anims/usd/TAT/Content/<rest>.usda``
    beside ``extracted/json/<rest>.json`` (the CUE4Parse package dump that
    carries the authored ``SequenceLength`` / montage ``SegmentLength``).
    This maps the USDA remainder after ``anims/usd/`` by stripping the
    leading ``TAT/Content`` pair, anchored at the USDA's own prefix so both
    absolute and repo-relative invocations resolve without depending on the
    current working directory. A second candidate is built from this file's
    repo root for batch runs invoked from elsewhere.
    """
    cands = []
    try:
        stem_path = Path(in_usda)
        usda_posix = in_usda.replace("\\", "/")
        marker = "anims/usd/"
        idx = usda_posix.find(marker)
        if idx >= 0:
            prefix = in_usda[:idx].replace("\\", "/")
            # Normalise the prefix separator: "extracted/" or "/abs/.../extracted/".
            if prefix != "" and not prefix.endswith("/"):
                prefix += "/"
            remainder = usda_posix[idx + len(marker) :]
            parts = remainder.split("/")
            if len(parts) >= 3 and parts[0] == "TAT" and parts[1] == "Content":
                rest = "/".join(parts[2:])
                if rest.lower().endswith(".usda"):
                    rest = rest[: -len(".usda")] + ".json"
                else:
                    rest += ".json"
                cands.append(Path(prefix + "json/" + rest))
    except Exception:
        pass
    try:
        root = (
            Path(json_root)
            if json_root is not None
            else (Path(__file__).resolve().parent.parent / "extracted" / "json")
        )
        # Re-derive <rest> from the USDA stem path for the repo-anchored try.
        usda_posix = in_usda.replace("\\", "/")
        idx = usda_posix.find("anims/usd/")
        if idx >= 0:
            remainder = usda_posix[idx + len("anims/usd/") :]
            parts = remainder.split("/")
            if len(parts) >= 3 and parts[0] == "TAT" and parts[1] == "Content":
                rest = "/".join(parts[2:])
                if rest.lower().endswith(".usda"):
                    rest = rest[: -len(".usda")] + ".json"
                cands.append(root / rest)
    except Exception:
        pass
    # Deduplicate while preserving order.
    seen = set()
    out = []
    for cand in cands:
        key = str(cand)
        if key not in seen:
            seen.add(key)
            out.append(cand)
    return out


def authored_length_for_usda(in_usda: str, json_root=None) -> float | None:
    """Authored play length for a .usda clip, or None when unresolvable.

    Source of truth is the CUE4Parse package dump
    (``extracted/json/<rest>.json``): the ``AnimSequence`` / ``AnimMontage``
    export whose ``Name`` equals the USDA stem carries ``Properties``
    ``SequenceLength`` -- for montages the played segment length (e.g.
    ``AN_PaperStack__Unequip_Montage`` 0.65 s), not the linked
    ``AnimSequence`` length (1.0 s). The returned value mirrors
    ``tools/parse_anim_meta.py`` (`round(length, 6)`), which is the exact
    ``anims_meta.json`` ``length`` the duration gate compares against, so a
    retimed GLB matches the gate's authored value to the quantisation floor.
    Nothing is synthesized: a missing file, an unparsable dump, a missing
    export or a non-positive length all return None so the caller keeps the
    USDA-header fallback.

    The direct ``TAT/Content`` -> ``json`` mapping covers 993/995 shipped
    clips; two wardrobe clips differ only by directory case
    (``Wardrobe`` vs ``wardrobe``), so an exact miss falls back to a
    stem-indexed ``rglob`` under the JSON root before giving up.
    """
    try:
        stem = Path(in_usda).stem
    except Exception:
        return None
    if not stem:
        return None
    for cand in _candidate_json_paths(in_usda, json_root):
        try:
            if not cand.is_file():
                continue
            exports = json.loads(cand.read_text(encoding="utf-8"))
        except Exception:
            continue
        if not isinstance(exports, list):
            continue
        for export in exports:
            if not isinstance(export, dict):
                continue
            if export.get("Type") not in ("AnimSequence", "AnimMontage"):
                continue
            if export.get("Name") != stem:
                continue
            props = export.get("Properties")
            if not isinstance(props, dict):
                continue
            try:
                length = float(props.get("SequenceLength"))
            except (TypeError, ValueError):
                continue
            if math.isfinite(length) and length > 0.0:
                return round(length, 6)
            return None
        # Candidate file exists but holds no matching export: do not fall
        # through to the tree scan for a different package's same-stem file.
        return None
    # Exact-path miss (today the two wardrobe case-only drifts): scan by
    # package-relative path, case-insensitively. A bare stem scan can select
    # another package's same-stem dump (Art/B/AN_Idle.json for an
    # Art/A/AN_Idle.usda clip), so only a candidate whose path under the JSON
    # root matches the USDA's package-relative remainder (case-insensitive)
    # is accepted. No package-path match returns None.
    try:
        root = (
            Path(json_root)
            if json_root is not None
            else (Path(__file__).resolve().parent.parent / "extracted" / "json")
        )
        expected_rel = None
        usda_posix = in_usda.replace("\\", "/")
        idx = usda_posix.find("anims/usd/")
        if idx >= 0:
            remainder = usda_posix[idx + len("anims/usd/") :]
            parts = remainder.split("/")
            if len(parts) >= 3 and parts[0] == "TAT" and parts[1] == "Content":
                rest = "/".join(parts[2:])
                if rest.lower().endswith(".usda"):
                    rest = rest[: -len(".usda")] + ".json"
                else:
                    rest += ".json"
                expected_rel = rest.lower()
        if root.is_dir() and expected_rel is not None:
            for cand in sorted(root.rglob(stem + ".json")):
                try:
                    cand_rel = cand.relative_to(root).as_posix().lower()
                except ValueError:
                    continue
                if cand_rel != expected_rel:
                    continue
                try:
                    exports = json.loads(cand.read_text(encoding="utf-8"))
                except Exception:
                    continue
                if not isinstance(exports, list):
                    continue
                for export in exports:
                    if not isinstance(export, dict):
                        continue
                    if export.get("Type") not in ("AnimSequence", "AnimMontage"):
                        continue
                    if export.get("Name") != stem:
                        continue
                    props = export.get("Properties")
                    if not isinstance(props, dict):
                        continue
                    try:
                        length = float(props.get("SequenceLength"))
                    except (TypeError, ValueError):
                        continue
                    if math.isfinite(length) and length > 0.0:
                        return round(length, 6)
                    return None
    except Exception:
        pass
    return None


def compute_render_fps(
    tps: float | None,
    start_timecode: int | None,
    end_timecode: int | None,
    frame_span: float | None,
    authored_length: float | None = None,
) -> dict | None:
    """Scene fps/fps_base that makes the exported clip the authored length.

    The USD writer emits N = end - start + 1 samples at timeCodesPerSecond, so
    the USDA-implied length is L_usda = N / tps. Blender maps every timecode
    to one frame and its glTF exporter writes seconds as frame /
    (fps * fps_base) (io_scene_gltf2/blender/exp/animation/keyframes.py), so
    a keyframe span of `frame_span` frames lasts
    frame_span / (fps * fps_base). Solving that for L gives the rate below;
    with startTimeCode == 0 the span is also the last exported frame, so the
    GLB's max input time is exactly L.

    `authored_length` is the CUE4Parse dump's authored play length
    (``SequenceLength``; for montages the played segment, not the linked
    sequence). When it is a finite positive number it is the retime target
    and the USDA range is kept only as the ``usda_length`` diagnostic. That
    is the #124 fix: ``AN_PaperStack__Unequip_Montage`` authors 0.65 s but
    its USDA header implies 62 / 93.84616 = 0.66066 s (+1.64 %), so trusting
    the header ships a ~10.7 ms slow clip. Every other shipped clip agrees
    with its dump within tolerance, so preferring the dump is exact for the
    outlier and a no-op (within quantisation) elsewhere.

    Returns {"fps", "fps_base", "effective_fps", "authored_length",
    "length_source", ["usda_length"]} or None when there is nothing to
    match: a zero or unknown keyframe span (the 23 single-pose additive
    clips legitimately export duration 0) or a missing, non-positive or
    non-finite tps/timecode range (with no usable authored override).
    """
    if frame_span is None or not math.isfinite(frame_span) or frame_span <= 0:
        return None
    if (
        tps is None
        or not math.isfinite(tps)
        or tps <= 0
        or start_timecode is None
        or end_timecode is None
        or end_timecode < start_timecode
    ):
        return None
    usda_length = (end_timecode - start_timecode + 1) / tps
    length_source = "usda_header"
    target_length = usda_length
    if authored_length is not None:
        try:
            authored_value = float(authored_length)
        except (TypeError, ValueError):
            authored_value = float("nan")
        if math.isfinite(authored_value) and authored_value > 0.0:
            target_length = authored_value
            length_source = "authored_json"
    effective_fps = frame_span / target_length
    if not math.isfinite(effective_fps) or effective_fps <= 0:
        return None
    # Blender's render.fps is an integer; fps_base carries the fraction, and
    # the exporter multiplies the two.
    fps = max(1, round(effective_fps))
    retime: dict = {
        "fps": fps,
        "fps_base": effective_fps / fps,
        "effective_fps": effective_fps,
        "authored_length": target_length,
        "length_source": length_source,
    }
    if length_source == "authored_json":
        retime["usda_length"] = usda_length
    return retime


def convert_one(in_usda: str, out_glb: str) -> dict:
    import bpy

    # Start clean.
    bpy.ops.wm.read_factory_settings(use_empty=True)

    bpy.ops.wm.usd_import(filepath=in_usda)
    imported = [o for o in bpy.context.scene.objects]
    armatures = [o for o in imported if o.type == "ARMATURE"]
    actions = [a for a in bpy.data.actions]

    # Make sure every action is reachable for the exporter: assign the first
    # action to each imported armature that has none, and stash all actions
    # so export keeps them.
    result = {
        "in": in_usda,
        "out": out_glb,
        "objects": len(imported),
        "armatures": len(armatures),
        "actions": [],
    }
    for arm in armatures:
        if arm.animation_data is None:
            arm.animation_data_create()
        if not arm.animation_data.action and actions:
            arm.animation_data.action = actions[0]

    for act in actions:
        # Blender 4.4+ uses layered actions (layers -> strips -> channelbags).
        channels = 0
        keypoints = 0
        f0 = f1 = None
        try:
            bags = []
            if hasattr(act, "layers"):
                for lay in act.layers:
                    for st in lay.strips:
                        bags.extend(list(st.channelbags))
            else:
                bags = [act]
            for bag in bags:
                for fc in bag.fcurves:
                    channels += 1
                    kps = fc.keyframe_points
                    keypoints += len(kps)
                    if len(kps):
                        xs = [kp.co.x for kp in kps]
                        f0 = min(xs) if f0 is None else min(f0, min(xs))
                        f1 = max(xs) if f1 is None else max(f1, max(xs))
        except Exception:
            pass
        result["actions"].append(
            {
                "name": act.name,
                "channels": channels,
                "keys": keypoints,
                "frame_range": [
                    float(f0) if f0 is not None else 0.0,
                    float(f1) if f1 is not None else 0.0,
                ],
            }
        )
    Path(out_glb).parent.mkdir(parents=True, exist_ok=True)
    # Preserve the authored clip length. Blender maps USD timecodes 1:1 to
    # frames and its glTF exporter writes seconds as frame/(fps*fps_base), so
    # fps = timeCodesPerSecond alone exports only (N-1)/N of the authored
    # length: the N samples span N-1 frame intervals. compute_render_fps()
    # solves for the rate that makes that span last the authored seconds;
    # zero-span single-pose clips keep the legacy sample-rate mapping (they
    # export duration 0 by design). Default 24fps would silently slow every
    # clip ~2.5x. The authored CUE4Parse dump (SequenceLength; for montages
    # the played segment) is the source of truth when it resolves: #124's
    # AN_PaperStack__Unequip_Montage authors 0.65 s while its USDA header
    # implies 62 / 93.84616 = 0.66066 s, so the header alone ships a
    # ~10.7 ms slow clip. The dump lookup never invents a length -- a miss
    # keeps the USDA-header fallback.
    header = read_usd_header(in_usda)
    tps = header["tps"]
    span = max(
        (a["frame_range"][1] - a["frame_range"][0] for a in result["actions"]),
        default=0.0,
    )
    authored = authored_length_for_usda(in_usda)
    retime = compute_render_fps(tps, header["start"], header["end"], span, authored)
    if retime is not None:
        bpy.context.scene.render.fps = retime["fps"]
        bpy.context.scene.render.fps_base = retime["fps_base"]
        result["duration_retime"] = retime
    elif tps and tps > 0:
        fps_int = max(1, round(tps))
        bpy.context.scene.render.fps = fps_int
        bpy.context.scene.render.fps_base = tps / fps_int
    result["fps_applied"] = tps
    bpy.ops.export_scene.gltf(
        filepath=out_glb,
        export_format="GLB",
        export_animations=True,
        export_nla_strips=False,
        export_anim_single_armature=True,
        export_skins=True,
        export_morph=False,
        export_cameras=False,
        export_lights=False,
    )
    result["glb_bytes"] = Path(out_glb).stat().st_size
    return result


def glb_animation_info(glb_path: Path) -> dict:
    """Read the GLB JSON chunk and summarize its animations (stdlib only)."""
    import struct

    with open(glb_path, "rb") as fh:
        magic = fh.read(4)
        if magic != b"glTF":
            raise ValueError(f"not a GLB file: {glb_path}")
        fh.read(8)
        chunk_len = struct.unpack("<I", fh.read(4))[0]
        fh.read(4)  # chunk type JSON
        doc = json.loads(fh.read(chunk_len).decode("utf-8"))
    anims = []
    for anim in doc.get("animations", []):
        duration = 0.0
        for samp in anim.get("samplers", []):
            inp = samp.get("input")
            if inp is None:
                continue
            try:
                acc = doc["accessors"][inp]
                duration = max(duration, float(acc.get("max", [0.0])[0]))
            except (IndexError, KeyError, TypeError, ValueError):
                continue
        anims.append(
            {
                "name": anim.get("name", ""),
                "channels": len(anim.get("channels", [])),
                "samplers": len(anim.get("samplers", [])),
                "duration": duration,
            }
        )
    return {"animations": anims, "nodes": len(doc.get("nodes", []))}


def write_manifest(converted: list, src: Path, dst: Path, manifest: Path) -> None:
    """Write source-package -> GLB manifest with animation stats."""
    entries = []
    for src_file, out_file, info in converted:
        src_rel = str(src_file.relative_to(src))
        glb_rel = str(out_file.relative_to(dst))
        try:
            glb = glb_animation_info(out_file)
        except Exception as e:  # noqa: BLE001 - record what we can
            glb = {"animations": [], "nodes": 0, "glb_error": str(e)}
        first = glb["animations"][0] if glb["animations"] else {}
        entries.append(
            {
                "source_package": src_rel,
                "glb": glb_rel,
                "animation": first.get("name", ""),
                "duration": first.get("duration", 0.0),
                "track_count": first.get("channels", 0),
                "samplers": first.get("samplers", 0),
                "actions": info.get("actions", []),
            }
        )
    ok = len(entries)
    fail = sum(1 for e in entries if not e["animation"])
    manifest.parent.mkdir(parents=True, exist_ok=True)
    with open(manifest, "w") as fh:
        json.dump(
            {
                "duration_mode": "authored",
                "ok": ok,
                "fail": fail,
                "total": len(converted),
                "entries": entries,
            },
            fh,
            indent=1,
        )
    print(json.dumps({"manifest": str(manifest), "ok": ok, "fail": fail}))


def main(argv: list) -> int:
    if len(argv) < 2:
        print(
            "usage: usd_to_gltf.py <in.usda|src_dir> <out.glb|dst_dir> [--filter REGEX]",
            file=sys.stderr,
        )
        return 2
    src = Path(argv[0])
    dst = Path(argv[1])
    filt = None
    if "--filter" in argv:
        filt = re.compile(argv[argv.index("--filter") + 1], re.IGNORECASE)
    manifest = None
    if "--manifest" in argv:
        manifest = Path(argv[argv.index("--manifest") + 1])

    if src.is_dir():
        files = sorted(src.rglob("*.usda"))
        if filt:
            files = [f for f in files if filt.search(str(f))]
        ok = fail = 0
        converted = []
        for f in files:
            rel = f.relative_to(src)
            out = dst / rel.with_suffix(".glb")
            try:
                info = convert_one(str(f), str(out))
                print(json.dumps(info))
                converted.append((f, out, info))
                ok += 1
            except Exception as e:  # noqa: BLE001 - batch must continue
                print(json.dumps({"in": str(f), "error": f"{type(e).__name__}: {e}"}))
                fail += 1
        print(
            json.dumps(
                {"batch_done": True, "ok": ok, "fail": fail, "total": len(files)}
            )
        )
        if manifest is not None:
            write_manifest(converted, src, dst, manifest)
        return 0 if fail == 0 else 1
    info = convert_one(str(src), str(dst))
    print(json.dumps(info, indent=2))
    return 0


if __name__ == "__main__":
    # Blender passes its own args before '--'; user args come after.
    args = sys.argv
    if "--" in args:
        args = args[args.index("--") + 1 :]
    else:
        args = args[1:]
    sys.exit(main(args))
