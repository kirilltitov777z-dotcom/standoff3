shader_type canvas_item;

// Холодный дневной туман каменного города.
uniform float amount = 0.10;

void fragment() {
	float f = 0.5 + 0.5 * sin(UV.x * 7.0 + TIME * 0.25) * sin(UV.y * 5.0 - TIME * 0.18);
	COLOR.rgb = mix(COLOR.rgb, vec3(0.65, 0.73, 0.84), amount * f);
	COLOR.a = min(COLOR.a, 0.22);
}
