class_name Crias
extends Node3D
## Duas missoes de cuidar em vez de fugir: devolver um ovo roubado ao ninho e levar um filhote ate a agua.

const ONDE_FILHOTE := Vector2(48, -76)
const PASSOS_POR_FOLHA := 24.0               # metros que ele anda antes de querer mais
const FOLHAS := 3

var l: Lugares
var campo: Node3D
var ovo: Ponto                  # o ovo no chao: na jaula ou onde caiu
var ninho: Ponto
var jaula: Vector3
var filhote: Vulto
var oferta: Ponto               # dar folhas
var porteira: Ponto
var moitas: Array[Ponto] = []
var folhas := 0
var confia := 0.0
var medo := 0.0
var _no_ninho: Node3D
var _tranca: Node3D
var _fogo: OmniLight3D
var roda: Node3D
var _isca := Vector3.INF
var _isca_t := 0.0
var _t_choro := 2.0
var _t := 0.0
var _cheiro := false            # o bando ja veio por causa do ovo
var _rastro := false            # e por causa do filhote
var _aviso_mae := 0.0

func montar() -> void:
	campo = l.campo
	_acampamento()
	_ninho()
	_bebedouro()
	_criar_filhote()
	Ruido.ouvido.connect(_ouvir)
	Ruido.distracao.connect(_chamar)
	campo.davi.ferido.connect(_apanhou)
	repor(Vector2.INF)

## Acerta tudo com o passo atual das missoes: ao montar, ao continuar a partida e ao renascer.
func repor(onde: Vector2) -> void:
	_cheiro = false
	_rastro = false
	var p: int = Missoes.passo["ovo"]
	campo.davi.carregar(p == 2)
	ovo.global_position = jaula
	ovo.visible = p < 2
	ovo.ativo = p == 1
	ninho.ativo = p == 2
	_no_ninho.visible = p > 2
	var f: int = Missoes.passo["filhote"]
	medo = 0.0
	_isca_t = 0.0
	if f >= 3:
		onde = Mundo.BEBEDOURO + Vector2(0.4, 0)
	elif f < 2 or onde == Vector2.INF:
		onde = ONDE_FILHOTE
	filhote.ocupado = false
	filhote.colocar(Vector3(onde.x, 0, onde.y), Vector3(onde.x + 4, 0, onde.y))
	_fechar(Missoes.feita("filhote"))
	_pontos_do_filhote()

func onde_filhote() -> Vector2:
	return Vector2(filhote.global_position.x, filhote.global_position.z)

# ---------- O Ovo Perdido ----------

