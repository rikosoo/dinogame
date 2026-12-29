class_name Abrigo
extends Passagem
## Missao 21. O abrigo de Lia, ao amanhecer. Nada caca aqui: e o respiro antes do fim. Iara guia, a cabana conta,
## e o sol sobe um pouco a cada passo da historia.

const COMECO := Vector2(0, 56)
const CABANA := Vector2(5, -26)
const TUMULO := Vector2(17, -62)
const LAGO := Vector2(-27, -30)
const ROTA: Array[Vector2] = [Vector2(0, 50), Vector2(-4, 38), Vector2(-9, 24), Vector2(-10, 8), Vector2(-5, -8), Vector2(3.4, -18.6)]
const CAMINHO: Array[Vector2] = [Vector2(0, 56), Vector2(-4, 38), Vector2(-9, 24), Vector2(-10, 8), Vector2(-5, -8), Vector2(3.4, -18.6), Vector2(12.5, -22), Vector2(14, -40), Vector2(17, -62)]      # onde nao nasce arvore
const LONGE := 8.5
const TUDO := 15                                      # as quatro coisas da cabana, um bit cada
const DENTRO := Vector2(1.9, -1.3)                    # onde ela espera, na cabana
const SOL := [0.10, 0.34, 0.42, 0.52, 0.72, 0.86, 1.0]

var iara: Vulto
var pontos: Array[Ponto] = []                         # desenhos, casacos, marcas, caderno
var gravador: Ponto
var correia: Ponto
var pilhas: Ponto
var pedra: Ponto
var vistos := 0
var falando := false
var i := 0                                            # o proximo ponto da rota dela
var _voz: AudioStreamPlayer3D
var _musica: AudioStreamPlayer
var _fogo: OmniLight3D
var _brasa: OmniLight3D
var _rolos: Array[Node3D] = []
var _posta: Node3D                                    # o que Davi deixa no tumulo
var _foto: Node3D
var _sol: DirectionalLight3D
var _ceu: ShaderMaterial
var _nevoa: ShaderMaterial
var _dia := 0.1
var _fila: Array[Vector2] = []                        # por onde ela ainda vai passar
var _r := FastNoiseLite.new()
var _manada: Array[Vulto] = []
var _pasta := 0.0
var _chama := 6.0

var _qual_desenho := -1

func _ate_rota(q: Vector2) -> float:
	var d := 999.0
	for k in CAMINHO.size() - 1:
		d = minf(d, Geometry2D.get_closest_point_to_segment(q, CAMINHO[k], CAMINHO[k + 1]).distance_to(q))
	return d

