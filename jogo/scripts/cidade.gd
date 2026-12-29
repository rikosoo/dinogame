class_name Cidade
extends Bairro
## Missao 8, Mesa Posta. A entrada da cidade: uma casa com a mesa servida, um bando de Compsognathus que rouba
## o que brilha e troca por comida, e o dono da avenida, que atende quando eles gritam.
## O centro, ao norte da barricada, ja esta de pe para as missoes seguintes.

const COMECO := Vector2(0, 74)
const CASA := Vector2(-13.2, 46)
const CORREIO := Vector2(-15, -6)
const LARGO := Vector2(24, 9)                   # o meio da praca, com o chafariz
const LATA := Vector2(20.6, 13.0)
const NINHO := Vector2(28.4, 5.2)
const NORTE := -78.0
const GRITOS := [99.0, 2.4, 1.5, 0.9]           # quantos gritos ate ele vir, por dificuldade
const REGRA := "Os pequenos gritam, e o T. rex vem ver.\nAnde devagar perto deles e entre em um prédio quando ele chegar."

var pequenos: Array[Vulto] = []
var dono: Dono
var manada: Pasto                               # a grama da praca ainda alimenta alguem
var alarme := 0.0
var gritos := 0
var mesa: Ponto
var chave: Ponto
var lata: Ponto
var oferta: Ponto
var porta: Ponto
var planta: Ponto
var volta: Ponto
var com_chave: Vulto
var _comendo := false
var _brilho: Node3D
var _folha: Node3D
var _tranca: StaticBody3D
var _lata_no_chao: Node3D
var _mudo := 0.0
var _fica := 0.0
var _bate := 0.0
var _coracao: AudioStreamPlayer
var _ao_longe: Vulto
var caos: Caos
var escola: Ponto                                # a porta da escola, para Vinte e Tres Nomes
var _sino: AudioStreamPlayer3D
var _t_sino := 6.0
var portas := Portas.new()                      # a secundaria Chave de Oito Toneladas

func piso(p: Vector3) -> Array:
	if abrigado(p):
		return ["Madeira", 1.0]
	return ["Capim", 0.9] if Rect2(10, -11, 32, 43).has_point(Vector2(p.x, p.z)) else ["Concreto", 1.0]

func dentro(p: Vector3) -> bool:
	return absf(p.x - CASA.x) < 3.5 and absf(p.z - CASA.y) < 4.5 or absf(p.x - CORREIO.x) < 6.0 and absf(p.z - CORREIO.y) < 4.0

## Onde o dono nao alcanca: os predios da historia, as lojas abertas e as bancas.
func abrigado(p: Vector3) -> bool:
	return dentro(p) or portas.dentro(p)

func _ready() -> void:
	numero = 8
	missao = "mesa"
	meia = 90.0
	z_sul = 100.0
	z_norte = -260.0
	seguro = COMECO
	ruas = [Rect2(-7.6, -84, 15.2, 166), Rect2(-70, -26.6, 140, 13.2), Rect2(6, -14, 37, 47)]
	_rng.seed = 57
	_entardecer()
	_asfalto()
	_fechar(4.0)
	_montar_pecas()
	_quarteiroes()
	_a_casa()
	_o_correio()
	_a_praca()
	_na_rua()
	Motor.montar(self)
	_mato()
	_porta_da_escola()
	portas.montar(self)
	_criar_davi(seguro, 0)
	caos = Caos.criar(self)
	caos.cidade()
	Rugidos.criar(self, davi, ["urro", "bramido"], 50, 110)
	for i in 9:
		var v := _novo("compsognathus", _em(_canto(i)), _rng.randf_range(0.92, 1.12))
		v.desviar = _na_calcada
		v.rodear = _em_volta
		v.corpo = 0.16
		v.giro = 7.0
		v.set_meta("casa", _canto(i))
		v.set_meta("medo", 0.0)
		v.set_meta("espera", _rng.randf_range(0, 3))
		pequenos.append(v)
	com_chave = pequenos[8]
	com_chave.set_meta("sem_cena", true)            # a cena do primeiro encontro e de um dos outros
	manada = Pasto.criar(self, ["parasaurolophus", "parasaurolophus", "parasaurolophus", "stegosaurus"], [0.95, 0.88, 0.5, 0.85], Vector2(20, 24.5), 5.5)
	manada.name = "Manada"
	_brilho = Kit.no_osso(com_chave, "mandibula")
	l._roda(_brilho, Vector3(0, 0.05, 0), 0.030, 0.012, l._cor(Color(1, 0.75, 0.25), 1.6))
	l._bloco(_brilho, Vector3(0.045, 0.05, 0), Vector3(0.07, 0.012, 0.014), l._cor(Color(1, 0.75, 0.25), 1.6), false)
	dono = _novo("trex", _em(Vector2(-64, -20)), 1.0, Dono.new())
	dono.desviar = _na_rua_larga
	dono.abrigado = abrigado
	dono.longe_de = [[COMECO, 16.0]]
	dono.preparar(davi)
	dono.usar_regra(REGRA)
	dono.recolher()
	dono.comecar([[-64, -20], [0, -20], [0, 30], [0, -8], [60, -20], [0, -20], [0, -60]], 0)
	predadores.append(dono)
	_ao_longe = _novo("trex", _em(Vector2(-60, -112)), 1.0)
	_ao_longe.visible = false
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "vento_loop", -10).play()
	Kit.fonte(self, "insetos_loop", -24).play()
	Missoes.achar(missao)
	Missoes.avancar(missao, 0)
	Missoes.seguida = missao
	repor()
	_dizer("cidade", "As casas estão trancadas, menos uma: a da porta aberta. Siga os pontos dourados.", 6.0)

