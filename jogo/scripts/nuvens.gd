class_name Nuvens
extends Passagem
## Missao 15. A encosta da montanha, em degraus: sobe-se na corda, e a nuvem passa de tempos em tempos.
## No claro o Quetzalcoatlus ve quem esta em pe; dentro da nuvem, nao. No alto, a torre.

const BASE := 2.0
const DEGRAUS := [15.0, -15.0, -53.0]                 # z dos tres paredoes
const CORDAS := [Vector2(3.0, 17.6), Vector2(-3.0, -12.4), Vector2(5.0, -50.4)]
const TORRE := Vector2(0, -86)
const NINHO := Vector2(8.6, -66)
const CLARO := [11.0, 14.0, 17.0, 20.0]               # segundos de ceu limpo, por dificuldade
const COBRE := [32.0, 27.0, 23.0, 20.0]               # e dentro da nuvem
const SOPROS := 2                                     # vezes que o apito de Anselmo funciona, por subida
const AVISO := 5.0                                    # o vento chega antes dela
const SOBE := 1.75                                    # m/s na corda
const PEDRAS := [Vector2(2.4, 7.6), Vector2(-4.6, 0.6), Vector2(3.6, -6.2), Vector2(-1.5, -22.4), Vector2(5.4, -28.0), Vector2(-5.0, -33.6), Vector2(2.6, -39.4), Vector2(-2.4, -45.4)]
const RONDA_PE: Array[Vector2] = [Vector2(-7.0, -40), Vector2(7.6, -44), Vector2(8.0, -33), Vector2(0.6, -30.6), Vector2(-7.4, -26.6), Vector2(-8.0, -38)]

var ave: Planador
var nuvem := 0.0
var fase := 0.0                                       # segundos dentro do ciclo; o claro vem primeiro
var gancho: Ponto
var caixa: Ponto
var chave: Ponto
var argolas: Array[Ponto] = []
var na_corda := -1
var u := 0.0                                          # metros ja subidos
var _r := FastNoiseLite.new()
var _fios: Array[Node3D] = []
var _bancos: Array[FogVolume] = []
var _bancos_mat: Array[ShaderMaterial] = []
var _tira := 0.0
var _vento: AudioStreamPlayer
var _zumbe: AudioStreamPlayer3D
var _lampada: OmniLight3D
var _no_gancho: Node3D
var _volta_ave := 0.0
var apito: Ponto                                      # de Anselmo, que Nilda deu: manda o bicho embora
var sopros := 0
var _volta_apito := 0.0
var _soprou := false
var _longe: Array[ShaderMaterial] = []                # serras e mar de nuvens: a nevoa da cena nao chega neles

## So aparece quando ele ja viu Davi.
func _soprar() -> void:
	if sopros <= 0 or not apito.ativo:
		return
	sopros -= 1
	apito.ativo = false
	davi._tocar(Kit.som("apito_osso"), 0, 1)
	ave.atencao = 0.0
	ave.partir()
	_volta_apito = 30.0
	legenda.emit("O apito de Anselmo. Ele vai embora por um tempo.", 4.0)

func _apito(dt: float) -> void:
	if sopros > 0 and not apito.ativo and (ave.modo in [Planador.MERGULHO, Planador.CACA] or ave.modo == Planador.RONDA and ave.atencao > 0.45):
		_dizer("apito", "Sopre o apito de Anselmo.", 3.0)
	apito.ativo = sopros > 0 and na_corda < 0 and (ave.modo in [Planador.MERGULHO, Planador.CACA] or ave.modo == Planador.RONDA and ave.atencao > 0.45)
	if _volta_apito > 0:
		_volta_apito -= dt
		if _volta_apito <= 0 and ave.modo == Planador.FORA and Missoes.passo[missao] != 3:
			_por_ave(Missoes.passo[missao])

## O paredao avanca e recua fora do lugar da corda.
func _quina(x: float, i: int) -> float:
	return smoothstep(2.6, 4.5, absf(x - CORDAS[i].x)) * maxf(0.0, 1.6 + _r.get_noise_2d(x * 7.0, i * 90.0) * 9.0)

