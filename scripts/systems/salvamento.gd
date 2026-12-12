class_name Salvamento
## Salvamento do jogo (pedido do usuário): só salva ao abrir o Baú das Almas, que existe um em cada fase
## (vilarejo, floresta, cabana e pirâmide). Nada é salvo automaticamente. Um único arquivo JSON em user://save.json.
## "Continuar" no menu leva o herói de volta à frente do último baú aberto, com o progresso daquele momento.

const CAMINHO := "user://save.json"
const VERSAO := 1
const FASES := ["vilarejo", "floresta", "cabana", "piramide"]

static func existe() -> bool:
	return FileAccess.file_exists(CAMINHO)

## Guarda o progresso. `fase` é uma das FASES; o herói reaparece na frente do baú dessa fase.
static func salvar(fase: String, heroi: Heroi) -> bool:
	var dados := {
		"versao": VERSAO,
		"fase": fase,
		"heroi": heroi.nome_heroi,
		"pocoes": heroi.pocoes,
		"missoes": Missoes.estado.duplicate(),
		"derrotados": Missoes.derrotados.duplicate(),
		"final_visto": Missoes.final_visto,
		"cenas_vistas": Cinematica.vistas.duplicate(),
		"data": Time.get_datetime_string_from_system(false, true),
	}
	var f := FileAccess.open(CAMINHO, FileAccess.WRITE)
	if f == null:
		push_warning("Não foi possível salvar: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(dados, "\t"))
	f.close()
	return true

## Lê o arquivo. Devolve {} se não existir ou estiver estragado.
static func ler() -> Dictionary:
	if not existe(): return {}
	var f := FileAccess.open(CAMINHO, FileAccess.READ)
	if f == null: return {}
	var d = JSON.parse_string(f.get_as_text()); f.close()
	if not (d is Dictionary) or not d.has("fase") or not d.has("heroi") or not (String(d.fase) in FASES):
		push_warning("Arquivo de salvamento inválido; ignorado.")
		return {}
	return d

## Põe de volta o progresso guardado (missões, vilões vencidos, cenas vistas). Chamar antes de abrir a fase.
static func restaurar(d: Dictionary) -> void:
	Missoes.reiniciar()
	var est: Dictionary = d.get("missoes", {})
	for id in est: Missoes.estado[id] = String(est[id])
	Missoes._atualizar()
	Missoes.derrotados.clear()
	var der: Dictionary = d.get("derrotados", {})
	for k in der: Missoes.derrotados[k] = der[k]
	Missoes.final_visto = bool(d.get("final_visto", false))
	Cinematica.vistas.clear()
	var vis: Dictionary = d.get("cenas_vistas", {})
	for k in vis: Cinematica.vistas[k] = vis[k]

static func apagar() -> void:
	if existe(): DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))

## Texto curto para o menu: "Floresta — 12/12 21:40".
static func resumo() -> String:
	var d := ler()
	if d.is_empty(): return ""
	var nomes := {"vilarejo": "Vilarejo", "floresta": "Floresta", "cabana": "Cabana", "piramide": "Pirâmide"}
	var data := String(d.get("data", "")).replace("T", " ")
	var quando := ""
	if data.length() >= 16: quando = "%s/%s %s" % [data.substr(8, 2), data.substr(5, 2), data.substr(11, 5)]
	return "%s — %s" % [nomes.get(d.fase, d.fase), quando]
