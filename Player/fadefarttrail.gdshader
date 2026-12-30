shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D echo_near : filter_linear;
uniform sampler2D echo_far : filter_linear;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
uniform float echo_strength : hint_range(0.0, 1.0) = 0.65;
uniform vec2 drift = vec2(0.012, -0.006);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 base = texture(screen_tex, uv).rgb;

	vec3 near_c = vec3(
		texture(echo_near, clamp(uv + drift, vec2(0.0), vec2(1.0))).r,
		texture(echo_near, uv).g,
		texture(echo_near, clamp(uv - drift, vec2(0.0), vec2(1.0))).b
	);
	vec3 far_c = texture(echo_far, clamp(uv + drift * 2.2, vec2(0.0), vec2(1.0))).rgb;

	// Ghosting peaks on motion/edges rather than flooding the whole frame.
	vec3 ghosts = max(near_c * 0.85, far_c * 0.55);
	vec3 diff = max(ghosts - base * 0.7, vec3(0.0));
	vec3 col = base + diff * echo_strength * fade;

	COLOR = vec4(col, 1.0);
}
