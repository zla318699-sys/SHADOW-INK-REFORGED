shader_type canvas_item;
render_mode blend_mul, unshaded;

// SHADOW INK — REFORGED V2.0
// Replaces 9 hash21/pixel calls with 1 seamless texture lookup from parchment_grain_tile.png.

uniform sampler2D parchment_grain_tile : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float grain_strength = 0.045;
uniform float vignette_strength = 0.08;
uniform float tile_scale = 2.5;

void fragment() {
	vec2 g_uv = UV * tile_scale;
	float paper_val = texture(parchment_grain_tile, g_uv).r;

	float g = clamp(grain_strength, 0.0, 0.30);
	float grain_mul = mix(1.0, paper_val * 1.06, g * 2.2);

	// Subtle warm antique scroll vignette around viewport corners.
	vec2 centered = (UV - vec2(0.5)) * vec2(1.05, 0.92);
	float radial = clamp(length(centered) * 1.42, 0.0, 1.0);
	float vig_mask = smoothstep(0.45, 1.0, radial);
	float v = clamp(vignette_strength, 0.0, 0.40);
	float vig_mul = 1.0 - vig_mask * v;

	vec3 warm_stain = mix(vec3(1.0, 0.992, 0.975), vec3(0.955, 0.925, 0.875), vig_mask * v * 1.8);
	vec3 final_mul = clamp(warm_stain * (grain_mul * vig_mul), vec3(0.76), vec3(1.0));

	COLOR = vec4(final_mul, 1.0);
}