func _alt(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var h := 2.4 + smoothstep(-16.0, 62.0, z) * 9.0 + _r.get_noise_2d(x, z) * 4.0
	h = lerpf(2.4, h, smoothstep(6.5, 15.0, q.distance_to(CABANA)))
	h = lerpf(5.2, h, smoothstep(5.0, 15.0, q.distance_to(TUMULO)))
	h = lerpf(-0.9, h, smoothstep(9.0, 20.0, ((q - LAGO) * Vector2(0.75, 0.9)).length()))
	var fora := maxf(0.0, absf(x) - 44.0 + _r.get_noise_2d(x * 2, z * 2 + 50) * 9.0)
	h += (17.0 + _r.get_noise_2d(x * 1.6, z * 1.6 + 200) * 16.0) * (1.0 - exp(-fora / 9.0))
	h += maxf(0.0, z - 62.0) * 0.8
	if z < -70.0:                                     # atras do tumulo a encosta cai, e se ve longe
		h -= pow(-70.0 - z, 1.3) * 0.9
	return h

func piso(p: Vector3) -> Array:
	return ["Madeira", 0.8] if dentro(p) else ["Terra", 0.7]

func dentro(p: Vector3) -> bool:
	return absf(p.x - CABANA.x) < 3.7 and absf(p.z - CABANA.y) < 2.9

func _init() -> void:
	numero = 17
	missao = "abrigo"
	seguro = COMECO

func _ready() -> void:
	meia = 84.0
	z_sul = 90.0
	z_norte = -120.0
	_rng.seed = 17
	_r.seed = 23
	_r.frequency = 0.018
	_manha()
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/chao_vale.gdshader")
	m.set_shader_parameter("grama", load("res://texturas/mato.png"))
	m.set_shader_parameter("rocha", load("res://texturas/concreto.png"))
	m.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	m.set_shader_parameter("penhasco", 1.0)
	m.set_shader_parameter("neve", 1.45)
	_malha_do_chao(m, func(_x: float, _z: float) -> Color: return Color(2.0, 1.75, 1.3, 0.4))
	_montar_pecas()
	for q: Array in [[Vector3(-42, 10, -10), Vector3(1, 80, 170)], [Vector3(42, 10, -10), Vector3(1, 80, 170)], [Vector3(0, 10, 62), Vector3(90, 80, 1)], [Vector3(0, 10, -69), Vector3(90, 80, 1)]]:
		_parede(q[0], q[1]).collision_layer = 8
	_mata()
	_lago_gelado()
	_a_cabana()
	_o_tumulo()
	if Missoes.feita("extincao"):
		Contrafogo.montar(self)
	_criar_davi(seguro, 0)
	iara = _novo("iara", _em(ROTA[0]), 1.0)
	iara.remove_from_group("animais")
	iara.corpo = 0.3
	iara.desviar = desviar
	_voz = Kit.fonte3d(iara, 45, 7)
	_voz.position.y = 1.5
	for k in 4:
		var v := _novo("parasaurolophus", _em(LAGO + Vector2(-9 + k * 6.5, -18 - (k % 2) * 4)), [1.0, 0.92, 1.05, 0.55][k])
		v.desviar = desviar
		v.corpo = 1.0
		v.giro = 0.7
		v.rotation.y = k * 1.7
		_manada.append(v)
	_musica = Kit.fonte(self, "musica_vale", -60)
	Kit.fonte(self, "vento_loop", -15).play()
	Kit.fonte(self, "passaros_loop", -17).play()
	Missoes.achar(missao)
	Missoes.seguida = missao
	repor()
	_dia = _sol_de_agora()
	_por_sol()

# ---------- montagem ----------

func _manha() -> void:
	var dir := Vector3(0.42, 0.2, -1.0).normalized()
	_sol = DirectionalLight3D.new()
	_sol.light_volumetric_fog_energy = 0.8
	_sol.shadow_enabled = true
	_sol.shadow_blur = 1.5
	_sol.directional_shadow_max_distance = 110
	add_child(_sol)
	_sol.look_at_from_position(dir * 50, Vector3.ZERO)
	_ceu = ShaderMaterial.new()
	_ceu.shader = load("res://scripts/ceu_dia.gdshader")
	_ceu.set_shader_parameter("sol_dir", dir)
	var c := Sky.new()
	c.sky_material = _ceu
	_amb.background_mode = Environment.BG_SKY
	_amb.sky = c
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.tonemap_white = 1.6
	_amb.fog_enabled = true
	_amb.fog_sky_affect = 0.0
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_albedo = Color(0.90, 0.80, 0.74)
	_amb.volumetric_fog_density = 0.008
	_amb.volumetric_fog_length = 120
	_amb.volumetric_fog_sky_affect = 0.0
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.5
	_amb.ssao_radius = 1.2
	_amb.ssao_intensity = 2.5
	var we := WorldEnvironment.new()
	we.environment = _amb
	add_child(we)
	_montanhas([[280.0, 60.0, -14.0], [520.0, 130.0, 0.0], [900.0, 260.0, 20.0]], Color(0.52, 0.46, 0.46), Color(0.20, 0.21, 0.25), 9)
	_nevoa = _volume_nevoa(Vector3(110, 9, 110), Vector3(-10, 3.5, -30), 0.05, 2.4, -0.5, Color(0.95, 0.86, 0.80))

## O sol sobe com a historia.
func _por_sol() -> void:
	var k := _dia
	_ceu.set_shader_parameter("dia", k)
	_sol.light_energy = lerpf(0.25, 1.9, k)
	_sol.light_color = Color(0.75, 0.62, 0.66).lerp(Color(1.0, 0.76, 0.52), smoothstep(0.1, 0.6, k))
	_amb.ambient_light_color = Color(0.36, 0.44, 0.60).lerp(Color(0.58, 0.60, 0.68), k)
	_amb.ambient_light_energy = lerpf(0.55, 0.85, k)
	_amb.fog_light_color = Color(0.17, 0.20, 0.27).lerp(Color(0.62, 0.52, 0.46), k)
	_amb.fog_density = lerpf(0.0125, 0.0070, k)

func _mata() -> void:
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var arv := {"arvore1": [], "arvore2": []}
	var postas: Array[Vector2] = []
	for n in 2400:
		if postas.size() >= 190:
			break
		var q := Vector2(_rng.randf_range(-62, 62), _rng.randf_range(-70, 84))
		if _ate_rota(q) < 5.5 or q.distance_to(CABANA) < 11 or q.distance_to(LAGO) < 25 or q.distance_to(TUMULO) < 13 or q.x > 8 and q.y < -50 or postas.any(func(p: Vector2) -> bool: return p.distance_to(q) < 4.2):
			continue
		postas.append(q)
		var e := _rng.randf_range(0.65, 1.15)
		arv["arvore1" if n % 2 else "arvore2"].append(_tr(q.x, q.y, e, 0.1, 0.05))
		if absf(q.x) < 46:
			_tronco_fisico(corpo, q.x, q.y, e)
	for a: String in arv:
		_espalhar(a, arv[a], 0.0, true, Color(1.25, 1.3, 1.4))
	var pedras := {"pedra1": [], "pedra2": []}
	for n in 130:
		var q := Vector2(_rng.randf_range(-64, 64), _rng.randf_range(-76, 70))
		if _ate_rota(q) < 3.0 or q.distance_to(CABANA) < 7 or q.distance_to(TUMULO) < 6:
			continue
		var e := _rng.randf_range(0.12, 0.45) if absf(q.x) < 42 else _rng.randf_range(0.6, 1.8)
		pedras["pedra1" if n % 2 else "pedra2"].append(_tr(q.x, q.y, e, e * 0.3, 0.3))
	for a: String in pedras:
		_espalhar(a, pedras[a])
	var cap := []
	for n in 1500:
		var q := Vector2(_rng.randf_range(-44, 44), _rng.randf_range(-70, 62))
		if _ate_rota(q) < 0.8 or q.distance_to(CABANA) < 4.8 or q.distance_to(TUMULO) < 2.4 or altura(q.x, q.y) < 0.5 or _r.get_noise_2d(q.x * 5, q.y * 5) < 0.0:
			continue
		cap.append(_tr(q.x, q.y, _rng.randf_range(0.25, 0.6)))
	_espalhar("capim", cap, 40.0, false, Color(2.0, 1.6, 0.95))

func _lago_gelado() -> void:
	var gelo := l._cor(Color(0.40, 0.50, 0.56), 0.0, 0.16)
	gelo.metallic = 0.25
	var c := l._roda(self, Vector3(LAGO.x, 0.28, LAGO.y), 24.0, 0.16, gelo)
	c.mesh.radial_segments = 48
	var b := _parede(Vector3(LAGO.x, 0.16, LAGO.y), Vector3(46, 0.4, 46))
	b.set_meta("piso", "Pedra")
	b.set_meta("som", 0.6)

func _papel(pai: Node3D, nome: String, p: Vector3, tam: Vector2, giro: Vector3) -> void:
	var q := QuadMesh.new()
	q.size = tam
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://texturas/%s.png" % nome)
	m.roughness = 1.0
	l._malha(pai, q, p, m, giro)

func _a_cabana() -> void:
	var g := l._grupo(CABANA)
	var mad := Sala.velho("madeira")
	var ferro := Sala.velho("metal")
	var neve := l._cor(Color(0.66, 0.72, 0.80), 0.0, 1.0)
	l._bloco(g, Vector3(0, -0.14, 0), Vector3(8.0, 0.34, 6.4), mad)
	l._bloco(g, Vector3(-0.4, -0.1, 3.8), Vector3(2.6, 0.24, 1.3), mad)
	# frente para o sul: porta no meio e uma janela
	l._muro(g, Vector2(-3.8, 3.0), Vector2(3.8, 3.0), 2.6, mad, [[3.4, 1.6, 0.0, 2.15], [6.0, 1.2, 1.0, 1.9]])
	l._muro(g, Vector2(3.8, -3.0), Vector2(-3.8, -3.0), 2.6, mad, [[2.0, 1.5, 1.0, 1.9]])
	l._muro(g, Vector2(3.8, 3.0), Vector2(3.8, -3.0), 2.6, mad, [[4.6, 1.2, 1.0, 1.9]])
	l._muro(g, Vector2(-3.8, -3.0), Vector2(-3.8, 3.0), 2.6, mad)
	for x: float in [-3.8, 3.8]:                      # troncos dos cantos
		for z: float in [-3.0, 3.0]:
			l._roda(g, Vector3(x, 1.25, z), 0.16, 2.9, mad)
	for y in 6:                                       # as taboas da frente
		for q: Array in [[-2.5, 2.4], [1.0, 1.1], [3.4, 0.7]]:
			l._bloco(g, Vector3(q[0], 0.25 + y * 0.42, 3.1), Vector3(q[1], 0.36, 0.05), mad, false, Vector3(0.05, 0, 0))
	var pr := PrismMesh.new()
	pr.size = Vector3(6.2, 1.5, 7.7)
	l._malha(g, pr, Vector3(0, 3.35, 0), mad, Vector3(0, PI / 2, 0))
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(0, 3.36, s * 1.72), Vector3(8.9, 0.14, 4.25), Sala.velho("telha"), false, Vector3(s * atan2(1.5, 3.1), 0, 0))
		l._bloco(g, Vector3(0, 3.48, s * 1.70), Vector3(8.8, 0.13, 4.05), neve, false, Vector3(s * atan2(1.5, 3.1), 0, 0))
	for k in 7:
		l._bloco(g, Vector3(-3 + k, 2.62, 0), Vector3(0.12, 0.14, 6.0), mad, false)
	l._roda(g, Vector3(2.9, 4.2, -2.1), 0.16, 2.4, ferro)
	_volume_nevoa(Vector3(2.4, 7, 2.4), _em(CABANA + Vector2(2.9, -2.1), 8.6), 0.35, 30.0, 0.0, Color(0.85, 0.82, 0.80))
	for x in [-2.6, 0.0, 2.6]:
		for z in [-2.0, 2.0]:
			_obstaculo(CABANA.x + x, CABANA.y + z, 2.0)
	l._luz(g, Vector3(1.6, 2.2, 0.4), Color(1, 0.74, 0.46), 1.4, 7.5)
	l._bola(g, Vector3(1.6, 2.2, 0.4), 0.07, l._cor(Color(1, 0.75, 0.42), 4.0))
	# fogao a lenha
	l._bloco(g, Vector3(2.9, 0.5, -2.1), Vector3(1.0, 0.95, 0.9), Sala.velho("escuro"))
	l._bloco(g, Vector3(2.39, 0.45, -2.1), Vector3(0.03, 0.34, 0.5), l._cor(Color(1.0, 0.36, 0.08), 3.5), false)
	l._roda(g, Vector3(2.9, 1.9, -2.1), 0.10, 2.2, ferro)
	_fogo = l._luz(g, Vector3(2.0, 0.6, -2.0), Color(1, 0.48, 0.18), 1.8, 5.5)
	var lenha := Kit.fonte3d(g, 16, -8)
	lenha.position = Vector3(2.9, 0.6, -2.1)
	lenha.stream = Kit.som("fogueira")
	lenha.play()
	lenha.finished.connect(lenha.play)
	for k in 7:
		l._roda(g, Vector3(3.1 + 0.18 * (k % 3), 0.14 + 0.15 * (k / 3), -0.95), 0.08, 0.6, mad).rotation.x = PI / 2
	# as camas: a dela, e a menor
	for q: Array in [[Vector3(-2.75, 0, -2.1), 1.9, 0.95], [Vector3(-3.15, 0, 0.35), 1.3, 0.75]]:
		var cor := l._cor(Color(0.34, 0.16, 0.12) if q[1] > 1.5 else Color(0.18, 0.27, 0.30), 0.0, 1.0)
		var de := Vector3(q[1], 0, q[2]) if q[1] > 1.5 else Vector3(q[2], 0, q[1])
		l._bloco(g, q[0] + Vector3(0, 0.22, 0), Vector3(de.x, 0.4, de.z), mad)
		l._bloco(g, q[0] + Vector3(0, 0.47, 0), Vector3(de.x * 0.98, 0.14, de.z * 0.98), cor, false)
		l._bloco(g, q[0] + (Vector3(-de.x * 0.38, 0.58, 0) if q[1] > 1.5 else Vector3(0, 0.58, -de.z * 0.38)), Vector3(0.38, 0.12, 0.55) if q[1] > 1.5 else Vector3(0.5, 0.12, 0.3), l._cor(Color(0.62, 0.58, 0.50), 0.0, 1.0), false)
	# os desenhos, na parede do oeste
	_papel(g, "desenho_casa", Vector3(-3.69, 1.62, 0.95), Vector2(0.42, 0.32), Vector3(0, PI / 2, 0.05))
	_papel(g, "desenho_tres", Vector3(-3.69, 1.55, 0.35), Vector2(0.52, 0.40), Vector3(0, PI / 2, -0.03))
	_papel(g, "desenho_lago", Vector3(-3.69, 1.66, -0.28), Vector2(0.42, 0.32), Vector3(0, PI / 2, 0.02))
	pontos.append(_coisa(g, Vector3(-3.3, 1.4, 0.35), "Olhar os desenhos", 0))
	# os casacos, ao lado da porta
	for q: Array in [[Vector3(-2.7, 1.25, 2.82), 1.0, Color(0.16, 0.22, 0.17)], [Vector3(-3.3, 1.35, 2.82), 0.6, Color(0.36, 0.17, 0.10)]]:
		var pano := l._cor(q[2], 0.0, 1.0)
		var e: float = q[1]
		l._bloco(g, q[0], Vector3(0.46, 0.95, 0.14) * e, pano, false)
		l._bloco(g, q[0] + Vector3(0, -0.28 * e, 0), Vector3(0.54, 0.40, 0.17) * e, pano, false)
		for s: float in [-1.0, 1.0]:
			l._bloco(g, q[0] + Vector3(s * 0.28, -0.02, 0) * e, Vector3(0.13, 0.80, 0.13) * e, pano, false, Vector3(0, 0, s * 0.10))
		l._bola(g, q[0] + Vector3(0, 0.5 * e, 0.0), 0.12 * e, pano)
		l._bloco(g, q[0] + Vector3(0, 0.62 * e, 0.06), Vector3(0.04, 0.05, 0.12), ferro, false)
	pontos.append(_coisa(g, Vector3(-2.8, 1.2, 2.6), "Olhar os casacos", 1))
	# as marcas de altura, no batente da porta, por dentro
	var risco := l._cor(Color(0.08, 0.05, 0.03), 0.0, 1.0)
	l._bloco(g, Vector3(0.62, 1.05, 2.88), Vector3(0.26, 2.1, 0.05), l._cor(Color(0.50, 0.36, 0.22), 0.0, 0.9), false)
	for q: Array in [[0.62, "1"], [0.80, "2"], [0.90, "3"], [0.98, "4"], [1.05, "5"], [1.11, "6"], [1.17, "7"], [1.23, "8"], [1.29, "9"], [1.35, "10"], [1.41, "11"]]:
		l._bloco(g, Vector3(0.66, q[0], 2.85), Vector3(0.12, 0.008, 0.01), risco, false)
		l._placa(g, q[1], Vector3(0.55, q[0], 2.85), 0.0007, Color(0.10, 0.06, 0.03), Vector3(0, PI, 0))
	pontos.append(_coisa(g, Vector3(0.75, 1.25, 2.6), "Olhar as marcas na porta", 2))
	# o radio e o caderno, embaixo da janela do norte
	l._bloco(g, Vector3(0.9, 0.76, -2.55), Vector3(1.7, 0.07, 0.75), mad)
	for x: float in [0.15, 1.65]:
		l._bloco(g, Vector3(x, 0.37, -2.55), Vector3(0.08, 0.74, 0.6), mad)
	l._bloco(g, Vector3(0.45, 1.0, -2.65), Vector3(0.62, 0.40, 0.36), Sala.velho("escuro"), false)
	l._placa(g, "17", Vector3(0.36, 1.08, -2.465), 0.0014, Color(1.0, 0.72, 0.30))
	for k in 3:
		l._roda(g, Vector3(0.28 + k * 0.17, 0.92, -2.46), 0.035, 0.03, ferro).rotation.x = PI / 2
	l._bloco(g, Vector3(1.15, 0.81, -2.45), Vector3(0.44, 0.03, 0.30), l._cor(Color(0.62, 0.56, 0.42), 0.0, 1.0), false, Vector3(0, 0.12, 0))
	for k in 6:
		l._bloco(g, Vector3(1.15, 0.828, -2.55 + k * 0.04), Vector3(0.34, 0.002, 0.006), risco, false, Vector3(0, 0.12, 0))
	pontos.append(_coisa(g, Vector3(0.9, 0.95, -2.3), "Ler o caderno do rádio", 3))
	# a mesa, com o gravador
	l._bloco(g, Vector3(0.1, 0.74, 0.1), Vector3(1.3, 0.07, 0.85), mad)
	for x: float in [-0.4, 0.6]:
		for z: float in [-0.2, 0.4]:
			l._bloco(g, Vector3(x, 0.36, z), Vector3(0.08, 0.72, 0.08), mad, false)
	l._cadeira(g, Vector3(0.1, 0, 0.95), 0.2, 0.0)
	l._cadeira(g, Vector3(-0.85, 0, 0.1), -1.5, 0.0)
	l._bloco(g, Vector3(0.1, 0.86, 0.05), Vector3(0.46, 0.17, 0.34), Sala.velho("escuro"), false)
	for s: float in [-0.11, 0.11]:
		var rolo := Node3D.new()
		rolo.position = Vector3(0.1 + s, 0.96, 0.02)
		g.add_child(rolo)
		l._roda(rolo, Vector3.ZERO, 0.085, 0.02, l._cor(Color(0.20, 0.13, 0.08), 0.0, 0.4))
		for k in 3:
			l._bloco(rolo, Vector3(cos(TAU * k / 3) * 0.04, 0.012, sin(TAU * k / 3) * 0.04), Vector3(0.05, 0.006, 0.014), ferro, false, Vector3(0, -TAU * k / 3, 0))
		_rolos.append(rolo)
	_brasa = l._luz(g, Vector3(0.1, 1.15, 0.4), Color(0.4, 1.0, 0.5), 0.0, 1.6)
	gravador = l._ponto(g, Vector3(0.1, 0.95, 0.1), "Consertar o gravador", 4.0, 2.2)
	gravador.girou.connect(func() -> void: davi._tocar(Kit.som("clique"), -8, _rng.randf_range(0.8, 1.3)))
	gravador.usado.connect(_fita)
	# as duas pecas que faltam: a caixa de costura ao pe da cama, e o radio dela
	var cesta := Node3D.new()
	cesta.position = Vector3(-1.45, 0.03, -2.35)
	g.add_child(cesta)
	l._bloco(cesta, Vector3(0, 0.11, 0), Vector3(0.40, 0.22, 0.28), Sala.velho("madeira"), false, Vector3(0, 0.3, 0))
	for k in 3:
		l._roda(cesta, Vector3(-0.11 + k * 0.11, 0.26, 0.02 * k), 0.035, 0.07, l._cor([Color(0.52, 0.10, 0.07), Color(0.62, 0.55, 0.36), Color(0.16, 0.24, 0.32)][k], 0.0, 1.0))
	correia = l._achado(cesta, Vector3(0, 0.3, 0), "correia", "Pegar o elástico", "Um elástico da caixa de costura. Serve de correia para os rolos.", _acertar_pecas, 2.2)
	pilhas = l._achado(g, Vector3(0.45, 1.05, -2.35), "pilhas_radio", "Tirar as pilhas do rádio", "DAVI — O rádio não vai mais precisar delas.", _acertar_pecas, 2.2)
	# por fora: lenha, varal e o balanco
	for k in 15:
		l._roda(g, Vector3(4.35, 0.15 + 0.2 * (k / 5), -1.4 + 0.24 * (k % 5) + 0.1 * (k / 5)), 0.11, 0.75, mad).rotation.z = PI / 2

