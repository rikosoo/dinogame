class_name Carga
extends Passagem
## Secundaria Carga Viva: Davi leva no bau de um caminhao da Genesis um filhote de T. rex, a noite, por uma estrada
## de terra. A mae vem atras. O filhote chora quando o caminhao sacode, e o choro faz ela correr: dirigir macio e a defesa.
## Na ponte o motor morre, e e ela quem empurra. Na clareira, a porta abre.

const MISSAO := "carga"
const ONDE := Vector2(9.5, 131)                  # o caminhao, na Estrada Reta
const BANCO := Vector3(-0.55, 2.62, -2.15)       # os olhos de quem dirige
const COMECO_Z := 10.0
const MANADA_Z := -430.0
const GIGANTE_Z := -600.0
const PONTE := [-756.0, -808.0]
const MORRE_Z := -776.0
const CLAREIRA_Z := -1262.0
const FIM_Z := -1284.0
const LARGO := 3.6                               # meia largura da estrada
const MAXIMA := 12.5
const VIDAS := 4
const REGRA := "Ela segue o choro do filhote.\nDesvie dos buracos e das batidas: com o baú quieto, ela fica para trás."
const FOLHAS := ["“Carga viva. Pega-se o filhote no ninho e se dirige devagar. A mãe vem atrás sozinha, até dentro do curral. Nunca falhou.”",
	"“Trinta e uma viagens. Nenhuma mãe desistiu na estrada. Nenhuma saiu do curral.”",
	"“Hoje parei no meio do caminho e abri a porta. Fiquei no banco, de luz apagada. Ela me olhou pela janela e foi embora com ele.\nVão me descontar. Que descontem.”"]
## [z, quanto para o lado, o que e]
const PERIGOS := [[-70, 2.1, "carro"], [-128, -1.5, "buraco"], [-172, -2.2, "tronco"], [-214, 1.7, "buraco"], [-258, 2.2, "tronco"], [-302, -1.3, "buraco"], [-348, 1.5, "buraco"],
	[-496, -2.2, "carro"], [-540, 1.3, "buraco"], [-656, 2.2, "tronco"], [-700, -1.4, "buraco"], [-868, 2.1, "carro"], [-912, -2.2, "carro"], [-952, 1.5, "buraco"],
	[-992, -2.2, "tronco"], [-1032, 2.2, "tronco"], [-1074, -1.5, "buraco"], [-1112, 1.2, "buraco"], [-1152, -2.2, "carro"]]
const GESTO := "Rugir"
const CHEIRO := "Parado"
const BAIXA := -0.31                             # quanto ela se inclina para olhar pela janela
const JANELA := Vector3(-6.7, 0, -2.3)           # onde ela para para olhar quem dirige
enum {ESPERA, SEGUE, TONTA, PONTE_, EMPURRA, LONGE, PERTO, VAI}

var carro := Node3D.new()                        # o caminhao: frente em -z, origem no chao, entre os eixos
var p := Vector2.ZERO
var g := 0.0                                     # rumo; 0 olha para o norte
var v := 0.0
var medo := 0.0                                  # do filhote, 0 a 1
var bau := VIDAS
var ligado := false
var farol := true
var mae: Vulto
var filhote: Vulto
var modo := ESPERA
var manada: Array[Vulto] = []
var chave: Ponto
var alavanca: Ponto
var caderno: Ponto
var voltar: Ponto
var trombadas := 0
var _tm := 0.0                                   # tempo no modo
var _volante: Node3D
var _direcao := 0.0
var _yaw := INF
var _luzes: Array[Light3D] = []
var _tras: Array[Light3D] = []
var _lentes: Array[StandardMaterial3D] = []
var _porta_bau: Node3D
var _painel: OmniLight3D
var _vela: OmniLight3D
var _vp := SubViewport.new()
var _olho := Camera3D.new()
var _motor: AudioStreamPlayer
var _bate: AudioStreamPlayer
var _choro: AudioStreamPlayer3D
var _coracao: AudioStreamPlayer
var _t_choro := 2.0
var _t_bate := 0.0
var _coice := 0.0                                # descanso entre batidas
var _pulo := 0.0
var _obst2 := []                                 # [Vector2, raio, buraco]
var _r := FastNoiseLite.new()
var _de := COMECO_Z
var _quieto := 0.0
var _dica_t := 0.0

func passo() -> int:
	return Missoes.passo[MISSAO]

## O meio da estrada em cada z.
static func meio(z: float) -> float:
	var k := smoothstep(0.0, 90.0, -z) * (1.0 - smoothstep(1180.0, 1250.0, -z))
	return (20.0 * sin(z * 0.0105) + 8.0 * sin(z * 0.026 + 1.0)) * k

static func _na_ponte(z: float) -> float:
	return smoothstep(PONTE[0] + 8.0, PONTE[0], z) * smoothstep(PONTE[1] - 8.0, PONTE[1], z)

func _alt(x: float, z: float) -> float:
	var d := absf(x - meio(z))
	var h := 2.6 * sin(z * 0.0085) + 1.1 * sin(z * 0.021)
	var fora := smoothstep(5.0, 20.0, d) * (1.0 - smoothstep(40.0, 24.0, Vector2(x - meio(CLAREIRA_Z), z - CLAREIRA_Z).length()))
	h += (_r.get_noise_2d(x, z) * 3.0 + 1.6) * fora
	return h - 9.0 * _na_ponte(z) * smoothstep(2.4, 9.0, d)

func piso(_p: Vector3) -> Array:
	return ["Terra", 1.0]

func _ready() -> void:
	numero = 27
	missao = MISSAO
	meia = 60.0
	z_sul = 60.0
	z_norte = -1360.0
	seguro = Vector2(0, COMECO_Z)
	_rng.seed = 61
	_r.seed = 8
	_r.frequency = 0.03
	_noite()
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/chao_vale.gdshader")
	m.set_shader_parameter("grama", load("res://texturas/mato.png"))
	m.set_shader_parameter("rocha", load("res://texturas/folhico.png"))
	_malha_do_chao(m, func(x: float, z: float) -> Color:
		var d := absf(x - meio(z)) + _r.get_noise_2d(x * 7, z * 7) * 1.4
		var trilho := 1.0 - 0.45 * smoothstep(0.9, 0.1, absf(absf(x - meio(z)) - 1.1))
		return Color(0.34, 0.42, 0.26, 1).lerp(Color(1.9 * trilho, 1.5 * trilho, 1.15 * trilho, 0), 1.0 - smoothstep(3.4, 5.4, d)))
	_montar_pecas()
	_ponte()
	_perigos()
	_mata()
	_criar_davi(seguro, 0)
	_caminhao()
	mae = _novo("trex", _em(Vector2(meio(80), 58)), 1.0)
	mae.remove_from_group("animais")
	mae.giro = 1.6
	filhote = _novo("trex", _em(Vector2(0, 40)), 0.27)
	filhote.remove_from_group("animais")
	filhote.giro = 3.0
	filhote.forca = 0.0
	filhote._d = filhote._d.duplicate()
	filhote._d.pisada = "folhas"
	filhote._d.db = -14.0
	_manada()
	_motor = Kit.fonte(self, "motor_loop", -10)
	_bate = Kit.fonte(self, "batida", -4)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "vento_loop", -20).play()
	Kit.fonte(self, "insetos_loop", -24).play()
	Missoes.achar(MISSAO)
	Missoes.avancar(MISSAO, 0)
	Missoes.seguida = MISSAO
	repor()

