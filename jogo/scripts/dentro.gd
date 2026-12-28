class_name Dentro
extends Bairro
## Missao 16, A Porta de Dentro. Atras da parede selada ha um curral, e um Anquilossauro preso nele.
## So a cauda dele quebra as paredes: bate-se na chapa, ele vira as costas, e sai-se de lado na hora.

const CURRAL := Rect2(-14, -13, 28, 26)
const ANTES := Rect2(-12, 13, 12, 9)
const VIGIA := Rect2(-23, -5, 9, 10)
const QUARTO := Rect2(0, -23, 12, 10)
const ALTO := 5.4
const REGRA := "A clava vem de trás.\nQuando a cauda subir, saia de lado."
## [meio, normal para dentro do curral, golpes]
const ALVOS := [[Vector2(-14, 0), Vector2(1, 0), 1], [Vector2(6, -13), Vector2(0, 1), 2]]
const LARGO := 4.0
const VAO_ALTO := 2.7

var bicho: Couraca
var golpes := [0, 0]
var chapas: Array[Ponto] = []
var registro: Ponto
var gravacao: Ponto
var manivela: Ponto
var _paredes_soltas: Array = [{}, {}]
var _portao: Node3D
var _lascas: Array[Node] = []
var _lamp: Array[OmniLight3D] = []
var _po: GradientTexture2D

func altura(_x: float, _z: float) -> float:
	return 0.0

func piso(p: Vector3) -> Array:
	return ["Mato", 1.0] if p.x > 14.5 else ["Concreto", 1.0]

func _ready() -> void:
	numero = 14
	missao = "dentro"
	meia = 60.0
	z_sul = 24.0
	z_norte = -24.0
	seguro = Vector2(-6, 20)
	_rng.seed = 414
	_ambiente()
	_montar_pecas()
	_predio_todo()
	_curral()
	_vigia()
	_quarto()
	_la_fora()
	for k in 2:
		_alvo_de_parede(k)
	_criar_davi(seguro, 0)
	Rugidos.criar(self, davi, ["rugido", "urro"], 50, 110, 0.5)
	Restos.corpo(self, _em(Vector2(-20.5, -2.8)), 0.9, "Nilda", true, true)
	Restos.rastro(self, [Vector2(-16.5, 1), Vector2(-20.5, -2.8)], altura, 0.9, 0.9)
	bicho = _novo("ankylosaurus", Vector3(-6, 0, 7.6), 1.25, Couraca.new())
	bicho.sala = CURRAL
	bicho.regra = REGRA
	bicho.preparar(davi)
	bicho.bateu.connect(_bateu)
	bicho.ergueu.connect(func() -> void: _dizer("cauda", "A cauda subiu. Saia de lado!", 3.0))
	Kit.fonte(self, "vento_loop", -24).play()
	Kit.fonte(self, "central_loop", -30).play()
	Missoes.achar(missao)
	Missoes.seguida = missao
	repor()

func _ambiente() -> void:
	_noite()
	for q in get_children():                       # a neblina fica so la fora
		if q is FogVolume:
			q.queue_free()
		elif q is DirectionalLight3D:
			q.light_volumetric_fog_energy = 0.3
	_volume_nevoa(Vector3(60, 14, 60), Vector3(46, 5, 0), 0.16, 5.0, -0.5, Color(0.50, 0.80, 0.80))
	_amb.ambient_light_color = Color(0.46, 0.42, 0.36)
	_amb.ambient_light_energy = 0.85
	_amb.volumetric_fog_density = 0.012
	_amb.volumetric_fog_emission = Color(0.010, 0.009, 0.007)

# ---------- lugares ----------

func _laje(r: Rect2, alto: float, chao: Material) -> void:
	l._bloco(l, Vector3(r.get_center().x, -0.15, r.get_center().y), Vector3(r.size.x, 0.3, r.size.y), chao)
	l._bloco(l, Vector3(r.get_center().x, alto + 0.2, r.get_center().y), Vector3(r.size.x + 0.4, 0.4, r.size.y + 0.4), Sala.velho("concreto"))

