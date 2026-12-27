class_name Isca
extends Passagem
## Secundaria Enquanto Ela Come: um T. rex faminto fecha a Garganta, com duas pessoas presas do outro lado.
## Davi leva um animal ate a pedra: o Velho, manso e cego, que segue o sino; ou o Dilofossauro, que segue a carne e quem a carrega.
## Enquanto ela come da para passar. Quando a mastigacao para, ela levanta a cabeca: ninguem se mexe.

const MISSAO := "isca"
const CORDA := Aldeia.PLACA + Vector2(10.5, 3.5)     # na aldeia, por onde se desce
const INICIO := Vector2(4.6, 62)
const PEDRA := Vector2(-1.0, -27)                # onde ela vem buscar
const COMENDO := PEDRA + Vector2(5.2, -1.9)     # onde ela fica, com a cabeca em cima da presa
const CENTRO := Vector2(-5.6, -26)               # do salao
const FENDA := Vector2(-17.5, -20)               # tres pedras a oeste: da para se abaixar atras
const SAIDA_REX := Vector2(-4.4, -66)
const BOLSAO := Vector2(1.9, -104)
const VELHO_Q := Vector2(-23, 30)
const SINO := Vector2(-15, 41)
const DILO_Q := Vector2(26, 23)
const CARNE := Vector2(20.5, 27.5)
const LARGO := 5.6
const REGRA := "Ela ouve quem corre e vê quem se mexe.\nQuando a mastigação parar, fique parado."
const REGRA_DILO := "Ele segue a carne na sua mão.\nCorra quando ele correr, ou solte a carne para ele parar."
const FOLHAS := ["“Este é o Velho. Ficou cego no inverno. Não morde, não corre e não tem medo de gente.”", "“Ele segue o sino. Toque, ande, espere, toque de novo. Ele confia em quem toca.”\n— Abílio"]
enum {RONDA, VEM, COME, OLHA, CACA, CHEIA}

var velho: Vulto
var dilo: Vulto
var mae: Vulto
var rosa: Vulto
var abilio: Vulto
var na_mao := ""                                 # sino, carne
var modo := RONDA
var avisos := 0
var pegar_sino: Ponto
var cortar: Ponto
var acalmar: Ponto
var pendurar: Ponto
var falar_rosa: Ponto
var corda: Ponto
var morto: Vulto                                 # quem ela esta comendo
var _tm := 0.0
var _dura := 8.0
var _masca := 0.0
var _toque := Vector2.INF                        # de onde veio o ultimo toque do sino
var _t_toque := 0.0
var _calmo := false                              # o Velho aceitou entrar
var _carne := Vector2.INF                        # onde a carne caiu
var _t_dilo := 0.0
var _chia := 0.0
var _na_pedra := ""                              # quem ja esta no lugar
var _maos: Node3D
var _mao_sino: Node3D
var _mao_carne: Node3D
var _sino_pedra: Node3D
var _carne_chao: Node3D
var _sangue: Array[Decal] = []
var _trilha: Array[Vector2] = []
var _coracao: AudioStreamPlayer
var _bate := 0.0
var _tossiu := false
var _viu := 0.0                                  # quando ele viu o T. rex
var _r := FastNoiseLite.new()
var _pedregulho := StandardMaterial3D.new()      # a mesma rocha do paredao

func passo() -> int:
	return Missoes.passo[MISSAO]

static func eixo(z: float) -> float:
	return 6.0 * sin(z * 0.035)

## Quanto falta para o paredao; negativo dentro da garganta.
func _fora(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var d := maxf(absf(x - eixo(z)) - LARGO, maxf(z - 70.0, -112.0 - z))
	d = minf(d, ((q - Vector2(0, 32)) / Vector2(37, 27)).length() * 27.0 - 27.0)
	d = minf(d, q.distance_to(CENTRO) - 18.0)
	d = minf(d, q.distance_to(BOLSAO) - 11.0)
	return d + _r.get_noise_2d(x * 3.0, z * 3.0) * 2.2

func _alt(x: float, z: float) -> float:
	var d := _fora(x, z)
	return _r.get_noise_2d(x, z) * 0.7 + smoothstep(0.0, 8.0, d) * (22.0 + _r.get_noise_2d(x * 1.4, z * 1.4) * 12.0) + maxf(0.0, d - 8.0) * 0.25

## Os animais tambem nao entram no paredao.
func desviar(p: Vector3, raio: float) -> Vector3:
	p = super(p, raio)
	var d := _fora(p.x, p.z) + raio
	if d > 0:
		p.x = move_toward(p.x, eixo(p.z), d)
	return p

func piso(_p: Vector3) -> Array:
	return ["Terra", 1.0]

func _ready() -> void:
	numero = 28
	missao = MISSAO
	meia = 62.0
	z_sul = 88.0
	z_norte = -132.0
	seguro = INICIO
	_rng.seed = 77
	_r.seed = 21
	_r.frequency = 0.028
	_tempo()
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/chao_vale.gdshader")
	m.set_shader_parameter("grama", load("res://texturas/mato.png"))
	m.set_shader_parameter("rocha", load("res://texturas/concreto.png"))
	m.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	m.set_shader_parameter("penhasco", 1.0)
	_malha_do_chao(m, func(x: float, z: float) -> Color:
		var trilha := smoothstep(4.0, 1.4, absf(x - eixo(z)) + _r.get_noise_2d(x * 9, z * 9) * 2.0)
		var norte := smoothstep(6.0, -14.0, z)                    # la dentro nao cresce quase nada
		return Color(1.0, 1.05, 0.8, 1.0).lerp(Color(1.7, 1.45, 1.15, 0.0), maxf(trilha, norte * 0.8)))
	_montar_pecas()
	_lugar()
	_criar_davi(seguro, 0)
	_bichos()
	_gente()
	_plantas()
	_na_mao()
	_coracao = Kit.fonte(self, "coracao", -18)
	Kit.fonte(self, "vento_loop", -13).play()
	Kit.fonte(self, "gotas_loop", -24).play()
	Missoes.achar(MISSAO)
	Missoes.avancar(MISSAO, 0)
	Missoes.seguida = MISSAO
	repor()

## Fechar o jogo aqui devolve a aldeia, ao lado da corda.
func guardar() -> void:
	Mochila.guardar()

func _tempo() -> void:
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color(0.20, 0.235, 0.25)
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.52, 0.60, 0.66)
	_amb.ambient_light_energy = 0.75
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.fog_enabled = true
	_amb.fog_light_color = Color(0.20, 0.235, 0.25)
	_amb.fog_density = 0.021
	_amb.fog_sky_affect = 0.0
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_albedo = Color(0.80, 0.86, 0.90)
	_amb.volumetric_fog_density = 0.010
	_amb.volumetric_fog_length = 80
	_amb.ssao_radius = 1.6
	_amb.ssao_intensity = 2.6
	_amb.adjustment_enabled = true
	_amb.adjustment_saturation = 0.82
	_amb.adjustment_contrast = 1.10
	var w := WorldEnvironment.new()
	w.environment = _amb
	add_child(w)
	var ceu := DirectionalLight3D.new()
	ceu.light_color = Color(0.74, 0.82, 0.90)
	ceu.light_energy = 0.85
	ceu.shadow_enabled = true
	ceu.directional_shadow_max_distance = 80
	ceu.shadow_blur = 2.0
	ceu.look_at_from_position(Vector3(0.35, 0.9, -0.45) * 40, Vector3.ZERO)
	add_child(ceu)
	_volume_nevoa(Vector3(120, 14, 220), Vector3(0, 5, -22), 0.10, 3.0, -0.5, Color(0.72, 0.80, 0.84))

