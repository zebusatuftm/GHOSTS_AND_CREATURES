extends Control
## Tela de escolha de herói (Prompt 1.3): 10 cartas com retrato, nome e estilo; os heróis ainda não montados ficam
## acinzentados com "em breve". A carta selecionada (mouse, teclado ou controle) mostra a descrição embaixo.
signal escolhido(id: String)
signal cancelado

var cartas: Array[Button] = []
var detalhe: Label
var voltar: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UiTheme.criar()
	var fundo := ColorRect.new(); fundo.color = Color(0.03, 0.02, 0.02); fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fundo)
	var img := TextureRect.new(); img.texture = load("res://referencias/fase1_vilarejo.webp")
	img.set_anchors_and_offsets_preset(PRESET_FULL_RECT); img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; img.modulate = Color(0.22, 0.2, 0.22)
	add_child(img)
	var col := VBoxContainer.new(); col.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	col.offset_left = 40; col.offset_right = -40; col.offset_top = 16; col.offset_bottom = -16
	col.add_theme_constant_override("separation", 8); add_child(col)
	var titulo := Label.new(); titulo.text = "ESCOLHA SEU HERÓI"; titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_shadow_color", Color(0.5, 0.02, 0.02, 0.9)); titulo.add_theme_constant_override("shadow_offset_y", 3)
	col.add_child(titulo)
	var grade := GridContainer.new(); grade.columns = 5; grade.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grade.add_theme_constant_override("h_separation", 14); grade.add_theme_constant_override("v_separation", 14)
	var centro := CenterContainer.new(); centro.size_flags_vertical = Control.SIZE_EXPAND_FILL; col.add_child(centro)
	centro.add_child(grade)
	for h in HeroisData.LISTA: grade.add_child(_carta(h))
	detalhe = Label.new(); detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalhe.custom_minimum_size.y = 56; detalhe.add_theme_font_size_override("font_size", 18); col.add_child(detalhe)
	var baixo := HBoxContainer.new(); baixo.alignment = BoxContainer.ALIGNMENT_CENTER; col.add_child(baixo)
	voltar = Button.new(); voltar.text = "Voltar"; voltar.custom_minimum_size = Vector2(200, 44); baixo.add_child(voltar)
	voltar.pressed.connect(func(): cancelado.emit())
	# navegação: da última fileira desce para Voltar
	for i in range(5, 10): cartas[i].focus_neighbor_bottom = cartas[i].get_path_to(voltar)
	voltar.focus_neighbor_top = voltar.get_path_to(cartas[5])

func mostrar() -> void:
	visible = true
	cartas[0].grab_focus.call_deferred()

func _unhandled_input(e: InputEvent) -> void:
	if visible and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled(); cancelado.emit()

func _carta(h: Dictionary) -> Button:
	var b := Button.new(); b.name = h.id; b.custom_minimum_size = Vector2(190, 236)
	b.disabled = not h.pronto
	b.focus_mode = Control.FOCUS_ALL   # carta "em breve" também recebe foco, para ler a descrição
	var caixa := VBoxContainer.new(); caixa.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	caixa.offset_left = 6; caixa.offset_right = -6; caixa.offset_top = 6; caixa.offset_bottom = -6
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(caixa)
	var ret := TextureRect.new(); ret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caminho := "res://assets/retratos/%s.png" % h.id
	if ResourceLoader.exists(caminho): ret.texture = load(caminho)
	ret.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ret.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ret.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not h.pronto: ret.modulate = Color(0.32, 0.3, 0.3)
	caixa.add_child(ret)
	var nome := Label.new(); nome.text = h.nome; nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.add_theme_font_size_override("font_size", 17); nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nome.clip_text = true
	if not h.pronto: nome.modulate = Color(0.6, 0.57, 0.52)
	caixa.add_child(nome)
	var est := Label.new(); est.text = h.estilo; est.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	est.add_theme_font_size_override("font_size", 14); est.add_theme_color_override("font_color", UiTheme.OSSO_ESCURO)
	est.mouse_filter = Control.MOUSE_FILTER_IGNORE; caixa.add_child(est)
	if not h.pronto:
		var breve := Label.new(); breve.text = "EM BREVE"; breve.mouse_filter = Control.MOUSE_FILTER_IGNORE
		breve.add_theme_font_size_override("font_size", 22); breve.add_theme_color_override("font_color", Color(0.85, 0.25, 0.2))
		breve.set_anchors_and_offsets_preset(PRESET_CENTER); breve.offset_top = -50; breve.offset_left = -60
		breve.rotation_degrees = -12
		b.add_child(breve)
	var mostrar_texto := func(): detalhe.text = "%s — %s\n%s" % [h.nome, h.estilo, h.texto] + ("" if h.pronto else "  (chega no Bloco 6)")
	b.focus_entered.connect(mostrar_texto); b.mouse_entered.connect(func(): b.grab_focus())
	b.pressed.connect(func(): if h.pronto: escolhido.emit(h.id))
	cartas.append(b)
	return b
