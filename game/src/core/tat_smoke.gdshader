shader_type spatial;
// APPROX_SHADER / REFERENCE_MATCHED (HL-1, KF20): opaque grey-white billowing
// smoke puffs on the grand stairs. The compiled Niagara system (NS_SmokeBomb)
// was NOT decompiled; this is a procedural soft-puff stand-in: view-facing
// body mask keeps the puff core opaque and feathers the silhouette so layered
// GPUParticles3D spheres read as one billowing cloud instead of hard balls.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

uniform vec4 smoke_tint : source_color = vec4(0.86, 0.88, 0.91, 1.0);
uniform float body_power = 1.7;
uniform float density = 0.92;
uniform float glow = 0.07;
uniform float lump_scale = 3.1;
uniform float drift_speed = 0.32;
// #356 (KF042): the Steam plume core is opaque and warm lantern-lit. The old
// 0.62 hard alpha cap kept the core see-through and the unshaded cool tint
// read flat grey, so the ceiling rises to 0.95 and a warm rim term tints the
// silhouette toward lantern light while the core keeps the cool body tint.
uniform float alpha_ceiling = 0.95;
uniform vec3 warm_rim_color : source_color = vec3(1.0, 0.82, 0.58);
uniform float warm_rim_strength = 0.55;
uniform float warm_rim_power = 2.0;

varying vec3 obj_pos;

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float body = pow(ndv, body_power);
	// Slow internal lumpiness so the layered spheres do not read as copies.
	float lump_a = sin(obj_pos.x * lump_scale + TIME * drift_speed);
	float lump_b = sin(obj_pos.y * (lump_scale * 0.73) - TIME * drift_speed * 0.7);
	float lump = 0.84 + 0.16 * lump_a * lump_b;
	float particle_alpha = clamp(COLOR.a, 0.0, 1.0);
	// Authored TAT smoke materials are MSM_Unlit. diffuse_lambert made the
	// same plume black in the Den (ambient 0.04) and white in Guildhall (1.0),
	// so the warm lantern light of KF042 is faked here: the rim (ndv near 0)
	// warms toward warm_rim_color, the facing core keeps the body tint.
	float rim = pow(1.0 - ndv, warm_rim_power);
	vec3 lit_tint = mix(smoke_tint.rgb * lump, warm_rim_color * lump, rim * warm_rim_strength);
	ALBEDO = lit_tint;
	ALPHA = clamp(smoke_tint.a * density * body * particle_alpha, 0.0, alpha_ceiling);
	EMISSION = lit_tint * glow * particle_alpha;
}
