class_name Silencio
extends Nucleo
## Missao 21, Silencio. Os tres controles do Nucleo, cada um com um fim que se joga:
## ENERGIA apaga tudo e ele atravessa o escuro para tranca-la; TRANSMISSAO conta ao mundo, em voz alta;
## SAIDA DE CARGA abre o tunel, e a voz de Lia a leva ate uma caverna longe de todos.

const MAIS_SALAS := {
	"tunel": [Rect2i(9, -70, 7, 38), 4.2], "nicho1": [Rect2i(17, -47, 3, 3), 2.8], "nicho2": [Rect2i(17, -63, 3, 3), 2.8], "caverna": [Rect2i(0, -98, 26, 26), 7.2]}
const MAIS_VAOS: Array[Rect2i] = [Rect2i(8, -37, 1, 3), Rect2i(16, -46, 1, 2), Rect2i(16, -62, 1, 2), Rect2i(11, -72, 3, 2)]
const FIM := 15
const BOCAS: Array[Vector3] = [Vector3(7.0, 0, -32.4), Vector3(9.8, 0, -50.0), Vector3(15.2, 0, -67.5)]
const PEDRA := Vector3(13, 0, -90)
const GRADE := Vector3(12.5, 0, -71)
const ELEVADOR := Vector3(-6.8, 0, -32.5)
const AMPS: Array[Vector3] = [Vector3(-22.4, 0, -16), Vector3(22.4, 0, -9)]
const COLUNAS: Array[Vector2] = [Vector2(6.5, -80), Vector2(19.5, -79), Vector2(7.5, -89.5), Vector2(20, -88)]
const LONGA := 15.0                                   # segundos que cada chamado toca
const CALADO := 13.0                                  # quanto tempo ele precisa ficar quieto
const ORDEM := ["silencio", "porta", "coexistencia"]

var alavancas: Array[Ponto] = []
var elevador: Ponto
var contrapeso: Ponto
var responder: Ponto
var amplis: Array[Ponto] = []
var bocas: Array[Ponto] = []
var oferta: Ponto                                     # onde fica o gravador, na caverna
var manivela: Ponto
var amp := 0                                          # amplificadores ligados, um bit cada
var _amp_luz: Array[MeshInstance3D] = []
var _caixas: Array[AudioStreamPlayer3D] = []
var _tocadas: Array[bool] = [false, false, false]
var _som_em := Vector3.INF
var _som_t := 0.0
var _pulso := 0.0
var _caixa: AudioStreamPlayer3D
var _porta_carga: Node3D
var _grade: Node3D
var _gravador: Node3D
var _apagadas: Array = []                             # [no, propriedade, valor de antes]
var _escuro := false
var _passagem_livre: Array[Vector2i] = []             # as celulas da porta do Nucleo
var _quieto := 0.0
var _batida := 0.0
var _feixe: SpotLight3D

func _init() -> void:
	numero = 21
	missao = "silencio"
	seguro = Vector2(0, -31)
	salas = SALAS.merged(MAIS_SALAS)
	vaos = []
	vaos.assign(VAOS + MAIS_VAOS)
	proibido = [VAOS[0], VAOS[1], VAOS[2], SALAS.entrada[0], SALAS.arquivo[0], MAIS_SALAS.nicho1[0], MAIS_SALAS.nicho2[0], MAIS_VAOS[1], MAIS_VAOS[2]]

func _ready() -> void:
	if Missoes.passo[missao] >= FIM:                  # quem volta pode escolher de novo
		Missoes.passo[missao] = 0
	super()
	ela.fiel = "lia_vem"
	ela.regra = "Aqui embaixo, quem chama é encontrado."

func piso(p: Vector3) -> Array:
	return ["Pedra", 1.0] if p.z < -72 else ["Piso", 1.0]

# ---------- lugares ----------

func _trecho(de: int, ate: int, fixo: int, lado: int, em_z: bool, mat: Material, g: float) -> void:
	var z := de if em_z else fixo
	super(de, ate, fixo, lado, em_z, l._cor(Color(0.17, 0.16, 0.15), 0.0, 1.0) if z <= -72 else Sala.velho("concreto") if z < -43 or fixo > 8 and z < -31 else mat, g)

