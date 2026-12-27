class_name Vento
extends Node3D
## Secundaria Contra o Vento, na Estrada Reta. Moacir soltou quarenta baloes pedindo ajuda, e o vento deitou todos
## na planicie. O Carnotauro daqui caca pelo cheiro: quem esta com o vento nas costas, virado para ele, e achado.
## O mesmo vento leva o cheiro de uma lata de peixe, e o tira de perto do posto.

const MISSAO := "vento"
const PASTO := Vector2(-36, -10)                 # a carcaca onde ele passa o dia
const POSTO := Vector2(-62, 34)
const BALOES := {"balao_1": Vector2(-18, -78), "balao_2": Vector2(-46, -40), "balao_3": Vector2(-20, 16)}
const ESTACAS := [Vector2(-26, 27), Vector2(-66, 12), Vector2(-76, 44)]     # so a primeira serve, com o vento daquela hora
const BALAO := POSTO + Vector2(5.2, 1.6)
const DIARIO := POSTO + Vector2(-1.1, -1.0)
const SEGURO := POSTO + Vector2(-0.4, 0.9)
const CAIXA := Vector2(-5.2, 108)                # onde cai a resposta
const RONDA := [[-36, -10, "come"], [-32, -15], [-36, -10, "come"], [-40, -6]]
const FARO := 44.0                               # ate onde o vento leva o cheiro dele
const FRENTE := 0.80                             # quanto o vento tem de apontar para o bicho
const SUL := Vector2(0.15, 1.0)
const NORTE := Vector2(0.0, -1.0)
const FIRME := Vector2(-0.26, -0.97)
const TRAIDOR := Vector2(0.98, -0.19)            # a rajada que entrega quem enche o balao
const RAJADA := 14.0
const PEGA := {"balao_1": "Ler o bilhete do balão", "balao_2": "Ler o bilhete do balão", "balao_3": "Ler o bilhete do balão"}
const BILHETE := {
	"balao_1": "“Dia 3. Somos três no posto do tempo. O bicho não nos vê no capim. Ele cheira. Amarre esta fita no pulso e ande com o vento no rosto.”",
	"balao_2": "“Dia 19. Somos dois. Quem achar isto: o posto fica a oeste da estrada, antes do morro.”",
	"balao_3": "“Dia 31. Aqui é Moacir. Agora sou só eu.”"}
const FOLHAS := [["“Balão 12: caiu na planície. Balão 25: caiu na planície. O vento aqui dá a volta.”", 5.6],
	["“Lata de peixe aberta na estaca: ele largou a carcaça e foi atrás. O vento me obedece mais do que a ele.”", 6.4],
	["“Balão 40. Sei que não vai sair daqui. Mas enquanto encho um, ainda estou falando com alguém.”", 6.4]]

var c: Planicie
var l: Lugares
var sopro := SUL                                 # para onde o vento vai agora
var alvo_sopro := SUL
var cheiro := 0.0                                # 0 a 1: quanto dele ja chegou ao bicho
var isca := -1                                   # a estaca com a lata aberta
var comendo := false
var rajada := 0.0                                # segundos que faltam da rajada
var ponto_balao := {}
var estacas: Array[Ponto] = []
var diario: Ponto
var lata: Ponto
var valvula: Ponto
var soltar: Ponto
var amarrar: Ponto
var resposta: Ponto
var _chamou := false
var _virou := false                              # a rajada vem uma vez por balao
var _espera := 5.0
var _brabo := 0.0
var _poeira: GPUParticles3D
var _grama: ShaderMaterial
var _pulso: MeshInstance3D
var _panos: Array[MeshInstance3D] = []
var _hastes: Array[Node3D] = []
var _bola: Node3D
var _corda: MeshInstance3D
var _pe: Node3D                                  # o pe onde se enche o balao
var _copos: Node3D
var _latas: Array[Node3D] = []
var _gas: AudioStreamPlayer3D
var _voa := -1.0
var _t := 0.0

