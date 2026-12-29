extends Node
## Raiz do jogo: carrega a cena, pausa, reinicia e ajusta a qualidade.

var ui := Interface.new()
var cena: Node3D
var qual_cena := -1             # 0 floresta, 1 vale, 2 area de teste, 3 sala do gerador, 4 acampamento (treino), 5 aldeia, 6 cerca, 7 planicie, 8 cidade, 9 centro, 10 central, 11 sirene, 12 pantano, 13 submerso, 14 dentro, 15 nuvens, 16 antenas, 17 abrigo, 18 complexo, 19 nucleo, 20 travessia (secundaria, sai do mirante velho), 21 silencio (a escolha), 22 epilogo, 23 vespera (secundaria Antes do Silencio), 24 luzes, 25 migracao (secundaria, sai da barraca de Iris), 26 chamada (secundaria, sai da Cidade), 27 carga (secundaria, sai da Estrada Reta), 28 garganta (secundaria, sai da aldeia), 29 patio da cerca, 30 estacao do morro, 31 vale das fendas, 32 passagem da manada (secundarias), 33 centro de visitantes (entre a sirene e o navio), 34 navio (entre o centro de visitantes e o pantano), 35 drenagem (entre o curral e a montanha), 36 mata em chamas (entre o abrigo e o Complexo), 37 lago gelado (secundaria, sai do planalto das antenas), 38 vale da brigada (secundaria, sai do abrigo de Lia), 39 ilha das marcas (secundaria, sai do pantano), 40 observatorio da aurora (secundaria, sai da Floresta)
const PROXIMA := [3, 5, 0, 1, 6, 7, 0, 8, 9, 10, 11, 33, 13, 14, 35, 16, 17, 36, 19, 21, 0, 22, 2, 5, 0, 0, 8, 7, 5, 7, 8, 5, 7, 34, 12, 41, 18, 16, 17, 12, 0, 15]
var direto := false              # os testes pulam a tela inicial
var _demo := false               # partida curta que nao grava nada
var _de_verdade := {}            # caderno e dificuldade de quem abriu a demo
var qual := 1:
	get: return Opcoes.v.qualidade
	set(n): Opcoes.v.qualidade = n
var viagem := {}                # estado da floresta enquanto ele esta dentro do posto
var _voltando := false
var _conta := 0.0
var _apagar := 0                # quando o primeiro Delete foi apertado
var _leva := {}                 # mochila de quem volta da aldeia para a floresta
var _viajando := false           # de um lugar ao outro, pelo bondinho ou pelo mapa
var _treinou := false           # acabou de sair do treino: nao repete a lista de teclas

func _ready() -> void:
	ui.mapa.ir.connect(func(c: int, p: Vector2) -> void:
		_mapa(false)
		_ir(c, p))
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	add_child(ui)
	Diario.onde = func() -> String:
		if not is_instance_valid(cena):
			return "tela inicial"
		return "cena %d %s  em %s  segue %s" % [qual_cena, "pausa" if get_tree().paused else "", cena.davi.global_position.round() if cena.get("davi") else "", Missoes.seguida]
	Missoes.mudou.connect(func(id: String, _a: String) -> void: Diario.anotar("tarefa %s passo %s" % [id, Missoes.passo.get(id, "")]))
	Missoes.gravar = true
	Opcoes.mudou.connect(func(k: String) -> void:
		if k in ["", "qualidade"] and is_instance_valid(cena):
			_qualidade())
	if qual_cena < 0 and not direto:
		_inicio()
		return
	if qual_cena < 0:
		_onde_parou()
	abrir()
	if not Nivel.escolhido:
		_dificuldade(false)

## Quem ja treinou continua de onde parou.
func _onde_parou() -> void:
	qual_cena = Missoes.partida.get("cena", 0 if Missoes.feita("cerca") or Missoes.passo["principal"] > 0 else 6) if Treino.feito() else 4

## A tela inicial: continuar, novo jogo, jogo salvo ou demo. Aqui nao ha cena nenhuma carregada.
func _inicio() -> void:
	_sair_da_demo()
	if is_instance_valid(cena):
		get_viewport().disable_3d = true
		cena.queue_free()
		await cena.tree_exited
	cena = null
	viagem = {}
	_leva = {}
	_voltando = false
	_treinou = false
	ui.limpar()
	ui.escolha.capa = load("res://texturas/capa.jpg")
	_mostrar_inicio(0)

func _mostrar_inicio(em: int) -> void:
	var l := []
	var faz := []
	if _tem_partida():
		l.append([tr("Continuar"), "%s    %s    %d%%    %s" % [tr("Automático"), tr(_lugar_guardado()), Missoes.porcento(), tr(Nivel.NOMES[Nivel.atual])]])
		faz.append(func() -> void:
			_onde_parou()
			_partir())
	l.append([tr("Novo jogo"), tr("Do começo, com o treino. Os jogos salvos ficam guardados.")])
	faz.append(func() -> void: _dificuldade(true, _pedir_nome.bind(true)))
	if range(Partidas.QUANTAS + 1).any(func(n: int) -> bool: return not Partidas.ler(n).is_empty()):
		l.append([tr("Abrir jogo salvo"), tr("Os que você salvou e o automático, separados.")])
		faz.append(_jogos)
	l.append([tr("Demo"), tr("Direto para a floresta, com a mochila cheia. Não grava nada.")])
	faz.append(func() -> void: _dificuldade(true, _comecar_demo))
	if _tem_partida():
		l.append([tr("Seu nome: %s") % (Missoes.nome if Missoes.nome != "" else "Davi"), tr("Como os outros chamam você nesta história.")])
		faz.append(_pedir_nome.bind(false))
	l.append([tr("Idioma: %s") % Idioma.NOMES[Idioma.atual], "Português    English    Français    Español"])
	faz.append(func() -> void:
		_idiomas())
	l.append([tr("Configurações"), tr("Tela, monitor, brilho, som, mouse e legendas.")])
	faz.append(_configuracoes)
	if Diario.caiu:
		l.append([tr("O jogo fechou sozinho?"), tr("Abre a pasta com o arquivo que conta o que houve: diario_da_queda.txt")])
		faz.append(func() -> void:
			OS.shell_open(ProjectSettings.globalize_path("user://"))
			_mostrar_inicio(0))
	l.append([tr("Sair do jogo"), ""])
	faz.append(_encerrar)
	_listar("THE SILENT AGE", l, em, func(n: int) -> void: faz[n].call(), false)

## Os quatro idiomas em uma lista, cada um escrito nele mesmo.
func _idiomas() -> void:
	var l := []
	for q: String in Idioma.NOMES:
		l.append([Idioma.NOMES[q], {"pt": "Jogar em português", "en": "Play in English", "fr": "Jouer en français", "es": "Jugar en español"}[q]])
	_listar(tr("Idioma"), l, Idioma.NOMES.keys().find(Idioma.atual), func(n: int) -> void:
		Idioma.usar(Idioma.NOMES.keys()[n])
		if not cena:
			_mostrar_inicio(0)
		elif get_tree().paused:
			_menu_pausa()
		else:
			ui.avisar(tr("Idioma: %s") % Idioma.NOMES[Idioma.atual]))

