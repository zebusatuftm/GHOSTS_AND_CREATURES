extends Node
## Áudio: canais (Música, Efeitos, Vozes, Ambiente) com volume próprio, música com troca suave e música mais baixa
## durante as falas (lição do ENERGIA ZERO). Os sons e músicas entram no Bloco 7.
const BUSES := ["Music", "SFX", "Voice", "Ambiente"]
const DUCK_FALA := -11.0
var _music: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _duck := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	_music = AudioStreamPlayer.new(); _music.bus = "Music"; add_child(_music)
	_voice = AudioStreamPlayer.new(); _voice.bus = "Voice"; add_child(_voice)
	apply_volumes()
	Events.toast.connect(_ao_aviso)
	_amb = AudioStreamPlayer.new(); _amb.bus = "Ambiente"; add_child(_amb)
	get_tree().node_added.connect(_no_novo)

func _db(v: float) -> float:
	return linear_to_db(maxf(v, 0.0001))

func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(0, _db(Settings.master))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), _db(Settings.music) + _duck)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), _db(Settings.sfx))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), _db(Settings.voice))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambiente"), _db(Settings.ambient))

func _process(dt: float) -> void:
	_tocar_soltos(dt)
	var alvo := DUCK_FALA if _voice.playing else 0.0
	if not is_equal_approx(_duck, alvo):
		_duck = move_toward(_duck, alvo, dt * 30.0); apply_volumes()

## Música com entrada suave (`fade` segundos). Repete sozinha (loop). Se já está tocando a mesma, não recomeça.
func play_music(stream: AudioStream, fade := 1.5) -> void:
	if stream == null: return
	if _music.stream == stream and _music.playing:
		_fade_para(0.0, fade); return
	if "loop" in stream: stream.set("loop", true)
	_music.stream = stream; _music.volume_db = -40.0; _music.play()
	_fade_para(0.0, fade)

## Para a música devagar.
func stop_music(fade := 1.5) -> void:
	if not _music.playing: return
	var tw := _fade_para(-40.0, fade)
	tw.tween_callback(_music.stop)

func tocando_musica() -> AudioStream: return _music.stream if _music.playing else null

var _tw_musica: Tween
func _fade_para(db: float, t: float) -> Tween:
	if _tw_musica and _tw_musica.is_valid(): _tw_musica.kill()
	_tw_musica = create_tween(); _tw_musica.tween_property(_music, "volume_db", db, maxf(0.01, t))
	return _tw_musica

## Música do menu principal e da cena final (enviada pelo autor do jogo).
const MUSICA_TEMA := "res://assets/audio/musica/the_room_that_isnt_there.mp3"
func tocar_tema(fade := 1.5) -> void: play_music(load(MUSICA_TEMA), fade)

func play_voice(stream: AudioStream) -> void:
	if stream: _voice.stream = stream; _voice.play()

# ------------------------------------------------------------------ SONS, AMBIENTE E MÚSICA DAS FASES (Prompt 7.3)
## Gerados por síntese pelo projeto (tools/audio/gerar_sons.py). Efeitos com variações: nome_0, nome_1...
var _amb: AudioStreamPlayer
var _sons := {}            # nome -> Array de AudioStream (variações)
var _tocando: Array = []   # efeitos 3D ativos (limite para não embolar)
var musica_fase := ""      # música da fase (volta depois da luta com chefe)
var _em_luta := false
const MAX_SONS := 14

func _sons_de(nome: String) -> Array:
	if not _sons.has(nome):
		var l: Array = []
		var unico := "res://assets/audio/sfx/%s.ogg" % nome
		if ResourceLoader.exists(unico): l.append(load(unico))
		var k := 0
		while ResourceLoader.exists("res://assets/audio/sfx/%s_%d.ogg" % [nome, k]):
			l.append(load("res://assets/audio/sfx/%s_%d.ogg" % [nome, k])); k += 1
		_sons[nome] = l
	return _sons[nome]

## Toca um efeito. Com `pos`, o som vem daquele ponto do mundo (mais baixo de longe); sem, toca "na cabeça".
func sfx(nome: String, pos := Vector3.INF, volume_db := 0.0, variar := 0.08) -> void:
	var l := _sons_de(nome)
	if l.is_empty(): return
	var st: AudioStream = l[randi() % l.size()]
	_tocando = _tocando.filter(func(p): return is_instance_valid(p))
	if _tocando.size() >= MAX_SONS: return
	var p: Node
	if pos == Vector3.INF or get_tree().current_scene == null:
		var p2 := AudioStreamPlayer.new(); p2.stream = st; p2.volume_db = volume_db - 4.0
		p2.pitch_scale = 1.0 + randf_range(-variar, variar); p2.bus = "SFX"; p = p2
		add_child(p2); p2.play()
	else:
		var p3 := AudioStreamPlayer3D.new(); p3.stream = st; p3.volume_db = volume_db; p3.unit_size = 6.0
		p3.max_distance = 45.0; p3.pitch_scale = 1.0 + randf_range(-variar, variar); p3.bus = "SFX"; p = p3
		get_tree().current_scene.add_child(p3); p3.global_position = pos; p3.play()
	_tocando.append(p)
	p.finished.connect(p.queue_free)

