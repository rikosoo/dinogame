class_name Represa
extends Obra
## Missao O Que a Represa Esconde: a casa de forca, entre a drenagem e a montanha.
## Maquina ligada faz barulho e luz: o Carnotauro nao ouve, mas enxerga. Desligada, ele nao enxerga, mas ouve cada passo.
## Tres maquinas abrem o comando; a quinta, fora da planta, manda nas comportas. Fechadas, tudo para,
## e ele tem de voltar no silencio e chamar o elevador, que faz barulho.

enum {RONDA, OUVIR, MIRA, INVESTE, TONTO}

const MISSAO := "represa"
const SALAO := Rect2(-13, -56, 26, 64)
const TETO_S := 12.0
const EIXOS := [-6.0, -20.0, -34.0, -48.0]        # z das quatro maquinas da planta
const RAIO := 3.3
const COBRE := 13.0                              # ate onde o barulho de uma maquina tapa o resto
const PORTA_X := -7.0                            # entrada de servico, no sul
const COMANDO := Rect2(-10, -69, 14, 13)
const CIMA := 4.2
const FUNDO := -6.0
const QUINTA := Vector2(-1.0, -95.0)
const GRUTA := Rect2(-11, -106, 20, 23)
const CABINE := Vector2(9.7, 6.2)                # elevador, embaixo
const TOPO := Vector2(-30.0, -128.2)             # e em cima
const CRISTA := 100.0
const LEITO := 87.0
const PORTAO := Vector2(37.0, -133.5)
const ESPERA := 16.0                             # quanto o elevador demora
const RONDAS := [Vector2(-9.5, 0.5), Vector2(9.0, -0.6), Vector2(11.0, -13.0), Vector2(5.6, -20.0), Vector2(11.0, -27.0), Vector2(11.0, -41.0), Vector2(6.0, -53.5), Vector2(-6.0, -53.5), Vector2(-11.0, -41.0), Vector2(-5.6, -34.0), Vector2(-11.0, -27.0), Vector2(-11.0, -13.0)]
const REGRA := "Máquina desligada: ele ouve cada passo. Máquina ligada: ele enxerga você.\nEle corre reto. Ponha uma máquina no meio e saia de lado."

var chaves: Array[Ponto] = []
var fita: Ponto
var volante: Ponto
var chamar: Ponto
var refletor: Ponto
var portao: Ponto
var bicho: Vulto
var ligada := [false, false, false]
var modo := RONDA
var elevador := -1.0                             # segundos ate ele chegar; 0 e aqui
var _giros: Array[Node3D] = []
var _giro := [0.0, 0.0, 0.0, 0.0, 1.0]
var _luzes := []                                 # por maquina: [luzes, lampadas]
var _loops: Array[AudioStreamPlayer3D] = []
var _sinais := []
var _focos: Array[SpotLight3D] = []
var _quedas: Array[MeshInstance3D] = []
var _queda: ShaderMaterial
var _chuva: GPUParticles3D
var _grade_a := AStarGrid2D.new()
var _pronto := false
var _rota: Array = []
var _isca := false
var _t_modo := 0.0
var _viu := 0.0
var _pausa := 0.0
var _rumo := Vector3.ZERO
var _pegou := false
var _ultimo := Vector3.ZERO
var _subindo := false
var _saiu := false
var _radio: AudioStreamPlayer
var _coracao: AudioStreamPlayer
var _som_chuva: AudioStreamPlayer
var _som_poco: AudioStreamPlayer3D
var _bate := 0.0

func passo() -> int:
	return Missoes.passo[MISSAO]

# ---------- o chao ----------

func altura(x: float, z: float) -> float:
	var q := Vector2(x, z)
	if z > -126.0 and z < -108.0 or z > 14.0:
		return super(x, z)
	if z >= -56.0:
		return 0.0
	if COMANDO.has_point(q):
		return CIMA
	if x < -10.0 and z > -70.0:
		return CIMA * clampf((-57.5 - z) / 8.5, 0.0, 1.0)
	if x > 4.0 and x < 7.2 and z > -83.0:
		return lerpf(CIMA, FUNDO, clampf((-69.5 - z) / 13.0, 0.0, 1.0))
	if z > -108.0:
		return FUNDO
	if z > -138.0:
		return CRISTA
	return super(x, z)

func _alt(x: float, z: float) -> float:
	if z > 12.0:
		return smoothstep(17.0, 27.0, absf(x)) * 9.0 + 0.10 * sin(x * 0.7) * sin(z * 0.5) * smoothstep(20.0, 24.0, z)
	if x > 40.0 and z < -110.0:                      # o ombro da montanha, onde a crista acaba
		return CRISTA + 1.0 + (x - 40.0) * 0.75 + 1.6 * sin(z * 0.31) * sin(x * 0.4) + 0.8 * sin(z * 0.9 + x)
	if z > -132.0:
		return -12.0
	var fundo := clampf((-z - 140.0) / 70.0, 0.0, 1.0)      # o leito do lago, subindo para longe e para os lados
	return LEITO + 1.1 * sin(x * 0.21 + 1.0) * sin(z * 0.17) + 0.35 * sin(x * 0.9) * sin(z * 0.8) + pow(fundo, 1.6) * 14.0 + smoothstep(30.0, 60.0, absf(x)) * 15.0

func piso(p: Vector3) -> Array:
	if p.z > 14.5:
		return ["Lama", 0.8]
	return ["Concreto", 1.0]

## O barulho de uma maquina ligada tapa os passos em volta dela.
func ruidoso(p: Vector3) -> bool:
	if GRUTA.has_point(Vector2(p.x, p.z)):
		return true
	for i in 3:
		if ligada[i] and Vector2(p.x, p.z - EIXOS[i]).length() < COBRE:
			return true
	return false

# ---------- montagem ----------

func _ready() -> void:
	numero = 41
	missao = MISSAO
	meia = 60.0
	z_sul = 50.0
	z_norte = -230.0
	seguro = Vector2(PORTA_X, 38)
	_rng.seed = 410
	_ambiente()
	var chao := ShaderMaterial.new()
	chao.shader = load("res://scripts/chao_vale.gdshader")
	chao.set_shader_parameter("grama", load("res://texturas/mato.png"))
	chao.set_shader_parameter("rocha", load("res://texturas/concreto.png"))
	chao.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	chao.set_shader_parameter("penhasco", 1.0)
	_malha_do_chao(chao, func(_x: float, z: float) -> Color: return Color(1.15, 0.62, 0.55, 0.0) if z < -120.0 else Color(0.60, 0.66, 0.60, 0.5))
	_montar_pecas()
	_patio()
	_por_salao()
	for i in 4:
		_por_maquina(i)
	_comando()
	_gruta()
	_elevador()
	_jaulas()
	_crista()
	_criar_davi(seguro, 0.0)
	_corpos()
	_criar_bicho()
	_radio = Kit.fonte(self, "rep_1", -3)
	_coracao = Kit.fonte(self, "coracao", -20)
	_som_chuva = Kit.fonte(self, "che_agua_loop", -12)
	_som_chuva.play()
	Kit.fonte(self, "gotas_loop", -24).play()
	Ruido.ouvido.connect(func(p: Vector3, a: float) -> void: _escutar(p, a, false))
	Ruido.distracao.connect(func(p: Vector3, a: float, _s: String) -> void: _escutar(p, a, true))
	Missoes.achar(MISSAO)
	Missoes.seguida = MISSAO
	repor()
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_inside_tree():
		_fazer_grade()

func _ambiente() -> void:
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color(0.040, 0.054, 0.068)
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.36, 0.46, 0.52)
	_amb.ambient_light_energy = 0.8
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.fog_enabled = true
	_amb.fog_light_color = Color(0.036, 0.050, 0.062)
	_amb.fog_density = 0.010
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.6
	_amb.ssao_radius = 1.4
	_amb.ssao_intensity = 3.0
	_amb.adjustment_enabled = true
	_amb.adjustment_contrast = 1.07
	_amb.volumetric_fog_density = 0.012
	_amb.volumetric_fog_albedo = Color(0.62, 0.72, 0.76)
	var w := WorldEnvironment.new()
	w.environment = _amb
	add_child(w)
	var lua := DirectionalLight3D.new()
	lua.light_color = Color(0.56, 0.70, 0.86)
	lua.light_energy = 0.55
	lua.shadow_enabled = true
	lua.directional_shadow_max_distance = 110
	lua.look_at_from_position(Vector3(-22, 40, 26), Vector3.ZERO)
	add_child(lua)

## Chapa pintada, sem ferrugem: precisa aparecer de longe com pouca luz.
func _pintado(c: Color, lisa := 0.5) -> StandardMaterial3D:
	var m := l._cor(c, 0.03, lisa)
	m.metallic = 0.25
	return m

func _ferro(c: Color) -> Material:
	return Navio._lata(c)

