extends Control
## Menu principal e tela de Configurações (vídeo, áudio, controles, jogo). Provisório até o Bloco 7 (arte e música).
signal novo_jogo
signal continuar

var principal: VBoxContainer
var config: PanelContainer
var abas: TabContainer
var _esperando_tecla := ""
var _botoes_teclas := {}
var _aviso: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UiTheme.criar()
	_fundo()
	_menu_principal()
	_tela_config()
	_aviso = Label.new(); _aviso.set_anchors_and_offsets_preset(PRESET_TOP_WIDE); _aviso.offset_top = 24; _aviso.offset_bottom = 60
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.modulate.a = 0.0; add_child(_aviso)
	Events.toast.connect(_toast)
	mostrar_principal()

func _fundo() -> void:
	var img := TextureRect.new(); img.name = "Fundo"
	img.texture = load("res://referencias/fase2_floresta.webp")   # provisório: arte do menu entra no Bloco 7
	img.set_anchors_and_offsets_preset(PRESET_FULL_RECT); img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; img.modulate = Color(0.75, 0.75, 0.8)
	add_child(img)
	var veu := ColorRect.new(); veu.set_anchors_preset(PRESET_FULL_RECT)
	var g := GradientTexture2D.new(); g.fill_from = Vector2(0, 0.5); g.fill_to = Vector2(1, 0.5)
	g.gradient = Gradient.new(); g.gradient.set_color(0, Color(0, 0, 0, 0.85)); g.gradient.set_color(1, Color(0, 0, 0, 0.15))
	var tr := TextureRect.new(); tr.texture = g; tr.set_anchors_and_offsets_preset(PRESET_FULL_RECT); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(tr)
	# névoa respirando devagar por cima do fundo
	var t := create_tween().set_loops(); t.tween_property(img, "modulate", Color(0.6, 0.6, 0.68), 4.0); t.tween_property(img, "modulate", Color(0.78, 0.78, 0.84), 4.0)

func _menu_principal() -> void:
	principal = VBoxContainer.new(); principal.name = "Principal"
	principal.position = Vector2(90, 150); principal.add_theme_constant_override("separation", 14)
	add_child(principal)
	var titulo := Label.new(); titulo.text = "GHOSTS\nAND CREATURES"
	titulo.add_theme_font_size_override("font_size", 64); titulo.add_theme_color_override("font_color", UiTheme.OSSO)
	titulo.add_theme_color_override("font_shadow_color", Color(0.5, 0.02, 0.02, 0.9)); titulo.add_theme_constant_override("shadow_offset_x", 3)
	titulo.add_theme_constant_override("shadow_offset_y", 3); titulo.add_theme_constant_override("line_spacing", -12)
	principal.add_child(titulo)
	var esp := Control.new(); esp.custom_minimum_size.y = 30; principal.add_child(esp)
	for par in [["Novo jogo", _pedir_novo_jogo], ["Continuar", func(): continuar.emit()],
			["Configurações", mostrar_config], ["Sair", func(): get_tree().quit()]]:
		var b := Button.new(); b.text = par[0]; b.name = par[0]; b.custom_minimum_size = Vector2(320, 52)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.pressed.connect(par[1]); principal.add_child(b)
	var dica := Label.new(); dica.text = "F4: 30/60 FPS"; dica.modulate = Color(1, 1, 1, 0.45)
	dica.add_theme_font_size_override("font_size", 16); principal.add_child(dica)

func mostrar_principal() -> void:
	principal.visible = true; config.visible = false
	if _confirmar: _confirmar.visible = false
	var cont: Button = principal.get_node("Continuar")
	cont.disabled = not Salvamento.existe()
	cont.text = "Continuar" if cont.disabled else "Continuar   (%s)" % Salvamento.resumo()
	(principal.get_node("Continuar") if not cont.disabled else principal.get_node("Novo jogo")).grab_focus.call_deferred()

