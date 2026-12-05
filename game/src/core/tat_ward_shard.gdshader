shader_type spatial;
// APPROX_SHADER (HL-1, KF28): authored purple crystalline ward surface.
//
// The geometry is the shipped `SM_BlockerWard_4m_A/B` / `8m_A/B/C` shard
// cluster (376 instances in the Guildhall level): the cooked
// `M_BlockerWard` graph itself was not decompiled, so this shader carries the
// authored parameters that ARE recovered from the dump:
//   * colour   — BP_WardZone_Base.WardColor is Class'Color' (sRGB bytes). The
//                base default is #FF4DFD (255, 77, 253) and the MI_BlockerWard
//                EmissiveColor vector is (1.0, 0.1307, 0.7967); the reference
//                KF28 ward reads purple, so the ACTIVE tint defaults to the
//                base purple (pinned by probe_p1_ward: #FF4DFD raw bytes).
//   * per-instance MID — every one of the 305 Guildhall `BP_WardZone_Blocker`
//                instances saves a `BlockerWardDynMat` MID (parent
//                MI_BlockerWard) with EmissiveColor Hex 7DFFB2 = linear
//                (0.2051, 1.0, 0.4452): 0x7D = 125/255 = 0.490 sRGB decodes
//                to ~0.205 linear, 0xB2 = 178/255 = 0.698 sRGB to ~0.445
//                linear (H-M04 proof). That is the authored per-instance tint.
//                `idle_tint` carries it (linear, NO `source_color` hint) and
//                `activation` blends it toward the active purple; the 1.0
//                default preserves the pinned purple-active look while the
//                MID value is consumable per instance without inventing a
//                colour. Driving `activation` from ward state (idle green ->
//                active purple) is a caller-side follow-up in ward_zone.gd,
//                which this lane does not own.
//   * emissive — MI_BlockerWard "Emissive Intensity" 1.0 (master M 2.0).
//   * fresnel  — M_BlockerWard Fresnel_Parameter (1.0, 0.04, 2.0, 0.0);
//                base 0.04, exponent 2.0.
//   * blend    — EBlendMode::BLEND_TranslucentGreyTransmittance, unlit,
//                two-sided-ish crystal facets.
// The M_BlockerWard normal-wave scroll (T_GlassWavesA_N, BaseX 0.0075 /
// BaseY -0.01) is represented by a low-amplitude object-space shimmer rather
// than a second sampler, so the shader stays valid on every backend and the
// facet read comes from the authored geometry, not from a texture guess.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec4 ward_color : source_color = vec4(1.0, 0.302, 0.992, 1.0);
uniform vec3 idle_tint = vec3(0.2051, 1.0, 0.4452);
uniform float activation : hint_range(0.0, 1.0) = 1.0;
uniform float emissive_energy = 1.0;
uniform float fresnel_base = 0.04;
uniform float fresnel_power = 2.0;
uniform float alpha_base = 0.78;
uniform float shimmer_speed = 0.7;
uniform float facet_gain = 0.55;

varying vec3 obj_pos;

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float rim = pow(1.0 - ndv, fresnel_power);
	float shimmer = 0.94 + 0.06 * sin(TIME * shimmer_speed * 6.2831853 + obj_pos.y * 2.1);
	// Object-space band gives neighbouring shards distinct brightness without
	// re-rolling as the camera turns (the T08 lesson on view-space hashing).
	float band = 0.5 + 0.5 * sin(obj_pos.y * 7.0 + obj_pos.z * 4.0);
	// H-M04: per-instance MID tint. `activation` 1.0 = active purple
	// (ward_color, the pinned default); 0.0 = the authored MID green.
	// The default keeps every live pixel byte-identical.
	vec3 tint_rgb = mix(idle_tint, ward_color.rgb, clamp(activation, 0.0, 1.0));
	vec3 body = tint_rgb * emissive_energy * (0.72 + facet_gain * band) * shimmer;
	// Authored fresnel base + rim: bright facet edges.
	body += mix(tint_rgb, vec3(1.0), 0.55) * (fresnel_base + rim) * emissive_energy;
	ALBEDO = body;
	ALPHA = clamp(alpha_base * (0.62 + 0.30 * band) * (0.85 + 0.25 * rim), 0.0, 1.0);
}
