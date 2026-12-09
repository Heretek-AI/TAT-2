shader_type spatial;
// Level Niagara billboard (T12-VFX).
//
// One instanced quad per authored placement, one MultiMesh per (system, 32 m
// chunk). Per instance:
//   * translation from the authored placement,
//   * XY scale from the authored placement scale x the authored User.Scale
//     parameter (default 1,1),
//   * tint from the authored user colour (candle Color1, turret EffectColor,
//     beam EffectColor...) packed into the MultiMesh custom data.
// The renderer samples the resolved authored sprite when the measured mask table
// says it is a usable soft mask (sprite_masks.gd); otherwise the procedural
// radial falloff is the fallback. No branch of this shader guesses a colour from
// the system's name. H-M01: `tint` below is the per-system authored LINEAR user
// colour (candle Color1, turret EffectColor...) and carries NO `source_color`
// hint, so the default (white, decode-invariant) matches the linear values
// the loader sets at runtime. `sprite_tex` keeps `source_color`: the resolved
// sprites are authored sRGB PNGs, and the hint is their sRGB decode.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform sampler2D sprite_tex : source_color, filter_linear, repeat_disable;
uniform bool use_sprite = false;
// Sprint Wave-3 W5: FluidNinja SubUV density atlases (candle flames).
// The billboard samples one animated cell of an HxV grid; luminance is
// the mask (density is opaque, RGB carries no colour). Playback mirrors
// the authored instance scalars (PlaySpeed, CustomTimeOffset); the
// per-instance phase keeps sibling candles out of sync.
uniform bool use_subuv = false;
uniform vec2 subuv_grid = vec2(8.0, 8.0);
uniform bool subuv_luminance_mask = true;
uniform float subuv_play_speed = 3.0;
uniform float subuv_time_offset = 0.0;
uniform float subuv_emissive_strength = 0.5;
// Per-system authored material tint (or the counted family fallback). The
// per-instance custom data multiplies it.
uniform vec4 tint = vec4(1.0, 1.0, 1.0, 1.0);
uniform float base_size : hint_range(0.005, 4.0) = 0.12;
uniform float pulse_speed : hint_range(0.0, 8.0) = 2.4;
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.35;
// Single global additive HDR lift so authored linear colours survive the tonemap.
uniform float hdr_gain : hint_range(0.5, 4.0) = 2.0;
// CR T23: authored mesh renderers keep their full instance transform; only
// QuadMesh sprite fallbacks take the camera-facing billboard path.
uniform bool use_billboard = true;

varying float phase;
varying vec4 inst_tint;

void vertex() {
	phase = float(INSTANCE_ID) * 0.6180339;
	inst_tint = INSTANCE_CUSTOM;
	float pulse = 1.0 + pulse_amount * sin(TIME * pulse_speed + phase * 6.28318);
	if (use_billboard) {
		// Authored per-instance XY scale is carried by the instance basis; read
		// it before the camera-facing basis replaces it.
		vec2 inst_scale = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
		// Godot 4 has no `billboard` render mode: build the camera-facing basis
		// while keeping the instance translation from MODEL_MATRIX.
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]
		);
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
		VERTEX.xy *= base_size * inst_scale * pulse;
	}
	// else: authored mesh path — keep MODEL_MATRIX (rotation + full XYZ scale).
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float core = clamp(1.0 - d, 0.0, 1.0);
	vec4 c = tint * inst_tint;
	float mask = core * core;
	vec3 sprite_rgb = vec3(1.0);
	if (use_sprite) {
		vec2 suv = UV;
		if (use_subuv) {
			// Animated cell: authored PlaySpeed over the padded phase so
			// instances offset like the cooked playback. TIME-based index
			// matches the FluidNinja free-run (no per-particle age).
			float cells = subuv_grid.x * subuv_grid.y;
			float t = TIME * subuv_play_speed + subuv_time_offset + phase * cells;
			float idx = mod(floor(t), cells);
			vec2 cell = vec2(mod(idx, subuv_grid.x), floor(idx / subuv_grid.x));
			// Whole-cell sampling (W5 live A/B verdict): the authored
			// FluidNinja playback already frames each flame inside its
			// cell; crop/centroid remaps displaced flames below wicks.
			// The producer wick-lift (level_loader) seats the origin;
			// the cell content is sampled verbatim.
			vec2 cell_uv = UV;
			suv = (cell + cell_uv) / subuv_grid;
		}
		vec4 s = texture(sprite_tex, suv);
		if (use_subuv && subuv_luminance_mask) {
			// Density atlas: luminance is shape, authored tint is colour.
			float lum = dot(s.rgb, vec3(0.2126, 0.7152, 0.0722));
			mask = clamp(lum * 2.2, 0.0, 1.0);
			sprite_rgb = vec3(1.0);
		} else {
			mask = s.a;
			sprite_rgb = s.rgb;
		}
	}
	float shimmer = 0.82 + 0.18 * sin(TIME * pulse_speed * 1.7 + phase * 6.28318);
	ALBEDO = c.rgb * hdr_gain * sprite_rgb * shimmer;
	if (use_subuv) {
		ALBEDO *= max(subuv_emissive_strength, 0.05) * 2.0;
	}
	ALPHA = mask * c.a;
}
