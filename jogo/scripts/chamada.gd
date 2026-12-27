class_name Chamada
extends Bairro
## Secundaria Vinte e Tres Nomes: a escola da Cidade Abandonada, onde um sino ainda toca sozinho.
## Dois Deinonychus rondam as salas e correm para o sino toda vez que ele toca. Na cozinha se passa agachado entre as
## bancadas, e um deles fica preso na camara fria. No fim, Davi le a chamada no microfone e a turma responde.

const MISSAO := "chamada"
const PORTA := Vector2(71.6, -20)                # na Cidade, no fim da rua leste
const ALT := 3.5
const AREA := Rect2(-18, -10, 36, 22)
const ENTRADA := Rect2(-23, -2.6, 5, 5.2)
const CAMARA := Rect2(3, 1.5, 6, 3.7)
const COZINHA := Rect2(-6, 1.5, 15, 10.5)
const DESPENSA := Rect2(9, 1.5, 9, 10.5)
const SINO := Vector2(16.0, 0)
const PORTA_FRIA := Vector2(5.0, 5.2)
const TALHERES := [Rect2(-0.7, 6.5, 2.3, 3.7), Rect2(3.0, 10.1, 1.8, 1.2)]
const DE_SINO := 36.0                            # segundos entre um toque e outro
const REGRA := "Eles escutam passos e procuram pela sala.\nAgache atrás dos móveis e ande quando o sino tocar."
const RONDA_SALAS := [Vector2(-13.5, -4.4), Vector2(-4.5, -3.0), Vector2(4.5, -5.0), Vector2(13.5, -4.0), Vector2(-15, 0), Vector2(0, 0), Vector2(12, 0), Vector2(-12, 5.0), Vector2(-8.5, 9.5)]
const RONDA_COZINHA := [Vector2(-5, 5.8), Vector2(8, 6.0), Vector2(8, 8.4), Vector2(-5, 8.4), Vector2(0.5, 10.7), Vector2(-5, 10.7), Vector2(1.8, 5.8), Vector2(-1.5, 2.0), Vector2(-9, 8), Vector2(6.0, 10.7)]
enum {RONDA, OUVIR, CACA, FOGE, PRESO}

var diario: Ponto
var papeis: Array[Ponto] = []
var chave: Ponto
var relogio: Ponto
var tranca: Ponto                                # a porta da camara fria, por fora
var despensa: Ponto
var carta: Ponto
var bolsa: Ponto
var microfone: Ponto
var saida: Ponto
var bichos: Array[Vulto] = []
var sino := 14.0                                 # quanto falta para tocar
var tocando := 0.0
var toca_em := -1.0                              # o relogio de corda
var _grade := AStarGrid2D.new()
var _folha_fria: Node3D
var _barra_fria: StaticBody3D
var _folha_desp: Node3D
var _folha_corr: Node3D
var _campana: Node3D
var _som_sino: AudioStreamPlayer3D
var _som_rel: AudioStreamPlayer3D
var _som_porta: AudioStreamPlayer3D
var _radio: AudioStreamPlayer
var _coracao: AudioStreamPlayer
var _bate := 0.0
var _murro := 0.0
var _vem := 0.0
var _lampadas: Array[StandardMaterial3D] = []
var _pronto := false
var _barulho_t := 0.0

func passo() -> int:
	return Missoes.passo[MISSAO]

func piso(p: Vector3) -> Array:
	var q := Vector2(p.x, p.z)
	if TALHERES.any(func(r: Rect2) -> bool: return r.has_point(q)):
		return ["Metal", 2.2]
	return ["Concreto", 1.0]

