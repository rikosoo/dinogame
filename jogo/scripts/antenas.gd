class_name Antenas
extends Passagem
## Missao 20. O planalto das antenas. Cada prato gira ate a voz ficar limpa e da uma linha; as tres se cruzam
## em um ponto so. Girar faz barulho, e a voz no alto-falante chama o Carnotauro: serve de isca.

const COMECO := Vector2(0, 46)
const POSTO := Vector2(0, 6)
const ORIGEM := Vector2(22, -90)
const LUGAR: Array[Vector2] = [Vector2(-48, -12), Vector2(46, -26), Vector2(-14, -74)]      # oeste, leste, norte
const NOME := ["OESTE", "LESTE", "NORTE"]
const TORTA := [128.0, -146.0, 105.0]                 # graus entre onde o prato esta e onde a voz esta
const ECO := -62.0                                    # a do leste tem um eco no paredao: enche tres luzes, nunca cinco
const CERTO := 3.5                                    # graus de folga
const NORTE := 2                                      # presa no gelo
const LENTO := 12.0                                   # graus por segundo
const RAPIDO := 32.0
const ROTA := [[-30, -34], [-44, -52], [-20, -58], [10, -66], [34, -58], [58, -44], [30, -34], [6, -36]]

var bicho: Cacador
var receptor: Ponto
var quadro: Ponto
var grade: Ponto
var gelo: Ponto
var manivelas: Array[Ponto] = []
var falantes: Array[Ponto] = []
var prontas := 0                                      # um bit para cada antena; o quarto e o gelo quebrado
var girando := -1                                     # a antena na mao
var grau := [0.0, 0.0, 0.0]                           # erro de cada uma, com sinal
var toca := [0.0, 0.0, 0.0]                           # segundos que ainda falta o alto-falante tocar
var _pratos: Array[Node3D] = []
var _luzinhas: Array = []
var _pisca: Array[OmniLight3D] = []
var _vozes: Array[AudioStreamPlayer3D] = []
var _fala := [0.0, 0.0, 0.0]
var _linhas: Array[Node3D] = []
var _cruz: Node3D
var _gelos: Node3D
var _chiado: AudioStreamPlayer
var _limpa: AudioStreamPlayer
var manadas: Array[Pasto] = []
var _motor: AudioStreamPlayer
var _coracao: AudioStreamPlayer
var _parado := 0.0
var _range := 0.0
var _pegou := 0.0                                     # segundos com a manivela na mao
var _bate := 0.0
var _r := FastNoiseLite.new()
var _neve := GPUParticles3D.new()
var _iara: Vulto
var _acesa: StandardMaterial3D
var _apagada: StandardMaterial3D
var _boa: StandardMaterial3D

