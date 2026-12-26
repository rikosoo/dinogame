class_name Patio
extends Node3D
## Secundaria Busca, Pingo, na Estrada Reta. No patio de carga ha um T. rex jovem, criado por uma tratadora que ele
## agora prende na guarita, sem querer. Ele ataca, mas larga tudo para buscar uma pedra. De pedra em pedra da para
## leva-lo ate o conteiner onde cresceu: a porta fecha sozinha atras dele.

const MISSAO := "pingo"
const AREA := Rect2(25, 47, 54, 48)              # x, z do patio
const ENTRADA := Vector2(18.5, 69)
const GUARITA := Vector2(38, 90)
const CASA := Vector2(39, 83)                    # onde ele fica, na frente da guarita
const PORTA := Vector2(66, 66)                   # a boca do conteiner, virada para oeste
const COMPRIDO := 12.0
const MEIA := 1.6                                # meia largura
const FUNDO := 72.8                              # ate onde ele entra
const FORA := [Vector2(52, 70), 36.0]            # o Carnotauro nao chega aqui
const MONTES := [Vector2(20.5, 66), Vector2(47, 74), Vector2(57, 88)]    # brita: daqui saem as pedras
const FECHADOS := [[Vector2(46, 60), 0.0, Color(0.30, 0.42, 0.50)], [Vector2(56, 78.5), 0.12, Color(0.55, 0.50, 0.30)], [Vector2(62, 53), 0.0, Color(0.36, 0.42, 0.30)]]

var c: Planicie
var l: Lugares
var pingo: Pingo
var dalva: Vulto
var montes: Array[Ponto] = []
var falar: Ponto
var pino: Ponto
var fundos: Ponto
var presente: Ponto
var fechado := false
var _folhas: Array[Node3D] = []                  # as duas portas da frente
var _tranca: StaticBody3D                        # so barra com a porta fechada
var _tras: Node3D
var _barra_tras: StaticBody3D
var _caixa: Node3D                               # o conteiner inteiro, que treme
var _porta_guarita: Node3D
var _chapa: AudioStreamPlayer3D
var _bate := 0.0
var _batida := 0.0
var _saiu := -1.0
var _serra: Array[Vulto] = []
var _t := 0.0
var _falando := false

static func limpo(q: Vector2) -> bool:
	return AREA.grow(3.0).has_point(q) or q.distance_to(ENTRADA) < 5.0

static func sem_grama(q: Vector2) -> bool:
	return Rect2(PORTA.x - 1.0, PORTA.y - 2.0, COMPRIDO + 2.0, 4.0).has_point(q) or q.distance_to(GUARITA) < 2.6 or MONTES.any(func(m: Vector2) -> bool: return q.distance_to(m) < 1.6)

## O patio foi aplainado: 1 dentro dele, 0 longe.
static func plano(x: float, z: float) -> float:
	var dx := maxf(maxf(AREA.position.x - x, x - AREA.end.x), 0.0)
	var dz := maxf(maxf(AREA.position.y - z, z - AREA.end.y), 0.0)
	return 1.0 - smoothstep(1.0, 9.0, Vector2(dx, dz).length())

func passo() -> int:
	return Missoes.passo[MISSAO]

func em_curso() -> bool:
	return passo() >= 0 and passo() < 6

# ---------- montagem ----------

