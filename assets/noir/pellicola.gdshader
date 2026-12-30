shader_type canvas_item;
render_mode unshaded;
// Grana leggera sopra tutto, dodici volte al secondo.

uniform float forza = 0.055;

float caso(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	float n = caso(floor(FRAGCOORD.xy / 1.6) + floor(mod(TIME, 60.0) * 12.0) * 37.0) - 0.5;
	COLOR = vec4(vec3(step(0.0, n)), abs(n) * 2.0 * forza);
}
