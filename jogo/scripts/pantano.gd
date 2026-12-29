class_name Pantano
extends Passagem
## Missao 14, Agua Parada. Um pantano na neblina, de pedra em pedra. Os sapos calam e os vaga-lumes apagam onde o
## Espinossauro passa. A comporta da casa de bombas faz a agua correr, e as folhas mostram o caminho ate o predio.

const CHEGADA := Vector2(0, 68)
const ILHAS := [[Vector2(0, 68), 11.0], [Vector2(4, 22), 9.0], [Vector2(8, -20), 9.0], [Vector2(8, -52), 5.0], [Vector2(37, -33), 5.0]]
# baixios de meio metro de agua que ligam uma ilha a outra
const BAIXIOS := [
	[Vector2(0, 58), Vector2(-3, 50), Vector2(-5, 44), Vector2(0, 35), Vector2(3, 29)],
	[Vector2(6, 14), Vector2(13, 5), Vector2(14, -2), Vector2(11, -12)],
	[Vector2(0, -23), Vector2(-12, -30), Vector2(-20, -39), Vector2(-19, -49), Vector2(-13, -57), Vector2(-13, -61)],
	[Vector2(8, -28), Vector2(8, -50)], [Vector2(16, -22), Vector2(36, -32)]]
const PEDRAS := [Vector2(0, 55.4), Vector2(-0.9, 53.5), Vector2(-2.0, 51.8), Vector2(-4.9, 46.2), Vector2(-5.3, 44.2), Vector2(-4.4, 42.4), Vector2(-1.4, 37.3), Vector2(0.0, 35.8),
	Vector2(7.6, 11.4), Vector2(9.0, 10.0), Vector2(13.3, 4.0), Vector2(13.9, 2.1), Vector2(13.9, 0.1), Vector2(12.2, -7.4),
	Vector2(-3.4, -25.0), Vector2(-5.2, -26.0), Vector2(-11.4, -29.6), Vector2(-13.0, -31.0), Vector2(-19.0, -38.0), Vector2(-20.0, -39.8), Vector2(-20.0, -41.8), Vector2(-18.8, -49.2), Vector2(-17.4, -50.8),
	Vector2(8, -33), Vector2(8, -35), Vector2(8, -42), Vector2(20, -24), Vector2(21.8, -25), Vector2(28.2, -28.2)]
const CORRENTE := [Vector2(9, -31), Vector2(-2, -30), Vector2(-11, -26), Vector2(-17, -34), Vector2(-24, -42), Vector2(-22, -51), Vector2(-15, -57), Vector2(-12, -60.5)]
const BOMBAS := Vector2(8, -18)
const VOLANTE := Vector2(5.4, -16.8)
const TETO := Rect2(-18, -75, 16, 15)
const ESCOTILHA := Vector2(-8, -69)
const REGRA := "Ele sente a água se mexer.\nEntre agachado e descanse em cada pedra."

var agua := 0.0
var cobras: Cobras
var espino: Nadador
var volante: Ponto
var solta: Ponto                                 # a roda vermelha, fora do lugar
var escotilha: Ponto
var aberta := false
var gigante: Vulto
var _perdido := 0.0                             # segundos na bifurcacao sem achar a corrente
var _roda_v: Node3D
var _r := FastNoiseLite.new()
var _coro: Array = []                            # [lugar, som dos sapos, vaga-lumes, espera]
var _folhas: MultiMesh
var _boia: Array[Vector3] = []                   # [ao longo da corrente, desvio, giro]
var _comp := 0.0
var _molhado := 0.0                             # segundos desde que entrou na agua
var _rio: AudioStreamPlayer3D
var _bramou := false
var _bate := 0.0
var _coracao: AudioStreamPlayer

# ---------- terreno e agua ----------

static func _ate_linha(p: Vector2, linha: Array) -> float:
	var m := 1e9
	for i in linha.size() - 1:
		m = minf(m, p.distance_to(Geometry2D.get_closest_point_to_segment(p, linha[i], linha[i + 1])))
	return m