## Uma rocha de verdade, com colisao, que tambem desvia os animais.
func _rocha(q: Vector2, e: float, giro := 0.0, afunda := 0.3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Kit.malha("pedra1" if int(q.x * 3) % 2 else "pedra2")
	mi.position = _em(q, -afunda)
	mi.rotation.y = giro
	mi.scale = Vector3.ONE * e
	mi.material_override = _pedregulho
	add_child(mi)
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = Kit.casco("pedra1" if int(q.x * 3) % 2 else "pedra2")
	c.add_child(f)
	mi.add_child(c)
	_obstaculo(q.x, q.y, 0.8 * e)

func _lugar() -> void:
	_pedregulho.albedo_texture = load("res://texturas/concreto.png")
	_pedregulho.albedo_color = Color(0.62, 0.60, 0.58)
	_pedregulho.roughness = 1.0
	_pedregulho.uv1_triplanar = true
	_pedregulho.uv1_world_triplanar = true
	_pedregulho.uv1_scale = Vector3.ONE * 0.45
	var mad := Sala.velho("madeira")
	# a corda por onde ele desceu
	var g := l._grupo(INICIO + Vector2(0, 6.4))
	l._bloco(g, Vector3(0, 5.0, 0.4), Vector3(0.06, 10.0, 0.06), l._cor(Color(0.52, 0.42, 0.26), 0, 1.0), false)
	for k in 9:
		l._bola(g, Vector3(0, 0.6 + k * 0.8, 0.4), 0.075, l._cor(Color(0.46, 0.36, 0.22), 0, 1.0))
	corda = l._ponto(g, Vector3(0, 1.3, 0.2), "Segure para subir pela corda", 1.2, 2.4)
	corda.usado.connect(_subir)
	# a pedra: chata, escura de tantas vezes
	var p := l._grupo(PEDRA, 0.4)
	var laje := MeshInstance3D.new()
	laje.mesh = Kit.malha("pedra2")
	var cx := laje.mesh.get_aabb()
	laje.scale = Vector3(6.6, 1.0, 5.2) / cx.size
	laje.position = Vector3(0, -0.12, 0) - cx.get_center() * laje.scale
	laje.material_override = _pedregulho
	p.add_child(laje)
	for k in 7:
		Restos.sangue(p, Vector3(_rng.randf_range(-2, 2), 0.35, _rng.randf_range(-1.6, 1.6)), _rng.randf_range(1.6, 3.4), k * 1.3, 0.9)
	for k in 16:
		var a := _rng.randf() * TAU
		var o := l._bloco(p, Vector3(cos(a) * _rng.randf_range(2.8, 6.0), 0.10, sin(a) * _rng.randf_range(2.8, 6.0)), Vector3(0.07, 0.07, _rng.randf_range(0.4, 1.1)), Kit.material("osso"), false, Vector3(_rng.randf_range(-0.2, 0.2), a * 2.0, 0))
		o.position.y += altura(p.global_position.x + o.position.x, p.global_position.z + o.position.z) - p.global_position.y
	_carcaca_velha(Vector2(-19, -32), 0.9)
	_carcaca_velha(Vector2(7, -19), 1.0)
	_rocha(FENDA + Vector2(2.2, 1.6), 1.5, 0.3)
	_rocha(FENDA + Vector2(2.7, -0.9), 1.3, 1.2)
	_rocha(FENDA + Vector2(1.4, -2.9), 1.4, 2.2)
	for q: Array in [[Vector2(-10.5, -9), 1.3], [Vector2(6.5, -39), 1.2], [Vector2(-14, -37), 1.5], [Vector2(9, -14), 1.4], [Vector2(13, 47), 1.6], [Vector2(-9, 18), 1.3], [Vector2(12, 9), 1.5]]:
		_rocha(q[0], q[1], q[1] * 5)
	# o abrigo do Velho: um telheiro de aldeia
	var v := l._grupo(SINO, 0.5)
	l._bloco(v, Vector3(0, 1.0, 0), Vector3(0.16, 2.2, 0.16), mad)
	l._bloco(v, Vector3(0.28, 1.95, 0), Vector3(0.7, 0.08, 0.08), mad, false)
	l._bloco(v, Vector3(0, 1.35, 0.10), Vector3(0.36, 0.46, 0.02), l._cor(Color(0.82, 0.76, 0.62), 0.08, 0.95), false, Vector3(0, 0, 0.05))
	pegar_sino = l._ponto(v, Vector3(0.52, 1.55, 0.05), "Pegar o sino do Velho", 0.0, 2.3)
	_sino(l, pegar_sino, 1.0)
	pegar_sino.usado.connect(_pegou.bind("sino"))
	var t := l._grupo(VELHO_Q + Vector2(-4, -1), 0.9)
	for x: float in [-3.0, 3.0]:
		for z: float in [-2.2, 2.2]:
			l._bloco(t, Vector3(x, 1.9, z), Vector3(0.18, 4.0, 0.18), mad)
	for k in 8:
		l._bloco(t, Vector3(-3.3 + k * 0.94, 3.95 + 0.05 * (k % 2), 0), Vector3(0.86, 0.06, 5.4), mad, false, Vector3(0, 0, 0.05))
	# a toca do Dilofossauro, com o que ele arrastou para la
	_carcaca_velha(CARNE, 0.75, true)
	cortar = l._ponto(self, _em(CARNE, 0.8), "Segure para cortar um pedaço de carne", 1.4, 3.3)
	cortar.usado.connect(_pegou.bind("carne"))
	cortar.girou.connect(func() -> void: davi._tocar(Kit.som("mastiga"), -10, 0.75))
	# do outro lado, o bonde de carga tombado onde os dois se fecharam
	var b := l._grupo(BOLSAO + Vector2(2.5, -4.5), 0.25)
	var lata := Sala.velho("metal").duplicate() as ShaderMaterial
	lata.set_shader_parameter("cor", Color(0.44, 0.34, 0.22))
	for y: float in [0.1, 2.5]:
		l._bloco(b, Vector3(0, y, 0), Vector3(5.4, 0.12, 2.5), lata)
	l._bloco(b, Vector3(0, 1.3, -1.2), Vector3(5.4, 2.4, 0.1), lata)
	l._bloco(b, Vector3(-2.65, 1.3, 0), Vector3(0.1, 2.4, 2.4), lata)
	l._bloco(b, Vector3(2.65, 1.3, 0), Vector3(0.1, 2.4, 2.4), lata)
	l._luz(b, Vector3(0, 1.4, 0.2), Color(1.0, 0.66, 0.34), 1.3, 7.0)
	l._bloco(b, Vector3(-1.6, 0.34, -0.5), Vector3(0.16, 0.28, 0.16), l._cor(Color(1, 0.66, 0.32), 2.4), false)
	pendurar = l._ponto(p, Vector3(0, 1.1, 2.2), "Segure para pendurar o sino na pedra", 1.4, 3.2)
	l._bloco(p, Vector3(0, 0.8, 2.1), Vector3(0.12, 1.7, 0.12), mad, false, Vector3(0.08, 0, 0.06))
	pendurar.usado.connect(_pendurou)
	_sino_pedra = Node3D.new()
	_sino_pedra.position = Vector3(0, 1.45, 2.32)
	p.add_child(_sino_pedra)
	_sino(l, _sino_pedra, 1.0)
	_carne_chao = Node3D.new()
	add_child(_carne_chao)
	_naco(_carne_chao, 1.0)

func _carcaca_velha(q: Vector2, e: float, fresca := false) -> void:
	var g := l._grupo(q, 0.8 + q.x)
	var m := Kit.modelo("parasaurolophus")
	m.scale = Vector3.ONE * e
	m.rotation = Vector3(0, PI, 1.42)
	m.position.y = 0.72 * e
	g.add_child(m)
	var a: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	a.play("Morto")
	a.seek(0.1, true)
	a.pause()
	for k in 3:
		Restos.sangue(g, Vector3(k * 1.6 - 1.4, 0, 0.8 * (k % 2)), (4.2 - k) * e, k * 2.0)
	_obstaculo(q.x, q.y, 1.3 * e)
	if fresca:
		var som := Kit.fonte3d(g, 16, -8)
		som.stream = Kit.som("moscas_loop")
		som.play()

## O sino de madeira, com o badalo e a tira de couro.
static func _sino(l_: Lugares, pai: Node3D, e: float) -> void:
	var g := Node3D.new()
	g.scale = Vector3.ONE * e
	pai.add_child(g)
	l_._roda(g, Vector3(0, 0, 0), 0.115, 0.20, l_._cor(Color(0.17, 0.105, 0.06), 0.0, 0.95), 0.085)
	l_._roda(g, Vector3(0, -0.075, 0), 0.121, 0.025, l_._cor(Color(0.09, 0.055, 0.035), 0.0, 0.9))
	for k in 10:                                     # as aduelas de madeira
		var a := k * TAU / 10
		l_._bloco(g, Vector3(cos(a) * 0.102, 0, sin(a) * 0.102), Vector3(0.012, 0.19, 0.035), l_._cor(Color(0.24, 0.155, 0.09), 0, 0.95), false, Vector3(0, -a, 0.15))
	l_._bola(g, Vector3(0.01, -0.13, 0), 0.032, l_._cor(Color(0.18, 0.12, 0.08)))
	l_._bloco(g, Vector3(0, 0.17, 0), Vector3(0.05, 0.16, 0.02), l_._cor(Color(0.24, 0.12, 0.07), 0, 1.0), false)

func _naco(pai: Node3D, e: float) -> void:
	var g := Node3D.new()
	g.scale = Vector3.ONE * e
	pai.add_child(g)
	for q: Array in [[Vector3.ZERO, Vector3(0.36, 0.24, 0.26), 0.3], [Vector3(0.12, 0.02, 0.05), Vector3(0.24, 0.20, 0.22), 1.9]]:
		var m := MeshInstance3D.new()                # a forma irregular da pedra, com a cor da carne
		m.mesh = Kit.malha("pedra1")
		var t := m.mesh.get_aabb()
		m.scale = (q[1] as Vector3) / t.size
		m.position = (q[0] as Vector3) - t.get_center() * m.scale
		m.rotation.y = 0.0
		m.material_override = Kit.material("carne")
		g.add_child(m)
	l._bloco(g, Vector3(-0.20, 0.02, 0), Vector3(0.22, 0.035, 0.035), Kit.material("osso"), false, Vector3(0, 0, 0.12))
	l._bola(g, Vector3(-0.31, 0.01, 0), 0.032, Kit.material("osso"))

func _na_mao() -> void:
	_maos = Node3D.new()
	_maos.position = Vector3(0.30, -0.27, -0.62)
	davi.cam.add_child(_maos)
	_mao_sino = Node3D.new()
	_mao_carne = Node3D.new()
	_maos.add_child(_mao_sino)
	_maos.add_child(_mao_carne)
	_sino(l, _mao_sino, 0.6)
	_naco(_mao_carne, 0.6)

func _bichos() -> void:
	velho = _novo("parasaurolophus", _em(VELHO_Q), 1.06)
	velho.desviar = desviar
	velho.corpo = 0.8
	velho.forca = 0.4
	velho.remove_from_group("animais")
	for mi: MeshInstance3D in velho.find_children("*", "MeshInstance3D", true, false):       # a pele desbotada de um bicho muito velho
		for i in mi.mesh.get_surface_count():
			var o := mi.get_active_material(i)
			if o is ShaderMaterial and o.get_shader_parameter("cor") is Color:
				var n := o.duplicate() as ShaderMaterial
				var c: Color = o.get_shader_parameter("cor")
				n.set_shader_parameter("cor", c.lerp(Color(0.62, 0.60, 0.55), 0.6))
				mi.set_surface_override_material(i, n)
	acalmar = l._ponto(velho, Vector3(0, 1.4, -1.6), "Segure para acalmar o Velho", 1.6, 3.4)
	acalmar.usado.connect(_acalmou)
	dilo = _novo("dilophosaurus", _em(DILO_Q), 1.0)
	dilo.desviar = desviar
	dilo.corpo = 0.4
	dilo.remove_from_group("animais")
	mae = _novo("trex", _em(SAIDA_REX), 1.0)
	mae.giro = 1.7
	mae.remove_from_group("animais")

func _gente() -> void:
	rosa = _novo("nilda", _em(BOLSAO + Vector2(1.2, -1.6)), 0.96)
	abilio = _novo("tome", _em(BOLSAO + Vector2(3.4, -2.2)), 0.97)
	var troca := {"nilda_lenco": Color(0.42, 0.12, 0.10), "nilda_manto": Color(0.24, 0.28, 0.20), "tome_roupa": Color(0.20, 0.24, 0.32), "tome_barba": Color(0.58, 0.56, 0.52)}
	for v: Vulto in [rosa, abilio]:
		v.remove_from_group("animais")
		v.giro = 5.0
		for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var n := mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
				if troca.has(n):
					mi.set_surface_override_material(i, l._cor(troca[n], 0.0, 0.95))
	falar_rosa = l._ponto(rosa, Vector3(0, 1.2, 0), "Falar com a mulher", 0.0, 3.2)
	falar_rosa.usado.connect(_achou_gente)

func _plantas() -> void:
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var arv := {"arvore1": [], "arvore2": [], "arvore3": []}
	for i in 420:
		var q := Vector2(_rng.randf_range(-58, 58), _rng.randf_range(-126, 84))
		var d := _fora(q.x, q.y)
		var e := _rng.randf_range(0.7, 1.2)
		var tipo: String = ["arvore1", "arvore2", "arvore3"][_rng.randi() % 3]
		if d > 9.0 or d < -4.0 and q.y > 14 and i % 5 == 0 and absf(q.x) > 8 and q.distance_to(VELHO_Q) > 9 and q.distance_to(DILO_Q) > 8 and q.distance_to(CARNE) > 7 and q.distance_to(SINO) > 6:
			arv[tipo].append(_tr(q.x, q.y, e, 0.2, 0.06))
			if d < 0:
				_tronco_fisico(corpo, q.x, q.y, e)
	for a: String in arv:
		_espalhar(a, arv[a], 0.0, true, Color(0.95, 1.0, 0.9))
	var cap := []
	var sam := []
	for i in 9000:
		var q := Vector2(_rng.randf_range(-40, 40), _rng.randf_range(0, 66))
		if _fora(q.x, q.y) > 0.5 or absf(q.x - eixo(q.y)) < 2.4 or q.distance_to(CARNE) < 4 or _r.get_noise_2d(q.x * 4, q.y * 4) < -0.15 or _rng.randf() > smoothstep(-2.0, 18.0, q.y):
			continue
		(sam if i % 11 == 0 else cap).append(_tr(q.x, q.y, _rng.randf_range(0.6, 1.2), 0.03, 0.1))
	_espalhar("capim", cap, 42.0, false, Color(1.0, 1.1, 0.8))
	_espalhar("samambaia", sam, 60.0, false, Color(0.95, 1.1, 0.8))
	var pe := []
	for i in 260:
		var q := Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-114, 66))
		var d := _fora(q.x, q.y)
		if d > -2.4 and d < 2.0:                         # cascalho no pe do paredao
			pe.append(_tr(q.x, q.y, _rng.randf_range(0.25, 0.8), 0.1, 0.4))
	_espalhar("pedra1", pe, 0.0, true, Color(0.9, 0.95, 1.0))

