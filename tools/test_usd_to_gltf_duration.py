#!/usr/bin/env python3
"""Duration regression test for tools/usd_to_gltf.py (RE-F-04). Stdlib only.

Run with::

    python3 tools/test_usd_to_gltf_duration.py

The USD writer emits N samples at timecodes 0..N-1 with
``timeCodesPerSecond = N / authored_length``. Blender's glTF exporter writes
``seconds = frame / (render.fps * render.fps_base)`` (Blender 5.3,
``io_scene_gltf2/blender/exp/animation/keyframes.py:13``), so setting
``fps = timeCodesPerSecond`` exports ``(N-1)/N`` of the authored length.

``compute_render_fps`` must return a scene fps pair whose exported duration
``frame_span / (fps * fps_base)`` equals the authored length. Zero-span
(single-pose additive) clips keep the legacy behaviour and return ``None``.

Issue #124: ``AN_PaperStack__Unequip_Montage`` authors ``SequenceLength``
0.65 s (the played montage segment, not the linked 1.0 s sequence) while its
USDA header implies 62 / 93.84616 = 0.66066 s (+1.64 %). The producer must
prefer the dump's authored length over the USDA range; trusting the header
alone ships a ~10.7 ms slow clip and fails the 995/995 strict gate.
"""

from __future__ import annotations

import json
import math
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import usd_to_gltf  # noqa: E402  (no bpy at import time)

_compute_render_fps = getattr(usd_to_gltf, "compute_render_fps", None)
_authored_length_for_usda = getattr(usd_to_gltf, "authored_length_for_usda", None)


def exported_seconds(frame_span: float, retime: dict) -> float:
    """Seconds Blender writes for the last key: frame/(fps*fps_base)."""
    return frame_span / (retime["fps"] * retime["fps_base"])


