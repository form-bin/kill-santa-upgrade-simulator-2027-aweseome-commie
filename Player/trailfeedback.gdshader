shader_type canvas_item;

uniform sampler2D current_frame : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D prev_trail : filter_linear_mipmap;
uniform float decay : hint_range(0.0, 0.99) = 0.86;
uniform vec2 drift = vec2(0.0, 0.0);

void fragment() {
	vec3 live_rgb = texture(current_frame, SCREEN_UV).rgb;
	vec2 trail_uv = clamp(SCREEN_UV + drift, vec2(0.0), vec2(1.0));
	vec3 prev_rgb = texture(prev_trail, trail_uv).rgb;

	// Keep the brighter/smearing previous frame so fast motion leaves ghosts.
	vec3 mixed = max(live_rgb * 0.35, prev_rgb * decay);
	COLOR = vec4(mixed, 1.0);
}
