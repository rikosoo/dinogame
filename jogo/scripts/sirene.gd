class_name Sirene
extends Bairro
## Missao 11, A Sirene. Tres alto-falantes chamam para a cidade tudo o que caca. Enquanto tocam, ninguem escuta
## passos, e o T. rex vai de um para o outro; cada cabo cortado muda por onde ele anda. Quando o ultimo se cala,
## tudo escuta. A saida e a galeria de agua da chuva, no patio do quartel dos bombeiros.

const COMECO := Vector2(0, 62)
const POSTE_O := Vector2(-26.2, 12.4)
const POSTE_L := Vector2(26.2, -4.4)
const TORRE := Vector2(7, -56)
const QUARTEL := Rect2(-12, -69, 24, 16)
const PATIO := Rect2(-12, -93, 24, 24)
const PORTA := Vector2(-1, -53)
const FUNDOS := Vector2(-8, -69)
const CAIXA := Vector2(8.6, -68.4)
const BUEIRO := Vector2(6.5, -88)
const REGRA := "Enquanto a sirene toca, ninguém escuta seus passos.\nVá até um poste quando o T. rex estiver em outro."
const REGRA_FIM := "Sem a sirene, tudo escuta de novo.\nAnde agachado no mato. A luz afasta os Deinonychus."
const FOCOS := [[[-32, 20], [-32, -4], [-22, 4]], [[32, 12], [32, -14], [22, 4]], [[-8, -46], [12, -46]]]
const EM_VOLTA := [[-32, -46], [-32, -14], [-32, -46], [32, -46], [32, -14], [32, -46]]      # so a torre toca: ele a cerca, e some nas esquinas
const BECOS: Array[Rect2] = [Rect2(-1.6, 10, 3.2, 34), Rect2(-15.6, -40, 3.2, 38), Rect2(12.4, -40, 3.2, 38)]
const FUNDO := 4.2
const JANELA := [Vector3(-7, 0, -53), Vector3(0, 0, -1), 3.6]

var dono: Dono
var raptores: Array[Cacador] = []
var cabos: Array[Ponto] = []                      # oeste, leste
var porta: Ponto
var caixa: Ponto
var bueiro: Ponto
var travessa: Ponto                              # para a secundaria Antes do Silencio
var cortados := [false, false]
var foco := 1
var _troca := 30.0
var _sons: Array[AudioStreamPlayer3D] = []
var _giros: Array[Node3D] = []
var _folha: Node3D
var _tranca: StaticBody3D
var _tampa: Node3D
var _camera: Node3D
var _capim_alto: Array[Vector2] = []
var _coracao: AudioStreamPlayer
var _bate := 0.0
var _rede := AStar2D.new()                       # esquinas; as dos becos so servem aos pequenos
var _rede_larga := AStar2D.new()

func piso(p: Vector3) -> Array:
	return ["Capim", 1.0] if PATIO.has_point(Vector2(p.x, p.z)) else ["Concreto", 1.0]

func dentro(p: Vector3) -> bool:
	return QUARTEL.has_point(Vector2(p.x, p.z))

func _vao(p: Vector3) -> Array:
	return JANELA if dentro(p) and absf(p.x - JANELA[0].x) < 3.5 and -53.0 - p.z < FUNDO else []

func abrigado(p: Vector3) -> bool:
	return PATIO.has_point(Vector2(p.x, p.z)) or dentro(p) and (davi.mov.agachado or _vao(p).is_empty())

func tocando() -> bool:
	return Missoes.passo[missao] < 4

