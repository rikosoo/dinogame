class_name Cabecas
extends Node3D
## Um grupo de Pachycephalosaurus. Os machos disputam a cabecadas; quem chega perto demais leva um aviso
## e, se insiste, uma investida reta. Contra um tronco, quem fica tonto e ele.

signal bateu(tronco: int)          # a testa encontrou uma destas arvores

enum {CALMO, MEDE, CHOQUE, AVISO, PREPARO, CARGA, TONTO, FOGE}
const CASA := Vector2(-15, 61)
const LONGE := 78.0
const VISTA := 7.5
const REGRA := "O Paquicefalossauro abaixa a cabeça antes de investir.\nEle só corre em linha reta: saia de lado."
const LUGAR := [Vector2(-3.5, 0.5), Vector2(3.5, -0.5), Vector2(-1.5, -4.6), Vector2(1.6, -5.2)]

var campo: Node3D
var grupo: Array[Vulto] = []         # dois machos, uma femea e um jovem
var estado := CALMO
var raiva := 0.0
var t := 0.0
var batidas := 0                     # nesta disputa
var disputas := 0
var bravo: Vulto                     # quem encara o jogador
var acordado := false
var troncos: Array[Vector2] = []
var provocado := false               # levou uma pedrada: agora vem, de onde estiver
var _tronco := -1                    # a arvore no caminho desta investida
var _falta := 14.0                   # segundos ate a proxima disputa
var _pasto := 2.0
var _tregua := 0.0
var _preso := 0.0
var _onde := Vector3.ZERO
var _mira := Vector3.ZERO

static func limpo(p: Vector2) -> bool:
	return p.distance_to(CASA) < 9.5 or Sacos.limpo(p)

func montar(c: Node3D) -> void:
	campo = c
	for e: float in [1.0, 0.95, 0.84, 0.55]:
		var v: Vulto = campo._novo("pachycephalosaurus", Vector3(CASA.x, 0, CASA.y), e)
		v.desviar = campo.desviar
		v.corpo = 0.55 * e
		v.giro = 3.0
		grupo.append(v)
	for k in 4:                          # mexer com a femea ou com o jovem irrita o macho mais perto
		grupo[k].atingido.connect(func(q: String) -> void:
			var v := grupo[k] if k < 2 else _mais_perto(grupo[k].global_position)
			if q == "pedra":
				_provocar(v)
			else:
				_irritar(v, 1.0))
	Ruido.ouvido.connect(func(p: Vector3, alcance: float) -> void:
		if alcance > 13 and acordado and _perto(p) < 12:
			_irritar(_mais_perto(p), 0.2))
	Ruido.distracao.connect(_barulho)
	repor()
	_dormir()

func _p(q: Vector2) -> Vector3:
	return Vector3(CASA.x + q.x, 0, CASA.y + q.y)

func repor() -> void:
	raiva = 0.0
	provocado = false
	_tregua = 0.0
	_falta = 14.0
	bravo = null
	_mudar(CALMO)
	for k in grupo.size():
		_soltar(grupo[k])
		grupo[k].solido(acordado)
		grupo[k].colocar(_p(LUGAR[k]), _p(LUGAR[k] + Vector2.from_angle(k * 2.1) * 5))

func _dormir() -> void:
	acordado = false
	for v in grupo:
		_soltar(v)
		v.visible = false
		v.solido(false)
		v.process_mode = Node.PROCESS_MODE_DISABLED

func _acordar() -> void:
	acordado = true
	for v in grupo:
		v.process_mode = Node.PROCESS_MODE_INHERIT
		v.visible = true
	repor()

func atacando() -> bool:
	return estado in [PREPARO, CARGA]

func _mudar(e: int) -> void:
	estado = e
	t = 0.0

func _soltar(v: Vulto) -> void:
	v._acao += 1
	v.ocupado = false
	v.passo = ""
	v.parar()