func _canto(i: int) -> Vector2:
	return [Vector2(2.5, 57), Vector2(4.0, 55.5), Vector2(-3.0, 30), Vector2(16, 20), Vector2(19, 3), Vector2(30, 15), Vector2(31, 2), Vector2(26, 0), NINHO][i]

# ---------- o lugar ----------

func _quarteiroes() -> void:
	seed(57)                                          # pick_random usa o sorteio global
	# bairro: casas baixas dos dois lados da avenida
	_fileira(Vector2(-8, 34), Vector2(-8, -1), Vector2.LEFT, 13, 2, 3)
	_fileira(Vector2(-8, 90), Vector2(-8, 73), Vector2.LEFT, 13, 2, 2)
	_fileira(Vector2(-25, 92), Vector2(-25, 14), Vector2.LEFT, 12, 2, 3)      # os fundos das casas
	_fileira(Vector2(8, 90), Vector2(8, 34), Vector2.RIGHT, 13, 2, 3)
	_fileira(Vector2(21, 34), Vector2(60, 34), Vector2.DOWN, 12, 2, 3)      # o lado sul da praca
	_fileira(Vector2(44, 34), Vector2(44, -13), Vector2.RIGHT, 13, 2, 4)    # o lado leste
	_fileira(Vector2(-23, -13), Vector2(-72, -13), Vector2.DOWN, 13, 2, 4)
	_fileira(Vector2(57, -13), Vector2(72, -13), Vector2.DOWN, 13, 2, 3)
	for s: float in [-1.0, 1.0]:                      # rua de travessa, lado norte, e o centro
		var v := Portas.borda(0 if s < 0 else 1).abs()      # o buraco da padaria e o da relojoaria
		_fileira(Vector2(8 * s, -27), Vector2(minf(v.x, v.y) * s, -27), Vector2.UP, 14, 3, 5)
		_fileira(Vector2(maxf(v.x, v.y) * s, -27), Vector2(72 * s, -27), Vector2.UP, 14, 3, 5)
		if s < 0:
			_fileira(Vector2(-8, -42), Vector2(-8, Portas.borda(2).y), Vector2.LEFT, 15, 3, 4)
			_fileira(Vector2(-8, Portas.borda(2).x), Vector2(-8, -104), Vector2.LEFT, 15, 3, 6)
		else:
			_fileira(Vector2(8, -42), Vector2(8, -104), Vector2.RIGHT, 15, 3, 6)
		_fileira(Vector2(8 * s, -120), Vector2(8 * s, -200), Vector2(s, 0), 16, 4, 8)
		_fileira(Vector2(24 * s, -104), Vector2(74 * s, -104), Vector2.DOWN, 13, 3, 6)
		_fileira(Vector2(24 * s, -120), Vector2(74 * s, -120), Vector2.UP, 13, 4, 7)
		_predio(Rect2(s * 80 - 7, -34, 14, 28), 13.5, TONS[3])      # fecha a travessa: hospital e escola, para as historias dos moradores
		var frente := l._grupo(Vector2(s * 72.9, -20), -s * PI / 2)
		l._bloco(frente, Vector3(0, 4.7, 0), Vector3(11, 1.7, 0.16), l._cor(Color(0.62, 0.60, 0.54) if s < 0 else Color(0.16, 0.27, 0.36)), false)
		l._placa(frente, tr("HOSPITAL") if s < 0 else tr("ESCOLA"), Vector3(0, 4.7, 0.1), 0.017, Color(0.62, 0.08, 0.06) if s < 0 else Color(0.90, 0.86, 0.72))
		if s < 0:
			for q: Vector3 in [Vector3(0.9, 3.0, 0.1), Vector3(3.0, 0.9, 0.1)]:
				l._bloco(frente, Vector3(0, 9.0, 0.05), q, l._cor(Color(0.60, 0.07, 0.05), 0.25), false)
	# longe, a central: a unica janela acesa
	var g := l._grupo(Vector2(-3, -226))
	l._bloco(g, Vector3(0, 21, 0), Vector3(24, 42, 14), Sala.velho("concreto"))
	l._bloco(g, Vector3(4, 33.0, 7.1), Vector3(2.4, 2.0, 0.1), l._cor(Color(1, 0.72, 0.36), 7.0), false)
	l._roda(g, Vector3(0, 48, 0), 0.3, 13, Sala.velho("escuro"), 0.1)
	l._bola(g, Vector3(0, 54.6, 0), 0.4, l._cor(Color(1, 0.12, 0.05), 5.0))
	for q: Array in [[4.0, 33.0, 9.0, Color(1, 0.72, 0.36), 26.0]]:
		l._luz(g, Vector3(q[0], q[1], q[2]), q[3], 3.0, q[4])

## No fim da rua leste, uma porta entreaberta e um sino que ainda toca.
func _porta_da_escola() -> void:
	var g := l._grupo(Vector2(72.9, -20), -PI / 2)
	l._bloco(g, Vector3(0, 1.25, 0.02), Vector3(2.4, 2.6, 0.10), l._cor(Color(0.015, 0.018, 0.024), 0, 1.0), false)
	l._bloco(g, Vector3(-0.62, 1.2, 0.12), Vector3(1.16, 2.4, 0.07), Sala.velho("madeira"), false)
	l._bloco(g, Vector3(1.05, 1.2, 0.55), Vector3(1.16, 2.4, 0.07), Sala.velho("madeira"), false, Vector3(0, -1.2, 0))
	l._luz(g, Vector3(0.5, 1.6, 0.9), Color(1.0, 0.72, 0.44), 1.3, 6.0)
	escola = l._ponto(g, Vector3(0.3, 1.1, 0.9), "Segure para entrar na escola", 0.8, 2.6)
	escola.usado.connect(func() -> void:
		escola.progresso = 0.0
		if dono.ativo and dono.estado == Predador.ATAQUE:
			legenda.emit("Agora não.", 2.0)
			return
		if eventos.has("escola"):
			return
		eventos["escola"] = true
		davi.controle = false
		Missoes.achar(Chamada.MISSAO)
		abrigar(Chamada.PORTA - Vector2(1.6, 0))
		terminou.emit())
	_sino = Kit.fonte3d(g, 90, -4)
	_sino.position = Vector3(0, 6.0, 0.5)