## Fechar o jogo aqui devolve a Estrada Reta, ao lado do caminhao.
func guardar() -> void:
	Mochila.guardar()

func _noite() -> void:
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color(0.030, 0.042, 0.060)
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.36, 0.48, 0.66)
	_amb.ambient_light_energy = 0.42
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.fog_enabled = true
	_amb.fog_light_color = Color(0.048, 0.066, 0.092)
	_amb.fog_density = 0.020
	_amb.fog_sky_affect = 0.0
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_albedo = Color(0.75, 0.82, 0.92)
	_amb.volumetric_fog_density = 0.014
	_amb.volumetric_fog_length = 70
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.55
	_amb.ssao_radius = 1.2
	_amb.ssao_intensity = 2.0
	var w := WorldEnvironment.new()
	w.environment = _amb
	add_child(w)
	var lua := DirectionalLight3D.new()
	lua.light_color = Color(0.55, 0.70, 1.0)
	lua.light_energy = 0.24
	lua.light_specular = 0.0
	lua.light_volumetric_fog_energy = 0.3
	lua.shadow_enabled = true
	lua.directional_shadow_max_distance = 70
	lua.look_at_from_position(Vector3(-0.5, 0.75, -0.6) * 40, Vector3.ZERO)
	add_child(lua)

func _na_via(z: float, lado := 0.0) -> Vector2:
	return Vector2(meio(z) + lado, z)

## Para onde a estrada aponta em z, indo para o norte.
func _rumo(z: float) -> float:
	return atan2(-(meio(z - 2.0) - meio(z + 2.0)), 4.0)

func _ponte() -> void:
	var mad := Sala.velho("madeira")
	var z: float = PONTE[0] + 2.0
	while z > PONTE[1] - 2.0:
		var q := _na_via(z)
		l._bloco(l, _em(q, 0.02), Vector3(5.4, 0.14, 0.78), mad, false, Vector3(0, _rumo(z) + _rng.randf_range(-0.03, 0.03), 0))
		z -= 0.9
	z = PONTE[0] + 2.0
	while z > PONTE[1] - 2.0:
		for s: float in [-2.75, 2.75]:
			var q := _na_via(z, s)
			var y := altura(meio(z), z)
			l._bloco(l, Vector3(q.x, y + 0.45, q.y), Vector3(0.16, 1.3, 0.16), mad, false)
			l._bloco(l, Vector3(q.x, y + 0.95, q.y - 1.9), Vector3(0.09, 0.14, 3.9), mad, false, Vector3(0, _rumo(z - 1.9), 0))
			l._bloco(l, Vector3(q.x, y - 4.0, q.y), Vector3(0.3, 8.0, 0.3), mad, false)
		z -= 3.8

func _perigos() -> void:
	for q: Array in PERIGOS:
		var c := _na_via(q[0], q[1])
		match q[2]:
			"carro":
				_sucata(c, _rng.randf_range(-0.5, 0.5), [Color(0.42, 0.16, 0.12), Color(0.24, 0.30, 0.34), Color(0.45, 0.42, 0.36)].pick_random())
				_obst2.append([c + Vector2(0, -1.1), 1.0, false])
				_obst2.append([c + Vector2(0, 1.1), 1.0, false])
			"tronco":
				var s := signf(q[1])
				var t := l._roda(l, _em(c + Vector2(s * 1.6, 0), 0.42), 0.40, 6.0, Kit.material("casca"), 0.30)
				t.rotation = Vector3(0, 0.25, PI / 2 * s)
				for k in 3:
					_obst2.append([c + Vector2(s * (k * 1.5 - 0.9), 0), 0.55, false])
				l._bola(l, _em(c - Vector2(s * 1.3, 0), 0.55), 0.07, l._cor(Color(1.0, 0.25, 0.10), 2.2))
			"buraco":
				var m := l._cor(Color(0.02, 0.024, 0.03), 0.0, 0.06)
				var y := altura(c.x, c.y) + 0.035
				l._roda(l, Vector3(c.x, y, c.y), 1.0, 0.02, m).scale = Vector3(1, 1, 1.35)
				l._roda(l, Vector3(c.x + 0.6, y, c.y + 0.9), 0.55, 0.02, m)
				_obst2.append([c, 0.95, true])
	for k in 52:                                     # estacas com um pedaco de lata, que devolvem a luz do farol
		var z := -20.0 - k * 24.0
		if _na_ponte(z) > 0:
			continue
		var s := -1.0 if k % 2 else 1.0
		var e := _em(_na_via(z, s * 4.7))
		l._bloco(l, e + Vector3(0, 0.55, 0), Vector3(0.09, 1.1, 0.09), Sala.velho("madeira"), false)
		l._bloco(l, e + Vector3(0, 0.95, 0.06), Vector3(0.10, 0.14, 0.02), l._cor(Color(1.0, 0.62, 0.20), 1.3), false)
	# o curral vazio, na beira da clareira
	for k in 9:
		var a := PI * 0.15 + k * PI * 0.7 / 8.0
		var q := _na_via(CLAREIRA_Z) + Vector2(cos(a), -sin(a)) * 24.0
		l._bloco(l, _em(q, 2.2), Vector3(0.4, 4.8, 0.4), Sala.velho("madeira"), false, Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12)))

func _sucata(c: Vector2, giro: float, cor: Color) -> void:
	var k := l._grupo(c, giro)
	var lata := Sala.velho("metal").duplicate() as ShaderMaterial
	lata.set_shader_parameter("cor", cor * 1.6)
	l._bloco(k, Vector3(0, 0.62, 0), Vector3(1.75, 0.55, 4.2), lata, false)
	l._bloco(k, Vector3(0, 1.12, 0.25), Vector3(1.5, 0.55, 2.0), l._cor(Color(0.04, 0.05, 0.05), 0.0, 0.2), false)
	l._bloco(k, Vector3(0, 1.42, 0.25), Vector3(1.55, 0.08, 1.9), lata, false)
	for x: float in [-0.82, 0.82]:
		for z: float in [-1.35, 1.35]:
			l._roda(k, Vector3(x, 0.27, z), 0.32, 0.22, l._cor(Color(0.05, 0.05, 0.05))).rotation.z = PI / 2
		for z: float in [-2.12, 2.12]:
			l._bloco(k, Vector3(x * 0.8, 0.66, z), Vector3(0.22, 0.10, 0.02), l._cor(Color(1.0, 0.22, 0.10), 1.4), false)

