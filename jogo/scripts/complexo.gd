class_name Complexo
extends Passagem
## Missao 18, Tres Cartoes. O subsolo da Genesis: um salao, tres alas em qualquer ordem e uma porta grande.
## Ela so escuta. Cada ala ensina um jeito de lidar com isso: cobrir o som, pisar leve e nao acordar.

## Todo o chao livre, em metros inteiros: [retangulo, altura do teto].
const SALAS := {
	"poco": [Rect2i(-4, 22, 8, 8), 3.6], "salao": [Rect2i(-10, 4, 20, 17), 5.2], "ante": [Rect2i(-3, -5, 6, 8), 3.2],
	"co1": [Rect2i(-19, 13, 8, 3), 3.0], "energia": [Rect2i(-34, 7, 14, 12), 4.6], "controle": [Rect2i(-34, -1, 9, 7), 3.2], "co2": [Rect2i(-24, 1, 12, 3), 3.0], "co3": [Rect2i(-15, 4, 3, 4), 3.0],
	"cl1": [Rect2i(11, 13, 6, 3), 3.0], "vozes": [Rect2i(18, 8, 14, 11), 3.8], "cabine": [Rect2i(20, 20, 9, 6), 3.0], "cl2": [Rect2i(6, 22, 13, 3), 3.0],
	"cn1": [Rect2i(5, -6, 3, 9), 3.0], "bercario": [Rect2i(3, -21, 20, 14), 4.2], "cn2": [Rect2i(18, -6, 3, 13), 3.0]}
const VAOS: Array[Rect2i] = [Rect2i(-1, 21, 2, 1), Rect2i(-2, 3, 4, 1), Rect2i(-11, 13, 1, 3), Rect2i(-20, 13, 1, 3), Rect2i(-31, 6, 3, 1), Rect2i(-25, 1, 1, 3), Rect2i(-12, 5, 2, 3),
	Rect2i(10, 13, 1, 3), Rect2i(17, 13, 1, 3), Rect2i(25, 19, 2, 1), Rect2i(19, 22, 1, 3), Rect2i(6, 21, 3, 1), Rect2i(5, 3, 3, 1), Rect2i(5, -7, 3, 1), Rect2i(18, -7, 3, 1), Rect2i(18, 7, 3, 1)]
const VERGA := 2.5                                    # altura das passagens
const CACOS := Rect2(20, 9, 11, 9)                    # vidro no chao da ala das vozes
const INICIO := Vector2(0, 27)
const COVIL := Vector3(-6, 0, 7)
const BERCO := Vector3(16.2, 0, -16.4)                # onde a outra dorme
const EXAUSTOR := Vector3(-33.6, 2.3, 17)
const ALTO_FALANTE := Vector3(-7.5, 3.4, 18)
const CORES := [Color(1.0, 0.62, 0.18), Color(0.30, 0.95, 0.60), Color(0.42, 0.62, 1.0)]
const ONDE := [Vector2(-26.2, 0), Vector2(22.5, 24), Vector2(12.4, -18.6)]
const TODOS := 7
const REGRA := "Ela não enxerga. Ela escuta."

var ela := Imitadora.new()
var outra := Imitadora.new()
var pontos_ronda: Array[Vector3] = [Vector3(-7, 0, 7), Vector3(7, 0, 6.5), Vector3(7.5, 0, 18), Vector3(-7, 0, 18.5), Vector3(0, 0, 10), Vector3(-15, 0, 14.5), Vector3(-23, 0, 16.5), Vector3(-29.5, 0, 8.5), Vector3(-19, 0, 2.5), Vector3(14, 0, 14.5), Vector3(20, 0, 14.5), Vector3(29, 0, 16), Vector3(12, 0, 23.5), Vector3(6.5, 0, 0)]
var cartoes := 0                                      # um bit por ala
var trava: Ponto                                      # energia
var fita: Ponto                                       # vozes
var bandeja: Ponto                                    # bercario
var leitor: Ponto                                     # a porta de baixo
var porta_grande: Ponto
var exaustor: Ponto
var mesa_som: Ponto
var _malha := Caminhos.new()
var _porta0: Node3D
var _folhas: Array[Node3D] = []
var _lampadas: Array[MeshInstance3D] = []
var _cartao: Array[Node3D] = []
var _tampa: Node3D
var _pas: Node3D
var _tensao: AudioStreamPlayer
var _rotor: AudioStreamPlayer3D
var _caixa: AudioStreamPlayer3D
var _grav: AudioStreamPlayer3D
var _motor: AudioStreamPlayer3D
var _barulhos := {}                                   # nome -> [segundos que faltam, lugar, som, ate o proximo]
var _piscas: Array[OmniLight3D] = []
var _caco := 0.0
var _falando := false

func altura(_x: float, _z: float) -> float:
	return 0.0

func piso(p: Vector3) -> Array:
	return ["Piso", 1.0] if not CACOS.has_point(Vector2(p.x, p.z)) else ["Entulho", 1.0]

func _solida(p: Vector3) -> bool:
	return _malha.solida(p)

func livre(p: Vector3) -> Vector3:
	return _malha.livre(p)

func livre_centro(p: Vector3) -> Vector3:
	return _malha.livre_centro(p)

func rota(de: Vector3, ate: Vector3) -> PackedVector3Array:
	return _malha.rota(de, ate)

func sala_de(p: Vector3) -> String:
	for n: String in SALAS:
		if Rect2(SALAS[n][0]).has_point(Vector2(p.x, p.z)):
			return n
	return ""