## Do lado de fora: o patio, a fachada e a represa inteira por tras, com as comportas abertas.
func _patio() -> void:
	var con := _umido()
	var velho := Sala.velho("concreto")
	l._muro(l, Vector2(-14, 14), Vector2(14, 14), TETO_S + 1.0, velho, [[14.0 + PORTA_X, 1.7, 0.0, 2.5]])
	for x: float in [-13.4, -3.6, 0.9, 13.4]:
		l._bloco(l, Vector3(x, 6.6, 14.25), Vector3(0.7, 13.2, 0.7), velho)
	# o portao dos caminhoes, amassado de fora para dentro
	l._bloco(l, Vector3(7.2, 3.0, 14.16), Vector3(6.4, 6.0, 0.18), _ferro(Color(0.44, 0.40, 0.34)), false)
	for k in 11:
		l._bloco(l, Vector3(7.2, 0.35 + k * 0.54, 14.28), Vector3(6.4, 0.07, 0.08), Sala.velho("escuro"), false)
	l._placa(l, tr("CASA DE FORÇA"), Vector3(-1.3, 8.6, 14.62), 0.013, Color(0.80, 0.76, 0.62))
	l._placa(l, tr("QUATRO MÁQUINAS. LUZ PARA A ILHA INTEIRA."), Vector3(-1.3, 7.55, 14.62), 0.0048, Color(0.70, 0.68, 0.58))
	_lampada(Vector3(PORTA_X, 3.6, 14.4), Color(1.0, 0.66, 0.34), 4.2, 13.0, true)
	for k in 5:                                      # janelas altas, escuras
		l._bloco(l, Vector3(-10.4 + k * 5.2, 10.6, 14.12), Vector3(2.6, 1.5, 0.1), l._cor(Color(0.02, 0.03, 0.035), 0, 0.2), false)
	# canos que vem da represa e entram no predio
	for s: float in [-1.0, 1.0]:
		_tubo(Vector3(s * 17.5, 1.6, 30), Vector3(s * 17.5, 1.6, -10), 1.3, _ferro(Color(0.34, 0.42, 0.40)))
		for k in 4:
			l._bloco(l, Vector3(s * 17.5, 0.5, 27 - k * 8.0), Vector3(3.4, 1.2, 0.7), velho)
		_parede(Vector3(s * 16.0, 4, 28), Vector3(0.6, 10, 30))
	_parede(Vector3(0, 4, 45), Vector3(40, 12, 0.6))
	for k in 16:
		var t := l._roda(l, _em(Vector2(_rng.randf_range(-13, 13), _rng.randf_range(19, 43)), 0.06), _rng.randf_range(0.04, 0.10), _rng.randf_range(0.8, 2.6), Sala.velho("madeira"))
		t.rotation = Vector3(PI / 2, _rng.randf() * TAU, 0)
	var g := l._grupo(Vector2(3.6, 24), -0.5)
	l._bloco(g, Vector3(0, 1.45, 0.6), Vector3(2.1, 1.5, 3.8), _ferro(Color(0.72, 0.60, 0.24)))
	l._bloco(g, Vector3(0, 1.25, -2.2), Vector3(2.0, 1.7, 1.6), _ferro(Color(0.72, 0.60, 0.24)))
	l._bloco(g, Vector3(0, 1.72, -3.02), Vector3(1.7, 0.66, 0.05), l._cor(Color(0.02, 0.03, 0.035), 0, 0.15), false)
	for x: float in [-0.95, 0.95]:
		for z: float in [-2.2, 1.6]:
			var r := l._roda(g, Vector3(x, 0.45, z), 0.45, 0.3, Sala.velho("escuro"))
			r.rotation.z = PI / 2
	l._placa(g, tr("REPRESA"), Vector3(-1.07, 1.7, 0.6), 0.006, Color(0.15, 0.12, 0.08), Vector3(0, -PI / 2, 0))
	# a parede da represa, vista de baixo: sem nevoa, um vulto contra o ceu
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_color = Color(0.040, 0.052, 0.064)
	var claro := m.duplicate() as StandardMaterial3D
	claro.albedo_color = Color(0.056, 0.071, 0.085)
	_queda = ShaderMaterial.new()
	_queda.shader = load("res://scripts/queda.gdshader")
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.width = 256
	nt.height = 256
	var fn := FastNoiseLite.new()
	fn.frequency = 0.03
	nt.noise = fn
	_queda.set_shader_parameter("ruido", nt)
	_queda.set_shader_parameter("cor", Color(0.17, 0.22, 0.26))
	l._bloco(l, Vector3(0, CRISTA / 2 - 8, -127.6), Vector3(420, CRISTA + 14.0, 0.8), m, false)
	for k in 29:
		l._bloco(l, Vector3(-196 + k * 14.0, CRISTA / 2 - 8, -126.6), Vector3(2.0, CRISTA + 12.0, 1.6), claro, false)
	for x: float in [-119.0, -105.0, 105.0, 119.0]:
		var qm := QuadMesh.new()
		qm.size = Vector2(12.5, CRISTA + 4.0)
		var mi := l._malha(l, qm, Vector3(x, CRISTA / 2 - 1.0, -125.4), _queda)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_quedas.append(mi)
	for x: float in [-126.0, -98.0, 0.0, 98.0, 126.0]:
		l._bola(l, Vector3(x, CRISTA + 2.6, -127.0), 0.4, l._cor(Color(1.0, 0.16, 0.08), 6.0))
	_chuva = _gotas(Vector3(0, 10, 30), Vector3(13, 1, 13), 1500, 1.1, Color(0.66, 0.76, 0.84, 0.16), 0.010, 0.5)
	# o corredor de entrada
	_laje(Rect2(-9, 8, 4, 6), 0.0, con)
	_forro(Rect2(-9, 8, 4, 6), 2.9, con)
	l._muro(l, Vector2(-9, 14), Vector2(-9, 8), 3.0, con)
	l._muro(l, Vector2(-5, 14), Vector2(-5, 8), 3.0, con)
	_lampada(Vector3(-8.7, 2.5, 11.0), Color(1.0, 0.66, 0.34), 2.6, 7.0)
	l._bloco(l, Vector3(-5.12, 1.65, 11.2), Vector3(0.05, 1.0, 1.5), Sala.velho("madeira"), false)
	for k in 3:
		l._bloco(l, Vector3(-5.17, 1.66 + 0.08 * (k % 2), 10.75 + k * 0.45), Vector3(0.012, 0.44, 0.32), l._cor(Color(0.80, 0.77, 0.66), 0.10, 0.9), false, Vector3(0.05 * (k - 1), 0, 0))
	var aviso := l._ponto(l, Vector3(-5.35, 1.55, 11.2), "Ler o quadro do turno", 0.0, 2.2)
	aviso.usado.connect(func() -> void:
		davi._tocar(Kit.som("pagina"), -5, 1.0)
		ler("Turno da noite", ["“Ele entrou pelo portão dos caminhões. Com as máquinas paradas, ouve até botina molhada.”",
			"“Com elas ligadas ele não ouve nada. Mas a luz acende junto, e aí ele enxerga.”", "Embaixo, a lápis: “Uma máquina entre você e ele. Sempre.”"]))

func _por_salao() -> void:
	var con := _umido()
	_laje(SALAO, 0.0, con)
	_forro(SALAO, TETO_S, l._cor(Color(0.075, 0.085, 0.085), 0, 0.95))
	for k in 9:                                      # tesouras do telhado
		var z := 4.5 - k * 7.4
		l._bloco(l, Vector3(0, 11.3, z), Vector3(25.4, 0.22, 0.22), Sala.velho("escuro"), false)
		for x: float in [-9.6, -3.2, 3.2, 9.6]:
			l._bloco(l, Vector3(x, 11.65, z), Vector3(0.14, 0.95, 0.14), Sala.velho("escuro"), false, Vector3(0, 0, 0.7 if x < 0 else -0.7))
	l._muro(l, Vector2(-13, 8), Vector2(13, 8), TETO_S, con, [[13.0 + PORTA_X, 1.7, 0.0, 2.5]])
	l._muro(l, Vector2(-13, -56), Vector2(13, -56), TETO_S, con, [[1.5, 1.7, 0.0, 2.5], [10.0, 10.0, CIMA + 1.0, CIMA + 3.0]])
	for s: float in [-1.0, 1.0]:
		l._muro(l, Vector2(s * 13, 8), Vector2(s * 13, -56), TETO_S, con)
		for k in 9:
			l._bloco(l, Vector3(s * 12.75, TETO_S / 2, 5.0 - k * 7.4), Vector3(0.7, TETO_S, 0.9), con)
		l._bloco(l, Vector3(s * 12.2, 9.4, -24), Vector3(0.5, 0.6, 64), _ferro(Color(0.72, 0.54, 0.16)), false)      # o trilho da ponte rolante
	# a ponte rolante, parada
	l._bloco(l, Vector3(0, 9.9, -27), Vector3(24.6, 0.7, 0.8), _ferro(Color(0.78, 0.58, 0.16)), false)
	l._bloco(l, Vector3(0, 9.9, -28.6), Vector3(24.6, 0.7, 0.8), _ferro(Color(0.78, 0.58, 0.16)), false)
	l._bloco(l, Vector3(4.6, 10.4, -27.8), Vector3(2.2, 0.9, 2.6), Sala.velho("escuro"), false)
	l._roda(l, Vector3(4.6, 8.2, -27.8), 0.035, 3.6, Sala.velho("escuro"))
	l._bloco(l, Vector3(4.6, 6.3, -27.8), Vector3(0.5, 0.6, 0.3), _ferro(Color(0.70, 0.20, 0.10)), false)
	# armarios de comando entre as maquinas: tapam a vista e param a corrida
	for q: Vector2 in [Vector2(-8.0, -13), Vector2(8.0, -13), Vector2(-8.0, -27), Vector2(8.0, -27), Vector2(-8.0, -41), Vector2(8.0, -41)]:
		_maquina(q, Vector3(3.2, 2.3, 1.2))
	for q: Array in [[-11.4, -20.6, 0.2], [11.2, -34.8, 0.6], [-11.2, 3.2, 0.1], [11.3, -48.5, 0.4], [-11.3, -49.6, 1.1], [3.6, 5.2, 0.3], [11.3, -6.4, 0.9]]:
		var g := l._grupo(Vector2(q[0], q[1]), q[2])
		l._bloco(g, Vector3(0, 0.55, 0), Vector3(1.5, 1.1, 1.1), Sala.velho("madeira"))
		l._bloco(g, Vector3(0, 1.14, 0), Vector3(1.6, 0.07, 1.2), Sala.velho("escuro"), false)
	# poucas luzes de emergencia: o bastante para achar o caminho
	_lampada(Vector3(-12.3, 3.4, 4.5), Color(1.0, 0.34, 0.18), 2.6, 9.0)
	_lampada(Vector3(12.3, 3.4, -20.0), Color(1.0, 0.34, 0.18), 2.4, 9.0)
	_lampada(Vector3(-12.3, 3.4, -34.0), Color(1.0, 0.34, 0.18), 2.4, 9.0)
	_lampada(Vector3(-11.5, 3.3, -55.5), Color(0.55, 0.95, 0.70), 3.2, 9.0)
	l._placa(l, tr("COMANDO"), Vector3(-11.5, 2.86, -55.86), 0.0055, Color(0.84, 0.80, 0.62))
	_comporta("comando", Vector3(-11.5, 1.25, -56), Vector3(1.66, 2.5, 0.12), 2.45)

