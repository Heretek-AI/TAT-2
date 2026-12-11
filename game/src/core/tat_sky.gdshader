shader_type sky;
// TAT-2 real night sky. Gradient + moon disc + sparse stars + horizon cloud
// haze, all driven by the extracted BP_WeatherPreset_* JSON values (see
// weather_visuals.gd for the UE -> Godot value mapping).
//
// APPROXIMATIONS (labelled, no fake art): the star field is a procedural hash
// sparkle (no star catalogue was recovered from cooking); the cloud term is a
// horizon haze band tinted by ONE moonlit cloud colour derived from
// sky.cloud_color (the volumetric cloud materials were not recovered, only
// their color/opacity scalars); coverage and opacity are separate terms
// (coverage -> FBM threshold, opacity -> alpha); the moon disc projects the
// real T_Moon_D lunar panorama onto the visible hemisphere (equirectangular
// atan/acos UV with nz >= 0, which keeps atan inside [-pi/2, pi/2] so there is
// no seam), and anti-aliases the disc edge over about 2% of the disc radius
// (the AA band is max(1.5 pixel-widths, (1 - cos_r) * 0.02), so the relative
// floor survives the small 2.1 degree preset instead of being swamped).
//
// Moon constants extracted from the cooked MI_Moon_Base material:
//   Fresnel Base Reflect Fraction 0.22, Fresnel Exponent In 2.9,
//   Light Brighness 1.5, Light/Shadow Contrast -0.51,
//   Light X Position 0.26, Light Y Position -0.476.
// Constants chosen by us, not extracted:
//   the 0.6 limb-darkening weight (the extracted Fresnel Opacity is 1.0 and is
//   the material's opacity, not a darkening weight); the 0.65 phase mix; the
//   1.2 z component of the light vector; and the sign convention of the X/Y
//   light positions, which is inferred from UV-space positions and NOT
//   verified against the cooked graph.
// The phase vector may place the highlight low on the disc; confirm this in
// the visual QA capture.