func _predio_todo() -> void:
	var conc := Sala.velho("concreto")
	var par := _pele("LABORATORIO", 1)
	var chao := _pele("BOMBEIROS", 2)
	_laje(CURRAL, ALTO, chao)
	_laje(ANTES, 3.4, chao)
	_laje(VIGIA, 3.2, chao)
	_laje(QUARTO, 3.2, _pele("HOTEL", 2))
	l._muro(l, Vector2(-14, 13), Vector2(14, 13), ALTO, conc, [[8.0, 1.5, 0.0, 1.30]])        # o rombo por onde se passa agachado
	l._muro(l, Vector2(-14, -13), Vector2(14, -13), ALTO, conc, [[20.0, LARGO, 0.0, VAO_ALTO]])
	l._muro(l, Vector2(-14, -13), Vector2(-14, 13), ALTO, conc, [[13.0, LARGO, 0.0, VAO_ALTO]])
	l._muro(l, Vector2(14, -13), Vector2(14, 13), ALTO, conc, [[13.0, 6.0, 0.0, 3.8]])
	for q: Array in [[ANTES, 0, par], [VIGIA, 1, par], [QUARTO, 2, _pele("HOTEL", 1)]]:       # o lado que da para o curral ja existe
		var r: Rect2 = q[0]
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for k in 4:
			if k != q[1]:
				l._muro(l, c[k], c[(k + 1) % 4], 3.4, q[2])
	# a volta do rombo, em cacos
	for k in 9:
		var a := PI * k / 8.0
		l._bloco(l, Vector3(-6 + cos(a) * 0.86, 0.12 + sin(a) * 1.24, 13.0 + 0.05 * sin(k * 5.0)), Vector3(0.34, 0.26, 0.42), conc, false, Vector3(k * 0.7, k * 1.3, k * 0.4))
	for k in 16:
		var e := _rng.randf_range(0.08, 0.30)
		l._bloco(l, Vector3(-6 + _rng.randf_range(-2.4, 2.4), e * 0.35, 14.6 + _rng.randf_range(-0.9, 1.6)), Vector3(e, e * 0.7, e * 1.2), conc, false, Vector3(_rng.randf(), _rng.randf() * 3, _rng.randf()))
	l._luz(l, Vector3(-9, 2.6, 19), Color(1, 0.30, 0.16), 1.3, 9.0)
	l._bola(l, Vector3(-9, 2.9, 19), 0.09, l._cor(Color(1, 0.25, 0.12), 4.0))
	l._modelo(l, "sala_entulho", Vector3(-2.2, 0, 19.6), Vector3(0, 0.6, 0))

