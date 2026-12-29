shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float crush : hint_range(0.0, 1.0) = 0.0;
uniform float min_blocks : hint_range(2.0, 64.0) = 8.0;
uniform float color_steps : hint_range(2.0, 32.0) = 3.0;
uniform float jitter : hint_range(0.0, 0.12) = 0.045;
uniform float grid_edge_flash : hint_range(0.0, 1.0) = 0.35;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	if (crush <= 0.001) {
		COLOR = texture(screen_tex, SCREEN_UV);
	} else {
		float aspect = SCREEN_PIXEL_SIZE.x / max(SCREEN_PIXEL_SIZE.y, 0.0001);
		float drive = pow(crush, 0.32);
		float blocks_y = mix(512.0, min_blocks, drive);
		vec2 grid = vec2(blocks_y * aspect, blocks_y);

		vec2 uv_cell = SCREEN_UV * grid;
		vec2 cell = floor(uv_cell);
		vec2 snapped_uv = (cell + 0.5) / grid;

		float j_amt = jitter * pow(crush, 1.35);
		vec2 rand_offset = (vec2(
			hash21(cell + floor(TIME * 60.0)),
			hash21(cell.yx - floor(TIME * 60.0))
		) - 0.5) * 2.0 * j_amt;

		vec3 col = texture(screen_tex, clamp(snapped_uv + rand_offset, 0.001, 0.999)).rgb;

		float steps = mix(256.0, color_steps, smoothstep(0.05, 0.65, crush));
		vec3 crushed_col = floor(col * steps + 0.5) / steps;

		// Subtle cell-border snap for extra crunch
		vec2 edge = abs(fract(uv_cell) - 0.5);
		float border = smoothstep(0.45, 0.5, max(edge.x, edge.y));
		crushed_col = mix(crushed_col, crushed_col * 0.35 + vec3(0.45, 0.05, 0.05), border * grid_edge_flash * crush);

		float hard_mix = smoothstep(0.02, 0.22, crush);
		COLOR = vec4(mix(col, crushed_col, hard_mix), 1.0);
	}
}
