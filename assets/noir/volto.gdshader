shader_type canvas_item;
render_mode unshaded;
// Un volto in bianco e nero duro. Strato A: luce da sinistra, dal centro, da destra e sagoma.
// Strato B: controluce, parti colorate, occhi. La luce si sposta mescolando le tre passate prima di tagliarle.

uniform sampler2D calmo_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D calmo_b : filter_linear_mipmap, repeat_disable;
uniform sampler2D furioso_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D furioso_b : filter_linear_mipmap, repeat_disable;
uniform float ira = 0.0;
uniform float lampada = 0.0;           // -1 sinistra, 1 destra
uniform float luce = 1.0;
uniform float ciglia = 0.0;            // 1 = occhi chiusi
uniform vec4 occhi = vec4(0.58, 0.42, 0.46, 0.42);
uniform float sguardo = 0.0;
uniform float iride = 1.0;             // 0 = lenti bianche, senza pupille
uniform vec3 accento : source_color = vec3(0.85, 0.03, 0.06);

const vec2 PROPORZIONI = vec2(1.0, 660.0 / 720.0);

float pupilla(vec2 uv, vec2 centro) {
	float d = length((uv - centro - vec2(sguardo * 0.0062, 0.0)) * PROPORZIONI);
	return 1.0 - smoothstep(0.0066, 0.0078, d);
}

void fragment() {
	vec4 a = mix(texture(calmo_a, UV), texture(furioso_a, UV), ira);
	vec3 b = mix(texture(calmo_b, UV).rgb, texture(furioso_b, UV).rgb, ira);
	float chiave = mix(a.g, lampada < 0.0 ? a.r : a.b, abs(lampada)) * luce;
	float duro = smoothstep(0.34, 0.46, chiave);
	float lume = max(duro * mix(0.55, 1.0, smoothstep(0.42, 0.85, chiave)), pow(chiave, 1.6) * 0.34);
	lume = max(lume, smoothstep(0.42, 0.62, b.r) * 0.92 + b.r * 0.10);

	float nero = max(pupilla(UV, occhi.xy), pupilla(UV, occhi.zw)) * iride;
	float bianco = 0.90 * (1.0 - nero) * (1.0 - ciglia);
	lume = mix(lume, bianco, b.b);

	vec3 tinta = accento * (0.22 + 1.05 * max(lume, pow(max(chiave, b.r), 0.7)));
	vec3 colore = mix(vec3(lume), tinta, b.g);
	COLOR = vec4(colore * smoothstep(0.0, 0.16, 1.0 - UV.y), a.a) * COLOR;     // COLOR porta le dissolvenze
}