func _curral() -> void:
	var met := Sala.velho("metal")
	for k in 4:                                     # vigas do teto
		l._bloco(l, Vector3(0, ALTO - 0.25, -9.6 + k * 6.4), Vector3(27.8, 0.45, 0.35), Sala.velho("escuro"), false)
	for q: Vector2 in [Vector2(-13.6, -6.5), Vector2(-13.6, 6.5), Vector2(13.6, -7), Vector2(13.6, 7), Vector2(-5, -12.6), Vector2(2.4, 12.6)]:
		l._bloco(l, Vector3(q.x, ALTO / 2, q.y), Vector3(0.7, ALTO, 0.7), Sala.velho("concreto"))
	# cocho seco, palha pisada e os riscos de quem deu voltas anos a fio
	l._bloco(l, Vector3(-8.5, 0.35, -12.3), Vector3(4.4, 0.7, 0.9), met)
	l._bloco(l, Vector3(-8.5, 0.66, -12.3), Vector3(4.1, 0.10, 0.65), l._cor(Color(0.05, 0.04, 0.03)), false)
	for k in 70:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(6.5, 9.0)
		l._bloco(l, Vector3(cos(a) * r, 0.012, sin(a) * r * 0.9), Vector3(_rng.randf_range(0.3, 1.0), 0.02, 0.04), l._cor([Color(0.34, 0.28, 0.14), Color(0.24, 0.19, 0.10), Color(0.10, 0.09, 0.08)][k % 3]), false, Vector3(0, -a + PI / 2 + _rng.randf_range(-0.5, 0.5), 0))
	for q: Array in [[Vector3(-13.88, 1.2, 4.5), PI / 2], [Vector3(13.88, 1.0, -8.5), -PI / 2], [Vector3(-2, 1.2, -12.88), 0.0], [Vector3(6, 1.1, 12.88), PI]]:      # golpes velhos nas paredes
		for k in 5:
			var g := Vector3(0, q[1], 0.5 - 0.28 * k)
			l._bloco(l, q[0] + Vector3(cos(q[1]) * (k - 2) * 0.22, 0.18 * sin(k * 2.0), -sin(q[1]) * (k - 2) * 0.22), Vector3(0.9 - 0.1 * k, 0.05, 0.03), l._cor(Color(0.02, 0.02, 0.02)), false, g)
	for q: Vector2 in [Vector2(-7, -6), Vector2(7, 6), Vector2(-6, 7), Vector2(7, -6)]:      # lampadas de grade, amarelas
		l._bloco(l, Vector3(q.x, ALTO - 0.75, q.y), Vector3(0.5, 0.16, 0.5), l._cor(Color(1, 0.72, 0.36), 2.4), false)
		_lamp.append(l._luz(l, Vector3(q.x, ALTO - 1.3, q.y), Color(1, 0.70, 0.40), 2.2, 13.0, q.x > 0))
	# o portao para fora, de grades
	_portao = Node3D.new()
	l.add_child(_portao)
	var folha := l._bloco(_portao, Vector3(14.0, 1.9, 0), Vector3(0.16, 3.8, 6.0), met)
	folha.name = "folha"
	for k in 5:
		l._bloco(_portao, Vector3(13.86, 1.9, -2.6 + k * 1.3), Vector3(0.14, 3.8, 0.16), Sala.velho("escuro"), false)
	for y: float in [0.5, 1.9, 3.3]:
		l._bloco(_portao, Vector3(13.86, y, 0), Vector3(0.16, 0.2, 6.0), Sala.velho("escuro"), false)
	l._bloco(l, Vector3(13.7, 1.05, 4.7), Vector3(0.4, 0.8, 0.5), met)
	l._roda(l, Vector3(13.42, 1.15, 4.7), 0.30, 0.06, Sala.velho("amarelo")).rotation.z = PI / 2
	l._bloco(l, Vector3(13.7, 3.0, 4.7), Vector3(0.05, 3.2, 0.05), Sala.velho("escuro"), false)
	manivela = l._ponto(l, Vector3(13.3, 1.15, 4.7), "Girar a manivela do portão", 5.0, 2.8)
	manivela.girou.connect(func() -> void:
		davi._tocar(Kit.som("manivela"), -4, 0.8)
		_portao.position.y = maxf(_portao.position.y, manivela.progresso * 0.9))
	manivela.usado.connect(_abrir_portao)
	_nome_de("SAÍDA DE CARGA", Vector3(13.86, 4.4, 0), -PI / 2)
	for q: Vector2 in [Vector2(-3.4, 11.6), Vector2(-2.9, 11.9), Vector2(10.6, 10.8), Vector2(-11.8, -8.0), Vector2(11.8, -10.4)]:
		Pegavel.criar(self, "pedra", Vector3(q.x, 0.03, q.y))

func _nome_de(t: String, p: Vector3, giro: float) -> void:
	l._placa(l, tr(t), p, 0.0050, Color(0.86, 0.78, 0.60), Vector3(0, giro, 0))

