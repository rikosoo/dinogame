class_name Bonde
extends Node3D
## O bondinho da Genesis: uma cabine pendurada num cabo, com uma estacao em cada lugar aberto.
## Leva a qualquer ponto que ele ja visitou. A frente da estacao e o +z local; o cabo sai pelos fundos.

signal pediu

## cena: [onde fica, giro]
const ONDE := {0: [Vector2(-74, 83), PI], 5: [Vector2(15.5, -147), PI], 7: [Vector2(-7, 119), PI], 8: [Vector2(-5, 77), PI], 9: [Vector2(-5, 40), PI], 12: [Vector2(6, 73), PI], 15: [Vector2(5.5, 41), PI], 16: [Vector2(-7.5, 52), PI], 17: [Vector2(6, 60), PI]}
const PISO := 0.46                # a altura do estrado sobre o chao do meio
const SOBE := 0.30                # quanto o cabo sobe por metro
const PERCURSO := 15.0

var ponto: Ponto
var caixa := Node3D.new()
var andando := false
var _porta: Node3D
var _motor: AudioStreamPlayer3D
var _luz: OmniLight3D
var _campo: Node3D
static var _avisou := false       # uma vez por vez que o jogo abre

## Onde ele aparece ao chegar: em frente ao estrado.
static func porta(c: int) -> Vector2:
	return ONDE[c][0] + Vector2(0, 4.6).rotated(-ONDE[c][1])

## Na floresta, o mato e as arvores abrem espaco para a estacao e para o cabo.
static func limpo(q: Vector2) -> bool:
	var o: Vector2 = ONDE[0][0]
	return q.distance_to(o) < 4.6 or q.distance_to(Geometry2D.get_closest_point_to_segment(q, o, o + Vector2(0, 21))) < 3.0

static func criar(c: Node3D, l: Lugares, cena: int) -> Bonde:
	var b := Bonde.new()
	var q: Vector2 = ONDE[cena][0]
	b.position = Vector3(q.x, c.altura(q.x, q.y), q.y)
	b.rotation.y = ONDE[cena][1]
	c.add_child(b)
	b._montar(l, c)
	b._capinar(c)
	b._campo = c
	return b

## Nenhuma planta atravessa o estrado.
func _capinar(c: Node3D) -> void:
	var volta := global_transform.affine_inverse()
	for mi: Node in c.get_children():
		if not mi is MultiMeshInstance3D or not mi.multimesh or Vector2(mi.position.x - position.x, mi.position.z - position.z).length() > 32.0 and mi.position != Vector3.ZERO:
			continue
		var mm: MultiMesh = mi.multimesh
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			var p: Vector3 = volta * (mi.global_transform * t.origin)
			if absf(p.x) < 2.5 and p.z > -2.8 and p.z < 4.4 and absf(p.y) < 3.0:
				mm.set_instance_transform(i, t.scaled_local(Vector3.ONE * 0.001))

func _physics_process(_dt: float) -> void:
	if not _avisou and Nivel.dicas() and _campo.davi and _campo.davi.controle and _campo.davi.global_position.distance_to(global_position) < 8.0:
		_avisou = true
		_campo.legenda.emit("Um bondinho da Gênesis, ainda com energia. Ele leva a todo lugar onde você já esteve.", 6.0)

