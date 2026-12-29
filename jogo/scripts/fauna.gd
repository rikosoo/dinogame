class_name Fauna
extends Node3D
## Os bichos que vivem no mapa: manadas que pastam e mudam de lugar, carnivoros em ronda e o que eles deixam.
## As manadas sao o alarme do jogador: param de comer, olham para o perigo e fogem dele.

signal alarmou(p: Vector3)

enum {CALMO, ALERTA, FOGE}
const LONGE := 92.0             # daqui para la os animais nem sao simulados
const SOME := 108.0
const VOZ := {"parasaurolophus": "trombone", "stegosaurus": "grunhido", "ankylosaurus": "ronco", "leaellynasaura": "leael_pio", "compsognathus": "pio_grito", "pachycephalosaurus": "grunhido"}
const BRAVOS := {"stegosaurus": "Os espinhos da cauda alcançam quem chega por trás.\nDê espaço ao Estegossauro.", "ankylosaurus": "A clava quebra ossos.\nDê espaço ao Anquilossauro."}
const CARNIVOROS := ["rugido", "assobio", "urro", "chiado", "bramido", "nanuq_ronco"]
## [especie, quantos, por onde a manada passa]
const MANADAS := [
	["parasaurolophus", 4, [[-42, 66], [-24, 72], [-50, 62]]],
	["stegosaurus", 2, [[26, 66], [42, 62], [22, 58]]],
	["parasaurolophus", 5, [[-34, 24], [-38, 8], [-26, 32]]],
	["ankylosaurus", 2, [[30, 4], [42, -2], [24, 12]]],
	["stegosaurus", 2, [[-122, 74], [-134, 64], [-112, 78]]],
	["ankylosaurus", 2, [[-128, -26], [-140, -30], [-116, -18]]],
	["parasaurolophus", 4, [[-44, -36], [-58, -26], [-36, -50]]],
	["stegosaurus", 2, [[58, -28], [66, -12], [52, -44]]],
	["parasaurolophus", 5, [[118, -20], [136, -30], [112, -6]]],
	["ankylosaurus", 2, [[142, 30], [128, 38], [154, 24]]],
	["stegosaurus", 3, [[104, 22], [136, 48], [102, 10]]],
	["parasaurolophus", 3, [[56, 60], [96, 76], [66, 52]]],
]
## Os cantos do mapa sem manada fixa. A cada visita, um bando sorteado: so animais que nao atacam ninguem.
const VAZIOS := [
	[[184, -58], [170, -66], [196, -50]], [[-172, 22], [-160, 30], [-150, 24]], [[-206, -61], [-196, -50], [-214, -48]], [[186, 72], [172, 78], [198, 66]],
	[[-84, -73], [-75, -74], [-93, -56]], [[-182, 72], [-170, 78], [-192, 66]], [[98, -70], [84, -58], [104, -56]], [[212, -24], [208, -38], [216, -8]],
	[[-88, 48], [-76, 40], [-98, 56]], [[-212, -8], [-218, 8], [-206, -20]], [[42, -48], [36, -54], [30, -50]]]
## [especie, quantos]
const PASSANTES := [["leaellynasaura", 5], ["compsognathus", 6], ["parasaurolophus", 3], ["leaellynasaura", 4], ["pachycephalosaurus", 3], ["compsognathus", 5]]
static var sorteio := -1        # os testes fixam; no jogo, cada visita e outra
## [especie, ronda]
const RONDAS := [
	["carnotaurus", [[54, 36], [60, 6], [72, -26, "come"], [84, -44], [98, -18], [94, 38]]],
	["carnotaurus", [[-150, -14, "come"], [-164, -50], [-128, -62], [-104, -44], [-116, -21], [-138, -9]]],
	["dilophosaurus", [[-68, -46], [-80, -36], [-88, -32, "come"], [-104, -34], [-86, -56]]],
	["dilophosaurus", [[-72, -50], [-84, -40], [-91, -30, "come"], [-108, -38], [-80, -54]]],
	["dilophosaurus", [[176, 40], [190, 22], [160, 48], [146, 62, "come"]]],
	["dilophosaurus", [[180, 43], [194, 26], [164, 52], [149, 64, "come"]]],
	["dilophosaurus", [[30, -70], [42, -76], [58, -78], [62, -68], [44, -64]]],
]
## Segundos sem ver carnivoro nenhum ate um deles cruzar o caminho, por dificuldade.
const ENCONTRO := [320.0, 260.0, 190.0, 110.0]
const CARCACAS := [["parasaurolophus", 74, -29, 0.95], ["stegosaurus", -152, -17, 0.85], ["parasaurolophus", -90, -34, 0.7], ["parasaurolophus", 143, 65, 0.85], ["stegosaurus", 126, -40, 0.9]]

