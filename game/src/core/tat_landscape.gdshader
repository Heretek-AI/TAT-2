shader_type spatial;
// Real TAT landscape layer blend. Each LandscapeComponent has up to two
// weightmaps and WeightmapLayerAllocations parsed from the cooked UE map; the
// runtime maps each layer name to the extracted layer texture and blends by
// channel. Layers without a recovered texture are skipped, and the remaining
// weights are normalized. LandscapeVisibilityLayerInfo is used to discard
// authored holes instead of inventing geometry.
render_mode cull_back, diffuse_burley;

uniform sampler2D weightmap : filter_linear, repeat_disable;
uniform sampler2D weightmap_1 : filter_linear, repeat_disable;
uniform sampler2D layer_tex_0 : source_color, repeat_enable;
uniform sampler2D layer_tex_1 : source_color, repeat_enable;
uniform sampler2D layer_tex_2 : source_color, repeat_enable;
uniform sampler2D layer_tex_3 : source_color, repeat_enable;
uniform sampler2D layer_tex_4 : source_color, repeat_enable;
uniform int layer_channel_0 = -1;
uniform int layer_channel_1 = -1;
uniform int layer_channel_2 = -1;
uniform int layer_channel_3 = -1;
uniform int layer_channel_4 = -1;
uniform int layer_tex_idx_0 = 0;
uniform int layer_tex_idx_1 = 0;
uniform int layer_tex_idx_2 = 0;
uniform int layer_tex_idx_3 = 0;
uniform int layer_tex_idx_4 = 0;
uniform int visibility_tex_idx = -1;
uniform int visibility_channel = -1;
uniform int puddle_tex_idx = 0;
uniform int puddle_channel = -1;
uniform int groundwet_tex_idx = 0;
uniform int groundwet_channel = -1;
uniform sampler2D puddle_normal : hint_normal, repeat_enable;
uniform sampler2D puddle_opacity : filter_linear, repeat_enable;
// Visibility-mask controls. `discard_holes` is the authored rule (UE stores
// 1 = hole) and stays 1.0 in the default `discard` mode. `sample_mask` lets
// the loader turn the read off entirely (`TAT2_LANDSCAPE_MASK=off`), and
// `mask_raw_view` renders the raw mask red (hole) / green (visible) for the
// `raw` A/B. The defaults are the shipped discard path so a material built
// without the loader (tests, VFX) keeps the authored behaviour.
uniform float discard_holes = 1.0;
uniform float sample_mask = 1.0;
uniform float mask_raw_view = 0.0;
uniform float uv_scale = 12.0;
uniform vec3 fallback_color : source_color = vec3(0.42, 0.42, 0.40);
// Components whose authored weights never reach a colour layer (the Guildhall
// gate approach is puddle-only, so total stays 0) used to render flat grey.
// The loader opts a map into a real surface texture here; fallback_color stays
// the grey/dirt default for every other map.
uniform sampler2D fallback_tex : source_color, filter_linear, repeat_enable;
uniform float fallback_tex_on = 0.0;
// Optional normal for the fallback surface (Guildhall road bricks). Off for
// every other map so its fallback_color path keeps the flat default.
uniform sampler2D fallback_normal : hint_normal, repeat_enable;
uniform float fallback_normal_on = 0.0;

float channel_value(vec4 w, int channel) {
	if (channel == 0) {
		return w.r;
	}
	if (channel == 1) {
		return w.g;
	}
	if (channel == 2) {
		return w.b;
	}
	if (channel == 3) {
		return w.a;
	}
	return 0.0;
}

// Explicit index mapping: only the two extracted weightmaps are bound.
// Unknown indices (2, 3, negatives) yield zero weight rather than silently
// reading a wrong weightmap.
vec4 weight_at(int tex_idx, vec2 uv) {
	if (tex_idx == 0) {
		return texture(weightmap, uv);
	}
	if (tex_idx == 1) {
		return texture(weightmap_1, uv);
	}
	return vec4(0.0);
}