func _acampamento() -> void:
	var g := l._grupo(Mundo.ACAMPAMENTO)
	var mad := Sala.velho("madeira")
	var lona := l._cor(Color(0.20, 0.22, 0.15), 0, 0.95)
	lona.cull_mode = BaseMaterial3D.CULL_DISABLED
	l.paredes.append(Rect2(Mundo.ACAMPAMENTO - Vector2(5, 5), Vector2(10, 10)))
	for q: Array in [[Vector3(-3.2, 0, -1.6), 0.5], [Vector3(-1.2, 0, -4.0), 0.1]]:         # barracas
		var b := Node3D.new()
		b.position = q[0]
		b.rotation.y = q[1]
		g.add_child(b)
		for s: float in [-1.0, 1.0]:
			l._bloco(b, Vector3(s * 0.52, 0.66, 0), Vector3(0.03, 1.66, 2.2), lona, true, Vector3(0, 0, s * 0.62))
		l._bloco(b, Vector3(0, 0.02, 0), Vector3(1.7, 0.06, 2.1), lona, false)
		for z: float in [-1.12, 1.12]:
			l._bloco(b, Vector3(0, 0.68, z), Vector3(0.05, 1.45, 0.05), mad, false)
	for i in 7:                                                     # pedras em volta do fogo
		var a := TAU * i / 7
		l._bola(g, Vector3(cos(a) * 0.55, 0.07, sin(a) * 0.55), 0.15, Sala.velho("concreto"), 0.75)
	for i in 4:
		l._roda(g, Vector3(0, 0.13, 0), 0.05, 0.8, Sala.velho("escuro")).rotation = Vector3(PI / 2 - 0.2, i * 0.8, 0)
	for i in 5:
		l._bola(g, Vector3(sin(i * 2.4) * 0.16, 0.13, cos(i * 2.4) * 0.16), 0.055, l._cor(Color(1, 0.35, 0.08), 5.0))
	_fogo = l._luz(g, Vector3(0, 0.75, 0), Color(1, 0.55, 0.22), 2.6, 11.0, true)
	var fum := CPUParticles3D.new()
	var fm := QuadMesh.new()
	fm.size = Vector2(1.1, 1.1)
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = _bafo()
	mt.albedo_color = Color(0.55, 0.52, 0.48, 0.10)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.material = mt
	fum.mesh = fm
	fum.amount = 26
	fum.lifetime = 7.0
	fum.preprocess = 7.0
	fum.direction = Vector3.UP
	fum.spread = 8
	fum.gravity = Vector3(0.12, 0.05, 0)
	fum.initial_velocity_min = 0.8
	fum.initial_velocity_max = 1.3
	fum.scale_amount_min = 0.8
	fum.scale_amount_max = 2.2
	fum.position.y = 0.4
	g.add_child(fum)
	l._modelo(g, "Caixote", Vector3(2.6, 0, -2.6), Vector3(0, 0.3, 0))
	l._modelo(g, "Barril", Vector3(3.5, 0, -1.9))
	l._sangue(g)
	# a jaula, com a porta arrombada
	var j := Node3D.new()
	j.position = Vector3(2.2, 0, 1.6)
	j.rotation.y = -0.5
	g.add_child(j)
	var ferro := Sala.velho("escuro")
	l._bloco(j, Vector3(0, 0.22, 0), Vector3(1.1, 0.4, 0.9), mad)
	l._bloco(j, Vector3(0, 1.22, 0), Vector3(1.1, 0.05, 0.9), ferro, false)
	for i in 6:
		l._bloco(j, Vector3(-0.52 + i * 0.208, 0.82, -0.42), Vector3(0.025, 0.8, 0.025), ferro, false)
	for s: float in [-0.53, 0.53]:
		for i in 4:
			l._bloco(j, Vector3(s, 0.82, -0.40 + i * 0.27), Vector3(0.025, 0.8, 0.025), ferro, false)
	l._bloco(j, Vector3(0.9, 0.45, 0.75), Vector3(1.0, 0.04, 0.8), ferro, false, Vector3(0.5, 0.4, 0.2))
	jaula = j.global_transform * Vector3(0, 0.44, 0.1)
	ovo = l._ponto(g, Vector3.ZERO, "Segure para pegar o ovo", 1.2, 2.2)
	_pe_do_ovo(ovo)
	l._luz(ovo, Vector3(0, 0.7, 0.3), Color(1, 0.85, 0.6), 0.7, 2.2)
	ovo.usado.connect(_pegar_ovo)
	l._bloco(j, Vector3(-0.8, 0.02, 0.8), Vector3(0.22, 0.01, 0.3), l._cor(Color(0.75, 0.70, 0.55), 0.12), false)
	var pasto := l._ponto(g, j.transform * Vector3(-0.8, 0.2, 0.8), "Ler a encomenda", 0.0, 1.5)
	pasto.usado.connect(func() -> void:
		campo.davi._tocar(Kit.som("pagina"), -5, 1)
		if not campo.ler("Encomenda", ["“Um ovo, vivo e quente. Pagamento no portão norte. Assinado: Gênesis.”\nA data é deste mês."]):
			campo.legenda.emit("“Um ovo, vivo e quente. Pagamento no portão norte. Assinado: Gênesis.”\nA data é deste mês.", 7.0))

func _bafo() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color.WHITE)
	gr.set_color(1, Color(1, 1, 1, 0))
	t.gradient = gr
	return t

func _pe_do_ovo(pai: Node3D) -> Node3D:
	var m := Kit.modelo("Ovo")
	m.scale = Vector3.ONE * 0.62
	pai.add_child(m)
	return m

