class_name Visitantes
extends Bairro
## Missao Esperem no Refeitorio: o centro de visitantes da Genesis, entre a Sirene e o Pantano.
## Quarenta e uma pessoas receberam a ordem de esperar no refeitorio, e a porta foi trancada por fora. Davi solta a
## corrente, e tres Deinonychus entram atras dele. O aviso gravado que prendeu todo mundo ali serve de isca.
## Depois da cozinha e do despacho, a saida e correndo, ate o onibus que nunca foi buscar ninguem.

const MISSAO := "refeitorio"
const ALT := 4.2
const TUDO := Rect2(-14, -20, 48, 40)
const REFEITORIO := Rect2(-14, -20, 22, 20)
const PORTA := Vector2(-4, 0)                    # do saguao para o refeitorio
const PORTA_COZ := Vector2(8, -9.5)
const PORTA_GAR := Vector2(18, -3)
const GRADE := Vector2(24, -17)
const CAIXA := Vector2(-12.4, -1.9)              # embaixo do alto-falante
const NARA := Vector2(-12.7, -18.7)
const ESPERA := Vector2(-12.3, -17.7)            # onde ele recomeca com os tres la dentro
const MESAS := [Vector2(-10.5, -4.5), Vector2(-10.5, -8.5), Vector2(-10.5, -12.5), Vector2(-10.5, -16.5), Vector2(-3.5, -4.5), Vector2(-3.5, -8.5),
	Vector2(-3.5, -12.5), Vector2(-3.5, -16.5), Vector2(3.5, -4.5), Vector2(3.5, -8.5), Vector2(3.5, -12.5), Vector2(3.5, -16.5)]
const TAMPO := 0.79
const BANDEJAS := [Rect2(-8.0, -11.2, 2.1, 1.5), Rect2(-1.1, -15.3, 2.2, 1.6), Rect2(5.9, -13.4, 1.7, 2.0)]
const REGRA := "Os três procuram juntos, e um deles sobe nas mesas.\nAgache atrás delas e use o aviso gravado para tirá-los do caminho."
## Por onde cada um anda: um a frente, um no meio, um no fundo. Trocam de lugar com o tempo.
const RONDA_P := [[Vector2(-13.2, -6.5), Vector2(-7, -2.4), Vector2(0, -2.6), Vector2(6.8, -6.5), Vector2(-3, -6.5)],
	[Vector2(-7.2, -8.6), Vector2(-1.2, -10.4), Vector2(3.5, -10.5), Vector2(6.9, -10.6), Vector2(-10, -10.5)],
	[Vector2(-7, -14.5), Vector2(0.2, -17.2), Vector2(6.8, -18.4), Vector2(-3.5, -18.6), Vector2(3.5, -14.5)]]
const BANCO := Vector3(0.62, 0.56, 4.0)          # os pes de Davi no lugar do motorista, no onibus
const VEM := 3.2                                 # segundos de vantagem antes de os tres entrarem na garagem
enum {RONDA, OUVIR, CACA, FOGE, MESA}

var livro: Ponto
var corrente: Ponto
var chave: Ponto
var paineis: Array[Ponto] = []
var carrinho: Ponto
var cozinha: Ponto                               # a porta trancada
var fita: Ponto
var mapa: Ponto
var garagem: Ponto
var grade: Ponto
var porta_onibus: Ponto
var freio: Ponto
var bichos: Array[Vulto] = []
var aviso := 0.0                                 # segundos que o aviso ainda toca
var recarga := 0.0
var fechada := 0.0                               # segundos que a grade ainda aguenta
var fuga := -1.0                                 # ha quanto tempo ele corre
var onibus: Node3D
var _grade_a := AStarGrid2D.new()
var _pronto := false
var _folhas: Array[Node3D] = []                  # as duas da porta do refeitorio
var _elos: Node3D
var _barra := {}                                 # nome -> corpo que barra a passagem
var _folha_coz: Node3D
var _folha_gar: Node3D
var _folha_grade: Node3D
var _persiana: Node3D
var _portao: Node3D
var _som_aviso: AudioStreamPlayer3D
var _som_batida: AudioStreamPlayer3D
var _radio: AudioStreamPlayer
var _coracao: AudioStreamPlayer
var _bate := 0.0
var _murro := 2.0
var _entram := 0.0
var _barulho_t := -9.0
var _yaw_onibus := 0.0
var _anda_onibus := -1.0
var _trepado: Vulto
var _farol: Array[SpotLight3D] = []

func passo() -> int:
	return Missoes.passo[MISSAO]

func piso(p: Vector3) -> Array:
	var q := Vector2(p.x, p.z)
	if BANDEJAS.any(func(r: Rect2) -> bool: return r.has_point(q)):
		return ["Metal", 2.2]
	return ["Concreto", 1.0]

func _ready() -> void:
	numero = 33
	missao = MISSAO
	meia = 50.0
	z_sul = 64.0
	z_norte = -30.0
	seguro = Vector2(0, 17.4)
	_rng.seed = 41
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color(0.03, 0.045, 0.065)
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.36, 0.46, 0.58)
	_amb.ambient_light_energy = 0.66
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.fog_enabled = true
	_amb.fog_light_color = Color(0.022, 0.032, 0.044)
	_amb.fog_density = 0.016
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.6
	_amb.ssao_radius = 1.4
	_amb.ssao_intensity = 3.0
	_amb.adjustment_enabled = true
	_amb.adjustment_contrast = 1.06
	var w := WorldEnvironment.new()
	w.environment = _amb
	add_child(w)
	_malha_do_chao(Sala.velho("concreto"), func(_x: float, _z: float) -> Color: return Color.WHITE)
	_montar_pecas()
	_paredes()
	_deposito()
	_saguao()
	_refeitorio()
	_cozinha()
	_despacho()
	_garagem()
	_la_fora()
	_criar_davi(seguro, 0.0)
	for i in 3:
		var b := _novo("deinonychus", _em(Vector2(-4 + i, 3)), 1.0 - 0.04 * i)
		b.remove_from_group("animais")
		b.corpo = 0.3
		b.giro = 6.5
		b.atingido.connect(func(_q: String) -> void:
			if b.visible and fuga < 0:
				_foge(b))
		bichos.append(b)
	_radio = Kit.fonte(self, "chiado", -4)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "vento_loop", -24).play()
	Kit.fonte(self, "gotas_loop", -27).play()
	Ruido.ouvido.connect(func(p: Vector3, a: float) -> void:
		if piso(p)[0] == "Metal" and p.distance_to(davi.global_position) < 1.0 and _t - _barulho_t > 0.7:
			_barulho_t = _t
			davi._tocar(Kit.som("talheres"), -8 if a > 6 else -20, _rng.randf_range(0.9, 1.15))
			if a > 6:
				_dizer("bandejas", "Bandejas no chão. Dê a volta, ou passe agachado e bem devagar.", 4.5)
		_escutar(p, a, false))
	Ruido.distracao.connect(func(p: Vector3, a: float, _s: String) -> void: _escutar(p, a, true))
	Missoes.achar(MISSAO)
	Missoes.avancar(MISSAO, 0)
	Missoes.seguida = MISSAO
	repor()
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_inside_tree():
		_fazer_grade()

# ---------- por onde os bichos passam ----------

func _celula(q: Vector2) -> Vector2i:
	return Vector2i(floori((q.x + 15.0) / 0.5), floori((q.y + 21.0) / 0.5))

func _fazer_grade() -> void:
	_grade_a.region = Rect2i(0, 0, 100, 72)
	_grade_a.cell_size = Vector2(0.5, 0.5)
	_grade_a.offset = Vector2(-14.75, -20.75)
	_grade_a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grade_a.update()
	var f := SphereShape3D.new()
	f.radius = 0.34
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.collision_mask = 1
	q.exclude = [davi.get_rid()]
	for k: String in _barra:                          # as portas abrem e fecham: nao contam como parede
		q.exclude = q.exclude + [(_barra[k] as StaticBody3D).get_rid()]
	var e := get_world_3d().direct_space_state
	for i in 100:
		for j in 72:
			var p := _grade_a.get_point_position(Vector2i(i, j))
			q.transform.origin = Vector3(p.x, 0.62, p.y)
			_grade_a.set_point_solid(Vector2i(i, j), not TUDO.grow(-0.2).has_point(p) or not e.intersect_shape(q, 1).is_empty())
	_pronto = true

func _livre_em(q: Vector2) -> Vector2i:
	var c := _celula(q)
	for r in 6:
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

func _rota(b: Vulto, p: Vector3) -> Array:
	if not _pronto:
		return []
	var r := []
	for q: Vector2 in _grade_a.get_point_path(_livre_em(Vector2(b.global_position.x, b.global_position.z)), _livre_em(Vector2(p.x, p.z))):
		r.append(_em(q))
	if r.size() > 1:
		r.pop_front()
	return r

# ---------- o predio ----------

## Uma passagem que se abre e se fecha: a folha que se ve e o corpo que barra.
func _fechar_vao(nome: String, p: Vector3, tam: Vector3) -> void:
	var s := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = tam
	f.shape = c
	s.position = p
	s.add_child(f)
	l.add_child(s)
	_barra[nome] = s

func _barrar(nome: String, sim: bool) -> void:
	(_barra[nome] as StaticBody3D).collision_layer = 1 if sim else 0

