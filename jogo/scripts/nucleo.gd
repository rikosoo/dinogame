class_name Nucleo
extends Subsolo
## Missao 19, A Voz de Davi. O nivel -2: a quarta criatura chama com a voz dele, e so outra voz a tira do lugar.
## Grava-se a fala dela, usa-se a fita de isca, e a mesma fita abre a porta que so aceita Davi.

const SALAS := {
	"entrada": [Rect2i(-4, 30, 8, 7), 3.2], "galeria": [Rect2i(-12, 9, 24, 20), 4.8], "lab_o": [Rect2i(-20, 16, 7, 9), 3.2], "lab_l": [Rect2i(13, 16, 7, 9), 3.2],
	"arquivo": [Rect2i(-7, -2, 14, 10), 3.2], "reator": [Rect2i(-15, -27, 30, 24), 7.0], "sala_o": [Rect2i(-23, -20, 7, 8), 3.2], "sala_l": [Rect2i(16, -13, 7, 8), 3.2],
	"nucleo": [Rect2i(-8, -42, 16, 14), 5.4]}
const VAOS: Array[Rect2i] = [Rect2i(-1, 29, 2, 1), Rect2i(-1, 8, 2, 1), Rect2i(-1, -3, 2, 1), Rect2i(-2, -28, 4, 1), Rect2i(-13, 19, 1, 3), Rect2i(12, 19, 1, 3), Rect2i(-16, -17, 1, 3), Rect2i(15, -10, 1, 3)]
const INICIO := Vector2(0, 34.5)
const ARQUIVO := Vector2(0, 2.0)
const GUARDA := Vector3(0, 0, 10.6)                   # onde ela espera, na frente da porta
const FUNDO := Vector3(9, 0, -23)
const PORTA := Vector3(0, 0, -27.5)
const VOZ_PERTO := 5.5                                # a que distancia a porta escuta a fita
const ABRE := 5.0
const REGRA := "Ela usa a sua voz. Responda com uma fita, nunca com a boca."

var ela := Quarta.new()
var pontos_ronda: Array[Vector3] = [Vector3(-1.6, 0, 10.2), Vector3(1.6, 0, 10.2), Vector3(0, 0, 12.4), Vector3(-2.4, 0, 11.4)]
const RONDA2: Array[Vector3] = [Vector3(-9, 0, -8), Vector3(9, 0, -7), Vector3(11.5, 0, -15), Vector3(9, 0, -23), Vector3(0, 0, -23.5), Vector3(-9, 0, -23), Vector3(-12, 0, -15), Vector3(0, 0, -7), Vector3(-19, 0, -16), Vector3(19, 0, -9)]
var bobina: Ponto
var falar_nome: Ponto
var painel: Ponto
var _lamina1: Node3D                                  # entre a galeria e o arquivo
var _lamina2: Node3D                                  # do arquivo para o reator
var _folhas: Array[Node3D] = []
var _luz_porta: MeshInstance3D
var _abrindo := -1.0
var _aberta := false
var _tensao: AudioStreamPlayer
var _coluna: Array[StandardMaterial3D] = []
var _rolos: Array[Node3D] = []
var _tocando := false
var _zumbido: AudioStreamPlayer3D
var _alavancas: Array[Node3D] = []

func _mais_lugares() -> void:                         # a missao 20 continua o predio daqui
	pass

func piso(_p: Vector3) -> Array:
	return ["Piso", 1.0]

func _init() -> void:
	numero = 19
	missao = "voz"
	seguro = INICIO
	salas = SALAS
	vaos = VAOS
	proibido = [VAOS[0], VAOS[1], VAOS[2], VAOS[3], SALAS.entrada[0], SALAS.arquivo[0], SALAS.nucleo[0]]
	grande = 3
	teto = 7.4

