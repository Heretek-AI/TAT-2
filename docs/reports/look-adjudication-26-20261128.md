# #26 look adjudication record — AEM anchor, IBL default, UI prompt DELTA (2026-11-28)

**Status:** adjudication **recorded, no flips.** This is a docs-only record of
the Phase 3 GPU look measurements. It changes no default, re-scores no row, and
starts no GPU process. All numbers below are quoted from the measured session
[`docs/reports/phase3-gpu-20261128.md`](phase3-gpu-20261128.md) (§5 AEM, §6
IBL, §7 UI, §8 defaults); that report and its tracked logs under
`docs/reports/logs/p0b/{aem_meter,aem_fixed,ibl_off,ibl_ambient}/` and
`docs/reports/logs/phase3-gpu/` remain the evidence of record.

## 1. AEM — meter converges, default stays `fixed`

Measured (converged before the first shot, `P0B_SETTLE` precedes `P0B_SHOT`):

| quantity | value |
|---|---|
| attached exposure (authored night anchor) | 1.150 |
| measured scene EV100 | **−0.864** |
| bias / V3 curve at −0.864 | 0.0 / −4.0 (authored curve keys) |
| target EV100 = clamp(scene + bias + curve, −10, 1) | **−4.864** |
| adapted EV100 (converged) | **−4.864** |
| `tonemap_exposure` (converged) | **0.2617** |
| \|adapted − target\| residual | **0.000 EV** (≤ 0.001 at 3-dp log precision) |

First-pose diagnostic (start at `yaw180` instead of `gate`): EV100 −0.859 →
target −4.859 → exposure 0.2608, residual 0.000 — the meter is live, not
latched. A/B frame means (`mean601`): gate 23.49 → 8.82, upper_foyer 39.81 →
14.47, yaw180 39.10 → 13.42 — the meter path is **2.14 EV darker in
exposure** (log2(1.15/0.2617)) on these three interior views.

**Adjudication: `TAT2_AEM` stays `fixed`.** The meter reaches an exact fixed
point, but the fixed path (1.150) is 2.14 EV brighter than the metered
result; whether target −4.864 is the desired look is a separate calibration
call, and the one global `AEM_CALIBRATION` was **not** re-pinned. Owner
adjudication only — no silent flip.

## 2. IBL — measured cube darkens interiors, default stays `off`

Ambient path log line (`ibl_ambient/capture.log`):

```
TAT-2 IBL ambient: mode=ambient cubemap=cubemap_ground_floor_01 irradiance_lum=0.000770
  authored_intensity=2.000 port_scale=1.000 energy=0.001540 color=(1.7585,0.8483,0.2696)
  (flat_SkyLight_substitute=0.16 is clamp(intensity*0.08), a different quantity)
```

A/B frame means (`mean601`): gate 23.49 → 23.49 (unchanged, fog/sky/emitter
dominated), upper_foyer 39.81 → 20.47, yaw180 39.10 → 12.63 — the measured
cube (**0.001540** ≪ the 0.16 flat substitute) takes **~1.0–1.6 EV** out of
the two interior mid-tones and warms the shadows.

**Adjudication: `TAT2_IBL` stays `off`.** The A/B does not win the interior
look. This is recorded, not flipped; the one-port-scale identity and the
HDR/units code are unchanged. (Known split, not a failure: the off-path
`sky_ibl_state` reports `available=false` while the ambient path loads the
cube — sky contribution vs ambient CPU irradiance.)

## 3. UI — authored blue kept, low contrast recorded as UI2-03 DELTA

28-frame staged capture (`P5_CAPTURE_DONE ... captures=28 failures=0`; frames
staged, not a gameplay claim). The authored `#636EEC` prompt colour is bound
in the tree (`hud.gd:1692,1732`) and renders `#636eec` (delta 0).

Prompt rows (Rec. 709 text p98 vs background median; floor **4.5**):

| row | 1280×720 | Δ vs 4.5 | 1920×1080 | Δ vs 4.5 |
|---|---|---|---|---|
| crank `roi.prompt` | **3.73** | −0.77 | **4.32** | −0.18 |
| doors `roi.prompt` | **3.03** | −1.47 | **3.68** | −0.82 |

Both primary prompts are below the 4.5 floor at both sizes, and the
reference UI2-03 is itself a DELTA (dark glyph, 1–2 px outline, ~2 %
luminance separation). Binding the authored darker blue keeps the metric at
the reference's low-contrast level; it does not restore the invented
light-blue value.

**Adjudication: the 4.5 floor is unchanged and this delta is not a pass** —
it is the fidelity-correct low contrast recorded as **UI2-03 DELTA**.
No row is re-scored without GPU.

## 4. No-flip summary (avoid-pitfalls compliance)

- `TAT2_AEM=fixed`, `TAT2_IBL=off`, `TAT2_NAV=off`, `TAT2_STATETREE=off`
  remain the defaults; no `game/` source file is touched by this record
  (docs-only diff).
- The pinned `foyer_beam` pose was not moved; the KF27 `core_neutral`
  material/exposure call belongs to the #25 GPU lane, not this record.
- Any future default change requires explicit owner sign-off citing this
  record; this file must not be cited as approval for a flip.

## 5. Missing refs listed (docs-debt triage for this record)

1. **KF27 pose doc** — the side-on C_55-clear pose re-capture/re-score
   (#25) has no measured report yet; the finding so far (three of four
   wide-pose failures are pose/projection, only `core_neutral` is
   material/exposure) lives in `HANDOFF_NEXT_AGENT.md` §2 and
   `phase3-gpu-20261128.md` §4 pending the GPU lane.
2. **Cleanout live reference** — still pending (owner recording); the
   2026-11-27 canal-side clip is documented as not a valid Cleanout
   reference (`FIDELITY_GAPS.md` pending item; handoff issue #13).
3. **S12 GPU capture** — the Area7 spawn link is headless-measured
   (`s12-spawn-ab.md`) but has no GPU adjudication; S12 stays the only
   `blocked` beat (1.54 m corner-block drop vs 1.60 m tolerance).
4. **#26 linkage** — this record is the #26 adjudication artifact cited by
   `HANDOFF_NEXT_AGENT.md` §4 item 3; it must be linked from the handoff
   and `FIDELITY_GAPS.md` Phase 3-final look bullets at the next handoff
   refresh, not edited into a flip.
