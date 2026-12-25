class_name Vespera
extends Bairro
## Secundaria Antes do Silencio: a ultima noite da cidade, por tres fitas. Um lampiao a querosene afasta o
## Dilofossauro dentro dos predios e chama o T. rex na rua. O hospital conta por que a cidade ouviu Lia;
## a escola, quem decidiu nao avisar a Genesis. Enquanto a fita toca, quem fala aparece em volta da luz.

const COMECO := Vector2(0, 30)
const HOSPITAL := Rect2(-62, -14, 26, 28)
const ESCOLA := Rect2(36, -14, 26, 28)
const PORTA_H := Vector2(-36, 4)
const PORTA_E := Vector2(36, -4)
const AMBULANCIA := Vector2(-2.6, 15)
const BALCAO := Vector2(-43.2, 2)
const PILHAS := Vector2(-59.4, -10.6)
const CASACO := Vector2(-60.6, 10)
const SALA3 := Vector2(46, 7)
const MESA := Vector2(54, 6.5)
const FONE := Vector2(46.3, 3.4)
const RONDA := [[-28, 0], [0, 0], [0, -52], [0, 0], [28, 0], [0, 0], [0, -52], [0, 0]]
const RONDA_H := [[-50, -6], [-56, 1], [-52, 9], [-41, 9], [-40, -8]]
const RONDA_E := [[41, -11], [52, -7], [41, -8], [41, 11]]
const REGRA := "Na rua, a luz do lampião chama o T. rex.\nApague-a antes de sair e atravesse quando ele estiver longe."
const REGRA_D := "O Dilofossauro não entra na luz do lampião.\nFique perto dele, e não deixe o querosene acabar."
const DURA := 210.0                              # segundos de querosene
const OUVE := 9.0                                # a que distancia ainda se escuta a fita
const TOME := 4                                  # a cadeira de quem nao levantou a mao
## quem fala (indice em ecos), som, texto
const FITAS := {
	"febre": [[0, "ves_celina1", "[fita] — Dia onze, nove da noite. Doze leitos, a mesma febre. A Gênesis mandou escrever gripe."],
		[0, "ves_celina2", "[fita] — Uma moça de lá me ligou. Daqui a três dias as luzes vão cair. Perguntei se seria acidente. Ela disse que..."]],
	"resto": [[0, "ves_celina3", "[fita] — ...ela disse que não."],
		[0, "ves_celina4", "[fita] — Se eu contar à Gênesis, eles impedem. E os meus doze ficam aqui para sempre."],
		[0, "ves_celina5", "[fita] — Não decido isso sozinha. Reunião às onze, na escola, sala três. A chave está no meu casaco."]],
	"voto": [[1, "ves_abel1", "ABEL — Onze e dez da noite. Somos cinco. Amanhã a moça liga para todos, e às duas a cidade sai."],
		[1, "ves_abel2", "ABEL — Falta decidir uma coisa. Alguém avisa a Gênesis?"],
		[2, "ves_rute", "RUTE — Tem gente nossa trabalhando lá dentro, Abel."],
		[0, "ves_celina6", "CELINA — E tem doze no meu hospital que eles adoeceram."],
		[1, "ves_abel3", "ABEL — Quem vota por calar, levante a mão."],
		[3, "ves_dalva", "DALVA — E você? A sua mão está na mesa."],
		[1, "ves_abel4", "ABEL — Quatro bastam. Ninguém avisa. Apague a fita, Celina."]],
	"tome": [[5, "ves_tome1", "[fita] — Meu irmão está de turno na Gênesis esta semana."],
		[5, "ves_tome2", "[fita] — O telefone fica na parede, do lado da porta. Eu tirei do gancho."],
		[5, "ves_tome3", "[fita] — Tocou três vezes. Quando atenderam, eu desliguei."],
		[5, "ves_tome4", "[fita] — Eles votaram com a mão. Eu votei assim."]]}
const CADEIRAS := ["Um estetoscópio. É a cadeira da doutora, e ela votou.", "Giz e uma lista de chamada. Foi ele quem contou os votos.", "As chaves de um ônibus. Ela falou, e depois levantou a mão.", "Um fone de telefonista. Ela viu quem não votou."]

var dono: Dono
var bichos: Array[Espreita] = []                 # hospital, escola
var lampiao: Ponto
var apoios: Array[Ponto] = []                    # onde ele pode ficar: balcao, mesa do meio
var galoes: Array[Ponto] = []
var toca: Ponto                                  # o gravador, no balcao
var toca2: Ponto                                 # o gravador, na sala 3
var pilhas: Ponto
var casaco: Ponto
var porta: Ponto
var cadeiras: Array[Ponto] = []
var levar: Ponto
var volta: Ponto
var ecos: Array[Vulto] = []
var na_mao := false
var aceso := false
var oleo := 1.0
var tocando := ""
var _onde := 0                                   # em que apoio esta: -1 na ambulancia
var _maca: Node3D                                # o lugar dele na ambulancia
var _luz: OmniLight3D
var _chama: Node3D
var _folha: Node3D
var _tranca: StaticBody3D
var _falante: AudioStreamPlayer3D
var _peles: Array[ShaderMaterial] = []
var _quem := -1
var _maos := 0.0
var _braco := {}                                 # a pose do braco de cada um, antes de levantar
var _erguem := false
var _coracao: AudioStreamPlayer
var _bate := 0.0

func piso(p: Vector3) -> Array:
	return ["Madeira" if p.x > 0 else "Concreto", 1.0] if dentro(p) else ["Concreto", 1.0]

func dentro(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	return HOSPITAL.has_point(q) or ESCOLA.has_point(q)

func abrigado(p: Vector3) -> bool:
	return dentro(p) or p.z > 11.0

func _ready() -> void:
	numero = 23
	missao = "antes"
	meia = 80.0
	z_sul = 60.0
	z_norte = -90.0
	seguro = COMECO
	ruas = [Rect2(-36, -7, 72, 14), Rect2(-6.5, -60, 13, 62)]
	_rng.seed = 311
	_entardecer(1.0)
	_asfalto(0.0, Vector4(500, 500, 510, 510))
	_fechar(4.0)
	_montar_pecas()
	_quarteiroes()
	_a_ambulancia()
	_o_hospital()
	_a_escola()
	_o_lampiao()
	_criar_davi(seguro, 0)
	Rugidos.criar(self, davi, ["urro", "bramido"], 60, 120)
	_os_bichos()
	_as_sombras()
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "vento_loop", -12).play()
	Kit.fonte(self, "ambiente_loop", -18).play()
	_falante = AudioStreamPlayer3D.new()
	_falante.unit_size = 9.0
	_falante.max_distance = 60.0
	add_child(_falante)
	Missoes.achar(missao)
	Missoes.seguida = missao
	repor()