func _paredes() -> void:
	var reb := _pele("CENTRAL", 1)
	var ref := _pele("MERCADO", 1)
	var azu := _pele("FARMÁCIA", 1)
	var con := Sala.velho("concreto")
	var p := func(a: Vector2, b: Vector2, vaos: Array, m: Material = reb) -> void: l._muro(l, a, b, ALT, m, vaos)
	var chao := func(r: Rect2, m: Material) -> void: l._bloco(l, Vector3(r.get_center().x, -0.10, r.get_center().y), Vector3(r.size.x, 0.24, r.size.y), m)
	chao.call(Rect2(-14, 0, 28, 14), _pele("CENTRAL", 2))
	chao.call(Rect2(-3, 14, 6, 5), con)
	chao.call(REFEITORIO, _pele("FARMÁCIA", 2))
	chao.call(Rect2(8, -20, 10, 13), _pele("FARMÁCIA", 2))
	chao.call(Rect2(8, -7, 10, 7), _pele("CENTRAL", 2))
	chao.call(Rect2(18, -20, 16, 26), con)
	for r: Rect2 in [Rect2(-14, 0, 28, 14), Rect2(-3, 14, 6, 5), Rect2(-14, -20, 32, 20), Rect2(18, -20, 16, 26)]:
		l._bloco(l, Vector3(r.get_center().x, ALT + 0.1, r.get_center().y), Vector3(r.size.x + 0.3, 0.2, r.size.y + 0.3), con, false)
	# deposito
	p.call(Vector2(-3, 14), Vector2(-3, 19), [], con)
	p.call(Vector2(3, 14), Vector2(3, 19), [], con)
	p.call(Vector2(-3, 19), Vector2(3, 19), [], con)
	# saguao: a frente de vidro da para a mata
	p.call(Vector2(-14, 14), Vector2(14, 14), [[5.4, 7.0, 0.7, 3.4], [14.0, 1.4, 0.0, 2.3], [22.6, 7.0, 0.7, 3.4]])
	p.call(Vector2(-14, 0), Vector2(-14, 14), [])
	p.call(Vector2(14, 0), Vector2(14, 14), [])
	p.call(Vector2(-14, 0), Vector2(18, 0), [[10.0, 2.4, 0.0, 2.6]])
	# refeitorio
	p.call(Vector2(-14, -20), Vector2(34, -20), [], ref)
	p.call(Vector2(-14, -20), Vector2(-14, 0), [[3.5, 3.4, 2.2, 3.6], [10.0, 3.4, 2.2, 3.6], [16.5, 3.4, 2.2, 3.6]], ref)
	p.call(Vector2(8, -20), Vector2(8, 0), [[4.6, 4.0, 1.05, 2.3], [10.5, 1.4, 0.0, 2.3]], ref)
	# cozinha e despacho
	p.call(Vector2(8, -7), Vector2(18, -7), [[7.5, 1.4, 0.0, 2.3]], azu)
	p.call(Vector2(18, -20), Vector2(18, 6), [[17.0, 1.4, 0.0, 2.3]], con)
	# garagem
	p.call(Vector2(34, -20), Vector2(34, 6), [], con)
	p.call(Vector2(18, 6), Vector2(34, 6), [[11.0, 4.8, 0.0, 3.9]], con)
	var luar := l._cor(Color(0.42, 0.56, 0.80), 0.55, 0.3)
	for z: float in [-16.5, -10.0, -3.5]:
		l._bloco(l, Vector3(-14.3, 2.9, z), Vector3(0.02, 1.6, 3.8), luar, false)
		for k in 3:
			l._bloco(l, Vector3(-14, 2.9, z - 1.0 + k), Vector3(0.10, 1.4, 0.05), Sala.velho("escuro"), false)
		l._luz(l, Vector3(-12.6, 3.0, z), Color(0.45, 0.62, 1.0), 2.6, 13.0, z == -10.0)
	for x: float in [-8.6, 8.6]:                       # o vidro da frente: do outro lado, a mata acesa de lua
		l._bloco(l, Vector3(x, 2.2, 17.2), Vector3(9.4, 4.4, 0.02), l._cor(Color(0.30, 0.42, 0.58), 0.42, 0.6), false)
		for k in 8:
			l._bloco(l, Vector3(x - 3.5 + k, 2.05, 14), Vector3(0.05, 2.7, 0.10), Sala.velho("escuro"), false)
		for k in 5:                                    # troncos contra a luz
			l._roda(l, Vector3(x - 3.6 + k * 1.8 + 0.4 * sin(k * 5.0 + x), 2.2, 16.4 + 0.3 * sin(k * 2.0)), 0.10 + 0.05 * (k % 3), 4.6, l._cor(Color(0.02, 0.025, 0.03), 0, 1.0))
		l._luz(l, Vector3(x, 2.4, 12.6), Color(0.45, 0.62, 1.0), 1.6, 11.0, x < 0)
		_parede(Vector3(x, 2, 14.1), Vector3(7.2, 4, 0.1))

func _deposito() -> void:
	l._bloco(l, Vector3(1.6, 0.04, 18.0), Vector3(1.2, 0.06, 1.2), Sala.velho("escuro"), false)        # a grade da galeria por onde ele subiu
	for k in 5:
		l._bloco(l, Vector3(1.12 + k * 0.24, 0.09, 18.0), Vector3(0.05, 0.04, 1.1), Sala.velho("metal"), false)
	_estante(Vector2(-2.5, 16.6), 3.2, true, 0.5)
	Caos.caixote(l, Vector3(2.4, 0, 15.2), 0.2)
	l._luz(l, Vector3(0, 2.9, 16.6), Color(1.0, 0.74, 0.46), 1.5, 7.0)
	l._bola(l, Vector3(0, 3.4, 16.6), 0.08, l._cor(Color(1, 0.75, 0.45), 4.0))
	Pegavel.criar(self, "pedra", _em(Vector2(2.1, 16.6), 0.06))
	Pegavel.criar(self, "pedra", _em(Vector2(2.4, 16.9), 0.06))
	Pegavel.criar(self, "curativo", _em(Vector2(2.4, 15.2), 0.5))

func _saguao() -> void:
	var mad := Sala.velho("madeira")
	l._placa(l, tr("CENTRO DE VISITANTES GÊNESIS"), Vector3(0, 3.55, 0.14), 0.0070, Color(0.88, 0.82, 0.62))
	l._placa(l, tr("REFEITÓRIO"), Vector3(-4, 2.95, 0.14), 0.0044, Color(0.88, 0.82, 0.62))
	# o balcao
	l._bloco(l, Vector3(8.2, 0.55, 5.4), Vector3(5.0, 1.1, 0.7), mad)
	l._bloco(l, Vector3(10.5, 0.55, 3.8), Vector3(0.7, 1.1, 2.6), mad)
	l._bloco(l, Vector3(8.2, 1.12, 5.4), Vector3(5.2, 0.06, 0.86), Sala.velho("escuro"), false)
	l._cadeira(l, Vector3(8.4, 0, 3.9), 0.4, 0.0)
	livro = l._ponto(l, Vector3(7.6, 1.26, 5.5), "Ler o livro de turno", 0.0, 2.4)
	l._bloco(livro, Vector3(0, -0.10, 0), Vector3(0.46, 0.04, 0.34), l._cor(Color(0.34, 0.12, 0.08), 0, 0.8), false, Vector3(0, 0.2, 0))
	l._bloco(livro, Vector3(0, -0.07, 0), Vector3(0.42, 0.02, 0.30), l._cor(Color(0.80, 0.75, 0.62), 0.10, 0.9), false, Vector3(0, 0.2, 0))
	l._luz(livro, Vector3(0, 0.7, 0.1), Color(1, 0.80, 0.55), 0.8, 3.2)
	livro.usado.connect(_ler_livro)
	# o quadro dos crachas: todos entraram, nenhum saiu
	l._bloco(l, Vector3(13.86, 1.8, 4.6), Vector3(0.06, 1.9, 3.4), mad, false)
	l._placa(l, tr("EM SERVIÇO"), Vector3(13.80, 2.62, 4.6), 0.0030, Color(0.86, 0.82, 0.70), Vector3(0, -PI / 2, 0))
	for k in 41:
		l._bloco(l, Vector3(13.80, 2.34 - (k / 9) * 0.32, 3.2 + (k % 9) * 0.35), Vector3(0.02, 0.22, 0.15), l._cor(Color(0.72, 0.70, 0.62), 0.04, 0.6), false, Vector3(0.06 * sin(k * 7.0), 0, 0))
		l._bloco(l, Vector3(13.785, 2.37 - (k / 9) * 0.32, 3.2 + (k % 9) * 0.35), Vector3(0.01, 0.08, 0.08), l._cor(Color(0.20, 0.17, 0.14), 0, 0.9), false)
	# a maquete da ilha, debaixo de poeira
	l._bloco(l, Vector3(-1.0, 0.40, 7.4), Vector3(4.4, 0.8, 3.2), mad)
	l._bloco(l, Vector3(-1.0, 0.83, 7.4), Vector3(4.2, 0.06, 3.0), l._cor(Color(0.10, 0.17, 0.20), 0, 0.25), false)
	for q: Array in [[-1.2, 7.4, 1.25, 0.22], [-0.2, 7.0, 0.85, 0.34], [-2.0, 7.9, 0.7, 0.30], [0.0, 8.1, 0.6, 0.20]]:
		l._bola(l, Vector3(q[0], 0.84, q[1]), q[2], l._cor(Color(0.17, 0.21, 0.13), 0, 1.0), q[3])
	for q: Array in [[-0.6, 7.2], [-1.9, 7.6], [0.3, 7.8], [-1.0, 8.2], [0.2, 6.7]]:      # bandeirinhas dos setores
		l._bloco(l, Vector3(q[0], 1.18, q[1]), Vector3(0.012, 0.34, 0.012), Sala.velho("metal"), false)
		l._bloco(l, Vector3(q[0] + 0.06, 1.31, q[1]), Vector3(0.12, 0.07, 0.005), l._cor(Color(0.60, 0.12, 0.08), 0.1), false)
	# bancos e o que caiu
	for q: Array in [[-9.0, 9.6, 0.0], [-9.4, 5.0, 0.5], [6.0, 10.4, -0.15]]:
		var g := l._grupo(Vector2(q[0], q[1]), q[2])
		l._bloco(g, Vector3(0, 0.44, 0), Vector3(2.4, 0.08, 0.6), mad)
		for x: float in [-1.0, 1.0]:
			l._bloco(g, Vector3(x, 0.21, 0), Vector3(0.08, 0.42, 0.5), Sala.velho("escuro"), false)
	for k in 22:
		l._bloco(l, Vector3(_rng.randf_range(-12, 12), 0.03, _rng.randf_range(2, 13)), Vector3(0.21, 0.004, 0.29), l._cor(Color(0.60, 0.56, 0.46), 0, 1.0), false, Vector3(0, k * 1.3, 0))
	for q: Array in [[-13.0, 1.2], [-13.0, 12.8], [13.0, 12.6]]:
		l._modelo(l, "Armario", Vector3(q[0], 0, q[1]), Vector3(0, PI / 2 * signf(-q[0]), 0))
	# a porta dupla do refeitorio, com a corrente do lado de ca
	var verm := Sala.velho("metal").duplicate() as ShaderMaterial
	verm.set_shader_parameter("cor", Color(0.46, 0.13, 0.08))
	for s: float in [-1.0, 1.0]:
		var g := Node3D.new()
		g.position = Vector3(PORTA.x + 1.18 * s, 0, 0.06)
		l.add_child(g)
		l._bloco(g, Vector3(-0.58 * s, 1.28, 0), Vector3(1.15, 2.54, 0.07), verm, false)
		l._bloco(g, Vector3(-0.58 * s, 1.75, 0), Vector3(0.42, 0.5, 0.08), l._cor(Color(0.05, 0.07, 0.09), 0, 0.2), false)
		l._bloco(g, Vector3(-1.02 * s, 1.08, 0.10), Vector3(0.05, 0.52, 0.06), Sala.velho("metal"), false)
		_folhas.append(g)
	_fechar_vao("refeitorio", Vector3(PORTA.x, 1.3, 0), Vector3(2.4, 2.6, 0.25))
	_elos = Node3D.new()
	_elos.position = Vector3(PORTA.x, 1.08, 0.22)
	l.add_child(_elos)
	var aco := l._cor(Color(0.52, 0.50, 0.46), 0.04, 0.35)
	aco.metallic = 0.6
	var elo := TorusMesh.new()
	elo.inner_radius = 0.026
	elo.outer_radius = 0.044
	elo.rings = 14
	elo.ring_segments = 8
	for v in 3:                                        # tres voltas, elo dentro de elo
		for k in 11:
			var e := l._malha(_elos, elo, Vector3(-0.30 + k * 0.06, -0.16 + v * 0.14 - 0.05 * sin(k / 10.0 * PI), 0.0), aco, Vector3(PI / 2 * (k % 2), 0, 0.12 * sin(k * 2.0 + v)))
			e.scale.x = 1.35
	l._bloco(_elos, Vector3(0.02, -0.34, 0.03), Vector3(0.13, 0.15, 0.06), l._cor(Color(0.55, 0.42, 0.16), 0.08, 0.35), false)
	corrente = l._ponto(l, Vector3(PORTA.x, 1.1, 0.4), "Segure para soltar a corrente", 2.0, 2.4)
	corrente.usado.connect(_soltar)
	l._luz(l, Vector3(PORTA.x, 2.7, 1.4), Color(1, 0.62, 0.34), 1.6, 5.5)

