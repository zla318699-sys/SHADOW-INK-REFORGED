shader_type spatial;
render_mode cull_disabled;

uniform float wetness = 0.0;
uniform float fade_ratio = 1.0;
uniform float seal_glow = 0.0;
uniform vec4 ink_color : source_color = vec4(0.04, 0.05, 0.07, 1.0);

varying vec3 v_world_pos;
varying vec2 v_uv;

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

float stroke_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.54;
	for (int i = 0; i < 3; i++) {
		v += a * value_noise(p);
		p = p * 2.08 + vec2(1.9, 4.1);
		a *= 0.46;
	}
	return v;
}

void vertex() {
	v_uv = UV;
	float w = clamp(wetness, 0.0, 1.0);
	float settle = 1.0 - w;
	float ripple = sin(VERTEX.x * 5.0 + VERTEX.z * 5.0 + TIME * 4.2) * (0.022 * settle + 0.005);
	VERTEX += NORMAL * ripple;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float w = clamp(wetness, 0.0, 1.0);
	float fade = clamp(fade_ratio, 0.0, 1.0);
	float glow = clamp(seal_glow, 0.0, 1.5);

	vec2 flow_uv = vec2(v_world_pos.x * 0.9 + v_world_pos.z * 0.9, v_world_pos.y * 1.6 - TIME * mix(1.4, 0.35, w));
	float ink_tex = stroke_fbm(flow_uv * 1.8);
	float bristle = value_noise(vec2(v_uv.x * 16.0, v_uv.y * 3.5 + TIME * 0.25));

	// Warning pulse & calligraphic erosion when construct approaches expiry.
	float expiry_zone = 1.0 - smoothstep(0.0, 0.38, fade);
	float expiry_pulse = 0.5 + 0.5 * sin(TIME * 14.0);
	float erode_threshold = (1.0 - fade) * 0.95;
	float dissolve_mask = smoothstep(erode_threshold - 0.14, erode_threshold + 0.14, ink_tex * 0.72 + bristle * 0.28);

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), 2.2);

	vec3 wet_tint = ink_color.rgb + vec3(0.09, 0.12, 0.14);
	vec3 solid_tint = ink_color.rgb * mix(0.82, 1.15, ink_tex);
	vec3 base_col = mix(wet_tint, solid_tint, w);

	// Crimson calligraphic seal accent during stabilization / parry / expiry warning.
	vec3 crimson_seal = vec3(0.718, 0.243, 0.161);
	float seal_vein = smoothstep(0.62, 0.88, ink_tex) * glow;
	float seal_rim = fresnel * (glow * 0.85 + expiry_zone * expiry_pulse * 0.45);
	vec3 final_col = mix(base_col, crimson_seal, clamp(seal_vein * 0.5 + seal_rim * 0.45, 0.0, 0.85));

	float base_alpha = mix(0.46, 0.97, w);
	float pulse_alpha = mix(1.0, mix(0.52, 1.0, expiry_pulse), expiry_zone);
	float final_alpha = clamp(base_alpha * dissolve_mask * pulse_alpha, 0.0, 1.0);

	ALBEDO = final_col;
	EMISSION = crimson_seal * (seal_rim * 0.75 + seal_vein * 0.45) + wet_tint * (fresnel * 0.22 * (1.0 - w));
	ROUGHNESS = mix(0.16, 0.56, w);
	METALLIC = 0.04;
	ALPHA = final_alpha;
}
