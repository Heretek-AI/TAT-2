# REAP-UI — RE dossier (cycle6, FIRST phase)

Scope lane: `game/src/ui/**` + `game/src/core/foyer_dressing.gd` (signs only).
Worktree `cycle6-reap-ui` @ `98523f91`. **No game code edited by this phase.**
Evidence sources only: `TAT.hpp` (CXX dump, 14,341 lines, in main checkout's
`tools/ue4ss/output/CXXHeaderDump/`), `CommonUI.hpp` (same dump),
`extracted/json/**` (main checkout, gitignored here), `docs/PLUGIN_AUDIT.md`
rows CommonUI/ModelViewViewModel(+Preview)/Text3D/ElectraPlayer/ElectraCDM/
MfMedia, live port files in this worktree.

> Path note: in this worktree `extracted/` and `TAT.hpp` do **not** exist
> (both gitignored; they live in the main checkout). All JSON/TAT
> line refs below were verified live against that main-checkout evidence.
> `game/data/generated/videos.json` likewise absent here, present in main
> checkout (15 entries, verified).

PLUGIN_AUDIT claims re-verified: CommonUI PARTIAL (:67, :188-194), MVVM
PARTIAL (:88, :348-353), MVVMPreview EDITOR-ONLY (:89, :355-357), Text3D
PARTIAL (:119, :619-624), ElectraPlayer/ElectraCDM/MfMedia DISPOSITIONED-STUB
(:71-72, :216-230, :337-341). All still accurate at the headline level; two
material corrections inside: (1) the authored `BP_GetDesiredFocusTarget`
logic **is** recoverable from JSON locals (not "not extractable");
(2) electra `.ogv` files **do exist** (15) in the main checkout — playback
blocked solely for want of a consumer node.

---

## (a) CommonUI / Activatable

### a.1 `UTATActivatableWidget` — TAT.hpp:8301-8306 (verbatim)

```
8301: class UTATActivatableWidget : public UCommonActivatableWidget
8302: {
8303:     ETATActivatableWidgetInputMode InputMode;     // 0x0421 (size: 0x1)
8304:     EMouseCaptureMode GameMouseCaptureMode;       // 0x0422 (size: 0x1)
8305:
8306: }; // Size: 0x428
```

- Base: `UCommonActivatableWidget`. Own members: exactly two (8303-8304).
  **No methods, no overrides declared in TAT.hpp** — the class is a data
  carrier; all behaviour is inherited CommonUI + per-BP overrides.
- Enum (TAT_enums.hpp:162-168): `Default=0, Menu=1, Game=2, All=3,
  _MAX=4`.
- Subclasses in TAT.hpp: `UTATSocialFriendsList` :12600,
  `UTATSystemMessageActivatableWidget` :13027 (only
  `SetSystemMessage(FText)` :13030), `UTATTitleScreenWidget` :13207
  (`_flowState` :13210, `_loginFailedMessageDuration` :13211 — login flow,
  not focus logic).

### a.2 `UTATActionRouter` + queue hierarchy (all hits)

```
8297: class UTATActionRouter : public UCommonUIActionRouterBase
8298: {
8299: }; // Size: 0x170
```

Empty subclass — no TAT-added actions/members in the dump. Base shape
CommonUI.hpp:818-820 (`ULocalPlayerSubsystem`, size 0x170) — also empty in
dump (engine-internal router; see a.3 note).

Queue hierarchy:

| class | TAT.hpp | base | own content |
|---|---|---|---|
| `UTATUIQueue` | 13845-13855 | `UObject` | `_controller`:13847, `_actions`:13848, `_currentIndex`:13849; `Run()`:13851, `Create(PC)`:13852, `AddInstantAction_Dynamic`:13853, `AddAction`:13854 |
| `UTATUIQueueAction` | 13857-13859 | `UObject` | empty (size 0x28) |
| `UTATActivatableWidgetQueueAction` | 8308-8310 | `UTATUIQueueAction` | empty (size 0xA0) |
| `UTATDynamicDelegateQueueAction` | 9439-9446 | `UTATUIQueueAction` | `_delegate`:9440(?), `TATDynamicQueueDelegate()`:9441 |
| `UTATScreenQueueAction` | 12471-12473 | `UTATUIQueueAction` | empty (size 0x90) |
| `UTATSimpleDelegateQueueAction` | 12562-12564 | `UTATUIQueueAction` | empty (size 0x38) |
| `UTATToastQueueAction` | 13225-13229 | `UTATUIQueueAction` | `Create(FText, FGameplayTag)`:13228 |
| `UTATUIQueueUtils` | 13861-13865 | `UBlueprintFunctionLibrary` | `AddSystemMessageAction`:13864 |

`TATUIActivatableWidgetBase`: **0 hits** in TAT.hpp (grep verified; the name
does not exist). Analogous real names: `UCommonActivatableWidget`
(CommonUI.hpp:177), `UTATActivatableWidget` (TAT.hpp:8301).

Other CommonUI-family hits in TAT.hpp (complete grep for
`CommonActivatableWidget|UCommonUIActionRouterBase|UCommonUserWidget|
UCommonActivatableWidgetContainerBase|Switcher`):

- `ATATUIInteractable` :6773 — `CommonUIWidgetClass` :6775,
  `CommonUILayerTag` :6776, `_commonUIWidget` :6786,
  `_OnCommonUIWidgetCreated` :6797, `_OnCommonUIWidgetClosed` :6798.
- `UTATLayoutSubsystem : UGameInstanceSubsystem` :10550 —
  `PushWidget(ULocalPlayer*, FGameplayTag Layer, TSubclassOf<UCommon-
  ActivatableWidget>)` :10554, `PopWidgetsByClass` :10555,
  `PopWidget(UCommonActivatableWidget*)` :10556, `GetPlayerLayout` :10557.
