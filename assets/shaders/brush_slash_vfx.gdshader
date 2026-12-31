shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;

// SHADOW INK — REFORGED (Wave 2, Task B2)
// Calligraphic sword slash crescent, wind wave, ink droplet splatter & vermilion seal VFX.
// Reads dry_brush_atlas.png (2x2 opaque quadrant layout):
//   atlas_quadrant = 0: Q0 (TL) Calligraphic slash stroke mask
//   atlas_quadrant = 1: Q1 (TR) Fei-bai dry bristle streaks
//   atlas_quadrant = 2: Q2 (BL) Ink droplets & splatter burst
//   atlas_quadrant = 3: Q3 (BR) Carved vermilion seal (#B8332A full RGB)
// Palette discipline: #0D0D0F Hero/Shadow/Dragon; #5E7A6B Jade / #B8332A Vermilion for Arvan wind FX.

uniform sampler2D dry_brush_atlas : source_color, filter_linear_mipmap, repeat_disable;

uniform vec3 tint_color : source_color = vec3(0.0510, 0.0510, 0.0588); // Default Hero #0D0D0F
uniform int atlas_quadrant : hint_range(0, 3) = 0;
uniform float progress : hint_range(0.0, 1.0) = 1.0; // Wipe reveal along UV.x
uniform float fade_out : hint_range(0.0, 1.0) = 0.0; // Global dissolution / tail fade
uniform float opacity : hint_range(0.0, 1.0) = 0.94;
uniform float edge_softness : hint_range(0.02, 0.35) = 0.14;
uniform bool flip_u = false;
uniform float scroll_speed : hint_range(-3.0, 3.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	if (flip_u) {
		uv.x = 1.0 - uv.x;
	}
	vec2 q_uv;
	vec3 col = tint_color;
	float mask = 0.0;

	if (atlas_quadrant == 0) {
		// Q0 (TL): Calligraphic crescent slash stroke
		q_uv = vec2(clamp(uv.x, 0.0, 1.0) * 0.492 + 0.004, clamp(uv.y, 0.0, 1.0) * 0.492 + 0.004);
		mask = texture(dry_brush_atlas, q_uv).r;
		float wipe = smoothstep(progress + edge_softness, progress - edge_softness * 0.5, uv.x);
		float tail_clear = smoothstep(fade_out - 0.15, fade_out + 0.25, uv.x);
		mask *= wipe * tail_clear;
	} else if (atlas_quadrant == 1) {
		// Q1 (TR): Tileable fei-bai wind/gale streaks
		float su = fract(uv.x + TIME * scroll_speed);
		q_uv = vec2(su * 0.484 + 0.508, clamp(uv.y, 0.0, 1.0) * 0.484 + 0.008);
		mask = texture(dry_brush_atlas, q_uv).r;
		float env_x = smoothstep(0.0, 0.14, uv.x) * smoothstep(1.0, 0.80, uv.x);
		float env_y = smoothstep(0.0, 0.18, uv.y) * smoothstep(1.0, 0.82, uv.y);
		mask *= env_x * env_y * (1.0 - fade_out);
	} else if (atlas_quadrant == 2) {
		// Q2 (BL): Ink droplets & splatter burst
		q_uv = vec2(clamp(uv.x, 0.0, 1.0) * 0.492 + 0.004, clamp(uv.y, 0.0, 1.0) * 0.492 + 0.504);
		mask = texture(dry_brush_atlas, q_uv).r * smoothstep(0.0, 0.15, progress) * (1.0 - fade_out);
	} else {
		// Q3 (BR): Full-color carved vermilion seal (#B8332A)
		q_uv = vec2(clamp(uv.x, 0.0, 1.0) * 0.492 + 0.504, clamp(uv.y, 0.0, 1.0) * 0.492 + 0.504);
		vec3 stamp = texture(dry_brush_atlas, q_uv).rgb;
		float peak = max(stamp.r, max(stamp.g, stamp.b));
		col = clamp(stamp / max(peak, 0.001), vec3(0.0), vec3(1.0));
		mask = clamp(peak * 1.15, 0.0, 1.0) * (1.0 - fade_out);
	}

	ALBEDO = col;
	ALPHA = clamp(mask * opacity, 0.0, 1.0);
}
