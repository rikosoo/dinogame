class_name Cinco
extends Node3D
## Secundaria Os Cinco de Helena: uma pesquisadora morta ha anos numa toca de Deinonychus, coberta de folhas
## que ainda estao verdes. Carne na pedra, matraca no esconderijo, e depois ficar quieto no meio deles.

enum {CASA, VEM, COME, VOLTA, CHEIRA, ACEITA}
const MISSAO := "helena"
const CRACHA := Vector2(-189, -49)
const ESCONDERIJO := Vector2(-203, -46)
const PRESA := Vector2(-198, -33)
const PEDRA := Vector2(-212, -55)
const TOCA := Vector2(-221, -68)
const DESVIO := Vector2(-205, -64)           # a volta por fora, longe da pedra
const ENTRA := 2.4                           # dentro do esconderijo ninguem o ve
const LONGE := 62.0
const VISTA := 15.0
const COMEM := 60.0
const QUIETO := 7.0
const LUGAR := [Vector2(1.6, 3.4), Vector2(3.9, 1.2), Vector2(-1.8, 3.9), Vector2(4.6, -1.6), Vector2(-3.4, 2.2)]
const REGRA := "O bando de Helena não aceita ninguém em pé, com luz ou correndo.\nVá agachado e fique longe enquanto eles comem."
const FITA := [["hel_cinco", "HELENA — São cinco. Eu bato a matraca, deixo a carne na pedra chata", 5.2],
	["hel_regra", "HELENA — e saio abaixada. Nunca de pé. Nunca com luz.", 4.6]]
const ULTIMA := [["hel_febre", "HELENA — A febre não passa. Eles não saem daqui.", 4.4],
	["hel_folha", "HELENA — O menor trouxe uma folha e pôs na minha mão.", 4.6],
	["hel_radio", "HELENA — A Gênesis quer a matraca, para chamar os cinco. Eu desliguei o rádio.", 6.4],
	["hel_eles", "HELENA — Se alguém achar isto: não foram eles.", 4.6]]

var l: Lugares
var campo: Node3D
var bando: Array[Vulto] = []
var estado := CASA
var t := 0.0
var susto := 0.0
var quieto := 0.0
var bravo: Vulto                             # quem esta atacando
var acordado := false
var cracha: Ponto
var fita: Ponto
var matraca: Ponto
var carne: Ponto
var pedra: Ponto
var bater: Ponto
var gravador: Ponto                          # o dela, na toca
var ultima: Ponto
var deixar: Ponto
var levar: Ponto
var _na_pedra: Node3D
var _na_mao: Node3D
var _folha: Node3D
var _folhas: StandardMaterial3D
var _tregua := 0.0
var _t_bravo := 0.0
var _avisou := false
var _cheirou := false
var _ouvindo := false
var _viu := false
var _cena := 0
var _voz: AudioStreamPlayer3D

static func limpo(p: Vector2) -> bool:
	if p.distance_to(ESCONDERIJO) < 4.2 or p.distance_to(PRESA) < 4.5 or p.distance_to(PEDRA) < 4.6 or p.distance_to(TOCA) < 7.5 or p.distance_to(CRACHA) < 2.0:
		return true
	for k: Array in [[CRACHA, ESCONDERIJO], [ESCONDERIJO, PEDRA], [PEDRA, TOCA], [ESCONDERIJO, DESVIO], [DESVIO, TOCA], [ESCONDERIJO, PRESA]]:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, k[0], k[1])) < 1.5:
			return true
	return false

func _chao(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, campo.altura(q.x, q.y) + y, q.y)

# ---------- montagem ----------

func montar() -> void:
	campo = l.campo
	_trilha_de_fitas()
	_esconderijo()
	_isca()
	_toca()
	for e: float in [1.08, 1.0, 0.98, 0.94, 0.68]:
		var v: Vulto = campo._novo("deinonychus", _chao(TOCA), e)
		v.desviar = campo.desviar
		v.corpo = 0.4 * e
		v.remove_from_group("animais")
		v.atingido.connect(func(_q: String) -> void: _assustar(1.0))
		bando.append(v)
	Ruido.ouvido.connect(func(p: Vector3, alcance: float) -> void:
		if alcance > 13 and _perto(p) < alcance:
			_assustar(0.25))
	Ruido.distracao.connect(_barulho)
	_dormir()
	repor()