## O nome que os outros vao usar. Vazio fica Davi.
func _pedir_nome(novo: bool) -> void:
	ui.escolha.set_meta("estava", get_tree().paused)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.escolha.escrever(tr("Qual é o seu nome?"), tr("Os outros vão chamar você assim. Deixe vazio para ser Davi."), "Davi", "" if novo else Missoes.nome, func(t: String) -> void:
		_fechar_lista()
		if novo:
			_novo_jogo(t)
			return
		Missoes.nome = t
		Missoes.salvar()
		_mostrar_inicio(0))

func _tem_partida() -> bool:
	return Treino.feito() and (not Missoes.partida.is_empty() or Missoes.passo["principal"] > 0 or Missoes.achada("cerca"))

func _lugar_guardado() -> String:
	return Viagem.NOMES[Missoes.partida.get("cena", 0)]

func _guardar_antes() -> void:
	if not _demo and _tem_partida():
		Partidas.guardar_antes(_lugar_guardado())

func _partir() -> void:
	ui.escolha.capa = null
	abrir()

func _novo_jogo(nome := "") -> void:
	_guardar_antes()
	Missoes.zerar()
	Missoes.nome = nome
	Missoes.salvar()
	Caderno.zerar()
	Treino.marcar(false)
	qual_cena = 4
	_partir()

## Comeca na floresta com um pouco de tudo. O que acontece aqui nao toca na partida de verdade.
func _comecar_demo() -> void:
	_demo = true
	_de_verdade = {"caderno": Caderno.visto.duplicate()}
	Missoes.gravar = false
	Caderno.gravar = false
	Missoes.zerar()
	Missoes.passo["cerca"] = Missoes.total("cerca")
	_kit_da_demo()
	qual_cena = 0
	_partir()

func _kit_da_demo() -> void:
	Mochila.zerar()
	for q: Array in [["pedra", 3], ["sinalizador", 2], ["gravador", 1], ["curativo", 2]]:
		Mochila.por(q[0], q[1])
	Mochila.bateria = 1.0
	Mochila.guardar()
	_leva = Mochila.copia()

func _sair_da_demo() -> void:
	if not _demo:
		return
	_demo = false
	Missoes.gravar = true
	Caderno.gravar = true
	Caderno.visto = _de_verdade.caderno
	Nivel.ler()
	Missoes.zerar()
	Missoes.ler()

