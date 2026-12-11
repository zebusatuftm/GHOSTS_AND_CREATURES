class_name Cinematica
extends Node
## Cenas de cinema (Prompt 7.1): abertura, voltas ao vilarejo, chegada e queda dos chefes e o final com créditos.
## Uma cena é uma lista de "tomadas" (Dictionary):
##   de / ate: [posição da câmera, ponto para onde olha] (a câmera desliza de um para o outro em `t` segundos)
##   orbita: [centro, raio, altura, ângulo inicial, ângulo final, altura do olhar] (gira em volta de um ponto)
##   t: duração (s);  nome + texto: legenda (nome vazio = narrador);  titulo + sub: letreiro grande no meio
##   preto: tela preta com o texto no meio (narração);  ao_iniciar: Callable chamado quando a tomada começa
##   creditos: true → rolam os créditos
## Durante a cena: barras pretas em cima e embaixo, herói parado, HUD escondido, criaturas param (só respiram).
## [E] / Enter / ataque passa a tomada; [Esc] pula a cena toda.

signal terminou

static var desligada := false      # testes antigos desligam as cenas (o jogo normal sempre mostra)
static var ativa: Cinematica = null
static var vistas := {}            # cenas já vistas neste jogo (chefes, voltas); zera no "Novo jogo"

const VEL_TEXTO := 38.0
const CREDITOS := [
	["GHOSTS AND CREATURES", ""],
	["Ideia, história e direção", "o autor do jogo"],
	["Programação, cenários, esqueletos e cenas", "Claude Code (assistente de programação)"],
	["Motor do jogo", "Godot Engine 4.3 (licença MIT)"],
	["Peças dos cenários", "geradas no Blender pelo projeto"],
	["Texturas, céus e objetos", "Poly Haven — CC0"],
	["Animações de andar e correr", "Mixamo (Adobe)"],
	["Estátuas egípcias da pirâmide", "Minneapolis Institute of Art e danielpett — Sketchfab, CC0"],
	["Personagens e criaturas", "modelos enviados pelo autor do jogo"],
	["", ""],
	["Obrigado por jogar!", ""],
]

var fase: Node
var tomadas: Array = []
var ao_fim := Callable()
var camera: Camera3D
var _i := -1
var _t := 0.0
var _dur := 1.0
var _letras := 0.0
var _saindo := false
var _cam_antes: Camera3D
var _hud_antes := true
var _parado_ms := 0
var _luz: OmniLight3D        # luz fraca junto da câmera (cenas de chefe no escuro)

# interface
var _camada: CanvasLayer
var _barra_cima: ColorRect
var _barra_baixo: ColorRect
var _preto: ColorRect
var _titulo: Label
var _sub: Label
var _nome: Label
var _texto: Label
var _narracao: Label
var _dica: Label
var _creditos: VBoxContainer

## Toca uma cena na fase (herói parado até o fim). Com as cenas desligadas, chama ao_fim na hora e devolve null.
static func tocar(fase_: Node, tomadas_: Array, ao_fim_ := Callable()) -> Cinematica:
	if desligada or tomadas_.is_empty():
		if ao_fim_.is_valid(): ao_fim_.call_deferred()
		return null
	if ativa and is_instance_valid(ativa): ativa._encerrar(true)
	var c := Cinematica.new(); c.fase = fase_; c.tomadas = tomadas_; c.ao_fim = ao_fim_; c.name = "Cinematica"
	fase_.add_child(c)
	return c

