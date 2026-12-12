class_name Vilarejo
extends Node3D
## Fase 1 — Vilarejo (Bloco 2). Montado pela referência `referencias/fase1_vilarejo.webp`: rua de pedra e lama que
## sobe do sul (onde o herói chega) até a igreja com a torre do sino ao norte; casa grande de enxaimel com varanda e
## barraca de feira à esquerda, poço com telhadinho à direita, morros com o moinho ao fundo.
## Godot: +Z = sul (câmera da referência), -Z = norte (igreja). Peças em assets/cenario/vilarejo (Blender).

const PECAS := "res://assets/cenario/vilarejo/%s.glb"
const PROPS := "res://assets/props/%s/%s.gltf"

var piso := "pedra"   # som dos passos (Prompt 7.3)
var heroi: Heroi
var hud: Control
var clima := "dia"
var sol: DirectionalLight3D
var ambiente: WorldEnvironment
var chao: MeshInstance3D
var _cenas := {}
var limites := Rect2(-30, -42, 60, 78)   # área andável (x, z)
var conversa: Conversa
var moradores := {}                      # id -> Morador
var bau: BauAlmas                        # Baú das Almas (salvar o jogo), ao lado do quadro de avisos
var quadro: StaticBody3D                 # quadro de avisos (missões)
var _perto: Node3D                       # com quem dá para interagir agora
const CAMPO_TREINO := Vector3(17, 0, 27)   # campo de treino (a sudeste, depois da taverna)
const CAMPO_RAIO := 6.0
var saqueadores: Array = []
var luta_treino := false

var chegada := "sul"                     # "sul" (estrada) ou "norte" (volta da floresta)
var abertura := false                    # Novo jogo: cena de abertura (Prompt 7.1)
var cena: Cinematica                     # cena tocando agora (abertura, volta ou final)
var criaturas: Array = []                # vilões da noite (padre amaldiçoado e nobre vampiro)
var barra_chefe: VBoxContainer
var _barra_nome: Label
var _barra_vida: BarraChefe
## Cantos da praça onde o vampiro reaparece depois de sumir na fumaça (o nome é o mesmo usado pela Bruxa).
var pontos_bruxa: Array = [Vector3(12.5, 0.1, 9.0), Vector3(9.0, 0.1, -8.0), Vector3(3.0, 0.1, -4.5), Vector3(5.0, 0.1, -2.0), Vector3(-4.5, 0.1, -6.0)]
# ------------------------------------------------------------------ INTERIORES (vilarejo explorável)
## Portas que dão para dentro: posição da porta (chão), para onde ela olha (rua) e o título da interação.
const PORTAS := {
	"taverna": {"porta": Vector3(6.6, 0.0, 14.75), "frente": Vector3(-1, 0, 0), "titulo": "Entrar na taverna"},
	"igreja": {"porta": Vector3(2.0, 0.45, -13.75), "frente": Vector3(0, 0, 1), "titulo": "Entrar na igreja"},
	# casas dos moradores (portas calculadas pelas peças de tools/cenario/vilarejo_pecas.py e pela rotação de cada casa)
	"casa_rosa": {"porta": Vector3(-4.95, 0.3, 14.83), "frente": Vector3(1, 0, 0), "titulo": "Entrar na casa da Dona Rosa e do Pedro"},
	"casa_ana": {"porta": Vector3(-7.11, 0.3, 0.89), "frente": Vector3(0.57, 0, 0.82), "titulo": "Entrar na casa do Lucas e da Ana"},
	"casa_davi": {"porta": Vector3(-6.8, 0.3, 26.92), "frente": Vector3(0.98, 0, -0.17), "titulo": "Entrar na casa do Davi e do Tiago"},
	"casa_joaquim": {"porta": Vector3(9.14, 0.3, -5.21), "frente": Vector3(-1, 0, -0.09), "titulo": "Entrar na casa do Seu Joaquim"},
	"casa_henrique": {"porta": Vector3(10.09, 0.3, -14.41), "frente": Vector3(-0.87, 0, 0.5), "titulo": "Entrar na casa do Henrique e da Marta"},
}
## Quem está lá dentro ("dia" = dia, entardecer e amanhecer; "noite" = noite e maldição).
const DENTRO := {
	"taverna": {"dia": ["npc_13", "viking"], "noite": ["npc_13", "viking", "npc_10"]},
	"igreja": {"dia": ["npc_monge", "npc_5", "npc_6"], "noite": ["npc_monge"]},
	# de dia os moradores estão na rua (a casa fica vazia); à noite, quem não fica na rua está em casa
	"casa_rosa": {"noite": ["npc_4", "npc_7"]}, "casa_ana": {}, "casa_davi": {"noite": ["npc_12", "npc_11"]},
	"casa_joaquim": {"noite": ["npc_1"]}, "casa_henrique": {"noite": ["npc_6", "npc_5"]},
}
## Música lá dentro ("" = só o ambiente: na igreja, órgão e coro fazem parte do som ambiente).
const MUSICA_DENTRO := {"taverna": "vilarejo", "igreja": ""}   # casas: sem música, só o ambiente "casa" (lareira, vento lá fora)
const INTERIOR_ORIGEM := Vector3(0, 100, 0)   # interiores ficam longe (acima) do vilarejo: abaixo de -30 o herói "cai no vazio"
var interiores := {}                     # id -> Interior (montado na primeira visita)
var dentro: Interior = null
var _escondidos: Array = []
var _posados: Array = []
var _env_fora: Environment
var _fade: ColorRect
var _trocando := false

## Vilões da noite: [tipo, posição, ângulo]. Padre na porta da igreja; vampiro à espreita na rua do lado leste.
const VILOES_NOITE := [["padre", Vector3(3.0, 0.0, -12.6), 0.0], ["vampiro", Vector3(12.5, 0.0, 9.0), -1.6]]
var sino: Node3D                         # sino que balança na cena final
var placa_trilha: StaticBody3D           # trilha para a floresta (norte)
var placa_cabana: StaticBody3D           # caminho da cabana, pelo pântano (Bloco 4)
var placa_deserto: StaticBody3D          # estrada do deserto, até a pirâmide (Bloco 5)

func _init(nome_heroi := "guerreiro_6", clima_inicial := "dia", chegada_ := "sul") -> void:
	name = "Vilarejo"
	clima = clima_inicial; chegada = chegada_
	heroi = Heroi.new(); heroi.nome_heroi = nome_heroi; heroi.name = "Heroi"

