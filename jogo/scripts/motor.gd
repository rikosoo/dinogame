class_name Motor
extends Mata
## Secundaria Eles Ouvem o Motor: a ultima gravacao de um pesquisador, numa estacao de radio sem energia.
## Ligar o gerador chama os Deinonychus. Foi assim que a equipe morreu, e e assim que Davi sai de la:
## enquanto o motor ronca, eles so ouvem o motor.

const MISSAO := "motor"
const ONDE := Vector2(5.0, -58)                  # na cidade
const INICIO := Vector2(0, 62)
const CABANA := Vector2(0, -40)
const GERADOR := Vector2(17, -30)
const PAINEL := Vector2(3.4, -44.2)
const FUSIVEIS := [Vector2(-34, 12), Vector2(33, 6), Vector2(-27, -36)]
const RONDAS := [[[-22, 14], [-8, 4], [-14, -14], [-28, -24], [-26, -4]], [[24, 6], [10, 0], [14, -20], [24, -12], [30, -2]]]
const JANELAS := [Vector3(0, 1.55, 2.45), Vector3(-3.0, 1.55, 0), Vector3(3.0, 1.55, 0)]
const DURA := 48.0                               # segundos de gravacao
const TANQUE := 75.0                             # quanto o motor aguenta depois dela
const REGRA := "Eles caçam pelo som.\nAnde agachado. A luz da lanterna os afasta por um tempo."
const CORPOS := [["Bilhete de Mirela", ["“O fusível está comigo. Se eu não voltar, não liguem o gerador à noite. Eles vieram no segundo em que o motor pegou.”"]],
	["Bilhete de Raul", ["“Contei quatro. Ficam em volta do motor até o tanque secar. Não olham para mais nada.”"]],
	["Bilhete de Teodora", ["“Heitor quer gravar assim mesmo. Diz que alguém precisa ouvir. Pus trancas nas janelas da cabana.”"]]]
const FITA := [[1.0, "mot_1", "HEITOR — Aqui é Heitor Salles. Estação do Morro, noite doze. Sou o último.", 6.5],
	[10.0, "mot_2", "HEITOR — A Gênesis perguntou se eles atacam por fome. Não. Eles atacam o barulho.", 6.5],
	[19.0, "mot_3", "HEITOR — Eu liguei o motor para pedir socorro. Matei três pessoas com isso.", 6.5],
	[29.0, "mot_4", "HEITOR — Marquei no mapa todos os lugares onde ainda tem gente. Está atrás do rádio.", 6.5],
	[39.0, "mot_5", "HEITOR — Se você ligou isto, eles já estão aí. Deixe o motor roncar e saia andando.", 7.0]]

var bichos: Array[Cacador] = []
var fusiveis: Array[Ponto] = []
var painel: Ponto
var ligar: Ponto
var toca: Ponto
var mapa: Ponto
var janelas: Array[Ponto] = []
var tem := [false, false, false]
var tocando := -1.0
var motor := 0.0                                 # segundos de combustivel
var forca: Array[float] = [1.0, 1.0, 1.0]
var _bate_em := -1
var _t_bate := 0.0
var _som_motor: AudioStreamPlayer3D
var _luz_cabana: OmniLight3D
var _luz_motor: OmniLight3D
var _tabuas: Array[Node3D] = []
var _fumaca: Node3D
var _porta: StaticBody3D