func _ready() -> void:
	numero = 18
	missao = "cartoes"
	meia = 40.0
	z_sul = 34.0
	z_norte = -24.0
	seguro = INICIO
	_rng.seed = 1818
	_ambiente()
	_montar_pecas()
	_predio()
	_grade_dela()
	_o_poco()
	_o_salao()
	_ala_energia()
	_ala_vozes()
	_ala_bercario()
	_a_porta_grande()
	_criar_davi(seguro, 0)
	davi._facho.light_volumetric_fog_energy = 0.6
	for q: Imitadora in [ela, outra]:
		add_child(q)
		q.iniciar("imitadora", altura, davi.cam)
		q.preparar(self)
		q.sentido = Nivel.sente()
		q.rapidez = Nivel.rapidez()
		q.disse.connect(func(s: String) -> void:
			if not _falando and q.distancia(davi.global_position) < 26:
				legenda.emit(s, 5.0))
	outra.profundo = true
	outra.ronda = [Vector3(7, 0, -10), Vector3(20, 0, -10), Vector3(12, 0, -12), Vector3(6.5, 0, -2), Vector3(19.5, 0, 0)]
	Kit.fonte(self, "ambiente_loop", -9).play()
	_tensao = Kit.fonte(self, "perseguicao_loop", -60)
	_tensao.play()
	Missoes.achar(missao)
	Missoes.seguida = missao
	repor()

# ---------- o predio ----------

func _ambiente() -> void:
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color(0.01, 0.015, 0.018)
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.34, 0.46, 0.50)
	_amb.ambient_light_energy = 0.80
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.tonemap_exposure = 1.3
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_density = 0.022
	_amb.volumetric_fog_albedo = Color(0.66, 0.76, 0.78)
	_amb.volumetric_fog_anisotropy = 0.4
	_amb.volumetric_fog_length = 32
	_amb.volumetric_fog_ambient_inject = 0.12
	_amb.ssao_enabled = true
	_amb.ssao_radius = 1.0
	_amb.ssao_intensity = 3.0
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.6
	_amb.adjustment_enabled = true
	_amb.adjustment_saturation = 0.92
	_amb.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = _amb
	add_child(we)

func _livre1(x: int, z: int) -> bool:
	for n: String in SALAS:
		if (SALAS[n][0] as Rect2i).has_point(Vector2i(x, z)):
			return true
	for r in VAOS:
		if r.has_point(Vector2i(x, z)):
			return true
	return false

## As paredes saem do chao livre: onde ele acaba, sobe uma parede, em trechos inteiros.
func _predio() -> void:
	var par := Sala.velho("azulejo", 1)
	var conc := Sala.velho("concreto")
	l._bloco(l, Vector3(0, -0.2, 4), Vector3(76, 0.4, 60), Sala.velho("concreto", 2))
	for n: String in SALAS:
		var r := Rect2(SALAS[n][0])
		l._bloco(l, Vector3(r.get_center().x, SALAS[n][1] + 0.2, r.get_center().y), Vector3(r.size.x + 0.6, 0.4, r.size.y + 0.6), conc)
	for i in VAOS.size():
		var r := Rect2(VAOS[i])
		var alto := 5.6 - VERGA
		if i != 1:
			l._bloco(l, Vector3(r.get_center().x, VERGA + alto / 2, r.get_center().y), Vector3(r.size.x, alto, r.size.y), conc)
		else:                                         # a grande e mais alta
			l._bloco(l, Vector3(0, 3.0 + 1.3, 3.5), Vector3(4, 2.6, 1), conc)
	const G := 0.3
	for z in range(-23, 32):                          # paredes que olham para norte e sul
		for lado: int in [-1, 1]:
			var de := 999
			for x in range(-36, 35):
				var tem := _livre1(x, z) and not _livre1(x, z + lado)
				if tem and de == 999:
					de = x
				elif not tem and de != 999:
					_trecho(de, x, z, lado, false, par, G)
					de = 999
	for x in range(-36, 35):
		for lado: int in [-1, 1]:
			var de := 999
			for z in range(-23, 32):
				var tem := _livre1(x, z) and not _livre1(x + lado, z)
				if tem and de == 999:
					de = z
				elif not tem and de != 999:
					_trecho(de, z, x, lado, true, par, G)
					de = 999

func _trecho(de: int, ate: int, fixo: int, lado: int, em_z: bool, mat: Material, g: float) -> void:
	var fora := fixo + lado
	var a := float(de)
	var b := float(ate)
	if not (_livre1(fora, de - 1) if em_z else _livre1(de - 1, fora)):      # fecha a quina, sem invadir a passagem
		a -= g
	if not (_livre1(fora, ate) if em_z else _livre1(ate, fora)):
		b += g
	var p := fixo + (1.0 + g / 2 if lado > 0 else -g / 2)
	if em_z:
		l._bloco(l, Vector3(p, 2.8, (a + b) / 2), Vector3(g, 5.6, b - a), mat)
	else:
		l._bloco(l, Vector3((a + b) / 2, 2.8, p), Vector3(b - a, 5.6, g), mat)

func _grade_dela() -> void:
	var g := _malha.grade
	const C := Caminhos.CELA
	g.region = Rect2i(int(-36 / C), int(-23 / C), int(70 / C), int(55 / C))
	g.cell_size = Vector2.ONE * C
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	var chao := {}
	for x in range(-37, 36):
		for z in range(-24, 33):
			chao[Vector2i(x, z)] = _livre1(x, z)
	for r: Rect2i in [VAOS[0], VAOS[1], SALAS.poco[0], SALAS.ante[0]]:      # aqui ela nunca entra
		for x in range(r.position.x, r.end.x):
			for z in range(r.position.y, r.end.y):
				chao[Vector2i(x, z)] = false
	const F := 0.5
	for x in range(g.region.position.x, g.region.end.x):
		for z in range(g.region.position.y, g.region.end.y):
			for q: Vector2 in [Vector2(-F, -F), Vector2(F, -F), Vector2(-F, F), Vector2(F, F)]:
				if not chao.get(Vector2i(floori(x * C + q.x), floori(z * C + q.y)), false):
					g.set_point_solid(Vector2i(x, z))
					break