func _ready() -> void:
	_rng.seed = 1919
	_ambiente()
	_amb.ambient_light_color = Color(0.40, 0.42, 0.48)
	_amb.ambient_light_energy = 0.75
	_montar_pecas()
	_predio()
	_grade_dela()
	_a_entrada()
	_a_galeria()
	_o_arquivo()
	_o_reator()
	_o_nucleo()
	_mais_lugares()
	_criar_davi(seguro, 0)
	davi._facho.light_volumetric_fog_energy = 0.6
	add_child(ela)
	ela.iniciar("imitadora", altura, davi.cam, 1.12)
	ela.preparar(self)
	ela.sentido = Nivel.sente()
	ela.regra = REGRA
	ela.rapidez = Nivel.rapidez()
	ela.disse.connect(func(s: String) -> void:
		if not _falando:
			legenda.emit(s, 4.0))
	ela.desprezou.connect(func() -> void: _dizer("pedra", "Ela não vai atrás de pedra nem de máquina. Só de voz.", 4.5))
	Ruido.distracao.connect(_fita_na_porta)
	Kit.fonte(self, "ambiente_loop", -10).play()
	_zumbido = Kit.fonte3d(self, 40, -6)
	_zumbido.position = Vector3(0, 2, -15)
	_zumbido.stream = Kit.som("central_loop")
	_zumbido.play()
	_tensao = Kit.fonte(self, "perseguicao_loop", -60)
	_tensao.play()
	Missoes.achar(missao)
	Missoes.seguida = missao
	repor()
	davi.global_position = _em(seguro, 0.05)          # quem ja passou da galeria comeca no arquivo
	davi.reset_physics_interpolation()

# ---------- lugares ----------

func _corpo(p: Vector2, giro: float, quem := "Bento", jaleco := true, sentado := false) -> void:
	Restos.corpo(l, Vector3(p.x, 0, p.y), giro, quem, jaleco, sentado)

func _lamina(z: float) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(0, 0, z)
	l.add_child(n)
	l._bloco(n, Vector3(0, 1.25, 0), Vector3(2.0, 2.5, 0.22), Sala.velho("metal"))
	for s: float in [-1.0, 1.0]:
		for y: float in [0.5, 1.25, 2.0]:
			l._bloco(n, Vector3(0, y, s * 0.13), Vector3(1.9, 0.10, 0.05), Sala.velho("escuro"), false)
	return n

func _a_entrada() -> void:
	_lampada(Vector3(-2.8, 2.7, 33), Color(1.0, 0.24, 0.14), 1.5, 7.0, true)
	l._luz(l, Vector3(1.5, 2.6, 31.4), Color(0.70, 0.80, 0.90), 0.9, 5.0)
	_corpo(Vector2(2.5, 32.6), 2.3)
	l._luz(l, Vector3(2.0, 1.6, 32.4), Color(1.0, 0.86, 0.70), 0.8, 3.6)
	Restos.rastro(l, [Vector2(2.0, 31.8), Vector2(0.2, 29.6), Vector2(-0.8, 25), Vector2(-5.5, 21.6), Vector2(-15, 20.6)], altura)
	Pegavel.criar(self, "gravador", Vector3(1.5, 0.04, 32.0), Vector3(0, 0.6, 0))
	Pegavel.criar(self, "curativo", Vector3(-3.3, 0.03, 35.6))
	_nome_de("NÍVEL −2", Vector3(0, 2.85, 30.02), 0.0, Color(0.90, 0.30, 0.20), 0.006)