## Pedras e arvores abrem espaco, sem mudar o sorteio das outras.
static func limpo(q: Vector2) -> bool:
	if q.distance_to(POSTO) < 9.0 or q.distance_to(PASTO) < 6.0 or q.distance_to(CAIXA) < 2.0:
		return true
	return BALOES.values().any(func(b: Vector2) -> bool: return q.distance_to(b) < 2.6) or ESTACAS.any(func(b: Vector2) -> bool: return q.distance_to(b) < 2.6)

func passo() -> int:
	return Missoes.passo[MISSAO]

func em_curso() -> bool:
	return passo() >= 0 and passo() < 5

# ---------- montagem ----------

func montar(campo: Planicie) -> void:
	c = campo
	l = c.l
	c.add_child(self)
	_baloes()
	_casa()
	_enchedor()
	for i in ESTACAS.size():
		_estaca(i)
	_carcaca()
	_caixa()
	_ar()

func _pano(pai: Node3D, p: Vector3, comp: float, larg: float, cor: Color, bate := 1.0) -> MeshInstance3D:
	var m := PlaneMesh.new()
	m.orientation = PlaneMesh.FACE_Z
	m.size = Vector2(comp, larg)
	m.center_offset = Vector3(comp / 2, 0, 0)
	m.subdivide_width = 14
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/fita.gdshader")
	mat.set_shader_parameter("cor", cor)
	mat.set_shader_parameter("comprido", comp)
	mat.set_shader_parameter("bate", bate)
	var mi := l._malha(pai, m, p, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Um balao murcho, a caixinha branca do radio e a fita que ainda bate ao vento.
func _baloes() -> void:
	var pele := l._cor(Color(0.50, 0.05, 0.035), 0.0, 0.5)
	for n: String in BALOES:
		var q: Vector2 = BALOES[n]
		var g := l._grupo(q, q.x)
		l._bola(g, Vector3(0, 0.12, 0), 0.62, pele, 0.36)
		l._bola(g, Vector3(0.55, 0.05, 0.30), 0.42, pele, 0.26)
		l._bola(g, Vector3(-0.42, 0.04, 0.38), 0.36, pele, 0.22)
		l._bloco(g, Vector3(0.1, 0.14, 1.05), Vector3(0.30, 0.24, 0.22), l._cor(Color(0.72, 0.70, 0.62), 0, 0.8), false, Vector3(0.2, 0.5, 0))
		l._roda(g, Vector3(-0.8, 0.7, 0.2), 0.02, 1.5, Sala.velho("madeira")).rotation.z = 0.12
		_hastes.append(_no(g, Vector3(-0.88, 1.36, 0.2)))
		_pano(_hastes[-1], Vector3.ZERO, 0.9, 0.09, Color(0.62, 0.05, 0.03))
		var p := l._achado(g, Vector3(0.1, 0.5, 1.0), n, PEGA[n], BILHETE[n], _leu.bind(n), 2.8)
		ponto_balao[n] = p

func _no(pai: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	pai.add_child(n)
	return n

## O posto do tempo: tres paredes e um teto, aberto para o sul. Dentro, o vento nao acha ninguem.
func _casa() -> void:
	var g := l._grupo(POSTO)
	var mad := Sala.velho("madeira")
	l._bloco(g, Vector3(0, -0.05, 0), Vector3(5.0, 0.24, 4.4), mad)
	l._bloco(g, Vector3(0, 1.35, -2.1), Vector3(5.0, 2.7, 0.12), mad)
	for x: float in [-2.44, 2.44]:
		l._bloco(g, Vector3(x, 1.35, 0), Vector3(0.12, 2.7, 4.3), mad)
	for x: float in [-1.75, 1.75]:
		l._bloco(g, Vector3(x, 1.35, 2.1), Vector3(1.45, 2.7, 0.12), mad)
	l._bloco(g, Vector3(0, 2.86, 0), Vector3(5.7, 0.12, 5.2), mad, true, Vector3(0.05, 0, 0))
	l._placa(g, "POSTO DO TEMPO", Vector3(-1.72, 2.25, 2.18), 0.0021, Color(0.86, 0.82, 0.68))
	l._bloco(g, Vector3(-1.2, 0.78, -1.62), Vector3(1.7, 0.07, 0.7), mad)
	for x: float in [-1.95, -0.45]:
		l._bloco(g, Vector3(x, 0.42, -1.62), Vector3(0.08, 0.70, 0.6), mad, false)
	l._bloco(g, Vector3(-1.15, 0.84, -1.55), Vector3(0.42, 0.04, 0.30), l._cor(Color(0.20, 0.27, 0.22), 0, 0.8), false, Vector3(0, 0.2, 0))
	l._modelo(g, "Lanterna", Vector3(-1.8, 0.82, -1.7), Vector3(0, 0.5, 0), 0.8)
	l._luz(g, Vector3(-0.9, 1.9, -0.6), Color(1.0, 0.74, 0.42), 1.5, 6.0)
	for i in 40:                                 # um risco na parede para cada balao
		l._bloco(g, Vector3(0.45 + (i % 10) * 0.16 + (0.10 if i % 5 == 4 else 0.0), 1.95 - (i / 10) * 0.26, -2.03), Vector3(0.022, 0.18, 0.01), l._cor(Color(0.78, 0.74, 0.62), 0, 1.0), false, Vector3(0, 0, 0.12 * sin(i * 3.0)))
	Restos.corpo(g, Vector3(-1.95, 0.07, -0.55), 1.2, "Bento", false, true)
	diario = l._ponto(g, Vector3(-1.1, 1.0, -1.35), "Ler o diário do posto", 0.0, 2.6)
	diario.usado.connect(_ler)
	l._bloco(g, Vector3(1.75, 1.0, -1.7), Vector3(1.0, 0.06, 0.5), mad)
	for i in 7:
		_latas.append(l._roda(g, Vector3(1.4 + (i % 4) * 0.2, 1.08 + (i / 4) * 0.12, -1.7), 0.075, 0.11, l._cor(Color(0.42, 0.40, 0.36), 0, 0.35)))
	lata = l._ponto(g, Vector3(1.6, 1.25, -1.5), "Pegar uma lata de peixe", 0.0, 2.4)
	lata.usado.connect(func() -> void:
		if passo() == 3 and Missoes.pegar("lata"):
			c.davi._tocar(Kit.som("item"), -6, 0.9)
			c.legenda.emit("Peixe de vinte anos. Aberta, dá para sentir de longe. Há três estacas com pano em volta do posto.", 6.0)
			acertar())
	c._obstaculo(POSTO.x, POSTO.y, 3.4)
	# a biruta e os copos que giram, no mastro do telhado
	var mastro := l._grupo(POSTO + Vector2(3.3, -2.9))
	l._roda(mastro, Vector3(0, 3.3, 0), 0.05, 6.8, Kit.material("metal"))
	_hastes.append(_no(mastro, Vector3(0, 6.1, 0)))
	_pano(_hastes[-1], Vector3(0.05, 0, 0), 2.4, 0.42, Color(0.75, 0.24, 0.05), 0.7)
	_copos = _no(mastro, Vector3(0, 6.8, 0))
	for k in 3:
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 3)
		l._bola(_copos, b * 0.34, 0.09, Kit.material("metal"))
		l._bloco(_copos, b * 0.17, Vector3(0.34, 0.02, 0.02), Kit.material("metal"), false, Vector3(0, TAU * k / 3, 0))

func _enchedor() -> void:
	_pe = l._grupo(BALAO)
	var azul := l._cor(Color(0.16, 0.26, 0.32), 0, 0.45)
	for x: float in [-0.95, -0.55]:
		l._roda(_pe, Vector3(x, 0.72, -0.5), 0.17, 1.4, azul)
		l._roda(_pe, Vector3(x, 1.48, -0.5), 0.05, 0.14, Kit.material("latao"))
	c._obstaculo(BALAO.x - 0.7, BALAO.y - 0.5, 0.5)
	l._roda(_pe, Vector3(0.1, 0.42, -0.2), 0.12, 0.84, Kit.material("metal"), 0.05)
	_corda = l._roda(_pe, Vector3(0.1, 1.2, -0.2), 0.008, 1.0, l._cor(Color(0.55, 0.52, 0.44)))
	_bola = _no(_pe, Vector3(0.1, 1.0, -0.2))
	var pele := l._cor(Color(0.62, 0.06, 0.04), 0.0, 0.38)
	pele.rim_enabled = true
	pele.rim = 0.5
	l._bola(_bola, Vector3(0, 1.0, 0), 1.0, pele, 1.12)
	l._roda(_bola, Vector3(0, -0.08, 0), 0.03, 0.22, pele, 0.10)
	_hastes.append(_no(_bola, Vector3(0, -0.1, 0)))
	_pano(_hastes[-1], Vector3.ZERO, 0.8, 0.07, Color(0.80, 0.76, 0.62))
	valvula = l._ponto(_pe, Vector3(-0.55, 1.3, -0.2), "Segure para encher o balão", 12.0, 2.9)
	valvula.usado.connect(_cheio)
	soltar = l._ponto(_pe, Vector3(0.75, 1.2, 0.25), "Segure para soltar o balão com o bilhete", 1.8, 2.5)
	soltar.usado.connect(_decidir.bind("soltou"))
	amarrar = l._ponto(_pe, Vector3(-0.65, 1.2, 0.25), "Segure para amarrar o balão no posto", 1.8, 2.5)
	amarrar.usado.connect(_decidir.bind("amarrou"))
	_gas = Kit.fonte3d(_pe, 30, -3)
	_gas.stream = Kit.som("gas_loop")
	_gas.position = Vector3(-0.6, 1.4, -0.4)

func _estaca(i: int) -> void:
	var g := l._grupo(ESTACAS[i])
	l._roda(g, Vector3(0, 0.95, 0), 0.05, 2.2, Sala.velho("madeira"))
	l._bloco(g, Vector3(0, 1.08, 0.12), Vector3(0.36, 0.04, 0.30), Sala.velho("madeira"), false)
	_hastes.append(_no(g, Vector3(0, 1.95, 0)))
	_pano(_hastes[-1], Vector3.ZERO, 1.2, 0.26, [Color(0.72, 0.60, 0.16), Color(0.30, 0.42, 0.52), Color(0.70, 0.68, 0.60)][i])
	var aberta := l._roda(g, Vector3(0, 1.15, 0.12), 0.075, 0.09, l._cor(Color(0.42, 0.40, 0.36), 0, 0.35))
	aberta.visible = false
	var p := l._ponto(g, Vector3(0, 1.3, 0.2), "Segure para abrir a lata aqui", 1.5, 2.3)
	p.set_meta("lata", aberta)
	p.usado.connect(_abrir.bind(i))
	estacas.append(p)

func _carcaca() -> void:
	var g := l._grupo(PASTO, 0.7)
	var m := Kit.modelo("parasaurolophus")
	var a: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	m.scale = Vector3.ONE * 0.8
	m.rotation = Vector3(0, PI, 1.42)
	m.position = Vector3(0, 0.58, 0)
	g.add_child(m)
	a.play("Morto")
	a.seek(0.1, true)
	a.pause()
	for d: Array in [[Vector3(0.4, 0, 0.6), 4.6], [Vector3(-1.8, 0, -1.0), 3.0]]:
		Restos.sangue(g, d[0], d[1], d[1])
	var som := Kit.fonte3d(g, 14, -8)
	som.stream = Kit.som("moscas_loop")
	som.play()
	c._obstaculo(PASTO.x, PASTO.y, 1.3)

## A resposta: uma caixa de paraquedas com os tres aneis da Genesis.
func _caixa() -> void:
	var g := l._grupo(CAIXA, 0.5)
	var verde := l._cor(Color(0.20, 0.25, 0.19), 0, 0.7)
	l._bloco(g, Vector3(0, 0.36, 0), Vector3(1.0, 0.7, 0.7), verde)
	l._placa(g, "GÊNESIS", Vector3(0, 0.42, 0.36), 0.0026, Color(0.90, 0.88, 0.78))
	l._bola(g, Vector3(-1.3, 0.05, -0.5), 1.1, l._cor(Color(0.66, 0.64, 0.56), 0, 0.95), 0.18)
	resposta = l._ponto(g, Vector3(0, 0.9, 0.3), "Abrir a caixa", 0.0, 2.9)
	resposta.usado.connect(func() -> void:
		if not Missoes.pegar("resposta"):
			return
		c.davi._tocar(Kit.som("item"), -6, 0.8)
		Mochila.por("sinalizador", 2)
		Mochila.por("curativo", 2)
		c.legenda.emit("Sinalizadores, curativos e um papel: “Recebido. Não saiam daí.” Embaixo, os três anéis da Gênesis.", 7.0)
		acertar()
		c.guardar())

## Poeira rente ao chao, a grama inclinada e a fita no pulso: tres jeitos de ver para onde ele vai.
func _ar() -> void:
	_poeira = GPUParticles3D.new()
	_poeira.amount = 150
	_poeira.lifetime = 2.6
	_poeira.visibility_aabb = AABB(Vector3(-40, -6, -40), Vector3(80, 16, 80))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(15, 1.1, 15)
	m.gravity = Vector3.ZERO
	m.spread = 5.0
	m.initial_velocity_min = 5.5
	m.initial_velocity_max = 9.0
	m.scale_min = 0.5
	m.scale_max = 1.3
	m.particle_flag_align_y = true
	_poeira.process_material = m
	var risco := QuadMesh.new()
	risco.size = Vector2(0.022, 0.42)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.86, 0.62, 0.30)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.proximity_fade_enabled = true
	risco.material = mat
	_poeira.draw_pass_1 = risco
	add_child(_poeira)
	_grama = Kit.malha("capim").surface_get_material(0) as ShaderMaterial
	var no := _no(self, Vector3.ZERO)
	_pulso = _pano(no, Vector3.ZERO, 0.17, 0.016, Color(0.66, 0.05, 0.035), 0.8)
	_pulso.visible = false