func _ninho() -> void:
	var g := l._grupo(Mundo.NINHO)
	l.paredes.append(Rect2(Mundo.NINHO - Vector2(3, 3), Vector2(6, 6)))
	var n := Kit.modelo("Ninho")
	n.scale = Vector3.ONE * 1.35
	g.add_child(n)
	for q: Vector2 in [Vector2(-0.45, 0.1), Vector2(0.3, 0.45)]:
		_pe_do_ovo(g).position = Vector3(q.x, 0.12, q.y)
	_no_ninho = _pe_do_ovo(g)
	_no_ninho.position = Vector3(0.25, 0.12, -0.35)
	l._luz(g, Vector3(0, 2.2, 0), Color(0.55, 0.85, 0.80), 1.0, 6.0)
	ninho = l._ponto(g, Vector3(0, 0.5, 0), "Segure para devolver o ovo", 1.5, 3.6)
	ninho.usado.connect(_devolver)

func _pegar_ovo() -> void:
	ovo.progresso = 0.0
	ovo.visible = false
	ovo.ativo = false
	ninho.ativo = true
	Diario.anotar("pega o ovo")
	campo.davi.carregar(true)
	Diario.anotar("ovo nas maos")
	campo.davi._tocar(Kit.som("item"), -8, 0.7)
	if Missoes.avancar("ovo", 1):
		campo.guardar()
		campo.legenda.emit("O ovo ainda está quente. Com ele nas mãos, não dá para correr nem usar os itens.", 6.0)

## Um golpe derruba o ovo. Ele nao quebra, mas e preciso buscar.
func _apanhou() -> void:
	if not campo.davi.carregando or campo.davi.morto:
		return
	campo.davi.carregar(false)
	var p: Vector3 = campo.davi.global_position
	ovo.global_position = Vector3(p.x, campo.altura(p.x, p.z) + 0.02, p.z)
	ovo.visible = true
	ovo.ativo = true
	ninho.ativo = false
	campo.legenda.emit("O ovo caiu. Pegue de novo.", 4.0)

func _devolver() -> void:
	if not Missoes.avancar("ovo", 2):
		return
	campo.davi.carregar(false)
	ninho.ativo = false
	_no_ninho.visible = true
	var mae := l.pasto[0]
	mae.ocupado = false
	mae._acao += 1
	mae.falar("canto_gigante", 6)
	mae.ir(Vector3(Mundo.NINHO.x - 6.5, 0, Mundo.NINHO.y + 2.0), 1.3)
	campo.legenda.emit("A mãe está vindo. Afaste-se devagar, sem correr.", 5.0)

func _cuidar_do_ovo(dt: float, q: Vector2) -> void:
	var d := q.distance_to(Mundo.ACAMPAMENTO)
	if d < 60:
		_fogo.light_energy = 2.3 + 0.5 * sin(_t * 9.0) + 0.3 * sin(_t * 23.0)
		Missoes.achar("ovo")
		if d < 7 and Missoes.avancar("ovo", 0):
			ovo.ativo = true
			campo.legenda.emit("Caçadores. Fugiram às pressas e deixaram a carga.", 5.0)
	var n := q.distance_to(Mundo.NINHO)
	if campo.davi.carregando:
		if d > 30 and n > 34 and not _cheiro and campo._tregua < 0:
			_cheiro = true
			campo.cacada_fora("ovo", "O cheiro do ovo atraiu os Deinonychus. Encare-os com a luz.")
	if n < 24 and campo.bando.ativo:                      # perto dos gigantes eles nao ousam
		l.pasto[0].falar("canto_gigante", 8)
		campo.davi.cam.tremor = maxf(campo.davi.cam.tremor, 0.6)
		campo.bando.terminar()
		campo._dizer("escudo", "Perto dos gigantes, os Deinonychus não atacam.")
	if Missoes.passo["ovo"] == 3 and n > 13:
		Missoes.avancar("ovo", 3)
		campo.guardar()
	_aviso_mae -= dt

# ---------- Agua para o Filhote ----------