func pronto() -> bool:
	return Missoes.tem("correia") and Missoes.tem("pilhas_radio")

func _acertar_pecas() -> void:
	var s: int = Missoes.passo[missao]
	correia.ativo = s == 3 and not Missoes.tem("correia") and not falando
	pilhas.ativo = s == 3 and not Missoes.tem("pilhas_radio") and not falando
	gravador.texto = "Consertar o gravador" if pronto() else "Olhar o gravador"
	gravador.segurar = 4.0 if pronto() else 0.0

func levando() -> Array:
	var t := []
	if Missoes.passo[missao] == 3:
		if Missoes.tem("correia"):
			t.append(tr("Elástico"))
		if Missoes.tem("pilhas_radio"):
			t.append(tr("Pilhas do rádio"))
	return t

func _coisa(g: Node3D, p: Vector3, texto: String, qual: int) -> Ponto:
	var n := l._ponto(g, p, texto, 0.0, 1.9)
	n.usado.connect(_olhou.bind(qual))
	return n

func _o_tumulo() -> void:
	var g := l._grupo(TUMULO)
	var mad := Sala.velho("madeira")
	for k in 26:                                      # o monte de pedras
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf())
		var n := Kit.modelo("pedra1" if k % 2 else "pedra2")
		var e := _rng.randf_range(0.13, 0.22)
		n.scale = Vector3(e, e * 0.75, e)
		n.position = Vector3(cos(a) * r * 0.62, 0.02 + 0.2 * (1.0 - r), sin(a) * r * 1.05)
		n.rotation = Vector3(0, _rng.randf() * TAU, 0)
		g.add_child(n)
	l._bloco(g, Vector3(0, 0.65, -1.25), Vector3(0.12, 1.4, 0.07), mad)
	l._bloco(g, Vector3(0, 0.98, -1.22), Vector3(0.95, 0.34, 0.06), mad)
	l._placa(g, "LIA", Vector3(0, 0.98, -1.185), 0.0026, Color(1.6, 1.5, 1.25))
	for k in 8:                                       # uma pedra branca por ano
		l._bola(g, Vector3(-0.98 + k * 0.28, 0.07, 1.45), 0.09, l._cor(Color(0.72, 0.70, 0.66), 0.0, 0.8), 0.7).rotation.y = k
	_posta = l._bola(g, Vector3(-0.98 + 8 * 0.28, 0.07, 1.45), 0.09, l._cor(Color(0.42, 0.30, 0.24), 0.0, 0.8), 0.7)
	_foto = Node3D.new()
	_foto.position = Vector3(0, 0.42, -1.0)
	_foto.rotation.x = -0.35
	g.add_child(_foto)
	l._bloco(_foto, Vector3.ZERO, Vector3(0.24, 0.18, 0.006), l._cor(Color(0.72, 0.68, 0.58), 0.0, 0.7), false)
	l._bloco(_foto, Vector3(0, 0.01, 0.005), Vector3(0.20, 0.13, 0.004), l._cor(Color(0.20, 0.17, 0.13), 0.0, 0.5), false)
	for k in 34:                                      # flores do frio
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(1.35, 2.3)
		var p := Vector3(cos(a) * r, 0, sin(a) * r * 1.15)
		if p.z > 0.9 and absf(p.x) < 1.5:
			continue
		p.y = altura(TUMULO.x + p.x, TUMULO.y + p.z) - g.position.y
		var h := _rng.randf_range(0.14, 0.26)
		l._roda(g, p + Vector3(0, h / 2, 0), 0.006, h, l._cor(Color(0.13, 0.20, 0.08), 0.0, 1.0))
		l._bola(g, p + Vector3(0, h, 0), 0.035, l._cor(Color(0.62, 0.50, 0.85) if k % 3 else Color(0.90, 0.86, 0.72), 0.12, 0.9), 0.8)
	_obstaculo(TUMULO.x, TUMULO.y, 1.3)
	var corpo := _parede(_em(TUMULO, 0.2), Vector3(1.3, 0.6, 2.2))
	corpo.set_meta("piso", "Pedra")
	corpo.set_meta("som", 0.6)
	pedra = l._ponto(g, Vector3(0.6, 0.5, 1.3), "Pôr uma pedra", 1.5, 2.6)
	pedra.usado.connect(_deixar)

