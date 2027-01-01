shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 hold_uv = vec2(0.5, 0.5);
uniform float shock_t = 10.0;
uniform float shock_strength = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float dist = distance(uv, hold_uv);
	float wave = sin((dist - shock_t * 0.45) * 42.0);
	float mask = smoothstep(0.7, 1.0, wave) * exp(-dist * 4.0) * clamp(shock_strength, 0.0, 1.0);

	vec2 dir = normalize(uv - hold_uv + vec2(0.0001));
	vec2 offset = dir * mask * 0.02;

	vec3 col = vec3(
		texture(screen_tex, uv + offset).r,
		texture(screen_tex, uv).g,
		texture(screen_tex, uv - offset).b
	);
	COLOR = vec4(col, 1.0);
}
