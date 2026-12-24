class_name Couraca
extends Vulto
## O Anquilossauro preso. Enxerga mal, mas sente batida e correria. Contra quem o incomoda ele vira as costas,
## recua, ergue a cauda e golpeia para tras. Quem espera ali leva; quem sai de lado faz a clava bater na parede.

signal ergueu                    # a cauda subiu: hora de sair
signal bateu(p: Vector3)         # onde a clava passou

enum {CALMO, VEM, VIRA, AVISO, GOLPE, PAUSA, SOLTO}
const NOMES := ["calmo", "vem", "vira", "AVISO", "GOLPE", "pausa", "solto"]
const CAUDA := 5.1               # do centro do corpo ate a clava, ja na escala
const FOCINHO := 3.1
const PERTO := 4.9               # a esta distancia de quem esta atras ele para de recuar
const LADO := 0.90               # cosseno do meio angulo que a cauda varre
const NA_HORA := 0.38            # quando a clava cruza o eixo do corpo
const AVISA := 2.7

var davi: Davi
var sala := Rect2()              # nem focinho nem cauda passam daqui
var estado := CALMO
var t := 0.0
var raiva := 0.0
var regra := ""
var _acertou := false
var _sem_andar := 0.0
var _pe := 0.0
var _pasto := 2.0

func preparar(jogador: Davi) -> void:
	davi = jogador
	corpo = 1.4
	Ruido.ouvido.connect(_escutar)
	Ruido.distracao.connect(_distrair)
	atingido.connect(func(_q: String) -> void: irritar(1.0))

func mudar(e: int) -> void:
	estado = e
	t = 0.0

func _livre() -> void:
	_acao += 1
	ocupado = false

func repor(p: Vector3, olhar: Vector3) -> void:
	_livre()
	raiva = 0.0
	_pasto = 1.5
	mudar(CALMO)
	colocar(p, olhar)

func alcanca(p: Vector3) -> bool:
	return sala.has_point(Vector2(p.x, p.z))

func bravo() -> bool:
	return estado in [VEM, VIRA, AVISO, GOLPE]

func irritar(k: float) -> void:
	if estado in [CALMO, PAUSA] and not davi.morto and alcanca(davi.global_position):
		raiva = minf(1.0, raiva + k)

## Passo calmo nao o incomoda; correria e queda, sim.
func _escutar(pos: Vector3, alcance: float) -> void:
	if alcance >= 7.0 and distancia(pos) < alcance * 1.3:
		irritar(0.26 * Nivel.sente())

func _distrair(pos: Vector3, alcance: float, som: String) -> void:
	if estado not in [CALMO, PAUSA] or distancia(pos) > alcance or not alcanca(pos):
		return
	_livre()
	mudar(CALMO)
	_pasto = 7.0
	if som == "fogo":
		ir(_dentro(global_position + ((global_position - pos) * Vector3(1, 0, 1)).normalized() * 7.0), 2.2)
	else:
		ir(_dentro(pos), 1.3)

func _dentro(p: Vector3) -> Vector3:
	var r := sala.grow(-CAUDA - 0.2)
	return Vector3(clampf(p.x, r.position.x, r.end.x), 0, clampf(p.z, r.position.y, r.end.y))

func _virar(rumo: Vector3, dt: float, g: float) -> void:
	rotation.y = rotate_toward(rotation.y, atan2(-rumo.x, -rumo.z), dt * g)

## Recua sem se virar: as patas andam ao contrario.
func _recuar(v: float, dt: float) -> void:
	if anim.current_animation != "Andar":
		anim.play("Andar", 0.3)
	anim.speed_scale = -v / (_d.andar * scale.x)
	global_position -= frente() * v * dt
	_pe -= dt * v
	if _pe < 0:
		_pe = 0.75
		_pisar()

func _nas_paredes(cauda: float) -> void:
	var f := frente()
	for s: float in [FOCINHO, -cauda]:
		var q := Vector2(global_position.x + f.x * s, global_position.z + f.z * s)
		var c := q.clamp(sala.position, sala.end)
		global_position += Vector3(c.x - q.x, 0, c.y - q.y)

