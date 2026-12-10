shader_type spatial;
// Corpo animado sem esqueleto (Prompt 3.3): para criaturas grandes cujo esqueleto rasga a malha (gigante com machado,
// troll curvado, rainha-aranha de 8 patas). Deforma a malha de forma contínua (nada se parte):
//  modo 0 (bípede): pernas balançam para frente/trás e levantam o pé; braços balançam ao contrário; no golpe os
//  braços sobem para trás (preparo) e descem para a frente (pancada).
//  modo 1 (aranha): cada pata (setor em volta do corpo) levanta e avança em fases alternadas; o tronco de cima balança.
// Medidas da malha (no espaço do modelo, Y para cima, frente +Z) vêm do Godot (AnimShader).
uniform sampler2D tex_cor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_mr : filter_linear_mipmap, repeat_enable;
uniform vec4 cor : source_color = vec4(1.0);
uniform bool tem_normal = false;
uniform bool tem_mr = false;
uniform float rugosidade = 0.8;
uniform float metalico = 0.0;
uniform int modo = 0;
uniform vec3 base = vec3(0.0);        // centro x/z e y dos pés
uniform float altura = 1.9;
uniform float fase = 0.0;             // ciclo do passo (radianos)
uniform float passo = 0.0;            // 0 parado .. 1 correndo
uniform float golpe = 0.0;            // -1 preparo (braços atrás/cima) .. +1 pancada (braços à frente/baixo)
uniform float quadril = 0.47;         // altura do quadril (fração)
uniform float ombro = 0.17;           // meia largura do tronco (fração): além disso é braço
uniform float tremor = 0.0;           // levou golpe

void vertex() {
	vec3 v = VERTEX;
	float H = altura;
	float h = clamp((v.y - base.y) / H, 0.0, 1.2);
	float dx = v.x - base.x;
	float dz = v.z - base.z;
	if (modo == 0) {
		// pernas
		float w = clamp((quadril - h) / quadril, 0.0, 1.0);
		float lado = clamp(dx / (0.06 * H), -1.0, 1.0);
		float s = sin(fase) * lado;
		v.z += s * 0.16 * H * passo * w;
		v.y += max(0.0, cos(fase) * lado) * 0.06 * H * passo * w * w;
		// braços (lado de fora do tronco, entre a cintura e o ombro)
		float braco = smoothstep(ombro * H, (ombro + 0.08) * H, abs(dx)) * smoothstep(0.15, 0.35, h) * (1.0 - smoothstep(0.8, 0.9, h));
		float pend = clamp((0.78 - h) / 0.5, 0.0, 1.0);    // quanto mais baixo no braço, mais balança
		v.z -= s * 0.10 * H * passo * braco * pend;
		// golpe: preparo puxa os braços para trás e para cima; pancada joga para a frente e para baixo
		v.z += golpe * 0.35 * H * braco * pend;
		v.y += max(0.0, -golpe) * 0.25 * H * braco * pend;
		// balanço do corpo ao andar
		v.x += sin(fase * 2.0) * 0.012 * H * passo * h;
	} else {
		float r = length(vec2(dx, dz));
		float pata = smoothstep(0.18 * H, 0.32 * H, r) * (1.0 - smoothstep(0.42, 0.6, h));
		float ang = atan(dx, dz);
		float setor = floor((ang + 3.14159) / (6.28318 / 8.0));
		float f = fase + mod(setor, 2.0) * 3.14159 + setor * 0.4;
		float ponta = smoothstep(0.18 * H, 0.6 * H, r);
		v.y += max(0.0, sin(f)) * 0.08 * H * passo * pata * ponta;
		v.z += cos(f) * 0.07 * H * passo * pata * ponta;
		v.y += sin(fase * 2.0) * 0.012 * H * (0.3 + passo);
		// tronco de cima (a mulher-aranha) balança e se lança no golpe
		float alto = smoothstep(0.45, 0.7, h);
		v.z += (sin(fase * 0.5) * 0.02 + golpe * 0.18) * H * alto;
		v.y += max(0.0, -golpe) * 0.08 * H * alto;
	}
	v.x += sin(TIME * 70.0) * 0.012 * H * tremor;
	VERTEX = v;
}

void fragment() {
	vec4 c = texture(tex_cor, UV) * cor;
	ALBEDO = c.rgb;
	if (tem_mr) {
		vec4 mr = texture(tex_mr, UV);
		ROUGHNESS = mr.g * rugosidade;
		METALLIC = mr.b * metalico;
	} else {
		ROUGHNESS = rugosidade;
		METALLIC = metalico;
	}
	if (tem_normal) NORMAL_MAP = texture(tex_normal, UV).rgb;
}