func _por_maquina(i: int) -> void:
	var z: float = EIXOS[i]
	var casco: Material = _pintado([Color(0.21, 0.27, 0.24), Color(0.25, 0.28, 0.21), Color(0.21, 0.25, 0.27), Color(0.30, 0.22, 0.17)][i])
	var esc := Sala.velho("escuro")
	var ama := Sala.velho("amarelo")
	l._roda(l, Vector3(0, 0.15, z), RAIO + 0.35, 0.3, ama)
	l._roda(l, Vector3(0, 1.35, z), RAIO, 2.4, casco)
	l._roda(l, Vector3(0, 2.62, z), RAIO - 0.3, 0.16, esc)
	for k in 12:
		var a := k * TAU / 12
		l._bloco(l, Vector3(cos(a) * RAIO, 1.35, z + sin(a) * RAIO), Vector3(0.24, 2.4, 0.34), casco, false, Vector3(0, -a, 0))
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = RAIO + 0.1
	c.height = 3.0
	f.shape = c
	corpo.add_child(f)
	corpo.position = Vector3(0, 1.5, z)
	add_child(corpo)
	_obstaculo(0, z, RAIO + 0.1)
	# o que gira, em cima
	var g := Node3D.new()
	g.position = Vector3(0, 2.7, z)
	if i == 3:
		g.rotation = Vector3(0.22, 0, 0.12)
		g.position.y = 2.9
	l.add_child(g)
	l._roda(g, Vector3(0, 0.55, 0), 1.35, 1.1, casco)
	for k in 6:
		var a := k * TAU / 6
		l._bloco(g, Vector3(cos(a) * 1.35, 0.55, sin(a) * 1.35), Vector3(0.16, 1.0, 0.44), ama if k % 3 == 0 else esc, false, Vector3(0, -a, 0))
	l._roda(g, Vector3(0, 1.4, 0), 0.42, 0.7, esc)
	_giros.append(g)
	l._placa(l, str(i + 1), Vector3(0, 1.6, z + RAIO + 0.06), 0.014, Color(0.88, 0.84, 0.66))
	l._placa(l, str(i + 1), Vector3(0, 1.6, z - RAIO - 0.06), 0.014, Color(0.88, 0.84, 0.66), Vector3(0, PI, 0))
	if i == 3:                                       # a que nao liga mais: ele caiu em cima dela
		l._bloco(l, Vector3(1.2, 2.9, z + 1.4), Vector3(1.8, 0.10, 1.2), casco, false, Vector3(0.5, 0.4, 0.3))
		Restos.sangue(self, Vector3(3.9, 0.05, z + 1.2), 1.8, 0.4)
		return
	# as luzes do vao: so acendem com a maquina
	var luzes := []
	var bulbos := []
	for x: float in [-7.0, 7.0]:
		l._roda(l, Vector3(x, 10.0, z), 0.03, 4.0, esc)
		l._roda(l, Vector3(x, 7.9, z), 0.75, 0.4, esc, 0.25).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := l._bola(l, Vector3(x, 7.62, z), 0.30, l._cor(Color(1.0, 0.86, 0.62), 5.0))
		bulbos.append(b)
		luzes.append(l._luz(l, Vector3(x, 7.0, z), Color(1.0, 0.84, 0.60), 0.0, 15.0, x < 0))
	_luzes.append([luzes, bulbos])
	var a3 := Kit.fonte3d(self, 46.0, 1.0)
	a3.position = Vector3(0, 2.6, z)
	a3.stream = Kit.som("rep_maquina_loop")
	a3.pitch_scale = 1.0 + 0.04 * (i - 1)
	_loops.append(a3)
	# o quadro, ao lado da maquina
	var s := -1.0 if i == 1 else 1.0
	var q := Vector3(s * 4.55, 0, z)
	l._bloco(l, q + Vector3(0, 0.62, 0), Vector3(0.5, 1.24, 0.9), _ferro(Color(0.42, 0.44, 0.40)))
	l._bloco(l, q + Vector3(0, 1.32, 0), Vector3(0.62, 0.10, 1.0), esc, false)
	var pivo := Node3D.new()
	pivo.position = q + Vector3(s * 0.05, 1.36, 0)
	l.add_child(pivo)
	l._bloco(pivo, Vector3(0, 0.22, 0), Vector3(0.06, 0.44, 0.06), esc, false)
	l._bola(pivo, Vector3(0, 0.46, 0), 0.075, _ferro(Color(1.2, 0.20, 0.12)))
	pivo.rotation.x = 0.6
	var led := l._bola(l, q + Vector3(s * 0.2, 1.42, 0.34), 0.05, l._cor(Color(1.0, 0.12, 0.05), 5.0))
	_sinais.append(led)
	var n := l._ponto(l, q + Vector3(s * 0.25, 1.25, 0), "Segure para ligar a máquina", 2.0, 2.2)
	n.set_meta("pivo", pivo)
	n.usado.connect(_ligar.bind(i))
	chaves.append(n)

func _comando() -> void:
	var con := _umido()
	var mad := Sala.velho("madeira")
	# a escada, atras da porta
	_laje(Rect2(-13, -58, 3, 2), 0.0, con)
	_escada(Vector3(-11.5, 0, -57.5), Vector3(-11.5, CIMA, -66), 2.9, con)
	_laje(Rect2(-13, -69, 3, 3), CIMA, con)
	l._muro(l, Vector2(-13, -56), Vector2(-13, -69), 8.0, con)
	l._muro(l, Vector2(-10, -56), Vector2(-10, -69), 8.0, con, [[11.5, 1.7, 0.0, CIMA + 2.5]])
	_forro(Rect2(-13, -69, 20.2, 13), 8.0, con)
	_lampada(Vector3(-12.6, 6.4, -62), Color(1.0, 0.70, 0.40), 3.0, 9.0)
	# a sala, com o vidro que da para o salao
	_laje(COMANDO, CIMA, con)
	l._muro(l, Vector2(-13, -69), Vector2(7.2, -69), 8.0, con, [[18.6, 1.7, 0.0, CIMA + 2.5]])
	l._muro(l, Vector2(4, -56), Vector2(4, -69), 8.0, con, [[11.5, 1.7, 0.0, CIMA + 2.5]])
	l._muro(l, Vector2(7.2, -66), Vector2(7.2, -69), 8.0, con)
	l._muro(l, Vector2(4, -66), Vector2(7.2, -66), 8.0, con)
	_laje(Rect2(4, -69.5, 3.2, 3.5), CIMA, con)
	var vidro := StandardMaterial3D.new()
	vidro.albedo_color = Color(0.40, 0.55, 0.55, 0.10)
	vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidro.roughness = 0.08
	l._bloco(l, Vector3(-3, CIMA + 2.0, -56), Vector3(10, 2.0, 0.03), vidro)
	for k in 5:
		l._bloco(l, Vector3(-8 + k * 2.5, CIMA + 2.0, -56), Vector3(0.08, 2.0, 0.12), Sala.velho("escuro"), false)
	# a mesa de comando
	l._bloco(l, Vector3(-3, CIMA + 0.45, -57.0), Vector3(8.4, 0.9, 1.0), _ferro(Color(0.34, 0.44, 0.42)))
	l._bloco(l, Vector3(-3, CIMA + 0.98, -57.05), Vector3(8.4, 0.06, 1.0), Sala.velho("escuro"), false, Vector3(0.2, 0, 0))
	for k in 5:
		var x := 0.2 - k * 1.6
		var d := l._roda(l, Vector3(x, CIMA + 1.08, -57.15), 0.22, 0.05, l._cor(Color(0.62, 0.60, 0.48), 0.10))
		d.rotation.x = 0.2
		l._bola(l, Vector3(x, CIMA + 1.12, -56.75), 0.055, l._cor(Color(0.25, 1.0, 0.40) if k == 4 else Color(1.0, 0.16, 0.06), 5.0))
		l._placa(l, str(k + 1), Vector3(x, CIMA + 0.62, -57.52), 0.0042, Color(0.86, 0.82, 0.66), Vector3(0, PI, 0))
	fita = l._ponto(l, Vector3(-6.9, CIMA + 1.08, -57.2), "Ouvir o registro do turno", 0.0, 2.3)
	l._bloco(fita, Vector3(0, 0.0, 0), Vector3(0.34, 0.14, 0.22), Sala.velho("escuro"), false, Vector3(0, 0.2, 0))
	l._bola(fita, Vector3(0.10, 0.08, -0.07), 0.02, l._cor(Color(1.0, 0.12, 0.05), 4.0))
	fita.usado.connect(_ouvir)
	# a planta na parede: quatro maquinas desenhadas, e um risco que alguem fez a mao
	l._bloco(l, Vector3(-3.6, CIMA + 1.75, -68.86), Vector3(4.6, 1.9, 0.05), l._cor(Color(0.10, 0.17, 0.24), 0.10, 0.9), false)
	var giz := l._cor(Color(0.70, 0.78, 0.82), 0.25, 0.9)
	l._placa(l, tr("PLANTA DA USINA"), Vector3(-3.6, CIMA + 2.52, -68.82), 0.0036, Color(0.72, 0.80, 0.84))
	for k in 4:
		var t := TorusMesh.new()
		t.inner_radius = 0.24
		t.outer_radius = 0.265
		l._malha(l, t, Vector3(-5.1 + k * 0.8, CIMA + 1.85, -68.82), giz, Vector3(PI / 2, 0, 0))
	for q: Array in [[Vector3(-3.9, CIMA + 2.25, -68.82), Vector3(3.6, 0.012, 0.004)], [Vector3(-3.9, CIMA + 1.45, -68.82), Vector3(3.6, 0.012, 0.004)]]:
		l._bloco(l, q[0], q[1], giz, false)
	var t5 := TorusMesh.new()
	t5.inner_radius = 0.20
	t5.outer_radius = 0.235
	l._malha(l, t5, Vector3(-1.95, CIMA + 1.15, -68.82), l._cor(Color(0.80, 0.08, 0.04), 0.3), Vector3(PI / 2, 0, 0))
	l._placa(l, tr("E ESTA?"), Vector3(-2.75, CIMA + 1.12, -68.81), 0.0042, Color(0.85, 0.10, 0.05), Vector3(0, 0, 0.08))
	l._bloco(l, Vector3(0.9, CIMA + 0.75, -63.2), Vector3(1.8, 0.07, 0.9), mad)
	for x: float in [0.1, 1.7]:
		l._bloco(l, Vector3(x, CIMA + 0.37, -63.2), Vector3(0.08, 0.74, 0.8), mad, false)
	for k in 3:
		l._bloco(l, Vector3(3.55, CIMA + 1.0, -58.6 - k * 1.7), Vector3(0.7, 2.0, 1.3), _ferro(Color(0.36, 0.40, 0.40)))
	_lampada(Vector3(-1.6, 7.6, -62.5), Color(1.0, 0.76, 0.50), 3.4, 11.0, true)
	_lampada(Vector3(6.6, 6.7, -67.5), Color(1.0, 0.34, 0.18), 2.4, 7.0)
	_comporta("quinta", Vector3(5.6, CIMA + 1.25, -69), Vector3(1.66, 2.5, 0.12), 2.45)
	l._placa(l, tr("SEM ACESSO"), Vector3(5.6, CIMA + 2.75, -68.86), 0.0042, Color(0.86, 0.30, 0.18))