func _ready() -> void:
	ativa = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cam_antes = get_viewport().get_camera_3d()
	camera = Camera3D.new(); camera.fov = 58.0; camera.far = 400.0; camera.name = "CameraCena"
	fase.add_child(camera)
	_luz = OmniLight3D.new(); _luz.light_color = Color(0.85, 0.85, 1.0); _luz.light_energy = 1.4; _luz.omni_range = 14.0
	_luz.omni_attenuation = 0.6; _luz.shadow_enabled = false; _luz.visible = false; camera.add_child(_luz)
	if _cam_antes: camera.global_transform = _cam_antes.global_transform
	camera.current = true
	var h = fase.get("heroi")
	if h: h.congelado = true; h.alvo_travado = null
	var hud = fase.get("hud")
	if hud: _hud_antes = hud.get_meta("mostrar", true); hud.set_meta("mostrar", false); hud.visible = false
	_montar_interface()
	_proxima()

func _montar_interface() -> void:
	_camada = CanvasLayer.new(); _camada.layer = 15; add_child(_camada)
	var raiz := Control.new(); raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(raiz)
	_preto = ColorRect.new(); _preto.color = Color.BLACK; _preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE; _preto.modulate.a = 0.0; raiz.add_child(_preto)
	_barra_cima = ColorRect.new(); _barra_cima.color = Color.BLACK; _barra_cima.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_barra_cima.anchor_bottom = 0.0; _barra_cima.offset_bottom = 0.0; raiz.add_child(_barra_cima)
	_barra_baixo = ColorRect.new(); _barra_baixo.color = Color.BLACK; _barra_baixo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_barra_baixo.anchor_top = 1.0; _barra_baixo.offset_top = 0.0; raiz.add_child(_barra_baixo)
	for b in [_barra_cima, _barra_baixo]: (b as ColorRect).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_barra_cima, "anchor_bottom", 0.11, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_barra_baixo, "anchor_top", 0.85, 0.6).set_trans(Tween.TRANS_SINE)
	# letreiro (nome do chefe, lugar) no meio da tela
	_titulo = _rotulo(raiz, 64, Color(0.96, 0.84, 0.55)); _titulo.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_titulo.offset_left = -700; _titulo.offset_right = 700; _titulo.offset_top = 110; _titulo.offset_bottom = 190
	_sub = _rotulo(raiz, 26, Color(0.85, 0.8, 0.72)); _sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_sub.offset_left = -700; _sub.offset_right = 700; _sub.offset_top = 192; _sub.offset_bottom = 236
	# legenda dentro da barra de baixo
	_nome = _rotulo(raiz, 24, Color(0.95, 0.78, 0.45)); _nome.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_nome.anchor_top = 0.855; _nome.anchor_bottom = 0.9; _nome.offset_top = 0; _nome.offset_bottom = 0
	_texto = _rotulo(raiz, 24, Color(0.97, 0.94, 0.88)); _texto.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_texto.anchor_top = 0.895; _texto.anchor_bottom = 0.99; _texto.offset_top = 0; _texto.offset_bottom = 0
	_texto.offset_left = 160; _texto.offset_right = -160; _texto.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# narração em tela preta (texto grande no meio)
	_narracao = _rotulo(raiz, 30, Color(0.9, 0.86, 0.78)); _narracao.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_narracao.offset_left = -620; _narracao.offset_right = 620; _narracao.offset_top = -120; _narracao.offset_bottom = 120
	_dica = _rotulo(raiz, 15, Color(0.7, 0.66, 0.6)); _dica.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_dica.offset_left = -420; _dica.offset_right = -24; _dica.offset_top = 14; _dica.offset_bottom = 36
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dica.text = "[%s] avançar    [Esc] pular" % Settings.bind_label("interact")
	# créditos (sobem pela tela)
	_creditos = VBoxContainer.new(); _creditos.add_theme_constant_override("separation", 26)
	_creditos.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); _creditos.offset_left = -600; _creditos.offset_right = 600
	_creditos.visible = false; raiz.add_child(_creditos)
	for par in CREDITOS:
		var a := _rotulo(_creditos, 54 if par == CREDITOS[0] else 28, Color(0.96, 0.84, 0.55) if par[1] == "" else Color(0.8, 0.72, 0.58))
		a.text = par[0]; a.autowrap_mode = TextServer.AUTOWRAP_OFF
		if par[1] != "":
			var b := _rotulo(_creditos, 24, Color(0.96, 0.94, 0.9)); b.text = par[1]; b.autowrap_mode = TextServer.AUTOWRAP_OFF
	for l in [_titulo, _sub, _nome, _texto, _narracao]: (l as Label).text = ""