## [x, z, giro, modelo, jaleco, sentado, de onde vem o rastro, o que Davi nota]. Gente da Genesis de agora, nao de 22 anos atras.
const CORPOS := [
	[110.5, 45.0, 0.7, "Bento", true, false, Vector2(103, 49), "Crachá da Gênesis. A data é deste mês."],
	[-155.5, -31.0, 2.2, "Nilda", true, false, Vector2(-146, -42), "Jaleco da Gênesis. O rádio na mão está na frequência 17."],
	[-104.0, 28.5, -0.6, "Bento", false, false, Vector2(-97, 36), "Um caçador. Os outros levaram a carga e deixaram ele."],
	[136.5, -61.0, 1.6, "Nilda", true, false, Vector2(147, -57), ""],
	[19.0, 44.0, -1.1, "Bento", true, false, Vector2(10, 50), ""],
	[-190.0, 20.0, 0.2, "Bento", true, true, Vector2(-194, 11), ""],
]

var campo: Node3D
var corpos: Array[Node3D] = []
var rugidos: Rugidos
var bandos: Array[Dictionary] = []
var cacadores: Array[Cacador] = []
var ligados := true             # os testes de outras coisas desligam os cacadores
var _rng := RandomNumberGenerator.new()
var _checa := 0.0
var _bate := 0.0
var _longe := 9.0
var _sem_encontro := 0.0
var _respiro := 0.0             # depois de uma cacada do bando, os outros demoram a aparecer
var _segue := 30.0
var _coracao: AudioStreamPlayer
var _vento: AudioStreamPlayer
var _ao_longe: AudioStreamPlayer3D

## O capim em volta das carcacas esta amassado.
static func pisado(x: float, z: float) -> bool:
	for q: Array in CARCACAS:
		if Vector2(x - q[1], z - q[2]).length() < 5.8:
			return true
	return false