func _a_galeria() -> void:
	var conc := Sala.velho("concreto")
	for x: float in [-6.0, 6.0]:
		for z: float in [14.0, 24.0]:
			_caixa_de(Vector3(x, 2.4, z), Vector3(0.9, 4.8, 0.9), conc)
	_movel("Bancada", Vector3(0, 0, 19.0), Vector3(2.4, 1.0, 0.9), 0.0)
	_movel("Bancada", Vector3(0, 0, 23.6), Vector3(2.4, 1.0, 0.9), 0.15)
	_movel("Bancada", Vector3(-3.6, 0, 16.0), Vector3(2.4, 1.0, 0.9), PI / 2)
	_movel("Bancada", Vector3(3.6, 0, 16.0), Vector3(2.4, 1.0, 0.9), PI / 2)
	_movel("Armario", Vector3(-11.6, 0, 12.0), Vector3(0.9, 2.0, 0.5), PI / 2)
	_movel("Barril", Vector3(11.4, 0, 27.8), Vector3(0.6, 0.92, 0.6))
	for k in 6:                                       # espelhos quebrados: ela treinava a voz diante deles
		var z := 11.0 + k * 3.0
		var vid := l._cor(Color(0.26, 0.32, 0.36), 0.0, 0.08)
		vid.metallic = 0.7
		for s: float in [-1.0, 1.0]:
			if absf(z - 20.5) < 2.4:
				continue
			l._bloco(l, Vector3(s * 11.93, 1.9, z), Vector3(0.05, 1.5, 1.9), vid, false, Vector3(0.02 * sin(k * 3.0), 0, 0))
	_lampada(Vector3(0, 4.2, 25.5), Color(0.66, 0.78, 0.92), 1.4, 10.0, true, true)
	_lampada(Vector3(0, 3.1, 9.4), Color(1.0, 0.20, 0.12), 1.8, 7.5, true)
	_nome_de("ARQUIVO", Vector3(0, 2.75, 9.02), 0.0)
	_lamina1 = _lamina(8.5)
	for s: float in [-1.0, 1.0]:                      # os dois quartos de lado, bons para largar a fita
		var x := s * 16.5
		_movel("Mesa", Vector3(x + s * 1.6, 0, 24.2), Vector3(1.8, 0.95, 0.8), PI)
		_movel("Armario", Vector3(x + s * 2.9, 0, 18.0), Vector3(0.9, 2.0, 0.5), -s * PI / 2)
		_lampada(Vector3(x, 2.7, 20.5), Color(1.0, 0.70, 0.40), 1.2, 7.0)
	_corpo(Vector2(-17.0, 18.4), 0.6, "Nilda")
	_corpo(Vector2(17.4, 17.4), -0.9, "Bento", false)
	Restos.sangue(l, Vector3(7.8, 0, 13.4), 2.4, 1.0)
	Pegavel.criar(self, "pedra", Vector3(3.0, 0.03, 27.0))
	Pegavel.criar(self, "pedra", Vector3(-9.0, 0.03, 26.0))

func _o_arquivo() -> void:
	var mad := Sala.velho("madeira")
	for k in 4:                                       # estantes de bobinas
		for s: float in [-1.0, 1.0]:
			var p := Vector3(s * 5.9, 1.05, -1.0 + k * 2.3)
			_caixa_de(p, Vector3(0.7, 2.1, 1.7), Sala.velho("metal"))
			for q in 6:
				l._roda(l, Vector3(s * 5.5, 0.55 + 0.62 * (q / 3), p.z - 0.5 + 0.5 * (q % 3)), 0.17, 0.05, l._cor(Color(0.24, 0.15, 0.09), 0.0, 0.5)).rotation.z = PI / 2 - s * 0.15
	l._bloco(l, Vector3(0, 0.74, 4.6), Vector3(2.2, 0.08, 1.0), mad)
	for x: float in [-0.95, 0.95]:
		l._bloco(l, Vector3(x, 0.36, 4.6), Vector3(0.1, 0.72, 0.8), mad)
	l._bloco(l, Vector3(0.2, 0.95, 4.6), Vector3(0.8, 0.34, 0.5), Sala.velho("escuro"), false)
	for s: float in [-0.19, 0.19]:
		var r := Node3D.new()
		r.position = Vector3(0.2 + s, 1.14, 4.6)
		l.add_child(r)
		l._roda(r, Vector3.ZERO, 0.16, 0.03, l._cor(Color(0.20, 0.13, 0.08), 0.0, 0.4))
		for k in 3:
			l._bloco(r, Vector3(cos(TAU * k / 3) * 0.08, 0.02, sin(TAU * k / 3) * 0.08), Vector3(0.09, 0.01, 0.025), Sala.velho("metal"), false, Vector3(0, -TAU * k / 3, 0))
		_rolos.append(r)
	l._placa(l, "LIA", Vector3(0.2, 0.95, 4.86), 0.0016, Color(0.90, 0.82, 0.60))
	l._cadeira(l, Vector3(0.2, 0, 5.7), PI, 0.0)
	# o canto onde ela dormiu tres noites
	l._bloco(l, Vector3(-4.0, 0.06, 0.2), Vector3(0.9, 0.10, 1.9), l._cor(Color(0.20, 0.24, 0.22), 0, 1.0), false)
	l._bloco(l, Vector3(-4.0, 0.14, -0.4), Vector3(0.5, 0.10, 0.35), l._cor(Color(0.42, 0.40, 0.34), 0, 1.0), false)
	l._modelo(l, "Grade", Vector3(3.2, 0, -1.94))
	l._bloco(l, Vector3(3.2, 1.2, -1.99), Vector3(1.9, 2.3, 0.02), l._cor(Color(0.004, 0.004, 0.006)), false)
	_lampada(Vector3(0.6, 2.7, 4.4), Color(1.0, 0.76, 0.48), 2.0, 8.5, true)
	bobina = l._ponto(l, Vector3(0.2, 1.1, 4.7), "Ouvir a bobina de Lia", 0.0, 2.0)
	bobina.usado.connect(_ouvir_lia)
	Pegavel.criar(self, "gravador", Vector3(-1.8, 0.04, 2.6), Vector3(0, -0.5, 0))
	Pegavel.criar(self, "curativo", Vector3(4.4, 0.03, 1.0))
	_lamina2 = _lamina(-2.5)