# ---------- estado ----------

func repor() -> void:
	super()
	if passo() == 3:                                 # quem morreu com a isca na pedra nao a leva de novo
		Missoes.passo[MISSAO] = 4
	var s := passo()
	_soltar("")
	avisos = 0
	for k in ["matou", "visto", "rosna"]:
		eventos.erase(k)
	_toque = Vector2.INF
	_calmo = false
	_carne = Vector2.INF
	_carne_chao.visible = false
	_na_pedra = ""
	_tossiu = false
	_trilha.clear()
	morto = null
	for v: Vulto in [velho, dilo, mae, rosa, abilio]:
		v._acao += 1
		v.ocupado = false
		v.passo = ""
		v.rotation = Vector3.ZERO
		v.anim.play("Parado", 0.0)
		v.parar()
	velho.colocar(_em(VELHO_Q), _em(SINO))
	dilo.colocar(_em(DILO_Q), _em(CARNE))
	rosa.colocar(_em(BOLSAO + Vector2(1.2, -1.6)), _em(BOLSAO + Vector2(-2, 10)))
	abilio.colocar(_em(BOLSAO + Vector2(3.4, -2.2)), _em(BOLSAO + Vector2(-2, 10)))
	velho.visible = Missoes.isca != "velho" or s < 3
	dilo.visible = Missoes.isca != "dilo" or s < 3
	velho.solido(velho.visible)
	mae.visible = s < 7
	_sino_pedra.visible = s >= 3 and Missoes.isca == "velho"
	if s < 3:
		Missoes.isca = ""
		mae.colocar(_em(SAIDA_REX), _em(CENTRO))
		_mudar(RONDA)
	elif s < 6:
		if s == 5:
			seguro = BOLSAO + Vector2(-1.0, 4.0)
		morto = velho if Missoes.isca == "velho" else dilo
		morto.visible = true
		_deitar(morto)
		mae.colocar(_em(COMENDO), _em(PEDRA))
		_mudar(COME)
	else:
		mae.colocar(_em(COMENDO), _em(PEDRA))
		_mudar(CHEIA)
		if s == 6:
			rosa.colocar(_em(INICIO + Vector2(-2.4, 1)), _em(INICIO))
			abilio.colocar(_em(INICIO + Vector2(-3.4, 3)), _em(INICIO))
	if s == 5:
		davi.global_position = _em(seguro, 0.05)
		davi.reset_physics_interpolation()
	acertar()