func _montar(l: Lugares, c: Node3D) -> void:
	var mad := Sala.velho("madeira")
	var ferro := l._cor(Color(0.16, 0.17, 0.17), 0.0, 0.55)
	var tinta := l._cor(Color(0.36, 0.09, 0.06), 0.0, 0.62)
	var creme := l._cor(Color(0.62, 0.56, 0.42), 0.0, 0.75)
	# estrado, com rampa para subir andando
	l._bloco(self, Vector3(0, PISO - 0.75, 0), Vector3(3.8, 1.5, 4.2), mad)
	l._bloco(self, Vector3(0, PISO - 0.50, 3.25), Vector3(2.0, 0.14, 2.6), mad, true, Vector3(0.36, 0, 0))
	for x: float in [-1.75, 1.75]:
		for z: float in [-1.9, 1.9]:
			l._bloco(self, Vector3(x, PISO + 1.9, z), Vector3(0.16, 3.8, 0.16), mad)
		l._bloco(self, Vector3(x, PISO + 0.95, 0), Vector3(0.07, 0.09, 3.7), mad)
	for s: float in [-1.0, 1.0]:
		l._bloco(self, Vector3(s * 1.05, PISO + 4.0, 0), Vector3(2.35, 0.09, 4.9), mad, false, Vector3(0, 0, -s * 0.30))
	l._bloco(self, Vector3(0, PISO + 3.35, 2.05), Vector3(2.6, 0.5, 0.07), creme, false)
	l._placa(self, tr("BONDINHO"), Vector3(0, PISO + 3.35, 2.10), 0.0042, Color(0.34, 0.08, 0.05))
	_luz = l._luz(self, Vector3(0, PISO + 3.1, 1.3), Color(1.0, 0.72, 0.40), 1.6, 8.0)
	l._bola(self, Vector3(0, PISO + 3.2, 1.3), 0.09, l._cor(Color(1.0, 0.78, 0.48), 4.0))
	# cabo, roda e a torre de tras, que some na nevoa
	var alto := PISO + 2.95
	l._roda(self, Vector3(0, alto + 0.12, 1.2), 0.34, 0.09, ferro).rotation.z = PI / 2
	var dir := Vector3(0, SOBE, -1).normalized()
	for x: float in [-0.07, 0.07]:
		var cabo := l._roda(self, Vector3(x, alto, 1.2) + dir * 45.0, 0.022, 90.0, ferro)
		cabo.quaternion = Quaternion(Vector3.UP, dir)
	var longe := to_global(Vector3(0, 0, -24.0))
	var base: float = c.altura(longe.x, longe.z) - global_position.y - 1.0
	var topo := alto + SOBE * 25.2
	for x: float in [-1.0, 1.0]:
		var p := l._roda(self, Vector3(x * 0.75, (base + topo) / 2, -24.0), 0.12, topo - base, ferro)
		p.rotation.z = x * 0.05
	for k in 4:
		l._bloco(self, Vector3(0, lerpf(base + 1.5, topo - 0.2, k / 3.0), -24.0), Vector3(1.7, 0.12, 0.12), ferro, false)
	# a cabine
	add_child(caixa)
	caixa.position = Vector3(0, PISO + 0.05, -0.55)
	l._bloco(caixa, Vector3(0, 0.0, 0), Vector3(1.8, 0.09, 2.0), tinta, false)
	l._bloco(caixa, Vector3(0, 2.18, 0), Vector3(1.95, 0.10, 2.15), tinta, false)
	for x: float in [-0.86, 0.86]:
		for z: float in [-0.96, 0.96]:
			l._bloco(caixa, Vector3(x, 1.1, z), Vector3(0.09, 2.15, 0.09), tinta, false)
		l._bloco(caixa, Vector3(x, 0.45, 0), Vector3(0.06, 0.82, 1.9), tinta, false)
		l._bloco(caixa, Vector3(x * 1.01, 0.90, 0), Vector3(0.07, 0.11, 1.94), creme, false)
	l._bloco(caixa, Vector3(0, 0.45, -0.96), Vector3(1.7, 0.82, 0.06), tinta, false)
	l._bloco(caixa, Vector3(0, 0.90, -0.97), Vector3(1.74, 0.11, 0.07), creme, false)
	l._bloco(caixa, Vector3(0, 2.45, 0), Vector3(0.09, 0.55, 0.09), ferro, false)
	l._bloco(caixa, Vector3(0, 2.86, 0), Vector3(0.16, 0.14, 0.7), ferro, false)
	_porta = l._grupo(Vector2.ZERO)
	_porta.reparent(caixa, false)
	_porta.position = Vector3(-0.80, 0, 0.96)
	_porta.rotation.y = -1.9
	l._bloco(_porta, Vector3(0.80, 0.45, 0), Vector3(1.6, 0.82, 0.05), tinta, false)
	l._bloco(_porta, Vector3(0.80, 0.90, 0), Vector3(1.6, 0.11, 0.06), creme, false)
	var corpo := StaticBody3D.new()              # ele nao entra andando: entra pelo ponto
	corpo.set_meta("invisivel", true)
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(1.9, 2.4, 2.1)
	f.shape = s
	corpo.position = Vector3(0, PISO + 1.2, -0.55)
	corpo.add_child(f)
	add_child(corpo)
	_motor = Kit.fonte3d(self, 45, 0)
	_motor.position = Vector3(0, 2.6, 0)
	ponto = l._ponto(self, Vector3(0, PISO + 1.1, 0.7), "Entrar no bondinho", 0.0, 2.3)
	ponto.usado.connect(func() -> void:
		if not andando:
			pediu.emit())