## Corre de cabeca baixa. Quem estava parado comeca do zero, senao parece preso num tronco e sai de lado.
func _correr(v: Vulto, p: Vector3, veloz: float) -> void:
	v._marco = Vector3.INF
	v._t_marco = 0.0
	v._contorna = 0.0
	v._preso = 0
	v.passo = "Investir"
	v.ir(p, veloz)

func _perto(p: Vector3) -> float:
	return minf(grupo[0].distancia(p), grupo[1].distancia(p))

func _mais_perto(p: Vector3) -> Vulto:
	return grupo[0] if grupo[0].distancia(p) < grupo[1].distancia(p) else grupo[1]

func _irritar(v: Vulto, k: float) -> void:
	if _tregua > 0 or estado in [PREPARO, CARGA, TONTO, FOGE]:
		return
	raiva = minf(1.0, raiva + k)
	if raiva > 0.3 and estado != AVISO:
		_encarar(v)

func _provocar(v: Vulto) -> void:
	if estado in [PREPARO, CARGA, TONTO, FOGE]:
		return
	provocado = true
	raiva = 1.0
	_tregua = 0.0
	if estado != AVISO:
		_encarar(v)

func _encarar(v: Vulto) -> void:
	for k in 2:
		_soltar(grupo[k])
		grupo[k].solido(true)
	bravo = v
	_mudar(AVISO)
	bravo.agir("Alerta", "balido", 5)
	campo._dizer("cupula", "Ele abaixou a cabeça: é um aviso. Dê espaço. Se vier, saia de lado.")

## Fogo e voz de carnivoro espantam; a propria voz, no gravador, soa como a de um rival.
func _barulho(pos: Vector3, alcance: float, som: String) -> void:
	if not acordado:
		return
	var d := _perto(pos)
	if som == "balido" and d < 60 and estado == CALMO:
		_falta = 0.0
	elif som == "fogo" and d < 18 or som in Fauna.CARNIVOROS and d < alcance * 1.5:
		_fugir(pos)

func _fugir(de: Vector3) -> void:
	if estado == FOGE:
		return
	raiva = 0.0
	provocado = false
	_tregua = 10.0
	_mudar(FOGE)
	var fora := ((_p(Vector2.ZERO) - de) * Vector3(1, 0, 1)).normalized()
	if fora.x > 0.3:                                # nunca para cima da trilha
		fora = Vector3(-0.4, 0, signf(fora.z) if fora.z != 0 else 1.0).normalized()
	grupo[0].falar("alarme", 4)
	for k in 4:
		_soltar(grupo[k])
		grupo[k].solido(false)
		grupo[k].ir(_p(LUGAR[k]) + fora * 20.0, 5.0)

func _virar(v: Vulto, p: Vector3, dt: float, g: float) -> void:
	v.rotation.y = rotate_toward(v.rotation.y, atan2(v.global_position.x - p.x, v.global_position.z - p.z), dt * g)

func vigiar(dt: float, p: Vector3) -> void:
	var longe := CASA.distance_to(Vector2(p.x, p.z))
	if not acordado:
		if longe < LONGE:
			_acordar()
		return
	if longe > LONGE + 14:
		_dormir()
		return
	t += dt
	_tregua -= dt
	_sentir(dt, p)
	_perigo()
	match estado:
		CALMO:
			_falta -= dt
			if _falta < 0 and longe < 55:
				_medir()
			else:
				_pastar(dt)
		MEDE: _medindo(dt)
		CHOQUE: _batendo()
		AVISO: _avisar(dt, p)
		PREPARO:
			if t < 0.45:
				_mira = p
			_virar(bravo, _mira, dt, 2.6)
			if t > 0.9:
				_soltar(bravo)
				bravo.solido(false)
				bravo.giro = 0.4
				_tronco = _no_caminho()
				var fim := _mira + ((_mira - bravo.global_position) * Vector3(1, 0, 1)).normalized() * 5.0
				if _tronco >= 0:                        # ha uma arvore atras de quem ele mira: e nela que vai dar
					bravo.giro = 1.2
					fim = Vector3(troncos[_tronco].x, 0, troncos[_tronco].y)
				_correr(bravo, fim, 6.6)
				_preso = 0.0
				_onde = bravo.global_position
				_mudar(CARGA)
		CARGA: _investir(dt, p)
		TONTO:
			if t > 3.6:
				_voltar()
		FOGE:
			if t > 14.0:
				_voltar()