## Parede tapada as pressas: concreto, chapas soldadas, rachaduras e o entulho de depois.
func _alvo_de_parede(k: int) -> void:
	var q: Array = ALVOS[k]
	var g := Node3D.new()
	g.position = Vector3(q[0].x, 0, q[0].y)
	g.rotation.y = atan2(q[1].x, q[1].y)            # +z local olha para o curral
	l.add_child(g)
	var conc := Sala.velho("concreto")
	var tapa := Node3D.new()
	var chapa := Node3D.new()
	var racha := Node3D.new()
	var resto := Node3D.new()
	for n: Node3D in [tapa, chapa, racha, resto]:
		g.add_child(n)
	l._bloco(tapa, Vector3(0, VAO_ALTO / 2, 0.02), Vector3(LARGO, VAO_ALTO, 0.34), conc)
	for i in 3:
		l._bloco(chapa, Vector3(0, 0.45 + i * 0.9, 0.24), Vector3(LARGO + 0.5, 0.5, 0.07), Sala.velho("metal"), false, Vector3(0, 0, 0.03 * sin(i * 2.0 + k)))
	for i in 11:
		var a := i * TAU / 11 + 0.3 * sin(i * 3.0)
		var c := _rng.randf_range(0.7, 1.7)
		l._bloco(racha, Vector3(cos(a) * c / 2, 1.05 + sin(a) * c / 2 * 0.8, 0.20), Vector3(c, 0.045, 0.02), l._cor(Color(0.01, 0.01, 0.01)), false, Vector3(0, 0, a))
	for i in 22:
		var e := _rng.randf_range(0.10, 0.42)
		var x := _rng.randf_range(-LARGO / 2, LARGO / 2)
		l._bloco(resto, Vector3(x, e * 0.3, _rng.randf_range(-1.3, 1.3)), Vector3(e, e * 0.6, e * 1.3), conc, false, Vector3(_rng.randf(), _rng.randf() * 3, _rng.randf()))
	for i in 9:                                     # bordas quebradas do vao
		var s := -1.0 if i % 2 else 1.0
		l._bloco(resto, Vector3(s * (LARGO / 2 - _rng.randf_range(0.0, 0.16)), 0.25 + i * 0.29, 0), Vector3(0.42, 0.34, 0.36), conc, false, Vector3(i * 0.8, i, i * 0.5))
	_paredes_soltas[k] = {"tapa": tapa, "chapa": chapa, "racha": racha, "resto": resto, "luz": l._luz(g, Vector3(0, 3.4, 0.9), Color(1, 0.25, 0.12), 1.4, 7.0)}
	l._bola(g, Vector3(0, 3.35, 0.2), 0.10, l._cor(Color(1, 0.22, 0.10), 4.0))
	l._placa(g, tr(["VIGIA", "NÃO ABRA"][k]), Vector3(0, 3.0, 0.14), 0.0055, Color(0.86, 0.78, 0.60) if k == 0 else Color(0.80, 0.16, 0.08), Vector3.ZERO)
	var n := l._ponto(g, Vector3(0, 1.2, 0.5), "Bater na chapa", 0.0, 3.0)
	n.usado.connect(_chamar.bind(k))
	chapas.append(n)

func _vigia() -> void:
	l._modelo(l, "Mesa", Vector3(-20.6, 0, 0), Vector3(0, PI / 2, 0))
	_obstaculo(-20.6, 0, 1.0)
	l._cadeira(l, Vector3(-21.8, 0, 0.4), PI / 2, 0.0)
	l._modelo(l, "Gravador", Vector3(-20.5, 0.92, 0.1), Vector3(0, PI / 2, 0))
	for k in 6:                                     # monitores: so um ainda acende
		var p := Vector3(-22.75, 1.35 + 0.62 * (k / 3), -3.6 + (k % 3) * 0.85)
		l._bloco(l, p, Vector3(0.36, 0.55, 0.72), Sala.velho("escuro"))
		l._bloco(l, p + Vector3(0.19, 0, 0), Vector3(0.01, 0.42, 0.58), l._cor(Color(0.40, 0.72, 0.62), 1.6) if k == 4 else l._cor(Color(0.02, 0.03, 0.03), 0, 0.15), false)
	l._luz(l, Vector3(-21.8, 1.9, -2.7), Color(0.45, 0.85, 0.74), 1.1, 5.0)
	l._luz(l, Vector3(-19, 2.8, 1), Color(1, 0.72, 0.44), 1.1, 8.0)
	l._modelo(l, "Armario", Vector3(-22.4, 0, 3.6), Vector3(0, PI / 2, 0))
	l._modelo(l, "Armario", Vector3(-22.4, 0, 2.3), Vector3(0, PI / 2, 0))
	Pegavel.criar(self, "curativo", Vector3(-17.0, 0.03, 4.1))
	registro = l._ponto(l, Vector3(-20.4, 1.0, 0.1), "Ouvir o registro do vigia", 0.0, 3.0)
	registro.usado.connect(_ouvir_vigia)

