extends Node
## Configurações (vídeo, áudio, controles, jogo) — base herdada do ENERGIA ZERO, com o mapa de ações deste jogo.

const PATH := "user://settings.cfg"
const BINDS_VERSION := 1
const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "jump", "run", "dodge", "interact",
	"attack", "special", "flashlight", "heal", "lock_target", "journal", "aim_left", "aim_right", "aim_up", "aim_down"]
const ACTION_LABELS := {
	"move_forward": "Avançar", "move_back": "Recuar", "move_left": "Esquerda", "move_right": "Direita",
	"jump": "Pular", "run": "Correr", "dodge": "Esquivar", "interact": "Interagir / conversar",
	"attack": "Atacar", "special": "Poder especial", "flashlight": "Lanterna (liga/desliga)", "heal": "Usar cura",
	"lock_target": "Travar no inimigo", "journal": "Diário de missões",
	"aim_left": "Câmera à esquerda", "aim_right": "Câmera à direita", "aim_up": "Câmera para cima", "aim_down": "Câmera para baixo",
}
const DEFAULT_BINDS := {
	"move_forward": "key:W", "move_back": "key:S", "move_left": "key:A", "move_right": "key:D",
	"jump": "key:Space", "run": "key:Shift", "dodge": "key:Ctrl", "interact": "key:E",
	"attack": "mouse:1", "special": "key:F", "flashlight": "key:Q", "heal": "key:R",
	"lock_target": "mouse:2", "journal": "key:Tab",
	"aim_left": "key:Left", "aim_right": "key:Right", "aim_up": "key:Up", "aim_down": "key:Down",
}
const RESERVED := ["key:Escape", "key:P", "key:F3", "key:F4"]

var master := 0.8
var music := 0.6
var sfx := 0.85
var voice := 0.9
var ambient := 0.7
var resolution := "1280x720"
const RESOLUTIONS := ["1280x720", "1600x900", "1920x1080"]
var resolution_chosen := false
var quality := "medio"
## 30 FPS com sincronia vertical (notebook com vídeo integrado esquenta a 60). F4 troca entre 30 e 60.
var fps_limit := 30
const FPS_LIMITS := [30, 60]
const FPS_MENU := 20
const FPS_FUNDO := 5
var upscale := "fsr"
var render_scale := 0.67
const PRESETS := {
	"baixo": {"upscale": "fsr", "scale": 0.59},
	"medio": {"upscale": "fsr", "scale": 0.67},
	"alto": {"upscale": "fsr", "scale": 0.77},
}
var sensitivity := 1.0
var invert_y := false
var fullscreen := false
var difficulty := "normal"   # facil / normal / dificil
const DIFFICULTIES := {"facil": "Fácil (exploração)", "normal": "Normal", "dificil": "Difícil"}
## O que cada dificuldade muda (8.1). Normal = o jogo como foi aprovado (tudo 1.0 e 3 poções).
## dano: dano que o herói recebe · vida: vida dos inimigos · pocoes: poções no começo de cada fase ·
## oleo: quanto a lanterna gasta · espera: tempo entre os ataques dos inimigos (maior = mais calmo)
const DIFICULDADE := {
	"facil": {"dano": 0.6, "vida": 0.75, "pocoes": 5, "oleo": 0.7, "espera": 1.35},
	"normal": {"dano": 1.0, "vida": 1.0, "pocoes": 3, "oleo": 1.0, "espera": 1.0},
	"dificil": {"dano": 1.4, "vida": 1.3, "pocoes": 2, "oleo": 1.25, "espera": 0.75},
}
func dif(chave: String) -> float:
	var tabela: Dictionary = DIFICULDADE.get(difficulty, DIFICULDADE.normal)
	return float(tabela[chave])
var binds := DEFAULT_BINDS.duplicate()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	_ensure_fixed_actions()
	apply_binds()
	apply_window()
	apply_render.call_deferred(get_viewport())

