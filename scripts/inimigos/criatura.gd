class_name Criatura
extends CharacterBody3D
## Inimigos comuns da floresta (Prompt 3.2): duendes em bando com o goblin templário (líder), aranhas guerreiras do
## ninho, caçadores da escuridão e o ogro. Mesma base da luta de treino (Saqueador): avisa antes do golpe (ergue a
## arma/garra), só um ataca por vez, cambaleia ao levar golpe. Aqui morrem (caem e somem) e acordam quando o herói
## chega perto; o bando acorda junto. Se o herói foge para longe, voltam para casa e se curam.

signal morreu(c: Criatura)

## tipo: modelo, nome, escala, vida, dano, velocidade, duração do golpe, alcance, raio da colisão, ataque pesado (%)
const TIPOS := {
	"duende": {"modelo": "duende_2", "nome": "Duende", "escala": 0.72, "vida": 40.0, "dano": 6.0, "vel": 3.6,
		"golpe": 0.75, "alcance": 1.5, "raio": 0.28, "pesado": 0.2, "alerta": 13.0},
	"goblin": {"modelo": "goblin_templario", "nome": "Goblin templário", "escala": 0.88, "vida": 100.0, "dano": 11.0,
		"vel": 3.0, "golpe": 0.9, "alcance": 1.8, "raio": 0.32, "pesado": 0.4, "alerta": 13.0},
	"aranha": {"modelo": "monstro_aranha", "nome": "Aranha guerreira", "escala": 1.0, "vida": 70.0, "dano": 9.0,
		"vel": 4.0, "golpe": 0.8, "alcance": 1.9, "raio": 0.4, "pesado": 0.3, "alerta": 12.0},
	"cacador": {"modelo": "monstro_8", "nome": "Caçador da escuridão", "escala": 1.05, "vida": 120.0, "dano": 13.0,
		"vel": 3.3, "golpe": 1.0, "alcance": 2.0, "raio": 0.4, "pesado": 0.35, "alerta": 11.0},
	"ogro": {"modelo": "ogro_3", "nome": "Ogro", "escala": 1.3, "vida": 220.0, "dano": 18.0, "vel": 2.3,
		"golpe": 1.3, "alcance": 2.5, "raio": 0.6, "pesado": 0.6, "alerta": 12.0, "firme": true},
	# Prompt 3.3 — sem esqueleto (AnimShader): o esqueleto rasgava a malha destes
	"troll": {"arquivo": "res://assets/modelos/criaturas/colo.glb", "nome": "Troll da ponte", "escala": 1.45,
		"vida": 320.0, "dano": 20.0, "vel": 2.4, "golpe": 1.4, "alcance": 2.6, "raio": 0.75, "pesado": 1.0,
		"alerta": 10.0, "volta": 9.0, "firme": true, "chefe": true},
	"gigante": {"arquivo": "res://assets/modelos/chefes/minotauro_3.glb", "nome": "Gigante", "escala": 2.3,
		"vida": 1.0, "dano": 35.0, "vel": 5.0, "golpe": 1.5, "alcance": 3.4, "raio": 0.9, "pesado": 1.0,
		"alerta": 15.0, "desiste": 22.0, "firme": true, "invencivel": true, "patrulha": Vector2(-3, -20)},
	"rainha": {"arquivo": "res://assets/modelos/criaturas/khali.glb", "modo": 1, "nome": "Rainha-aranha",
		"escala": 1.6, "vida": 280.0, "dano": 16.0, "vel": 3.6, "golpe": 1.1, "alcance": 2.8, "raio": 0.9,
		"pesado": 0.5, "alerta": 12.0, "firme": true, "chefe": true, "invoca": "aranha"},
	# Prompt 3.4 — chefe da floresta: cajado, raízes que brotam do chão (com aviso) e, na metade, chama duendes
	"druida": {"arquivo": "res://assets/modelos/chefes/druida.glb", "nome": "Druida Corrompido", "escala": 1.25,
		"vida": 600.0, "dano": 15.0, "vel": 2.8, "golpe": 1.2, "alcance": 2.6, "raio": 0.5, "pesado": 0.5,
		"alerta": 15.0, "volta": 30.0, "firme": true, "chefe": true, "invoca": "duende", "raizes": 6.5},
	# Prompt 4.2 — cabana: zumbis saem da terra ("levanta"); fantasmas flutuam, atravessam paredes e só aparecem
	# quando acordam ("flutua", corpo meio transparente com brilho frio); palhaço e cria do porão esperam no escuro.
	"zumbi": {"arquivo": "res://assets/modelos/criaturas/zumbi_velho.glb", "nome": "Zumbi", "escala": 1.0,
		"vida": 90.0, "dano": 12.0, "vel": 1.5, "golpe": 1.3, "alcance": 1.7, "raio": 0.35, "pesado": 0.3,
		"alerta": 7.5, "levanta": true},
	"zumbi_mulher": {"arquivo": "res://assets/modelos/criaturas/zumbi_mulher.glb", "nome": "Zumbi", "escala": 0.95,
		"vida": 80.0, "dano": 11.0, "vel": 1.7, "golpe": 1.2, "alcance": 1.7, "raio": 0.35, "pesado": 0.3,
		"alerta": 7.5, "levanta": true},
	"palhaco": {"arquivo": "res://assets/modelos/criaturas/goblin_palhaco.glb", "nome": "Goblin palhaço", "escala": 0.85,
		"vida": 70.0, "dano": 10.0, "vel": 4.4, "golpe": 0.7, "alcance": 1.5, "raio": 0.3, "pesado": 0.2, "alerta": 4.5},
	"fantasma": {"arquivo": "res://assets/modelos/criaturas/fantasma.glb", "modo": 2, "nome": "Fantasma", "escala": 1.0,
		"vida": 50.0, "dano": 9.0, "vel": 2.6, "golpe": 1.0, "alcance": 1.6, "raio": 0.3, "pesado": 0.3,
		"alerta": 6.0, "flutua": true},
	"fantasma_2": {"arquivo": "res://assets/modelos/criaturas/fantasma_3.glb", "modo": 2, "nome": "Alma penada",
		"escala": 1.0, "vida": 60.0, "dano": 10.0, "vel": 2.4, "golpe": 1.0, "alcance": 1.6, "raio": 0.3, "pesado": 0.3,
		"alerta": 6.0, "flutua": true},
	"capa": {"arquivo": "res://assets/modelos/criaturas/capa_flutuante.glb", "modo": 2, "nome": "Capa assombrada",
		"escala": 1.0, "vida": 70.0, "dano": 11.0, "vel": 3.0, "golpe": 0.9, "alcance": 1.7, "raio": 0.3, "pesado": 0.4,
		"alerta": 4.0, "flutua": true},
	"espectro": {"arquivo": "res://assets/modelos/criaturas/phantom.glb", "modo": 2, "nome": "Espectro", "escala": 1.05,
		"vida": 110.0, "dano": 14.0, "vel": 2.6, "golpe": 1.2, "alcance": 1.9, "raio": 0.35, "pesado": 0.5,
		"alerta": 4.0, "flutua": true, "firme": true},
	"fada_ma": {"arquivo": "res://assets/modelos/criaturas/fada_ma.glb", "modo": 2, "nome": "Fada sombria", "escala": 0.6,
		"vida": 45.0, "dano": 8.0, "vel": 4.0, "golpe": 0.8, "alcance": 1.4, "raio": 0.25, "pesado": 0.2,
		"alerta": 5.0, "flutua": true, "voo": 1.0},
	"cria": {"arquivo": "res://assets/modelos/criaturas/monstro_7.glb", "nome": "Cria das sombras", "escala": 1.05,
		"vida": 130.0, "dano": 14.0, "vel": 2.8, "golpe": 1.1, "alcance": 1.9, "raio": 0.4, "pesado": 0.4, "alerta": 8.0},
	# Reorganização (pedido do autor): vilarejo à noite — padre amaldiçoado na porta da igreja e o nobre vampiro,
	# espião do Feiticeiro (mini-chefe: some num vulto de fumaça e reaparece em outro canto da praça).
	"padre": {"arquivo": "res://assets/modelos/criaturas/monstro_10.glb", "nome": "Padre amaldiçoado", "escala": 1.0,
		"vida": 150.0, "dano": 14.0, "vel": 2.2, "golpe": 1.2, "alcance": 2.0, "raio": 0.4, "pesado": 0.5,
		"alerta": 8.0, "volta": 22.0, "firme": true},
	"vampiro": {"arquivo": "res://assets/modelos/criaturas/vampiro.glb", "nome": "Nobre vampiro", "escala": 1.0,
		"vida": 320.0, "dano": 16.0, "vel": 3.8, "golpe": 0.85, "alcance": 2.0, "raio": 0.4, "pesado": 0.4,
		"alerta": 10.0, "volta": 28.0, "firme": true, "chefe": true, "teleporta": 7.0},
	# Prompt 4.3 — chefe da cabana: cajado, bolas de magia roxa com aviso (braços erguidos e brilho na mão), some
	# numa fumaça e reaparece em outro canto do porão; com metade da vida chama fantasmas.
	"bruxa": {"arquivo": "res://assets/modelos/chefes/bruxa.glb", "nome": "A Bruxa", "escala": 1.05,
		"vida": 650.0, "dano": 14.0, "vel": 2.6, "golpe": 1.1, "alcance": 2.2, "raio": 0.4, "pesado": 0.4,
		"alerta": 9.0, "volta": 30.0, "firme": true, "chefe": true, "invoca": "fantasma", "feitico": 3.6, "teleporta": 9.0},
	# Prompt 5.1 — acampamento do exército do Feiticeiro (fora da pirâmide)
	"guarda": {"arquivo": "res://assets/modelos/criaturas/cavaleiro_negro_2.glb", "nome": "Guarda do Feiticeiro",
		"escala": 1.0, "vida": 110.0, "dano": 13.0, "vel": 3.0, "golpe": 0.95, "alcance": 1.9, "raio": 0.35, "pesado": 0.35, "alerta": 11.0},
	"lutador": {"arquivo": "res://assets/modelos/criaturas/monstro_11.glb", "nome": "Lutador", "escala": 1.0,
		"vida": 120.0, "dano": 12.0, "vel": 3.6, "golpe": 0.8, "alcance": 1.7, "raio": 0.35, "pesado": 0.3, "alerta": 11.0},
	"carrasco": {"arquivo": "res://assets/modelos/criaturas/monstro_13.glb", "nome": "Carrasco", "escala": 1.15,
		"vida": 170.0, "dano": 18.0, "vel": 2.4, "golpe": 1.3, "alcance": 2.2, "raio": 0.45, "pesado": 0.6, "alerta": 10.0, "firme": true},
	"carcereiro": {"arquivo": "res://assets/modelos/criaturas/monstro_3.glb", "nome": "Carcereiro", "escala": 1.1,
		"vida": 140.0, "dano": 14.0, "vel": 2.8, "golpe": 1.1, "alcance": 2.0, "raio": 0.4, "pesado": 0.4, "alerta": 9.0},
	"general": {"arquivo": "res://assets/modelos/criaturas/monstro_guerreiro.glb", "nome": "General do Feiticeiro",
		"escala": 1.3, "vida": 380.0, "dano": 19.0, "vel": 2.8, "golpe": 1.2, "alcance": 2.5, "raio": 0.5, "pesado": 0.5,
		"alerta": 12.0, "volta": 26.0, "firme": true, "chefe": true},
	"touro": {"arquivo": "res://assets/modelos/criaturas/minotauro.glb", "nome": "Touro infernal", "escala": 1.35,
		"vida": 200.0, "dano": 22.0, "vel": 2.8, "golpe": 1.1, "alcance": 2.3, "raio": 0.55, "pesado": 0.5,
		"alerta": 14.0, "firme": true, "investida": true},
	"tita": {"arquivo": "res://assets/modelos/chefes/titan.glb", "nome": "Titã de lava", "escala": 3.0,
		"vida": 1.0, "dano": 40.0, "vel": 5.2, "golpe": 1.6, "alcance": 4.0, "raio": 1.1, "pesado": 1.0,
		"alerta": 14.0, "desiste": 22.0, "firme": true, "invencivel": true, "patrulha": Vector2(34, 0),
		"grito": "Corra! O Titã de lava não pode ser vencido — passe por ele!"},
	# Prompt 5.2 — túmulo (dentro da pirâmide): múmias lentas e fortes, sacerdote que ergue as múmias caídas,
	# esqueletos (os arqueiros atiram flechas de longe, com aviso: puxam o arco), cão de três cabeças na porta do trono.
	"mumia": {"arquivo": "res://assets/modelos/criaturas/mumia_2.glb", "nome": "Múmia", "escala": 1.0,
		"vida": 100.0, "dano": 13.0, "vel": 1.7, "golpe": 1.2, "alcance": 1.8, "raio": 0.38, "pesado": 0.35, "alerta": 8.0},
	"mumia_elite": {"arquivo": "res://assets/modelos/criaturas/mumia_3.glb", "nome": "Múmia de elite", "escala": 1.05,
		"vida": 170.0, "dano": 16.0, "vel": 2.2, "golpe": 1.1, "alcance": 1.9, "raio": 0.4, "pesado": 0.5, "alerta": 8.0, "firme": true},
	"farao": {"arquivo": "res://assets/modelos/criaturas/mumia.glb", "nome": "Faraó guardião", "escala": 1.25,
		"vida": 420.0, "dano": 19.0, "vel": 2.4, "golpe": 1.2, "alcance": 2.3, "raio": 0.45, "pesado": 0.5,
		"alerta": 10.0, "volta": 24.0, "firme": true, "chefe": true},
	"sacerdote": {"arquivo": "res://assets/modelos/criaturas/monstro_12.glb", "nome": "Sacerdote de Anúbis", "escala": 1.0,
		"vida": 110.0, "dano": 10.0, "vel": 2.4, "golpe": 1.0, "alcance": 1.8, "raio": 0.38, "pesado": 0.3,
		"alerta": 11.0, "ressuscita": 6.0},
	"templario": {"arquivo": "res://assets/modelos/criaturas/esqueleto_templario.glb", "nome": "Guardião esqueleto",
		"escala": 1.05, "vida": 170.0, "dano": 16.0, "vel": 2.6, "golpe": 1.1, "alcance": 2.0, "raio": 0.4, "pesado": 0.5,
		"alerta": 10.0, "firme": true},
	"esqueleto": {"arquivo": "res://assets/modelos/criaturas/esqueleto_espada.glb", "nome": "Esqueleto", "escala": 1.0,
		"vida": 70.0, "dano": 11.0, "vel": 3.2, "golpe": 0.9, "alcance": 1.8, "raio": 0.33, "pesado": 0.3, "alerta": 10.0},
	"arqueiro": {"arquivo": "res://assets/modelos/criaturas/esqueleto_arqueiro.glb", "nome": "Esqueleto arqueiro",
		"escala": 1.0, "vida": 60.0, "dano": 8.0, "vel": 2.8, "golpe": 0.9, "alcance": 1.6, "raio": 0.33, "pesado": 0.2,
		"alerta": 13.0, "feitico": 2.8, "flecha": true},
	"arqueiro_2": {"arquivo": "res://assets/modelos/criaturas/esqueleto_arqueiro_2.glb", "nome": "Esqueleto arqueiro",
		"escala": 1.0, "vida": 60.0, "dano": 8.0, "vel": 2.8, "golpe": 0.9, "alcance": 1.6, "raio": 0.33, "pesado": 0.2,
		"alerta": 13.0, "feitico": 3.3, "flecha": true},
	"cao": {"arquivo": "res://assets/modelos/criaturas/monstro_3_cabecas.glb", "nome": "Cão de três cabeças", "escala": 1.5,
		"vida": 360.0, "dano": 18.0, "vel": 4.0, "golpe": 0.9, "alcance": 2.4, "raio": 0.6, "pesado": 0.5,
		"alerta": 9.0, "volta": 20.0, "firme": true, "chefe": true},
	# Prompt 5.3 — penúltimo chefe: magia verde com aviso (3 em leque na 2ª metade), some na fumaça e reaparece,
	# com metade da vida invoca um demônio; o guarda-costas (cavaleiro negro) luta ao lado dele.
	"feiticeiro": {"arquivo": "res://assets/modelos/chefes/feiticeiro_sem_cabeca.glb", "nome": "Feiticeiro sem Cabeça",
		"escala": 1.2, "vida": 800.0, "dano": 16.0, "vel": 2.6, "golpe": 1.1, "alcance": 2.3, "raio": 0.45, "pesado": 0.5,
		"alerta": 13.0, "volta": 30.0, "firme": true, "chefe": true, "invoca": "demonio", "invoca_n": 1,
		"feitico": 3.0, "teleporta": 8.0, "cor_magia": Color(0.35, 1.0, 0.45),
		"grito": "Feiticeiro sem Cabeça: \"Você veio até aqui para morrer aos pés do meu mestre!\""},
	# Prompt 5.4 — chefe final: Anúbis espera de pé no trono; golpes pesados, magia dourada com aviso, com metade da
	# vida chama duas múmias e fica furioso (mais rápido).
	"anubis": {"arquivo": "res://assets/modelos/chefes/anubis.glb", "nome": "Anúbis", "escala": 1.6,
		"vida": 1100.0, "dano": 22.0, "vel": 2.8, "golpe": 1.2, "alcance": 2.8, "raio": 0.6, "pesado": 0.6,
		"alerta": 9.5, "volta": 30.0, "firme": true, "chefe": true, "invoca": "mumia", "invoca_n": 2, "feitico": 3.4,
		"cor_magia": Color(1.0, 0.72, 0.22), "furia": true,
		"grito": "Anúbis: \"Mortal... você atravessou o meu túmulo. Agora vai ficar nele para sempre.\""},
	"guarda_costas": {"arquivo": "res://assets/modelos/criaturas/cavaleiro_negro.glb", "nome": "Guarda-costas do Feiticeiro",
		"escala": 1.15, "vida": 320.0, "dano": 17.0, "vel": 3.0, "golpe": 1.1, "alcance": 2.2, "raio": 0.42, "pesado": 0.5,
		"alerta": 13.0, "volta": 30.0, "firme": true},
	"demonio": {"arquivo": "res://assets/modelos/criaturas/monstro_2.glb", "nome": "Demônio", "escala": 1.3,
		"vida": 220.0, "dano": 18.0, "vel": 3.2, "golpe": 1.1, "alcance": 2.2, "raio": 0.45, "pesado": 0.5, "alerta": 20.0, "firme": true},
}
const GOLPE_ACERTO := 0.58
const GRAVIDADE := 22.0
const VOLTA_LONGE := 34.0      # herói a mais que isso de casa: desiste e volta
const LONGE_ANIM := 40.0
const LONGE_SOMBRA := 16.0

