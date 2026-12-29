class_name Pedras
extends Node
## No Passeio e no Explorador nunca falta pedra: enquanto ele tem menos de cinco, sempre aparece mais alguma por perto,
## no chao firme e fora da vista dele. Quem ja tem cinco so acha as que estao no mapa.

const BASTA := 5                # com isto na mao, nao nasce mais
const PERTO := 20.0             # raio em que se conta o que ja ha
const HA := 4                   # quantas livres por perto bastam

var cena: Regiao
var _t := 2.0
var _r := RandomNumberGenerator.new()

static func criar(c: Regiao) -> Pedras:
	var n := Pedras.new()
	n.cena = c
	n._r.randomize()
	c.add_child(n)
	return n

func _physics_process(dt: float) -> void:
	_t -= dt
	if _t > 0:
		return
	_t = 1.2
	var d := cena.davi
	if Nivel.fartura() < 2 or not d or not d.controle or d.morto or not d.is_on_floor() or not d.cam.current:
		return
	var livres := 0
	for n: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		var longe := n.global_position.distance_to(d.global_position)
		if n.has_meta("brota") and (n.pego or longe > 45.0):
			n.queue_free()
		elif not n.pego and n.tipo == "pedra" and longe < PERTO:
			livres += 1
	if Mochila.itens.pedra >= BASTA or livres >= HA:
		return
	var p := lugar(d)
	if p == Vector3.INF:
		return
	for k in mini(_r.randi_range(1, 3), HA - livres):      # duas ou tres juntas, como caem de um barranco
		var q := p if k == 0 else _chao(d, p + Vector3(0.45, 0, 0).rotated(Vector3.UP, _r.randf() * TAU))
		if q == Vector3.INF:
			continue
		var n := Pegavel.criar(cena, "pedra", q + Vector3.UP * 0.03, Vector3(0, _r.randf() * TAU, 0))
		n.solto = true
		n.set_meta("brota", true)

## Um ponto livre a poucos passos, que ele alcanca andando e nao esta vendo agora.
func lugar(d: Davi) -> Vector3:
	for n in 14:
		var a := _r.randf() * TAU
		var q := d.global_position + Vector3(sin(a), 0, cos(a)) * _r.randf_range(5.0, 13.0)
		q = _chao(d, q)
		if q != Vector3.INF and not d.cam.is_position_in_frustum(q + Vector3.UP * 0.1):
			return q
	return Vector3.INF

func _chao(d: Davi, q: Vector3) -> Vector3:
	var mundo := cena.get_world_3d().direct_space_state
	var alto := Vector3(q.x, d.global_position.y + 1.7, q.z)
	var olhos := d.global_position + Vector3.UP * 1.2
	if not mundo.intersect_ray(PhysicsRayQueryParameters3D.create(olhos, alto - Vector3.UP * 0.5, 1)).is_empty():
		return Vector3.INF                           # ha parede no meio
	var c := mundo.intersect_ray(PhysicsRayQueryParameters3D.create(alto, alto + Vector3.DOWN * 3.4, 1))
	if c.is_empty() or c.normal.y < 0.86:
		return Vector3.INF
	var p: Vector3 = c.position
	if cena.has_method("fundura") and cena.call("fundura", p.x, p.z) > 0.02:
		return Vector3.INF
	if "Agua" in str(cena.piso(p)[0]) or "Água" in str(cena.piso(p)[0]):
		return Vector3.INF
	var f := PhysicsShapeQueryParameters3D.new()
	f.shape = SphereShape3D.new()
	f.shape.radius = 0.3
	f.transform.origin = p + Vector3.UP * 0.42
	f.collision_mask = 1
	if not mundo.intersect_shape(f, 1).is_empty():
		return Vector3.INF
	for n: Ponto in get_tree().get_nodes_in_group("pontos"):      # o [E] de uma tarefa nunca disputa com uma pedra
		if n.is_visible_in_tree() and Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length() < n.alcance + 2.0:
			return Vector3.INF
	return p