func _ready() -> void:
	numero = 26
	missao = MISSAO
	meia = 30.0
	z_sul = 20.0
	z_norte = -18.0
	seguro = Vector2(-20.5, 0)
	_rng.seed = 23
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color(0.02, 0.03, 0.05)
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.34, 0.44, 0.58)
	_amb.ambient_light_energy = 0.42
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.fog_enabled = true
	_amb.fog_light_color = Color(0.020, 0.028, 0.040)
	_amb.fog_density = 0.018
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
	_sala_tres()
	_biblioteca()
	_artes()
	_secretaria()
	_refeitorio()
	_cozinha()
	_a_despensa()
	_corredor()
	_criar_davi(seguro, -PI / 2)
	for i in 2:
		var b := _novo("deinonychus", _em(Vector2(4.5 + i * 9, -5)), 0.98)
		b.remove_from_group("animais")
		b.corpo = 0.3
		b.giro = 6.0
		b.atingido.connect(func(_q: String) -> void:
			if b.get_meta("modo") != PRESO:
				_foge(b))
		bichos.append(b)
	_radio = Kit.fonte(self, "chiado", -4)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "vento_loop", -22).play()
	Kit.fonte(self, "gotas_loop", -26).play()
	Ruido.ouvido.connect(func(p: Vector3, a: float) -> void:
		if TALHERES.any(func(r: Rect2) -> bool: return r.has_point(Vector2(p.x, p.z))) and p.distance_to(davi.global_position) < 1.0 and _t - _barulho_t > 0.7:
			_barulho_t = _t
			davi._tocar(Kit.som("talheres"), -8 if a > 6 else -20, _rng.randf_range(0.9, 1.15))
			if a > 6:
				_dizer("talheres", "Talheres no chão. Dê a volta, ou passe agachado e bem devagar.", 4.5)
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

## Fechar o jogo aqui devolve a rua da escola, com o que ja descobriu.
func guardar() -> void:
	Mochila.guardar()

# ---------- por onde os bichos passam ----------

func _celula(q: Vector2) -> Vector2i:
	return Vector2i(floori((q.x + 19.0) / 0.5), floori((q.y + 11.0) / 0.5))

func _fazer_grade() -> void:
	_grade.region = Rect2i(0, 0, 76, 48)
	_grade.cell_size = Vector2(0.5, 0.5)
	_grade.offset = Vector2(-18.75, -10.75)
	_grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grade.update()
	var f := SphereShape3D.new()
	f.radius = 0.34
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.collision_mask = 1
	q.exclude = [davi.get_rid()]
	var e := get_world_3d().direct_space_state
	_barra_fria.collision_layer = 0
	for i in 76:
		for j in 48:
			var p := _grade.get_point_position(Vector2i(i, j))
			q.transform.origin = Vector3(p.x, 0.62, p.y)
			_grade.set_point_solid(Vector2i(i, j), not AREA.grow(-0.2).has_point(p) or not e.intersect_shape(q, 1).is_empty())
	_pronto = true
	_acertar_porta()

## A celula livre mais perto de um ponto.
func _livre_em(q: Vector2) -> Vector2i:
	var c := _celula(q)
	for r in 6:
		var melhor := Vector2i(-1, -1)
		var menor := INF
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var k := c + Vector2i(i, j)
				if maxi(absi(i), absi(j)) == r and _grade.is_in_boundsv(k) and not _grade.is_point_solid(k):
					var d := _grade.get_point_position(k).distance_to(q)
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
	for q: Vector2 in _grade.get_point_path(_livre_em(Vector2(b.global_position.x, b.global_position.z)), _livre_em(Vector2(p.x, p.z))):
		r.append(_em(q))
	if r.size() > 1:
		r.pop_front()
	return r

# ---------- o lugar ----------

func _paredes() -> void:
	var reb := _pele("CENTRAL", 1)
	var azu := _pele("FARMÁCIA", 1)
	var con := Sala.velho("concreto")
	var p := func(a: Vector2, b: Vector2, vaos: Array, m: Material = reb) -> void: l._muro(l, a, b, ALT, m, vaos)
	l._bloco(l, Vector3(0, -0.10, -4.3), Vector3(36, 0.24, 11.6), _pele("CENTRAL", 2))
	l._bloco(l, Vector3(0, -0.10, 6.75), Vector3(36, 0.24, 10.5), _pele("FARMÁCIA", 2))
	l._bloco(l, Vector3(0, ALT + 0.1, 1), Vector3(36.4, 0.2, 22.4), con, false)
	l._bloco(l, Vector3(-20.5, ALT + 0.1, 0), Vector3(5, 0.2, 5.4), con, false)
	l._bloco(l, Vector3(-20.5, -0.10, 0), Vector3(5, 0.24, 5.2), _pele("CENTRAL", 2))
	# por fora
	var janelas := []
	for k in 8:
		janelas.append([2.4 + k * 4.5 - (0.3 if k % 2 else 0.0), 2.4, 1.2, 2.8])
	p.call(Vector2(-18, -10), Vector2(18, -10), janelas)
	p.call(Vector2(-18, 12), Vector2(18, 12), [[2.5, 2.2, 1.6, 2.9], [7.0, 2.2, 1.6, 2.9], [14.5, 2.4, 1.9, 2.9], [20.5, 2.4, 1.9, 2.9]], azu)
	p.call(Vector2(18, -10), Vector2(18, 12), [[10.0, 1.6, 1.3, 2.6]])
	p.call(Vector2(-18, -10), Vector2(-18, 12), [[10.0, 2.0, 0.0, 2.4]])
	# a entrada
	p.call(Vector2(-23, -2.6), Vector2(-18, -2.6), [])
	p.call(Vector2(-23, 2.6), Vector2(-18, 2.6), [])
	p.call(Vector2(-23, -2.6), Vector2(-23, 2.6), [])
	# o corredor
	p.call(Vector2(-18, -1.5), Vector2(18, -1.5), [[6.5, 1.4, 0.0, 2.3], [11.6, 1.6, 1.2, 2.2], [15.0, 1.4, 0.0, 2.3], [24.0, 1.4, 0.0, 2.3], [31.5, 1.4, 0.0, 2.3]])
	p.call(Vector2(-18, 1.5), Vector2(18, 1.5), [[6.0, 1.6, 0.0, 2.4], [15.0, 1.4, 0.0, 2.3], [31.5, 1.4, 0.0, 2.3]])
	for x: float in [-9.0, 0.0, 9.0]:
		p.call(Vector2(x, -10), Vector2(x, -1.5), [])
	p.call(Vector2(-6, 1.5), Vector2(-6, 12), [[3.0, 1.8, 1.05, 2.1], [6.7, 1.5, 0.0, 2.3]], azu)
	p.call(Vector2(9, 1.5), Vector2(9, 12), [[7.6, 1.4, 0.0, 2.3]], azu)
	var frio := Sala.velho("azulejo")
	p.call(Vector2(3, 5.2), Vector2(9, 5.2), [[2.0, 1.4, 0.0, 2.2]], frio)
	p.call(Vector2(3, 1.5), Vector2(3, 5.2), [], frio)
	# o luar pelas janelas
	var vidro := l._cor(Color(0.42, 0.56, 0.80), 0.55, 0.3)
	for k in 8:
		var x := -18 + 2.4 + k * 4.5 - (0.3 if k % 2 else 0.0)
		l._bloco(l, Vector3(x, 2.0, -10.25), Vector3(2.6, 1.8, 0.02), vidro, false)
		l._bloco(l, Vector3(x, 2.0, -10.0), Vector3(0.05, 1.6, 0.08), Sala.velho("escuro"), false)
		l._bloco(l, Vector3(x, 2.0, -10.0), Vector3(2.4, 0.05, 0.08), Sala.velho("escuro"), false)
	for q: Array in [[-15.5, 2.2, 2.25], [-11.0, 2.2, 2.25], [-3.5, 2.4, 2.4], [2.5, 2.4, 2.4]]:
		l._bloco(l, Vector3(q[0], q[2], 12.25), Vector3(q[1] + 0.2, 1.4, 0.02), vidro, false)
	for x: float in [-13.5, -4.5, 4.5, 13.5]:
		l._luz(l, Vector3(x, 2.5, -8.6), Color(0.45, 0.62, 1.0), 1.3, 9.0, x in [-13.5, 13.5])
	_parede(Vector3(0, 2, -10.1), Vector3(36, 5, 0.1))
	_parede(Vector3(0, 2, 12.1), Vector3(36, 5, 0.1))
	_parede(Vector3(18.1, 2, 1), Vector3(0.1, 5, 22))

## Uma porta de madeira escancarada, com o nome da sala em cima.
func _porta(q: Vector2, nome: String, sul: bool, aberta := 1.9) -> Node3D:
	var s := 1.0 if sul else -1.0                     # para que lado ela abre
	var g := Node3D.new()
	g.position = Vector3(q.x - 0.68, 0, q.y + 0.08 * s)
	g.rotation.y = -aberta * s
	l.add_child(g)
	l._bloco(g, Vector3(0.66, 1.13, 0), Vector3(1.3, 2.22, 0.05), Sala.velho("madeira"), false)
	l._bloco(g, Vector3(0.66, 1.65, 0), Vector3(0.5, 0.5, 0.06), l._cor(Color(0.05, 0.07, 0.09), 0, 0.2), false)
	if nome != "":
		l._placa(l, tr(nome), Vector3(q.x, 2.62, q.y - 0.12 * s), 0.0034, Color(0.88, 0.82, 0.62), Vector3(0, PI if sul else 0.0, 0))
	return g

func _corredor() -> void:
	_porta(Vector2(-11.5, -1.5), "SALA 3", false)
	_porta(Vector2(-3.0, -1.5), "BIBLIOTECA", false)
	_porta(Vector2(6.0, -1.5), "ARTES", false)
	_porta(Vector2(13.5, -1.5), "SECRETARIA", false)
	_porta(Vector2(-12.0, 1.5), "REFEITÓRIO", true)
	_porta(Vector2(-3.0, 1.5), "COZINHA", true)
	_folha_corr = _porta(Vector2(13.5, 1.5), "DESPENSA", true, 0.0)
	var barra := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = Vector3(1.4, 2.3, 0.12)
	f.shape = c
	barra.position = Vector3(13.5, 1.15, 1.5)
	barra.add_child(f)
	l.add_child(barra)
	_folha_corr.set_meta("barra", barra)
	var met := Sala.velho("metal")
	for q: Array in [[-16.4, -1.18], [-8.0, -1.18], [1.6, -1.18], [9.6, -1.18], [-8.8, 1.18], [1.5, 1.18], [6.5, 1.18]]:      # armarios da turma
		for k in 4:
			var cor := [Color(0.20, 0.30, 0.38), Color(0.24, 0.34, 0.30)][k % 2] as Color
			l._bloco(l, Vector3(q[0] + k * 0.44, 0.95, q[1]), Vector3(0.42, 1.9, 0.42), l._cor(cor, 0, 0.6))
			l._bloco(l, Vector3(q[0] + k * 0.44, 1.5, q[1] - 0.22 * signf(q[1])), Vector3(0.24, 0.02, 0.02), met, false)
	Restos.rastro(l, [Vector2(-6, 0.4), Vector2(0, -0.3), Vector2(5, 0.2), Vector2(6, -2.6)], altura, 0.9, 0.9)
	# o sino, no fim do corredor
	_campana = Node3D.new()
	_campana.position = Vector3(17.75, 2.95, 0)
	l.add_child(_campana)
	l._roda(_campana, Vector3(-0.06, 0, 0), 0.24, 0.10, l._cor(Color(0.48, 0.10, 0.07), 0, 0.35), 0.18).rotation.z = PI / 2
	l._luz(l, Vector3(16.6, 2.7, 0), Color(1, 0.30, 0.14), 2.6, 9.0)
	_som_sino = Kit.fonte3d(l, 90, 2)
	_som_sino.position = Vector3(17, 2.8, 0)
	for x: float in [-14.0, 0.5]:                     # as luzes de emergencia
		l._bloco(l, Vector3(x, 3.1, 1.40), Vector3(0.5, 0.18, 0.05), l._cor(Color(0.20, 0.95, 0.45), 1.6), false)
		l._luz(l, Vector3(x, 2.7, 0.6), Color(0.30, 1.0, 0.55), 0.9, 7.0)
	# a entrada, com a porta por onde ele veio
	saida = l._ponto(l, Vector3(-22.6, 1.1, 0), "Segure para voltar à rua", 0.8, 2.2)
	saida.usado.connect(_sair)
	for s: float in [-0.7, 0.7]:
		l._bloco(l, Vector3(-22.86, 1.15, s), Vector3(0.08, 2.3, 1.36), Sala.velho("madeira"), false)
	l._luz(l, Vector3(-20.6, 2.8, 0), Color(1.0, 0.74, 0.46), 1.5, 7.0)
	l._bola(l, Vector3(-20.6, 3.3, 0), 0.08, l._cor(Color(1, 0.75, 0.45), 4.0))
	l._placa(l, tr("ESCOLA DO VALE"), Vector3(-20.5, 2.5, -2.48), 0.0048, Color(0.88, 0.82, 0.62))
	Caos.foto(l, self, Vector3(-19.4, 1.55, -2.46), Vector3.ZERO, "velha_escola", "Escola do Vale", "“Turma de 1998. Vinte e dois alunos. Todos no ônibus.”")
	for k in 7:
		l._bloco(l, Vector3(-21.6 + (k % 4) * 0.5, 0.05, 1.7 + 0.2 * (k % 3)), Vector3(0.21, 0.004, 0.29), l._cor(Color(0.60, 0.56, 0.46), 0, 1.0), false, Vector3(0, k * 1.3, 0))
	Pegavel.criar(self, "pedra", _em(Vector2(-19.4, 1.9), 0.06))
	Pegavel.criar(self, "pedra", _em(Vector2(-19.8, 2.1), 0.06))

func _carteira(p: Vector2, giro: float, caida := false) -> void:
	var g := l._grupo(p, giro)
	var mad := Sala.velho("madeira")
	var esc := Sala.velho("escuro")
	if caida:
		g.rotation.z = PI / 2 - 0.1
		g.position.y += 0.3
	l._bloco(g, Vector3(0, 0.70, 0), Vector3(0.66, 0.05, 0.46), mad, not caida)
	for x: float in [-0.28, 0.28]:
		l._bloco(g, Vector3(x, 0.34, 0), Vector3(0.04, 0.70, 0.40), esc, false)
	l._bloco(g, Vector3(0, 0.42, 0.52), Vector3(0.40, 0.04, 0.38), mad, false)
	l._bloco(g, Vector3(0, 0.66, 0.70), Vector3(0.40, 0.26, 0.03), mad, false)
	l._bloco(g, Vector3(0, 0.40, 0.2), Vector3(0.60, 0.8, 0.9), esc).visible = false

func _sala_tres() -> void:
	for i in 4:
		for j in 3:
			_carteira(Vector2(-16.4 + i * 1.65, -4.0 - j * 1.75), 0.08 * sin(i * 3.0 + j), i == 2 and j == 0)
	l._bloco(l, Vector3(-17.86, 1.7, -5.8), Vector3(0.06, 1.3, 4.2), l._cor(Color(0.05, 0.12, 0.09), 0, 0.9), false)
	l._placa(l, tr("23 alunos. Faltas: 0"), Vector3(-17.80, 2.0, -5.8), 0.0036, Color(0.80, 0.82, 0.76), Vector3(0, PI / 2, 0))
	l._placa(l, tr("Quem escuta o sino chega em casa."), Vector3(-17.80, 1.5, -5.8), 0.0024, Color(0.72, 0.74, 0.68), Vector3(0, PI / 2, 0))
	# a mesa da professora, junto da janela
	l._modelo(l, "Mesa", Vector3(-10.4, 0, -8.6), Vector3(0, 0, 0))
	l._bloco(l, Vector3(-10.4, 0.4, -8.6), Vector3(1.4, 0.8, 0.7), Sala.velho("madeira")).visible = false
	diario = l._ponto(l, Vector3(-10.4, 0.98, -8.5), "Abrir o diário de classe", 0.0, 2.2)
	l._bloco(diario, Vector3(0, -0.13, 0), Vector3(0.34, 0.03, 0.46), l._cor(Color(0.12, 0.20, 0.34), 0, 0.8), false, Vector3(0, 0.2, 0))
	l._luz(diario, Vector3(0, 0.6, 0.2), Color(1, 0.80, 0.55), 0.6, 2.6)
	diario.usado.connect(_ler_diario)

func _biblioteca() -> void:
	for q: Array in [[-7.0, -5.2], [-7.0, -7.8], [-2.0, -6.2]]:
		_estante(Vector2(q[0], q[1]), 2.4, false, 0.7)
	_estante(Vector2(-8.4, -8.6), 1.8, true, 0.7)
	l._bloco(l, Vector3(-3.4, 0.72, -8.6), Vector3(2.0, 0.07, 0.9), Sala.velho("madeira"))
	l._bloco(l, Vector3(-3.4, 0.36, -8.6), Vector3(1.8, 0.7, 0.1), Sala.velho("madeira"))
	Restos.sangue(l, Vector3(-4.6, 0.1, -5.2), 1.5, 0.7)
	_papel(0, Vector3(-0.12, 1.45, -8.4), -PI / 2, "desenho_sino")

func _artes() -> void:
	var mad := Sala.velho("madeira")
	for q: Array in [[2.6, -7.6], [6.6, -7.4], [3.2, -4.4]]:
		l._bloco(l, Vector3(q[0], 0.78, q[1]), Vector3(2.2, 0.07, 1.1), mad)
		l._bloco(l, Vector3(q[0], 0.40, q[1] + 0.45), Vector3(1.9, 0.74, 0.06), mad)      # da para se esconder atras
		for x: float in [-0.95, 0.95]:
			l._bloco(l, Vector3(q[0] + x, 0.38, q[1]), Vector3(0.08, 0.76, 0.9), mad)
		for k in 5:
			l._roda(l, Vector3(q[0] - 0.7 + k * 0.33, 0.87, q[1] + 0.2 * sin(k * 2.0)), 0.045, 0.11, l._cor([Color(0.6, 0.12, 0.08), Color(0.12, 0.25, 0.5), Color(0.62, 0.5, 0.1), Color(0.15, 0.4, 0.2)][k % 4], 0, 0.4))
	for k in 6:                                       # varal de papeis que o tempo apagou
		l._bloco(l, Vector3(1.4 + k * 1.15, 2.35, -9.0), Vector3(0.5, 0.38, 0.005), l._cor(Color(0.60, 0.56, 0.46), 0.03, 1.0), false, Vector3(0.1 * sin(k * 2.0), 0.2 * sin(k * 3.0), 0))
	l._bloco(l, Vector3(4.4, 2.56, -9.0), Vector3(7.4, 0.01, 0.01), Sala.velho("escuro"), false)
	Caos.pregar(l, self, Vector3(4.5, 1.7, -1.62), PI, "muro_maos")
	_papel(1, Vector3(8.88, 1.45, -7.4), -PI / 2, "desenho_frio")

func _refeitorio() -> void:
	var mad := Sala.velho("madeira")
	for q: Array in [[-14.8, 5.2, 0.0], [-14.8, 8.8, 0.06], [-9.4, 5.0, -0.05], [-9.8, 9.4, 0.0]]:
		var g := l._grupo(Vector2(q[0], q[1]), q[2])
		l._bloco(g, Vector3(0, 0.74, 0), Vector3(3.0, 0.07, 0.8), mad)
		l._bloco(g, Vector3(0, 0.36, 0), Vector3(2.6, 0.72, 0.1), mad)
		for s: float in [-0.7, 0.7]:
			l._bloco(g, Vector3(0, 0.42, s), Vector3(3.0, 0.06, 0.28), mad)
		for k in 4:
			l._roda(g, Vector3(-1.1 + k * 0.72, 0.79, 0.15 * (-1 if k % 2 else 1)), 0.11, 0.02, l._cor(Color(0.72, 0.70, 0.62), 0, 0.4))
	l._luz(l, Vector3(-12, 2.6, 10.8), Color(0.45, 0.62, 1.0), 1.1, 8.0)
	Restos.corpo(l, Vector3(-17.2, 0, 10.9), 2.4, "Bento", false, true)
	Restos.sangue(l, Vector3(-16.4, 0.1, 10.2), 1.7, 0.2)
	_papel(2, Vector3(-17.88, 1.45, 7.0), PI / 2, "desenho_apito")

func _papel(i: int, p: Vector3, giro: float, qual: String) -> void:
	var n := Caos.pregar(l, self, p, giro, qual, 0.04)
	n.cede = false
	n.alcance = 2.2
	l._luz(n, Vector3(0, 0.6, 0), Color(1, 0.80, 0.55), 0.30, 2.4)
	n.usado.connect(_viu_papel.bind(i))
	papeis.append(n)

func _bancada(c: Vector2, larg: float, fogao := false) -> void:
	var aco := l._cor(Color(0.40, 0.44, 0.47), 0, 0.55)
	aco.metallic = 0.35
	l._bloco(l, Vector3(c.x, 0.50, c.y), Vector3(larg, 1.0, 0.9), aco)
	l._bloco(l, Vector3(c.x, 1.02, c.y), Vector3(larg + 0.08, 0.05, 0.98), aco, false)
	for k in int(larg / 0.75):
		for s: float in [-1.0, 1.0]:                  # portas e puxadores
			l._bloco(l, Vector3(c.x - larg / 2 + 0.4 + k * 0.75, 0.50, c.y + s * 0.455), Vector3(0.68, 0.80, 0.02), Sala.velho("metal"), false)
			l._bloco(l, Vector3(c.x - larg / 2 + 0.66 + k * 0.75, 0.60, c.y + s * 0.475), Vector3(0.02, 0.22, 0.02), Sala.velho("escuro"), false)
	for k in int(larg / 0.9):
		var x := c.x - larg / 2 + 0.5 + k * 0.9
		if fogao:
			l._roda(l, Vector3(x, 1.06, c.y - 0.1), 0.17, 0.03, Sala.velho("escuro"))
		if k % 2 == 0:
			l._roda(l, Vector3(x, 1.13, c.y + 0.12), 0.14, 0.17, Sala.velho("metal"))
	# a grade de cima, com conchas e panelas
	l._bloco(l, Vector3(c.x, 2.55, c.y), Vector3(larg * 0.9, 0.04, 0.5), Sala.velho("escuro"), false)
	for k in int(larg / 0.4):
		var x := c.x - larg * 0.43 + k * 0.4
		var alto := _rng.randf_range(0.16, 0.40)
		l._bloco(l, Vector3(x, 2.53 - alto / 2, c.y + 0.15 * sin(k * 2.1)), Vector3(0.018, alto, 0.018), aco, false)
		l._roda(l, Vector3(x, 2.52 - alto, c.y + 0.15 * sin(k * 2.1)), 0.05 + 0.07 * float(k % 3 == 0), 0.06, aco)

func _cozinha() -> void:
	_bancada(Vector2(-2.5, 7.1), 3.0, true)
	_bancada(Vector2(4.2, 7.1), 4.6)
	_bancada(Vector2(-2.5, 9.6), 3.0)
	_bancada(Vector2(4.2, 9.6), 4.6, true)
	_bancada(Vector2(-1.4, 4.4), 4.4)
	l._bloco(l, Vector3(1.0, 0.45, 11.55), Vector3(13.4, 0.9, 0.7), Sala.velho("metal"))
	for r: Rect2 in TALHERES:
		for k in int(r.get_area() * 5):
			var q := r.position + Vector2(_rng.randf() * r.size.x, _rng.randf() * r.size.y)
			l._bloco(l, _em(q, 0.045), Vector3(0.03, 0.01, 0.20), l._cor(Color(0.72, 0.76, 0.80), 0.03, 0.2), false, Vector3(0, _rng.randf() * TAU, 0))
		l._roda(l, _em(r.get_center() + Vector2(0.3, 0.2), 0.08), 0.17, 0.10, Sala.velho("metal"))
	# luz de um lado so: as bancadas fazem sombra comprida
	l._luz(l, Vector3(-3.5, 2.5, 11.2), Color(0.48, 0.66, 1.0), 1.5, 10.0, true)
	l._luz(l, Vector3(3.0, 2.7, 11.0), Color(0.48, 0.66, 1.0), 1.2, 9.0)
	l._bloco(l, Vector3(8.86, 3.0, 9.1), Vector3(0.05, 0.18, 0.5), l._cor(Color(0.20, 0.95, 0.45), 1.6), false)
	l._luz(l, Vector3(8.2, 2.7, 9.1), Color(0.30, 1.0, 0.55), 0.8, 5.0)
	# a camara fria
	l._bloco(l, Vector3(6, 1.75, 1.66), Vector3(5.8, 3.4, 0.04), l._cor(Color(0.52, 0.58, 0.62), 0, 0.5), false)
	var gelo := l._cor(Color(0.60, 0.72, 0.80), 0, 0.5)
	l._bloco(l, Vector3(6, 0.03, 3.35), Vector3(5.8, 0.04, 3.5), gelo, false)
	l._luz(l, Vector3(6, 2.8, 3.3), Color(0.62, 0.84, 1.0), 2.0, 6.5, true)
	l._bloco(l, Vector3(6, 3.2, 3.3), Vector3(1.2, 0.05, 0.12), l._cor(Color(0.8, 0.95, 1.0), 3.0), false)
	for x: float in [3.45, 8.55]:                     # prateleiras
		for y: float in [0.35, 1.0, 1.65]:
			l._bloco(l, Vector3(x, y, 3.0), Vector3(0.55, 0.04, 2.6), Sala.velho("metal"), y == 1.0)
			for k in 4:
				l._bloco(l, Vector3(x, y + 0.14, 2.0 + k * 0.66), Vector3(0.40, 0.24, 0.42), l._cor(Color(0.40, 0.36, 0.30).lerp(Color(0.6, 0.7, 0.75), 0.2 * (k % 3)), 0, 0.9), false)
		l._bloco(l, Vector3(x, 0.8, 3.0), Vector3(0.5, 1.6, 2.6), Sala.velho("metal")).visible = false
	for k in 3:                                       # ganchos vazios
		l._bloco(l, Vector3(5.0 + k, 2.85, 2.2), Vector3(0.03, 0.7, 0.03), Sala.velho("metal"), false)
		l._bloco(l, Vector3(5.06 + k, 2.5, 2.2), Vector3(0.14, 0.03, 0.03), Sala.velho("metal"), false)
	_volume_nevoa(Vector3(5.8, 1.6, 3.5), Vector3(6, 0.8, 3.35), 0.35, 0.8, 0.0, Color(0.75, 0.88, 1.0))
	chave = l._ponto(l, Vector3(8.2, 1.2, 3.4), "Pegar a chave da despensa", 0.0, 2.2)
	l._bloco(chave, Vector3(0, -0.12, 0), Vector3(0.16, 0.02, 0.05), l._cor(Color(0.85, 0.66, 0.25), 0.8, 0.3), false, Vector3(0, 0.5, 0))
	l._roda(chave, Vector3(-0.10, -0.12, 0.05), 0.05, 0.015, l._cor(Color(0.85, 0.66, 0.25), 0.8, 0.3))
	chave.usado.connect(_pegou_chave)
	relogio = l._ponto(l, Vector3(3.8, 1.18, 3.2), "Dar corda no relógio da cozinha", 0.0, 2.2)
	l._roda(relogio, Vector3(0, -0.06, 0), 0.10, 0.06, l._cor(Color(0.75, 0.70, 0.60), 0.1, 0.4)).rotation.z = PI / 2
	l._bloco(relogio, Vector3(0.04, -0.03, 0), Vector3(0.01, 0.07, 0.01), l._cor(Color(0.6, 0.05, 0.04), 0.5), false)
	relogio.usado.connect(_dar_corda)
	_som_rel = Kit.fonte3d(l, 40, 0)
	_som_rel.position = Vector3(3.8, 1.2, 3.2)
	_folha_fria = Node3D.new()
	_folha_fria.position = Vector3(PORTA_FRIA.x + 0.74, 0, PORTA_FRIA.y + 0.12)
	l.add_child(_folha_fria)
	var aco := l._cor(Color(0.50, 0.54, 0.57), 0, 0.3)
	aco.metallic = 0.7
	l._bloco(_folha_fria, Vector3(-0.74, 1.13, 0), Vector3(1.5, 2.26, 0.14), aco, false)
	l._bloco(_folha_fria, Vector3(-1.25, 1.1, 0.12), Vector3(0.10, 0.5, 0.10), l._cor(Color(0.55, 0.08, 0.05), 0.1, 0.4), false)
	_barra_fria = StaticBody3D.new()
	var f := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = Vector3(1.5, 2.3, 0.2)
	f.shape = c
	_barra_fria.position = Vector3(PORTA_FRIA.x, 1.15, PORTA_FRIA.y)
	_barra_fria.add_child(f)
	l.add_child(_barra_fria)
	_som_porta = Kit.fonte3d(l, 35, 2)
	_som_porta.position = _barra_fria.position
	tranca = l._ponto(l, Vector3(PORTA_FRIA.x + 1.35, 1.0, PORTA_FRIA.y + 0.45), "Segure para fechar a câmara fria", 0.5, 2.1)
	tranca.usado.connect(_fechar_camara)

func _a_despensa() -> void:
	_folha_desp = Node3D.new()                        # a porta de correr
	_folha_desp.position = Vector3(9.0, 0, 9.1)
	l.add_child(_folha_desp)
	l._bloco(_folha_desp, Vector3(0, 1.15, 0), Vector3(0.10, 2.3, 1.5), Sala.velho("metal"))
	for k in 3:
		l._bloco(_folha_desp, Vector3(-0.06, 0.6 + k * 0.5, 0.1), Vector3(0.01, 0.02, 0.5 - 0.1 * k), l._cor(Color(0.75, 0.70, 0.55), 0.1), false, Vector3(0.3 * k, 0, 0))
	despensa = l._ponto(l, Vector3(8.6, 1.1, 9.1), "Segure para abrir a despensa", 1.6, 2.0)
	despensa.usado.connect(_abrir_despensa)
	var mad := Sala.velho("madeira")
	for k in 2:                                       # os dois colchoes, lado a lado
		l._bloco(l, Vector3(15.4 + k * 1.3, 0.12, 10.4), Vector3(1.0 - 0.15 * k, 0.2, 2.0 - 0.4 * k), l._cor([Color(0.34, 0.30, 0.26), Color(0.22, 0.28, 0.36)][k], 0, 1.0), false)
		l._bloco(l, Vector3(15.4 + k * 1.3, 0.26, 11.1 - 0.15 * k), Vector3(0.5, 0.12, 0.32), l._cor(Color(0.60, 0.56, 0.48), 0, 1.0), false)
	_estante(Vector2(12.0, 11.3), 3.0, false, 0.5)
	_estante(Vector2(17.4, 5.0), 3.4, true, 0.4)
	Caos.caixote(l, Vector3(13.9, 0, 10.9), 0.2)
	l._luz(l, Vector3(13.9, 1.3, 10.6), Color(1.0, 0.62, 0.28), 2.0, 8.0, true)
	l._roda(l, Vector3(13.9, 0.72, 10.8), 0.04, 0.16, l._cor(Color(0.86, 0.80, 0.66), 0.2))
	l._bola(l, Vector3(13.9, 0.84, 10.8), 0.025, l._cor(Color(1.0, 0.70, 0.30), 6.0), 1.8)
	for k in 40:                                      # um risco por dia
		var x := 10.2 + (k / 5) * 0.42 + (k % 5) * 0.06
		l._bloco(l, Vector3(x, 1.6, 1.62), Vector3(0.012, 0.22, 0.012), l._cor(Color(0.82, 0.78, 0.66), 0.06, 1.0), false, Vector3(0, 0, 0.0 if k % 5 < 4 else 0.9))
	for q: Array in [[0.98, "Nino"], [1.58, "Marta"]]:      # a altura dos dois, na mesma parede
		l._bloco(l, Vector3(17.88, q[0], 8.4), Vector3(0.012, 0.012, 0.4), l._cor(Color(0.82, 0.78, 0.66), 0.06, 1.0), false)
		l._placa(l, q[1], Vector3(17.87, q[0] + 0.07, 8.4), 0.0011, Color(0.86, 0.82, 0.70), Vector3(0, -PI / 2, 0))
	carta = l._ponto(l, Vector3(16.0, 0.6, 9.0), "Ler a carta da professora", 0.0, 2.4)
	Caos.caixote(l, Vector3(16.0, 0, 8.8), 0.0)
	l._bloco(carta, Vector3(0, 0.02, -0.15), Vector3(0.24, 0.01, 0.32), l._cor(Color(0.84, 0.79, 0.66), 0.14, 0.9), false, Vector3(0, 0.3, 0))
	carta.usado.connect(_ler_carta)
	bolsa = l._ponto(l, Vector3(17.1, 0.5, 7.4), "Pegar a mochila de Nino", 0.0, 2.2)
	l._bloco(bolsa, Vector3(0, -0.22, 0), Vector3(0.24, 0.44, 0.36), l._cor(Color(0.16, 0.26, 0.48), 0, 0.9), false, Vector3(0, 0, 0.15))
	l._bloco(bolsa, Vector3(-0.13, -0.28, 0), Vector3(0.08, 0.22, 0.26), l._cor(Color(0.55, 0.14, 0.08), 0, 0.9), false, Vector3(0, 0, 0.15))
	bolsa.usado.connect(_pegou_bolsa)
	Pegavel.criar(self, "curativo", _em(Vector2(13.0, 4.0), 0.05))
	Pegavel.criar(self, "sinalizador", _em(Vector2(12.4, 4.2), 0.05))

func _secretaria() -> void:
	var mad := Sala.velho("madeira")
	l._bloco(l, Vector3(13.5, 0.76, -8.4), Vector3(3.4, 0.07, 1.0), mad)
	l._bloco(l, Vector3(13.5, 0.38, -8.4), Vector3(3.2, 0.74, 0.7), mad)
	l._bloco(l, Vector3(12.3, 1.35, -8.7), Vector3(1.0, 1.1, 0.4), Sala.velho("escuro"), false)      # a mesa de som
	for k in 23:                                      # uma lampada por aluno
		var m := l._cor(Color(0.30, 1.0, 0.50), 0.0)
		l._bola(l, Vector3(11.93 + (k % 6) * 0.15, 1.75 - (k / 6) * 0.15, -8.49), 0.030, m)
		_lampadas.append(m)
	microfone = l._ponto(l, Vector3(14.0, 1.05, -8.1), "Segure para ler a chamada", 1.4, 2.2)
	l._bloco(microfone, Vector3(0, -0.12, -0.2), Vector3(0.02, 0.32, 0.02), Sala.velho("metal"), false)
	l._bola(microfone, Vector3(0, 0.07, -0.16), 0.045, Sala.velho("escuro"))
	l._luz(microfone, Vector3(0, 0.6, 0.1), Color(1, 0.55, 0.30), 0.7, 3.0)
	microfone.usado.connect(_ler_chamada)
	l._cadeira(l, Vector3(14.2, 0, -6.9), 0.3, 0.0)
	l._modelo(l, "Armario", Vector3(10.0, 0, -9.4))
	l._bloco(l, Vector3(10.0, 1.0, -9.4), Vector3(1.0, 2.0, 0.5), Sala.velho("metal")).visible = false
	Caos.registro(l, self, Vector3(16.4, 0.86, -8.2), "Avisos da secretaria", ["“O sino segue ligado na bateria do telhado. Não desliguem: eles vão até ele, e a gente anda.”", "“Se alguém achar o menino antes de mim: ele gosta de desenhar. Diga que a professora não ficou brava.”"])
	l._bloco(l, Vector3(16.4, 0.4, -8.2), Vector3(0.8, 0.8, 0.6), mad)

# ---------- estado ----------

func desenhos() -> int:
	return range(3).filter(func(i: int) -> bool: return Missoes.tem("cha_papel_%d" % i)).size()

func repor() -> void:
	_cena += 1
	toca_em = -1.0
	tocando = 0.0
	_vem = 0.0
	sino = 14.0
	var s := passo()
	for i in bichos.size():
		var b := bichos[i]
		b._acao += 1
		b.ocupado = false
		b.parar()
		b.visible = s < 7
		b.set_meta("espera", 1.0 + i * 3.0)
		b.set_meta("viu", 0.0)
		b.set_meta("rota", [])
		b.set_meta("isca", false)
		b.set_meta("encara", 0.0)
		b.set_meta("perdeu", 0.0)
		b.colocar(_em([Vector2(4.5, -5.0), Vector2(12.0, 0.0)][i] if s < 4 else [Vector2(-9.0, 7.6), Vector2(-14.0, 3.0)][i]))
		_mudar(b, RONDA)
	if s >= 5 and s < 7:                             # um deles ja ficou la dentro
		bichos[0].colocar(_em(Vector2(6.0, 3.2)))
		_mudar(bichos[0], PRESO)
	acertar()

func acertar() -> void:
	var s := passo()
	diario.ativo = s == 1
	chave.ativo = s == 3
	chave.visible = s <= 3
	relogio.ativo = s == 4 and toca_em < 0 and not _som_rel.playing
	tranca.ativo = s == 4
	despensa.ativo = s <= 5 and s >= 2
	despensa.texto = "Segure para abrir a despensa" if s == 5 else "Olhar a porta da despensa"
	despensa.segurar = 1.6 if s == 5 else 0.0
	carta.ativo = s >= 6
	bolsa.ativo = s >= 6 and not Missoes.tem("mochila_nino")
	bolsa.visible = bolsa.ativo
	microfone.ativo = s == 7
	_folha_desp.position.z = 9.1 if s < 6 else 7.65
	_folha_corr.rotation.y = 0.0 if s < 7 else -1.8
	(_folha_corr.get_meta("barra") as StaticBody3D).collision_layer = 0 if s >= 7 else 1
	_acertar_porta()

func _acertar_porta() -> void:
	var fechada := passo() >= 5 and passo() < 7
	_folha_fria.rotation.y = 0.0 if fechada else 2.1
	_barra_fria.collision_layer = 1 if fechada else 0
	if _pronto:
		for x: float in [4.25, 4.75, 5.25, 5.75]:
			for z: float in [4.75, 5.25]:
				var c := _celula(Vector2(x, z))
				if fechada:
					if not _grade.is_point_solid(c):
						_grade.set_point_solid(c)
						_grade.set_meta("fria", (_grade.get_meta("fria", []) as Array) + [c])
				elif c in _grade.get_meta("fria", []):
					_grade.set_point_solid(c, false)

func em_perigo() -> bool:
	return bichos.any(func(b: Vulto) -> bool: return b.visible and b.get_meta("modo", RONDA) == CACA)

func levando() -> Array:
	var t := []
	var s := passo()
	if s == 2:
		t.append(tr("Desenhos") + "  %d/3" % desenhos())
	if s < 4 and s >= 1:
		t.append(tr("Sino tocando") if tocando > 0 else tr("Próximo sino  %d s") % ceili(sino))
	if s in [4, 5]:
		t.append(tr("Chave da despensa"))
	if s == 4 and toca_em > 0:
		t.append(tr("Relógio  %d s") % ceili(toca_em))
	return t

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	match passo():
		1: return Vector2(diario.position.x, diario.position.z)
		2:
			for i in 3:
				if not Missoes.tem("cha_papel_%d" % i):
					return Vector2(papeis[i].position.x, papeis[i].position.z)
		3: return Vector2(chave.position.x, chave.position.z)
		4: return Vector2(tranca.position.x, tranca.position.z) if toca_em >= 0 or _som_rel.playing else Vector2(relogio.position.x, relogio.position.z)
		5: return Vector2(despensa.position.x, despensa.position.z)
		6: return Vector2(carta.position.x, carta.position.z)
		7: return Vector2(microfone.position.x, microfone.position.z)
	return Vector2(-22.4, 0)

func _ler_diario() -> void:
	if not Missoes.avancar(MISSAO, 1):
		return
	davi._tocar(Kit.som("pagina"), -5, 1.0)
	if not ler("Diário de classe", ["“Turma de 1998. Professora Marta. 23 alunos.”", "“14h05. Ônibus. Subiram 22. Contei três vezes.\nFalta o 23. Nino. Ele se esconde quando o sino assusta.”", "“O motorista não pode esperar. Eu posso.”"]):
		legenda.emit("Vinte e dois subiram no ônibus. Faltou o 23: Nino.", 5.0)
	acertar()
	abrigar(Vector2(-11.4, -7.4))
	if desenhos() >= 3:
		Missoes.avancar(MISSAO, 2)
		acertar()

func _viu_papel(i: int) -> void:
	if not Missoes.pegar("cha_papel_%d" % i):
		return
	abrigar(Vector2(davi.global_position.x, davi.global_position.z))
	if desenhos() >= 3 and Missoes.avancar(MISSAO, 2):
		legenda.emit("DAVI — Uma porta que só abre por fora. É a câmara fria, na cozinha.", 5.0)
	acertar()

func _pegou_chave() -> void:
	if not Missoes.avancar(MISSAO, 3):
		return
	davi._tocar(Kit.som("item"), -6, 1.0)
	tocando = 0.0
	_som_sino.stop()
	abrigar(Vector2(5.6, 3.6))
	acertar()
	_vem = 5.0
	for i in 2:                                       # eles chegam pelo refeitorio
		var b := bichos[i]
		b._acao += 1
		b.ocupado = false
		b.parar()
		b.colocar(_em([Vector2(-9.0, 7.6), Vector2(-11.0, 3.4)][i]))
		b.set_meta("rota", [])
		b.set_meta("viu", 0.0)
		_mudar(b, RONDA)
	legenda.emit("O sino parou. Eles estão entrando na cozinha.", 4.5)
	bichos[0].falar("assobio", 2)

func _dar_corda() -> void:
	if toca_em >= 0:
		return
	toca_em = 14.0
	davi._tocar(Kit.som("clique"), -4, 1.3)
	acertar()
	legenda.emit("Toca em 14 segundos. Saia daqui e se esconda atrás de uma bancada.", 4.5)

func _na_camara(p: Vector3) -> bool:
	return CAMARA.has_point(Vector2(p.x, p.z))

func _fechar_camara() -> void:
	tranca.progresso = 0.0
	if passo() != 4:
		return
	var dentro_ := bichos.filter(func(b: Vulto) -> bool: return _na_camara(b.global_position))
	if _na_camara(davi.global_position):
		return
	if dentro_.is_empty():
		legenda.emit("Vazia. Espere um deles entrar." if toca_em < 0 or _som_rel.playing else "Ainda não. O relógio vai chamá-los.", 3.5)
		return
	Missoes.avancar(MISSAO, 4)
	var preso: Vulto = dentro_[0]
	if preso != bichos[0]:                            # o que fica preso e sempre o primeiro da lista
		bichos.reverse()
	for b: Vulto in dentro_:
		b._acao += 1
		b.ocupado = false
		b.parar()
		b.colocar(_em(Vector2(6.0 + 1.0 * dentro_.find(b), 3.0)), _em(PORTA_FRIA))
		_mudar(b, PRESO)
	acertar()
	_som_rel.stop()
	toca_em = -1.0
	_folha_fria.rotation.y = 2.1
	create_tween().tween_property(_folha_fria, "rotation:y", 0.0, 0.22)
	_som_porta.stream = Kit.som("porta_aco")
	_som_porta.play()
	_murro = 1.2
	davi.cam.tremor = maxf(davi.cam.tremor, 0.5)
	abrigar(Vector2(davi.global_position.x, davi.global_position.z))
	for b in bichos:
		if b.get_meta("modo") != PRESO:               # o outro vem ver, e fica farejando a porta
			_foge(b)
	legenda.emit("Os dois. Agora a despensa." if dentro_.size() > 1 else "Um está preso. O outro ainda anda por aqui.", 4.5)

func _abrir_despensa() -> void:
	despensa.progresso = 0.0
	if passo() < 5:
		davi._tocar(Kit.som("clique"), -8, 0.7)
		legenda.emit("Trancada. Do outro lado tem uma vela acesa há muito tempo, ou acesa hoje." if passo() < 4 else "A chave serve, mas a porta range. Prenda um deles primeiro.", 5.0)
		return
	if not Missoes.avancar(MISSAO, 5):
		return
	davi._tocar(Kit.som("porta"), -4, 0.8)
	acertar()
	_folha_desp.position.z = 9.1
	create_tween().tween_property(_folha_desp, "position:z", 7.65, 1.0)
	abrigar(Vector2(11.0, 9.1))
	legenda.emit("Dois colchões. Quarenta riscos na parede.", 4.5)

func _pegou_bolsa() -> void:
	if not Missoes.pegar("mochila_nino"):
		return
	davi._tocar(Kit.som("item"), -6, 0.9)
	Mochila.por("pedra", 4)
	Mochila.por("curativo", 1)
	legenda.emit("A mochila de Nino. Agora cabem mais pedras, sinalizadores e curativos.", 5.0)
	acertar()

func _ler_carta() -> void:
	davi._tocar(Kit.som("pagina"), -5, 1.0)
	var folhas := ["“Dia 40. Acabou a água. Nino, você está dormindo enquanto eu escrevo.”", "“Vou sair pela frente com o apito. Eles vêm atrás de mim, como vêm atrás do sino. Quando você ouvir três vezes, bem longe, corra para o outro lado.”",
		"“Não terminei a chamada daquele dia. Deixei o seu nome em branco, porque você estava comigo.\nQuem achar isto, por favor: o microfone da secretaria ainda funciona.”"]
	if not ler("Carta da professora Marta", folhas):
		legenda.emit(folhas[2], 7.0)
	if Missoes.avancar(MISSAO, 6):
		for b in bichos:
			b._acao += 1
			b.parar()
			b.visible = false
			_mudar(b, RONDA)
		acertar()
		abrigar(Vector2(13.5, 4.0))
		davi._tocar(Kit.som("porta"), -10, 1.1)
		get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
			_dizer("apito", "DAVI — O apito. A mulher caída na rua, com o crachá da escola.", 5.0))