## Quarto de crianca. A crianca nao era gente.
func _quarto() -> void:
	var mad := Sala.velho("madeira")
	l._bloco(l, Vector3(2.0, 0.28, -21.6), Vector3(2.0, 0.30, 1.1), mad)
	l._bloco(l, Vector3(2.0, 0.48, -21.6), Vector3(1.9, 0.14, 1.0), l._cor(Color(0.44, 0.40, 0.34), 0, 0.95), false)
	l._bloco(l, Vector3(2.5, 0.58, -21.6), Vector3(0.9, 0.08, 1.04), l._cor(Color(0.36, 0.13, 0.12), 0, 0.95), false, Vector3(0, 0.05, 0.04))
	l._bloco(l, Vector3(1.05, 0.75, -21.6), Vector3(0.08, 0.95, 1.1), mad)
	for s in 8:                                     # riscos fundos na cabeceira
		l._bloco(l, Vector3(1.10, 0.70 + 0.03 * sin(s * 2.0), -22.0 + s * 0.11), Vector3(0.01, 0.42, 0.014), l._cor(Color(0.02, 0.015, 0.01)), false, Vector3(0.22, 0, 0))
	for k in 12:                                    # desenhos: duas figuras, uma cresce
		var p := Vector3(5.0 + (k % 6) * 0.62, 1.95 - 0.5 * (k / 6), -22.89)
		l._bloco(l, p, Vector3(0.42, 0.32, 0.01), l._cor(Color(0.70, 0.66, 0.54)), false, Vector3(0, 0, 0.12 * sin(k * 3.0)))
		l._bloco(l, p + Vector3(-0.08, -0.02, 0.008), Vector3(0.035, 0.18, 0.004), l._cor(Color(0.48, 0.10, 0.08)), false)
		l._bola(l, p + Vector3(-0.08, 0.085, 0.008), 0.024, l._cor(Color(0.48, 0.10, 0.08)))
		var c := 0.05 + 0.018 * k
		l._bloco(l, p + Vector3(0.07, -0.11 + c / 2, 0.008), Vector3(0.045, c, 0.004), l._cor(Color(0.03, 0.03, 0.03)), false)
		l._bola(l, p + Vector3(0.07, -0.10 + c, 0.008), 0.028, l._cor(Color(0.03, 0.03, 0.03)))
	for q: Array in [["DIA 9", 0.42], ["DIA 40", 0.88], ["DIA 88", 1.36], ["DIA 131", 1.94]]:      # a altura dela, riscada no batente
		l._bloco(l, Vector3(11.88, q[1], -18.0), Vector3(0.015, 0.018, 0.60), l._cor(Color(0.86, 0.82, 0.70)), false)
		l._placa(l, tr(q[0]), Vector3(11.88, q[1] + 0.07, -17.45), 0.0022, Color(0.86, 0.82, 0.70), Vector3(0, -PI / 2, 0))
	# a jaula pequena, com a porta aberta por dentro
	for k in 7:
		l._bloco(l, Vector3(9.2 + k * 0.28, 0.55, -20.9), Vector3(0.03, 1.1, 0.03), Sala.velho("metal"), false)
		l._bloco(l, Vector3(9.15, 0.55, -20.9 - k * 0.28), Vector3(0.03, 1.1, 0.03), Sala.velho("metal"), false)
	l._bloco(l, Vector3(10.1, 1.12, -21.8), Vector3(1.95, 0.06, 1.9), Sala.velho("metal"))
	_parede(Vector3(10.1, 0.55, -21.8), Vector3(1.9, 1.1, 1.9))
	l._modelo(l, "Caixote", Vector3(6.0, 0, -20.4), Vector3(0, 0.3, 0))
	_obstaculo(6.0, -20.4, 0.7)
	l._modelo(l, "Gravador", Vector3(6.0, _topo("Caixote"), -20.4), Vector3(0, 0.2, 0))
	l._luz(l, Vector3(4.4, 2.1, -20.6), Color(1, 0.76, 0.48), 1.9, 9.0, true)
	l._bola(l, Vector3(4.4, 2.4, -20.6), 0.10, l._cor(Color(1, 0.80, 0.52), 3.0))
	l._bloco(l, Vector3(4.4, 2.85, -20.6), Vector3(0.02, 0.8, 0.02), Sala.velho("escuro"), false)
	gravacao = l._ponto(l, Vector3(6.0, _topo("Caixote") + 0.1, -20.4), "Ouvir a última gravação", 0.0, 3.0)
	gravacao.usado.connect(_ouvir_lia)