# ---------- o lugar ----------

func _quarteiroes() -> void:
	seed(311)
	for s: float in [-1.0, 1.0]:
		_fileira(Vector2(36 * s, 7), Vector2(6.5 * s, 7), Vector2.DOWN, 13, 2, 4)
		_fileira(Vector2(36 * s, -7), Vector2(6.5 * s, -7), Vector2.UP, 13, 2, 4)
		_fileira(Vector2(6.5 * s, 20), Vector2(6.5 * s, 56), Vector2(s, 0), 13, 2, 4)
		_fileira(Vector2(6.5 * s, -20), Vector2(6.5 * s, -62), Vector2(s, 0), 13, 3, 5)
	_fileira(Vector2(-22, -62), Vector2(22, -62), Vector2.UP, 13, 4, 6)
	for q: Array in [[Vector2(-20, 3.4), 1.5], [Vector2(-9, -3.8), 1.7], [Vector2(12, 3.8), 1.6], [Vector2(24, -3.4), 1.4], [Vector2(3.4, -30), 0.1]]:
		l._carro(q[0], q[1])
		carros.append(q[0])
		_obstaculo(q[0].x, q[0].y, 0.9)
	_onibus(Vector2(29.5, 4.4), PI / 2 + 0.05)
	for q: Array in [[Vector2(-26, 6.2), false], [Vector2(8, -6.2), true], [Vector2(-6, 24), false]]:
		_poste(q[0], q[1])
	_parede(Vector3(0, 4, 36), Vector3(14, 12, 0.4))
	for x: float in [-3.4, 1.6]:
		l._carro(Vector2(x, 39), 1.5 + x * 0.05)
	var p := l._grupo(Vector2(4.6, 32))
	l._bloco(p, Vector3(0, 1.0, 0), Vector3(0.12, 2.2, 0.12), Sala.velho("madeira"))
	l._bloco(p, Vector3(0, 1.85, -0.08), Vector3(1.3, 0.4, 0.06), Sala.velho("madeira"), false)
	l._placa(p, tr("ALDEIA"), Vector3(0, 1.85, -0.12), 0.0034, Color(0.88, 0.84, 0.70), Vector3(0, PI, 0))
	volta = l._ponto(p, Vector3(0, 1.1, 0), "Segure para voltar à aldeia", 1.2, 2.0)
	volta.usado.connect(func() -> void:
		eventos["aldeia"] = true
		terminou.emit())

func _a_ambulancia() -> void:
	var g := l._grupo(AMBULANCIA, 0.12)
	_maca = g
	var lata := l._cor(Color(0.60, 0.60, 0.56), 0, 0.55)
	var faixa := l._cor(Color(0.55, 0.08, 0.06), 0.1)
	l._bloco(g, Vector3(0, 0.62, 0), Vector3(2.1, 0.24, 5.2), Sala.velho("escuro"))
	l._bloco(g, Vector3(0, 1.45, -1.9), Vector3(2.0, 1.5, 1.5), lata)
	l._bloco(g, Vector3(0, 1.75, -2.62), Vector3(1.7, 0.7, 0.08), l._cor(Color(0.03, 0.04, 0.05), 0, 0.1), false)
	for x: float in [-1.0, 1.0]:                      # a caixa de tras, aberta
		l._bloco(g, Vector3(x, 1.65, 0.7), Vector3(0.08, 1.9, 3.7), lata)
		l._bloco(g, Vector3(x * 1.045, 1.5, 0.7), Vector3(0.02, 0.26, 3.6), faixa, false)
		l._bloco(g, Vector3(x * 1.5, 1.65, 2.62), Vector3(1.0, 1.9, 0.06), lata, false, Vector3(0, -x * 0.35, 0))
		for z: float in [-1.7, 1.7]:
			l._roda(g, Vector3(x, 0.42, z), 0.42, 0.28, Sala.velho("escuro")).rotation.z = PI / 2
	l._bloco(g, Vector3(0, 2.62, 0.7), Vector3(2.1, 0.08, 3.7), lata, false)
	l._bloco(g, Vector3(0, 2.76, -1.0), Vector3(1.1, 0.18, 0.28), l._cor(Color(0.20, 0.95, 0.45), 1.6), false)
	l._luz(g, Vector3(0, 3.1, -1.0), Color(0.3, 1.0, 0.5), 0.9, 7.0)
	l._bloco(g, Vector3(-0.45, 0.95, 0.4), Vector3(0.7, 0.16, 2.2), l._cor(Color(0.50, 0.50, 0.45)), false)
	_galao(g, Vector3(0.62, 0.90, 1.9))

func _galao(pai: Node3D, p: Vector3) -> void:
	var n := l._ponto(pai, p, "Segure para encher o lampião", 1.2, 2.6)
	l._bloco(n, Vector3.ZERO, Vector3(0.30, 0.38, 0.18), l._cor(Color(0.62, 0.14, 0.08), 0.06), false)
	l._bloco(n, Vector3(0, 0.23, 0), Vector3(0.16, 0.03, 0.03), Sala.velho("escuro"), false)
	n.usado.connect(func() -> void:
		oleo = 1.0
		n.progresso = 0
		aceso = aceso or dentro(davi.global_position)
		davi._tocar(Kit.som("agua2"), -10, 1.4))
	galoes.append(n)

func _janela(x: float, z: float, larg: float) -> void:
	_parede(Vector3(x, 2.0, z), Vector3(0.2, 2.2, larg))
	l._bloco(l, Vector3(x, 1.10, z), Vector3(0.34, 0.06, larg), Sala.velho("madeira"), false)
	l._luz(l, Vector3(x - signf(x) * -1.4, 2.0, z), Color(0.50, 0.68, 0.92), 0.6, 5.0)

