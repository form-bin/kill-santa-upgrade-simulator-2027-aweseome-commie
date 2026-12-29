shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float bands : hint_range(4.0, 240.0) = 48.0;
uniform float max_tear : hint_range(0.0, 0.25) = 0.08;
uniform float chromatic_split : hint_range(0.0, 0.03) = 0.008;
uniform float speed : hint_range(0.0, 60.0) = 28.0;
uniform float threshold : hint_range(0.0, 1.0) = 0.55;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	float band_id = floor(SCREEN_UV.y * bands);
	float roll = hash11(band_id + floor(TIME * speed));

	float tear_amount = 0.0;
	if (roll > threshold) {
		float sign_dir = hash11(band_id * 3.7 + 1.1) < 0.5 ? -1.0 : 1.0;
		float wave = 0.65 + 0.35 * sin(TIME * 45.0 + band_id * 1.9);
		tear_amount = sign_dir * max_tear * intensity * wave * ((roll - threshold) / max(1.0 - threshold, 0.001));
	}

	vec2 base_uv = vec2(fract(SCREEN_UV.x + tear_amount), SCREEN_UV.y);
	float split = chromatic_split * intensity * (abs(tear_amount) / max(max_tear, 0.001) + 0.25);

	float r = texture(screen_tex, vec2(fract(base_uv.x + split), base_uv.y)).r;
	float g = texture(screen_tex, base_uv).g;
	float b = texture(screen_tex, vec2(fract(base_uv.x - split), base_uv.y)).b;

	// Optional subtle scanline darkening inside torn bands
	float scan = 0.85 + 0.15 * sin(SCREEN_UV.y * 3.14159265 * bands * 2.0);
	COLOR = vec4(vec3(r, g, b) * mix(1.0, scan, intensity * 0.5), 1.0);
}