func abrir() -> void:
	get_tree().paused = false
	ui.escolha.fechar()
	get_viewport().disable_3d = true
	Diario.anotar("abre a cena %d" % qual_cena)
	if cena:
		cena.queue_free()
		await cena.tree_exited
	if qual_cena not in [4, 6] and Missoes.achada("cerca") and not Missoes.feita("cerca"):      # pulou a cerca
		Missoes.passo["cerca"] = Missoes.total("cerca")
		if Missoes.seguida == "cerca":
			Missoes.seguida = Missoes.ativas()[0] if Missoes.ativas().size() else "principal"
	if qual_cena == 0 and not _voltando:
		viagem = {}
		Mochila.zerar()
		if not _leva.is_empty():
			Mochila.carregar(_leva)
			_leva = {}
	elif qual_cena == 3 and not viagem.is_empty():
		Mochila.restaurar()
	elif qual_cena == 3:
		Mochila.zerar()
		Mochila.por("pedra", 2)
		Mochila.bateria = 0.35
	elif qual_cena == 2:
		for q in Mochila.MAXIMO:
			Mochila.por(q, Mochila.MAXIMO[q])
	elif qual_cena == 4:
		Mochila.zerar()
		Mochila.bateria = 0.10
	elif qual_cena == 6 and Missoes.partida.get("cena", -1) != 6:      # do comeco, ou de novo depois do treino
		Mochila.zerar()
		Missoes.passo["cerca"] = -1
	cena = [Campo, Vale, AreaTeste, Sala, Treino, Aldeia, Cerca, Planicie, Cidade, Centro, Central, Sirene, Pantano, Submerso, Dentro, Nuvens, Antenas, Abrigo, Complexo, Nucleo, Travessia, Silencio, Epilogo, Vespera, Luzes, Migracao, Chamada, Carga, Isca, Cercado, Motor, Ultima, Meio, Visitantes, Navio, Cheia, Extincao, Gelo, Contrafogo, Marcas, Aurora, Represa][qual_cena].new()
	cena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(cena)
	if Bonde.ONDE.has(qual_cena) and not _demo:
		cena.bonde = Bonde.criar(cena, cena.lugares if cena is Campo else cena.l, qual_cena)
		cena.bonde.pediu.connect(_embarcar)
	if qual_cena in [5, 8, 9, 12] and Missoes.feita("estrada") and not (Missoes.achada("vento") and Missoes.achada("pingo") and Missoes.achada("carga") and Missoes.achada("isca") and Missoes.achada("cercado") and Missoes.achada("motor") and Missoes.achada("especie") and Missoes.achada("meio")):      # quem ja passou da estrada tambem fica sabendo
		var esta := cena
		get_tree().create_timer(14.0, false).timeout.connect(func() -> void:
			if is_instance_valid(esta) and cena == esta:
				if not Missoes.achada("vento"):
					Vento.chamar(esta)
				elif not Missoes.achada("pingo"):
					Patio.chamar(esta)
				elif not Missoes.achada("carga"):
					Carga.chamar(esta)
				elif not Missoes.achada("isca") and Missoes.feita("caio"):
					Isca.chamar(esta)
				elif not Missoes.achada("cercado"):
					Cercado.chamar(esta)
				elif not Missoes.achada("meio"):
					Meio.chamar(esta)
				elif not Missoes.achada("especie") and Missoes.feita("caio"):
					Ultima.chamar(esta)
				elif not Missoes.achada("motor") and Missoes.feita("mesa"):
					Motor.chamar(esta))
	if Missoes.feita("submerso") and not Missoes.achada(Marcas.MISSAO) and qual_cena in [5, 7, 8, 9, 12, 15, 16, 17]:
		var onde := cena
		get_tree().create_timer(45.0, false).timeout.connect(func() -> void:      # depois dos outros chamados
			if is_instance_valid(onde) and cena == onde and not Missoes.achada(Marcas.MISSAO):
				Marcas.chamar(onde))
	if Missoes.feita("extincao") and Missoes.achada(Gelo.MISSAO) and not Missoes.achada(Contrafogo.MISSAO) and qual_cena in [5, 7, 8, 9, 12, 15, 16, 17]:
		var ali := cena
		get_tree().create_timer(22.0, false).timeout.connect(func() -> void:
			if is_instance_valid(ali) and cena == ali and not Missoes.achada(Contrafogo.MISSAO):
				Contrafogo.chamar(ali))
	if Missoes.feita("antenas") and not Missoes.achada(Gelo.MISSAO) and qual_cena in [5, 7, 8, 9, 12, 15, 16, 17]:
		var aqui := cena
		get_tree().create_timer(22.0, false).timeout.connect(func() -> void:
			if is_instance_valid(aqui) and cena == aqui and not Missoes.achada(Gelo.MISSAO):
				Gelo.chamar(aqui))
	if qual_cena == 0 and not _demo and Missoes.achada("iara") and not Missoes.achada(Aurora.MISSAO):
		var mata := cena
		get_tree().create_timer(50.0, false).timeout.connect(func() -> void:
			if is_instance_valid(mata) and cena == mata and not mata.em_perigo() and not Missoes.achada(Aurora.MISSAO):
				Aurora.chamar(mata))
	if not _demo:
		Paradas.criar(cena, cena.lugares if cena is Campo else cena.get("l"), qual_cena)
	_acender()
	ui.cena = cena
	if cena is Regiao and not _demo and Encontros.serve(cena):
		Encontros.criar(cena, ui)
	if cena is Regiao and not _demo and Revoo.serve(cena):
		Revoo.criar(cena)
	ui.depurar = qual_cena == 2
	cena.legenda.connect(ui.legendar)
	if cena is Regiao:
		cena.ver.connect(_examinar)
	cena.cinema.connect(ui.cinema)
	cena.terminou.connect(_fim)
	cena.viajar.connect(_entrar_no_posto)
	cena.davi.morreu.connect(_morte)
	if cena is Campo:
		cena.lugar.connect(ui.chegou)
		cena.salvar.connect(_salvar_aqui)
		if not _voltando and not Missoes.partida.is_empty() and Missoes.partida.cena == 0:
			cena.continuar(Missoes.partida)
	elif cena is Aldeia:
		cena.salvar.connect(_salvar_aqui)
		if Missoes.partida.get("cena", -1) == 5:
			cena.continuar(Missoes.partida)
		else:
			cena.guardar()
	elif cena is Passagem and not cena is Luzes and not cena is Chamada and not cena is Carga and not cena is Isca and not cena is Mata:
		if Missoes.partida.get("cena", -1) == qual_cena:
			cena.continuar(Missoes.partida)
		else:
			cena.guardar()
	elif cena is Vale and not cena is Travessia and not cena is Migracao:
		if Missoes.partida.get("cena", -1) == 1 and Missoes.partida.has("mochila"):
			Mochila.carregar(Missoes.partida.mochila)
		Missoes.guardar_partida({"cena": 1, "mochila": Mochila.copia()})
	ui._objetivo = 16.0
	_qualidade()
	if _voltando:
		_voltando = false
		if viagem.has("mirante"):
			cena.voltar_do_mirante(viagem)
		else:
			cena.voltar(viagem)
		viagem = {}
		ui.abrir("", "", "", false)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	match qual_cena:
		0: ui.abrir("" if _treinou else "THE SILENT AGE", "Floresta dos Sussurros", "Os pontos dourados no chão são o caminho. O losango é aonde ir.\nAndar quase não faz barulho. Correr chama quem caça." if Missoes.partida.is_empty() else "M mapa    Esc pausa e controles", not _treinou and Missoes.partida.is_empty())
		1: ui.abrir("", "Vale dos Gigantes", "", false)
		5: ui.abrir("", "Aldeia do Rio", "", false)
		6: ui.abrir("" if _treinou else "THE SILENT AGE", "A Cerca", "Andar quase não faz barulho. Correr chama quem caça.", not _treinou and Missoes.partida.is_empty())
		7: ui.abrir("", "A Estrada Reta", "", false)
		8: ui.abrir("", "Cidade Abandonada", "", false)
		9: ui.abrir("", "O Centro", "", false)
		10: ui.abrir("", "Central Telefônica", "", false)
		11: ui.abrir("", "A Sirene", "", false)
		12: ui.abrir("", "Pântano dos Esquecidos", "", false)
		13: ui.abrir("", "O Laboratório Submerso", "", false)
		14: ui.abrir("", "A Porta de Dentro", "", false)
		15: ui.abrir("", "Acima das Nuvens", "", false)
		16: ui.abrir("", "De Onde Vem a Voz", "", false)
		17: ui.abrir("", "O Abrigo de Lia", "", false)
		18: ui.abrir("", "Três Cartões", "Ela não enxerga. Ela escuta.", false)
		19: ui.abrir("", "A Voz de Davi", "Não responda com a boca. Use o gravador.", false)
		20: ui.abrir("", "A Travessia", "", false)
		21: ui.abrir("", "Silêncio", "Cortar, contar ou levar. Escolha com a mão.", false)
		22: ui.abrir("", "O Abrigo de Lia", "", false)
		23: ui.abrir("", "Antes do Silêncio", "Dentro, a luz protege. Na rua, ela chama.", false)
		24: ui.abrir("", "Não Apague as Luzes", "Eles não entram na luz. O gerador só acende duas salas.", false)
		25: ui.abrir("", "A Última Migração", "", false)
		26: ui.abrir("", "Vinte e Três Nomes", "Eles vão até o sino. Ande enquanto ele toca.", false)
		27: ui.abrir("", "Carga Viva", "O filhote chora quando o caminhão sacode. A mãe segue o choro.", false)
		28: ui.abrir("", "Enquanto Ela Come", "Ela só olha para a comida. Quando a mastigação parar, não se mexa.", false)
		29: ui.abrir("", "O Lado Dela", "A cerca só protege quem está do lado certo.", false)
		30: ui.abrir("", "Eles Ouvem o Motor", "Agachado, eles não escutam você. O motor, a mata inteira escuta.", false)
		31: ui.abrir("", "O Ninho Vazio", "O ovo esfria nos seus braços. O vapor das fendas o mantém vivo.", false)
		32: ui.abrir("", "No Meio Deles", "Eles atravessam toda noite. Só quem anda no meio chega.", false)
		33: ui.abrir("", "Centro de Visitantes", "Disseram a eles que esperassem.", false)
		34: ui.abrir("", "Última Maré", "A carga embarcou. O pessoal, não.", false)
		35: ui.abrir("", "Galeria 4", "Vazia, os ligeiros descem. Cheia, o grande sobe.", false)
		36: ui.abrir("", "A Mata em Chamas", "A fumaça esconde você. E tira o seu ar.", false)
		37: ui.abrir("", "Debaixo do Gelo", "O gelo branco guarda pegadas. O escuro guarda quem parou.", false)
		38: ui.abrir("", "Terra Queimada", "O fogo não volta onde já queimou.", false)
		39: ui.abrir("", "O Que Deixou Estas Marcas", "Três batidas. Depois, ela escuta.", false)
		40: ui.abrir("", "A Noite Mais Longa", "Com o céu aceso, ele enxerga longe. Ande no escuro.", false)
		41: ui.abrir("", "Casa de Força", "Ligada, ele enxerga. Desligada, ele ouve.", false)
		2: ui.abrir("", "", "", true)
		4: ui.abrir("THE SILENT AGE", "Acampamento Genesis", "", false)
		3: ui.abrir("", "Posto científico, sala do gerador", "Ela não enxerga. Ela escuta.", true)
	_treinou = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## O primeiro quadro de uma cena trocada no meio do jogo desenhava a floresta inteira nas sombras: 85 milhoes