func _o_reator() -> void:
	var met := Sala.velho("metal")
	var conc := Sala.velho("concreto")
	# a coluna do meio: o radio gigante que levava a voz para as antenas
	l._roda(l, Vector3(0, 0.5, -15), 3.6, 1.0, conc)
	_parede(Vector3(0, 2, -15), Vector3(5.8, 4, 5.8))
	_parede(Vector3(0, 2, -15), Vector3(5.8, 4, 5.8), PI / 4)
	_ocupar(0, -15, 3.2, 3.2)
	l._roda(l, Vector3(0, 4.0, -15), 1.6, 6.0, met)
	for k in 5:
		var m := l._cor(Color(0.95, 0.30, 0.16), 1.2)
		l._roda(l, Vector3(0, 1.7 + k * 1.05, -15), 1.95, 0.16, m)
		_coluna.append(m)
	for k in 8:
		var a := TAU * k / 8
		l._bloco(l, Vector3(cos(a) * 2.7, 1.5, -15 + sin(a) * 2.7), Vector3(0.5, 1.0, 0.5), Sala.velho("escuro"), false, Vector3(0, -a, 0))
	l._luz(l, Vector3(0, 3.4, -11.2), Color(1.0, 0.36, 0.20), 2.2, 11.0, true)
	l._luz(l, Vector3(0, 3.4, -18.8), Color(1.0, 0.36, 0.20), 2.2, 11.0)
	for q: Vector2 in [Vector2(-10, -11), Vector2(10, -19.5), Vector2(-10, -20), Vector2(9.5, -11.5)]:
		_caixa_de(Vector3(q.x, 0.9, q.y), Vector3(2.4, 1.8, 1.2), met)
	_movel("Barril", Vector3(-14.4, 0, -25.8), Vector3(0.6, 0.92, 0.6))
	_movel("Caixote", Vector3(14.2, 0, -4.2), Vector3(0.8, 0.8, 0.8), 0.3)
	_lampada(Vector3(-14.4, 3.0, -6), Color(0.60, 0.74, 0.92), 1.3, 9.0, false, true)
	_lampada(Vector3(14.4, 3.0, -24), Color(0.60, 0.74, 0.92), 1.3, 9.0)
	for s: float in [-1.0, 1.0]:
		var c := Vector2(-19.5, -16) if s < 0 else Vector2(19.5, -9)
		_movel("Mesa", Vector3(c.x + s * 1.4, 0, c.y - 3.4), Vector3(1.8, 0.95, 0.8), 0.0)
		_lampada(Vector3(c.x, 2.7, c.y), Color(1.0, 0.70, 0.40), 1.2, 7.0)
	_corpo(Vector2(20.6, -6.6), 2.0, "Nilda")
	_corpo(Vector2(-21.4, -13.4), 0.4)
	_corpo(Vector2(4.6, -25.4), 1.2, "Bento", true, true)
	Restos.rastro(l, [Vector2(4.4, -24.8), Vector2(6.8, -18), Vector2(7, -10), Vector2(15.4, -8.6), Vector2(19.8, -7.4)], altura)
	Pegavel.criar(self, "gravador", Vector3(18.4, 0.04, -7.4), Vector3(0, 0.9, 0))
	Pegavel.criar(self, "curativo", Vector3(-18.0, 0.03, -18.4))
	# a porta do Nucleo
	for s: float in [-1.0, 1.0]:
		var f := Node3D.new()
		f.position = Vector3(s, 0, PORTA.z)
		l.add_child(f)
		l._bloco(f, Vector3(0, 1.5, 0), Vector3(2.0, 3.0, 0.34), met)
		for y: float in [0.6, 1.5, 2.4]:
			l._bloco(f, Vector3(0, y, 0.19), Vector3(1.9, 0.16, 0.06), Sala.velho("escuro"), false)
		l._bloco(f, Vector3(-s * 0.9, 1.5, 0.19), Vector3(0.14, 2.9, 0.07), Sala.velho("amarelo"), false)
		_folhas.append(f)
	_nome_de("SÓ PESSOAL AUTORIZADO", Vector3(0, 3.8, -26.98), 0.0, Color(0.90, 0.30, 0.20), 0.006)
	_luz_porta = l._bola(l, Vector3(0, 3.35, -26.94), 0.11, l._cor(Color(1, 0.2, 0.1), 3.0))
	l._modelo(l, "Painel", Vector3(2.6, 0, -26.95))
	falar_nome = l._ponto(l, Vector3(2.6, 1.3, -26.7), "Dizer o seu nome", 0.0, 1.8)
	falar_nome.usado.connect(_dizer_o_nome)