static var atacante: Criatura = null   # um ataca por vez (justo com o jogador)

var tipo := ""
var dados: Dictionary
var nome := ""
var vida := 1.0
var estado := "dormindo"       # dormindo, luta, voltando, morto
var heroi: Heroi
var bando := ""                # acordam juntos
var p: Dictionary
var anim   # HumanoidAnimator (com esqueleto) ou AnimShader (sem)
var modelo: Node3D
var casa := Vector3.ZERO
var casa_yaw := 0.0
var _yaw := 0.0
var _espera_ataque := 1.5
var _golpe_t := -1.0
var _acertou := false
var _atordoado := 0.0
var _lado := 1.0
var _empurrao := Vector3.ZERO
var _malhas: Array = []
var _sombra := true
var _morto_t := 0.0
var _aviso_t := 0.0
var _invocou := false
var _patrulha_ida := true
var _raiz_t := 3.0
var _subir := 0.0              # zumbi saindo da terra (1 → 0)
var _aparecer := 0.0           # fantasma surgindo (0 → 1)
var alcance_visivel := 30.0    # a fase pode diminuir (cabana: cômodos pequenos)
var _feitico_t := 2.5
var _conjuro := -1.0           # Bruxa preparando a magia (aviso)
var _tele_t := 9.0
var _mao: OmniLight3D          # brilho na mão durante o conjuro
var _ress_t := 4.0             # sacerdote: tempo até erguer a próxima múmia
var _carga := -1.0             # touro: investida em linha reta (com aviso: raspa o chão antes)
var _carga_dir := Vector3.ZERO
var mesmo_andar := false       # cabana: só acorda com o herói no mesmo andar (não pelo piso do porão)