func montar(c: Node3D) -> void:
	campo = c
	_rng.seed = 41
	var acaso := RandomNumberGenerator.new()
	if sorteio >= 0:
		acaso.seed = sorteio
	else:
		acaso.randomize()
	var todas := MANADAS.duplicate()
	for r: Array in VAZIOS:
		var q: Array = PASSANTES[acaso.randi() % PASSANTES.size()]
		var gira := acaso.randi() % r.size()
		todas.append([q[0], q[1], r.slice(gira) + r.slice(0, gira)])
	for m: Array in todas:
		var b := {"especie": m[0], "rota": m[2], "i": 0, "centro": Vector2(m[2][0][0], m[2][0][1]), "membros": [] as Array[Vulto], "estado": CALMO, "t": 0.0, "muda": _rng.randf_range(35, 80), "voz": _rng.randf_range(5, 20), "de": Vector3.INF, "acordada": false, "perto": 0.0}
		for k: int in m[1]:
			var filhote: bool = m[1] > 2 and k == m[1] - 1
			var v: Vulto = campo._novo(m[0], Vector3(b.centro.x, 0, b.centro.y), 0.5 if filhote else _rng.randf_range(0.88, 1.06))
			if VOZ[m[0]] == "leael_pio":
				v.giro = 5.0
			v.desviar = campo.desviar
			v.corpo = (0.35 if m[0] in ["leaellynasaura", "compsognathus"] else 0.9) * v.scale.x
			v.forca = 0.35
			v.set_meta("pasto", _rng.randf_range(0, 5))
			b.membros.append(v)
			_apagar(v)
		bandos.append(b)
	var fora := [[Mundo.INICIO, 104.0], [Mundo.REFUGIO, 24.0], [Mundo.LACO, 18.0], [Mundo.torre(), 26.0], [Mundo.CAMPINA, 24.0], [Mundo.POSTO, 14.0], [Mundo.ESTACAO, 15.0], [Mundo.VILA, 26.0], [Eremita.CAMA, 16.0], [Lembrancas.CASA, 32.0]]
	for a in Lugares.ABRIGOS:
		fora.append([Lugares.ABRIGOS[a], 13.0])
	for r: Array in RONDAS:
		var c2: Cacador = campo._novo(r[0], Vector3(r[1][0][0], 0, r[1][0][1]), 1.0, Cacador.new())
		c2.desviar = campo.desviar
		c2.coberto = campo.no_capim
		c2.longe_de = fora
		c2.insiste = [16.0, 22.0, 34.0, 55.0][Nivel.atual]
		c2.preparar(campo.davi)
		c2.recolher()
		c2.comecar(r[1], _rng.randi() % r[1].size())
		c2.avisou.connect(_avisar)
		cacadores.append(c2)
		campo.predadores.append(c2)
	for q: Array in CARCACAS:
		_carcaca(q)
		var c3 := Vector2(q[1], q[2])
		var fim := Vector2(-11, 7).rotated(q[1])               # por onde ela veio, sangrando
		Restos.rastro(self, [c3 + fim, c3 + fim * 0.55 + Vector2(1.2, 0.6), c3 + fim.normalized() * 2.6], campo.altura, 1.1, 1.3)
	for q: Array in CORPOS:
		var p3: Vector3 = campo.desviar(Vector3(q[0], 0, q[1]), 1.0)
		p3.y = campo.altura(p3.x, p3.z)
		var b3 := Restos.corpo(self, p3, q[2], q[3], q[4], q[5])
		for mi: MeshInstance3D in b3.find_children("*", "MeshInstance3D", true, false):
			mi.visibility_range_end = 75.0
		b3.set_meta("nota", q[7])
		var a3 := Vector2(p3.x, p3.z)
		Restos.rastro(self, [q[6], a3.lerp(q[6], 0.5) + Vector2(0.9, -0.7), a3], campo.altura, 0.9, 1.1)
		corpos.append(b3)
	rugidos = Rugidos.criar(self, campo.davi, ["rugido", "urro", "bramido", "rugido"], 45, 110)
	_coracao = Kit.fonte(self, "coracao", -20)
	_vento = Kit.fonte(self, "capim_loop", -60)
	_vento.play()
	_ao_longe = Kit.fonte3d(self, 260, 16)
	Ruido.ouvido.connect(_ouvir)
	Ruido.distracao.connect(_gravado)

## Uma presa velha: o animal caido, sangue no chao e moscas.
func _carcaca(q: Array) -> void:
	var g := Node3D.new()
	add_child(g)
	g.position = Vector3(q[1], campo.altura(q[1], q[2]), q[2])
	g.rotation.y = q[1]
	var m := Kit.modelo(q[0])
	var a: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	m.scale = Vector3.ONE * q[3]
	m.rotation = Vector3(0, PI, 1.42)
	m.position = Vector3(0, (0.72 if q[0] == "parasaurolophus" else 0.85) * q[3], 0)
	g.add_child(m)
	a.play("Morto")
	a.seek(0.1, true)
	a.pause()
	for d: Array in [[Vector3(0.4, 0, 0.6), 5.0], [Vector3(-1.8, 0, -1.0), 3.2], [Vector3(2.4, 0, 2.6), 1.9]]:
		var s := Decal.new()
		s.texture_albedo = load("res://texturas/sangue.png")
		s.size = Vector3(d[1], 2.2, d[1])
		s.position = d[0]
		s.rotation.y = d[1] * 2.0
		s.modulate = Color(0.75, 0.55, 0.5)
		g.add_child(s)
	var l := OmniLight3D.new()               # um resto de luar, para se notar de longe
	l.position = Vector3(0, 3.4, 1.5)
	l.light_color = Color(0.72, 0.86, 0.95)
	l.light_energy = 1.1
	l.omni_range = 7.5
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	g.add_child(l)
	var som := Kit.fonte3d(g, 16, 2.0)
	som.stream = Kit.som("moscas_loop")
	som.volume_db = -8
	som.play()
	campo._obstaculo(q[1], q[2], 1.4)