func _ready() -> void:
	numero = 30
	missao = MISSAO
	meia = 66.0
	z_sul = 88.0
	z_norte = -76.0
	seguro = INICIO
	livres = [[INICIO, 8.0], [Vector2(0, 14), 13.0], [Vector2(-26, 8), 13.0], [Vector2(26, 2), 13.0], [Vector2(-22, -28), 14.0], [CABANA, 14.0], [GERADOR, 11.0]]
	trilhas = [[INICIO, Vector2(0, 14), 3.6], [Vector2(0, 14), CABANA, 4.0], [Vector2(0, 14), Vector2(-26, 8), 4.0], [Vector2(0, 14), Vector2(26, 2), 4.0], [Vector2(-26, 8), Vector2(-22, -28), 4.0], [Vector2(-22, -28), CABANA, 4.0], [Vector2(26, 2), GERADOR, 4.0], [GERADOR, CABANA, 4.0]]
	moitas = [[Vector2(-6, 20), 4.0], [Vector2(-24, 2), 4.4], [Vector2(24, 9), 4.4], [Vector2(-18, -22), 4.2], [Vector2(5, -14), 3.6], [Vector2(-7, -31), 3.4], [Vector2(6, 30), 3.0]]
	limpos = [[CABANA, 5.2], [GERADOR, 3.6]]
	encosta = 7.0
	barreiras = [[CABANA, 3.7, CABANA + Vector2(0, -4.2)]]
	desvios = [CABANA + Vector2(-5.0, 4), CABANA + Vector2(5, 4), CABANA + Vector2(5, -4), CABANA + Vector2(-8.6, 0), CABANA + Vector2(-5, -4.4)]
	_ar(Color(0.085, 0.115, 0.130), 0.018, Color(0.60, 0.78, 0.92), 0.95, Vector3(0.5, 0.8, 0.3))
	_volume_nevoa(Vector3(130, 6, 160), Vector3(0, 2.0, 0), 0.10, 2.0, 0.0, Color(0.55, 0.70, 0.76))
	_solo(Color(0.8, 0.95, 0.7, 1.0), Color(1.1, 0.95, 0.8, 0.0))
	_montar_pecas()
	_estacao()
	_mortos()
	_placa_de_volta(INICIO + Vector2(2.4, 3), 0.0, "Segure para voltar à cidade", "CIDADE")
	_criar_davi(seguro, 0)
	_verde(Color(0.7, 0.88, 0.7), 620)
	for i in 2:
		var b := _predador("deinonychus", RONDAS[i], 1)
		b.dados.visao = 20.0
		b.dados.regra = REGRA
		b.longe_de = [[INICIO, 16.0], [CABANA, 4.8]]
		bichos.append(b)
	for i in 2:                                       # os outros dois so vem pelo motor
		var b := _predador("deinonychus", [[GERADOR.x + 4.0 * (i * 2 - 1), GERADOR.y - 5.0]], 0)
		b.dados.visao = 12.0
		b.dados.regra = REGRA
		b.longe_de = [[INICIO, 16.0], [CABANA, 4.8]]
		bichos.append(b)
	Kit.fonte(self, "insetos_loop", -20).play()
	Kit.fonte(self, "vento_loop", -18).play()
	_comecou()