func _rotulo(pai: Control, tam: int, cor: Color) -> Label:
	var l := Label.new(); l.add_theme_font_size_override("font_size", tam); l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9)); l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l

# ------------------------------------------------------------------ TOMADAS
func tomada() -> Dictionary: return tomadas[_i] if _i >= 0 and _i < tomadas.size() else {}

func _proxima() -> void:
	_i += 1
	if _i >= tomadas.size(): _encerrar(); return
	var tm: Dictionary = tomadas[_i]
	_t = 0.0; _letras = 0.0
	var txt: String = tm.get("texto", "")
	_dur = maxf(float(tm.get("t", 3.0)), 1.6 + txt.length() / 17.0)
	if tm.get("creditos", false): _dur = maxf(_dur, 16.0)
	var preto: bool = tm.get("preto", false)
	camera.cull_mask = 0 if preto else 0xFFFFF   # tela preta: não desenha o cenário (economia)
	_preto.modulate.a = 1.0 if preto else (0.0 if _i > 0 and not (tomadas[_i - 1] as Dictionary).get("preto", false) else _preto.modulate.a)
	if not preto and _preto.modulate.a > 0.0: create_tween().tween_property(_preto, "modulate:a", 0.0, 0.7)
	if txt != "":   # dublagem (Prompt 7.2): a tomada dura pelo menos o tempo da fala
		var d := Audio.falar(txt)
		if d > 0.0: _dur = maxf(_dur, d + 0.7)
	else: Audio.parar_voz()
	_narracao.text = txt if preto else ""; _narracao.visible_characters = 0
	_nome.text = "" if preto else String(tm.get("nome", "")); _texto.text = "" if preto else txt; _texto.visible_characters = 0
	_titulo.text = tm.get("titulo", ""); _sub.text = tm.get("sub", "")
	for l in [_titulo, _sub]:
		(l as Label).modulate.a = 0.0
		if (l as Label).text != "": create_tween().tween_property(l, "modulate:a", 1.0, 0.8)
	if tm.has("escurecer"): create_tween().tween_property(_preto, "modulate:a", float(tm.escurecer), 1.2)
	_creditos.visible = tm.get("creditos", false)
	if _creditos.visible: _creditos.position.y = get_viewport().get_visible_rect().size.y
	_luz.visible = tm.get("luz", false)
	var f: Callable = tm.get("ao_iniciar", Callable())
	if f.is_valid(): f.call()
	_posicionar(0.0)

func _posicionar(k: float) -> void:
	var tm := tomada()
	if tm.is_empty() or not is_instance_valid(camera): return
	var s := k * k * (3.0 - 2.0 * k)   # suave no começo e no fim
	var pos: Vector3; var olhar: Vector3
	if tm.has("orbita"):
		var o: Array = tm.orbita
		var a := lerpf(o[3], o[4], s)
		pos = o[0] + Vector3(sin(a) * o[1], o[2], cos(a) * o[1]); olhar = o[0] + Vector3(0, o[5], 0)
	elif tm.has("de"):
		var de: Array = tm.de; var ate: Array = tm.get("ate", de)
		pos = (de[0] as Vector3).lerp(ate[0], s); olhar = (de[1] as Vector3).lerp(ate[1], s)
	else: return
	camera.global_position = pos
	if pos.distance_to(olhar) > 0.01 and absf((olhar - pos).normalized().y) < 0.999: camera.look_at(olhar, Vector3.UP)

