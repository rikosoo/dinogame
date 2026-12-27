class_name Cercado
extends Mata
## Secundaria O Lado Dela: uma cerca eletrica rompida deixou um T. rex solto. Davi liga o primeiro painel, as luzes
## se acendem ao longo da cerca, e elas mostram que ela nunca esteve do lado de dentro.
## Depois do segundo painel, o abrigo: a campainha da comida a chama para dentro, e a alavanca fecha o portao.

const MISSAO := "cercado"
const ONDE := Vector2(13.5, 98)                  # na Estrada Reta
const INICIO := Vector2(0, 66)
const ROMBO := Vector2(0, 0)                     # o portao arrancado
const VAO := 4.2                                 # meia abertura
const OESTE := Vector2(-33, 4.4)
const LESTE := Vector2(34, 4.4)
const ABRIGO := Vector2(0, 38)
const COMEDOURO := Vector2(0, -30)
const RONDA := [[-9, 10], [9, 9], [18, 17], [20, 31], [5, 31], [-6, 25], [-20, 31], [-31, 22], [-20, 15]]      # nunca por cima do capim
const REGRA := "Ela está do seu lado da cerca.\nAnde agachado, use as caixas e o capim, e jogue uma pedra para longe."

var bicho: Cacador
var paineis := {}
var sineta: Ponto
var alavanca: Ponto
var marcas: Ponto
var ligada := [false, false]
var _luzes := {}                                 # lado -> [[luz, vidro]]
var _portao: Node3D
var _barra: StaticBody3D
var _sobe := 1.0                                 # 1: portao no alto
var _chamou := 0.0
var _zumbe: AudioStreamPlayer3D
var _choque := 0.0

func _ready() -> void:
	numero = 29
	missao = MISSAO
	meia = 70.0
	z_sul = 92.0
	z_norte = -70.0
	seguro = INICIO
	livres = [[Vector2(-20, 18), 21.0], [Vector2(20, 18), 21.0], [Vector2(0, 20), 20.0], [Vector2(0, -26), 25.0], [ABRIGO, 9.0], [INICIO, 8.0]]
	trilhas = [[INICIO, ABRIGO, 4.0], [ABRIGO, Vector2(0, 8), 6.0], [Vector2(0, 8), Vector2(0, -14), 5.4], [Vector2(0, 8), OESTE, 4.0], [Vector2(0, 8), LESTE, 4.0]]
	moitas = [[Vector2(-15, 22), 4.6], [Vector2(-25, 13), 3.6], [Vector2(14, 25), 4.6], [Vector2(26, 15), 3.8], [Vector2(3, 17), 3.2]]
	barreiras = [[ABRIGO, 3.4, ABRIGO + Vector2(4.0, -1.6)]]
	desvios = [ABRIGO + Vector2(-4.6, 4), ABRIGO + Vector2(4.6, 4), ABRIGO + Vector2(-4.6, -4), ABRIGO + Vector2(4.6, -5)]
	limpos = [[ABRIGO, 5.0], [Vector2(0, 0), 5.0], [OESTE, 3.0], [LESTE, 3.0]]
	_ar(Color(0.085, 0.115, 0.135), 0.017, Color(0.62, 0.80, 0.90), 0.55, Vector3(-0.4, 0.8, 0.5))
	_volume_nevoa(Vector3(140, 8, 170), Vector3(0, 2.5, 10), 0.08, 2.0, 0.0, Color(0.62, 0.76, 0.84))
	_solo(Color(0.9, 1.0, 0.75, 1.0), Color(1.35, 1.15, 0.95, 0.0))
	_montar_pecas()
	_cerca()
	_patio()
	_abrigo()
	_criar_davi(seguro, 0)
	_verde(Color(0.8, 0.95, 0.75))
	Restos.corpo(self, _em(Vector2(-29.5, 7.0)), 0.7, "Bento", true, false)
	Restos.rastro(self, [Vector2(-20, 10), Vector2(-29.5, 7.0)], altura, 0.9, 0.9)
	bicho = _predador("trex", RONDA)
	bicho.dados.regra = REGRA
	bicho.dados.ataque = 6.0
	bicho.dados.visao = 28.0
	bicho.dados.ronda = 2.2
	bicho.longe_de = [[ABRIGO, 7.0], [INICIO, 20.0]]
	Kit.fonte(self, "vento_loop", -13).play()
	Kit.fonte(self, "insetos_loop", -22).play()
	_comecou()

