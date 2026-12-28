class_name Pasto
extends Node3D
## Uma manada pequena que so pasta: da vida a uma regiao sem virar tarefa. Afasta-se de quem chega perto
## demais e corre quando um carnivoro aparece.

var campo: Node3D
var centro := Vector2.ZERO
var raio := 6.0
var grupo: Array[Vulto] = []
var _espera: Array[float] = []
var _medo := 0.0
var _rng := RandomNumberGenerator.new()

## especies: um nome por animal; escalas: um tamanho por animal.
static func criar(c: Node3D, especies: Array, escalas: Array, onde: Vector2, r: float) -> Pasto:
	var m := Pasto.new()
	m.campo = c
	m.centro = onde
	m.raio = r
	m._rng.seed = int(onde.x * 7 + onde.y * 13)
	c.add_child(m)
	for i in especies.size():
		var q := onde + Vector2.from_angle(TAU * i / especies.size() + 0.6) * r * 0.75
		var v: Vulto = c._novo(especies[i], Vector3(q.x, 0, q.y), escalas[i])
		v.desviar = c.desviar
		v.corpo = 0.8 * v.scale.x
		v.colocar(c.desviar(v.global_position, 1.2), Vector3(onde.x, 0, onde.y) + Vector3(m._rng.randf_range(-9, 9), 0, m._rng.randf_range(-9, 9)))
		m.grupo.append(v)
		m._espera.append(m._rng.randf_range(0.5, 5.0))
	Ruido.distracao.connect(m._ouvir)
	return m

func _ouvir(pos: Vector3, alcance: float, som: String) -> void:
	if som in Fauna.CARNIVOROS and Vector2(pos.x, pos.z).distance_to(centro) < alcance * 1.4:
		_fugir(pos)

func _fugir(de: Vector3) -> void:
	if _medo > 0:
		return
	_medo = 11.0
	grupo[0].falar(_grito(grupo[0]), 5)
	for v in grupo:
		var fora := ((v.global_position - de) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, _rng.randf_range(-0.3, 0.3))
		v.ocupado = false
		v._acao += 1
		v.ir(campo.desviar(v.global_position + fora * 26.0, 1.2), v._d.correr * 0.85)

func _grito(v: Vulto) -> String:
	return "leael_pio" if v.especie == "leaellynasaura" else "alarme" if v.especie == "parasaurolophus" else "bramido"

func _physics_process(dt: float) -> void:
	var p: Vector3 = campo.davi.global_position
	_medo -= dt
	if _medo <= 0:
		for c: Predador in campo.predadores:
			if c.ativo and Vector2(c.global_position.x, c.global_position.z).distance_to(centro) < raio + 13.0:
				_fugir(c.global_position)
				return
	if _medo > 0:
		return
	for i in grupo.size():
		var v := grupo[i]
		_espera[i] -= dt
		var d := v.distancia(p)
		if d < 2.6 * maxf(1.0, v.scale.x) and v.destino == Vector3.INF:        # da licenca, sem susto
			var fora := ((v.global_position - p) * Vector3(1, 0, 1)).normalized()
			v.ocupado = false
			v._acao += 1
			v.ir(campo.desviar(v.global_position + fora * 3.5, 1.0), v._d.andar * 1.3)
			_espera[i] = 3.0
			continue
		if v.ocupado or v.destino != Vector3.INF or _espera[i] > 0:
			continue
		_espera[i] = _rng.randf_range(2.5, 7.0)
		if _rng.randf() < 0.62:
			v.agir("Baixar", "mastiga", -8)
		else:
			var q := centro + Vector2.from_angle(_rng.randf() * TAU) * raio * sqrt(_rng.randf())
			v.ir(campo.desviar(Vector3(q.x, 0, q.y), 1.2), v._d.andar)