func _estacao() -> void:
	var mad := Sala.velho("madeira")
	var met := Sala.velho("metal")
	var g := l._grupo(CABANA)
	for q: Array in [[Vector3(-1.95, 1.4, 2.45), Vector3(2.4, 3.0, 0.16)], [Vector3(1.95, 1.4, 2.45), Vector3(2.4, 3.0, 0.16)], [Vector3(0, 0.45, 2.45), Vector3(1.6, 1.1, 0.16)], [Vector3(0, 2.55, 2.45), Vector3(1.6, 0.7, 0.16)],
		[Vector3(-1.95, 1.4, -2.45), Vector3(2.4, 3.0, 0.16)], [Vector3(1.95, 1.4, -2.45), Vector3(2.4, 3.0, 0.16)], [Vector3(0, 2.6, -2.45), Vector3(1.6, 0.6, 0.16)]]:
		l._bloco(g, q[0], q[1], mad)
	for s: float in [-1.0, 1.0]:
		for q: Array in [[Vector3(s * 3.05, 1.4, -1.6), Vector3(0.16, 3.0, 1.7)], [Vector3(s * 3.05, 1.4, 1.6), Vector3(0.16, 3.0, 1.7)], [Vector3(s * 3.05, 0.45, 0), Vector3(0.16, 1.1, 1.6)], [Vector3(s * 3.05, 2.55, 0), Vector3(0.16, 0.7, 1.6)]]:
			l._bloco(g, q[0], q[1], mad)
	l._bloco(g, Vector3(0, 2.98, 0), Vector3(6.8, 0.14, 5.6), met)
	l._bloco(g, Vector3(0, 0.0, 0), Vector3(6.0, 0.12, 4.8), mad)
	_luz_cabana = l._luz(g, Vector3(0, 2.4, 0), Color(1.0, 0.74, 0.44), 0.0, 9.0, true)
	l._bloco(g, Vector3(-1.4, 0.85, 1.9), Vector3(2.6, 0.1, 0.8), mad)
	l._bloco(g, Vector3(-1.6, 1.15, 2.0), Vector3(1.0, 0.5, 0.4), l._cor(Color(0.16, 0.18, 0.16)))
	toca = l._ponto(g, Vector3(-1.6, 1.15, 1.7), "Ouvir a última gravação", 0.0, 2.2)
	toca.usado.connect(_ouvir)
	mapa = l._ponto(g, Vector3(-2.4, 1.4, 1.9), "Pegar o mapa de Heitor", 0.0, 2.4)
	l._bloco(mapa, Vector3.ZERO, Vector3(0.5, 0.36, 0.02), l._cor(Color(0.80, 0.74, 0.58), 0.1, 0.9), false, Vector3(-0.2, 0, 0.05))
	mapa.usado.connect(_pegou_mapa)
	for i in 3:
		var j := l._ponto(g, JANELAS[i] * Vector3(0.9, 1, 0.82), "Segure a tranca da janela", 1.1, 2.4)
		j.usado.connect(_segurou.bind(i))
		janelas.append(j)
		var t := Node3D.new()
		t.position = JANELAS[i]
		t.rotation.y = 0.0 if i == 0 else PI / 2
		g.add_child(t)
		for k in 3:
			l._bloco(t, Vector3(0, -0.36 + k * 0.36, 0), Vector3(1.7, 0.15, 0.07), mad, false, Vector3(0, 0, 0.04 * (k - 1)))
		_tabuas.append(t)
	_porta = _parede(_em(CABANA + Vector2(0, -2.45), 1.2), Vector3(1.6, 2.6, 0.2))
	var folha_ := l._bloco(_porta, Vector3.ZERO, Vector3(1.6, 2.4, 0.12), met, false)
	folha_.name = "folha"
	_porta.remove_meta("invisivel")
	for k in 7:                                       # a torre de radio atras, com a luz vermelha que se ve de longe
		l._bloco(g, Vector3(-6.0, 2.0 + k * 3.0, 2.0), Vector3(1.6 - k * 0.18, 0.1, 1.6 - k * 0.18), met, false)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		l._bloco(g, Vector3(-6.0 + s.x * 0.45, 10.0, 2.0 + s.y * 0.45), Vector3(0.12, 21, 0.12), met, true, Vector3(-s.y * 0.035, 0, s.x * 0.035))
	l._bola(g, Vector3(-6.0, 20.9, 2.0), 0.28, l._cor(Color(1.0, 0.10, 0.06), 4.0))
	l._luz(g, Vector3(-6.0, 21.0, 2.0), Color(1.0, 0.12, 0.08), 3.0, 24.0)
	for q: Vector2 in [Vector2(-2, -1), Vector2(2, -1), Vector2(-2, 1.4), Vector2(2, 1.4), Vector2(-6, 2)]:
		_obstaculo(CABANA.x + q.x, CABANA.y + q.y, 2.2)
	painel = l._ponto(l._grupo(PAINEL, PI / 2 + 0.9), Vector3(0, 1.2, 0), "Segure para pôr os três fusíveis", 1.8, 2.4)
	l._bloco(painel, Vector3.ZERO, Vector3(0.8, 1.0, 0.24), met)
	l._bloco(painel, Vector3(0, -0.9, 0), Vector3(0.14, 1.2, 0.14), met)
	painel.usado.connect(_pos_fusiveis)
	var m := l._grupo(GERADOR)
	l._modelo(m, "Gerador", Vector3(0, 0, 0), Vector3(0, PI, 0), 1.0)
	l._bloco(m, Vector3(0, 0.8, 0), Vector3(2.0, 1.6, 1.4), l._cor(Color(0.1, 0.1, 0.1))).visible = false
	for s: Vector2 in [Vector2(-2, -1.6), Vector2(2, -1.6), Vector2(-2, 1.6), Vector2(2, 1.6)]:
		l._bloco(m, Vector3(s.x, 1.4, s.y), Vector3(0.14, 3.0, 0.14), mad)
	l._bloco(m, Vector3(0, 2.95, 0), Vector3(4.8, 0.08, 4.0), met, false, Vector3(0.05, 0, 0))
	_luz_motor = l._luz(m, Vector3(0, 2.4, 0.8), Color(1.0, 0.66, 0.36), 0.0, 12.0)
	_obstaculo(GERADOR.x, GERADOR.y, 1.6)
	ligar = l._ponto(m, Vector3(0, 1.1, 0.9), "Segure para ligar o gerador", 2.4, 2.6)
	ligar.girou.connect(func() -> void: davi._tocar(Kit.som("manivela"), -4, 0.9))
	ligar.usado.connect(_ligou)
	_som_motor = Kit.fonte3d(m, 130, 3)
	_som_motor.stream = Kit.som("gerador_loop")