func _alt(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var h := 2.0 + _r.get_noise_2d(x, z) * 5.0 + _r.get_noise_2d(x * 4, z * 4) * 0.7
	for p: Vector2 in LUGAR + [POSTO, ORIGEM]:
		h = lerpf(2.0 + _r.get_noise_2d(p.x, p.y) * 5.0, h, smoothstep(5.5, 15.0, p.distance_to(q)))
	var n := _r.get_noise_2d(x * 2.4, z * 2.4 + 70) * 7.0
	var fora := maxf(maxf(absf(x) - 68.0 + n, z - 57.0 + n), -108.0 - z + n)
	if absf(x) < 7.0 and z > 40:                       # a passagem por onde ele chega
		fora = minf(fora, (z - 74.0) * 0.6)
	fora = maxf(0.0, fora)                             # sobe depressa e se acalma no alto: as serras aparecem atras
	var alto := 15.0 + _r.get_noise_2d(x * 1.5, z * 1.5 + 300) * 22.0
	return h + alto * (1.0 - exp(-fora / 6.0)) + _r.get_noise_2d(x * 5, z * 5) * minf(fora, 8.0) * 0.7

func piso(p: Vector3) -> Array:
	return ["Piso", 1.0] if _no_posto(p) else ["Pedra", 0.9]

func _no_posto(p: Vector3) -> bool:
	return absf(p.x - POSTO.x) < 3.6 and absf(p.z - POSTO.y) < 2.7

func _certo(i: int) -> float:
	var v := ORIGEM - LUGAR[i]
	return atan2(-v.x, -v.y)

func pronta(i: int) -> bool:
	return prontas & (1 << i) != 0

func _ready() -> void:
	numero = 16
	missao = "antenas"
	meia = 100.0
	z_sul = 84.0
	z_norte = -140.0
	seguro = COMECO
	_rng.seed = 16
	_r.seed = 41
	_r.frequency = 0.016
	_madrugada()
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/chao_vale.gdshader")
	m.set_shader_parameter("grama", load("res://texturas/mato.png"))
	m.set_shader_parameter("rocha", load("res://texturas/concreto.png"))
	m.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	m.set_shader_parameter("penhasco", 1.0)
	m.set_shader_parameter("neve", 1.0)
	_malha_do_chao(m, func(_x: float, _z: float) -> Color: return Color(1.5, 1.35, 1.2, 0.35))
	_montar_pecas()
	_acesa = l._cor(Color(1.0, 0.55, 0.12), 4.0)
	_boa = l._cor(Color(0.25, 1.0, 0.45), 5.0)
	_apagada = l._cor(Color(0.05, 0.05, 0.05))
	for q: Array in [[Vector3(-66, 10, -26), Vector3(1, 80, 190)], [Vector3(66, 10, -26), Vector3(1, 80, 190)], [Vector3(0, 10, 54), Vector3(140, 80, 1)], [Vector3(0, 10, -106), Vector3(140, 80, 1)]]:
		_parede(q[0], q[1]).collision_layer = 8
	_rochas()
	_posto()
	for i in 3:
		_antena(i)
	_o_gelo()
	_respiro()
	if Missoes.feita(missao):
		Gelo.montar(self)
	_criar_davi(seguro, 0)
	# um rebanho no alto, longe de onde o Criolofossauro passa
	manadas.append(Pasto.criar(self, ["parasaurolophus", "parasaurolophus", "parasaurolophus"], [1.0, 0.92, 0.5], Vector2(-46, 20), 7.0))
	manadas.append(Pasto.criar(self, ["leaellynasaura", "leaellynasaura", "leaellynasaura", "leaellynasaura"], [1.0, 0.9, 1.05, 0.6], Vector2(44, 14), 5.0))
	Rugidos.criar(self, davi, ["urro", "rugido"], 50, 100)
	Restos.corpo(self, _em(Vector2(7.5, 30.0)), 1.1, "Bento", true, false)
	Restos.rastro(self, [Vector2(3, 37), Vector2(7.5, 30.0)], altura, 0.9, 0.9)
	bicho = _novo("carnotaurus", _em(Vector2(ROTA[3][0], ROTA[3][1])), 1.0, Cacador.new())
	bicho.desviar = desviar
	bicho.longe_de = [[POSTO, 10.0], [COMECO, 22.0]]
	bicho.preparar(davi)
	bicho.trava = 10.0
	bicho.chega = 7.0
	bicho.recolher()
	bicho.avisou.connect(func(_e: String) -> void: if not Licoes.sabe("carnotaurus"): _dizer("carno", "Carnotauro: ele corre reto e quase não faz curva. Saia de lado."))
	predadores.append(bicho)
	_iara = _novo("iara", _em(ORIGEM + Vector2(-3, 13)), 1.0)
	_iara.remove_from_group("animais")
	_iara.corpo = 0.3
	l._luz(_iara, Vector3(0, 1.7, -0.5), Color(1.0, 0.72, 0.40), 2.4, 9.0)
	davi.ferido.connect(soltar)
	Ruido.distracao.connect(_calor)
	_chiado = Kit.fonte(self, "estatica_loop", -80)
	_chiado.play()
	_limpa = Kit.fonte(self, "voz17_loop", -80)
	_limpa.play()
	_motor = Kit.fonte(self, "antena_gira", -9)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "vento_loop", -4).play()
	_cair_neve()
	Pegavel.criar(self, "sinalizador", _em(POSTO + Vector2(2.9, -2.1), 0.08))
	Pegavel.criar(self, "sinalizador", _em(LUGAR[1] + Vector2(-3.4, 5.0), 0.05))
	Pegavel.criar(self, "curativo", _em(POSTO + Vector2(2.3, -2.2), 0.08))
	for q: Vector2 in [Vector2(-22, -6), Vector2(20, -12), Vector2(-26, -40), Vector2(22, -44), Vector2(-4, -62)]:
		Pegavel.criar(self, "pedra", _em(q, 0.05))
	Missoes.achar(missao)
	Missoes.seguida = missao
	repor()

# ---------- montagem ----------

## A hora antes do sol: luz fria de um lado so, e neve fina.
func _madrugada() -> void:
	_noite()
	_amb.ambient_light_color = Color(0.40, 0.50, 0.62)
	_amb.ambient_light_energy = 1.5
	_amb.fog_density = 0.0140
	_amb.fog_light_color = Color(0.125, 0.185, 0.225)
	_amb.volumetric_fog_density = 0.014
	_amb.volumetric_fog_albedo = Color(0.62, 0.74, 0.84)
	_volume_nevoa(Vector3(meia * 2, 40, z_sul - z_norte), Vector3(0, 16, (z_sul + z_norte) / 2), 0.045, 14.0, 0.0, Color(0.62, 0.74, 0.84))
	_montanhas([[330.0, 95.0, 0.0], [600.0, 190.0, 10.0], [950.0, 330.0, 30.0]], Color(0.13, 0.20, 0.245), Color(0.035, 0.055, 0.070), 16)

func _cair_neve() -> void:
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(16, 1, 16)
	p.direction = Vector3(1, -0.7, 0.2)
	p.spread = 14.0
	p.initial_velocity_min = 1.8
	p.initial_velocity_max = 3.6
	p.gravity = Vector3(0.2, -0.35, 0)
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.7
	p.scale_min = 0.5
	p.scale_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.72, 0.82, 0.90, 0.75)
	var gr := Gradient.new()
	gr.set_color(0, Color.WHITE)
	gr.set_color(1, Color(1, 1, 1, 0))
	var tx := GradientTexture2D.new()                 # floco redondo, de borda macia
	tx.gradient = gr
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(0.5, 0.0)
	tx.width = 32
	tx.height = 32
	m.albedo_texture = tx
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.6
	m.distance_fade_max_distance = 1.8
	q.material = m
	_neve.process_material = p
	_neve.draw_pass_1 = q
	_neve.amount = 1100
	_neve.lifetime = 5.0
	_neve.preprocess = 5.0
	_neve.visibility_aabb = AABB(Vector3(-24, -14, -24), Vector3(48, 28, 48))
	_neve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_neve)