func _ready() -> void:
	numero = 11
	missao = "sirene"
	meia = 80.0
	z_sul = 90.0
	z_norte = -120.0
	seguro = COMECO
	ruas = [Rect2(-39, 43, 78, 14), Rect2(-39, -3, 78, 14), Rect2(-39, -53, 78, 14), Rect2(-39, -53, 14, 110), Rect2(25, -53, 14, 110)]
	_rng.seed = 211
	_entardecer(1.0)
	_asfalto(4.0, Vector4(500, 500, 510, 510))
	_fechar(4.0)
	_montar_pecas()
	_tecer()
	_quarteiroes()
	_o_quartel()
	_o_patio()
	_na_rua()
	_poste_da_sirene(POSTE_O, 0)
	_poste_da_sirene(POSTE_L, 1)
	_a_torre()
	travessa = l.tabuleta(COMECO + Vector2(-4.4, -2.0), 0.7)
	travessa.usado.connect(func() -> void:
		if not eventos.has("saida") and not davi.morto:
			eventos["travessa"] = true
			terminou.emit())
	_criar_davi(seguro, 0)
	Rugidos.criar(self, davi, ["urro", "bramido"], 60, 120)
	dono = _novo("trex", _em(Vector2(32, 12)), 1.0, Dono.new())
	dono.desviar = _na_rua_larga
	dono.rodear = _caminho.bind(_rede_larga, false)
	dono.abrigado = abrigado
	dono.vao = _vao
	dono.coberto = _escondido
	dono.longe_de = [[COMECO, 9.0]]
	dono.preparar(davi)
	dono.usar_regra(REGRA)
	dono.dados.ronda = 4.0
	dono.recolher()
	dono.avisou.connect(func(_e: String) -> void: davi.cam.tremor = maxf(davi.cam.tremor, 0.9))
	predadores.append(dono)
	for i in 3:
		var r: Cacador = _novo("deinonychus", _em(Vector2(0, -46)), 1.0, Cacador.new())
		r.desviar = _onde_passa
		r.rodear = _caminho.bind(_rede, true)
		r.coberto = _escondido
		r.longe_de = [[COMECO, 9.0]]
		r.preparar(davi)
		r.dados = r.dados.duplicate()
		r.dados.visao = 20.0
		r.dados.regra = REGRA
		r.recolher()
		raptores.append(r)
		predadores.append(r)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "vento_loop", -12).play()
	if Missoes.feita("avisou"):
		Missoes.achar("antes")
	Missoes.achar(missao)
	Missoes.seguida = missao
	Caos.criar(self).sirene()
	repor()

# ---------- por onde andam ----------

func _tecer() -> void:
	var nos := [Vector2(-32, 50), Vector2(0, 50), Vector2(32, 50), Vector2(-32, 4), Vector2(-14, 4), Vector2(0, 4), Vector2(14, 4), Vector2(32, 4), Vector2(-32, -46), Vector2(-14, -46), Vector2(14, -46), Vector2(32, -46)]
	for rede: AStar2D in [_rede, _rede_larga]:
		for i in nos.size():
			rede.add_point(i, nos[i])
		for q: Array in [[0, 1], [1, 2], [0, 3], [2, 7], [3, 4], [4, 5], [5, 6], [6, 7], [3, 8], [7, 11], [8, 9], [9, 10], [10, 11]]:
			rede.connect_points(q[0], q[1])
	for q: Array in [[1, 5], [4, 9], [6, 10]]:
		_rede.connect_points(q[0], q[1])

func _na_malha(q: Vector2, becos: bool) -> bool:
	return ruas.any(func(r: Rect2) -> bool: return r.has_point(q)) or becos and BECOS.any(func(r: Rect2) -> bool: return r.has_point(q)) or PATIO.has_point(q)

func _reto(a: Vector2, b: Vector2, becos: bool) -> bool:
	for k in range(1, 9):
		if not _na_malha(a.lerp(b, k / 9.0), becos):
			return false
	return true

## A proxima esquina no caminho, quando nao da para ir reto.
func _caminho(de: Vector3, ate: Vector3, rede: AStar2D, becos: bool) -> Vector3:
	var a := Vector2(de.x, de.z)
	var b := Vector2(ate.x, ate.z)
	if _reto(a, b, becos):
		return ate
	var i := -1
	var k := -1
	for n in rede.get_point_ids():
		var q := rede.get_point_position(n)
		if (i < 0 or q.distance_to(a) < rede.get_point_position(i).distance_to(a)) and _reto(a, q, becos):
			i = n
		if k < 0 or q.distance_to(b) < rede.get_point_position(k).distance_to(b):
			k = n
	if i < 0 or k < 0:
		return ate
	var c := rede.get_point_path(i, k)
	var alvo_ := c[0]
	for n in range(1, c.size()):                    # corta para a esquina mais adiante que se ve
		if _reto(a, c[n], becos):
			alvo_ = c[n]
	return _em(alvo_)

func _onde_passa(p: Vector3, raio: float) -> Vector3:
	var q := super.desviar(p, raio)
	var v := Vector2(q.x, q.z)
	if v.y < -66.0:                                   # os do patio ficam no patio
		var d := PATIO.grow(-0.8)
		v = v.clamp(d.position, d.end)
		return Vector3(v.x, q.y, v.y)
	for r in BECOS:
		if r.grow(-0.4).has_point(v):
			return q
	return _nas_ruas(q, 0.5)