## Le os nomes no microfone. Cada um que responde acende uma lampada.
func _ler_chamada() -> void:
	microfone.progresso = 0.0
	if passo() != 7 or eventos.has("lendo"):
		return
	eventos["lendo"] = true
	microfone.ativo = false
	var esta := _cena
	var acesas := 0
	for q: Array in [["", "DAVI — Escola do Vale, turma de 1998. Vou terminar a chamada. Ana.", 4.6, 0], ["cha_1", "[rádio] — Presente. Quem está lendo isso?", 4.4, 1], ["", "DAVI — Beto. Célia. Dario.", 3.0, 0],
			["cha_2", "[rádio] — Presente.", 1.8, 2], ["cha_3", "[rádio] — Presente, professora.", 2.6, 3], ["cha_4", "[rádio] — Presente.", 2.0, 4], ["", "Ele lê todos os nomes. As vozes vêm de longe, uma de cada vez.", 3.0, 9], ["cha_5", "[rádio] — Aqui. Presente.", 2.8, 14],
			["", "Três vezes, só chiado.", 3.4, 18], ["cha_6", "[rádio] — Somos dezenove. Nunca desligamos o rádio.", 4.6, 19], ["", "DAVI — Falta um. Número vinte e três. Nino.", 7.5, 0], ["cha_nino1", "[rádio] — Presente.", 4.2, 20],
			["cha_nino2", "[rádio] — Ela apitou três vezes, lá longe. Eu corri para o outro lado, como ela mandou.", 8.4, 0], ["cha_nino3", "[rádio] — Vinte e dois anos esperando alguém terminar essa chamada.", 6.6, 0]]:
		if q[0] != "":
			_radio.stream = Kit.som(q[0])
			_radio.play()
		legenda.emit(q[1], q[2])
		for k in range(acesas, q[3]):
			var i := k if k < 19 else 22              # as tres do fim ficam apagadas; a ultima e a dele
			_lampadas[i].emission_enabled = true
			_lampadas[i].emission = Color(0.30, 1.0, 0.50) if i < 22 else Color(1.0, 0.75, 0.30)
			_lampadas[i].emission_energy_multiplier = 4.0 if i < 22 else 7.0
		acesas = maxi(acesas, q[3])
		await _esperar(q[2] + 0.4)
		if esta != _cena or not is_inside_tree():
			return
	Missoes.avancar(MISSAO, 7)
	Mochila.guardar()
	acertar()

