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

func _db(v: float) -> float:
	return linear_to_db(maxf(v, 0.0001))

func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(0, _db(Settings.master))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), _db(Settings.music) + _duck)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), _db(Settings.sfx))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), _db(Settings.voice))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambiente"), _db(Settings.ambient))

func _process(dt: float) -> void:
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