- `UTATLayoutWidget : UCommonUserWidget` :10560 —
  `_layers: TMap<FGameplayTag, UCommonActivatableWidgetContainerBase*>`
  :10562, `GetActiveWidgetOfLayer` :10664(?)/:10564,
  `_RegisterLayer` :10565.
- `UTATTabList : UCommonTabListWidgetBase` :13039, `ButtonWidgetType:
  TSubclassOf<UCommonButtonBase>` :13041.
- `UTATTabSwitcher : UCommonActivatableWidgetSwitcher` :13045 (empty).
- `UTATTutorialAction_SwallowBackAction` :13587 — `TSoftClassPtr<
  UTATActivatableWidget> WidgetClass` :13589.
- `UTATTutorialCondition_IsWidgetActive` :13712 —
  `TSoftClassPtr<UCommonActivatableWidget> WidgetClass` :13714.
- `UTATUserSettingsInputAnyKey : UCommonActivatableWidget` :14042 —
  `OnKeySelected` delegate+method :14044-14045,
  `OnKeySelectionCanceled` :14046-14047, `__DelegateSignature`s :14049-14050.
- `UTATScreenWidget : UTATUserWidget` :12475 — **the parallel screen stack**
  (not CommonUI): `IgnoreMoveInput` :12477, `IgnoreLookInput` :12478,
  `ShowMouseCursor` :12479, `AutoSetGameAndUIInputModeOnShow` :12480,
  `DisableAbilitySystem` :12481, `OverrideAkState` :12482,
  `AkStateWhileOnTopOfStackOverride` :12483; `AddScreen` :12488,
  `RemoveScreen` :12486, `IsInScreenStack` :12487,
  `_OnScreenOnTopOfStack` :12491, `_OnScreenRemovedFromTopOfStack` :12490,
  `_InitializeFocus` :12493.
- `UTATUIFunctionLibrary` :13813 — `RegisterActionBinding(UCommonUserWidget*,
  FTATUIActionBindingArgs)` :13822, `UnregisterActionBinding` :13816,
  `SetActionBindingDisplayName` :13819, `SetActionBindingDisplayInActionBar`
  :13820, `GetFirstVisibleChild(UPanelWidget*)` :13839 (see a.4),
  `GetGridPanelIndexWithDirectionalOffset` :13838,
  `GetNextIndexWrapped` :13836(?), grid helpers :13830-13838.
- `FTATUIActionBindingArgs` :4052-4061 — `InputAction` :4054, `InputEvent`
  :4055, `OnExecute` :4056, `TATUIActionDelegate()` :4057,
  `bDisplayInActionBar` :4058, `DisplayNameOverride` :4059.

`OnActivate/OnDeactivate/GetDesiredFocusTarget/NativeOn*` grep over all of
TAT.hpp: **no** `NativeOn*`, no `OnActivateWidget` overrides declared on any
TAT class. The only activation-named TAT methods are the layout/interactable
ones above. Everything else is inherited CommonUI surface (a.3).

### a.3 `UCommonActivatableWidget` API surface USED (evidenced only)

From CommonUI.hpp:177-213 (base class of 8301):

Members: `bIsBackHandler`:179, `bIsBackActionDisplayedInActionBar`:180,
`bAutoActivate`:181, `bSupportsActivationFocus`:182, `bIsModal`:183,
`bAutoRestoreFocus`:184, `bOverrideActionDomain`:185, `InputMapping`:186,
`InputMappingPriority`:187, `ActionDomainOverride`:188,
`BP_OnWidgetActivated` delegate :189, `OnWidgetActivationChanged`:190,
191-192 deactivated pair, `bIsActive`:193, `VisibilityBoundWidgets`:194,
`bSetVisibilityOnActivated/ActivatedVisibility`:195-196,
`bSetVisibilityOnDeactivated/DeactivatedVisibility`:197-198.

Methods: `ActivateWidget`:212, `DeactivateWidget`:204, `IsActivated`:202,
`GetDesiredFocusTarget`:203, `BP_GetDesiredFocusTarget`:210,
`BP_OnActivated`:208, `BP_OnDeactivated`:207, `BP_OnHandleBackAction`:206,
`BP_GetDesiredInputConfig`:209, `RequestRefreshFocus`:201,
`ClearFocusRestorationTarget`:205, `BindVisibilityToActivation`:211,
`SetBindVisibilities`:200. Base of that: `UCommonUserWidget:UUserWidget`
(CommonUI.hpp:877-885) — `bDisplayInActionBar`:879, `bConsumePointerInput`:
880, `SetConsumePointerInput`:883.

Evidence that TAT *uses* it (not just inherits): authored BP overrides
found in JSON (a.4): `BP_GetDesiredFocusTarget` ×13 widgets,
`BP_OnActivated` ×15, `BP_OnDeactivated` ×11, `BP_OnHandleBackAction` ×3;
CDO property sets: `InputMode` (a.1 enum) on 5 widgets,
`bAutoRestoreFocus=true` on 4, `bIsBackHandler=true` on 8 (a.4 table);
native consumers: `UTATLayoutSubsystem.PushWidget/PopWidget(s)` :10554-10556,
`ATATUIInteractable._OnCommonUIWidgetCreated/Closed` :6797-6798,
`FTATUIActionBindingArgs`→`RegisterActionBinding` :4052/:13822 (input
router binding), `UTATTutorialCondition_IsWidgetActive.WidgetClass`
:13714 (activation query), `UTATUserSettingsInputAnyKey` :14042 directly
extending `UCommonActivatableWidget` bypassing the TAT subclass.

What the dump does **not** prove: `ActivateWidget()` internals (focus grab
order, visibility application) — engine C++, no source. Semantics below are
limited to names + authored overrides + CDO flags. Anything about *when*
activation fires beyond `bAutoActivate`/`bSupportsActivationFocus` flags is
STILL_UNVERIFIED.

### a.4 Authored UMG/BP data — `extracted/json/UI/**`

