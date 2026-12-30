shader_type canvas_item;
render_mode unshaded;
// Una scena resa in Blender: rosso = luce, verde = rosso acceso, blu = vetri.
// Qui si muovono la nebbia, la pioggia, i lampi e la grana della pellicola.

uniform sampler2D quadro : filter_linear, repeat_disable;
uniform vec4 finestra = vec4(0.0, 0.0, 1.0, 1.0);   // dove cade l'immagine nel rettangolo: angolo e misura
uniform vec2 misura = vec2(720.0, 640.0);
uniform vec3 accento : source_color = vec3(0.9, 0.05, 0.08);
uniform float forza = 1.0;
uniform float luce = 1.0;
uniform float lampada = 0.0;                          // -1 sinistra, 1 destra
uniform float pioggia = 0.0;                          // davanti a tutto
uniform float vetri = 1.0;                            // acqua e lampi dietro le finestre
uniform vec3 sfuma = vec3(0.0, 0.0, 0.0);             // quanto si spegne in alto, in basso, ai lati

float caso(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float nuvola(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), f.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Righe d'acqua sottili: colonne, ognuna con la sua velocita'.
float righe(vec2 p, float lunga) {
	float colonna = floor(p.x);
	float r = caso(vec2(colonna, 7.0));
	float y = fract(p.y + TIME * (1.6 + r) + r * 9.0);
	return smoothstep(1.0 - lunga, 1.0, y) * (1.0 - smoothstep(0.2, 0.5, abs(fract(p.x) - 0.5))) * step(0.45, r);
}

void fragment() {
	vec2 dove = (UV - finestra.xy) / finestra.zw;
	vec3 q = texture(quadro, dove).rgb;
	vec2 dentro = step(vec2(0.0), dove) * step(dove, vec2(1.0));
	vec2 px = UV * misura;
	float fumo = nuvola(px / 170.0 + vec2(TIME * 0.05, TIME * 0.012)) * 0.65 + nuvola(px / 60.0 - vec2(TIME * 0.09, 0.0)) * 0.35;
	float lume = pow(q.r, 1.25) * forza * (0.80 + 0.40 * fumo);
	lume *= 1.0 + 0.30 * lampada * (UV.x - 0.5) * 2.0;

	float giro = fract(TIME / 17.0) * 17.0;
	float lampo = exp(-giro * 5.0) + 0.6 * exp(-abs(giro - 0.45) * 9.0);
	float gocce = righe(vec2(px.x / 5.0, px.y / 260.0 * -1.0), 0.35);
	lume *= mix(1.0, (0.80 + 0.55 * lampo) - 0.30 * gocce, q.b * vetri);

	vec2 obliqua = vec2(px.x + px.y * 0.10, -px.y);
	float acqua = righe(vec2(obliqua.x / 3.2, obliqua.y / 900.0), 0.11) * 0.26 + righe(vec2(obliqua.x / 2.0 + 40.0, obliqua.y / 640.0), 0.09) * 0.13;
	lume += acqua * pioggia;
	lume *= mix(0.35, 1.0, luce);

	vec3 colore = mix(vec3(lume), accento * (0.75 + 0.5 * fumo) * mix(0.5, 1.0, luce), q.g);
	float spento = 1.0;
	spento *= sfuma.x > 0.0 ? smoothstep(0.0, sfuma.x, UV.y) : 1.0;
	spento *= sfuma.y > 0.0 ? smoothstep(0.0, sfuma.y, 1.0 - UV.y) : 1.0;
	float lato = min(dove.x, 1.0 - dove.x);
	spento *= sfuma.z > 0.0 ? smoothstep(0.0, sfuma.z, lato) : 1.0;
	COLOR = vec4(max(colore * dentro.x * dentro.y * spento, vec3(0.0196)), 1.0) * COLOR;     // mai piu' nero dello sfondo; COLOR porta le dissolvenze
}