func _exit_tree() -> void:
	if _grama:
		_grama.set_shader_parameter("sopro", Vector2.ZERO)

# ---------- estado ----------

func repor() -> void:
	cheiro = 0.0
	isca = -1
	comendo = false
	rajada = 0.0
	_virou = false
	_brabo = 0.0
	_espera = 5.0
	valvula.progresso = 0.0
	if passo() == 4:
		isca = 0
		comendo = true
	_soprar(true)
	acertar()
	_rotear(true)

func acertar() -> void:
	var p := passo()
	ponto_balao["balao_1"].ativo = p == 0
	for n: String in ["balao_2", "balao_3"]:
		ponto_balao[n].ativo = p == 1 and not Missoes.tem(n)
	diario.ativo = p == 2
	lata.ativo = p == 3 and not Missoes.tem("lata")
	_latas[0].visible = p < 3 or p == 3 and not Missoes.tem("lata")
	for i in 3:
		estacas[i].ativo = p == 3 and Missoes.tem("lata") and isca < 0
		estacas[i].progresso = 0.0
		(estacas[i].get_meta("lata") as Node3D).visible = isca == i
	valvula.ativo = p == 4
	soltar.ativo = p == 5
	amarrar.ativo = p == 5
	soltar.progresso = 0.0
	amarrar.progresso = 0.0
	resposta.ativo = Missoes.vento == "soltou" and _voa < 0 and not Missoes.tem("resposta")
	resposta.get_parent().visible = Missoes.vento == "soltou" and _voa < 0
	resposta.get_parent().process_mode = Node.PROCESS_MODE_INHERIT if resposta.get_parent().visible else Node.PROCESS_MODE_DISABLED
	c.bicho.longe_de = [[Planicie.COMECO, 30.0], Patio.FORA] + ([[POSTO, 34.0]] if Missoes.vento == "amarrou" else [])
	_inflar()