func _apagar(v: Vulto) -> void:
	v.parar()
	v.ocupado = false
	v._acao += 1
	v.visible = false
	v.solido(false)
	v.process_mode = Node.PROCESS_MODE_DISABLED

func _acender(b: Dictionary) -> void:
	b.acordada = true
	b.estado = CALMO
	for k in b.membros.size():
		var v: Vulto = b.membros[k]
		v.process_mode = Node.PROCESS_MODE_INHERIT
		v.visible = true
		v.solido(true)
		v.colocar(_vaga(b, k), Vector3(_rng.randf_range(-200, 200), 0, _rng.randf_range(-80, 80)))

## Um lugar seco e sem tronco para o membro k, em volta do centro da manada.
func _vaga(b: Dictionary, k: int) -> Vector3:
	var raio := 3.4 * sqrt(k + 0.6) + 1.5
	for n in 14:
		var a := k * 2.4 + n * 0.7
		raio += 0.3
		var p := Vector2(b.centro.x + cos(a) * raio, b.centro.y + sin(a) * raio)
		if _pasto_bom(p) and p.y > -84 and p.y < 92:
			return campo.desviar(Vector3(p.x, 0, p.y), 1.3)
	return Vector3(b.centro.x, 0, b.centro.y)

## Seco, longe do posto e fora do caminho: manada parada na trilha barraria o jogador.
func _pasto_bom(p: Vector2) -> bool:
	return campo.fundura(p.x, p.y) < 0.12 and campo._do_posto(p.x, p.y) > 5 and absf(p.x - campo.trilha(p.y)) > 5.0 and Mundo.da_estrada(p.x, p.y) > 5.0

func repor() -> void:
	for c in cacadores:
		if c.ativo:
			c.dormir()
		c.i = _rng.randi() % c.rota.size()
		var mais := -1.0
		for k in c.rota.size():               # recomecam no ponto da ronda mais longe do jogador
			var d: float = Vector2(c.rota[k][0], c.rota[k][1]).distance_to(Vector2(campo.davi.global_position.x, campo.davi.global_position.z))
			if d > mais:
				mais = d
				c.i = k
		c.comecar(c.rota, c.i)

func em_perigo() -> bool:
	return cacadores.any(func(c: Cacador) -> bool: return c.cacando())

func _avisar(e: String) -> void:
	campo._calado = maxf(campo._calado, 10.0)
	campo._dizer(e, "Carnotauro: ele corre reto e quase não faz curva. Saia de lado." if e == "carnotaurus" else "Dilofossauro: ele tem medo de luz. Encare-o com a lanterna.")

func vigiar(dt: float, p: Vector3) -> void:
	var onde := Vector2(p.x, p.z)
	var calma: bool = not ligados or campo.licoes.em != "" or campo.lembrancas.dono.ativo or campo.lugares.cinco.em_cena() or campo.lugares.rui.em_cena() or campo.lugares.balsa.em_cena() or campo.lugares.minas.em_cena() or campo.lugares.teatro.em_cena() or campo.sacos.em_cena() or campo._tregua > 0 or campo.bando.ativo or campo.lugares.guia.guiando() or campo.davi.carregando or Missoes.passo["filhote"] == 2 or campo.lugares.torres.na_escada or campo.lugares.torres.no_alto
	_respiro = 35.0 if campo.bando.ativo else maxf(0.0, _respiro - dt)
	calma = calma or _respiro > 0
	# na primeira missao a trilha ja tem o T. rex, o bando e o lago: nenhum outro caca quem anda por ela, nem vem visitar
	var comeco: bool = not Missoes.feita("principal")
	var primeira: bool = comeco and absf(p.x - campo.trilha(p.z)) < 12.0
	for c in cacadores:
		c.sossego = calma or primeira
		if c.ativo:
			if c.lugar().distance_to(onde) > SOME or not ligados:
				c.dormir()
		else:
			c.ao_longe(dt)
			if ligados and c._onde.distance_to(onde) < LONGE and c._onde.distance_to(onde) > 34:
				c.acordar(p)
	if campo.em_perigo() or campo._rex.ativo or cacadores.any(func(c: Cacador) -> bool: return c.ativo and c.distancia(p) < 34):
		_sem_encontro = 0.0
	elif not calma and not comeco:
		_sem_encontro += dt
		if _sem_encontro > ENCONTRO[Nivel.atual]:
			_sem_encontro = 0.0 if _encontro(onde) else ENCONTRO[Nivel.atual] - 5.0
	_checa -= dt
	var ver := _checa < 0
	if ver:
		_checa = 0.3
		for b3 in corpos:
			if b3.get_meta("nota") != "" and b3.global_position.distance_to(p) < 3.2 and campo._calado <= 0:
				campo.legenda.emit(b3.get_meta("nota"), 5.0)
				b3.set_meta("nota", "")
	for b in bandos:
		_cuidar(b, dt, p, ver)
	_segue -= dt
	if _segue < 0:                            # de vez em quando um cacador vai atras de uma manada
		_segue = _rng.randf_range(25, 50)
		for c in cacadores:
			if c.ativo and c.estado == Predador.ROTINA:
				for b in bandos:
					if b.acordada and b.centro.distance_to(c.lugar()) < 60:
						c.perto_de = Vector3(b.centro.x, 0, b.centro.y)
	_ouvidos(dt, p)