## Com a cerca ligada nem ela encosta.
func desviar(p: Vector3, raio: float) -> Vector3:
	p = super(p, raio)
	if absf(p.z) < 1.4 and (absf(p.x) > VAO - 1.4 or _sobe < 0.5):
		p.z = 1.4 if p.z > 0 else -1.4
	return p

func _cerca() -> void:
	var met := Sala.velho("metal")
	var cabo := l._cor(Color(0.05, 0.055, 0.06), 0, 0.5)
	for s: float in [-1.0, 1.0]:
		_luzes[s] = []
		var n := 10
		for k in n:
			var x := s * (VAO + 0.4 + k * 5.0)
			var y := altura(x, 0)
			var g := l._grupo(Vector2(x, 0))
			l._bloco(g, Vector3(0, 2.7, 0), Vector3(0.36, 6.2, 0.36), met)
			l._bloco(g, Vector3(0, 5.6, 0.35), Vector3(0.16, 0.16, 0.9), met, false)
			var vidro := l._bola(g, Vector3(0, 5.45, 0.8), 0.15, l._cor(Color(0.10, 0.07, 0.05)))
			_luzes[s].append([l._luz(g, Vector3(0, 5.2, 1.4), Color(1.0, 0.62, 0.28), 0.0, 17.0, k % 3 == 0), vidro])
			if k == n - 1:
				continue
			var y2 := altura(x + s * 5.0, 0)
			for c in 8:                             # os cabos acompanham o chao; perto do rombo, os de baixo estao soltos
				if k == 0 and s < 0 and c in [1, 2, 4]:
					continue
				l._bloco(self, Vector3(x + s * 2.5, (y + y2) / 2 + 0.5 + c * 0.68, 0), Vector3(5.05, 0.045, 0.045), cabo, false, Vector3(0, 0, s * atan2(y2 - y, 5.0) * 1.0))
		_parede(Vector3(s * (VAO + 24.5), 4, 0), Vector3(48.4, 12, 0.5))
	_portao = Node3D.new()
	_portao.position = _em(ROMBO)
	add_child(_portao)
	for k in 7:
		l._bloco(_portao, Vector3(-3.6 + k * 1.2, 2.5, 0), Vector3(0.20, 5.0, 0.20), met, false)
	for y: float in [0.4, 2.5, 4.8]:
		l._bloco(_portao, Vector3(0, y, 0), Vector3(8.2, 0.24, 0.24), met, false)
	_barra = _parede(Vector3(0, 3, 0), Vector3(VAO * 2, 10, 0.4))
	var t := l._grupo(ROMBO)
	l._bloco(t, Vector3(0, 6.6, 0), Vector3(9.4, 0.4, 0.5), met, false)
	for q: Array in [[Vector3(-3.0, 0.25, 2.6), 0.5, 3.4], [Vector3(2.2, 0.2, 3.4), -0.7, 2.6], [Vector3(-1.0, 0.15, 1.2), 1.9, 3.0]]:      # barras arrancadas
		l._bloco(t, q[0], Vector3(0.18, 0.18, q[2]), met, false, Vector3(0.08, q[1], 0))
	Restos.sangue(self, _em(Vector2(1.5, 3.0), 0.05), 2.6, 0.4)
	marcas = l._ponto(t, Vector3(0, 1.0, 1.2), "Olhar as marcas no chão", 0.0, 3.4)
	marcas.usado.connect(_viu_marcas)
	_zumbe = Kit.fonte3d(t, 55, -8)
	_zumbe.stream = Kit.som("cerca_loop")
	for i in 2:
		var q: Vector2 = [OESTE, LESTE][i]
		var g := l._grupo(q, 0.0)
		l._bloco(g, Vector3(0, 1.1, 0), Vector3(1.2, 2.2, 0.5), met)
		l._bloco(g, Vector3(0, 1.3, 0.28), Vector3(0.9, 1.3, 0.05), l._cor(Color(0.20, 0.23, 0.22)), false)
		l._placa(g, "%d" % (i + 1), Vector3(0, 1.75, 0.32), 0.006, Color(0.90, 0.75, 0.40))
		var luz := l._bola(g, Vector3(0.3, 1.0, 0.33), 0.05, l._cor(Color(0.9, 0.12, 0.08), 2.0))
		l._luz(g, Vector3(0, 2.3, 1.0), Color(1.0, 0.35, 0.22), 0.8, 7.0)
		var p := l._ponto(g, Vector3(0, 1.15, 0.45), "Segure para religar o painel", 2.6, 2.4)
		p.set_meta("luz", luz)
		p.girou.connect(func() -> void: davi._tocar(Kit.som("manivela"), -8, 1.0))
		p.usado.connect(_ligou.bind(i))
		paineis[i] = p
		_obstaculo(q.x, q.y, 1.0)

