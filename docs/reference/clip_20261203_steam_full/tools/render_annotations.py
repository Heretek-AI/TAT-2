#!/usr/bin/python3
"""Render numbered callout annotations and CALLOUT_LEGENDS.md from callout_spec.json."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SPEC_PATH = ROOT / "callout_spec.json"
CLEAN_DIR = ROOT / "clean"
ANNOTATED_DIR = ROOT / "annotated"
LEGENDS_PATH = ROOT / "CALLOUT_LEGENDS.md"

TAXONOMY_HEADER = """# Callout Legends

Numbered legend tables for every annotated keyframe in `clip_20261203_steam_full`.
Badge IDs `[1]..[N]` match the badges rendered on `annotated/<same filename as clean/>`
exactly. Visual-only ingest: audio streams are out of scope.

Badge colour key: Amber `#FFB300` = Visual (`V*`); Cyan `#00E5FF` = HUD/UI (`UI*`);
Magenta `#FF4081` = Gameplay (`G*`).

Regenerate images and this file with:
`/usr/bin/python3 docs/reference/clip_20261203_steam_full/tools/render_annotations.py`
`/usr/bin/python3 docs/reference/clip_20261203_steam_full/tools/render_annotations.py --emit-legends`

## Code taxonomy

| Code | Category | Meaning |
|---|---|---|
| V1 | Visual | Lighting: key/fill, practicals, neon, volumetrics, shadows |
| V2 | Visual | Sky, atmosphere, fog, weather (rain, wetness, puddles) |
| V3 | Visual | Materials and shaders: albedo, roughness, glass, emissive |
| V4 | Visual | Geometry and level dressing: architecture, props, layout |
| V5 | Visual | Characters and animation: 1P hands/tools, NPCs, takedowns |
| V6 | Visual | VFX and particles: smoke, barriers, beams, electric arcs |
| V7 | Visual | Camera and post: FOV, framing, motion, exposure, grade |
| UI1 | HUD/UI | Front-end menus (Startscreen, Pause, Settings) |
| UI2 | HUD/UI | In-world interaction prompts |
| UI3 | HUD/UI | Persistent HUD: player card, compass, tools, health, light gem |
| UI4 | HUD/UI | Full-screen panels: Wardrobe, Journal, Market, Map, Briefing, Post-Match |
| UI5 | HUD/UI | Alerts and feedback: toasts, timers, respawn, skull counter |
| G1 | Gameplay | Interactables and stations (den, doors, loot, stash, scope) |
| G2 | Gameplay | Traversal and movement (zipwire, climb, stairs, portals) |
| G3 | Gameplay | Tools and abilities (smoke bomb, zipwire, Vistara diamond) |
| G4 | Gameplay | AI and guards: patrol, perception, alert, takedowns, turrets |
| G5 | Gameplay | Hazards and mission flow: beams, barriers, tripwires, escape |
"""


def _load_font(path: str, size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        return ImageFont.load_default()


def render_all(spec: dict) -> int:
    ANNOTATED_DIR.mkdir(parents=True, exist_ok=True)
    palette: dict[str, str] = spec["palette"]
    geom: dict = spec["geometry"]
    fonts_cfg: dict = spec["fonts"]

    badge_font = _load_font(fonts_cfg["badge_numeral"], int(geom["badge_font_size_px"]))
    label_font = _load_font(fonts_cfg["label_text"], int(geom["label_font_size_px"]))
    badge_r = int(geom["badge_diameter_px"]) // 2
    target_r = int(geom["target_dot_diameter_px"]) // 2
    pill_h = int(geom["pill_height_px"])
    pill_pad_x = int(geom["pill_pad_x_px"])
    gap = int(geom["badge_pill_gap_px"])
    safe = geom["safe_bounds"]

    count = 0
    for kfid, kf in spec["keyframes"].items():
        src = CLEAN_DIR / kf["filename"]
        if not src.exists():
            raise FileNotFoundError(f"Missing clean keyframe for {kfid}: {src}")
        im = Image.open(src).convert("RGB")
        draw = ImageDraw.Draw(im, "RGBA")

        for c in kf["callouts"]:
            color = palette.get(c["category"], "#FFB300")
            tx, ty = c["target"]
            ax, ay = c["anchor"]
            cid = str(c["id"])
            label = f"{c['code']}: {c['label']}"

            # Leader line with dark casing
            draw.line([(tx, ty), (ax, ay)], fill=(10, 12, 16, 220), width=5)
            draw.line([(tx, ty), (ax, ay)], fill=color, width=2)
            draw.ellipse(
                [(tx - target_r - 1, ty - target_r - 1), (tx + target_r + 1, ty + target_r + 1)],
                fill=(10, 12, 16, 230),
            )
            draw.ellipse(
                [(tx - target_r, ty - target_r), (tx + target_r, ty + target_r)],
                fill=color,
            )

            # Badge circle at anchor
            draw.ellipse(
                [(ax - badge_r, ay - badge_r), (ax + badge_r, ay + badge_r)],
                fill=color,
                outline=(10, 12, 16, 240),
                width=2,
            )
            bbox_n = draw.textbbox((0, 0), cid, font=badge_font)
            nw, nh = bbox_n[2] - bbox_n[0], bbox_n[3] - bbox_n[1]
            draw.text((ax - nw / 2, ay - nh / 2 - 1), cid, fill=(10, 12, 16, 255), font=badge_font)

            # Pill label beside badge
            bbox_l = draw.textbbox((0, 0), label, font=label_font)
            lw = bbox_l[2] - bbox_l[0]
            lh = bbox_l[3] - bbox_l[1]
            pw = lw + pill_pad_x * 2
            if c.get("placement") == "pill_left":
                px0 = max(safe[0], ax - badge_r - gap - pw)
            else:
                px0 = min(safe[2] - pw, ax + badge_r + gap)
            py0 = max(safe[1], min(safe[3] - pill_h, ay - pill_h // 2))
            draw.rounded_rectangle(
                [(px0, py0), (px0 + pw, py0 + pill_h)],
                radius=6,
                fill=(12, 16, 22, 225),
                outline=color,
                width=2,
            )
            draw.text(
                (px0 + pill_pad_x, py0 + (pill_h - lh) / 2 - 1),
                label,
                fill=(242, 246, 250, 255),
                font=label_font,
            )

        out = ANNOTATED_DIR / kf["filename"]
        im.save(out, "JPEG", quality=90, optimize=True)
        count += 1
    return count


def emit_legends(spec: dict) -> None:
    lines = [TAXONOMY_HEADER.rstrip(), ""]
    for kfid, kf in spec["keyframes"].items():
        lines.append(f"### {kfid} — `{kf['filename']}`")
        lines.append(f"({kf['timestamp']}, {kf['segment']})")
        lines.append("")
        lines.append("| # | Code | Category | Label | Observed Detail |")
        lines.append("|---|---|---|---|---|")
        for c in kf["callouts"]:
            lines.append(
                f"| `{c['id']}` | `{c['code']}` | {c['category']} | {c['label']} | {c['observed_detail']} |"
            )
        lines.append("")
    LEGENDS_PATH.write_text("\n".join(lines), encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--emit-legends", action="store_true")
    args = parser.parse_args()
    spec = json.loads(SPEC_PATH.read_text(encoding="utf-8"))
    n = render_all(spec)
    print(f"Rendered {n} annotated keyframes into {ANNOTATED_DIR}")
    if args.emit_legends:
        emit_legends(spec)
        print(f"Wrote {LEGENDS_PATH}")


if __name__ == "__main__":
    main()