func _ocupar(cx: float, cz: float, mx: float, mz: float) -> void:
	const C := Caminhos.CELA
	const F := 0.5
	for x in range(ceili((cx - mx - F) / C), floori((cx + mx + F) / C) + 1):
		for z in range(ceili((cz - mz - F) / C), floori((cz + mz + F) / C) + 1):
			if _malha.grade.is_in_bounds(x, z):
				_malha.grade.set_point_solid(Vector2i(x, z))

func _movel(nome: String, p: Vector3, tam: Vector3, giro := 0.0) -> Node3D:
	_parede(p + Vector3.UP * tam.y / 2, tam, giro)
	var c := absf(cos(giro))
	var s := absf(sin(giro))
	_ocupar(p.x, p.z, (tam.x * c + tam.z * s) / 2, (tam.x * s + tam.z * c) / 2)
	return l._modelo(l, nome, p, Vector3(0, giro, 0))

func _caixa_de(p: Vector3, tam: Vector3, mat: Material) -> void:
	l._bloco(l, p, tam, mat)
	_ocupar(p.x, p.z, tam.x / 2, tam.z / 2)

func _lampada(p: Vector3, cor: Color, e: float, alc: float, sombra := false, pisca := false) -> OmniLight3D:
	var n := l._luz(l, p, cor, e, alc, sombra)
	l._bola(l, p + Vector3.UP * 0.12, 0.07, l._cor(cor, 4.0))
	l._bloco(l, p + Vector3.UP * 0.22, Vector3(0.16, 0.08, 0.16), Sala.velho("escuro"), false)
	if pisca:
		n.set_meta("e", e)
		_piscas.append(n)
	return n

func _nome_de(t: String, p: Vector3, giro: float, cor := Color(0.86, 0.80, 0.62), tam := 0.0055) -> void:
	l._placa(l, tr(t), p, tam, cor, Vector3(0, giro, 0))

func _mancha(p: Vector2, r: float) -> void:
	for k in 5:
		var q := p + Vector2(_rng.randf_range(-r, r), _rng.randf_range(-r, r)) * 0.7
		l._roda(l, Vector3(q.x, 0.004 + k * 0.001, q.y), r * _rng.randf_range(0.3, 0.8), 0.006, l._cor(Color(0.10, 0.012, 0.010), 0.0, 0.25)).scale.z = _rng.randf_range(0.6, 1.3)