func montar(campo: Planicie) -> void:
	c = campo
	l = c.l
	c.add_child(self)
	_cerca()
	_conteiner()
	for q: Array in FECHADOS:
		_fechado(q[0], q[1], q[2])
	_guarita()
	for q: Vector2 in MONTES:
		_monte(q)
	pingo = c._novo("trex", c._em(CASA), Pingo.ESCALA, Pingo.new())
	_pele_nova()
	pingo.desviar = _desviar
	pingo.rodear = _rodear
	pingo.casa = CASA
	pingo.area = AREA
	pingo.olha = c._em(GUARITA)
	pingo.criar(c.davi)
	pingo.recolher()
	pingo.viu.connect(_viu)
	pingo.buscou.connect(_buscou)
	c.predadores.append(pingo)
	dalva = c._novo("nilda", c._em(GUARITA), 0.97)
	dalva.remove_from_group("animais")
	for mi: MeshInstance3D in dalva.find_children("*", "MeshInstance3D", true, false):      # o uniforme velho da Genesis
		for i in mi.mesh.get_surface_count():
			var n := mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			if n in ["nilda_lenco", "nilda_manto"]:
				mi.set_surface_override_material(i, l._cor(Color(0.30, 0.27, 0.23) if n == "nilda_lenco" else Color(0.55, 0.23, 0.08), 0.0, 0.9))
	falar = l._ponto(dalva, Vector3(0, 1.2, 0), "Falar com Dalva", 0.0, 2.8)
	falar.usado.connect(_conversar)

## Mais novo, mais claro e mais listrado do que os adultos.
func _pele_nova() -> void:
	var m := Kit.material("dino_trex").duplicate() as ShaderMaterial
	m.set_shader_parameter("cor", Color(0.52, 0.44, 0.31))
	for mi: MeshInstance3D in pingo.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.get_surface_override_material(i) == Kit.material("dino_trex"):
				mi.set_surface_override_material(i, m)

func _cerca() -> void:
	var li := []
	var a := AREA
	var poe := func(x: float, z: float, giro: float) -> void:
		li.append(Transform3D(Basis(Vector3.UP, giro).scaled(Vector3(1.02, 1.1, 1)), Vector3(x, c.altura(x, z) - 0.05, z)))
	var x := a.position.x + 1
	while x < a.end.x:
		poe.call(x, a.position.y, 0.0)
		poe.call(x, a.end.y, 0.0)
		x += 2.0
	var z := a.position.y + 1
	while z < a.end.y:
		if absf(z - ENTRADA.y) > 8.0:
			poe.call(a.position.x, z, PI / 2)
		z += 2.0
	c._espalhar("Grade", li)
	for s: float in [a.position.y, a.end.y]:
		c._parede(Vector3(a.get_center().x, 2, s), Vector3(a.size.x, 8, 0.3))
	for q: Array in [[a.position.y, ENTRADA.y - 8.0], [ENTRADA.y + 8.0, a.end.y]]:
		c._parede(Vector3(a.position.x, 2, (q[0] + q[1]) / 2), Vector3(0.3, 8, q[1] - q[0]))
	# o portico da entrada, com o nome
	var g := l._grupo(Vector2(a.position.x, ENTRADA.y))
	for s: float in [-7.6, 7.6]:
		l._bloco(g, Vector3(0, 2.6, s), Vector3(0.3, 5.4, 0.3), Kit.material("metal"))
	l._bloco(g, Vector3(0, 4.9, 0), Vector3(0.16, 1.0, 15.4), l._cor(Color(0.16, 0.20, 0.17), 0, 0.7), false)
	l._placa(g, "PÁTIO DE CARGA", Vector3(-0.1, 4.92, 0), 0.0105, Color(0.88, 0.85, 0.74), Vector3(0, -PI / 2, 0))
	# o chao batido, com marcas de roda
	var terra := l._cor(Color(0.13, 0.10, 0.075), 0.0, 1.0)
	for k in 13:
		for s: float in [-0.9, 0.9]:
			l._bloco(l, Vector3(20 + k * 3.4, c.altura(20 + k * 3.4, 69 - k * 0.2) + 0.03, 69 - k * 0.2 + s), Vector3(3.0, 0.012, 0.34), terra, false, Vector3(0, 0.06, 0))

func _lata(cor: Color) -> ShaderMaterial:
	var m := Sala.velho("metal").duplicate() as ShaderMaterial
	m.set_shader_parameter("cor", cor * 1.7)
	m.set_shader_parameter("musgo", 0.15)
	return m

