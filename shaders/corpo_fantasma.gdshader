shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled;
// Fantasmas (Prompt 4.2, pedido do usuário): o modelo fica EXATAMENTE como é (forma e textura originais); este é só
// um véu de luz azulada translúcida por cima (next_pass do material original), mais forte nas bordas.
uniform vec4 brilho : source_color = vec4(0.35, 0.55, 1.0, 1.0);
uniform float forca_base = 0.10;      // véu no corpo todo
uniform float forca_borda = 0.55;     // contorno mais aceso
uniform float tremor = 0.0;           // levou golpe: pisca mais forte
uniform float sumir = 0.0;            // 0 aceso .. 1 apagado (aparece/desaparece)

void vertex() {
	VERTEX += NORMAL * 0.004;          // um fio acima da pele (evita briga de profundidade); não muda a forma
}

void fragment() {
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float pisca = 0.85 + 0.15 * sin(TIME * 3.1 + UV.y * 9.0);
	ALBEDO = brilho.rgb * (forca_base + borda * forca_borda) * pisca * (1.0 + tremor * 1.5) * (1.0 - sumir);
}