## Com a historia deste lugar pronta, ele passa o dia na carcaca; na hora do balao, na estaca da lata.
func _rotear(ja := false) -> void:
	if not em_curso():
		return
	var b := c.bicho
	b.rota = RONDA
	if comendo:
		b.rota = [[ESTACAS[0].x, ESTACAS[0].y, "come"], [ESTACAS[0].x + 1.5, ESTACAS[0].y - 1.5, "come"]]
	b.i = 0
	b._parada = 0.0
	if ja or not b.ativo:
		b._onde = Vector2(b.rota[0][0], b.rota[0][1])

## O vento de cada hora. No passo 1 ele favorece o balao que falta; a rajada so vem enquanto se enche o ultimo.
func _soprar(ja := false) -> void:
	alvo_sopro = SUL
	if passo() == 1:
		alvo_sopro = NORTE if Missoes.tem("balao_3") else SUL
	elif passo() >= 2:
		alvo_sopro = TRAIDOR if rajada > 0 else FIRME
	alvo_sopro = alvo_sopro.normalized()
	if ja:
		sopro = alvo_sopro

func levando() -> Array:
	var t := []
	if passo() < 1 or passo() >= 5:
		return t
	if passo() == 1:
		t.append(tr("Balões: %d de 3") % (1 + int(Missoes.tem("balao_2")) + int(Missoes.tem("balao_3"))))
	if passo() == 3 and Missoes.tem("lata"):
		t.append(tr("Lata de peixe"))
	t.append(tr("O vento leva o seu cheiro até ele" if entrega() else "O vento está a seu favor"))
	return t