## Costelas de chapa, o que faz um conteiner parecer um conteiner.
func _costelas(g: Node3D, de: Vector3, comp: float, alto: float, m: Material, passo_ := 0.42) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3(0.20, alto, 0.09)
	b.material = m
	mm.mesh = b
	mm.instance_count = int(comp / passo_)
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(), de + Vector3((i + 0.5) * passo_, 0, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	g.add_child(mi)

func _fechado(q: Vector2, giro: float, cor: Color) -> void:
	var g := l._grupo(q, giro)
	var m := _lata(cor)
	l._bloco(g, Vector3(0, 1.5, 0), Vector3(9.0, 2.9, 2.7), m)
	for s: float in [-1.0, 1.0]:
		_costelas(g, Vector3(-4.4, 1.5, s * 1.37), 8.8, 2.6, m)
	l._placa(g, "GÊNESIS", Vector3(0, 1.9, 1.45), 0.0078, Color(0.90, 0.87, 0.76))
	for k: float in [-3.4, -1.1, 1.1, 3.4]:
		var o := Vector2(k, 0).rotated(-giro)
		c._obstaculo(q.x + o.x, q.y + o.y, 1.7)

func _solido(pai: Node3D, p: Vector3, tam: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	f.shape = s
	b.add_child(f)
	b.position = p
	pai.add_child(b)
	return b

## O conteiner aberto: palha no chao, riscos de altura na parede e uma mola na porta.
func _conteiner() -> void:
	var g := l._grupo(PORTA)
	_caixa = g
	var m := _lata(Color(0.52, 0.20, 0.10))
	var alto := 3.5
	var x := COMPRIDO / 2
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(x, alto / 2, s * (MEIA + 0.05)), Vector3(COMPRIDO, alto, 0.08), m)
		_costelas(g, Vector3(0.1, alto / 2, s * (MEIA + 0.12)), COMPRIDO - 0.2, alto - 0.2, m)
		l._bloco(g, Vector3(0.05, alto / 2, s * (MEIA + 0.05)), Vector3(0.2, alto + 0.05, 0.22), m)
	l._bloco(g, Vector3(x, alto + 0.04, 0), Vector3(COMPRIDO, 0.1, MEIA * 2 + 0.2), m)
	l._bloco(g, Vector3(x, 0.02, 0), Vector3(COMPRIDO, 0.05, MEIA * 2), Sala.velho("madeira"), false)
	l._bloco(g, Vector3(x + 1.5, 0.07, 0), Vector3(7.0, 0.07, 2.7), l._cor(Color(0.42, 0.33, 0.15), 0, 1.0), false)     # palha
	for k in 6:                                      # a altura dele, mes a mes
		l._bloco(g, Vector3(0.9, 0.35 + k * 0.42, -MEIA + 0.01), Vector3(0.34 + 0.04 * k, 0.025, 0.012), l._cor(Color(0.90, 0.86, 0.72)), false)
	l._placa(g, "PINGO", Vector3(1.9, 2.55, -MEIA + 0.03), 0.0040, Color(0.92, 0.88, 0.74), Vector3(0, 0, 0.05))
	l._placa(g, "GÊNESIS", Vector3(x, 2.3, MEIA + 0.2), 0.0098, Color(0.92, 0.88, 0.76))
	l._luz(g, Vector3(7.5, 2.9, 0), Color(1.0, 0.72, 0.40), 1.7, 8.0)
	l._bola(g, Vector3(7.5, 3.3, 0), 0.09, Kit.material("brilho"))
	for s: float in [-1.0, 1.0]:                     # as folhas da porta, abertas para fora
		var f := Node3D.new()
		f.position = Vector3(-0.05, 0, s * MEIA)
		g.add_child(f)
		l._bloco(f, Vector3(0, alto / 2, -s * MEIA / 2), Vector3(0.08, alto - 0.05, MEIA - 0.02), m, false)
		for q: float in [0.45, 1.05]:
			l._roda(f, Vector3(-0.08, alto / 2, -s * q), 0.025, alto - 0.3, Kit.material("metal"))
		f.set_meta("lado", s)
		_folhas.append(f)
	_tranca = _solido(g, Vector3(-0.05, alto / 2, 0), Vector3(0.12, alto, MEIA * 2))
	_tras = Node3D.new()                             # a porta dos fundos, que deita como rampa
	_tras.position = Vector3(COMPRIDO, 0.05, 0)
	g.add_child(_tras)
	l._bloco(_tras, Vector3(0, alto / 2, 0), Vector3(0.10, alto - 0.05, MEIA * 2), m, false)
	_barra_tras = _solido(g, Vector3(COMPRIDO, alto / 2, 0), Vector3(0.12, alto, MEIA * 2))
	pino = l._ponto(g, Vector3(-0.35, 1.3, MEIA + 0.55), "Segure para passar o pino na porta", 1.8, 2.6)
	pino.usado.connect(_decidir.bind("preso"))
	fundos = l._ponto(g, Vector3(COMPRIDO + 0.2, 1.3, MEIA + 0.6), "Segure para abrir a porta dos fundos", 1.8, 2.6)
	fundos.usado.connect(_decidir.bind("solto"))
	var alavanca := l._bloco(g, Vector3(COMPRIDO - 0.1, 1.4, MEIA + 0.28), Vector3(0.07, 0.7, 0.07), Kit.material("vermelho"), false, Vector3(0.4, 0, 0))
	alavanca.name = "Alavanca"

func _guarita() -> void:
	var g := l._grupo(GUARITA)
	var m := Sala.velho("reboco")
	var esc := Sala.velho("escuro")
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(s * 1.45, 1.35, 0), Vector3(0.14, 2.7, 3.0), m)
		l._bloco(g, Vector3(s * 1.0, 1.35, -1.45), Vector3(0.95, 2.7, 0.14), m)
	l._bloco(g, Vector3(0, 1.35, 1.45), Vector3(3.0, 2.7, 0.14), m)
	l._bloco(g, Vector3(0, 2.76, 0), Vector3(3.5, 0.14, 3.5), esc)
	l._bloco(g, Vector3(0, 2.5, -1.45), Vector3(1.1, 0.5, 0.14), m)
	_porta_guarita = Node3D.new()                    # com um postigo gradeado: e por ali que ela fala
	_porta_guarita.position = Vector3(-0.53, 0, -1.47)
	g.add_child(_porta_guarita)
	l._bloco(_porta_guarita, Vector3(0.53, 0.68, 0), Vector3(1.06, 1.36, 0.07), esc, false)
	l._bloco(_porta_guarita, Vector3(0.53, 2.05, 0), Vector3(1.06, 0.42, 0.07), esc, false)
	for k in 6:
		l._bloco(_porta_guarita, Vector3(0.08 + k * 0.18, 1.6, 0), Vector3(0.03, 0.5, 0.03), Kit.material("metal"), false)
	for k in 5:                                      # unhas na chapa
		l._bloco(_porta_guarita, Vector3(0.30 + k * 0.09, 0.85 - 0.03 * k, -0.04), Vector3(0.018, 0.62, 0.008), l._cor(Color(0.62, 0.60, 0.56), 0.4, 0.4), false, Vector3(0, 0, 0.22))
	_barra_guarita = _solido(g, Vector3(0, 1.35, -1.47), Vector3(1.1, 2.7, 0.1))
	l._luz(g, Vector3(0, 2.2, 0.2), Color(1.0, 0.76, 0.45), 1.6, 5.0)
	_chapa = Kit.fonte3d(g, 80, 2)
	_chapa.stream = Kit.som("chapa")
	_chapa.position = Vector3(0, 1.5, -1.5)
	c._obstaculo(GUARITA.x, GUARITA.y, 2.3)
	presente = l._ponto(g, Vector3(0.6, 1.0, -2.0), "Pegar o que Dalva separou", 0.0, 2.6)
	l._modelo(presente, "Caixote", Vector3(0.9, -1.0, 0.0), Vector3(0, 0.3, 0), 0.8)
	presente.usado.connect(func() -> void:
		if not Missoes.pegar("dalva"):
			return
		c.davi._tocar(Kit.som("item"), -6, 0.8)
		Mochila.por("sinalizador", 2)
		Mochila.por("curativo", 2)
		c.legenda.emit("Dois sinalizadores, dois curativos e uma pedra lisa, polida de tanto ir e voltar.", 5.5)
		acertar()
		c.guardar())

