class_name Conversa
extends Control
## Conversas e quadro de missões (Prompt 2.2).
## - dica: "[E] Conversar com ..." quando há alguém perto;
## - caixa de fala embaixo: nome + texto que vai aparecendo; E / clique / Enter passa (se ainda escrevendo, completa);
## - quadro de missões: lista com estado; "Aceitar" nas disponíveis. E / Esc fecha.
## Enquanto aberta, o herói fica parado (heroi.congelado).

signal fechou

const VEL_TEXTO := 45.0   # letras por segundo

var heroi: Heroi
var dica: Label
var caixa: PanelContainer
var rotulo_nome: Label
var rotulo_texto: Label
var seta: Label
var quadro: PanelContainer
var lista: VBoxContainer
var _linhas: Array = []
var _i := 0
var _letras := 0.0
var _ao_fim := Callable()
var _quadro_aberto := false
var _abriu_frame := -1
var fechou_ms := -100000   # quando fechou (o mesmo E não reabre a conversa)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	dica = Label.new(); dica.set_anchors_preset(PRESET_CENTER_BOTTOM)
	dica.offset_top = -190; dica.offset_bottom = -160; dica.offset_left = 0; dica.offset_right = 0; dica.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.add_theme_font_size_override("font_size", 20); dica.add_theme_font_override("font", UiTheme.fonte(600))
	dica.add_theme_color_override("font_color", UiTheme.BRONZE_CLARO)
	var fundo_dica := StyleBoxFlat.new(); fundo_dica.bg_color = Color(0.03, 0.02, 0.02, 0.72); fundo_dica.border_color = Color(UiTheme.BRONZE, 0.7)
	fundo_dica.border_width_top = 1; fundo_dica.border_width_bottom = 1; fundo_dica.content_margin_left = 18; fundo_dica.content_margin_right = 18
	dica.add_theme_stylebox_override("normal", fundo_dica)
	dica.add_theme_color_override("font_outline_color", Color.BLACK); dica.add_theme_constant_override("outline_size", 6)
	dica.visible = false; add_child(dica)
	# caixa de fala
	caixa = PanelContainer.new(); caixa.set_anchors_preset(PRESET_CENTER_BOTTOM)
	caixa.offset_left = -520; caixa.offset_right = 520; caixa.offset_top = -200; caixa.offset_bottom = -40
	caixa.add_theme_stylebox_override("panel", _estilo(Color(0.07, 0.06, 0.05, 0.9), Color(0.72, 0.58, 0.36)))
	var v := VBoxContainer.new(); caixa.add_child(v)
	rotulo_nome = Label.new(); rotulo_nome.add_theme_font_size_override("font_size", 22)
	rotulo_nome.add_theme_color_override("font_color", Color(0.95, 0.78, 0.45)); v.add_child(rotulo_nome)
	rotulo_texto = Label.new(); rotulo_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_texto.size_flags_vertical = SIZE_EXPAND_FILL; rotulo_texto.add_theme_font_size_override("font_size", 21)
	v.add_child(rotulo_texto)
	seta = Label.new(); seta.text = "[E] continuar"; seta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	seta.add_theme_color_override("font_color", Color(0.75, 0.7, 0.6)); v.add_child(seta)
	caixa.visible = false; add_child(caixa)
	# quadro de missões
	quadro = PanelContainer.new(); quadro.set_anchors_preset(PRESET_CENTER)
	quadro.offset_left = -400; quadro.offset_right = 400; quadro.offset_top = -270; quadro.offset_bottom = 270
	quadro.add_theme_stylebox_override("panel", _estilo(Color(0.2, 0.14, 0.09, 0.96), Color(0.45, 0.32, 0.18)))
	var qv := VBoxContainer.new(); qv.add_theme_constant_override("separation", 10); quadro.add_child(qv)
	var t := Label.new(); t.text = "QUADRO DE AVISOS"; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 30); t.add_theme_color_override("font_color", Color(0.98, 0.86, 0.6)); qv.add_child(t)
	lista = VBoxContainer.new(); lista.add_theme_constant_override("separation", 8); lista.size_flags_vertical = SIZE_EXPAND_FILL
	qv.add_child(lista)
	var rodape := Label.new(); rodape.text = "[E] ou [Esc] fechar"; rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rodape.add_theme_color_override("font_color", Color(0.8, 0.72, 0.6)); qv.add_child(rodape)
	quadro.visible = false; add_child(quadro)