There is **no BP function-graph / K2Node statement dump** in extracted JSON:
each widget JSON is a flat object list (`WidgetBlueprintGeneratedClass`,
`Default__…_C` CDO, widget instances, `Function` entries with
`SuperStruct` + `ChildProperties` locals only). Override *existence* and
*local variables* are proven; node-level wiring is **not** in the extract.
That is a hard limit — see UNKNOWNs.

**15 widgets** subclass `Class'TATActivatableWidget'` (SuperStruct of the
generated class): CharacterCustomization, LoadoutPicker,
GameCredits_Activatable, MainMenuCreditsScreen, MainMenu, MissionLobby,
ConfirmationWindow, BlackMarket, Ledger, Progression, SettingsMenu,
Settings_Audio, Settings_General, Settings_Input, Settings_Video.
CDO sets (verified per-file): `InputMode=Menu` on CharacterCustomization,
MainMenu, MissionLobby, Ledger, SettingsMenu (5); `bAutoRestoreFocus=true`
on CharacterCustomization, MainMenu, ConfirmationWindow, BlackMarket (4);
`bIsBackHandler=true` on CharacterCustomization, LoadoutPicker,
MainMenuCreditsScreen, MissionLobby, Ledger, SettingsMenu (6 sets shown;
LoadoutPicker CDO carries it). SystemMessageActivatableWidget's Super is
`TATSystemMessageActivatableWidget` (TAT.hpp:13027) — second-level subclass,
also carries `BP_GetDesiredFocusTarget`.

**`BP_GetDesiredFocusTarget` overrides — 13 + 1 radial:**