func _fazer_cartao(pai: Node3D, p: Vector3, k: int, giro := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = p
	n.rotation = giro
	pai.add_child(n)
	l._bloco(n, Vector3.ZERO, Vector3(0.14, 0.008, 0.09), l._cor(Color(0.80, 0.78, 0.70), 0.0, 0.4), false)
	l._bloco(n, Vector3(0, 0.006, -0.025), Vector3(0.14, 0.004, 0.025), l._cor(CORES[k], 1.6), false)
	return n

func _o_poco() -> void:
	l._modelo(l, "Elevador", Vector3(0, 0, 28.8), Vector3(0, PI, 0))
	for s: float in [-1.0, 1.0]:
		_parede(Vector3(s, 1.25, 28.9), Vector3(0.12, 2.5, 2.0))
	_lampada(Vector3(-2.6, 3.0, 24.5), Color(1.0, 0.72, 0.42), 1.5, 8.0, true)
	l._modelo(l, "Barril", Vector3(-3.4, 0, 23.0))
	_parede(Vector3(-3.4, 0.45, 23.0), Vector3(0.6, 0.9, 0.6))
	l._modelo(l, "Caixote", Vector3(3.3, 0, 23.2), Vector3(0, 0.3, 0))
	_parede(Vector3(3.3, 0.4, 23.2), Vector3(0.8, 0.8, 0.8), 0.3)
	Pegavel.criar(self, "pedra", Vector3(3.2, 0.82, 23.1), Vector3(0, 0.4, 0))
	Pegavel.criar(self, "pedra", Vector3(-2.4, 0.03, 25.6))
	Pegavel.criar(self, "pedra", Vector3(2.5, 0.03, 26.4))
	Pegavel.criar(self, "curativo", Vector3(3.4, 0.03, 27.4))
	_nome_de("GÊNESIS — NÍVEL −1", Vector3(0, 2.95, 22.02), 0.0)
	_porta0 = Node3D.new()
	_porta0.position = Vector3(0, 0, 21.5)
	l.add_child(_porta0)
	l._bloco(_porta0, Vector3(0, 1.25, 0), Vector3(2.0, 2.5, 0.22), Sala.velho("metal"))
	for s: float in [-1.0, 1.0]:
		for y: float in [0.5, 1.25, 2.0]:
			l._bloco(_porta0, Vector3(0, y, s * 0.13), Vector3(1.9, 0.10, 0.05), Sala.velho("escuro"), false)
	l._modelo(l, "Painel", Vector3(1.45, 0, 22.06))
	leitor = l._ponto(l, Vector3(1.45, 1.3, 22.2), "Passar o cartão de Lia", 0.0, 2.0)
	leitor.usado.connect(_abrir_a_primeira)

func _o_salao() -> void:
	var conc := Sala.velho("concreto")
	for x: float in [-5.0, 5.0]:
		for z: float in [9.0, 16.0]:
			_caixa_de(Vector3(x, 2.6, z), Vector3(0.9, 5.2, 0.9), conc)
	_caixa_de(Vector3(0, 0.5, 13.0), Vector3(4.4, 1.0, 1.1), Sala.velho("madeira"))      # a recepcao
	l._bloco(l, Vector3(0, 1.03, 13.0), Vector3(4.6, 0.07, 1.3), Sala.velho("escuro"), false)
	l._cadeira(l, Vector3(0.6, 0, 11.7), 0.4, 1.0)
	_movel("Armario", Vector3(-9.6, 0, 10.0), Vector3(0.9, 2.0, 0.5), PI / 2)
	_movel("Barril", Vector3(9.4, 0, 9.2), Vector3(0.6, 0.92, 0.6))
	_movel("Caixote", Vector3(9.3, 0, 18.6), Vector3(0.8, 0.8, 0.8), 0.2)
	for x in 5:
		l._modelo(l, "Canos", Vector3(-8 + x * 4, 4.7, 4.4), Vector3(0, PI / 2, 0))
	_lampada(Vector3(-9.6, 3.0, 12.0), Color(1, 0.16, 0.08), 1.7, 8.0, true)
	_lampada(Vector3(9.6, 3.0, 12.0), Color(1, 0.16, 0.08), 1.7, 8.0, false, true)
	l._luz(l, Vector3(0, 4.4, 12.5), Color(0.50, 0.75, 0.80), 1.1, 12.0, true)
	_nome_de("ENERGIA", Vector3(-9.98, 2.85, 14.5), PI / 2, CORES[0])
	_nome_de("VOZES", Vector3(9.98, 2.85, 14.5), -PI / 2, CORES[1])
	_nome_de("BERÇÁRIO", Vector3(6.5, 2.85, 4.02), 0.0, CORES[2])
	_mancha(Vector2(2.6, 8.6), 0.9)
	for k in 7:                                       # alguem foi arrastado para o bercario
		l._bloco(l, Vector3(3.0 + k * 0.5, 0.006, 8.0 - k * 0.6), Vector3(0.16, 0.006, 0.85), l._cor(Color(0.10, 0.012, 0.010), 0, 0.3), false, Vector3(0, -0.7 + 0.1 * sin(k * 2.0), 0))
	l._bloco(l, ALTO_FALANTE, Vector3(0.5, 0.6, 0.4), Sala.velho("escuro"), false)
	_caixa = Kit.fonte3d(self, 45, 4)
	_caixa.position = ALTO_FALANTE
	for q: Vector2 in [Vector2(-3.2, 19.2), Vector2(8.6, 11.0), Vector2(-8.6, 5.2)]:
		Pegavel.criar(self, "pedra", Vector3(q.x, 0.03, q.y))

func _ala_energia() -> void:
	var met := Sala.velho("metal")
	var esc := Sala.velho("escuro")
	_movel("Gerador", Vector3(-25.0, 0, 17.6), Vector3(2.0, 2.0, 1.1), PI)
	_movel("Gerador", Vector3(-28.4, 0, 17.6), Vector3(2.0, 2.0, 1.1), PI)
	_caixa_de(Vector3(-26.5, 1.1, 12.2), Vector3(4.6, 2.2, 1.4), met)      # o quadro, no meio da ala
	for k in 6:
		l._bloco(l, Vector3(-28.4 + k * 0.76, 1.35, 12.93), Vector3(0.60, 1.3, 0.05), esc, false)
		l._bola(l, Vector3(-28.4 + k * 0.76, 1.85, 12.97), 0.035, l._cor(Color(0.3, 1, 0.4) if k in [1, 4] else Color(0.35, 0.04, 0.03), 3.0 if k in [1, 4] else 0.2))
	# o cabo novo, amarelo, que sobe para a vila
	var cabo := l._cor(Color(0.85, 0.62, 0.08), 0.0, 0.5)
	l._bloco(l, Vector3(-29.0, 2.28, 9.6), Vector3(0.09, 0.09, 5.2), cabo, false)
	l._bloco(l, Vector3(-29.0, 3.4, 7.1), Vector3(0.09, 2.3, 0.09), cabo, false)
	_lampada(Vector3(-26.5, 3.3, 14.6), Color(1.0, 0.66, 0.30), 2.6, 12.0, true, true)
	_lampada(Vector3(-22, 3.2, 8.4), Color(1.0, 0.58, 0.26), 1.5, 8.0)
	# o exaustor, no canto mais longe da sala de controle
	var aro := l._roda(l, EXAUSTOR + Vector3(-0.3, 0, 0), 1.15, 0.25, esc)
	aro.rotation.z = PI / 2
	_pas = Node3D.new()
	_pas.position = EXAUSTOR
	l.add_child(_pas)
	for k in 5:
		l._bloco(_pas, Vector3(0, cos(TAU * k / 5) * 0.52, sin(TAU * k / 5) * 0.52), Vector3(0.05, 0.95, 0.30), met, false, Vector3(TAU * k / 5, 0.0, 0.0))
	_rotor = Kit.fonte3d(self, 55, 2)
	_rotor.position = EXAUSTOR
	l._bloco(l, Vector3(-33.85, 1.3, 9.2), Vector3(0.3, 0.7, 0.5), Sala.velho("amarelo"), false)
	l._bola(l, Vector3(-33.65, 1.5, 9.2), 0.05, l._cor(Color(1, 0.6, 0.2), 4.0))
	exaustor = l._ponto(l, Vector3(-33.5, 1.3, 9.2), "Ligar o exaustor", 0.0, 2.0)
	exaustor.usado.connect(_ligar_exaustor)
	_nome_de("CONTROLE", Vector3(-29.5, 2.75, 7.02), 0.0, CORES[0])
	# a sala de controle e o armario travado
	_movel("Mesa", Vector3(-31.6, 0, 0.0), Vector3(1.8, 0.95, 0.8), PI)
	_movel("Armario", Vector3(-33.6, 0, 3.6), Vector3(0.9, 2.0, 0.5), PI / 2)
	_caixa_de(Vector3(-26.2, 1.0, -0.65), Vector3(1.0, 2.0, 0.6), met)
	_tampa = Node3D.new()
	_tampa.position = Vector3(-26.66, 1.25, -0.33)
	l.add_child(_tampa)
	l._bloco(_tampa, Vector3(0.46, 0, 0), Vector3(0.90, 0.95, 0.05), Sala.velho("amarelo"), false)
	l._roda(_tampa, Vector3(0.72, 0, 0.06), 0.13, 0.04, esc).rotation.x = PI / 2
	_cartao.append(_fazer_cartao(l, Vector3(-26.2, 1.2, -0.33), 0, Vector3(PI / 2, 0, 0)))
	_lampada(Vector3(-29, 2.7, 2.6), Color(1.0, 0.66, 0.30), 1.2, 7.0)
	trava = l._ponto(l, Vector3(-26.0, 1.2, -0.2), "Girar a trava do armário", 5.0, 2.0)
	trava.girou.connect(func() -> void:
		davi._tocar(Kit.som("manivela"), -2, 0.72)
		Ruido.emitir(davi.global_position, 14))
	trava.usado.connect(_pegar.bind(0))

func _ala_vozes() -> void:
	var esc := Sala.velho("escuro")
	var vid := l._cor(Color(0.34, 0.44, 0.46), 0.03, 0.05)
	for k in 210:
		var p := Vector2(_rng.randf_range(CACOS.position.x, CACOS.end.x), _rng.randf_range(CACOS.position.y, CACOS.end.y))
		l._bloco(l, Vector3(p.x, 0.02, p.y), Vector3(_rng.randf_range(0.04, 0.16), 0.008, _rng.randf_range(0.03, 0.12)), vid, false, Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:                                       # cabines de teste, com o vidro quebrado para fora
		var x := 21.6 + k * 4.0
		for s: float in [-1.4, 1.4]:
			_caixa_de(Vector3(x + s, 1.3, 9.2), Vector3(0.16, 2.6, 2.4), Sala.velho("concreto"))
		l._bloco(l, Vector3(x, 0.4, 10.35), Vector3(2.7, 0.8, 0.12), Sala.velho("concreto"))
		_ocupar(x, 9.4, 1.4, 1.0)
		for q in 6:
			l._bloco(l, Vector3(x - 1.1 + q * 0.44, 0.9 + 0.12 * sin(q * 3.0 + k), 10.35), Vector3(0.26, 0.4, 0.02), vid, false, Vector3(0, 0, 0.6 * sin(q * 5.0)))
		l._placa(l, "0%d" % (k + 1), Vector3(x, 2.2, 10.45), 0.004, CORES[1])
		l._bloco(l, Vector3(x, 2.3, 8.3), Vector3(0.6, 0.45, 0.3), esc, false)
	_mancha(Vector2(25.6, 11.4), 0.7)
	_lampada(Vector3(25, 3.2, 14), Color(0.45, 0.95, 0.70), 1.6, 9.0, true, true)
	_lampada(Vector3(31.4, 2.8, 17.5), Color(1, 0.16, 0.08), 1.0, 6.0)
	# a mesa de som fala com o salao
	_movel("Bancada", Vector3(18.6, 0, 11.0), Vector3(2.0, 1.0, 0.8), PI / 2)
	for k in 5:
		l._bola(l, Vector3(18.85, 1.12, 10.4 + k * 0.28), 0.03, l._cor(CORES[1] if k == 2 else Color(0.2, 0.2, 0.2), 3.0 if k == 2 else 0.0))
	mesa_som = l._ponto(l, Vector3(18.95, 1.1, 11.0), "Tocar a fita no salão", 0.0, 1.9)
	mesa_som.usado.connect(_tocar_no_salao)
	# a cabine de gravacao
	_movel("Mesa", Vector3(22.5, 0, 25.2), Vector3(1.8, 0.95, 0.8), PI)
	l._modelo(l, "Gravador", Vector3(22.1, 0.95, 25.1), Vector3(0, PI, 0))
	_movel("Armario", Vector3(28.4, 0, 24.6), Vector3(0.9, 2.0, 0.5), -PI / 2)
	_movel("Armario", Vector3(28.4, 0, 23.4), Vector3(0.9, 2.0, 0.5), -PI / 2)
	for k in 24:                                      # espuma na parede
		l._bloco(l, Vector3(20.8 + (k % 8) * 1.05, 0.9 + (k / 8) * 0.7, 25.94), Vector3(0.9, 0.6, 0.10), l._cor(Color(0.10, 0.10, 0.11) if (k + k / 8) % 2 else Color(0.15, 0.14, 0.13), 0, 1.0), false)
	_cartao.append(_fazer_cartao(l, Vector3(22.8, 0.97, 24.9), 1, Vector3(0, 0.3, 0)))
	_grav = Kit.fonte3d(self, 40, 3)
	_grav.position = Vector3(22.1, 1.1, 25.1)
	_lampada(Vector3(23.5, 2.6, 23.0), Color(0.45, 0.95, 0.70), 1.1, 6.5)
	fita = l._ponto(l, Vector3(22.6, 1.0, 24.8), "Pegar o cartão", 0.0, 2.0)
	fita.usado.connect(_pegar.bind(1))

func _ala_bercario() -> void:
	var met := Sala.velho("metal")
	var vid := l._cor(Color(0.35, 0.55, 0.75, 0.20), 0.0, 0.05)
	vid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vid.cull_mode = BaseMaterial3D.CULL_DISABLED
	var nomes := ["POSTO 3", "SALÃO", "ELA DORME AQUI", "ABERTO POR DENTRO"]
	for k in 4:                                       # quatro bercos de vidro
		var x := 5.6 + k * 4.9
		_caixa_de(Vector3(x, 0.35, -19.6), Vector3(2.0, 0.7, 1.8), met)
		l._roda(l, Vector3(x, 3.55, -19.6), 0.85, 1.1, met)
		if k == 2:
			l._roda(l, Vector3(x, 1.85, -19.6), 0.74, 2.3, vid)
		else:
			for q in 9:                               # o que sobrou do vidro
				var a := TAU * q / 9
				l._bloco(l, Vector3(x + cos(a) * 0.72, 0.85 + 0.2 * sin(q * 4.0 + k), -19.6 + sin(a) * 0.72), Vector3(0.42, 0.5, 0.02), vid, false, Vector3(0, -a + PI / 2, 0.3 * sin(q * 7.0)))
		l._luz(l, Vector3(x, 2.7, -18.9), Color(0.42, 0.62, 1.0), 1.7 if k != 3 else 0.35, 6.5)
		_nome_de("G-0-%d" % (k + 1), Vector3(x, 0.52, -18.68), 0.0, CORES[2], 0.0034)
		_nome_de(nomes[k], Vector3(x, 0.26, -18.68), 0.0, Color(0.78, 0.76, 0.70), 0.0020)
	l._modelo(l, "Ninho", Vector3(BERCO.x, 0.04, BERCO.z), Vector3(0, 0.7, 0))
	l._modelo(l, "Casulo", Vector3(22.6, 0, -13.0), Vector3(0, -PI / 2, 0))
	_mancha(Vector2(12.8, -15.0), 1.0)
	_mancha(Vector2(7.2, -9.6), 0.6)
	_movel("Bancada", Vector3(12.6, 0, -19.2), Vector3(1.4, 1.0, 0.8), 0.0)
	_movel("Bancada", Vector3(7.0, 0, -14.0), Vector3(2.4, 1.0, 0.9), 0.2)
	_movel("Barril", Vector3(22.4, 0, -8.0), Vector3(0.6, 0.92, 0.6))
	_cartao.append(_fazer_cartao(l, Vector3(12.4, 1.03, -18.95), 2, Vector3(0, -0.2, 0)))
	_lampada(Vector3(6.5, 2.7, -2.0), Color(1, 0.16, 0.08), 1.1, 6.0)
	_lampada(Vector3(19.5, 2.7, 0.0), Color(1, 0.16, 0.08), 1.1, 6.0, false, true)
	_volume_nevoa(Vector3(20, 2.0, 14), Vector3(13, 0.6, -14), 0.25, 0.9, 0.0, Color(0.55, 0.70, 0.95))
	bandeja = l._ponto(l, Vector3(12.4, 1.05, -18.8), "Pegar o cartão", 0.0, 2.0)
	bandeja.usado.connect(_pegar.bind(2))
	Pegavel.criar(self, "sinalizador", Vector3(21.6, 0.03, -10.4))

func _a_porta_grande() -> void:
	var met := Sala.velho("metal")
	for s: float in [-1.0, 1.0]:
		var f := Node3D.new()
		f.position = Vector3(s, 0, 3.5)
		l.add_child(f)
		l._bloco(f, Vector3(0, 1.5, 0), Vector3(2.0, 3.0, 0.34), met)
		for y: float in [0.6, 1.5, 2.4]:
			l._bloco(f, Vector3(0, y, 0.19), Vector3(1.9, 0.16, 0.06), Sala.velho("escuro"), false)
		l._bloco(f, Vector3(-s * 0.9, 1.5, 0.19), Vector3(0.14, 2.9, 0.07), Sala.velho("amarelo"), false)
		_folhas.append(f)
	_nome_de("NÚCLEO", Vector3(0, 3.95, 4.02), 0.0, Color(0.90, 0.30, 0.20), 0.009)
	for k in 3:                                       # uma luz por cartao
		var b := l._bola(l, Vector3(-0.5 + k * 0.5, 3.35, 4.06), 0.09, l._cor(Color(0.05, 0.05, 0.05)))
		_lampadas.append(b)
	l._modelo(l, "Painel", Vector3(2.6, 0, 4.05))
	porta_grande = l._ponto(l, Vector3(2.6, 1.3, 4.3), "Passar os três cartões", 0.0, 2.0)
	porta_grande.usado.connect(_abrir_a_grande)
	_motor = Kit.fonte3d(self, 55, 3)
	_motor.position = Vector3(0, 2, 3.5)
	_lampada(Vector3(0, 2.8, -4.0), Color(1, 0.16, 0.08), 0.9, 6.0)
	_nome_de("NÍVEL −2", Vector3(0, 1.9, -4.98), 0.0, Color(0.90, 0.30, 0.20), 0.008)

# ---------- estado ----------

func guardar() -> void:
	super()
	if Missoes.partida.get("cena", -1) == numero:
		var p: Dictionary = Missoes.partida.duplicate()
		p["cartoes"] = cartoes
		Missoes.guardar_partida(p)

func continuar(e: Dictionary) -> void:
	cartoes = e.get("cartoes", 0)
	super(e)

func repor() -> void:
	super()
	if Missoes.passo[missao] == 3:                    # morreu enquanto ela abria: ja esta aberta
		Missoes.avancar(missao, 3)
	var s: int = Missoes.passo[missao]
	_falando = false
	_barulhos.clear()
	for q: AudioStreamPlayer3D in [_rotor, _caixa, _grav, _motor]:
		q.stop()
	eventos.erase("saida")
	trava.progresso = 0.0
	if s >= 2:
		cartoes = TODOS
	elif s == 0:
		cartoes = 0
	_porta0.position.y = 2.55 if s > 0 else 0.0
	for k in 2:
		_folhas[k].position.x = (1.0 if k else -1.0) * (3.02 if s >= 4 else 1.0)
	_tampa.rotation.y = -1.9 if cartoes & 1 else 0.0
	ela.recolher(COVIL)
	outra.recolher(BERCO)
	outra.rotation.y = 2.4
	outra.get_child(0).position.y = -0.62
	_acertar()

func _acertar() -> void:
	var s: int = Missoes.passo[missao]
	leitor.ativo = s == 0 and not _falando
	trava.ativo = s == 1 and cartoes & 1 == 0
	fita.ativo = s == 1 and cartoes & 2 == 0
	bandeja.ativo = s == 1 and cartoes & 4 == 0
	porta_grande.ativo = s == 1 or s == 2
	exaustor.ativo = not _barulhos.has("exaustor")
	mesa_som.ativo = not _barulhos.has("salao")
	for k in 3:
		var tem := cartoes & (1 << k) != 0
		_cartao[k].visible = not tem
		_lampadas[k].material_override = l._cor(CORES[k], 4.0) if tem else l._cor(Color(0.05, 0.05, 0.05))

func alvo(id: String) -> Vector2:
	if id != missao or Missoes.feita(id):
		return Vector2.INF
	match Missoes.passo[id]:
		0: return Vector2(1.45, 22.2)
		1:                                            # o cartao que falta mais perto dele
			var p := Vector2(davi.global_position.x, davi.global_position.z)
			var m := Vector2.INF
			for k in 3:
				if cartoes & (1 << k) == 0 and (m == Vector2.INF or p.distance_to(ONDE[k]) < p.distance_to(m)):
					m = ONDE[k]
			return m
		2: return Vector2(2.6, 4.3)
		3: return Vector2.INF
	return Vector2(0, 1)

func em_perigo() -> bool:
	return ela.estado == Imitadora.CACA or outra.estado == Imitadora.CACA

## Falas em sequencia: [som, texto, segundos]. Falso se algo interrompeu.
func _conversa(falas: Array) -> bool:
	var esta := _cena
	_falando = true
	for f: Array in falas:
		if f[0] != "":
			davi._tocar(Kit.som(f[0]), -2, 1)
		legenda.emit(f[1], f[2])
		await _esperar(f[2] + 0.3)
		if esta != _cena or not is_inside_tree():
			return false
	_falando = false
	return true

## Um som que dura: chama ela para la e cobre os passos dele.
func _fazer_barulho(nome: String, s: float, onde: Vector3, som: String) -> void:
	_barulhos[nome] = [s, onde, som, 0.0]
	_acertar()

# ---------- acoes ----------

func _abrir_a_primeira() -> void:
	if _falando:
		return
	_falando = true
	_acertar()
	davi._tocar(Kit.som("clique"), -4, 1.0)
	if not await _conversa([
		["porta_diga", "[porta] — Cartão aceito. Diga o nome de quem entra.", 4.2],
		["davi_nome", "DAVI — Davi Moura.", 2.2],
		["porta_registro", "[porta] — Davi Moura. Voz registrada.", 3.4]]):
		return
	Missoes.avancar(missao, 0)
	_porta_som(_porta0.position)
	create_tween().tween_property(_porta0, "position:y", 2.55, 2.0).set_trans(Tween.TRANS_SINE)
	ela.recolher(COVIL)
	guardar()
	_acertar()
	legenda.emit("Ela não enxerga: pode usar a lanterna. Ande agachado.", 5.0)

func _porta_som(p: Vector3) -> void:
	var s := Kit.fonte3d(self, 40, 2)
	s.position = p + Vector3.UP
	s.stream = Kit.som("porta")
	s.play()
	s.finished.connect(s.queue_free)

func _ligar_exaustor() -> void:
	davi._tocar(Kit.som("clique"), -4, 0.7)
	_rotor.stream = Kit.som("gerador_loop")
	_rotor.play()
	_fazer_barulho("exaustor", 28.0, Vector3(-32.6, 0, 17), "gerador")
	_dizer("exaustor", "Ela vem para o motor. Saia daqui: ele cobre o som da trava.", 5.0)

func _tocar_no_salao() -> void:
	davi._tocar(Kit.som("clique"), -4, 1.1)
	_caixa.stream = Kit.som("lia_vem")
	_caixa.play()
	_fazer_barulho("salao", 16.0, Vector3(-6.5, 0, 17), "fita")
	_dizer("salao", "A voz de Lia toca no salão. Ela vai para lá.", 4.5)

func _pegar(k: int) -> void:
	if cartoes & (1 << k) != 0:
		return
	cartoes |= 1 << k
	davi._tocar(Kit.som("item"), -8, 1)
	if k == 0:
		create_tween().tween_property(_tampa, "rotation:y", -1.9, 0.6)
	if cartoes == TODOS:
		Missoes.avancar(missao, 1)
	_acertar()
	guardar()                                         # o cartao fica com ele; o ponto seguro continua sendo o elevador
	var falas: Array = [
		[["", "[etiqueta no cabo] — ENFERMARIA DA VILA. Ligado por Tomé.", 4.4], ["", "DAVI — Ele religou a luz e não sabia quem dormia aqui.", 4.0]],
		[["teste31", "[fita] — Teste 31. Ela repetiu a ordem.\nOs cinco animais deitaram. O cliente quer doze.", 8.5]],
		[["", "DAVI — Quatro berços. A do Posto 3 não era a única.", 4.2], ["", "DAVI — E o quarto foi aberto por dentro.", 3.6]]][k]
	if k == 1:                                        # a fita comeca sozinha
		_grav.stream = Kit.som("teste31")
		_grav.play()
		_fazer_barulho("cabine", 9.0, Vector3(22.5, 0, 23.8), "fita")
		falas[0][0] = ""
		_dizer("fita", "A fita ligou sozinha. Saia daí!", 1.6)
		var esta := _cena
		await _esperar(1.7 if Nivel.dicas() else 0.1)
		if esta != _cena or not is_inside_tree():
			return
	if await _conversa(falas) and cartoes == TODOS and Missoes.passo[missao] == 2:
		legenda.emit("São os três. Volte à porta grande, no salão.", 4.5)

func _abrir_a_grande() -> void:
	if cartoes != TODOS:
		davi._tocar(Kit.som("clique"), -6, 0.6)
		legenda.emit("A porta pede três cartões: energia, vozes e berçário.", 4.0)
		return
	if not Missoes.avancar(missao, 2):
		return
	_acertar()
	guardar()
	davi._tocar(Kit.som("clique"), -2, 1.2)
	_motor.stream = Kit.som("central_loop")
	_motor.volume_db = 4
	_motor.play()
	_porta_som(Vector3(0, 0, 3.5))
	_fazer_barulho("porta", 11.0, Vector3(0, 0, 5.0), "gerador")
	legenda.emit("A porta range, e ela vem para o som. Afaste-se!", 4.5)
	for k in 2:
		create_tween().tween_property(_folhas[k], "position:x", 3.02 if k else -3.02, 11.0)
	var esta := _cena
	await _esperar(11.0)
	if esta != _cena or not is_inside_tree():
		return
	_motor.stop()
	Missoes.avancar(missao, 3)
	_acertar()
	guardar()
	legenda.emit("A porta parou. Espere ela sair de perto e passe agachado.", 5.0)

func _passou() -> void:
	eventos["saida"] = true
	var esta := _cena
	for q: Imitadora in [ela, outra]:
		q.recolher(COVIL if q == ela else BERCO)
		q.profundo = true
	_porta_som(Vector3(0, 0, 3.5))
	for k in 2:
		create_tween().tween_property(_folhas[k], "position:x", 1.0 if k else -1.0, 1.2)
	await _esperar(2.5)
	if esta != _cena or not is_inside_tree():
		return
	if not await _conversa([
		["", "DAVI — Fechou. Daqui, só para baixo.", 3.4],
		["davi_imitado", "— Davi Moura.", 3.6],
		["", "DAVI — Eu não falei nada.", 3.2],
		["davi_imitado", "— Davi Moura.", 3.6]]):
		return
	Missoes.avancar(missao, 4)
	eventos["fim"] = true
	terminou.emit()

# ---------- a cada quadro ----------

func _physics_process(dt: float) -> void:
	_t += dt
	for n: String in _barulhos.keys():
		var b: Array = _barulhos[n]
		b[0] -= dt
		b[3] -= dt
		if b[3] < 0:
			b[3] = 2.0
			Ruido.distrair(b[1], 48.0, b[2])
		if b[0] <= 0:
			_barulhos.erase(n)
			if n == "exaustor":
				_rotor.stop()
			elif n == "salao":
				_caixa.stop()
			_acertar()
		elif n == "exaustor":
			_pas.rotation.x += dt * 14.0
		elif n == "salao" and not _caixa.playing:
			_caixa.play()
	for i in _piscas.size():
		var falha := fmod(_t + i * 1.7, 4.3 + i) < 0.4 and sin(_t * 55.0) > 0
		_piscas[i].light_energy = _piscas[i].get_meta("e") * (0.25 if falha else 0.95 + 0.05 * sin(_t * 40.0 + i))
	var p := davi.global_position
	if CACOS.has_point(Vector2(p.x, p.z)):
		_caco -= dt * davi.mov.velocidade()
		if _caco < 0 and davi.mov.velocidade() > 0.4:
			_caco = 0.9
			davi._tocar(Kit.som("vidro"), -20 if davi.mov.agachado else -4, _rng.randf_range(0.85, 1.2))
			if not davi.mov.agachado:
				Ruido.emitir(p, 14.0)
	var onde := sala_de(p)
	var s: int = Missoes.passo[missao]
	if s == 1 and not _falando:
		if onde == "energia" and cartoes & 1 == 0:
			_dizer("d_energia", "O cartão está num armário travado, e a trava range.\nO exaustor, na parede do fundo, faz mais barulho.", 6.5)
		elif onde == "vozes" and cartoes & 2 == 0:
			_dizer("d_vozes", "Vidro no chão: só agachado. A mesa de som fala com o salão.", 5.5)
		elif onde == "bercario" and cartoes & 4 == 0:
			_dizer("d_bercario", "Tem outra, e ela dorme. Agachado, sem correr nem girar a manivela.", 5.5)
	if s == 4 and not eventos.has("saida") and not davi.morto and p.z < 1.2:
		_passou()
	var perto := minf(ela.distancia(p), outra.distancia(p) if outra.acordada() else 99.0)
	var quer := 0.0 if davi.morto or eventos.has("saida") else 0.7 if em_perigo() else 0.22 * clampf(1.0 - (perto - 1.5) / 8.0, 0, 1)
	_tensao.volume_db = linear_to_db(maxf(0.001, lerpf(db_to_linear(_tensao.volume_db), quer, 1.0 - exp(-2.5 * dt))))