func _ready() -> void:
	seed(42)   # mesma disposição de cercas e arbustos sempre
	_ambiente()
	_chao()
	_morros()
	_construcoes()
	_props()
	_arvores()
	_limites_invisiveis()
	var n_fumaca := 0
	for marca in find_children("fumaca*", "Node3D", true, false):
		if n_fumaca % 2 == 0: _fumaca(marca.global_position)   # metade das chaminés acesas
		n_fumaca += 1
	_capim()
	add_child(heroi)
	if chegada == "norte": heroi.spawn(Vector3(-2.0, 0.1, -34.0), PI)
	else: heroi.spawn(Vector3(0.5, 0.1, 22), 0.0)
	heroi.morreu.connect(func():
		if luta_treino: get_tree().create_timer(2.5, false).timeout.connect(_reiniciar_treino)
		Events.toast.emit("Você caiu... voltando em 3 segundos.", "aviso")
		get_tree().create_timer(3.0, false).timeout.connect(func():
			if not is_instance_valid(heroi): return
			if dentro: _sair_agora()
			for cr in criaturas: (cr as Criatura).reiniciar()   # vilões vivos se curam e voltam ao lugar
			heroi.spawn(Vector3(0.5, 0.1, 22), 0.0)))
	var camada := CanvasLayer.new(); camada.name = "Interface"; add_child(camada)
	_fade = ColorRect.new(); _fade.color = Color.BLACK; _fade.modulate.a = 0.0; _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT); camada.add_child(_fade)
	hud = load("res://scripts/interface/hud.gd").new(); hud.heroi = heroi; camada.add_child(hud)
	conversa = Conversa.new(); conversa.heroi = heroi; camada.add_child(conversa)
	_moradores()
	_quadro_avisos(Vector3(6.55, 0, 4.6), -90)
	bau = BauAlmas.new("vilarejo"); bau.position = Vector3(6.5, 0, 2.3); bau.rotation.y = -PI / 2; add_child(bau)
	_campo_treino()
	placa_trilha = _placa_trilha(Vector3(-0.6, 0, -37.5))
	placa_cabana = _placa_trilha(Vector3(-5.2, 0, -36.8), "Caminho da cabana", 200.0)
	placa_deserto = _placa_trilha(Vector3(3.6, 0, -37.2), "Estrada do deserto", 140.0)
	for id in PORTAS:   # portas que dão para dentro (vilarejo explorável)
		var pt := Node3D.new(); pt.position = PORTAS[id].porta + Vector3(0, 1.0, 0); pt.name = "Porta_" + id
		pt.set_meta("titulo", PORTAS[id].titulo); pt.set_meta("porta", id); add_child(pt); pt.add_to_group("interagiveis")
	aplicar_clima(clima)
	if clima in ["noite", "maldicao"]: _viloes_noite(camada)
	_trilha_fora()
	if clima == "amanhecer" and Missoes.de("piramide") == "concluida" and not Missoes.final_visto: _final.call_deferred()
	elif abertura: _abertura.call_deferred()
	elif chegada == "norte" and clima in ["entardecer", "noite"] and not Cinematica.vistas.has("volta_" + clima):
		_volta.call_deferred(clima)

func _trilha_fora() -> void:
	Audio.trilha({"dia": "vilarejo", "entardecer": "vilarejo", "noite": "floresta", "maldicao": "floresta", "amanhecer": "vilarejo"}.get(clima, "vilarejo"),
		"vilarejo_" + ("dia" if clima == "amanhecer" else clima))

func _escurecer(ligado: bool, t := 0.35) -> void:
	var tw := create_tween(); tw.tween_property(_fade, "modulate:a", 1.0 if ligado else 0.0, t)
	await tw.finished

## Leva o herói sem mexer na vida e no fôlego (spawn enche os dois).
func _levar_heroi(pos: Vector3, yaw: float) -> void:
	var v0 := heroi.vida; var e0 := heroi.estamina
	heroi.spawn(pos, yaw); heroi.vida = v0; heroi.estamina = e0

## Entra numa construção: a tela escurece, o vilarejo some (e para), o interior aparece com quem estiver lá dentro.
func entrar(id: String) -> void:
	if _trocando or dentro or not PORTAS.has(id): return
	if luta_treino: Events.toast.emit("Agora não: termine a luta de treino.", "aviso"); return
	_trocando = true
	await _escurecer(true)
	var it: Interior = interiores.get(id)
	if it == null:
		it = Interior.new(id, clima); it.position = INTERIOR_ORIGEM; add_child(it); interiores[id] = it
	it.visible = true; it.process_mode = Node.PROCESS_MODE_INHERIT
	it.ativar_colisao(true)
	if it.saida: it.saida.add_to_group("interagiveis")
	_escondidos.clear()
	for c in get_children():
		if c is Node3D and c != heroi and c != it:
			_escondidos.append([c, (c as Node3D).visible, c.process_mode])
			(c as Node3D).visible = false; c.process_mode = Node.PROCESS_MODE_DISABLED
			if c.is_in_group("interagiveis"): c.remove_from_group("interagiveis"); c.set_meta("_era_interagivel", true)
	_posados.clear()
	var quem: Array = DENTRO.get(id, {}).get("noite" if clima in ["noite", "maldicao"] else "dia", [])
	for i in mini(quem.size(), it.lugares.size()):
		var m: Morador = moradores.get(quem[i])
		if m == null: continue
		_posados.append([m, m._rota, m.par, m.global_position, m._yaw, m.visible, m.process_mode])
		var lg: Array = it.lugares[i]
		_posar(m, it.to_global(lg[0]), lg[1]); m.add_to_group("interagiveis")
	_env_fora = ambiente.environment; ambiente.environment = it.ambiente
	_levar_heroi(it.to_global(it.entrada), it.entrada_yaw)
	dentro = it
	var base := "casa" if id.begins_with("casa_") else id
	var amb := base + ("_noite" if clima in ["noite", "maldicao"] and ResourceLoader.exists("res://assets/audio/ambiente/%s_noite.ogg" % base) else "")
	Audio.trilha(MUSICA_DENTRO.get(id, ""), amb)
	await _escurecer(false)
	_trocando = false

func sair() -> void:
	if _trocando or dentro == null: return
	_trocando = true
	await _escurecer(true)
	_sair_agora()
	await _escurecer(false)
	_trocando = false

func _sair_agora() -> void:
	var id := String(dentro.tipo)
	for x in _escondidos:
		var c: Node3D = x[0]
		if not is_instance_valid(c): continue
		c.visible = x[1]; c.process_mode = x[2]
		if c.get_meta("_era_interagivel", false): c.add_to_group("interagiveis"); c.remove_meta("_era_interagivel")
	_escondidos.clear()
	for x in _posados:
		var m: Morador = x[0]
		if not is_instance_valid(m): continue
		m._rota = x[1]; m.par = x[2]; m.global_position = x[3]; m._yaw = x[4]; m.modelo.rotation.y = x[4]
		m.visible = x[5]; m.process_mode = x[6]   # quem estava em casa (escondido) volta a ficar escondido
		if not m.visible and m.is_in_group("interagiveis"): m.remove_from_group("interagiveis")   # estava em casa
	_posados.clear()
	if dentro.saida and dentro.saida.is_in_group("interagiveis"): dentro.saida.remove_from_group("interagiveis")
	dentro.visible = false; dentro.process_mode = Node.PROCESS_MODE_DISABLED
	dentro.ativar_colisao(false)   # paredes CSG da igreja não podem ficar no mundo (fantasmas nas casas)
	ambiente.environment = _env_fora
	dentro = null
	var f: Vector3 = PORTAS[id].frente
	_levar_heroi(PORTAS[id].porta + f * 1.3 + Vector3(0, 0.1, 0), atan2(-f.x, -f.z))
	_trilha_fora()

# ------------------------------------------------------------------ VILÕES DA NOITE (reorganização pedida pelo autor)
func _viloes_noite(camada: CanvasLayer) -> void:
	for d in VILOES_NOITE:
		if Missoes.derrotados.has(d[0]): continue   # vencido numa visita anterior: não volta
		var cr := Criatura.new(d[0], d[1], d[2])
		cr.heroi = heroi; add_child(cr); criaturas.append(cr)
		cr.morreu.connect(func(c): Missoes.derrotados[(c as Criatura).tipo] = true)
	if criaturas.is_empty(): return
	barra_chefe = VBoxContainer.new(); barra_chefe.visible = false
	barra_chefe.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); barra_chefe.custom_minimum_size = Vector2(520, 0)
	barra_chefe.position = Vector2(-260, 78)
	_barra_nome = Label.new(); _barra_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_barra_nome.add_theme_font_size_override("font_size", 22); _barra_nome.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	_barra_nome.add_theme_color_override("font_outline_color", Color.BLACK); _barra_nome.add_theme_constant_override("outline_size", 6)
	barra_chefe.add_child(_barra_nome)
	_barra_vida = BarraChefe.new(Color(0.55, 0.1, 0.08)); BarraChefe.estilizar_nome(_barra_nome)
	barra_chefe.add_child(_barra_vida)
	camada.add_child(barra_chefe)

func _atualizar_barra() -> void:
	if barra_chefe == null: return
	var chefe: Criatura = null
	for c in criaturas:
		var cr := c as Criatura
		if cr.dados.get("chefe", false) and cr.estado == "luta": chefe = cr
	barra_chefe.visible = chefe != null and hud.visible and Cinematica.ativa == null
	Audio.modo_luta(chefe != null)
	if chefe: _barra_nome.text = chefe.nome; _barra_vida.max_value = chefe.dados.vida; _barra_vida.value = chefe.vida

