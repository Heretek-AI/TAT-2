# R2 WAVE shard — agent_018 (wave 1, 2026-12-11)

- Binary (READ-ONLY): `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (base `0x140000000`)
- Slice (authoritative, `SLICES.md`): **VA `[0x141418dc2, 0x141536a14)`** (.text). Size `0x11dc52` (~1.17 MiB).
- aa-seeds in slice (from `aflj.json`): **0 of 848** → prologue/.pdata hunting was the whole job.
- Method note: enumerate `.pdata` (`RUNTIME_FUNCTION`, 12 B/entry, in slice) → merge contiguous
  entries (`prev.end == next.begin` = one function, chained chunks) → keep entries whose previous
  byte is `0xcc`/`0xc3` (real prologue-starts) → verify each anchor with `r2 aa; af/pdf/pd` (read-only,
  no `aaa`, no `r2 -w`) → collect RIP-relative `lea` string refs (VA→file-offset via `sections.txt`,
  grep `/tmp/opencode/r2wave/strings.txt`). Candidate names only where string evidence is strong;
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` grep checked for every name below (all "no hit" unless noted).

## Slice census (coordinator-verifiable)

| metric | value |
|---|---|
| `.pdata` entries with BeginAddress in slice | 4034 |
| contiguous chained chunks (prev.end == begin) | 1976 |
| **true prologue-starts (merged functions)** | **2058** |
| merged functions with ≥1 literal string `lea` | 78 |
| functions overlapping slice start | none starts exactly at `0x141418dc2`; first real start `0x141418e70` (preceded by `cc` padding; bytes at slice-lo `48 85 f6 75 0c 41 8b c7` = tail of agent_017's last function) |
| last real start in slice | `0x141535c70` (size `0x10ed`, ends `0x141536d5d` — spills past slice hi into agent_019) |

Biggest merged functions: `0x1414ccc60` size `0x140e6` (12 chunks), `0x14148e6a0` size `0xd86a` (8 chunks),
`0x141431840` size `0xbb79`, `0x14147fbd0` size `0x56cf`, `0x14147abd0` size `0x4ff1`.

## Verified anchors (af/pdf evidenced)

| addr | size (merged) | evidence (`r2 aa; af/pdf/pd`) | strings (lea refs) | candidate name | confidence |
|---|---|---|---|---|---|
| `0x14148e6a0` | `0xd86a` (8 chunks) | prologue `mov [rsp+0x10],rbx; … push rbp/r12-r15; lea rbp,[rsp-0x1f7b0]; call 0x146e757c0 (__chkstk); sub rsp,rax`; name-init `lea rdx,"CoreStyle" @0x14148e71f`; registers hundreds of `FSlateStyleSet` entries via helper `0x1414ab470`-family; 490 literal refs | `CoreStyle`, `InvertedForeground`, `Scrollbar`, `NormalEditableTextBox`, `NormalText`, `Checkerboard`, `GenericWhiteBox`, … (490) | `FCoreStyle::Create()`-style (UE5 `SlateCore/Private/Styling/CoreStyle.cpp`) | **high** (dir name + `CoreStyle` literal + repo path `C:\jenkins\tat-release\Engine\Source\Runtime\SlateCore\…` in neighbours) |
| `0x1414ccc60` | `0x140e6` (12 chunks) | prologue `mov [rsp+0x10],rbx; … push rbp/r12-r15; lea rbp,[rsp-0x3a770]; call 0x146e757c0; sub rsp,rax`; 651 literal refs | `Starship/Common/UELogo`, `AppIcon`, `AppIcon.Small`, `Regular`, `NormalFont`, … (651) | `FStarshipStyle`-style style-set builder (editor "Starship" style) | **high** (Starship path literals dominate; `UMGCoreStyle` literal inside same merged fn) |
| `0x1414b02e0` | `0x1403` | af/pdf verified: `push rbp; mov rbp,rsp; sub rsp,0x20`; per-entry pattern `lea rdx,"Colors.<Name>"; mov r8d,1; call 0x1411285c0; lea r8,[0x1491850a8]; call 0x1414ab470` | **85** `Colors.*`: `Colors.Black`, `Colors.Title`, `Colors.WindowBorder`, `Colors.Foldout`, `Colors.Input`, `Colors.InputOutline`, … | `FEditorStyle::CreateColors()`-equivalent register-colors builder | **high** (85 sequential `Colors.*` literals, byte-identical call pattern) |
| `0x1414b5560` | `0x38c4` | prologue start verified via .pdata prev-byte `0xcc` + contiguous; string census | 99: `NormalEditableTextBox`, `NormalText`, `SmallButtonText`, `SelectionColor_Pressed`, `Icons/icon_generic_toolbar`, `MultiBox.GenericToolBarIcon`, … | Editor-style widget-style registrations (scrollbar/textbox/button styles) | **medium-high** |
| `0x1414b2df0` | `0x2769` | .pdata start; string census | 82: `Button`, `NoBorder`, `NormalText`, `SelectionColor`, `Old/Menu_Background`, `Docking.Background`, `Docking.Border`, `Starship/Docking/show-tab-well`, … | Editor-style button/docking style registrations | **medium-high** |
| `0x1414ace70` | `0x2553` | .pdata start; string census | 35: `Starship/CoreWidgets/CheckBox/check`, `…/indeterminate`, `Checkbox`, `TransparentCheckBox`, … | Checkbox style registration builder | **high** (path literal names the widget) |
| `0x1414af3d0` | `0xf01` | .pdata start; string census | 34: `ColorPicker.RoundedSolidBackground`, `Starship/Common/Checker`, `ColorPicker.RoundedAlphaBackground`, ` Icons/eyedropper_16px`, … | Color-picker style registrations | **high** |
| `0x1414b8e30` | `0x1e9c` | .pdata start; string census | 40: `SelectionColor`, `SelectorColor`, `ListView`, `SimpleListView`, `TreeView`, `Common/Selector`, `Common/DropZoneIndicator_Above`, … | ListView/TreeView style registrations | **high** |
| `0x14146f800` | `0x108c` (2 chunks) | pd verified: `push rbx; sub rsp,0x20; lea rax,[0x1470ac280]; mov [rcx],rax; call 0x14146edc0; lea rcx,[rbx+0x380]; call 0x141472430` (vtable-store + member-init → **ctor**) | 18: `Button`, `Checkbox`, `Throbber.CircleChunk`, `ComboBox`, `NormalEditableText`, `NormalEditableTextBox`, `ExpandableArea`, … | `FEditorStyle`-style ctor / style-set ctor | **medium** (ctor shape verified; exact class name unproven) |
| `0x141474270` | `0x835` | pd verified: `mov [rsp+0x10],rbx; … push rbp/rdi/r14; mov rbp,rsp; sub rsp,0x80; lea rdx,"Regular"` then `Italic/Bold/BoldItalic` | 11: `Regular`, `Italic`, `Bold`, `BoldItalic` (repeated) | Font-name style helper (registers Regular/Italic/Bold/BoldItalic style names) | **medium** |
| `0x141419960` | `0x1e5` | pd verified: `mov [rsp+8],rbx; mov [rsp+0x10],rsi; push rdi; sub rsp,0x40; lea rax,[0x14703ae38]; mov [rcx],rax` (vtable-store ctor), field-zeroing incl. `mov dword [rsi+0x50],-1` | none literal-known | small ctor (class TBD) | **medium** (ctor shape; no name evidence) |
| `0x14141add8` | `0x25c` (chunk; mid of `0x14141a580`-family — see negatives) | pdf verified at `0x14141add8`: `mov [rsp+0x50],r12; mov rsi,rcx; … mov [rcx],rax; lea rdx,[0x149181480]; call 0x1414c5ba0`; `lea r8,"interpreter-version" @0x14141ae99`, `lea rdx,"truetype" @0x14141aea5`; builds refcounted objects (`lock inc/xadd [rax+8]`), calls `0x141411140`, `0x140fffcf0`, `0x14101f7f0` | `interpreter-version`, `truetype` (+ vtable ptrs `0x14709d4d8`, `0x14709d4f8`) | FreeType face/interpreter init fragment (chunk of a larger fn) | **medium** for the strings; **low** for exact function identity (chunk boundary unresolved) |
| `0x141431840` | `0xbb79` | pd verified: `push rbp; push rbx; lea rbp,[rsp-0x2a78]; call 0x146e757c0; sub rsp,rax; mov edx,[0x149711fd8]; … gs:[0x58] TLS walk; mov ecx,0xfa4` → object ctor w/ TLS singleton check `cmp [0x1494a9580],eax` | none (no literal lea hits in census) | large ctor / singleton-init | **low-medium** (shape only) |
| `0x141418e70` | (first in slice) | pd verified: `mov [rsp+0x10],rbx; push rdi; sub rsp,0x20; movups xmm0,[r8]; mov rdi,rcx; movups [rcx],xmm0; …` → 3×16-byte struct copy ctor | none known | `FVectorF`-like copy ctor (3×XMM loads/stores) | **low** |

Additional string-bearing merged starts worth a look (census, not all pdf-verified):
`0x14148e6a0`-neighbours `0x14149a6cd` is **not** a start (tailcall chunk, see negatives);
`0x1414e5720` (42 refs: `#000000FF`, `#151515FF`, `0F0F0FFF` — hex-color style table),
`0x1414bacd0` (47 refs: `Scrollbar`, `NormalFont`, `SmallFont`, `Font.Large`),
`0x1414b16f0` (20 refs: `Starship/CoreWidgets/ComboBox/wide-chevron-down`, `ComboButton`, `EditorUtilityComboButton`, `ComboBox` — combo-box style builder, high),
`0x141503270` (5 refs: `Visibility`, `EnabledState`, `Hovered`, `RenderTransform`),
`0x1414ea0c0` (9 refs: `Slot.Padding`, `Slot.MinSize`, `Slot.MaxSize`, `Slot.SizeValue`).

## Shared knowledge (reuse freely, cite agent_018)

1. **`.pdata` is the slice census.** 4034 entries here → only **2058 real functions** after merging
   contiguous chunks and checking prev-byte (`0xcc` ×2050, `0xc3` ×4). ~48% of raw `.pdata` begins in
   this slice are mid-function chunks — do **not** `af` them as functions (r2 `af` on a chunk start
   silently merges/extends wrongly and polluted several `pdf` attempts during this scan).
   Merge rule: sort by BeginAddress; `prev.EndAddress == next.BeginAddress` ⇒ same function.
2. **This whole slice is UE5 SlateCore/editor style code** (`C:\jenkins\tat-release\Engine\Source\Runtime\SlateCore\Private\…`
   asserts at e.g. `0x1414f73ab` chunk — `SWindow.cpp`, `SVerticalBox`, `SPopupLayer`, `SOverlay`).
   Expect style-set builders: `lea rdx,"<styleName>"; mov r8d,1; call 0x1411285c0` (FName-ish) then
   `call 0x1414ab470` (register into set). `0x1411285c0` and `0x1414ab470` recur throughout 018.
3. **Style-name literal table** (`.rdata` VAs, agent_018-verified via pd): `Colors.Black = 0x1470b0190`,
   `Colors.Title = 0x1470b01a0`, `CoreStyle = 0x1470a3680`, `Slate = 0x1470927b0`, `Checkerboard = 0x1470ace48`,
   `.png = 0x147090728`, `Regular = 0x1470ad5a0`. Pattern: sequential `Colors.*` literals ~0x10 apart.
4. **`0x146e757c0` = `__chkstk` probe** (called after `lea rbp,[rsp-N]` in giant functions) — present in
   `0x14148e6a0`, `0x1414ccc60`, `0x141431840`. Stack cookie at `[0x149345ec0]`.
5. Cheap refs: `0x1410f4d00` (bool test after `Checkerboard`/`call r10 [rax+0xe0]` in CoreStyle builder),
   `0x141476e80`/`0x140fffa60` (free-ish helpers called in style builders), `0x14512d210` (alloc, `mov ecx,N; call`),
   `0x1411285c0` (name ctor from literal, `r8d=1`).
6. `FSdfGeneratorTask` literal at `0x141424170` (size `0x43`) — tiny fn, likely SDF glyph task ctor stub; not pdf-verified here.

## Honest negatives

- **0 aa-seeds** in slice (aflj ∩ slice = ∅) — all numbers above are `.pdata`+r2-verified, not `aa`-seeded.
- `af`/`pdf` on mid-function `.pdata` chunk starts (`0x14148e8c4`, `0x1414cce7b`, `0x14149a6cd`,
  `0x1414f73ab`, `0x14151088f`) produced **empty/wrong output** — these are chunks of the merged
  giants above, not functions. Do not cite them as addresses.
- `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`: `grep -c` = **0** for `StarshipIcon`, `EditorStyle`,
  `CoreStyle`, `Colors.Black` (case-sensitive `Colors.black` also 0), `SlateStyleSettings`, `Freetype`,
  `FilterBar`, `SWindow` — TAT.hpp is a UCLASS/USTRUCT dump; Slate style code is engine-side and absent.
  No candidate name above comes from TAT.hpp; all come from in-binary literals + repo-path asserts.
- No `r2 axt`-style xref verification was done for string VAs (per R2_ANCHORS.md this returns empty
  on this image); all xref claims are `pd`/`pdf`-observed only.
- `0x14141add8`'s enclosing function boundary is unresolved: `.pdata` shows `0x14141adc0`/`0x14141adcc`
  (size `0xc` each) immediately before it, and the `truetype`/`interpreter-version` block at
  `0x14141ae99` sits inside the `0x25c` chunk — likely mid-function of the `0x14141a580`-cluster.
  Needs a proper `af` at the true start (prev-byte `0xcc` walk backwards) before naming.
- 1976 chunk entries and 2058−(verified) starts remain **unexamined** beyond census; the 78
  string-bearing merged functions are listed only for the top-14 + census extras above. The rest
  (no literal strings) were not individually disassembled — honest scope limit for one agent pass.