## de triangulos, o bastante para o Windows reiniciar a placa de video e derrubar o jogo. A imagem 3D so volta
## depois que a camera e as luzes ja estao no lugar.
func _acender() -> void:
	var esta := cena
	for i in 3:
		await get_tree().physics_frame
		await get_tree().process_frame
	if is_instance_valid(esta) and cena == esta:
		get_viewport().disable_3d = false

func _entrar_no_posto() -> void:
	var esta := cena
	await ui.escurecer(1.2)
	if cena != esta or not is_instance_valid(esta) or esta.davi.morto:
		return
	if cena.eventos.has("amanhecer"):             # do mirante velho, para ver o vale
		cena.eventos.erase("amanhecer")
		viagem = cena.estado()
		viagem["mirante"] = true
		qual_cena = 20
	elif cena.eventos.has("ir"):                 # outro lugar aonde se vai e de onde se volta: [cena, onde volta, o que diz]
		var ir: Array = cena.eventos.ir
		cena.eventos.erase("ir")
		viagem = cena.estado()
		viagem.merge({"mirante": true, "onde": ir[1], "diz": ir[2]})
		qual_cena = ir[0]
	else:
		Missoes.achar("posto")
		Missoes.avancar("posto", 0)
		viagem = cena.estado()
		qual_cena = 3
	Mochila.guardar()
	abrir()

func _fim() -> void:
	cena.davi.controle = false
	if qual_cena == 4:
		Treino.marcar(true)
		_treinou = not cena.eventos.has("pulou")
		await ui.escurecer(1.5)
		qual_cena = 6
		abrir()
	elif qual_cena == 6:                      # sem mochila: e assim que a floresta comeca
		await ui.escurecer()
		if Missoes.partida.get("cena", 6) == 6:
			Missoes.guardar_partida({})
		_treinou = true
		qual_cena = Missoes.partida.get("cena", 0)      # quem ja estava adiante volta para la
		abrir()
	elif qual_cena == 0 and _demo:
		ui.encerrar("FIM DA DEMO", Idioma.t("A luz da torre estava acesa. Alguém está lá em cima.\nA história continua no jogo completo.\n\n[I] tela inicial     [{Q}] sair"))
	elif qual_cena == 0:
		await ui.escurecer()
		qual_cena = 1
		abrir()
	elif qual_cena in [20, 24, 25, 40]:
		await ui.escurecer(2.5)
		_voltando = not viagem.is_empty()
		qual_cena = 0
		abrir()
	elif qual_cena == 3 and not viagem.is_empty():
		await ui.escurecer(1.5)
		Mochila.guardar()
		_voltando = true
		qual_cena = 0
		abrir()
	elif qual_cena == 3:
		ui.encerrar("VOCÊ SAIU", "A voz continua pedindo socorro lá dentro.\n\n[R] de novo     [F2] próxima cena     [{Q}] sair")
	elif qual_cena == 1:                      # do vale para a aldeia, com a mochila
		Mochila.guardar()
		await ui.escurecer()
		Missoes.guardar_partida({})
		qual_cena = 5
		abrir()
	elif cena.eventos.has("escola"):          # a partida fica guardada na rua, com a mochila que ele trouxer de volta
		await ui.escurecer(1.5)
		Mochila.guardar()
		qual_cena = 26
		abrir()
	elif cena.eventos.has("carga"):
		await ui.escurecer(1.5)
		Mochila.guardar()
		qual_cena = 27
		abrir()
	elif cena.eventos.has("vai"):             # para uma secundaria da mata, ou pelo atalho que uma delas abriu
		await ui.escurecer(1.5)
		Mochila.guardar()
		var para: int = cena.eventos.vai
		if para < 29:
			Missoes.guardar_partida({})
		qual_cena = para
		abrir()
	elif cena is Mata:
		await ui.escurecer(1.5)
		Mochila.guardar()                         # a copia leva o que foi guardado, nao o que esta na mao
		var de: Array = {29: [7, Cercado.ONDE + Vector2(-2.0, 2.4)], 30: [8, Motor.ONDE + Vector2(-1.8, 1.6)], 31: [5, Ultima.ONDE + Vector2(0.6, 2.4)], 32: [7, Meio.ONDE + Vector2(1.6, 1.8)], 37: [16, Gelo.ONDE + Vector2(2.2, 1.6)], 38: [17, Contrafogo.ONDE + Vector2(1.6, 1.2)], 39: [12, Marcas.ONDE + Vector2(-1.2, -0.8)]}[qual_cena]
		var la: Dictionary = Missoes.partida if Missoes.partida.get("cena", -1) == de[0] else {"cena": de[0]}
		la["seguro"] = de[1]
		la["mochila"] = Mochila.copia()
		Missoes.guardar_partida(la)
		qual_cena = de[0]
		abrir()
	elif cena.eventos.has("garganta"):
		await ui.escurecer(1.5)
		Mochila.guardar()
		qual_cena = 28
		abrir()
	elif qual_cena == 28:
		await ui.escurecer(1.5)
		var volta: Dictionary = Missoes.partida if Missoes.partida.get("cena", -1) == 5 else {"cena": 5}
		volta["seguro"] = Isca.CORDA + Vector2(-0.6, 2.6)
		volta["mochila"] = Mochila.copia()
		Missoes.guardar_partida(volta)
		qual_cena = 5
		abrir()
	elif qual_cena == 27:
		await ui.escurecer(1.5)
		var beira: Dictionary = Missoes.partida if Missoes.partida.get("cena", -1) == 7 else {"cena": 7}
		beira["seguro"] = Carga.ONDE + Vector2(-3.4, -2.4)
		beira["mochila"] = Mochila.copia()
		Missoes.guardar_partida(beira)
		qual_cena = 7
		abrir()
	elif qual_cena == 26:
		Mochila.guardar()
		await ui.escurecer(1.5)
		var rua: Dictionary = Missoes.partida if Missoes.partida.get("cena", -1) == 8 else {"cena": 8}
		rua["seguro"] = Chamada.PORTA - Vector2(1.6, 0)
		rua["mochila"] = Mochila.copia()
		Missoes.guardar_partida(rua)
		qual_cena = 8
		abrir()
	elif cena.eventos.has("travessa"):        # da aldeia ou da rua da sirene, para a travessa do hospital
		Mochila.guardar()
		await ui.escurecer(1.5)
		Missoes.guardar_partida({})
		qual_cena = 23
		abrir()
	elif qual_cena == 5 and cena.eventos.has("floresta"):
		_para_floresta()
		await ui.escurecer(1.5)
		abrir()
	elif qual_cena == 5:                      # pela placa, para a planicie
		Mochila.guardar()
		await ui.escurecer(1.5)
		Missoes.guardar_partida({})
		qual_cena = Viagem.fronteira()      # quem ja conhece o caminho nao anda tudo de novo
		abrir()
	elif qual_cena == 7 and not cena.eventos.has("aldeia"):                      # pela estrada, para a cidade
		Mochila.guardar()
		await ui.escurecer()
		Missoes.guardar_partida({})
		qual_cena = 8
		abrir()
	elif cena.eventos.has("aldeia"):          # pela placa, de volta
		Mochila.guardar()
		await ui.escurecer(1.5)
		Missoes.guardar_partida({})
		qual_cena = 5
		abrir()
	elif qual_cena in [8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 33, 34, 35, 36, 41]:                 # entrada da cidade, centro, central; do centro tambem se volta
		Mochila.guardar()
		await ui.escurecer(2.0)
		Missoes.guardar_partida({})
		qual_cena = 9 if qual_cena == 8 else 8 if cena.eventos.has("volta") else 21 if qual_cena == 19 else 33 if qual_cena == 11 else 34 if qual_cena == 33 else (Viagem.fronteira() if Missoes.feita("pantano") else 12) if qual_cena == 34 else 35 if qual_cena == 14 else (Viagem.fronteira() if Missoes.feita("nuvens") else 41) if qual_cena == 35 else (Viagem.fronteira() if Missoes.feita("nuvens") else 15) if qual_cena == 41 else 36 if qual_cena == 17 else (Viagem.fronteira() if Missoes.feita("cartoes") else 18) if qual_cena == 36 else qual_cena + 1
		abrir()
	else:
		Mochila.guardar()
		Missoes.guardar_partida({"cena": 5, "mochila": Mochila.copia()})      # dali se volta a aldeia
		qual_cena = 5
		var qual_fim: Array = {
			"silencio": ["SILÊNCIO", "Ela ficou no escuro, atrás da porta de aço.\nNa aldeia, as noites voltaram a ter velas."],
			"porta": ["PORTA ABERTA", "O mundo sabe o que a Gênesis fez no Vale.\nTambém sabe que existe um animal que fala."],
			"coexistencia": ["COEXISTÊNCIA", "Ela vive longe de todos, com a voz de quem cuidou dela.\nNinguém mais desceu atrás de um chamado."]}[Missoes.final]
		ui.encerrar(qual_fim[0], tr(qual_fim[1]) + "\n\n" + Idioma.t("Finais vistos: %d de 3    Jogo completado: %d%%\nPela placa da aldeia dá para voltar ao Núcleo e escolher outro.\n\n[R] continuar explorando     [I] tela inicial     [{Q}] sair") % [Missoes.finais.size(), Missoes.porcento()])

