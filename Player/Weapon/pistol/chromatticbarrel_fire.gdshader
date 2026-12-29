shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec2 center = vec2(0.5, 0.5);
uniform float aspect_ratio = 1.7777778;

uniform float barrel_strength : hint_range(0.0, 0.5) = 0.14;
uniform float falloff_radius : hint_range(0.2, 2.0) = 0.95;
uniform float split_strength : hint_range(0.0, 0.08) = 0.022;

vec2 snap_uv(vec2 uv, vec2 dir, float aspect_dist, float amount) {
	// Bulge outward near center/aim and taper smoothly toward edges
	float falloff = smoothstep(falloff_radius, 0.0, aspect_dist);
	float snap = amount * falloff * falloff;
	vec2 snapped = uv - dir * snap;
	return clamp(snapped, vec2(0.001), vec2(0.999));
}

void fragment() {
	vec2 delta = SCREEN_UV - center;
	vec2 aspect_delta = vec2(delta.x * aspect_ratio, delta.y);
	float aspect_dist = length(aspect_delta);
	vec2 dir = aspect_dist > 0.0001 ? delta / aspect_dist : vec2(0.0);

	float snap_amt = barrel_strength * intensity;
	float split_amt = split_strength * intensity * (0.35 + 0.65 * smoothstep(1.2, 0.0, aspect_dist));

	// Slight punchy curve so the initial snap hits harder than the tail
	float r_amt = snap_amt + split_amt * 1.25;
	float g_amt = snap_amt;
	float b_amt = max(0.0, snap_amt - split_amt * 1.25);

	vec2 uv_r = snap_uv(SCREEN_UV, dir, aspect_dist, r_amt);
	vec2 uv_g = snap_uv(SCREEN_UV, dir, aspect_dist, g_amt);
	vec2 uv_b = snap_uv(SCREEN_UV, dir, aspect_dist, b_amt);

	float r = texture(screen_tex, uv_r).r;
	float g = texture(screen_tex, uv_g).g;
	float b = texture(screen_tex, uv_b).b;

	COLOR = vec4(r, g, b, 1.0);
}
