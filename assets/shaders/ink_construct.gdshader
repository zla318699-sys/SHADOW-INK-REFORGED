shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, fog_disabled;

// SHADOW INK — REFORGED V2.0
// Organic 6-stage finger-drawn Ink Bridge / Barrier / Construct shader.
// Uses ALPHA_SCISSOR_THRESHOLD = 0.36 (eliminates alpha-blend overdraw collapse 14->6 FPS).
// Preserves legacy uniforms (wetness, fade_ratio, seal_glow, ink_color) + adds stage_progress (0..6),
// dry_brush_atlas (Q1 TR fei-bai bristles), ink_bleed_noise, and edge_scissor.

uniform sampler2D dry_brush_atlas : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform sampler2D ink_bleed_noise : filter_linear_mipmap, repeat_enable, hint_default_white;

uniform float wetness = 1.0;
uniform float fade_ratio = 1.0;
uniform float seal_glow = 0.0;
uniform vec4 ink_color : source_color = vec4(0.0510, 0.0510, 0.0588, 1.0); // #0D0D0F Carbon Black

uniform float stage_progress : hint_range(0.0, 6.0) = 4.4;
uniform float edge_scissor : hint_range(0.15, 0.72) = 0.36;
uniform float ribbon_tile_x : hint_range(0.5, 10.0) = 2.6;

varying vec3 v_world_pos;
varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	float w = clamp(wetness, 0.0, 1.0);
	float settle = 1.0 - w;
	float ripple = sin(VERTEX.x * 4.8 + VERTEX.z * 4.8 + TIME * 3.8) * (0.016 * settle + 0.004);
	VERTEX += NORMAL * ripple;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float w = clamp(wetness, 0.0, 1.0);
	float fade = clamp(fade_ratio, 0.0, 1.0);
	float glow = clamp(seal_glow, 0.0, 1.5);

	float draw_t = clamp(stage_progress, 0.0, 1.0);
	float spread_t = clamp(stage_progress - 1.0, 0.0, 1.0);
	float solid_t = clamp(stage_progress - 2.0, 0.0, 1.0);
	float pulse_t = clamp(stage_progress - 3.0, 0.0, 1.0);
	float active_t = clamp(stage_progress - 4.0, 0.0, 1.0);
	float fade_t = clamp(stage_progress - 5.0, 0.0, 1.0);

	// Sample Q1 (TR fei-bai horizontal bristles) inside safe padding bounds.
	vec2 q1_uv = vec2(fract(v_uv.x * ribbon_tile_x) * 0.484 + 0.508, clamp(v_uv.y, 0.0, 1.0) * 0.484 + 0.008);
	float bristle = texture(dry_brush_atlas, q1_uv).r;
	vec3 noise = texture(ink_bleed_noise, vec2(v_uv.x * ribbon_tile_x * 0.55 + v_world_pos.x * 0.08, v_uv.y * 1.2)).rgb;

	// Stage 1: longitudinal draw reveal along UV.x (skipped automatically once >= 1.0).
	float head_reveal = (stage_progress >= 1.0)
		? 1.0
		: smoothstep(draw_t + 0.08, draw_t - 0.12, v_uv.x - (noise.r - 0.5) * 0.14);

	// Stage 2: lateral capillary spread from ribbon center.
	float dist_center = abs(v_uv.y - 0.5) * 2.0;
	float width_open = mix(0.36, 1.08, smoothstep(0.0, 1.0, max(spread_t, solid_t)));
	float bleed_edge = width_open - dist_center + (noise.r - 0.5) * 0.28 + (bristle - 0.45) * 0.42;
	float tip_taper = smoothstep(0.0, 0.05, v_uv.x) * smoothstep(1.0, 0.95, v_uv.x);
	float body_mask = bleed_edge * head_reveal * mix(0.72, 1.0, tip_taper);

	// Combine legacy fade_ratio erosion AND stage 6 cellular drying crack dissolve.
	float combined_fade = max(1.0 - fade, fade_t);
	float crack_mask = 1.0;
	float crack_glow = 0.0;
	if (combined_fade > 0.001) {
		float c_field = noise.g * 0.62 + noise.r * 0.25 + bristle * 0.13;
		crack_mask = c_field - combined_fade * 1.10 + 0.42;
		crack_glow = smoothstep(0.55, 0.40, crack_mask) * (1.0 - smoothstep(0.85, 1.0, combined_fade));
	}

	ALPHA = clamp(min(body_mask + active_t * (noise.b - 0.5) * 0.05, crack_mask), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = edge_scissor;

	// Stage 3: wet diluted gray deepens to matte Carbon Black (#0D0D0F).
	vec3 wet_tint = vec3(0.2902, 0.3059, 0.3216); // #4A4E52
	vec3 solid_col = ink_color.rgb * mix(0.88, 1.08, noise.r);
	vec3 base_col = mix(wet_tint, solid_col, clamp(min(w, solid_t), 0.0, 1.0));

	// Stage 4: shadow-anchor stabilization pulse sweeping inward from both anchor ends.
	float anchor_dist = min(v_uv.x, 1.0 - v_uv.x) * 2.0;
	float pulse_wave = 0.0;
	if (stage_progress >= 3.0 && stage_progress < 4.5) {
		float da = (anchor_dist - pulse_t) / 0.16;
		pulse_wave = exp(-(da * da)) * (1.0 - active_t * 0.85);
	}

	vec3 ivory_pulse = vec3(0.9686, 0.9490, 0.9059);  // #F7F2E7
	vec3 crimson_seal = vec3(0.7216, 0.2000, 0.1647); // #B8332A
	float expiry_zone = 1.0 - smoothstep(0.0, 0.38, fade);
	float expiry_pulse = 0.5 + 0.5 * sin(TIME * 12.0);
	float seal_vein = smoothstep(0.62, 0.88, noise.r) * glow;

	vec3 final_col = mix(base_col, crimson_seal, clamp(seal_vein * 0.45 + crack_glow * 0.32, 0.0, 0.65));

	ALBEDO = final_col;
	EMISSION = ivory_pulse * (pulse_wave * 0.48)
		+ crimson_seal * (seal_vein * 0.38 + crack_glow * 0.36 + expiry_zone * expiry_pulse * 0.28);
	ROUGHNESS = mix(0.68, 0.95, clamp(max(w, solid_t), 0.0, 1.0));
	METALLIC = 0.0;
	SPECULAR = mix(0.14, 0.04, clamp(max(w, solid_t), 0.0, 1.0));
}