func _mata() -> void:
	for tipo: Array in [["arvore1", 230, 1], ["arvore2", 230, 2], ["arvore3", 210, 3]]:
		var li := []
		for i in tipo[1]:
			var z := _rng.randf_range(-1345, 45)
			var lado := (1.0 if _rng.randf() < 0.5 else -1.0) * (7.5 + pow(_rng.randf(), 1.6) * 34.0)
			var q := _na_via(z, lado)
			if absf(q.x) > 56 or _na_ponte(z) > 0 or q.distance_to(_na_via(CLAREIRA_Z)) < 27 or absf(z - GIGANTE_Z) < 16 or absf(z - MANADA_Z) < 14 and absf(lado) < 24:
				continue
			li.append(_tr(q.x, q.y, _rng.randf_range(0.8, 1.35), 0.2, 0.06))
		_espalhar(tipo[0], li, 95.0, true, Color(0.9, 0.95, 0.9))
	var cap := []
	for i in 21000:
		var z := _rng.randf_range(-1320, 40)
		var lado := (1.0 if _rng.randf() < 0.5 else -1.0) * (4.4 + pow(_rng.randf(), 1.8) * 22.0)
		var q := _na_via(z, lado)
		if absf(q.x) < 57 and _na_ponte(z) < 0.5:
			cap.append(_tr(q.x, q.y, _rng.randf_range(0.7, 1.3)))
	_espalhar("capim", cap, 46.0, false, Color(1.0, 1.1, 0.9))

func _manada() -> void:
	for i in 5:
		var b := _novo("parasaurolophus", _em(_na_via(MANADA_Z - 6 + i * 3.0, -7.0 - i * 2.4)), [1.0, 0.9, 1.05, 0.5, 0.95][i])
		b.rotation.y = -PI / 2
		b.solido(false)
		manada.append(b)
	# o gigante parado, atravessado na estrada: passa-se por baixo dele
	var e := 1.75
	var gig := _novo("brachiosaurus", _em(_na_via(GIGANTE_Z, -0.5 * e)), e)
	gig.remove_from_group("animais")
	gig.rotation.y = PI / 2
	for q: Vector2 in [Vector2(0.8, -1.0), Vector2(-0.8, -1.0), Vector2(0.74, 2.0), Vector2(-0.74, 2.0)]:
		var w := gig.global_transform * Vector3(q.x, 0, q.y)
		_obst2.append([Vector2(w.x, w.z), 0.42 * e, false])

## O corpo do caminhao, igual parado na Estrada Reta e andando aqui.
static func corpo(l_: Lugares, k: Node3D, solido: bool) -> Node3D:
	var verde := Sala.velho("metal").duplicate() as ShaderMaterial
	verde.set_shader_parameter("cor", Color(0.50, 0.42, 0.28))
	var escuro := Sala.velho("escuro")
	var mad := Sala.velho("madeira")
	var b := func(c: Vector3, t: Vector3, m: Material, s := false, r := Vector3.ZERO) -> void: l_._bloco(k, c, t, m, s and solido, r)
	b.call(Vector3(0, 0.78, 0.2), Vector3(2.1, 0.28, 7.6), escuro)
	# cabine: vazada, para se ver de dentro
	b.call(Vector3(0, 1.18, -2.5), Vector3(2.4, 0.12, 2.1), escuro, true)
	b.call(Vector3(0, 1.55, -3.62), Vector3(2.4, 0.95, 0.30), verde, true)
	b.call(Vector3(0, 1.05, -3.70), Vector3(2.5, 0.36, 0.24), escuro)
	b.call(Vector3(0, 3.30, -2.5), Vector3(2.4, 0.10, 2.2), verde, true)
	b.call(Vector3(0, 2.2, -1.48), Vector3(2.4, 2.2, 0.08), verde, true)
	for x: float in [-1.17, 1.17]:
		b.call(Vector3(x, 1.62, -2.5), Vector3(0.08, 0.86, 2.1), verde, true)
		b.call(Vector3(x, 2.65, -3.52), Vector3(0.07, 1.35, 0.07), verde, false, Vector3(0.10, 0, 0))
		b.call(Vector3(x, 2.65, -1.55), Vector3(0.08, 1.30, 0.14), verde)
	b.call(Vector3(0, 3.22, -3.45), Vector3(2.4, 0.12, 0.12), verde)
	# o bau de tabuas, com frestas
	for y in 7:
		for x: float in [-1.22, 1.22]:
			b.call(Vector3(x, 1.22 + y * 0.33, 1.35), Vector3(0.07, 0.27, 5.4), mad)
		b.call(Vector3(0, 1.22 + y * 0.33, -1.32), Vector3(2.4, 0.27, 0.07), mad)
	b.call(Vector3(0, 1.0, 1.35), Vector3(2.5, 0.12, 5.5), escuro)
	b.call(Vector3(0, 3.46, 1.35), Vector3(2.55, 0.08, 5.5), verde)
	for z: float in [-1.3, 0.5, 2.2, 4.0]:
		for x: float in [-1.27, 1.27]:
			b.call(Vector3(x, 2.2, z), Vector3(0.08, 2.5, 0.12), escuro)
	if solido:
		b.call(Vector3(0, 2.2, 1.35), Vector3(2.5, 2.5, 5.4), escuro, true)
		k.get_child(k.get_child_count() - 2).visible = false
	for s: float in [-1.0, 1.0]:
		l_._bloco(k, Vector3(s * 1.275, 2.55, 1.3), Vector3(0.02, 0.62, 3.0), l_._cor(Color(0.72, 0.62, 0.36), 0.0, 0.9), false)
		l_._placa(k, l_.tr("CARGA VIVA"), Vector3(s * 1.292, 2.55, 1.3), 0.0068, Color(0.35, 0.05, 0.03), Vector3(0, s * PI / 2, 0))
		for z: float in [-2.75, 2.2, 3.3]:
			l_._roda(k, Vector3(s * 1.0, 0.5, z), 0.5, 0.36, l_._cor(Color(0.05, 0.05, 0.05))).rotation.z = PI / 2
	# a porta de tras, que desce e vira rampa
	var r := Node3D.new()
	r.position = Vector3(0, 1.08, 4.08)
	k.add_child(r)
	for y in 7:
		l_._bloco(r, Vector3(0, 0.16 + y * 0.33, 0), Vector3(2.4, 0.27, 0.08), mad, false)
	for x: float in [-0.9, 0.9]:
		l_._bloco(r, Vector3(x, 1.15, 0.06), Vector3(0.10, 2.3, 0.05), escuro, false)
	return r

