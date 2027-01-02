shader_type canvas_item;

uniform float shake_strength : hint_range(0.0, 20.0) = 5.0;
uniform float shake_speed : hint_range(1.0, 60.0) = 32.0;

uniform float glitch_chance : hint_range(0.0, 1.0) = 0.22;
uniform float glitch_speed : hint_range(1.0, 40.0) = 16.0;
uniform float glitch_slices : hint_range(1.0, 32.0) = 10.0;
uniform float glitch_offset : hint_range(0.0, 0.25) = 0.06;

uniform float rgb_split : hint_range(0.0, 0.04) = 0.008;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	float t = floor(TIME * shake_speed);
	vec2 jitter = vec2(
		hash11(t * 1.73 + 11.0) * 2.0 - 1.0,
		hash11(t * 2.91 + 37.0) * 2.0 - 1.0
	);
	VERTEX += jitter * shake_strength;
}

void fragment() {
	vec2 uv = UV;

	// Occasional horizontal scanline/slice glitch bursts
	float burst_tick = floor(TIME * glitch_speed);
	float burst_roll = hash11(burst_tick * 3.17);

	float slice_shift = 0.0;
	if (burst_roll < glitch_chance) {
		float band = floor(uv.y * glitch_slices);
		float band_roll = hash21(vec2(band, burst_tick));
		if (band_roll < 0.45) {
			slice_shift = (hash21(vec2(band + 9.0, burst_tick)) * 2.0 - 1.0) * glitch_offset;
		}
	}

	vec2 glitched_uv = uv + vec2(slice_shift, 0.0);

	// Slight RGB split during active glitch slices or strong bursts
	float split = rgb_split * (abs(slice_shift) > 0.0001 ? 1.6 : 0.25);
	float r = texture(TEXTURE, glitched_uv + vec2(split, 0.0)).r;
	float g = texture(TEXTURE, glitched_uv).g;
	float b = texture(TEXTURE, glitched_uv - vec2(split, 0.0)).b;
	float a = texture(TEXTURE, glitched_uv).a;

	// Keep alpha clean at edges so UV shifts don't smear outside the glyph bounds
	vec4 tex = vec4(r, g, b, a);
	COLOR = tex * COLOR;
}