## Tudo feito e tudo visto: os parabens, uma vez so, numa hora calma. O mundo continua aberto.
func _process(dt: float) -> void:
	if get_tree().paused or not is_instance_valid(cena) or not cena.davi or not cena.davi.controle or _demo:
		return
	Missoes.tempo += dt
	_conta += dt
	if _conta < 1.0:
		return
	_conta = 0.0
	for id: String in Trofeus.novos():
		ui.trofeu(id)
	if not Missoes.elite and Missoes.porcento() >= 100 and not cena.davi.morto and not (cena.has_method("em_perigo") and cena.em_perigo()):
		Missoes.elite = true
		Missoes.salvar()
		ui.elite()

func _para_floresta() -> void:
	_leva = Mochila.copia()
	Missoes.guardar_partida({})
	qual_cena = 0

func _morte(regra: String) -> void:
	Missoes.mortes += 1
	var esta := cena
	await ui.morrer(regra)
	if cena != esta or not is_instance_valid(esta):       # recomecou ou trocou de cena no meio
		return
	cena.renascer()
	ui.renascer()

func _qualidade() -> void:
	get_viewport().scaling_3d_scale = [0.6, 0.8, 1.0][qual]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][qual], true)
	cena.qualidade(qual)

## Lista por cima do jogo parado. Ao escolher, volta para onde estava.
func _listar(titulo: String, opcoes: Array, atual: int, feito: Callable, pode_fechar := true) -> void:
	var estava := get_tree().paused
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.escolha.set_meta("estava", estava)
	ui.escolha.abrir(titulo, opcoes, atual, func(n: int) -> void:
		_fechar_lista()
		feito.call(n), pode_fechar)

func _fechar_lista() -> void:
	ui.escolha.fechar()
	var estava: bool = ui.escolha.get_meta("estava")
	get_tree().paused = estava
	if estava and cena:
		_menu_pausa()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _dificuldade(pode_fechar := true, depois := Callable()) -> void:
	var l := []
	for n in 4:
		l.append([tr(Nivel.NOMES[n]), tr(Nivel.DESCRICAO[n])])
	_listar(tr("Dificuldade"), l, Nivel.atual, func(n: int) -> void:
		Nivel.usar(n, depois != _comecar_demo and not _demo)
		if depois.is_valid():
			depois.call()
			return
		if get_tree().paused:
			_menu_pausa()
		else:
			ui.avisar(tr(Nivel.NOMES[n])), pode_fechar)

## Na estaca acesa: o ponto ja ficou marcado; guardar um jogo inteiro e opcional.
func _salvar_aqui() -> void:
	if _demo:
		ui.avisar("Ponto marcado.")
		return
	var l := [[tr("Só marcar este ponto"), tr("Você volta para cá se morrer.")]]
	for n in Partidas.QUANTAS:
		l.append(Partidas.linha(n))
	_listar(tr("Salvar jogo"), l, 0, func(n: int) -> void:
		if n == 0:
			ui.avisar("Ponto marcado.")
		elif Partidas.gravar(n - 1, _lugar_perto()):
			ui.avisar(tr("Jogo salvo: %s") % (tr("Jogo %d") % n))
		else:
			ui.avisar("Não foi possível salvar."))

## Pela pausa, em qualquer missao: guarda o ultimo ponto seguro em um dos tres jogos.
func _salvar_na_pausa() -> void:
	if _demo or cena is Treino or cena is Sala or cena is AreaTeste or cena.davi.morto:
		ui.avisar("Aqui não dá para salvar.")
		return
	var l := []
	for n in Partidas.QUANTAS:
		l.append(Partidas.linha(n))
	_listar(tr("Salvar jogo: volta ao último ponto seguro"), l, 0, func(n: int) -> void:
		ui.avisar(tr("Jogo salvo: %s") % (tr("Jogo %d") % (n + 1)) if Partidas.gravar(n, _lugar_perto()) else "Não foi possível salvar."))

func _lugar_perto() -> String:
	if cena is Aldeia:
		return "Aldeia do Rio"
	if not cena is Campo:
		return _lugar_guardado()
	var p := Vector2(cena.davi.global_position.x, cena.davi.global_position.z)
	var melhor := "Trilha"
	var menor := 40.0
	for l: String in Mundo.LUGARES:
		var d := p.distance_to(Mundo.LUGARES[l][1])
		if d < menor:
			menor = d
			melhor = Mundo.LUGARES[l][0]
	return melhor