## De longe ja se ouve. Quem chega perto fica sabendo da tarefa.
func _ouvir_sino(dt: float, p: Vector3) -> void:
	_t_sino -= dt
	if _t_sino > 0 or Missoes.feita(Chamada.MISSAO):
		return
	_t_sino = Chamada.DE_SINO
	_sino.stream = Kit.som("sino_escola")
	_sino.play()
	if p.distance_to(_sino.global_position) < 75 and not Missoes.achada(Chamada.MISSAO) and absf(p.z + 20) < 14:
		Missoes.achar(Chamada.MISSAO)
		legenda.emit("Um sino de escola, no fim da rua leste. A cidade está vazia há vinte e dois anos.", 5.0)

## A mesa servida, vinte e dois anos depois.
func _a_casa() -> void:
	var g := l._casa(CASA, PI / 2, 0)
	var mad := Sala.velho("madeira")
	l._bloco(g, Vector3(0.53, 1.1, 4.08), Vector3(1.05, 2.1, 0.06), mad, false, Vector3(0, 1.72, 0))      # a porta, aberta para a rua
	l._casa(Vector2(-13.2, 64), PI / 2, 2)
	l._bloco(g, Vector3(-1.2, 0.78, -0.4), Vector3(2.5, 0.07, 1.2), mad)
	for x: float in [-2.3, -0.1]:
		for z: float in [-0.85, 0.05]:
			l._bloco(g, Vector3(x, 0.4, z), Vector3(0.08, 0.72, 0.08), mad, false)
	l._bloco(g, Vector3(-1.2, 0.822, -0.4), Vector3(2.55, 0.012, 1.24), l._cor(Color(0.40, 0.36, 0.30)), false)
	var louca := l._cor(Color(0.66, 0.65, 0.60), 0, 0.3)
	var talher := Kit.material("metal")
	for q: Array in [[-1.9, -0.02, 0.0], [-0.6, -0.02, 0.0], [-1.9, -0.78, PI], [-0.6, -0.78, PI]]:
		l._cadeira(g, Vector3(q[0], 0.04, q[1] + (0.72 if q[2] == 0.0 else -0.72)), q[2], 0.0)
		l._roda(g, Vector3(q[0], 0.836, q[1]), 0.13, 0.014, louca)
		l._roda(g, Vector3(q[0], 0.850, q[1]), 0.09, 0.012, l._cor(Color(0.18, 0.15, 0.11), 0, 0.95))
		l._roda(g, Vector3(q[0] + 0.24, 0.89, q[1] * 0.85), 0.034, 0.11, l._cor(Color(0.30, 0.38, 0.36), 0, 0.12))
		for k: float in [-0.18, 0.18]:
			l._bloco(g, Vector3(q[0] + k, 0.834, q[1]), Vector3(0.014, 0.006, 0.19), talher, false)
	l._roda(g, Vector3(-1.25, 0.89, -0.4), 0.15, 0.12, Sala.velho("escuro"))
	l._luz(g, Vector3(-1.2, 1.9, 0.4), Color(0.95, 0.72, 0.48), 1.0, 5.0, true)
	l._luz(g, Vector3(3.0, 1.9, -1.6), Color(0.62, 0.74, 0.95), 0.8, 4.5)
	l._modelo(g, "Armario", Vector3(3.6, 0.04, -2.7), Vector3.ZERO)
	for k in 2:                                       # prateleira da despensa
		l._bloco(g, Vector3(2.2, 0.9 + k * 0.5, -3.2), Vector3(1.5, 0.05, 0.35), mad, false)
		for j in 5:
			l._roda(g, Vector3(1.6 + j * 0.27, 1.02 + k * 0.5, -3.2), 0.055, 0.17, l._cor([Color(0.45, 0.12, 0.08), Color(0.20, 0.30, 0.22), Color(0.48, 0.38, 0.16)][(j + k) % 3], 0, 0.45))
	mesa = l._ponto(g, Vector3(-0.6, 1.0, 0.05), "Pegar a chave do correio", 0.0, 3.0)
	var ch := l._roda(mesa, Vector3(0.05, -0.15, -0.3), 0.03, 0.012, l._cor(Color(1, 0.75, 0.25), 1.6))
	l._bloco(ch, Vector3(0.05, 0, 0), Vector3(0.08, 0.012, 0.014), l._cor(Color(1, 0.75, 0.25), 1.6), false)
	mesa.usado.connect(_roubar)
	lata = l._ponto(g, Vector3(2.2, 1.1, -2.9), "Pegar uma lata de comida", 0.0, 2.8)
	lata.usado.connect(_pegar_lata)

