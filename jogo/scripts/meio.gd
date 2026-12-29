class_name Meio
extends Mata
## Secundaria No Meio Deles: um vale aberto, de noite, com dois Carnotauros nas bordas. O unico abrigo e uma manada de
## Brachiosaurus que atravessa devagar. Quem fica no meio passa; quem fica para tras, ou se adianta, e cacado.
## Na metade, o filhote prende a perna num cabo. Missoes.cria guarda o que aconteceu com ele: "salva" ou "perdida".

const MISSAO := "meio"
const ONDE := Vector2(-13.5, 128)                # na Estrada Reta
const INICIO := Vector2(0, 104)
const CASA := Vector2(-7, 92)
const VIA := [Vector2(2, 74), Vector2(-8, 44), Vector2(8, 10), Vector2(-4, -22), Vector2(-10, -58), Vector2(6, -92), Vector2(0, -126)]
const AGUA := 72.0                               # metros da manada ate cada parada
const CABO := 142.0
const PEDRAS := Vector2(0, -126)
const SAIDA := Vector2(2, -154)
## [adiante, de lado, escala]; o filhote e o ultimo
const LUGARES := [[13.0, 0.5, 1.5], [1.0, -7.6, 1.35], [0.0, 7.4, 1.3], [-14.0, -1.0, 1.42], [-3.5, 1.2, 0.42]]
const PASSO_DELES := 1.55
const PERTO := 8.0                               # de um adulto: ali ninguem ataca
const REGRA := "Sozinho, você é a presa mais fácil do vale.\nFique entre eles e ande no passo deles."
const REGRA_PE := "Eles não olham onde pisam.\nAnde entre dois deles, não embaixo das patas."
enum {RONDA, AVISO, BOTE, FOGE}

var bichos: Array[Vulto] = []                    # os quatro adultos e o filhote
var carnos: Array[Vulto] = []
var ficha: Ponto
var bilhete: Ponto
var caderno: Ponto
var cabo: Ponto
var s := 0.0                                     # quanto a manada ja andou
var parada := 0.0                                # segundos que ainda fica onde esta
var voltas := 0                                  # do cabo, ja soltas
var preso := false
var _curva := Curve2D.new()
var _so := 0.0                                   # ha quanto tempo ele esta sozinho
var _dentro := 0.0
var _larga := 0.0
var _chama := 0.0
var _modo := [RONDA, RONDA]
var _tm := [0.0, 0.0]
var _bote := [Vector3.ZERO, Vector3.ZERO]
var _prox := 0.0
var _laco: Node3D
var _musica: AudioStreamPlayer
var fim_: Ponto

func _ready() -> void:
	numero = 32
	missao = MISSAO
	meia = 74.0
	z_sul = 128.0
	z_norte = -180.0
	seguro = INICIO
	for v: Vector2 in VIA:
		_curva.add_point(v)
	livres = [[INICIO, 8.0], [CASA, 7.0], [VIA[2], 32.0], [PEDRAS, 30.0], [SAIDA, 7.0]]
	trilhas = [[INICIO, VIA[0], 9.0]]
	for i in VIA.size() - 1:
		trilhas.append([VIA[i], VIA[i + 1], 25.0])
	trilhas.append([PEDRAS, SAIDA, 5.0])
	limpos = [[CASA, 4.6], [PEDRAS, 3.0]]
	encosta = 12.0
	_ar(Color(0.105, 0.135, 0.165), 0.0160, Color(0.62, 0.76, 0.95), 0.95, Vector3(0.55, 0.62, -0.7))
	_volume_nevoa(Vector3(148, 7, 306), Vector3(0, 1.5, -26), 0.10, 2.4, 0.0, Color(0.66, 0.78, 0.90))
	_solo(Color(0.95, 1.05, 0.85, 1.0), Color(1.25, 1.1, 0.95, 0.0), 5.0)
	_montar_pecas()
	_cabana()
	_agua()
	_pedras()
	_criar_davi(seguro, 0)
	_verde(Color(0.8, 0.92, 0.9), 620, 11000)
	for q: Array in LUGARES:
		var b := _novo("brachiosaurus", _em(VIA[0]), q[2])
		b.desviar = desviar
		b.corpo = 1.0
		b.giro = 0.55 if q[2] > 1 else 1.4
		b.forca = 0.55
		bichos.append(b)
	for i in 2:
		var c := _novo("carnotaurus", _em(VIA[0] + Vector2(24 * (i * 2 - 1), 0)), 1.0)
		c.desviar = desviar
		c.corpo = 1.0
		c.giro = 2.6
		carnos.append(c)
	_laco = Node3D.new()
	add_child(_laco)
	l._roda(_laco, Vector3(0, 0.30, 0), 0.34, 0.10, Sala.velho("metal"), 0.30)
	l._bloco(_laco, Vector3(0, 0.12, 2.2), Vector3(0.05, 0.05, 4.4), l._cor(Color(0.10, 0.10, 0.11), 0, 0.5), false)
	l._bloco(_laco, Vector3(0, 0.5, 4.4), Vector3(0.22, 1.2, 0.22), Sala.velho("metal"), false)
	cabo = l._ponto(_laco, Vector3(0, 0.6, 0), "Segure para soltar o cabo", 2.4, 3.0)
	cabo.girou.connect(func() -> void: davi._tocar(Kit.som("corrente"), -10, 1.1))
	cabo.usado.connect(_soltou)
	_musica = Kit.fonte(self, "musica_travessia", -9)
	Kit.fonte(self, "vento_loop", -15).play()
	Kit.fonte(self, "insetos_loop", -20).play()
	_comecou()