func _caminhao() -> void:
	add_child(carro)
	_porta_bau = corpo(l, carro, false)
	var escuro := Sala.velho("escuro")
	var preto := l._cor(Color(0.035, 0.035, 0.038), 0.0, 0.7)
	# por dentro
	l._bloco(carro, Vector3(0, 1.98, -3.32), Vector3(2.26, 0.16, 0.52), preto, false, Vector3(0.12, 0, 0))
	l._bloco(carro, Vector3(-0.55, 2.11, -3.22), Vector3(0.62, 0.16, 0.20), preto, false)
	for x: float in [-0.70, -0.42]:
		l._roda(carro, Vector3(x, 2.12, -3.115), 0.042, 0.01, l._cor(Color(0.30, 0.34, 0.22), 0.05)).rotation.x = PI / 2
	for x: float in [-0.55, 0.55]:
		l._bloco(carro, Vector3(x, 1.50, -2.0), Vector3(0.85, 0.22, 0.75), Sala.velho("madeira"), false)
		l._bloco(carro, Vector3(x, 2.0, -1.62), Vector3(0.85, 0.85, 0.14), Sala.velho("madeira"), false)
	_volante = Node3D.new()
	_volante.position = Vector3(-0.55, 2.04, -2.86)
	_volante.rotation.x = 1.05
	carro.add_child(_volante)
	var aro := TorusMesh.new()
	aro.inner_radius = 0.215
	aro.outer_radius = 0.25
	l._malha(_volante, aro, Vector3.ZERO, preto)
	for a: float in [0.0, 2.1, 4.2]:
		l._bloco(_volante, Vector3(sin(a) * 0.11, 0, cos(a) * 0.11), Vector3(0.035, 0.02, 0.22), escuro, false, Vector3(0, a, 0))
	_painel = l._luz(carro, Vector3(-0.55, 2.30, -2.95), Color(1.0, 0.80, 0.50), 0.16, 1.5)
	# farois e lanternas
	for x: float in [-0.85, 0.85]:
		var lm := l._cor(Color(1.0, 0.92, 0.72), 5.0)
		_lentes.append(lm)
		l._roda(carro, Vector3(x, 1.42, -3.79), 0.15, 0.03, lm).rotation.x = PI / 2
		var f := SpotLight3D.new()
		f.position = Vector3(x, 1.45, -3.85)
		f.rotation = Vector3(-0.055, -x * 0.05, 0)
		f.light_color = Color(1.0, 0.90, 0.70)
		f.light_energy = 11.0
		f.spot_range = 62.0
		f.spot_angle = 30.0
		f.spot_attenuation = 0.75
		f.light_volumetric_fog_energy = 1.5
		f.shadow_enabled = x < 0
		carro.add_child(f)
		_luzes.append(f)
		var tm := l._cor(Color(1.0, 0.10, 0.05), 3.0)
		_lentes.append(tm)
		l._bloco(carro, Vector3(x, 0.95, 4.08), Vector3(0.24, 0.12, 0.03), tm, false)
	var tras := SpotLight3D.new()
	tras.position = Vector3(0, 1.3, 4.3)
	tras.rotation = Vector3(0.06, PI, 0)
	tras.light_color = Color(1.0, 0.16, 0.08)
	tras.light_energy = 9.0
	tras.spot_range = 26.0
	tras.spot_angle = 62.0
	tras.spot_attenuation = 0.8
	carro.add_child(tras)
	tras.light_volumetric_fog_energy = 0.6
	_tras.append(tras)
	_vela = l._luz(carro, Vector3(-2.6, 3.4, -1.0), Color(0.62, 0.78, 1.0), 0.0, 5.0)      # o luar na cara dela
	# o retrovisor do motorista
	_vp.size = Vector2i(420, 340)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.positional_shadow_atlas_size = 0
	add_child(_vp)
	_olho.fov = 34
	_olho.near = 0.1
	_olho.far = 160
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.055, 0.075, 0.105)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.54, 0.72)
	e.ambient_light_energy = 0.75
	e.fog_enabled = true
	e.fog_light_color = Color(0.070, 0.095, 0.130)
	e.fog_density = 0.016
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_olho.environment = e
	_vp.add_child(_olho)
	_olho.current = true
	var lugar := Vector3(-1.52, 2.62, -3.28)
	var olha := BANCO - lugar
	var espelho := Node3D.new()
	espelho.position = lugar
	espelho.rotation = Vector3(-atan2(olha.y, Vector2(olha.x, olha.z).length()), atan2(olha.x, olha.z), 0)
	carro.add_child(espelho)
	l._bloco(espelho, Vector3(0, 0, -0.03), Vector3(0.60, 0.50, 0.05), preto, false)
	l._bloco(carro, Vector3(-1.34, 2.62, -3.42), Vector3(0.36, 0.035, 0.035), preto, false)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.55, 0.445)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_texture = _vp.get_texture()
	mt.uv1_scale = Vector3(-1, 1, 1)
	mt.uv1_offset = Vector3(1, 0, 0)
	mt.disable_fog = true
	l._malha(espelho, qm, Vector3(0, 0, 0.0), mt)
	var aviso := Label3D.new()
	aviso.text = tr("OBJETOS NO ESPELHO ESTÃO MAIS PERTO DO QUE PARECEM")
	aviso.font_size = 20
	aviso.pixel_size = 0.00115
	aviso.width = 440
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD
	aviso.line_spacing = -4
	aviso.modulate = Color(0.92, 0.92, 0.88, 0.75)
	aviso.outline_size = 0
	aviso.position = Vector3(0, -0.175, 0.004)
	espelho.add_child(aviso)
	_choro = Kit.fonte3d(carro, 60, 0)
	_choro.position = Vector3(0, 2.0, 1.5)
	# o que se usa do banco
	chave = l._ponto(carro, Vector3(-0.26, 2.02, -3.02), "Segure para ligar o motor", 1.3, 2.4)
	chave.usado.connect(_girar_chave)
	l._bloco(chave, Vector3.ZERO, Vector3(0.02, 0.05, 0.05), l._cor(Color(0.9, 0.7, 0.3), 0.4), false)
	alavanca = l._ponto(carro, Vector3(0.02, 1.95, -2.55), "Segure para abrir o baú", 1.3, 2.4)
	alavanca.usado.connect(_abrir_bau)
	l._bloco(alavanca, Vector3(0, -0.18, 0), Vector3(0.03, 0.45, 0.03), escuro, false, Vector3(0.2, 0, 0))
	l._bola(alavanca, Vector3(0, 0.05, 0.04), 0.045, l._cor(Color(0.55, 0.06, 0.04), 0.3))
	caderno = l._ponto(carro, Vector3(0.62, 1.86, -3.02), "Ler o caderno do motorista", 0.0, 2.4)
	l._bloco(caderno, Vector3.ZERO, Vector3(0.24, 0.03, 0.18), l._cor(Color(0.62, 0.52, 0.34), 0.25), false, Vector3(0.35, 0.1, 0))
	caderno.usado.connect(_ler_caderno)
	voltar = l._ponto(carro, Vector3(-0.26, 2.02, -3.02), "Segure para voltar à estrada", 1.0, 2.4)
	voltar.usado.connect(func() -> void:
		voltar.progresso = 0.0
		if not eventos.has("fim"):
			eventos["fim"] = true
			davi._tocar(Kit.som("motor_pega"), -4, 1.0)
			terminou.emit())

func qualidade(n: int) -> void:
	super(n)
	_vp.size = [Vector2i(240, 194), Vector2i(330, 267), Vector2i(420, 340)][n]
	_luzes[0].shadow_enabled = n > 0

# ---------- estado ----------