func _o_hospital() -> void:
	_salao(HOSPITAL, 2, Color(0.62, 0.60, 0.54), {"l": [[4, 1.8, 0.04, 2.5], [-6, 3.2, 1.1, 2.9]]}, "HOSPITAL", Vector2(-35.88, 4))
	_janela(-36, -6, 3.2)
	var reb := _pele("HOSPITAL", 1)
	l._muro(l, Vector2(-46, -14), Vector2(-46, 14), TETO, reb, [[8, 2.0, 0.04, 2.6], [23, 2.0, 0.04, 2.6]])
	l._muro(l, Vector2(-62, 4), Vector2(-46, 4), TETO, reb, [[6, 2.0, 0.04, 2.6]])
	var mad := Sala.velho("madeira")
	l._bloco(l, Vector3(BALCAO.x, 0.52, BALCAO.y), Vector3(0.8, 1.0, 4.6), mad)
	l._bloco(l, Vector3(BALCAO.x, 1.04, BALCAO.y), Vector3(1.0, 0.06, 4.8), l._cor(Color(0.52, 0.52, 0.48), 0, 0.4), false)
	for k in 5:
		l._cadeira(l._grupo(Vector2(-37.2, 6.6 + k * 1.1)), Vector3.ZERO, -PI / 2, k == 3)
	_relogio_parado(Vector3(-45.86, 3.1, 2.0), PI / 2)
	toca = l._ponto(l, Vector3(BALCAO.x, 1.12, BALCAO.y + 0.8), "Ouvir a fita", 0.0, 2.9)
	l._modelo(toca, "Gravador", Vector3(0, -0.03, 0), Vector3(0, PI / 2, 0), 1.4)
	toca.usado.connect(_ouvir)
	# a ala: doze leitos, cortinas entre eles, tudo arrumado
	var lencol := l._cor(Color(0.66, 0.66, 0.60), 0, 0.9)
	for k in 6:
		_leito(Vector2(-60.4 + k * 2.6, -12.4), 0.0, lencol)
		if k < 5:
			_cortina(Vector2(-59.1 + k * 2.6, -12.5))
	for k in 3:
		_leito(Vector2(-60.9, -7.0 + k * 3.2), PI / 2, lencol)
	pilhas = l._ponto(l, Vector3(PILHAS.x, 0.86, PILHAS.y - 0.6), "Segure para tirar as pilhas do rádio", 1.2, 2.5)
	l._bloco(l, Vector3(PILHAS.x, 0.40, PILHAS.y - 0.6), Vector3(0.42, 0.8, 0.42), mad)
	l._bloco(pilhas, Vector3(0, 0.04, 0), Vector3(0.34, 0.20, 0.12), l._cor(Color(0.30, 0.10, 0.08), 0, 0.4), false)
	l._roda(pilhas, Vector3(-0.08, 0.04, 0.065), 0.06, 0.01, Sala.velho("metal")).rotation.x = PI / 2
	l._bloco(pilhas, Vector3(0.09, 0.08, 0.065), Vector3(0.10, 0.03, 0.01), l._cor(Color(1, 0.75, 0.3), 1.4), false)
	pilhas.usado.connect(_pegar_pilhas)
	Restos.rastro(self, [Vector2(-48.4, -6.0), Vector2(-50.8, -4.6), Vector2(-52.6, -3.0)], altura, 1.0, 0.9)      # algo comeu aqui, e nao foi ha vinte anos
	Restos.sangue(self, _em(Vector2(-52.6, -2.8)), 2.0)
	for k in 5:
		l._roda(l, Vector3(-52.8 + k * 0.13, 0.12, -2.7), 0.022, 0.62, Kit.material("osso")).rotation = Vector3(1.1, k * 0.5, 0.4)
	# a sala da doutora
	l._bloco(l, Vector3(-57.2, 0.74, 12.4), Vector3(2.4, 0.07, 1.0), mad)
	for x: float in [-58.2, -56.2]:
		l._bloco(l, Vector3(x, 0.36, 12.4), Vector3(0.08, 0.72, 0.9), mad, false)
	l._modelo(l._grupo(Vector2(-51.2, 12.8), PI), "Armario", Vector3.ZERO)
	for k in 6:                                       # doze fichas iguais
		for j in 2:
			l._bloco(l, Vector3(-60.5 + k * 0.62, 1.6 + j * 0.5, 13.88), Vector3(0.42, 0.40, 0.01), l._cor(Color(0.70, 0.67, 0.56), 0.04), false)
			l._bloco(l, Vector3(-60.5 + k * 0.62, 1.70 + j * 0.5, 13.87), Vector3(0.30, 0.05, 0.01), l._cor(Color(0.55, 0.08, 0.06)), false)
	casaco = l._ponto(l, Vector3(CASACO.x, 1.3, CASACO.y), "Segure para procurar no casaco", 1.0, 2.7)
	var pano := l._cor(Color(0.72, 0.72, 0.67), 0, 0.95)
	l._bloco(casaco, Vector3(-0.9, 0.45, 0), Vector3(0.12, 0.05, 0.6), mad, false)
	l._bloco(casaco, Vector3(-0.92, -0.05, 0), Vector3(0.14, 0.95, 0.50), pano, false)
	for z: float in [-0.33, 0.33]:
		l._bloco(casaco, Vector3(-0.92, 0.0, z), Vector3(0.11, 0.80, 0.13), pano, false, Vector3(signf(z) * 0.12, 0, 0))
	casaco.usado.connect(_pegar_chave)
	_galao(l, Vector3(-48.2, 0.22, 12.9))

func _leito(q: Vector2, giro: float, lencol: Material) -> void:
	var g := l._grupo(q, giro)
	l._bloco(g, Vector3(0, 0.36, 0), Vector3(0.95, 0.10, 2.0), Sala.velho("metal"))
	l._bloco(g, Vector3(0, 0.50, 0.05), Vector3(0.90, 0.18, 1.9), lencol, false)
	l._bloco(g, Vector3(0, 0.63, -0.70), Vector3(0.62, 0.12, 0.36), lencol, false)
	for z: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(0, 0.62, z), Vector3(0.95, 0.70 if z < 0 else 0.45, 0.05), Sala.velho("metal"), false)
	l._bloco(g, Vector3(0, 0.68, 1.04), Vector3(0.24, 0.32, 0.01), l._cor(Color(0.72, 0.69, 0.58)), false)

## Pano grosso, do trilho ate perto do chao: esconde quem fica atras.
func _cortina(q: Vector2) -> void:
	var g := l._grupo(q)
	var pano := l._cor(Color(0.30, 0.42, 0.38), 0, 0.95)
	for k in 9:
		l._bloco(g, Vector3(0.05 * (1 if k % 2 else -1), 1.25, -1.2 + k * 0.30), Vector3(0.05, 2.1, 0.32), pano, false, Vector3(0, 0.35 * (1 if k % 2 else -1), 0))
	l._bloco(g, Vector3(0, 2.34, 0), Vector3(0.04, 0.04, 2.8), Sala.velho("metal"), false)
	_parede(Vector3(q.x, 1.2, q.y), Vector3(0.12, 2.4, 2.6))

