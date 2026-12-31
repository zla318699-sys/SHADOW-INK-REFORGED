shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;

// SHADOW INK — REFORGED (Wave 2, Task B2)
// Lightweight layered Sumi-e valley fog cards (NO VolumetricFog, NO DEPTH_TEXTURE).
// Low overdraw cost, slow drift using ink_bleed_noise.b and .r channels only (2 fetches max).

uniform sampler2D ink_bleed_noise : filter_linear_mipmap, repeat_enable;

uniform vec3 fog_tint : source_color = vec3(0.9373, 0.9020, 0.8353); // #EFE6D5 Warm Parchment
uniform vec3 mist_shadow_tint : source_color = vec3(0.7255, 0.7451, 0.7216); // #B9BEB8 Mist Gray
uniform float opacity : hint_range(0.0, 0.9) = 0.36;
uniform float drift_speed : hint_range(0.0, 0.3) = 0.022;
uniform float noise_scale : hint_range(0.2, 6.0) = 1.65;
uniform float edge_softness : hint_range(0.08, 0.49) = 0.34;

void fragment() {
	vec2 uv1 = UV * vec2(noise_scale, noise_scale * 0.65) + vec2(TIME * drift_speed, TIME * drift_speed * 0.22);
	vec2 uv2 = UV * vec2(noise_scale * 1.45, noise_scale) - vec2(TIME * drift_speed * 0.62, -TIME * drift_speed * 0.14);

	float broad = texture(ink_bleed_noise, uv1).b;
	float wisp = texture(ink_bleed_noise, uv2).r;
	float cloud = smoothstep(0.22, 0.82, broad * 0.68 + wisp * 0.32);

	// Soft feather on all 4 quad edges to prevent hard card silhouettes in valley views
	float edge_x = smoothstep(0.0, edge_softness, UV.x) * smoothstep(1.0, 1.0 - edge_softness, UV.x);
	float edge_y = smoothstep(0.0, edge_softness, UV.y) * smoothstep(1.0, 1.0 - edge_softness, UV.y);
	float vertical_grad = smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.60, 1.0, UV.y) * 0.45);

	ALBEDO = mix(mist_shadow_tint, fog_tint, smoothstep(0.25, 0.78, broad * 0.75 + UV.y * 0.30));
	ALPHA = clamp(cloud * edge_x * edge_y * vertical_grad * opacity, 0.0, 1.0);
}