| widget JSON | locals beyond `ReturnValue` | interpretation |
|---|---|---|
| `Frontend/BPUI_MainMenu.json` | `CallFunc_GetFirstVisibleChild_ReturnValue` | **real logic**: return first visible child of a panel (native `UTATUIFunctionLibrary::GetFirstVisibleChild` TAT.hpp:13839) |
| `MissionLobby/BPUI_MissionLobby.json` | `CallFunc_IsVisible_ReturnValue` | conditional (visibility-gated target) |
| `Settings/BPUI_Settings_Input.json` | `CallFunc_GetAllEntries_ReturnValue`, `CallFunc_Array_Get_Item` | first entry of list |
| CharacterCustomization, LoadoutPicker, SystemMessageActivatableWidget, BlackMarket, Progression, Settings_Audio, Settings_General, Settings_Video | *(none)* | stub override — no locals; graph body UNKNOWN (likely `ReturnValue = self`/default). Do not claim logic. |
| `Radial/BPUI_RadialWidget.json` | `GetDesiredFocusTarget` (no BP_ prefix, no SuperStruct, `FUNC_Public` vs others' `FUNC_Protected`) | separate native-style event; locals none |

MainMenu concrete chain (fully evidenced): CDO `InputMode=Menu`
(`BPUI_MainMenu_C` Default__ entry), `bAutoRestoreFocus=true`,
`bIsFocusable=true`; `ButtonsBox` (VerticalBox) Slots order =
`VerticalBoxSlot_7`(PlayTutorial) → `_8`(Play) → `_10`(Settings) →
`_0`(Credits) → `_12`(Quit); `BP_GetDesiredFocusTarget` local
`CallFunc_GetFirstVisibleChild_ReturnValue` ⇒ desired focus = first
*visible* button in that authored order (PlayTutorial, unless hidden —
`UpdatePlayButtonVisibility` function exists :20 in same JSON; BP_OnActivated
also overridden :15). Neighbour navigation among buttons is engine/CommonUI
default (no authored FocusNeighbour data anywhere in the extract —
UNKNOWN beyond default traversal).

`BP_OnHandleBackAction` overrides (3, all with content): MissionLobby
(no locals), Ledger (`CallFunc_GetIsTutorialComplete_tutorialComplete` —
tutorial-gated back), SettingsMenu (13 locals incl.
`CallFunc_PushWidget_ReturnValue`, `CallFunc_IsDirty_*` ×2 — dirty-check
before back). Back-routing is therefore per-widget authored logic, not a
global Escape→close convention.

### a.5 `focus_nav.gd` (game/src/ui/focus_nav.gd, 291 lines) vs evidence

Per-function verdict (line = function start):

| fn (lines) | claim in file | evidence verdict |
|---|---|---|
| header 3-25 | "authored focus graph is per-widget … not extractable as a neighbour table; tree-order ring linking is the port's reconstruction" | **Half-contradicted.** Per-widget: TRUE (a.4). "Not extractable": FALSE for the initial-target half — MainMenu/Settings_Input/MissionLobby logic is recoverable from locals (GetFirstVisibleChild / first entry / IsVisible gate). Neighbour-table half: TRUE (no neighbour data in extract). |
| `focusable_controls` 48-53, `_collect` 58-72 | tree-order visible+enabled collection | **Invented traversal.** No authored equivalent; visibility skip loosely parallels `GetFirstVisibleChild`'s "first *visible*" but tree-order≠authored slot order in general. |
| `link_ring` 79-98 | wrap ring, all 4 axes same ring | **Invented.** No wrap-around evidence anywhere; contradicted in spirit by authored model (activation-focus target + engine default traversal, no ring). |
| `link_grid` 104-152 | row/col wrap grid | **Invented.** Zero consumers found in `game/src` (grep: only definition). Dead invention. |
| `install` 158-161 / `install_and_focus` 167-171 / `focus_first` 175-180 | link + grab `controls[0]` | `controls[0]` grab **matches** MainMenu pattern (first visible) structurally, but via tree order, not authored ButtonsBox order; and applied to *every* screen unconditionally, whereas authored overrides exist on only 13/15+ widgets and vary. |
| `mark_escape_consumed` 188-189 / `escape_consumed_this_frame` 195-196 + `_escape_consumed_frame` 31-41 | HUD pause-poll suppression stamp | **Port-only glue, no shipped counterpart.** Not contradicted (no shipped HUD pause poll evidenced either way) but unanchored; shipped back-routing is per-widget (a.4), making a global stamp the wrong shape. |
| `remember` 202-212 / `restore` 220-226 / `remembered` 231-232 | save/restore focus owner around modal | **Matches** `bAutoRestoreFocus` flag semantics (CommonUI.hpp:184; CDO=true on 4 widgets) — the *mechanism* (manual remembered var) is port glue, the *behaviour* is authored. But: authored is opt-in per widget; port applies unconditionally via callers. |
| `release_if_inside` 239-250 | release focus on close | Port glue; parallels `DeactivateWidget`+`ClearFocusRestorationTarget` (CommonUI.hpp:204-205) but unconditional. |
| `ring_map` 257-266 / `ring_is_complete` 273-291 | diagnostic + "no dead end" contract | **Invented contract.** No authored dead-end prohibition; zero consumers in `game/src` (only a comment ref in progression_ui.gd:163). The `tests/test_focus_walk.gd` cited at :16 does not exist (find: no match). |

Consumer surface: 87 `FocusNav` call sites across 12 UI files
(clue_reader, contract_table, hud×3 site-groups, ledger, main_menu,
map_clues_overlay, mission_prep, post_match, progression, settings,
tutorial, wardrobe). `install`/`install_and_focus` are load-bearing;
`link_grid`/`ring_map`/`ring_is_complete` have **no** callers.

### a.6 Brief: `input_glyphs.gd` (613 lines), `umg_layout_builder.gd` (160 lines)

**input_glyphs.gd** — claims mostly anchored, keep-shaped:

- Header :3-10 cites `UOSEInputFunctionLibrary::GetKeyTextForInputAction()`
  + `DT_InputKeysToGlyphs` 132 rows — **verified**: DT JSON has exactly
  132 `Rows` (`KeyName`/`GlyphIcon` `PaperSprite'S_Controller_…'`), loaded
  at :74-94. `BPUI_InputActionIcon::_OnInputHardwareTypeChanged` device
  re-render :8-9 — consistent with `note_event`/`set_device` :119-150
  (labelled Port-only glue, honest).
- `text()` :198 Steam-anchored to OSE fn (no TAT.hpp line exists — OSE
  plugin header not in dump scope; acceptable, cited).
- Touch device :23-28 correctly labelled port-only (no shipped mobile UI).
- `format_legacy` :241 / `format_legend` :263 labelled Port-only helpers.
- Verdict: **no fabricated mass found**; claims ⊆ evidence. Not a reap
  target beyond keeping labels honest. (Full per-fn audit out of brief.)

**umg_layout_builder.gd** — honest stub, zero consumers:

- Header :2-8 claims "faithful copy … never invents layout"; every fn
  labelled `## Port-only:` (:35,44,66,79,133) with "no runtime consumer in
  game/src (probe only)" — **verified**: grep
  `UmgLayoutBuilder|umg_layout_builder` over `game/src` = 0 hits outside
  the file itself. TYPE_MAP :16-32 covers 15 container/text types only;
  `supports()` :38 / `unsupported_types()` :47 are correctly conservative.
- Verdict: **dead but honestly labelled** — cut candidate under REAP rules
  ("Cut > keep", inert dead code deleted) unless a consumer is planned.
  Not fabricated behaviour; just unused.

---

## (b) MVVM / Progression

### b.1 `UTATCharacterProgressionViewModel` — TAT.hpp:8809-8832 (verbatim shape)

```
8809: class UTATCharacterProgressionViewModel : public UObject
8810: {
8811:     FTATCharacterProgressionViewModelOnLootChanged OnLootChanged;        // 0x0028
8812:     void OnDataChangedProxyEvent();
8813:     FTATCharacterProgressionViewModelOnMoneyChanged OnMoneyChanged;      // 0x0038
8814:     void OnIntDataChangedProxyEvent(int32 NewValue);
8815:     FTATCharacterProgressionViewModelOnUpgradeCurrencyChanged OnUpgradeCurrencyChanged; // 0x0048
8816:     void TATUpgradeCurrencyChanged(FGameplayTag currency, int32 Value);
8817:     class UTATSaveGame* _saveGame;                                       // 0x0058
8818:
8819:     void OnIntDataChangedProxyEvent__DelegateSignature(int32 NewValue);
8820:     void OnDataChangedProxyEvent__DelegateSignature();
8821:     void GetXP();
8822:     void GetUpgradeCurrency(FGameplayTag currencyTag);
8823:     void GetTotalLootValue(const class UObject* contextObject);
8824:     void GetSaveId();
8825:     void GetMoney();
8826:     void GetMatchCount();
8827:     void GetLoot();
8828:     void GetLastActiveContract();
8829:     void GetCharacterType();
8830:     void _OnCharacterProgressionUpgradeCurrencyChanged(FGameplayTag, int32);
8831: }; // Size: 0x68
```

Base `UObject` — **no `UMVVM*` base anywhere**: grep `UMVVM` over TAT.hpp =
0 hits (verified). PLUGIN_AUDIT :351-352 claim stands. Holding ref:
`_characterProgressionProxies: TMap<FTATCharacterSaveId,
UTATCharacterProgressionViewModel*>` :12349 (in UTATSaveGame region).
Delegate typedefs `FTATCharacterProgressionViewModelOn*` appear only at
8811/8813/8815 — underlying signature structs not in TAT.hpp dump
(engine/plugin headers outside TAT module; STILL_UNVERIFIED bodies).

VM getter surface (10): XP, UpgradeCurrency, TotalLootValue, SaveId,
PossibleContracts, Money, MatchCount, Loot, LastActiveContract,
CharacterType. Change events (3): loot, money(int), upgrade-currency(tag,int).

Save-backed accessor corroboration (UTATSaveGame :12283): `GetXP` :12827?,
`GetMoney`, `GetLastActiveContract`, `GetContractState(FGameplayTag)`,
`GetContracts`, `OnContractsChanged`, `OnLastActiveContractSet` — the VM is
a thin proxy over UTATSaveGame (field `_saveGame`:8817).

### b.2 `progression_ui.gd` (665 lines) vs VM + BPUI_Progression evidence

Authored widget facts (JSON-verified): `BPUI_Progression` Super=
`TATActivatableWidget`; children `BPUI_XPBar`, `ContractList`
(CommonTileView, `EntryWidgetClass=BPUI_Progression_Contract`, Entry
1600×1000, horizontal), `StatList` (CommonTileView,
`EntryWidgetClass=BPUI_Progression_Stat`, Entry 1024×256); class props
`NumEmptyBookends`, `NumContracts` (ints). Functions:
`RefreshLevel` (locals: `CallFunc_BP_GetXP_ReturnValue`,
`CallFunc_BP_GetLevel_ReturnValue`, dynamic cast to TATPlayerController,
`GetLocalPlayerSubSystemFromPlayerController` — i.e. reads VM/PC subsystem),
`RefreshStatEntries`, `InitializeStatEntry`, `RefreshContractEntries`
(locals incl. `CallFunc_GetContracts_ReturnValue`, spawn-object loops,
`NumContracts`/`NumEmptyBookends` bookend padding), `InitializeContractEntry`,
`ShouldUpdateFromBackend`, `BP_OnActivated`, `BP_OnDeactivated`,
`BP_GetDesiredFocusTarget` (stub, no locals).
`BPUI_Progression_Stat` (Super `TATButton`): props `Icon`, `NameText`,
`ValueText`, `StatTag`(FGameplayTag struct), `StatValue`(int).
`BPUI_Progression_Contract` (Super `TATButton`): props `TitleText`,
`NumberText`, `StatusText`, `ContractTag`, `ContractState`(enum),
`ContractNumber`(int), `CompleteStatusColor`/`ActiveStatusColor` (CDO:
Complete `#949496`, Active `#99D8E5`), `Scalar=0.2`.

| progression_ui.gd section/fn (lines) | VM evidence | BPUI evidence | verdict |
|---|---|---|---|
| header :3-20 (claims BPUI_Progression + _Contract/_Stat counterparts) | — | widgets exist as above | TRUE |
| `_build_level_block` :207-230 (LevelLabel + XpBar + tally) | `GetXP` :8821 | `BPUI_XPBar` child; `RefreshLevel` | **mapped** |
| `_refresh_level` :250-262 (level text, ratio, MaxLevel) | `GetXP` :8821 | `RefreshLevel` locals BP_GetXP/BP_GetLevel | **mapped** (tally "in/needed" format UNKNOWN — no string evidence) |
| `_refresh_stats` :270-289 (StealthKOs/CluesFound/KeysFound from GameState counters) | **NONE** — VM has no per-run counters (loot/money/XP only) | Stat rows are `StatTag`-keyed (`StatValue` int, `NameText`/`ValueText`); tag *values* UNKNOWN in extract (CDO StatTag=None) | **fabricated data source**: GameState counters relabelled as authored stats; header :265-267 honestly admits omission of real counters but still prints invented pairings |
| TotalAssets row :281-289 (`SaveSystem.get_currency`) | `GetMoney` :8826 (+ `OnMoneyChanged` :8813) | no TotalAssets widget prop found | **mapped to VM** (money), label unverified |
| `_refresh_contracts` :307-340 (1..16 sweep, Complete/InProgress) | `GetPossibleContracts` :8825, `GetLastActiveContract` :8829; SaveGame `GetContractState`/`GetContracts` | `ContractList` tile view; `RefreshContractEntries`+bookends; Contract props incl. colours CDO | **partially mapped**: list+states authored; the **1..16 order sweep + `completed_contracts` dict shape is port-invented** (authored key is `FGameplayTag` contracts, UTATSaveGame `GetContracts`); colours not ported (port uses own GREEN/TEAL) |
| `_refresh_unlocks` :347-376 + `_unlock_row` :380-412 (next-5 ladder from DA_UnlockableContentEntries) | **NONE** — no unlock getter on VM; `GetUpgradeCurrency` :8822 unused | DA asset exists in Progression folder; but no unlock section exists in BPUI_Progression children (only XPBar/ContractList/StatList) | **fabricated section**: authored screen has no unlocks block; ladder is BlackMarket data transplanted |
| `_thief_lbl` header :153-159, `_display_name` :481-484 | `GetCharacterType` :8830 / `GetSaveId` :8824 (no name getter) | no name widget in BPUI_Progression children | **weak**: VM has character *type*, not display name; port uses GameState name — unproven pairing |
| standalone panel chrome :112-203 (`PANEL_MIN_SIZE`, dim, scroll, Back) | — | BPUI_Progression is an activatable *tab* (Ledger hosts it; `BPUI_Ledger` exists, Super=TATActivatableWidget, `BP_OnHandleBackAction` tutorial-gated) | **EXPANSION** (self-labelled :29, :77-79) — honest, but per reap rules expansion ≠ shipped; cut candidate |
| `XpBar` inner class :612-665 (skewed bar) | `GetXP` :8821 | `BPUI_XPBar` exists; skew geometry UNKNOWN | port-dressed; ratio data mapped, visuals invented |

**Summary (b):** VM-mapped: XP/level, money, contracts(tags). **No VM
evidence (fabricated/hand-built beyond VM)**: per-run stat trio
(takedowns/clue_facts/stolen_keys), unlocks ladder section, display-name
header, standalone-panel chrome, tally string format, contract order sweep
shape. The 3 VM change delegates (loot/money/upgrade-currency) have **no
port counterpart** — port polls SaveSystem on open (`_refresh` :237) instead
of subscribing; behaviourally equivalent at open-time, divergent live.

---

## (c) Text3D

### c.1 `BP_SignPlate3D` in extracted JSON — fully authored, 16 instances

Template (`Art/Environment/Props/Streets/CitySignage/BP_SignPlate3D.json`,
10 objects): SCS root → `SM_SignPlateB` (StaticMeshComponent → default mesh
`SM_SignPlateD`, scale 1.5) → `Text3D` (Text3DComponent, entry [9]:
`Bevel=2.0 Linear`, `BevelSegments=1`, Front `MI_Diamond`, Bevel/Extrude/
Back `MI_MetalTile`, Font `JosefinSlab-Bold`, `Typeface=Default`,
H/V alignment Center, `RelativeRotation Yaw=-90°`, `RelativeScale3D=0.25`).

Instances (`Maps/Buildings/Guildhall/Building_Guildhall_POI.json`, 9241
objects): **16** `BP_SignPlate3D_C` actors (indices 1422-1437; `_0,_10,_12,
_14,_15,_16,_17,_18,_19,_20,_3,_4,_5,_7,_8,_9`). Each has a `Text3DComponent`
(9047-9062) with authored `CultureInvariantString`:

`_0`="WC" (9047) · `_10`="LOUNGE" (9048) · `_12`="Archives" (9049) ·
`_14`="Kitchen" (9050) · `_15`="Kitchen" (9051) · `_16`="WC" (9052) ·
`_17`="Basement" (9053) · `_18`="Exit" (9054) · `_19`="Basement" (9055) ·
`_20`="Basement" (9056) · `_3`="Office" (9057) · `_4`="LIBRARY" (9058) ·
`_5`="Basement\r\n Stairs" (9059) · `_7`="Kitchen" (9060) ·
`_8`="First Floor" (9061) · `_9`="First Floor" (9062).

Per-instance overrides (verified): materials `MI_BrassTile` (Front/Bevel/
Extrude/Back) on 14/16; `MI_MetalTile` Front on `_18`/`_8`; `_4` adds
`Extrude=20.0, Bevel=1.0`; `RelativeLocation` mostly `(0,3,0)` cm, variants
`_17/_19/_20` `(0.373,3.016,0)`, `_18` `(0,3,9)`, `_4`
`(-0.726,4.328,-1.905)`, `_10/_7` Y≈2.60; `RelativeScale3D` overrides on
`_12`(0.4075), `_17/_19/_20`(0.2201), `_3`(0.2325), `_4`(0.2819),
`_5`(0.2125), `_8`(0.45), `_9`(0.205).

Actor transforms (DefaultSceneRoot components, verified):
`_0` (4423): `RelativeLocation (1891.86, -3069.51, 916.69)`, no rotation.
`_5` (4447): `(2071.85, -1779.22, 923.53)`, `Yaw=90°`.
Plate meshes: `_0`→`SM_InteriorSign_CommonC` (6529, `/Game/Art/Environment/
Props/Signage/SignPlate/SM_InteriorSign_CommonC`), `_5`→
`SM_InteriorSign_WealthyA` (6541, same folder). **The other 14 instances'
mesh overrides were not individually dumped** — mesh-per-instance for those
14 is UNKNOWN (likely varied SignPlate meshes; verify before generalising).

### c.2 `foyer_dressing.gd` sign-plate path (game/src/core/foyer_dressing.gd)

Relevant parts: header :14-15 + :57-63 (`PLAQUE_TEXT`), `PLAQUES` :66-77,
`_add_plaque_text` :211-243 (Label3D: `font_size=48` :230,
`pixel_size=0.006` :231, `outline_size=10` :232, colours :233-234,
`transform = basis + pos + basis.y*0.03 + basis.z*0.02` :225-226/:239).

| port claim | BP evidence | verdict |
|---|---|---|
| "Basement\nStairs" → WealthyA (:58,:61) | `_5`: `"Basement\r\n Stairs"` (9059), mesh WealthyA (1434/6541) | **MATCH** (text+mesh). Port drops the space before "Stairs" and `\r` — cosmetic diff, note it. |
| "WC" → CommonC (:59,:62) | `_0`: `"WC"` (9047), mesh CommonC (1422/6529) | **MATCH** |
| plate pos/basis :69-75 (two plates) | `_0` loc (1891.86,-3069.51,916.69)cm; `_5` (2071.85,-1779.22,923.53) Yaw90 | **MATCH in kind** (authored placements; port converts to Godot metres — conversion not re-derived here, flag as unchecked arithmetic) |
| Text3D rel loc (0,3,0)cm (:65 comment), lift `basis.y*0.03+basis.z*0.02` :223-226 | `(0,3,0)` ✓ for `_0`/`_5`; extra +2cm z lift is port-added | base MATCH, lift INVENTED (honest: "so it is not z-fighting") |
| `Label3D` font_size 48 / pixel 0.006 / outline 10 / colours :230-234 | Font JosefinSlab-Bold; Bevel/extrude/metal materials; scale 0.25 template | **INVENTED rendering** (self-labelled PORT_APPROX :20-22) — no authored pixel equivalents exist; acceptable as approximation, not evidence |
| Only 2 of 16 plates dressed | 16 authored plates (c.1) | **INCOMPLETE**: LOUNGE/Archives/Kitchen×3/Basement×3/Exit/Office/LIBRARY/FirstFloor×2 undressed. The other 14 are the gap, not invention. |

---

## (d) Electra / MfMedia / ElectraCDM

### d.1 `videos.json` + `.ogv` chain — PROVEN end-to-end (main checkout)

`game/data/generated/videos.json` (main checkout, 3532 bytes): **15
entries**, each `{id, source (.mp4 under TAT/Content/Movies/…), path
(res://assets/ue/videos/*.ogv), duration_sec}`:

IntroCutscene_animatic_v2 (40.033s), SplashScreen (9.133s),
Advanced_Tutorial_Thief_Difficulty (5.867), …_02 (5.267),
Crouching_Noise_Tutorial_Video (5.033), Lean_and_turret_video (9.533),
ShadowStealth_01_video (5.467), _02 (6.733), _03_Stims_Video (3.967),
SmokeBomb_LOS_video (5.867), Sprinting_Noise_Tutorial_Video (3.4),
Takedown_01_video (11.867), Vistara_Diamond_Tutorial_Video (11.4),
Walking_Noise_Tutorial_Video (3.3), lockpicking_tutorial_video (4.533).
(15 = 1 intro + 1 splash + 13 FTUE, matching `tools/convert_videos.py`
header :4-6.)

`.ogv` existence: `find game/assets/ue/videos -name "*.ogv"` (main
checkout) = **15 files** (SplashScreen.ogv, IntroCinematic/…,
Tutorial/FTUE/×13) — all 15 manifest paths resolve. In *this* worktree:
0 (gitignored assets not copied). Converter present:
`tools/convert_videos.py` (ffmpeg transcode mp4→ogv, durations probed).

Authored trigger side: 23 infographic widgets in
`UI/HUD/FTUE/Infographics/` (e.g. `BPUI_Tutorial_Video_Infographic_
StealthOrbIntro.json` — types: RichText/Image/VerticalBox only, **no
MediaPlayer/FileMediaSource object in the extract**). So trigger→clip
binding remains UNKNOWN at graph level; `tutorial_ui.gd:60-62` honestly
labels its row→video map a port inference. `CommonVideoPlayer`
(CommonUI.hpp:887, `UMediaSource* Video`) exists engine-side but no
extracted widget instance binds one verifiably.

### d.2 Engine/project capability

`game/project.godot` (this worktree): `config_version=5` :4,
`config/features=PackedStringArray("4.7", "Forward Plus")` :11.
**No** video feature flag, driver setting, or `.ogv` import config — and
none is needed: Godot 4.7 `VideoStreamPlayer` plays Ogg Theora natively
(confirmed by converter docstring :4). Grep `VideoStreamPlayer|
VideoStream` over `game/src` = **2 hits, both comments** in tutorial_ui.gd
(:36, :88). Zero consumers.

### d.3 `tutorial_ui.gd` blockage claim — STALE premise, true today

Quoted claims: :35-37 "Playback stays blocked (no VideoStreamPlayer in
the port yet)"; :85-89 SplashScreen "No port consumer plays it (no
VideoStreamPlayer in the port, no boot-splash movie hook): recorded here,
not bound"; `load_video_index` :314-330 reads videos.json into
`_video_index` (used only for the `[ VIDEO ]` marker :507-514);
`UNBOUND_VIDEOS` :75-84 lists 8 untriggered ids; `VIDEO_ROW_IDS` :63-70
maps 6 rows.

