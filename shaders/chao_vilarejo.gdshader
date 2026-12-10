shader_type spatial;
// Chão do vilarejo: pedras (calçamento) e lama misturadas por ruído, grama nas bordas e poças nas partes baixas.
uniform sampler2D pedra_cor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D pedra_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D pedra_arm : filter_linear_mipmap, repeat_enable;
uniform sampler2D lama_cor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D lama_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_cor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grama_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform float escala_pedra = 0.55;
uniform float escala_lama = 0.2;
uniform float escala_grama = 0.18;
uniform vec2 centro = vec2(0.0, 0.0);
uniform vec2 meio_tamanho = vec2(30.0, 34.0);   // retângulo calçado; fora dele vira grama
uniform vec4 tom_pedra : source_color = vec4(0.5, 0.38, 0.28, 1.0);
uniform float umidade = 0.0;                      // chuva/noite: mais poças e brilho
varying vec3 v_mundo;

void vertex() {
	v_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_mundo.xz;
	float n1 = texture(ruido, p * 0.025).r;
	float n2 = texture(ruido, p * 0.11 + vec2(0.37, 0.71)).r;
	// pedras x lama: pedras dominam no centro das ruas, lama em manchas
	float lama = smoothstep(0.36, 0.56, n1 * 0.7 + n2 * 0.3);
	// grama fora do retângulo do vilarejo (borda irregular)
	vec2 d = abs(p - centro) - meio_tamanho;
	float fora = max(d.x, d.y) + (n2 - 0.5) * 8.0;
	float grama = smoothstep(-2.0, 4.0, fora);
	vec3 cp = texture(pedra_cor, p * escala_pedra).rgb * tom_pedra.rgb;
	vec3 cl = texture(lama_cor, p * escala_lama).rgb * vec3(0.62, 0.47, 0.34);
	vec3 cg = texture(grama_cor, p * escala_grama).rgb;
	vec3 np = texture(pedra_nor, p * escala_pedra).rgb;
	vec3 nl = texture(lama_nor, p * escala_lama).rgb;
	vec3 ng = texture(grama_nor, p * escala_grama).rgb;
	vec3 arm = texture(pedra_arm, p * escala_pedra).rgb;
	vec3 cor = mix(cp, cl, lama);
	vec3 nor = mix(np, nl, lama);
	float rough = mix(arm.g, 0.95, lama);
	float ao = mix(arm.r, 1.0, lama);
	cor = mix(cor, cg, grama);
	nor = mix(nor, ng, grama);
	rough = mix(rough, 0.95, grama);
	// poças nas partes baixas (só no calçado)
	float poca = smoothstep(0.30 + umidade * 0.12, 0.24 + umidade * 0.12, n2 * 0.6 + n1 * 0.4) * (1.0 - grama);
	cor = mix(cor, cor * 0.45, poca * 0.8);
	rough = mix(rough, 0.06, poca);
	nor = mix(nor, vec3(0.5, 0.5, 1.0), poca);
	ALBEDO = cor;
	NORMAL_MAP = nor;
	ROUGHNESS = rough;
	AO = ao;
	SPECULAR = 0.5;
}