func _livre(q: Vector2, folga: float) -> bool:
	return (LUGAR + [POSTO, ORIGEM, COMECO] as Array[Vector2]).all(func(p: Vector2) -> bool: return p.distance_to(q) > folga) and not (absf(q.x) < 4.0 and q.y > 8.0)

func _rochas() -> void:
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var postas: Array[Vector2] = []
	for k in 900:                                     # as grandes: tapam a vista dele
		if postas.size() >= 42:
			break
		var q := Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-100, 46))
		if not _livre(q, 9.0) or postas.any(func(p: Vector2) -> bool: return p.distance_to(q) < 9.0):
			continue
		postas.append(q)
		var e := _rng.randf_range(0.9, 1.4)
		var n := Kit.modelo("pedra2" if k % 3 else "pedra1")
		n.scale = Vector3(e, e * _rng.randf_range(0.95, 1.3), e * 0.85)
		n.position = _em(q, -0.3)
		n.rotation.y = _rng.randf() * TAU
		add_child(n)
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(2.6 * e, 2.4 * e, 1.9 * e)
		f.shape = s
		f.position = _em(q, 0.9 * e)
		f.rotation.y = n.rotation.y
		corpo.add_child(f)
		_obstaculo(q.x, q.y, 1.4 * e)
	var soltas := {"pedra1": [], "pedra2": []}
	for i in 520:
		var x := _rng.randf_range(-96, 96)
		var z := _rng.randf_range(-136, 80)
		if absf(x) < 67 and z > -107 and z < 55:
			continue
		soltas["pedra1" if i % 2 else "pedra2"].append(_tr(x, z, _rng.randf_range(0.6, 2.4), 0.6, 0.4))
	for a: String in soltas:
		_espalhar(a, soltas[a])
	var miudas := []
	var capim := []
	for i in 1700:
		var q := Vector2(_rng.randf_range(-64, 64), _rng.randf_range(-104, 52))
		if not _livre(q, 3.5):
			continue
		if i % 4 == 0:
			miudas.append(_tr(q.x, q.y, _rng.randf_range(0.04, 0.13), 0.02, 0.5))
		elif _r.get_noise_2d(q.x * 5, q.y * 5) > 0.05:
			capim.append(_tr(q.x, q.y, _rng.randf_range(0.18, 0.40)))
	_espalhar("pedra1", miudas, 40.0, false)
	_espalhar("capim", capim, 34.0, false, Color(1.5, 1.35, 1.0))

func _posto() -> void:
	var g := l._grupo(POSTO)
	var par := Sala.velho("concreto")
	var ferro := Sala.velho("metal")
	var escuro := Sala.velho("escuro")
	l._bloco(g, Vector3(0, -0.12, 0), Vector3(8.0, 0.3, 6.2), par)
	l._muro(g, Vector2(-3.6, 2.7), Vector2(3.6, 2.7), 2.8, par, [[3.6, 1.9, 0.0, 2.2]])
	l._muro(g, Vector2(3.6, -2.7), Vector2(-3.6, -2.7), 2.8, par, [[1.5, 1.9, 0.0, 2.2], [4.9, 2.4, 1.1, 1.9]])
	l._muro(g, Vector2(3.6, 2.7), Vector2(3.6, -2.7), 2.8, par)
	l._muro(g, Vector2(-3.6, -2.7), Vector2(-3.6, 2.7), 2.8, par)
	l._bloco(g, Vector3(0, 2.9, 0), Vector3(8.0, 0.22, 6.2), par)
	l._bloco(g, Vector3(0, 3.06, 0), Vector3(7.8, 0.14, 6.0), l._cor(Color(0.62, 0.70, 0.78), 0.0, 0.95), false)
	_obstaculo(POSTO.x, POSTO.y, 4.6)
	# por fora: a antena de receber e a luz da porta
	l._roda(g, Vector3(2.8, 5.2, 1.6), 0.05, 4.4, ferro)
	for k in 4:
		l._bloco(g, Vector3(2.8, 5.2 + k * 0.6, 1.6), Vector3(1.5 - k * 0.25, 0.04, 0.04), ferro, false)
	l._bola(g, Vector3(1.0, 2.45, 2.92), 0.08, l._cor(Color(1, 0.7, 0.35), 4.0))
	l._luz(g, Vector3(1.0, 2.4, 3.4), Color(1, 0.66, 0.34), 2.6, 11.0)
	l._placa(g, tr("POSTO DE ESCUTA"), Vector3(0, 2.5, 2.81), 0.0035, Color(0.85, 0.82, 0.70))
	# o receptor, na parede do leste
	l._bloco(g, Vector3(3.1, 0.42, 0), Vector3(0.8, 0.85, 2.6), ferro)
	l._bloco(g, Vector3(3.25, 1.25, 0), Vector3(0.45, 0.8, 2.2), escuro, false)
	for k in 10:
		l._bola(g, Vector3(3.0, 1.5 - 0.16 * (k % 2), -0.9 + 0.2 * k), 0.025, _acesa if k % 3 else _boa)
	for k in 4:
		l._roda(g, Vector3(3.01, 1.08, -0.75 + k * 0.5), 0.07, 0.06, ferro).rotation.z = PI / 2
	l._luz(g, Vector3(1.4, 2.3, 0), Color(1, 0.72, 0.42), 1.8, 7.0)
	receptor = l._ponto(g, Vector3(2.7, 1.1, 0), "Ligar o receptor", 1.5, 2.2)
	receptor.usado.connect(_ligar)
	# o mapa, na parede do oeste
	var b := Node3D.new()
	b.position = Vector3(-3.46, 1.5, 0)
	b.rotation.y = PI / 2
	g.add_child(b)
	l._bloco(b, Vector3.ZERO, Vector3(1.75, 1.95, 0.04), Sala.velho("madeira"), false)
	l._bloco(b, Vector3(0, 0, 0.025), Vector3(1.6, 1.8, 0.01), l._cor(Color(0.60, 0.54, 0.40), 0.0, 1.0), false)
	var traco := l._cor(Color(0.35, 0.28, 0.18), 0.0, 1.0)
	for k in 5:
		l._bloco(b, Vector3(-0.6 + k * 0.3, 0, 0.036), Vector3(0.005, 1.7, 0.004), traco, false)
		l._bloco(b, Vector3(0, -0.7 + k * 0.35, 0.036), Vector3(1.5, 0.005, 0.004), traco, false)
	var fio := l._cor(Color(0.75, 0.08, 0.05), 0.5, 0.8)
	l._bola(b, _no_mapa(POSTO), 0.022, l._cor(Color(0.1, 0.1, 0.1)))
	for i in 3:
		var de := _no_mapa(LUGAR[i])
		var ate := _no_mapa(ORIGEM)
		l._bola(b, de, 0.028, l._cor(Color(0.15, 0.25, 0.4)))
		l._placa(b, tr(NOME[i]), de + Vector3(0, -0.085, 0.006), 0.0011, Color(0.12, 0.09, 0.05))
		var v := (ate - de) * 1.18
		_linhas.append(l._bloco(b, de + v / 2 + Vector3(0, 0, 0.012), Vector3(v.length(), 0.009, 0.006), fio, false, Vector3(0, 0, atan2(v.y, v.x))))
	_cruz = Node3D.new()
	_cruz.position = _no_mapa(ORIGEM) + Vector3(0, 0, 0.02)
	b.add_child(_cruz)
	var t := TorusMesh.new()
	t.inner_radius = 0.055
	t.outer_radius = 0.068
	l._malha(_cruz, t, Vector3.ZERO, fio, Vector3(PI / 2, 0, 0))
	quadro = l._ponto(g, Vector3(-3.1, 1.4, 0), "Ver onde as linhas se cruzam", 0.0, 2.8)
	quadro.usado.connect(_ver)
	l._modelo(g, "Caixote", Vector3(-2.9, 0.03, 2.0), Vector3(0, 0.2, 0), 0.7)