func _mesa(q: Vector2, giro: float) -> void:
	var g := l._grupo(q, giro)
	var tampo := Sala.velho("madeira")
	var esc := Sala.velho("escuro")
	l._bloco(g, Vector3(0, TAMPO - 0.035, 0), Vector3(4.6, 0.07, 0.95), tampo)
	l._bloco(g, Vector3(0, 0.37, 0), Vector3(4.3, 0.74, 0.12), tampo)      # a tabua do meio: da para se esconder atras
	for x: float in [-2.1, 2.1]:
		l._bloco(g, Vector3(x, 0.37, 0), Vector3(0.09, 0.74, 0.85), esc)
	for s: float in [-0.82, 0.82]:
		l._bloco(g, Vector3(0, 0.43, s), Vector3(4.4, 0.06, 0.30), tampo, false)
		for x: float in [-1.8, 0.0, 1.8]:
			l._bloco(g, Vector3(x, 0.21, s), Vector3(0.07, 0.42, 0.24), esc, false)
	for k in 6:                                        # pratos servidos, bandejas, canecas
		var x := -1.9 + k * 0.76
		var s := -0.24 if k % 2 else 0.24
		if (k + int(q.x + q.y)) % 5 == 0:
			continue
		l._bloco(g, Vector3(x, TAMPO + 0.012, s), Vector3(0.44, 0.02, 0.32), l._cor(Color(0.42, 0.45, 0.46), 0, 0.4), false, Vector3(0, 0.12 * sin(k * 3.0 + q.x), 0))
		l._roda(g, Vector3(x - 0.05, TAMPO + 0.035, s), 0.11, 0.02, l._cor(Color(0.72, 0.70, 0.62), 0, 0.4))
		l._roda(g, Vector3(x + 0.16, TAMPO + 0.06, s - 0.08), 0.04, 0.09, l._cor([Color(0.62, 0.60, 0.52), Color(0.46, 0.16, 0.10)][k % 2], 0, 0.5))

func _refeitorio() -> void:
	for i in MESAS.size():
		_mesa(MESAS[i], 0.05 * sin(i * 2.3))
	for q: Vector2 in [Vector2(-7, -10.5), Vector2(0, -10.5)]:
		l._bloco(l, Vector3(q.x, ALT / 2, q.y), Vector3(0.62, ALT, 0.62), _pele("MERCADO", 1))
	for z: float in [-5.5, -10.5, -15.5]:
		l._bloco(l, Vector3(-3, ALT - 0.16, z), Vector3(21.8, 0.34, 0.30), Sala.velho("concreto"), false)
	for r: Rect2 in BANDEJAS:
		for k in 4:
			l._bloco(l, _em(r.position + Vector2(_rng.randf() * r.size.x, _rng.randf() * r.size.y), 0.045), Vector3(0.44, 0.02, 0.32), l._cor(Color(0.52, 0.56, 0.58), 0.02, 0.3), false, Vector3(0.05, _rng.randf() * TAU, 0.04))
		for k in int(r.get_area() * 5):
			l._bloco(l, _em(r.position + Vector2(_rng.randf() * r.size.x, _rng.randf() * r.size.y), 0.045), Vector3(0.03, 0.01, 0.20), l._cor(Color(0.72, 0.76, 0.80), 0.03, 0.2), false, Vector3(0, _rng.randf() * TAU, 0))
	l._luz(l, Vector3(-4, 3.3, -3.6), Color(1.0, 0.66, 0.40), 1.7, 9.5)
	l._luz(l, Vector3(0.5, 3.4, -8.6), Color(0.50, 0.66, 1.0), 1.5, 10.0)
	# quem esperou
	for q: Array in [[-12.2, -14.9, 0.4, "Bento", false], [5.9, -18.9, 2.4, "Tome", true], [-8.4, -1.2, 0.2, "Bento", true], [1.6, -18.8, 0.1, "Nilda", true], [-1.9, -1.4, -0.8, "Tome", false]]:
		Restos.corpo(l, Vector3(q[0], 0, q[1]), q[2], q[3], false, q[4])
	Restos.rastro(l, [Vector2(-8.0, -3.0), Vector2(-7.0, -7.0), Vector2(-7.6, -14.0), Vector2(-11.6, -14.6)], altura, 0.8, 0.9)
	Restos.sangue(l, Vector3(3.2, 0.1, -14.4), 1.8, 0.7)
	# a porta por dentro: arranhada, e os dias contados ao lado
	for k in 26:
		l._bloco(l, Vector3(PORTA.x + _rng.randf_range(-1.0, 1.0), _rng.randf_range(0.6, 1.8), -0.02), Vector3(0.012, _rng.randf_range(0.12, 0.42), 0.01), l._cor(Color(0.74, 0.64, 0.50), 0.05, 1.0), false, Vector3(0, 0, _rng.randf_range(-0.3, 0.3)))
	for k in 19:
		l._bloco(l, Vector3(-1.9 + (k / 5) * 0.42 + (k % 5) * 0.06, 1.6, -0.11), Vector3(0.012, 0.22, 0.012), l._cor(Color(0.82, 0.78, 0.66), 0.08, 1.0), false, Vector3(0, 0, 0.0 if k % 5 < 4 else 0.9))
	l._placa(l, tr("DISSERAM PARA ESPERAR"), Vector3(2.6, 1.9, -0.12), 0.0052, Color(0.42, 0.07, 0.05), Vector3(0, PI, 0.03))
	# Nara, no canto do fundo, sentada no chao com a prancheta
	Restos.corpo(l, Vector3(NARA.x, 0, NARA.y), 0.7, "Iara", true, true)
	chave = l._ponto(l, Vector3(NARA.x + 0.7, 0.62, NARA.y + 0.75), "Pegar a chave da cozinha", 0.0, 2.4)
	l._bloco(chave, Vector3(0, -0.30, 0), Vector3(0.5, 0.56, 0.42), Sala.velho("madeira"))
	l._bloco(chave, Vector3(0, 0.0, 0), Vector3(0.17, 0.02, 0.05), l._cor(Color(0.85, 0.66, 0.25), 0.8, 0.3), false, Vector3(0, 0.5, 0))
	l._roda(chave, Vector3(-0.10, 0.0, 0.05), 0.05, 0.015, l._cor(Color(0.85, 0.66, 0.25), 0.8, 0.3))
	l._luz(chave, Vector3(0.2, 0.7, 0.3), Color(1, 0.72, 0.44), 1.1, 4.5)
	chave.usado.connect(_pegou_chave)
	# o aviso gravado
	for q: Array in [[Vector3(-6.0, 1.35, -19.82), 0.0], [Vector3(0.36, 1.35, -10.5), PI / 2]]:
		var n := l._ponto(l, q[0], "Ligar o aviso gravado", 0.0, 2.2)
		var g := Node3D.new()
		g.rotation.y = q[1]
		n.add_child(g)
		l._bloco(g, Vector3.ZERO, Vector3(0.36, 0.50, 0.10), Sala.velho("metal"), false)
		for k in 5:
			l._bloco(g, Vector3(0, 0.17 - k * 0.04, 0.055), Vector3(0.24, 0.012, 0.01), Sala.velho("escuro"), false)
		var m := l._cor(Color(0.95, 0.20, 0.08), 2.2)
		l._bola(g, Vector3(0, -0.13, 0.06), 0.035, m)
		n.set_meta("luz", m)
		l._luz(n, (Vector3(0, 0, 0.5) as Vector3).rotated(Vector3.UP, q[1]), Color(1, 0.36, 0.20), 0.7, 3.0)
		n.usado.connect(_ligar_aviso)
		paineis.append(n)
	l._bloco(l, Vector3(-13.4, 3.3, -0.7), Vector3(0.7, 0.5, 0.5), Sala.velho("escuro"), false, Vector3(0.3, -0.8, 0))
	l._luz(l, Vector3(-12.6, 2.8, -1.6), Color(1, 0.36, 0.20), 1.0, 6.0)
	_som_aviso = Kit.fonte3d(l, 70, 5)
	_som_aviso.position = Vector3(-13.0, 3.1, -1.2)
	# o carrinho das bandejas
	carrinho = l._ponto(l, Vector3(0.3, 0.9, -13.2), "Empurrar o carrinho", 0.0, 2.0)
	for y: float in [-0.62, -0.18, 0.12]:
		l._bloco(carrinho, Vector3(0, y, 0), Vector3(0.6, 0.03, 0.9), Sala.velho("metal"), false)
	for x: float in [-0.28, 0.28]:
		for z: float in [-0.42, 0.42]:
			l._bloco(carrinho, Vector3(x, -0.35, z), Vector3(0.03, 1.0, 0.03), Sala.velho("metal"), false)
	for k in 7:
		l._bloco(carrinho, Vector3(0, 0.15 + k * 0.03, 0.0), Vector3(0.44, 0.02, 0.32), l._cor(Color(0.52, 0.56, 0.58), 0.02, 0.3), false, Vector3(0, 0.08 * sin(k * 3.0), 0))
	carrinho.usado.connect(_empurrar)
	# a porta da cozinha e o passa-pratos fechado
	l._placa(l, tr("COZINHA"), Vector3(7.86, 2.62, PORTA_COZ.y), 0.0040, Color(0.88, 0.82, 0.62), Vector3(0, -PI / 2, 0))
	l._luz(l, Vector3(7.0, 2.8, PORTA_COZ.y), Color(0.30, 1.0, 0.55), 1.0, 6.0)
	l._bloco(l, Vector3(7.84, 2.92, PORTA_COZ.y), Vector3(0.05, 0.18, 0.5), l._cor(Color(0.20, 0.95, 0.45), 1.6), false)
	_folha_coz = Node3D.new()
	_folha_coz.position = Vector3(8.0, 0, PORTA_COZ.y - 0.70)
	l.add_child(_folha_coz)
	l._bloco(_folha_coz, Vector3(0, 1.14, 0.70), Vector3(0.08, 2.26, 1.38), Sala.velho("metal"), false)
	l._bloco(_folha_coz, Vector3(-0.07, 1.05, 1.22), Vector3(0.06, 0.05, 0.18), Sala.velho("escuro"), false)
	_fechar_vao("cozinha", Vector3(8, 1.15, PORTA_COZ.y), Vector3(0.25, 2.3, 1.4))
	cozinha = l._ponto(l, Vector3(7.6, 1.1, PORTA_COZ.y + 0.2), "Segure para abrir a cozinha", 2.2, 2.0)
	cozinha.usado.connect(_abrir_cozinha)
	_persiana = Node3D.new()
	_persiana.position = Vector3(8, 1.05, -15.4)
	l.add_child(_persiana)
	for k in 9:
		l._bloco(_persiana, Vector3(0, 0.07 + k * 0.14, 0), Vector3(0.06, 0.13, 4.0), Sala.velho("metal"), false)
	l._bloco(l, Vector3(7.6, 1.02, -15.4), Vector3(0.7, 0.05, 4.2), l._cor(Color(0.40, 0.44, 0.47), 0, 0.5))
	l._bloco(l, Vector3(7.7, 0.5, -15.4), Vector3(0.45, 1.0, 4.0), Sala.velho("metal"))
	_fechar_vao("persiana", Vector3(8, 1.7, -15.4), Vector3(0.2, 1.4, 4.0))