func _bebedouro() -> void:
	var g := l._grupo(Mundo.BEBEDOURO)
	var mad := Sala.velho("madeira")
	var con := Sala.velho("concreto")
	l.paredes.append(Rect2(Mundo.BEBEDOURO - Vector2(6.5, 5.5), Vector2(13, 11)))
	# cerca de 10 x 8 com a porteira a oeste; ao lado dela, uma passagem de gente
	for lado: Array in [[Vector2(-5, -4), Vector2(5, -4)], [Vector2(5, -4), Vector2(5, 4)], [Vector2(-5, 4), Vector2(5, 4)], [Vector2(-5, -4), Vector2(-5, -1.7)], [Vector2(-5, 2.8), Vector2(-5, 4)]]:
		var a: Vector2 = lado[0]
		var b: Vector2 = lado[1]
		var c := (a + b) / 2
		var n := maxi(1, int(a.distance_to(b) / 2.0))
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			l._bloco(g, Vector3(p.x, 0.65, p.y), Vector3(0.16, 1.7, 0.16), mad, false, Vector3(0.03 * sin(i * 3.0), 0, 0.04 * cos(i * 2.0)))
			campo._obstaculo(Mundo.BEBEDOURO.x + p.x, Mundo.BEBEDOURO.y + p.y, 0.9)
		for y: float in [0.55, 1.15]:
			l._bloco(g, Vector3(c.x, y, c.y), Vector3(a.distance_to(b), 0.13, 0.07), mad, false, Vector3(0, -(b - a).angle(), 0.01))
		l._bloco(g, Vector3(c.x, 0.9, c.y), Vector3(a.distance_to(b), 2.4, 0.15), mad, true, Vector3(0, -(b - a).angle(), 0)).visible = false
	l._bloco(g, Vector3(-5, 0.65, 1.7), Vector3(0.16, 1.7, 0.16), mad)
	_tranca = Node3D.new()
	_tranca.position = Vector3(-5, 0, -1.7)
	g.add_child(_tranca)
	for y: float in [0.45, 0.85, 1.25]:
		l._bloco(_tranca, Vector3(0, y, 1.65), Vector3(0.07, 0.13, 3.2), mad, false)
	l._bloco(_tranca, Vector3(0.02, 0.85, 1.65), Vector3(0.05, 0.12, 3.3), mad, false, Vector3(0.26, 0, 0))
	# o tanque de agua
	for q: Array in [[Vector3(3.2, 0.3, 0), Vector3(1.5, 0.12, 3.4)], [Vector3(2.45, 0.42, 0), Vector3(0.14, 0.84, 3.4)], [Vector3(3.95, 0.42, 0), Vector3(0.14, 0.84, 3.4)], [Vector3(3.2, 0.42, -1.7), Vector3(1.6, 0.84, 0.14)], [Vector3(3.2, 0.42, 1.7), Vector3(1.6, 0.84, 0.14)]]:
		l._bloco(g, q[0], q[1], con)
	l._bloco(g, Vector3(3.2, 0.70, 0), Vector3(1.4, 0.02, 3.3), l._cor(Color(0.04, 0.10, 0.11), 0, 0.04), false)
	campo._obstaculo(Mundo.BEBEDOURO.x + 3.4, Mundo.BEBEDOURO.y, 1.0)
	# o cata-vento que puxa a agua: da para ver de longe
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.6, 0.6]:
			l._bloco(g, Vector3(6.6 + x * 0.6, 3.4, z * 0.6), Vector3(0.12, 7.4, 0.12), mad, true, Vector3(-z * 0.08, 0, x * 0.08))
	for y: float in [1.6, 3.2, 4.8]:
		l._bloco(g, Vector3(6.6, y, 0), Vector3(0.9, 0.08, 0.9), mad, false)
	roda = Node3D.new()
	roda.position = Vector3(6.1, 7.2, 0)
	g.add_child(roda)
	for i in 10:
		var pa := l._bloco(roda, Vector3.ZERO, Vector3(0.03, 1.25, 0.34), Sala.velho("metal"), false)
		pa.basis = Basis(Vector3.RIGHT, TAU * i / 10) * Basis(Vector3.UP, 0.5)
		pa.position = pa.basis.y * 0.85
	l._bloco(g, Vector3(4.6, 1.0, 0), Vector3(3.6, 0.07, 0.07), Sala.velho("metal"), false)
	l._luz(g, Vector3(3.2, 2.6, 0), Color(1, 0.74, 0.42), 1.8, 9.0, true)
	l._bola(g, Vector3(3.2, 2.6, 0), 0.06, Kit.material("brilho"))
	l._bloco(g, Vector3(3.2, 2.72, 0.0), Vector3(0.04, 0.04, 7.8), mad, false)
	porteira = l._ponto(g, Vector3(-5, 1.0, 1.75), "Segure para fechar a porteira", 2.0, 2.2)
	porteira.usado.connect(func() -> void:
		_fechar(true)
		campo.davi._tocar(Kit.som("porta"), -4, 1.2)
		if Missoes.avancar("filhote", 3):
			campo.guardar()
			filhote.falar("canto_filhote", 4)
			campo.legenda.emit("Aqui nada alcança ele. Ao longe, a manada respondeu.", 6.0)
			_responder()
		_pontos_do_filhote())

