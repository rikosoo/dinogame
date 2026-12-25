class_name Bando
extends Node
## Tres Deinonychus: um se mostra, dois dao a volta. Atacam um de cada vez, sempre pelas costas.
## Contra quem corre, ataca o que estiver mais perto. Quem e encarado desiste do bote; a luz da lanterna afasta mais e por mais tempo.

const FOGO := 9.0                # ninguem chega mais perto que isto de um sinalizador

signal comecou
signal acabou
signal perderam                  # se escondeu e eles foram embora

enum {CERCAR, AVISAR, INVESTIR, GOLPE, RECUAR}
const NOMES := ["cercando", "vai atacar", "INVESTINDO", "GOLPE", "recuando"]
const SOME := 4.5               # segundos escondido ate eles desistirem
const LADO := [0.0, 2.2, -2.2]

var membros: Array[Predador] = []
var davi: Davi
var ativo := false
var acabado := false
var repelidos := 0.0
var limite_z := -80.0            # a colina da torre
var limite_sul := -46.0          # o charco e do Espinossauro: eles nao entram
var escondido := 0.0             # ha quanto tempo o jogador esta agachado, parado e no escuro
var _t := 0.0
var _vez := 0.0
var _giro := 0.0
var _isca := Vector3.ZERO
var _isca_t := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 5
	Ruido.distracao.connect(_distrair)
	for r in membros:
		r.atingido.connect(_atingido.bind(r))

func _atingido(_tipo: String, r: Predador) -> void:
	if ativo and r.get_meta("fase") != GOLPE:
		repelidos += 1.5
		r.falar("garra2", 3)
		_recuar(r, davi.global_position, 17.0)

func _distrair(pos: Vector3, _alcance: float, som: String) -> void:
	if not ativo or som == "fogo":
		return
	if som == "rugido":                         # o rugido gravado basta para eles fugirem
		terminar()
	elif som in ["pedra", "agua"]:
		for r in membros:
			if r.distancia(pos) < 3.5 and r.get_meta("fase") in [CERCAR, AVISAR]:
				repelidos += 0.5
				_recuar(r, pos, 8.0)
		if som == "pedra" and pos.distance_to(davi.global_position) > 7:      # vao ver o que caiu
			repelidos += 0.5
			_isca = pos
			_isca_t = 5.0
	elif pos.distance_to(davi.global_position) < 45:
		_isca = pos
		_isca_t = 5.0

func iniciar() -> void:
	ativo = true
	repelidos = 0
	_t = 0
	_isca_t = 0
	_vez = 8.0
	escondido = 0.0
	_giro = davi.cam.yaw
	for i in membros.size():
		var r := membros[i]
		var a: float = _giro + LADO[i]
		var p := davi.global_position + Vector3(-sin(a), 0, -cos(a)) * (19.0 if i == 0 else 24.0)
		if not r.visible or r.distancia(davi.global_position) > 30:
			r.ativar(p, davi.global_position)
		r.ativo = true
		r.set_meta("fase", CERCAR)
		r.set_meta("t", 0.0)
		r.set_meta("olhado", 0.0)
	comecou.emit()
	if Missoes.matraca == "levou":                # o som de Helena deixa qualquer bando em duvida
		davi._tocar(Kit.som("matraca_madeira"), -2, 1.0)
		_vez = 11.0
	membros[1].falar("assobio", 13)              # um lado chama, o outro responde
	await get_tree().create_timer(1.3, false, true).timeout
	if ativo:
		membros[2].falar("assobio", 13)

func recolher() -> void:
	ativo = false
	for r in membros:
		r.recolher()

func terminar() -> void:
	ativo = false
	acabado = true
	acabou.emit()
	membros[0].falar("assobio", 9)
	for r in membros:
		r.ocupado = false
		r._golpe = -1.0
		var fora := ((r.global_position - davi.global_position) * Vector3(1, 0, 1)).normalized()
		r.ir(r.global_position + fora * 16 + Vector3(signf(fora.x) * 22, 0, 8), 6.5)
		_sumir(r)

func _sumir(r: Predador) -> void:
	await get_tree().create_timer(6.0, false, true).timeout
	if not ativo:
		r.recolher()

func _fase(r: Predador, f: int) -> void:
	r.set_meta("fase", f)
	r.ericar({CERCAR: 0.25, RECUAR: 0.0}.get(f, 1.0))      # as penas avisam antes do bote
	r.set_meta("t", 0.0)
	r.set_meta("olhado", 0.0)

## Correr nao intimida ninguem: so conta quem para ou anda.
func encarado(r: Predador, abertura := 0.90) -> bool:
	if davi.mov.correndo_de_fato():
		return false
	var c := davi.cam.global_transform
	return (-c.basis.z).dot((r.global_position + Vector3.UP - c.origin).normalized()) > abertura

