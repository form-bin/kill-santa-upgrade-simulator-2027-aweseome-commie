shader_type canvas_item;

uniform sampler2D screen_tex : filter_nearest;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float fold_angle = 0.25;          // radians: tilt the fold line
uniform float perspective = 1.6;          // foreshortening strength
uniform float edge_glow_width = 0.03;
uniform vec4 edge_color : source_color = vec4(0.4, 1.0, 0.9, 1.0);

vec2 rotate_uv(vec2 uv, vec2 pivot, float a) {
	float c = cos(a);
	float s = sin(a);
	vec2 d = uv - pivot;
	return vec2(d.x * c - d.y * s, d.x * s + d.y * c) + pivot;
}

void fragment() {
	vec2 pivot = vec2(0.5, 0.5);
	vec2 r_uv = rotate_uv(UV, pivot, fold_angle);

	// Distance from center along the fold axis
	float axis = r_uv.y - 0.5;
	float half_open = progress * 0.55;

	// Once the fold gap opens past the pixel, discard so the new scene shows through
	if (abs(axis) < half_open) {
		discard;
	}

	// Pinch remaining halves toward the crease with perspective compression
	float sign_side = sign(axis);
	float dist_from_gap = abs(axis) - half_open;
	float remaining = max(0.5 - half_open, 0.0001);
	float compressed = pow(clamp(dist_from_gap / remaining, 0.0, 1.0), 1.0 / perspective);
	float folded_axis = 0.5 + sign_side * (compressed * 0.5);

	vec2 sample_r_uv = vec2(r_uv.x, folded_axis);
	vec2 sample_uv = rotate_uv(sample_r_uv, pivot, -fold_angle);

	if (sample_uv.x < 0.0 || sample_uv.x > 1.0 || sample_uv.y < 0.0 || sample_uv.y > 1.0) {
		discard;
	}

	// Slight RGB split near the tearing seam
	float seam_dist = abs(axis) - half_open;
	float split = smoothstep(edge_glow_width * 3.0, 0.0, seam_dist) * progress * 0.025;
	vec2 dir = normalize(vec2(cos(fold_angle), sin(fold_angle) + 0.0001));

	float r = texture(screen_tex, clamp(sample_uv + dir * split, 0.0, 1.0)).r;
	float g = texture(screen_tex, sample_uv).g;
	float b = texture(screen_tex, clamp(sample_uv - dir * split, 0.0, 1.0)).b;
	vec3 col = vec3(r, g, b);

	// Bright fold-crease highlight
	float glow = smoothstep(edge_glow_width, 0.0, seam_dist) * (1.0 - smoothstep(0.85, 1.0, progress));
	col = mix(col, edge_color.rgb, glow * 0.85);

	COLOR = vec4(col, 1.0);
}