func _alt(x: float, z: float) -> float:
	var h := BASE
	if z < DEGRAUS[0] + _quina(x, 0):
		h = 11.0 + (DEGRAUS[0] - z) / 30.0
	if z < DEGRAUS[1] + _quina(x, 1):
		h = 23.0 + (DEGRAUS[1] - z) / 38.0 * 3.0
	if z < DEGRAUS[2] + _quina(x, 2):
		h = 38.0 + (DEGRAUS[2] - z) / 33.0 * 2.5
	h += _r.get_noise_2d(x * 1.6, z * 1.6) * 0.35
	var oeste := -10.5 + _r.get_noise_2d(z * 2.2, 40) * 1.6
	if x < oeste:                                     # o abismo
		h -= pow(oeste - x, 1.35) * 3.0 + absf(_r.get_noise_2d(x * 5, z * 5)) * 7.0
	var leste := 11.0 + _r.get_noise_2d(z * 2.6, 90) * 1.8
	if x > leste:                                     # a montanha continua
		h += (x - leste) * (2.0 + _r.get_noise_2d(x * 3, z * 3) * 1.3) * (1.0 if z > DEGRAUS[2] else 0.35)
	if z < -98:
		h -= pow(-98.0 - z, 1.4) * 3.0
	return h

func piso(_p: Vector3) -> Array:
	return ["Pedra", 1.0]

func _ready() -> void:
	numero = 15
	missao = "nuvens"
	meia = 60.0
	z_sul = 46.0
	z_norte = -120.0
	seguro = Vector2(0, 38)
	_rng.seed = 15
	_r.seed = 6
	_r.frequency = 0.03
	_noite()
	_amb.fog_density = 0.0035
	_amb.volumetric_fog_length = 90
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/chao_vale.gdshader")
	m.set_shader_parameter("grama", load("res://texturas/mato.png"))
	m.set_shader_parameter("rocha", load("res://texturas/concreto.png"))
	m.set_shader_parameter("penhasco", 1.0)
	m.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	_malha_do_chao(m, func(x: float, z: float) -> Color: return Color(1.9, 1.9, 1.6, 0).lerp(Color(0.75, 0.95, 0.75, 0.6), smoothstep(0.0, 0.5, _r.get_noise_2d(x * 5, z * 5) + 0.12)))
	_longe = _montanhas([[420.0, 60.0, -10.0], [700.0, 130.0, -6.0], [1050.0, 240.0, 0.0]], Color(0.075, 0.185, 0.195), Color(0.022, 0.048, 0.056), 15)
	_mar()
	_montar_pecas()
	_paredes()
	_rochas()
	_abrigo_da_equipe()
	for i in 3:
		_via(i)
	_cume()
	_criar_davi(seguro, 0)
	Rugidos.criar(self, davi, ["rugido", "urro"], 50, 100)
	ave = _novo("quetzalcoatlus", Vector3.ZERO, 1.2, Planador.new())
	ave.nuvem = func() -> float: return nuvem
	ave.preparar(davi)
	apito = l._ponto(davi, Vector3(0, 1.0, 0), "Soprar o apito de Anselmo", 0.0, 3.0)
	apito.cede = true
	apito.usado.connect(_soprar)
	ave.desviar = desviar
	ave.sumir()
	predadores.append(ave)
	ave.avisou.connect(func() -> void: _dizer("viu", "Ele estala o bico quando vê alguém. Abaixe-se!", 4.0))
	ave.passou.connect(_passou)
	ave.pousou.connect(func() -> void: _dizer("pousou", "Ele desceu e está andando entre as pedras.\nAbaixado, você não parece uma presa.", 6.0))
	davi.ferido.connect(func() -> void:
		if na_corda >= 0:
			_cair())
	_vento = Kit.fonte(self, "vento_nuvem", -4)
	Kit.fonte(self, "vento_loop", -8).play()
	Pegavel.criar(self, "pedra", _em(Vector2(4.6, 28), 0.05))
	Pegavel.criar(self, "pedra", _em(Vector2(-4.0, -19), 0.05))
	Pegavel.criar(self, "pedra", _em(Vector2(8.2, -24), 0.05))
	Pegavel.criar(self, "curativo", _em(Vector2(8.6, -3.0), 0.05))
	Missoes.achar(missao)
	Missoes.seguida = missao
	repor()

# ---------- montagem ----------