func _patio() -> void:
	var met := Sala.velho("metal")
	var conc := Sala.velho("concreto")
	for q: Array in [[Vector2(-18, 9), 0.3], [Vector2(18, 10), -0.4], [Vector2(-7, 30), 1.4]]:       # caixas de transporte de animais
		var g := _cobre(q[0], Vector3(5.4, 2.5, 2.4), met, q[1])
		for k in 5:
			l._bloco(g, Vector3(-2.2 + k * 1.1, 1.2, 1.24), Vector3(0.12, 2.2, 0.06), Sala.velho("escuro"), false)
	for q: Array in [[Vector2(-29, 20), 0.9], [Vector2(-11, 15), 0.1], [Vector2(9, 21), 0.3], [Vector2(31, 21), 0.8], [Vector2(22, 27), -0.2]]:
		_cobre(q[0], Vector3(3.2, 1.35, 0.7), conc, q[1])
	# o cocho, la dentro, vazio ha dias
	var c := l._grupo(COMEDOURO)
	l._bloco(c, Vector3(0, 0.45, 0), Vector3(6.0, 0.9, 2.6), conc)
	l._bloco(c, Vector3(0, 0.86, 0), Vector3(5.4, 0.12, 2.0), l._cor(Color(0.10, 0.02, 0.018), 0, 0.5), false)
	for k in 9:
		l._bloco(c, Vector3(-2.4 + k * 0.6, 0.98, 0.3 * (k % 3) - 0.3), Vector3(0.08, 0.08, 0.7), Kit.material("osso"), false, Vector3(0.1, k * 1.3, 0))
	_obstaculo(COMEDOURO.x, COMEDOURO.y, 2.4)
	_papel(l._grupo(Vector2(3.2, 7.2)), Vector3(0, 0.10, 0), "Ler a folha de ronda", "Folha de ronda", ["“02h10. O portão caiu. Religar os painéis 1 e 2 fecha a contenção. O painel 1 acende as luzes.”", "“Ninguém achou a fêmea lá dentro. O cocho está cheio e ela não veio comer. Alguém precisa perguntar por quê.”"])
	_placa_de_volta(INICIO + Vector2(2.6, 3), 0.0, "Segure para voltar à Estrada Reta", "ESTRADA RETA")