var _barra_guarita: StaticBody3D

func _monte(q: Vector2) -> void:
	var g := l._grupo(q, q.x)
	var r := RandomNumberGenerator.new()
	r.seed = int(q.x * 7)
	for k in 26:
		var d := Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * 0.95
		l._bola(g, Vector3(d.x, 0.10 + 0.42 * (1.0 - d.length()), d.y), r.randf_range(0.08, 0.17), Kit.material("pedra"), 0.75)
	var p := l._ponto(g, Vector3(0, 0.6, 0), "Encher a mochila de pedras", 0.0, 3.0)
	p.usado.connect(func() -> void:
		c.davi._tocar(Kit.som("pedra_bate"), -10, 1.2)
		Mochila.por("pedra", Mochila.MAXIMO["pedra"])
		Mochila.atual = "pedra")
	montes.append(p)

# ---------- por onde ele anda ----------

func na_boca(p: Vector3) -> bool:
	return absf(p.z - PORTA.y) < MEIA and p.x > PORTA.x and p.x < PORTA.x + COMPRIDO

## As paredes do conteiner so deixam entrar pela frente.
func _desviar(p: Vector3, raio: float) -> Vector3:
	if _saiu >= 0:
		return p
	var antes := pingo.global_position
	var r := Rect2(PORTA.x - 0.6, PORTA.y - MEIA - raio, COMPRIDO + 1.2, (MEIA + raio) * 2)
	if na_boca(antes) or r.has_point(Vector2(p.x, p.z)) and absf(antes.z - PORTA.y) < 0.75 and antes.x < PORTA.x + 0.2 and not fechado:
		p.z = clampf(p.z, PORTA.y - 0.65, PORTA.y + 0.65)
		p.x = minf(p.x, FUNDO + 0.3)
		return p
	p = c.desviar(p, raio)
	if r.has_point(Vector2(p.x, p.z)):
		if antes.x <= r.position.x + 0.05:
			p.x = r.position.x
		else:
			p.z = r.position.y if p.z < PORTA.y else r.end.y
	return pingo.limitar(p)

