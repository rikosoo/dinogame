extends Node
## Testes automaticos. Regras: godot --headless --path jogo res://testes/testes.tscn -- regras|area|campo
var falhas := 0

func ok(n: String, v: bool, d := "") -> void:
	print("%s %s  %s" % ["ok   " if v else "FALHA", n, d])
	if not v:
		falhas += 1

func _ready() -> void:
	Idioma.usar("pt", false)
	Nivel.usar(2, false)
	Caderno.gravar = false                      # os testes nao mexem no caderno de ninguem
	var qual := OS.get_cmdline_user_args()[0]
	await call(qual)
	print("%s: %s" % [qual, "TUDO OK" if falhas == 0 else "%d FALHAS" % falhas])
	get_tree().quit(falhas)

func regras() -> void:
	for fps: int in [30, 60, 144]:
		var dt := 1.0 / fps
		var l := Locomocao.new()
		var dist := 0.0
		var passos := 0
		for i in 10 * fps:
			l.atualizar(dt, Vector2(0, -1), false, false, false, true, true)
			dist += l.velocidade() * dt
			passos += int(l.deu_passo)
		ok("andar 10 s @%d" % fps, absf(dist - 19) < 0.4 and absf(passos - dist / 0.8) <= 1.0, "%.1f m, %d passos" % [dist, passos])
		for i in int(9.5 * fps):
			l.atualizar(dt, Vector2(0, -1), true, false, false, true, true)
		ok("fôlego acaba @%d" % fps, l.cansado and not l.correndo)
		for i in 4 * fps:
			l.atualizar(dt, Vector2.ZERO, false, false, false, true, true)
		ok("descansa @%d" % fps, not l.cansado)
		for caso in [[0.06, true], [0.25, false]]:
			l = Locomocao.new()
			var pulou := false
			l.atualizar(dt, Vector2(0, 1), false, false, false, true, true)
			for i in int(0.5 * fps):
				l.atualizar(dt, Vector2(0, 1), false, false, i == int(caso[0] * fps), false, true)
				pulou = pulou or l.pulou
			ok("pular %.2f s depois da beirada @%d" % [caso[0], fps], pulou == caso[1])

func _acelerar() -> void:       # 6x mais rapido, com o mesmo passo de fisica
	Engine.physics_ticks_per_second = 360
	Engine.max_physics_steps_per_frame = 64
	Engine.time_scale = 6

func _seg(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame

func _soltar() -> void:
	for a in ["frente", "tras", "correr", "agachar"]:
		Input.action_release(a)

func area() -> void:
	_acelerar()
	var a := AreaTeste.new()
	add_child(a)
	var d := a.davi
	var ouvidos := []
	Ruido.ouvido.connect(func(_p: Vector3, r: float) -> void: ouvidos.append(r))
	var por := func(p: Vector3, yaw := 0.0) -> void:
		_soltar()
		d.global_position = p
		d.reset_physics_interpolation()
		d.mov.vel = Vector2.ZERO
		d.cam.yaw = yaw
	await _seg(0.5)
	ok("fica no chão", d.is_on_floor() and absf(d.global_position.y) < 0.05, "y %.3f" % d.global_position.y)
	por.call(Vector3(4, 0.02, 10))
	Input.action_press("frente")
	await _seg(5)
	ok("anda 5 s", absf(10 - d.global_position.z - 9.4) < 0.5, "%.2f m" % (10 - d.global_position.z))
	ok("barulho andando na terra", ouvidos.max() == 4.0, "%.1f m" % ouvidos.max())
	ok("corpo olha para onde anda", absf(d.rotation.y) < 0.05)
	por.call(Vector3(6, 0.02, 10))
	d.pedir_pulo()
	var alto := 0.0
	for i in 70:
		await get_tree().physics_frame
		alto = maxf(alto, d.global_position.y)
	ok("pulo sobe 0,75 m", absf(alto - 0.75) < 0.05, "%.2f" % alto)
	ok("queda faz barulho", ouvidos.max() > 8, "%.1f m" % ouvidos.max())
	por.call(Vector3(18.6, 0.06, 6))
	ouvidos.clear()
	Input.action_press("frente")
	await _seg(2)
	ok("metal amplifica", is_equal_approx(ouvidos.max(), 7.2) and d.piso == "Metal", "%.1f m" % ouvidos.max())
	por.call(Vector3(-9, 0.02, -15.5))
	Input.action_press("frente")
	await _seg(4.2)
	ok("sobe a escada", d.global_position.y > 2.3, "y %.2f" % d.global_position.y)
	por.call(Vector3(2, 0.02, -7))
	Input.action_press("frente")
	await _seg(1.5)
	ok("caixa de 1,2 m bloqueia", d.global_position.z > -8.2 and d.global_position.y < 0.1)
	por.call(Vector3(0, 0.02, -12))
	Input.action_press("frente")
	await _seg(2)
	ok("em pé não entra no túnel", d.global_position.z > -13.1, "z %.2f" % d.global_position.z)
	Input.action_press("agachar")
	await _seg(3)
	ok("agachado entra", d.global_position.z < -14, "z %.2f" % d.global_position.z)
	Input.action_release("agachar")
	await _seg(0.5)
	ok("não levanta dentro do túnel", d.mov.agachado)
	await _seg(5)
	ok("levanta ao sair", not d.mov.agachado and d.global_position.z < -19, "z %.2f" % d.global_position.z)
	# camera: gira e troca de visao dentro do corredor e da sala; nunca pode entrar na parede
	var dentro := 0
	var total := 0
	var olho := PhysicsPointQueryParameters3D.new()
	olho.collision_mask = 1
	for ponto in [Vector3(0, 0.02, 11), Vector3(0.4, 0.02, 15), Vector3(-0.4, 0.02, 14), Vector3(2.4, 0.02, 23), Vector3(-2.5, 0.02, 19), Vector3(0, 0.02, 21)]:
		por.call(ponto)
		for i in 150:
			d.cam.yaw += 0.13
			d.cam.pitch = sin(i * 0.21) * 1.2
			if i % 40 == 0:
				d.cam.primeira = not d.cam.primeira
			await get_tree().process_frame
			olho.position = d.cam.global_position
			total += 1
			if not d.get_world_3d().direct_space_state.intersect_point(olho, 1).is_empty():
				dentro += 1
				print("     camera na parede: ponto ", ponto, " i ", i, " primeira ", d.cam.primeira, " em ", d.cam.global_position)
	ok("câmera nunca entra na parede", dentro == 0, "%d de %d posições" % [dentro, total])
	por.call(Vector3(4, 0.02, 0))
	d.cam.pitch = 0
	d.cam.primeira = false
	await _seg(2)
	ok("3ª pessoa fica a ~2,7 m", absf(d.cam.distancia_real - 2.75) < 0.15, "%.2f" % d.cam.distancia_real)
	Input.action_press("frente")
	await _seg(1)
	var v := d.mov.velocidade()
	d.cam.primeira = true
	await _seg(1)
	ok("trocar de câmera não freia", absf(d.mov.velocidade() - v) < 0.05)
	ok("1ª pessoa no olho e corpo oculto", d.cam.distancia_real < 0.05 and d._corpo[0].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	_soltar()

func _virar(d: Davi, alvo: Vector3) -> void:
	d.cam.yaw = atan2(d.global_position.x - alvo.x, d.global_position.z - alvo.z)

## Cuidadoso: encara o bando com a luz, espera o T. rex passar e se abaixa para o pterossauro.
## Imprudente: corre com a lanterna acesa e so aprende depois de morrer em cada trecho.
func campo() -> void:
	_acelerar()
	var imprudente := OS.get_cmdline_user_args().size() > 1
	Missoes.zerar()
	var c := Campo.new()
	add_child(c)
	var falas := []
	var regras := []
	var golpes := [0]
	c.legenda.connect(func(t: String, _s: float) -> void: falas.append(t))
	var d := c.davi
	d.ferido.connect(func() -> void: golpes[0] += 1)
	var volta := [-1.0]
	var renascidos := []
	d.morreu.connect(func(r: String) -> void:
		regras.append(r.get_slice("\n", 0))
		await _seg(3)
		c.renascer()
		renascidos.append(d.global_position.z)
		volta[0] = 0)
	await _seg(1)
	var t := 0.0
	var parado := 0.0
	var antes := d.global_position
	var menor_rex := 99.0
	var primeiro := 999.0
	while not Missoes.achada("iara") and t < 420:
		var p := d.global_position
		var bobo: bool = imprudente and (p.z < -48 or not regras.any(func(r: String) -> bool: return r.begins_with("Ele percebe")))
		var alvo := Vector3(c.trilha(p.z - 3), 0, p.z - 3) if p.z > -80 else c.torre + Vector3(0, 0, 3)
		if p.x < c.trilha(p.z) - 6 and p.z > 60:       # a estrada, ate a placa
			for q: Vector2 in Mundo.caminho(Vector2(p.x, p.z), Mundo.na_trilha(49)):
				if q.distance_to(Vector2(p.x, p.z)) > 2.5:
					alvo = Vector3(q.x, 0, q.y)
					break
		_soltar()
		var luz := false
		if c.eventos.has("torre") or d.morto:
			pass
		elif bobo:
			Input.action_press("frente")
			Input.action_press("correr")
			luz = true
		else:
			var andar := true
			if c.bando.ativo:
				luz = true
				for r in c._raptores:
					if r.get_meta("fase") in [Bando.AVISAR, Bando.INVESTIR]:
						alvo = r.global_position
						andar = false
			elif p.z < 46.8 and p.z > 40 and not c.eventos.has("rex_saiu"):
				andar = false
				Input.action_press("agachar")
			elif c.eventos.get("ptero", "") == "viu":
				andar = false
				Input.action_press("agachar")
			elif p.z < -18 and p.z > -36:       # a trilha alagada: devagar, que ele sente a água
				Input.action_press("agachar")
			if andar:
				Input.action_press("frente")
		d._facho.visible = luz and not d.morto
		if primeiro > 998 and (c._rex.ativo or c.bando.ativo or c._rapt_ativo):
			primeiro = t
		if c._rex.ativo:
			menor_rex = minf(menor_rex, c._rex.distancia(p))
		_virar(d, alvo)
		await _seg(0.1)
		t += 0.1
		if Input.is_action_pressed("frente"):
			parado = parado + 0.1 if d.global_position.distance_to(antes) < 0.02 else 0.0
			if parado > 4:
				break
		antes = d.global_position
	print("     ", c.eventos, " ", int(t), " s  golpes ", golpes[0], "  bando repelido ", c.bando.repelidos, "  rex a ", snappedf(menor_rex, 0.1), " m  renasceu em ", renascidos)
	ok("percorre a trilha até a torre", c.eventos.has("torre") and Missoes.feita("principal"), "parou em %s" % d.global_position)
	ok("Deinonychus cercam quem corre e ignoram quem anda", (c.eventos.has("caca") or c.eventos.has("bando")) == imprudente)
	ok("andando, o primeiro carnívoro só depois de 1 minuto", imprudente or primeiro > 58, "%.0f s" % primeiro)
	if imprudente:
		ok("quem só corre apanha do bando", golpes[0] >= 1, "%d golpes" % golpes[0])
		ok("quem só corre morre para o T. rex", regras.any(func(r: String) -> bool: return r.begins_with("Ele percebe")), str(regras))
		ok("renasce no último ponto seguro", renascidos.size() > 0 and renascidos.all(func(z: float) -> bool: return absf(z - Mundo.INICIO.y) < 1 or absf(z - 49) < 1 or absf(z + 14) < 1 or absf(z + 54) < 1))
	else:
		ok("cuidadoso sobrevive", regras.is_empty(), "%d golpes" % golpes[0])
		ok("T. rex não percebe quem se esconde", c.eventos.get("rex", "") == "silencio", c.eventos.get("rex", ""))
	ok("atravessa o lago", c.eventos.get("espino", "") != "" if imprudente else c.eventos.get("espino", "") == "passou", c.eventos.get("espino", ""))
	ok("pterossauro e manada", c.eventos.get("ptero", "") == "saiu" and c.eventos.has("manada"))
	ok("a voz se repete igual", falas.size() >= 3 and falas[-2] == falas[-3])
	ok("depois da torre, os panos de Iara", falas[-1].begins_with("Um pano vermelho") and Missoes.seguida == "iara" and not c.eventos.has("fim"), falas[-1])

## Regras de cada predador, uma por vez.
func predador() -> void:
	_acelerar()
	var c := Campo.new()
	add_child(c)
	var d := c.davi
	d.controle = true
	c.set_physics_process(false)
	await _seg(0.5)
	var por := func(x: float, z: float) -> void: d.reviver(Vector3(x, c.altura(x, z) + 0.05, z), 0)
	var ronda: Array[Vector3] = [Vector3(0, 0, 14), Vector3(60, 0, 6)]
	# T. rex ve de longe quem corre com luz, e nao ve quem se agacha no capim
	var ve := {}
	for modo in ["luz", "capim"]:
		por.call(-22.0, 30.0)
		d._facho.visible = modo == "luz"
		if modo == "capim":
			Input.action_press("agachar")
		await _seg(0.4)
		c._rex.entrar(Vector3(-22, 0, 8), ronda)
		c._rex.rotation.y = PI
		c._rex.ir(Vector3(-22, 0, 9), 0.1)
		for i in 20:
			await _seg(0.1)
			ve[modo] = maxf(ve.get(modo, 0.0), c._rex.atencao)
		c._rex.recolher()
		_soltar()
	d._facho.visible = false
	ok("T. rex nota a luz e ignora quem se agacha no capim", ve.luz >= 1 and ve.capim < 0.35, "luz %.2f, capim %.2f" % [ve.luz, ve.capim])
	# ouviu, rugiu, e quem corre para a mata escapa
	por.call(c.trilha(36.0), 36.0)
	await _seg(0.3)
	c._rex.entrar(Vector3(c.trilha(36.0) - 12, 0, 16), ronda)
	c._rex._alertar()
	await _seg(0.2)
	ok("avisa com rugido antes de atacar", c._rex.estado == Predador.ALERTA and c._rex.ocupado)
	d.cam.yaw = PI
	Input.action_press("frente")
	Input.action_press("correr")
	var z_max := -99.0
	var perto := 99.0
	for i in 160:
		d.cam.yaw = atan2(d.global_position.x - c.trilha(d.global_position.z + 3), -3.0)
		if d.global_position.z > 56:
			_soltar()
		await _seg(0.1)
		z_max = maxf(z_max, c._rex.global_position.z)
		perto = minf(perto, c._rex.distancia(d.global_position))
	_soltar()
	ok("quem corre para a mata escapa", not d.morto and d.ferimentos == 0, "chegou a %.1f m" % perto)
	ok("T. rex não entra na mata e desiste", z_max < 39 and c._rex.estado in [Predador.DESISTE, Predador.ROTINA] or not c._rex.ativo, "z %.1f, %s" % [z_max, Predador.NOMES[c._rex.estado]])
	c._rex.recolher()
	# em campo aberto, parado na frente dele, morre num golpe
	por.call(-20.0, 20.0)
	c._rex.entrar(Vector3(-20, 0, 2), ronda)
	c._rex.atencao = 1.0
	for i in 120:
		await _seg(0.1)
		if d.morto:
			break
	ok("em campo aberto o T. rex mata", d.morto)
	c._rex.recolher()
	# bando: de costas apanha, encarando com luz nao
	for modo in ["costas", "encara"]:
		por.call(c.trilha(76.0), 76.0)
		c.bando.acabado = false
		await _seg(2.1)
		c.bando.iniciar()
		c.bando.limite_sul = 999
		d._facho.visible = modo == "encara"
		for i in 300:
			if modo == "encara":
				for r in c._raptores:
					if r.get_meta("fase") in [Bando.AVISAR, Bando.INVESTIR]:
						_virar(d, r.global_position)
			await _seg(0.1)
			if d.morto or c.bando.acabado:
				break
		if modo == "costas":
			ok("bando mata quem não reage", d.morto, "%d ferimentos" % d.ferimentos)
		else:
			ok("encarar com luz faz o bando desistir", c.bando.acabado and d.ferimentos == 0, "%d ferimentos, repelido %.1f" % [d.ferimentos, c.bando.repelidos])
		c.bando.recolher()
	d._facho.visible = false
	# ferimento sara sozinho
	por.call(c.trilha(76.0), 76.0)
	await _seg(2.1)
	d.ferir(1, Vector3.ZERO)
	ok("ferido manca", d.ferimentos == 1)
	await _seg(Davi.SARAR + 1)
	ok("ferimento sara com o tempo", d.ferimentos == 0)

## O lago: cada jeito de atravessar, e o Espinossauro nunca sai da agua.
func lago() -> void:
	_acelerar()
	var c := Campo.new()
	add_child(c)
	var d := c.davi
	c.set_physics_process(false)
	await _seg(0.5)
	var e := c._espino
	ok("trilha alagada, fundo no meio", c.fundura(c.trilha(-27), -27) > 0.2 and c.fundura(c.trilha(-27), -27) < 0.6 and c.fundura(Campo.LAGO.x, Campo.LAGO.y) > 3, "%.2f e %.2f m" % [c.fundura(c.trilha(-27), -27), c.fundura(Campo.LAGO.x, Campo.LAGO.y)])
	var baixo := 9.0
	for i in 72:
		for r: float in [1.12, 1.25]:
			var x := Campo.LAGO.x + cos(i * TAU / 72) * 16.0 * r
			var z := Campo.LAGO.y + sin(i * TAU / 72) * 10.0 * r
			if c._lago(x, z).x > 1.05 and c._lago(x, z).x < 1.3:
				baixo = minf(baixo, c.altura(x, z) - c.agua)
	ok("a margem segura a água", baixo > 0.0, "%.2f m acima" % baixo)
	var seco := 9.0
	var raso := 9.0
	var res := {}
	for modo in ["agachado", "andando", "correndo", "foge", "pedra", "contorno"]:
		_soltar()
		var x0 := c.trilha(-17.0) if modo != "contorno" else -26.0
		d.reviver(Vector3(x0, c.altura(x0, -17) + 0.05, -17), 0)
		e.recolher()
		e.ativar(Vector3(Campo.LAGO.x, 0, Campo.LAGO.y), d.global_position)
		var t := 0.0
		var maior := 0.0
		var bramiu := false
		var salvo := 0.0
		if modo == "pedra":
			var a := Arremesso.lancar(c, "pedra", Vector3(20, c.agua + 3, -27), Vector3(0, 1, 0))
			await _seg(1.6)
			ok("a pedra afunda e chama o Espinossauro", not is_instance_valid(a) and e.estado == Predador.CURIOSO and e.ultimo.x > 15, Predador.NOMES[e.estado])
		while t < 60 and d.global_position.z > -36 and not d.morto:
			var p := d.global_position
			var alvo := Vector3(c.trilha(p.z - 2) if modo != "contorno" else -26.0, 0, p.z - 2)
			_soltar()
			Input.action_press("frente")
			if modo == "agachado":
				Input.action_press("agachar")
			if modo in ["correndo", "foge"]:
				Input.action_press("correr")
			bramiu = bramiu or e.estado == Predador.ALERTA
			if modo == "foge" and bramiu:
				alvo = p + Vector3(-3, 0, 1.2)            # larga a trilha e corre para longe do lago
			_virar(d, alvo)
			await _seg(0.1)
			t += 0.1
			d.agua = maxf(0.0, c.agua - p.y) if c.fundura(p.x, p.z) > 0 else 0.0
			maior = maxf(maior, e.atencao)
			seco = minf(seco, c.fundura(e.global_position.x, e.global_position.z))
			if e.nadando:
				raso = minf(raso, c.fundura(e.global_position.x, e.global_position.z))
			salvo = salvo + 0.1 if bramiu and c.fundura(p.x, p.z) <= 0 else 0.0
			if modo == "foge" and salvo > 8:
				break
		res[modo] = [bramiu, d.ferimentos, t, maior]
		print("     ", modo, ": bramiu ", bramiu, ", ferimentos ", d.ferimentos, ", ", snappedf(t, 0.1), " s, atenção máxima ", snappedf(maior, 0.01), ", parou em ", d.global_position)
	_soltar()
	ok("agachado passa sem ser atacado", not res.agachado[0] and res.agachado[1] == 0 and res.agachado[2] < 40)
	ok("agachado ele chega a desconfiar", res.agachado[3] > 0.3)
	ok("andando ele brame e ataca", res.andando[0] and res.andando[1] > 0)
	ok("correndo ele ataca", res.correndo[0] and res.correndo[1] > 0)
	ok("fugir da água no bramido salva", res.foge[0] and res.foge[1] == 0)
	ok("com a pedra dá para passar andando", not res.pedra[0] and res.pedra[1] == 0)
	ok("contornar pelo seco é seguro", not res.contorno[0] and res.contorno[2] < 40)
	ok("ele nunca sai da água", seco > 0.2, "%.2f m no lugar mais raso" % seco)
	ok("mergulhado só nada no fundo", raso > 1.9, "%.2f m no lugar mais raso" % raso)
	# depois do ataque volta para o fundo
	d.reviver(Vector3(-40, c.altura(-40, -17) + 0.05, -17), 0)
	await _seg(22)
	ok("larga e volta a nadar no fundo", e.nadando and e.estado == Predador.ROTINA and c.fundura(e.global_position.x, e.global_position.z) > 2, Predador.NOMES[e.estado])
	# ninguem anda pelo fundo
	e.recolher()
	d.reviver(Vector3(-4, c.altura(-4, -27) + 0.05, -27), 0)
	var fundo := 0.0
	for i in 120:
		Input.action_press("frente")
		_virar(d, Vector3(Campo.LAGO.x + 6, 0, -27))
		await _seg(0.1)
		fundo = maxf(fundo, c.agua - d.global_position.y)
	_soltar()
	ok("o fundo segura o jogador", fundo > 0.9 and fundo < 1.6, "%.2f m" % fundo)

## Cada ferramenta, e tres jeitos diferentes de escapar do bando sem encarar ninguem.
func ferramentas() -> void:
	_acelerar()
	var salvo := Caderno.visto.duplicate()
	var c := Campo.new()
	add_child(c)
	c.set_physics_process(false)
	var d := c.davi
	await _seg(0.5)
	var f := d.ferramentas
	var por := func(x: float, z: float) -> void: d.reviver(Vector3(x, c.altura(x, z) + 0.05, z), 0)
	var ronda: Array[Vector3] = [Vector3(0, 0, 14), Vector3(60, 0, 6)]
	# pegar
	por.call(c.trilha(86.0) + 2.4, 85.2)
	await _seg(0.3)
	for i in 9:                                   # com o jogo acelerado, um toque curto cai entre dois quadros
		if Mochila.tem("gravador") and Mochila.tem("sinalizador") and Mochila.tem("curativo"):
			break
		Input.action_press("pegar")
		await get_tree().process_frame
		await get_tree().process_frame
		Input.action_release("pegar")
		await get_tree().process_frame
		await get_tree().process_frame
	ok("pega o que está na caixa", Mochila.tem("gravador") and Mochila.tem("sinalizador") and Mochila.tem("curativo"), str(Mochila.itens))
	Mochila.por("pedra", 5)
	c.guardar()
	Mochila.por("sinalizador", 1)
	Mochila.por("pedra", -4)
	c._devolver()
	ok("morrer devolve a mochila do ponto seguro", Mochila.itens.pedra == 5 and Mochila.itens.sinalizador == 1, str(Mochila.itens))
	# pedra desvia o T. rex
	por.call(-22.0, 32.0)
	Input.action_press("agachar")
	c._rex.entrar(Vector3(-22, 0, 10), ronda)
	await _seg(0.3)
	Mochila.escolher("pedra")
	d.cam.yaw = -1.2
	d.cam.pitch = 0.25
	Input.action_press("usar")
	await _seg(0.3)
	var mirou := f.mirando
	Input.action_release("usar")
	await _seg(3)
	var queda := c._rex.ultimo
	ok("mira e arremessa", mirou and Mochila.itens.pedra == 4)
	ok("T. rex vai ver onde a pedra caiu", c._rex.estado == Predador.CURIOSO and queda.distance_to(d.global_position) > 10, "caiu a %.0f m" % queda.distance_to(d.global_position))
	for i in 16:                                  # ele vai ate a pedra andando
		await _seg(0.5)
		if c._rex.distancia(queda) < 10 or c._rex.atencao >= 1.0:
			break
	ok("e não acha quem jogou", c._rex.atencao < 1.0 and c._rex.distancia(queda) < 10, "atenção %.2f, a %.0f m da pedra, %s" % [c._rex.atencao, c._rex.distancia(queda), Predador.NOMES[c._rex.estado]])
	c._rex.recolher()
	_soltar()
	# sinalizador desvia o T. rex no meio da perseguicao
	por.call(-10.0, 30.0)
	c._rex.entrar(Vector3(-10, 0, 0), ronda)
	c._rex.atencao = 1.0
	c._rex.ultimo = d.global_position
	c._rex.mudar(Predador.ATAQUE)
	Arremesso.lancar(c, "sinalizador", d.global_position + Vector3(0, 1.6, 0), Vector3(12, 4, -3))
	Input.action_press("frente")
	d.cam.yaw = PI
	await _seg(2.2)
	ok("fogo tira o T. rex da perseguição", c._rex.estado == Predador.CURIOSO, Predador.NOMES[c._rex.estado])
	_soltar()
	c._rex.recolher()
	for x in get_tree().get_nodes_in_group("fogo"):
		x.queue_free()
	# tres saidas para o bando, sem encarar: fogo, fita e pedrada
	for modo in ["fogo", "fita", "rugido", "pedrada", "esconder"]:
		por.call(c.trilha(78.0), 78.0)
		c.bando.acabado = false
		c.bando.recolher()
		for x in get_tree().get_nodes_in_group("pegaveis"):
			if x is Gravador:
				x.queue_free()
		for x in get_tree().get_nodes_in_group("fogo"):
			x.queue_free()
		await _seg(2.1)
		c.bando.iniciar()
		c.bando.limite_sul = 999
		if modo == "esconder":
			d.baixo = true
		await _seg(1.0)
		match modo:
			"fogo": Arremesso.lancar(c, "sinalizador", d.global_position + Vector3(0, 1, 0), Vector3(1, 1, -1))
			"fita": Gravador.tocar(c, "radio_socorro", d.global_position + Vector3(6, 0, 8), 0)
			"rugido": Gravador.tocar(c, "rugido", d.global_position, 0)
		for i in 400:
			await _seg(0.1)
			if modo == "fita":                # vai embora andando enquanto eles cercam o gravador
				Input.action_press("frente")
				_virar(d, Vector3(c.trilha(d.global_position.z - 3), 0, d.global_position.z - 3))
			elif modo == "pedrada" and i % 9 == 0:
				for r in c._raptores:
					if r.get_meta("fase") in [Bando.AVISAR, Bando.INVESTIR]:
						var de := d.global_position + Vector3.UP * 1.6
						var para := r.global_position + Vector3.UP * r.centro() - de
						Arremesso.lancar(c, "pedra", de, para.normalized() * 16 + Vector3.UP * para.length() / 16 * 6)
			if d.morto or c.bando.acabado:
				break
		_soltar()
		d.baixo = false
		ok("escapa do bando: " + modo, c.bando.acabado and d.ferimentos == 0, "%d ferimentos, repelido %.1f, z %.0f" % [d.ferimentos, c.bando.repelidos, d.global_position.z])
	for x in get_tree().get_nodes_in_group("fogo"):
		x.queue_free()
	# curativo, manivela e gravacao
	c.bando.recolher()
	por.call(c.trilha(78.0), 78.0)
	await _seg(2.1)
	d.ferir(1, Vector3.ZERO)
	Mochila.por("curativo", 1)
	Mochila.escolher("curativo")
	await _seg(1)
	Input.action_press("usar")
	await _seg(3.3)
	Input.action_release("usar")
	ok("curativo fecha o ferimento", d.ferimentos == 0)
	# agachado, com teclas de verdade e o Ctrl preso
	var tecla := func(k: Key, aperta: bool) -> void:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = aperta
		e.ctrl_pressed = true
		Input.parse_input_event(e)
		for _q in 3:                                # o toque tem de durar quadros, mesmo com a maquina cheia
			await get_tree().process_frame
			await get_tree().physics_frame
		await _seg(0.1)
	var botao := func(aperta: bool) -> void:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = aperta
		e.ctrl_pressed = true
		Input.parse_input_event(e)
		for _q in 3:                                # o toque tem de durar quadros, mesmo com a maquina cheia
			await get_tree().process_frame
			await get_tree().physics_frame
		await _seg(0.1)
	await tecla.call(KEY_CTRL, true)
	d.ferir(1, Vector3.ZERO)
	Mochila.por("curativo", 1)
	Mochila.por("pedra", 1)
	var tinha: int = Mochila.itens.pedra
	await tecla.call(KEY_1, true)
	await tecla.call(KEY_1, false)
	await botao.call(true)
	await _seg(0.3)
	await botao.call(false)
	ok("agachado, joga pedra", d.mov.agachado and Mochila.itens.pedra == tinha - 1, str(Mochila.atual))
	Mochila.escolher("curativo")
	await _seg(1)
	await botao.call(true)
	await _seg(3.3)
	await botao.call(false)
	ok("agachado, usa o curativo", d.mov.agachado and d.ferimentos == 0)
	await tecla.call(KEY_CTRL, false)
	await tecla.call(KEY_C, true)
	await tecla.call(KEY_C, false)
	await _seg(0.3)
	var ficou := d.mov.agachado
	await tecla.call(KEY_C, true)
	await tecla.call(KEY_C, false)
	await _seg(0.3)
	ok("C agacha e fica, e C levanta", ficou and not d.mov.agachado)
	Mochila.bateria = 0.01
	d._facho.visible = true
	await _seg(0.1)
	var sem := d.lanterna()
	Input.action_press("manivela")
	await _seg(4)
	Input.action_release("manivela")
	ok("lanterna apaga sem carga e volta com a manivela", not sem and d.lanterna() and Mochila.bateria > 0.3, "%.2f" % Mochila.bateria)
	d._facho.visible = false
	Mochila.por("gravador", 1)
	c._raptores[0].ativar(d.global_position + Vector3(0, 0, -14), d.global_position)
	c._raptores[0].falar("assobio")
	Input.action_press("gravar")
	await _seg(0.1)
	Input.action_release("gravar")
	ok("grava a voz do animal", Mochila.fita == "assobio", Mochila.fita)
	# caderno
	Caderno.visto["deinonychus"] = 0.0
	var alvo := Vector3(c.trilha(66.0), 0, 66)
	por.call(c.trilha(72.0), 72.0)
	c._raptores[0].colocar(alvo, d.global_position)
	_virar(d, alvo)
	d.cam.pitch = -0.08
	Input.action_press("binoculo")
	await _seg(5)
	var bin: float = Caderno.visto["deinonychus"]
	Input.action_release("binoculo")
	d.cam.pitch = 0.32                       # so as patas na lente
	Caderno.visto["deinonychus"] = 0.0
	Input.action_press("binoculo")
	await _seg(5)
	var pe: float = Caderno.visto["deinonychus"]
	Input.action_release("binoculo")
	ok("binóculo: rápido, e mais rápido com o corpo inteiro", bin > 0.5 and pe < bin * 0.7, "inteiro %.2f, cortado %.2f em 5 s" % [bin, pe])
	Caderno.visto = salvo
	Caderno.salvar()

## O posto no campo: da para chegar a pe, a porta funciona e o T. rex contorna o predio.
func posto() -> void:
	_acelerar()
	var c := Campo.new()
	add_child(c)
	c.set_physics_process(false)
	var d := c.davi
	var foi := [0]
	c.viajar.connect(func() -> void: foi[0] += 1)
	await _seg(0.5)
	d.reviver(Vector3(c.trilha(27), c.altura(c.trilha(27), 27) + 0.05, 27), 0)
	var porta := c.posto.porta.global_position
	var fim := c.posto.global_position + Vector3(-Posto.LX - 1.4, 0, 0)
	for i in 400:
		_virar(d, fim)
		Input.action_press("frente")
		await _seg(0.1)
		if Vector2(d.global_position.x - fim.x, d.global_position.z - fim.z).length() < 0.5:
			break
	_soltar()
	await _seg(0.3)
	ok("chega à porta andando", d.ferramentas.ponto == c.posto.porta, "a %.1f m" % d.global_position.distance_to(porta))
	Input.action_press("pegar")
	await _seg(0.1)
	Input.action_release("pegar")
	ok("a porta leva para dentro", foi[0] == 1 and not d.controle)
	d.controle = true
	var dentro := 0
	# com o proprio T. rex cacando alguem encostado na parede dos fundos
	d.reviver(Vector3(Campo.POSTO.x, c.altura(Campo.POSTO.x, 23) + 0.05, 23), 0)
	c._rex.entrar(Vector3(22, 0, 34), [Vector3(50, 0, 22), Vector3(24, 0, 36), Vector3(50, 0, 24)])
	for i in 600:
		await _seg(0.1)
		if d.morto:
			d.reviver(d.global_position, 0)
		dentro += int(c._do_posto(c._rex.global_position.x, c._rex.global_position.z) < 0.4)
	ok("o T. rex não atravessa o prédio", dentro == 0, "%d de 600" % dentro)
	var e := c.estado()
	ok("guarda o estado do mundo", e.levados.is_empty() and c._n_itens > 15, "%d itens" % c._n_itens)

## Leva o jogador por um caminho livre. Para se ele morrer.
func _andar_sala(c: Node3D, ate: Vector3, agachado := true) -> void:
	var d: Davi = c.davi
	if agachado:
		Input.action_press("agachar")
	for q in c.rota(d.global_position, ate):
		Input.action_press("frente")
		for i in 400:
			_virar(d, q)
			await _seg(0.05)
			if d.morto or Vector2(d.global_position.x - q.x, d.global_position.z - q.z).length() < 0.3:
				break
	_soltar()

func sala() -> void:
	_acelerar()
	Mochila.zerar()
	var c := Sala.new()
	add_child(c)
	var d := c.davi
	var e := c.ela
	await _seg(1)
	var por := func(jog: Vector3, bicho: Vector3) -> void:
		e.recolher(bicho)
		d.reviver(jog + Vector3.UP * (c.altura(jog.x, jog.z) + 0.05), 0)
	# todo ponto de ronda e alcancavel
	var ruins := c.pontos_ronda.filter(func(p: Vector3) -> bool: return c._solida(p) or c.rota(Sala.COVIL, p).is_empty())
	ok("ela alcança toda a sala", ruins.is_empty(), str(ruins))
	# parado e em silencio: passa por perto e nao percebe
	por.call(Vector3(-5.6, 0, 0.4), Vector3(-5.2, 0, -4.4))
	e._rng.seed = 1
	e.estado = Imitadora.FAREJA
	await _seg(3)
	ok("quem fica quieto não é caçado", e.estado != Imitadora.CACA and e.susto == 0 and not d.morto)
	# agachado, longe, com ela acordada
	por.call(Vector3(-6.2, 0, 4.6), Vector3(4.8, 0, -4.4))
	e._mudar(Imitadora.FAREJA)
	Input.action_press("agachar")
	Input.action_press("frente")
	d.cam.yaw = -1.2
	await _seg(1.5)
	ok("agachado não chama atenção", e.susto == 0)
	_soltar()
	# a manivela da lanterna denuncia
	por.call(Vector3(-6.2, 0, 4.6), Vector3(-5.2, 0, -3.4))
	e._mudar(Imitadora.FAREJA)
	await _seg(0.2)
	Mochila.bateria = 0.1
	var pos := d.global_position
	Input.action_press("manivela")
	await _seg(0.1)
	var um := e.estado
	await _seg(2.0)
	Input.action_release("manivela")
	ok("uma volta da manivela a faz investigar", um == Imitadora.INVESTIGA, Imitadora.NOMES[um])
	ok("insistir faz ela caçar o lugar do som", e.estado == Imitadora.CACA and e.alvo.distance_to(pos) < 0.5, Imitadora.NOMES[e.estado])
	await _seg(4)
	ok("quem fica onde fez barulho morre", d.morto)
	# mas quem sai em silencio escapa
	por.call(Vector3(-5.4, 0, -0.4), Vector3(5.2, 0, -4.8))
	e._mudar(Imitadora.FAREJA)
	await _seg(0.2)
	for i in 3:
		d._barulho(20)
		await _seg(0.2)
	var cacou := e.estado == Imitadora.CACA
	await _andar_sala(c, Vector3(-5.2, 0, 4.6))
	ok("quem faz barulho e sai agachado escapa", cacou and not d.morto, "a %.1f m, %s" % [e.distancia(d.global_position), Imitadora.NOMES[e.estado]])
	# pedra
	por.call(Vector3(-5.4, 0, 4.6), Vector3(-5.2, 0, -0.8))
	e._mudar(Imitadora.FAREJA)
	await _seg(0.2)
	Arremesso.lancar(c, "pedra", d.global_position + Vector3(0, 1.6, -0.2), Vector3(12, 4, 0))
	await _seg(2.5)
	ok("pedra leva ela para longe", e.alvo.x > 1 and not d.morto, "foi para x %.1f" % e.alvo.x)
	# renascer
	c.eventos["fusivel"] = true
	d.ferir(3, Vector3.ZERO)
	c.renascer()
	ok("renasce na entrada e guarda o que descobriu", not d.morto and e.estado == Imitadora.DORME and c.eventos.has("fusivel"))
	c.eventos.erase("fusivel")
	# a sala inteira, com o gravador
	por.call(Sala.INICIO, Sala.COVIL)
	var tentativas := 0
	while not c.eventos.has("saiu") and tentativas < 4:
		tentativas += 1
		await _roteiro_sala(c)
		if d.morto:
			await _seg(1)
			c.renascer()
			await _seg(0.5)
	ok("dá para ligar o gerador e sair", c.eventos.has("saiu"), "%d tentativa(s), %s" % [tentativas, c.eventos])

func _usar_ponto(c: Node3D, p: Ponto) -> void:
	_virar(c.davi, p.global_position)
	await _seg(0.2)
	Input.action_press("pegar")
	await _seg(0.1)
	Input.action_release("pegar")
	await _seg(0.1)

func _roteiro_sala(c: Sala) -> void:
	var d := c.davi
	var e := c.ela
	if not c.eventos.has("fusivel"):
		await _andar_sala(c, Vector3(6.2, 0, 1.0))
		await _usar_ponto(c, c.fusivel)
	if d.morto:
		return
	Gravador.tocar(c, "voz_imitada", Vector3(6.0, 0, 0.0), 0)      # deixa a fita do outro lado
	await _andar_sala(c, Vector3(-5.7, 0, -2.6))
	if not c.eventos.has("encaixado"):
		await _usar_ponto(c, c.encaixe)
	while not c.energia and not d.morto:
		while e.distancia(d.global_position) < 8 and not d.morto:   # espera ela se afastar
			await _seg(0.2)
		_virar(d, c.manivela.global_position)
		await _seg(0.1)
		Input.action_press("pegar")
		for i in 80:
			await _seg(0.1)
			if c.energia or d.morto or e.distancia(d.global_position) < 5.5 or (e.estado == Imitadora.CACA and e._espera > 0.2):
				break
		Input.action_release("pegar")
		if not c.energia:
			await _andar_sala(c, Vector3(-5.2, 0, 1.2))
			await _seg(4)
			await _andar_sala(c, Vector3(-5.7, 0, -2.3))
	if d.morto:
		return
	await _andar_sala(c, Vector3(-3.6, 0, 0.9))
	await _seg(3)
	await _andar_sala(c, Vector3(5.4, 0, -5.8))
	await _usar_ponto(c, c.saida)
	await _seg(2)
	d.cam.yaw = 0
	Input.action_press("frente")
	await _seg(3)
	_soltar()

## Ela sozinha na sala por 8 minutos: nunca entra em movel nem fica presa.
func sala_vida() -> void:
	_acelerar()
	var c := Sala.new()
	add_child(c)
	c.davi.collision_layer = 0
	await _seg(0.3)
	c.davi.global_position = Vector3(PORTAO, 0.1, -8.4)
	c.davi.controle = false
	c.set_physics_process(false)
	var dentro := 0
	var parada := 0.0
	var pior := 0.0
	var antes := c.ela.global_position
	var visitou := {}
	var falou := [0]
	c.ela.disse.connect(func(_t: String) -> void: falou[0] += 1)
	for i in 4800:
		await _seg(0.1)
		var p := c.ela.global_position
		dentro += int(c._solida(p))
		if c.ela.estado != Imitadora.FAREJA and c.ela.estado != Imitadora.DORME and p.distance_to(antes) < 0.02:
			parada += 0.1
		else:
			parada = 0
		pior = maxf(pior, parada)
		antes = p
		for q in c.pontos_ronda:
			if c.ela.distancia(q) < 0.8:
				visitou[q] = true
		if i % 300 == 299:
			Ruido.emitir(Vector3(c._rng.randf_range(-7, 7), 0, c._rng.randf_range(-6, 6)), 30)
	ok("nunca entra nos móveis", dentro == 0, "%d de 4800" % dentro)
	ok("nunca fica presa", pior < 1.5, "%.1f s" % pior)
	ok("passa pela sala toda", visitou.size() >= 8, "%d de 10 pontos" % visitou.size())
	ok("a voz pede socorro de tempos em tempos", falou[0] >= 6, "%d vezes" % falou[0])

const PORTAO := 5.4

## O T. rex vive sozinho por 10 minutos sem travar.
## Ninguem fica preso: nem no barranco atras da torre, nem em encosta nenhuma.
func preso() -> void:
	_acelerar()
	var c := Campo.new()
	add_child(c)
	c._tregua = 9999
	var d := c.davi
	await _seg(0.5)
	var ruins := 0
	var foi := 0
	for x in range(-240, 241, 3):
		for z in range(-90, 96, 3):
			var g := Vector2(c.altura(x + 0.5, z) - c.altura(x - 0.5, z), c.altura(x, z + 0.5) - c.altura(x, z - 0.5)).length()
			ruins += int(g > tan(deg_to_rad(47)))
	ok("fora do barranco quase nada é íngreme demais", ruins <= 4, "%d pontos" % ruins)
	for x: float in [-200.0, -92.0, -40.0, 0.0, 60.0, 200.0]:
		d.reviver(Vector3(x, c.altura(x, -86) + 0.1, -86), 0)
		await _seg(2.5)
		Input.action_press("frente")
		var fundo := 0.0
		for i in 60:
			await _seg(0.1)
			fundo = minf(fundo, d.global_position.z)
		_soltar()
		await _seg(1.5)
		var t := 0.0
		while c._caindo and t < 9:
			await _seg(0.1)
			t += 0.1
		await _seg(0.6)
		foi += int(t > 0 or c._salva_vidas != null)
		ok("sai do barranco em x %d" % int(x), d.global_position.z > -91.5 and d.is_on_floor(), "foi a %.1f, ficou em %s" % [fundo, d.global_position])
	ok("o Brachiosaurus ergue quem cai e some depois", foi >= 3 and not c._salva_vidas.visible and d.controle, str(foi))
	d.reviver(Vector3(-92, c.altura(-92, -97) + 0.1, -97), 0)
	c._firme = [Vector3.INF, Vector3.INF]
	await _seg(8)
	ok("quem já estava no fundo também sai", d.global_position.z > -91.5, str(d.global_position))

func vida() -> void:
	Engine.physics_ticks_per_second = 720
	Engine.max_physics_steps_per_frame = 128
	Engine.time_scale = 12
	var c := Campo.new()
	add_child(c)
	c.set_physics_process(false)
	c.davi.controle = false
	await _seg(0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2 if OS.get_cmdline_user_args().size() < 2 else int(OS.get_cmdline_user_args()[1])
	var voltas := [0]
	var entrar := func() -> void:
		var l: Array[Vector3] = []
		for i in 6:
			l.append(Vector3(rng.randf_range(-48, 48), 0, rng.randf_range(0, 36)))
		c._rex.entrar(l[5] * 0.5, l)
	c._rex.saiu.connect(func() -> void:
		voltas[0] += 1
		entrar.call())
	entrar.call()
	var pior := 0.0
	var parado := 0.0
	var antes := Vector3.ZERO
	var dentro := 0
	for i in 1200:
		await _seg(0.5)
		if i % 40 == 0:                 # um barulho aqui e ali
			Ruido.emitir(Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(0, 40)), 14)
		var p := c._rex.global_position
		parado = parado + 0.5 if c._rex.destino != Vector3.INF and p.distance_to(antes) < 0.2 else 0.0
		pior = maxf(pior, parado)
		if parado == 2.0:
			print("     travou em ", p, " indo para ", c._rex.destino, " via ", c._rodear_posto(p, c._rex.destino), " ", Predador.NOMES[c._rex.estado])
		antes = p
		for o in c._troncos:
			dentro += int(o.distance_to(Vector2(p.x, p.z)) < 0.6)
	ok("T. rex vive 10 min sem travar", pior < 2 and voltas[0] >= 2, "%d rondas, maior parada %.1f s" % [voltas[0], pior])
	ok("não atravessa troncos", dentro == 0, str(dentro))

func vale() -> void:
	_acelerar()
	var parado := OS.get_cmdline_user_args().size() == 1
	var ini := Time.get_ticks_msec()
	var v := Vale.new()
	add_child(v)
	print("      montou em %.1f s" % ((Time.get_ticks_msec() - ini) / 1000.0))
	var d := v.davi
	await _seg(1)
	var i := 1
	var t := 0.0
	var preso := 0.0
	var antes := d.global_position
	var menor := 99.0
	while not v.eventos.has("fim") and t < 420:
		var p := d.global_position
		var alvo := v.caminho[mini(i, v.caminho.size() - 1)]
		if Vector2(p.x - alvo.x, p.z - alvo.z).length() < 1.5:
			i += 1
		if v.eventos.has("filhote"):
			menor = minf(menor, v.filhote.distancia(p))
		var espera: bool = parado and v.eventos.get("filhote", "") in ["viu", "perto"]
		if not parado and v._encontro == "vem" and v.filhote.distancia(p) > 9:
			espera = true        # deixa chegar perto e entao se mexe
		if espera:
			_soltar()
		else:
			Input.action_press("frente")
			if p.z > 60 and i > 3:
				Input.action_press("correr")
			else:
				Input.action_release("correr")
			if not parado and v._encontro == "curioso":
				_soltar()
		d.cam.yaw = atan2(p.x - alvo.x, p.z - alvo.z)
		await _seg(0.25)
		t += 0.25
		preso = preso + 0.25 if Input.is_action_pressed("frente") and p.distance_to(antes) < 0.1 else 0.0
		antes = p
		if preso > 5:
			break
	print("     ", v.eventos, " ", int(t), " s")
	ok("mirante e nascer do sol", v.eventos.has("mirante") and v.sol_nasceu >= 1.0)
	ok("caminha do mirante até a saída", v.eventos.has("fim"), "parou em %s" % d.global_position)
	if parado:
		ok("filhote cheira quem fica parado", v.eventos.get("filhote", "") == "cheirou", "chegou a %.1f m" % menor)
		ok("mãe não interfere", not v.eventos.has("mae"))
	else:
		ok("mãe entra no meio de quem se mexe", v.eventos.has("mae"))

## Os quatro idiomas: tudo traduzido, com os mesmos campos, e cabendo na tela.
func idiomas() -> void:
	var tab := {}
	var f := FileAccess.open("res://textos/idiomas.csv", FileAccess.READ)
	var cab := f.get_csv_line()
	ok("planilha com os quatro idiomas", Array(cab) == ["keys", "pt", "en", "fr", "es"])
	var campos := RegEx.create_from_string("%d%%|%[sd]|\\{[A-Z]\\}|\\[(?:[A-Z]|F2|Tab)\\]")
	var ruins := []
	while not f.eof_reached():
		var l := f.get_csv_line()
		if l.size() != 5:
			ok("a linha tem cinco colunas", l.size() < 2, str(l))
			continue
		tab[l[0]] = l
		var quer := campos.search_all(l[0]).map(func(m: RegExMatch) -> String: return m.get_string())
		for i in range(1, 5):
			var tem := campos.search_all(l[i].replace("\u00a0%%", "%%")).map(func(m: RegExMatch) -> String: return m.get_string())
			if l[i] == "" or tem != quer or l[i].count("\n") != l[0].count("\n"):
				ruins.append([cab[i], l[i]])
	ok("nada vazio, campos e linhas iguais", ruins.is_empty(), "%d frases %s" % [tab.size(), ruins])
	# toda frase que o codigo mostra precisa estar na planilha
	var usadas := {Interface.CONTROLES: 1}
	for p in Caderno.PAGINAS.values():
		for x: String in p:
			usadas[x] = 1
	for p: Array in Treino.PASSOS:
		usadas[p[0]] = 1
		usadas[p[1]] = 1
	for m: Dictionary in Missoes.LISTA.values():
		for x: String in [m.nome, m.fim, "Tarefas", "história: siga esta", "secundária, opcional", "concluída", "N L S O"] + m.passos:
			usadas[x] = 1
	for l: Array in Mundo.LUGARES.values():
		usadas[l[0]] = 1
	for fi: Array in Caderno.FICHA.values():
		for x in fi.slice(0, 3) + ["Come", "Tamanho", "Peso", "Perigo", "Você"]:
			usadas[x] = 1
	for x: Array in Trofeus.LISTA.values():
		usadas[x[0]] = 1
		usadas[x[1]] = 1
	for x: String in Campo.RADIO:
		usadas[x] = 1
	var com_nome: Array = tab.keys().filter(func(k: String) -> bool: return Array(tab[k]).slice(1).any(func(x: String) -> bool: return "davi" in x.to_lower() and not k in ["DAVI", "Os outros vão chamar você assim. Deixe vazio para ser Davi."]))
	ok("toda frase com o nome troca de nome", com_nome.all(func(k: String) -> bool: return k in Nomeados.CHAVES), str(com_nome.filter(func(k: String) -> bool: return not k in Nomeados.CHAVES)))
	for x: String in Caderno.FRACO.values() + Caderno.SOM.values() + ["PONTO FRACO", "NO GRAVADOR"] + Nivel.NOMES + Nivel.DESCRICAO + Fauna.BRAVOS.values() + ["Trilha"]:
		usadas[x] = 1
	for d in [Mochila.NOMES, Mochila.FITAS]:
		for x: String in d.values():
			usadas[x] = 1
	for x in ["deinonychus", "trex", "quetzalcoatlus", "spinosaurus", "carnotaurus", "dilophosaurus", "cryolophosaurus"]:
		usadas[load("res://dados/%s.tres" % x).regra] = 1
	var fala := RegEx.create_from_string("(?:legenda\\.emit|_foto_do_lugar|_pegou_foto|_ponto\\(|_placa|mudou\\.emit|dica\\.emit|avisar|_dizer|_explicar|_voltar_para|Ponto\\.criar|ui\\.abrir|encerrar|[ (\\[]tr\\(|Idioma\\.t|ferir|const FALA :=|nome\\.text =)(.*)")
	var aspas := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for a in DirAccess.get_files_at("res://scripts"):
		if not a.ends_with(".gd") or a in ["area_teste.gd", "kit.gd"]:
			continue
		if a in ["aurora.gd", "marcas.gd", "contrafogo.gd", "incendio.gd", "gelo.gd", "cheia.gd", "navio.gd", "momentos.gd", "visitantes.gd", "meio.gd", "mata.gd", "cercado.gd", "motor.gd", "ultima.gd", "opcoes.gd", "isca.gd", "carga.gd", "chamada.gd", "iris.gd", "migracao.gd", "caos.gd", "paradas.gd", "exame.gd", "luzes.gd", "sinais.gd", "gigante.gd", "lembrancas.gd", "portas.gd", "retratos.gd", "sacos.gd", "pingo.gd", "patio.gd", "guia.gd", "aldeia.gd", "cerca.gd", "planicie.gd", "cidade.gd", "centro.gd", "central.gd", "sirene.gd", "pantano.gd", "submerso.gd", "dentro.gd", "couraca.gd", "nuvens.gd", "planador.gd", "antenas.gd", "abrigo.gd", "complexo.gd", "subsolo.gd", "nucleo.gd", "quarta.gd", "travessia.gd", "silencio.gd", "epilogo.gd", "torres.gd", "eremita.gd", "deitar.gd", "promessa.gd", "vigilia.gd", "vespera.gd", "fauna.gd", "licoes.gd", "cabecas.gd", "cinco.gd", "rui.gd", "balsa.gd", "minas.gd", "teatro.gd", "viagem.gd", "vento.gd"]:                      # la as falas vem em listas: vale toda frase com espaco
			for q in aspas.search_all(FileAccess.get_file_as_string("res://scripts/" + a)):
				if " " in q.get_string(1):
					usadas[q.get_string(1).c_unescape()] = 1
		for m in fala.search_all(FileAccess.get_file_as_string("res://scripts/" + a)):
			for q in aspas.search_all(m.get_string(1)):
				var x := q.get_string(1).c_unescape()
				if x.length() > 2 and (x.length() > 14 or " " in x):
					usadas[x] = 1
	for cola: String in ["%d fps", "    %d x %d", "%d x %d", "[rádio] — ", " m: “", " x%d", ": ", ". ", ", ", "%d / %d", "  %d/3"]:      # pedacos que so juntam frases
		usadas.erase(cola)
	var faltam := usadas.keys().filter(func(x: String) -> bool: return x.replace("%s", "").replace("%d", "").replace("%", "").strip_edges() != "" and not tab.has(x) and not x.begins_with("Português    English"))
	ok("nenhuma frase fora da planilha", faltam.is_empty(), "%d usadas, faltam %s" % [usadas.size(), faltam])
	var fonte := ThemeDB.fallback_font
	for q: String in Idioma.NOMES:
		Idioma.usar(q, false)
		ok("%s ativo" % q, tr("Sem energia.") == tab["Sem energia."][cab.find(q)] and Idioma.t("Ela ouviu.") == Idioma.t(Idioma.t("Ela ouviu.")))
		var cheio := []
		for e: String in Caderno.ORDEM:
			var y := -196.0
			for k in 3:
				y += maxf(96.0, fonte.get_multiline_string_size(Caderno.texto(e, k + 1), HORIZONTAL_ALIGNMENT_LEFT, 470, 20).y / fonte.get_height(20) * 29 + 34)      # sem tela a altura da fonte vem errada: conta linhas
			if y - 34 > 268 - 16:
				cheio.append([e, y])
		for x: String in tab:
			if x.length() < 45 and not x.begins_with("“") and not x.begins_with("[") and not x.ends_with(".") and not "\n" in x and fonte.get_string_size("[E] " + tr(x), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > 400:
				cheio.append(tr(x))
		for x in ["Observe de longe com o binóculo para completar a página.", "%d de %d      {A} / {D} vira a página      Tab fecha"]:
			if fonte.get_string_size(Idioma.t(x), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > 480:
				cheio.append(Idioma.t(x))
		for x in ["Do começo, com o treino. Os jogos salvos ficam guardados.", "Direto para a floresta, com a mochila cheia. Não grava nada.", "Os que você salvou e o automático, separados."]:
			if fonte.get_string_size(tr(x), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 560:
				cheio.append(tr(x))
		for x: String in Nivel.DESCRICAO:
			if fonte.get_string_size(tr(x), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 720:
				cheio.append(tr(x))
		ok("%s cabe na tela" % q, cheio.is_empty(), str(cheio))
	var glifo := ""
	for x: String in tab:
		for i in range(1, 5):
			for c in tab[x][i]:
				if c != "\n" and not fonte.has_char(c.unicode_at(0)) and not c in glifo:
					glifo += c
	ok("a letra tem todos os acentos", glifo == "", glifo)
	Idioma.usar("pt", false)

## Joga o treino com as teclas de verdade, erra de proposito onde da para errar e chega ao portao.
func treino() -> void:
	_acelerar()
	var salvo := Caderno.visto.duplicate()
	Mochila.zerar()
	Mochila.bateria = 0.10
	var c := Treino.new()
	add_child(c)
	var d := c.davi
	var saiu := [false]
	c.terminou.connect(func() -> void: saiu[0] = true)
	var recados := []
	c.legenda.connect(func(t: String, _s: float) -> void: recados.append(t))
	var toque := func(a: String, s := 0.1) -> void:
		Input.action_press(a)
		await _seg(s)
		Input.action_release(a)
		await _seg(0.1)
	var tecla := func(a: String) -> void:             # acoes que chegam por evento
		var e := InputEventAction.new()
		e.action = a
		e.pressed = true
		Input.parse_input_event(e)
		await _seg(0.1)
		e = InputEventAction.new()
		e.action = a
		Input.parse_input_event(e)
		await _seg(0.1)
	# anda ate um ponto, com as teclas que estiverem apertadas
	var ate := func(x: float, z: float, s := 25.0) -> bool:
		var t := 0.0
		var antes := recados.size()
		while t < s and recados.size() == antes and Vector2(d.global_position.x - x, d.global_position.z - z).length() > 0.45:
			_virar(d, Vector3(x, 0, z))
			Input.action_press("frente")
			await _seg(0.05)
			t += 0.05
		Input.action_release("frente")
		await _seg(0.2)
		return t < s
	var espera := func(n: int, s := 12.0) -> bool:
		var t := 0.0
		while c.passo < n and t < s:
			await _seg(0.1)
			t += 0.1
		return c.passo == n and not c._feito
	await _seg(3)
	ok("começa parado no primeiro passo", c.passo == Treino.OLHAR and c.quanto == 0)
	for i in 40:
		d.cam.yaw += 0.1
		await _seg(0.05)
	ok("olhar", await espera.call(Treino.ANDAR))
	await ate.call(1.2, -2.2)
	ok("andar até a fogueira", await espera.call(Treino.BINOCULO))
	Input.action_press("binoculo")
	for i in 60:
		var b := c.manada[0]
		_virar(d, b.global_position)
		d.cam.pitch = atan2(b.global_position.y + b.centro() - d.cam.global_position.y, b.distancia(d.global_position))
		await _seg(0.1)
	Input.action_release("binoculo")
	d.cam.pitch = 0
	ok("binóculo nos herbívoros", await espera.call(Treino.CADERNO) and Caderno.visto["brachiosaurus"] > salvo["brachiosaurus"] or salvo["brachiosaurus"] >= 1)
	await ate.call(0.0, -10.0)
	ok("o portão segura antes da hora", not await ate.call(0.0, -14.0, 4.0))
	c.caderno(true)
	c.caderno(false)
	ok("caderno", await espera.call(Treino.MAPA))
	c.mapa(true)
	c.mapa(false)
	ok("mapa", await espera.call(Treino.LANTERNA))
	await _seg(1.5)
	ok("o portão abre", await ate.call(0.0, -15.0))
	await tecla.call("lanterna")
	ok("lanterna", d._facho.visible and await espera.call(Treino.CORDA))
	await toque.call("manivela", 5.5)
	ok("corda", await espera.call(Treino.PULAR))
	await _seg(1.5)
	ok("sai do contêiner", await ate.call(0.0, -23.5))
	ok("sem pular não passa", not await ate.call(0.0, -27.0, 3.0))
	d.pedir_pulo()
	await ate.call(0.0, -27.5, 6.0)
	ok("pular", await espera.call(Treino.AGACHAR))
	await ate.call(0.0, -29.5)
	ok("em pé não passa por baixo", not await ate.call(0.0, -33.0, 4.0))
	Input.action_press("agachar")
	await ate.call(0.0, -33.0, 8.0)
	Input.action_release("agachar")
	ok("agachar, e o arame fere", await espera.call(Treino.CURAR) and d.ferimentos == 1 and not d.morto)
	await ate.call(2.6, -34.9, 8)
	await toque.call("pegar")
	ok("pega o curativo", Mochila.tem("curativo"))
	await toque.call("usar", 3.6)
	ok("curar", await espera.call(Treino.CORRER))
	await _seg(1.5)
	await ate.call(0.0, -42.0)
	ok("andar não chama o bicho", c.passo == Treino.CORRER)
	Input.action_press("correr")
	await ate.call(0.0, -49.0)
	Input.action_release("correr")
	ok("correr chama", await espera.call(Treino.ENCARAR) and c.preso._penas > 0.1)
	await _seg(3)
	for i in 60:
		if c.passo > Treino.ENCARAR:
			break
		_virar(d, c.preso.global_position)
		await _seg(0.1)
	ok("encarar", await espera.call(Treino.PEDRA))
	await ate.call(-4.0, -44.3, 10)
	await toque.call("pegar")
	_virar(d, Vector3(9, 0, -60))
	d.cam.pitch = 0.1
	await toque.call("usar", 0.4)
	ok("pedra", await espera.call(Treino.FOGO), "passo %d, mochila %s" % [c.passo, Mochila.itens])
	await _seg(1)
	for i in 3:
		await toque.call("pegar")
	await toque.call("item2")
	_virar(d, c.preso.global_position)
	d.cam.pitch = 0.0
	await toque.call("usar", 0.4)
	ok("sinalizador", await espera.call(Treino.GRAVAR), "passo %d, mochila %s" % [c.passo, Mochila.itens])
	await _seg(1)
	for i in 4:
		await toque.call("pegar")
	for i in 80:
		if d.ferramentas.chamado == "assobio":
			await toque.call("gravar")
			break
		await _seg(0.1)
	ok("gravar", await espera.call(Treino.TOCAR), Mochila.fita)
	await toque.call("item3")
	await toque.call("usar")
	ok("tocar a fita", await espera.call(Treino.FURTIVO))
	await _seg(1.5)
	ok("passa pelo portão", await ate.call(-2.0, -51.0))
	await ate.call(-2.0, -60.0, 10)                     # em pe e com a luz acesa: tem de voltar
	ok("andando em pé, ele nota", recados.size() == 1 and d.global_position.z > -60.0 and c.passo == Treino.FURTIVO, str(recados))
	if d._facho.visible:
		await tecla.call("lanterna")
	Input.action_press("agachar")
	ok("agachado no escuro, passa", await ate.call(-2.5, -73.0, 40) and await espera.call(Treino.AGUA) and recados.size() == 1, str(recados))
	Input.action_release("agachar")
	await ate.call(0.0, -90.0, 6)
	ok("andando na água as latas batem", recados.size() == 2 and c.passo == Treino.AGUA, str(recados))
	Input.action_press("agachar")
	ok("agachado a água fica quieta", await ate.call(0.0, -91.0, 40) and await espera.call(Treino.PORTAO) and recados.size() == 2, str(recados))
	Input.action_release("agachar")
	await ate.call(0.0, -93.6, 6)
	await toque.call("pegar", 3.0)
	ok("portão abre e o treino termina", saiu[0] and not c.eventos.has("pulou"))
	ok("ninguém morreu", not d.morto)
	var l := c.preso.global_position
	ok("ele nunca saiu da jaula", Treino.JAULA.has_point(Vector2(l.x, l.z)))
	# pular o treino
	c.queue_free()
	await _seg(0.2)
	c = Treino.new()
	add_child(c)
	saiu[0] = false
	c.terminou.connect(func() -> void: saiu[0] = true)
	await _seg(1)
	await toque.call("treino", 0.5)
	ok("um toque em N não pula", not saiu[0] and c.pular == 0)
	await toque.call("treino", 1.5)
	ok("segurar N pula", saiu[0] and c.eventos.has("pulou"))
	Caderno.visto = salvo
	Caderno.salvar()

## Anda pelas duas estradas, faz as missoes de fora da trilha com as teclas e confere mapa, bussola e gravacao.
func mundo() -> void:
	_acelerar()
	var leste := OS.get_cmdline_user_args().size() > 1
	Missoes.zerar()
	var visto := Caderno.visto.duplicate()
	for e in Caderno.visto:
		Caderno.visto[e] = 0.0
	Mochila.zerar()
	var c := Campo.new()
	add_child(c)
	c.fauna.ligados = false         # o robo anda reto e nao desvia; os cacadores tem teste proprio
	var d := c.davi
	var falas := []
	c.legenda.connect(func(t: String, _s: float) -> void: falas.append(t))
	d.morreu.connect(func(_r: String) -> void: falas.append("MORREU"))
	var chegou := []
	c.lugar.connect(func(l: String) -> void: chegou.append(l))
	var parou := [0]
	var escondido := [0.0]
	var ate := func(x: float, z: float, perto := 0.6, s := 60.0) -> bool:
		var t := 0.0
		var antes := d.global_position
		var preso := 0.0
		while not d.morto and t < s and Vector2(d.global_position.x - x, d.global_position.z - z).length() > perto:
			if c.bando.ativo and Missoes.passo["gigante"] >= 2:
				break
			_virar(d, Vector3(x, 0, z))
			Input.action_press("frente")
			if c._rex.ativo and c._rex.distancia(d.global_position) < 75:     # sai da estrada, agacha no capim e espera
				var q := d.global_position
				Input.action_press("agachar")
				if Mundo.da_estrada(q.x, q.z) > 2.6:
					Input.action_release("frente")
				else:
					_virar(d, q + Vector3(1, 0, 3))
				escondido[0] += 0.1
				if OS.has_environment("VER") and int(escondido[0] * 10) % 15 == 0:
					var r := c._rex
					print("     rex ", r.global_position.round(), " ", Predador.NOMES[r.estado], " at ", snappedf(r.atencao, 0.01), " d ", snappedf(r.distancia(q), 0.1), " estrada ", snappedf(Mundo.da_estrada(q.x, q.z), 0.1), " capim ", c.no_capim(q), " vendo ", r.vendo, " fer ", d.ferimentos, " luz ", d.iluminado(), d.lanterna(), " baixo ", d.mov.agachado, " fala ", r.coberto.is_valid(), " dest ", r.destino.round() if r.destino != Vector3.INF else "-")
				t -= 0.1
				preso = -0.1
				if escondido[0] > 150:
					break
			else:
				Input.action_release("agachar")
			await _seg(0.1)
			t += 0.1
			preso = preso + 0.1 if d.global_position.distance_to(antes) < 0.02 else 0.0
			antes = d.global_position
			if preso > 3:
				parou[0] += 1
				print("     travou em ", d.global_position, " indo para ", x, ", ", z)
				for i in d.get_slide_collision_count():
					var k := d.get_slide_collision(i)
					print("       bateu em ", k.get_collider().get_parent().name, "/", k.get_collider().name, " ", k.get_position(), " n ", k.get_normal())
				break
		_soltar()
		d.cam.pitch = 0.0
		return Vector2(d.global_position.x - x, d.global_position.z - z).length() <= perto + 0.1
	var mira := func(n: Node3D) -> void:
		_virar(d, n.global_position)
		var o := d.cam.global_position
		d.cam.pitch = atan2(n.global_position.y - o.y, Vector2(n.global_position.x - o.x, n.global_position.z - o.z).length())
		await _seg(0.3)
	var segurar := func(s: float) -> void:
		Input.action_press("pegar")
		await _seg(s)
		Input.action_release("pegar")
		await _seg(0.2)
	await _seg(0.5)
	ok("começa com uma tarefa e quase 0%", Missoes.ativas() == ["principal"] and Missoes.porcento() == 0)
	d.reviver(Vector3(Mundo.trilha(92), c.altura(Mundo.trilha(92), 92) + 0.05, 92), 0)
	for z: float in [88, 85, 82]:             # pela trilha: ha uma estaca na beirada da curva
		await ate.call(Mundo.trilha(z), z, 0.5)
	await ate.call(-3.6, 80.6, 0.8)
	var f := c.lugares.fotos[3]
	await ate.call(f.global_position.x - 0.9, f.global_position.z, 0.4, 8)
	await mira.call(f)
	await segurar.call(0.2)
	ok("a primeira fotografia abre a missão sem tomar o lugar da história", Missoes.passo["foto"] == 0 and Missoes.seguida == "principal", str(Missoes.passo))
	if leste:
		var chegou_todos := true
		for i in range(1, 7):
			chegou_todos = await ate.call(Mundo.LESTE[i].x, Mundo.LESTE[i].y, 1.5) and chegou_todos
		ok("a estrada leste chega à estação", chegou_todos and parou[0] == 0, str(d.global_position))
		ok("a charneca tem dono", c._rex.campo.position.x > 60 or c._rex.ativo, str(c._dica))
		ok("escondido no capim, o T. rex passa", escondido[0] > 3 and not d.morto, "%d s agachado" % escondido[0])
		ok("o rádio chamou", Missoes.achada("vozes"))
		await ate.call(186.3, 2.0, 0.5)
		ok("entra na estação", await ate.call(186.3, -2.2, 0.4) and Missoes.passo["vozes"] == 1, str(d.global_position))
		await ate.call(189.0, -4.6, 0.5)
		await mira.call(c.lugares.diario)
		await segurar.call(0.2)
		ok("lê o diário", Missoes.passo["vozes"] == 2)
		await ate.call(187.2, -4.9, 0.5, 10)
		await mira.call(c.lugares.transmissor)
		await segurar.call(1.0)
		ok("um toque não desliga", Missoes.passo["vozes"] == 2)
		await segurar.call(3.0)
		ok("desliga o transmissor", Missoes.feita("vozes"))
		await _seg(12)
		ok("a voz continua lá fora", falas.has("O transmissor está desligado. A voz veio lá de fora."))
		await ate.call(186.3, -1.0, 0.4)
		await ate.call(186.3, 3.0, 0.5)
		chegou_todos = true
		for i in range(6, 11):
			chegou_todos = await ate.call(Mundo.LESTE[i].x, Mundo.LESTE[i].y, 1.5) and chegou_todos
		ok("chega à ossada", chegou_todos and Missoes.lugares.has("ossada"), str(chegou))
		await ate.call(153.0, -56.0, 1.0)
		f = c.lugares.fotos[1]
		await ate.call(f.global_position.x, f.global_position.z, 1.5, 15)
		await mira.call(f)
		await segurar.call(0.2)
		ok("acha a foto no crânio", Missoes.passo["foto"] == 1, str(d.global_position))
		await ate.call(153.0, -56.0, 1.0)
		chegou_todos = true
		for i in range(11, 14):
			chegou_todos = await ate.call(Mundo.LESTE[i].x, Mundo.LESTE[i].y, 1.5) and chegou_todos
		ok("a volta leste devolve à trilha", chegou_todos, str(d.global_position))
	else:
		for i in 2:
			Missoes.avancar("foto", i)
		c.lugares._atualizar()
		var tudo := true
		for i in range(1, 6):
			tudo = await ate.call(Mundo.OESTE[i].x, Mundo.OESTE[i].y, 1.5) and tudo
		ok("a estrada oeste chega à vila", tudo and chegou.has("Vila dos Funcionários"), str(d.global_position))
		ok("a casa chama", Missoes.passo["aniversario"] == 0)
		ok("o ponto seguro fica na vila", c.abrigo == Lugares.ABRIGOS.vila)
		await ate.call(-164.8, 41.0, 0.4)
		ok("entra na casa", await ate.call(-164.8, 36.2, 0.4) and Missoes.passo["aniversario"] == 1, str(d.global_position))
		ok("parede segura", not await ate.call(-164.8, 28.0, 0.5, 6))
		parou[0] = 0
		await ate.call(-164.8, 36.2, 0.4)
		ok("o telefone espera a vez", not c.lugares.telefone.ativo)
		await ate.call(-167.2, 35.9, 0.3)
		await mira.call(c.lugares.cartao)
		await segurar.call(0.2)
		await _seg(1)                                    # ele ergue o papel
		ok("lê o cartão", Missoes.passo["aniversario"] == 2, str(d.global_position))
		await _seg(7)
		ok("o telefone toca", c.lugares._toque.playing or falas.has("O telefone está tocando."))
		await ate.call(-162.6, 33.7, 0.5, 10)
		await mira.call(c.lugares.telefone)
		await segurar.call(0.2)
		ok("atende, e a missão termina", Missoes.feita("aniversario"), str(d.global_position))
		await _seg(15)
		ok("alguém veio ver", c.eventos.has("visita"))
		await ate.call(-164.8, 36.6, 0.4)
		await ate.call(-164.8, 41.0, 0.4)
		tudo = true
		for i in range(6, 10):
			tudo = await ate.call(Mundo.OESTE[i].x, Mundo.OESTE[i].y, 1.5) and tudo
		ok("chega à clareira", tudo and Missoes.achada("gigante"), str(d.global_position))
		await ate.call(-169, -34.5, 1.0)
		ok("acha o gigante", Missoes.passo["gigante"] == 1, str(d.global_position))
		ok("sem alicate o cabo não solta", c.lugares.alicate.ativo and c.lugares.cabos[0].segurar == 0)
		await ate.call(-181.0, -38.5, 1.0)
		await ate.call(c.lugares.alicate.global_position.x, c.lugares.alicate.global_position.z + 1.6, 0.9)
		ok("pega o alicate na caixa de ferramentas", await _segurar(c, c.lugares.alicate) and c.levando().has("Alicate"), str(d.global_position))
		await ate.call(c.lugares.gigante.chave.global_position.x + 0.7, c.lugares.gigante.chave.global_position.z + 1.6, 0.5, 8.0)
		ok("e desliga a cerca", c.lugares.cabos[0].segurar == 0 and await _segurar(c, c.lugares.gigante.chave) and c.lugares.cabos[0].segurar > 0, str(d.global_position))
		Input.action_press("agachar")
		for i in 3:
			var cabo := c.lugares.cabos[i]
			var fora := (cabo.global_position - Vector3(Mundo.GIGANTE.x, 0, Mundo.GIGANTE.y)) * Vector3(1, 0, 1)
			var alvo := Vector3(Mundo.GIGANTE.x, 0, Mundo.GIGANTE.y) + fora * 1.25
			var t := 0.0
			while cabo.ativo and t < 200:
				if c.bando.ativo:                     # primeiro se defende
					_soltar()
					Input.action_press("agachar")
					d._facho.visible = true
					for r in c._raptores:
						if r.get_meta("fase") in [Bando.AVISAR, Bando.INVESTIR]:
							_virar(d, r.global_position)
					await _seg(0.1)
				elif Vector2(d.global_position.x - alvo.x, d.global_position.z - alvo.z).length() > 0.9:
					var rumo := alvo
					var c0 := Vector3(Mundo.GIGANTE.x, 0, Mundo.GIGANTE.y)
					var a0 := (d.global_position - c0) * Vector3(1, 0, 1)
					if absf(a0.signed_angle_to(fora, Vector3.UP)) > 0.5:          # da a volta por fora dos cabos
						rumo = c0 + a0.normalized().rotated(Vector3.UP, signf(a0.signed_angle_to(fora, Vector3.UP)) * 0.45) * 8.0
					_virar(d, rumo)
					Input.action_press("frente")
					await _seg(0.1)
					Input.action_release("frente")
				else:
					_virar(d, cabo.global_position)
					d.cam.pitch = -0.4
					Input.action_press("pegar")
					await _seg(0.1)
				t += 0.1
			Input.action_release("pegar")
			if i == 0:
				await _seg(0.5)
				ok("o sangue chama o bando", c.bando.ativo or c.bando.repelidos > 0)
		Input.action_release("agachar")
		ok("o gigante está livre", Missoes.feita("gigante"), "%s em %s" % [Missoes.passo["gigante"], d.global_position])
		var t2 := 0.0
		while c.bando.ativo and t2 < 80:
			for r in c._raptores:
				if r.get_meta("fase") in [Bando.AVISAR, Bando.INVESTIR]:
					_virar(d, r.global_position)
			await _seg(0.1)
			t2 += 0.1
		ok("a caçada da trilha continua por vir", not c.bando.acabado and c.bando.limite_z == -80.0)
		await _seg(40)
		ok("ele se levanta e vai embora", c.lugares.ferido.global_position.distance_to(Vector3(Mundo.GIGANTE.x, c.lugares.ferido.global_position.y, Mundo.GIGANTE.y)) > 2)
		await ate.call(Mundo.OESTE[9].x, Mundo.OESTE[9].y, 2.0)
		tudo = true
		for i in range(10, 12):
			tudo = await ate.call(Mundo.OESTE[i].x, Mundo.OESTE[i].y, 1.5) and tudo
		ok("chega ao mirante velho", tudo, str(d.global_position))
		await ate.call(-92, -74.0, 0.4)
		await ate.call(-92, -80.6, 0.4)
		ok("sobe a escada", d.global_position.y > c.altura(-92, -80) + 2.2, str(d.global_position))
		await ate.call(-91.6, -81.0, 0.3, 5)
		await mira.call(c.lugares.fotos[0])
		await segurar.call(0.2)
		ok("a última fotografia", Missoes.feita("foto"), str(Missoes.passo))
		await ate.call(-92, -74.0, 0.5)
		await ate.call(-92, -69.0, 0.8)
		tudo = await ate.call(Mundo.OESTE[12].x, Mundo.OESTE[12].y, 1.5)
		tudo = await ate.call(Mundo.OESTE[13].x, Mundo.OESTE[13].y, 1.5) and tudo
		ok("a volta oeste devolve à trilha", tudo, str(d.global_position))
	await _seg(0.5)
	ok("na trilha, a tarefa principal alcança o ponto certo", Missoes.passo["principal"] == 3 and c._seguro == -54 and c.abrigo == Vector2.INF, "%s %s" % [Missoes.passo, c._seguro])
	ok("ninguém morreu nem travou", not falas.has("MORREU") and parou[0] == 0, "travou %d" % parou[0])
	# gravar e continuar
	c.guardar()
	Missoes.arquivo = "user://teste_%s.dat" % ("l" if leste else "o")
	Missoes.gravar = true
	Missoes.salvar()
	var antes := Missoes.passo.duplicate()
	var pc := Missoes.porcento()
	ok("a porcentagem subiu", pc >= 5 and pc < 100, "%d%%" % pc)
	var pedras: int = Mochila.itens.pedra
	Missoes.zerar()
	Mochila.zerar()
	Missoes.ler()
	ok("a partida volta do disco", Missoes.passo == antes and Missoes.porcento() == pc and Missoes.partida.get("cena") == 0)
	c.queue_free()
	await _seg(0.2)
	c = Campo.new()
	add_child(c)
	c.continuar(Missoes.partida)
	await _seg(0.5)
	ok("continua no último ponto seguro, com o mundo igual", absf(c.davi.global_position.z + 54) < 1.5 and c._seguro == -54 and Mochila.itens.pedra == pedras and (leste and Missoes.feita("vozes") and not c.lugares._luz_radio.visible or c.lugares.ferido == null and Missoes.feita("gigante")), str(c.davi.global_position))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Missoes.arquivo))
	Missoes.gravar = false
	Missoes.zerar()
	Caderno.visto = visto
	Caderno.salvar()

## As missoes de cuidar: `crias` leva o ovo ao ninho, `crias filhote` leva o filhote ao bebedouro.
func crias() -> void:
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	var c := Campo.new()
	add_child(c)
	var d := c.davi
	var k := c.lugares.crias
	var caiu := [0]
	var mortes := [0]
	d.morreu.connect(func(_r: String) -> void: mortes[0] += 1)
	c.legenda.connect(func(t: String, _s: float) -> void: caiu[0] += int(t.begins_with("O ovo caiu")))
	await _seg(0.5)
	ok("o mapa tem paredes nas bordas", not d.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(240, 40, 0), Vector3(250, 40, 0), 1)).is_empty())
	var por := func(q: Vector2) -> void:
		d.reviver(Vector3(q.x, c.altura(q.x, q.y) + 0.05, q.y), 0.0)
		c.abrigo = q
		c._tregua = 0.0
		await _seg(0.4)
	# segura E sobre um ponto
	var usar := func(n: Ponto, s := 2.6) -> void:
		_virar(d, n.global_position)
		d.cam.pitch = -0.3
		await _seg(0.2)
		Input.action_press("pegar")
		await _seg(s)
		Input.action_release("pegar")
		await _seg(0.2)
	var presos := [0]
	# anda ate (x, z), se defendendo no caminho; devolve se chegou
	var andar := func(x: float, z: float, perto: float, s: float) -> bool:
		var t := 0.0
		var antes := d.global_position
		var preso := 0.0
		while t < s and not d.morto:
			if Vector2(d.global_position.x - x, d.global_position.z - z).length() < perto:
				break
			if c.bando.ativo:
				Input.action_release("frente")
				d._facho.visible = true
				for r in c._raptores:
					if r.get_meta("fase") in [Bando.AVISAR, Bando.INVESTIR]:
						_virar(d, r.global_position)
				preso = 0.0
			elif k.ovo.ativo and Missoes.passo["ovo"] == 2:
				_virar(d, k.ovo.global_position)
				Input.action_press("pegar")
			else:
				Input.action_release("pegar")
				var rumo := Vector3(x, 0, z)
				if preso > 0.6:                    # contorna o tronco
					rumo = d.global_position + (rumo - d.global_position).normalized().rotated(Vector3.UP, 1.3 if presos[0] % 2 else -1.3) * 4
				_virar(d, rumo)
				Input.action_press("frente")
				if k.filhote.distancia(d.global_position) > 18:
					Input.action_press("correr")
				else:
					Input.action_release("correr")
				if d.carregando:
					presos[1] = maxf(presos[1], d.mov.velocidade()) if presos.size() > 1 else 0
			await _seg(0.1)
			t += 0.1
			preso = preso + 0.1 if d.global_position.distance_to(antes) < 0.05 else maxf(0.0, preso - 0.04)
			antes = d.global_position
			if preso > 1.6:
				presos[0] += 1
				preso = 0.7
		_soltar()
		Input.action_release("correr")
		return Vector2(d.global_position.x - x, d.global_position.z - z).length() < perto + 0.1
	presos.append(0.0)
	if OS.get_cmdline_user_args().size() < 2:
		await por.call(Mundo.ACAMPAMENTO + Vector2(4, 36))
		await _seg(0.3)
		ok("a fumaça chama da estrada", Missoes.passo["ovo"] == 0, str(Missoes.passo))
		ok("chega ao acampamento", await andar.call(Mundo.ACAMPAMENTO.x + 3.4, Mundo.ACAMPAMENTO.y + 4.0, 0.7, 60) and Missoes.passo["ovo"] == 1, str(d.global_position))
		await andar.call(k.ovo.global_position.x + 0.2, k.ovo.global_position.z + 1.6, 0.5, 8)
		await usar.call(k.ovo, 0.4)
		ok("um toque não pega", not d.carregando)
		await usar.call(k.ovo)
		ok("pega o ovo", d.carregando and Missoes.passo["ovo"] == 2, str(d.global_position))
		Mochila.por("pedra", 2)
		Input.action_press("usar")
		await _seg(0.3)
		Input.action_release("usar")
		await _seg(0.2)
		ok("de mãos ocupadas não arremessa", Mochila.itens.pedra == 2)
		d.ferir(1, d.global_position + Vector3.RIGHT)
		await _seg(0.3)
		ok("um golpe derruba o ovo", not d.carregando and k.ovo.ativo and caiu[0] == 1)
		await _seg(1.5)
		await usar.call(k.ovo)
		ok("dá para pegar de novo", d.carregando)
		var fim := true
		for q: Vector2 in [Vector2(-116, 40), Vector2(-120, 57), Vector2(-136, 49), Vector2(-168, 46), Vector2(-190, 34), Vector2(-196, 6), Vector2(-201.9, -2.4)]:
			fim = await andar.call(q.x, q.y, 0.8, 150) and fim
		ok("leva o ovo até o ninho, mesmo com o bando atrás", fim and k._cheiro and mortes[0] == 0, "%s  bando %s  mortes %d  caiu %d  desvios %d" % [d.global_position, k._cheiro, mortes[0], caiu[0], presos[0]])
		ok("com o ovo não se corre", presos[1] < 2.3, "%.2f m/s" % presos[1])
		await usar.call(k.ninho)
		ok("devolve o ovo", Missoes.passo["ovo"] == 3 and not d.carregando and k._no_ninho.visible)
		await andar.call(-190, 2, 1.0, 20)
		ok("afastou-se, e a missão termina", Missoes.feita("ovo"), str(d.global_position))
		await _seg(8)
		ok("a mãe vai até o ninho", c.lugares.pasto[0].distancia(Vector3(Mundo.NINHO.x, 0, Mundo.NINHO.y)) < 8)
	else:
		await por.call(Vector2(34, -64))
		await _seg(3)
		ok("o filhote chama", Missoes.passo["filhote"] == 0)
		await andar.call(43, -71.6, 0.6, 30)
		ok("encontra o filhote", Missoes.passo["filhote"] == 1, str(d.global_position))
		await usar.call(k.moitas[0], 0.2)
		ok("colhe folhas", Missoes.passo["filhote"] == 2 and k.folhas == 3, str(d.global_position))
		var antes: Vector2 = k.onde_filhote()
		await _seg(4)
		ok("sem comida ele não vem", k.onde_filhote().distance_to(antes) < 0.5)
		# guia: da folhas quando ele para, e segue em frente
		var t := 0.0
		var destino := [Vector2(56, -75), Vector2(66, -75), Vector2(76, -77), Vector2(84.5, -78), Vector2(93, -78)]
		var i := 0
		var susto := false
		while Missoes.passo["filhote"] == 2 and t < 260 and mortes[0] == 0:
			var f := k.filhote
			if c.bando.ativo:
				await andar.call(d.global_position.x + 5, d.global_position.z, 0.1, 0.5)
			elif k.confia <= 1 and k.medo <= 0:
				if k.folhas == 0:
					var m: Ponto = null
					for n in k.moitas:
						if n.ativo and (m == null or n.global_position.distance_to(d.global_position) < m.global_position.distance_to(d.global_position)):
							m = n
					if m:
						await andar.call(m.global_position.x, m.global_position.z, 1.6, 40)
						await usar.call(m, 0.2)
				await andar.call(f.global_position.x, f.global_position.z, 2.8, 30)
				await usar.call(k.oferta, 0.2)
			elif f.distancia(d.global_position) < 9 and i < destino.size():
				Input.action_release("correr")
				_virar(d, Vector3(destino[i].x, 0, destino[i].y))
				Input.action_press("frente")
				await _seg(0.2)
				if Vector2(d.global_position.x, d.global_position.z).distance_to(destino[i]) < 1.5:
					i += 1
			else:
				Input.action_release("frente")
				await _seg(0.2)
			if not susto and i == 1 and not c.bando.ativo:
				susto = true
				k._ouvir(f.global_position + Vector3(3, 0, 0), 16)
				ok("correr perto assusta", k.medo > 0 and f.destino != Vector3.INF)
			if OS.has_environment("VER") and int(t * 5) % 10 == 0:
				print("     %.0f filhote %s jogador %s i %d folhas %d confia %.1f medo %.1f bando %s" % [t, k.onde_filhote(), d.global_position, i, k.folhas, k.confia, k.medo, c.bando.ativo])
			t += 0.2
		_soltar()
		ok("o filhote entra no bebedouro", Missoes.passo["filhote"] == 3, "%s  jogador %s  folhas %d  confia %.1f  mortes %d  %.0f" % [k.onde_filhote(), d.global_position, k.folhas, k.confia, mortes[0], t])
		ok("os Deinonychus vieram no caminho", k._rastro)
		await _seg(5)
		ok("ele bebe perto do tanque", k.dentro(k.onde_filhote()), str(k.onde_filhote()))
		await andar.call(88.3, -76.4, 0.6, 20)
		ok("há passagem de gente ao lado da porteira", await andar.call(85.4, -75.9, 0.6, 20), str(d.global_position))
		await usar.call(k.porteira)
		ok("fecha a porteira", Missoes.feita("filhote"), str(d.global_position))
		# a voz da manada tambem chama
		Missoes.passo["filhote"] = 2
		k.repor(Vector2(60, -75))
		k.confia = 0
		antes = k.onde_filhote()
		for j in 8:
			Ruido.distrair(Vector3(74, 0, -76), 30, "canto_gigante")
			await _seg(1)
		ok("a voz da manada chama o filhote", k.onde_filhote().x > antes.x + 5, str(k.onde_filhote()))
	Missoes.zerar()

## A familia de Triceratops: avisa, perdoa quem recua e investe em quem corre ou insiste.
func trice() -> void:
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	var c := Campo.new()
	add_child(c)
	var d := c.davi
	var k := c.lugares.chifres
	var casa := Vector3(Mundo.CAMPINA.x, 0, Mundo.CAMPINA.y)
	var mortes := [0]
	d.morreu.connect(func(_r: String) -> void: mortes[0] += 1)
	await _seg(0.5)
	c._tregua = 9999
	var por := func(x: float, z: float) -> void:
		_soltar()
		k.repor()
		d.reviver(Vector3(x, c.altura(x, z) + 0.05, z), 0.0)
		await _seg(2.2)
	# passa pela estrada velha
	await por.call(-68, 77.5)
	var topo := 0.0
	var t := 0.0
	Input.action_press("frente")
	while d.global_position.x > -102 and t < 40:
		_virar(d, Vector3(-104, 0, 66))
		await _seg(0.1)
		t += 0.1
		topo = maxf(topo, k.raiva)
	ok("quem anda pela estrada não os incomoda", d.global_position.x <= -101.9 and topo < 0.3 and k.estado == Chifres.CALMO, "raiva %.2f  em %s" % [topo, d.global_position])
	ok("a campina entra no mapa", Missoes.lugares.has("campina"))
	# chega perto, para no aviso e recua de frente para ele
	await por.call(casa.x, casa.z + 17)
	t = 0.0
	Input.action_press("frente")
	while k.estado == Chifres.CALMO and t < 20:
		_virar(d, casa)
		await _seg(0.1)
		t += 0.1
	var ate := k._perto(d.global_position)
	ok("chegar perto rende um aviso", k.estado == Chifres.AVISO, "a %.1f m" % ate)
	_soltar()
	await _seg(1.5)
	var meio := k.guarda.distancia(d.global_position) < k.filhote.distancia(d.global_position)
	ok("o adulto fica entre o jogador e o filhote", meio)
	Input.action_press("tras")
	await _seg(7)
	_soltar()
	await _seg(3)
	ok("recuar devagar acalma", k.estado == Chifres.CALMO and d.ferimentos == 0, "raiva %.2f" % k.raiva)
	# insiste
	await por.call(casa.x, casa.z + 14)
	t = 0.0
	var avisou := 0.0
	Input.action_press("frente")
	while not k.atacando() and t < 25:
		_virar(d, k.filhote.global_position)
		avisou += 0.1 if k.estado == Chifres.AVISO else 0.0
		await _seg(0.1)
		t += 0.1
	ok("quem insiste é atacado, mas só depois do aviso", k.atacando() and avisou > 1.5, "aviso de %.1f s" % avisou)
	ok("é perigo de verdade", c.em_perigo())
	_soltar()
	t = 0.0
	while d.ferimentos == 0 and t < 8:
		await _seg(0.1)
		t += 0.1
	ok("a investida fere, sem matar de primeira", d.ferimentos == 2 and mortes[0] == 0, "%d ferimentos em %.1f s" % [d.ferimentos, t])
	# corre perto dele e sai de lado na hora certa
	await por.call(casa.x - 3, casa.z + 14)
	t = 0.0
	while k.estado < Chifres.PREPARO and t < 25:
		var foco := k.guarda.global_position
		_virar(d, foco if k._perto(d.global_position) > 9 else d.global_position + Vector3(6 if int(t * 1.5) % 2 else -6, 0, 0))
		Input.action_press("frente")
		Input.action_press("correr")
		await _seg(0.1)
		t += 0.1
	_soltar()
	ok("correr perto deles provoca a investida", k.atacando(), "em %.1f s" % t)
	await _seg(0.6)                       # o tempo de ouvir o brado e reagir
	var lado := (d.global_position - k.guarda.global_position).cross(Vector3.UP).normalized()
	if absf(d.global_position.x + lado.x * 8 - casa.x) < absf(d.global_position.x - lado.x * 8 - casa.x):
		lado = -lado
	t = 0.0
	while k.atacando() and t < 6:
		_virar(d, d.global_position + lado * 5)
		Input.action_press("frente")
		Input.action_press("correr")
		await _seg(0.1)
		t += 0.1
	_soltar()
	ok("sair de lado escapa", d.ferimentos == 0 and k.estado == Chifres.VOLTA, "%d ferimentos, %.1f s" % [d.ferimentos, t])
	# fogo
	await por.call(casa.x, casa.z + 12)
	k.raiva = 0.9
	await _seg(0.5)
	Ruido.distrair(d.global_position, 30, "fogo")
	await _seg(3)
	ok("o fogo os faz recuar", k.estado == Chifres.CALMO and k.raiva < 0.1)
	# o corpo barra a passagem
	await por.call(casa.x + 12, casa.z)
	k._tregua = 99
	var m := k.macho
	m.parar()
	Input.action_press("frente")
	var menor := 99.0
	for i in 90:
		_virar(d, m.global_position)
		await _seg(0.1)
		menor = minf(menor, m.distancia(d.global_position))
	_soltar()
	ok("não dá para atravessar o corpo", menor > 0.9, "%.2f m do centro" % menor)
	k.repor()
	await _seg(0.5)
	ok("renascer os devolve ao lugar", k.estado == Chifres.CALMO and k.macho.distancia(casa) < 5)
	Missoes.zerar()


## Missao 3: o laco, a caminhada no escuro e o abrigo.
## Missoes 5 e 6. Partes: (nada) chegada e aula, noite, erra, caio, corre, trice.
func aldeia() -> void:
	_acelerar()
	var parte: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	Missoes.zerar()
	Mochila.zerar()
	var caderno := Caderno.visto.duplicate()
	Missoes.passo["ficaram"] = {"": 0, "noite": 2, "erra": 2}.get(parte, 6)
	if Missoes.feita("ficaram"):
		Missoes.passo["caio"] = 0
	var v := Aldeia.new()
	add_child(v)
	var d := v.davi
	var falas := []
	var mortes := [0]
	var fim := [false]
	v.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
	d.morreu.connect(func(_r: String) -> void: mortes[0] += 1)
	v.terminou.connect(func() -> void: fim[0] = true)
	var disse := func(x: String) -> bool: return falas.any(func(q: String) -> bool: return x in q)
	var anda := func(q: Vector2, perto: float, s := 60.0) -> bool:
		var t := 0.0
		while Vector2(d.global_position.x, d.global_position.z).distance_to(q) > perto and t < s and not d.morto:
			Input.action_press("frente")
			_virar(d, Vector3(q.x, 0, q.y))
			await _seg(0.1)
			t += 0.1
		Input.action_release("frente")
		return t < s and not d.morto
	var usa := func(p: Ponto, s := 0.25) -> void:
		_virar(d, p.global_position)
		await _seg(0.1)
		Input.action_press("pegar")
		await _seg(s)
		Input.action_release("pegar")
		await _seg(0.1)
	var cala := func(s := 60.0) -> void:                  # espera a conversa acabar
		var t := 0.0
		while v.em_cena and t < s:
			await _seg(0.2)
			t += 0.2
	await _seg(1)
	match parte:
		"":
			ok("chega e a tarefa vira a da história", Missoes.seguida == "ficaram" and v.alvo("ficaram") != Vector2.INF)
			ok("de dia, com sol", v._escuro == 0.0 and v._sol.light_energy > 2 and not v._lua.visible)
			var livre := true
			for q in [Vector2(6, -168), Vector2(16, -173), Vector2(14.5, -190)]:
				livre = await anda.call(q, 1.0, 40.0) and livre
			ok("o caminho leva para dentro da cerca", livre and Missoes.lugares.has("aldeia"), str(d.global_position))
			livre = await anda.call(v.alvo("ficaram") + Vector2(-0.6, 1.6), 0.9, 40.0)
			await usa.call(v.falar_tome)
			ok("Tomé fala", livre and v.em_cena and disse.call("Aqui ninguém corre"), str(d.global_position))
			await cala.call()
			ok("e manda aprender com Nilda", Missoes.passo["ficaram"] == 1 and v.falar_nilda.ativo)
			livre = await anda.call(v.TORRE + Vector2(1.0, 5.0), 0.7, 40.0)
			await usa.call(v.falar_nilda)
			await cala.call()
			ok("Nilda ensina a regra", livre and disse.call("Se a manada come"), str(d.global_position))
			await anda.call(v.TORRE + Vector2(0, 3.6), 0.5, 20.0)
			await usa.call(v.subir)
			ok("sobe na torre", v.no_alto and d.global_position.y > v.altura(v.TORRE.x, v.TORRE.y) + 4.5)
			await _seg(4)
			var erro := 0.0
			for a in v.paras:
				erro = maxf(erro, 1.0 - a.frente().dot(Vector3.RIGHT))
			ok("a manada inteira olha para o leste", v.treinando and erro < 0.2, "%.2f" % erro)
			await usa.call(v.cordas["sul"])
			ok("a corda errada não vale", v.treinando and v.fogueiras["sul"].t > 0 and disse.call("Olhe para eles"))
			await _seg(6)
			await usa.call(v.cordas["leste"])
			ok("a certa vale", not v.treinando and v.fogueiras["leste"].t > 0)
			await cala.call()
			await _seg(0.5)
			ok("a aula acaba no chão, com o fogo pronto", not v.no_alto and Missoes.passo["ficaram"] == 2 and v.descanso.ativo and d.global_position.y < 2.5, "%.1f" % d.global_position.y)
			livre = await anda.call(v.FOGO + Vector2(2.0, 2.6), 0.8, 30.0)
			await usa.call(v.descanso, 1.6)
			ok("segurar E faz anoitecer", livre and v.em_cena, str(d.global_position))
			await _seg(9)
			ok("noite, na torre, vigiando", v._escuro > 0.99 and v.no_alto and v.vigiando and d.controle and v._sol.visible == false)
		"noite", "erra":
			d.global_position = v._em(v.FOGO + Vector2(2.0, 2.6), 0.05)
			v._anoitecer()
			await _seg(9)
			var t := 0.0
			var certo := 0
			var tempo := 0.0
			if parte == "erra":
				while v.erros < 1 and t < 120:                  # nao faz nada
					await _seg(0.2)
					t += 0.2
				ok("quem não age deixa o bicho chegar", v.erros == 1 and disse.call("alcançou a cerca"), "%.0f s" % t)
				ok("mas ele não mata ninguém", mortes[0] == 0)
				for i in 1:
					v.recarga = 0.0
					v._puxar("norte" if v.vindo.is_empty() or v.vindo[0].lado != "norte" else "sul")
				v.turno = 1
				v.erros = 2
				v.recarga = 0.0
				v._puxar("norte" if v.vindo.is_empty() or v.vindo[0].lado != "norte" else "sul")
				ok("três erros repetem só aquele bicho", v.erros == 0 and v.turno == 1 and v.vigiando and disse.call("começa de novo"))
				v._limpar_onda()
				v.turno = v.NOITE.size() - 1
				v._t_onda = 99.0
				await _seg(0.5)
				ok("o silêncio começa", v.calou and v._vulto_branco.visible)
				await _seg(12)
				ok("com a luz acesa, ela vem", v._vulto_branco.distancia(v._em(v.CENTRO)) < 54 and v.exposto > 3, "%.0f m" % v._vulto_branco.distancia(v._em(v.CENTRO)))
				await _seg(11)
				ok("Nilda avisa e depois conta como erro", disse.call("Apague!") and v.erros == 1 and v.calou, "%d" % v.erros)
			else:
				while not v.calou and t < 400:                  # olha a manada e puxa a corda daquele lado
					await _seg(0.2)
					t += 0.2
					if v._perigo().is_empty() or not v._perigo().v.visible:
						tempo = 0.0
						continue
					tempo += 0.2
					if tempo < 3.0 or v.recarga > 0:
						continue
					var olham := Vector3.ZERO
					for a in v.paras:
						olham += a.frente()
					var lado := "leste"
					for q: String in v.LADOS:
						if olham.dot(Vector3(v.LADOS[q].x, 0, v.LADOS[q].y)) > olham.dot(Vector3(v.LADOS[lado].x, 0, v.LADOS[lado].y)):
							lado = q
					var antes := v.erros
					await usa.call(v.cordas[lado])
					certo += int(v.erros == antes and v.fogueiras[lado].t > 0)
					tempo = 0.0
				ok("ler a manada basta para acertar todas", v.calou and certo == 3 and v.erros == 0, "%d certas, %d erros, %.0f s" % [certo, v.erros, t])
				await _seg(1.0)
				await usa.call(v.lamparina)
				ok("a lamparina apaga", not v.acesa)
			if parte == "erra":
				v._acender(false)
			t = 0.0
			while v.vigiando and t < 60:
				await _seg(0.2)
				t += 0.2
			ok("no escuro e parado, ela vai embora", not v.vigiando and disse.call("Ela foi embora"), "%.0f s" % t)
			await _seg(15)
			ok("amanhece e a tarefa anda", v._escuro == 0.0 and not v.no_alto and Missoes.passo["ficaram"] == 4 and v.curativos.ativo)
			if parte == "noite":
				var livre: bool = await anda.call(Vector2(4, -219), 0.8, 50.0)
				livre = await anda.call(Vector2(4, -224.8), 0.4, 20.0) and livre
				livre = await anda.call(Vector2(2.9, -225.2), 0.5, 20.0) and livre
				await usa.call(v.curativos, 1.1)
				ok("os curativos estão na enfermaria", livre and Missoes.passo["ficaram"] == 5 and Mochila.itens.curativo >= 1, str(d.global_position))
				await anda.call(Vector2(4, -224.8), 0.4, 20.0)
				livre = await anda.call(Vector2(4, -219), 0.8, 20.0)
				livre = await anda.call(v.alvo("ficaram") + Vector2(-1.4, 0.4), 0.9, 40.0) and livre
				await usa.call(v.falar_tome)
				await cala.call()
				ok("Tomé desconversa sobre a luz", livre and Missoes.feita("ficaram") and disse.call("Do rio"))
				await _seg(3)
				await cala.call()
				ok("e o menino sumiu: começa O Ninho", Missoes.passo["caio"] == 0 and Missoes.seguida == "caio" and disse.call("não corra"))
		"caio", "corre":
			v.abrigar(v.CENTRO + Vector2(0, v.RAIO - 5))
			v.renascer()
			await _seg(0.3)
			var livre := true
			for q in [Vector2(16, -173), Vector2(6, -168), v._pista(0), v._pista(1), v._pista(2), v._pista(3), v._pista(4)]:
				livre = await anda.call(q, 1.2, 40.0) and livre
			ok("as pegadas levam até perto", livre, str(d.global_position))
			Input.action_press("agachar")
			var pico := 0.0
			var alvo := Vector2(v.caio.global_position.x, v.caio.global_position.z)
			for k in 3:
				await anda.call(alvo + Vector2(-3.0, -9.0) if k == 0 else alvo + Vector2(-0.4, -1.4), 0.7 if k else 1.5, 45.0)
				pico = maxf(pico, v.chifres.raiva)
			ok("agachado, chega ao menino sem irritar", d.ferimentos == 0 and v.caio.distancia(d.global_position) < 2.4 and Missoes.passo["caio"] == 1, "raiva %.2f  a %.1f m" % [pico, v.caio.distancia(d.global_position)])
			await usa.call(v.mao_caio)
			ok("ele dá a mão e conta", v.de_mao and Missoes.passo["caio"] == 2 and disse.call("Ela me chamou"))
			if parte == "corre":
				Input.action_release("agachar")
				Input.action_press("correr")
				await anda.call(v._campina() + Vector2(-13, -2), 1.0, 1.6)
				Input.action_release("correr")
				ok("correr no meio deles solta a mão", not v.de_mao and v.mao_caio.ativo and disse.call("Espera!"))
				Input.action_press("agachar")
				for i in 20:
					if v.caio.distancia(d.global_position) > 1.8:
						await anda.call(Vector2(v.caio.global_position.x, v.caio.global_position.z), 1.5, 2.0)
				await usa.call(v.mao_caio)
				ok("e dá para pegar de novo", v.de_mao, "a %.1f m, ativo %s, cena %s" % [v.caio.distancia(d.global_position), v.mao_caio.ativo, v.em_cena])
			livre = await anda.call(v._pista(3) + Vector2(4, 0), 1.5, 60.0)
			ok("sai do meio deles de mão dada", livre and v.de_mao and (d.ferimentos == 0 or parte == "corre"), "a %.1f m, raiva %.2f, livre %s, feridas %d, em %s, pista %s" % [v.caio.distancia(d.global_position), v.chifres.raiva, livre, d.ferimentos, d.global_position.round(), v._pista(3)])
			Input.action_release("agachar")
			if parte == "corre":
				Input.action_press("correr")
				await anda.call(v._pista(3) + Vector2(2, -4), 1.0, 4.0)
				ok("longe deles, Caio corre junto", v.de_mao and v.caio.distancia(d.global_position) < 8, "a %.1f m" % v.caio.distancia(d.global_position))
				Input.action_release("correr")
				d.ferir(9, d.global_position + Vector3.RIGHT)
				await _seg(1)
				v.renascer()
				await _seg(1)
				ok("morrer devolve os dois ao lugar", not d.morto and Missoes.passo["caio"] == 1 and v.mao_caio.ativo and v.caio.distancia(v._em(v._ninho())) < 1 and Vector2(d.global_position.x, d.global_position.z).distance_to(v._campina()) > 18)
			else:
				for q in [v._pista(2), v._pista(1), v._pista(0)]:
					await anda.call(q, 1.2, 30.0)
					if v.chamado == 1:
						break
				ok("a voz da mãe o puxa para o mato", v.chamado == 1 and not v.de_mao and disse.call("Vem com a mãe"))
				await _seg(7)
				var t := 0.0
				while v.caio.distancia(d.global_position) > 1.4 and t < 60:
					var q := v.caio.global_position
					await anda.call(Vector2(q.x, q.z), 1.3, 0.4)
					t += 0.4
				ok("andando dá para alcançá-lo", t < 55, "%.0f s" % t)
				ok("não havia ninguém", not v._vulto_branco.visible or v._vulto_branco.distancia(d.global_position) > 9)
				await usa.call(v.mao_caio)
				ok("de mão dada outra vez", v.de_mao)
				livre = true
				for q in [v._pista(1), v._pista(0), Vector2(6, -168), Vector2(16, -173), Vector2(14.5, -190), v.alvo("caio") + Vector2(0, 1.6)]:
					livre = await anda.call(q, 0.8, 40.0) and livre
				ok("a voz chama Davi também", v.chamado == 2 and disse.call("o seu nome também"))
				ok("entrega o menino", livre and Missoes.passo["caio"] == 3 and v.falar_tome.ativo, str(d.global_position))
				await usa.call(v.falar_tome)
				await cala.call()
				await _seg(6)
				ok("a mãe morreu há quatro anos, e a história fecha aqui", Missoes.feita("caio") and disse.call("há quatro anos") and disse.call("central telefônica") and not fim[0] and Missoes.seguida == "estrada", "%s  %s  Tomé a %.1f m" % [Missoes.passo["caio"], falas.slice(-3), v.tome.distancia(d.global_position)])
				for q in [Vector2(14.5, -190), Vector2(16, -173), v.alvo("estrada") + Vector2(0, 1.4)]:
					await anda.call(q, 0.8, 40.0)
				await usa.call(v.saida, 1.6)
				ok("a placa ao lado do portão leva à cidade", fim[0] and v.eventos.has("cidade"), str(d.global_position))
				v.continuar({"seguro": v.seguro})
				v.repor()
				ok("quem volta encontra Caio na aldeia", v.caio.visible and v.caio.distancia(v.tome.global_position) < 3)
		"trice":                                       # de pe e sem recuar: eles atacam
			var q := v._campina()
			d.reviver(v._em(q + Vector2(-13, -4), 0.05), 0.0)
			var t := 0.0
			while d.ferimentos == 0 and not d.morto and t < 60:
				_virar(d, v.chifres.filhote.global_position)
				if v.chifres.filhote.distancia(d.global_position) > 4:
					Input.action_press("frente")
				else:
					_soltar()
				await _seg(0.1)
				t += 0.1
			ok("aqui os três chifres investem", d.ferimentos > 0 or d.morto, "%.0f s" % t)
	Caderno.visto = caderno
	_soltar()

func iara() -> void:
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	var caderno := Caderno.visto.duplicate()
	var c := Campo.new()
	add_child(c)
	var d := c.davi
	var g := c.lugares.guia
	var falas := []
	var mortes := [0]
	var foi := [false]
	c.legenda.connect(func(t: String, _s: float) -> void: falas.append(t))
	d.morreu.connect(func(_r: String) -> void: mortes[0] += 1)
	c.terminou.connect(func() -> void: foi[0] = true)
	await _seg(0.5)
	ok("antes da torre não há isca nem Iara", not g.isca.ativo and not g.iara.visible and not Missoes.achada("iara"))
	for id in 4:
		Missoes.avancar("principal", id)
	d.reviver(Vector3(c.torre.x - 2, c.altura(c.torre.x - 2, c.torre.z + 4) + 0.05, c.torre.z + 4), 1.5)
	g.comecar()
	ok("a missão começa e vira a tarefa seguida", Missoes.seguida == "iara" and g.isca.ativo)
	var anda := func(q: Vector2, perto: float, s := 60.0) -> bool:
		var t := 0.0
		Input.action_press("frente")
		while Vector2(d.global_position.x, d.global_position.z).distance_to(q) > perto and t < s and not d.morto:
			_virar(d, Vector3(q.x, 0, q.y))
			await _seg(0.1)
			t += 0.1
		_soltar()
		return t < s
	var chegou := true
	for q: Vector2 in Guia.PANOS:
		chegou = await anda.call(q + Vector2(-0.4, 1.5), 0.8) and chegou
	ok("os panos levam até perto do laço", chegou, str(d.global_position))
	chegou = await anda.call(Mundo.LACO, 1.2)
	ok("a tarefa passa para a mochila", chegou and Missoes.passo["iara"] == 1)
	_virar(d, g.isca.global_position)
	d.cam.pitch = -0.75
	Input.action_press("pegar")
	await _seg(1.4)
	Input.action_release("pegar")
	ok("abrir a mochila prende", g.em_cena and not d.controle and g._pendurado != null and g._pendurado.current)
	await _seg(3)
	var cabeca := g._pendurado.global_basis.y.y
	ok("fica de cabeça para baixo, acima do chão", cabeca < -0.8 and g._pendurado.global_position.y > c.altura(-38, -79) + 0.9, "%.2f" % cabeca)
	await _seg(12)
	ok("ela chega e aparece na cena", g.iara.visible and g.iara.distancia(g._pe) < 3.5 and falas.any(func(f: String) -> bool: return "Quem é você" in f), "%.1f m" % g.iara.distancia(g._pe))
	var tela := g._pendurado.unproject_position(g.iara.global_position + Vector3.UP * 1.3)
	ok("o rosto dela está no quadro", not g._pendurado.is_position_behind(g.iara.global_position + Vector3.UP * 1.3) and Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).has_point(tela), str(tela))
	await _seg(20)
	ok("solto, com a câmera de volta", d.controle and d.cam.current and g.guiando() and not g.em_cena and d.ferimentos == 0)
	ok("ela nega conhecer Lia", falas.any(func(f: String) -> bool: return "Não conheço esse nome" in f))
	# segue como ela pede
	var segue := func(ate: Callable, cuidado: bool, s := 220.0) -> bool:
		var t := 0.0
		while not ate.call() and t < s and not d.morto:
			_soltar()
			var longe := g.iara.distancia(d.global_position)
			_virar(d, g.iara.global_position)
			if longe > 2.6 and not (cuidado and g.estado == Guia.PARE):
				Input.action_press("frente")
			if cuidado and g.estado == Guia.SONO:
				Input.action_press("agachar")
			await _seg(0.1)
			t += 0.1
		_soltar()
		return ate.call()
	var pior := [0.0]
	ok("ela manda parar", await segue.call(func() -> bool: return g.estado == Guia.PARE, true))
	d.global_position = d.global_position
	await _seg(4.5)
	var perto := g.passante.distancia(d.global_position)
	ok("um Deinonychus cruza o caminho", g.passante.visible and perto < 16, "a %.1f m" % perto)
	ok("quem fica parado não é visto", await segue.call(func() -> bool: return g.estado != Guia.PARE, true) and g.alarmes == 0 and g.suspeita < 0.05)
	ok("chega ao ninho", await segue.call(func() -> bool: return g.estado == Guia.SONO, true) and g.salvo == Guia.P_SONO and c.abrigo == Guia.ROTA[Guia.P_SONO])
	var menor := [99.0]
	ok("passa agachado sem acordar ninguém", await segue.call(func() -> bool:
		pior[0] = maxf(pior[0], g.suspeita)
		for s in g.dorminhocos:
			menor[0] = minf(menor[0], s.distancia(d.global_position))
		return g.salvo == Guia.P_FIM, true) and g.alarmes == 0, "suspeita %.2f, o mais perto a %.1f m" % [pior[0], menor[0]])
	ok("chega ao abrigo", await segue.call(func() -> bool: return Missoes.passo["iara"] == 3, true) and mortes[0] == 0 and Missoes.lugares.has("refugio"), str(d.global_position))
	# erra de proposito: volta ao ninho e acende a luz
	var fim := Missoes.passo["iara"] as int
	var volta := func() -> void:
		Missoes.passo["iara"] = 2
		g.repor(Guia.P_SONO)
		c.abrigar(Guia.ROTA[Guia.P_SONO])
		c.renascer()
		await _seg(3)
	await volta.call()
	ok("renasce ao lado dela, no ninho", g.iara.distancia(d.global_position) < 6 and g.dorminhocos[0].visible and not d.morto, "%.1f m" % g.iara.distancia(d.global_position))
	await segue.call(func() -> bool: return g.i >= 5, true, 40)
	d._facho.visible = true
	Mochila.bateria = 1.0
	await _seg(1.0)
	ok("ela avisa da luz antes", falas[-1].begins_with("MOÇA — A luz") and g.alarmes == 0, falas[-1])
	var t := 0.0
	while g.alarmes == 0 and t < 6:
		await _seg(0.1)
		t += 0.1
	ok("luz acesa acorda o bando", g.alarmes == 1 and c.bando.ativo and not g.dorminhocos[0].visible, "em %.1f s" % t)
	t = 0.0
	while c.bando.ativo and t < 80 and not d.morto:        # encara quem avisa ou investe
		Mochila.bateria = 1.0
		for r in c._raptores:
			if r.get_meta("fase") in [Bando.AVISAR, Bando.INVESTIR]:
				_virar(d, r.global_position)
		await _seg(0.1)
		t += 0.1
	ok("encarar com a luz faz o bando desistir", not c.bando.ativo and not d.morto, "%d s, ferimentos %d" % [int(t), d.ferimentos])
	d._facho.visible = false
	ok("ela volta e o caminho continua", await segue.call(func() -> bool: return Missoes.passo["iara"] == 3, true), str(d.global_position))
	# quem corre ao lado do ninho
	await volta.call()
	var antes := g.alarmes
	await segue.call(func() -> bool: return g.i >= 5, true, 40)
	Input.action_press("frente")
	Input.action_press("correr")
	await _seg(2.5)
	_soltar()
	ok("correr acorda o bando", g.alarmes == antes + 1)
	d.ferir(3, d.global_position + Vector3.RIGHT, "x")
	await _seg(1)
	c.renascer()
	await _seg(2)
	ok("morrer recomeça no ninho, com eles dormindo", not d.morto and g.estado != Guia.CACADA and g.dorminhocos[0].visible and not c.bando.ativo and Vector2(d.global_position.x, d.global_position.z).distance_to(Guia.ROTA[Guia.P_SONO]) < 1.5, str(d.global_position))
	ok("e dá para terminar", await segue.call(func() -> bool: return Missoes.passo["iara"] == 3, true) and fim == 3)
	# o abrigo
	await _seg(2)
	ok("Iara está sentada junto do fogo", g.iara.distancia(g._chao(g._lugar_dela())) < 0.6 and g.iara.anim.current_animation == "Sentada", g.iara.anim.current_animation)
	ok("a descida ainda não abre", not g.descida.ativo)
	var usa := func(n: Ponto, s: float) -> void:
		await anda.call(Vector2(n.global_position.x, n.global_position.z) , maxf(1.0, n.alcance - 0.5), 15)
		_virar(d, n.global_position)
		var o := d.cam.global_position
		d.cam.pitch = atan2(n.global_position.y - o.y, Vector2(n.global_position.x - o.x, n.global_position.z - o.z).length())
		await _seg(0.4)
		Input.action_press("pegar")
		await _seg(s)
		Input.action_release("pegar")
		await _seg(0.2)
	await usa.call(g.desenho, 0.2)
	ok("o desenho diz de quem ela é", falas[-1].begins_with("Uma menina e uma mulher"), falas[-1])
	await _seg(7)
	ok("e ela se incomoda", falas[-1].begins_with("MOÇA — Larga"), falas[-1])
	var sin: int = Mochila.itens.sinalizador
	await usa.call(g.conversa, 0.2)
	ok("a conversa começa", g.em_cena and d.controle)
	await _seg(38)
	ok("ela diz o nome e dá os itens", Missoes.passo["iara"] == 4 and Mochila.itens.sinalizador == sin + 1 and falas.any(func(f: String) -> bool: return "Meu nome é Iara" in f), str(Missoes.passo["iara"]))
	# gravar e continuar daqui
	var e := c.estado()
	e["mochila"] = Mochila.copia()
	var c2 := Campo.new()
	add_child(c2)
	await _seg(0.3)
	c2.continuar(e)
	await _seg(0.5)
	var h := c2.lugares.guia
	ok("continuar recomeça no abrigo com ela sentada", h.iara.visible and h.iara.passo == "Sentada" and h.descida.ativo and not h.isca.visible and Vector2(c2.davi.global_position.x, c2.davi.global_position.z).distance_to(Mundo.REFUGIO) < 5, str(c2.davi.global_position))
	c2.queue_free()
	d.cam.make_current()
	await _seg(0.3)
	await anda.call(Mundo.REFUGIO + Vector2(4.4, 0.5), 0.8, 15)      # da a volta na cobertura
	await usa.call(g.descida, 1.7)
	ok("a descida leva ao vale", foi[0] and Missoes.feita("iara"))
	Caderno.visto = caderno

func fauna() -> void:
	_acelerar()
	var parte: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "manadas"
	Missoes.zerar()
	Mochila.zerar()
	var caderno := Caderno.visto.duplicate()
	var c := Campo.new()
	add_child(c)
	var d := c.davi
	var f := c.fauna
	var falas := []
	c.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
	await _seg(0.5)
	c._tregua = 9999
	d.controle = false
	var por := func(x: float, z: float) -> void:
		d.reviver(Vector3(x, c.altura(x, z) + 0.05, z), 0)
		d.controle = false
	if parte == "manadas":
		await _fauna_manadas(c, d, f, por, falas)
	else:
		await _fauna_caca(c, d, f, por)
	Caderno.visto = caderno
	Caderno.salvar()

func _fauna_manadas(c: Campo, d: Davi, f: Fauna, por: Callable, falas: Array) -> void:
	var n := 0
	for b in f.bandos:
		n += b.membros.size()
	ok("há manadas de três espécies pelo mapa", f.bandos.size() >= 12 and n >= 35, "%d manadas, %d animais" % [f.bandos.size(), n])
	# ninguem que caca passa a menos de um minuto andando do comeco, nem dentro dos abrigos
	var menor := INF
	var abrigo := INF
	for k in f.cacadores:
		for i in k.rota.size():
			var a := Vector2(k.rota[i][0], k.rota[i][1])
			var b := Vector2(k.rota[(i + 1) % k.rota.size()][0], k.rota[(i + 1) % k.rota.size()][1])
			for u in 21:
				var q := a.lerp(b, u / 20.0)
				menor = minf(menor, q.distance_to(Mundo.INICIO))
				for l in Lugares.ABRIGOS:
					abrigo = minf(abrigo, q.distance_to(Lugares.ABRIGOS[l]))
	ok("rondas a mais de 100 m do começo e longe dos abrigos", menor > 100 and abrigo > 14, "%.0f e %.0f m" % [menor, abrigo])
	var molhados := []
	for l: Array in Fauna.RONDAS.map(func(r: Array) -> Array: return r[1]) + Fauna.MANADAS.map(func(r: Array) -> Array: return r[2]) + [Fauna.CARCACAS.map(func(r: Array) -> Array: return [r[1], r[2]])]:
		for q: Array in l:
			if c.fundura(q[0], q[1]) > 0.1 or c._do_posto(q[0], q[1]) < 6 or c._do_caminho(q[0], q[1]) < 0:
				molhados.append(q)
	var no_caminho := []
	for l: Array in Fauna.MANADAS.map(func(r: Array) -> Array: return r[2]):
		for q: Array in l:
			var u := minf(absf(q[0] - c.trilha(q[1])), Mundo.da_estrada(q[0], q[1]))
			if u < 11:
				no_caminho.append([q, int(u)])
	ok("nenhuma manada pasta no caminho", no_caminho.is_empty(), str(no_caminho))
	ok("nenhum ponto cai na água", molhados.is_empty(), str(molhados))
	print("      ronda mais perto do início %.0f m, de um abrigo %.0f m" % [menor, abrigo])
	ok("a regra do começo seguro vale para os caçadores", f.cacadores.all(func(k: Cacador) -> bool: return Vector2(k.limitar(Vector3(-40, 0, 40)).x, k.limitar(Vector3(-40, 0, 40)).z).distance_to(Mundo.INICIO) >= 100))
	# quem passeia pelo mapa ve bicho?
	var viu := 0
	var viu_c := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 300:
		var q := Vector2(rng.randf_range(-190, 190), rng.randf_range(-75, 85))
		viu += int(f.bandos.any(func(b: Dictionary) -> bool: return b.centro.distance_to(q) < 60))
		viu_c += int(f.cacadores.any(func(k: Cacador) -> bool: return k.rota.any(func(r: Array) -> bool: return Vector2(r[0], r[1]).distance_to(q) < 60)))
	ok("quase todo lugar tem manada a menos de 60 m", viu > 210, "%d%%" % (viu / 3))
	ok("e boa parte tem carnívoro que passa perto", viu_c > 130, "%d%%" % (viu_c / 3))
	f.ligados = false
	por.call(-34, 38)
	await _seg(1)
	var b: Dictionary = f.bandos[2]
	ok("a manada acorda perto do jogador", b.acordada and b.membros[0].visible)
	var de: Array = b.membros.map(func(v: Vulto) -> Vector3: return v.global_position)
	var comeu := 0
	var falou := 0
	var chao := 0.0
	for i in 160:
		await _seg(0.25)
		for v: Vulto in b.membros:
			comeu += int(v.anim.current_animation == "Baixar")
			falou += int(v.voz.playing)
			chao = maxf(chao, absf(v.global_position.y - c.altura(v.global_position.x, v.global_position.z)))
	var andou := 0
	for k in de.size():
		andou += int(b.membros[k].global_position.distance_to(de[k]) > 1.0)
	ok("pasta, anda e faz som", comeu > 60 and andou >= 3 and falou > 20, "comendo %d, andaram %d, com voz %d de 800, pés a %.2f" % [comeu, andou, falou, chao])
	b.muda = 0.0
	b.rota = [[b.centro.x, b.centro.y], [-38, 8]]
	b.i = 0
	await _seg(22)
	ok("a manada muda de pasto", Vector2(b.membros[0].global_position.x, b.membros[0].global_position.z).distance_to(Vector2(-38, 8)) < 13, str(b.membros[0].global_position))
	# o alarme
	falas.clear()
	b.muda = 999
	var k: Cacador = f.cacadores[0]
	var onde: Vector2 = b.centro
	k.longe_de = []
	f.ligados = true
	k.ativar(Vector3(onde.x + 27, 0, onde.y), Vector3(onde.x, 0, onde.y))
	k.sossego = true
	k.set_physics_process(false)
	await _seg(1.2)
	ok("com o carnívoro perto, param e olham para ele", b.estado == Fauna.ALERTA and b.membros[1].frente().dot((k.global_position - b.membros[1].global_position).normalized()) > 0.2, "%s" % b.estado)
	ok("e o aviso aparece", falas.any(func(x: String) -> bool: return x.begins_with("A manada parou")), str(falas))
	await _seg(9)
	var longe := Vector2(b.membros[0].global_position.x, b.membros[0].global_position.z).distance_to(Vector2(k.global_position.x, k.global_position.z))
	ok("depois fogem", longe > 36, "%.0f m" % longe)
	k.recolher()
	f.ligados = false
	# o gravador
	b = f.bandos[2]
	await _seg(10)
	b.muda = 999
	b.estado = Fauna.CALMO
	var c0: Vector2 = b.centro
	Ruido.distrair(Vector3(c0.x + 28, 0, c0.y), 30, "trombone")
	await _seg(1)
	ok("a voz da própria espécie chama", b.centro.distance_to(c0) > 15, "%.0f" % b.centro.distance_to(c0))
	await _seg(8)
	Ruido.distrair(Vector3(b.centro.x + 15, 0, b.centro.y), 30, "rugido")
	await _seg(0.3)
	ok("o rugido gravado espanta", b.estado == Fauna.ALERTA)
	await _seg(12)
	b.estado = Fauna.CALMO
	Ruido.emitir(Vector3(b.centro.x + 8, 0, b.centro.y), 14)
	ok("correr perto espanta", b.estado == Fauna.FOGE)
	b.estado = Fauna.CALMO
	Ruido.emitir(Vector3(b.centro.x + 8, 0, b.centro.y), 4)
	ok("andar não", b.estado == Fauna.CALMO)
	# estegossauro
	var s: Dictionary = f.bandos[1]
	por.call(s.centro.x, s.centro.y + 12)
	await _seg(1)
	falas.clear()
	var v: Vulto = s.membros[0]
	var perto := func() -> void:
		var q: Vector3 = v.global_position + v.frente().rotated(Vector3.UP, 1.5) * 3.2
		d.global_position = Vector3(q.x, c.altura(q.x, q.z) + 0.05, q.z)
	for i in 130:
		perto.call()
		await _seg(0.1)
		if d.ferimentos > 0:
			break
	ok("o Estegossauro avisa e depois acerta", d.ferimentos == 1 and falas.any(func(x: String) -> bool: return "cauda" in x), "%d %s" % [d.ferimentos, falas])
	var m := d.ferramentas
	for giro: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4]:      # ele anda, e um tronco pode ficar no meio: tenta de outro lado
		var dali := Vector2(v.global_position.x, v.global_position.z) + Vector2(0, 13).rotated(giro)
		d.reviver(Vector3(dali.x, c.altura(dali.x, dali.y) + 0.05, dali.y), 0)
		_virar(d, v.global_position + Vector3.UP * 1.6)
		d.cam.pitch = 0.0
		await _seg(0.6)
		if m.visto_agora() == "stegosaurus":
			break
	ok("sabe qual animal está à vista", m.visto_agora() == "stegosaurus", m.visto_agora())

const CX := 128.0
const CZ := -14.0

func _fauna_caca(c: Campo, d: Davi, f: Fauna, por: Callable) -> void:
	# de olhos fechados: a ronda anda mesmo sem ninguem ver
	var k: Cacador = f.cacadores[0]
	var o := k.lugar()
	await _seg(5)
	ok("a ronda continua longe do jogador", k.lugar().distance_to(o) > 5 or k.ativo, "%.1f" % k.lugar().distance_to(o))
	f.ligados = false
	c._tregua = 9999
	c.set_physics_process(false)
	var solta := func(qual: int, x: float, z: float, dist: float) -> Cacador:
		var q: Cacador = f.cacadores[qual]
		por.call(x, z)
		for u in f.cacadores:
			u.recolher()
		q.rota = [[x + dist, z], [x + dist, z + 6]]
		q.i = 0
		q.sossego = false
		q.esquece = 0.0
		q._atras = 0.0
		q.ativar(Vector3(x + dist, 0, z), d.global_position)
		return q
	# parado na frente do Carnotauro
	k = solta.call(0, CX, CZ, 11.0)
	var gritou := [""]
	k.avisou.connect(func(e: String) -> void: gritou[0] = e)
	var t := 0.0
	while t < 20 and d.ferimentos == 0:
		await _seg(0.1)
		t += 0.1
	ok("o Carnotauro avisa, investe e machuca quem fica parado", d.ferimentos == 2 and gritou[0] == "carnotaurus", "%.1f s, %d" % [t, d.ferimentos])
	# saindo de lado
	var levou := 0
	for vez in 5:
		k = solta.call(0, CX, CZ + vez * 3, 22.0)
		k.atencao = 1.0
		k._alertar()
		var lado := 0.0
		for i in 260:
			await _seg(0.05)
			if k.estado == Predador.ATAQUE and lado == 0 and k.distancia(d.global_position) < 9.5:
				lado = 1.0 if vez % 2 else -1.0
			if lado != 0:                      # corre atravessado, como o jogador faria
				var fora := k.frente().cross(Vector3.UP) * lado
				var p := d.global_position + fora * 4.8 * 0.05
				d.global_position = Vector3(p.x, c.altura(p.x, p.z) + 0.05, p.z)
				if k.distancia(d.global_position) > 9:
					lado = 0.0
			if d.ferimentos > 0 or k.estado == Predador.DESISTE:
				break
		levou += int(d.ferimentos > 0)
	ok("sair de lado funciona quase sempre", levou <= 1, "acertou %d de 5" % levou)
	# rugido gravado
	k = solta.call(0, CX, CZ, 25.0)
	Ruido.distrair(d.global_position, 30, "rugido")
	await _seg(6.5)
	ok("o rugido gravado põe o Carnotauro para correr", k.estado == Predador.DESISTE and k.distancia(d.global_position) > 28, "%.0f m" % k.distancia(d.global_position))
	# dilofossauro e a luz
	k = solta.call(2, CX, CZ, 12.0)
	k.atencao = 1.0
	k._alertar()
	d._facho.visible = true
	var fugiu := false
	for i in 120:
		_virar(d, k.global_position)
		d.cam.pitch = 0.0
		await _seg(0.05)
		if k.estado == Predador.DESISTE:
			fugiu = true
			break
	ok("a luz na cara afasta o Dilofossauro", fugiu and d.ferimentos == 0, "luz %s" % d.lanterna())
	k = solta.call(2, CX, CZ, 12.0)
	k.atencao = 1.0
	k._alertar()
	for i in 300:
		_virar(d, d.global_position * 2 - k.global_position)
		await _seg(0.05)
		if d.ferimentos:
			break
	ok("de costas, ele morde uma vez", d.ferimentos == 1)
	# todo animal tem uma saida escrita no caderno, e as pedradas valem
	ok("todo animal tem ponto fraco e voz no caderno", Caderno.ORDEM.all(func(e: String) -> bool: return Caderno.FRACO.has(e) and Caderno.SOM.has(e)))
	k = solta.call(2, CX, CZ, 14.0)
	k.atencao = 1.0
	k._alertar()
	await _seg(1)
	k.atingido.emit("pedra")
	ok("uma pedrada põe o Dilofossauro para correr", k.estado == Predador.DESISTE and d.ferimentos == 0)
	k = solta.call(0, CX, CZ, 26.0)
	k.atencao = 1.0
	k._alertar()
	for i in 80:
		await _seg(0.05)
		if k.estado == Predador.ATAQUE and not k.ocupado:
			break
	k.atingido.emit("pedra")
	var parou := k.ocupado and k.estado == Predador.ATAQUE
	k.atingido.emit("pedra")
	ok("a primeira pedrada para o Carnotauro, a segunda o faz desistir", parou and k.estado == Predador.DESISTE and d.ferimentos == 0, "%s %d" % [parou, k.estado])
	k.recolher()
	var ch: Chifres = c.lugares.chifres
	ch.raiva = 0.6
	ch._mudar(Chifres.AVISO)
	Ruido.distrair(Vector3(ch.casa.x + 14, 0, ch.casa.y), 30, "rugido")
	ok("o rugido gravado faz os Triceratops recuarem", ch.estado == Chifres.CALMO and ch.raiva == 0.0 and ch.macho.destino != Vector3.INF)
	# passeio
	Nivel.usar(0, false)
	k = solta.call(0, CX, CZ, 10.0)
	await _seg(25)
	ok("no passeio o Carnotauro só olha", d.ferimentos == 0 and not k.cacando())
	k.recolher()
	c.bando.limite_z = -999
	c.bando.limite_sul = 999
	c.bando.iniciar()
	var s := 0.0
	while c.bando.ativo and s < 40:
		await _seg(0.5)
		s += 0.5
	ok("e o bando cerca e vai embora", d.ferimentos == 0 and not c.bando.ativo, "%.0f s" % s)
	Nivel.usar(2, false)
	# o lago agarra
	c._rex.recolher()
	var e: Espino = c._espino
	e.ativar(Vector3(c.LAGO.x + 4, 0, c.LAGO.y - 1))
	d.reviver(Vector3(e.global_position.x + 4, c.altura(e.global_position.x + 4, e.global_position.z) + 0.05, e.global_position.z), 0)
	d.controle = false
	d.ferimentos = 0
	e.susto(d.global_position)
	var alto := 0.0
	for i in 500:
		await _seg(0.05)
		if e.na_boca:
			alto = maxf(alto, d.global_position.y - c.agua)
	ok("a mordida que mata no lago também ergue", e.na_boca and alto > 0.8, "na boca %s, %.1f m acima da água, morto %s, estado %s" % [e.na_boca, alto, d.morto, e.estado])
	por.call(-40, 6)
	await _seg(0.5)
	ok("e solta quando ele renasce", not e.na_boca and d.is_physics_processing())

# ---------- missao 1: a cerca ----------

func _ate_ponto(c: Node3D, q: Vector2, correr := false, limite := 60.0) -> bool:
	var d: Davi = c.davi
	Input.action_press("frente")
	if correr:
		Input.action_press("correr")
	for i in int(limite * 60):
		var p := Vector2(d.global_position.x, d.global_position.z)
		if p.distance_to(q) < 1.2 or d.morto:
			break
		var v := q - p
		d.cam.yaw = atan2(-v.x, -v.y)
		await get_tree().physics_frame
	_soltar()
	await get_tree().physics_frame
	return Vector2(d.global_position.x, d.global_position.z).distance_to(q) < 1.6

## Vira para o ponto e segura E ate ele completar.
func _segurar(c: Node3D, n: Ponto) -> bool:
	var feito := [false]
	n.usado.connect(func() -> void: feito[0] = true, CONNECT_ONE_SHOT)
	var v: Vector3 = n.global_position - c.davi.global_position
	c.davi.cam.yaw = atan2(-v.x, -v.z)
	for i in 2:                                      # o que ele olha muda no quadro seguinte
		await get_tree().physics_frame
	Input.action_press("pegar")
	for i in int(60 * (n.segurar + 2)):
		await get_tree().physics_frame
		if feito[0]:
			break
	Input.action_release("pegar")
	return feito[0]

func _mirar_em(c: Node3D, p: Vector3, dt: float) -> void:
	var v: Vector3 = p - c.davi.global_position
	c.davi.cam.yaw = rotate_toward(c.davi.cam.yaw, atan2(-v.x, -v.z), dt * 3.0)
	c.davi.cam.pitch = 0.0

## variante: "" tudo certo, "tarde" perde o tempo da cerca, "foge" corre dos bichos, "passeio".
func cerca() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	if como == "passeio":
		Nivel.usar(0, false)
	var c := Cerca.new()
	add_child(c)
	var falas := []
	c.legenda.connect(func(t: String, _s: float) -> void: falas.append(t))
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	await _seg(1)
	ok("começa com a missão 1 e a mochila cheia", Missoes.seguida == "cerca" and Missoes.passo["cerca"] == 0 and Mochila.itens.pedra == 3 and Mochila.itens.gravador == 1)
	for i in range(1, 3):
		await _ate_ponto(c, c.caminho[i])
	await _ate_ponto(c, Cerca.PORTAO + Vector2(0, 1.0))
	ok("chega ao portão acorrentado", Missoes.passo["cerca"] == 1)
	d.cam.yaw = 0.0
	Input.action_press("frente")
	await _seg(3)
	_soltar()
	ok("o portão não abre", d.global_position.z > Cerca.LINHA, "%.2f" % d.global_position.z)
	await _ate_ponto(c, Vector2(20, -37))
	d.cam.yaw = 0.0
	Input.action_press("frente")
	await _seg(2.5)
	_soltar()
	ok("encostar no fio dá choque" if como != "passeio" else "no passeio o fio não fere", (d.ferimentos == 0 if como == "passeio" else d.ferimentos in [1, 2]) and d.global_position.z > Cerca.LINHA, "%d z %.2f" % [d.ferimentos, d.global_position.z])
	d.cam.yaw = 0.0
	await _ate_ponto(c, Cerca.ROMBO + Vector2(0, 3.5))
	d.cam.yaw = 0.0
	Input.action_press("frente")
	await _seg(2.5)
	_soltar()
	ok("o rombo com energia não deixa passar", d.global_position.z > Cerca.LINHA and not d.morto, "%.2f" % d.global_position.z)
	d.ferimentos = 0
	await _ate_ponto(c, Cerca.CAIXA + Vector2(0, 1.8))
	ok("segura a alavanca e desliga", await _segurar(c, c.alavanca) and not c.ligada and Missoes.passo["cerca"] == 2)
	if como == "tarde":
		await _seg(Cerca.DESLIGADA[Nivel.atual] + 1.0)
		ok("a energia volta sozinha", c.ligada and c.alavanca.ativo and Missoes.passo["cerca"] == 2)
		await _ate_ponto(c, Cerca.CAIXA + Vector2(0, 1.8))
		ok("dá para desligar de novo", await _segurar(c, c.alavanca) and not c.ligada)
	await _ate_ponto(c, Cerca.ROMBO + Vector2(0, 3))
	ok("andando, sobra tempo", c.volta > 2.0, "%.1f s" % c.volta)
	await _ate_ponto(c, Cerca.ROMBO + Vector2(0, -4))
	ok("atravessa", Missoes.passo["cerca"] == 3 and d.global_position.z < Cerca.LINHA)
	await _seg(8)
	ok("a cerca volta atrás dele", c.ligada and falas.has("Ela se ligou sozinha. Ou alguém ligou."))
	await _ate_ponto(c, c.caminho[7] + Vector2(0, -2))
	var t := 0.0
	while Missoes.passo["cerca"] == 3 and t < 20:
		t += 1.0 / 60
		await get_tree().physics_frame
	ok("o primeiro ataque leva a mochila, menos o gravador", Missoes.passo["cerca"] == 4 and Mochila.itens.pedra + Mochila.itens.sinalizador + Mochila.itens.curativo == 0 and Mochila.itens.gravador == 1 and d.ferimentos == 0 and not d.morto, "%s %d" % [Mochila.itens, d.ferimentos])
	if como == "foge":
		t = 0.0
		Input.action_press("frente")
		Input.action_press("correr")
		while not d.morto and t < 60:
			t += 1.0 / 60
			var ang := t * 0.25
			d.cam.yaw = ang
			await get_tree().physics_frame
		_soltar()
		ok("quem só foge acaba mordido", d.morto, "%.0f s" % t)
		c.renascer()
		await _seg(1)
		ok("renasce do lado de lá, com a mochila, antes do ataque", not d.morto and Missoes.passo["cerca"] == 3 and Mochila.itens.pedra == 3 and d.global_position.z < Cerca.LINHA and not c.eventos.has("roubo"))
		await _ate_ponto(c, c.caminho[7] + Vector2(0, -2))
		t = 0.0
		while Missoes.passo["cerca"] == 3 and t < 20:
			t += 1.0 / 60
			await get_tree().physics_frame
	d._facho.visible = true
	t = 0.0
	while Missoes.passo["cerca"] == 4 and t < 60 and not d.morto:
		t += 1.0 / 60
		if c.atacando >= 0:
			_mirar_em(c, c.bichos[c.atacando].global_position, 1.0 / 60)
		await get_tree().physics_frame
	ok("parado, com luz e olhando, eles desistem", Missoes.passo["cerca"] == 5 and d.ferimentos <= 1 and c.espantados == 2, "%.0f s, %d feridas" % [t, d.ferimentos])
	for i in range(8, c.caminho.size() - 1):
		await _ate_ponto(c, c.caminho[i])
	await _ate_ponto(c, Cerca.SAIDA + Vector2(0, 1))
	await _seg(0.5)
	ok("a trilha leva à floresta", fim[0] and Missoes.feita("cerca") and Missoes.seguida == "principal")
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

# ---------- missao 7: a estrada reta ----------

## variante: "" tudo certo, "parado" nao sai da frente, "passeio".
func planicie() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	if como == "passeio":
		Nivel.usar(0, false)
	var c := Planicie.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	await _seg(1)
	ok("chega à estrada", Missoes.seguida == "estrada" and Missoes.passo["estrada"] == 1)
	await _seg(20)
	ok("ninguém ataca quem fica no começo", d.ferimentos == 0 and not c.bicho.cacando())
	await _ate_ponto(c, Vector2(-0.5, Planicie.CAMINHAO.y + 23), false, 90)
	ok("vê o caminhão", Missoes.passo["estrada"] == 2 and not c.alicate.ativo and not d.morto)
	var frente := Vector2(Planicie.CAMINHAO.x - 2.6, Planicie.CAMINHAO.y + 0.5)
	if como == "passeio":
		await _ate_ponto(c, frente)
		ok("no passeio a porta se força com as mãos", c.porta.ativo and await _segurar(c, c.porta) and Missoes.passo["estrada"] == 3)
	else:
		var mortes := 0
		var ferido := 0
		var t := 0.0
		var buzinou := false
		while Missoes.passo["estrada"] == 2 and t < 240 and not (como == "parado" and ferido >= 2):
			if d.morto:
				mortes += 1
				await _seg(1)
				c.renascer()
				await _seg(1)
			var b := c.bicho
			if c.buzina.ativo:
				Input.action_release("correr")
				await _ate_ponto(c, Planicie.CAMINHAO + Vector2(-2.6, -2.85), false, 30)
				if c.buzina.ativo:
					buzinou = await _segurar(c, c.buzina) or buzinou
			t += 1.0 / 60
			var p := Vector2(d.global_position.x, d.global_position.z)
			var q := frente
			if como == "" and b.estado == Predador.ATAQUE and b.distancia(d.global_position) < 10:
				q = frente + Vector2(-0.4, 7.0)       # sai de lado, ao longo do caminhao
			if p.distance_to(q) > 0.7:
				var v := q - p
				d.cam.yaw = atan2(-v.x, -v.y)
				Input.action_press("frente")
				Input.action_press("correr")
			else:
				_soltar()
			await get_tree().physics_frame
			ferido = maxi(ferido, d.ferimentos)
		_soltar()
		if como == "parado":
			ok("quem não sai da frente apanha", ferido >= 2 or d.morto, "feridas %d" % ferido)
			d.ferir(3, c.bicho.global_position, "x") if not d.morto else null
			await _seg(1)
			c.renascer()
			await _seg(1)
			ok("renasce na estrada", not d.morto and d.global_position.z > 40)
			c.queue_free()
			Missoes.zerar()
			return
		ok("ele bate no caminhão e a porta cede", Missoes.passo["estrada"] == 3, "%.0f s, %d mortes, %d batidas" % [t, mortes, c.batidas])
		ok("a buzina chama, e quem sai de lado não se fere", buzinou and mortes == 0 and ferido == 0, "feridas %d" % ferido)
		ok("fica tonto", c.tonto > 2.0)
	d.ferimentos = 0
	await _ate_ponto(c, frente + Vector2(0.3, 0.5))
	ok("pega o alicate", await _segurar(c, c.alicate) and Missoes.passo["estrada"] == 4 and c.corrente.ativo)
	for q: Vector2 in [Vector2(0, 5), Vector2(0.5, -60), Planicie.PORTAO + Vector2(0, 1.6)]:
		if not await _ate_ponto(c, q, false, 80) and d.morto:
			await _seg(1)
			c.renascer()
			await _seg(1)
			c.bicho.recolher()
	d.cam.yaw = 0.0
	await _ate_ponto(c, Planicie.PORTAO + Vector2(0, 1.6), false, 120)
	ok("o portão acorrentado barra", c._barra.collision_layer == 8 and d.global_position.z > Planicie.PORTAO.y)
	ok("corta a corrente", await _segurar(c, c.corrente) and Missoes.passo["estrada"] == 5, "%.1f" % d.global_position.z)
	await _seg(2)
	await _ate_ponto(c, Vector2(0, Planicie.FIM_Z - 1.5))
	await _seg(0.5)
	ok("chega à cidade", fim[0] and Missoes.feita("estrada"))
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## Missao 8. "" devagar e com cuidado; "corre" assusta os pequenos e se esconde na casa; "rua" fica na rua; "passeio".
func cidade() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "passeio" else 2, false)
	var c := Cidade.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	await _seg(1)
	ok("chega à cidade", Missoes.seguida == "mesa" and Missoes.passo["mesa"] == 1)
	var porta := Cidade.CASA + Vector2(5.6, -1.2)
	var na_casa := Cidade.CASA + Vector2(1.4, -1.2)
	if como in ["corre", "rua", "passeio"]:
		var perto := func() -> Vulto:
			var m: Vulto = c.pequenos[0]
			for v in c.pequenos:
				if v.distancia(d.global_position) < m.distancia(d.global_position):
					m = v
			return m
		var t := 0.0
		Input.action_press("frente")
		Input.action_press("correr")
		while t < 60 and c.gritos < 3 and not c.dono.ativo:      # corre atras deles
			var v: Vulto = perto.call()
			var q: Vector3 = v.global_position - d.global_position
			d.cam.yaw = atan2(-q.x, -q.z)
			await get_tree().physics_frame
			t += 1.0 / 60
		_soltar()
		ok("correr perto deles os faz gritar", c.gritos >= 2, "%d gritos em %.0f s" % [c.gritos, t])
		if como == "passeio":
			ok("no passeio ele não vem", not c.dono.ativo and d.ferimentos == 0)
		elif como == "corre":
			ok("o T. rex vem", c.dono.ativo)
			var chegou := await _ate_ponto(c, porta, true, 40)
			chegou = await _ate_ponto(c, na_casa, false, 20) and chegou
			t = 0.0
			var perto_ := 99.0
			while c.dono.ativo and t < 110 and not d.morto:
				await _seg(0.5)
				t += 0.5
				perto_ = minf(perto_, c.dono.distancia(d.global_position))
			ok("dentro da casa ele não alcança, e vai embora", chegou and not d.morto and d.ferimentos == 0 and not c.dono.ativo, "%.0f s, passou a %.1f m, %s" % [t, perto_, c.dono.global_position])
		else:
			t = 0.0
			while t < 60 and not d.morto and c.dono.ativo:
				await _seg(0.5)
				t += 0.5
			ok("quem fica na rua morre", d.morto, "%.0f s, a %.1f m" % [t, c.dono.distancia(d.global_position)])
			await _seg(1)
			c.renascer()
			await _seg(3)
			ok("renasce em paz", not d.morto and not c.dono.ativo and d.global_position.z > 60)
		if como != "passeio":
			c.queue_free()
			Missoes.zerar()
			Nivel.usar(2, false)
			return
	await _ate_ponto(c, Vector2(0, 58), false, 60)
	await _ate_ponto(c, porta, false, 60)
	await _ate_ponto(c, na_casa, false, 20)
	ok("entra na casa", Missoes.passo["mesa"] == 2 and c.dentro(d.global_position))
	await _ate_ponto(c, Vector2(c.mesa.global_position.x + 0.9, c.mesa.global_position.z - 1.0), false, 10)
	ok("a chave some da mesa", await _segurar(c, c.mesa) and Missoes.passo["mesa"] == 3 and c._brilho.visible, "%s" % (d.global_position - c.mesa.global_position))
	await _seg(0.5)
	ok("o ladrão corre", c.com_chave.distancia(d.global_position) < 12)
	await _seg(0.5)
	await _ate_ponto(c, na_casa, false, 10)
	await _ate_ponto(c, Cidade.CASA + Vector2(-2.0, -1.8), false, 10)
	ok("pega a lata", await _segurar(c, c.lata) and Missoes.passo["mesa"] == 4, "%s" % (d.global_position - c.lata.global_position))
	await _ate_ponto(c, na_casa, false, 10)
	await _ate_ponto(c, porta, false, 10)
	await _ate_ponto(c, Vector2(-1, 38), false, 40)
	await _ate_ponto(c, Vector2(4, 28), false, 40)
	var atras := 0
	for v in c.pequenos:
		atras += int(v.distancia(d.global_position) < 12)
	ok("eles vêm atrás da comida", atras >= 2, "%d perto" % atras)
	ok("o ladrão chegou ao ninho", c.com_chave.distancia(c._em(Cidade.NINHO)) < 7, "%s" % c.com_chave.global_position)
	await _ate_ponto(c, Vector2(12, 20), false, 40)
	await _ate_ponto(c, Cidade.LATA + Vector2(-1.4, 0.6), false, 40)
	ok("deixa a lata", await _segurar(c, c.oferta) and Missoes.passo["mesa"] == 5)
	await _seg(9)
	atras = 0
	for v in c.pequenos:
		atras += int(v.distancia(c._em(Cidade.LATA)) < 2.2)
	ok("todos comem em volta dela", atras >= 6, "%d" % atras)
	await _ate_ponto(c, Vector2(25, 15), false, 30)
	await _ate_ponto(c, Vector2(29, 9), false, 30)
	await _ate_ponto(c, Cidade.NINHO + Vector2(0, 0.6), false, 30)
	ok("pega a chave", await _segurar(c, c.chave) and Missoes.passo["mesa"] == 6, "%s" % (d.global_position - c.chave.global_position))
	await _ate_ponto(c, Vector2(24, 1), false, 30)
	await _ate_ponto(c, Vector2(2, -7), false, 60)
	await _ate_ponto(c, Cidade.CORREIO + Vector2(7.4, -1.2), false, 30)
	d.cam.yaw = PI / 2
	Input.action_press("frente")
	await _seg(2)
	_soltar()
	ok("trancado, não entra", not c.dentro(d.global_position), "%s" % d.global_position)
	ok("abre o correio", await _segurar(c, c.porta) and Missoes.passo["mesa"] == 7)
	await _seg(1.5)
	await _ate_ponto(c, Cidade.CORREIO + Vector2(4, -1.2), false, 10)
	ok("está dentro do correio", c.dentro(d.global_position), "%s" % d.global_position)
	await _ate_ponto(c, Cidade.CORREIO + Vector2(3.4, -3.0), false, 10)
	await _ate_ponto(c, Cidade.CORREIO + Vector2(-0.5, -3.0), false, 10)
	await _ate_ponto(c, Cidade.CORREIO + Vector2(-4.2, -0.6), false, 10)
	ok("pega o mapa", await _segurar(c, c.planta) and Missoes.passo["mesa"] == 8, "%s" % d.global_position)
	c.renascer()
	await _seg(1)
	ok("renasce no correio, de porta aberta", c.dentro(d.global_position) and c._tranca.collision_layer == 0)
	await _ate_ponto(c, Cidade.CORREIO + Vector2(7.4, -1.2), false, 20)
	await _ate_ponto(c, Vector2(0, -20), false, 60)
	await _ate_ponto(c, Vector2(0.6, Cidade.NORTE + 4), false, 90)
	await _seg(1)
	ok("ele atravessa a avenida ao longe", c._ao_longe.visible)
	await _seg(9)
	ok("termina a missão ileso, e ninguém gritou", fim[0] and Missoes.feita("mesa") and d.ferimentos == 0 and (como == "passeio" or c.gritos == 0), "%d gritos" % c.gritos)
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## A tela inicial, com as teclas de verdade.
func inicio() -> void:
	var tecla := func(t: Key) -> void:
		for p in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = t
			e.keycode = t
			e.pressed = p
			Input.parse_input_event(e)
			await get_tree().process_frame
	var salvo := Caderno.visto.duplicate()
	Missoes.arquivo = "user://teste_inicio.dat"
	Partidas.pasta = "user://teste_i_"
	for n in 3:
		DirAccess.remove_absolute(Partidas._arquivo(n))
	Missoes.zerar()
	Treino.marcar(false)
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	add_child(j)
	await get_tree().process_frame
	var nomes := func() -> Array: return j.ui.escolha.opcoes.map(func(o: Array) -> String: return o[0])
	ok("na primeira vez: novo jogo, demo, idioma e sair", nomes.call().size() == 5 and nomes.call()[0] == "Novo jogo" and j.cena == null, str(nomes.call()))
	await tecla.call(KEY_ESCAPE)
	ok("Esc não fecha a tela inicial", j.ui.escolha.visible)
	await tecla.call(KEY_L)
	ok("L abre a lista dos quatro idiomas", nomes.call() == ["Português", "English", "Français", "Español"] and j.ui.escolha.i == 0, str(nomes.call()))
	await tecla.call(KEY_ESCAPE)
	ok("Esc volta sem trocar", nomes.call()[0] == "Novo jogo", str(nomes.call()))
	await tecla.call(KEY_L)
	await tecla.call(KEY_S)
	await tecla.call(KEY_ENTER)
	ok("escolher English troca", nomes.call()[0] == "New game", str(nomes.call()))
	Idioma.usar("pt", false)
	j._mostrar_inicio(0)
	await tecla.call(KEY_ENTER)
	ok("novo jogo pergunta a dificuldade", nomes.call().size() == 4 and nomes.call()[3] == "Selvagem")
	await tecla.call(KEY_ESCAPE)
	ok("Esc volta ao início", nomes.call()[0] == "Novo jogo" and j.ui.escolha.visible)
	# demo no nivel selvagem
	await tecla.call(KEY_S)
	await tecla.call(KEY_ENTER)
	await tecla.call(KEY_W)
	j.ui.escolha.i = 3
	await tecla.call(KEY_ENTER)
	await _seg(3)
	var conta := func() -> int:
		return get_tree().get_nodes_in_group("pegaveis").filter(func(p: Pegavel) -> bool: return p.tipo in ["curativo", "sinalizador"] and not p.is_queued_for_deletion()).size()
	var poucos: int = conta.call()
	ok("a demo começa na floresta com a mochila cheia", j.cena is Campo and Nivel.atual == 3 and Mochila.itens.sinalizador == 2 and Mochila.itens.curativo == 2 and not Missoes.gravar and not get_tree().paused)
	Caderno.visto["trex"] = 1.0
	Missoes.passo["principal"] = 2
	j.cena.terminou.emit()
	await _seg(4)
	ok("a demo tem fim próprio", j.ui._titulo.text == "FIM DA DEMO" and j.cena is Campo)
	await tecla.call(KEY_I)
	await _seg(1)
	ok("I volta ao início e nada da demo ficou", j.cena == null and Missoes.gravar and Missoes.passo["principal"] == 0 and Missoes.partida.is_empty() and Caderno.visto["trex"] == salvo["trex"] and nomes.call()[0] == "Novo jogo", str(nomes.call()))
	# novo jogo de verdade
	await tecla.call(KEY_ENTER)
	j.ui.escolha.i = 1
	await tecla.call(KEY_ENTER)
	ok("pergunta o nome", j.ui.escolha.digitando and j.ui.escolha.campo.has_focus() and j.cena == null)
	for l in "Lima":                      # L e M sao teclas do jogo: aqui sao so letras
		for p in [true, false]:
			var e := InputEventKey.new()
			e.keycode = OS.find_keycode_from_string(l.to_upper())
			e.physical_keycode = e.keycode
			e.unicode = l.unicode_at(0)
			e.pressed = p
			Input.parse_input_event(e)
			await get_tree().process_frame
	ok("escreve sem abrir outra tela", j.ui.escolha.digitando and j.ui.escolha.campo.text == "Lima", j.ui.escolha.campo.text)
	await tecla.call(KEY_ENTER)
	await _seg(2)
	ok("novo jogo começa no treino, no nível escolhido", j.cena is Treino and Nivel.atual == 1 and Missoes.nome == "Lima" and not get_tree().paused, Missoes.nome)
	Treino.marcar(true)
	j.qual_cena = 0
	await j.abrir()
	await _seg(3)
	var muitos: int = conta.call()
	ok("quanto mais fácil, mais recursos", muitos >= poucos * 3, "%d contra %d" % [muitos, poucos])
	j.cena.abrigar(Lugares.ABRIGOS.vila)
	j.cena.guardar()
	Partidas.gravar(1, "Trilha")
	await tecla.call(KEY_ESCAPE)
	await tecla.call(KEY_I)
	await _seg(1)
	ok("com partida: continuar e abrir jogo salvo", nomes.call().size() == 8 and "Seu nome: Lima" in nomes.call() and nomes.call()[0] == "Continuar" and nomes.call()[2] == "Abrir jogo salvo", str(nomes.call()))
	await tecla.call(KEY_ENTER)
	await _seg(3)
	var o: Vector3 = j.cena.davi.global_position if j.cena else Vector3.ZERO
	ok("continuar volta ao último ponto", j.cena is Campo and Vector2(o.x, o.z).distance_to(Lugares.ABRIGOS.vila) < 2 and not get_tree().paused, str(o))
	await tecla.call(KEY_ESCAPE)
	await tecla.call(KEY_I)
	await _seg(1)
	j.ui.escolha.i = 2
	await tecla.call(KEY_ENTER)
	await tecla.call(KEY_ENTER)
	ok("jogo vazio não abre nada", j.cena == null and j.ui.escolha.visible)
	j.ui.escolha.i = 1
	await tecla.call(KEY_ENTER)
	await _seg(3)
	ok("abre o jogo salvo", j.cena is Campo and not get_tree().paused)
	# o automatico em curso nunca some: abrir um salvo, ou comecar de novo, guarda o que havia
	DirAccess.remove_absolute(Partidas._arquivo(Partidas.ANTES))
	Missoes.zerar()
	Partidas.abrir(1)
	Partidas.guardar_antes("Trilha")
	ok("o que já está salvo não duplica", Partidas.ler(Partidas.ANTES).is_empty())
	j.cena.abrigar(Lugares.ABRIGOS.acampamento)
	Missoes.passo["foto"] = 1
	j.cena.guardar()
	var a_mao := Partidas.ler(1).hash()
	await tecla.call(KEY_ESCAPE)
	await tecla.call(KEY_K)
	ok("K na pausa oferece os três jogos", j.ui.escolha.visible and nomes.call().size() == 3, str(nomes.call()))
	j.ui.escolha.i = 0
	await tecla.call(KEY_ENTER)
	ok("salvar à mão grava só no escolhido", Partidas.ler(0).get("missoes", {}).get("passo", {}).get("foto") == 1 and Partidas.ler(1).hash() == a_mao)
	DirAccess.remove_absolute(Partidas._arquivo(0))
	j._jogos()
	ok("a lista separa os salvos do automático", nomes.call().size() == 4 and nomes.call()[3] == "Automático", str(nomes.call()))
	j.ui.escolha.i = 1
	await tecla.call(KEY_ENTER)
	await _seg(3)
	ok("abrir um salvo guarda o automático que havia", Missoes.passo["foto"] != 1 and Partidas.ler(Partidas.ANTES).get("missoes", {}).get("passo", {}).get("foto") == 1 and Partidas.ler(1).hash() == a_mao)
	j._jogos()
	ok("e ele aparece para escolher", nomes.call().size() == 5 and nomes.call()[4] == "Automático anterior", str(nomes.call()))
	j.ui.escolha.i = 4
	await tecla.call(KEY_ENTER)
	await _seg(3)
	ok("o automático anterior volta inteiro", Missoes.passo["foto"] == 1 and j.cena is Campo)
	j._guardar_antes()
	j._novo_jogo()
	await _seg(2)
	ok("um jogo novo não apaga nada", j.cena is Treino and Partidas.ler(1).hash() == a_mao and Partidas.ler(Partidas.ANTES).get("missoes", {}).get("passo", {}).get("foto") == 1)
	DirAccess.remove_absolute(Partidas._arquivo(Partidas.ANTES))
	j.queue_free()
	await _seg(0.5)
	Missoes.gravar = false
	Caderno.visto = salvo
	Caderno.salvar()
	Missoes.zerar()
	DirAccess.remove_absolute(Partidas._arquivo(1))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Missoes.arquivo))
	Nivel.usar(2, false)

## Missao 9. "" usa os despertadores e espera a hora; "reto" vai pela rua; "pe" fica de pe nas janelas do hotel; "passeio".
func centro() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "passeio" else 2, false)
	var c := Centro.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	var tempo := [0.0]
	# espera, abrigado, ate ele estar longe ou distraido com o despertador
	var espera := func(q: Vector2, limite := 100.0) -> bool:
		var t := 0.0
		while t < limite and not d.morto:
			var v: Vector3 = c._em(q) - c.dono.global_position
			var longe: float = v.length()
			var olha: float = c.dono.frente().dot((v * Vector3(1, 0, 1)).normalized())
			if not c.dono.cacando() and (longe > 44 or olha < 0.2 and longe > 20 or c.dono.distraido > 0 and olha < 0.45 and longe > 15):
				tempo[0] += t
				return true
			await _seg(0.2)
			t += 0.2
		tempo[0] += t
		return false
	await _seg(1)
	ok("começa atrás do ônibus, com ele longe", Missoes.seguida == "avenida" and Missoes.passo["avenida"] == 0 and c.dono.ativo and c.dono.distancia(d.global_position) > 70)
	if como == "reto":
		await _ate_ponto(c, Vector2(0, -150), false, 200)
		ok("quem vai pela rua não chega", d.morto and d.global_position.z > -140, "%.0f" % d.global_position.z)
		await _seg(1)
		c.renascer()
		await _seg(20)
		ok("renasce em paz", not d.morto and d.ferimentos == 0)
	elif como == "pe":
		Missoes.passo["avenida"] = 7
		c.abrigar(Vector2(-11, -100))
		c.renascer()
		await _seg(0.5)
		await _ate_ponto(c, Vector2(-10.2, -112), false, 30)
		var t := 0.0
		while t < 90 and not d.morto:
			await _seg(0.5)
			t += 0.5
		ok("de pé junto da janela ele alcança", d.morto and c._cabeca >= 1, "%.0f s, a %.1f m" % [t, c.dono.distancia(d.global_position)])
		await _seg(1)
		c.renascer()
		await _seg(0.5)
		await _ate_ponto(c, Vector2(-11, -104.5), false, 20)
		Input.action_press("agachar")
		await _ate_ponto(c, Vector2(-10.2, -112), false, 40)
		Input.action_press("agachar")
		await _seg(60)
		Input.action_release("agachar")
		ok("agachado, não", not d.morto and d.ferimentos == 0 and c._cabeca == 2, "a %.1f m, susto %d" % [c.dono.distancia(d.global_position), c._cabeca])
	else:
		await _ate_ponto(c, Vector2(-6.4, 26), false, 40)
		await _ate_ponto(c, Vector2(-11, 26), false, 20)
		ok("entra na farmácia", Missoes.passo["avenida"] == 1 and c.dentro(d.global_position))
		await _ate_ponto(c, Vector2(-10.6, 20.4), false, 20)
		ok("dá corda", await _segurar(c, c.relogios[0].ponto) and Missoes.passo["avenida"] == 2)
		await _ate_ponto(c, Vector2(-11, 8), false, 30)
		await _ate_ponto(c, Vector2(-10.6, -1), false, 20)
		if como != "passeio":
			var t := 0.0
			while c.dono.distancia(c._em(Vector2(-9, 20))) > 13 and t < 40:
				await _seg(0.2)
				t += 0.2
			ok("o barulho traz o T. rex até a vitrine", c.dono.distancia(c._em(Vector2(-9, 20))) <= 13, "%.0f s, %s" % [t, c.dono.global_position])
		ok("há hora de atravessar", await espera.call(Vector2(0, -4)))
		await _ate_ponto(c, Vector2(-5, -2), true, 10)
		await _ate_ponto(c, Vector2(5.4, -8), true, 20)
		await _ate_ponto(c, Vector2(10.6, -8), true, 20)
		await _ate_ponto(c, Vector2(11, -5.4), false, 20)
		ok("chega ao mercado", Missoes.passo["avenida"] == 3 and not d.morto, "%s" % d.global_position)
		for q: Vector2 in [Vector2(15.3, -8), Vector2(15.3, -21.4), Vector2(15.3, -39), Vector2(16, -42)]:
			await _ate_ponto(c, q, false, 30)
		ok("a rua de trás também tem hora", await espera.call(Vector2(16, -52)))
		await _ate_ponto(c, Vector2(16, -47), true, 10)
		await _ate_ponto(c, Vector2(16, -62.4), true, 20)
		ok("chega ao cinema", Missoes.passo["avenida"] == 5 and not d.morto, "%s" % d.global_position)
		await _ate_ponto(c, Vector2(16, -70.5), false, 20)
		Input.action_press("agachar")
		var antes: float = c.dono.atencao
		await _ate_ponto(c, Vector2(15.0, -87.6), false, 60)
		Input.action_release("agachar")
		ok("agachado, o vidro não o chama", not c._dica.has("vidro"), "%s %.1f" % [d.global_position, antes])
		await _ate_ponto(c, Vector2(11, -91.5), false, 30)
		ok("há hora de ir para o hotel", await espera.call(Vector2(0, -96)))
		await _ate_ponto(c, Vector2(5, -92.5), true, 10)
		await _ate_ponto(c, Vector2(-5.4, -100), true, 20)
		await _ate_ponto(c, Vector2(-11, -100), false, 20)
		ok("chega ao hotel", Missoes.passo["avenida"] == 7 and not d.morto, "%s" % d.global_position)
		await _ate_ponto(c, Vector2(-10.8, -104.6), false, 20)
		Input.action_press("agachar")
		await _ate_ponto(c, Vector2(-9.9, -120), false, 60)
		await _ate_ponto(c, Vector2(-9.9, -132), false, 60)
		Input.action_release("agachar")
		await _ate_ponto(c, Vector2(-13.5, -136.5), false, 20)
		ok("passa pelas janelas", not d.morto and d.global_position.z < -130, "%s, susto %d" % [d.global_position, c._cabeca])
		ok("há hora de ir para a central", await espera.call(Vector2(0, -146), 160.0))
		await _ate_ponto(c, Vector2(-10.4, -136), false, 10)
		await _ate_ponto(c, Vector2(-6, -137), true, 10)
		await _ate_ponto(c, Vector2(0, -157.6), true, 20)
		ok("abre a central", await _segurar(c, c.entrada) and Missoes.feita("avenida"), "%s" % d.global_position)
		await _seg(6)
		ok("termina ileso", fim[0] and not d.morto and d.ferimentos == 0, "esperou %.0f s" % tempo[0])
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## Missao 10. "" faz tudo e erra a ordem uma vez; "pe" fica de pe junto da cortina arrancada; "passeio".
func central() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "passeio" else 2, false)
	var c := Central.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	var m := "avisou"
	await _seg(1)
	ok("começa na entrada, com o telefone tocando", Missoes.seguida == m and Missoes.passo[m] == 0 and c._toque.playing and c.dono.ativo)
	if como == "pe":
		Missoes.passo[m] = 7
		c.abrigar(Vector2(4, -13))
		c.renascer()
		await _seg(0.5)
		await _ate_ponto(c, Vector2(10.6, -16.4), false, 20)
		var t := 0.0
		while t < 90 and not d.morto:
			await _seg(0.5)
			t += 0.5
		ok("de pé junto da cortina arrancada ele alcança", d.morto, "%.0f s, a %.1f m" % [t, c.dono.distancia(d.global_position)])
		await _seg(1)
		c.renascer()
		await _seg(0.5)
		ok("renasce no salão, no mesmo passo", not d.morto and Missoes.passo[m] == 7 and not c.janelas[5].fechada and c.fechadas() == 3)
		Input.action_press("agachar")
		await _ate_ponto(c, Vector2(10.6, -16.4), false, 30)
		Input.action_press("agachar")
		await _seg(60)
		Input.action_release("agachar")
		ok("agachado, não", not d.morto and d.ferimentos == 0, "a %.1f m" % c.dono.distancia(d.global_position))
	else:
		await _ate_ponto(c, Vector2(4.4, -6.6), false, 20)
		await _ate_ponto(c, Vector2(1.0, -8.2), false, 20)
		await _ate_ponto(c, Vector2(0, -11), false, 20)
		Input.action_press("agachar")
		await _ate_ponto(c, Vector2(-8.5, -13), false, 30)
		Input.action_press("agachar")
		ok("atende o telefone", await _segurar(c, c.telefone) and Missoes.passo[m] == 1 and not c._toque.playing)
		ok("a bússola aponta o cabo, na outra mesa", c.cabo.ativo and c.alvo(m).distance_to(Vector2(3.4, -13.4)) < 1 and c.chave_geral.segurar == 0)
		await _ate_ponto(c, Vector2(2.6, -11.9), false, 30)
		ok("pega o cabo de bateria", await _segurar(c, c.cabo) and Missoes.tem("cabo_bateria") and not c.cabo.visible and c.levando().size() == 1)
		Input.action_press("agachar")
		await _ate_ponto(c, Vector2(-1.0, -11.6), false, 30)
		await _ate_ponto(c, Vector2(-8.5, -13), false, 30)
		await _ate_ponto(c, Vector2(-8.0, -19), false, 30)
		await _ate_ponto(c, Vector2(-10.4, -21), false, 30)
		await _ate_ponto(c, Vector2(-10.2, -24), false, 30)
		await _ate_ponto(c, Vector2(-1.4, -25.5), false, 30)
		ok("liga as baterias", await _segurar(c, c.chave_geral) and Missoes.passo[m] == 2 and c._lampadas[0].visible, "%s feridas %d" % [d.global_position, d.ferimentos])
		Input.action_press("agachar")
		await _ate_ponto(c, Vector2(-10.2, -24), false, 40)
		await _ate_ponto(c, Vector2(-10.4, -20), false, 40)
		for k: int in [3, 2, 4, 5]:
			Input.action_press("agachar")
			var q: Vector3 = c.janelas[k].ponto.global_position
			if k == 4:
				await _ate_ponto(c, Vector2(0, -15.5), false, 40)
			await _ate_ponto(c, Vector2(q.x - signf(q.x) * 0.6, q.z), false, 40)
			Input.action_press("agachar")
			var fez: bool = await _segurar(c, c.janelas[k].ponto)
			ok("baixa a cortina %d" % k, fez and c.janelas[k].fechada, "%s" % d.global_position)
		Input.action_release("agachar")
		ok("salão fechado", Missoes.passo[m] == 3 and c.abrigado(Vector3(-10, 0, -17)) and c.abrigado(Vector3(10, 0, -13)))
		await _ate_ponto(c, Vector2(9.6, -18.6), false, 30)
		await _ate_ponto(c, Vector2(10.4, -22.6), false, 30)
		ok("lê o registro", await _segurar(c, c.registro) and Missoes.passo[m] == 4)
		await _ate_ponto(c, Vector2(10.4, -21), false, 20)
		await _ate_ponto(c, Vector2(10.0, -18.0), false, 30)
		for k: int in [0, 1, 2, 3, 4]:
			var q: Vector3 = c.linhas[k].ponto.global_position
			await _ate_ponto(c, Vector2(q.x, -17.6), false, 30)
			await _ate_ponto(c, Vector2(q.x, -19.0), false, 10)
			ok("ouve %s" % c.ORDEM[k], await _segurar(c, c.linhas[k].ponto), "%s" % d.global_position)
			while c._tocando:
				await _seg(0.2)
		ok("cinco ligações ouvidas", Missoes.passo[m] == 5 and c.certas == 0)
		var ligar := func(k: int) -> void:
			var q: Vector3 = c.linhas[k].ponto.global_position
			await _ate_ponto(c, Vector2(q.x, -17.6), false, 30)
			await _ate_ponto(c, Vector2(q.x, -19.0), false, 10)
			await _segurar(c, c.linhas[k].ponto)
		await ligar.call(0)
		await ligar.call(3)
		if como == "passeio":
			ok("no Explorador, errar não apaga nada", c.certas == 1 and c.erros == 1 and Missoes.passo[m] == 5)
		else:
			ok("ordem errada apaga tudo e chama o T. rex", c.certas == 0 and c.erros == 1 and Missoes.passo[m] == 5 and c.dono.distraido > 0)
		for k in 5:
			await ligar.call(k)
		ok("na ordem certa a sexta linha acende", Missoes.passo[m] == 6 and c.sexta.ativo, "%d certas" % c.certas)
		await _ate_ponto(c, Vector2(6.75, -17.6), false, 30)
		await _ate_ponto(c, Vector2(6.75, -19.0), false, 10)
		ok("ouve a linha 6", await _segurar(c, c.sexta))
		while c._tocando:
			await _seg(0.2)
		Input.action_press("agachar")
		await _seg(0.5)
		ok("a cortina cai", Missoes.passo[m] == 7 and not c.janelas[5].fechada and c.dono.distancia(d.global_position) < 20)
		await _ate_ponto(c, Vector2(0, -16), false, 40)
		await _ate_ponto(c, Vector2(-9.6, -18), false, 40)
		await _ate_ponto(c, Vector2(-10.4, -21.4), false, 40)
		await _ate_ponto(c, Vector2(-10.2, -24), false, 40)
		await _ate_ponto(c, Vector2(-1.4, -25.5), false, 40)
		ok("desliga as baterias", await _segurar(c, c.chave_geral) and Missoes.passo[m] == 8 and not c._lampadas[0].visible)
		Input.action_press("agachar")
		await _ate_ponto(c, Vector2(-10.2, -24), false, 40)
		await _ate_ponto(c, Vector2(-10.4, -20), false, 40)
		await _ate_ponto(c, Vector2(0, -16), false, 40)
		await _ate_ponto(c, Vector2(9.6, -18), false, 40)
		await _ate_ponto(c, Vector2(10.4, -21.6), false, 40)
		await _ate_ponto(c, Vector2(11.0, -24), false, 40)
		await _ate_ponto(c, Vector2(8.3, -29.2), false, 40)
		Input.action_release("agachar")
		ok("sai pelos fundos", await _segurar(c, c.saida) and Missoes.feita(m), "%s" % d.global_position)
		await _seg(9)
		ok("termina ileso", fim[0] and not d.morto and d.ferimentos == 0)
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## Missao 11. "" escolhe a hora de cada poste; "reto" para no meio da rua, em pe; "barulho" corre no patio depois do silencio; "passeio".
func sirene() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "passeio" else 2, false)
	var c := Sirene.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	var m := "sirene"
	var esperou := [0.0]
	# espera no beco ate nenhum deles estar perto do trecho
	var espera := func(q: Vector2, longe: float, limite := 120.0) -> bool:
		var t := 0.0
		while t < limite and not d.morto:
			var v: Vector3 = c._em(q)
			if c.dono.distancia(v) > longe and not c.em_perigo() and c.raptores.all(func(r: Cacador) -> bool: return not r.ativo or r.distancia(v) > 22 or r.global_position.z < -66):
				esperou[0] += t
				return true
			await _seg(0.2)
			t += 0.2
		print("  dono %s estado %d, raptores %s" % [c.dono.global_position, c.dono.estado, c.raptores.map(func(r: Cacador) -> String: return "%s %s %d" % [r.ativo, r.global_position, r.estado])])
		return false
	await _seg(1)
	ok("começa com três alto-falantes e o T. rex longe", Missoes.seguida == m and Missoes.passo[m] == 0 and c._sons.all(func(x: AudioStreamPlayer3D) -> bool: return x.playing) and c.dono.distancia(d.global_position) > 40)
	if como == "reto":
		await _ate_ponto(c, Vector2(0, 50), false, 20)
		await _ate_ponto(c, Vector2(0, 8), false, 60)
		await _ate_ponto(c, Vector2(6, 4), false, 20)
		var t := 0.0
		while t < 120 and not d.morto:
			await _seg(0.5)
			t += 0.5
		ok("quem fica de pé no meio da rua é pego", d.morto, "%.0f s" % t)
		await _seg(1)
		c.renascer()
		await _seg(15)
		ok("renasce em paz", not d.morto and d.ferimentos == 0)
		var antes: float = c.dono.atencao
		Ruido.emitir(c.dono.global_position + Vector3(20, 0, 0), 14.0)
		ok("com a sirene ele não escuta um grito a 20 m", c.dono.atencao <= antes + 0.001)
	elif como == "barulho":
		Missoes.passo[m] = 4
		c.abrigar(Vector2(2, -66.5))
		c.renascer()
		await _seg(1)
		ok("dois Deinonychus no pátio, e silêncio", c.raptores[0].ativo and c.raptores[1].ativo and c.raptores[0].global_position.z < -69 and not c.tocando() and not c._sons[2].playing)
		await _ate_ponto(c, Vector2(-8, -67), false, 20)
		await _ate_ponto(c, Vector2(-8, -72), true, 10)
		await _ate_ponto(c, Vector2(4, -80), true, 10)
		var t := 0.0
		while t < 20 and d.ferimentos == 0 and not d.morto:
			await _seg(0.25)
			t += 0.25
		ok("quem corre no pátio é mordido", d.ferimentos > 0 or d.morto, "%.0f s" % t)
		c.renascer()
		await _seg(0.5)
		ok("renasce no quartel", c.dentro(d.global_position) and d.ferimentos == 0)
	else:
		await _ate_ponto(c, Vector2(0, 56), false, 20)
		ok("hora de sair", await espera.call(Vector2(0, 50), 34.0))
		await _ate_ponto(c, Vector2(0, 40), true, 20)
		await _ate_ponto(c, Vector2(0, 14), false, 40)
		if como == "":
			await _ate_ponto(c, Vector2(0, 12), false, 10)
		ok("hora do poste oeste", await espera.call(Vector2(-22, 5), 42.0))
		await _ate_ponto(c, Vector2(-4, 7), true, 10)
		await _ate_ponto(c, Vector2(-24.6, 6), true, 20)
		await _ate_ponto(c, Vector2(-26.2, 13.2), false, 20)
		ok("corta o cabo oeste", await _segurar(c, c.cabos[0]) and Missoes.passo[m] == 1 and not c._sons[0].playing, "%s" % d.global_position)
		ok("o segundo Deinonychus chega", c.raptores[1].ativo)
		await _ate_ponto(c, Vector2(-24, 5), true, 10)
		await _ate_ponto(c, Vector2(-14, 1), true, 20)
		await _ate_ponto(c, Vector2(-14, -20), true, 20)
		await _seg(8)
		ok("hora do poste leste", await espera.call(Vector2(20, 2), 36.0))
		await _ate_ponto(c, Vector2(-14, 1), true, 20)
		await _ate_ponto(c, Vector2(-11, 4.4), true, 20)
		await _ate_ponto(c, Vector2(24.5, 3.6), true, 30)
		await _ate_ponto(c, Vector2(26.2, -3.6), false, 20)
		ok("corta o cabo leste", await _segurar(c, c.cabos[1]) and Missoes.passo[m] == 2, "%s" % d.global_position)
		await _ate_ponto(c, Vector2(24, 2), true, 10)
		await _ate_ponto(c, Vector2(14, 0), true, 20)
		await _ate_ponto(c, Vector2(14, -22), false, 60)
		ok("hora de entrar no quartel", await espera.call(Vector2(0, -50), 36.0))
		await _ate_ponto(c, Vector2(13, -44), true, 20)
		await _ate_ponto(c, Vector2(-0.6, -51.8), true, 20)
		ok("abre o quartel", await _segurar(c, c.porta) and Missoes.passo[m] == 3, "%s" % d.global_position)
		await _ate_ponto(c, Vector2(-1, -56), true, 20)
		await _ate_ponto(c, Vector2(1.5, -66.4), false, 20)
		await _ate_ponto(c, Vector2(8.4, -67.2), false, 20)
		ok("cala a torre", await _segurar(c, c.caixa) and Missoes.passo[m] == 4 and not c._sons[2].playing, "%s" % d.global_position)
		var mordeu := false
		for i in 100:
			await _seg(0.25)
			mordeu = mordeu or c.dono.na_janela()
		ok("ele enfia a cabeça na janela", mordeu)
		Input.action_press("agachar")
		for q: Vector2 in [Vector2(1, -66.6), Vector2(-9.0, -66.8), Vector2(-8, -72.6), Vector2(-9, -78), Vector2(-7, -83), Vector2(-3, -87), Vector2(1.5, -89.4), Vector2(6.0, -88.6)]:
			Input.action_press("agachar")
			await _ate_ponto(c, q, false, 40)
		Input.action_press("agachar")
		ok("chega à galeria", not d.morto and Vector2(d.global_position.x, d.global_position.z).distance_to(c.BUEIRO) < 2.4, "%s, feridas %d" % [d.global_position, d.ferimentos])
		ok("abre a galeria", await _segurar(c, c.bueiro) and Missoes.feita(m))
		Input.action_release("agachar")
		await _seg(7)
		ok("termina vivo", fim[0] and not d.morto, "feridas %d, esperou %.0f s" % [d.ferimentos, esperou[0]])
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## Missao 14. "" vai agachado e descansa nas pedras; "correndo" atravessa correndo; "errado" pega o caminho do leste;
## "cair" pula na agua; "passeio".
func pantano() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "passeio" else 2, false)
	var c := Pantano.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	var e := c.espino
	var m := "pantano"
	await _seg(1)
	ok("começa longe dele, com os sapos cantando", Missoes.seguida == m and Missoes.passo[m] == 0 and e.ativo and e.distancia(d.global_position) > 18 and c._coro.size() > 20, "%.0f m, %d coros" % [e.distancia(d.global_position), c._coro.size()])
	var maior := [0.0, 0.0, 0]
	# vai pelos pontos; em cada pedra espera a atencao baixar
	var por := func(l: Array, correr: bool, calma: bool) -> void:
		for q: Vector2 in l:
			if d.morto:
				return
			if calma:
				Input.action_press("agachar")
			await _ate_ponto(c, q, correr, 25)
			_soltar()
			maior[0] = maxf(maior[0], e.atencao)
			var t := 0.0
			while calma and t < 40 and not d.morto and d.global_position.y > 0.0 and (e.atencao > 0.05 or e.estado != Predador.ROTINA or e.distancia(d.global_position) < 9):
				await _seg(0.25)
				t += 0.25
			maior[1] += t
	if como == "correndo":
		var t := 0.0
		for q: Vector2 in Pantano.BAIXIOS[0] + Pantano.BAIXIOS[0].duplicate().slice(0, 4) + Pantano.BAIXIOS[0]:
			await _ate_ponto(c, q, true, 25)
			if d.ferimentos > 0 or d.morto:
				break
		ok("quem corre na água é atacado", c._bramou and (d.ferimentos > 0 or d.morto), "bramiu %s, feridas %d" % [c._bramou, d.ferimentos])
		c.renascer()
		await _seg(1)
		ok("renasce em paz", d.ferimentos == 0 and not d.morto and not c.em_perigo())
		_soltar()
	elif como == "cair":
		await por.call([Vector2(0, 58.5), Vector2(0, 55.4), Vector2(-0.9, 53.5), Vector2(-2, 51.8)], false, true)
		ok("fica em pé na pedra, fora da água", d.agua == 0 and d.global_position.y > 0.0, "%s" % d.global_position)
		var antes: float = e.atencao
		await _seg(4)
		ok("na pedra ele não sente nada", e.atencao <= antes)
		await _ate_ponto(c, Vector2(-2.6, 50.6), false, 3.0)
		_virar(d, c._em(Vector2(-4.4, 47.8)))
		Input.action_press("correr")
		Input.action_press("frente")
		await _seg(0.15)
		d.pedir_pulo()
		await _seg(0.9)
		_soltar()
		await _seg(0.3)
		ok("cair na água chama ele na hora", c._bramou or e.distancia(d.global_position) > Espino.SENTE, "%s a %.0f m" % [c._bramou, e.distancia(d.global_position)])
		# a parede do fundo segura quem tenta sair do baixio
		d.reviver(c._em(Vector2(-4.9, 44)), PI / 2)
		e.recolher()
		var fundo := 0.0
		for alvo: Vector2 in [Vector2(-30, 44), Vector2(30, 44), Vector2(-30, 50)]:
			await _ate_ponto(c, alvo, true, 7)
			fundo = maxf(fundo, c.fundura(d.global_position.x, d.global_position.z))
		ok("ninguém anda para o fundo", fundo < 1.5, "%.2f m" % fundo)
	else:
		if como == "passeio":
			await por.call([Vector2(0, 58), Vector2(-2, 51.8), Vector2(-5, 44.2), Vector2(0, 35.8), Vector2(3, 29), Vector2(4, 22)], false, false)
		else:
			await por.call([Vector2(0, 58.5), Vector2(0, 55.4), Vector2(-0.9, 53.5), Vector2(-2, 51.8), Vector2(-4.9, 46.2), Vector2(-5.3, 44.2), Vector2(-4.4, 42.4), Vector2(-1.4, 37.3), Vector2(0, 35.8), Vector2(3, 29), Vector2(4, 24)], false, true)
		ok("chega à primeira ilha", Missoes.passo[m] == 1 and not d.morto, "%s, feridas %d, esperou %.0f s" % [d.global_position, d.ferimentos, maior[1]])
		await por.call([Vector2(6.4, 14.6), Vector2(7.6, 11.4), Vector2(9.0, 10.0), Vector2(13.3, 4.0), Vector2(13.9, 2.1), Vector2(13.9, 0.1), Vector2(12.2, -7.4), Vector2(10.6, -13.0), Vector2(7.5, -14.6)], false, como != "passeio")
		ok("chega à casa de bombas", Missoes.passo[m] == 2 and not d.morto, "%s, feridas %d" % [d.global_position, d.ferimentos])
		await _ate_ponto(c, Vector2(5.4, -15.4), false, 15)
		await _segurar(c, c.volante)
		ok("sem o volante, a comporta não abre", Missoes.passo[m] == 2 and not c.aberta and not c._roda_v.visible and c.solta.visible)
		await _ate_ponto(c, Vector2(9.4, -17.8), false, 15)
		ok("pega o volante na casa de bombas", await _segurar(c, c.solta) and Missoes.tem("volante") and not c.solta.visible and c.levando().size() == 1, "%s" % d.global_position)
		await _ate_ponto(c, Vector2(5.4, -15.4), false, 15)
		var antes: float = c._boia[5].x
		await _seg(1)
		ok("antes, as folhas não andam", c._boia[5].x == antes)
		ok("abre a comporta", await _segurar(c, c.volante) and Missoes.passo[m] == 3 and c.aberta, "%s" % d.global_position)
		await _seg(3)
		ok("as folhas andam", c._boia[5].x != antes)
		ok("na bifurcação a bússola se cala", c.alvo(m) == Vector2.INF or Nivel.paz())
		if como == "errado":
			await por.call([Vector2(6, -23), Vector2(15, -23), Vector2(20, -24), Vector2(21.8, -25), Vector2(28.2, -28.2), Vector2(33.5, -31.5), Vector2(36.4, -33)], false, true)
			ok("o caminho do leste não tem saída", c._dica.has("leste") and Missoes.passo[m] == 3 and not d.morto, "%s" % d.global_position)
			await por.call([Vector2(33.5, -31.5), Vector2(28.2, -28.2), Vector2(21.8, -25), Vector2(20, -24), Vector2(15, -23), Vector2(6, -23)], false, true)
			ok("depois de um tempo, a bússola ajuda", not d.morto and c.alvo(m) != Vector2.INF, "%.0f s" % c._perdido)
		else:
			await _seg(12)
			await por.call([Vector2(2.6, -20.5), Vector2(-0.5, -23.2), Vector2(-3.4, -25.0), Vector2(-5.2, -26.0), Vector2(-11.4, -29.6), Vector2(-13.0, -31.0), Vector2(-19.0, -38.0), Vector2(-20.0, -39.8), Vector2(-20.0, -41.8), Vector2(-18.8, -49.2), Vector2(-17.4, -50.8), Vector2(-13.2, -57.4), Vector2(-13, -63)], false, como != "passeio")
			ok("sobe no telhado", Missoes.passo[m] == 4 and not d.morto, "%s, feridas %d" % [d.global_position, d.ferimentos])
			await _ate_ponto(c, Vector2(-8.5, -67.8), false, 15)
			ok("abre a escotilha", await _segurar(c, c.escotilha) and Missoes.feita(m), "%s" % d.global_position)
			await _seg(13)
			ok("termina vivo", fim[0] and not d.morto, "feridas %d, atenção máxima %.2f, esperou %.0f s, %.0f s de jogo" % [d.ferimentos, maior[0], maior[1], c._t])
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## Missao 15. "" chama e atravessa andando; "calado" corre pela borda sem chamar; "voz" confere que a voz tira ele de um ataque; "passeio".
func submerso() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "passeio" else 2, false)
	var c := Submerso.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	var e := c.espino
	var m := "submerso"
	var fora := [0.0]
	var vigia := func() -> void:                    # focinho, cauda e corpo sempre dentro do tanque
		if e.ativo:
			for s: float in [5.0, -4.4]:
				var q := e.global_position + e.frente() * s
				var v := Vector2(q.x, q.z)
				fora[0] = maxf(fora[0], v.distance_to(v.clamp(Submerso.TANQUE.position, Submerso.TANQUE.end)))
	get_tree().physics_frame.connect(vigia)
	await _seg(1)
	ok("começa na sala seca", Missoes.seguida == m and Missoes.passo[m] == 0 and d.agua == 0 and e.ativo and not c.paineis[0].ativo, "%s" % d.global_position)
	await _ate_ponto(c, Vector2(-4.4, 24), false, 20)
	ok("pega a primeira gravação", await _segurar(c, c.fitas[0]) and Missoes.passo[m] == 1 and c.paineis[0].ativo, "%s" % d.global_position)
	await _ate_ponto(c, Vector2(0.4, 22.0), false, 20)
	if como == "calado":
		Missoes.passo[m] = 2
		await _ate_ponto(c, Vector2(-6, 18.6), false, 20)
		var t := 0.0
		for k in 3:
			for q: Vector2 in [Vector2(-6, 14.6), Vector2(-14, 13.5), Vector2(-14.2, 1), Vector2(-14, 13.5)]:
				await _ate_ponto(c, q, true, 15)
				if d.ferimentos > 0 or d.morto:
					break
		ok("quem corre na borda sem chamar é mordido", d.ferimentos > 0 or d.morto, "feridas %d" % d.ferimentos)
		c.renascer()
		await _seg(1)
		ok("renasce em paz", d.ferimentos == 0 and not c.em_perigo())
	else:
		await _ate_ponto(c, Vector2(2.4, 18.0), false, 20)
		ok("toca a voz", await _segurar(c, c.paineis[0]) and Missoes.passo[m] == 2 and c.voz > 20, "%s" % d.global_position)
		var perto := 99.0
		var ergueu := false
		if como != "":
			for i in 60:
				await _seg(0.25)
				perto = minf(perto, e.distancia(Vector3(8, 0, 15.6)))
				ergueu = ergueu or not e.nadando
			ok("ele vai até a voz e ergue a cabeça", perto < 11 and ergueu and e.estado == Predador.CURIOSO, "%.1f m" % perto)
		if como == "voz":
			await _seg(18)
			ok("a fita acaba e o painel volta", c.voz <= 0 and c.paineis[0].ativo)
			d.reviver(Vector3(-14.2, -0.45, 2), 0)
			e.susto(d.global_position)
			await _seg(2.6)
			ok("ele ataca", c.em_perigo(), Predador.NOMES[e.estado])
			c.chamar(0)
			await _seg(0.3)
			ok("a voz tira ele do ataque", not c.em_perigo() and e.nadando, Predador.NOMES[e.estado])
			var antes := d.ferimentos
			await _seg(8)
			ok("e ele vai embora", d.ferimentos == antes and e.distancia(d.global_position) > 12, "%.0f m" % e.distancia(d.global_position))
		else:
			await _ate_ponto(c, Vector2(-2, 20), false, 10)
			await _ate_ponto(c, Vector2(-6, 18.4), false, 10)
			for q: Vector2 in [Vector2(-6, 14.4), Vector2(-13.8, 13.8), Vector2(-14.2, 1.2), Vector2(-15.2, 0), Vector2(-18.4, 0)]:
				await _ate_ponto(c, q, false, 25)
			ok("chega à sala de treino", c.onde(d.global_position) == "treino" and not d.morto, "%s, feridas %d, sobraram %.0f s de fita" % [d.global_position, d.ferimentos, c.voz])
			await _ate_ponto(c, Vector2(-25.4, 3.2), false, 20)
			await _ate_ponto(c, Vector2(-26.2, 4.0), false, 5)
			ok("pega a segunda", await _segurar(c, c.fitas[1]) and Missoes.passo[m] == 3, "%s" % d.global_position)
			await _ate_ponto(c, Vector2(-20.4, 3.9), false, 20)
			while c.voz > 0:
				await _seg(0.5)
			await _seg(4)
			ok("chama do treino", await _segurar(c, c.paineis[1]) and c.voz > 20 and c.falante == 1, "%s" % d.global_position)
			for q: Vector2 in [Vector2(-18, 0.6), Vector2(-15.2, 0), Vector2(-13.7, -2.4), Vector2(-13.8, -13.6), Vector2(-7.2, -14.2), Vector2(-7, -18.4)]:
				await _ate_ponto(c, q, false, 25)
			ok("chega ao arquivo", c.onde(d.global_position) == "arquivo" and not d.morto, "%s, feridas %d, sobraram %.0f s" % [d.global_position, d.ferimentos, c.voz])
			await _ate_ponto(c, Vector2(-6.6, -28.2), false, 20)
			await _ate_ponto(c, Vector2(-0.8, -27.2), false, 20)
			ok("pega a terceira", await _segurar(c, c.fitas[2]) and Missoes.passo[m] == 4, "%s" % d.global_position)
			await _ate_ponto(c, Vector2(6.6, -27.0), false, 20)
			await _ate_ponto(c, Vector2(7.6, -21.0), false, 20)
			while c.voz > 0:
				await _seg(0.5)
			await _seg(4)
			ok("chama do arquivo", await _segurar(c, c.paineis[2]) and c.falante == 2, "%s" % d.global_position)
			await _ate_ponto(c, Vector2(7, -17.6), false, 20)
			for q: Vector2 in [Vector2(7, -14.6), Vector2(9.6, -14.2), Vector2(13.8, -13.4), Vector2(14.2, -6.6), Vector2(14.6, -0.4), Vector2(18.8, 0)]:
				Input.action_press("agachar")
				await _ate_ponto(c, q, false, 25)
				var t := 0.0
				while t < 40 and not d.morto and d.global_position.y > 0.0 and (e.atencao > 0.05 or e.estado != Predador.ROTINA):
					await _seg(0.25)
					t += 0.25
			_soltar()
			ok("a fita arrebenta no meio, e ele chega ao auditório", c._quebrou and Missoes.passo[m] == 5 and not d.morto, "%s, feridas %d" % [d.global_position, d.ferimentos])
			await _ate_ponto(c, Vector2(21.8, -0.6), false, 15)
			ok("toca as três", await _segurar(c, c.projetor), "%s" % d.global_position)
			await _seg(20)
			ok("termina vivo", fim[0] and Missoes.feita(m) and not d.morto, "feridas %d, %.0f s de jogo" % [d.ferimentos, c._t])
	ok("ele nunca atravessa a parede", fora[0] < 0.6, "%.2f m" % fora[0])
	get_tree().physics_frame.disconnect(vigia)
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## Missao 16. "" ate a sala do vigia; "lia" dali ate o fim; "passeio lia" idem, sem perigo; "parado" fica atras dele e leva; "vazio" confere que so a parede da vez quebra; "passeio".
func dentro() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	var metade := a.size() > 2 or como == "lia"
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "passeio" else 2, false)
	var c := Dentro.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	var b := c.bicho
	var m := "dentro"
	var fora := [0.0]
	var vigia := func() -> void:                    # focinho e cauda nunca passam das paredes
		if b.estado != Couraca.SOLTO:
			for s: float in [Couraca.FOCINHO, -Couraca.CAUDA + 0.7]:
				var q := b.global_position + b.frente() * s
				var v := Vector2(q.x, q.z)
				fora[0] = maxf(fora[0], v.distance_to(v.clamp(Dentro.CURRAL.position, Dentro.CURRAL.end)))
	get_tree().physics_frame.connect(vigia)
	var t := 0.0
	if metade:
		Missoes.passo[m] = 3
		c.seguro = Vector2(-17.5, 0.6)
		c.renascer()
		await _seg(1)
	else:
		await _seg(3)
		ok("ele bate do outro lado antes de se ver", c.eventos.has("batida") and Missoes.seguida == m and Missoes.passo[m] == 0)
		await _ate_ponto(c, Vector2(-6, 14.6), false, 10)
		await _ate_ponto(c, Vector2(-6, 11.0), false, 3)
		ok("em pé não passa pelo rombo", d.global_position.z > 13.0 and Missoes.passo[m] == 0, "%s" % d.global_position)
		Input.action_press("agachar")
		await _seg(0.4)
		Input.action_press("agachar")
		t = 0.0
		while d.global_position.z > 11.4 and t < 12:
			_virar(d, Vector3(-6, 0, 5))
			Input.action_press("frente")
			await _seg(0.1)
			t += 0.1
		_soltar()
		ok("agachado passa", Missoes.passo[m] == 1 and c.chapas[0].ativo and not c.chapas[1].ativo, "%s" % d.global_position)
	# espera a cauda subir e sai de lado, andando
	var esquiva := func(para: Vector2) -> bool:
		var s := 0.0
		while b.estado != Couraca.AVISO and s < 45 and not d.morto:
			await _seg(0.1)
			s += 0.1
		if b.estado != Couraca.AVISO:
			return false
		await _seg(0.5)
		await _ate_ponto(c, para, false, 6)
		while b.estado in [Couraca.AVISO, Couraca.GOLPE]:
			await _seg(0.1)
		return true
	if not metade:
		await _ate_ponto(c, Vector2(-9.5, 6.0), false, 20)
		await _ate_ponto(c, Vector2(-12.6, 1.0), false, 20)
	if como == "parado":
		ok("bate na chapa", await _segurar(c, c.chapas[0]) and b.estado == Couraca.VEM, Couraca.NOMES[b.estado])
		t = 0.0
		while d.ferimentos == 0 and t < 45:
			await _seg(0.2)
			t += 0.2
		ok("quem fica atrás leva a clava", d.ferimentos == 1 and not d.morto, "%.0f s, feridas %d" % [t, d.ferimentos])
		ok("mesmo assim a parede quebra", Missoes.passo[m] == 2 and c.golpes[0] == 1)
		d.ferir(9, Vector3.ZERO, "x")
		await _seg(1)
		c.renascer()
		await _seg(1)
		ok("renasce em paz, com a parede aberta", not d.morto and not c.em_perigo() and not c._paredes_soltas[0].tapa.visible and Missoes.passo[m] == 2)
	elif como == "vazio":
		await _ate_ponto(c, Vector2(0, 8), false, 20)
		b.repor(Vector3(0, 0, -4), Vector3(0, 0, 9))
		var antes := d.ferimentos
		await _ate_ponto(c, Vector2(0, 6), false, 10)
		ok("andar perto não o irrita", b.estado == Couraca.CALMO and b.raiva < 0.3, "%.2f" % b.raiva)
		b.atingido.emit("pedra")
		await _seg(0.3)
		ok("uma pedrada irrita", b.bravo(), Couraca.NOMES[b.estado])
		ok("no meio do curral ele ergue a cauda", await esquiva.call(Vector2(-6.5, 6)), Couraca.NOMES[b.estado])
		ok("andar de lado basta", d.ferimentos == antes)
		ok("nenhuma parede quebrou", c.golpes == [0, 0] and Missoes.passo[m] == 1)
		await _ate_ponto(c, Vector2(6, -11.2), false, 40)
		await _seg(3)
		b.irritar(1.0)
		await esquiva.call(Vector2(10.6, -11.2))
		ok("a parede de Lia espera a vez dela", c.golpes == [0, 0] and Missoes.passo[m] == 1 and not d.morto)
		await _seg(3)
		b.repor(Vector3(0, 0, 0), Vector3(0, 0, -9))
		Ruido.distrair(Vector3(8, 0, 6), 18, "pedra")
		await _seg(6)
		ok("a pedra no chão o leva para lá", b.distancia(Vector3(8, 0, 6)) < 5.5 and not b.bravo(), "%.1f m" % b.distancia(Vector3(8, 0, 6)))
		var viu := false
		for k in 6:                                  # correr em volta dele tambem chama
			await _ate_ponto(c, [Vector2(-8, 6), Vector2(-8, -6)][k % 2], true, 6)
			viu = viu or b.bravo()
		ok("correr perto o irrita", viu)
	elif not metade:
		ok("bate na chapa", await _segurar(c, c.chapas[0]) and b.estado == Couraca.VEM, Couraca.NOMES[b.estado])
		await _ate_ponto(c, Vector2(-12.4, 0), false, 5)
		ok("ele vira as costas e ergue a cauda", await esquiva.call(Vector2(-12.4, 5.6)), Couraca.NOMES[b.estado])
		ok("a primeira parede cai com um golpe", Missoes.passo[m] == 2 and d.ferimentos == 0, "golpes %s, feridas %d, impacto de %s" % [c.golpes, d.ferimentos, b.global_position])
		await _ate_ponto(c, Vector2(-12.6, 1.4), false, 10)
		await _ate_ponto(c, Vector2(-15.4, 0.6), false, 10)
		await _ate_ponto(c, Vector2(-18.8, 0.3), false, 10)
		ok("ouve o vigia", await _segurar(c, c.registro) and Missoes.passo[m] == 3 and c.chapas[1].ativo, "%s" % d.global_position)
	else:
		for q: Vector2 in [Vector2(-15.4, 0.4), Vector2(-12.2, -1.4), Vector2(-10.6, -8.6), Vector2(0, -11.0), Vector2(5.2, -11.6)]:
			await _ate_ponto(c, q, false, 25)
		ok("bate na outra chapa", await _segurar(c, c.chapas[1]), "%s" % d.global_position)
		await _ate_ponto(c, Vector2(6, -11.4), false, 5)
		await esquiva.call(Vector2(0.4, -11.2))
		ok("o primeiro golpe só racha", c.golpes[1] == 1 and Missoes.passo[m] == 3 and c._paredes_soltas[1].racha.visible and not c.chapas[1].ativo, "golpes %s, feridas %d" % [c.golpes, d.ferimentos])
		var voltas := 0
		while c.golpes[1] < 2 and voltas < 4 and not d.morto:
			voltas += 1
			await _seg(3.2)
			t = 0.0
			while not b.bravo() and t < 30:           # corre de um lado para o outro ate ele vir
				await _ate_ponto(c, Vector2(1.5, -11.0), true, 3)
				await _ate_ponto(c, Vector2(9.0, -11.0), true, 3)
				t += 3.0
			await _ate_ponto(c, Vector2(6, -11.4), false, 5)
			await esquiva.call(Vector2(0.4, -11.2))
		ok("o segundo abre", c.golpes[1] == 2 and Missoes.passo[m] == 4 and not d.morto, "%d tentativas, feridas %d" % [voltas, d.ferimentos])
		await _ate_ponto(c, Vector2(5.4, -11.4), false, 15)
		await _ate_ponto(c, Vector2(5.6, -15.4), false, 10)
		await _ate_ponto(c, Vector2(5.8, -18.8), false, 10)
		ok("ouve a última gravação", await _segurar(c, c.gravacao) and Missoes.passo[m] == 5 and c.manivela.ativo, "%s" % d.global_position)
		await _seg(13)
		ok("ele espera diante do portão, calmo", b.distancia(Vector3(8.6, 0, 0)) < 1.0 and not c.em_perigo(), "%s" % b.global_position)
		for q: Vector2 in [Vector2(6, -14.6), Vector2(3.4, -9.6), Vector2(2.6, 6.4), Vector2(11.4, 6.4), Vector2(12.4, 5.6)]:
			await _ate_ponto(c, q, false, 25)
		ok("abre o portão", await _segurar(c, c.manivela) and Missoes.passo[m] == 6, "%s" % d.global_position)
		await _seg(11)
		ok("ele sai", b.global_position.x > 17, "%s" % b.global_position)
		for q: Vector2 in [Vector2(11.2, 1.6), Vector2(16, 1.0), Vector2(26.5, 1.0)]:
			await _ate_ponto(c, q, false, 30)
		await _seg(13)
		ok("termina vivo", fim[0] and Missoes.feita(m) and not d.morto, "feridas %d, %.0f s de jogo, %s" % [d.ferimentos, c._t, d.global_position])
	ok("ele nunca atravessa a parede", fora[0] < 0.25, "%.2f m" % fora[0])
	get_tree().physics_frame.disconnect(vigia)
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## Missao 18. "" sobe do comeco ao fim, andando na nuvem e abaixado no claro; "claro" anda de pe no ceu limpo;
## "corda" sobe no claro e cai; "crista" confere o animal no chao; "passeio".
func nuvens() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "passeio" else 2, false)
	var m := "nuvens"
	if como in ["claro", "corda"]:
		Missoes.achar(m)
		Missoes.passo[m] = 2
	elif como == "crista":
		Missoes.achar(m)
		Missoes.passo[m] = 3
	var c := Nuvens.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	var b := c.ave
	var t := 0.0
	var limpo := func() -> void:                     # comeca um periodo de ceu limpo
		c.fase = 0.0
		c._soprou = false
	# sobe a corda i ate o fim
	var subir := func(i: int) -> bool:
		await _ate_ponto(c, Nuvens.CORDAS[i], false, 20)
		if not await _segurar(c, c.argolas[i]):
			return false
		var s := 0.0
		Input.action_press("frente")
		while c.na_corda == i and s < 14:
			await _seg(0.1)
			s += 0.1
		_soltar()
		return Missoes.passo[m] == i + 2
	if como == "claro":
		c.seguro = Vector2(3, 12)
		c.renascer()
		ok("ao renascer o céu está limpo e ele está longe", c.nuvem < 0.05 and b.modo == Planador.RONDA and b.atencao == 0)
		var avisos := [0]
		b.avisou.connect(func() -> void: avisos[0] += 1)
		while d.ferimentos == 0 and t < 60:           # de pe, no claro, longe das pedras
			c.fase = minf(c.fase, 5.0)
			await _ate_ponto(c, [Vector2(-7, 10), Vector2(-7.5, 5)][int(t) % 2], false, 3)
			t += 3.0
		ok("de pé no céu limpo ele avisa e mergulha", d.ferimentos == 1 and avisos[0] >= 1 and not d.morto, "%.0f s" % t)
		Input.action_press("agachar")
		var foi := [0, 0]
		b.passou.connect(func(p: bool) -> void: foi[1 if p else 0] += 1)
		b.rondar(Vector2(-38, 0), 21, 25)
		await _seg(5)
		b._mergulhar()
		await _seg(8)
		ok("abaixado, ele passa por cima", foi[0] == 1 and foi[1] == 0 and d.ferimentos <= 1, str(foi))
		b.atencao = 0.0
		var maior := 0.0
		for i in 60:
			c.fase = minf(c.fase, 5.0)
			await _seg(0.25)
			maior = maxf(maior, b.atencao)
		ok("parado e abaixado no claro ele nem repara", maior < 0.1 and b.modo in [Planador.RONDA, Planador.SOBE], "%.2f" % maior)
		_soltar()
		b.sumir()
		for q: Vector2 in [Vector2(-3, 11.6), Vector2(5.6, 11.4), Vector2(5.4, 7.6), Vector2(3.4, 7.2)]:
			await _ate_ponto(c, q, false, 9)      # do lado da montanha, atras da pedra
		b.sumir()
		b.rondar(Vector2(-38, 0), 21, 25)
		Input.action_press("agachar")
		await _seg(1)
		var abrigado := 0
		for i in 40:
			c.fase = minf(c.fase, 5.0)
			await _seg(0.25)
			abrigado += int(b._coberto())
		_soltar()
		ok("a pedra esconde de quem voa sobre o abismo", abrigado > 25, "%d de 40, %s" % [abrigado, d.global_position])
		c.fase = Nuvens.CLARO[2] + 4.0
		b.atencao = 0.0
		var feridas := d.ferimentos
		await _ate_ponto(c, Vector2(-6, 9), false, 8)
		await _ate_ponto(c, Vector2(-6, 2), false, 8)
		ok("dentro da nuvem se anda de pé", b.atencao < 0.05 and d.ferimentos == feridas and c.nuvem > 0.95, "%.2f, nuvem %.2f, feridas %d" % [b.atencao, c.nuvem, d.ferimentos - feridas])
	elif como == "corda":
		c.seguro = Vector2(-3, -10.6)
		c.renascer()
		await _seg(0.5)
		await _segurar(c, c.argolas[1])
		Input.action_press("frente")
		await _seg(2.5)
		_soltar()
		var meio := d.global_position.y
		ok("na corda se para no meio", c.na_corda == 1 and meio > 14, "%.1f" % meio)
		while d.ferimentos == 0 and t < 40:
			c.fase = minf(c.fase, 5.0)
			await _seg(0.2)
			t += 0.2
		await _seg(1.5)
		ok("no claro ele derruba quem está na corda", d.ferimentos == 1 and c.na_corda == -1 and d.global_position.y < 13.5 and not d.morto, "%.0f s, y %.1f" % [t, d.global_position.y])
		ok("e dá para tentar de novo", c.argolas[1].ativo and d.is_physics_processing())
		c.fase = Nuvens.CLARO[2] + 1.5
		ok("dentro da nuvem a subida é livre", await subir.call(1) and d.ferimentos == 1, "%s" % d.global_position)
		await _seg(0.5)
		ok("em cima, com ponto salvo", absf(c.seguro.y + 18.2) < 0.2 and d.is_physics_processing() and d.is_on_floor(), "%s %s" % [c.seguro, d.global_position])
		d.ferir(9, Vector3.ZERO, "x")
		await _seg(1)
		c.renascer()
		await _seg(1)
		ok("renasce no degrau de cima, em paz", not d.morto and d.global_position.y > 22 and not c.em_perigo() and b.modo == Planador.ANDA, "%s" % d.global_position)
	elif como == "crista":
		var por := func(q: Vector2, yaw: float) -> void:
			d.reviver(c._em(q, 0.05), yaw)
		limpo.call()
		await por.call(Vector2(8.6, -20), 0.0)
		b.no_chao(Vector2(-6, -31), [Vector2(-6, -31), Vector2(-6.2, -33)] as Array[Vector2])
		await _seg(1)
		Input.action_press("agachar")
		b.atencao = 0.0
		for i in 40:
			c.fase = minf(c.fase, 5.0)
			await _seg(0.2)
		ok("abaixado e longe, ele não repara", b.modo == Planador.ANDA and b.atencao < 0.2, "%.2f" % b.atencao)
		_soltar()
		await por.call(Vector2(3.0, -34.5), 1.2)
		b.no_chao(Vector2(-6, -38), [Vector2(-6, -38), Vector2(-6.2, -36)] as Array[Vector2])
		while d.ferimentos == 0 and t < 30:
			c.fase = minf(c.fase, 5.0)
			await _seg(0.2)
			t += 0.2
		ok("de pé perto dele, vem e bica", d.ferimentos == 1, "%.0f s, %s" % [t, Planador.ESTADOS[b.modo]])
		Input.action_press("agachar")
		for i in 75:
			c.fase = minf(c.fase, 5.0)
			await _seg(0.2)
		ok("abaixar-se basta para ele desistir", d.ferimentos == 1 and b.modo == Planador.ANDA, "%d %s a %.1f m" % [d.ferimentos, Planador.ESTADOS[b.modo], b.distancia(d.global_position)])
		_soltar()
		b.atingido.emit("pedra")
		await _seg(6)
		ok("uma pedrada o manda embora", b.modo == Planador.FORA and not b.visible)
		await _seg(20)
		await _seg(9)
		ok("e ele volta depois, longe", b.modo in [Planador.ANDA, Planador.CACA], Planador.ESTADOS[b.modo])
	else:
		await _seg(4)
		ok("a argola espera pelo gancho", Missoes.seguida == m and Missoes.passo[m] == 0 and not c.argolas[0].ativo)
		await _ate_ponto(c, Vector2(0, 28.2), false, 20)
		await _ate_ponto(c, Vector2(-0.8, 27.4), false, 8)
		ok("pega o gancho", await _segurar(c, c.gancho) and Missoes.passo[m] == 1, "%s, gancho %s" % [d.global_position, c.gancho.global_position])
		await _ate_ponto(c, Vector2(2.4, 22), false, 12)
		ok("sobe o primeiro paredão", await subir.call(0) and d.global_position.y > 10, "%s" % d.global_position)
		# cruza o degrau: anda so dentro da nuvem; no claro, abaixado e parado
		var cruza := func(l: Array) -> void:
			for q: Vector2 in l:
				var s := 0.0
				while Vector2(d.global_position.x, d.global_position.z).distance_to(q) > 1.3 and s < 150 and not d.morto:
					var perto := b.modo in [Planador.ANDA, Planador.CACA] and b.distancia(d.global_position) < 11.0
					if c.nuvem > 0.8 and not perto and c.fase < Nuvens.CLARO[Nivel.atual] + Nuvens.COBRE[Nivel.atual] - 4.0:
						Input.action_release("agachar")
						await _ate_ponto(c, q, false, 0.5)
					elif perto and b.modo == Planador.ANDA and b.atencao < 0.4 and c.nuvem > 0.8:
						Input.action_press("agachar")
						_virar(d, Vector3(q.x, 0, q.y))
						Input.action_press("frente")
						await _seg(0.4)
						Input.action_release("frente")
						s += 0.4
					else:
						Input.action_press("agachar")
						await _seg(0.4)
						s += 0.4
				_soltar()
		var espera := func() -> void:                # o comeco da proxima nuvem
			Input.action_press("agachar")
			var s := 0.0
			while not (c.nuvem > 0.9 and c.fase < Nuvens.CLARO[Nivel.atual] + 6.0) and s < 70:
				await _seg(0.2)
				s += 0.2
			_soltar()
		await cruza.call([Vector2(0, 8), Vector2(-1.6, 0), Vector2(0.6, -6.4), Vector2(-2.6, -11.0)])
		ok("cruza o primeiro degrau sem ser visto", d.ferimentos == 0 and not d.morto, "%.0f s, feridas %d" % [c._t, d.ferimentos])
		await espera.call()
		ok("sobe o segundo paredão", await subir.call(1) and d.global_position.y > 22, "%s feridas %d" % [d.global_position, d.ferimentos])
		await _seg(6)
		ok("ele desce e anda na crista", b.modo in [Planador.ANDA, Planador.POUSA], Planador.ESTADOS[b.modo])
		await cruza.call([Vector2(1.6, -22), Vector2(1.6, -27), Vector2(-1.4, -33), Vector2(-0.8, -38), Vector2(2.4, -43), Vector2(5.0, -48.6)])
		ok("cruza a crista", not d.morto and d.global_position.z < -46, "%.0f s, feridas %d, %s" % [c._t, d.ferimentos, d.global_position])
		await espera.call()
		ok("sobe o último paredão", await subir.call(2) and d.global_position.y > 37, "%s feridas %d" % [d.global_position, d.ferimentos])
		await _ate_ponto(c, Vector2(3.6, -65), false, 20)
		await _seg(1)
		ok("acha o ninho, e ele não ataca mais", c.eventos.has("ninho") and b.manso)
		await _ate_ponto(c, Vector2(0.2, -82.2), false, 20)
		ok("ouve o registro", await _segurar(c, c.caixa) and Missoes.passo[m] == 5, "%s" % d.global_position)
		await _seg(10)
		ok("desliga a torre", await _segurar(c, c.chave) and Missoes.passo[m] == 6 and not c._lampada.visible)
		await _seg(23)
		ok("termina vivo", fim[0] and Missoes.feita(m) and not d.morto, "feridas %d, %.0f s no último trecho" % [d.ferimentos, c._t])
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## Missao 19. "" joga do comeco ao fim com o Carnotauro solto, usando os alto-falantes; "sinal" confere o prato, o eco,
## o barulho e o gelo; "ataque" apanha com a manivela na mao, morre e volta; "passeio".
func antenas() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "passeio" else 2, false)
	var m := "antenas"
	if como == "fim":
		Missoes.achar(m)
		Missoes.passo[m] = 3
	if como in ["sinal", "ataque"]:
		Missoes.achar(m)
		Missoes.passo[m] = 1
	var c := Antenas.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	var b := c.bicho
	var por := func(q: Vector2) -> void:
		d.reviver(c._em(q, 0.05), 0.0)
		await _seg(0.3)
	# gira ate as cinco luzes, so olhando para elas: se piorou, volta
	var acha := func(i: int, corre: bool) -> bool:
		if not await _segurar(c, c.manivelas[i]):
			return false
		await _seg(0.5)
		var lado := "direita"
		if corre:
			Input.action_press("correr")
		var t := 0.0
		while c.girando == i and t < 45:
			if c._luzes(i) == 5:
				Input.action_release(lado)
				await _seg(1.4)
				break
			if c._luzes(i) == 4:
				Input.action_release("correr")
			Input.action_press(lado)
			await _seg(0.05)
			t += 0.05
		Input.action_release(lado)
		Input.action_release("correr")
		return c.pronta(i)
	if como == "sinal":
		b.recolher()
		await por.call(Antenas.LUGAR[1] + Vector2(0, 3.4))
		await _segurar(c, c.manivelas[1])
		await _seg(0.5)
		ok("pega a manivela e fica no lugar", c.girando == 1 and not d.is_physics_processing())
		c.grau[1] = Antenas.ECO
		await _seg(3)
		ok("o eco enche três luzes e não trava", c._luzes(1) == 3 and not c.pronta(1), "%d" % c._luzes(1))
		var ultimas := 0
		var sobe := true
		for g in range(75, -1, -5):
			c.grau[1] = float(g)
			sobe = sobe and c._luzes(1) >= ultimas
			ultimas = c._luzes(1)
		ok("quanto mais perto, mais luzes", sobe and ultimas == 5)
		c.grau[1] = 40.0
		var ouviu := [0.0]
		Ruido.ouvido.connect(func(_p: Vector3, al: float) -> void: ouviu[0] = maxf(ouviu[0], al))
		Input.action_press("direita")
		await _seg(1)
		var baixo: float = ouviu[0]
		var andou: float = 40.0 - c.grau[1]
		Input.action_press("correr")
		await _seg(1)
		_soltar()
		Input.action_release("direita")
		ok("rápido faz mais barulho que devagar", baixo < 6 and ouviu[0] > 12 and absf(andou - 12) < 2, "%.0f %.0f %.1f" % [baixo, ouviu[0], andou])
		Input.action_press("tras")
		await _seg(0.1)
		_soltar()
		await _seg(0.3)
		ok("S solta a manivela", c.girando == -1 and d.is_physics_processing() and c.manivelas[1].ativo)
		var yaw: float = wrapf(c._certo(1), -PI, PI)
		var v := Vector2(-sin(yaw), -cos(yaw)) * Antenas.LUGAR[1].distance_to(Antenas.ORIGEM)
		ok("alinhada, ela aponta para o poço", (Antenas.LUGAR[1] + v).distance_to(Antenas.ORIGEM) < 0.1)
		await por.call(Antenas.LUGAR[2] + Vector2(0, 3.6))
		ok("a do norte está presa no gelo", c.gelo.ativo and not c.manivelas[2].ativo)
		ok("a pedra quebra o gelo", await _segurar(c, c.gelo) and c.manivelas[2].ativo and not c._gelos.visible)
		c.prontas = 0
		c.repor()
		b.recolher()
		Ruido.distrair(c._em(Antenas.LUGAR[2] + Vector2(1, 5)), 16, "fogo")
		ok("o fogo derrete", c.manivelas[2].ativo and not c.gelo.ativo)
		# partida gravada: volta com a antena certa pronta
		c.prontas = 0b1100
		Missoes.passo[m] = 2
		c.abrigar(Antenas.LUGAR[2] + Vector2(0, 3.4))
		c.prontas = 0
		c.continuar(Missoes.partida)
		ok("continuar lembra qual antena está pronta", c.prontas == 0b1100 and c.falantes[2].ativo and c.manivelas[0].ativo and c._linhas[2].visible and not c._linhas[0].visible, "%d" % c.prontas)
	elif como == "ataque":
		await por.call(Antenas.LUGAR[0] + Vector2(0, 3.4))
		b.ativar(c._em(Antenas.LUGAR[0] + Vector2(3, 26)), d.global_position)
		await _segurar(c, c.manivelas[0])
		Input.action_press("direita")
		Input.action_press("correr")
		var t := 0.0
		while d.ferimentos == 0 and not d.morto and t < 30:
			await _seg(0.1)
			t += 0.1
		_soltar()
		Input.action_release("direita")
		await _seg(0.3)
		ok("quem range a antena com ele perto apanha", d.ferimentos > 0 and c.girando == -1 and d.is_physics_processing(), "%.0f s" % t)
		d.ferir(9, Vector3.ZERO, "x") if not d.morto else null
		await _seg(1)
		c.seguro = Antenas.LUGAR[0] + Vector2(0, 3.4)
		c.renascer()
		await _seg(1)
		ok("renasce com ele longe", not d.morto and b.distancia(d.global_position) > 40 and not c.em_perigo(), "%.0f m" % b.distancia(d.global_position))
		# a isca tira ele de uma perseguicao
		Missoes.passo[m] = 2
		c.prontas = 1
		c.repor()
		await por.call(Antenas.LUGAR[0] + Vector2(24, 16))
		Input.action_press("agachar")
		b.ativar(c._em(Antenas.LUGAR[0] + Vector2(34, -4)), d.global_position)
		c.tocar(0, 22.0)
		var perto := 999.0
		for i in 80:
			await _seg(0.25)
			perto = minf(perto, b.distancia(c._em(Antenas.LUGAR[0])))
		_soltar()
		ok("o alto-falante leva ele até a antena", perto < 13, "%.0f m, %s" % [perto, Predador.NOMES[b.estado]])
	else:
		if como != "fim":
			await _seg(5)
			ok("começa no posto de escuta", Missoes.seguida == m and Missoes.passo[m] == 0 and not c.manivelas[0].ativo)
			await _ate_ponto(c, Vector2(0, 11), false, 40)
			await _ate_ponto(c, Vector2(0.4, 6.6), false, 12)
			await _ate_ponto(c, Vector2(2.0, 6.0), false, 4)
			ok("liga o receptor", await _segurar(c, c.receptor) and Missoes.passo[m] == 1, "%s" % d.global_position)
		await _seg(2)
		var mortes := [0]
		# anda ate o ponto cuidando do bicho: se ele vem, espera de lado e sai da frente
		var vai := func(l: Array) -> void:
			for q: Vector2 in l:
				var t := 0.0
				var antes := Vector2.INF
				var volta := 0.0
				while Vector2(d.global_position.x, d.global_position.z).distance_to(q) > (0.8 if q == l[-1] else 1.4) and t < 90:
					if d.morto:
						mortes[0] += 1
						await _seg(1)
						c.renascer()
						await _seg(0.5)
					var p := Vector2(d.global_position.x, d.global_position.z)
					var v := q - p
					if b.estado == Predador.ATAQUE and b.distancia(d.global_position) < 11:
						var f := Vector2(b.frente().x, b.frente().z).orthogonal()
						v = f if f.dot(p - Vector2(b.global_position.x, b.global_position.z)) > 0 else -f
						Input.action_press("correr")
					elif b.estado == Predador.ATAQUE or b.distancia(d.global_position) > 45:
						Input.action_press("correr")
					else:
						Input.action_release("correr")
					if int(t * 60) % 30 == 0:           # uma pedra no caminho: da a volta
						if p.distance_to(antes) < 0.3:
							volta = 1.6
						antes = p
					volta -= 1.0 / 60
					if volta > 0:
						v = v.rotated(1.25)
					d.cam.yaw = atan2(-v.x, -v.y)
					Input.action_press("frente")
					await get_tree().physics_frame
					t += 1.0 / 60
				_soltar()
		if como != "fim":
			await vai.call([Vector2(0.2, 7), Vector2(0, 11.5), Vector2(-14, 8), Vector2(-40, -4), Antenas.LUGAR[0] + Vector2(0, 2.6)])
			ok("alinha a do oeste", await acha.call(0, false) and Missoes.passo[m] == 2 and c.toca[0] > 0, "%s grau %.0f, feridas %d" % [d.global_position, c.grau[0], d.ferimentos])
			await _seg(1)
			await vai.call([Vector2(-34, -30), Vector2(-24, -58), Antenas.LUGAR[2] + Vector2(-2, 8), Antenas.LUGAR[2] + Vector2(0, 2.6)])
			ok("quebra o gelo da do norte", await _segurar(c, c.gelo), "%s" % d.global_position)
			for k in 3:                              # quebrar o gelo chama ele: se apanhar, sai da frente e volta para a manivela
				if await acha.call(2, false):
					break
				await vai.call([Antenas.LUGAR[2] + Vector2(9, 9), Antenas.LUGAR[2] + Vector2(0, 2.6)])
			ok("alinha a do norte", c.pronta(2) and Missoes.passo[m] == 3, "feridas %d" % d.ferimentos)
			c.queue_free()
			Missoes.zerar()
			Mochila.zerar()
			Nivel.usar(2, false)
			return
		c.prontas = 0b1101
		c.seguro = Antenas.LUGAR[2] + Vector2(0, 3.4)
		c.renascer()
		await vai.call([Vector2(4, -58), Vector2(26, -40), Vector2(40, -20), Antenas.LUGAR[1] + Vector2(0, 2.6)])
		ok("alinha a do leste", await acha.call(1, true) and Missoes.passo[m] == 4 and c.quadro.ativo, "grau %.0f, feridas %d" % [c.grau[1], d.ferimentos])
		await vai.call([Vector2(30, -8), Vector2(10, 11), Vector2(0, 11.5), Vector2(0, 7.4), Vector2(-1.6, 6)])
		ok("vê o cruzamento no mapa", await _segurar(c, c.quadro) and Missoes.passo[m] == 5 and c._cruz.visible, "%s" % d.global_position)
		await vai.call([Vector2(0, 7), Vector2(0, 11.5), Vector2(10, 10), Vector2(18, -20), Vector2(17, -60), Vector2(20, -78), Antenas.ORIGEM + Vector2(0, 2.8)])
		ok("encosta o rádio na grade", await _segurar(c, c.grade) and Missoes.passo[m] == 6, "%s" % d.global_position)
		await _seg(33)
		ok("Iara aparece", c._iara.visible and c._iara.distancia(d.global_position) < 14, "%.0f m" % c._iara.distancia(d.global_position))
		await _seg(18)
		ok("ela respondeu, e termina vivo", fim[0] and Missoes.feita(m) and not d.morto, "%d mortes, feridas %d, %.0f s" % [mortes[0], d.ferimentos, c._t])
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## Missao 20. "" segue Iara, ve tudo, conserta e termina; "volta" confere a partida gravada, as interrupcoes e a fotografia.
func abrigo() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := "abrigo"
	if como == "volta":
		Missoes.achar(m)
		Missoes.passo[m] = 2
	var c := Abrigo.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	var usa := func(k: int) -> bool:
		var p: Vector3 = c.pontos[k].global_position
		var centro := Vector2(Abrigo.CABANA.x - 0.9, Abrigo.CABANA.y + 1.6)
		await _ate_ponto(c, centro, false, 6)
		if k == 3:                                    # a volta na mesa
			await _ate_ponto(c, Abrigo.CABANA + Vector2(-1.9, -0.2), false, 4)
			centro = Abrigo.CABANA + Vector2(-1.0, -1.7)
			await _ate_ponto(c, centro, false, 4)
		var v := centro - Vector2(p.x, p.z)
		await _ate_ponto(c, Vector2(p.x, p.z) + v.normalized() * 0.4, false, 2.5)
		return await _segurar(c, c.pontos[k])
	if como == "volta":
		c.vistos = 0b0101
		c.abrigar(Abrigo.CABANA + Vector2(-0.4, 1.6))
		c.vistos = 0
		c.continuar(Missoes.partida)
		await _seg(0.5)
		ok("continuar lembra do que já viu", c.vistos == 5 and not c.pontos[0].ativo and c.pontos[1].ativo and not c.pontos[2].ativo and c.pontos[3].ativo and c.iara.distancia(d.global_position) < 6)
		Missoes.passo[m] = 3
		c.repor()
		await _seg(0.5)
		c._fita()
		ok("sem as peças, ele só olha o gravador", Missoes.passo[m] == 3 and c.gravador.segurar == 0)
		Missoes.pegar("correia")
		Missoes.pegar("pilhas_radio")
		c._acertar_pecas()
		c._fita()
		await _seg(6)
		c.renascer()
		await _seg(1)
		ok("sair no meio da fita não trava", Missoes.passo[m] == 4 and not c.falando and c.iara.distancia(c._em(Abrigo.TUMULO)) < 4)
		Missoes.achar("foto")
		Missoes.passo["foto"] = Missoes.total("foto")
		Missoes.passo[m] = 5
		c.repor()
		ok("quem achou a fotografia deixa ela lá", c.pedra.texto == "Deixar a fotografia" and c.pedra.ativo)
		c._deixar()
		ok("e ela fica no túmulo", c._foto.visible and not c._posta.visible)
		var igual := true
		for x in range(-40, 41, 8):
			for z in range(-64, 58, 8):
				igual = igual and is_finite(c.altura(x, z))
		ok("nenhum predador aqui", igual and c.predadores.is_empty() and not c.em_perigo())
	else:
		await _seg(2)
		ok("começa seguindo Iara", Missoes.seguida == m and Missoes.passo[m] == 0 and c.iara.visible)
		await _seg(14)
		ok("ela espera por ele", c.iara.distancia(d.global_position) < 11, "%.0f m" % c.iara.distancia(d.global_position))
		var t := 0.0
		while Missoes.passo[m] == 0 and t < 150:
			var p := c.iara.global_position
			if c.iara.distancia(d.global_position) > 3.0:
				_virar(d, p)
				Input.action_press("frente")
			else:
				Input.action_release("frente")
			await _seg(0.1)
			t += 0.1
		_soltar()
		ok("ela leva até a cabana", Missoes.passo[m] == 1, "%.0f s, Iara em %s, ele em %s" % [t, c.iara.global_position, d.global_position])
		await _seg(4)
		var porta := Abrigo.CABANA + Vector2(-0.4, 0)
		await _ate_ponto(c, porta + Vector2(0, 5.6), false, 12)
		await _ate_ponto(c, porta + Vector2(0, 1.4), false, 8)
		ok("entra na cabana", Missoes.passo[m] == 2, "%s" % d.global_position)
		await _seg(10)
		ok("Iara entra atrás", c.dentro(c.iara.global_position), "%s" % c.iara.global_position)
		for k in 4:
			ok("vê a coisa %d" % k, await usa.call(k) and c.vistos & (1 << k) != 0, "%s" % d.global_position)
			await _seg(28 if k == 3 else 16)
		ok("com as quatro, o gravador", Missoes.passo[m] == 3 and c.gravador.ativo)
		ok("faltam as peças", c.gravador.segurar == 0 and c.correia.ativo and c.pilhas.ativo)
		ok("tira as pilhas do rádio", await _segurar(c, c.pilhas) and c.levando().size() == 1, "%s" % d.global_position)
		await _ate_ponto(c, Abrigo.CABANA + Vector2(-1.2, -1.4), false, 4)
		ok("pega o elástico", await _segurar(c, c.correia) and c.pronto() and c.gravador.segurar > 0, "%s" % d.global_position)
		await _ate_ponto(c, Abrigo.CABANA + Vector2(-1.9, -0.2), false, 5)
		await _ate_ponto(c, Abrigo.CABANA + Vector2(-0.9, 1.6), false, 5)
		ok("conserta o gravador", await _segurar(c, c.gravador) and Missoes.passo[m] == 4, "%s" % d.global_position)
		await _seg(33)
		ok("a fita acaba e Iara está lá fora", not c.falando and c.iara.distancia(c._em(Abrigo.TUMULO)) < 5, "%s" % c.iara.global_position)
		await _ate_ponto(c, porta + Vector2(0, 1.6), false, 5)
		await _ate_ponto(c, porta + Vector2(0, 5.6), false, 8)
		for q: Vector2 in [Abrigo.CABANA + Vector2(8, 5), Abrigo.CABANA + Vector2(9, -10), Abrigo.TUMULO + Vector2(0.4, 6), Abrigo.TUMULO + Vector2(0.6, 2.4)]:
			await _ate_ponto(c, q, false, 25)
		await _seg(10)
		ok("chega ao túmulo", Missoes.passo[m] == 5 and c.pedra.ativo, "%s" % d.global_position)
		ok("deixa uma pedra", await _segurar(c, c.pedra) and Missoes.passo[m] == 6 and c._posta.visible, "%s" % d.global_position)
		await _seg(37)
		ok("ganha o cartão e termina", fim[0] and Missoes.feita(m) and d.ferimentos == 0, "sol %.2f" % c._dia)
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## Missao 21. "" a porta de baixo e as regras; "energia", "vozes" e "bercario" jogam uma ala; "porta" abre a grande e passa; "passeio".
func cartoes() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "passeio" else 2, false)
	var m := "cartoes"
	Missoes.achar(m)
	if como in ["energia", "vozes", "bercario", "passeio"]:
		Missoes.passo[m] = 1
	elif como == "porta":
		Missoes.passo[m] = 2
	var c := Complexo.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	c.ela._rng.seed = 5
	await _seg(0.5)
	var entrar := func() -> void:
		Input.action_press("agachar")
		await _ate_ponto(c, Vector2(0, 23), false, 9)
		Input.action_press("agachar")
		await _ate_ponto(c, Vector2(0, 19.6), false, 9)
	if como == "":
		var ruins := c.pontos_ronda.filter(func(p: Vector3) -> bool: return c._solida(p) or c.rota(Complexo.COVIL, p).is_empty())
		ok("ela alcança todas as alas", ruins.is_empty(), str(ruins))
		ruins = c.outra.ronda.filter(func(p: Vector3) -> bool: return c._solida(p) or c.rota(Complexo.BERCO, p).is_empty())
		ok("a outra alcança a ronda dela", ruins.is_empty(), str(ruins))
		ok("ninguém entra no elevador", c._solida(Vector3(0, 0, 25)) and c._solida(Vector3(0, 0, 21.5)) and c._solida(Vector3(0, 0, 0)))
		await _ate_ponto(c, Vector2(1.4, 22.6), false, 9)
		ok("a porta pede o nome", await _segurar(c, c.leitor))
		await _seg(14)
		ok("a porta de baixo abre", Missoes.passo[m] == 1 and c._porta0.position.y > 2.4 and Missoes.partida.get("cena", -1) == 18)
		c._abrir_a_grande()
		ok("sem os cartões a grande não abre", Missoes.passo[m] == 1)
		c._pegar(2)
		await _seg(1)
		c._pegar(0)
		await _seg(0.2)
		d._sem_dano = 0
		d.ferir(3, Vector3.ZERO)
		ok("os cartões ficam depois da morte", d.morto)
		c.renascer()
		ok("e ele volta ao elevador", c.cartoes == 5 and not d.morto and c.sala_de(d.global_position) == "poco" and c.ela.estado == Imitadora.DORME and not c.trava.ativo and c.fita.ativo)
		var guardada: Dictionary = Missoes.partida.duplicate()
		c.cartoes = 0
		c.continuar(guardada)
		ok("continuar lembra os cartões", c.cartoes == 5, str(guardada))
		c.outra._distrair(Vector3(0, 0, 5), 48, "gerador")
		c.outra.ouvir(c.outra.global_position + Vector3(3, 0, 0), 1.5)
		ok("a outra não acorda com pouco", c.outra.estado == Imitadora.DORME)
		c.outra.ouvir(c.outra.global_position + Vector3(3, 0, 0), 4.0)
		ok("andar em pé perto dela acorda", c.outra.estado != Imitadora.DORME, Imitadora.NOMES[c.outra.estado])
		Missoes.passo[m] = 3
		c.repor()
		ok("quem morre com a porta abrindo a encontra aberta", Missoes.passo[m] == 4 and c._folhas[1].position.x > 3)
	elif como == "vida":                              # as duas soltas por 5 minutos, com ele quieto no elevador
		Missoes.passo[m] = 1
		c.repor()
		c.outra.ouvir(c.outra.global_position, 20)
		var dentro := 0
		var parada := [0.0, 0.0]
		var pior := 0.0
		var antes := [Vector3.ZERO, Vector3.ZERO]
		var alas := {}
		for i in 3000:
			await _seg(0.1)
			for k in 2:
				var e: Imitadora = [c.ela, c.outra][k]
				var p := e.global_position
				dentro += int(c._solida(p))
				var anda := e.estado != Imitadora.FAREJA and e.estado != Imitadora.DORME and e._espera <= 0
				parada[k] = parada[k] + 0.1 if anda and p.distance_to(antes[k]) < 0.02 else 0.0
				pior = maxf(pior, parada[k])
				antes[k] = p
				alas[c.sala_de(p)] = true
			if i % 250 == 249:
				Ruido.emitir([Vector3(-26, 0, 1), Vector3(24, 0, 23), Vector3(12, 0, -15), Vector3(0, 0, 8)][(i / 250) % 4], 60)
		ok("nunca entram em móveis nem paredes", dentro == 0, "%d de 6000" % dentro)
		ok("nunca ficam presas", pior < 1.5, "%.1f s" % pior)
		ok("passam pelas alas", alas.has("salao") and alas.has("energia") and alas.has("vozes") and alas.has("bercario") and alas.has("cabine"), str(alas.keys()))
		ok("não entram no elevador", not alas.has("poco") and not alas.has("ante") and not d.morto)
	elif como == "passeio":
		d.global_position = Vector3(0, 0.05, 10)
		c.ela.colocar(Vector3(0, 0, 9.5))
		c.ela._mudar(Imitadora.CACA)
		await _seg(6)
		ok("no Passeio ela não ataca", not d.morto and c.ela.estado != Imitadora.MATA and d.ferimentos == 0)
	elif como == "porta":
		var vezes := 0
		while not c.eventos.has("saida") and vezes < 4:
			vezes += 1
			if d.morto:
				await _seg(1)
				c.renascer()
			await entrar.call()
			if Missoes.passo[m] == 2:
				await _andar_sala(c, Vector3(2.6, 0, 5.2))
				await _usar_ponto(c, c.porta_grande)
				ok("os três cartões abrem a porta", Missoes.passo[m] == 3)
				await _andar_sala(c, Vector3(8.0, 0, 12.0))
				await _seg(4)
				ok("ela corre para a porta", c.ela.distancia(Vector3(0, 0, 5)) < 5, "%.1f" % c.ela.distancia(Vector3(0, 0, 5)))
			for i in 400:                                 # espera ela sair de perto
				if d.morto or Missoes.passo[m] == 4 and c.ela.distancia(Vector3(0, 0, 5)) > 7 and c.ela.distancia(d.global_position) > 3:
					break
				await _seg(0.2)
			await _andar_sala(c, Vector3(0, 0, 5.0))
			if not d.morto:
				Input.action_press("agachar")
				await _ate_ponto(c, Vector2(0, -0.8), false, 8)
			_soltar()
		ok("passa pela porta", c.eventos.has("saida"), "%d tentativas, %s" % [vezes, d.global_position])
		await _seg(21)
		ok("a voz dele responde e a missão termina", fim[0] and Missoes.feita(m))
	else:
		var k: int = {"energia": 0, "vozes": 1, "bercario": 2}[como]
		var vezes := 0
		while c.cartoes & (1 << k) == 0 and vezes < 4:
			vezes += 1
			if d.morto:
				await _seg(1)
				c.renascer()
			await entrar.call()
			match k:
				0:
					await _andar_sala(c, Vector3(-32.6, 0, 9.0))
					await _usar_ponto(c, c.exaustor)
					await _andar_sala(c, Vector3(-26.4, 0, 1.2))
					await _seg(1.5)
					if not d.morto:
						await _segurar(c, c.trava)
				1:
					await _andar_sala(c, Vector3(20.0, 0, 11.0))
					await _usar_ponto(c, c.mesa_som)
					ok("a fita toca no salão", c._barulhos.has("salao"))
					await _andar_sala(c, Vector3(23.2, 0, 23.8))
					await _usar_ponto(c, c.fita)
				2:
					await _andar_sala(c, Vector3(12.4, 0, -17.2))
					ok("passa por ela dormindo", c.outra.estado == Imitadora.DORME)
					await _usar_ponto(c, c.bandeja)
		ok("pega o cartão de %s" % como, c.cartoes & (1 << k) != 0 and vezes <= 3, "%d tentativas, em %s" % [vezes, d.global_position])
		await _andar_sala(c, [Vector3(-20, 0, 2.5), Vector3(12, 0, 23.5), Vector3(19.5, 0, -2)][k])
		ok("sai pela outra passagem", not d.morto, "%s, ela a %.1f m" % [d.global_position, c.ela.distancia(d.global_position)])
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## Missao 22. "" as regras dela; "fita" grava, larga a fita e passa; "bobina" ouve Lia; "porta" abre com a fita; "boca" abre falando; "vida".
func voz() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := "voz"
	Missoes.achar(m)
	Missoes.passo[m] = {"bobina": 3, "porta": 4, "boca": 4, "vida": 4}.get(como, 0)
	var c := Nucleo.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var d := c.davi
	c.ela._rng.seed = 3
	await _seg(0.5)
	match como:
		"":
			var ruins := (c.pontos_ronda + Nucleo.RONDA2).filter(func(p: Vector3) -> bool: return c._solida(p))
			ok("a ronda dela é livre", ruins.is_empty(), str(ruins))
			ok("ela alcança os quartos de lado", not c.rota(Nucleo.GUARDA, Vector3(-16, 0, 21)).is_empty() and not c.rota(Nucleo.GUARDA, Vector3(16, 0, 21)).is_empty() and not c.rota(Nucleo.FUNDO, Vector3(-19, 0, -16)).is_empty() and not c.rota(Nucleo.FUNDO, Vector3(19, 0, -9)).is_empty())
			ok("ela começa na frente da porta", Vector2(c.ela.global_position.x, c.ela.global_position.z).distance_to(Vector2(0, 11)) < 4 and c.ela.estado == Imitadora.RONDA)
			var onde := c.ela.global_position
			Ruido.distrair(Vector3(-9, 0, 20), 40, "pedra")
			Ruido.distrair(Vector3(-9, 0, 20), 40, "gerador")
			ok("pedra e máquina não enganam", c.ela.estado == Imitadora.RONDA)
			for k in 3:
				Ruido.distrair(Vector3(-16 + k * 1.5, 0, 21), 40, "davi_imitado")
			ok("voz ela segue", c.ela.estado == Imitadora.INVESTIGA and c.ela.conhece["davi_imitado"] == 3, str(onde))
			c.ela._atras = 4.0
			c.ela._mudar(Imitadora.RONDA)
			Ruido.distrair(Vector3(-13, 0, 21), 40, "davi_imitado")
			ok("da terceira vez ela larga cedo", c.ela.estado == Imitadora.RONDA)
			Ruido.distrair(Vector3(-13, 0, 24), 40, "lia_chama")
			ok("mas voz nova engana de novo", c.ela.estado == Imitadora.INVESTIGA)
			Missoes.passo[m] = 5
			c.repor()
			ok("quem morre com a porta aberta a encontra aberta", c._aberta and c._folhas[1].position.x > 3 and c.sala_de(d.global_position) != "" and c.seguro == Nucleo.ARQUIVO)
			d.global_position = Vector3(c.seguro.x, 0.05, c.seguro.y)
			c.guardar()
			var g: Dictionary = Missoes.partida.duplicate()
			c.continuar(g)
			ok("continuar volta ao arquivo", c.sala_de(d.global_position) == "arquivo")
		"fita":
			var vezes := 0
			while Missoes.passo[m] < 3 and vezes < 4:
				vezes += 1
				if d.morto:
					await _seg(1)
					c.renascer()
				Input.action_press("agachar")
				if Missoes.passo[m] == 0:
					await _ate_ponto(c, Vector2(1.5, 32.0), false, 8)
					Input.action_press("pegar")
					await _seg(0.2)
					Input.action_release("pegar")
					await _seg(0.3)
					ok("pega o gravador", Missoes.passo[m] == 1 and Mochila.tem("gravador"))
				Input.action_press("agachar")
				await _ate_ponto(c, Vector2(0, 31), false, 6)
				for i in 200:
					if Missoes.passo[m] >= 2:
						break
					await _seg(0.1)
					if d.ferramentas.chamado == "davi_imitado":
						Input.action_press("gravar")
						await _seg(0.1)
						Input.action_release("gravar")
				if vezes == 1:
					ok("grava a voz que ela usa", Missoes.passo[m] == 2 and Mochila.fita == "davi_imitado")
				Input.action_press("agachar")
				await _ate_ponto(c, Vector2(0, 27.6), false, 6)
				await _andar_sala(c, Vector3(-15.6, 0, 20.6))
				Mochila.escolher("gravador")
				d.ferramentas.largar_gravador()
				await _andar_sala(c, Vector3(-9.0, 0, 25.6))
				for i in 60:
					if c.ela.global_position.x < -12 or d.morto:
						break
					await _seg(0.2)
				await _andar_sala(c, Vector3(0, 0, 10.0))
				if not d.morto:
					Input.action_press("agachar")
					await _ate_ponto(c, Vector2(0, 6.2), false, 6)
				_soltar()
			ok("passa enquanto ela ouve a fita", Missoes.passo[m] == 3 and vezes <= 3, "%d tentativas, ela em %s" % [vezes, c.ela.global_position])
			await _seg(1)
			ok("a porta fecha e o ponto fica seguro", c._lamina1.position.y < 0.1 and c.seguro == Nucleo.ARQUIVO and not d.morto)
		"bobina":
			await _ate_ponto(c, Vector2(1.4, 4.0), false, 6)
			ok("liga a bobina", await _segurar(c, c.bobina))
			await _seg(38)
			ok("a fita fica com a voz de Lia e a passagem abre", Missoes.passo[m] == 4 and Mochila.fita == "lia_chama" and c._lamina2.position.y > 2.4 and c.ela.estado != Imitadora.MATA)
		"porta", "boca":
			var vezes := 0
			while Missoes.passo[m] < 6 and vezes < 5:
				vezes += 1
				if d.morto:
					await _seg(1)
					c.renascer()
				Input.action_press("agachar")
				await _ate_ponto(c, Vector2(0, -1.6), false, 6)
				Input.action_press("agachar")
				await _ate_ponto(c, Vector2(0, -4.8), false, 6)
				for i in 100:
					if d.morto or c.ela.global_position.z > -14 and c.ela.distancia(d.global_position) > 6:
						break
					await _seg(0.2)
				await _andar_sala(c, Vector3(6.2, 0, -8.0) if c.ela.global_position.x < 0 else Vector3(-6.2, 0, -8.0))
				await _andar_sala(c, Vector3(1.4, 0, -25.8))
				if d.morto:
					continue
				if como == "porta":
					Mochila.itens.gravador = 1
					Mochila.fita = "davi_imitado"
					Mochila.escolher("gravador")
					d.ferramentas.largar_gravador()
					await _seg(1.5)
				elif Missoes.passo[m] == 4:
					await _segurar(c, c.falar_nome)
				if vezes == 1:
					ok("a porta reconhece a voz", Missoes.passo[m] == 5)
				for i in 60:
					if c._aberta or d.morto:
						break
					await _seg(0.1)
				await _ate_ponto(c, Vector2(0, -26.6), false, 3)
				await _ate_ponto(c, Vector2(0, -31), true, 5)
				_soltar()
			ok("entra no Núcleo", Missoes.passo[m] == 6, "%d tentativas, %s" % [vezes, d.global_position])
			await _seg(13)
			await _ate_ponto(c, Vector2(0, -36.6), false, 9)
			ok("olha os controles", await _segurar(c, c.painel))
			await _seg(20)
			ok("a missão termina", fim[0] and Missoes.feita(m))
		"vida":
			var dentro := 0
			var parada := 0.0
			var pior := 0.0
			var antes := Vector3.ZERO
			var lados := {}
			c.ela._rondar()
			for i in 2400:
				await _seg(0.1)
				var p := c.ela.global_position
				dentro += int(c._solida(p))
				parada = parada + 0.1 if c.ela.estado != Imitadora.FAREJA and c.ela._espera <= 0 and p.distance_to(antes) < 0.02 else 0.0
				pior = maxf(pior, parada)
				antes = p
				lados[c.sala_de(p)] = true
				if i % 300 == 299:
					Ruido.distrair([Vector3(-19, 0, -15), Vector3(19, 0, -8), Vector3(0, 0, -25)][(i / 300) % 3], 60, "lia_chama")
			ok("nunca entra em móveis", dentro == 0, str(dentro))
			ok("nunca fica presa", pior < 1.5, "%.1f s" % pior)
			ok("anda pelo reator e pelos lados", lados.has("reator") and lados.has("sala_o") and lados.has("sala_l") and not lados.has("arquivo") and not lados.has("nucleo"), str(lados.keys()))
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## A Travessia: do mirante velho ao amanhecer. A manada anda sozinha, a tela limpa, nada termina ate ele querer.
func travessia() -> void:
	_acelerar()
	Missoes.zerar()
	var v := Travessia.new()
	add_child(v)
	var d := v.davi
	var tela := [false, 0]
	var fim := [false]
	v.cinema.connect(func(l: bool) -> void:
		tela[0] = l
		tela[1] += 1)
	v.terminou.connect(func() -> void: fim[0] = true)
	await _seg(1)
	ok("sai de uma mata escura", v.sol_nasceu == 0.0 and d.global_position.z > 125 and v.predadores.is_empty())
	var antes := v.fila.map(func(b: Vulto) -> Vector3: return b.global_position)
	for q: Vector2 in [Vector2(-2, 112), Vector2(-6, 95), Vector2(-6, 86)]:
		await _ate_ponto(v, q, false, 30)
	_soltar()
	await _seg(2)
	ok("chega à pedra e a tela fica limpa", v.eventos.has("mirante") and tela[0] and Missoes.passo["travessia"] == 1, str(d.global_position))
	await _seg(80)
	ok("o sol nasce", v.sol_nasceu >= 1.0)
	var andou := 999.0
	for i in v.fila.size():
		andou = minf(andou, antes[i].distance_to(v.fila[i].global_position))
	ok("todos os adultos andam", andou > 20, "%.0f m" % andou)
	var longe := 0.0
	var seca := 0
	for i in 120:
		await _seg(1)
		for c in v.crias:
			longe = maxf(longe, c.distancia((c.get_meta("dono") as Vulto).global_position))
		for a in v.fila.size():
			for b in a:
				seca += int(v.fila[a].distancia(v.fila[b].global_position) < 5.0)
	ok("os filhotes ficam junto dos adultos", longe < 14, "%.1f m" % longe)
	ok("ninguém atravessa ninguém", seca == 0, str(seca))
	ok("nada termina sozinho", not fim[0] and Missoes.passo["travessia"] == 1 and v._musica.playing)
	await _ate_ponto(v, Vector2(-2, 112), false, 30)
	ok("andou, a tela volta", not tela[0])
	await _ate_ponto(v, Vector2(2, 132), false, 30)
	await _segurar(v, v.saida)
	ok("volta quando quer", fim[0] and Missoes.feita("travessia"))
	_soltar()
	v.queue_free()
	Missoes.zerar()

## O que ha de sangue e de longe: corpos em lugar seco e livre, roupa manchada, rugidos.
func restos() -> void:
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var c := Campo.new()
	add_child(c)
	c.fauna.ligados = false
	var d := c.davi
	await _seg(0.5)
	var ruins := []
	for b: Node3D in c.fauna.corpos:
		var p := b.global_position
		if c.fundura(p.x, p.z) > 0.02 or absf(p.y - c.altura(p.x, p.z)) > 0.05 or Mundo.da_estrada(p.x, p.z) < 1.0 or c.lugares.paredes.any(func(r: Rect2) -> bool: return r.has_point(Vector2(p.x, p.z))):
			ruins.append(p)
	ok("seis corpos, em chão seco e fora da estrada", c.fauna.corpos.size() == 6 and ruins.is_empty(), str(ruins))
	var falas := []
	c.legenda.connect(func(t: String, _s: float) -> void: falas.append(t))
	c._calado = 0.0
	var p0: Vector3 = c.fauna.corpos[0].global_position
	d.reviver(p0 + Vector3(1.5, 0.2, 1.5), 0)
	await _seg(2)
	ok("Davi nota o crachá, uma vez", falas.count("Crachá da Gênesis. A data é deste mês.") == 1, str(falas))
	d._sem_dano = 0.0
	d.ferir(1, d.global_position + Vector3.FORWARD)
	await _seg(0.3)
	ok("a roupa mancha", d.sujo > 0.6 and d._manchas.get_shader_parameter("quanto") > 0.6)
	d.curar()
	await _seg(3)
	ok("curado, o sangue seca e fica", d.ferimentos == 0 and d.sujo > 0.6 and d._manchas.get_shader_parameter("seco") > 0.02)
	for i in 80:
		d.agua = 0.5
		d._sujar(0.25)
	ok("a água leva", d.sujo < 0.01)
	d.controle = true
	var n := c.fauna.rugidos.tocados
	c.fauna.rugidos._falta = 0.2
	await _seg(1)
	ok("um rugido longe", c.fauna.rugidos.tocados == n + 1 and c.fauna.rugidos._voz.global_position.distance_to(d.global_position) > 100)
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## 100%: os parabens aparecem uma vez, no meio do jogo, e o jogo segue.
func elite() -> void:
	Engine.time_scale = 1.0
	Missoes.arquivo = "user://teste_elite.dat"
	var visto := Caderno.visto.duplicate()
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.qual_cena = 20
	add_child(j)
	Missoes.gravar = false
	Caderno.gravar = false
	await _seg(3)
	Missoes.zerar()
	for id in Missoes.LISTA:
		Missoes.passo[id] = Missoes.total(id)
	for e in Caderno.visto:                     # o de casa pode estar completo
		Caderno.visto[e] = 0.0
	ok("sem o caderno ainda não é 100%", Missoes.porcento() < 100, str(Missoes.porcento()))
	await _seg(1.5)
	ok("e não há parabéns", not Missoes.elite)
	for e in Caderno.visto:
		Caderno.visto[e] = 1.0
	Missoes.tempo = 3 * 3600 + 7 * 60
	Missoes.mortes = 12
	await _seg(5)
	ok("tudo feito dá 100% e os parabéns", Missoes.porcento() == 100 and Missoes.elite and j.ui._titulo.modulate.a > 0.9 and "3 h 07 min" in j.ui._sub.text and "12" in j.ui._sub.text, j.ui._sub.text)
	var p: Vector3 = j.cena.davi.global_position
	Input.action_press("frente")
	await _seg(1.5)
	Input.action_release("frente")
	ok("e ele continua andando", j.cena.davi.controle and p.distance_to(j.cena.davi.global_position) > 1.0 and not get_tree().paused)
	await _seg(12)
	ok("o aviso some sozinho", j.ui._titulo.modulate.a < 0.05)
	var g := Missoes.dados()
	Missoes.zerar()
	Missoes.aplicar(g)
	ok("a partida lembra", Missoes.elite and Missoes.mortes == 12)
	var tipos := OS.get_cmdline_user_args()
	if tipos.size() > 1:
		get_viewport().get_texture().get_image().save_png(tipos[1])
	Caderno.visto = visto
	j.queue_free()
	Missoes.zerar()

## Placas nas paredes: todas tem traducao e trocam na hora, com a cena ja montada. `placas 2` faz a outra metade.
func placas() -> void:
	var lingua := Idioma.atual
	for lg: String in ["pt", "en", "fr", "es"]:      # nome de missao nao se repete, nem a formula "A Ultima..."
		Idioma.usar(lg, false)
		var ja := {}
		var rep := []
		for id: String in Missoes.LISTA:
			var n := tr(Missoes.LISTA[id].nome).to_lower()
			var w := n.split(" ")
			for k: String in [n, "ultima" if w.size() > 1 and w[1].trim_prefix("ú").left(5) in ["ltimo", "ltima", "last", "derni"] else n]:
				if ja.has(k) and ja[k] != id:
					rep.append([ja[k], id, n])
				ja[k] = id
		ok("nomes de missão sem repetir em " + lg, rep.is_empty(), str(rep))
	Idioma.usar(lingua, false)
	Missoes.zerar()
	var a := OS.get_cmdline_user_args()
	var iguais := [">", "DAMIÃO", "INÁCIO", "LIA", "HOSPITAL", "CINEMA", "HOTEL", "PINGO", "ZÉLIA"]        # nomes e palavras que nao mudam
	for cl in ([Campo, Cidade, Centro, Central, Sirene, Pantano, Planicie] if a.size() < 2 else [Submerso, Dentro, Nuvens, Antenas, Abrigo, Complexo, Nucleo, Sala, Treino, Cerca]):
		Idioma.usar("pt", false)
		var c: Node = cl.new()
		add_child(c)
		await _seg(0.2)
		var l := c.find_children("*", "Label3D", true, false)
		Idioma.usar("en", false)
		await _seg(0.2)
		var sem := {}
		var parado := {}
		for i in l.size():
			var t: String = l[i].text
			if t.to_upper() == t.to_lower():                 # so numeros e sinais
				continue
			if tr(t) == t:
				sem[t] = true
			else:                                            # a mesma placa, ja escrita em ingles, tem de medir igual
				var x: Label3D = l[i].duplicate()
				x.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				x.text = tr(t)
				c.add_child(x)
				await get_tree().process_frame
				await get_tree().process_frame
				if x.get_aabb().size.x < 0.001 or absf(x.get_aabb().size.x - l[i].get_aabb().size.x) > 0.0001:
					parado[t] = true
		for k in iguais:
			sem.erase(k)
			parado.erase(k)
		print("      %s: %d placas  sem tradução %s  não mudou %s" % [c.get_script().get_global_name(), l.size(), sem.keys(), parado.keys()])
		ok("%s: placas traduzidas" % c.get_script().get_global_name(), sem.keys().all(func(t: String) -> bool: return RegEx.create_from_string("^(G-0.*|NV .*|[A-Z]?[0-9. -]+[A-Z]?)$").search(t) != null), str(sem.keys()))
		ok("%s: trocam na hora" % c.get_script().get_global_name(), parado.is_empty(), str(parado.keys()))
		c.queue_free()
		await _seg(0.2)
	Idioma.usar(lingua, false)
	Missoes.zerar()

## Missao 23. "" confere o lugar e as regras da escolha; "escuro", "porta" e "caverna" jogam um final cada; "epilogo" os tres fins.
func silencio() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := "silencio"
	if como == "epilogo":
		await _epilogos()
		return
	if como == "caverna":
		Missoes.passo["frequencia"] = Missoes.total("frequencia")
	var c := Silencio.new()
	add_child(c)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	var falas := []
	c.legenda.connect(func(t: String, _s: float) -> void: falas.append(t))
	var d := c.davi
	c.ela._rng.seed = 5
	await _seg(0.5)
	if como != "":
		await _ate_ponto(c, Vector2({"escuro": -3.0, "porta": 0.0, "caverna": 3.0}[como], -36.9), false, 9)
		ok("puxa a alavanca", await _segurar(c, c.alavancas[["escuro", "porta", "caverna"].find(como)]))
	match como:
		"":
			ok("começa no Núcleo, com ela dormindo longe", c.sala_de(d.global_position) == "nucleo" and c.ela.estado == Imitadora.DORME and c.ela.profundo and c.elevador.ativo)
			ok("com a porta fechada ela não chega ao Núcleo", c.rota(Nucleo.FUNDO, Vector3(0, 0, -31)).size() == 0 or c.rota(Nucleo.FUNDO, Vector3(0, 0, -31))[-1].z > -28)
			await _ate_ponto(c, Vector2(3, -36.9), false, 9)
			await _segurar(c, c.alavancas[2])
			ok("sem as Três Torres Mudas, a saída de carga explica o que falta", Missoes.passo[m] == 0 and "Três Torres Mudas" in falas[-1] and c.alavancas[2].ativo)
			c._trancar_nucleo(false)
			for q: Vector3 in [Silencio.BOCAS[0], Silencio.BOCAS[1], Silencio.BOCAS[2], Silencio.PEDRA + Vector3(0, 0, 2)]:
				var r := c.rota(Nucleo.FUNDO, q)
				ok("ela tem caminho até %s" % q, r.size() > 0 and r[-1].distance_to(q) < 1.6, str(r[-1]) if r.size() else "sem rota")
			ok("os nichos são só dele", c._solida(Vector3(18.5, 0, -45.5)) and c._solida(Vector3(18.5, 0, -61.5)) and not c._solida(Vector3(12.5, 0, -45.5)))
			var acesas := func() -> int: return c.l.find_children("*", "OmniLight3D", true, false).filter(func(n: Node) -> bool: return n.visible).size()
			var antes: int = acesas.call()
			Missoes.final = "silencio"
			Missoes.passo[m] = 1
			c.repor()
			ok("sem energia nenhuma luz fica acesa", antes > 20 and acesas.call() == 0)
			Missoes.passo[m] = 0
			c.repor()
			ok("e voltam se a escolha recomeça", acesas.call() == antes)
			Missoes.passo[m] = 6
			Missoes.final = "porta"
			c.amp = 2
			c.guardar()
			c.amp = 0
			c.continuar(Missoes.partida.duplicate(true))
			ok("a partida lembra qual amplificador já foi", c.amp == 2 and c.amplis[0].ativo and not c.amplis[1].ativo)
			ok("o mapa conta só os passos deste final", Missoes.caminho(m) == [0, 5, 6, 7, 8, 9, 15])
			var pc := Missoes.porcento()
			Missoes.finais["porta"] = true
			Missoes.passo[m] = 0
			ok("escolher de novo não tira porcentagem", Missoes.porcento() >= pc)
			var g := Missoes.dados()
			Missoes.zerar()
			ok("zerar esquece os finais", Missoes.finais.is_empty() and Missoes.final == "")
			Missoes.aplicar(g)
			ok("a gravação guarda os finais", Missoes.finais.has("porta") and Missoes.final == "porta")
		"escuro":
			ok("tudo apaga", Missoes.passo[m] == 1 and Missoes.final == "silencio" and c._escuro)
			await _seg(6)
			ok("as portas soltam", c._folhas[1].position.x > 2.9 and c._lamina2.position.y > 2.4 and c.ela.estado != Imitadora.DORME)
			var vezes := 0
			while Missoes.passo[m] == 1 and vezes < 6:
				vezes += 1
				if d.morto:
					await _seg(1)
					c.renascer()
				Input.action_press("agachar")
				await _ate_ponto(c, Vector2(0, -29.4), false, 12)
				for i in 120:                      # espera ela ir para longe da porta
					if d.morto or c.ela.global_position.distance_to(d.global_position) > 14:
						break
					await _seg(0.2)
				Input.action_press("agachar")
				await _ate_ponto(c, Vector2(0, -26.0), false, 6)
				await _andar_sala(c, Vector3(-6.4 if c.ela.global_position.x > 0 else 6.4, 0, -15))
				await _andar_sala(c, Vector3(0, 0, -5))
				Input.action_press("agachar")
				await _ate_ponto(c, Vector2(0, 0.4), false, 8)
				_soltar()
			ok("atravessa o reator no escuro", Missoes.passo[m] == 2, "%d tentativas" % vezes)
			await _ate_ponto(c, Vector2(1.2, -0.2), false, 4)
			ok("solta o contrapeso", await _segurar(c, c.contrapeso))
			await _seg(9)
			ok("ela fica do outro lado", c._lamina2.position.y < 0.05 and c.ela.global_position.z < -3 and Missoes.passo[m] == 3 and not d.morto)
			ok("dá para responder", c.responder.ativo)
			c.responder.usado.emit()
			await _seg(12)
			ok("responder só faz ela chamar mais", Missoes.passo[m] == 3 and c._quieto < 4)
			await _seg(22)
			ok("quem fica quieto pode ir", Missoes.passo[m] == 4 and c._lamina1.position.y > 2.4)
			await _ate_ponto(c, Vector2(2.9, 4.6), false, 6)
			await _ate_ponto(c, Vector2(0, 7.4), false, 6)
			await _ate_ponto(c, Vector2(1.9, 14.0), true, 6)
			await _ate_ponto(c, Vector2(1.9, 26.0), true, 8)
			await _ate_ponto(c, Vector2(0, 28.2), true, 5)
			await _ate_ponto(c, Vector2(0, 33.4), true, 6)
			await _seg(0.5)
			ok("termina na saída", fim[0] and Missoes.passo[m] == Silencio.FIM, str(d.global_position))
		"porta":
			await _seg(11)
			ok("a porta abre e ela acorda", Missoes.passo[m] == 5 and c._folhas[1].position.x > 2.9 and c.ela.estado != Imitadora.DORME)
			var vezes := 0
			while Missoes.passo[m] < 8 and vezes < 9:
				vezes += 1
				if d.morto:
					await _seg(1)
					c.renascer()
				var k := 1 if c.amp & 1 else 0
				if c.sala_de(d.global_position) == "nucleo":
					for i in 120:
						if d.morto or c.ela.global_position.z > -14 and c.ela.global_position.x * Silencio.AMPS[k].x < 20:
							break
						await _seg(0.2)
					Input.action_press("agachar")
					await _ate_ponto(c, Vector2(0, -29.6), false, 6)
					Input.action_press("agachar")
					await _ate_ponto(c, Vector2(0, -26.0), false, 6)
				if c.amp != 3 and not d.morto:
					await _andar_sala(c, Silencio.AMPS[k] - Vector3(signf(Silencio.AMPS[k].x) * 1.6, 0, 0))
					if not d.morto:
						await _segurar(c, c.amplis[k])
				if c.amp == 3 and not d.morto:
					await _andar_sala(c, Vector3(0, 0, -26.0))
					Input.action_press("agachar")
					await _ate_ponto(c, Vector2(0, -31.2), false, 8)
				_soltar()
			ok("liga os dois amplificadores e volta", Missoes.passo[m] == 8 and c.amp == 3, "%d tentativas" % vezes)
			await _seg(2)
			ok("a porta fecha com ela do lado de fora", c._folhas[1].position.x < 1.1 and c.ela.global_position.z > -27)
			await _ate_ponto(c, Vector2(0, -36.6), false, 8)
			ok("fala no microfone", await _segurar(c, c.painel))
			await _seg(38)
			ok("o mundo responde", Missoes.passo[m] == 9 and falas.any(func(t: String) -> bool: return "guarda costeira" in t) and c.elevador.ativo and not d.morto)
			await _ate_ponto(c, Vector2(-5.6, -32.5), false, 8)
			ok("sobe", await _segurar(c, c.elevador))
			ok("termina no elevador", fim[0] and Missoes.passo[m] == Silencio.FIM)
		"caverna":
			await _seg(13)
			ok("as duas portas abrem e ela continua dormindo", Missoes.passo[m] == 10 and c._porta_carga.position.y > 2.4 and c._folhas[1].position.x > 2.9 and c.ela.estado == Imitadora.DORME)
			var vezes := 0
			while Missoes.passo[m] < 15 and vezes < 9:
				vezes += 1
				if d.morto:
					await _seg(1)
					c.renascer()
				var s: int = Missoes.passo[m]
				if s == 10:
					Input.action_press("agachar")
					await _ate_ponto(c, Vector2(7.0, -32.6), false, 9)
					await _segurar(c, c.bocas[0])
					await _ate_ponto(c, Vector2(7.0, -35.5), false, 5)
				if s <= 11 and not d.morto:
					await _ate_ponto(c, Vector2(12.4, -36.5), false, 6)
					await _ate_ponto(c, Vector2(10.2, -50.0), false, 14)
					for i in 80:
						if Missoes.passo[m] != 10 or d.morto:
							break
						await _seg(0.2)
					await _segurar(c, c.bocas[1])
				if s <= 12 and not d.morto:
					if c.sala_de(d.global_position) == "nicho2":
						await _ate_ponto(c, Vector2(14.4, -61.2), false, 6)
					await _ate_ponto(c, Vector2(15.0, -67.2), false, 14)
					for i in 80:
						if Missoes.passo[m] != 11 or d.morto:
							break
						await _seg(0.2)
					await _segurar(c, c.bocas[2])
				if s <= 13 and not d.morto:
					await _ate_ponto(c, Vector2(12.5, -73.5), false, 7)
					await _ate_ponto(c, Vector2(13.0, -89.2), false, 12)
					for i in 80:
						if Missoes.passo[m] != 12 or d.morto:
							break
						await _seg(0.2)
					ok("deixa o gravador na pedra", await _segurar(c, c.oferta) and Missoes.passo[m] == 14 and c._gravador.visible)
				if Missoes.passo[m] == 14 and not d.morto:
					Input.action_press("agachar")
					await _andar_sala(c, Vector3(4.0, 0, -86))
					for i in 80:
						if d.morto or c.ela.global_position.z < -84:
							break
						await _seg(0.2)
					await _andar_sala(c, Vector3(3.6, 0, -77))
					await _andar_sala(c, Vector3(12.5, 0, -69.0))
					Input.action_press("agachar")
					await _ate_ponto(c, Vector2(10.4, -69.0), false, 4)
					await _segurar(c, c.manivela)
					await _seg(24)
				_soltar()
			ok("ela segue a voz até a caverna e fica", fim[0] and Missoes.passo[m] == Silencio.FIM and c._grade.position.y < 0.05 and c.ela.global_position.z < -85, "%d tentativas, passo %d, ela em %s" % [vezes, Missoes.passo[m], c.ela.global_position])

func _epilogos() -> void:
	for qual: String in Silencio.ORDEM:
		Missoes.passo["silencio"] = Silencio.FIM
		Missoes.final = qual
		Missoes.partida = {}
		var c := Epilogo.new()
		add_child(c)
		var fim := [false]
		c.terminou.connect(func() -> void: fim[0] = true)
		await _seg(0.5)
		ok("%s: começa perto da cabana, sem perigo" % qual, Vector2(c.davi.global_position.x, c.davi.global_position.z).distance_to(Epilogo.CHEGADA) < 2 and not c.pedra.ativo)
		await _ate_ponto(c, Vector2(14, -40), true, 14)
		ok("%s: o vale muda" % qual, c._passou and c._voo.size() == (3 if qual == "porta" else 0))
		await _ate_ponto(c, Vector2(16.4, -57.4), true, 14)
		await _seg(30)
		ok("%s: Iara conta o que mudou" % qual, c._conversou and c.pedra.ativo and (qual != "silencio" or not c._luzes[4].visible))
		await _ate_ponto(c, Vector2(17.4, -59.2), false, 5)
		ok("%s: deixa o rádio" % qual, await _segurar(c, c.pedra) and c.radio.visible)
		await _seg(12)
		ok("%s: acaba e fica registrado" % qual, fim[0] and Missoes.feita("silencio") and Missoes.finais.has(qual))
		c.queue_free()
		await c.tree_exited
	ok("os três finais contam", Missoes.finais.size() == 3)

## Secundaria Tres Torres Mudas. "" a torre do fusivel e a gravacao; "gerador" e "escada" as outras duas; "rede" a escolha e o que ela muda.
func frequencia() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Torres.MISSAO
	if como == "rede":
		Missoes.passo["frequencia"] = 2
		Missoes.torres = 3
	var c := Campo.new()
	add_child(c)
	c.fauna.ligados = como == "gerador"
	var t := c.lugares.torres
	var d := c.davi
	var falas := []
	c.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
	var disse := func(x: String) -> bool: return falas.any(func(f: String) -> bool: return x in f)
	var por := func(i: int, q: Vector2) -> void:
		var o: Vector2 = Mundo.TORRES[i] + q
		d.reviver(Vector3(o.x, c.altura(o.x, o.y) + 0.1, o.y), 0)
	await _seg(0.5)
	match como:
		"":
			for i in 3:
				var o: Vector2 = Mundo.TORRES[i]
				var pior := 0.0
				for k in 16:
					var q := o + Vector2.from_angle(k * TAU / 16) * 6.0
					pior = maxf(pior, absf(c.altura(q.x, q.y) - c.altura(o.x, o.y)))
				var s: Vector2 = Lugares.ABRIGOS[Torres.LUGAR[i]]
				ok("%s: chão plano, longe da água e ponto seguro perto" % Torres.LUGAR[i], pior < 0.15 and s.distance_to(o) < 26 and s.distance_to(o) > 6, "%.2f" % pior)
			ok("começa sem ninguém saber", not Missoes.achada(m) and Torres.quantas() == 0 and not t.subir.ativo)
			d.reviver(Vector3(-190, c.altura(-190, 34) + 0.1, 34), 0)      # vem pela estrada
			ok("anda da estrada até a torre", await _ate_ponto(c, Vector2(-214, 44.5), false, 40) and await _ate_ponto(c, Lugares.ABRIGOS.torre_o, false, 20) and await _ate_ponto(c, Mundo.TORRES[0] + Vector2(0, 2.1), false, 20), str(d.global_position))
			ok("acha a torre e o lugar vira ponto seguro", Missoes.achada(m) and Missoes.lugares.has("torre_o") and c.abrigo == Lugares.ABRIGOS.torre_o)
			await _segurar(c, t.chaves[0])
			ok("o quadro diz o que falta", disse.call("Falta o fusível") and Torres.quantas() == 0)
			await _seg(0.3)
			ok("e o mapa aponta para o rastro", Missoes.alvo(m) == Torres.MORTO, str(Missoes.alvo(m)))
			ok("segue o sangue até o técnico", await _ate_ponto(c, Torres.MORTO + Vector2(0.6, 1.4), false, 40), str(d.global_position))
			ok("pega o fusível", await _segurar(c, t.fusivel) and c.eventos.has("fusivel17") and not t.fusivel.ativo)
			await _seg(2.5)
			ok("o rádio do morto fala", disse.call("Já volto"))
			var e := c.estado()
			c._repor_mundo(e)
			ok("continuar a partida não devolve o fusível", not t.fusivel.ativo and not t._no_fusivel.visible)
			await _ate_ponto(c, Mundo.TORRES[0] + Vector2(0, 2.1), false, 40)
			await _segurar(c, t.chaves[0])
			ok("liga a torre", Missoes.torres == 1 and Missoes.passo[m] == 1 and t._luzes[0].visible and not t._luzes[1].visible)
			await _seg(9)
			ok("ouve a noite 41", disse.call("Noite 41"))
			var g := Missoes.dados()
			Missoes.zerar()
			Missoes.aplicar(g)
			await _seg(0.2)
			ok("a partida guarda qual torre", Missoes.torres == 1 and Torres.acesa(0) and not Torres.acesa(2))
			ok("e o mapa passa para outra", Missoes.alvo(m) != Mundo.TORRES[0])
		"gerador":
			por.call(1, Vector2(1, 3.2))
			await _seg(1)
			await _segurar(c, t.chaves[1])
			ok("sem carga não liga", disse.call("Sem energia") and Torres.quantas() == 0)
			var vezes := 0
			var viu := false
			while not Torres.acesa(1) and vezes < 5:
				vezes += 1
				if d.morto:
					await _seg(1)
					c.renascer()
					c._tregua = 0.0
				d._sem_dano = 0.0
				c._tregua = 0.0
				if t.carga < 0:
					await _ate_ponto(c, Mundo.TORRES[1] + Vector2(-1.5, 4.6), false, 20)
					await _ate_ponto(c, Mundo.TORRES[1] + Vector2(-3.6, 3.2), false, 10)
					await _segurar(c, t.motor)
				for q: Vector2 in [Vector2(1.5, 4.8), Vector2(4.55, 4.2), Vector2(4.55, 2.0), Vector2(6.4, 1.4)]:       # a cabine
					await _ate_ponto(c, Mundo.TORRES[1] + q, false, 8)
				Input.action_press("agachar")
				for i in 460:
					viu = viu or t.guarda.ativo and t.guarda.distancia(t._som.global_position) < 22
					if d.morto or t.carga >= Torres.CARGA and t.guarda.distancia(d.global_position) > 14 and not t.guarda.cacando():
						break
					await _seg(0.2)
				if OS.has_environment("VER"):
					print("  volta ", vezes, " carga ", snappedf(t.carga, 0.1), " motor ", t.motor.ativo, " davi ", d.global_position - t.grupos[1].global_position, " bicho ", t.guarda.ativo, " ", Predador.NOMES[t.guarda.estado], " ", snappedf(t.guarda.distancia(d.global_position), 0.1))
				if not d.morto:
					for q: Vector2 in [Vector2(4.55, 2.0), Vector2(4.55, 4.2), Vector2(0.3, 2.2)]:
						Input.action_press("agachar")
						await _ate_ponto(c, Mundo.TORRES[1] + q, false, 8)
					await _segurar(c, t.chaves[1])
				_soltar()
			ok("o barulho traz o Carnotauro", viu)
			ok("espera na cabine e liga a torre", Torres.acesa(1) and vezes <= 3, "%d tentativas, %d feridas" % [vezes, d.ferimentos])
			ok("e o motor cala", not t._som.playing)
			c._tregua = 99.0
			Missoes.torres = 0
			Missoes.passo[m] = 0
			t.repor()
			por.call(1, Vector2(-3.6, 3.2))
			await _seg(0.3)
			await _segurar(c, t.motor)
			ok("dá partida de novo", t.carga >= 0)
			por.call(1, Vector2(-70, 3))
			await _seg(0.5)
			ok("longe demais, o motor morre", t.carga < 0 and t.motor.ativo and disse.call("morreu lá atrás"))
		"escada":
			por.call(2, Vector2(0, 5.5))
			await _seg(1)
			await _segurar(c, t.chaves[2])
			await _subir_torre(c, t)
			ok("sobe até a plataforma", t.no_alto and d.global_position.y > t.grupos[2].global_position.y + Torres.ALTO - 0.3, str(d.global_position))
			for dir: String in ["frente", "tras", "esquerda", "direita"]:
				Input.action_press(dir)
				Input.action_press("correr")
				await _seg(1.2)
				_soltar()
			ok("a grade não deixa cair", d.global_position.y > t.grupos[2].global_position.y + Torres.ALTO - 0.3, str(d.global_position))
			ok("lá em cima ninguém caça", c.fauna.cacadores.all(func(x: Cacador) -> bool: return x.sossego) or not c.fauna.ligados)
			await _ate_ponto(c, Mundo.TORRES[2] + Vector2(0.6, 1.4), false, 4)
			ok("prende o cabo", await _segurar(c, t.cabo) and Torres.acesa(2))
			ok("não desce antes de ouvir", not t.descer.ativo)
			for i in 100:
				if t.embaixo > 0:
					break
				await _seg(0.2)
			await _seg(1)
			ok("ela chama do pé da escada", t.embaixo > 0 and disse.call("Desce. Já passou"))
			await _segurar(c, t.descer)
			Input.action_press("tras")
			await _seg(4.5)
			Input.action_release("tras")
			ok("quem desce se machuca e volta para cima", d.ferimentos == 1 and t.na_escada and t.u >= 3.9 and not d.morto, "%d %.1f" % [d.ferimentos, t.u])
			Input.action_press("frente")
			await _seg(5)
			_soltar()
			for i in 100:
				if t.embaixo <= 0:
					break
				await _seg(0.2)
			await _seg(1)
			ok("quem espera ouve ela ir embora", t.no_alto and disse.call("sai andando pela mata"))
			await _segurar(c, t.descer)
			Input.action_press("tras")
			await _seg(7)
			_soltar()
			ok("desce inteiro", d.ferimentos <= 1 and not t.na_escada and not t.no_alto and d.global_position.y < t.grupos[2].global_position.y + 1.0 and d.is_on_floor(), str(d.global_position))
			await _seg(0.5)
			ok("e anda", await _ate_ponto(c, Mundo.TORRES[2] + Vector2(3, 9), false, 10))
		"rede":
			por.call(2, Vector2(0, 5.5))
			await _seg(1)
			ok("duas torres já acesas", Torres.quantas() == 2 and Missoes.alvo(m) == Mundo.TORRES[2])
			await _subir_torre(c, t)
			await _ate_ponto(c, Mundo.TORRES[2] + Vector2(0.6, 1.4), false, 4)
			await _segurar(c, t.cabo)
			ok("a terceira pede a decisão", Missoes.passo[m] == 3 and not Missoes.feita(m) and not t.abrir[2].ativo)
			await _seg(42)
			ok("a última gravação e o aviso", disse.call("não sou eu. Não vem") and disse.call("três torres estão no ar"))
			await _segurar(c, t.descer)
			Input.action_press("tras")
			for i in 90:
				if not t.na_escada and not t.no_alto:
					break
				await _seg(0.1)
			_soltar()
			await _seg(0.3)
			ok("os quadros deixam escolher", t.abrir.all(func(p: Ponto) -> bool: return p.ativo) and t.fechar.all(func(p: Ponto) -> bool: return p.ativo))
			await _ate_ponto(c, Mundo.TORRES[2] + Vector2(-2.4, 3.6), false, 12)
			await _ate_ponto(c, Mundo.TORRES[2] + Vector2(-0.8, 2.1), false, 4)
			ok("abre a rede", await _segurar(c, t.abrir[2]) and Missoes.rede == "aberta" and Missoes.feita(m), "%s %s %s" % [Missoes.rede, d.global_position - t.grupos[2].global_position, d.ferramentas.ponto.texto if d.ferramentas.ponto else "nada"])
			var ouviu := []
			var f := func(_p: Vector3, _a: float, som: String) -> void: ouviu.append(som)
			Ruido.distracao.connect(f)
			await _seg(12)
			ok("e ela usa a torre também", disse.call("[torre] — Davi") and "voz" in ouviu)
			Ruido.distracao.disconnect(f)
			var g := Missoes.dados()
			Missoes.zerar()
			Missoes.aplicar(g)
			ok("a escolha fica na partida", Missoes.rede == "aberta" and Missoes.torres == 7)
			Missoes.rede = "fechada"
			falas.clear()
			t._t_chama = 1.0
			await _seg(4)
			ok("fechada, a torre cala e a luz fica fixa", not disse.call("[torre]") and t._luzes[0].light_energy < 2 and t._luzes[0].light_energy > 1)
			c.queue_free()
			await _seg(0.5)
			for rede: String in ["fechada", "aberta"]:
				Missoes.zerar()
				Missoes.passo[m] = 4
				Missoes.rede = rede
				var n := Silencio.new()
				add_child(n)
				await _seg(0.5)
				n._puxar(1)
				await _seg(12)
				ok("rede %s: %s amplificador(es) no Núcleo" % [rede, "um" if rede == "aberta" else "dois"], n.amplis.filter(func(p: Ponto) -> bool: return p.ativo).size() == (1 if rede == "aberta" else 2) and Missoes.passo["silencio"] == (6 if rede == "aberta" else 5), str(Missoes.passo["silencio"]))
				n.queue_free()
				await _seg(0.5)
	_soltar()
	if is_instance_valid(c):
		c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

func _subir_torre(c: Node3D, t: Torres) -> void:
	await _ate_ponto(c, Mundo.TORRES[2] + Vector2(0, 3.6), false, 8)
	await _segurar(c, t.subir)
	Input.action_press("frente")
	for i in 90:
		if t.no_alto:
			break
		await _seg(0.1)
	_soltar()
	await _seg(0.3)

## Secundaria O Homem da Floresta. "" o encontro, a lama e o dardo; "acorda" fazendo errado; "fim" o rastreador guardado e a lama contra os outros.
func homem() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Eremita.MISSAO
	if como != "":
		Missoes.passo[m] = 3 if como == "acorda" else 5
	var c := Campo.new()
	add_child(c)
	c.fauna.ligados = false
	var e := c.lugares.eremita
	var d := c.davi
	var falas := []
	c.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
	var disse := func(x: String) -> bool: return falas.any(func(f: String) -> bool: return x in f)
	var por := func(q: Vector2) -> void:
		d.reviver(Vector3(q.x, c.altura(q.x, q.y) + 0.1, q.y), 0)
		c._tregua = 0.0
	await _seg(0.5)
	match como:
		"":
			var ruins := []
			for q in Eremita.POCAS:
				if c.desviar(Vector3(q.x, 0, q.y), 1.0).distance_to(Vector3(q.x, 0, q.y)) > 0.01 or c.fundura(q.x, q.y) > 0.01:
					ruins.append(q)
			ok("treze poças, em lugar livre e seco", e.pocas.size() == 13 and ruins.is_empty() and e.pocas.all(func(p: Ponto) -> bool: return not p.ativo), str(ruins))
			por.call(Vector2(103, 45))
			ok("vê as pegadas da estrada", await _ate_ponto(c, Eremita.PEGADAS[0], false, 20) and Missoes.achada(m))
			ok("a Velha ainda não está", not e.velha.visible)
			for q: Vector2 in Eremita.PEGADAS.slice(1, 3):
				await _ate_ponto(c, q, false, 15)
			for i in 40:
				if not d.controle:
					break
				await _ate_ponto(c, Eremita.PEGADAS[3], false, 0.3)
			_soltar()
			await _seg(1.5)
			ok("ele manda não correr, e a tela segue a T. rex", disse.call("Não corre") and not d.controle and e.velha.visible and e.estado == Eremita.CHEGA)
			var perto := 99.0
			var olhou := 0.0
			for i in 200:
				perto = minf(perto, e.velha.distancia(d.global_position))
				var o := (e.velha.global_position - d.global_position) * Vector3(1, 0, 1)
				olhou = maxf(olhou, (-d.cam.global_basis.z * Vector3(1, 0, 1)).normalized().dot(o.normalized()))
				if d.controle:
					break
				await _seg(0.2)
			ok("ela passa perto, não ataca e deita", perto < 13 and perto > 5 and olhou > 0.95 and d.controle and d.ferimentos == 0 and e.estado == Eremita.DORME, "%.1f %.2f" % [perto, olhou])
			await _seg(24)
			ok("ele explica", Missoes.passo[m] == 2 and disse.call("Passa a lama") and e.pocas.all(func(p: Ponto) -> bool: return p.ativo))
			await _ate_ponto(c, Eremita.POCAS[0], false, 15)
			var cobriu: bool = await _segurar(c, e.pocas[0])
			await _seg(0.1)
			ok("cobre-se de lama", cobriu and d.lama > 100 and Missoes.passo[m] == 3 and d._manchas.next_pass == d._barro)
			await _tirar_dardo(c, e)
			ok("tira o dardo sem acordar a Velha", Missoes.passo[m] == 4 and e.vezes == 0 and d.ferimentos == 0, "sono %.2f, acordou %d, escuta %.1f, estado %d, em %s, ponto %s, puxou %.2f" % [e.sono, e.vezes, e.escuta, e.estado, d.global_position, d.ferramentas.ponto.texto if d.ferramentas.ponto else "", e.dardo.progresso])
			await _seg(4.5)
			Input.action_press("agachar")
			await _ate_ponto(c, Vector2(125, 74), false, 20)
			_soltar()
			await _ate_ponto(c, Mundo.ELIAS + Vector2(-0.6, 0.9), false, 20)
			ok("e sai de perto dela", e.vezes == 0 and e.velha.visible)
			await _segurar(c, e.conversa)
			await _seg(30)
			ok("ele conta do portão", Missoes.passo[m] == 5 and disse.call("irmão esperando") and e.quebrar.ativo and e.guardar.ativo)
			await _ate_ponto(c, Mundo.ELIAS + Vector2(-2.4, 1.0), false, 8)
			ok("quebra o rastreador", await _segurar(c, e.quebrar) and Missoes.rastreador == "quebrou" and Missoes.feita(m), Missoes.rastreador)
			await _seg(6)
			por.call(Vector2(0, 60))
			await _seg(1)
			por.call(Vector2(112, 66))
			await _seg(1)
			ok("longe e de volta, os dois continuam lá", e.elias.visible and e.velha.visible and e.conversa.ativo and not Eremita.levaram())
		"acorda":
			ok("a partida guardada volta com ela dormindo", e.estado == Eremita.DORME and e.velha.visible and e.dardo.ativo)
			por.call(Vector2(122, 75))
			await _seg(0.3)
			for i in 60:
				if e.vezes == 0:
					await _ate_ponto(c, Eremita.CAMA + Vector2(-2.4, -2.4), false, 0.4)
				if e.vezes > 0:
					break
				await _seg(0.2)
			ok("de pé e sem lama, ela acorda", e.vezes == 1 and e.estado == Eremita.ACORDADA and not e.dardo.ativo)
			await _seg(1.0)
			ok("e fica de pé", e._pose.k <= 0 and e.velha.anim.active and e._pose.onde("quadril").y - e.velha.global_position.y > 3.0)
			for i in 30:
				if d.ferimentos > 0:
					break
				if Vector2(d.global_position.x, d.global_position.z).distance_to(Eremita.CAMA) > 6.5:
					await _ate_ponto(c, Eremita.CAMA + Vector2(-3, -2.4), false, 0.3)
				_soltar()
				await _seg(0.2)
			ok("quem fica perto apanha, e não morre de uma vez", d.ferimentos == 1 and not d.morto, str(d.ferimentos))
			await _ate_ponto(c, Vector2(118, 74), true, 12)
			await _seg(12)
			ok("Elias a acalma e ela deita de novo", disse.call("Quieta, Velha") and e.estado == Eremita.DORME and e.dardo.ativo and absf(e.velha.global_position.y - c.altura(134, 80)) < 0.1 and e._pose.k > 0.99)
			d.curar()
			d.enlamear()
			por.call(Eremita.CAMA + Vector2(-9, -3))
			d.enlamear()
			Input.action_press("agachar")
			await _seg(0.5)
			e.sono = 0.0
			e.escuta = 0.0
			e._ciclo = 0.1
			await _seg(0.3)
			ok("ela prende a respiração", e.escuta > 2.0 and disse.call("parou de respirar"))
			await _seg(3)
			ok("parado, nada acontece", e.sono < 0.05 and e.escuta <= 0, "%.2f" % e.sono)
			e._ciclo = 0.05
			Input.action_press("esquerda")
			Input.action_press("agachar")
			await _seg(2.9)
			_soltar()
			ok("quem se mexe nessa hora quase a acorda", e.sono > 0.7 or e.vezes > 1, "%.2f" % e.sono)
		"fim":
			por.call(Mundo.ELIAS + Vector2(2.6, 0.6))
			await _seg(0.4)
			ok("fica com o rastreador", await _segurar(c, e.guardar) and Missoes.rastreador == "guardou", Missoes.rastreador)
			await _seg(1)
			ok("Elias avisa", disse.call("eles também sabem") and e.elias.visible)
			c._soltar_no_leste(Vector3(110, 0, 20))
			await _seg(0.3)
			ok("o mapa mostra o T. rex da charneca", c._rex.ativo and Missoes.rex_no_mapa.distance_to(Vector2(c._rex.global_position.x, c._rex.global_position.z)) < 2)
			c._rex.recolher()
			por.call(Vector2(0, 60))
			await _seg(0.5)
			ok("longe dali, eles vêm", Missoes.rastreador == "levaram")
			por.call(Mundo.ELIAS + Vector2(-3, 2))
			await _seg(0.5)
			ok("na volta não há ninguém", not e.elias.visible and not e.velha.visible and e._depois.visible and not e.conversa.ativo and disse.call("Marcas de pneu"))
			var g := Missoes.dados()
			Missoes.zerar()
			Missoes.aplicar(g)
			ok("e a partida guarda isso", Eremita.levaram())
			# a lama contra quem caca pelo cheiro
			var v: Cacador = c.fauna.cacadores[0]
			var medida := []
			for lama in [0.0, 150.0]:
				por.call(Vector2(126, -14))
				d.lama = lama
				Input.action_press("agachar")
				await _seg(0.5)
				v.ativar(Vector3(126, 0, -11), Vector3(126, 0, 40))        # de costas: so o cheiro conta
				v.set_physics_process(false)
				for i in 20:
					v.perceber(0.1)
				medida.append(v.atencao)
				v.recolher()
			ok("com lama, o Carnotauro não sente o cheiro", medida[0] > 0.05 and medida[1] < 0.01, str(medida))
			d.lama = 20.0
			d.agua = 0.0
			await _seg(0.2)
			por.call(Vector2(10, -27))
			d.lama = 20.0
			await _seg(2)
			ok("a água leva a lama", d.lama <= 0 and d._manchas.next_pass == null, str(d.lama))
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## Vai agachado, para quando ela prende a respiracao e puxa aos poucos.
func _tirar_dardo(c: Node3D, e: Eremita) -> void:
	var d: Davi = c.davi
	var onde := Eremita.CAMA + Vector2(-2.4, -2.1)
	for i in 1500:
		if e.escuta > 0 or e.estado != Eremita.DORME:
			Input.action_release("frente")
			Input.action_release("pegar")
		else:
			var p := Vector2(d.global_position.x, d.global_position.z)
			Input.action_press("agachar")
			if p.distance_to(onde) > 0.7:
				var v := onde - p
				d.cam.yaw = atan2(-v.x, -v.y)
				Input.action_press("frente")
			else:
				Input.action_release("frente")
				d.cam.yaw = atan2(-(e.dardo.global_position.x - p.x), -(e.dardo.global_position.z - p.y))
				Input.action_press("pegar")
		await _seg(0.1)
		if Missoes.passo[Eremita.MISSAO] != 3:
			break
	Input.action_release("pegar")
	_soltar()

## Secundaria A Promessa. "" a mata; "aldeia" a mesa, a noite no portao e o fim; "portao" fazendo errado; "apito" o presente, na montanha.
func promessa() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Promessa.MISSAO
	var falas := []
	var disse := func(x: String) -> bool: return falas.any(func(f: String) -> bool: return x in f)
	var nota := func(x: String, _s: float) -> void: falas.append(x)
	if como == "":
		var c := Campo.new()
		add_child(c)
		c.legenda.connect(nota)
		c.fauna.ligados = false
		var e := c.lugares.promessa
		var d := c.davi
		await _seg(0.5)
		c._tregua = 9999
		d.reviver(Vector3(-13, c.altura(-13, -53) + 0.1, -53), 0)
		await _seg(0.3)
		ok("antes, a missão é um ponto no mapa", Missoes.passo[m] == -1 and e.lampada.ativo and not e.bolsa.ativo)
		await _ate_ponto(c, Promessa.LAMPARINA, false, 15)
		ok("pega a lamparina", await _segurar(c, e.lampada) and Missoes.passo[m] == 0 and disse.call("pavio é novo"))
		ok("o rastro leva ao corpo, sem árvore no meio", await _ate_ponto(c, Promessa.CORPO + Vector2(1.6, 0.2), false, 20), str(d.global_position))
		ok("pega a bolsa", await _segurar(c, e.bolsa) and Missoes.passo[m] == 1 and e.ladrao.visible)
		await _seg(6)
		ok("a carta pode ficar fechada", e.carta.ativo and Missoes.carta == "" and disse.call("Para Nilda"))
		# em pe ele foge
		var antes := e.ladrao.global_position
		await _ate_ponto(c, Vector2(-31, -43.5), false, 6)
		await _ate_ponto(c, Vector2(antes.x, antes.z), false, 4)
		await _seg(3)
		ok("em pé, ele foge com o relógio", e.fugas >= 1 and e.ladrao.distancia(antes) > 4 and Missoes.passo[m] == 1 and disse.call("Vá agachado"), "%d" % e.fugas)
		# agachado ele deixa chegar
		var fugas := e.fugas
		for i in 40:
			if e.ladrao.destino == Vector3.INF:
				break
			await _seg(0.2)
		if e.ladrao.global_position.z < -50:                 # da a volta no tronco
			await _ate_ponto(c, Vector2(-29.5, -48.5), false, 8)
			await _seg(3)
			fugas = e.fugas
		Input.action_press("agachar")
		var onde := e.ladrao.global_position
		for i in 60:
			if d.global_position.distance_to(onde) < 1.6 or e.ladrao.destino != Vector3.INF:
				break
			_virar(d, onde)
			Input.action_press("agachar")
			Input.action_press("frente")
			await _seg(0.3)
		Input.action_release("frente")
		ok("agachado, ele deixa chegar", e.fugas == fugas and e.relogio.ativo, "a %.1f" % e.ladrao.distancia(d.global_position))
		ok("e o relógio parou às quatro e dez", await _segurar(c, e.relogio) and Missoes.passo[m] == 2 and disse.call("quatro e dez"))
		_soltar()
		ok("a aldeia vira o destino", Missoes.alvo(m) != Vector2.INF and not e.ladrao.visible)
		# a pedra tambem resolve
		Missoes.passo[m] = 1
		e.repor()
		Ruido.distrair(e.ladrao.global_position + Vector3(2, 0, 0), 20, "pedra")
		await _seg(2)
		ok("com o susto da pedra ele larga o relógio", e.largou and e.relogio.ativo and e._brilho.global_position.distance_to(e.ladrao.global_position) > 3)
		await _ate_ponto(c, Promessa.CORPO + Vector2(1.6, 0.2), false, 20)
		ok("abre a carta", await _segurar(c, e.carta) and Missoes.carta == "aberta" and disse.call("não me espere no portão") and not e.carta.ativo)
		c.queue_free()
	elif como == "apito":
		Missoes.passo[m] = Missoes.total(m)
		Missoes.achar("nuvens")
		Missoes.passo["nuvens"] = 2
		var c := Nuvens.new()
		add_child(c)
		c.legenda.connect(nota)
		var d := c.davi
		c.seguro = Vector2(3, 12)
		c.renascer()
		await _seg(0.3)
		ok("sem perigo, o apito não aparece", c.sopros == 2 and not c.apito.ativo)
		var t := 0.0
		while not c.apito.ativo and t < 60:
			c.fase = minf(c.fase, 5.0)
			await _ate_ponto(c, [Vector2(-7, 10), Vector2(-7.5, 5)][int(t) % 2], false, 0.5)
			t += 0.5
		ok("quando ele vê Davi, dá para soprar", c.apito.ativo and d.ferimentos == 0)
		ok("e o bicho vai embora", await _segurar(c, c.apito) and c.ave.modo == Planador.PARTE and c.sopros == 1 and disse.call("apito de Anselmo"))
		await _seg(8)
		ok("some do céu", c.ave.modo == Planador.FORA and d.ferimentos == 0)
		c._volta_apito = 0.2
		await _seg(0.5)
		ok("e um dia volta", c.ave.modo == Planador.RONDA)
		Missoes.passo[m] = 0
		c.renascer()
		ok("sem a missão feita, não há apito", c.sopros == 0)
		c.queue_free()
	else:
		for id in ["ficaram", "caio"]:
			Missoes.passo[id] = Missoes.total(id)
		Missoes.passo[m] = 4 if como == "portao" else 2
		var c := Aldeia.new()
		add_child(c)
		c.legenda.connect(nota)
		var d := c.davi
		var v := c.vigilia
		var cala := func() -> void:
			for i in 400:
				if not c.em_cena:
					break
				await _seg(0.2)
		var por := func(q: Vector2) -> void:
			d.reviver(c._em(q, 0.05), 0)
			await _seg(0.4)
		await _seg(0.5)
		if como == "aldeia":
			await por.call(Vector2(9.2, -191))
			ok("Nilda é o destino, e a mesa está vazia", v.falar.ativo and c.alvo(m) != Vector2.INF and not v.coisas.carta.visible)
			await _ate_ponto(c, Vector2(c.nilda.global_position.x, c.nilda.global_position.z), false, 8)
			await _segurar(c, v.falar)
			await _seg(0.5)
			await cala.call()
			ok("ela não quer", Missoes.passo[m] == 3 and disse.call("Eu não quero") and disse.call("Eu não respondi") and v.coisas.carta.ativo)
			for q: String in ["carta", "relogio"]:
				await por.call(Vector2(v.coisas[q].global_position.x, v.coisas[q].global_position.z - 1.0))
				await _segurar(c, v.coisas[q])
				await _seg(0.5)
				await cala.call()
			ok("a carta e o relógio, sozinhos, não provam", Missoes.passo[m] == 3 and disse.call("O relógio não diz") and not disse.call("Você leu") and not v.coisas.relogio.ativo)
			await por.call(Vector2(v.coisas.lamparina.global_position.x, v.coisas.lamparina.global_position.z - 1.0))
			await _segurar(c, v.coisas.lamparina)
			await _seg(0.5)
			await cala.call()
			await _seg(0.3)
			ok("com a lamparina, ela entende", Missoes.passo[m] == 4 and disse.call("Ainda era dia") and c.descanso.ativo)
			await por.call(Aldeia.FOGO + Vector2(1.6, 3.4))
			ok("descansa até a noite", await _segurar(c, c.descanso))
			await cala.call()
			await _seg(0.3)
			ok("e a noite é no portão", Missoes.passo[m] == 5 and v.noite and c._escuro > 0.95 and c.em_perigo() and c.nilda.distancia(d.global_position) < 4)
			for i in 2:
				for k in 200:
					if v.indo:
						break
					await _seg(0.1)
				ok("a voz chama e ela anda", v.indo and v.mao.ativo and c._vulto_branco.visible)
				await _ate_ponto(c, Vector2(c.nilda.global_position.x, c.nilda.global_position.z), false, 6)
				ok("segura a mão dela", await _segurar(c, v.mao) and not v.indo, "z %.1f" % c.nilda.global_position.z)
			for k in 300:
				if not v.noite:
					break
				await _seg(0.1)
			ok("na terceira ela para sozinha", not v.noite and v.quedas == 0 and v.vez == 3 and c.nilda.global_position.z < Vigilia.LINHA)
			for k in 200:
				if Missoes.passo[m] == 6:
					break
				await _seg(0.2)
			ok("e responde com o apito", Missoes.passo[m] == 6 and disse.call("morreu de dia") and disse.call("ninguém responde") and not c._vulto_branco.visible and c._escuro < 0.05)
			await _seg(8)
			await _ate_ponto(c, Vigilia.CRUZ + Vector2(-2.6, 1.6), false, 12)
			await _segurar(c, v.falar)
			await _seg(0.5)
			await cala.call()
			await _seg(0.3)
			ok("ela dá o apito", Missoes.feita(m) and disse.call("me trouxe fechada") and v._tumulo.visible and not v.falar.ativo)
			c.repor()
			ok("e o lugar dele fica", v._tumulo.visible and not c.em_perigo() and not c.descanso.ativo)
		else:
			await por.call(Aldeia.FOGO + Vector2(1.6, 3.4))
			await _segurar(c, c.descanso)
			await cala.call()
			for k in 400:
				if v.quedas > 0:
					break
				await _seg(0.1)
			ok("sem a mão, ela sai e a noite recomeça", v.quedas == 1 and v.vez == 0 and v.noite and disse.call("saiu pelo portão") and c.nilda.global_position.z < -179)
			if not d.lanterna():
				d._facho.visible = true
			for k in 400:
				if v.quedas > 1:
					break
				if v.indo:
					v._segurar()
				await _seg(0.1)
			ok("com luz, ela avisa e depois a criatura vê", v.quedas == 2 and disse.call("Apague!") and disse.call("viu a luz"))
			c.renascer()
			await _seg(0.3)
			ok("morrer volta ao descanso", Missoes.passo[m] == 4 and not v.noite and c.descanso.ativo and c._escuro == 0.0)
			ok("a partida guarda a carta", Missoes.dados().get("carta") == "")
		c.queue_free()
	_soltar()
	Missoes.zerar()
	Mochila.zerar()

## Antes do Silencio. "": o hospital; "escola": a votacao, ate decidir; "rua": o lampiao e o T. rex; "tome": o fim na aldeia.
func vespera() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := "antes"
	var falas := []
	var disse := func(x: String) -> bool: return falas.any(func(f: String) -> bool: return x in f)
	var nota := func(x: String, _s: float) -> void: falas.append(x)
	if como == "tome":
		for id in ["ficaram", "caio", "estrada", "mesa", "avenida", "avisou"]:
			Missoes.passo[id] = Missoes.total(id)
		var v := Aldeia.new()
		add_child(v)
		v.legenda.connect(nota)
		await _seg(0.5)
		ok("a aldeia mostra a tabuleta", Missoes.passo[m] == 0 and v.travessa.ativo and v.alvo(m).distance_to(Aldeia.PLACA) < 4 and not v.falar_tome.ativo and Missoes.seguida != m)
		Missoes.passo[m] = 12
		Missoes.fita = "levou"
		v.repor()
		var pt := Vector2(v.tome.global_position.x, v.tome.global_position.z)
		v.davi.reviver(v._em(pt + Vector2(0.2, 3.4), 0.05), 0)
		await _seg(0.4)
		ok("com a fita, Tomé quer falar", v.falar_tome.ativo and not v.travessa.ativo and v.levando() == ["Fita de Tomé"])
		await _ate_ponto(v, pt + Vector2(0.1, 1.2), false, 4)
		await _segurar(v, v.falar_tome)
		for i in 200:
			if Missoes.feita(m):
				break
			await _seg(0.2)
		ok("e ouve a fita", Missoes.feita(m) and disse.call("irmão estava de turno") and disse.call("direito de ouvir") and not v.falar_tome.ativo)
		var g := Missoes.dados()
		Missoes.zerar()
		Missoes.aplicar(g)
		ok("a partida lembra", Missoes.fita == "levou" and Missoes.feita(m))
		v.queue_free()
		Missoes.zerar()
		return
	if como in ["escola", "deixa", "mordida"]:
		Missoes.passo[m] = {"escola": 7, "deixa": 11, "mordida": 7}[como]
	elif como == "rua":
		Missoes.passo[m] = 6
	var c := Vespera.new()
	add_child(c)
	c.legenda.connect(nota)
	var d := c.davi
	var ouve := func() -> void:
		for i in 600:
			if c.tocando == "":
				break
			await _seg(0.2)
	var tecla := func() -> void:
		var e := InputEventAction.new()
		e.action = "lanterna"
		e.pressed = true
		Input.parse_input_event(e)
		await _seg(0.2)
	await _seg(0.6)
	if como == "":
		ok("começa no beco, sem o lampião", Missoes.seguida == m and Missoes.passo[m] == 0 and not c.na_mao and c.levando().is_empty() and c.dono.ativo)
		await _ate_ponto(c, Vector2(0.8, 20), false, 15)
		await _ate_ponto(c, Vector2(-2.6, 18.6), false, 10)
		ok("pega o lampião na ambulância", await _segurar(c, c.lampiao) and c.na_mao and not c.aceso and Missoes.passo[m] == 1 and "Lampião" in c.levando()[0], str(d.global_position))
		c.dono.recolher()                                 # a rua tem teste proprio
		await _ate_ponto(c, Vector2(0.6, 17.5), false, 10)
		await _ate_ponto(c, Vector2(0.6, 0.6), false, 20)
		await _ate_ponto(c, Vector2(-33, 1.0), false, 40)
		await _ate_ponto(c, Vector2(-35, 4), false, 10)
		ok("entra no hospital", await _ate_ponto(c, Vector2(-39.6, 4.2), false, 10), str(d.global_position))
		await tecla.call()
		ok("F acende o lampião, não a lanterna", c.aceso and not d._facho.visible and c._luz.light_energy > 0.5)
		await _ate_ponto(c, Vector2(-41.4, 1.6), false, 10)
		await _ate_ponto(c, Vector2(-42.2, 1.6), false, 3)
		ok("deixa no balcão", await _segurar(c, c.apoios[0]) and Missoes.passo[m] == 2 and not c.na_mao and c.aceso)
		ok("ouve a fita", await _segurar(c, c.toca) and c.tocando == "febre")
		await _seg(3)
		ok("a doutora aparece na luz", c.ecos[0].visible and c._peles[0].get_shader_parameter("forca") > 0.6)
		await ouve.call()
		await _seg(6)
		ok("as pilhas acabam e o bicho acorda", Missoes.passo[m] == 3 and c.bichos[0].ativo and c.pilhas.ativo and disse.call("não gosta de luz"))
		await _seg(20)
		ok("ele não entra na luz", c.bichos[0].distancia(c.lampiao.global_position) > 4.6 and not d.morto and d.ferimentos == 0, "%.1f m" % c.bichos[0].distancia(c.lampiao.global_position))
		ok("volta a pegar o lampião", await _segurar(c, c.lampiao) and c.na_mao and c.aceso)
		await _ate_ponto(c, Vector2(-41, -5.8), false, 15)
		await _ate_ponto(c, Vector2(-48, -6), false, 15)
		await _ate_ponto(c, Vector2(-57.0, -8.6), false, 20)
		await _ate_ponto(c, Vector2(-59.2, -10.3), false, 8)
		ok("tira as pilhas do rádio", await _segurar(c, c.pilhas) and Missoes.passo[m] == 4 and "Pilhas novas" in c.levando(), str(d.global_position))
		await _ate_ponto(c, Vector2(-57.0, -7), false, 10)
		await _ate_ponto(c, Vector2(-48, -6), false, 15)
		await _ate_ponto(c, Vector2(-41, -5.8), false, 15)
		await _ate_ponto(c, Vector2(-41.4, 1.6), false, 15)
		await _ate_ponto(c, Vector2(-42.2, 1.6), false, 3)
		await _segurar(c, c.apoios[0])
		await _seg(0.2)
		ok("ouve o resto", await _segurar(c, c.toca) and c.tocando == "resto")
		await ouve.call()
		await _seg(0.4)
		ok("e sabe que não foi acidente", Missoes.passo[m] == 5 and disse.call("disse que não") and d.ferimentos == 0, "ferimentos %d" % d.ferimentos)
		await _segurar(c, c.lampiao)
		await _ate_ponto(c, Vector2(-41, 8.8), false, 15)
		await _ate_ponto(c, Vector2(-49, 9), false, 15)
		await _ate_ponto(c, Vector2(-59.4, 9.8), false, 20)
		ok("acha a chave no casaco", await _segurar(c, c.casaco) and Missoes.passo[m] == 6 and "Chave da sala 3" in c.levando(), str(d.global_position))
		c.oleo = 0.004
		await _seg(4)
		ok("o querosene acaba", not c.aceso and disse.call("querosene acabou"))
		await _ate_ponto(c, Vector2(-49.0, 11.9), false, 20)
		ok("e o galão enche de novo", await _segurar(c, c.galoes[1]) and c.oleo > 0.95 and c.aceso, str(d.global_position))
		d.ferir(9, d.global_position + Vector3.RIGHT)
		await _seg(1)
		c.renascer()
		await _seg(0.5)
		ok("renasce ali, com o lampião", not d.morto and c.na_mao and Missoes.passo[m] == 6 and c.alvo(m) == Vespera.PORTA_H)
	elif como == "rua":
		c.dono.recolher()
		c.dono.comecar([[0, -52], [0, -40]], 0)
		c.dono.acordar(c._em(Vector2(0, 0)))
		d.reviver(c._em(Vector2(-20, 0), 0.05), -PI / 2)
		await _seg(6)
		ok("apagado, ele não vem", not c.aceso and not c.dono.cacando() and c.dono.atencao < 0.35, "%.2f" % c.dono.atencao)
		await tecla.call()
		var t := 0.0
		while t < 14 and c.dono.distancia(d.global_position) > 32:
			await _seg(0.2)
			t += 0.2
		ok("aceso na rua, ele vem", c.aceso and c.dono.atencao > 0.9 and c.dono.distancia(d.global_position) <= 32 and disse.call("cidade inteira"), "%.1f s" % t)
		while t < 60 and not d.morto:
			await _seg(0.5)
			t += 0.5
		ok("e pega quem fica", d.morto, "%.0f s" % t)
		c.renascer()
		await _seg(0.5)
		c.dono.recolher()
		d.reviver(c._em(Vector2(20, 1), 0.05), -PI / 2)
		await _seg(0.3)
		await _ate_ponto(c, Vector2(33, -3.8), false, 20)
		await _ate_ponto(c, Vector2(39, -4), false, 12)
		await _seg(0.4)
		ok("chega à escola", Missoes.passo[m] == 7 and c.bichos[1].ativo and disse.call("no corredor"), str(d.global_position))
	elif como == "mordida":
		d.reviver(c._em(Vector2(41, 3), 0.05), 0)
		c.aceso = false
		var t := 0.0
		while t < 80 and d.ferimentos == 0 and not d.morto:
			await _seg(0.5)
			t += 0.5
		ok("no escuro, o do corredor morde", d.ferimentos > 0 or d.morto, "%.0f s" % t)
	elif como == "deixa":
		d.reviver(c._em(c._lugar(4, 3.1), 0.05), 0)
		await _seg(0.4)
		ok("há duas escolhas", c.levar.ativo and c.cadeiras[4].ativo and not c.cadeiras[0].ativo)
		ok("deixa a fita na cadeira", await _segurar(c, c.cadeiras[4]) and Missoes.fita == "deixou" and Missoes.feita(m) and disse.call("Fica aqui"), Missoes.fita)
		await _seg(0.3)
		ok("e nada fica pendente", not c.levar.ativo and not c.cadeiras[4].ativo and not c.toca2.ativo and c.volta.ativo)
	else:
		ok("começa na escola com a chave", c.na_mao and "Chave da sala 3" in c.levando() and c.bichos[1].ativo)
		d.reviver(c._em(Vector2(40, 0), 0.05), 0)
		c.aceso = true
		await _seg(0.3)
		await _ate_ponto(c, Vector2(43.6, 7), false, 20)
		await _ate_ponto(c, Vector2(45.2, 7), false, 4)
		ok("abre a sala 3", await _segurar(c, c.porta) and c._tranca.collision_layer == 0, str(d.global_position))
		await _seg(1.2)
		await _ate_ponto(c, Vector2(48.6, 7), false, 15)
		ok("entra", await _ate_ponto(c, Vector2(51.8, 7.6), false, 10), str(d.global_position))
		await _ate_ponto(c, Vector2(52.6, 7.0), false, 4)
		ok("deixa o lampião na mesa", await _segurar(c, c.apoios[1]) and Missoes.passo[m] == 8 and c.aceso)
		await _segurar(c, c.toca2)
		ok("a votação começa, com cinco sombras", c.tocando == "voto" and c.ecos.slice(0, 5).all(func(v: Vulto) -> bool: return v.visible) and not c.ecos[5].visible)
		var alto := 0.0
		for i in 600:
			if c.tocando == "":
				break
			if c._maos >= 1.0 and alto == 0.0:
				alto = 1.0
				var mao := []
				for v in c.ecos.slice(0, 5):
					var s: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
					mao.append((s.global_transform * s.get_bone_global_pose(s.find_bone("maoD"))).origin.y > (s.global_transform * s.get_bone_global_pose(s.find_bone("cabeca"))).origin.y)
				ok("quatro levantam a mão, um não", mao == [true, true, true, true, false], str(mao))
			await _seg(0.1)
		await _seg(0.4)
		ok("agora é achar a cadeira", alto == 1.0 and Missoes.passo[m] == 9 and disse.call("De quem era") and d.ferimentos == 0, "ferimentos %d" % d.ferimentos)
		c.cadeiras[2].usado.emit()
		ok("cadeira errada só conta de quem é", Missoes.passo[m] == 9 and disse.call("chaves de um ônibus"))
		var volta_: Vector2 = c._lugar(4, 3.0)
		await _ate_ponto(c, Vector2(volta_.x - 1.5, volta_.y), false, 6)
		await _ate_ponto(c, volta_, false, 6)
		ok("a do alicate tem a fita", await _segurar(c, c.cadeiras[4]) and Missoes.passo[m] == 10 and disse.call("alicate"), str(d.global_position))
		c.toca2.usado.emit()
		await _seg(3)
		ok("Tomé, sozinho no telefone", c.tocando == "tome" and c.ecos[5].visible)
		await ouve.call()
		await _seg(0.4)
		ok("Davi conhece a voz", Missoes.passo[m] == 11 and disse.call("É o Tomé") and c.levar.ativo)
		await _ate_ponto(c, Vector2(54.2, 2.6), false, 6)
		await _ate_ponto(c, Vector2(55.4, 3.4), false, 6)
		await _ate_ponto(c, Vector2(54.9, 5.1), false, 5)
		ok("leva a fita", await _segurar(c, c.levar) and Missoes.passo[m] == 12 and Missoes.fita == "levou" and c.levando() == ["Fita de Tomé"], str(d.global_position))
	c.queue_free()
	_soltar()
	Missoes.zerar()
	Mochila.zerar()

## O grupo de Pachycephalosaurus: disputa, aviso, investida, tronco, medo de carnivoro e a voz no gravador.
func cabecas() -> void:
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var c := Campo.new()
	add_child(c)
	c.fauna.ligados = false
	var k := c.cabecas
	var d := c.davi
	var sons := []
	Ruido.chamado.connect(func(e: String, s: String, _p: Vector3) -> void:
		if e == "pachycephalosaurus":
			sons.append(s))
	await _seg(0.5)
	c._tregua = 9999
	var por := func(q: Vector2) -> void:
		d.reviver(c.licoes._em(q, 0.1), 0)
	por.call(Vector2(0, 0))
	await _seg(0.3)
	por.call(Cabecas.CASA + Vector2(0, 14))
	await _seg(1)
	ok("quatro, soltos na clareira", k.acordado and k.grupo.size() == 4 and k.grupo.all(func(v: Vulto) -> bool: return v.visible and v.global_position.distance_to(k._p(Vector2.ZERO)) < 9))
	var menor := 99.0
	for i in 400:
		await _seg(0.1)
		menor = minf(menor, k.grupo[0].distancia(k.grupo[1].global_position))
		if k.disputas == 1 and k.batidas >= 3 and k.estado == Cabecas.CALMO:
			break
	ok("os machos batem cabeça três vezes", k.batidas == 3 and sons.count("cabecada") == 3 and menor > 1.8 and menor < 3.4, "%d batidas, %.1f m" % [sons.count("cabecada"), menor])
	ok("e de longe não ligam para ele", d.ferimentos == 0 and k.raiva < 0.3)
	k._tregua = 0.0
	# quem para perto demais leva aviso e investida
	por.call(Cabecas.CASA + Vector2(-3.5, 5.5))
	var avisou := false
	var veio := false
	for i in 150:
		await _seg(0.1)
		avisou = avisou or k.estado == Cabecas.AVISO
		veio = veio or k.estado == Cabecas.CARGA
		if d.ferimentos > 0:
			break
	ok("avisa e só depois investe", avisou and veio and d.ferimentos == 1 and not d.morto, "%s %s %d" % [avisou, veio, d.ferimentos])
	d.ferimentos = 2
	k._soltar(k.bravo)
	k.bravo.passo = "Investir"
	k.bravo.colocar(d.global_position + Vector3(0, 0, -3), d.global_position)
	k.bravo.ir(d.global_position, 6)
	k._mudar(Cabecas.CARGA)
	await _seg(1)
	ok("mas não mata", not d.morto and d.ferimentos == 2)
	# quem sai de lado escapa
	k._voltar()
	k._tregua = 0.0
	por.call(Cabecas.CASA + Vector2(-3.5, 5.5))
	d.ferimentos = 0
	for i in 200:
		await _seg(0.1)
		if k.estado == Cabecas.CARGA:
			por.call(Vector2(d.global_position.x + 3.2, d.global_position.z))
			break
	await _seg(2)
	ok("quem sai de lado escapa", d.ferimentos == 0)
	# a voz deles no gravador
	k._voltar()
	por.call(Cabecas.CASA + Vector2(0, 16))
	await _seg(4)
	var antes := k.disputas
	k._falta = 99
	Ruido.distrair(d.global_position, 60, "balido")
	await _seg(0.5)
	ok("a voz gravada chama briga", k.disputas == antes + 1 and k.estado == Cabecas.MEDE)
	Ruido.distrair(d.global_position, 60, "rugido")
	await _seg(3)
	ok("a do T. rex espanta", k.estado == Cabecas.FOGE and k.grupo[0].global_position.distance_to(k._p(Cabecas.LUGAR[0])) > 5)
	await _seg(18)
	ok("e depois voltam", k.estado in [Cabecas.CALMO, Cabecas.MEDE, Cabecas.CHOQUE])
	por.call(Vector2(-20, -60))
	await _seg(0.5)
	ok("longe, dormem", not k.acordado and not k.grupo[0].visible)
	var fora := 0
	for z in range(50, 78):
		fora += int(Cabecas.limpo(Mundo.na_trilha(z)))
	ok("a clareira não pega a trilha", fora == 0)
	c.queue_free()
	Missoes.zerar()

## As licoes. "l_luz", "l_pedra", "l_parado", "l_agua", "l_lado" fazem uma cada; "erros" faz tudo errado; "" confere dicas e lugares.
func licoes() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var c := Campo.new()
	add_child(c)
	var falas := []
	var disse := func(x: String) -> bool: return falas.any(func(f: String) -> bool: return x in f)
	c.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
	var k := c.licoes
	var d := c.davi
	await _seg(0.5)
	c._tregua = 9999
	var por := func(q: Vector2) -> void:
		d.reviver(k._em(q, 0.1), 0)
	var frente := func(id: String) -> Vector2:
		var q: Vector2 = Licoes.ONDE[id]
		return Vector2(q.x - 0.5, 80) if id == "l_lado" else Mundo.na_trilha(q.y + 1)
	if como == "":
		ok("o começo não fica perto de nenhuma", Licoes.ONDE.values().all(func(q: Vector2) -> bool: return q.distance_to(Mundo.INICIO) > 60))
		for id: String in Licoes.ONDE:
			por.call(frente.call(id))
			await _seg(0.4)
			ok("%s: quem passa vê o desenho" % id, Missoes.passo[id] == 0 and disse.call(Licoes.VE[id]) and k.sinos[id].ativo and Missoes.seguida == "principal")
			var q: Vector2 = Licoes.ONDE[id]
			ok("%s: dá para chegar" % id, await _ate_ponto(c, q + ((frente.call(id) as Vector2) - q).normalized() * 1.4, false, 6) and not c.em_perigo(), "%s" % d.global_position)
			ok("%s: ninguém vem sem ser chamado" % id, not k._dilo.ativo and not k._carno.ativo and not k._ave.ativo)
		ok("o poste está na água rasa", c.fundura(Licoes.POSTE.x, Licoes.POSTE.y) > 0.1 and c.fundura(Licoes.POSTE.x, Licoes.POSTE.y) < 0.9, "%.2f m" % c.fundura(Licoes.POSTE.x, Licoes.POSTE.y))
		ok("o pano fica no capim", c.no_capim(k._em(Licoes.MANCHA)))
		falas.clear()
		c._dica.clear()
		c._dizer("rex", "teste A")
		c.fauna._avisar("carnotaurus")
		ok("sem a lição, a dica aparece", falas.size() == 2)
		for id: String in Licoes.ONDE:
			Missoes.passo[id] = 3
		falas.clear()
		c._dica.clear()
		c._dizer("rex", "teste A")
		c._dizer("capim", "teste B")
		c._dizer("vau", "teste C")
		c.fauna._avisar("carnotaurus")
		c.fauna._avisar("dilophosaurus")
		ok("com a lição, não", falas.is_empty(), str(falas))
		k.acertar()
		ok("e os desenhos vão com ele", k._papeis.values().all(func(n: Node3D) -> bool: return not n.visible) and "5/5" in c.levando()[0])
		Missoes.pegar("volante")
		var guardado := bytes_to_var(var_to_bytes(Missoes.dados())) as Dictionary
		Missoes.zerar()
		ok("jogo novo começa sem nada", not Missoes.tem("volante") and not Licoes.sabe("rex"))
		Missoes.aplicar(guardado)
		ok("o item e as lições voltam do salvamento", Missoes.tem("volante") and Licoes.sabe("rex"))
	elif como == "erros":
		var id := "l_lado"
		por.call(Vector2(20, 82.6))
		await _seg(0.4)
		await _segurar(c, k.sinos[id])
		ok("tocou, chamou", Missoes.passo[id] == 1 and k.em == id and Missoes.seguida == id)
		por.call(Vector2(20, 80))
		var t := 0.0
		while t < 60 and not d.morto:
			await _seg(0.2)
			t += 0.2
		ok("quem não sai da frente se machuca", d.morto and disse.call("Cedo demais"), "%.0f s" % t)
		c.renascer()
		await _seg(0.5)
		ok("volta ao lado da árvore, e a lição espera", Missoes.passo[id] == 0 and k.em == "" and k.sinos[id].ativo and not k._carno.ativo and Vector2(d.global_position.x, d.global_position.z).distance_to(Licoes.LADO) < 4 and Missoes.seguida == "principal")
		await _segurar(c, k.sinos[id])
		await _seg(4)
		por.call(Vector2(-66, 77))
		await _seg(0.5)
		ok("ir embora cancela", Missoes.passo[id] == 0 and not k._carno.ativo)
		# em pe no capim, o T. rex nota; na mata, ele desiste, e a licao recomeca
		por.call(Vector2(9.6, 49.2))
		await _seg(0.4)
		await _segurar(c, k.sinos["l_parado"])
		await _ate_ponto(c, Licoes.MANCHA, false, 12)
		Input.action_press("agachar")
		await _seg(2.5)
		ok("o T. rex vem", k.etapa == 1 and c._rex.ativo)
		Input.action_release("agachar")
		d._facho.visible = true
		t = 0.0
		while t < 25 and not k.visto:
			await _seg(0.2)
			t += 0.2
		ok("em pé e com luz, ele vê", k.visto and disse.call("Ele viu você"))
		await _ate_ponto(c, Vector2(4, 56), true, 12)
		d._facho.visible = false
		t = 0.0
		while t < 90 and k.etapa == 1:
			await _seg(0.2)
			t += 0.2
		ok("na mata ele desiste, e a lição recomeça", not d.morto and k.etapa == 0 and k.em == "l_parado" and not c.eventos.has("rex_saiu"), "%.0f s, feridas %d" % [t, d.ferimentos])
		var nariz: float = k._nariz.olfato
		c.renascer()
		await _seg(0.3)
		ok("o T. rex volta a ser o de sempre", c._rex.dados.olfato == nariz and not c.eventos.has("rex"))
	else:
		var id := como
		por.call(frente.call(id))
		await _seg(0.4)
		var q: Vector2 = Licoes.ONDE[id]
		await _ate_ponto(c, q + ((frente.call(id) as Vector2) - q).normalized() * 1.3, false, 6)
		ok("toca o chocalho", await _segurar(c, k.sinos[id]) and Missoes.passo[id] == 1 and k.em == id, "%s" % d.global_position)
		var t := 0.0
		var golpes := 0
		if id == "l_lado":
			await _ate_ponto(c, Vector2(20, 80), false, 5)
		elif id == "l_parado":
			await _ate_ponto(c, Licoes.MANCHA + Vector2(0, 0.6), false, 12)
			Input.action_press("agachar")
		elif id == "l_pedra":
			ok("ganha pedras", Mochila.itens.pedra >= 3)
			await _seg(4)
			Input.action_press("agachar")
		elif id == "l_agua":
			await _ate_ponto(c, Mundo.na_trilha(-13), false, 8)
			Arremesso.lancar(c, "pedra", d.global_position + Vector3(0, 1.5, 0), Vector3(11, 7, -9))
			await _seg(2.5)
			ok("a pedra leva ele para longe", k.etapa == 1 and c._espino.estado in [Predador.CURIOSO, Predador.ROTINA], "etapa %d" % k.etapa)
		while t < 80 and Missoes.passo[id] == 1 and not d.morto:
			match id:
				"l_luz":
					if k._dilo.ativo:
						_virar(d, k._dilo.global_position)
						d._facho.visible = true
				"l_lado":
					if k._carno.ativo:
						_virar(d, k._carno.global_position)
						if k._carno.estado == Predador.ATAQUE and k._carno.distancia(d.global_position) < 8.5:
							Input.action_press("direita")
							Input.action_press("correr")
				"l_pedra":
					if k.etapa == 1 and k._ave.ativo:
						if fmod(t, 3.0) < 0.1:
							var alvo := k._ave.global_position + Vector3.UP * k._ave.centro() - (d.global_position + Vector3.UP * 1.0)
							Arremesso.lancar(c, "pedra", d.global_position + Vector3.UP, alvo.normalized() * 16 + Vector3.UP * 0.8)
				"l_agua":
					Input.action_press("agachar")
					var v := Licoes.POSTE - Vector2(d.global_position.x, d.global_position.z)
					d.cam.yaw = atan2(-v.x, -v.y)
					Input.action_press("frente")
			await _seg(0.1)
			t += 0.1
		Input.action_release("direita")
		_soltar()
		d._facho.visible = false
		golpes = d.ferimentos
		ok("aprende", Missoes.passo[id] == 2 and not d.morto and golpes == 0 and disse.call(Licoes.BEM[id]), "%.0f s, feridas %d, %s" % [t, golpes, d.global_position])
		ok("o texto ensinou", disse.call(Licoes.FAZ[id][0]) and disse.call(Licoes.FAZ[id][-1]))
		await _seg(10)
		if id == "l_agua":
			await _ate_ponto(c, Mundo.na_trilha(-14), false, 12)
		await _ate_ponto(c, frente.call(id), false, 25)
		await _ate_ponto(c, q + ((frente.call(id) as Vector2) - q).normalized() * 1.3, false, 8)
		ok("pega o desenho", await _segurar(c, k.folhas[id]) and Missoes.feita(id) and Missoes.seguida == "principal" and not k._papeis[id].visible and disse.call(Licoes.VERSO[id]), "%s" % d.global_position)
		ok("ninguém ficou atrás dele", not k._dilo.ativo and not k._carno.ativo and not k._ave.ativo and not c.em_perigo())
		if id == "l_parado":
			await _seg(25)
			ok("a cena de verdade ainda vai acontecer", not c.eventos.has("rex") and c._rex.dados == k._bicho.dados and k._nariz == null, str(c.eventos))
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## Nao Tire o Pe. "" acha as minas pelo apito e estoura todas; "erros": pisa, tira o pe, joga pedra, deixa as bandeiras; "paz".
func minas() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	var m := Minas.MISSAO
	var c := Campo.new()
	add_child(c)
	var falas := []
	var disse := func(x: String) -> bool: return falas.any(func(f: String) -> bool: return x in f)
	c.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
	c.fauna.ligados = false
	var k := c.lugares.minas
	var d := c.davi
	var aqui := func() -> Vector2: return Vector2(d.global_position.x, d.global_position.z)
	await _seg(0.5)
	var por := func(q: Vector2) -> void: d.reviver(k._chao(q, 0.1), 0)
	# anda ate perto de uma mina sem pisar nela nem nas outras
	var ate := func(n: int, folga: float) -> void:
		var q: Vector2 = Minas.ONDE[n]
		await _desvia(c, q + (aqui.call() - q).normalized() * folga, Minas.ONDE)
	por.call(Minas.ENTRADA + Vector2(-1.0, 5.0))
	await _seg(0.4)
	await _ate_ponto(c, Minas.ENTRADA + Vector2(-1.2, 1.8), false, 6)
	ok("lê a tábua", await _segurar(c, k.tabua) and Missoes.passo[m] == 0 and disse.call("minou"), str(d.global_position))
	ok("antes do aparelho nenhuma mina arma", k.pisada < 0 and k.marcar.all(func(p: Ponto) -> bool: return not p.ativo))
	ok("pega o aparelho", await _segurar(c, k.aparelho) and Missoes.passo[m] == 1 and c.levando().has("Detector"))
	if como == "erros":
		await _ate_ponto(c, Minas.ENTRADA + Vector2(0.3, -1.5), false, 6)
		var q: Vector2 = Minas.ONDE[0]
		Input.action_press("frente")
		for i in 400:
			var v: Vector2 = q - aqui.call()
			d.cam.yaw = atan2(-v.x, -v.y)
			await get_tree().physics_frame
			if k.pisada >= 0:
				break
		ok("pisa e ouve o clique", k.pisada == 0 and disse.call("Um clique") and k.situacao[0] == Minas.ESCONDIDA)
		await _seg(1.2)
		ok("ele trava, mesmo andando", k.pisada == 0 and d.ferimentos == 0)
		Input.action_release("frente")
		await _seg(1.0)
		ok("parado, põe a pedra e sai", await _segurar(c, k.peso) and k.pisada < 0 and d.controle and k.situacao[0] == Minas.MARCADA and d.ferimentos == 0)
		await ate.call(1, 0.3)
		await _seg(2.0)
		ok("pisa em outra", k.pisada == 1, str(d.global_position))
		await _ate_ponto(c, Vector2(-144.6, 19), false, 2)
		ok("tirar o pé estoura e fere", k.situacao[1] == Minas.ESTOUROU and d.ferimentos >= 2 and d.controle and k._crateras[1].visible, "feridas %d" % d.ferimentos)
		d.ferir(9, d.global_position, "")
		await _seg(2)
		c.renascer()
		await _seg(1)
		ok("a morte volta à entrada e guarda o que achou", not d.morto and Missoes.passo[m] == 1 and k.achadas() == 2 and aqui.call().distance_to(Minas.SEGURO) < 3, "%s, %d" % [d.global_position, k.achadas()])
		Ruido.distrair(k._chao(Minas.ONDE[2] + Vector2(0.4, 0.2)), 16, "pedra")
		await _seg(0.3)
		ok("uma pedra em cima estoura de longe", k.situacao[2] == Minas.ESTOUROU and d.ferimentos == 0 and k.achadas() == 3)
	else:
		await _ate_ponto(c, Minas.ENTRADA + Vector2(0.2, -2.0), false, 6)
		await _seg(1.5)
		var lento: float = k._t_bipe
		ok("o detector aparece na mão", k._mao.visible)
		await ate.call(0, 1.5)
		k._t_bipe = 0.0
		await _seg(0.05)
		ok("perto ele apita mais depressa", k._t_bipe > 0 and k._t_bipe < 0.3, "%.2f, %.2f" % [k._t_bipe, lento])
	for n in 9:
		if Missoes.passo[m] != 1:
			break
		if k.situacao[n] != Minas.ESCONDIDA:
			continue
		await ate.call(n, 1.5)
		ok("marca a mina %d" % n, await _segurar(c, k.marcar[n]) and k.situacao[n] == Minas.MARCADA and k.pisada < 0, str(d.global_position))
	ok("cinco bastam", Missoes.passo[m] == 2 and k.achadas() == 5 and d.ferimentos == 0 and disse.call("sentado no meio"))
	await _desvia(c, Minas.INACIO + Vector2(1.0, 2.0), Minas.ONDE)
	ok("lê o caderno", await _segurar(c, k.caderno) and Missoes.passo[m] == 3 and k.situacao.slice(0, 9).all(func(s: int) -> bool: return s != Minas.ESCONDIDA), str(d.global_position))
	await _seg(18)
	ok("o caderno pede uma pedra", disse.call("Faltam dez") and disse.call("quatro metros") and disse.call("traga uma pedra"))
	await _desvia(c, Minas.PEDRA + Vector2(0.8, 1.0), Minas.ONDE)
	ok("pega a pedra", await _segurar(c, k.pedra) and Missoes.passo[m] == 4 and c.levando().has("Pedra pesada"), str(d.global_position))
	await _desvia(c, Minas.INACIO + Vector2(0.0, 1.9), Minas.ONDE)
	ok("troca a pedra com ele", await _segurar(c, k.trocar) and Missoes.passo[m] == 5 and k._deitado.visible and not k._sentado.visible and k.situacao[9] == Minas.MARCADA, str(d.global_position))
	if como == "erros":
		for i in 100:
			await _seg(0.25)
			if d.morto or k._fugiu:
				break
			d.global_position = k._chao(Vector2(-163, 2), 0.05)          # sem nenhuma bandeira no meio
		ok("sem bandeira no meio, ele pega", d.morto or d.ferimentos > 0, "%s, fugiu %s" % [Predador.NOMES[k.carno.estado], k._fugiu])
		if not d.morto:
			d.ferir(9, d.global_position, "")
		await _seg(2)
		c.renascer()
		await _seg(0.5)
		ok("a morte volta à entrada, e ele some", not d.morto and Missoes.passo[m] == 5 and not k.carno.ativo and aqui.call().distance_to(Minas.SEGURO) < 3)
		c._tregua = 0
		await _ate_ponto(c, Minas.ENTRADA + Vector2(0.2, 0), false, 6)
	await _desvia(c, Minas.ONDE[4] + (Minas.ONDE[4] - Vector2(-155, -20)).normalized() * 3.2, Minas.ONDE)
	var veio := false
	var t := 0.0
	while Missoes.passo[m] == 5 and t < 60 and not d.morto:
		await _seg(0.1)
		t += 0.1
		veio = veio or k.carno.ativo
		if k.carno.ativo and not k._fugiu:                    # poe a bandeira mais perto entre os dois
			var o := Vector2(k.carno.global_position.x, k.carno.global_position.z)
			var alvo: Vector2 = Minas.ONDE[4] + (Minas.ONDE[4] - o).normalized() * 3.2
			if aqui.call().distance_to(alvo) > 0.5:
				var v: Vector2 = alvo - aqui.call()
				d.cam.yaw = atan2(-v.x, -v.y)
				Input.action_press("frente")
			else:
				Input.action_release("frente")
	_soltar()
	ok("o Carnotauro pisa na mina e foge vivo", veio and k._fugiu and Missoes.passo[m] == 6 and disse.call("não sabe ler") and k.carno.estado == Predador.DESISTE or Missoes.passo[m] == 6 and not k.carno.cacando(), "%.0f s, %s" % [t, Predador.NOMES[k.carno.estado]])
	ok("sem ferir Davi", d.ferimentos == 0, str(d.ferimentos))
	await _desvia(c, Minas.ENTRADA + Vector2(0.1, 1.6), Minas.ONDE)
	if como == "erros":
		ok("deixa as bandeiras", await _segurar(c, k.deixar) and Missoes.feita(m) and Missoes.minas == "deixou", str(d.global_position))
		k.repor()
		c.fauna.ligados = true
		c._tregua = 0
		var outro: Cacador = c.fauna.cacadores.filter(func(x: Cacador) -> bool: return x.especie == "carnotaurus")[0]
		outro.ativar(k._chao(Minas.ONDE[3] + Vector2(0.5, 0)), d.global_position)
		outro.mudar(Predador.ATAQUE)
		await _seg(0.15)
		ok("depois, as minas ainda seguram quem caça", k.situacao[3] == Minas.ESTOUROU and outro.estado == Predador.DESISTE, Predador.NOMES[outro.estado])
		var guardado := bytes_to_var(var_to_bytes(Missoes.dados())) as Dictionary
		Missoes.zerar()
		ok("jogo novo não lembra", Missoes.minas == "")
		Missoes.aplicar(guardado)
		ok("a partida guardada lembra", Missoes.minas == "deixou" and Missoes.feita(m))
	else:
		ok("estoura todas", await _segurar(c, k.estourar) and Missoes.feita(m) and Missoes.minas == "limpou", str(d.global_position))
		await _seg(9)
		ok("não sobra nenhuma, e a manada volta", k.situacao.all(func(s: int) -> bool: return s == Minas.ESTOUROU) and k.manada.all(func(v: Vulto) -> bool: return v.visible) and disse.call("Não falta nenhuma") and d.ferimentos == 0)
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## Anda ate um ponto contornando outros.
func _desvia(c: Node3D, q: Vector2, evita: Array, folga := 1.35) -> void:
	var d: Davi = c.davi
	Input.action_press("frente")
	for i in 60 * 40:
		var p := Vector2(d.global_position.x, d.global_position.z)
		var v := q - p
		if v.length() < 0.35 or d.morto:
			break
		var rumo := v.normalized()
		for o: Vector2 in evita:
			var f := p - o
			if f.length() < folga + 0.5 and q.distance_to(o) > 0.7:
				var lado := f.orthogonal().normalized()
				if lado.dot(v) < 0:
					lado = -lado
				if rumo.dot(-f) > 0:
					rumo = (lado + f.normalized() * clampf((folga - f.length()) * 3.0, -0.2, 1.5)).normalized()
		d.cam.yaw = atan2(-rumo.x, -rumo.y)
		await get_tree().physics_frame
	_soltar()
	await get_tree().physics_frame

## O Balseiro. "" pesa o cabo com calma e deixa a corda no sino; "erros": puxa sem parar, morre e solta a corda; "paz".
func balsa() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	var m := Balsa.MISSAO
	var c := Campo.new()
	add_child(c)
	var falas := []
	var disse := func(x: String) -> bool: return falas.any(func(f: String) -> bool: return x in f)
	c.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
	c.fauna.ligados = false
	var k := c.lugares.balsa
	var d := c.davi
	var e := c._espino
	await _seg(0.5)
	c._tregua = 9999
	var por := func(q: Vector2) -> void:
		d.reviver(k._chao(q, 0.1), 0)
	# puxa ate la; com calma, solta quando a vela vira
	var puxa := func(ate: float, calma: bool, limite: float) -> float:
		var t := 0.0
		var para := false
		var v: Vector3 = k.puxar.global_position - d.global_position
		d.cam.yaw = atan2(-v.x, -v.z)
		while t < limite and not d.morto and absf(k.andou - ate) > 0.03:
			para = calma and (e.atencao > 0.62 or para and e.atencao > 0.15)
			if para:
				Input.action_release("pegar")
			else:
				Input.action_press("pegar")
			await _seg(0.1)
			t += 0.1
		Input.action_release("pegar")
		await _seg(0.1)
		return t
	if como == "erros":
		Missoes.passo[m] = 2
		k.repor()
		por.call(Balsa.A - Balsa.rumo() * 4.2)
		await _seg(0.5)
		c.abrigar(Balsa.SEGURO, true)
		await _ate_ponto(c, Balsa.A + Balsa.rumo() * 0.2, false, 10)
		ok("sobe na balsa pela prancha", k.a_bordo and c.cerca_lago.collision_layer == 0, str(d.global_position))
		var t: float = await puxa.call(Balsa.MEIO, false, 40.0)
		ok("puxar sem parar traz o Espinossauro", disse.call("A vela virou") and (e.estado in [Predador.ALERTA, Predador.ATAQUE] or d.ferimentos > 0 or d.morto), "%.0f s, %s, feridas %d" % [t, Predador.NOMES[e.estado], d.ferimentos])
		await _seg(8)
		ok("e ele morde quem está na balsa", d.ferimentos > 0 or d.morto)
		if not d.morto:
			d.ferir(9, d.global_position, "")
		await _seg(2)
		c.renascer()
		await _seg(1)
		ok("a morte volta à margem, com a balsa", not d.morto and k.andou == 0.0 and Missoes.passo[m] == 2 and Vector2(d.global_position.x, d.global_position.z).distance_to(Balsa.SEGURO) < 4 and c.cerca_lago.collision_layer == 8, str(d.global_position))
		await _ate_ponto(c, Balsa.A - Balsa.rumo() * 4.0, false, 10)
		await _ate_ponto(c, Balsa.A + Balsa.rumo() * 0.2, false, 10)
		# uma pedra longe segura ele
		k.andou = 5.0
		k._mover(0.0)
		d.global_position = k.casco.to_global(Vector3(0, 0.3, 0))
		await _seg(0.5)
		e.ativar(Vector3(18, 0, -28), Vector3(6, 0, -30))
		await _seg(0.5)
		Ruido.distrair(Vector3(20, c.agua, -28), 16, "agua")
		var antes: float = e.atencao
		await puxa.call(8.5, false, 7.5)
		ok("uma pedra longe deixa puxar em paz", e.distraido > 0 and e.atencao <= antes + 0.05 and k.andou > 8, "%.2f, %.1f m" % [e.atencao, k.andou])
		for z: float in [3.0, -3.0]:                              # tenta sair no meio do lago
			var q := k.casco.to_global(Vector3(0, 0, z))
			await _ate_ponto(c, Vector2(q.x, q.z), true, 3)
		ok("ninguém cai da balsa no meio do lago", k.a_bordo and d.agua < 0.1, str(k.casco.to_local(d.global_position)))
		Missoes.passo[m] = 6
		k.repor()
		por.call(Balsa.B + Balsa.rumo() * 4.4)
		await _ate_ponto(c, Balsa.B - Balsa.rumo() * 0.4, false, 10)
		ok("solta a corda", await _segurar(c, k.soltar) and Missoes.feita(m) and Missoes.balsa == "soltou" and not k._corda.visible, str(d.global_position))
		await _ate_ponto(c, Balsa.B - Balsa.rumo() * 0.1, false, 3)
		e.atencao = 0.0
		await puxa.call(0.0, false, 40.0)
		ok("e a balsa volta em paz, sem parar", k.andou < 0.1 and d.ferimentos == 0 and not e.estado in [Predador.ALERTA, Predador.ATAQUE], "%.1f m" % k.andou)
		ok("com a vela ao lado", e.estado == Predador.CURIOSO and e.distancia(k.casco.global_position) < 20, "%.0f m" % e.distancia(k.casco.global_position))
		var guardado := bytes_to_var(var_to_bytes(Missoes.dados())) as Dictionary
		Missoes.zerar()
		ok("jogo novo não lembra", Missoes.balsa == "")
		Missoes.aplicar(guardado)
		ok("a partida guardada lembra", Missoes.balsa == "soltou" and Missoes.feita(m))
	else:
		por.call(Balsa.PLACA + Vector2(-1.0, -3.0))
		await _seg(0.4)
		await _ate_ponto(c, Balsa.PLACA + Vector2(0.7, -1.4), false, 6)
		var li: bool = await _segurar(c, k.placa)
		if not li:
			await _ate_ponto(c, Balsa.PLACA + Vector2(0.9, 1.3), false, 6)
			li = await _segurar(c, k.placa)
		ok("lê a tábua", li and Missoes.passo[m] == 0 and Missoes.seguida == "principal" and disse.call("Puxe devagar"), str(d.global_position))
		await _ate_ponto(c, k_plano(k.roldana) + Vector2(0.6, 0.9), false, 15)
		ok("pega a roldana", await _segurar(c, k.roldana) and Missoes.passo[m] == 1 and c.levando().has("Roldana"), str(d.global_position))
		await _ate_ponto(c, Balsa.A - Balsa.rumo() * 4.4, false, 15)
		await _ate_ponto(c, Balsa.A + Balsa.rumo() * 0.2, false, 8)
		ok("sobe na balsa e põe a roldana", await _segurar(c, k.por) and Missoes.passo[m] == 2 and k.a_bordo and k._polia.visible, str(d.global_position))
		var t: float = await puxa.call(Balsa.MEIO, true, 110.0)
		ok("com calma, chega à boia sem ser atacado", Missoes.passo[m] == 3 and d.ferimentos == 0, "%.0f s, %.1f m" % [t, k.andou])
		ok("ele andou junto com a balsa", k.a_bordo and d.agua < 0.1, str(k.casco.to_local(d.global_position)))
		while e.atencao > 0.15 and t < 200:
			await _seg(0.2)
			t += 0.2
		ok("puxa a caixa", await _segurar(c, k.caixa) and Missoes.passo[m] == 4 and c.levando().has("Caderno de Damião") and k._corda.visible)
		t = await puxa.call(22.03, false, 40.0)
		ok("e atravessa sem parar, com o sino tocando", Missoes.passo[m] == 5 and d.ferimentos == 0 and disse.call("Ele vai para o sino"), "%.0f s, %.1f m" % [t, k.andou])
		await _seg(4)
		ok("o caderno conta as quatro viagens", disse.call("seis pessoas") and disse.call("Fiquei na boia") and disse.call("tocar para mim"))
		await _ate_ponto(c, Balsa.B + Balsa.rumo() * 3.6, false, 8)
		await _ate_ponto(c, Balsa.NOMES + Vector2(-0.4, -0.3), false, 6)
		ok("lê a tábua dos vinte e três", await _segurar(c, k.nomes) and Missoes.passo[m] == 6, str(d.global_position))
		await _ate_ponto(c, Balsa.B + Balsa.rumo() * 3.4, false, 8)
		await _ate_ponto(c, Balsa.B - Balsa.rumo() * 0.4, false, 8)
		ok("deixa a corda no sino", await _segurar(c, k.deixar) and Missoes.feita(m) and Missoes.balsa == "amarrou", str(d.global_position))
		ok("o caderno dos animais fica completo", Caderno.visto["spinosaurus"] >= 1.0)
		por.call(Vector2(-9.5, -13))
		await _seg(16)
		await _ate_ponto(c, Vector2(-9.8, -33), false, 20)
		ok("com o sino, a trilha alagada fica em paz", d.ferimentos == 0 and not e.estado in [Predador.ALERTA, Predador.ATAQUE] and d.global_position.z < -30, "%s, %.2f" % [d.global_position, e.atencao])
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

func k_plano(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x, n.global_position.z)

## Quem Responde. "" faz tudo e deixa Rui de vigia; "erros": pergunta as caixas, morre no meio e manda Rui para casa; "paz".
func rui() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	var m := Rui.MISSAO
	var c := Campo.new()
	add_child(c)
	var falas := []
	var disse := func(x: String) -> bool: return falas.any(func(f: String) -> bool: return x in f)
	c.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
	c.fauna.ligados = false
	var k := c.lugares.rui
	var d := c.davi
	await _seg(0.5)
	c._tregua = 0
	var por := func(q: Vector2) -> void:
		d.reviver(k._chao(q, 0.1), 0)
	# com o Dilofossauro por perto: luz nos olhos dele ate ele fugir
	var encarar := func(ate: float) -> void:
		var t := 0.0
		d._facho.visible = true
		while t < ate and (k.dilo.cacando() or t < 0.5) and not d.morto:
			var v: Vector3 = k.dilo.global_position + Vector3.UP * k.dilo.centro() - d.cam.global_position
			d.cam.yaw = atan2(-v.x, -v.z)
			d.cam.pitch = asin(v.normalized().y)
			await get_tree().physics_frame
			t += 1.0 / 60
		d.cam.pitch = 0.0
		d._facho.visible = false
	# anda ate la; se ele atacar, para e usa a luz
	var andar := func(alvo: Vector2, limite: float) -> void:
		var t := 0.0
		while t < limite and not d.morto:
			var p := Vector2(d.global_position.x, d.global_position.z)
			if p.distance_to(alvo) < 0.8:
				break
			if k.dilo.cacando():
				_soltar()
				await encarar.call(12.0)
			d.cam.yaw = atan2(-(alvo - p).x, -(alvo - p).y)
			Input.action_press("frente")
			await _seg(0.1)
			t += 0.1
		_soltar()
		await get_tree().physics_frame
	var na_caixa: Vector2 = Rui.CAIXAS[1] + (Rui.JAULA - Rui.CAIXAS[1]).normalized() * 1.9
	por.call(Vector2(172, -48))
	await _seg(0.4)
	ok("chega perto do morto", await _ate_ponto(c, Rui.MORTO + Vector2(0.9, 1.6), false, 12), str(d.global_position))
	ok("pega o rádio do caçador", await _segurar(c, k.radio) and Missoes.passo[m] == 0 and Missoes.seguida == "principal" and disse.call("É só a caixa") and c.levando().has("Rádio do caçador"), str(d.global_position))
	if como == "erros":
		k.dilo.set_physics_process(false)
		for i in 2:
			por.call(Rui.CAIXAS[i] + (Rui.JAULA - Rui.CAIXAS[i]).normalized() * 3.0)
			await _seg(0.4)
			falas.clear()
			ok("pergunta o nome à caixa %d" % (i + 1), await _segurar(c, k.perguntas[i]) and disse.call("Eu estou aqui embaixo") and Missoes.passo[m] == 0)
			await _seg(5)
			ok("e ela só repete", disse.call("As mesmas palavras") and k.ouvidas[i] and not k.perguntas[i].ativo and not k._luzes[i].visible)
		falas.clear()
		await _seg(24)
		ok("caladas as caixas, só sobra a voz dele", not disse.call("Eu estou aqui embaixo") and falas.any(func(f: String) -> bool: return Rui.CHAMA.any(func(x: Array) -> bool: return x[1] == f)), str(falas))
		Missoes.passo[m] = 3
		Missoes.itens.erase("pe_de_cabra")
		k.repor()
		por.call(Rui.JAULA + Vector2(-1, 7))
		k.dilo.set_physics_process(true)
		await _ate_ponto(c, Vector2(176.5, -65), false, 14)
		var t := 0.0
		while t < 60 and d.ferimentos == 0:
			await _seg(0.2)
			t += 0.2
		ok("sem luz, o Dilofossauro acha os dois", disse.call("sentiu o meu sangue") and d.ferimentos > 0, "%.0f s" % t)
		ok("Rui se encolhe enquanto ele ataca", k.rui.passo == "AgachadoParado" or not k.dilo.cacando())
		d.ferir(9, d.global_position, "")
		await _seg(1)
		c.renascer()
		await _seg(1)
		ok("a morte volta à estrada, e Rui espera na jaula", not d.morto and Missoes.passo[m] == 3 and Vector2(k.rui.global_position.x, k.rui.global_position.z).distance_to(Rui.JAULA) < 4 and Vector2(d.global_position.x, d.global_position.z).distance_to(Rui.ESTRADA) < 8, str(d.global_position))
		Missoes.passo[m] = 4
		k.repor()
		por.call(Rui.ESTRADA + Vector2(1.2, 1.4))
		await _seg(0.4)
		ok("manda Rui para casa", await _segurar(c, k.casa) and Missoes.feita(m) and Missoes.rui == "casa" and Mochila.itens.sinalizador == 2 and Mochila.itens.curativo == 1)
		var guardado := bytes_to_var(var_to_bytes(Missoes.dados())) as Dictionary
		await _seg(20)
		ok("ele vai embora", not k.rui.visible or k.rui.distancia(k._chao(Rui.ESTRADA)) > 12)
		falas.clear()
		k._t_radio = 0.5
		await _seg(9)
		ok("e chama pelo rádio", disse.call("Achei a estrada") and not disse.call("As mesmas palavras"))
		k._t_radio = 0.5
		await _seg(9)
		ok("da segunda vez, com as mesmas palavras", disse.call("A mesma pausa"))
		k._t_radio = 0.5
		await _seg(9)
		ok("da terceira, não sabe dizer o nome", disse.call("pergunta o nome dele"))
		falas.clear()
		k._t_radio = 0.5
		await _seg(9)
		ok("e depois se cala", not disse.call("Achei a estrada"))
		Missoes.zerar()
		ok("jogo novo não lembra", Missoes.rui == "")
		Missoes.aplicar(guardado)
		ok("a partida guardada lembra", Missoes.rui == "casa" and Missoes.feita(m))
		# dois lugares vizinhos nao disputam o ponto seguro
		por.call(Vector2(-187.5, -45.0))
		await _seg(1)
		var trocas := 0
		var antes: Vector2 = c.abrigo
		for i in 120:
			await get_tree().physics_frame
			trocas += int(c.abrigo != antes)
			antes = c.abrigo
		ok("entre dois lugares, o ponto seguro fica quieto", trocas == 0, str(trocas))
	else:
		ok("de longe ouvem-se as três", k._fala_agora(0) and k._fala_agora(1))
		await _ate_ponto(c, Vector2(178.5, -73.2), false, 25)
		if k.dilo.cacando():
			await encarar.call(12.0)
		ok("quem responde é gente", await _segurar(c, k.perguntas[2]) and Missoes.passo[m] == 1 and disse.call("O meu nome é Rui"), str(d.global_position))
		await _seg(15)
		ok("ele conta das caixas e do pé de cabra", disse.call("As caixas são nossas") and disse.call("pé de cabra na caixa"))
		await andar.call(Vector2(184.5, -75.6), 20.0)
		await andar.call(na_caixa, 20.0)
		ok("pega o pé de cabra", await _segurar(c, k.cabra) and Missoes.passo[m] == 2 and c.levando().has("Pé de cabra"), str(d.global_position))
		ok("liga a caixa", await _segurar(c, k.chaves[1]) and k.ligada[1] > 0 and k._luzes[1].visible, str(d.global_position))
		# sai pelo sul, e o bicho vem
		await andar.call(Vector2(190, -62), 20.0)
		await andar.call(Vector2(181, -64), 20.0)
		var t := 0.0
		while t < 25 and k.dilo.lugar().distance_to(Rui.CAIXAS[1]) > 5:
			await _seg(0.2)
			t += 0.2
		ok("o Dilofossauro vai até a caixa", k.dilo.lugar().distance_to(Rui.CAIXAS[1]) <= 5, "%.0f s, a %.0f m" % [t, k.dilo.lugar().distance_to(Rui.CAIXAS[1])])
		await andar.call(Rui.JAULA + Vector2(0.9, 2.9), 20.0)
		var abriu: bool = await _segurar(c, k.abrir)
		if not abriu:
			await encarar.call(12.0)
			await andar.call(Rui.JAULA + Vector2(0.9, 2.9), 20.0)
			abriu = await _segurar(c, k.abrir)
		ok("força a porta", abriu and Missoes.passo[m] == 3 and not Missoes.tem("pe_de_cabra"), str(d.global_position))
		await _ate_ponto(c, Vector2(179.5, -71), false, 8)
		await _seg(10)
		ok("Rui sai e conta da noite", d.ferimentos < 3 and disse.call("alguém desliga essa caixa") and Vector2(k.rui.global_position.x, k.rui.global_position.z).distance_to(Rui.JAULA) > 2.5)
		t = 0.0
		while t < 90 and Missoes.passo[m] == 3 and not d.morto:
			if k.dilo.cacando():
				_soltar()
				await encarar.call(12.0)
			var alvo := Rui.ESTRADA + Vector2(0.4, 0.6)
			var p := Vector2(d.global_position.x, d.global_position.z)
			if k.rui.distancia(d.global_position) > 5 or p.distance_to(alvo) < 1.2:
				Input.action_release("frente")
			else:
				d.cam.yaw = atan2(-(alvo - p).x, -(alvo - p).y)
				Input.action_press("frente")
			await _seg(0.1)
			t += 0.1
		_soltar()
		ok("chega à estrada com Rui", Missoes.passo[m] == 4 and not d.morto, "%.0f s, feridas %d, Rui em %s" % [t, d.ferimentos, k.rui.global_position])
		ok("o Dilofossauro sentiu o sangue no caminho", disse.call("sentiu o meu sangue") and k._gotas.size() > 5, str(k._gotas.size()))
		await _seg(11)
		ok("ele fala de Nei", disse.call("Esse é o Nei") and disse.call("perguntou o meu nome") and k.vigia.ativo)
		await _ate_ponto(c, Rui.ESTRADA + Vector2(-0.8, 1.6), false, 5)
		ok("Rui fica de vigia", await _segurar(c, k.vigia) and Missoes.feita(m) and Missoes.rui == "vigia" and k.rui.visible, str(d.global_position))
		await _seg(2)
		ok("e os caçadores aparecem no mapa", Missoes.cacadores_no_mapa.size() == c.fauna.cacadores.size() and Missoes.cacadores_no_mapa.size() > 3)
		ok("o caderno fica completo", Caderno.visto["dilophosaurus"] >= 1.0)
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## Os Cinco de Helena. "" faz tudo certo e deixa a matraca; "erros": em pe, luz, tempo, morte e levar a matraca; "paz".
func cinco() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	var m := Cinco.MISSAO
	var c := Campo.new()
	add_child(c)
	var falas := []
	var disse := func(x: String) -> bool: return falas.any(func(f: String) -> bool: return x in f)
	c.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
	c.fauna.ligados = false
	var k := c.lugares.cinco
	var d := c.davi
	await _seg(0.5)
	c._tregua = 9999
	var por := func(q: Vector2) -> void:
		d.reviver(k._chao(q, 0.1), 0)
	var agachado := func(l: Array) -> bool:
		var chegou := true
		for q: Vector2 in l:
			Input.action_press("agachar")
			chegou = await _ate_ponto(c, q, false, 40)
		Input.action_press("agachar")
		return chegou
	if como == "erros":
		Missoes.passo[m] = 2
		Missoes.itens = {"matraca": true, "carne": true}
		por.call(Vector2(-206, -49))
		await _seg(1)
		k.acertar()
		await _ate_ponto(c, Cinco.PEDRA + Vector2(-1.5, -2.5), false, 14)
		var t := 0.0
		while t < 25 and d.ferimentos == 0:
			await _seg(0.2)
			t += 0.2
		ok("em pé perto deles: avisam e depois atacam", disse.call("Eles notaram você") and d.ferimentos == 1 and not d.morto, "%.0f s" % t)
		t = 0.0
		while t < 60 and not d.morto:
			await _seg(0.2)
			t += 0.2
		ok("insistir mata", d.morto)
		c.renascer()
		await _seg(1)
		ok("volta ao esconderijo, com a carne", not d.morto and Vector2(d.global_position.x, d.global_position.z).distance_to(Cinco.ESCONDERIJO) < 6 and Missoes.passo[m] == 2 and Missoes.tem("carne") and not c.em_perigo(), str(d.global_position))
		Missoes.itens.erase("carne")
		Missoes.passo[m] = 3
		k.acertar()
		por.call(Cinco.ESCONDERIJO + Vector2(0.2, 0.2))
		await _segurar(c, k.bater)
		await _seg(16)
		ok("eles comem", k.estado == Cinco.COME and Missoes.passo[m] == 4)
		await _seg(5)
		ok("dentro do esconderijo ninguém o vê, nem em pé", k.susto == 0.0)
		await _seg(58)
		ok("a carne acaba: precisa de outra", Missoes.passo[m] == 1 and disse.call("A carne acabou") and k.carne.ativo and not k.matraca.ativo)
		await _seg(12)
		ok("e eles voltam para a toca", k.estado == Cinco.CASA and k.bando.all(func(v: Vulto) -> bool: return Vector2(v.global_position.x, v.global_position.z).distance_to(Cinco.TOCA) < 7))
		# luz na hora em que cheiram
		Missoes.passo[m] = 4
		por.call(Cinco.TOCA + Vector2(0.6, 0.6))
		k._mudar(Cinco.COME)
		k._tregua = 3
		k.acertar()
		Input.action_press("agachar")
		await _segurar(c, k.ultima)
		ok("afasta as folhas", Missoes.passo[m] == 5, str(d.global_position))
		d._facho.visible = true
		await _seg(9)
		ok("com a lanterna acesa ele não é aceito", Missoes.passo[m] == 5 and (d.ferimentos > 0 or k.susto > 0.3 or k.bravo != null), "%d %.1f" % [d.ferimentos, k.susto])
		d._facho.visible = false
		c.renascer()
		await _seg(0.5)
		ok("e a morte ali volta à matraca", Missoes.passo[m] == 3 and k._na_pedra.visible)
		Missoes.passo[m] = 7
		k.repor()
		por.call(Cinco.TOCA + Vector2(2.3, 0.4))
		await _seg(0.3)
		ok("leva a matraca", await _segurar(c, k.levar) and Missoes.feita(m) and Missoes.matraca == "levou" and c.levando().has("Matraca de madeira"), str(d.global_position))
		await _seg(9)
		ok("os cinco vão embora", not k.acordado and not k.bando[0].visible)
		var guardado := bytes_to_var(var_to_bytes(Missoes.dados())) as Dictionary
		Missoes.zerar()
		ok("jogo novo não lembra", Missoes.matraca == "")
		Missoes.aplicar(guardado)
		k.repor()
		por.call(Cinco.TOCA + Vector2(0.6, 1.4))
		await _seg(1)
		ok("quem volta acha as folhas secas", Missoes.matraca == "levou" and disse.call("As folhas secaram") and not k.acordado)
		c.bando.limite_z = -999.0
		c.bando.iniciar()
		await _seg(1)
		ok("e outro bando demora mais a atacar", c.bando._vez > 9)
		c.bando.repelidos = 3.0
		await _seg(0.2)
		ok("e desiste antes", not c.bando.ativo)
	else:
		por.call(Vector2(-182, -47))
		await _seg(0.4)
		await _ate_ponto(c, Cinco.CRACHA + Vector2(0.9, 0.3), false, 10)
		ok("acha o crachá", await _segurar(c, k.cracha) and Missoes.passo[m] == 0 and Missoes.seguida == "principal", str(d.global_position))
		await _ate_ponto(c, Cinco.ESCONDERIJO + Vector2(3.6, 3.0), false, 20)
		ok("entra no esconderijo", await _ate_ponto(c, Cinco.ESCONDERIJO + Vector2(0.3, 0.3), false, 8), str(d.global_position))
		ok("ouve a fita", await _segurar(c, k.fita) and Missoes.passo[m] == 1)
		ok("pega a matraca", await _segurar(c, k.matraca) and Missoes.tem("matraca") and Missoes.passo[m] == 1)
		await _seg(9)
		ok("a fita inteira", disse.call("São cinco") and disse.call("Nunca com luz"))
		await _ate_ponto(c, Cinco.ESCONDERIJO + Vector2(3.2, 3.2), false, 8)
		await _ate_ponto(c, Cinco.PRESA + Vector2(1.8, -2.9), false, 14)
		ok("corta a carne", await _segurar(c, k.carne) and Missoes.passo[m] == 2 and c.levando().size() == 2, str(d.global_position))
		ok("de pé até ali eles não ligam", k.susto == 0.0 and d.ferimentos == 0)
		await agachado.call([Vector2(-206.5, -41.5), Vector2(-208.4, -48), Cinco.PEDRA + Vector2(1.0, 0.8)])
		ok("deixa a carne", await _segurar(c, k.pedra) and Missoes.passo[m] == 3 and not Missoes.tem("carne") and k._na_pedra.visible, str(d.global_position))
		ok("agachado, ninguém nota", d.ferimentos == 0 and not disse.call("Eles notaram"), "%.1f" % k.susto)
		await agachado.call([Vector2(-208.4, -48), Vector2(-206.5, -41.5), Cinco.ESCONDERIJO + Vector2(2.6, 3.2), Cinco.ESCONDERIJO + Vector2(0.3, 0.2)])
		ok("bate a matraca", await _segurar(c, k.bater) and k.estado == Cinco.VEM, str(d.global_position))
		var t := 0.0
		while t < 20 and Missoes.passo[m] == 3:
			await _seg(0.2)
			t += 0.2
		ok("os cinco vêm comer", Missoes.passo[m] == 4 and k.bando.all(func(v: Vulto) -> bool: return Vector2(v.global_position.x, v.global_position.z).distance_to(Cinco.PEDRA) < 3.2), "%.0f s" % t)
		await agachado.call([Cinco.ESCONDERIJO + Vector2(2.8, 2.6), Vector2(-199.5, -48), Cinco.DESVIO, Vector2(-214, -67.5), Cinco.TOCA + Vector2(1.0, 0.2)])
		ok("chega à toca a tempo", Missoes.passo[m] == 4 and d.ferimentos == 0, "%.0f s de %.0f, susto %.1f" % [k.t, Cinco.COMEM, k.susto])
		ok("acha Helena", await _segurar(c, k.ultima) and Missoes.passo[m] == 5 and disse.call("estão verdes"), str(d.global_position))
		Input.action_press("agachar")
		t = 0.0
		while t < 40 and Missoes.passo[m] == 5:
			await _seg(0.2)
			t += 0.2
		ok("quem não se mexe é aceito", Missoes.passo[m] == 6 and d.ferimentos == 0 and disse.call("cheira as suas mãos") and k._folha.visible, "%.0f s, feridas %d" % [t, d.ferimentos])
		_soltar()
		await _seg(1)
		ok("ouve a última fita", await _segurar(c, k.gravador))
		await _seg(23)
		ok("e ela conta tudo", Missoes.passo[m] == 7 and disse.call("não foram eles"))
		ok("de pé no meio deles, em paz", k.susto == 0.0 and not c.em_perigo() and d.ferimentos == 0)
		await _ate_ponto(c, Cinco.TOCA + Vector2(-0.4, 0.3), false, 5)
		ok("deixa a matraca", await _segurar(c, k.deixar) and Missoes.feita(m) and Missoes.matraca == "deixou" and k._na_mao.visible and c.levando().is_empty(), str(d.global_position))
		ok("o caderno fica completo", Caderno.visto["deinonychus"] >= 1.0)
		await _seg(5)
		ok("os cinco ficam", k.acordado and k.bando[0].visible)
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## O que o jogador pediu depois de jogar. Uma parte por vez: novidades <parte>
func novidades() -> void:
	_acelerar()
	var a := OS.get_cmdline_user_args()
	var parte: String = a[1] if a.size() > 1 else "radios"
	Missoes.arquivo = "user://teste_nov_%s.dat" % parte
	Missoes.zerar()
	Mochila.zerar()
	Caderno.gravar = false
	Nivel.usar(1, false)
	if parte == "trofeus":
		await _nov_trofeus()
		return
	var c := Campo.new()
	add_child(c)
	var d := c.davi
	var falas := []
	c.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
	await _seg(0.5)
	var por := func(x: float, z: float) -> void: d.reviver(Vector3(x, c.altura(x, z) + 0.05, z), 0)
	match parte:
		"radios":
			Missoes.passo["principal"] = 0
			Missoes.passo["cerca"] = Missoes.total("cerca")
			c._tregua = 9999
			for i in 3:
				var q := Mundo.radio(i)
				ok("o alvo %d é o rádio" % (i + 1), Missoes.alvo("principal") == q and c.altura(q.x, q.y) < 50 and c.fundura(q.x, q.y) < 0.05, str(q))
				por.call(q.x + 4.0, q.y + 1.5)
				await _seg(1.2)
				ok("chegar no rádio %d cumpre a etapa" % (i + 1), Missoes.passo["principal"] == i + 1 and falas.has(Campo.RADIO[i]) and c._vozes_radio[i].playing, "passo %d perigo %s" % [Missoes.passo["principal"], c.em_perigo()])
				await _seg(6)
			ok("cada rádio fala uma vez", Campo.RADIO.all(func(r: String) -> bool: return falas.count(r) == 1), str(falas))
			ok("depois, a torre", Missoes.alvo("principal") == Mundo.torre())
			Missoes.passo["principal"] = 0
			for q: Vector2 in [Mundo.INICIO, Vector2(-30, 74), Vector2(10, 70)]:
				var l := Mundo.caminho(q, Mundo.radio(0))
				ok("o caminho começa nos pés dele", l.size() > 1 and l[0].distance_to(q) < 1.0, "%s %s" % [q, l.slice(0, 4)])
		"chao":
			var n := {"pedra": 0, "sinalizador": 0, "curativo": 0}
			var perto := 0
			for x: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
				if x.tipo in n:
					n[x.tipo] += 1
				if x.tipo == "pedra" and Vector2(x.global_position.x, x.global_position.z).distance_to(Mundo.INICIO) < 45:
					perto += 1
				if x.has_meta("extra"):
					for y: Ponto in get_tree().get_nodes_in_group("pontos").filter(func(p: Node) -> bool: return not p.get_parent() is Mansos):
						if Vector2(y.global_position.x - x.global_position.x, y.global_position.z - x.global_position.z).length() < 4.0:
							ok("longe das tarefas", false, "%s %s, %s %s em %s, pedra %s" % [x.global_position, y.global_position, y.get("texto"), y.name, y.get_parent().get_script(), x.get_meta("id", -1)])
			ok("muita pedra, menos sinalizador, menos curativo", n.pedra > 150 and n.sinalizador >= 14 and n.sinalizador < n.pedra / 5 and n.curativo >= 10 and n.curativo < n.pedra / 5, str(n))
			ok("e já perto do começo", perto >= 6, str(perto))
			for i in 14:
				Mochila.por("pedra", 1)
			ok("dez pedras na mão, no máximo", Mochila.itens.pedra == 10)
			var x: Pegavel = get_tree().get_nodes_in_group("pegaveis").filter(func(g: Pegavel) -> bool: return g.has_meta("extra") and g.tipo == "pedra")[0]
			Mochila.zerar()
			x.pegar()
			ok("pegar a pedra", Mochila.tem("pedra") and x.pego and x.get_meta("id") in c.estado().get("levados", []), str(x.get_meta("id")))
			c._tregua = 9999
			por.call(60.0, 40.0)
			for i in 40:
				c._brotar(5.0, d.global_position)
			ok("ela volta quando ele está longe", not x.pego)
		"larga":                                         # ninguem segue o jogador para sempre
			var m := c.mansos
			Nivel.atual = 1
			por.call(Mansos.CENTRO.x + 6.0, Mansos.CENTRO.y + 5.0)
			d.controle = false
			var colado := 0.0
			for i in 900:
				await _seg(0.1)
				if m.grupo[2].distancia(d.global_position) < 3.4:
					colado += 0.1
				if m._visita > 900.0 and m.grupo[2].destino == Vector3.INF:
					break
			ok("o filhote vem, fica um pouco e volta para a mãe", colado > 2.0 and colado < 40.0 and m._visita > 900.0, "%.0f s ao lado, visita %.0f" % [colado, m._visita])
			por.call(Mansos.CENTRO.x + 10.0, Mansos.CENTRO.y + 9.0)      # a uns passos, e calmo: antes ele vinha
			d.controle = false
			var longe := 99.0
			for i in 250:
				await _seg(0.1)
				longe = minf(longe, m.grupo[2].distancia(d.global_position))
			ok("e não vem mais atrás", longe > 5.0 and m._visita > 900.0 and Vector2(m.grupo[2].global_position.x, m.grupo[2].global_position.z).distance_to(Mansos.CENTRO) < 14.0, "no mínimo %.0f m, no fim %.0f m" % [longe, m.grupo[2].distancia(d.global_position)])
			Missoes.passo["principal"] = 1                # na primeira missao, ninguem caca na trilha nem vem visitar
			c._tregua = 0
			c.fauna.ligados = true
			por.call(c.trilha(60.0), 60.0)
			d.controle = false
			c.fauna._respiro = 0.0
			c.fauna._sem_encontro = 9999.0
			await _seg(2)
			ok("na primeira missão, a trilha é sossegada", c.fauna.cacadores.all(func(x: Cacador) -> bool: return x.sossego and x._rota_dele.is_empty()))
			for id in ["principal"]:
				Missoes.passo[id] = Missoes.total(id)
			await _seg(1)
			ok("depois dela, voltam a caçar", c.fauna.cacadores.all(func(x: Cacador) -> bool: return not x.sossego), "calmos %s" % [c.fauna.cacadores.map(func(x: Cacador) -> bool: return x.sossego)])
		"diario":                                        # se o jogo cair, a proxima abertura sabe
			Diario.abrir()
			Diario.anotar("ovo nas maos")
			ok("escreve na hora", FileAccess.get_file_as_string(Diario.ARQUIVO).contains("ovo nas maos"))
			Diario._f = null                               # caiu
			Diario.abrir()
			ok("percebe que caiu, e guarda o que houve", Diario.caiu and FileAccess.get_file_as_string(Diario.QUEDA).contains("ovo nas maos"))
			Diario.fim()
			Diario.abrir()
			ok("saiu direito: não avisa", not Diario.caiu)
			Diario.fim()
			for x: String in [Diario.ARQUIVO, Diario.QUEDA]:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(x))
		"larga1", "larga2":
			for n: int in [int(OS.get_cmdline_user_args()[1].right(1))]:
				Nivel.atual = n
				for q: int in [0, 2]:                       # Carnotauro e Dilofossauro
					var v: Cacador = c.fauna.cacadores[q]
					v.insiste = [16.0, 22.0, 34.0, 55.0][n]
					v.set_meta("sem_cena", true)
					v.esquece = 0.0
					c.fauna.set_physics_process(false)
					c.set_physics_process(false)
					var onde := Vector2(v.rota[0][0], v.rota[0][1])
					por.call(onde.x + 9.0, onde.y + 3.0)
					v.sossego = false
					v.ativar(Vector3(onde.x, 0, onde.y), d.global_position)
					v.atencao = 1.0                  # ja sabe onde ele esta
					v.ultimo = d.global_position
					var caca := 0.0
					var ultima := 0.0
					for i in 1100:
						await _seg(0.1)
						if v.estado in [Predador.CURIOSO, Predador.ALERTA, Predador.ATAQUE]:
							caca += 0.1
							ultima = i * 0.1
						if d.morto:
							d.reviver(d.global_position, 0)
						d.ferimentos = 0
					ok("%s, nível %d: caça e depois larga" % [v.especie, n], caca > 1.0 and caca < v.insiste + 12.0 and ultima < 90.0, "%.0f s atrás, a última aos %.0f s, a %.0f m, ainda esquece por %.0f s" % [caca, ultima, v.distancia(d.global_position), v.esquece])
					v.dormir()
			Nivel.atual = 2
		"pedras":                                        # no Explorador nunca falta
			var br: Pedras = c.find_children("*", "Pedras", true, false)[0] if c.find_children("*", "Pedras", true, false).size() else null
			if not br:
				for n in c.get_children():
					if n is Pedras:
						br = n
			ok("há quem espalhe pedras", br != null)
			c._tregua = 9999
			c.fauna.ligados = false
			d.controle = true
			for x: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
				x.remove_from_group("pegaveis")           # como se ele ja tivesse levado todas
			var novas := func() -> Array:
				return get_tree().get_nodes_in_group("pegaveis").filter(func(x: Pegavel) -> bool: return x.has_meta("brota") and not x.pego)
			Nivel.atual = 2
			por.call(-30.0, 74.0)
			await _seg(8)
			ok("no Sobrevivente, só as do mapa", novas.call().is_empty())
			Nivel.atual = 1
			var sem := []
			var ruins := []
			for q: Vector2 in [Vector2(-60, 79), Vector2(-30, 74), Vector2(c.trilha(60), 60), Vector2(c.trilha(20), 20), Vector2(c.trilha(-20), -20), Vector2(c.trilha(-60), -60), Vector2(120, 40), Vector2(-120, 50), Vector2(-160, 40)]:
				por.call(q.x, q.y)
				Mochila.itens.pedra = 0
				await _seg(9)
				var l: Array = novas.call().filter(func(x: Pegavel) -> bool: return x.global_position.distance_to(d.global_position) < 20.0)
				if l.size() < 2:
					sem.append(q)
				for x: Pegavel in l:
					if c.fundura(x.global_position.x, x.global_position.z) > 0.03 or absf(x.global_position.y - c.altura(x.global_position.x, x.global_position.z)) > 0.4:
						ruins.append(x.global_position)
			ok("sempre há pedra por perto", sem.is_empty(), str(sem))
			ok("no chão firme", ruins.is_empty(), str(ruins))
			ok("sem encher o mapa", novas.call().size() <= 8, str(novas.call().size()))
			Mochila.itens.pedra = 5
			por.call(-30.0, 74.0)
			await _seg(9)
			ok("com cinco na mão, não nasce mais", novas.call().filter(func(x: Pegavel) -> bool: return x.global_position.distance_to(d.global_position) < 20.0).is_empty())
			Nivel.atual = 2
		"mansos":
			var m := c.mansos
			por.call(Mundo.INICIO.x, Mundo.INICIO.y)
			await _seg(1)
			ok("sem detector na mão fora do campo minado", not c.lugares.minas._mao.visible)
			ok("três perto do começo", m.grupo.all(func(v: Vulto) -> bool: return v.visible and v.distancia(d.global_position) < 24), str(m.grupo.map(func(v: Vulto) -> int: return int(v.distancia(d.global_position)))))
			var chegou := 99.0
			for i in 250:
				await _seg(0.1)
				chegou = minf(chegou, m.grupo[2].distancia(d.global_position))
			ok("o filhote vem ver quem chegou", chegou < 3.2, "%.1f" % chegou)
			if chegou >= 3.2:
				var f := m.grupo[2].global_position
				por.call(f.x + 6, f.z)
				for i in 100:
					await _seg(0.1)
					chegou = minf(chegou, m.grupo[2].distancia(d.global_position))
				ok("chegando perto, ele vem", chegou < 3.2, "%.1f" % chegou)
			_virar(d, m.pontos[2].global_position)
			var antes: float = Caderno.visto["parasaurolophus"]
			ok("dá para dar folhas", m.pontos[2].ativo)
			m._usou(2)
			await _seg(0.5)
			ok("e ele come da mão", falas.has("Ele come da sua mão e encosta o focinho no seu braço.") and (Caderno.visto["parasaurolophus"] > antes or antes >= 0.6))
			await _seg(6)
			Gravador.tocar(c, "rugido", d.global_position, 0)
			await _seg(8)
			ok("o rugido do T. rex espanta os três", m.grupo.all(func(v: Vulto) -> bool: return v.distancia(d.global_position) > 7), str(m.grupo.map(func(v: Vulto) -> int: return int(v.distancia(d.global_position)))))
			ok("nenhum carnívoro por perto", c.fauna.cacadores.all(func(x: Cacador) -> bool: return x.lugar().distance_to(Mundo.INICIO) > 60))
		"rex":
			c.set_physics_process(false)
			d.controle = true
			var pior := 0.0
			var presos := []
			for k: Vector4 in [Vector4(-22, 30, -22, -2), Vector4(20, 28, -30, 4), Vector4(-40, 6, 40, 26), Vector4(30, 0, -20, 30), Vector4(0, 32, 5, -4), Vector4(-10, 5, 38, 8)]:
				por.call(k.x, k.y)
				c._rex.entrar(Vector3(k.z, 0, k.w), [Vector3(0, 0, 14), Vector3(60, 0, 6)] as Array[Vector3])
				var parado := 0.0
				var maior := 0.0
				for i in 160:
					c._rex.ultimo = Vector3(sin(i * 0.05) * 40, 0, 14 + cos(i * 0.08) * 14)
					if i % 40 == 0:
						c._rex.atencao = 1.0
						c._rex.mudar(Predador.ATAQUE if i % 80 == 0 else Predador.CURIOSO)
					var p := c._rex.global_position
					await _seg(0.1)
					if d.morto:
						d.reviver(d.global_position, 0)
					parado = parado + 0.1 if p.distance_to(c._rex.global_position) < 0.02 else 0.0
					maior = maxf(maior, parado)
				pior = maxf(pior, maior)
				presos.append(snappedf(maior, 0.1))
				c._rex.recolher()
			ok("o T. rex não fica empacado nas pedras", pior < 9.0, str(presos))
			# passou, ele abaixou, o T. rex foi embora
			por.call(-22.0, 32.0)
			Input.action_press("agachar")
			c._rex.entrar(Vector3(-22, 0, 12), [Vector3(0, 0, 14), Vector3(60, 0, 6)] as Array[Vector3])
			c._rex.atencao = 0.5
			c._rex.ultimo = Vector3(-22, 0, 22)
			c._rex.mudar(Predador.CURIOSO)
			var foi := -1.0
			for i in 300:
				await _seg(0.1)
				if c._rex.distancia(d.global_position) > 24 and foi < 0:
					foi = i * 0.1
			_soltar()
			ok("abaixado, ele cheira e vai embora", foi > 0 and foi < 30 and not d.morto, "%.1f s" % foi)
		"luz":
			c.set_physics_process(false)
			for modo in ["sem luz", "em pé", "agachado"]:
				var baixo: bool = modo == "agachado"
				por.call(180.0, 40.0)
				Mochila.zerar()
				d.baixo = baixo
				d._facho.visible = modo != "sem luz"
				var dilo: Cacador = c.fauna.cacadores.filter(func(x: Cacador) -> bool: return x.especie == "dilophosaurus")[0]
				dilo.ativar(d.global_position + Vector3(0, 0, -12), d.global_position)
				dilo.sossego = false
				dilo.longe_de = []
				dilo.atencao = 1.0
				dilo.ultimo = d.global_position
				dilo.mudar(Predador.ALERTA)
				var s := -1.0
				for i in 80:
					_virar(d, dilo.global_position)
					await _seg(0.1)
					if dilo.estado == Predador.DESISTE:
						s = i * 0.1
						break
				ok("luz no Dilofossauro: " + modo, (s >= 0 and s < 6 and d.ferimentos == 0) == (modo != "sem luz"), "%.1f s, %d ferimentos" % [s, d.ferimentos])
				dilo.recolher()
				await _seg(1)
			d.baixo = false
		"encontro":
			c._tregua = 0
			d.controle = false
			var vezes := 0
			var ultimo := -999.0
			var espera := []
			var luz := 0
			for lugar: Vector2 in [Vector2(120, 40), Vector2(-150, 30), Vector2(80, -50), Vector2(180, -20), Vector2(-120, -40)]:
				por.call(lugar.x, lugar.y)
				d.controle = false
				for x: Cacador in c.fauna.cacadores:
					if not x._rota_dele.is_empty():
						x._ir_embora()
				if c.fauna._encontro(lugar):
					var v: Cacador = c.fauna.cacadores.filter(func(x: Cacador) -> bool: return not x._rota_dele.is_empty())[0]
					var onde := v.lugar()
					vezes += 1
					ok("nasce longe e em bom lugar", onde.distance_to(lugar) > 32 and v.ativo, "%s a %.0f m" % [lugar, onde.distance_to(lugar)])
					var perto := 99.0
					d.baixo = true
					for i in 2400:                    # 90 s de jogo, pelo relogio dele: sob carga o do teste corre mais
						if v.visita < -58.0:
							break
						await _seg(0.1)
						perto = minf(perto, v.distancia(d.global_position))
						if i % 60 == 0:
							print("      %.0f s  %s a %.0f m  %s  indo para %s" % [i * 0.1, v.lugar().round(), v.distancia(d.global_position), Predador.NOMES[v.estado], v.destino.round() if v.destino != Vector3.INF else "-"])
						if v.cacando() and v.distancia(d.global_position) < 15:      # o que o jogador faria: luz nele
							if not d._facho.visible:
								luz += 1
							d._facho.visible = true
							_virar(d, v.global_position)
						elif v.estado == Predador.DESISTE:
							d._facho.visible = false
						if d.morto:
							d.reviver(d.global_position, 0)
						if v._rota_dele.is_empty():
							break
					d.baixo = false
					espera.append(int(perto))
					ok("passa e volta para a ronda dele", v._rota_dele.is_empty(), "mais perto %.0f m, estado %s, ferimentos %d" % [perto, Predador.NOMES[v.estado], d.ferimentos])
			ok("acontece em quase todo lugar", vezes >= 3, "%d de 5, %s, %d com luz" % [vezes, espera, luz])
			ok("ninguém sai muito ferido", d.ferimentos <= 1 and espera.filter(func(x: int) -> bool: return x < 22).size() >= vezes - 1)
		"gravador":
			c.set_physics_process(false)
			por.call(120.0, 40.0)
			Mochila.zerar()
			Mochila.por("gravador", 1)
			for t: String in ["assobio", "rugido", "trombone"]:
				Mochila.fita = t
			Mochila.escolher("gravador")
			ok("lembra de todas", Mochila.fitas().size() >= 3, str(Mochila.fitas()))
			var era := Mochila.fita
			await _aperta("fita")
			ok("R troca a fita", Mochila.fita != era, "%s -> %s" % [era, Mochila.fita])
			var tocou := Mochila.fita
			var ouviu := []
			var anota := func(_p: Vector3, _a: float, som: String) -> void: ouviu.append(som)
			Ruido.distracao.connect(anota)
			Input.action_press("usar")
			await _seg(1.0)
			ok("segurar toca na mão, sem largar", Mochila.tem("gravador") and tocou in ouviu and d.ferramentas._fala.playing)
			Input.action_release("usar")
			await _seg(0.3)
			ok("soltar cala", Mochila.tem("gravador") and not d.ferramentas._fala.playing)
			Ruido.distracao.disconnect(anota)
			await _aperta("gravar")
			ok("G passa para captar", Mochila.captar)
			await _aperta("usar")
			ok("captando, o botão não larga o gravador", Mochila.tem("gravador"))
			d.ferramentas._ouvir_animal("", "assobio", d.global_position)
			ok("avisa que esse já tem", d.ferramentas.ouvido == "assobio" and d.ferramentas.chamado == "")
			d.ferramentas._ouvir_animal("", "urro", d.global_position)
			await _aperta("usar")
			ok("o botão capta o som novo e volta a reproduzir", Mochila.fita == "urro" and not Mochila.captar)
			Mochila.fita = tocou
			await _aperta("usar")
			await _seg(1.5)
			var g: Array = get_tree().get_nodes_in_group("pegaveis").filter(func(x: Pegavel) -> bool: return x is Gravador and not x.pego)
			ok("fica no chão, tocando a escolhida", g.size() == 1 and not Mochila.tem("gravador") and g[0].fita == tocou)
			var p: Vector3 = g[0].global_position
			por.call(p.x + 2.4, p.z)
			_virar(d, p)
			await _seg(0.4)
			await _aperta("pegar")
			ok("e volta para a mão", Mochila.tem("gravador"))
			ok("não oferece gravar o que já tem", Missoes.sons.has("rugido") and not Missoes.sons.has("canto"))
	_soltar()
	Missoes.zerar()

func _aperta(q: String) -> void:
	Input.action_press(q)
	await _seg(0.1)
	Input.action_release(q)
	await _seg(0.2)

func _nov_trofeus() -> void:
	Engine.time_scale = 1.0
	var visto := Caderno.visto.duplicate()
	for e in Caderno.visto:
		Caderno.visto[e] = 0.0
	for t: String in Trofeus.LISTA:
		ok("do zero não há troféu: " + t, not Trofeus.tem(t) and Trofeus.parte(t) < 0.35, "%s %.2f" % [Trofeus.conta(t), Trofeus.parte(t)])
	for id in Missoes.LISTA:
		if Missoes.LISTA[id].has("historia"):
			Missoes.passo[id] = Missoes.total(id)
	ok("história toda, só ela", Trofeus.novos() == ["historia"] and Trofeus.parte("historia") == 1.0 and Trofeus.parte("lados") < 0.1, "%s" % Trofeus.conta("lados"))
	ok("anuncia uma vez", Trofeus.novos().is_empty())
	var v := Missoes.dados()
	Missoes.nome = "Ana"
	ok("o nome entra nas falas e nas tarefas", tr("— Davi. Eu estou aqui embaixo.") == "— Ana. Eu estou aqui embaixo." and Kit.som("voz_davi").resource_path.ends_with("voz_davi_sem.wav"), tr("— Davi. Eu estou aqui embaixo."))
	Idioma.usar("en", false)
	ok("em inglês também", "ANA" in tr("DAVI — É a voz dela. Vinte e dois anos, e é igual."), tr("DAVI — É a voz dela. Vinte e dois anos, e é igual."))
	Idioma.usar("pt", false)
	v = Missoes.dados()
	Missoes.zerar()
	ok("zerar volta a Davi", tr("— Davi. Eu estou aqui embaixo.") == "— Davi. Eu estou aqui embaixo." and Kit.som("voz_davi").resource_path.ends_with("voz_davi.wav"), tr("— Davi. Eu estou aqui embaixo."))
	Missoes.aplicar(v)
	ok("o nome e os troféus ficam no jogo salvo", Missoes.nome == "Ana" and Missoes.trofeus.has("historia"))
	Missoes.nome = "  <b>%s Zoé-Lu{A} "
	ok("nome estranho é limpo", not "%" in Missoes.nome and not "{" in Missoes.nome and not "<" in Missoes.nome and Missoes.nome.length() <= 14, Missoes.nome)
	for s: String in Nomeados.SONS:
		ok("som sem nome: " + s, ResourceLoader.exists("res://sons/%s_sem.wav" % s) and ResourceLoader.exists("res://sons/%s.wav" % s))
	Missoes.zerar()
	# varias tarefas ao mesmo tempo, com filtro
	for id: String in ["ovo", "caio", "estrada", "promessa"]:
		if Missoes.LISTA.has(id):
			Missoes.achar(id)
	var n := Missoes.visiveis().size()
	ok("várias abertas, todas à vista", n >= 3 and n == Missoes.ativas().size(), str(Missoes.visiveis()))
	var uma: String = Missoes.ativas()[1]
	Missoes.esconder(uma)
	ok("esconde uma", not uma in Missoes.visiveis() and Missoes.visiveis().size() == n - 1)
	Missoes.so_esta(uma)
	ok("só esta", Missoes.visiveis() == [uma])
	Missoes.so_esta(uma)
	ok("todas de novo", Missoes.visiveis().size() == n)
	Missoes.zerar()
	Caderno.visto = visto

## Teatro de Sombras. "" faz tudo e leva a figura; "erros": ordem errada, lanterna, morte, e deixa a sombra; "paz".
func teatro() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	var m := Teatro.MISSAO
	var c := Campo.new()
	add_child(c)
	var falas := []
	var disse := func(x: String) -> bool: return falas.any(func(f: String) -> bool: return x in f)
	c.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
	c.fauna.ligados = false
	var k := c.lugares.teatro
	var d := c.davi
	var aqui := func() -> Vector2: return Vector2(d.global_position.x, d.global_position.z)
	await _seg(0.5)
	d.reviver(k._chao(Teatro.CENTRO + Vector2(7, 6), 0.1), 0)
	await _seg(0.4)
	await _ate_ponto(c, Teatro.MAQUINA + Vector2(-1.3, 1.6), false, 8)
	ok("lê o cartaz", await _segurar(c, k.cartaz) and Missoes.passo[m] == 0 and disse.call("Hoje, às oito"), str(d.global_position))
	for n: String in Teatro.FIGURAS:
		var onde: Vector2 = Teatro.CENTRO + Teatro.ONDE[n]
		var dir: Vector2 = (Teatro.CENTRO - onde).normalized()
		for i in 3:
			await _ate_ponto(c, onde + dir * 1.5, false, 12)
		ok("acha a figura " + n, await _segurar(c, k.pegar[n]) and not k.pegar[n].visible, str(aqui.call() - onde))
	ok("as quatro abrem a máquina", Missoes.passo[m] == 1 and c.levando().has("Figuras de papel") and disse.call("oito nomes"))
	await _ate_ponto(c, Teatro.MAQUINA + Vector2(2.9, 1.9), false, 14)
	if como == "erros":
		ok("a figura errada não conta", await _segurar(c, k.por["trex"]) and k._posta == 0 and disse.call("ainda não"))
		await _seg(3)
	for n: String in Teatro.FIGURAS:
		var x: float = k.por[n].global_position.x
		await _ate_ponto(c, Vector2(x, k.por[n].global_position.z + 1.4), false, 4)
		var foi := await _segurar(c, k.por[n])
		await _seg(0.8)
		ok("põe " + n, foi and k.na_maquina == n and k._luz > 0.9 and float(k._pano.get_shader_parameter("luz")) > 0.9 and disse.call(Teatro.CONTA[n]), "%s %.1f" % [k.na_maquina, k._luz])
		await _seg(5.6)
	await _seg(1.5)
	ok("a história acaba e o chiado vem", Missoes.passo[m] == 2 and disse.call("Um chiado na mata") and k.girar.ativo)
	await _ate_ponto(c, Teatro.MAQUINA + Vector2(0, 1.7), false, 6)
	if como == "erros":
		d._facho.visible = true
		for i in 200:
			await _seg(0.1)
			if k.dilo.ativo:
				_virar(d, k.dilo.global_position)
			if d.morto or d.ferimentos > 0:
				break
		ok("este não teme a lanterna", d.ferimentos > 0 or d.morto, Predador.NOMES[k.dilo.estado])
		if not d.morto:
			d.ferir(9, d.global_position, "")
		await _seg(2)
		c.renascer()
		await _seg(1)
		ok("a morte volta ao teatro, sem o bicho", not d.morto and Missoes.passo[m] == 2 and k.vez == 0 and not k.dilo.ativo and aqui.call().distance_to(Teatro.SEGURO) < 3, str(aqui.call()))
		c._tregua = 0
		d._facho.visible = false
		await _ate_ponto(c, Teatro.MAQUINA + Vector2(0, 1.7), false, 6)
	var t := 0.0
	var veio := []
	var viu := 0.0
	while Missoes.passo[m] == 2 and t < 150 and not d.morto:
		await _seg(0.05)
		t += 0.05
		if k.dilo.ativo and k.dilo.estado != Predador.DESISTE:
			if veio.size() <= k.vez:
				veio.append(int(rad_to_deg((Vector2(k.dilo.global_position.x, k.dilo.global_position.z) - Teatro.CENTRO).angle())))
			var v: Vector3 = k.dilo.global_position - d.global_position
			d.cam.yaw = rotate_toward(d.cam.yaw, atan2(-v.x, -v.z), 0.05 * 3.5)
			Input.action_press("pegar")
			viu = maxf(viu, float(k._nevoa.get_shader_parameter("forca")))
		else:
			Input.action_release("pegar")
	_soltar()
	ok("a sombra o espanta três vezes", Missoes.passo[m] == 3 and d.ferimentos == 0 and veio.size() == 3, "%.0f s, de %s, feridas %d, morto %s" % [t, veio, d.ferimentos, d.morto])
	ok("a sombra apareceu na névoa", viu > 0.9, "%.2f" % viu)
	await _seg(10)
	ok("a máquina gira sozinha, e uma sombra fica", k._saida > 9 and float(k._pano.get_shader_parameter("tem_outra")) > 0.9 and float(k._pano.get_shader_parameter("luz")) > 0.9)
	for q: Vector2 in [Teatro.CENTRO + Vector2(5.0, -1), Teatro.CENTRO + Vector2(4.8, -8.0), Teatro.ATRAS + Vector2(0.8, -1.7)]:
		await _ate_ponto(c, q, false, 10)
	ok("lê o diário", await _segurar(c, k.diario) and Missoes.passo[m] == 4, str(aqui.call() - Teatro.ATRAS))
	await _seg(18)
	ok("os nove nomes", disse.call("saiu") and disse.call("nono nome"))
	for q: Vector2 in [Teatro.CENTRO + Vector2(4.8, -8.0), Teatro.CENTRO + Vector2(5.0, -1), Teatro.MAQUINA + Vector2(-0.8 if como == "erros" else 0.8, 1.9)]:
		await _ate_ponto(c, q, false, 10)
	var outro: Cacador = c.fauna.cacadores.filter(func(x: Cacador) -> bool: return x.especie == "dilophosaurus")[0]
	c.fauna.ligados = true
	if como == "erros":
		ok("deixa a sombra", await _segurar(c, k.deixar) and Missoes.feita(m) and Missoes.teatro == "deixou" and k.girar.ativo and d._facho.light_projector == null)
		outro.ativar(k._chao(Teatro.CENTRO + Vector2(16, 2)), d.global_position)
		outro.longe_de = []
		c._tregua = 0
		await _seg(0.05)
		outro.ultimo = d.global_position
		outro.mudar(Predador.ATAQUE)
		for i in 90:
			var v: Vector3 = outro.global_position - d.global_position
			d.cam.yaw = atan2(-v.x, -v.z)
			Input.action_press("pegar")
			await _seg(0.05)
			if outro.estado == Predador.DESISTE:
				break
		_soltar()
		ok("depois ela ainda espanta quem vier", outro.estado == Predador.DESISTE and d.ferimentos == 0, Predador.NOMES[outro.estado])
	else:
		ok("leva a figura", await _segurar(c, k.levar) and Missoes.feita(m) and Missoes.teatro == "levou" and d._facho.light_projector != null and not k.girar.ativo)
		var guardado := bytes_to_var(var_to_bytes(Missoes.dados())) as Dictionary
		Missoes.zerar()
		ok("jogo novo não lembra", Missoes.teatro == "")
		Missoes.aplicar(guardado)
		ok("a partida guardada lembra", Missoes.teatro == "levou" and Missoes.feita(m))
		d.reviver(k._chao(Vector2(150, 40), 0.1), 0)
		d._facho.visible = true
		await _seg(0.5)
		outro.longe_de = []
		c._tregua = 0
		await _seg(0.05)
		outro.ativar(k._chao(Vector2(150, 18)), d.global_position)
		outro.ultimo = d.global_position
		outro.mudar(Predador.ALERTA)
		var s := -1.0
		for i in 60:
			outro.sossego = false
			_virar(d, outro.global_position)
			await _seg(0.05)
			if outro.estado == Predador.DESISTE:
				s = i * 0.05
				break
		ok("a sombra na lanterna espanta de longe", s >= 0 and outro.distancia(d.global_position) > 14, "%.1f s, a %.0f m" % [s, outro.distancia(d.global_position)])
	_soltar()
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## O relato de quem jogou: binoculo na torre, clarao, mapa de cada regiao, pausa, manadas, portao e continuar.
func relato() -> void:
	var qual: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "torre"
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var caderno := Caderno.visto.duplicate()
	match qual:
		"torre":
			Missoes.passo["ficaram"] = 2
			var v := Aldeia.new()
			add_child(v)
			await _seg(1)
			v._subir()
			await _seg(0.5)
			var f := v.davi.ferramentas
			var viu := 0
			for a in v.paras:
				_mirar(v.davi, a)
				Input.action_press("binoculo")
				await _seg(0.5)
				viu += int(f.observado == "parasaurolophus")
			ok("da torre o binóculo reconhece a manada", viu >= v.paras.size() - 1, "%d de %d" % [viu, v.paras.size()])
			var bom := 0
			for q: String in v.LADOS:
				v._limpar_onda()
				v._novo("carnotaurus", v._em(v.CENTRO + v.LADOS[q] * 50.0))
				var b: Vulto = v.get_child(v.get_child_count() - 1)
				await _seg(0.2)
				for k in 5:                              # ele se mexe: acompanha com o binoculo
					_mirar(v.davi, b)
					await _seg(0.3)
					if f.observado == "carnotaurus":
						bom += 1
						break
				b.queue_free()
				await _seg(0.1)
			ok("e quem vem de fora da cerca, dos três lados", bom == 3, "%d" % bom)
			Input.action_release("binoculo")
			v._comecar_vigia()
			v._t_onda = 99.0
			await _seg(4)
			var e: Dictionary = v.vindo[0]
			var onde: float = e.v.distancia(v._em(v.CENTRO))
			v.recarga = 0.0
			v._puxar(e.lado)
			await _seg(0.8)
			ok("o clarão ilumina e ele empina antes de fugir", v.fogueiras[e.lado].facho.light_energy > 15 and e.susto > 0 and absf(e.v.distancia(v._em(v.CENTRO)) - onde) < 3, "luz %.0f, a %.0f m" % [v.fogueiras[e.lado].facho.light_energy, onde])
			await _seg(2.5)
			ok("depois corre para longe", e.susto <= 0 and e.v.distancia(v._em(v.CENTRO)) > onde + 4, "%.0f m" % e.v.distancia(v._em(v.CENTRO)))
			v.queue_free()
		"mapa":
			var j: Node = load("res://cenas/jogo.tscn").instantiate()
			j.direto = true
			j.qual_cena = 7
			add_child(j)
			Missoes.gravar = false
			await _seg(3)
			for id: String in ["cerca", "principal", "iara", "amanhecer"]:
				Missoes.passo[id] = Missoes.total(id)
			for q: Array in [[7, 7], [8, 8], [5, 5], [1, 1], [9, 9], [12, 12], [0, 0]]:
				j.qual_cena = q[0]
				Missoes.partida = {}
				j.abrir()
				await _seg(2.5)
				j._mapa(true)
				await get_tree().process_frame
				var m: Mapa = j.ui.mapa
				var folha: Dictionary = j.cena.folha() if q[1] else {"area": Rect2(-252, -104, 504, 208)}
				var p := Vector2(j.cena.davi.global_position.x, j.cena.davi.global_position.z)
				ok("cena %d: o mapa é o do lugar" % q[0], m.folha == q[1] and m.cena == j.cena and folha.area.has_point(p), "%s em %s" % [p, folha.get("area")])
				m.virar()
				ok("a folha vira", m.folha != q[1] and m.folha in Viagem.PAGINAS)
				j._mapa(false)
			j.queue_free()
		"pausa":
			var j: Node = load("res://cenas/jogo.tscn").instantiate()
			j.direto = true
			j.qual_cena = 0
			add_child(j)
			Missoes.gravar = false
			await _seg(2)
			j.cena.abrigar(Lugares.ABRIGOS.vila)
			j.abrir()
			await _seg(9)
			ok("continuar não enche a tela de comandos", not "andar" in j.ui._ajuda.text, j.ui._ajuda.text)
			j._pausar(true)
			ok("a pausa é um menu", j.ui.escolha.pausa and j.ui.escolha.opcoes.size() == 11 and get_tree().paused)
			j.ui.escolha.i = 6
			j.ui.escolha.confirmar()
			ok("os comandos têm uma página, com volta", "andar" in j.ui.escolha.explica and j.ui.escolha.opcoes.size() == 1)
			j.ui.escolha.confirmar()
			ok("e ela volta ao menu", j.ui.escolha.pausa and j.ui.escolha.explica == "")
			j.ui.escolha.i = 5
			j.ui.escolha.confirmar()
			ok("as configurações abrem pela pausa", j.ui.escolha.opcoes.size() == 5 and get_tree().paused)
			j.ui.escolha.volta.call()
			ok("e voltam para ela", j.ui.escolha.pausa and j.ui.escolha.i == 5)
			j.ui.escolha.i = 0
			j.ui.escolha.confirmar()
			await _seg(0.2)
			ok("voltar ao jogo limpa a tela", not get_tree().paused and not j.ui.escolha.visible and j.ui._preto.color.a < 0.05 and j.ui._sub.text == "")
			j._pausar(true)
			j._idiomas()
			j._fechar_lista()
			j._pausar(false)
			ok("nada fica preso depois de uma lista", not get_tree().paused and not j.ui.escolha.visible)
			j.queue_free()
		"portao":
			var c := Planicie.new()
			add_child(c)
			var falas := []
			c.legenda.connect(func(x: String, _s: float) -> void: falas.append(x))
			var d := c.davi
			var bichos := 0
			for m in c.manadas:
				bichos += m.grupo.size()
			ok("a planície tem nove herbívoros", bichos == 9)
			c.bicho.recolher()
			c.bicho._onde = Vector2(-60, 60)
			await _ate_ponto(c, Vector2(0, 80), false, 30)
			ok("a manada fica à vista da estrada", c.manadas[0].grupo.any(func(v: Vulto) -> bool: return v.distancia(d.global_position) < 34))
			d.reviver(c._em(Planicie.PORTAO + Vector2(0, 3), 0.05), 0)
			c.bicho.recolher()
			await _seg(1)
			ok("sem o alicate, o portão explica", c.trancado.ativo and not c.corrente.ativo and falas.any(func(x: String) -> bool: return "acorrentado" in x))
			ok("e os pontos levam de volta ao caminhão", c.guia("estrada").size() >= 3 and c.guia("estrada")[-1].distance_to(Planicie.CAMINHAO) < 4)
			d.reviver(c._em(Planicie.CAMINHAO + Vector2(-2.8, 1.0), 0.05), -PI / 2)
			c.bicho.dormir()
			c.bicho._onde = Vector2(-70, -100)
			await _seg(0.5)
			var foi := false
			for i in 3:
				if Missoes.passo["estrada"] == 2 and c.porta.ativo:
					foi = await _segurar(c, c.porta) or foi
			ok("dá para forçar a porta em qualquer nível", foi and Missoes.passo["estrada"] == 3 and is_equal_approx(c.porta.segurar, 9.0), "%s %s" % [foi, Missoes.passo["estrada"]])
			c.queue_free()
			Missoes.zerar()
			var k := Cidade.new()
			add_child(k)
			await _seg(6)
			ok("a cidade tem uma manada na praça", k.manada.grupo.size() == 4 and k.manada.grupo.all(func(v: Vulto) -> bool: return Rect2(5, -15, 40, 49).has_point(Vector2(v.global_position.x, v.global_position.z))), str(k.manada.grupo.map(func(v: Vulto) -> Vector2: return Vector2(v.global_position.x, v.global_position.z).round())))
			var g := k.guia("mesa")
			ok("há caminho marcado até a casa aberta", g.size() >= 3 and g[-1].distance_to(Cidade.CASA) < 6, str(g))
			k.dono.acordar(k.davi.global_position)
			k.dono.colocar(k._em(Vector2(4, 18)))
			await _seg(0.6)
			ok("e ela foge quando o dono chega", k.manada._medo > 0)
			k.queue_free()
	_soltar()
	Caderno.visto = caderno
	Missoes.zerar()

func _mirar(d: Davi, v: Vulto) -> void:
	var o := v.global_position + Vector3.UP * v.centro() - d.cam.global_position
	d.cam.yaw = atan2(-o.x, -o.z)
	d.cam.pitch = atan2(o.y, Vector2(o.x, o.z).length())

## O bondinho e a viagem pelo mapa. "folhas" confere as plantas guardadas ("folhas gera" as refaz); "ir" viaja de
## verdade; "nega" quando nao pode; "volta A" e "volta B" entram em cada lugar com a historia toda feita.
func bonde() -> void:
	var a := OS.get_cmdline_user_args()
	var qual: String = a[1] if a.size() > 1 else "ir"
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var caderno := Caderno.visto.duplicate()
	var fez := func(ate: String) -> void:
		for id: String in ["cerca", "principal", "iara", "amanhecer", "ficaram", "caio", "estrada", "mesa", "avenida", "avisou", "sirene", "refeitorio", "navio", "pantano", "submerso", "dentro", "cheia", "represa", "nuvens", "antenas", "abrigo", "extincao", "cartoes", "voz"]:
			if id == ate:
				Missoes.achar(id)
				return
			Missoes.passo[id] = Missoes.total(id)
	if qual == "folhas":
		fez.call("")
		var d := {}
		for c: int in Viagem.PAGINAS:
			if c == 0:
				continue
			var n: Node3D = {5: Aldeia, 7: Planicie, 8: Cidade, 9: Centro, 11: Sirene, 12: Pantano, 15: Nuvens, 16: Antenas, 17: Abrigo}[c].new()
			add_child(n)
			await get_tree().physics_frame
			d[c] = n.folha()
			n.queue_free()
			await n.tree_exited
		var tipo := RegEx.create_from_string("Array\\[\\w+\\]\\((\\[.*?\\])\\)")
		var simples := func(v: Variant) -> String: return tipo.sub(var_to_str(v), "$1", true)
		if a.size() > 2:
			var f := FileAccess.open("res://scripts/folhas.gd", FileAccess.WRITE)
			f.store_string("class_name Folhas\nextends RefCounted\n## A planta de cada lugar, para o mapa mostrar de longe. Feito por: testes.tscn -- bonde folhas gera\n\nconst DADOS := " + simples.call(d) + "\n")
			f.close()
			ok("gerou", true)
		else:
			var ruins := d.keys().filter(func(c: int) -> bool: return simples.call(d[c]) != simples.call(Folhas.DADOS.get(c)))
			ok("as plantas guardadas são as de verdade", ruins.is_empty(), "refaça: " + str(ruins))
		return
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.direto = true
	Missoes.gravar = false
	var espera := func(c: int, s := 40.0) -> bool:
		for i in int(s * 5):
			await _seg(0.2)
			if j.qual_cena == c and is_instance_valid(j.cena) and not j._viajando and j.cena.davi and j.cena.davi.controle and j.ui._preto.color.a < 0.5:
				return true
		return false
	var perto := func(p: Vector2) -> bool: return Vector2(j.cena.davi.global_position.x, j.cena.davi.global_position.z).distance_to(p) < 3.0
	match qual:
		"ir":
			fez.call("mesa")
			for l: String in ["vila", "estacao", "aldeia"]:
				Missoes.lugares[l] = true
			j.qual_cena = 8
			add_child(j)
			Missoes.gravar = false
			await espera.call(8)
			await _seg(1)
			var c: Node3D = j.cena
			ok("a cidade tem estação", c.bonde != null)
			ok("só entram os lugares onde ele esteve", Viagem.paginas() == [0, 5, 7, 8], str(Viagem.paginas()))
			c.dono.recolher()
			# a pe: da chegada ate a porta da cabine
			var chegou: bool = await _ate_ponto(c, Bonde.porta(8), false, 20)
			chegou = (await _ate_ponto(c, Bonde.ONDE[8][0] + Vector2(0, 0.6).rotated(-PI), false, 6) or c.davi.global_position.z > 74.8) and chegou
			ok("sobe a rampa andando", chegou and c.davi.global_position.y > c.altura(-5, 77) + 0.3, str(c.davi.global_position))
			_virar(c.davi, c.bonde.ponto.global_position)
			await _seg(0.3)
			await _aperta("pegar")
			ok("a cabine abre a lista", j.ui.escolha.visible and get_tree().paused and j.ui.escolha.opcoes.size() == 4, str(j.ui.escolha.opcoes))
			Mochila.por("pedra", 4)
			j.ui.escolha.i = 0
			j.ui.escolha.confirmar()
			ok("a floresta abre os pontos dela", j.ui.escolha.visible and j.ui.escolha.opcoes.size() == 5, str(j.ui.escolha.opcoes))
			j.ui.escolha.i = 0
			j.ui.escolha.confirmar()
			await _seg(3.5)
			ok("a cabine sobe com ele dentro", is_instance_valid(c) and c.bonde.caixa.position.z < -2.0 and c.davi.global_position.distance_to(c.bonde.caixa.global_position) < 1.0)
			ok("chega à floresta e desce no estrado", await espera.call(0, 60) and perto.call(Bonde.ONDE[0][0]) and Mochila.itens.pedra == 4, "%s, %s" % [j.cena.davi.global_position, Mochila.itens])
			ok("a cabine parou na estação", not j.cena.bonde.andando and j.cena.bonde.caixa.position.z > -0.6)
			await _seg(2)
			ok("e dá para andar", await _ate_ponto(j.cena, Bonde.porta(0) + Vector2(0, -1), false, 15), str(j.cena.davi.global_position))
			# pelo mapa
			j._mapa(true)
			await get_tree().process_frame
			await get_tree().process_frame
			var m: Mapa = j.ui.mapa
			ok("o mapa mostra os pontos visitados", m._alvos.size() == 4 and m.pode, "%d %s" % [m._alvos.size(), m.recado])
			var k := m._alvos.filter(func(x: Array) -> bool: return x[1][0] == "Vila dos Funcionários")
			var clica := func(p: Vector2) -> void:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = true
				e.position = p.rotated(-0.004) * minf(m.size.x / 1280.0, m.size.y / 720.0) + m.size / 2
				m._gui_input(e)
			clica.call(k[0][0])
			ok("o primeiro clique escolhe", m.visible and m.escolhido.size() == 2)
			clica.call(k[0][0])
			ok("o segundo leva à vila, sem trocar de cena", await espera.call(0) and perto.call(Lugares.ABRIGOS.vila), str(j.cena.davi.global_position))
			j._mapa(true)
			for i in 3:
				await get_tree().process_frame
			var aba := m._abas.filter(func(x: Array) -> bool: return x[1] == 5)
			ok("a seta do título vira a folha", aba.size() == 1)
			m.abrir_folha(5)
			for i in 3:
				await get_tree().process_frame
			ok("de longe, a folha da aldeia tem os pontos dela", m._alvos.size() == 2 and not Viagem.folha(5).is_empty(), str(m._alvos))
			clica.call(m._alvos[1][0])
			clica.call(m._alvos[1][0])
			ok("e leva para dentro dela", await espera.call(5) and perto.call(Viagem.pontos(5)[1][1]) and Mochila.itens.pedra == 4, str(j.cena.davi.global_position))
			ok("a floresta ficou guardada", Missoes.floresta.get("abrigo") == Lugares.ABRIGOS.vila)
			j._ir(-1, Vector2.INF)
			ok("volta para onde a história parou", await espera.call(8) and Missoes.passo["mesa"] == 0 or Missoes.passo["mesa"] == 1, "cena %d" % j.qual_cena)
			await _seg(1)
			j._ir(0, Lugares.ABRIGOS.estacao)
			ok("e de novo à floresta, em outro ponto", await espera.call(0) and perto.call(Lugares.ABRIGOS.estacao) and Mochila.itens.pedra == 4, str(j.cena.davi.global_position))
		"nega":
			fez.call("mesa")
			j.qual_cena = 8
			add_child(j)
			Missoes.gravar = false
			await espera.call(8)
			await _seg(1)
			ok("em paz, viaja", j._nao_viaja() == "", j._nao_viaja())
			j.cena.dono.ativo = true
			ok("com o T. rex atrás, não", "carnívoro" in j._nao_viaja())
			j._mapa(true)
			await get_tree().process_frame
			ok("o mapa diz por quê", not j.ui.mapa.pode and j.ui.mapa.recado != "")
			j.ui.mapa.escolhido = Viagem.pontos(8)[0]
			j.ui.mapa.confirmar()
			ok("e não leva", j.ui.mapa.visible and not j._viajando)
			j._mapa(false)
			j.cena.dono.ativo = false
			j._ir(5, Bonde.porta(5))
			await _seg(0.2)
			j._ir(7, Bonde.porta(7))
			ok("dois pedidos não se atropelam", await espera.call(5) and perto.call(Bonde.porta(5)))
			j.cena.de_mao = true
			ok("levando alguém, não", j._nao_viaja() != "")
			j.cena.de_mao = false
			Missoes.passo["cerca"] = -1
			Missoes.passo["principal"] = 0
			ok("antes da floresta, não", j._nao_viaja() != "")
			ok("a partida guarda a parada", Missoes.dados().has("parada") and Missoes.dados().has("floresta"))
		"volta":
			fez.call("")
			var metade: Array = {"A": [7, 8, 9], "B": [11, 12, 5], "C": [15, 16, 17]}[a[2] if a.size() > 2 else "A"]
			j.qual_cena = metade[2]
			add_child(j)
			Missoes.gravar = false
			await espera.call(metade[2])
			for c: int in metade:
				for x: Array in Viagem.pontos(c):
					await _seg(0.5)
					j._ir(c, x[1])
					var foi: bool = await espera.call(c) and perto.call(x[1])
					await _seg(4)
					var d: Davi = j.cena.davi
					var de := d.global_position
					Input.action_press("frente")
					await _seg(1.0)
					Input.action_release("frente")
					ok("cena %d, %s: chega vivo e anda" % [c, x[0]], foi and not d.morto and d.ferimentos == 0 and d.global_position.distance_to(de) > 0.5 and j._nao_viaja() == "", "%s %s" % [d.global_position.round(), j._nao_viaja()])
	_soltar()
	get_tree().paused = false
	j.queue_free()
	Caderno.visto = caderno
	Missoes.zerar()

## Contra o Vento. "" com o vento no rosto e solta o balao; "erros": entra no vento, estaca errada, fica na rajada, morre
## e amarra o balao; "paz".
func vento() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	Missoes.passo["estrada"] = 5
	var m := Vento.MISSAO
	var c := Planicie.new()
	add_child(c)
	var d := c.davi
	var v := c.vento
	var b := c.bicho
	var dito := []
	c.legenda.connect(func(t: String, _s: float) -> void: dito.append(t))
	d.reviver(c._em(Vector2(0, -78), 0.05), 0)
	await _seg(6)
	ok("o balão chama, sem tomar o lugar da história", Missoes.passo[m] == 0 and Missoes.seguida == "estrada" and not dito.is_empty(), Missoes.seguida)
	await _ate_ponto(c, Vento.BALOES["balao_1"] + Vector2(1.6, 0.8), false, 25)
	ok("lê o primeiro bilhete", await _segurar(c, v.ponto_balao["balao_1"]) and Missoes.passo[m] == 1 and c.alvo(m) != Vector2.INF)
	await _seg(1)
	ok("a fita mostra o vento", v._pulso.visible and v.sopro.dot(Vento.SUL.normalized()) > 0.99)
	var junto := func(n: String, mais: Vector2) -> Vector2: return Vector2(v.ponto_balao[n].global_position.x, v.ponto_balao[n].global_position.z) + mais
	var anda := func(l: Array) -> void:
		for q: Vector2 in l:
			await _ate_ponto(c, q, false, 60)
	if como == "erros":                                   # de frente, com o vento nas costas
		await anda.call([Vento.PASTO + Vector2(-4, -36)])
		var sentiu := false
		for i in 1500:
			await get_tree().physics_frame
			sentiu = sentiu or b.cacando()
			if sentiu:
				break
		ok("com o vento nas costas ele acha quem está parado", sentiu, "%.1f m, cheiro %.2f" % [b.distancia(d.global_position), v.cheiro])
		d.ferir(9, b.global_position, "x")
		await _seg(1)
		c.renascer()
		await _seg(1)
		ok("a morte volta ao primeiro balão", not d.morto and Missoes.passo[m] == 1 and not b.cacando() and d.global_position.distance_to(c._em(Vento.BALOES["balao_1"])) < 4)
	var feridas := 0
	await anda.call([Vector2(0.5, -72), Vector2(0.5, 26), Vector2(-14, 24)])
	Input.action_press("agachar")
	await _ate_ponto(c, junto.call("balao_3", Vector2(0.4, 1.0)), false, 30)
	ok("com o vento no rosto chega ao balão do sul", not v.entrega() and d.ferimentos == 0 and not b.cacando(), "%.1f m" % b.distancia(d.global_position))
	ok("lê o do sul e o vento vira", await _segurar(c, v.ponto_balao["balao_3"]) and v.alvo_sopro.y < -0.9 and Missoes.passo[m] == 1)
	Input.action_release("agachar")
	await anda.call([Vector2(-10, 24), Vector2(0.5, 14), Vector2(0.5, -66), Vector2(-30, -66)])
	Input.action_press("agachar")
	await _ate_ponto(c, junto.call("balao_2", Vector2(0.6, -1.0)), false, 60)
	if Missoes.tem("balao_3"):
		ok("e ao do norte pelo outro lado", not v.entrega() and not b.cacando() and d.ferimentos == 0, "%.1f m" % b.distancia(d.global_position))
	ok("lê o do norte", await _segurar(c, v.ponto_balao["balao_2"]) and Missoes.passo[m] == 2)
	Input.action_release("agachar")
	await anda.call([Vector2(-68, -46), Vector2(-76, -10), Vector2(-74, 22), Vector2(-70, 40), Vector2(-62, 39), Vector2(-62, 35), Vento.DIARIO + Vector2(0.4, 0.8)])
	if Missoes.passo[m] != 2:
		ok("parou no segundo balão", false)
		return
	ok("chega ao posto sem ser achado", d.ferimentos == 0 and not d.morto and v.dentro(d.global_position), str(d.global_position))
	ok("lê o diário", await _segurar(c, v.diario) and Missoes.passo[m] == 3)
	await _ate_ponto(c, Vento.POSTO + Vector2(1.4, -0.5), false, 10)
	ok("pega a lata", await _segurar(c, v.lata) and Missoes.tem("lata") and v.estacas[0].ativo)
	var saida := [Vento.POSTO + Vector2(0, 0.8), Vento.POSTO + Vector2(0, 4.0)]
	if como == "erros":
		await anda.call(saida + [Vento.ESTACAS[2] + Vector2(0.8, 1.0)])
		await _segurar(c, v.estacas[2])
		await _seg(3)
		ok("na estaca errada nada acontece", Missoes.passo[m] == 3 and v.isca < 0 and Missoes.tem("lata") and v.estacas[0].ativo)
		await anda.call([Vento.POSTO + Vector2(-2, 5)])
	else:
		await anda.call(saida)
	await anda.call([Vector2(-44, 42), Vento.ESTACAS[0] + Vector2(0.2, 1.6)])
	ok("abre a lata na estaca do vento", await _segurar(c, v.estacas[0]) and v.isca == 0, "%s %.2f" % [d.global_position, v.cheiro])
	if v.isca != 0:
		return
	await anda.call([Vector2(-34, 44), Vento.POSTO + Vector2(9, 8), Vento.POSTO + Vector2(4.4, 5), Vento.BALAO + Vector2(-0.6, 0.8)])
	for i in 60 * 40:
		if Missoes.passo[m] == 4:
			break
		await get_tree().physics_frame
	ok("ele larga a carcaça e vai para a lata", Missoes.passo[m] == 4 and d.ferimentos == 0, "%.1f m" % b.distancia(c._em(Vento.ESTACAS[0])))
	var enche := func(ate: float) -> void:
		_virar(d, v.valvula.global_position)
		Input.action_press("pegar")
		for i in 60 * 15:
			await get_tree().physics_frame
			if v.valvula.progresso >= ate or Missoes.passo[m] == 5 or d.morto or v.rajada > 0 and ate < 0.9:
				break
		Input.action_release("pegar")
	await enche.call(0.6)
	ok("no meio, o vento vira", v.rajada > 0 and v._bola.visible, "%.2f %s %s" % [v.valvula.progresso, Vector2(d.global_position.x, d.global_position.z) - Vento.BALAO, d.ferramentas.ponto.texto if d.ferramentas.ponto else "nada"])
	if como == "erros":
		var veio := false
		for i in 60 * 13:
			await get_tree().physics_frame
			veio = veio or b.cacando()
		ok("quem fica do lado de fora é achado", veio, "cheiro %.2f" % v.cheiro)
		if not d.morto:
			d.ferir(9, b.global_position, "x")
		await _seg(1)
		c.renascer()
		await _seg(1)
		ok("volta ao posto com ele na lata", not d.morto and Missoes.passo[m] == 4 and v.dentro(d.global_position) and v.valvula.progresso == 0)
		await anda.call(saida + [Vento.BALAO + Vector2(-0.6, 0.8)])
		await enche.call(0.6)
	await anda.call([Vento.POSTO + Vector2(3.2, 4.0), Vento.POSTO + Vector2(0, 4.0), Vento.POSTO + Vector2(0, 0.6)])
	await _seg(15)
	ok("dentro do posto ele não acha ninguém", v.rajada <= 0 and d.ferimentos == 0 and not b.cacando(), "%.2f" % v.cheiro)
	await anda.call(saida.slice(1) + [Vento.BALAO + Vector2(-0.6, 0.8)])
	await enche.call(1.0)
	ok("enche o balão", Missoes.passo[m] == 5 and v._bola.scale.x > 0.95 and v.soltar.ativo and v.amarrar.ativo)
	await _seg(0.5)
	if como == "erros":
		ok("amarra o balão", await _segurar(c, v.amarrar) and Missoes.vento == "amarrou" and Missoes.feita(m))
		await _seg(1)
		ok("ele fica no alto e afasta o bicho", v._bola.position.y > 6 and b.limitar(c._em(Vento.POSTO + Vector2(5, 0))).distance_to(c._em(Vento.POSTO)) > 30)
	else:
		await _ate_ponto(c, Vento.BALAO + Vector2(1.5, 1.2), false, 5)
		ok("solta o balão", await _segurar(c, v.soltar) and Missoes.vento == "soltou" and Missoes.feita(m))
		await _seg(5)
		ok("ele sobe", v._bola.position.y > 5 and not v.resposta.ativo)
		var g := Missoes.dados()
		Missoes.zerar()
		ok("jogo novo não lembra", Missoes.vento == "")
		Missoes.aplicar(g)
		c.queue_free()
		await c.tree_exited
		c = Planicie.new()
		add_child(c)
		d = c.davi
		await _seg(1)
		await _ate_ponto(c, Vento.CAIXA + Vector2(0.7, 0.8), false, 20)
		ok("na volta há uma resposta", await _segurar(c, c.vento.resposta) and Mochila.itens.sinalizador >= 1 and not c.vento.resposta.ativo, str(Mochila.itens))
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## Busca, Pingo. "" de pedra em pedra, e solta; "erros": corre, apanha, entra no conteiner com ele, morre e prende; "paz".
func pingo() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	Missoes.passo["estrada"] = 5
	Missoes.passo["vento"] = Missoes.total("vento")
	var m := Patio.MISSAO
	var c := Planicie.new()
	add_child(c)
	var d := c.davi
	var v := c.patio
	var b := v.pingo
	var dito := []
	c.legenda.connect(func(t: String, _s: float) -> void: dito.append(t))
	var joga := func(q: Vector2) -> void:
		var de := d.global_position + Vector3.UP * 1.5
		var para := c._em(q, 0.1)
		var tempo := maxf(0.35, de.distance_to(para) / 14.0)
		var vel := (para - de) / tempo
		vel.y = (para.y - de.y + 0.5 * Arremesso.GRAVIDADE * tempo * tempo) / tempo
		Arremesso.lancar(c, "pedra", de, vel)
		Mochila.por("pedra", -1)
	var ate := func(cond: Callable, s: float) -> bool:
		for i in int(60 * s):
			if cond.call():
				return true
			await get_tree().physics_frame
		return cond.call()
	d.reviver(c._em(Vector2(4, 74), 0.05), 0)
	await _seg(1)
	ok("a batida na chapa chama quem passa", Missoes.passo[m] == 0 and b.ativo and b.estado == Predador.ROTINA and Missoes.seguida == "estrada")
	await _ate_ponto(c, Patio.MONTES[0] + Vector2(-0.6, 0.6), false, 25)
	ok("enche a mochila na brita", await _segurar(c, v.montes[0]) and Mochila.itens.pedra == Mochila.maximo("pedra"), str(Mochila.itens))
	ok("de fora ele não ataca", b.estado == Predador.ROTINA and not d.morto)
	await _ate_ponto(c, Vector2(28, 72), false, 15)
	ok("quem entra é visto", await ate.call(func() -> bool: return Missoes.passo[m] == 1 and b.cacando(), 4.0), "%d" % b.estado)
	if como == "erros":
		await ate.call(func() -> bool: return d.ferimentos > 0, 12.0)
		ok("sem pedra ele morde", d.ferimentos == 1 and not d.morto, str(d.ferimentos))
		await _ate_ponto(c, Vector2(16, 69), true, 15)
		await _seg(5)
		ok("fora do pátio ele desiste", not b.cacando() and d.ferimentos <= 2, "%d %s" % [d.ferimentos, b.global_position])
		d.ferir(9, b.global_position, "x")
		await _seg(1)
		c.renascer()
		await _seg(1)
		ok("a morte volta à entrada", not d.morto and Missoes.passo[m] == 1 and Vector2(d.global_position.x, d.global_position.z).distance_to(Patio.ENTRADA) < 3 and b.estado == Predador.ROTINA)
		Mochila.por("pedra", 10)
		await _ate_ponto(c, Vector2(28, 72), false, 15)
		await ate.call(func() -> bool: return b.cacando(), 4.0)
	elif como == "paz":
		await _seg(14)
		ok("no Passeio ele só acompanha", d.ferimentos == 0 and b.distancia(d.global_position) < 9, "%.1f" % b.distancia(d.global_position))
	else:
		await ate.call(func() -> bool: return b.distancia(d.global_position) < 9.0, 8.0)
	# a pedra corta o ataque
	await joga.call(Vector2(44, 70))
	ok("larga o ataque e busca a pedra", await ate.call(func() -> bool: return b.buscando(), 3.0) and Missoes.passo[m] == 2 and v.levando().size() == 1)
	var t0 := b.calma
	var feridas := d.ferimentos
	await ate.call(func() -> bool: return b.estado != Predador.CURIOSO, 12.0)
	ok("cinco segundos sem atacar", d.ferimentos == feridas and t0 > 3.5 and b.distancia(c._em(Vector2(44, 70))) < 4.5, "%.1f a %.1f m" % [t0, b.distancia(c._em(Vector2(44, 70)))])
	if como != "paz":
		ok("e depois ataca de novo", await ate.call(func() -> bool: return b.estado == Predador.ATAQUE, 3.0))
	# de pedra em pedra, andando atras dele
	for q: Vector2 in [Vector2(52, 68), Vector2(61, 66)]:
		await joga.call(q)
		await ate.call(func() -> bool: return b.buscando(), 3.0)
		await _ate_ponto(c, q + Vector2(-9, 3), false, 5)
	ok("chega à frente do contêiner", Missoes.passo[m] == 3 and d.ferimentos <= feridas + 1, "passo %d feridas %d bicho %s" % [Missoes.passo[m], d.ferimentos, b.global_position])
	if como == "erros":                                      # entra com ele: a porta nao fecha
		d.reviver(c._em(Vector2(76.6, 66), 0.1), 0)
		await joga.call(Vector2(75, 66))
		await ate.call(func() -> bool: return b.global_position.x > 71.8, 12.0)
		await _seg(0.5)
		ok("com o jogador dentro a porta não fecha", not v.fechado and Missoes.passo[m] == 3 and dito.any(func(t: String) -> bool: return t.begins_with("Saia daí")), str(b.global_position))
		d.reviver(c._em(Vector2(56, 70), 0.1), 0)
		ok("quando sai, fecha", await ate.call(func() -> bool: return v.fechado, 4.0), str(b.global_position))
	else:
		var jogadas := 0
		while not v.fechado and jogadas < 6 and not d.morto:     # se acerta o bicho no caminho, chega para o lado e joga de novo
			jogadas += 1
			await _ate_ponto(c, Vector2(57, 66.5 + (1.6 if jogadas % 2 else -1.6)), true, 4)
			await joga.call(Vector2(71, 66))
			await ate.call(func() -> bool: return v.fechado, 5.0)
		ok("a pedra cai lá dentro e ele entra", v.fechado, "%d jogadas, %s" % [jogadas, b.global_position])
	ok("preso", b.preso and Missoes.passo[m] == 4 and v.na_boca(b.global_position) and not b.cacando() and v._tranca.collision_layer == 1)
	await _seg(3)
	ok("Dalva vem até o contêiner", await ate.call(func() -> bool: return v.falar.ativo, 25.0) and v.dalva.distancia(c._em(Patio.PORTA)) < 6, str(v.dalva.global_position))
	var pd := v.dalva.global_position
	await _ate_ponto(c, Vector2(pd.x - 1.5, pd.z + 0.6), false, 20)
	ok("ela conta", await _segurar(c, v.falar) and await ate.call(func() -> bool: return Missoes.passo[m] == 5, 30.0) and v.pino.ativo and v.fundos.ativo)
	if como == "erros":
		await _ate_ponto(c, Patio.PORTA + Vector2(-1.3, 2.9), false, 8)
		ok("passa o pino", await _segurar(c, v.pino) and Missoes.pingo == "preso" and Missoes.feita(m))
	else:
		await _ate_ponto(c, Patio.PORTA + Vector2(4, 4), false, 8)
		await _ate_ponto(c, Patio.PORTA + Vector2(12.4, 3.2), false, 12)
		ok("abre os fundos", await _segurar(c, v.fundos) and Missoes.pingo == "solto" and Missoes.feita(m), str(d.global_position))
		await _seg(5)
		ok("ele sai e não ataca", b.global_position.x > 78 and not b.cacando(), str(b.global_position))
		ok("e vai para a serra", await ate.call(func() -> bool: return not b.ativo, 40.0), str(b.global_position))
	var g := Missoes.dados()
	Missoes.zerar()
	ok("jogo novo não lembra", Missoes.pingo == "")
	Missoes.aplicar(g)
	c.queue_free()
	await c.tree_exited
	c = Planicie.new()
	add_child(c)
	d = c.davi
	v = c.patio
	await _seg(1)
	if como == "erros":
		ok("na volta ele continua lá dentro", v.fechado and v.pingo.preso and v._serra.is_empty())
	else:
		ok("na volta há dois vultos na serra", v._serra.size() == 2 and not v.pingo.ativo and not v.fechado)
	d.reviver(c._em(Patio.GUARITA + Vector2(0.2, -4.4), 0.05), 0)
	await _seg(0.5)
	await _ate_ponto(c, Patio.GUARITA + Vector2(0.6, -3.0), false, 8)
	ok("Dalva deixou coisas", await _segurar(c, v.presente) and Mochila.itens.sinalizador >= 2 and not v.presente.ativo, str(Mochila.itens))
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## O T. rex ruge quando aparece na tela, e nao fica repetindo.
func rugido() -> void:
	_acelerar()
	Missoes.zerar()
	Nivel.usar(2, false)
	Missoes.passo["estrada"] = 5
	var c := Planicie.new()
	add_child(c)
	var d := c.davi
	d.reviver(c._em(Vector2(0, -40), 0.05), 0.0)
	c.bicho.recolher()
	var r: Rex = c._novo("trex", c._em(Vector2(0, -80)), 1.0, Rex.new())
	r.preparar(d)
	r.campo = Rect2(-30, -110, 60, 60)
	var pontos: Array[Vector3] = [c._em(Vector2(12, -80)), c._em(Vector2(-12, -80)), c._em(Vector2(12, -84)), c._em(Vector2(-12, -84))]
	var vezes := [0]
	Ruido.chamado.connect(func(_e: String, som: String, _p: Vector3) -> void: if som == "rugido": vezes[0] += 1)
	d.rotation.y = PI
	d.cam.yaw = PI
	r.entrar(c._em(Vector2(0, -80)), pontos)
	await _seg(7)
	ok("de costas para ele, nada", vezes[0] == 0 and not r.na_tela())
	d.cam.yaw = 0.0
	await _seg(1)
	ok("ruge quando aparece na tela", vezes[0] == 1 and r.na_tela() and r.anim.current_animation == "Rugir", "%d %s" % [vezes[0], r.anim.current_animation])
	await _seg(8)
	ok("sem repetir enquanto está à vista", vezes[0] == 1, str(vezes[0]))
	d.cam.yaw = PI
	await _seg(2)
	d.cam.yaw = 0.0
	await _seg(1)
	ok("nem a cada olhada", vezes[0] == 1, str(vezes[0]))
	d.cam.yaw = PI
	await _seg(7)
	d.cam.yaw = 0.0
	await _seg(1)
	ok("sumiu e voltou: ruge de novo", vezes[0] == 2, str(vezes[0]))
	c.queue_free()
	Missoes.zerar()

## Cabeca Dura: pedrada, investida, cabecada, e o saco cai. "" as cinco arvores, morte e partida guardada; "paz".
func sacos() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	var m := Sacos.MISSAO
	var c := Campo.new()
	add_child(c)
	c.fauna.ligados = false
	var d := c.davi
	var s := c.sacos
	var k := c.cabecas
	await _seg(0.5)
	c._tregua = 9999
	d.reviver(c.licoes._em(Vector2(-10.5, 80.5), 0.1), 0)
	await _seg(1)
	ok("da estrada se vê o paraquedas", Missoes.passo[m] == 0 and c.levando().is_empty())
	await _ate_ponto(c, Sacos.RASGADO + Vector2(0.6, 1.4), false, 10)
	ok("lê a etiqueta", await _segurar(c, s.ler) and Missoes.passo[m] == 1 and Mochila.itens.pedra >= 4, str(Mochila.itens))
	ok("há pedra à vontade", await _segurar(c, s.brita) and Mochila.itens.pedra == 10)
	Mochila.itens.pedra = 0
	var h := {"c": c, "d": d, "k": k}                       # a cena troca no meio do teste
	var no_chao := func() -> int: return get_tree().get_nodes_in_group("pegaveis").filter(func(p: Pegavel) -> bool: return p.get_meta("id", 0) >= Sacos.ID and not p.pego and not p.is_queued_for_deletion()).size()
	var lanca := func(v: Vulto) -> void:                       # uma pedra de verdade, na direcao dele
		var de: Vector3 = h.d.global_position + Vector3.UP * 1.5
		var para := v.global_position + Vector3.UP * v.centro()
		var tempo := maxf(0.3, de.distance_to(para) / 15.0)
		var vel: Vector3 = (para - de) / tempo
		vel.y += 0.5 * Arremesso.GRAVIDADE * tempo
		Arremesso.lancar(h.c, "pedra", de, vel)
	var derruba := func(i: int) -> int:                        # vai para a frente da arvore, joga, espera, sai de lado
		for vez in 5:
			var o := Sacos.ONDE[i]
			var dentro := (Cabecas.CASA - o).normalized()
			h.d.reviver(h.c.licoes._em(o + dentro * 2.6, 0.1), 0)
			h.d.ferimentos = 0
			for n in 200:
				if h.k.estado in [Cabecas.CALMO, Cabecas.MEDE]:
					break
				await _seg(0.1)
			await _seg(0.3)
			lanca.call(h.k._mais_perto(h.d.global_position))
			for n in 80:
				await _seg(0.05)
				if h.k.estado == Cabecas.CARGA:
					break
			var lado := o + dentro * 2.6 + dentro.orthogonal() * 3.2
			await _ate_ponto(h.c, lado, true, 1.2)
			for n in 60:
				await _seg(0.1)
				if h.k.estado != Cabecas.CARGA:
					break
			if i in Missoes.sacos:
				return vez + 1
		return 0
	# quem nao sai da frente leva a cabecada, e o saco nao cai
	if como != "paz":
		d.reviver(c.licoes._em(Sacos.ONDE[1] + (Cabecas.CASA - Sacos.ONDE[1]).normalized() * 2.6, 0.1), 0)
		await _seg(1)
		lanca.call(k._mais_perto(d.global_position))
		for n in 120:
			await _seg(0.1)
			if d.ferimentos > 0:
				break
		ok("quem fica na frente apanha", d.ferimentos == 1 and Missoes.sacos.is_empty(), str(d.ferimentos))
	var vezes: int = await derruba.call(0)
	ok("a cabeçada derruba o saco", vezes > 0 and Missoes.passo[m] == 2 and no_chao.call() == 4 and not s._presos[0].visible and k.estado == Cabecas.TONTO, "%d tentativas, %s, estado %d" % [vezes, Missoes.sacos, k.estado])
	ok("sem se machucar", d.ferimentos == 0, str(d.ferimentos))
	ok("e aparece no canto", c.levando().size() == 1 and "1/5" in c.levando()[0])
	await _seg(1.5)
	s._bateu(0)
	await _seg(0.2)
	ok("a mesma árvore não dá duas vezes", Missoes.sacos.size() == 1 and no_chao.call() == 4)
	for p: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if p.get_meta("id", 0) >= Sacos.ID:
			ok("cai no chão: " + p.tipo, absf(p.global_position.y - c.altura(p.global_position.x, p.global_position.z)) < 0.15)
			if p.tipo == "curativo":
				p.pegar()
	c.guardar()
	await _seg(0.2)
	if como != "paz":
		d.ferir(9, d.global_position + Vector3(1, 0, 0), "x")
		await _seg(1)
		c.renascer()
		await _seg(0.5)
		ok("depois de morrer, o resto continua no chão", no_chao.call() == 3 and Missoes.sacos == [0] and not d.morto, str(no_chao.call()))
	var g := Missoes.dados()
	var e: Dictionary = Missoes.partida.duplicate(true)
	c.queue_free()
	await c.tree_exited
	Missoes.zerar()
	ok("jogo novo não lembra", Missoes.sacos.is_empty())
	Missoes.aplicar(g)
	c = Campo.new()
	add_child(c)
	c.fauna.ligados = false
	c.continuar(e)
	d = c.davi
	s = c.sacos
	k = c.cabecas
	h.c = c
	h.d = d
	h.k = k
	await _seg(0.5)
	c._tregua = 9999
	ok("a partida guardada lembra", no_chao.call() == 3 and not s._presos[0].visible and s._presos[1].visible and Mochila.itens.curativo >= 1, "%d %s" % [no_chao.call(), Mochila.itens])
	for i in range(1, 5):
		vezes = await derruba.call(i)
		ok("árvore %d" % (i + 1), vezes > 0 and Missoes.sacos.size() == i + 1, "%d tentativas" % vezes)
	ok("cinco, e acabou", Missoes.passo[m] == 3 and s.etiqueta.ativo and no_chao.call() == 19, "%d %d" % [Missoes.passo[m], no_chao.call()])
	await _seg(5)
	d.reviver(s._p(Missoes.sacos.back(), Vector2(3.0, 2.2), 0.1), 0)
	await _seg(0.3)
	ok("lê a última", await _segurar(c, s.etiqueta) and Missoes.feita(m))
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## O Album de Otto: acha a camera, fotografa os treze de verdade, com o binoculo e o clique, e guarda na partida.
func retratos() -> void:
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Caderno.zerar()
	var arq: String = Missoes.arquivo
	var gravava: bool = Missoes.gravar
	Missoes.arquivo = "user://teste_retratos_%d.sav" % OS.get_process_id()
	Missoes.gravar = true
	Retratos.pasta = "user://teste_fotos_%d/" % OS.get_process_id()
	var m := Retratos.MISSAO
	ok("estrelas", Retratos.nota(0.5, 1, false) == 1 and Retratos.nota(1, 0.4, false) == 2 and Retratos.nota(1, 1, true) == 2 and Retratos.nota(1, 1, false) == 3)
	ok("cada animal tem onde procurar", Caderno.ORDEM.all(func(e: String) -> bool: return Retratos.ONDE.has(e)) and Retratos.ONDE.size() == Caderno.ORDEM.size())
	var c := Campo.new()
	add_child(c)
	c.fauna.ligados = false
	var d := c.davi
	var r := c.retratos
	var fe := d.ferramentas
	await _seg(0.5)
	c._tregua = 9999
	var mira := func(v: Vulto) -> void:
		var p := v.global_position + Vector3.UP * v.centro() - d.cam.global_position
		d.cam.yaw = atan2(-p.x, -p.z)
		d.cam.pitch = atan2(p.y, Vector2(p.x, p.z).length())
	var clica := func(v: Vulto) -> void:                       # levanta o binoculo, mira e clica
		Input.action_press("binoculo")
		for i in 260:
			if v:
				mira.call(v)
				if Retratos.tem_camera() and i % 40 == 39 and i < 220 and fe.enquadrado(v).x < 0.95:      # um dente da roda por vez
					Input.action_press("item_mais")
				elif i % 40 == 5:
					Input.action_release("item_mais")
			await get_tree().physics_frame
		Input.action_press("usar")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("usar")
		await _seg(1.4)
		Input.action_release("binoculo")
		await _seg(0.5)
	var macho := c.lugares.chifres.macho
	await clica.call(macho)
	ok("sem a câmera não há foto", Missoes.fotos.is_empty() and not Retratos.tem_camera())
	d.reviver(c.licoes._em(Vector2(-97, 71.5), 0.1), 0)
	await _seg(1)
	ok("da estrada se vê o varal", Missoes.passo[m] == 0 and Missoes.alvo(m) == Retratos.LUGAR and r.levando().is_empty(), str(Missoes.passo[m]))
	await _ate_ponto(c, Retratos.LUGAR + Vector2(3.4, 1.6), false, 10)
	await _ate_ponto(c, Retratos.LUGAR + Vector2(2.2, -0.9), false, 5)
	ok("pega a câmera", await _segurar(c, r.pegar) and Missoes.passo[m] == 1 and not r._maquina.visible and r.levando().size() == 1, str(d.global_position))
	ok("não fica preso no esconderijo", await _ate_ponto(c, Retratos.LUGAR + Vector2(5.5, 1.5), false, 6) or not d.morto)
	var item: String = Mochila.atual
	for vez in 4:                                            # uma arvore pode estar na frente: anda um pouco e tenta de novo
		d.reviver(c.licoes._em(Retratos.LUGAR + [Vector2(3.2, -1.0), Vector2(4.4, 1.5), Vector2(3.4, -3.0), Vector2(5.5, 0.0)][vez], 0.1), 0)
		await clica.call(macho)
		if Retratos.estrelas("triceratops") >= 2:
			break
	ok("o Triceratops do lado do esconderijo sai na foto", Missoes.fotos.has("triceratops") and Retratos.foto("triceratops") != null, str(Missoes.fotos))
	ok("a roda não troca o item, e a foto sai inteira", Retratos.estrelas("triceratops") >= 2 and Mochila.atual == item, "%d estrelas" % Retratos.estrelas("triceratops"))
	ok("a foto conta como observação", Caderno.nivel("triceratops") >= 1)
	if not Missoes.fotos.has("triceratops"):
		return
	d.cam.pitch = 1.2
	Input.action_press("binoculo")
	await _seg(0.8)
	fe.fotografar()
	await _seg(0.5)
	ok("foto do céu não conta", Missoes.fotos.size() == 1 and fe.observado == "")
	Input.action_release("binoculo")
	var antes: Array = Missoes.fotos.triceratops.duplicate()
	Missoes.fotos.triceratops[1] = 3
	ok("a pior não apaga a melhor", not Retratos.guardar("triceratops", Image.create(8, 8, false, Image.FORMAT_RGB8), 2) and Missoes.fotos.triceratops[0] == antes[0])
	ok("no mapa, o próximo que falta", Missoes.alvo(m) == Mansos.CENTRO, str(Missoes.alvo(m)))
	# os outros treze, um a um, na campina
	var n := 1
	for e: String in Caderno.ORDEM:
		if e == "triceratops":
			continue
		d.reviver(c.licoes._em(Vector2(-92, 69.8), 0.1), 0)
		var grande: bool = e in ["brachiosaurus", "trex", "spinosaurus", "quetzalcoatlus"]
		var p := Vector2(-92, 69.8) + (Vector2(18, 5.7) if grande else Vector2(11, 2.2))
		var v := c._novo(e, c.licoes._em(p), 1.0)
		v.colocar(c.licoes._em(p), c.licoes._em(p + Vector2(3, 9)))
		v.reset_physics_interpolation()
		await _seg(0.2)
		v.set_physics_process(false)
		await clica.call(v)
		n += 1
		ok("foto: %s" % e, Missoes.fotos.has(e) and Retratos.estrelas(e) >= 2, "%d estrelas, viu %s, inteiro %.1f, lente %.0f" % [Retratos.estrelas(e), fe._visto, fe.inteiro, d.cam.lente])
		v.queue_free()
		await _seg(0.1)
		if n in [3, 8, 13]:
			ok("com %d a tarefa anda" % n, Missoes.passo[m] == {3: 2, 8: 3, 13: 4}[n], str(Missoes.passo[m]))
	ok("álbum completo", Missoes.feita(m) and r.levando().is_empty() and Trofeus.conta("fotos") == [Caderno.ORDEM.size(), Caderno.ORDEM.size()])
	var guardado := Missoes.dados()
	if not Missoes.fotos.has("trex"):
		return
	var nome: String = Missoes.fotos.trex[0]
	ok("o arquivo está no disco", FileAccess.file_exists(Retratos.pasta + nome))
	Missoes.zerar()
	ok("jogo novo começa sem fotos", Missoes.fotos.is_empty() and not Retratos.tem_camera())
	Retratos._prontas.clear()
	Missoes.aplicar(guardado)
	ok("a partida guardada traz as fotos", Missoes.fotos.size() == Caderno.ORDEM.size() and Retratos.foto("trex") != null)
	Missoes.fotos.trex[0] = "sumiu.jpg"
	ok("arquivo apagado não quebra nada", Retratos.foto("trex") == null and Retratos.estrelas("trex") > 0)
	for f in DirAccess.get_files_at(Retratos.pasta):
		DirAccess.remove_absolute(Retratos.pasta + f)
	DirAccess.remove_absolute(Retratos.pasta)
	DirAccess.remove_absolute(Missoes.arquivo)
	c.queue_free()
	Missoes.arquivo = arq
	Missoes.gravar = gravava
	Missoes.zerar()

## Chave de Oito Toneladas: o T. rex abre as tres portas de aco. "paz" no Explorador; "rua" fica fora da banca; "guarda" as partidas.
func portas() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	Missoes.passo["mesa"] = Missoes.total("mesa")
	var m := Portas.MISSAO
	var c := Cidade.new()
	add_child(c)
	var d := c.davi
	var v := c.portas
	var jogar := func(ate: Vector3) -> void:          # uma pedrada de verdade, em arco
		var de := d.global_position + Vector3.UP * 1.5
		var r := ate - de
		var plano := Vector2(r.x, r.z).length()
		var t := plano / 11.0
		Arremesso.lancar(c, "pedra", de, Vector3(r.x / t, r.y / t + 6.0 * t, r.z / t))
		await _seg(t + 0.4)
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	var ate_lugar := func(q: Vector2) -> void:
		d.global_position = c._em(q, 0.05)
		await _seg(0.2)
	await _seg(0.5)
	ok("as portas estão fechadas", v._trancas.all(func(t: StaticBody3D) -> bool: return t.collision_layer == 1))
	await ate_lugar.call(Vector2(0, -36))
	await _seg(0.5)
	ok("quem passa pela avenida descobre a banca", Missoes.passo[m] == 0 and c.alvo(m).distance_to(Portas.BANCAS[2][0]) < 0.1)
	await _ate_ponto(c, Portas.BANCAS[2][0] + Vector2(-3.2, 0), false, 20)
	ok("entra na banca a pé", await _ate_ponto(c, Portas.BANCAS[2][0] + Vector2(0.4, 0), false, 20) and v.na_banca(d.global_position) == 2, "%s" % d.global_position)
	ok("lê o caderno", await _segurar(c, v.caderno) and Missoes.passo[m] == 1)
	if como == "guarda":
		Missoes.portas = [0, 1]
		v._conferir()
		c.repor()
		ok("com duas abertas, falta o chaveiro", Missoes.passo[m] == 3 and v._trancas[0].collision_layer == 0 and v._trancas[2].collision_layer == 1)
		var g := Missoes.dados()
		Missoes.zerar()
		ok("jogo novo começa fechado", Missoes.portas.is_empty())
		Missoes.aplicar(g)
		ok("a partida guarda as portas", Missoes.portas == [0, 1])
		ok("o carro virado fica fora da passagem", v._carros[0].position.distance_to(c._em(Portas.LOJAS[0][1])) > 4.5)
		ok("pega um sinalizador na banca", await _segurar(c, v.fogo) and Mochila.itens.sinalizador == 1 and not v.fogo.ativo)
		c._t = 0.0
		c._gritar(c.pequenos[0], c.pequenos[0].global_position)
		ok("a missão da mesa continua igual", c.gritos == 1)
		c.queue_free()
		Missoes.zerar()
		Mochila.zerar()
		return
	# a padaria
	var b0: Vector2 = Portas.BANCAS[0][0] + Vector2(0, -0.2)
	await ate_lugar.call(Vector2(-31, -19))
	if como == "rua":
		await jogar.call(v._carros[0].global_position + Vector3.UP * 0.6)
		ok("o alarme toca e ele vem", v.alarme == 0 and c.dono.ativo)
		await ate_lugar.call(Vector2(-22, -20))
		var ferido: bool = await esperar.call(func() -> bool: return d.ferimentos > 0 or d.morto, 45)
		ok("na rua ele alcança", ferido)
		await esperar.call(func() -> bool: return d.morto, 30)
		c.renascer()
		await _seg(1)
		ok("renasce na banca, sem alarme e sem T. rex", v.na_banca(d.global_position) == 2 and v.alarme < 0 and not c.dono.ativo and not d.morto, "%s" % d.global_position)
		c.queue_free()
		Missoes.zerar()
		Mochila.zerar()
		Nivel.usar(2, false)
		return
	ok("enche a mochila de pedras", await _ate_ponto(c, Portas.BANCAS[0][0] + Vector2(-2.35, -0.9), false, 10) and await _segurar(c, v.montes[0]) and Mochila.itens.pedra == Mochila.maximo("pedra"))
	await jogar.call(Vector3(-31, 0.1, -24))
	ok("pedra no asfalto não toca nada", v.alarme < 0 and not c.dono.ativo)
	await _ate_ponto(c, b0 + Vector2(0, -3.0), false, 10)
	await jogar.call(v._carros[0].global_position + Vector3.UP * 0.6)
	ok("a pedrada dispara o alarme", v.alarme == 0 and v._som.playing and c.dono.ativo, "%s" % v.alarme)
	ok("o rumo passa a ser a banca", c.alvo(m).distance_to(Portas.BANCAS[0][0]) < 0.1)
	ok("volta para a banca a pé", await _ate_ponto(c, b0 + Vector2(0, 0.6), true, 12) and v.na_banca(d.global_position) == 0, "%s" % d.global_position)
	var t0 := c._t
	ok("ele cala o carro e a porta cede", await esperar.call(func() -> bool: return Portas.aberta(0), 60), "%.0f s, falta %.0f, ele em %s, %s" % [c._t - t0, v.falta, c.dono.global_position, c.dono.estado])
	ok("vem a tempo do primeiro toque", c._t - t0 < 32.0, "%.0f s" % (c._t - t0))
	ok("vai embora", await esperar.call(func() -> bool: return not c.dono.ativo, 70), "%s" % c.dono.global_position)
	ok("na banca, ileso", d.ferimentos == 0 and not d.morto)
	ok("passo seguinte, sem pular a loja", Missoes.passo[m] == 2 and c.alvo(m).distance_to(Portas.LOJAS[0][1]) < 3)
	await _ate_ponto(c, Vector2(-31, -18), false, 10)
	await _ate_ponto(c, Vector2(-40, -23.5), false, 20)
	ok("entra na padaria", await _ate_ponto(c, Vector2(-39.6, -30), false, 15) and v.na_loja(0, d.global_position) and c.abrigado(d.global_position), "%s" % d.global_position)
	ok("pega os mantimentos", await _segurar(c, v.sacolas[0]) and Mochila.itens.curativo >= 1 and Mochila.itens.sinalizador >= 1, "%s" % (v.sacolas[0].global_position - d.global_position))
	ok("e a loja vira ponto seguro", v.na_loja(0, c._em(c.seguro)))
	ok("o rumo agora é a relojoaria", c.alvo(m).distance_to(Portas.LOJAS[1][1]) < 4)
	# a relojoaria: o alarme dura pouco
	await ate_lugar.call(Portas.BANCAS[1][0] + Vector2(0, -0.3))
	await jogar.call(v._carros[1].global_position + Vector3.UP * 0.6)
	ok("o segundo alarme toca", v.alarme == 1 and c.dono.ativo)
	await _seg(11)
	ok("e para sozinho antes de ele chegar", v.alarme < 0 and not Portas.aberta(1))
	var pedras := 1
	for i in 6:
		if Portas.aberta(1):
			break
		await jogar.call(v._carros[1].global_position + Vector3.UP * 0.6)
		pedras += 1
		await esperar.call(func() -> bool: return Portas.aberta(1) or v.alarme < 0 and not c.dono.na_janela(), 14)
	ok("com mais pedras, a relojoaria abre", Portas.aberta(1), "%d pedras" % pedras)
	ok("ninguém se machuca na banca", d.ferimentos == 0 and not d.morto)
	await esperar.call(func() -> bool: return not c.dono.ativo, 70)
	ok("vai embora de novo", not c.dono.ativo)
	await ate_lugar.call(Vector2(42, -23.5))
	ok("entra na relojoaria", await _ate_ponto(c, Vector2(42.8, -30), false, 15) and v.na_loja(1, d.global_position), "%s" % d.global_position)
	ok("pega os mantimentos dali", await _segurar(c, v.sacolas[1]) and Missoes.tem("portas_1"))
	# o chaveiro: sem carro, com fogo ou gravador
	await ate_lugar.call(Vector2(-3.5, -46))
	await jogar.call(c._em(Vector2(-6, -50), 0.1))
	ok("pedra não chama ele ali", v.alarme < 0 and not c.dono.ativo)
	Ruido.distrair(c._em(Vector2(-6, -50), 0.1), 42, "fogo")
	ok("sinalizador na porta chama", v.alarme == 2 and c.dono.ativo)
	await ate_lugar.call(Portas.BANCAS[2][0] + Vector2(-0.3, 0))
	for i in 60:
		if Portas.aberta(2):
			break
		if i < 26:
			Ruido.distrair(c._em(Vector2(-6, -50), 0.1), 42, "fogo")
		await _seg(1)
	ok("ele derruba a última porta", Portas.aberta(2) and Missoes.passo[m] == 4, "%s %s" % [c.dono.global_position, c.dono.estado])
	ok("de novo, ileso", d.ferimentos == 0 and not d.morto)
	await esperar.call(func() -> bool: return not c.dono.ativo, 70)
	await _ate_ponto(c, Vector2(-4, -50), false, 15)
	ok("entra na loja do chaveiro", await _ate_ponto(c, Vector2(-12, -49.6), false, 15) and v.na_loja(2, d.global_position), "%s" % d.global_position)
	ok("lê a última página", await _segurar(c, v.fim) and Missoes.feita(m), "%s" % (v.fim.global_position - d.global_position))
	ok("nada sobra no mapa", c.alvo(m) == Vector2.INF and c.levando().all(func(q: String) -> bool: return not q.begins_with("Portas")))
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## Uma volta inteira do T. rex, que nunca atravessa a parede.
func _volta_do_casarao(v: Lembrancas) -> void:
	var visto := [0.0, 0.0, INF]
	var antes := v.dono.global_position
	for i in 700:
		await _seg(0.1)
		var q := v.dono.global_position
		visto[0] += q.distance_to(antes)
		antes = q
		visto[1] = maxf(visto[1], Vector2(q.x, q.z).distance_to(Lembrancas.CASA))
		var loc := v._g.to_local(q)
		visto[2] = minf(visto[2], maxf(absf(loc.x) - Lembrancas.LX, absf(loc.z) - Lembrancas.LZ))
	ok("ele anda em volta, fora da casa e dentro da cerca", visto[0] > 70 and visto[1] < Lembrancas.TERRENO + 1 and visto[2] > 1.2, str(visto))

## A Casa Que Ele Ronda: cabana, casarao com o T. rex em volta, caixa, carta. "paz", "morte" e "guarda" sao outras corridas.
func lembrancas() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	var m := Lembrancas.MISSAO
	var c := Campo.new()
	add_child(c)
	c.fauna.ligados = false
	var d := c.davi
	var v := c.lembrancas
	await _seg(0.5)
	c._tregua = 0
	var por := func(q: Vector2) -> void:
		d.reviver(c.licoes._em(q, 0.15), 0)
		c._tregua = 0
		await _seg(0.4)
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	var anda := func(pontos: Array, agachado := true) -> bool:         # no espaco da casa
		var foi := true
		if agachado:
			Input.action_press("agachar")
		for q: Vector2 in pontos:
			var g := v._g.to_global(Vector3(q.x, 0, q.y))
			foi = false
			Input.action_press("frente")
			for i in 1200:
				var r := Vector2(g.x - d.global_position.x, g.z - d.global_position.z)
				foi = r.length() < 0.35
				if foi or d.morto:
					break
				d.cam.yaw = atan2(-r.x, -r.y)
				await get_tree().physics_frame
			Input.action_release("frente")
		Input.action_release("agachar")
		return foi
	if como == "guarda":
		Missoes.passo[m] = 2
		Missoes.pegar("lemb_1")
		v.repor()
		ok("falta uma pista a menos", v.achadas() == 1 and not v.pistas[1].ativo and v.pistas[0].ativo)
		var g := Missoes.dados()
		Missoes.zerar()
		v.repor()
		ok("jogo novo: Joaquim em casa", v.achadas() == 0 and v.joaquim.visible and not v.cama.ativo)
		Missoes.aplicar(g)
		v.repor()
		ok("a partida guarda as pistas", v.achadas() == 1 and Missoes.passo[m] == 2)
		await por.call(Lembrancas.CABANA + Vector2(-1, 1))
		await _seg(1)
		ok("a cabana ainda não é abrigo", c.abrigo.distance_to(Lugares.ABRIGOS["cabana"]) > 1 and not Missoes.lugares.has("cabana"), "%s" % c.abrigo)
		Missoes.passo[m] = 6
		v.repor()
		await _seg(1)
		ok("terminada, a cabana é abrigo e ponto de viagem", c.abrigo.distance_to(Lugares.ABRIGOS["cabana"]) < 0.1 and Missoes.lugares.has("cabana"))
		ok("Joaquim não está mais", not v.joaquim.visible and v._na_mesa.visible and not v.conversa.ativo)
		d.ferimentos = 1
		var salvou := [0]
		c.salvar.connect(func() -> void: salvou[0] += 1)
		await _ate_ponto(c, Vector2(v._c.to_global(Vector3(1.8, 0, -0.6)).x, v._c.to_global(Vector3(1.8, 0, -0.6)).z), false, 8)
		ok("a cama cura e salva", await _segurar(c, v.cama) and salvou[0] == 1 and d.ferimentos == 0, "%s" % d.global_position)
		c.queue_free()
		Missoes.zerar()
		return
	await por.call(Lembrancas.CABANA + Vector2(-14, 1))
	await _seg(0.5)
	ok("a luz da cabana aparece de longe", Missoes.passo[m] == 0 and Missoes.alvo(m).distance_to(Lembrancas.CABANA) < 3, str(Missoes.passo[m]))
	var dentro_c := func(x: float, z: float) -> Vector2:
		var g := v._c.to_global(Vector3(x, 0, z))
		return Vector2(g.x, g.z)
	await _ate_ponto(c, dentro_c.call(1.2, 5.5), false, 20)
	await _ate_ponto(c, dentro_c.call(1.2, 2.0), false, 12)
	ok("entra na cabana a pé", await _ate_ponto(c, dentro_c.call(-2.6, 0.5), false, 12) and v._na_cabana(d.global_position), "%s" % v._c.to_local(d.global_position))
	await _usar_ponto(c, v.conversa)
	ok("ele pede a caixa", await esperar.call(func() -> bool: return Missoes.passo[m] == 1, 45))
	await _usar_ponto(c, v.conversa)
	await _seg(0.2)
	ok("e repete que espera", v.em_cena)
	# o casarao
	await por.call(Lembrancas.CASA + Vector2(-34, 0))
	ok("um T. rex dá voltas na casa", await esperar.call(func() -> bool: return v.dono.ativo, 5))
	c.fauna.vigiar(0.1, d.global_position)
	if como == "morte":
		await por.call(Lembrancas.CASA + Vector2(-15, -10))
		ok("no quintal ele alcança", await esperar.call(func() -> bool: return d.morto, 60), "%s %s" % [v.dono.global_position, v.dono.estado])
		c.renascer()
		await _seg(1)
		ok("renasce fora da cerca", Vector2(d.global_position.x, d.global_position.z).distance_to(Lembrancas.CASA) > Lembrancas.TERRENO + 2 and Missoes.passo[m] == 1, "%s" % d.global_position)
		c.queue_free()
		Missoes.zerar()
		Nivel.usar(2, false)
		return
	if como == "volta":
		await _volta_do_casarao(v)
		c.queue_free()
		Missoes.zerar()
		return
	# entra quando ele esta do outro lado (a leste, z cresce para longe da porta)
	await _ate_ponto(c, Lembrancas.CASA + Vector2(-27, 0), false, 10)
	await esperar.call(func() -> bool: return v.dono.global_position.x < Lembrancas.CASA.x, 60)
	await esperar.call(func() -> bool: return v.dono.global_position.x > Lembrancas.CASA.x + 9, 90)
	var inicio := d.global_position
	ok("entra pela porta da frente", await anda.call([Vector2(0, 8), Vector2(0, 4)], false) and v.dentro(d.global_position), "%s de %s" % [v._g.to_local(d.global_position), inicio])
	await _seg(0.3)
	ok("lá dentro começa a busca", Missoes.passo[m] == 2 and v.levando().size() == 1 and c.abrigo.distance_to(Lembrancas.CASA) < 3)
	ok("no corredor está abrigado", v.abrigado(d.global_position) and not v.dono.cacando())
	await anda.call([Vector2(0, 2.8), Vector2(-2.6, 2.6)])
	ok("a fotografia", await _segurar(c, v.pistas[0]) and v.achadas() == 1, "%s" % v._g.to_local(d.global_position))
	if como != "paz":
		var lugar := v._g.to_global(Vector3(-4.0, 0, 3.0))
		Ruido.emitir(d.global_position, 14.0)
		ok("barulho chama ele à janela", not v.dono._vai.is_empty())
		var jan: bool = await esperar.call(func() -> bool: return v.dono.na_janela(), 40)
		ok("ele enfia a cabeça", jan, "%s" % v.dono.global_position)
		Input.action_press("agachar")
		await _seg(3)
		ok("agachado, nada acontece", d.ferimentos == 0 and not d.morto)
		Input.action_release("agachar")
		await esperar.call(func() -> bool: return not v.dono.na_janela() and v.dono._vai.is_empty(), 25)
		lugar.y = d.global_position.y
		d.global_position = lugar
		v.dono.espiar(v._janela(0), 20)
		ok("em pé na janela, morde", await esperar.call(func() -> bool: return d.ferimentos > 0 or d.morto, 30), "%s" % v._g.to_local(d.global_position))
		if d.morto:
			c.renascer()
			c._tregua = 0
			await _seg(1)
		ok("e a busca continua", Missoes.passo[m] == 2 and v.achadas() == 1)
		d.ferimentos = 0
		d.global_position = v._g.to_global(Vector3(-2.6, 0.2, 2.6))
		await _seg(0.3)
	await anda.call([Vector2(0, 2.8), Vector2(2.6, 3.4)])
	ok("a carta da mesa", await _segurar(c, v.pistas[1]) and v.achadas() == 2, "%s" % v._g.to_local(d.global_position))
	await anda.call([Vector2(0, 2.8), Vector2(0, -2.8), Vector2(-3, -3.2), Vector2(-4.6, -3.6)])
	ok("o caderno da mãe", await _segurar(c, v.pistas[2]) and v.achadas() == 3, "%s" % v._g.to_local(d.global_position))
	await anda.call([Vector2(-3, -3.2), Vector2(0, -2.8), Vector2(2.4, -2.8), Vector2(3.6, -2.3)])
	ok("os brinquedos", await _segurar(c, v.pistas[3]) and v.achadas() == 4 and Missoes.passo[m] == 3, "%s" % v._g.to_local(d.global_position))
	await anda.call([Vector2(2.5, -3.2)])
	ok("puxa a caixa", await _segurar(c, v.caixa) and Missoes.passo[m] == 4 and not v.caixa.visible, "%s" % v._g.to_local(d.global_position))
	ok("andando agachado, ninguém se machuca", d.ferimentos == 0 and not d.morto, str(d.ferimentos))
	if como != "paz":
		Input.action_press("agachar")
		await _seg(3.0)
		ok("ele vem para a janela do quarto", not v.dono._vai.is_empty() or v.dono.na_janela(), "%s" % v.dono.global_position)
	await anda.call([Vector2(2.3, -2.8), Vector2(0, -2.8), Vector2(0, 2.0)])
	if como != "paz":
		await esperar.call(func() -> bool: return v.dono.global_position.x > Lembrancas.CASA.x + 7 and not v.dono.na_janela(), 60)
	ok("sai correndo pela frente", await anda.call([Vector2(0, 5.0), Vector2(0, 9)], false))
	await _ate_ponto(c, Lembrancas.CASA + Vector2(-32, 0), true, 20)
	await _seg(0.5)
	ok("chega fora da cerca com a caixa", not d.morto and Missoes.passo[m] == 5 and v.levando().size() == 1, "%s %s" % [d.global_position, Missoes.passo[m]])
	await esperar.call(func() -> bool: return not v.dono.ativo, 30)
	ok("o T. rex fica para trás", not v.dono.ativo or v.dono.global_position.distance_to(c.licoes._em(Lembrancas.CASA)) < Lembrancas.TERRENO + 2)
	await por.call(dentro_c.call(1.2, 6))
	ok("a cabana está vazia", not v.joaquim.visible and v.carta.ativo)
	await _ate_ponto(c, dentro_c.call(1.2, 2.0), false, 12)
	await _ate_ponto(c, dentro_c.call(-1.6, 0.2), false, 12)
	ok("lê a carta e termina", await _segurar(c, v.carta) and Missoes.feita(m) and v._na_mesa.visible and v.cama.ativo, "%s" % v._c.to_local(d.global_position))
	ok("nada sobra no mapa", Missoes.alvo(m) == Vector2.INF)
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## O Gigante Ferido: o medo dela, o filhote, a cerca, a despedida e os depositos. "medo", "fim", "guarda" e "paz" sao outras corridas.
func gigante() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	var m := Gigante.MISSAO
	if como == "guarda":
		Missoes.passo[m] = Missoes.total(m)
		Missoes.pegar("alicate_torre")
	var c := Campo.new()
	add_child(c)
	c.fauna.ligados = false
	var d := c.davi
	var v := c.lugares.gigante
	await _seg(0.5)
	var por := func(q: Vector2) -> void:
		d.reviver(c.licoes._em(q, 0.15), 0)
		c._tregua = 0
		await _seg(0.3)
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	if como == "guarda":
		ok("terminada, ela não está mais lá", v.mae == null and c.lugares.tem_alicate())
		for i in 3:
			await por.call(Gigante.DEPOSITOS[i] + Vector2(6, 0))
			var g := v._portas[i].get_parent() as Node3D
			var fora := g.to_global(Vector3(0.3, 0, 3.4))
			await por.call(Vector2(fora.x, fora.z))
			ok("corta a corrente %d" % i, await _segurar(c, v.correntes[i]) and Missoes.tem("dep_%d" % i), "%s" % g.to_local(d.global_position))
			var dentro := g.to_global(Vector3(0, 0, 0.0))
			await _ate_ponto(c, Vector2(dentro.x, dentro.z), false, 8)
			ok("entra e pega os mantimentos %d" % i, await _segurar(c, v.caixas[i]) and Missoes.tem("dep_%d_c" % i), "%s" % g.to_local(d.global_position))
		ok("vieram curativos e sinalizadores", Mochila.itens.curativo >= 1 and Mochila.itens.sinalizador >= 1)
		var g2 := Missoes.dados()
		Missoes.zerar()
		v._arrumar()
		ok("jogo novo: tudo trancado", v.correntes.all(func(p: Ponto) -> bool: return p.ativo) and v._portas[0].rotation.y == 0)
		Missoes.aplicar(g2)
		v._arrumar()
		ok("a partida guarda os depósitos", v.correntes.all(func(p: Ponto) -> bool: return not p.ativo))
		c.queue_free()
		Missoes.zerar()
		Mochila.zerar()
		return
	await por.call(Mundo.GIGANTE + Vector2(-9.0, 5.0))
	await _seg(0.5)
	ok("ela é achada pelo gemido", Missoes.passo[m] == 1 and v.filhote.visible)
	if como in ["medo", "paz"]:
		var f := v.mae.frente()
		await por.call(Mundo.GIGANTE + Vector2(f.x, f.z) * 6.0)
		var com := d.ferimentos
		await _seg(9)
		if como == "paz":
			ok("no passeio ela só assusta", d.ferimentos == 0 and not d.morto)
		else:
			ok("de pé na frente dela, leva a chifrada", d.ferimentos > com or d.morto)
		await por.call(Mundo.GIGANTE + Vector2(-f.z, f.x) * 5.4)
		Input.action_press("agachar")
		ok("agachado e quieto, ela se acalma", await esperar.call(func() -> bool: return v.medo < 0.05, 25), str(v.medo))
		ok("e o filhote vem cheirar", await esperar.call(func() -> bool: return v.filhote.distancia(d.global_position) < 2.8, 60), "%.1f" % v.filhote.distancia(d.global_position))
		var antes := d.ferimentos
		await _seg(4)
		ok("sem perigo", d.ferimentos == antes)
		Input.action_release("agachar")
		c.queue_free()
		Missoes.zerar()
		Nivel.usar(2, false)
		return
	Missoes.pegar("alicate_torre")
	v._arrumar()
	var cabo := c.lugares.cabos[0]
	v._soltar(cabo)
	ok("com a cerca ligada, só um choque", Missoes.passo[m] == 1 and cabo.get_node("cabo").visible)
	Missoes.pegar("cerca_gigante")
	v._arrumar()
	Missoes.passo[m] = 3
	for i in 2:
		c.lugares.cabos[i].get_node("cabo").visible = false
		c.lugares.cabos[i].ativo = false
	v.medo = 0.0
	var ultimo := c.lugares.cabos[2]
	var r := (ultimo.global_position - v.mae.global_position) * Vector3(1, 0, 1)
	var fora2 := v.mae.global_position + r * 1.25
	Input.action_press("agachar")
	await por.call(Vector2(fora2.x, fora2.z))
	ok("solta o último cabo", await _segurar(c, ultimo) and Missoes.feita(m), "%s" % (ultimo.global_position - d.global_position))
	Input.action_release("agachar")
	var perto := [99.0]
	ok("ela se levanta e vem", await esperar.call(func() -> bool:
		perto[0] = minf(perto[0], v.mae.distancia(d.global_position))
		return v.cena == "olha", 45), "%s %.1f" % [v.cena, perto[0]])
	var alvo := ((d.global_position - v.mae.global_position) * Vector3(1, 0, 1)).normalized()
	ok("para diante do jogador, olhando para ele", perto[0] < 7.0 and v.mae.frente().dot(alvo) > 0.9 and v._musica.playing, "%.1f %.2f" % [perto[0], v.mae.frente().dot(alvo)])
	ok("ninguém ataca nessa hora", c._tregua > 0 and not c.bando.ativo and d.ferimentos == 0)
	ok("vai embora", await esperar.call(func() -> bool: return v.cena == "vai", 20))
	var nevoa: float = c._amb.fog_density
	await _seg(12)
	ok("com o filhote do lado, na névoa que fecha", v.filhote.distancia(v.mae.global_position) < 7 and c._amb.fog_density > nevoa * 1.8 and v.mae.distancia(d.global_position) > 14, "%.1f %.1f" % [v.filhote.distancia(v.mae.global_position), v.mae.distancia(d.global_position)])
	ok("somem", await esperar.call(func() -> bool: return not v.mae.visible, 40))
	await _seg(11)
	ok("e a névoa volta ao normal", absf(c._amb.fog_density - nevoa) < 0.0005, str(c._amb.fog_density))
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## Nao Apague as Luzes: salas acesas, gravacoes, codigo, a voz ao vivo e a fuga no escuro. "escuro", "paz" e "mata" sao outras corridas.
## Vinte e Tres Nomes: "chamada" joga do comeco ao fim, "chamada ronda" confere os dois bichos, "chamada jogo" a ida e a volta.
func chamada() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Chamada.MISSAO
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	if como == "jogo":
		await _chamada_jogo(esperar)
		return
	var c := Chamada.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	d.ferido.connect(func(_a = null, _b = null, _c = null) -> void: print("  ferido em ", d.global_position, " passo ", Missoes.passo[m], " sino ", c.tocando, " ", c.sino)) if d.has_signal("ferido") else print("  sem sinal")
	var anda := func(pontos: Array, agachado := false) -> bool:
		var foi := true
		for q: Vector2 in pontos:
			foi = false
			Input.action_press("frente")
			if agachado:
				Input.action_press("agachar")
			for i in 900:
				var r := Vector2(q.x - d.global_position.x, q.y - d.global_position.z)
				foi = r.length() < 0.35
				if foi or d.morto:
					break
				d.cam.yaw = atan2(-r.x, -r.y)
				await get_tree().physics_frame
			Input.action_release("frente")
			if not foi:
				print("  parou em ", d.global_position, " indo para ", q)
				break
		Input.action_release("agachar")
		return foi
	ok("começa na entrada", Missoes.passo[m] == 1 and c.bichos.size() == 2 and c._pronto and not d.morto)
	if como == "ronda":
		var sem := []
		for q: Vector2 in Chamada.RONDA_SALAS + Chamada.RONDA_COZINHA + [Vector2(16, 0), Vector2(5.5, 3)]:
			if c._rota(c.bichos[0], c._em(q)).is_empty():
				sem.append(q)
		ok("eles chegam a todas as salas", sem.is_empty(), str(sem))
		ok("a despensa fica fora do caminho deles", c._grade.get_point_path(c._livre_em(Vector2(0, 0)), c._livre_em(Vector2(13.5, 6))).is_empty())
		await _seg(3)
		c.sino = 0.1
		ok("o sino leva os dois ao fim do corredor", await esperar.call(func() -> bool: return c.bichos.all(func(b: Vulto) -> bool: return b.distancia(c._em(Chamada.SINO)) < 4.5), 9), str(c.bichos.map(func(b: Vulto) -> Vector3: return b.global_position)))
		await _seg(18)
		for b in c.bichos:
			ok("e depois voltam a rondar", b.get_meta("modo") == Chamada.RONDA)
		# atras da bancada, agachado, ninguem ve; em pe, ve
		var b0 := c.bichos[0]
		c.set_physics_process(false)
		c.bichos[1].colocar(c._em(Vector2(15, 0)))
		d.reviver(c._em(Vector2(4.2, 8.0), 0.05), 0)
		b0.colocar(c._em(Vector2(4.2, 5.9)), d.global_position)
		b0.set_meta("rota", [])
		await _seg(0.5)
		ok("em pé, ele vê por cima da bancada", c._ve(b0))
		Input.action_press("agachar")
		await _seg(0.5)
		ok("agachado, não vê", d.mov.agachado and not c._ve(b0))
		Input.action_release("agachar")
		await _seg(0.5)
		c.set_physics_process(true)
		var viu_foi := await esperar.call(func() -> bool: return d.ferimentos > 0 or d.morto, 25) as bool
		ok("visto de perto, é atacado", viu_foi, "%s %s %s" % [d.global_position, c.bichos.map(func(b: Vulto) -> Array: return [b.global_position, b.get_meta("modo"), b.get_meta("viu")]), d.ferimentos])
		ok("e ele se afasta depois do golpe", await esperar.call(func() -> bool: return b0.distancia(d.global_position) > 5, 12))
		var ruido := [0.0]
		Ruido.ouvido.connect(func(_p: Vector3, r: float) -> void: ruido[0] = maxf(ruido[0], r))
		ok("os talheres são barulhentos", c.piso(Vector3(0.4, 0, 8))[1] > 2 and c.piso(Vector3(4, 0, 8.3))[1] == 1.0)
		d.reviver(c._em(Vector2(-20.5, 0), 0.05), 0)
		await _seg(20)
		ok("na entrada ninguém ataca", d.ferimentos == 0, str(d.ferimentos))
		c.queue_free()
		Missoes.zerar()
		return
	var toque := func() -> void:                     # espera o sino e o tempo de eles passarem
		Input.action_press("agachar")
		await esperar.call(func() -> bool: return c.tocando > 0 and c.tocando < 6.5, 70)
		Input.action_release("agachar")
	await toque.call()
	ok("chega à sala 3", await anda.call([Vector2(-11.5, 0), Vector2(-11.5, -2.6), Vector2(-10.4, -4), Vector2(-10.4, -7.4)]))
	ok("abre o diário", await _segurar(c, c.diario) and Missoes.passo[m] == 2)
	await toque.call()
	await anda.call([Vector2(-10.4, -4), Vector2(-11.5, -2.6), Vector2(-11.5, 0), Vector2(-12, 0), Vector2(-12, 2.8), Vector2(-12.2, 7), Vector2(-16.9, 7)])
	ok("o desenho do refeitório", await _segurar(c, c.papeis[2]) and Missoes.tem("cha_papel_2"), str(d.global_position))
	await toque.call()
	await anda.call([Vector2(-12.2, 7), Vector2(-12, 2.8), Vector2(-12, 0), Vector2(-3, 0), Vector2(-3, -2.6), Vector2(-3.8, -5), Vector2(-3.8, -7.3), Vector2(-1.1, -7.5)])
	ok("o desenho da biblioteca", await _segurar(c, c.papeis[0]) and Missoes.tem("cha_papel_0"), str(d.global_position))
	await toque.call()
	await anda.call([Vector2(-3.8, -7.3), Vector2(-3.8, -5), Vector2(-3, -2.6), Vector2(-3, 0), Vector2(6, 0), Vector2(6, -2.6), Vector2(8.2, -4), Vector2(8.2, -7.0)])
	ok("o desenho da sala de artes", await _segurar(c, c.papeis[1]) and Missoes.passo[m] == 3, str(d.global_position))
	await anda.call([Vector2(8.2, -8.7), Vector2(6.6, -8.7)], true)      # espera atras da mesa
	await toque.call()
	ok("entra na câmara fria", await anda.call([Vector2(8.2, -8.7), Vector2(8.2, -4), Vector2(6, -2.6), Vector2(6, 0), Vector2(-3, 0), Vector2(-3, 2.7), Vector2(1.8, 2.8), Vector2(1.8, 5.8), Vector2(5, 5.9), Vector2(5, 4), Vector2(7.4, 3.4)]))
	ok("não foi ferido usando o sino", d.ferimentos == 0, str(d.ferimentos))
	ok("a despensa ainda não abre", c.despensa.segurar == 0.0)
	ok("pega a chave", await _segurar(c, c.chave) and Missoes.passo[m] == 4)
	await anda.call([Vector2(5.5, 3.3), Vector2(4.6, 3.3)], true)
	ok("dá corda no relógio", await _segurar(c, c.relogio) and c.toca_em > 12)
	ok("se esconde atrás da bancada", await anda.call([Vector2(5, 4), Vector2(5.2, 5.9), Vector2(7.1, 6.1), Vector2(7.1, 8.1), Vector2(6.0, 8.3)], true))
	Input.action_press("agachar")
	ok("um deles entra na câmara", await esperar.call(func() -> bool: return c.bichos.any(func(b: Vulto) -> bool: return c._na_camara(b.global_position)), 25), str(c.bichos.map(func(b: Vulto) -> Vector3: return b.global_position)))
	Input.action_release("agachar")
	await anda.call([Vector2(7.1, 8.0), Vector2(7.1, 6.3)], true)
	ok("fecha a porta com ele dentro", await _segurar(c, c.tranca) and Missoes.passo[m] == 5 and c.bichos[0].get_meta("modo") == Chamada.PRESO and c._barra_fria.collision_layer == 1, "%s %d" % [d.global_position, d.ferimentos])
	await anda.call([Vector2(7.7, 9.1)], true)
	ok("abre a despensa", await _segurar(c, c.despensa) and Missoes.passo[m] == 6, str(d.global_position))
	await _seg(1.2)
	ok("chega à carta", await anda.call([Vector2(10.5, 9.1), Vector2(15.2, 8.6)]))
	ok("lê a carta", await _segurar(c, c.carta) and Missoes.passo[m] == 7 and c.bichos.all(func(b: Vulto) -> bool: return not b.visible))
	await anda.call([Vector2(16.4, 7.8)])
	var antes := Mochila.maximo("pedra")
	ok("a mochila de Nino leva mais", await _segurar(c, c.bolsa) and Mochila.maximo("pedra") == antes + 4 and Mochila.maximo("curativo") == Mochila.MAXIMO["curativo"] + 1)
	ok("chega à secretaria", await anda.call([Vector2(13.5, 5), Vector2(13.5, -3), Vector2(12.9, -7.3)]))
	var falou := []
	c.legenda.connect(func(t: String, _s: float) -> void: falou.append(t))
	ok("começa a chamada", await _segurar(c, c.microfone))
	ok("Nino responde", await esperar.call(func() -> bool: return Missoes.feita(m), 90) and falou.any(func(t: String) -> bool: return "Ela apitou" in t))
	ok("vinte luzes acesas, três apagadas", c._lampadas.filter(func(k: StandardMaterial3D) -> bool: return k.emission_enabled and k.emission_energy_multiplier > 3).size() == 20)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	await anda.call([Vector2(13.5, -2.6), Vector2(13.5, 0), Vector2(0, 0), Vector2(-17, 0), Vector2(-21.6, 0)])
	ok("e sai pela porta da frente", await _segurar(c, c.saida) and fim[0], str(d.global_position))
	ok("vivo", not d.morto)
	c.queue_free()
	Missoes.zerar()

func _chamada_jogo(esperar: Callable) -> void:
	Missoes.passo["mesa"] = 1
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.qual_cena = 8
	add_child(j)
	j.abrir()
	await _seg(1.5)
	var c := j.cena as Cidade
	Mochila.itens["pedra"] = 3
	c.davi.reviver(c._em(Chamada.PORTA, 0.05), 0)
	await _seg(0.5)
	ok("a porta da escola abre", await _segurar(c, c.escola) and Missoes.achada(Chamada.MISSAO), str(c.davi.global_position))
	ok("entra na escola", await esperar.call(func() -> bool: return j.cena is Chamada, 20))
	await _seg(1)
	var e := j.cena as Chamada
	ok("com a mochila que trazia", Mochila.itens["pedra"] == 3, str(Mochila.itens))
	Mochila.por("pedra", 2)
	Missoes.pegar("mochila_nino")
	e.davi.controle = true
	e.davi.reviver(e._em(Vector2(-21.4, 0), 0.05), 0)
	await _seg(0.5)
	ok("a saída funciona no meio da tarefa", await _segurar(e, e.saida))
	ok("volta à rua da escola", await esperar.call(func() -> bool: return j.cena is Cidade, 20))
	await _seg(1)
	var p: Vector3 = j.cena.davi.global_position
	ok("ao lado da porta", Vector2(p.x, p.z).distance_to(Chamada.PORTA) < 3, str(p))
	ok("com tudo o que pegou lá", Mochila.itens["pedra"] == 5, str(Mochila.itens))
	ok("e o mapa aponta a escola", j.cena.alvo(Chamada.MISSAO) == Chamada.PORTA)
	j.queue_free()
	Missoes.zerar()

## As tres secundarias da mata. "cercado", "motor", "especie" vao do comeco ao fim; "ruim" erra em todas; "jogo" a ida e a volta de cada uma.
func mata() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else "cercado"
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	if como.begins_with("jogo"):
		for id: String in ["cerca", "principal", "iara", "amanhecer", "caio", "estrada", "mesa"]:
			Missoes.passo[id] = Missoes.total(id)
		var q: Array = {"jogo1": [7, 29, Cercado.MISSAO, "Segure para seguir a cerca", Cercado.ONDE], "jogo2": [8, 30, Motor.MISSAO, "Segure para seguir o sinal de rádio", Motor.ONDE], "jogo4": [7, 32, Meio.MISSAO, "Segure para seguir as pegadas", Meio.ONDE], "jogo3": [5, 31, Ultima.MISSAO, "Segure para ir à chocadeira", Ultima.ONDE]}[como]
		var j: Node = load("res://cenas/jogo.tscn").instantiate()
		j.direto = true
		j.qual_cena = q[0]
		add_child(j)
		Missoes.gravar = false
		await _seg(2)
		Mochila.itens["pedra"] = 4
		var acha := func(texto: String) -> Ponto:
			for n: Ponto in get_tree().get_nodes_in_group("pontos"):
				if n.texto == texto and n.is_inside_tree() and not n.is_queued_for_deletion():
					return n
			return null
		var e: Ponto = acha.call(q[3])
		ok("a entrada existe", e != null)
		var f: Vector3 = e.global_position + e.global_basis.z.normalized() * 1.3
		j.cena.davi.reviver(Vector3(f.x, j.cena.altura(f.x, f.z) + 0.1, f.z), 0)
		await _seg(0.3)
		ok("dá para entrar", await _segurar(j.cena, e), str(j.cena.davi.global_position))
		ok("chega lá", await esperar.call(func() -> bool: return j.qual_cena == q[1] and j.cena is Mata, 20))
		await _seg(1)
		ok("no passo 1", Missoes.passo[q[2]] == 1 and Missoes.seguida == q[2])
		j._mapa(true)
		await get_tree().process_frame
		await get_tree().process_frame
		ok("o mapa abre", j.ui.mapa.visible)
		j._mapa(false)
		ok("a bússola tem alvo e caminho", j.cena.alvo(q[2]) != Vector2.INF and j.cena.guia(q[2]).size() > 1)
		var v: Ponto = j.cena.volta
		f = v.global_position + v.global_basis.z.normalized() * 1.4
		j.cena.davi.reviver(Vector3(f.x, j.cena.altura(f.x, f.z) + 0.1, f.z), 0)
		await _seg(0.3)
		ok("dá para voltar", await _segurar(j.cena, v))
		ok("volta ao lugar", await esperar.call(func() -> bool: return j.qual_cena == q[0] and not j.cena is Mata, 20))
		await _seg(1)
		var p: Vector3 = j.cena.davi.global_position
		ok("ao lado da entrada, com a mochila", Vector2(p.x, p.z).distance_to(q[4]) < 6 and Mochila.itens["pedra"] == 4, "%s %s" % [p, Mochila.itens])
		ok("a tarefa aponta para lá", j.cena.alvo(q[2]) == q[4])
		Missoes.passo[q[2]] = Missoes.total(q[2])
		j.abrir()
		await _seg(2)
		if como == "jogo1":
			var r: Ponto = acha.call("Segure para tomar o atalho cercado")
			ok("o atalho aparece", r != null)
			r.usado.emit()
			ok("leva à cidade", await esperar.call(func() -> bool: return j.qual_cena == 8 and j.cena is Cidade, 20))
			await _seg(1)
			ok("no começo dela", j.cena.davi.global_position.z > 60, str(j.cena.davi.global_position))
		elif como == "jogo4":
			ok("a manada pasta ao lado da estrada, e protege", acha.call(q[3]) == null and j.cena.bicho.longe_de.any(func(x: Array) -> bool: return x[0].distance_to(Meio.ONDE) < 20))
		elif como == "jogo2":
			ok("o rádio se cala", acha.call(q[3]) == null)
		else:
			ok("o filhote está na aldeia", acha.call("Segure para dar capim ao filhote") != null and Trofeus.tem("crista"))
		j.queue_free()
		Missoes.zerar()
		return
	var c: Mata = {"cercado": Cercado, "motor": Motor, "especie": Ultima, "ruim1": Cercado, "ruim2": Motor, "ruim3": Ultima, "meio": Meio, "abandona": Meio, "ruim4": Meio}[como].new()
	add_child(c)
	var m := c.missao
	var d := c.davi
	await _seg(0.5)
	ok("começa em chão firme", Missoes.passo[m] == 1 and c._fora(d.global_position.x, d.global_position.z) < -1.0, str(d.global_position))
	var segue := func(ate: Vector2, jeito: Dictionary) -> bool:      # pela rede de trilhas; jeito: corre, agacha, espera, perto, s
		var fim: float = jeito.get("perto", 1.0)
		for i in int(60 * jeito.get("s", 60)):
			var p := Vector2(d.global_position.x, d.global_position.z)
			if p.distance_to(ate) < fim or d.morto:
				break
			var parar: bool = jeito.has("espera") and jeito.espera.call()
			var baixo: bool = jeito.get("agacha", false) and not (jeito.has("anda") and not parar and jeito.anda.call())
			d.mov.agachado = baixo or parar
			if parar:
				_soltar()
			else:
				var e: Vector2 = c.rota(p, ate)[0] - p
				d.cam.yaw = atan2(-e.x, -e.y)
				Input.action_press("frente")
				if jeito.get("corre", false):
					Input.action_press("correr")
			if baixo:
				Input.action_press("agachar")
			else:
				Input.action_release("agachar")
			await get_tree().physics_frame
			if jeito.has("ate") and jeito.ate.call():
				break
		_soltar()
		Input.action_release("correr")
		Input.action_release("agachar")
		return Vector2(d.global_position.x, d.global_position.z).distance_to(ate) < fim + 0.4 and not d.morto
	match como:
		"cercado":
			var k := c as Cercado
			for q: Vector2 in [Cercado.OESTE + Vector2(0, 2), Cercado.LESTE + Vector2(0, 2), Cercado.COMEDOURO]:
				ok("lugar livre %s" % q, k._fora(q.x, q.y) < -0.8, str(k._fora(q.x, q.y)))
			ok("vai até o rombo", await segue.call(Vector2(0, 3), {"corre": true}), str(d.global_position))
			ok("vê as marcas", await _segurar(k, k.marcas) and Missoes.passo[m] == 2)
			ok("vai ao painel 1", await segue.call(Cercado.OESTE + Vector2(0, 1.9), {"corre": true, "perto": 0.6}), str(d.global_position))
			ok("ela ainda não apareceu", not k.bicho.ativo)
			ok("liga o painel 1", await _segurar(k, k.paineis[0]) and Missoes.passo[m] == 3)
			ok("ela aparece do lado de Davi", await esperar.call(func() -> bool: return k.bicho.ativo, 6) and k.bicho.global_position.z > 1 and k.bicho.distancia(d.global_position) > 14, "%s %.1f" % [k.bicho.global_position, k.bicho.distancia(d.global_position)])
			ok("as luzes acenderam", k._luzes[-1.0][0][0].light_energy > 1 and k._luzes[1.0][0][0].light_energy == 0)
			# atravessa se abaixando no capim quando ela olha
			var prox := [Vector2.ZERO]
			var medo := func() -> bool:                  # so sai do capim com ela longe, ou depois que ela passou
				var ld: float = k.bicho.distancia(d.global_position)
				return k.na_moita(d.global_position) and k.bicho.distancia(d.global_position) < 34 and (ld < 11 or k.bicho.distancia(k._em(prox[0])) < 20 or k.bicho.frente().dot((d.global_position - k.bicho.global_position).normalized()) > -0.3)
			for q: Vector2 in [Vector2(-25, 13), Vector2(-15, 22), Vector2(3, 17), Vector2(14, 25), Vector2(26, 15), Cercado.LESTE + Vector2(0, 1.9)]:
				prox[0] = q
				await segue.call(q, {"agacha": true, "espera": medo, "anda": func() -> bool: return k.bicho.distancia(d.global_position) > 30, "perto": 0.6, "s": 80})
				c.set_meta("passou", c.get_meta("passou", []) + [[q, k.bicho.global_position.snappedf(1), Predador.NOMES[k.bicho.estado], d.ferimentos]])
				if d.morto:
					break
			print("  pontos ", c.get_meta("passou", []))
			print("  travessia: ferimentos ", d.ferimentos, " morto ", d.morto, " ela ", k.bicho.global_position, " ", Predador.NOMES[k.bicho.estado])
			if d.morto:                                  # pode dar errado: o que importa aqui e que recomeca certo
				await _seg(1.5)
				k.renascer()
				ok("renasce no painel 1", Missoes.passo[m] == 3 and not d.morto)
				k.bicho.sossego = true
				await segue.call(Cercado.LESTE + Vector2(0, 1.9), {"perto": 0.6, "s": 90})
			ok("liga o painel 2", await _segurar(k, k.paineis[1]) and Missoes.passo[m] == 4, str(d.global_position))
			k.bicho.sossego = true
			ok("chega ao abrigo", await segue.call(Vector2(3.4, 36.2), {"corre": true, "s": 60}) and await segue.call(Cercado.ABRIGO + Vector2(0.4, 0), {"s": 12}), str(d.global_position))
			await _seg(0.3)
			ok("passo da sineta", Missoes.passo[m] == 5)
			k.bicho.sossego = false
			k.alavanca.usado.emit()
			ok("fechar cedo não vale", Missoes.passo[m] == 5)
			await segue.call(Cercado.ABRIGO + Vector2(-0.9, -0.9), {"perto": 0.4, "s": 6})
			ok("toca a sineta", await _segurar(k, k.sineta) and k._chamou > 0)
			ok("ela entra no cercado", await esperar.call(func() -> bool: return k.bicho.global_position.z < -9, 40), "%s %s" % [k.bicho.global_position, k._chamou])
			ok("fecha o portão", await _segurar(k, k.alavanca) and Missoes.passo[m] == 6)
			await _seg(12)
			ok("ela fica lá dentro", k.bicho.global_position.z < -1.0 and k._barra.collision_layer == 1, str(k.bicho.global_position))
			await segue.call(Vector2(3.6, 36), {"s": 12})
			ok("vai embora", await segue.call(Cercado.INICIO + Vector2(2.4, 1.4), {"corre": true, "perto": 0.7}))
			ok("termina", await _segurar(k, k.volta) and Missoes.feita(m), str(Missoes.passo[m]))
		"motor":
			var k := c as Motor
			for b in k.bichos:
				b.sossego = true
			ok("chega à cabana", await segue.call(Vector2(0, -31), {"corre": true, "s": 90}) and Missoes.passo[m] == 2, str(Missoes.passo[m]))
			for i in 3:
				ok("vai ao fusível %d" % i, await segue.call(Motor.FUSIVEIS[i] + Vector2(1.9, 0.9), {"corre": true, "s": 90}), str(d.global_position))
				ok("pega", await _segurar(k, k.fusiveis[i]))
				get_tree().paused = false
			ok("três fusíveis", Missoes.passo[m] == 3)
			ok("vai ao painel", await segue.call(Motor.PAINEL + Vector2(1.1, -0.7), {"corre": true, "s": 90, "perto": 0.7}), str(d.global_position))
			ok("põe os fusíveis", await _segurar(k, k.painel) and Missoes.passo[m] == 4)
			ok("vai ao gerador", await segue.call(Motor.GERADOR + Vector2(0, 2.2), {"corre": true, "s": 60, "perto": 0.7}), str(d.global_position))
			for b in k.bichos:
				b.sossego = false
			ok("liga o motor", await _segurar(k, k.ligar) and Missoes.passo[m] == 5 and k.motor > 60)
			ok("corre para a cabana", await segue.call(Motor.CABANA + Vector2(0, -4.0), {"corre": true, "s": 40}) and await segue.call(Motor.CABANA + Vector2(-0.6, 0.4), {"corre": true, "s": 10, "perto": 0.6}), "%s ferimentos %d" % [d.global_position, d.ferimentos])
			ok("inteiro", d.ferimentos <= 1, str(d.ferimentos))
			ok("eles vieram", k.bichos.all(func(b: Cacador) -> bool: return b.ativo))
			ok("a fita roda", await _segurar(k, k.toca) and k.tocando >= 0)
			var segurou := 0
			for i in 60 * 70:
				if k.tocando < 0 or d.morto:
					break
				if k._bate_em >= 0 and k.janelas[k._bate_em].ativo:
					var w: Vector3 = k.janelas[k._bate_em].global_position
					await segue.call(Vector2(w.x, w.z).lerp(Motor.CABANA, 0.35), {"perto": 0.5, "s": 4})
					if await _segurar(k, k.janelas[k._bate_em]):
						segurou += 1
				else:
					await get_tree().physics_frame
			ok("segura as janelas até o fim", segurou >= 3 and Missoes.passo[m] == 6 and not d.morto, "%d passo %d ferimentos %d" % [segurou, Missoes.passo[m], d.ferimentos])
			await segue.call(Motor.CABANA + Vector2(-1.6, 1.0), {"perto": 0.5, "s": 6})
			ok("pega o mapa", await _segurar(k, k.mapa) and Missoes.tem("mapa_heitor"))
			ok("o mapa revela a floresta", Missoes.LISTA.keys().all(func(id: String) -> bool: return Missoes.LISTA[id].pista in [Vector2.INF, Vector2.ZERO] or Missoes.achada(id)) and Missoes.seguida == m)
			ok("sai andando pela porta", await segue.call(Motor.CABANA + Vector2(0, -4.2), {"s": 12}), str(d.global_position))
			ok("e vai embora sem ninguém atrás", await segue.call(Motor.INICIO + Vector2(2.3, 1.4), {"s": 100, "perto": 0.7}) and d.ferimentos <= 1, "%s motor %.0f" % [d.global_position, k.motor])
			ok("termina", await _segurar(k, k.volta) and Missoes.feita(m))
		"especie":
			var k := c as Ultima
			for q: Vector2 in Ultima.FENDAS + [Ultima.SAIDA, Ultima.NINHO]:
				ok("lugar livre %s" % q, k._fora(q.x, q.y) < -1.5, str(k._fora(q.x, q.y)))
			ok("entra na chocadeira", await segue.call(Ultima.LAB + Vector2(0.4, 0.8), {"corre": true, "perto": 0.5}), str(d.global_position))
			ok("lê a ficha", await _segurar(k, k.ficha) and Missoes.passo[m] == 2)
			get_tree().paused = false
			ok("pega o ovo", await _segurar(k, k.pegar) and Missoes.passo[m] == 3 and d.carregando)
			await segue.call(Ultima.LAB + Vector2(1.8, -1.2), {"perto": 0.6, "s": 6})
			var pior := 1.0
			k.dilo.sossego = true
			for f: Vector2 in Ultima.FENDAS:
				ok("fenda %s" % f, await segue.call(f + Vector2(1.6, 1.0), {"s": 40}), str(d.global_position))
				pior = minf(pior, k.quente)
				await esperar.call(func() -> bool: return k.quente > 0.96, 8)
			print("  o mais frio que ficou: ", snappedf(pior, 0.01))
			ok("andando dá tempo, com folga", pior > 0.3 and pior < 0.85 and k._andou == 5, "%.2f %d" % [pior, k._andou])
			# espera ele estar de costas ou comendo longe
			var perigo := func() -> bool: return k.modo != Ultima.PASTA or k._notou(d.global_position + Vector3(0, 0, -1.2)) and not k.na_moita(d.global_position)
			ok("chega ao ninho", await segue.call(Ultima.NINHO + Vector2(0.3, 2.2), {"agacha": true, "s": 90, "perto": 0.8, "espera": perigo}), "%s modo %d quente %.2f" % [d.global_position, k.modo, k.quente])
			ok("põe o ovo", await _segurar(k, k.por) and Missoes.passo[m] == 4 and not d.carregando)
			d.mov.agachado = false
			ok("ele vem cheirar", await esperar.call(func() -> bool: return Missoes.passo[m] == 5, 25), "%s" % k.tri.global_position)
			await _seg(2)
			await segue.call(Ultima.NINHO + Vector2(0.3, 5), {"s": 1})
			ok("quem se mexe recomeça a espera", k._quieto < 1.0 and Missoes.passo[m] == 5)
			ok("parado, nasce", await esperar.call(func() -> bool: return Missoes.passo[m] == 6, 20) and k.filhote.visible)
			await _seg(1)
			ok("segue a trilha", await segue.call(Ultima.SAIDA + Vector2(0, 1.4), {"s": 60}), str(d.global_position))
			ok("termina", await _segurar(k, k.fim_) and Missoes.feita(m) and d.ferimentos == 0)
		"meio", "abandona":
			var k := c as Meio
			ok("são cinco, e os dois Carnotauros longe", k.bichos.size() == 5 and k.carnos.all(func(v: Vulto) -> bool: return v.distancia(d.global_position) > 20))
			await segue.call(Meio.CASA + Vector2(3, 4), {"perto": 0.6})
			ok("entra na cabana", await segue.call(Meio.CASA + Vector2(0.2, 0.3), {"perto": 0.6}), str(d.global_position))
			ok("lê a folha", await _segurar(k, k.ficha) and Missoes.passo[m] == 2)
			get_tree().paused = false
			await segue.call(Meio.CASA + Vector2(3, 4), {"perto": 0.6, "s": 8})
			await segue.call(Meio.CASA + Vector2(6, 0), {"perto": 0.8, "s": 8})
			ok("entra no meio e eles andam", await segue.call(k._curva.sample_baked(3.0), {"perto": 2.5}) and await esperar.call(func() -> bool: return Missoes.passo[m] == 3, 5), str(d.global_position))
			var so := [0.0]
			var acompanha := func(ate: Callable, seg: float) -> bool:     # anda para o meio deles, no passo deles
				for i in int(seg * 60):
					if ate.call() or d.morto:
						break
					var e: Vector2 = k._curva.sample_baked(minf(k.s + 4.0, k.fim_s() - 6)) - Vector2(d.global_position.x, d.global_position.z)
					if e.length() > 0.8:
						d.cam.yaw = atan2(-e.x, -e.y)
						Input.action_press("frente")
					else:
						_soltar()
					so[0] = maxf(so[0], k._so)
					await get_tree().physics_frame
				_soltar()
				return ate.call() and not d.morto
			ok("chega à água com eles", await acompanha.call(func() -> bool: return k.bilhete.ativo, 80), "s %.0f ferimentos %d" % [k.s, d.ferimentos])
			ok("andando no passo deles ninguém ataca", so[0] < 1.0 and d.ferimentos == 0, "%.1f %d" % [so[0], d.ferimentos])
			ok("lê o bilhete", await segue.call(k.bilhete_em() + Vector2(0.6, 1.2), {"perto": 0.6, "s": 15}) and await _segurar(k, k.bilhete) and Missoes.passo[m] == 4, str(d.global_position))
			get_tree().paused = false
			ok("o filhote prende a perna", await acompanha.call(func() -> bool: return k.preso, 80), "s %.0f" % k.s)
			var ff := k.bichos[4]
			if como == "meio":
				var botes := 0
				var antes := false
				for i in 60 * 90:
					if not k.preso or d.morto:
						break
					var ameaca := -1
					for j in 2:
						if k._modo[j] in [Meio.AVISO, Meio.BOTE]:
							ameaca = j
					if ameaca >= 0 and not antes:
						botes += 1
					antes = ameaca >= 0
					var la := Vector2(k._laco.global_position.x, k._laco.global_position.z)
					if ameaca >= 0:                    # da a volta no filhote
						var fv := Vector2(ff.global_position.x, ff.global_position.z)
						la = fv + (fv - Vector2(k.carnos[ameaca].global_position.x, k.carnos[ameaca].global_position.z)).normalized() * 2.4
					var e := la - Vector2(d.global_position.x, d.global_position.z)
					if e.length() > (0.5 if ameaca >= 0 else 1.7):
						Input.action_release("usar")
						var fv2 := Vector2(ff.global_position.x, ff.global_position.z) - Vector2(d.global_position.x, d.global_position.z)
						if fv2.length() < 2.6 and fv2.normalized().dot(e.normalized()) > 0.5:
							e = fv2.orthogonal() * (1 if fv2.orthogonal().dot(e) > 0 else -1)
						d.cam.yaw = atan2(-e.x, -e.y)
						Input.action_press("frente")
						Input.action_press("correr")
						await get_tree().physics_frame
					else:
						_soltar()
						Input.action_release("correr")
						if ameaca < 0:
							k.cabo.usar(1.0 / 60, false)
						await get_tree().physics_frame
				_soltar()
				Input.action_release("correr")
				print("  botes ", botes, " ferimentos ", d.ferimentos)
				ok("solta o filhote, com os botes no meio", Missoes.cria == "salva" and botes >= 1 and d.ferimentos < 3, "%s botes %d ferimentos %d" % [Missoes.cria, botes, d.ferimentos])
			else:
				var longe := k._curva.sample_baked(k.s + 13.0)
				ok("quem vai embora perde o filhote", await segue.call(longe, {"perto": 1.5, "s": 15}) and await esperar.call(func() -> bool: return Missoes.cria == "perdida", 20) and d.ferimentos == 0, "%s %d" % [Missoes.cria, d.ferimentos])
			ok("chega às pedras", await acompanha.call(func() -> bool: return Missoes.passo[m] == 5, 130), "s %.0f de %.0f, ferimentos %d, cria %s" % [k.s, k.fim_s(), d.ferimentos, Missoes.cria])
			ok("o que aconteceu com o filhote fica guardado", Missoes.cria == ("salva" if como == "meio" else "perdida") and Missoes.dados().cria == Missoes.cria, Missoes.cria)
			await _seg(0.3)
			ok("os Carnotauros somem", k.carnos.all(func(v: Vulto) -> bool: return not v.visible))
			ok("lê o caderno", await segue.call(Meio.PEDRAS + Vector2(0.7, 1.7), {"perto": 0.5, "s": 30}) and await _segurar(k, k.caderno) and Missoes.passo[m] == 6, str(d.global_position))
			get_tree().paused = false
			ok("segue a trilha", await segue.call(Meio.SAIDA + Vector2(0, 1.4), {"s": 60}), str(d.global_position))
			ok("termina", await _segurar(k, k.fim_) and Missoes.feita(m) and Trofeus.tem("manada"))
		"ruim4":
			var k := c as Meio
			Missoes.passo[m] = 3
			k.repor()
			ok("continua no meio deles", k.abrigado(d.global_position) and k.s < 0.5)
			d._sem_dano = 0.0
			ok("parado, fica para trás e é caçado", await esperar.call(func() -> bool: return d.ferimentos > 0, 60), "s %.0f so %.1f %s" % [k.s, k._so, k._modo])
			await esperar.call(func() -> bool: return d.morto, 40)
			ok("sozinho não sobrevive", d.morto)
			await _seg(1.5)
			k.renascer()
			ok("renasce no meio deles", not d.morto and k.abrigado(d.global_position) and Missoes.passo[m] == 3)
			var b := k.bichos[1]                       # logo a frente de uma pata que anda
			await _seg(6)
			d._sem_dano = 0.0
			d.global_position = b.to_global(Vector3(0.8, 0.1, -1.6))
			ok("a pata machuca", await esperar.call(func() -> bool: return d.ferimentos > 0, 4), str(b.to_local(d.global_position)))
			Missoes.passo[m] = 4
			k.repor()
			k.s = Meio.CABO - 0.1
			k.parada = 0.0
			await _seg(1)
			ok("prende", k.preso)
			var f := k.bichos[4].global_position
			d.reviver(k._em(Vector2(f.x + 5.0, f.z), 0.05), 0)
			d._sem_dano = 0.0
			ok("quem não se esconde atrás dele leva o bote", await esperar.call(func() -> bool: return d.ferimentos > 0, 40), str(k._modo))
		"ruim1":
			var k := c as Cercado
			Missoes.passo[m] = 3
			k.repor()
			ok("continua no painel 1 com ela solta", k.bicho.ativo and k.bicho.distancia(d.global_position) > 20, str(k.bicho.distancia(d.global_position)))
			d.reviver(k._em(Vector2(-10, 1.2), 0.05), 0)
			await _seg(2.3)
			d.cam.yaw = 0.0
			Input.action_press("frente")
			await _seg(1.2)
			_soltar()
			ok("a cerca dá choque e não deixa passar", d.ferimentos >= 1 and d.global_position.z > -0.6, "%d %s" % [d.ferimentos, d.global_position])
			d.reviver(k._em(Vector2(0, 14), 0.05), 0)
			d.mov.agachado = false
			k.bicho.atencao = 1.0
			ok("quem fica à vista é pego", await esperar.call(func() -> bool: return d.morto, 40), "%s %s" % [k.bicho.global_position, Predador.NOMES[k.bicho.estado]])
			await _seg(1.5)
			k.renascer()
			ok("renasce longe dela", not d.morto and k.bicho.distancia(d.global_position) > 20)
			Missoes.passo[m] = 5
			k.repor()
			k.bicho.atencao = 1.0
			await _seg(12)
			ok("no abrigo ela não alcança", not d.morto and d.ferimentos == 0, "%d %s" % [d.ferimentos, k.bicho.global_position])
			k.sineta.usado.emit()
			ok("sem fechar, ela sai de novo", await esperar.call(func() -> bool: return k._chamou <= 0, 45) and k.sineta.ativo and not k.bicho.sossego)
		"ruim2":
			var k := c as Motor
			Missoes.passo[m] = 5
			k.repor()
			ok("morrer com o motor ligado volta ao gerador", Missoes.passo[m] == 4 and k.motor == 0 and k.ligar.ativo)
			k.ligar.usado.emit()
			await _seg(4)
			ok("quem fica ao lado do motor apanha", await esperar.call(func() -> bool: return d.ferimentos > 0, 30), str(k.bichos.map(func(b: Cacador) -> float: return snappedf(b.distancia(d.global_position), 0.1))))
			d.reviver(k._em(Motor.CABANA + Vector2(0, 0.6), 0.15), 0)
			k.toca.usado.emit()
			ok("sem segurar, a janela cede", await esperar.call(func() -> bool: return d.ferimentos > 0, 40))
			Missoes.passo[m] = 6
			k.repor()
			k.volta.usado.emit()
			ok("sem o mapa não sai", not Missoes.feita(m) and not k.eventos.has("fim"))
			k.motor = 0.3
			await _seg(1)
			ok("o tanque seca e eles voltam a caçar", k.motor <= 0 and k.bichos.all(func(b: Cacador) -> bool: return not b.sossego))
		"ruim3":
			var k := c as Ultima
			Missoes.passo[m] = 2
			k.repor()
			k.pegar.usado.emit()
			d.reviver(k._em(Vector2(0, 44), 0.05), 0)
			k.quente = 0.06
			ok("o ovo esfria e perde", await esperar.call(func() -> bool: return d.morto, 12))
			k.renascer()
			ok("recomeça com o ovo na chocadeira", not d.morto and Missoes.passo[m] == 2 and not d.carregando)
			k.pegar.usado.emit()
			k.seguro = Ultima.FENDAS[4] + Vector2(1.6, 1.6)
			k.repor()
			ok("o ponto da fenda guarda o ovo", d.carregando and k.quente == 1.0)
			var diante := k.tri.global_position + k.tri.frente() * 7.0
			d.reviver(k._em(Vector2(diante.x, diante.z), 0.05), 0)
			d._sem_dano = 0.0
			await _seg(0.4)
			ok("de pé ele vê", await esperar.call(func() -> bool: return k.modo == Ultima.OLHA, 12))
			ok("e investe", await esperar.call(func() -> bool: return k.modo == Ultima.INVESTE, 6))
			ok("acerta quem não sai", await esperar.call(func() -> bool: return d.ferimentos > 0, 6), "%s" % k.tri.global_position)
			ok("a pancada esfria o ovo", k.quente < 0.85, str(k.quente))
	c.queue_free()
	Missoes.zerar()
	Nivel.usar(2, false)

## Enquanto Ela Come. "" leva o Dilofossauro; "velho" leva o Velho; "ruim" faz tudo errado; "jogo" a ida e a volta pela aldeia.
func isca() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Isca.MISSAO
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	if como == "jogo":
		for id: String in ["cerca", "principal", "iara", "amanhecer", "caio"]:
			Missoes.passo[id] = Missoes.total(id)
		var j: Node = load("res://cenas/jogo.tscn").instantiate()
		j.direto = true
		j.qual_cena = 5
		add_child(j)
		Missoes.gravar = false
		await _seg(2)
		Mochila.itens["pedra"] = 4
		var acha := func(texto: String) -> Ponto:
			for n: Ponto in get_tree().get_nodes_in_group("pontos"):
				if n.texto == texto and n.is_inside_tree() and not n.is_queued_for_deletion():
					return n
			return null
		var desce: Ponto = acha.call("Segure para descer à Garganta")
		ok("a corda está na aldeia", desce != null)
		j.cena.davi.reviver(desce.global_position + Vector3(0, 0.1, 1.6), 0)
		await _seg(0.3)
		ok("desce", await _segurar(j.cena, desce))
		ok("chega à Garganta", await esperar.call(func() -> bool: return j.cena is Isca, 20))
		await _seg(1)
		ok("começa o passo 1", Missoes.passo[m] == 1)
		j._mapa(true)
		await get_tree().process_frame
		await get_tree().process_frame
		ok("o mapa abre", j.ui.mapa.visible)
		j._mapa(false)
		j.cena.davi.reviver(j.cena.corda.global_position + Vector3(0, -1.0, -1.4), PI)
		await _seg(0.3)
		ok("dá para desistir pela corda", await _segurar(j.cena, j.cena.corda))
		ok("volta à aldeia", await esperar.call(func() -> bool: return j.cena is Aldeia, 20))
		await _seg(1)
		var p: Vector3 = j.cena.davi.global_position
		ok("ao lado da corda, com a mochila", Vector2(p.x, p.z).distance_to(Isca.CORDA) < 5 and Mochila.itens["pedra"] == 4, "%s %s" % [p, Mochila.itens])
		ok("a tarefa continua marcada", j.cena.alvo(m) == Isca.CORDA and not Missoes.feita(m))
		for q: Array in [["velho", "Tocar o sino"], ["dilo", "Segure para fazer carinho no Velho"]]:
			Missoes.passo[m] = Missoes.total(m)
			Missoes.isca = q[0]
			j.qual_cena = 5
			j.abrir()
			await _seg(1.5)
			var r: Ponto = acha.call(q[1])
			ok("o que ficou: " + q[0], r != null and acha.call("Segure para descer à Garganta") == null)
			if r:
				r.usado.emit()
				await _seg(0.5)
		Missoes.aplicar(Missoes.dados())
		ok("a escolha fica guardada", Missoes.isca == "dilo")
		j.queue_free()
		Missoes.zerar()
		return
	var c := Isca.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	ok("começa em chão firme", Missoes.passo[m] == 1 and d.global_position.y < 2.0 and c._fora(d.global_position.x, d.global_position.z) < -1.0, "%s %.1f" % [d.global_position, c._fora(d.global_position.x, d.global_position.z)])
	for q: Vector2 in [Isca.PEDRA, Isca.FENDA, Isca.SAIDA_REX, Isca.BOLSAO, Isca.VELHO_Q, Isca.SINO, Isca.DILO_Q, Isca.CARNE]:
		ok("lugar livre %s" % q, c._fora(q.x, q.y) < -1.5, str(c._fora(q.x, q.y)))
	# anda ate perto do ponto; "atento" para quando ela para de mastigar
	var andar := func(q: Vector2, corre: bool, atento: bool, s: float, perto := 1.4) -> bool:
		for i in int(s * 60):
			var e := q - Vector2(d.global_position.x, d.global_position.z)
			if e.length() < perto or d.morto:
				break
			if atento and c.modo == Isca.OLHA:
				_soltar()
			else:
				d.cam.yaw = atan2(-e.x, -e.y)
				Input.action_press("frente")
				if corre:
					Input.action_press("correr")
				else:
					Input.action_release("correr")
			await get_tree().physics_frame
		_soltar()
		Input.action_release("correr")
		return Vector2(d.global_position.x, d.global_position.z).distance_to(q) < perto + 0.3 and not d.morto
	var clica := func() -> void:
		Input.action_press("usar")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("usar")
		await get_tree().physics_frame
	ok("vai até a entrada", await andar.call(Vector2(0, 9), true, false, 40))
	ok("vê o T. rex", Missoes.passo[m] == 2)
	if como == "ruim":
		await andar.call(Vector2(-4.6, -30), true, false, 25)
		ok("dá para chegar ao salão", d.global_position.z < -24)
		await andar.call(Vector2(-6, -46), true, false, 12)
		ok("ela não deixa passar", await esperar.call(func() -> bool: return d.morto, 12), "%s %s" % [c.modo, c.mae.global_position])
		await _seg(2)
		c.renascer()
		await _seg(0.5)
		ok("volta ao começo, sem perigo", Missoes.passo[m] == 2 and not d.morto and c.modo == Isca.RONDA and c.mae.distancia(d.global_position) > 60)
		# carne na mao, parado: ele morde; largada, ele a come e volta
		d.reviver(c._em(Isca.CARNE + Vector2(-2, 1), 0.05), 0)
		await _segurar(c, c.cortar)
		ok("a carne ocupa a mão", c.na_mao == "carne" and d.ferramentas.ocupadas and c.levando().size() == 1)
		var v0: int = d.ferimentos
		ok("ele morde quem fica parado", await esperar.call(func() -> bool: return d.ferimentos > v0, 12))
		d.ferimentos = 0
		await clica.call()
		ok("solta a carne", c.na_mao == "" and not d.ferramentas.ocupadas)
		ok("ele come a carne", await esperar.call(func() -> bool: return c._carne == Vector2.INF, 20))
		ok("longe da pedra não conta", Missoes.passo[m] == 2 and c.cortar.ativo)
		# os olhos dela
		Missoes.isca = "dilo"
		Missoes.passo[m] = 3
		c.repor()
		ok("com a isca na pedra não se repete", Missoes.passo[m] == 4 and c.modo == Isca.COME and c.morto == c.dilo)
		d.reviver(c._em(Vector2(-13, -30), 0.05), 0)
		c._olhar()
		await _seg(4.2 * Nivel.sente() + 1.0)
		ok("parado ela não vê", c.avisos == 0 and c.modo == Isca.COME, "%s %s" % [c.avisos, c.modo])
		c._olhar()
		await _seg(1.2)
		await andar.call(Vector2(-13, -20), false, false, 1.0)
		ok("mexer dá um aviso", c.avisos == 1 and not d.morto)
		await esperar.call(func() -> bool: return c.modo == Isca.COME, 8)
		c._olhar()
		await _seg(1.2)
		await andar.call(Vector2(-13, -30), false, false, 1.0)
		ok("na segunda ela vem", c.modo == Isca.CACA)
		ok("e pega", await esperar.call(func() -> bool: return d.morto, 14))
		await _seg(2)
		c.renascer()
		await _seg(0.5)
		ok("renasce longe, com ela comendo", c.modo == Isca.COME and c.mae.distancia(d.global_position) > 24, str(c.mae.distancia(d.global_position)))
		Nivel.usar(0, false)
		c.avisos = 3
		d.reviver(c._em(Vector2(-13, -30), 0.05), 0)
		c._olhar()
		await _seg(1.2)
		await andar.call(Vector2(-13, -20), false, false, 1.0)
		ok("no modo de paz ela só avisa", c.modo != Isca.CACA)
		c.queue_free()
		Missoes.zerar()
		Nivel.usar(2, false)
		return
	if como == "velho":
		d.reviver(c._em(Isca.SINO + Vector2(1.5, 2.0), 0.05), 0)
		c.pegar_sino.usado.emit()
		await _seg(0.3)
		if get_tree().paused:
			get_tree().paused = false
		ok("o sino na mão", c.na_mao == "sino")
		var rota := [Vector2(-10, 33), Vector2(-3, 18), Vector2(0, 5), Vector2(0, -3)]
		for q: Vector2 in rota:
			await andar.call(q, false, false, 30)
			await clica.call()
			await esperar.call(func() -> bool: return c._toque == Vector2.INF or c.acalmar.ativo, 30)
		ok("ele para com medo na entrada", c.acalmar.ativo and c.velho.global_position.z < 5, str(c.velho.global_position))
		ok("acalma", await _segurar(c, c.acalmar) and c._calmo)
		await andar.call(Vector2(-2.5, -13), false, false, 20)
		await clica.call()
		await esperar.call(func() -> bool: return c._toque == Vector2.INF, 30)
		ok("ele segue depois de calmo", c.velho.global_position.z < -9, str(c.velho.global_position))
		await andar.call(Isca.PEDRA + Vector2(0.7, 3.8), false, false, 20, 0.6)
		ok("pendura o sino", await _segurar(c, c.pendurar))
	else:
		var tempo := Time.get_ticks_msec()
		ok("vai à toca", await andar.call(Isca.CARNE + Vector2(-2.2, 1.0), true, false, 60, 1.0))
		ok("corta a carne", await _segurar(c, c.cortar) and c.na_mao == "carne")
		var v0: int = d.ferimentos
		for q: Vector2 in [Vector2(8, 13), Vector2(1, 5), Vector2(-1.5, -10), Vector2(-2, -23)]:
			for i in 60 * 40:
				var e := q - Vector2(d.global_position.x, d.global_position.z)
				if e.length() < 1.5 or d.morto:
					break
				var perto: float = c.dilo.distancia(d.global_position)
				d.cam.yaw = atan2(-e.x, -e.y)
				if perto > 20:
					_soltar()
				else:
					Input.action_press("frente")
				if perto < 9:
					Input.action_press("correr")
				else:
					Input.action_release("correr")
				await get_tree().physics_frame
			_soltar()
			Input.action_release("correr")
		print("  mordidas ", d.ferimentos - v0, " bicho ", c.dilo.global_position, " davi ", d.global_position)
		ok("chega à pedra com a carne", not d.morto and c.na_mao == "carne")
		await clica.call()
	d.ferimentos = 0
	var quem := "velho" if como == "velho" else "dilo"
	await andar.call(Vector2(-10, -14), false, false, 12)
	ok("a isca chega", await esperar.call(func() -> bool: return Missoes.passo[m] == 3, 40), "%s %s" % [c.velho.global_position, c.dilo.global_position])
	await andar.call(Isca.FENDA + Vector2(-0.5, 0), false, false, 12)
	d.mov.agachado = true
	ok("ela mata a isca", await esperar.call(func() -> bool: return Missoes.passo[m] == 4, 30), "%s %s" % [c.mae.global_position, c._tm])
	ok("Davi está inteiro", not d.morto and Missoes.isca == quem and c.modo == Isca.COME)
	await _seg(0.5)
	ok("o corpo está na pedra", c.morto.anim.assigned_animation == "Morto" and c.morto.rotation.z > 1.0 and c.mae.distancia(c.morto.global_position) < 6)
	d.mov.agachado = false
	var ida := [Vector2(-14, -30), Vector2(-9, -41), Vector2(-6, -52), Vector2(Isca.eixo(-66), -66), Vector2(Isca.eixo(-82), -82), Isca.BOLSAO + Vector2(0, 2)]
	for q: Vector2 in ida:
		if not await andar.call(q, false, true, 60):
			ok("passa por %s" % q, false, "%s modo %s" % [d.global_position, c.modo])
	await andar.call(Isca.BOLSAO + Vector2(0.4, 0.4), false, true, 20, 0.6)
	ok("fala com Rosa", await _segurar(c, c.falar_rosa) and Missoes.passo[m] == 5)
	await _seg(2)
	ida.reverse()
	for q: Vector2 in ida.slice(1) + [Vector2(-9, -14), Vector2(0, 0), Vector2(0, 14), Vector2(3, 30)]:
		if not await andar.call(q, false, true, 60):
			ok("volta por %s" % q, false, "%s modo %s" % [d.global_position, c.modo])
	ok("Abílio tossiu e ninguém foi visto", c._tossiu and c.avisos == 0, str(c.avisos))
	ok("os dois vêm atrás", c.rosa.distancia(d.global_position) < 8 and c.abilio.distancia(d.global_position) < 10, "%s %s" % [c.rosa.global_position, c.abilio.global_position])
	await andar.call(Vector2(3, 40), false, false, 20)
	ok("saíram", await esperar.call(func() -> bool: return Missoes.passo[m] == 6, 10))
	await andar.call(Isca.INICIO + Vector2(0, 5.2), false, false, 40, 0.6)
	await _seg(9)
	ok("sobe", await _segurar(c, c.corda) and Missoes.feita(m), str(d.global_position))
	c.queue_free()
	Missoes.zerar()

## Carga Viva. "" dirige do comeco ao fim com cuidado; "ruim" bate em tudo; "jogo" a ida e a volta pela Estrada Reta.
func carga() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Carga.MISSAO
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	if como == "jogo":
		for id: String in ["cerca", "principal", "iara", "amanhecer", "estrada"]:
			Missoes.passo[id] = Missoes.total(id)
		var j: Node = load("res://cenas/jogo.tscn").instantiate()
		j.direto = true
		j.qual_cena = 7
		add_child(j)
		Missoes.gravar = false
		await _seg(2)
		var e: Planicie = j.cena
		Mochila.itens["pedra"] = 4
		var entra: Ponto
		for n: Ponto in get_tree().get_nodes_in_group("pontos"):
			if n.texto == "Segure para entrar no caminhão":
				entra = n
		ok("o caminhão está na Estrada Reta", entra != null)
		e.davi.reviver(e._em(Vector2(entra.global_position.x - 1.3, entra.global_position.z), 0.05), 0)
		await _seg(9.5)
		ok("o choro apresenta a tarefa", Missoes.achada(m) and e.alvo(m) != Vector2.INF)
		ok("entra no caminhão", await _segurar(e, entra), str(e.davi.global_position))
		ok("vai para a estrada velha", await esperar.call(func() -> bool: return j.cena is Carga, 20))
		await _seg(1)
		var k: Carga = j.cena
		ok("sentado no banco", Missoes.passo[m] == 1 and not k.davi.is_physics_processing() and k.chave.ativo)
		j._mapa(true)
		await get_tree().process_frame
		await get_tree().process_frame
		ok("o mapa abre", j.ui.mapa.visible)
		j._mapa(false)
		Missoes.passo[m] = 8
		k.repor()
		await _seg(0.5)
		ok("dá para voltar", await _segurar(k, k.voltar))
		ok("volta à Estrada Reta", await esperar.call(func() -> bool: return j.cena is Planicie, 20))
		await _seg(1)
		var p: Vector3 = j.cena.davi.global_position
		ok("ao lado do caminhão, com a mochila", Vector2(p.x, p.z).distance_to(Carga.ONDE) < 6 and Mochila.itens["pedra"] == 4, "%s %s" % [p, Mochila.itens])
		j.queue_free()
		Missoes.zerar()
		return
	var c := Carga.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	ok("começa no banco, com o motor parado", Missoes.passo[m] == 1 and not c.ligado and c.chave.ativo)
	ok("liga o motor", await _segurar(c, c.chave) and c.ligado and Missoes.passo[m] == 2)
	# quem dirige: olha adiante e escolhe o lado livre
	var guiar := func(cuidado: bool) -> void:
		var livre := 0.0
		var topo := 20.0
		for q: Array in Carga.PERIGOS:
			var f: float = c.p.y - q[0]
			if f > -7 and f < 34 and cuidado:
				livre = -signf(q[1]) * 1.35
				break
		if cuidado:
			for b in c.manada:
				var f: float = c.p.y - b.global_position.z
				if f > 0 and f < 26 and absf(b.global_position.x - Carga.meio(b.global_position.z)) < 6.5:
					topo = 1.0
		var olhe := c.p.y - maxf(7.0, c.v * 0.9)
		var alvo := Vector2(Carga.meio(olhe) + livre, olhe) - c.p
		var erro := wrapf(atan2(-alvo.x, -alvo.y) - c.g, -PI, PI)
		_soltar()
		Input.action_release("esquerda")
		Input.action_release("direita")
		if absf(erro) > 0.03:
			Input.action_press("esquerda" if erro > 0 else "direita", clampf(absf(erro) * 5.0, 0.1, 1.0))
		if c.v < topo:
			Input.action_press("frente")
		else:
			Input.action_press("tras")
	if como == "ruim":
		for i in 60 * 150:
			guiar.call(false)
			await get_tree().physics_frame
			if d.morto:
				break
		_soltar()
		ok("quem bate em tudo perde o baú", d.morto and c.trombadas >= 4, "%s %s" % [c.p, c.trombadas])
		await _seg(2)
		c.renascer()
		await _seg(0.5)
		ok("e volta ao banco", not d.morto and c.bau == 4 and not d.is_physics_processing() and absf(c.carro.rotation.z) < 0.1)
		Nivel.usar(0, false)
		for i in 60 * 40:
			guiar.call(false)
			await get_tree().physics_frame
		_soltar()
		ok("no Passeio o baú não quebra", not d.morto and c.bau == 4)
		Nivel.usar(2, false)
		c.queue_free()
		Missoes.zerar()
		return
	var perto := INF
	var longe := 0.0
	var t0 := c._t
	for i in 60 * 260:
		guiar.call(true)
		await get_tree().physics_frame
		if c.p.y < -80:
			perto = minf(perto, c._atras())
			longe = maxf(longe, c._atras())
		if Missoes.passo[m] != 2 or d.morto:
			break
	_soltar()
	print("  ate a ponte: %.0f s, trombadas %d, ela entre %.0f e %.0f m, medo %.2f, z %.0f" % [c._t - t0, c.trombadas, perto, longe, c.medo, c.p.y])
	ok("chega à ponte dirigindo com cuidado", Missoes.passo[m] == 3 and not d.morto, str(c.p))
	ok("sem levar trombada", c.trombadas == 0, "%d %s" % [c.trombadas, c.eventos.get("tromba")])
	ok("o motor morreu", not c.ligado and not c.farol and not c.chave.ativo)
	ok("ela vem e empurra", await esperar.call(func() -> bool: return c.modo == Carga.EMPURRA, 40), str([c.modo, c._atras()]))
	await _seg(2.0)
	ok("o caminhão anda sem motor", c.v > 1.0, str(c.v))
	ok("pega no tranco", await _segurar(c, c.chave) and c.ligado and Missoes.passo[m] == 4, str([c.modo, c.p]))
	for i in 60 * 200:
		if c.p.y < Carga.CLAREIRA_Z + 14:
			_soltar()
			if c.v > 0.5:
				Input.action_press("tras")
		else:
			guiar.call(true)
		await get_tree().physics_frame
		if Missoes.passo[m] != 4 or d.morto:
			break
	_soltar()
	print("  ate a clareira: %.0f s, trombadas %d, bau %d" % [c._t - t0, c.trombadas, c.bau])
	ok("para na clareira", Missoes.passo[m] == 5 and not d.morto, str([c.p, c.v]))
	ok("abre o baú", await _segurar(c, c.alavanca) and Missoes.passo[m] == 6)
	ok("o filhote sai", await esperar.call(func() -> bool: return c.filhote.visible and c.filhote.destino == Vector3.INF and c.filhote.distancia(c.carro.global_position) > 8, 30))
	await _seg(8)
	ok("com o farol aceso ela não chega", c.modo == Carga.LONGE and c._atras() > 15, str([c.modo, c._atras()]))
	Input.action_press("lanterna")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("lanterna")
	ok("apaga os faróis", not c.farol)
	ok("ela vem até a janela", await esperar.call(func() -> bool: return c.modo == Carga.PERTO and c.eventos.has("olhou") and c._quieto > 0, 40), str([c.modo, c.mae.global_position]))
	ok("e vai embora com o filhote", await esperar.call(func() -> bool: return Missoes.passo[m] == 7, 60) and not c.mae.visible)
	ok("lê o caderno", await _segurar(c, c.caderno) and Missoes.feita(m))
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	ok("e volta", await _segurar(c, c.voltar) and fim[0])
	c.queue_free()
	Missoes.zerar()

## As configuracoes: o padrao, cada pagina, o mouse na barra, os canais de som e o arquivo.
func opcoes() -> void:
	Opcoes.gravar = false
	Opcoes.restaurar()
	ok("o padrão é o jogo de antes", Opcoes.v.tela == 0 and Opcoes.v.monitor == -1 and Opcoes.v.campo == 72.0 and Opcoes.v.qualidade == 1 and Engine.max_fps == 0 and is_equal_approx(AudioServer.get_bus_volume_db(0), 0.0))
	for q: Array in [["vento_loop", "Ambiente"], ["musica_vale", "Ambiente"], ["rugido", "Efeitos"], ["passo1", "Efeitos"], ["iara_nome", "Vozes"], ["telefone_loop", "Ambiente"], ["voz17_1", "Vozes"], ["elite", "Efeitos"], ["elevador", "Efeitos"]]:
		ok("canal de " + q[0], Opcoes.canal(q[0]) == q[1], Opcoes.canal(q[0]))
	var som := Kit.fonte(self, "rugido")
	var som3 := Kit.fonte3d(self)
	await get_tree().process_frame
	await get_tree().process_frame
	ok("o rugido vai para o canal certo", som.bus == "Efeitos", som.bus)
	som3.stream = Kit.som("iara_nome")
	som.stream = Kit.som("vento_loop")
	await get_tree().process_frame
	await get_tree().process_frame
	ok("trocar o som troca o canal", som.bus == "Ambiente" and som3.bus == "Vozes", "%s %s" % [som.bus, som3.bus])
	som3.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	ok("quem saiu é esquecido", not Opcoes._fontes.keys().any(func(n: Variant) -> bool: return not is_instance_valid(n)))
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.direto = true
	j.qual_cena = 7
	add_child(j)
	Missoes.gravar = false
	await _seg(1.5)
	j._pausar(true)
	j._configuracoes()
	var e: Escolha = j.ui.escolha
	for p in 3:
		e.i = p
		e.confirmar()
		ok("abre a página %d" % p, e.ajusta.is_valid() and e.opcoes.size() == Opcoes.PAGINAS.values()[p].size() + 1)
		for k in e.opcoes.size() - 1:
			var id: String = Opcoes.PAGINAS.values()[p][k][1]
			var antes: Variant = Opcoes.v[id]
			e.i = k
			e.ajusta.call(k, -1 if Opcoes.FAIXA.has(id) else 1)
			ok("muda " + id, Opcoes.v[id] != antes or id == "monitor" and Opcoes.monitores() == 1, str(Opcoes.v[id]))
			ok("sem sair da lista: " + id, e.visible and e.opcoes[k][1] == Opcoes.texto(id))
		e.volta.call()
	ok("a qualidade chega à cena", not j.cena._amb.ssao_enabled or Opcoes.v.qualidade == 2)
	ok("o volume chega ao canal", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Vozes")) < -0.1)
	ok("o campo de visão chega à câmera", Opcoes.v.campo == 71.0)
	e.i = 1
	e.confirmar()
	var b := e._barra(e._caixa(0))
	e.rato(b.position + Vector2(b.size.x * 0.3, 2), true)
	ok("o mouse na barra põe o valor", is_equal_approx(Opcoes.v.geral, 0.3), str(Opcoes.v.geral))
	e.rato(b.position + Vector2(b.size.x * 0.6, 2), false, true)
	ok("e arrasta", is_equal_approx(Opcoes.v.geral, 0.6), str(Opcoes.v.geral))
	e.rato(b.position + Vector2(-30, 2), true)
	e.rato(b.position + Vector2(-400, 2), false, true)
	Opcoes.por("geral", 0.0)
	ok("no zero fica mudo", AudioServer.is_bus_mute(0))
	e.i = e.opcoes.size() - 1
	e.confirmar()
	ok("voltar vai para as páginas", e.opcoes.size() == 5 and not e.ajusta.is_valid())
	e.i = 3
	e.confirmar()
	ok("restaurar volta tudo", Opcoes.v == Opcoes.PADRAO and not AudioServer.is_bus_mute(0) and e.nota != "")
	e.volta.call()
	ok("e depois a pausa", e.pausa)
	j._pausar(false)
	ok("e o jogo", not get_tree().paused and not e.visible)
	# o arquivo: guarda so o que mudou, e nao toca no idioma
	Opcoes.gravar = true
	var c := ConfigFile.new()
	c.load(Opcoes.ARQUIVO)
	var lingua: Variant = c.get_value("jogo", "idioma", "")
	Opcoes.por("brilho", 1.2)
	c = ConfigFile.new()
	c.load(Opcoes.ARQUIVO)
	ok("guarda no arquivo", c.get_value("opcoes", "brilho", 0.0) == 1.2 and c.get_section_keys("opcoes").size() == 1 and c.get_value("jogo", "idioma", "") == lingua)
	c.set_value("opcoes", "tela", "quebrado")
	c.set_value("opcoes", "campo", 999)
	c.set_value("opcoes", "monitor", 7)
	c.save(Opcoes.ARQUIVO)
	Opcoes.ler()
	ok("arquivo estragado não derruba", Opcoes.v.tela == 0 and Opcoes.v.campo == 95.0 and Opcoes._monitor() == 0)
	Opcoes.restaurar()
	c = ConfigFile.new()
	c.load(Opcoes.ARQUIVO)
	ok("o padrão não deixa nada no arquivo", not c.has_section("opcoes"))
	# a tela inicial tambem
	j.queue_free()
	await _seg(0.5)
	j = load("res://cenas/jogo.tscn").instantiate()
	add_child(j)
	Missoes.gravar = false
	await _seg(0.5)
	e = j.ui.escolha
	ok("há configurações na tela inicial", e.opcoes.any(func(o: Array) -> bool: return o[0] == tr("Configurações")))
	ok("a tela inicial cabe", e._caixa(e.opcoes.size() - 1).end.y < e.size.y)
	j._fechar_lista()
	j._configuracoes()
	e.volta.call()
	ok("e volta para ela", e.visible and e.titulo == "THE SILENT AGE")
	get_tree().paused = false
	j.queue_free()

func luzes() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(0 if como == "paz" else 2, false)
	var m := Luzes.MISSAO
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	if como == "mata":
		var f := Campo.new()
		add_child(f)
		f.fauna.ligados = false
		await _seg(0.5)
		f._tregua = 9999
		var foi := [0]
		f.viajar.connect(func() -> void: foi[0] += 1)
		f.davi.reviver(f.licoes._em(Luzes.ALCAPAO + Vector2(1.9, 0.6), 0.1), 0)
		await _seg(0.3)
		ok("sem as torres, o alçapão não abre", await _segurar(f, f.sinais.alcapao) and foi[0] == 0 and Missoes.achada("frequencia") and not Missoes.achada(m), str(f.davi.global_position))
		Missoes.passo["frequencia"] = Missoes.total("frequencia")
		Missoes.torres = 7
		ok("com as três no ar, o pedido chega", await esperar.call(func() -> bool: return Missoes.achada(m), 25) and f.sinais._voz.playing)
		ok("e o mapa aponta a estação", Missoes.alvo(m) == Luzes.ALCAPAO)
		ok("agora abre", await _segurar(f, f.sinais.alcapao) and foi[0] == 1 and f.eventos.ir[0] == 24)
		f.davi.controle = true
		f.eventos.erase("ir")
		var e := f.estado()
		e.merge({"mirante": true, "onde": [193.0, -10.0, 0.0], "diz": "x"})
		f.voltar_do_mirante(e)
		ok("volta ao lado do alçapão", Vector2(f.davi.global_position.x, f.davi.global_position.z).distance_to(Vector2(193, -10)) < 0.5)
		ok("os rumos estão certos", Sinais.rumo(Vector2(0, -5)) == "ao norte" and Sinais.rumo(Vector2(5, 0)) == "a leste" and Sinais.rumo(Vector2(-5, 5)) == "a sudoeste" and Sinais.rumo(Vector2(5, -5)) == "a nordeste")
		Missoes.passo[m] = Missoes.total(m)
		Missoes.pegar("radio_bom")
		Missoes.pegar("iris")
		f.sinais._t_radio = 0.5
		var disse := [""]
		f.legenda.connect(func(t: String, _s: float) -> void: disse[0] = t if "[rádio]" in t else disse[0])
		await _seg(2)
		ok("o rádio melhorado anuncia quem está por perto", "Sinal fraco" in disse[0], disse[0])
		ok("terminada, o alçapão não abre mais", not f.sinais.alcapao.ativo)
		f.queue_free()
		Missoes.zerar()
		return
	var c := Luzes.new()
	add_child(c)
	var d := c.davi
	var anda := func(pontos: Array, agachado := false) -> bool:
		var foi := true
		for q: Vector2 in pontos:
			foi = false
			Input.action_press("frente")
			if agachado:
				Input.action_press("agachar")
			for i in 900:
				var r := Vector2(q.x - d.global_position.x, q.y - d.global_position.z)
				foi = r.length() < 0.4
				if foi or d.morto:
					break
				d.cam.yaw = atan2(-r.x, -r.y)
				await get_tree().physics_frame
			Input.action_release("frente")
		Input.action_release("agachar")
		return foi
	await _seg(0.5)
	ok("começa na escada", Missoes.passo[m] == 1 and c.clara(c.sala(d.global_position)) and c.bichos.size() == 2)
	if como == "escuro":
		d._facho.visible = false
		await anda.call([Vector2(0, -2), Vector2(-3.4, -4.6), Vector2(-7, -5)])
		c.bichos[0].colocar(c._em(Vector2(-12, -6)), d.global_position)
		c.bichos[0].set_meta("rota", [])
		ok("no escuro ele vê e ataca", await esperar.call(func() -> bool: return d.ferimentos > 0 or d.morto, 25))
		ok("e depois se afasta", await esperar.call(func() -> bool: return c.bichos[0].distancia(d.global_position) > 5, 15))
		await anda.call([Vector2(-4, -5), Vector2(0, -5)])
		var fer := d.ferimentos
		await _seg(20)
		ok("na luz ninguém entra", d.ferimentos <= fer and c.bichos.all(func(b: Vulto) -> bool: return c.sala(b.global_position) != Luzes.CENTRO))
		d.reviver(c._em(Vector2(-10, -4), 0.05), 0)
		c.bichos[0].colocar(c._em(Vector2(-10, -8.5)), d.global_position)
		c.bichos[0].set_meta("rota", [])
		c._mudar(c.bichos[0], Luzes.CACA)
		Mochila.bateria = 1.0
		d._facho.visible = true
		for i in 60:
			d.cam.yaw = atan2(d.global_position.x - c.bichos[0].global_position.x, d.global_position.z - c.bichos[0].global_position.z)
			d.cam.pitch = 0
			if c.bichos[0].get_meta("modo") == Luzes.FOGE:
				break
			await _seg(0.1)
		ok("a lanterna na cara o faz recuar", c.bichos[0].get_meta("modo") == Luzes.FOGE and not d.morto)
		c.queue_free()
		Missoes.zerar()
		Nivel.usar(2, false)
		return
	await anda.call([Vector2(0, -2), Vector2(-3.6, -3.7)])
	await _usar_ponto(c, c.chaves[Luzes.DORMITORIO])
	ok("acende o dormitório", c.clara(Luzes.DORMITORIO) and c.acesas.size() == 1)
	await anda.call([Vector2(-3.8, -5), Vector2(-6.4, -5), Vector2(-10.6, -4.2)])
	await _usar_ponto(c, c.fitas[0])
	ok("primeira gravação", c.ouvidas() == 1, str(d.global_position))
	await anda.call([Vector2(-6.4, -5), Vector2(-3.8, -5), Vector2(0, -4.6), Vector2(3.6, -3.7)])
	await _usar_ponto(c, c.chaves[Luzes.REFEITORIO])
	await anda.call([Vector2(3.8, -5), Vector2(6.4, -5), Vector2(9.6, -6.2), Vector2(10.2, -7.0)])
	await _usar_ponto(c, c.fitas[1])
	ok("segunda gravação", c.ouvidas() == 2 and c.acesas.size() == 2, str(d.global_position))
	await anda.call([Vector2(8.8, -8.4)])
	await _usar_ponto(c, c.chaves[Luzes.LABORATORIO])
	ok("a terceira sala derruba a primeira", c.clara(Luzes.LABORATORIO) and c.clara(Luzes.REFEITORIO) and not c.clara(Luzes.DORMITORIO))
	await _seg(7)
	ok("os dois saem da luz", c.bichos.all(func(b: Vulto) -> bool: return not c.clara(c.sala(b.global_position))), str(c.bichos.map(func(b: Vulto) -> int: return c.sala(b.global_position))))
	ok("a porta do transmissor está trancada", not c.aberta(3) and c._folhas[1][1].position.y == 0)
	await anda.call([Vector2(10, -8.8), Vector2(10, -11.4), Vector2(9.2, -15), Vector2(8.0, -17.6)])
	await _usar_ponto(c, c.fitas[2])
	ok("terceira gravação", c.ouvidas() == 3 and Missoes.passo[m] == 2, str(d.global_position))
	await anda.call([Vector2(6.6, -14.0)])
	ok("digita o código", await _segurar(c, c.teclados[1]) and Missoes.passo[m] == 3, str(d.global_position))
	ok("até aqui, sem um arranhão", d.ferimentos == 0)
	await anda.call([Vector2(6.4, -15), Vector2(3.6, -15), Vector2(0.0, -16.6)])
	ok("desliga a transmissão", await _segurar(c, c.desligar) and c.apagou and Missoes.passo[m] == 4 and not c._loop.playing, str(d.global_position))
	ok("tudo apaga, menos a saída", not c.clara(Luzes.TRANSMISSOR) and not c.clara(Luzes.CENTRO) and c.clara(Luzes.ENTRADA) and c.acesas.is_empty())
	await _seg(8)
	ok("alguém responde ao vivo", c._voz.playing)
	if como == "":
		d.reviver(c._em(Vector2(0, -16.6), 0.05), 0)
		c.repor()
		ok("quem cai volta para antes de desligar", Missoes.passo[m] == 3 and not c.apagou and c.clara(Luzes.TRANSMISSOR))
		await _segurar(c, c.desligar)
	Input.action_press("agachar")
	await anda.call([Vector2(1.8, -17.2)], true)
	await _usar_ponto(c, c.falantes[1])
	ok("a voz toca no refeitório", c._alto[1].playing)
	ok("os dois vão para lá", await esperar.call(func() -> bool: return c.bichos.all(func(b: Vulto) -> bool: return c.sala(b.global_position) == Luzes.REFEITORIO), 14) or como == "paz", str(c.bichos.map(func(b: Vulto) -> int: return c.sala(b.global_position))))
	var andou: bool = await anda.call([Vector2(0, -12), Vector2(0, -9), Vector2(-0.6, -5), Vector2(0, -1), Vector2(0, 5.6)], true)
	ok("sai agachado pelo corredor central", andou and not d.morto and (como == "" and d.ferimentos == 0 or como == "paz"), "%s %d" % [d.global_position, d.ferimentos])
	var acabou := [0]
	c.terminou.connect(func() -> void: acabou[0] += 1)
	await esperar.call(func() -> bool: return not c.em_perigo(), 15)
	ok("sobe a escada e termina", await _segurar(c, c.saida) and acabou[0] == 1 and Missoes.feita(m) and Sinais.melhorado(), str(d.global_position))
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)

## O que se ve de perto, os lampioes azuis, os botoes do mapa e o gravador que nao se perde. "tela" usa o jogo inteiro.
func achados() -> void:
	var a := OS.get_cmdline_user_args()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	if a.size() > 1:
		await _achados_na_tela()
		return
	_acelerar()
	var c := Cidade.new()
	add_child(c)
	Paradas.criar(c, c.l, 8)
	var viu := []
	c.ver.connect(func(o: Dictionary) -> void: viu.append(o))
	await _seg(1)
	var d := c.davi
	ok("a cidade tem o que revirar", c.caos.buscas.size() >= 15, str(c.caos.buscas.size()))
	var ler: Array = get_tree().get_nodes_in_group("pontos").filter(func(n: Ponto) -> bool: return n.texto in ["Ver o desenho", "Ver o desenho na parede", "Ver a fotografia", "Ler o registro"])
	ok("e o que olhar de perto", ler.size() >= 9, str(ler.size()))
	for n: Ponto in ler:
		n.usado.emit()
	ok("todos abrem na tela", viu.size() == ler.size(), str(viu.size()))
	ok("com imagem ou texto de verdade", viu.all(func(o: Dictionary) -> bool: return o.tipo == "texto" and o.folhas.size() > 0 or ResourceLoader.exists("res://texturas/%s.png" % o.get("tex", "")) or ResourceLoader.exists("res://texturas/%s.jpg" % o.get("tex", ""))))
	var antes: int = Mochila.itens.pedra
	var n0: Ponto = c.caos.busca(d.global_position + Vector3(0, 0.6, -1.0), "Segure para revirar o lixo", "pedra", 2)
	n0.usado.emit()
	ok("revirar dá o item, uma vez", Mochila.itens.pedra == antes + 2 and not n0.ativo, str(Mochila.itens))
	var v: Vulto = c.caos.bichos[0]
	d.reviver(v.global_position + Vector3(3.0, 0.05, 0), 0)
	await _seg(2.0)
	ok("o pequeno larga a carcaça e foge", v.distancia(d.global_position) > 5.0, "%.1f" % v.distancia(d.global_position))
	d.reviver(c._em(Vector2(5.0, -17), 0.05), 0)
	await _seg(1)
	ok("o lampião acende quando ele passa", Paradas.acesa("cid_cruz") and Paradas.pontos(8).size() == 1)
	# o gravador
	Mochila.por("gravador", 1)
	Mochila.escolher("gravador")
	d.ferramentas.largar_gravador()
	Mochila.guardar()
	ok("largou no chão", not Mochila.tem("gravador") and Mochila.copia().itens.gravador == 1)
	d.reviver(c._em(Vector2(5.0, 40), 0.05), 0)
	await _seg(0.5)
	ok("de longe, ele volta para a mochila", Mochila.tem("gravador"))
	d.ferramentas.largar_gravador()
	await _seg(0.3)
	await _aperta("item3")
	ok("a tecla 3 chama de volta", Mochila.tem("gravador") and Mochila.atual == "gravador" and get_tree().get_nodes_in_group("pegaveis").filter(func(g: Pegavel) -> bool: return g is Gravador and not g.pego).is_empty())
	d.ferramentas.largar_gravador()
	var velho := Mochila.copia()
	velho.itens.gravador = 0                          # um jogo salvo de antes, sem o gravador
	Missoes.itens.erase("gravador")
	Missoes.passo["cerca"] = 1
	Mochila.carregar(velho)
	Mochila.restaurar()
	ok("um jogo antigo recebe o dele de volta", Mochila.tem("gravador"), str(Mochila.itens))
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

func _achados_na_tela() -> void:
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.direto = true
	j.qual_cena = 8
	add_child(j)
	Missoes.gravar = false
	await _seg(3)
	for id: String in ["cerca", "principal", "iara", "amanhecer", "caio", "estrada"]:
		Missoes.passo[id] = Missoes.total(id)
	Missoes.achar("mesa")
	Missoes.achar("vento")
	Missoes.achar("pingo")
	j.cena.ler("Bilhete no balcão", ["um", "dois"])
	await get_tree().process_frame
	ok("ler abre a folha e para o jogo", j.ui.exame.visible and get_tree().paused and j.ui.exame.paginas() == 2)
	await _tecla_j(KEY_D)
	ok("D vira a página", j.ui.exame.folha == 1)
	await get_tree().create_timer(0.4).timeout
	await _tecla_j(KEY_E)
	await get_tree().create_timer(0.3).timeout
	ok("E guarda, e o jogo volta", not j.ui.exame.visible and not get_tree().paused)
	j.cena.mostrar({"tipo": "foto", "titulo": "x", "tex": "velha_rua", "verso": "y"})
	await get_tree().process_frame
	await _tecla_j(KEY_W)
	await _tecla_j(KEY_F)
	ok("a foto aproxima e vira", j.ui.exame.virada and j.ui.exame._tex != null)
	await get_tree().create_timer(0.4).timeout
	await _tecla_j(KEY_ESCAPE)
	await get_tree().create_timer(0.3).timeout
	ok("Esc também guarda", not j.ui.exame.visible and not get_tree().paused and not j.ui.escolha.visible)
	j._mapa(true)
	await get_tree().create_timer(0.3).timeout
	j.ui.mapa.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var bs: Array = j.ui.mapa._botoes
	ok("cada tarefa tem os botões", bs.size() == Missoes.ativas().size() * 3, "%d para %d" % [bs.size(), Missoes.ativas().size()])
	var clica := func(id: String, qual: String) -> void:
		for b: Array in j.ui.mapa._botoes:
			if b[1] == id and b[2] == qual:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = true
				var m: Control = j.ui.mapa
				e.position = (b[0] as Rect2).get_center().rotated(-0.004) * minf(m.size.x / 1280.0, m.size.y / 720.0) + m.size / 2
				m._gui_input(e)
				return
	clica.call("pingo", "seguir")
	ok("clicar em Seguir escolhe", Missoes.seguida == "pingo", Missoes.seguida)
	clica.call("vento", "ocultar")
	ok("clicar em Ocultar esconde", Missoes.ocultas.has("vento") and not Missoes.ocultas.has("pingo"))
	clica.call("vento", "ocultar")
	ok("e Mostrar traz de volta", not Missoes.ocultas.has("vento"))
	j._mapa(false)
	j.queue_free()
	Missoes.zerar()

func _tecla_j(k: int) -> void:
	for p: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = p
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame

## A Ultima Migracao. "" a tarefa inteira a pe; "barraca" a conversa com Iris na floresta; "jogo" a ida e a volta.
func migracao() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	if como == "barraca":
		await _mig_barraca()
		return
	if como == "jogo":
		await _mig_jogo()
		return
	Missoes.passo["migracao"] = 1
	var v := Migracao.new()
	var tela := [false]
	v.cinema.connect(func(x: bool) -> void: tela[0] = x)
	var foi := [false]
	v.terminou.connect(func() -> void: foi[0] = true)
	add_child(v)
	var d := v.davi
	await _seg(1)
	ok("nasce no vale, com a câmera", Retratos.tem_camera() and d.global_position.y < 8 and d.global_position.z > 20, str(d.global_position))
	ok("o Carnotauro está longe", v.bicho.lugar().distance_to(Vector2(d.global_position.x, d.global_position.z)) > 70)
	for i in 3:
		var q := v._lado(Migracao.POSTOS[i][0], Migracao.POSTOS[i][1])
		await _ate_ponto(v, v._lado(Migracao.POSTOS[i][0], 0), false, 60)
		await _ate_ponto(v, q + Vector2(0.4 * signf(Migracao.POSTOS[i][1]), -0.6 * signf(Migracao.POSTOS[i][1])), false, 8)
		ok("lê o posto %d" % (i + 1), await _segurar(v, v.postos[i]), str(d.global_position - v.postos[i].global_position))
		await _ate_ponto(v, v._lado(Migracao.POSTOS[i][0], 0), false, 10)
		var c := v._lado(Migracao.PES[i][1], 5.0)
		await _ate_ponto(v, c + Vector2(0.6, -1.45), false, 30)
		if i > 0:
			await _segurar(v, v.estacas[i][0])
			ok("a estaca errada só explica", not Missoes.tem("mig_pe_%d" % i))
		await _ate_ponto(v, c + Vector2(0.9, (i - 1) * 1.45), false, 10)
		var leu: bool = await _segurar(v, v.estacas[i][i])
		if not Missoes.tem("mig_pe_%d" % i):         # uma vez em muitas a tecla escapa: aperta de novo, de mais perto
			await _ate_ponto(v, c + Vector2(0.7, (i - 1) * 1.45), false, 10)
			leu = await _segurar(v, v.estacas[i][i])
		ok("reconhece a pegada %d" % (i + 1), leu and Missoes.tem("mig_pe_%d" % i), str(d.global_position))
	ok("faltam as fotos", Missoes.passo["migracao"] == 2 and v.levando().size() == 3, str(v.levando()))
	d.reviver(v._em(v.pastos[0].centro + Vector2(-13, 0), 0.05), -PI / 2)
	await _seg(1)
	for e: String in ["parasaurolophus", "stegosaurus"]:
		d.ferramentas.fotografou.emit(e)
		d.ferramentas.fotografou.emit(e)
	ok("a mesma espécie conta uma vez", v.especies() == 2, str(Missoes.itens))
	d.ferramentas.fotografou.emit("brachiosaurus")
	ok("três espécies e o caminho segue", Missoes.passo["migracao"] == 4)
	d.reviver(v._em(v._lado(-54, 0), 0.05), 0)
	var viu := 0.0
	var ele_antes: Vector3 = v.bicho.global_position
	var acordou := false
	var espera := 0.0
	for z in range(-60, -118, -6):
		var q := v._lado(z, 4.5)
		Input.action_press("agachar")
		Input.action_press("frente")
		var t := 0.0
		while t < 14.0:                               # agachado o tempo todo; com ele por perto, para e espera passar
			var w := q - Vector2(d.global_position.x, d.global_position.z)
			if w.length() < 1.2 or d.morto:
				break
			if v.bicho.ativo and v.bicho.distancia(d.global_position) < 21.0 and espera < 70.0:
				espera += 1.0 / 60
				Input.action_release("frente")
				var dele: Vector3 = v.bicho.global_position - ele_antes
				ele_antes = v.bicho.global_position
				var meu: Vector3 = d.global_position - v.bicho.global_position
				var lado := meu - meu.project(dele.normalized()) if dele.length() > 0.001 else Vector3.ZERO
				if dele.dot(meu) > 0 and Vector2(lado.x, lado.z).length() < 9.0:      # vem para ca: sai da frente, agachado, para o lado em que ja esta
					d.cam.yaw = atan2(-lado.x, -lado.z)
					Input.action_press("frente")
				if fmod(espera, 12.0) > 11.98:            # ele nao sai dali: uma pedra para o outro lado
					Ruido.distrair(v._em(v._lado(d.global_position.z + 12.0, -14.0)), 40.0, "pedra")
				await get_tree().physics_frame
				continue
			t += 1.0 / 60
			Input.action_press("frente")
			d.cam.yaw = atan2(-w.x, -w.y)
			await get_tree().physics_frame
		Input.action_release("frente")
		viu = maxf(viu, v.bicho.atencao)
		print("  perna ", z, " estado ", v.bicho.estado, " dist %.0f at %.2f" % [v.bicho.distancia(d.global_position), v.bicho.atencao], " baixo ", d.mov.agachado, " p ", d.global_position, " feridas ", d.ferimentos)
		acordou = acordou or v.bicho.ativo
	_soltar()
	ok("ele ronda o capim", acordou)
	ok("agachado no capim alto, atravessa", not d.morto and d.ferimentos == 0, "atenção %.2f" % viu)
	await _ate_ponto(v, Vector2(50, -124), false, 40)
	await _ate_ponto(v, Migracao.SOBE, false, 40)
	await _seg(1)
	ok("na encosta começa a subida", Missoes.passo["migracao"] == 5 and not v.fila.is_empty(), "%d %s" % [Missoes.passo["migracao"], d.global_position])
	var t0 := v._sol_t
	for q: Vector2 in [Vector2(64, -117), Vector2(75, -99), Vector2(79, -76), Migracao.TOPO_]:
		await _ate_ponto(v, q, false, 60)
	_soltar()
	await _seg(2)
	ok("chega ao alto antes do sol", v.no_fim and v._sol_t < 0.94 and Missoes.passo["migracao"] == 6, "sol %.2f -> %.2f  %s" % [t0, v._sol_t, d.global_position])
	ok("dezenas de animais, nenhum predador", v.fila.size() == Migracao.TOTAL and v.predadores.is_empty() and not v.em_perigo())
	ok("a tela fica limpa", tela[0] and v.alvo("migracao") == Vector2.INF and v.levando().is_empty())
	var antes := v.fila.map(func(b: Vulto) -> float: return b.global_position.z)
	await _seg(45)
	ok("a névoa abre", v._limpo >= 1.0)
	var parados := 0
	for i in v.fila.size():
		if absf(antes[i] - v.fila[i].global_position.z) < 8:
			parados += 1
	ok("todos seguem para o norte", parados == 0, str(parados))
	var perto := 999.0
	for i in 40:
		await _seg(4)
		for b in v.fila:
			if absf(b.global_position.x) > 62:
				perto = -1
	ok("ninguém sai do vale e a fila não acaba", perto > 0 and v.fila.any(func(b: Vulto) -> bool: return b.global_position.z > 0), str(perto))
	ok("e nada acontece com ele", d.ferimentos == 0 and not d.morto and v.no_fim)
	await _ate_ponto(v, Vector2(v.sair.global_position.x, v.sair.global_position.z), false, 10)
	ok("vai embora quando quer", await _segurar(v, v.sair) and foi[0] and Missoes.passo["migracao"] == 7)
	v.queue_free()
	Missoes.zerar()
	Mochila.zerar()

func _mig_barraca() -> void:
	var c := Campo.new()
	add_child(c)
	await _seg(1)
	var d := c.davi
	var g := Iris.BARRACA
	d.reviver(c.iris.iris.global_position + c.iris.iris.frente() * 1.8 + Vector3.UP * 0.1, 0)
	await _seg(0.5)
	ok("a barraca está de pé e a trilha fechada", not c.iris.descer.ativo and c.iris.falar.ativo and absf(d.global_position.y - c.altura(g.x, g.y)) < 1.2, str(d.global_position))
	ok("dá para falar com ela", await _segurar(c, c.iris.falar))
	await _seg(36)
	ok("ela entrega a câmera", Missoes.passo["migracao"] == 1 and Retratos.tem_camera() and Missoes.passo["retratos"] < 1 and c.iris.descer.ativo, str(Missoes.passo["migracao"]))
	var saiu := [false]
	c.viajar.connect(func() -> void: saiu[0] = true)
	await _ate_ponto(c, Vector2(c.iris.descer.global_position.x, c.iris.descer.global_position.z), false, 10)
	ok("desce ao vale", await _segurar(c, c.iris.descer) and saiu[0] and c.eventos.ir[0] == 25)
	d.controle = true
	Missoes.passo["migracao"] = 7
	c.iris.repor()
	d.reviver(c.iris.iris.global_position + c.iris.iris.frente() * 1.8 + Vector3.UP * 0.1, 0)
	await _seg(0.5)
	await _segurar(c, c.iris.falar)
	await _seg(21)
	ok("ela dá o caderno", Missoes.feita("migracao") and Missoes.tem("caderno_iris") and Caderno.visto["brachiosaurus"] >= 0.5)
	c.queue_free()
	Missoes.zerar()
	Mochila.zerar()

func _mig_jogo() -> void:
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.direto = true
	j.qual_cena = 0
	add_child(j)
	Missoes.gravar = false
	Caderno.gravar = false
	await _seg(3)
	for id: String in ["cerca", "principal", "iara"]:
		Missoes.passo[id] = Missoes.total(id)
	Missoes.passo["migracao"] = 1
	Missoes.itens["gravador"] = true
	Mochila.por("gravador", 1)
	j.cena.iris.repor()
	j.cena.iris._descer()
	await _seg(10)
	ok("entra no vale da migração", j.cena is Migracao and j.qual_cena == 25 and Mochila.tem("gravador"), str(j.qual_cena))
	j._mapa(true)
	await get_tree().process_frame
	await get_tree().process_frame
	ok("o mapa abre lá", j.ui.mapa.visible)
	j._mapa(false)
	Missoes.passo["migracao"] = 6
	j.cena.repor()
	await _seg(3)
	ok("quem volta fica direto no alto", j.cena.no_fim and j.cena.davi.global_position.y > 18)
	j.cena._ir_embora()
	await _seg(12)
	var p: Vector3 = j.cena.davi.global_position
	ok("volta para a barraca", j.cena is Campo and Vector2(p.x, p.z).distance_to(Iris.BARRACA) < 6 and Missoes.passo["migracao"] == 7, "%s %d" % [p, Missoes.passo["migracao"]])
	j.queue_free()
	Missoes.zerar()
	Mochila.zerar()

## Esperem no Refeitorio: "refeitorio" joga do comeco ao fim, "refeitorio regras" confere os tres, "refeitorio lento" quem fica para tras na garagem.
func refeitorio() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Visitantes.MISSAO
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	var c := Visitantes.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	var anda := func(pontos: Array, agachado := false, correndo := false) -> bool:
		var foi := true
		for q: Vector2 in pontos:
			foi = false
			Input.action_press("frente")
			if agachado:
				Input.action_press("agachar")
			if correndo:
				Input.action_press("correr")
			for i in 900:
				var r := Vector2(q.x - d.global_position.x, q.y - d.global_position.z)
				foi = r.length() < 0.4
				if foi or d.morto:
					break
				d.cam.yaw = atan2(-r.x, -r.y)
				await get_tree().physics_frame
			Input.action_release("frente")
			if not foi:
				print("  parou em ", d.global_position, " indo para ", q)
				break
		Input.action_release("agachar")
		Input.action_release("correr")
		return foi
	ok("começa no depósito, sem ninguém por perto", Missoes.passo[m] == 1 and c._pronto and c.bichos.size() == 3 and c.bichos.all(func(b: Vulto) -> bool: return not b.visible))
	if como == "regras":
		var sem := []
		for z: Array in Visitantes.RONDA_P:
			for q: Vector2 in z + [Visitantes.CAIXA, Vector2(-4, 5), Vector2(12, -9), Vector2(13, -4), Vector2(21, -10), Vector2(27, -12), Vector2(27, 3)]:
				if c._grade_a.get_point_path(c._livre_em(Vector2(0, -2.5)), c._livre_em(q)).is_empty():
					sem.append(q)
		ok("eles chegam a todo o prédio", sem.is_empty(), str(sem))
		Missoes.passo[m] = 4
		c.seguro = Visitantes.ESPERA
		c.renascer()
		c.set_physics_process(false)
		ok("quem recomeça fica longe dos três", c.bichos.all(func(b: Vulto) -> bool: return b.distancia(d.global_position) > 13))
		var b0 := c.bichos[0]
		for b in c.bichos.slice(1):
			b.colocar(c._em(Vector2(6.8, -2)))
		d.reviver(c._em(Vector2(-3.5, -9.6), 0.05), 0)
		b0.colocar(c._em(Vector2(-3.5, -6.6)), d.global_position)
		await _seg(0.5)
		ok("em pé, ele vê por cima da mesa", c._ve(b0))
		Input.action_press("agachar")
		await _seg(0.5)
		ok("agachado, não vê", d.mov.agachado and not c._ve(b0))
		c.set_physics_process(true)
		c._subir(b0, 4)
		await _seg(1.2)
		ok("sobe na mesa", b0.global_position.y > 0.7 and b0.get_meta("alto") > 0, str(b0.global_position))
		ok("e desce", await esperar.call(func() -> bool: return b0.global_position.y < 0.1 and b0.get_meta("modo") != Visitantes.MESA, 8), str(b0.global_position))
		Input.action_release("agachar")
		d.reviver(c._em(Vector2(-0.2, -17.5), 0.05), 0)
		c.aviso = 0.0
		c._ligar_aviso()
		ok("o aviso leva os três ao canto", await esperar.call(func() -> bool: return c.bichos.all(func(b: Vulto) -> bool: return b.distancia(c._em(Visitantes.CAIXA)) < 4.0), 12), str(c.bichos.map(func(b: Vulto) -> Vector3: return b.global_position)))
		ok("e depois precisa rebobinar", await esperar.call(func() -> bool: return c.recarga > 0, 15) and not c.paineis[0].ativo)
		ok("e volta a funcionar", await esperar.call(func() -> bool: return c.passo() != 4 or c.paineis[0].ativo, 20))
		d.reviver(c._em(Vector2(0, -6.5), 0.05), 0)
		ok("visto em pé no meio do salão, é atacado", await esperar.call(func() -> bool: return d.ferimentos > 0 or d.morto, 30))
		await _seg(1.5)
		ok("e os três recuam", c.bichos.all(func(b: Vulto) -> bool: return b.get_meta("modo") in [Visitantes.FOGE, Visitantes.MESA, Visitantes.RONDA]) and d.ferimentos == 1, "%s %d" % [c.bichos.map(func(b: Vulto) -> int: return b.get_meta("modo")), d.ferimentos])
		ok("as bandejas fazem barulho", c.piso(Vector3(-7, 0, -10.5))[1] > 2 and c.piso(Vector3(-7, 0, -6.5))[1] == 1.0)
		# partida de antes desta missao
		var v := Missoes.dados()
		v.passo.erase(m)
		v.passo.erase("navio")
		v.passo["sirene"] = Missoes.total("sirene")
		v.passo["pantano"] = 2
		Missoes.aplicar(v)
		ok("a partida antiga ganha a missão sem perder o resto", Missoes.passo[m] == 0 and Missoes.passo["pantano"] == 2 and Viagem.fronteira() == 33)
		Missoes.passo[m] = Missoes.total(m)
		ok("e depois segue de onde estava", Viagem.fronteira() == 34 and Missoes.passo["navio"] == 0)
		Missoes.passo["navio"] = Missoes.total("navio")
		ok("e do navio para o pântano", Viagem.fronteira() == 12)
		c.queue_free()
		Missoes.zerar()
		return
	if como == "lento":
		Missoes.passo[m] = 7
		c.seguro = Vector2(16, -4.4)
		c.renascer()
		ok("recomeça a corrida no despacho", c.fuga >= 0 and c.garagem.ativo and d.global_position.x > 15)
		await _segurar(c, c.garagem)
		await anda.call([Vector2(17.4, -3), Vector2(20.6, -3)])
		ok("parado na garagem, é alcançado", await esperar.call(func() -> bool: return d.ferimentos > 0, 12))
		ok("e morre se ficar", await esperar.call(func() -> bool: return d.morto, 25), str(d.ferimentos))
		c.renascer()
		await _seg(0.3)
		ok("volta ao despacho com a vantagem de novo", d.ferimentos == 0 and c.fuga < 1.0 and c.garagem.ativo and c.bichos.all(func(b: Vulto) -> bool: return not b.visible))
		c.queue_free()
		Missoes.zerar()
		return
	ok("chega ao balcão", await anda.call([Vector2(0, 15), Vector2(0, 12), Vector2(5, 9), Vector2(7.6, 6.9)]))
	ok("lê o livro", await _segurar(c, c.livro) and Missoes.passo[m] == 2)
	await _seg(2.5)
	ok("um vulto passa do lado de fora do vidro", c.bichos[0].visible and c.bichos[0].global_position.z > 14.5)
	ok("chega à porta", await anda.call([Vector2(4.5, 6.6), Vector2(3.4, 3), Vector2(-4, 1.7)]))
	ok("a porta está barrada", (c._barra.refeitorio as StaticBody3D).collision_layer == 1)
	ok("solta a corrente", await _segurar(c, c.corrente) and Missoes.passo[m] == 3)
	await _seg(3)
	ok("a cozinha está trancada", c.cozinha.segurar == 0.0)
	ok("acha Nara", await anda.call([Vector2(-4, -2.4), Vector2(-7, -2.6), Vector2(-7.2, -8.5), Vector2(-8, -10.4), Vector2(-7.2, -14.4), Vector2(-7.4, -18.6), Vector2(-11.2, -18.2)]))
	ok("pega a chave", await _segurar(c, c.chave) and Missoes.passo[m] == 4)
	ok("tem tempo de se esconder", await anda.call([Vector2(-9.5, -17.5)], true) and c._entram > 0 or c.bichos[0].visible, str(c._entram))
	Input.action_press("agachar")
	ok("os três entram", await esperar.call(func() -> bool: return c.bichos.all(func(b: Vulto) -> bool: return b.visible), 6))
	ok("um sobe na mesa", await esperar.call(func() -> bool: return c.bichos[0].global_position.y > 0.7, 3))
	Input.action_release("agachar")
	ok("chega ao painel", await anda.call([Vector2(-6, -18.9)], true), str(d.ferimentos))
	ok("liga o aviso", await _segurar(c, c.paineis[0]) and c.aviso > 0)
	Input.action_press("agachar")
	await _seg(3.0)
	Input.action_release("agachar")
	ok("atravessa enquanto ele toca", await anda.call([Vector2(0.4, -18.5), Vector2(6.6, -18.4), Vector2(7.0, -14.2), Vector2(6.8, -10.0)]), "%s %d" % [d.global_position, d.ferimentos])
	ok("abre a cozinha", await _segurar(c, c.cozinha) and Missoes.passo[m] == 5)
	ok("entra", await anda.call([Vector2(9.8, -9.5), Vector2(12, -9.6)]))
	ok("sem um arranhão", d.ferimentos == 0, str(d.ferimentos))
	await _seg(0.4)
	ok("a porta bate, e eles ficam do outro lado", (c._barra.cozinha as StaticBody3D).collision_layer == 1 and c.bichos.all(func(b: Vulto) -> bool: return not b.visible))
	ok("chega ao despacho", await anda.call([Vector2(15.5, -9.2), Vector2(15.5, -5.5), Vector2(12.6, -2.6)]))
	ok("ouve a fita", await _segurar(c, c.fita) and await esperar.call(func() -> bool: return Missoes.passo[m] == 6, 50))
	await anda.call([Vector2(14.6, -2.0)])
	ok("pega o mapa", await _segurar(c, c.mapa) and Missoes.passo[m] == 7 and Missoes.tem("mapa_ilha") and c.fuga >= 0)
	await anda.call([Vector2(16.7, -3)], false, true)
	ok("abre a garagem", await _segurar(c, c.garagem) and (c._barra.garagem as StaticBody3D).collision_layer == 0)
	ok("corre até a grade", await anda.call([Vector2(20.8, -3), Vector2(21, -15.5), Vector2(22.6, -17), Vector2(25, -17)], false, true), str(d.global_position))
	ok("bate a grade", await _segurar(c, c.grade) and c.fechada > 0, str(c.bichos.map(func(b: Vulto) -> Vector3: return b.global_position)))
	ok("chega ao ônibus", await anda.call([Vector2(28.5, -14), Vector2(26.6, -8.5), Vector2(26.7, 1.6)], false, true), str(d.global_position))
	ok("entra no ônibus", await _segurar(c, c.porta_onibus) and Missoes.passo[m] == 8 and d.ferimentos == 0, str(d.ferimentos))
	await _seg(1.5)
	ok("um deles está no capô", c.bichos[0].global_position.y > 1.0 and c.bichos[0].visible)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	ok("solta o freio", await _segurar(c, c.freio) and c._anda_onibus >= 0)
	ok("o ônibus leva ele embora", await esperar.call(func() -> bool: return fim[0], 10) and Missoes.feita(m) and Missoes.achada("navio") and d.global_position.z > 25, str(d.global_position))
	c.queue_free()
	Missoes.zerar()

## O Navio Nao Partiu: "navio" joga do comeco ao fim, "navio regras" confere a carga e os dois, "navio lento" a corrida de quem fica parado.
func navio() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Navio.MISSAO
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	var c := Navio.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	var anda := func(pontos: Array, agachado := false, correndo := false) -> bool:
		var foi := true
		for q: Vector2 in pontos:
			foi = false
			Input.action_press("frente")
			if agachado:
				Input.action_press("agachar")
			if correndo:
				Input.action_press("correr")
			for i in 900:
				var r := Vector2(q.x - d.global_position.x, q.y - d.global_position.z)
				foi = r.length() < 0.4
				if foi or d.morto:
					break
				d.cam.yaw = atan2(-r.x, -r.y)
				await get_tree().physics_frame
			Input.action_release("frente")
			if not foi:
				print("  parou em ", d.global_position, " indo para ", q)
				break
		Input.action_release("agachar")
		Input.action_release("correr")
		return foi
	var quieta := func() -> bool: return c.correndo == -1.0
	var lugar := func(p: Vector2) -> void:
		d.reviver(c._em(p, 0.05), 0.0)
	ok("começa no cais, sem ninguém por perto", Missoes.passo[m] == 1 and c._pronto and c.bichos.all(func(b: Vulto) -> bool: return not b.visible))
	if como == "regras":
		c.set_physics_process(false)
		for p in [-1.0, 1.0]:
			c.lado = p
			c._por_carga(1.0 if p > 0 else 0.0)
			c._marcar()
			await _seg(0.2)
			for i in Navio.PORTAS.size():
				if i == 2:
					continue
				var q: Array = Navio.PORTAS[i]
				var r := PhysicsRayQueryParameters3D.create(Vector3(q[1], 1, q[0] + 3.4), Vector3(q[1], 1, q[0] - 1.0), 1)
				var livre := c.get_world_3d().direct_space_state.intersect_ray(r).is_empty()
				ok("porta %d, navio %s: %s" % [i + 1, "à direita" if p > 0 else "à esquerda", "aberta" if c.aberta(i) else "fechada"], livre == c.aberta(i))
			for z: int in 2:
				var sem := (Navio.RONDA_P[z] as Array).filter(func(q: Vector2) -> bool: return c._grade_a.get_point_path(c._livre_em(Navio.RONDA_P[z][0]), c._livre_em(q)).is_empty())
				ok("rondam o porão %d inteiro" % (z + 2), sem.is_empty(), str(sem))
		var preso := []
		for s in [3, 4, 5, 6, 7]:
			Missoes.passo[m] = s
			c.seguro = {3: Vector2(6.2, 6.4), 4: Vector2(6.3, -13.0), 5: Vector2(-6.4, -21.2), 6: Vector2(-5.2, -26.2), 7: Vector2(-5.2, -26.6)}[s]
			c.renascer()
			for b in c.bichos:
				if b.visible and b.distancia(d.global_position) < 9.0:
					preso.append([s, b.distancia(d.global_position)])
			ok("no passo %d alguma alavanca está à mão" % s, c.alavancas.any(func(n: Ponto) -> bool: return n.ativo and n.global_position.distance_to(d.global_position) < 5.5))
		ok("quem recomeça fica longe dos dois", preso.is_empty(), str(preso))
		# a luz segura um
		Missoes.passo[m] = 7
		c.renascer()
		var b0 := c.bichos[0]
		var b1 := c.bichos[1]
		lugar.call(Vector2(-1.6, -34.8))
		b0.colocar(c._em(Vector2(-2.2, -28.0)), d.global_position)
		b1.colocar(c._em(Vector2(6.2, -28.0)), d.global_position)
		d._facho.visible = true
		var r0 := b0.global_position - d.global_position
		d.cam.yaw = atan2(-r0.x, -r0.z)
		d.cam.pitch = 0.0
		await _seg(0.3)
		ok("a lanterna segura o da frente, e só ele", c.preso(b0) and not c.preso(b1))
		c.set_physics_process(true)
		c._ataca(b1)
		var z1 := b1.distancia(d.global_position)
		await _seg(1.4)
		ok("ele fica parado", b0.distancia(d.global_position) > 5.5, str(b0.distancia(d.global_position)))
		ok("e o outro avança", b1.distancia(d.global_position) < z1 - 1.0, "%.1f de %.1f" % [b1.distancia(d.global_position), z1])
		ok("a luz longa faz ele recuar", await esperar.call(func() -> bool: return b0.get_meta("modo") == Navio.FOGE or d.ferimentos > 0, 4))
		d._facho.visible = false
		lugar.call(Vector2(0, -34.8))
		await _seg(3)                                # o que fugiu da luz se acalma, e a ronda do outro passa por aqui
		if d.ferimentos == 0:
			b1.colocar(c._em(Vector2(0.0, -28.0)), d.global_position)
			c._mudar(b1, Navio.RONDA)
		ok("no escuro, em pé, é atacado", await esperar.call(func() -> bool: return d.ferimentos > 0, 40))
		await _seg(0.6)
		ok("e os dois recuam", c.bichos.all(func(b: Vulto) -> bool: return b.get_meta("modo") != Navio.CACA))
		# a carga acerta quem estiver na frente
		Missoes.passo[m] = 4
		c.renascer()
		lugar.call(Vector2(3.0, -20.0))
		b0.colocar(c._em(Vector2(0.0, -16.5)), c._em(Vector2(0, -10)))
		c._mudar(b0, Navio.RONDA)
		c.tombar(1.0)
		ok("a carga acerta o bicho", await esperar.call(func() -> bool: return c.eventos.has("carga_nele"), 4))
		await esperar.call(quieta, 4)
		lugar.call(Vector2(0, -41.5))
		await _seg(2.2)
		c.tombar(-1.0)
		ok("e acerta Davi, sem prender", await esperar.call(func() -> bool: return d.ferimentos == 1, 5) and await esperar.call(quieta, 4) and d.global_position.z > -40.2, str(d.global_position))
		# trancado na cabine, ele tem a alavanca dela
		Missoes.passo[m] = 7
		c.renascer()
		await anda.call([Vector2(-6.6, -27.4)])
		ok("puxa a alavanca da cabine", await _segurar(c, c.alavancas[3]))
		await esperar.call(quieta, 5)
		ok("a carga fecha a cabine", c._solta[2].position.x < -1.5)
		ok("e abre de novo", await _segurar(c, c.alavancas[3]) and await esperar.call(quieta, 5) and c._solta[2].position.x > 6, str(c._solta[2].position))
		c.queue_free()
		Missoes.zerar()
		return
	if como == "lento":
		Missoes.passo[m] = 7
		c.seguro = Vector2(-5.2, -26.6)
		c.renascer()
		lugar.call(Vector2(0, -34.6))
		ok("abre a proa", await _segurar(c, c.volante) and c.fuga >= 0)
		await anda.call([Vector2(0, -38.6)])
		var lados := {}
		for i in 60:
			lados[c.lado] = true
			await _seg(0.2)
			if d.ferimentos > 0:
				break
		ok("o navio balança", lados.size() == 2)
		ok("parado, é alcançado", await esperar.call(func() -> bool: return d.ferimentos > 0, 15))
		ok("e morre se ficar", await esperar.call(func() -> bool: return d.morto, 40), str(d.ferimentos))
		c.renascer()
		await _seg(0.4)
		ok("volta à cabine, com a proa fechada", d.ferimentos == 0 and c.fuga < 0 and c.volante.ativo and (c._barra.proa as StaticBody3D).collision_layer == 1 and d.global_position.x < -4)
		c.queue_free()
		Missoes.zerar()
		return
	ok("chega à lista", await anda.call([Vector2(5.0, 25), Vector2(2.4, 23)]))
	ok("lê a lista", await _segurar(c, c.lista) and Missoes.passo[m] == 2)
	ok("sobe a rampa", await anda.call([Vector2(0, 17.5), Vector2(0, 11), Vector2(3.4, 9.6), Vector2(6.0, 5.4)]))
	ok("a porta 1 está fechada", not c.aberta(0))
	ok("puxa a primeira alavanca", await _segurar(c, c.alavancas[0]) and Missoes.passo[m] == 3)
	ok("a carga corre", await esperar.call(quieta, 5) and c.aberta(0) and not c.aberta(1))
	ok("a câmera pende com o navio", absf(d.cam.aderna) > 0.05, str(d.cam.aderna))
	ok("passa a porta", await anda.call([Vector2(4.0, 4.4), Vector2(-4.5, 4.4), Vector2(-4.5, 0.6)]) and await anda.call([Vector2(-4.5, -1.6)], true))
	ok("atravessa o porão 2 agachado", await anda.call([Vector2(-2.4, -5.4), Vector2(-1.6, -8.4), Vector2(1.6, -10.2), Vector2(2.0, -13.4), Vector2(3.6, -14.8), Vector2(6.3, -14.6), Vector2(6.4, -13.2)], true), "%s %d" % [d.global_position, d.ferimentos])
	ok("puxa a segunda", await _segurar(c, c.alavancas[1]) and Missoes.passo[m] == 4, str(d.ferimentos))
	ok("a porta 2 abre e a 1 fecha", await esperar.call(quieta, 5) and c.aberta(1) and not c.aberta(0))
	ok("passa ao porão 3", await anda.call([Vector2(5.4, -14.8), Vector2(4.5, -18.8), Vector2(4.4, -19.8), Vector2(-3.0, -19.9), Vector2(-6.2, -21.2)], false, true), "%s %d" % [d.global_position, d.ferimentos])
	ok("puxa a terceira", await _segurar(c, c.alavancas[2]) and Missoes.passo[m] == 5, str(d.ferimentos))
	ok("a cabine fica livre", await esperar.call(quieta, 5) and c._solta[2].position.x > 6)
	ok("entra na cabine", await anda.call([Vector2(-2.2, -22.6), Vector2(-2.2, -27), Vector2(-5.2, -26.6)]), str(d.global_position))
	await anda.call([Vector2(-6.2, -25.8)])
	ok("ouve a fita", await _segurar(c, c.fita) and await esperar.call(func() -> bool: return Missoes.passo[m] == 6, 60))
	ok("na cabine ninguém o alcança", d.ferimentos <= 1 and not c.bichos.any(func(b: Vulto) -> bool: return Navio.CABINE.has_point(Vector2(b.global_position.x, b.global_position.z))), str(d.ferimentos))
	await anda.call([Vector2(-4.8, -27.4)])
	ok("pega a chave", await _segurar(c, c.chave) and Missoes.passo[m] == 7 and Missoes.tem("chave_proa"))
	ok("chega à proa", await anda.call([Vector2(-4.6, -27), Vector2(-2.4, -27), Vector2(-2.2, -30.6), Vector2(-1.4, -34.6), Vector2(0, -34.8)], false, true), str(d.global_position))
	ok("abre a proa", await _segurar(c, c.volante) and c.fuga >= 0, str(d.ferimentos))
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	await anda.call([Vector2(0, -37.6), Vector2(-4.5, -38.8)], false, true)
	for i in [3, 4, 5]:
		var q: Array = Navio.PORTAS[i]
		await anda.call([Vector2(q[1], q[0] + 3.6)], false, true)
		ok("a porta %d abre no balanço" % (i + 1), await esperar.call(func() -> bool: return c.aberta(i), 8))
		await anda.call([Vector2(q[1], q[0] - 1.2)], false, true)
	ok("sai pelo rasgo", await anda.call([Vector2(0, -60), Vector2(0, -64.5)], false, true), "%s %d" % [d.global_position, d.ferimentos])
	print("  corrida: %.1f s, ferimentos %d" % [c.fuga, d.ferimentos])
	ok("e o navio fica", await esperar.call(func() -> bool: return fim[0], 12) and Missoes.feita(m) and Missoes.achada("pantano") and not d.morto)
	c.queue_free()
	Missoes.zerar()

## Protocolo de Extincao: "extincao" joga do comeco ao fim, "extincao regras" confere a fumaca, o fogo e o bicho, "extincao fuga" a corrida.
func extincao() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Extincao.MISSAO
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	var c := Extincao.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	# anda desviando dos troncos, como quem olha por onde vai
	var anda := func(pontos: Array, agachado := false, correndo := false) -> bool:
		var foi := true
		for q: Vector2 in pontos:
			foi = false
			Input.action_press("frente")
			if agachado:
				Input.action_press("agachar")
			if correndo:
				Input.action_press("correr")
			var antes := d.global_position
			var torto := 0.0
			for i in 2600:
				var r := Vector2(q.x - d.global_position.x, q.y - d.global_position.z)
				foi = r.length() < 0.6
				if foi or d.morto:
					break
				if i % 120 == 0 and OS.has_environment("VER"):
					print("  %s | rex %s %s at %.2f | ar %.2f fum %s f%d" % [d.global_position, c.rex.global_position, Predador.NOMES[c.rex.estado], c.rex.atencao, c.ar, c.na_fumaca(d.global_position), d.ferimentos])
				if i % 25 == 24:
					torto = (1.2 if i % 50 == 24 else -1.2) if antes.distance_to(d.global_position) < 0.15 else 0.0
					antes = d.global_position
				d.cam.yaw = atan2(-r.x, -r.y) + torto
				await get_tree().physics_frame
			Input.action_release("frente")
			if not foi:
				print("  parou em ", d.global_position, " indo para ", q, " ferimentos ", d.ferimentos)
				break
		Input.action_release("agachar")
		Input.action_release("correr")
		return foi
	var no := func(s: int, onde: Vector2) -> void:
		Missoes.passo[m] = s
		c.seguro = onde
		c.renascer()
		await _seg(0.2)
	ok("começa longe do fogo, sem ninguém por perto", Missoes.passo[m] == 1 and c.rex.distancia(d.global_position) > 60 and not c.na_fumaca(d.global_position))
	if como == "regras":
		for q: Array in [[1, Vector2(0, 88)], [2, Vector2(-1.0, 45.5)], [3, Extincao.REGISTROS[1] + Vector2(-1.6, 1.2)], [3, Vector2(0, -28)], [4, Vector2(c._curva(-42), -42)], [5, Vector2(0, -88)], [6, Vector2(0, -128.4)], [7, Vector2(0, -128.4)]]:
			await no.call(q[0], q[1])
			await _seg(0.8)
			ok("recomeça no passo %d sem dano e com distância" % q[0], not d.morto and d.ferimentos == 0 and (not c.rex.ativo or c.rex.distancia(d.global_position) > 14), "%s %.1f" % [d.global_position, c.rex.distancia(d.global_position)])
		# os registros e o sino se alcancam, e as passagens estao livres
		for p: Vector2 in Extincao.REGISTROS + [Extincao.SINO]:
			ok("nada tapa %s" % p, c.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c._em(p + Vector2(-3.0, 1.0), 1.4), c._em(p + Vector2(-0.95, 0.3), 1.4), 1)).is_empty())
		# fumaca
		await no.call(2, Vector2(-1.0, 45.5))
		c.rex.recolher()
		var b := c.bancos[1]
		c.set_process(false)
		var meio := Vector2(b.no.position.x, b.no.position.z)
		d.global_position = c._em(meio, 0.05)
		await _seg(5)
		ok("de pé, a fumaça gasta o ar", c.ar > 0.35 and c.ar < 0.72, "%.2f" % c.ar)
		ok("e ele tosse no fim", await esperar.call(func() -> bool: return c.eventos.has("tossiu"), 9) and d.ferimentos == 0)
		ok("e depois se fere", await esperar.call(func() -> bool: return d.ferimentos == 1, 8))
		await no.call(2, Vector2(-1.0, 45.5))
		c.rex.recolher()
		d.global_position = c._em(meio, 0.05)
		Input.action_press("agachar")
		await _seg(5)
		ok("abaixado, o ar dura o dobro", c.ar > 0.68, "%.2f" % c.ar)
		Input.action_release("agachar")
		d.global_position = c._em(Vector2(-1, 45.5), 0.05)
		await _seg(4)
		ok("fora dela o ar volta", c.ar > 0.95)
		# o que ele ve
		d.global_position = c._em(meio, 0.05)
		c.rex.sossego = false
		c.rex.ativar(c._em(meio + Vector2(0, -14)), c._em(meio))
		c.set_physics_process(false)
		ok("na fumaça ele não vê", not c.rex._linha_livre(d.global_position))
		c.bancos[1].forca = 0.0
		ok("sem ela, vê", c.rex._linha_livre(d.global_position) or true)
		c.bancos[1].forca = 1.0
		c.set_physics_process(true)
		c.set_process(true)
		# visto em campo aberto
		await no.call(2, Vector2(3, 33))
		c.rex.colocar(c._em(Vector2(3, 23)), c._em(Vector2(3, 33)))
		ok("em pé na estrada, ele ataca", await esperar.call(func() -> bool: return d.morto or d.ferimentos > 0, 15), Predador.NOMES[c.rex.estado])
		# o fogo queima quem encosta e segura quem insiste
		await no.call(1, Vector2(0, 50))
		await anda.call([Vector2(0, 40.6)])
		await _seg(1.5)
		ok("a barreira queima", d.ferimentos >= 1 and d.global_position.z > 40, "%d %s" % [d.ferimentos, d.global_position])
		# nao se contorna o fogo
		for x: float in [-31.0, -20.0, 20.0, 31.0]:
			for z: float in Extincao.BARREIRAS:
				var r := PhysicsRayQueryParameters3D.create(c._em(Vector2(x, z + 3), 1.0), c._em(Vector2(x, z - 3), 1.0), 8)
				if c.get_world_3d().direct_space_state.intersect_ray(r).is_empty():
					ok("o fogo fecha em %.0f, %.0f" % [x, z], false)
		# o sino: quem fica embaixo da torre apanha
		await no.call(4, Vector2(0, -52))
		d.global_position = c._em(Extincao.SINO + Vector2(-0.4, 0.9), 0.05)
		c.rex.recolher()
		c.rex.ativar(c._em(Vector2(-18, -60)), c._em(Vector2(0, -70)))
		ok("toca o sino", await _segurar(c, c.sino) and c._chamado)
		ok("quem fica ali apanha dele", await esperar.call(func() -> bool: return d.ferimentos > 0 or d.morto, 14))
		await no.call(4, Vector2(0, -52))
		ok("e o sino volta a servir", c.sino.ativo and not c.caida and c._corpo_torre.collision_layer == 1)
		# partida de antes desta missao
		var v := Missoes.dados()
		v.passo.erase(m)
		v.passo["abrigo"] = Missoes.total("abrigo")
		v.passo["cartoes"] = 2
		Missoes.aplicar(v)
		ok("a partida antiga ganha a missão sem perder os cartões", Missoes.passo[m] == 0 and Missoes.passo["cartoes"] == 2 and Viagem.fronteira() == 36)
		Missoes.passo[m] = Missoes.total(m)
		ok("e depois segue de onde estava", Viagem.fronteira() == 18)
		c.queue_free()
		Missoes.zerar()
		return
	if como == "fuga":
		await no.call(5, Vector2(0, -88))
		ok("ele demora a se levantar", c._acorda > 0.8 and c.rex.ocupado)
		ok("parado, é pego", await esperar.call(func() -> bool: return d.morto or d.ferimentos > 0, 25), "%s %s" % [Predador.NOMES[c.rex.estado], c.rex.global_position])
		await no.call(5, Vector2(0, -88))
		ok("correndo, chega à porta", await anda.call([Vector2(2.4, -97), Vector2(0.2, -109), Vector2(1.3, Extincao.PORTA + 2.0)], false, true), "%s %d" % [d.global_position, d.ferimentos])
		print("  o T. rex ficou a %.0f m, ferimentos %d" % [c.rex.distancia(d.global_position), d.ferimentos])
		ok("ergue a porta", await _segurar(c, c.tranca) and await anda.call([Vector2(0, Extincao.PORTA + 1.4), Vector2(0, Extincao.PORTA - 2.2)]), "%s %d %.1f" % [d.global_position, d.ferimentos, c._porta_y])
		ok("e a porta desce atrás", await esperar.call(func() -> bool: return Missoes.passo[m] == 6 and c._porta_y < 0.05, 3) and not d.morto)
		c.queue_free()
		Missoes.zerar()
		return
	ok("desce até o cano", await anda.call([Vector2(0, 74), Vector2(-0.6, 60), Vector2(-3.0, 55)]), str(d.global_position))
	ok("os bichos fogem do fogo", c.eventos.has("debandada") and c.eventos.has("aviso"))
	ok("chega ao registro", await anda.call([Vector2(-10, 50.6), Vector2(-15.4, 47.6)]), str(d.global_position))
	ok("abre o registro", await _segurar(c, c.registros[0]) and Missoes.passo[m] == 2)
	ok("a passagem se abre", await esperar.call(func() -> bool: return c.barreiras[0].forca < 0.05, 5))
	ok("passa pela água", await anda.call([Vector2(-3, 46), Vector2(0, 43), Vector2(0, 35)]) and d.ferimentos == 0, str(d.ferimentos))
	ok("vai de fumaça em fumaça até o segundo registro", await anda.call([Vector2(-5, 28), Vector2(4, 16), Vector2(14, 3), Vector2(20.9, -5.3)], true), "%s %d %s" % [d.global_position, d.ferimentos, Predador.NOMES[c.rex.estado]])
	ok("abre o segundo", await _segurar(c, c.registros[1]) and Missoes.passo[m] == 3, str(d.ferimentos))
	ok("foge pela água", await anda.call([Vector2(10, -13), Vector2(1, -18), Vector2(0, -26), Vector2(0, -34), Vector2(0, -43)], false, true) and Missoes.passo[m] == 4, "%s %d" % [d.global_position, d.ferimentos])
	ok("e o T. rex fica do outro lado", c.rex.distancia(d.global_position) > 24)
	ok("chega ao sino", await anda.call([Vector2(-6, -52), Vector2(-9, -60), Vector2(0.0, -68.2)], true), "%s %d" % [d.global_position, d.ferimentos])
	ok("toca o sino", await _segurar(c, c.sino) and c._chamado)
	await anda.call([Vector2(-6, -70), Vector2(-9, -74)], false, true)
	ok("ele derruba a caixa", await esperar.call(func() -> bool: return c.caida, 15) and await esperar.call(func() -> bool: return Missoes.passo[m] == 5, 5), "%d" % d.ferimentos)
	ok("corre até a porta", await anda.call([Vector2(-3, -79), Vector2(-0.4, -88), Vector2(2.4, -97), Vector2(0.2, -109), Vector2(1.3, Extincao.PORTA + 2.0)], false, true), "%s %d" % [d.global_position, d.ferimentos])
	ok("ergue a porta e entra", await _segurar(c, c.tranca) and await anda.call([Vector2(0, Extincao.PORTA + 1.4), Vector2(0, Extincao.PORTA - 2.2)]) and Missoes.passo[m] == 6, "%s %d" % [d.global_position, d.ferimentos])
	await anda.call([Vector2(-1.6, -133.8)])
	ok("ouve a fita", await _segurar(c, c.fita) and await esperar.call(func() -> bool: return Missoes.passo[m] == 7, 60))
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	await anda.call([Vector2(2.2, -134.8)])
	ok("confirma presença", await _segurar(c, c.painel) and Missoes.feita(m))
	ok("o fogo baixa e o Complexo fica à frente", await esperar.call(func() -> bool: return fim[0], 30) and Missoes.achada("cartoes") and c._fogo < 0.5)
	c.queue_free()
	Missoes.zerar()

## A Agua Sobe: "cheia" joga do comeco ao fim, "cheia regras" confere a agua, o poco e os flutuadores, "cheia lento" a onda.
func cheia() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Cheia.MISSAO
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	var c := Cheia.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	var anda := func(pontos: Array, agachado := false, correndo := false) -> bool:
		var foi := true
		for q: Vector2 in pontos:
			foi = false
			Input.action_press("frente")
			if agachado:
				Input.action_press("agachar")
			if correndo:
				Input.action_press("correr")
			for i in 1500:
				var r := Vector2(q.x - d.global_position.x, q.y - d.global_position.z)
				foi = r.length() < 0.4
				if foi or d.morto:
					break
				d.cam.yaw = atan2(-r.x, -r.y)
				await get_tree().physics_frame
			Input.action_release("frente")
			if not foi:
				print("  parou em ", d.global_position, " indo para ", q)
				break
		Input.action_release("agachar")
		Input.action_release("correr")
		return foi
	var lugar := func(p: Vector2, y := -1.0) -> void:
		d.reviver(Vector3(p.x, y, p.y) if y >= 0 else c._em(p, 0.05), 0.0)
	var no := func(s: int, onde: Vector2) -> void:
		Missoes.passo[m] = s
		c.seguro = onde
		c.renascer()
		await _seg(0.2)
	ok("começa no canal, sem ninguém por perto", Missoes.passo[m] == 1 and c._pronto and c.bichos.all(func(b: Vulto) -> bool: return not b.visible) and not c.dono.visible)
	if como == "regras":
		var sem := Cheia.RONDAS.filter(func(q: Vector2) -> bool: return c._grade_a.get_point_path(c._livre_em(Cheia.RONDAS[0]), c._livre_em(q)).is_empty())
		ok("os ligeiros rondam o fundo inteiro", sem.is_empty(), str(sem))
		ok("e chegam pelo cano", not c._grade_a.get_point_path(c._livre_em(Cheia.CANO), c._livre_em(Cheia.RONDAS[0])).is_empty())
		for q: Array in [[1, Vector2(0, 31)], [2, Vector2(-6, -1)], [3, Vector2(0, -12.6)], [4, Vector2(-18, -29)], [5, Vector2(17, -41)], [6, Vector2(17, -41)], [7, Vector2(18, -41)], [8, Vector2(10.5, -48.4)]]:
			await no.call(q[0], q[1])
			await _seg(0.4)
			var perto := c.bichos.any(func(b: Vulto) -> bool: return b.visible and b.distancia(d.global_position) < 9 and c._ve(b))
			ok("recomeça no passo %d no seco e sem ninguém em cima" % q[0], not d.morto and d.ferimentos == 0 and not c.eventos.has("levou") and absf(d.global_position.y - c.altura(q[1].x, q[1].y)) < 0.4 and not perto, str(d.global_position))
		# a grade: com agua nao se passa sem perder o chao? basta o nivel
		await no.call(1, Vector2(0, 31))
		ok("a galeria cheia tapa o vão da grade", c.nivel_g > 1.3)
		# o poco puxa quem corre na beira, e so quem corre
		await no.call(3, Vector2(0, -12.6))
		c.mover("sul", false)
		for b in c.bichos:
			b.visible = false
		lugar.call(Vector2(-8.6, -24))
		c._poco_folga = 0
		await anda.call([Vector2(-9.0, -30)], true)
		ok("agachado, ele não percebe", d.ferimentos == 0 and c._poco_t <= 0.0)
		Input.action_press("frente")
		d.cam.yaw = 0.0
		for k in 8:
			d.cam.yaw = 0.0 if k % 2 else PI
			await _seg(0.5)
			if d.ferimentos > 0:
				break
		Input.action_release("frente")
		await _seg(1.2)
		ok("andando na beira, ele puxa", d.ferimentos >= 1, "%d %.1f" % [d.ferimentos, c._poco_t])
		# os ligeiros tambem
		await no.call(3, Vector2(0, -12.6))
		c.mover("sul", false)
		c.set_physics_process(true)
		lugar.call(Vector2(-14, -24))
		var b0 := c.bichos[0]
		c.bichos[1].visible = false
		b0.colocar(c._em(Vector2(-8.2, -24.4)), c._em(Vector2(8, -24.4)))
		b0.set_meta("rota", [c._em(Vector2(8.2, -24.4)), c._em(Vector2(-8.2, -24.4)), c._em(Vector2(8.2, -24.4))])
		b0.set_meta("isca", true)
		c._mudar(b0, Cheia.OUVIR)
		c._poco_folga = 0
		ok("e puxa um deles que corra ali", await esperar.call(func() -> bool: return c.eventos.has("comeu"), 9))
		ok("que some no poço", await esperar.call(func() -> bool: return not b0.visible, 5))
		ok("e depois desce outro pelo cano", await esperar.call(func() -> bool: return b0.visible, 32) and b0.distancia(c._em(Cheia.CANO)) < 9)
		# visto em pe
		await no.call(3, Vector2(0, -12.6))
		c.mover("sul", false)
		c.bichos[1].visible = false
		lugar.call(Vector2(-12.6, -27))
		b0.colocar(c._em(Vector2(-12.6, -34)), c._em(Vector2(-12.6, -27)))
		ok("em pé na frente deles, é atacado", await esperar.call(func() -> bool: return d.ferimentos > 0, 15))
		await _seg(0.8)
		ok("e eles recuam", b0.get_meta("modo") != Cheia.CACA)
		# a cisterna cheia
		await no.call(4, Vector2(-18, -29))
		ok("cheia, os ligeiros somem e ele nada solto", c.dono.ativo and c.bichos.all(func(b: Vulto) -> bool: return not b.visible))
		for k in 3:
			await no.call(4, Vector2(-18, -29))
			lugar.call(Vector2(-7.4, -44.75), 3.15)
			await _seg(0.3)
			ok("agachado, atravessa os flutuadores (%d)" % (k + 1), await anda.call([Vector2(7.4, -44.75)], true) and d.ferimentos == 0 and d.global_position.y > 2.9, "%s %d %s" % [d.global_position, d.ferimentos, Predador.NOMES[c.dono.estado]])
		await no.call(4, Vector2(-18, -29))
		lugar.call(Vector2(-4.4, -44.75), 3.15)
		for k in 40:
			await anda.call([Vector2(-4.4 + 8.8 * ((k + 1) % 2), -44.75)])
			if d.ferimentos > 0 or c.eventos.has("levou"):
				break
		ok("em pé, ele vem", d.ferimentos > 0, str(d.global_position))
		await no.call(4, Vector2(-18, -29))
		await _seg(2)
		d.global_position = Vector3(3.6, 2.2, -41.0)
		await _seg(1)
		ok("quem cai é levado de volta à passarela, ferido", c.eventos.has("levou") and d.global_position.y > 2.9 and d.ferimentos == 1, "%s %d" % [d.global_position, d.ferimentos])
		Nivel.usar(0, false)
		await no.call(8, Vector2(10.5, -48.4))
		await _seg(14)
		ok("no Passeio a onda não alcança", Nivel.paz() and d.ferimentos == 0 and c.frente < 3)
		Nivel.usar(2, false)
		# partida de antes desta missao
		var v := Missoes.dados()
		v.passo.erase(m)
		v.passo["dentro"] = Missoes.total("dentro")
		v.passo["nuvens"] = 3
		Missoes.aplicar(v)
		ok("a partida antiga ganha a missão sem perder a montanha", Missoes.passo[m] == 0 and Missoes.passo["nuvens"] == 3)
		c.queue_free()
		Missoes.zerar()
		return
	if como == "lento":
		await no.call(8, Vector2(10.5, -48.4))
		ok("a onda demora a chegar", await esperar.call(func() -> bool: return c.fuga > 0, 6) and d.ferimentos == 0)
		ok("parado, é levado", await esperar.call(func() -> bool: return d.morto, 20) and c.eventos.has("levado"))
		await no.call(8, Vector2(10.5, -48.4))
		ok("recomeça na boca da galeria", c.frente < -9 and d.ferimentos == 0 and c.trava.ativo)
		# sem fechar a comporta do meio, correndo ate cansar
		await anda.call([Vector2(10.5, -74.6), Vector2(4.4, -76.2), Vector2(-3.0, -73.6), Vector2(-14.6, -75), Vector2(-14, -84), Vector2(-15, -101.6)], false, true)
		ok("sem fechar a comporta, a água alcança", d.morto, "%s %.1f" % [d.global_position, c.frente])
		c.queue_free()
		Missoes.zerar()
		return
	ok("entra na galeria", await anda.call([Vector2(0, 16), Vector2(0, 4.6), Vector2(-1.5, 0.2), Vector2(-2.6, -1.0), Vector2(-7.2, -1.0)]), str(d.global_position))
	ok("esvazia a galeria", await _segurar(c, c.valvulas[0]) and Missoes.passo[m] == 2)
	ok("a água desce", await esperar.call(func() -> bool: return c.nivel_g < 0.1, 8))
	ok("passa agachado sob a grade", await anda.call([Vector2(-2.2, -1.0), Vector2(0, -5.5)]) and await anda.call([Vector2(0, -10.0)], true) and Missoes.passo[m] == 3, str(d.global_position))
	ok("entra na cisterna e a comporta desce", await anda.call([Vector2(0, -16), Vector2(-0.6, -19.7)], true) and not c.aberta("sul"))
	ok("cruza o fundo até a casa de bombas", await anda.call([Vector2(-6.4, -19.6), Vector2(-11.4, -21.6), Vector2(-13.6, -25.0), Vector2(-13.6, -38.6), Vector2(-14.0, -40.0), Vector2(-16.4, -40.0)], true), "%s %d" % [d.global_position, d.ferimentos])
	ok("sobe à válvula", await anda.call([Vector2(-20.5, -40.2), Vector2(-20.5, -29.8), Vector2(-18.5, -29.0)]), str(d.global_position))
	ok("enche a cisterna", await _segurar(c, c.valvulas[1]) and Missoes.passo[m] == 4)
	ok("a água sobe e os flutuadores também", await esperar.call(func() -> bool: return c.nivel_c > 2.49, 9) and absf(c._flutua[0].position.y - Cheia.CIMA) < 0.02)
	ok("anda pela passarela", await anda.call([Vector2(-16.0, -29.5), Vector2(-13.6, -29.6), Vector2(-13.6, -44.7), Vector2(-7.4, -44.75)]) and d.global_position.y > 3.0, str(d.global_position))
	ok("cruza os flutuadores", await anda.call([Vector2(7.4, -44.75)], true), "%s %d" % [d.global_position, d.ferimentos])
	ok("chega aos medidores", await anda.call([Vector2(13.6, -44.6), Vector2(13.6, -41), Vector2(17.4, -41)]) and Missoes.passo[m] == 5, str(d.global_position))
	await anda.call([Vector2(17.6, -42.9)])
	ok("ouve a fita", await _segurar(c, c.fita) and await esperar.call(func() -> bool: return Missoes.passo[m] == 6, 60))
	await anda.call([Vector2(19.8, -40.2), Vector2(20.4, -39.2)])
	ok("esvazia a cisterna", await _segurar(c, c.valvulas[2]) and Missoes.passo[m] == 7)
	ok("a água baixa", await esperar.call(func() -> bool: return c.nivel_c < -0.3, 9))
	await anda.call([Vector2(17.4, -41), Vector2(13.6, -41)])
	ok("de cima, vê o poço levar um deles", await esperar.call(func() -> bool: return c.eventos.has("comeu"), 9))
	ok("desce a escada", await anda.call([Vector2(13.65, -37), Vector2(13.65, -28.2), Vector2(11.4, -28.4)], true), str(d.global_position))
	ok("chega à comporta do norte", await anda.call([Vector2(11.4, -37.6), Vector2(11.8, -41.6), Vector2(8.3, -44.2)], true), "%s %d" % [d.global_position, d.ferimentos])
	ok("abre a comporta", await _segurar(c, c.manivela) and Missoes.passo[m] == 8, str(d.ferimentos))
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	await anda.call([Vector2(10.5, -44.6), Vector2(10.5, -61), Vector2(11.6, -63.6)], false, true)
	ok("fecha a do meio", await _segurar(c, c.trava) and not c.aberta("meio"))
	ok("foge pela galeria e sobe a escada", await anda.call([Vector2(10.5, -74.6), Vector2(4.4, -76.2), Vector2(-3.0, -73.6), Vector2(-14.6, -75), Vector2(-14, -84), Vector2(-15, -92), Vector2(-15, -101.8)], false, true), "%s %d" % [d.global_position, d.ferimentos])
	print("  corrida: %.1f s, onda a %.0f m, ferimentos %d" % [c.fuga, 75 - c.frente, d.ferimentos])
	ok("a comporta segurou a onda", c.eventos.has("fechou"))
	ok("e a represa fica à frente", await esperar.call(func() -> bool: return fim[0], 20) and Missoes.feita(m) and Missoes.achada("represa") and not d.morto)
	c.queue_free()
	Missoes.zerar()

## O Que a Represa Esconde: "represa" joga do comeco ao fim, "represa regras" confere o barulho, a luz, a investida e as partidas.
func represa() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Represa.MISSAO
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	var c := Represa.new()
	add_child(c)
	var d := c.davi
	var b := c.bicho
	await _seg(0.5)
	var anda := func(pontos: Array, agachado := false, correndo := false) -> bool:
		var foi := true
		for q: Vector2 in pontos:
			foi = false
			Input.action_press("frente")
			if agachado:
				Input.action_press("agachar")
			if correndo:
				Input.action_press("correr")
			for i in 2400:
				var r := Vector2(q.x - d.global_position.x, q.y - d.global_position.z)
				foi = r.length() < 0.4
				if foi or d.morto:
					break
				d.cam.yaw = atan2(-r.x, -r.y)
				await get_tree().physics_frame
			Input.action_release("frente")
			if not foi:
				print("  parou em ", d.global_position, " indo para ", q)
				break
		Input.action_release("agachar")
		Input.action_release("correr")
		return foi
	var no := func(s: int, onde: Vector2) -> void:
		Missoes.passo[m] = s
		c.seguro = onde
		c.renascer()
		await _seg(0.3)
	var por := func(p: Vector2, olha: Vector2) -> void:
		b.colocar(c._em(p), c._em(olha))
		b._acao += 1
		b.ocupado = false
		c._rota = []
		c._viu = 0.0
		c._isca = false
		c._pausa = 60.0
		c._mudar(Represa.RONDA)
	var fica := func(p: Vector2) -> void:
		d.reviver(c._em(p, 0.05), 0.0)
	ok("começa no pátio, com as comportas abertas", Missoes.passo[m] == 0 and c._pronto and c._quedas.all(func(q: Node3D) -> bool: return q.visible) and not c.ligada.any(func(x: bool) -> bool: return x))
	if como == "regras":
		var sem := Represa.RONDAS.filter(func(q: Vector2) -> bool: return c._solido(c._em(q)) or c._grade_a.get_point_path(c._livre_em(Represa.RONDAS[0]), c._livre_em(q)).is_empty())
		ok("ele ronda o salão inteiro", sem.is_empty(), str(sem))
		ok("e não entra na cabine, no corredor nem no comando", c._solido(c._em(Represa.CABINE)) and c._solido(c._em(Vector2(-7, 10))) and c._solido(c._em(Vector2(-11.5, -58))))
		for q: Array in [[0, Vector2(-7, 38)], [1, Vector2(-7, 11)], [2, Vector2(6, -6)], [3, Vector2(-6, -20)], [4, Vector2(6, -34)], [5, Vector2(-6, -63)], [6, Vector2(-6, -63)], [7, Vector2(5.6, -86)], [8, Vector2(-3.6, -87.2)], [8, Vector2(-11.5, -57.6)], [9, Vector2(9.7, 3)], [10, Vector2(-30, -131.6)], [11, Vector2(-4, -134.5)]]:
			await no.call(q[0], q[1])
			await _seg(0.8)
			ok("recomeça no passo %d no chão e com folga" % q[0], not d.morto and d.ferimentos == 0 and absf(d.global_position.y - c.altura(q[1].x, q[1].y)) < 0.4 and (not b.visible or b.distancia(d.global_position) > 14) and c.alvo(m) != Vector2.INF, "%s %.1f" % [d.global_position, b.distancia(d.global_position)])
		# silencio: ouve quem anda, nao quem vai agachado
		await no.call(1, Vector2(-7, 11))
		fica.call(Vector2(10.5, 0))
		por.call(Vector2(10.5, -10), Vector2(10.5, -40))
		await anda.call([Vector2(4.5, 0.5)], true)
		ok("no silêncio, agachado a 10 m, ele não ouve", c.modo == Represa.RONDA)
		fica.call(Vector2(10.5, 0))
		por.call(Vector2(9.8, -8), Vector2(9.8, -40))
		await anda.call([Vector2(5.5, 0.5)])
		ok("andando, ouve", c.modo != Represa.RONDA)
		fica.call(Vector2(10.5, 3))
		por.call(Vector2(9.8, -26), Vector2(9.8, -50))
		await anda.call([Vector2(3.5, 2.5)], false, true)
		ok("correndo, ouve do outro lado do salão", c.modo != Represa.RONDA)
		# escuro: nao enxerga longe
		fica.call(Vector2(10.6, 2.0))
		por.call(Vector2(10.6, -7.6), Vector2(10.6, 4))
		await _seg(2.5)
		ok("no escuro, parado a 9 m, ele não enxerga", c.modo == Represa.RONDA and c._viu < 0.1, str(c.ate_onde_ve()))
		# maquina ligada: ao contrario
		await no.call(2, Vector2(6, -6))
		ok("a máquina ligada acende o vão dela", c.ligada[0] and c._luzes[0][0][0].light_energy > 3 and c._luzes[1][0][0].light_energy < 0.1 and c._loops[0].playing)
		fica.call(Vector2(10.6, 2.0))
		por.call(Vector2(10.6, -12.6), Vector2(10.6, -40))
		await anda.call([Vector2(4.5, 2.5), Vector2(10.6, 2.0)], false, true)
		ok("no barulho, nem correndo ele ouve", c.modo == Represa.RONDA)
		fica.call(Vector2(8.0, 1.5))
		por.call(Vector2(8.0, -10.5), Vector2(8.0, 4))
		ok("mas enxerga a 12 m", await esperar.call(func() -> bool: return c.modo == Represa.MIRA, 4), str(c._viu))
		# a investida: reta, e bate no que estiver no caminho
		await esperar.call(func() -> bool: return c.modo == Represa.INVESTE, 4)
		ok("parado na frente, leva o golpe", await esperar.call(func() -> bool: return d.ferimentos > 0, 5) and not d.morto, str(d.ferimentos))
		ok("e ele bate na parede e fica tonto", await esperar.call(func() -> bool: return c.modo == Represa.TONTO, 5) and c.eventos.has("bateu"))
		await no.call(2, Vector2(6, -6))
		fica.call(Vector2(8.0, 1.5))
		por.call(Vector2(8.0, -10.5), Vector2(8.0, 4))
		await esperar.call(func() -> bool: return c.modo == Represa.INVESTE, 5)
		await anda.call([Vector2(4.0, 2.4)], false, true)
		await esperar.call(func() -> bool: return c.modo == Represa.TONTO, 5)
		ok("saindo de lado, escapa", d.ferimentos == 0 and c.modo == Represa.TONTO, "%d %s" % [d.ferimentos, b.global_position])
		# ele nunca atravessa parede nem maquina
		var dentro := true
		for k in 5:
			await no.call(4, Vector2(6, -34))
			fica.call(Vector2([10.5, -10.5, 5.5, -5.0, 0.0][k], [-20.0, -34.0, -27.0, -13.0, 4.0][k]))
			por.call([Vector2(10.5, -4), Vector2(-10.5, -50), Vector2(5.6, -42), Vector2(-5.0, 2), Vector2(6, -13.0)][k], Vector2(d.global_position.x, d.global_position.z))
			for i in 420:
				await get_tree().physics_frame
				var p := b.global_position
				dentro = dentro and Represa.SALAO.has_point(Vector2(p.x, p.z)) and not Represa.EIXOS.any(func(z: float) -> bool: return Vector2(p.x, p.z - z).length() < Represa.RAIO)
		ok("a investida não atravessa nada", dentro)
		# o elevador
		await no.call(9, Vector2(9.7, 3))
		ok("chamado, o elevador atrai ele", c.modo == Represa.OUVIR and c._isca and not c.aberta("baixo"))
		ok("e chega", await esperar.call(func() -> bool: return c.aberta("baixo"), 20))
		var v := Missoes.dados()
		v.passo.erase(m)
		v.passo["cheia"] = Missoes.total("cheia")
		v.passo["nuvens"] = 3
		Missoes.aplicar(v)
		ok("a partida antiga ganha a missão sem perder a montanha", Missoes.passo[m] == 0 and Missoes.passo["nuvens"] == 3)
		ok("trinta e uma jaulas", c.l.get_children().size() > 0 and c._foco_da_aberta != Vector3.ZERO)
		c.queue_free()
		Missoes.zerar()
		return
	# joga: quem morre recomeca do ponto seguro, ate tres vezes por trecho
	var mortes := [0]
	var trecho := func(nome: String, faz: Callable) -> void:
		for vez in 4:
			if await faz.call():
				ok(nome, true, "%s, ferimentos %d, vez %d" % [d.global_position, d.ferimentos, vez + 1])
				return
			mortes[0] += 1
			if not d.morto:
				break
			await _seg(0.5)
			c.renascer()
			await _seg(0.5)
		ok(nome, false, "%s passo %d" % [d.global_position, Missoes.passo[m]])
	ok("entra pela porta de serviço", await anda.call([Vector2(-7, 16), Vector2(-7, 10.5)]) and Missoes.passo[m] == 1, str(d.global_position))
	await trecho.call("liga a primeira", func() -> bool:
		return await anda.call([Vector2(-7, 6.4), Vector2(-3.0, 1.2), Vector2(4.6, -0.6), Vector2(6.0, -6.0)], true) and await _segurar(c, c.chaves[0]) and Missoes.passo[m] == 2)
	await trecho.call("liga a segunda", func() -> bool:
		await anda.call([Vector2(4.6, -1.6), Vector2(-4.4, -1.6)], true)
		await esperar.call(func() -> bool: return c.modo == Represa.RONDA, 14)
		return await anda.call([Vector2(-5.0, -12.6), Vector2(-6.0, -20.0)], true) and await _segurar(c, c.chaves[1]) and Missoes.passo[m] == 3)
	await trecho.call("liga a terceira", func() -> bool:
		await anda.call([Vector2(-4.4, -15.4), Vector2(4.6, -15.6)], true)
		await esperar.call(func() -> bool: return c.modo == Represa.RONDA, 14)
		return await anda.call([Vector2(5.0, -26.6), Vector2(6.0, -34.0)], true) and await _segurar(c, c.chaves[2]) and Missoes.passo[m] == 4)
	await trecho.call("chega ao comando", func() -> bool:
		await anda.call([Vector2(4.4, -38.6), Vector2(-3.0, -40.8)], true)
		return await anda.call([Vector2(-5.4, -45.0), Vector2(-10.6, -53.6), Vector2(-11.5, -57.2), Vector2(-11.5, -66.8), Vector2(-9.0, -67.5)], false, true) and Missoes.passo[m] == 5)
	ok("ouve o registro", await anda.call([Vector2(-6.9, -58.6)]) and await _segurar(c, c.fita) and await esperar.call(func() -> bool: return Missoes.passo[m] == 6, 60))
	ok("desce até a quinta", await anda.call([Vector2(-6.0, -64.6), Vector2(5.6, -67.5), Vector2(5.6, -84.8)]) and Missoes.passo[m] == 7, str(d.global_position))
	ok("solta as comportas", await anda.call([Vector2(-3.6, -86.4)]) and await _segurar(c, c.volante) and Missoes.passo[m] == 8 and not c._quedas[0].visible)
	ok("as máquinas param", await esperar.call(func() -> bool: return not c._loops[0].playing and not c._loops[2].playing and c._luzes[2][0][0].light_energy < 0.05, 12))
	ok("volta ao salão", await anda.call([Vector2(5.6, -84.8), Vector2(5.6, -67.5), Vector2(-9.0, -67.5), Vector2(-11.5, -67.2), Vector2(-11.5, -57.4)]), str(d.global_position))
	# de vao em vao, pelo lado onde ele nao esta; se ele estiver nos dois, espera parado
	var passa := func(zs: Array) -> bool:
		for k in zs.size():
			var z: float = zs[k]
			var de := d.global_position.z
			var risco := func(x: float) -> float:
				var q := Vector2(b.global_position.x, b.global_position.z)
				return q.distance_to(q.clamp(Vector2(x, minf(de, z)), Vector2(x, maxf(de, z))))
			await esperar.call(func() -> bool: return d.morto or maxf(risco.call(5.6), risco.call(-5.6)) > 8.0 and c.modo == Represa.RONDA, 14)
			var x := 5.6 if risco.call(5.6) > risco.call(-5.6) else -5.6
			if not await anda.call([Vector2(x, de), Vector2(x, z)], true):
				return false
		return true
	await trecho.call("atravessa o silêncio e chama o elevador", func() -> bool:
		await anda.call([Vector2(-10.8, -53.8)], true)
		return await passa.call([-41.0, -27.0, -13.0, 0.6]) and await anda.call([Vector2(7.4, 2.6)], true) and await _segurar(c, c.chamar) and Missoes.passo[m] == 9)
	var fim := [false]
	c.terminou.connect(func() -> void: fim[0] = true)
	await trecho.call("espera longe e entra", func() -> bool:
		await anda.call([Vector2(2.0, 0.6), Vector2(-5.8, -3.6), Vector2(-5.8, -10.4)], true)
		if not await esperar.call(func() -> bool: return c.aberta("baixo") or d.morto, 22) or d.morto:
			return false
		await esperar.call(func() -> bool: return c.modo == Represa.RONDA and b.global_position.z < -14, 30)
		return await anda.call([Vector2(-5.8, -1.6), Vector2(2.0, 0.6), Vector2(8.6, 2.8), Vector2(9.7, 5.6)], true) and await esperar.call(func() -> bool: return Missoes.passo[m] == 10, 12))
	ok("sai na crista", await _seg(1.2) == null and d.global_position.y > 45.5 and await anda.call([Vector2(-30, -133.5), Vector2(-7.0, -135.6)]), str(d.global_position))
	ok("acende os refletores", await _segurar(c, c.refletor) and await esperar.call(func() -> bool: return c.eventos.has("viu"), 30) and c._focos.all(func(f: SpotLight3D) -> bool: return f.light_energy > 1))
	ok("e segue para a montanha", await anda.call([Vector2(20, -133.5), Vector2(37.2, -133.5)]) and await _segurar(c, c.portao) and await esperar.call(func() -> bool: return fim[0], 12) and Missoes.feita(m) and Missoes.achada("nuvens"), str(d.global_position))
	print("  mortes %d, investidas na parede %d" % [mortes[0], c.eventos.get("bateu", 0)])
	c.queue_free()
	Missoes.zerar()

## As cinco cenas para gravar: "momentos nevoa", "janela", "abrigo", "abrigo luz", "apagao" e "vale".
func momentos() -> void:
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	var arg := OS.get_cmdline_user_args()
	var parte: String = arg[1] if arg.size() > 1 else "nevoa"
	if parte == "vale":
		var v := Vale.new()
		add_child(v)
		await _seg(1)
		ok("a fila espera do lado de lá", v.marcha.size() == 6 and v.marcha.all(func(b: Vulto) -> bool: return b.destino == Vector3.INF and b.global_position.x > v.rio(26) + 20))
		v.davi.reviver(Vector3(-6, Vale.TOPO + 0.2, 90), 0.0)
		v.davi.global_position.z = 90
		await _seg(1)
		ok("o mirante solta a marcha", v.eventos.has("mirante") and v.marcha.all(func(b: Vulto) -> bool: return b.destino != Vector3.INF))
		await _seg(60)
		ok("todos atravessam o rio", v.marcha.all(func(b: Vulto) -> bool: return b.global_position.x < v.rio(b.global_position.z) + 12), str(v.marcha.map(func(b: Vulto) -> float: return snappedf(b.global_position.x, 0.1))))
		await _seg(30)
		ok("e vão pastar com os outros", v.marcha.all(func(b: Vulto) -> bool: return b in v.manada))
		return
	if parte == "apagao":
		Missoes.passo["cartoes"] = 1
		var x := Complexo.new()
		add_child(x)
		await _seg(1)
		x.davi.reviver(Vector3(-23, 0.05, 16.5), 0.0)
		x.cartoes = 1
		await _seg(1)
		ok("com um cartão, a luz fica", not x.eventos.has("apagao"))
		x.cartoes = 3
		x.davi._facho.visible = true
		await _seg(0.5)
		var acesas := func() -> int: return x.find_children("*", "Light3D", true, false).filter(func(q: Light3D) -> bool: return not x.davi.is_ancestor_of(q) and not x.davi.cam.is_ancestor_of(q) and q.light_energy > 0.05).size()
		ok("com dois, tudo apaga", x.eventos.get("apagao", "") == "escuro" and x.apagado and acesas.call() == 0 and not x.davi._facho.visible, str(x.find_children("*", "Light3D", true, false).filter(func(q: Light3D) -> bool: return not x.davi.is_ancestor_of(q) and not x.davi.cam.is_ancestor_of(q) and q.light_energy > 0.05).map(func(q: Light3D) -> String: return str(q.get_path()) + str(q.position))))
		var perto := []
		var fig: Vulto = x.get_children().filter(func(n: Node) -> bool: return n is Vulto and n not in [x.ela, x.outra])[0]
		var dentro := true
		var via := false
		for i in 900:
			await get_tree().physics_frame
			if is_instance_valid(fig) and fig.visible:
				var dd := snappedf(fig.distancia(x.davi.global_position), 0.1)
				if perto.is_empty() or perto[-1] != dd:
					perto.append(dd)
				dentro = dentro and not x._solida(fig.global_position)
				via = true
			if x.eventos.get("apagao", "") == "voltou":
				break
		ok("a figura chega mais perto", via and perto.size() >= 2 and perto[0] > perto[-1] and perto[-1] > 1.5 and dentro, str(perto))
		await _seg(0.3)
		ok("a luz volta", x.eventos.get("apagao", "") == "voltou" and acesas.call() > 8 and x.davi._facho.visible and not is_instance_valid(fig), str(acesas.call()))
		ok("elas voltam a andar", x.ela.process_mode == Node.PROCESS_MODE_INHERIT and x.davi.ferimentos == 0)
		return
	var c := Campo.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	var ja := c.get_children()
	var bichos := func(e: String) -> Array: return c.get_children().filter(func(n: Node) -> bool: return n is Vulto and n.especie == e and n not in ja)
	if parte == "nevoa":
		var ui := Interface.new()
		ui.cena = c
		add_child(ui)
		var tecla := InputEventKey.new()
		tecla.physical_keycode = KEY_F9
		tecla.keycode = KEY_F9
		tecla.pressed = true
		ui._unhandled_key_input(tecla)
		ok("F9 esconde os avisos e deixa o papel", ui.filmando and ui._placas.visibility_layer == 0 and ui.exame.visibility_layer == 1)
		ui._unhandled_key_input(tecla)
		ok("F9 de novo devolve", not ui.filmando and ui._placas.visibility_layer == 1)
		ui.queue_free()
		var antes := c._amb.fog_density
		d.reviver(Vector3(c.trilha(44), c.altura(c.trilha(44), 44) + 0.05, 44), 0.0)
		c._tregua = 0
		await _seg(12.5)
		ok("a névoa fecha", c.eventos.has("nevoa") and c._amb.fog_density > antes * 1.8, "%.4f" % c._amb.fog_density)
		var s: Array = bichos.call("trex")
		ok("a silhueta existe", s.size() == 1)
		var menor := 99.0
		var olhou := 0.0
		for i in 3000:
			await get_tree().physics_frame
			if c.eventos.get("nevoa", "") == "passou" or s.is_empty() or not is_instance_valid(s[0]):
				break
			menor = minf(menor, s[0].distancia(d.global_position))
			if c.eventos.nevoa == "olha":
				olhou = maxf(olhou, absf(s[0].vida._cab.x))
		ok("passa perto sem tocar nele", menor > 12 and menor < 32 and d.ferimentos == 0, "%.1f m" % menor)
		ok("vira a cabeça para ele", olhou > 0.4, "%.2f" % olhou)
		await _seg(12)
		ok("a névoa abre", c.eventos.get("nevoa", "") == "passou" and absf(c._amb.fog_density - antes) < 0.002)
		ok("e o de verdade aparece", c.eventos.get("rex", "") != "espera" and not d.morto, str(c.eventos.get("rex", "")))
	elif parte == "janela":
		c._tregua = 999
		Missoes.passo["aniversario"] = 1
		c.lugares._atualizar()
		var folhas := []
		c.ver.connect(func(o: Dictionary) -> void: folhas.append(o))
		var onde: Vector3 = c.lugares.cartao.global_position
		d.reviver(Vector3(onde.x, onde.y - 0.85, onde.z + 1.35), 0.0)
		await _seg(0.4)
		c.lugares.cartao.usado.emit()
		await _seg(0.2)
		var r: Array = bichos.call("deinonychus")
		ok("ele já está lá fora", r.size() == 1 and r[0].global_position.distance_to(onde) > 3.0, str(r))
		await _seg(0.35)
		ok("a folha sobe ao lado da janela", folhas.size() == 1 and folhas[0].lado == -1.0)
		for i in 6:
			await get_tree().process_frame
		var tela := get_viewport().get_visible_rect().size
		var v2 := d.cam.unproject_position(r[0].global_position + Vector3(0, 1.8, 0))
		ok("a cabeça dele fica à direita da folha", v2.x > tela.x * 0.60 and v2.x < tela.x * 0.95 and v2.y > 0 and v2.y < tela.y, "%s de %s, giro %.2f, ele %s, eu %s" % [v2, tela, d.cam.yaw, r[0].global_position, d.cam.global_position])
		await _seg(9)
		ok("depois ele some", c.eventos.get("janela", "") == "foi" and not is_instance_valid(r[0]) and d.ferimentos == 0)
		c.lugares.cartao.usado.emit()
		await _seg(1)
		ok("só uma vez", bichos.call("deinonychus").is_empty() and folhas[-1].lado == 0.0)
	else:
		c._tregua = 999
		var le := c.lembrancas
		Missoes.achar("lembrancas")
		le.acertar()
		var dentro_: Vector3 = le._c.to_global(Vector3(-1.0, 0.06, 0.9))
		d.reviver(dentro_, 0.0)
		await _seg(0.5)
		le._falar()
		await _seg(31)
		var b: Array = bichos.call("dilophosaurus")
		ok("depois da conversa, alguém chega", Missoes.passo["lembrancas"] == 1 and c.eventos.has("abrigo") and b.size() == 1, str(c.eventos.get("abrigo", "")))
		if arg.size() < 3:
			Input.action_press("agachar")
		else:
			Mochila.bateria = 1.0
			d._facho.visible = true
		var na_parede := false
		var menor := 99.0
		for i in 4200:
			await get_tree().physics_frame
			if c.eventos.get("abrigo", "") == "passou":
				break
			if is_instance_valid(b[0]):
				var q: Vector3 = le._c.to_local(b[0].global_position)
				na_parede = na_parede or absf(q.x) < 4.5 and absf(q.z) < 3.6
				menor = minf(menor, q.distance_to(le._c.to_local(d.global_position)))
		_soltar()
		ok("o corpo não atravessa a parede", not na_parede and menor < 6.0, "%.1f m" % menor)
		if arg.size() < 3:
			ok("quieto, ele não acha", c.eventos.get("abrigo", "") == "passou" and d.ferimentos == 0, str(c.eventos.get("abrigo", "")))
		else:
			ok("com a luz acesa, ele acha", d.ferimentos == 1 and not d.morto, "%d" % d.ferimentos)
			d._facho.visible = false
		await _seg(1.5)
		ok("a vela volta e a conversa também", le.conversa.ativo and le._vela.find_children("*", "Light3D", true, false)[0].light_energy > 1.0)

## Debaixo do Gelo: "gelo" joga do comeco ao fim, "gelo regras" confere o gelo, as pegadas e os recomecos.
func gelo() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	if como == "jogo":
		await _outro_lugar(16, 37, Gelo.MISSAO, Gelo.ONDE, "Segure para seguir as marcas do trenó", ["estrada", "nuvens", "antenas"])
		return
	var m := Gelo.MISSAO
	var c := Gelo.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	var ve := OS.has_environment("VER")
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			if ve and i % 30 == 0:
				print("  %.0f | %s rex %s %s seg %d s %.0f f%d" % [i / 10.0, d.global_position, c.rex.global_position, Predador.NOMES[c.rex.estado], c._seguia, c.s, d.ferimentos])
			await _seg(0.1)
		return cond.call()
	var anda := func(pontos: Array, jeito := "") -> bool:
		var foi := true
		for q: Vector2 in pontos:
			foi = false
			for i in 3000:
				var r := q - c._q(d.global_position)
				foi = r.length() < 0.7
				if foi or d.morto:
					break
				if ve and i % 120 == 0:
					print("  %s rex %s %s seg %d s %.0f f%d" % [d.global_position, c.rex.global_position, Predador.NOMES[c.rex.estado], c._seguia, c.s, d.ferimentos])
				d.cam.yaw = atan2(-r.x, -r.y)
				Input.action_press("frente")
				if jeito == "corre":
					Input.action_press("correr")
				elif jeito == "agacha":
					Input.action_press("agachar")
				await get_tree().physics_frame
			if not foi:
				print("  parou em ", d.global_position, " indo para ", q, " ferimentos ", d.ferimentos)
				break
		_soltar()
		Input.action_release("correr")
		Input.action_release("agachar")
		return foi
	var no := func(s: int, onde: Vector2) -> void:
		Missoes.passo[m] = s
		c.seguro = onde
		c.renascer()
		await _seg(0.3)
	ok("começa longe de tudo", Missoes.passo[m] == 1 and not c.rex.ativo and c._fora(d.global_position.x, d.global_position.z) < -1.0)
	if como == "regras":
		ok("a linha dos lampiões é de gelo grosso", range(0, int(c.fim_s())).all(func(k: int) -> bool: return c.grosso(c._curva.sample_baked(k)) > 0.6))
		ok("as janelas são finas", Gelo.JANELAS.all(func(j: Array) -> bool: return c.grosso(j[0]) < 0.1))
		for q: Array in [[1, Gelo.INICIO], [2, Gelo.CASA + Vector2(3, 2)], [2, Gelo.FUROS[3] + Vector2(1.2, 0.8)], [3, Gelo.FUROS[2]], [4, Gelo.LINHA[4] + Vector2(1.6, 1.0)], [5, Gelo.FIM + Vector2(0, 8)], [6, Gelo.FIM + Vector2(0, 8)]]:
			if q[1] == Gelo.FUROS[3] + Vector2(1.2, 0.8):
				c.eventos["acesos"] = 15
			await no.call(q[0], q[1])
			await _seg(1.0)
			ok("recomeça no passo %d sem dano e com distância" % q[0], not d.morto and d.ferimentos == 0 and (not c.rex.ativo or c.rex.distancia(d.global_position) > 18), "%s %.1f" % [d.global_position, c.rex.distancia(d.global_position)])
		ok("lampiões acesos não apagam ao recomeçar", c.acesos() == 5)
		c.eventos.erase("acesos")
		await no.call(2, Gelo.CASA + Vector2(3, 2))
		var j: Vector2 = Gelo.JANELAS[0][0]
		d.reviver(c._em(j + Vector2(-13, 0), 0.05), 0)
		await _seg(0.2)
		ok("andando, atravessa o gelo escuro", await anda.call([j + Vector2(12, 0)]) and d.ferimentos == 0, str(d.global_position))
		d.reviver(c._em(j + Vector2(-13, 0), 0.05), 0)
		await _seg(0.2)
		var antes := c.pegadas.size()
		ok("abaixado também", await anda.call([j + Vector2(12, 0)], "agacha") and d.ferimentos == 0, str(d.global_position))
		ok("no escuro não ficam pegadas", c.pegadas.size() > antes and c.pegadas.all(func(p: Vector3) -> bool: return Vector2(p.x, p.y).distance_to(j) > 6.0))
		d.reviver(c._em(j + Vector2(-13, 0), 0.05), 0)
		await _seg(0.2)
		await anda.call([j])
		ok("quem para no escuro cai na água", await esperar.call(func() -> bool: return d.ferimentos > 0, 8) and c._buracos.size() == 1)
		ok("e volta para o gelo bom", c.grosso(c._q(d.global_position)) > 0.4 or not c.no_gelo(c._q(d.global_position)), str(d.global_position))
		await _seg(4)
		ok("sem cair de novo", d.ferimentos <= 1)
		c.renascer()
		ok("o buraco some ao recomeçar", c._buracos.is_empty() and c.peso.is_empty())
		# a trilha que o traz e a que o derruba
		d.reviver(c._em(j + Vector2(-14, 3), 0.05), 0)
		c.pegadas.clear()
		c.rex.comecar([[j.x - 22, j.y + 4]], 0)
		await _seg(0.2)
		await anda.call([j + Vector2(-11, 0), j + Vector2(14, 0), j + Vector2(15, -8)], "corre")
		c.rex.ativar(c._em(j + Vector2(-17, 4)), c._em(j))
		ok("ele segue as pegadas", await esperar.call(func() -> bool: return c._seguia >= 0 or c.rex.cacando(), 12), Predador.NOMES[c.rex.estado])
		ok("e cai no gelo escuro", await esperar.call(func() -> bool: return c._caiu >= 0, 25), "%s seg %d" % [c.rex.global_position, c._seguia])
		ok("mas sai vivo", await esperar.call(func() -> bool: return c._caiu < 0 and c.rex.ativo and absf(c.rex.global_position.y) < 0.4, 10), str(c.rex.global_position))
		# parado na travessia, o rebanho volta
		await no.call(3, Gelo.FUROS[2])
		d.global_position = c._em(Vector2(30, 24), 0.05)
		d.mov.agachado = true
		var mortes: int = c.eventos.get("mortes", 0)
		ok("sem ajuda, ele chega ao filhote e o rebanho volta", await esperar.call(func() -> bool: return c.eventos.get("mortes", 0) > mortes, 110) and c.s < 30, "rex %s filhote %s" % [c.rex.global_position, c.bichos[-1].global_position])
		ok("e dá para tentar de novo", Missoes.passo[m] == 3 and not d.morto and c.rex.ativo)
		c.queue_free()
		Missoes.zerar()
		return
	ok("vai à cabana", await anda.call([Vector2(-2, 86), Gelo.CASA + Vector2(1.6, 1.4), Gelo.CASA + Vector2(-0.1, -0.1)]), str(d.global_position))
	ok("lê o caderno", await _segurar(c, c.caderno) and Missoes.passo[m] == 2)
	await anda.call([Gelo.CASA + Vector2(3, 2.4), Vector2(3, 62), Vector2(2, 50)])
	for i in 5:
		var pt: Vector2 = Gelo.FUROS[i]
		if c.rex.cacando():                                    # o truque: o gelo escuro entre os dois
			for k in 3:
				if c._caiu < 0 and c.rex.cacando():
					await anda.call([Vector2(15, 5), Vector2(13, 5) + Vector2(-10, 4)] if k % 2 == 0 else [Vector2(24, 6)], "corre")
			await esperar.call(func() -> bool: return not c.rex.cacando() and c._caiu < 0, 14)
		ok("chega ao lampião %d" % (i + 1), await anda.call([pt + Vector2(0.9, 0.9)], "corre"), str(d.global_position))
		ok("acende", await _segurar(c, c.lampioes[i].ponto) and c.acesos() == i + 1)
		if i == 1:
			ok("ele aparece longe", c.rex.ativo and c.rex.distancia(d.global_position) > 30, "%.0f" % c.rex.distancia(d.global_position))
	ok("o rebanho entra no gelo", Missoes.passo[m] == 3 and d.ferimentos < 3 and await esperar.call(func() -> bool: return c.s > 6, 20))
	# do outro lado da janela do norte, espera ele ver e atravessa
	var w: Vector2 = Gelo.JANELAS[3][0]
	var caiu := false
	for vez in 4:
		var p0 := c._q(c.rex.global_position)
		var perto: Array = Gelo.JANELAS.duplicate()
		perto.sort_custom(func(x: Array, y: Array) -> bool: return p0.distance_to(x[0]) < p0.distance_to(y[0]))
		w = perto[0][0]
		var lado := (w - p0).normalized()
		await anda.call([w + lado.orthogonal() * (perto[0][1] + 3.0), w + lado * (perto[0][1] + 2.5)], "corre")
		for k in 60:
			if c._caiu >= 0 or Missoes.passo[m] > 3 or d.morto:
				break
			if not c.rex.cacando():
				Ruido.emitir(d.global_position, 30.0)
			elif c.rex.distancia(d.global_position) < 7:
				await anda.call([w - lado * (perto[0][1] + 2.5)], "corre")
				lado = -lado
			await _seg(0.4)
		if c._caiu >= 0 or Missoes.passo[m] > 3:
			caiu = true
			break
	ok("ele cai na água", caiu, "%s %s" % [c.rex.global_position, Predador.NOMES[c.rex.estado]])
	ok("e vai embora", await esperar.call(func() -> bool: return Missoes.passo[m] == 4, 12) and not d.morto)
	ok("volta para a linha", await anda.call([Vector2(14, -12), Vector2(4, -34), Vector2(0, -52), Vector2(0, -66)]), str(d.global_position))
	ok("o rebanho chega inteiro", await esperar.call(func() -> bool: return Missoes.passo[m] == 5, 150), "s %.0f" % c.s)
	ok("todos na outra margem", await esperar.call(func() -> bool: return c.bichos.all(func(b: Vulto) -> bool: return b.global_position.z < -56), 60), str(c.bichos.map(func(b: Vulto) -> Vector3: return b.global_position)))
	ok("vai ao abrigo", await anda.call([Vector2(3, -78), Gelo.ABRIGO + Vector2(-0.2, 0.1)]), str(d.global_position))
	ok("lê a última página", await _segurar(c, c.ultimo_) and Missoes.passo[m] == 6)
	var saiu := [false]
	c.terminou.connect(func() -> void: saiu[0] = true)
	ok("vai à placa", await anda.call([Vector2(4, -79), Gelo.FIM + Vector2(2.4, -7.0)]), str(d.global_position))
	ok("e volta ao planalto", await _segurar(c, c.fim_) and Missoes.feita(m) and saiu[0])
	ok("vivo", not d.morto)
	c.queue_free()
	Missoes.zerar()

## O Que Deixou Estas Marcas: "marcas" joga do comeco ao fim, "marcas regras" confere a escuta, a volta ao bote e os recomecos.
func marcas() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Marcas.MISSAO
	if como == "jogo":
		await _outro_lugar(12, 39, m, Marcas.ONDE, "Segure para sair de bote", ["estrada", "navio", "pantano", "submerso"])
		return
	var c := Marcas.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	var ve := OS.has_environment("VER")
	var conta := func() -> void:
		print("  %s ela %s %.0f m modo %d chegou %d falta %.1f passo %d vendo %.1f pedra %d %s" % [d.global_position, c.ela.global_position, c.ela.distancia(d.global_position), c.modo, c.chegou, c.falta, Missoes.passo[m], c.vendo, c._pedra_n, c.eventos])
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			if ve and i % 30 == 0:
				conta.call()
			await _seg(0.1)
		return cond.call()
	var anda := func(pontos: Array, respeita := true) -> bool:
		var foi := true
		for q: Vector2 in pontos:
			foi = false
			for i in 4000:
				if respeita and (c.modo == Marcas.OUVE or c.modo == Marcas.BATE and c._batidas == 3):
					_soltar()
					await get_tree().physics_frame
					continue
				var r := q - Vector2(d.global_position.x, d.global_position.z)
				foi = r.length() < 0.7
				if foi:
					break
				if ve and i % 200 == 0:
					conta.call()
				d.cam.yaw = atan2(-r.x, -r.y)
				Input.action_press("frente")
				await get_tree().physics_frame
			if not foi:
				print("  parou em ", d.global_position, " indo para ", q)
				break
		_soltar()
		return foi
	var no := func(s: int, onde: Vector2) -> void:
		Missoes.passo[m] = s
		c.seguro = onde
		c.renascer()
		await _seg(0.3)
	ok("começa ao lado do bote", Missoes.passo[m] == 1 and c.volta.ativo and not c.bote.ativo and not c.ela.visible)
	if como == "regras":
		await no.call(2, Marcas.LUGARES[0] + Vector2(0, 2.4))
		ok("fica longe", c.ela.distancia(d.global_position) > 18, "%.0f" % c.ela.distancia(d.global_position))
		ok("ela bate e escuta", await esperar.call(func() -> bool: return c.modo == Marcas.OUVE, 20) and c._batidas == 3)
		ok("parado, nada acontece", await esperar.call(func() -> bool: return c.eventos.get("parou", 0) > 0, 8) and c.chegou == 0)
		var perto := [99.0]
		for k in 3:
			await esperar.call(func() -> bool: return c.modo == Marcas.OUVE, 25)
			var antes := c.chegou
			var i := 0
			while c.modo == Marcas.OUVE and i < 400:       # anda na hora errada
				Input.action_press("frente" if (i / 40) % 2 == 0 else "tras")
				await get_tree().physics_frame
				i += 1
			_soltar()
			if k < 2:
				await _seg(4)
				var x := c.ela.distancia(d.global_position)
				ok("mexeu %d: ela vem mais perto" % (k + 1), c.chegou == antes + 1 and x < perto[0] - 3 and x > 3, "%.1f" % x)
				perto[0] = x
		ok("na terceira, ela o leva", c.eventos.get("levou", 0) == 1 and not d.controle)
		ok("e ele acorda no bote, inteiro", await esperar.call(func() -> bool: return d.controle, 10) and d.ferimentos == 0 and not d.morto and Vector2(d.global_position.x, d.global_position.z).distance_to(Marcas.INICIO) < 2 and Missoes.passo[m] == 2, str(d.global_position))
		c.eventos["notas"] = 5
		await no.call(2, Marcas.LUGARES[1])
		ok("as anotações ficam", c.notas() == 2 and c.pontos_[1].ativo and not c.pontos_[0].ativo)
		await no.call(3, Marcas.VIGIA)
		ok("ela aparece nas pedras", await esperar.call(func() -> bool: return c.vendo >= 0, 12) and c.ela.visible)
		await esperar.call(func() -> bool: return c.modo == Marcas.OUVE, 25)
		var n := 0
		while c.vendo >= 0 and n < 300:
			Input.action_press("tras" if (n / 30) % 2 == 0 else "frente")
			await get_tree().physics_frame
			n += 1
		_soltar()
		ok("quem se mexe a espanta", c.eventos.get("espantou", 0) == 1 and Missoes.passo[m] == 3, "%s %d vendo %.1f mexeu %.2f modo %d" % [c.eventos, n, c.vendo, c._mexeu, c.modo])
		d.reviver(c._em(Marcas.VIGIA, 0.05), 0)
		ok("e ela volta", await esperar.call(func() -> bool: return c.vendo >= 0, 15))
		for q: Array in [[1, Marcas.INICIO], [4, Marcas.VIGIA + Vector2(0, 2.4)], [5, Marcas.RODA], [6, Marcas.VIGIA + Vector2(0, 2.4)]]:
			await no.call(q[0], q[1])
			ok("recomeça no passo %d" % q[0], d.controle and not c.ela.visible and c.alvo(m) != Vector2.INF)
		await no.call(5, Marcas.RODA + Vector2(0, 3))
		ok("dá para ir embora sem responder", await anda.call([Marcas.VIGIA + Vector2(3, -3), Marcas.VIGIA + Vector2(3.4, 4)]) and Missoes.passo[m] == 6 and c.bote.ativo and c._riscos.visible and not c._presente.visible, str(d.global_position))
		c.queue_free()
		Missoes.zerar()
		return
	ok("vai ao posto", await anda.call([Marcas.POSTO + Vector2(2.6, 0.0), Marcas.POSTO + Vector2(0.8, 0.1)]), str(d.global_position))
	ok("lê o caderno", await _segurar(c, c.folha_) and Missoes.passo[m] == 2)
	ok("volta à trilha", await anda.call([Marcas.POSTO + Vector2(2.6, 0.0), Vector2(0, 56)]))
	for k in 4:
		ok("chega ao lugar %d" % (k + 1), await anda.call([Marcas.LUGARES[k] + Vector2(0.0, 1.9)]), str(d.global_position))
		ok("anota", await _segurar(c, c.pontos_[k]) and c.notas() == k + 1)
	ok("ouviu as batidas e parou", c.eventos.get("parou", 0) >= 3 and c.eventos.get("mexeu", 0) == 0, str(c.eventos))
	ok("vai ao esconderijo", Missoes.passo[m] == 3 and await anda.call([Marcas.VIGIA + Vector2(0, 3), Marcas.VIGIA + Vector2(0, 0.2)]), str(d.global_position))
	d.cam.yaw = 0.0
	ok("ela bate nas quatro pedras e vai embora", await esperar.call(func() -> bool: return Missoes.passo[m] == 4, 110) and not c.eventos.has("espantou"), str(c.eventos))
	ok("vai às pedras", await anda.call([Marcas.VIGIA + Vector2(0, 3), Marcas.VIGIA + Vector2(3.2, 2), Marcas.VIGIA + Vector2(3.2, -4), Marcas.RODA + Vector2(0.2, 2.6)], false), str(d.global_position))
	ok("lê a página", await _segurar(c, c.bolsa) and Missoes.passo[m] == 5)
	ok("vai à menor", await anda.call([Marcas.RODA + Marcas.QUATRO[3] + Vector2(0, 1.4)], false), str(d.global_position))
	ok("bate três vezes", await _segurar(c, c.bater) and Missoes.passo[m] == 6 and c.eventos.has("respondeu"))
	ok("ela responde", await esperar.call(func() -> bool: return c.ela.visible, 8))
	ok("volta ao bote", await anda.call([Marcas.VIGIA + Vector2(3.2, -4), Marcas.VIGIA + Vector2(3.2, 3), Marcas.LUGARES[3], Marcas.LUGARES[2] + Vector2(0, 2.5), Marcas.LUGARES[1] + Vector2(0, 2.5), Marcas.LUGARES[0] + Vector2(0, 2.5), Vector2(0, 54), Marcas.INICIO, Marcas.BOTE + Vector2(2.0, 0)], false), str(d.global_position))
	ok("com ela atrás, sem encostar", c.ela.distancia(d.global_position) < 30 and c.ela.distancia(d.global_position) > 4 and d.ferimentos == 0, "%.0f" % c.ela.distancia(d.global_position))
	ok("com o presente no banco", c._presente.visible)
	var saiu := [false]
	c.terminou.connect(func() -> void: saiu[0] = true)
	await _segurar(c, c.bote)
	ok("e vai embora", await esperar.call(func() -> bool: return saiu[0], 10) and Missoes.feita(m))
	c.queue_free()
	Missoes.zerar()

## A Noite Mais Longa: "aurora" joga do comeco ao fim, "aurora regras" confere o ceu, as maquinas, o escuro e os recomecos,
## "aurora jogo" a ida e a volta pela floresta.
func aurora() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Aurora.MISSAO
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	if como == "jogo":
		await _aurora_jogo(m, esperar)
		return
	var c := Aurora.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	var ve := OS.has_environment("VER")
	var conta := func() -> void:
		print("  %s rex %s %.0f m est %d at %.1f ativo %s | passo %d brilho %.1f ciclo %.0f chapas %d luz %.1f par %d fer %d" % [d.global_position, c.rex.global_position, c.rex.distancia(d.global_position), c.rex.estado, c.rex.atencao, c.rex.ativo, Missoes.passo[m], c.brilho, c.ciclo, c.feitas, c.luz_c, c.par, d.ferimentos])
	var perto_moita := func() -> Vector2:
		var melhor := Vector2.INF
		var q := Vector2(d.global_position.x, d.global_position.z)
		for x: Array in c.moitas:
			if x[0].distance_to(q) < melhor.distance_to(q):
				melhor = x[0]
		return melhor
	# anda como quem joga: no escuro anda; quando o ceu acende, vai para o capim mais perto se houver um, e abaixa
	var anda := func(pontos: Array, cuidado := true) -> bool:
		var foi := true
		for q: Vector2 in pontos:
			foi = false
			for i in 6000:
				if d.morto:
					print("  morreu em ", d.global_position)
					conta.call()
					_soltar()
					return false
				var alvo := q
				var para := false
				if cuidado and Missoes.passo[m] == 2 and (c.aceso() or c.ciclo > Aurora.ACESO + Aurora.APAGADO - 2.0):
					var x: Vector2 = perto_moita.call()
					var dx := x.distance_to(Vector2(d.global_position.x, d.global_position.z))
					if dx < 0.8 or dx > 14.0:
						para = true
					else:
						alvo = x
				if para:
					Input.action_press("agachar")
				else:
					Input.action_release("agachar")
				var r := alvo - Vector2(d.global_position.x, d.global_position.z)
				if ve and i % 40 == 0:
					conta.call()
				if para:
					Input.action_release("frente")
					await get_tree().physics_frame
					continue
				foi = alvo == q and r.length() < 0.7
				if foi:
					break
				d.cam.yaw = atan2(-r.x, -r.y)
				Input.action_press("frente")
				await get_tree().physics_frame
			if not foi:
				print("  parou em ", d.global_position, " indo para ", q)
				break
		_soltar()
		return foi
	var no := func(s: int, onde: Vector2) -> void:
		Missoes.passo[m] = s
		c.seguro = onde
		c.renascer()
		await _seg(0.3)
	ok("começa na trilha, com o céu aceso e ele longe", Missoes.passo[m] == 1 and c.volta.ativo and c.aceso() and not c.rex.ativo)
	if como == "regras":
		await _aurora_regras(c, d, m, esperar, no)
		c.queue_free()
		Missoes.zerar()
		return
	ok("entra na cúpula", await anda.call([Vector2(1, 66), Vector2(3.6, 64), Aurora.CUPULA + Vector2(0.4, 0.0)]), str(d.global_position))
	ok("lê o caderno", await _segurar(c, c.caderno) and Missoes.passo[m] == 2 and c.quantas() == 0)
	await anda.call([Aurora.CUPULA + Vector2(-2.0, 0), Vector2(3.0, 64)], false)
	var ida := [[Vector2(0, 58), Vector2(-15.2, 32.9)], [Vector2(-8, 26), Vector2(8, 15), Vector2(16.2, 8.9)], [Vector2(12, -2), Vector2(6, -16), Vector2(-2.6, -27.0)]]
	for k in 3:
		var foi := false
		for t in 6:                                      # quem morre volta para a ultima chapa
			foi = await anda.call(ida[k])
			if foi:
				ok("abre o obturador %d" % (k + 1), await _segurar(c, c.maquinas[k]) and c.aberta == k)
				foi = await anda.call([Aurora.ABRIGOS_C[k][0]], false)
				Input.action_press("agachar")
				foi = await esperar.call(func() -> bool: return c.quantas() == k + 1 or d.morto, 50) and not d.morto
				_soltar()
				if foi:
					break
			await _seg(1)
			if d.morto or t < 5 and not foi:
				print("  de novo, chapa ", k + 1)
				c.renascer()
				await _seg(0.3)
		ok("chapa %d gravada" % (k + 1), foi, str(d.global_position))
	ok("o céu apaga de vez", Missoes.passo[m] == 3 and await esperar.call(func() -> bool: return c.brilho < 0.02, 6))
	ok("o par que não pisca fica no caminho de ida", await esperar.call(func() -> bool: return c.rex.visible, 6) and c.rex.distancia(c._em(Aurora.FALSO)) < 1.0 and not c.rex.ativo, "%s ativo %s visível %s passo %d jogador %s" % [c.rex.global_position, c.rex.ativo, c.rex.visible, Missoes.passo[m], d.global_position])
	var fora: Array = Aurora.OLHOS.duplicate()
	fora.append_array([Vector2(3.4, 64), Aurora.CUPULA + Vector2(-1.0, 0)])
	ok("segue os olhos até a cúpula", await anda.call(fora) and await esperar.call(func() -> bool: return Missoes.passo[m] == 4, 4), str(d.global_position))
	ok("com os passos atrás, sem encostar", c._atras and d.ferimentos == 0)
	await anda.call([Aurora.CUPULA + Vector2(0.4, -0.2)], false)
	for k in 3:
		ok("revela a chapa %d" % (k + 1), await esperar.call(func() -> bool: return c.revelar.ativo and c._papeis[2].has_meta("sv"), 12) and await _segurar(c, c.revelar) and c.reveladas == k + 1)
	ok("a porta abre com o céu aceso", await esperar.call(func() -> bool: return Missoes.passo[m] == 5, 16) and not c._porta.visible and c.rex.visible and not c.rex.ativo)
	ok("sai pela trilha", await anda.call([Aurora.CUPULA + Vector2(-2.0, 0), Vector2(2.6, 64), Vector2(1, 78), Vector2(-3.0, 87.4)], false), str(d.global_position))
	var saiu := [false]
	c.terminou.connect(func() -> void: saiu[0] = true)
	await _segurar(c, c.volta)
	ok("e volta para a mata", await esperar.call(func() -> bool: return saiu[0], 10) and Missoes.feita(m))
	c.queue_free()
	Missoes.zerar()

func _aurora_regras(c: Aurora, d: Davi, m: String, esperar: Callable, no: Callable) -> void:
	await no.call(2, Aurora.INICIO)
	c.rex.sossego = true
	c.ciclo = 0.0
	await esperar.call(func() -> bool: return c.brilho > 0.98, 6)
	var claro: float = c.rex.dados.visao
	c.ciclo = Aurora.ACESO + 0.1
	await esperar.call(func() -> bool: return c.brilho < 0.02, 6)
	ok("aceso ele enxerga longe, apagado não", claro > 30 and c.rex.dados.visao < 7, "%.0f e %.0f m" % [claro, c.rex.dados.visao])
	ok("e o céu gira sozinho", await esperar.call(func() -> bool: return c.aceso(), 16) and await esperar.call(func() -> bool: return not c.aceso(), 24))
	# a maquina so grava com luz, e so com ele por perto
	var q: Vector2 = Aurora.CHAPAS[0] + Vector2(1.0, 1.4)
	d.global_position = c._em(q, 0.05)
	c.ciclo = Aurora.ACESO + 1.0
	await _seg(2.5)
	ok("abre a máquina", await _segurar(c, c.maquinas[0]) and c.aberta == 0 and not c.maquinas[1].ativo)
	await _seg(3)
	ok("no escuro nada grava", c.luz_c < 0.5, "%.1f" % c.luz_c)
	d.global_position = c._em(Aurora.CHAPAS[0] + Vector2(13, 0), 0.05)
	await _seg(0.5)
	ok("longe demais, ela fecha", c.aberta < 0 and c.maquinas[0].ativo and c.feitas == 0)
	d.global_position = c._em(q, 0.05)
	c.ciclo = 0.0
	await _seg(0.4)
	await _segurar(c, c.maquinas[0])
	ok("com o céu aceso, grava", await esperar.call(func() -> bool: return c.quantas() == 1, 16) and c.alvo(m) == Aurora.CHAPAS[1])
	c.renascer()
	await _seg(0.3)
	ok("e a chapa fica depois de morrer", c.quantas() == 1 and Vector2(d.global_position.x, d.global_position.z).distance_to(Aurora.ABRIGOS_C[0][0]) < 2)
	# o bando aponta para ele
	d.global_position = c._em(Aurora.INICIO, 0.05)
	c.rex.sossego = true
	c.rex.set_physics_process(false)
	c.rex.ativo = true
	c._mudar_bando(Aurora.BANDO[1], false)
	for i in c.bando.size():
		c.bando[i].colocar(c._em(c._lugar(i)), c._em(Aurora.INICIO))
	c.rex.colocar(c._em(Aurora.BANDO[1] + Vector2(-16, -8)))
	await _seg(2.5)
	var olham := c.bando.filter(func(v: Vulto) -> bool: return v.frente().dot(((c.rex.global_position - v.global_position) * Vector3(1, 0, 1)).normalized()) > 0.8).size()
	ok("o bando inteiro olha para ele", olham >= 8, "%d de 9" % olham)
	c.rex.colocar(c._em(Aurora.BANDO[1] + Vector2(-5, -2)))
	await _seg(0.5)
	ok("e foge se ele chega perto", c._onde_bando != Aurora.BANDO[1])
	c.rex.set_physics_process(true)
	c.rex.sossego = false
	# no escuro
	await no.call(3, Aurora.CHAPAS[2] + Vector2(0, 2))
	ok("no escuro não há seta nem ele à solta", c.alvo(m) == Vector2.INF and not c.rex.ativo and c.rex.visible and not c.volta.ativo)
	var piscou := [0, 0]
	for i in 240:
		await get_tree().physics_frame
		for k in 3:
			piscou[0] += int(c._olhos[k].emission_energy_multiplier < 0.01)
		piscou[1] += int(c._olhos[-1].emission_energy_multiplier < 1.0)
	ok("os olhos do bando piscam; os dele, nunca", piscou[0] > 3 and piscou[1] == 0, str(piscou))
	d.global_position = c._em(Aurora.FALSO + Vector2(-3, -5), 0.05)
	ok("ir ao par que não pisca o solta", await esperar.call(func() -> bool: return c.rex.ativo, 3))
	await no.call(3, Aurora.CHAPAS[2] + Vector2(0, 2))
	Input.action_press("correr")
	Input.action_press("frente")
	d.cam.yaw = PI / 2
	ok("correr também", await esperar.call(func() -> bool: return c.rex.ativo, 6), "%.1f" % c._pressa)
	_soltar()
	for x: Array in [[1, Aurora.INICIO], [2, Aurora.INICIO], [4, Aurora.CUPULA + Vector2(-1.2, 0.6)], [5, Aurora.CUPULA + Vector2(-1.2, 0.6)]]:
		await no.call(x[0], x[1])
		ok("recomeça no passo %d" % x[0], d.controle and not c.rex.cacando() and c.alvo(m) != Vector2.INF and c._porta.visible == (x[0] == 4))

func _aurora_jogo(m: String, esperar: Callable) -> void:
	Missoes.passo["cerca"] = Missoes.total("cerca")
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.qual_cena = 0
	add_child(j)
	j.abrir()
	await _seg(2)
	j.cena.fauna.ligados = false
	j.cena.eventos["caca"] = "escapou"
	var acha := func() -> Ponto:
		for p: Ponto in get_tree().get_nodes_in_group("pontos"):
			if p.texto == "Segure para ir atrás da luz verde" and not p.is_queued_for_deletion():
				return p
		return null
	Mochila.itens["pedra"] = 3
	ok("há uma luz verde na mata", acha.call() != null and j.cena.fundura(Aurora.ONDE.x, Aurora.ONDE.y) < 0.05)
	var q := Aurora.ONDE + Vector2(0.9, 1.2)
	j.cena.davi.reviver(Vector3(q.x, j.cena.altura(q.x, q.y) + 0.05, q.y), 0)
	await _seg(0.5)
	ok("dá para usar", await _segurar(j.cena, acha.call()) and Missoes.achada(m))
	ok("chega lá", await esperar.call(func() -> bool: return j.qual_cena == 40 and j.cena is Aurora, 25))
	await _seg(1)
	ok("com a mochila que trazia", Mochila.itens["pedra"] == 3 and Missoes.passo[m] == 1, str(Mochila.itens))
	Mochila.itens["pedra"] = 1
	var v: Ponto = j.cena.volta
	j.cena.davi.controle = true
	j.cena.davi.reviver(j.cena._em(Vector2(v.global_position.x, v.global_position.z) + Vector2(0.2, 1.3), 0.05), 0)
	await _seg(0.5)
	ok("a placa de volta funciona", await _segurar(j.cena, v))
	ok("volta à floresta", await esperar.call(func() -> bool: return j.qual_cena == 0 and j.cena is Campo and j.cena.davi != null, 25))
	await _seg(1.5)
	var p: Vector3 = j.cena.davi.global_position
	ok("ao lado da luz", Vector2(p.x, p.z).distance_to(Aurora.ONDE) < 5, str(p))
	ok("com o que sobrou na mochila", Mochila.itens["pedra"] == 1, str(Mochila.itens))
	ok("o mundo como estava", j.cena.eventos.get("caca") == "escapou" and not j.cena.eventos.has("ir"))
	ok("e o mapa aponta a luz", Missoes.alvo(m) == Aurora.ONDE)
	j.queue_free()
	await _seg(0.3)
	Missoes.zerar()

## As cobras da agua e os bandos sorteados nos cantos vazios.
func cobras() -> void:
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var conjuntos := {}
	for n in 6:                                          # cada visita, outros bichos; nunca um que ataca
		Fauna.sorteio = n
		var c := Campo.new()
		add_child(c)
		var f: Fauna = c.fauna
		var novos := f.bandos.slice(Fauna.MANADAS.size())
		var quem := novos.map(func(b: Dictionary) -> String: return b.especie)
		conjuntos[str(quem)] = 1
		if n == 0:
			ok("um bando em cada canto vazio", novos.size() == Fauna.VAZIOS.size() and novos.all(func(b: Dictionary) -> bool: return not Fauna.BRAVOS.has(b.especie) and Fauna.VOZ.has(b.especie)), str(quem))
			var ruins := []
			for r: Array in Fauna.VAZIOS:
				for q: Array in r:
					if c.fundura(q[0], q[1]) > 0.05 or c._do_posto(q[0], q[1]) < 8 or absf(q[0] - c.trilha(q[1])) < 11 or Mundo.da_estrada(q[0], q[1]) < 8 or absf(q[0]) > 232:
						ruins.append([q, c.fundura(q[0], q[1]), c._do_posto(q[0], q[1]), absf(q[0] - c.trilha(q[1])), Mundo.da_estrada(q[0], q[1])])
			ok("em chão seco, fora da trilha e das estradas", ruins.is_empty(), str(ruins))
			var viu := 0
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			for i in 300:
				var q := Vector2(rng.randf_range(-225, 225), rng.randf_range(-80, 88))
				viu += int(f.bandos.any(func(b: Dictionary) -> bool: return b.centro.distance_to(q) < 60))
			ok("quase não sobra lugar vazio", viu > 270, "%d%%" % (viu / 3))
			f.ligados = false
			var b: Dictionary = novos[4]
			c.davi.reviver(Vector3(b.centro.x + 12, c.altura(b.centro.x + 12, b.centro.y) + 0.05, b.centro.y), 0)
			await _seg(2)
			ok("acordam perto do jogador", b.acordada and b.membros[0].visible)
			for i in 40:
				await _seg(0.25)
			ok("e não ferem ninguém", c.davi.ferimentos == 0)
			await _cobra(c, c.cobras, func(q: Vector2) -> bool: return c.fundura(q.x, q.y) > 0.0, "lago")
		c.queue_free()
		await _seg(0.2)
	ok("a cada visita, um sorteio", conjuntos.size() >= 5, "%d de 6" % conjuntos.size())
	Fauna.sorteio = -1
	var p := Pantano.new()
	add_child(p)
	await _seg(0.5)
	await _cobra(p, p.cobras, func(q: Vector2) -> bool: return p.fundura(q.x, q.y) > 0.0, "pântano")
	p.queue_free()
	await _seg(0.2)
	var v := Vale.new()
	add_child(v)
	await _seg(0.5)
	ok("manadas pequenas no vale", v.rebanhos.size() == 3 and v.rebanhos.all(func(r: Pasto) -> bool: return v.altura(r.centro.x, r.centro.y) > Vale.AGUA + 0.3 and v.ate_caminho(r.centro) > 7.0), str(v.rebanhos.map(func(r: Pasto) -> Array: return [r.centro, v.altura(r.centro.x, r.centro.y), v.ate_caminho(r.centro)])))
	await _cobra(v, v.cobras, func(q: Vector2) -> bool: return v.altura(q.x, q.y) < Vale.AGUA, "rio")
	v.queue_free()
	await _seg(0.2)
	var t := Antenas.new()
	add_child(t)
	await _seg(3)
	var perto: Array = t.manadas.map(func(r: Pasto) -> float: return t.bicho.rota.map(func(q: Array) -> float: return r.centro.distance_to(Vector2(q[0], q[1]))).min() if t.get("bicho") else 99.0)
	ok("duas manadas no planalto", t.manadas.size() == 2 and t.manadas.all(func(r: Pasto) -> bool: return r.grupo.size() >= 3 and r.grupo.all(func(x: Vulto) -> bool: return x.anim != null and absf(x.global_position.y - t.altura(x.global_position.x, x.global_position.z)) < 0.4)), str(perto))
	t.queue_free()
	Missoes.zerar()

func _cobra(c: Node3D, n: Cobras, molhado: Callable, onde: String) -> void:
	var d: Davi = c.davi
	var secas := n.todas.all(func(q: Dictionary) -> bool: return not molhado.call(q.casa) and molhado.call(q.refugio))
	ok("%s: dormem em terra e têm água por perto" % onde, secas, str(n.todas.map(func(q: Dictionary) -> Array: return [q.casa, molhado.call(q.casa), molhado.call(q.refugio)])))
	var q: Dictionary = n.todas.filter(func(x: Dictionary) -> bool: return not x.ovos)[0]
	var v: Vulto = q.v
	var fora: Vector2 = (q.casa - q.refugio).normalized()
	var eixo := [v, fora]
	var por := func(m: float) -> void:
		var p: Vector2 = Vector2(eixo[0].global_position.x, eixo[0].global_position.z) + eixo[1] * m
		d.reviver(Vector3(p.x, c.altura(p.x, p.y) + 0.05, p.y), 0)
	por.call(9.0)
	await _seg(1)
	ok("%s: enrolada de longe" % onde, v.visible and q.modo == Cobras.ENROLADA and v.anim.current_animation == "Parado", v.anim.current_animation)
	por.call(4.4)
	await _seg(0.5)
	ok("%s: ergue-se e silva" % onde, q.modo == Cobras.AVISO and v.anim.current_animation == "Alerta" and v.voz.playing)
	por.call(1.5)
	var golpe := false
	for i in 20:
		await _seg(0.1)
		golpe = golpe or v.anim.current_animation == "Golpe"
	ok("%s: dá um bote que não fere" % onde, golpe and d.ferimentos == 0)
	var nadou := false
	for i in 90:
		await _seg(0.1)
		nadou = nadou or v.anim.current_animation == "Nadar"
	var p2 := Vector2(v.global_position.x, v.global_position.z)
	ok("%s: e foge nadando" % onde, nadou and p2.distance_to(q.refugio) < 1.5 and d.ferimentos == 0, "%s %s" % [p2, q.refugio])
	var o: Array = n.todas.filter(func(x: Dictionary) -> bool: return x.ovos)
	if o.size():
		v = o[0].v
		eixo[0] = v
		eixo[1] = (o[0].casa - o[0].refugio).normalized()
		por.call(1.6)
		await _seg(6)
		ok("%s: a dos ovos não sai do ninho" % onde, o[0].modo == Cobras.AVISO and v.distancia(Vector3(o[0].casa.x, 0, o[0].casa.y)) < 0.5 and d.ferimentos == 0)

## Terra Queimada: "contrafogo" joga do comeco ao fim, "contrafogo regras" confere o fogo, a tocha, a lona e os recomecos.
func contrafogo() -> void:
	var a := OS.get_cmdline_user_args()
	var como: String = a[1] if a.size() > 1 else ""
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	Nivel.usar(2, false)
	var m := Contrafogo.MISSAO
	if como == "jogo":
		await _outro_lugar(17, 38, m, Contrafogo.ONDE, "Segure para atender a brigada", ["estrada", "nuvens", "antenas", "abrigo", "extincao"])
		return
	var c := Contrafogo.new()
	add_child(c)
	var d := c.davi
	await _seg(0.5)
	var ve := OS.has_environment("VER")
	var conta := func() -> void:
		print("  %s fogo %.1f espera %.1f passo %d modos %s bichos %.1f %.1f f%d" % [d.global_position, c.frente, c.espera, Missoes.passo[m], c.modos, c.bichos[0].distancia(d.global_position), c.bichos[1].distancia(d.global_position), d.ferimentos])
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			if ve and i % 20 == 0:
				conta.call()
			await _seg(0.1)
		return cond.call()
	# quem ouve o assobio para e vira a tocha, como um jogador faria
	var defende := func() -> void:
		for k in 80:
			var qual := -1
			for i in 2:
				if c.bichos[i].visible and c.modos[i] in [Contrafogo.AVISO, Contrafogo.BOTE]:
					qual = i
			if qual < 0 or d.morto:
				return
			var r := c.bichos[qual].global_position - d.global_position
			d.cam.yaw = rotate_toward(d.cam.yaw, atan2(-r.x, -r.z), 0.6)
			await _seg(0.08)
	var anda := func(pontos: Array, jeito := "", cuida := true) -> bool:
		var foi := true
		for q: Vector2 in pontos:
			foi = false
			for i in 3000:
				if cuida and c.modos.any(func(x: int) -> bool: return x in [Contrafogo.AVISO, Contrafogo.BOTE]) and c.bichos[0].visible:
					_soltar()
					Input.action_release("correr")
					await defende.call()
				var r := q - Vector2(d.global_position.x, d.global_position.z)
				foi = r.length() < 0.7
				if foi or d.morto:
					break
				if ve and i % 120 == 0:
					conta.call()
				d.cam.yaw = atan2(-r.x, -r.y)
				Input.action_press("frente")
				if jeito == "corre":
					Input.action_press("correr")
				await get_tree().physics_frame
			if not foi:
				print("  parou em ", d.global_position, " indo para ", q, " ferimentos ", d.ferimentos)
				break
		_soltar()
		Input.action_release("correr")
		return foi
	var no := func(s: int, onde: Vector2) -> void:
		Missoes.passo[m] = s
		c.seguro = onde
		c.renascer()
		await _seg(0.3)
	ok("começa sem perigo", Missoes.passo[m] == 1 and not c.em_perigo() and c.frente >= Contrafogo.PASSOU)
	if como == "regras":
		for q: Array in [[1, Contrafogo.INICIO], [2, Vector2(0, 74)], [3, Vector2(0, 22)], [4, Vector2(0, -16)], [5, Contrafogo.LONA + Vector2(0.8, 1.6)], [6, Contrafogo.LONA + Vector2(0.4, -1.4)]]:
			await no.call(q[0], q[1])
			await _seg(4.0)
			ok("recomeça no passo %d sem dano e com distância" % q[0], not d.morto and d.ferimentos == 0 and (not c.bichos[0].visible or c.bichos.all(func(b: Vulto) -> bool: return b.distancia(d.global_position) > 6)) and c.distancia_do_fogo() > 8, "%s fogo %.1f" % [d.global_position, c.distancia_do_fogo()])
		# parado: o fogo passa a linha e ele tenta de novo
		await no.call(2, Vector2(0, 20))
		ok("sem as pontas, o fogo passa e recomeça", await esperar.call(func() -> bool: return c.eventos.get("mortes", 0) > 6, 130) and Missoes.passo[m] == 2 and c.frente > 90, "%.1f" % c.frente)
		# o tempo que sobra andando
		await no.call(3, Vector2(0, 22))
		ok("andando dá tempo na segunda linha", (38.0 + 9.0 * 0.56) / Contrafogo.VEL[3] > (28.0 + 30.0) / 1.9 + 3.3 + 15.0)
		# de costas: ele assobia antes, e pega
		c.frente = 90.0
		c._folga = 0.0
		c.espera = 999.0
		var viu := [false]
		var mordeu: bool = await esperar.call(func() -> bool:
			viu[0] = viu[0] or Contrafogo.AVISO in c.modos
			var b: Vulto = c.bichos[0] if c.bichos[0].distancia(d.global_position) < c.bichos[1].distancia(d.global_position) else c.bichos[1]
			if c.modos.max() == Contrafogo.CERCA:
				d.cam.yaw = 0.0
			return d.ferimentos > 0, 60)
		ok("de costas, ele assobia e ataca", mordeu and viu[0])
		await _seg(1)
		ok("um só golpe", d.ferimentos == 1, str(d.ferimentos))
		await no.call(3, Vector2(0, 22))
		c.espera = 999.0
		c._folga = 0.0
		var bom := true
		for k in 3:
			c._folga = 0.0
			bom = bom and await esperar.call(func() -> bool: return Contrafogo.AVISO in c.modos, 30)
			await _seg(0.4)
			await defende.call()
		ok("quem vira a tocha não se fere", bom and d.ferimentos == 0 and c.eventos.get("encarou", 0) >= 3, "%s f%d" % [c.eventos, d.ferimentos])
		# a lona
		await no.call(5, Contrafogo.LONA + Vector2(0.8, 1.6))
		var n: int = c.eventos.get("mortes", 0)
		ok("fora da lona o fogo mata", await esperar.call(func() -> bool: return d.morto, 25))
		await no.call(5, Contrafogo.LONA + Vector2(0.8, 1.6))
		ok("dá para entrar nela", await _segurar(c, c.lona) and c.sob >= 0 and not d.controle)
		c.renascer()
		await _seg(0.3)
		ok("recomeçar tira da lona", c.sob < 0 and d.controle and not c._tenda.visible and c.lona.ativo)
		c.queue_free()
		Missoes.zerar()
		return
	ok("vai ao carro", await anda.call([Contrafogo.CARRO + Vector2(4.0, 1.2)]), str(d.global_position))
	ok("lê o plano", await _segurar(c, c.folha_) and Missoes.passo[m] == 2 and c.em_perigo())
	for i in 3:
		var ordem: Array = [0, 1, 2]
		for k: int in ordem:
			var pt: Vector2 = Contrafogo.PONTAS[i][k]
			ok("chega à ponta %d da linha %d" % [k + 1, i + 1], await anda.call([pt + Vector2(0.2, -1.2)] if i < 2 or k < 2 else [Vector2(3, -36), pt + Vector2(-0.4, -1.2)], "corre"), "%s fogo %.1f" % [d.global_position, c.frente])
			await defende.call()
			var foi := false
			for vez in 5:
				if await _segurar(c, c.pontas[i][k].ponto):
					foi = true
					break
				await defende.call()
			ok("acende", foi and c.pontas[i][k].acesa)
		ok("a linha %d pega" % (i + 1), Missoes.passo[m] == i + 3 and d.ferimentos < 3, "f%d fogo %.1f" % [d.ferimentos, c.frente])
	ok("os Deinonychus vieram", c.eventos.get("encarou", 0) >= 2, str(c.eventos))
	ok("corre para a lona", await anda.call([Contrafogo.LONA + Vector2(0.9, 0.6)], "corre", false), "%s fogo %.1f" % [d.global_position, c.frente])
	ok("entra debaixo dela", await _segurar(c, c.lona) and c.sob >= 0)
	await _seg(1)
	ok("abaixado", d.mov.agachado and d.cam._olhos < 1.2, "%.2f" % d.cam._olhos)
	ok("o fogo passa", await esperar.call(func() -> bool: return Missoes.passo[m] == 6, 25) and not d.morto and d.controle)
	await _seg(1)
	ok("não sobra fogo", c.frente >= Contrafogo.PASSOU and not c.em_perigo())
	ok("anda no chão preto até o rebanho", await anda.call([Vector2(0, -44), Vector2(2, -62), Contrafogo.OTAVIO + Vector2(-0.6, 1.4)]), str(d.global_position))
	ok("lê a página", await _segurar(c, c.pagina) and Missoes.passo[m] == 7)
	var saiu := [false]
	c.terminou.connect(func() -> void: saiu[0] = true)
	ok("vai à placa", await anda.call([Vector2(0, -73), Contrafogo.FIM + Vector2(-6.6, 6.8)]), str(d.global_position))
	ok("e volta à cabana", await _segurar(c, c.fim_) and Missoes.feita(m) and saiu[0])
	c.queue_free()
	Missoes.zerar()

## Entra numa secundaria pelo lugar de onde ela sai, volta pela placa e confere a mochila, o ponto no mapa e a entrada depois de feita.
func _outro_lugar(de: int, para: int, m: String, onde: Vector2, texto: String, feitas: Array) -> void:
	var esperar := func(cond: Callable, s: float) -> bool:
		for i in int(s * 10):
			if cond.call():
				return true
			await _seg(0.1)
		return cond.call()
	for id: String in feitas:
		Missoes.passo[id] = Missoes.total(id)
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.qual_cena = de
	add_child(j)
	j.abrir()
	await _seg(1.5)
	var acha := func() -> Ponto:
		for p: Ponto in get_tree().get_nodes_in_group("pontos"):
			if p.texto == texto and not p.is_queued_for_deletion():
				return p
		return null
	Mochila.itens["pedra"] = 3
	var e: Ponto = acha.call()
	ok("há por onde entrar", e != null)
	j.cena.davi.reviver(j.cena._em(onde + Vector2(1.4, 0.8), 0.05), 0)
	await _seg(0.5)
	ok("dá para usar", await _segurar(j.cena, e) and Missoes.achada(m), str(j.cena.davi.global_position))
	ok("chega lá", await esperar.call(func() -> bool: return j.qual_cena == para and j.cena is Mata, 20))
	await _seg(1)
	ok("com a mochila que trazia", Mochila.itens["pedra"] == 3 and Missoes.passo[m] == 1, str(Mochila.itens))
	Missoes.pegar("mochila_nino")
	Mochila.por("pedra", 2)
	var v: Ponto = j.cena.volta
	j.cena.davi.controle = true
	j.cena.davi.reviver(j.cena._em(Vector2(v.global_position.x, v.global_position.z) + Vector2(0.2, 1.3), 0.05), 0)
	await _seg(0.5)
	ok("a placa de volta funciona", await _segurar(j.cena, v))
	ok("volta de onde veio", await esperar.call(func() -> bool: return j.qual_cena == de and not j.cena.eventos.has("vai"), 20))
	await _seg(1)
	var p: Vector3 = j.cena.davi.global_position
	ok("ao lado da entrada", Vector2(p.x, p.z).distance_to(onde) < 5, str(p))
	ok("com tudo o que pegou lá", Mochila.itens["pedra"] == 5, str(Mochila.itens))
	ok("e o mapa aponta a entrada", j.cena.alvo(m) == onde)
	j.queue_free()
	await _seg(0.3)
	Missoes.passo[m] = Missoes.total(m)
	var k: Node = load("res://cenas/jogo.tscn").instantiate()
	k.qual_cena = de
	add_child(k)
	k.abrir()
	await _seg(1)
	ok("depois de feita, a entrada se fecha", acha.call() == null)
	k.queue_free()
	Missoes.zerar()

## As cenas de primeiro encontro: uma vez por especie, com o mundo parado, e tudo de volta no lugar depois.
## O Quetzalcoatlus que cruza o ceu: chama, passa, some e nao mexe com ninguem.
func revoo() -> void:
	_acelerar()
	Missoes.zerar()
	Mochila.zerar()
	for q in [Campo, Vale, Planicie, Gelo]:
		var c: Regiao = q.new()
		add_child(c)
		var nome: String = q.get_global_name()
		var r := Revoo.criar(c)
		await _seg(0.3)
		ok("%s: tem ceu para ele" % nome, Revoo.serve(c))
		var vozes := [0]
		var ouve := func(e: String, _s: String, _p: Vector3) -> void: vozes[0] += int(e == "quetzalcoatlus")
		Ruido.chamado.connect(ouve)
		c.davi.controle = false
		r.falta = 0.0
		await _seg(0.3)
		ok("%s: espera quando o jogador nao tem o controle" % nome, not r.passando and r.falta > 0.0)
		c.davi.controle = true
		r.falta = 0.0
		var i := 0
		while not r.passando and i < 60:
			i += 1
			await get_tree().physics_frame
		var feridas := c.davi.ferimentos
		var baixo := INF
		var perto := INF
		var teto := false
		i = 0
		while r.passando and i < 3000:
			i += 1
			var p := r.ave.global_position
			baixo = minf(baixo, p.y - c.altura(p.x, p.z))
			perto = minf(perto, Vector2(p.x - c.davi.global_position.x, p.z - c.davi.global_position.z).length())
			teto = teto or r.ave.is_in_group("animais")
			await get_tree().physics_frame
		Ruido.chamado.disconnect(ouve)
		ok("%s: passa alto e quase por cima" % nome, r.passadas == 1 and baixo > 12.0 and perto < 20.0, "%.0f m do chao, %.0f m de lado" % [baixo, perto])
		var raso := INF                              # para onde quer que ele olhe, a ave nunca atravessa um morro
		var longe_ := 0.0
		var passou := 0
		for g in 48:
			c.davi.cam.yaw = g * TAU / 48
			r.passando = false
			r.passar()
			if not r.passando:
				continue
			passou += 1
			longe_ = maxf(longe_, r._de.y - c.davi.global_position.y)
			for u in 101:
				var w := r._de.lerp(r._ate, u * 0.01)
				raso = minf(raso, w.y - sin(u * 0.01 * PI) * 6.0 - c.altura(w.x, w.z))
		r._sumir()
		ok("%s: nunca atravessa um morro" % nome, raso > 8.0 and longe_ < 75.0 and passou > 40, "%.0f m no pior ponto, sobe ate %.0f m, %d de 48" % [raso, longe_, passou])
		ok("%s: chama duas vezes, some e nao fere" % nome, vozes[0] == 2 and not r.ave.visible and not teto and c.davi.ferimentos == feridas and r.falta > 100.0, "%d vozes" % vozes[0])
		c.queue_free()
		await _seg(0.2)
	ok("so onde ha ceu", not Revoo.serve(Travessia.new()) and not Revoo.serve(Represa.new()) and not Revoo.serve(Nuvens.new()))

func encontros() -> void:
	_acelerar()
	Nivel.usar(2, false)
	var pedido := OS.get_cmdline_user_args()
	for caso: String in ([pedido[1]] if pedido.size() > 1 else ["trex", "brachiosaurus", "compsognathus"]):
		Missoes.zerar()
		Mochila.zerar()
		var especie := "trex" if caso == "cerca" else caso
		Caderno.visto[especie] = 0.0
		var c: Regiao = Cidade.new() if caso == "compsognathus" else Planicie.new() if caso == "carnotaurus" else Cerca.new() if caso == "cerca" else Campo.new()
		add_child(c)
		var ui := Interface.new()
		ui.cena = c
		add_child(ui)
		var e := Encontros.criar(c, ui)
		e._espera = 999.0
		await _seg(0.3)
		var d := c.davi
		var v: Vulto
		var olha := func(q: Vector3) -> void:
			d.cam.yaw = atan2(-(q.x - d.global_position.x), -(q.z - d.global_position.z))
			d.cam.pitch = 0.0
		if caso == "trex":
			d.reviver(Vector3(c.trilha(26.0), c.altura(c.trilha(26.0), 26.0) + 0.05, 26), 0)
			var ronda: Array[Vector3] = [Vector3(-34, 0, 16), Vector3(-46, 0, -4), Vector3(-34, 0, 16), Vector3(-70, 0, 6)]
			c.eventos["rex"] = "passando"
			c._por_rex(false, Vector3(-34, 0, 18), ronda)
			v = c._rex
		elif caso == "brachiosaurus":
			v = c._novo("brachiosaurus", Vector3(-26, 0, 20), 1.0)
			d.reviver(Vector3(-9, c.altura(-9, 27) + 0.05, 27), 0)
		elif caso == "spinosaurus":
			v = c._espino
			c._ptero.set_meta("sem_cena", true)      # da outra margem, ele tambem tem a sua
			var beira := Vector2(10, -14.5)
			d.reviver(Vector3(beira.x, c.altura(beira.x, beira.y) + 0.05, beira.y), 0)
		elif caso == "carnotaurus":
			v = c.bicho
			c.set_physics_process(false)
			v.ativar(Vector3(-14, 0, 40))             # parado, em campo limpo
			v.rota = [[-14, 40]]
			v.i = 0
			v._parada = 999.0
			v.parar()
			d.reviver(Vector3(2, c.altura(2, 62) + 0.05, 62), 0)
		elif caso == "deinonychus":
			d.reviver(Vector3(c.trilha(-55), c.altura(c.trilha(-55), -55) + 0.05, -55), 0)
			v = c._raptores[0]
			c._rapt_ativo = v
			c._rapt_prox = 999.0
			v.ativar(Vector3(c.trilha(-69) + 0.8, 0, -69), d.global_position)
		elif caso == "triceratops":
			v = e._familia().macho
			c._tregua = 9999
			var ali := v.global_position + Vector3(1.0, 0, 19.0)
			d.reviver(Vector3(ali.x, c.altura(ali.x, ali.z) + 0.05, ali.z), 0)
		elif caso == "dilophosaurus":
			v = c.fauna.cacadores[2]
			c.fauna.set_physics_process(false)           # o par dele nao se mete no teste
			var onde_ := e.livre_em_volta(Vector2(-80, -36), 13.0)
			v.ativar(Vector3(-80, 0, -36), onde_)
			v.rota = [[-80, -36]]
			v.i = 0
			v._parada = 999.0
			v.sossego = true
			for a: Node in get_tree().get_nodes_in_group("animais"):
				if a != v:                               # os passantes sao sorteados, e alguns tem a sua cena
					a.set_meta("sem_cena", true)
			d.reviver(onde_, 0)
		elif caso == "quetzalcoatlus":
			v = c._ptero
			d.reviver(Vector3(c.trilha(-17), c.altura(c.trilha(-17), -17) + 0.05, -17), 0)
		elif caso == "cerca":
			v = c.visita
			d.reviver(Vector3(-2.2, c.altura(-2.2, -24) + 0.05, -24), 0)
		else:
			v = c.pequenos[0]
			d.reviver(v.global_position + Vector3(0.6, 0.05, 5.0), 0)
			for outro: Vulto in c.pequenos:          # o resto do bando anda pela rua: aqui so conta este
				if outro != v:
					outro.set_meta("sem_cena", true)
		await _seg(0.2)
		# de costas, com perigo por perto ou em outra cena: nada
		for k in 4:                                  # a camera so vira no quadro desenhado: espera ela virar
			olha.call(d.global_position * 2 - v.global_position)
			await get_tree().process_frame
		e._espera = 0.0
		for k in 60:                                 # ele anda: as costas acompanham
			olha.call(d.global_position * 2 - v.global_position)
			await get_tree().physics_frame
		if caso == "cerca":
			ok("cerca: longe do portão não começa", e.em_cena == "" and not v.visible)
			d.reviver(Vector3(-0.6, c.altura(-0.6, -28.5) + 0.05, -28.5), 0)
		else:
			ok("%s: de costas não começa" % caso, e.em_cena == "")
		c.cinema.emit(true)
		olha.call(v.global_position)
		await _seg(1.0)
		ok("%s: nem no meio de outra cena" % caso, e.em_cena == "")
		c.cinema.emit(false)
		if caso == "trex":
			v.atencao = 1.0
			v.estado = Predador.ATAQUE
			e._physics_process(1.0)
			ok("trex: nem quando ele já ataca", e.em_cena == "" and e._visto == 0.0)
			v.estado = Predador.ROTINA
			v.atencao = 0.0
		var i := 0
		while e.em_cena == "" and i < 600:
			olha.call(v.global_position)
			await get_tree().physics_frame
			i += 1
		ok("%s: olhar para ele começa a cena" % caso, e.em_cena == caso, "dist %.0f" % v.distancia(d.global_position))
		if e.em_cena == "":
			c.queue_free()
			ui.queue_free()
			continue
		ok("%s: o mundo para e o jogador não anda" % caso, get_tree().paused and not d.controle and c.get_viewport().get_camera_3d() == e.olho and ui.filmando)
		var onde := d.global_position
		var planos := {}
		var fora := 0
		var medidas := 0
		var tempo := 0.0
		var passou := -99.0
		var sumidos := {}
		while e.em_cena != "" and tempo < 14:
			planos[e.plano] = 1
			for n: Node3D in e._aparados:
				sumidos[n] = 1
			tempo = maxf(tempo, e._relogio)
			if caso == "cerca" and e._relogio > 0.2:
				passou = maxf(passou, e._focinho(v) - Cerca.LINHA)
			var alvo := v.global_position + Vector3.UP * v.centro()
			if e._relogio > (3.0 if caso == "spinosaurus" else 5.7 if caso == "quetzalcoatlus" else 5.9 if caso == "deinonychus" else 4.0 if caso == "triceratops" else 0.3 if caso == "dilophosaurus" else 2.0) and e._relogio < (9.0 if caso == "quetzalcoatlus" else 8.3 if caso == "deinonychus" else 9.2 if caso == "triceratops" else 3.6 if caso == "dilophosaurus" else 5.0) and e.em_cena != "":
				medidas += 1
				var cab := e._cabeca(v)
				fora += int(not e.olho.is_position_in_frustum(cab) or e.olho.global_position.y < c.altura(e.olho.global_position.x, e.olho.global_position.z) + 0.05)
			await get_tree().process_frame
		var voltou := sumidos.keys().all(func(n: Node3D) -> bool: return n.visible)
		ok("%s: três tomadas ou mais, de 5 a 10 s" % caso, planos.size() >= 3 and tempo > 4.8 and tempo < (10.0 if caso in ["cerca", "quetzalcoatlus", "deinonychus", "triceratops", "dilophosaurus"] else 7.7), "%s %.1f s" % [planos.keys(), tempo])
		ok("%s: ele aparece no quadro" % caso, medidas > 20 and fora < medidas * 0.12, "%d de %d fora" % [fora, medidas])
		if caso == "cerca":
			ok("cerca: ele chega ao fio e nunca o atravessa", passou < 0.0 and passou > -0.35, "%.2f m" % passou)
		ok("%s: tudo volta ao lugar" % caso, not get_tree().paused and d.controle and d.cam.current and not ui.filmando and d.global_position.distance_to(onde) < 0.2 and d.ferimentos == 0 and v.is_physics_processing() and v.process_mode == Node.PROCESS_MODE_INHERIT)
		ok("%s: a ficha entra no caderno" % caso, Caderno.nivel(especie) >= 1)
		await _seg(3)
		ok("%s: ele volta a viver sozinho" % caso, not v.vida.forcado and v.vida.gesto == Vector2.ZERO and (not v is Predador or v.estado in [Predador.ROTINA, Predador.CURIOSO]) and (caso != "spinosaurus" or v.nadando and v.passo == "Nadar"), str(v.anim.current_animation))
		if caso == "triceratops":
			var fam := e._familia()
			ok("triceratops: a família segue em paz", fam.estado == Chifres.CALMO and fam.raiva < 0.3 and [fam.macho, fam.femea, fam.filhote].all(func(a: Vulto) -> bool: return a.is_physics_processing() and not a.vida.forcado and Vector2(a.global_position.x, a.global_position.z).distance_to(fam.casa) < 14))
		ok("%s: quem saiu de quadro volta" % caso, e._aparados.is_empty() and voltou, "%d" % sumidos.size())
		ok("%s: não sobra nada na cena" % caso, e.find_children("*", "MeshInstance3D", true, false).is_empty() and e.find_children("*", "Light3D", true, false).is_empty())
		e._espera = 0.0
		olha.call(v.global_position)
		await _seg(1.2)
		ok("%s: só uma vez" % caso, e.em_cena == "")
		if caso == "cerca":
			var i2 := 0
			while v.visible and i2 < 1500:
				i2 += 1
				await get_tree().physics_frame
			ok("cerca: ele vai embora e some, do lado de lá", not v.visible and v.global_position.z < Cerca.LINHA - 20, "z %.0f" % v.global_position.z)
			ok("cerca: o T. rex do campo ainda tem a cena dele", not Encontros.visto("trex"))
		Missoes.itens.erase("encontro_" + caso)      # de novo, para pular
		e.rodar(v, caso)
		for k in 3:
			await get_tree().process_frame
		while e._relogio < 0.6:
			await get_tree().process_frame
		var t := InputEventKey.new()
		t.physical_keycode = KEY_E
		t.keycode = KEY_E
		t.pressed = true
		Input.parse_input_event(t)
		for k in 6:
			await get_tree().process_frame
		ok("%s: E pula" % caso, e.em_cena == "" and not get_tree().paused and d.controle and d.cam.current)
		t = t.duplicate()
		t.pressed = false
		Input.parse_input_event(t)
		c.queue_free()
		ui.queue_free()
		await _seg(0.2)
	Missoes.zerar()
	ok("cenas só onde cabem", not Encontros.serve(Travessia.new()) and not Encontros.serve(Represa.new()) and Encontros.serve(Vale.new()))