func _lugar_dele() -> Vector3:
	return caixa.global_transform * Vector3(0, 0.06, 0.1)

## Entra, a porta fecha e a cabine sobe pelo cabo. Volta quando ela ja vai longe.
func partir(davi: Davi) -> void:
	andando = true
	ponto.ativo = false
	davi.controle = false
	davi.set_physics_process(false)
	davi.mov.vel = Vector2.ZERO
	var de := davi.global_position
	var yaw := davi.cam.yaw
	var t := 0.0
	while t < 0.75:
		t += get_physics_process_delta_time()
		var k := smoothstep(0.0, 0.75, t)
		davi.global_position = de.lerp(_lugar_dele(), k)
		davi.cam.yaw = lerp_angle(yaw, global_rotation.y, k)
		davi.cam.pitch = lerpf(davi.cam.pitch, 0.0, 0.1)
		if not await _quadro(davi):
			return
	await _correr(davi, 0.0, PERCURSO, 5.0)

## O contrario: aparece no alto do cabo e desce ate o estrado.
func chegar(davi: Davi) -> void:
	andando = true
	ponto.ativo = false
	davi.controle = false
	davi.set_physics_process(false)
	davi.cam.yaw = global_rotation.y + PI
	davi.cam.pitch = -0.12
	if not await _correr(davi, PERCURSO, 0.0, 4.5):
		return
	repor()
	var p := Vector3(0, PISO + 0.05, 1.45)
	davi.reviver(to_global(p), global_rotation.y + PI)

func _correr(davi: Davi, a: float, b: float, s: float) -> bool:
	_porta.rotation.y = 0.0
	_motor.stream = Kit.som("bonde")
	_motor.play()
	var t := 0.0
	while t < s:
		t += get_physics_process_delta_time()
		var k := minf(t / s, 1.0)
		k = k * k if b > a else 1.0 - (1.0 - k) * (1.0 - k)          # arranca devagar, e chega devagar
		var d := lerpf(a, b, k)
		caixa.position = Vector3(0, PISO + 0.05 + d * SOBE, -0.55 - d)
		caixa.rotation = Vector3(0.05 * sin(t * 2.1), 0, 0.03 * sin(t * 1.3))
		davi.global_position = _lugar_dele()
		if not await _quadro(davi):
			return false
	return true

func _quadro(davi: Davi) -> bool:
	await get_tree().physics_frame
	return is_inside_tree() and is_instance_valid(davi) and davi.is_inside_tree()

func repor() -> void:
	andando = false
	ponto.ativo = true
	caixa.position = Vector3(0, PISO + 0.05, -0.55)
	caixa.rotation = Vector3.ZERO
	_porta.rotation.y = -1.9
	_motor.stop()
