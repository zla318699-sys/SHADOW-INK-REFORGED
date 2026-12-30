shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform vec4 paper_color : source_color = vec4(0.933, 0.906, 0.839, 1.0);
uniform vec4 wash_color : source_color = vec4(0.32, 0.39, 0.41, 1.0);
uniform vec4 accent_color : source_color = vec4(0.45, 0.50, 0.48, 1.0);
uniform vec4 fog_color : source_color = vec4(0.933, 0.906, 0.839, 1.0);
uniform float fog_start = 18.0;
uniform float fog_end = 78.0;
uniform float brush_scale = 2.4;
uniform float heal_blend = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec4 v_color;

// Precision-safe hash for mobile GPUs (no high-frequency sin overflow).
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

// 3-octave directional Sumi-e brush fbm (mobile-friendly, bounded loop).
float brush_fbm(vec2 p) {
	float value = 0.0;
	float amp = 0.52;
	mat2 rot = mat2(vec2(0.86, -0.50), vec2(0.50, 0.86));
	for (int i = 0; i < 3; i++) {
		value += amp * value_noise(p);
		p = rot * (p * 2.05) + vec2(4.7, 2.3);
		amp *= 0.48;
	}
	return value;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_color = COLOR;
}

void fragment() {
	// Tri-planar-inspired directional brush coordinates to avoid UV stretching on cliffs/terrain.
	vec3 n_abs = abs(v_world_normal);
	vec2 stroke_uv = mix(
		vec2(v_world_pos.x + v_world_pos.z * 0.55, v_world_pos.y * 1.45),
		v_world_pos.xz,
		smoothstep(0.45, 0.85, n_abs.y)
	);
	float scale = max(brush_scale, 0.05);
	float broad_wash = brush_fbm(stroke_uv * (0.22 * scale));
	float dry_brush = brush_fbm(vec2(stroke_uv.x * (0.55 * scale), stroke_uv.y * (1.85 * scale)));
	float paper_fiber = value_noise(stroke_uv * (3.6 * scale));

	float heal = clamp(heal_blend, 0.0, 1.0);
	vec3 healed_wash = mix(wash_color.rgb, mix(accent_color.rgb, paper_color.rgb, 0.42), heal);
	vec3 healed_accent = mix(accent_color.rgb, mix(accent_color.rgb, paper_color.rgb, 0.25), heal);

	// Procedural Sumi-e wash gradient for meshes without explicit vertex colors.
	float up_factor = clamp(v_world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	float wash_mix = smoothstep(0.22, 0.78, broad_wash * 0.72 + up_factor * 0.34);
	vec3 proc_col = mix(healed_wash, paper_color.rgb, wash_mix * 0.58);
	proc_col = mix(proc_col, healed_accent, smoothstep(0.42, 0.82, dry_brush) * 0.35);

	// Respect custom vertex colors (mountains, pines, sculpted fighters, seals) without muddying them.
	float vcol_dev = length(v_color.rgb - vec3(1.0));
	float has_vcol = smoothstep(0.015, 0.12, vcol_dev);
	vec3 vcol_tinted = mix(v_color.rgb, mix(v_color.rgb, paper_color.rgb, 0.22), heal * 0.45);
	vec3 base_col = mix(proc_col, vcol_tinted, has_vcol);

	// Dry-brush paper tooth and light wash granulation.
	float stroke_mod = mix(0.86, 1.10, dry_brush * 0.7 + paper_fiber * 0.3);
	base_col *= stroke_mod;
	base_col = mix(base_col, paper_color.rgb, smoothstep(0.76, 0.96, dry_brush) * 0.14);

	// Fresnel calligraphic ink rim outline broken up by brush grain.
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(max(1.0 - ndotv, 0.0001), 2.4);
	float ink_edge_mask = smoothstep(0.46, 0.82, fresnel + (dry_brush - 0.5) * 0.28);
	vec3 rim_ink = mix(healed_wash * 0.34, paper_color.rgb * 0.52, heal * 0.35);
	vec3 surface_col = mix(base_col, rim_ink, ink_edge_mask * 0.62);

	// Distance ink-mist fog purely from view-space distance (Mobile + GLES3 safe).
	float view_dist = length(VERTEX);
	float fog_span = max(fog_end - fog_start, 0.5);
	float fog_t = clamp((view_dist - fog_start) / fog_span, 0.0, 1.0);
	float fog_factor = smoothstep(0.0, 1.0, fog_t);
	vec3 target_fog = mix(fog_color.rgb, paper_color.rgb, heal * 0.35);

	ALBEDO = mix(surface_col, target_fog * 0.20, fog_factor);
	EMISSION = target_fog * (fog_factor * 0.84) + healed_accent * (heal * 0.06 * (1.0 - fog_factor));
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}