# ---------- a missao ----------

func guardar() -> void:
	super()
	if Missoes.partida.get("cena", -1) == numero:
		var p: Dictionary = Missoes.partida.duplicate()
		p["vistos"] = vistos
		Missoes.guardar_partida(p)

func continuar(e: Dictionary) -> void:
	vistos = e.get("vistos", 0)
	super(e)

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	falando = false
	_t = 0.0
	_fila.clear()
	iara._acao += 1
	iara.ocupado = false
	iara.parar()
	iara.passo = ""
	eventos.erase("saida")
	if s > 2:
		vistos = TUDO
	elif s < 2:
		vistos = 0
	match s:
		0:
			i = 0
			for k in ROTA.size():                     # quem volta mais adiante encontra ela mais adiante
				if ROTA[k].y > seguro.y - 1.0:
					i = mini(k + 1, ROTA.size() - 1)
			iara.colocar(_em(ROTA[i]), davi.global_position)
		1:
			iara.colocar(_em(ROTA[-1]), davi.global_position)
		2, 3:
			iara.colocar(_em(CABANA + DENTRO, 0.03), _em(CABANA))
		_:
			iara.colocar(_em(TUMULO + Vector2(-2.2, 1.0)), _em(TUMULO))
	_acertar(s)

func _acertar(s: int) -> void:
	for k in 4:
		pontos[k].ativo = s == 2 and vistos & (1 << k) == 0 and not falando
	gravador.ativo = s == 3 and not falando
	_acertar_pecas()
	pedra.ativo = s == 5 and not falando
	pedra.texto = "Deixar a fotografia" if Missoes.feita("foto") else "Pôr uma pedra"
	_posta.visible = s >= 6 and not Missoes.feita("foto")
	_foto.visible = s >= 6 and Missoes.feita("foto")