func _mar() -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(2400, 2400)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/mar_nuvens.gdshader")
	m.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	m.set_shader_parameter("lua_dir", LUA)
	q.material = m
	_longe.append(m)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position.y = -11
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# a nuvem que atravessa a encosta: tres bancos que vem do abismo
	for i in 3:
		_bancos_mat.append(_volume_nevoa(Vector3(70, 60, 78), Vector3(-200, 28, 6 - i * 46), 0.0, 60.0, 60.0, Color(0.62, 0.84, 0.85)))
		_bancos.append(get_child(-1))

func _barra(centro: Vector3, tam: Vector3) -> void:
	_parede(centro, tam).collision_layer = 8          # segura so o jogador, nao a vista do animal

func _paredes() -> void:
	_barra(Vector3(-10.0, 30, -36), Vector3(1, 140, 170))
	_barra(Vector3(13.5, 30, -36), Vector3(1, 140, 170))
	_barra(Vector3(0, 20, 42.5), Vector3(40, 60, 1))
	_barra(Vector3(0, 50, -97), Vector3(40, 60, 1))
	for i in 3:                                       # ninguem cai de volta sem querer
		var z: float = DEGRAUS[i] - 1.9
		_barra(Vector3(1.7, _alt(0, z - 1) + 3, z), Vector3(24, 6, 0.3))

func _rochas() -> void:
	var corpo := StaticBody3D.new()
	add_child(corpo)
	for i in PEDRAS.size():
		var q: Vector2 = PEDRAS[i]
		var n := Kit.modelo("pedra2" if i % 3 != 1 else "pedra1")
		var e := 0.72 if i % 3 != 1 else 1.15
		n.scale = Vector3(e * 1.05, e * 1.1, e * 0.8)
		n.position = _em(q, -0.25)
		n.rotation.y = 0.5 * sin(i * 2.3)
		add_child(n)
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(2.5, 2.3, 1.7)
		f.shape = s
		f.position = _em(q, 1.0)
		f.rotation.y = n.rotation.y
		corpo.add_child(f)
		_obstaculo(q.x, q.y, 1.3)
	# lascas encostadas nos paredoes
	for i in 3:
		for k in 9:
			var x := -9.0 + k * 2.4 + _rng.randf_range(-0.6, 0.6)
			if absf(x - CORDAS[i].x) < 3.4:
				continue
			var z: float = DEGRAUS[i] + _quina(x, i) + 1.3
			var e := _rng.randf_range(0.55, 1.15)
			var n := Kit.modelo("pedra1" if k % 2 else "pedra2")
			n.scale = Vector3(e, e * _rng.randf_range(1.2, 2.2), e * 0.7)
			n.rotation = Vector3(-0.15, _rng.randf() * TAU, 0)
			n.position = _em(Vector2(x, z), -0.4)
			add_child(n)
			var f := CollisionShape3D.new()
			var s := SphereShape3D.new()
			s.radius = e * 1.2
			f.shape = s
			f.position = _em(Vector2(x, z), 0.4)
			corpo.add_child(f)
	var soltas := {"pedra1": [], "pedra2": []}
	for i in 420:
		var x := _rng.randf_range(-34, 34)
		var z := _rng.randf_range(-100, 44)
		if x > -10.6 and x < 11.5:
			continue
		soltas["pedra1" if i % 2 else "pedra2"].append(_tr(x, z, _rng.randf_range(0.4, 1.7), 0.6, 0.4))
	var miudas := []
	for i in 260:
		var x := _rng.randf_range(-9.5, 11)
		var z := _rng.randf_range(-94, 40)
		if DEGRAUS.any(func(d: float) -> bool: return absf(z - d) < 3.2):
			continue
		miudas.append(_tr(x, z, _rng.randf_range(0.03, 0.10), 0.02, 0.5))
	for a: String in soltas:
		_espalhar(a, soltas[a])
	_espalhar("pedra1", miudas, 40.0, false)
	var cap := []
	for i in 1500:
		var x := _rng.randf_range(-10, 11)
		var z := _rng.randf_range(-94, 42)
		if _r.get_noise_2d(x * 5, z * 5) < 0.05 or DEGRAUS.any(func(d: float) -> bool: return absf(z - d) < 3.0):
			continue
		cap.append(_tr(x, z, _rng.randf_range(0.18, 0.42)))
	_espalhar("capim", cap, 36.0, false, Color(1.0, 0.95, 0.7))