# ------------------------------------------------------------------ CONTROLE (DualSense do PS5 / PS4 / Xbox)
## Botões pela posição (padrão SDL): ✕ = baixo, ○ = direita, □ = esquerda, △ = cima.
const PAD_BUTTONS := {
	"jump": [JOY_BUTTON_A], "dodge": [JOY_BUTTON_B], "interact": [JOY_BUTTON_X], "heal": [JOY_BUTTON_Y],
	"special": [JOY_BUTTON_RIGHT_SHOULDER], "flashlight": [JOY_BUTTON_LEFT_SHOULDER],
	"journal": [JOY_BUTTON_TOUCHPAD, JOY_BUTTON_BACK], "run": [JOY_BUTTON_LEFT_STICK],
	"pause": [JOY_BUTTON_START], "skip": [JOY_BUTTON_A], "dialog_next": [JOY_BUTTON_A],
	"ui_accept": [JOY_BUTTON_A], "ui_cancel": [JOY_BUTTON_B], "ui_up": [JOY_BUTTON_DPAD_UP], "ui_down": [JOY_BUTTON_DPAD_DOWN],
	"ui_left": [JOY_BUTTON_DPAD_LEFT], "ui_right": [JOY_BUTTON_DPAD_RIGHT],
}
const PAD_AXES := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0], "move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
	"aim_left": [JOY_AXIS_RIGHT_X, -1.0], "aim_right": [JOY_AXIS_RIGHT_X, 1.0], "aim_up": [JOY_AXIS_RIGHT_Y, -1.0], "aim_down": [JOY_AXIS_RIGHT_Y, 1.0],
	"attack": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "lock_target": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	"ui_up": [JOY_AXIS_LEFT_Y, -1.0], "ui_down": [JOY_AXIS_LEFT_Y, 1.0], "ui_left": [JOY_AXIS_LEFT_X, -1.0], "ui_right": [JOY_AXIS_LEFT_X, 1.0],
}
const PAD_LABELS := {"jump": "X", "dodge": "Círculo", "interact": "Quadrado", "heal": "Triângulo", "attack": "R2", "lock_target": "L2",
	"special": "R1", "flashlight": "L1", "journal": "Touchpad", "run": "L3",
	"move_forward": "Analógico esq.", "move_back": "Analógico esq.", "move_left": "Analógico esq.", "move_right": "Analógico esq.",
	"aim_left": "Analógico dir.", "aim_right": "Analógico dir.", "aim_up": "Analógico dir.", "aim_down": "Analógico dir.",
	"pause": "Options", "skip": "X"}
var using_pad := false

func _add_pad_events(a: String) -> void:
	if not InputMap.has_action(a): InputMap.add_action(a)
	for b in PAD_BUTTONS.get(a, []):
		var ev := InputEventJoypadButton.new(); ev.button_index = b; ev.device = -1; InputMap.action_add_event(a, ev)
	if PAD_AXES.has(a):
		var m := InputEventJoypadMotion.new(); m.axis = PAD_AXES[a][0]; m.axis_value = PAD_AXES[a][1]; m.device = -1
		InputMap.action_add_event(a, m)
		InputMap.action_set_deadzone(a, 0.3 if PAD_AXES[a][0] in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] else 0.22)

func _input(event: InputEvent) -> void:
	var pad: bool = event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.45)
	var kb: bool = event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length() > 4.0)
	if (pad and not using_pad) or (kb and using_pad):
		using_pad = pad
		Events.settings_changed.emit()

func rumble(fraca: float, forte: float, dur: float) -> void:
	for d in Input.get_connected_joypads(): Input.start_joy_vibration(d, fraca, forte, dur)

func _ensure_fixed_actions() -> void:
	var fixed := {"pause": [KEY_ESCAPE, KEY_P], "skip": [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER], "dialog_next": [KEY_ENTER, KEY_KP_ENTER]}
	for a in fixed:
		if not InputMap.has_action(a): InputMap.add_action(a)
		InputMap.action_erase_events(a)
		for k in fixed[a]:
			var ev := InputEventKey.new(); ev.physical_keycode = k; InputMap.action_add_event(a, ev)
		_add_pad_events(a)
	for a in ["ui_accept", "ui_cancel", "ui_up", "ui_down", "ui_left", "ui_right"]:
		for ev in InputMap.action_get_events(a):
			if ev is InputEventJoypadButton or ev is InputEventJoypadMotion: InputMap.action_erase_event(a, ev)
		_add_pad_events(a)

