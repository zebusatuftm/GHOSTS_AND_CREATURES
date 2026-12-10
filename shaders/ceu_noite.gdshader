shader_type sky;
// Céu de lua cheia (Prompt 3.1): degradê escuro, estrelas fracas, lua com halo. Barato e reflete nas poças.
uniform vec3 lua_dir = vec3(0.0, 0.57, -0.82);
uniform vec4 cor_topo : source_color = vec4(0.01, 0.012, 0.02, 1.0);
uniform vec4 cor_horizonte : source_color = vec4(0.06, 0.066, 0.078, 1.0);
uniform vec4 cor_lua : source_color = vec4(0.92, 0.94, 1.0, 1.0);
uniform float tamanho_lua = 0.99935;   // cosseno do raio
uniform float halo = 0.18;
uniform float brilho_lua = 3.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void sky() {
	vec3 d = normalize(EYEDIR);
	float alt = clamp(d.y, -0.2, 1.0);
	vec3 cor = mix(cor_horizonte.rgb, cor_topo.rgb, smoothstep(0.0, 0.6, alt));
	// estrelas
	vec2 g = floor(d.xz / max(d.y, 0.05) * 140.0);
	float est = step(0.9975, hash(g)) * smoothstep(0.1, 0.5, d.y);
	cor += vec3(est * 0.6);
	// lua e halo
	vec3 l = normalize(lua_dir);
	float c = dot(d, l);
	float disco = smoothstep(tamanho_lua, tamanho_lua + 0.00012, c);
	// manchas na lua
	float manchas = 0.82 + 0.18 * hash(floor((d.xy - l.xy) * 3000.0));
	cor = mix(cor, cor_lua.rgb * brilho_lua * manchas, disco);
	cor += cor_lua.rgb * halo * pow(max(c, 0.0), 300.0) + cor_lua.rgb * 0.05 * pow(max(c, 0.0), 6.0);
	COLOR = cor;
}
