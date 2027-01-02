shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never;

uniform vec4 ink_color : source_color = vec4(1.0, 0.92, 0.1, 1.0);
uniform float dot_scale : hint_range(10.0, 120.0) = 55.0;
uniform float dot_opacity : hint_range(0.0, 1.0) = 0.65;
uniform float rim_opacity : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	vec3 n = normalize(NORMAL);
	float ndotl = clamp(dot(n, normalize(vec3(0.4, 0.8, 0.5))), 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.5);

	float cell_px = max(VIEWPORT_SIZE.y / dot_scale, 1.0);
	vec2 cell = fract(FRAGCOORD.xy / cell_px) - 0.5;
	float radius = mix(0.05, 0.42, 1.0 - ndotl * 0.7);
	float dot_mask = 1.0 - smoothstep(radius - 0.05, radius + 0.05, length(cell));

	float mask = clamp(dot_mask * dot_opacity + rim * rim_opacity, 0.0, 1.0);
	ALBEDO = ink_color.rgb;
	ALPHA = mask;
}