void fragment() {
	// UE LandscapeVisibilityLayerInfo stores 1 = hole/invisible. The old test
	// was inverted (vis < 0.5), and Guildhall forced discard_holes=0 to hide
	// the resulting solid elevated shell. Fail safe to 0 (no discard) when a
	// component has no mask; discard only authored holes (vis > 0.5).
	// `TAT2_LANDSCAPE_MASK=discard|raw|off` is a loader diagnostic, not a
	// second convention: discard is the shipped rule, raw shows the mask
	// without discarding, off skips the read.
	float vis = 0.0;
	if (sample_mask > 0.5 && visibility_tex_idx >= 0 && visibility_channel >= 0) {
		vis = channel_value(weight_at(visibility_tex_idx, UV), visibility_channel);
	}
	vec3 col = vec3(0.0);
	float total = 0.0;

	if (layer_channel_0 >= 0) {
		float wt = channel_value(weight_at(layer_tex_idx_0, UV), layer_channel_0);
		col += texture(layer_tex_0, UV * uv_scale).rgb * wt;
		total += wt;
	}
	if (layer_channel_1 >= 0) {
		float wt = channel_value(weight_at(layer_tex_idx_1, UV), layer_channel_1);
		col += texture(layer_tex_1, UV * uv_scale).rgb * wt;
		total += wt;
	}
	if (layer_channel_2 >= 0) {
		float wt = channel_value(weight_at(layer_tex_idx_2, UV), layer_channel_2);
		col += texture(layer_tex_2, UV * uv_scale).rgb * wt;
		total += wt;
	}
	if (layer_channel_3 >= 0) {
		float wt = channel_value(weight_at(layer_tex_idx_3, UV), layer_channel_3);
		col += texture(layer_tex_3, UV * uv_scale).rgb * wt;
		total += wt;
	}
	if (layer_channel_4 >= 0) {
		float wt = channel_value(weight_at(layer_tex_idx_4, UV), layer_channel_4);
		col += texture(layer_tex_4, UV * uv_scale).rgb * wt;
		total += wt;
	}

	if (discard_holes > 0.5 && vis > 0.5) {
		discard;
	}
	float puddle = 0.0;
	float groundwet = 0.0;
	if (puddle_channel >= 0) {
		float pw = channel_value(weight_at(puddle_tex_idx, UV), puddle_channel);
		if (pw > 0.001) {
			float op = texture(puddle_opacity, UV * uv_scale).r;
			puddle = clamp(pw * op, 0.0, 1.0);
			// H-M02: mix toward wet*total, NOT wet*max(total, 1.0). The sum
			// is divided by total below, so mix(col, wet, k)/total would need
			// a pre-scaled target: mix(col, wet*total, k)/total ==
			// mix(col/total, wet, k). The old max() left the puddle tint
			// divided by total on 0.001 < total < 1.0 (up to 1000x too
			// bright) while total >= 1.0 was already exact.
			col = mix(col, vec3(0.035, 0.045, 0.060) * total, puddle * 0.85);
			NORMAL_MAP = texture(puddle_normal, UV * uv_scale).rgb;
			NORMAL_MAP_DEPTH = puddle * 0.25;
		}
	}
	if (groundwet_channel >= 0) {
		groundwet = channel_value(weight_at(groundwet_tex_idx, UV), groundwet_channel);
		col *= (1.0 - groundwet * 0.18);
	}
	if (total > 0.001) {
		ALBEDO = col / total;
	} else if (puddle > 0.001) {
		// Zero-weight but puddled: keep the authored wet tint instead of the
		// flat grey fallback.
		ALBEDO = vec3(0.035, 0.045, 0.060);
	} else if (fallback_tex_on > 0.5) {
		ALBEDO = texture(fallback_tex, UV * uv_scale).rgb;
		if (fallback_normal_on > 0.5) {
			NORMAL_MAP = texture(fallback_normal, UV * uv_scale).rgb;
			NORMAL_MAP_DEPTH = 0.7;
		}
	} else {
		ALBEDO = fallback_color;
	}
	float base_rough = mix(0.9, 0.42, groundwet);
	ROUGHNESS = mix(base_rough, 0.04, puddle);
	SPECULAR = mix(0.5, 0.85, max(puddle, groundwet * 0.4));
	// The authored road bricks are a rougher, less specular surface than the
	// weighted landscape average; apply only to the zero-weight fallback.
	if (total <= 0.001 && puddle <= 0.001 && fallback_tex_on > 0.5) {
		ROUGHNESS = 0.52;
		SPECULAR = 0.80;
	}
	if (mask_raw_view > 0.5) {
		// `TAT2_LANDSCAPE_MASK=raw` A/B: show the sampled mask instead of the
		// blended surface. Red = authored hole (vis > 0.5), green = visible.
		// A component with no visibility layer samples 0 and reads green,
		// which is the fail-safe path the data assertion checks.
		ALBEDO = mix(vec3(0.10, 0.55, 0.12), vec3(0.75, 0.08, 0.08), step(0.5, vis));
		ROUGHNESS = 0.9;
		SPECULAR = 0.0;
	}
}