func _mais_lugares() -> void:
	painel.texto = "Contar ao mundo"
	painel.segurar = 1.0
	for i in 3:
		var n := l._ponto(l, Vector3(-3.0 + 3.0 * i, 1.4, -37.6), ["Cortar a energia", "Abrir a transmissão", "Abrir a saída de carga"][i], 2.2, 1.9)
		n.usado.connect(_puxar.bind(i))
		n.girou.connect(func() -> void: davi._tocar(Kit.som("corrente"), -14, 0.8))
		alavancas.append(n)
	l._roda(l, Vector3(-0.75, 1.40, -38.25), 0.012, 0.42, Sala.velho("metal")).rotation.x = 0.35      # o microfone
	l._bola(l, Vector3(-0.75, 1.61, -38.17), 0.055, Sala.velho("escuro"), 1.3)
	var v := VAOS[3]
	for x in range(v.position.x * 4 - 1, v.end.x * 4 + 2):
		for z in range(v.position.y * 4 - 1, v.end.y * 4 + 2):
			if not _malha.grade.is_point_solid(Vector2i(x, z)):
				_passagem_livre.append(Vector2i(x, z))
	_o_elevador()
	_a_tranca()
	_os_amplificadores()
	_o_tunel()
	_a_caverna()
	for i in 3:
		_boca(i)
	Pegavel.criar(self, "gravador", Vector3(5.6, 0.04, -30.0), Vector3(0, 0.4, 0))
	Pegavel.criar(self, "curativo", Vector3(-3.4, 0.03, -29.4))

func _o_elevador() -> void:
	l._modelo(l, "Elevador", ELEVADOR, Vector3(0, PI / 2, 0))
	for s: float in [-1.0, 1.0]:
		_parede(ELEVADOR + Vector3(0, 1.25, s), Vector3(2.0, 2.5, 0.12))
	_ocupar(ELEVADOR.x, ELEVADOR.z, 1.1, 1.1)
	_nome_de("SERVIÇO", Vector3(-7.98, 3.0, ELEVADOR.z), PI / 2, Color(0.86, 0.80, 0.62), 0.005)
	l._luz(l, ELEVADOR + Vector3(1.4, 2.4, 0), Color(1.0, 0.80, 0.52), 1.0, 4.5)
	elevador = l._ponto(l, ELEVADOR + Vector3(0.7, 1.2, 0), "", 1.2, 2.0)
	elevador.usado.connect(_subir)

func _a_tranca() -> void:
	var met := Sala.velho("metal")
	l._bloco(l, Vector3(1.55, 1.2, -1.75), Vector3(0.34, 0.7, 0.3), met, false)
	l._bloco(l, Vector3(1.55, 1.3, -1.5), Vector3(0.08, 0.46, 0.10), Sala.velho("amarelo"), false, Vector3(0.5, 0, 0))
	contrapeso = l._ponto(l, Vector3(1.5, 1.25, -1.4), "Soltar o contrapeso", 1.0, 2.0)
	contrapeso.usado.connect(_trancar)
	responder = l._ponto(l, Vector3(0, 1.3, -1.9), "Responder", 0.0, 2.2)
	responder.usado.connect(_respondeu)

func _os_amplificadores() -> void:
	for i in 2:
		var p := AMPS[i]
		var s := signf(p.x)
		_caixa_de(p + Vector3(0, 1.0, 0), Vector3(0.8, 2.0, 2.2), Sala.velho("escuro"))
		for k in 4:
			l._bloco(l, p + Vector3(-s * 0.42, 0.6 + 0.3 * k, 0), Vector3(0.04, 0.16, 1.8), Sala.velho("metal"), false)
		l._bloco(l, p + Vector3(-s * 0.46, 1.1, 0.85), Vector3(0.10, 0.4, 0.12), Sala.velho("amarelo"), false)
		_amp_luz.append(l._bola(l, p + Vector3(-s * 0.44, 1.8, 0), 0.08, l._cor(Color(1, 0.2, 0.1), 3.0)))
		_nome_de("AMPLIFICADOR", p + Vector3(-s * 0.42, 2.2, 0), -s * PI / 2, Color(0.95, 0.40, 0.24), 0.004)
		var n := l._ponto(l, p + Vector3(-s * 0.7, 1.1, 0), "Ligar o amplificador", 2.0, 2.0)
		n.usado.connect(_ligar.bind(i))
		n.girou.connect(func() -> void: davi._tocar(Kit.som("clique"), -8, 0.8))
		amplis.append(n)

func _boca(i: int) -> void:
	var g := Node3D.new()
	var lado: float = [1.0, -1.0, 1.0][i]
	g.position = BOCAS[i] + Vector3(lado * 0.75, 2.5, 0)
	g.rotation.y = lado * PI / 2
	l.add_child(g)
	var met := Sala.velho("metal")
	l._bloco(g, Vector3.ZERO, Vector3(0.7, 0.6, 0.3), Sala.velho("escuro"), false)
	l._roda(g, Vector3(0, 0, 0.32), 0.34, 0.36, met, 0.12).rotation.x = -PI / 2
	l._bloco(g, Vector3(0, -1.2, 0.02), Vector3(0.34, 0.44, 0.16), met, false)
	l._bola(g, Vector3(0, -1.08, 0.13), 0.05, l._cor(Color(0.42, 0.75, 1.0), 3.0))
	l._luz(g, Vector3(0, -0.6, 0.8), Color(0.45, 0.72, 1.0), 1.0, 5.0)
	var a := Kit.fonte3d(g, 60, 3)
	a.stream = Kit.som("lia_vem")
	_caixas.append(a)
	var n := l._ponto(l, BOCAS[i] + Vector3(lado * 0.5, 1.3, 0), "Tocar a voz de Lia", 0.0, 2.0)
	n.usado.connect(_chamar.bind(i))
	bocas.append(n)