func _abrigo() -> void:
	var conc := Sala.velho("concreto")
	var g := l._grupo(ABRIGO)
	for q: Array in [[Vector3(0, 1.5, 2.3), Vector3(5.4, 3.2, 0.35)], [Vector3(-2.6, 1.5, 0), Vector3(0.35, 3.2, 4.8)], [Vector3(2.6, 1.5, 0.9), Vector3(0.35, 3.2, 3.0)], [Vector3(0, 0.5, -2.3), Vector3(5.4, 1.2, 0.35)], [Vector3(0, 2.75, -2.3), Vector3(5.4, 0.7, 0.35)], [Vector3(0, 3.2, 0), Vector3(5.8, 0.3, 5.2)]]:
		l._bloco(g, q[0], q[1], conc)
	for k in 6:
		l._bloco(g, Vector3(-2.2 + k * 0.88, 1.75, -2.3), Vector3(0.06, 1.4, 0.06), Sala.velho("metal"), false)
	l._luz(g, Vector3(0, 2.7, 0.6), Color(1.0, 0.78, 0.50), 1.1, 6.5)
	l._bloco(g, Vector3(-0.8, 0.9, -1.75), Vector3(2.4, 0.12, 0.7), Sala.velho("metal"), false)
	sineta = l._ponto(g, Vector3(-1.5, 1.15, -1.8), "Segure para tocar a sineta da comida", 0.8, 2.2)
	l._roda(sineta, Vector3.ZERO, 0.13, 0.12, l._cor(Color(0.62, 0.48, 0.20)), 0.04)
	sineta.usado.connect(_sineta)
	alavanca = l._ponto(g, Vector3(0.1, 1.15, -1.8), "Segure para fechar o portão", 0.6, 2.2)
	l._bloco(alavanca, Vector3(0, 0.1, 0), Vector3(0.07, 0.5, 0.07), l._cor(Color(0.55, 0.10, 0.07)), false, Vector3(-0.4, 0, 0))
	alavanca.usado.connect(_fechou)
	for q in [-2.0, 0.0, 2.0]:
		_obstaculo(ABRIGO.x + q, ABRIGO.y, 2.4)

# ---------- estado ----------

func repor() -> void:
	super()
	var s := passo()
	bicho.sossego = false
	bicho.recolher()
	_chamou = 0.0
	ligada = [s >= 3, s >= 4]
	_acender()
	_sobe = 0.0 if s >= 6 else 1.0
	if s in [3, 4, 5]:
		seguro = OESTE + Vector2(1.5, 3.5) if s == 3 else LESTE + Vector2(-1.5, 3.5) if s == 4 else ABRIGO + Vector2(0, 0.6)
		davi.reviver(_em(seguro, 0.1 if s == 5 else 0.05), 0.0)
		bicho.comecar(RONDA, 3 if s == 3 else 0)
		bicho.acordar(davi.global_position)
	elif s == 6:
		seguro = ABRIGO + Vector2(0, 0.6)
		_presa()
	acertar()

func _presa() -> void:
	bicho.comecar([[-7, -22], [8, -18, ], [6, -38]], 0)
	bicho.sossego = true
	bicho.acordar(_em(COMEDOURO))

func acertar() -> void:
	var s := passo()
	marcas.ativo = s == 1
	paineis[0].ativo = s == 2
	paineis[1].ativo = s == 3
	sineta.ativo = s == 5 and _chamou <= 0
	alavanca.ativo = s == 5
	volta.ativo = s not in [3, 4, 5]

func _acender() -> void:
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		for q: Array in _luzes[s]:
			q[0].light_energy = 2.4 if ligada[i] else 0.0
			q[1].mesh.material = l._cor(Color(1.0, 0.72, 0.38), 3.0) if ligada[i] else l._cor(Color(0.10, 0.07, 0.05))
		paineis[i].get_meta("luz").mesh.material = l._cor(Color(0.2, 0.9, 0.35) if ligada[i] else Color(0.9, 0.12, 0.08), 2.0)
	if (ligada[0] or ligada[1]) and not _zumbe.playing:
		_zumbe.play()
	elif not ligada[0] and not ligada[1]:
		_zumbe.stop()

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	match passo():
		1: return Vector2(0, 4)
		2: return OESTE + Vector2(0, 1.6)
		3: return LESTE + Vector2(0, 1.6)
		4, 5: return ABRIGO + Vector2(3.6, -1.6) if davi.global_position.distance_to(_em(ABRIGO)) > 5 else ABRIGO
		6: return INICIO + Vector2(2.6, 3)
	return Vector2.INF

