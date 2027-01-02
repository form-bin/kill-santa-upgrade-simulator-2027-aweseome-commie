shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D distortion_noise : repeat_enable, filter_linear_mipmap;

uniform float rise_speed = 0.55;
uniform float distortion_strength : hint_range(0.0, 0.05) = 0.012;
uniform float edge_softness : hint_range(0.05, 0.5) = 0.25;
uniform float vertical_fade_top : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	vec2 scroll_uv = UV * vec2(1.5, 1.0) + vec2(0.0, TIME * rise_speed);
	vec2 n = texture(distortion_noise, scroll_uv).rg * 2.0 - 1.0;

	float mask_x = smoothstep(0.0, edge_softness, UV.x) * smoothstep(1.0, 1.0 - edge_softness, UV.x);
	float mask_y = smoothstep(0.0, 0.15, UV.y) * (1.0 - smoothstep(vertical_fade_top, 1.0, UV.y));
	float mask = mask_x * mask_y;

	// Warp only inside the mask; keep ALPHA = 1.0 so edges don't darken
	vec2 warped_screen_uv = SCREEN_UV + n * distortion_strength * mask;
	ALBEDO = texture(screen_tex, warped_screen_uv).rgb;
	ALPHA = 1.0;
}