## Onde a equipe da torre guardava o material de subida.
func _abrigo_da_equipe() -> void:
	var lona := l._cor(Color(0.17, 0.15, 0.075), 0.0, 0.95)
	var ferro := Sala.velho("metal")
	var g := l._grupo(Vector2(-4.4, 27.0), 0.35)
	for s in [-1.0, 1.0]:
		l._bloco(g, Vector3(s * 0.86, 0.95, 0), Vector3(0.05, 2.35, 3.0), lona, true, Vector3(0, 0, s * 0.66))
	l._roda(g, Vector3(0, 0.9, 1.35), 0.03, 1.9, ferro)
	l._roda(g, Vector3(0, 0.9, -1.35), 0.03, 1.9, ferro)
	l._modelo(g, "Caixote", Vector3(2.3, 0, 0.9), Vector3(0, 0.3, 0), 0.8)
	l._modelo(g, "Barril", Vector3(-2.3, 0, -0.6))
	l._luz(g, Vector3(2.3, 1.35, 1.0), Color(1, 0.68, 0.34), 2.4, 8.0)
	l._bola(g, Vector3(2.0, 0.78, 0.8), 0.07, l._cor(Color(1, 0.7, 0.35), 3.0))
	l._placa(g, tr("EQUIPE DA TORRE"), Vector3(2.3, 0.45, 1.36), 0.0022, Color(0.75, 0.70, 0.55), Vector3(0, 0.3, 0))
	_no_gancho = Node3D.new()
	_no_gancho.position = Vector3(2.45, 0.74, 0.95)
	g.add_child(_no_gancho)
	_por_gancho(_no_gancho, ferro)
	for i in 4:                                       # a corda enrolada
		var t := TorusMesh.new()
		t.inner_radius = 0.13
		t.outer_radius = 0.17
		l._malha(_no_gancho, t, Vector3(-0.05, 0.02 + i * 0.03, -0.12), l._cor(Color(0.42, 0.34, 0.20), 0.0, 0.95))
	gancho = l._ponto(g, Vector3(2.35, 0.8, 0.95), "Pegar o gancho e a corda", 0.0, 2.6)
	gancho.usado.connect(_pegar_gancho)
	# postes da linha antiga, para dar a escala
	for q: Array in [[8.6, 33.0, 0.05], [8.8, 21.5, -0.09]]:
		var p := l._grupo(Vector2(q[0], q[1]))
		l._roda(p, Vector3(0, 2.6, 0), 0.10, 5.4, Sala.velho("madeira")).rotation.z = q[2]
		l._bloco(p, Vector3(0, 4.7, 0), Vector3(1.6, 0.10, 0.10), Sala.velho("madeira"), false, Vector3(0, 0, q[2]))

func _por_gancho(pai: Node3D, mat: Material) -> void:
	for i in 3:
		var a := TAU * i / 3
		l._bloco(pai, Vector3(cos(a) * 0.08, 0.04, sin(a) * 0.08), Vector3(0.16, 0.022, 0.022), mat, false, Vector3(0, -a, 0.35))
		l._bloco(pai, Vector3(cos(a) * 0.15, 0.10, sin(a) * 0.15), Vector3(0.02, 0.10, 0.02), mat, false, Vector3(0, -a, 0.3))
	l._roda(pai, Vector3(0, -0.02, 0), 0.02, 0.22, mat)

