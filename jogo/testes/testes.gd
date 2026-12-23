extends Node
## Testes automaticos. Regras: godot --headless --path jogo res://testes/testes.tscn -- regras|area|campo
var falhas := 0

func ok(n: String, v: bool, d := "") -> void:
	print("%s %s  %s" % ["ok   " if v else "FALHA", n, d])
	if not v:
		falhas += 1

func _ready() -> void:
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
		d.mov.vel = Vector2.ZERO
		d.cam.yaw = yaw
	await _seg(0.5)
	ok("fica no chão", d.is_on_floor() and absf(d.global_position.y) < 0.05, "y %.3f" % d.global_position.y)
	por.call(Vector3(4, 0.02, 10))
	Input.action_press("frente")
	await _seg(5)
	ok("anda 5 s", absf(10 - d.global_position.z - 9.4) < 0.5, "%.2f m" % (10 - d.global_position.z))
	ok("barulho andando na terra", ouvidos.max() == 6.0)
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
	ok("metal amplifica", is_equal_approx(ouvidos.max(), 10.8) and d.piso == "Metal", "%.1f m" % ouvidos.max())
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

func campo() -> void:
	_acelerar()
	var barulhento := OS.get_cmdline_user_args().size() > 1
	var c := Campo.new()
	add_child(c)
	var falas := []
	c.legenda.connect(func(t: String, _s: float) -> void: falas.append(t))
	var d := c.davi
	await _seg(1)
	Input.action_press("frente")
	if barulhento:
		Input.action_press("correr")
	var parado := 0.0
	var antes := d.global_position
	var t := 0.0
	while not c.eventos.has("fim") and t < 220:
		var p := d.global_position
		var alvo := Vector3(c.trilha(p.z - 3), 0, p.z - 3) if p.z > -80 else c.torre + Vector3(0, 0, 3)
		if c.eventos.has("torre"):
			_soltar()
		elif not barulhento and c.eventos.get("rex", "") in ["espera", "passando"]:
			Input.action_release("frente")      # espera em silencio
		else:
			Input.action_press("frente")
		d.cam.yaw = atan2(p.x - alvo.x, p.z - alvo.z)
		await _seg(0.5)
		t += 0.5
		if Input.is_action_pressed("frente"):
			parado = parado + 0.5 if d.global_position.distance_to(antes) < 0.2 else 0.0
			if parado > 4:
				break
		antes = d.global_position
	print("     ", c.eventos, " ", int(t), " s")
	ok("percorre a trilha até a torre", c.eventos.has("fim"), "parou em %s" % d.global_position)
	ok("Deinonychus apareceu", c.eventos.get("raptor", 0) > 0, str(c.eventos.get("raptor", 0)))
	ok("T. rex reagiu certo", c.eventos.get("rex", "") == ("rugiu" if barulhento else "silencio"), c.eventos.get("rex", ""))
	ok("pterossauro e manada", c.eventos.get("ptero", "") == "saiu" and c.eventos.has("manada"))
	ok("a voz se repete igual", falas.size() >= 2 and falas[-1] == falas[-2])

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
