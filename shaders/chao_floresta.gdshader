shader_type spatial;
// Chão da floresta (Prompt 3.1): folhas secas e terra; a trilha (COLOR.r, calculada no Godot pela distância à
// trilha) é lama molhada com poças que refletem o céu da lua (referência fase2_floresta).
uniform sampler2D folha_cor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D folha_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D folha_arm : filter_linear_mipmap, repeat_enable;
uniform sampler2D lama_cor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D lama_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform float escala_folha = 0.22;
uniform float escala_lama = 0.28;
uniform vec4 tom_folha : source_color = vec4(0.34, 0.27, 0.21, 1.0);
uniform vec4 tom_lama : source_color = vec4(0.27, 0.24, 0.21, 1.0);
varying vec3 v_mundo;
varying float v_trilha;

void vertex() {
	v_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_trilha = COLOR.r;
}

void fragment() {
	vec2 p = v_mundo.xz;
	float n1 = texture(ruido, p * 0.06).r;
	float n2 = texture(ruido, p * 0.21 + vec2(0.31, 0.77)).r;
	float trilha = smoothstep(0.25, 0.75, v_trilha + (n2 - 0.5) * 0.5);
	vec3 cf = texture(folha_cor, p * escala_folha).rgb * tom_folha.rgb;
	vec3 armf = texture(folha_arm, p * escala_folha).rgb;
	vec3 cl = texture(lama_cor, p * escala_lama).rgb * tom_lama.rgb;
	vec3 nf = texture(folha_nor, p * escala_folha).rgb;
	vec3 nl = texture(lama_nor, p * escala_lama).rgb;
	vec3 cor = mix(cf, cl, trilha);
	vec3 nor = mix(nf, nl, trilha);
	float rough = mix(max(armf.g, 0.85), 0.62, trilha);   // lama úmida brilha um pouco
	// poças na trilha
	float poca = smoothstep(0.40, 0.37, n1 * 0.65 + n2 * 0.35) * trilha;
	float liso = smoothstep(0.0, 0.35, poca);   // borda da poça sem brilho de purpurina
	cor = mix(cor, vec3(0.02, 0.025, 0.03), poca * 0.85);
	rough = mix(rough, 0.03, poca * poca);
	nor = mix(nor, vec3(0.5, 0.5, 1.0), liso);
	ALBEDO = cor;
	NORMAL_MAP = nor;
	ROUGHNESS = rough;
	AO = mix(armf.r, 1.0, trilha);
	SPECULAR = 0.2 * (1.0 - liso) + poca * 0.6;
}
