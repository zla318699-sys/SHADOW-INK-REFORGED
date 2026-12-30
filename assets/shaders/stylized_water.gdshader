shader_type spatial;
render_mode unshaded;

uniform vec4 water_paper : source_color = vec4(0.84, 0.85, 0.80, 1.0);
uniform vec4 ripple_ink : source_color = vec4(0.48, 0.56, 0.58, 1.0);
uniform float flow_speed = 0.6;

varying vec3 v_world_pos;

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

// Single-pass Sumi-e concentric ink-drop ripple cell (zero nested loops).
float ink_ripple_layer(vec2 uv, float t) {
	vec2 cell = floor(uv);
	vec2 local = fract(uv) - 0.5;
	float h1 = hash21(cell);
	float h2 = hash21(cell + vec2(17.3, 9.1));
	vec2 center = (vec2(h1, h2) - 0.5) * 0.42;
	float dist = length(local - center);
	float cycle = fract(t * 0.28 + h1 * 3.7);
	float radius = cycle * 0.48;
	float d_a = (dist - radius) * 26.0;
	float d_b = (dist - max(radius - 0.10, 0.0)) * 22.0;
	float ring_a = exp(-(d_a * d_a));
	float ring_b = exp(-(d_b * d_b)) * 0.55;
	float life_fade = (1.0 - cycle) * smoothstep(0.0, 0.12, cycle);
	return (ring_a + ring_b) * life_fade;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(wp.x * 0.75 + TIME * flow_speed * 1.4) * cos(wp.z * 0.65 - TIME * flow_speed * 1.1);
	VERTEX.y += wave * 0.022;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * flow_speed;
	vec2 wp = v_world_pos.xz;

	// Flowing Sumi-e calligraphic horizontal brush streaks.
	vec2 streak_uv_a = vec2(wp.x * 0.24 + t * 0.35, wp.y * 0.92 + sin(wp.x * 0.3 + t * 0.4) * 0.15);
	vec2 streak_uv_b = vec2(wp.x * 0.52 - t * 0.22, wp.y * 1.65);
	float n_a = value_noise(streak_uv_a);
	float n_b = value_noise(streak_uv_b);
	float streak_band = smoothstep(0.56, 0.80, n_a * 0.65 + n_b * 0.35);

	// Fine calligraphic ink lines riding the current.
	float line_wave = sin(wp.y * 2.4 + n_a * 4.2 + t * 0.9);
	float fine_stroke = smoothstep(0.84, 0.97, abs(line_wave)) * smoothstep(0.35, 0.75, n_b);

	// Concentric expanding ink ripples on two offset grids.
	float rip_a = ink_ripple_layer(wp * 0.19, t);
	float rip_b = ink_ripple_layer(wp * 0.15 + vec2(3.7, 5.1), t + 1.35);
	float ripples = clamp(rip_a + rip_b * 0.75, 0.0, 1.0);

	// Subtle Fresnel paper reflection at grazing angles.
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), 2.5);

	vec3 col = mix(water_paper.rgb, ripple_ink.rgb, streak_band * 0.38 + fine_stroke * 0.32);
	col = mix(col, ripple_ink.rgb * 0.78, ripples * 0.68);
	col = mix(col, water_paper.rgb * 1.05, fresnel * 0.38);

	// Soft distance fade into rice-paper horizon using view-space distance.
	float dist = length(VERTEX);
	float mist = smoothstep(22.0, 76.0, dist);
	col = mix(col, water_paper.rgb, mist * 0.82);

	ALBEDO = col;
}