func _process(dt: float) -> void:
	if _saindo or _i >= tomadas.size(): return
	_t += dt
	_posicionar(clampf(_t / _dur, 0.0, 1.0))
	_letras += VEL_TEXTO * dt
	for l in [_texto, _narracao]:
		var lb := l as Label
		if lb.text != "" and lb.visible_characters >= 0:
			lb.visible_characters = int(_letras)
			if lb.visible_characters >= lb.text.length(): lb.visible_characters = -1
	if _creditos.visible:
		var alto := get_viewport().get_visible_rect().size.y
		_creditos.position.y = lerpf(alto, -_creditos.size.y + alto * 0.3, clampf(_t / (_dur - 1.0), 0.0, 1.0))
	if (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("attack")) \
			and Time.get_ticks_msec() - _parado_ms > 250:
		avancar()
	if _t >= _dur: _proxima()

## Passa a tomada (se o texto ainda está aparecendo, completa primeiro).
func avancar() -> void:
	_parado_ms = Time.get_ticks_msec()
	for l in [_texto, _narracao]:
		var lb := l as Label
		if lb.text != "" and lb.visible_characters >= 0 and lb.visible_characters < lb.text.length():
			lb.visible_characters = -1; _letras = 9999.0
			_t = maxf(_t, _dur - 1.6)
			return
	_proxima()

func pular() -> void: _encerrar()

func _input(e: InputEvent) -> void:
	if not _saindo and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled(); pular()

func _encerrar(ja := false) -> void:
	if _saindo: return
	_saindo = true
	if ja: _restaurar(); return
	var tw := create_tween()
	tw.tween_property(_preto, "modulate:a", 1.0, 0.35)
	tw.tween_callback(_restaurar)

func _restaurar() -> void:
	if ativa == self: ativa = null
	Audio.parar_voz()
	var h = fase.get("heroi") if is_instance_valid(fase) else null
	if h and is_instance_valid(h):
		h.congelado = false
		if h.camera: h.camera.current = true
	elif is_instance_valid(_cam_antes): _cam_antes.current = true
	var hud = fase.get("hud") if is_instance_valid(fase) else null
	if hud: hud.set_meta("mostrar", _hud_antes); hud.visible = _hud_antes
	if is_instance_valid(camera): camera.queue_free()
	var f := ao_fim; ao_fim = Callable()
	terminou.emit()
	# a tela volta do preto já no jogo
	_camada.layer = 16
	for n in [_barra_cima, _barra_baixo, _titulo, _sub, _nome, _texto, _narracao, _dica, _creditos]: (n as CanvasItem).visible = false
	var tw := create_tween(); tw.tween_property(_preto, "modulate:a", 0.0, 0.5); tw.tween_callback(queue_free)
	if f.is_valid(): f.call()

# ------------------------------------------------------------------ AJUDAS
## Altura do modelo (para enquadrar o rosto de criaturas de tamanhos diferentes).
static func altura_de(no: Node3D) -> float:
	var topo := -INF; var base := INF
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.is_visible_in_tree(): continue
		var a: AABB = m.global_transform * m.get_aabb()
		topo = maxf(topo, a.end.y); base = minf(base, a.position.y)
	return clampf(topo - base, 1.0, 12.0) if topo > base else 2.0

## Ponto da câmera a `dist` de `de` na direção `dir`, sem atravessar paredes (recua até antes da parede).
static func sem_parede(mundo: World3D, de: Vector3, dir: Vector3, dist: float) -> Vector3:
	var alvo := de + dir.normalized() * dist
	var q := PhysicsRayQueryParameters3D.create(de, alvo, Camadas.MUNDO)
	var r := mundo.direct_space_state.intersect_ray(q)
	if r.is_empty(): return alvo
	return de + dir.normalized() * maxf(0.8, de.distance_to(r.position) - 0.4)

