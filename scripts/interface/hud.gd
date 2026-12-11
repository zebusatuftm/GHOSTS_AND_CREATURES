extends Control
## HUD do herói. Desenhado por código (sem imagens), no estilo da interface: bronze, osso e sangue sobre preto.
## Canto inferior esquerdo: medalhão com o retrato do herói, nome, barra de Vida (com o "rastro" do dano que cai
## devagar e o número), Fôlego e Óleo; ao lado, os espaços de Poções, Lanterna e Poder (com a tecla e a recarga).
## Também: marcador do alvo travado, avisos no alto e a ajuda de teclas que some sozinha.
## (Redesenho pedido pelo usuário: as barras antigas eram simples demais.)

var heroi: Heroi
var rotulo_poder: Label          # texto do poder (visível quando o herói tem poder; os testes conferem)
var aviso: Label
var ajuda: Label
var _painel_ajuda: PanelContainer

var _rastro := 1.0               # vida "fantasma" (fração) que desce devagar atrás da vida real
var _ultima_vida := -1.0
var _flash := 0.0                # piscada vermelha do medalhão ao levar dano
var _t := 0.0
var _retrato: Texture2D
var _nome := ""
var _carregado := false
var _f_titulo: Font
var _f_num: Font

const M := 26.0                  # margem da tela
const R := 44.0                  # raio do medalhão
const BARRA_W := 300.0
const SLOT := 46.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = UiTheme.criar()
	_f_titulo = UiTheme.fonte(700); _f_num = UiTheme.fonte(600)
	rotulo_poder = Label.new(); rotulo_poder.visible = false; rotulo_poder.modulate.a = 0.0; add_child(rotulo_poder)
	aviso = Label.new(); aviso.set_anchors_and_offsets_preset(PRESET_TOP_WIDE); aviso.offset_top = 52; aviso.offset_bottom = 92
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	aviso.add_theme_font_override("font", _f_titulo); aviso.add_theme_font_size_override("font_size", 21)
	aviso.add_theme_color_override("font_color", UiTheme.BRONZE_CLARO)
	aviso.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9)); aviso.add_theme_constant_override("outline_size", 6)
	aviso.modulate.a = 0.0; add_child(aviso)
	# ajuda de teclas: painel discreto no canto superior direito
	_painel_ajuda = PanelContainer.new()
	var caixa := StyleBoxFlat.new(); caixa.bg_color = Color(0.02, 0.015, 0.015, 0.55); caixa.border_color = Color(UiTheme.BRONZE, 0.45)
	caixa.set_border_width_all(1); caixa.set_corner_radius_all(3); caixa.content_margin_left = 14; caixa.content_margin_right = 14
	caixa.content_margin_top = 8; caixa.content_margin_bottom = 8
	_painel_ajuda.add_theme_stylebox_override("panel", caixa)
	_painel_ajuda.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_painel_ajuda.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_painel_ajuda.offset_right = -20; _painel_ajuda.offset_top = 20
	ajuda = Label.new(); ajuda.add_theme_font_size_override("font_size", 14); ajuda.add_theme_color_override("font_color", Color(0.86, 0.8, 0.68, 0.92))
	ajuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_painel_ajuda.add_child(ajuda); add_child(_painel_ajuda)
	_texto_ajuda()
	Events.toast.connect(_toast)
	Events.settings_changed.connect(_texto_ajuda)
	var t := create_tween(); t.tween_interval(14.0); t.tween_property(_painel_ajuda, "modulate:a", 0.0, 1.5)

func _texto_ajuda() -> void:
	var l := func(a): return Settings.bind_label(a)
	ajuda.text = "Andar  %s %s %s %s   ·   Correr  %s\nPular  %s   ·   Esquivar  %s\nAtacar  %s\nTravar  %s\nLanterna  %s   ·   Poção  %s   ·   Poder  %s\nMenu  Esc" % [
		l.call("move_forward"), l.call("move_left"), l.call("move_back"), l.call("move_right"), l.call("run"),
		l.call("jump"), l.call("dodge"), l.call("attack"), l.call("lock_target"), l.call("flashlight"), l.call("heal"), l.call("special")]