# ------------------------------------------------------------------ CENAS (Prompt 7.1)
func _nome_heroi() -> String:
	for d in HeroisData.LISTA:
		if d.id == heroi.nome_heroi: return d.nome
	return "O herói"

## Abertura (Novo jogo): a lenda em tela preta, o vilarejo visto do alto e o herói chegando pela estrada do sul.
func _abertura() -> void:
	cena = Cinematica.tocar(self, [
		{"preto": true, "t": 5.0, "texto": "Há séculos, Anúbis, o senhor dos mortos, foi selado no fundo de uma pirâmide, além da floresta."},
		{"preto": true, "t": 5.5, "texto": "Um feiticeiro que buscava a imortalidade perdeu a cabeça... e, em troca de uma nova vida, virou servo de Anúbis."},
		{"preto": true, "t": 5.5, "texto": "Quando uma expedição abriu o túmulo por engano, o Feiticeiro sem Cabeça foi libertado. E a maldição começou a se espalhar."},
		{"de": [Vector3(-3, 34, 52), Vector3(1, 2, -6)], "ate": [Vector3(-1, 22, 38), Vector3(1, 2, -8)], "t": 7.0,
			"titulo": "GHOSTS AND CREATURES", "sub": "",
			"texto": "Na beira da floresta, um vilarejo ainda tranquilo não sabe o que está por vir."},
		{"de": [Vector3(5.5, 3.2, 31.0), Vector3(0.5, 1.3, 22.0)], "ate": [Vector3(3.2, 2.3, 26.8), Vector3(0.5, 1.4, 22.0)], "t": 5.0,
			"texto": "Você chega pela estrada do sul. Os moradores têm histórias para contar... e pedidos de ajuda."},
		{"de": [Vector3(1.6, 2.3, 25.6), Vector3(0.6, 2.2, 8.0)], "ate": [Vector3(1.3, 2.0, 24.4), Vector3(0.4, 2.0, 6.0)], "t": 5.0,
			"texto": "Converse com os moradores e leia o quadro de avisos, ao lado do poço. O Capitão Rodrigo espera logo na entrada."},
	])

## Volta ao vilarejo (entardecer depois da floresta; noite depois da cabana): o vilarejo mais escuro e quem espera o herói.
func _volta(qual: String) -> void:
	Cinematica.vistas["volta_" + qual] = true
	var lucas: Morador = moradores.get("npc_2"); var ana: Morador = moradores.get("npc_3")
	var guardados := _guardar_moradores([lucas, ana])
	var tm: Array = []
	if qual == "entardecer":
		tm = [
			{"de": [Vector3(-14, 21, -58), Vector3(0, 1, 2)], "ate": [Vector3(-7, 13, -47), Vector3(0, 1, 6)], "t": 6.5,
				"titulo": "ENTARDECER", "sub": "a primeira volta ao vilarejo",
				"texto": "O Druida caiu. Mas, quando você volta da floresta, o sol já está baixo e a primeira neblina desce dos morros."},
			{"ao_iniciar": func(): _posar(lucas, Vector3(-1.7, 0, -30.4), PI),
				"de": [Vector3(-1.1, 1.95, -35.6), Vector3(-1.7, 1.45, -30.4)], "ate": [Vector3(-1.0, 1.9, -35.1), Vector3(-1.7, 1.5, -30.4)], "t": 5.0,
				"nome": "Lucas", "texto": "Você voltou! A Ana sumiu ontem à tarde... Ela falava de uma mulher de branco na floresta. Por favor, me ajude!"},
			{"de": [Vector3(5.5, 5.5, -11), Vector3(0, 1, 12)], "ate": [Vector3(4, 4.5, -9), Vector3(0, 1, 16)], "t": 5.0,
				"texto": "Os moradores trancam as portas mais cedo. Fale com o Lucas e veja o quadro de avisos: há uma cabana além do pântano."}]
	else:
		tm = [
			{"de": [Vector3(12, 23, -60), Vector3(0, 1, 0)], "ate": [Vector3(5, 14, -47), Vector3(0, 1, 5)], "t": 6.5,
				"titulo": "NOITE", "sub": "a segunda volta ao vilarejo",
				"texto": "É noite quando você volta da cabana com a Ana. Só as janelas acesas seguram o escuro."},
			{"ao_iniciar": func():
					_posar(lucas, Vector3(-1.2, 0, -30.6), -PI / 2); _posar(ana, Vector3(-2.4, 0, -30.6), PI / 2),
				"de": [Vector3(0.8, 1.7, -33.6), Vector3(-1.8, 1.4, -30.6)], "ate": [Vector3(0.4, 1.7, -33.0), Vector3(-1.8, 1.4, -30.6)], "t": 4.0,
				"nome": "Lucas", "texto": "Ana! Você está viva! Eu procurei por você a noite inteira..."},
			{"de": [Vector3(-4.4, 1.6, -32.4), Vector3(-1.4, 1.45, -30.6)], "ate": [Vector3(-4.0, 1.6, -32.0), Vector3(-1.4, 1.45, -30.6)], "t": 5.0,
				"nome": "Ana", "texto": "A Bruxa falava de um Feiticeiro sem cabeça... e de uma pirâmide no deserto. Ele está juntando poder para acordar alguém."},
			{"de": [Vector3(7, 2.4, -6), Vector3(2, 12, -15.7)], "ate": [Vector3(5, 2.2, -4.5), Vector3(2, 13.5, -15.7)], "t": 5.5,
				"texto": "Sir Aurélio, o líder da expedição que abriu o túmulo, conhece o caminho da pirâmide. Ele espera por você no vilarejo."}]
	cena = Cinematica.tocar(self, tm, func(): _devolver_moradores(guardados))

## Guarda rota, par, posição e visibilidade dos moradores para a cena (e devolve depois).
func _guardar_moradores(lista: Array) -> Array:
	var g: Array = []
	for m in lista:
		if m == null: continue
		g.append([m, m._rota, m.par, m.global_position, m._yaw, m.visible, m.process_mode])
	return g

func _devolver_moradores(g: Array) -> void:
	for x in g:
		var m: Morador = x[0]
		if not is_instance_valid(m): continue
		m._rota = x[1]; m.par = x[2]; m.visible = x[5]; m.process_mode = x[6]
		if not x[5]: m.global_position = x[3]

## Põe o morador parado num ponto, virado para `yaw` (visível durante a cena).
func _posar(m: Morador, pos: Vector3, yaw: float) -> void:
	if m == null: return
	m.visible = true; m.process_mode = Node.PROCESS_MODE_INHERIT
	m._rota = []; m.par = null; m.global_position = pos; m._yaw = yaw; m.modelo.rotation.y = yaw; m._espera = 0.0