## Um Dilofossauro que estava longe passa a frente do jogador. E um encontro curto: foge da luz, ou segue adiante.
func _encontro(p: Vector2) -> bool:
	var v := Vector2(campo.davi.velocity.x, campo.davi.velocity.z)
	var rumo := v.normalized() if v.length() > 0.5 else Vector2(-sin(campo.davi.cam.yaw), -cos(campo.davi.cam.yaw))
	for c in cacadores:
		if c.especie != "dilophosaurus" or c.ativo or c.esquece > 0 or c.lugar().distance_to(p) < SOME:
			continue
		var serve := func(q: Vector2) -> bool:
			return c.limitar(Vector3(q.x, 0, q.y)).distance_to(Vector3(q.x, 0, q.y)) < 0.1 and absf(q.x) < 234 and q.y > -86 and q.y < 90 and not campo.aberto(q) and campo.fundura(q.x, q.y) < 0.05 and campo._do_posto(q.x, q.y) > 6
		if campo.aberto(p) or campo._do_posto(p.x, p.y) < 14:      # ali quem manda e o T. rex, ou e abrigo
			return false
		for n in 40:                                 # vem de fora da visao, cruza na frente e some do outro lado
			var g := randf_range(1.05, 2.0) * (1.0 if n % 2 else -1.0)
			var de := p + rumo.rotated(g) * randf_range(37, 46)
			var meio := p + rumo.rotated(-signf(g) * randf_range(0.0, 0.7)) * randf_range(10, 17)
			var fim := p + rumo.rotated(-g * 0.8) * 64.0
			if serve.call(de) and serve.call(meio) and serve.call((de + meio) / 2):
				c.visitar([[de.x, de.y], [meio.x, meio.y], [fim.x, fim.y]])
				return true
		return false
	return false

func _cuidar(b: Dictionary, dt: float, p: Vector3, ver: bool) -> void:
	var d: float = b.centro.distance_to(Vector2(p.x, p.z))
	b.muda -= dt
	if not b.acordada:
		if b.muda < 0:
			_mudar_de_pasto(b)
		if d < LONGE:
			_acender(b)
		return
	if d > SOME:
		b.acordada = false
		for v: Vulto in b.membros:
			_apagar(v)
		return
	b.t += dt
	match b.estado:
		CALMO:
			if ver:
				var perigo := _perigo(b)
				if perigo != Vector3.INF:
					_alertar(b, perigo)
					return
			if b.muda < 0:
				_mudar_de_pasto(b)
				for k in b.membros.size():
					var v: Vulto = b.membros[k]
					v.ocupado = false
					v._acao += 1
					v.ir(_vaga(b, k), v._d.andar * _rng.randf_range(0.95, 1.2))
			_pastar(b, dt, p)
		ALERTA:
			for v: Vulto in b.membros:
				var g: Vector3 = b.de - v.global_position
				v.rotation.y = rotate_toward(v.rotation.y, atan2(-g.x, -g.z), dt * 1.8)
			if b.t > 2.6:
				_fugir(b)
		FOGE:
			if b.t > 8.0:
				b.estado = CALMO
				b.t = 0.0