func _jogos() -> void:
	var l := []
	for n in Partidas.QUANTAS:
		l.append(Partidas.linha(n))
	var faz := range(Partidas.QUANTAS)
	if not _demo and _tem_partida():
		l.append([tr("Automático"), "%s    %d%%    %s" % [tr(_lugar_guardado()), Missoes.porcento(), tr(Nivel.NOMES[Nivel.atual])]])
		faz.append(-1)
	if not Partidas.ler(Partidas.ANTES).is_empty():
		l.append(Partidas.linha(Partidas.ANTES))
		faz.append(Partidas.ANTES)
	_listar(tr("Abrir jogo salvo"), l, 0, func(k: int) -> void:
		var n: int = faz[k]
		if n < 0:                                 # o automatico: volta ao ultimo ponto marcado
			viagem = {}
			_voltando = false
			_onde_parou()
			_partir()
			return
		if Partidas.ler(n).is_empty():
			ui.avisar("Este jogo está vazio.")
			if not cena:
				_jogos()
			return
		_sair_da_demo()
		Partidas.abrir(n, _lugar_guardado() if _tem_partida() else "")
		ui.escolha.capa = null
		viagem = {}
		_voltando = false
		qual_cena = Missoes.partida.get("cena", 0)
		abrir())

func _caderno(abrir_: bool) -> void:
	if abrir_:
		ui.pagina.i = -1                            # o resumo, a nao ser que haja um animal a vista
	if abrir_ and cena.davi.ferramentas:             # abre no animal que ele esta vendo
		var e: String = cena.davi.ferramentas.visto_agora()
		if e != "":
			ui.pagina.i = Caderno.ORDEM.find(e)
			if Caderno.nivel(e) == 0:
				Caderno.observar(e, 0.25)
	ui.pagina.visible = abrir_
	ui.pagina.queue_redraw()
	get_tree().paused = abrir_
	ui.som("pagina")
	if cena is Treino:
		cena.caderno(abrir_)

## O mapa mostra a floresta de qualquer cena; em cada uma, a seta fica no lugar dela.
func _mapa(abrir_: bool) -> void:
	if abrir_:
		var p: Vector3 = cena.davi.global_position
		var q := Vector2(p.x, p.z)
		if cena is Travessia:
			q = Mundo.MIRANTE
		elif cena is Luzes:
			q = Luzes.ALCAPAO
		elif cena is Migracao:
			q = Iris.BARRACA
		elif cena is Sala:
			q = Mundo.POSTO
		elif cena is Treino or cena is Cerca:
			q = Vector2(Mundo.trilha(98), 101)
		elif cena is Vale or cena is Planicie or cena is Bairro:
			q = Mundo.torre() + Vector2(0, -20)
		ui.mapa.aqui(cena, qual_cena, tr(_nao_viaja()))
		ui.mapa.abrir(q, cena.davi.cam.yaw)
	else:
		ui.mapa.visible = false
		ui._objetivo = 7.0
	get_tree().paused = abrir_
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if abrir_ else Input.MOUSE_MODE_CAPTURED
	ui.som("pagina")
	if cena is Treino:
		cena.mapa(abrir_)

# ---------- viajar para onde ele ja esteve ----------

## Por que nao da para viajar agora; vazio se da.
func _nao_viaja() -> String:
	if _demo or cena is Treino or cena is Cerca or cena is Sala or cena is Travessia or cena is Luzes or cena is Migracao or cena is Chamada or cena is Carga or cena is Isca or cena is Mata or cena is AreaTeste or not Viagem.chegou(0):
		return "Daqui ainda não dá para viajar."
	if cena.davi.morto or not cena.davi.controle or _viajando:
		return "Agora não dá para viajar."
	if cena.has_method("em_perigo") and cena.em_perigo() or cena.predadores.any(func(r: Predador) -> bool: return r.ativo and r.estado == Predador.ATAQUE):
		return "Não dá para viajar com um carnívoro atrás de você."
	if cena.davi.carregando or cena is Campo and cena.lugares.guia.guiando() or cena is Aldeia and cena.de_mao:
		return "Termine de levar quem está com você."
	if cena is Campo and (cena.lugares.torres.no_alto or cena.lugares.torres.na_escada or cena.lugares.guia.em_cena or cena.lugares.eremita.em_cena):
		return "Agora não dá para viajar."
	if cena.get("no_alto") or cena.get("em_cena") or cena.get("falando") or cena.get("_falando") or cena.get("na_corda") != null and cena.get("na_corda") >= 0:
		return "Agora não dá para viajar."
	return ""

func _embarcar() -> void:
	var nao := _nao_viaja()
	if nao != "":
		ui.avisar(nao)
		return
	_destinos(true)

## A lista dos lugares e, dentro de cada um, dos pontos. Serve ao bondinho e a tecla T do mapa.
func _destinos(de_bonde: bool) -> void:
	var l := []
	var faz: Array[Callable] = []
	var f := Viagem.fronteira()
	if f != qual_cena and f != 0:
		l.append([tr("Onde a história parou"), tr(Viagem.NOMES[f])])
		faz.append(_ir.bind(-1, Vector2.INF, de_bonde))
	for c: int in Viagem.paginas():
		var grupos := [[tr(Viagem.NOMES[c]), Viagem.pontos(c)]]
		if c == 0 and grupos[0][1].size() > 9:                 # cabe na tela em tres pedacos
			var todos: Array = grupos[0][1]
			grupos = [[tr("Floresta, lado oeste"), todos.filter(func(p: Array) -> bool: return p[1].x < -60)], [tr("Floresta, trilha do meio"), todos.filter(func(p: Array) -> bool: return absf(p[1].x) <= 60)], [tr("Floresta, lado leste"), todos.filter(func(p: Array) -> bool: return p[1].x > 60)]].filter(func(g: Array) -> bool: return g[1].size() > 0)
		for g: Array in grupos:
			var pts: Array = g[1]
			l.append([g[0], tr("você está aqui") if c == qual_cena and grupos.size() == 1 else tr(pts[0][0]) if pts.size() == 1 else tr("%d pontos") % pts.size()])
			faz.append(_ir.bind(c, pts[0][1], de_bonde) if pts.size() == 1 else _pontos.bind(g[0], c, pts, de_bonde))
	_listar(tr("Para onde?"), l, 0, func(n: int) -> void: faz[n].call())

func _pontos(nome: String, c: int, pts: Array, de_bonde: bool) -> void:
	_listar(nome, pts.map(func(p: Array) -> Array: return [tr(p[0]), ""]) + [[tr("Outro lugar"), ""]], 0, func(n: int) -> void:
		if n == pts.size():
			_destinos(de_bonde)
		else:
			_ir(c, pts[n][1], de_bonde))