func _escondido(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	return _capim_alto.any(func(c: Vector2) -> bool: return c.distance_to(q) < 3.0) or carros.any(func(c: Vector2) -> bool: return c.distance_to(q) < 3.2)

# ---------- o lugar ----------

func _quarteiroes() -> void:
	seed(211)
	for q: Array in [[-25.0, -1.6], [1.6, 25.0]]:       # ao sul da rua do meio, com um beco entre os dois
		_predio(Rect2(q[0], 11, q[1] - q[0], 15), 10.3, TONS[0 if q[0] < 0 else 3])
		_predio(Rect2(q[0], 26, q[1] - q[0], 17), 13.5, TONS[1 if q[0] < 0 else 4])
	for q: Array in [[-25.0, -15.6], [-12.4, 0.0], [0.0, 12.4], [15.6, 25.0]]:
		_predio(Rect2(q[0], -39, q[1] - q[0], 18), 13.5 if q[0] < -5 or q[0] > 5 else 16.7, TONS.pick_random())
		_predio(Rect2(q[0], -21, q[1] - q[0], 18), 10.3, TONS.pick_random())
	_fileira(Vector2(-39, 70), Vector2(-39, -66), Vector2.LEFT, 13, 3, 6)
	_fileira(Vector2(39, 70), Vector2(39, -66), Vector2.RIGHT, 13, 3, 6)
	_fileira(Vector2(-2.2, 57), Vector2(-39, 57), Vector2.DOWN, 13, 4, 6)
	_fileira(Vector2(2.2, 57), Vector2(39, 57), Vector2.DOWN, 13, 4, 6)
	_predio(Rect2(-6, 66, 12, 10), 13.5, TONS[2])
	_fileira(Vector2(-12.2, -53), Vector2(-39, -53), Vector2.UP, 15, 3, 5)
	_fileira(Vector2(12.2, -53), Vector2(39, -53), Vector2.UP, 15, 3, 5)
	_fileira(Vector2(-12.2, -69), Vector2(-12.2, -94), Vector2.LEFT, 12, 3, 5)
	_fileira(Vector2(12.2, -69), Vector2(12.2, -94), Vector2.RIGHT, 12, 3, 5)
	_fileira(Vector2(-26, -93.2), Vector2(26, -93.2), Vector2.UP, 12, 3, 5)

func _o_quartel() -> void:
	var par := _pele("BOMBEIROS", 1)
	var r := QUARTEL
	var met := Sala.velho("metal")
	l._bloco(l, Vector3(0, -0.10, -61), Vector3(24, 0.24, 16), _pele("BOMBEIROS", 2))
	l._bloco(l, Vector3(0, TETO + 0.04, -61), Vector3(23.9, 0.08, 15.9), _pele("BOMBEIROS", 0))
	var cima := l._bloco(l, Vector3(0, TETO + 1.7, -61), Vector3(24, 3.2, 16), _tijolo)
	cima.set_instance_shader_parameter("tom", Color(0.62, 0.36, 0.30))
	cima.set_instance_shader_parameter("caixa", Vector3(24, 2 * TETO + 3.4, 16))
	cima.set_instance_shader_parameter("semente", 7.0)
	l._bloco(l, Vector3(0, TETO + 3.35, -61), Vector3(24.7, 0.32, 16.7), Sala.velho("concreto"), false)
	l._muro(l, Vector2(-12, -53), Vector2(12, -53), TETO, par, [[5, 3.6, 0.8, VAO], [11, 1.4, 0.04, 2.35], [18.5, 6.0, 0.04, 4.0]])
	l._muro(l, Vector2(-12, -69), Vector2(12, -69), TETO, par, [[4, 2.0, 0.04, 2.35]])
	l._muro(l, Vector2(-12, -69), Vector2(-12, -53), TETO, par)
	l._muro(l, Vector2(12, -69), Vector2(12, -53), TETO, par)
	for k in 12:                                       # o portao dos caminhoes, abaixado
		l._bloco(l, Vector3(6.5, 0.2 + k * 0.335, -53), Vector3(6.0, 0.31, 0.10), met, k == 5)
	_parede(Vector3(6.5, 2, -53), Vector3(6, 4, 0.2))
	var g := l._grupo(Vector2(0, -52.86))
	l._bloco(g, Vector3(0, 5.2, 0), Vector3(9.4, 1.1, 0.14), l._cor(Color(0.28, 0.05, 0.04)), false)
	l._placa(g, tr("BOMBEIROS"), Vector3(0, 5.2, 0.09), 0.011, Color(0.90, 0.84, 0.70))
	# a janela quebrada
	l._bloco(l, Vector3(-7, 0.82, -53), Vector3(3.6, 0.06, 0.34), Sala.velho("madeira"), false)
	for k in 5:
		l._bloco(l, Vector3(-8.5 + k * 0.72, 0.90, -53), Vector3(0.22, 0.16 + 0.08 * (k % 3), 0.012), l._cor(Color(0.30, 0.38, 0.40), 0, 0.08), false, Vector3(0, 0, 0.4 * (k % 2) + 0.3))
	l._luz(l, Vector3(-7, 2.4, -54.6), Color(0.50, 0.68, 0.92), 0.8, 6.0)
	# a porta com trava eletrica
	_folha = Node3D.new()
	_folha.position = Vector3(-1.68, 0, -53)
	l.add_child(_folha)
	l._bloco(_folha, Vector3(0.68, 1.18, 0), Vector3(1.34, 2.30, 0.08), met, false)
	_tranca = _parede(Vector3(-1, 1.2, -53), Vector3(1.4, 2.4, 0.2))
	porta = l._ponto(l, Vector3(-0.5, 1.2, -52.8), "Abrir a porta do quartel", 0.0, 2.2)
	porta.usado.connect(_entrar)
	# o caminhao
	var c := l._grupo(Vector2(5.4, -60.5), 0.0)
	var verm := Sala.velho("metal").duplicate() as ShaderMaterial
	verm.set_shader_parameter("cor", Color(0.62, 0.10, 0.07))
	l._bloco(c, Vector3(0, 1.25, 0.8), Vector3(2.4, 1.6, 5.6), verm)
	l._bloco(c, Vector3(0, 1.45, 4.3), Vector3(2.4, 2.0, 1.5), verm)
	l._bloco(c, Vector3(0, 1.85, 5.06), Vector3(2.1, 0.8, 0.04), l._cor(Color(0.03, 0.04, 0.05), 0, 0.1), false)
	l._bloco(c, Vector3(0, 2.22, 0.4), Vector3(0.6, 0.12, 6.2), Sala.velho("escuro"), false)
	for x: float in [-1.1, 1.1]:
		for z: float in [-1.2, 4.0]:
			l._roda(c, Vector3(x, 0.48, z), 0.48, 0.34, Sala.velho("escuro")).rotation.z = PI / 2
	for k in 7:                                       # capacetes e casacos pendurados: ninguem saiu correndo
		l._bola(l, Vector3(-11.7, 2.05, -66.5 + k * 1.1), 0.15, l._cor(Color(0.55, 0.42, 0.10)), 0.7)
		l._bloco(l, Vector3(-11.75, 1.35, -66.5 + k * 1.1), Vector3(0.22, 1.0, 0.5), l._cor(Color(0.10, 0.09, 0.07)), false)
	for z: float in [-57.0, -61.0, -65.0]:
		l._bloco(l, Vector3(0, TETO - 0.16, z), Vector3(23.8, 0.32, 0.28), Sala.velho("concreto"), false)
	l._luz(l, Vector3(-4, 3.2, -62), Color(0.55, 0.68, 0.90), 0.7, 9.0)
	# a caixa da sirene, com um aparelho novo aparafusado por cima
	l._bloco(l, Vector3(CAIXA.x, 1.5, -68.75), Vector3(1.3, 1.5, 0.35), verm)
	l._bloco(l, Vector3(CAIXA.x + 0.2, 1.75, -68.5), Vector3(0.46, 0.34, 0.14), l._cor(Color(0.72, 0.74, 0.74), 0, 0.3), false)
	l._placa(l, tr("GÊNESIS"), Vector3(CAIXA.x + 0.2, 1.80, -68.42), 0.0011, Color(0.05, 0.16, 0.22))
	l._bola(l, Vector3(CAIXA.x + 0.36, 1.66, -68.42), 0.018, l._cor(Color(0.2, 1, 0.35), 5.0))
	l._bloco(l, Vector3(CAIXA.x + 0.38, 2.15, -68.5), Vector3(0.012, 0.5, 0.012), Sala.velho("escuro"), false)
	l._luz(l, Vector3(CAIXA.x, 1.9, -67.6), Color(1.0, 0.30, 0.16), 0.9, 5.0)
	caixa = l._ponto(l, Vector3(CAIXA.x, 1.4, -68.3), "Segure para cortar o cabo da torre", 2.6, 2.2)
	caixa.usado.connect(_calar_torre)
	caixa.girou.connect(func() -> void: davi._tocar(Kit.som("corda"), -10, 0.7))
	_camera = Node3D.new()                             # quem ligou a sirene esta olhando
	_camera.position = Vector3(11.5, 3.6, -68.5)
	l.add_child(_camera)
	l._bloco(_camera, Vector3(0, 0, -0.1), Vector3(0.14, 0.14, 0.34), l._cor(Color(0.70, 0.72, 0.72), 0, 0.3), false)
	l._bola(_camera, Vector3(0, 0, -0.29), 0.05, l._cor(Color(0.02, 0.02, 0.03), 0, 0.05))
	l._bola(_camera, Vector3(0.05, 0.05, -0.27), 0.014, l._cor(Color(1, 0.08, 0.04), 8.0))

func _o_patio() -> void:
	var cap := []
	var sam := []
	for i in 2600:
		var p := Vector2(_rng.randf_range(-11.6, 11.6), _rng.randf_range(-92.6, -69.8))
		if p.distance_to(BUEIRO) < 1.5 or p.distance_to(FUNDOS) < 1.6:
			continue
		(sam if i % 9 == 0 else cap).append(_tr(p.x, p.y, _rng.randf_range(0.6, 1.25)))
	_espalhar("capim", cap, 46.0, false)
	_espalhar("samambaia", sam, 60.0, false)
	for q: Vector2 in [Vector2(-8, -73), Vector2(-9, -78), Vector2(-7, -83), Vector2(-3, -87), Vector2(1.5, -89), Vector2(6.5, -88), Vector2(0, -74)]:
		_capim_alto.append(q)
		var alto := []
		for k in 60:
			var d := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 2.6
			alto.append(_tr(q.x + d.x, q.y + d.y, _rng.randf_range(1.3, 1.9)))
		_espalhar("capim", alto, 60.0, false)
	for q: Array in [["Caixote", Vector2(-4.5, -79), 1.4], ["Barril", Vector2(-3.4, -78.4), 1.0], ["Caixote", Vector2(3.4, -83), 1.4], ["Barril", Vector2(9.5, -75), 1.0], ["Barril", Vector2(10.2, -76), 1.0]]:
		l._modelo(l._grupo(q[1]), q[0], Vector3.ZERO, Vector3(0, q[1].x, 0), q[2])
		_obstaculo(q[1].x, q[1].y, 0.7)
	for x: float in [-2.0, 2.4]:                       # o varal das mangueiras
		l._bloco(l, Vector3(x + 5, 2.2, -79), Vector3(0.14, 4.4, 0.14), Sala.velho("madeira"))
	l._bloco(l, Vector3(5.2, 4.3, -79), Vector3(5.0, 0.12, 0.12), Sala.velho("madeira"), false)
	for k in 5:
		l._bloco(l, Vector3(3.6 + k * 0.8, 3.0, -79), Vector3(0.10, 2.5, 0.03), l._cor(Color(0.42, 0.36, 0.26)), false)
	l._luz(l, Vector3(0, 5, -80), Color(0.46, 0.62, 0.88), 1.2, 16.0)
	# a galeria
	l._roda(l, Vector3(BUEIRO.x, 0.05, BUEIRO.y), 1.0, 0.12, Sala.velho("concreto"))
	l._roda(l, Vector3(BUEIRO.x, 0.115, BUEIRO.y), 0.80, 0.01, l._cor(Color(0.005, 0.007, 0.008)))
	_tampa = Node3D.new()
	_tampa.position = Vector3(BUEIRO.x, 0.15, BUEIRO.y)
	l.add_child(_tampa)
	for k in 7:
		var x := -0.63 + k * 0.21
		l._bloco(_tampa, Vector3(x, 0, 0), Vector3(0.05, 0.05, 2.0 * sqrt(maxf(0.05, 0.72 - x * x))), Sala.velho("metal"), false)
	l._bloco(_tampa, Vector3(0, 0.02, 0), Vector3(1.6, 0.05, 0.06), Sala.velho("metal"), false)
	l._luz(l, Vector3(BUEIRO.x, 1.0, BUEIRO.y), Color(0.45, 0.80, 0.62), 0.7, 4.5)
	bueiro = l._ponto(l, Vector3(BUEIRO.x, 0.5, BUEIRO.y), "Segure para abrir a galeria", 2.4, 2.3)
	bueiro.usado.connect(_descer)

func _na_rua() -> void:
	for q: Array in [[Vector2(-10, 47), 1.5], [Vector2(16, 53), 1.7], [Vector2(-35.5, 33), 0.1], [Vector2(-29, -20), 0.2], [Vector2(35.5, 28), 3.0], [Vector2(29, -28), 0.1], [Vector2(-9, 0), 1.6], [Vector2(9, 8), 1.4], [Vector2(-20, 8), 1.6], [Vector2(20, 0), 1.5], [Vector2(-23, -50.6), 1.5], [Vector2(20, -51), 1.6], [Vector2(1, -41), 1.5]]:
		l._carro(q[0], q[1])
		carros.append(q[0])
		_obstaculo(q[0].x, q[0].y, 0.9)
	for q: Array in [[Vector2(-26, 38), false], [Vector2(26, 22), true], [Vector2(-38, -24), false], [Vector2(38, -20), true], [Vector2(-6, 44), false], [Vector2(-22, -40), false]]:
		_poste(q[0], q[1])

func _buzina(pai: Node3D, p: Vector3, giro: float) -> void:
	var b := Node3D.new()
	b.position = p
	b.rotation = Vector3(-PI / 2 + 0.15, giro, 0)
	b.rotation_order = EULER_ORDER_YXZ
	pai.add_child(b)
	l._roda(b, Vector3(0, 0.3, 0), 0.12, 0.9, Sala.velho("metal"), 0.42)
	l._roda(b, Vector3(0, 0.75, 0), 0.38, 0.02, l._cor(Color(0.02, 0.02, 0.02)))

func _alarme(pai: Node3D, p: Vector3) -> void:
	var som := AudioStreamPlayer3D.new()
	som.stream = Kit.som("sirene_loop")
	som.unit_size = 11.0
	som.max_distance = 260.0
	som.volume_db = -3.0
	som.position = p
	pai.add_child(som)
	_sons.append(som)
	var g := Node3D.new()                              # a luz que gira
	g.position = p
	pai.add_child(g)
	l._bola(g, Vector3.ZERO, 0.16, l._cor(Color(1, 0.10, 0.04), 6.0))
	for s: float in [0.0, PI]:
		var f := SpotLight3D.new()
		f.light_color = Color(1, 0.12, 0.05)
		f.light_energy = 40.0
		f.light_volumetric_fog_energy = 5.0
		f.spot_range = 34.0
		f.spot_angle = 24.0
		f.rotation = Vector3(-0.30, s, 0)
		g.add_child(f)
	_giros.append(g)

func _poste_da_sirene(p: Vector2, i: int) -> void:
	var g := l._grupo(p)
	l._bloco(g, Vector3(0, 3.6, 0), Vector3(0.24, 7.2, 0.24), Sala.velho("madeira"))
	for k in 3:
		_buzina(g, Vector3(0, 6.6, 0), k * TAU / 3)
	_alarme(g, Vector3(0, 7.5, 0))
	_obstaculo(p.x, p.y, 0.3)
	l._bloco(g, Vector3(0, 1.4, 0.2), Vector3(0.44, 0.62, 0.22), Sala.velho("metal"), false)
	l._bloco(g, Vector3(0.0, 4.0, 0.15), Vector3(0.05, 5.0, 0.05), Sala.velho("escuro"), false)
	l._luz(g, Vector3(0, 1.9, 0.9), Color(1, 0.62, 0.30), 0.8, 4.0)
	var n := l._ponto(g, Vector3(0, 1.4, 0.3), "Segure para cortar o cabo", 2.6, 2.2)
	n.girou.connect(func() -> void: davi._tocar(Kit.som("corda"), -10, 0.7))
	n.usado.connect(_cortar.bind(i))
	cabos.append(n)

func _a_torre() -> void:
	var g := l._grupo(TORRE)
	for x: float in [-1.4, 1.4]:
		for z: float in [-1.4, 1.4]:
			l._bloco(g, Vector3(x, 13.0, z), Vector3(0.20, 12.0, 0.20), Sala.velho("escuro"), false)
	for k in 5:
		l._bloco(g, Vector3(0, 8.4 + k * 2.4, 0), Vector3(3.0, 0.10, 3.0) if k == 4 else Vector3(3.0, 0.10, 0.10), Sala.velho("escuro"), false)
		l._bloco(g, Vector3(0, 9.4 + k * 2.0, 1.4), Vector3(3.6, 0.08, 0.08), Sala.velho("escuro"), false, Vector3(0, 0, 0.7 if k % 2 else -0.7))
	for k in 4:
		_buzina(g, Vector3(0, 19.0, 0), k * PI / 2)
	_alarme(g, Vector3(0, 20.2, 0))

# ---------- estado ----------

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	eventos.erase("saida")
	davi.controle = true
	travessa.ativo = Missoes.feita("avisou") and not Missoes.feita("antes")
	travessa.get_parent().visible = travessa.ativo
	if s == 0:
		cortados = [false, false]
	elif s == 1 and cortados[0] == cortados[1]:         # partida continuada: ele parou do lado do poste que cortou
		cortados = [seguro.x < 0, seguro.x >= 0]
	elif s >= 2:
		cortados = [true, true]
	for i in 2:
		cabos[i].ativo = not cortados[i]
		cabos[i].progresso = 0.0
		_ligar(i, not cortados[i])
	_ligar(2, s < 4)
	_abrir_porta(s >= 3)
	porta.ativo = s <= 2
	caixa.ativo = s == 3
	caixa.progresso = 0.0
	bueiro.ativo = s >= 4
	bueiro.progresso = 0.0
	_tampa.position.x = BUEIRO.x
	_ouvidos()
	dono.recolher()
	for r in raptores:
		r.recolher()
	foco = 2 if s >= 2 else (1 if cortados[0] or not cortados[1] else 0)
	_troca = 34.0
	_mandar(true)
	for i in 3:
		_soltar(i, true)

func _ligar(i: int, sim: bool) -> void:
	_giros[i].visible = sim
	if sim:
		_sons[i].play(i * 1.3)
	else:
		_sons[i].stop()

## Com a sirene tocando ninguem ouve nada. Depois, ouvem tudo.
func _ouvidos() -> void:
	var sim := tocando()
	dono.dados.audicao = 0.45 if sim else 2.6
	dono.dados.regra = REGRA if sim else REGRA_FIM
	for r in raptores:
		r.dados.audicao = 0.35 if sim else 1.6
		r.dados.visao = 20.0 if sim else 14.0         # o mato do patio esconde
		r.dados.regra = REGRA if sim else REGRA_FIM

## O T. rex vai para baixo do alto-falante da vez.
func _mandar(ja := false) -> void:
	var r: Array = EM_VOLTA if Missoes.passo[missao] == 2 else FOCOS[foco]
	dono.comecar(r, 0)
	if ja:
		dono.i = 1
		dono.acordar(_em(Vector2(r[1][0], r[1][1])))

## Quantos Deinonychus ja chegaram: um no comeco, mais um a cada cabo. No fim, dois pulam para o patio.
func _soltar(i: int, ja := false) -> void:
	var s: int = Missoes.passo[missao]
	var r := raptores[i]
	if s >= 4:
		if i < 2:
			r.comecar([[[8, -73], [9, -80], [2, -76]], [[0, -80], [8, -82], [2, -72], [-3, -76]]][i], 0)
			r.acordar(_em(Vector2(4, -80)))
			return
	elif i > s:
		r.recolher()
		return
	elif r.ativo and not ja:
		return
	var rota: Array = [[[14, -46], [-32, -46], [-32, 4], [0, 4], [-32, 4], [-32, -46]], [[32, 50], [0, 50], [-20, 50], [0, 50], [32, 50], [32, 26]], [[-32, 30], [-32, -30], [-32, 50], [0, 50]]][i]
	r.comecar(rota, 0)
	r.acordar(_em(Vector2(rota[1][0], rota[1][1])))
	if not ja:
		r.falar("assobio", 10)

func _abrir_porta(sim: bool) -> void:
	_folha.rotation.y = 1.7 if sim else 0.0
	_tranca.collision_layer = 0 if sim else 1

func levando() -> Array:
	return [tr("Alicate de corte")] if Missoes.passo[missao] < 4 else []

func alvo(id: String) -> Vector2:
	if id == "antes" and Missoes.achada(id) and not Missoes.feita(id):
		return COMECO + Vector2(-4.4, -2.0)
	if id != missao or Missoes.feita(id):
		return Vector2.INF
	var p := davi.global_position
	match Missoes.passo[id]:
		0, 1:
			var a := POSTE_O if not cortados[0] else POSTE_L
			if not cortados[0] and not cortados[1] and POSTE_L.distance_to(Vector2(p.x, p.z)) < POSTE_O.distance_to(Vector2(p.x, p.z)):
				a = POSTE_L
			return a if p.z < 44 else Vector2(0, 42)
		2: return PORTA
		3: return CAIXA if dentro(p) else PORTA
		4: return BUEIRO if not dentro(p) else FUNDOS
	return Vector2.INF

func em_perigo() -> bool:
	return dono.cacando() or raptores.any(func(r: Cacador) -> bool: return r.cacando())

func _cortar(i: int) -> void:
	var s: int = Missoes.passo[missao]
	if cortados[i] or s > 1 or not Missoes.avancar(missao, s):
		return
	cortados[i] = true
	cabos[i].ativo = false
	_ligar(i, false)
	davi._tocar(Kit.som("choque"), -6, 1.0)
	abrigar(Vector2(-14, -16) if i == 0 else Vector2(14, -16))
	if s == 0:
		legenda.emit("Um a menos. O T. rex vai para o próximo.", 4.0)
		if foco == i:
			foco = 2
		_troca = 26.0
	else:
		legenda.emit("Só resta a torre. A trava do quartel abriu.", 4.5)
		foco = 2
	_mandar()
	_soltar(s + 1)

func _entrar() -> void:
	if Missoes.passo[missao] < 2:
		legenda.emit("Trava elétrica, no mesmo cabo dos postes. Corte os dois primeiro.", 5.0)
		return
	if not Missoes.avancar(missao, 2):
		return
	porta.ativo = false
	caixa.ativo = true
	davi._tocar(Kit.som("porta"), -4, 0.9)
	_abrir_porta(true)
	abrigar(Vector2(-1, -57))
	_mandar()
	legenda.emit("Capacetes no lugar, caminhão na garagem. Também saíram com calma.", 4.5)

func _calar_torre() -> void:
	if not Missoes.avancar(missao, 3):
		return
	caixa.ativo = false
	davi._tocar(Kit.som("choque"), -4, 0.8)
	_ligar(2, false)
	_ouvidos()
	bueiro.ativo = true
	abrigar(Vector2(2.0, -66.5))
	var esta := _cena
	legenda.emit("O aparelho é novo. A sirene foi ligada por rádio, de fora da cidade.", 5.0)
	_soltar(0)
	_soltar(1)
	raptores[2].recolher()
	await _esperar(5.5)
	if esta != _cena or not is_inside_tree() or davi.morto:
		return
	davi._tocar(Kit.som("radio_genesis"), 0, 1)
	legenda.emit("[rádio] — Ele cortou a última. É o irmão dela. Deixem que venha.", 6.0)
	if dentro(davi.global_position) and dono.distancia(JANELA[0]) > 16.0:      # vem do fim da rua, que dali nao se ve
		dono.ativar(_em(Vector2(-22, -46)), JANELA[0])
	dono.espiar(JANELA, 22.0)
	await _esperar(6.5)
	if esta != _cena or not is_inside_tree() or davi.morto:
		return
	_dizer("silencio", "Silêncio. Agora tudo escuta. Pelo pátio, agachado, no mato alto.", 5.0)

func _descer() -> void:
	if eventos.has("saida"):
		return
	eventos["saida"] = true
	bueiro.ativo = false
	davi.controle = false
	dono.sossego = true
	for r in raptores:
		r.sossego = true
	Missoes.avancar(missao, 4)
	Missoes.achar("refeitorio")
	davi._tocar(Kit.som("porta"), -4, 0.6)
	create_tween().tween_property(_tampa, "position:x", BUEIRO.x + 1.5, 1.6)
	legenda.emit("Água corrente, lá embaixo. Ela passa por baixo de um prédio e segue para o pântano.", 5.0)
	await _esperar(5.5)
	eventos["fim"] = true
	terminou.emit()

# ---------- quadro a quadro ----------

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	for i in 3:
		_giros[i].rotation.y += dt * 2.6
	_camera.look_at(davi.cam.global_position if davi.cam.global_position.distance_to(_camera.global_position) > 0.5 else _em(Vector2.ZERO))
	_pulso(dt, p)
	if davi.morto or eventos.has("saida"):
		return
	if _t > 7.0:
		_dizer("ruido", "Com essa sirene, ninguém escuta passos. Dá para correr, longe dos olhos deles.", 6.0)
	if Missoes.passo[missao] < 2:
		_troca -= dt
		if _troca < 0 and not dono.cacando():
			_troca = 42.0
			var antes := foco
			for k in range(1, 3):
				var n := (foco + k) % 3
				if n == 2 or not cortados[n]:
					foco = n
					break
			if foco != antes:
				_mandar()
				if dono.distancia(p) < 60:
					_dizer("troca", "Ele vai de um alto-falante para o outro. Espere ele sair.", 5.0)
	elif Missoes.passo[missao] == 2 and dono.distancia(p) < 50:
		_dizer("cerca", "Ele cerca a torre. Entre quando ele dobrar a esquina.", 5.0)
	for r in raptores:                                 # ninguem fica no caminho do T. rex
		if r.ativo and dono.ativo and r.estado != Predador.DESISTE and r.global_position.z > -60 and r.distancia(dono.global_position) < 9.0:
			r._largar(dono.global_position)

func _pulso(dt: float, p: Vector3) -> void:
	_bate -= dt
	var d := dono.distancia(p)
	if dono.ativo and d < 36 and _bate < 0 and not davi.morto:
		var k := 1.0 - d / 36.0
		_bate = lerpf(1.35, 0.6, k)
		_coracao.volume_db = lerpf(-20, -3, k)
		_coracao.play()
