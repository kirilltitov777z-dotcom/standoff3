shader_type canvas_item;

// Жаркая дымка пустыни: тёплый сдвиг цвета и мягкое дрожание полос.
uniform float strength = 0.018;

void fragment() {
	float w = sin(UV.y * 34.0 + TIME * 2.2) * strength;
	COLOR.r += w;
	COLOR.b -= w * 0.7;
	COLOR.a = min(COLOR.a, 0.16);
}