func _o_nucleo() -> void:
	var met := Sala.velho("metal")
	var esc := Sala.velho("escuro")
	_nome_de("NÚCLEO", Vector3(0, 4.3, -41.98), 0.0, Color(0.90, 0.80, 0.60), 0.012)
	l._bloco(l, Vector3(0, 0.55, -38.6), Vector3(9.0, 1.1, 1.3), met)
	l._bloco(l, Vector3(0, 1.18, -38.5), Vector3(8.8, 0.10, 1.2), esc, false, Vector3(0.18, 0, 0))
	for q: Array in [[-3.0, "ENERGIA", Color(1.0, 0.62, 0.18)], [0.0, "TRANSMISSÃO", Color(0.95, 0.30, 0.16)], [3.0, "SAÍDA DE CARGA", Color(0.42, 0.75, 1.0)]]:
		var alav := Node3D.new()
		alav.position = Vector3(q[0], 1.2, -38.6)
		alav.rotation.x = -0.35
		l.add_child(alav)
		l._bloco(alav, Vector3(0, 0.22, 0), Vector3(0.16, 0.44, 0.10), Sala.velho("amarelo"), false)
		l._bola(alav, Vector3(0, 0.48, 0), 0.08, l._cor(q[2], 1.6))
		_alavancas.append(alav)
		_nome_de(q[1], Vector3(q[0], 2.35, -41.98), 0.0, q[2], 0.0040)
		l._luz(l, Vector3(q[0], 2.0, -37.6), q[2], 1.1, 5.0)
		for k in 6:
			l._bloco(l, Vector3(q[0] - 1.0 + (k % 3) * 1.0, 3.0 + 0.6 * (k / 3), -41.9), Vector3(0.85, 0.5, 0.12), l._cor(Color(0.10, 0.16, 0.17), 0.25 if k % 2 else 0.05, 0.2), false)
	_corpo(Vector2(-5.4, -36.0), -0.6, "Bento", true, true)
	_lampada(Vector3(0, 4.6, -33), Color(0.80, 0.84, 0.90), 1.6, 11.0, true)
	painel = l._ponto(l, Vector3(0, 1.3, -37.6), "Olhar os controles", 0.0, 2.2)
	painel.usado.connect(_fim)

# ---------- estado ----------

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	if s >= 6:
		seguro = Vector2(0, -31)
	elif s >= 3 and seguro.y > 9:
		seguro = ARQUIVO
	_falando = false
	_abrindo = -1.0
	_tocando = false
	eventos.erase("saida")
	_lamina1.position.y = 2.55 if s < 3 else 0.0
	_lamina2.position.y = 2.55 if s >= 4 else 0.0
	_aberta = s == 5                                 # morreu com a porta abrindo: continua aberta
	_mostrar_porta(1.0 if _aberta else 0.0)
	_por_ela(s)
	_acertar()

