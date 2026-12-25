class_name Chifres
extends Node3D
## Uma familia de Triceratops. Nao caca ninguem: avisa, e so ataca quem insiste.
## A raiva sobe com quem chega perto ou corre, e desce com quem recua devagar.

enum {CALMO, AVISO, PREPARO, CARGA, VOLTA}
const VISTA := 14.0             # enxerga mal: de mais longe que isso, so ouve
const VISTA_BAIXO := 9.0        # quem anda agachado
const TERRITORIO := 24.0        # a investida nunca passa disto
const REGRA := "O Triceratops só defende o filhote.\nQuando ele balançar os chifres, recue devagar. Não corra."

var mapa: Node3D                # a Floresta ou o Vale
var casa: Vector2
var ataca := true
var manso := 1.0                # multiplica a raiva contra quem anda agachado
var macho: Vulto
var femea: Vulto
var filhote: Vulto
var guarda: Vulto               # quem se poe entre o jogador e o filhote
var estado := CALMO
var raiva := 0.0
var t := 0.0
var _tregua := 0.0
var _pasto := 2.0
var _bufo := 0.0
var _antes := 99.0
var _recuo := 0.0               # velocidade com que o jogador se afasta
var _preso := 0.0
var _onde := Vector3.ZERO
var _mira := Vector3.ZERO
var _disse := {}

func montar(m: Node3D, onde: Vector2, investe := true) -> void:
	mapa = m
	casa = onde
	ataca = investe
	macho = _um(1.0)
	femea = _um(0.9)
	filhote = _um(0.40)
	filhote.desviar = func(p: Vector3, r: float) -> Vector3: return _fora_dos_outros(p, r)
	for a: Vulto in [macho, femea]:
		a.atingido.connect(func(_q: String) -> void: _irritar(1.0))
	Ruido.ouvido.connect(_ouvir)
	Ruido.distracao.connect(_fogo)
	repor()

func _um(e: float) -> Vulto:
	var v: Vulto = mapa._novo("triceratops", Vector3(casa.x, 0, casa.y), e)
	v.corpo = 1.25 * e
	v.forca = 0.5 if e > 0.5 else 0.0
	if mapa.has_method("desviar"):
		v.desviar = mapa.desviar
	return v

func _fora_dos_outros(p: Vector3, r: float) -> Vector3:
	if mapa.has_method("desviar"):
		p = mapa.desviar(p, r)
	for a: Vulto in [macho, femea]:
		var d := Vector2(p.x - a.global_position.x, p.z - a.global_position.z)
		if d.length() < 2.4 and d.length() > 0.01:
			var n := d.normalized() * 2.4
			p = Vector3(a.global_position.x + n.x, p.y, a.global_position.z + n.y)
	return p

func _p(x: float, z: float) -> Vector3:
	return Vector3(casa.x + x, 0, casa.y + z)

func repor() -> void:
	raiva = 0.0
	_tregua = 0.0
	_antes = 99.0
	guarda = macho
	_mudar(CALMO)
	for q: Array in [[macho, _p(-3.5, -1.6), _p(-9, 9)], [femea, _p(4.0, -2.5), _p(-4, -9)], [filhote, _p(1.0, -5.5), _p(6, -9)]]:
		var v: Vulto = q[0]
		_soltar(v)
		v.parar()
		v.solido(true)
		v.colocar(q[1], q[2])

func atacando() -> bool:
	return estado in [PREPARO, CARGA]

func _mudar(e: int) -> void:
	estado = e
	t = 0.0

## Interrompe a animacao unica que estiver tocando.
func _soltar(v: Vulto) -> void:
	v._acao += 1
	v.ocupado = false

func _dizer(chave: String, texto: String, s := 5.0) -> void:
	if not _disse.has(chave):
		_disse[chave] = true
		mapa.legenda.emit(texto, s)

func _irritar(k: float) -> void:
	if _tregua <= 0:
		raiva = minf(1.0, raiva + k)