func alvo() -> Vector2:
	match passo():
		0: return BALOES["balao_1"]
		1:
			var p := Vector2(c.davi.global_position.x, c.davi.global_position.z)
			var falta := ["balao_2", "balao_3"].filter(func(n: String) -> bool: return not Missoes.tem(n))
			falta.sort_custom(func(a: String, b: String) -> bool: return BALOES[a].distance_to(p) < BALOES[b].distance_to(p))
			return BALOES[falta[0]] if falta.size() else POSTO
		2: return POSTO
		3: return Vector2.INF if Missoes.tem("lata") else POSTO + Vector2(1.6, -1.0)
		4: return POSTO if rajada > 0 else BALAO
		5: return BALAO
	return Vector2.INF

# ---------- o cheiro ----------

func dentro(p: Vector3) -> bool:
	return absf(p.x - POSTO.x) < 2.5 and absf(p.z - POSTO.y) < 2.3

func leva(de: Vector2, ate: Vector2) -> bool:
	return sopro.normalized().dot((ate - de).normalized()) > FRENTE

## O vento passa por ele e chega ao bicho?
func entrega() -> bool:
	var b := c.bicho
	var p := c.davi.global_position
	if not em_curso() or passo() < 1 or not b.ativo or b.distancia(p) > FARO or dentro(p):
		return false
	if comendo and passo() == 3:                 # o peixe cobre o cheiro dele, menos a poucos passos
		return b.distancia(p) < 8.0
	return leva(Vector2(p.x, p.z), Vector2(b.global_position.x, b.global_position.z))

