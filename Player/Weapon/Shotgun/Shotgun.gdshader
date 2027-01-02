shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blast : hint_range(0.0, 1.0) = 0.0; // drive 1.0 on shot, decay to 0.0
uniform vec2 center = vec2(0.5, 0.5);
uniform float ring_width : hint_range(0.02, 0.25) = 0.09;
uniform float abberation : hint_range(0.0, 0.05) = 0.022;
uniform float flash_strength : hint_range(0.0, 1.5) = 0.65;

void fragment() {
	if (blast <= 0.001) {
		COLOR = texture(screen_tex, SCREEN_UV);
	} else {
		vec2 dir = SCREEN_UV - center;
		float dist = length(dir);
		vec2 n = dist > 0.0001 ? dir / dist : vec2(0.0);

		// Expanding shockwave ring
		float radius = (1.0 - blast) * 0.95;
		float ring = exp(-pow((dist - radius) / ring_width, 2.0)) * blast;

		// Warp + RGB split concentrated on the wave & peak hit
		float warp = (ring * 0.08 + blast * blast * 0.025);
		vec2 uv = SCREEN_UV - n * warp;
		float split = abberation * (blast * blast + ring * 0.9);

		float r = texture(screen_tex, uv + n * split).r;
		float g = texture(screen_tex, uv).g;
		float b = texture(screen_tex, uv - n * split).b;
		vec3 col = vec3(r, g, b);

		// Violent punch: white-hot core on frame 1, slight contrast slam, zero muddy wash
		col += vec3(1.0, 0.92, 0.78) * (blast * blast * flash_strength + ring * 0.55);
		col = (col - 0.5) * (1.0 + blast * 0.45) + 0.5;

		COLOR = vec4(max(col, vec3(0.0)), 1.0);
	}
}