func folha() -> Dictionary:
	return {"area": Rect2(-meia * 0.8, z_norte + 12, meia * 1.6, z_sul - z_norte - 18), "mato": 110, "marcas": [["Cabana", CABANA]]}

func alvo(id: String) -> Vector2:
	if id == Contrafogo.MISSAO and Missoes.achada(id) and not Missoes.feita(id):
		return Contrafogo.ONDE
	if id != missao:
		return Vector2.INF
	match Missoes.passo[missao]:
		0: return Vector2(iara.global_position.x, iara.global_position.z)
		1: return CABANA + Vector2(-0.4, 2.2)
		2:
			for k in 4:
				if vistos & (1 << k) == 0:
					return Vector2(pontos[k].global_position.x, pontos[k].global_position.z)
			return Vector2.INF
		3:
			for n: Ponto in [correia, pilhas]:
				if n.ativo:
					return Vector2(n.global_position.x, n.global_position.z)
			return CABANA
	return TUMULO + Vector2(0, 2)

func em_perigo() -> bool:
	return false

## Falas em sequencia: [som, texto, segundos]. As dela saem dela; o resto, do lugar. Falso se algo interrompeu.
func _conversa(falas: Array) -> bool:
	var esta := _cena
	falando = true
	_acertar(Missoes.passo[missao])
	for f: Array in falas:
		if f[0] != "":
			if (f[0] as String).begins_with("iara"):
				_voz.stream = Kit.som(f[0])
				_voz.play()
			else:
				davi._tocar(Kit.som(f[0]), -2, 1)
		legenda.emit(f[1], f[2])
		await _esperar(f[2] + 0.35)
		if esta != _cena or not is_inside_tree():
			return false
	falando = false
	_acertar(Missoes.passo[missao])
	return true