func _alt(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var o := _r.get_noise_2d(x, z)
	var h := -3.6 + o * 0.5
	for l_: Array in BAIXIOS:
		h = maxf(h, lerpf(-0.55, -3.6, smoothstep(2.6, 7.0, _ate_linha(p, l_))))
	for i: Array in ILHAS:
		var d := p.distance_to(i[0]) + o * 0.8
		h = maxf(h, lerpf(0.65 + o * 0.25, -0.55, smoothstep(i[1] - 4.0, i[1], d)) if d < i[1] else lerpf(-0.55, -3.6, smoothstep(i[1], i[1] + 5.0, d)))
	var margem := maxf(absf(x) - 46.0, maxf(z - 82.0, -90.0 - z))
	return lerpf(h, 1.6 + o * 2.0, smoothstep(0.0, 9.0, margem))

func fundura(x: float, z: float) -> float:
	return maxf(0.0, agua - altura(x, z))

var _beiras: Array = []

func _ninhos() -> Array:
	if _beiras.is_empty():
		_beiras = [[_na_beira(ILHAS[1]), _na_beira(ILHAS[1], 5.0), 1.6, false], [_na_beira(ILHAS[3]), _na_beira(ILHAS[3], 5.0), 1.5, true], [_na_beira(ILHAS[4]), _na_beira(ILHAS[4], 5.0), 1.5, false]]
	return _beiras

func _tem_cobra(p: Vector2) -> bool:
	return _ninhos().any(func(q: Array) -> bool: return p.distance_to(q[0]) < 2.8)

## Na beira de uma ilha, do lado de fora do caminho. fora < 0: em terra.
func _na_beira(ilha: Array, fora := -1.2) -> Vector2:
	var melhor: Vector2 = ilha[0]
	var longe := -1.0
	for k in 16:
		var u := Vector2.from_angle(k * TAU / 16.0)
		var r := 1.0
		while r < 30.0 and altura(ilha[0].x + u.x * r, ilha[0].y + u.y * r) > agua:
			r += 0.25
		var q: Vector2 = ilha[0] + u * r
		var d := INF
		for l_: Array in BAIXIOS:
			d = minf(d, _ate_linha(q, l_))
		if d > longe:
			longe = d
			melhor = q + u * fora
	return melhor

func molhado(p: Vector3) -> bool:
	return p.y < agua and fundura(p.x, p.z) > 0.05

func piso(p: Vector3) -> Array:
	return ["Concreto", 1.0] if TETO.has_point(Vector2(p.x, p.z)) else ["Lama", 0.8]

func _ready() -> void:
	numero = 12
	missao = "pantano"
	meia = 60.0
	z_sul = 92.0
	z_norte = -104.0
	seguro = CHEGADA
	_rng.seed = 317
	_r.seed = 12
	_r.frequency = 0.06
	add_to_group("lago")
	_noite()
	_amb.fog_light_color = Color(0.085, 0.125, 0.095)
	_amb.fog_density = 0.0245
	_amb.ambient_light_color = Color(0.36, 0.46, 0.38)
	_amb.volumetric_fog_albedo = Color(0.60, 0.74, 0.60)
	_volume_nevoa(Vector3(120, 5, 200), Vector3(0, 1.6, -6), 0.11, 1.5, 0.0, Color(0.55, 0.80, 0.66))      # rente a agua
	_malha_do_chao(_chao(), func(x: float, z: float) -> Color: return Color(0.6 if _alt(x, z) < 0.1 else 0.0, 0, 0))
	_fechar(8.0)
	_montar_pecas()
	_encher()
	_cercar_fundo()
	_mata()
	_por_pedras()
	_chegada()
	_casa_de_bombas()
	_ilhas_erradas()
	_predio()
	_folhas_na_agua()
	_coros()
	if Missoes.feita(missao):
		Marcas.montar(self)
	_criar_davi(seguro, 0)
	Rugidos.criar(self, davi, ["bramido", "rugido"], 45, 95)
	Restos.corpo(self, _em(Vector2(9.0, 25.0)), 2.0, "Nilda", true, true)
	Restos.rastro(self, [Vector2(5.5, 28.0), Vector2(9.0, 25.0)], altura, 0.9, 0.9)
	Restos.corpo(self, _em(Vector2(3.0, -22.5)), 0.5, "Bento", true, false)
	Restos.rastro(self, [Vector2(7, -26), Vector2(3.0, -22.5)], altura, 0.9, 0.9)
	cobras = Cobras.criar(self, agua, _ninhos())
	espino = _novo("spinosaurus", _em(Vector2(24, 44)), 1.0, Nadador.new())
	espino.fundura = fundura
	espino.agua = agua
	espino.molhar = onda
	espino.desviar = desviar
	espino.perto = _ronda
	espino.preparar(davi)
	espino.dados = espino.dados.duplicate()
	espino.dados.regra = REGRA
	espino.mergulhar()
	espino.recolher()
	espino.bramiu.connect(func() -> void: _bramou = true)
	espino.curioso.connect(func() -> void: _dizer("curioso", "Ele sentiu a água. Suba em uma pedra e fique quieto.", 4.5))
	predadores.append(espino)
	gigante = _novo("brachiosaurus", _em(Vector2(37, 6)), 1.0)      # um gigante parado na neblina, com agua pelo joelho
	gigante.colocar(_em(Vector2(37, 6)), _em(Vector2(20, 30)))
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "insetos_loop", -20).play()
	Kit.fonte(self, "vento_loop", -20).play()
	Missoes.achar(missao)
	Missoes.seguida = missao
	Caos.criar(self).pantano()
	repor()

