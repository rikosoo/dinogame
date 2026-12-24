class_name Espino
extends Predador
## O dono do lago. Quase cego e surdo fora d'agua: o que ele sente e a agua se mexer.
## Nada com so a vela de fora, ergue-se e brame antes de atacar, e nao deixa a agua.

signal bramiu
signal curioso
signal largou

const SENTE := 34.0             # ate onde um movimento na agua chega nele

var fundura := Callable()       # (x, z) -> metros de agua
var centro_lago := Vector2.ZERO
var agua := 0.0                 # altura da superficie
var molhar := Callable()        # (posicao, forca) abre um anel na agua
var nadando := true
var _leito := Callable()
var _onda := 0.0
var _espera := 0.0
var _seco := 0.0
var na_boca := false             # ergueu o jogador para fora d'agua
var _osso: Node3D

## Chamado depois de iniciar(): troca o chao pelo leito do lago, com o corpo boiando onde e fundo.
func mergulhar() -> void:
	_leito = altura
	altura = _nivel

func _nivel(x: float, z: float) -> float:
	return agua - 4.1 if nadando else maxf(_leito.call(x, z), agua - 1.9)

func ativar(p: Vector3, olhar := Vector3.INF) -> void:
	nadando = true
	super(p, olhar)
	passo = "Nadar"
	_espera = 0.0
	_seco = 0.0

func limitar(p: Vector3) -> Vector3:
	return _ate(p, 0.30)

## O ponto mais perto de p com essa fundura: anda para o centro do lago e depois volta ate a beira.
func _ate(p: Vector3, minimo: float) -> Vector3:
	p.y = 0
	if fundura.call(p.x, p.z) > minimo:
		return p
	var c := Vector3(centro_lago.x, 0, centro_lago.y)
	var fora := p
	for i in 60:
		fora = p
		p = p.move_toward(c, 0.75)
		if fundura.call(p.x, p.z) > minimo:
			break
	for i in 5:
		var m := (fora + p) / 2.0
		if fundura.call(m.x, m.z) > minimo:
			p = m
		else:
			fora = m
	return p

func na_agua() -> float:
	var p := davi.global_position
	return fundura.call(p.x, p.z) if p.y < agua else 0.0

## Quanto a agua se mexe em volta do jogador, por segundo de atencao.
static func agitacao(v: float, agachado: bool, correndo: bool, f: float) -> float:
	if f < 0.06 or v < 0.15:
		return 0.0
	return (0.055 if agachado else (1.1 if correndo else 0.38)) * lerpf(1.0, 1.8, clampf((f - 0.4) / 0.8, 0.0, 1.0))

func perceber(dt: float) -> void:
	distraido = maxf(0.0, distraido - dt)
	vendo = false
	var ganho := 0.0
	var p := davi.global_position
	var d := distancia(p)
	var f := na_agua()
	if not davi.morto and f > 0.0 and d < SENTE:
		ganho = agitacao(davi.mov.velocidade(), davi.mov.agachado, davi.mov.correndo_de_fato(), f) * lerpf(1.3, 0.8, d / SENTE)
		ganho *= 1.0 + davi.ferimentos * 0.4                    # sangue na agua
		if distraido > 0 and d > 7:
			ganho *= 0.08
		elif ganho > 0:
			ultimo = p
	# fora d'agua so percebe quem para bem na frente do focinho
	if not davi.morto and not nadando and d < dados.visao and frente().dot(((p - global_position) * Vector3(1, 0, 1)).normalized()) > 0.6 and not (davi.mov.agachado and davi.mov.velocidade() < 0.3):
		vendo = true
		ganho = maxf(ganho, 0.5)
		ultimo = p
	atencao = clampf(atencao + (ganho * Nivel.sente() if ganho > 0 else (0.0 if distraido > 0 else -0.11)) * dt, 0.0, 0.8 if Nivel.paz() else 1.0)

func _escutar(_pos: Vector3, _alcance: float) -> void:
	pass

## So o que cai na agua o atrai.
func _distrair(pos: Vector3, _alcance: float, som: String) -> void:
	if not ativo or som != "agua" or distancia(pos) > SENTE + 8 or estado in [ALERTA, DESISTE] or ocupado:
		return
	if estado == ATAQUE and distancia(davi.global_position) < 9:
		return
	atencao = clampf(atencao, 0.6, 0.75)
	distraido = 13.0
	ultimo = pos
	if estado == ATAQUE:
		parar()
		mudar(CURIOSO)

func _erguer(sim: bool) -> void:
	if nadando != sim:
		return
	nadando = not sim
	passo = "" if sim else "Nadar"
	if sim:
		falar("mergulho", 2)
		molhar.call(global_position, 1.6)

