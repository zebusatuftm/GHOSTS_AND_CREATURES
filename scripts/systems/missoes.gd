class_name Missoes
## Missões do jogo (Prompt 2.2): quem dá, estado e texto. Estados: "bloqueada" (ainda não aparece), "disponivel"
## (no quadro / com quem dá), "ativa" (aceita) e "concluida". Guardado em variáveis estáticas (dura o jogo todo).

const DADOS := {
	"treino": {"titulo": "Treino com os saqueadores", "quem": "Capitão Rodrigo",
		"texto": "Vencer os dois saqueadores presos no campo de treino, depois da taverna, a sudeste (sem matá-los)."},
	"floresta": {"titulo": "A floresta amaldiçoada", "quem": "Irmão Bento", "requer": "treino",
		"texto": "Entrar na floresta e libertá-la do Druida Corrompido."},
	"ferreiro": {"titulo": "Ferro antigo", "quem": "Mestre Ferro",
		"texto": "Achar ferro antigo (armaduras velhas) na floresta e levar ao ferreiro."},
	"prisioneiro": {"titulo": "O prisioneiro da jaula", "quem": "Guarda Inês", "requer": "floresta",
		"texto": "Descobrir o que aconteceu com o homem preso na jaula."},
	"cabana": {"titulo": "A noiva desaparecida", "quem": "Lucas", "requer": "floresta",
		"texto": "Achar a Ana na cabana abandonada além do pântano e enfrentar a Bruxa que vive no porão."},
	"piramide": {"titulo": "A cabeça do Feiticeiro", "quem": "Sir Aurélio", "requer": "cabana",
		"texto": "Atravessar o acampamento no deserto, entrar na pirâmide e acabar com o Feiticeiro sem Cabeça e com Anúbis."},
}
const ORDEM := ["treino", "floresta", "ferreiro", "prisioneiro", "cabana", "piramide"]

static var estado := {}
static var derrotados := {}      # vilões que não voltam (vampiro e padre do vilarejo, quando vencidos)
static var final_visto := false   # cena final (vilarejo ao amanhecer depois de vencer Anúbis) já mostrada

static func reiniciar() -> void:
	estado.clear(); derrotados.clear(); final_visto = false; Cinematica.vistas.clear()
	for id in ORDEM: estado[id] = "disponivel"
	_atualizar()

static func _atualizar() -> void:
	for id in ORDEM:
		var req: String = DADOS[id].get("requer", "")
		if req != "" and estado.get(req, "") != "concluida" and estado[id] == "disponivel": estado[id] = "bloqueada"
		elif req != "" and estado.get(req, "") == "concluida" and estado[id] == "bloqueada": estado[id] = "disponivel"

static func de(id: String) -> String:
	if estado.is_empty(): reiniciar()
	return estado.get(id, "")

## Aceita a missão se ela estiver disponível. Retorna true se passou a ser ativa agora.
static func aceitar(id: String) -> bool:
	if de(id) != "disponivel": return false
	estado[id] = "ativa"
	Events.toast.emit("Nova missão: " + DADOS[id].titulo, "missao")
	return true

static func concluir(id: String) -> void:
	if de(id) == "": return
	estado[id] = "concluida"; _atualizar()
	Events.toast.emit("Missão concluída: " + DADOS[id].titulo, "missao")

## Clima do vilarejo pela história (Prompt 2.4/3.1): escurece a cada fase vencida.
static func clima_vilarejo() -> String:
	if de("piramide") == "concluida": return "amanhecer"
	if de("cabana") == "concluida": return "noite"
	if de("floresta") == "concluida": return "entardecer"
	return "dia"