func _responder() -> void:
	await campo._esperar(2.5)
	var s := Kit.fonte3d(self, 200, 8)
	s.global_position = Vector3(Mundo.BEBEDOURO.x, 6, -130)
	s.stream = Kit.som("canto_gigante")
	s.play()
	await campo._esperar(9.0)
	s.queue_free()

func _fechar(sim: bool) -> void:
	_tranca.rotation.y = 0.0 if sim else -1.75

func _criar_filhote() -> void:
	filhote = campo._novo("brachiosaurus", Vector3(ONDE_FILHOTE.x, 0, ONDE_FILHOTE.y), 0.40)
	filhote.desviar = campo.desviar
	filhote.corpo = 0.45
	filhote.forca = 0.0
	oferta = Ponto.criar(self, Vector3.ZERO, "Dar folhas ao filhote")
	oferta.alcance = 3.4
	oferta.usado.connect(_dar_folhas)
	for q: Vector2 in [Vector2(43, -70), Vector2(53, -71), Vector2(63, -80), Vector2(70, -71), Vector2(80, -83)]:
		var n := Ponto.criar(self, Vector3(q.x, campo.altura(q.x, q.y), q.y), "Colher folhas")
		n.alcance = 2.2
		for i in 3:
			var m := Kit.modelo("samambaia")
			m.scale = Vector3.ONE * (1.7 - i * 0.3)
			m.rotation = Vector3(0.1 * i, i * 2.1, 0.08)
			n.add_child(m)
		l._luz(n, Vector3(0, 1.6, 0), Color(0.65, 1.0, 0.55), 0.8, 3.5)
		n.usado.connect(_colher.bind(n))
		moitas.append(n)

func _colher(n: Ponto) -> void:
	folhas = FOLHAS
	n.set_meta("volta", _t + 40.0)
	campo.davi._tocar(Kit.som("folhas"), -4, 1.1)
	if Missoes.avancar("filhote", 1):
		campo.legenda.emit("Ele come da sua mão. Dê folhas e ande devagar: ele vem atrás.", 6.0)
	_pontos_do_filhote()

func _dar_folhas() -> void:
	if folhas <= 0 or medo > 0 or Missoes.passo["filhote"] != 2:
		return
	folhas -= 1
	confia = PASSOS_POR_FOLHA
	filhote.parar()
	filhote.agir("Baixar", "canto_filhote", 0)
	_pontos_do_filhote()

func _pontos_do_filhote() -> void:
	var p: int = Missoes.passo["filhote"]
	oferta.ativo = p == 2 and folhas > 0 and confia < 6 and medo <= 0
	porteira.ativo = p == 3
	for n in moitas:
		var cheia: bool = p < 3 and _t >= n.get_meta("volta", 0.0)
		n.visible = cheia
		n.ativo = cheia and p >= 1 and folhas < FOLHAS

## Quem corre perto dele o assusta.
func _ouvir(pos: Vector3, alcance: float) -> void:
	if Missoes.passo["ovo"] == 3 and alcance > 13 and _aviso_mae < 0 and Vector2(pos.x, pos.z).distance_to(Mundo.NINHO) < 16:
		_aviso_mae = 4.0
		l.pasto[0].falar("canto_gigante", 9)
		campo.davi.cam.tremor = maxf(campo.davi.cam.tremor, 1.2)
		campo.legenda.emit("Ela bateu as patas no chão. Não corra perto do ninho.", 4.0)
	if Missoes.passo["filhote"] != 2 or alcance < 13 or medo > 0 or filhote.distancia(pos) > 13:
		return
	medo = 4.0
	filhote._acao += 1
	filhote.ocupado = false
	filhote.falar("canto_filhote", 3)
	var fora := (filhote.global_position - pos) * Vector3(1, 0, 1)
	var ate := filhote.global_position + fora.normalized() * 6.0
	filhote.ir(Vector3(clampf(ate.x, 36, 98), 0, clampf(ate.z, -85, -64)), 2.6)      # nunca cai no barranco nem some do mapa
	campo._dizer("susto", "Você assustou o filhote. Não corra perto dele.")