func acertar() -> void:
	var s := passo()
	pegar_sino.ativo = s < 3 and na_mao != "sino"
	pegar_sino.visible = pegar_sino.ativo
	cortar.ativo = s < 3 and na_mao != "carne"
	acalmar.ativo = false
	pendurar.ativo = s == 2 and na_mao == "sino" and _calmo
	falar_rosa.ativo = s == 4
	corda.ativo = s in [1, 2, 6]
	corda.texto = "Segure para subir pela corda"

func _mudar(m: int) -> void:
	modo = m
	_tm = 0.0

func _deitar(v: Vulto) -> void:
	v._acao += 1
	v.ocupado = true
	v.parar()
	v.solido(false)
	v.colocar(_em(PEDRA, 0.0), _em(PEDRA + Vector2(-3, 5)))
	v.rotation.z = 1.42                              # de lado, com as pernas para o lado de quem passa
	v.global_position.y += (0.95 if v == velho else 0.55) + 0.25
	v.anim.speed_scale = 1.0
	v.anim.play("Morto", 0.0)
	v.anim.seek(0.1, true)
	v.anim.pause()
	v.reset_physics_interpolation()
	if _sangue.is_empty():
		for k in 5:
			_sangue.append(Restos.sangue(self, _em(PEDRA + Vector2.from_angle(k * 1.4) * (0.6 + 0.5 * k), 0.3), 4.6 - 0.5 * k, k * 2.1))