## Final do jogo (Prompt 5.4 → 7.1): o sol nasce, o sino toca, os moradores se juntam na praça em volta do herói,
## três agradecem e os créditos sobem. Música do tema (enviada pelo autor).
func _final() -> void:
	Missoes.final_visto = true
	if Cinematica.desligada:   # testes antigos: só a conversa
		conversa.falar("Fim", ["O sol nasce sobre o vilarejo pela primeira vez em muito tempo.",
			"Anúbis voltou a dormir no fundo da pirâmide, e o Feiticeiro sem Cabeça não existe mais. A maldição acabou.",
			"Os moradores saem das casas. Alguém toca o sino da igreja.",
			"Obrigado por jogar Ghosts and Creatures!"])
		return
	Audio.tocar_tema(3.0)
	_sino()
	var praca := Vector3(1.0, 0.0, 5.0)
	var todos: Array = moradores.values()
	var guardados := _guardar_moradores(todos)
	heroi.spawn(praca + Vector3(0, 0.1, 0), 0.0); heroi.direcao = 0.0   # olhando para o sul (para os moradores)
	# três que falam na frente; os outros num arco atrás
	var frente := {"guerreiro_bonito": Vector3(1.0, 0, 8.2), "npc_2": Vector3(2.6, 0, 7.9), "npc_3": Vector3(3.4, 0, 7.6), "npc_monge": Vector3(-0.7, 0, 7.9)}
	var resto: Array = todos.filter(func(m): return not frente.has(m.id))
	for id in frente:
		var m: Morador = moradores.get(id)
		if m: _posar(m, frente[id], atan2(praca.x - frente[id].x, praca.z - frente[id].z))
	for k in resto.size():
		var a: float = lerpf(-1.25, 1.25, k / maxf(1.0, resto.size() - 1.0)) + (0.07 if k % 2 else -0.07)
		var r := 5.6 if k % 2 == 0 else 6.6
		var pos := praca + Vector3(sin(a) * r, 0, cos(a) * r)
		_posar(resto[k], pos, atan2(praca.x - pos.x, praca.z - pos.z)); resto[k].sem_sombra = true
	var pula := func():
		for m in todos:
			if (m as Morador).dados.anda and randf() < 0.75:
				var tw := create_tween(); tw.tween_interval(randf() * 0.8)
				for j in 3:
					tw.tween_property(m.modelo, "position:y", 0.28, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
					tw.tween_property(m.modelo, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
					tw.tween_interval(randf_range(0.2, 0.7))
	cena = Cinematica.tocar(self, [
		{"de": [Vector3(0.5, 1.8, 20.0), Vector3(2, 8, -20)], "ate": [Vector3(0.5, 3.5, 16.5), Vector3(2, 12, -20)], "t": 6.5,
			"titulo": "AMANHECER", "sub": "",
			"texto": "O sol nasce sobre o vilarejo pela primeira vez em muito tempo."},
		{"ao_iniciar": func(): if sino: sino.set_meta("tocando", true),
			"de": [Vector3(3.6, 15.2, -8.8), Vector3(2.0, 13.7, -15.7)], "ate": [Vector3(2.8, 14.9, -10.2), Vector3(2.0, 13.7, -15.7)], "t": 6.0,
			"texto": "Anúbis voltou a dormir no fundo da pirâmide, e o Feiticeiro sem Cabeça não existe mais. O sino da igreja toca de novo."},
		{"ao_iniciar": pula, "orbita": [praca + Vector3(0, 0, 2.5), 10.5, 3.6, PI * 0.38, PI * 0.62, 0.9], "t": 6.5,
			"texto": "Os moradores saem das casas e se juntam na praça. A maldição acabou."},
		{"de": [praca + Vector3(-0.55, 1.95, -2.0), Vector3(1.0, 1.55, 8.2)], "ate": [praca + Vector3(-0.4, 1.9, -1.6), Vector3(1.0, 1.6, 8.2)], "t": 4.5,
			"nome": "Sir Aurélio", "texto": "Você fez o que a minha expedição não conseguiu. Este vilarejo deve a vida a você."},
		{"de": [praca + Vector3(0.4, 1.85, -1.9), Vector3(3.0, 1.45, 7.75)], "ate": [praca + Vector3(0.6, 1.8, -1.5), Vector3(3.0, 1.45, 7.75)], "t": 4.5,
			"nome": "Ana", "texto": "Vamos nos casar na primavera. E você vai ser o convidado de honra!"},
		{"de": [praca + Vector3(-1.2, 1.9, -1.9), Vector3(-0.7, 1.5, 7.9)], "ate": [praca + Vector3(-1.0, 1.85, -1.5), Vector3(-0.7, 1.5, 7.9)], "t": 4.5,
			"nome": "Irmão Bento", "texto": "Enquanto houver quem enfrente o escuro, a luz sempre volta."},
		{"ao_iniciar": pula, "de": [praca + Vector3(0, 2.0, 10.5), praca + Vector3(0, 1.4, 0)], "ate": [praca + Vector3(0, 21, 27), praca + Vector3(0, 3, -10)], "t": 8.0,
			"titulo": "FIM", "sub": "Obrigado por jogar Ghosts and Creatures!"},
		{"creditos": true, "escurecer": 0.7, "de": [praca + Vector3(0, 21, 27), praca + Vector3(0, 3, -10)], "t": 20.0},
	], func():
		if sino: sino.set_meta("tocando", false)
		for m in todos: (m as Morador).sem_sombra = false
		_devolver_moradores(guardados)
		Events.toast.emit("O vilarejo é seu. Ande à vontade — [Esc] volta ao menu.", "missao"))

## Sino de bronze na torre da igreja (balança na cena final).
func _sino() -> void:
	if sino: return
	sino = Node3D.new(); sino.name = "Sino"; add_child(sino); sino.position = Vector3(2.0, 14.25, -15.7)
	var mi := MeshInstance3D.new(); var c := CylinderMesh.new()
	c.top_radius = 0.2; c.bottom_radius = 0.46; c.height = 0.8; c.radial_segments = 14; c.rings = 1
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.55, 0.4, 0.18); mat.metallic = 0.85; mat.roughness = 0.35
	c.material = mat; mi.mesh = c; mi.position.y = -0.55; sino.add_child(mi)

var _sino_lado := 0.0
func _balancar_sino() -> void:
	if sino and sino.get_meta("tocando", false):
		var s := sin(Time.get_ticks_msec() / 1000.0 * 3.2)
		sino.rotation.x = s * 0.55
		if signf(s) != signf(_sino_lado) and absf(s) > 0.0: Audio.sfx("sino", Vector3.INF, -4.0, 0.0)   # badalada (Prompt 7.3)
		_sino_lado = s
	elif sino: sino.rotation.x = lerpf(sino.rotation.x, 0.0, 0.05)

# ------------------------------------------------------------------ PEÇAS
func _cena(caminho: String) -> PackedScene:
	if not _cenas.has(caminho): _cenas[caminho] = load(caminho)
	return _cenas[caminho]

## Coloca uma peça. colisao: "malha" (exata, prédios), "caixa" (contorno), "tronco" (árvore) ou "" (nenhuma).
func colocar(nome: String, pos: Vector3, rot_graus := 0.0, colisao := "malha", escala := 1.0, prop := false) -> Node3D:
	var caminho := (PROPS % [nome, nome]) if prop else (PECAS % nome)
	var n: Node3D = _cena(caminho).instantiate()
	n.position = pos; n.rotation.y = deg_to_rad(rot_graus); n.scale = Vector3.ONE * escala
	add_child(n)
	if not prop: Materiais.aplicar(n)
	if colisao != "":
		var corpo := StaticBody3D.new(); corpo.collision_layer = Camadas.MUNDO; corpo.collision_mask = 0
		n.add_child(corpo)
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var f := CollisionShape3D.new()
			if colisao == "malha":
				f.shape = m.mesh.create_trimesh_shape()
				f.transform = corpo.global_transform.affine_inverse() * m.global_transform
			elif colisao == "tronco":
				var c := CylinderShape3D.new(); c.radius = 0.4; c.height = 4.0; f.shape = c; f.position.y = 2.0
			else:
				var bb := m.get_aabb(); var bs := BoxShape3D.new(); bs.size = bb.size
				f.shape = bs; f.transform = corpo.global_transform.affine_inverse() * m.global_transform * Transform3D(Basis(), bb.get_center())
			corpo.add_child(f)
			if colisao == "tronco": break
	return n

func _construcoes() -> void:
	# lado esquerdo (frente virada para a rua = +X): casa grande com varanda, barraca da feira na frente
	colocar("casa_grande", Vector3(-8.2, 0, 12.0), 90)
	colocar("casa_media", Vector3(-7.5, 0, -2.5), 35)
	colocar("casa_pequena", Vector3(-9.5, 0, 26), 100)
	colocar("casa_media_b", Vector3(-13, 0, -12), 55)
	colocar("casa_pequena_b", Vector3(-18, 0, 3), 90)
	# lado direito (frente para -X): casa da taverna com a placa (beirando a câmera), casas ao fundo
	colocar("casa_media_b", Vector3(9.6, 0, 16.5), -90)
	colocar("casa_pequena_b", Vector3(11.5, 0, -3.5), -95)
	colocar("casa_media", Vector3(13.5, 0, -14.5), -60)
	colocar("casa_pequena", Vector3(18, 0, 6), -90)
	# fundo: igreja ao norte, virada para o sul (para a câmera)
	colocar("igreja", Vector3(2.0, 0, -21.5), 0)
	colocar("casa_pequena_b", Vector3(-8, 0, -31), 15)
	colocar("casa_grande", Vector3(-18, 0, -27), 35)
	colocar("casa_pequena", Vector3(14, 0, -30), -20)
	# praça
	colocar("poco", Vector3(3.8, 0, 10.5), 0)
	colocar("barraca", Vector3(-3.2, 0, 11.4), 125, "caixa")
	colocar("carroca", Vector3(-10.0, 0, 12.5), 185, "caixa")   # ao lado da casa da Dona Rosa (antes enfiada na porta dela)
	colocar("carroca", Vector3(-2.5, 0, -8.5), 80, "caixa")
	var placa := colocar("placa", Vector3(6.25, 4.7, 13.4), -90, "")
	placa.name = "PlacaTaverna"
	colocar("moinho", Vector3(34, altura_morro(34, -118) - 0.8, -118), -15, "")
	# cercas: frente da igreja, horta à direita e a da frente à direita (como na referência)
	for i in 4: colocar("cerca" if i % 2 == 0 else "cerca_b", Vector3(-7.4 + i * 2.6, 0, -11.6), randf_range(-3, 3), "caixa")
	for i in 4: colocar("cerca_b" if i % 2 == 0 else "cerca", Vector3(5.8 + i * 2.6, 0, -11.4), randf_range(-3, 3), "caixa")
	for i in 3: colocar("cerca", Vector3(7.4, 0, 8.0 - i * 2.6), 90 + randf_range(-4, 4), "caixa")
	for i in 3: colocar("cerca_b", Vector3(3.4 + i * 2.45, 0, 17.2 - i * 0.9), 20 + randf_range(-4, 4), "caixa")

func _props() -> void:
	# barris, caixotes, cestos e baldes como na referência (perto da barraca, do poço e das casas)
	var lista := [
		["wine_barrel_01", Vector3(-2.6, 0, 16.6), 0], ["wine_barrel_01", Vector3(-3.0, 0, 18.0), 40], ["wine_barrel_01", Vector3(-4.2, 0, 13.2), 10],
		["wooden_crate_01", Vector3(-3.0, 0, 8.4), 15], ["wooden_crate_02", Vector3(-2.5, 0, 13.4), -10], ["wooden_crate_01", Vector3(-3.6, 0.0, 13.9), 30],
		["wicker_basket_01", Vector3(-3.0, 0.9, 10.4), 0], ["wicker_basket_01", Vector3(-3.0, 0.9, 11.8), 40],
		["wooden_bucket_01", Vector3(2.4, 0, 12.0), 0], ["wine_barrel_01", Vector3(1.7, 0, 10.0), 0], ["wine_barrel_01", Vector3(2.2, 0, 9.0), 70],
		["wooden_bucket_01", Vector3(3.8, 1.0, 9.7), 0], ["wooden_crate_02", Vector3(6.0, 0, 9.5), 5], ["wine_barrel_01", Vector3(6.3, 0, 20.4), 0],
		["wooden_ladder", Vector3(-4.9, 0, 6.6), 90], ["tree_stump_01", Vector3(-15, 0, 24), 0], ["wooden_stool_01", Vector3(-2.9, 0, 7.3), 0],
		["round_wooden_table_01", Vector3(5.6, 0, 22.5), 0], ["wooden_stool_01", Vector3(4.8, 0, 21.8), 50],
		["wooden_lantern_01", Vector3(-3.0, 0.9, 9.7), 0], ["stone_fire_pit", Vector3(16, 0, -6), 0],
	]
	for item in lista:
		colocar(item[0], item[1], item[2], "caixa" if item[1].y < 0.1 else "", 1.0, true)
	for pos in [Vector3(-13, 0, 18), Vector3(8, 0, -10), Vector3(-1.5, 0, -13.5), Vector3(-6.5, 0, -13.0), Vector3(16, 0, 9), Vector3(5.6, 0, 12.4), Vector3(0.5, 0, -14.0)]:
		colocar("shrub_03", pos, randf() * 360, "", randf_range(1.0, 1.6), true)

func _arvores() -> void:
	# árvores grandes perto das casas (a da esquerda emoldura a cena, como na referência)
	for d in [["arvore_c", Vector3(-12.5, 0, 17.5)], ["arvore", Vector3(-6, 0, -26)], ["arvore_b", Vector3(10, 0, -24)],
			["arvore", Vector3(-15, 0, -6)], ["arvore_b", Vector3(19, 0, -4)], ["arvore_c", Vector3(22, 0, 18)], ["arvore", Vector3(-22, 0, 26)],
			["arvore_b", Vector3(18, 0, -22)], ["arvore_c", Vector3(-12, 0, -36)], ["arvore_b", Vector3(-24, 0, -18)], ["arvore", Vector3(5, 0, -32)]]:
		colocar(d[0], d[1], randf() * 360, "tronco", randf_range(0.9, 1.25))
	# mata nos morros: MultiMesh (poucas chamadas de desenho para muitas árvores)
	var malha: Mesh = null
	var n0: Node3D = _cena(PECAS % "arvore_b").instantiate()
	Materiais.aplicar(n0)
	malha = (n0.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	n0.free()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = malha
	var pos: Array = []
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	while pos.size() < 380:
		var a := rng.randf_range(-PI, PI); var r := rng.randf_range(44, 120)
		var p := Vector3(sin(a) * r, 0, cos(a) * r - 20)
		if p.z > 30 and abs(p.x) < 40: continue   # deixa livre a estrada do sul
		if Vector2(p.x - CAMPO_TREINO.x, p.z - CAMPO_TREINO.z).length() < CAMPO_RAIO + 3.0: continue   # campo de treino livre
		p.y = altura_morro(p.x, p.z) - 0.3
		pos.append(p)
	mm.instance_count = pos.size()
	for i in pos.size():
		var s := rng.randf_range(1.2, 2.2)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), pos[i]))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.name = "MataDosMorros"; add_child(mmi)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ------------------------------------------------------------------ CHÃO E MORROS