func _sair() -> void:
	saida.progresso = 0.0
	if eventos.has("fim"):
		return
	if em_perigo():
		legenda.emit("Agora não.", 2.0)
		return
	if eventos.has("lendo") and passo() == 7:
		legenda.emit("Agora não.", 2.0)
		return
	eventos["fim"] = true
	terminou.emit()

# ---------- os dois ----------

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
	var lista: Array = RONDA_COZINHA if passo() in [4, 5] else RONDA_SALAS
	var longe_ := lista[0] as Vector2
	for q: Vector2 in lista:
		if _em(q).distance_to(davi.global_position) > _em(longe_).distance_to(davi.global_position):
			longe_ = q
	b._acao += 1
	b.ocupado = false
	b.set_meta("rota", _rota(b, _em(longe_)))
	b.set_meta("viu", 0.0)
	_mudar(b, FOGE)
	b.falar("rosnado", 0)

func _escutar(p: Vector3, alcance: float, isca: bool) -> void:
	if passo() >= 7 or not _pronto or p.x < AREA.position.x:
		return
	for b in bichos:
		var m: int = b.get_meta("modo", RONDA)
		if m == CACA and isca and alcance > 60 and b.distancia(davi.global_position) > 3.0:      # nem a caca resiste ao sino
			m = OUVIR
			b.set_meta("viu", 0.0)
		if m in [FOGE, PRESO, CACA] or b.distancia(p) > alcance * (1.0 if isca else 1.3) or not isca and alcance < 5.5:
			continue
		if m == OUVIR and b.get_meta("isca") and not isca:      # ja vai atras de outra coisa
			continue
		var r := _rota(b, p)
		if r.is_empty():
			continue
		if m != OUVIR:
			b.falar("assobio", -4)
		b.set_meta("rota", r)
		b.set_meta("isca", isca)
		_mudar(b, OUVIR)