## Tres da equipe, cada um com um fusivel e uma folha.
func _mortos() -> void:
	for i in 3:
		var q: Vector2 = FUSIVEIS[i]
		Restos.corpo(self, _em(q), i * 2.1, ["Nilda", "Bento", "Nilda"][i], true, i == 1)
		Restos.rastro(self, [q + Vector2(5, 3), q], altura, 0.9, 0.9)
		var g := l._grupo(q + Vector2(1.0, 0.7))
		l._luz(g, Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.45), 0.5, 3.0)
		var f := l._ponto(g, Vector3(0, 0.12, 0), "Pegar o fusível", 0.0, 2.4)
		l._modelo(f, "Fusivel", Vector3.ZERO, Vector3(0, 0.6, PI / 2), 1.0)
		f.usado.connect(_pegou.bind(i))
		fusiveis.append(f)

# ---------- estado ----------

func repor() -> void:
	super()
	if passo() in [4, 5]:                             # morreu com o motor ligado: volta a hora de ligar
		Missoes.passo[MISSAO] = 4
	var s := passo()
	tocando = -1.0
	motor = 0.0
	_som_motor.stop()
	_bate_em = -1
	forca = [1.0, 1.0, 1.0]
	if s >= 3:
		tem = [true, true, true]
	if s >= 3 and s < 6:
		seguro = CABANA + Vector2(0, 0.6) if s == 3 else GERADOR + Vector2(-3.4, 3.6)
		davi.reviver(_em(seguro, 0.15), 0.0)
	if s == 6:
		_motor_ligado()
		seguro = CABANA + Vector2(0, 0.6)
		davi.reviver(_em(seguro, 0.15), PI)
	for i in 4:
		var b := bichos[i]
		b.recolher()
		b.sossego = false
		if i < 2 and s < 6:
			b.comecar(RONDAS[i], 2 if davi.global_position.z > 0 else 0)
			b.acordar(davi.global_position)
		elif s == 6:
			_em_volta(i, true)
	acertar()

