shader_type canvas_item;
render_mode blend_mul, unshaded;

uniform float grain_strength = 0.045;
uniform float vignette_strength = 0.08;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	// Mulberry/rice-paper directional fibers + fine mineral tooth.
	vec2 px = FRAGCOORD.xy;
	float h_fiber = value_noise(vec2(px.x * 0.045, px.y * 0.38));
	float v_fiber = value_noise(vec2(px.x * 0.34, px.y * 0.055));
	float fine_tooth = hash21(floor(px * 0.5));
	float paper_pattern = h_fiber * 0.44 + v_fiber * 0.36 + fine_tooth * 0.20;

	float g = clamp(grain_strength, 0.0, 0.35);
	float grain_mul = 1.0 - (1.0 - paper_pattern) * g * 1.45;

	// Subtle antique scroll vignette around viewport corners.
	vec2 centered = (UV - vec2(0.5)) * vec2(1.05, 0.92);
	float radial = clamp(length(centered) * 1.42, 0.0, 1.0);
	float vig_mask = smoothstep(0.42, 1.0, radial);
	float v = clamp(vignette_strength, 0.0, 0.45);
	float vig_mul = 1.0 - vig_mask * v;

	// Warm rice-paper tint under multiplicative blending (white = identity).
	vec3 warm_stain = mix(vec3(1.0, 0.992, 0.975), vec3(0.955, 0.930, 0.890), vig_mask * v * 2.0);
	vec3 final_mul = clamp(warm_stain * (grain_mul * vig_mul), vec3(0.72), vec3(1.0));

	COLOR = vec4(final_mul, 1.0);
}