func _o_correio() -> void:
	var g := l._grupo(CORREIO, PI / 2)               # a frente da para a avenida
	var reb := Sala.velho("reboco")
	var mad := Sala.velho("madeira")
	l._bloco(g, Vector3(0, -0.10, 0), Vector3(8.2, 0.24, 12.2), Sala.velho("azulejo"))
	l._muro(g, Vector2(-4, 6), Vector2(4, 6), 3.4, reb, [[1.7, 1.6, 1.2, 2.4], [5.2, 1.2, 0.04, 2.3]])
	l._muro(g, Vector2(-4, -6), Vector2(4, -6), 3.4, reb)
	l._muro(g, Vector2(-4, -6), Vector2(-4, 6), 3.4, reb)
	l._muro(g, Vector2(4, -6), Vector2(4, 6), 3.4, reb)
	for k in 4:                                       # a vitrine foi tapada com tabuas bem cortadas
		l._bloco(g, Vector3(-2.3, 1.35 + k * 0.30, 6.12), Vector3(1.9, 0.26, 0.05), mad)
	l._bloco(g, Vector3(0, 3.36, 0), Vector3(7.9, 0.06, 11.9), reb, false)
	var teto := l._bloco(l, Vector3(CORREIO.x, 6.7, CORREIO.y), Vector3(12.2, 6.6, 8.2), _tijolo)
	teto.set_instance_shader_parameter("tom", Color(0.60, 0.50, 0.38))
	teto.set_instance_shader_parameter("caixa", Vector3(12.2, 13.0, 8.2))      # sem porta de aco no andar de cima
	teto.set_instance_shader_parameter("semente", 3.0)
	l._bloco(g, Vector3(0.6, 2.85, 6.16), Vector3(4.4, 0.62, 0.10), l._cor(Color(0.42, 0.30, 0.08)), false)
	l._placa(g, tr("CORREIO"), Vector3(0.6, 2.85, 6.23), 0.0062, Color(0.90, 0.84, 0.66))
	_folha = Node3D.new()                             # a porta gira na dobradica
	_folha.position = Vector3(0.6, 0, 6.0)
	g.add_child(_folha)
	l._bloco(_folha, Vector3(0.6, 1.17, 0), Vector3(1.18, 2.26, 0.07), mad, false)
	l._bola(_folha, Vector3(1.06, 1.1, 0.07), 0.045, Kit.material("latao"))
	_tranca = StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(1.3, 2.6, 0.2)
	f.shape = s
	_tranca.position = Vector3(1.2, 1.3, 6.0)
	_tranca.add_child(f)
	g.add_child(_tranca)
	porta = l._ponto(g, Vector3(1.2, 1.1, 6.25), "Segure para abrir com a chave", 1.0, 2.0)
	porta.usado.connect(_abrir)
	# balcao, escaninhos com as cartas em ordem, sacos fechados
	l._bloco(g, Vector3(-0.7, 0.55, 2.0), Vector3(5.4, 1.05, 0.6), mad)
	for y in 5:
		l._bloco(g, Vector3(-3.7, 0.5 + y * 0.45, -1.5), Vector3(0.4, 0.04, 5.0), mad, false)
		for z in 9:
			if (y * 7 + z * 3) % 5 != 0:
				l._bloco(g, Vector3(-3.68, 0.60 + y * 0.45, -3.8 + z * 0.55), Vector3(0.26, 0.14, 0.32), l._cor([Color(0.62, 0.57, 0.45), Color(0.52, 0.48, 0.40), Color(0.44, 0.46, 0.48)][(y + z) % 3]), false)
	for z in 10:
		l._bloco(g, Vector3(-3.7, 1.4, -4.05 + z * 0.55), Vector3(0.4, 1.9, 0.03), mad, false)
	for k in 4:
		var b := l._bola(g, [Vector3(3.2, 0.36, -5.0), Vector3(2.4, 0.33, -5.2), Vector3(3.3, 0.35, -4.0), Vector3(3.1, 0.98, -4.8)][k], 0.42, l._cor(Color(0.34, 0.29, 0.20), 0, 0.95), 0.9)
		b.scale = Vector3(1, 0.85 + 0.12 * (k % 3), 0.86)
		b.rotation.y = k * 1.1
		l._bola(b, Vector3(0, 0.42, 0), 0.10, l._cor(Color(0.30, 0.25, 0.17), 0, 0.95), 1.0)
	# o mapa da cidade, na parede do fundo
	planta = l._ponto(g, Vector3(0.4, 1.5, -5.6), "Segure para pegar o mapa", 1.0, 3.0)
	var papel := Node3D.new()
	planta.add_child(papel)
	papel.position.z = -0.28
	l._bloco(papel, Vector3.ZERO, Vector3(1.7, 1.15, 0.015), l._cor(Color(0.66, 0.60, 0.46), 0.05), false)
	for k in 5:
		l._bloco(papel, Vector3(-0.66 + k * 0.33, 0, 0.010), Vector3(0.022, 1.05, 0.004), l._cor(Color(0.34, 0.28, 0.20)), false)
		l._bloco(papel, Vector3(0, -0.42 + k * 0.21, 0.010), Vector3(1.6, 0.018, 0.004), l._cor(Color(0.34, 0.28, 0.20)), false)
	l._bola(papel, Vector3(0.02, 0.36, 0.012), 0.045, l._cor(Color(0.75, 0.10, 0.06), 0.6), 0.3)
	planta.usado.connect(_pegar_mapa)
	l._luz(g, Vector3(0.4, 2.7, -3.6), Color(0.92, 0.80, 0.58), 1.2, 6.0, true)
	l._luz(g, Vector3(0.8, 2.6, 3.6), Color(0.66, 0.76, 0.95), 0.7, 5.0)

