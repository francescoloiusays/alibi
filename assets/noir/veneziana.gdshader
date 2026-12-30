shader_type canvas_item;
render_mode unshaded;
// La scritta del titolo tagliata dalla luce di una veneziana: tagli sottili in alto, larghi in basso.

uniform float alta = 200.0;
uniform float passo = 15.0;
varying vec2 punto;

void vertex() {
	punto = VERTEX;
}

void fragment() {
	float giu = clamp(punto.y / alta, 0.0, 1.0);
	float taglio = mix(0.0, 0.42, smoothstep(0.42, 1.0, giu));
	float riga = abs(fract(punto.y / passo) - 0.5) * 2.0;
	COLOR.a *= smoothstep(taglio - 0.06, taglio + 0.06, riga + step(taglio, 0.001));
}