# ------------------------------------------------------------------ CHEFES
const CHEFES := {
	"druida": {"titulo": "DRUIDA CORROMPIDO", "sub": "o guardião caído da floresta",
		"fala": "A floresta era minha para proteger... agora ela serve ao Feiticeiro. E você vai virar raiz!",
		"queda": "As raízes secam. A floresta respira de novo."},
	"bruxa": {"titulo": "A BRUXA", "sub": "senhora da cabana abandonada",
		"fala": "Uma visita! Faz tanto tempo... A menina fica comigo. E você fica no porão para sempre.",
		"queda": "A Bruxa se desfaz numa fumaça roxa. O porão fica em silêncio."},
	"feiticeiro": {"titulo": "FEITICEIRO SEM CABEÇA", "sub": "servo de Anúbis",
		"fala": "Você veio até aqui para morrer aos pés do meu mestre!",
		"queda": "O corpo sem cabeça desaba. O selo verde começa a rachar."},
	"anubis": {"titulo": "ANÚBIS", "sub": "o senhor dos mortos",
		"fala": "Mortal... você atravessou o meu túmulo. Agora vai ficar nele para sempre.",
		"queda": "Anúbis cai de joelhos. A pirâmide inteira treme."},
	# mini-chefes: só o letreiro, rápido
	"troll": {"titulo": "TROLL DA PONTE", "sub": "ninguém passa sem pagar"},
	"rainha": {"titulo": "RAINHA-ARANHA", "sub": "mãe do ninho"},
	"gigante": {"titulo": "O GIGANTE", "sub": "não pode ser vencido — fuja!"},
	"general": {"titulo": "GENERAL DO FEITICEIRO", "sub": "comandante do acampamento"},
	"tita": {"titulo": "TITÃ DE LAVA", "sub": "não pode ser vencido — passe por ele!"},
	"farao": {"titulo": "FARAÓ GUARDIÃO", "sub": "o rei que não descansa"},
	"cao": {"titulo": "CÃO DE TRÊS CABEÇAS", "sub": "guarda a porta do trono"},
	"vampiro": {"titulo": "O NOBRE VAMPIRO", "sub": "espião do Feiticeiro"},
}

static func _esconder_caidos(chefe: Node) -> void:
	if not is_instance_valid(chefe): return
	for o in chefe.get_tree().get_nodes_in_group("criaturas"):
		if o != chefe and o.get("estado") == "morto": (o as Node3D).visible = false

static func tem_chegada(tipo: String) -> bool: return CHEFES.has(tipo)
static func tem_queda(tipo: String) -> bool: return CHEFES.has(tipo) and (CHEFES[tipo] as Dictionary).has("queda")

## Chegada do chefe: câmera no rosto dele com o nome, depois por cima do ombro do herói enquanto ele fala.
static func chegada_chefe(cr: Node3D, tipo: String, heroi: Node3D) -> Cinematica:
	var d: Dictionary = CHEFES[tipo]
	var fase_: Node = cr.get_parent()
	var alt := altura_de(cr)
	var rosto := cr.global_position + Vector3(0, alt * 0.82, 0)
	var para_heroi := heroi.global_position - cr.global_position; para_heroi.y = 0
	if para_heroi.length() < 0.1: para_heroi = Vector3(0, 0, 1)
	para_heroi = para_heroi.normalized()
	var lado := para_heroi.cross(Vector3.UP)
	var mundo: World3D = cr.get_world_3d()
	var longe := clampf(alt * 1.25, 2.6, 9.0)
	var c1 := sem_parede(mundo, rosto, (para_heroi * 1.0 + lado * 0.35 + Vector3(0, -0.18, 0)), longe * 1.25)
	var c2 := sem_parede(mundo, rosto, (para_heroi * 1.0 - lado * 0.2 + Vector3(0, -0.1, 0)), longe)
	var tm: Array = [{"de": [c1, rosto + Vector3(0, -alt * 0.1, 0)], "ate": [c2, rosto], "t": 2.8 if d.has("fala") else 2.4,
		"titulo": d.titulo, "sub": d.sub, "luz": true}]
	if d.has("fala") and heroi.global_position.distance_to(cr.global_position) < 25.0:
		var ombro: Vector3 = heroi.global_position + Vector3(0, 1.75, 0)
		var atras := sem_parede(mundo, ombro, (para_heroi * 1.0 + lado * 0.45 + Vector3(0, 0.15, 0)), 2.2)
		tm.append({"de": [atras, rosto - Vector3(0, alt * 0.25, 0)], "ate": [atras.lerp(ombro, 0.2), rosto - Vector3(0, alt * 0.2, 0)],
			"t": 3.0, "nome": String(cr.get("nome")), "texto": d.fala, "luz": true})
		var resp := _tomada_heroi(heroi, cr.global_position + Vector3(0, alt * 0.5, 0), "chefe")
		if not resp.is_empty(): tm.append(resp)
	return tocar(fase_, tm)