func _o_tunel() -> void:
	var met := Sala.velho("metal")
	var esc := Sala.velho("escuro")
	_porta_carga = Node3D.new()                       # a porta de carga, no lado leste do Nucleo
	_porta_carga.position = Vector3(8.5, 0, -35.5)
	l.add_child(_porta_carga)
	l._bloco(_porta_carga, Vector3(0, 1.25, 0), Vector3(0.24, 2.5, 3.0), met)
	for y: float in [0.4, 1.25, 2.1]:
		l._bloco(_porta_carga, Vector3(-0.14, y, 0), Vector3(0.05, 0.12, 2.9), Sala.velho("amarelo"), false)
	_nome_de("SAÍDA DE CARGA", Vector3(7.98, 2.9, -35.5), -PI / 2, Color(0.42, 0.75, 1.0), 0.0045)
	for x: float in [11.7, 13.3]:                     # trilhos
		l._bloco(l, Vector3(x, 0.03, -52), Vector3(0.09, 0.06, 35), met, false)
	for k in 24:
		l._bloco(l, Vector3(12.5, 0.012, -35 - k * 1.45), Vector3(2.3, 0.024, 0.24), esc, false)
	for z: float in [-36.0, -46.0, -56.0, -66.0]:     # costelas do tunel
		for x: float in [9.15, 15.85]:
			l._bloco(l, Vector3(x, 2.1, z), Vector3(0.3, 4.2, 0.4), met, false)
		l._bloco(l, Vector3(12.5, 4.05, z), Vector3(7.0, 0.3, 0.4), met, false)
	_movel("Caixote", Vector3(9.7, 0, -41.0), Vector3(0.8, 0.8, 0.8), 0.2)
	_movel("Caixote", Vector3(9.8, 0, -42.0), Vector3(0.8, 0.8, 0.8), -0.1)
	_movel("Barril", Vector3(15.4, 0, -53.2), Vector3(0.6, 0.92, 0.6))
	_movel("Barril", Vector3(9.6, 0, -59.0), Vector3(0.6, 0.92, 0.6))
	_movel("Caixote", Vector3(9.7, 0, -60.0), Vector3(0.8, 0.8, 0.8), 0.5)
	_lampada(Vector3(12.5, 3.7, -39), Color(0.62, 0.78, 0.95), 1.6, 11.0, true)
	_lampada(Vector3(12.5, 3.7, -52), Color(0.62, 0.78, 0.95), 1.3, 11.0, false, true)
	_lampada(Vector3(12.5, 3.7, -64), Color(0.62, 0.78, 0.95), 1.4, 11.0, true)
	for z: float in [-45.5, -61.5]:
		_lampada(Vector3(18.5, 2.3, z), Color(1.0, 0.66, 0.36), 0.9, 5.0)
	_grade = Node3D.new()
	_grade.position = GRADE
	l.add_child(_grade)
	for k in 9:
		l._bloco(_grade, Vector3(-1.4 + 0.35 * k, 1.25, 0), Vector3(0.09, 2.5, 0.09), met, false)
	for y: float in [0.3, 1.25, 2.2]:
		l._bloco(_grade, Vector3(0, y, 0), Vector3(3.0, 0.12, 0.12), met, false)
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(3.0, 2.5, 0.2)
	f.shape = b
	c.position.y = 1.25
	c.add_child(f)
	_grade.add_child(c)
	l._bloco(l, Vector3(10.3, 1.15, -69.85), Vector3(0.4, 0.5, 0.2), met, false)
	var aro := TorusMesh.new()
	aro.inner_radius = 0.19
	aro.outer_radius = 0.25
	l._malha(l, aro, Vector3(10.3, 1.15, -69.68), Sala.velho("amarelo"), Vector3(PI / 2, 0, 0))
	for k in 3:
		l._bloco(l, Vector3(10.3, 1.15, -69.68), Vector3(0.44, 0.035, 0.035), Sala.velho("amarelo"), false, Vector3(0, 0, k * PI / 3))
	manivela = l._ponto(l, Vector3(10.3, 1.15, -69.5), "Fechar a grade", 3.0, 2.0)
	manivela.usado.connect(_fechou)
	manivela.girou.connect(func() -> void: davi._tocar(Kit.som("corrente"), -12, 0.9))

func _rocha(p: Vector3, e: Vector3, k: int) -> void:
	var n := Kit.modelo("pedra1" if k % 2 else "pedra2")
	n.position = p
	n.scale = e
	n.rotation = Vector3(0, k * 1.9, 0)
	l.add_child(n)

