class_name FalasHerois
## Falas curtas dos 10 heróis (Prompt 7.2, pedido do usuário): cada um com voz própria (tools/vozes/gerar_vozes.py).
## poder: ao usar o poder (tecla F) · dor: golpe forte ou pouca vida · chefe: na cena de chegada de um chefe ·
## vitoria: na cena da queda do chefe · morte: ao cair.
## Cada frase é única (o arquivo de voz é o md5 do texto).

const FALAS := {
	"guerreiro_6": {   # Cavaleiro: firme, honrado
		"dor": ["Isso doeu... mas não vou cair!", "A armadura aguenta. Eu também."],
		"chefe": ["Pela honra do vilarejo, eu não recuo!", "Então é você quem espalha essa maldição."],
		"vitoria": ["Acabou. Que descanse em paz.", "Mais um mal derrubado pela espada."],
		"morte": ["Ainda... não..."]},
	"guerreira": {   # Assassina da Katana: fria, rápida
		"poder": ["Rápido demais para você.", "Um corte. Basta um."],
		"dor": ["Tch. Fui lenta.", "Não vou errar de novo."],
		"chefe": ["Fale enquanto pode. Minha lâmina não espera.", "Você tem um pescoço? Ótimo."],
		"vitoria": ["Silêncio. Como eu gosto.", "Limpo e rápido."],
		"morte": ["Fui... descuidada..."]},
	"apartano": {   # Gladiador: veterano das arenas, orgulhoso
		"poder": ["Escudo erguido!", "Venha, bata mais forte!"],
		"dor": ["Já levei golpe pior na arena!", "Ha! É só isso?"],
		"chefe": ["Uma plateia de mortos? Vou dar um bom espetáculo.", "Enfrentei leões maiores que você."],
		"vitoria": ["E o povo vai ao delírio!", "Mais uma vitória para contar."],
		"morte": ["A arena... venceu..."]},
	"templario": {   # Templário: guerreiro da fé, solene
		"poder": ["Que a luz me guarde!", "Afaste-se, criatura das trevas!"],
		"dor": ["Minha fé é mais forte que a dor.", "Senhor, dai-me forças."],
		"chefe": ["Criatura maldita, volte ao abismo de onde saiu!", "A luz não teme a sua escuridão."],
		"vitoria": ["Que sua alma encontre paz.", "A luz prevalece."],
		"morte": ["Perdoai... a minha fraqueza..."]},
	"viking_2": {   # Viking: fúria do norte, barulhento
		"poder": ["Rrraaah! Para trás!", "Ouçam o grito do norte!"],
		"dor": ["Ha! Faz cócegas!", "Agora você me deixou bravo!"],
		"chefe": ["Finalmente, um inimigo digno do meu machado!", "Hoje alguém vai para o salão dos mortos. Não serei eu!"],
		"vitoria": ["Alguém traga hidromel!", "Bom combate! Quem é o próximo?"],
		"morte": ["Os deuses... me chamam..."]},
	"elfa_4": {   # Elfa Arqueira: calma, atenta
		"poder": ["Vejo vocês... todos vocês.", "Nada se esconde dos meus olhos."],
		"dor": ["Preciso manter distância.", "Ai! Esse chegou perto demais."],
		"chefe": ["A floresta inteira chora por sua causa.", "Uma flecha para cada mal que você causou."],
		"vitoria": ["Minha flecha encontrou o caminho.", "Que a floresta volte a cantar."],
		"morte": ["As estrelas... se apagam..."]},
	"guerreiro_3": {   # Caçador: prático, rústico
		"poder": ["Armadilha armada.", "Pise aqui, bicho."],
		"dor": ["Esse bicho morde forte!", "Hora de recuar e mirar melhor."],
		"chefe": ["Já cacei feras grandes. Você é só mais uma.", "Fique paradinho aí..."],
		"vitoria": ["Caça abatida.", "Esse troféu vai para a parede da taverna."],
		"morte": ["Virei... a caça..."]},
	"guerreira_2": {   # Ágil das Facas: atrevida, brincalhona
		"poder": ["Chuva de facas!", "Quem quer uma lâmina?"],
		"dor": ["Ei! Isso foi falta!", "Ai, ai! Preciso ser mais rápida."],
		"chefe": ["Uau, que feio! Vamos ver se você é rápido.", "Tenho uma faca com o seu nome."],
		"vitoria": ["Nem suei!", "Alguém viu minha faca preferida?"],
		"morte": ["Não... era o meu dia..."]},
	"Elfo": {   # Mago de Fogo: sábio, intenso
		"poder": ["Que as chamas se ergam!", "Queimem!"],
		"dor": ["Minha magia não protege de tudo...", "Preciso de um instante para me recompor."],
		"chefe": ["Sinto o poder escuro em você. Mas o fogo purifica.", "Já li sobre criaturas como você. Nenhuma sobreviveu ao fogo."],
		"vitoria": ["Cinzas. Como deve ser.", "O fogo cumpriu seu papel."],
		"morte": ["A chama... se apaga..."]},
	"Guerreiro": {   # Paladino da Luz: protetor, gentil
		"poder": ["Luz sagrada, cure-nos!", "Que a luz desça sobre nós!"],
		"dor": ["A luz me sustenta.", "Ainda estou de pé."],
		"chefe": ["Em nome da luz, eu vou libertar este lugar!", "Nenhuma maldição resiste à luz."],
		"vitoria": ["A escuridão recua.", "Este lugar está livre agora."],
		"morte": ["A luz... me espera..."]},
}

static var _ultima := {}   # categoria -> tempo (ms) da última fala (não repetir em seguida)

## Escolhe uma frase do herói para a categoria (vazio se não houver).
static func frase(heroi_id: String, categoria: String) -> String:
	var l: Array = FALAS.get(heroi_id, {}).get(categoria, [])
	return l[randi() % l.size()] if not l.is_empty() else ""

static func nome(heroi_id: String) -> String:
	var d := HeroisData.por_id(heroi_id)
	return d.get("nome", "Herói")

## Fala durante o jogo (legenda curta em cima + voz), com intervalo mínimo e chance, para não cansar.
static func dizer(heroi_id: String, categoria: String, intervalo := 8.0, chance := 1.0) -> void:
	var agora := Time.get_ticks_msec()
	if agora - int(_ultima.get(categoria, -100000)) < intervalo * 1000.0 or randf() > chance: return
	if Audio.falando(): return   # não corta uma conversa
	var t := frase(heroi_id, categoria)
	if t == "": return
	_ultima[categoria] = agora
	Events.toast.emit("%s: %s" % [nome(heroi_id), t], "fala")
	Audio.falar(t)