func _encher() -> void:
	_criar_agua()
	_lago_mat.set_shader_parameter("cor", Color(0.034, 0.050, 0.028))
	_lago_mat.set_shader_parameter("horizonte", Color(0.110, 0.200, 0.160))
	_lago_mat.set_shader_parameter("alto", Color(0.022, 0.052, 0.050))
	var m := PlaneMesh.new()
	m.size = Vector2(meia * 2, z_sul - z_norte)
	m.material = _lago_mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = Vector3(0, agua, (z_sul + z_norte) / 2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Dali para o fundo ninguem passa a pe: uma parede invisivel segue a curva de 1,25 m.
func _cercar_fundo() -> void:
	var faces := PackedVector3Array()
	var iso := 1.25
	var dentro_ := TETO.grow(0.4)
	for i in range(-46, 46):
		for j in range(-88, 86):
			var q := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			if dentro_.has_point(q[0]) and dentro_.has_point(q[2]):
				continue
			var cortes: Array[Vector2] = []
			for k in 4:
				var a: Vector2 = q[k]
				var b: Vector2 = q[(k + 1) % 4]
				var fa := fundura(a.x, a.y) - iso
				var fb := fundura(b.x, b.y) - iso
				if (fa > 0) != (fb > 0):
					cortes.append(a.lerp(b, fa / (fa - fb)))
			for k in range(0, cortes.size() - 1, 2):
				var a := Vector3(cortes[k].x, -5, cortes[k].y)
				var b := Vector3(cortes[k + 1].x, -5, cortes[k + 1].y)
				var c := Vector3.UP * 14
				faces.append_array([a, b, b + c, a, b + c, a + c])
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(faces)
	var f := CollisionShape3D.new()
	f.shape = s
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 8
	corpo.add_child(f)
	add_child(corpo)

func _do_caminho(p: Vector2) -> float:
	var m := 1e9
	for q: Array in BAIXIOS:
		m = minf(m, _ate_linha(p, q))
	for q: Array in ILHAS:
		m = minf(m, p.distance_to(q[0]) - q[1])
	return minf(m, p.distance_to(TETO.get_center()) - 11.0)

func _mata() -> void:
	var arv := {"arvore1": [], "arvore2": [], "arvore3": []}
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var postos: Array[Vector2] = []
	for i in 1500:
		var p := Vector2(_rng.randf_range(-58, 58), _rng.randf_range(-102, 90))
		var borda := maxf(absf(p.x) - 46.0, maxf(p.y - 82.0, -90.0 - p.y))
		var longe := 9.0 if borda < 1.0 else 3.4                     # na agua ficam espacadas: ele passa entre elas
		if _do_caminho(p) < 5.5 or borda < 1.0 and i % 4 or p.distance_to(Vector2(37, 6)) < 13 or postos.any(func(q: Vector2) -> bool: return q.distance_to(p) < longe):
			continue
		postos.append(p)
		var e := _rng.randf_range(0.8, 1.3)
		arv[["arvore1", "arvore2", "arvore3"][i % 3]].append(_tr(p.x, p.y, e, 0.1, 0.09))
		_tronco_fisico(corpo, p.x, p.y, e)
	for q: Array in [[Vector2(-7, 70), 1.0], [Vector2(8, 72), 1.1], [Vector2(-1.4, 23), 0.9], [Vector2(9.5, 25), 1.0], [Vector2(13, -23), 0.9]]:
		arv["arvore2"].append(_tr(q[0].x, q[0].y, q[1], 0.1, 0.05))
		_tronco_fisico(corpo, q[0].x, q[0].y, q[1])
	for a: String in arv:
		_espalhar(a, arv[a])
	var cap := []
	var sam := []
	for i in 15000:
		var p := Vector2(_rng.randf_range(-56, 56), _rng.randf_range(-98, 86))
		var f := altura(p.x, p.y)
		if f < -0.45 or f > 0.55 and i % 3 or _pedra_em(p, 1.5) or p.distance_to(BOMBAS) < 4.0 or p.distance_to(VOLANTE) < 2 or p.distance_to(CHEGADA) < 1.5 or TETO.grow(2).has_point(p):
			continue
		if f < -0.02:                              # juncos na beira
			if _ate_linha(p, BAIXIOS[0]) > 2 and _ate_linha(p, BAIXIOS[1]) > 2 and _ate_linha(p, BAIXIOS[2]) > 2:
				cap.append(_tr(p.x, p.y, _rng.randf_range(1.2, 2.0)))
		elif i % 4 == 0:
			sam.append(_tr(p.x, p.y, _rng.randf_range(0.6, 1.2), 0.04, 0.15))
		else:
			cap.append(_tr(p.x, p.y, _rng.randf_range(0.5, 1.0)))
	for l_: Array in [cap, sam]:                       # some, mas continua na conta
		for k in l_.size():
			if _tem_cobra(Vector2(l_[k].origin.x, l_[k].origin.z)):
				l_[k] = l_[k].scaled_local(Vector3.ONE * 0.001)
	_espalhar("capim", cap, 46.0, false, Color(0.85, 1.0, 0.7))
	_espalhar("samambaia", sam, 60.0, false)
	(func() -> void: _miudezas(Rect2(-meia + 2, z_norte + 2, meia * 2 - 4, z_sul - z_norte - 4), func(p: Vector2, _n: String) -> bool: return altura(p.x, p.y) > 0.12 and not _tem_cobra(p), {
		"arbusto1": [700, 0.6, 1.2, Color(0.85, 1.0, 0.7), 60.0], "arbusto2": [300, 0.6, 1.3, Color.WHITE, 55.0], "galhos": [500, 0.6, 1.2, Color.WHITE, 45.0], "toco": [120, 0.7, 1.3, Color.WHITE, 0.0], "folhas_chao": [900, 0.8, 1.5, Color.WHITE, 34.0]})).call_deferred()

func _pedra_em(p: Vector2, r: float) -> bool:
	return PEDRAS.any(func(q: Vector2) -> bool: return q.distance_to(p) < r)

func _por_pedras() -> void:
	for q: Vector2 in PEDRAS:
		_pedra(q, Kit.material("pedra"), altura(q.x, q.y), 0.74)

# ---------- lugares ----------

func _chegada() -> void:
	var conc := Sala.velho("concreto")
	var g := l._grupo(Vector2(0, 76.5))
	l._bloco(g, Vector3(0, 1.8, 1.2), Vector3(17, 5.6, 1.2), conc)
	l._bloco(g, Vector3(0, 4.7, 0.9), Vector3(17.6, 0.4, 2.0), conc)
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(s * 8.0, 1.2, -0.8), Vector3(0.6, 4.2, 4.0), conc)
	l._roda(g, Vector3(0, 1.6, 0.56), 1.5, 0.3, Sala.velho("metal")).rotation.x = PI / 2
	l._roda(g, Vector3(0, 1.6, 0.40), 1.25, 0.03, l._cor(Color(0.004, 0.006, 0.005))).rotation.x = PI / 2
	l._luz(g, Vector3(0, 4.2, -2.2), Color(0.75, 0.90, 0.70), 1.2, 11.0)
	for q: Array in [["pedra", 1.8, 66.0], ["pedra", 2.3, 65.6], ["pedra", 1.9, 65.2], ["pedra", 2.4, 20.0], ["pedra", 2.0, 19.6], ["pedra", 10.6, -22.0], ["pedra", 10.2, -22.5], ["pedra", 9.8, -22.0], ["curativo", 37.8, -34.0], ["pedra", 8.8, -53.0], ["pedra", 7.4, -53.4]]:
		Pegavel.criar(self, q[0], _em(Vector2(q[1], q[2]), 0.04))