func _a_praca() -> void:
	var g := l._grupo(LARGO)
	var con := Sala.velho("concreto")
	for k in 16:                                      # chafariz seco
		var a := TAU * k / 16
		l._bloco(g, Vector3(cos(a) * 3.0, 0.28, sin(a) * 3.0), Vector3(0.36, 0.62, 1.24), con, true, Vector3(0, -a, 0))
	l._roda(g, Vector3(0, 0.7, 0), 0.5, 1.5, con, 0.3)
	l._roda(g, Vector3(0, 1.5, 0), 1.1, 0.16, con, 1.2)
	l._roda(g, Vector3(0, 0.05, 0), 2.9, 0.08, l._cor(Color(0.05, 0.07, 0.06), 0, 0.05))
	_obstaculo(LARGO.x, LARGO.y, 3.2)
	for q: Array in [[Vector2(15, 24), 0.3], [Vector2(33, 24), -0.4], [Vector2(14, -4), 2.6], [Vector2(35, -5), 3.5]]:
		var b := l._grupo(q[0], q[1])
		l._bloco(b, Vector3(0, 0.45, 0), Vector3(1.8, 0.07, 0.5), Sala.velho("madeira"))
		l._bloco(b, Vector3(0, 0.82, -0.26), Vector3(1.8, 0.4, 0.06), Sala.velho("madeira"), false)
		for x: float in [-0.7, 0.7]:
			l._bloco(b, Vector3(x, 0.22, 0), Vector3(0.08, 0.44, 0.44), Sala.velho("escuro"), false)
	# o ninho: panos, brinquedos e tudo o que brilha
	var n := l._grupo(NINHO + Vector2(1.6, -0.4))
	for k in 16:
		var a := k * 2.4
		var r := 0.25 + 0.07 * k
		l._bloco(n, Vector3(cos(a) * r, 0.04 + 0.02 * (k % 3), sin(a) * r), Vector3(0.42, 0.03, 0.09), Kit.material("casca") if k % 3 else l._cor([Color(0.40, 0.12, 0.10), Color(0.16, 0.24, 0.36), Color(0.44, 0.40, 0.30)][k % 9 / 3]), false, Vector3(0.1, a * 1.7, 0))
		if k % 2:
			l._bola(n, Vector3(cos(a) * r * 0.7, 0.08, sin(a) * r * 0.7), 0.028, l._cor([Color(0.85, 0.80, 0.65), Color(0.95, 0.70, 0.25), Color(0.50, 0.75, 0.90)][k % 3], 0.5, 0.15))
	chave = l._ponto(self, _em(NINHO, 0.25), "Pegar a chave", 0.0, 2.6)
	l._roda(chave, Vector3(0, -0.1, 0), 0.05, 0.016, l._cor(Color(1, 0.75, 0.25), 2.2))
	l._bloco(chave, Vector3(0.08, -0.1, 0), Vector3(0.12, 0.016, 0.02), l._cor(Color(1, 0.75, 0.25), 2.2), false)
	l._luz(chave, Vector3(0, 0.5, 0), Color(1, 0.8, 0.45), 0.8, 2.6)
	chave.usado.connect(_pegar_chave)
	oferta = l._ponto(self, _em(LATA, 0.5), "Segure para abrir a lata e deixar no chão", 1.2, 2.6)
	oferta.usado.connect(_deixar)
	_lata_no_chao = l._grupo(LATA)
	l._roda(_lata_no_chao, Vector3(0, 0.08, 0), 0.07, 0.16, l._cor(Color(0.45, 0.12, 0.08), 0, 0.4))
	l._bola(_lata_no_chao, Vector3(0.16, 0.02, 0.1), 0.10, l._cor(Color(0.32, 0.17, 0.08), 0, 0.5), 0.4)

func _na_rua() -> void:
	for q: Array in [[Vector2(-3.4, 62), 0.05], [Vector2(3.5, 40), 3.2], [Vector2(-3.6, 12), 0.0], [Vector2(3.4, -40), 0.3], [Vector2(-2.4, -58), 1.2], [Vector2(-30, -17.2), 1.6], [Vector2(26, -22.6), 1.5], [Vector2(3.6, -100), 0.1], [Vector2(-3, -140), 2.8]]:
		l._carro(q[0], q[1])
	for k in 9:                                       # postes apagados
		_poste(Vector2(6.2 if k % 2 else -6.2, 80 - k * 21), k % 2 == 1)
	# a barricada do norte: um onibus atravessado, com passagem so para a vista
	_onibus(Vector2(0.4, NORTE - 7), PI / 2 + 0.08)
	for x: float in [-7.0, 6.9]:
		l._modelo(l._grupo(Vector2(x, NORTE - 6)), "Caixote", Vector3.ZERO, Vector3(0, x, 0), 1.3)
		l._modelo(l._grupo(Vector2(x * 0.98, NORTE - 7.4)), "Barril", Vector3.ZERO)
	_parede(Vector3(0, 4, NORTE - 5.6), Vector3(18, 12, 0.4))
	# a entrada: a placa da cidade e o caminho de volta
	var p := l._grupo(Vector2(5.8, 76))
	l._bloco(p, Vector3(0, 1.0, 0), Vector3(0.12, 2.2, 0.12), Sala.velho("madeira"))
	l._bloco(p, Vector3(0, 1.85, -0.08), Vector3(1.3, 0.4, 0.06), Sala.velho("madeira"), false)
	l._placa(p, tr("ALDEIA"), Vector3(0, 1.85, -0.12), 0.0034, Color(0.88, 0.84, 0.70), Vector3(0, PI, 0))
	volta = l._ponto(p, Vector3(0, 1.1, 0), "Segure para voltar à aldeia", 1.2, 2.0)
	volta.usado.connect(func() -> void:
		eventos["aldeia"] = true
		terminou.emit())
	_parede(Vector3(0, 4, 84), Vector3(20, 12, 0.4))
	for x: float in [-4.6, 0.4, 5.0]:
		l._carro(Vector2(x, 87), 1.5 + x * 0.05)