func _rodear(de: Vector3, ate: Vector3) -> Vector3:
	var frente := Vector3(PORTA.x - 4.5, 0, PORTA.y)
	if na_boca(ate) and not na_boca(de):
		if absf(de.z - PORTA.y) < 0.6 and de.x < PORTA.x + 0.2:
			return Vector3(FUNDO, 0, PORTA.y)
		if de.x > PORTA.x - 2.0:                     # esta ao lado dele: da a volta
			return Vector3(PORTA.x - 4.0, 0, PORTA.y + signf(de.z - PORTA.y) * 4.5)
		return frente if Vector2(de.x - frente.x, de.z - frente.z).length() > 0.5 else Vector3(PORTA.x, 0, PORTA.y)
	if na_boca(de) and not na_boca(ate):
		return frente
	return ate

# ---------- estado ----------

func repor() -> void:
	_saiu = -1.0
	_falando = false
	var p := passo()
	fechado = p >= 4 and Missoes.pingo != "solto"
	_pousar_portas()
	pingo.preso = p >= 4
	pingo.manso = false
	if p >= 0 and p < 4 or fechado:
		var onde := Vector2(FUNDO, PORTA.y) if fechado else CASA
		pingo.ativar(c._em(onde), c._em(PORTA) if fechado else c._em(GUARITA))
		pingo.atencao = 0.0
	else:
		pingo.recolher()
	_por_dalva()
	acertar()
	_familia()