func _estilo(fundo: Color, borda: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = fundo; s.border_color = borda
	s.set_border_width_all(3); s.set_corner_radius_all(6); s.set_content_margin_all(18)
	return s

func ocupada() -> bool: return caixa.visible or quadro.visible or Time.get_ticks_msec() - fechou_ms < 350

func mostrar_dica(texto: String) -> void:
	dica.visible = texto != "" and not ocupada()
	if texto != "": dica.text = "[%s] %s" % [Settings.bind_label("interact"), texto]

# ------------------------------------------------------------------ FALAS
func falar(nome: String, linhas: Array, ao_fim := Callable()) -> void:
	_linhas = linhas; _i = 0; _ao_fim = ao_fim; _abriu_frame = Engine.get_process_frames()
	rotulo_nome.text = nome
	caixa.visible = true; dica.visible = false
	_mostrar_linha()
	if heroi: heroi.congelado = true

func _mostrar_linha() -> void:
	rotulo_texto.text = _linhas[_i]; _letras = 0.0; rotulo_texto.visible_characters = 0
	Audio.falar(_linhas[_i])   # dublagem (Prompt 7.2)

func _avancar() -> void:
	if rotulo_texto.visible_characters < rotulo_texto.text.length() and rotulo_texto.visible_characters >= 0:
		rotulo_texto.visible_characters = -1; return   # completa a frase
	_i += 1
	if _i < _linhas.size(): _mostrar_linha(); return
	caixa.visible = false
	Audio.parar_voz()
	if heroi: heroi.congelado = false
	var f := _ao_fim; _ao_fim = Callable()
	fechou_ms = Time.get_ticks_msec()
	if f.is_valid(): f.call()
	fechou.emit()

# ------------------------------------------------------------------ QUADRO
func abrir_quadro() -> void:
	_abriu_frame = Engine.get_process_frames()
	_montar_lista()
	quadro.visible = true; dica.visible = false
	if heroi: heroi.congelado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func fechar_quadro() -> void:
	quadro.visible = false
	if heroi: heroi.congelado = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	fechou_ms = Time.get_ticks_msec()
	fechou.emit()

func _montar_lista() -> void:
	for c in lista.get_children(): c.queue_free()
	var primeiro_botao: Button = null
	for id in Missoes.ORDEM:
		var est := Missoes.de(id)
		var d: Dictionary = Missoes.DADOS[id]
		var linha := HBoxContainer.new(); linha.add_theme_constant_override("separation", 14)
		var txt := Label.new(); txt.size_flags_horizontal = SIZE_EXPAND_FILL; txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt.add_theme_font_size_override("font_size", 19)
		if est == "bloqueada":
			txt.text = "???  — (ainda não)"; txt.add_theme_color_override("font_color", Color(0.6, 0.55, 0.5))
		else:
			txt.text = "%s  — %s\n%s" % [d.titulo, d.quem, d.texto]
			txt.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82))
		linha.add_child(txt)
		var situ := Label.new(); situ.custom_minimum_size.x = 120; situ.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		situ.add_theme_font_size_override("font_size", 18)
		match est:
			"ativa": situ.text = "EM ANDAMENTO"; situ.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
			"concluida": situ.text = "CONCLUÍDA"; situ.add_theme_color_override("font_color", Color(0.55, 0.9, 0.5))
		if est == "disponivel":
			var b := Button.new(); b.text = "Aceitar"; b.custom_minimum_size = Vector2(120, 40)
			b.pressed.connect(func(): Missoes.aceitar(id); _montar_lista())
			linha.add_child(b)
			if primeiro_botao == null: primeiro_botao = b
		else:
			linha.add_child(situ)
		lista.add_child(linha)
	if primeiro_botao: primeiro_botao.call_deferred("grab_focus")

# ------------------------------------------------------------------ ENTRADA
func _input(e: InputEvent) -> void:
	if not ocupada() or Engine.get_process_frames() == _abriu_frame: return
	if quadro.visible:
		if e.is_action_pressed("ui_cancel"): fechar_quadro(); get_viewport().set_input_as_handled()
		return
	var clique: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	if clique or e.is_action_pressed("ui_cancel"):
		_avancar(); get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	# teclas (E, Enter, ataque) lidas aqui; não no mesmo quadro em que abriu (o E que abriu não passa a fala)
	if ocupada() and Engine.get_process_frames() != _abriu_frame:
		if quadro.visible:
			if Input.is_action_just_pressed("interact"): fechar_quadro()
		elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("attack"):
			_avancar()
	if caixa.visible and rotulo_texto.visible_characters >= 0:
		_letras += VEL_TEXTO * dt
		rotulo_texto.visible_characters = int(_letras)
		if rotulo_texto.visible_characters >= rotulo_texto.text.length(): rotulo_texto.visible_characters = -1
	seta.modulate.a = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