## Tomada no rosto do herói (ele se vira para `alvo`) com uma fala dele (FalasHerois). Vazio se não houver fala.
static func _tomada_heroi(heroi: Node3D, alvo: Vector3, categoria: String) -> Dictionary:
	if heroi == null or not is_instance_valid(heroi) or not ("nome_heroi" in heroi): return {}
	var id: String = heroi.nome_heroi
	var t := FalasHerois.frase(id, categoria)
	if t == "": return {}
	var d := alvo - heroi.global_position; d.y = 0
	if d.length() < 0.1: d = Vector3(0, 0, 1)
	var yaw := atan2(d.x, d.z)
	var frente := Vector3(sin(yaw), 0, cos(yaw)); var lado := frente.cross(Vector3.UP)
	var cabeca: Vector3 = heroi.global_position + Vector3(0, 1.62, 0)
	var cam := sem_parede(heroi.get_world_3d(), cabeca, frente + lado * 0.45 + Vector3(0, 0.05, 0), 1.9)
	return {"ao_iniciar": func(): if is_instance_valid(heroi): heroi.direcao = yaw,
		"de": [cam, cabeca - Vector3(0, 0.05, 0)], "ate": [cabeca.lerp(cam, 0.85), cabeca], "t": 2.6, "luz": true,
		"nome": FalasHerois.nome(id), "texto": t}

## Queda do chefe: a câmera gira devagar em volta dele enquanto ele cai.
static func queda_chefe(cr: Node3D, tipo: String) -> Cinematica:
	var d: Dictionary = CHEFES[tipo]
	var alt := altura_de(cr)
	var c := cr.global_position
	var raio := clampf(alt * 1.05, 2.6, 7.0)
	# escolhe o lado sem parede
	var mundo: World3D = cr.get_world_3d()
	var melhor := 0.0; var livre := -1.0
	for k in 8:
		var a := TAU * k / 8.0
		var p := sem_parede(mundo, c + Vector3(0, alt * 0.6, 0), Vector3(sin(a), 0.25, cos(a)), raio)
		var dd := p.distance_to(c + Vector3(0, alt * 0.6, 0))
		if dd > livre: livre = dd; melhor = a
	raio = minf(raio, livre * 0.95)
	var tm: Array = [{"orbita": [c, raio, alt * 0.5, melhor - 0.35, melhor + 0.35, alt * 0.12], "t": 4.0, "luz": true,
		"titulo": "VENCIDO", "sub": String(cr.get("nome")), "texto": d.queda}]
	# os que já caíram (ajudantes que se desfazem junto com o chefe) somem logo: deixam a cena limpa e mais leve
	_esconder_caidos.call_deferred(cr)   # depois que a fase derruba os ajudantes do chefe
	var resp := _tomada_heroi(cr.get("heroi"), c, "vitoria")
	if not resp.is_empty(): tm.append(resp)
	return tocar(cr.get_parent(), tm)
