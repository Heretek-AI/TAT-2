extends CanvasLayer
## Authentic UE5-parity in-game HUD:
## - Top-left Health Bar (T_healthBar_straight_* + authored health_block_percentages),
##   loot counter (£), and multi-part Mission Objectives.
## - Top-center slim glowing blue Compass (T_compass_lines + PoI diamonds).
## - Top-right Portrait + T_portrait_levelFrame numeric badge.
## - Bottom-center light-reactive shaded Stealth Ball (T_stealthball_frame)
##   with a directional warm light sector (UI3) + bilateral red SoundWaves
##   driven by the player's own NoiseBus output (UI5).
## - Bottom-left octagonal Tool Hotbar (T_Ability_Border + masked T_Ability_Background +
##   real tool icons + ∞ glyph) + [TAB] MAP / [MMB] PING MENU hints.
## - Bottom-right contextual [LMB]/[RMB] tool & Den action hints.
## - Dynamic tool reticles + clockwise Zipwire crank progress ring.
## - World-projected Guard Pips (T_GuardPip_SpriteSheet) & Offscreen Threat Arcs.
## - Circular/arc Lockpicking Timing Minigame (DA_LockpickMinigameVariations).
## - [TAB] Tactical Map overlay, [MMB] Ping radial + HUD/compass PoI markers.
## - Mission Start Letter (T_Paper01 + [SPACE] CONTINUE) & Den Look-At Card.
## - Clean edge-vignette Thief Vision presentation (no flat cyan screen wash).

const SettingsUIScript := preload("res://src/ui/settings_ui.gd")
const ThemeScript := preload("res://src/ui/art_nouveau_theme.gd")
const FocusNavScript := preload("res://src/ui/focus_nav.gd")
const MapBoundariesScript := preload("res://src/ui/map_boundaries.gd")
const UIToastScript := preload("res://src/ui/ui_toast.gd")
const StatusIconScript := preload("res://src/ui/status_icon.gd")
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const MapCluesOverlayScript := preload("res://src/ui/map_clues_overlay.gd")
const ClueReaderScript := preload("res://src/ui/clue_reader_ui.gd")
const MobileProfile := preload("res://src/core/mobile_profile.gd")
const LockpickTableScript := preload("res://src/interact/lockpick_table.gd")
## W9-P3: legacy "[KEY]" tokens in the HUD's own prompt lines -> port action ids,
## so `InputGlyphs.format_legend()` prints the live bound key on the active device.
const LOCKPICK_LEGEND_ACTIONS: Dictionary = {
	"SPACE": "jump",
	"LMB": "primary_action",
	"ESC": "pause",
}
const MAP_LEGEND_ACTIONS: Dictionary = {
	"LMB": "primary_action",
	"TAB": "map_toggle",
	"ESC": "pause",
}
## Issue #257: authored safe-room ("safe house") glyph used by the Guildhall
## contract HUD marker. No invented glyph; path cited in probe output.
const SAFE_ROOM_ICON_PATH: String = "res://assets/ue/Raw/Art/UI/Icons/T_Glyph_SafeRoom.png"
## M3 #22/#23 (PSF-extracted `T_Glyph_SafeRoom.png`, measured with ffmpeg):
## the exported PNG is luminance-only and fully opaque — black matte
## background (alpha 255 everywhere), grey centre (128,128,128), bright
## house glyph ink. Drawn raw into a 24x24 TextureRect it renders as the
## playthrough's solid black square instead of the reference's transparent
## neon glyph. UE renders this class of icon through a UI material whose
## luminance becomes alpha; reproduce that in code: build an ImageTexture
## from the loaded image keeping luminance as alpha and tinting to the
## reference neon green (KF035 small green glyph). The matte is discarded.
## Ink bbox measured (lum>180): x 37..217, y 13..239 of 256 — the house fills
## most of the sheet, so the 24px draw needs no atlas crop.
## Luminance in [0,1] at/below which the glyph alpha is forced to 0. Authored
## `MI_ThiefWriting_SafeRoom` (extracted) sets OpacityMaskClipValue 0.3333 with
## Additive blending and GlyphColor #8CFFBB (0.260417, 1.0, 0.497258) — so the
## conversion threshold/clip is that authored value, not an invented one.
const SAFE_ROOM_GLYPH_CLIP: float = 0.3333
const SAFE_ROOM_GLYPH_TINT: Color = Color(0.260417, 1.0, 0.497258, 1.0)
## Lane B2 (#335, KF083): red endgame exit readout (2ND FLOOR EXIT MM:SS).
const ENDGAME_EXIT_RED: Color = Color(0.878431, 0.227451, 0.227451)
const VERSION_STRING: String = "v1.5.148559"
## W5D: one heading at the centre tick, matching the reference HUD. The old
## 580 px scrolling cardinal ribbon is gone (compass_lbl still owns the public
## contract and the E2E wrap-around mapping).
const COMPASS_DIRECTIONS: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const INTERACTABLES_JSON_PATH: String = "res://data/generated/gameplay/interactables.json"
## T_healthBar_straight_frame.png / _RGB.png / _splatter_red.png are all authored
## at 1024x256 (4:1). The frame and the authored shaped fill must share one rect
## at that aspect or the fill's corners cut across the frame's slanted border.
const HP_BAR_MAX_W: float = 256.0
const HP_BAR_H: float = 64.0
## The authored red fill is the health bar; the splatter asset is a DAMAGE
## overlay, not a permanent decoration (C3-08 / ADJUDICATIONS C-4).
const HP_SPLATTER_THRESHOLD: float = 0.5
const STAM_BAR_MAX_W: float = 176.0
## UI3: authored frame tint from `BPUI_UniversalStealthBall.Image_177`
## ColorAndOpacity (R 0.082283, G 0.109462, B 0.686685, A 1.0). The frame is a
## violet outline in every reference state; only the sphere's lit cap changes.
const GEM_FRAME_TINT: Color = Color(0.082283, 0.109462, 0.686685, 1.0)
## Default light direction (canvas space, +Y down) when the probe has not yet
## published one: upper-left, the direction every lit reference frame shows.
const GEM_DEFAULT_DIR: Vector3 = Vector3(-0.62, -0.58, 0.53)
## Authored widget fact: `BPUI_UniversalStealthBall.NumTexturesInArray = 21` and
## `T_stealthball_Array` mip `SizeZ = 21` (`Mips[0]`, extracted/json/...). U-4 extracts the
## payload (`slice_00..20.png`); the derived mapping lives in
## `GEM_ARRAY_MANIFEST_PATH`. When that payload is absent the sphere falls back
## to the labelled PORT_APPROX shader below.
const GEM_AUTHORED_SLICES: int = 21
const GEM_ARRAY_MANIFEST_PATH: String = "res://data/generated/ui/stealthball_array.json"
## `game/assets/ue/Raw` is `extracted/assets`; the extractor writes the array
## package directory beside `T_stealthball_frame.png`.
const GEM_ARRAY_ASSET_DIR: String = "res://assets/ue/Raw/Art/UI/HUD/Stealth_Ball/T_stealthball_Array"
## Authored widget geometry: `Image_177` (frame) and `USB_Image` (array) both
## declare ImageSize 144x144 in BPUI_UniversalStealthBall. The port draws the
## frame at 84x84, so the authored sphere occupies that same rect; the
## procedural fallback keeps its hand-tuned 62 px orb.
const GEM_FRAME_SIZE: float = 84.0
const GEM_ORB_PROCEDURAL_SIZE: float = 62.0
## Derived selection weight fallback: fraction error dominates, the cap angle
## breaks ties only when the measured mapping is directional. The producer
## writes its value to `mapping.selection.angle_weight`; this constant is only
## the fallback for a synthetic/older manifest (keep the two in sync).
const GEM_SLICE_ANGLE_WEIGHT: float = 0.35
const DEN_SCENE_PATH: String = "res://scenes/mission.tscn"
## Pause "RETURN TO MAIN MENU" destination (KF028 row 3; authored
## BPUI_StartMenuOptions Escape.ToMainMenu row above Escape.toThievesDen).
const MAIN_MENU_SCENE_PATH: String = "res://scenes/main_menu.tscn"
## KF028: %s build footer over the plain authored build number is also fine — see pause_footer_text.
const LootInventoryScript := preload("res://src/interact/loot_inventory.gd")
const TOOL_ICON_MAP: Dictionary = {
	"zipwire": "res://assets/ue/Raw/Art/UI/Icons/Rewards/Gear/T_Zipwire_Wide.png",
	"smoke_bomb": "res://assets/ue/Raw/Art/UI/Icons/Rewards/Gear/T_Bomb_Smoke_Wide.png",
	"slithersap": "res://assets/ue/Raw/Art/UI/Icons/Rewards/Gear/T_SlimeBomb_Wide.png",
	"slither_sap": "res://assets/ue/Raw/Art/UI/Icons/Rewards/Gear/T_SlimeBomb_Wide.png",
	"fairy": "res://assets/ue/Raw/Art/UI/Icons/Rewards/Gear/T_PickpocketFairy_Wide.png",
	"pickpocket_fairy": "res://assets/ue/Raw/Art/UI/Icons/Rewards/Gear/T_PickpocketFairy_Wide.png",
	"vistara_diamond": "res://assets/ue/Raw/Art/UI/Icons/Rewards/Gear/T_VistaraDiamond_Wide.png",
	"blackjack": "res://assets/ue/Raw/Art/UI/Icons/T_Icon_Abilities.png",
	# 05-47: Glamour/disguise id bridge (catalog vs gameplay spelling).
	"glamour": "res://assets/ue/Raw/Art/UI/Icons/Rewards/Gear/T_DisguiseMask_Wide.png",
	"disguise": "res://assets/ue/Raw/Art/UI/Icons/Rewards/Gear/T_DisguiseMask_Wide.png",
	# 05-44: DT_GearMetadata Dash MetaData.IconSprite=S_Ability_Dash, a
	# PaperSprite baked from T_Icon_AbilitySheet at UV (880,1100) 220x220.
	"dash": "res://assets/ue/Raw/Art/UI/Icons/T_Icon_AbilitySheet.png",
}
const ABILITY_BG_MASK_SHADER: String = """
shader_type canvas_item;
uniform vec4 tint_color : source_color = vec4(0.05, 0.08, 0.16, 0.74);
void fragment() {
	float m = texture(TEXTURE, UV).r;
	COLOR = vec4(tint_color.rgb, m * tint_color.a);
}
"""
## UI3 Light Gem fallback. The authored `BPUI_UniversalStealthBall` samples one
## of 21 directional slices from `T_stealthball_Array`. U-4 extracts that payload
## (`slice_00..20.png`) and binds it as a real `Texture2DArray`; when the payload
## or its derived mapping is absent this shader is the labelled PORT_APPROX:
## `lit_amount` is the single amount uniform: how much of the sphere's
## projected area is lit (KF17 a small cap, KF16 about half, KF24/25 almost
## all). `sector_dir` places that cap at the strongest scene light. The two
## colours are sampled from the reference
## frames, not invented: concealed KF17 crown (10,9,53)/(38,28,84), exposed KF16
## (217,200,161) / KF25 (237,222,195). The authored frame tint stays separate.
const STEALTH_ORB_SHADER: String = """
shader_type canvas_item;
// `lit_amount` is the one amount uniform (0 = point highlight, 1 = full
// sphere); the sector geometry reads the same value, so amount and cap
// position can never disagree under two names.
uniform float lit_amount : hint_range(0.0, 1.0) = 0.2;
// Canvas-space direction of the light: +X right, +Y down, +Z toward the camera.
uniform float sector_angle = 0.0;
uniform vec2 sector_dir = vec2(-0.707, -0.707);
uniform float sector_z : hint_range(-1.0, 1.0) = 0.55;
uniform float sector_strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// UI3/W5D: the Light Gem is a glazed sphere (reference art), not a cut
	// diamond. length(p) gives the circular mask; the normals below already
	// assume the unit sphere.
	float d = length(p);
	float mask = 1.0 - smoothstep(0.90, 1.0, d);
	float z = sqrt(max(0.0, 1.0 - dot(p, p)));
	vec3 n = normalize(vec3(p.x, p.y, z));
	vec2 sxy = sector_dir;
	if (length(sxy) < 0.001) {
		sxy = vec2(cos(sector_angle), sin(sector_angle));
	}
	vec3 L = normalize(vec3(sxy, sector_z));
	float ndl = dot(n, L);
	float amount = clamp(lit_amount, 0.0, 1.0);
	// Terminator: ndl = 1.0 - 2.0 * amount. The lit cap's projected area is
	// `amount` (0 = point highlight, 0.5 = half sphere, 1 = full sphere with a
	// thin dark rim left at the far edge, as KF24 shows).
	float thr = 1.0 - 2.0 * amount;
	float lit = smoothstep(thr - 0.28, thr + 0.28, ndl);
	// The lit face is cream; the concealed face is deep royal blue. Both keep a
	// soft radial falloff (the reference is a gradient, not a flat disc).
	float face = 0.72 + 0.28 * clamp(ndl * 0.5 + 0.5, 0.0, 1.0);
	vec3 dark_base = vec3(0.030, 0.028, 0.190);
	vec3 dark_hi = vec3(0.200, 0.170, 0.480);
	vec3 lit_base = vec3(0.720, 0.660, 0.500);
	vec3 lit_hi = vec3(0.930, 0.880, 0.760);
	vec3 col = mix(dark_base, lit_base * face, lit);
	// The concealed sphere still carries a soft cream highlight at the light
	// point (KF17's upper-left glow) plus the glass rim.
	float spec = pow(max(0.0, dot(n, normalize(L + vec3(0.0, 0.0, 1.0)))), 18.0);
	col += lit_hi * spec * (0.30 + 0.30 * amount);
	float fresnel = pow(1.0 - clamp(z, 0.0, 1.0), 2.2);
	col += mix(dark_hi, lit_hi, lit) * fresnel * 0.30;
	// Sector boundary crescent, only while the direction is known and the gem is
	// partly exposed: the array's slices show a bright edge where the cap turns.
	float ang = atan(p.y, p.x);
	float d_ang = abs(mod(ang - sector_angle + PI, 6.28318530718) - PI);
	float wedge = 1.0 - smoothstep(0.32, 0.88, d_ang);
	float crescent = clamp(sector_strength, 0.0, 1.0) * (1.0 - abs(amount * 2.0 - 1.0));
	col += vec3(1.0, 0.86, 0.58) * wedge * crescent * 0.10;
	COLOR = vec4(col, mask * 0.98);
}
"""
## U-4: authored `T_stealthball_Array` sampled as a real `Texture2DArray`.
## `MI_StealthBallTextureArray` (parent `M_TextureArray`) samples `TexArray`
## with a scalar `Index`; this shader is the canvas equivalent: one binding of
## all 21 authored slices, one layer selected per state. The selection comes
## from the derived mapping in `GEM_ARRAY_MANIFEST_PATH`, never from a guess.
##
## Two authored details are approximated, deliberately:
## * filtering is `filter_linear` with no mipmaps: the authored array carries a
##   single mip (`Mips[0].SizeZ=21`, `FirstMipToSerialize=0`), so generating mips
##   here would add data the payload does not have (`filter_linear_mipmap` does
##   compile; it is not used).
## * `MI_StealthBallTextureArray` is
##   `BLEND_TranslucentGreyTransmittance`; canvas alpha compositing is plain
##   straight-alpha, not that grey-transmittance blend. The array pixels and
##   the authored frame tint are exact; the compositing model is not.
const STEALTH_ARRAY_SHADER: String = """
shader_type canvas_item;
uniform sampler2DArray ball_array : filter_linear, repeat_disable;
uniform float slice_index = 0.0;
void fragment() {
	COLOR = texture(ball_array, vec3(UV, slice_index));
}
"""
const THIEF_VISION_VIGNETTE_SHADER: String = """
shader_type canvas_item;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p * vec2(0.88, 1.0));
	float edge = smoothstep(0.68, 1.32, d);
	vec3 col = mix(vec3(0.02, 0.06, 0.14), vec3(0.14, 0.42, 0.56), smoothstep(0.98, 1.32, d));
	COLOR = vec4(col, edge * 0.28 * strength);
}
"""
## KF13 briefing backdrop: the live safe-room view, blurred and darkened, not a
## flat dim. The letter is opened after the gameplay HUD is hidden, so this
## samples only the 3D frame. CanvasItem screen textures cannot use mipmaps
## reliably, so the blur is a 13-tap linear kernel.
const BRIEFING_BLUR_SHADER: String = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float blur_px : hint_range(0.5, 8.0) = 3.0;
uniform vec4 tint : source_color = vec4(0.50, 0.52, 0.60, 1.0);
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * blur_px;
	vec3 c = texture(screen_tex, SCREEN_UV).rgb * 0.20;
	c += (texture(screen_tex, SCREEN_UV + vec2(px.x, 0.0)).rgb
		+ texture(screen_tex, SCREEN_UV - vec2(px.x, 0.0)).rgb
		+ texture(screen_tex, SCREEN_UV + vec2(0.0, px.y)).rgb
		+ texture(screen_tex, SCREEN_UV - vec2(0.0, px.y)).rgb) * 0.10;
	c += (texture(screen_tex, SCREEN_UV + px).rgb
		+ texture(screen_tex, SCREEN_UV - px).rgb
		+ texture(screen_tex, SCREEN_UV + vec2(px.x, -px.y)).rgb
		+ texture(screen_tex, SCREEN_UV + vec2(-px.x, px.y)).rgb) * 0.05;
	c += (texture(screen_tex, SCREEN_UV + vec2(px.x * 2.0, 0.0)).rgb
		+ texture(screen_tex, SCREEN_UV - vec2(px.x * 2.0, 0.0)).rgb
		+ texture(screen_tex, SCREEN_UV + vec2(0.0, px.y * 2.0)).rgb
		+ texture(screen_tex, SCREEN_UV - vec2(0.0, px.y * 2.0)).rgb) * 0.05;
	COLOR = vec4(c * tint.rgb, 1.0);
}
"""
## KF13 parchment sheet at 1280x720 design resolution: the 1920x1080 reference
## sheet is 824x666 (crop 107,69 813x882 in the 1024^2 T_Paper01 source).
## The text column is 412 px at 19 px SpecialElite, which reproduces the
## reference's authored 11-line wrap exactly (measured by TextServer; see
## suite W6U1).
##
## The authored T_Paper01 sheet carries vertical crease shadows that read as
## grime over the typewriter text at the KF13 824x666 scale. Lift them toward
## the paper tone while preserving the torn-edge alpha (a plain modulate would
## brighten the shadows proportionally and a ColorRect would square the edge).
const BRIEFING_PAPER_LIFT_SHADER: String = """
shader_type canvas_item;
uniform float lift : hint_range(0.0, 0.5) = 0.26;
uniform vec4 paper_color : source_color = vec4(0.93, 0.88, 0.80, 1.0);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(mix(t.rgb, paper_color.rgb, lift), t.a);
}
"""
## M3 #51 (authored `M_AttributeBar`/`MI_AttributeBar_Health`, extracted):
## FillColor (0.198,0.012,0.012) and DamageColor (0.631,0.033,0.032) are
## material parameters and `T_healthBar_straight_RGB` is the FillbarTexture.
## The exported RGB PNG is fully opaque with the fill encoded in channels:
## measured with ffmpeg, the red channel is the shaped trapezoid fill
## (x 56..1016, y 52..160 of 1024x256), the green channel is the ornaments
## plus the same trapezoid, and blue is near-black ornament wireframe. UE
## composes `texture * FillColor` blended translucent so the ornament
## channels never paint a solid rectangle. Reproduce that: alpha = red
## channel (the fill mask), colour = the authored FillColor. A plain
## TextureRect drew the black background as a solid box hiding the frame.
const HEALTH_FILL_SHADER: String = """
shader_type canvas_item;
uniform vec4 fill_color : source_color = vec4(0.198, 0.012, 0.012, 1.0);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float mask = t.r;
	COLOR = vec4(fill_color.rgb, mask * fill_color.a);
}
"""
## M3 #51 (authored `T_healthBar_splatter_red`): the exported PNG is also
## fully opaque — white (1,1,1) background with red ink strokes. In
## `M_AttributeBar` the splatter is composited as a damage overlay, so its
## ink amount is the darkness (1 - luminance): white areas contribute no
## overlay, red ink adds DamageColor. Drawing it raw painted a white
## rectangle over the whole fill at <50% HP (the playthrough's featureless
## box). Compose it the same way, in DamageColor.
const HEALTH_SPLATTER_SHADER: String = """
shader_type canvas_item;
uniform vec4 damage_color : source_color = vec4(0.631, 0.033, 0.032, 1.0);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float lum = (t.r + t.g + t.b) / 3.0;
	float ink = clamp(1.0 - lum, 0.0, 1.0);
	COLOR = vec4(damage_color.rgb, ink * damage_color.a);
}
"""
const BRIEFING_PAPER_SIZE: Vector2 = Vector2(549.0, 444.0)
const BRIEFING_PAPER_SOURCE_CROP: Rect2 = Rect2(107.0, 69.0, 813.0, 882.0)
const BRIEFING_TEXT_ORIGIN: Vector2 = Vector2(68.0, 52.0)
const BRIEFING_TEXT_WIDTH: float = 412.0
const BRIEFING_FONT_SIZE: int = 19
const BRIEFING_SCROLLBAR_X: float = 524.0
const BRIEFING_SCROLLBAR_TOP: float = 60.0
const BRIEFING_SCROLLBAR_HEIGHT: float = 300.0

# Preserved public properties (checked by game/tests/run_tests.gd and callers).
var obj_lbl: Label
var compass_lbl: Label
var ribbon_clip: Control
var ribbon_lbl: Label
var interact_lbl: Label
var _prompt_secondary_lbl: Label
## KF24: the second prompt row draws its own white F keycap (the crop at
## 03:00.60 shows two stacked badges), so the leading `[KEY]` token of the
## secondary prompt is parsed into a badge instead of printing the brackets.
var _prompt_secondary_row: HBoxContainer
var _prompt_secondary_keycap: PanelContainer
var _prompt_secondary_keycap_lbl: Label
var stealth_gem: TextureRect
## T05: the authored shaped fill (T_healthBar_straight_RGB.png) is a TextureRect;
## its size.x still scales with health (E2E T1-13-E) and it shares the frame rect.
var hp_fill: TextureRect
var stam_fill: ColorRect
var hotbar_lbl: Label
var slot_count_lbls: Array[Label] = []
var disguise_vignette: TextureRect
var thief_vision_overlay: ColorRect
var clue_toast_lbl: Label
## A5-16: HUD subtitle surface for AudioManager.subtitle_shown (functional VO
## descriptor labels; no authored dialogue text exists). Bottom-center,
## styled like the clue-toast label above it.
var subtitle_lbl: Label
## H-H15: token arming the cancellable clue-toast hide (see _arm_clue_toast_hide).
var _clue_toast_token: int = 0
var downed_lbl: Label
## Steam knockout loop (SF-01, #333): per-KO compass skull POI markers
## (BP_KOIndicator, KF056) + hold-to-respawn prompt (KF055/KF068) +
## safe-room block line. `skull_lbl` is the retired counter label, kept
## hidden: shipped presentation is one POI marker per death, not `☠ xN`.
var skull_lbl: Label
var respawn_lbl: Label
var respawn_block_lbl: Label
## True while the `[X] [HOLD] RESPAWN` window is open. The per-frame downed
## refresh suppresses the countdown while this is set: once the prompt is up
## (KF055) the `Time Until Respawn` readout (KF054) is gone, and the `0:00`
## leftover must never print beside the prompt.
var _respawn_open: bool = false
## W7E two-phase HUD: gold door banner shown only during the endgame window.
var door_lbl: Label
var pause_center: CenterContainer
var pause_panel: PanelContainer
var _pause_panel_for_focus: Control = null
var _pause_den_btn: Button = null
var _pause_main_menu_btn: Button = null
var result_panel: PanelContainer
var result_lbl: Label
var _result_lines: VBoxContainer
var _result_continue_btn: Button
var contract_data: Dictionary = {}
var current_prompt: String = ""
var fps_overlay: Label
var fps_overlay_enabled: bool = false
# Internal HUD controls & state
var _root: Control
## UI5-06: status icons above the Light Gem (kind -> StatusIcon).
var _status_icons: Dictionary = {}
var _sans: Font
var _italic: Font
var _serif: Font
var _typewriter: Font
## INF-C01: the CJK fallback count each face carries at build time. A mission
## teardown calls ArtNouveauTheme.cleanup_static_caches(); when that clears the
## shared fallback array the live FontFile's TextServer fd goes null. Comparing
## against the build-time count lets the HUD detect and re-load a poisoned face
## before it shapes text (a plain RID check cannot see the null fd).
var _sans_fallback_expect: int = 0
var _italic_fallback_expect: int = 0
var _serif_fallback_expect: int = 0
var _typewriter_fallback_expect: int = 0
var _fps_refresh: float = 0.0
## KF30 footer seed: the deterministic run seed published by GameState, so the
## pause footer and the mission share one value (no wall-clock randomness).
var _run_seed: int = 0
var _pause_root: Control
## KF30: the pause screen shows the modal over a darkened, blurred world with
## NO live HUD. Visibility is snapshotted on pause and restored on resume.
var _pause_visibility: Dictionary = {}
var _pause_hud_hidden: bool = false
## One-shot guard for the pause -> Den abandonment payout.
var _payout_applied: bool = false
## NPC conversation modal (Spider personal chain). The dialogue node registers
## itself here so HUD input, the pause key and the interaction prompt can yield.
var _npc_dialogue: Node = null
## Frame the dialogue closed itself (Escape/interact consumed in its _input).
## The pause key is polled in _process after _input, so this keeps the same
## Escape press from also pausing the mission.
var _npc_dialogue_closed_frame: int = -1
var _prompt_keycap: PanelContainer
var _prompt_keycap_lbl: Label
var _thief_name_lbl: Label
var _level_badge_lbl: Label
# Top-left Health / Loot / Objectives
var _hp_container: Control
var _hp_clip: Control
var _hp_splatter: TextureRect
var _hp_ticks_box: Control
var _hp_block_cache: Array = []
var _stam_bg: ColorRect
var _loot_lbl: Label

## C-4 experiment: one HUD instance per mission; the recording showed the hp
## frame's right cap and some labels drawn twice with only one HudScript, so the
## build path now accounts for itself (printed once on _ready, exposed via
## debug_hud_counts() and asserted by game/tests/test_t05_ui_contract.gd).
static var _hud_build_serial: int = 0

var hud_build_id: int = 0
var _hp_frame_builds: int = 0
# Bottom-center Stealth Ball & SoundWaves
var _stealth_holder: Control
var _stealth_orb_mat: ShaderMaterial
var _soundwaves_draw: SoundWavesDraw
var _soundwave_energy: float = 0.0
var _soundwave_phase: float = 0.0
var _vis_smooth: float = 0.2
## UI3 Light Gem state (last applied), published to the shader and readable by
## the P5 probe. `_gem_amount` is the smoothed light visibility (0..1); the
## direction is a canvas-space unit vector (+X right, +Y down, +Z to camera).
var _gem_amount: float = 0.2
var _gem_sector_angle: float = atan2(GEM_DEFAULT_DIR.y, GEM_DEFAULT_DIR.x)
var _gem_sector_dir: Vector2 = Vector2(GEM_DEFAULT_DIR.x, GEM_DEFAULT_DIR.y).normalized()
var _gem_sector_z: float = GEM_DEFAULT_DIR.z
var _gem_sector_strength: float = 0.0
## U-4 authored array state. `_gem_array` is only set when all 21 authored
## slices bind; `_gem_array_source` is "authored" for the payload and
## "synthetic" for the probe's in-memory array, so `gem_path()` never calls a
## test binding authored. `_gem_array_checked` makes the load attempt once.
var _gem_orb: ColorRect
var _gem_array: Texture2DArray
var _gem_array_mat: ShaderMaterial
var _gem_array_source: String = ""
var _gem_array_mapping: Dictionary = {}
var _gem_array_checked: bool = false
var _gem_slice_index: int = -1
# Bottom-left Octagonal Tool Hotbar
var _hotbar_anchor: Control
var _slot_containers: Array[Control] = []
var _slot_owned: Array[bool] = [true, true, false, true]
var _slot_icons: Array[TextureRect] = []
var _slot_borders: Array[TextureRect] = []
var _slot_bgs: Array[TextureRect] = []
var _slot_key_lbls: Array[Label] = []
var _slot_last_ids: Array[String] = ["", "", "", ""]
# Bottom-left stolen-key row (above the tool hotbar)
var _keys_anchor: Control
var _keys_lbl: Label
var _keys_sig: String = ""
var _keys_shown: bool = false
# Bottom-right Action Hints
var _action_hints_box: VBoxContainer
var _den_bottom_hints: Array = []
var _last_hints_sig: String = ""
# Dynamic Center Reticle
var _reticle_draw: ReticleDraw
var _crank_prompt_lbl: Label
# Compass PoIs
var _compass_poi_layer: Control
var _compass_poi_pool: Array[TextureRect] = []
var _compass_ko_pool: Array[Label] = []
var _poi_gold_tex: AtlasTexture
var _poi_teal_tex: AtlasTexture
# Safe-room (safe house) marker shown on the Guildhall contract HUD only when
# a safe room is linked (issue #257). Authored glyph: T_Glyph_SafeRoom.png.
var safe_room_marker: TextureRect

var safe_room_linked: bool = false:
	set(value):
		safe_room_linked = value
		_apply_safe_room_marker_visibility()

# Compass verticality arrows (authored T_compass_verticality_arrow): shown for
# a PoI above/below the player's eye plane, flipped for below.
var _compass_verticality_tex: Texture2D
var _compass_verticality_pool: Array[TextureRect] = []

const COMPASS_VERTICALITY_THRESHOLD_M: float = 0.75

# Guard Pips & Offscreen Threat Arcs
var _alert_layer: Control
var _pip_pool: Array[TextureRect] = []
var _offscreen_pool: Array[TextureRect] = []
var _pip_tex_warn: AtlasTexture
var _pip_tex_susp: AtlasTexture
var _pip_tex_alert: AtlasTexture
var _pip_tex_combat: AtlasTexture
var _offscreen_tex: Texture2D

# Lockpicking Timing Minigame (DA_LockpickMinigameVariations)
## A2-I02 (audit_gameplay §2.1 #2): counted opt-in for suites/tests that
## legitimately need the old headless auto-resolve. Default OFF: headless
## start_lockpick_minigame stays open. Every bypass ticks this counter and
## prints a line -- env-only bypass is counted/logged, never silent.
static var _headless_lockpick_bypass_count: int = 0

var _lockpick_db: Dictionary = {}
var _lockpick_root: Control
var _lockpick_dial: LockpickDialDraw
var _lockpick_title_lbl: Label
var _lockpick_track_lbl: Label
var _lockpick_status_lbl: Label
var _lockpick_active: bool = false
var _lockpick_level: int = 1
var _lockpick_tracks: Array = []
var _lockpick_track_idx: int = 0
var _lockpick_cursor_t: float = 0.0
var _lockpick_broken_flags: Array[bool] = []
var _lockpick_jam_timer: float = 0.0
var _lockpick_callback: Callable = Callable()
var _lockpick_prev_mouse: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
## W9-P2 C1: frame stamp for the ESC the lockpick already consumed in
## `_input`. The same frame's `_process` still sees the `pause` action as
## "just pressed" and used to open the pause menu over the cancelled dialog.
## This is the same guard pattern as `_npc_dialogue_closed_frame`; the process
## frame counter is monotonic, so a stale stamp can never match a later frame
## and no explicit reset is needed.
var _pause_consumed_frame: int = -1
# [TAB] Tactical Map Overlay
var _map_root: Control
var _map_panel: Control = null
var _boundary_rows: Array[Dictionary] = []
var _boundary_source: String = "fallback"
var _toast: Control = null
var _run_xp_start: int = -1
var _result_xp_btn: Button = null
## W10-A INV-1e.1/INV-1e.2: the HUD owns at most one rack-up. Each open replaces
## the previous instance (`remove_child()` so the tree never holds two,
## `queue_free()` for the memory); `close()` itself deliberately does not free
## the screen because test_w9p3_screens.gd reads `is_open()` after close.
var _post_match_ui: CanvasLayer = null
var _hint_map_key_lbl: Label = null
var _hint_ping_key_lbl: Label = null
## B2-12g (P5-4): the Map/Ping hint BADGES (PanelContainers holding those
## labels), tracked so an unbound/touch glyph hides the badge instead of
## drawing an empty padded box (authored BPUI_InputActionIcon hides on
## KeyName "None"; port touch has no authored glyph, input_glyphs.gd:23-28).
var _hint_map_badge: PanelContainer = null
var _hint_ping_badge: PanelContainer = null
var _pause_esc_key_lbl: Label = null
var _map_foot_lbl: Label = null
var _carried_used_seen: int = -1
## #137 stash-deposit wiring: snapshot of the previously seen carried entries
## (a read-only diff source — ledger semantics stay in loot_stash/game_state)
## and the previously seen stashed value. A shrink with a grown stash is a
## deposit; a shrink with a flat or fallen stash is a run reset.
var _carried_snapshot: Array = []
var _stashed_value_seen: int = 0
## Lane B2 (#335): 1-frame duplicate suppression for the KF083 stash value
## toast. LootStash.deposit_all() drives show_stash_value_changed() BEFORE the
## carried/stash notify signals fire; the upcoming _on_carried_loot_changed
## then skips its per-item DepositedMajorLoot toast for that deposit. Synthetic
## notify_carried_loot_changed tests (suite 108) never arm this, so they stay
## green. Frame-stamped (not a bool) so a stale arm can never suppress a later
## unrelated shrink.
var _stash_value_toast_frame: int = -1_000_000
## Wave2 Lane E D3: stash confirm gate (opened by loot_container before
## LootStash.deposit_all; pad [X] deposits, pad [B] cancels).
var _stash_confirm_root: Control = null
var _stash_confirm_lbl: Label = null
var _stash_confirm_active: bool = false
var _stash_confirm_callback: Callable = Callable()
## Lane B2 (#335): live extraction -> spectate -> loading widgets on the
## result panel. Hidden unless a live mission escape shows them.
var _spectate_box: VBoxContainer = null
var _spectate_title_lbl: Label = null
var _loading_lbl: Label = null
var _spectate_index: int = -1
## #379: true while the live spectate window (KF103) is up and input-driven.
## Cleared by _advance_spectate_to_postmatch on confirm.
var _spectate_live: bool = false
## #379: set when PostMatchUI Continue already routed to the Den, so the
## trailing `closed` signal does not resurrect the legacy result panel.
var _post_match_continued: bool = false
## #379: the legacy result panel was hidden by _open_post_match_xp and must
## be restored only on a non-Continue close (ESC/back path).
var _result_panel_hidden_by_postmatch: bool = false
var _thief_vision_was_on: bool = false
var _last_won: bool = false
var _last_score: int = 0
var _last_info: Dictionary = {}
var _map_title_lbl: Label
var _map_draw: TacticalMapDraw
var _map_open: bool = false
## #387: signature of the last vault-marker sync (vault positions/open
## states + overlay tab). _refresh_tactical_map runs every frame while the
## map is open; markers rebuild only when this actually changes.
var _vault_marker_sig: String = ""
var _map_prev_mouse: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
## Lane C2 (#336): parchment Map/Clues overlay hosted inside `_map_root`.
## Lane C3 owns the ping radial + safe-room blocks; keep map edits here only.
var _map_overlay: Control = null
## Lane C2 (#336): parchment clue reader overlay.
var _clue_reader: Control = null
# [MMB] Ping Radial & Active World Pings
var _ping_root: Control
var _ping_radial: PingRadialDraw
var _ping_center_lbl: Label
var _ping_cancel_lbl: Label
var _ping_open: bool = false
var _ping_selected: int = 0
var _ping_prev_mouse: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
var _active_pings: Array[Dictionary] = []
var _ping_marker_layer: Control
var _ping_marker_pool: Array[Control] = []
# Mission Start Letter (T_Paper01 + [SPACE] CONTINUE)
var _letter_root: Control
var _letter_title_lbl: Label
var _letter_body_lbl: Label
var _letter_open: bool = false
var _letter_prev_mouse: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
var _letter_blur_backdrop: ColorRect
var _letter_paper: TextureRect
var _letter_scrollbar: Panel
var _letter_continue_btn: Button
var _letter_paper_box: Control
var _letter_body_scroll: float = 0.0
var _letter_body_base_top: float = 0.0
var _letter_hud_visibility: Dictionary = {}
# Thieves' Den Look-At Card
var _den_card_panel: PanelContainer
var _den_card_title_lbl: Label
var _den_card_lines_box: VBoxContainer
## Raw mission card (untranslated keys); display copies derive from this.
var _den_lookat_card: Dictionary = {}
## Pad device badge (InputGlyphs.icon_texture); KBM keeps text keycaps only.
var _den_device_icon: TextureRect


# =============================================================================
# Inner Custom-Draw Controls
# =============================================================================


class SoundWavesDraw extends Control:
	var energy: float = 0.0
	var phase: float = 0.0

	## Port-only: Godot lifecycle/draw glue (BPUI_HUD root: extracted/json/UI/HUD/BPUI_HUD.json)
	func _draw() -> void:
		var center: Vector2 = size * 0.5
		var base_r: float = 46.0
		# Subtle resting brackets at very low opacity.
		var rest_alpha: float = lerpf(0.22, 0.05, clampf(energy * 2.0, 0.0, 1.0))
		if rest_alpha > 0.02:
			var rest_col: Color = Color(0.56, 0.66, 0.90, rest_alpha)
			draw_arc(
				center,
				base_r + 6.0,
				deg_to_rad(-32.0),
				deg_to_rad(32.0),
				18,
				rest_col,
				1.6,
				true,
			)
			draw_arc(
				center,
				base_r + 6.0,
				deg_to_rad(148.0),
				deg_to_rad(212.0),
				18,
				rest_col,
				1.6,
				true,
			)
		if energy <= 0.03:
			return
		var waves: int = 1 + int(clampf(energy * 2.5, 0.0, 2.0))
		for i: int in range(waves):
			var fi: float = float(i)
			var pulse: float = fposmod(phase + fi * 0.34, 1.0)
			var radius: float = base_r + 6.0 + fi * 10.0 + pulse * 10.0
			var span_deg: float = lerpf(26.0, 44.0, energy) - fi * 4.0
			var a: float = clampf(energy * (1.0 - fi * 0.24) * (1.0 - pulse * 0.45), 0.0, 0.92)
			var col: Color = Color(0.96, 0.18, 0.16, a)
			var width: float = lerpf(3.4, 2.0, fi / 3.0)
			draw_arc(
				center,
				radius,
				deg_to_rad(-span_deg),
				deg_to_rad(span_deg),
				22,
				col,
				width,
				true,
			)
			draw_arc(
				center,
				radius,
				deg_to_rad(180.0 - span_deg),
				deg_to_rad(180.0 + span_deg),
				22,
				col,
				width,
				true,
			)


class ReticleDraw extends Control:
	var mode: String = "blackjack"
	var target_valid: bool = false
	var crank_progress: float = 0.0
	var crank_active: bool = false
	var hold_progress: float = 0.0
	## #254 F2 hook-failure flash (0..1, decays in the player). Drawn as a red
	## X over the zipwire reticle while hot; abstract shape, no invented text.
	var deny_flash: float = 0.0

	## Port-only: _draw() Godot Control _draw glue; shipped UI is UMG, redraw is port glue
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		# Center dot always visible.
		draw_circle(c, 2.2, Color(0.96, 0.98, 1.0, 0.92))
		# KF26: active circular hold-progress arc for [HOLD] TAKEDOWN.
		if hold_progress > 0.001:
			var r_hold: float = 22.0
			draw_arc(c, r_hold, 0.0, TAU, 40, Color(0.86, 0.92, 1.0, 0.22), 2.0, true)
			draw_arc(
				c,
				r_hold,
				-PI * 0.5,
				-PI * 0.5 + TAU * clampf(hold_progress, 0.0, 1.0),
				40,
				Color(1.0, 0.94, 0.72, 0.95),
				3.0,
				true,
			)
		if mode == "zipwire":
			if crank_active or crank_progress > 0.001:
				var r_crank: float = 28.0
				draw_arc(c, r_crank, 0.0, TAU, 48, Color(0.45, 0.58, 0.85, 0.35), 2.0, true)
				for k: int in range(6):
					var ang: float = deg_to_rad(float(k) * 60.0 - 90.0)
					var dir: Vector2 = Vector2(cos(ang), sin(ang))
					draw_line(
						c + dir * (r_crank - 5.0),
						c + dir * (r_crank + 5.0),
						Color(0.75, 0.90, 1.0, 0.85),
						1.6,
						true,
					)
				var prog: float = clampf(crank_progress, 0.0, 1.0)
				if prog > 0.005:
					draw_arc(
						c,
						r_crank,
						-PI * 0.5,
						-PI * 0.5 + TAU * prog,
						48,
						Color(0.38, 0.86, 1.0, 0.96),
						3.6,
						true,
					)
			else:
				var col: Color = Color(
					0.45,
					0.94,
					1.0,
					0.95,
				) if target_valid else Color(0.72, 0.82, 0.96, 0.42)
				var r_zw: float = 16.0 if target_valid else 13.0
				draw_arc(c, r_zw, 0.0, TAU, 36, Color(col.r, col.g, col.b, col.a * 0.35), 1.2, true)
				for k: int in range(4):
					var ang: float = deg_to_rad(45.0 + float(k) * 90.0)
					var dir: Vector2 = Vector2(cos(ang), sin(ang))
					draw_line(c + dir * (r_zw - 5.0), c + dir * (r_zw + 4.0), col, 2.0, true)
			# #254 F2: failed launch indication. A red X flashes over the
			# zipwire ring while deny_flash is hot (failed anchor / no charges /
			# cooldown); alpha follows the player's decay, no text involved.
			if deny_flash > 0.001:
				# T09-07: failed launch is the shipped Error semantic palette.
				var dc: Color = ThemeScript.semantic("UI.ColorPalettes.Error")
				dc.a = clampf(deny_flash, 0.0, 1.0) * 0.95
				var dx: float = 18.0
				draw_line(c + Vector2(-dx, -dx), c + Vector2(dx, dx), dc, 3.0, true)
				draw_line(c + Vector2(-dx, dx), c + Vector2(dx, -dx), dc, 3.0, true)
		elif mode == "smoke_bomb" or mode == "slithersap":
			var col2: Color = Color(
				0.95,
				0.92,
				0.65,
				0.85,
			) if target_valid else Color(0.70, 0.76, 0.88, 0.32)
			draw_arc(c, 13.0, deg_to_rad(-155.0), deg_to_rad(-25.0), 18, col2, 1.6, true)
			draw_arc(c, 13.0, deg_to_rad(25.0), deg_to_rad(155.0), 18, col2, 1.6, true)
		elif mode == "fairy":
			var col3: Color = Color(
				0.45,
				0.96,
				0.90,
				0.92,
			) if target_valid else Color(0.65, 0.80, 0.92, 0.38)
			var d: float = 12.0 if target_valid else 9.0
			var pts: PackedVector2Array = PackedVector2Array([
				c + Vector2(
					0,
					-d,
				), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0), c + Vector2(0, -d),
			])
			draw_polyline(pts, col3, 1.6, true)


class LockpickDialDraw extends Control:
	var track_data: Dictionary = {}
	var cursor_t: float = 0.0
	var broken_flags: Array[bool] = []
	var jam_flash: float = 0.0
	var track_idx: int = 0
	var track_total: int = 1

	## Port-only: _draw() Godot Control _draw glue; shipped UI is UMG, redraw is port glue
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var outer_r: float = minf(size.x, size.y) * 0.43
		var track_r: float = outer_r - 16.0
		# Subtle outer Art Nouveau ring.
		draw_arc(c, outer_r, 0.0, TAU, 64, Color(0.28, 0.72, 0.74, 0.55), 2.0, true)
		draw_arc(c, track_r - 16.0, 0.0, TAU, 48, Color(0.24, 0.52, 0.58, 0.35), 1.4, true)
		# Progress pips for multi-track locks.
		for ti: int in range(track_total):
			var pip_x: float = c.x + (float(ti) - float(track_total - 1) * 0.5) * 18.0
			# T09-07: a completed track pip is the shipped Success palette;
			# the active/upcoming pips keep their port teal/slate colours.
			var pip_col: Color = Color(0.30, 0.40, 0.48, 0.65)
			if ti < track_idx:
				pip_col = ThemeScript.semantic("UI.ColorPalettes.Success")
				pip_col.a = 0.95
			elif ti == track_idx:
				pip_col = Color(0.55, 0.94, 0.96, 1.0)
			draw_circle(Vector2(pip_x, c.y + outer_r - 4.0), 4.5, pip_col)

		var dur: float = maxf(0.2, float(track_data.get("duration_s", 1.8)))
		var arc_deg: float = clampf(float(track_data.get("arc_angle_deg", 120.0)), 40.0, 340.0)
		var start_ang: float = -PI * 0.5 - deg_to_rad(arc_deg * 0.5)
		var end_ang: float = start_ang + deg_to_rad(arc_deg)

		# Base jammable track arc.
		# T09-07: the jam flash is the shipped Error semantic palette; the
		# resting track keeps its port dusty-red base colour.
		var base_col: Color = Color(0.55, 0.26, 0.24, 0.75)
		if jam_flash > 0.0:
			base_col = ThemeScript.semantic("UI.ColorPalettes.Error")
			base_col.a = 0.90
		draw_arc(c, track_r, start_ang, end_ang, 56, base_col, 14.0, true)

		# Breakable sweet-spot sections from DA_LockpickMinigameVariations.
		var secs_v: Variant = track_data.get("defined_sections", [])
		if secs_v is Array:
			var secs: Array = secs_v as Array
			for i: int in range(secs.size()):
				var sv: Variant = secs[i]
				if not (sv is Dictionary):
					continue
				var sd: Dictionary = sv as Dictionary
				var s0: float = clampf(float(sd.get("start_s", 0.0)) / dur, 0.0, 1.0)
				var s1: float = clampf(float(sd.get("end_s", 0.2)) / dur, 0.0, 1.0)
				var a0: float = lerpf(start_ang, end_ang, s0)
				var a1: float = lerpf(start_ang, end_ang, s1)
				var is_broken: bool = i < broken_flags.size() and broken_flags[i]
				# Lane C2 (#336, KF108): uncracked tumbler arcs gold/amber, cracked green.
				var sec_col: Color = Color(
					0.10,
					0.90,
					0.40,
					0.98,
				) if is_broken else Color(0.95, 0.72, 0.20, 0.98)
				draw_arc(c, track_r, a0, a1, 24, sec_col, 16.0, true)

		# Track end caps.
		var cap0: Vector2 = c + Vector2(cos(start_ang), sin(start_ang)) * track_r
		var cap1: Vector2 = c + Vector2(cos(end_ang), sin(end_ang)) * track_r
		draw_circle(cap0, 5.0, Color(0.75, 0.92, 0.95, 0.85))
		draw_circle(cap1, 5.0, Color(0.75, 0.92, 0.95, 0.85))

		# Sweeping lockpick cursor needle.
		var frac: float = clampf(cursor_t / dur, 0.0, 1.0)
		var cur_ang: float = lerpf(start_ang, end_ang, frac)
		var dir: Vector2 = Vector2(cos(cur_ang), sin(cur_ang))
		draw_line(
			c + dir * (track_r - 22.0),
			c + dir * (track_r + 18.0),
			Color(0.98, 0.88, 0.48, 1.0),
			3.6,
			true,
		)
		draw_circle(c + dir * track_r, 6.0, Color(1.0, 0.98, 0.85, 1.0))


class TacticalMapDraw extends Control:
	signal map_clicked(world_pos: Vector3)


	var player_pos: Vector3 = Vector3.ZERO


	var player_yaw: float = 0.0


	var guard_points: Array[Dictionary] = []


	var loot_points: Array[Dictionary] = []


	var objective_points: Array[Dictionary] = []


	var ping_points: Array[Dictionary] = []


	var _world_center: Vector2 = Vector2.ZERO


	var _world_span: float = 64.0


	## Authored TATWorldMapBoundary rows for the active map (empty until the
	## producer emits `map_boundaries`; see MapBoundariesScript).
	var boundaries: Array[Dictionary] = []


	var active_boundary: Dictionary = {}


	var boundary_source: String = "fallback"


	## Port-only: Godot lifecycle/draw glue (BPUI_HUD root: extracted/json/UI/HUD/BPUI_HUD.json)
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				var wpos: Vector3 = _screen_to_world(mb.position)
				map_clicked.emit(wpos)
				accept_event()


	## Port-only: _draw() Godot Control _draw glue; shipped UI is UMG, redraw is port glue
	func _draw() -> void:
		_compute_bounds()
		# Blueprint grid backdrop.
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.024, 0.052, 0.072, 0.94), true)
		var grid_col: Color = Color(0.22, 0.56, 0.60, 0.16)
		var step: float = 40.0
		var gx: float = step
		while gx < size.x:
			draw_line(Vector2(gx, 0.0), Vector2(gx, size.y), grid_col, 1.0)
			gx += step
		var gy: float = step
		while gy < size.y:
			draw_line(Vector2(0.0, gy), Vector2(size.x, gy), grid_col, 1.0)
			gy += step
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.28, 0.72, 0.74, 0.55), false, 1.5)

		# Authored TATWorldMapBoundary floors (W9-P3-C4). The primary box is the
		# map extent (already used by _compute_bounds); the secondaries are the
		# floors, the active one highlighted with its authored label. When the
		# generated payload has no boundaries, the HUD draws its labelled
		# fallback window (port stand-in; not authored data).
		var font: Font = ThemeDB.fallback_font
		if not boundaries.is_empty():
			for bv: Variant in boundaries:
				if not (bv is Dictionary):
					continue
				var b: Dictionary = bv as Dictionary
				var bp: Vector3 = b.get("pos", Vector3.ZERO) as Vector3
				var bs: Vector3 = b.get("size", Vector3(16.0, 1.0, 16.0)) as Vector3
				var tl: Vector2 = _world_to_screen(bp + Vector3(-bs.x * 0.5, 0.0, -bs.z * 0.5))
				var br: Vector2 = _world_to_screen(bp + Vector3(bs.x * 0.5, 0.0, bs.z * 0.5))
				var rect: Rect2 = Rect2(tl, br - tl)
				var is_active: bool = str(b.get("name", "")) == str(active_boundary.get("name", ""))
				if bool(b.get("primary", false)):
					draw_rect(rect, Color(0.10, 0.24, 0.28, 0.18), true)
				draw_rect(rect, Color(0.55, 0.92, 0.94, 0.86 if is_active else 0.26),
					false, 2.0 if is_active else 1.0)
			var ly: float = 18.0
			for bv2: Variant in boundaries:
				if not (bv2 is Dictionary):
					continue
				var b2: Dictionary = bv2 as Dictionary
				var label: String = MapBoundariesScript.label_for(b2)
				if label == "":
					continue
				var active2: bool = str(b2.get("name", "")) == str(active_boundary.get("name", ""))
				var col: Color = Color(
					0.86,
					0.97,
					0.98,
					0.95,
				) if active2 else Color(0.55, 0.72, 0.75, 0.62)
				draw_string(
					font,
					Vector2(12.0, ly),
					label,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1.0,
					13,
					col,
				)
				ly += 17.0
			var active_label: String = MapBoundariesScript.label_for(active_boundary)
			if active_label != "":
				draw_string(font, Vector2(0.0, 22.0), active_label, HORIZONTAL_ALIGNMENT_CENTER,
					size.x, 15, Color(0.86, 0.97, 0.98, 0.95))
		elif boundary_source == "fallback":
			# PORT COPY (diagnostic, no authored row): names the invented window.
			draw_string(font, Vector2(12.0, size.y - 14.0),
				"FALLBACK BOUNDS - NO AUTHORED TATWorldMapBoundary",
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color(0.72, 0.55, 0.36, 0.85))

		# Loot dots.
		for lv: Variant in loot_points:
			if lv is Dictionary:
				var pt: Vector2 = _world_to_screen((lv as Dictionary).get("pos", Vector3.ZERO) as Vector3)
				draw_circle(pt, 3.2, Color(0.95, 0.80, 0.36, 0.78))

		# Objectives (gold diamonds). Map buildings grow/shrink with map zoom
		# (KF10/S08 KILCAIRN tokens): marker size tracks _world_span against
		# the 64.0 default so buildings stay world-proportioned (7.0 px at the
		# default span) while guard/loot/ping markers stay screen-constant.
		for ov: Variant in objective_points:
			if ov is Dictionary:
				var pt2: Vector2 = _world_to_screen((ov as Dictionary).get("pos", Vector3.ZERO) as Vector3)
				var d: float = 7.0 * (64.0 / maxf(_world_span, 1.0))
				var poly: PackedVector2Array = PackedVector2Array([
					pt2 + Vector2(
						0,
						-d,
					), pt2 + Vector2(d, 0), pt2 + Vector2(0, d), pt2 + Vector2(-d, 0),
				])
				draw_colored_polygon(poly, Color(0.98, 0.84, 0.34, 0.96))

		# Guards (triangles colored by alert state).
		for gv: Variant in guard_points:
			if gv is Dictionary:
				var gd: Dictionary = gv as Dictionary
				var pt3: Vector2 = _world_to_screen(gd.get("pos", Vector3.ZERO) as Vector3)
				var gcol: Color = Color(
					0.95,
					0.24,
					0.22,
					0.95,
				) if gd.get("combat", false) == true else (
					Color(
						0.98,
						0.58,
						0.20,
						0.92,
					) if gd.get("alerted", false) == true else Color(0.92, 0.82, 0.32, 0.75)
				)
				var tri: PackedVector2Array = PackedVector2Array([
					pt3 + Vector2(0, -6), pt3 + Vector2(5.5, 5), pt3 + Vector2(-5.5, 5),
				])
				draw_colored_polygon(tri, gcol)

		# Active pings (teal rings).
		for pv: Variant in ping_points:
			if pv is Dictionary:
				var pd: Dictionary = pv as Dictionary
				var pt4: Vector2 = _world_to_screen(pd.get("pos", Vector3.ZERO) as Vector3)
				var pcol: Color = pd.get("color", Color(0.45, 0.95, 0.92, 0.96)) as Color
				draw_arc(pt4, 9.0, 0.0, TAU, 24, pcol, 2.0, true)
				draw_circle(pt4, 3.5, pcol)

		# Player marker + facing cone.
		var pp: Vector2 = _world_to_screen(player_pos)
		var fwd_ang: float = -player_yaw - PI * 0.5
		var cone_pts: PackedVector2Array = PackedVector2Array([
			pp,
			pp + Vector2(cos(fwd_ang - 0.45), sin(fwd_ang - 0.45)) * 28.0,
			pp + Vector2(cos(fwd_ang + 0.45), sin(fwd_ang + 0.45)) * 28.0,
		])
		draw_colored_polygon(cone_pts, Color(0.42, 0.92, 0.96, 0.22))
		draw_circle(pp, 6.0, Color(0.55, 0.96, 0.98, 1.0))
		draw_arc(pp, 8.5, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.85), 1.5, true)


	## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
	func _compute_bounds() -> void:
		# Authored map extent: the Primary boundary is the map capture volume
		# (Guildhall _0 is a 235 m wide, 2 m tall capture slab), so its XZ box is the authored
		# frame.
		if not boundaries.is_empty():
			var prim: Dictionary = MapBoundariesScript.primary_for(boundaries)
			if not prim.is_empty():
				var pc: Vector3 = prim.get("pos", Vector3.ZERO) as Vector3
				var ps: Vector3 = prim.get("size", Vector3(64.0, 1.0, 64.0)) as Vector3
				_world_center = Vector2(pc.x, pc.z)
				_world_span = clampf(maxf(ps.x, ps.z), 36.0, 400.0)
				return
		var min_x: float = player_pos.x - 24.0
		var max_x: float = player_pos.x + 24.0
		var min_z: float = player_pos.z - 24.0
		var max_z: float = player_pos.z + 24.0
		var all_lists: Array = [guard_points, loot_points, objective_points, ping_points]
		for lst_v: Variant in all_lists:
			if lst_v is Array:
				for item_v: Variant in (lst_v as Array):
					if item_v is Dictionary:
						var p: Vector3 = (item_v as Dictionary).get("pos", Vector3.ZERO) as Vector3
						min_x = minf(min_x, p.x - 6.0)
						max_x = maxf(max_x, p.x + 6.0)
						min_z = minf(min_z, p.z - 6.0)
						max_z = maxf(max_z, p.z + 6.0)
		_world_center = Vector2((min_x + max_x) * 0.5, (min_z + max_z) * 0.5)
		_world_span = clampf(maxf(max_x - min_x, max_z - min_z), 36.0, 220.0)


	## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
	func _world_to_screen(pos: Vector3) -> Vector2:
		var pad: float = 28.0
		var usable: float = maxf(10.0, minf(size.x, size.y) - pad * 2.0)
		var rel_x: float = (pos.x - _world_center.x) / _world_span
		var rel_z: float = (pos.z - _world_center.y) / _world_span
		return size * 0.5 + Vector2(rel_x, rel_z) * usable


	## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
	func _screen_to_world(pt: Vector2) -> Vector3:
		var pad: float = 28.0
		var usable: float = maxf(10.0, minf(size.x, size.y) - pad * 2.0)
		var rel: Vector2 = (pt - size * 0.5) / usable
		return Vector3(
			_world_center.x + rel.x * _world_span,
			player_pos.y,
			_world_center.y + rel.y * _world_span,
		)


## Data-driven Ping Wheel lives in ping_radial_ui.gd (T09-05: ShowInMenu
## sectors of DA_PingSystemInfo, retraction deadzone of
## DA_TATRadialSettings); the HUD keeps only ping delegation
## (open/close/is_open/get_active_pings).
const PingRadialDraw := preload("res://src/ui/ping_radial_ui.gd")


# =============================================================================
# Lifecycle
# =============================================================================


## Port-only: Godot lifecycle/draw glue (BPUI_HUD root: extracted/json/UI/HUD/BPUI_HUD.json)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# C-4 experiment: account for every HUD build (the recording showed duplicated
	# hp-frame caps / labels with only one HudScript). One line per instance.
	hud_build_id = _hud_build_serial + 1
	_hud_build_serial = hud_build_id
	_sans = _live_font(ThemeScript.font_sans())
	_italic = _live_font(ThemeScript.font_italic())
	_serif = _live_font(ThemeScript.font_serif())
	_typewriter = _live_font(ThemeScript.font_typewriter())
	_sans_fallback_expect = _sans.fallbacks.size() if _sans != null else 0
	_italic_fallback_expect = _italic.fallbacks.size() if _italic != null else 0
	_serif_fallback_expect = _serif.fallbacks.size() if _serif != null else 0
	_typewriter_fallback_expect = _typewriter.fallbacks.size() if _typewriter != null else 0
	# ArtNouveauTheme._cjk_fallbacks() hands every FontFile the *same* static
	# array, so cleanup_static_caches() empties every face's fallbacks in place
	# and the TextServer fd goes null. Give the faces this HUD uses their own
	# arrays so a mission teardown can no longer poison them.
	_detach_font_fallbacks()
	_load_lockpick_db()
	# Deterministic pause-footer seed: the mission's published map seed. The
	# old wall-clock seed changed every HUD session for the same run.
	_run_seed = int(GameState.active_map_seed)

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	if not get_viewport().size_changed.is_connected(_on_viewport_size_changed):
		get_viewport().size_changed.connect(_on_viewport_size_changed)

	# Disguise vignette (full-screen overlay, hidden unless disguised).
	disguise_vignette = _tex_rect_full("res://assets/ue/Raw/Art/UI/HUD/T_Disguise_Vignette02.png")
	if disguise_vignette != null:
		disguise_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		disguise_vignette.visible = false
		_root.add_child(disguise_vignette)

	# Clean Thief Vision outer edge vignette (NO flat cyan full-screen wash!).
	thief_vision_overlay = ColorRect.new()
	thief_vision_overlay.name = "ThiefVisionVignette"
	thief_vision_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	thief_vision_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thief_vision_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	var tv_sh: Shader = Shader.new()
	tv_sh.code = THIEF_VISION_VIGNETTE_SHADER
	var tv_mat: ShaderMaterial = ShaderMaterial.new()
	tv_mat.shader = tv_sh
	tv_mat.set_shader_parameter("strength", 1.0)
	thief_vision_overlay.material = tv_mat
	thief_vision_overlay.visible = false
	_root.add_child(thief_vision_overlay)

	# World-projected alert pips, offscreen threat arcs & ping markers.
	_alert_layer = Control.new()
	_alert_layer.name = "AlertOverlayLayer"
	_alert_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_alert_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_alert_layer)
	_init_alert_textures()

	_ping_marker_layer = Control.new()
	_ping_marker_layer.name = "PingMarkerLayer"
	_ping_marker_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ping_marker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ping_marker_layer)

	# Clue toast label (top-center below compass).
	clue_toast_lbl = Label.new()
	clue_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	# #389: offsets, not .position after a CENTER preset (position resolves
	# against the parent size at assignment time and drifts on rebuilds).
	clue_toast_lbl.offset_left = -280.0
	clue_toast_lbl.offset_top = 56.0
	clue_toast_lbl.offset_right = 280.0
	clue_toast_lbl.offset_bottom = 100.0
	clue_toast_lbl.custom_minimum_size = Vector2(560, 44)
	clue_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clue_toast_lbl.add_theme_font_size_override("font_size", 15)
	clue_toast_lbl.add_theme_color_override("font_color", Color(0.65, 0.92, 1.0))
	clue_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clue_toast_lbl.visible = false
	_root.add_child(clue_toast_lbl)

	# A5-16 subtitle label (bottom-center; driven by subtitle_shown).
	subtitle_lbl = Label.new()
	subtitle_lbl.name = "SubtitleLabel"
	subtitle_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle_lbl.offset_left = -320.0
	subtitle_lbl.offset_top = -96.0
	subtitle_lbl.offset_right = 320.0
	subtitle_lbl.offset_bottom = -56.0
	subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_lbl.add_theme_font_size_override("font_size", 15)
	subtitle_lbl.add_theme_color_override("font_color", Color(0.65, 0.92, 1.0))
	subtitle_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle_lbl.visible = false
	_root.add_child(subtitle_lbl)
	_bind_subtitle_signal()

	# Downed countdown label.
	downed_lbl = Label.new()
	downed_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	downed_lbl.offset_left = -280.0
	downed_lbl.offset_top = 104.0
	downed_lbl.offset_right = 280.0
	downed_lbl.offset_bottom = 148.0
	downed_lbl.custom_minimum_size = Vector2(560, 44)
	downed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	downed_lbl.add_theme_font_size_override("font_size", 26)
	# T09-07: downed state is the shipped Error semantic palette.
	downed_lbl.add_theme_color_override(
		"font_color",
		ThemeScript.semantic("UI.ColorPalettes.Error"),
	)
	downed_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	downed_lbl.add_theme_constant_override("shadow_offset_x", 2)
	downed_lbl.add_theme_constant_override("shadow_offset_y", 2)
	downed_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	downed_lbl.visible = false
	_root.add_child(downed_lbl)

	# Steam knockout loop (SF-01, #333): `[X] [HOLD] RESPAWN` (KF055) + the
	# safe-room enemy-disperse block line (KF068). Centre-screen prompt shown
	# only during the respawn window; the block line only when an enemy is
	# inside the safe room.
	respawn_lbl = Label.new()
	respawn_lbl.name = "RespawnPrompt"
	respawn_lbl.set_anchors_preset(Control.PRESET_CENTER)
	respawn_lbl.offset_left = -280.0
	respawn_lbl.offset_top = -20.0
	respawn_lbl.offset_right = 280.0
	respawn_lbl.offset_bottom = 16.0
	respawn_lbl.custom_minimum_size = Vector2(560, 36)
	respawn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	respawn_lbl.add_theme_font_size_override("font_size", 22)
	respawn_lbl.add_theme_color_override("font_color", Color(0.62, 0.66, 1.0))
	respawn_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	respawn_lbl.add_theme_constant_override("shadow_offset_x", 2)
	respawn_lbl.add_theme_constant_override("shadow_offset_y", 2)
	respawn_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	respawn_lbl.visible = false
	_root.add_child(respawn_lbl)
	respawn_block_lbl = Label.new()
	respawn_block_lbl.name = "RespawnBlockMessage"
	respawn_block_lbl.set_anchors_preset(Control.PRESET_CENTER)
	respawn_block_lbl.offset_left = -360.0
	respawn_block_lbl.offset_top = 16.0
	respawn_block_lbl.offset_right = 360.0
	respawn_block_lbl.offset_bottom = 44.0
	respawn_block_lbl.custom_minimum_size = Vector2(720, 28)
	respawn_block_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	respawn_block_lbl.add_theme_font_size_override("font_size", 15)
	respawn_block_lbl.add_theme_color_override("font_color", Color(0.62, 0.66, 1.0, 0.9))
	respawn_block_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	respawn_block_lbl.visible = false
	_root.add_child(respawn_block_lbl)

	# W7E door banner (endgame only). Sits below the downed countdown so both
	# can never overlap; the countdown in the objective strip stays the compact
	# form while this spells out the collapsed-door rule.
	door_lbl = Label.new()
	door_lbl.name = "DoorWarningLabel"
	door_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	door_lbl.offset_left = -360.0
	door_lbl.offset_top = 144.0
	door_lbl.offset_right = 360.0
	door_lbl.offset_bottom = 176.0
	door_lbl.custom_minimum_size = Vector2(720, 32)
	door_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	door_lbl.add_theme_font_size_override("font_size", 17)
	door_lbl.add_theme_color_override("font_color", Color(0.96, 0.78, 0.34))
	door_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	door_lbl.add_theme_constant_override("shadow_offset_x", 2)
	door_lbl.add_theme_constant_override("shadow_offset_y", 2)
	door_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	door_lbl.visible = false
	_root.add_child(door_lbl)

	_build_compass_strip(_root)
	_build_thief_plate(_root)
	_build_top_left_health_and_objectives(_root)
	_build_stealth_ball_and_soundwaves(_root)
	_build_reticle_and_prompt(_root)
	_build_action_hints(_root)
	_build_den_lookat_card(_root)
	_build_fps_overlay(_root)

	hotbar_lbl = Label.new()
	hotbar_lbl.visible = false
	_root.add_child(hotbar_lbl)

	var is_hub: bool = _is_den_hub()
	if not is_hub and not MobileProfile.is_mobile():
		_build_tool_hotbar(_root)
	_build_key_row(_root)

	_build_lockpick_minigame(_root)
	_build_map_overlay(_root)
	_build_clue_reader(_root)
	_build_ping_radial(_root)
	_build_mission_letter(_root)
	_build_result_panel(_root)
	_build_pause_menu(_root)

	# Issue #257: safe-house marker on the Guildhall contract HUD, shown only
	# when a safe room is linked. Uses the authored T_Glyph_SafeRoom icon.
	# H-H22: safe-room marker anchored compass-adjacent (KF035) instead of a
	# raw _root child at (0,0): center-top, just right of the 580 px compass
	# strip (half-width 290), mirroring the KO skull on the left. Visibility
	# still follows set_safe_room_linked via the property setter.
	safe_room_marker = TextureRect.new()
	safe_room_marker.name = "SafeRoomMarker"
	# M3 #22/#23: luminance→alpha conversion (see SAFE_ROOM_GLYPH_TINT). Falls
	# back to the raw texture if the image cannot be decoded.
	safe_room_marker.texture = load(SAFE_ROOM_ICON_PATH) as Texture2D
	safe_room_marker.material = _safe_room_glyph_material()
	safe_room_marker.visible = safe_room_linked
	safe_room_marker.custom_minimum_size = Vector2(24.0, 24.0)
	safe_room_marker.set_anchors_preset(Control.PRESET_CENTER_TOP)
	safe_room_marker.offset_left = 298.0
	safe_room_marker.offset_top = 8.0
	safe_room_marker.offset_right = 322.0
	safe_room_marker.offset_bottom = 32.0
	safe_room_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _root != null:
		_root.add_child(safe_room_marker)
	_apply_safe_room_marker_visibility()

	print("TAT-2 HUD build: id=%d root_children=%d hp_frame=%d hp_fill=%d objectives=%d" % [
		hud_build_id, _root.get_child_count(), int(debug_hud_counts().get("hp_frames", 0)),
		int(debug_hud_counts().get("hp_fills", 0)), int(debug_hud_counts().get("objectives", 0))])

	# Wire global buses safely.
	var nb: Node = get_node_or_null("/root/NoiseBus")
	if nb != null and nb.has_signal("noise_emitted"):
		nb.connect("noise_emitted", _on_noise_emitted)
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and gs.has_signal("mission_letter_requested"):
		gs.connect("mission_letter_requested", _on_mission_letter_requested)
	_setup_authored_toast()
	_capture_run_xp_start()
	_suppress_invented_loot_labels()
	# W9-P3-C3: a device swap re-texts the built-once glyph labels (InputGlyphs
	# tracks the active device in InputContext.note_event).
	var ic: Node = get_node_or_null("/root/InputContext")
	if ic != null and ic.has_signal("device_changed"):
		if not ic.is_connected("device_changed", _on_input_device_changed):
			ic.connect("device_changed", _on_input_device_changed)


## Issue #257: safe-house marker visibility follows the linked safe-room state.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _apply_safe_room_marker_visibility() -> void:
	if safe_room_marker != null:
		safe_room_marker.visible = safe_room_linked


## M3 #22/#23: the authored glyph PNG is opaque luminance-only (alpha 255
## everywhere, measured), so the raw TextureRect draws a solid black square.
## `MI_ThiefWriting_SafeRoom` shows the authored compositing: Additive,
## InTexture=T_Glyph_SafeRoom, OpacityMaskClipValue 0.3333, GlyphColor
## #8CFFBB. M10: reproduced as a CanvasItem shader on the raw texture
## (alpha = smoothstep(clip, 1, luminance), RGB = tint) so the authored
## resource_path provenance survives (suites 133/W4.18 pin it).
const SAFE_ROOM_GLYPH_SHADER: String = """
shader_type canvas_item;
uniform float clip_value = 0.3333;
uniform vec4 glyph_tint : source_color = vec4(0.260417, 1.0, 0.497258, 1.0);
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lum = (tex.r + tex.g + tex.b) / 3.0;
	float a = smoothstep(clip_value, 1.0, lum);
	COLOR = vec4(glyph_tint.rgb, a) * tex.a;
}
"""


## M10: the alpha-key treatment moved from pixel processing (which broke
## the authored texture's resource_path provenance, pinned by suites
## 133/W4.18) to a CanvasItem shader on the raw authored texture. Same
## authored compositing: alpha = smoothstep(clip, 1, luminance), RGB =
## tint; the node's modulate stays free.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _safe_room_glyph_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = SAFE_ROOM_GLYPH_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("clip_value", SAFE_ROOM_GLYPH_CLIP)
	mat.set_shader_parameter("glyph_tint", SAFE_ROOM_GLYPH_TINT)
	return mat


## M3 #82: total shaped height of the briefing body. `get_line_count()` needs
## a draw pass and reads 0/1 headless before first paint (the probe's P5.36
## measures via TextServer for the same reason), so shape the text here the
## same way `format_briefing_layout` does. Returns 0 when there is no body.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _letter_body_total_height() -> float:
	if _letter_body_lbl == null or _typewriter == null:
		return 0.0
	var text: String = _letter_body_lbl.text
	if text.strip_edges() == "":
		return 0.0
	var ts: TextServer = TextServerManager.get_primary_interface()
	var rid: RID = ts.create_shaped_text()
	ts.shaped_text_add_string(
		rid,
		text.replace("\r\n", "\n"),
		_typewriter.get_rids(),
		BRIEFING_FONT_SIZE,
	)
	var size: Vector2 = ts.shaped_text_get_size(rid)
	ts.free_rid(rid)
	return size.y


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _letter_scroll_by(lines_delta: float) -> void:
	if _letter_body_lbl == null:
		return
	var view_h: float = _letter_body_visible_height(_letter_body_base_top)
	var line_h: float = 24.0
	var font: Font = _letter_body_lbl.get_theme_font("font")
	if font != null:
		line_h = font.get_height(BRIEFING_FONT_SIZE)
	var total_h: float = _letter_body_total_height()
	_letter_body_scroll = clampf(
		_letter_body_scroll + lines_delta * line_h,
		0.0,
		maxf(total_h - view_h, 0.0),
	)
	_letter_body_lbl.position.y = _letter_body_base_top - _letter_body_scroll
	_update_letter_scrollbar()


## Steam: T_Glyph_SafeRoom glyph (extracted/json/Art/UI/Icons/T_Glyph_SafeRoom.json);
## MI_ThiefWriting_SafeRoom
## (extracted/json/Gameplay/Indicators/GlyphMaterialInstances/MI_ThiefWriting_SafeRoom.json)
func set_safe_room_linked(linked: bool) -> void:
	safe_room_linked = linked


## Steam: T_Glyph_SafeRoom glyph (extracted/json/Art/UI/Icons/T_Glyph_SafeRoom.json)
func set_safe_room_marker_visible(visible: bool) -> void:
	safe_room_linked = visible


## Steam: T_Glyph_SafeRoom glyph (extracted/json/Art/UI/Icons/T_Glyph_SafeRoom.json)
func set_safe_room_marker(linked: bool) -> void:
	safe_room_linked = linked


## W9-P3-C4: authored loot toast (`BPUI_ToastWidget` / `Toasts.MajorLootTaken`).
## GameState.carried_loot_changed fires once per accepted pickup; the toast is
## the authored major-loot row, minor pickups keep the HUD counter only.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _setup_authored_toast() -> void:
	if _toast != null:
		return
	_toast = UIToastScript.new()
	_toast.name = "AuthoredToastStack"
	_root.add_child(_toast)
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("carried_slots_used"):
		_carried_used_seen = int(gs.call("carried_slots_used"))
		_stashed_value_seen = int(gs.get("stashed_loot_value"))
		var seed_v: Variant = gs.get("carried_loot")
		if seed_v is Array:
			_snapshot_carried(seed_v as Array)
	if gs != null and gs.has_signal("carried_loot_changed"):
		if not gs.is_connected("carried_loot_changed", _on_carried_loot_changed):
			gs.connect("carried_loot_changed", _on_carried_loot_changed)
	# Lane B2 (#335): vault-opened toast. Lane B1 owns the GameState signal, so
	# this stays guarded: a tree without vault doors simply never toasts.
	if gs != null and gs.has_signal("vault_opened"):
		if not gs.is_connected("vault_opened", _on_vault_opened):
			gs.connect("vault_opened", _on_vault_opened)
	if gs != null and gs.has_signal("knockout_count_changed"):
		if not gs.is_connected("knockout_count_changed", set_knockout_count):
			gs.connect("knockout_count_changed", set_knockout_count)
	if gs != null and gs.has_signal("knockout_positions_changed"):
		if not gs.is_connected("knockout_positions_changed", set_knockout_positions):
			gs.connect("knockout_positions_changed", set_knockout_positions)
	# H-C05.2 (D11): a HUD built after a KO (respawn/rebuild) seeds from the
	# live run state. The compass reads GameState.knockout_positions every
	# frame, so seeding only retires the old counter label here.
	if gs != null:
		var seeded_v: Variant = gs.get("knockout_count")
		if seeded_v != null:
			set_knockout_count(int(seeded_v))


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_carried_loot_changed(used: int, _maximum: int, _value: int) -> void:
	if _toast == null:
		return
	var gs: Node = get_node_or_null("/root/GameState")
	if gs == null:
		return
	var carried_v: Variant = gs.get("carried_loot")
	var carried: Array = carried_v as Array if carried_v is Array else []
	var stashed_now: int = int(gs.get("stashed_loot_value"))
	# Only a GROWTH is a pickup: a stash deposit / run reset also emits this
	# signal with fewer (or zero) slots. The baseline is ALWAYS updated, so the
	# first major pickup after a stash/reset is not swallowed (audit-c4 5c).
	var grew: bool = _carried_used_seen < 0 or used > _carried_used_seen
	# #137: the deposit diff. carried_loot is already post-mutation when this
	# fires, so deposited majors are previous-snapshot entries missing now.
	# loot_stash.deposit_all() is the only shrink that grows the stash (a run
	# reset zeroes it), so a grown stash names the shrink a deposit.
	var removed_majors: Array[String] = _removed_major_names(carried)
	var stash_grew: bool = stashed_now > _stashed_value_seen
	_carried_used_seen = used
	_stashed_value_seen = stashed_now
	_snapshot_carried(carried)
	# Lane B2 (#335): the KF083 value toast already covered this deposit (armed
	# by show_stash_value_changed within the last frame). Consume the arm and
	# skip the per-item duplicate; the baselines above still update.
	if Engine.get_process_frames() - _stash_value_toast_frame <= 1:
		_stash_value_toast_frame = -1_000_000
		return
	if not grew:
		# DT_ToastConfig NewRow_0 is Toast.Type.Gameplay.Loot.Deposited: the
		# authored template is ST_Toasts.DepositedMajorLoot_Local. Minor
		# deposits have no authored row, so they stay silent (C4.40).
		for deposited_name: String in removed_majors:
			if stash_grew and deposited_name != "":
				_toast.call("show_stashed_loot", deposited_name, "")
		return
	if carried.is_empty():
		return
	var last_v: Variant = carried[carried.size() - 1]
	if not (last_v is Dictionary):
		return
	var entry: Dictionary = last_v as Dictionary
	# DT_ToastConfig NewRow_12 is Toast.Type.Gameplay.Loot.Taken: the authored
	# template is ST_Toasts.MajorLootTaken. Minor loot has no authored toast row.
	if str(entry.get("tier", "")) != "major":
		return
	var loot_name: String = str(entry.get("display_name", entry.get("name", ""))).strip_edges()
	if loot_name == "":
		return
	_toast.call("show_major_loot", loot_name, "")


## #137: multiset diff of major display names (previous snapshot minus live
## carried). Entries key by tier|display_name so two identical majors both
## toast and a renamed entry cannot silently pair.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _removed_major_names(carried: Array) -> Array[String]:
	var pending: Dictionary = {}
	for prev_v: Variant in _carried_snapshot:
		if not (prev_v is Dictionary):
			continue
		var prev: Dictionary = prev_v as Dictionary
		if str(prev.get("tier", "")) != "major":
			continue
		var key: String = "major|" + str(prev.get("display_name", prev.get("name", ""))).strip_edges()
		pending[key] = int(pending.get(key, 0)) + 1
	for cur_v: Variant in carried:
		if not (cur_v is Dictionary):
			continue
		var cur: Dictionary = cur_v as Dictionary
		if str(cur.get("tier", "")) != "major":
			continue
		var ckey: String = "major|" + str(cur.get("display_name", cur.get("name", ""))).strip_edges()
		if int(pending.get(ckey, 0)) > 0:
			pending[ckey] = int(pending[ckey]) - 1
	var out: Array[String] = []
	for key: String in pending:
		for _i: int in range(int(pending[key])):
			var loot_name: String = key.substr(6)
			if loot_name != "":
				out.append(loot_name)
	return out


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _snapshot_carried(carried: Array) -> void:
	_carried_snapshot = carried.duplicate()


## Lane B2 (#335): vault-opened toast (Lane B1 signal, guarded connect).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_vault_opened(_door_id: String = "") -> void:
	show_stacked_toast(UIStringsScript.loc("You opened the vault!"))


## Lane B2 (#335, KF083): authored StashValueChanged toast, driven directly by
## LootStash.deposit_all(). Arms the 1-frame duplicate suppression consumed by
## the notify that follows (see _on_carried_loot_changed).
## Steam: BPUI_ToastWidget (extracted/json/UI/HUD/BPUI_ToastWidget.json); UTATToastWidget
## HandleOnToastReceived (TAT.hpp:13245)
func show_stash_value_changed(delta_value: int, total_value: int) -> Dictionary:
	_stash_value_toast_frame = int(Engine.get_process_frames())
	if _toast != null and _toast.has_method("show_stash_value_changed"):
		return _toast.call("show_stash_value_changed", delta_value, total_value) as Dictionary
	return { "shown": false }


## Wave2 Lane E D3: stash confirm panel. Shows Cash in Hand (depositable
## carried value) and Stashed (banked value) plus a device-aware keycap line
## (KBM: live jump/cancel keys; pad: [X]/[B]). Returns false if unbuildable.
## Steam: BPUI_StashModal (extracted/json/UI/Stashes/BPUI_StashModal.json) — confirm-gate semantics
## STILL_UNVERIFIED
func show_stash_confirm(cash_in_hand: int, stashed: int, on_confirm: Callable) -> bool:
	_ensure_stash_confirm_built()
	if _stash_confirm_root == null or _stash_confirm_lbl == null:
		return false
	_stash_confirm_callback = on_confirm
	_stash_confirm_lbl.text = "%s: %s\n%s: %s\n%s    %s" % [
		UIStringsScript.st_text("ST_Screens", "Screen.PostMatch.CashInHand", "Cash in Hand"),
		GameState.format_thousands(cash_in_hand),
		UIStringsScript.loc("Stashed"),
		GameState.format_thousands(stashed),
		_stash_confirm_deposit_text(),
		_stash_confirm_cancel_text()]
	_stash_confirm_active = true
	_stash_confirm_root.visible = true
	return true


## Device-aware stash confirm verbs: pad keeps the authored [X]/[B] action
## glyphs, KBM re-keys with the live jump/cancel bindings. Touch: the mobile
## Use button dispatches InputEventAction("interact") with no keycode (see the
## joypad-block action catch in _input), so touch deposits via the interact
## action; no touch Cancel exists (mobile has no cancel action — its pause
## button toggles the pause menu), so touch cancellation stays KBM/pad-only.
## Single source of truth for the panel text and the _input key handling.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _stash_confirm_deposit_text() -> String:
	if InputGlyphs.current_device() == InputGlyphs.DEVICE_PAD:
		return InputGlyphs.prompt("interact", UIStringsScript.loc("Deposit"))
	return "[F] %s" % UIStringsScript.loc("Deposit")


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _stash_confirm_cancel_text() -> String:
	if InputGlyphs.current_device() == InputGlyphs.DEVICE_PAD:
		# B, not MENU: the confirm handler accepts JOY_BUTTON_B (review R19); prompt("pause")
		# renders the Start glyph.
		return "[%s] %s" % [
			InputGlyphs.key_label("Gamepad_FaceButton_Right"),
			UIStringsScript.loc("Cancel"),
		]
	return "[ESC] %s" % UIStringsScript.loc("Cancel")


## Refresh the confirm keycap line on a device swap while the panel is open.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _refresh_stash_confirm_text() -> void:
	if not _stash_confirm_active or _stash_confirm_lbl == null:
		return
	var lines: PackedStringArray = _stash_confirm_lbl.text.split("\n")
	if lines.size() < 3:
		return
	lines[2] = "%s    %s" % [_stash_confirm_deposit_text(), _stash_confirm_cancel_text()]
	_stash_confirm_lbl.text = "\n".join(lines)


## Steam: BPUI_StashModal (extracted/json/UI/Stashes/BPUI_StashModal.json)
func is_stash_confirm_open() -> bool:
	return _stash_confirm_active and _stash_confirm_root != null and _stash_confirm_root.visible


## Steam: BPUI_StashModal (extracted/json/UI/Stashes/BPUI_StashModal.json)
func stash_confirm_text() -> String:
	return _stash_confirm_lbl.text if _stash_confirm_lbl != null else ""


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _resolve_stash_confirm(confirmed: bool) -> void:
	if not _stash_confirm_active:
		return
	_stash_confirm_active = false
	if _stash_confirm_root != null:
		_stash_confirm_root.visible = false
	var cb: Callable = _stash_confirm_callback
	_stash_confirm_callback = Callable()
	if confirmed and cb.is_valid():
		cb.call()


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _ensure_stash_confirm_built() -> void:
	if _stash_confirm_root != null:
		return
	_stash_confirm_root = Control.new()
	_stash_confirm_root.name = "StashConfirmPanel"
	_stash_confirm_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stash_confirm_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stash_confirm_root.visible = false
	add_child(_stash_confirm_root)
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.006, 0.010, 0.022, 0.56)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stash_confirm_root.add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stash_confirm_root.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		ThemeScript.teal_panel_style(2, 8, Color(0.025, 0.052, 0.070, 0.92), 18),
	)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(panel)
	_stash_confirm_lbl = Label.new()
	_stash_confirm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stash_confirm_lbl.add_theme_font_size_override("font_size", 17)
	_stash_confirm_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	_stash_confirm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_stash_confirm_lbl)


## RE-L/C5-03: the world-space loot Label3D (font 28, no panel) is port
## invented. The authored pickup is the HUD toast above, so the HUD suppresses
## the label. The creation site (game/src/interact/loot_item.gd) is a P2-owned
## file; deleting it there is recorded as BLOCKED-ON P2 in the W9-P3 report.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _hide_all_loot_labels() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	for n: Node in tree.get_nodes_in_group("loot"):
		_hide_loot_label(n)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _suppress_invented_loot_labels() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	for n: Node in tree.get_nodes_in_group("loot"):
		_hide_loot_label(n)
	if not tree.node_added.is_connected(_on_hud_node_added):
		tree.node_added.connect(_on_hud_node_added)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_hud_node_added(n: Node) -> void:
	if n is Node3D:
		# H-H29: `n` may be freed before a bare call_deferred arg is
		# delivered ("Cannot convert argument 1 from Object to Object", the
		# 58/run errscan class). A WeakRef survives the free, so the deferred
		# body degrades to a validity check instead of an engine error.
		Callable(self, "_hide_loot_label_if_grouped").bind(weakref(n)).call_deferred()


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _hide_loot_label_if_grouped(wr: WeakRef) -> void:
	var n: Variant = wr.get_ref()
	if n == null or not is_instance_valid(n):
		return
	if (n as Node).is_in_group("loot"):
		_hide_loot_label(n as Node)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _hide_loot_label(n: Node) -> void:
	if n == null or not is_instance_valid(n):
		return
	if not (n.get("label") is Label3D):
		return
	# The property exists on the loot-item script; never poke an unrelated node.
	if n.get("label") == null:
		return
	(n.get("label") as Label3D).visible = false


## W9-P3-C1: the XP at HUD creation. mission_controller awards the run's XP
## before show_result, so `now - run_start` is the measured award for the
## post-match XP screen (0 on capture/free play, -1 when unreadable).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _capture_run_xp_start() -> void:
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if ss == null or not ss.has_method("get_level_progress"):
		_run_xp_start = -1
		return
	var prog: Variant = ss.call("get_level_progress")
	if not (prog is Dictionary):
		_run_xp_start = -1
		return
	var d: Dictionary = prog as Dictionary
	var total: int = int(ss.call("xp_total_for_level", int(d.get("level", 1)))) + int(d.get("xp_in_level", 0))
	_run_xp_start = total


## Port-only: SaveSystem XP-delta arithmetic (no shipped getter)
func run_xp_awarded() -> int:
	if _run_xp_start < 0:
		return -1
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if ss == null or not ss.has_method("get_level_progress"):
		return -1
	var prog: Variant = ss.call("get_level_progress")
	if not (prog is Dictionary):
		return -1
	var d: Dictionary = prog as Dictionary
	var total: int = int(ss.call("xp_total_for_level", int(d.get("level", 1)))) + int(d.get("xp_in_level", 0))
	return maxi(total - _run_xp_start, 0)


## Test hooks (W9-P3): the authored-boundary source for the current map, the
## pause panel and its first focusable control.
## Port-only: test hook over map_boundaries producer payload
func map_boundary_source() -> String:
	return _boundary_source


## Port-only: test hook over map_boundaries producer payload
func map_boundary_rows() -> Array[Dictionary]:
	return _boundary_rows


## Port-only: test hook
func pause_panel_for_test() -> Control:
	return _pause_panel_for_focus


## Port-only: test hook
func pause_first_control_for_test() -> Control:
	if _pause_panel_for_focus == null:
		return null
	var controls: Array[Control] = FocusNavScript.focusable_controls(_pause_panel_for_focus)
	return controls[0] if not controls.is_empty() else null


## M07 (#378): the letter CONTINUE glyph is built once ([SPACE] on KBM,
## [A] on pad), so a device swap must re-render it like the lockpick prompt.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _refresh_letter_continue_text() -> void:
	if _letter_continue_btn != null:
		_letter_continue_btn.text = ("[%s]  " + UIStringsScript.st_upper("ST_Screens", "Screen.Continue", "CONTINUE")) % InputGlyphs.text("jump")


## W9-P3-C3: live glyph re-render on a device swap. The labels below are built
## once at HUD construction, so without this a pad player keeps reading [TAB].
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_input_device_changed(_device: String) -> void:
	_refresh_hotbar_keycap_text()
	_refresh_hint_keycap_text()
	if _pause_esc_key_lbl != null:
		_pause_esc_key_lbl.text = InputGlyphs.bracket("pause")
	if _map_foot_lbl != null:
		_map_foot_lbl.text = InputGlyphs.format_legend(
			UIStringsScript.loc("[LMB] PLACE WAYPOINT   ·   [TAB] / [ESC] CLOSE MAP"), MAP_LEGEND_ACTIONS)
	if respawn_lbl != null and respawn_lbl.visible:
		respawn_lbl.text = _respawn_hold_prompt_text()
	# Lane C3: ping cancel line + Den card glyphs follow the new device.
	if _ping_cancel_lbl != null:
		_ping_cancel_lbl.text = PingRadialDraw.cancel_text()
	if _ping_open:
		_refresh_ping_center()
	if _den_card_panel != null and _den_card_panel.visible:
		_refresh_den_glyphs()
	# INF-H09: the lockpick prompt is built once, so a device swap must re-render
	# it (KBM SPACE/ESC <-> pad X/B).
	if _lockpick_status_lbl != null:
		_lockpick_status_lbl.text = _lockpick_prompt_text()
	# H-M24: the crank ring prompt is built once too (see _crank_prompt_text);
	# without this a pad player keeps reading [LMB] after the swap.
	if _crank_prompt_lbl != null:
		_crank_prompt_lbl.text = _crank_prompt_text()
	# Stash confirm keycap line follows the device too ([F]/[ESC] <-> [X]/[B]).
	_refresh_stash_confirm_text()
	_refresh_letter_continue_text()


## Port-only: Godot lifecycle/draw glue (BPUI_HUD root: extracted/json/UI/HUD/BPUI_HUD.json)
func _exit_tree() -> void:
	var nb: Node = get_node_or_null("/root/NoiseBus")
	if (nb != null
			and nb.has_signal("noise_emitted")
			and nb.is_connected("noise_emitted", _on_noise_emitted)):
		nb.disconnect("noise_emitted", _on_noise_emitted)
	var gs: Node = get_node_or_null("/root/GameState")
	if (gs != null
			and gs.has_signal("mission_letter_requested")
			and gs.is_connected("mission_letter_requested", _on_mission_letter_requested)):
		gs.disconnect("mission_letter_requested", _on_mission_letter_requested)
	if (gs != null
			and gs.has_signal("knockout_count_changed")
			and gs.is_connected("knockout_count_changed", set_knockout_count)):
		gs.disconnect("knockout_count_changed", set_knockout_count)
	if (gs != null
			and gs.has_signal("knockout_positions_changed")
			and gs.is_connected("knockout_positions_changed", set_knockout_positions)):
		gs.disconnect("knockout_positions_changed", set_knockout_positions)
	# H-C05.2: every signal connected in _setup_authored_toast must be released
	# here; carried_loot_changed / vault_opened were left attached.
	if (gs != null
			and gs.has_signal("carried_loot_changed")
			and gs.is_connected("carried_loot_changed", _on_carried_loot_changed)):
		gs.disconnect("carried_loot_changed", _on_carried_loot_changed)
	if (gs != null
			and gs.has_signal("vault_opened")
			and gs.is_connected("vault_opened", _on_vault_opened)):
		gs.disconnect("vault_opened", _on_vault_opened)
	var ic: Node = get_node_or_null("/root/InputContext")
	if (ic != null
			and ic.has_signal("device_changed")
			and ic.is_connected("device_changed", _on_input_device_changed)):
		ic.disconnect("device_changed", _on_input_device_changed)


# =============================================================================
# HUD Layout Builders
# =============================================================================


## W5D: nearest of the eight authored headings to a compass angle in degrees
## (0 = north, clockwise). The centre tick is the only heading shown now.
## Steam: BPUI_Compass (extracted/json/UI/Compass/BPUI_Compass.json); UTATCompassWidget
## (TAT.hpp:9153)
static func compass_heading_name(deg: float) -> String:
	return COMPASS_DIRECTIONS[int(round(fposmod(deg, 360.0) / 45.0)) % COMPASS_DIRECTIONS.size()]


## W5D: write the single centre heading (kept separate so a structural test
## can exercise the mapping without a live player).
## Steam: BPUI_Compass (extracted/json/UI/Compass/BPUI_Compass.json); UTATCompassWidget
## _SetCompassPOIPosition (TAT.hpp:9166)
func update_compass_heading(deg: float) -> String:
	var name: String = compass_heading_name(deg)
	if compass_lbl != null:
		compass_lbl.text = name
	return name


## Steam: BPUI_Compass (extracted/json/UI/Compass/BPUI_Compass.json)
func _build_compass_strip(root: Control) -> void:
	var compass_box: Control = Control.new()
	compass_box.name = "CompassStrip"
	compass_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	compass_box.offset_left = -290.0
	compass_box.offset_top = 8.0
	compass_box.offset_right = 290.0
	compass_box.offset_bottom = 40.0
	compass_box.custom_minimum_size = Vector2(580, 32)
	compass_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(compass_box)

	# W5D: subtle centre line. KF02/KF14 measure a single thin rule spanning
	# most of the top of the frame with one centre tick, and the heading letter
	# ABOVE the rule. The authored 100x30 T_compass_lines strip holds only that
	# rule, so it is stretched to the measured width instead of shown as a
	# 100 px solid bar.
	var c_lines: TextureRect = _tex_rect(
		"res://assets/ue/Raw/Art/UI/HUD/T_compass_lines.png",
		Vector2(560, 8),
	)
	if c_lines != null:
		c_lines.name = "CompassCenterLine"
		c_lines.stretch_mode = TextureRect.STRETCH_SCALE
		c_lines.position = Vector2(10, 22)
		c_lines.size = Vector2(560, 8)
		c_lines.modulate = Color(0.55, 0.72, 1.0, 0.30)
		compass_box.add_child(c_lines)

	# Subtle center '+' tick matching UE5 compass strip: it rises from the rule
	# to just under the heading (KF02's measured centre tick).
	var tick_v: ColorRect = ColorRect.new()
	tick_v.name = "CompassCenterTick"
	tick_v.color = Color(0.66, 0.80, 1.0, 0.55)
	tick_v.position = Vector2(289.25, 9.0)
	tick_v.size = Vector2(1.5, 13.0)
	tick_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass_box.add_child(tick_v)

	# W5D: the full scrolling cardinal ribbon is retired. ribbon_clip/ribbon_lbl
	# stay as preserved public properties (callers and E2E read them), but are
	# hidden and empty so only the centre heading is shown.
	ribbon_clip = Control.new()
	ribbon_clip.name = "CompassRibbonRetired"
	ribbon_clip.position = Vector2(40, 2)
	ribbon_clip.custom_minimum_size = Vector2(500, 24)
	ribbon_clip.size = Vector2(500, 24)
	ribbon_clip.clip_contents = true
	ribbon_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon_clip.visible = false
	compass_box.add_child(ribbon_clip)

	ribbon_lbl = Label.new()
	ribbon_lbl.name = "CompassRibbonLabelRetired"
	ribbon_lbl.text = ""
	ribbon_lbl.position = Vector2(0, 0)
	ribbon_lbl.custom_minimum_size = Vector2(1600, 24)
	ribbon_lbl.size = Vector2(1600, 24)
	ribbon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ribbon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ribbon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon_lbl.visible = false
	ribbon_lbl.add_theme_font_size_override("font_size", 13)
	ribbon_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.96, 0.62))
	if _sans != null:
		ribbon_lbl.add_theme_font_override("font", _sans)
	ribbon_clip.add_child(ribbon_lbl)

	# The single heading nearest the centre tick (W5D reference HUD), sitting
	# above the thin rule as in KF02 (NW) and KF14 (SE).
	compass_lbl = Label.new()
	compass_lbl.name = "CompassHeading"
	compass_lbl.position = Vector2.ZERO
	compass_lbl.custom_minimum_size = Vector2(580, 20)
	compass_lbl.size = Vector2(580, 20)
	compass_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compass_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	compass_lbl.add_theme_font_size_override("font_size", 15)
	compass_lbl.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0, 0.92))
	compass_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	compass_lbl.add_theme_constant_override("shadow_offset_x", 1)
	compass_lbl.add_theme_constant_override("shadow_offset_y", 1)
	if _sans != null:
		compass_lbl.add_theme_font_override("font", _sans)
	compass_box.add_child(compass_lbl)

	# Compass PoI markers layer (gold objective + teal ping diamonds).
	_compass_poi_layer = Control.new()
	_compass_poi_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_compass_poi_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass_box.add_child(_compass_poi_layer)
	# Steam knockout loop (SF-01, #333): skull death counter beside the
	# top-center compass (KF056: skull + crossbones left of the compass line,
	# one per KO). Text glyph (no authored icon proven); hidden at zero.
	# H-C05.3: U+2620 is outside the shipping Latin faces (Raleway/Vision), so
	# the label carries an explicit symbol-capable FontVariation. The port ships
	# no U+2620 face; the platform symbol fonts are the documented fallback.
	var skull_font: FontVariation = FontVariation.new()
	skull_font.base_font = _sans if _sans != null else ThemeDB.fallback_font
	var symbol_font: SystemFont = SystemFont.new()
	symbol_font.font_names = PackedStringArray(["Noto Sans Symbols 2", "Symbola", "Noto Sans Symbols", "Segoe UI Symbol", "DejaVu Sans", "FreeSerif"])
	symbol_font.allow_system_fallback = true
	var skull_fallbacks: Array[Font] = [symbol_font]
	skull_font.fallbacks = skull_fallbacks
	skull_lbl = Label.new()
	skull_lbl.name = "KnockoutSkullCounter"
	# 96 px fits the widest expected row (`☠ x12`) at 16 px; the old 52 px box
	# clipped the count.
	skull_lbl.position = Vector2(-96, 0)
	skull_lbl.custom_minimum_size = Vector2(96, 22)
	skull_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skull_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	skull_lbl.add_theme_font_override("font", skull_font)
	skull_lbl.add_theme_font_size_override("font_size", 16)
	skull_lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.95, 0.95))
	skull_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	skull_lbl.add_theme_constant_override("shadow_offset_x", 1)
	skull_lbl.add_theme_constant_override("shadow_offset_y", 1)
	skull_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skull_lbl.visible = false
	compass_box.add_child(skull_lbl)
	var poi_sheet: Texture2D = ResourceLoader.load("res://assets/ue/Raw/Art/UI/HUD/T_Compass_PoI_IconSheet.png") as Texture2D
	if poi_sheet != null:
		_poi_gold_tex = AtlasTexture.new()
		_poi_gold_tex.atlas = poi_sheet
		_poi_gold_tex.region = Rect2(0, 0, 100, 100)
		_poi_teal_tex = AtlasTexture.new()
		_poi_teal_tex.atlas = poi_sheet
		_poi_teal_tex.region = Rect2(100, 0, 100, 100)
	# Authored above/below chevron for compass PoIs (UE WBP_Compass verticality
	# arrow). No invented art: a missing texture leaves the pool empty.
	_compass_verticality_tex = ResourceLoader.load("res://assets/ue/Raw/Art/UI/HUD/T_compass_verticality_arrow.png") as Texture2D


## Steam: BPUI_PortraitFrame (extracted/json/UI/HUD/BPUI_PortraitFrame.json)
func _build_thief_plate(root: Control) -> void:
	var port_anchor: Control = Control.new()
	port_anchor.name = "PortraitBadge"
	port_anchor.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	port_anchor.offset_left = -98.0
	port_anchor.offset_top = 14.0
	port_anchor.offset_right = -16.0
	port_anchor.offset_bottom = 104.0
	port_anchor.custom_minimum_size = Vector2(82, 90)
	port_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(port_anchor)

	var p_bg: TextureRect = _tex_rect(
		"res://assets/ue/Raw/Art/UI/HUD/portrait/T_portrait_frameBg.png",
		Vector2(76, 76),
	)
	if p_bg != null:
		p_bg.modulate = Color(0.14, 0.18, 0.34, 0.92)
		port_anchor.add_child(p_bg)

	var port_path: String = "res://assets/ue/Raw/Art/UI/Shell/CharacterSelect/T_portrait_spider.png"
	if GameState.thief_id == "chameleon" or GameState.thief_id == "moth":
		port_path = "res://assets/ue/Raw/Art/UI/Shell/CharacterSelect/T_portrait_chameleon.png"
	var p_img: TextureRect = _tex_rect(port_path, Vector2(68, 68))
	if p_img != null:
		p_img.position = Vector2(4, 4)
		if GameState.thief_id == "moth":
			p_img.modulate = Color(0.75, 0.65, 1.0)
		port_anchor.add_child(p_img)

	var p_frame: TextureRect = _tex_rect(
		"res://assets/ue/Raw/Art/UI/Components/T_PortraitFrame_noPlayerColor.png",
		Vector2(76, 76),
	)
	if p_frame != null:
		p_frame.modulate = Color(0.46, 0.56, 0.96, 0.98)
		port_anchor.add_child(p_frame)

	# Centered bottom-edge level badge (T_portrait_levelBg + T_portrait_levelFrame).
	var lvl_box: Control = Control.new()
	lvl_box.name = "PortraitLevelBadge"
	lvl_box.position = Vector2(25, 62)
	lvl_box.custom_minimum_size = Vector2(26, 26)
	lvl_box.size = Vector2(26, 26)
	lvl_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_anchor.add_child(lvl_box)

	var lvl_bg: TextureRect = _tex_rect(
		"res://assets/ue/Raw/Art/UI/HUD/portrait/T_portrait_levelBg.png",
		Vector2(26, 26),
	)
	if lvl_bg != null:
		lvl_bg.modulate = Color(0.06, 0.09, 0.18, 0.96)
		lvl_box.add_child(lvl_bg)
	var lvl_frame: TextureRect = _tex_rect(
		"res://assets/ue/Raw/Art/UI/HUD/portrait/T_portrait_levelFrame.png",
		Vector2(26, 26),
	)
	if lvl_frame != null:
		lvl_frame.modulate = Color(0.50, 0.60, 0.98, 0.98)
		lvl_box.add_child(lvl_frame)

	var lvl: int = 1
	var saved_lvl: Variant = SaveSystem.data.get("level", 1)
	if saved_lvl is float or saved_lvl is int:
		lvl = int(saved_lvl)
	_level_badge_lbl = Label.new()
	_level_badge_lbl.text = "%d" % lvl
	_level_badge_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_level_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Authored numbers role (CF_FacultyGlyphic 32 -> 21 on the 720p canvas).
	_level_badge_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_NUMBERS)
	_level_badge_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	var num_font: Font = ThemeScript.font_numbers()
	if num_font != null:
		_level_badge_lbl.add_theme_font_override("font", num_font)
	elif _sans != null:
		_level_badge_lbl.add_theme_font_override("font", _sans)
	_level_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lvl_box.add_child(_level_badge_lbl)

	_thief_name_lbl = Label.new()
	_thief_name_lbl.text = _player_display_name()
	_thief_name_lbl.position = Vector2(-180, 4)
	_thief_name_lbl.custom_minimum_size = Vector2(170, 24)
	_thief_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_thief_name_lbl.add_theme_font_size_override("font_size", 15)
	_thief_name_lbl.add_theme_color_override("font_color", Color(0.86, 0.91, 0.98, 0.95))
	_thief_name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_thief_name_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_thief_name_lbl.add_theme_constant_override("shadow_offset_y", 1)
	if _sans != null:
		_thief_name_lbl.add_theme_font_override("font", _sans)
	_thief_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_anchor.add_child(_thief_name_lbl)


## Steam: BPUI_AttributeBarPanel (extracted/json/UI/HUD/BPUI_AttributeBarPanel.json);
## BPUI_ObjectiveHUD_Root (extracted/json/UI/HUD/BPUI_ObjectiveHUD_Root.json)
func _build_top_left_health_and_objectives(root: Control) -> void:
	var is_hub: bool = _is_den_hub()
	var tl_stack: VBoxContainer = VBoxContainer.new()
	tl_stack.name = "TopLeftStack"
	tl_stack.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tl_stack.position = Vector2(18, 12)
	tl_stack.custom_minimum_size = Vector2(480, 0)
	tl_stack.add_theme_constant_override("separation", 4)
	tl_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tl_stack)

	# Top-left ornate Health Bar using T_healthBar_straight_* + health_block_percentages().
	# Authored composition (C3-08 / ADJUDICATIONS C-4): frame + authored SHAPED
	# fill share one 4:1 rect; the splatter is a damage overlay gated on health.
	_hp_container = Control.new()
	_hp_container.name = "HealthBarContainer"
	_hp_container.custom_minimum_size = Vector2(HP_BAR_MAX_W, HP_BAR_H + 8.0)
	_hp_container.size = Vector2(HP_BAR_MAX_W, HP_BAR_H + 8.0)
	_hp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_container.visible = not is_hub
	tl_stack.add_child(_hp_container)

	var hp_back: ColorRect = ColorRect.new()
	hp_back.name = "HpBack"
	hp_back.position = Vector2.ZERO
	hp_back.size = Vector2(HP_BAR_MAX_W, HP_BAR_H)
	hp_back.color = Color(0.06, 0.04, 0.08, 0.78)
	hp_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_container.add_child(hp_back)

	_hp_clip = Control.new()
	_hp_clip.name = "HpClip"
	_hp_clip.position = Vector2.ZERO
	_hp_clip.size = Vector2(HP_BAR_MAX_W, HP_BAR_H)
	_hp_clip.clip_contents = true
	_hp_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_container.add_child(_hp_clip)

	# The authored shaped red fill (never loaded before T05). Sized to the frame
	# rect; size.x shrinks with health (the shaped left end stays put, the right
	# end retracts instead of a rectangle cutting the frame).
	# M3 #51: the RGB sheet is fully opaque with the fill in the red channel;
	# HEALTH_FILL_SHADER turns red into alpha over the authored FillColor so
	# the ornament wireframe shows through instead of a solid box.
	hp_fill = TextureRect.new()
	hp_fill.name = "HpFill"
	hp_fill.position = Vector2.ZERO
	hp_fill.size = Vector2(HP_BAR_MAX_W, HP_BAR_H)
	hp_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hp_fill.stretch_mode = TextureRect.STRETCH_SCALE
	var hp_fill_tex: Texture2D = ResourceLoader.load("res://assets/ue/Raw/Art/UI/HUD/HealthBar/hpBar_straight/T_healthBar_straight_RGB.png") as Texture2D
	if hp_fill_tex != null:
		hp_fill.texture = hp_fill_tex
		var fill_mat := ShaderMaterial.new()
		var fill_shader := Shader.new()
		fill_shader.code = HEALTH_FILL_SHADER
		fill_mat.shader = fill_shader
		hp_fill.material = fill_mat
	hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_clip.add_child(hp_fill)

	_hp_splatter = _tex_rect(
		"res://assets/ue/Raw/Art/UI/HUD/HealthBar/hpBar_straight/T_healthBar_splatter_red.png",
		Vector2(HP_BAR_MAX_W, HP_BAR_H),
	)
	if _hp_splatter != null:
		_hp_splatter.name = "HpSplatter"
		_hp_splatter.stretch_mode = TextureRect.STRETCH_SCALE
		_hp_splatter.position = Vector2.ZERO
		# M3 #51: splatter sheet is white-bg/red-ink; compose as a DamageColor
		# overlay (ink = darkness) instead of an opaque white rectangle.
		var spl_mat := ShaderMaterial.new()
		var spl_shader := Shader.new()
		spl_shader.code = HEALTH_SPLATTER_SHADER
		spl_mat.shader = spl_shader
		_hp_splatter.material = spl_mat
		_hp_splatter.visible = false
		_hp_clip.add_child(_hp_splatter)

	_hp_ticks_box = Control.new()
	_hp_ticks_box.position = Vector2.ZERO
	_hp_ticks_box.size = Vector2(HP_BAR_MAX_W, HP_BAR_H)
	_hp_ticks_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_container.add_child(_hp_ticks_box)
	_rebuild_hp_block_ticks([25, 25, 25, 25])

	var hp_frame: TextureRect = _tex_rect(
		"res://assets/ue/Raw/Art/UI/HUD/HealthBar/hpBar_straight/T_healthBar_straight_frame.png",
		Vector2(HP_BAR_MAX_W, HP_BAR_H),
	)
	if hp_frame != null:
		hp_frame.name = "HpFrame"
		# The frame is authored 1024x256 and drawn at the same 4:1 aspect, so
		# STRETCH_SCALE is aspect-exact (no ornament distortion).
		# M3 #51: `_tex_rect` uses EXPAND_KEEP_SIZE, under which the rect stays
		# at the texture's minimum size — the playthrough framed the fill in a
		# ~372px box at 1920. EXPAND_IGNORE_SIZE pins it to the 256x64 rect.
		hp_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hp_frame.stretch_mode = TextureRect.STRETCH_SCALE
		hp_frame.size = Vector2(HP_BAR_MAX_W, HP_BAR_H)
		hp_frame.position = Vector2.ZERO
		_hp_container.add_child(hp_frame)
		_hp_frame_builds += 1

	# Subtle Stamina bar right below the HP frame (preserved stam_fill property).
	_stam_bg = ColorRect.new()
	_stam_bg.position = Vector2(6, HP_BAR_H + 2.0)
	_stam_bg.size = Vector2(STAM_BAR_MAX_W, 4)
	_stam_bg.color = Color(0.06, 0.10, 0.16, 0.55)
	_stam_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_container.add_child(_stam_bg)

	stam_fill = ColorRect.new()
	stam_fill.name = "StamFill"
	stam_fill.position = Vector2(6, HP_BAR_H + 2.0)
	stam_fill.size = Vector2(STAM_BAR_MAX_W, 4)
	stam_fill.color = Color(0.42, 0.82, 0.94, 0.82)
	stam_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_container.add_child(stam_fill)

	# Loot counter ((£) 0) directly below Health Bar.
	_loot_lbl = Label.new()
	_loot_lbl.name = "LootCounterLabel"
	_loot_lbl.text = "(£) 0"
	_loot_lbl.add_theme_font_size_override("font_size", 16)
	_loot_lbl.add_theme_color_override("font_color", Color(0.78, 0.86, 0.98, 0.96))
	_loot_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_loot_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_loot_lbl.add_theme_constant_override("shadow_offset_y", 1)
	if _sans != null:
		_loot_lbl.add_theme_font_override("font", _sans)
	_loot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loot_lbl.visible = not is_hub
	tl_stack.add_child(_loot_lbl)

	# Preserved obj_lbl (Mission + multi-part sub-objectives). Word-wrap is on
	# so a long "Mission: <title>[d/t]  (MM:SS)" header wraps instead of
	# clipping against the stack edge (PCKF15 `(0/1)` artifact class).
	obj_lbl = Label.new()
	obj_lbl.name = "ObjectivesLabel"
	obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obj_lbl.custom_minimum_size = Vector2(480, 0)
	obj_lbl.add_theme_font_size_override("font_size", 14)
	obj_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96, 0.94))
	obj_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.88))
	obj_lbl.add_theme_constant_override("shadow_offset_x", 1)
	obj_lbl.add_theme_constant_override("shadow_offset_y", 1)
	obj_lbl.add_theme_font_override("font", _live_font(_italic, _sans))
	obj_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_stack.add_child(obj_lbl)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _rebuild_hp_block_ticks(blocks: Array) -> void:
	if _hp_ticks_box == null:
		return
	_hp_block_cache = blocks.duplicate()
	for c: Node in _hp_ticks_box.get_children():
		c.queue_free()
	var total: float = 0.0
	for b: Variant in blocks:
		total += maxf(0.0, float(b))
	if total <= 0.0:
		return
	var accum: float = 0.0
	for i: int in range(blocks.size() - 1):
		accum += maxf(0.0, float(blocks[i]))
		var frac: float = clampf(accum / total, 0.0, 1.0)
		var tick: ColorRect = ColorRect.new()
		tick.color = Color(0.10, 0.14, 0.28, 0.82)
		tick.position = Vector2(HP_BAR_MAX_W * frac - 1.0, 2.0)
		tick.size = Vector2(2.0, HP_BAR_H - 4.0)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hp_ticks_box.add_child(tick)


## Steam: BPUI_UniversalStealthBall (extracted/json/UI/HUD/BPUI_UniversalStealthBall.json);
## BPUI_SoundWave (extracted/json/UI/HUD/BPUI_SoundWave.json)
func _build_stealth_ball_and_soundwaves(root: Control) -> void:
	var is_hub: bool = _is_den_hub()
	_stealth_holder = Control.new()
	_stealth_holder.name = "StealthBallContainer"
	_stealth_holder.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_stealth_holder.offset_left = -110.0
	_stealth_holder.offset_top = -102.0
	_stealth_holder.offset_right = 110.0
	_stealth_holder.offset_bottom = -6.0
	_stealth_holder.custom_minimum_size = Vector2(220, 96)
	_stealth_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stealth_holder.visible = not is_hub
	root.add_child(_stealth_holder)

	# Bilateral red SoundWaves flanking the Stealth Ball.
	_soundwaves_draw = SoundWavesDraw.new()
	_soundwaves_draw.name = "SoundWaves"
	_soundwaves_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_soundwaves_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stealth_holder.add_child(_soundwaves_draw)

	# Shaded light-reactive inner orb (procedural fallback; swapped for the
	# authored 21-slice array at the first state apply when the payload exists).
	var orb: ColorRect = ColorRect.new()
	orb.name = "StealthOrbInner"
	orb.position = Vector2(
		110.0 - GEM_ORB_PROCEDURAL_SIZE * 0.5,
		48.0 - GEM_ORB_PROCEDURAL_SIZE * 0.5,
	)
	orb.size = Vector2(GEM_ORB_PROCEDURAL_SIZE, GEM_ORB_PROCEDURAL_SIZE)
	orb.color = Color(1.0, 1.0, 1.0, 1.0)
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var orb_sh: Shader = Shader.new()
	orb_sh.code = STEALTH_ORB_SHADER
	_stealth_orb_mat = ShaderMaterial.new()
	_stealth_orb_mat.shader = orb_sh
	_stealth_orb_mat.set_shader_parameter("lit_amount", 0.2)
	_stealth_orb_mat.set_shader_parameter("sector_angle", _gem_sector_angle)
	_stealth_orb_mat.set_shader_parameter("sector_dir", _gem_sector_dir)
	_stealth_orb_mat.set_shader_parameter("sector_z", _gem_sector_z)
	_stealth_orb_mat.set_shader_parameter("sector_strength", 0.0)
	orb.material = _stealth_orb_mat
	_stealth_holder.add_child(orb)
	_gem_orb = orb

	# Ornate Art Nouveau Stealth Ball frame (preserved stealth_gem property).
	stealth_gem = _tex_rect(
		"res://assets/ue/Raw/Art/UI/HUD/Stealth_Ball/T_stealthball_frame.png",
		Vector2(84, 84),
	)
	if stealth_gem != null:
		stealth_gem.name = "StealthGemFrame"
		stealth_gem.position = Vector2(110.0 - 42.0, 48.0 - 42.0)
		# UI3: the authored frame tint, constant in every exposure state.
		stealth_gem.modulate = GEM_FRAME_TINT
		_stealth_holder.add_child(stealth_gem)

	# UI5-06 / KF28 #6: status icon column directly above the Light Gem. KF28
	# shows two icons at once (jaw-trap + unconscious-head), so both kinds are
	# registered; each raises through set_status_icon(kind, seconds).
	var status_icon: Control = StatusIconScript.new() as Control
	if status_icon != null:
		status_icon.name = "StatusIcon_jaw_trap"
		status_icon.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		status_icon.offset_left = -80.0
		status_icon.offset_top = -204.0
		status_icon.offset_right = -4.0
		status_icon.offset_bottom = -128.0
		status_icon.visible = false
		root.add_child(status_icon)
		_status_icons["jaw_trap"] = status_icon
	var unconscious_icon: Control = StatusIconScript.new() as Control
	if unconscious_icon != null:
		unconscious_icon.name = "StatusIcon_unconscious"
		unconscious_icon.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		unconscious_icon.offset_left = 4.0
		unconscious_icon.offset_top = -204.0
		unconscious_icon.offset_right = 80.0
		unconscious_icon.offset_bottom = -128.0
		unconscious_icon.visible = false
		root.add_child(unconscious_icon)
		_status_icons["unconscious"] = unconscious_icon


## UI5-06: raise/refresh a status icon above the Light Gem. `seconds` drives the
## procedural countdown ring (0 keeps a solid ring). Both KF28 kinds are
## registered (`jaw_trap` with its authored meshes, `unconscious` as ring +
## glyph); anything else returns false. Triggers live in the mission layer
## (the foyer beam/shatter raise `jaw_trap`); the HUD only renders.
## Steam: BPUI_HUDIndicator (extracted/json/UI/HUDIndicators/BPUI_HUDIndicator.json);
## UTATHUDIndicatorSubsystem (TAT.hpp:10164)
func set_status_icon(kind: String, seconds: float) -> bool:
	var icon: Control = _status_icons.get(kind, null) as Control
	if icon == null:
		return false
	icon.call("show_icon", kind, seconds)
	return true


## Steam: BPUI_HUDIndicator (extracted/json/UI/HUDIndicators/BPUI_HUDIndicator.json)
func clear_status_icon(kind: String) -> void:
	var icon: Control = _status_icons.get(kind, null) as Control
	if icon != null:
		icon.call("clear_icon")


## Steam: BPUI_HUDIndicator (extracted/json/UI/HUDIndicators/BPUI_HUDIndicator.json);
## GetHUDIndicatorTimer (TAT.hpp:10170)
func status_icon_state(kind: String) -> Dictionary:
	var icon: Control = _status_icons.get(kind, null) as Control
	if icon == null:
		return {}
	return icon.call("state") as Dictionary


## Steam: BPUI_ReticleContainer (extracted/json/UI/HUD/Reticles/BPUI_ReticleContainer.json);
## BPUI_Hud_InteractPrompt (extracted/json/UI/HUD/BPUI_Hud_InteractPrompt.json)
func _build_reticle_and_prompt(root: Control) -> void:
	_reticle_draw = ReticleDraw.new()
	_reticle_draw.name = "DynamicReticle"
	_reticle_draw.set_anchors_preset(Control.PRESET_CENTER)
	_reticle_draw.offset_left = -64.0
	_reticle_draw.offset_top = -64.0
	_reticle_draw.offset_right = 64.0
	_reticle_draw.offset_bottom = 64.0
	_reticle_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_reticle_draw)

	_crank_prompt_lbl = Label.new()
	_crank_prompt_lbl.set_anchors_preset(Control.PRESET_CENTER)
	_crank_prompt_lbl.offset_left = -90.0
	_crank_prompt_lbl.offset_top = 34.0
	_crank_prompt_lbl.offset_right = 90.0
	_crank_prompt_lbl.offset_bottom = 56.0
	_crank_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# KF17/KF29 centre prompt: the label first, then the keycap (`CRANK [LMB]`).
	# The bottom-right `[HOLD] CRANK [RMB]` hint comes from the reticle state and
	# is unchanged; this centre string is the authored ring prompt.
	_crank_prompt_lbl.text = _crank_prompt_text()
	_crank_prompt_lbl.add_theme_font_size_override("font_size", 12)
	_crank_prompt_lbl.add_theme_color_override("font_color", Color(0.58, 0.92, 1.0, 0.96))
	_crank_prompt_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_crank_prompt_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_crank_prompt_lbl.add_theme_constant_override("shadow_offset_y", 1)
	if _sans != null:
		_crank_prompt_lbl.add_theme_font_override("font", _sans)
	_crank_prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crank_prompt_lbl.visible = false
	_crank_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_crank_prompt_lbl.clip_text = false
	root.add_child(_crank_prompt_lbl)

	# Diegetic center prompt: white keycap badge + crisp periwinkle-teal label.
	var prompt_row: HBoxContainer = HBoxContainer.new()
	prompt_row.set_anchors_preset(Control.PRESET_CENTER)
	prompt_row.offset_left = -190.0
	prompt_row.offset_top = 28.0
	prompt_row.offset_right = 190.0
	prompt_row.offset_bottom = 58.0
	prompt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_row.add_theme_constant_override("separation", 8)
	prompt_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt_row)
	_prompt_keycap = ThemeScript.white_keycap("F", 13)
	_prompt_keycap.visible = false
	prompt_row.add_child(_prompt_keycap)
	_prompt_keycap_lbl = _prompt_keycap.get_child(0) as Label
	interact_lbl = Label.new()
	# M4 #7: UE PromptHorzBox is shrink-wrapped (keycap slots padding 5px,
	# text slot Fill); centered text inside a 380px EXPAND_FILL allocation
	# put the label ~160-230px (1920-space) from the keycap (A1
	# 00:47/00:52/00:55/02:05). Left-align in a shrink-wrapped label so the
	# group measures compact and ALIGNMENT_CENTER centers the block.
	interact_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	interact_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	interact_lbl.add_theme_font_size_override("font_size", 15)
	# Authored BPUI_Hud_InteractPromptLine `txt_actiondescription`: #636EEC
	# alpha 1.0, ShadowOffset (1,3), shadow black alpha 0.75.
	# IMPORTANT (round 3): the UE payload stores a *linear* triple
	# (0.124772, 0.155927, 0.838799). Godot 4 canvas colours are sRGB when
	# rendering/rendering_device/hdr_2d=false (the default), so writing that
	# linear triple as a Color renders #2028D6 (Rec.709 luma ~51), not the
	# authored #636EEC (luma ~117). Use the sRGB parse instead:
	#   Color.html("#636EEC") == (0.388235, 0.431373, 0.925490).
	# The authored offsets are used unchanged (authored row 40 px; this port
	# label 15 px) rather than scaled, so no PORT_DECISION is introduced. This
	# is fidelity, not a contrast fix: the authored colour is lighter than the
	# mistaken linear literal, so the prompt is no longer artificially dark; the
	# 4.5 floor is unchanged and never tuned to pass.
	interact_lbl.add_theme_color_override("font_color", Color.html("#636EEC"))
	interact_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	interact_lbl.add_theme_constant_override("shadow_offset_x", 1)
	interact_lbl.add_theme_constant_override("shadow_offset_y", 3)
	if _sans != null:
		interact_lbl.add_theme_font_override("font", _sans)
	interact_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# PR #350: row-derived width bound. In an HBoxContainer a wrapping label
	# with no size flags keeps only its minimum width, so a short prompt can
	# wrap mid-word and grow the 30 px row. EXPAND_FILL hands the label the
	# row's leftover width (380 px row minus keycap + separation): authored
	# prompts hold one line, long prompts wrap inside the row. Re-review
	# round: an expanded label consumes the row's free space, so the row's
	# ALIGNMENT_CENTER can no longer center a short prompt — CENTER text
	# alignment keeps compact prompts centered inside the allocated width.
	# M4 #7 supersedes the EXPAND_FILL pin: UE PromptHorzBox shrink-wraps
	# (NOTES M4). SHRINK_CENTER keeps the label at its minimum/not-expanded
	# content size so keycap+text measure as one compact centered group;
	# the wrap bound is the row width (max width via the row's own extent).
	interact_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# M4 #7: give the shrink-wrapped label the row's wrap bound explicitly
	# (380 px row minus keycap + separation). Without a minimum width the
	# wrapping label collapses to its longest-word minimum and multi-word
	# prompts wrap into a tall column; with it, authored prompts hold one
	# line and long strings wrap inside the row.
	interact_lbl.custom_minimum_size.x = 340.0
	# H-M24: the row is a fixed 380 px; long invented strings must wrap
	# instead of overflowing the row. Authored prompts stay single-line.
	interact_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	interact_lbl.clip_text = false
	prompt_row.add_child(interact_lbl)

	# KF24/KF25 stacked secondary prompt: [F] [HOLD] LOCK on blue doors and
	# [F] [HOLD] TAKEDOWN over a guard, directly beneath the primary prompt.
	# KF24 shows the row's own white F badge under the primary badge, so the
	# row is an HBox (badge + text) and `_set_secondary_prompt` parses the
	# leading `[KEY]` token out of the copy.
	_prompt_secondary_row = HBoxContainer.new()
	_prompt_secondary_row.set_anchors_preset(Control.PRESET_CENTER)
	_prompt_secondary_row.offset_left = -190.0
	_prompt_secondary_row.offset_top = 58.0
	_prompt_secondary_row.offset_right = 190.0
	_prompt_secondary_row.offset_bottom = 82.0
	_prompt_secondary_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_secondary_row.add_theme_constant_override("separation", 8)
	_prompt_secondary_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_prompt_secondary_row)
	_prompt_secondary_keycap = ThemeScript.white_keycap("F", 13)
	_prompt_secondary_keycap.visible = false
	_prompt_secondary_row.add_child(_prompt_secondary_keycap)
	_prompt_secondary_keycap_lbl = _prompt_secondary_keycap.get_child(0) as Label
	_prompt_secondary_lbl = Label.new()
	# M4 #7: same UE shrink-wrap as the primary row (see interact_lbl above).
	_prompt_secondary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_prompt_secondary_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_secondary_lbl.add_theme_font_size_override("font_size", 14)
	# Authored BPUI_Hud_InteractPromptLine `txt_fallback_key`: #636EEC alpha
	# 1.0, ShadowOffset (4,2), shadow black alpha 0.75. Same sRGB rule as the
	# primary row: Color.html("#636EEC"), never the UE-linear triple. The only
	# authored "3" is OutlineSize 3 with OutlineColor alpha 0.0 — an invisible
	# outline with no visual effect (HARD_LIMIT: no authored visible outline to
	# port), applied at its authored zero alpha so it changes no pixel. The
	# authored offsets are used unchanged (authored 30 px vs this 14 px row).
	# Both prompt rows are UI2-03 reference DELTAs; the 4.5 floor is unchanged.
	_prompt_secondary_lbl.add_theme_color_override("font_color", Color.html("#636EEC"))
	_prompt_secondary_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	_prompt_secondary_lbl.add_theme_constant_override("shadow_offset_x", 4)
	_prompt_secondary_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_prompt_secondary_lbl.add_theme_constant_override("outline_size", 3)
	_prompt_secondary_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.0))
	if _sans != null:
		_prompt_secondary_lbl.add_theme_font_override("font", _sans)
	_prompt_secondary_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_secondary_lbl.visible = false
	# PR #350: same row-derived bound as the primary prompt (EXPAND_FILL takes
	# the 380 px row's leftover width so the 24 px secondary row never grows).
	# M4 #7 supersedes the EXPAND_FILL pin for the same UE reason as above.
	_prompt_secondary_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_prompt_secondary_lbl.custom_minimum_size.x = 340.0
	# H-M24: same fixed-row wrap insurance as the primary prompt row.
	_prompt_secondary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_secondary_lbl.clip_text = false
	_prompt_secondary_row.add_child(_prompt_secondary_lbl)


## H-M24: the crank ring prompt is built once at HUD construction, so a device
## swap must re-render it (KBM [LMB] <-> pad trigger, same class as the
## lockpick INF-H09 fix). Single source of truth for the label text.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _crank_prompt_text() -> String:
	var crank_key: String = InputGlyphs.bracket("primary_action")
	return UIStringsScript.loc("Crank").to_upper() + ((" " + crank_key) if crank_key != "" else "")


## Steam: BPUI_GearHotbar (extracted/json/UI/HUD/BPUI_GearHotbar.json); UTATHUDToolWidget
## (TAT.hpp:10173)
func _build_tool_hotbar(root: Control) -> void:
	slot_count_lbls.clear()
	_slot_icons.clear()
	_slot_borders.clear()
	_slot_bgs.clear()
	_slot_key_lbls.clear()
	_slot_containers.clear()

	_hotbar_anchor = Control.new()
	_hotbar_anchor.name = "BottomLeftToolHotbar"
	_hotbar_anchor.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hotbar_anchor.offset_left = 20.0
	_hotbar_anchor.offset_top = -104.0
	_hotbar_anchor.offset_right = 380.0
	_hotbar_anchor.offset_bottom = -12.0
	_hotbar_anchor.custom_minimum_size = Vector2(360, 92)
	_hotbar_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hotbar_anchor)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.position = Vector2(0, 0)
	hb.custom_minimum_size = Vector2(284, 62)
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hotbar_anchor.add_child(hb)

	var bg_tex: Texture2D = ResourceLoader.load("res://assets/ue/Raw/Art/UI/HUD/T_Ability_Background.png") as Texture2D
	var border_tex: Texture2D = ResourceLoader.load("res://assets/ue/Raw/Art/UI/HUD/T_Ability_Border.png") as Texture2D
	var bg_shader: Shader = Shader.new()
	bg_shader.code = ABILITY_BG_MASK_SHADER

	# KF14/KF19: the reference hotbar renders the authored slot indices that
	# carry a tool (1, 2, 4 in a default loadout) and no ammo counts. Slot 3 is
	# the swappable slot and stays empty until the save actually equips one.
	var default_keys: Array[String] = ["1", "2", "3", "4"]
	var loadout: Array[String] = _loadout_tool_ids()
	_slot_owned.clear()
	for i: int in range(4):
		var owned: bool = i < loadout.size() and loadout[i] != ""
		_slot_owned.append(owned)

	for i: int in range(4):
		var slot: Control = Control.new()
		slot.name = "ToolSlot_%d" % (i + 1)
		slot.custom_minimum_size = Vector2(62, 62)
		slot.size = Vector2(62, 62)
		slot.visible = _slot_owned[i]
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(slot)
		_slot_containers.append(slot)

		# Masked octagonal background (T_Ability_Background luminance mask).
		var bg_tr: TextureRect = TextureRect.new()
		bg_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tr.stretch_mode = TextureRect.STRETCH_SCALE
		bg_tr.texture = bg_tex
		bg_tr.size = Vector2(62, 62)
		bg_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = bg_shader
		sm.set_shader_parameter("tint_color", Color(0.05, 0.08, 0.16, 0.72))
		bg_tr.material = sm
		slot.add_child(bg_tr)
		_slot_bgs.append(bg_tr)

		# Real tool icon texture.
		var icon: TextureRect = TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(10, 9)
		icon.size = Vector2(42, 42)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _slot_owned[i]:
			var init_tex: Texture2D = _tool_icon_for(loadout[i])
			if init_tex != null:
				icon.texture = init_tex
		slot.add_child(icon)
		_slot_icons.append(icon)

		# Octagonal Art Nouveau border (T_Ability_Border transparent RGBA).
		var border_tr: TextureRect = TextureRect.new()
		border_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		border_tr.stretch_mode = TextureRect.STRETCH_SCALE
		border_tr.texture = border_tex
		border_tr.size = Vector2(62, 62)
		border_tr.modulate = Color(1.0, 1.0, 1.0, 0.96) if i == 0 else Color(0.46, 0.58, 0.92, 0.65)
		border_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(border_tr)
		_slot_borders.append(border_tr)

		# Crisp white square keycap badge at bottom-left of slot. The glyph is the
		# BOUND tool_N action (authored BPUI_HotbarItemInput renders an
		# InputActionIcon per slot; IA_Ability03..06 -> tool_1..4), never a
		# hardcoded digit — a rebind repaints it via _refresh_hotbar_keycap_text.
		# Empty glyph (touch/unbound) falls back to the authored slot index so an
		# empty slot 3 never renumbers slot 4.
		var key_badge: PanelContainer = ThemeScript.white_keycap(
			_hotbar_slot_glyph(i, default_keys[i]),
			11,
		)
		key_badge.position = Vector2(-2, 44)
		key_badge.custom_minimum_size = Vector2(18, 18)
		key_badge.visible = _slot_owned[i]
		slot.add_child(key_badge)
		_slot_key_lbls.append(key_badge.get_child(0) as Label)

		# Count / ∞ glyph at bottom-right (preserved slot_count_lbls). The
		# reference HUD has no ammo counts; the label is kept for the existing
		# ∞ contract but is not drawn. Slot 4 keeps the "∞" text (signature tool).
		var count_lbl: Label = Label.new()
		count_lbl.text = "∞" if i == 3 else ""
		count_lbl.position = Vector2(30, 42)
		count_lbl.custom_minimum_size = Vector2(28, 18)
		count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_lbl.add_theme_font_size_override("font_size", 13)
		count_lbl.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
		count_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		count_lbl.add_theme_constant_override("shadow_offset_x", 1)
		count_lbl.add_theme_constant_override("shadow_offset_y", 1)
		if _sans != null:
			count_lbl.add_theme_font_override("font", _sans)
		count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count_lbl.visible = false
		slot.add_child(count_lbl)
		slot_count_lbls.append(count_lbl)

	# [TAB] MAP   [MMB] [HOLD] PING MENU hint bar directly below hotbar.
	var hint_row: HBoxContainer = HBoxContainer.new()
	hint_row.name = "MapPingHintBar"
	hint_row.position = Vector2(0, 68)
	hint_row.add_theme_constant_override("separation", 6)
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hotbar_anchor.add_child(hint_row)

	# W9-P3-C3: the keycap follows the active device/rebind (map_toggle).
	var map_key: PanelContainer = ThemeScript.white_keycap(
		InputGlyphs.text("map_toggle").to_upper(),
		10,
	)
	_hint_map_key_lbl = map_key.get_child(0) as Label
	_hint_map_badge = map_key
	hint_row.add_child(map_key)
	var map_lbl: Label = Label.new()
	# T05 l10n: authored ST_HUD rows (source -> Loc translation), literal fallback.
	map_lbl.text = UIStringsScript.st_upper("ST_HUD", "MapButtonLabel", "MAP")
	map_lbl.add_theme_font_size_override("font_size", 12)
	map_lbl.add_theme_color_override("font_color", Color(0.82, 0.88, 0.98, 0.88))
	if _sans != null:
		map_lbl.add_theme_font_override("font", _sans)
	hint_row.add_child(map_lbl)

	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(8, 1)
	hint_row.add_child(gap)

	var ping_key: PanelContainer = ThemeScript.white_keycap(
		InputGlyphs.text("ping_menu").to_upper(),
		10,
	)
	_hint_ping_key_lbl = ping_key.get_child(0) as Label
	_hint_ping_badge = ping_key
	hint_row.add_child(ping_key)
	var ping_lbl: Label = Label.new()
	# M3 #80: the authored ST_HUD row already carries the press verb
	# ("[HOLD] PING MENU"); the port prepended a second "[HOLD] " literal, and
	# with the keycap badge drawn in the same row the MMB pill printed over
	# the label text in the playthrough. Use the authored row verbatim.
	ping_lbl.text = UIStringsScript.st_upper("ST_HUD", "PingButtonLabel", "[HOLD] PING MENU")
	ping_lbl.add_theme_font_size_override("font_size", 12)
	ping_lbl.add_theme_color_override("font_color", Color(0.62, 0.72, 0.94, 0.84))
	if _sans != null:
		ping_lbl.add_theme_font_override("font", _sans)
	hint_row.add_child(ping_lbl)
	# M3 #80: ping label must never sit under the next slot's pixel; give the
	# row explicit right padding so the legend clears the hotbar tiles.
	var hint_pad := Control.new()
	hint_pad.custom_minimum_size = Vector2(24, 1)
	hint_row.add_child(hint_pad)
	# P5-4 / B2-12g: paint the hint badges through the same hide-on-empty
	# path as a device swap, so a fresh HUD never draws an empty box.
	_refresh_hint_keycap_text()


## Bottom-left stolen-key row, sitting just above the tool hotbar. Hidden when
## no keys are carried; names come from the shipped key-cabinet ids.
## Steam: BPUI_KeysIndicator (extracted/json/UI/HUD/BPUI_KeysIndicator.json)
func _build_key_row(root: Control) -> void:
	_keys_anchor = Control.new()
	_keys_anchor.name = "BottomLeftKeyRow"
	_keys_anchor.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_keys_anchor.offset_left = 20.0
	_keys_anchor.offset_top = -136.0
	_keys_anchor.offset_right = 330.0
	_keys_anchor.offset_bottom = -110.0
	_keys_anchor.custom_minimum_size = Vector2(310, 26)
	_keys_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_keys_anchor)

	_keys_lbl = Label.new()
	_keys_lbl.name = "StolenKeysLabel"
	_keys_lbl.custom_minimum_size = Vector2(310, 26)
	_keys_lbl.add_theme_font_size_override("font_size", 13)
	_keys_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.55, 0.96))
	_keys_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.88))
	_keys_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_keys_lbl.add_theme_constant_override("shadow_offset_y", 1)
	if _sans != null:
		_keys_lbl.add_theme_font_override("font", _sans)
	_keys_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys_lbl.visible = false
	_keys_anchor.add_child(_keys_lbl)


## Port-only: per-frame HUD update glue (widget anchors cited at public seams/builders)
func _update_key_row(is_hub: bool) -> void:
	if _keys_lbl == null:
		return
	var names: Array[String] = GameState.stolen_key_display_names()
	var show: bool = (not is_hub) and not names.is_empty()
	var sig: String = "|".join(names)
	if sig == _keys_sig and show == _keys_shown:
		return
	_keys_sig = sig
	_keys_shown = show
	_keys_lbl.text = "  ·  ".join(names)
	_keys_lbl.visible = show


## Steam: BPUI_HUD (extracted/json/UI/HUD/BPUI_HUD.json); ATATHUD (TAT.hpp:5134) — builder glue
## port-side
func _build_action_hints(root: Control) -> void:
	_action_hints_box = VBoxContainer.new()
	_action_hints_box.name = "BottomRightActionHints"
	_action_hints_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_action_hints_box.offset_left = -280.0
	_action_hints_box.offset_top = -124.0
	_action_hints_box.offset_right = -22.0
	_action_hints_box.offset_bottom = -18.0
	_action_hints_box.alignment = BoxContainer.ALIGNMENT_END
	_action_hints_box.add_theme_constant_override("separation", 6)
	_action_hints_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_action_hints_box)


## Steam: BPUI_HUD (extracted/json/UI/HUD/BPUI_HUD.json); ATATHUD (TAT.hpp:5134) — builder glue
## port-side
func _build_den_lookat_card(root: Control) -> void:
	_den_card_panel = PanelContainer.new()
	_den_card_panel.name = "DenLookAtCard"
	_den_card_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_den_card_panel.offset_left = -140.0
	_den_card_panel.offset_top = 18.0
	_den_card_panel.offset_right = 140.0
	_den_card_panel.offset_bottom = 178.0
	_den_card_panel.custom_minimum_size = Vector2(280, 0)
	_den_card_panel.add_theme_stylebox_override(
		"panel",
		ThemeScript.teal_card_style(1, 4, Color(0.018, 0.038, 0.052, 0.88), 14),
	)
	_den_card_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_den_card_panel.visible = false
	root.add_child(_den_card_panel)
	ThemeScript.add_teal_filigree(_den_card_panel, 3.0, 14.0)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_den_card_panel.add_child(vb)

	_den_card_title_lbl = Label.new()
	_den_card_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_den_card_title_lbl.add_theme_font_size_override("font_size", 22)
	_den_card_title_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	# Authored Heading_Handwritten role (CF_PermanentMarker).
	var hand_font: Font = ThemeScript.font_handwritten()
	if hand_font != null:
		_den_card_title_lbl.add_theme_font_override("font", hand_font)
	elif _serif != null:
		_den_card_title_lbl.add_theme_font_override("font", _serif)
	_den_card_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_den_card_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 8)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_den_device_icon = TextureRect.new()
	_den_device_icon.name = "DenDeviceIcon"
	_den_device_icon.custom_minimum_size = Vector2(26, 26)
	_den_device_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_den_device_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_den_device_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_den_device_icon.visible = false
	title_row.add_child(_den_device_icon)
	title_row.add_child(_den_card_title_lbl)
	vb.add_child(title_row)

	vb.add_child(ThemeScript.teal_divider(0.55))

	_den_card_lines_box = VBoxContainer.new()
	_den_card_lines_box.add_theme_constant_override("separation", 5)
	_den_card_lines_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_den_card_lines_box)


## Steam: BPUI_HUD (extracted/json/UI/HUD/BPUI_HUD.json); ATATHUD (TAT.hpp:5134) — builder glue
## port-side
func _build_fps_overlay(root: Control) -> void:
	fps_overlay = Label.new()
	fps_overlay.position = Vector2(24, 150)
	fps_overlay.custom_minimum_size = Vector2(620, 44)
	fps_overlay.add_theme_font_size_override("font_size", 13)
	fps_overlay.add_theme_color_override("font_color", Color(0.62, 1.0, 0.72))
	fps_overlay.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	fps_overlay.add_theme_constant_override("shadow_offset_x", 1)
	fps_overlay.add_theme_constant_override("shadow_offset_y", 1)
	if _sans != null:
		fps_overlay.add_theme_font_override("font", _sans)
	fps_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_overlay.visible = false
	root.add_child(fps_overlay)


## INF-H09: the lockpick loops read SPACE/ESC on KBM (hud._input) but the
## printed prompt used the interact/crouch actions ([F]/[CTRL]), which do not
## strike or cancel. Pad keeps the authored [X]/[B] action glyphs.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _lockpick_prompt_text() -> String:
	var pad: bool = InputGlyphs.current_device() == InputGlyphs.DEVICE_PAD
	var crack_key: String = InputGlyphs.bracket("interact") if pad else "[" + InputGlyphs.key_label("SpaceBar") + "]"
	var cancel_key: String = InputGlyphs.bracket("crouch") if pad else "[" + InputGlyphs.key_label("Escape") + "]"
	return UIStringsScript.st_upper(
		"ST_GeneralUI",
		"Term.Press",
		"Press",
	) + " " + crack_key + " " + UIStringsScript.st_upper(
		"ST_Lockpicking",
		"Lockpicking.Prompt.Interact",
		"to Crack",
	) + "   ·   " + UIStringsScript.st_upper(
		"ST_GeneralUI",
		"Term.Press",
		"Press",
	) + " " + cancel_key + " " + UIStringsScript.st_upper(
		"ST_GeneralUI",
		"Prompt.ToCancel",
		"To Cancel",
	)


## Steam: BPUI_LockpickMinigame (extracted/json/UI/Lockpick/BPUI_LockpickMinigame.json)
func _build_lockpick_minigame(root: Control) -> void:
	_lockpick_root = Control.new()
	_lockpick_root.name = "LockpickMinigameOverlay"
	_lockpick_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lockpick_root.visible = false
	root.add_child(_lockpick_root)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.006, 0.010, 0.022, 0.56)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lockpick_root.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lockpick_root.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(390, 440)
	panel.add_theme_stylebox_override(
		"panel",
		ThemeScript.teal_panel_style(2, 8, Color(0.025, 0.052, 0.070, 0.92), 18),
	)
	center.add_child(panel)
	ThemeScript.add_teal_filigree(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	_lockpick_title_lbl = Label.new()
	_lockpick_title_lbl.text = UIStringsScript.loc("Lockpicking").to_upper() ## PORT COPY (no authored row)
	_lockpick_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lockpick_title_lbl.add_theme_font_size_override("font_size", 20)
	_lockpick_title_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	if _serif != null:
		_lockpick_title_lbl.add_theme_font_override("font", _serif)
	# #388 (KF108): Steam shows the circular keyhole, pick tip and tumblers
	# with PRESS prompts only -- no LOCKPICKING/TUMBLER headings. Nodes stay
	# (tests read them) but never paint.
	_lockpick_title_lbl.visible = false
	vb.add_child(_lockpick_title_lbl)

	_lockpick_track_lbl = Label.new()
	_lockpick_track_lbl.text = UIStringsScript.loc("TUMBLER %d / %d") % [1, 1] ## PORT COPY (no authored row)
	_lockpick_track_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lockpick_track_lbl.add_theme_font_size_override("font_size", 13)
	_lockpick_track_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_ACCENT)
	_lockpick_track_lbl.visible = false
	vb.add_child(_lockpick_track_lbl)

	var dial_wrap: Control = Control.new()
	dial_wrap.custom_minimum_size = Vector2(280, 280)
	dial_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(dial_wrap)

	var bg_tex: TextureRect = _tex_rect(
		"res://assets/ue/Raw/Art/Gameplay/Lockpicking/T_Lockpicking_BG.png",
		Vector2(260, 260),
	)
	if bg_tex != null:
		bg_tex.position = Vector2(10, 10)
		bg_tex.modulate = Color(0.85, 0.92, 0.96, 0.88)
		dial_wrap.add_child(bg_tex)

	_lockpick_dial = LockpickDialDraw.new()
	_lockpick_dial.name = "LockpickDial"
	_lockpick_dial.position = Vector2(0, 0)
	_lockpick_dial.size = Vector2(280, 280)
	_lockpick_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial_wrap.add_child(_lockpick_dial)

	var keyhole: TextureRect = _tex_rect(
		"res://assets/ue/Raw/Art/Gameplay/Lockpicking/T_Lockpicking_KeyholeCover.png",
		Vector2(96, 96),
	)
	if keyhole != null:
		keyhole.position = Vector2(92, 92)
		keyhole.modulate = Color(0.82, 0.88, 0.94, 0.72)
		dial_wrap.add_child(keyhole)

	_lockpick_status_lbl = Label.new()
	# Lane C2 (#336): Steam gamepad prompts. [X] strikes on pad (interact),
	# [B] cancels (crouch); KBM prints the real SPACE/ESC bindings (INF-H09).
	_lockpick_status_lbl.text = _lockpick_prompt_text()
	_lockpick_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lockpick_status_lbl.add_theme_font_size_override("font_size", 13)
	_lockpick_status_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	vb.add_child(_lockpick_status_lbl)


## Steam: BPUI_HUD (extracted/json/UI/HUD/BPUI_HUD.json); ATATHUD (TAT.hpp:5134) — builder glue
## port-side
func _build_map_overlay(root: Control) -> void:
	_map_root = Control.new()
	_map_root.name = "TacticalMapOverlay"
	_map_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_root.visible = false
	root.add_child(_map_root)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.008, 0.012, 0.026, 0.72)
	_map_root.add_child(dim)

	# Sprint Wave-3 W3 (audit 02 P1): the legacy teal panel (title/legend/
	# footer + TacticalMapDraw in a VBox) is DELETED. The shipped HUD has
	# exactly one BPUI_MapTool_HUDWidget (parchment). _map_draw/_map_panel/
	# _map_title_lbl/_map_foot_lbl member names stay as aliases: _map_draw
	# is the hosted canvas the parchment reparents (its draw code still
	# renders plot data -- the canvas is shared, the teal chrome is not);
	# the others alias the parchment sheet members where tests read them.
	_map_draw = TacticalMapDraw.new()
	_map_draw.name = "TacticalMapCanvas"
	_map_draw.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_draw.map_clicked.connect(_on_map_clicked)
	_map_panel = _map_draw
	_map_overlay = MapCluesOverlayScript.new()
	_map_overlay.name = "ParchmentMapCluesOverlay"
	_map_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_root.add_child(_map_overlay)
	_map_overlay.call("set_owner_hud", self)
	_map_overlay.call("host_map_canvas", _map_draw)
	_map_overlay.connect("closed", _on_map_overlay_closed)
	# Footer/title aliases onto the parchment sheet (suites 108/112 read them).
	_map_title_lbl = _map_overlay.get("_title_lbl") as Label
	_map_foot_lbl = _map_overlay.get("_close_hint_lbl") as Label # parchment footer hint alias


## Steam: BPUI_HUD (extracted/json/UI/HUD/BPUI_HUD.json); ATATHUD (TAT.hpp:5134) — builder glue
## port-side
func _build_ping_radial(root: Control) -> void:
	_ping_root = Control.new()
	_ping_root.name = "PingRadialOverlay"
	_ping_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ping_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ping_root.visible = false
	root.add_child(_ping_root)

	_ping_radial = PingRadialDraw.new()
	_ping_radial.name = "PingRadialWheel"
	_ping_radial.set_anchors_preset(Control.PRESET_CENTER)
	_ping_radial.offset_left = -120.0
	_ping_radial.offset_top = -120.0
	_ping_radial.offset_right = 120.0
	_ping_radial.offset_bottom = 120.0
	_ping_radial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ping_root.add_child(_ping_radial)

	# T09-05: one label per ShowInMenu sector, placed at the sector-centre
	# angle just outside the port-only outer ring (R_OUT in ping_radial_ui).
	var wheel_center: Vector2 = Vector2(120, 120)
	var label_radius: float = PingRadialDraw.R_OUT + 16.0
	for i: int in range(PingRadialDraw.sector_count()):
		var lbl: Label = Label.new()
		lbl.text = ping_label_text(i)
		var ang: float = deg_to_rad(PingRadialDraw.sector_center_deg(i))
		var at: Vector2 = wheel_center + Vector2(cos(ang), sin(ang)) * label_radius
		lbl.position = at - Vector2(60, 10)
		lbl.custom_minimum_size = Vector2(120, 20)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", PingRadialDraw.sector_color(i))
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 1)
		if _sans != null:
			lbl.add_theme_font_override("font", _sans)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ping_radial.add_child(lbl)
	# KF040 center: live selection echo + cancel line.
	_ping_center_lbl = Label.new()
	_ping_center_lbl.position = Vector2(72, 106)
	_ping_center_lbl.custom_minimum_size = Vector2(96, 20)
	_ping_center_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ping_center_lbl.add_theme_font_size_override("font_size", 13)
	_ping_center_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0, 0.96))
	_ping_center_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_ping_center_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_ping_center_lbl.add_theme_constant_override("shadow_offset_y", 1)
	if _sans != null:
		_ping_center_lbl.add_theme_font_override("font", _sans)
	_ping_center_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ping_radial.add_child(_ping_center_lbl)
	_ping_cancel_lbl = Label.new()
	_ping_cancel_lbl.text = PingRadialDraw.cancel_text()
	_ping_cancel_lbl.position = Vector2(56, 128)
	_ping_cancel_lbl.custom_minimum_size = Vector2(128, 18)
	_ping_cancel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ping_cancel_lbl.add_theme_font_size_override("font_size", 11)
	_ping_cancel_lbl.add_theme_color_override("font_color", Color(0.62, 0.76, 0.86, 0.95))
	if _sans != null:
		_ping_cancel_lbl.add_theme_font_override("font", _sans)
	_ping_cancel_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ping_radial.add_child(_ping_cancel_lbl)


## Steam: BPUI_HUD (extracted/json/UI/HUD/BPUI_HUD.json); ATATHUD (TAT.hpp:5134) — builder glue
## port-side
func _build_mission_letter(root: Control) -> void:
	_letter_root = Control.new()
	_letter_root.name = "MissionStartLetter"
	_letter_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_letter_root.visible = false
	root.add_child(_letter_root)
	# M3 #82: the parchment box is a fixed 549x444 minimum inside a
	# CenterContainer; at 720p the container centres it but a viewport shorter
	# than the box still clips the last briefing lines. Cap the box to the
	# live viewport (minus the CONTINUE row) so the whole letter stays
	# reachable — the body label below scrolls within the box.

	# KF13: the safe-room view stays visible, blurred and darkened, instead of
	# a flat dim over a legible HUD. The gameplay HUD is hidden while the letter
	# is open (so the blur samples only the 3D frame) and restored on close.
	_letter_blur_backdrop = ColorRect.new()
	_letter_blur_backdrop.name = "MissionLetterBlurBackdrop"
	_letter_blur_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_letter_blur_backdrop.color = Color.WHITE
	_letter_blur_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blur_mat: ShaderMaterial = ShaderMaterial.new()
	var blur_shader: Shader = Shader.new()
	blur_shader.code = BRIEFING_BLUR_SHADER
	blur_mat.shader = blur_shader
	_letter_blur_backdrop.material = blur_mat
	_letter_root.add_child(_letter_blur_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_letter_root.add_child(center)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	var paper_box: Control = Control.new()
	paper_box.name = "MissionLetterPaperBox"
	_letter_paper_box = paper_box
	paper_box.clip_contents = true
	paper_box.custom_minimum_size = BRIEFING_PAPER_SIZE
	paper_box.size = BRIEFING_PAPER_SIZE
	vb.add_child(paper_box)

	_letter_paper = TextureRect.new()
	_letter_paper.name = "MissionLetterPaper"
	_letter_paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_letter_paper.stretch_mode = TextureRect.STRETCH_SCALE
	_letter_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_letter_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper_lift: ShaderMaterial = ShaderMaterial.new()
	var paper_lift_shader: Shader = Shader.new()
	paper_lift_shader.code = BRIEFING_PAPER_LIFT_SHADER
	paper_lift.shader = paper_lift_shader
	_letter_paper.material = paper_lift
	var paper_src: Texture2D = null
	if ResourceLoader.exists("res://assets/ue/Raw/Art/UI/InGameScreens/T_Paper01.png"):
		paper_src = ResourceLoader.load("res://assets/ue/Raw/Art/UI/InGameScreens/T_Paper01.png") as Texture2D
	if paper_src != null:
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = paper_src
		atlas.region = BRIEFING_PAPER_SOURCE_CROP
		_letter_paper.texture = atlas
		paper_box.add_child(_letter_paper)
	else:
		var fallback_paper: ColorRect = ColorRect.new()
		fallback_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
		fallback_paper.color = Color(0.84, 0.77, 0.68, 0.98)
		paper_box.add_child(fallback_paper)

	# KF13 right inner-margin scrollbar: a thin bright thumb over a darker track.
	var scroll_track: ColorRect = ColorRect.new()
	scroll_track.name = "MissionLetterScrollbarTrack"
	scroll_track.position = Vector2(BRIEFING_SCROLLBAR_X - 1.0, BRIEFING_SCROLLBAR_TOP)
	scroll_track.size = Vector2(5.0, BRIEFING_SCROLLBAR_HEIGHT)
	scroll_track.color = Color(0.36, 0.31, 0.26, 0.22)
	scroll_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper_box.add_child(scroll_track)
	_letter_scrollbar = Panel.new()
	_letter_scrollbar.name = "MissionLetterScrollbar"
	_letter_scrollbar.position = Vector2(BRIEFING_SCROLLBAR_X, BRIEFING_SCROLLBAR_TOP + 18.0)
	_letter_scrollbar.size = Vector2(3.0, BRIEFING_SCROLLBAR_HEIGHT - 46.0)
	_letter_scrollbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var thumb_style: StyleBoxFlat = StyleBoxFlat.new()
	thumb_style.bg_color = Color(0.99, 0.97, 0.92, 0.86)
	thumb_style.set_corner_radius_all(1)
	_letter_scrollbar.add_theme_stylebox_override("panel", thumb_style)
	paper_box.add_child(_letter_scrollbar)

	var text_box: Control = Control.new()
	text_box.name = "MissionLetterText"
	text_box.position = BRIEFING_TEXT_ORIGIN
	text_box.size = Vector2(
		BRIEFING_TEXT_WIDTH,
		BRIEFING_PAPER_SIZE.y - BRIEFING_TEXT_ORIGIN.y - 26.0,
	)
	text_box.custom_minimum_size = text_box.size
	text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# M3 #82: clip the scrolling body to the text column inside the parchment;
	# without this, shifted lines paint over the CONTINUE row (closing the
	# exact 04:40-04:55 defect by a second route).
	text_box.clip_contents = true
	paper_box.add_child(text_box)

	_letter_title_lbl = Label.new()
	_letter_title_lbl.name = "MissionLetterTitle"
	_letter_title_lbl.text = UIStringsScript.loc("Esteemed Colleague -")
	_letter_title_lbl.position = Vector2.ZERO
	_letter_title_lbl.size = Vector2(BRIEFING_TEXT_WIDTH, 26.0)
	_letter_title_lbl.add_theme_font_size_override("font_size", BRIEFING_FONT_SIZE)
	_letter_title_lbl.add_theme_color_override("font_color", Color(0.11, 0.09, 0.08, 0.96))
	if _typewriter != null:
		_letter_title_lbl.add_theme_font_override("font", _typewriter)
	text_box.add_child(_letter_title_lbl)

	_letter_body_lbl = Label.new()
	_letter_body_lbl.name = "MissionLetterBody"
	_letter_body_lbl.position = Vector2(0.0, 30.0)
	_letter_body_lbl.size = Vector2(BRIEFING_TEXT_WIDTH, text_box.size.y - 30.0)
	_letter_body_lbl.custom_minimum_size = _letter_body_lbl.size
	_letter_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_letter_body_lbl.clip_text = true
	_letter_body_lbl.add_theme_font_size_override("font_size", BRIEFING_FONT_SIZE)
	_letter_body_lbl.add_theme_color_override("font_color", Color(0.12, 0.10, 0.08, 0.95))
	if _typewriter != null:
		_letter_body_lbl.add_theme_font_override("font", _typewriter)
	text_box.add_child(_letter_body_lbl)

	var btn_wrap: CenterContainer = CenterContainer.new()
	vb.add_child(btn_wrap)
	var cont_btn: Button = Button.new()
	cont_btn.name = "MissionLetterContinueBtn"
	cont_btn.text = ("[%s]  " + UIStringsScript.st_upper("ST_Screens", "Screen.Continue", "CONTINUE")) % InputGlyphs.text("jump")
	cont_btn.custom_minimum_size = Vector2(210, 42)
	ThemeScript.style_teal_button(cont_btn, false, 24)
	cont_btn.pressed.connect(_close_mission_letter)
	_letter_continue_btn = cont_btn
	btn_wrap.add_child(cont_btn)


## Post-match rack-up, rebuilt from the authored ST_PostMatch (71 rows) and
## ST_Screens.PostMatch rows (T05). The old panel invented "CONTRACT COMPLETE /
## CAPTURED BY THE CONSTABULARY", "GHOST/SHADOW/BRAWLER" and a score line with
## no authored counterpart (RE-L-09).
## Steam: BPUI_HUD (extracted/json/UI/HUD/BPUI_HUD.json); ATATHUD (TAT.hpp:5134) — builder glue
## port-side
func _build_result_panel(root: Control) -> void:
	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cc)
	result_panel = PanelContainer.new()
	result_panel.name = "PostMatchPanel"
	result_panel.add_theme_stylebox_override(
		"panel",
		ThemeScript.teal_panel_style(2, 8, ThemeScript.TEAL_PANEL_BG, 24),
	)
	result_panel.visible = false
	cc.add_child(result_panel)
	ThemeScript.add_authored_frame(result_panel, true, 0)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.custom_minimum_size = Vector2(560, 0)
	vb.add_theme_constant_override("separation", 10)
	result_panel.add_child(vb)
	result_lbl = Label.new()
	result_lbl.name = "PostMatchStatus"
	result_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_HEADER)
	result_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	var display: Font = ThemeScript.font_display()
	if display != null:
		result_lbl.add_theme_font_override("font", display)
	vb.add_child(result_lbl)
	vb.add_child(ThemeScript.teal_divider(0.55))
	_result_lines = VBoxContainer.new()
	_result_lines.name = "PostMatchLines"
	_result_lines.add_theme_constant_override("separation", 6)
	vb.add_child(_result_lines)
	# W9-P3-C1: the authored rack-up/XP screen (BPUI_PostMatchRackup_AllPlayers +
	# BPUI_EndMatchXPScreen) opens from the summary; the summary itself stays the
	# authored status + haul block (T05) so its contract is unchanged.
	_result_xp_btn = Button.new()
	_result_xp_btn.name = "PostMatchXPButton"
	_result_xp_btn.text = UIStringsScript.st_upper("ST_PostMatch", "XP.Breakdown", "XP BREAKDOWN")
	ThemeScript.style_teal_button(_result_xp_btn, false, 20)
	_result_xp_btn.pressed.connect(_open_post_match_xp)
	_result_xp_btn.visible = false
	vb.add_child(_result_xp_btn)
	_result_continue_btn = Button.new()
	_result_continue_btn.text = UIStringsScript.st_upper(
		"ST_Screens",
		"Screen.Continue",
		"CONTINUE",
	)
	ThemeScript.style_teal_button(_result_continue_btn, true, 24)
	_result_continue_btn.pressed.connect(func() -> void: _continue_to_den())
	vb.add_child(_result_continue_btn)
	# Lane B2 (#335): live extraction -> spectate -> loading strip. Hidden
	# unless a live mission escape shows it; the status tokens above stay
	# byte-identical for suite 112 / T05.
	_spectate_box = VBoxContainer.new()
	_spectate_box.name = "SpectateBox"
	_spectate_box.add_theme_constant_override("separation", 2)
	_spectate_box.visible = false
	vb.add_child(_spectate_box)
	_spectate_title_lbl = Label.new()
	_spectate_title_lbl.name = "SpectateTitle"
	_spectate_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spectate_title_lbl.add_theme_font_size_override("font_size", 14)
	_spectate_title_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_MUTED)
	_spectate_box.add_child(_spectate_title_lbl)
	_loading_lbl = Label.new()
	_loading_lbl.name = "LoadingLabel"
	_loading_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_lbl.add_theme_font_size_override("font_size", 16)
	_loading_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	_loading_lbl.visible = false
	vb.add_child(_loading_lbl)


## Steam: BPUI_HUD (extracted/json/UI/HUD/BPUI_HUD.json); ATATHUD (TAT.hpp:5134) — builder glue
## port-side
func _build_pause_menu(root: Control) -> void:
	_pause_root = Control.new()
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.visible = false
	root.add_child(_pause_root)
	# KF30: the gameplay behind the modal is heavily blurred AND darkened. The
	# old panel blurred nothing (the comparison read "blurs without dimming");
	# this is the same 13-tap screen-texture blur the KF13 letter uses, over the
	# 3D frame only because `_hide_live_hud_for_pause` hides every live HUD node
	# before this backdrop draws.
	var pause_blur: ColorRect = ColorRect.new()
	pause_blur.name = "PauseBlurBackdrop"
	pause_blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_blur.color = Color.WHITE
	pause_blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pause_blur_mat: ShaderMaterial = ShaderMaterial.new()
	var pause_blur_shader: Shader = Shader.new()
	pause_blur_shader.code = BRIEFING_BLUR_SHADER
	pause_blur_mat.shader = pause_blur_shader
	pause_blur_mat.set_shader_parameter("blur_px", 6.0)
	pause_blur_mat.set_shader_parameter("tint", Color(0.62, 0.64, 0.70, 1.0))
	pause_blur.material = pause_blur_mat
	_pause_root.add_child(pause_blur)
	var dim: ColorRect = ColorRect.new()
	dim.name = "PauseDim"
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	# KF30 measures the world band at mean luma 38.1 -> 5.2 (~86 % darkening).
	# The old 0.72 alpha only reached ~72 %; 0.86 is the authored dim.
	dim.color = Color(0.004, 0.006, 0.014, 0.86)
	_pause_root.add_child(dim)
	var tint: ColorRect = ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(0.10, 0.28, 0.30, 0.12)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_root.add_child(tint)

	pause_center = CenterContainer.new()
	pause_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(pause_center)
	pause_panel = PanelContainer.new()
	# 520 px: the authored MenuButton size (48 -> 32) needs room for
	# "RETURN TO THIEF'S DEN" on one line.
	_pause_panel_for_focus = pause_panel
	pause_panel.custom_minimum_size = Vector2(520, 0)
	pause_panel.add_theme_stylebox_override("panel", ThemeScript.teal_panel_style())
	pause_center.add_child(pause_panel)
	ThemeScript.add_authored_frame(pause_panel, false, 0)
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	pause_panel.add_child(margin)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.custom_minimum_size = Vector2(440, 0)
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)
	var resume_btn: Button = Button.new()
	resume_btn.text = _loc_upper("Resume")
	ThemeScript.style_teal_button(resume_btn, true)
	resume_btn.pressed.connect(func() -> void: _set_paused(false))
	vb.add_child(resume_btn)
	var settings_btn: Button = Button.new()
	settings_btn.text = _loc_upper("Settings")
	ThemeScript.style_teal_button(settings_btn, false)
	settings_btn.pressed.connect(func() -> void:
		# Remember the pause control so closing settings returns focus to it
		# (no focus trapped behind the freed modal).
		FocusNavScript.remember()
		var sui: CanvasLayer = SettingsUIScript.new()
		add_child(sui)
		if sui.has_signal("closed"):
			sui.connect("closed", func() -> void:
				FocusNavScript.install(_pause_panel_for_focus)
				FocusNavScript.restore())
		if sui.has_method("open_settings"):
			sui.call("open_settings")
	)
	vb.add_child(settings_btn)
	# KF028 rows 3-4 (BPUI_StartMenuOptions Escape.*): ToMainMenu above
	# toThievesDen. Both rows are built; _set_paused gates which one reads
	# for the current map (hub vs mission) so exactly one shows at a time.
	var main_menu_btn: Button = Button.new()
	main_menu_btn.text = UIStringsScript.st_upper(
		"ST_GeneralUI",
		"Escape.ToMainMenu",
		"Return to Main Menu",
	)
	ThemeScript.style_teal_button(main_menu_btn, false)
	_pause_main_menu_btn = main_menu_btn
	main_menu_btn.pressed.connect(func() -> void: _pause_return_to_main_menu())
	vb.add_child(main_menu_btn)
	var menu_btn: Button = Button.new()
	menu_btn.text = UIStringsScript.st_upper(
		"ST_GeneralUI",
		"Escape.toThievesDen",
		"Return to Thief's Den",
	)
	ThemeScript.style_teal_button(menu_btn, false)
	# T05: this used to change_scene_to_file(main_menu.tscn) — the start screen,
	# not the Den — and bypassed the payout outbox entirely (hud.gd:1839-1846).
	# The Den is contract 1 (thieves_den), loaded through the mission scene.
	_pause_den_btn = menu_btn
	menu_btn.pressed.connect(func() -> void: _pause_return_to_den())
	vb.add_child(menu_btn)
	var quit_btn: Button = Button.new()
	quit_btn.text = _loc_upper("Quit To Desktop")
	ThemeScript.style_teal_button(quit_btn, false)
	quit_btn.pressed.connect(func() -> void: _quit_to_desktop())
	vb.add_child(quit_btn)
	var esc_row: HBoxContainer = HBoxContainer.new()
	esc_row.alignment = BoxContainer.ALIGNMENT_CENTER
	esc_row.add_theme_constant_override("separation", 6)
	esc_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(esc_row)
	var esc_badge: PanelContainer = ThemeScript.keycap(InputGlyphs.bracket("pause"), 12)
	_pause_esc_key_lbl = esc_badge.get_child(0) as Label
	esc_row.add_child(esc_badge)
	var esc_lbl: Label = Label.new()
	esc_lbl.text = _loc_upper("Resume")
	esc_lbl.add_theme_font_size_override("font_size", 12)
	esc_lbl.add_theme_color_override("font_color", Color(0.65, 0.75, 0.78))
	esc_row.add_child(esc_lbl)
	var ver: Label = Label.new()
	ver.text = _pause_footer_text()
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position = Vector2(16, -38)
	ver.custom_minimum_size = Vector2(640, 24)
	ver.clip_text = false
	ver.autowrap_mode = TextServer.AUTOWRAP_OFF
	# Authored Base_sessionlist role (Abel 24 -> 16).
	ver.add_theme_font_size_override("font_size", ThemeScript.PX_SESSION)
	var session_font: Font = ThemeScript.font_session()
	if session_font != null:
		ver.add_theme_font_override("font", session_font)
	ver.add_theme_color_override("font_color", Color(0.55, 0.60, 0.65, 0.92))
	ver.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_root.add_child(ver)


## KF30-exact pause footer: build number (no "v" prefix), difficulty label
## and the deterministic run seed published by GameState.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _pause_footer_text() -> String:
	var build: String = VERSION_STRING
	if build.begins_with("v"):
		build = build.substr(1)
	var diff_lbl: String = UIStringsScript.st_text(
		"ST_GeneralUI",
		"Mission.Difficulty.Easy",
		"Novice",
	)
	var d: int = int(GameState.difficulty)
	if d == 2:
		diff_lbl = UIStringsScript.st_text("ST_GeneralUI", "Mission.Difficulty.Normal", "Thief")
	elif d >= 3:
		diff_lbl = UIStringsScript.st_text(
			"ST_GeneralUI",
			"Mission.Difficulty.Hard",
			"Master Thief",
		)
	return "%s   %s   %d" % [build, diff_lbl, int(GameState.active_map_seed)]


# =============================================================================
# Public API (Preserved + M3/M4 Interface Contracts)
# =============================================================================


## Port-only: no FPS/perf overlay counterpart in extracted UI/HUD
func is_fps_overlay_visible() -> bool:
	return fps_overlay_enabled


## Port-only: no FPS/perf overlay counterpart in extracted UI/HUD
func toggle_fps_overlay() -> void:
	fps_overlay_enabled = not fps_overlay_enabled
	_fps_refresh = 0.0
	if fps_overlay != null:
		fps_overlay.visible = fps_overlay_enabled
		if fps_overlay_enabled:
			_update_fps_overlay()
	print("TAT-2 perf overlay ", "ON" if fps_overlay_enabled else "OFF")


## Steam: BPUI_StartMenuOptions (extracted/json/UI/Management/BPUI_StartMenuOptions.json) — pause
## scene glue port-side
func toggle_pause() -> void:
	_toggle_pause()


## Port-only: trivial field setter (display anchor BPUI_ObjectiveHUD_Root)
func set_contract_info(info: Dictionary) -> void:
	contract_data = info


## Steam: BPUI_MinorLootIndicator (extracted/json/UI/HUD/BPUI_MinorLootIndicator.json);
## BPUI_ObjectiveHUD_Root (extracted/json/UI/HUD/BPUI_ObjectiveHUD_Root.json)
func update_loot(collected: int, needed: int, value: int) -> void:
	if _loot_lbl != null:
		_loot_lbl.text = "(£) %d" % value
	if obj_lbl == null:
		return
	var title: String = str(contract_data.get("title", "Contract"))
	# PORT COPY (no authored row): the objective wrapper format; the head is authored.
	obj_lbl.text = UIStringsScript.loc("%s: %s[%d/%d]\n  (£) %d") % [
		UIStringsScript.st_text("ST_PostMatch", "PostMatch.Mission", "Mission"),
		title, collected, needed, value]


## Steam: BPUI_Hud_InteractPrompt (extracted/json/UI/HUD/BPUI_Hud_InteractPrompt.json);
## UTATInteractPromptWidget _OnPromptChanged (TAT.hpp:10254); DT_InteractStatus
## (extracted/json/UI/HUD/DT_InteractStatus.json)
func set_steal_prompt(text: String) -> void:
	_set_prompt(text)


## A5-16: subscribe to the functional VO subtitle signal (was emitted to zero
## listeners). Rebinds defensively: disconnects any stale callable first.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _bind_subtitle_signal() -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am == null or not am.has_signal("subtitle_shown"):
		return
	var cb: Callable = Callable(self, "_on_subtitle_shown")
	if am.is_connected("subtitle_shown", cb):
		am.disconnect("subtitle_shown", cb)
	am.connect("subtitle_shown", cb)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_subtitle_shown(text: String) -> void:
	if subtitle_lbl == null:
		return
	subtitle_lbl.text = text
	subtitle_lbl.visible = not text.strip_edges().is_empty()


## Steam: BPUI_ToastWidget (extracted/json/UI/HUD/BPUI_ToastWidget.json); ATATToastBroadcaster
## (TAT.hpp:6464) — line shape PORT COPY
func show_toast(text: String) -> void:
	# Generic banner (loot prompts, KO/objective lines): full text, no
	# truncation, on the shared cancellable toast token so it never races a
	# clue toast. Keeps the established CLUE — NOTICE line shape.
	if clue_toast_lbl == null:
		return
	clue_toast_lbl.text = UIStringsScript.loc("CLUE — %s: %s") % [UIStringsScript.loc("NOTICE"), text] ## PORT COPY (no authored row)
	_arm_clue_toast_hide()


## Steam KO loop (SF-01, #333): queue one line on the authored toast stack so
## the knocked-out + per-item drop + objective lines all display instead of
## overwriting each other on the single `show_toast` banner. Falls back to the
## banner when the stack is absent (headless seams).
## Steam: BPUI_ToastContainerWidget (extracted/json/UI/HUD/BPUI_ToastContainerWidget.json)
func show_stacked_toast(text: String, eye_catching: bool = false) -> void:
	if _toast != null and _toast.has_method("show_text"):
		_toast.call("show_text", text, "", eye_catching)
	else:
		show_toast(text)


## Steam: BPUI_PostMatchRackup_AllPlayers
## (extracted/json/UI/PostMatch/BPUI_PostMatchRackup_AllPlayers.json); ST_PostMatch
## (extracted/json/StringTables/ST_PostMatch.json)
func show_result(won: bool, score: int, info: Dictionary) -> void:
	set_downed_display(false, 0.0)
	# H-C05.1: a run can resolve (timeout/door collapse) while the 5 s respawn
	# window is open. Clear the hold prompt and block line before the PostMatch
	# panel paints, or `[HOLD] RESPAWN` / the disperse line leak over it.
	set_respawn_prompt(false, false)
	# The stash confirm owns a deposit callback: cancel it here so the result
	# payout can never trigger a deposit or leave the panel over the result.
	_resolve_stash_confirm(false)
	if _lockpick_active:
		_finish_lockpick(false)
	if _map_open:
		toggle_map_overlay()
	if _ping_open:
		close_ping_radial(false)
	if _letter_open:
		_close_mission_letter()
	result_panel.visible = true
	_last_won = won
	_last_score = maxi(score, 0)
	_last_info = info.duplicate(true)
	# D2: `won` is the getaway (escaped) axis; mission-success is separate.
	# Legacy callers without the axis in info keep won == mission-success.
	var mission_success: bool = won
	if info.has("mission_success"):
		mission_success = bool(info.get("mission_success"))
	elif info.has("objectives_complete"):
		mission_success = won and bool(info.get("objectives_complete"))
	if _result_xp_btn != null:
		_result_xp_btn.visible = true
	# W10-A INV-1d.5/INV-1d.6/INV-1d.7: a timed-out run is not a capture. The
	# producer (`mission_controller._finish_run`) sets `timed_out` plus a
	# `timeout_reason` that is already the port constant `TIME_EXPIRED_REASON` /
	# `DOOR_COLLAPSED_REASON` (mission_controller.gd:97-98), so show that reason
	# instead of the Caught row. No ST_PostMatch key exists for these outcomes, so
	# no table lookup is invented here. Non-timeout runs keep the authored
	# PostMatch.Status.* rows byte-identical (INV-1d.8/INV-1d.9).
	var timeout_reason: String = ""
	if bool(info.get("timed_out", false)):
		timeout_reason = str(info.get("timeout_reason", "")).strip_edges()
	if timeout_reason != "":
		result_lbl.text = timeout_reason.to_upper()
	else:
		var status_key: String = "PostMatch.Status.Escaped" if won else "PostMatch.Status.Caught"
		result_lbl.text = UIStringsScript.st_text(
			"ST_PostMatch",
			status_key,
			"Escaped" if won else "Caught",
		).to_upper()
	for c: Node in _result_lines.get_children():
		_result_lines.remove_child(c)
		c.queue_free()
	# Payout: mission_controller banks before show_result, so SaveSystem's
	# last_match is the authoritative record for this run.
	var payout: Dictionary = SaveSystem.get_last_match()
	# C3-01 (ADV 01/02 twin, INVENTED_IN_PORT): no score-derived fabrication.
	# UE FMatchPersistentData has no score field (TAT.hpp:85-113) and the
	# rackup builds amounts only from the persisted struct (Unset state takes
	# the Invalid/zero path). A blank match_id therefore paints the haul
	# header only — no kept/original/money_taken rows (mirror of
	# post_match_ui.gd _payout()).
	var mission_line: String = _post_match_mission_line(mission_success)
	if mission_line != "":
		_add_result_line(mission_line, ThemeScript.TEAL_TEXT, 18)
	var contract_line: String = _post_match_contract_line(mission_success)
	if contract_line != "":
		_add_result_line(contract_line, ThemeScript.TEAL_MUTED, 16)
	var haul_header: String = UIStringsScript.st_text(
		"ST_PostMatch",
		"PostMatch.Haul",
		"Ill-Gotten Gains",
	)
	_add_result_line(haul_header.to_upper(), ThemeScript.GOLD, 18)
	# C3-01: amount rows only from a banked record (non-blank match_id).
	if str(payout.get("match_id", "")) != "":
		var kept: int = int(payout.get("kept", 0))
		var original: int = int(payout.get("original", kept))
		var cash: int = int(payout.get("money_taken", kept))
		_add_result_line(
			UIStringsScript.st_text(
				"ST_Screens",
				"Screen.PostMatch.LootEarned",
				"Loot Earned: £{0}",
			).replace("{0}", str(kept)),
			ThemeScript.TEAL_TEXT,
			16,
		)
		if original > kept:
			_add_result_line(
				UIStringsScript.st_text(
					"ST_Screens",
					"Screen.PostMatch.LootLost",
					"Loot Lost: £{0}",
				).replace("{0}", str(original - kept)),
				# T09-07: the loot-lost row is the shipped Error semantic palette.
				ThemeScript.semantic("UI.ColorPalettes.Error"),
				16,
			)
		var cash_label: String = UIStringsScript.st_text(
			"ST_Screens",
			"Screen.PostMatch.CashInHand",
			"Cash in Hand",
		)
		_add_result_line("%s   £ %d" % [cash_label, cash], ThemeScript.TEAL_TITLE, 16)
	_update_live_extraction_flow(won)


## Lane B2 (#335): live mission session gate. Headless suites and standalone
## HUD tests have no mission group node, so they keep the synchronous result
## panel path; only a live escape fades through spectate/LOADING into PostMatch.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _live_mission_node() -> Node:
	if not is_inside_tree():
		return null
	if DisplayServer.get_name() == "headless":
		return null
	return get_tree().get_first_node_in_group("mission")


## Lane B2 (#335): reset the spectate/loading strip, then show it for a live
## escape (spectator controls when co-op allies remain, LOADING... always).
## Port-only: per-frame HUD update glue (widget anchors cited at public seams/builders)
func _update_live_extraction_flow(won: bool) -> void:
	_hide_live_extraction()
	if not won:
		return
	var mission: Node = _live_mission_node()
	if mission == null:
		return
	_show_live_extraction(mission)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _hide_live_extraction() -> void:
	if _spectate_box != null:
		_spectate_box.visible = false
	if _loading_lbl != null:
		_loading_lbl.visible = false
	_spectate_index = -1
	_spectate_live = false


## Lane B2 (#335): live extraction -> spectate -> LOADING... -> PostMatchUI
## Page 1. The status tokens above stay untouched (suite 112 / T05).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _show_live_extraction(mission: Node) -> void:
	var spectating: bool = mission != null and mission.has_method("spectate_active") and bool(mission.call("spectate_active"))
	if spectating:
		var prev_lbl: String = UIStringsScript.st_text(
			"ST_HUD",
			"Spectator.ViewPreviousPlayer",
			"View the previous player",
		)
		_spectate_title_lbl.text = "%s   ·   %s   ·   %s" % [
			_view_next_spectate_text(),
			prev_lbl,
			_escape_spectate_text(),
		]
		_spectate_box.visible = true
		_spectate_index = 0
		# #379 (KF103): the spectate window stays live until the player
		# confirms (see _input) -- it no longer auto-ends after one frame.
		# _advance_spectate_to_postmatch runs the LOADING hand-off below.
		_spectate_live = true
		_loading_lbl.visible = false
		return
	_loading_lbl.text = UIStringsScript.st_text("ST_GeneralUI", "Loading", "Loading...")
	_loading_lbl.visible = true
	# INF-H02: the spectate strip and LOADING... must be observable for at
	# least one frame before the PostMatch rack-up (layer 25) covers them.
	# Opening in the same frame made the transition invisible.
	if is_inside_tree():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	# Hand the escape gate's spectate state to PostMatch (0 callers before).
	_end_live_spectate()
	_open_post_match_xp()
	if (_post_match_ui != null
			and is_instance_valid(_post_match_ui)
			and _post_match_ui.has_method("set_page")):
		_post_match_ui.call("set_page", 1)


## #379 (KF103): spectate confirm -- hide the spectate strip, paint
## LOADING... for one observable frame (INF-H02), then hand off to
## PostMatch Page 1 exactly like the non-spectate live path.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _advance_spectate_to_postmatch() -> void:
	if not _spectate_live:
		return
	_spectate_live = false
	if _spectate_box != null:
		_spectate_box.visible = false
	_loading_lbl.text = UIStringsScript.st_text("ST_GeneralUI", "Loading", "Loading...")
	_loading_lbl.visible = true
	if is_inside_tree():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_end_live_spectate()
	_open_post_match_xp()
	if (_post_match_ui != null
			and is_instance_valid(_post_match_ui)
			and _post_match_ui.has_method("set_page")):
		_post_match_ui.call("set_page", 1)


## Ends the live escape gate's spectate loop on the PostMatch transition. The
## mission controller owns begin/cycle; the HUD owns the hand-off.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _end_live_spectate() -> void:
	_spectate_index = -1
	if not is_inside_tree():
		return
	for gate: Node in get_tree().get_nodes_in_group("escape_points"):
		if gate != null and is_instance_valid(gate) and gate.has_method("end_spectate"):
			gate.call("end_spectate")


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _view_next_spectate_text() -> String:
	return UIStringsScript.st_text("ST_HUD", "Spectator.ViewNextPlayer", "View the next player")


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _escape_spectate_text() -> String:
	return UIStringsScript.st_text("ST_HUD", "Spectator.Escape", "Escape")


## Lane B2 (#335): cycle the live spectate target (next/previous player).
## Returns the new spectate index, or -1 when no live mission spectates.
## Steam: BPUI_SpectatorFollowedPlayerInfo
## (extracted/json/UI/HUD/BPUI_SpectatorFollowedPlayerInfo.json) — cycling delegated port-side
func cycle_spectate(dir: int) -> int:
	var mission: Node = get_tree().get_first_node_in_group("mission") if is_inside_tree() else null
	if mission == null or not mission.has_method("cycle_spectate"):
		return -1
	_spectate_index = int(mission.call("cycle_spectate", dir))
	return _spectate_index


## Open the authored post-match/XP screen with the *measured* award (the save
## delta since HUD creation), so the screen never recomputes a banked number.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _open_post_match_xp() -> void:
	var script: GDScript = load("res://src/ui/post_match_ui.gd") as GDScript
	if script == null:
		return
	# W10-A INV-1e.1/INV-1e.2: replace, never stack. The old path created a new
	# CanvasLayer on every press and freed nothing, so two opens left two visible
	# screens layered over the result panel. remove_child() first means the tree
	# never holds two even for one frame.
	if _post_match_ui != null and is_instance_valid(_post_match_ui):
		FocusNavScript.release_if_inside(_post_match_ui)
		remove_child(_post_match_ui)
		_post_match_ui.queue_free()
	_post_match_ui = null
	# #379: PostMatchUI is the sole post-match surface while up. Hiding the
	# legacy result panel removes the second Continue the old flow demanded
	# (PostMatchUI Continue -> result panel Continue -> Den).
	if result_panel != null and result_panel.visible:
		result_panel.visible = false
		_result_panel_hidden_by_postmatch = true
	FocusNavScript.remember()
	var ui: CanvasLayer = script.new() as CanvasLayer
	# The HUD is a CanvasLayer; a same/default layer child has non-deterministic
	# ordering (audit-c1 F2). 25 is above the HUD and the result panel.
	ui.layer = 25
	add_child(ui)
	_post_match_ui = ui
	# W10-A INV-1a.4/INV-1a.6: `continue_requested` used to emit into nothing.
	# The screen also closes itself on the press; this consumer is the HUD's
	# guarantee that a HUD-owned rack-up never stays open and that focus returns.
	if ui.has_signal("continue_requested"):
		ui.connect("continue_requested", _on_post_match_continue)
	if ui.has_signal("closed"):
		ui.connect("closed", _on_post_match_closed)
	ui.call("open_result", _last_won, _last_score, _last_info, run_xp_awarded())


## W10-A INV-1a.4/INV-1a.6: the Continue consumer. Closing here is idempotent —
## `PostMatchUI._on_continue_pressed()` emits then closes, so normally the screen
## is already closed by the time this runs — but a future caller that emits
## without closing must not leave a HUD-owned layer behind.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_post_match_continue() -> void:
	# #379: one Continue out of the rack-up -- Page 1 -> Page 2 stays inside
	# PostMatchUI (XP button), and its Continue returns straight to the Den.
	# The trailing `closed` emit must not resurrect the result panel.
	_post_match_continued = true
	if _post_match_ui != null and is_instance_valid(_post_match_ui):
		if bool(_post_match_ui.call("is_open")):
			_post_match_ui.call("close")
	_continue_to_den()


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_post_match_closed() -> void:
	if _post_match_continued:
		_post_match_continued = false
		return
	# ESC/back close (not Continue): bring the legacy result panel back so
	# its own Continue still reaches the Den.
	if _result_panel_hidden_by_postmatch and result_panel != null:
		result_panel.visible = true
		_result_panel_hidden_by_postmatch = false
	_restore_result_focus()


## Re-ring the HUD and return focus to the result panel's opener. `restore()`
## returns false when the remembered control went away with a replaced rack-up
## (INV-1e), so fall back to the XP button that owns this screen; leaving focus
## null would strand a pad-only player outside the result panel.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _restore_result_focus() -> void:
	FocusNavScript.install(_root)
	if FocusNavScript.restore():
		return
	if _result_xp_btn == null or not is_instance_valid(_result_xp_btn):
		return
	if _result_xp_btn.is_visible_in_tree():
		_result_xp_btn.grab_focus()


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _add_result_line(text: String, color: Color, font_size: int) -> void:
	if _result_lines == null or text.strip_edges() == "":
		return
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	_result_lines.add_child(lbl)


## Authored mission outcome row: PostMatch.Mission.<Map>.<MissionType>.<Result>.
## The key set is data (ST_PostMatch), so an unknown map/type simply shows no
## line instead of inventing prose.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _post_match_mission_line(won: bool) -> String:
	var map_tag: String = ""
	match str(GameState.active_map_id):
		"guildhall": map_tag = "GuildHall"
		"old_manor": map_tag = "OldManor"
		_: map_tag = ""
	if map_tag == "":
		return ""
	var mission: String = str(GameState.active_mission_id)
	var type_tag: String = ""
	for candidate: String in ["LootTheRoom", "VaultHeist", "SetCollection", "FTUE"]:
		if mission.find(candidate) >= 0:
			type_tag = candidate
			break
	if type_tag == "":
		return ""
	var key: String = "PostMatch.Mission.%s.%s.%s" % [
		map_tag,
		type_tag,
		"Success" if won else "Failure",
	]
	return UIStringsScript.st_text("ST_PostMatch", key, "")


## Authored contract outcome row: PostMatch.Contract.<order>.<Result>. A
## first-class Cleanout (and free play) never earns campaign credit, so it must
## not display a hosting-contract success/failure row.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _post_match_contract_line(won: bool) -> String:
	if not GameState.run_credits_contract():
		return ""
	var order: int = int(GameState.active_contract_order)
	if order <= 0:
		return ""
	var key: String = "PostMatch.Contract.%d.%s" % [order, "Success" if won else "Failure"]
	var row: String = UIStringsScript.st_text("ST_PostMatch", key, "")
	if row == "":
		return ""
	var head: String = UIStringsScript.st_text("ST_PostMatch", "PostMatch.Contract", "Contract")
	return "%s: %s" % [head, row]


## Steam: BPUI_ThiefVisionIndicator (extracted/json/UI/HUD/BPUI_ThiefVisionIndicator.json);
## SpawnThiefVisionIndicator (TAT.hpp:8890) — vignette shader port-side
func set_thief_vision(enabled: bool) -> void:
	if thief_vision_overlay != null:
		thief_vision_overlay.visible = enabled
	# The authored thief-vision highlight (thief_character._update_thief_vision ->
	# loot_item.set_xray_highlight) re-shows the port-invented world Label3D:
	# `label.visible = on or is_quest_item`. Re-hide it after the blueprint
	# toggle settles (deferred so it runs after every _process), so the authored
	# toast stays the only pickup text (audit-c4 5d).
	if enabled != _thief_vision_was_on:
		_thief_vision_was_on = enabled
		call_deferred("_hide_all_loot_labels")


## Last seconds of the authored 10 s bleed-out that Steam labels
## `Time Until Respawn: 0:04..0:00` (KF053-KF055). The 10->5 bleed-out is
## unlabelled.
const RESPAWN_DISPLAY_MAX_S: float = 5.0


## Steam: BPUI_RespawnTimer (extracted/json/UI/Respawn/BPUI_RespawnTimer.json); ST_HUD RespawnTimer
## (extracted/json/StringTables/ST_HUD.json)
func set_downed_display(active: bool, seconds: float) -> void:
	if downed_lbl == null:
		return
	# H-M21 (KF053-KF055): the authored 10 s bleed-out is not the respawn
	# countdown. Steam shows the readout only for the final 5 s (0:04..0:00);
	# during 10->5 the label is hidden rather than frozen at 0:04.
	var show: bool = active and seconds <= RESPAWN_DISPLAY_MAX_S + 0.001
	downed_lbl.visible = show
	if show:
		# #45: the KO toasts stack above this readout when built later; the
		# countdown must stay readable (A2: clipped behind toast).
		downed_lbl.move_to_front()
		# 5.0/4.0 -> 0:04, 3.0 -> 0:03, 0.0 -> 0:00 (the exact Steam window).
		var shown: int = mini(maxi(int(ceil(seconds)), 0), 4)
		downed_lbl.text = UIStringsScript.st_template(
			"ST_HUD",
			"RespawnTimer",
			"Time Until Respawn: {Time}",
			{ "Time": "0:%02d" % shown },
		)


## Per-frame respawn readout, split out of `_process` so a process-level test
## can drive the suppression that H-M21 got wrong. Visibility is owned by
## `set_downed_display` (hidden above 5 s), not by `_respawn_open`: the prompt
## and the 0:04..0:00 readout are shown together.
## Port-only: per-frame HUD update glue (widget anchors cited at public seams/builders)
func _update_downed_readout(p: Node) -> void:
	if p == null or downed_lbl == null:
		return
	if not p.has_method("downed_remaining"):
		return
	set_downed_display(p.get("is_downed") == true, float(p.call("downed_remaining")))


## Steam knockout loop (SF-01, #333) / D11: the `☠ xN` counter is retired.
## Shipped presentation is one compass skull POI marker per death
## (BP_KOIndicator with distance labels), painted by _update_compass_pois
## from GameState.knockout_positions. Kept as a no-visual seam for callers.
## Port-only: retired no-visual compat seam (shipped form is BP_KOIndicator POI)
func set_knockout_count(_count: int) -> void:
	if skull_lbl != null:
		skull_lbl.visible = false
		skull_lbl.text = ""


## Port-only: retired no-visual compat seam
func set_knockout_positions(_positions: Array) -> void:
	if skull_lbl != null:
		skull_lbl.visible = false
		skull_lbl.text = ""


## Port-only: retired no-visual compat seam
func knockout_skull_text() -> String:
	return ""


## Visible KO compass POI labels (`☠ <distance>m`), one per recorded death.
## Steam: BP_KOIndicator (extracted/json/Gameplay/Compass/BP_KOIndicator.json); UTATCompassPOIWidget
## (TAT.hpp:9127)
func knockout_poi_texts() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for lbl: Label in _compass_ko_pool:
		if lbl != null and lbl.visible:
			out.append(lbl.text)
	return out


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _knockout_death_positions() -> Array:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs == null:
		return []
	var v: Variant = gs.get("knockout_positions")
	return (v as Array).duplicate() if v is Array else []


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _get_compass_ko_node(idx: int) -> Label:
	while _compass_ko_pool.size() <= idx:
		var lbl: Label = Label.new()
		lbl.name = "CompassKnockoutPoi"
		lbl.custom_minimum_size = Vector2(56, 20)
		lbl.size = Vector2(56, 20)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.95, 0.95))
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 1)
		if skull_lbl != null and skull_lbl.has_theme_font_override("font"):
			lbl.add_theme_font_override("font", skull_lbl.get_theme_font("font"))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_compass_poi_layer.add_child(lbl)
		_compass_ko_pool.append(lbl)
	return _compass_ko_pool[idx]


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _respawn_hold_prompt_text() -> String:
	var hold_respawn: String = UIStringsScript.st_template(
		"ST_HUD",
		"Interact.HoldAction",
		"[Hold] {action}",
		{ "action": UIStringsScript.loc("Respawn") },
	).to_upper()
	return InputGlyphs.prompt("interact", hold_respawn)


## Steam knockout loop (SF-01, #333): `[F]/[X] [HOLD] RESPAWN` via
## `InputGlyphs.prompt("interact", ...)` + `ST_HUD.Interact.HoldAction` +
## authored `Respawn` (KF055), or the blocked variant with authored
## `An enemy exists within the safe room, wait for them to disperse` (KF068).
## Steam: BPUI_RespawnTimer (extracted/json/UI/Respawn/BPUI_RespawnTimer.json)
func set_respawn_prompt(visible: bool, blocked: bool = false) -> void:
	_respawn_open = visible
	if respawn_lbl != null:
		respawn_lbl.visible = visible
		if visible:
			respawn_lbl.text = _respawn_hold_prompt_text()
	if respawn_block_lbl != null:
		respawn_block_lbl.visible = visible and blocked
		if visible and blocked:
			respawn_block_lbl.text = UIStringsScript.loc("An enemy exists within the safe room, wait for them to disperse")


## Headless/test seam: whether the hold-to-respawn window is currently open.
## Steam: BPUI_RespawnTimer (extracted/json/UI/Respawn/BPUI_RespawnTimer.json)
func is_respawn_window_open() -> bool:
	return _respawn_open


## Steam: BPUI_RespawnTimer (extracted/json/UI/Respawn/BPUI_RespawnTimer.json); ST_HUD
## Interact.HoldAction
func respawn_prompt_text() -> String:
	var out: String = ""
	if respawn_lbl != null and respawn_lbl.visible:
		out += respawn_lbl.text
	if respawn_block_lbl != null and respawn_block_lbl.visible:
		out += "|" + respawn_block_lbl.text
	return out


## Port-only: line shape PORT COPY, no authored row (rides BPUI_ToastWidget)
func show_clue_toast(title: String, _body: String = "") -> void:
	if clue_toast_lbl == null:
		return
	# H-H15: the toast carries the title + a READ hint only; the full text
	# lives in the parchment reader (show_clue_reader). The 110-char snippet
	# is retired so long clues are never truncated in the HUD.
	var hint: String = UIStringsScript.st_upper("ST_Interactables", "PromptRead", "Read")
	clue_toast_lbl.text = UIStringsScript.loc("CLUE — %s: %s") % [title, hint] ## PORT COPY (no authored row)
	_arm_clue_toast_hide()


## H-H15: shared cancellable toast hide. Every toast arms its own token; a
## stale timer (second clue inside the 5.5 s window) finds a newer token and
## stands down instead of hiding the fresh toast early. The is_inside_tree
## re-check keeps a teardown-time fire from touching a dead tree.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _arm_clue_toast_hide() -> void:
	clue_toast_lbl.visible = true
	_clue_toast_token += 1
	var token: int = _clue_toast_token
	if not is_inside_tree():
		return
	# A4-06: a lambda's first statement reads captured self's token, which is
	# itself the freed access when the mission scene (and this HUD) is freed
	# inside the 5.5 s window — SceneTreeTimer outlives the scene. Route the
	# fire through a WeakRef-bound method instead (hud.gd:1740 pattern): a
	# freed HUD resolves to null and the hide stands down silently.
	var hud_ref: WeakRef = weakref(self)
	get_tree().create_timer(5.5).timeout.connect(func() -> void:
		var hud: Variant = hud_ref.get_ref()
		if hud == null or not is_instance_valid(hud):
			return
		(hud as Node).call("_hide_clue_toast_if_current", token)
	)


## Hides a stale toast only when its token is still the latest arm.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _hide_clue_toast_if_current(token: int) -> void:
	if token != _clue_toast_token:
		return
	if clue_toast_lbl != null and is_instance_valid(clue_toast_lbl):
		clue_toast_lbl.visible = false


## Port-only: documented no-op legacy seam, zero readers
func set_lockpick_progress(_active: bool, _progress: float, _lock_level: int) -> void:
	# P2-2: the LockpickDialDraw minigame is the live UI; legacy lockpick_bar
	# removed (zero callers/readers in game/src or game/tests).
	pass


## Steam: BPUI_SoundWave (extracted/json/UI/HUD/BPUI_SoundWave.json) — getter over port energy state
func get_soundwave_intensity() -> float:
	return _soundwave_energy


## M4 Contract: Start the circular/arc lockpicking timing minigame driven by
## DA_LockpickMinigameVariations.
## Alias kept for the LockpickWheel/LockpickArc node names referenced by the
## live-E2E parity capture (S15b circular_lockpick_minigame_ui).
## Steam: BPUI_LockpickMinigame (extracted/json/UI/Lockpick/BPUI_LockpickMinigame.json);
## UTATLockpickMinigameWidget StartMinigame (TAT.hpp:10728)
func open_lockpick_minigame(lock_level: int, target_label: String, on_complete: Callable) -> void:
	start_lockpick_minigame(lock_level, target_label, on_complete)


## Steam: BPUI_LockpickMinigame (extracted/json/UI/Lockpick/BPUI_LockpickMinigame.json);
## DA_LockpickMinigameVariations
## (extracted/json/Gameplay/Interactables/Locks/DA_LockpickMinigameVariations.json)
func start_lockpick_minigame(lock_level: int, target_label: String, on_complete: Callable) -> void:
	if _lockpick_active:
		return
	_lockpick_level = clampi(lock_level, 0, 5)
	_lockpick_callback = on_complete
	_lockpick_tracks = _pick_lockpick_tracks(_lockpick_level)
	_lockpick_track_idx = 0
	_lockpick_cursor_t = 0.0
	_lockpick_jam_timer = 0.0
	_lockpick_active = true
	_init_lockpick_track(0)
	if _lockpick_title_lbl != null:
		var lbl: String = target_label.strip_edges()
		_lockpick_title_lbl.text = (lbl.to_upper() if lbl != "" else UIStringsScript.st_upper("ST_Lockpicking", "LockPicking.Lock.NoKeyLock", "Lock")) + UIStringsScript.loc(" — LV %d") % _lockpick_level  # Wave2 Lane E D8: LV 0 stays LV 0
	if _lockpick_root != null:
		_lockpick_root.visible = true
	_lockpick_prev_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var p: Node = _get_player()
	if p != null and p.has_method("set_lockpicking_active"):
		p.call("set_lockpicking_active", true)
	if DisplayServer.get_name() == "headless" and Engine.has_meta("tat2_headless_lockpick_bypass"):
		_headless_auto_resolve_lockpick()


## A2-I02 audit surface: how many times the explicit headless test bypass
## fired process-wide. The fail-closed default never increments it.
## Port-only: counted test-bypass surface
static func headless_lockpick_bypass_total() -> int:
	return _headless_lockpick_bypass_count


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _headless_auto_resolve_lockpick() -> void:
	# A2-I02: the ONLY headless unlock path left. Suites opt in explicitly
	# (never silently) via the tat2_headless_lockpick_bypass Engine meta,
	# mirroring the swinging_door/loot_container counted bypass: the call is
	# counted and printed exactly once per use.
	if not is_inside_tree():
		return
	_headless_lockpick_bypass_count += 1
	print("[hud] A2-I02 explicit headless lockpick bypass #%d (counted test opt-in; authored pick owed)" % _headless_lockpick_bypass_count)
	await get_tree().create_timer(0.5).timeout
	if _lockpick_active:
		_finish_lockpick(true)


## Steam: BPUI_LockpickMinigame (extracted/json/UI/Lockpick/BPUI_LockpickMinigame.json)
func is_lockpicking() -> bool:
	return _lockpick_active


## M4 Contract: Mission Start Letter overlay (T_Paper01 + [SPACE] CONTINUE).
## Alias kept for the Map Table look-at card name used by the Den diegetic
## flow and the live-E2E parity capture (S03 map_table_look_at_card).
## Port-only: composite card; no BPUI_*LookAt/MapTable file exists (nearest
## BP_CityMap/BPUI_MapPreview differ)
func set_map_table_card(card: Dictionary) -> void:
	set_den_lookat_card(card)


## Port-only: composite screen; no BPUI_*Letter/Briefing screen (only T_Paper01 texture + ST_Screens
## Screen.Continue)
func show_mission_letter(title: String, intro_text: String) -> void:
	if _letter_root == null:
		return
	var was_open: bool = _letter_open
	_letter_open = true
	_letter_prev_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var header: String = title.strip_edges()
	var body_text: String = intro_text.strip_edges()
	# An authored briefing (KF13) carries its own salutation as line 1, so the
	# caller passes an empty title and the whole letter is laid out as one block.
	var own_salutation: bool = header == ""
	if _letter_title_lbl != null:
		_letter_title_lbl.visible = not own_salutation
		_letter_title_lbl.text = header if not own_salutation else ""
	if _letter_body_lbl != null:
		_letter_body_scroll = 0.0
		var base_top: float = 30.0 if header != "" else 0.0
		_letter_body_base_top = base_top
		if own_salutation:
			var lines: PackedStringArray = format_briefing_layout(body_text)
			if lines.size() > 0:
				body_text = "\n".join(lines)
			_letter_body_lbl.position = Vector2.ZERO
			_letter_body_lbl.size = Vector2(
				BRIEFING_TEXT_WIDTH,
				_letter_body_visible_height(0.0),
			)
			_letter_body_lbl.custom_minimum_size = _letter_body_lbl.size
		else:
			_letter_body_lbl.position = Vector2(0.0, 30.0)
			_letter_body_lbl.size = Vector2(
				BRIEFING_TEXT_WIDTH,
				_letter_body_visible_height(30.0),
			)
			_letter_body_lbl.custom_minimum_size = _letter_body_lbl.size
		_letter_body_lbl.text = body_text
		_fit_letter_to_viewport()
	if not was_open:
		_set_letter_hud_hidden(true)
	_letter_root.visible = true


## M3 #82: height available to the body label (before scrolling) inside the
## currently fitted paper box.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _letter_body_visible_height(body_top: float) -> float:
	var paper_h: float = BRIEFING_PAPER_SIZE.y
	if _letter_paper_box != null and _letter_paper_box.size.y > 1.0:
		paper_h = _letter_paper_box.size.y
	return maxf(paper_h - BRIEFING_TEXT_ORIGIN.y - body_top - 26.0, 20.0)


## M3 #82: cap the paper box to the live viewport (leaving room for the
## CONTINUE row), then grow/shift the body label so every authored line is
## reachable by scrolling instead of being cut mid-sentence at the paper's
## bottom edge (04:40-04:55). Re-run on every open; the box never exceeds
## the window.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _fit_letter_to_viewport() -> void:
	if _letter_root == null or not is_inside_tree():
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var max_h: float = maxf(vp.y - 96.0, 120.0)
	var fitted_h: float = minf(BRIEFING_PAPER_SIZE.y, max_h)
	if _letter_paper_box != null:
		_letter_paper_box.custom_minimum_size = Vector2(BRIEFING_PAPER_SIZE.x, fitted_h)
		_letter_paper_box.size = Vector2(BRIEFING_PAPER_SIZE.x, fitted_h)
	if _letter_body_lbl != null:
		var view_h: float = _letter_body_visible_height(_letter_body_base_top)
		var total_h: float = _letter_body_total_height()
		_letter_body_lbl.size = Vector2(BRIEFING_TEXT_WIDTH, maxf(total_h, view_h))
		_letter_body_lbl.custom_minimum_size = _letter_body_lbl.size
		_letter_body_scroll = clampf(
			_letter_body_scroll, 0.0, maxf(total_h - view_h, 0.0)
		)
		_letter_body_lbl.position.y = _letter_body_base_top - _letter_body_scroll
		# Hide body text beyond the paper's bottom edge (clip at paper box).
		_letter_body_lbl.clip_text = true
	_update_letter_scrollbar()


## Port-only: per-frame HUD update glue (widget anchors cited at public seams/builders)
func _update_letter_scrollbar() -> void:
	if _letter_scrollbar == null or _letter_body_lbl == null:
		return
	var view_h: float = _letter_body_visible_height(_letter_body_base_top)
	var total_h: float = _letter_body_total_height()
	var track_h: float = BRIEFING_SCROLLBAR_HEIGHT - 46.0
	# KF13 always draws the scrollbar chrome; when all content fits the thumb
	# spans the full track and nothing can scroll (P5.37 pins this).
	_letter_scrollbar.visible = true
	if total_h <= view_h + 0.5 or total_h <= 0.0:
		_letter_scrollbar.size.y = track_h
		_letter_scrollbar.position.y = BRIEFING_SCROLLBAR_TOP + 18.0
		return
	var frac: float = clampf(view_h / total_h, 0.1, 1.0)
	var thumb_h: float = maxf(track_h * frac, 12.0)
	_letter_scrollbar.size.y = thumb_h
	var max_scroll: float = maxf(total_h - view_h, 0.0)
	var scroll_frac: float = 0.0 if max_scroll <= 0.0 else clampf(
		_letter_body_scroll / max_scroll,
		0.0,
		1.0,
	)
	_letter_scrollbar.position.y = BRIEFING_SCROLLBAR_TOP + 18.0 + (track_h - thumb_h) * scroll_frac


## KF13 layout: wrap the authored letter at the measured parchment text width
## with the authored typewriter face. TextServer (not Label.get_line_count,
## which needs a draw pass) is the source of truth so a headless test can pin
## the reference's 11-line layout.
## Port-only: TextServer wrap layout (no shipped briefing widget)
func format_briefing_layout(text: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var body: String = text.replace("\r\n", "\n").replace("\r", "\n").strip_edges()
	if body == "":
		return out
	if _typewriter == null:
		return body.split("\n")
	var ts: TextServer = TextServerManager.get_primary_interface()
	var rid: RID = ts.create_shaped_text()
	ts.shaped_text_add_string(rid, body, _typewriter.get_rids(), BRIEFING_FONT_SIZE)
	var breaks: PackedInt32Array = ts.shaped_text_get_line_breaks(
		rid, BRIEFING_TEXT_WIDTH, 0, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	)
	for i: int in range(0, breaks.size() - 1, 2):
		out.append(body.substr(breaks[i], breaks[i + 1] - breaks[i]).strip_edges())
	ts.free_rid(rid)
	return out


## Hide every HUD sibling while the letter is open (KF13 has no gameplay HUD
## behind the parchment) and restore the exact prior visibility on close.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _set_letter_hud_hidden(hide_rest: bool) -> void:
	if _root == null:
		return
	if hide_rest:
		_letter_hud_visibility.clear()
		for ch: Node in _root.get_children():
			if ch == _letter_root or not (ch is CanvasItem):
				continue
			var item: CanvasItem = ch as CanvasItem
			_letter_hud_visibility[item] = item.visible
			item.visible = false
	else:
		for item_v: Variant in _letter_hud_visibility.keys():
			if item_v is CanvasItem and is_instance_valid(item_v):
				(item_v as CanvasItem).visible = bool(_letter_hud_visibility[item_v])
		_letter_hud_visibility.clear()


## Port-only: composite screen state (see show_mission_letter)
func is_mission_letter_open() -> bool:
	return _letter_open


## W1S: register/clear the NPC conversation modal. The dialogue node calls this
## on open/close; null clears. Kept as a reference (not a bool) so a stale
## freed dialogue can never keep the HUD thinking a modal is open.
## Steam: BPUI_NPCClueDialogue (extracted/json/UI/Clues/BPUI_NPCClueDialogue.json) — registration
## glue port-side
func set_npc_dialogue(node: Node) -> void:
	if node == null and _npc_dialogue != null:
		_npc_dialogue_closed_frame = Engine.get_process_frames()
	_npc_dialogue = node


## Steam: BPUI_NPCClueDialogue (extracted/json/UI/Clues/BPUI_NPCClueDialogue.json)
func is_npc_dialogue_open() -> bool:
	if _npc_dialogue == null or not is_instance_valid(_npc_dialogue):
		return false
	if not _npc_dialogue.has_method("is_open"):
		return false
	return bool(_npc_dialogue.call("is_open"))


## M4 Contract: Render Thieves' Den diegetic Map Table / Telescope look-at card.
## Port-only: composite Den card (no shipped BPUI_*LookAt equivalent)
func set_den_lookat_card(card: Dictionary) -> void:
	if _den_card_panel == null or _den_card_lines_box == null:
		return
	_den_lookat_card = card
	var show_card: bool = card.get("visible", false) == true
	_den_card_panel.visible = show_card
	_den_bottom_hints.clear()
	if not show_card:
		return
	var title_txt: String = str(card.get("title", "")).strip_edges()
	if _den_card_title_lbl != null:
		_den_card_title_lbl.text = title_txt.to_upper()
		_den_card_title_lbl.visible = title_txt != ""
	for c: Node in _den_card_lines_box.get_children():
		c.queue_free()
	var lines_v: Variant = card.get("lines", null)
	if lines_v is Array and not (lines_v as Array).is_empty():
		for item_v: Variant in (lines_v as Array):
			if item_v is Dictionary:
				var ld: Dictionary = item_v as Dictionary
				_add_den_card_row(
					str(ld.get("key", "")),
					str(ld.get("label", "")),
					str(ld.get("value", "")),
				)
			else:
				_add_den_card_row("", str(item_v), "")
	else:
		if card.has("difficulty"):
			_add_den_card_row(
				"H",
				UIStringsScript.st_text("ST_ThievesDen", "CityMap.DifficultyHeader", "Difficulty:"),
				str(card.get("difficulty", "Novice")),
			)
		if card.has("mode"):
			_add_den_card_row(
				"R",
				UIStringsScript.st_text("ST_ThievesDen", "CityMap.GameModeHeader", "Mode:"),
				str(card.get("mode", "Solo")),
			)
		if card.has("prompt"):
			_add_den_card_row(
				"F",
				str(card.get("prompt", UIStringsScript.st_text("ST_ThievesDen", "CityMap.JoinLobby", "Prepare for Mission"))),
				"",
			)
	var bh_v: Variant = card.get("bottom_hints", null)
	if bh_v is Array:
		_den_bottom_hints = _translated_den_hints(bh_v as Array)
	_refresh_den_glyphs()


## Lane C3: Den card keycap for a raw mission hint key. "F" (prepare/ponder)
## is the authored interact action, so it follows the live device ([F]/[X]);
## "H"/"R" are hub-keyboard shortcuts with no authored pad binding
## (STILL_UNVERIFIED #338) and keep their letter badges.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _den_hint_key_glyph(raw_key: String) -> String:
	if raw_key == "F":
		var b: String = InputGlyphs.bracket("interact")
		return b if b != "" else raw_key
	return raw_key


## Rebuilds _den_bottom_hints from raw mission hint dicts with live glyphs.
## The raw card in _den_lookat_card is never mutated, so a device swap can
## re-translate losslessly.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _translated_den_hints(raw: Array) -> Array:
	var out: Array = []
	for hv: Variant in raw:
		if hv is Dictionary:
			var hd: Dictionary = (hv as Dictionary).duplicate()
			hd["key"] = _den_hint_key_glyph(str(hd.get("key", "")))
			out.append(hd)
	return out


## Lane C3: refreshes the Den card's device-dependent glyphs (pad badge +
## translated hint keys) from the raw cached card.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _refresh_den_glyphs() -> void:
	var show_badge: bool = InputGlyphs.current_device() == InputGlyphs.DEVICE_PAD
	if _den_device_icon != null:
		var tex: Texture2D = InputGlyphs.icon_texture("interact") if show_badge else null
		_den_device_icon.texture = tex
		_den_device_icon.visible = show_badge and tex != null
	# INF-M06: the card's keycaps are built once in set_den_lookat_card, so a
	# device swap must rebuild them from the raw cached card as well as the
	# bottom hints.
	_rebuild_den_card_rows()
	var raw_bh: Variant = _den_lookat_card.get("bottom_hints", null)
	if raw_bh is Array:
		_den_bottom_hints = _translated_den_hints(raw_bh as Array)


## Rebuilds _den_card_lines_box from the raw cached card so key["F"] re-renders
## as [F]/[X] on a device change. The raw card is never mutated.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _rebuild_den_card_rows() -> void:
	if _den_card_lines_box == null or _den_lookat_card.is_empty():
		return
	for c: Node in _den_card_lines_box.get_children():
		_den_card_lines_box.remove_child(c)
		c.queue_free()
	var lines_v: Variant = _den_lookat_card.get("lines", null)
	if lines_v is Array and not (lines_v as Array).is_empty():
		for item_v: Variant in (lines_v as Array):
			if item_v is Dictionary:
				var ld: Dictionary = item_v as Dictionary
				_add_den_card_row(
					str(ld.get("key", "")),
					str(ld.get("label", "")),
					str(ld.get("value", "")),
				)
			else:
				_add_den_card_row("", str(item_v), "")
	else:
		if _den_lookat_card.has("difficulty"):
			_add_den_card_row(
				"H",
				UIStringsScript.st_text("ST_ThievesDen", "CityMap.DifficultyHeader", "Difficulty:"),
				str(_den_lookat_card.get("difficulty", "Novice")),
			)
		if _den_lookat_card.has("mode"):
			_add_den_card_row(
				"R",
				UIStringsScript.st_text("ST_ThievesDen", "CityMap.GameModeHeader", "Mode:"),
				str(_den_lookat_card.get("mode", "Solo")),
			)
		if _den_lookat_card.has("prompt"):
			_add_den_card_row(
				"F",
				str(_den_lookat_card.get("prompt", UIStringsScript.st_text("ST_ThievesDen", "CityMap.JoinLobby", "Prepare for Mission"))),
				"",
			)


## Steam: BPUI_MapTool_HUDWidget (extracted/json/UI/MapTool/BPUI_MapTool_HUDWidget.json);
## UTATWorldMapWidget (TAT.hpp:14280); DA_MapActorSprites
## (extracted/json/Gameplay/WorldMap/DA_MapActorSprites.json) — drawing port-procedural (T09-08)
func toggle_map_overlay() -> void:
	if _map_root == null:
		return
	if (not _map_open
			and (get_tree().paused or _lockpick_active or _letter_open or is_clue_reader_open() or is_npc_dialogue_open())):
		return
	_map_open = not _map_open
	_map_root.visible = _map_open
	if _map_open:
		_map_prev_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_refresh_tactical_map()
		if _map_overlay != null and _map_overlay.has_method("open_overlay"):
			_map_overlay.call("open_overlay", self)
			_map_overlay.call("refresh")
	else:
		if _map_overlay != null and _map_overlay.has_method("close_overlay"):
			_map_overlay.call("close_overlay")
		Input.mouse_mode = _map_prev_mouse


## Lane C2 (#336): the parchment overlay closes itself on TAB/ESC/pad-B and
## emits `closed`; mirror the state onto the legacy members (suite 108/112).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_map_overlay_closed() -> void:
	if not _map_open:
		return
	_map_open = false
	if _map_root != null:
		_map_root.visible = false
	Input.mouse_mode = _map_prev_mouse


## Lane C2 (#336): parchment clue reader overlay (clue_reader_ui.gd).
## Steam: BPUI_HUD (extracted/json/UI/HUD/BPUI_HUD.json); ATATHUD (TAT.hpp:5134) — builder glue
## port-side
func _build_clue_reader(root: Control) -> void:
	_clue_reader = ClueReaderScript.new()
	_clue_reader.name = "ClueReaderOverlay"
	root.add_child(_clue_reader)
	if _clue_reader.has_method("set_owner_hud"):
		_clue_reader.call("set_owner_hud", self)


## Steam: BPUI_ReadableClue_Simple (extracted/json/UI/Clues/BPUI_ReadableClue_Simple.json) —
## delegation to clue_reader_ui.gd
func show_clue_reader(title: String, body: String) -> void:
	if _clue_reader != null and _clue_reader.has_method("open_reader"):
		_clue_reader.call("open_reader", self, title, body)


## Steam: BPUI_ReadableClue_Simple (extracted/json/UI/Clues/BPUI_ReadableClue_Simple.json)
func close_clue_reader() -> void:
	if _clue_reader != null and _clue_reader.has_method("close_reader"):
		_clue_reader.call("close_reader")


## Steam: BPUI_ReadableClue_Simple (extracted/json/UI/Clues/BPUI_ReadableClue_Simple.json)
func is_clue_reader_open() -> bool:
	if _clue_reader != null and _clue_reader.has_method("is_open"):
		return bool(_clue_reader.call("is_open"))
	return false


## Steam: BPUI_MapTool_HUDWidget (extracted/json/UI/MapTool/BPUI_MapTool_HUDWidget.json)
func is_map_open() -> bool:
	return _map_open


## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json);
## DA_TATRadialSettings (extracted/json/UI/Radial/DA_TATRadialSettings.json) — delegation to
## ping_radial_ui.gd
func open_ping_radial() -> void:
	if (_ping_root == null
			or get_tree().paused
			or _lockpick_active
			or _letter_open
			or _map_open
			or is_npc_dialogue_open()):
		return
	if AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.play_ui("open")
	_ping_open = true
	_ping_selected = 0
	_ping_prev_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _ping_radial != null:
		_ping_radial.selected_idx = _ping_selected
		_ping_radial.queue_redraw()
	_refresh_ping_center()
	_ping_root.visible = true


## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
func close_ping_radial(commit: bool = true) -> void:
	if not _ping_open:
		return
	_ping_open = false
	if _ping_root != null:
		_ping_root.visible = false
	Input.mouse_mode = _ping_prev_mouse
	if commit:
		_commit_radial_ping(_ping_selected)


## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
func is_ping_radial_open() -> bool:
	return _ping_open


## Lane C3: center echo of the live ping selection (KF040).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _refresh_ping_center() -> void:
	if _ping_center_lbl != null:
		_ping_center_lbl.text = ping_label_text(_ping_selected)


## Lane C3: right-stick sector selection while the wheel is open.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _tick_ping_stick() -> void:
	if not _ping_open:
		return
	var raw := Vector2(
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y),
	)
	# T09-05: authored retraction deadzone (DA_TATRadialSettings,
	# 0.25): retracting the stick into it deselects (no-select), so a
	# release-commit places no ping.
	if PingRadialDraw.is_retracted(raw.length()):
		if _ping_selected != -1:
			_ping_selected = -1
			if _ping_radial != null:
				_ping_radial.selected_idx = _ping_selected
				_ping_radial.queue_redraw()
			_refresh_ping_center()
		return
	var next: int = PingRadialDraw.sector_for_angle(rad_to_deg(atan2(raw.y, raw.x)))
	if next != _ping_selected:
		_ping_selected = next
		if _ping_radial != null:
			_ping_radial.selected_idx = _ping_selected
			_ping_radial.queue_redraw()
		_refresh_ping_center()


## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json);
## BPUI_PingSystemRadial_Ping (extracted/json/UI/PingSystem/BPUI_PingSystemRadial_Ping.json)
func get_active_pings() -> Array[Dictionary]:
	return _active_pings


# =============================================================================
# Input Handling
# =============================================================================


## Port-only: Godot lifecycle/draw glue (BPUI_HUD root: extracted/json/UI/HUD/BPUI_HUD.json)
func _input(event: InputEvent) -> void:
	# M3 #82: mouse-wheel scrolls the open briefing letter (the key branch
	# below handles arrows/PageUp/PageDown).
	if _letter_open and event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if (mb.pressed
				and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN)):
			_letter_scroll_by(-1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0)
			_mark_input_handled()
			return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			if kev.keycode == KEY_F3 or kev.physical_keycode == KEY_F3:
				toggle_fps_overlay()
				_mark_input_handled()
				return
			# #379 (KF103): live spectate -- RIGHT/TAB next, LEFT previous,
			# ENTER/SPACE confirms through LOADING... into PostMatch.
			if _spectate_live:
				# C3-03 (UIH-03, A1 inert-consume): ESC/ui_cancel during live
				# spectate is consumed here (stamp + handled) and stays
				# spectating; the authored finish is Jump/Space/ENTER.
				if (kev.keycode == KEY_ESCAPE
						or kev.physical_keycode == KEY_ESCAPE
						or event.is_action_pressed("ui_cancel")):
					_pause_consumed_frame = Engine.get_process_frames()
					_mark_input_handled()
					return
				if kev.keycode == KEY_RIGHT or kev.keycode == KEY_TAB:
					cycle_spectate(1)
					_mark_input_handled()
					return
				if kev.keycode == KEY_LEFT:
					cycle_spectate(-1)
					_mark_input_handled()
					return
				if (kev.keycode == KEY_ENTER
						or kev.keycode == KEY_KP_ENTER
						or kev.keycode == KEY_SPACE):
					_advance_spectate_to_postmatch()
					_mark_input_handled()
					return
			# Mission Start Letter input
			if _letter_open:
				# M3 #82: scroll the briefing to the next/previous authored line
				# before SPACE/ENTER closes it; the final line must be
				# reachable at 720p without it being clipped at the paper edge.
				var scrolled: bool = false
				if (kev.keycode == KEY_DOWN
						or kev.keycode == KEY_KP_ADD
						or kev.keycode == KEY_PAGEDOWN):
					_letter_scroll_by(1.0)
					scrolled = true
				elif (kev.keycode == KEY_UP
						or kev.keycode == KEY_KP_SUBTRACT
						or kev.keycode == KEY_PAGEUP):
					_letter_scroll_by(-1.0)
					scrolled = true
				if scrolled:
					_mark_input_handled()
					return
				if (kev.keycode == KEY_SPACE
						or kev.keycode == KEY_ENTER
						or kev.keycode == KEY_ESCAPE
						or event.is_action_pressed("ui_cancel")):
					# M07 (#378): stamp before closing on ESC/ui_cancel — the same key
					# is the `pause` action, and `_process` would otherwise fall through
					# the now-closed letter and open the Pause Menu behind it (the
					# lockpick protocol below).
					if kev.keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"):
						_pause_consumed_frame = Engine.get_process_frames()
					_close_mission_letter()
					_mark_input_handled()
				return
			# Lockpicking minigame input
			if _lockpick_active:
				if kev.keycode == KEY_ESCAPE:
					# W9-P2 C1: ESC is the pick's CANCEL. Stamp the frame
					# before finishing so the `pause` action bound to the same
					# key cannot also open the pause menu in `_process`.
					_pause_consumed_frame = Engine.get_process_frames()
					_finish_lockpick(false)
					_mark_input_handled()
					return
				if kev.keycode == KEY_SPACE:
					_attempt_lockpick_strike()
					_mark_input_handled()
					return
			# Wave2 Lane E D3: stash confirm -- [F]/ENTER deposit, [ESC] cancels.
			if _stash_confirm_active:
				if kev.keycode == KEY_F or kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER:
					_resolve_stash_confirm(true)
					_mark_input_handled()
					return
				if kev.keycode == KEY_ESCAPE:
					_pause_consumed_frame = Engine.get_process_frames()
					_resolve_stash_confirm(false)
					_mark_input_handled()
					return
			# Map overlay close (the parchment overlay consumes its own keys
			# first; if it already handled this event, stay shut).
			if _map_open:
				if kev.keycode == KEY_TAB or kev.keycode == KEY_ESCAPE:
					var _vp_map: Viewport = get_viewport()
					if _vp_map != null and _vp_map.is_input_handled():
						return
					if _map_overlay != null and bool(_map_overlay.call("is_open")):
						_map_overlay.call("close_overlay")
					else:
						if kev.keycode == KEY_ESCAPE:
							_pause_consumed_frame = Engine.get_process_frames()
						toggle_map_overlay()
					_mark_input_handled()
					return
			# Ping radial number selection
			if _ping_open:
				if kev.keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"):
					# M07 (#378): stamp like the letter above so this ESC cannot also
					# open the Pause Menu in `_process`.
					_pause_consumed_frame = Engine.get_process_frames()
					close_ping_radial(false)
					_mark_input_handled()
					return
				if kev.keycode >= KEY_1 and kev.keycode <= KEY_3:
					_ping_selected = int(kev.keycode - KEY_1)
					close_ping_radial(true)
					_mark_input_handled()
					return
			# Map toggle via TAB or map_toggle action (skip when an overlay
			# already consumed this key, e.g. the parchment map self-close).
			if (GameState.state == "playing"
					and not get_tree().paused
					and not is_npc_dialogue_open()):
				var _vp_toggle: Viewport = get_viewport()
				if _vp_toggle != null and _vp_toggle.is_input_handled():
					return
				if ((InputMap.has_action("map_toggle") and event.is_action_pressed("map_toggle"))
						or kev.keycode == KEY_TAB):
					toggle_map_overlay()
					_mark_input_handled()
					return

	# CR457 #43: the touch Map button dispatches InputEventAction("map_toggle")
	# (mobile_touch_ui._dispatch_action), which never enters the InputEventKey
	# branch above -- accept it here with the same gameplay guards and mark
	# handled so the overlay cannot double-toggle on the same press.
	if event is InputEventAction and event.is_action_pressed("map_toggle"):
		if (GameState.state == "playing"
				and not get_tree().paused
				and not is_npc_dialogue_open()):
			var _vp_touch_map: Viewport = get_viewport()
			if _vp_touch_map != null and _vp_touch_map.is_input_handled():
				return
			if _map_overlay != null and bool(_map_overlay.call("is_open")):
				_map_overlay.call("close_overlay")
			else:
				toggle_map_overlay()
			_mark_input_handled()
			return

	# Sprint Wave-3 W3 (audit 02 P1): touch stash confirm. Mobile dispatches
	# InputEventAction("interact") with no keycode/joypad button; the branch
	# used to sit INSIDE the joypad block below (unreachable -- an
	# InputEventAction is never a joypad button). Hoisted above it.
	if _stash_confirm_active and event is InputEventAction and event.is_action_pressed("interact"):
		_resolve_stash_confirm(true)
		_mark_input_handled()
		return

	if event is InputEventJoypadButton:
		var jv: InputEventJoypadButton = event as InputEventJoypadButton
		# M07 (#378): pad [A] confirms / pad [B] cancels the Mission Start
		# Letter; [B] stamps the pause-consumed frame like lockpick ESC.
		if jv.pressed and _letter_open:
			if jv.button_index == JOY_BUTTON_A or jv.button_index == JOY_BUTTON_B:
				if jv.button_index == JOY_BUTTON_B:
					_pause_consumed_frame = Engine.get_process_frames()
				_close_mission_letter()
				_mark_input_handled()
				return
		# #379 (KF103): pad spectate -- RB next, LB previous, A confirms.
		if jv.pressed and _spectate_live:
			# C3-03 (A1): pad B during spectate is inert-consumed like KB ESC.
			if jv.button_index == JOY_BUTTON_B:
				_pause_consumed_frame = Engine.get_process_frames()
				_mark_input_handled()
				return
			if jv.button_index == JOY_BUTTON_RIGHT_SHOULDER:
				cycle_spectate(1)
				_mark_input_handled()
				return
			if jv.button_index == JOY_BUTTON_LEFT_SHOULDER:
				cycle_spectate(-1)
				_mark_input_handled()
				return
			if jv.button_index == JOY_BUTTON_A:
				_advance_spectate_to_postmatch()
				_mark_input_handled()
				return
		# Wave2 Lane E D3: stash confirm -- pad [X] deposits, pad [B] cancels.
		if jv.pressed and _stash_confirm_active:
			if jv.button_index == JOY_BUTTON_X:
				_resolve_stash_confirm(true)
				_mark_input_handled()
				return
			if jv.button_index == JOY_BUTTON_B:
				_pause_consumed_frame = Engine.get_process_frames()
				_resolve_stash_confirm(false)
				_mark_input_handled()
				return
		# Lane C2 (#336): pad [X] strikes, pad [B] cancels (always stamping
		# `_pause_consumed_frame` before `_finish_lockpick(false)`).
		if jv.pressed and _lockpick_active:
			if jv.button_index == JOY_BUTTON_X:
				_attempt_lockpick_strike()
				_mark_input_handled()
				return
			if jv.button_index == JOY_BUTTON_B:
				_pause_consumed_frame = Engine.get_process_frames()
				_finish_lockpick(false)
				_mark_input_handled()
				return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if _lockpick_active and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_attempt_lockpick_strike()
			_mark_input_handled()
			return
		if (GameState.state == "playing"
				and not get_tree().paused
				and not _lockpick_active
				and not _letter_open
				and not _map_open
				and not is_npc_dialogue_open()):
			var is_ping_btn: bool = mb.button_index == MOUSE_BUTTON_MIDDLE or (InputMap.has_action("ping_menu") and (event.is_action_pressed("ping_menu") or event.is_action_released("ping_menu")))
			if is_ping_btn:
				if mb.pressed:
					open_ping_radial()
				elif _ping_open:
					close_ping_radial(true)
				_mark_input_handled()
				return
		if _ping_open and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close_ping_radial(true)
			_mark_input_handled()
			return

	if event is InputEventMouseMotion and _ping_open:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var vp: Viewport = get_viewport()
		if vp != null:
			var center: Vector2 = vp.get_visible_rect().size * 0.5
			var rel: Vector2 = mm.position - center
			if rel.length() > 18.0:
				var next: int = PingRadialDraw.sector_for_angle(rad_to_deg(atan2(rel.y, rel.x)))
				if next != _ping_selected:
					_ping_selected = next
					if _ping_radial != null:
						_ping_radial.selected_idx = _ping_selected
						_ping_radial.queue_redraw()
					_refresh_ping_center()

	if event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event as InputEventJoypadButton
		if (InputMap.has_action("ping_menu")
				and (event.is_action_pressed("ping_menu") or event.is_action_released("ping_menu"))):
			if _ping_open:
				if event.is_action_released("ping_menu"):
					close_ping_radial(true)
					_mark_input_handled()
					return
			elif (jb.pressed
					and GameState.state == "playing"
					and not get_tree().paused
					and not _lockpick_active
					and not _letter_open
					and not _map_open
					and not is_npc_dialogue_open()):
				open_ping_radial()
				_mark_input_handled()
				return
		if _ping_open and jb.pressed and jb.button_index == JOY_BUTTON_A:
			# M07 (#378): pad [A] commits the highlighted sector.
			close_ping_radial(true)
			_mark_input_handled()
			return
		if (_ping_open
				and jb.pressed
				and (jb.button_index == JOY_BUTTON_B or (InputMap.has_action("crouch") and event.is_action_pressed("crouch")))):
			# [B] TO CANCEL (ST_GeneralUI.Prompt.ToCancel). M07 (#378): stamp
			# the frame so a B bound to ui_cancel/pause cannot also pause.
			_pause_consumed_frame = Engine.get_process_frames()
			close_ping_radial(false)
			_mark_input_handled()
			return


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _mark_input_handled() -> void:
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()


## Port-only: Godot lifecycle/draw glue (BPUI_HUD root: extracted/json/UI/HUD/BPUI_HUD.json)
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# C3-02: WM-close takes the same settle-as-capture path as the pause
		# menu's Quit To Desktop (STILL_UNVERIFIED, see _quit_to_desktop).
		_quit_to_desktop()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_set_paused(not get_tree().paused)
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		# B2-21: desktop focus loss releases every held action (a release
		# edge lost while unfocused froze sprint/crank/dodge mid-gesture).
		# Mobile additionally pauses, as before. No authored focus-loss
		# behaviour exists in the dumps (mobile-only pause was the shipped
		# shape); release-all is the minimal safe desktop leg.
		var ic: Node = get_node_or_null("/root/InputContext")
		if ic != null and ic.has_method("on_focus_lost"):
			ic.call("on_focus_lost")
		if MobileProfile.is_mobile() and GameState.state == "playing" and not get_tree().paused:
			_set_paused(true)


# =============================================================================
# Per-Frame Update
# =============================================================================


## M07 (#377): the Den-hub gate in ONE predicate. FTUE launches at contract
## order 0 with map_id "ftue" (main_menu._start_tutorial_mission) — a real
## mission map — so the order alone must not hide the hotbar, objectives or
## stealth gem there. Every hub-gated surface reads this.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _is_den_hub() -> bool:
	return GameState.active_contract_order <= 1 and str(GameState.active_map_id) != "ftue"


## Port-only: Godot lifecycle/draw glue (BPUI_HUD root: extracted/json/UI/HUD/BPUI_HUD.json)
func _process(delta: float) -> void:
	# INF-C01: a mission teardown can poison the shared theme fonts mid-session.
	# Heal before any label shapes text this frame.
	_heal_theme_fonts()
	# A5-16: keep the subtitle subscription live across AudioManager rebuilds.
	_bind_subtitle_signal()
	if fps_overlay_enabled:
		_fps_refresh += delta
		if _fps_refresh >= 0.25:
			_fps_refresh = 0.0
			_update_fps_overlay()

	if InputMap.has_action("pause") and Input.is_action_just_pressed("pause"):
		if Engine.get_process_frames() == _pause_consumed_frame:
			# The lockpick's own `_input` consumed this Escape (W9-P2 C1);
			# set_input_as_handled() does not clear the Input action state, so
			# the pause action is still "just pressed" this frame.
			pass
		elif FocusNavScript.escape_consumed_this_frame():
			# W10-A INV-1c.2/INV-1c.6: a PostMatchUI/ProgressionUI closed on this
			# Escape in its own `_unhandled_input` and stamped the shared
			# FocusNav frame hook. Same protocol as `_pause_consumed_frame`
			# above: skip exactly this frame so the pause menu cannot open
			# behind the screen and a later pause press still works (INV-1c.8).
			pass
		elif Engine.get_process_frames() == _npc_dialogue_closed_frame:
			# The dialogue consumed this Escape in its own _input.
			pass
		elif is_npc_dialogue_open():
			# Escape is the pause key: while a conversation is open it closes
			# the conversation instead of pausing the mission.
			_npc_dialogue.call("close")
		elif _letter_open:
			_close_mission_letter()
		elif is_clue_reader_open():
			close_clue_reader()
		elif _lockpick_active:
			_finish_lockpick(false)
		elif _map_open:
			toggle_map_overlay()
		elif _ping_open:
			close_ping_radial(false)
		elif _spectate_live:
			# C3-03 backup guard (A1): the pause poll never opens pause over
			# a live spectate strip, even if _input did not stamp this frame.
			pass
		else:
			_toggle_pause()

	if get_tree().paused:
		return

	# Tick active pings even when menu/playing.
	_tick_active_pings(delta)
	_tick_ping_stick()

	# Tick lockpicking minigame cursor.
	if _lockpick_active:
		_tick_lockpick(delta)

	if GameState.state != "playing":
		return

	var is_hub: bool = _is_den_hub()
	var p: Node3D = _get_player()

	_update_objectives_and_loot(is_hub)
	_update_phase_banner(is_hub)
	_update_key_row(is_hub)
	_update_stealth_ball_and_soundwaves(p, delta, is_hub)
	_update_portrait_plate()

	if p != null:
		var deg: float = fposmod(-p.rotation_degrees.y, 360.0)
		update_compass_heading(deg)

		_update_health_and_stamina(p, is_hub)
		_update_tool_hotbar_and_reticle(p, is_hub)

		if disguise_vignette != null:
			disguise_vignette.visible = p.get("disguise_active") == true
		if p.has_method("is_thief_vision_active"):
			set_thief_vision(p.call("is_thief_vision_active") == true)
		if p.has_method("downed_remaining") and downed_lbl != null:
			# H-M21: set_downed_display hides the readout above 5 s and shows
			# 0:04..0:00 while the respawn window is open.
			_update_downed_readout(p)
		if is_npc_dialogue_open():
			# The conversation panel owns the frame; no world prompt behind it.
			_set_prompt("")
			_set_secondary_prompt("")
		elif p.has_method("get_look_interact_prompt"):
			_set_prompt(str(p.call("get_look_interact_prompt")))
			if p.has_method("get_look_secondary_prompt"):
				_set_secondary_prompt(str(p.call("get_look_secondary_prompt")))
			else:
				_set_secondary_prompt("")

		_update_compass_pois(p)
		_update_guard_pips_and_offscreen(p, is_hub)
		_update_world_ping_markers(p)
		if _map_open:
			_refresh_tactical_map()


## Port-only: per-frame HUD update glue (widget anchors cited at public seams/builders)
func _update_objectives_and_loot(is_hub: bool) -> void:
	if _loot_lbl != null:
		_loot_lbl.visible = not is_hub
		var goal_v: Variant = GameState.get("loot_goal")
		var goal: int = int(goal_v) if (goal_v is int or goal_v is float) else 0
		if GameState.free_play or GameState.cleanout_run:
			# Reference Contract Inactive counter: just the take, no "/ £ goal".
			_loot_lbl.text = "(£) %d" % GameState.loot_value
		elif goal > 0:
			_loot_lbl.text = "(£) %d / £ %d" % [GameState.loot_value, goal]
		else:
			_loot_lbl.text = "(£) %d" % GameState.loot_value

	if obj_lbl == null:
		return
	# INF-C01 fd-null guard: a leaked HUD shaped after the theme font cache is
	# released would keep the dead face. Heal the shared faces and rebind the
	# label before shaping.
	_heal_theme_fonts()
	if not _font_is_usable(obj_lbl.get_theme_font("font"), _italic_fallback_expect):
		obj_lbl.add_theme_font_override("font", _live_font(_italic, _sans, _italic_fallback_expect))
	if is_hub:
		obj_lbl.text = ""
		return

	var objs_v: Variant = GameState.get("mission_objectives")
	# Free play: the reference prints the objective inline with its progress in
	# the same bracket ("Mission: Steal 4,000 in loot value[0/4,000]") and no
	# timer suffix or ❧ sub-line. Normal contracts keep the formatter below.
	if GameState.free_play or GameState.cleanout_run:
		var fp_label: String = UIStringsScript.loc_template(
			"Steal {Amount} in loot value",
			{ "Amount": GameState.format_thousands(maxi(GameState.loot_goal, 0)) },
		)
		var fp_cur: int = 0
		var fp_tgt: int = maxi(GameState.loot_goal, 0)
		if objs_v is Array:
			for o_v: Variant in (objs_v as Array):
				if o_v is Dictionary:
					var od: Dictionary = o_v as Dictionary
					if str(od.get("id", "")) == "cleanout_loot":
						fp_label = str(od.get("label", fp_label))
						fp_cur = int(od.get("current", 0))
						fp_tgt = int(od.get("target", fp_tgt))
						break
		obj_lbl.text = UIStringsScript.loc("%s: %s[%s/%s]") % [
			UIStringsScript.st_text("ST_PostMatch", "PostMatch.Mission", "Mission"),
			fp_label, GameState.format_thousands(fp_cur), GameState.format_thousands(fp_tgt)]
		return

	var timing: String = ""
	if GameState.phase == GameState.PHASE_ENDGAME:
		timing = "  (%s %s)" % [_endgame_escape_name(), phase_countdown_text()]
		obj_lbl.add_theme_color_override("font_color", ENDGAME_EXIT_RED)
	else:
		obj_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96, 0.94))
		if GameState.run_time_limit > 0.0:
			timing = "  (%s)" % phase_countdown_text()

	if objs_v is Array and not (objs_v as Array).is_empty():
		var objs: Array = objs_v as Array
		var done_cnt: int = 0
		var sub_lines: Array[String] = []
		for o_v: Variant in objs:
			if o_v is Dictionary:
				var od: Dictionary = o_v as Dictionary
				var done: bool = od.get("done", false) == true
				if done:
					done_cnt += 1
				var mark: String = "✓" if done else "❧"
				sub_lines.append("   %s %s" % [mark, str(od.get("label", UIStringsScript.loc("Objective")))]) ## PORT COPY fallback
		var hdr_title: String = str(contract_data.get("title", UIStringsScript.loc("Heist"))) ## PORT COPY fallback
		# M3 #81: keep a visible gap before the [done/total] counter and the
		# timing suffix even when one is empty (DEFECT: "Den[0/1] (119:22)").
		obj_lbl.text = UIStringsScript.loc("%s: %s [%d/%d]%s\n%s") % [
			UIStringsScript.st_text("ST_PostMatch", "PostMatch.Mission", "Mission"),
			hdr_title, done_cnt, objs.size(), timing, "\n".join(sub_lines)]
		return

	var title: String = str(contract_data.get("title", UIStringsScript.st_template("ST_Screens", "Screen.Contract.Number", "Contract #{number}", { "number": GameState.active_contract_order })))
	var item: String = str(contract_data.get("quest_item", UIStringsScript.loc("Objective"))) ## PORT COPY fallback
	var _loot_goal: int = maxi(GameState.loot_goal, 0)
	var _loot_status: String = "❧ %s  (£) %d / £ %d" % [
		item,
		GameState.loot_value,
		_loot_goal,
	] if _loot_goal > 0 else "❧ %s" % item
	var status: String = UIStringsScript.loc("Reach Escape Gate") if GameState.are_all_objectives_complete() else _loot_status ## PORT COPY (no authored row)
	obj_lbl.text = UIStringsScript.loc("%s: %s%s\n   %s") % [
		UIStringsScript.st_text(
			"ST_PostMatch",
			"PostMatch.Mission",
			"Mission",
		), title, timing, status]


## Lane B2 (#335, KF083): endgame exit readout name (`2ND FLOOR EXIT MM:SS`).
## DATA (Cycle-4 W-1, S-A6): the extracted escape markers carry positions,
## not route keys, so there is no authored marker->route-key join; the
## readout prefers the active (summoned, unexpired) gate -- including
## basement gates -- and falls back per map to authored ST_EscapeNames rows
## (extracted/json/StringTables/ST_EscapeNames.json:11-24 — GH.secondfloor
## "2nd Floor Exit" :24, GH.Basement :22, GH.FirstFloor :23, GH.ParadeSQ
## :21, OM.* :11-20; mirrored in the generated table). The marker->route-key
## census leg stays open (positions-only markers).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _endgame_escape_name() -> String:
	var mission: Node = get_tree().get_first_node_in_group("mission") if is_inside_tree() else null
	if mission != null and mission.has_method("active_escape_gate_name"):
		var live_key: String = str(mission.call("active_escape_gate_name"))
		if live_key != "":
			# Review R20: live route resolves through ST_EscapeNames + st_upper like the fallback
			# (localization + uppercase).
			var slash: int = live_key.find("/")
			if slash >= 0:
				return UIStringsScript.st_upper(
					"ST_EscapeNames",
					live_key.substr(0, slash),
					live_key.substr(slash + 1),
				)
			return UIStringsScript.st_upper("ST_EscapeNames", live_key, live_key)
	if str(GameState.active_map_id) == "old_manor":
		return UIStringsScript.st_upper(
			"ST_EscapeNames",
			"OM.Secondfloor.Stairwell",
			"Second Floor Stairwell",
		)
	return UIStringsScript.st_upper("ST_EscapeNames", "GH.secondfloor", "2nd Floor Exit")


## W7E: active-phase countdown in the authored MM:SS form (3300 s -> "55:00",
## 1200 s -> "20:00"). Empty when the active phase is unlimited/resolved.
## Steam: BPUI_MissionTimeRemaining (extracted/json/UI/HUD/BPUI_MissionTimeRemaining.json) — mm:ss
## formatting port-side
func phase_countdown_text() -> String:
	var limit: float = GameState.phase_time_limit()
	if limit <= 0.0:
		return ""
	var remain: float = maxf(0.0, GameState.phase_time_remaining())
	return "%02d:%02d" % [int(remain) / 60, int(remain) % 60]


## W7E: endgame door banner. Empty outside the endgame phase so the banner is
## never shown over the main window or the result screen.
## The old "THE MAGIC DOOR IS OPEN -- ... BEFORE IT COLLAPSES" wording was
## invented PORT COPY: no authored banner row exists (ST_Toasts carries only
## the MatchEnd_5m..2m threshold toasts). The banner therefore shows only
## the routed authored escape name (ST_EscapeNames via _endgame_escape_name)
## plus the MM:SS countdown.
## Steam: BPUI_EscapeRoute (extracted/json/UI/HUD/BPUI_EscapeRoute.json); BPUI_MissionTimeRemaining
## (extracted/json/UI/HUD/BPUI_MissionTimeRemaining.json)
func door_warning_text() -> String:
	if GameState.phase != GameState.PHASE_ENDGAME:
		return ""
	var countdown: String = phase_countdown_text()
	if countdown == "":
		return _endgame_escape_name()
	return "%s %s" % [_endgame_escape_name(), countdown]


## Port-only: per-frame HUD update glue (widget anchors cited at public seams/builders)
func _update_phase_banner(is_hub: bool) -> void:
	if door_lbl == null:
		return
	var show: bool = not is_hub and GameState.state == "playing" and GameState.phase == GameState.PHASE_ENDGAME
	door_lbl.visible = show
	if show:
		door_lbl.text = door_warning_text()


## Port-only: per-frame HUD update glue (widget anchors cited at public seams/builders)
func _update_stealth_ball_and_soundwaves(p: Node3D, delta: float, is_hub: bool) -> void:
	if _stealth_holder != null:
		_stealth_holder.visible = not is_hub
	if is_hub:
		return
	var target_vis: float = clampf(GameState.player_light_visibility, 0.0, 1.0)
	_vis_smooth = lerpf(_vis_smooth, target_vis, clampf(delta * 8.0, 0.0, 1.0))
	# UI3 directional warm sector: the player publishes the strongest nearby
	# light direction; convert it to the gem's canvas frame (+X right, +Y down,
	# +Z toward the camera) so the lit cap sits on the light's side.
	var view_dir: Vector3 = GEM_DEFAULT_DIR
	var strength: float = 0.0
	if p != null:
		var dir_v: Variant = p.get("light_sector_dir")
		var strength_v: Variant = p.get("light_sector_strength")
		var raw_strength: float = float(strength_v) if (strength_v is float or strength_v is int) else 0.0
		if dir_v is Vector3 and (dir_v as Vector3).length_squared() > 0.0001:
			var cam3d: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
			view_dir = light_gem_view_dir(dir_v as Vector3, cam3d)
			strength = clampf(raw_strength, 0.0, 1.0)
	apply_light_gem_state(_vis_smooth, view_dir, strength)
	if _soundwave_energy > 0.0:
		_soundwave_energy = maxf(0.0, _soundwave_energy - delta * 1.35)
		_soundwave_phase = fposmod(_soundwave_phase + delta * 2.2, 1.0)
	if _soundwaves_draw != null:
		_soundwaves_draw.energy = _soundwave_energy
		_soundwaves_draw.phase = _soundwave_phase
		_soundwaves_draw.queue_redraw()


## UI3: world "direction to the strongest light" -> the gem's canvas frame.
## Godot's camera looks down its local -Z, so a light on the viewer's side has
## +Z here. The result is a unit vector in (right, down, toward-camera) space.
## Port-only: PORT_APPROX fallback math (no shipped counterpart)
static func light_gem_view_dir(dir_world: Vector3, cam: Camera3D) -> Vector3:
	if dir_world.length_squared() < 0.000001:
		return GEM_DEFAULT_DIR
	if cam == null:
		return GEM_DEFAULT_DIR
	var d: Vector3 = dir_world.normalized()
	var b: Basis = cam.global_transform.basis.orthonormalized()
	var v: Vector3 = Vector3(d.dot(b.x), -d.dot(b.y), d.dot(b.z))
	if v.length_squared() < 0.000001:
		return GEM_DEFAULT_DIR
	return v.normalized()


## UI3: projected area of the lit cap for a given amount. The procedural
## shader's terminator is `ndl = 1 - 2 * amount`, whose projected cap area is
## `amount` (0 = point highlight, 0.5 = half sphere, 1 = full sphere). This only
## describes the PORT_APPROX fallback; with the authored array bound the slice
## carries its own measured cap and this helper is not used for selection.
## Port-only: PORT_APPROX fallback math
static func gem_lit_area_fraction(amount: float) -> float:
	return clampf(amount, 0.0, 1.0)


## U-4: bind a real `Texture2DArray` of authored slices and the derived slice
## table. `meta` is either the parsed manifest (source=authored) or the probe's
## synthetic `{source, mapping_kind, slices:[{index,lit_fraction,direction,
## angle_deg}]}`. Returns false (leaving the procedural fallback intact) when
## the images disagree on size or the GPU array cannot be created.
## Port-only: Godot Texture2DArray binding glue (data: T_stealthball_Array /
## MI_StealthBallTextureArray)
func bind_gem_array_images(images: Array[Image], meta: Dictionary = {}) -> bool:
	if images.is_empty():
		return false
	var w: int = images[0].get_width()
	var h: int = images[0].get_height()
	if w <= 0 or h <= 0:
		return false
	for img: Image in images:
		if img == null or img.get_width() != w or img.get_height() != h:
			return false
	var arr: Texture2DArray = Texture2DArray.new()
	# create_from_images wants RGBA8; the PNG import is already 8-bit but a
	# future compression setting must not silently change the layer format.
	var ready: Array[Image] = []
	for img: Image in images:
		if img.is_compressed():
			img.decompress()
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		ready.append(img)
	if arr.create_from_images(ready) != OK:
		return false
	var mat: ShaderMaterial = ShaderMaterial.new()
	var sh: Shader = Shader.new()
	sh.code = STEALTH_ARRAY_SHADER
	mat.shader = sh
	mat.set_shader_parameter("ball_array", arr)
	mat.set_shader_parameter("slice_index", 0.0)
	_gem_array = arr
	_gem_array_mat = mat
	_gem_array_source = str(meta.get("source", "synthetic"))
	_gem_array_mapping = _normalise_gem_mapping(meta)
	_gem_slice_index = -1
	if _gem_orb != null:
		_gem_orb.material = mat
		# Authored geometry: both Image_177 and USB_Image are 144x144, so the
		# sphere shares the 84 px frame rect (the procedural 62 px is a
		# hand-tuned fallback, not the authored size).
		_gem_orb.position = Vector2(110.0 - GEM_FRAME_SIZE * 0.5, 48.0 - GEM_FRAME_SIZE * 0.5)
		_gem_orb.size = Vector2(GEM_FRAME_SIZE, GEM_FRAME_SIZE)
	return true


## Test/diagnostic reset: drop the array and restore the procedural shader.
## Port-only: gem-array teardown glue
func clear_gem_array() -> void:
	_gem_array = null
	_gem_array_mat = null
	_gem_array_source = ""
	_gem_array_mapping = {}
	_gem_slice_index = -1
	_gem_array_checked = true
	if _gem_orb != null:
		_gem_orb.material = _stealth_orb_mat
		_gem_orb.position = Vector2(
			110.0 - GEM_ORB_PROCEDURAL_SIZE * 0.5,
			48.0 - GEM_ORB_PROCEDURAL_SIZE * 0.5,
		)
		_gem_orb.size = Vector2(GEM_ORB_PROCEDURAL_SIZE, GEM_ORB_PROCEDURAL_SIZE)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _normalise_gem_mapping(meta: Dictionary) -> Dictionary:
	var mapping: Dictionary = {}
	if meta.get("mapping") is Dictionary:
		mapping = meta.get("mapping")
	var kind: String = str(mapping.get("kind", meta.get("mapping_kind", "")))
	var table: Array = []
	var entries: Variant = meta.get("slices", [])
	if entries is Array:
		for e: Variant in entries:
			if not (e is Dictionary):
				continue
			var d: Dictionary = e
			var dir_v: Variant = d.get("direction", [0.0, 0.0, 1.0])
			var dir: Vector3 = Vector3(0.0, 0.0, 1.0)
			if dir_v is Array and (dir_v as Array).size() >= 3:
				var a: Array = dir_v
				dir = Vector3(float(a[0]), float(a[1]), float(a[2]))
			table.append({
				"index": int(d.get("index", table.size())),
				"lit_fraction": clampf(float(d.get("lit_fraction", 0.0)), 0.0, 1.0),
				"direction": dir,
				"angle_deg": float(d.get("angle_deg", rad_to_deg(atan2(dir.y, dir.x)))),
			})
	var selection: Dictionary = {}
	if mapping.get("selection") is Dictionary:
		selection = mapping.get("selection")
	var weight: float = float(selection.get("angle_weight", GEM_SLICE_ANGLE_WEIGHT))
	return {
		"kind": kind,
		"angle_spread_deg": float(mapping.get("angle_spread_deg", 0.0)),
		"angle_weight": clampf(weight, 0.0, 1.0),
		"slices": table,
	}


## U-4: validate a producer manifest. Returns the 21 slice rows or an empty
## array; a wrong status, a count other than 21, a non-dictionary row or an
## empty file name all reject the payload instead of binding a partial map.
## Port-only: gem manifest probe glue
func gem_manifest_rows(manifest: Dictionary) -> Array:
	if str(manifest.get("status", "")) != "payload_present":
		return []
	var authored: Dictionary = {}
	if manifest.get("authored") is Dictionary:
		authored = manifest.get("authored")
	if int(authored.get("slices", 0)) != GEM_AUTHORED_SLICES:
		return []
	var entries_v: Variant = manifest.get("slices", [])
	if not (entries_v is Array) or (entries_v as Array).size() != GEM_AUTHORED_SLICES:
		return []
	var rows: Array = []
	for e: Variant in entries_v:
		if not (e is Dictionary):
			return []
		if str((e as Dictionary).get("file", "")) == "":
			return []
		rows.append(e)
	return rows


## U-4: the authored payload load. Runs once; anything missing (no producer
## output, no imported slice, wrong count/size) leaves the PORT_APPROX shader.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _ensure_gem_array() -> void:
	if _gem_array_checked:
		return
	_gem_array_checked = true
	var f: FileAccess = FileAccess.open(GEM_ARRAY_MANIFEST_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return
	var manifest: Dictionary = parsed
	var entries: Array = gem_manifest_rows(manifest)
	if entries.is_empty():
		return
	var images: Array[Image] = []
	for e: Variant in entries:
		if not (e is Dictionary):
			return
		var name: String = str((e as Dictionary).get("file", ""))
		if name == "":
			return
		var path: String = GEM_ARRAY_ASSET_DIR + "/" + name
		if not ResourceLoader.exists(path):
			return
		var tex: Texture2D = load(path) as Texture2D
		if tex == null:
			return
		var img: Image = tex.get_image()
		if img == null:
			return
		images.append(img)
	manifest["source"] = "authored"
	bind_gem_array_images(images, manifest)


## U-4: pick a slice for (amount, direction). The mapping is measured from the
## authored PNGs (`tools/parse_stealthball_array.py`): an area ramp picks the
## nearest measured lit fraction; a directional array also scores the cap angle.
## Returns -1 when no authored array is bound.
## Steam: BPUI_UniversalStealthBall (extracted/json/UI/HUD/BPUI_UniversalStealthBall.json);
## UTATUnifiedStealthWidget _UpdateStealthValue (TAT.hpp:13887)
func gem_slice_for(amount: float, view_dir: Vector3 = GEM_DEFAULT_DIR) -> int:
	if _gem_array == null:
		return -1
	var table: Array = []
	if _gem_array_mapping.get("slices") is Array:
		table = _gem_array_mapping.get("slices")
	if table.is_empty():
		return -1
	# Sprint Wave-3 W3 (audit 02/appendix): AUTHORED selection rule
	# (BPUI_UniversalStealthBall.SetStealthValue bytecode):
	#   index = int(StealthValue x NumTexturesInArray)   (21 slices)
	# clamped into the bound array. The old nearest-lit-fraction picker
	# (with angle tie-break) is replaced by the authored linear bucketing.
	var layers: int = _gem_array.get_layers()
	if layers > 0:
		return clampi(int(clampf(amount, 0.0, 1.0) * float(layers)), 0, layers - 1)
	var kind: String = str(_gem_array_mapping.get("kind", ""))
	var a: float = clampf(amount, 0.0, 1.0)
	var v: Vector3 = view_dir
	if v.length_squared() < 0.000001:
		v = GEM_DEFAULT_DIR
	v = v.normalized()
	var want_angle: float = rad_to_deg(atan2(v.y, v.x))
	var best: int = -1
	var best_score: float = INF
	for entry: Variant in table:
		var d: Dictionary = entry
		var score: float = absf(float(d.get("lit_fraction", 0.0)) - a)
		if kind == "directional":
			var da: float = absf(fposmod(float(d.get("angle_deg", 0.0)) - want_angle + 180.0, 360.0) - 180.0) / 180.0
			score += float(_gem_array_mapping.get("angle_weight", GEM_SLICE_ANGLE_WEIGHT)) * da
		var idx: int = int(d.get("index", 0))
		if score < best_score - 0.0000001 or (absf(score - best_score) <= 0.0000001 and idx < best):
			best_score = score
			best = idx
	return best


## Port-only: gem-array probe glue
func gem_array_info() -> Dictionary:
	var mapping: Array = []
	if _gem_array_mapping.get("slices") is Array:
		mapping = _gem_array_mapping.get("slices")
	return {
		"bound": _gem_array != null,
		"layers": _gem_array.get_layers() if _gem_array != null else 0,
		"size": Vector2i(
			_gem_array.get_width(),
			_gem_array.get_height(),
		) if _gem_array != null else Vector2i.ZERO,
		"source": _gem_array_source,
		"mapping_kind": str(_gem_array_mapping.get("kind", "")),
		"slice_index": _gem_slice_index,
		"table_size": mapping.size(),
	}


## The rendered gem path: authored only when all 21 slices actually bound.
## Port-only: gem texture path helper
func gem_path() -> String:
	return "authored_array" if _gem_array != null and _gem_array_source == "authored" else "port_approx"


## UI3: apply one gem state (amount, canvas-space light direction, confidence).
## Public so the probe can drive the exact shader parameters without a camera.
## Steam: BPUI_UniversalStealthBall (extracted/json/UI/HUD/BPUI_UniversalStealthBall.json);
## UTATUnifiedStealthWidget (TAT.hpp:13883)
func apply_light_gem_state(amount: float, view_dir: Vector3, strength: float) -> void:
	_ensure_gem_array()
	_gem_amount = clampf(amount, 0.0, 1.0)
	var v: Vector3 = view_dir
	if v.length_squared() < 0.000001:
		v = GEM_DEFAULT_DIR
	v = v.normalized()
	var xy: Vector2 = Vector2(v.x, v.y)
	if xy.length() > 0.02:
		_gem_sector_dir = xy.normalized()
		_gem_sector_angle = atan2(_gem_sector_dir.y, _gem_sector_dir.x)
	_gem_sector_z = clampf(v.z, -1.0, 1.0)
	_gem_sector_strength = clampf(strength, 0.0, 1.0)
	if _gem_array_mat != null:
		var idx: int = gem_slice_for(_gem_amount, v)
		if idx >= 0 and idx != _gem_slice_index:
			_gem_slice_index = idx
			_gem_array_mat.set_shader_parameter("slice_index", float(idx))
	elif _stealth_orb_mat != null:
		_stealth_orb_mat.set_shader_parameter("lit_amount", _gem_amount)
		_stealth_orb_mat.set_shader_parameter("sector_angle", _gem_sector_angle)
		_stealth_orb_mat.set_shader_parameter("sector_dir", _gem_sector_dir)
		_stealth_orb_mat.set_shader_parameter("sector_z", _gem_sector_z)
		_stealth_orb_mat.set_shader_parameter("sector_strength", _gem_sector_strength)
	if stealth_gem != null:
		stealth_gem.modulate = GEM_FRAME_TINT


## UI3: read back the applied gem state (probe + diagnostics).
## Steam: BPUI_UniversalStealthBall (extracted/json/UI/HUD/BPUI_UniversalStealthBall.json)
func light_gem_state() -> Dictionary:
	var info: Dictionary = gem_array_info()
	return {
		"amount": _gem_amount,
		"lit_area_fraction": gem_lit_area_fraction(_gem_amount),
		"sector_angle": _gem_sector_angle,
		"sector_angle_deg": rad_to_deg(_gem_sector_angle),
		"sector_dir": _gem_sector_dir,
		"sector_z": _gem_sector_z,
		"sector_strength": _gem_sector_strength,
		"frame_tint": GEM_FRAME_TINT,
		"gem_path": gem_path(),
		"array_bound": bool(info.get("bound", false)),
		"array_layers": int(info.get("layers", 0)),
		"array_source": str(info.get("source", "")),
		"mapping_kind": str(info.get("mapping_kind", "")),
		"slice_index": int(info.get("slice_index", -1)),
	}


## Port-only: per-frame HUD update glue (widget anchors cited at public seams/builders)
func _update_portrait_plate() -> void:
	if _thief_name_lbl != null:
		_thief_name_lbl.text = _player_display_name()
	if _level_badge_lbl != null:
		var saved_lvl: Variant = SaveSystem.data.get("level", 1)
		if saved_lvl is float or saved_lvl is int:
			_level_badge_lbl.text = "%d" % int(saved_lvl)


## Player handle (explicit save name, else the authored thief title). The
## portrait plate never shows an empty label or the capture persona.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _player_display_name() -> String:
	return GameState.player_display_name()


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _loc(source: String) -> String:
	var loc: Node = get_node_or_null("/root/Loc")
	if loc != null and loc.has_method("t"):
		return str(loc.call("t", source))
	return source


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _loc_upper(source: String) -> String:
	return _loc(source).to_upper()


## Steam: BPUI_HealthBlocksAttributeBar (extracted/json/UI/HUD/BPUI_HealthBlocksAttributeBar.json);
## ATATCharacter HealthBlockPercentages (TAT.hpp:4594)
func _update_health_and_stamina(p: Node3D, is_hub: bool) -> void:
	if _hp_container != null:
		_hp_container.visible = not is_hub
	var mhp_v: Variant = p.get("max_health")
	var hp_v: Variant = p.get("health")
	var mst_v: Variant = p.get("max_stamina")
	var st_v: Variant = p.get("stamina")
	var mhp: float = maxf(1.0, float(mhp_v) if (mhp_v is float or mhp_v is int) else 100.0)
	var hp: float = float(hp_v) if (hp_v is float or hp_v is int) else mhp
	var mst: float = maxf(1.0, float(mst_v) if (mst_v is float or mst_v is int) else 100.0)
	var st: float = float(st_v) if (st_v is float or st_v is int) else mst

	var hp_frac: float = clampf(hp / mhp, 0.0, 1.0)
	# KF12/KF14: the ornate Health Bar stays hidden at 100% HP and only
	# appears once damage is taken.
	if _hp_container != null:
		_hp_container.visible = (not is_hub) and hp_frac < 0.999
	if hp_fill != null:
		hp_fill.size.x = HP_BAR_MAX_W * hp_frac
		hp_fill.visible = hp_frac > 0.001
	if _hp_clip != null:
		_hp_clip.size.x = HP_BAR_MAX_W
	# Damage overlay, never a permanent decoration: appears below half health
	# (KF19 shows the bar clean at full; the authored splatter is a hurt state).
	# M3 #51/#52b: the splatter stays inside the fill clip and never opaque-
	# paints over the fill, so the remaining fraction stays readable — the
	# playthrough's full-red edge-to-edge bar hid how much HP remained.
	if _hp_splatter != null:
		_hp_splatter.visible = hp_frac < HP_SPLATTER_THRESHOLD and hp_frac > 0.001
		_hp_splatter.size.x = HP_BAR_MAX_W * hp_frac
	if p.has_method("health_block_percentages"):
		var blocks_v: Variant = p.call("health_block_percentages")
		if blocks_v is Array and (blocks_v as Array) != _hp_block_cache:
			_rebuild_hp_block_ticks(blocks_v as Array)

	var st_frac: float = clampf(st / mst, 0.0, 1.0)
	if stam_fill != null:
		stam_fill.size.x = STAM_BAR_MAX_W * st_frac
		var stam_alpha: float = 0.22 if st_frac > 0.98 else 0.88
		stam_fill.modulate.a = stam_alpha
		if _stam_bg != null:
			_stam_bg.modulate.a = stam_alpha
		# KF10/KF11: no stamina bar is ever visible in the steam run, and the
		# port shows a thin full-width cyan line at full stamina (PCKF15).
		# Mirror the HP rule: the bar only exists while stamina is spent.
		stam_fill.visible = st_frac < 0.999
		if _stam_bg != null:
			_stam_bg.visible = st_frac < 0.999


## Port-only: per-frame HUD update glue (widget anchors cited at public seams/builders)
func _update_tool_hotbar_and_reticle(p: Node3D, is_hub: bool) -> void:
	## P2-2: legacy hotbar_lbl is a hidden API-compat stub (e2e_tier2_boundaries
	## asserts its existence). The octagonal hotbar below is the live UI, so no
	## per-frame text is pushed here anymore.
	if p.has_method("get_tool_slots"):
		var slots_v: Variant = p.call("get_tool_slots")
		if slots_v is Array:
			var slots: Array = slots_v as Array
			var n: int = mini(slots.size(), slot_count_lbls.size())
			for i: int in range(n):
				var sv: Variant = slots[i]
				if not (sv is Dictionary):
					continue
				var sd: Dictionary = sv as Dictionary
				var tid: String = str(sd.get("id", ""))
				var cnt: int = int(sd.get("count", 0))
				var is_active: bool = sd.get("active", false) == true
				# Swarm #24: ownership follows the LIVE slot id (wardrobe assign
				# mid-run must appear without HUD rebuild). The build-time
				# snapshot only sizes the initial tiles; never gate on it again.
				var owned: bool = tid != ""
				if i < _slot_containers.size():
					_slot_containers[i].visible = owned
				if i < _slot_key_lbls.size() and _slot_key_lbls[i] != null:
					_slot_key_lbls[i].get_parent().visible = owned
				if not owned:
					slot_count_lbls[i].visible = false
					continue
				# Reference HUD carries no ammo counts; keep the preserved ∞ text
				# on the unlimited signature slot for the contract, never drawn.
				slot_count_lbls[i].text = "∞" if cnt < 0 else ""
				slot_count_lbls[i].visible = false
				if (i < _slot_icons.size()
						and i < _slot_last_ids.size()
						and _slot_last_ids[i] != tid):
					_slot_last_ids[i] = tid
					var tex: Texture2D = _tool_icon_for(tid)
					if tex != null:
						_slot_icons[i].texture = tex
				if i < _slot_borders.size():
					_slot_borders[i].modulate = Color(1.0, 1.0, 1.0, 1.0) if is_active else Color(0.46, 0.58, 0.92, 0.62)
				if i < _slot_icons.size():
					_slot_icons[i].modulate = Color(1.0, 1.0, 1.0, 1.0) if is_active else Color(0.75, 0.82, 0.96, 0.80)
	else:
		if slot_count_lbls.size() >= 4:
			slot_count_lbls[0].text = ""
			slot_count_lbls[1].text = ""
			slot_count_lbls[2].text = ""
			slot_count_lbls[3].text = "∞"
			for lbl: Label in slot_count_lbls:
				lbl.visible = false

	# Dynamic reticle & bottom-right contextual hints.
	var ret_state: Dictionary = {}
	if p.has_method("get_active_reticle_state"):
		var rs_v: Variant = p.call("get_active_reticle_state")
		if rs_v is Dictionary:
			ret_state = rs_v as Dictionary
	var mode_str: String = str(ret_state.get("mode", p.call("get_equipped_tool") if p.has_method("get_equipped_tool") else "blackjack"))
	var target_valid: bool = ret_state.get("target_valid", false) == true
	var crank_prog: float = float(ret_state.get("crank_progress", 0.0))
	var crank_act: bool = ret_state.get("crank_active", false) == true
	var hold_prog_v: Variant = p.get("interact_hold_progress")
	var hold_prog: float = float(hold_prog_v) if (hold_prog_v is float or hold_prog_v is int) else 0.0

	if _reticle_draw != null:
		_reticle_draw.mode = "blackjack" if is_hub else mode_str
		_reticle_draw.target_valid = target_valid
		_reticle_draw.crank_progress = crank_prog
		_reticle_draw.crank_active = crank_act
		_reticle_draw.hold_progress = hold_prog
		_reticle_draw.deny_flash = clampf(float(ret_state.get("deny_flash", 0.0)), 0.0, 1.0)
		_reticle_draw.queue_redraw()
	if _crank_prompt_lbl != null:
		_crank_prompt_lbl.visible = (not is_hub) and mode_str == "zipwire" and (crank_act or crank_prog > 0.001)

	var hints_to_show: Array = []
	if is_hub and not _den_bottom_hints.is_empty():
		hints_to_show = _den_bottom_hints
	elif not is_hub:
		var hints_v: Variant = ret_state.get("hints", [])
		if hints_v is Array:
			for hv: Variant in (hints_v as Array):
				if hv is Dictionary:
					var hd: Dictionary = hv as Dictionary
					# Keep Vistara Diamond viewport clean (matches 20261118093123_1.jpg).
					if mode_str == "vistara_diamond" and str(hd.get("key", "")) == "4":
						continue
					hints_to_show.append(hd)
	_refresh_action_hints(hints_to_show)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _refresh_action_hints(hints: Array) -> void:
	if _action_hints_box == null:
		return
	var sig_parts: PackedStringArray = PackedStringArray()
	for hv: Variant in hints:
		if hv is Dictionary:
			var hd: Dictionary = hv as Dictionary
			sig_parts.append("%s|%s|%s" % [str(hd.get("key", "")), str(hd.get("label", "")), str(hd.get("enabled", true) == true)])
	var sig: String = ";".join(sig_parts)
	if sig == _last_hints_sig:
		return
	_last_hints_sig = sig
	for c: Node in _action_hints_box.get_children():
		# remove_child before queue_free: queue_free alone leaves the old rows
		# drawing for one more frame beside the new ones (C3-12's same-frame
		# double draw, the "LAUNCH / HOLD CRANK" overprint class).
		_action_hints_box.remove_child(c)
		c.queue_free()
	for hv2: Variant in hints:
		if not (hv2 is Dictionary):
			continue
		var hd2: Dictionary = hv2 as Dictionary
		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END
		row.add_theme_constant_override("separation", 8)
		row.custom_minimum_size = Vector2(0, 20)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var enabled: bool = hd2.get("enabled", true) == true
		var lbl: Label = Label.new()
		lbl.text = str(hd2.get("label", "")).to_upper()
		lbl.add_theme_font_size_override("font_size", 14)
		# Prompt contrast (L3-14): the disabled state used 48 % alpha over lit
		# walls (measured ~2 % luminance separation). Both states now carry a
		# near-white body and a 2 px black shadow; no type/colour restyle.
		lbl.add_theme_color_override(
			"font_color",
			Color(0.93, 0.96, 1.0, 1.0) if enabled else Color(0.80, 0.85, 0.94, 0.82),
		)
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		if _sans != null:
			lbl.add_theme_font_override("font", _sans)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(lbl)
		var key_str: String = str(hd2.get("key", "")).to_upper()
		if key_str != "":
			var badge: PanelContainer = ThemeScript.white_keycap(key_str, 11)
			badge.modulate = Color(1, 1, 1, 0.96) if enabled else Color(0.8, 0.85, 0.95, 0.48)
			row.add_child(badge)
		_action_hints_box.add_child(row)


# =============================================================================
# Compass PoIs, Guard Pips & Offscreen Threat Arcs
# =============================================================================


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _init_alert_textures() -> void:
	var sheet: Texture2D = ResourceLoader.load("res://assets/ue/Raw/Art/UI/HUD/GuardPips/T_GuardPip_SpriteSheet.png") as Texture2D
	if sheet != null:
		_pip_tex_warn = AtlasTexture.new()
		_pip_tex_warn.atlas = sheet
		_pip_tex_warn.region = Rect2(512, 0, 128, 128)
		_pip_tex_susp = AtlasTexture.new()
		_pip_tex_susp.atlas = sheet
		_pip_tex_susp.region = Rect2(640, 128, 128, 128)
		_pip_tex_alert = AtlasTexture.new()
		_pip_tex_alert.atlas = sheet
		_pip_tex_alert.region = Rect2(768, 256, 128, 128)
		_pip_tex_combat = AtlasTexture.new()
		_pip_tex_combat.atlas = sheet
		_pip_tex_combat.region = Rect2(768, 384, 128, 128)
	_offscreen_tex = ResourceLoader.load("res://assets/ue/Raw/Art/UI/HUD/T_DetectionMeter_Offscreen.png") as Texture2D


## Steam: BPUI_CompassPOI (extracted/json/UI/Compass/BPUI_CompassPOI.json); UTATCompassPOIWidget
## (TAT.hpp:9127)
func _update_compass_pois(p: Node3D) -> void:
	if _compass_poi_layer == null:
		return
	var pois: Array[Dictionary] = []
	for ping: Dictionary in _active_pings:
		pois.append({ "pos": ping.get("pos", Vector3.ZERO), "kind": "ping" })
	for node: Node in get_tree().get_nodes_in_group("objectives"):
		if node is Node3D and (node as Node3D).visible:
			pois.append({ "pos": (node as Node3D).global_position, "kind": "objective" })
	# D11: one skull POI per recorded KO death site (BP_KOIndicator).
	for ko_pos_v: Variant in _knockout_death_positions():
		if ko_pos_v is Vector3:
			pois.append({ "pos": ko_pos_v, "kind": "knockout" })
	var used: int = 0
	var ko_used: int = 0
	var vert_used: int = 0
	var strip_w: float = 500.0
	var fwd: Vector3 = -p.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		fwd = Vector3.FORWARD
	else:
		fwd = fwd.normalized()
	var right: Vector3 = Vector3.UP.cross(-fwd).normalized()

	for poi: Dictionary in pois:
		var pos: Vector3 = poi.get("pos", Vector3.ZERO) as Vector3
		var to_poi: Vector3 = pos - p.global_position
		to_poi.y = 0.0
		if to_poi.length_squared() < 0.25:
			continue
		var dir: Vector3 = to_poi.normalized()
		var angle_rad: float = atan2(dir.dot(right), dir.dot(fwd))
		# NUI3 (audit 02 row 499): POIs beyond the old 85deg drop cone are
		# not dropped — the authored compass strip is 2500px wide and the
		# port clamps the normalised offset to the strip edge instead, so a
		# POI behind the player still pins to the nearer edge.
		var norm_x: float = clampf(angle_rad / deg_to_rad(85.0), -1.0, 1.0)
		var px: float = 40.0 + (norm_x * 0.5 + 0.5) * strip_w - 9.0
		if str(poi.get("kind", "")) == "knockout":
			var kl: Label = _get_compass_ko_node(ko_used)
			ko_used += 1
			kl.text = "☠ %dm" % int(round(to_poi.length()))
			kl.position = Vector2(px - 19.0, 4.0)
			kl.visible = true
		else:
			var tr: TextureRect = _get_compass_poi_node(used)
			used += 1
			tr.texture = _poi_teal_tex if str(poi.get("kind", "")) == "ping" else _poi_gold_tex
			tr.position = Vector2(px, 6.0)
			tr.visible = tr.texture != null
		var dy: float = pos.y - p.global_position.y
		if absf(dy) > COMPASS_VERTICALITY_THRESHOLD_M and _compass_verticality_tex != null:
			var va: TextureRect = _get_compass_verticality_node(vert_used)
			vert_used += 1
			va.texture = _compass_verticality_tex
			va.flip_v = dy < 0.0
			va.position = Vector2(px + 7.0, 14.0)
			va.visible = true

	for i: int in range(used, _compass_poi_pool.size()):
		_compass_poi_pool[i].visible = false
	for k: int in range(ko_used, _compass_ko_pool.size()):
		_compass_ko_pool[k].visible = false
	for j: int in range(vert_used, _compass_verticality_pool.size()):
		_compass_verticality_pool[j].visible = false


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _get_compass_verticality_node(idx: int) -> TextureRect:
	while _compass_verticality_pool.size() <= idx:
		var tr: TextureRect = TextureRect.new()
		tr.name = "CompassVerticalityArrow"
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size = Vector2(10, 10)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_compass_poi_layer.add_child(tr)
		_compass_verticality_pool.append(tr)
	return _compass_verticality_pool[idx]


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _get_compass_poi_node(idx: int) -> TextureRect:
	while _compass_poi_pool.size() <= idx:
		var tr: TextureRect = TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size = Vector2(18, 18)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_compass_poi_layer.add_child(tr)
		_compass_poi_pool.append(tr)
	return _compass_poi_pool[idx]


## Steam: BPUI_PipsBar (extracted/json/UI/HUD/BPUI_PipsBar.json); BPUI_HUDIndicator
## (extracted/json/UI/HUDIndicators/BPUI_HUDIndicator.json)
func _update_guard_pips_and_offscreen(p: Node3D, is_hub: bool) -> void:
	if _alert_layer == null:
		return
	var pip_used: int = 0
	var off_used: int = 0
	var vp: Viewport = get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if not is_hub and cam != null and vp != null:
		var vp_size: Vector2 = vp.get_visible_rect().size
		var center: Vector2 = vp_size * 0.5
		for g: Node in get_tree().get_nodes_in_group("guards"):
			if not (g is Node3D):
				continue
			var alert: Dictionary = _read_guard_alert_state(g as Node3D)
			var st_str: String = str(alert.get("state", "neutral")).to_lower()
			if st_str == "knocked_out" or st_str == "5":
				continue
			var susp: float = clampf(float(alert.get("suspicion", 0.0)), 0.0, 1.0)
			var alerted: bool = alert.get("alerted", false) == true
			var combat: bool = alert.get("combat", false) == true
			if susp <= 0.04 and not alerted and not combat:
				continue
			var wpos: Vector3 = (alert.get("world_pos", (g as Node3D).global_position) as Vector3) + Vector3(0.0, 2.25, 0.0)
			var behind: bool = cam.is_position_behind(wpos)
			var spos: Vector2 = cam.unproject_position(wpos)
			var on_screen: bool = (not behind) and spos.x >= 24.0 and spos.x <= vp_size.x - 24.0 and spos.y >= 24.0 and spos.y <= vp_size.y - 24.0
			if on_screen:
				var pip: TextureRect = _get_pip_node(pip_used)
				pip_used += 1
				if combat:
					pip.texture = _pip_tex_combat
				elif alerted:
					pip.texture = _pip_tex_alert
				elif susp >= 0.45:
					pip.texture = _pip_tex_susp
				else:
					pip.texture = _pip_tex_warn
				pip.position = spos - Vector2(22.0, 44.0)
				# UI5: red = alerted/combat, green = suspicion/warning.
				var pip_alpha: float = clampf(0.45 + susp * 0.55, 0.45, 1.0)
				pip.modulate = Color(
					1.0,
					0.36,
					0.30,
					pip_alpha,
				) if (alerted or combat) else Color(0.46, 1.0, 0.58, pip_alpha)
				pip.visible = pip.texture != null
			else:
				var off: TextureRect = _get_offscreen_node(off_used)
				off_used += 1
				var rel_world: Vector3 = (g as Node3D).global_position - p.global_position
				var cam_right: Vector3 = cam.global_transform.basis.x
				var cam_fwd: Vector3 = -cam.global_transform.basis.z
				var dir2: Vector2 = Vector2(rel_world.dot(cam_right), -rel_world.dot(cam_fwd))
				if dir2.length_squared() < 0.0001:
					dir2 = Vector2(0.0, 1.0)
				else:
					dir2 = dir2.normalized()
				var pos2: Vector2 = center + Vector2(
					dir2.x * minf(260.0, vp_size.x * 0.34),
					dir2.y * minf(175.0, vp_size.y * 0.34),
				)
				off.position = pos2 - Vector2(18.0, 21.0)
				# T_DetectionMeter_Offscreen points downward (+Y), so align +Y with dir2.
				off.rotation = atan2(dir2.y, dir2.x) - PI * 0.5
				# UI5 parity: red = alerted/combat, green = suspicion/warning,
				# matching the overhead pips (KF21/KF22).
				var col: Color = Color(
					0.98,
					0.22,
					0.20,
					0.95,
				) if (combat or alerted) else Color(0.46, 1.0, 0.58, clampf(0.4 + susp * 0.6, 0.4, 0.92))
				off.modulate = col
				off.visible = off.texture != null

	for i: int in range(pip_used, _pip_pool.size()):
		_pip_pool[i].visible = false
	for j: int in range(off_used, _offscreen_pool.size()):
		_offscreen_pool[j].visible = false


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _read_guard_alert_state(g: Node3D) -> Dictionary:
	if g.has_method("get_alert_state"):
		var raw: Variant = g.call("get_alert_state")
		if raw is Dictionary:
			return raw as Dictionary
	var st_v: Variant = g.get("state")
	var st_i: int = int(st_v) if (st_v is int or st_v is float) else 0
	var det_v: Variant = g.get("detection")
	var det: float = float(det_v) if (det_v is float or det_v is int) else 0.0
	var names: Array[String] = ["neutral", "suspicious", "alerted", "combat", "search", "knocked_out"]
	var st_name: String = names[clampi(st_i, 0, names.size() - 1)]
	return {
		"state": st_name,
		"suspicion": clampf(det / 100.0, 0.0, 1.0),
		"world_pos": g.global_position,
		"alerted": st_i == 2 or st_i == 4,
		"combat": st_i == 3,
	}


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _get_pip_node(idx: int) -> TextureRect:
	while _pip_pool.size() <= idx:
		var tr: TextureRect = TextureRect.new()
		tr.name = "GuardPip_%d" % _pip_pool.size()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size = Vector2(44, 44)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_alert_layer.add_child(tr)
		_pip_pool.append(tr)
	return _pip_pool[idx]


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _get_offscreen_node(idx: int) -> TextureRect:
	while _offscreen_pool.size() <= idx:
		var tr: TextureRect = TextureRect.new()
		tr.name = "OffscreenArc_%d" % _offscreen_pool.size()
		tr.texture = _offscreen_tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size = Vector2(36, 42)
		tr.pivot_offset = Vector2(18, 21)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_alert_layer.add_child(tr)
		_offscreen_pool.append(tr)
	return _offscreen_pool[idx]


# =============================================================================
# Lockpicking Minigame Logic (DA_LockpickMinigameVariations)
# =============================================================================


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _load_lockpick_db() -> void:
	if not FileAccess.file_exists(INTERACTABLES_JSON_PATH):
		return
	var f: FileAccess = FileAccess.open(INTERACTABLES_JSON_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var lp_v: Variant = (parsed as Dictionary).get("lockpick", {})
		if lp_v is Dictionary:
			_lockpick_db = lp_v as Dictionary


## Steam: UTATLockpickMinigameVariationDataAsset::
## GetLockpickMinigameVariationForComplexityLevel @0x145093fb0
## (TAT.hpp:10713) via LockpickTable facade: identity level->difficulty
## (clamp 0..5), FIRST matching variation, ALL tracks sequenced. The old
## HUD time-rotation pick (ticks/100 % size) matched no shipped selector.
## Steam: UTATLockpickMinigameVariationDataAsset (TAT.hpp:10713) — pre-existing anchor (do not
## duplicate)
func _pick_lockpick_tracks(lock_level: int) -> Array:
	var tracks: Array = LockpickTableScript.minigame_tracks_for_level(lock_level, 0)
	if not tracks.is_empty():
		return tracks
	# Deterministic fallback if JSON unavailable.
	return [{
		"duration_s": 1.8,
		"arc_angle_deg": 90.0,
		"default_section_type": "Lockpick.TrackSection.Jammable",
		"defined_sections": [
			{ "section_type": "Lockpick.TrackSection.Breakable", "start_s": 0.4, "end_s": 0.8 },
			{ "section_type": "Lockpick.TrackSection.Breakable", "start_s": 1.1, "end_s": 1.6 },
		],
	}]


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _init_lockpick_track(idx: int) -> void:
	_lockpick_track_idx = clampi(idx, 0, maxi(0, _lockpick_tracks.size() - 1))
	_lockpick_cursor_t = 0.0
	_lockpick_broken_flags.clear()
	var tr_v: Variant = _lockpick_tracks[_lockpick_track_idx] if _lockpick_track_idx < _lockpick_tracks.size() else {}
	var tr: Dictionary = tr_v as Dictionary if tr_v is Dictionary else {}
	var secs_v: Variant = tr.get("defined_sections", [])
	if secs_v is Array:
		for _s: Variant in (secs_v as Array):
			_lockpick_broken_flags.append(false)
	if _lockpick_track_lbl != null:
		_lockpick_track_lbl.text = UIStringsScript.loc("TUMBLER %d / %d") % [_lockpick_track_idx + 1, maxi(1, _lockpick_tracks.size())] ## PORT COPY (no authored row)
	if _lockpick_status_lbl != null:
		_lockpick_status_lbl.text = _lockpick_prompt_text()
		_lockpick_status_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	_sync_lockpick_dial(tr)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _tick_lockpick(delta: float) -> void:
	if _lockpick_tracks.is_empty():
		_finish_lockpick(true)
		return
	var tr_v: Variant = _lockpick_tracks[_lockpick_track_idx]
	var tr: Dictionary = tr_v as Dictionary if tr_v is Dictionary else {}
	var dur: float = maxf(0.2, float(tr.get("duration_s", 1.8)))
	if _lockpick_jam_timer > 0.0:
		_lockpick_jam_timer = maxf(0.0, _lockpick_jam_timer - delta)
	else:
		_lockpick_cursor_t = fposmod(_lockpick_cursor_t + delta, dur)
	_sync_lockpick_dial(tr)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _sync_lockpick_dial(tr: Dictionary) -> void:
	if _lockpick_dial == null:
		return
	_lockpick_dial.track_data = tr
	_lockpick_dial.cursor_t = _lockpick_cursor_t
	_lockpick_dial.broken_flags = _lockpick_broken_flags
	_lockpick_dial.jam_flash = _lockpick_jam_timer
	_lockpick_dial.track_idx = _lockpick_track_idx
	_lockpick_dial.track_total = maxi(1, _lockpick_tracks.size())
	_lockpick_dial.queue_redraw()


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _attempt_lockpick_strike() -> void:
	if not _lockpick_active or _lockpick_jam_timer > 0.0 or _lockpick_tracks.is_empty():
		return
	var tr_v: Variant = _lockpick_tracks[_lockpick_track_idx]
	var tr: Dictionary = tr_v as Dictionary if tr_v is Dictionary else {}
	var grace: float = float(_lockpick_db.get("early_unlock_threshold_s", 0.1))
	var secs_v: Variant = tr.get("defined_sections", [])
	var hit_idx: int = -1
	if secs_v is Array:
		var secs: Array = secs_v as Array
		for i: int in range(secs.size()):
			if i < _lockpick_broken_flags.size() and _lockpick_broken_flags[i]:
				continue
			var sv: Variant = secs[i]
			if sv is Dictionary:
				var sd: Dictionary = sv as Dictionary
				var s0: float = float(sd.get("start_s", 0.0)) - grace
				var s1: float = float(sd.get("end_s", 0.2)) + grace
				if _lockpick_cursor_t >= s0 and _lockpick_cursor_t <= s1:
					hit_idx = i
					break
	if hit_idx >= 0:
		if hit_idx < _lockpick_broken_flags.size():
			_lockpick_broken_flags[hit_idx] = true
		# Sprint Wave-3 W3 (audit 02 P1): PER-SECTION completion. The authored
		# minigame cracks defined sections individually (AttemptLockPick /
		# TryHandleTrackFinished over sections); the old one-press-pass
		# (Wave2 D8) collapsed per-section broken_flags to per-track.
		var all_broken: bool = true
		for i: int in range(_lockpick_broken_flags.size()):
			if not _lockpick_broken_flags[i]:
				all_broken = false
				break
		if all_broken:
			if _lockpick_track_idx + 1 < _lockpick_tracks.size():
				_init_lockpick_track(_lockpick_track_idx + 1)
			else:
				_finish_lockpick(true)
		else:
			_sync_lockpick_dial(tr)
	else:
		# Jammed! Apply authored jam delay, emit noise, and apply jam damage if supported.
		_lockpick_jam_timer = float(_lockpick_db.get("jam_damage_delay_s", 0.5))
		if _lockpick_status_lbl != null:
			_lockpick_status_lbl.text = UIStringsScript.st_upper(
				"ST_Lockpicking",
				"LockPicking.Lock.NoKeyLock",
				"LOCK",
			) + " " + UIStringsScript.st_upper(
				"ST_Lockpicking",
				"Lockpicking.Term.Jammed",
				"JAMMED!",
			)
			_lockpick_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.34, 0.30))
		var p: Node3D = _get_player()
		if p != null:
			var nb: Node = get_node_or_null("/root/NoiseBus")
			if nb != null and nb.has_method("emit_noise"):
				# C3-1a/b (SD-07, cycle3_gates_inventory.md): authored tag at the
				# DT MaxRange (LockJammed Light, 1000 cm = 10 m) — the old
				# "lockpick_jam" at 9.0 m matched no HearingData map entry.
				nb.call("emit_noise", p.global_position, 10.0, p, "lockpick_jammed")
			# C3-1c: single-owner facade damage. Steam: CT_LockpickDamage
			# DamageByLockLevel keys 1..4 = 5/10/20/40, RCCE_Constant extrap
			# outside: Lv0 = 5, Lv5/6 = 40 (no doubling; facade owns the curve).
			if p.has_method("take_damage"):
				p.call("take_damage", LockpickTableScript.jam_damage_for_level(_lockpick_level))
		_sync_lockpick_dial(tr)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _finish_lockpick(success: bool) -> void:
	_lockpick_active = false
	if _lockpick_root != null:
		_lockpick_root.visible = false
	Input.mouse_mode = _lockpick_prev_mouse
	var p: Node = _get_player()
	if p != null and p.has_method("set_lockpicking_active"):
		p.call("set_lockpicking_active", false)
	var cb: Callable = _lockpick_callback
	_lockpick_callback = Callable()
	if cb.is_valid():
		cb.call(success)


# =============================================================================
# Map, Ping & Mission Letter Helpers
# =============================================================================


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _refresh_tactical_map() -> void:
	if _map_draw == null:
		return
	# Authored map-name rows (ST_ThievesDen CityMap.* / ST_MapTool *.MapName), so the
	# overlay header follows the locale like the rest of the UI.
	# PORT COPY (no authored row) on the Thieves Den fallback below.
	var map_title: String = UIStringsScript.st_upper(
		"ST_ThievesDen",
		"CityMap.OldManor",
		"Elway Manor",
	) if GameState.active_map_id == "old_manor" else (UIStringsScript.st_upper("ST_MapTool", "Guildhall.MapName", "Constables' Guildhall") if GameState.active_map_id == "guildhall" else (UIStringsScript.loc("Thieves' Den").to_upper() if _is_den_hub() else str(GameState.active_map_id).to_upper()))
	if _map_title_lbl != null:
		_map_title_lbl.text = UIStringsScript.loc("Tactical Map").to_upper() + " — " + map_title ## PORT COPY (no authored row)
	var p: Node3D = _get_player()
	if p != null:
		_map_draw.player_pos = p.global_position
		_map_draw.player_yaw = p.rotation.y
	# Authored TATWorldMapBoundary floors (W9-P3-C4). Empty today: the generated
	# level payloads do not carry `map_boundaries` yet (producer contract
	# build/qa/w9/parse_tables-map-boundaries.patch). The fallback is labelled.
	_boundary_rows = MapBoundariesScript.for_map(str(GameState.active_map_id))
	_boundary_source = "authored" if not _boundary_rows.is_empty() else "fallback"
	_map_draw.boundaries = _boundary_rows
	_map_draw.boundary_source = _boundary_source
	_map_draw.active_boundary = MapBoundariesScript.boundary_at(
		_boundary_rows, p.global_position if p != null else Vector3.ZERO)
	# Lane C2 (#336): AUTO badge follows the authored boundary floor label.
	if _map_overlay != null and _map_overlay.has_method("apply_auto_floor"):
		_map_overlay.call(
			"apply_auto_floor",
			str(_map_draw.active_boundary.get("label_source", "")),
		)
	var guards: Array[Dictionary] = []
	for g: Node in get_tree().get_nodes_in_group("guards"):
		if g is Node3D:
			var alert: Dictionary = _read_guard_alert_state(g as Node3D)
			if str(alert.get("state", "")) == "knocked_out":
				continue
			guards.append({
				"pos": (g as Node3D).global_position,
				"alerted": alert.get("alerted", false) == true,
				"combat": alert.get("combat", false) == true,
			})
	_map_draw.guard_points = guards
	var loot_pts: Array[Dictionary] = []
	for ln: Node in get_tree().get_nodes_in_group("loot"):
		if ln is Node3D and (ln as Node3D).visible:
			loot_pts.append({ "pos": (ln as Node3D).global_position })
	_map_draw.loot_points = loot_pts
	var obj_pts: Array[Dictionary] = []
	for on: Node in get_tree().get_nodes_in_group("objectives"):
		if on is Node3D and (on as Node3D).visible:
			obj_pts.append({ "pos": (on as Node3D).global_position })
	_map_draw.objective_points = obj_pts
	_map_draw.ping_points = _active_pings
	_sync_unknown_vault_markers()
	_map_draw.queue_redraw()


## INF-H08: the parchment overlay's ??? markers had 0 callers. Every loaded
## vault door becomes an unknown-vault PoI on the map; an already-open vault is
## marked discovered. The floor id mirrors the overlay's five tabs.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _sync_unknown_vault_markers() -> void:
	if _map_overlay == null or not _map_overlay.has_method("set_unknown_vault_markers"):
		return
	if not is_inside_tree():
		return
	# #387: rebuild only on a real change (map open re-syncs because the hid/
	# show sweep leaves the signature stale-empty; floor changes ride the
	# overlay's own _apply_tab_state). Position/open/tab churn is the only
	# input -- the per-frame tactical redraw keeps its live points.
	var sig_parts: Array[String] = [str(_map_overlay.get("active_tab"))]
	for dev: Node in get_tree().get_nodes_in_group("devices"):
		if not (dev is Node3D) or str(dev.get("family")) != "vault_door":
			continue
		var wp: Vector3 = (dev as Node3D).global_position
		sig_parts.append("%s,%s,%s,%s" % [wp.x, wp.y, wp.z, str(bool(dev.get("is_open")))])
	var sig: String = "|".join(sig_parts)
	if sig == _vault_marker_sig:
		return
	_vault_marker_sig = sig
	_map_overlay.call("set_unknown_vault_markers", [])
	if not _map_overlay.has_method("add_unknown_vault_marker"):
		return
	for dev: Node in get_tree().get_nodes_in_group("devices"):
		if not (dev is Node3D) or str(dev.get("family")) != "vault_door":
			continue
		var wpos: Vector3 = (dev as Node3D).global_position
		var boundary: Dictionary = MapBoundariesScript.boundary_at(_boundary_rows, wpos)
		var discovered: bool = bool(dev.get("is_open"))
		_map_overlay.call(
			"add_unknown_vault_marker",
			wpos,
			_vault_floor_id(str(boundary.get("label_source", ""))),
			discovered,
		)


## MapBoundaries floor label -> map_clues_overlay tab id (four floors + CLUES).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _vault_floor_id(label_source: String) -> String:
	var clean: String = label_source.strip_edges().to_lower()
	if clean.find("basement") >= 0:
		return "basement"
	if clean.find("roof") >= 0:
		return "rooftop"
	if (clean.find("second") >= 0
			or clean.find("2nd") >= 0
			or clean.find("third") >= 0
			or clean.find("3rd") >= 0
			or clean.find("tower") >= 0):
		return "second_floor"
	# #387: unmapped (fallback, no boundary rows) vaults default to the
	# basement tab, where the authored vaults live -- first_floor hid every
	# basement ??? marker from its tab.
	return "basement"


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_map_clicked(world_pos: Vector3) -> void:
	_add_ping(
		world_pos,
		UIStringsScript.loc("Waypoint").to_upper(),
		Color(0.45, 0.95, 0.92, 0.96),
	) ## PORT COPY (no authored row)
	_refresh_tactical_map()


## Routed copy for the ping radial (delegates to PingRadialUI so the labels
## stay Loc-routed in one place).
## Steam: DA_PingSystemInfo names (extracted/json/UI/PingSystem/DA_PingSystemInfo.json); ST_Social
## (extracted/json/StringTables/ST_Social.json)
static func ping_label_text(idx: int) -> String:
	return PingRadialDraw.sector_label(idx)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _commit_radial_ping(idx: int) -> void:
	# Retracted (-1) or stale indices place no ping (T09-05 deadzone).
	if idx < 0 or idx >= PingRadialDraw.sector_count():
		return
	var ci: int = idx
	var label: String = ping_label_text(ci)
	var col: Color = PingRadialDraw.sector_color(ci)
	var target_pos: Vector3 = Vector3.ZERO
	var vp: Viewport = get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cam != null:
		var from: Vector3 = cam.global_position
		var dir: Vector3 = -cam.global_transform.basis.z
		target_pos = from + dir * 12.0
		var w3d: World3D = cam.get_world_3d()
		if w3d != null:
			var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				from,
				from + dir * 60.0,
			)
			var hit: Dictionary = w3d.direct_space_state.intersect_ray(q)
			if not hit.is_empty():
				target_pos = hit.get("position", target_pos) as Vector3
	else:
		var p: Node3D = _get_player()
		if p != null:
			target_pos = p.global_position - p.global_transform.basis.z * 8.0
	_add_ping(target_pos, label, col)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _add_ping(world_pos: Vector3, label: String, col: Color) -> void:
	_active_pings.append({
		"pos": world_pos,
		"label": label,
		"color": col,
		# Authored PingDespawnTime 5.0 (BP_PingActor_ScreenSpaceWidget.json:137;
		# AOSEPingActor.PingDespawnTime OSECore.hpp:1749) -- not the invented 15.0.
		"ttl": 5.0,
	})
	while _active_pings.size() > 6:
		_active_pings.pop_front()


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _tick_active_pings(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for ping: Dictionary in _active_pings:
		var ttl: float = float(ping.get("ttl", 0.0)) - delta
		if ttl > 0.0:
			ping["ttl"] = ttl
			keep.append(ping)
	_active_pings = keep


## Port-only: per-frame HUD update glue (widget anchors cited at public seams/builders)
func _update_world_ping_markers(p: Node3D) -> void:
	if _ping_marker_layer == null:
		return
	var vp: Viewport = get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	var used: int = 0
	if cam != null and vp != null:
		var vp_size: Vector2 = vp.get_visible_rect().size
		for ping: Dictionary in _active_pings:
			var pos: Vector3 = ping.get("pos", Vector3.ZERO) as Vector3
			if cam.is_position_behind(pos):
				continue
			var spos: Vector2 = cam.unproject_position(pos)
			if (spos.x < 16.0
					or spos.x > vp_size.x - 16.0
					or spos.y < 16.0
					or spos.y > vp_size.y - 16.0):
				continue
			var m: Control = _get_ping_marker_node(used)
			used += 1
			m.position = spos - Vector2(56.0, 22.0)
			var lbl: Label = m.get_meta("lbl") as Label
			var col: Color = ping.get("color", Color(0.45, 0.95, 0.92, 0.96)) as Color
			var dist_m: int = int(round(p.global_position.distance_to(pos)))
			if lbl != null:
				var dist_text: String = UIStringsScript.st_template(
					"ST_GeneralUI",
					"Format.Distance",
					"{Distance} m",
					{ "Distance": str(dist_m) },
				)
				lbl.text = "◆ %s (%s)" % [
					str(ping.get("label", UIStringsScript.st_upper("ST_Settings", "Settings.Controls.Ping", "Ping"))), dist_text]
				lbl.add_theme_color_override("font_color", col)
			m.visible = true
	for i: int in range(used, _ping_marker_pool.size()):
		_ping_marker_pool[i].visible = false


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _get_ping_marker_node(idx: int) -> Control:
	while _ping_marker_pool.size() <= idx:
		var box: PanelContainer = PanelContainer.new()
		box.add_theme_stylebox_override(
			"panel",
			ThemeScript.teal_card_style(1, 3, Color(0.02, 0.05, 0.07, 0.78), 4),
		)
		box.custom_minimum_size = Vector2(112, 22)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl: Label = Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		if _sans != null:
			lbl.add_theme_font_override("font", _sans)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(lbl)
		box.set_meta("lbl", lbl)
		_ping_marker_layer.add_child(box)
		_ping_marker_pool.append(box)
	return _ping_marker_pool[idx]


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _close_mission_letter() -> void:
	_letter_open = false
	_set_letter_hud_hidden(false)
	if _letter_root != null:
		_letter_root.visible = false
	Input.mouse_mode = _letter_prev_mouse


## M3 #82: keep the open parchment inside a resized window (the fit caps the
## box to the live viewport; without this a shrink after open re-clips the
## final briefing line exactly as at 04:40–04:55).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_viewport_size_changed() -> void:
	if _letter_open:
		_fit_letter_to_viewport()


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_mission_letter_requested(title: String, intro_text: String) -> void:
	show_mission_letter(title, intro_text)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _on_noise_emitted(
	_origin: Vector3,
	loudness_meters: float,
	source: Node,
	_tag: String,
) -> void:
	if not is_inside_tree():
		return
	# UI5: the bilateral arcs read the player's own noise output only. Guard
	# alerts, door slams and tool hisses must never drive them even when they
	# happen right next to the player, so the source group is the sole authority.
	if source != null and not source.is_in_group("player"):
		return
	# T2-13-B: a zero-loudness event must not flash the arcs.
	if loudness_meters <= 0.0:
		return
	var amp: float = clampf(loudness_meters / 16.0, 0.25, 1.0)
	_soundwave_energy = maxf(_soundwave_energy, amp)


## Shipped map-table order (UI3-06, KF10/S03): label, value, keycap last
## (`DIFFICULTY: NOVICE H`, not `H Difficulty: Novice`). The keycap is the same
## badge, only trailing, so no copy changes and no new string-audit rows.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _add_den_card_row(key_txt: String, label_txt: String, value_txt: String) -> void:
	if _den_card_lines_box == null:
		return
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if label_txt != "":
		var lbl: Label = Label.new()
		lbl.text = label_txt
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override(
			"font_color",
			ThemeScript.TEAL_MUTED if value_txt != "" else ThemeScript.TEAL_TEXT,
		)
		if _sans != null:
			lbl.add_theme_font_override("font", _sans)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(lbl)
	if value_txt != "":
		var val_lbl: Label = Label.new()
		val_lbl.text = value_txt
		val_lbl.add_theme_font_size_override("font_size", 15)
		val_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
		if _serif != null:
			val_lbl.add_theme_font_override("font", _serif)
		val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(val_lbl)
	if key_txt != "":
		row.add_child(ThemeScript.white_keycap(_den_hint_key_glyph(key_txt).to_upper(), 11))
	_den_card_lines_box.add_child(row)


# =============================================================================
# Internal Utilities
# =============================================================================


## INF-C01: defensive font resolution. A leaked HUD torn down after the theme's
## static font cache is released can still shape one frame with a freed face,
## which floods `Parameter "fd" is null`. Every label/font path resolves through
## here so a null or released Font drops to the engine fallback instead.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _live_font(font: Font, fallback: Font = null, expected_fallbacks: int = 0) -> Font:
	if _font_is_usable(font, expected_fallbacks):
		return font
	if _font_is_usable(fallback, expected_fallbacks):
		return fallback
	return ThemeDB.fallback_font


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _font_is_usable(font: Font, expected_fallbacks: int = 0) -> bool:
	if font == null or not is_instance_valid(font):
		return false
	var rids: Array[RID] = font.get_rids()
	if rids.is_empty():
		return false
	for rid: RID in rids:
		if not rid.is_valid():
			return false
	# cleanup_static_caches() clears the shared CJK fallback array in place, so
	# the still-referenced FontFile keeps valid RIDs but loses its TextServer fd.
	# The build-time fallback count is the only observable signal.
	if expected_fallbacks > 0 and font.fallbacks.size() < expected_fallbacks:
		return false
	return true


## Clone each face's fallback array so `_cjk_fallback_cache.clear()` cannot
## empty it through array aliasing (the root cause of the null TextServer fd).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _detach_font_fallbacks() -> void:
	for font_v: Variant in [_sans, _italic, _serif, _typewriter]:
		var font: Font = font_v as Font
		if font != null and is_instance_valid(font):
			font.fallbacks = font.fallbacks.duplicate()


## INF-C01: rebuild a face that a mission-teardown font-cache clear poisoned.
## A fresh FontFile from disk has its own TextServer fd and private fallbacks,
## so it is immune to the shared-cache clear. Only runs when a face is unusable.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _heal_theme_fonts() -> void:
	if not _font_is_usable(_sans, _sans_fallback_expect):
		_sans = _restore_font(ThemeScript.FONT_SANS_PATH)
		_sans_fallback_expect = _sans.fallbacks.size() if _sans != null else 0
	if not _font_is_usable(_italic, _italic_fallback_expect):
		_italic = _restore_font(ThemeScript.FONT_ITALIC_PATH)
		_italic_fallback_expect = _italic.fallbacks.size() if _italic != null else 0
	if not _font_is_usable(_serif, _serif_fallback_expect):
		_serif = _restore_font(ThemeScript.FONT_SERIF_PATH)
		_serif_fallback_expect = _serif.fallbacks.size() if _serif != null else 0
	if not _font_is_usable(_typewriter, _typewriter_fallback_expect):
		_typewriter = _restore_font(ThemeScript.FONT_TYPEWRITER_PATH)
		_typewriter_fallback_expect = _typewriter.fallbacks.size() if _typewriter != null else 0


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _restore_font(path: String) -> Font:
	var face: FontFile = FontFile.new()
	if face.load_dynamic_font(path) != OK:
		return ThemeDB.fallback_font
	var fallbacks: Array[Font] = []
	for fb_path: String in ThemeScript.CJK_FALLBACK_PATHS:
		if not ResourceLoader.exists(fb_path):
			continue
		var fb: FontFile = FontFile.new()
		if fb.load_dynamic_font(fb_path) == OK:
			fallbacks.append(fb)
	face.fallbacks = fallbacks
	return face


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _get_player() -> Node3D:
	if not is_inside_tree():
		return null
	# Prefer the newest group member: a stale mission/arena player can linger
	# in the "player" group when feats transition (T1-13-E: HUD bound the
	# stale first entry and ignored damage on the current player).
	var members: Array[Node] = get_tree().get_nodes_in_group("player")
	if members.is_empty():
		return null
	return members.back() as Node3D


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _toggle_pause() -> void:
	_set_paused(not get_tree().paused)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _set_paused(value: bool) -> void:
	get_tree().paused = value
	if AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.play_ui("open" if value else "back")
	var touch_ui: Node = get_tree().get_first_node_in_group("mobile_touch_ui")
	if touch_ui != null and touch_ui.has_method("clear_input"):
		touch_ui.call("clear_input")
	# Review U2: the stash confirm owns a deposit callback and keeps its own
	# panel open above the HUD. Pausing hides the whole live HUD
	# (_hide_live_hud_for_pause), but the callback stays armed underneath —
	# Enter would fire the deposit through the paused overlay. Resolve it
	# unconfirmed on Pause so it can neither intercept input nor fire later.
	if value:
		_resolve_stash_confirm(false)
	if _pause_root != null:
		_pause_root.visible = value
	if pause_center != null and _pause_root == null:
		pause_center.visible = value
	if value:
		_hide_live_hud_for_pause()
		_refresh_pause_return_rows()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		# W9-P3-C3: the pad enters the management panel on Resume and rings the
		# four authored actions (BPUI_StartMenuOptions).
		if _pause_panel_for_focus != null:
			FocusNavScript.install_and_focus(_pause_panel_for_focus)
	else:
		# Never leave focus behind the hidden panel.
		FocusNavScript.release_if_inside(_pause_panel_for_focus)
		_restore_live_hud_after_pause()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## KF30: the management screen hides the entire live HUD and shows only the
## modal + footer over the darkened world. Snapshot visibility so a resume puts
## every element back exactly as it was (including conditionally hidden ones).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _hide_live_hud_for_pause() -> void:
	if _root == null or _pause_hud_hidden:
		return
	_pause_visibility.clear()
	for c: Node in _root.get_children():
		if c == _pause_root:
			continue
		if c is CanvasItem:
			var ci: CanvasItem = c as CanvasItem
			_pause_visibility[ci] = ci.visible
			ci.visible = false
	_pause_hud_hidden = true


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _restore_live_hud_after_pause() -> void:
	if _root == null or not _pause_hud_hidden:
		return
	for key: Variant in _pause_visibility.keys():
		var ci: CanvasItem = key as CanvasItem
		if ci != null and is_instance_valid(ci):
			ci.visible = bool(_pause_visibility[key])
	_pause_visibility.clear()
	_pause_hud_hidden = false


## Destination of the pause menu's "RETURN TO THIEF'S DEN". The Den hub is
## contract 1 (map thieves_den) inside the mission scene; there is no separate
## Den scene in this port (C3-10 / RE-L-03).
## Port-only: returns port scene constant res://scenes/mission.tscn
func pause_return_scene_path() -> String:
	return DEN_SCENE_PATH


## Leaving a live run for the Den is an abandonment: carried loot is lost, the
## stashed haul is kept (kept_on_capture is STILL_UNVERIFIED — no dump source;
## loot_inventory.gd KEPT_ON_CAPTURE fallback, closer: native payout leg).
## Every failure path owes
## a payout (AGENTS.md), so settle once through the shared payout outbox before
## the scene change. save_system owns the bank; this only calls it.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _settle_run_for_exit() -> Dictionary:
	# Hub exits have no run to settle. The hub is identified by MAP (Den =
	# thieves_den), not by contract order: order 1 is a REAL contract (the
	# default PLAY order) and order 0 is FTUE — both are live missions that
	# owe exactly one payout on abandon (A4-04). The `state != "playing"`
	# clause already covers the pre-run hub case; conflating order<=1 with
	# the hub silently lost every Contract-1/FTUE abandon payout.
	if _payout_applied or GameState.state != "playing":
		return { "applied": false, "banked": 0 }
	if str(GameState.active_map_id) == "thieves_den":
		return { "applied": false, "banked": 0 }
	var payout: Dictionary = LootInventoryScript.build_payout(
		"capture",
		# Wave-3 integration (Lead07 flag): explicit run id so the HUD abandon
		# settle and mission_controller _finish_run share ONE match_id — the
		# fallback claimed_payout_match_id claim can't race a second settler.
		{ "objectives_complete": false, "match_id": GameState.loot_run_id },
	)
	var res: Dictionary = SaveSystem.bank_payout(payout)
	# A4-09: only a bank that actually applied (or was already ledgered as a
	# duplicate by the other settler) may latch exactly-once; a failed write
	# must not silently mark the run settled while the UI claims "banked".
	_payout_applied = bool(res.get("applied", false)) or str(res.get("reason", "")) == "duplicate"
	var out: Dictionary = {
		"applied": bool(res.get("applied", false)),
		"banked": int(res.get("banked", 0)),
		"persisted": bool(res.get("persisted", true)),
		"write_error": int(res.get("write_error", OK)),
		"outbox_error": int(res.get("outbox_error", OK)),
	}
	# PR#459 #55: when BOTH stores failed, bank_payout rolled the in-memory
	# apply back (save_system.gd:2037-2064, reason "write_failed") — nothing
	# reached disk and the match is NOT in the ledger, so a later retry
	# re-banks exactly once. Do not resolve the phase or let the exit path
	# proceed silently: surface it and keep the session for retry. (The
	# one-store-survives case still persists via the staged outbox/profile
	# and settles on next load.)
	if (not bool(out["persisted"])
			and int(out["write_error"]) != OK
			and int(out["outbox_error"]) != OK):
		push_error("[hud] abandon settle not persisted: both stores failed (write_error=%d outbox_error=%d); payout NOT banked — staying in session, retry the exit once writes succeed" % [
			int(out["write_error"]), int(out["outbox_error"])])
		show_stacked_toast("Payout could not be saved — exit blocked. Free disk space / save access, then retry.")
		return out
	GameState.resolve_phase()
	if not bool(out["persisted"]):
		push_error("[hud] abandon settle did not persist (write_error=%d outbox_error=%d); payout stays staged for next load" % [
			int(out["write_error"]), int(out["outbox_error"])])
	return out


## KF028: from the Den hub the return row reads RETURN TO MAIN MENU and
## lands on the start screen (authored Escape.ToMainMenu). From a mission
## map it reads RETURN TO THIEF'S DEN instead (Escape.toThievesDen, below
## ToMainMenu in BPUI_StartMenuOptions slot order). The KF028 still is
## paused in the hub, so it shows the former. Exactly one row is visible,
## gated here on the hub predicate (no port decision needed: both rows and
## their destinations are authored; only the predicate reuses the shipped
## hub definition already in _is_den_hub).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _refresh_pause_return_rows() -> void:
	var in_hub: bool = _is_den_hub()
	if _pause_main_menu_btn != null and is_instance_valid(_pause_main_menu_btn):
		_pause_main_menu_btn.visible = in_hub
	if _pause_den_btn != null and is_instance_valid(_pause_den_btn):
		_pause_den_btn.visible = not in_hub


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _pause_return_to_main_menu() -> void:
	var settle: Dictionary = _settle_run_for_exit()
	if not bool(settle.get("persisted", true)):
		return
	_set_paused(false)
	reset_run_modes_for_hub()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _pause_return_to_den() -> void:
	var settle: Dictionary = _settle_run_for_exit()
	# PR#459 #55: both payout stores failed — stay in the session so the
	# player can retry (the un-banked match re-banks exactly once on retry).
	if not bool(settle.get("persisted", true)):
		return
	_set_paused(false)
	reset_run_modes_for_hub()
	get_tree().change_scene_to_file(pause_return_scene_path())


## C3-02 (ADV03-01): Quit To Desktop / WM-close settle-as-capture.
## STILL_UNVERIFIED (pending native dump): settle the live run as a capture
## (stashed kept, carried forfeited via _settle_run_for_exit) before
## disconnecting and quitting, instead of a bare get_tree().quit() that
## banked 0 and lost the stashed haul too. UE evidence: the BP quit leg is
## DestroySession-only (BP_TATGameInstance ubergraph QuitToMainMenu entry,
## zero UpdateMoney/StashMatchData calls — authored no-bank shape at that
## layer), while the native bodies (ReturnToThievesDen TAT.hpp:9866,
## AuthorityOnEarlyDisconnect :4642) are declarations only, so whether
## native code banks stashed on disconnect/quit is NEEDS UE5 DUMP. The
## settle reuses the shared loot_run_id+ledger, so HUD/mission settles are
## exactly-once at money level.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _quit_to_desktop() -> void:
	var settle: Dictionary = _settle_run_for_exit()
	# PR#459 #55: both payout stores failed — do not quit silently; the
	# stashed payout would have neither a saved profile nor a saved outbox.
	if not bool(settle.get("persisted", true)):
		return
	NetManager.disconnect_net()
	get_tree().quit()


## Post-match Continue: mission_controller has already banked the run, so this
## only returns to the Den hub (contract 1) through the mission scene.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _continue_to_den() -> void:
	reset_run_modes_for_hub()
	# Lane B2 (#335): headless standalone safety. Suite/test HUDs have no live
	# mission/Den context; never change scene outside one.
	if not is_inside_tree():
		return
	if get_tree().get_first_node_in_group("mission") == null:
		return
	get_tree().change_scene_to_file(DEN_SCENE_PATH)


## Shared hub-return mode reset: a run mode (free play or first-class Cleanout)
## must never survive at the Den hub, or the next deploy would inherit it.
## Port-only: run-state reset glue
func reset_run_modes_for_hub() -> void:
	GameState.active_contract_order = 1
	GameState.end_free_play()
	GameState.end_cleanout()
	if GameState.active_map_seed == 0:
		var mid: String = GameState.active_map_id
		if mid == "":
			mid = "thieves_den"
		GameState.active_map_seed = GameState._run_seed_for(mid, 1)
		if GameState.active_map_seed == 0:
			GameState.active_map_seed = 1


## C-4 instrumentation: exact in-tree node counts for the elements the recorded
## client drew twice. One HudScript/one hp_frame is the expected result; the
## recording's doubling is then a render-path question, not a build-path one.
## Port-only: C-4 instrumentation
func debug_hud_counts() -> Dictionary:
	if _root == null:
		return {}
	return {
		"hud_build_id": hud_build_id,
		"root_children": _root.get_child_count(),
		"hp_frames": find_children("HpFrame", "TextureRect", true, false).size(),
		"hp_fills": find_children("HpFill", "TextureRect", true, false).size(),
		"hp_splatters": find_children("HpSplatter", "TextureRect", true, false).size(),
		"objectives": find_children("ObjectivesLabel", "Label", true, false).size(),
		"map_ping_hints": find_children("MapPingHintBar", "HBoxContainer", true, false).size(),
		"hp_frame_builds": _hp_frame_builds,
	}


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _set_prompt(raw: String) -> void:
	if interact_lbl == null:
		return
	var txt: String = raw.strip_edges()
	current_prompt = txt
	if txt == "":
		interact_lbl.text = ""
		if _prompt_keycap != null:
			_prompt_keycap.visible = false
		return
	var key: String = ""
	var rest: String = txt
	if txt.begins_with("["):
		var end: int = txt.find("]")
		if end > 1:
			key = txt.substr(1, end - 1).strip_edges()
			rest = txt.substr(end + 1).strip_edges()
	# Interact is bound to F on KBM (project.godot physical key 70); E is a
	# legacy alias. Lock/close phrasing follows the KF24 door prompts while
	# the test-facing door strings stay intact.
	# #389: consult the live interact glyph instead of hardcoding F (a pad
	# player must see [X], not [F], for an [E]-prefixed prompt).
	if key == "E":
		var glyph: String = InputGlyphs.text("interact")
		if glyph != "":
			key = glyph
	# KF24 door flow: OPEN / CLOSE are the primary prompts. The [HOLD] LOCK
	# secondary is pushed separately by the door's secondary prompt so a pick
	# lock action is never mislabelled as a hold action.
	if rest == "Open Door":
		rest = UIStringsScript.st_upper("ST_Interactables", "PromptOpen", "Open")
	elif rest == "Close Door":
		rest = UIStringsScript.st_upper("ST_Interactables", "PromptClose", "Close")
	if key != "" and _prompt_keycap != null and _prompt_keycap_lbl != null:
		_prompt_keycap_lbl.text = key.to_upper()
		_prompt_keycap.visible = true
	elif _prompt_keycap != null:
		_prompt_keycap.visible = false
	interact_lbl.text = rest.to_upper()
	interact_lbl.visible = true
	if MobileProfile.is_mobile():
		if _prompt_keycap != null:
			_prompt_keycap.visible = false
		interact_lbl.visible = false


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _set_secondary_prompt(raw: String) -> void:
	if _prompt_secondary_lbl == null:
		return
	var txt: String = raw.strip_edges()
	if txt == "" or MobileProfile.is_mobile():
		_prompt_secondary_lbl.text = ""
		_prompt_secondary_lbl.visible = false
		if _prompt_secondary_keycap != null:
			_prompt_secondary_keycap.visible = false
		if _prompt_secondary_row != null:
			_prompt_secondary_row.visible = false
		return
	# KF24: the shipped row draws its own keycap, so the leading `[KEY]` token is
	# the key, not copy. Same treatment as the primary prompt.
	var key: String = ""
	var rest: String = txt
	if txt.begins_with("["):
		var end: int = txt.find("]")
		if end > 1:
			key = txt.substr(1, end - 1).strip_edges()
			rest = txt.substr(end + 1).strip_edges()
	# #389: consult the live interact glyph instead of hardcoding F (a pad
	# player must see [X], not [F], for an [E]-prefixed prompt).
	if key == "E":
		var glyph: String = InputGlyphs.text("interact")
		if glyph != "":
			key = glyph
	if _prompt_secondary_row != null:
		_prompt_secondary_row.visible = true
	if key != "" and _prompt_secondary_keycap != null and _prompt_secondary_keycap_lbl != null:
		_prompt_secondary_keycap_lbl.text = key.to_upper()
		_prompt_secondary_keycap.visible = true
	elif _prompt_secondary_keycap != null:
		_prompt_secondary_keycap.visible = false
	_prompt_secondary_lbl.text = rest.to_upper()
	_prompt_secondary_lbl.visible = true


## Port-only: per-frame HUD update glue (widget anchors cited at public seams/builders)
func _update_fps_overlay() -> void:
	if fps_overlay == null:
		return
	var fps: float = Engine.get_frames_per_second()
	var frame_ms: float = 1000.0 / maxf(fps, 1.0)
	var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objects: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var primitives: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var vram_mb: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1_048_576.0
	var pos_txt: String = "-"
	var p: Node3D = _get_player()
	if p != null:
		pos_txt = "%.1f, %.1f, %.1f" % [
			p.global_position.x,
			p.global_position.y,
			p.global_position.z,
		]
	fps_overlay.text = "FPS %d | %.1f ms | draws %d | objs %d | prims %d\nnodes %d | VRAM %.0f MB | pos %s | %s" % [
		int(round(fps)), frame_ms, draw_calls, objects, primitives, nodes, vram_mb, pos_txt,
		str(contract_data.get("title", "Contract #%d" % GameState.active_contract_order)),
	]


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _tool_icon_for(tool_id: String) -> Texture2D:
	var path: String = str(TOOL_ICON_MAP.get(tool_id, ""))
	if path != "" and ResourceLoader.exists(path):
		return ResourceLoader.load(path) as Texture2D
	return null


## KF03/KF14: the four authored tool slots, from the save's loadout. A slot with
## no tool is not drawn at all (the reference run carries 1, 2 and 4 and has no
## empty third octagon). Unknown ids are kept so a save cannot silently drop a
## tool; the icon resolves through TOOL_ICON_MAP.
## NUI2: bound glyph for hotbar slot `i` (0-based): the authored per-slot
## InputActionIcon renders the key bound to tool_(i+1) on the active device.
## Empty (touch / unbound) falls back to the authored slot digit so slot 4
## keeps its identity when slot 3 is unowned (KF14).
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
static func _hotbar_slot_glyph(i: int, fallback: String) -> String:
	var glyph: String = InputGlyphs.text("tool_%d" % (i + 1)).to_upper()
	return glyph if glyph != "" else fallback


## NUI2: repaint every slot keycap from its bound tool_N action. Called on
## build (via _hotbar_slot_glyph) and on every device swap / rebind through
## _on_input_device_changed — the authored _OnInputHardwareTypeChanged rule.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _refresh_hotbar_keycap_text() -> void:
	var defaults: Array[String] = ["1", "2", "3", "4"]
	for i: int in range(_slot_key_lbls.size()):
		if _slot_key_lbls[i] != null and is_instance_valid(_slot_key_lbls[i]):
			_slot_key_lbls[i].text = _hotbar_slot_glyph(i, defaults[i] if i < defaults.size() else "")


## P5-4 / B2-12g: repaint the Map/Ping hint badges from their bound actions.
## An empty glyph (unbound on the active device, or touch — the port-only
## device with no authored glyph) hides the BADGE instead of leaving an
## empty padded box (ThemeScript.white_keycap with ""). The authored
## BPUI_MapInputBar pairs each badge with its text label; hiding only the
## badge keeps "MAP" / "[HOLD] PING MENU" visible, matching the prompt()
## correct pattern (input_glyphs.gd:211-214: drop the keycap, keep the verb).
## Called on build (end of _build_tool_hotbar) and on every device swap /
## rebind through _on_input_device_changed.
## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _refresh_hint_keycap_text() -> void:
	var map_glyph: String = InputGlyphs.text("map_toggle").to_upper()
	if _hint_map_key_lbl != null:
		_hint_map_key_lbl.text = map_glyph
	if _hint_map_badge != null:
		_hint_map_badge.visible = map_glyph != ""
	var ping_glyph: String = InputGlyphs.text("ping_menu").to_upper()
	if _hint_ping_key_lbl != null:
		_hint_ping_key_lbl.text = ping_glyph
	if _hint_ping_badge != null:
		_hint_ping_badge.visible = ping_glyph != ""


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _loadout_tool_ids() -> Array[String]:
	# 05-48: seed from the per-thief equipped loadout (the wardrobe-written
	# `equipped_loadout[thief].tools`), not the never-written top-level
	# `data["tools"]` key that forced a hardcoded Spider seed on every thief.
	var thief_id: String = str(GameState.thief_id) if GameState != null else "spider"
	var out: Array[String] = ["zipwire", "smoke_bomb", "", "vistara_diamond"]
	if SaveSystem != null and SaveSystem.has_method("get_loadout"):
		var lo: Dictionary = SaveSystem.get_loadout(thief_id) as Dictionary
		var tools_v: Variant = lo.get("tools", [])
		if tools_v is Array:
			var tools: Array = tools_v as Array
			for i: int in range(out.size()):
				out[i] = str(tools[i]).strip_edges() if i < tools.size() else ""
	return out


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _tex_rect(path: String, min_sz: Vector2) -> TextureRect:
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = ResourceLoader.load(path) as Texture2D
	if tex == null:
		return null
	var tr: TextureRect = TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture = tex
	tr.custom_minimum_size = min_sz
	tr.offset_right = min_sz.x
	tr.offset_bottom = min_sz.y
	tr.size = min_sz
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Port-only: HUD-internal helper (no direct shipped counterpart; anchors at public seams)
func _tex_rect_full(path: String) -> TextureRect:
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = ResourceLoader.load(path) as Texture2D
	if tex == null:
		return null
	var tr: TextureRect = TextureRect.new()
	tr.texture = tex
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
