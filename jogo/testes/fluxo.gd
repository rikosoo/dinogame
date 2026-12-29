extends Node
## Percorre o jogo de verdade: floresta, passagem para o vale, pausa, final e recomeco.
var falhas := 0
func ok(n: String, c: bool, d := "") -> void:
	print(("ok    " if c else "FALHA ") + n + "  " + d)
	falhas += int(not c)
func _seg(s: float) -> void:
	await get_tree().create_timer(s, true).timeout
	for k in 9000:                                   # a cena de um primeiro encontro pode ter comecado: espera ela acabar
		if not get_tree().get_nodes_in_group("encontros").any(func(n: Encontros) -> bool: return n.em_cena != ""):
			return
		await get_tree().process_frame
func _tecla(t: Key) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = t
		e.keycode = t
		e.pressed = p
		Input.parse_input_event(e)
		await get_tree().process_frame
func _foto(n: String) -> void:
	if OS.get_cmdline_user_args().size():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + n + ".png")
func _ready() -> void:
	Idioma.usar("pt", false)
	Nivel.usar(2, false)
	Partidas.pasta = "user://teste_"
	var foto := OS.get_cmdline_user_args().size() > 0
	Engine.time_scale = 10 if foto else 4
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.direto = true
	if foto:                 # com imagem, so o vale: sem placa de video as duas cenas demoram demais
		j.qual_cena = 1
		j.qual = 0
	Missoes.arquivo = "user://teste_fluxo.dat"          # nao mexe na partida de quem roda o teste
	Missoes.zerar()
	var caderno := Caderno.visto.duplicate()
	Treino.marcar(false)
	add_child(j)
	await _seg(2)
	if not foto:
		ok("a primeira partida começa no treino", j.cena is Treino)
		await _seg(4)
		var e := InputEventKey.new()
		e.physical_keycode = KEY_N
		e.pressed = true
		Input.parse_input_event(e)
		await _seg(4)
		e = e.duplicate()
		e.pressed = false
		Input.parse_input_event(e)
		for i in 60:                      # a cena demora mais em maquina ocupada
			if j.cena is Cerca and Missoes.partida.get("cena", -1) == 6:
				break
			await _seg(1)
		await _seg(2)
		ok("o treino leva à cerca e fica marcado", j.cena is Cerca and Treino.feito() and Missoes.partida.get("cena", -1) == 6)
		j.cena.abrigar(Cerca.ROMBO + Vector2(0, -5))
		Missoes.passo["cerca"] = 3
		await _tecla(KEY_ESCAPE)
		await _tecla(KEY_R)
		await _seg(4)
		ok("R na cerca volta ao último ponto", j.cena is Cerca and j.cena.davi.global_position.z < Cerca.LINHA and Missoes.passo["cerca"] == 3)
		Missoes.passo["cerca"] = 6
		Missoes.seguida = "principal"
		Mochila.zerar()
		j.cena.terminou.emit()
		await _seg(9)
		ok("a cerca leva à floresta, sem mochila", j.cena is Campo and Mochila.itens.pedra == 0 and Missoes.partida.get("cena", 0) == 0 and j.cena.davi.controle)
		ok("a floresta tem as cenas de primeiro encontro", j.cena.get_children().any(func(n: Node) -> bool: return n is Encontros))
		ok("os filhotes pastam no começo", j.cena._filhotes.size() == 2 and j.cena._filhotes[0].visible)
		var f: Davi = j.cena.davi
		await _tecla(KEY_TAB)
		await _seg(0.3)
		ok("Tab abre o caderno e pausa", j.ui.pagina.visible and j.ui.pagina.size.x > 600 and get_tree().paused)
		var antes: int = j.ui.pagina.i
		var vistos := {}
		for k in 4:
			await _tecla(KEY_L)
			vistos[Caderno.texto("deinonychus", 1)] = 1
		ok("L passa pelos quatro idiomas e volta", vistos.size() == 4 and Idioma.atual == "pt")
		await _tecla(KEY_D)
		ok("D vira a página", j.ui.pagina.i != antes)
		await _tecla(KEY_ESCAPE)
		await _seg(0.3)
		ok("Esc fecha o caderno sem pausar", not j.ui.pagina.visible and not get_tree().paused)
		await _tecla(KEY_M)
		await _seg(0.3)
		ok("M abre o mapa e pausa", j.ui.mapa.visible and get_tree().paused and j.ui.mapa.quem.distance_to(Vector2(f.global_position.x, f.global_position.z)) < 0.1)
		Missoes.achar("foto")
		var historia: bool = Missoes.seguida == "principal"
		await _tecla(KEY_W)
		ok("a foto não toma o lugar da história", historia and Missoes.seguida == "foto")
		await _tecla(KEY_S)
		ok("S e W escolhem a tarefa", Missoes.seguida == "principal", Missoes.seguida)
		await _tecla(KEY_M)
		await _seg(0.3)
		ok("M fecha", not j.ui.mapa.visible and not get_tree().paused)
		# escolher a dificuldade pela pausa
		await _tecla(KEY_ESCAPE)
		await _seg(0.2)
		await _tecla(KEY_J)
		ok("J na pausa abre a dificuldade", j.ui.escolha.visible and j.ui.escolha.opcoes.size() == 4 and j.ui.escolha.i == 2)
		await _tecla(KEY_W)
		await _tecla(KEY_ENTER)
		ok("Enter escolhe e segue em pausa", Nivel.atual == 1 and get_tree().paused and j.ui.escolha.pausa, str(Nivel.atual))
		Nivel.usar(2, false)
		await _tecla(KEY_ESCAPE)
		await _seg(0.2)
		ok("Esc volta ao jogo", not get_tree().paused)
		# salvar na estaca, mudar as coisas e abrir de novo
		var onde := f.global_position
		Missoes.passo["foto"] = 0
		j.cena.abrigar(Vector2(onde.x, onde.z), true)
		j.cena.salvar.emit()
		ok("a estaca oferece os três jogos", j.ui.escolha.visible and j.ui.escolha.opcoes.size() == 4 and get_tree().paused)
		await _tecla(KEY_S)
		await _tecla(KEY_S)
		await _tecla(KEY_ENTER)
		ok("salva só no escolhido", Partidas.ler(0).is_empty() and not Partidas.ler(1).is_empty() and Partidas.ler(2).is_empty() and not get_tree().paused)
		Missoes.passo["foto"] = 1
		Mochila.por("sinalizador", 1)
		await _tecla(KEY_ESCAPE)
		await _tecla(KEY_B)
		await _tecla(KEY_S)
		await _tecla(KEY_ENTER)
		await _seg(3)
		f = j.cena.davi
		ok("abrir devolve o lugar e as tarefas", j.cena is Campo and not get_tree().paused and Missoes.passo["foto"] == 0 and Vector2(f.global_position.x - onde.x, f.global_position.z - onde.z).length() < 6, "%s %s" % [onde, f.global_position])
		DirAccess.remove_absolute(Partidas._arquivo(1))
		DirAccess.remove_absolute(Partidas._arquivo(Partidas.ANTES))
		await _seg(3)
		f.ferir(1, f.global_position + Vector3.RIGHT)
		await _seg(2)
		ok("um golpe fere e não mata", f.ferimentos == 1 and not f.morto and j.ui._dor.modulate.a > 0.2)
		f.ferir(3, f.global_position + Vector3.RIGHT, "regra")
		await _seg(5)
		ok("morte escurece e mostra a regra", f.morto and j.ui._preto.color.a > 0.95 and j.ui._sub.text == "regra")
		await _seg(5)
		ok("renasce e a tela volta", not f.morto and f.controle and j.ui._preto.color.a < 0.05)
		f.ferir(3, f.global_position + Vector3.RIGHT, "regra")
		await _seg(1)
		await _tecla(KEY_R)            # recomecar no meio da morte nao pode quebrar nada
		await _seg(9)
		ok("R durante a morte recomeça limpo", j.cena is Campo and not j.cena.davi.morto and j.cena.eventos.get("mortes", 0) == 0 and j.ui._preto.color.a < 0.05)
		j.cena.terminou.emit()
	await _seg(9)
	ok("floresta leva ao vale", j.cena is Vale and j.cena.davi.controle)
	var d: Davi = j.cena.davi
	d.global_position = Vector3(-6, 30.4, 86)
	d.cam.yaw = 0.0
	d.cam.pitch = -0.12
	d.rotation.y = 0
	d.reset_physics_interpolation()
	await _seg(8)
	ok("cena do mirante começou", j.cena.eventos.has("mirante"))
	await _foto("f_cinema")
	await _tecla(KEY_ESCAPE)
	await _seg(0.5)
	ok("Esc pausa", get_tree().paused)
	await _foto("f_pausa")
	await _tecla(KEY_L)
	await _tecla(KEY_S)
	await _tecla(KEY_ENTER)
	ok("L na pausa muda a tela na hora", j.ui.escolha.pausa and j.ui.escolha.titulo == "PAUSED" and j.ui.escolha.opcoes[4][1] == "English")
	Idioma.usar("pt")
	await _tecla(KEY_ESCAPE)
	await _seg(0.3)
	ok("Esc volta", not get_tree().paused)
	j.cena.terminou.emit()
	await _seg(9)
	await _foto("f_fim")
	if foto:
		get_tree().quit(falhas)
		return
	ok("o vale leva à aldeia, com a mochila", j.cena is Aldeia and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 5 and j.ui._preto.color.a < 0.05)
	Mochila.por("sinalizador", 1)
	var leva: int = Mochila.itens.sinalizador
	j.cena.abrigar(Aldeia.CENTRO + Vector2(0, 8))
	await _tecla(KEY_ESCAPE)
	await _tecla(KEY_R)
	await _seg(3)
	ok("R na aldeia volta ao último ponto", j.cena is Aldeia and absf(j.cena.davi.global_position.z - Aldeia.CENTRO.y - 8) < 1 and Mochila.itens.sinalizador == leva)
	j.cena.salvar.emit()
	await _seg(0.3)
	ok("dá para salvar na aldeia", j.ui.escolha.visible and get_tree().paused)
	await _tecla(KEY_ESCAPE)
	await _seg(0.3)
	Missoes.passo["ficaram"] = 6
	Missoes.passo["caio"] = 4
	j.cena.eventos["cidade"] = true
	j.cena.terminou.emit()
	await _seg(6)
	ok("a placa leva à planície, com a mochila", j.cena is Planicie and j.cena.davi.controle and Mochila.itens.sinalizador == leva and Missoes.partida.get("cena", -1) == 7)
	await _tecla(KEY_M)
	await _seg(0.3)
	ok("o mapa abre na planície", j.ui.mapa.visible)
	await _tecla(KEY_M)
	await _seg(6)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("a estrada leva à cidade, com a mochila", j.cena is Cidade and j.cena.davi.controle and Mochila.itens.sinalizador == leva and Missoes.partida.get("cena", -1) == 8)
	j.cena.eventos["aldeia"] = true
	j.cena.terminou.emit()
	await _seg(6)
	ok("a placa da cidade volta à aldeia", j.cena is Aldeia and j.cena.davi.controle)
	j.qual_cena = 8
	Missoes.guardar_partida({})
	j.abrir()
	await _seg(6)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("da cidade se passa ao centro", j.cena is Centro and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 9)
	j.cena.eventos["volta"] = true
	j.cena.terminou.emit()
	await _seg(6)
	ok("do centro se volta à entrada", j.cena is Cidade)
	j.qual_cena = 9
	Missoes.guardar_partida({})
	j.abrir()
	await _seg(5)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("do centro se entra na central", j.cena is Central and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 10)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("da central se sai para a sirene", j.cena is Sirene and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 11)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("da galeria se sai no centro de visitantes", j.cena is Visitantes and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 33)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("de ônibus se chega ao navio", j.cena is Navio and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 34)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("pelo casco se chega ao pântano", j.cena is Pantano and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 12)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("pela escotilha se desce ao laboratório", j.cena is Submerso and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 13)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("pela parede selada se chega ao curral", j.cena is Dentro and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 14)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("a chuva leva à drenagem", j.cena is Cheia and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 35)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("pela drenagem se chega à represa", j.cena is Represa and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 41)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("pela crista se chega à montanha", j.cena is Nuvens and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 15)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("da montanha se chega às antenas", j.cena is Antenas and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 16)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("das antenas se segue Iara", j.cena is Abrigo and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 17)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("do abrigo se chega à mata em chamas", j.cena is Extincao and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 36)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("do incêndio se desce ao Complexo", j.cena is Complexo and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 18)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(7)
	ok("do Complexo se desce ao Núcleo", j.cena is Nucleo and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 19)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(4)
	await _seg(3)
	ok("do Núcleo vem a escolha", j.cena is Silencio and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 21)
	Missoes.passo["voz"] = Missoes.total("voz")
	j.cena.elevador.usado.emit()
	await _seg(5)
	ok("dá para voltar à aldeia sem escolher", j.cena is Aldeia and Missoes.passo["silencio"] == 0 and Missoes.seguida == "silencio")
	j.cena.eventos["cidade"] = true
	j.cena.terminou.emit()
	await _seg(5)
	ok("e a placa traz de volta à escolha", j.cena is Silencio)
	Missoes.final = "porta"
	j.cena._terminar()
	await _seg(7)
	ok("da escolha se chega ao epílogo", j.cena is Epilogo and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 22)
	j.cena._conversou = true
	j.cena._deixar()
	await _seg(16)
	ok("o epílogo leva à tela do final escolhido", j.ui._titulo.text == "PORTA ABERTA" and "1 " in j.ui._sub.text and not j.cena.davi.controle and Missoes.feita("silencio"))
	await _tecla(KEY_R)
	await _seg(3)
	ok("R volta à aldeia", j.cena is Aldeia and j.cena.davi.controle)
	Missoes.passo["avisou"] = Missoes.total("avisou")
	Missoes.passo["antes"] = 0
	j.cena.repor()
	j.cena.travessa.usado.emit()
	await _seg(6)
	ok("a tabuleta leva à travessa do hospital", j.cena is Vespera and Missoes.partida.get("cena", -1) == 23 and Missoes.seguida == "antes")
	Missoes.passo["antes"] = 12
	j.cena.volta.usado.emit()
	await _seg(6)
	ok("e a travessa volta à aldeia, com a fita", j.cena is Aldeia and j.cena.falar_tome.ativo and Missoes.seguida == "antes")
	Missoes.passo["antes"] = 0
	j.qual_cena = 11
	j.abrir()
	await _seg(2)
	ok("na rua da sirene também há tabuleta", j.cena is Sirene and j.cena.travessa.ativo)
	j.cena.travessa.usado.emit()
	await _seg(6)
	ok("que leva ao mesmo lugar", j.cena is Vespera)
	Missoes.passo["antes"] = 13
	Missoes.passo["avisou"] = 0
	j.qual_cena = 5
	j.abrir()
	await _seg(2)
	j.cena.eventos["floresta"] = true
	j.cena.terminou.emit()
	await _seg(6)
	ok("dá para voltar à floresta com a mochila", j.cena is Campo and Mochila.itens.sinalizador == leva)
	j.qual_cena = 5
	j.abrir()
	await _seg(2)
	await _tecla(KEY_F2)
	await _seg(2)
	ok("F2 leva à planície", j.cena is Planicie)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva à cidade", j.cena is Cidade)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva ao centro", j.cena is Centro)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva à central", j.cena is Central)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva à sirene", j.cena is Sirene)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva ao centro de visitantes", j.cena is Visitantes)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva ao navio", j.cena is Navio)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva ao pântano", j.cena is Pantano)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva ao laboratório", j.cena is Submerso)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva ao curral", j.cena is Dentro)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva à drenagem", j.cena is Cheia)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva à represa", j.cena is Represa)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva à montanha", j.cena is Nuvens)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva às antenas", j.cena is Antenas)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva ao abrigo", j.cena is Abrigo)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva à mata em chamas", j.cena is Extincao)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva ao Complexo", j.cena is Complexo)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva ao Núcleo", j.cena is Nucleo and not j.cena is Silencio)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva à escolha", j.cena is Silencio)
	await _tecla(KEY_F2)
	await _seg(3)
	ok("F2 leva ao epílogo", j.cena is Epilogo)
	await _tecla(KEY_F2)
	await _seg(2)
	ok("F2 leva à área de teste", j.cena is AreaTeste)
	await _tecla(KEY_F2)
	await _seg(2)
	ok("F2 volta à floresta", j.cena is Campo)
	# entrar no posto e voltar para o mesmo mundo
	var c: Campo = j.cena
	Mochila.por("sinalizador", 2)
	for p: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if p.get_meta("id") == 4:
			p.pegar()
	c.bando.acabado = true
	c._seguro = 49.0
	c.posto.entrar.emit()
	await _seg(5)
	ok("a porta leva ao posto com a mochila", j.cena is Sala and Mochila.itens.sinalizador == 2 and j.cena.davi.controle)
	await _tecla(KEY_ESCAPE)
	await _tecla(KEY_R)
	await _seg(3)
	ok("R no posto recomeça só o posto", j.cena is Sala and Mochila.itens.sinalizador == 2 and not j.viagem.is_empty())
	Mochila.por("sinalizador", -1)
	j.cena.terminou.emit()
	await _seg(6)
	var v := j.cena as Campo
	ok("sair devolve ao campo, com a luz acesa", v != null and v.posto.ligado and v.davi.controle and Vector2(v.davi.global_position.x - Campo.POSTO.x, v.davi.global_position.z - Campo.POSTO.y).length() < 12 and j.ui._preto.color.a < 0.05)
	ok("o mundo lembra do que ele fez", v.bando.acabado and v._seguro == 49.0 and Mochila.itens.sinalizador == 1 and not get_tree().get_nodes_in_group("pegaveis").any(func(p: Pegavel) -> bool: return p.get_meta("id", -1) == 4))
	v.davi.ferir(3, Vector3.ZERO, "x")
	await _seg(9)
	ok("morrer depois do posto funciona", not v.davi.morto and v.posto.ligado and absf(v.davi.global_position.z - 49) < 1, "%s seguro %s abrigo %s" % [v.davi.global_position, v._seguro, v.abrigo])
	# do mirante velho ao amanhecer, e de volta ao mesmo mundo
	v.davi.ferimentos = 0
	v.eventos["amanhecer"] = true
	v.davi.controle = false
	v.viajar.emit()
	await _seg(6)
	ok("o mirante leva ao amanhecer, sem mexer na partida", j.cena is Travessia and j.cena.davi.controle and Missoes.partida.get("cena", -1) == 0)
	Missoes.achar("travessia")
	Missoes.avancar("travessia", 0)
	j.cena._ir_embora()
	await _seg(8)
	v = j.cena as Campo
	ok("e devolve ao pé do mirante, com o mundo igual", v != null and v.posto.ligado and v.bando.acabado and v.davi.controle and Vector2(v.davi.global_position.x, v.davi.global_position.z).distance_to(Mundo.MIRANTE) < 11 and Missoes.feita("travessia") and Mochila.itens.sinalizador == 1 and not v.eventos.has("amanhecer"), str(v.davi.global_position) if v else "")
	j.qual_cena = 22
	j.abrir()
	await _seg(3)
	j.cena.eventos["fim"] = true
	j.cena.terminou.emit()
	await _seg(4)
	await _tecla(KEY_F2)
	await _seg(2)
	ok("F2 na tela final volta à floresta", j.cena is Campo)
	await _tecla(KEY_F2)
	await _seg(4)
	ok("F2 leva à sala do gerador", j.cena is Sala and j.cena.davi.controle and Mochila.itens.pedra == 2)
	j.cena.ela.recolher(j.cena.davi.global_position + Vector3(0.6, 0, -0.6))
	j.cena.ela.estado = Imitadora.FAREJA
	await _seg(5)
	ok("encostar nela mata e ensina a regra", j.cena.davi.morto and "escuta" in j.ui._sub.text)
	await _seg(5)
	ok("renasce na sala", not j.cena.davi.morto and j.cena.davi.controle)
	j.cena.terminou.emit()
	await _seg(5)
	ok("sair da sala mostra o fim", j.ui._titulo.text == "VOCÊ SAIU")
	await _tecla(KEY_ESCAPE)
	await _tecla(KEY_N)
	await _seg(3)
	ok("N na pausa refaz o treino", j.cena is Treino and not get_tree().paused)
	# missao 1 no meio de uma partida que ja esta na aldeia
	Missoes.guardar_partida({"cena": 5, "seguro": Aldeia.CENTRO + Vector2(0, 8), "mochila": Mochila.copia()})
	j.qual_cena = 6
	j.abrir()
	await _seg(3)
	var na_cerca: bool = j.cena is Cerca and Missoes.passo["cerca"] == 0
	j.cena.abrigar(Cerca.ROMBO)
	Missoes.passo["cerca"] = 6
	j.cena.terminou.emit()
	await _seg(9)
	ok("refazer a missão 1 devolve à aldeia", na_cerca and j.cena is Aldeia and absf(j.cena.davi.global_position.z - Aldeia.CENTRO.y - 8) < 1)
	Missoes.guardar_partida({})
	# fechar e abrir de novo: continua no ultimo ponto seguro
	j.qual_cena = 0
	await j.abrir()
	await _seg(4)
	j.cena.abrigar(Lugares.ABRIGOS.vila)
	Missoes.visitar("vila")
	Mochila.por("curativo", 2)
	j.cena.guardar()
	j.queue_free()
	await _seg(0.5)
	Missoes.zerar()
	Mochila.zerar()
	Missoes.ler()
	Treino.marcar(true)
	j = load("res://cenas/jogo.tscn").instantiate()
	j.direto = true
	add_child(j)
	await _seg(9)
	var onde: Vector3 = j.cena.davi.global_position
	ok("abrir de novo continua na vila, com a mochila", j.cena is Campo and Vector2(onde.x, onde.z).distance_to(Lugares.ABRIGOS.vila) < 1 and Mochila.itens.curativo >= 2 and Missoes.achada("foto") and Missoes.lugares.has("vila"), str(onde))
	await _tecla(KEY_ESCAPE)
	await _tecla(KEY_R)
	await _seg(9)
	ok("R volta ao começo da trilha sem perder as tarefas", absf(j.cena.davi.global_position.z - Mundo.INICIO.y) < 1 and Missoes.achada("foto"))
	await _tecla(KEY_ESCAPE)
	await _tecla(KEY_DELETE)
	await _seg(0.3)
	ok("um Delete só avisa", Missoes.achada("foto") and get_tree().paused)
	await _tecla(KEY_DELETE)
	await _seg(9)
	ok("dois apagam tudo", not Missoes.achada("foto") and Missoes.lugares.is_empty() and Missoes.porcento() == 0 and j.cena is Cerca and not get_tree().paused, "%s %d %s" % [Missoes.lugares, Missoes.porcento(), Missoes.passo])
	Caderno.visto = caderno
	Caderno.salvar()
	Missoes.gravar = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Missoes.arquivo))
	print("fluxo: ", "TUDO OK" if falhas == 0 else "%d FALHAS" % falhas)
	get_tree().quit(falhas)