## A quinta maquina: fora da planta, limpa, e nunca parou.
func _gruta() -> void:
	var con := _umido()
	_escada(Vector3(5.6, CIMA, -69.5), Vector3(5.6, FUNDO, -83), 3.0, con)
	l._muro(l, Vector2(4, -69), Vector2(4, -83), 8.0, con)
	l._muro(l, Vector2(7.2, -69), Vector2(7.2, -83), 8.0, con)
	for s: float in [4.0, 7.2]:                      # abaixo do piso da sala
		l._bloco(l, Vector3(s, -3.6, -76), Vector3(0.18, 6.4, 14), con)
	_forro(Rect2(4, -76, 3.2, 7), 8.0, con)
	_forro(Rect2(4, -83, 3.2, 7), 2.6, con)
	l._bloco(l, Vector3(5.6, 5.4, -76.1), Vector3(3.2, 5.6, 0.2), con, false)
	_lampada(Vector3(4.3, 3.6, -74), Color(1.0, 0.34, 0.18), 2.4, 7.0)
	_lampada(Vector3(6.9, -1.6, -81), Color(1.0, 0.70, 0.40), 2.6, 8.0)
	var r := GRUTA
	_laje(r, FUNDO, con)
	var pedra := Sala.velho("concreto").duplicate() as ShaderMaterial
	pedra.set_shader_parameter("cor", Color(0.62, 0.60, 0.56))
	_forro(r, 3.6, pedra)
	for q: Array in [[Vector3(-1, -1.0, r.position.y - 0.4), Vector3(21, 11, 1.0)], [Vector3(r.position.x - 0.4, -1.0, -94.5), Vector3(1.0, 11, 24)], [Vector3(r.end.x + 0.4, -1.0, -94.5), Vector3(1.0, 11, 24)],
			[Vector3(-3.6, -1.0, r.end.y + 0.4), Vector3(15.1, 11, 1.0)], [Vector3(8.2, -1.0, r.end.y + 0.4), Vector3(1.9, 11, 1.0)], [Vector3(5.6, 1.4, r.end.y + 0.4), Vector3(3.4, 5.4, 1.0)]]:
		l._bloco(l, q[0], q[1], pedra)
	for k in 5:                                      # a rocha escavada, segura por arcos de concreto
		var z := -85.2 - k * 4.9
		for x: float in [-10.75, 8.75]:
			if x > 0 and k == 0:
				continue
			l._bloco(l, Vector3(x, -1.0, z), Vector3(0.6, 11, 0.8), con, false)
		l._bloco(l, Vector3(-1, 3.2, z), Vector3(20, 0.8, 0.8), con, false)
	for k in 26:
		var lado := -1.0 if k % 2 else 1.0
		var z := -86.5 - (k / 2) * 1.5
		var alto_ := _rng.randf_range(1.6, 3.6)
		l._bloco(l, Vector3(-1.0 + lado * 9.95, FUNDO + _rng.randf_range(0.6, 7.0), z), Vector3(_rng.randf_range(0.5, 1.1), alto_, _rng.randf_range(1.6, 3.0)), pedra, false, Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.2, 0.2)))
	# ela
	var o := Vector3(QUINTA.x, FUNDO, QUINTA.y)
	var preto := _pintado(Color(0.24, 0.27, 0.29), 0.32)
	var ouro := _pintado(Color(0.66, 0.44, 0.13), 0.25)
	l._roda(l, o + Vector3.UP * 0.2, 5.1, 0.4, con)
	l._roda(l, o + Vector3.UP * 1.9, 4.4, 3.2, preto)
	l._roda(l, o + Vector3.UP * 3.6, 4.0, 0.25, ouro)
	for k in 16:
		var a := k * TAU / 16
		l._bloco(l, o + Vector3(cos(a) * 4.4, 1.9, sin(a) * 4.4), Vector3(0.3, 3.2, 0.3), preto, false, Vector3(0, -a, 0))
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 4.7
	c.height = 5.0
	f.shape = c
	corpo.add_child(f)
	corpo.position = o + Vector3.UP * 2.5
	add_child(corpo)
	var g := Node3D.new()
	g.position = o + Vector3.UP * 3.75
	l.add_child(g)
	l._roda(g, Vector3(0, 0.7, 0), 2.1, 1.4, preto)
	for k in 8:
		var a := k * TAU / 8
		l._bloco(g, Vector3(cos(a) * 2.1, 0.7, sin(a) * 2.1), Vector3(0.2, 1.2, 0.6), ouro if k % 2 else preto, false, Vector3(0, -a, 0))
	_giros.append(g)
	var a5 := Kit.fonte3d(self, 60.0, 2.0)
	a5.position = o + Vector3.UP * 2
	a5.stream = Kit.som("rep_quinta_loop")
	_loops.append(a5)
	for k in 16:                                     # luzes de servico em volta: ela esta viva
		var a := (k + 0.5) * TAU / 16
		l._bola(l, o + Vector3(cos(a) * 4.42, 3.1, sin(a) * 4.42), 0.06, l._cor(Color(0.25, 1.0, 0.45), 5.0))
	for a: float in [0.6, 2.4, 4.0]:
		l._luz(l, o + Vector3(cos(a) * 6.4, 1.3, sin(a) * 6.4), Color(0.45, 1.0, 0.70), 1.1, 5.0)
	# o cabo: grosso como um corpo, e desce por um buraco na pedra
	var borr := l._cor(Color(0.018, 0.018, 0.020), 0, 0.6)
	_tubo(o + Vector3(-3.6, 0.9, 0), Vector3(-9.4, FUNDO + 0.55, QUINTA.y - 1.0), 0.38, borr)
	_tubo(Vector3(-9.4, FUNDO + 0.55, QUINTA.y - 1.0), Vector3(-9.4, FUNDO + 0.55, -102.4), 0.38, borr)
	_tubo(Vector3(-9.4, FUNDO + 0.55, -102.4), Vector3(-9.4, FUNDO - 2.5, -103.6), 0.38, borr)
	l._roda(l, Vector3(-9.3, FUNDO + 0.02, -103.4), 1.1, 0.06, l._cor(Color(0.004, 0.004, 0.005), 0, 1.0))
	var cabo := l._ponto(l, Vector3(-8.7, FUNDO + 1.0, -101.8), "Ver o cabo", 0.0, 2.4)
	cabo.usado.connect(func() -> void: legenda.emit("O cabo desce pela pedra. Não vai para a cidade nem para a aldeia.", 5.0))
	# e alguem cuida dela
	l._bloco(l, Vector3(7.4, FUNDO + 0.42, -88.6), Vector3(1.3, 0.84, 0.8), Sala.velho("madeira"))
	l._roda(l, Vector3(7.1, FUNDO + 0.98, -88.5), 0.11, 0.28, _ferro(Color(1.0, 0.72, 0.16)))
	l._roda(l, Vector3(7.65, FUNDO + 0.95, -88.7), 0.08, 0.22, l._cor(Color(1.0, 0.70, 0.30), 2.4))
	l._luz(l, Vector3(7.3, FUNDO + 1.5, -88.4), Color(1.0, 0.66, 0.30), 1.6, 6.0)
	var oleo := l._ponto(l, Vector3(7.1, FUNDO + 1.0, -88.5), "Ver a mesa", 0.0, 2.2)
	oleo.usado.connect(func() -> void: legenda.emit("Óleo novo e um lampião ainda morno. As botas trouxeram barro do rio.", 5.0))
	for x: float in [-7.5, 6.6]:
		_lampada(Vector3(x, 2.9, -100), Color(0.62, 0.86, 1.0), 4.2, 13.0, x < 0)
	_lampada(Vector3(-6.5, 2.9, -87), Color(0.62, 0.86, 1.0), 3.6, 12.0)
	# o volante das comportas
	var v := volante_em()
	l._bloco(l, Vector3(v.x, FUNDO + 1.2, v.z + 0.75), Vector3(1.6, 2.4, 0.5), _ferro(Color(0.36, 0.40, 0.40)))
	l._placa(l, tr("COMPORTAS"), Vector3(v.x, FUNDO + 2.1, v.z + 0.48), 0.0044, Color(0.88, 0.84, 0.66), Vector3(0, PI, 0))
	var roda := _volante(l, v + Vector3(0, 0, 0.36), PI, 0.42)
	volante = l._ponto(l, v, "Segure para soltar as comportas", 3.0, 2.2)
	volante.set_meta("roda", roda.get_node("Roda"))
	volante.usado.connect(_fechar_comportas)