func _mato() -> void:
	var cap := []
	var sam := []
	for i in 7000:
		var p := Vector2(_rng.randf_range(-40, 44), _rng.randf_range(-84, 82))
		var na_praca := Rect2(9.5, -11.5, 33, 44).has_point(p) and p.distance_to(LARGO) > 3.6 and p.distance_to(NINHO + Vector2(1.6, -0.4)) > 1.9 and p.distance_to(LATA) > 0.9
		var beira := absf(p.x) > 5.4 and absf(p.x) < 7.9 and absf(p.y + 20) > 7 or absf(p.y + 20) > 4.4 and absf(p.y + 20) < 6.9 and absf(p.x) > 8
		if not na_praca and (not beira or _rng.randf() < 0.45) or dentro(Vector3(p.x, 0, p.y)):
			continue
		if i % 9 == 0:
			sam.append(_tr(p.x, p.y, _rng.randf_range(0.4, 0.9), 0.04, 0.1))
		else:
			cap.append(_tr(p.x, p.y, _rng.randf_range(0.35, 0.95)))
	_espalhar("capim", cap, 46.0, false)
	_espalhar("samambaia", sam, 60.0, false)
	var corpo := StaticBody3D.new()
	add_child(corpo)
	for q: Array in [["arvore2", Vector2(13, 14), 0.75], ["arvore1", Vector2(38, 12), 0.85], ["arvore2", Vector2(36, 28), 0.7], ["arvore1", Vector2(16, -8.5), 0.7], ["arvore3", Vector2(-6.8, 24), 0.5], ["arvore3", Vector2(6.9, -50), 0.6]]:
		_espalhar(q[0], [_tr(q[1].x, q[1].y, q[2], 0.1, 0.05)])
		_tronco_fisico(corpo, q[1].x, q[1].y, q[2])
	for q: Array in [["sala_hera1", Vector2(-8.0, 20), PI / 2], ["sala_hera2", Vector2(8.0, 50), -PI / 2], ["sala_hera1", Vector2(8.0, -34), -PI / 2], ["sala_hera2", Vector2(-8.0, -61), PI / 2]]:
		l._modelo(l._grupo(q[1], q[2]), q[0], Vector3.ZERO)

# ---------- por onde os bichos andam ----------

func _na_calcada(p: Vector3, raio: float) -> Vector3:
	return p if dentro(p) or Vector2(p.x, p.z).distance_to(Vector2(-8.6, CASA.y - 1.2)) < 2.0 else _nas_ruas(super.desviar(p, raio), 0.4)

## Quem esta no caminho e contornado, a um passo e meio.
func _em_volta(de: Vector3, ate: Vector3) -> Vector3:
	var a := Vector2(de.x, de.z)
	var b := Vector2(ate.x, ate.z)
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	var q := Geometry2D.get_closest_point_to_segment(p, a, b)
	if q.distance_to(p) > 1.3 or q.distance_to(a) < 0.1 or q.distance_to(b) < 0.1 or a.distance_to(p) > 5.0:
		return ate
	var lado := (b - a).normalized().orthogonal()
	if lado.dot(q - p) < 0:
		lado = -lado
	return _em(p + lado * 1.7)

# ---------- estado ----------

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	alarme = 0.0
	_mudo = 0.0
	_fica = 0.0
	_comendo = false
	eventos.erase("saida")
	davi.controle = true
	_ao_longe.visible = false
	if dono.ativo:
		dono.dormir()
	dono.comecar(dono.rota, 0)
	mesa.ativo = s <= 2
	mesa.visible = s <= 2
	lata.ativo = s == 3
	oferta.ativo = s == 4
	_lata_no_chao.visible = s >= 5
	chave.ativo = s == 5
	chave.visible = s == 5
	porta.ativo = s == 6
	planta.ativo = s == 7
	planta.visible = s <= 7
	_porta_aberta(s >= 7)
	portas.repor()
	_brilho.visible = s in [3, 4]
	for i in pequenos.size():
		var v := pequenos[i]
		v._acao += 1
		v.ocupado = false
		v.visible = true
		v.set_meta("medo", 0.0)
		v.colocar(_em(v.get_meta("casa")))

func _porta_aberta(sim: bool) -> void:
	_tranca.collision_layer = 0 if sim else 1
	_folha.rotation.y = 1.9 if sim else 0.0

func alvo(id: String) -> Vector2:
	if id == Portas.MISSAO:
		return portas.alvo()
	if id == Motor.MISSAO and Missoes.achada(id) and not Missoes.feita(id) and Missoes.feita("mesa"):
		return Motor.ONDE
	if id == Chamada.MISSAO and Missoes.achada(id) and not Missoes.feita(id):
		return Chamada.PORTA
	if id != missao or Missoes.passo[id] < 1 or Missoes.feita(id):
		return Vector2.INF
	var p := davi.global_position
	var fora := dentro(p)
	match Missoes.passo[id]:
		1, 2, 3: return CASA + Vector2(0.4, 0.6) if absf(p.x - CASA.x) < 5 and absf(p.z - CASA.y) < 5 else CASA + Vector2(4.4, -1.2)
		4: return LATA if not fora else CASA + Vector2(5.0, -1.2)
		5: return NINHO
		6: return CORREIO + Vector2(7.0, -1.2)
		7: return CORREIO + Vector2(-5.2, -0.4)
		8: return Vector2(0, NORTE) if not fora else CORREIO + Vector2(7.4, -1.2)
	return Vector2.INF

func folha() -> Dictionary:
	var f := super()
	f.marcas = [["Casa aberta", CASA + Vector2(3, 0)], ["Correio", CORREIO + Vector2(5, 0)], ["Praça", LARGO], ["HOSPITAL", Vector2(-68, -20)], ["ESCOLA", Vector2(68, -20)]] + portas.marcas()
	f.saidas = [["Aldeia do Rio", Vector2(5.8, 76)], ["O Centro", Vector2(0, NORTE)]]
	return f

