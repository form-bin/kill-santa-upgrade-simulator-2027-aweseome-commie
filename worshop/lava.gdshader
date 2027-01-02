shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D lava_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D distortion_noise : repeat_enable, filter_linear_mipmap;

uniform vec2 flow_speed = vec2(0.03, -0.02);
uniform float warp_strength : hint_range(0.0, 0.25) = 0.04;
uniform float emission_strength : hint_range(0.0, 8.0) = 2.5;

void fragment() {
	vec2 warp = (texture(distortion_noise, UV * 2.0 - TIME * flow_speed * 0.6).rg * 2.0 - 1.0) * warp_strength;
	vec3 col = texture(lava_albedo, UV + TIME * flow_speed + warp).rgb;

	ALBEDO = col;
	EMISSION = col * emission_strength;
}