func _fita_amarela(pai: Node3D, p: Vector3, giro := 0.0) -> void:
	l._bloco(pai, p, Vector3(0.045, 0.42, 0.006), l._cor(Color(0.92, 0.74, 0.12), 0.12, 0.6), false, Vector3(0.15, giro, 0.08))

func _estaca(q: Vector2, giro: float) -> Node3D:
	var g := l._grupo(q, giro)
	l._roda(g, Vector3(0, 0.6, 0), 0.035, 1.5, Sala.velho("madeira"), 0.025).rotation.z = 0.06
	_fita_amarela(g, Vector3(-0.05, 1.08, 0.04))
	_fita_amarela(g, Vector3(0.01, 1.02, 0.05), 0.5)
	return g

func _trilha_de_fitas() -> void:
	var g := _estaca(CRACHA, 1.2)
	cracha = l._ponto(g, Vector3(0, 1.0, 0.1), "Olhar o crachá", 0.0, 2.4)
	l._bloco(cracha, Vector3(0.10, -0.12, 0), Vector3(0.15, 0.21, 0.008), l._cor(Color(0.80, 0.79, 0.72), 0.06), false, Vector3(0, 0, 0.1))
	l._bloco(cracha, Vector3(0.10, -0.06, 0.006), Vector3(0.15, 0.045, 0.004), l._cor(Color(0.62, 0.12, 0.10), 0.05), false, Vector3(0, 0, 0.1))
	l._luz(g, Vector3(0.2, 1.5, 0.7), Color(1.0, 0.88, 0.55), 0.5, 3.2)
	cracha.usado.connect(func() -> void:
		Missoes.achar(MISSAO)
		campo.davi._tocar(Kit.som("item"), -10, 1.1)
		if not campo.ler("Crachá", ["“Helena Prado. Comportamento animal.” As fitas amarelas vão para oeste."]):
			campo.legenda.emit("“Helena Prado. Comportamento animal.” As fitas amarelas vão para oeste.", 5.5)
		acertar()
		campo.guardar())
	for k: float in [0.36, 0.72]:
		var q := CRACHA.lerp(ESCONDERIJO, k)
		_estaca(q + (ESCONDERIJO - CRACHA).normalized().orthogonal() * 1.1, k * 5.0)

## Um abrigo baixo de galhos e lona, com uma fresta virada para a pedra.
func _esconderijo() -> void:
	var rumo := PEDRA - ESCONDERIJO
	var g := l._grupo(ESCONDERIJO, atan2(-rumo.x, -rumo.y))      # a frente (-z) olha a pedra
	var mad := Sala.velho("madeira")
	var lona := l._cor(Color(0.17, 0.20, 0.13), 0, 0.95)
	lona.cull_mode = BaseMaterial3D.CULL_DISABLED
	for x: float in [-1.45, 1.45]:
		for z: float in [-1.1, 1.1]:
			l._roda(g, Vector3(x, 0.95, z), 0.05, 2.1, mad)
		l._bloco(g, Vector3(x, 0.95, 0), Vector3(0.06, 1.9, 2.2), mad)
	l._bloco(g, Vector3(0, 0.45, -1.12), Vector3(2.9, 1.0, 0.07), mad)
	l._bloco(g, Vector3(0, 1.72, -1.12), Vector3(2.9, 0.34, 0.07), mad)
	l._bloco(g, Vector3(0, 1.98, 0), Vector3(3.3, 0.05, 2.7), lona, false, Vector3(0.07, 0, 0))
	for k in 6:                                               # galhos por cima, para sumir na mata
		l._roda(g, Vector3(-1.4 + k * 0.55, 2.06, 0), 0.03, 2.9, Kit.material("casca")).rotation = Vector3(PI / 2 + 0.07, 0.12 * (k % 3 - 1), 0)
	for k in 3:
		l._modelo(g, "samambaia", Vector3(-1.75 + k * 1.7, -0.05, -1.55 - 0.12 * (k % 2)), Vector3(0, k * 1.9, 0), 0.8)
	l._modelo(g, "Caixote", Vector3(-0.85, 0, -0.62), Vector3(0, 0.12, 0), 0.75)
	var alto := 0.62
	l._modelo(g, "Gravador", Vector3(-0.85, alto + 0.09, -0.62), Vector3(-0.2, 0.5, 0), 1.5)
	l._bola(g, Vector3(-0.68, alto + 0.02, -0.42), 0.014, l._cor(Color(1, 0.35, 0.1), 3.0))
	fita = l._ponto(g, Vector3(-0.85, alto + 0.1, -0.5), "Ouvir a fita de Helena", 0.0, 3.0)
	fita.usado.connect(_ouvir_primeira)
	for k in 14:                                              # os dias, riscados na madeira
		l._bloco(g, Vector3(1.41, 1.45 - 0.16 * (k / 7), -0.6 + 0.085 * (k % 7)), Vector3(0.012, 0.11, 0.012), l._cor(Color(0.62, 0.55, 0.42)), false, Vector3(0.12 * sin(k), 0, 0))
	l._placa(g, "TORTA   PINTA   VELHO   SOMBRA   MIÚDO", Vector3(0, 1.72, -1.075), 0.0016, Color(0.86, 0.83, 0.72))
	matraca = l._achado(g, Vector3(0.75, 0.95, -0.95), "matraca", "Pegar a matraca", "Duas tábuas presas por uma tira de couro. O cabo está gasto de tanto uso.", _tem_tudo, 3.0)
	matraca_de_madeira(l, matraca)
	bater = l._ponto(g, Vector3(0, 1.2, -1.0), "Segure para bater a matraca", 1.4, 3.0)
	bater.girou.connect(func() -> void: campo.davi._tocar(Kit.som("matraca_madeira"), 0, randf_range(0.96, 1.04)))
	bater.usado.connect(_chamar)
	l._luz(g, Vector3(0.1, 1.6, 0.1), Color(1.0, 0.80, 0.50), 0.55, 3.4)