## Um rio de degelo abriu esta gruta; a luz entra por uma fresta no teto.
func _a_caverna() -> void:
	var r := Rect2(MAIS_SALAS.caverna[0])
	var pedra := l._cor(Color(0.13, 0.125, 0.115), 0.0, 1.0)
	l._bloco(l, Vector3(13, 0.004, -85), Vector3(26, 0.01, 26), pedra, false)
	l._bloco(l, Vector3(13, 7.1, -85), Vector3(26, 0.1, 26), pedra, false)
	var k := 0
	for lado in 4:
		for j in 11:
			var t := (j + 0.5) / 11.0
			var p := [Vector2(lerpf(r.position.x, r.end.x, t), r.end.y - 0.3), Vector2(lerpf(r.position.x, r.end.x, t), r.position.y + 0.3), Vector2(r.position.x + 0.3, lerpf(r.position.y, r.end.y, t)), Vector2(r.end.x - 0.3, lerpf(r.position.y, r.end.y, t))][lado] as Vector2
			k += 1
			if lado == 0 and absf(p.x - GRADE.x) < 3.4:
				continue
			_rocha(Vector3(p.x, -0.3, p.y), Vector3(1.3, 1.7 + 0.9 * absf(sin(k * 2.1)), 1.3) * _rng.randf_range(0.9, 1.25), k)
			_rocha(Vector3(p.x, 3.6, p.y), Vector3(1.2, 1.9, 1.2) * _rng.randf_range(0.9, 1.3), k + 5)
	for q in [[Vector3(5.2, 3.5, -72.4), Vector3(10.4, 7, 1.2)], [Vector3(20.4, 3.5, -72.4), Vector3(11.2, 7, 1.2)], [Vector3(13, 3.5, -97.4), Vector3(26, 7, 1.4)], [Vector3(0.6, 3.5, -85), Vector3(1.3, 7, 26)], [Vector3(25.4, 3.5, -85), Vector3(1.3, 7, 26)]]:
		_parede(q[0], q[1])
		_ocupar(q[0].x, q[0].z, q[1].x / 2, q[1].z / 2)
	for c in COLUNAS:
		k += 1
		_parede(Vector3(c.x, 2, c.y), Vector3(2.4, 4, 2.4))
		_ocupar(c.x, c.y, 1.25, 1.25)
		_rocha(Vector3(c.x, -0.4, c.y), Vector3(1.5, 3.4, 1.5), k)
		_rocha(Vector3(c.x + 0.2, 2.6, c.y), Vector3(1.2, 3.6, 1.2), k + 1)
	for j in 26:                                      # estalactites
		var q := Vector2(_rng.randf_range(2, 24), _rng.randf_range(-96, -75))
		if q.distance_to(Vector2(PEDRA.x, PEDRA.z - 3)) < 3.4:
			continue
		var h := _rng.randf_range(0.5, 1.9)
		l._roda(l, Vector3(q.x, 7.1 - h / 2, q.y), 0.02, h, pedra, _rng.randf_range(0.12, 0.3))
	# o poco de agua, embaixo da fresta
	var agua := l._cor(Color(0.05, 0.12, 0.14), 0.0, 0.04)
	agua.metallic = 0.5
	l._roda(l, Vector3(PEDRA.x, 0.03, PEDRA.z - 4.0), 3.4, 0.05, agua).scale.x = 1.7
	_ocupar(PEDRA.x, PEDRA.z - 4.2, 4.6, 2.2)
	for j in 16:
		var a := TAU * j / 16
		_rocha(Vector3(PEDRA.x + cos(a) * 5.7, -0.12, PEDRA.z - 4.0 + sin(a) * 3.3), Vector3.ONE * _rng.randf_range(0.18, 0.4), j)
		if j % 2:
			var s := Kit.modelo("samambaia")
			s.scale = Vector3.ONE * _rng.randf_range(0.5, 0.9)
			s.position = Vector3(PEDRA.x + cos(a) * 6.3, 0, PEDRA.z - 4.0 + sin(a) * 3.0)
			s.rotation.y = j
			l.add_child(s)
	l._roda(l, PEDRA + Vector3(0, 0.3, 0), 0.75, 0.6, Sala.velho("concreto"), 0.6)
	_parede(PEDRA + Vector3(0, 0.3, 0), Vector3(1.0, 0.6, 1.0))
	_ocupar(PEDRA.x, PEDRA.z, 0.6, 0.6)
	var ceu := l._cor(Color(0.80, 0.92, 1.0), 4.0)
	for j in 9:                                       # a fresta: torta, mais larga no meio
		l._bloco(l, Vector3(PEDRA.x - 3.0 + j * 0.75, 7.03, PEDRA.z - 3.4 + 0.5 * sin(j * 1.7)), Vector3(1.1, 0.05, 0.25 + 0.75 * sin(PI * (j + 0.6) / 9.6)), ceu, false, Vector3(0, 0.6 * sin(j * 2.9), 0))
	_feixe = SpotLight3D.new()
	_feixe.position = Vector3(PEDRA.x, 7.0, PEDRA.z - 3.2)
	_feixe.rotation = Vector3(-PI / 2 + 0.12, 0, 0)
	_feixe.light_color = Color(0.80, 0.92, 1.0)
	_feixe.light_energy = 26.0
	_feixe.spot_range = 12.0
	_feixe.spot_angle = 34.0
	_feixe.light_volumetric_fog_energy = 7.0
	_feixe.shadow_enabled = true
	l.add_child(_feixe)
	l._luz(l, Vector3(PEDRA.x, 2.2, PEDRA.z - 2), Color(0.66, 0.84, 0.95), 3.4, 14.0)
	for q: Vector3 in [Vector3(13, 4.6, -78), Vector3(4, 4.0, -84), Vector3(22, 4.0, -84)]:
		l._luz(l, q, Color(0.54, 0.70, 0.84), 2.4, 14.0)
	_gravador = Kit.modelo("Gravador")
	_gravador.position = PEDRA + Vector3(0, 0.67, 0)
	l.add_child(_gravador)
	_caixa = Kit.fonte3d(l, 60, 3)
	_caixa.position = PEDRA + Vector3.UP
	_caixa.stream = Kit.som("lia_vem")
	oferta = l._ponto(l, PEDRA + Vector3(0, 0.8, 0), "Deixar o gravador com a voz de Lia", 1.0, 2.2)
	oferta.usado.connect(_deixar_voz)
	var g := Kit.fonte3d(l, 26, -6)
	g.position = PEDRA
	g.stream = Kit.som("gotas_loop")
	g.play()

