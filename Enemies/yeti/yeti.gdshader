shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float warp_speed : hint_range(0.0, 10.0) = 3.2;
uniform float swirl_amount : hint_range(0.0, 4.0) = 1.35;
uniform vec3 purple_tint : source_color = vec3(0.68, 0.14, 1.0);
uniform vec3 deep_violet : source_color = vec3(0.18, 0.02, 0.42);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - 0.5;
	float dist = length(centered);
	float angle = atan(centered.y, centered.x);

	float t = TIME * warp_speed;
	float twist = sin(dist * 14.0 - t * 2.2) * swirl_amount * 0.06;
	float wave = cos(angle * 3.0 + dist * 9.0 - t) * 0.025;

	vec2 warped_uv = uv + (centered * twist + vec2(cos(angle), sin(angle)) * wave) * intensity;
	warped_uv = clamp(warped_uv, vec2(0.001), vec2(0.999));

	// Subtle RGB split along the radial warp
	float split = 0.015 * intensity;
	float r = texture(screen_tex, clamp(warped_uv + vec2(split, 0.0), 0.0, 1.0)).r;
	float g = texture(screen_tex, warped_uv).g;
	float b = texture(screen_tex, clamp(warped_uv - vec2(split, 0.0), 0.0, 1.0)).b;
	vec3 col = vec3(r, g, b);

	// Psychedelic purple interference + vignette
	float rings = 0.5 + 0.5 * sin(dist * 26.0 - t * 4.0 + angle * 2.0);
	vec3 psyche = mix(deep_violet, purple_tint, rings);
	float vig = smoothstep(0.15, 0.95, dist * 1.45);

	col = mix(col, col * psyche * 1.65 + psyche * 0.25, intensity * (0.45 + 0.45 * vig));
	COLOR = vec4(col, 1.0);
}