static func matraca_de_madeira(m: Lugares, pai: Node3D) -> void:
	var mad := Sala.velho("madeira")
	m._bloco(pai, Vector3(0, 0, 0), Vector3(0.11, 0.24, 0.022), mad, false, Vector3(0, 0, 0.15))
	m._bloco(pai, Vector3(0.012, 0.01, 0.035), Vector3(0.10, 0.20, 0.018), mad, false, Vector3(0.16, 0, 0.15))
	m._roda(pai, Vector3(0.028, -0.19, 0), 0.016, 0.16, mad).rotation.z = 0.15
	m._bloco(pai, Vector3(-0.012, 0.10, 0.018), Vector3(0.10, 0.018, 0.05), m._cor(Color(0.24, 0.13, 0.07)), false, Vector3(0, 0, 0.15))

func _naco(pai: Node3D) -> void:
	var c := Kit.material("carne")
	l._bola(pai, Vector3(0, 0.07, 0), 0.17, c, 0.55)
	l._bola(pai, Vector3(0.15, 0.06, 0.06), 0.12, c, 0.6)
	l._roda(pai, Vector3(-0.17, 0.08, 0), 0.024, 0.26, Kit.material("osso")).rotation.z = 1.45

func _isca() -> void:
	campo.ready.connect(func() -> void: campo.fauna._carcaca(["parasaurolophus", PRESA.x, PRESA.y, 0.62]), CONNECT_ONE_SHOT)      # as moscas so tocam dentro da cena
	carne = l._ponto(l._grupo(PRESA + Vector2(1.5, -1.3)), Vector3(0, 0.45, 0), "Segure para cortar a carne", 1.6, 2.6)
	carne.girou.connect(func() -> void: campo.davi._tocar(Kit.som("mastiga"), -8, randf_range(0.8, 1.0)))
	carne.usado.connect(_cortar)
	var g := l._grupo(PEDRA)
	var laje := l._bola(g, Vector3(0, 0.02, 0), 1.05, Kit.material("pedra"), 0.36)
	laje.scale = Vector3(1.0, 1.0, 0.75)
	Restos.sangue(g, Vector3(0, 0.3, 0), 1.7, 0.6)
	pedra = l._ponto(g, Vector3(0, 0.45, 0), "Deixar a carne na pedra", 0.0, 2.8)
	pedra.usado.connect(_deixar_carne)
	_na_pedra = Node3D.new()
	_na_pedra.position = Vector3(0, 0.36, 0)
	g.add_child(_na_pedra)
	_naco(_na_pedra)