## Pela avenida, e dela para o lado. Na praca, em linha reta.
func guia(id: String) -> PackedVector2Array:
	var a := alvo(id)
	if a == Vector2.INF:
		return PackedVector2Array()
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	var praca := Rect2(6, -14, 37, 47)
	if p.distance_to(a) < 9 or praca.has_point(p) and praca.has_point(a) or dentro(davi.global_position):
		return PackedVector2Array([p, a])
	var l_ := [p]
	if absf(p.x) > 3:
		l_.append(Vector2(0, clampf(p.y, -12, 30) if praca.has_point(p) else p.y))
	l_.append(Vector2(0, clampf(a.y, -12, 30) if praca.has_point(a) else clampf(a.y, NORTE, 80)))
	l_.append(a)
	return PackedVector2Array(l_)

func levando() -> Array:
	return portas.levando() + {4: [tr("Lata de comida")], 6: [tr("Chave do correio")], 8: [tr("Mapa da cidade")]}.get(Missoes.passo[missao], [])

func em_perigo() -> bool:
	return dono.ativo

func guardar() -> void:
	super()

func _roubar() -> void:
	if not Missoes.avancar(missao, 2):
		return
	mesa.ativo = false
	mesa.visible = false
	_brilho.visible = true
	com_chave.colocar(_em(CASA + Vector2(0.4, -0.6)), _em(CASA + Vector2(5, -1.2)))
	com_chave.falar("pio", 4)
	com_chave.set_meta("medo", 9.0)
	com_chave.set_meta("foge", [CASA + Vector2(4.6, -1.2), Vector2(-3, 40), Vector2(4, 22), Vector2(12, 16), NINHO])
	lata.ativo = true
	legenda.emit("Ele levou a chave! Os pequenos trocam o que brilha por comida.", 5.0)
	abrigar(CASA + Vector2(0.6, 1.6))

func _pegar_lata() -> void:
	if not Missoes.avancar(missao, 3):
		return
	lata.ativo = false
	oferta.ativo = true
	davi._tocar(Kit.som("item"), -6, 1)
	legenda.emit("Ainda está cheia. Saíram com calma: nem a despensa levaram.", 4.5)
	abrigar(CASA + Vector2(0.6, 1.6))

func _deixar() -> void:
	if not Missoes.avancar(missao, 4):
		return
	oferta.ativo = false
	_lata_no_chao.visible = true
	_brilho.visible = false
	chave.visible = true
	chave.ativo = true
	_comendo = true
	for v in pequenos:                                # largam o que faziam
		v.parar()
		v.set_meta("espera", _rng.randf_range(0, 0.8))
	davi._tocar(Kit.som("clique"), -4, 0.8)
	pequenos[3].falar("pio", 0)
	legenda.emit("Ele largou a chave junto do ninho. Sem correr.", 4.0)

func _pegar_chave() -> void:
	if not Missoes.avancar(missao, 5):
		return
	chave.ativo = false
	chave.visible = false
	porta.ativo = true
	davi._tocar(Kit.som("item"), -6, 1)
	abrigar(NINHO + Vector2(-1.5, 2.5))

func _abrir() -> void:
	if not Missoes.avancar(missao, 6):
		return
	porta.ativo = false
	planta.ativo = true
	davi._tocar(Kit.som("porta"), -4, 1.1)
	_tranca.collision_layer = 0
	create_tween().tween_property(_folha, "rotation:y", 1.9, 1.1).set_trans(Tween.TRANS_SINE)
	abrigar(CORREIO + Vector2(4.6, -1.2))
	legenda.emit("As cartas estão em ordem, e os sacos, fechados. Ninguém fugiu correndo daqui.", 5.5)

func _pegar_mapa() -> void:
	if not Missoes.avancar(missao, 7):
		return
	planta.ativo = false
	planta.visible = false
	davi._tocar(Kit.som("pagina"), -2, 1)
	abrigar(CORREIO + Vector2(4.6, -1.2))
	legenda.emit("A central telefônica fica no fim da avenida, ao norte. É a janela acesa.", 5.5)

# ---------- quadro a quadro ----------

func _physics_process(dt: float) -> void:
	_t += dt
	_mudo -= dt
	alarme = maxf(0.0, alarme - dt / 45.0)
	var p := davi.global_position
	var s: int = Missoes.passo[missao]
	for v in pequenos:
		_pequeno(v, dt, p, s)
	_do_dono(dt, p)
	portas.vigiar(dt, p)
	_ouvir_sino(dt, p)
	if s == 1 and dentro(p):
		Missoes.avancar(missao, 1)
		abrigar(CASA + Vector2(0.6, 1.6))
		legenda.emit("A mesa está posta para quatro. A comida virou pó nos pratos.", 5.0)
	elif s >= 8 and p.z < NORTE + 8 and not eventos.has("saida") and not dono.ativo:
		eventos["saida"] = true
		_despedida()

## Longe, atras do onibus, o dono da avenida atravessa a rua.
func _despedida() -> void:
	var esta := _cena
	_ao_longe.visible = true
	_ao_longe.colocar(_em(Vector2(-26, -112)), _em(Vector2(30, -112)))
	_ao_longe.ir(_em(Vector2(34, -112)), 3.4)
	_ao_longe.falar("rugido", 4)
	legenda.emit("DAVI — O caminho é por ali. E ele também.", 5.0)
	await _esperar(8.0)
	if esta != _cena or not is_inside_tree() or davi.morto:
		return
	eventos["fim"] = true
	Missoes.avancar(missao, 8)
	Missoes.achar("avenida")
	guardar()
	terminou.emit()