func _topo(nome: String) -> float:
	var n := Kit.modelo(nome)
	var y := 0.0
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		y = maxf(y, (m.transform * m.get_aabb()).end.y)
	n.free()
	return y

func _la_fora() -> void:
	l._bloco(l, Vector3(44, -0.16, 0), Vector3(60, 0.3, 60), Kit.material("mato"))
	for s: int in [-1, 1]:
		for k in 8:                                 # o corte na rocha por onde passavam os caminhoes
			var x := 18.0 + k * 6.0
			l._modelo(l, "pedra%d" % (1 + k % 2), Vector3(x, -0.6, s * (10.0 + 1.5 * sin(k * 2.3 + s))), Vector3(0, k * 1.7 + s, 0), _rng.randf_range(3.0, 4.6))
		_parede(Vector3(40, 5, s * 6.8), Vector3(52, 14, 0.4))
	for q: Vector3 in [Vector3(24, 1, -12), Vector3(33, 2, 11), Vector3(43, 3, -11), Vector3(52, 1, 9), Vector3(56, 2, -4), Vector3(58, 3, 4)]:
		l._modelo(l, "arvore%d" % int(q.y), Vector3(q.x, 0, q.z), Vector3(0, q.x, 0), 1.0)
	_parede(Vector3(50, 5, 0), Vector3(0.4, 14, 20))
	for k in 60:
		var q := Vector2(_rng.randf_range(16, 48), _rng.randf_range(-6.2, 6.2))
		l._modelo(l, "samambaia" if k % 3 == 0 else "capim", Vector3(q.x, 0, q.y), Vector3(0, k, 0), _rng.randf_range(0.7, 1.2))

# ---------- estado ----------

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	for q in _lascas:
		if is_instance_valid(q):
			q.queue_free()
	_lascas.clear()
	eventos.erase("saida")
	davi.controle = true
	golpes = [1 if s >= 2 else 0, 2 if s >= 4 else 0]
	for k in 2:
		_mostrar(k)
	_portao.position.y = 3.7 if s >= 6 else 0.0
	manivela.progresso = 0.0
	if s == 0:
		bicho.repor(Vector3(-6, 0, 7.6), Vector3(-6, 0, -9))
	else:
		bicho.repor(Vector3(3, 0, 0), Vector3(3, 0, -9) if s < 5 else Vector3(12, 0, 0))
	if s >= 6:
		bicho.soltar_para(Vector3(46, 0, 0), 1.6)
	elif s == 5:
		_esperar_portao()
	_religar()

func _mostrar(k: int) -> void:
	var q: Dictionary = _paredes_soltas[k]
	var abriu: bool = golpes[k] >= ALVOS[k][2]
	q.tapa.visible = not abriu
	for c: CollisionShape3D in q.tapa.find_children("*", "CollisionShape3D", true, false):
		c.set_deferred("disabled", abriu)
	q.chapa.visible = golpes[k] == 0
	q.racha.visible = golpes[k] > 0 and not abriu
	q.resto.visible = abriu
	q.luz.visible = not abriu

func _religar() -> void:
	var s: int = Missoes.passo[missao]
	chapas[0].ativo = s == 1
	chapas[1].ativo = s == 3 and golpes[1] == 0
	registro.ativo = s == 2
	gravacao.ativo = s == 4
	manivela.ativo = s == 5

func alvo(id: String) -> Vector2:
	if id != missao or Missoes.feita(id):
		return Vector2.INF
	return [Vector2(-6, 13.6), Vector2(-12.6, 0), Vector2(-20.4, 0), Vector2(6, -11.6), Vector2(6, -20), Vector2(12.6, 4.7), Vector2(36, 0)][Missoes.passo[id]]

func em_perigo() -> bool:
	return bicho.bravo()