func volante_em() -> Vector3:
	return Vector3(-3.6, FUNDO + 1.25, -85.0)

func _elevador() -> void:
	var con := _umido()
	for em_cima in 2:
		var o := Vector3(TOPO.x, CRISTA, TOPO.y) if em_cima else Vector3(CABINE.x, 0, CABINE.y)
		var g := Node3D.new()
		g.position = o
		l.add_child(g)
		var m := _ferro(Color(0.46, 0.44, 0.36))
		l._bloco(g, Vector3(0, 0.02, 0), Vector3(3.0, 0.08, 3.2), Sala.velho("escuro"))
		l._bloco(g, Vector3(0, 2.75, 0), Vector3(3.2, 0.12, 3.4), m, false)
		l._bloco(g, Vector3(0, 1.4, 1.6), Vector3(3.2, 2.8, 0.12), m)
		for s: float in [-1.0, 1.0]:
			l._bloco(g, Vector3(s * 1.55, 1.4, 0), Vector3(0.12, 2.8, 3.3), m)
			l._bloco(g, Vector3(s * 1.28, 1.4, -1.72), Vector3(0.62, 2.8, 0.22), con)
			l._bloco(g, Vector3(s * 1.70, 3.0, 0), Vector3(0.24, 6.0, 3.7), con)
		l._bloco(g, Vector3(0, 4.3, -1.75), Vector3(3.6, 3.2, 0.24), con)
		l._bola(g, Vector3(0, 2.6, 0.4), 0.10, l._cor(Color(1.0, 0.86, 0.62), 4.0))
		l._luz(g, Vector3(0, 2.3, 0.2), Color(1.0, 0.82, 0.58), 1.8, 5.5)
		var nome := "cima" if em_cima else "baixo"
		_comporta(nome, o + Vector3(0, 1.3, -1.74), Vector3(1.94, 2.6, 0.08), 2.45)
		_vazar(nome)
	l._bloco(l, Vector3(7.55, 1.35, 4.36), Vector3(0.24, 0.42, 0.10), Sala.velho("escuro"), false)
	l._bola(l, Vector3(7.55, 1.38, 4.28), 0.05, l._cor(Color(1.0, 0.60, 0.10), 4.0))
	chamar = l._ponto(l, Vector3(7.55, 1.35, 4.2), "Chamar o elevador", 0.0, 2.1)
	chamar.usado.connect(_chamar)
	l._bloco(l, Vector3(7.55, 2.2, 4.62), Vector3(0.9, 4.4, 0.4), con)
	l._placa(l, tr("CRISTA"), Vector3(9.7, 3.35, 4.32), 0.0055, Color(0.84, 0.80, 0.62), Vector3(0, PI, 0))
	_som_poco = Kit.fonte3d(self, 60.0, 3.0)
	_som_poco.position = Vector3(CABINE.x, 4, CABINE.y)

## Grade no lugar da chapa: de dentro se ve o salao, e ele.
func _vazar(nome: String) -> void:
	var g: Node3D = _comportas[nome].get_node("Folha")
	for n in g.get_children():
		n.free()
	var m := _pintado(Color(0.42, 0.32, 0.12))
	for k in 8:
		l._bloco(g, Vector3(-0.91 + k * 0.26, 0, 0), Vector3(0.045, 2.6, 0.05), m, false)
	for y: float in [-1.26, -0.4, 0.45, 1.26]:
		l._bloco(g, Vector3(0, y, 0), Vector3(1.9, 0.07, 0.06), m, false)

func _crista() -> void:
	var con := Sala.velho("concreto")
	_laje(Rect2(-75, -138, 150, 11.6), CRISTA, con, 1.2)
	l._bloco(l, Vector3(0, CRISTA / 2 - 6.2, -133), Vector3(180, CRISTA + 11.0, 9.4), con, false)
	for z: float in [-137.8, -130.2]:
		var de := -75.0
		for ate: float in ([-32.0, 39.0] if z > -131 else [-9.0, 39.0]):      # aberto na frente do elevador, e no mirante do meio
			l._bloco(l, Vector3((de + ate) / 2, CRISTA + 0.52, z), Vector3(ate - de, 1.04, 0.32), con)
			l._bloco(l, Vector3((de + ate) / 2, CRISTA + 1.08, z), Vector3(ate - de, 0.14, 0.5), con, false)
			de = -28.0 if z > -131 else 11.0
	_corrimao(Vector2(-9, -137.8), Vector2(11, -137.8), CRISTA)
	l._bloco(l, Vector3(-30, CRISTA + 3.0, -126.2), Vector3(4.4, 6.4, 0.4), con)
	l._bloco(l, Vector3(-30, CRISTA + 6.1, -128.2), Vector3(4.8, 0.3, 4.4), con, false)
	for k in 7:
		var x := -44.0 + k * 13.0
		if absf(x + 31) < 4:
			continue
		l._roda(l, Vector3(x, CRISTA + 2.2, -130.6), 0.07, 4.4, Sala.velho("escuro"))
		l._bloco(l, Vector3(x, CRISTA + 4.35, -131.2), Vector3(0.12, 0.10, 1.3), Sala.velho("escuro"), false)
		if k in [2, 4, 6]:
			l._bola(l, Vector3(x, CRISTA + 4.2, -131.7), 0.14, l._cor(Color(1.0, 0.70, 0.36), 4.0))
			l._luz(l, Vector3(x, CRISTA + 3.9, -131.9), Color(1.0, 0.70, 0.40), 3.2, 11.0, true)
	_parede(Vector3(-46, CRISTA + 4, -134), Vector3(0.6, 10, 12))
	# o portao da montanha
	for s: float in [-1.0, 1.0]:
		l._bloco(l, Vector3(PORTAO.x + 2.2, CRISTA + 1.8, PORTAO.y + s * 2.9), Vector3(0.8, 3.8, 1.8), con)
	l._bloco(l, Vector3(PORTAO.x + 2.2, CRISTA + 3.6, PORTAO.y), Vector3(0.8, 0.5, 7.4), con, false)
	for k in 9:
		l._bloco(l, Vector3(PORTAO.x + 2.2, CRISTA + 1.65, PORTAO.y - 1.9 + k * 0.475), Vector3(0.05, 3.3, 0.05), Sala.velho("escuro"), false)
	_parede(Vector3(PORTAO.x + 2.4, CRISTA + 3, PORTAO.y), Vector3(0.5, 8, 9))
	l._placa(l, tr("MONTANHA"), Vector3(PORTAO.x + 1.76, CRISTA + 3.6, PORTAO.y), 0.0065, Color(0.84, 0.80, 0.62), Vector3(0, -PI / 2, 0))
	portao = l._ponto(l, Vector3(PORTAO.x + 1.7, CRISTA + 1.2, PORTAO.y), "Sair para a montanha", 0.0, 2.4)
	portao.usado.connect(_sair)
	# os refletores, virados para o lago
	refletor = l._ponto(l, Vector3(-7.6, CRISTA + 1.3, -137.0), "Ligar os refletores", 0.0, 2.4)
	refletor.usado.connect(_acender_lago)
	l._bloco(l, Vector3(-7.6, CRISTA + 1.45, -137.5), Vector3(0.5, 0.7, 0.3), _ferro(Color(0.80, 0.60, 0.18)), false)
	l._bola(l, Vector3(-7.6, CRISTA + 1.62, -137.32), 0.04, l._cor(Color(1.0, 0.60, 0.10), 5.0))
	for x: float in [-15.0, 1.0, 17.0]:
		var g := Node3D.new()
		l.add_child(g)
		g.look_at_from_position(Vector3(x, CRISTA + (2.4 if x != 1.0 else -0.9), -138.4), Vector3(x * 0.95, LEITO, -161.0) if x != 1.0 else _foco_da_aberta + Vector3.UP)
		l._bloco(g, Vector3.ZERO, Vector3(0.9, 0.7, 0.5), Sala.velho("escuro"), false)
		var cara := l._bloco(g, Vector3(0, 0, -0.26), Vector3(0.76, 0.56, 0.03), l._cor(Color(0.90, 0.96, 1.0), 7.0), false)
		if x != 1.0:
			l._roda(l, Vector3(x, CRISTA + 1.6, -138.0), 0.06, 1.4, Sala.velho("escuro"))
		var s := SpotLight3D.new()
		s.light_color = Color(0.84, 0.93, 1.0)
		s.light_energy = 0.0
		s.spot_range = 75.0
		s.spot_angle = 48.0 if x != 1.0 else 13.0
		s.spot_attenuation = 0.5
		s.light_volumetric_fog_energy = 0.7
		s.shadow_enabled = x == 1.0
		s.position.z = -0.4
		s.set_meta("cara", cara)
		s.set_meta("forca", 34.0 if x != 1.0 else 60.0)
		g.add_child(s)
		_focos.append(s)
	# o que sobrou do lago
	_criar_agua()
	_lago_mat.set_shader_parameter("cor", Color(0.030, 0.042, 0.040))
	_lago_mat.set_shader_parameter("horizonte", Color(0.070, 0.095, 0.110))
	_lago_mat.set_shader_parameter("alto", Color(0.010, 0.014, 0.018))
	var pm := PlaneMesh.new()
	pm.size = Vector2(118, 92)
	pm.material = _lago_mat
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = Vector3(0, LEITO + 0.05, -184)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_volume_nevoa(Vector3(110, 10, 40), Vector3(0, LEITO + 5, -212), 0.03, 5.0, 2.0, Color(0.55, 0.66, 0.72))