## Cisca, segue quem tem comida e grita se alguem corre.
func _pequeno(v: Vulto, dt: float, p: Vector3, s: int) -> void:
	var medo: float = v.get_meta("medo") - dt
	v.set_meta("medo", medo)
	var d := v.distancia(p)
	var caminho_: Array = v.get_meta("foge", [])
	if not caminho_.is_empty():                      # o ladrao, a caminho do ninho
		v.ocupado = false
		if v.destino == Vector3.INF:
			v.ir(_em(caminho_[0]), 4.6)
			caminho_.remove_at(0)
			if caminho_.is_empty():
				v.set_meta("casa", NINHO)
		return
	var correndo := davi.mov.correndo_de_fato()
	if not davi.morto and medo <= 0 and not dentro(p) and (correndo and d < 11 or not correndo and d < 0.55 and davi.mov.velocidade() > 1.4):
		_gritar(v, p)
		return
	if medo > 0:
		return
	var espera: float = v.get_meta("espera") - dt
	v.set_meta("espera", espera)
	if d < (1.2 if _comendo else 2.4) and not dentro(p) and v.get_meta("licenca", 0.0) < _t:       # abre caminho, mesmo comendo
		v.set_meta("licenca", _t + 0.5)
		v._acao += 1
		v.ocupado = false
		var fora := ((v.global_position - p) * Vector3(1, 0, 1)).normalized()
		var anda := Vector3(davi.mov.vel.x, 0, davi.mov.vel.y)
		if anda.length() > 0.5:                       # sai de lado, nao para a frente de quem anda
			var lado := anda.normalized().cross(Vector3.UP)
			fora = (fora * 0.5 + lado * (1.0 if lado.dot(fora) >= 0 else -1.0)).normalized()
		v.ir(_na_calcada(v.global_position + fora * 1.8, 0.2), 2.6)
		return
	if v.ocupado and not (s == 4 and d < 28 and d > 5):
		return
	v.ocupado = false
	var casa: Vector2 = v.get_meta("casa")
	if _comendo:                                     # todos em volta da lata
		var a := pequenos.find(v) * TAU / 9
		casa = LATA + Vector2.from_angle(a) * 0.75
	elif s == 4 and d < 28 and not dentro(p) and v != com_chave:      # cheiro de comida: vem atras
		if d > 3.0:
			v.ir(p, 2.4)
		elif v.get_meta("licenca", 0.0) < _t:
			v.parar()
		return
	if v.destino != Vector3.INF or espera > 0:
		return
	v.set_meta("espera", _rng.randf_range(0.4, 2.6))
	var longe := Vector2(v.global_position.x, v.global_position.z).distance_to(casa)
	if longe > (0.6 if _comendo else 3.0):
		v.ir(_em(casa), 2.6 if longe > 6 or _comendo else 0.9)
	elif _rng.randf() < 0.65:
		v.agir("Baixar")
		if _comendo and _rng.randf() < 0.3:
			v.falar("mastiga", -14)
	elif not _comendo:
		v.ir(_na_calcada(v.global_position + Vector3(_rng.randf_range(-1.4, 1.4), 0, _rng.randf_range(-1.4, 1.4)), 0.2), 0.6)

func _gritar(quem: Vulto, p: Vector3) -> void:
	for v in pequenos:                                # um grita e os vizinhos correm junto
		if v.distancia(quem.global_position) > 9.0 or v.get_meta("medo") > 0:
			continue
		v._acao += 1
		v.ocupado = false
		v.set_meta("medo", _rng.randf_range(3.5, 5.5))
		var fora := ((v.global_position - p) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6))
		v.ir(_na_calcada(v.global_position + fora * _rng.randf_range(8, 12), 0.2), 4.8)
	if _mudo > 0:
		return
	_mudo = 4.0
	gritos += 1
	quem.falar("pio_grito", 9)
	Caderno.observar("compsognathus", 0.15)
	if Nivel.paz():
		_dizer("grito", "Correr assusta os pequenos. Ande devagar.", 4.0)
		return
	alarme += 1.0
	if dono.ativo:                                    # ele ja esta aqui: o grito entrega voce
		dono.atencao = maxf(dono.atencao, 0.7)
		dono.ultimo = p
	elif alarme >= GRITOS[Nivel.atual]:
		_chamar(p)
	else:
		_dizer("grito", "Os pequenos gritaram. O dono da avenida escuta. Não corra perto deles.")
		_rugido_longe()

func _rugido_longe() -> void:
	await _esperar(1.8)
	if is_inside_tree() and not dono.ativo:
		_ao_longe.colocar(_em(Vector2(-50, -112)))
		_ao_longe.falar("rugido", -4)

func _chamar(p: Vector3) -> void:
	alarme = 0.0
	_fica = 38.0
	var melhor := Vector2(-64, -20)                   # vem da ponta mais longe
	for q: Vector2 in [Vector2(64, -20), Vector2(0, -78)]:
		if q.distance_to(Vector2(p.x, p.z)) > melhor.distance_to(Vector2(p.x, p.z)):
			melhor = q
	dono._onde = melhor
	dono.i = 1
	dono.acordar(p)
	dono.perto_de = _nas_ruas(p, 2.0)
	dono.falar("rugido", 12)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.8)
	legenda.emit("Ele ouviu. Entre em um prédio, ou se abaixe longe da rua.", 5.0)

func _do_dono(dt: float, p: Vector3) -> void:
	if not dono.ativo:
		return
	_bate -= dt
	var d := dono.distancia(p)
	if d < 45 and _bate < 0 and not davi.morto:
		var k := 1.0 - d / 45.0
		_bate = lerpf(1.35, 0.6, k)
		_coracao.volume_db = lerpf(-22, -5, k)
		_coracao.play()
	if not dono.cacando():
		_fica -= dt
	dono.sossego = _fica <= 0
	if _fica <= 0 and not dono.ocupado:
		var fim := _em(Vector2(-66 if dono.global_position.x < 0 or absf(dono.global_position.x) < 9 else 66, -20))
		var meio := _em(Vector2(0, -20))
		var alvo_ := fim if absf(dono.global_position.z + 20) < 6 else meio
		dono.ir(alvo_, 4.0)
		if _fica < -28 or absf(dono.global_position.x) > 60:
			dono.dormir()
			_dizer("foi", "Ele foi embora. Por enquanto.", 3.5)
