shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec2 center = vec2(0.5, 0.5);
uniform float ring_radius_max : hint_range(0.05, 1.5) = 0.65;
uniform float ring_thickness : hint_range(0.005, 0.25) = 0.06;
uniform float refraction_strength : hint_range(0.0, 0.2) = 0.05;
uniform float chromatic_split : hint_range(0.0, 0.03) = 0.01;
uniform float aspect_ratio = 1.7777778;

void fragment() {
	vec2 delta = SCREEN_UV - center;
	vec2 aspect_delta = vec2(delta.x * aspect_ratio, delta.y);
	float dist = length(aspect_delta);

	// Expand the ring outward as progress goes 0.0 -> 1.0
	float radius = progress * ring_radius_max;
	float band = smoothstep(radius - ring_thickness, radius, dist)
			   * (1.0 - smoothstep(radius, radius + ring_thickness, dist));

	// Signed wave across the ring so one side pushes out and the other pulls in
	float signed_ring = (dist - radius) / max(ring_thickness, 0.001);
	float profile = band * cos(signed_ring * 1.5707963);

	vec2 dir = length(aspect_delta) > 0.0001 ? normalize(delta) : vec2(0.0);
	float strength = profile * refraction_strength * intensity * (1.0 - progress * 0.5);

	vec2 offset = dir * strength;
	float split = chromatic_split * abs(profile) * intensity;

	vec2 uv_r = clamp(SCREEN_UV + offset + dir * split, vec2(0.001), vec2(0.999));
	vec2 uv_g = clamp(SCREEN_UV + offset, vec2(0.001), vec2(0.999));
	vec2 uv_b = clamp(SCREEN_UV + offset - dir * split, vec2(0.001), vec2(0.999));

	float r = texture(screen_tex, uv_r).r;
	float g = texture(screen_tex, uv_g).g;
	float b = texture(screen_tex, uv_b).b;

	// Subtle heat/glint edge along the crest of the shockwave
	float glint = max(profile, 0.0) * intensity * 0.25;
	COLOR = vec4(vec3(r, g, b) + vec3(1.0, 0.85, 0.65) * glint, 1.0);
}