## O que estava no fundo: trinta e uma jaulas, trancadas. Uma foi aberta por dentro.
func _jaulas() -> void:
	var ferro := _ferro(Color(0.44, 0.30, 0.20))
	var osso := l._cor(Color(0.40, 0.37, 0.29), 0.0, 0.9)
	var i := 0
	for fila in 4:
		for k in 8:
			if fila == 3 and k == 7:
				continue
			var q := Vector2(-29.0 + k * 8.2 + (2.6 if fila % 2 else 0.0) + _rng.randf_range(-0.7, 0.7), -148.5 - fila * 8.0 + _rng.randf_range(-0.8, 0.8))
			var aberta_ := fila == 1 and k == 4
			var g := Node3D.new()
			g.position = _em(q, -0.25)
			g.rotation = Vector3(_rng.randf_range(-0.10, 0.10), _rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.10, 0.10)) if not aberta_ else Vector3(0.05, 0.1, -0.04)
			l.add_child(g)
			_jaula(g, ferro, aberta_)
			if not aberta_:
				_ossos(g, osso, i)
			else:
				_foco_da_aberta = g.position
			i += 1

var _foco_da_aberta := Vector3.ZERO

func _jaula(g: Node3D, ferro: Material, aberta_: bool) -> void:
	var t := Vector3(5.2, 3.0, 3.0)
	for y: float in [0.08, t.y]:
		for s: float in [-1.0, 1.0]:
			l._bloco(g, Vector3(0, y, s * t.z / 2), Vector3(t.x + 0.16, 0.16, 0.16), ferro, false)
			l._bloco(g, Vector3(s * t.x / 2, y, 0), Vector3(0.16, 0.16, t.z), ferro, false)
	l._bloco(g, Vector3(0, 0.06, 0), Vector3(t.x, 0.08, t.z), ferro, false)
	for s: float in [-1.0, 1.0]:
		for k in 9:
			var x := -t.x / 2 + k * t.x / 8
			var torto := aberta_ and s > 0 and k in [3, 4, 5]
			if torto:                                 # as barras da frente, dobradas para fora
				var lado: float = [-1.0, 0.0, 1.0][k - 3]
				l._bloco(g, Vector3(x + lado * 0.35, 0.55, t.z / 2 + 0.35), Vector3(0.09, 1.3, 0.09), ferro, false, Vector3(0.75, 0, -lado * 0.5))
				l._bloco(g, Vector3(x + lado * 0.35, 2.45, t.z / 2 + 0.35), Vector3(0.09, 1.3, 0.09), ferro, false, Vector3(-0.75, 0, lado * 0.5))
			else:
				l._bloco(g, Vector3(x, t.y / 2, s * t.z / 2), Vector3(0.09, t.y, 0.09), ferro, false)
		for k in range(1, 5):
			l._bloco(g, Vector3(s * t.x / 2, t.y / 2, -t.z / 2 + k * t.z / 5), Vector3(0.09, t.y, 0.09), ferro, false)
	for k in range(1, 6):
		l._bloco(g, Vector3(-t.x / 2 + k * t.x / 6, t.y, 0), Vector3(0.09, 0.09, t.z), ferro, false)

## Uma espinha, costelas e um cranio, encostados na grade.
func _ossos(g: Node3D, osso: Material, i: int) -> void:
	var s := 1.0 if i % 2 else -1.0
	for k in 9:
		var x := (-1.9 + k * 0.42) * s
		l._bola(g, Vector3(x, 0.42 + 0.22 * sin(k * 0.45), 0.3 * sin(k * 0.6 + i)), 0.13 - 0.007 * k, osso)
		if k in [2, 3, 4, 5]:
			for d: float in [-1.0, 1.0]:
				l._bloco(g, Vector3(x, 0.42, d * 0.36 + 0.3 * sin(k * 0.6 + i)), Vector3(0.05, 0.05, 0.72), osso, false, Vector3(d * 0.6, 0, 0))
	l._bloco(g, Vector3(-2.2 * s, 0.42, 0.3 * sin(float(i))), Vector3(0.62, 0.30, 0.34), osso, false, Vector3(0, 0.3 * s, 0.12))

func _corpos() -> void:
	Restos.corpo(self, _em(Vector2(4.4, -45.6)), 2.2, "Bento", false, true)
	Restos.rastro(self, [Vector2(8.5, -39.0), Vector2(6.0, -42.4), Vector2(4.4, -45.6)], altura, 0.9, 0.7)
	Restos.corpo(self, Vector3(1.0, CIMA, -62.2), PI, "Nilda", true, true)

func _criar_bicho() -> void:
	bicho = _novo("carnotaurus", _em(RONDAS[5]), 1.0)
	bicho.remove_from_group("animais")
	bicho.corpo = 0.7
	bicho.giro = 2.4
	bicho.atingido.connect(func(_q: String) -> void:
		if modo in [RONDA, OUVIR]:
			_mudar(TONTO)
			_t_modo = 1.4)

# ---------- por onde ele anda ----------

func _fazer_grade() -> void:
	_grade_a.region = Rect2i(0, 0, 52, 128)
	_grade_a.cell_size = Vector2(0.5, 0.5)
	_grade_a.offset = SALAO.position + Vector2(0.25, 0.25)
	_grade_a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grade_a.update()
	var f := SphereShape3D.new()
	f.radius = 0.75
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.collision_mask = 1
	q.exclude = [davi.get_rid()]
	var e := get_world_3d().direct_space_state
	for i in 52:
		for j in 128:
			var c := Vector2i(i, j)
			var p := _grade_a.get_point_position(c)
			q.transform.origin = Vector3(p.x, 0.95, p.y)
			_grade_a.set_point_solid(c, not SALAO.grow(-0.8).has_point(p) or p.x > 6.6 and p.y > 3.2 or not e.intersect_shape(q, 1).is_empty())
	_pronto = true

func _celula(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x - SALAO.position.x) / 0.5), floori((p.y - SALAO.position.y) / 0.5))

func _solido(p: Vector3) -> bool:
	var c := _celula(Vector2(p.x, p.z))
	return not _grade_a.is_in_boundsv(c) or _grade_a.is_point_solid(c)

func _livre_em(q: Vector2) -> Vector2i:
	var c := _celula(q).clamp(Vector2i.ZERO, Vector2i(51, 127))
	for r in 14:
		var melhor := Vector2i(-1, -1)
		var menor := INF
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var k := c + Vector2i(i, j)
				if maxi(absi(i), absi(j)) == r and _grade_a.is_in_boundsv(k) and not _grade_a.is_point_solid(k):
					var d := _grade_a.get_point_position(k).distance_to(q)
					if d < menor:
						menor = d
						melhor = k
		if melhor.x >= 0:
			return melhor
	return c

func _caminho(p: Vector3) -> Array:
	if not _pronto:
		return []
	var r := []
	for q: Vector2 in _grade_a.get_point_path(_livre_em(Vector2(bicho.global_position.x, bicho.global_position.z)), _livre_em(Vector2(p.x, p.z)), true):
		r.append(_em(q))
	if r.size() > 1:
		r.pop_front()
	return r

# ---------- as maquinas ----------

func _ligar(i: int) -> void:
	chaves[i].progresso = 0.0
	if passo() != i + 1:
		return
	Missoes.avancar(MISSAO, i + 1)
	_por_ligada(i, true, 1.6)
	davi._tocar(Kit.som("rep_liga"), 0, 1.0)
	davi.cam.tremor = 0.6
	create_tween().tween_property(chaves[i].get_meta("pivo"), "rotation:x", -0.6, 0.3)
	abrigar(Vector2(-6.0 if i == 1 else 6.0, EIXOS[i]))
	acertar()
	if i == 2:
		mover("comando", true, 1.2)
		legenda.emit("Três máquinas. A porta do comando abriu, no fundo do salão.", 5.0)
	else:
		legenda.emit("Agora ele não ouve você. Mas a luz acendeu, e ele vem ver.", 5.0)
	_chama_ele(chaves[i].global_position)

func _por_ligada(i: int, sim: bool, dura := 0.0) -> void:
	ligada[i] = sim
	var m := _sinais[i] as MeshInstance3D
	m.material_override = l._cor(Color(0.25, 1.0, 0.40) if sim else Color(1.0, 0.12, 0.05), 5.0)
	for b: MeshInstance3D in _luzes[i][1]:
		b.visible = sim
	for z: OmniLight3D in _luzes[i][0]:
		var e := 5.5 if sim else 0.0
		if dura > 0:
			create_tween().tween_property(z, "light_energy", e, dura)
		else:
			z.light_energy = e
	if sim:
		_loops[i].play()
		_loops[i].volume_db = 1.0
	elif dura > 0:
		var a := _loops[i]
		var tw := create_tween()
		tw.tween_property(a, "volume_db", -50.0, dura)
		tw.tween_callback(a.stop)
	else:
		_loops[i].stop()

func _ouvir() -> void:
	if passo() != 5 or eventos.has("fita"):
		return
	eventos["fita"] = true
	fita.ativo = false
	davi._tocar(Kit.som("clique"), -6, 0.9)
	var esta := _cena
	for q: Array in [["rep_1", "[fita] — Zulmira, turno da noite. Quatro máquinas na planta. Cinco no painel."],
			["rep_2", "[fita] — A quinta não para nunca. Quando ela pede água, as comportas abrem sozinhas."],
			["rep_3", "[fita] — Perguntei para onde vai a luz dela. Mandaram eu contar só até quatro."],
			["rep_4", "[fita] — Ontem baixei o lago para limpar a grade. Vi o que tem no fundo."],
			["rep_5", "[fita] — Enchi de novo. Deus me perdoe, eu enchi de novo."]]:
		_radio.stream = Kit.som(q[0])
		_radio.play()
		var s := _radio.stream.get_length()
		legenda.emit(q[1], s + 0.4)
		await _esperar(s + 0.6)
		if esta != _cena or not is_inside_tree():
			eventos.erase("fita")
			return
	eventos.erase("fita")
	Missoes.avancar(MISSAO, 5)
	abrigar(Vector2(-6.0, -63.0))
	mover("quinta", true, 1.2)
	davi._tocar(Kit.som("che_comporta"), -10, 1.2)
	acertar()