func _chao() -> void:
	chao = MeshInstance3D.new(); chao.name = "Chao"
	var pm := PlaneMesh.new(); pm.size = Vector2(110, 120); chao.mesh = pm; chao.position = Vector3(0, 0, -4)
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/chao_vilarejo.gdshader")
	var t := func(id, k): return load("res://assets/texturas/%s/%s_%s.jpg" % [id, id, k])
	sm.set_shader_parameter("pedra_cor", t.call("cobblestone_floor_08", "diff")); sm.set_shader_parameter("pedra_nor", t.call("cobblestone_floor_08", "nor"))
	sm.set_shader_parameter("pedra_arm", t.call("cobblestone_floor_08", "arm"))
	sm.set_shader_parameter("lama_cor", t.call("brown_mud", "diff")); sm.set_shader_parameter("lama_nor", t.call("brown_mud", "nor"))
	sm.set_shader_parameter("grama_cor", t.call("leafy_grass", "diff")); sm.set_shader_parameter("grama_nor", t.call("leafy_grass", "nor"))
	var ruido := NoiseTexture2D.new(); ruido.width = 256; ruido.height = 256; ruido.seamless = true
	var fn := FastNoiseLite.new(); fn.frequency = 0.012; fn.fractal_octaves = 3; ruido.noise = fn
	sm.set_shader_parameter("ruido", ruido)
	sm.set_shader_parameter("centro", Vector2(0, 0)); sm.set_shader_parameter("meio_tamanho", Vector2(15, 26))
	chao.material_override = sm
	add_child(chao)
	var corpo := StaticBody3D.new(); corpo.collision_layer = Camadas.MUNDO
	var f := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(110, 1, 120); f.shape = b; f.position = Vector3(0, -0.5, -4)
	corpo.add_child(f); add_child(corpo)