func _cabana() -> void:
	var mad := Sala.velho("madeira")
	var g := l._grupo(CASA, -0.9)
	for q: Array in [[Vector3(-2.2, 1.3, 0), Vector3(0.14, 2.8, 4.0)], [Vector3(0, 1.3, 2.0), Vector3(4.4, 2.8, 0.14)], [Vector3(0, 1.3, -2.0), Vector3(4.4, 2.8, 0.14)]]:
		l._bloco(g, q[0], q[1], mad)
	l._bloco(g, Vector3(0.1, 2.78, 0), Vector3(5.0, 0.12, 4.6), Sala.velho("telha"), false, Vector3(0, 0, -0.08))
	l._bloco(g, Vector3(-1.2, 0.75, 0), Vector3(0.9, 0.1, 1.8), mad)
	l._luz(g, Vector3(-1.1, 1.5, 0.5), Color(1.0, 0.70, 0.38), 1.4, 7.0)
	l._bola(g, Vector3(-1.2, 0.95, 0.5), 0.08, l._cor(Color(1.0, 0.62, 0.28), 3.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 14:                                      # as noites, riscadas na parede
		l._bloco(g, Vector3(-2.11, 1.5 + 0.02 * (k % 3), -1.3 + k * 0.16 + (0.1 if k > 6 else 0.0)), Vector3(0.02, 0.26, 0.025), l._cor(Color(0.72, 0.66, 0.54), 0.1, 0.9), false, Vector3(0.08 * (k % 2), 0, 0))
	ficha = _papel(g, Vector3(-1.2, 0.82, -0.2), "Ler a folha de Olga", "Folha de Olga", ["“A Gênesis me paga para contar quantos chegam ao outro lado. Nunca perguntou como eu chego.”", "“Eles atravessam toda noite. Os dois de chifre vão nas bordas, esperando quem sobra. Quem anda no meio não sobra.”", "“Ande no passo deles. Não corra, não se adiante. E olhe as patas: eles não olham.”"], func() -> void:
		if Missoes.avancar(MISSAO, 1):
			acertar())
	_placa_de_volta(INICIO + Vector2(3.0, 3), 0.0, "Segure para voltar à Estrada Reta", "ESTRADA RETA")

## Estaca com um guizo e uma pedra em cima da outra: Olga marcou onde eles param.
func _marco(q: Vector2) -> Node3D:
	var g := l._grupo(q)
	l._bloco(g, Vector3(0, 0.8, 0), Vector3(0.09, 1.8, 0.09), Sala.velho("madeira"))
	l._bloco(g, Vector3(0.16, 1.45, 0), Vector3(0.34, 0.5, 0.02), l._cor(Color(0.42, 0.08, 0.06), 0.05, 1.0), false, Vector3(0, 0, 0.1))
	l._luz(g, Vector3(0, 1.6, 0.3), Color(1.0, 0.72, 0.40), 0.7, 5.0)
	return g

func _agua() -> void:
	var p := _curva.sample_baked(AGUA)
	var g := _marco(p + Vector2(-2.2, -1.0))
	bilhete = _papel(g, Vector3(0, 1.05, 0.14), "Ler o bilhete na estaca", "Bilhete na estaca", ["“Aqui eles bebem. Não saia do meio por causa da sede.”", "“A Gênesis armou cabos de aço adiante, para medir a força deles. Só os pequenos ficam presos. Eu solto quando dá tempo.”"], _leu_bilhete)
	var m := CylinderMesh.new()
	m.top_radius = 6.0
	m.bottom_radius = 6.0
	m.height = 0.04
	m.radial_segments = 28
	var mat := l._cor(Color(0.03, 0.05, 0.065), 0, 0.06) as StandardMaterial3D
	mat.metallic = 0.4
	for x: float in [-15.0, 14.0]:
		var c := p + Vector2(x, -9)
		var alto := -INF
		for k in 8:
			var b := c + Vector2.from_angle(k * TAU / 8) * 4.5
			alto = maxf(alto, altura(b.x, b.y))
		l._malha(self, m, Vector3(c.x, alto + 0.03, c.y), mat)

func _pedras() -> void:
	var g := l._grupo(PEDRAS)
	for k in 11:
		var a := k * TAU / 11
		var m := MeshInstance3D.new()
		m.mesh = Kit.malha("pedra1" if k % 2 else "pedra2")
		m.position = Vector3(cos(a) * 2.6, -0.1, sin(a) * 2.6)
		m.rotation.y = k * 2.1
		m.scale = Vector3.ONE * (0.28 + 0.06 * (k % 3))
		g.add_child(m)
	Restos.corpo(self, _em(PEDRAS + Vector2(0, -0.4)), PI, "Nilda", false, true)
	l._luz(g, Vector3(0, 1.6, 0.8), Color(1.0, 0.76, 0.46), 0.9, 7.0)
	for k in 7:                                       # ramos que nao cresceram ali: alguem os deixou
		l._bloco(g, Vector3(-1.0 + k * 0.34, 0.06, 1.1 + 0.2 * (k % 3)), Vector3(0.05, 0.05, 1.1), Sala.velho("madeira"), false, Vector3(0.05, k * 0.9, 0))
	caderno = _papel(g, Vector3(0.55, 0.25, 0.75), "Ler o caderno de Olga", "Caderno de Olga", ["“Noite 212. Chegaram cinco. Comigo, seis.”", "“Noite 340. A perna não dobra mais. Hoje eles andaram mais devagar. Não sei se foi por mim.”", "“Noite 341. Parei nas pedras. Eles pararam também. Se você está lendo, atravessou com eles. Então pararam aqui de novo.”"], _leu_caderno)
	var t := l._grupo(SAIDA, 0.0)
	fim_ = l._ponto(t, Vector3(0, 1.2, 0), "Segure para voltar à Estrada Reta", 1.2, 2.4)
	l._bloco(fim_, Vector3(0, -0.2, 0), Vector3(0.12, 2.2, 0.12), Sala.velho("madeira"))
	l._bloco(fim_, Vector3(0, 0.65, 0.08), Vector3(1.8, 0.4, 0.06), Sala.velho("madeira"), false)
	l._placa(fim_, tr("ESTRADA RETA"), Vector3(0, 0.65, 0.12), 0.0034, Color(0.88, 0.84, 0.70))
	fim_.usado.connect(func() -> void:
		fim_.progresso = 0.0
		Missoes.avancar(MISSAO, 6)
		_sair())

# ---------- estado ----------

func fim_s() -> float:
	return _curva.get_baked_length()

func repor() -> void:
	super()
	var p := passo()
	s = [0.0, 0.0, 0.0, 0.0, AGUA, fim_s(), fim_s()][clampi(p, 0, 6)]
	if p <= 4:
		Missoes.cria = ""
	parada = 4.0 if p in [3, 4] else 0.0
	preso = false
	voltas = 0
	_so = 0.0
	_dentro = 0.0
	_prox = 6.0
	for i in bichos.size():
		var b := bichos[i]
		b._acao += 1
		b.ocupado = false
		b.visible = i < 4 or Missoes.cria != "perdida"
		b.colocar(_em(_lugar(i)), _em(_lugar(i) + _rumo(s) * 6.0))
	for i in 2:
		_modo[i] = RONDA
		_tm[i] = 0.0
		carnos[i]._acao += 1
		carnos[i].ocupado = false
		carnos[i].visible = p < 5
		var c := _borda(i)
		carnos[i].colocar(_em(c), _em(c + _rumo(s) * 6.0))
	if p >= 3:
		var q := _curva.sample_baked(s) + _rumo(s) * (4.5 if p < 5 else -5.0)
		seguro = q
		davi.reviver(_em(q, 0.05), atan2(-_rumo(s).x, -_rumo(s).y))
	acertar()

func acertar() -> void:
	var p := passo()
	ficha.ativo = p == 1
	bilhete.ativo = p == 3 and s >= AGUA
	caderno.ativo = p == 5
	cabo.ativo = preso
	_laco.visible = preso
	volta.ativo = p <= 2
	fim_.ativo = p == 6

func _rumo(d: float) -> Vector2:
	return (_curva.sample_baked(minf(d + 3.0, fim_s())) - _curva.sample_baked(minf(d, fim_s() - 3.0) - 3.0)).normalized()

## O lugar de cada um na manada. No fim, os quatro param em volta das pedras.
func _lugar(i: int) -> Vector2:
	var q: Array = LUGARES[i]
	if s >= fim_s() - 0.5:
		return PEDRAS + ([Vector2(3, -15), Vector2(-13, -3), Vector2(13, -1), Vector2(-9, 13), Vector2(4.2, 3.6)][i] as Vector2)
	var d: float = clampf(s + q[0], 0.0, fim_s())
	var r := _rumo(d)
	return _curva.sample_baked(d) + r * (s + q[0] - d) + Vector2(-r.y, r.x) * q[1]

func _borda(i: int) -> Vector2:
	var lado := i * 2.0 - 1.0
	var r := _rumo(s)
	return _curva.sample_baked(s) + r * (sin(_t * 0.17 + i * 2.0) * 12.0 - 3.0) + Vector2(-r.y, r.x) * lado * (15.0 if preso else 21.0)

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	match passo():
		1: return CASA + Vector2(0.4, -0.2)
		2: return _curva.sample_baked(4.0)
		3: return bilhete_em() if bilhete.ativo else _curva.sample_baked(s + 4.0)
		4: return Vector2(_laco.global_position.x, _laco.global_position.z) if preso else _curva.sample_baked(minf(s + 4.0, fim_s()))
		5: return PEDRAS + Vector2(0.5, 1.0)
		6: return SAIDA
	return Vector2.INF

func bilhete_em() -> Vector2:
	return Vector2(bilhete.global_position.x, bilhete.global_position.z)

func levando() -> Array:
	return [tr("Voltas do cabo: %d de 3") % voltas] if preso else []

func folha() -> Dictionary:
	return {"area": Rect2(-60, -168, 120, 286), "mato": 90, "vias": trilhas.map(func(t: Array) -> Array: return [t[0], t[1]]), "marcas": [["Cabana de Olga", CASA], ["Água", _curva.sample_baked(AGUA)], ["Pedras", PEDRAS]], "saidas": [["A Estrada Reta", INICIO]]}

func em_perigo() -> bool:
	return passo() in [3, 4]

## Perto de um adulto, ou entre eles.
func abrigado(p: Vector3) -> bool:
	for i in 4:
		if bichos[i].distancia(p) < PERTO:
			return true
	var c := _curva.sample_baked(s)
	return Vector2(p.x, p.z).distance_to(c) < 9.0

# ---------- acoes ----------

func _leu_bilhete() -> void:
	if not Missoes.avancar(MISSAO, 3):
		return
	parada = 5.0
	seguro = _curva.sample_baked(AGUA)
	acertar()

func _soltou() -> void:
	cabo.progresso = 0.0
	if not preso:
		return
	voltas += 1
	davi._tocar(Kit.som("gancho"), -4, 1.0)
	if voltas < 3:
		return
	preso = false
	Missoes.cria = "salva"
	Missoes.salvar()
	bichos[4]._acao += 1
	bichos[4].ocupado = false
	bichos[4].falar("canto_filhote", 8)
	bichos[0].falar("canto_gigante", 6)
	parada = 7.0
	_so = 0.0
	legenda.emit("O cabo cai. Eles esperaram. Volte para o meio com ele.", 5.0)
	acertar()

func _perdeu() -> void:
	preso = false
	Missoes.cria = "perdida"
	Missoes.salvar()
	parada = 0.0
	acertar()
	var c := bichos[4]
	c.falar("canto_filhote", 10)
	for i in 2:
		_modo[i] = FOGE
		_tm[i] = -9.0
		carnos[i].ir(c.global_position + Vector3(i * 3.0 - 1.5, 0, 0), 5.0)
	legenda.emit("Atrás de você, um grito curto. A manada não olha para trás.", 5.0)
	var esta := _cena
	await _esperar(6.0)
	if esta == _cena and is_inside_tree():
		c.visible = false

func _leu_caderno() -> void:
	if not Missoes.avancar(MISSAO, 5):
		return
	bichos[0].falar("canto_gigante", 4)
	acertar()
	var esta := _cena
	legenda.emit("Eles ainda param aqui, toda noite. Hoje contaram você.", 6.0)
	await _esperar(7.0)
	if esta == _cena and is_inside_tree():
		legenda.emit("O filhote põe um ramo nas pedras. É assim que eles ficaram aqui." if Missoes.cria == "salva" else "Um ramo novo cai nas pedras. Falta um deles.", 6.0)

# ---------- a travessia ----------

func _physics_process(dt: float) -> void:
	_t += dt
	if davi.morto:
		return
	var p := davi.global_position
	var q := Vector2(p.x, p.z)
	var ps := passo()
	if ps == 2:
		_dentro = _dentro + dt if q.distance_to(_curva.sample_baked(1.0)) < 9.0 else 0.0
		if _dentro > 1.5 and Missoes.avancar(MISSAO, 2):
			parada = 2.0
			seguro = _curva.sample_baked(4.0)
			bichos[0].falar("canto_gigante", 6)
			_musica.play()
			legenda.emit("Eles começam a andar. Ande no passo deles, e olhe as patas.", 5.0)
			acertar()
	_andar(dt, q)
	_patas(p)
	if ps in [3, 4]:
		_sozinho(dt, p)
		_cacar(dt, p)
	elif ps < 3:
		for i in 2:
			_seguir_borda(i)
	else:
		for c in carnos:
			c.visible = false

func _andar(dt: float, q: Vector2) -> void:
	var ps := passo()
	parada -= dt
	if ps in [3, 4] and parada <= 0 and not preso:
		var r := _rumo(s)
		var atras := -(q - _curva.sample_baked(s)).dot(r)
		var ritmo := 0.55 if atras > 7.0 else 1.0         # quem fica para tras ainda alcanca
		var ate := AGUA if ps == 3 else fim_s()
		var antes := s
		s = minf(ate, s + PASSO_DELES * ritmo * dt)
		if ps == 3 and s >= AGUA and antes < AGUA:
			acertar()
			_dizer("bebem", "Eles pararam para beber. Há um bilhete na estaca, no meio deles.", 5.0)
		elif ps == 4 and antes < CABO and s >= CABO:
			_prender()
		elif ps == 4 and s >= fim_s():
			_chegou()
	for i in bichos.size():
		var b := bichos[i]
		if i == 4 and (preso or Missoes.cria == "perdida"):
			continue
		var alvo_ := _lugar(i)
		var d := alvo_ - Vector2(b.global_position.x, b.global_position.z)
		var chegou_: bool = s >= fim_s() or parada > 0 or ps < 3 or ps == 3 and s >= AGUA
		if chegou_ and d.length() < 2.5:
			b.parar()
			if not b.ocupado and ps >= 3 and _rng.randf() < dt * 0.12:
				b.agir("Baixar")
			continue
		if b.ocupado and d.length() > 3.0:
			b._acao += 1
			b.ocupado = false
		var rr := _rumo(s)
		b.ir(_em(alvo_ + (Vector2.ZERO if chegou_ else rr * 6.0)), clampf(PASSO_DELES + d.dot(rr) * 0.22, 0.5, 2.6) if not chegou_ else 1.6)

func _prender() -> void:
	var c := bichos[4]
	preso = true
	voltas = 0
	parada = 0.0
	_larga = 0.0
	_chama = 0.0
	_so = 0.0
	_prox = 5.0
	c.parar()
	c._acao += 1
	c.ocupado = false
	_laco.global_position = c.global_position + c.global_basis.orthonormalized() * Vector3(0.45, 0, 0.9)
	_laco.global_position.y = altura(_laco.global_position.x, _laco.global_position.z)
	c.falar("canto_filhote", 10)
	davi._tocar(Kit.som("corrente"), 0, 0.8)
	seguro = Vector2(c.global_position.x, c.global_position.z)
	legenda.emit("O filhote ficou preso num cabo. Solte as três voltas. Quando um Carnotauro investir, ponha o filhote entre vocês.", 7.5)
	acertar()

func _chegou() -> void:
	if not Missoes.avancar(MISSAO, 4):
		return
	seguro = PEDRAS + Vector2(0, 5)
	_so = 0.0
	for i in 2:
		_modo[i] = RONDA
	legenda.emit("Eles param em volta de umas pedras. Os Carnotauros não passam daqui.", 5.5)
	acertar()

## As patas empurram; quem fica embaixo de uma que desce se machuca.
func _patas(p: Vector3) -> void:
	for i in 4:
		var b := bichos[i]
		if b.destino == Vector3.INF or b.ocupado or b.distancia(p) > 6.0:
			continue
		var o := b.to_local(p)
		for f: Vector2 in [Vector2(0.8, -1.0), Vector2(-0.8, -1.0), Vector2(0.74, 2.0), Vector2(-0.74, 2.0)]:
			if absf(o.x - f.x) < 0.34 and o.z < f.y and o.z > f.y - 0.75 and o.y < 1.0:      # logo a frente da pata
				davi.ferir(Nivel.dano(1), b.to_global(Vector3(f.x * 0.4, 0, f.y + 0.6)), REGRA_PE)
				return

func _sozinho(dt: float, p: Vector3) -> void:
	if preso:
		var f := bichos[4].distancia(p)
		_larga = _larga + dt if f > 13.0 else maxf(0.0, _larga - dt)
		_chama += dt
		if _larga > 3.0 and _larga - dt <= 3.0:
			legenda.emit("Eles esperam por ele. Se você se afastar mais, não vão esperar.", 4.0)
		if _larga > 9.0:
			_perdeu()
		return
	if abrigado(p):
		_so = maxf(0.0, _so - dt * 2.0)
		return
	var antes := _so
	_so += dt * Nivel.sente()
	if antes < 1.2 and _so >= 1.2:
		legenda.emit("Você está sozinho. Volte para o meio.", 3.0)

func _seguir_borda(i: int) -> void:
	var c := carnos[i]
	if c.ocupado:
		return
	var b := _em(_borda(i))
	if c.distancia(b) > 2.0:
		c.ir(b, clampf(c.distancia(b) * 0.4, 1.2, 4.5))
	else:
		c.parar()

func _cacar(dt: float, p: Vector3) -> void:
	_prox -= dt
	for i in 2:
		var c := carnos[i]
		_tm[i] += dt
		match _modo[i]:
			RONDA:
				_seguir_borda(i)
				var quer: bool = (preso and (bichos[4].distancia(p) < 11.0 or not abrigado(p))) or _so > 3.0
				if quer and _prox <= 0 and not Nivel.paz() and _modo[1 - i] in [RONDA, FOGE] and c.distancia(p) < carnos[1 - i].distancia(p) + (50.0 if preso and voltas % 2 == i else 0.0):
					_modo[i] = AVISO
					_tm[i] = 0.0
					_prox = 7.5 / Nivel.sente()
					c._acao += 1
					c.ocupado = false
					c.agir("Rugir" if c.anim.has_animation("Rugir") else "Alerta", "rosnado", 12)
			AVISO:
				c.rotation.y = rotate_toward(c.rotation.y, atan2(-(p.x - c.global_position.x), -(p.z - c.global_position.z)), dt * 3.0)
				if not preso and abrigado(p) and _so < 1.0:
					_recuar(i)
				elif _tm[i] > 1.8:
					c._acao += 1
					c.ocupado = false
					var d := ((p - c.global_position) * Vector3(1, 0, 1)).normalized()
					_bote[i] = p + d * 7.0
					_modo[i] = BOTE
					_tm[i] = 0.0
			BOTE:
				c.ir(_bote[i], 8.2)
				if preso and _coberto_pelo_filhote(c.global_position, p) and c.distancia(bichos[4].global_position) < 4.6:
					bichos[4].falar("canto_filhote", 6)
					_recuar(i)
				elif not preso and abrigado(p):
					var g: Vulto = bichos[0]
					for b: Vulto in bichos.slice(0, 4):
						if b.distancia(p) < g.distancia(p):
							g = b
					if c.distancia(p) < 9.0:
						g.falar("canto_gigante", 8)
						davi.cam.tremor = 0.8
						_recuar(i)
				elif c.distancia(p) < 2.9:
					davi.ferir(Nivel.dano(2 if not preso else 1), c.global_position, REGRA)
					_recuar(i)
				elif c.distancia(_bote[i]) < 1.5 or _tm[i] > 4.5:
					_recuar(i)
			FOGE:
				if _tm[i] > 0 and not c.ocupado:
					c.ir(_em(_borda(i)), 5.0)
				if _tm[i] > 3.0:
					_modo[i] = RONDA

func _recuar(i: int) -> void:
	_modo[i] = FOGE
	_tm[i] = 0.0
	_so = minf(_so, 1.0)
	carnos[i]._acao += 1
	carnos[i].ocupado = false

## O filhote esta entre os dois?
func _coberto_pelo_filhote(de: Vector3, p: Vector3) -> bool:
	var a := Vector2(de.x, de.z)
	var b := Vector2(p.x, p.z)
	var f := Vector2(bichos[4].global_position.x, bichos[4].global_position.z)
	return b.distance_to(f) < 4.5 and f.distance_to(Geometry2D.get_closest_point_to_segment(f, a, b)) < 1.9 and a.distance_to(f) < a.distance_to(b) + 0.3

# ---------- na Estrada Reta ----------

static func montar(c: Planicie) -> void:
	if not Missoes.feita("estrada"):
		return
	var g := c.l._grupo(ONDE, 0.35)
	var mad := Sala.velho("madeira")
	c.l._bloco(g, Vector3(0, 1.0, 0), Vector3(0.12, 2.2, 0.12), mad)
	c.l._bloco(g, Vector3(0.22, 1.7, 0), Vector3(0.44, 0.62, 0.02), c.l._cor(Color(0.42, 0.08, 0.06), 0.05, 1.0), false, Vector3(0, 0, 0.1))
	c.l._roda(g, Vector3(0, 0.12, 1.0), 0.5, 0.10, c.l._cor(Color(0.16, 0.11, 0.07), 0, 1.0))
	c._obstaculo(ONDE.x, ONDE.y, 0.6)
	if Missoes.feita(MISSAO):                         # eles passaram a pastar deste lado, e o Carnotauro nao chega perto
		var tam := [1.35, 1.2] + ([0.46] if Missoes.cria == "salva" else [])
		c.manadas.append(Pasto.criar(c, ["brachiosaurus", "brachiosaurus", "brachiosaurus"].slice(0, tam.size()), tam, ONDE + Vector2(-17, 4), 8.0))
		c.bicho.longe_de = c.bicho.longe_de + [[ONDE + Vector2(-14, 4), 24.0]]
		return
	var e := c.l._ponto(g, Vector3(0, 1.2, 0.3), "Segure para seguir as pegadas", 1.0, 2.6)
	e.usado.connect(func() -> void:
		e.progresso = 0.0
		if c.em_perigo():
			c.legenda.emit("Agora não.", 2.0)
			return
		if c.eventos.has("vai"):
			return
		c.eventos["vai"] = 32
		Missoes.achar(MISSAO)
		c.abrigar(ONDE + Vector2(1.6, 1.8))
		c.terminou.emit())

static func chamar(c: Regiao) -> void:
	Missoes.achar(MISSAO)
	c.legenda.emit("[rádio] — Pegadas do tamanho de uma mesa, a oeste, no começo da Estrada Reta. E no meio delas, pegadas de gente.", 6.5)