## Vai ate um ponto ja visitado, daqui ou de outra cena. -1: onde a historia parou.
func _ir(c: int, p: Vector2, de_bonde := false) -> void:
	var nao := _nao_viaja()
	if nao != "":
		ui.avisar(nao)
		return
	_viajando = true
	var esta := cena
	var davi: Davi = cena.davi
	davi._sem_dano = 12.0
	if de_bonde and cena.bonde:
		cena.bonde.partir(davi)
		await get_tree().create_timer(4.0, false).timeout
		if cena == esta and is_instance_valid(esta):
			await ui.escurecer(1.5)
	else:
		davi.controle = false
		ui.som("pagina")
		await ui.escurecer(0.9)
	_viajando = false
	if cena != esta or not is_instance_valid(esta):           # foi para a tela inicial no meio
		return
	Mochila.guardar()
	if qual_cena == Viagem.fronteira() and Missoes.partida.get("cena", -1) == qual_cena and qual_cena != 0:      # a volta e para o mesmo passo
		Missoes.parada = Missoes.partida.duplicate(true)
	if c < 0:
		c = Viagem.fronteira()
		p = Missoes.parada.get("seguro", Vector2.INF) if Missoes.parada.get("cena", -1) == c else Vector2.INF
	var na_estacao: bool = Bonde.ONDE.has(c) and p == Bonde.porta(c)
	if c == qual_cena and p != Vector2.INF:
		var mortes: int = cena.eventos.get("mortes", 0)
		if cena.bonde:
			cena.bonde.repor()
		cena.abrigar(p)
		cena.renascer()
		cena.eventos["mortes"] = mortes
		ui.renascer()
	else:
		if cena is Campo:
			Missoes.floresta = cena.estado()
		var leva := Mochila.copia()
		var e := {}
		if c == 0 and not Missoes.floresta.is_empty():
			e = Missoes.floresta.duplicate(true)
			e["abrigo"] = p
		elif c == 0:
			_leva = leva
		elif p != Vector2.INF:
			e = Missoes.parada.duplicate(true) if Missoes.parada.get("cena", -1) == c else {}
			e["cena"] = c
			e["seguro"] = p
		if not e.is_empty():
			e["mochila"] = leva
		viagem = {}
		Missoes.guardar_partida(e)
		qual_cena = c
		await abrir()
		if c == 0 and Missoes.floresta.is_empty():
			cena.abrigar(p)
			cena.renascer()
			cena.eventos["mortes"] = 0
	if na_estacao and de_bonde and cena.bonde:
		cena.bonde.chegar(cena.davi)

func _pausar(p: bool) -> void:
	get_tree().paused = p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED
	if p:
		_menu_pausa()
	else:
		ui.pausar(false)

