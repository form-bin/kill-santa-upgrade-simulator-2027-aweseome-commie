shader_type canvas_item;

uniform float speed : hint_range(0.0, 5.0) = 1.0;
uniform float strength : hint_range(0.0, 0.05) = 0.01;
uniform float frequency : hint_range(1.0, 30.0) = 8.0;

void fragment() {
	vec2 uv = UV;
	// Gently shift X and Y coordinates using overlapping sine waves
	uv.x += sin(uv.y * frequency + TIME * speed) * strength;
	uv.y += cos(uv.x * frequency + TIME * speed * 0.8) * strength;
	
	COLOR = texture(TEXTURE, uv);
}