func _casa_de_bombas() -> void:
	var tij := Sala.velho("reboco")
	var met := Sala.velho("metal")
	var g := l._grupo(BOMBAS + Vector2(3.2, 0.5))
	l._bloco(g, Vector3(0, 0.05, 0), Vector3(4.6, 0.5, 4.4), Sala.velho("concreto"))
	l._muro(g, Vector2(-2.1, -2), Vector2(2.1, -2), 2.8, tij, [[2.1, 1.0, 1.0, 1.9]])
	l._muro(g, Vector2(2.1, -2), Vector2(2.1, 2), 2.8, tij)
	l._muro(g, Vector2(-2.1, 2), Vector2(2.1, 2), 2.8, tij)
	l._bloco(g, Vector3(0, 2.95, 0), Vector3(5.0, 0.18, 4.8), Sala.velho("telha"), false, Vector3(0, 0, 0.06))
	l._roda(g, Vector3(0.9, 0.9, 0), 0.5, 1.7, met).rotation.x = PI / 2
	l._bloco(g, Vector3(0.9, 0.5, 0), Vector3(0.9, 0.5, 1.5), Sala.velho("escuro"))
	l._luz(g, Vector3(-1.0, 2.4, 0), Color(1, 0.70, 0.36), 1.8, 9.0)
	l._bola(g, Vector3(-1.0, 2.62, 0), 0.07, l._cor(Color(1, 0.75, 0.4), 5.0))
	l._placa(g, tr("CASA DE BOMBAS"), Vector3(0, 2.5, 2.16), 0.0042, Color(0.80, 0.76, 0.62))
	# o volante da comporta, na beira da ilha
	var v := l._grupo(VOLANTE)
	l._bloco(v, Vector3(0, 0.5, 0), Vector3(0.24, 1.2, 0.24), met)
	_roda_v = Node3D.new()
	_roda_v.position = Vector3(0, 1.12, 0)
	v.add_child(_roda_v)
	var verm := l._cor(Color(0.42, 0.07, 0.04))
	for k in 10:
		var a := k * TAU / 10
		l._bloco(_roda_v, Vector3(cos(a) * 0.42, 0, sin(a) * 0.42), Vector3(0.29, 0.05, 0.05), verm, false, Vector3(0, -a - PI / 2, 0))
	for k in 2:
		l._bloco(_roda_v, Vector3.ZERO, Vector3(0.84, 0.04, 0.05), verm, false, Vector3(0, k * PI / 2, 0))
	l._luz(v, Vector3(0, 2.0, 0.4), Color(1, 0.70, 0.36), 0.8, 4.5)
	volante = l._ponto(v, Vector3(0, 1.1, 0), "Segure para abrir a comporta", 3.6, 2.6)
	# alguem tirou o volante e guardou dentro da casa, encostado na parede
	solta = l._achado(g, Vector3(-1.1, 0.75, -1.5), "volante", "Pegar o volante", "O volante da comporta. Alguém tirou para ninguém abrir a água.", _acertar_volante, 2.6)
	var aro := Node3D.new()
	aro.rotation = Vector3(1.25, 0, 0)
	solta.add_child(aro)
	for k in 10:
		var a := k * TAU / 10
		l._bloco(aro, Vector3(cos(a) * 0.42, 0, sin(a) * 0.42), Vector3(0.29, 0.05, 0.05), verm, false, Vector3(0, -a - PI / 2, 0))
	for k in 2:
		l._bloco(aro, Vector3.ZERO, Vector3(0.84, 0.04, 0.05), verm, false, Vector3(0, k * PI / 2, 0))
	volante.girou.connect(func() -> void:
		davi._tocar(Kit.som("manivela"), -6, 0.7)
		onda(_em(Vector2(0, -24)), 0.7))
	volante.usado.connect(_abrir)
	_rio = Kit.fonte3d(self, 55, -4)
	_rio.stream = Kit.som("rio_loop")
	_rio.position = Vector3(-1, 0.2, -26)