uniform vec3 horizon_color = vec3(0.0);
uniform vec3 zenith_color = vec3(0.0);
uniform float sky_radiance_scale = 1.0;
// Authored sun/moon-height t for the curve path (BP RefreshMaterial
// stmt10 MapRangeUnclamped(Pitch,0,-90,0,1); weather_visuals uploads
// -pitch/90). The authored-var alternative ("Sun / Moon height" CDO)
// is not emitted by parse_weather.py yet pets/harness note + REF4 — see
// weather_visuals make_sky. DXIL evidence11: single funnel, no graph branch.
uniform float sky_sun_height = 0.0;
// Sprint Wave-3 W2 (audit 04 P0): authored sky gradient.
// UE truth (re_validation 04-2/04-45/04-46): in BP_WeatherPreset_Base_Skybox
// RefreshMaterial, the curve path evaluates the per-slot curves at
// SUN-HEIGHT t and sets ABSOLUTE colours on the MID -- "Horizon color"
// (stmt 31), "Zenith color" (stmt 34) and "Cloud color" (stmt 37). There
// is no blend weight, no multiply and no view-direction mapping in BP;
// any view-dir.y mapping would live in the M_Sky graph, whose semantics
// are TERMINAL STILL_UNVERIFIED (04-50: the cooked expression graph is
// absent from both dump routes). Computed falloff in that curve path is
// Lerp(3.0, 7.0, |sun height|) in RefreshMaterial vs Lerp(3.0, 8.0, ...)
// in UpdateSunDirection -- the 7-vs-8 drift between the two authored
// functions is flagged and unresolved. The AUTHORED "Horizon Falloff"
// instance var is consumed only in the FLAT branch (stmts 72-75 set
// Horizon/Zenith/Overall/Cloud from instance vars): Base 3.0,
// Gloomy/HeavyRain 0.848437. The Godot enabled branch below now evaluates
// the uploaded gradient at sky_sun_height (BP stmt30 path) through the
// DXIL-proven single funnel (:241-243); the zenith endpoint still blends
// toward the flat zenith uniform because the producer emits ONE gradient
// (parse_weather.py _sky_gradient_keys) for BP's three per-slot curves
// (04-48) — a producer-emit gap, not a tuned approximation.
// Channels are uploaded as two vec4s of times plus two vec3s of values
// per channel; sky_gradient_enabled=0 falls back to the flat-branch
// horizon_falloff pow shape (the authored falloff as exponent here).
// Defaults are neutral fail-closed zeros (04-4): a failed upload renders
// black under the disabled branch, never stale gloomy-baked keys.
// horizon_falloff defaults to 3.0 (BP_WeatherPreset_Base_Skybox CDO /
// M_Sky parameter default), not Gloomy's 0.848437.
uniform float horizon_falloff = 3.0;
uniform float sky_gradient_enabled = 0.0;
uniform vec4 sky_grad_t0 = vec4(0.0);
uniform vec4 sky_grad_t1 = vec4(0.0);
uniform vec3 sky_grad_r0 = vec3(0.0);
uniform vec3 sky_grad_r1 = vec3(0.0);
uniform vec3 sky_grad_g0 = vec3(0.0);
uniform vec3 sky_grad_g1 = vec3(0.0);
uniform vec3 sky_grad_b0 = vec3(0.0);
uniform vec3 sky_grad_b1 = vec3(0.0);
// RichCurve tangents per channel (04-3): arrive0/arrive1 carry keys 0-2 /
// 3-5 arrive tangents, leave0/leave1 the matching leave tangents.
// Linear flags pack START-key interp per segment (1.0 = plain lerp;
// CR457: UE stores InterpMode on the key that STARTS a segment, cf.
// game_data.gd _eval_keys):
// linear0 = segments starting at keys 0,1,2; linear1 = keys 3,4,pad.
// The terminal key's flag is never read (no segment starts there).
uniform vec3 sky_grad_r_arrive0 = vec3(0.0);
uniform vec3 sky_grad_r_arrive1 = vec3(0.0);
uniform vec3 sky_grad_r_leave0 = vec3(0.0);
uniform vec3 sky_grad_r_leave1 = vec3(0.0);
uniform vec3 sky_grad_r_linear0 = vec3(0.0);
uniform vec3 sky_grad_r_linear1 = vec3(0.0);
uniform vec3 sky_grad_g_arrive0 = vec3(0.0);
uniform vec3 sky_grad_g_arrive1 = vec3(0.0);
uniform vec3 sky_grad_g_leave0 = vec3(0.0);
uniform vec3 sky_grad_g_leave1 = vec3(0.0);
uniform vec3 sky_grad_g_linear0 = vec3(0.0);
uniform vec3 sky_grad_g_linear1 = vec3(0.0);
uniform vec3 sky_grad_b_arrive0 = vec3(0.0);
uniform vec3 sky_grad_b_arrive1 = vec3(0.0);
uniform vec3 sky_grad_b_leave0 = vec3(0.0);
uniform vec3 sky_grad_b_leave1 = vec3(0.0);
uniform vec3 sky_grad_b_linear0 = vec3(0.0);
uniform vec3 sky_grad_b_linear1 = vec3(0.0);

// Cubic Bezier (RichCurve) segment evaluation (04-3): UE eval is the
// Hermite-equivalent Bezier with p1 = p0 + leave_tangent_i * diff / 3 and
// p2 = p3 - arrive_tangent_{i+1} * diff / 3 (non-weighted branch), where
// diff is the segment TIME interval and p0/p3 are the key VALUES.
// Segments whose STARTING key interp is "Linear" use plain lerp instead.
float _sky_grad_segment(
		float t, float xa, float xb, float va, float vb,
		float leave_a, float arrive_b, float start_linear) {
	float diff = xb - xa;
	if (abs(diff) < 0.000001) {
		return vb;
	}
	float s = clamp((t - xa) / diff, 0.0, 1.0);
	if (start_linear > 0.5) {
		return mix(va, vb, s);
	}
	float p1 = va + leave_a * diff / 3.0;
	float p2 = vb - arrive_b * diff / 3.0;
	float u = 1.0 - s;
	return u * u * u * va
		+ 3.0 * u * u * s * p1
		+ 3.0 * u * s * s * p2
		+ s * s * s * vb;
}