## Altura dos morros em volta (0 dentro do vilarejo). O morro do moinho fica ao nordeste.
func altura_morro(x: float, z: float) -> float:
	var d := Vector2(x, (z + 6.0) * 0.85).length()
	var base := smoothstep(44.0, 100.0, d) * 26.0
	var moinho := 14.0 * exp(-(Vector2(x - 34, z + 118).length_squared()) / 1100.0)
	var ondas := (sin(x * 0.045) * cos(z * 0.038) + sin(x * 0.11 + 1.3) * 0.4) * 5.0 * smoothstep(42.0, 80.0, d)
	return base + moinho + ondas

func _morros() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72; var tam := 320.0
	for i in n:
		for j in n:
			var q := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			for v in q:
				var x: float = -tam / 2 + tam * v.x / n; var z: float = -tam / 2 + tam * v.y / n - 20.0
				st.set_uv(Vector2(x, z) * 0.12)
				st.add_vertex(Vector3(x, altura_morro(x, z) - 0.05, z))
	st.generate_normals()
	var malha := st.commit()
	var m := MeshInstance3D.new(); m.name = "Morros"; m.mesh = malha
	var mat := ORMMaterial3D.new()
	mat.albedo_texture = load("res://assets/texturas/leafy_grass/leafy_grass_diff.jpg")
	mat.normal_enabled = true; mat.normal_texture = load("res://assets/texturas/leafy_grass/leafy_grass_nor.jpg")
	mat.albedo_color = Color(0.55, 0.72, 0.38)
	mat.roughness = 1.0
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

## Tufos de capim no pé das paredes, cercas e nas bordas da rua (um MultiMesh = uma chamada de desenho).
func _capim() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:   # três planos cruzados
		var a := k * PI / 3.0; var d := Vector3(cos(a), 0, sin(a)) * 0.45
		var v := [-d, d, d + Vector3(0, 0.7, 0), -d + Vector3(0, 0.7, 0)]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP); st.set_uv(uv[i]); st.add_vertex(v[i])
	var malha := st.commit()
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://assets/texturas/capim/capim.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.5; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.62, 0.62, 0.46); malha.surface_set_material(0, m)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = malha
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	var pts: Array = []
	# perto das construções e cercas (procura por pontos com algo sólido por perto) e nas bordas
	var espaco := get_world_3d().direct_space_state
	var tentativas := 0
	while pts.size() < 900 and tentativas < 9000:
		tentativas += 1
		var p := Vector3(rng.randf_range(-24, 24), 0, rng.randf_range(-36, 32))
		var perto := false
		var q := PhysicsShapeQueryParameters3D.new(); var esf := SphereShape3D.new(); esf.radius = 1.2
		q.shape = esf; q.transform = Transform3D(Basis(), p + Vector3(0, 0.6, 0)); q.collision_mask = Camadas.MUNDO
		perto = not espaco.intersect_shape(q, 1).is_empty()
		var borda: bool = absf(p.x) > 14.0 or p.z < -30.0
		if not (perto or (borda and rng.randf() < 0.35)): continue
		if absf(p.x) < 2.5 and p.z > -10.0: continue   # meio da rua livre
		pts.append(p)
	mm.instance_count = pts.size()
	for i in pts.size():
		var s := rng.randf_range(0.35, 0.8)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.3), s)), pts[i]))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.name = "Capim"; mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

## Fumaça leve saindo de uma chaminé (partículas baratas, sem sombra).
func _fumaca(pos: Vector3) -> void:
	var p := GPUParticles3D.new(); p.position = pos; p.amount = int(14 * Settings.particle_scale()) + 4; p.lifetime = 6.0
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 14, 8))
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(0.3, 1, 0.1); pm.spread = 12.0
	pm.initial_velocity_min = 0.6; pm.initial_velocity_max = 1.0; pm.gravity = Vector3(0.25, 0.12, 0)
	pm.scale_min = 0.8; pm.scale_max = 1.4
	var curva := CurveTexture.new(); var c := Curve.new(); c.add_point(Vector2(0, 0.4)); c.add_point(Vector2(1, 2.6)); curva.curve = c
	pm.scale_curve = curva
	var g := Gradient.new(); g.set_color(0, Color(0.8, 0.78, 0.76, 0.7)); g.set_color(1, Color(0.9, 0.9, 0.9, 0.0))
	var gt := GradientTexture1D.new(); gt.gradient = g; pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(1.2, 1.2)
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var tx := GradientTexture2D.new(); tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5)
	tx.gradient = Gradient.new(); tx.gradient.set_color(0, Color(1, 1, 1, 1)); tx.gradient.set_color(1, Color(1, 1, 1, 0))
	m.albedo_texture = tx; q.material = m; _fumacas.append(m)
	p.draw_pass_1 = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.preprocess = 6.0
	add_child(p)

func _limites_invisiveis() -> void:
	var corpo := StaticBody3D.new(); corpo.collision_layer = Camadas.MUNDO; corpo.name = "Limites"; add_child(corpo)
	var r := limites
	for par in [[Vector3(r.position.x - 0.5, 3, r.get_center().y), Vector3(1, 6, r.size.y)], [Vector3(r.end.x + 0.5, 3, r.get_center().y), Vector3(1, 6, r.size.y)],
			[Vector3(r.get_center().x, 3, r.position.y - 0.5), Vector3(r.size.x, 6, 1)], [Vector3(r.get_center().x, 3, r.end.y + 0.5), Vector3(r.size.x, 6, 1)]]:
		var f := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = par[1]; f.shape = b; f.position = par[0]; corpo.add_child(f)

# ------------------------------------------------------------------ CLIMA (2.4 acrescenta entardecer, noite e maldição)
func _ambiente() -> void:
	ambiente = WorldEnvironment.new(); ambiente.environment = Environment.new(); add_child(ambiente)
	sol = DirectionalLight3D.new(); sol.name = "Sol"; sol.shadow_enabled = true
	sol.directional_shadow_max_distance = Settings.sombra_dist(60.0); sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sol)