# ---------- estado ----------

func guardar() -> void:
	super()
	if Missoes.partida.get("cena", -1) == numero:
		var p: Dictionary = Missoes.partida.duplicate()
		p["amp"] = amp
		Missoes.guardar_partida(p)

func continuar(e: Dictionary) -> void:
	amp = e.get("amp", 0)
	super(e)

func repor() -> void:
	_cena += 1
	var s: int = Missoes.passo[missao]
	_falando = false
	_som_em = Vector3.INF
	_som_t = 0.0
	_quieto = 0.0
	_tocadas = [false, false, false]
	eventos.erase("saida")
	if s < 5:
		amp = 0
	elif s == 6 and amp not in [1, 2]:
		amp = 1
	elif s > 6:
		amp = 3
	for i in 3:
		_alavancas[i].rotation.x = 0.7 if s > 0 and ORDEM[i] == Missoes.final else -0.35
	for i in 2:
		_mostrar_amp(i)
	_apagar(s in [1, 2, 3, 4])
	_lamina1.position.y = 2.55 if s == 4 else 0.0
	_lamina2.position.y = 2.55 if s in [1, 2] or s in range(5, 8) else 0.0
	_porta_carga.position.y = 2.55 if s >= 10 else 0.0
	_grade.position.y = 2.6
	_gravador.visible = s == 14
	_trancar_nucleo(not (s in [1, 2] or s >= 10))
	_mostrar_porta(1.0 if s in [1, 2, 5, 6, 7] or s >= 10 else 0.0)
	_por_ela(s)
	if s == 14:
		_som_em = PEDRA
	_acertar()

func _por_ela(s: int) -> void:
	ela.profundo = false
	ela.cada = Vector2(11, 18)
	ela.ronda = RONDA2
	match s:
		3, 4:
			ela.ronda = [Vector3(-1.5, 0, -4.6), Vector3(1.5, 0, -4.8)] as Array[Vector3]
			ela.recolher(Vector3(0, 0, -4.6))
			ela.cada = Vector2(900, 999)
			ela._voz_t = 900
		8, 9:
			ela.ronda = [Vector3(-1.2, 0, -25.6), Vector3(1.2, 0, -25.6)] as Array[Vector3]
			ela.recolher(Vector3(0, 0, -25.4))
		11, 12, 13:
			_ronda_perto(BOCAS[s - 11])
			ela.recolher(livre_centro(BOCAS[s - 11]))
		14:
			_ronda_perto(PEDRA)
			ela.recolher(livre_centro(PEDRA + Vector3(0, 0, 2)))
		_:
			ela.recolher(FUNDO)
			ela.profundo = s in [0, 10]
			if s in [1, 2, 5, 6, 7]:
				ela._rondar()

func _ronda_perto(p: Vector3) -> void:
	var v: Array[Vector3] = []
	for q: Vector3 in [Vector3(0, 0, 0), Vector3(2, 0, 2), Vector3(-2, 0, 2), Vector3(1.5, 0, -1.5), Vector3(-1.5, 0, -1.5)]:
		v.append(livre_centro(p + q))
	ela.ronda = v

func _acertar() -> void:
	var s: int = Missoes.passo[missao]
	bobina.ativo = false
	falar_nome.ativo = false
	for i in 3:
		alavancas[i].ativo = s == 0 and not _falando
	painel.ativo = s == 8 and not _falando
	elevador.ativo = s in [0, 9] and not _falando
	elevador.texto = "Voltar à aldeia e pensar" if s == 0 else "Subir"
	contrapeso.ativo = s == 2
	responder.ativo = s == 3 and not _falando
	for i in 2:
		amplis[i].ativo = s in [5, 6] and amp & (1 << i) == 0
	for i in 3:
		bocas[i].ativo = s == 10 + i and _som_em != BOCAS[i]
	oferta.ativo = s == 13
	manivela.ativo = s == 14