float _sky_grad_channel(
		float t, vec3 v0, vec3 v1,
		vec3 a0, vec3 a1, vec3 l0, vec3 l1,
		vec3 lin0, vec3 lin1) {
	float x0 = sky_grad_t0.x; float x1 = sky_grad_t0.y;
	float x2 = sky_grad_t0.z; float x3 = sky_grad_t0.w;
	float x4 = sky_grad_t1.x; float x5 = sky_grad_t1.y;
	if (t <= x0) return v0.x;
	if (t <= x1) {
		return _sky_grad_segment(t, x0, x1, v0.x, v0.y, l0.x, a0.y, lin0.x);
	}
	if (t <= x2) {
		return _sky_grad_segment(t, x1, x2, v0.y, v0.z, l0.y, a0.z, lin0.y);
	}
	if (t <= x3) {
		return _sky_grad_segment(t, x2, x3, v0.z, v1.x, l0.z, a1.x, lin0.z);
	}
	if (t <= x4) {
		return _sky_grad_segment(t, x3, x4, v1.x, v1.y, l1.x, a1.y, lin1.x);
	}
	if (t <= x5) {
		return _sky_grad_segment(t, x4, x5, v1.y, v1.z, l1.y, a1.z, lin1.y);
	}
	return v1.z;
}

vec3 _sky_gradient(float t) {
	return vec3(
		_sky_grad_channel(
			t, sky_grad_r0, sky_grad_r1,
			sky_grad_r_arrive0, sky_grad_r_arrive1,
			sky_grad_r_leave0, sky_grad_r_leave1,
			sky_grad_r_linear0, sky_grad_r_linear1),
		_sky_grad_channel(
			t, sky_grad_g0, sky_grad_g1,
			sky_grad_g_arrive0, sky_grad_g_arrive1,
			sky_grad_g_leave0, sky_grad_g_leave1,
			sky_grad_g_linear0, sky_grad_g_linear1),
		_sky_grad_channel(
			t, sky_grad_b0, sky_grad_b1,
			sky_grad_b_arrive0, sky_grad_b_arrive1,
			sky_grad_b_leave0, sky_grad_b_leave1,
			sky_grad_b_linear0, sky_grad_b_linear1));
}
uniform vec3 moon_direction = vec3(0.0, 1.0, 0.0);
uniform float moon_angular_radius = 0.0524;
uniform float moon_visible = 1.0;
uniform sampler2D moon_texture : source_color;
uniform vec3 moon_color = vec3(1.0, 1.0, 1.0);
uniform float moon_energy = 1.0;
uniform float moon_halo_strength = 0.0;
uniform float star_amount = 0.0;
uniform vec3 cloud_color = vec3(0.2, 0.2, 0.25);
uniform float cloud_haze = 0.0;
uniform float cloud_coverage = 0.45;
// Outdoor horizon haze floor (weather_visuals.gd). One moonlit haze colour
// shared by the horizon band; strength is 0 for indoor presets (the Den sky is
// a window pane). Horizon-weighted, so the authored zenith gradient survives.
uniform vec3 horizon_haze_color = vec3(0.12, 0.13, 0.15);
uniform float horizon_haze = 0.0;
// APPROXIMATE warm SkyAtmosphere/fog veil. LINEAR radiance, uploaded before
// Environment.background_energy_multiplier; deliberately NOT multiplied by
// sky_radiance_scale (that scale belongs to the authored M_Sky gradient only).
uniform vec3 haze_color = vec3(0.0520, 0.0400, 0.0280);
uniform float haze_amount = 0.0;
uniform float haze_height_falloff = 0.0;

float _hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float _hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float _vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = _hash12(i);
	float b = _hash12(i + vec2(1.0, 0.0));
	float c = _hash12(i + vec2(0.0, 1.0));
	float d = _hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// R3 APPROXIMATE stand-in for cooked MI_VolumetricCloud_* (expressionless cooked graph).
