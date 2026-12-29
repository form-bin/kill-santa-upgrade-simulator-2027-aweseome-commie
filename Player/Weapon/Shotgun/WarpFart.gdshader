shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	vec3 inv = vec3(1.0) - c;
	// Push midtones toward high-contrast posterized negative
	vec3 solar = mix(inv, abs(c - 0.5) * 2.0, 0.45);
	COLOR = vec4(mix(c, solar, flash), 1.0);
}