func _chamar(k: int) -> void:
	davi._tocar(Kit.som("batida"), 0, 1.25)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.15)
	var luz: OmniLight3D = _paredes_soltas[k].luz
	create_tween().tween_property(luz, "light_energy", 1.4, 0.6).from(3.5)
	bicho.irritar(1.0)
	_dizer("bate", "Ele ouviu. Fique na frente da parede e espere ele virar as costas.", 5.0)

## A clava passou: quebra a parede da vez, ou so levanta poeira.
func _bateu(p: Vector3) -> void:
	var s: int = Missoes.passo[missao]
	var perto := clampf(1.3 - bicho.distancia(davi.global_position) / 22.0, 0.2, 1.0)
	davi.cam.tremor = maxf(davi.cam.tremor, perto)
	var q := Vector2(p.x, p.z)
	var folga := minf(minf(q.x - CURRAL.position.x, CURRAL.end.x - q.x), minf(q.y - CURRAL.position.y, CURRAL.end.y - q.y))
	if folga > 1.6:
		davi._tocar(Kit.som("impacto"), -4, 0.7)
		if s in [1, 3]:
			_dizer("longe", "Bateu no vazio. Chame ele para mais perto da parede.", 4.5)
		return
	davi._tocar(Kit.som("desaba"), 0, 1.15)
	_poeira(p, 0.6)
	for k in 2:
		var a: Array = ALVOS[k]
		var d: Vector2 = q - a[0]
		if s == [1, 3][k] and absf(d.dot(a[1])) < 1.6 and absf(d.dot(a[1].orthogonal())) < LARGO / 2 + 0.9:
			_quebrar(k)
			return

func _quebrar(k: int) -> void:
	golpes[k] += 1
	var a: Array = ALVOS[k]
	var meio := Vector3(a[0].x, 1.2, a[0].y)
	_mostrar(k)
	_poeira(meio, 1.5)
	if golpes[k] < a[2]:
		_estilhacos(meio, a[1], 7, Sala.velho("metal"))
		_religar()
		legenda.emit("Rachou. A chapa caiu: agora corra ou jogue uma pedra para chamar ele.", 6.0)
		return
	davi._tocar(Kit.som("desaba"), 5, 0.8)
	davi.cam.tremor = 1.2
	_estilhacos(meio, a[1], 18, Sala.velho("concreto"))
	Missoes.avancar(missao, [1, 3][k])
	_religar()

func _estilhacos(meio: Vector3, normal: Vector2, n: int, mat: Material) -> void:
	for i in n:
		var c := RigidBody3D.new()
		c.collision_layer = 0
		c.collision_mask = 1
		var tam := Vector3(randf_range(0.2, 0.7), randf_range(0.15, 0.5), randf_range(0.15, 0.35))
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = tam
		f.shape = b
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		m.mesh.size = tam
		m.material_override = mat
		c.add_child(f)
		c.add_child(m)
		var de := randf_range(-1.7, 1.7)
		c.position = meio + Vector3(normal.y * de - normal.x * 0.4, randf_range(-0.7, 1.1), normal.x * de - normal.y * 0.4)
		c.rotation = Vector3(randf(), randf(), randf()) * 3.0
		add_child(c)
		c.linear_velocity = Vector3(-normal.x, 0, -normal.y) * randf_range(1.0, 5.0) + Vector3(randf_range(-1, 1), randf_range(0.5, 2.5), randf_range(-1, 1))
		c.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
		_lascas.append(c)

func _poeira(p: Vector3, k: float) -> void:
	if _po == null:
		_po = GradientTexture2D.new()
		_po.fill = GradientTexture2D.FILL_RADIAL
		_po.fill_from = Vector2(0.5, 0.5)
		_po.fill_to = Vector2(1.0, 0.5)
		_po.gradient = Gradient.new()
		_po.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.34), Color(1, 1, 1, 0)])
	var m := StandardMaterial3D.new()
	m.albedo_texture = _po
	m.albedo_color = Color(0.40, 0.36, 0.30)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.8
	q.material = m
	var c := CPUParticles3D.new()
	c.mesh = q
	c.amount = int(26 * k)
	c.lifetime = 3.2
	c.one_shot = true
	c.explosiveness = 0.95
	c.direction = Vector3.UP
	c.spread = 75
	c.gravity = Vector3(0, -0.15, 0)
	c.initial_velocity_min = 0.4
	c.initial_velocity_max = 2.4 * k
	c.damping_min = 0.8
	c.damping_max = 1.4
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.5
	var g := Gradient.new()
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	c.color_ramp = g
	c.position = Vector3(p.x, 0.9, p.z)
	add_child(c)
	c.emitting = true
	_lascas.append(c)