func make_event(code: String) -> InputEvent:
	if code.begins_with("mouse:"):
		var m := InputEventMouseButton.new(); m.button_index = int(code.substr(6)) as MouseButton
		return m
	var k := InputEventKey.new(); k.physical_keycode = OS.find_keycode_from_string(code.substr(4))
	return k

func apply_binds() -> void:
	for a in ACTIONS:
		if not InputMap.has_action(a): InputMap.add_action(a)
		InputMap.action_erase_events(a)
		InputMap.action_add_event(a, make_event(binds.get(a, DEFAULT_BINDS[a])))
		_add_pad_events(a)
	# alternativa sem mouse: G também ataca
	if binds.attack.begins_with("mouse:"):
		var g := InputEventKey.new(); g.physical_keycode = KEY_G; InputMap.action_add_event("attack", g)

func bind_label(action: String) -> String:
	if using_pad and PAD_LABELS.has(action): return PAD_LABELS[action]
	var code: String = binds.get(action, "")
	if code.begins_with("mouse:"):
		return {1: "Botão esq. do mouse", 2: "Botão dir. do mouse", 3: "Botão do meio"}.get(int(code.substr(6)), "Mouse " + code.substr(6))
	var n := code.substr(4)
	return {"Space": "Espaço", "Left": "Seta ←", "Right": "Seta →", "Up": "Seta ↑", "Down": "Seta ↓"}.get(n, n)

func event_to_code(ev: InputEvent) -> String:
	if ev is InputEventMouseButton: return "mouse:%d" % ev.button_index
	if ev is InputEventKey:
		var kc: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		return "key:" + OS.get_keycode_string(kc)
	return ""

## Troca a tecla de uma ação. Se a tecla já era de outra ação, as duas trocam entre si.
func set_bind(action: String, code: String) -> bool:
	if code == "" or code in RESERVED:
		Events.toast.emit("Esc, P, F3 e F4 são reservadas.", "warn"); return false
	for a in binds:
		if a != action and binds[a] == code: binds[a] = binds[action]
	binds[action] = code
	apply_binds(); save_settings(); return true

func reset_binds() -> void:
	binds = DEFAULT_BINDS.duplicate(); apply_binds(); save_settings()

func apply_window() -> void:
	if DisplayServer.get_name() == "headless" or _em_teste: return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	if not fullscreen and resolution_chosen:
		var p := resolution.split("x"); var sz := Vector2i(int(p[0]), int(p[1]))
		var scr := DisplayServer.screen_get_usable_rect().size
		if scr.x > 0: sz = Vector2i(mini(sz.x, scr.x), mini(sz.y, scr.y))
		DisplayServer.window_set_size(sz)
		DisplayServer.window_set_position(DisplayServer.screen_get_usable_rect().position + (scr - sz) / 2)

func save_settings() -> void:
	var c := ConfigFile.new()
	for k in ["master", "music", "sfx", "voice", "ambient"]: c.set_value("audio", k, get(k))
	if resolution_chosen: c.set_value("video", "resolution", resolution)
	for k in ["quality", "fullscreen", "upscale", "render_scale", "fps_limit"]: c.set_value("video", k, get(k))
	c.set_value("game", "difficulty", difficulty)
	c.set_value("controls", "sensitivity", sensitivity); c.set_value("controls", "invert_y", invert_y)
	c.set_value("controls", "binds", binds); c.set_value("controls", "binds_version", BINDS_VERSION)
	if c.save(PATH) != OK: push_warning("Não foi possível salvar as configurações.")
	Audio.apply_volumes()
	Events.settings_changed.emit()