func _relogio_parado(p: Vector3, giro: float) -> void:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = giro
	l.add_child(g)
	l._roda(g, Vector3.ZERO, 0.30, 0.05, Sala.velho("escuro")).rotation.x = PI / 2
	l._roda(g, Vector3(0, 0, 0.02), 0.26, 0.04, l._cor(Color(0.70, 0.68, 0.60), 0.05)).rotation.x = PI / 2
	l._bloco(g, Vector3(0.05, 0.03, 0.05), Vector3(0.13, 0.02, 0.01), Sala.velho("escuro"), false, Vector3(0, 0, 0.5))
	l._bloco(g, Vector3(0, 0.09, 0.05), Vector3(0.015, 0.20, 0.01), Sala.velho("escuro"), false)

func _a_escola() -> void:
	_salao(ESCOLA, 2, Color(0.40, 0.46, 0.52), {"o": [[-4, 1.8, 0.04, 2.5], [6, 3.2, 1.1, 2.9]]}, "ESCOLA", Vector2(35.88, -4))
	_janela(36, 6, 3.2)
	var reb := _pele("ESCOLA", 1)
	l._muro(l, Vector2(46, -14), Vector2(46, 14), TETO, reb, [[6, 2.0, 0.04, 2.6], [21, 1.5, 0.04, 2.5]])
	l._muro(l, Vector2(46, -1), Vector2(62, -1), TETO, reb)
	var mad := Sala.velho("madeira")
	for k in 9:                                       # armarios das criancas, com os casacos dentro
		l._bloco(l, Vector3(45.7, 0.9, -4.0 + k * 0.62), Vector3(0.36, 1.8, 0.58), l._cor([Color(0.16, 0.27, 0.36), Color(0.34, 0.20, 0.12), Color(0.18, 0.30, 0.22)][k % 3], 0, 0.6))
	for k in 6:                                       # desenhos na parede
		l._bloco(l, Vector3(45.88, 1.7 + 0.1 * (k % 2), 9.2 + k * 0.75), Vector3(0.01, 0.42, 0.56), l._cor([Color(0.72, 0.68, 0.52), Color(0.60, 0.66, 0.62)][k % 2], 0.05), false, Vector3(0.05 * (k % 3 - 1), 0, 0))
		l._bola(l, Vector3(45.86, 1.72 + 0.1 * (k % 2), 9.2 + k * 0.75), 0.09, l._cor([Color(0.80, 0.55, 0.12), Color(0.20, 0.42, 0.24), Color(0.62, 0.14, 0.10)][k % 3]), 0.9)
	for i in 3:                                       # a sala 1, com as carteiras em fila
		for j in 4:
			var g := l._grupo(Vector2(51 + j * 2.7, -11.6 + i * 2.2))
			l._bloco(g, Vector3(0, 0.70, 0), Vector3(0.6, 0.05, 0.9), mad)
			l._bloco(g, Vector3(0, 0.35, 0), Vector3(0.08, 0.68, 0.6), Sala.velho("escuro"), false)
			l._cadeira(g, Vector3(-0.75, 0.0, 0), PI / 2, 0.0)
	for q: Vector2 in [Vector2(61.86, -7.5), Vector2(61.86, 6.5)]:
		l._bloco(l, Vector3(q.x, 1.8, q.y), Vector3(0.05, 1.5, 5.0), l._cor(Color(0.05, 0.10, 0.08), 0, 0.5), false)
		l._bloco(l, Vector3(q.x - 0.04, 1.02, q.y), Vector3(0.10, 0.05, 5.1), mad, false)
	l._placa(l, tr("CALAR   I I I I"), Vector3(61.80, 2.1, 6.5), 0.0070, Color(0.84, 0.83, 0.76), Vector3(0, -PI / 2, 0))
	l._placa(l, tr("CONTAR"), Vector3(61.80, 1.5, 5.88), 0.0070, Color(0.84, 0.83, 0.76), Vector3(0, -PI / 2, 0))
	l._placa(l, tr("SALA 3"), Vector3(45.88, 2.75, SALA3.y), 0.0060, Color(0.88, 0.84, 0.70), Vector3(0, -PI / 2, 0))
	_folha = Node3D.new()
	_folha.position = Vector3(46, 0, SALA3.y - 0.75)
	l.add_child(_folha)
	l._bloco(_folha, Vector3(0, 1.26, 0.75), Vector3(0.07, 2.44, 1.46), mad, false)
	l._bola(_folha, Vector3(-0.07, 1.1, 1.32), 0.045, Kit.material("latao"))
	_tranca = _parede(Vector3(46, 1.3, SALA3.y), Vector3(0.2, 2.6, 1.6))
	porta = l._ponto(l, Vector3(45.8, 1.1, SALA3.y), "Segure para abrir com a chave", 1.0, 2.2)
	porta.usado.connect(_abrir)
	# a sala 3: cinco cadeiras em volta de uma mesa
	l._roda(l, Vector3(MESA.x, 0.70, MESA.y), 0.62, 0.05, mad)
	l._roda(l, Vector3(MESA.x, 0.35, MESA.y), 0.06, 0.70, Sala.velho("escuro"))
	_parede(Vector3(MESA.x, 0.4, MESA.y), Vector3(0.8, 0.8, 0.8))
	toca2 = l._ponto(l, Vector3(MESA.x - 0.3, 0.76, MESA.y + 0.25), "Ouvir a fita", 0.0, 2.9)
	l._modelo(toca2, "Gravador", Vector3.ZERO, Vector3(0, 0.6, 0), 1.3)
	toca2.usado.connect(_ouvir)
	for k in 5:
		var q := _lugar(k, 2.1)
		var g := l._grupo(q, atan2(q.x - MESA.x, q.y - MESA.y))
		l._cadeira(g, Vector3.ZERO, 0.0, 0.0)
		var n := l._ponto(g, Vector3(0, 0.62, 0), "Olhar a cadeira", 0.0, 1.8)
		n.usado.connect(_olhar.bind(k))
		cadeiras.append(n)
		_objeto(n, k)
	levar = l._ponto(l, Vector3(MESA.x + 0.3, 0.80, MESA.y - 0.25), "Segure para levar a fita a Tomé", 1.2, 2.7)
	levar.usado.connect(_decidir.bind(true))
	l._bloco(l, Vector3(FONE.x - 0.12, 1.45, FONE.y), Vector3(0.12, 0.42, 0.26), Sala.velho("escuro"), false)      # o telefone da parede
	l._bloco(l, Vector3(FONE.x - 0.02, 1.45, FONE.y - 0.05), Vector3(0.07, 0.30, 0.07), l._cor(Color(0.08, 0.08, 0.08), 0, 0.3), false)
	_galao(l, Vector3(37.0, 0.22, -11.5))