func tocar_ambiente(nome: String, fade := 2.0) -> void:
	var caminho := "res://assets/audio/ambiente/%s.ogg" % nome
	if not ResourceLoader.exists(caminho): parar_ambiente(fade); return
	var st: AudioStream = load(caminho)
	if _amb.stream == st and _amb.playing: return
	if "loop" in st: st.set("loop", true)
	_amb.stream = st; _amb.volume_db = -40.0; _amb.play()
	create_tween().tween_property(_amb, "volume_db", 0.0, fade)

func parar_ambiente(fade := 1.5) -> void:
	_soltos = []
	if not _amb.playing: return
	var tw := create_tween(); tw.tween_property(_amb, "volume_db", -40.0, fade); tw.tween_callback(_amb.stop)

## Sons soltos do lugar (sussurros, gritos, corvos...): de tempos em tempos um deles toca de uma direção
## aleatória em volta da câmera. Cada item: [nome, distância mínima, distância máxima, volume_db].
var _soltos: Array = []
var _solto_t := 8.0
var _solto_int := Vector2(10, 22)
func sons_soltos(lista: Array, de := 10.0, ate := 22.0) -> void:
	_soltos = lista; _solto_int = Vector2(de, ate); _solto_t = randf_range(4.0, de)

func _tocar_soltos(dt: float) -> void:
	if _soltos.is_empty() or get_tree().paused: return
	_solto_t -= dt
	if _solto_t > 0.0: return
	_solto_t = randf_range(_solto_int.x, _solto_int.y)
	var cam := get_viewport().get_camera_3d()
	if cam == null or _voice.playing or Cinematica.ativa != null: return
	var s: Array = _soltos[randi() % _soltos.size()]
	var ang := randf() * TAU
	var pos := cam.global_position + Vector3(cos(ang), 0.0, sin(ang)) * randf_range(s[1], s[2]) + Vector3(0, randf_range(0.0, 2.0), 0)
	sfx(s[0], pos, s[3], 0.05)

## Música e ambiente de uma fase (vazio = silêncio).
func trilha(musica: String, ambiente: String, soltos := []) -> void:
	sons_soltos(soltos)
	musica_fase = musica; _em_luta = false
	if musica == "": stop_music(2.0)
	else: play_music(load("res://assets/audio/musica/%s.ogg" % musica), 2.5)
	if ambiente == "": parar_ambiente()
	else: tocar_ambiente(ambiente)

## Luta com chefe: troca para a música de luta e volta para a da fase quando acaba.
func modo_luta(ligado: bool) -> void:
	if ligado == _em_luta: return
	_em_luta = ligado
	if ligado: play_music(load("res://assets/audio/musica/chefe.ogg"), 1.0)
	elif musica_fase != "": play_music(load("res://assets/audio/musica/%s.ogg" % musica_fase), 3.0)
	else: stop_music(2.0)

func _no_novo(n: Node) -> void:
	if n is BaseButton: (n as BaseButton).pressed.connect(func(): sfx("ui_clique"))

# ------------------------------------------------------------------ DUBLAGEM (Prompt 7.2)
## Falas dubladas com o Kokoro (tools/vozes/gerar_vozes.py): o arquivo é o md5 do texto mostrado na tela.
const PASTA_VOZES := "res://assets/audio/vozes/%s.ogg"

## Toca a fala do texto (se houver gravação). Devolve a duração em segundos (0 se não tem voz).
func falar(texto: String) -> float:
	var caminho := PASTA_VOZES % texto.md5_text()
	if not ResourceLoader.exists(caminho): parar_voz(); return 0.0
	var st: AudioStream = load(caminho)
	play_voice(st)
	return st.get_length()

func parar_voz() -> void:
	if _voice.playing: _voice.stop()

func falando() -> bool: return _voice.playing

func _ao_aviso(texto: String, _tipo: String) -> void:
	if texto.begins_with("Lira: "): falar(texto)   # avisos falados da fada
	elif _tipo == "missao": sfx("missao")