func folha() -> Dictionary:
	return {"area": Rect2(-50, -56, 100, 134), "mato": 60, "vias": trilhas.map(func(t: Array) -> Array: return [t[0], t[1]]), "marcas": [["Painel 1", OESTE], ["Painel 2", LESTE], ["Abrigo", ABRIGO], ["Cocho", COMEDOURO]], "saidas": [["A Estrada Reta", INICIO]]}

# ---------- acoes ----------

func _viu_marcas() -> void:
	if Missoes.avancar(MISSAO, 1):
		legenda.emit("Pegadas de T. rex. Todas apontam para fora.", 5.0)
		acertar()

func _ligou(i: int) -> void:
	paineis[i].progresso = 0.0
	if not Missoes.avancar(MISSAO, 2 + i):
		return
	ligada[i] = true
	davi._tocar(Kit.som("energia_cai"), 0, 1.35)
	seguro = [OESTE, LESTE][i] + Vector2(1.5 if i == 0 else -1.5, 3.5)
	acertar()
	var s := -1.0 if i == 0 else 1.0
	for q: Array in _luzes[s]:
		q[0].light_energy = 0.0
	var esta := _cena
	var fila: Array = _luzes[s].duplicate()
	fila.reverse()                                   # da ponta, onde ele esta, ate o portao
	for q: Array in fila:
		await _esperar(0.22)
		if esta != _cena or not is_inside_tree():
			return
		q[0].light_energy = 2.4
		q[1].mesh.material = l._cor(Color(1.0, 0.72, 0.38), 3.0)
		davi._tocar(Kit.som("chapa"), -16, 1.6)
	_acender()
	if i == 1:
		legenda.emit("A cerca está viva. Agora o abrigo, no meio do pátio.", 4.5)
		return
	# a ultima luz mostra quem estava atras dele o tempo todo
	bicho.comecar([[-6, 9], [-14, 19], [6, 12]] + RONDA, 0)
	bicho.acordar(davi.global_position)
	bicho.agir("Rugir", "rugido", 12)
	davi.cam.tremor = 1.0
	legenda.emit("Ela não está lá dentro. Ela está do seu lado da cerca.", 5.5)
	await _esperar(4.0)
	if esta == _cena and is_inside_tree():
		bicho.comecar(RONDA, 1)
		_dizer("caixas", "Vá de caixa em caixa até o painel 2. Agachado no capim, ela não vê você.", 6.0)

func _sineta() -> void:
	sineta.progresso = 0.0
	if passo() != 5 or _chamou > 0:
		return
	_chamou = 40.0
	davi._tocar(Kit.som("sineta"), 2, 0.8)
	if bicho.cacando():
		bicho._largar(davi.global_position)
	bicho.sossego = true
	bicho.mudar(Predador.ROTINA)
	bicho.parar()
	bicho._parada = 0.0
	bicho.comecar([[0, 7], [0, -12], [0, -24, "come"]], 0)
	legenda.emit("Três toques. Ela aprendeu o que eles querem dizer.", 4.5)
	acertar()

func _fechou() -> void:
	alavanca.progresso = 0.0
	if passo() != 5:
		return
	davi._tocar(Kit.som("batida_aco"), 0, 0.8)
	if bicho.global_position.z > -7.0:
		legenda.emit("Cedo demais. Espere ela passar pelo portão.", 3.5)
		return
	Missoes.avancar(MISSAO, 5)
	_chamou = 0.0
	Kit.fonte(self, "porta_aco", 2).play()
	acertar()
	var esta := _cena
	await _esperar(2.4)
	if esta != _cena or not is_inside_tree():
		return
	bicho.agir("Rugir", "rugido", 10)
	_presa_depois()

func _presa_depois() -> void:
	legenda.emit("Ela encosta na grade e olha para você. Não ruge de novo. Só olha.", 5.5)
	bicho.comecar([[2.5, -4.5], [-8, -20], [8, -24]], 0)
	bicho._parada = 0.0
	await _esperar(6.0)
	if is_inside_tree():
		_dizer("atalho", "O atalho está aberto: pela placa do cercado dá para ir direto à cidade, sem cruzar a estrada.", 6.0)