## Os dois caminhos em que a agua nao corre: valem uma pedra, um curativo e uma pista.
func _ilhas_erradas() -> void:
	l._modelo(l._grupo(Vector2(8, -53)), "ossada", Vector3(0, -0.15, 0), Vector3(0, 0.8, 0), 0.45)
	var b := l._grupo(Vector2(38.4, -31.0), 0.7)
	var mad := Sala.velho("madeira")
	l._bloco(b, Vector3(0, 0.12, 0), Vector3(1.1, 0.08, 3.4), mad, false)
	for s: float in [-1.0, 1.0]:
		l._bloco(b, Vector3(s * 0.58, 0.36, 0), Vector3(0.08, 0.5, 3.4), mad, false, Vector3(0, 0, -s * 0.2))
	l._bloco(b, Vector3(0, 0.36, 1.7), Vector3(1.2, 0.5, 0.08), mad, false)
	l._placa(b, tr("GÊNESIS"), Vector3(0, 0.40, 1.76), 0.0028, Color(0.75, 0.78, 0.74))

func _predio() -> void:
	var conc := Sala.velho("concreto")
	var c := TETO.get_center()
	l._bloco(l, Vector3(c.x, 0.22, c.y), Vector3(TETO.size.x, 0.5, TETO.size.y), conc)
	l._bloco(l, Vector3(c.x, -2.2, c.y), Vector3(TETO.size.x - 0.5, 4.3, TETO.size.y - 0.5), Sala.velho("azulejo"), false)
	l._bloco(l, Vector3(-13, -0.10, -58.9), Vector3(5.6, 0.30, 3.6), conc, true, Vector3(0.36, 0, 0))        # a laje caida serve de rampa
	for x: float in [TETO.position.x + 0.2, TETO.end.x - 0.2]:
		l._bloco(l, Vector3(x, 0.66, c.y), Vector3(0.35, 0.4, TETO.size.y), conc, false)
	l._bloco(l, Vector3(c.x, 0.66, TETO.position.y + 0.2), Vector3(TETO.size.x, 0.4, 0.35), conc, false)
	var acesa := l._cor(Color(0.30, 0.75, 0.48), 1.3)
	for k in 5:                                    # as janelas do andar de baixo, ainda acesas
		l._bloco(l, Vector3(-16.4 + k * 3.2, -0.85, TETO.end.y - 0.22), Vector3(1.7, 0.8, 0.08), acesa, false)
		for q: float in [-0.42, 0.0, 0.42]:
			l._bloco(l, Vector3(-16.4 + k * 3.2 + q, -0.85, TETO.end.y - 0.16), Vector3(0.06, 0.8, 0.06), Sala.velho("escuro"), false)
		l._luz(l, Vector3(-16.4 + k * 3.2, -0.25, TETO.end.y + 0.9), Color(0.35, 0.95, 0.60), 0.9, 4.0)
	# parede baixa dos lados: dali so se cai no fundo
	for q: Array in [[Vector3(-18, 3, c.y), Vector3(0.3, 8, 15)], [Vector3(-2, 3, c.y), Vector3(0.3, 8, 15)], [Vector3(c.x, 3, -75), Vector3(16, 8, 0.3)], [Vector3(-16.9, 3, -60), Vector3(2.2, 8, 0.3)], [Vector3(-6.1, 3, -60), Vector3(8.2, 8, 0.3)]]:
		_parede(q[0], q[1]).collision_layer = 8
	# a caixa d'agua com o nome, e a escotilha
	var g := l._grupo(Vector2(-13.8, -71.5))
	g.position.y = 0.0                              # sobre o telhado, nao no fundo
	l._bloco(g, Vector3(0, 1.75, 0), Vector3(4.6, 2.6, 2.6), conc)
	l._placa(g, tr("GÊNESIS"), Vector3(0, 2.1, 1.33), 0.0105, Color(0.62, 0.74, 0.66))
	l._luz(g, Vector3(0, 3.4, 2.4), Color(0.6, 0.9, 0.7), 1.0, 7.0)
	for k in 3:
		l._bloco(l, Vector3(-4.0, 1.0, -63.5 - k * 2.2), Vector3(1.4, 1.1, 1.4), Sala.velho("metal"))
	var e := l._grupo(ESCOTILHA)
	e.position.y = 0.0
	l._bloco(e, Vector3(0, 0.62, 0), Vector3(1.9, 0.34, 1.9), Sala.velho("metal"))
	l._bloco(e, Vector3(0, 0.81, 0), Vector3(1.45, 0.05, 1.45), acesa, false)
	for k in 4:
		l._bloco(e, Vector3(-0.54 + k * 0.36, 0.86, 0), Vector3(0.05, 0.05, 1.5), Sala.velho("escuro"), false)
	l._luz(e, Vector3(0, 1.6, 0), Color(0.35, 0.95, 0.60), 1.8, 8.0)
	escotilha = l._ponto(e, Vector3(0, 0.95, 0), "Segure para abrir a escotilha", 2.6, 2.4)
	escotilha.girou.connect(func() -> void: davi._tocar(Kit.som("corda"), -8, 0.6))
	escotilha.usado.connect(_descer)