## Um paredao: a argola la em cima, com uma luz, e o lugar de lancar embaixo.
func _via(i: int) -> void:
	var q: Vector2 = CORDAS[i]
	var ferro := l._cor(Color(0.80, 0.52, 0.06), 0.25, 0.6)
	var topo := _topo(i)
	var g := Node3D.new()
	g.position = topo
	l.add_child(g)
	l._bloco(g, Vector3(-0.55, 0.45, 0), Vector3(0.07, 1.0, 0.07), ferro, false)
	l._bloco(g, Vector3(0.55, 0.45, 0), Vector3(0.07, 1.0, 0.07), ferro, false)
	l._bloco(g, Vector3(0, 0.92, 0), Vector3(1.2, 0.07, 0.07), ferro, false)
	l._bola(g, Vector3(0.55, 1.05, 0), 0.06, l._cor(Color(1, 0.72, 0.3), 5.0))
	l._luz(g, Vector3(0.55, 1.1, 0.6), Color(1, 0.72, 0.36), 2.6, 9.0)
	var f := l._grupo(q)
	l._placa(f, "▲", Vector3(0, 1.75, -1.18), 0.006, Color(1.0, 0.72, 0.12))
	l._bola(f, Vector3(1.5, 0.12, -0.6), 0.06, l._cor(Color(1, 0.72, 0.3), 4.0))
	l._luz(f, Vector3(1.5, 0.6, -0.2), Color(1, 0.72, 0.36), 1.3, 6.0)
	var p := l._ponto(f, Vector3(0, 1.3, -0.5), "Lançar o gancho", 1.1, 2.7)
	p.usado.connect(_lancar.bind(i))
	argolas.append(p)
	# a corda, do gancho ate o chao
	var c := Node3D.new()
	l.add_child(c)
	var mat := l._cor(Color(0.46, 0.38, 0.23), 0.0, 0.95)
	var a := topo + Vector3(0, 0.92, 0)
	for b: Vector3 in [_face(i, _alto(i) - 1.3) + Vector3(0, 0.35, 0.12), _face(i, 0.4) + Vector3(0, 0.0, 0.35)]:
		var fio := l._roda(c, (a + b) / 2, 0.018, a.distance_to(b), mat)
		fio.look_at_from_position((a + b) / 2, b, Vector3.RIGHT)
		fio.rotate_object_local(Vector3.RIGHT, PI / 2)
		a = b
	_fios.append(c)

func _topo(i: int) -> Vector3:
	return _em(Vector2(CORDAS[i].x, DEGRAUS[i] - 1.5))

## Quantos metros tem a subida.
func _alto(i: int) -> float:
	return altura(CORDAS[i].x, DEGRAUS[i] - 1.1) - altura(CORDAS[i].x, DEGRAUS[i] + 1.1) + 1.6

## A posicao de quem ja subiu m metros: a parede, e no fim um passo para dentro.
func _face(i: int, m: float) -> Vector3:
	var x: float = CORDAS[i].x
	var baixo := altura(x, DEGRAUS[i] + 1.1)
	var cima := altura(x, DEGRAUS[i] - 1.1)
	var h := cima - baixo
	if m >= h:
		var k := clampf((m - h) / 1.6, 0.0, 1.0)
		return _em(Vector2(x, lerpf(DEGRAUS[i] - 0.45, DEGRAUS[i] - 3.0, k)), 0.05) if k > 0.35 else Vector3(x, cima + 0.06, lerpf(DEGRAUS[i] - 0.45, DEGRAUS[i] - 3.0, k))
	return Vector3(x, baixo + m, DEGRAUS[i] + 1.0 - 2.0 * m / h + 0.55)