func em_perigo() -> bool:
	return modo in [CACA, VEM] or na_mao == "carne" and dilo.distancia(davi.global_position) < 25

func levando() -> Array:
	return [tr("Sino do Velho: o clique toca")] if na_mao == "sino" else [tr("Carne: o clique solta")] if na_mao == "carne" else []

func alvo(id: String) -> Vector2:
	if id != MISSAO or passo() < 0:
		return Vector2.INF
	match passo():
		1: return Vector2(eixo(6), 6)
		2: return PEDRA if na_mao != "" else SINO
		3: return FENDA
		4: return BOLSAO
		5, 6: return INICIO
	return Vector2.INF

func guia(id: String) -> PackedVector2Array:
	var a := alvo(id)
	var r := PackedVector2Array()
	if a == Vector2.INF or passo() in [2, 3]:
		return r
	var z := davi.global_position.z
	var d := signf(a.y - z)
	z += d * 5.0
	while (a.y - z) * d > 4.0:
		r.append(Vector2(eixo(z) - 7.5 * smoothstep(-8, -20, z) * smoothstep(-46, -34, z), z))       # no salao, pelo lado de la
		z += d * 5.0
	r.append(a)
	return r

func folha() -> Dictionary:
	var via := []
	for k in 36:
		via.append(Vector2(eixo(64 - k * 5), 64 - k * 5))
	return {"area": Rect2(-48, -118, 96, 188), "mato": 40, "vias": [via], "marcas": [["Velho", VELHO_Q], ["Toca", DILO_Q], ["Pedra", PEDRA], ["Bonde tombado", BOLSAO]], "saidas": [["Aldeia do Rio", INICIO]]}

# ---------- o que ele leva ----------

func _soltar(q: String) -> void:
	na_mao = q
	_mao_sino.visible = q == "sino"
	_mao_carne.visible = q == "carne"
	if davi.ferramentas:
		davi.ferramentas.ocupadas = q != ""

func _pegou(q: String) -> void:
	if q == "carne":
		cortar.progresso = 0.0
	_soltar(q)
	_carne = Vector2.INF
	_carne_chao.visible = false
	davi._tocar(Kit.som("sino_pau" if q == "sino" else "mastiga"), -6, 1.0)
	if q == "sino":
		if not _dica.has("folha"):
			_dica["folha"] = true
			if not ler("Pregado no telheiro", FOLHAS):
				legenda.emit("O Velho é cego. Ele segue o sino.", 4.0)
		_dizer("sino", "Clique para tocar o sino. O Velho anda até onde você tocou.", 5.5)
	else:
		_t_dilo = 0.0
		_chia = 2.6
		dilo.agir("Alerta", "chiado", 6)
		dilo.rotation.y = atan2(-(davi.global_position.x - dilo.global_position.x), -(davi.global_position.z - dilo.global_position.z))
		legenda.emit("Ele sentiu a carne. Leve até a pedra manchada, sem deixar ele encostar.", 5.0)
	acertar()

func _usar_mao() -> void:
	if na_mao == "sino":
		if _t_toque > 0:
			return
		_t_toque = 0.8
		davi._tocar(Kit.som("sino_pau"), -2, randf_range(0.96, 1.04))
		var t := create_tween()
		for a: float in [0.5, -0.4, 0.25, 0.0]:
			t.tween_property(_mao_sino, "rotation:z", a, 0.12)
		var p := Vector2(davi.global_position.x, davi.global_position.z)
		if velho.distancia(davi.global_position) < 36:
			_toque = p
		else:
			_dizer("longe", "Ele está longe demais para ouvir.", 3.0)
	elif na_mao == "carne":
		var f := davi.global_position + Basis(Vector3.UP, davi.cam.yaw) * Vector3(0, 0, -1.6)
		_carne = Vector2(f.x, f.z)
		_soltar("")
		_carne_chao.visible = true
		_carne_chao.global_position = _em(_carne, 0.12)
		davi._tocar(Kit.som("agua2"), -8, 0.7)
		_t_dilo = 0.0
		acertar()

func _acalmou() -> void:
	acalmar.progresso = 0.0
	_calmo = true
	velho.falar("velho_canto", 0)
	legenda.emit("Ele encosta a cabeça no seu ombro. Confia em você.", 4.5)
	acertar()

func _pendurou() -> void:
	pendurar.progresso = 0.0
	_soltar("")
	_sino_pedra.visible = true
	_toque = PEDRA
	_na_pedra = "velho"
	davi._tocar(Kit.som("sino_pau"), 0, 1.0)
	legenda.emit("O sino balança com o vento. Ele vem. Saia daí.", 4.5)
	acertar()