func _folha_disco(cor: Color, lados: int, brilho := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for k in lados:                                 # com o corte da vitoria-regia
		var a := 0.25 + (TAU - 0.5) * k / lados
		var b := 0.25 + (TAU - 0.5) * (k + 1) / lados
		for v: Vector3 in [Vector3.ZERO, Vector3(cos(a), 0, sin(a)), Vector3(cos(b), 0, sin(b))]:
			st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	if brilho > 0:                                  # as secas se veem no escuro: sao a pista
		m.emission_enabled = true
		m.emission = cor * brilho
	st.set_material(m)
	return st.commit()

func _multi(malha: Mesh, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malha
	mm.instance_count = n
	for i in n:
		var k := _rng.randf_range(0.6, 1.3)
		mm.set_instance_color(i, Color(k * _rng.randf_range(0.85, 1.25), k, k * 0.8))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm

func _folhas_na_agua() -> void:
	var fixas := _multi(_folha_disco(Color(0.10, 0.20, 0.07), 14), 900)
	for i in 900:
		var p := Vector2.ZERO
		for k in 40:
			p = Vector2(_rng.randf_range(-44, 44), _rng.randf_range(-88, 80))
			if fundura(p.x, p.y) > 0.6 and not _pedra_em(p, 2.6) and _ate_linha(p, BAIXIOS[2]) > 3.0 and not TETO.grow(1.5).has_point(p):
				break
		var e := _rng.randf_range(0.25, 0.95)
		fixas.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(e, 1, e)), Vector3(p.x, agua + 0.012 + 0.00002 * i, p.y)))
	_folhas = _multi(_folha_disco(Color(0.80, 0.58, 0.16), 6, 0.35), 420)          # folhas secas: sao elas que andam
	for i in CORRENTE.size() - 1:
		_comp += CORRENTE[i].distance_to(CORRENTE[i + 1])
	for i in 420:
		_boia.append(Vector3(_rng.randf() * _comp, _rng.randf_range(-4.5, 4.5), _rng.randf() * TAU))
	_levar(0.0)
	var paradas := _multi(_folha_disco(Color(0.80, 0.58, 0.16), 6, 0.35), 260)     # nos outros caminhos ficam onde estao
	for i in 260:
		var linha: Array = [BAIXIOS[3], BAIXIOS[4], BAIXIOS[1], BAIXIOS[0]][i % 4]
		var a := _rng.randi() % (linha.size() - 1)
		var p: Vector2 = linha[a].lerp(linha[a + 1], _rng.randf()) + Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-4, 4))
		paradas.set_instance_transform(i, _folhinha(p, _rng.randf() * TAU, i))

func _folhinha(p: Vector2, giro: float, i: int) -> Transform3D:
	var e := 0.13 + 0.10 * ((i * 7) % 10) / 10.0
	if fundura(p.x, p.y) < 0.08 or _pedra_em(p, 1.0) or TETO.has_point(p):
		e = 0.0001
	return Transform3D(Basis(Vector3.UP, giro).scaled(Vector3(e, 1, e * 0.6)), Vector3(p.x, agua + 0.02, p.y))

## Leva as folhas pela corrente. Parada a agua, elas so boiam.
func _levar(dt: float) -> void:
	for i in _boia.size():
		var b := _boia[i]
		if aberta:
			b.x = fmod(b.x + dt * (0.85 + 0.25 * sin(i * 1.7)), _comp)
			b.z += dt * 0.35 * sin(i * 2.3)
			_boia[i] = b
		var s := b.x
		var k := 0
		while k < CORRENTE.size() - 2 and s > CORRENTE[k].distance_to(CORRENTE[k + 1]):
			s -= CORRENTE[k].distance_to(CORRENTE[k + 1])
			k += 1
		var de: Vector2 = CORRENTE[k]
		var rumo := (CORRENTE[k + 1] as Vector2 - de).normalized()
		_folhas.set_instance_transform(i, _folhinha(de + rumo * s + rumo.orthogonal() * b.y, b.z, i))