## Climas por visita (Prompt 2.4): dia (1ª visita, como a referência) → entardecer (volta da floresta, primeira
## neblina) → noite (volta da cabana) → maldição (neblina verde) → amanhecer (final: o sol volta).
## Luz baixa e neblina escondem a distância (barato no Iris Xe); à noite poucas luzes, sem sombra, e janelas acesas.
const CLIMAS := {
	"dia": {"ceu": "kloofendal_48d_partly_cloudy_puresky", "ceu_luz": 1.0, "amb": 0.45, "exp": 0.92,
		"sol_rot": Vector3(-34, 38, 0), "sol_cor": Color(1.0, 0.84, 0.62), "sol": 2.1,
		"nevoa_cor": Color(0.72, 0.74, 0.78), "nevoa": 0.0015, "nevoa_alt": 0.0, "nevoa_ceu": 0.0,
		"sat": 1.12, "contraste": 1.1, "janela": 0.0, "luzes": 0.0, "fumaca": Color(1, 1, 1)},
	"entardecer": {"ceu": "qwantani_dusk_2_puresky", "ceu_luz": 0.75, "amb": 0.22, "exp": 0.98,
		"sol_rot": Vector3(-11, 28, 0), "sol_cor": Color(1.0, 0.63, 0.38), "sol": 2.2,
		"nevoa_cor": Color(0.68, 0.48, 0.32), "nevoa": 0.0035, "nevoa_alt": 0.05, "nevoa_ceu": 0.08,
		"sat": 1.03, "contraste": 1.14, "janela": 0.8, "luzes": 0.5, "fumaca": Color(0.85, 0.66, 0.52)},
	"noite": {"ceu": "qwantani_night_puresky", "ceu_luz": 0.32, "amb": 0.0, "amb_cor": Color(0.1, 0.13, 0.22), "exp": 1.15,
		"sol_rot": Vector3(-38, -140, 0), "sol_cor": Color(0.55, 0.66, 1.0), "sol": 0.32,
		"nevoa_cor": Color(0.05, 0.07, 0.12), "nevoa": 0.012, "nevoa_alt": 0.03, "nevoa_ceu": 0.15,
		"sat": 0.85, "contraste": 1.15, "janela": 2.6, "luzes": 1.0, "fumaca": Color(0.2, 0.21, 0.25)},
	"maldicao": {"ceu": "qwantani_night_puresky", "ceu_luz": 0.22, "amb": 0.0, "amb_cor": Color(0.07, 0.14, 0.09), "exp": 1.15,
		"sol_rot": Vector3(-30, -150, 0), "sol_cor": Color(0.55, 0.95, 0.62), "sol": 0.28,
		"nevoa_cor": Color(0.13, 0.26, 0.15), "nevoa": 0.022, "nevoa_alt": 0.25, "nevoa_ceu": 0.75,
		"sat": 0.7, "contraste": 1.22, "janela": 1.3, "luzes": 0.7, "fumaca": Color(0.18, 0.3, 0.2)},
	"amanhecer": {"ceu": "kloofendal_48d_partly_cloudy_puresky", "ceu_luz": 0.85, "amb": 0.38, "exp": 0.96,
		"sol_rot": Vector3(-13, 18, 0), "sol_cor": Color(1.0, 0.74, 0.55), "sol": 2.2,
		"nevoa_cor": Color(0.95, 0.82, 0.7), "nevoa": 0.004, "nevoa_alt": 0.09, "nevoa_ceu": 0.1,
		"sat": 1.1, "contraste": 1.06, "janela": 0.0, "luzes": 0.0, "fumaca": Color(1, 0.95, 0.9)},
}
## Quem fica na rua à noite (os outros estão em casa) e quem some (Ana desaparece na volta da floresta).
const NOITE_NA_RUA := ["cavaleiro_8", "cavaleiro", "GUERREIRO_2", "cavaleiro_r", "guarda", "npc_monge", "npc_13", "viking",
	"guerreiro_bonito", "guerreiro_5", "sparta", "npc_2", "npc_10"]
## Luzes da noite: [posição, cor, alcance] — placa da taverna, lampião da barraca, porta da igreja, forja do ferreiro.
const LUZES_NOITE := [[Vector3(6.4, 2.7, 14.6), Color(1.0, 0.62, 0.3), 8.0], [Vector3(-3.0, 1.35, 9.7), Color(1.0, 0.7, 0.35), 6.0],
	[Vector3(2.0, 3.0, -13.4), Color(1.0, 0.66, 0.36), 6.5], [Vector3(16.0, 0.9, -6.0), Color(1.0, 0.45, 0.18), 7.0]]
var _luzes: Array = []
var _fumacas: Array = []

func aplicar_clima(nome: String) -> void:
	if not CLIMAS.has(nome): nome = "dia"
	clima = nome
	var c: Dictionary = CLIMAS[nome]
	var e := ambiente.environment
	var ceu := Sky.new(); var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/ceus/%s.hdr" % c.ceu); pm.energy_multiplier = c.ceu_luz; ceu.sky_material = pm
	e.background_mode = Environment.BG_SKY; e.sky = ceu
	if c.has("amb_cor"):
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = c.amb_cor; e.ambient_light_energy = 1.0
	else:
		e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = c.amb
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = c.exp; e.tonemap_white = 6.0
	e.fog_enabled = true; e.fog_light_color = c.nevoa_cor; e.fog_density = c.nevoa
	e.fog_aerial_perspective = 0.6 if nome == "dia" else 0.2; e.fog_sky_affect = c.nevoa_ceu
	e.fog_height = 1.2; e.fog_height_density = c.nevoa_alt   # neblina baixa, junto ao chão
	e.adjustment_enabled = true; e.adjustment_saturation = c.sat; e.adjustment_contrast = c.contraste
	sol.rotation_degrees = c.sol_rot; sol.light_color = c.sol_cor; sol.light_energy = c.sol
	# janelas acesas
	var vidro := Materiais.pegar("Vidro") as StandardMaterial3D
	vidro.emission_enabled = c.janela > 0.0; vidro.emission = Color(1.0, 0.62, 0.28); vidro.emission_energy_multiplier = c.janela
	# luzes da noite (sem sombra)
	if _luzes.is_empty():
		for l in LUZES_NOITE:
			var o := OmniLight3D.new(); o.position = l[0]; o.light_color = l[1]; o.omni_range = l[2]
			o.shadow_enabled = false; o.omni_attenuation = 1.4; add_child(o); _luzes.append(o)
	for o in _luzes: o.visible = c.luzes > 0.0; o.light_energy = 2.2 * c.luzes; o.set_meta("base", 2.2 * c.luzes)
	for m in _fumacas: (m as StandardMaterial3D).albedo_color = c.fumaca
	# moradores: à noite só alguns na rua; Ana some depois da 1ª volta
	for id in moradores:
		var mo: Morador = moradores[id]
		var fora := true
		if nome in ["noite", "maldicao"]: fora = id in NOITE_NA_RUA
		if id == "npc_3": fora = nome in ["dia", "amanhecer"] or Missoes.de("cabana") == "concluida"   # salva na cabana
		mo.visible = fora; mo.process_mode = Node.PROCESS_MODE_INHERIT if fora else Node.PROCESS_MODE_DISABLED
		if fora: mo.add_to_group("interagiveis")
		elif mo.is_in_group("interagiveis"): mo.remove_from_group("interagiveis")

# ------------------------------------------------------------------ MORADORES, CONVERSAS E MISSÕES (Prompt 2.2)
func _moradores() -> void:
	if Missoes.estado.is_empty(): Missoes.reiniciar()
	for d in MoradoresData.LISTA:
		var m := Morador.new(d); m.heroi = heroi; add_child(m); moradores[d.id] = m
	for d in MoradoresData.LISTA:
		if d.has("junto"):
			var m: Morador = moradores[d.id]; m.par = moradores[d.junto]
			m.global_position = m.par.global_position + Vector3(-0.85, 0, 0)

## Quadro de avisos: dois postes, tábuas e papéis pregados. Interagir abre a lista de missões.
func _quadro_avisos(pos: Vector3, rot: float) -> void:
	quadro = StaticBody3D.new(); quadro.name = "QuadroAvisos"; quadro.collision_layer = Camadas.MUNDO
	quadro.set_meta("titulo", "Ler o quadro de avisos"); quadro.add_to_group("interagiveis")
	add_child(quadro); quadro.position = pos; quadro.rotation_degrees.y = rot
	var st := SurfaceTool.new()
	var pecas := [[Vector3(-0.85, 1.05, 0), Vector3(0.12, 2.1, 0.12), "Madeira"], [Vector3(0.85, 1.05, 0), Vector3(0.12, 2.1, 0.12), "Madeira"],
		[Vector3(0, 1.45, 0.02), Vector3(1.6, 1.0, 0.05), "Tabua"], [Vector3(0, 2.08, 0.05), Vector3(2.0, 0.08, 0.32), "Madeira"],
		[Vector3(0, 0.92, 0.04), Vector3(1.7, 0.07, 0.08), "Madeira"]]
	var papel := StandardMaterial3D.new(); papel.albedo_color = Color(0.86, 0.8, 0.64); papel.roughness = 0.95
	var mi := MeshInstance3D.new(); quadro.add_child(mi)
	var malha := ArrayMesh.new()
	for mat in ["Madeira", "Tabua"]:
		var b := BoxMesh.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pc in pecas:
			if pc[2] != mat: continue
			b.size = pc[1]; st.append_from(b, 0, Transform3D(Basis(), pc[0]))
		st.set_material(Materiais.pegar(mat)); st.commit(malha)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [[Vector3(-0.45, 1.62, 0.06), 4.0], [Vector3(0.1, 1.55, 0.06), -3.0], [Vector3(0.52, 1.66, 0.06), 6.0], [Vector3(-0.2, 1.2, 0.06), -5.0], [Vector3(0.45, 1.2, 0.06), 2.0]]:
		var q := BoxMesh.new(); q.size = Vector3(0.36, 0.44, 0.01)
		st.append_from(q, 0, Transform3D(Basis(Vector3.BACK, deg_to_rad(f[1])), f[0]))
	st.set_material(papel); st.commit(malha)
	mi.mesh = malha
	var forma := CollisionShape3D.new(); var cx := BoxShape3D.new(); cx.size = Vector3(2.0, 2.1, 0.35)
	forma.shape = cx; forma.position.y = 1.05; quadro.add_child(forma)