func _init(tipo_: String, pos: Vector3, yaw := 0.0, bando_ := "") -> void:
	tipo = tipo_; dados = TIPOS[tipo].duplicate(); nome = dados.nome; bando = bando_
	dados.vida = float(dados.vida) * Settings.dif("vida")   # dificuldade: vida dos inimigos (Normal = 1.0)
	casa = pos; casa_yaw = yaw; name = "Criatura_" + tipo
	collision_layer = Camadas.INIMIGO; collision_mask = Camadas.MUNDO | Camadas.JOGADOR
	if dados.get("flutua", false): collision_mask = Camadas.JOGADOR   # fantasma atravessa paredes

func _ready() -> void:
	var s: float = dados.escala
	var forma := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = dados.raio; c.height = 1.75 * s
	forma.shape = c; forma.position.y = 0.875 * s; add_child(forma)
	if dados.has("arquivo"):
		var a := AnimShader.new(dados.arquivo, dados.get("modo", 0)); a.freq = 1.0 / sqrt(s)
		anim = a; modelo = a.raiz; p = {}; add_child(modelo)
	else:
		p = Personagem.criar(dados.modelo); modelo = p.root; add_child(modelo); anim = p.anim
	modelo.scale = Vector3.ONE * s
	_malhas = modelo.find_children("*", "MeshInstance3D", true, false)
	for mi in _malhas:
		(mi as GeometryInstance3D).visibility_range_end = alcance_visivel   # à noite, mais longe que isso nem se vê
	_lado = 1.0 if randf() < 0.5 else -1.0
	if dados.get("flutua", false):   # luz azulada fraca em volta do fantasma
		var lf := OmniLight3D.new(); lf.light_color = Color(0.45, 0.62, 1.0); lf.light_energy = 0.7; lf.omni_range = 3.2
		lf.shadow_enabled = false; lf.position = Vector3(0, 1.2, 0.3); modelo.add_child(lf)
	if tipo == "bruxa" or tipo == "feiticeiro" or tipo == "anubis":   # brilho da magia (roxo / verde) da magia (e na mão quando conjura)
		var cm: Color = dados.get("cor_magia", Color(0.7, 0.35, 1.0))
		var lb := OmniLight3D.new(); lb.light_color = cm; lb.light_energy = 1.0; lb.omni_range = 4.5
		lb.shadow_enabled = false; lb.position = Vector3(0, 2.0, 0.5); modelo.add_child(lb)
		_mao = OmniLight3D.new(); _mao.light_color = cm.lightened(0.15); _mao.light_energy = 0.0; _mao.omni_range = 3.0
		_mao.shadow_enabled = false; _mao.position = Vector3(0.35, 1.9, 0.4); modelo.add_child(_mao)
	if tipo == "tita":   # brilho da lava nas rachaduras (só luz; o modelo fica como é)
		var lt := OmniLight3D.new(); lt.light_color = Color(1.0, 0.42, 0.12); lt.light_energy = 2.6; lt.omni_range = 9.0
		lt.shadow_enabled = false; lt.position = Vector3(0, 2.2, 1.6); modelo.add_child(lt)
	if tipo == "farao" or tipo == "sacerdote":   # brilho dourado/verde (sem ele somem no escuro do túmulo)
		var lg := OmniLight3D.new(); lg.light_color = Color(1.0, 0.8, 0.35) if tipo == "farao" else Color(0.5, 1.0, 0.55)
		lg.light_energy = 1.1; lg.omni_range = 4.5; lg.shadow_enabled = false; lg.position = Vector3(0, 2.0, 0.6); modelo.add_child(lg)
	if tipo == "druida":   # brilho verde da magia escura (sem ele o Druida some no escuro)
		var l := OmniLight3D.new(); l.light_color = Color(0.45, 1.0, 0.35); l.light_energy = 1.3; l.omni_range = 5.5
		l.shadow_enabled = false; l.position = Vector3(0.5, 2.2, 0.6); modelo.add_child(l)
	add_to_group("criaturas")
	reiniciar()