func _cozinha() -> void:
	var aco := l._cor(Color(0.20, 0.22, 0.24), 0, 0.5)
	aco.metallic = 0.35
	for q: Array in [[Vector2(13.0, -17.2), 5.6], [Vector2(13.0, -13.4), 5.6]]:
		l._bloco(l, Vector3(q[0].x, 0.5, q[0].y), Vector3(q[1], 1.0, 0.9), aco)
		l._bloco(l, Vector3(q[0].x, 1.02, q[0].y), Vector3(q[1] + 0.08, 0.05, 0.98), aco, false)
		for k in 5:
			l._roda(l, Vector3(q[0].x - 2.2 + k * 1.05, 1.15, q[0].y + 0.1 * sin(k * 2.0)), 0.17, 0.20, Sala.velho("metal"))
	l._bloco(l, Vector3(17.5, 0.9, -13.5), Vector3(0.8, 1.8, 8.0), Sala.velho("metal"))
	l._luz(l, Vector3(12.5, 3.2, -11.0), Color(1.0, 0.74, 0.46), 1.5, 9.0, true)
	l._bola(l, Vector3(12.5, 3.7, -11.0), 0.08, l._cor(Color(1, 0.75, 0.45), 4.0))
	l._placa(l, tr("DESPACHO"), Vector3(15.5, 2.62, -7.14), 0.0040, Color(0.88, 0.82, 0.62), Vector3(0, PI, 0))
	Restos.sangue(l, Vector3(10.4, 0.1, -9.6), 1.4, 0.4)
	Pegavel.criar(self, "curativo", _em(Vector2(9.0, -8.0), 0.05))
	Pegavel.criar(self, "sinalizador", _em(Vector2(9.4, -7.8), 0.05))
	_som_batida = Kit.fonte3d(l, 40, 3)
	_som_batida.position = Vector3(8, 1.6, -15.4)

func _despacho() -> void:
	var mad := Sala.velho("madeira")
	l._bloco(l, Vector3(11.2, 0.76, -1.0), Vector3(3.6, 0.07, 1.1), mad)
	l._bloco(l, Vector3(11.2, 0.38, -0.9), Vector3(3.4, 0.74, 0.7), mad)
	l._cadeira(l, Vector3(11.4, 0, -2.4), 2.9, 0.0)
	l._modelo(l, "Armario", Vector3(8.6, 0, -5.6), Vector3(0, PI / 2, 0))
	fita = l._ponto(l, Vector3(11.6, 0.98, -1.3), "Ouvir a fita do despacho", 0.0, 2.3)
	l._bloco(fita, Vector3(0, -0.09, 0.1), Vector3(0.50, 0.16, 0.34), Sala.velho("escuro"), false)
	for x: float in [-0.12, 0.12]:
		l._roda(fita, Vector3(x, 0.005, 0.1), 0.09, 0.02, l._cor(Color(0.32, 0.20, 0.12), 0, 0.5))
	l._bola(fita, Vector3(0.20, 0.0, -0.05), 0.015, l._cor(Color(1, 0.2, 0.1), 4.0))
	l._luz(fita, Vector3(0, 0.8, -0.3), Color(1, 0.74, 0.46), 1.4, 5.0, true)
	fita.usado.connect(_ouvir)
	# o mapa da ilha, na parede do fundo
	mapa = l._ponto(l, Vector3(14.6, 1.65, -0.35), "Pegar o mapa da ilha", 0.0, 2.4)
	l._bloco(mapa, Vector3(0, 0, 0.23), Vector3(1.7, 1.2, 0.03), l._cor(Color(0.64, 0.56, 0.40), 0.05, 1.0), false)
	for q: Array in [[-0.20, 0.05, 0.42, 0.30], [0.22, 0.12, 0.34, 0.26], [0.02, -0.18, 0.40, 0.20], [-0.38, 0.22, 0.20, 0.18]]:
		l._bola(mapa, Vector3(q[0], q[1], 0.215), q[2], l._cor(Color(0.30, 0.34, 0.20), 0.02, 1.0), 0.75).scale.z = 0.01
	for q: Array in [[-0.35, 0.18], [0.10, 0.26], [0.36, 0.02], [-0.16, -0.06]]:
		l._bola(mapa, Vector3(q[0], q[1], 0.20), 0.018, l._cor(Color(0.60, 0.10, 0.06), 0.3))
	l._bloco(mapa, Vector3(0.12, -0.24, 0.198), Vector3(0.24, 0.07, 0.004), l._cor(Color(0.86, 0.80, 0.66), 0.10, 1.0), false, Vector3(0, 0, 0.1))      # o nome raspado
	l._luz(mapa, Vector3(0, 0.7, -0.6), Color(1, 0.80, 0.55), 1.0, 4.0)
	mapa.usado.connect(_pegou_mapa)
	_folha_gar = Node3D.new()
	_folha_gar.position = Vector3(18.0, 0, PORTA_GAR.y - 0.70)
	l.add_child(_folha_gar)
	l._bloco(_folha_gar, Vector3(0, 1.14, 0.70), Vector3(0.08, 2.26, 1.38), Sala.velho("metal"), false)
	_fechar_vao("garagem", Vector3(18, 1.15, PORTA_GAR.y), Vector3(0.25, 2.3, 1.4))
	garagem = l._ponto(l, Vector3(17.6, 1.1, PORTA_GAR.y), "Abrir a garagem", 0.0, 2.0)
	garagem.usado.connect(_abrir_garagem)
	l._placa(l, tr("GARAGEM"), Vector3(17.86, 2.62, PORTA_GAR.y), 0.0040, Color(0.88, 0.82, 0.62), Vector3(0, -PI / 2, 0))