## Pedras, um tronco caido por cima e ela embaixo, sob as folhas.
func _toca() -> void:
	var g := l._grupo(TOCA)
	var corpo := StaticBody3D.new()
	g.add_child(corpo)
	for q: Array in [["pedra1", Vector2(-3.5, -2.2), 0.95, 0.4], ["pedra2", Vector2(-2.3, -4.0), 0.85, 1.9], ["pedra1", Vector2(0.4, -4.7), 1.1, 3.0], ["pedra2", Vector2(3.1, -4.0), 0.8, 4.2], ["pedra1", Vector2(3.9, -2.0), 0.6, 1.2]]:
		var onde: Vector2 = q[1]
		var y: float = campo.altura(TOCA.x + onde.x, TOCA.y + onde.y) - campo.altura(TOCA.x, TOCA.y)
		var m := l._modelo(g, q[0], Vector3(onde.x, y - 0.2, onde.y), Vector3(0, q[3], 0), q[2])
		var f := CollisionShape3D.new()
		f.shape = Kit.casco(q[0])
		f.transform = m.transform
		corpo.add_child(f)
		campo._obstaculo(TOCA.x + onde.x, TOCA.y + onde.y, 0.8 * q[2])
	l._modelo(g, "tronco", Vector3(0.3, 1.25, -3.9), Vector3(0.0, 0.10, 0.08), 1.15)
	var leito := Node3D.new()                                 # deitado como o chao, que ali e uma ladeira
	leito.transform = _deitado(TOCA + Vector2(0.2, -1.9), 0.15)
	add_child(leito)
	var ela := Restos.corpo(leito, Vector3.ZERO, 0.0, "Nilda", true, false)
	for x: Node in ela.get_children():                        # foi a febre: nao ha sangue nenhum aqui
		if x is Decal:
			x.queue_free()
	var cabelo := l._cor(Color(0.09, 0.07, 0.06), 0, 0.9)
	for mi: MeshInstance3D in ela.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = null
		for i in mi.mesh.get_surface_count():
			var de := mi.mesh.surface_get_material(i).resource_name
			if not ("pele" in de or "labio" in de or "roupa" in de or "jaqueta" in de or "camisa" in de or "manto" in de):
				mi.set_surface_override_material(i, cabelo)
	_folhas = StandardMaterial3D.new()
	_folhas.roughness = 0.7
	_folhas.cull_mode = BaseMaterial3D.CULL_DISABLED
	_folhas.vertex_color_use_as_albedo = true
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _folha_solta()
	mm.instance_count = 420
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in mm.instance_count:                               # um monte comprido, do peito para baixo
		var x := rng.randfn(0.0, 0.36)
		var z := rng.randf_range(-0.55, 1.15)
		var alto := 0.36 * exp(-x * x * 3.2) * (1.0 - 0.35 * absf(z - 0.2)) * rng.randf_range(0.75, 1.0)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))).scaled(Vector3.ONE * rng.randf_range(0.5, 0.95))
		mm.set_instance_transform(i, Transform3D(b, Vector3(x, alto + 0.03, z)))
		var claro := rng.randf_range(0.65, 1.15)
		mm.set_instance_color(i, Color(claro, claro, claro))
	var monte := MultiMeshInstance3D.new()
	monte.multimesh = mm
	monte.material_override = _folhas
	monte.position = Vector3(0, 0.02, -0.62)
	leito.add_child(monte)
	_folha = Node3D.new()                                     # a que ele traz
	leito.add_child(_folha)
	_folha.position = Vector3(0.02, 0.44, -0.35)
	var uma := l._malha(_folha, _folha_solta(), Vector3.ZERO, l._cor(Color(0.24, 0.46, 0.12), 0.06, 0.6))
	uma.scale = Vector3.ONE * 1.7
	(uma.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	ultima = l._ponto(l._grupo(TOCA + Vector2(0.5, -0.9)), Vector3(0, 0.4, 0), "Segure para afastar as folhas", 1.4, 2.2)
	ultima.usado.connect(_achou_helena)
	var r := l._grupo(TOCA + Vector2(1.5, -1.5), 0.5)
	l._modelo(r, "Gravador", Vector3(0, 0.10, 0), Vector3(-0.25, 0, 0), 1.4)
	gravador = l._ponto(r, Vector3(0, 0.25, 0), "Ouvir a última fita", 0.0, 2.6)
	gravador.usado.connect(_ouvir_ultima)
	deixar = l._ponto(l._grupo(TOCA + Vector2(0.1, -1.1)), Vector3(0, 0.4, 0), "Segure para deixar a matraca com Helena", 1.8, 2.6)
	deixar.usado.connect(_decidir.bind("deixou"))
	levar = l._ponto(r, Vector3(0.7, 0.3, 0.9), "Segure para levar a matraca", 1.8, 2.6)
	levar.usado.connect(_decidir.bind("levou"))
	_na_mao = Node3D.new()
	_na_mao.position = Vector3(0.42, 0.16, -0.35)
	_na_mao.rotation = Vector3(-1.35, 0.5, 0)
	leito.add_child(_na_mao)
	matraca_de_madeira(l, _na_mao)
	l._luz(g, Vector3(0.6, 1.9, 0.2), Color(0.66, 0.86, 0.80), 1.1, 8.0)
	_voz = Kit.fonte3d(g, 30, 2.0)
	_voz.position = Vector3(1.0, 0.6, -1.2)

func _deitado(q: Vector2, giro: float) -> Transform3D:
	var c := _chao(q)
	var x := _chao(q + Vector2(1, 0)) - _chao(q - Vector2(1, 0))
	var z := _chao(q + Vector2(0, 1)) - _chao(q - Vector2(0, 1))
	var y := z.cross(x).normalized()
	return Transform3D(Basis(x.normalized(), y, x.normalized().cross(y)).orthonormalized() * Basis(Vector3.UP, giro), c)

## Uma folha comprida, dobrada no meio.
func _folha_solta() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color.WHITE)
	var p := [Vector3(0, 0, -0.13), Vector3(0.045, 0.014, -0.02), Vector3(0, -0.004, 0.0), Vector3(-0.045, 0.014, -0.02), Vector3(0, 0.0, 0.14)]
	for i: int in [0, 1, 2, 0, 2, 3, 1, 4, 2, 3, 2, 4]:
		st.add_vertex(p[i])
	st.generate_normals()
	return st.commit()

