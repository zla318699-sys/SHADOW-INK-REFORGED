shader_type spatial;
render_mode unshaded, fog_disabled;

// SHADOW INK — REFORGED V2.0
// Replaces exp() ripple cell loops with 2 fast UV-scrolled reads of ink_bleed_noise.png.

uniform sampler2D ink_bleed_noise : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 water_paper : source_color = vec4(0.84, 0.85, 0.80, 1.0);
uniform vec4 ripple_ink : source_color = vec4(0.408, 0.510, 0.518, 1.0); // #688284 River Celadon
uniform float flow_speed = 0.55;
uniform float fog_start = 24.0;
uniform float fog_end = 82.0;

varying vec3 v_world_pos;
varying float v_view_dist;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(wp.x * 0.72 + TIME * flow_speed * 1.35) * cos(wp.z * 0.62 - TIME * flow_speed * 1.05);
	VERTEX.y += wave * 0.02;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_view_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float t = TIME * flow_speed;
	vec2 wp = v_world_pos.xz;

	// Two fast seamless texture fetches replace nested hash/exp ripple loops.
	vec3 n_a = texture(ink_bleed_noise, vec2(wp.x * 0.07 + t * 0.055, wp.y * 0.14)).rgb;
	vec3 n_b = texture(ink_bleed_noise, vec2(wp.x * 0.11 - t * 0.04, wp.y * 0.18 + t * 0.032)).rgb;

	float streak = smoothstep(0.44, 0.78, n_a.b * 0.62 + n_b.r * 0.38);
	float rings = smoothstep(0.58, 0.84, n_a.g * 0.52 + n_b.g * 0.48);

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), 2.8);

	vec3 col = mix(water_paper.rgb, ripple_ink.rgb, streak * 0.40);
	col = mix(col, ripple_ink.rgb * 0.82, rings * 0.34);
	col = mix(col, vec3(0.9686, 0.9490, 0.9059), fresnel * 0.34);

	float mist = smoothstep(fog_start, max(fog_start + 1.0, fog_end), v_view_dist);
	ALBEDO = mix(col, water_paper.rgb, mist * 0.86);
}