func _garagem() -> void:
	var met := Sala.velho("metal")
	# a tela que divide a garagem, de cima a baixo
	var tela := func(a: Vector2, b: Vector2) -> void:
		var c := (a + b) / 2
		var comp := a.distance_to(b)
		for k in int(comp / 0.28) + 1:
			l._bloco(l, Vector3(a.x, 1.6, a.y + signf(b.y - a.y) * k * 0.28), Vector3(0.025, 3.2, 0.025), met, false)
		for y: float in [0.1, 1.1, 2.1, 3.2]:
			l._bloco(l, Vector3(c.x, y, c.y), Vector3(0.05, 0.05, comp), met, false)
		l._bloco(l, Vector3(c.x, 1.6, c.y), Vector3(0.1, 3.2, comp), met).visible = false
	tela.call(Vector2(24, -16.1), Vector2(24, 6))
	tela.call(Vector2(24, -20), Vector2(24, -17.9))
	_folha_grade = Node3D.new()
	_folha_grade.position = Vector3(24, 0, -17.9)
	l.add_child(_folha_grade)
	for k in 7:
		l._bloco(_folha_grade, Vector3(0, 1.2, 0.1 + k * 0.27), Vector3(0.03, 2.3, 0.03), Sala.velho("escuro"), false)
	for y: float in [0.1, 1.2, 2.35]:
		l._bloco(_folha_grade, Vector3(0, y, 0.9), Vector3(0.05, 0.06, 1.8), Sala.velho("escuro"), false)
	_fechar_vao("grade", Vector3(24, 1.2, GRADE.y), Vector3(0.2, 2.4, 1.8))
	grade = l._ponto(l, Vector3(24.9, 1.1, -16.4), "Bater a grade atrás de você", 0.0, 2.3)
	grade.usado.connect(_bater_grade)
	# o caminho: setas, tambores, prateleiras
	for q: Array in [[20.0, 1.5], [22.8, -8.4], [19.2, -11.4], [32.8, -12.0], [26.0, -10.2], [32.6, 3.8]]:
		for k in 2:
			l._roda(l, Vector3(q[0] + 0.62 * k, 0.45, q[1] + 0.2 * k), 0.29, 0.9, l._cor([Color(0.42, 0.14, 0.08), Color(0.16, 0.26, 0.30)][k], 0, 0.6))
		l._bloco(l, Vector3(q[0] + 0.3, 0.45, q[1] + 0.1), Vector3(1.0, 0.9, 0.6), met).visible = false
	_estante(Vector2(33.4, -6.0), 5.0, true, 0.5)
	for q: Array in [[21, -3, 0.0], [21, -8, 0.0], [21, -13, 0.0], [27, -17.4, -PI / 2], [30.5, -14.6, PI], [26.4, -7.0, PI]]:
		for s: float in [-1.0, 1.0]:
			var g := l._grupo(Vector2(q[0], q[1]), q[2])
			l._bloco(g, Vector3(0.24 * s, 0.03, 0), Vector3(0.14, 0.006, 0.85), l._cor(Color(0.85, 0.66, 0.12), 0.22, 0.9), false, Vector3(0, 0.75 * s, 0))
	for q: Array in [[21, -4.0], [21, -15.5], [29, -15.0], [26.3, -4.0]]:
		l._luz(l, Vector3(q[0], 3.2, q[1]), Color(1.0, 0.60, 0.28), 2.0, 9.5, q[1] == -15.5)
		l._bola(l, Vector3(q[0], 3.7, q[1]), 0.08, l._cor(Color(1, 0.65, 0.32), 4.0))
	# o portao de enrolar
	_portao = Node3D.new()
	_portao.position = Vector3(29, 0, 6)
	l.add_child(_portao)
	for k in 13:
		l._bloco(_portao, Vector3(0, 0.15 + k * 0.30, 0), Vector3(4.8, 0.28, 0.07), met, false)
	_fechar_vao("portao", Vector3(29, 2, 6), Vector3(4.8, 4, 0.3))
	_o_onibus()

## O onibus dois: por fora, a lataria laranja; por dentro, quarenta e um lugares vazios.
func _o_onibus() -> void:
	onibus = Node3D.new()
	onibus.position = Vector3(29, 0, -1.6)
	l.add_child(onibus)
	var lata := Sala.velho("metal").duplicate() as ShaderMaterial
	lata.set_shader_parameter("cor", Color(0.62, 0.40, 0.14))
	var esc := Sala.velho("escuro")
	l._bloco(onibus, Vector3(0, 0.50, 0), Vector3(2.5, 0.16, 10.4), esc)
	for s: float in [-1.0, 1.0]:
		l._bloco(onibus, Vector3(1.22 * s, 1.0, 0), Vector3(0.08, 0.95, 10.4), lata)
		for k in 8:
			if s < 0 and k == 7:
				continue                               # o vao da porta
			l._bloco(onibus, Vector3(1.22 * s, 1.95, -5.1 + k * 1.44), Vector3(0.08, 1.1, 0.14), lata, false)
		for z: float in [-3.6, 3.4]:
			l._roda(onibus, Vector3(1.10 * s, 0.46, z), 0.48, 0.34, esc).rotation.z = PI / 2
	l._bloco(onibus, Vector3(0, 2.55, 0), Vector3(2.5, 0.14, 10.4), lata, false)
	l._bloco(onibus, Vector3(0, 1.6, -5.2), Vector3(2.5, 2.0, 0.08), lata)
	l._bloco(onibus, Vector3(0, 0.95, 5.2), Vector3(2.5, 0.85, 0.08), lata)
	l._bloco(onibus, Vector3(0, 0.92, 6.0), Vector3(1.9, 0.75, 1.6), lata)       # o capo
	l._bloco(onibus, Vector3(0, 0.62, 6.85), Vector3(2.4, 0.18, 0.12), esc, false)
	for x: float in [-0.7, 0.7]:
		l._roda(onibus, Vector3(x, 0.95, 6.82), 0.14, 0.05, l._cor(Color(0.9, 0.86, 0.70), 0.2, 0.2)).rotation.x = PI / 2
		var f := SpotLight3D.new()
		f.position = Vector3(x, 1.0, 6.95)
		f.rotation = Vector3(-0.05, PI, 0)
		f.light_color = Color(1.0, 0.88, 0.62)
		f.light_energy = 0.0
		f.spot_range = 34
		f.spot_angle = 34
		onibus.add_child(f)
		_farol.append(f)
	for x: float in [-1.18, 1.18]:
		l._bloco(onibus, Vector3(x, 1.95, 5.2), Vector3(0.10, 1.2, 0.10), lata, false)
	l._bloco(onibus, Vector3(0, 1.38, 4.92), Vector3(2.4, 0.10, 0.5), esc, false)                 # o painel
	var v := l._roda(onibus, Vector3(0.62, 1.52, 4.60), 0.22, 0.03, esc)
	v.rotation.x = -1.0
	l._bloco(onibus, Vector3(0.62, 0.95, 3.7), Vector3(0.5, 0.10, 0.5), esc, false)
	for i in 5:
		for x: float in [-0.75, 0.75]:
			l._bloco(onibus, Vector3(x, 0.95, 2.2 - i * 1.4), Vector3(0.9, 0.10, 0.5), l._cor(Color(0.20, 0.13, 0.11), 0, 0.9), false)
			l._bloco(onibus, Vector3(x, 1.35, 1.95 - i * 1.4), Vector3(0.9, 0.75, 0.10), l._cor(Color(0.20, 0.13, 0.11), 0, 0.9), false)
	l._bloco(onibus, Vector3(0, 2.42, 5.18), Vector3(2.4, 0.16, 0.08), esc, false)
	l._placa(onibus, tr("41 LUGARES"), Vector3(0, 2.42, 5.12), 0.0009, Color(0.86, 0.82, 0.70), Vector3(0, PI, 0))
	l._placa(onibus, tr("TRANSPORTE DE FUNCIONÁRIOS"), Vector3(-1.27, 1.08, -1.0), 0.0040, Color(0.10, 0.08, 0.06), Vector3(0, -PI / 2, 0))
	l._luz(onibus, Vector3(-0.5, 1.7, 4.95), Color(1.0, 0.80, 0.55), 1.6, 3.4)      # a luz do painel, que pega quem esta no capo
	porta_onibus = l._ponto(onibus, Vector3(-1.5, 1.2, 4.2), "Entrar no ônibus", 0.0, 2.6)
	l._luz(porta_onibus, Vector3(-0.3, 1.0, 0), Color(0.30, 1.0, 0.55), 0.8, 3.6)
	porta_onibus.usado.connect(_embarcar)
	freio = l._ponto(onibus, Vector3(0.1, 1.2, 4.5), "Segure para soltar o freio", 1.8, 2.6)
	l._bloco(freio, Vector3(0, -0.2, 0), Vector3(0.05, 0.5, 0.05), l._cor(Color(0.60, 0.08, 0.05), 0.3, 0.4), false, Vector3(0.5, 0, 0))
	freio.usado.connect(_partir)

func _la_fora() -> void:
	var tronco := l._cor(Color(0.035, 0.035, 0.032), 0, 1.0)
	var copa := l._cor(Color(0.030, 0.045, 0.035), 0, 1.0)
	for k in 56:
		var lado := 1.0 if k % 2 else -1.0
		var q := Vector2(29 + lado * (4.6 + _rng.randf() * 9.0), 9 + (k / 2) * 1.9 + _rng.randf() * 1.4)
		var alto := _rng.randf_range(7, 12)
		l._roda(l, Vector3(q.x, alto / 2, q.y), _rng.randf_range(0.14, 0.30), alto, tronco)
		for j in 3:
			l._roda(l, Vector3(q.x, alto * (0.55 + 0.2 * j), q.y), 1.9 - 0.5 * j, alto * 0.28, copa, 0.15)
	for x: float in [27.6, 30.4]:
		l._bloco(l, Vector3(x, 0.02, 34), Vector3(0.5, 0.03, 54), l._cor(Color(0.09, 0.075, 0.055), 0, 1.0), false)
	l._luz(l, Vector3(29, 7, 26), Color(0.45, 0.62, 1.0), 2.4, 30.0)
	_volume_nevoa(Vector3(30, 5, 56), Vector3(29, 2, 36), 0.25, 1.6, 0.0, Color(0.70, 0.80, 0.90))

# ---------- estado ----------

func repor() -> void:
	_cena += 1
	aviso = 0.0
	recarga = 0.0
	fechada = 0.0
	fuga = -1.0
	_entram = 0.0
	_anda_onibus = -1.0
	if _som_aviso:
		_som_aviso.stop()
	davi.set_physics_process(true)
	davi.controle = true
	onibus.position = Vector3(29, 0, -1.6)
	carrinho.position = Vector3(0.3, 0.9, -13.2)
	carrinho.rotation = Vector3.ZERO
	if passo() == 8:                                 # de novo a corrida: o freio e um passo so
		Missoes.saltar(MISSAO, 7)
	var s := passo()
	for i in bichos.size():
		var b := bichos[i]
		b._acao += 1
		b.ocupado = false
		b.rotation = Vector3.ZERO
		b.parar()
		b.set_meta("espera", 1.0 + i * 1.5)
		b.set_meta("viu", 0.0)
		b.set_meta("rota", [])
		b.set_meta("isca", false)
		b.set_meta("encara", 0.0)
		b.set_meta("perdeu", 0.0)
		b.set_meta("zona", i)
		b.set_meta("alto", 0.0)
		b.visible = s == 4
		b.colocar(_em([Vector2(-4.0, -2.2), Vector2(1.0, -2.6), Vector2(6.8, -5.5)][i]))
		_mudar(b, RONDA)
	if s == 7:                                       # com o mapa na mao, a corrida comeca do despacho
		fuga = 0.0
	acertar()