func reiniciar() -> void:
	if estado == "morto": return
	vida = dados.vida; estado = "dormindo"; _golpe_t = -1.0; _atordoado = 0.0; _espera_ataque = randf_range(0.8, 2.0) * Settings.dif("espera")
	_carga = -1.0; _invocou = false; _raiz_t = 3.0; _feitico_t = 2.5; _conjuro = -1.0; _tele_t = dados.get("teleporta", 9.0)
	if _mao: _mao.light_energy = 0.0
	global_position = casa; _yaw = casa_yaw; velocity = Vector3.ZERO
	anim.one_shot = ""; anim.set_state("idle")
	if is_in_group("alvos"): remove_from_group("alvos")
	if atacante == self: atacante = null
	# zumbis ficam embaixo da terra e fantasmas invisíveis até acordar (susto e economia de desenho)
	_subir = 0.0; _aparecer = 0.0
	if dados.get("levanta", false):
		modelo.position.y = -2.1 * dados.escala; modelo.visible = false; collision_layer = 0
	if dados.get("flutua", false):
		modelo.visible = false; collision_layer = 0; (anim as AnimShader).sumir(1.0)

func vivo() -> bool: return estado == "luta" or estado == "voltando"

func acordar() -> void:
	if estado != "dormindo": return
	estado = "luta"; add_to_group("alvos")
	# Prompt 7.3: grito ao acordar (fantasmas sussurram; zumbis saem da terra rosnando)
	Audio.sfx("fantasma" if dados.get("flutua", false) else ("rugido_chefe" if dados.get("chefe", false) else "rugido"),
		global_position + Vector3(0, 1.5, 0), 2.0 if dados.get("chefe", false) else -2.0, 0.15)
	if dados.get("levanta", false): _subir = 1.0; modelo.visible = true
	if dados.get("flutua", false): _aparecer = 0.001; modelo.visible = true; collision_layer = Camadas.INIMIGO
	if dados.get("invencivel", false) or (dados.has("grito") and dados.get("chefe", false)): Events.toast.emit(dados.get("grito", "Lira: Corra! Esse gigante não pode ser vencido!"), "aviso")
	_espera_ataque = randf_range(0.6, 1.8) * Settings.dif("espera") if not dados.get("investida", false) else 0.25   # touro já começa investindo
	if heroi and Cinematica.tem_chegada(tipo) and not Cinematica.vistas.has(tipo):   # Prompt 7.1: cena de chegada do chefe
		Cinematica.vistas[tipo] = true; Cinematica.chegada_chefe(self, tipo, heroi)
	if bando != "":
		for o in get_tree().get_nodes_in_group("criaturas"):
			if o != self and (o as Criatura).bando == bando: (o as Criatura).acordar()

