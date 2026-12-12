#!/usr/bin/env python3
"""Emit ``game/data/generated/ui/post_match_tips.json`` from the shipped tip asset.

Source: ``extracted/json/UI/PostMatch/DA_PostMatchFeedbackTips.json``
(``TATPostMatchFeedbackTipDataAsset``, package
``/Game/UI/PostMatch/DA_PostMatchFeedbackTips``). The shipped asset authors
exactly one tip: a ``TipSprite`` (``.../S_ToolAbility_Mask_BreakInvisibility``)
and a ``TipText`` string entry (key ``21A42C9E4DCDC15E56842D95CDCD7225``,
``SourceString`` == ``LocalizedString`` in the dump). No value is invented:
sprite path, text key, namespace and both strings are copied verbatim, and any
unexpected extra tip field is a hard failure rather than a silent drop (the
consumer rotates by ``index % len(tips)``, so a dropped field would silently
change what the post-match screen shows).

Output schema: ``tat2.post_match_tips/1`` (registered in
``tools/generated_schemas.json`` allowed list; file not in ``required`` —
matching the other ``ui/`` payloads such as ``stealthball_array.json``, which
are allowed but not required so a clean checkout without ``normalize`` still
audits clean).

Missing-source behaviour follows ``parse_stealthball_array.py``: when the
extracted dump is absent (clean worktree), emit ``status: payload_absent``
with an empty tip list and exit 0, so ``make normalize`` still runs on a
machine without ``extracted/``. A present-but-malformed dump exits 1.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import producer_cli  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
EXTRACTED_DEFAULT = (
    ROOT / "extracted" / "json" / "UI" / "PostMatch" / "DA_PostMatchFeedbackTips.json"
)
OUT_DEFAULT = ROOT / "game" / "data" / "generated" / "ui" / "post_match_tips.json"
SCHEMA = "tat2.post_match_tips/1"
SOURCE_PACKAGE = "/Game/UI/PostMatch/DA_PostMatchFeedbackTips"
SOURCE_CLASS = "TATPostMatchFeedbackTipDataAsset"

# The only fields a shipped tip entry may carry (verified against the live
# dump). Anything else fails closed instead of being dropped silently.
TIP_TEXT_KEYS = {"Namespace", "Key", "SourceString", "LocalizedString"}
TIP_ENTRY_KEYS = {"TipSprite", "TipText"}


def _rel(path: Path, extracted_root: Path) -> str:
    """Repo-relative source label, stable across machines/worktrees."""
    try:
        return str(path.relative_to(ROOT))
    except ValueError:
        try:
            return "extracted/" + str(path.relative_to(extracted_root))
        except ValueError:
            return path.name


def _empty(status: str, reason: str, source: str) -> dict:
    return {
        "schema": SCHEMA,
        "status": status,
        "reason": reason,
        "source": source,
        "source_package": SOURCE_PACKAGE,
        "source_class": SOURCE_CLASS,
        "tips": [],
    }


def _require(cond: bool, msg: str) -> None:
    if not cond:
        raise ValueError(msg)


def _parse_tip(entry, idx: int) -> dict:
    _require(isinstance(entry, dict), f"tips[{idx}]: not an object")
    extra = set(entry) - TIP_ENTRY_KEYS
    _require(not extra, f"tips[{idx}]: unhandled field(s) {sorted(extra)}")
    sprite = entry.get("TipSprite") or {}
    _require(isinstance(sprite, dict), f"tips[{idx}].TipSprite: not an object")
    sprite_path = str(sprite.get("AssetPathName", ""))
    _require(sprite_path != "", f"tips[{idx}].TipSprite.AssetPathName: empty")
    text = entry.get("TipText") or {}
    _require(isinstance(text, dict), f"tips[{idx}].TipText: not an object")
    text_extra = set(text) - TIP_TEXT_KEYS
    _require(
        not text_extra, f"tips[{idx}].TipText: unhandled field(s) {sorted(text_extra)}"
    )
    source_string = str(text.get("SourceString", ""))
    _require(source_string != "", f"tips[{idx}].TipText.SourceString: empty")
    return {
        "sprite_ue_path": sprite_path,
        "sprite_sub_path": str(sprite.get("SubPathString", "")),
        "text_namespace": str(text.get("Namespace", "")),
        "text_key": str(text.get("Key", "")),
        "text_source": source_string,
        "text_localized": str(text.get("LocalizedString", "")),
    }


def _build(src: Path, extracted_root: Path) -> tuple[dict, int]:
    try:
        data = json.loads(src.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001
        return _empty(
            "payload_malformed", f"source unreadable: {exc}", _rel(src, extracted_root)
        ), 1
    try:
        _require(
            isinstance(data, list) and len(data) == 1,
            "top-level: expected exactly 1 export",
        )
        asset = data[0]
        _require(isinstance(asset, dict), "export[0]: not an object")
        _require(
            str(asset.get("Type", "")) == SOURCE_CLASS,
            f"export[0].Type: expected {SOURCE_CLASS}",
        )
        _require(
            str(asset.get("Package", "")) == SOURCE_PACKAGE,
            "export[0].Package: mismatch",
        )
        props = asset.get("Properties") or {}
        _require(isinstance(props, dict), "Properties: not an object")
        extra_props = set(props) - {"Tips"}
        _require(
            not extra_props, f"Properties: unhandled field(s) {sorted(extra_props)}"
        )
        raw_tips = props.get("Tips") or []
        _require(isinstance(raw_tips, list), "Properties.Tips: not a list")
        tips = [_parse_tip(entry, i) for i, entry in enumerate(raw_tips)]
    except ValueError as exc:
        return _empty("payload_malformed", str(exc), _rel(src, extracted_root)), 1
    return {
        "schema": SCHEMA,
        "status": "payload_present",
        "reason": f"{len(tips)} authored tip(s)",
        "source": _rel(src, extracted_root),
        "source_package": SOURCE_PACKAGE,
        "source_class": SOURCE_CLASS,
        "tips": tips,
    }, 0


def _run(out: Path, src: Path, extracted_root: Path) -> int:
    if not src.is_file():
        doc = _empty(
            "payload_absent",
            "source dump missing; run the extractor first (clean worktree)",
            _rel(src, extracted_root),
        )
        code = 0
    else:
        doc, code = _build(src, extracted_root)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(
        json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    print(
        f"parse_post_match_tips: status={doc['status']} tips={len(doc['tips'])} out={out}"
    )
    return code


def main(argv: list[str] | None = None) -> int:
    import argparse

    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument(
        "--extracted",
        default=str(ROOT / "extracted"),
        help="extracted root (default: <repo>/extracted)",
    )
    ap.add_argument(
        "--out-dir",
        type=Path,
        default=OUT_DEFAULT.parent,
        help=f"output directory (default: {OUT_DEFAULT.parent})",
    )
    ap.add_argument(
        "--check",
        action="store_true",
        help="read-only: build into a temp dir and byte-compare against --out-dir",
    )
    args = ap.parse_args(argv)
    extracted_root = Path(args.extracted)
    src = extracted_root / "json" / "UI" / "PostMatch" / "DA_PostMatchFeedbackTips.json"
    if args.check:
        return producer_cli.check_build(
            lambda tmp: _run(tmp / OUT_DEFAULT.name, src, extracted_root),
            args.out_dir,
            "parse_post_match_tips",
        )
    return _run(args.out_dir / OUT_DEFAULT.name, src, extracted_root)


if __name__ == "__main__":
    raise SystemExit(main())
