shader_type canvas_item;

// Лёгкий «пробегающий» блик по меню. Без выборки экрана — слабый ПК тянет.
uniform float speed = 0.22;
uniform float strength = 0.055;

void fragment() {
	float x = fract(UV.x * 0.75 + UV.y * 0.45 - TIME * speed);
	float band = smoothstep(0.40, 0.50, x) * (1.0 - smoothstep(0.50, 0.60, x));
	COLOR.rgb += vec3(1.0, 0.94, 0.78) * band * strength;
}