# ---------- estado ----------

func passo() -> int:
	return Missoes.passo[MISSAO]

func foram_embora() -> bool:
	return Missoes.matraca == "levou"

## Quem morre no meio volta ao esconderijo com a carne ainda na pedra.
func repor() -> void:
	_cena += 1
	_ouvindo = false
	susto = 0.0
	quieto = 0.0
	bravo = null
	_tregua = 0.0
	_avisou = false
	_cheirou = false
	if passo() in [4, 5]:
		Missoes.passo[MISSAO] = 3
	_mudar(ACEITA if passo() >= 6 else CASA)
	_folha.visible = passo() >= 6 and not foram_embora()
	for k in bando.size():
		_soltar(bando[k])
		bando[k].ericar(0.0)
		bando[k].colocar(_chao(TOCA + LUGAR[k]), _chao(TOCA + LUGAR[k] * 3.0))
	_folhas.albedo_color = Color(0.30, 0.19, 0.08) if foram_embora() else Color(0.10, 0.21, 0.06)
	acertar()

func acertar() -> void:
	var p := passo()
	cracha.ativo = p < 0
	fita.ativo = p == 0
	matraca.ativo = p == 1 and not Missoes.tem("matraca")
	matraca.visible = p <= 1 and not Missoes.tem("matraca")
	carne.ativo = p == 1 and not Missoes.tem("carne")
	pedra.ativo = p == 2
	_na_pedra.visible = p in [3, 4]
	bater.ativo = p == 3 and estado == CASA
	ultima.ativo = p == 4
	gravador.ativo = p == 6 and not _ouvindo
	deixar.ativo = p == 7
	levar.ativo = p == 7
	_na_mao.visible = Missoes.matraca == "deixou"
	for n: Ponto in [carne, bater, ultima, deixar, levar]:
		n.progresso = 0.0

func atacando() -> bool:
	return bravo != null or acordado and susto > 0.6

## Enquanto a tarefa anda, os outros cacadores do mapa ficam longe.
func em_cena() -> bool:
	return acordado and passo() >= 1 and passo() < 8

func levando() -> Array:
	var r := []
	if Missoes.tem("matraca") and (passo() < 8 or foram_embora()):
		r.append(tr("Matraca de madeira"))
	if Missoes.tem("carne"):
		r.append(tr("Carne"))
	return r

func _mudar(e: int) -> void:
	estado = e
	t = 0.0

func _soltar(v: Vulto) -> void:
	v._acao += 1
	v.ocupado = false
	v.parar()
	v.rotation.x = 0.0

func _dormir() -> void:
	acordado = false
	for v in bando:
		_soltar(v)
		v.visible = false
		v.process_mode = Node.PROCESS_MODE_DISABLED

