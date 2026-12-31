shader_type spatial;
render_mode diffuse_toon, specular_disabled, fog_disabled;

// SHADOW INK — REFORGED V2.0
// Texture-driven Sumi-e environmental wash shader (replaces nested hash/FBM loops).
// Compatible with Godot 4.8 gl_compatibility and mobile. NO SCREEN_TEXTURE / DEPTH_TEXTURE.
// Preserves all legacy uniforms (paper_color, wash_color, accent_color, fog_color, fog_start,
// fog_end, brush_scale, heal_blend) + adds LUT, grain, bleed noise, lut_row, and wind_sway.
// Hard environmental floor >= #2F343A (never matches Hero Carbon Black #0D0D0F).

uniform sampler2D ink_wash_lut : source_color, filter_linear, repeat_disable, hint_default_white;
uniform sampler2D parchment_grain_tile : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D ink_bleed_noise : filter_linear_mipmap, repeat_enable, hint_default_white;

uniform vec4 paper_color : source_color = vec4(0.937, 0.902, 0.835, 1.0); // #EFE6D5
uniform vec4 wash_color : source_color = vec4(0.290, 0.306, 0.322, 1.0);  // #4A4E52
uniform vec4 accent_color : source_color = vec4(0.369, 0.478, 0.420, 1.0); // #5E7A6B Muted Jade
uniform vec4 fog_color : source_color = vec4(0.937, 0.902, 0.835, 1.0);   // #EFE6D5

uniform float fog_start = 20.0;
uniform float fog_end = 86.0;
uniform float brush_scale = 2.4;
uniform float heal_blend = 0.0;

uniform float lut_row : hint_range(0.0, 3.0, 1.0) = 0.0; // 0=Stone, 1=Jade, 2=Sepia, 3=Cool Mist
uniform float lut_strength : hint_range(0.0, 1.0) = 0.36;
uniform float grain_strength : hint_range(0.0, 0.5) = 0.24;
uniform float wind_sway : hint_range(0.0, 1.5) = 0.0; // Enable (>0) ONLY on foliage/banners with COLOR.r weight!
uniform float wind_speed : hint_range(0.1, 5.0) = 1.65;
uniform float use_vertex_color_as_weights : hint_range(0.0, 1.0) = 0.0; // 0=RGB vertex color (default), 1=COLOR.r wind/b AO

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec4 v_color;
varying float v_view_dist;

void vertex() {
	vec3 wp_base = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (wind_sway > 0.001 && COLOR.r > 0.001) {
		float phase = wp_base.x * 0.42 + wp_base.z * 0.37 + TIME * wind_speed;
		float gust = sin(phase) * 0.65 + sin(phase * 2.13 + wp_base.y * 0.55) * 0.35;
		float sway = gust * COLOR.r * wind_sway * 0.24;
		VERTEX.x += sway * 0.86;
		VERTEX.z += sway * 0.51;
		VERTEX.y -= abs(sway) * 0.12;
	}
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	v_world_pos = wp.xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_color = COLOR;
	v_view_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	// Lightweight two-plane world projection avoids UV stretching on cliffs & terrain.
	vec3 n_abs = abs(v_world_normal);
	vec2 stroke_uv = mix(
		vec2(v_world_pos.x + v_world_pos.z * 0.52, v_world_pos.y * 1.15),
		v_world_pos.xz,
		smoothstep(0.45, 0.85, n_abs.y)
	);
	float sc = max(brush_scale, 0.05);
	vec3 paper_tex = texture(parchment_grain_tile, stroke_uv * (0.14 * sc)).rgb;
	vec3 bleed_noise = texture(ink_bleed_noise, stroke_uv * (0.09 * sc)).rgb;

	float broad_wash = bleed_noise.b;
	float dry_brush = bleed_noise.r * 0.62 + bleed_noise.g * 0.38;

	float heal = clamp(heal_blend, 0.0, 1.0);
	vec3 healed_wash = mix(wash_color.rgb, mix(accent_color.rgb, paper_color.rgb, 0.42), heal);
	vec3 healed_accent = mix(accent_color.rgb, mix(accent_color.rgb, paper_color.rgb, 0.25), heal);

	float up_factor = clamp(v_world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	float ao_weight = mix(1.0, clamp(mix(0.35, 1.0, v_color.b), 0.35, 1.0), use_vertex_color_as_weights);
	float wash_mix = clamp(smoothstep(0.20, 0.82, broad_wash * 0.58 + up_factor * 0.42) * ao_weight, 0.05, 0.98);

	// Blend procedural tint with precomputed Sumi-e LUT row.
	float lut_v = (clamp(lut_row, 0.0, 3.0) + 0.5) * 0.25;
	vec3 lut_col = texture(ink_wash_lut, vec2(wash_mix, lut_v)).rgb;

	vec3 proc_col = mix(healed_wash, paper_color.rgb, wash_mix * 0.64);
	proc_col = mix(proc_col, healed_accent, smoothstep(0.45, 0.84, dry_brush) * 0.28);
	proc_col = mix(proc_col, lut_col, lut_strength);

	// Preserve explicit RGB vertex colors (legacy realms 2-8, sculpted enemies/guardians/seals).
	float vcol_dev = length(v_color.rgb - vec3(1.0));
	float has_vcol = smoothstep(0.015, 0.12, vcol_dev) * (1.0 - use_vertex_color_as_weights);
	vec3 vcol_tinted = mix(v_color.rgb, mix(v_color.rgb, paper_color.rgb, 0.16), heal * 0.40);
	vec3 base_col = mix(proc_col, vcol_tinted * mix(0.76, 0.96, ao_weight), has_vcol);

	// Organic washi paper fiber tooth + subtle capillary granulation (zero blown-out white!).
	base_col *= mix(vec3(1.0), paper_tex * 1.02, grain_strength);
	base_col *= mix(0.86, 1.02, dry_brush);
	base_col = mix(base_col, paper_color.rgb * 0.85, smoothstep(0.78, 0.98, dry_brush) * 0.08);

	// Broken calligraphic Fresnel rim outline (environmental floor >= #2F343A, never #0D0D0F).
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), 2.8);
	float ink_edge_mask = smoothstep(0.46, 0.86, fresnel + (bleed_noise.r - 0.5) * 0.28);
	vec3 env_edge_floor = vec3(0.0284, 0.0343, 0.0423); // Linear #2F343A
	vec3 rim_ink = max(mix(healed_wash * 0.54, paper_color.rgb * 0.46, heal * 0.35), env_edge_floor);
	vec3 surface_col = mix(base_col, rim_ink, ink_edge_mask * 0.46);

	// Safety floor keeps Hero/Shadow/Dragon #0D0D0F unique; ceiling preserves warm rice-paper detail!
	surface_col = clamp(surface_col, env_edge_floor, vec3(0.74, 0.70, 0.63));

	// Analytical warm parchment distance mist (zero DEPTH_TEXTURE overhead).
	float fog_span = max(fog_end - fog_start, 0.5);
	float fog_factor = smoothstep(0.0, 1.0, clamp((v_view_dist - fog_start) / fog_span, 0.0, 1.0));
	vec3 target_fog = mix(fog_color.rgb, paper_color.rgb, heal * 0.30);

	ALBEDO = mix(surface_col, target_fog * 0.14, fog_factor);
	EMISSION = target_fog * (fog_factor * 0.76) + healed_accent * (heal * 0.04 * (1.0 - fog_factor));
	ROUGHNESS = 0.96;
	METALLIC = 0.0;
	SPECULAR = 0.03;
}