## As conversas do caminho, ao chegar em cada ponto.
func _no_ponto(k: int) -> void:
	match k:
		1:
			_conversa([["iara_empe", "IARA — Aqui em cima nada caça. Pode andar em pé.", 3.8]])
		2:
			abrigar(ROTA[2])
			_conversa([["", "DAVI — Você disse que não conhecia o nome dela.", 3.6], ["iara_menti", "IARA — Eu menti. Queria que você fosse embora.", 3.8]])
		3:
			_conversa([["iara_nomes", "IARA — Eles passam o inverno no lago. Ela dava nome a todos.", 4.4]])
		4:
			abrigar(ROTA[4])
			_conversa([["", "DAVI — Ela quem?", 2.2], ["iara_sabe", "IARA — Você já sabe quem.", 3.0]])

func _guiar(dt: float) -> void:
	var d := iara.distancia(davi.global_position)
	if i >= ROTA.size() or falando and d > 5.0:
		iara.parar()
		_virar(dt)
		return
	if iara.distancia(_em(ROTA[i])) < 0.9:
		if d > LONGE:
			iara.parar()
			_virar(dt)
			return
		_no_ponto(i)
		i += 1
		if i >= ROTA.size():
			iara.parar()
			if Missoes.avancar(missao, 0):
				abrigar(ROTA[-1] + Vector2(-2.5, 3.5))
				_acertar(1)
				_conversa([["iara_entra", "IARA — Entra. Essa porta nunca teve tranca.", 3.8]])
		return
	if d > LONGE:
		iara.parar()
		_virar(dt)
		_chama -= dt
		if _chama < 0 and not iara.ocupado:
			_chama = 8.0
			iara.agir("Chamar")
	else:
		iara.ir(_em(ROTA[i]), 1.75)

