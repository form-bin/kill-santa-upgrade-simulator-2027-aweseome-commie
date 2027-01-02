shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float brightness : hint_range(0.5, 12.0) = 4.5;
uniform float core_softness : hint_range(0.05, 0.8) = 0.2;
uniform float wobble_strength : hint_range(0.0, 0.35) = 0.14;

varying vec4 v_color;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz), 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz), 0.0),
		vec4(normalize(INV_VIEW_MATRIX[2].xyz), 0.0),
		MODELVIEW_MATRIX[3]
	);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODELVIEW_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODELVIEW_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODELVIEW_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0)
	);
	v_color = COLOR;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float dist = length(p);
	float angle = atan(p.y, p.x);

	float wobble = wobble_strength * (
		0.6 * sin(angle * 5.0 + TIME * 4.0) +
		0.4 * cos(angle * 9.0 - TIME * 6.0)
	);
	float edge = clamp(0.88 + wobble, 0.35, 1.0);
	float mask = smoothstep(edge, core_softness, dist);
	float alpha = mask * v_color.a;

	if (alpha < 0.01) {
		discard;
	}

	ALBEDO = v_color.rgb * brightness;
	ALPHA = alpha;
}