## Os lugares em volta da mesa, a r metros dela.
func _lugar(k: int, r: float) -> Vector2:
	return MESA + Vector2.from_angle(-0.6 + k * TAU / 5) * r

## O que cada um esqueceu na cadeira diz de quem ela era.
func _objeto(n: Ponto, k: int) -> void:
	var met := Kit.material("metal")
	var esc := l._cor(Color(0.05, 0.05, 0.05), 0, 0.4)
	match k:
		0:
			var t := TorusMesh.new()
			t.inner_radius = 0.10
			t.outer_radius = 0.125
			l._malha(n, t, Vector3(0, -0.13, 0), esc)
			l._roda(n, Vector3(0.14, -0.13, 0.04), 0.035, 0.02, met)
		1:
			l._bloco(n, Vector3(0, -0.13, 0), Vector3(0.24, 0.015, 0.32), l._cor(Color(0.74, 0.70, 0.58), 0.04), false, Vector3(0, 0.2, 0))
			for j in 3:
				l._roda(n, Vector3(-0.05 + j * 0.05, -0.115, 0.08), 0.008, 0.07, l._cor(Color(0.9, 0.9, 0.86), 0.2)).rotation = Vector3(PI / 2, j * 0.7, 0)
		2:
			l._roda(n, Vector3(0, -0.13, 0), 0.05, 0.008, met)
			for j in 3:
				l._bloco(n, Vector3(0.05, -0.13 + j * 0.006, -0.02 + j * 0.03), Vector3(0.11, 0.006, 0.022), Kit.material("latao"), false, Vector3(0, j * 0.5, 0))
		3:
			var t := TorusMesh.new()
			t.inner_radius = 0.085
			t.outer_radius = 0.10
			l._malha(n, t, Vector3(0, -0.06, 0), met, Vector3(1.2, 0, 0))
			for s: float in [-0.09, 0.09]:
				l._roda(n, Vector3(s, -0.11, 0.03), 0.04, 0.03, esc).rotation.z = PI / 2
		4:                                             # um alicate
			for s: float in [-1.0, 1.0]:
				l._bloco(n, Vector3(s * 0.025, -0.13, 0.06), Vector3(0.022, 0.02, 0.15), l._cor(Color(0.62, 0.12, 0.08), 0.05), false, Vector3(0, s * 0.18, 0))
				l._bloco(n, Vector3(s * 0.012, -0.13, -0.05), Vector3(0.022, 0.02, 0.09), met, false, Vector3(0, -s * 0.12, 0))

func _o_lampiao() -> void:
	lampiao = l._ponto(l, Vector3.ZERO, "Pegar o lampião", 0.0, 2.9)
	var corpo := Node3D.new()
	corpo.scale = Vector3.ONE * 1.25
	lampiao.add_child(corpo)
	Promessa.lamparina(l, corpo, false)
	_chama = Node3D.new()
	corpo.add_child(_chama)
	l._bola(_chama, Vector3(0, 0.185, 0), 0.024, l._cor(Color(1, 0.66, 0.25), 6.0), 1.8)
	_luz = l._luz(lampiao, Vector3(0, 0.55, 0), Color(1, 0.70, 0.36), 0.0, 12.0, true)
	_luz.light_volumetric_fog_energy = 0.5
	for m: MeshInstance3D in lampiao.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lampiao.usado.connect(_pegar_lampiao)
	for q: Vector3 in [Vector3(BALCAO.x, 1.08, BALCAO.y - 0.8), Vector3(MESA.x + 0.1, 0.74, MESA.y - 0.1)]:
		var a := l._ponto(l, q, "Deixar o lampião aqui", 0.0, 2.9)
		a.usado.connect(_deixar_lampiao.bind(apoios.size()))
		apoios.append(a)

# ---------- quem anda por ali ----------

func _os_bichos() -> void:
	dono = _novo("trex", _em(Vector2(0, -52)), 1.0, Dono.new())
	dono.desviar = _na_rua_larga
	dono.abrigado = abrigado
	dono.coberto = func(p: Vector3) -> bool: return carros.any(func(c: Vector2) -> bool: return c.distance_to(Vector2(p.x, p.z)) < 3.2)
	dono.preparar(davi)
	dono.usar_regra(REGRA)
	dono.chega = 5.0
	dono.recolher()
	dono.avisou.connect(func(_e: String) -> void: davi.cam.tremor = maxf(davi.cam.tremor, 0.9))
	predadores.append(dono)
	for k in 2:
		var b: Espreita = _novo("dilophosaurus", _em(Vector2(-50, -6)), 0.86, Espreita.new())
		b.desviar = b.passar
		b.rodear = b.caminho
		b.preparar(davi)
		b.dados = b.dados.duplicate()
		b.dados.regra = REGRA_D
		b.dados.visao = 13.0
		b.dados.olfato = 4.0
		b.chega = 2.0
		b.recolher()
		bichos.append(b)
		predadores.append(b)
	bichos[0].area = [Rect2(-42.0, -13, 5.2, 26), Rect2(-45.2, -13, 8.4, 11.4), Rect2(-45.2, 5.4, 8.4, 7.6), Rect2(-47.2, -6.5, 2.6, 1.0), Rect2(-47.2, 8.5, 2.6, 1.0), Rect2(-59.4, -10.4, 12.4, 13.6), Rect2(-56.5, 2.4, 1.0, 3.2), Rect2(-60.4, 4.8, 13.4, 6.4)]
	bichos[0].nos([Vector2(-40, -6), Vector2(-40, 9), Vector2(-49, -6), Vector2(-56, 0), Vector2(-56, 8), Vector2(-49, 9), Vector2(-44, -6), Vector2(-44, 9)], [[0, 1], [0, 6], [6, 2], [2, 3], [3, 4], [4, 5], [5, 7], [7, 1]])
	bichos[1].nos([Vector2(41, -8), Vector2(41, 7), Vector2(48, -8), Vector2(44.4, -8), Vector2(44.4, 7), Vector2(48, 7), Vector2(54, 10.5)], [[0, 1], [0, 3], [3, 2], [1, 4], [4, 5], [5, 6]])