func _cume() -> void:
	var t := Kit.modelo("torre")
	t.position = _em(TORRE, -0.2)
	add_child(t)
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(1.8, 8, 1.8)
	f.shape = s
	f.position = _em(TORRE, 4)
	corpo.add_child(f)
	_lampada = OmniLight3D.new()
	_lampada.light_color = Color(1, 0.08, 0.04)
	_lampada.omni_range = 34
	_lampada.light_volumetric_fog_energy = 5
	_lampada.position = _em(TORRE, 28)
	add_child(_lampada)
	var metal := Sala.velho("metal")
	var g := l._grupo(TORRE + Vector2(0, 3.4))
	l._bloco(g, Vector3(0, -0.05, -1.6), Vector3(4.4, 0.4, 5.0), Sala.velho("concreto"))
	l._bloco(g, Vector3(0, 0.95, -1.6), Vector3(1.3, 1.7, 0.6), metal)
	l._bloco(g, Vector3(0, 1.0, -1.28), Vector3(1.1, 1.4, 0.03), Sala.velho("escuro"), false)
	for i in 6:
		l._bola(g, Vector3(-0.4 + i * 0.16, 1.45, -1.25), 0.022, l._cor(Color(0.2, 1, 0.35) if i != 3 else Color(1, 0.4, 0.1), 4.0))
	l._placa(g, "17", Vector3(0, 1.12, -1.255), 0.004, Color(1.0, 0.75, 0.3))
	l._placa(g, tr("REPETIDORA 3"), Vector3(0, 1.93, -1.28), 0.0035, Color(0.85, 0.82, 0.70))
	l._luz(g, Vector3(0, 1.7, -0.5), Color(1, 0.66, 0.32), 1.6, 6.0)
	caixa = l._ponto(g, Vector3(0, 1.2, -0.9), "Ouvir o registro da torre", 0.0, 3.0)
	caixa.usado.connect(_registro)
	chave = l._ponto(g, Vector3(0, 1.2, -0.9), "Desligar a repetidora", 2.0, 3.0)
	chave.usado.connect(_desligar)
	_zumbe = Kit.fonte3d(self, 26, -8)
	_zumbe.position = _em(TORRE, 1.5)
	_zumbe.stream = Kit.som("central_loop")
	_zumbe.play()
	# o ninho: e por isso que ele vigia a encosta
	var n := l._grupo(NINHO)
	var galho := Sala.velho("madeira")
	for i in 46:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(1.15, 1.6)
		var b := l._roda(n, Vector3(cos(a) * r, _rng.randf_range(0.05, 0.42), sin(a) * r), _rng.randf_range(0.02, 0.05), _rng.randf_range(0.9, 1.7), galho)
		b.rotation = Vector3(PI / 2 + _rng.randf_range(-0.25, 0.25), -a + _rng.randf_range(-0.4, 0.4), 0)
	var casca := l._cor(Color(0.62, 0.58, 0.47), 0.0, 0.6)
	for q: Vector2 in [Vector2(-0.35, 0.1), Vector2(0.3, 0.3), Vector2(0.1, -0.4)]:
		l._bola(n, Vector3(q.x, 0.28, q.y), 0.22, casca, 1.35).rotation = Vector3(0.4, q.x * 5, 0.5)
	_obstaculo(NINHO.x, NINHO.y, 1.6)

# ---------- a missao ----------

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	_soltar_corda()
	_t = 0.0
	fase = 0.0
	nuvem = 0.0
	_soprou = false
	_volta_ave = 0.0
	eventos.erase("saida")
	sopros = SOPROS if Missoes.feita("promessa") else 0
	_volta_apito = 0.0
	apito.ativo = false
	gancho.ativo = s == 0
	_no_gancho.visible = s == 0
	for i in 3:
		argolas[i].ativo = s == i + 1
		_fios[i].visible = s > i + 1
	caixa.ativo = s == 4
	chave.ativo = s == 5
	_por_ave(s, true)
	_tempo(0.0)

func _por_ave(s: int, do_zero := false) -> void:
	if do_zero:
		ave.sumir()
	ave.manso = s >= 4 or s <= 1
	match s:
		0, 1:
			ave.rondar(Vector2(-46, -10), 26, 30)
		2:
			ave.rondar(Vector2(-38, 0), 21, 25)
		3:
			ave.no_chao(Vector2(-7, -40), RONDA_PE)
		_:
			ave.rondar(Vector2(-34, -78), 25, 54)

func levando() -> Array:
	return [tr("Gancho e corda")] if Missoes.passo[missao] in [1, 2, 3] else []

func folha() -> Dictionary:
	return {"area": Rect2(-meia * 0.8, z_norte + 12, meia * 1.6, z_sul - z_norte - 18), "mato": 110, "marcas": [["Ninho", NINHO], ["Torre", TORRE]]}

func alvo(id: String) -> Vector2:
	if id != missao:
		return Vector2.INF
	var s: int = Missoes.passo[missao]
	if s == 0:
		return Vector2(gancho.global_position.x, gancho.global_position.z)
	return CORDAS[s - 1] if s <= 3 else TORRE + Vector2(0, 2)

func em_perigo() -> bool:
	return ave != null and ave.perigoso()

func _pegar_gancho() -> void:
	if not Missoes.avancar(missao, 0):
		return
	davi._tocar(Kit.som("corrente"), -10, 1.3)
	gancho.ativo = false
	_no_gancho.visible = false
	argolas[0].ativo = true
	legenda.emit("Gancho e corda. As argolas amarelas marcam a subida.", 5.0)