func _coros() -> void:
	var malha := SphereMesh.new()
	malha.radius = 0.022
	malha.height = 0.044
	malha.radial_segments = 4
	malha.rings = 2
	malha.material = l._cor(Color(0.75, 1.0, 0.30), 7.0)
	var postos: Array[Vector2] = []
	for i in 900:
		var p := Vector2(_rng.randf_range(-42, 42), _rng.randf_range(-84, 78))
		if postos.size() < 34 and _do_caminho(p) > 1.0 and _do_caminho(p) < 20 and postos.all(func(q: Vector2) -> bool: return q.distance_to(p) > 11):
			postos.append(p)
	for i in postos.size():
		var q := CPUParticles3D.new()
		q.mesh = malha
		q.amount = 12
		q.lifetime = 3.0
		q.preprocess = 3.0
		q.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		q.emission_box_extents = Vector3(4.0, 0.7, 4.0)
		q.gravity = Vector3.ZERO
		q.direction = Vector3(1, 0.3, 0)
		q.spread = 180
		q.initial_velocity_min = 0.1
		q.initial_velocity_max = 0.5
		q.position = Vector3(postos[i].x, 1.3, postos[i].y)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		var s := Kit.fonte3d(self, 42, -7)
		s.position = Vector3(postos[i].x, 0.3, postos[i].y)
		s.pitch_scale = _rng.randf_range(0.82, 1.2)
		_coro.append([postos[i], s, q, _rng.randf_range(0.5, 5.0)])

## Os bichos pequenos sabem onde ele esta.
func _cantar(dt: float) -> void:
	for c: Array in _coro:
		var calado := espino.ativo and espino.distancia(Vector3(c[0].x, 0, c[0].y)) < 14.0
		c[2].visible = not calado
		c[3] -= dt * (0.0 if calado else 1.0)
		if calado and c[1].playing:
			c[1].stop()
		if c[3] < 0:
			c[3] = _rng.randf_range(1.6, 5.5)
			c[1].stream = Kit.som(["sapo1", "sapo2"][_rng.randi() % 2])
			c[1].play()

# ---------- estado ----------

## Um pouco a frente do jogador, para ele estar sempre no caminho.
func _ronda() -> Vector2:
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	return p + Vector2(0, -6)

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	eventos.erase("saida")
	davi.controle = true
	_bramou = false
	_perdido = 0.0
	aberta = s >= 3
	volante.ativo = s <= 2
	volante.progresso = 0.0
	_acertar_volante()
	escotilha.ativo = s >= 3
	escotilha.progresso = 0.0
	if aberta and not _rio.playing:
		_rio.play()
	elif not aberta:
		_rio.stop()
	_chamar_dono()

func _acertar_volante() -> void:
	var tem: bool = Missoes.tem("volante") or Missoes.passo[missao] >= 3
	_roda_v.visible = Missoes.passo[missao] >= 3
	solta.visible = not tem
	solta.ativo = not tem
	volante.texto = "Segure para abrir a comporta" if tem else "Olhar a comporta"
	volante.segurar = 3.6 if tem else 0.0

func levando() -> Array:
	return [tr("Volante da comporta")] if Missoes.tem("volante") and Missoes.passo[missao] < 3 else []

func _chamar_dono() -> void:
	espino.recolher()
	var c := _ronda()
	var melhor := Vector2(24, 44)
	for k in 16:
		var q := c + Vector2.from_angle(k * TAU / 16) * 30.0
		if fundura(q.x, q.y) > 2.5 and (melhor == Vector2(24, 44) or absf(q.x) < absf(melhor.x)):
			melhor = q
	espino.ativar(_em(melhor), davi.global_position)

func folha() -> Dictionary:
	return {"area": Rect2(-meia * 0.8, z_norte + 12, meia * 1.6, z_sul - z_norte - 18), "mato": 110, "agua": [CORRENTE], "marcas": [["Bombas", BOMBAS], ["Laboratório", ESCOTILHA]]}

func alvo(id: String) -> Vector2:
	if id == Marcas.MISSAO and Missoes.achada(id) and not Missoes.feita(id):
		return Marcas.ONDE
	if id != missao or Missoes.feita(id):
		return Vector2.INF
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	match Missoes.passo[id]:
		0: return _seguir(BAIXIOS[0], p, ILHAS[1][0])
		1: return _seguir(BAIXIOS[1], p, ILHAS[2][0])
		2: return VOLANTE if Missoes.tem("volante") else Vector2(solta.global_position.x, solta.global_position.z)
		3: return _seguir(BAIXIOS[2], p, ESCOTILHA) if p.x < -5 or Nivel.paz() or _perdido > 60 else Vector2.INF
		4: return ESCOTILHA if p.y < -59 else _seguir(BAIXIOS[2], p, ESCOTILHA)
	return Vector2.INF

## O proximo ponto do baixio mais a norte que o jogador.
func _seguir(linha: Array, p: Vector2, fim: Vector2) -> Vector2:
	for q: Vector2 in linha:
		if q.y < p.y - 2.5 and not Nivel.dicas():      # sem os pontos no chao, a bussola mostra curva por curva
			return q
	return fim

func guia(id: String) -> PackedVector2Array:
	var s: int = Missoes.passo[missao]
	var fim := alvo(id)
	if id != missao or fim == Vector2.INF or s == 2:
		return PackedVector2Array()
	return Mundo.trecho(Vector2(davi.global_position.x, davi.global_position.z), BAIXIOS[mini(s, 2)], fim)

