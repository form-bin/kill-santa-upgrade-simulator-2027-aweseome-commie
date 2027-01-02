shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float wobble_amp : hint_range(0.0, 0.05) = 0.015;
uniform float wobble_speed : hint_range(0.0, 15.0) = 7.0;
uniform vec4 tint : source_color = vec4(1.0, 0.55, 0.2, 1.0);

void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 1.8);
	vec2 uv = SCREEN_UV;
	vec2 offset = vec2(
		sin(uv.y * 90.0 + TIME * wobble_speed),
		cos(uv.x * 90.0 - TIME * wobble_speed * 0.8)
	) * wobble_amp * (0.3 + rim);

	vec3 warped = texture(screen_tex, clamp(uv + offset, vec2(0.001), vec2(0.999))).rgb;
	ALBEDO = mix(warped, warped * tint.rgb * 1.6 + tint.rgb * 0.35, rim * 0.75);
}