## A isca esta na pedra: o chao comeca a tremer.
func _chegou(quem: String) -> void:
	if not Missoes.avancar(MISSAO, 2):
		return
	Missoes.isca = quem
	Missoes.salvar()
	seguro = Vector2(eixo(4), 4)
	morto = velho if quem == "velho" else dilo
	morto.parar()
	_mudar(VEM)
	mae.falar("rugido", 12)
	mae.ir(_em(COMENDO), 6.4)
	legenda.emit("Ela sentiu o cheiro. Saia da frente e se abaixe atrás das pedras.", 5.0)
	acertar()

func _matou() -> void:
	mae.colocar(mae.global_position, morto.global_position)
	mae.agir("Golpe", "rugido_curto", 8)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.9)
	var esta := _cena
	var v := morto
	if v == velho:
		v.falar("velho_canto", 4)
	else:
		v.falar("grito", 2)
	await _esperar(0.55)
	if esta != _cena or not is_inside_tree():
		return
	v.falar("osso_quebra", 10)
	if v == velho:
		davi._tocar(Kit.som("sino_pau"), 0, 0.7)
	_deitar(v)
	await _esperar(1.8)
	if esta != _cena or not is_inside_tree():
		return
	Missoes.avancar(MISSAO, 3)
	mae.colocar(mae.global_position, morto.global_position)
	_mudar(COME)
	_dura = 9.0
	legenda.emit("O sino caiu com ele. Agora ela só olha para a comida." if v == velho else "Foi rápido. Agora ela só olha para a comida.", 5.0)
	acertar()

# ---------- cada quadro ----------

func _physics_process(dt: float) -> void:
	_t += dt
	_tm += dt
	_t_toque -= dt
	var p := davi.global_position
	var q := Vector2(p.x, p.z)
	if davi.morto:
		_soltar("")
		return
	if davi.ferramentas and na_mao != "" and davi.controle and Input.is_action_just_pressed("usar"):
		_usar_mao()
	var s := passo()
	if s == 1 and p.z < 12:
		Missoes.avancar(MISSAO, 1)
		_viu = _t
		mae.agir("Rugir", "rugido", 12)
		legenda.emit("Um T. rex. Magro, com fome, no meio da única passagem.", 5.0)
		acertar()
	if s < 3:
		if s == 2 and _t > _viu + 6.5:
			_dizer("escolha", "Um animal na pedra tira ela do caminho. O Velho está a oeste, o Dilofossauro a leste.", 6.5)
		_levar_velho(dt, q)
		_levar_dilo(dt, p)
	if s == 5 or s == 6:
		_seguir(dt, q)
	if s == 5:
		_na_volta(q)
	_rex(dt, p, q)

func _levar_velho(dt: float, q: Vector2) -> void:
	if velho.ocupado or not velho.visible or _na_pedra == "dilo":
		return
	var v := Vector2(velho.global_position.x, velho.global_position.z)
	if _na_pedra == "velho":
		if v.distance_to(PEDRA) < 3.4:
			_chegou("velho")
		elif velho.destino == Vector3.INF:
			velho.ir(_em(PEDRA), 1.7)
		return
	# na boca da garganta ele sente o cheiro dela
	var medo := v.y < 3.0 and not _calmo
	acalmar.ativo = medo and na_mao == "sino"
	if medo:
		if velho.destino != Vector3.INF:
			velho.parar()
			velho.falar("velho_canto", 2)
		_dizer("medo", "Ele sentiu o cheiro dela e parou. Chegue perto e acalme o Velho.", 5.0)
		return
	if _toque == Vector2.INF:
		if velho.destino == Vector3.INF and _rng.randf() < dt * 0.10:
			velho.agir("Baixar", "mastiga", -8)
		return
	if v.distance_to(_toque) < 2.6:
		_toque = Vector2.INF
		velho.parar()
		return
	velho.ir(_em(_toque), 2.0)

## Ele vem mais rapido do que se anda e mais devagar do que se corre, e para de tempos em tempos para chiar.
func _levar_dilo(dt: float, p: Vector3) -> void:
	if dilo.ocupado or _na_pedra == "velho":
		return
	var d := dilo.distancia(p)
	if _carne != Vector2.INF:                        # a carne no chao vale mais do que ele
		var c := _em(_carne)
		if dilo.distancia(c) > 2.6:
			dilo.ir(c, 4.2)
			return
		dilo.parar()
		if _carne.distance_to(PEDRA) < 6.5:
			_na_pedra = "dilo"
			_carne_chao.visible = false
			dilo.agir("Baixar", "mastiga", 4)
			_chegou("dilo")
			return
		if _t_dilo <= 0:                             # come o pedaco inteiro, uma vez
			_t_dilo = 1.0
			dilo.agir("Baixar", "mastiga", 2)
			return
		_carne = Vector2.INF
		_carne_chao.visible = false
		_dizer("de_novo", "Ele comeu tudo. Corte outro pedaço na toca dele.", 4.0)
		return
	if na_mao != "carne":
		if dilo.distancia(_em(DILO_Q)) > 3:
			dilo.ir(_em(DILO_Q), 2.2)
		return
	_chia -= dt
	_t_dilo -= dt
	if _t_dilo > 0:                                  # acabou de morder
		return
	if davi.lanterna() and d < 13 and davi.encara(dilo.global_position + Vector3.UP):
		dilo.ir(dilo.global_position + (dilo.global_position - p).normalized() * 6.0, 4.0)
		return
	if d > 27:
		dilo.parar()
		_dizer("perdeu", "Ele ficou para trás. Volte um pouco com a carne.", 4.0)
		return
	if _chia < 0:
		_chia = _rng.randf_range(4.5, 6.5)
		dilo.agir("Rugir", "chiado", 4)
		return
	if d < 1.9:
		dilo.agir("Golpe", "garra1", 4)
		davi.ferir(Nivel.dano(1), dilo.global_position, REGRA_DILO)
		_t_dilo = 2.6
		return
	dilo.ir(p, 3.9 * Nivel.rapidez())

func _visto(p: Vector3) -> bool:
	var d := mae.distancia(p)
	if d < 5.0:
		return true
	return d < 30.0 and davi.mov.velocidade() > 0.4 or d < 22.0 and davi.lanterna()