func acertar() -> void:
	var s := passo()
	livro.ativo = s == 1
	corrente.ativo = s == 2
	_elos.visible = s <= 2
	_barrar("refeitorio", s <= 2)
	for i in 2:
		_folhas[i].rotation.y = 0.0 if s <= 2 else [1.9, -1.9][i]
	chave.ativo = s == 3
	chave.visible = s <= 3
	for n in paineis:
		n.ativo = s == 4 and aviso <= 0 and recarga <= 0
		(n.get_meta("luz") as StandardMaterial3D).emission_energy_multiplier = 2.2 if s < 5 and recarga <= 0 and aviso <= 0 else 0.1
	carrinho.ativo = s == 4 and carrinho.rotation.x == 0.0
	cozinha.ativo = s in [3, 4]
	cozinha.segurar = 2.2 if s == 4 else 0.0
	cozinha.texto = "Segure para abrir a cozinha" if s == 4 else "Olhar a porta da cozinha"
	fita.ativo = s == 5
	mapa.ativo = s == 6
	mapa.visible = s <= 6
	garagem.ativo = s == 7 and (_barra.garagem as StaticBody3D).collision_layer == 1
	if s < 7:
		_barrar("garagem", true)
		_folha_gar.rotation.y = 0.0
	_barrar("persiana", s < 7)
	_persiana.visible = s < 7
	_barrar("cozinha", s != 5 or davi.global_position.x > 9.0)
	_folha_coz.rotation.y = -1.7 if s == 5 and davi.global_position.x <= 9.0 else 0.0
	_barrar("grade", fechada > 0)
	_folha_grade.rotation.y = 0.0 if fechada > 0 else 1.55
	grade.ativo = s == 7 and fuga >= 0 and fechada == 0.0
	_barrar("portao", s < 9)
	_portao.visible = s < 9 and _anda_onibus < 0
	porta_onibus.ativo = s == 7
	freio.ativo = s == 8 and _anda_onibus < 0

func em_perigo() -> bool:
	return fuga >= 0 or passo() == 4 and bichos.any(func(b: Vulto) -> bool: return b.visible and b.get_meta("modo", RONDA) == CACA)

func levando() -> Array:
	var t := []
	if passo() == 4:
		t.append(tr("Chave da cozinha"))
		if aviso > 0:
			t.append(tr("Aviso tocando  %d s") % ceili(aviso))
		elif recarga > 0:
			t.append(tr("Aviso rebobinando  %d s") % ceili(recarga))
	return t

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	var de := func(n: Node3D) -> Vector2: return Vector2(n.global_position.x, n.global_position.z)
	match passo():
		1: return de.call(livro)
		2: return de.call(corrente)
		3: return de.call(chave)
		4: return de.call(cozinha)
		5: return de.call(fita) if davi.global_position.x > 8 else de.call(cozinha)
		6: return de.call(mapa)
		7: return PORTA_GAR if davi.global_position.x < 18 else GRADE if davi.global_position.x < 24.2 else de.call(porta_onibus)
	return Vector2.INF

# ---------- as tarefas ----------

func _ler_livro() -> void:
	if not Missoes.avancar(MISSAO, 1):
		return
	davi._tocar(Kit.som("pagina"), -5, 1.0)
	if not ler("Livro de turno", ["“Noite do alarme. Quarenta e um no prédio. A direção mandou todos esperarem no refeitório. O ônibus vem buscar.”",
			"“Nara, a supervisora, levou a chave da cozinha. Ela conta quem entra.”", "“Quarenta e um entraram. A coluna da saída está em branco.”"]):
		legenda.emit("Quarenta e um entraram no refeitório. A coluna da saída está em branco.", 6.0)
	acertar()
	abrigar(Vector2(7.6, 7.0))
	_passa_um()

## Um vulto cruza o vidro da frente, devagar, contra a luz da lua.
func _passa_um() -> void:
	var b := bichos[0]
	var esta := _cena
	await _esperar(1.2)
	if esta != _cena or passo() > 3:
		return
	b.visible = true
	b.colocar(Vector3(3.9, 0, 15.3), Vector3(20, 0, 15.3))
	b.ir(Vector3(13.4, 0, 15.3), 1.5)
	b.falar("assobio", -10)
	await _esperar(6.6)
	if esta == _cena and passo() <= 3:
		b.parar()
		b.visible = false

func _soltar() -> void:
	corrente.progresso = 0.0
	if not Missoes.avancar(MISSAO, 2):
		return
	davi._tocar(Kit.som("porta"), -3, 0.8)
	davi._tocar(Kit.som("talheres"), -12, 0.6)
	acertar()
	for i in 2:
		_folhas[i].rotation.y = 0.0
		create_tween().tween_property(_folhas[i], "rotation:y", [1.9, -1.9][i], 1.4).set_trans(Tween.TRANS_SINE)
	abrigar(Vector2(-4, 2.2))
	legenda.emit("DAVI — A corrente está do lado de cá. Alguém trancou eles.", 5.0)

func _pegou_chave() -> void:
	if not Missoes.avancar(MISSAO, 3):
		return
	davi._tocar(Kit.som("item"), -6, 1.0)
	abrigar(ESPERA)
	for b in bichos:
		b.visible = false
	acertar()
	_entram = 4.6
	_som_batida.position = Vector3(-6, 1.6, 8)
	_som_batida.stream = Kit.som("vidro")
	_som_batida.play()
	legenda.emit("Vidro quebrado, no saguão. A porta que você abriu.", 4.4)

func _chegam() -> void:
	for i in 3:
		var b := bichos[i]
		b.visible = true
		b.colocar(_em([Vector2(-4.0, -1.4), Vector2(-4.7, 1.2), Vector2(-3.4, 2.4)][i]), _em(Vector2(-4, -10)))
		b.set_meta("rota", _rota(b, _em(RONDA_P[i][0 if i else 2])))
		b.set_meta("espera", 0.5)
		_mudar(b, RONDA)
	bichos[0].falar("assobio", 4)
	_subir(bichos[0], 4)
	legenda.emit("Três. Agache atrás de uma mesa.", 4.0)

func _ligar_aviso() -> void:
	if passo() != 4 or aviso > 0 or recarga > 0:
		return
	aviso = 14.0
	davi._tocar(Kit.som("clique"), -4, 1.0)
	_som_aviso.stream = Kit.som("ref_aviso")
	_som_aviso.play()
	acertar()
	legenda.emit("[alto-falante] — Atenção, funcionários. Permaneçam no refeitório. O transporte está a caminho.", 7.0)
	_dizer("aviso", "O aviso toca no canto, ao lado da entrada. Os três vão até lá. Ande agora.", 5.0)