func acertar() -> void:
	var s := passo()
	for i in 3:
		fusiveis[i].ativo = s in [1, 2] and not tem[i]
		fusiveis[i].visible = fusiveis[i].ativo
		janelas[i].ativo = s == 5 and forca[i] < 0.75
	painel.ativo = s == 3
	ligar.ativo = s == 4 and motor <= 0
	toca.ativo = s == 5 and tocando < 0
	mapa.ativo = s == 6 and not Missoes.tem("mapa_heitor")
	mapa.visible = not Missoes.tem("mapa_heitor")
	volta.ativo = s != 5
	_porta.collision_layer = 1 if tocando >= 0 else 0
	_porta.get_node("folha").visible = tocando >= 0
	_luz_cabana.light_energy = 1.7 if motor > 0 else 0.0
	_luz_motor.light_energy = 2.2 if motor > 0 else 0.0

func levando() -> Array:
	var n := tem.count(true)
	return [tr("Fusíveis: %d de 3") % n] if n > 0 and passo() in [1, 2, 3] else [tr("Combustível: %d s") % int(motor)] if passo() == 6 and motor > 0 else []

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	match passo():
		1: return CABANA + Vector2(0, -4)
		2:
			var p := Vector2(davi.global_position.x, davi.global_position.z)
			var melhor := Vector2.INF
			for i in 3:
				if not tem[i] and (melhor == Vector2.INF or p.distance_to(FUSIVEIS[i]) < p.distance_to(melhor)):
					melhor = FUSIVEIS[i]
			return melhor
		3: return PAINEL
		4: return GERADOR + Vector2(0, 2)
		5: return CABANA
		6: return INICIO + Vector2(2.4, 3) if Missoes.tem("mapa_heitor") else CABANA
	return Vector2.INF

func folha() -> Dictionary:
	return {"area": Rect2(-46, -62, 92, 136), "mato": 70, "vias": trilhas.map(func(t: Array) -> Array: return [t[0], t[1]]), "marcas": [["Cabana do rádio", CABANA], ["Gerador", GERADOR]], "saidas": [["Cidade Abandonada", INICIO]]}

# ---------- acoes ----------

func _pegou(i: int) -> void:
	if tem[i]:
		return
	tem[i] = true
	davi._tocar(Kit.som("item"), -6, 0.9)
	if not ler(CORPOS[i][0], CORPOS[i][1]):
		legenda.emit(CORPOS[i][1][0], 6.0)
	seguro = Vector2(davi.global_position.x, davi.global_position.z)
	Missoes.avancar(MISSAO, 1)
	if tem.count(true) == 3:
		Missoes.avancar(MISSAO, 2)
	acertar()

func _pos_fusiveis() -> void:
	if Missoes.avancar(MISSAO, 3):
		davi._tocar(Kit.som("chapa"), -6, 1.2)
		seguro = CABANA + Vector2(0, 0.6)
		legenda.emit("Falta o gerador. Assim que ele pegar, corra para a cabana e feche a porta.", 5.5)
		acertar()

func _motor_ligado() -> void:
	motor = TANQUE + (DURA if passo() < 6 else 0.0) + 25.0
	_som_motor.play()

func _ligou() -> void:
	ligar.progresso = 0.0
	if not Missoes.avancar(MISSAO, 4):
		return
	davi._tocar(Kit.som("gerador_liga"), 4, 1.0)
	_motor_ligado()
	acertar()
	davi.cam.tremor = 0.5
	legenda.emit("O motor pegou. A mata inteira ouviu.", 4.0)
	var esta := _cena
	await _esperar(2.2)
	if esta != _cena or not is_inside_tree():
		return
	Kit.fonte(self, "pio_grito", 0).play()
	for i in 4:                                       # a guia ainda da tempo de correr ate a cabana
		bichos[i].recolher()
		bichos[i].comecar([[[-34, -26], [30, 8], [26, 4], [-28, 10]][i], [GERADOR.x + 3.6 * cos(i * 1.6), GERADOR.y + 3.6 * sin(i * 1.6)]], 0)
		bichos[i].acordar(davi.global_position)
		bichos[i].i = 1
		bichos[i].dados.ronda = 5.2

