# Steam-runtime tracing tranche (user-authorized; constraint lifted)

Scope: permanently-undecidable legs from INDEX (F06-58/139 hearing law, 02-14
DT glyph winner, F08-18/25 StateTree tick, 02-42 toast binding). Method:
UE4SS attempt first, GDB descriptor-walk + breakpoint second. User played
Den→mission live on the desktop session while logging was monitored.

## UE4SS attempt — BLOCKED at mod load (exact blocker)

- Bare Proton run: exe launches, proxy ignored — loaded `dwmapi.dll` is
  Proton's builtin (`/proc/<pid>/maps`), no `UE4SS.log` created.
- With `WINEDLLOVERRIDES=dwmapi=n,b` + Steam compatdata prefix: UE4SS v4.0.0
  loads (`UE4SS.log`: console created, FName constructor verified
  @`0x141128720`, engine 5.5) then **stalls forever** at
  `Waiting for object construction...` / `Still waiting for object
  construction, 6489 objects constructed so far` — log frozen at 4028 bytes
  (`06:07:39`) across ~25 min of live gameplay (menu→Den→mission→death).
  Lua mods never start (0 `[TATRETracing]` lines). Game dir restored and
  verified clean after (`dwmapi.dll`/`ue4ss/` removed, `ls` clean).
- Mod (persisted): `tools/ue4ss/mod/TATRETracing/Scripts/main.lua` — hearing,
  glyph, ClientRestart hooks + StateTree censuses. Untested live due stall.

## GDB descriptor walk — hearing impl anchored statically

Registration descriptor paired `{FuncPtr, NamePtr}` read live from
`0x1480ccb40`: `[0x144f46920, 0x1480b0028("ReportNoiseEventWithLoudness")]`.
Decompiled (one readOnly invocation each, scripts in
`tools/re/ghidra_scripts/`):

- `0x144f46920` = exec wrapper (424 B): unpacks frame params, calls impl.
- `0x144f38f20` = **impl body** (1105 B): early gate
  `if ((float)(param6 & DAT_146fdc440) <= DAT_146fef0a0) return;`
  i.e. `|Loudness| <= threshold` dropped. Live-read constants:
  mask `0x7fffffff` @`0x146fdc440`; threshold bits `0x322bcc77` @`0x146fef0a0`
  ≈ **1.01e-8**. Builds `FTATAINoiseEvent` (Location, Loudness→+0x20, Tag),
  `FUN_144f31480` registers `"HearingEvent"` stimulus (wide string in
  decompile), enqueues at sense+0x78 (stride 0x40).
- `0x144f46ad0` = `ReportNoiseEvent` exec wrapper → same impl, Loudness from
  frame slot (default path). `SpeedOfSoundSq` descriptor confirmed
  (offset `0x88` @`0x147d33448`, matches `TAT.hpp:8125`).

## Live breakpoint harvest (user in-mission)

Breakpoint @`0x144f38f20`, auto-continue, ~2 min + detached late (hits kept
logging until game exit). **113 HEARING-HITs**: Loudness (`stack6_f`)
distribution **1.0 ×43, 1.5 ×67, 0.0 ×3** (0.0 = at/below the ~1e-8 gate,
dropped by impl early-return). Emission loudness is caller-supplied
(1.0 default via `ReportNoiseEvent`, 1.5 via explicit-loudness callers);
no distance attenuation at emission — decay/range lives in sense stimulus
processing (`SpeedOfSoundSq` aging), still open for F06-58/139's decay leg.

## StateTree tick / glyph / toast — status

- Tick: stack-sampling not executed (GDB attach conflict with the still-
  attached hearing session; game then closed). F08-18/25 remain permanent.
- 02-14: deciding native function identified statically this round —
  `BPUI_InputActionIcon.UpdateInputGlyph` → `OSEInputFunctionLibrary:
  GetKeyTextForInputAction` (`OSECore.hpp:3698`); UE4SS hook on it was the
  planned capture, blocked by the UE4SS stall above.
- 02-42: `StashValueChanged` exists only in `ST_Toasts.json:16`; 0 hits in
  `TAT.hpp` — broadcaster native, no static binding found.

## Counts

Tickets flipped: **0** (hearing emission sub-leg upgraded with impl address +
threshold + live distribution; decay leg and tick remain open/permanent).
Ghidra invocations this tranche: 3 readOnly (exit 0, 6–10 s each).
