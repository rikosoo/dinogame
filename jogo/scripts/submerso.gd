class_name Submerso
extends Bairro
## Missao 15, O Laboratorio Submerso. Quatro salas em volta de um tanque, e o Espinossauro dentro dele. A voz de Lia,
## tocada nos alto-falantes, ainda manda nele: chama-se o animal para um canto e atravessa-se pelo outro.

const TANQUE := Rect2(-16, -16, 32, 32)
const SALAS := {"observacao": Rect2(-8, 16, 16, 15), "treino": Rect2(-30, -7, 14, 14), "arquivo": Rect2(-11, -30, 22, 14), "auditorio": Rect2(16, -8, 18, 16)}
const BORDAS: Array[Rect2] = [Rect2(-16, -16, 3.4, 32), Rect2(-16, 12.6, 12.4, 3.4), Rect2(-16, -16, 12, 3.4), Rect2(4, -16, 12, 3.4), Rect2(12.6, -16, 3.4, 19)]
const DESTROCOS := [Vector2(-14.2, 5.6), Vector2(-14.2, -9.0), Vector2(9.6, -14.2), Vector2(14.2, -6.6)]
const FALANTES := [Vector2(8, 15.6), Vector2(15.6, 9), Vector2(-15.6, 13.5)]      # um para cada painel
const CHAO := -0.5
const SECO := 0.3
const DURA := 30.0
const REGRA := "Ele sente a água se mexer.\nChame ele com a voz de Lia antes de atravessar."

var agua := 0.0
var espino: Nadador
var fitas: Array[Ponto] = []
var paineis: Array[Ponto] = []
var projetor: Ponto
var voz := 0.0                                   # segundos de fita que faltam
var falante := -1
var _objetos: Array[Node3D] = []
var _lampadas: Array[OmniLight3D] = []
var _bocas: Array[AudioStreamPlayer3D] = []
var _repete := 0.0
var _molhado := 0.0
var _quebrou := false
var _tela: MeshInstance3D
var _facho: SpotLight3D
var _bate := 0.0
var _coracao: AudioStreamPlayer
var _pisca: Array[OmniLight3D] = []

func altura(x: float, z: float) -> float:
	var p := Vector2(x, z)
	if SALAS.observacao.has_point(p):
		return SECO
	if TANQUE.has_point(p):
		return CHAO if BORDAS.any(func(r: Rect2) -> bool: return r.has_point(p)) else -3.6
	return CHAO

func fundura(x: float, z: float) -> float:
	return maxf(0.0, agua - altura(x, z))

## Para ele so existe o tanque. Nas bordas ele pisa, mas nao nada.
func _fundura_dele(x: float, z: float) -> float:
	if not TANQUE.grow(-1.0).has_point(Vector2(x, z)):
		return 0.0
	return 0.40 if altura(x, z) > -1.0 else 3.6

func molhado(p: Vector3) -> bool:
	return p.y < agua and fundura(p.x, p.z) > 0.05

func piso(p: Vector3) -> Array:
	return ["Concreto", 1.0]

func onde(p: Vector3) -> String:
	for n: String in SALAS:
		if SALAS[n].has_point(Vector2(p.x, p.z)):
			return n
	return "tanque"

func _ready() -> void:
	numero = 13
	missao = "submerso"
	meia = 40.0
	z_sul = 36.0
	z_norte = -36.0
	seguro = Vector2(0, 28.4)
	_rng.seed = 401
	add_to_group("lago")
	_ambiente()
	_montar_pecas()
	_encher()
	_paredes()
	_tanque()
	_observacao()
	_treino()
	_arquivo()
	_auditorio()
	_criar_davi(seguro, 0)
	Rugidos.criar(self, davi, ["bramido", "rugido"], 50, 110, 0.5)
	Restos.corpo(self, _em(Vector2(-8.0, -27.0)), 0.4, "Bento", true, true)
	Restos.rastro(self, [Vector2(-4, -22), Vector2(-8.0, -27.0)], altura, 0.9, 0.9)
	espino = _novo("spinosaurus", Vector3(0, 0, -2), 1.0, Nadador.new())
	espino.fundura = _fundura_dele
	espino.agua = agua
	espino.molhar = onda
	espino.desviar = desviar
	espino.sala = TANQUE
	espino.perto = func() -> Vector2: return Vector2.ZERO
	espino.preparar(davi)
	espino.dados = espino.dados.duplicate()
	espino.dados.regra = REGRA
	espino.mergulhar()
	espino.recolher()
	predadores.append(espino)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "central_loop", -24).play()
	Kit.fonte(self, "gotas_loop", -12).play()
	Missoes.achar(missao)
	Missoes.seguida = missao
	Caos.criar(self).submerso()
	repor()