func _farejar(dt: float) -> void:
	var b := c.bicho
	if c.davi.morto or not b.ativo or b.cacando() or b.estado == Predador.DESISTE or b.ocupado and b._golpe >= 0:
		cheiro = 0.0
		return
	if not entrega():
		cheiro = maxf(0.0, cheiro - dt * 0.25)
		return
	var antes := cheiro
	cheiro += dt * lerpf(0.36, 0.13, b.distancia(c.davi.global_position) / FARO) * Nivel.sente() * (0.4 if c.davi.lama > 0 else 1.0)
	if antes < 0.45 and cheiro >= 0.45:
		b.falar("bufo", 8)
		b.ocupado = false
		b.parar()
		b.agir("Farejar" if b.anim.has_animation("Farejar") else b._gesto(["Alerta"]), "bufo", 8)
		c.legenda.emit("Ele ergueu a cabeça. O vento está levando o seu cheiro. Saia de lado." if passo() != 4 else "O vento virou para ele. Entre no posto e espere passar.", 4.5)
	if cheiro >= 1.0:
		cheiro = 0.0
		b.sossego = false
		b.ultimo = c.davi.global_position
		if Nivel.paz():
			b.atencao = 0.75
			return
		_brabo = 12.0
		b.atencao = 1.0
		b._alertar()