func _no_mapa(q: Vector2) -> Vector3:
	return Vector3(q.x * 0.0112, -(q.y + 40.0) * 0.0135, 0.04)

## Um prato de 8 m: superficie curva, dos dois lados.
func _concha(raio: float, fundo: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var na := 40
	var nr := 7
	for j in nr + 1:
		for k in na + 1:
			var a := TAU * k / na
			var r := raio * j / nr
			st.set_uv(Vector2(cos(a) * r, sin(a) * r) * 0.2)
			st.add_vertex(Vector3(cos(a) * r, sin(a) * r, -fundo * pow(float(j) / nr, 2)))
	for j in nr:
		for k in na:
			var a := j * (na + 1) + k
			for q: int in [a, a + 1, a + na + 1, a + 1, a + na + 2, a + na + 1]:
				st.add_index(q)
	st.generate_normals()
	return st.commit()

func _antena(i: int) -> void:
	var g := l._grupo(LUGAR[i])
	var par := Sala.velho("concreto")
	var ferro := Sala.velho("metal")
	var branco := l._cor(Color(0.42, 0.45, 0.46), 0.0, 0.75)
	branco.cull_mode = BaseMaterial3D.CULL_DISABLED
	l._bloco(g, Vector3(0, 0.5, 0), Vector3(3.2, 1.8, 3.2), par)
	l._roda(g, Vector3(0, 3.0, 0), 0.75, 3.4, ferro, 0.5)
	_obstaculo(LUGAR[i].x, LUGAR[i].y, 2.6)
	var p := Node3D.new()
	p.position.y = 4.9
	g.add_child(p)
	l._bloco(p, Vector3(0, -0.2, 0.2), Vector3(1.5, 1.2, 1.2), ferro, false)
	var c := Node3D.new()                             # inclina junto com o prato
	c.position = Vector3(0, 0.3, -0.5)
	p.add_child(c)
	l._malha(c, _concha(4.0, 1.25), Vector3.ZERO, branco)
	for k in 12:                                      # nervuras das costas
		var a := TAU * k / 12
		l._bloco(c, Vector3(cos(a) * 2.0, sin(a) * 2.0, -0.12), Vector3(3.8, 0.06, 0.26), ferro, false, Vector3(0, 0, a))
	for k in 3:
		var a := TAU * k / 3 + PI / 2
		var de := Vector3(cos(a) * 3.3, sin(a) * 3.3, -0.85)
		var ate := Vector3(0, 0, -2.9)
		var h := l._roda(c, (de + ate) / 2, 0.035, de.distance_to(ate), ferro)
		h.basis = Basis(Quaternion(Vector3.UP, (ate - de).normalized()))
	l._roda(c, Vector3(0, 0, -2.9), 0.22, 0.5, ferro).rotation.x = PI / 2
	_pratos.append(p)
	var lz := l._luz(g, Vector3(0, 9.6, 0), Color(1, 0.12, 0.06), 3.0, 14.0)
	_pisca.append(lz)
	l._roda(g, Vector3(0, 7.2, 0.9), 0.04, 5.0, ferro)
	l._bola(g, Vector3(0, 9.75, 0.9), 0.12, l._cor(Color(1, 0.12, 0.06), 4.0))
	# a caixa da manivela, virada para o sul: cinco luzes contam quanto da voz chega
	l._bloco(g, Vector3(0, 0.95, 1.85), Vector3(1.0, 1.1, 0.5), ferro)
	l._placa(g, tr(NOME[i]), Vector3(0, 1.36, 2.11), 0.0022, Color(0.85, 0.82, 0.70))
	var lista := []
	for k in 5:
		lista.append(l._bola(g, Vector3(-0.32 + k * 0.16, 1.16, 2.11), 0.045, _apagada))
	_luzinhas.append(lista)
	var roda := TorusMesh.new()
	roda.inner_radius = 0.17
	roda.outer_radius = 0.21
	l._malha(g, roda, Vector3(0, 0.84, 2.2), l._cor(Color(0.62, 0.10, 0.06), 0.1, 0.6), Vector3(PI / 2, 0, 0))
	l._luz(g, Vector3(0, 1.9, 2.8), Color(1, 0.68, 0.38), 1.5, 6.0)
	var m := l._ponto(g, Vector3(0, 1.1, 2.2), "Girar a antena", 0.0, 2.4)
	m.usado.connect(pegar_manivela.bind(i))
	manivelas.append(m)
	# o alto-falante, em um poste ao lado
	l._roda(g, Vector3(3.0, 1.5, 1.4), 0.06, 3.2, ferro)
	l._roda(g, Vector3(3.0, 3.0, 1.7), 0.32, 0.6, ferro, 0.08).rotation.x = -PI / 2
	l._bloco(g, Vector3(3.0, 1.2, 1.5), Vector3(0.3, 0.4, 0.2), ferro, false)
	var f := l._ponto(g, Vector3(3.0, 1.2, 1.7), "Ligar o alto-falante", 0.0, 1.7)
	f.usado.connect(tocar.bind(i, 22.0))
	falantes.append(f)
	var v := Kit.fonte3d(g, 130, 8)
	v.position = Vector3(3.0, 3.0, 1.7)
	v.stream = Kit.som("radio_lia")
	_vozes.append(v)

func _o_gelo() -> void:
	_gelos = l._grupo(LUGAR[NORTE])
	var m := l._cor(Color(0.52, 0.72, 0.85, 0.62), 0.0, 0.12)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	l._bloco(_gelos, Vector3(0, 0.98, 2.16), Vector3(1.12, 1.16, 0.26), m, false, Vector3(0.03, 0.02, 0.02))      # a crosta por cima da manivela
	l._bloco(_gelos, Vector3(-0.3, 0.62, 2.24), Vector3(0.5, 0.8, 0.24), m, false, Vector3(-0.08, 0.2, 0.12))
	l._bloco(_gelos, Vector3(0.34, 0.8, 2.22), Vector3(0.42, 0.9, 0.22), m, false, Vector3(0.05, -0.25, -0.1))
	for k in 13:                                      # escorre da beirada da caixa
		var h := _rng.randf_range(0.35, 1.0)
		l._roda(_gelos, Vector3(-0.6 + k * 0.1, 1.55 - h / 2, 2.12 + _rng.randf_range(0.0, 0.16)), 0.012, h, m, 0.085)
	for k in 11:                                      # pingos de gelo no eixo
		var a := TAU * k / 11
		var h := _rng.randf_range(0.4, 1.3)
		l._roda(_gelos, Vector3(cos(a) * 0.85, 4.3 - h / 2, sin(a) * 0.85), 0.02, h, m, 0.11)
	gelo = l._ponto(_gelos, Vector3(0, 1.1, 2.3), "Quebrar o gelo", 7.0, 2.5)
	gelo.girou.connect(func() -> void:
		davi._tocar(Kit.som("pedra_bate"), -8, _rng.randf_range(1.2, 1.5))
		Ruido.emitir(davi.global_position, 9.0))
	gelo.usado.connect(_descongelar)

## O fogo derrete sem barulho.
func _calor(pos: Vector3, _alcance: float, som: String) -> void:
	if som == "fogo" and not pronta(3) and Vector2(pos.x, pos.z).distance_to(LUGAR[NORTE] + Vector2(0, 2)) < 6.0:
		_descongelar()

func _descongelar() -> void:
	if pronta(3):
		return
	prontas |= 8
	davi._tocar(Kit.som("gelo_quebra"), -3, 1)
	_acertar(Missoes.passo[missao])

## O respiro: um poco de concreto no chao, com grade, dentro de uma roda de pedras. Sai ar quente dele.
func _respiro() -> void:
	var g := l._grupo(ORIGEM)
	var par := Sala.velho("concreto")
	var ferro := Sala.velho("metal")
	for k in 12:
		var a := TAU * k / 12
		l._bloco(g, Vector3(cos(a) * 1.5, 0.2, sin(a) * 1.5), Vector3(0.35, 0.9, 0.84), par, true, Vector3(0, -a, 0))
	l._roda(g, Vector3(0, 0.05, 0), 1.45, 0.1, l._cor(Color(0.004, 0.004, 0.005), 0.0, 1.0))
	for k in 9:
		var x := -1.2 + k * 0.3
		l._bloco(g, Vector3(x, 0.55, 0), Vector3(0.05, 0.05, 2.0 * sqrt(1.9 - x * x)), ferro, false)
	l._bloco(g, Vector3(0, 0.58, 0), Vector3(2.7, 0.04, 0.08), ferro, false)
	_obstaculo(ORIGEM.x, ORIGEM.y, 1.9)
	for k in 9:
		if k in [2, 3]:                                # a abertura, para o sul
			continue
		var a := TAU * k / 9
		var q := ORIGEM + Vector2(cos(a), sin(a)) * 6.0
		var n := Kit.modelo("pedra1" if k % 2 else "pedra2")
		n.scale = Vector3(1.0, 1.5 + 0.5 * sin(k * 3.0), 0.9)
		n.position = _em(q, -0.4)
		n.rotation.y = k * 1.3
		add_child(n)
		_obstaculo(q.x, q.y, 1.6)
		var f := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 1.5
		f.shape = s
		var corpo := StaticBody3D.new()
		corpo.position = _em(q, 0.8)
		corpo.add_child(f)
		add_child(corpo)
	_volume_nevoa(Vector3(5, 7, 5), _em(ORIGEM, 2.6), 0.5, 5.0, altura(ORIGEM.x, ORIGEM.y), Color(0.75, 0.80, 0.82))
	l._placa(g, "G-0", Vector3(0, 0.3, 1.69), 0.0035, Color(0.70, 0.62, 0.30))
	l._luz(g, Vector3(0, 1.4, 0), Color(0.75, 0.30, 0.18), 1.3, 6.5)
	grade = l._ponto(g, Vector3(0, 0.8, 1.2), "Encostar o rádio na grade", 1.5, 2.4)
	grade.usado.connect(_falar_com_ela)

# ---------- a missao ----------

func guardar() -> void:
	super()
	if Missoes.partida.get("cena", -1) == numero:
		var p: Dictionary = Missoes.partida.duplicate()
		p["prontas"] = prontas
		Missoes.guardar_partida(p)

func continuar(e: Dictionary) -> void:
	prontas = e.get("prontas", 0)
	super(e)

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	soltar()
	eventos.erase("saida")
	_t = 0.0
	# sem o registro de quais, valem as primeiras
	var quantas := clampi(s - 1, 0, 3)
	var tem := range(3).filter(func(i: int) -> bool: return pronta(i)).size()
	if tem != quantas:
		prontas = prontas & 8 | [0, 1, 3, 7][quantas]
	if pronta(NORTE):
		prontas |= 8
	for i in 3:
		toca[i] = 0.0
		_vozes[i].stop()
		grau[i] = 0.0 if pronta(i) else TORTA[i]
		_por_prato(i)
	_iara.visible = false
	_acertar(s)
	bicho.recolher()
	if s <= 5:
		var longe := 0
		for k in ROTA.size():
			if seguro.distance_to(Vector2(ROTA[k][0], ROTA[k][1])) > seguro.distance_to(Vector2(ROTA[longe][0], ROTA[longe][1])):
				longe = k
		bicho.comecar(ROTA, longe)
		bicho.acordar(davi.global_position)

func _acertar(s: int) -> void:
	receptor.ativo = s == 0
	quadro.ativo = s == 4
	grade.ativo = s == 5
	gelo.ativo = s in [1, 2, 3] and not pronta(3)
	_gelos.visible = not pronta(3)
	for i in 3:
		manivelas[i].ativo = s in [1, 2, 3] and not pronta(i) and girando != i and (i != NORTE or pronta(3))
		falantes[i].ativo = pronta(i) and toca[i] <= 0 and s < 6
		_linhas[i].visible = pronta(i)
		_mostrar(i)
	_cruz.visible = s >= 5

## Quanto da voz chega, de 0 a 1.
func sinal(i: int) -> float:
	var e: float = absf(grau[i])
	var s := pow(clampf(1.0 - e / 75.0, 0.0, 1.0), 1.4) * 0.95
	if i == 1:
		s = maxf(s, 0.58 * clampf(1.0 - absf(grau[i] - ECO) / 26.0, 0.0, 1.0))
	return 1.0 if e <= CERTO else minf(s, 0.80)

func _luzes(i: int) -> int:
	return 5 if absf(grau[i]) <= CERTO else mini(4, ceili(sinal(i) * 5.0))

func _mostrar(i: int) -> void:
	var n := 5 if pronta(i) else _luzes(i) if girando == i else 0
	for k in 5:
		_luzinhas[i][k].material_override = (_boa if n == 5 else _acesa) if k < n else _apagada
	_pisca[i].light_color = Color(0.2, 1.0, 0.4) if pronta(i) else Color(1, 0.12, 0.06)

func _por_prato(i: int) -> void:
	_pratos[i].rotation.y = _certo(i) + deg_to_rad(grau[i])
	(_pratos[i].get_child(1) as Node3D).rotation.x = -0.20 if pronta(i) else 0.22

func folha() -> Dictionary:
	return {"area": Rect2(-meia * 0.8, z_norte + 12, meia * 1.6, z_sul - z_norte - 18), "mato": 110, "marcas": [["Posto", POSTO]]}

func alvo(id: String) -> Vector2:
	if id == Gelo.MISSAO and Missoes.achada(id) and not Missoes.feita(id):
		return Gelo.ONDE
	if id != missao:
		return Vector2.INF
	var s: int = Missoes.passo[missao]
	if s == 0:
		return POSTO + Vector2(2.4, 0)
	if s <= 3:
		var p := Vector2(davi.global_position.x, davi.global_position.z)
		var melhor := Vector2.INF
		for i in 3:
			var q := LUGAR[i] + Vector2(0, 3.2)
			if not pronta(i) and (melhor == Vector2.INF or p.distance_to(q) < p.distance_to(melhor)):
				melhor = q
		return melhor
	return POSTO + Vector2(-2.6, 0) if s == 4 else ORIGEM + Vector2(0, 2.4)

func em_perigo() -> bool:
	return bicho != null and bicho.cacando()

func _ligar() -> void:
	if not Missoes.avancar(missao, 0):
		return
	davi._tocar(Kit.som("registro_linhas"), -3, 1)
	abrigar(POSTO + Vector2(0.5, 0))
	_acertar(1)
	var esta := _cena
	legenda.emit("[registro] — Uma antena só diz a direção.", 3.6)
	await _esperar(3.9)
	if esta != _cena or not is_inside_tree():
		return
	legenda.emit("[registro] — Três antenas dizem o lugar.", 3.6)
	await _esperar(4.2)
	if esta == _cena and is_inside_tree():
		_dizer("isca", "Lá fora tem um Carnotauro, e girar a antena faz barulho.", 5.0)

func pegar_manivela(i: int) -> void:
	if girando >= 0 or pronta(i):
		return
	girando = i
	_parado = 0.0
	_pegou = 0.0
	manivelas[i].ativo = false
	davi.set_physics_process(false)
	davi.mov.vel = Vector2.ZERO
	davi.velocity = Vector3.ZERO
	_dizer("gira", Idioma.t("{A} e {D} giram. Shift gira rápido, mas range.\nPare quando as cinco luzes ficarem verdes. E solta."), 7.0)

func soltar() -> void:
	if girando < 0:
		return
	girando = -1
	_chiado.volume_db = -80
	_limpa.volume_db = -80
	if davi and not davi.morto:
		davi.set_physics_process(true)
	_acertar(Missoes.passo[missao])

func _sintonizar(dt: float) -> void:
	var i := girando
	davi._ferimentos(dt)                              # com a fisica dele parada, isto nao correria
	if girando < 0:
		return
	_pegou += dt
	if davi.controle and _pegou > 0.35 and (Input.is_action_just_pressed("pegar") or Input.is_action_just_pressed("tras")):
		soltar()
		return
	var quer := Input.get_axis("direita", "esquerda") if davi.controle else 0.0
	if absf(quer) > 0.1:
		var corre := Input.is_action_pressed("correr")
		grau[i] = wrapf(grau[i] + quer * (RAPIDO if corre else LENTO) * dt, -180.0, 180.0)
		_parado = 0.0
		_range -= dt
		if _range <= 0:
			_range = 0.5
			_motor.pitch_scale = _rng.randf_range(0.95, 1.05) * (1.25 if corre else 0.8)
			_motor.volume_db = -4 if corre else -15
			_motor.play()
			Ruido.emitir(davi.global_position, 14.0 if corre else 4.0)
		_por_prato(i)
	else:
		_parado += dt
	var s := sinal(i)
	_limpa.volume_db = linear_to_db(maxf(0.0001, s * s * 0.55))
	_chiado.volume_db = linear_to_db(maxf(0.0001, (1.0 - s) * 0.22 + (0.0 if s >= 1.0 else 0.03)))
	_mostrar(i)
	if i == 1 and _luzes(i) == 3 and absf(grau[i] - ECO) < 6 and _parado > 1.0:
		_dizer("eco", "Três luzes e não passa disso. É só um eco no paredão.", 4.5)
	if absf(grau[i]) <= CERTO and _parado > 1.0:
		_achou(i)

func _achou(i: int) -> void:
	var s: int = Missoes.passo[missao]
	prontas |= 1 << i
	girando = i                                       # soltar() ainda precisa valer
	soltar()
	Missoes.avancar(missao, s)
	grau[i] = 0.0
	davi._tocar(Kit.som("corrente"), -8, 0.8)
	_pratos[i].rotation.y = _certo(i)
	var c: Node3D = _pratos[i].get_child(1)
	create_tween().tween_property(c, "rotation:x", -0.20, 2.5).set_trans(Tween.TRANS_SINE)
	abrigar(LUGAR[i] + Vector2(0, 3.4))
	tocar(i, 16.0)
	_acertar(s + 1)
	var esta := _cena
	if s == 1:
		legenda.emit("DAVI — O prato desceu sozinho. Está apontando para o chão.", 4.5)
		await _esperar(4.7)
		if esta == _cena and is_inside_tree():
			legenda.emit("A voz saiu no alto-falante, e o Carnotauro vem atrás dela. Saia daí!", 5.0)
	elif s == 2:
		legenda.emit("Os alto-falantes servem de isca. Ele sempre vai até a voz.", 5.0)
	else:
		legenda.emit("Três linhas. Volte ao posto e olhe o mapa.", 5.0)

## A voz no alto-falante: o Carnotauro larga o que faz e vai ate ela.
func tocar(i: int, tempo: float) -> void:
	for k in 3:
		toca[k] = 0.0
		_vozes[k].stop()
	toca[i] = tempo
	_fala[i] = 0.0
	_acertar(Missoes.passo[missao])

func _alto_falantes(dt: float) -> void:
	for i in 3:
		if toca[i] <= 0:
			continue
		toca[i] -= dt
		_fala[i] -= dt
		if _fala[i] <= 0:
			_fala[i] = 4.8
			_vozes[i].play()
			Ruido.distrair(_vozes[i].global_position, 60.0, "voz")
		if toca[i] <= 0:
			_vozes[i].stop()
			_acertar(Missoes.passo[missao])
	if bicho.ativo and bicho.estado == Predador.CURIOSO and bicho.distraido > 0 and bicho.destino != Vector3.INF:
		bicho.vel = 5.0

func _ver() -> void:
	if not Missoes.avancar(missao, 4):
		return
	davi._tocar(Kit.som("pagina"), -4, 1)
	abrigar(POSTO + Vector2(0.5, 0))
	_acertar(5)
	var esta := _cena
	legenda.emit("DAVI — As três se cruzam aqui. Mas aqui não tem nada.", 4.5)
	await _esperar(4.8)
	if esta == _cena and is_inside_tree():
		legenda.emit("DAVI — Nada em cima da terra.", 4.0)

## Ela responde. Uma gravacao nao saberia repetir o que ele acabou de dizer.
func _falar_com_ela() -> void:
	if not Missoes.avancar(missao, 5):
		return
	_acertar(6)
	eventos["saida"] = true
	bicho.recolher()
	for i in 3:
		toca[i] = 0.0
		_vozes[i].stop()
	var esta := _cena
	var fala := func(som: String, db: float, texto: String, s: float) -> bool:
		if esta != _cena or not is_inside_tree():
			return false
		if som != "":
			davi._tocar(Kit.som(som), db, 1)
		if texto != "":
			legenda.emit(texto, s)
		await _esperar(s + 0.3)
		return esta == _cena and is_inside_tree()
	for q: Array in [
		["radio_lia", -7, "— Davi. Eu estou aqui embaixo. Vem me buscar.", 4.6],
		["", 0, "DAVI — Lia? Sou eu. Eu cheguei.", 3.4],
		["", 0, "A voz para no meio da frase.", 3.6],
		["eco_cheguei", 0, "[lá embaixo] — Lia? Sou eu. Eu cheguei.", 4.4],
		["", 0, "DAVI — Isso não é uma gravação.", 3.4],
		["", 0, "DAVI — Quem é você?", 2.8],
		["eco_quem", 0, "[lá embaixo] — Quem é você?", 3.6],
		["respiro", 0, "Alguma coisa respira, logo abaixo da grade.", 4.0]]:
		if not await fala.call(q[0], q[1], q[2], q[3]):
			return
	var p := davi.global_position
	_iara.colocar(_em(ORIGEM + Vector2(-1.5, 12.5)), p)
	_iara.visible = true
	_iara.ir(_em(ORIGEM + Vector2(-0.6, 6.4)), 1.5)
	for q: Array in [
		["iara_sai", 0, "IARA — Sai daí. Devagar. Ela escuta.", 4.0],
		["", 0, "DAVI — Ela quem?", 2.6],
		["iara_contar", 0, "IARA — Vem comigo. Eu devia ter contado antes.", 4.6]]:
		if not await fala.call(q[0], q[1], q[2], q[3]):
			return
	Missoes.avancar(missao, 6)
	Missoes.achar("abrigo")
	eventos["fim"] = true
	terminou.emit()

func renascer() -> void:
	girando = -1
	super()

func _process(_dt: float) -> void:
	for i in 3:
		_pisca[i].light_energy = 3.0 if pronta(i) or fmod(_t + i * 0.4, 1.6) < 0.8 else 0.2
	if davi:
		_neve.global_position = davi.global_position + Vector3(-4, 7, 0)

func _physics_process(dt: float) -> void:
	_t += dt
	_alto_falantes(dt)
	if girando >= 0:
		if davi.morto:
			girando = -1
			_chiado.volume_db = -80
			_limpa.volume_db = -80
		else:
			_sintonizar(dt)
	if davi.morto:
		return
	var s: int = Missoes.passo[missao]
	var q := Vector2(davi.global_position.x, davi.global_position.z)
	bicho.sossego = _no_posto(davi.global_position)
	if s == 0 and _t > 3.0:
		_dizer("chega", "Três antenas viradas cada uma para um lado. E uma luz acesa.", 5.0)
	if not pronta(3) and s in [1, 2, 3] and q.distance_to(LUGAR[NORTE]) < 9.0:
		_dizer("gelo", "O gelo prendeu esta antena. O fogo do sinalizador derrete.\nNa pedra também quebra, mas demora e faz barulho.", 6.5)
	if s == 5 and q.distance_to(ORIGEM) < 13.0:
		_dizer("respiro", "Um poço no meio das pedras. Sai ar quente de lá.", 5.0)
	_bate -= dt
	if em_perigo() and _bate <= 0:
		_bate = 0.8
		_coracao.play()