func _carregar_heroi() -> void:
	_carregado = true
	for d in HeroisData.LISTA:
		if d.id == heroi.nome_heroi: _nome = String(d.nome)
	var arq := "res://assets/retratos/%s.png" % heroi.nome_heroi
	if ResourceLoader.exists(arq): _retrato = load(arq)

func _process(dt: float) -> void:
	if heroi == null or not is_instance_valid(heroi): return
	if not _carregado: _carregar_heroi()
	_t += dt
	var frac := clampf(heroi.vida / maxf(1.0, heroi.vida_max), 0.0, 1.0)
	if _ultima_vida >= 0.0 and heroi.vida < _ultima_vida - 0.01: _flash = 1.0
	_ultima_vida = heroi.vida
	_rastro = frac if frac > _rastro else move_toward(_rastro, frac, dt * 0.35)
	_flash = maxf(0.0, _flash - dt * 2.5)
	rotulo_poder.visible = heroi.poder != ""
	if heroi.poder != "":
		rotulo_poder.text = "%s [%s]: %s" % [Poderes.NOMES.get(heroi.poder, ""), Settings.bind_label("special"),
			"pronto" if heroi.poder_recarga <= 0.0 else "%d s" % ceili(heroi.poder_recarga)]
	queue_redraw()

# ------------------------------------------------------------------ DESENHO
func _draw() -> void:
	if heroi == null or not is_instance_valid(heroi): return
	var base := Vector2(M, size.y - M)
	var centro := base + Vector2(R, -R)
	var x0 := centro.x + R + 18.0
	var topo := centro.y - R
	# faixa escura atrás de tudo (dá leitura sobre cenário claro, sem virar uma caixa)
	var fx := PackedVector2Array([Vector2(0, topo - 18), Vector2(x0 + BARRA_W + 3 * SLOT + 120, topo - 18), Vector2(x0 + BARRA_W + 3 * SLOT + 200, size.y), Vector2(0, size.y)])
	draw_polygon(fx, PackedColorArray([Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.55)]))
	_medalhao(centro)
	if _nome != "":
		_texto(Vector2(x0 + 2, topo + 8), _nome.to_upper(), _f_titulo, 15, UiTheme.BRONZE_CLARO, 2)
	# vida
	var frac := clampf(heroi.vida / maxf(1.0, heroi.vida_max), 0.0, 1.0)
	var pulso := 0.0 if frac > 0.25 else 0.5 + 0.5 * sin(_t * 7.0)
	var r_vida := Rect2(x0, topo + 18, BARRA_W, 18)
	_barra(r_vida, frac, _rastro, Color(0.86, 0.16, 0.11).lerp(Color(1, 0.45, 0.35), pulso * 0.5), Color(0.4, 0.04, 0.03), true)
	_texto_dir(Vector2(r_vida.end.x - 8, r_vida.position.y + 14), "%d / %d" % [ceili(heroi.vida), int(heroi.vida_max)], _f_num, 13, Color(1, 0.95, 0.88))
	# fôlego e óleo (finas)
	var r_fol := Rect2(x0, r_vida.end.y + 12, BARRA_W * 0.78, 8)
	var c_fol := Color(0.92, 0.84, 0.58)
	if heroi.cansado: c_fol = Color(0.9, 0.35, 0.3).lerp(Color(0.6, 0.15, 0.12), 0.5 + 0.5 * sin(_t * 9.0))
	_barra(r_fol, heroi.estamina / maxf(1.0, heroi.estamina_max), -1.0, c_fol, c_fol.darkened(0.5), false)
	_rotulo_barra(Vector2(r_fol.end.x + 9, r_fol.position.y + 8), "FÔLEGO")
	var r_ol := Rect2(x0, r_fol.end.y + 9, BARRA_W * 0.78, 8)
	var oleo := heroi.oleo / maxf(1.0, heroi.oleo_max)
	_barra(r_ol, oleo, -1.0, Color(1.0, 0.62, 0.18), Color(0.55, 0.25, 0.04), false)
	_rotulo_barra(Vector2(r_ol.end.x + 9, r_ol.position.y + 8), "ÓLEO")
	# espaços: poções, lanterna, poder
	var sx := x0 + BARRA_W + 30.0
	var sy := r_vida.position.y - 2.0
	_slot(Rect2(sx, sy, SLOT, SLOT), "pocao", Settings.bind_label("heal"), heroi.pocoes, false, 0.0)
	_slot(Rect2(sx + SLOT + 12, sy, SLOT, SLOT), "lanterna", Settings.bind_label("flashlight"), -1, heroi.lanterna_ligada, oleo)
	if heroi.poder != "":
		var rec := heroi.poder_recarga
		var tot := maxf(rec, float(Poderes.RECARGA.get(heroi.poder, 15.0)))
		_slot(Rect2(sx + 2 * (SLOT + 12), sy, SLOT, SLOT), "poder", Settings.bind_label("special"), -1, rec <= 0.0, rec / maxf(0.1, tot))
	_mira()

