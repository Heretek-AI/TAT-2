# Agent 049 — Main menu / mission prep / Thieves' Den hub screens & flows

Sources: `ROSTER.md`; r2wave `INDEX.md`/`LEDGER.md`/`agent_049.md` (slice
0x1436b3bae–0x1437d1800); dumps `extracted/json/UI/Frontend/BPUI_MainMenu.json`
(35 entries), `BPUI_TitleScreen.json` (66), `UI/MissionLobby/BPUI_MissionLobby.json`
(177), `UI/Modal/BPUI_ConfirmationWindow.json`; `ST_Screens.json` keys; port
`game/src/ui/main_menu.gd` (1551 lines), `mission_prep_ui.gd` (1888),
`contract_table_ui.gd`, `game/src/missions/thieves_den_hub.gd` (211);
footage frames in `/tmp/opencode/parity-audit/agent_049/t*.jpg`
(3840×2160 master, 2255.75 s). No new r2 run: this slice is engine/Slate
registration machinery (3,367 merged `.pdata` functions, 0 `aa` seeds, no
`TAT.hpp` names per cycle5 agent_049); shipped screen logic is Blueprint
bytecode in the dumps, which r2 cannot resolve. No `aaa`/`-w`/Ghidra used.

## Census

| Surface | Shipped (dump) | Port |
|---|---|---|
| Title/login | `BPUI_TitleScreen`: StatusText "Logging in...", queue position/ETA texts, `OnLoginQueueUpdate`, `OnLoginFailed`, `OnFlowFail/StateChange`, animations | **absent** — boot goes straight to menu (`main_menu.gd:_ready`) |
| Main menu | 5× `BPUI_Button_Menu_C` in ButtonsBox slots 7,8,10,0,12 = PlayTutorial, Play, Settings, Credits, Quit (16 px slot padding); Logo `CommonLazyImage` 960×960 `T_TaT_Logo_Primary_White`; functions `UpdatePlayButtonVisibility`, `BP_GetDesiredFocusTarget` (`GetFirstVisibleChild`), `LoadThievesDenLevel`, `SwitchCameraPosition`, `OnSaveStateChanged` | same 5 rows, same strings (`ST_Screens Screen.MainMenu.*`), same slot order, logo crop fitted to KF001 fractions (`main_menu.gd:30-49,1242-1269`) |
| Quit confirm | TitleScreen owns `QuitConfirmationWindow` (`BPUI_ConfirmationWindow_C`), `OnQuitGameConfirmed`; window CDO has Confirm/Cancel text fields, `Set*Text` setters, `bAutoRestoreFocus` | title-less modal, ST body "Quit and close the game?", Yes/Cancel (`main_menu.gd:1167-1227`) — matches |
| Mission lobby/prep | 47 functions: `RefreshContract/Mission/Difficulty/Map/Player/PlayerReady/Loadout`, `Set/UpdateCountdownTime` (server world time), `TogglePlayerReady`, `PlayServerTravelCountdownSound`, matchmaking (`SetMatchmakingStatus`, `OnMatchmakingTimeout`), `LeaveLobbyConfirmed/TryLeaveLobbyExt`, `OnPragma*` backend callbacks, `OpenFriendsInvite`, `RevertToSolo`, loadout picker (`BPUI_LoadoutButton_Picker`) | solo reimplementation: 3 cards + 6 s local countdown + READY/BACK (`mission_prep_ui.gd:265-471`) |
| Den hub | BP actors: `BP_TestDecoArea_Interactable_C` ×4, `BP_ThievesDenLootDecoMgr`, phonograph, candelabra/wall-light toggles (dump-backed in port header) | `thieves_den_hub.gd` owns only deco pedestals + gramophone + 2 candelabra + wall light; rest still in `mission_controller.gd` (header admits partial seam) |
| Contract/map table | shipped flow via Den map table → lobby (footage) | `contract_table_ui.gd`: 1020×640 list+details panel → confirm → prep |

## Findings (footage ↔ shipped ↔ port)

1. **Main menu (00:00, t0.jpg).** Footage shows PLAY / SETTINGS / CREDITS / QUIT
   only — no Play Tutorial. Consistent with the decoded
   `UpdatePlayButtonVisibility` (tutorial visible iff FTUE Unstarted or
   `ShowTutorialMapAfterComplete`; both shipped flags false). Port implements
   the predicate faithfully (`main_menu.gd:1304-1336`) and
   `BP_GetDesiredFocusTarget` first-visible-child focus (`1347-1352`). ✔
2. **PLAY flow divergence (major).** Shipped `LoadThievesDenLevel` + footage
   (≈00:05–00:12 spawn in Den attic) show PLAY → Thieves' Den hub. Port
   `_launch()` (`main_menu.gd:1448-1470`) boots contract 1's mission map
   directly, skipping the Den; the code itself flags this
   `STILL_UNVERIFIED` ("shipped PLAY -> ThievesDen"). Preload overlay is
   port-only glue (no shipped counterpart in dumps).
3. **Login/title screen missing in port.** `BPUI_TitleScreen` (queue ETA,
   login-failed/offline states, flow-state changes) has no port equivalent.
   Footage begins post-login, so the queue visuals are `STILL_UNVERIFIED`
   from footage; existence/behaviour are dump-proven only.