func _virar(dt: float) -> void:
	var p := davi.global_position
	iara.rotation.y = rotate_toward(iara.rotation.y, atan2(iara.global_position.x - p.x, iara.global_position.z - p.z), dt * 3.0)

func _mandar(l2: Array[Vector2]) -> void:
	_fila = l2.duplicate()

func _entrou() -> void:
	if not Missoes.avancar(missao, 1):
		return
	abrigar(CABANA + Vector2(-0.4, 1.6))
	_mandar([CABANA + Vector2(-0.4, 4.4), CABANA + Vector2(-0.4, 2.2), CABANA + Vector2(1.3, 1.2), CABANA + DENTRO])
	_acertar(2)
	_conversa([["", "Uma cama grande e uma pequena. O fogo está aceso.", 4.0]])

func _olhou(k: int) -> void:
	if falando:
		return
	if vistos & (1 << k) != 0:
		if k == 0:                                   # ja comentou: agora da para ver um por um
			_qual_desenho = (_qual_desenho + 1) % 3
			mostrar({"tipo": "desenho", "titulo": "Desenho de Iara", "tex": ["desenho_tres", "desenho_casa", "desenho_lago"][_qual_desenho], "verso": ""})
		return
	vistos |= 1 << k
	davi._tocar(Kit.som("pagina"), -10, 1)
	var falas: Array = [
		[["", "DAVI — Três pessoas, de mãos dadas.", 3.2], ["iara_duas", "IARA — Duas pessoas. E ela.", 3.2], ["iara_grade", "IARA — A Lia me levava até a grade.\nEla gostava de ouvir criança.", 4.8]],
		[["", "DAVI — Este casaco era da nossa mãe.", 3.4], ["iara_casaco", "IARA — A Lia nunca usou. Guardava para quando você viesse.", 4.6]],
		[["", "DAVI — Um risco por ano. É você?", 3.2], ["iara_onze", "IARA — Parou nos onze. Depois não tinha quem medisse.", 4.6]],
		[["", "[caderno] — Noite 5.110. Frequência 17. Ninguém respondeu.", 4.6], ["", "DAVI — Catorze anos chamando. As torres guardaram tudo." if Missoes.feita("frequencia") else "DAVI — Catorze anos chamando. Eu nunca ouvi.", 3.8], ["iara_serra", "IARA — O sinal não passava da serra.\nQuem ouvia era ela, lá embaixo.", 5.0]]][k]
	if not await _conversa(falas):
		return
	if vistos == TUDO and Missoes.avancar(missao, 2):
		abrigar(CABANA + Vector2(-0.4, 1.6))
		_acertar(3)
		_conversa([["iara_fita", "IARA — Essa fita ela deixou para você. O gravador quebrou.", 4.4], ["", "DAVI — Consertar rádio é o que eu faço.", 3.4]])