## Medalhão: anel de bronze, retrato recortado em círculo, brilho vermelho ao levar dano.
func _medalhao(c: Vector2) -> void:
	draw_circle(c + Vector2(0, 3), R + 7, Color(0, 0, 0, 0.45))
	draw_circle(c, R + 4, Color(0.05, 0.035, 0.03, 0.97))
	if _retrato:
		var pts := PackedVector2Array(); var uvs := PackedVector2Array()
		var ts := _retrato.get_size()
		var lado := ts.x * 0.44
		var cu := Vector2(0.5, 0.31)
		for i in 48:
			var a := TAU * i / 48.0; var d := Vector2(cos(a), sin(a))
			pts.append(c + d * (R - 2)); uvs.append(cu + Vector2(d.x * lado * 0.5 / ts.x, d.y * lado * 0.5 / ts.y))
		draw_colored_polygon(pts, Color.WHITE, uvs, _retrato)
		draw_arc(c, R - 6, 0, TAU, 48, Color(0, 0, 0, 0.3), 8.0, true)   # vinheta
	var anel := UiTheme.BRONZE.lerp(Color(1, 0.25, 0.15), _flash)
	draw_arc(c, R + 1, 0, TAU, 64, anel, 3.0, true)
	draw_arc(c, R + 5, 0, TAU, 64, Color(UiTheme.BRONZE, 0.35), 1.0, true)
	draw_arc(c, R - 1.5, 0, TAU, 64, Color(0, 0, 0, 0.8), 1.5, true)
	for a in [-PI / 2, 0.0, PI / 2, PI]:   # rebites
		_losango(c + Vector2(cos(a), sin(a)) * (R + 1), 3.5, UiTheme.BRONZE_CLARO)
	if _flash > 0.0: draw_circle(c, R - 2, Color(0.8, 0.05, 0.02, 0.35 * _flash))

## Barra com moldura dupla, degradê, brilho em cima, marcas a cada 10% e "rastro" opcional.
func _barra(r: Rect2, frac: float, rastro: float, cor: Color, escura: Color, grossa: bool) -> void:
	frac = clampf(frac, 0.0, 1.0)
	var fora := r.grow(3.0 if grossa else 2.0)
	draw_rect(fora.grow(1.0), Color(0, 0, 0, 0.55))
	draw_rect(fora, Color(0.06, 0.045, 0.035, 0.92))
	draw_rect(r, Color(0.1, 0.03, 0.025, 0.95) if grossa else Color(0.08, 0.06, 0.05, 0.95))
	if rastro > frac:
		draw_rect(Rect2(r.position + Vector2(r.size.x * frac, 0), Vector2(r.size.x * (rastro - frac), r.size.y)), Color(0.95, 0.5, 0.3, 0.42))
	if frac > 0.0:
		var w := r.size.x * frac
		var alta := cor.lightened(0.18)
		var p := PackedVector2Array([r.position, r.position + Vector2(w, 0), r.position + Vector2(w, r.size.y), r.position + Vector2(0, r.size.y)])
		draw_polygon(p, PackedColorArray([alta, alta, escura, escura]))
		draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(w, maxf(1.0, r.size.y * 0.28))), Color(1, 1, 1, 0.16))
		draw_line(r.position + Vector2(w, 0), r.position + Vector2(w, r.size.y), Color(1, 0.95, 0.85, 0.6), 1.0)
	if grossa:
		for i in range(1, 10):
			var x := r.position.x + r.size.x * i / 10.0
			draw_line(Vector2(x, r.position.y + 2), Vector2(x, r.end.y - 2), Color(0, 0, 0, 0.28), 1.0)
	draw_rect(fora, UiTheme.BRONZE.darkened(0.15), false, 1.0)
	draw_rect(r.grow(0.5), Color(0, 0, 0, 0.7), false, 1.0)
	if grossa:
		_losango(Vector2(fora.position.x, fora.get_center().y), 5.0, UiTheme.BRONZE)
		_losango(Vector2(fora.end.x, fora.get_center().y), 5.0, UiTheme.BRONZE)