## A pausa e um menu, com teclado ou mouse. As letras de antes continuam valendo como atalho.
func _menu_pausa(em := 0) -> void:
	ui.pausar(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var l := [
		[tr("Voltar ao jogo"), "Esc"],
		[tr("Salvar jogo"), "K"],
		[tr("Abrir jogo salvo"), "B"],
		[tr("Dificuldade"), tr(Nivel.NOMES[Nivel.atual])],
		[tr("Idioma"), Idioma.NOMES[Idioma.atual]],
		[tr("Configurações"), tr("tela, som, mouse")],
		[tr("Controles"), ""],
		[tr("Voltar ao último ponto seguro"), "R"],
		[tr("Refazer o treino"), "N"],
		[tr("Tela inicial"), "I"],
		[tr("Sair do jogo"), ""]]
	var faz := [_pausar.bind(false), _salvar_na_pausa, _jogos, _dificuldade, _idiomas, _configuracoes, _ver_controles, _recomecar, _refazer_treino, _inicio, _encerrar]
	ui.escolha.abrir(tr("PAUSADO"), l, em, func(n: int) -> void: faz[n].call())
	ui.escolha.pausa = true

func _ver_controles() -> void:
	_listar(tr("Controles"), [[tr("Voltar"), ""]], 0, func(_n: int) -> void: pass)
	ui.escolha.explica = Idioma.t(Interface.CONTROLES) + "\n\n" + Idioma.t("Na pausa: K salvar    B jogos salvos    J dificuldade    L idioma    F3 qualidade\nR último ponto seguro    N refaz o treino    I tela inicial    {Q} sair\nF1 depuração    F2 troca de cena    Delete apaga o progresso")

func _mudar_qualidade() -> void:
	Opcoes.passo("qualidade", 1)

## As paginas das configuracoes. Abrem por cima da pausa ou da tela inicial e voltam para la.
func _configuracoes(em := 0) -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var l := []
	for p: String in Opcoes.PAGINAS:
		l.append([tr(p), {"Imagem": tr("monitor, janela, brilho"), "Som": tr("volumes"), "Controles e legendas": tr("mouse, tremor, letras")}[p]])
	l += [[tr("Restaurar o padrão"), ""], [tr("Voltar"), ""]]
	ui.escolha.abrir(tr("Configurações"), l, em, func(n: int) -> void:
		if n < Opcoes.PAGINAS.size():
			_ajustes(n)
		elif n == Opcoes.PAGINAS.size():
			Opcoes.restaurar()
			_configuracoes(n)
			ui.escolha.nota = tr("Tudo voltou ao padrão.")
		else:
			_sair_das_configuracoes())
	ui.escolha.fina = true
	ui.escolha.volta = _sair_das_configuracoes

func _sair_das_configuracoes() -> void:
	ui.escolha.fechar()
	if cena:
		_menu_pausa(5)
		return
	get_tree().paused = false
	_mostrar_inicio(0)

func _ajustes(pagina: int, em := 0) -> void:
	var nome: String = Opcoes.PAGINAS.keys()[pagina]
	var q: Array = Opcoes.PAGINAS[nome]
	var linhas := func() -> Array:
		return q.map(func(o: Array) -> Array: return [tr(o[0]), Opcoes.texto(o[1]), Opcoes.fracao(o[1])]) + [[tr("Voltar"), ""]]
	ui.escolha.abrir(tr(nome), linhas.call(), em, func(_n: int) -> void: _configuracoes(pagina))
	var e := ui.escolha
	e.fina = true
	e.amostra = pagina == 0
	e.volta = _configuracoes.bind(pagina)
	var refaz := func() -> void:
		e.opcoes = linhas.call()
		e.queue_redraw()
	e.ajusta = func(k: int, d: int) -> void:
		Opcoes.passo(q[k][1], d)
		refaz.call()
		if q[k][1] in ["geral", "efeitos"]:                # da para ouvir o quanto ficou
			ui.som("pedra_bate")
	e.arrasta = func(k: int, f: float) -> void:
		var fx: Array = Opcoes.FAIXA[q[k][1]]
		Opcoes.por(q[k][1], lerpf(fx[0], fx[1], f))
		refaz.call()

func _recomecar() -> void:
	if qual_cena == 0:                  # recomeca a caminhada; tarefas e caderno ficam
		Missoes.guardar_partida({})
		if _demo:
			_kit_da_demo()
	abrir()

func _refazer_treino() -> void:
	_sair_da_demo()
	viagem = {}
	qual_cena = 4
	abrir()

func _unhandled_input(e: InputEvent) -> void:
	if ui.escolha.visible:
		if ui.escolha.digitando and not e.is_action_pressed("pausa"):
			return
		if e is InputEventMouse:
			ui.escolha.rato(e.position, e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT, e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT != 0)
		elif ui.escolha.ajusta.is_valid() and (e.is_action_pressed("esquerda", true) or e.is_action_pressed("direita", true)):
			if ui.escolha.opcoes[ui.escolha.i].size() > 2:
				ui.escolha.ajusta.call(ui.escolha.i, 1 if e.is_action_pressed("direita", true) else -1)
		elif ui.escolha.volta.is_valid() and e.is_action_pressed("pausa"):
			ui.escolha.volta.call()
		elif e.is_action_pressed("frente") or e.is_action_pressed("tras"):
			ui.escolha.andar(1 if e.is_action_pressed("tras") else -1)
		elif e.is_action_pressed("confirmar") or e.is_action_pressed("saltar"):
			ui.escolha.confirmar()
		elif e.is_action_pressed("pausa") and ui.escolha.pausa:
			_pausar(false)
		elif e.is_action_pressed("pausa") and ui.escolha.fecha:
			_fechar_lista()
			if not cena:
				_mostrar_inicio(0)
		elif e.is_action_pressed("idioma") and not cena and not ui.escolha.fecha:
			_idiomas()
		elif ui.escolha.pausa and e is InputEventKey:
			_atalho(e)
		return
	if not is_instance_valid(cena):
		return
	if ui.exame.visible:
		_no_exame(e)
		return
	if ui.pagina.visible:
		if e.is_action_pressed("idioma"):
			Idioma.proximo()
		elif e.is_action_pressed("caderno") or e.is_action_pressed("pausa"):
			_caderno(false)
		elif e.is_action_pressed("esquerda") or e.is_action_pressed("direita"):
			ui.pagina.virar(1 if e.is_action_pressed("direita") else -1)
			ui.som("pagina")
		return
	if ui.mapa.visible:
		if e.is_action_pressed("idioma"):
			Idioma.proximo()
		elif e.is_action_pressed("mapa") or e.is_action_pressed("pausa") or e.is_action_pressed("caderno"):
			_mapa(false)
		elif e.is_action_pressed("frente") or e.is_action_pressed("tras"):
			ui.mapa.escolher(1 if e.is_action_pressed("tras") else -1)
		elif e.is_action_pressed("manivela"):
			var nao := _nao_viaja()
			if nao != "":
				ui.mapa.recado = tr(nao)
				ui.mapa.queue_redraw()
			else:
				_mapa(false)
				_destinos(false)
		elif e.is_action_pressed("confirmar"):
			ui.mapa.confirmar()
		elif e.is_action_pressed("esquerda") or e.is_action_pressed("direita"):
			ui.mapa.virar(1 if e.is_action_pressed("direita") else -1)
			ui.som("pagina")
		elif e.is_action_pressed("pegar"):
			ui.mapa.esconder()
			ui.som("clique")
		elif e.is_action_pressed("lanterna"):
			ui.mapa.so_esta()
			ui.som("clique")
		return
	_atalho(e)

## O que ele pega para ver de perto para o jogo ate ser guardado.
func _examinar(o: Dictionary) -> void:
	ui.exame.abrir(o)
	ui.som("pagina")
	get_tree().paused = true

func _guardar_exame() -> void:
	if ui.exame.ha < 0.25:
		return
	ui.exame.fechar()
	ui.som("pagina")
	while Input.is_action_pressed("pegar"):             # o mesmo E nao pode pegar de novo
		await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not ui.exame.visible and not ui.escolha.visible and not ui.mapa.visible and not ui.pagina.visible:
		get_tree().paused = false

func _no_exame(e: InputEvent) -> void:
	var x := ui.exame
	if e is InputEventMouseMotion:
		x.arrastar(-e.relative if x.zoom > 1.01 else Vector2.ZERO)
	elif e.is_action_pressed("idioma"):
		Idioma.proximo()
	elif e.is_action_pressed("pegar") or e.is_action_pressed("pausa") or e.is_action_pressed("confirmar"):
		_guardar_exame()
	elif e.is_action_pressed("item_mais") or e.is_action_pressed("frente"):
		x.aproximar(1)
	elif e.is_action_pressed("item_menos") or e.is_action_pressed("tras"):
		x.aproximar(-1)
	elif e.is_action_pressed("esquerda") or e.is_action_pressed("direita"):
		if x.virar(1 if e.is_action_pressed("direita") else -1):
			ui.som("pagina")
	elif e.is_action_pressed("lanterna"):
		x.virar_foto()
		ui.som("pagina")

func _atalho(e: InputEvent) -> void:
	if e.is_action_pressed("mapa") and not get_tree().paused and cena.davi.controle and not cena is AreaTeste:
		_mapa(true)
	elif e.is_action_pressed("caderno") and not get_tree().paused and cena.davi.controle:
		_caderno(true)
	elif e.is_action_pressed("dificuldade") and get_tree().paused:
		_dificuldade()
	elif e.is_action_pressed("salvar") and get_tree().paused:
		_salvar_na_pausa()
	elif e.is_action_pressed("partidas") and get_tree().paused:
		_jogos()
	elif e.is_action_pressed("pausa"):
		_pausar(not get_tree().paused)
	elif e.is_action_pressed("inicio") and (get_tree().paused or not cena.davi.controle):
		_inicio()
	elif e.is_action_pressed("depurar"):
		ui.depurar = not ui.depurar
	elif e.is_action_pressed("trocar_cena"):
		var no_fim: bool = qual_cena == 5 and cena.eventos.has("fim")
		viagem = {}
		if no_fim:
			_para_floresta()
		else:
			qual_cena = PROXIMA[qual_cena]
		abrir()
	elif e.is_action_pressed("qualidade"):
		_mudar_qualidade()
		if ui.escolha.pausa:
			_menu_pausa(5)
		ui.avisar(tr("Qualidade: %s") % tr(["baixa", "média", "alta"][qual]))
	elif e.is_action_pressed("idioma"):
		_idiomas()
	elif e.is_action_pressed("reiniciar") and (get_tree().paused or not cena.davi.controle):
		_recomecar()
	elif e.is_action_pressed("apagar") and get_tree().paused and not _demo:
		if Time.get_ticks_msec() - _apagar > 5000 or _apagar == 0:
			_apagar = Time.get_ticks_msec()
			ui.avisar("Aperte Delete de novo para apagar tarefas, mapa e caderno.")
		else:
			_apagar = 0
			_guardar_antes()
			Missoes.zerar()
			Missoes.salvar()
			Caderno.zerar()
			viagem = {}
			qual_cena = 6
			abrir()
	elif e.is_action_pressed("treino") and get_tree().paused:
		_refazer_treino()
	elif e.is_action_pressed("sair") and (get_tree().paused or not cena.davi.controle):
		_encerrar()

## Sair com a floresta ainda montada prendia o programa: primeiro ela e desfeita.
func _encerrar() -> void:
	get_viewport().disable_3d = true
	if is_instance_valid(cena):
		cena.queue_free()
	for i in 4:
		await get_tree().process_frame
	Diario.fim()
	get_tree().quit()

func _notification(o: int) -> void:
	if o == NOTIFICATION_WM_CLOSE_REQUEST:
		_encerrar()
	if o == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(cena) and cena.davi and cena.davi.controle and not OS.has_feature("editor") and not get_tree().paused:
		_pausar(true)
