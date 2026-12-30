shader_type spatial;
render_mode cull_disabled;

uniform vec4 ink_core : source_color = vec4(0.05, 0.07, 0.09, 1.0);
uniform vec4 ink_rim : source_color = vec4(0.18, 0.22, 0.26, 1.0);
uniform float flow_speed = 1.6;
uniform float edge_wobble = 0.015;
uniform float hit_flash = 0.0;
uniform float dissolve = 0.0;

varying vec3 v_world_pos;
varying vec3 v_local_pos;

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

float ink_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 3; i++) {
		v += a * value_noise(p);
		p = p * 2.12 + vec2(3.1, -2.7);
		a *= 0.45;
	}
	return v;
}

void vertex() {
	v_local_pos = VERTEX;
	float t = TIME * flow_speed;
	float wave_a = sin(VERTEX.y * 7.2 - t * 2.3 + VERTEX.x * 4.8);
	float wave_b = cos(VERTEX.z * 6.4 + t * 1.7 - VERTEX.y * 3.5);
	float brush_jitter = (wave_a * 0.65 + wave_b * 0.35);
	VERTEX += NORMAL * (brush_jitter * edge_wobble);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * flow_speed;
	vec2 flow_uv_a = vec2(v_world_pos.x + v_world_pos.z * 0.7, v_world_pos.y * 1.35 - t * 0.42);
	vec2 flow_uv_b = vec2(v_local_pos.x * 2.2 - v_local_pos.z * 1.8, v_local_pos.y * 2.4 - t * 0.65);

	float flow_a = ink_fbm(flow_uv_a * 1.6);
	float flow_b = ink_fbm(flow_uv_b * 1.3);
	float ink_swirl = clamp(flow_a * 0.6 + flow_b * 0.4, 0.0, 1.0);

	float diss = clamp(dissolve, 0.0, 1.0);
	float dissolve_edge = 0.0;
	if (diss > 0.001) {
		float d_mask = ink_swirl * 0.75 + value_noise(flow_uv_a * 4.5) * 0.25;
		if (d_mask < diss) {
			discard;
		}
		dissolve_edge = 1.0 - smoothstep(diss, diss + 0.14, d_mask);
	}

	// Living dense black Sumi-e ink core with animated calligraphic rim.
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), 2.3);
	float rim_factor = smoothstep(0.28, 0.86, fresnel + (ink_swirl - 0.5) * 0.34);

	vec3 deep_core = ink_core.rgb * mix(0.72, 1.18, ink_swirl);
	vec3 ink_col = mix(deep_core, ink_rim.rgb, rim_factor * 0.82);

	// Subtle calligraphic dry-ink wisps along dissolving boundary.
	vec3 mist_edge = vec3(0.42, 0.44, 0.45);
	ink_col = mix(ink_col, mist_edge, dissolve_edge * 0.65);

	// Crisp crimson-paper combat impact flash.
	float flash = clamp(hit_flash, 0.0, 1.0);
	vec3 flash_col = vec3(0.84, 0.31, 0.22);
	ink_col = mix(ink_col, flash_col, flash * 0.78);

	ALBEDO = ink_col;
	EMISSION = ink_rim.rgb * (rim_factor * 0.16) + flash_col * (flash * 0.65) + mist_edge * (dissolve_edge * 0.28);
	ROUGHNESS = mix(0.46, 0.22, smoothstep(0.35, 0.85, ink_swirl));
	METALLIC = 0.05;
}