Is the claim still true? **Yes, narrowly**: no `VideoStreamPlayer` node
exists anywhere in `game/src`, so playback is indeed impossible today.
**No, as a justification**: the stated blocker ("yet") implies missing
capability; capability is present (4.7 + 15 real .ogv files + manifest
loader already written). Remaining true gaps: (1) trigger binding
graph-level UNKNOWN (d.1); (2) boot-splash hook absent. Those justify
*not wiring the 8 unbound + splash*, not the blanket "blocked".

---

## Programmer prescription (REAP-UI phase 2 — exact cuts & rewrites)

### CUT list (file:function:lines)

1. `game/src/ui/focus_nav.gd:link_grid:104-152` — zero consumers, pure invention.
2. `game/src/ui/focus_nav.gd:ring_map:257-266`, `ring_is_complete:273-291`
   — zero consumers (only comment ref progression_ui.gd:163); invented
   "no dead end" contract. Update that comment when deleting.
3. `game/src/ui/focus_nav.gd:link_ring:79-98` wrap-ring linking — invented
   traversal; replace per REWRITE below (keep fn only if REWRITE keeps name).
4. `game/src/ui/umg_layout_builder.gd` whole file (:1-160) — zero consumers;
   honestly labelled probe. Delete unless a named consumer lands same PR.