## Espaço de item (poção, lanterna, poder): moldura, ícone, tecla e quantidade/recarga.
func _slot(r: Rect2, tipo: String, tecla: String, qtd: int, ativo: bool, valor: float) -> void:
	draw_rect(r.grow(2), Color(0, 0, 0, 0.5))
	var fundo := Color(0.07, 0.05, 0.04, 0.9)
	if tipo == "lanterna" and ativo: fundo = Color(0.24, 0.13, 0.04, 0.92)
	if tipo == "poder" and ativo: fundo = Color(0.12, 0.08, 0.03, 0.9).lerp(Color(0.3, 0.2, 0.06, 0.9), 0.5 + 0.5 * sin(_t * 3.0))
	draw_rect(r, fundo)
	var c := r.get_center()
	match tipo:
		"pocao": _icone_pocao(c, qtd > 0)
		"lanterna": _icone_lanterna(c, ativo)
		"poder": _icone_poder(c, ativo)
	if tipo == "poder" and not ativo and valor > 0.0:   # recarga: fatia escura que vai sumindo
		var pts := PackedVector2Array([c])
		for i in 33:
			var a := -PI / 2 + TAU * valor * i / 32.0
			var q := c + Vector2(cos(a), sin(a)) * r.size.x * 0.72
			pts.append(Vector2(clampf(q.x, r.position.x, r.end.x), clampf(q.y, r.position.y, r.end.y)))
		draw_colored_polygon(pts, Color(0, 0, 0, 0.62))
		_texto_centro(c + Vector2(0, 6), "%d" % ceili(heroi.poder_recarga), _f_num, 16, Color(1, 0.92, 0.8))
	draw_rect(r, UiTheme.BRONZE if (ativo or qtd > 0) else UiTheme.BRONZE.darkened(0.45), false, 1.5)
	draw_rect(r.grow(-3), Color(1, 0.9, 0.7, 0.08), false, 1.0)
	var tr := Rect2(r.position + Vector2(-5, -7), Vector2(maxf(16.0, 8.0 + 7.0 * tecla.length()), 15))
	draw_rect(tr, Color(0.08, 0.06, 0.05, 0.96)); draw_rect(tr, UiTheme.BRONZE, false, 1.0)
	_texto_centro(tr.get_center() + Vector2(0, 4.5), tecla, _f_num, 11, UiTheme.BRONZE_CLARO)
	if qtd >= 0:
		_texto_dir(Vector2(r.end.x - 4, r.end.y - 4), "×%d" % qtd, _f_num, 14, Color(1, 0.95, 0.85) if qtd > 0 else Color(0.6, 0.5, 0.45))

func _icone_pocao(c: Vector2, cheia: bool) -> void:
	var vidro := Color(0.75, 0.82, 0.85, 0.45)
	draw_circle(c + Vector2(0, 5), 11.0, vidro)
	draw_rect(Rect2(c + Vector2(-4, -12), Vector2(8, 9)), vidro)
	draw_rect(Rect2(c + Vector2(-5, -16), Vector2(10, 5)), Color(0.45, 0.3, 0.18))   # rolha
	if cheia:
		draw_circle(c + Vector2(0, 6), 9.0, Color(0.75, 0.06, 0.05))
		draw_circle(c + Vector2(-3, 3), 2.5, Color(1, 0.6, 0.55, 0.7))
	draw_arc(c + Vector2(0, 5), 11.0, 0, TAU, 32, Color(0.9, 0.95, 1.0, 0.6), 1.2, true)