func repor() -> void:
	super()
	var s := passo()
	_de = COMECO_Z if s < 2 else float(eventos.get("ck", COMECO_Z)) if s == 2 else MORRE_Z if s == 3 else PONTE[1] - 14.0 if s == 4 else CLAREIRA_Z
	p = _na_via(_de)
	g = _rumo(_de)
	v = 0.0
	medo = 0.0
	bau = VIDAS
	_direcao = 0.0
	_coice = 0.0
	_quieto = 0.0
	carro.rotation = Vector3.ZERO
	_porta_bau.rotation.x = 0.0 if s < 6 else 2.2
	filhote.visible = false
	filhote.ocupado = false
	mae._acao += 1
	mae.ocupado = false
	mae.rotation.x = 0.0
	_vela.light_energy = 0.0
	mae.visible = s < 7
	mae.parar()
	ligado = s in [2, 4] and _de != COMECO_Z
	farol = s != 3
	_acender_farois()
	eventos.erase("abrindo")
	_mudar(ESPERA)
	mae.colocar(_em(_na_via(minf(_de + 46.0, 56.0))), _em(_na_via(_de)))
	match s:
		2: ligado = true
		3: _mudar(PONTE_)
		4: ligado = true
		5: _mudar(LONGE)
		6:
			mae.colocar(_em(_na_via(_de + 24.0)), _em(_na_via(_de)))
			_soltar_filhote(true)
	if ligado:
		_mudar(SEGUE)
	_por_manada()
	_tocar_motor()
	_por_no_lugar()
	carro.reset_physics_interpolation()
	_sentar()
	acertar()

func _por_manada() -> void:
	for i in manada.size():
		var b := manada[i]
		b.ocupado = false
		b.parar()
		b.colocar(_em(_na_via(MANADA_Z - 6 + i * 3.0, -7.0 - i * 2.4)))
		b.rotation.y = -PI / 2
		b.set_meta("foi", false)

func acertar() -> void:
	var s := passo()
	chave.ativo = s == 1 or s == 3 and modo == EMPURRA
	chave.texto = "Segure para ligar o motor" if s == 1 else "Segure para pegar no tranco"
	chave.segurar = 1.3 if s == 1 else 0.6
	alavanca.ativo = s == 5
	caderno.ativo = s >= 7
	voltar.ativo = s >= 8

## Poe Davi no banco. O corpo dele nao anda: quem anda e o caminhao.
func _sentar() -> void:
	davi.controle = true
	davi.set_physics_process(false)
	davi.set_process_unhandled_input(false)
	davi.ferramentas.ocupadas = true
	davi._facho.visible = false
	davi._sem_dano = 0.0
	davi.mov.vel = Vector2.ZERO
	davi.cam.primeira = true
	davi.cam._troca = 0.0
	davi.cam.yaw = g
	davi.cam.pitch = -0.04
	_yaw = g
	davi.global_position = carro.global_transform * BANCO - Vector3.UP * 1.64
	davi.reset_physics_interpolation()

func _mudar(m: int) -> void:
	modo = m
	_tm = 0.0

func _acender_farois() -> void:
	for f in _luzes + _tras:
		f.visible = farol
	for i in _lentes.size():
		_lentes[i].emission_energy_multiplier = (5.0 if i % 2 == 0 else 3.0) if farol else 0.0
	_painel.visible = farol

func _tocar_motor() -> void:
	if ligado and not _motor.playing:
		_motor.play()
	elif not ligado:
		_motor.stop()

func em_perigo() -> bool:
	return modo in [SEGUE, TONTA, PONTE_, EMPURRA]

func levando() -> Array:
	var s := passo()
	if s < 2 or s > 5:
		return []
	return [tr("Filhote calmo") if medo < 0.35 else tr("Filhote agitado") if medo < 0.65 else tr("Filhote chorando"), tr("Baú inteiro  %d/%d") % [bau, VIDAS]]

func alvo(id: String) -> Vector2:
	if id != MISSAO or passo() not in [2, 4]:
		return Vector2.INF
	return _na_via(PONTE[0]) if passo() == 2 else _na_via(CLAREIRA_Z)

func folha() -> Dictionary:
	var via := []
	for k in 65:
		via.append(_na_via(20.0 - k * 20.0))
	return {"area": Rect2(-60, -1310, 120, 1350), "mato": 150, "vias": [via], "marcas": [["Ponte", _na_via(PONTE[0])], ["Clareira", _na_via(CLAREIRA_Z)]], "saidas": [["Estrada Reta", Vector2(0, 30)]]}

func guia(id: String) -> PackedVector2Array:
	var a := alvo(id)
	var r := PackedVector2Array()
	if a == Vector2.INF:
		return r
	var z := p.y - 14.0
	while z > a.y:
		r.append(_na_via(z))
		z -= 12.0
	r.append(a)
	return r

# ---------- o que ele faz do banco ----------

func _girar_chave() -> void:
	chave.progresso = 0.0
	var s := passo()
	davi._tocar(Kit.som("motor_pega"), 0, 1.0 if s == 1 else 1.15)
	ligado = true
	farol = true
	_acender_farois()
	_tocar_motor()
	if s == 1 and Missoes.avancar(MISSAO, 1):
		medo = 0.5
		mae.colocar(_em(_na_via(56.0)), _em(p))
		_mudar(SEGUE)
		mae.agir(GESTO, "rugido_curto", 8)
		legenda.emit("Ela ouviu. Dirija com W, A, S e D. Use o retrovisor.", 5.5)
	elif s == 3 and Missoes.avancar(MISSAO, 3):
		v = maxf(v, 6.5)
		medo = 0.3
		bau = VIDAS
		_mudar(TONTA)
		mae.agir(GESTO, "rugido_curto", 8)
		legenda.emit("Pegou. Ela empurrou o caminhão até o motor ligar.", 4.5)
	acertar()

func _buzinar() -> void:
	davi._tocar(Kit.som("buzina"), -2, 0.8)
	medo = minf(1.0, medo + 0.35)
	for b in manada:
		if absf(b.global_position.z - p.y) < 60:
			b.set_meta("foi", true)
			b.ir(_em(_na_via(b.global_position.z, 34.0)), 5.2)
	if modo in [PONTE_, EMPURRA] or passo() == 6 and modo == PERTO:
		_quieto = 0.0
		_tromba(false)