## Em volta do motor, sem olhar para mais nada.
func _em_volta(i: int, ja := false) -> void:
	var r := []
	for k in 5:
		var a := i * TAU / 4 + k * 1.35
		r.append([GERADOR.x + cos(a) * (3.4 + i % 2), GERADOR.y + sin(a) * (3.4 + i % 2)])
	bichos[i].sossego = true
	bichos[i].dados.ronda = 2.4
	if ja:
		bichos[i].comecar(r, 0)
		bichos[i].acordar(_em(GERADOR))
	else:
		bichos[i].rota = r
		bichos[i].i = 0
		bichos[i].parar()

func _ouvir() -> void:
	if passo() != 5 or tocando >= 0:
		return
	tocando = 0.0
	_t_bate = 7.0
	davi._tocar(Kit.som("porta_aco"), -2, 1.0)
	acertar()
	legenda.emit("A porta trava. A fita começa a girar.", 3.0)

func _segurou(i: int) -> void:
	janelas[i].progresso = 0.0
	forca[i] = 1.0
	davi._tocar(Kit.som("batida_aco"), -6, 1.3)
	if _bate_em == i:
		_bate_em = -1
		_t_bate = 3.4
	acertar()

func _pegou_mapa() -> void:
	if not Missoes.pegar("mapa_heitor"):
		return
	davi._tocar(Kit.som("pagina"), -2, 1.0)
	revelar()
	legenda.emit("O mapa de Heitor marca as tarefas da floresta que faltavam. O motor ainda ronca: saia andando, em silêncio.", 6.5)
	acertar()

## A recompensa: tudo o que ainda nao foi achado na floresta aparece no mapa.
static func revelar() -> int:
	var n := 0
	for id: String in Missoes.LISTA:
		if not Missoes.achada(id) and Missoes.LISTA[id].pista != Vector2.INF and Missoes.LISTA[id].pista != Vector2.ZERO:
			Missoes.achar(id)
			n += 1
	Missoes.seguida = MISSAO
	return n

func _physics_process(dt: float) -> void:
	_t += dt
	_pulsar(dt)
	var p := davi.global_position
	var q := Vector2(p.x, p.z)
	var s := passo()
	if davi.morto:
		return
	if s == 1 and q.distance_to(CABANA) < 13:
		Missoes.avancar(MISSAO, 1)
		if tem.count(true) == 3:
			Missoes.avancar(MISSAO, 2)
		legenda.emit("Sem energia. O painel pede três fusíveis, e a equipe que os tinha não voltou.", 5.5)
		acertar()
	if motor > 0:
		motor -= dt
		if s == 5 and tocando < 0:                    # ainda correndo para a cabana
			motor = maxf(motor, TANQUE)
		if motor <= 0:
			_som_motor.stop()
			davi._tocar(Kit.som("motor_morre"), 0, 1.0)
			legenda.emit("O tanque secou. O silêncio volta, e eles também.", 4.5)
			acertar()
			for i in 4:
				bichos[i].sossego = false
				bichos[i].comecar(RONDAS[i % 2], i)
				bichos[i].parar()
	if s == 5 and tocando >= 0:
		_na_cabana(dt, q)