float _fbm4(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += a * _vnoise2(p);
		p = rot * p * 2.03 + vec2(17.1, 31.7);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 moon_fwd = normalize(moon_direction);
	float up = dir.y;
	// Sprint Wave-3 W2 (audit 04 P0): the authored gradient. When the
	// preset ships C_Sky_Gradient keys, BP evaluates them at sun-height
	// (stmts 31/34/37, absolute colours); the DXIL funnel below blends
	// that absolute sample toward the zenith uniform with weight w.
	vec3 h_scaled = horizon_color * sky_radiance_scale;
	vec3 z_scaled = zenith_color * sky_radiance_scale;
	vec3 col;
	// DXIL-proven M_Sky funnel (evidence11, PS entry3297; FRESH-04-05):
	//   t = 1 - Saturate(Dot(dir, up)); w = (t <= 2^-25) ? 0 :
	//   Exp(Log(t) * HorizonFalloff); w = Saturate(w);
	//   out = base + (target - base) * w
	// HorizonFalloff is the exponent on t; the result is the saturated
	// lerp weight. No colour multiply, no exponent guard (guard is on t).
	float t = 1.0 - clamp(dot(dir, vec3(0.0, 1.0, 0.0)), 0.0, 1.0);
	float w = (t <= 2.98023223876953125e-08) ? 0.0 : exp(log(t) * horizon_falloff);
	w = clamp(w, 0.0, 1.0);
	if (sky_gradient_enabled > 0.5) {
		// DXIL evidence11 (PS 3297/3299/3300): single funnel, no
		// curve-vs-flat graph branch; BP writes ABSOLUTE Horizon/Zenith/
		// Cloud colours at sun-height (stmts 31/34/37). The uploaded
		// single gradient is evaluated at sky_sun_height here (stmt30
		// GetClampedLinearColorValue on Sun/Moon height), then blended
		// toward the zenith uniform by the proven funnel weight w.
		// Residual: producer emits ONE gradient for BP's three per-slot
		// curves (04-48) — BLOCKER sub-leg, parse_weather.py emit gap.
		vec3 curve_rgb = _sky_gradient(sky_sun_height);
		col = mix(z_scaled, curve_rgb, w);
	} else {
		col = z_scaled + (h_scaled - z_scaled) * w;
	}

	// R3 APPROXIMATE procedural 4-octave FBM cloud wisps + horizon haze band
	// (cooked MI_VolumetricCloud_* materials have no recoverable shader graph).
	// ONE moonlit cloud colour serves both the wisps and the horizon band; the
	// authored `cloud_color` is never mixed raw, so a moonlit cloud edge and the
	// horizon cannot disagree. coverage moves the FBM threshold only; opacity
	// (cloud_haze) scales alpha only. See weather_visuals.gd for the mapping.
	float moon_scatter = (moon_visible > 0.5) ? pow(max(dot(dir, moon_fwd), 0.0), 4.0) * 1.4 : 0.0;
	vec3 cloud_tint = cloud_color * (1.0 + moon_color * moon_scatter);
	float cloud_opacity = clamp(cloud_haze, 0.0, 0.85);
	float cloud_alpha = 0.0;
	if (cloud_opacity > 0.001 && up > -0.05) {
		vec2 cuv = dir.xz / (max(up, 0.0) + 0.18) * 0.45 + vec2(TIME * 0.003, TIME * 0.0015);
		vec2 warp = vec2(_fbm4(cuv * 0.7 + vec2(3.1, 7.4)), _fbm4(cuv * 0.7 + vec2(11.3, 2.9)));
		float n = _fbm4(cuv + (warp - 0.5) * 0.65);
		float lo = clamp(1.0 - cloud_coverage, 0.05, 0.92);
		float hi = clamp(1.05 - cloud_coverage * 0.5, lo + 0.08, 1.05);
		float horizon_fade = smoothstep(-0.02, 0.14, up);
		float coverage = smoothstep(lo, hi, n) * horizon_fade;
		cloud_alpha = coverage * cloud_opacity;
		col = mix(col, cloud_tint, cloud_alpha);
	}
	float band = pow(clamp(1.0 - abs(up), 0.0, 1.0), 3.0);
	col = mix(col, cloud_tint, band * cloud_opacity * 0.35);

	// Horizon haze floor: keeps the fogged horizon from reading black without
	// touching exposure or the zenith gradient. Haze is horizon-weighted and
	// applied before the moon disc/halo so the disc stays crisp.
	if (horizon_haze > 0.001) {
		float hz = pow(clamp(1.0 - abs(up), 0.0, 1.0), 4.0) * horizon_haze;
		col = mix(col, horizon_haze_color, clamp(hz, 0.0, 0.92));
	}

	if (haze_amount > 0.001) {
		float hz = haze_amount * smoothstep(-0.06, 0.02, up);
		hz *= mix(1.0, 1.0 - clamp(up, 0.0, 1.0), clamp(haze_height_falloff, 0.0, 1.0));
		col = mix(col, haze_color, clamp(hz, 0.0, 1.0));
	}

	float cos_r = cos(moon_angular_radius);
	float cos_a = dot(dir, moon_fwd);
	bool disc = moon_visible > 0.5 && cos_a > cos_r;
	// Hoisted out of the `if (disc)` branch: derivatives under non-uniform
	// control flow are undefined exactly at the boundary pixels the AA is for.
	float aa_w = max(fwidth(cos_a) * 1.5, (1.0 - cos_r) * 0.02);
	if (moon_visible > 0.5 && moon_halo_strength > 0.0) {
		// R3 APPROXIMATE radial atmospheric moon halo + cloud edge scatter.
		// Applied before disc mix so the anti-aliased disc rim blends seamlessly into the halo.
		float ang = acos(clamp(cos_a, -1.0, 1.0));
		float halo = (exp(-ang * 11.0) * 0.32 + exp(-ang * 3.0) * 0.07) * moon_halo_strength;
		col += halo * moon_color * (0.75 + 0.65 * cloud_alpha);
	}
	if (disc) {
		vec3 fwd = moon_fwd;
		vec3 ref_up = abs(fwd.y) > 0.99 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
		vec3 tx = normalize(cross(fwd, ref_up));
		vec3 ty = cross(tx, fwd);
		float sin_r = max(sin(moon_angular_radius), 0.0001);
		vec2 off = vec2(dot(dir, tx), dot(dir, ty)) / sin_r;
		float r2 = clamp(dot(off, off), 0.0, 1.0);
		float nz = sqrt(max(1.0 - r2, 0.0));
		vec3 n = vec3(off, nz);
		float u = atan(n.x, max(n.z, 1e-6)) / 6.28318530718 + 0.5;
		vec2 muv = vec2(u, acos(clamp(n.y, -1.0, 1.0)) / 3.14159265359);
		vec3 alb = texture(moon_texture, muv).rgb;
		float fresnel = 0.22 + 0.78 * pow(1.0 - nz, 2.9);
		alb *= 1.0 - fresnel * 0.6;
		vec3 light_dir = normalize(vec3(0.26, -0.476, 1.2));
		float ndl = clamp((dot(n, light_dir) + 0.51) / 1.51, 0.0, 1.0);
		alb *= mix(1.0, ndl, 0.65) * 1.5;
		float edge = smoothstep(cos_r, cos_r + aa_w, cos_a);
		col = mix(col, alb * moon_color * moon_energy, edge);
	}

	if (star_amount > 0.001 && up > 0.0) {
		vec3 g = dir * 160.0;
		vec3 cell = floor(g);
		float h = _hash13(cell);
		float star = step(1.0 - star_amount * 0.08, h);
		vec3 f = fract(g) - 0.5;
		float tw = 0.75 + 0.25 * sin(TIME * (2.0 + h * 4.0) + h * 40.0);
		float s = star * smoothstep(0.25, 0.0, length(f)) * tw;
		if (disc) {
			s = 0.0;
		}
		float cloud_atten = (1.0 - clamp(cloud_alpha * 1.2, 0.0, 0.9)) * 0.38;
		col += vec3(0.9, 0.93, 1.0) * s * clamp(up * 3.0, 0.0, 1.0) * cloud_atten;
	}

	COLOR = col;
}
