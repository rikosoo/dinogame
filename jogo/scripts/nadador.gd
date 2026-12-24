class_name Nadador
extends Espino
## O Espinossauro do pantano. Passa por cima dos baixios com a vela de fora, contorna as ilhas e ronda por perto.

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

func _ponto_fundo() -> Vector3:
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