func _perto(p: Vector3) -> float:
	return minf(filhote.distancia(p), minf(macho.distancia(p), femea.distancia(p)))

## Correr perto deles e o pior erro.
func _ouvir(pos: Vector3, alcance: float) -> void:
	if alcance < 13:
		return
	var d := _perto(pos)
	if d < VISTA:
		_irritar(0.22)
	elif d < alcance * 1.4 and raiva < 0.5:       # longe, so levantam a cabeca
		_irritar(0.12)

## O fogo os faz recuar, e a voz de um carnivoro grande tambem, mesmo vinda do gravador.
func _fogo(pos: Vector3, alcance: float, som: String) -> void:
	var voz := som in ["rugido", "urro"]
	if som != "fogo" and not voz or _perto(pos) > (45.0 if voz else minf(alcance, 22.0)) or estado == CARGA:
		return
	raiva = 0.0
	_tregua = 8.0
	_disse["aviso"] = true
	for v: Vulto in [macho, femea, filhote]:
		_soltar(v)
		var fora := ((v.global_position - pos) * Vector3(1, 0, 1)).normalized()
		v.ir(_no_territorio(v.global_position + fora * 6.0, 14.0), 2.0)
	_mudar(CALMO)

func _no_territorio(p: Vector3, raio: float) -> Vector3:
	var d := Vector2(p.x, p.z) - casa
	d = d.limit_length(raio)
	return Vector3(casa.x + d.x, 0, casa.y + d.y)

func _virar(v: Vulto, p: Vector3, dt: float, g: float) -> void:
	v.rotation.y = rotate_toward(v.rotation.y, atan2(v.global_position.x - p.x, v.global_position.z - p.z), dt * g)

func _frente(v: Vulto, p: Vector3) -> float:
	var d := ((p - v.global_position) * Vector3(1, 0, 1)).normalized()
	return Vector3(-sin(v.rotation.y), 0, -cos(v.rotation.y)).dot(d)

func vigiar(dt: float, p: Vector3) -> void:
	var d := _perto(p)
	if d > 90 and estado == CALMO:
		return
	t += dt
	_tregua -= dt
	_bufo -= dt
	_recuo = lerpf(_recuo, clampf((d - _antes) / dt, -8, 8), 1.0 - exp(-5.0 * dt))
	_antes = d
	_sentir(dt, d)
	match estado:
		CALMO:
			_pastar(dt)
			if raiva > 0.3:
				guarda = macho if macho.distancia(p) < femea.distancia(p) + 4 else femea
				_soltar(guarda)
				_soltar(filhote)
				_mudar(AVISO)
		AVISO:
			_avisar(dt, p)
		PREPARO:
			if t < 0.65:                                  # depois disto ja escolheu para onde vai
				_mira = p
			_virar(guarda, _mira, dt, 1.6)
			if t > 1.1:
				_soltar(guarda)
				guarda.solido(false)
				guarda.giro = 0.55                    # pesado: quem sai de lado escapa
				var reto := ((_mira - guarda.global_position) * Vector3(1, 0, 1)).normalized()
				guarda.ir(_no_territorio(_mira + reto * 5.0, TERRITORIO), 7.4)
				_preso = 0.0
				_onde = guarda.global_position
				_mudar(CARGA)
		CARGA:
			_investir(dt, p)
		VOLTA:
			if not guarda.ocupado and guarda.destino == Vector3.INF:
				guarda.solido(true)
				guarda.giro = 0.9
				if Vector2(guarda.global_position.x, guarda.global_position.z).distance_to(casa) > 9:
					guarda.ir(_p(-3.5, -1.6), 1.9)
				else:
					_mudar(AVISO if raiva > 0.3 else CALMO)
			if raiva >= 1.0 and _tregua < 0 and t > 2:
				guarda.solido(true)
				_mudar(AVISO)