func _pousar_portas() -> void:
	for f in _folhas:
		f.rotation.y = 0.0 if fechado else float(f.get_meta("lado")) * 1.95
	_tranca.collision_layer = 1 if fechado else 0
	var caiu: bool = Missoes.pingo == "solto"
	_tras.rotation.z = -PI / 2 + 0.03 if caiu else 0.0
	_barra_tras.collision_layer = 0 if caiu else 1

func _por_dalva() -> void:
	var p := passo()
	var livre := p >= 4
	dalva.visible = p >= 0
	_porta_guarita.rotation.y = 1.9 if livre else 0.0
	_barra_guarita.collision_layer = 0 if livre else 1
	if p < 4:
		dalva.colocar(c._em(GUARITA + Vector2(0, -0.55)), c._em(CASA))
	elif p < 6:
		dalva.colocar(c._em(PORTA + Vector2(-2.6, 3.6)), c._em(PORTA))
	else:
		dalva.colocar(c._em(PORTA + Vector2(-1.4, 2.8)) if Missoes.pingo == "preso" else c._em(GUARITA + Vector2(-2.6, -2.4)), c._em(PORTA) if Missoes.pingo == "preso" else c._em(Vector2(96, 62)))

func acertar() -> void:
	var p := passo()
	falar.ativo = p == 4 and not _falando or p >= 6
	pino.ativo = p == 5
	fundos.ativo = p == 5
	pino.progresso = 0.0
	fundos.progresso = 0.0
	presente.ativo = p >= 6 and not Missoes.tem("dalva")
	presente.visible = presente.ativo

## Solto, ele achou os seus: dois vultos na encosta, um grande e um pequeno.
func _familia() -> void:
	if passo() < 6 or Missoes.pingo != "solto" or not _serra.is_empty():
		return
	for q: Array in [[Vector2(100, 50), 1.0, Vector2(80, 80)], [Vector2(97, 60), Pingo.ESCALA, Vector2(60, 78)]]:
		var v := c._novo("trex", c._em(q[0]), q[1])
		v.colocar(c._em(q[0]), c._em(q[2]))
		v.remove_from_group("animais")
		_serra.append(v)

func levando() -> Array:
	if passo() < 1 or passo() >= 4 or not pingo.ativo:
		return []
	if pingo.buscando():
		return [tr("Ele quer a pedra: %d s") % ceili(maxf(pingo.calma, 0.0))]
	return [tr("Ele vem atrás de você")] if pingo.cacando() else []

func alvo() -> Vector2:
	match passo():
		0: return MONTES[0]
		1: return MONTES[0]
		2, 3: return PORTA + Vector2(2, 0)
		4: return Vector2(dalva.global_position.x, dalva.global_position.z)
		5: return PORTA
	return Vector2.INF

# ---------- a tarefa ----------

func _viu() -> void:
	if passo() == 0:
		c.abrigar(ENTRADA)
	if Missoes.avancar(MISSAO, 0):
		acertar()
	if passo() == 1:
		_grita(1, "DALVA — Não corre! Joga uma pedra! Longe de você!", 1.0, 4.5)

func _buscou() -> void:
	if Missoes.avancar(MISSAO, 1):
		acertar()
		_grita(2, "DALVA — Isso! Leva ele de pedra em pedra até o contêiner vermelho!", 1.2, 5.0)

func _grita(n: int, texto: String, espera: float, s: float) -> void:
	var esta := c._cena
	await c._esperar(espera)
	if esta != c._cena or not is_inside_tree() or c.davi.morto:
		return
	_chapa.stream = Kit.som("dalva_%d" % n)
	_chapa.volume_db = 8
	_chapa.play()
	c.legenda.emit(texto, s)

