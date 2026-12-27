shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float effect_mix : hint_range(0.0, 1.0) = 0.65;
uniform float warp_strength : hint_range(0.0, 0.05) = 0.008;
uniform float hue_speed : hint_range(0.0, 2.0) = 0.35;

vec3 hue_shift(vec3 col, float shift) {
	const vec3 k = vec3(0.57735, 0.57735, 0.57735);
	float cos_angle = cos(shift);
	return vec3(
		col * cos_angle +
		cross(k, col) * sin(shift) +
		k * dot(k, col) * (1.0 - cos_angle)
	);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 offset = vec2(
		sin(uv.y * 10.0 + TIME * 1.6),
		cos(uv.x * 10.0 - TIME * 1.3)
	) * warp_strength;

	vec2 sample_uv = clamp(uv + offset, vec2(0.001), vec2(0.999));
	vec3 base_col = texture(screen_texture, uv).rgb;
	vec3 warped_col = texture(screen_texture, sample_uv).rgb;
	vec3 shifted = clamp(hue_shift(warped_col, TIME * hue_speed * 6.28318), 0.0, 1.0);

	COLOR = vec4(mix(base_col, shifted, effect_mix), 1.0);
}
