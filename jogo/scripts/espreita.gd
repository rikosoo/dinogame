class_name Espreita
extends Cacador
## Um Dilofossauro dentro de um predio: anda so pelos comodos, passa pelas portas e nao entra na luz do lampiao.

var area: Array[Rect2] = []                      # por onde ele cabe; portas sao retangulos finos
var rede := AStar2D.new()
var luz := Vector2.INF                           # onde esta o lampiao aceso
var raio := 5.5
var _chia := 0.0

func nos(pontos: Array, ligas: Array) -> void:
	for i in pontos.size():
		rede.add_point(i, pontos[i])
	for q: Array in ligas:
		rede.connect_points(q[0], q[1])

func iluminar(p: Vector2) -> void:
	luz = p
	longe_de = [] if p == Vector2.INF else [[p, raio]]

func _cabe(q: Vector2) -> bool:
	return area.any(func(r: Rect2) -> bool: return r.has_point(q))

func _dentro(q: Vector2) -> Vector2:
	var melhor := q
	var menor := INF
	for r in area:
		var c := q.clamp(r.position, r.end)
		if c.distance_squared_to(q) < menor:
			menor = c.distance_squared_to(q)
			melhor = c
	return melhor

func _na_luz(q: Vector2, folga := 0.0) -> bool:
	return luz != Vector2.INF and q.distance_to(luz) < raio - folga

func limitar(p: Vector3) -> Vector3:
	var s := super(p)
	var q := _dentro(Vector2(s.x, s.z))
	return global_position if _na_luz(q, 0.4) else Vector3(q.x, p.y, q.y)

## Cada passo: dentro dos comodos, e nunca para mais perto da luz.
func passar(p: Vector3, _corpo: float) -> Vector3:
	var q := _dentro(Vector2(p.x, p.z))
	var eu := Vector2(global_position.x, global_position.z)
	if _na_luz(q) and q.distance_to(luz) < eu.distance_to(luz):
		q = eu
	return Vector3(q.x, p.y, q.y)

func _reto(a: Vector2, b: Vector2) -> bool:
	for k in range(1, 12):
		if not _cabe(a.lerp(b, k / 12.0)):
			return false
	return true

func caminho(de: Vector3, ate: Vector3) -> Vector3:
	var a := Vector2(de.x, de.z)
	var b := Vector2(ate.x, ate.z)
	if _reto(a, b):
		return ate
	var i := -1
	var k := -1
	for n in rede.get_point_ids():
		var q := rede.get_point_position(n)
		if (i < 0 or q.distance_to(a) < rede.get_point_position(i).distance_to(a)) and _reto(a, q):
			i = n
		if (k < 0 or q.distance_to(b) < rede.get_point_position(k).distance_to(b)) and _reto(q, b):
			k = n
	if i < 0 or k < 0:
		return ate
	var t := rede.get_point_path(i, k)
	var vai := t[0]
	for q in t:                                  # corta caminho: o mais longe que se ve daqui
		if _reto(a, q):
			vai = q
	return Vector3(vai.x, ate.y, vai.y)

func _physics_process(dt: float) -> void:
	super(dt)
	_chia -= dt
	if ativo and _na_luz(Vector2(global_position.x, global_position.z), 0.5) and estado != DESISTE:
		if _chia < 0:
			_chia = 3.0
			falar("chiado", 2)
		_largar(Vector3(luz.x, 0, luz.y))