class ComputeRenderFpsTest(unittest.TestCase):
    def helper(self, *args):
        if _compute_render_fps is None:
            self.fail(
                "usd_to_gltf.compute_render_fps is missing: the producer still "
                "sets fps=timeCodesPerSecond and exports (N-1)/N of the clip"
            )
        return _compute_render_fps(*args)

    def assert_duration(self, n, tps, first_frame, last_frame, authored=None):
        start, end = 0, n - 1
        span = last_frame - first_frame
        authored = n / tps if authored is None else authored
        retime = self.helper(tps, start, end, span)
        self.assertIsNotNone(retime)
        self.assertIsInstance(retime["fps"], int)
        self.assertGreater(retime["fps"], 0)
        self.assertGreater(retime["fps_base"], 0.0)
        self.assertAlmostEqual(retime["authored_length"], authored, delta=1e-12)
        self.assertAlmostEqual(exported_seconds(span, retime), authored, delta=1e-9)
        return retime

    def assert_authored_duration(self, tps, start, end, span, authored):
        """Same as assert_duration but through the #124 authored override."""
        retime = self.helper(tps, start, end, span, authored)
        self.assertIsNotNone(retime)
        self.assertIsInstance(retime["fps"], int)
        self.assertGreater(retime["fps"], 0)
        self.assertGreater(retime["fps_base"], 0.0)
        self.assertAlmostEqual(retime["authored_length"], authored, delta=1e-12)
        self.assertAlmostEqual(exported_seconds(span, retime), authored, delta=1e-9)
        return retime

    def test_integer_sample_rate_is_exact(self):
        # 61 samples at 61 tps -> 1.0 s; frames 0..60 span 60 intervals.
        retime = self.assert_duration(61, 61.0, 0, 60)
        self.assertAlmostEqual(exported_seconds(60, retime), 1.0, delta=1e-9)

    def test_fractional_sample_rate_is_exact(self):
        # 41 samples at 61.5 tps -> 0.6666... s (not (40/41) of it).
        retime = self.assert_duration(41, 61.5, 0, 40)
        self.assertAlmostEqual(exported_seconds(40, retime), 41 / 61.5, delta=1e-9)

    def test_two_key_clip_spanning_the_full_clip(self):
        # Sparse 2-key face clip: keys at timecode 0 and N-1.
        retime = self.assert_duration(201, 30.15, 0, 200)
        self.assertAlmostEqual(exported_seconds(200, retime), 201 / 30.15, delta=1e-9)

    def test_two_key_two_sample_clip(self):
        retime = self.assert_duration(2, 120.0, 0, 1)
        self.assertAlmostEqual(exported_seconds(1, retime), 2 / 120.0, delta=1e-9)

    def test_zero_span_single_pose_is_left_alone(self):
        # 23 additive single-pose clips legitimately export duration 0.
        self.assertIsNone(self.helper(61.5, 0, 40, 0.0))
        self.assertIsNone(self.helper(61.5, 0, 0, 0))

    def test_missing_inputs_keep_legacy_behaviour(self):
        self.assertIsNone(self.helper(None, 0, 40, 40.0))
        self.assertIsNone(self.helper(0.0, 0, 40, 40.0))
        self.assertIsNone(self.helper(61.5, None, None, 40.0))
        self.assertIsNone(self.helper(61.5, 0, 40, None))
        self.assertIsNone(self.helper(61.5, 0, 40, float("nan")))

    def test_fps_fps_base_reproduce_the_requested_rate(self):
        retime = self.helper(61.5, 0, 40, 40.0)
        self.assertAlmostEqual(
            retime["fps"] * retime["fps_base"], retime["effective_fps"], delta=1e-9
        )
        self.assertAlmostEqual(retime["effective_fps"], 40 / (41 / 61.5), delta=1e-9)

    def test_legacy_fps_equals_tps_is_short(self):
        # Red proof of RE-F-04: the pre-fix mapping exports (N-1)/N.
        n, tps = 61, 61.0
        authored = n / tps
        span = n - 1
        legacy_seconds = span / tps
        legacy_ratio = legacy_seconds / authored
        self.assertNotAlmostEqual(legacy_ratio, 1.0, delta=1e-9)
        self.assertAlmostEqual(legacy_ratio, (n - 1) / n, delta=1e-12)
        self.assertLess(legacy_seconds, authored)
        self.assertAlmostEqual((legacy_ratio - 1.0) * 100.0, -1.639344, delta=1e-5)

    def test_errors_are_one_sample_interval(self):
        # The defect is exactly one sample interval at every sample rate.
        for n, tps in ((2, 120.0), (41, 61.5), (61, 61.0), (6910, 1632.0064697265625)):
            authored = n / tps
            legacy = (n - 1) / tps
            self.assertAlmostEqual(authored - legacy, 1.0 / tps, delta=1e-12)
            retime = self.helper(tps, 0, n - 1, float(n - 1))
            self.assertAlmostEqual(
                exported_seconds(n - 1, retime), authored, delta=1e-9
            )

    # Issue #124: the authored montage segment wins over the USDA range.
    def test_paperstack_unequip_prefers_authored_segment(self):
        # Authored dump: SequenceLength 0.65 (Composite SegmentLength 0.65);
        # linked AN_PaperStack__UnEquip sequence is 1.0 s and must not win.
        # USDA header: tps 93.84616088867188, 0..61 (62 samples).
        tps = 93.84616088867188
        authored = 0.65
        usda_length = 62 / tps
        self.assertAlmostEqual(usda_length, 0.6606556, delta=1e-6)
        # USDA-only retime reproduces the defect: +1.64 % over strict 0.5 %.
        legacy = self.helper(tps, 0, 61, 61.0)
        self.assertAlmostEqual(legacy["authored_length"], usda_length, delta=1e-12)
        self.assertAlmostEqual(exported_seconds(61.0, legacy), usda_length, delta=1e-9)
        self.assertEqual(legacy.get("length_source", "usda_header"), "usda_header")
        self.assertGreater(abs(usda_length - authored) / authored, 0.005)
        # Authored override exports exactly the segment and records its source.
        retime = self.assert_authored_duration(tps, 0, 61, 61.0, authored)
        self.assertEqual(retime.get("length_source"), "authored_json")
        self.assertAlmostEqual(retime.get("usda_length", 0.0), usda_length, delta=1e-12)
        self.assertLessEqual(
            abs(exported_seconds(61.0, retime) - authored) / authored, 0.005
        )

    def test_authored_override_is_exact_for_near_miss_montages(self):
        # The next-largest drifts (all currently passing) also tighten to the
        # dump length instead of the USDA range when the override is present.
        for authored, tps, end in (
            (1.333333, 62.0, 82),
            (1.2, 61.42857360839844, 73),
            (4.353333, 116.27584838867188, 506),
        ):
            span = float(end)  # start is 0 for every shipped clip
            retime = self.assert_authored_duration(tps, 0, end, span, authored)
            self.assertEqual(retime.get("length_source"), "authored_json")

    def test_invalid_authored_falls_back_to_usda(self):
        tps, start, end, span = 61.0, 0, 60, 60.0
        for bad in (None, 0.0, -1.0, float("nan"), float("inf")):
            retime = self.helper(tps, start, end, span, bad)
            self.assertIsNotNone(retime)
            self.assertAlmostEqual(retime["authored_length"], 61 / 61.0, delta=1e-12)
            self.assertEqual(retime.get("length_source", "usda_header"), "usda_header")
            self.assertAlmostEqual(exported_seconds(span, retime), 1.0, delta=1e-9)

    def test_zero_span_ignores_authored_override(self):
        # Single-pose additive clips stay duration-0 even with a dump length.
        self.assertIsNone(self.helper(93.84616088867188, 0, 61, 0.0, 0.65))
        self.assertIsNone(self.helper(61.5, 0, 40, 0.0, 41 / 61.5))