func _fechar_comportas() -> void:
	volante.progresso = 0.0
	if not Missoes.avancar(MISSAO, 7):
		return
	abrigar(Vector2(-3.6, -87.2))
	davi._tocar(Kit.som("che_comporta"), 0, 0.7)
	davi.cam.tremor = 0.8
	for i in 3:
		_por_ligada(i, false, 3.0 + i * 0.6)
	_por_queda(false)
	bicho.colocar(_em(RONDAS[7]))
	_mudar(RONDA)
	acertar()
	var esta := _cena
	legenda.emit("As comportas estão descendo. A água parou.", 4.0)
	await _esperar(4.6)
	if esta != _cena or not is_inside_tree() or passo() != 8:
		return
	davi._tocar(Kit.som("rep_para"), -2, 1.0)
	legenda.emit("E as máquinas também. Lá em cima ficou tudo em silêncio.", 5.0)

func _por_queda(sim: bool) -> void:
	for q in _quedas:
		q.visible = sim

# ---------- o elevador ----------

func _chamar() -> void:
	if not Missoes.avancar(MISSAO, 8):
		return
	abrigar(Vector2(9.7, 3.0))
	elevador = ESPERA
	acertar()
	davi._tocar(Kit.som("sineta"), 0, 0.9)
	_som_poco.stream = Kit.som("elevador")
	_som_poco.play()
	legenda.emit("O elevador range até lá em cima. Ele ouviu. Saia da porta!", 4.5)
	_chama_ele(_em(Vector2(9.0, 2.6)))

func _chegou_elevador() -> void:
	elevador = 0.0
	mover("baixo", true, 0.8)
	_som_poco.stop()
	davi._tocar(Kit.som("sineta"), -2, 1.2)
	legenda.emit("O elevador chegou. Entre!", 3.5)

func _na_cabine(p: Vector3) -> bool:
	return absf(p.x - CABINE.x) < 1.4 and p.z > CABINE.y - 1.25 and p.z < CABINE.y + 1.6 and p.y < 3.0

func _subir() -> void:
	_subindo = true
	var esta := _cena
	mover("baixo", false, 0.5)
	davi._tocar(Kit.som("porta_aco"), 0, 1.1)
	if bicho.distancia(davi.global_position) < 22.0 and modo != TONTO:      # a ultima investida, contra a grade
		_rumo = ((_em(Vector2(CABINE.x, 3.4)) - bicho.global_position) * Vector3(1, 0, 1)).normalized()
		_voz("urro", 6)
		_mudar(INVESTE)
		_pegou = true
	await _esperar(1.6)
	if esta != _cena or not is_inside_tree():
		return
	davi._tocar(Kit.som("elevador"), 0, 1.0)
	for i in 10:
		davi.cam.tremor = maxf(davi.cam.tremor, 0.22)
		await _esperar(0.5)
		if esta != _cena or not is_inside_tree():
			return
	bicho.visible = false
	davi.global_position += Vector3(TOPO.x - CABINE.x, CRISTA, TOPO.y - CABINE.y)
	davi.reset_physics_interpolation()
	davi.cam.reset_physics_interpolation()
	Missoes.avancar(MISSAO, 9)
	abrigar(Vector2(-30, -131.6))
	acertar()
	mover("cima", true, 0.8)
	davi._tocar(Kit.som("sineta"), -4, 1.2)
	_subindo = false
	await _esperar(1.4)
	if esta == _cena and is_inside_tree():
		legenda.emit("A crista. A chuva parou, e o lago está descendo.", 4.5)

# ---------- la em cima ----------

func _acender_lago() -> void:
	if not Missoes.avancar(MISSAO, 10):
		return
	acertar()
	var esta := _cena
	davi._tocar(Kit.som("clique"), 0, 0.7)
	for s in _focos:
		_por_foco(s, true)
		davi._tocar(Kit.som("torre_liga"), -8, 1.0)
		await _esperar(0.7)
		if esta != _cena or not is_inside_tree():
			return
	for q: Array in [["Jaulas. Trinta e uma, no fundo do lago.", 4.6], ["Elas foram afundadas trancadas. Com eles dentro.", 5.0], ["Uma está aberta. As barras dobram para fora.", 5.4], ["DAVI — O lago não era para fazer luz. Era para tapar isto.", 5.4]]:
		legenda.emit(q[0], q[1] - 0.3)
		await _esperar(q[1])
		if esta != _cena or not is_inside_tree():
			return
	eventos["viu"] = true
	abrigar(Vector2(-4.0, -134.5))
	acertar()

func _por_foco(s: SpotLight3D, sim: bool) -> void:
	s.light_energy = (s.get_meta("forca") as float) if sim else 0.0
	(s.get_meta("cara") as Node3D).visible = sim

func _sair() -> void:
	if _saiu or not eventos.has("viu") or not Missoes.avancar(MISSAO, 11):
		return
	_saiu = true
	portao.ativo = false
	Missoes.achar("nuvens")
	var esta := _cena
	davi._tocar(Kit.som("porta_aco"), -4, 0.9)
	davi._tocar(Kit.som("radio_lia"), -8, 1)
	legenda.emit("O rádio volta a chiar. A voz ainda vem do alto da montanha.", 5.0)
	await _esperar(5.0)
	if esta == _cena and is_inside_tree():
		Mochila.guardar()
		terminou.emit()

# ---------- estado ----------

func repor() -> void:
	_cena += 1
	_saiu = false
	_subindo = false
	eventos.erase("fita")
	davi.set_physics_process(true)
	davi.controle = true
	var s := passo()
	for i in 3:
		_por_ligada(i, s > i + 1 and s < 8)
		(chaves[i].get_meta("pivo") as Node3D).rotation.x = -0.6 if ligada[i] else 0.6
		_giro[i] = 1.0 if ligada[i] else 0.0
	_loops[3].play()
	mover("comando", s >= 4)
	mover("quinta", s >= 6)
	mover("baixo", false)
	mover("cima", s >= 10)
	_por_queda(s < 8)
	for f in _focos:
		_por_foco(f, s >= 11)
	if s == 11:                                      # quem volta depois de acender ja viu
		eventos["viu"] = true
	else:
		eventos.erase("viu")
	elevador = ESPERA if s == 9 else -1.0
	bicho._acao += 1
	bicho.ocupado = false
	bicho.visible = s < 10
	bicho.colocar(_em(RONDAS[{0: 6, 1: 6, 2: 7, 3: 6, 4: 0, 5: 0, 6: 0, 7: 0, 8: 1}.get(s, 7)]))
	_viu = 0.0
	_rota = []
	_mudar(RONDA)
	_pausa = 2.0
	if s == 9:
		_chama_ele(_em(Vector2(9.0, 2.6)))
	acertar()

func acertar() -> void:
	var s := passo()
	for i in 3:
		chaves[i].ativo = s == i + 1
	fita.ativo = s == 5 and not eventos.has("fita")
	volante.ativo = s == 7
	chamar.ativo = s == 8
	refletor.ativo = s == 10
	portao.ativo = s == 11 and eventos.has("viu") and not _saiu

func em_perigo() -> bool:
	return bicho.visible and modo in [MIRA, INVESTE]

func levando() -> Array:
	var p := davi.global_position
	if passo() < 1 or passo() > 9 or not SALAO.has_point(Vector2(p.x, p.z)):
		return []
	return [tr("Barulho e luz: ele não ouve, mas enxerga")] if ruidoso(p) else [tr("Silêncio e escuro: ele não enxerga, mas ouve")]

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	var p := davi.global_position
	var s := passo()
	match s:
		0: return Vector2(PORTA_X, 13)
		1, 2, 3: return Vector2(-5.2 if s == 2 else 5.2, EIXOS[s - 1])
		4: return Vector2(-11.5, -57) if p.z > -57 else Vector2(-10.5, -67.5)
		5: return Vector2(-6.9, -57.6) if p.x > -10 else Vector2(-10.5, -67.5) if p.z < -56 else Vector2(-11.5, -57)
		6: return Vector2(5.6, -67.5) if p.x < 4 and p.z > -69 else Vector2(5.6, -84)
		7: return Vector2(-3.6, -86)
		8:
			if p.y < -4.5:
				return Vector2(5.6, -82)
			if p.z < -69 or p.x > 4 and p.z < -56.5:
				return Vector2(4.5, -67.5)
			if p.z < -56.5:
				return Vector2(-10.5, -67.5) if p.x > -10 else Vector2(-11.5, -55)
			return Vector2(7.6, 3.6)
		9: return CABINE
		10: return Vector2(-7.6, -136.4)
		11: return PORTAO if eventos.has("viu") else Vector2.INF
	return Vector2.INF

# ---------- ele ----------

func _mudar(m: int) -> void:
	modo = m
	_t_modo = 0.0

func _voz(som: String, db: float) -> void:
	bicho.falar(som, db - (24.0 if ruidoso(bicho.global_position) else 0.0))

func _chama_ele(p: Vector3) -> void:
	if modo in [MIRA, INVESTE, TONTO] or not bicho.visible:
		return
	_isca = true
	_ultimo = p
	_rota = _caminho(p)
	_mudar(OUVIR)

## No silencio o salao inteiro devolve o som. Dentro do barulho ele nao ouve nada, nem a pedra.
func _escutar(p: Vector3, alcance: float, isca: bool) -> void:
	if passo() < 1 or passo() > 9 or not _pronto or _subindo or not bicho.visible or modo in [MIRA, INVESTE, TONTO] or modo == OUVIR and _isca and not isca:
		return
	if not SALAO.has_point(Vector2(p.x, p.z)) or ruidoso(p) or ruidoso(bicho.global_position):
		return
	if bicho.distancia(p) > alcance * (1.6 if isca else 2.4 * Nivel.sente()):
		return
	if modo != OUVIR:
		_voz("bufo", 0)
		_dizer("ouviu", "Ele ouviu. No silêncio, só agachado.", 4.0)
	_isca = isca
	_ultimo = p
	_rota = _caminho(p)
	_mudar(OUVIR)