5. `game/src/ui/progression_ui.gd:_refresh_unlocks:347-376` +
   `_unlock_row:380-412` + `UNLOCK_LADDER_COUNT:33` — no VM evidence, no
   BPUI_Progression unlocks section. CUT.
6. `game/src/ui/progression_ui.gd:_refresh_stats:270-289` stat trio
   (StealthKOs/CluesFound/KeysFound rows :275-280) — GameState counters
   relabelled as authored stats; VM has no such getters. CUT the three
   rows (keep TotalAssets money row, VM-mapped :281-289). If stats return,
   they must be StatTag-keyed per BPUI_Progression_Stat with tag values
   RE'd first (currently UNKNOWN).
7. `game/src/ui/progression_ui.gd` 1..16 sweep shape :314-317 +
   `AUTHORED_CONTRACT_ORDERS:34` — authored key is FGameplayTag contracts.
   REWRITE to tag-based list (see below) or keep-with-`## Port-only:` +
   cut-candidate note; do not keep the invented `completed_contracts`
   dict-read as if authored.
8. `game/src/core/foyer_dressing.gd:_add_plaque_text` invented lift
   `basis.z*0.02` :226 and Label3D styling :230-234 — keep Label3D path
   (MATCH plates) but mark styling explicitly PORT_APPROX (already
   header-labelled :20-22; keep). Do **not** cut the two MATCH plates.

