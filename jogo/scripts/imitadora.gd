class_name Imitadora
extends Vulto
## Cega, palida, criada no escuro. Nao ve luz nem movimento: so escuta, e repete a voz que aprendeu.
## Cada barulho aumenta o susto. Pouco: ela vem conferir. Muito: ela corre ate o lugar do som.

signal disse(texto: String)
signal pegou

enum {DORME, RONDA, INVESTIGA, CACA, FAREJA, MATA}
const NOMES := ["dorme", "ronda", "investiga", "CAÇA", "fareja", "mata"]
const FALA := "— Socorro. Tem alguém aí? Eu estou aqui embaixo."

var davi: Davi
var sala                        # a Sala ou o Complexo: rota, _solida, livre_centro e pontos_ronda
var ronda: Array[Vector3] = []  # vazio: a ronda da sala inteira
var profundo := false           # dorme ate alguem fazer barulho perto
var sentido := 1.0
var regra := "Ela não enxerga. Ela escuta."
var rapidez := 1.0
var estado := DORME
var susto := 0.0
var alvo := Vector3.ZERO        # de onde veio o ultimo som
var ensurdecida := 0.0          # segundos em que um som continuo cobre os outros
var surdez := 0.4               # quanto do alcance dos sons sobra enquanto isso
var t := 0.0
var _rota := PackedVector3Array()
var _fim := Vector3.ZERO
var _na_linha := false          # depois de uma quina, anda exatamente sobre o caminho
var _silencio := 0.0
var _voz_t := 5.0
var _ruido_t := 4.0
var _espera := 0.0
var _rng := RandomNumberGenerator.new()

func preparar(s: Regiao) -> void:
	sala = s
	davi = s.davi
	desviar = _contornar
	Ruido.ouvido.connect(ouvir)
	Ruido.distracao.connect(_distrair)
	atingido.connect(func(_q: String) -> void:
		susto = 1.0
		ouvir(davi.global_position, 60))

## Se a curva a levaria para dentro de um movel, segue reto para o proximo ponto do caminho.
func _contornar(p: Vector3, _r: float) -> Vector3:
	if _na_linha:
		return _reto()
	if not sala._solida(p):
		return p
	var reto := _reto()
	if not sala._solida(reto):
		return reto
	var c: Vector3 = sala.livre_centro(global_position)      # passou da quina: refaz o caminho a partir daqui
	_rota = sala.rota(c, _fim)
	destino = Vector3.INF
	_na_linha = true
	return c

## Sobre a linha, cada quina e pisada em cheio: cortar 40 cm antes a prendia no movel.
func _chegada(dt: float) -> float:
	return -1.0 if _na_linha else super(dt)

func _reto() -> Vector3:
	return global_position + ((destino - global_position) * Vector3(1, 0, 1)).normalized() * vel / Engine.physics_ticks_per_second * Engine.time_scale

func recolher(p: Vector3) -> void:
	_acao += 1
	ocupado = false
	estado = DORME
	susto = 0.0
	ensurdecida = 0.0
	_voz_t = 5.0
	t = 0.0
	_rota.clear()
	colocar(p, Vector3.ZERO)

func acordada() -> bool:
	return estado != DORME and estado != MATA

func ouvir(pos: Vector3, alcance: float) -> void:
	if estado == MATA or davi.morto:
		return
	var a := alcance * sentido * (surdez if ensurdecida > 0 else 1.0)
	var d := distancia(pos)
	if d > a:
		return
	susto = minf(1.0, susto + 0.16 + 0.6 * (1.0 - d / a))
	_seguir(pos, susto >= 0.62 or estado == CACA)

## Pedra, fita ou maquina. Um som que continua cobre os passos do jogador.
func _distrair(pos: Vector3, alcance: float, som: String) -> void:
	if estado == MATA or davi.morto or distancia(pos) > (10.0 if som == "fogo" else alcance):
		return
	if estado == DORME and profundo and distancia(pos) > 9.0:
		return
	if som not in ["pedra", "fogo"]:
		ensurdecida = 2.6
		surdez = 0.2 if som == "gerador" else 0.4
	_seguir(pos, estado == CACA or som == "gerador")

func _seguir(pos: Vector3, com_raiva: bool) -> void:
	alvo = pos
	_silencio = 0.0
	if com_raiva and estado != CACA:
		_espera = 0.5
		anim.play("Farejar", 0.2)
		falar("grito", 5)
	_mudar(CACA if com_raiva else INVESTIGA)
	_tracar(pos)