func _physics_process(dt: float) -> void:
	t += dt
	var p := davi.global_position
	if estado == SOLTO:
		super(dt)
		return
	if estado != GOLPE and bravo() and (davi.morto or not alcanca(p)):
		_acalmar(1.0)
	match estado:
		CALMO, PAUSA:
			_quieto(dt, p)
		VEM:
			ocupado = false
			ir(p, 2.5)
			if distancia(p) < 8.0 or t > 14.0:
				parar()
				_sem_andar = 0.0
				ocupado = true
				mudar(VIRA)
		VIRA:
			_de_costas(dt, p)
		AVISO:
			if t < _aviso() * 0.30:                    # depois disto ja escolheu onde vai bater
				_virar(global_position - p, dt, 0.55)
			if t >= _aviso():
				_acertou = false
				anim.speed_scale = 1.0
				anim.play("Golpe", 0.06)
				mudar(GOLPE)
		GOLPE:
			_golpear(dt, p)
	super(dt)
	_nas_paredes(CAUDA - (0.7 if estado == GOLPE else 0.0))

func _aviso() -> float:
	return AVISA / Nivel.rapidez()

func _acalmar(s: float) -> void:
	_livre()
	parar()
	raiva = 0.0
	_pasto = s
	mudar(PAUSA)

func _quieto(dt: float, p: Vector3) -> void:
	if distancia(p) < 3.6 and not davi.mov.agachado:       # colado nele
		irritar(0.35 * dt)
	if raiva >= 1.0 and (estado == CALMO or t > 2.5):
		_livre()
		falar("ronco", 4)
		mudar(VEM)
		return
	raiva = maxf(0.0, raiva - 0.05 * dt)
	if estado == PAUSA and t > 4.0:
		mudar(CALMO)
	_pasto -= dt
	if _pasto > 0 or ocupado or destino != Vector3.INF:
		return
	_pasto = randf_range(3, 6)
	if randf() < 0.45:
		agir("Baixar", "bufo" if randf() < 0.4 else "", -6)
	else:
		var r := sala.grow(-CAUDA - 0.5)
		ir(Vector3(randf_range(r.position.x, r.end.x), 0, randf_range(r.position.y, r.end.y)), 0.9)

func _de_costas(dt: float, p: Vector3) -> void:
	var fora := ((global_position - p) * Vector3(1, 0, 1)).normalized()
	_virar(fora, dt, 1.0)
	var reto := frente().dot(fora)
	var d := distancia(p)
	if d > 15.0:                                       # foi embora
		_acalmar(1.0)
		return
	if reto > 0.75 and d > PERTO:
		var antes := global_position
		_recuar(1.7, dt)
		_nas_paredes(CAUDA)
		_sem_andar = _sem_andar + dt if antes.distance_to(global_position) < 0.4 * dt else 0.0
	else:
		if anim.current_animation != "Andar":
			anim.play("Andar", 0.3)
		anim.speed_scale = 0.8 if reto < 0.95 else 0.0
	if reto > 0.95 and (d <= PERTO + 0.1 or _sem_andar > 0.6 and d < 8.0):
		anim.speed_scale = 1.0
		anim.play("Rugir", 0.25)                       # a cauda sobe e balanca
		falar("ronco", 8)
		ergueu.emit()
		mudar(AVISO)
	elif t > 12.0:
		_acalmar(1.0)

func _golpear(dt: float, p: Vector3) -> void:
	if t < NA_HORA:
		global_position -= frente() * 1.7 * dt
	elif not _acertou:
		_acertou = true
		var ate := (p - global_position) * Vector3(1, 0, 1)
		if alcanca(p) and ate.length() < CAUDA + 0.6 and -frente().dot(ate.normalized()) > LADO:
			davi.ferir(Nivel.dano(1), global_position, regra)
		bateu.emit(global_position - frente() * CAUDA)
	elif t > 0.6:
		global_position += frente() * 0.8 * dt
	if t >= anim.get_animation("Golpe").length:
		_acalmar(2.5)
		raiva = 0.0

## Da um golpe sozinho, onde estiver (a batida atras da parede).
func golpe_solto() -> void:
	parar()
	ocupado = true
	_acertou = false
	anim.speed_scale = 1.0
	anim.play("Golpe", 0.06)
	mudar(GOLPE)

func soltar_para(p: Vector3, v: float) -> void:
	_livre()
	mudar(SOLTO)
	ir(p, v)