## A arvore logo atras de onde o jogador estava, quase na mesma linha.
func _no_caminho() -> int:
	var de := Vector2(bravo.global_position.x, bravo.global_position.z)
	var ate := Vector2(_mira.x, _mira.z) - de
	var melhor := -1
	for k in troncos.size():
		var v := troncos[k] - de
		if v.length() > ate.length() - 0.8 and v.length() < ate.length() + 7.0 and absf(ate.angle_to(v)) < 0.30 and (melhor < 0 or v.length() < (troncos[melhor] - de).length()):
			melhor = k
	return melhor

func _voltar() -> void:
	raiva = 0.0
	provocado = false
	_tregua = 5.0
	_falta = randf_range(16, 30)
	_mudar(CALMO)
	for k in 4:
		_soltar(grupo[k])
		grupo[k].giro = 3.0
		grupo[k].solido(true)
		grupo[k].ir(_p(LUGAR[k]), 1.4)

func _sentir(dt: float, p: Vector3) -> void:
	var davi: Davi = campo.davi
	if estado in [PREPARO, CARGA, TONTO, FOGE] or davi.morto:
		return
	var v := _mais_perto(p)
	var d := v.distancia(p)
	var ve := (VISTA * 0.6 if davi.mov.agachado else VISTA) * (0.7 if estado in [MEDE, CHOQUE] else 1.0)      # brigando, reparam menos
	if d < ve and _tregua <= 0:
		_irritar(v, dt * lerpf(0.65, 0.2, clampf((d - 2.0) / (ve - 2.0), 0, 1)))
	else:
		raiva = maxf(0.0, raiva - dt * 0.2)

## Um carnivoro por perto acaba com a festa.
func _perigo() -> void:
	if estado == FOGE:
		return
	for r: Predador in campo.predadores:
		if r.ativo and r.visible and r.especie not in ["quetzalcoatlus", "spinosaurus"] and _perto(r.global_position) < 16:
			_fugir(r.global_position)
			return

func _avisar(dt: float, p: Vector3) -> void:
	_virar(bravo, p, dt, 2.2)
	if raiva < 0.06:
		_voltar()
	elif provocado and t > 1.2 or raiva >= 1.0 and t > 1.5 and not Nivel.paz() and _tregua <= 0:
		_soltar(bravo)
		bravo.agir("Baixar", "bufo", 6)
		bravo.anim.speed_scale = 1.8
		_mudar(PREPARO)

func _investir(dt: float, p: Vector3) -> void:
	var davi: Davi = campo.davi
	var para := ((p - bravo.global_position) * Vector3(1, 0, 1)).normalized()
	if bravo.distancia(p) < 1.9 and bravo.frente().dot(para) > 0.7 and not davi.morto:
		_soltar(bravo)
		bravo.agir("Golpe", "cabecada", 4)
		if davi.ferimentos < Davi.VIDAS - 1:                    # derruba e machuca, mas nao mata
			davi.ferir(Nivel.dano(1), bravo.global_position, REGRA)
		davi.cam.tremor = maxf(davi.cam.tremor, 0.9)
		_fim_da_carga()
		return
	for k in troncos.size():
		var o := Vector3(troncos[k].x, 0, troncos[k].y)
		if bravo.distancia(o) < Sacos.BATE and bravo.frente().dot(((o - bravo.global_position) * Vector3(1, 0, 1)).normalized()) > 0.6:
			_no_tronco()
			davi.cam.tremor = maxf(davi.cam.tremor, 0.7 * clampf(1.0 - bravo.distancia(p) / 30.0, 0.0, 1.0))
			bateu.emit(k)
			return
	_preso += dt
	if _preso > 0.3:
		if bravo.distancia(_onde) < 0.8:                        # achou um tronco
			_no_tronco()
			return
		_preso = 0.0
		_onde = bravo.global_position
	if bravo.destino == Vector3.INF or t > (4.5 if provocado else 3.0):
		_fim_da_carga()