func _por_ela(s: int) -> void:
	ela.profundo = false
	if s < 3:
		ela.ronda = pontos_ronda
		ela.cada = Vector2(9, 13)
		ela.recolher(GUARDA)
		ela._rondar()
	else:
		ela.ronda = RONDA2
		ela.cada = Vector2(11, 18)
		ela.recolher(FUNDO)
		ela.profundo = s >= 6 or s == 3

func _acertar() -> void:
	var s: int = Missoes.passo[missao]
	bobina.ativo = s >= 3 and s < 6 and not _tocando
	falar_nome.ativo = s in [4, 5] and _abrindo < 0 and not _aberta
	painel.ativo = s == 6 and not _falando

func _mostrar_porta(k: float) -> void:
	for i in 2:
		_folhas[i].position.x = (1.0 if i else -1.0) * (1.0 + 2.02 * k)
	_luz_porta.material_override = l._cor(Color(0.25, 1.0, 0.45) if k > 0 else Color(1, 0.2, 0.1), 3.0)

func alvo(id: String) -> Vector2:
	if id != missao or Missoes.feita(id):
		return Vector2.INF
	match Missoes.passo[id]:
		0: return Vector2(1.5, 32.0)
		1: return Vector2.INF
		2: return Vector2(0, 8)
		3: return Vector2(0.2, 4.7)
		4, 5: return Vector2(0, -26)
	return Vector2(0, -37.6)

func em_perigo() -> bool:
	return ela.estado == Imitadora.CACA

# ---------- acoes ----------

func _ouvir_lia() -> void:
	if _tocando:
		return
	_tocando = true
	_acertar()
	davi._tocar(Kit.som("clique"), -4, 0.8)
	var primeira: bool = Missoes.passo[missao] == 3
	if primeira:
		if not await _conversa([
			["lia_n1", "[Lia] — Terceira noite presa aqui. O rádio ainda funciona.", 4.8],
			["lia_n2", "[Lia] — Ontem chamei, e dois homens desceram para me buscar.", 5.0],
			["lia_n3", "[Lia] — Ela ouviu tudo pela grade. Só eu voltei.", 4.6],
			["lia_n4", "[Lia] — Hoje ela chamou igual a mim. E desceu mais gente.", 5.0],
			["lia_n5", "[Lia] — Ela não mente. Só aprendeu que chamar funciona.", 5.0]]):
			return
	if not await _conversa([["lia_chama", "[Lia] — Socorro. Tem alguém aí? Eu estou aqui embaixo.", 5.0]]):
		return
	Mochila.fita = "lia_chama"
	Mochila.mudou.emit()
	davi._tocar(Kit.som("clique"), -4, 1.2)
	if primeira:
		if not await _conversa([["", "DAVI — A frase era dela. Por isso nunca mudou.", 3.8]]):
			return
		Missoes.avancar(missao, 3)
		_porta_som(_lamina2.position)
		create_tween().tween_property(_lamina2, "position:y", 2.55, 2.0).set_trans(Tween.TRANS_SINE)
		_por_ela(4)
		abrigar(ARQUIVO)
	_tocando = false
	_acertar()
	legenda.emit("Gravado: a voz de Lia. Uma voz nova engana por mais tempo.", 4.5)

## A porta escuta: uma fita com o nome dele serve.
func _fita_na_porta(pos: Vector3, _alcance: float, som: String) -> void:
	if som == "davi_imitado" and falar_nome.ativo and Vector2(pos.x - PORTA.x, pos.z - PORTA.z).length() < VOZ_PERTO:
		_abrir_porta("A porta aceitou a voz dela.")

func _dizer_o_nome() -> void:
	davi._tocar(Kit.som("davi_nome"), -2, 1)
	Ruido.emitir(davi.global_position, 60)
	ela.susto = 1.0
	ela.ouvir(davi.global_position, 60)
	_abrir_porta("Ela ouviu você. Corra!")

