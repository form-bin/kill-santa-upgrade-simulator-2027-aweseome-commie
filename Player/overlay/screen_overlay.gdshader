shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform int color_levels : hint_range(2, 16) = 4;
uniform float saturation : hint_range(0.0, 4.0) = 0.0;
uniform float vibrance : hint_range(0.0, 2.0) = 0.0;
uniform float contrast : hint_range(0.5, 3.0) = 1.15;
uniform float dither_strength : hint_range(0.0, 2.5) = 1.1;
uniform float dither_cell_size : hint_range(1.0, 32.0) = 8.0;
uniform float boil_fps : hint_range(0.0, 30.0) = 8.0;
uniform float boil_amount : hint_range(0.0, 2.0) = 0.55;
uniform float drift_speed : hint_range(0.0, 2.0) = 0.25;
uniform int pixel_scale : hint_range(1, 8) = 3;
uniform bool hard_cutoff = true;

const float BAYER4[16] = float[](
	0.0 / 16.0,  8.0 / 16.0,  2.0 / 16.0, 10.0 / 16.0,
	12.0 / 16.0, 4.0 / 16.0, 14.0 / 16.0,  6.0 / 16.0,
	3.0 / 16.0, 11.0 / 16.0,  1.0 / 16.0,  9.0 / 16.0,
	15.0 / 16.0, 7.0 / 16.0, 13.0 / 16.0,  5.0 / 16.0
);

float bayer4(ivec2 p) {
	int x = p.x & 3;
	int y = p.y & 3;
	return BAYER4[y * 4 + x];
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec3 apply_sat_and_vibrance(vec3 col, float sat, float vib) {
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float chroma = max(col.r, max(col.g, col.b)) - min(col.r, min(col.g, col.b));
	float vib_boost = (1.0 - clamp(chroma * 1.4, 0.0, 1.0)) * vib;
	return clamp(mix(vec3(luma), col, max(sat + vib_boost, 0.0)), 0.0, 1.0);
}

void fragment() {
	// Use SCREEN_UV directly so sampling stays aligned with the viewport.
	vec2 tex_size = vec2(textureSize(screen_tex, 0));
	float scale = float(max(pixel_scale, 1));
	vec2 snapped_frag = floor(FRAGCOORD.xy / scale) * scale;
	vec2 uv = clamp(snapped_frag / tex_size, vec2(0.0), vec2(1.0));

	vec3 col = texture(screen_tex, uv).rgb;

	// Contrast, then saturation/vibrance (no post-quantization boost).
	col = clamp((col - 0.5) * contrast + 0.5, 0.0, 1.0);
	col = apply_sat_and_vibrance(col, saturation, vibrance);

	// 
	float cell = max(dither_cell_size, 1.0);
	vec2 cell_coord = floor(FRAGCOORD.xy / cell);
	vec2 boil_coord = floor(FRAGCOORD.xy / max(cell * 0.75, 1.0));

	float stepped_t = (boil_fps > 0.0) ? floor(TIME * boil_fps) / boil_fps : TIME;
	float bayer = (bayer4(ivec2(cell_coord)) - 0.5) * 1.65;
	float boil_noise = (hash21(boil_coord + floor(stepped_t * 17.0)) - 0.5) * 1.1 * boil_amount;
	float drift = sin(cell_coord.y * 0.45 + TIME * drift_speed * 6.2831) * 0.3;
	float threshold = (bayer + boil_noise + drift) * dither_strength;

	float steps = float(max(color_levels - 1, 1));
	vec3 out_col;

	if (hard_cutoff) {
		vec3 scaled = clamp(col * steps, 0.0, steps);
		vec3 base_lvl = floor(scaled);
		vec3 frac_lvl = scaled - base_lvl;
		float cutoff = clamp(0.5 + threshold * 0.5, 0.0, 1.0);
		out_col = (base_lvl + step(cutoff, frac_lvl)) / steps;
	} else {
		out_col = clamp(col * steps + threshold, 0.0, steps) / steps;
	}

	// Hard saturation gate
	float final_luma = dot(out_col, vec3(0.299, 0.587, 0.114));
	float sat_gate = clamp(saturation, 0.0, 1.0);
	out_col = mix(vec3(final_luma), out_col, sat_gate);

	COLOR = vec4(clamp(out_col, 0.0, 1.0), 1.0);
}