func _mostrar_porta(k: float) -> void:
	super(k)
	_luz_porta.visible = not _escuro

func _trancar_nucleo(sim: bool) -> void:              # sim: ela nao passa pela porta do Nucleo
	for c in _passagem_livre:
		_malha.grade.set_point_solid(c, sim)

func _mostrar_amp(i: int) -> void:
	_amp_luz[i].material_override = l._cor(Color(0.25, 1.0, 0.45) if amp & (1 << i) else Color(1, 0.2, 0.1), 3.0)

## Sem energia so fica a lanterna. Guarda o que apagou para acender de novo se a escolha recomecar.
func _apagar(sim: bool) -> void:
	if sim == _escuro:
		return
	_escuro = sim
	if sim:
		for n: Node in l.find_children("*", "OmniLight3D", true, false):
			_apagadas.append([n, "visible", n.visible])
			n.visible = false
		for n: MeshInstance3D in l.find_children("*", "MeshInstance3D", true, false):
			var m := n.material_override as StandardMaterial3D
			if m and m.emission_enabled:
				_apagadas.append([m, "emission_enabled", true])
				m.emission_enabled = false
		_zumbido.stop()
	else:
		for q: Array in _apagadas:
			if is_instance_valid(q[0]):
				q[0].set(q[1], q[2])
		_apagadas.clear()
		_zumbido.play()
	_amb.ambient_light_energy = 0.34 if sim else 0.75

func alvo(id: String) -> Vector2:
	if id != missao or Missoes.feita(id):
		return Vector2.INF
	match Missoes.passo[id]:
		0, 8: return Vector2(0, -37.8)
		1: return Vector2(0, -26) if davi.global_position.z < -28 else Vector2(0, -2)
		2, 3: return Vector2(0.8, -1.2)
		4: return Vector2(0, 34)
		5, 6:
			for i in 2:
				if amp & (1 << i) == 0:
					return Vector2(AMPS[i].x, AMPS[i].z)
		7: return Vector2(0, -30)
		9: return Vector2(ELEVADOR.x + 1, ELEVADOR.z)
		10, 11, 12: return Vector2(BOCAS[Missoes.passo[id] - 10].x, BOCAS[Missoes.passo[id] - 10].z)
		13: return Vector2(PEDRA.x, PEDRA.z)
		14: return Vector2(10.3, -69.4)
	return Vector2.INF

func _ir(para: int, onde := Vector2.INF) -> void:
	Missoes.saltar(missao, para)
	if onde != Vector2.INF:
		abrigar(onde)
	_acertar()

func _mover(n: Node3D, y: float, s: float) -> void:
	_porta_som(n.global_position)
	create_tween().tween_property(n, "position:y", y, s).set_trans(Tween.TRANS_SINE)

func _abrir_folhas(sim: bool, s := 2.5) -> void:
	_porta_som(PORTA)
	create_tween().tween_method(_mostrar_porta, 0.0 if sim else 1.0, 1.0 if sim else 0.0, s)

# ---------- a escolha ----------

func _puxar(i: int) -> void:
	alavancas[i].progresso = 0.0
	if _falando or Missoes.passo[missao] != 0:
		return
	if i == 2 and not Missoes.feita("frequencia"):
		davi._tocar(Kit.som("clique"), 0, 0.6)
		legenda.emit("DAVI — Trancada por rádio. O sinal daqui não chega na porta.\nFaltam as três torres da floresta: tarefa Três Torres Mudas.", 8.0)
		return
	Missoes.final = ORDEM[i]
	davi._tocar(Kit.som("batida"), -6, 1.3)
	create_tween().tween_property(_alavancas[i], "rotation:x", 0.7, 0.35)
	Missoes.saltar(missao, [1, 5, 10][i])
	guardar()
	_acertar()
	match i:
		0: _comecar_silencio()
		1: _comecar_porta()
		2: _comecar_caminho()

func _comecar_silencio() -> void:
	davi._tocar(Kit.som("energia_cai"), 2, 1)
	_apagar(true)
	Mochila.bateria = 1.0
	Mochila.mudou.emit()
	if not await _conversa([["", "DAVI — Desculpa, Tomé.", 3.0]]):
		return
	_trancar_nucleo(false)
	_abrir_folhas(true, 1.2)
	_mover(_lamina2, 2.55, 1.0)
	ela.profundo = false
	ela._rondar()
	_dizer("escuro", "Sem energia, nada fica trancado. Ela também não.\nLanterna: ela não vê luz. Fita: ela ainda ouve.", 6.5)