func _abrir_porta(texto: String) -> void:
	Missoes.avancar(missao, 4)
	_abrindo = 0.0
	_acertar()
	davi._tocar(Kit.som("porta_reconhece"), -2, 1)
	_porta_som(PORTA)
	legenda.emit(tr("[porta] — Davi Moura. Voz reconhecida.") + "\n" + tr(texto), 4.5)

func _entrou() -> void:
	Missoes.avancar(missao, 5)
	ela.recolher(FUNDO)
	ela.profundo = true
	_aberta = false
	_abrindo = -1.0
	_porta_som(PORTA)
	create_tween().tween_method(_mostrar_porta, 1.0, 0.0, 0.7)
	abrigar(Vector2(0, -31))
	_acertar()
	await _conversa([
		["davi_imitado", "— Davi Moura.", 3.4],
		["", "DAVI — Ela não sabe o que está dizendo.", 3.6],
		["", "DAVI — Só sabe que, quando chama, alguém vem.", 4.0]])
	_acertar()

func _fim() -> void:
	if _falando:
		return
	_falando = true
	_acertar()
	eventos["saida"] = true
	if not await _conversa([
		["", "DAVI — Energia. Transmissão. Saída de carga.", 4.0],
		["", "DAVI — Desligar tudo, contar ao mundo ou levar ela daqui.", 4.8],
		["radio_lia", "[rádio] — Davi. Eu estou aqui embaixo. Vem me buscar.", 4.8],
		["", "DAVI — Eu vim, Lia. Agora eu escolho.", 4.0]]):
		return
	Missoes.avancar(missao, 6)
	eventos["fim"] = true
	terminou.emit()

# ---------- a cada quadro ----------

func _physics_process(dt: float) -> void:
	_t += dt
	_piscar()
	for i in _coluna.size():                          # a transmissao pulsa coluna acima
		_coluna[i].emission_energy_multiplier = 0.4 + 2.6 * maxf(0.0, sin(_t * 2.4 - i * 0.8))
	if _tocando:
		for r in _rolos:
			r.rotation.y -= dt * 2.4
	var s: int = Missoes.passo[missao]
	var p := davi.global_position
	var onde := sala_de(p)
	if s == 0 and Mochila.tem("gravador"):
		Missoes.avancar(missao, 0)
		guardar()
		s = 1
		_acertar()
	if s == 1 and not davi.morto:
		if onde == "galeria" or _t > 6.0:
			_dizer("grava", "É a sua voz. Quando ela falar, aperte G para gravar.", 5.0)
		if Mochila.fita == "davi_imitado":
			Missoes.avancar(missao, 1)
			guardar()
			legenda.emit("Escolha o gravador (3) e largue num quarto do lado.\nEla vai atrás da voz. Aí você passa.", 6.5)
	elif s == 2 and p.z < 7.4 and not davi.morto:
		Missoes.avancar(missao, 2)
		_porta_som(_lamina1.position)
		create_tween().tween_property(_lamina1, "position:y", 0.0, 0.5)
		_por_ela(3)
		abrigar(ARQUIVO)
		_acertar()
		legenda.emit("A porta caiu atrás de você. Aqui ela não entra.", 4.0)
	elif s == 4 and onde == "reator":
		_dizer("reator", "A porta do Núcleo só aceita a sua voz. Ela também tem a sua voz.\nGrave de novo e toque a fita na frente da porta.", 7.0)
	if _abrindo >= 0 and not _aberta:
		_abrindo += dt
		_mostrar_porta(clampf(_abrindo / ABRE, 0.01, 1.0))
		if _abrindo >= ABRE:
			_aberta = true
	if s == 5 and p.z < -28.9 and not davi.morto:
		_entrou()
	var perto := clampf(1.0 - (ela.distancia(p) - 1.5) / 9.0, 0, 1) if ela.estado != Imitadora.DORME else 0.0
	var quer := 0.0 if davi.morto else 0.7 if em_perigo() else 0.24 * perto
	_tensao.volume_db = linear_to_db(maxf(0.001, lerpf(db_to_linear(_tensao.volume_db), quer, 1.0 - exp(-2.5 * dt))))