## A sala 3 so entra no caminho dele depois de aberta.
func _comodos_da_escola(aberta: bool) -> void:
	bichos[1].area = [Rect2(36.8, -13, 8.3, 26), Rect2(44.6, -8.5, 2.6, 1.0), Rect2(46.8, -9.0, 14, 7.4)]
	if aberta:
		bichos[1].area.append(Rect2(44.6, 6.6, 2.6, 0.8))
		bichos[1].area.append(Rect2(46.8, -0.2, 14.4, 13.2))

func _soltar_bicho(k: int) -> void:
	var b := bichos[k]
	var rota_: Array = [RONDA_H, RONDA_E][k]
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	var longe := 0
	for i in rota_.size():
		if Vector2(rota_[i][0], rota_[i][1]).distance_to(p) > Vector2(rota_[longe][0], rota_[longe][1]).distance_to(p):
			longe = i
	b.recolher()
	b.comecar(rota_, longe)
	b.i = (longe + 1) % rota_.size()
	b.acordar(_em(p))

## Seis figuras: as cinco da sala 3, e Tome sozinho no telefone. Quem tem corpo e a luz; a sombra e de verdade.
func _as_sombras() -> void:
	for q: String in ["nilda", "bento", "iara", "nilda", "tome", "tome"]:
		var v := _novo(q, _em(MESA), [1.0, 1.04, 0.98, 0.95, 1.0, 1.0][ecos.size()])
		v.remove_from_group("animais")
		v.solido(false)
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/eco.gdshader")
		for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
			var sombra := mi.duplicate() as MeshInstance3D
			mi.get_parent().add_child(sombra)
			sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		v.visible = false
		ecos.append(v)
		_peles.append(m)

## Poe em cena quem fala nesta fita.
func _por_em_cena(fita: String) -> void:
	for v in ecos:
		v.visible = false
	_erguem = false
	_maos = 0.0
	_braco.clear()
	for v in ecos:
		v.ocupado = false
		v.anim.active = true
	if fita in ["febre", "resto"]:
		ecos[0].colocar(_em(BALCAO + Vector2(-1.5, 0.8)), _em(BALCAO + Vector2(3, 0.8)))
		ecos[0].visible = true
	elif fita == "voto":
		for k in 5:
			var v: Vulto = ecos[k]
			v.colocar(_em(_lugar(k, 2.75)), _em(MESA))
			v.visible = true
	elif fita == "tome":
		ecos[5].colocar(_em(FONE + Vector2(0.75, 0)), _em(FONE + Vector2(-1, 0)))
		ecos[5].visible = true

## O braco direito para o alto; k de 0 a 1.
func _erguer(v: Vulto, k: float) -> void:
	var s: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
	var i := s.find_bone("bracoD")
	if not _braco.has(v):                            # a animacao para, senao desfaz o gesto
		v.ocupado = true
		v.anim.active = false
		_braco[v] = s.get_bone_pose_rotation(i)
	s.set_bone_pose_rotation(i, _braco[v])
	var g := s.get_bone_global_pose(i)
	var agora := (s.get_bone_global_pose(s.find_bone("anteD")).origin - g.origin).normalized()
	var alvo_ := Vector3(signf(agora.x) * 0.16, 1.0, 0.10).normalized()
	var lado := Vector3(signf(agora.x), 0.0, 0.0)            # sobe por fora do corpo
	var rumo := agora.slerp(lado, k * 2.0) if k < 0.5 else lado.slerp(alvo_, k * 2.0 - 1.0)
	var b := Basis(Quaternion(agora, rumo.normalized())) * g.basis
	s.set_bone_pose_rotation(i, (s.get_bone_global_pose(s.get_bone_parent(i)).basis.orthonormalized().inverse() * b.orthonormalized()).get_rotation_quaternion())

func _mover_ecos(dt: float) -> void:
	_maos = move_toward(_maos, 1.0 if _erguem else 0.0, dt / 1.1)
	for k in ecos.size():
		var v := ecos[k]
		if not v.visible:
			continue
		var quer := 0.0 if tocando == "" else (1.0 if _quem == k else 0.42)
		var f: float = move_toward(_peles[k].get_shader_parameter("forca") if _peles[k].get_shader_parameter("forca") != null else 0.0, quer, dt * 0.8)
		_peles[k].set_shader_parameter("forca", f)
		if f <= 0.0 and tocando == "":
			v.visible = false
	if _maos > 0.0 and tocando == "voto":
		for k in 4:
			_erguer(ecos[k], smoothstep(0.0, 1.0, _maos))

# ---------- estado ----------

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	tocando = ""
	_quem = -1
	_falante.stop()
	for v in ecos:
		v.visible = false
	davi.controle = true
	oleo = 1.0
	na_mao = s in [1, 5, 6, 7]
	_onde = -1 if s == 0 else 0 if s < 5 else 1
	aceso = not na_mao or dentro(_em(seguro))
	if na_mao:
		davi._facho.visible = false
	_porta_aberta(s >= 8)
	for b in bichos:
		b.recolher()
	if s in [3, 4, 5]:
		_soltar_bicho(0)
	elif s in [7, 8, 9]:
		_soltar_bicho(1)
	dono.recolher()
	dono.comecar(RONDA, 2)
	dono.i = 3
	dono.acordar(_em(Vector2(0, 0)))
	acertar()
	_levar_lampiao()

func acertar() -> void:
	var s: int = Missoes.passo[missao]
	var livre := tocando == ""
	lampiao.ativo = not na_mao and livre and s < 12
	lampiao.cede = _onde >= 0                        # na mesa, o gravador e a fita vem antes dele
	apoios[0].ativo = na_mao and s >= 1 and s < 8
	apoios[1].ativo = na_mao and s >= 7
	for g in galoes:
		g.ativo = na_mao and oleo < 0.9
	toca.ativo = livre and s in [2, 4]
	toca2.ativo = livre and s in [8, 9, 10] and not (s == 8 and na_mao)
	toca2.texto = "Ouvir a votação de novo" if s == 9 else "Ouvir a fita"
	pilhas.ativo = s == 3
	casaco.ativo = s == 5
	porta.ativo = s == 7 and _tranca.collision_layer != 0
	for k in 5:
		cadeiras[k].ativo = livre and (s == 9 or s == 11 and k == TOME)
		cadeiras[k].texto = "Segure para deixar a fita na cadeira" if s == 11 else "Olhar a cadeira"
		cadeiras[k].alcance = 1.2 if s == 11 else 1.8
		cadeiras[k].segurar = 1.2 if s == 11 else 0.0
		cadeiras[k].progresso = 0.0
	levar.ativo = s == 11 and livre