func _rex(dt: float, p: Vector3, q: Vector2) -> void:
	var d := mae.distancia(p)
	_bate -= dt
	if modo in [OLHA, CACA, VEM] and d < 30 and _bate < 0:
		_bate = 0.55 if modo == CACA else 0.9
		_coracao.volume_db = lerpf(-6, -18, d / 30.0)
		_coracao.play()
	match modo:
		RONDA:
			if not mae.ocupado and mae.destino == Vector3.INF and _tm > 3.0:
				_tm = 0.0
				var z := _rng.randf_range(-76, -50)
				mae.ir(_em(Vector2(eixo(z), z)), 2.4)
			if q.y < -30 and passo() < 3:
				if not eventos.has("rosna"):
					eventos["rosna"] = true
					mae.agir("Rugir", "rugido", 12)
					legenda.emit("Volte. Ela não vai deixar ninguém passar.", 3.5)
				elif q.y < -38 and not Nivel.paz():
					_mudar(CACA)
			elif q.y > -20:
				eventos.erase("rosna")
		VEM:
			if not morto.ocupado and morto.distancia(_em(PEDRA)) > 1.4 and not eventos.has("matou"):      # vai ate o meio da pedra farejando
				morto.ir(_em(PEDRA), 1.8)
			if mae.destino == Vector3.INF and not mae.ocupado and _tm > 1.0 and mae.distancia(_em(PEDRA)) < 7 and not eventos.has("matou"):
				eventos["matou"] = true
				if q.distance_to(PEDRA) < 7.0 and not (davi.mov.agachado and q.distance_to(FENDA) < 3.0) and not Nivel.paz():
					davi.ferir(Nivel.dano(2), mae.global_position, "Quem fica ao lado da isca vira isca.\nSaia de perto da pedra.")
				_matou()
			elif _tm > 14.0 and not eventos.has("matou"):            # nada a segura longe da comida
				mae.colocar(_em(COMENDO), _em(PEDRA))
		COME:
			_inclinar(-0.50 + 0.07 * sin(_t * 4.0), dt * 1.4)      # puxa e rasga
			_masca -= dt
			if _masca < 0:
				_masca = _rng.randf_range(0.9, 1.4)
				mae.falar("osso_quebra" if _rng.randf() < 0.22 else "mastiga", 5)
			if passo() == 4 and _tm > 2.5:
				_dizer("come", "Passe enquanto ela mastiga. Se a mastigação parar, pare também.", 6.0)
			var correu := davi.mov.correndo_de_fato() and d < 26
			if _tm > _dura or correu and _tm > 0.8 or davi.lanterna() and d < 16:
				_olhar()
		OLHA:
			_inclinar(0.0, dt * 1.8)
			if _tm > 1.0:
				mae.rotation.y = rotate_toward(mae.rotation.y, atan2(-(p.x - mae.global_position.x), -(p.z - mae.global_position.z)), dt * 0.5)
			if _tm > 1.05 and _visto(p) and not eventos.has("visto"):
				eventos["visto"] = true
				avisos += 1
				_tm = 1.1
				if avisos < 2 or Nivel.paz():
					mae.falar("rugido_curto", 8)
					davi.cam.tremor = maxf(davi.cam.tremor, 0.6)
					legenda.emit("Ela viu alguma coisa se mexer. Na próxima, ela vem.", 4.0)
				else:
					mae.agir("Rugir", "rugido", 12)
					_mudar(CACA)
				return
			if _tm > 1.05 + 3.2 * Nivel.sente():
				eventos.erase("visto")
				mae.colocar(mae.global_position, morto.global_position)
				_mudar(COME)
				_dura = _rng.randf_range(7.5, 11.0)
		CACA:
			_inclinar(0.0, dt * 3.0)
			if mae.ocupado:
				return
			if q.distance_to(PEDRA) > 44 or q.y > 8:           # nao larga a comida
				_voltar()
				return
			if d < 4.2:
				mae.agir("Golpe", "rugido_curto", 8)
				davi.ferir(Nivel.dano(Davi.VIDAS), mae.global_position, REGRA if passo() > 2 else "A Garganta é dela.\nSó com comida na pedra ela sai do caminho.")
				_mudar(CACA)
				return
			mae.ir(p, 7.6 * Nivel.rapidez())

func _voltar() -> void:
	avisos = 0
	eventos.erase("visto")
	if passo() < 3:
		mae.ir(_em(SAIDA_REX), 4.0)
		_mudar(RONDA)
		return
	var casa := COMENDO
	if mae.distancia(_em(casa)) > 1.5:
		mae.ir(_em(casa), 5.0)
		return
	mae.colocar(_em(casa), _em(PEDRA))
	_mudar(COME)

func _inclinar(k: float, passo_: float) -> void:
	mae.rotation.x = move_toward(mae.rotation.x, k, passo_)

func _olhar() -> void:
	_mudar(OLHA)
	mae.falar("bufo", 6)
	if passo() == 5:
		if not _dica.has("para"):
			davi._tocar(Kit.som("isca_para"), -10, 1.0)
		_dizer("para", "ROSA — Parou. Ninguém se mexe.", 2.6)

# ---------- os dois ----------

func _achou_gente() -> void:
	if not Missoes.avancar(MISSAO, 4):
		return
	avisos = 0
	seguro = BOLSAO + Vector2(-1.0, 4.0)
	guardar()
	acertar()
	var esta := _cena
	rosa.falar("isca_baixo", 2)
	legenda.emit("ROSA — Fala baixo. Ela não sai dali faz três dias.", 3.6)
	await _esperar(3.9)
	if esta != _cena or not is_inside_tree():
		return
	abilio.falar("isca_fome", 2)
	legenda.emit("ABÍLIO — Três dias sem comer. Ela, e nós.", 3.4)
	await _esperar(3.7)
	if esta == _cena and is_inside_tree():
		_dizer("volta", "Eles vão atrás de você e param quando ela levanta a cabeça.", 5.0)

## Andam pelo mesmo caminho dele, um atras do outro.
func _seguir(_dt: float, q: Vector2) -> void:
	if _trilha.is_empty() or _trilha.back().distance_to(q) > 0.8:
		_trilha.append(q)
		if _trilha.size() > 60:
			_trilha.pop_front()
	var param := modo == OLHA
	for i in 2:
		var v: Vulto = [rosa, abilio][i]
		if v.ocupado:
			continue
		var longe := v.distancia(davi.global_position)
		v.passo = ""
		if param or longe < 2.0 + i * 1.5:
			v.parar()
			continue
		var n := _trilha.size() - 1
		while n > 0 and _trilha[n].distance_to(q) < 1.6 + i * 1.4:
			n -= 1
		var a := _trilha[n]
		for k in range(n, -1, -1):                       # o pedaco da trilha mais perto dele, um passo adiante
			if v.distancia(_em(_trilha[k])) < 2.2:
				a = _trilha[mini(k + 2, n)]
				break
		v.ir(_em(a), 2.7 if longe > 7 else 2.05)

