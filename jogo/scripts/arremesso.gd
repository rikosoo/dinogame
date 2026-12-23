class_name Arremesso
extends Node3D
## Pedra ou sinalizador no ar. A pedra faz barulho onde cai; o sinalizador queima e ilumina.

const GRAVIDADE := 12.0
const QUEIMA := 26.0
const FORCA := {"pedra": 16.0, "sinalizador": 12.5}

var tipo := ""
var vel := Vector3.ZERO
var idade := 0.0
var caiu := false
var _parou := false
var _luz: OmniLight3D
var _som: AudioStreamPlayer3D
var _faisca: CPUParticles3D
var _chama := 0.0

static func lancar(pai: Node, qual: String, de: Vector3, v: Vector3) -> Arremesso:
	var a := Arremesso.new()
	a.tipo = qual
	a.vel = v
	a.add_child(Kit.modelo(qual.capitalize()))
	pai.add_child(a)
	a.global_position = de
	a.reset_physics_interpolation()
	if qual == "sinalizador":
		a._acender()
	return a

## Pontos da curva, para a mira.
static func curva(mundo: World3D, de: Vector3, v: Vector3) -> PackedVector3Array:
	var l := PackedVector3Array()
	var p := de
	for i in 60:
		var q := p + v * 0.05
		v.y -= GRAVIDADE * 0.05
		var r := PhysicsRayQueryParameters3D.create(p, q, 1)
		var h := mundo.direct_space_state.intersect_ray(r)
		if h:
			l.append(h.position)
			break
		l.append(q)
		p = q
	return l

func queimando() -> bool:
	return tipo == "sinalizador" and idade < QUEIMA

func _acender() -> void:
	add_to_group("fogo")
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1, 0.22, 0.10)
	_luz.omni_range = 15
	_luz.omni_attenuation = 1.3
	_luz.light_volumetric_fog_energy = 3.0
	_luz.shadow_enabled = true
	_luz.position = Vector3(0, 0.14, 0)
	add_child(_luz)
	_som = Kit.fonte3d(self, 45, -4)
	_som.stream = Kit.som("sinalizador_loop")
	_som.play()
	_faisca = CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.012
	m.height = 0.024
	m.radial_segments = 4
	m.rings = 2
	var c := StandardMaterial3D.new()
	c.emission_enabled = true
	c.albedo_color = Color(1, 0.4, 0.2)
	c.emission = Color(1, 0.35, 0.15)
	c.emission_energy_multiplier = 8
	m.material = c
	_faisca.mesh = m
	_faisca.amount = 40
	_faisca.lifetime = 0.5
	_faisca.direction = Vector3.UP
	_faisca.spread = 50
	_faisca.initial_velocity_min = 0.8
	_faisca.initial_velocity_max = 2.6
	_faisca.gravity = Vector3(0, -4, 0)
	_faisca.local_coords = false
	_faisca.position.y = 0.12
	add_child(_faisca)

func _physics_process(dt: float) -> void:
	idade += dt
	if tipo == "sinalizador":
		_queimar(dt)
	if _parou:
		return
	var p := global_position
	var q := p + vel * dt
	vel.y -= GRAVIDADE * dt
	for l in get_tree().get_nodes_in_group("lago"):
		if l.molhado(q):
			_afundar(q, l)
			return
	if not caiu:
		rotate_x(dt * 9.0)
		for v: Vulto in get_tree().get_nodes_in_group("animais"):
			if v.visible and v.acertou(q):
				_bater(q)
				v.atingido.emit(tipo)
				vel = Vector3(-vel.x * 0.2, 1.0, -vel.z * 0.2)
				return
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, q, 1))
	if h:
		if not caiu:
			_bater(h.position)
		vel = vel.bounce(h.normal) * 0.32
		q = h.position + h.normal * 0.03
		if vel.length() < 0.9:
			_parar(q, h.normal)
			return
	global_position = q
	if idade > 40:
		queue_free()

func _bater(p: Vector3) -> void:
	caiu = true
	var s := Kit.fonte3d(get_parent(), 60, 2 if tipo == "pedra" else -8)
	s.global_position = p
	s.stream = Kit.som("pedra_bate")
	s.pitch_scale = randf_range(0.9, 1.1)
	s.finished.connect(s.queue_free)
	s.play()
	if tipo == "pedra":
		Ruido.distrair(p, 16, "pedra")

## Caiu na agua: a pedra some e o fogo apaga. O barulho atrai quem mora ali.
func _afundar(p: Vector3, lago: Node) -> void:
	var s := Kit.fonte3d(get_parent(), 70, 6)
	s.global_position = p
	s.stream = Kit.som("agua1")
	s.pitch_scale = randf_range(0.75, 0.9)
	s.finished.connect(s.queue_free)
	s.play()
	lago.onda(p, 1.5)
	Ruido.distrair(p, 16, "agua")
	remove_from_group("fogo")
	queue_free()

func _parar(p: Vector3, _n: Vector3) -> void:
	_parou = true
	if tipo == "pedra":                 # da para pegar de volta
		Pegavel.criar(get_parent(), "pedra", p).solto = true
		queue_free()
	else:
		global_position = p
		rotation = Vector3(0.5, rotation.y, 0.4)

func _queimar(dt: float) -> void:
	_chama -= dt
	var k := 1.0 - smoothstep(QUEIMA - 4.0, QUEIMA, idade)
	_luz.light_energy = 5.5 * k * (0.8 + 0.2 * sin(idade * 31.0) * sin(idade * 17.0))
	_som.volume_db = linear_to_db(maxf(0.001, k * 0.6))
	if idade > QUEIMA:
		remove_from_group("fogo")
		_faisca.emitting = false
		_som.stop()
		if idade > QUEIMA + 8:
			queue_free()
	elif _chama < 0:
		_chama = 0.8
		Ruido.distrair(global_position, 42, "fogo")