func em_perigo() -> bool:
	return espino.ativo and espino.estado in [Predador.ALERTA, Predador.ATAQUE]

func _abrir() -> void:
	if volante.segurar <= 0:
		legenda.emit("Falta o volante. Sem ele, o eixo não gira.", 4.0)
		return
	if not Missoes.avancar(missao, 2):
		return
	volante.ativo = false
	aberta = true
	_roda_v.visible = true
	escotilha.ativo = true
	_rio.play()
	davi._tocar(Kit.som("corrente"), -2, 0.7)
	abrigar(Vector2(6.5, -19.0))
	legenda.emit("A comporta abriu. A água, enfim, corre. E as folhas vão com ela.", 5.0)
	Ruido.distrair(_em(Vector2(-3, -28)), 40, "agua")       # tanta agua mexendo traz o dono
	var esta := _cena
	await _esperar(6.0)
	if esta == _cena and is_inside_tree() and not davi.morto:
		_dizer("veio", "Ele veio ver a água. Espere os sapos voltarem a cantar daquele lado.", 5.5)

func _descer() -> void:
	if eventos.has("saida"):
		return
	eventos["saida"] = true
	for s in [3, 4]:
		Missoes.avancar(missao, s)
	Missoes.achar("submerso")
	escotilha.ativo = false
	davi.controle = false
	espino.recolher()
	davi._tocar(Kit.som("porta"), -2, 0.6)
	legenda.emit("Vinte e dois anos debaixo d'água. E a luz continua acesa.", 4.5)
	await _esperar(5.0)
	davi._tocar(Kit.som("pantano_lia"), 0, 1)
	legenda.emit("[gravação] — Dia um. Ela repetiu o meu nome. Ninguém ensinou.", 6.0)
	await _esperar(6.5)
	eventos["fim"] = true
	terminou.emit()

# ---------- quadro a quadro ----------

func _process(dt: float) -> void:
	_lago_mat.set_shader_parameter("agora", Time.get_ticks_msec() / 1000.0)
	if aberta:
		_levar(dt)
		_roda_v.rotation.y = lerp_angle(_roda_v.rotation.y, 2.4, dt)
	elif volante.progresso > 0:
		_roda_v.visible = true
		_roda_v.rotation.y = volante.progresso * 9.0

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	var q := Vector2(p.x, p.z)
	_cantar(dt)
	davi.agua = maxf(0.0, agua - p.y) if fundura(p.x, p.z) > 0 else 0.0
	if davi.morto or eventos.has("saida"):
		return
	if davi.agua > 0.2 and _molhado < 0.3 and davi.mov.impacto > 3.0:
		espino.susto(p)
		_dizer("caiu", "Cair na água chama ele na hora. Atravesse sem pular.", 4.5)
	_molhado = 0.0 if davi.agua < 0.05 else _molhado + dt       # o impacto chega um quadro depois de tocar o fundo
	if davi.agua > 0.05 and davi.mov.deu_passo:
		onda(p, 0.25 if davi.mov.agachado else 0.8)
	_pulso(dt, p)
	if _t > 6.0:
		_dizer("sapos", "Os sapos cantam e os vaga-lumes brilham. Onde ele passa, tudo cala e apaga.", 6.5)
	if _t > 6.0 and davi.agua > 0.3 and not em_perigo():
		_dizer("agua", "Na água, vá agachado. Nas pedras ele não sente você: pare e espere.", 6.0)
	match Missoes.passo[missao]:
		0:
			if q.distance_to(ILHAS[1][0]) < 7.0 and not em_perigo():
				Missoes.avancar(missao, 0)
				abrigar(Vector2(4, 24))
				_dizer("pedra", "Uma pedra jogada longe, na água, leva ele até lá.", 5.0)
		1:
			if q.distance_to(ILHAS[2][0]) < 7.5 and not em_perigo():
				Missoes.avancar(missao, 1)
				abrigar(Vector2(8.5, -14.5))
				legenda.emit("Água parada. Se ela correr, vai mostrar para onde vai.", 5.0)
		3:
			_perdido += dt
			if q.distance_to(ILHAS[3][0]) < 5.0:
				_dizer("norte", "Ossos roídos. Aqui as folhas não andam. Não é por aqui.", 5.0)
			elif q.distance_to(ILHAS[4][0]) < 5.0:
				_dizer("leste", "Um bote da Gênesis, com marca de lama fresca. Mas a água aqui está parada.", 5.5)
			elif _perdido > 60 and p.x > -5:
				_dizer("oeste", "As folhas secas vão para oeste.", 4.5)
			if TETO.has_point(q) and p.y > 0.2 and not em_perigo():
				Missoes.avancar(missao, 3)
				abrigar(Vector2(-12.5, -63.5))
				legenda.emit("Um telhado. O prédio inteiro está embaixo, e as janelas estão acesas.", 5.0)

func _pulso(dt: float, p: Vector3) -> void:
	_bate -= dt
	var d := espino.distancia(p)
	if espino.ativo and d < 22 and _bate < 0:
		var k := 1.0 - d / 22.0
		_bate = lerpf(1.35, 0.6, k)
		_coracao.volume_db = lerpf(-22, -5, k)
		_coracao.play()
