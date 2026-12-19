shader_type spatial;
// Água animada (ETAPA 8): ondas no vértice e variação de cor/normal no
// fragmento usando TIME. Funciona no renderer gl_compatibility.

render_mode blend_mix, cull_disabled;

uniform vec4 cor_rasa : source_color = vec4(0.22, 0.48, 0.62, 0.85);
uniform vec4 cor_profunda : source_color = vec4(0.05, 0.16, 0.3, 0.9);
uniform float velocidade = 1.0;
uniform float altura_onda = 0.06;
uniform float frequencia = 0.8;
uniform float opacidade = 0.82;

void vertex() {
	float onda = sin(VERTEX.x * frequencia + TIME * velocidade) * 0.5
		+ cos(VERTEX.z * frequencia * 1.3 + TIME * 0.7 * velocidade) * 0.5;
	VERTEX.y += onda * altura_onda;
}

void fragment() {
	float onda = sin(UV.x * 22.0 + TIME * velocidade) * cos(UV.y * 17.0 + TIME * 0.8 * velocidade);
	float onda2 = sin(UV.x * 9.0 - TIME * 0.6 * velocidade) * sin(UV.y * 13.0 + TIME * 1.1 * velocidade);
	float mistura = 0.5 + 0.5 * (onda * 0.6 + onda2 * 0.4);
	ALBEDO = mix(cor_rasa.rgb, cor_profunda.rgb, mistura);
	ROUGHNESS = 0.06;
	METALLIC = 0.25;
	SPECULAR = 0.6;
	NORMAL = normalize(NORMAL + vec3(onda * 0.18, 0.0, onda2 * 0.18));
	ALPHA = opacidade;
}