func _acordar() -> void:
	if foram_embora():
		return
	acordado = true
	for v in bando:
		v.process_mode = Node.PROCESS_MODE_INHERIT
		v.visible = true
	repor()

func _mais_perto(p: Vector3) -> Vulto:
	var m := bando[0]
	for v in bando:
		if v.distancia(p) < m.distancia(p):
			m = v
	return m

func _perto(p: Vector3) -> float:
	return _mais_perto(p).distancia(p)

# ---------- a tarefa ----------

func _falas(lista: Array, fonte: Callable) -> bool:
	_cena += 1
	var esta := _cena
	for f: Array in lista:
		fonte.call(Kit.som(f[0]))
		campo.legenda.emit(f[1], f[2])
		await campo._esperar(f[2] + 0.3)
		if esta != _cena or not is_inside_tree():
			return false
	return true

func _ouvir_primeira() -> void:
	if not Missoes.avancar(MISSAO, 0):
		return
	acertar()
	campo.guardar()
	_falas(FITA, func(s: AudioStream) -> void: campo.davi._tocar(s, -2, 1.0))

func _cortar() -> void:
	carne.progresso = 0.0
	if not Missoes.pegar("carne"):
		return
	campo.davi._tocar(Kit.som("garra2"), -8, 0.7)
	campo.legenda.emit("Ainda está fresca. O cheiro fica nas mãos.", 4.0)
	_tem_tudo()

func _tem_tudo() -> void:
	if Missoes.tem("carne") and Missoes.tem("matraca") and Missoes.avancar(MISSAO, 1):
		campo.guardar()
	acertar()

func _deixar_carne() -> void:
	if not Missoes.avancar(MISSAO, 2):
		return
	Missoes.itens.erase("carne")
	campo.davi._tocar(Kit.som("mastiga"), -10, 0.7)
	campo.legenda.emit("Agora volte ao esconderijo, sem se levantar.", 4.0)
	acertar()
	campo.guardar()

func _chamar() -> void:
	bater.progresso = 0.0
	if passo() != 3 or estado != CASA:
		return
	_acordar_ja()
	_mudar(VEM)
	susto = 0.0
	bando[0].falar("assobio", 6)
	for k in bando.size():
		var a := TAU * k / bando.size() + 0.4
		_soltar(bando[k])
		bando[k].ir(_chao(PEDRA + Vector2(cos(a), sin(a)) * (1.75 if k < 4 else 1.5)), 2.6 + 0.25 * k)
	acertar()

func _acordar_ja() -> void:
	if not acordado:
		_acordar()

func _achou_helena() -> void:
	ultima.progresso = 0.0
	if not Missoes.avancar(MISSAO, 4):
		return
	campo.davi._tocar(Kit.som("folhas"), -4, 0.8)
	campo.legenda.emit("As folhas de cima estão verdes. Alguém as troca.", 4.0)
	quieto = 0.0
	susto = 0.0
	_cheirou = false
	_mudar(CHEIRA)
	acertar()

func _ouvir_ultima() -> void:
	if passo() != 6 or _ouvindo:
		return
	_ouvindo = true
	acertar()
	var ate_o_fim: bool = await _falas(ULTIMA, func(s: AudioStream) -> void:
		_voz.stream = s
		_voz.play())
	if not ate_o_fim:
		return
	_ouvindo = false
	Missoes.avancar(MISSAO, 6)
	acertar()
	campo.guardar()

func _decidir(o_que: String) -> void:
	if passo() != 7:
		return
	Missoes.matraca = o_que
	Missoes.avancar(MISSAO, 7)
	Caderno.observar("deinonychus", 1.0)
	acertar()
	if o_que == "deixou":
		campo.davi._tocar(Kit.som("item"), -10, 0.7)
		bando[4].falar("assobio", -8)
		campo.legenda.emit("Davi põe a matraca na mão dela. Os cinco se juntam em volta.", 5.5)
	else:
		_voz.stream = Kit.som("matraca_madeira")
		_voz.play()
		campo.legenda.emit("A matraca bate no cinto. Os cinco esperam a carne, e ela não vem.", 5.5)
		_mudar(VOLTA)
		for k in bando.size():
			_soltar(bando[k])
			bando[k].ir(_chao(TOCA + Vector2(-18.0 - 2 * k, 14.0 + 3 * k)), 3.4)
	campo.guardar()