### REWRITE spec — focus_nav from BP evidence (no invention)

Replace tree-order ring with authored **activation-focus** model:

- `install_and_focus(root, panel?)`: desired target = first *visible*
  focusable child in **authored slot order** (Godot: children order of the
  panel that mirrors ButtonsBox) — mirrors `BP_GetDesiredFocusTarget` →
  `GetFirstVisibleChild` (MainMenu evidence a.4). For list screens
  (Settings_Input pattern): first entry. For visibility-gated screens
  (MissionLobby `IsVisible` local): first visible target only. For the 8
  stub-override widgets: UNKNOWN graph — fall back to first visible child
  and label `## Port-only:` (do not claim authored).
- Neighbour movement: **remove `link_ring` neighbour overwrites entirely**;
  rely on Godot default focus traversal (authored neighbour data does not
  exist in extract — UNKNOWN, do not fabricate a table). If traversal
  dead-ends are observed, that's a Godot-default behaviour to document,
  not to patch with invented rings.
- `remember/reset`: keep, but gate on per-screen opt-in mirroring
  `bAutoRestoreFocus` (CommonUI.hpp:184): screens whose shipped CDO sets it
  (CharacterCustomization, MainMenu, ConfirmationWindow, BlackMarket)
  restore; others don't. Default = no restore (matches flag default false
  on the other 11).