## Novo jogo com um jogo salvo: avisa que o salvo será trocado quando abrir um Baú das Almas.
var _confirmar: PanelContainer
func _pedir_novo_jogo() -> void:
	if not Salvamento.existe(): novo_jogo.emit(); return
	if _confirmar == null:
		var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(PRESET_FULL_RECT); centro.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(centro)
		_confirmar = PanelContainer.new(); _confirmar.name = "ConfirmarNovo"; _confirmar.custom_minimum_size = Vector2(620, 0); centro.add_child(_confirmar)
		var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 18); _confirmar.add_child(v)
		var l := Label.new(); l.name = "Texto"; l.autowrap_mode = TextServer.AUTOWRAP_WORD; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 24); v.add_child(h)
		var sim := Button.new(); sim.name = "Sim"; sim.text = "Começar novo jogo"; sim.custom_minimum_size = Vector2(240, 48); h.add_child(sim)
		var nao := Button.new(); nao.name = "Nao"; nao.text = "Voltar"; nao.custom_minimum_size = Vector2(160, 48); h.add_child(nao)
		sim.pressed.connect(func(): _confirmar.visible = false; principal.visible = true; novo_jogo.emit())
		nao.pressed.connect(mostrar_principal)
	(_confirmar.find_child("Texto", true, false) as Label).text = "Você tem um jogo salvo (%s).\nO novo jogo só vai substituí-lo quando você abrir um Baú das Almas." % Salvamento.resumo()
	principal.visible = false; _confirmar.visible = true
	(_confirmar.find_child("Nao", true, false) as Button).grab_focus.call_deferred()

func mostrar_config() -> void:
	principal.visible = false; config.visible = true; _atualizar_teclas()
	abas.get_tab_bar().grab_focus.call_deferred()

# ------------------------------------------------------------------ CONFIGURAÇÕES
func _tela_config() -> void:
	var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	centro.mouse_filter = MOUSE_FILTER_IGNORE; add_child(centro)
	config = PanelContainer.new(); config.name = "Config"; config.custom_minimum_size = Vector2(900, 560)
	centro.add_child(config)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); config.add_child(v)
	var t := Label.new(); t.text = "CONFIGURAÇÕES"; t.add_theme_font_size_override("font_size", 34); v.add_child(t)
	abas = TabContainer.new(); abas.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(abas)
	_aba_video(); _aba_audio(); _aba_controles(); _aba_jogo()
	var voltar := Button.new(); voltar.text = "Voltar"; voltar.name = "Voltar"; voltar.custom_minimum_size = Vector2(200, 46)
	voltar.size_flags_horizontal = SIZE_SHRINK_END; voltar.pressed.connect(mostrar_principal); v.add_child(voltar)

func _grade(nome: String) -> GridContainer:
	var sc := ScrollContainer.new(); sc.name = nome; abas.add_child(sc)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var g := GridContainer.new(); g.columns = 2; g.size_flags_horizontal = SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 30); g.add_theme_constant_override("v_separation", 12); sc.add_child(g)
	return g

func _rotulo(g: GridContainer, texto: String) -> void:
	var l := Label.new(); l.text = texto; l.custom_minimum_size.x = 380; g.add_child(l)

func _opcoes(g: GridContainer, texto: String, nome: String, itens: Array, atual: int, ao_mudar: Callable) -> OptionButton:
	_rotulo(g, texto)
	var o := OptionButton.new(); o.name = nome; o.custom_minimum_size.x = 360
	for i in itens: o.add_item(i)
	o.select(atual); o.item_selected.connect(ao_mudar); g.add_child(o); return o