func _ambiente() -> void:
	_noite()
	for q in get_children():                       # aqui nao ha lua
		if q is DirectionalLight3D or q is FogVolume:
			q.queue_free()
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color(0.004, 0.008, 0.008)
	_amb.ambient_light_color = Color(0.30, 0.44, 0.42)
	_amb.ambient_light_energy = 1.25
	_amb.fog_light_color = Color(0.018, 0.042, 0.040)
	_amb.fog_density = 0.012
	_amb.volumetric_fog_density = 0.018
	_amb.volumetric_fog_emission = Color(0.004, 0.010, 0.010)

func _encher() -> void:
	_criar_agua()
	_lago_mat.set_shader_parameter("cor", Color(0.020, 0.040, 0.036))
	_lago_mat.set_shader_parameter("horizonte", Color(0.075, 0.165, 0.150))
	_lago_mat.set_shader_parameter("alto", Color(0.006, 0.014, 0.014))
	_lago_mat.set_shader_parameter("lua_dir", Vector3(0, 1, 0))          # o rasgo no teto do tanque
	for r: Rect2 in [TANQUE, SALAS.treino, SALAS.arquivo, SALAS.auditorio]:
		var m := PlaneMesh.new()
		m.size = r.size
		m.material = _lago_mat
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = Vector3(r.get_center().x, agua, r.get_center().y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _piso(r: Rect2, y: float, mat: Material) -> void:
	l._bloco(l, Vector3(r.get_center().x, y - 0.15, r.get_center().y), Vector3(r.size.x, 0.3, r.size.y), mat)

func _teto(r: Rect2, y: float) -> void:
	l._bloco(l, Vector3(r.get_center().x, y + 0.15, r.get_center().y), Vector3(r.size.x + 0.4, 0.3, r.size.y + 0.4), _pele("LABORATORIO", 0))

func _paredes() -> void:
	var par := _pele("LABORATORIO", 1)
	var chao := _pele("LABORATORIO", 2)
	var conc := Sala.velho("concreto")
	# o tanque: 8 m de pe-direito
	l._muro(l, Vector2(-16, 16), Vector2(16, 16), 8.0, conc, [[10.0, 1.8, 0.25, 2.75], [18.5, 10.0, 1.0, 3.2]])
	l._muro(l, Vector2(-16, -16), Vector2(16, -16), 8.0, conc, [[9.0, 1.7, CHAO, 2.0], [23.0, 1.7, CHAO, 2.0]])
	l._muro(l, Vector2(-16, -16), Vector2(-16, 16), 8.0, conc, [[16.0, 1.7, CHAO, 2.0]])
	l._muro(l, Vector2(16, -16), Vector2(16, 16), 8.0, conc, [[16.0, 1.7, CHAO, 2.0]])
	for q: Array in [[Vector3(0, -2.1, 16.4), Vector3(33, 3.2, 0.9)], [Vector3(0, -2.1, -16.4), Vector3(33, 3.2, 0.9)], [Vector3(-16.4, -2.1, 0), Vector3(0.9, 3.2, 33)], [Vector3(16.4, -2.1, 0), Vector3(0.9, 3.2, 33)]]:
		l._bloco(l, q[0], q[1], conc)
	_piso(TANQUE, -3.6, conc)
	var rasgo := Rect2(-4, -5, 7, 8)                # por onde ele caiu, e por onde entra a luz
	for r: Rect2 in [Rect2(-16, -16, 32, 11), Rect2(-16, 3, 32, 13), Rect2(-16, -5, 12, 8), Rect2(3, -5, 13, 8)]:
		_teto(r, 8.0)
	for k in 9:
		var a := k * TAU / 9
		l._bloco(l, Vector3(rasgo.get_center().x + cos(a) * 3.9, 7.8, rasgo.get_center().y + sin(a) * 4.3), Vector3(1.6, 0.35, 1.1), conc, false, Vector3(0.4 * sin(k * 2.0), a, 0.5 * cos(k * 3.0)))
		l._bloco(l, Vector3(rasgo.get_center().x + cos(a) * 3.4, 7.2, rasgo.get_center().y + sin(a) * 3.8), Vector3(0.03, 1.4, 0.03), Sala.velho("escuro"), false, Vector3(0.3 * sin(k), 0, 0.4 * cos(k)))
	for r: Rect2 in BORDAS:
		l._bloco(l, Vector3(r.get_center().x, -2.05, r.get_center().y), Vector3(r.size.x, 3.1, r.size.y), chao)
	# dali para dentro e fundo
	for q: Array in [[Vector2(-12.5, -12.6), Vector2(-12.5, 12.6)], [Vector2(-12.6, 12.5), Vector2(-3.6, 12.5)], [Vector2(-3.5, 12.6), Vector2(-3.5, 16)], [Vector2(-12.6, -12.5), Vector2(-4, -12.5)], [Vector2(-3.9, -16), Vector2(-3.9, -12.5)], [Vector2(3.9, -16), Vector2(3.9, -12.5)], [Vector2(4, -12.5), Vector2(12.6, -12.5)], [Vector2(12.5, -12.6), Vector2(12.5, 3)], [Vector2(12.5, 3.1), Vector2(16, 3.1)]]:
		var a: Vector2 = q[0]
		var b: Vector2 = q[1]
		_parede(Vector3((a.x + b.x) / 2, 2, (a.y + b.y) / 2), Vector3(maxf(0.2, absf(b.x - a.x)), 9, maxf(0.2, absf(b.y - a.y)))).collision_layer = 8
	# as quatro salas
	for n: String in SALAS:
		var r: Rect2 = SALAS[n]
		_piso(r, altura(r.get_center().x, r.get_center().y), chao)
		_teto(r, 3.6)
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for k in 4:
			if k != {"observacao": 0, "treino": 1, "arquivo": 2, "auditorio": 3}[n]:         # esse lado e do tanque
				l._muro(l, c[k], c[(k + 1) % 4], 3.6, par)
	# da sala seca para a borda, uma rampa
	l._bloco(l, Vector3(-6, -0.24, 14.5), Vector3(1.9, 0.24, 3.35), chao, true, Vector3(-0.25, 0, 0))

func _tanque() -> void:
	var met := Sala.velho("metal")
	for q: Vector2 in DESTROCOS:
		_pedra(q, Sala.velho("concreto"), CHAO, 0.62)
	for x: float in [-14.6, 14.6]:                  # canos que correm pelo alto
		l._roda(l, Vector3(x, 6.4, 0), 0.28, 31.6, met).rotation.x = PI / 2
	for k in 4:
		l._bloco(l, Vector3(0, 7.7, -12 + k * 8), Vector3(31.8, 0.5, 0.4), Sala.velho("escuro"), false)
	# a grade por onde ele entrava, arrebentada
	l._bloco(l, Vector3(15.88, 0.6, 10.5), Vector3(0.06, 5.0, 6.4), l._cor(Color(0.003, 0.005, 0.005)), false)
	for k in 7:
		l._bloco(l, Vector3(15.7 - 0.5 * absf(sin(k * 1.9)), 0.6, 7.6 + k * 0.95), Vector3(0.10, 5.2, 0.10), met, false, Vector3(0.25 * sin(k * 2.2), 0, 0.3 * cos(k * 1.3)))
	var lua := SpotLight3D.new()
	lua.position = Vector3(-0.5, 14, -1)
	lua.rotation.x = -PI / 2
	lua.light_color = Color(0.58, 0.86, 0.82)
	lua.light_energy = 70.0
	lua.light_volumetric_fog_energy = 6.0
	lua.spot_range = 22
	lua.spot_angle = 20
	lua.shadow_enabled = true
	l.add_child(lua)
	for q: Vector3 in [Vector3(0, 5.0, -9), Vector3(0, 5.0, 9)]:
		l._luz(l, q, Color(0.42, 0.72, 0.70), 1.5, 17.0)
	for q: Array in [[Vector3(-15.4, 2.8, -2.4), 1.0], [Vector3(15.4, 2.8, -2.4), 1.0], [Vector3(-7, 2.7, -15.4), 1.0], [Vector3(7, 2.7, -15.4), 1.0], [Vector3(-6, 3.3, 15.4), 1.0]]:      # luz de emergencia sobre cada porta
		l._bola(l, q[0], 0.09, l._cor(Color(0.35, 1.0, 0.55), 4.0))
		_pisca.append(l._luz(l, q[0] + Vector3(-signf(q[0].x) * 0.5 if absf(q[0].x) > 15 else 0.0, 0, -signf(q[0].z) * 0.5 if absf(q[0].z) > 15 else 0.0), Color(0.35, 0.95, 0.60), 1.6, 10.0))
	for q: Vector2 in FALANTES:                     # alto-falante com uma lampada vermelha, que fica verde quando fala
		var g := Node3D.new()
		g.position = Vector3(q.x, 4.0, q.y)
		l.add_child(g)
		g.look_at_from_position(g.position, Vector3(0, 1, 0))
		l._bloco(g, Vector3.ZERO, Vector3(0.9, 0.9, 0.5), Sala.velho("escuro"), false)
		l._roda(g, Vector3(0, 0, -0.42), 0.40, 0.4, met, 0.14).rotation.x = PI / 2
		_lampadas.append(l._luz(g, Vector3(0, -0.2, -1.0), Color(1, 0.2, 0.1), 0.8, 7.0))
		var s := Kit.fonte3d(g, 70, 4)
		s.stream = Kit.som("lia_vem")
		_bocas.append(s)

## Mesa com microfone: dali se toca a fita nos alto-falantes.
func _painel(p: Vector3, giro: float, k: int) -> void:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = giro
	l.add_child(g)
	l._bloco(g, Vector3(0, 0.45, 0), Vector3(1.7, 0.9, 0.6), Sala.velho("metal"))
	l._bloco(g, Vector3(0, 1.0, -0.1), Vector3(1.5, 0.30, 0.4), Sala.velho("escuro"), true, Vector3(0.45, 0, 0))
	for i in 6:
		l._bola(g, Vector3(-0.55 + i * 0.22, 1.13, 0.06), 0.022, l._cor([Color(1, 0.6, 0.1), Color(0.2, 1, 0.4)][i % 2], 4.0))
	for s: float in [-0.35, -0.12]:
		l._roda(g, Vector3(s, 1.20, -0.02), 0.09, 0.03, l._cor(Color(0.55, 0.50, 0.42)))
	l._roda(g, Vector3(0.55, 1.35, 0.05), 0.012, 0.4, Sala.velho("escuro"))
	l._bola(g, Vector3(0.55, 1.56, 0.05), 0.04, l._cor(Color(0.05, 0.05, 0.05)))
	l._luz(g, Vector3(0, 1.7, 0.6), Color(1, 0.72, 0.40), 0.9, 4.5)
	var n := l._ponto(g, Vector3(0, 1.1, 0.25), "Tocar a voz no tanque", 0.0, 2.6)
	n.usado.connect(chamar.bind(k))
	paineis.append(n)

func _fita(p: Vector3, k: int) -> void:
	var g := Node3D.new()
	g.position = p
	l.add_child(g)
	l._bloco(g, Vector3(0, 0.03, 0), Vector3(0.22, 0.05, 0.15), l._cor(Color(0.62, 0.56, 0.44)), false, Vector3(0, 0.4, 0))
	l._luz(g, Vector3(0, 0.5, 0), Color(1, 0.80, 0.52), 0.7, 2.6)
	_objetos.append(g)
	var n := l._ponto(l, p + Vector3(0, 0.1, 0), "Pegar a gravação", 0.0, 2.6)
	n.usado.connect(_pegar_fita.bind(k))
	fitas.append(n)

func _nome(t: String, p: Vector3, giro: float) -> void:
	l._placa(l, tr(t), p, 0.0042, Color(0.72, 0.86, 0.78), Vector3(0, giro, 0))

func _observacao() -> void:
	var vid := StandardMaterial3D.new()             # o vidro grosso, sujo
	vid.albedo_color = Color(0.30, 0.48, 0.44, 0.13)
	vid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vid.roughness = 0.08
	l._bloco(l, Vector3(2.5, 2.1, 16), Vector3(10, 2.2, 0.06), vid)
	for k in 6:
		l._bloco(l, Vector3(-2.5 + k * 2.0, 2.1, 16), Vector3(0.10, 2.2, 0.16), Sala.velho("escuro"), false)
	_painel(Vector3(2.5, SECO, 17.6), 0.0, 0)
	# a escada de mao por onde ele desceu
	for s: float in [-0.3, 0.3]:
		l._bloco(l, Vector3(s, 1.95, 30.6), Vector3(0.06, 3.3, 0.06), Sala.velho("metal"), false)
	for k in 10:
		l._bloco(l, Vector3(0, 0.55 + k * 0.32, 30.6), Vector3(0.6, 0.04, 0.04), Sala.velho("metal"), false)
	l._luz(l, Vector3(0, 3.2, 29.6), Color(0.35, 0.95, 0.60), 1.3, 7.0)
	var g := Node3D.new()
	g.position = Vector3(-5.6, SECO, 24)
	l.add_child(g)
	l._modelo(g, "Mesa", Vector3.ZERO, Vector3(0, PI / 2, 0))
	_obstaculo(-5.6, 24, 1.0)
	l._modelo(l, "Armario", Vector3(7.3, SECO, 24.5), Vector3(0, -PI / 2, 0))
	l._modelo(l, "Armario", Vector3(7.3, SECO, 23.2), Vector3(0, -PI / 2, 0))
	l._modelo(l, "sala_hera1", Vector3(-7.9, SECO, 20), Vector3(0, PI / 2, 0))
	for k in 3:
		l._cadeira(l, Vector3(-1.0 + k * 1.7, SECO, 20.0 + 0.3 * (k % 2)), PI + k * 0.4, 0.0 if k else 1.4)
	_fita(Vector3(-5.6, SECO + 0.92, 24), 0)
	_nome("OBSERVAÇÃO", Vector3(2.5, 3.32, 16.12), 0.0)
	_nome("TREINO    ARQUIVO", Vector3(-6, 3.05, 16.12), 0.0)
	Pegavel.criar(self, "pedra", Vector3(4.6, SECO + 0.03, 22))
	Pegavel.criar(self, "pedra", Vector3(4.9, SECO + 0.03, 22.4))

func _treino() -> void:
	_nome("SALA DE TREINO", Vector3(-15.88, 2.35, 0), PI / 2)
	# gaiolas pequenas, cada uma com um alto-falante: comecavam filhotes
	for k in 4:
		var x := -28.6 + k * 2.9
		for s: float in [-1.1, 1.1]:
			for i in 2:
				l._bloco(l, Vector3(x + s, 0.6, -6.6 + i * 2.0), Vector3(0.08, 2.2, 0.08), Sala.velho("metal"))
		for i in 8:
			l._bloco(l, Vector3(x - 0.95 + i * 0.27, 0.6, -4.6), Vector3(0.03, 2.2, 0.03), Sala.velho("metal"), false)
		_parede(Vector3(x, 0.6, -4.6), Vector3(2.2, 2.2, 0.1))
		l._bloco(l, Vector3(x, 1.7, -4.6), Vector3(2.3, 0.08, 0.08), Sala.velho("metal"), false)
		l._bloco(l, Vector3(x, 1.9, -6.8), Vector3(0.4, 0.4, 0.2), Sala.velho("escuro"), false)
	l._modelo(l, "ossada", Vector3(-25.7, CHAO, -5.8), Vector3(0, 1.2, 0), 0.16)
	l._modelo(l, "Bancada", Vector3(-28.8, CHAO, 3.5), Vector3(0, PI / 2, 0))
	l._bloco(l, Vector3(-27.0, 0.16, 5.2), Vector3(1.6, 1.3, 1.0), Sala.velho("metal"))
	_fita(Vector3(-27.0, 0.82, 5.2), 1)
	_painel(Vector3(-20.5, CHAO, 5.9), PI, 1)
	l._luz(l, Vector3(-23, 2.9, 0), Color(0.60, 0.85, 0.80), 1.3, 11.0)
	l._modelo(l, "sala_raizes", Vector3(-29.0, 3.4, -1), Vector3.ZERO)

func _arquivo() -> void:
	_nome("ARQUIVO", Vector3(-7, 2.35, -15.88), 0.0)
	for q: Array in [[Vector2(-4.0, -21.8), 6.5], [Vector2(0, -21.0), 5.5], [Vector2(4.0, -21.8), 6.5]]:
		_estante(q[0], q[1], true, 0.6)
	for k in 5:
		l._modelo(l, "Armario", Vector3(-10.4, CHAO, -28.6 + k * 1.3), Vector3(0, PI / 2, 0))
	l._bloco(l, Vector3(0, 0.16, -28.6), Vector3(1.8, 1.3, 0.9), Sala.velho("metal"))
	_fita(Vector3(0, 0.82, -28.6), 2)
	_painel(Vector3(9.8, CHAO, -21), -PI / 2, 2)
	l._luz(l, Vector3(-7, 2.9, -22), Color(0.60, 0.85, 0.80), 1.0, 9.0)
	l._luz(l, Vector3(7, 2.9, -24), Color(0.60, 0.85, 0.80), 1.0, 9.0)
	for i in 60:                                  # papeis boiando
		var p := Vector2(_rng.randf_range(-10, 10), _rng.randf_range(-29.4, -17))
		l._bloco(l, Vector3(p.x, 0.012 + i * 0.0004, p.y), Vector3(0.21, 0.004, 0.30), l._cor(Color(0.62, 0.60, 0.50)), false, Vector3(0, _rng.randf() * TAU, 0))

func _auditorio() -> void:
	_nome("AUDITÓRIO", Vector3(15.88, 2.35, 0), -PI / 2)
	for i in 3:
		for k in 5:
			if (i * 5 + k) % 6 != 4:
				l._cadeira(l, Vector3(25.5 + i * 1.8, CHAO, -5.6 + k * 1.3 if k < 3 else -5.6 + k * 1.3 + 2.6), PI / 2, 1.3 if (i + k) % 5 == 0 else 0.0)
	var tm := l._cor(Color(0.60, 0.62, 0.58))
	_tela = l._bloco(l, Vector3(22, 1.9, -7.86), Vector3(4.6, 2.5, 0.04), tm, false)
	l._bloco(l, Vector3(22, 0.2, -2.6), Vector3(0.9, 1.4, 0.9), Sala.velho("metal"))
	l._bloco(l, Vector3(22, 1.08, -2.6), Vector3(0.36, 0.34, 0.6), Sala.velho("escuro"), false)
	for s: float in [-0.15, 0.25]:
		l._roda(l, Vector3(22.2, 1.42, -2.6 + s), 0.18, 0.03, l._cor(Color(0.35, 0.33, 0.30))).rotation.z = PI / 2
	_facho = SpotLight3D.new()
	_facho.position = Vector3(22, 1.15, -3.0)
	_facho.light_color = Color(0.85, 0.92, 0.80)
	_facho.light_energy = 14.0
	_facho.light_volumetric_fog_energy = 5.0
	_facho.spot_range = 9
	_facho.spot_angle = 27
	_facho.rotation.x = 0.14
	_facho.visible = false
	l.add_child(_facho)
	projetor = l._ponto(l, Vector3(22, 0.9, -2.3), "Tocar as três gravações", 0.0, 2.8)
	projetor.usado.connect(_ouvir_tudo)
	# a parede selada: chapas soldadas e marcas de fora para dentro
	l._bloco(l, Vector3(33.75, 1.4, 0), Vector3(0.35, 3.9, 4.4), Sala.velho("concreto"))
	for k in 4:
		l._bloco(l, Vector3(33.5, 0.2 + k * 0.85, 0), Vector3(0.12, 0.34, 4.8), Sala.velho("metal"), false, Vector3(0.05 * (k % 2), 0, 0))
	l._placa(l, tr("NÃO ABRA"), Vector3(33.4, 1.95, 0), 0.0075, Color(0.80, 0.16, 0.08), Vector3(0, -PI / 2, 0))
	l._luz(l, Vector3(31.8, 2.8, 0), Color(1, 0.24, 0.12), 1.2, 7.0)
	l._luz(l, Vector3(20, 2.9, 4), Color(0.60, 0.85, 0.80), 0.9, 9.0)

# ---------- estado ----------

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	eventos.erase("saida")
	davi.controle = true
	_calar()
	_quebrou = false
	_facho.visible = false
	for k in 3:
		var tem: bool = s >= [1, 3, 4][k]
		fitas[k].ativo = not tem and s == [0, 2, 3][k]
		_objetos[k].visible = not tem
	_religar()
	espino.recolher()
	espino.ativar(Vector3(2, 0, -2), Vector3(0, 0, 10))

func _religar() -> void:
	var s: int = Missoes.passo[missao]
	for k in 3:
		paineis[k].ativo = s >= [1, 3, 4][k] and s < 5 and voz <= 0 and not (k == 2 and _quebrou)
	for k in 3:
		fitas[k].ativo = s == [0, 2, 3][k]
	projetor.ativo = s == 5

func levando() -> Array:
	var n: int = [0, 1, 1, 2, 3, 3, 0][mini(Missoes.passo[missao], 6)]
	return [tr("Gravações de Lia") + "  " + str(n) + "/3"] if n else []

func alvo(id: String) -> Vector2:
	if id != missao or Missoes.feita(id):
		return Vector2.INF
	var aqui := onde(davi.global_position)
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	match Missoes.passo[id]:
		0: return Vector2(-5.6, 24)
		1: return Vector2(2.5, 18.4)
		2:
			if aqui == "treino":
				return Vector2(-27, 5.2)
			return Vector2(-6, 15.4) if aqui == "observacao" else (Vector2(-14.2, 12.6) if p.x > -11 and p.y > 10 else Vector2(-16.6, 0))
		3:
			if aqui == "arquivo":
				return Vector2(0, -28.6)
			if aqui == "treino":
				return Vector2(-20.5, 5.2) if voz <= 0 and not _dica.has("foi2") else Vector2(-15.4, 0)
			return Vector2(-14.2, -13.4) if p.y > -11 else Vector2(-7, -16.6)
		4:
			if aqui == "auditorio":
				return Vector2(22, -2.4)
			if aqui == "arquivo":
				return Vector2(9.2, -21) if voz <= 0 and not _quebrou else Vector2(7, -15.4)
			return Vector2(14.2, -13.4) if p.x < 11 and p.y < -11 else Vector2(16.6, 0)
		5: return Vector2(22, -2.4)
	return Vector2.INF

func em_perigo() -> bool:
	return espino.ativo and espino.estado in [Predador.ALERTA, Predador.ATAQUE]

func _pegar_fita(k: int) -> void:
	if not Missoes.avancar(missao, [0, 2, 3][k]):
		return
	_objetos[k].visible = false
	davi._tocar(Kit.som("item"), -6, 1)
	if k > 0:
		abrigar([Vector2.ZERO, Vector2(-22, 2), Vector2(2.2, -27)][k])
	_religar()
	var esta := _cena
	await _esperar(0.8)
	if esta != _cena or not is_inside_tree():
		return
	davi._tocar(Kit.som("lia_fita%d" % (k + 1)), 0, 1)
	legenda.emit(["[gravação] — Dia nove. Eu digo “vem”, e ele vem. Só comigo.", "[gravação] — Eles querem vender isso. Um animal que obedece é uma arma.", "[gravação] — Quem aprende a obedecer a uma voz aprende a usar uma voz."][k], 6.0)

## Toca a voz de Lia em um alto-falante do tanque. Ele larga tudo e vai.
func chamar(k: int) -> void:
	if voz > 0:
		return
	voz = DURA
	falante = k
	_repete = 0.0
	_dica["foi%d" % (k + 1)] = true
	davi._tocar(Kit.som("clique"), -4, 0.8)
	_religar()
	var q: Vector2 = FALANTES[k]
	espino.ouvir_voz(Vector3(q.x, 0, q.y), DURA)
	if k == 0 and Missoes.avancar(missao, 1):
		abrigar(Vector2(0, 19.6))
		_religar()
		legenda.emit("Ele conhece a voz dela.", 4.0)
	elif k == 0:
		_dizer("tempo", "A fita dura pouco. Vá enquanto ela fala.", 4.0)

func _calar() -> void:
	voz = 0.0
	if falante >= 0:
		_bocas[falante].stop()
	falante = -1

func _ouvir_tudo() -> void:
	if eventos.has("saida") or Missoes.passo[missao] != 5:
		return
	eventos["saida"] = true
	projetor.ativo = false
	davi.controle = false
	espino.recolher()
	_facho.visible = true
	davi._tocar(Kit.som("manivela"), -8, 1.3)
	await _esperar(1.6)
	davi._tocar(Kit.som("genesis_venda"), 0, 1)
	legenda.emit("[filme] — Senhores, imaginem: um exército que atende pelo nome.", 5.5)
	await _esperar(6.0)
	davi._tocar(Kit.som("lia_desliguem"), 0, 1)
	legenda.emit("[filme] — Desliguem o som. Tem uma aqui que já não obedece. Ela responde.", 6.0)
	await _esperar(6.5)
	Missoes.avancar(missao, 5)
	Missoes.achar("dentro")
	for k in 3:                                    # do outro lado da parede selada
		davi._tocar(Kit.som("batida"), 4, 0.55)
		davi.cam.tremor = maxf(davi.cam.tremor, 0.9)
		if k == 0:
			legenda.emit("Alguma coisa bate atrás da parede selada.", 4.5)
		await _esperar(1.5)
	eventos["fim"] = true
	terminou.emit()

# ---------- quadro a quadro ----------

func _process(_dt: float) -> void:
	_lago_mat.set_shader_parameter("agora", Time.get_ticks_msec() / 1000.0)
	for i in _pisca.size():
		_pisca[i].light_energy = 1.6 * (0.25 if sin(_t * 1.3 + i * 2.1) > 0.96 or sin(_t * 23.0 + i) > 0.985 else 1.0)
	for i in 3:
		_lampadas[i].light_color = Color(0.3, 1.0, 0.45) if i == falante else Color(1, 0.2, 0.1)
		_lampadas[i].light_energy = 2.2 if i == falante else 0.8
	if _facho.visible:
		_facho.light_energy = 14.0 + 3.0 * sin(_t * 41.0) * sin(_t * 17.0)

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	davi.agua = maxf(0.0, agua - p.y) if fundura(p.x, p.z) > 0 else 0.0
	if davi.morto or eventos.has("saida"):
		return
	if davi.agua > 0.2 and _molhado < 0.3 and davi.mov.impacto > 4.5 and onde(p) == "tanque":
		espino.susto(p)
	_molhado = 0.0 if davi.agua < 0.05 else _molhado + dt
	if davi.agua > 0.05 and davi.mov.deu_passo:
		onda(p, 0.25 if davi.mov.agachado else 0.8)
	_falar_voz(dt)
	_pulso(dt, p)
	if _t > 3.0:
		_dizer("entrou", "O tanque ocupa o prédio inteiro. Alguma coisa nada lá dentro.", 5.0)
	var aqui := onde(p)
	match Missoes.passo[missao]:
		2:
			if aqui == "treino":
				_dizer("treino", "Gaiolas de filhote, cada uma com um alto-falante. Aqui dentro ele não alcança.", 5.5)
		3:
			if aqui == "tanque" and voz <= 0:
				_dizer("sem", "Sem a voz, ele sente a água. Vá agachado ou volte ao painel.", 5.0)
		4:
			if aqui == "auditorio" and p.x > 17.5:
				Missoes.avancar(missao, 4)
				_calar()
				abrigar(Vector2(19, 1.5))
				_religar()
				_dizer("fim", "Um auditório. Era aqui que mostravam os animais para quem pagava.", 5.0)
			elif falante == 2 and voz < DURA - 7.0 and aqui == "tanque" and not _quebrou:
				_quebrou = true                       # a terceira vez nao dura
				_calar()
				espino.esquecer()
				_religar()
				davi._tocar(Kit.som("chiado"), -4, 1.6)
				legenda.emit("A fita arrebentou. Suba nos destroços e fique quieto.", 5.0)

func _falar_voz(dt: float) -> void:
	if voz <= 0:
		return
	voz -= dt
	_repete -= dt
	if _repete < 0:
		_repete = 4.6
		_bocas[falante].play()
	if voz <= 0:
		_calar()
		_religar()
		legenda.emit("A voz parou.", 2.5)

func _pulso(dt: float, p: Vector3) -> void:
	_bate -= dt
	var d := espino.distancia(p)
	if espino.ativo and d < 20 and _bate < 0:
		var k := 1.0 - d / 20.0
		_bate = lerpf(1.35, 0.6, k)
		_coracao.volume_db = lerpf(-22, -5, k)
		_coracao.play()