func _na_cabana(dt: float, _q: Vector2) -> void:
	var antes := tocando
	tocando += dt
	for f: Array in FITA:
		if antes < f[0] and tocando >= f[0]:
			davi._tocar(Kit.som(f[1]), 0, 1.0)
			legenda.emit(f[2], f[3])
	_t_bate -= dt
	if _bate_em < 0 and _t_bate <= 0 and tocando < DURA - 8:
		_bate_em = _rng.randi() % 3
		_t_bate = 0.0
		var b := bichos[_bate_em]
		var fora: Vector3 = JANELAS[_bate_em] * Vector3(1.75, 0, 1.9)
		b.sossego = true
		b.colocar(_em(CABANA + Vector2(fora.x, fora.z)), _em(CABANA))
		_dizer("tranca", "Eles estão batendo nas janelas. Segure a tranca da que estiver cedendo.", 5.0)
	if _bate_em >= 0 and _t_bate <= 0:
		_t_bate = 1.5
		forca[_bate_em] -= 0.17 * Nivel.sente()
		var b := bichos[_bate_em]
		if not b.ocupado:
			b.agir("Golpe" if b.anim.has_animation("Golpe") else "Alerta", "garra1", 6)
		Kit.fonte3d(_tabuas[_bate_em], 30, 4).stream = Kit.som("batida")
		(_tabuas[_bate_em].get_child(-1) as AudioStreamPlayer3D).play()
		davi.cam.tremor = maxf(davi.cam.tremor, 0.45)
		acertar()
		if forca[_bate_em] <= 0:
			forca[_bate_em] = 0.45
			davi.ferir(Nivel.dano(1), _em(CABANA) + JANELAS[_bate_em], "Eles entram pela janela que cede.\nSegure a tranca de quem estiver batendo.")
	for i in 3:
		_tabuas[i].rotation.z = (1.0 - forca[i]) * 0.28 * sin(_t * 23.0) if i == _bate_em else (1.0 - forca[i]) * 0.10
	if tocando >= DURA:
		tocando = -1.0
		_bate_em = -1
		Missoes.avancar(MISSAO, 5)
		seguro = CABANA + Vector2(0, 0.6)
		motor = TANQUE
		for i in 4:
			_em_volta(i, i < 3)
		legenda.emit("As batidas pararam. Eles voltaram para o motor. Pegue o mapa e saia.", 5.0)
		acertar()

func _sair() -> void:
	if passo() == 6:
		if not Missoes.tem("mapa_heitor"):
			volta.progresso = 0.0
			legenda.emit("Falta o mapa de Heitor, atrás do rádio.", 3.0)
			return
		if not em_perigo():
			Missoes.avancar(MISSAO, 6)
	super()

# ---------- na cidade ----------

static func montar(c: Cidade) -> void:
	var g := c.l._grupo(ONDE, -0.4)
	var met := Sala.velho("metal")
	c.l._bloco(g, Vector3(0, 0.5, 0), Vector3(1.1, 1.0, 0.6), met)
	c.l._bloco(g, Vector3(0, 1.2, 0), Vector3(0.7, 0.4, 0.4), c.l._cor(Color(0.16, 0.18, 0.16)), false)
	c.l._bloco(g, Vector3(0.3, 2.0, 0), Vector3(0.02, 1.4, 0.02), met, false)
	c._obstaculo(ONDE.x, ONDE.y, 0.9)
	if Missoes.feita(MISSAO) or not Missoes.feita("mesa"):
		return
	c.l._bola(g, Vector3(0.24, 1.26, 0.21), 0.03, c.l._cor(Color(1.0, 0.3, 0.1), 3.0))
	c.l._luz(g, Vector3(0, 1.5, 0.7), Color(1.0, 0.5, 0.28), 0.8, 4.0)
	var som := Kit.fonte3d(g, 26, -8)
	som.stream = Kit.som("estatica_loop")
	som.play()
	var e := c.l._ponto(g, Vector3(0, 1.2, 0.3), "Segure para seguir o sinal de rádio", 1.0, 2.4)
	e.usado.connect(func() -> void:
		e.progresso = 0.0
		if c.em_perigo():
			c.legenda.emit("Agora não.", 2.0)
			return
		if c.eventos.has("vai"):
			return
		c.eventos["vai"] = 30
		Missoes.achar(MISSAO)
		c.abrigar(ONDE + Vector2(-1.8, 1.6))
		c.terminou.emit())

static func chamar(c: Regiao) -> void:
	Missoes.achar(MISSAO)
	c.legenda.emit("[rádio] — “...noite doze. Estação do Morro. Sou o último...” O sinal vem de um rádio no norte da cidade.", 6.5)