func _mudar(e: int) -> void:
	estado = e
	t = 0.0
	giro = 8.0 if e == CACA else 4.0

func _tracar(p: Vector3) -> void:
	_fim = p
	_na_linha = false
	_rota = sala.rota(global_position, p)
	destino = Vector3.INF

func cabeca() -> Vector3:
	return global_position + Vector3(-sin(rotation.y), 0, -cos(rotation.y)) * 1.15

func _physics_process(dt: float) -> void:
	t += dt
	_silencio += dt
	ensurdecida -= dt
	susto = maxf(0.0, susto - 0.10 * dt)
	_vozes(dt)
	if estado == MATA:
		_conduzir_morte(dt)
		return
	_espera -= dt
	if _espera > 0:
		rotation.y = rotate_toward(rotation.y, atan2(-(alvo.x - global_position.x), -(alvo.z - global_position.z)), dt * 5.0)
		return
	if _na_linha and destino != Vector3.INF and distancia(destino) <= vel * dt:
		global_position = Vector3(destino.x, global_position.y, destino.z)
		destino = Vector3.INF
	var chegou_la := destino == Vector3.INF and _rota.is_empty()
	match estado:
		DORME:
			if t > 14 and not profundo:
				_rondar()
		RONDA, INVESTIGA:
			if chegou_la:
				_farejar()
		CACA:
			if chegou_la and _silencio > 0.5:
				_farejar()
		FAREJA:
			if t > (5.0 if susto > 0.2 else 3.0):
				_rondar()
	if destino == Vector3.INF and not _rota.is_empty():
		var v: float = {RONDA: 1.25, INVESTIGA: 2.3, CACA: 5.0}.get(estado, 1.25) * rapidez
		ir(_rota[0], v)
		_rota.remove_at(0)
	if profundo:                                 # deitada no ninho, com a cabeca baixa
		get_child(0).position.y = move_toward(get_child(0).position.y, -0.62 if estado == DORME else 0.0, dt * 0.9)
		if estado == DORME:
			if anim.current_animation != "Farejar":
				anim.play("Farejar", 0.4)
			anim.speed_scale = 0.22
			return
	if estado == FAREJA:
		if anim.current_animation != "Farejar":
			anim.speed_scale = 1.0
			anim.play("Farejar", 0.4)
	else:
		super(dt)
	_tocar_nele()

func _farejar() -> void:
	_mudar(FAREJA)
	falar("respiro", 0)

func _rondar() -> void:
	_mudar(RONDA)
	var l: Array[Vector3] = ronda if ronda.size() else sala.pontos_ronda
	var p: Vector3 = l[_rng.randi() % l.size()]
	if _rng.randf() < 0.35:                    # ronda perto dele de vez em quando, para manter a pressao
		for q: Vector3 in l:
			if q.distance_to(davi.global_position) < p.distance_to(davi.global_position):
				p = q
	_tracar(p)

func _vozes(dt: float) -> void:
	if estado == CACA or estado == MATA:
		return
	if estado == DORME and profundo:            # so a respiracao de quem dorme
		_ruido_t -= dt
		if _ruido_t < 0:
			_ruido_t = 5.0
			falar("respiro", -8)
		return
	_voz_t -= dt
	_ruido_t -= dt
	if _voz_t < 0:
		_voz_t = _rng.randf_range(24, 40)
		_ruido_t = 8.0
		falar("voz_imitada", 3)
		disse.emit(FALA)
	elif _ruido_t < 0:
		_ruido_t = _rng.randf_range(4, 9)
		falar("estalo" if _rng.randf() < 0.65 else "respiro", -4)

## Nao precisa ouvir quem esta encostado nela.
func _tocar_nele() -> void:
	if estado == DORME or davi.morto or Nivel.paz():
		return
	var p := davi.global_position
	var perto := minf(distancia(p) - 0.1, Vector2(cabeca().x - p.x, cabeca().z - p.z).length())
	if perto < (0.75 if davi.mov.agachado else 0.95):
		_mudar(MATA)
		parar()
		_rota.clear()
		anim.speed_scale = 1.0
		anim.play("Atacar", 0.08)
		falar("grito", 8)
		pegou.emit()

func _conduzir_morte(dt: float) -> void:
	var p := davi.global_position
	rotation.y = lerp_angle(rotation.y, atan2(-(p.x - global_position.x), -(p.z - global_position.z)), 1.0 - exp(-12.0 * dt))
	if t > 0.3 and not davi.morto and davi.controle:
		davi.ferir(3, global_position, regra)