func _lancar(i: int) -> void:
	if na_corda >= 0:
		return
	if not _fios[i].visible:
		_fios[i].visible = true
		davi._tocar(Kit.som("gancho"), -4, 1)
	else:
		davi._tocar(Kit.som("corda"), -10, 1)
	na_corda = i
	u = 0.0
	ave.na_corda = true
	argolas[i].ativo = false
	davi.set_physics_process(false)
	davi.mov.vel = Vector2.ZERO
	davi.mov.agachado = false
	davi.baixo = false
	davi.cam.yaw = 0.0
	_dizer("corda", Idioma.t("Segure {W} para subir e {S} para descer."), 5.0)
	if i > 0 and nuvem < 0.5:
		_dizer("limpo", "Céu limpo: na corda não há como se esconder.", 4.0)

func _soltar_corda() -> void:
	na_corda = -1
	if ave:
		ave.na_corda = false
	if davi and not davi.morto:
		davi.set_physics_process(true)

func _escalar(dt: float) -> void:
	var i := na_corda
	davi._ferimentos(dt)                              # com a fisica dele parada, isto nao correria
	if na_corda < 0:
		return
	var quer := (Input.get_axis("tras", "frente") if davi.controle else 0.0)
	var v := SOBE * quer * (1.0 if quer > 0 else 2.0)
	var antes := u
	u = clampf(u + v * dt, 0.0, _alto(i))
	_tira += absf(u - antes)
	if _tira > 0.62:
		_tira = 0.0
		davi._tocar(Kit.som("corda") if _rng.randf() < 0.3 else Kit.som("passo%d" % _rng.randi_range(1, 4)), -15, _rng.randf_range(1.05, 1.25))
	davi.global_position = _face(i, u)
	davi.velocity = Vector3.ZERO
	if u >= _alto(i):
		_soltar_corda()
		_chegou(i)
	elif u <= 0.0 and quer < 0:
		var q: Vector2 = CORDAS[i]
		davi.global_position = _em(q, 0.05)
		_soltar_corda()
		argolas[i].ativo = true

## O golpe na corda: volta ao pe do paredao.
func _cair() -> void:
	var i := na_corda
	na_corda = -1
	ave.na_corda = false
	argolas[i].ativo = true
	davi.global_position = _em(CORDAS[i], minf(u, 2.4) + 0.1)
	davi.reset_physics_interpolation()
	davi.set_physics_process(true)
	davi._tocar(Kit.som("pisada"), -4, 1.2)

func _chegou(i: int) -> void:
	if not Missoes.avancar(missao, i + 1):
		return
	abrigar(Vector2(CORDAS[i].x, DEGRAUS[i] - 3.2))
	for k in 3:
		argolas[k].ativo = k == i + 1
	var esta := _cena
	match i:
		0:
			_por_ave(2)
			fase = 0.0
			legenda.emit("Ele vê tudo no céu limpo. Abaixe-se, ou fique atrás de uma pedra.", 5.5)
			await _esperar(6.0)
			if esta == _cena and is_inside_tree():
				legenda.emit("O vento traz a nuvem. Dentro dela, dá para andar.", 5.0)
		1:
			fase = _claro() - AVISO                    # chega com a proxima nuvem a caminho
			ave.pousar(RONDA_PE[0], RONDA_PE)
		2:
			if ave.modo in [Planador.ANDA, Planador.CACA]:
				ave.partir()
			ave.manso = true
			_volta_ave = 9.0
			caixa.ativo = true
			legenda.emit("Acima das nuvens não há mais barulho nenhum. Só a torre.", 5.0)

func _passou(acertou: bool) -> void:
	if not acertou:
		_dizer("passou", "Abaixado, ele passa por cima.", 3.5)

func _registro() -> void:
	if not Missoes.avancar(missao, 4):
		return
	caixa.ativo = false
	davi._tocar(Kit.som("torre_registro"), -2, 1)
	legenda.emit("[registro] — Repetidora três. Daqui não sai voz nenhuma.", 4.6)
	var esta := _cena
	await _esperar(4.8)
	if esta != _cena or not is_inside_tree():
		return
	legenda.emit("[registro] — Ela só repete o que chega na dezessete.", 4.5)
	await _esperar(4.0)
	if esta == _cena and is_inside_tree():
		chave.ativo = true