func receber_dano(n: float, de := Vector3.INF) -> void:
	if estado == "morto": return
	if estado == "dormindo": acordar()
	if dados.get("invencivel", false):
		if _aviso_t <= 0.0:
			Events.toast.emit("O %s nem sente o golpe! Fuja!" % nome.to_lower(), "aviso"); _aviso_t = 3.0
		return
	var firme: bool = dados.get("firme", false)
	vida = maxf(0.0, vida - n)
	_atordoado = maxf(_atordoado, 0.4 if not firme else 0.1); _golpe_t = -1.0 if not firme else _golpe_t
	if _golpe_t < 0.0 and atacante == self: atacante = null; _espera_ataque = randf_range(0.8, 1.6) * Settings.dif("espera")
	if not firme or _golpe_t < 0.0: anim.play("hurt", 0.4)
	if de != Vector3.INF:
		var k := global_position - de; k.y = 0
		if k.length() > 0.01: _empurrao = k.normalized() * (3.5 if not firme else 0.6)
	Audio.sfx("acerto", global_position + Vector3(0, 1.0, 0), -6.0, 0.15)
	if dados.has("invoca") and not _invocou and vida < dados.vida * 0.5: _invocar()
	if vida <= 0.0: _morrer()

## Heróis (Bloco 6): grito do Viking e armadilha do Caçador deixam a criatura parada (chefes pela metade do tempo).
func atordoar(t: float) -> void:
	if not vivo() or dados.get("invencivel", false): return
	if dados.get("chefe", false): t *= 0.5
	_atordoado = maxf(_atordoado, t); _golpe_t = -1.0; _carga = -1.0; _conjuro = -1.0
	if _mao: _mao.light_energy = 0.0
	if atacante == self: atacante = null
	anim.play("hurt", 0.5)