func _limpo(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(bicho.global_position + Vector3.UP * 2.3 + bicho.frente() * 0.4, p, 1)
	q.exclude = [davi.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func ate_onde_ve() -> float:
	var d := 24.0 if davi.lanterna() else 20.0 if ruidoso(davi.global_position) else 6.5
	return d * (0.6 if davi.mov.agachado else 1.0)

func _ve() -> bool:
	var p := davi.global_position
	if davi.morto or not SALAO.has_point(Vector2(p.x, p.z)):
		return false
	var d := bicho.distancia(p)
	if d > ate_onde_ve() or d > 1.8 and bicho.frente().dot(((p - bicho.global_position) * Vector3(1, 0, 1)).normalized()) < 0.35:
		return false
	return _limpo(p + Vector3.UP * (0.5 if davi.mov.agachado else 1.35))

func _seguir(v: float) -> bool:
	while not _rota.is_empty() and bicho.distancia(_rota[0]) < 0.9:
		_rota.pop_front()
	if _rota.is_empty():
		bicho.parar()
		return true
	bicho.ir(_rota[0], v)
	return false

func _bicho(dt: float) -> void:
	_t_modo += dt
	var p := davi.global_position
	var ve := _ve()
	var ganho := (0.75 if davi.mov.agachado else 1.15) * (1.6 if bicho.distancia(p) < 6.0 else 1.0)
	_viu = clampf(_viu + (dt * ganho * Nivel.sente() if ve else -dt * 0.4), 0.0, 1.0)
	bicho._pes.volume_db = -34.0 if ruidoso(p) else 2.0
	match modo:
		RONDA:
			if _viu >= 0.9:
				_mirar()
			elif _seguir(1.7) and not bicho.ocupado:
				_pausa -= dt
				if _pausa < 0:
					_pausa = _rng.randf_range(1.2, 3.0)
					_rota = _caminho(_em(RONDAS.pick_random()))
		OUVIR:
			if _viu >= 0.75:
				_mirar()
			elif _seguir(3.6 if _isca else 2.7):
				if not eventos.has("cheirou"):
					eventos["cheirou"] = true
					_voz("bufo", -2)
				if _t_modo > 5.0 and _parado_ha(dt) > (5.0 if _isca else 3.2):
					eventos.erase("cheirou")
					_isca = false
					_pausa = 0.5
					_mudar(RONDA)
			else:
				_parado = 0.0
		MIRA:
			if _t_modo < 0.7:                         # fixa o alvo; depois disso, nao corrige mais
				_rumo = ((p - bicho.global_position) * Vector3(1, 0, 1)).normalized()
				bicho.rotation.y = rotate_toward(bicho.rotation.y, atan2(-_rumo.x, -_rumo.z), dt * 5.0)
			if _t_modo > 1.05:
				bicho._acao += 1
				bicho.ocupado = false
				_pegou = false
				_mudar(INVESTE)
		INVESTE:
			_investir(dt, p)
		TONTO:
			bicho.parar()
			if _t_modo > 3.4:
				_viu = 0.0
				_isca = false
				if _pegou:                                # depois de acertar, vai embora: da tempo de sumir de novo
					_rota = _caminho(_longe())
					_pausa = 2.0
					_mudar(RONDA)
				else:
					_rota = _caminho(_ultimo)
					_mudar(OUVIR)

var _parado := 0.0

func _parado_ha(dt: float) -> float:
	_parado += dt
	return _parado

func _mirar() -> void:
	_dizer("viu", "Ele vai correr reto. Fique atrás de uma máquina, ou saia de lado.", 4.5)
	bicho.parar()
	bicho._acao += 1
	bicho.ocupado = true
	bicho.anim.speed_scale = 1.3
	bicho.anim.play("Alerta", 0.2)
	_voz("urro", 6)
	_ultimo = davi.global_position
	_mudar(MIRA)

func _longe() -> Vector3:
	var q := _em(RONDAS[0])
	for k: Vector2 in RONDAS:
		if _em(k).distance_to(davi.global_position) > q.distance_to(davi.global_position):
			q = _em(k)
	return q

func _investir(dt: float, p: Vector3) -> void:
	var v := 8.0 * Nivel.rapidez()
	var quer := ((p - bicho.global_position) * Vector3(1, 0, 1)).normalized()
	if quer.dot(_rumo) > 0.6 and not _pegou:         # quase nao faz curva
		var a := rotate_toward(atan2(-_rumo.x, -_rumo.z), atan2(-quer.x, -quer.z), dt * 0.25)
		_rumo = Vector3(-sin(a), 0, -cos(a))
	bicho.rotation.y = atan2(-_rumo.x, -_rumo.z)
	bicho.ir(bicho.global_position + _rumo * 6.0, v)
	if not _pegou and not davi.morto and bicho.distancia(p) < 1.55 and p.y < 3.0 and SALAO.has_point(Vector2(p.x, p.z)):
		_pegou = true
		davi.ferir(Nivel.dano(1), bicho.global_position, REGRA)
	if _solido(bicho.global_position + _rumo * 1.7):
		bicho.parar()
		davi._tocar(Kit.som("nav_bate"), lerpf(0.0, -14.0, clampf(bicho.distancia(p) / 30.0, 0, 1)), 1.0)
		davi.cam.tremor = maxf(davi.cam.tremor, 1.1 * clampf(1.0 - bicho.distancia(p) / 30.0, 0.2, 1.0))
		bicho.agir("Golpe")
		_ultimo = p
		eventos["bateu"] = eventos.get("bateu", 0) + 1
		_mudar(TONTO)
	elif _t_modo > 4.0:
		_ultimo = p
		_mudar(TONTO)

# ---------- quadro a quadro ----------

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	var s := passo()
	_lago_mat.set_shader_parameter("agora", Time.get_ticks_msec() / 1000.0)
	for i in 5:
		var quer := 0.0 if i == 3 else (0.35 if s >= 8 else 1.0) if i == 4 else 1.0 if ligada[i] else 0.0
		_giro[i] = move_toward(_giro[i], quer, dt * 0.4)
		if i != 3:
			_giros[i].rotate_y(dt * _giro[i] * (3.2 if i == 4 else 7.0))
	for q: Ponto in chaves:
		if q.progresso > 0:
			(q.get_meta("pivo") as Node3D).rotation.x = lerpf(0.6, -0.4, q.progresso)
	if volante.progresso > 0:
		(volante.get_meta("roda") as Node3D).rotation.z += dt * 2.6
	var fora := p.z > 14.0
	_chuva.emitting = fora and s < 8
	if fora:
		_chuva.global_position = Vector3(p.x, p.y + 9.0, p.z)
	_som_chuva.volume_db = lerpf(_som_chuva.volume_db, -10.0 if fora else -38.0 if s >= 8 else -26.0, 1.0 - exp(-2.0 * dt))
	_amb.fog_density = lerpf(_amb.fog_density, 0.004 if p.y > 30.0 else 0.010, 1.0 - exp(-3.0 * dt))
	if not _pronto or _saiu:
		return
	if s == 0 and p.z < 12.6:
		Missoes.avancar(MISSAO, 0)
		abrigar(Vector2(PORTA_X, 11.0))
		acertar()
	elif s == 1 and p.z < 7.4:
		_dizer("entrou", "Quatro máquinas paradas. Ele anda entre elas, e ouve cada passo.", 5.0)
	elif s == 4 and COMANDO.has_point(Vector2(p.x, p.z)) and p.y > 3.6:
		Missoes.avancar(MISSAO, 4)
		abrigar(Vector2(-6.0, -63.0))
		acertar()
		legenda.emit("O painel tem cinco luzes. A quinta está verde.", 4.5)
	elif s == 6 and p.z < -83.6 and p.y < -4.0:
		Missoes.avancar(MISSAO, 6)
		abrigar(Vector2(5.6, -86.0))
		acertar()
		legenda.emit("A quinta máquina. Está limpa. Alguém cuida dela.", 5.0)
	elif s == 8 and p.z > -57.4 and p.z < -50 and p.y < 1.0 and not eventos.has("volta"):
		eventos["volta"] = true
		abrigar(Vector2(-11.5, -57.6))
		_dizer("mudo", "Nenhum barulho para cobrir você. Agachado, até o elevador.", 5.0)
	elif s == 9 and not _subindo:
		if elevador > 0:
			elevador -= dt
			if elevador <= 0:
				_chegou_elevador()
		elif _na_cabine(p) and not davi.morto:
			_subir()
	if s >= 1 and s <= 9 and bicho.visible and not GRUTA.has_point(Vector2(p.x, p.z)):
		_bicho(dt)
	var perto := bicho.distancia(p) if bicho.visible and SALAO.has_point(Vector2(p.x, p.z)) else INF
	_bate -= dt
	if perto < 14 and _bate < 0 and not davi.morto and s >= 1:
		_bate = lerpf(0.45, 1.2, clampf(perto / 14.0, 0, 1))
		_coracao.volume_db = lerpf(-6, -20, clampf(perto / 14.0, 0, 1))
		_coracao.play()

## A planta da usina.
func folha() -> Dictionary:
	return {"area": Rect2(-40, -112, 80, 156), "ruas": [Rect2(-14, 14, 28, 30), Rect2(-9, 8, 4, 6), SALAO, Rect2(-13, -69, 20, 13), Rect2(4, -83, 3.2, 14), GRUTA], "quadras": [],
		"marcas": [["SALÃO DAS MÁQUINAS", Vector2(0, -27)], ["COMANDO", Vector2(-3, -62)], ["ELEVADOR", Vector2(9.7, 6)]], "saidas": []}