func _ponto_fundo() -> Vector3:
	for i in 20:
		var a := randf() * TAU
		var p := Vector3(centro_lago.x + cos(a) * 9.0, 0, centro_lago.y + sin(a) * 5.0)
		if fundura.call(p.x, p.z) > 2.3 and distancia(p) > 5:
			return p
	return Vector3(centro_lago.x, 0, centro_lago.y)

func _physics_process(dt: float) -> void:
	super(dt)
	if not ativo:
		return
	# limitar o destino nao basta: na curva o corpo passaria da margem, ou nadaria no raso
	var fica := _ate(global_position, 2.0 if nadando else 0.30)
	global_position = Vector3(fica.x, global_position.y, fica.z)
	# o corpo sobe e desce na agua mesmo parado
	global_position.y = lerpf(global_position.y, altura.call(global_position.x, global_position.z), 1.0 - exp(-2.2 * dt))
	_onda -= dt
	if _onda < 0 and (destino != Vector3.INF or ocupado):
		_onda = 0.75
		molhar.call(global_position + frente() * 2.0, 0.75 if nadando else 1.2)
	t += dt
	_conduzir_golpe(dt)
	_carregar()
	if estado != DESISTE:
		perceber(dt)
	match estado:
		ROTINA:
			if atencao >= 1.0:
				_alertar()
			elif atencao > 0.35 and ultimo != Vector3.INF:
				parar()
				mudar(CURIOSO)
				curioso.emit()
			elif destino == Vector3.INF:
				_espera -= dt
				if _espera <= 0:
					_espera = randf_range(1.0, 4.0)
					ir(_ponto_fundo(), dados.ronda)
		CURIOSO:
			if atencao >= 1.0:
				_alertar()
			elif atencao < 0.10:
				parar()
				mudar(ROTINA)
			elif t > 0.8:                       # vem ver, ainda submerso, e para a uma distancia
				var alvo := _submerso(ultimo)
				if distancia(alvo) > 1.5 and distancia(ultimo) > 8.5:
					ir(alvo, dados.ronda * 1.25)
				else:
					parar()
					olhar_para(ultimo, dt)
			else:
				olhar_para(ultimo, dt)
		ALERTA:
			olhar_para(davi.global_position, dt)
			if t > 2.0 or (t > 1.2 and na_agua() > 0.0 and davi.mov.correndo_de_fato()):      # nem termina o bramido
				_acao += 1
				ocupado = false
				_seco = 0.0
				mudar(ATAQUE)
		ATAQUE:
			_cacar(dt)
		DESISTE:
			if t > 2.5 and destino == Vector3.INF and not nadando:
				ir(Vector3(centro_lago.x, 0, centro_lago.y), dados.ronda * 1.3)
			if t > 2.5 and fundura.call(global_position.x, global_position.z) > 2.2:
				_erguer(false)
				falar("mergulho", -4)
				atencao = 0.0
				ultimo = Vector3.INF
				parar()
				mudar(ROTINA)
				largou.emit()

## Quem cai na agua de uma vez chama o dono do lago na hora.
func susto(p: Vector3) -> void:
	if not ativo or Nivel.paz() or estado in [ALERTA, ATAQUE, DESISTE] or distancia(p) > SENTE:
		return
	ocupado = false
	ultimo = p
	_alertar()

## A mordida que mata tambem leva: ele ergue o jogador na boca ate a tela escurecer.
func _carregar() -> void:
	if davi.morto and not na_boca and estado == ATAQUE and distancia(davi.global_position) < dados.alcance * 1.3 and _golpe > dados.preparo:
		na_boca = true
		_golpe = -1.0
		davi.set_physics_process(false)
		agir("Rugir", "bramido", 6)
		if not _osso:
			_osso = Kit.no_osso(self, "mandibula")
	if na_boca:
		if davi.morto:
			davi.global_position = _osso.global_position + frente() * 1.1 - Vector3.UP * 0.9
		else:
			na_boca = false

## O ponto mais perto do alvo em que ele ainda cabe mergulhado.
func _submerso(p: Vector3) -> Vector3:
	return _ate(p, 2.3)

func _alertar() -> void:
	parar()
	mudar(ALERTA)
	_erguer(true)
	agir("Rugir", "bramido", 12)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.9)
	bramiu.emit()

func _cacar(dt: float) -> void:
	if ocupado:
		return
	var p := davi.global_position
	if na_agua() > 0.0 or distancia(p) < dados.alcance * 1.15:
		_seco = 0.0
		ultimo = p
	else:
		_seco += dt
	var alvo := limitar(ultimo)
	if davi.morto or t > dados.folego or _seco > 2.2 or (_seco > 0.6 and distancia(alvo) < 1.0):
		parar()
		mudar(DESISTE)
	elif _acerta() and _linha_livre(p):
		golpear("rosnado")
	elif distancia(alvo) > 0.8:
		ir(alvo, dados.ataque)
	else:
		parar()
		olhar_para(p, dt)
