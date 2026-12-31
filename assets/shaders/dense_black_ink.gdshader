shader_type spatial;
render_mode cull_disabled, fog_disabled;

// SHADOW INK — REFORGED V2.0
// EXCLUSIVE to Hero, Living Shadow, Ink Dragon, and their ink constructs (#0D0D0F).
// Strictly FORBIDDEN on enemies, guardians, the masked Teacher, or environment!
// Matte Sumi-e carbon ink (ROUGHNESS = 0.95, METALLIC = 0.0, SPECULAR = 0.04 — zero plastic gloss).
// Replaces heavy ink_fbm loops with 1-2 texture reads from ink_bleed_noise.png.

uniform sampler2D ink_bleed_noise : filter_linear_mipmap, repeat_enable, hint_default_white;

uniform vec4 ink_core : source_color = vec4(0.0510, 0.0510, 0.0588, 1.0); // #0D0D0F Carbon Black
uniform vec4 ink_rim : source_color = vec4(0.9686, 0.9490, 0.9059, 1.0);  // #F7F2E7 Ivory broken rim
uniform float flow_speed = 1.6;
uniform float edge_wobble = 0.015;
uniform float hit_flash = 0.0;
uniform float dissolve = 0.0;
uniform float wisp_amplitude = 0.055; // Vertex wave amplitude weighted by COLOR.g (0 body -> 1 tips)
uniform float edge_fray = 0.42;       // Alpha-scissor dry-brush fray on high COLOR.g tips

varying vec3 v_world_pos;
varying vec3 v_local_pos;
varying float v_wisp;

void vertex() {
	v_local_pos = VERTEX;
	float t = TIME * flow_speed;
	float wave_a = sin(VERTEX.y * 6.5 - t * 2.1 + VERTEX.x * 4.2);
	float wave_b = cos(VERTEX.z * 5.8 + t * 1.6 - VERTEX.y * 3.1);
	float brush_jitter = (wave_a * 0.65 + wave_b * 0.35);
	VERTEX += NORMAL * (brush_jitter * edge_wobble);

	// Directional rising wisp motion driven strictly by COLOR.g (cloak hems, shadow tendrils, dragon tail)
	float w = clamp(COLOR.g, 0.0, 1.0);
	// Guard against untextured white default vertex colors (COLOR.rgb == (1,1,1)) making solid body ripple!
	float is_solid_white_default = step(0.98, COLOR.r) * step(0.98, COLOR.g) * step(0.98, COLOR.b);
	float active_w = w * (1.0 - is_solid_white_default);
	if (active_w > 0.001 && wisp_amplitude > 0.0001) {
		VERTEX.x += sin(t * 1.5 + VERTEX.y * 2.8 + VERTEX.z * 1.3) * active_w * wisp_amplitude;
		VERTEX.z += cos(t * 1.1 + VERTEX.y * 2.4 + VERTEX.x * 1.7) * active_w * wisp_amplitude * 0.78;
		VERTEX.y += (0.5 + 0.5 * sin(t * 1.25 + VERTEX.x * 2.0)) * active_w * wisp_amplitude * 0.35;
	}
	v_wisp = active_w;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * flow_speed;
	vec2 flow_uv = vec2(v_world_pos.x * 0.42 + v_world_pos.z * 0.36, v_world_pos.y * 0.52 - t * 0.14);
	vec3 noise = texture(ink_bleed_noise, flow_uv).rgb;
	float ink_swirl = clamp(noise.r * 0.62 + noise.b * 0.38, 0.0, 1.0);

	// Alpha-scissor fray for flowing cloak/tendril/tail tips + organic dry-ink dissolve.
	float alpha_mask = 1.0;
	if (edge_fray > 0.001 && v_wisp > 0.12) {
		float fray = mix(1.0, noise.r * 0.72 + noise.g * 0.48, clamp(v_wisp * edge_fray * 1.3, 0.0, 1.0));
		alpha_mask = fray;
	}

	float diss = clamp(dissolve, 0.0, 1.0);
	float dissolve_edge = 0.0;
	if (diss > 0.001) {
		float d_mask = noise.r * 0.58 + noise.g * 0.42;
		alpha_mask = min(alpha_mask, d_mask - diss + 0.40);
		dissolve_edge = smoothstep(0.56, 0.41, alpha_mask);
	}
	ALPHA = alpha_mask;
	ALPHA_SCISSOR_THRESHOLD = 0.40;

	// Subtle broken dry-brush Ivory rim contour for instant figure-ground separation (zero plastic shine).
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), 3.6);
	float brush_break = smoothstep(0.30, 0.78, noise.r * 0.65 + noise.b * 0.45);
	float rim_factor = fresnel * brush_break;

	vec3 deep_core = ink_core.rgb * mix(0.86, 1.12, ink_swirl);
	vec3 mist_edge = vec3(0.45, 0.47, 0.46);
	vec3 ink_col = mix(deep_core, mist_edge, dissolve_edge * 0.52);

	// Crisp vermilion combat impact flash (#B8332A).
	float flash = clamp(hit_flash, 0.0, 1.0);
	vec3 flash_col = vec3(0.7216, 0.2000, 0.1647);
	ink_col = mix(ink_col, flash_col, flash * 0.75);

	ALBEDO = ink_col;
	EMISSION = ink_rim.rgb * (rim_factor * 0.22) + flash_col * (flash * 0.58) + mist_edge * (dissolve_edge * 0.24);
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	SPECULAR = 0.04;
}