func _mudar_de_pasto(b: Dictionary) -> void:
	b.i = (b.i + 1) % b.rota.size()
	b.centro = Vector2(b.rota[b.i][0], b.rota[b.i][1])
	b.muda = _rng.randf_range(45, 100)

func _pastar(b: Dictionary, dt: float, p: Vector3) -> void:
	b.voz -= dt
	if b.voz < 0:
		b.voz = _rng.randf_range(14, 34)
		b.membros.pick_random().falar(VOZ[b.especie], 1)
	var colado := false
	var bravo := false
	for k in b.membros.size():
		var v: Vulto = b.membros[k]
		var d := v.distancia(p)
		if d < 4.2 * v.scale.x + 0.4 and not campo.davi.morto:
			colado = true
			if BRAVOS.has(b.especie):
				if bravo:
					continue
				bravo = true
				_defender(b, v, dt, p)
			elif v.destino == Vector3.INF:    # da licenca, sem susto
				v.ocupado = false
				v._acao += 1
				var fora := ((v.global_position - p) * Vector3(1, 0, 1)).normalized()
				v.ir(campo.desviar(v.global_position + fora * 5.0, 1.3), v._d.andar * 1.6)
		if v.ocupado or v.destino != Vector3.INF:
			continue
		var t: float = v.get_meta("pasto") - dt
		if t < 0:
			t = _rng.randf_range(1.5, 5.0)
			if _rng.randf() < 0.58:
				v.agir("Baixar", "mastiga", -4)
			else:
				var a := _rng.randf() * TAU
				var q := Vector2(v.global_position.x, v.global_position.z) + Vector2.from_angle(a) * _rng.randf_range(3, 7)
				if q.distance_to(b.centro) > 14:
					var u := _vaga(b, k)
					q = Vector2(u.x, u.z)
				if _pasto_bom(q):
					v.ir(Vector3(q.x, 0, q.y), v._d.andar * _rng.randf_range(0.85, 1.1))
		v.set_meta("pasto", t)
	if not colado:
		b.perto = maxf(0.0, b.perto - dt * 0.7)

## Estegossauro e Anquilossauro nao fogem de gente: avisam e, se ela insiste, dao com a cauda.
func _defender(b: Dictionary, v: Vulto, dt: float, p: Vector3) -> void:
	if campo.davi.mov.agachado and campo.davi.mov.velocidade() < 0.3:      # escondido e quieto nao e ameaca
		return
	var antes: float = b.perto
	b.perto += dt * (0.4 if campo.davi.mov.velocidade() < 0.3 else 1.0)
	if antes < 0.4 and b.perto >= 0.4:
		v.ocupado = false
		v.parar()
		v.agir("Alerta", VOZ[b.especie], 6)
		campo._dizer("cauda", "Ele balança a cauda: é um aviso. Afaste-se.")
	elif b.perto > 3.2 and not Nivel.paz():
		b.perto = -2.0
		v.ocupado = false
		v._acao += 1
		v.agir("Golpe", "impacto", 0)
		await campo._esperar(0.55)
		if is_instance_valid(v) and v.distancia(campo.davi.global_position) < 4.6 * v.scale.x + 0.4:
			if campo.davi.ferimentos < Davi.VIDAS - 1:      # machuca, mas nao e quem mata
				campo.davi.ferir(Nivel.dano(1), v.global_position, BRAVOS[b.especie])

## O carnivoro mais perto da manada, se ela ja da por ele.
func _perigo(b: Dictionary) -> Vector3:
	var menor := 33.0
	var onde := Vector3.INF
	for r: Predador in campo.predadores:
		if not r.ativo or not r.visible or r.especie in ["quetzalcoatlus", "spinosaurus"]:
			continue
		var d: float = b.centro.distance_to(Vector2(r.global_position.x, r.global_position.z))
		if d < menor:
			menor = d
			onde = r.global_position
	return onde

func _alertar(b: Dictionary, de: Vector3) -> void:
	b.estado = ALERTA
	b.t = 0.0
	b.de = de
	for v: Vulto in b.membros:
		v.ocupado = false
		v._acao += 1
		v.parar()
		v.agir("Alerta")
	b.membros[0].falar("alarme", 8)
	alarmou.emit(de)
	campo._calado = maxf(campo._calado, 9.0)
	if Vector3(b.centro.x, 0, b.centro.y).distance_to(campo.davi.global_position * Vector3(1, 0, 1)) < 60:
		campo._dizer("manada_alerta", "A manada parou de comer e olha para o mesmo lado. Tem um carnívoro ali.")