func _physics_process(dt: float) -> void:
	if not ativo:
		return
	var p := davi.global_position
	if davi.morto:
		for r in membros:
			if r._golpe < 0:
				r.parar()
		return
	_t += dt
	if repelidos >= (3.0 if Missoes.matraca == "levou" else 6.0) or _t > 75 or p.z < limite_z or p.z > limite_sul:
		terminar()
		return
	_isca_t -= dt
	var some := davi.mov.agachado and davi.mov.velocidade() < 0.3 and not davi.iluminado() and membros.all(func(r: Predador) -> bool: return r.get_meta("fase") in [CERCAR, RECUAR])
	escondido = escondido + dt if some else 0.0
	if escondido > SOME:
		perderam.emit()
		terminar()
		return
	if membros.all(func(r: Predador) -> bool: return r.distancia(p) > 38):
		terminar()                              # voce ficou para tras
		return
	var fogo := davi.perto_do_fogo(FOGO - 2.0)
	if fogo:
		repelidos += dt * 0.25
	_giro = lerp_angle(_giro, davi.cam.yaw, 1.0 - exp(-0.7 * dt))      # quem gira rapido pega um deles de frente
	var raio := lerpf(14.0, 8.5, minf(1.0, _t / 25.0))
	if fogo:
		raio = 14.0
	var correndo := davi.mov.correndo_de_fato()
	_vez -= dt * (2.2 if correndo else 1.0)
	var livre := membros.all(func(r: Predador) -> bool: return r.get_meta("fase") in [CERCAR, RECUAR])
	if Nivel.paz() and _t > 14:                 # no passeio so cercam, olham e vao embora
		terminar()
		return
	if _vez < 0 and livre and not Nivel.paz() and not fogo and _isca_t < 0 and escondido < 0.8:
		_escolher(raio, correndo)
	for i in membros.size():
		_conduzir(membros[i], i, dt, p, raio)

func _escolher(raio: float, correndo: bool) -> void:
	var melhor: Predador = null
	var menor := 9.0
	var c := -davi.cam.global_basis.z
	for r in membros:
		if r.get_meta("fase") != CERCAR or r.distancia(davi.global_position) > raio + 9:
			continue
		var k := r.distancia(davi.global_position) - 100.0 if correndo else c.dot((r.global_position - davi.global_position).normalized())
		if k < menor:
			menor = k
			melhor = r
	if melhor and (menor < 0.75 or correndo):
		_fase(melhor, AVISAR)
		melhor.falar("rosnado", 9)              # o aviso vem do lado de onde ele vai sair
		_vez = _rng.randf_range(3.6, 5.6) * [1.0, 1.35, 1.0, 0.75][Nivel.atual]

func _conduzir(r: Predador, i: int, dt: float, p: Vector3, raio: float) -> void:
	var tf: float = r.get_meta("t") + dt
	r.set_meta("t", tf)
	var d := r.distancia(p)
	match r.get_meta("fase"):
		CERCAR:
			var a: float = _giro + LADO[i] + sin(_t * 0.5 + i * 2.0) * 0.35
			if _isca_t > 0:                 # a fita: vao cercar o gravador
				var q := _isca + Vector3(-sin(a), 0, -cos(a)) * 2.5
				if r.distancia(q) > 1.5:
					r.ir(q, 4.6)
				else:
					r.parar()
					r.olhar_para(_isca, dt)
				return
			var alvo := p + Vector3(-sin(a), 0, -cos(a)) * raio
			var falta := r.distancia(alvo)
			if falta > (1.2 if r.destino != Vector3.INF else 3.0):
				# da a volta: nunca cruza por cima do jogador
				var ang := atan2(-(r.global_position.x - p.x), -(r.global_position.z - p.z))
				var passo := clampf(wrapf(a - ang, -PI, PI), -0.7, 0.7)
				r.ir(p + Vector3(-sin(ang + passo), 0, -cos(ang + passo)) * raio, 6.6 if falta > 7 else 3.0)
			else:
				r.parar()
				r.olhar_para(p, dt)
		AVISAR:
			r.parar()
			r.olhar_para(p, dt)
			if tf > (0.45 if davi.mov.correndo_de_fato() else 0.8):
				_fase(r, INVESTIR)
		INVESTIR:
			r.ir(p, r.dados.ataque + (2.2 if davi.mov.correndo_de_fato() else 0.0))
			var visto := encarado(r)
			var luz := visto and davi.lanterna() and d < 17
			if davi.perto_do_fogo(FOGO - 2.0) and d < FOGO:
				repelidos += 1.0
				r.falar("garra2", 2)
				_recuar(r, p, 14.0)
				return
			var o: float = r.get_meta("olhado") + (dt if visto else -dt)
			r.set_meta("olhado", maxf(0.0, o))
			if d > 2.4 and o > (0.10 if luz else 0.35):
				repelidos += 1.5 if luz else 1.0
				r.falar("garra2" if luz else "rosnado", 2)
				_recuar(r, p, 17.0 if luz else 11.0)
			elif d < r.dados.alcance:
				r.golpear("garra1")
				_fase(r, GOLPE)
			elif tf > r.dados.folego:
				_recuar(r, p, 12.0)
		GOLPE:
			if r._conduzir_golpe(dt):
				_recuar(r, p, 15.0)
				_vez = maxf(_vez, 3.0)
		RECUAR:
			if r.destino == Vector3.INF or tf > 3.0:
				_fase(r, CERCAR)

func _recuar(r: Predador, p: Vector3, quanto: float) -> void:
	var fora := ((r.global_position - p) * Vector3(1, 0, 1)).normalized()
	r.ir(r.global_position + fora.rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6)) * quanto, 7.2)
	_fase(r, RECUAR)