func _aba_video() -> void:
	var g := _grade("Vídeo")
	var qs := ["baixo", "medio", "alto"]
	_opcoes(g, "Qualidade gráfica", "Qualidade", ["Baixo", "Médio (recomendado)", "Alto"], qs.find(Settings.quality), func(i):
		Settings.set_preset(qs[i]); Settings.apply_render(get_viewport()); Settings.save_settings())
	_opcoes(g, "Limite de FPS (F4 troca)", "FPS", ["30 (recomendado no notebook)", "60"], Settings.FPS_LIMITS.find(Settings.fps_limit), func(i):
		Settings.fps_limit = Settings.FPS_LIMITS[i]; Settings.save_settings())
	_opcoes(g, "Tela", "Tela", ["Janela", "Tela cheia"], 1 if Settings.fullscreen else 0, func(i):
		Settings.fullscreen = i == 1; Settings.apply_window(); Settings.save_settings())
	_opcoes(g, "Tamanho da janela", "Resolucao", Settings.RESOLUTIONS, maxi(0, Settings.RESOLUTIONS.find(Settings.resolution)), func(i):
		Settings.resolution = Settings.RESOLUTIONS[i]; Settings.resolution_chosen = true; Settings.apply_window(); Settings.save_settings())

func _aba_audio() -> void:
	var g := _grade("Áudio")
	for par in [["Volume geral", "master"], ["Música", "music"], ["Efeitos", "sfx"], ["Vozes", "voice"], ["Ambiente", "ambient"]]:
		_rotulo(g, par[0])
		var s := HSlider.new(); s.name = par[1]; s.min_value = 0; s.max_value = 1; s.step = 0.05; s.value = Settings.get(par[1])
		s.custom_minimum_size = Vector2(360, 28)
		s.value_changed.connect(func(x): Settings.set(par[1], x); Audio.apply_volumes())
		s.drag_ended.connect(func(_c): Settings.save_settings()); g.add_child(s)

func _aba_controles() -> void:
	var g := _grade("Controles")
	for a in Settings.ACTIONS:
		_rotulo(g, Settings.ACTION_LABELS[a])
		var b := Button.new(); b.name = a; b.custom_minimum_size.x = 360
		b.pressed.connect(func(): _esperando_tecla = a; b.text = "... aperte a nova tecla (Esc cancela)")
		g.add_child(b); _botoes_teclas[a] = b
	_rotulo(g, "Controle PS5 / PS4 / Xbox: já funciona")
	var r := Button.new(); r.text = "Restaurar teclas padrão"; r.name = "Restaurar"
	r.pressed.connect(func(): Settings.reset_binds(); _atualizar_teclas()); g.add_child(r)

func _aba_jogo() -> void:
	var g := _grade("Jogo")
	var ds: Array = Settings.DIFFICULTIES.keys()
	_opcoes(g, "Dificuldade (novos jogos)", "Dificuldade", Settings.DIFFICULTIES.values(), ds.find(Settings.difficulty), func(i):
		Settings.difficulty = ds[i]; Settings.save_settings())
	_rotulo(g, "Sensibilidade da câmera")
	var s := HSlider.new(); s.name = "Sensibilidade"; s.min_value = 0.3; s.max_value = 2.0; s.step = 0.1; s.value = Settings.sensitivity
	s.custom_minimum_size = Vector2(360, 28); s.value_changed.connect(func(x): Settings.sensitivity = x)
	s.drag_ended.connect(func(_c): Settings.save_settings()); g.add_child(s)
	_rotulo(g, "Inverter câmera vertical")
	var c := CheckButton.new(); c.name = "InverterY"; c.button_pressed = Settings.invert_y
	c.toggled.connect(func(on): Settings.invert_y = on; Settings.save_settings()); g.add_child(c)

func _atualizar_teclas() -> void:
	for a in _botoes_teclas: _botoes_teclas[a].text = Settings.bind_label(a)

func _input(e: InputEvent) -> void:
	if _esperando_tecla == "": return
	if not ((e is InputEventKey or e is InputEventMouseButton) and e.pressed): return
	get_viewport().set_input_as_handled()
	if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_ESCAPE:
		_esperando_tecla = ""; _atualizar_teclas(); return
	Settings.set_bind(_esperando_tecla, Settings.event_to_code(e))
	_esperando_tecla = ""; _atualizar_teclas()

func _toast(texto: String, _tipo: String) -> void:
	_aviso.text = texto; _aviso.modulate.a = 1.0
	var t := create_tween(); t.tween_interval(1.6); t.tween_property(_aviso, "modulate:a", 0.0, 0.6)