func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in ["master", "music", "sfx", "voice", "ambient"]: set(k, float(c.get_value("audio", k, get(k))))
		if c.has_section_key("video", "resolution"): resolution = c.get_value("video", "resolution"); resolution_chosen = true
		quality = c.get_value("video", "quality", quality); fullscreen = c.get_value("video", "fullscreen", fullscreen)
		upscale = c.get_value("video", "upscale", PRESETS.get(quality, PRESETS.medio).upscale)
		render_scale = c.get_value("video", "render_scale", PRESETS.get(quality, PRESETS.medio).scale)
		fps_limit = int(c.get_value("video", "fps_limit", fps_limit))
		if not fps_limit in FPS_LIMITS: fps_limit = 30
		difficulty = c.get_value("game", "difficulty", difficulty)
		sensitivity = c.get_value("controls", "sensitivity", sensitivity); invert_y = c.get_value("controls", "invert_y", invert_y)
		var b = c.get_value("controls", "binds", {})
		if int(c.get_value("controls", "binds_version", 0)) == BINDS_VERSION and b is Dictionary:
			for k in b:
				if DEFAULT_BINDS.has(k): binds[k] = b[k]
	if OS.has_environment("GC_QUALITY"): set_preset(OS.get_environment("GC_QUALITY"))   # testes: preset puro

# ------------------------------------------------------------------ FPS
var _em_foco := true
## Testes automáticos andam quadro a quadro: sem limite, para caberem nos 10 min (o teste do limite liga forcar_limite).
var _em_teste: bool = Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--autotest"))
var forcar_limite := false
## Jogando = fps_limit; menus/pausa = 20; janela minimizada ou fora de foco = 5.
func fps_alvo() -> int:
	if _em_teste and not forcar_limite: return 0
	if not _em_foco or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED: return FPS_FUNDO
	var m = get_tree().root.get_node_or_null("Main")
	if m != null and m.has_method("em_menu") and m.em_menu(): return FPS_MENU
	return fps_limit

func _process(_dt: float) -> void:
	var alvo := fps_alvo()
	if Engine.max_fps != alvo: Engine.max_fps = alvo

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: _em_foco = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN: _em_foco = true

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_F4:
		toggle_fps()

func toggle_fps() -> void:
	fps_limit = 60 if fps_limit == 30 else 30; save_settings()
	Events.toast.emit("Limite de FPS: %d (F4 troca)" % fps_limit, "info")

# ------------------------------------------------------------------ GRÁFICOS
func particle_scale() -> float:
	return {"baixo": 0.35, "medio": 0.6, "alto": 1.0}.get(quality, 0.6)

## Alcance da sombra do sol/lua (8.2): no Baixo as sombras acabam mais perto (menos objetos desenhados duas vezes).
func sombra_dist(base: float) -> float:
	return base * {"baixo": 0.6, "medio": 1.0, "alto": 1.0}.get(quality, 1.0)

func set_preset(q: String) -> void:
	if not PRESETS.has(q): return
	quality = q; upscale = PRESETS[q].upscale; render_scale = PRESETS[q].scale

## Opções de desenho que não dependem da fase (lições do ENERGIA ZERO para o Iris Xe).
func apply_render(vp: Viewport) -> void:
	if vp == null: return
	var fwd := RenderingServer.get_rendering_device() != null   # FSR só no Forward+
	vp.scaling_3d_mode = ({"fsr": Viewport.SCALING_3D_MODE_FSR, "fsr2": Viewport.SCALING_3D_MODE_FSR2}.get(upscale, Viewport.SCALING_3D_MODE_BILINEAR)) if fwd else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = clamp(render_scale, 0.5, 1.0)
	vp.fsr_sharpness = 0.25
	vp.mesh_lod_threshold = {"baixo": 4.0, "medio": 3.0, "alto": 1.0}.get(quality, 3.0)
	vp.positional_shadow_atlas_size = 4096 if quality == "alto" else 0
	vp.msaa_3d = Viewport.MSAA_2X if quality == "alto" else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if quality == "alto" else Viewport.SCREEN_SPACE_AA_FXAA
	var sq: int = {"baixo": RenderingServer.SHADOW_QUALITY_HARD, "medio": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, "alto": RenderingServer.SHADOW_QUALITY_SOFT_LOW}.get(quality, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	RenderingServer.directional_soft_shadow_filter_set_quality(sq); RenderingServer.positional_soft_shadow_filter_set_quality(sq)
	RenderingServer.directional_shadow_atlas_set_size({"baixo": 1024, "medio": 2048, "alto": 4096}.get(quality, 2048), true)
	var fv: int = {"baixo": 32, "medio": 40, "alto": 64}.get(quality, 40)
	RenderingServer.environment_set_volumetric_fog_volume_size(fv, fv)
