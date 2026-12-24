class_name Nadador
extends Espino
## O Espinossauro do pantano. Passa por cima dos baixios com a vela de fora, contorna as ilhas e ronda por perto.

var sala := Rect2()                # preso em um tanque: focinho e cauda nao passam das paredes
var perto := Callable()          # () -> centro (Vector2) de onde ele ronda

func _ate(p: Vector3, minimo: float) -> Vector3:
	p.y = 0
	minimo = 0.45 if is_equal_approx(minimo, 2.0) else minimo          # nadando, ainda cruza o raso
	if fundura.call(p.x, p.z) > minimo:
		return p
	for i in 60:                                      # desce o barranco
		var g := Vector3(fundura.call(p.x + 1, p.z) - fundura.call(p.x - 1, p.z), 0, fundura.call(p.x, p.z + 1) - fundura.call(p.x, p.z - 1))
		if g.length() < 0.02:
			break
		p += g.normalized() * 0.25
		if fundura.call(p.x, p.z) > minimo:
			return p
	for r in range(1, 26):
		for k in 16:
			var q := p + Vector3(cos(k * TAU / 16), 0, sin(k * TAU / 16)) * r
			if fundura.call(q.x, q.z) > minimo:
				return q
	return p

## A voz de Lia: ele larga ate o ataque e vai ate ela, com a cabeca para fora. So quem se mexe na agua ainda o distrai.
func ouvir_voz(p: Vector3, dura: float) -> void:
	if not ativo:
		return
	_acao += 1
	_golpe = -1.0
	ocupado = false
	parar()
	_erguer(false)
	atencao = 0.45
	distraido = dura
	ultimo = p
	mudar(CURIOSO)

func esquecer() -> void:
	distraido = 0.0
	atencao = 0.0
	ultimo = Vector3.INF

func perceber(dt: float) -> void:
	if distraido > 0 and na_agua() <= 0.0:
		distraido = maxf(0.0, distraido - dt)
		return
	super(dt)

func _nas_paredes() -> void:
	var f := frente()
	for s: float in [5.2, -4.6]:
		var q := Vector2(global_position.x + f.x * s, global_position.z + f.z * s)
		var c := q.clamp(sala.position, sala.end)
		global_position += Vector3(c.x - q.x, 0, c.y - q.y)

func _ponto_fundo() -> Vector3:
	if sala.size.x > 0:
		var d := sala.grow(-7.0)
		return Vector3(randf_range(d.position.x, d.end.x), 0, randf_range(d.position.y, d.end.y))
	var c: Vector2 = perto.call()
	for i in 30:
		var q := c + Vector2.from_angle(randf() * TAU) * randf_range(13.0, 30.0)
		var p := Vector3(q.x, 0, q.y)
		if fundura.call(p.x, p.z) > 2.3 and distancia(p) > 5:
			return p
	return _ate(Vector3(c.x, 0, c.y), 2.3)

func _physics_process(dt: float) -> void:
	centro_lago = Vector2(global_position.x, global_position.z)
	super(dt)
	if not ativo or sala.size.x <= 0:
		return
	_nas_paredes()
	if estado == CURIOSO and distraido > 0 and destino == Vector3.INF and t > 1.5 and nadando:
		_erguer(true)                                 # chegou perto da voz: ergue-se e escuta
	elif estado in [ROTINA, CURIOSO] and distraido <= 0 and not nadando:
		_erguer(false)