# ---------- quadro a quadro ----------

func vigiar(dt: float, p: Vector3) -> void:
	var longe := TOCA.distance_to(Vector2(p.x, p.z))
	if foram_embora():
		if acordado and (estado != VOLTA or t > 7.0 or longe > LONGE):
			_dormir()
		if not acordado and not _viu and longe < 5.0 and _folhas.albedo_color.r > 0.2:
			_viu = true
			campo.legenda.emit("As folhas secaram. Ninguém trouxe outras.", 5.0)
		t += dt
		return
	if not acordado:
		if longe < LONGE:
			_acordar()
		return
	if longe > LONGE + 14 and estado != VEM:
		_dormir()
		return
	t += dt
	_tregua -= dt
	if campo.davi.morto:
		return
	if passo() < 6:
		_sentir(dt, p)
	if bravo:
		_atacar(dt, p)
	match estado:
		CASA, ACEITA: _descansar(dt, p)
		VEM:
			if t > 14.0 or bando.all(func(v: Vulto) -> bool: return v.destino == Vector3.INF) and t > 1.0:
				_mudar(COME)
				Missoes.avancar(MISSAO, 3)
				acertar()
				campo.legenda.emit("Eles estão comendo. Dê a volta por fora, agachado e sem luz.", 5.0)
		COME: _comer(dt)
		VOLTA:
			if t > 9.0:
				_mudar(CASA)
				acertar()
		CHEIRA: _cheirar(dt, p)

func _descansar(dt: float, p: Vector3) -> void:
	for k in bando.size():
		var v := bando[k]
		if v == bravo or v.ocupado or v.destino != Vector3.INF:
			continue
		var lar := _chao(TOCA + LUGAR[k])
		if v.distancia(lar) > 1.6:
			v.ir(lar, 1.6)
		elif susto > 0.3 or passo() >= 6 and v.distancia(p) < 6:
			_virar(v, p, dt, 2.0)
	if estado == ACEITA and t > 11.0:
		t = 0.0
		bando[4].falar("pio", -10)

func _virar(v: Vulto, p: Vector3, dt: float, g: float) -> void:
	v.rotation.y = rotate_toward(v.rotation.y, atan2(v.global_position.x - p.x, v.global_position.z - p.z), dt * g)

func _comer(dt: float) -> void:
	for k in bando.size():
		var v := bando[k]
		if v == bravo or v.destino != Vector3.INF:
			continue
		_virar(v, _chao(PEDRA), dt, 4.0)
		v.rotation.x = lerpf(v.rotation.x, -0.42 + 0.10 * sin(t * (3.1 + 0.4 * k) + k * 2.0), 1.0 - exp(-4.0 * dt))
	if fmod(t, 2.6) < dt:
		bando[randi() % 4].falar("mastiga", -6)
	_na_pedra.scale = Vector3.ONE * lerpf(1.0, 0.45, minf(1.0, t / COMEM))
	if t > COMEM and bravo == null:
		_na_pedra.scale = Vector3.ONE
		for v in bando:
			_soltar(v)
		_mudar(VOLTA)
		for k in bando.size():
			bando[k].ir(_chao(TOCA + LUGAR[k]), 2.0)
		if passo() == 4:
			Missoes.saltar(MISSAO, 1)
			campo.legenda.emit("A carne acabou e eles voltaram. Corte mais.", 4.5)
			acertar()

## Voltam para a toca com ele la dentro. So quem fica abaixado, parado e no escuro passa.
func _cheirar(dt: float, p: Vector3) -> void:
	var davi: Davi = campo.davi
	var velho := bando[0]
	if t > 3.0 and t - dt <= 3.0:
		campo.legenda.emit("Eles voltaram. Agache, apague a luz e não se mexa.", 5.0)
		velho.falar("assobio", 4)
		for k in bando.size():
			_soltar(bando[k])
			if k:
				bando[k].ir(_chao(TOCA + LUGAR[k]), 2.4 + 0.2 * k)
	if t < 3.2 or bravo:
		return
	var d := velho.distancia(p)
	if d > 2.3:
		if t > 5.0 or d > 6:
			velho.rotation.x = 0.0
			velho.ir(p, 1.7)
	else:
		velho.parar()
		_virar(velho, p, dt, 3.0)
		velho.rotation.x = lerpf(velho.rotation.x, -0.16 + 0.05 * sin(t * 5.0), 1.0 - exp(-3.0 * dt))
		if not _cheirou:
			_cheirou = true
			velho.falar("respiro", 6)
			campo.legenda.emit("Ele cheira as suas mãos. Elas cheiram a carne.", 5.0)
	if d < 3.0 and davi.mov.agachado and davi.mov.velocidade() < 0.2 and not davi.lanterna():
		quieto += dt
	if quieto > QUIETO:
		_aceitar()