func _fechar() -> void:
	fechado = true
	pingo.prender()
	for k in range(1, 4):
		Missoes.avancar(MISSAO, k)
	for f in _folhas:
		create_tween().tween_property(f, "rotation:y", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tranca.collision_layer = 1
	c.davi._tocar(Kit.som("conteiner_fecha"), 4, 1.0)
	c.abrigar(PORTA + Vector2(-5.0, 5.0))
	acertar()
	falar.ativo = false
	var esta := c._cena
	await c._esperar(0.5)
	if esta != c._cena or not is_inside_tree():
		return
	c.davi.cam.tremor = maxf(c.davi.cam.tremor, 0.9)
	c.legenda.emit("A mola fechou a porta. Lá dentro, ele bate uma vez e para.", 4.5)
	await c._esperar(1.4)
	if esta != c._cena or not is_inside_tree():
		return
	_sacudir()
	create_tween().tween_property(_porta_guarita, "rotation:y", 1.9, 0.9)
	_barra_guarita.collision_layer = 0
	dalva.colocar(c._em(GUARITA + Vector2(0, -2.4)), c._em(PORTA))
	dalva.rodear = func(de: Vector3, ate: Vector3) -> Vector3: return Vector3(50, 0, 72) if de.x < 49.5 else ate
	dalva.ir(c._em(PORTA + Vector2(-2.6, 3.6)), 3.2)
	await dalva.chegou
	if esta != c._cena or not is_inside_tree():
		return
	dalva.colocar(dalva.global_position, c._em(PORTA))
	acertar()

## Ele empurra a parede: o conteiner inteiro balanca.
func _sacudir() -> void:
	pingo.falar("rugido_novo", 2)
	var t := create_tween()
	for k in 5:
		t.tween_property(_caixa, "rotation:x", 0.016 * (1 if k % 2 else -1) * (1.0 - k / 5.0), 0.07)
	t.tween_property(_caixa, "rotation:x", 0.0, 0.1)
	if c.davi.global_position.distance_to(_caixa.global_position) < 20:
		c.davi.cam.tremor = maxf(c.davi.cam.tremor, 0.4)

func _conversar() -> void:
	if passo() >= 6:
		c.legenda.emit("DALVA — Ele ainda bate na chapa quando ouve pedra caindo. Eu bato de volta." if Missoes.pingo == "preso" else "DALVA — Tem duas sombras na serra de tarde. A pequena para e olha para cá.", 5.0)
		return
	if passo() != 4 or _falando:
		return
	_falando = true
	acertar()
	var esta := c._cena
	for f: Array in [["DALVA — Dois dias ali dentro. Ele não queria me comer. Queria que eu saísse para brincar.", 5.4],
			["DALVA — O Pingo nasceu na minha mão. Eu jogava a pedra e ele buscava. Cabia no meu colo.", 5.4],
			["DALVA — Quando não cabem mais no contêiner, a Gênesis para de dar nome.", 4.6],
			["DALVA — Preso, ele tem comida e a mim. Solto, vai aprender a matar. Escolha você. Eu não consigo.", 6.0]]:
		c.legenda.emit(f[0], f[1])
		await c._esperar(f[1] + 0.2)
		if esta != c._cena or not is_inside_tree():
			return
	_falando = false
	Missoes.avancar(MISSAO, 4)
	acertar()
	c.guardar()

func _decidir(o_que: String) -> void:
	if passo() != 5:
		return
	Missoes.pingo = o_que
	Missoes.avancar(MISSAO, 5)
	Caderno.observar("trex", 0.4)
	acertar()
	c.guardar()
	if o_que == "preso":
		c.davi._tocar(Kit.som("corrente"), -2, 0.8)
		c.legenda.emit("Ele para de bater quando ouve a voz dela.", 5.0)
		_por_dalva()
	else:
		_soltar()

## A porta dos fundos deita. Ele sai, para, escuta a serra responder e vai.
func _soltar() -> void:
	c.davi._tocar(Kit.som("conteiner_fecha"), 0, 0.85)
	create_tween().tween_property(_tras, "rotation:z", -PI / 2 + 0.03, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_barra_tras.collision_layer = 0
	_saiu = 0.0
	var esta := c._cena
	pingo.manso = true
	pingo.rodear = Callable()
	pingo.colocar(pingo.global_position, c._em(Vector2(100, PORTA.y)))
	await c._esperar(1.4)
	if esta != c._cena or not is_inside_tree():
		return
	pingo.ir(c._em(Vector2(85.5, PORTA.y - 1.0)), 2.2)
	c.legenda.emit("Ele sai devagar e larga alguma coisa no chão.", 4.0)
	await pingo.chegou
	if esta != c._cena or not is_inside_tree():
		return
	Pegavel.criar(c, "pedra", c._em(Vector2(81.5, PORTA.y + 0.6), 0.05))
	await c._esperar(1.2)
	c.davi._tocar(Kit.som("rugido"), -5, 0.92)
	c.davi.cam.tremor = maxf(c.davi.cam.tremor, 0.5)
	await c._esperar(2.6)
	if esta != c._cena or not is_inside_tree():
		return
	pingo.agir("Rugir", "rugido_novo", 8)
	c.legenda.emit("Da serra, um rugido grande responde. Ele olha para trás uma vez e vai.", 6.0)
	await c._esperar(3.6)
	if esta != c._cena or not is_inside_tree():
		return
	pingo.ir(c._em(Vector2(107, 58)), 4.6)
	await pingo.chegou
	if esta != c._cena or not is_inside_tree():
		return
	pingo.recolher()
	_saiu = -1.0

# ---------- quadro a quadro ----------

func vigiar(dt: float, p: Vector3) -> void:
	_t += dt
	var perto := Vector2(p.x, p.z).distance_to(ENTRADA)
	if passo() < 0:
		if Missoes.passo["estrada"] >= 1 and perto < 24.0 and not c.bicho.cacando():
			chamar(c)
			repor()
		return
	if passo() < 4:
		_batida -= dt
		if _batida < 0 and not _chapa.playing:
			_batida = 5.0 if passo() == 0 else 11.0
			_chapa.stream = Kit.som("chapa")
			_chapa.volume_db = 2
			_chapa.play()
	if passo() == 0 and perto < 5.0:
		c._dizer("pingo_pedras", "Leve pedras. Há brita na entrada: [E] enche a mochila.", 5.0)
	if passo() == 2 and pingo.global_position.distance_to(c._em(PORTA)) < 15.0 and Missoes.avancar(MISSAO, 2):
		_grita(3, "DALVA — Agora lá dentro! Joga a pedra lá dentro!", 0.4, 4.5)
	if passo() in [1, 2, 3] and not fechado and pingo.global_position.x > FUNDO - 1.2 and na_boca(pingo.global_position):
		if na_boca(p):
			if _t > _bate:
				_bate = _t + 5.0
				c.legenda.emit("Saia daí! A porta só fecha com você do lado de fora.", 3.5)
		else:
			_fechar()
	if fechado and passo() >= 6 and perto < 90 and _t > _bate:
		_bate = _t + randf_range(24.0, 40.0)
		_sacudir()
	if not _serra.is_empty() and _t > _bate:
		_bate = _t + randf_range(35.0, 60.0)
		_serra[0].agir("Rugir", "rugido", 4)

## Tres batidas numa chapa, trazidas pelo vento ou pelo radio.
static func chamar(cena: Regiao) -> void:
	Missoes.achar(MISSAO)
	cena.legenda.emit("Três batidas numa chapa, e uma pausa. Vêm do pátio de carga, a leste da Estrada Reta.", 6.0)