## Druida: um círculo de raízes embaixo do herói e outros em volta (mais na segunda metade da luta).
func lancar_raizes() -> void:
	if heroi == null: return
	anim.play("hurt", 0.3)   # estremece ao conjurar
	var n := 4 if _invocou else 2
	var alvos := [heroi.global_position]
	for k in n:
		var a := randf() * TAU
		alvos.append(heroi.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 5.5))
	for pos in alvos:
		var r := Raizes.new(); r.heroi = heroi; get_parent().add_child(r)
		var y: float = get_parent().altura(pos.x, pos.z) if get_parent().has_method("altura") else pos.y
		r.global_position = Vector3(pos.x, y, pos.z)
	Audio.sfx("raizes", heroi.global_position, 0.0)

## Rainha-aranha / Druida com metade da vida chamam ajuda (duas aranhas / dois duendes).
func _invocar() -> void:
	_invocou = true
	Events.toast.emit("%s chama %s!" % [nome, {"duende": "os duendes", "aranha": "as filhas", "fantasma": "os fantasmas", "demonio": "um demônio", "mumia": "as múmias"}.get(dados.invoca, "ajuda")], "aviso")
	var n: int = dados.get("invoca_n", 2)
	for k in n:
		var a := TAU * k / float(n) + randf()
		var pos := global_position + Vector3(cos(a), 0.0, sin(a)) * 3.0 + Vector3(0, 0.5, 0)
		var c := Criatura.new(dados.invoca, pos, randf() * TAU, bando)
		c.heroi = heroi; get_parent().add_child(c)
		if "criaturas" in get_parent(): get_parent().criaturas.append(c)
		c.acordar()

## Sacerdote: a múmia caída se levanta de novo (com menos vida).
func ressuscitar() -> void:
	estado = "luta"; _morto_t = 0.0; vida = dados.vida * 0.6; _golpe_t = -1.0
	visible = true; set_physics_process(true); collision_layer = Camadas.INIMIGO; modelo.position.y = 0.0
	anim.one_shot = ""; anim.set_state("idle"); anim.play("hurt", 0.6); add_to_group("alvos")
	_fumaca(global_position)

func _morrer() -> void:
	estado = "morto"; _morto_t = 0.0
	Audio.sfx("fantasma" if dados.get("flutua", false) else "morte_criatura", global_position + Vector3(0, 1.0, 0), 0.0, 0.15)
	if dados.get("chefe", false): Events.toast.emit("%s foi derrotado!" % nome, "aviso")
	if is_in_group("alvos"): remove_from_group("alvos")
	if atacante == self: atacante = null
	collision_layer = 0
	anim.one_shot = ""; anim.set_state("defeat")
	if Cinematica.tem_queda(tipo) and not Cinematica.vistas.has(tipo + "_queda"):   # Prompt 7.1: cena da queda do chefe
		Cinematica.vistas[tipo + "_queda"] = true; Cinematica.queda_chefe(self, tipo)
	morreu.emit(self)