func _icone_lanterna(c: Vector2, acesa: bool) -> void:
	var metal := Color(0.6, 0.48, 0.3) if acesa else Color(0.4, 0.35, 0.3)
	if acesa:
		for k in 3: draw_circle(c + Vector2(0, 2), 17.0 - k * 4.5, Color(1, 0.6, 0.15, 0.07 + k * 0.05))
	draw_arc(c + Vector2(0, -13), 4.5, PI, TAU, 12, metal, 2.0, true)
	draw_rect(Rect2(c + Vector2(-8, -10), Vector2(16, 3)), metal)
	draw_rect(Rect2(c + Vector2(-7, -7), Vector2(14, 17)), Color(1, 0.75, 0.35, 0.55) if acesa else Color(0.2, 0.18, 0.16, 0.8))
	draw_rect(Rect2(c + Vector2(-7, -7), Vector2(14, 17)), metal, false, 1.5)
	draw_line(c + Vector2(0, -7), c + Vector2(0, 10), metal, 1.0)
	draw_rect(Rect2(c + Vector2(-9, 10), Vector2(18, 3)), metal)
	if acesa:
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3.5, 3), c + Vector2(0, 7), c + Vector2(-3.5, 3)]), Color(1, 0.95, 0.6))

func _icone_poder(c: Vector2, pronto: bool) -> void:
	var cor := Color(1, 0.8, 0.35) if pronto else Color(0.55, 0.45, 0.3)
	var pts := PackedVector2Array()
	for i in 16:
		var a := -PI / 2 + TAU * i / 16.0
		pts.append(c + Vector2(cos(a), sin(a)) * (14.0 if i % 2 == 0 else 5.5))
	draw_colored_polygon(pts, cor)
	draw_circle(c, 4.0, Color(1, 1, 0.9) if pronto else Color(0.3, 0.25, 0.2))

## Alvo travado: quatro cantos que giram devagar em volta do inimigo.
func _mira() -> void:
	var alvo := heroi.alvo_travado
	if alvo == null or not is_instance_valid(alvo) or heroi.camera.is_position_behind(alvo.global_position): return
	var p := heroi.camera.unproject_position(alvo.global_position + Vector3(0, 1.2, 0))
	var s := 22.0 + 2.0 * sin(_t * 4.0)
	var cor := Color(1, 0.3, 0.2, 0.95)
	for k in 4:
		var a := _t * 0.8 + k * PI / 2
		var d := Vector2(cos(a), sin(a)); var n := Vector2(-d.y, d.x)
		var canto := p + d * s
		draw_polyline(PackedVector2Array([canto - n * 7 - d * 4, canto, canto + n * 7 - d * 4]), Color(0, 0, 0, 0.6), 4.5, true)
		draw_polyline(PackedVector2Array([canto - n * 7 - d * 4, canto, canto + n * 7 - d * 4]), cor, 2.5, true)
	draw_circle(p, 2.5, cor)

# ------------------------------------------------------------------ TEXTO
func _texto(p: Vector2, s: String, f: Font, tam: int, cor: Color, contorno := 3) -> void:
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, contorno + 2, Color(0, 0, 0, 0.85))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

func _texto_dir(p: Vector2, s: String, f: Font, tam: int, cor: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	_texto(p - Vector2(w, 0), s, f, tam, cor)

func _texto_centro(p: Vector2, s: String, f: Font, tam: int, cor: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	_texto(p - Vector2(w / 2, 0), s, f, tam, cor, 2)

func _rotulo_barra(p: Vector2, s: String) -> void:
	_texto(p, s, _f_num, 10, Color(0.86, 0.8, 0.68, 0.85), 1)

func _losango(c: Vector2, r: float, cor: Color) -> void:
	var q := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	draw_colored_polygon(q, cor)
	q.append(q[0]); draw_polyline(q, Color(0, 0, 0, 0.6), 1.0)

func _toast(texto: String, _tipo: String) -> void:
	aviso.text = texto; aviso.modulate.a = 1.0
	var t := create_tween(); t.tween_interval(1.8); t.tween_property(aviso, "modulate:a", 0.0, 0.6)