func _comecar_porta() -> void:
	davi._tocar(Kit.som("gerador_liga"), -4, 1.1)
	if not await _conversa([["", "DAVI — Você soltou os animais para esconder uma coisa só.", 4.2], ["", "DAVI — Eu não vou esconder mais nada.", 3.4]]):
		return
	_abrir_folhas(true)
	_lamina2.position.y = 2.55
	if Missoes.rede == "aberta" and Missoes.passo[missao] == 5:       # as torres da floresta ja levam metade do sinal
		_ligar(0)
		_dizer("rede17", "As torres da floresta já levam o sinal para fora. Falta um amplificador só.", 6.0)
	ela.profundo = false
	ela._rondar()
	_dizer("chiado", "O chiado dos rádios dói nela: aqui no Núcleo ela não entra.", 5.0)

func _comecar_caminho() -> void:
	davi._tocar(Kit.som("gerador_liga"), -4, 0.9)
	_mover(_porta_carga, 2.55, 2.5)
	if not await _conversa([["", "DAVI — Iara falou de uma gruta com água, do outro lado da serra.", 4.4], ["", "DAVI — A Lia dizia: vem cá, devagar. Ela vai lembrar.", 4.2]]):
		return
	_trancar_nucleo(false)
	_abrir_folhas(true)
	_dizer("guia", "Da voz de Lia ela nunca se cansa. Chame e siga na frente:\nela vem até o som. Os nichos do lado são seguros.", 7.0)

# ---------- silencio ----------