4. **Backdrop.** Footage menu = BeautifulCorner startscreen (jeweller neon,
   idle constable). Port rebuilds it from generated level data with authored
   camera (`STARTSCREEN_CAM_*`, `main_menu.gd:54-58`); camera sway is
   port-only sinusoid (`:208-221`) vs shipped `SwitchCameraPosition` —
   trigger/animation `STILL_UNVERIFIED`. Rain intensity 1.0 is admitted
   `APPROXIMATE`/`STILL_UNVERIFIED` (`:21-25`); trim specular clamp and shop
   fill lights are port-only material fixes. `ChangeCharacter` bound-event
   delegate exists in the dump with no corresponding visible button —
   purpose `STILL_UNVERIFIED`.
5. **Mission prep (t210 ≈ 03:30).** Footage matches port/shipped copy
   exactly: location card (Constables' Guildhall splash + flavour), Mission
   "Vault Heist", "Time Limit: 120 minutes" (Novice), Contract "Contract
   Inactive / Your active contract is not available for the currently
   selected map", header "MISSION STARTING IN 5...", nameplate READY +
   "Johnny Cipher", pad prompts `[X] UNREADY` / `[B] BACK` while counting.
   Port countdown is a local 6.0 s timer (`COUNTDOWN_SECONDS`, `:183`);
   shipped `SetCountdownTime` uses `serverTravelWorldTime` — solo footage
   cannot distinguish. Port-correct details: nameplate stays READY while
   button flips to UNREADY (`:1806-1833`).
6. **Prep divergences.** (a) Port adds an `OptionButton` mission selector +
   LB/RB/Q/E cycling (`:698-704,360-366`); shipped `MissionButton` is a
   `BP_Button_Slot_C` — exact picker behaviour `STILL_UNVERIFIED`.
   (b) No matchmaking/Pragma/friends-invite/revert-to-solo/leave-confirm in
   port (single-player scope; shipped online lobby is dump-proven).
   (c) Loadout picker exists shipped-side; footage wardrobe "Edit Loadout"
   (≈02:15–02:45, t135/t150) is Den-side — prep-screen loadout editing
   `STILL_UNVERIFIED` from footage. (d) Prep skyline silhouettes are tracked
   *expansion* content (`prep_skyline.json`, gated by `ParityGovernance`),
   not shipped `MissionLobby_Geo3/Periphery` geometry. (e) Stage viewport
   floor 1280×720 is explicitly `STILL_UNVERIFIED` (`:179-181`).
7. **Den hub walk (t5–t120).** Footage interactables: map table with lamp
   ("TURN OFF", t≈30–60), decoration pedestal on chest by phonograph
   ("CHANGE DECORATION", t≈12–45), desk/ledger corner, telescope, wardrobe
   ("CUSTOMIZE LOADOUT", t120), plus grabbable dressing (bust, wanted
   posters). Port: deco pedestals anchored to the 4 authored actors with
   fail-closed count checks (`thieves_den_hub.gd:72-107`), gramophone/
   candelabra/wall-light toggle areas — but deco *content* cycles saved
   `active_decoration` as a labelled EXPANSION stand-in vs shipped
   `BP_ThievesDenLootDecoMgr` picking from saved inventory (footage goblet).
   Wardrobe/journal/black-market screens (t90 Journal/Black Market, t135+
   Wardrobe) belong to agents 052/057; flows into them from the hub are
   present (`wardrobe_ui.gd`, `ledger_ui.gd`) but layout parity not audited
   here.
8. **Contract table shortcuts invented.** `KEY_G` free-play / `KEY_C`
   cleanout (`contract_table_ui.gd:80-87`) have no dump/footage evidence —
   port-only QA seams dressed as player input. The shipped entry is the
   diegetic map table ("Prepare for Mission" prompt, `ST_ThievesDen
   CityMap.JoinLobby`); table-UI opening was not captured in sampled frames
   (`STILL_UNVERIFIED` visually, dump-supported via `BPUI_MapPreview` cite
   in port).
9. **Settings (t180/t195).** Reached in Den via pause; shipped tabs
   GENERAL/VIDEO/AUDIO/CONTROLS with LB/RB, keyboard/gamepad mapping with
   LT/RT. Port `settings_ui.gd` exists (agent 054 scope); menu-open path and
   focus restore are wired (`main_menu.gd:1271-1291`). Field-level parity
   not audited here.
10. **Credits.** Shipped button exists; port builds a modal from generated
    `DT_Credits.json` (PrimaryText/SecondaryText, ≤80 rows) with PORT COPY
    fallback lines (`main_menu.gd:1473-1551`). Shipped credits screen layout
    `STILL_UNVERIFIED` (no dump read in this pass).

## Unknowns

- Title/login queue visuals and failure/offline paths — dump-only.
- `SwitchCameraPosition` triggers; `ChangeCharacter` delegate purpose.
- Mission picker interaction shape; prep loadout editing; server vs local
  countdown ticks; matchmaking timeout copy in solo context.
- Map-table UI opening moment/copy in footage (not in sampled frames).
- Shipped credits screen; Den spawn camera/transition into hub (cut vs fade).

Frames: `/tmp/opencode/parity-audit/agent_049/t{0,5,12,30,60,90,120,135,150,180,195,210,240}.jpg`.
