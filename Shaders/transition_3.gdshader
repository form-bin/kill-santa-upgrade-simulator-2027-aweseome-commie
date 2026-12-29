shader_type canvas_item;

uniform sampler2D screen_tex : filter_nearest;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float blob_scale = 7.0;
uniform float wobble_speed = 2.6;
uniform float refraction = 0.08;
uniform float rim_width = 0.07;
uniform vec4 mercury_tint : source_color = vec4(0.88, 0.94, 1.0, 1.0);
uniform vec4 highlight_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);

	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));

	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * value_noise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return v;
}

float mercury_field(vec2 uv, float t) {
	// Bias slightly from top-to-bottom so the liquid peels away cleanly
	float n = fbm(uv * blob_scale + vec2(t * 0.35, -t * 0.55));
	float ripples = sin(uv.y * 28.0 - t * 6.0 + n * 8.0) * 0.035;
	return n + ripples - uv.y * 0.22;
}

void fragment() {
	float t = TIME * wobble_speed;
	float field = mercury_field(UV, t);

	// Threshold rises from below 0 to above 1 so the mercury breaks apart
	float threshold = mix(-0.25, 0.92, progress);
	float edge_dist = field - threshold;

	if (edge_dist < 0.0) {
		discard;
	}

	// Approximate surface normal from finite differences for refraction + specular rim
	float eps = 0.004;
	vec2 grad = vec2(
		mercury_field(UV + vec2(eps, 0.0), t) - field,
		mercury_field(UV + vec2(0.0, eps), t) - field
	) / eps;

	vec2 normal = normalize(grad + vec2(0.0001));
	float rim = 1.0 - smoothstep(0.0, rim_width, edge_dist);

	// Pull the captured frame inward along surface tension as progress advances
	vec2 pull_uv = UV + normal * refraction * progress * (0.4 + rim * 1.4);
	pull_uv.y -= progress * 0.28 * (0.5 + rim);
	pull_uv = clamp(pull_uv, 0.001, 0.999);

	// Subtle chromatic dispersion inside the stretched liquid meniscus
	float split = rim * progress * 0.02;
	vec3 base_col;
	base_col.r = texture(screen_tex, clamp(pull_uv + normal * split, 0.0, 1.0)).r;
	base_col.g = texture(screen_tex, pull_uv).g;
	base_col.b = texture(screen_tex, clamp(pull_uv - normal * split, 0.0, 1.0)).b;

	// Metallic specular sheen along the tearing lip
	float spec = pow(clamp(dot(normalize(grad + vec2(0.6, -0.7)), normalize(vec2(0.5, -0.8))), 0.0, 1.0), 6.0);
	vec3 liquid = mix(base_col * mercury_tint.rgb, highlight_color.rgb, clamp(rim * 0.65 + spec * rim * 0.8, 0.0, 1.0));

	COLOR = vec4(liquid, 1.0);
}