# ---------- a tarefa ----------

func _leu(n: String) -> void:
	if n == "balao_1":
		if Missoes.avancar(MISSAO, 0):
			c.abrigar(BALOES[n] + Vector2(1.5, 1.5))
			get_tree().create_timer(6.0, false).timeout.connect(func() -> void:
				if passo() == 1:
					c._dizer("vento_fita", "A fita no pulso aponta para onde o vento vai. Se ela apontar para ele, ele sente você.", 6.5))
	elif Missoes.tem("balao_2") and Missoes.tem("balao_3"):
		Missoes.avancar(MISSAO, 1)
		c.guardar()
	else:
		c.guardar()
		if n == "balao_3":
			_rajar()
			get_tree().create_timer(4.8, false).timeout.connect(func() -> void: c.legenda.emit("O vento virou para o norte. Dê a volta pelo outro lado dele.", 4.5))
	_soprar()
	acertar()

func _rajar() -> void:
	c.davi._tocar(Kit.som("rajada"), -4, randf_range(0.92, 1.08))

func _ler() -> void:
	if not Missoes.avancar(MISSAO, 2):
		return
	c.abrigar(SEGURO)
	acertar()
	var esta := c._cena
	if c.ler("Diário do posto", FOLHAS):
		return
	for f: Array in FOLHAS:
		c.davi._tocar(Kit.som("pagina"), -14, 1.0)
		c.legenda.emit(f[0], f[1])
		await c._esperar(f[1] + 0.3)
		if esta != c._cena or not is_inside_tree():
			return

func _abrir(i: int) -> void:
	if passo() != 3 or not Missoes.tem("lata") or isca >= 0:
		return
	c.davi._tocar(Kit.som("item"), -4, 0.7)
	if not leva(ESTACAS[i], PASTO):
		estacas[i].progresso = 0.0
		c.legenda.emit("O vento leva o cheiro para outro lado. Ele nem ergueu a cabeça. Feche a lata e tente outra estaca.", 5.5)
		return
	isca = i
	Missoes.itens.erase("lata")
	acertar()
	comendo = true
	cheiro = 0.0
	c.bicho.ocupado = false
	c.bicho.atencao = 0.0
	c.bicho._acao += 1
	c.bicho.parar()
	c.bicho.mudar(Predador.ROTINA)
	c.bicho.falar("bufo", 10)
	_rotear()
	c.bicho.perto_de = c._em(ESTACAS[0])         # vai direto, mais depressa do que na ronda
	c.legenda.emit("Ele sentiu. Está vindo para a lata: saia daí, sem correr.", 5.0)

func _cheio() -> void:
	if not Missoes.avancar(MISSAO, 4):
		return
	_gas.stop()
	rajada = 0.0
	comendo = false
	_soprar()
	acertar()
	c.abrigar(SEGURO)
	c.legenda.emit("O balão quarenta e um. Moacir deixou o bilhete pronto, só faltava encher.", 5.5)

func _decidir(o_que: String) -> void:
	if passo() != 5:
		return
	Missoes.vento = o_que
	Missoes.avancar(MISSAO, 5)
	Caderno.observar("carnotaurus", 0.4)
	_rajar()
	if o_que == "soltou":
		_voa = 0.0
	acertar()
	c.bicho.rota = Planicie.ROTA
	c.bicho.i = 2
	c.legenda.emit("Ele sobe, passa do morro e não cai. O primeiro em quarenta e um." if o_que == "soltou" else "O balão fica preso no telhado, batendo no vento. O Carnotauro não chega perto do que não entende.", 6.0)
	c.guardar()

# ---------- quadro a quadro ----------

