class_name HeroisData
## Os 10 heróis da tela de escolha. "pronto" = já tem esqueleto e controle.
## "ataque": corpo a corpo (Heroi.COMBOS: espada, katana, lanca, espadao, machado) ou tiro (Heroi.TIROS: flecha,
## flecha_curta, faca, fogo, luz); "vida": vida máxima; "poder": ver Poderes.
const LISTA := [
	{"id": "guerreiro_6", "nome": "Cavaleiro", "estilo": "Corpo a corpo", "pronto": true, "ataque": "espada", "vida": 100.0,
		"texto": "Armadura pesada e espada longa. Resiste bem aos golpes e derruba inimigos com um combo de três cortes."},
	{"id": "guerreira", "nome": "Assassina da Katana", "estilo": "Corpo a corpo", "pronto": true, "ataque": "katana", "vida": 85.0,
		"poder": "corte", "texto": "Rápida e silenciosa: golpes velozes de katana; [F] Corte relâmpago: atravessa os inimigos cortando todos."},
	{"id": "apartano", "nome": "Gladiador", "estilo": "Corpo a corpo", "pronto": true, "ataque": "lanca", "vida": 110.0,
		"poder": "escudo", "texto": "Veterano das arenas: lança de longo alcance; [F] Escudo: por 5 s recebe só um quinto do dano."},
	{"id": "templario", "nome": "Templário", "estilo": "Corpo a corpo", "pronto": true, "ataque": "espadao", "vida": 120.0,
		"poder": "bencao", "texto": "Guerreiro da fé: espada pesada; [F] Bênção: empurra e fere tudo em volta, o dobro nos mortos-vivos."},
	{"id": "viking_2", "nome": "Viking", "estilo": "Corpo a corpo", "pronto": true, "ataque": "machado", "vida": 115.0,
		"poder": "grito", "texto": "Fúria do norte: machado pesado; [F] Grito de guerra: atordoa as criaturas em volta por 3 s."},
	{"id": "elfa_4", "nome": "Elfa Arqueira", "estilo": "À distância", "pronto": true, "ataque": "flecha", "vida": 85.0,
		"poder": "visao", "texto": "Flechas precisas de longe; [F] Visão élfica: enxerga criaturas escondidas na escuridão."},
	{"id": "guerreiro_3", "nome": "Caçador", "estilo": "À distância", "pronto": true, "ataque": "flecha_curta", "vida": 90.0,
		"poder": "armadilha", "texto": "Arco curto de tiro rápido; [F] Armadilha: prende a criatura que pisar nela e a fere."},
	{"id": "guerreira_2", "nome": "Ágil das Facas", "estilo": "À distância", "pronto": true, "ataque": "faca", "vida": 80.0,
		"poder": "chuva", "texto": "Três facas de arremesso em leque; [F] Chuva de facas: oito facas para todos os lados."},
	{"id": "Elfo", "nome": "Mago de Fogo", "estilo": "Magia", "pronto": true, "ataque": "fogo", "vida": 75.0,
		"poder": "muralha", "texto": "Bolas de fogo que explodem; [F] muralha de chamas. Frágil, mas devastador."},
	{"id": "Guerreiro", "nome": "Paladino da Luz", "estilo": "Magia", "pronto": true, "ataque": "luz", "vida": 95.0,
		"poder": "luz_sagrada", "texto": "Raios de luz que queimam o dobro nos fantasmas; [F] Luz sagrada: cura 40 e fere tudo em volta."},
]

static func por_id(id: String) -> Dictionary:
	for h in LISTA:
		if h.id == id: return h
	return {}