func _empurrar() -> void:
	if passo() != 4:
		return
	var foge := Vector2(davi.global_position.x, davi.global_position.z).direction_to(Vector2(carrinho.position.x, carrinho.position.z))
	var ate := Vector2(0.3, -18.6) if foge.y < 0 else Vector2(0.9, -5.6)
	carrinho.rotation.x = 0.001
	acertar()
	var esta := _cena
	davi._tocar(Kit.som("clique"), -10, 0.6)
	var tw := create_tween()
	tw.tween_property(carrinho, "position", Vector3(ate.x, 0.9, ate.y), 1.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	if esta != _cena or not is_inside_tree():
		return
	carrinho.rotation = Vector3(1.5, 0.3, 0)
	carrinho.position.y = 0.45
	_som_batida.position = carrinho.position
	_som_batida.stream = Kit.som("talheres")
	_som_batida.play()
	Ruido.distrair(_em(ate, 0.5), 30.0, "carrinho")

func _abrir_cozinha() -> void:
	cozinha.progresso = 0.0
	if passo() == 3:
		davi._tocar(Kit.som("clique"), -8, 0.7)
		legenda.emit("Trancada. A chave está com Nara.", 3.5)
		return
	if not Missoes.avancar(MISSAO, 4):
		return
	davi._tocar(Kit.som("porta"), -3, 0.9)
	aviso = 0.0
	_som_aviso.stop()
	acertar()
	_folha_coz.rotation.y = 0.0
	create_tween().tween_property(_folha_coz, "rotation:y", -1.7, 0.5)
	Ruido.distrair(_em(PORTA_COZ), 26.0, "porta")
	legenda.emit("Entre. Eles ouviram a porta.", 3.0)

## Quando ele passa, a porta bate. Os tres ficam do outro lado do passa-pratos.
func _entrou_na_cozinha() -> void:
	eventos["na_cozinha"] = true
	acertar()
	davi._tocar(Kit.som("porta_aco"), -4, 1.1)
	for b in bichos:
		b._acao += 1
		b.ocupado = false
		b.parar()
		b.visible = false
	abrigar(Vector2(12.0, -8.4))
	_som_batida.position = Vector3(8, 1.6, -15.4)
	_murro = 1.4

func _ouvir() -> void:
	if passo() != 5 or eventos.has("fita"):
		return
	eventos["fita"] = true
	fita.ativo = false
	davi._tocar(Kit.som("clique"), -6, 0.9)
	var esta := _cena
	for q: Array in [["ref_1", "[fita] — Despacho, aqui é Cássio, ônibus dois. Tanque cheio, quarenta e um lugares. Posso buscar o pessoal?", 10.4], ["ref_2", "[fita] — Negativo, Cássio. Recolha cancelada.", 5.4],
			["ref_3", "[fita] — Como, cancelada? Eles estão no refeitório, esperando.", 6.2], ["ref_4", "[fita] — Vão continuar esperando. Passe a corrente na porta e desça para o cais.", 8.2], ["ref_5", "[fita] — Eu passei a corrente. A chave ficou no ônibus. Se alguém sair, que leve ele.", 10.4]]:
		_radio.stream = Kit.som(q[0])
		_radio.play()
		legenda.emit(q[1], q[2])
		await _esperar(q[2] + 0.3)
		if esta != _cena or not is_inside_tree():
			eventos.erase("fita")
			return
	eventos.erase("fita")
	Missoes.avancar(MISSAO, 5)
	acertar()
	abrigar(Vector2(12.6, -3.6))

func _pegou_mapa() -> void:
	if not Missoes.avancar(MISSAO, 6):
		return
	davi._tocar(Kit.som("pagina"), -4, 0.9)
	Missoes.pegar("mapa_ilha")
	if not ler("Mapa da ilha", ["“Floresta. Vale. Cidade. Montanha. Cada lugar com o seu nome.”", "No meio do pântano, alguém raspou um nome com uma faca. Só ficou o desenho de uma escotilha."]):
		legenda.emit("No meio do pântano, alguém raspou um nome. Só ficou o desenho de uma escotilha.", 5.0)
	seguro = Vector2(16.0, -4.4)
	guardar()
	fuga = 0.0
	acertar()
	_som_batida.position = Vector3(8, 1.6, -15.4)
	_som_batida.stream = Kit.som("porta_aco")
	_som_batida.play()
	davi.cam.tremor = maxf(davi.cam.tremor, 0.5)
	legenda.emit("A persiana da cozinha cedeu. Corra.", 3.5)

func _abrir_garagem() -> void:
	if passo() != 7:
		return
	_barrar("garagem", false)
	davi._tocar(Kit.som("porta"), -3, 1.2)
	create_tween().tween_property(_folha_gar, "rotation:y", -1.7, 0.25)
	garagem.ativo = false

func _bater_grade() -> void:
	if fechada != 0.0 or davi.global_position.x < 24.2 or bichos.any(func(b: Vulto) -> bool: return b.visible and b.global_position.x > 23.5):
		return
	fechada = 4.5
	davi._tocar(Kit.som("porta_aco"), -4, 1.2)
	acertar()

func _embarcar() -> void:
	if not Missoes.avancar(MISSAO, 7):
		return
	fuga = -1.0
	davi.set_physics_process(false)
	davi.cam.primeira = true
	davi.cam._troca = 0.0
	davi.cam.yaw = PI
	davi.cam.pitch = -0.05
	davi._tocar(Kit.som("porta_aco"), -5, 1.4)
	davi._tocar(Kit.som("motor_pega"), -6, 1.0)
	acertar()
	for i in 3:                                      # um sobe no capo, os outros rodeiam
		var b := bichos[i]
		b._acao += 1
		b.ocupado = false
		b.parar()
		b.visible = true
		b.colocar(onibus.position + [Vector3(0.35, 0, 6.7), Vector3(2.4, 0, 3.4), Vector3(-2.3, 0, 2.6)][i], onibus.position + Vector3(0.3, 0, 4.4))
	_trepado = bichos[0]
	_trepado.global_position.y = 1.30
	_trepado.rotation.x = -0.42                       # debrucado no para-brisa
	_trepado.agir("Golpe", "rosnado", 6)
	_murro = 0.6
	legenda.emit("A chave está no contato. Solte o freio.", 4.0)

func _partir() -> void:
	freio.progresso = 0.0
	if passo() != 8 or _anda_onibus >= 0:
		return
	_anda_onibus = 0.0
	davi.controle = false
	freio.ativo = false
	for f in _farol:
		f.light_energy = 9.0
	davi._tocar(Kit.som("motor_loop"), -4, 0.9)
	legenda.emit("Quarenta e um lugares, e um passageiro.", 4.5)

## O onibus desce a rampa, arrebenta o portao e some na nevoa.
func _descer(dt: float) -> void:
	var antes := onibus.position.z
	_anda_onibus += dt
	onibus.position.z = -1.6 + 1.15 * _anda_onibus * _anda_onibus
	davi.cam.tremor = maxf(davi.cam.tremor, 0.22)
	if antes < -1.0 + 0.2 and onibus.position.z >= -0.8:
		_portao.visible = false
		_barrar("portao", false)
		davi.cam.tremor = 1.2
		davi._tocar(Kit.som("batida_aco"), 2, 0.8)
		_trepado.agir("Golpe", "grito", 4)
	if _trepado and _trepado.visible:                # vai no capo ate o portao, e escorrega para o lado
		var solto := maxf(0.0, _anda_onibus - 1.5)
		_trepado.global_position = onibus.position + Vector3(0.35 - 3.0 * solto, maxf(0.0, 1.30 - 2.6 * solto * solto), 6.7 - 1.2 * solto)
		_trepado.rotation.z = minf(1.2, solto * 1.6)
		if solto > 1.2:
			_trepado.visible = false
			_trepado.rotation = Vector3.ZERO
	if _anda_onibus > 5.6 and not eventos.has("fim"):
		eventos["fim"] = true
		Missoes.avancar(MISSAO, 8)
		Missoes.achar("pantano")
		Mochila.guardar()
		terminou.emit()

# ---------- os tres ----------

func _mudar(b: Vulto, m: int) -> void:
	b.set_meta("modo", m)
	b.set_meta("t", 0.0)

func _seguir(b: Vulto, v: float) -> bool:
	var r: Array = b.get_meta("rota")
	while not r.is_empty() and b.distancia(r[0]) < 0.6:
		r.pop_front()
	if r.is_empty():
		b.parar()
		return true
	b.ir(r[0], v)
	return false

func _foge(b: Vulto) -> void:
	if b.get_meta("modo") == MESA:
		return
	var longe_: Vector2 = RONDA_P[0][0]
	for z: Array in RONDA_P:
		for q: Vector2 in z:
			if _em(q).distance_to(davi.global_position) > _em(longe_).distance_to(davi.global_position):
				longe_ = q
	b._acao += 1
	b.ocupado = false
	b.set_meta("rota", _rota(b, _em(longe_)))
	b.set_meta("viu", 0.0)
	_mudar(b, FOGE)
	b.falar("rosnado", 0)

func _escutar(p: Vector3, alcance: float, isca: bool) -> void:
	if passo() != 4 or not _pronto or _entram > 0:
		return
	for b in bichos:
		var m: int = b.get_meta("modo", RONDA)
		if m == CACA and isca and alcance > 60 and b.distancia(davi.global_position) > 3.0:      # nem a caca resiste ao aviso
			m = OUVIR
			b.set_meta("viu", 0.0)
		if m in [FOGE, CACA, MESA] or b.distancia(p) > alcance * (1.0 if isca else 1.3) or not isca and alcance < 5.5:
			continue
		if m == OUVIR and b.get_meta("isca") and not isca:
			continue
		var r := _rota(b, p + Vector3(0.9, 0, 0).rotated(Vector3.UP, bichos.find(b) * 2.1) * (1.0 if isca else 0.0))
		if r.is_empty():
			continue
		if m != OUVIR:
			b.falar("assobio", -4)
		b.set_meta("rota", r)
		b.set_meta("isca", isca)
		_mudar(b, OUVIR)

func _ve(b: Vulto) -> bool:
	var p := davi.global_position
	if davi.morto or not REFEITORIO.grow(1.0).has_point(Vector2(p.x, p.z)):
		return false
	var d := b.distancia(p)
	var alto: float = b.get_meta("alto")
	var f := b.frente().dot(((p - b.global_position) * Vector3(1, 0, 1)).normalized())
	var ate := 12.0 if davi.lanterna() else 4.6 if davi.mov.agachado else 10.0
	if d > ate + alto * 2.0 or f < 0.3 and d > 1.3:
		return false
	var q := PhysicsRayQueryParameters3D.create(b.global_position + Vector3.UP * 1.25 + b.frente() * 0.3, p + Vector3.UP * (0.45 if davi.mov.agachado else 1.35), 1)
	q.exclude = [davi.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## Pula para cima de uma mesa e olha em volta. De la ele ve por cima das outras; quem esta colado na mesa, nao.
func _subir(b: Vulto, i: int) -> void:
	var esta := _cena
	var q: Vector2 = MESAS[i]
	b.parar()
	_mudar(b, MESA)
	b._acao += 1
	b.ocupado = true
	b.anim.play("Correr", 0.1)
	var de := b.global_position
	var ate := Vector3(clampf(de.x, q.x - 1.6, q.x + 1.6), TAMPO, q.y)
	b.rotation.y = atan2(-(ate.x - de.x), -(ate.z - de.z))
	var salto := func(k: float, a: Vector3, c: Vector3) -> void: b.global_position = a.lerp(c, k) + Vector3.UP * sin(k * PI) * 0.55
	var tw := create_tween()
	tw.tween_method(salto.bind(de, ate), 0.0, 1.0, 0.45)
	await tw.finished
	if esta != _cena or not is_inside_tree():
		return
	b.set_meta("alto", 1.0)
	_som_batida.position = ate
	_som_batida.stream = Kit.som("talheres")
	_som_batida.play()
	b.agir("Alerta", "assobio", 0)
	_dizer("mesa", "Ele sobe nas mesas para olhar por cima. Fique colado na sua.", 5.0)
	var g := b.rotation.y
	var olha := create_tween()
	olha.tween_property(b, "rotation:y", g + 1.3, 1.4).set_trans(Tween.TRANS_SINE)
	olha.tween_property(b, "rotation:y", g - 1.3, 2.4).set_trans(Tween.TRANS_SINE)
	await olha.finished
	if esta != _cena or not is_inside_tree():
		return
	b.set_meta("alto", 0.0)
	var c := _grade_a.get_point_position(_livre_em(Vector2(ate.x, q.y + (1.7 if _rng.randf() < 0.5 else -1.7))))
	b._acao += 1
	b.ocupado = true
	b.anim.play("Correr", 0.1)
	var desce := create_tween()
	desce.tween_method(salto.bind(ate, _em(c)), 0.0, 1.0, 0.4)
	await desce.finished
	if esta != _cena or not is_inside_tree():
		return
	b.ocupado = false
	b.set_meta("rota", [])
	b.set_meta("espera", 0.5)
	_mudar(b, RONDA)
	if float(b.get_meta("viu")) >= 0.75:
		_ataca(b)

func _mesa_perto(b: Vulto) -> int:
	for i in MESAS.size():
		var q: Vector2 = MESAS[i]
		if absf(b.global_position.x - q.x) < 2.4 and absf(b.global_position.z - q.y) < 2.4 and b.distancia(davi.global_position) > 4.5:
			return i
	return -1

func _bicho(b: Vulto, dt: float) -> void:
	var m: int = b.get_meta("modo")
	var t: float = b.get_meta("t") + dt
	b.set_meta("t", t)
	var p := davi.global_position
	var ve := _ve(b)
	var ganho := 1.5 if davi.lanterna() else 0.75 if davi.mov.agachado else 1.1
	var viu := clampf(float(b.get_meta("viu")) + (dt * ganho * Nivel.sente() if ve else -dt * 0.4), 0.0, 1.0)
	if b.get_meta("isca", false) and m == OUVIR and (aviso > 0 or b.distancia(p) > 1.5):
		viu = minf(viu, 0.6)
	b.set_meta("viu", viu)
	match m:
		RONDA:
			if viu >= 0.75:
				_ataca(b)
				return
			if _seguir(b, 1.35) and not b.ocupado:
				var e: float = b.get_meta("espera") - dt
				b.set_meta("espera", e)
				if e < 0:
					b.set_meta("espera", _rng.randf_range(1.2, 3.2))
					var i := _mesa_perto(b)
					if i >= 0 and _rng.randf() < 0.35 and not bichos.any(func(o: Vulto) -> bool: return o.get_meta("modo") == MESA):
						_subir(b, i)
						return
					if _rng.randf() < 0.25:
						b.set_meta("zona", (int(b.get_meta("zona")) + 1) % 3)
					b.set_meta("rota", _rota(b, _em((RONDA_P[b.get_meta("zona")] as Array).pick_random())))
		OUVIR:
			if viu >= 0.75:
				_ataca(b)
			elif _seguir(b, 4.2 if b.get_meta("isca", false) else 2.6) and t > (6.0 if b.get_meta("isca", false) else 3.5) and aviso <= 0:
				b.set_meta("isca", false)
				_mudar(b, RONDA)
		CACA:
			var perdeu: float = 0.0 if ve else float(b.get_meta("perdeu")) + dt
			b.set_meta("perdeu", perdeu)
			if davi.morto or t > 16.0 or perdeu > 3.0:
				b.parar()
				b.set_meta("viu", 0.0)
				b.set_meta("rota", [])
				b.agir("Alerta", "assobio", 0)
				_mudar(b, RONDA)
				return
			var d := b.distancia(p)
			if d < 6.0 and ve and davi.lanterna() and davi.encara(b.global_position + Vector3.UP * 0.9, 0.92):
				var k: float = b.get_meta("encara") + dt
				b.set_meta("encara", k)
				b.parar()
				b.rotation.y = rotate_toward(b.rotation.y, atan2(b.global_position.x - p.x, b.global_position.z - p.z), dt * 5.0)
				if k > 1.8:
					b.set_meta("encara", 0.0)
					_foge(b)
				return
			b.set_meta("encara", maxf(0.0, float(b.get_meta("encara")) - dt))
			if d < 1.6 and ve:
				_golpe(b)
				for o in bichos:                      # depois do golpe os tres recuam: da tempo de sumir de novo
					_foge(o)
				return
			if ve and fmod(t, 0.35) < dt or (b.get_meta("rota") as Array).is_empty():
				b.set_meta("rota", _rota(b, p))
			_seguir(b, 4.3 * Nivel.rapidez())
		FOGE:
			if _seguir(b, 4.6) and t > 5.0:
				b.set_meta("viu", 0.0)
				_mudar(b, RONDA)

func _golpe(b: Vulto) -> void:
	b.parar()
	b.agir("Golpe", "rosnado", 4)
	if not Nivel.paz():
		davi.ferir(Nivel.dano(1), b.global_position, REGRA if fuga < 0 else "Não pare para olhar. Siga as setas amarelas\ne bata a grade depois de passar.")

## Um ataca de cada vez; os outros vao cercar, um de cada lado.
func _ataca(b: Vulto) -> void:
	if bichos.any(func(o: Vulto) -> bool: return o != b and o.get_meta("modo") == CACA):
		b.set_meta("viu", 0.6)
		return
	_dizer("viram", "Ele viu você. Quebre a visão com uma mesa, ou aponte a lanterna para a cara dele.", 4.5)
	b.falar("rosnado", 4)
	b.set_meta("perdeu", 0.0)
	b.set_meta("rota", [])
	_mudar(b, CACA)
	var de := (davi.global_position - b.global_position) * Vector3(1, 0, 1)
	var lado := 1.0
	for o in bichos:
		if o != b and o.get_meta("modo") in [RONDA, OUVIR] and not o.get_meta("isca"):
			o.set_meta("rota", _rota(o, davi.global_position + de.normalized().rotated(Vector3.UP, 1.4 * lado) * 4.5))
			_mudar(o, OUVIR)
			lado = -lado

## Na garagem nao ha onde se esconder: os tres vem atras, e so a grade os segura.
func _perseguir(dt: float) -> void:
	var antes := fuga
	fuga += dt
	if fechada > 0:
		fechada -= dt
		_murro -= dt
		if _murro < 0:
			_murro = 0.8
			_som_batida.position = Vector3(24, 1.2, GRADE.y)
			_som_batida.stream = Kit.som("batida_aco")
			_som_batida.play()
		if fechada <= 0:
			fechada = -1.0
			acertar()
	if antes < VEM and fuga >= VEM:
		for i in 3:
			var b := bichos[i]
			b._acao += 1
			b.ocupado = false
			b.visible = true
			b.set_meta("rota", [])
			b.set_meta("espera", 0.0)
			b.colocar(_em([Vector2(9.4, -11.6), Vector2(9.6, -13.6), Vector2(9.2, -16.0)][i]), _em(Vector2(15.5, -7)))
		bichos[0].falar("grito", 4)
	if fuga < VEM:
		return
	var p := davi.global_position
	for i in 3:
		var b := bichos[i]
		if davi.morto:
			b.parar()
			continue
		var e: float = float(b.get_meta("espera")) - dt
		b.set_meta("espera", e)
		if e > 0 or b.ocupado:
			b.parar()
			continue
		if (b.get_meta("rota") as Array).is_empty() or fmod(fuga + i * 0.1, 0.3) < dt:
			var presos := fechada > 0 and b.global_position.x < 24
			b.set_meta("rota", _rota(b, Vector3(23.2, 0, GRADE.y + (i - 1) * 0.7) if presos else p))
		_seguir(b, (4.9 - 0.25 * i) * Nivel.rapidez())
		if b.distancia(p) < 1.5 and not (fechada > 0 and b.global_position.x < 24 and p.x > 24):
			_golpe(b)
			for o in bichos:
				o.set_meta("espera", 2.6)

func _physics_process(dt: float) -> void:
	_t += dt
	if not _pronto:
		return
	var p := davi.global_position
	var s := passo()
	if s == 1 and _t > 2.0:
		_dizer("chegou", "A galeria passa por baixo deste prédio. Ache por onde sair.", 5.0)
	if _entram > 0:
		_entram -= dt
		if _entram <= 0:
			_chegam()
	elif s == 4:
		for b in bichos:
			_bicho(b, dt)
	if aviso > 0:
		var antes := aviso
		aviso -= dt
		if floorf(antes / 1.5) != floorf(aviso / 1.5):
			Ruido.distrair(_em(CAIXA, 1.0), 80.0, "aviso")
		if aviso <= 0:
			recarga = 16.0
			_som_aviso.stop()
			acertar()
	elif recarga > 0:
		recarga -= dt
		if recarga <= 0:
			acertar()
	if s == 5 and p.x > 9.2 and (_barra.cozinha as StaticBody3D).collision_layer == 0:
		_entrou_na_cozinha()
	if s in [5, 6] and p.x > 8.5:                    # eles esmurram a persiana
		_murro -= dt
		if _murro < 0:
			_murro = _rng.randf_range(1.8, 4.2)
			_som_batida.stream = Kit.som("batida_aco")
			_som_batida.play()
			_persiana.position.x = 8.10
			create_tween().tween_property(_persiana, "position:x", 8.0, 0.25)
	if s == 5 and p.x <= 8.5:                        # a porta aberta e eles vindo: ninguem espera na soleira
		for b in bichos:
			_bicho(b, dt)
	if s == 7 and fuga >= 0:
		_perseguir(dt)
	if s == 8:
		davi.global_position = onibus.global_transform * BANCO
		if _anda_onibus >= 0:
			_descer(dt)
		else:
			_murro -= dt
			if _murro < 0:
				_murro = _rng.randf_range(0.9, 1.7)
				davi.cam.tremor = maxf(davi.cam.tremor, 0.45)
				_som_batida.position = onibus.position + Vector3(0, 1.6, 5)
				_som_batida.stream = Kit.som("batida_aco")
				_som_batida.play()
				bichos[_rng.randi() % 3].agir("Golpe", "rosnado", 2)
	elif s >= 9 and _anda_onibus >= 0:
		_descer(dt)
		davi.global_position = onibus.global_transform * BANCO
	var perto := INF
	for b in bichos:
		if b.visible and s >= 4:
			perto = minf(perto, b.distancia(p))
	_bate -= dt
	if perto < 9 and _bate < 0 and not davi.morto:
		_bate = lerpf(0.45, 1.2, perto / 9.0)
		_coracao.volume_db = lerpf(-6, -20, perto / 9.0)
		_coracao.play()

## A planta do centro de visitantes.
func folha() -> Dictionary:
	return {"area": Rect2(-20, -26, 60, 52), "ruas": [Rect2(-2.7, 14.3, 5.4, 4.4), Rect2(-13.7, 0.3, 27.4, 13.4), Rect2(-13.7, -19.7, 21.4, 19.4), Rect2(8.3, -19.7, 9.4, 12.4), Rect2(8.3, -6.7, 9.4, 6.4), Rect2(18.3, -19.7, 5.5, 25.4), Rect2(24.2, -19.7, 9.5, 25.4)],
		"marcas": [["SAGUÃO", Vector2(2, 10)], ["REFEITÓRIO", Vector2(-3, -10)], ["COZINHA", Vector2(13, -15)], ["DESPACHO", Vector2(13, -3.6)], ["GARAGEM", Vector2(29, -13)]], "saidas": [["Galeria", Vector2(1.6, 18)]]}