func _fugir(b: Dictionary) -> void:
	b.estado = FOGE
	b.t = 0.0
	b.muda = _rng.randf_range(40, 80)
	var c := Vector3(b.centro.x, 0, b.centro.y)
	var fora: Vector3 = ((c - b.de) * Vector3(1, 0, 1)).normalized()
	if fora.length() < 0.5:
		fora = Vector3.RIGHT
	var q := c
	for g: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.4]:     # nem para o lago nem para o barranco
		q = c + fora.rotated(Vector3.UP, g) * 30.0
		if absf(q.x) < 232 and q.z > -78 and q.z < 88 and _pasto_bom(Vector2(q.x, q.z)) and absf(q.x - campo.trilha(q.z)) > 11 and Mundo.da_estrada(q.x, q.z) > 11:
			break
	b.centro = Vector2(clampf(q.x, -232, 232), clampf(q.z, -78, 88))
	for k in b.membros.size():
		var v: Vulto = b.membros[k]
		v.ocupado = false
		v._acao += 1
		v.ir(_vaga(b, k), v._d.correr * _rng.randf_range(0.9, 1.08))

## Correr perto delas espanta. Andar, nao.
func _ouvir(pos: Vector3, alcance: float) -> void:
	if alcance < 13:
		return
	for b in bandos:
		if b.acordada and b.estado == CALMO and b.centro.distance_to(Vector2(pos.x, pos.z)) < 20 and not BRAVOS.has(b.especie):
			b.de = pos
			_fugir(b)

## O gravador: voz de carnivoro espanta, a voz da propria especie chama, e fogo afasta.
func _gravado(pos: Vector3, alcance: float, som: String) -> void:
	for b in bandos:
		var d: float = b.centro.distance_to(Vector2(pos.x, pos.z))
		if not b.acordada or b.estado != CALMO:
			continue
		if som in CARNIVOROS and d < alcance * 1.5 or som == "fogo" and d < 18 or som == "alarme" and d < 45:
			_alertar(b, pos)
		elif som == VOZ[b.especie] and d < 60 and d > 7:
			b.centro = b.centro.move_toward(Vector2(pos.x, pos.z), d - 5.0)
			b.muda = 40.0
			for k in b.membros.size():
				var v: Vulto = b.membros[k]
				v.ocupado = false
				v._acao += 1
				v.ir(_vaga(b, k), v._d.andar * 1.6)

## O coracao dispara com um carnivoro perto; ao longe, a mata tem voz.
func _ouvidos(dt: float, p: Vector3) -> void:
	var menor := 36.0
	for r: Predador in campo.predadores:
		if r.ativo and r.visible and r.especie != "quetzalcoatlus" and not (r.especie == "spinosaurus" and absf(p.z + 27) > 24):
			menor = minf(menor, r.distancia(p))
	_bate -= dt
	if menor < 35 and _bate < 0 and not campo.davi.morto:
		var k := 1.0 - menor / 36.0
		_bate = lerpf(1.35, 0.62, k)
		_coracao.volume_db = lerpf(-22, -5, k)
		_coracao.pitch_scale = lerpf(0.95, 1.2, k)
		_coracao.play()
	var aberto := Mundo.CHARNECA.has_point(Vector2(p.x, p.z)) or p.z < 46 and p.z > -8 and absf(p.x) < 58
	_vento.volume_db = move_toward(_vento.volume_db, -11.0 if aberto else -60.0, dt * 14.0)
	_longe -= dt
	if _longe < 0:
		_longe = _rng.randf_range(9, 24)
		if campo._calado <= 0:
			var a := _rng.randf() * TAU
			_ao_longe.global_position = p + Vector3(cos(a), 0.15, sin(a)) * _rng.randf_range(45, 80)
			_ao_longe.stream = Kit.som(["coruja", "coruja", "trombone", "canto_gigante", "ronco", "estalo_mata", "grunhido"].pick_random())
			_ao_longe.pitch_scale = _rng.randf_range(0.88, 1.08)
			_ao_longe.volume_db = -3
			_ao_longe.play()