func _trancar() -> void:
	if Missoes.passo[missao] != 2:
		return
	Missoes.saltar(missao, 3)
	create_tween().tween_property(_lamina2, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _esperar(0.22)
	davi._tocar(Kit.som("batida"), 2, 0.9)
	abrigar(Vector2(0, 0.6))
	_por_ela(3)
	_quieto = 0.0
	_acertar()
	if not await _conversa([["davi_imitado", "— Davi Moura.", 3.6], ["", "Ela está encostada na porta.", 3.6]]):
		return
	davi._tocar(Kit.som("radio_lia"), -4, 0.92)
	legenda.emit("— Davi. Eu estou aqui embaixo. Vem me buscar.", 4.8)

func _respondeu() -> void:
	if _falando:
		return
	_quieto = 0.0
	if not await _conversa([["", "DAVI — Lia?", 1.8], ["batida", "Ela bate na porta. Você respondeu, e chamar funcionou.", 4.6], ["davi_imitado", "— Davi Moura.", 3.4]]):
		return
	_quieto = 0.0

func _calou() -> void:
	if not await _conversa([["", "DAVI — Não.", 2.4], ["respiro", "Ela para de chamar.", 4.0]]):
		return
	_ir(4, Vector2(0, 3.0))
	_mover(_lamina1, 2.55, 1.6)

# ---------- porta aberta ----------

func _ligar(i: int) -> void:
	if amp & (1 << i) != 0:
		return
	amp |= 1 << i
	_mostrar_amp(i)
	davi._tocar(Kit.som("gerador_liga"), -2, 1.2)
	Ruido.emitir(AMPS[i], 9)
	if amp == 3:
		_ir(7)
	else:
		_ir(6)
	guardar()
	_acertar()

func _voltou() -> void:
	_ir(8, Vector2(0, -33))
	_abrir_folhas(false, 0.8)
	_trancar_nucleo(true)
	_por_ela(8)

func _fim() -> void:                                  # o painel do meio, herdado do Nucleo
	_contar()

func _contar() -> void:
	if _falando or Missoes.passo[missao] != 8:
		return
	painel.progresso = 0.0
	eventos["contando"] = true
	_falando = true
	_acertar()
	var fita := [["davi_v5", "DAVI — E houve uma cidade que sabia, e calou. Tenho a fita.", 5.0]] if Missoes.fita == "levou" else []
	var tudo := await _conversa([
		["davi_v1", "DAVI — Aqui é Davi Moura, no Vale. Frequência 17.", 4.6],
		["davi_v2", "DAVI — Não houve acidente químico. Houve um animal que aprendeu a falar.", 5.8],
		["davi_v3", "DAVI — Queriam vender. Minha irmã trancou ele aqui e ficou.", 5.2],
		["davi_v4", "DAVI — O nome dela era Lia Moura. Escrevam isso.", 4.4]] + fita + [
		["mundo_1", "[rádio] — Vale, aqui é a guarda costeira. Repita a sua posição.", 5.2],
		["mundo_2", "[rádio] — Aqui é a Gênesis. Não toquem no animal. Estamos a caminho.", 5.6],
		["", "DAVI — Agora todos sabem. Os bons e os outros.", 4.2]])
	eventos.erase("contando")
	if not tudo:
		return
	_ir(9)
	guardar()

func _subir() -> void:
	elevador.progresso = 0.0
	if _falando:
		return
	if Missoes.passo[missao] == 0:
		eventos["aldeia"] = true
		davi._tocar(Kit.som("elevador"), -4, 1)
		terminou.emit()
		return
	davi._tocar(Kit.som("elevador"), -2, 1)
	_terminar()

# ---------- coexistencia ----------

func _chamar(i: int) -> void:
	if Missoes.passo[missao] != 10 + i or _som_em == BOCAS[i]:
		return
	for x in _caixas:
		x.stop()
	_tocadas[i] = true
	_som_em = BOCAS[i]
	_som_t = LONGA
	_pulso = 0.0
	ela.profundo = false
	davi._tocar(Kit.som("clique"), -4, 1.1)
	legenda.emit("[Lia] — Vem cá. Devagar. Isso.", 4.0)
	_acertar()

func _tocar_chamado(dt: float) -> void:
	if _som_em == Vector3.INF:
		return
	_som_t -= dt
	var sempre: bool = Missoes.passo[missao] == 14
	if _som_t <= 0 and not sempre:
		_som_em = Vector3.INF
		_acertar()
		return
	var a := _caixa if sempre else _caixas[BOCAS.find(_som_em)]
	if not a.playing:
		a.play()
	_pulso -= dt
	if _pulso < 0:
		_pulso = 2.0
		Ruido.distrair(_som_em, 70, "lia_vem")

func _deixar_voz() -> void:
	if Missoes.passo[missao] != 13:
		return
	_gravador.visible = true
	if Mochila.tem("gravador"):
		Mochila.emprestado = true
		Mochila.por("gravador", -1)
	_som_em = PEDRA
	_pulso = 0.0
	_ronda_perto(PEDRA)
	_ir(14, Vector2(4.0, -93.0))
	legenda.emit("DAVI — Fica com ela, Lia. Só a voz.", 4.0)

func _fechou() -> void:
	manivela.progresso = 0.0
	if Missoes.passo[missao] != 14 or _falando:
		return
	if ela.global_position.z > -76.0:
		legenda.emit("Ela ainda não está no fundo. Espere.", 3.0)
		return
	_falando = true
	manivela.ativo = false
	_trancar_grade()
	_mover(_grade, 0.0, 1.2)
	if not await _conversa([
		["", "Ela deitou ao lado do gravador.", 4.0],
		["lia_vem", "[Lia] — Vem cá. Devagar. Isso.", 4.4],
		["ela_vem", "— Vem cá. Devagar. Isso.", 5.0],
		["", "DAVI — Ela não está chamando ninguém. Só quis dizer também.", 4.8]]):
		return
	_terminar()

func _trancar_grade() -> void:
	ela.recolher(livre_centro(PEDRA + Vector3(1.6, 0, 0.6)))
	ela.profundo = true
	ela.rotation.y = 0.9
	_som_em = Vector3.INF

func _terminar() -> void:
	_falando = true
	eventos["saida"] = true
	Missoes.saltar(missao, FIM)
	eventos["fim"] = true
	terminou.emit()

# ---------- a cada quadro ----------

func _physics_process(dt: float) -> void:
	_t += dt
	var s: int = Missoes.passo[missao]
	if not _escuro:
		_piscar()
		for i in _coluna.size():
			_coluna[i].emission_energy_multiplier = 0.4 + (1.6 + 1.6 * int(amp == 3)) * maxf(0.0, sin(_t * 2.4 - i * 0.8))
	_tocar_chamado(dt)
	var p := davi.global_position
	if not davi.morto:
		match s:
			1:
				if p.z > -1.7 and sala_de(p) == "arquivo":
					_ir(2, Vector2(0, 1.0))
			3:
				if not _falando:
					_quieto += dt
					if _quieto > CALADO:
						_calou()
			4:
				if p.z < 24 and p.z > 14:
					_dizer("longe", "Atrás da porta, cada vez mais longe, alguém ainda chama o seu nome.", 5.0)
				if p.z > 32.0 and not eventos.has("fim"):
					_terminar()
			7:
				if p.z < -30.0:
					_voltou()
			10, 11, 12:
				if _tocadas[s - 10] and ela.distancia(BOCAS[s - 10]) < 2.4:
					_ronda_perto(BOCAS[s - 10])
					_ir(s + 1, [Vector2(12.5, -40), Vector2(18.5, -61.5), Vector2(12.5, -75)][s - 10])
	if eventos.has("contando"):                       # ela ouve ele falar e bate na porta
		_batida -= dt
		if _batida < 0:
			_batida = _rng.randf_range(2.4, 4.2)
			var b := Kit.fonte3d(self, 40, 0)
			b.position = PORTA + Vector3.UP
			b.stream = Kit.som("batida")
			b.play()
			b.finished.connect(b.queue_free)
	var perto := clampf(1.0 - (ela.distancia(p) - 1.5) / 9.0, 0, 1) if ela.estado != Imitadora.DORME and s not in [3, 4, 8, 9] else 0.0
	var quer := 0.0 if davi.morto else 0.7 if em_perigo() else 0.24 * perto
	_tensao.volume_db = linear_to_db(maxf(0.001, lerpf(db_to_linear(_tensao.volume_db), quer, 1.0 - exp(-2.5 * dt))))