## A ultima fita de Lia.
func _fita() -> void:
	if not pronto():
		legenda.emit("Os rolos estão inteiros. A correia arrebentou e não há pilhas.", 4.5)
		return
	if not Missoes.avancar(missao, 3):
		return
	_acertar(4)
	eventos["fita"] = true
	_brasa.light_energy = 0.7
	davi._tocar(Kit.som("clique"), 0, 0.7)
	var esta := _cena
	await _esperar(1.0)
	if esta != _cena or not is_inside_tree():
		return
	_mandar([CABANA + Vector2(1.3, 1.2), CABANA + Vector2(-0.4, 2.2), CABANA + Vector2(-0.4, 5.2), CABANA + Vector2(7.5, 4.6), CABANA + Vector2(8.5, -8), TUMULO + Vector2(-3.0, 8), TUMULO + Vector2(-2.2, 1.0)])
	if not await _conversa([
		["lia_ult1", "[fita] — Davi. Se você chegou aqui, continua teimoso.", 4.6],
		["lia_ult2", "[fita] — Toda noite eu dizia: vem me buscar.", 4.2],
		["lia_ult3", "[fita] — Hoje eu parei. Agora eu não quero que você venha.", 5.0],
		["lia_ult4", "[fita] — Se ainda ouvir a minha voz no rádio, não sou eu.", 5.0],
		["lia_ult5", "[fita] — Cuida da menina. Ela fala pouco e escuta tudo.", 5.0]]):
		return
	eventos.erase("fita")
	_brasa.light_energy = 0.0
	davi._tocar(Kit.som("clique"), -2, 0.6)
	abrigar(CABANA + Vector2(-0.4, 1.6))
	legenda.emit("Iara saiu. As pegadas dão a volta na cabana.", 4.5)

func _chegou_ao_tumulo() -> void:
	if not Missoes.avancar(missao, 4):
		return
	abrigar(TUMULO + Vector2(-1.0, 6.0))
	_musica.play()
	create_tween().tween_property(_musica, "volume_db", -13.0, 5.0)
	_acertar(5)
	_conversa([["iara_tinha", "IARA — Eu tinha onze anos. Cavei sozinha.", 4.0], ["iara_pedras", "IARA — Ponho uma pedra branca por ano. São oito.", 4.2]])

func _deixar() -> void:
	if not Missoes.avancar(missao, 5):
		return
	var foto: bool = Missoes.feita("foto")
	_acertar(6)
	eventos["saida"] = true
	davi._tocar(Kit.som("pagina" if foto else "pedra_bate"), -8, 0.9)
	if not await _conversa([
		["", "DAVI — Oi, Lia. Demorei.", 4.6],
		["iara_desce", "IARA — Todo mundo que segue a voz desce. Ninguém sobe.", 4.6],
		["iara_porisso", "IARA — Por isso eu não contei.", 3.2],
		["", "DAVI — Enquanto ela chamar, vai vir mais gente.", 4.0],
		["iara_eusei", "IARA — Eu sei. Toma. O cartão era dela.", 4.0],
		["item", "O cartão de Lia Moura. Ele abre a porta de baixo.", 4.6],
		["iara_naoresponde", "IARA — Lá embaixo, não responde. Nunca.", 4.6]]):
		return
	Missoes.avancar(missao, 6)
	Missoes.achar("extincao")
	eventos["fim"] = true
	terminou.emit()

# ---------- a cada quadro ----------

func _process(dt: float) -> void:
	_fogo.light_energy = 1.7 + 0.35 * sin(_t * 9.0) + 0.2 * sin(_t * 23.0)
	if _brasa.light_energy > 0:
		for r in _rolos:
			r.rotation.y -= dt * 2.2
	var quer := _sol_de_agora()
	if absf(quer - _dia) > 0.001:
		_dia = move_toward(_dia, quer, dt * 0.025)
		_por_sol()

func _sol_de_agora() -> float:
	return SOL[clampi(Missoes.passo[missao], 0, 6)]

func _pastar(dt: float) -> void:
	_pasta -= dt
	if _pasta > 0:
		return
	_pasta = _rng.randf_range(2.5, 6.0)
	var v: Vulto = _manada[_rng.randi() % _manada.size()]
	if v.ocupado or v.destino != Vector3.INF:
		return
	if _rng.randf() < 0.45:
		v.ir(_em(LAGO + Vector2(_rng.randf_range(-10, 14), _rng.randf_range(-24, -16))), 1.1)
	else:
		for n: String in ["Baixar", "Pastar", "Comer", "Alerta"]:
			if v.anim.has_animation(n):
				v.agir(n)
				break

func _physics_process(dt: float) -> void:
	_t += dt
	_pastar(dt)
	var s: int = Missoes.passo[missao]
	var q := Vector2(davi.global_position.x, davi.global_position.z)
	if s == 0:
		if _t > 1.5:
			_guiar(dt)
	elif not _fila.is_empty():
		var a := _em(_fila[0])
		if iara.distancia(a) < 0.5:
			_fila.pop_front()
			if _fila.is_empty():
				iara.parar()
		else:
			iara.desviar = Callable() if _fila[0].distance_to(CABANA) < 6.0 else desviar      # dentro, as paredes nao contam
			iara.ir(a, 1.9)
	elif s < 7:
		_virar(dt)
	if s == 1 and dentro(davi.global_position) and not falando:
		_entrou()
	if s == 4 and not eventos.has("fita") and q.distance_to(TUMULO) < 6.0:
		_chegou_ao_tumulo()