class AuthoredLengthLookupTest(unittest.TestCase):
    def _write_dump(self, json_root: Path, rel: str, name: str, length: float):
        path = json_root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(
            json.dumps(
                [
                    {
                        "Type": "AnimMontage",
                        "Name": name,
                        "Package": "/Game/" + str(Path(rel).with_suffix("")),
                        "Properties": {"SequenceLength": length},
                    }
                ]
            ),
            encoding="utf-8",
        )
        return path

    def test_direct_mapping_prefers_segment_over_usda(self):
        if _authored_length_for_usda is None:
            self.fail("usd_to_gltf.authored_length_for_usda is missing (#124 fix)")
        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            usda = (
                tmp_path
                / "extracted"
                / "anims"
                / "usd"
                / "TAT"
                / "Content"
                / "Art"
                / "X"
                / "AN_PaperStack__Unequip_Montage.usda"
            )
            usda.parent.mkdir(parents=True, exist_ok=True)
            usda.write_text("#usda 1.0\n", encoding="utf-8")
            json_root = tmp_path / "extracted" / "json"
            self._write_dump(
                json_root,
                "Art/X/AN_PaperStack__Unequip_Montage.json",
                "AN_PaperStack__Unequip_Montage",
                0.65,
            )
            found = _authored_length_for_usda(str(usda), json_root=json_root)
            self.assertAlmostEqual(found, 0.65, delta=1e-12)

    def test_missing_dump_returns_none(self):
        if _authored_length_for_usda is None:
            self.fail("usd_to_gltf.authored_length_for_usda is missing (#124 fix)")
        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            usda = (
                tmp_path
                / "extracted"
                / "anims"
                / "usd"
                / "TAT"
                / "Content"
                / "Art"
                / "X"
                / "AN_Missing.json".replace(".json", ".usda")
            )
            usda.parent.mkdir(parents=True, exist_ok=True)
            usda.write_text("#usda 1.0\n", encoding="utf-8")
            json_root = tmp_path / "extracted" / "json"
            self.assertIsNone(_authored_length_for_usda(str(usda), json_root=json_root))

    def test_case_only_wardrobe_miss_resolves_by_stem(self):
        if _authored_length_for_usda is None:
            self.fail("usd_to_gltf.authored_length_for_usda is missing (#124 fix)")
        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            usda = (
                tmp_path
                / "extracted"
                / "anims"
                / "usd"
                / "TAT"
                / "Content"
                / "Art"
                / "Animation"
                / "Wardrobe"
                / "AN_ThiefCotter_WardrobeIdle.usda"
            )
            usda.parent.mkdir(parents=True, exist_ok=True)
            usda.write_text("#usda 1.0\n", encoding="utf-8")
            json_root = tmp_path / "extracted" / "json"
            # Lowercase directory on disk, capitalised in the USDA remainder.
            self._write_dump(
                json_root,
                "Art/Animation/wardrobe/AN_ThiefCotter_WardrobeIdle.json",
                "AN_ThiefCotter_WardrobeIdle",
                10.0,
            )
            found = _authored_length_for_usda(str(usda), json_root=json_root)
            self.assertAlmostEqual(found, 10.0, delta=1e-12)

    def test_stem_fallback_keeps_package_identity(self):
        # A same-stem dump from another package must not supply the length:
        # Art/B/AN_Idle.json is rejected for an Art/A/AN_Idle.usda clip, and
        # the case-only package drift (Art/a vs Art/A) still resolves.
        if _authored_length_for_usda is None:
            self.fail("usd_to_gltf.authored_length_for_usda is missing (#124 fix)")
        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            usda = (
                tmp_path
                / "extracted"
                / "anims"
                / "usd"
                / "TAT"
                / "Content"
                / "Art"
                / "A"
                / "AN_Idle.usda"
            )
            usda.parent.mkdir(parents=True, exist_ok=True)
            usda.write_text("#usda 1.0\n", encoding="utf-8")
            json_root = tmp_path / "extracted" / "json"
            # Wrong package only: no package-path match, so no length.
            self._write_dump(json_root, "Art/B/AN_Idle.json", "AN_Idle", 2.0)
            self.assertIsNone(_authored_length_for_usda(str(usda), json_root=json_root))
            # Correct package under a case-only drift wins over the wrong
            # package's same-stem dump (sorted order would prefer Art/B).
            self._write_dump(json_root, "Art/a/AN_Idle.json", "AN_Idle", 1.0)
            found = _authored_length_for_usda(str(usda), json_root=json_root)
            self.assertAlmostEqual(found, 1.0, delta=1e-12)

    def test_length_mirrors_parse_anim_meta_rounding(self):
        # parse_anim_meta.py stores round(length, 6); the retime target must
        # match that rounded value, not the raw dump float (e.g. 6.6666665).
        if _authored_length_for_usda is None:
            self.fail("usd_to_gltf.authored_length_for_usda is missing (#124 fix)")
        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            usda = (
                tmp_path
                / "extracted"
                / "anims"
                / "usd"
                / "TAT"
                / "Content"
                / "Art"
                / "X"
                / "AN_Face_Exp_Anger_BaseMale.usda"
            )
            usda.parent.mkdir(parents=True, exist_ok=True)
            usda.write_text("#usda 1.0\n", encoding="utf-8")
            json_root = tmp_path / "extracted" / "json"
            dump = json_root / "Art" / "X" / "AN_Face_Exp_Anger_BaseMale.json"
            dump.parent.mkdir(parents=True, exist_ok=True)
            dump.write_text(
                json.dumps(
                    [
                        {
                            "Type": "AnimSequence",
                            "Name": "AN_Face_Exp_Anger_BaseMale",
                            "Package": "/Game/Art/X/AN_Face_Exp_Anger_BaseMale",
                            "Properties": {"SequenceLength": 6.6666665},
                        }
                    ]
                ),
                encoding="utf-8",
            )
            found = _authored_length_for_usda(str(usda), json_root=json_root)
            self.assertAlmostEqual(found, 6.666666, delta=1e-12)


if __name__ == "__main__":
    unittest.main(verbosity=2)