func _abrir_bau() -> void:
	if not Missoes.avancar(MISSAO, 5):
		return
	ligado = false
	_tocar_motor()
	davi._tocar(Kit.som("porta_aco"), -6, 0.8)
	create_tween().tween_property(_porta_bau, "rotation:x", 2.2, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_soltar_filhote(false)
	_dica_t = 5.0
	acertar()

## Ele desce pela rampa, da a volta no caminhao e para na frente, do lado do motorista.
func _soltar_filhote(ja: bool) -> void:
	filhote.visible = true
	var frente_ := carro.global_transform * Vector3(-4.6, 0, -11.0)
	if ja:
		filhote.colocar(_em(Vector2(frente_.x, frente_.z)), carro.global_position)
		_mudar(LONGE)
		eventos["abrindo"] = 0
		return
	var tras := carro.global_transform * Vector3(0, 0, 6.2)
	filhote.colocar(_em(Vector2(tras.x, tras.z)), tras + carro.global_basis.z * 5)
	filhote.falar("choro_rex1", 0)
	eventos["abrindo"] = 0
	_mudar(LONGE)
	var esta := _cena
	for q: Vector3 in [Vector3(-1.5, 0, 9.0), Vector3(-4.4, 0, 5.0), Vector3(-4.8, 0, -4.0), Vector3(-4.6, 0, -11.0)]:
		var w := carro.global_transform * q
		filhote.ir(_em(Vector2(w.x, w.z)), 2.3)
		await filhote.chegou
		if esta != _cena or not is_inside_tree():
			return
	filhote.colocar(filhote.global_position, carro.global_position)
	filhote.falar("choro_rex3", 2)

func _ler_caderno() -> void:
	davi._tocar(Kit.som("pagina"), -5, 1.0)
	if not ler("Caderno do motorista", FOLHAS):
		legenda.emit(FOLHAS[2], 7.0)
	if Missoes.avancar(MISSAO, 7):
		guardar()
		acertar()

# ---------- a estrada ----------

func _sacudir(quanto: float, som: String, db: float) -> void:
	medo = minf(1.0, medo + quanto)
	_pulo = 1.0
	davi.cam.tremor = maxf(davi.cam.tremor, 0.5 + quanto)
	_bate.stream = Kit.som(som)
	_bate.volume_db = db
	_bate.pitch_scale = _rng.randf_range(0.85, 1.05)
	_bate.play()

func _dirigir(dt: float) -> void:
	var manda := davi.controle and ligado and passo() in [2, 4]
	var gas := Input.get_action_strength("frente") if manda else 0.0
	var freio := Input.get_action_strength("tras") if manda else 0.0
	var vira := Input.get_axis("esquerda", "direita") if davi.controle and passo() in [2, 3, 4] else 0.0
	var via := meio(p.y)
	var fora := p.x - via
	var topo := MAXIMA if absf(fora) < LARGO + 0.6 else 6.5
	if gas > 0:
		v = move_toward(v, topo * gas, dt * (3.6 if v < topo else 5.0))
	elif modo != EMPURRA:
		v = move_toward(v, 0.0, dt * (0.9 if ligado else 4.5))
	if freio > 0:
		if v > 0.3:
			v = move_toward(v, 0.0, dt * 8.0)
			if v > 5.0:
				medo = minf(1.0, medo + dt * 0.10)
		else:
			v = move_toward(v, -2.5, dt * 2.0)
	if absf(fora) > LARGO + 0.6 and v > 3.0:         # o mato sacode
		medo = minf(1.0, medo + dt * 0.16)
		davi.cam.tremor = maxf(davi.cam.tremor, 0.35)
	_direcao = move_toward(_direcao, vira * 0.46 / (1.0 + absf(v) * 0.055), dt * 1.5)
	g -= v / 4.6 * tan(_direcao) * dt
	if vira == 0.0 and v > 1.0:                      # as rodas procuram o trilho
		g = lerp_angle(g, _rumo(p.y - 3.0), 1.0 - exp(-1.3 * dt))
	g = _rumo(p.y) + clampf(wrapf(g - _rumo(p.y), -PI, PI), -0.75, 0.75)
	p += Vector2(-sin(g), -cos(g)) * v * dt
	var limite := lerpf(8.0, 1.25, _na_ponte(p.y))
	fora = p.x - meio(p.y)
	if absf(fora) > limite:
		p.x = meio(p.y) + signf(fora) * limite
		if v > 3.0:
			medo = minf(1.0, medo + dt * 0.35)
			v = move_toward(v, 3.0, dt * 6.0)
	p.y = clampf(p.y, FIM_Z if passo() >= 4 else PONTE[1] + 4.0, 40.0)
	if p.y <= FIM_Z:
		v = 0.0
	_coice -= dt
	var frente_ := Vector2(-sin(g), -cos(g))
	var tudo := _obst2.duplicate()
	for b in manada:
		tudo.append([Vector2(b.global_position.x, b.global_position.z), 1.3 * b.scale.x, false, b])
	for o: Array in tudo:
		if absf(o[0].y - p.y) > 7.0:
			continue
		if o[2]:                                     # um buraco so vale para as rodas da frente
			var lado := (o[0] as Vector2) - (p + frente_ * 2.75)
			if _coice <= 0 and absf(lado.y) < 0.9 and absf(absf(lado.x) - 1.0) < 0.85 and absf(v) > 6.0:
				_coice = 1.2
				_sacudir(0.26, "batida_aco", -12)
				_dizer("buraco", "O filhote chora quando o caminhão sacode. Freie antes dos buracos ou desvie.", 5.0)
			continue
		for k: float in [2.9, 0.4, -2.6]:
			var c := p + frente_ * k
			var d: Vector2 = c - o[0]
			var folga: float = o[1] + 1.15 - d.length()
			if folga <= 0:
				continue
			p += (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * folga
			if absf(v) > 2.0 and _coice <= 0:
				_coice = 1.2
				_sacudir(0.45, "batida", -4)
				if o.size() > 3:
					(o[3] as Vulto).agir("Alerta", "trombone", 2)
			v = move_toward(v, 1.6 * signf(v), dt * 60.0)
	medo = maxf(0.0, medo - dt * 0.075)
	_pulo = move_toward(_pulo, 0.0, dt * 2.2)

func _por_no_lugar() -> void:
	var y := altura(p.x, p.y)
	var f := Vector2(-sin(g), -cos(g)) * 2.8
	var sobe := atan2(altura(p.x + f.x, p.y + f.y) - altura(p.x - f.x, p.y - f.y), 5.6)
	carro.position = Vector3(p.x, y + 0.05 + 0.10 * sin(_pulo * PI) + (0.004 * sin(_t * 70.0) if ligado else 0.0), p.y)
	if not davi.morto:
		carro.rotation = Vector3(sobe + 0.05 * _pulo * sin(_t * 22.0), g, 0.035 * _pulo * sin(_t * 17.0) + _direcao * v * 0.006)

func _process(dt: float) -> void:
	if not davi:
		return
	var y := carro.get_global_transform_interpolated().basis.get_euler().y
	if _yaw != INF:
		davi.cam.yaw += wrapf(y - _yaw, -PI, PI)
	_yaw = y
	if davi.morto:
		return
	davi.cam.primeira = true
	davi.cam.yaw = y + clampf(wrapf(davi.cam.yaw - y, -PI, PI), -2.5, 2.5)
	davi.cam.pitch = clampf(davi.cam.pitch, -0.9, 0.9)
	_volante.rotation = Vector3(1.05, 0, 0)
	_volante.rotate_object_local(Vector3.UP, -_direcao * 5.0)
	var t := carro.get_global_transform_interpolated()
	_olho.global_transform = Transform3D(t.basis * Basis.from_euler(Vector3(-0.045, PI - 0.02, 0)), t * Vector3(-1.85, 2.75, -3.0))
	_motor.pitch_scale = 0.85 + absf(v) / MAXIMA * 1.05
	_motor.volume_db = lerpf(-15.0, -7.0, absf(v) / MAXIMA)

func _physics_process(dt: float) -> void:
	_t += dt
	_tm += dt
	if davi.morto:
		return
	_dirigir(dt)
	_por_no_lugar()
	davi.global_position = carro.global_transform * BANCO - Vector3.UP * 1.64
	if Input.is_action_just_pressed("usar") and davi.controle and passo() in [2, 3, 4, 6]:
		_buzinar()
	if Input.is_action_just_pressed("lanterna") and davi.controle and passo() != 3:
		farol = not farol
		davi._tocar(Kit.som("clique"), -8, 0.9)
		_acender_farois()
	_atravessar()
	_a_mae(dt)
	_chorar(dt)
	var s := passo()
	if s == 1:
		_dizer("chave", "O motor vai chamar a mãe. Ela não larga o caminhão enquanto ouvir o filhote.", 6.0)
	elif s == 2:
		if p.y < -60:
			_dizer("macio", "Dirija macio. Com o filhote calmo, ela fica para trás.", 5.0)
		if p.y < MANADA_Z + 75:
			_dizer("manada", "Animais na estrada. Freie, ou buzine para abrir caminho. A buzina assusta o filhote.", 5.5)
		if p.y < GIGANTE_Z + 42:
			_dizer("gigante", "Dá para passar por baixo dele. Mire no meio.", 4.5)
		if p.y < GIGANTE_Z - 14 and float(eventos.get("ck", 0.0)) > GIGANTE_Z - 14:
			eventos["ck"] = GIGANTE_Z - 16
		if p.y < MORRE_Z and Missoes.avancar(MISSAO, 2):
			ligado = false
			farol = false
			_acender_farois()
			_tocar_motor()
			davi._tocar(Kit.som("motor_morre"), 0, 1.0)
			medo = 0.0
			_mudar(PONTE_)
			mae.colocar(_em(_na_via(p.y + 40.0)), _em(p))
			legenda.emit("O motor morreu. Fique quieto e olhe o retrovisor.", 5.0)
			acertar()
	elif s == 4 and p.y < CLAREIRA_Z + 20:
		_dizer("pare", "A clareira. Pare o caminhão.", 4.0)
		if absf(v) < 0.8 and Missoes.avancar(MISSAO, 4):
			v = 0.0
			legenda.emit("Ela parou também. Abra o baú.", 4.5)
			acertar()

## Os animais comecam a atravessar quando ele aparece na curva.
func _atravessar() -> void:
	if p.y > MANADA_Z + 135:
		return
	for i in manada.size():
		var b := manada[i]
		if not b.get_meta("foi", false):
			b.set_meta("foi", true)
			b.ir(_em(_na_via(b.global_position.z, 34.0)), 1.6 + 0.1 * (i % 3))

func _chorar(dt: float) -> void:
	_t_choro -= dt
	if _t_choro > 0 or passo() not in [1, 2, 3, 4, 5]:
		return
	_t_choro = lerpf(7.0, 1.6, medo) * _rng.randf_range(0.8, 1.2)
	_choro.stream = Kit.som("choro_rex%d" % _rng.randi_range(1, 3))
	_choro.volume_db = lerpf(-14.0, 4.0, medo)
	_choro.pitch_scale = _rng.randf_range(0.92, 1.08)
	_choro.play()

# ---------- ela ----------

func _atras() -> float:
	return mae.global_position.z - p.y

## Corre pela estrada, do lado do retrovisor.
func _corre(z: float, vel: float) -> void:
	mae.ir(_em(_na_via(z, -2.3 * smoothstep(45.0, 18.0, _atras()) * (1.0 - _na_ponte(z)) - 0.9 * _na_ponte(z))), vel)

## A cabecada no bau.
func _tromba(corre_: bool) -> void:
	trombadas += 1
	eventos["tromba"] = [p, v, medo]
	_sacudir(0.30, "cabecada", 2)
	davi.cam.tremor = 1.2
	if corre_:
		v = minf(v + 4.0, MAXIMA + 2.5)
	mae.agir(GESTO, "rugido_curto", 8)
	if not Nivel.paz():
		bau -= 1
	if bau <= 0:
		create_tween().tween_property(carro, "rotation:z", 1.35, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		ligado = false
		_tocar_motor()
		davi.set_process_unhandled_input(true)
		davi.ferir(Davi.VIDAS, mae.global_position, REGRA)
		return
	_dizer("tromba", "Ela bateu no baú. Acelere enquanto ela ruge.", 4.0)
	if corre_:
		_mudar(TONTA)
	elif modo in [PONTE_, EMPURRA]:
		_mudar(PONTE_)
		_tm = 6.0
		acertar()

func _a_mae(dt: float) -> void:
	var d := _atras()
	_t_bate -= dt
	if em_perigo() and d < 34 and _t_bate < 0:
		var k := 1.0 - d / 34.0
		_t_bate = lerpf(1.3, 0.5, k)
		_coracao.volume_db = lerpf(-22, -7, k)
		_coracao.play()
	match modo:
		SEGUE:
			if mae.ocupado:
				return
			var vel := lerpf(8.8, 14.2, medo) * Nivel.rapidez()
			if d > 62:                                  # nunca some de vez do espelho
				vel = maxf(vel, v + 2.0)
			if passo() == 4 and p.y < CLAREIRA_Z + 45:
				_mudar(LONGE)
				return
			_corre(mae.global_position.z - 9.0, vel)
			if d < 8.4:
				_tromba(true)
		TONTA:
			if _tm > 3.4 and not mae.ocupado:
				_mudar(SEGUE)
		PONTE_:                                         # vem andando, cheira o bau e resolve empurrar
			if _tm < 1.5 or mae.ocupado:
				return
			if d > 8.6:
				_corre(p.y + 8.2, 3.4)
				return
			mae.parar()
			if not eventos.has("cheirou"):
				eventos["cheirou"] = true
				mae.agir(CHEIRO, "respiro", 6)
				_choro.stream = Kit.som("choro_rex2")
				_choro.volume_db = -6
				_choro.play()
				_quieto = 0.0
				return
			_quieto += dt
			if _quieto > 2.2:
				eventos.erase("cheirou")
				_mudar(EMPURRA)
				davi._tocar(Kit.som("grunhido"), 2, 0.8)
				_dizer("tranco", "Ela está empurrando. Pegue no tranco!", 4.0)
				acertar()
		EMPURRA:
			var forca_ := sin(clampf(_tm / 7.0, 0, 1) * PI)
			v = move_toward(v, 3.6 * forca_, dt * 2.5)
			davi.cam.tremor = maxf(davi.cam.tremor, 0.30 * forca_)
			_corre(p.y + 7.6, maxf(1.2, v + 0.6))
			if _tm > 7.0 or p.y < PONTE[1] + 6.0:
				if p.y < PONTE[1] + 6.0:                # nao pegou ate o fim da ponte: ela puxa de volta a paciencia, e ele tenta de novo
					p.y = MORRE_Z
					p.x = meio(p.y)
				chave.progresso = 0.0
				_mudar(PONTE_)
				acertar()
		LONGE:
			_a_espera(dt)
		PERTO:
			_na_janela(dt)
		VAI:
			_indo()

## Na clareira: ela para a uns vinte metros enquanto o farol estiver na cara do filhote.
func _a_espera(dt: float) -> void:
	if mae.ocupado:
		return
	var z := maxf(p.y + 24.0, CLAREIRA_Z + 20.0)
	if absf(mae.global_position.z - z) > 3.0:
		mae.ir(_em(_na_via(z)), 6.0 if mae.global_position.z - z > 20 else 2.6)
		return
	mae.parar()
	if passo() == 5 and _tm > 2.0 and not eventos.has("chama"):
		eventos["chama"] = true
		mae.agir(GESTO, "rosnado", 4)
	if passo() != 6:
		return
	_dica_t -= dt
	if farol:
		_quieto = 0.0
		if _dica_t < 0:
			_dica_t = 14.0
			legenda.emit("Ela não vem com a luz acesa. Apague os faróis com F e fique quieto.", 5.0)
		return
	if filhote.destino != Vector3.INF:
		return
	_quieto += dt
	if _quieto > 1.5:
		_quieto = 0.0
		_mudar(PERTO)
		eventos.erase("olhou")
		var w := carro.global_transform * Vector3(-7.0, 0, 7.5)
		mae.ir(_em(Vector2(w.x, w.z)), 2.6)

## A cabeca dela para na altura da janela.
func _na_janela(dt: float) -> void:
	if mae.ocupado:
		return
	if farol:
		mae.agir(GESTO, "rugido_curto", 8)
		davi.cam.tremor = 1.1
		create_tween().tween_property(mae, "rotation:x", 0.0, 0.4)
		_mudar(LONGE)
		_dica_t = 1.0
		return
	if mae.destino != Vector3.INF:
		return
	if not eventos.has("olhou"):
		eventos["olhou"] = true
		var w := carro.global_transform * JANELA
		mae.ir(_em(Vector2(w.x, w.z)), 1.5)
		return
	var vira := atan2(-(carro.global_position.x - mae.global_position.x), -(carro.global_position.z - 2.3 - mae.global_position.z)) + 0.32
	if absf(wrapf(mae.rotation.y - vira, -PI, PI)) > 0.06 and _quieto <= 0:
		mae.rotation.y = rotate_toward(mae.rotation.y, vira, dt * 0.9)
		return
	if _quieto <= 0:
		mae.anim.speed_scale = 0.7
		mae.agir(CHEIRO, "respiro", 8)
		_quieto = 0.01
		create_tween().tween_property(mae, "rotation:x", BAIXA, 1.3).set_trans(Tween.TRANS_SINE)
		create_tween().tween_property(_vela, "light_energy", 0.7, 1.5)
		return
	_quieto += dt
	if _quieto > 2.5:
		_mudar(VAI)
		create_tween().tween_property(_vela, "light_energy", 0.0, 1.5)
		create_tween().tween_property(mae, "rotation:x", 0.0, 1.3).set_trans(Tween.TRANS_SINE)
		mae.falar("rosnado", -4)
		filhote.falar("choro_rex2", -4)
		var w := carro.global_transform * Vector3(-7.5, 0, -14.0)
		mae.ir(_em(Vector2(w.x, w.z)), 2.6)

func _indo() -> void:
	if not mae.visible:
		return
	if mae.destino == Vector3.INF:
		mae.ir(_em(_na_via(CLAREIRA_Z - 78.0, -22.0)), 3.0)
	if _tm > 4.5 and filhote.destino == Vector3.INF:
		filhote.ir(_em(_na_via(CLAREIRA_Z - 76.0, -19.0)), 2.7)
	if _tm > 17.0:
		mae.visible = false
		filhote.visible = false
		mae.parar()
		filhote.parar()
		if Missoes.avancar(MISSAO, 6):
			_porta_luvas()

func _porta_luvas() -> void:
	acertar()
	davi._tocar(Kit.som("clique"), -4, 0.7)
	_painel.visible = true
	legenda.emit("O porta-luvas abriu com as batidas. Tem um caderno dentro.", 5.0)

# ---------- na Estrada Reta ----------

## O caminhao parado perto da placa da aldeia. Esta sempre la; a tarefa so abre depois do portao da cidade.
static func montar(c: Planicie) -> void:
	var k := c.l._grupo(ONDE, 0.12)
	var porta := corpo(c.l, k, true)
	var acabou := Missoes.feita(MISSAO)
	if acabou:
		porta.rotation.x = 2.2
		return
	c.batentes.append(Rect2(ONDE - Vector2(1.6, 4.2), Vector2(3.2, 8.4)))
	for z: float in [-3.0, -1.0, 1.0, 3.0]:
		c._obstaculo(ONDE.x, ONDE.y + z, 1.4)
	if not Missoes.feita("estrada"):
		return
	c.l._luz(k, Vector3(0, 2.0, 5.2), Color(1.0, 0.72, 0.42), 0.9, 5.0)
	var som := Kit.fonte3d(k, 60, -2)
	som.position = Vector3(0, 2.0, 1.5)
	var tempo := Timer.new()
	tempo.wait_time = 9.0
	tempo.autostart = true
	tempo.timeout.connect(func() -> void:
		som.stream = Kit.som("choro_rex%d" % randi_range(1, 3))
		som.play()
		if Missoes.achada(MISSAO) or c.davi.global_position.distance_to(k.global_position) > 45:
			return
		Missoes.achar(MISSAO)
		c.legenda.emit("Alguma coisa chora dentro daquele caminhão.", 5.0))
	k.add_child(tempo)
	var fresta := c.l._ponto(k, Vector3(0, 1.5, 4.5), "Olhar pela fresta", 0.0, 2.6)
	fresta.usado.connect(func() -> void:
		Missoes.achar(MISSAO)
		if not c.ler("Pregado na porta", ["“O filhote entrou atrás de comida e a porta caiu. Se abrir aqui, a mãe vem pela aldeia.”", "“Tem uma clareira no fim da estrada velha. Alguém precisa levar o caminhão até lá e abrir a porta. O motor pega. Ninguém teve coragem.”"]):
			c.legenda.emit("Um filhote de T. rex. A mãe deve estar por perto.", 5.0))
	c.l._bloco(fresta, Vector3(0.5, 0.35, -0.33), Vector3(0.30, 0.40, 0.01), c.l._cor(Color(0.84, 0.79, 0.66), 0.10, 0.9), false, Vector3(0, 0, 0.06))
	var entra := c.l._ponto(k, Vector3(-1.45, 1.4, -2.4), "Segure para entrar no caminhão", 0.8, 2.6)
	entra.usado.connect(func() -> void:
		entra.progresso = 0.0
		if c.em_perigo():
			c.legenda.emit("Agora não.", 2.0)
			return
		if c.eventos.has("carga"):
			return
		c.eventos["carga"] = true
		c.davi.controle = false
		Missoes.achar(MISSAO)
		c.abrigar(ONDE + Vector2(-3.4, -2.4))
		c.terminou.emit())

## Quem ja passou da estrada fica sabendo pelo radio.
static func chamar(c: Regiao) -> void:
	Missoes.achar(MISSAO)
	c.legenda.emit("[rádio] — Aqui é da aldeia. Tem um caminhão parado no começo da Estrada Reta, e alguma coisa chora dentro dele.", 7.5)