func _physics_process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var dist_cam := global_position.distance_to(cam.global_position) if cam else 0.0
	if estado == "morto":
		_morto_t += dt
		if dados.get("flutua", false): (anim as AnimShader).sumir(minf(1.0, _morto_t / 1.5))   # fantasma se desfaz
		elif _morto_t > 4.0: modelo.position.y -= dt * 0.25      # afunda no chão e some
		if _morto_t > 7.0:
			visible = false; set_physics_process(false)
			if p.has("rig"): (p.rig as Node).set_process(false)
		anim.update(dt, 0.0)
		return
	if Cinematica.ativa != null and estado != "dormindo":   # cena de cinema (Prompt 7.1): parado, só respira e olha o herói
		_golpe_t = -1.0; _conjuro = -1.0; _carga = -1.0
		if atacante == self: atacante = null
		if _mao: _mao.light_energy = 0.0
		if heroi and estado == "luta": _yaw = lerp_angle(_yaw, atan2(heroi.global_position.x - global_position.x, heroi.global_position.z - global_position.z), dt * 3.0)
		modelo.rotation.y = _yaw; anim.set_state("idle"); anim.update(dt, 0.0)
		return
	var quer := Vector3.ZERO
	var alvo_yaw := _yaw
	var vel: float = dados.vel
	if _subir > 0.0:   # zumbi saindo da terra: não anda nem ataca até terminar
		_subir = maxf(0.0, _subir - dt / 1.6)
		modelo.position.y = -2.1 * dados.escala * _subir * _subir
		modelo.rotation.z = sin(_subir * 9.0) * 0.12 * _subir
		if _subir == 0.0: collision_layer = Camadas.INIMIGO
		if heroi: _yaw = lerp_angle(_yaw, atan2(heroi.global_position.x - global_position.x, heroi.global_position.z - global_position.z), dt * 3.0)
		modelo.rotation.y = _yaw; anim.update(dt, 0.0)
		return
	if _aparecer > 0.0 and _aparecer < 1.0:
		_aparecer = minf(1.0, _aparecer + dt / 0.8); (anim as AnimShader).sumir(1.0 - _aparecer)
	if heroi and not heroi.morto:
		var dh := heroi.global_position - global_position; dh.y = 0
		if estado == "dormindo" and dh.length() < dados.alerta and (not mesmo_andar or absf(heroi.global_position.y - global_position.y) < 2.2): acordar()
		if estado == "luta" and heroi.global_position.distance_to(casa) > dados.get("volta", VOLTA_LONGE): _voltar()
		if estado == "luta" and dados.has("desiste") and dh.length() > dados.desiste: _voltar()
	elif estado == "luta": _voltar()
	if dados.get("furia", false) and _invocou: vel *= 1.3   # Anúbis furioso na segunda metade
	if estado == "luta":
		var d := heroi.global_position - global_position; d.y = 0
		var dist := d.length()
		var dir := d / maxf(dist, 0.001)
		alvo_yaw = atan2(d.x, d.z)
		_atordoado = maxf(0.0, _atordoado - dt)
		var dur: float = dados.golpe
		if dados.has("raizes") and _atordoado <= 0.5:   # preso (grito/armadilha) não conjura
			_raiz_t -= dt
			if _raiz_t <= 0.0 and _golpe_t < 0.0:
				lancar_raizes(); _raiz_t = dados.raizes * (0.6 if _invocou else 1.0)
		if dados.get("investida", false) and _golpe_t < 0.0 and _atordoado <= 0.0:
			if _carga >= 0.0:
				_carga += dt
				if _carga < 0.7:   # aviso: para e treme (raspando o chão), virado para o herói
					_carga_dir = dir; anim.play("hurt", 0.2)
					_aplicar_movimento(dt, Vector3.ZERO, alvo_yaw, dist_cam); return
				if _carga < 1.9:
					if not _acertou and dist < dados.alcance * 0.8:
						_acertou = true; heroi.receber_dano(dados.dano, global_position)
					anim.set_state("run")
					_aplicar_movimento(dt, _carga_dir * vel * 3.2, atan2(_carga_dir.x, _carga_dir.z), dist_cam); return
				_carga = -1.0; _espera_ataque = randf_range(1.5, 2.5) * Settings.dif("espera")
				if atacante == self: atacante = null
			elif dist > 4.0 and dist < 13.0 and _espera_ataque <= 0.0 and (atacante == null or atacante == self or not is_instance_valid(atacante)):
				atacante = self; _carga = 0.0; _acertou = false
		if dados.has("ressuscita") and _golpe_t < 0.0 and _atordoado <= 0.5:
			_ress_t -= dt
			if _ress_t <= 0.0:
				_ress_t = dados.ressuscita
				for o in get_tree().get_nodes_in_group("criaturas"):
					var cm := o as Criatura
					if cm.estado == "morto" and cm.tipo.begins_with("mumia") and cm._morto_t > 1.5 and cm.global_position.distance_to(global_position) < 18.0:
						cm.ressuscitar(); anim.play("golpe3", 1.2)
						Events.toast.emit("O sacerdote ergue a múmia de novo! Derrube o sacerdote.", "aviso")
						break
		if dados.has("teleporta") and not dados.has("feitico") and _golpe_t < 0.0 and _atordoado <= 0.5:   # vampiro
			_tele_t -= dt
			if _tele_t <= 0.0 and get_parent().get("pontos_bruxa") != null:
				_teletransportar(); _tele_t = dados.teleporta
		if dados.has("feitico") and _golpe_t < 0.0 and _atordoado <= 0.5:
			_feitico_t -= dt; _tele_t -= dt
			if _conjuro >= 0.0:   # braços erguidos, mão brilhando: aviso de que a magia vem
				_conjuro += dt
				if _mao: _mao.light_energy = _conjuro * 4.0
				if _conjuro >= 0.85:
					_lancar_feitico(); _conjuro = -1.0
					if _mao: _mao.light_energy = 0.0
				_aplicar_movimento(dt, Vector3.ZERO, alvo_yaw, dist_cam); return
			elif dados.has("teleporta") and _tele_t <= 0.0 and get_parent().get("pontos_bruxa") != null:
				_teletransportar(); _tele_t = dados.teleporta * (0.7 if _invocou else 1.0)
			elif _feitico_t <= 0.0 and dist > 2.6:
				_conjuro = 0.0; anim.play("golpe3", 1.6); Audio.sfx("conjuro", global_position + Vector3(0, 1.5, 0), 0.0); _feitico_t = dados.feitico * (0.65 if _invocou else 1.0)
		if _golpe_t >= 0.0:
			_golpe_t += dt
			var f := _golpe_t / dur
			if f < GOLPE_ACERTO * 0.7: quer = dir * (1.2 if tipo == "aranha" else 0.6)   # avança na preparação
			if not _acertou and f >= GOLPE_ACERTO:
				_acertou = true
				var frente := Vector3(sin(_yaw), 0, cos(_yaw))
				if dist < dados.alcance + 0.5 and rad_to_deg(frente.angle_to(dir)) < 70.0:
					heroi.receber_dano(dados.dano, global_position)
			if f >= 1.0:
				_golpe_t = -1.0; _espera_ataque = randf_range(1.2, 2.4) * Settings.dif("espera")
				if atacante == self: atacante = null
		elif _atordoado <= 0.0:
			_espera_ataque -= dt
			var minha_vez := atacante == null or atacante == self or not is_instance_valid(atacante) or not atacante.vivo()
			if minha_vez and _espera_ataque <= 0.0:
				if dados.has("flecha") and dist > dados.alcance:   # arqueiro: fica a uns 7 m e atira
					quer = Vector3(dir.z, 0, -dir.x) * _lado * 0.8 + dir * clampf((dist - 7.0) * 1.5, -1.0, vel)   # recua devagar
				elif dist > dados.alcance: quer = dir * vel
				else:
					atacante = self; _golpe_t = 0.0; _acertou = false
					Audio.sfx("golpe_ar", global_position + Vector3(0, 1.2, 0), -2.0, 0.2)
					anim.play("golpe3" if randf() < dados.pesado else "golpe1", dur)
			else:
				var lado := Vector3(dir.z, 0, -dir.x) * _lado
				var ideal: float = dados.alcance + 1.6
				quer = lado * 1.3 + dir * clampf((dist - ideal) * 1.5, -1.5, vel)
	elif estado == "voltando":
		var d := casa - global_position; d.y = 0
		if d.length() < 0.6: reiniciar()
		else:
			quer = d.normalized() * vel; alvo_yaw = atan2(d.x, d.z)
			vida = minf(dados.vida, vida + dados.vida * 0.2 * dt)
	elif dados.has("patrulha"):
		# anda devagar entre casa e o outro ponto da ronda
		var pv: Vector2 = dados.patrulha
		var destino := casa + Vector3(pv.x, 0, pv.y) if _patrulha_ida else casa
		var d := destino - global_position; d.y = 0
		if d.length() < 0.8: _patrulha_ida = not _patrulha_ida
		else: quer = d.normalized() * vel * 0.32; alvo_yaw = atan2(d.x, d.z)
	else:
		alvo_yaw = casa_yaw
	_aplicar_movimento(dt, quer, alvo_yaw, dist_cam)