func _ouvir_vigia() -> void:
	if not Missoes.avancar(missao, 2):
		return
	davi._tocar(Kit.som("vigia_jaulas"), 0, 1)
	abrigar(Vector2(-17.5, 1.5))
	_religar()
	legenda.emit("[registro] — As jaulas abriram sozinhas. Todas. Com o cartão da doutora Lia.", 6.5)

func _ouvir_lia() -> void:
	if not Missoes.avancar(missao, 4):
		return
	abrigar(Vector2(6, -17.5))
	_religar()
	_esperar_portao()
	var esta := _cena
	davi._tocar(Kit.som("lia_soltei"), 0, 1)
	legenda.emit("[gravação] — Fui eu. Soltei todos. Ninguém ia dar pela falta de um só.", 6.0)
	await _esperar(6.4)
	if esta != _cena or not is_inside_tree():
		return
	davi._tocar(Kit.som("lia_casaco"), 0, 1)
	legenda.emit("[gravação] — Ela ainda cabia dentro do meu casaco.", 5.0)

## Ele ja cansou de bater. Fica de frente para o portao, cheirando o ar de fora.
func _esperar_portao() -> void:
	bicho.soltar_para(Vector3(8.6, 0, 0), 1.2)

func _abrir_portao() -> void:
	if not Missoes.avancar(missao, 5):
		return
	manivela.ativo = false
	davi._tocar(Kit.som("corrente"), 2, 0.7)
	var esta := _cena
	var tw := create_tween()
	tw.tween_property(_portao, "position:y", 3.7, 3.5).set_trans(Tween.TRANS_SINE)
	legenda.emit("O portão abriu. Deixe ele passar.", 5.0)
	await _esperar(3.6)
	if esta != _cena or not is_inside_tree():
		return
	bicho.falar("ronco", 2)
	bicho.soltar_para(Vector3(46, 0, 0), 1.6)

func _sair() -> void:
	eventos["saida"] = true
	Missoes.avancar(missao, 6)
	Missoes.achar("cheia")
	legenda.emit("Ele não olhou para trás.", 4.0)
	await _esperar(4.5)
	davi._tocar(Kit.som("radio_lia"), -4, 1)
	legenda.emit("O rádio nunca pegou tão bem. A voz vem do alto da montanha.", 6.0)
	await _esperar(6.5)
	davi._tocar(Kit.som("che_trovao"), -8, 1)
	legenda.emit("Começou a chover forte. A estrada já virou um rio.", 4.5)
	await _esperar(4.8)
	eventos["fim"] = true
	terminou.emit()

# ---------- quadro a quadro ----------

func _process(_dt: float) -> void:
	for i in _lamp.size():
		_lamp[i].light_energy = 2.2 * (0.35 if sin(_t * 1.1 + i * 2.4) > 0.97 or sin(_t * 27.0 + i) > 0.99 else 1.0)

func _physics_process(dt: float) -> void:
	_t += dt
	if davi.morto or eventos.has("saida"):
		return
	var p := davi.global_position
	match Missoes.passo[missao]:
		0:
			if _t > 1.6 and not eventos.has("batida"):
				eventos["batida"] = true
				bicho.golpe_solto()
			if _t > 3.6 and not eventos.has("afasta"):       # sai da frente do rombo
				eventos["afasta"] = true
				bicho._pasto = 12.0
				bicho.ir(Vector3(4, 0, -1), 1.3)
			if _t > 4.0:
				_dizer("rombo", "A parede cedeu num canto. Agachado, dá para passar.", 5.0)
			if p.z < 12.0:
				Missoes.avancar(missao, 0)
				abrigar(Vector2(-6, 15.4))
				_religar()
		1:
			_dizer("preso", "Preso há anos. Quando se assusta, vira as costas e bate com a cauda.", 6.0)
		6:
			if p.x > 25.0:
				_sair()
