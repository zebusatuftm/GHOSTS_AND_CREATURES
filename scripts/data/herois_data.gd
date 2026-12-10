class_name HeroisData
## Os 10 heróis da tela de escolha. "pronto" = já tem esqueleto e controle (os outros chegam no Bloco 6).
## "ataque": espada (combo de 3 golpes) | flecha | fogo (tiros, Bloco 6); "vida": vida máxima; "poder": ver Poderes.
const LISTA := [
	{"id": "guerreiro_6", "nome": "Cavaleiro", "estilo": "Corpo a corpo", "pronto": true, "ataque": "espada", "vida": 100.0,
		"texto": "Armadura pesada e espada longa. Resiste bem aos golpes e derruba inimigos com um combo de três cortes."},
	{"id": "guerreira", "nome": "Assassina da Katana", "estilo": "Corpo a corpo", "pronto": false,
		"texto": "Rápida e silenciosa: golpes velozes de katana e esquiva longa."},
	{"id": "apartano", "nome": "Gladiador", "estilo": "Corpo a corpo", "pronto": false,
		"texto": "Veterano das arenas: escudo para bloquear e lança para manter distância."},
	{"id": "templario", "nome": "Templário", "estilo": "Corpo a corpo", "pronto": false,
		"texto": "Guerreiro da fé: martelo pesado e bênção que afasta os mortos."},
	{"id": "viking_2", "nome": "Viking", "estilo": "Corpo a corpo", "pronto": false,
		"texto": "Fúria do norte: machado de duas mãos e grito de guerra que atordoa."},
	{"id": "elfa_4", "nome": "Elfa Arqueira", "estilo": "À distância", "pronto": true, "ataque": "flecha", "vida": 85.0,
		"poder": "visao", "texto": "Flechas precisas de longe; [F] Visão élfica: enxerga criaturas escondidas na escuridão."},
	{"id": "guerreiro_3", "nome": "Caçador", "estilo": "À distância", "pronto": false,
		"texto": "Arco curto e armadilhas: caça monstros antes que eles se aproximem."},
	{"id": "guerreira_2", "nome": "Ágil das Facas", "estilo": "À distância", "pronto": false,
		"texto": "Facas de arremesso em leque e cambalhotas acrobáticas."},
	{"id": "Elfo", "nome": "Mago de Fogo", "estilo": "Magia", "pronto": true, "ataque": "fogo", "vida": 75.0,
		"poder": "muralha", "texto": "Bolas de fogo que explodem; [F] muralha de chamas. Frágil, mas devastador."},
	{"id": "Guerreiro", "nome": "Paladino da Luz", "estilo": "Magia", "pronto": false,
		"texto": "Luz sagrada que cura e queima fantasmas; protege quem está perto."},
]

static func por_id(id: String) -> Dictionary:
	for h in LISTA:
		if h.id == id: return h
	return {}
