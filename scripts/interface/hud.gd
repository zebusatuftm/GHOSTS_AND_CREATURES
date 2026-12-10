extends Control
## HUD do herói (Prompt 1.2): vida, estamina e óleo da lanterna (canto inferior esquerdo), poções, marcador de
## alvo travado, avisos e uma ajuda de teclas que some sozinha. Arte definitiva no Bloco 7.

var heroi: Heroi
var barra_vida: ProgressBar
var barra_estamina: ProgressBar
var barra_oleo: ProgressBar
var rotulo_pocoes: Label
var rotulo_lanterna: Label
var rotulo_poder: Label
var mira: Label
var aviso: Label
var ajuda: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = UiTheme.criar()
	var caixa := VBoxContainer.new(); caixa.position = Vector2(32, 0); caixa.add_theme_constant_override("separation", 6)
	caixa.set_anchors_preset(PRESET_BOTTOM_LEFT); caixa.offset_top = -170; caixa.offset_left = 32
	add_child(caixa)
	barra_vida = _barra(caixa, "Vida", Color(0.7, 0.08, 0.06), 340)
	barra_estamina = _barra(caixa, "Fôlego", Color(0.78, 0.7, 0.45), 280)
	barra_oleo = _barra(caixa, "Óleo", Color(0.95, 0.55, 0.15), 200)
	var linha := HBoxContainer.new(); linha.add_theme_constant_override("separation", 24); caixa.add_child(linha)
	rotulo_pocoes = Label.new(); linha.add_child(rotulo_pocoes)
	rotulo_lanterna = Label.new(); linha.add_child(rotulo_lanterna)
	rotulo_poder = Label.new(); linha.add_child(rotulo_poder)
	mira = Label.new(); mira.text = "◆"; mira.add_theme_color_override("font_color", Color(1, 0.3, 0.2)); mira.visible = false
	mira.add_theme_font_size_override("font_size", 28); add_child(mira)
	aviso = Label.new(); aviso.set_anchors_and_offsets_preset(PRESET_TOP_WIDE); aviso.offset_top = 40; aviso.offset_bottom = 80
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; aviso.modulate.a = 0.0; add_child(aviso)
	ajuda = Label.new(); ajuda.add_theme_font_size_override("font_size", 16); ajuda.modulate = Color(1, 1, 1, 0.75)
	ajuda.set_anchors_preset(PRESET_TOP_RIGHT); ajuda.offset_left = -620; ajuda.grow_horizontal = Control.GROW_DIRECTION_BEGIN; ajuda.offset_top = 20; ajuda.offset_right = -20
	ajuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(ajuda)
	_texto_ajuda()
	Events.toast.connect(_toast)
	Events.settings_changed.connect(_texto_ajuda)
	var t := create_tween(); t.tween_interval(14.0); t.tween_property(ajuda, "modulate:a", 0.0, 1.5)

func _texto_ajuda() -> void:
	var l := func(a): return Settings.bind_label(a)
	ajuda.text = "Andar: %s%s%s%s  ·  Correr: %s\nPular: %s  ·  Esquivar: %s\nAtacar: %s  ·  Travar: %s\nLanterna: %s  ·  Poção: %s  ·  Poder: %s\nEsc: menu" % [
		l.call("move_forward"), l.call("move_left"), l.call("move_back"), l.call("move_right"), l.call("run"),
		l.call("jump"), l.call("dodge"), l.call("attack"), l.call("lock_target"), l.call("flashlight"), l.call("heal"), l.call("special")]

func _barra(pai: Control, nome: String, cor: Color, largura: float) -> ProgressBar:
	var b := ProgressBar.new(); b.name = nome; b.custom_minimum_size = Vector2(largura, 14); b.show_percentage = false
	var fundo := StyleBoxFlat.new(); fundo.bg_color = Color(0, 0, 0, 0.6); fundo.border_color = Color(0.3, 0.25, 0.2, 0.8)
	fundo.set_border_width_all(1); fundo.set_corner_radius_all(2)
	var cheio := StyleBoxFlat.new(); cheio.bg_color = cor; cheio.set_corner_radius_all(2)
	b.add_theme_stylebox_override("background", fundo); b.add_theme_stylebox_override("fill", cheio)
	var linha := HBoxContainer.new(); linha.add_theme_constant_override("separation", 10); pai.add_child(linha)
	var r := Label.new(); r.text = nome; r.custom_minimum_size.x = 64; r.add_theme_font_size_override("font_size", 16)
	linha.add_child(r)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(b)
	return b

func _process(_dt: float) -> void:
	if heroi == null or not is_instance_valid(heroi): return
	barra_vida.max_value = heroi.vida_max; barra_vida.value = heroi.vida
	barra_estamina.max_value = heroi.estamina_max; barra_estamina.value = heroi.estamina
	barra_estamina.modulate = Color(1, 0.45, 0.4) if heroi.cansado else Color.WHITE
	barra_oleo.max_value = heroi.oleo_max; barra_oleo.value = heroi.oleo
	rotulo_pocoes.text = "Poções: %d" % heroi.pocoes
	rotulo_lanterna.text = "Lanterna: " + ("acesa" if heroi.lanterna_ligada else "apagada")
	rotulo_poder.visible = heroi.poder != ""
	if heroi.poder != "":
		rotulo_poder.text = "%s [%s]: %s" % [Poderes.NOMES.get(heroi.poder, ""), Settings.bind_label("special"),
			"pronto" if heroi.poder_recarga <= 0.0 else "%d s" % ceili(heroi.poder_recarga)]
	var alvo := heroi.alvo_travado
	mira.visible = alvo != null and is_instance_valid(alvo) and not heroi.camera.is_position_behind(alvo.global_position)
	if mira.visible:
		mira.position = heroi.camera.unproject_position(alvo.global_position + Vector3(0, 1.2, 0)) - Vector2(10, 18)

func _toast(texto: String, _tipo: String) -> void:
	aviso.text = texto; aviso.modulate.a = 1.0
	var t := create_tween(); t.tween_interval(1.8); t.tween_property(aviso, "modulate:a", 0.0, 0.6)