func _na_volta(q: Vector2) -> void:
	if not _tossiu and modo == COME and _tm > 1.5 and abilio.global_position.z > -46 and abilio.global_position.z < -14:
		_tossiu = true
		_dica["para"] = true
		abilio.falar("tosse", 4)
		legenda.emit("ABÍLIO tosse. A mastigação para.", 3.0)
		_olhar()
		_tm = -0.7
	var juntos := rosa.distancia(davi.global_position) < 12 and abilio.distancia(davi.global_position) < 14
	if q.y > 34:
		if juntos and Missoes.avancar(MISSAO, 5):
			_mudar(CHEIA)
			seguro = INICIO
			acertar()
			_despedida()
		elif not juntos:
			_dizer("espera", "Espere por Rosa e Abílio.", 3.5)

func _despedida() -> void:
	var esta := _cena
	var falas := [[abilio, "isca_sino", "ABÍLIO — Eu pus esse sino nele no dia em que ele ficou cego.", 4.6], [rosa, "isca_confiou", "ROSA — Ele veio porque confiou em você.", 4.0]]
	if Missoes.isca == "dilo":
		falas = [[rosa, "isca_irmao", "ROSA — Foi esse bicho que levou o meu irmão.", 4.0], [abilio, "isca_ouve", "ABÍLIO — Escuta. O sino. O Velho ainda está lá.", 4.4]]
	for f: Array in falas:
		await _esperar(0.8)
		if esta != _cena or not is_inside_tree():
			return
		(f[0] as Vulto).falar(f[1], 3)
		legenda.emit(f[2], f[3])
		await _esperar(f[3])

func _subir() -> void:
	corda.progresso = 0.0
	if em_perigo() or eventos.has("fim"):
		return
	eventos["fim"] = true
	_soltar("")
	Missoes.avancar(MISSAO, 6)
	davi._tocar(Kit.som("corda"), -4, 1.0)
	terminou.emit()

# ---------- na aldeia ----------

## A corda que desce, do lado de fora do portao. Depois da missao, o que sobrou da escolha fica ali.
static func montar(a: Aldeia) -> void:
	if not Missoes.feita("caio"):
		return
	var l_ := a.l
	var mad := Sala.velho("madeira")
	var breu := StandardMaterial3D.new()
	breu.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	breu.albedo_color = Color(0.004, 0.005, 0.006)
	breu.disable_fog = true
	var g := l_._grupo(CORDA, -0.3)
	for x: float in [-0.9, 0.9]:
		l_._bloco(g, Vector3(x, 0.6, 0), Vector3(0.16, 1.5, 0.16), mad)
	l_._bloco(g, Vector3(0, 1.2, 0), Vector3(2.1, 0.12, 0.12), mad, false)
	l_._bloco(g, Vector3(0, 0.10, -1.5), Vector3(2.5, 0.06, 2.2), breu, false)      # a fenda
	for k in 15:                                     # pedras em volta da boca
		var m := MeshInstance3D.new()
		m.mesh = Kit.malha("pedra1" if k % 2 else "pedra2")
		var volta := k * TAU / 15
		m.position = Vector3(cos(volta) * 1.55, -0.1, -1.5 + sin(volta) * 1.35)
		m.rotation.y = k * 1.7
		m.scale = Vector3.ONE * (0.34 + 0.12 * (k % 3))
		if m.position.z < -0.4:
			g.add_child(m)
	l_._bloco(g, Vector3(0.2, 0.75, -0.35), Vector3(0.05, 0.05, 1.0), l_._cor(Color(0.52, 0.42, 0.26), 0, 1.0), false, Vector3(-0.8, 0, 0))
	l_._bloco(g, Vector3(0, 1.62, 0.02), Vector3(1.5, 0.36, 0.05), mad, false)
	l_._placa(g, l_.tr("GARGANTA"), Vector3(0, 1.62, 0.06), 0.0032, Color(0.80, 0.30, 0.22))
	if not Missoes.feita(MISSAO):
		var desce := l_._ponto(g, Vector3(0, 1.0, 0.2), "Segure para descer à Garganta", 1.2, 2.4)
		desce.usado.connect(func() -> void:
			if a.em_cena or a.vigiando or a.vigilia.noite or a.de_mao or a.eventos.has("garganta"):
				desce.progresso = 0.0
				return
			a.eventos["garganta"] = true
			Missoes.achar(MISSAO)
			a.abrigar(CORDA + Vector2(-0.6, 2.6))
			a.terminou.emit())
		return
	if Missoes.isca == "velho":
		var s := l_._ponto(g, Vector3(0.6, 0.95, 0.12), "Tocar o sino", 0.0, 2.2)
		_sino(l_, s, 1.0)
		s.usado.connect(func() -> void:
			a.davi._tocar(Kit.som("sino_pau"), 0, 1.0)
			a.legenda.emit("Ninguém vem.", 3.0))
	else:
		var v := a._novo("parasaurolophus", a._em(CORDA + Vector2(6.5, 3.0)), 1.06)
		v.colocar(a._em(CORDA + Vector2(6.5, 3.0)), a._em(CORDA))
		_sino(l_, Kit.no_osso(v, "pescoco"), 1.0)
		var c := l_._ponto(v, Vector3(0, 1.4, -1.6), "Segure para fazer carinho no Velho", 0.9, 3.4)
		c.usado.connect(func() -> void:
			c.progresso = 0.0
			a.davi._tocar(Kit.som("sino_pau"), -8, 1.0)
			v.agir("Baixar", "velho_canto", -2)
			a.legenda.emit("O Velho não vê você. Mas sabe quem é.", 4.0))

static func chamar(c: Regiao) -> void:
	Missoes.achar(MISSAO)
	c.legenda.emit("[rádio] — Aqui é da aldeia. Rosa e Abílio desceram à Garganta e não voltaram. Tem uma corda perto do portão.", 7.0)
