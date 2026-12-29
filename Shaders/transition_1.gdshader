shader_type canvas_item;

uniform sampler2D screen_tex : filter_nearest;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float columns = 64.0;
uniform float randomness = 0.35;
uniform float drop_speed = 1.35;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	float col = floor(UV.x * columns);
	float jitter = (hash11(col) - 0.5) * 2.0 * randomness;
	float offset = clamp(progress * drop_speed + jitter * progress, 0.0, 1.0);

	float y = UV.y - offset;
	if (y < 0.0) {
		discard;
	}
	COLOR = texture(screen_tex, vec2(UV.x, y));
}
