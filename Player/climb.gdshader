shader_type spatial;
render_mode unshaded, blend_add, cull_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.12, 0.35, 0.55);

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float bars = step(0.75, fract(SCREEN_UV.y * 24.0 + TIME * 4.0));
	ALBEDO = tint.rgb * clamp(fresnel + bars * 0.4, 0.0, 1.0);
	ALPHA = tint.a;
}
