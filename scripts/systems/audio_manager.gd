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

func play_music(stream: AudioStream) -> void:
	if stream == null or _music.stream == stream: return
	_music.stream = stream; _music.play()

func play_voice(stream: AudioStream) -> void:
	if stream: _voice.stream = stream; _voice.play()