func _aceitar() -> void:
	susto = 0.0
	Missoes.avancar(MISSAO, 5)
	_mudar(ACEITA)
	_folha.visible = true
	for v in bando:
		_soltar(v)
		v.ericar(0.0)
	bando[4].falar("pio", 0)
	campo.davi._tocar(Kit.som("folhas"), -10, 1.2)
	campo.legenda.emit("O menor põe uma folha nova em cima dela.", 5.0)
	acertar()
	campo.guardar()

# ---------- o que irrita o bando ----------

func escondido(p: Vector3) -> bool:
	return ESCONDERIJO.distance_to(Vector2(p.x, p.z)) < ENTRA

func _assustar(k: float) -> void:
	if not acordado or passo() >= 6 or _tregua > 0 or bravo or campo.davi.morto:
		return
	susto = minf(1.0, susto + k)

func _barulho(pos: Vector3, alcance: float, som: String) -> void:
	if not acordado or passo() >= 6:
		return
	var d := _perto(pos)
	if som == "fogo" and d < 14 or som in Fauna.CARNIVOROS and som != "assobio" and d < alcance * 1.3:
		if bravo:
			_desistir()
		_tregua = 8.0
		susto = 0.0
	elif d < 9:
		_assustar(0.3)

func _sentir(dt: float, p: Vector3) -> void:
	var davi: Davi = campo.davi
	if bravo or _tregua > 0:
		return
	var d := _perto(p)
	var ve := (VISTA * 0.8 if estado == COME else VISTA) * lerpf(1.0, Nivel.sente(), 0.4)
	var k := -0.25
	if escondido(p) or estado == CHEIRA and t < 4.5:
		k = -0.5
	elif davi.mov.correndo_de_fato() and d < ve * 1.4:
		k = 1.1
	elif davi.lanterna() and d < ve * 1.1:
		k = 0.45
	elif not davi.mov.agachado and d < ve:
		k = 0.36 if davi.mov.velocidade() > 0.3 else 0.16
	elif d < 4.2 and (estado != CHEIRA or davi.mov.velocidade() > 0.4):
		k = 0.30
	susto = clampf(susto + k * dt, 0.0, 1.0)
	if susto > 0.35 and not _avisou:
		_avisou = true
		var v := _mais_perto(p)
		v.falar("rosnado", 6)
		for r in bando:
			r.ericar(0.8)
		campo.legenda.emit("Eles notaram você. Agache, apague a luz e recue.", 4.0)
	elif susto < 0.08 and _avisou:
		_avisou = false
		for r in bando:
			r.ericar(0.0)
	if susto >= 1.0 and not Nivel.paz():
		bravo = _mais_perto(p)
		_t_bravo = 0.0
		_soltar(bravo)
		bravo.ericar(1.0)
		bravo.falar("rosnado", 9)

func _atacar(dt: float, p: Vector3) -> void:
	_t_bravo += dt
	if _t_bravo < 0.7:
		_virar(bravo, p, dt, 6.0)
		return
	if bravo.ocupado:
		return
	bravo.ir(p, 6.4 * Nivel.rapidez())
	if bravo.distancia(p) < 1.7:
		bravo.agir("Golpe", "garra1", 4)
		campo.davi.ferir(Nivel.dano(1), bravo.global_position, REGRA)
		_desistir()
	elif _t_bravo > 5.5 or escondido(p):
		_desistir()

func _desistir() -> void:
	susto = 0.2
	_tregua = 5.0
	var v := bravo
	bravo = null
	await campo._esperar(0.8)
	if not is_inside_tree() or v == bravo:
		return
	_soltar(v)
	if estado in [COME, VEM]:
		var fora := ((v.global_position - _chao(PEDRA)) * Vector3(1, 0, 1)).normalized()
		v.ir(_chao(PEDRA) + fora * 1.75, 3.0)
	else:
		v.ir(_chao(TOCA + LUGAR[bando.find(v)]), 3.0)