func _sentir(dt: float, d: float) -> void:
	var davi: Davi = mapa.davi
	var longe := VISTA_BAIXO if davi.mov.agachado else VISTA
	var ganho := -0.14
	if d < longe and not davi.morto:
		ganho = lerpf(0.55, 0.10, clampf((d - 4.0) / (longe - 4.0), 0, 1))
		if _recuo > 0.4 and not davi.mov.correndo_de_fato():      # esta indo embora: tudo bem
			ganho = -0.16
		elif davi.mov.velocidade() < 0.3 and d > 6.5:
			ganho = 0.02 if raiva < 0.6 else -0.05
	if ganho > 0 and davi.mov.agachado:
		ganho *= manso
	if ganho > 0 and _tregua > 0:
		ganho = 0.0
	raiva = clampf(raiva + ganho * dt, 0.0, 1.0)

## Poe-se na frente do filhote, balanca os chifres e raspa o chao.
func _avisar(dt: float, p: Vector3) -> void:
	var f := filhote.global_position
	var rumo := ((p - f) * Vector3(1, 0, 1)).normalized()
	var posto := _no_territorio(f + rumo * minf(5.0, maxf(3.4, filhote.distancia(p) * 0.45)), 13.0)
	if not guarda.ocupado:
		if guarda.distancia(posto) > 2.2 and raiva < 0.85 and _bufo < 1.5:
			guarda.ir(posto, 1.9)
		else:
			guarda.parar()
			_virar(guarda, p, dt, 1.1)
			if _bufo < 0 and _frente(guarda, p) > 0.8:
				_bufo = 4.6
				guarda.agir("Alerta", "bufo", 5)
				_dizer("aviso", "Ele balança os chifres: é um aviso. Recue devagar, sem correr.")
	else:
		_virar(guarda, p, dt, 0.5)
	if not filhote.ocupado and filhote.destino == Vector3.INF and filhote.distancia(p) < 8:
		filhote.ir(_no_territorio(f - rumo * 4.0, 11.0), 2.0)
	if raiva < 0.08:
		_mudar(CALMO)
	elif ataca and not Nivel.paz() and raiva >= 1.0 and t > 1.6 and _tregua < 0:       # nunca investe sem ter avisado
		_soltar(guarda)
		guarda.parar()
		guarda.agir("Alerta", "brado", 8)
		guarda.anim.speed_scale = 1.6
		_dizer("carga", "Ele vai investir! Saia da frente.", 3.0)
		_mudar(PREPARO)

func _investir(dt: float, p: Vector3) -> void:
	var v := guarda
	var davi: Davi = mapa.davi
	if v.distancia(p) < 3.3 * v.scale.x and _frente(v, p) > 0.80 and not davi.morto:
		v.parar()
		v.agir("Golpe")
		davi.ferir(Nivel.dano(2), v.global_position, REGRA)
		_acabar()
		return
	_preso += dt
	if _preso > 0.4:                                  # bateu num tronco
		if v.distancia(_onde) < 0.7:
			v.parar()
			v.agir("Alerta", "bufo", 3)
			_acabar()
			return
		_preso = 0.0
		_onde = v.global_position
	if v.destino == Vector3.INF or t > 4.5:
		v.parar()
		_acabar()

func _acabar() -> void:
	raiva = 0.35
	_tregua = 5.0
	_mudar(VOLTA)

## O macho pasta do lado de dentro: da estrada velha, ele nao ve quem passa.
func _pastar(dt: float) -> void:
	_pasto -= dt
	if _pasto > 0:
		return
	_pasto = randf_range(3, 6)
	var v: Vulto = [macho, femea, filhote].pick_random()
	if v.ocupado or v.destino != Vector3.INF:
		return
	if randf() < 0.65:
		v.agir("Baixar", "bufo" if v == femea and randf() < 0.4 else "", -6)
		return
	var lado: Vector3 = {macho: _p(-3.5, -1.6), femea: _p(4.0, -2.5), filhote: _p(1.0, -5.5)}[v]
	v.ir(lado + Vector3(randf_range(-2, 2), 0, randf_range(-1, 1)), 0.9 * v.scale.x + 0.1)