## Desligada, a torre cala. A voz nao.
func _desligar() -> void:
	if not Missoes.avancar(missao, 5):
		return
	chave.ativo = false
	eventos["saida"] = true
	davi._tocar(Kit.som("clique"), 0, 0.7)
	_zumbe.stop()
	_lampada.visible = false
	var esta := _cena
	await _esperar(1.2)
	legenda.emit("Silêncio.", 3.0)
	await _esperar(5.0)
	if esta != _cena or not is_inside_tree():
		return
	davi._tocar(Kit.som("radio_lia"), -14, 0.98)
	await _esperar(4.5)
	if esta != _cena or not is_inside_tree():
		return
	legenda.emit("DAVI — Eu desliguei a torre. E ela continua falando.", 4.5)
	await _esperar(5.0)
	if esta != _cena or not is_inside_tree():
		return
	legenda.emit("A torre só repetia. A voz vem de outro lugar.", 5.0)
	await _esperar(5.5)
	if esta != _cena or not is_inside_tree():
		return
	Missoes.avancar(missao, 6)
	Missoes.achar("antenas")
	eventos["fim"] = true
	terminou.emit()

func renascer() -> void:
	na_corda = -1
	super()

# ---------- a nuvem ----------

func _claro() -> float:
	return CLARO[Nivel.atual]

func _tempo(dt: float) -> void:
	var claro := _claro()
	var tudo: float = claro + COBRE[Nivel.atual]
	fase += dt
	if fase >= tudo:
		fase -= tudo
		_soprou = false
	if fase > claro - AVISO and not _soprou:
		_soprou = true
		_vento.play()
	var dentro := smoothstep(claro - 1.0, claro + 2.0, fase) * (1.0 - smoothstep(tudo - 3.5, tudo, fase))
	nuvem = dentro
	_amb.fog_density = lerpf(0.0035, 0.125, dentro * dentro)
	_amb.fog_light_color = Color(0.060, 0.125, 0.135).lerp(Color(0.150, 0.235, 0.245), dentro)
	_amb.fog_sky_affect = dentro
	var c := _amb.fog_light_color.srgb_to_linear()
	for m in _longe:
		m.set_shader_parameter("cobre", Vector4(c.r, c.g, c.b, dentro))
	_amb.volumetric_fog_density = lerpf(0.004, 0.022, dentro)
	# a frente da nuvem se ve chegando pelo abismo e indo embora pela encosta
	var x := lerpf(-125.0, 0.0, smoothstep(claro - AVISO - 1.0, claro + 1.5, fase)) + lerpf(0.0, 90.0, smoothstep(tudo - 3.5, tudo, fase))
	for k in 3:
		_bancos[k].position.x = x
		_bancos_mat[k].set_shader_parameter("densidade", 0.16 * smoothstep(claro - AVISO - 1.0, claro - 2.0, fase) * (1.0 - smoothstep(tudo - 1.0, tudo, fase)))

func _process(_dt: float) -> void:
	_lampada.light_energy = 6.0 if sin(_t * 2.2) > -0.2 else 0.4

func _physics_process(dt: float) -> void:
	_t += dt
	_tempo(dt)
	if davi.morto:
		return
	if na_corda >= 0:
		_escalar(dt)
	_apito(dt)
	var s: int = Missoes.passo[missao]
	if _volta_ave > 0:
		_volta_ave -= dt
		if _volta_ave <= 0:
			_por_ave(4)
	if s == 3 and ave.modo == Planador.FORA and not eventos.has("saida"):      # a pedrada o manda embora por um tempo
		_tregua_ave += dt
		if _tregua_ave > 24.0:
			_tregua_ave = 0.0
			var p := davi.global_position
			var longe := RONDA_PE[0] if absf(p.z - RONDA_PE[0].y) > absf(p.z - RONDA_PE[4].y) else RONDA_PE[4]
			ave.pousar(longe, RONDA_PE)
	if s == 0 and _t > 3.0:
		_dizer("sobe", "A torre fica lá em cima. Alguém já subiu por aqui.", 5.0)
	if s == 4 and not eventos.has("ninho") and Vector2(davi.global_position.x, davi.global_position.z).distance_to(NINHO) < 9.0:
		eventos["ninho"] = true
		ave.falar("matraca", 2)
		legenda.emit("Um ninho. Ele não estava caçando. Estava guardando.", 5.0)

var _tregua_ave := 0.0