func _inflar() -> void:
	var p := passo()
	var k := 0.0
	if p == 4:
		k = valvula.progresso
	elif p == 5 or Missoes.vento == "amarrou" or _voa >= 0:
		k = 1.0
	_bola.visible = k > 0.01
	_corda.visible = _bola.visible and _voa < 0
	_bola.scale = Vector3.ONE * (0.18 + 0.82 * k)
	if _voa >= 0:
		return
	var alto := 1.4 + (6.5 if Missoes.vento == "amarrou" else 0.0)
	_bola.position = Vector3(0.1, alto, -0.2) + Vector3(sopro.x, 0, sopro.y) * (0.25 if p == 5 or p == 4 else 1.6) * k
	var de := Vector3(0.1, 0.8, -0.2)
	var v := _bola.position - de
	_corda.position = de + v / 2
	(_corda.mesh as CylinderMesh).height = v.length()
	if v.normalized().distance_to(Vector3.UP) > 0.001:
		_corda.quaternion = Quaternion(Vector3.UP, v.normalized())

func vigiar(dt: float, p: Vector3) -> void:
	_t += dt
	_mover_ar(dt, p)
	if passo() < 0:
		if Missoes.passo["estrada"] >= 5:
			_espera -= dt
			if _espera < 0:
				chamar(c)
				_rajar()
				acertar()
				_rotear()
		return
	if _voa >= 0:
		_voa += dt
		var q := _voa * _voa * 0.10 + _voa * 0.5
		_bola.position = Vector3(0.1 + sopro.x * q * 0.9, 1.4 + q * 1.1, -0.2 + sopro.y * q * 0.9)
		if _voa > 34:
			_voa = -1.0
			_bola.visible = false
	else:
		_inflar()
	if not em_curso():
		return
	_brabo = maxf(0.0, _brabo - dt)
	var b := c.bicho
	if passo() == 3 and isca >= 0 and b.ativo and b.distancia(c._em(ESTACAS[0])) < 8.0 and Missoes.avancar(MISSAO, 3):
		acertar()
		c.legenda.emit("Ele está na lata. Encha o balão, ao lado do posto.", 4.5)
	if comendo and _brabo <= 0 and not b.cacando():
		b.sossego = true
	if passo() == 4:
		var enche: bool = c.davi.ferramentas.ponto == valvula and Input.is_action_pressed("pegar") and valvula.progresso < 1
		if enche != _gas.playing:
			_gas.playing = enche
		if valvula.progresso > 0.5 and not _virou:
			_virou = true
			rajada = RAJADA
			_rajar()
			_soprar()
			c.legenda.emit("O vento virou para ele. Entre no posto e espere passar.", 5.0)
		if rajada > 0:
			rajada -= dt
			if rajada <= 0:
				_rajar()
				_soprar()
				c.legenda.emit("O vento voltou. Termine de encher o balão.", 4.0)
	_farejar(dt)

## Um balao passa alto e cai para os lados da estrada: assim a tarefa comeca, aqui ou em outro lugar.
static func chamar(cena: Regiao) -> void:
	Missoes.achar(MISSAO)
	cena.legenda.emit("Um balão vermelho passa alto e cai no capim, a oeste da Estrada Reta.", 6.0)

func _mover_ar(dt: float, p: Vector3) -> void:
	sopro = sopro.rotated(clampf(sopro.angle_to(alvo_sopro), -dt * 1.1, dt * 1.1)).normalized()
	var forte := 1.0 if rajada > 0 else 0.65 + 0.15 * sin(_t * 0.7)
	var dir := Vector3(sopro.x, 0, sopro.y)
	var giro := atan2(-sopro.y, sopro.x)
	for h in _hastes:
		h.global_rotation = Vector3(0, giro + 0.08 * sin(_t * 1.7 + h.get_instance_id() % 7), 0)
	_copos.rotation.y += dt * 7.0 * forte
	if _grama:
		_grama.set_shader_parameter("sopro", sopro * forte)
	_poeira.global_position = p + Vector3(0, 1.0, 0) - dir * 7.0
	(_poeira.process_material as ParticleProcessMaterial).direction = dir
	var cam: CameraJogador = c.davi.cam
	_pulso.visible = passo() >= 1 and em_curso() and cam.primeira and not cam.zoom and not c.davi.morto
	if _pulso.visible:
		_pulso.get_parent().global_transform = Transform3D(Basis(Vector3.UP, giro), cam.global_transform * Vector3(-0.27, -0.17, -0.62))