- Escape stamp (`mark_escape_consumed` etc. :188-196): shipped back-routing
  is per-widget `BP_OnHandleBackAction` (Ledger tutorial-gate, SettingsMenu
  dirty-check, MissionLobby) — a global frame stamp is the wrong shape.
  Prescription: keep ONLY if HUD pause-poll conflict is re-proven live;
  otherwise cut and route Back per-screen. Flag for programmer decision
  with this evidence attached; do not silently keep.
- 87 call sites: `install`/`install_and_focus` signatures must stay
  compatible or be migrated in same PR (callers listed a.5).

### Activatable-stack semantics (only what (a) proves)

- Widget lifecycle is engine CommonUI: `ActivateWidget`/`DeactivateWidget`
  (CommonUI.hpp:212/:204), `bIsActive` :193, optional `bAutoActivate` :181.
- Per-widget hooks: `BP_OnActivated`/`BP_OnDeactivated` (15/11 overrides),
  `BP_GetDesiredFocusTarget` (13 overrides; 3 with recoverable logic),
  `BP_OnHandleBackAction` (3 overrides), `BP_GetDesiredInputConfig` :209.
- Input routing: per-widget `InputMode` (Menu/Game/All/Default enum) +
  CommonUI `InputMapping(+Priority)` :186-187 +
  `FTATUIActionBindingArgs`→`RegisterActionBinding` (TAT.hpp:4052/:13822, 
  `bDisplayInActionBar`). Layout push/pop by layer tag:
  `UTATLayoutSubsystem.PushWidget/PopWidget` :10554-10556 over
  `UTATLayoutWidget._layers` :10562. Parallel legacy stack:
  `UTATScreenWidget` Add/RemoveScreen + `_InitializeFocus` :12475-12494 —
  do not conflate with CommonUI.
- `UTATUIQueue` sequences actions (`AddAction/Run` :13851-13854) incl.
  ActivatableWidget/Screen/Toast/Dynamic/Simple queue actions (a.2).
  **No port equivalent exists and none is proven needed by UI screens
  alone** — UNKNOWN consumer need; do not port speculatively.

### Progression cut list (summary)

CUT: unlocks section (:347-412), stat trio (:275-280), 1..16 sweep shape
(:314-317, `AUTHORED_CONTRACT_ORDERS`). KEEP (VM-mapped): XP/level block
(GetXP:8821), money row (GetMoney:8826), contract list *shape* re-keyed to
GameplayTag contracts (GetPossibleContracts:8825/GetLastActiveContract:8829
+ SaveGame GetContractState). ADD (optional, evidenced): live refresh via
OnMoneyChanged/OnLootChanged delegates (:8813/:8811) instead of poll-on-open.
Standalone-panel chrome (:112-203): EXPANSION — cut or keep-with-label per
coordinator call; it is not shipped BPUI_Progression (a Ledger tab).

### Text3D keep/cut list

KEEP: two MATCH plates (WealthyA "Basement\nStairs" — restore authored
`"Basement\r\n Stairs"` spacing if cheap; CommonC "WC"), authored
pos/basis, (0,3,0) rel-loc. CUT/REWRITE: invented +2cm lift (:226) and
unlabelled styling numbers (:230-234 → move under existing PORT_APPROX
header note). GAP (not cut — missing authored work): remaining 14 plates
(LOUNGE, Archives, Kitchen×3, Basement×3, Exit, Office, LIBRARY,
FirstFloor×2) — dress from c.1 table; per-instance mesh overrides for the
14 are UNKNOWN — verify each mesh path in POI JSON before placing text.

### Electra verdict: WIRE the 6 bound clips; keep-blocked the rest (proven)

Chain proven: 15-entry manifest + 15 real `.ogv` files + Godot 4.7 native
Theora (`tools/convert_videos.py:4`, project.godot:11). Prescription:

- ADD a `VideoStreamPlayer` consumer in `tutorial_ui.gd` for the 6
  `VIDEO_ROW_IDS` bindings (:63-70) — replace `[ VIDEO ]` marker (:507-514)
  with playback when the row's body is empty (marker logic already gates
  on `_video_index.has(...)`). Keep the port-inference label (:60-62) —
  trigger binding is graph-level UNKNOWN.
- KEEP BLOCKED (evidence): 8 `UNBOUND_VIDEOS` (:75-84) + SplashScreen
  (:85-92) — no authored trigger binding in extract (infographics carry
  no MediaPlayer objects, d.1); boot hook absent. Update header comments
  :35-37/:88: blocker is now "no consumer node" only for those 9, not a
  missing engine capability.
- ElectraCDM/MfMedia: confirmed DISPOSITIONED-STUB correct — local .ogv
  needs no CDM/MF (PLUGIN_AUDIT :216-221, :337-341). No action.

### UNKNOWN / STILL_UNVERIFIED (never guess)

- `BP_GetDesiredFocusTarget` node graphs for the 8 stub overrides (a.4).
- Neighbour-traversal semantics beyond engine default (no authored data).
- `ActivateWidget()` internal order/visibility application (engine C++).
- BPUI_Progression_Stat `StatTag` values (CDO=None); tally string format;
  BPUI_XPBar skew geometry.
- 14 non-foyer SignPlate mesh overrides; SignPlate mounts outside Guildhall POI.
- MenuPlayer/FileMediaSource trigger→clip graph bindings; `CommonVideoPlayer`
  widget bindings in extract (none found).
- VM delegate signature bodies (`FTATCharacterProgressionViewModelOn*` typedefs
  outside TAT dump).
