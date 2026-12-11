class_name MoradoresData
## Moradores do vilarejo (Prompt 2.2). Quem veio de braços abertos ganhou esqueleto (tools/modelos/juntas_auto.py +
## esqueleto.py → assets/personagens/) e anda; os outros ficam numa pose (assets/modelos/npcs/).
## rota: pontos por onde anda (para em cada um alguns segundos). junto: anda ao lado de outro morador (casal).
## falas: por clima ("dia", "entardecer", "noite", "maldicao"); se faltar, usa "dia".
## missao: missão que a conversa entrega (Missoes); fala_missao: o que diz depois de entregar.

const LISTA := [
	{"id": "cavaleiro_8", "nome": "Capitão Rodrigo", "papel": "capitão da guarda", "anda": false,
		"pos": Vector3(-1.9, 0, 19.2), "rot": 160.0, "missao": "treino",
		"falas": {"dia": [
			"Então você é o forasteiro que veio pela estrada do sul. Chegou numa hora difícil.",
			"Desde que a expedição voltou daquele túmulo, coisas estranhas rondam o vilarejo à noite.",
			"Antes de mandar alguém para a floresta, quero ver como você luta.",
			"Dois saqueadores foram pegos roubando a feira. Estão presos no campo de treino, depois da taverna. Enfrente-os — sem matar."]},
		"fala_missao": ["Vá ao campo de treino, depois da taverna, a sudeste. Mostre do que é capaz."]},
	{"id": "cavaleiro", "nome": "Guarda Tomé", "papel": "guarda do portão", "anda": true,
		"rota": [Vector3(3.0, 0, 26.5), Vector3(-2.5, 0, 27.5)],
		"falas": {"dia": ["Portão sul, tudo calmo.", "Calmo demais, se quer saber. Nem os corvos cantam mais."]}},
	{"id": "GUERREIRO_2", "nome": "Guarda Martim", "papel": "guarda do vilarejo", "anda": true,
		"rota": [Vector3(0.0, 0, 4.0), Vector3(1.0, 0, -6.0), Vector3(4.6, 0, -7.0), Vector3(5.0, 0, 2.5)],
		"falas": {"dia": [
			"A maldição? Dizem que começou quando abriram o túmulo do deserto.",
			"Um feiticeiro sem cabeça guarda aquele lugar. E algo pior dorme no trono, lá dentro.",
			"Aqui no vilarejo ainda estamos seguros. De dia, pelo menos."]}},
	{"id": "cavaleiro_r", "nome": "Guarda Duarte", "papel": "guarda (casal com Inês)", "anda": false,
		"pos": Vector3(-1.4, 0, 0.6), "rot": 60.0,
		"falas": {"dia": ["Eu e a Inês patrulhamos a praça e a jaula do prisioneiro.",
			"Se precisar de trabalho, olhe o quadro de avisos perto do poço."]}},
	{"id": "guarda", "nome": "Guarda Inês", "papel": "guarda (casal com Duarte)", "anda": false,
		"pos": Vector3(-0.3, 0, 1.4), "rot": -120.0,
		"falas": {"dia": ["Não chegue perto da jaula sem um guarda.", "O homem lá dentro não é mais o mesmo desde que voltou da expedição."]}},
	{"id": "npc_monge", "nome": "Irmão Bento", "papel": "monge da igreja", "anda": false,
		"pos": Vector3(-0.3, 0, -12.0), "rot": 0.0, "missao": "floresta",
		"fala_missao": ["O Druida da floresta foi o primeiro a cair. Liberte a floresta, e a maldição perde força.",
			"Leve a lanterna sempre cheia. Lá dentro, a escuridão tem dentes."],
		"falas": {"dia": [
			"Que a luz te acompanhe, viajante.",
			"Há muito tempo, um feiticeiro serviu ao senhor dos mortos do deserto. Perdeu a cabeça — e a alma — nesse serviço.",
			"Quando a expedição abriu o túmulo, acordou os dois. A maldição se espalha a partir da floresta.",
			"Se o capitão confiar em você, volte aqui. Precisarei de alguém corajoso para ir até o Druida."]}},
	{"id": "npc_13", "nome": "Dona Clara", "papel": "dona da taverna", "anda": true,
		"rota": [Vector3(5.4, 0, 16.8), Vector3(6.0, 0, 19.0), Vector3(4.6, 0, 20.6)], "escala": 0.94,
		"falas": {"dia": [
			"Bem-vindo à Taverna do Poço! Sopa quente cura qualquer cansaço.",
			"Meu marido, o Gaspar, é o coveiro. Anda trabalhando demais lá no cemitério, atrás da igreja.",
			"Boatos? Dizem que um nobre estrangeiro anda fazendo perguntas pelo vilarejo à noite..."]}},
	{"id": "npc_10", "nome": "Gaspar", "papel": "coveiro", "anda": false,
		"pos": Vector3(-3.6, 0, -15.2), "rot": 35.0,
		"falas": {"dia": [
			"Mais uma cova esta semana. Ninguém sabe do que o velho Abel morreu.",
			"Tenho a chave do cemitério. Por enquanto, ninguém precisa entrar lá.",
			"A Clara se preocupa comigo. Diga a ela que volto antes de escurecer."]}},
	{"id": "viking", "nome": "Ragnar", "papel": "mercenário da expedição", "anda": true,
		"rota": [Vector3(4.2, 0, 23.6), Vector3(7.2, 0, 24.2)],
		"falas": {"dia": [
			"Eu estava lá. Na pirâmide. Vi os mortos se levantarem com um gesto daquele... daquela coisa com cabeça de chacal.",
			"Dica de quem sobreviveu: não lute com tudo. Às vezes, correr é a melhor arma.",
			"E nunca, nunca deixe sua lanterna apagar."]}},
	{"id": "guerreiro_bonito", "nome": "Sir Aurélio", "papel": "líder da expedição", "anda": true, "missao": "piramide",
		"fala_missao": ["A estrada do deserto começa na placa ao lado da trilha da floresta.", "O exército dele acampou na frente da pirâmide. E cuidado com o gigante de fogo: ninguém vence aquilo. Passe escondido."],
		"rota": [Vector3(1.6, 0, 7.4), Vector3(-0.2, 0, 3.2), Vector3(2.0, 0, 1.2)],
		"falas": {"dia": [
			"Fui eu quem liderou a expedição. Fui eu quem mandou abrir aquela porta.",
			"Queríamos ouro. Trouxemos uma maldição.",
			"Se você vai mesmo atrás do Feiticeiro, leve meus mapas. Um dia vou ter coragem de ir junto."]}},
	{"id": "guerreiro_5", "nome": "Mestre Ferro", "papel": "ferreiro", "anda": false,
		"pos": Vector3(14.6, 0, -4.6), "rot": -120.0, "missao": "ferreiro",
		"falas": {"dia": [
			"Essa espada aí é de lata! Com ela você não corta nem manteiga.",
			"Traga-me ferro antigo — dizem que há armaduras velhas na floresta — e eu forjo algo decente."]},
		"fala_missao": ["Ferro antigo. Na floresta. Não esqueça."]},
	{"id": "sparta", "nome": "Prisioneiro", "papel": "prisioneiro amaldiçoado", "anda": false,
		"pos": Vector3(13.6, 0, 2.6), "rot": -100.0,
		"falas": {"dia": ["...", "Ele... me chama... do deserto...", "Não abram... a porta..."]}},
	{"id": "npc_1", "nome": "Seu Joaquim", "papel": "moleiro", "anda": true,
		"rota": [Vector3(8.0, 0, -8.6), Vector3(12.0, 0, -9.6), Vector3(9.4, 0, -6.2)],
		"falas": {"dia": [
			"Lá do moinho, no alto do morro, eu vejo a floresta inteira.",
			"Toda noite a neblina avança um pouco mais. Já chegou no riacho."]}},
	{"id": "npc_2", "nome": "Lucas", "papel": "jovem (noivo da Ana)", "anda": true, "missao": "cabana",
		"fala_missao": ["A cabana fica além do pântano. Siga a placa ao lado da trilha da floresta.", "Traga a Ana de volta. Por favor."],
		"rota": [Vector3(1.0, 0, 13.4), Vector3(6.0, 0, 12.8), Vector3(5.6, 0, 7.8), Vector3(1.4, 0, 8.2)],
		"falas": {"dia": ["Eu e a Ana vamos casar na primavera!", "Se a maldição deixar, né."]}},
	{"id": "npc_3", "nome": "Ana", "papel": "jovem (noiva do Lucas)", "anda": true, "junto": "npc_2", "escala": 0.93,
		"falas": {"dia": ["O Lucas fala do casamento o tempo todo.", "Às vezes sonho com uma mulher de branco me chamando da floresta..."]}},
	{"id": "npc_4", "nome": "Dona Rosa", "papel": "padeira", "anda": true,
		"rota": [Vector3(-1.4, 0, 9.0), Vector3(-1.0, 0, 14.6)], "escala": 0.94,
		"falas": {"dia": ["Pão fresquinho! O Pedro está na barraca, fale com ele.", "Farinha está acabando. O moinho trabalha pouco com esse medo todo."]}},
	{"id": "npc_7", "nome": "Pedro", "papel": "padeiro (barraca da feira)", "anda": false,
		"pos": Vector3(-1.9, 0, 11.6), "rot": 95.0,
		"falas": {"dia": ["Pão, queijo e maçãs! Tudo da fazenda do Tiago e do Davi.", "A Rosa faz o melhor pão de três vilarejos."]}},
	{"id": "npc_5", "nome": "Henrique", "papel": "vizinho da igreja", "anda": true,
		"rota": [Vector3(1.2, 0, -8.4), Vector3(4.8, 0, -8.6), Vector3(4.8, 0, -4.2), Vector3(1.2, 0, -4.0)],
		"falas": {"dia": ["Moramos perto do cemitério. Fomos os primeiros a ver a neblina verde.", "Desde então, a Marta não dorme direito."]}},
	{"id": "npc_6", "nome": "Marta", "papel": "vizinha da igreja", "anda": true, "junto": "npc_5", "escala": 0.93,
		"falas": {"dia": ["Ouvi passos no cemitério. De gente que não respira.", "O Irmão Bento diz que é só o vento. Não é."]}},
	{"id": "npc_12", "nome": "Davi", "papel": "fazendeiro", "anda": true,
		"rota": [Vector3(-4.4, 0, 21.0), Vector3(-5.0, 0, 28.0), Vector3(-1.0, 0, 30.5)],
		"falas": {"dia": ["A fazenda fica logo na saída do vilarejo.", "As vacas não querem pastar perto da floresta. Bicho sente as coisas."]}},
	{"id": "npc_11", "nome": "Tiago", "papel": "mensageiro", "anda": true, "junto": "npc_12",
		"falas": {"dia": ["Levo recados entre os vilarejos. Ou levava.", "A estrada da floresta virou caminho de ninguém."]}},
]

