class_name Caminhos
extends RefCounted
## Por onde a Imitadora anda em um lugar fechado: uma grade de 25 cm, com as quinas cortadas.

const CELA := 0.25

var grade := AStarGrid2D.new()

func solida(p: Vector3) -> bool:
	var c := Vector2i(roundi(p.x / CELA), roundi(p.z / CELA))
	return not grade.is_in_boundsv(c) or grade.is_point_solid(c)

func _celula(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x / CELA), roundi(p.z / CELA))
	var melhor := Vector2i.ZERO
	var menor := INF
	for r in range(0, 14):
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				if maxi(absi(x), absi(z)) != r:
					continue
				var q := c + Vector2i(x, z)
				if grade.is_in_boundsv(q) and not grade.is_point_solid(q):
					var d := Vector2(q.x * CELA - p.x, q.y * CELA - p.z).length()
					if d < menor:
						menor = d
						melhor = q
		if menor < r * CELA:
			break
	return melhor

func livre(p: Vector3) -> Vector3:
	return p if not solida(p) else livre_centro(p)

func livre_centro(p: Vector3) -> Vector3:
	var c := _celula(p)
	return Vector3(c.x * CELA, p.y, c.y * CELA)

## Caminho livre de moveis, com as quinas cortadas.
func rota(de: Vector3, ate: Vector3) -> PackedVector3Array:
	var crua := grade.get_id_path(_celula(de), _celula(ate))
	var saida_ := PackedVector3Array()
	var i := 0
	while i < crua.size() - 1:
		var j := crua.size() - 1
		while j > i + 1 and not _reta(crua[i], crua[j]):
			j -= 1
		saida_.append(Vector3(crua[j].x * CELA, 0, crua[j].y * CELA))
		i = j
	return saida_

func _reta(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(1, int(Vector2(b - a).length() * 6))
	for i in n + 1:
		var p := Vector2(a).lerp(Vector2(b), float(i) / n)
		var lado := Vector2(b - a).normalized().orthogonal() * 0.2
		for q in [p + lado, p - lado]:
			if grade.is_point_solid(Vector2i(q.round())):
				return false
	return true