func _porta_aberta(sim: bool) -> void:
	_tranca.collision_layer = 0 if sim else 1
	_folha.rotation.y = 1.75 if sim else 0.0
	_comodos_da_escola(sim)

func alvo(id: String) -> Vector2:
	if id != missao or Missoes.passo[id] < 0:
		return Vector2.INF
	var p := davi.global_position
	var q := Vector2(p.x, p.z)
	var s: int = Missoes.passo[id]
	if s >= 12:
		return Vector2(4.6, 32) if not dentro(p) else PORTA_E
	if s in [6, 7] and not na_mao:                    # sem o lampiao nao adianta seguir
		return BALCAO + Vector2(0, -0.8) if HOSPITAL.has_point(q) else PORTA_H
	if s >= 1 and s < 6 and not HOSPITAL.has_point(q):
		return PORTA_H if q.y < 8 else Vector2(0, 5)
	if s == 6 and HOSPITAL.has_point(q):
		return PORTA_H
	match s:
		0: return AMBULANCIA + Vector2(0.4, 2.6)
		1, 2, 4: return BALCAO
		3: return PILHAS
		5: return CASACO
		6: return PORTA_E
	if not ESCOLA.has_point(q):
		return PORTA_E
	return SALA3 if q.x < 46 else MESA

func em_perigo() -> bool:
	return dono.cacando() or bichos.any(func(b: Espreita) -> bool: return b.cacando())

## O que ele leva para a tarefa: aparece no canto da tela.
func levando() -> Array:
	var s: int = Missoes.passo[missao]
	var t := []
	if na_mao:
		t.append(tr("Lampião") + "  " + str(ceili(oleo * 100)) + "%")
	if s == 4:
		t.append(tr("Pilhas novas"))
	if s >= 5 and s < 12:
		t.append(tr("Fita da doutora"))
	if s in [6, 7] and _tranca.collision_layer != 0:
		t.append(tr("Chave da sala 3"))
	if s == 12:
		t.append(tr("Fita de Tomé"))
	return t

# ---------- o lampiao ----------

## F apaga e acende o lampiao enquanto ele esta na mao.
func _input(e: InputEvent) -> void:
	if na_mao and davi and davi.controle and e.is_action_pressed("lanterna"):
		get_viewport().set_input_as_handled()
		if not aceso and oleo <= 0:
			legenda.emit("Está seco. Encha em um galão vermelho.", 3.5)
			return
		aceso = not aceso
		davi._tocar(Kit.som("clique"), -8, 0.7)

func _pegar_lampiao() -> void:
	na_mao = true
	aceso = dentro(davi.global_position) and oleo > 0
	davi._facho.visible = false
	davi._tocar(Kit.som("item"), -8, 0.8)
	if Missoes.avancar(missao, 0):
		legenda.emit("Ainda tem querosene. [F] acende e apaga.\nLá dentro ele protege. Na rua, ele chama.", 7.0)
		abrigar(Vector2(1.2, 20))
	acertar()

func _deixar_lampiao(k: int) -> void:
	na_mao = false
	_onde = k
	aceso = oleo > 0
	davi._tocar(Kit.som("clique"), -6, 0.6)
	if k == 0 and Missoes.avancar(missao, 1):
		legenda.emit("Doze leitos no quadro. Nenhum nome riscado.", 4.0)
		abrigar(Vector2(-38.2, 5.4))
	elif k == 1 and Missoes.avancar(missao, 7):
		legenda.emit("Cinco cadeiras em volta da mesa. No quadro, quatro riscos.", 4.5)
		abrigar(Vector2(50.0, 9.0))
	acertar()

## O lampiao vai com a mao dele, ou fica no apoio.
func _levar_lampiao() -> void:
	if na_mao:
		var c := davi.cam
		if c.primeira:
			var b := Basis(Vector3.UP, c.yaw)
			lampiao.global_transform = Transform3D(b, c.global_position + b * Vector3(-0.50, -0.62, -0.92) + Vector3.UP * (0.02 * sin(davi.mov.fase * TAU)))
		else:
			lampiao.global_transform = Transform3D(davi.global_basis.orthonormalized(), davi.global_position + davi.global_basis.orthonormalized() * Vector3(-0.34, 0.55, -0.12))
	elif _onde < 0:
		lampiao.global_transform = _maca.global_transform * Transform3D(Basis.IDENTITY, Vector3(-0.35, 1.03, 1.95))
	else:
		lampiao.global_transform = Transform3D(Basis.IDENTITY, apoios[_onde].global_position)

func _queimar(dt: float) -> void:
	if aceso and _onde >= 0 or aceso and na_mao:
		oleo = maxf(0.0, oleo - dt / DURA * Nivel.gasto())
		if oleo <= 0:
			aceso = false
			davi._tocar(Kit.som("respiro"), -10, 1.3)
			legenda.emit("O querosene acabou. Encha em um galão vermelho.", 5.0)
		elif oleo < 0.2:
			_dizer("seca", "O querosene está no fim. Há galões vermelhos nos prédios.", 5.0)
	_chama.visible = aceso
	_luz.light_energy = move_toward(_luz.light_energy, 0.0 if not aceso else (3.1 if oleo > 0.12 else 1.7) * (1.0 + 0.10 * sin(_t * 11.0) * sin(_t * 5.3)), dt * 9.0)
	var p := lampiao.global_position
	for b in bichos:
		b.iluminar(Vector2(p.x, p.z) if aceso and dentro(p) and (p.x < 0) == (b == bichos[0]) else Vector2.INF)

## Na rua a luz se ve de longe.
func _luz_na_rua(dt: float, p: Vector3) -> void:
	if not na_mao or not aceso or abrigado(p) or davi.morto:
		return
	_dizer("rua", "DAVI — Dá para ver esta luz da cidade inteira. Melhor apagar: [F].", 4.5)
	if Nivel.paz() or not dono.ativo or dono.estado == Predador.DESISTE:
		return
	dono.ultimo = p
	dono.atencao = minf(1.0, dono.atencao + dt * 0.45 * Nivel.sente())

# ---------- as fitas ----------