func _physics_process(dt: float) -> void:
	_t += dt
	_pulsar(dt)
	var p := davi.global_position
	_sobe = move_toward(_sobe, 0.0 if passo() >= 6 else 1.0, dt * 0.9)
	_portao.position.y = altura(0, 0) + _sobe * 6.2
	_barra.collision_layer = 1 if _sobe < 0.5 else 0
	bicho.rugir_ao_aparecer(dt)
	_choque -= dt
	if (ligada[0] and p.x < -VAO or ligada[1] and p.x > VAO) and absf(p.z) < 0.85 and _choque < 0 and not davi.morto:
		_choque = 1.6
		davi._tocar(Kit.som("choque"), 0, 1.0)
		davi.ferir(Nivel.dano(1), Vector3(p.x, p.y, 0), "A cerca está ligada.\nNão encoste.")
	if passo() == 4 and Vector2(p.x, p.z).distance_to(ABRIGO) < 2.4:
		Missoes.avancar(MISSAO, 4)
		seguro = ABRIGO + Vector2(0, 0.6)
		legenda.emit("Um botão de sineta e uma alavanca. O papel diz: “três toques, e ela vem comer”.", 5.5)
		acertar()
	if _chamou > 0:
		_chamou -= dt
		if bicho.global_position.z < -9.0:
			_dizer("fecha", "Ela entrou. Feche o portão.", 4.0)
		if _chamou <= 0 and passo() == 5:
			bicho.sossego = false
			bicho.comecar(RONDA, 0)
			bicho._parada = 0.0
			legenda.emit("O cocho estava vazio. Ela saiu de novo. Toque outra vez.", 4.5)
			acertar()

func _sair() -> void:
	if passo() == 6 and _sobe < 0.1:
		Missoes.avancar(MISSAO, 6)
	super()

# ---------- na Estrada Reta ----------

static func montar(c: Planicie) -> void:
	var g := c.l._grupo(ONDE, -0.5)
	var met := Sala.velho("metal")
	for x: float in [-1.5, 1.5]:
		c.l._bloco(g, Vector3(x, 1.3, 0), Vector3(0.2, 2.8, 0.2), met)
	for y: float in [0.5, 1.1, 1.7]:
		c.l._bloco(g, Vector3(0, y, 0), Vector3(3.0, 0.05, 0.05), met, false, Vector3(0, 0, 0.05))
	c.l._bloco(g, Vector3(0, 2.4, 0.05), Vector3(2.4, 0.5, 0.06), met, false)
	c.l._placa(g, c.tr("CONTENÇÃO"), Vector3(0, 2.4, 0.10), 0.0044, Color(0.95, 0.70, 0.25))
	c._obstaculo(ONDE.x, ONDE.y, 1.6)
	if not Missoes.feita("estrada"):
		return
	var feita := Missoes.feita(MISSAO)
	c.l._luz(g, Vector3(0, 2.9, 0.8), Color(1.0, 0.65, 0.30) if not feita else Color(0.4, 1.0, 0.5), 1.2, 7.0)
	var e := c.l._ponto(g, Vector3(0, 1.2, 0.3), "Segure para seguir a cerca" if not feita else "Segure para tomar o atalho cercado", 1.0, 2.6)
	e.usado.connect(func() -> void:
		e.progresso = 0.0
		if c.em_perigo():
			c.legenda.emit("Agora não.", 2.0)
			return
		if c.eventos.has("vai"):
			return
		c.eventos["vai"] = 29 if not feita else 8
		if not feita:
			Missoes.achar(MISSAO)
		c.abrigar(ONDE + Vector2(-2.0, 2.4))
		c.terminou.emit())

static func chamar(c: Regiao) -> void:
	Missoes.achar(MISSAO)
	c.legenda.emit("[rádio] — A cerca de contenção da Estrada Reta caiu. Se alguém ouvir isto: os painéis ainda funcionam.", 6.5)