func _aplicar_movimento(dt: float, quer: Vector3, alvo_yaw: float, dist_cam: float) -> void:
	_aviso_t = maxf(0.0, _aviso_t - dt)
	velocity.x = quer.x + _empurrao.x; velocity.z = quer.z + _empurrao.z
	_empurrao = _empurrao.move_toward(Vector3.ZERO, 12.0 * dt)
	if dados.get("flutua", false):   # flutua acima do chão de casa, subindo e descendo devagar
		var alvo_y: float = casa.y + dados.get("voo", 0.3) + sin(Time.get_ticks_msec() * 0.002 + casa.x) * 0.12
		velocity.y = (alvo_y - global_position.y) * 3.0
	elif not is_on_floor(): velocity.y -= GRAVIDADE * dt
	else: velocity.y = -1.0
	move_and_slide()
	_yaw = lerp_angle(_yaw, alvo_yaw, 1.0 - exp(-8.0 * dt))
	modelo.rotation.y = _yaw
	# economia: sem sombra de longe; esqueleto parado bem longe
	var sombra := dist_cam < LONGE_SOMBRA and Settings.quality != "baixo"   # no Baixo, inimigos sem sombra
	if sombra != _sombra:
		_sombra = sombra
		for mi in _malhas: (mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var perto := dist_cam < LONGE_ANIM
	if p.has("rig"): (p.rig as Node).set_process(perto)
	if perto:
		var v := Vector2(velocity.x, velocity.z).length()
		anim.set_state("run" if v > 3.2 else ("walk" if v > 0.3 else "idle"))
		anim.update(dt, v / 4.2)

## Bruxa: lança 1 bola de magia (3 em leque na segunda metade da luta) onde o herói está.
func _lancar_feitico() -> void:
	if heroi == null: return
	var origem := global_position + Vector3(0, 1.5, 0) + Vector3(sin(_yaw), 0, cos(_yaw)) * 0.6
	var alvo := heroi.global_position + Vector3(0, 1.0, 0)
	var dir_base := (alvo - origem).normalized()
	for ang in ([0.0] if not _invocou else [-0.28, 0.0, 0.28]):
		Audio.sfx("flecha" if dados.has("flecha") else "feitico", origem, 0.0)
		var f := Feitico.new(); f.heroi = heroi; f.direcao = dir_base.rotated(Vector3.UP, ang); f.flecha = dados.has("flecha"); f.cor = dados.get("cor_magia", f.cor)
		get_parent().add_child(f); f.global_position = origem

## Bruxa: some numa fumaça roxa e aparece em outro canto do porão (longe do herói).
func _teletransportar() -> void:
	var pontos: Array = get_parent().get("pontos_bruxa")
	var melhor: Vector3 = global_position; var md := -1.0
	for pt in pontos:
		var d: float = (pt as Vector3).distance_to(heroi.global_position) + randf() * 3.0
		if d > md and (pt as Vector3).distance_to(global_position) > 2.0: md = d; melhor = pt
	_fumaca(global_position)
	global_position = melhor + Vector3(0, 0.05, 0); velocity = Vector3.ZERO
	_fumaca(global_position)
	if atacante == self: atacante = null

func _fumaca(pos: Vector3) -> void:
	Audio.sfx("fumaca", pos, 0.0)
	var p2 := CPUParticles3D.new(); p2.amount = 18; p2.lifetime = 1.0; p2.one_shot = true; p2.explosiveness = 0.9
	var q := QuadMesh.new(); q.size = Vector2(0.9, 0.9); p2.mesh = q
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_color = Color(0.45, 0.25, 0.6, 0.55); m.vertex_color_use_as_albedo = true
	q.material = m
	p2.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p2.emission_sphere_radius = 0.6
	p2.direction = Vector3.UP; p2.spread = 60.0; p2.initial_velocity_min = 0.5; p2.initial_velocity_max = 1.6; p2.gravity = Vector3(0, 0.6, 0)
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]); p2.color_ramp = g
	get_parent().add_child(p2); p2.global_position = pos + Vector3(0, 1.0, 0); p2.emitting = true
	var l := OmniLight3D.new(); l.light_color = dados.get("cor_magia", Color(0.7, 0.35, 1.0)); l.light_energy = 2.5; l.omni_range = 5.0; p2.add_child(l)
	get_tree().create_timer(1.5, false).timeout.connect(p2.queue_free)

func _voltar() -> void:
	estado = "voltando"; _golpe_t = -1.0
	if is_in_group("alvos"): remove_from_group("alvos")
	if atacante == self: atacante = null