## A voz da manada, tocada no gravador, chama o filhote mesmo sem comida.
func _chamar(pos: Vector3, _alcance: float, som: String) -> void:
	if som in ["canto_gigante", "canto_filhote"] and Missoes.passo["filhote"] == 2 and filhote.distancia(pos) < 34:
		_isca = pos
		_isca_t = 3.0

func dentro(q: Vector2, folga := 0.0) -> bool:
	var r := q - Mundo.BEBEDOURO
	return absf(r.x) < 5.0 - folga and absf(r.y) < 4.0 - folga

func _cuidar_do_filhote(dt: float, p: Vector3) -> void:
	var f: int = Missoes.passo["filhote"]
	var d := filhote.distancia(p)
	if f < 2:
		_t_choro -= dt
		if d < 60 and _t_choro < 0:
			_t_choro = 13.0
			filhote.falar("canto_filhote", 5)
			Missoes.achar("filhote")
		if d < 10 and Missoes.avancar("filhote", 0):
			campo.abrigar(ONDE_FILHOTE + Vector2(-6, 5))
			campo.legenda.emit("Está sozinho, com sede e com medo. Talvez aceite comida.", 5.0)
			_pontos_do_filhote()
		return
	if f > 2:
		if d < 60 and not filhote.ocupado and filhote.destino == Vector3.INF and fmod(_t, 9.0) < dt:
			filhote.agir("Baixar")
		return
	oferta.global_position = filhote.global_position + Vector3.UP * 0.8
	medo -= dt
	_isca_t -= dt
	var eu := onde_filhote()
	if dentro(eu, 1.2):
		filhote.ir(Vector3(Mundo.BEBEDOURO.x + 0.4, 0, Mundo.BEBEDOURO.y), 1.4)
		filhote.chegou.connect(func() -> void: filhote.agir("Baixar", "agua1", 0), CONNECT_ONE_SHOT)
		Missoes.avancar("filhote", 2)
		campo.legenda.emit("Ele achou a água. Feche a porteira antes que algo o siga.", 5.0)
		_pontos_do_filhote()
		return
	if filhote.ocupado or medo > 0:
		return
	if campo.bando.ativo:                                     # encolhe e espera
		filhote.parar()
		return
	if eu.x > 72 and not _rastro and d < 25 and campo._tregua < 0:
		_rastro = true
		campo.cacada_fora("filhote", "Os Deinonychus farejaram o filhote. Fique entre eles e use a luz.")
		return
	var alvo := Vector3.INF
	if _isca_t > 0:
		alvo = _isca
	elif confia > 0 and d < 24:
		alvo = p
	var r := eu - Mundo.BEBEDOURO
	if alvo != Vector3.INF and r.x > -9.5 and r.x < 0 and absf(r.y) < 3.2:          # ja sente a agua: alinha com a porteira e entra
		alvo = Vector3(Mundo.BEBEDOURO.x + (0.4 if absf(r.y) < 0.8 or r.x > -5.0 else -6.8), 0, Mundo.BEBEDOURO.y)
		filhote.ir(alvo, 1.4)
		return
	if alvo == Vector3.INF or filhote.distancia(alvo) < 3.6:
		filhote.parar()
		if confia <= 0 and d < 12:
			campo._dizer("fome", "Ele parou. Dê mais folhas, ou toque a voz da manada no gravador.")
		return
	if dentro(Vector2(alvo.x, alvo.z), -1.0):                 # quem o chama esta la dentro: vai pela porteira
		alvo = Vector3(Mundo.BEBEDOURO.x - 7.0, 0, Mundo.BEBEDOURO.y)
	alvo.z = maxf(alvo.z, -87.0)
	filhote.ir(alvo, clampf(filhote.distancia(alvo) * 0.35, 1.0, 1.9))
	if _isca_t <= 0:
		confia -= filhote.vel * dt

func vigiar(dt: float, p: Vector3) -> void:
	_t += dt
	roda.rotation.x += dt * 0.7
	_cuidar_do_ovo(dt, Vector2(p.x, p.z))
	_cuidar_do_filhote(dt, p)
	if Missoes.passo["filhote"] in [1, 2]:
		_pontos_do_filhote()