## Falas das outras visitas (Prompt 2.4). Quem não está aqui repete as do dia.
const FALAS_CLIMA := {
	"cavaleiro_8": {
		"entardecer": ["Você voltou da floresta! Mas olhe em volta... a neblina veio junto.", "A filha do velho Abel, a Ana, sumiu ontem à tarde. O Lucas está desesperado."],
		"noite": ["Fique perto das luzes. Os mortos andam pelo cemitério.", "Meus guardas não dão conta. O vilarejo depende de você agora."],
		"maldicao": ["Este é o fim, se você falhar.", "Vá à pirâmide. Nós seguramos o portão o quanto der."]},
	"npc_monge": {
		"entardecer": ["A floresta respira de novo, mas o mal mudou de casa.", "Há uma cabana abandonada além do pântano. A Bruxa guarda lá o que roubou do túmulo."],
		"noite": ["Os moradores estão dentro da igreja comigo. Aqui eles ficam a salvo.", "O padre... o nosso velho padre... não é mais o mesmo. Cuidado se o vir."],
		"maldicao": ["Rezo por você. Vá, e traga a luz de volta."]},
	"npc_2": {
		"entardecer": ["A Ana sumiu! Ela falava de uma mulher de branco na floresta...", "Por favor, se encontrar a Ana, traga ela de volta."],
		"noite": ["Procurei a Ana a noite inteira. Ouvi alguém cantando perto da cabana.", "Não desisto dela."],
		"salva": ["Você trouxe a Ana de volta! Não tenho como pagar isso.", "Fique com isto no coração: aqui você sempre terá amigos."]},
	"npc_3": {
		"salva": ["A Bruxa falava de um Feiticeiro sem cabeça e de uma pirâmide no deserto.", "Obrigada por me salvar. Tome cuidado lá."]},
	"npc_13": {
		"entardecer": ["Gaspar não voltou do cemitério. Já devia ter chegado...", "Fecho a taverna cedo hoje. Ninguém quer ficar na rua."],
		"noite": ["Fique um pouco, aqui tem fogo e sopa.", "Lá fora... ouvi arranhões na porta."]},
	"GUERREIRO_2": {
		"entardecer": ["A neblina chegou ao portão norte. Ontem não estava aqui."],
		"noite": ["Zumbis no cemitério. Antes eram nossos vizinhos."],
		"maldicao": ["Está tudo verde... até o ar tem gosto de túmulo."]},
	"viking": {
		"entardecer": ["Eu avisei. Isso só começou.", "Mantenha a lanterna cheia. A noite vem aí."],
		"noite": ["Vi um nobre de capa vermelha perto da igreja. Ninguém viaja à noite assim por acaso."]},
}