func _ouvir() -> void:
	if tocando != "":
		return
	match Missoes.passo[missao]:
		2:
			if await _rodar("febre", toca.global_position):
				_falante.pitch_scale = 1.0
				Missoes.avancar(missao, 2)
				legenda.emit("A voz engrossou e parou. As pilhas acabaram.", 4.5)
				_soltar_bicho(0)
				acertar()
				guardar()
				var esta := _cena
				await _esperar(4.8)
				if esta == _cena and is_inside_tree() and bichos[0].ativo:
					bichos[0].falar("chiado", 6)
					legenda.emit("Tem alguma coisa na ala dos leitos. Ela não gosta de luz.", 4.5)
		4:
			if await _rodar("resto", toca.global_position):
				Missoes.avancar(missao, 4)
				legenda.emit("DAVI — Não foi acidente. E ela sabia antes de todo mundo.", 5.0)
				acertar()
				abrigar(Vector2(-38.2, 5.4))
		8, 9:
			if await _rodar("voto", toca2.global_position):
				if Missoes.avancar(missao, 8):
					legenda.emit("Quatro mãos para cima. Uma ficou na mesa. De quem era?", 5.5)
					abrigar(Vector2(50.0, 9.0))
				acertar()
		10:
			if await _rodar("tome", toca2.global_position):
				Missoes.avancar(missao, 10)
				legenda.emit("DAVI — Eu conheço essa voz. É o Tomé.", 4.5)
				acertar()
				guardar()

## Toca uma fita inteira. So anda se ele estiver perto para ouvir, e o som traz quem estiver no predio.
func _rodar(fita: String, onde: Vector3) -> bool:
	var esta := _cena
	tocando = fita
	acertar()
	_por_em_cena(fita)
	_falante.global_position = onde
	_falante.pitch_scale = 1.0
	davi._tocar(Kit.som("clique"), -4, 0.9)
	await _esperar(0.8)
	var fim: int = FITAS[fita].size() - 1
	for k in fim + 1:
		var q: Array = FITAS[fita][k]
		while esta == _cena and is_inside_tree() and davi.global_position.distance_to(onde) > OUVE:
			_dizer("longe", "Daqui não dá para ouvir. Volte para perto do gravador.", 4.0)
			await get_tree().physics_frame
		if esta != _cena or not is_inside_tree():
			return false
		var a: AudioStreamWAV = Kit.som(q[1])
		var dura := a.get_length()
		_quem = q[0]
		_falante.stream = a
		_falante.play()
		legenda.emit(q[2], dura + 0.6)
		if fita == "voto" and k == 4:
			create_tween().tween_callback(func() -> void: _erguem = esta == _cena).set_delay(dura * 0.8)
			dura += 2.2
		if fita == "febre" and k == fim:              # as pilhas morrem no meio da frase
			create_tween().tween_property(_falante, "pitch_scale", 0.45, 1.6).set_delay(dura - 1.6)
			dura += 0.8
		Ruido.distrair(onde, 26.0, "fita")
		await _esperar(dura + 0.45)
		if esta != _cena or not is_inside_tree():
			return false
	tocando = ""
	_quem = -1
	return true

func _pegar_pilhas() -> void:
	if not Missoes.avancar(missao, 3):
		return
	davi._tocar(Kit.som("item"), -6, 1)
	legenda.emit("O rádio ainda chiava, baixinho. Vinte e dois anos na mesma estação.", 5.0)
	acertar()
	guardar()

func _pegar_chave() -> void:
	if not Missoes.avancar(missao, 5):
		return
	davi._tocar(Kit.som("item"), -6, 1.1)
	legenda.emit("A chave estava no bolso. Doze fichas na parede, a mesma palavra em todas: febre.", 6.0)
	acertar()
	abrigar(Vector2(-38.2, 5.4) if not na_mao else Vector2(-52, 10))
	if not na_mao:
		_dizer("leve", "O lampião ficou no balcão. Leve-o para a escola.", 4.5)

func _abrir() -> void:
	porta.ativo = false
	davi._tocar(Kit.som("porta"), -4, 1.1)
	_tranca.collision_layer = 0
	_comodos_da_escola(true)
	create_tween().tween_property(_folha, "rotation:y", 1.75, 1.1).set_trans(Tween.TRANS_SINE)
	acertar()

func _olhar(k: int) -> void:
	if tocando != "":
		return
	if Missoes.passo[missao] == 11:
		_decidir(false)
		return
	if k != TOME:
		legenda.emit(CADEIRAS[k], 4.0)
		return
	if not Missoes.avancar(missao, 9):
		return
	davi._tocar(Kit.som("item"), -6, 0.9)
	legenda.emit("Um alicate de eletricista. E, colada embaixo do assento, outra fita.", 5.0)
	acertar()
	guardar()

func _decidir(leva: bool) -> void:
	if not Missoes.avancar(missao, 11):
		return
	Missoes.fita = "levou" if leva else "deixou"
	if leva:
		davi._tocar(Kit.som("item"), -6, 1)
		legenda.emit("DAVI — Vinte e dois anos calado. Ele vai ter que ouvir.", 4.5)
	else:
		Missoes.avancar(missao, 12)
		legenda.emit("DAVI — Fica aqui. Foi aqui que ele deixou.", 4.5)
	for b in bichos:                                  # a volta e so a rua
		b.sossego = true
	acertar()
	abrigar(Vector2(50.0, 9.0))

# ---------- quadro a quadro ----------

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	_levar_lampiao()
	_queimar(dt)
	_luz_na_rua(dt, p)
	_mover_ecos(dt)
	_pulso(dt, p)
	_amb.ambient_light_energy = move_toward(_amb.ambient_light_energy, 0.36 if dentro(p) else 1.05, dt * 1.2)
	for g in galoes:
		g.ativo = na_mao and oleo < 0.9
	if davi.morto:
		return
	var q := Vector2(p.x, p.z)
	if Missoes.passo[missao] == 6 and ESCOLA.has_point(q):
		Missoes.avancar(missao, 6)
		_soltar_bicho(1)
		acertar()
		abrigar(Vector2(37.8, -2.0))
		legenda.emit("Outro deles, no corredor. Acenda o lampião: [F].", 4.5)
	if na_mao and not aceso and HOSPITAL.has_point(q) and Missoes.passo[missao] == 1:
		_dizer("acende", "Aqui dentro a rua não vê. Acenda o lampião: [F].", 4.5)

func _pulso(dt: float, p: Vector3) -> void:
	_bate -= dt
	var d := dono.distancia(p) if not dentro(p) else INF
	for b in bichos:
		if b.ativo:
			d = minf(d, b.distancia(p) * 2.4)
	if d < 45 and _bate < 0 and not davi.morto:
		var k := 1.0 - d / 45.0
		_bate = lerpf(1.35, 0.6, k)
		_coracao.volume_db = lerpf(-24, -7, k)
		_coracao.play()