## De testa no tronco: o estalo, e ele fica tonto.
func _no_tronco() -> void:
	_soltar(bravo)
	bravo.falar("cabecada", 6)
	bravo.agir("Baixar")
	bravo.anim.speed_scale = 0.45
	campo._dizer("tonto", "Ele bateu no tronco e ficou tonto.")
	bravo.solido(true)
	raiva = 0.0
	provocado = false
	_mudar(TONTO)

func _fim_da_carga() -> void:
	provocado = false
	bravo.passo = ""
	bravo.solido(true)
	raiva = 0.0
	_tregua = 6.0
	_mudar(TONTO)

# ---------- a disputa ----------

func _medir() -> void:
	batidas = 0
	disputas += 1
	_mudar(MEDE)
	for k in 2:
		_soltar(grupo[k])
		grupo[k].ir(_p(LUGAR[k] * 1.15), 1.3)

func _medindo(dt: float) -> void:
	if t > 7.0:
		for k in 2:
			_soltar(grupo[k])
			grupo[k].solido(false)                               # entre eles nao ha parede
			grupo[k].giro = 6.0
			_correr(grupo[k], grupo[1 - k].global_position, 4.4)
		_mudar(CHOQUE)
		return
	for k in 2:
		if grupo[k].destino != Vector3.INF:
			continue
		_virar(grupo[k], grupo[1 - k].global_position, dt, 2.0)
		if not grupo[k].ocupado and t > 2.5 + k * 1.2 and t < 5.5:
			grupo[k].agir("Alerta", "balido", 3)

func _batendo() -> void:
	var a := grupo[0]
	var b := grupo[1]
	if a.distancia(b.global_position) > 3.3 and t < 3.0:
		return
	batidas += 1
	var meio := (a.global_position + b.global_position) / 2.0
	for v: Vulto in [a, b]:
		_soltar(v)
		v.solido(true)
		v.agir("Golpe")
	a.falar("cabecada", 9)
	var perto: float = campo.davi.global_position.distance_to(meio)
	if perto < 30:
		campo.davi.cam.tremor = maxf(campo.davi.cam.tremor, 0.45 * (1.0 - perto / 30.0))
	if batidas >= 3:
		_voltar()
		for v: Vulto in [a, b]:                                  # termina o golpe antes de ir
			v.agir("Golpe")
	else:
		_mudar(MEDE)
		t = 2.4
		for k in 2:
			var v := grupo[k]
			var volta := _p(LUGAR[k] * 1.15)
			get_tree().create_timer(0.7, false, true).timeout.connect(func() -> void:
				if is_instance_valid(v) and estado == MEDE:
					_soltar(v)
					v.ir(volta, 1.8))

func _pastar(dt: float) -> void:
	_pasto -= dt
	if _pasto > 0:
		return
	_pasto = randf_range(1.5, 4.0)
	var k := randi() % 4
	var v := grupo[k]
	if v.ocupado or v.destino != Vector3.INF:
		return
	if randf() < 0.65:
		v.agir("Baixar", "mastiga" if randf() < 0.5 else "", -8)
	else:
		v.ir(_p(LUGAR[k] + Vector2(randf_range(-1.6, 1.6), randf_range(-1.4, 1.4))), 0.6)