func _ve(b: Vulto) -> bool:
	var p := davi.global_position
	if davi.morto or p.x < AREA.position.x:
		return false
	var d := b.distancia(p)
	var f := b.frente().dot(((p - b.global_position) * Vector3(1, 0, 1)).normalized())
	if d > (11.0 if davi.lanterna() else 4.6 if davi.mov.agachado else 9.0) or f < 0.3 and d > 1.3:
		return false
	var q := PhysicsRayQueryParameters3D.create(b.global_position + Vector3.UP * 1.25 + b.frente() * 0.3, p + Vector3.UP * (0.45 if davi.mov.agachado else 1.35), 1)
	q.exclude = [davi.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _bicho(b: Vulto, dt: float) -> void:
	var m: int = b.get_meta("modo")
	var t: float = b.get_meta("t") + dt
	b.set_meta("t", t)
	if m == PRESO:
		return
	var p := davi.global_position
	var ve := _ve(b)
	var ganho := 1.5 if davi.lanterna() else 0.75 if davi.mov.agachado else 1.1
	var viu := clampf(float(b.get_meta("viu")) + (dt * ganho * Nivel.sente() if ve else -dt * 0.4), 0.0, 1.0)
	if b.get_meta("isca", false) and m == OUVIR and (tocando > 0 or b.distancia(p) > 1.5):      # com o sino tocando, passam direto por ele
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
					b.set_meta("espera", _rng.randf_range(1.5, 4.0))
					if _rng.randf() < 0.3:
						b.agir("Alerta", "assobio", -8)
					else:
						var lista: Array = RONDA_COZINHA if passo() in [4, 5] else RONDA_SALAS
						b.set_meta("rota", _rota(b, _em(lista.pick_random())))
		OUVIR:
			if viu >= 0.75:
				_ataca(b)
			elif _seguir(b, 4.2 if b.get_meta("isca", false) else 2.6) and t > (6.0 if b.get_meta("isca", false) else 3.5):
				b.set_meta("isca", false)
				_mudar(b, RONDA)
		CACA:
			var perdeu: float = 0.0 if ve else float(b.get_meta("perdeu")) + dt
			b.set_meta("perdeu", perdeu)
			if davi.morto or p.x < AREA.position.x or t > 16.0 or perdeu > 3.2:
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
				b.parar()
				b.agir("Golpe", "rosnado", 4)
				if not Nivel.paz():
					davi.ferir(Nivel.dano(1), b.global_position, REGRA)
				_foge(b)
				return
			if ve and fmod(t, 0.35) < dt or (b.get_meta("rota") as Array).is_empty():
				b.set_meta("rota", _rota(b, p))
			_seguir(b, 4.3 * Nivel.rapidez())
		FOGE:
			if _seguir(b, 4.6) and t > 5.0:
				b.set_meta("viu", 0.0)
				_mudar(b, RONDA)

func _ataca(b: Vulto) -> void:
	_dizer("viram", "Ele viu você. Quebre a visão com um móvel, ou aponte a lanterna para a cara dele.", 4.5)
	b.falar("rosnado", 4)
	b.set_meta("perdeu", 0.0)
	b.set_meta("rota", [])
	_mudar(b, CACA)

func _do_sino(dt: float) -> void:
	if passo() >= 4 or passo() < 1:
		return
	if tocando > 0:
		tocando -= dt
		_campana.position.x = 17.75 + 0.012 * sin(_t * 90.0)
		if fmod(tocando, 1.5) < dt:
			Ruido.distrair(_em(SINO, 1.0), 80.0, "sino")
		return
	sino -= dt
	if sino <= 0:
		sino = DE_SINO
		tocando = 9.0
		_som_sino.stream = Kit.som("sino_escola")
		_som_sino.play()
		_dizer("sino", "O sino chama os dois para o fim do corredor. Ande enquanto ele toca.", 5.5)

func _do_relogio(dt: float) -> void:
	if toca_em >= 0:
		toca_em -= dt
		if toca_em < 0:
			_som_rel.stream = Kit.som("despertador")
			_som_rel.play()
			eventos["rel"] = 11.0
	if eventos.get("rel", 0.0) > 0:
		eventos["rel"] -= dt
		if passo() != 4:
			eventos["rel"] = 0.0
			return
		if not _som_rel.playing and eventos["rel"] > 2.0:
			_som_rel.play()
		if fmod(eventos["rel"], 1.5) < dt:
			Ruido.distrair(_em(Vector2(5.0 + 1.2 * _rng.randf(), 3.0), 1.0), 40.0, "relogio")
		if eventos["rel"] <= 0:
			_som_rel.stop()
		acertar()

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	var s := passo()
	if not _pronto:
		return
	if s < 7:
		for b in bichos:
			_bicho(b, dt)
	_do_sino(dt)
	_do_relogio(dt)
	if _t > 2.5 and s == 1:
		_dizer("chegou", "Dois Deinonychus moram aqui. Ande agachado e aproveite o sino.", 5.5)
	if s == 3 and COZINHA.has_point(Vector2(p.x, p.z)):
		_dizer("bancadas", "Agachado, você some atrás das bancadas.", 4.5)
	if _vem > 0:
		_vem -= dt
		if _vem <= 0:
			_dizer("relogio", "Tem um relógio de corda na prateleira. Deixe tocando aqui dentro e feche a porta com eles.", 6.5)
	if s in [5, 6]:                                   # o preso esmurra a porta
		_murro -= dt
		if _murro < 0:
			_murro = _rng.randf_range(2.5, 6.0)
			_som_porta.stream = Kit.som("batida_aco")
			_som_porta.play()
			_folha_fria.position.z = PORTA_FRIA.y + 0.15
			create_tween().tween_property(_folha_fria, "position:z", PORTA_FRIA.y + 0.12, 0.2)
	var perto := INF
	for b in bichos:
		if b.visible and b.get_meta("modo") != PRESO and p.x > AREA.position.x:
			perto = minf(perto, b.distancia(p))
	_bate -= dt
	if perto < 9 and _bate < 0 and not davi.morto and s < 7:
		_bate = lerpf(0.5, 1.2, perto / 9.0)
		_coracao.volume_db = lerpf(-6, -20, perto / 9.0)
		_coracao.play()

## A planta da escola.
func folha() -> Dictionary:
	return {"area": Rect2(-27, -16, 52, 34), "ruas": [Rect2(-23, -1.2, 41, 2.4), Rect2(-17.7, -9.7, 8.4, 7.9), Rect2(-8.7, -9.7, 8.4, 7.9), Rect2(0.3, -9.7, 8.4, 7.9), Rect2(9.3, -9.7, 8.4, 7.9), Rect2(-17.7, 1.8, 11.4, 9.9), Rect2(-5.7, 5.5, 14.4, 6.2), Rect2(-5.7, 1.8, 8.4, 4.2), Rect2(3.3, 1.8, 5.4, 3.1), Rect2(9.3, 1.8, 8.4, 9.9)],
		"marcas": [["SALA 3", Vector2(-13.5, -6)], ["BIBLIOTECA", Vector2(-4.5, -6)], ["ARTES", Vector2(4.5, -6)], ["SECRETARIA", Vector2(13.5, -6)], ["REFEITÓRIO", Vector2(-12, 7)], ["COZINHA", Vector2(-1, 8.4)], ["Câmara fria", Vector2(6, 3.4)], ["DESPENSA", Vector2(13.5, 7)]], "saidas": [["Rua da escola", Vector2(-22.6, 0)]]}