## Campo de treino (Prompt 2.3): cerca em roda com entrada a oeste, caixotes, e os dois saqueadores presos.
## Com a missão "treino" ativa, entrar na roda solta os dois: vencer (eles se rendem) conclui a missão.
func _campo_treino() -> void:
	var n := 14
	for i in n:
		var a := i * TAU / n
		if absf(wrapf(rad_to_deg(a) - 180.0, -180.0, 180.0)) < 20.0: continue   # entrada (oeste)
		var pos := CAMPO_TREINO + Vector3(cos(a), 0, sin(a)) * CAMPO_RAIO
		colocar("cerca" if i % 2 == 0 else "cerca_b", pos, -(rad_to_deg(a) + 90.0), "caixa")
	for item in [["wooden_crate_01", Vector3(4.2, 0, -2.6), 20], ["wooden_crate_02", Vector3(4.6, 0, -1.6), -15],
			["wine_barrel_01", Vector3(3.8, 0, 3.0), 0], ["wooden_stool_01", Vector3(-3.6, 0, 3.8), 30]]:
		colocar(item[0], CAMPO_TREINO + item[1], item[2], "caixa", 1.0, true)
	for d in [["bandido", "Saqueador Brutus", Vector3(1.8, 0, -1.2)], ["bandida", "Saqueadora Vespa", Vector3(2.2, 0, 1.4)]]:
		var s := Saqueador.new(d[0], d[1]); s.heroi = heroi
		s.casa = CAMPO_TREINO + d[2]; s.casa_yaw = deg_to_rad(-90)   # olhando para a entrada
		add_child(s); saqueadores.append(s)
		s.rendeu.connect(_saqueador_rendeu)

## Placa da trilha para a floresta (ao norte, depois da igreja).
func _placa_trilha(pos: Vector3, titulo := "Trilha da floresta", rot := 160.0) -> StaticBody3D:
	var c := StaticBody3D.new(); c.name = "PlacaTrilha"; c.collision_layer = Camadas.MUNDO
	c.set_meta("titulo", titulo); c.add_to_group("interagiveis")
	add_child(c); c.position = pos; c.rotation_degrees.y = rot
	var st := SurfaceTool.new(); var malha := ArrayMesh.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pc in [[Vector3(0, 1.0, 0), Vector3(0.14, 2.0, 0.14)], [Vector3(0.4, 1.65, 0.08), Vector3(1.2, 0.32, 0.05)]]:
		var b := BoxMesh.new(); b.size = pc[1]; st.append_from(b, 0, Transform3D(Basis(Vector3.BACK, deg_to_rad(8)), pc[0]))
	st.set_material(Materiais.pegar("Madeira")); st.commit(malha)
	var mi := MeshInstance3D.new(); mi.mesh = malha; c.add_child(mi)
	var f := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(0.3, 2.0, 0.3); f.shape = bx; f.position.y = 1.0; c.add_child(f)
	return c

func _checar_treino() -> void:
	if luta_treino or Missoes.de("treino") != "ativa" or heroi.morto: return
	var d := heroi.global_position - CAMPO_TREINO; d.y = 0
	if d.length() < CAMPO_RAIO - 1.0:
		luta_treino = true
		for s in saqueadores: s.lutar()
		Events.toast.emit("Os saqueadores foram soltos! Vença sem matar.", "aviso")

func _saqueador_rendeu() -> void:
	for s in saqueadores:
		if s.estado != "rendido": return
	luta_treino = false
	Missoes.concluir("treino")

func _reiniciar_treino() -> void:
	if Missoes.de("treino") != "ativa": return
	luta_treino = false
	for s in saqueadores: s.reiniciar()

func _titulo(no: Node3D) -> String:
	return (no as Morador).titulo_interacao() if no is Morador else String(no.get_meta("titulo", ""))

func _physics_process(_dt: float) -> void:
	if conversa == null or heroi == null: return
	hud.visible = not (conversa.caixa.visible or conversa.quadro.visible) and hud.get_meta("mostrar", true)
	_checar_treino()
	if conversa.ocupada() or heroi.morto or Cinematica.ativa != null: _perto = null; conversa.mostrar_dica(""); return
	var melhor: Node3D = null; var md := 2.4
	for n in get_tree().get_nodes_in_group("interagiveis"):
		var d := (n as Node3D).global_position.distance_to(heroi.global_position)
		if n.has_meta("porta") or (dentro and n == dentro.saida): d -= 0.9   # portas têm preferência sobre quem passa perto
		if d < md: md = d; melhor = n
	_perto = melhor
	conversa.mostrar_dica(_titulo(melhor) if melhor else "")
	if melhor and Input.is_action_just_pressed("interact"): interagir(melhor)

func interagir(no: Node3D) -> void:
	if no.has_meta("porta"): entrar(String(no.get_meta("porta"))); return
	if dentro and no == dentro.saida: sair(); return
	if no == quadro: conversa.abrir_quadro(); return
	if no == bau: bau.abrir(heroi); return
	if no == placa_trilha:
		if Missoes.de("floresta") in ["ativa", "concluida"]:
			var main := get_parent()
			if main and main.has_method("iniciar_floresta"): main.iniciar_floresta.call_deferred(heroi.nome_heroi)
		else:
			conversa.falar("Placa", ["\"Floresta — não entre depois do anoitecer.\"", "Melhor falar com o Irmão Bento antes de seguir por aqui."])
		return
	if no == placa_cabana:
		if Missoes.de("cabana") in ["ativa", "concluida"]:
			var main := get_parent()
			if main and main.has_method("iniciar_cabana"): main.iniciar_cabana.call_deferred(heroi.nome_heroi)
		else:
			conversa.falar("Placa", ["\"Cabana — pelo pântano.\" Alguém riscou embaixo: NÃO VÁ.", "Sem um motivo, melhor não seguir por aqui."])
		return
	if no == placa_deserto:
		if Missoes.de("piramide") in ["ativa", "concluida"]:
			var main := get_parent()
			if main and main.has_method("iniciar_piramide"): main.iniciar_piramide.call_deferred(heroi.nome_heroi)
		else:
			conversa.falar("Placa", ["\"Deserto — três dias de caminhada.\" Embaixo, um desenho de uma pirâmide.", "Sir Aurélio, o líder da expedição, sabe o caminho. Fale com ele antes."])
		return
	var m := no as Morador
	if m == null: return
	var missao: String = m.dados.get("missao", "")
	var est := Missoes.de(missao) if missao != "" else ""
	if est == "disponivel": conversa.falar(m.nome, m.falas(clima), func(): Missoes.aceitar(missao))
	elif est == "ativa": conversa.falar(m.nome, m.dados.get("fala_missao", m.falas(clima)))
	else: conversa.falar(m.nome, m.falas(clima))

func _process(_dt: float) -> void:
	_balancar_sino()
	_atualizar_barra()
	# placa da taverna balançando de leve
	var placa := get_node_or_null("PlacaTaverna")
	if placa: placa.rotation.z = sin(Time.get_ticks_msec() * 0.0012) * 0.03
	var tm := Time.get_ticks_msec() * 0.001
	for i in _luzes.size():   # chama tremendo de leve
		var o: OmniLight3D = _luzes[i]
		if o.visible: o.light_energy = float(o.get_meta("base", 0.0)) * (0.9 + 0.1 * sin(tm * (7.0 + i * 1.7)) * sin(tm * (3.1 + i)))
