class_name Davi
extends CharacterBody3D
## O jogador. Une controles, fisica, animacao e barulho.

const EM_PE := 1.78
const AGACHADO := 1.2
const RAIO := 0.28

var mov := Locomocao.new()
var cam: CameraJogador
var controle := true            # falso durante cenas
var piso := "Terra"
var ultimo_som := 0.0
var ultimo_som_em := -99.0
## funcao opcional da cena: (Vector3) -> [nome do piso, multiplicador do som]
var ler_piso := Callable()

var _forma := CollisionShape3D.new()
var _capsula := CapsuleShape3D.new()
var _visual := Node3D.new()
var _anim: AnimationPlayer
var _passos: Array[AudioStream] = []
var _som: AudioStreamPlayer
var _facho := SpotLight3D.new()
var _corpo: Array[MeshInstance3D] = []
var _no_ar := 0.0
var _atual := ""
var _pular := false

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(48)
	floor_snap_length = 0.35
	_capsula.radius = RAIO
	_forma.shape = _capsula
	add_child(_forma)
	_altura(EM_PE)
	add_child(_visual)
	var m := Kit.modelo("Davi")
	m.rotation.y = PI          # o modelo olha para +Z; a Godot usa -Z como frente
	_visual.add_child(m)
	for x in m.find_children("*", "MeshInstance3D", true, false):
		_corpo.append(x)
	_anim = m.find_children("*", "AnimationPlayer", true, false)[0]
	for a in _anim.get_animation_list():
		_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_som = Kit.fonte(self)
	_som.max_polyphony = 3
	for i in 4:
		_passos.append(Kit.som("passo%d" % (i + 1)))
	_facho.spot_range = 24
	_facho.spot_angle = 27
	_facho.spot_attenuation = 0.8
	_facho.light_energy = 5
	_facho.light_color = Color(1, 0.9, 0.72)
	_facho.light_volumetric_fog_energy = 1.4
	_facho.shadow_enabled = true
	_facho.visible = false
	_facho.top_level = true
	_facho.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_facho)

func _altura(h: float) -> void:
	_capsula.height = h
	_forma.position.y = h / 2.0

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("saltar"):
		_pular = true
	if e.is_action_pressed("lanterna") and controle:
		_facho.visible = not _facho.visible
		_tocar(Kit.som("clique"), -8, 1)
		_barulho(1.5)

func pedir_pulo() -> void:
	_pular = true

func _physics_process(dt: float) -> void:
	var m := Input.get_vector("esquerda", "direita", "frente", "tras") if controle else Vector2.ZERO
	var d3 := Basis(Vector3.UP, cam.yaw) * Vector3(m.x, 0, m.y)
	var d := Vector2(d3.x, d3.z)
	# em 1a pessoa o corpo segue o olhar; em 3a vira para onde anda
	var alvo := rotation.y
	if cam.primeira:
		alvo = cam.yaw
	elif d.length() > 0.1:
		alvo = atan2(-d.x, -d.y)
	rotation.y = lerp_angle(rotation.y, alvo, 1.0 - exp(-(25.0 if cam.primeira else 11.0) * dt))
	var frente := Vector2(-sin(rotation.y), -cos(rotation.y))
	var sentido := -1 if frente.dot(mov.vel) < -0.2 else 1

	var y := mov.atualizar(dt, d, controle and Input.is_action_pressed("correr"), controle and Input.is_action_pressed("agachar"), _pular and controle, is_on_floor(), _pode_levantar(), sentido)
	_pular = false
	_altura(AGACHADO if mov.agachado else EM_PE)
	velocity = Vector3(mov.vel.x, y, mov.vel.y)
	floor_snap_length = 0.0 if mov.vel_y > 0 else 0.35
	move_and_slide()
	if is_on_ceiling() and mov.vel_y > 0:
		mov.vel_y = 0
	if is_on_wall():
		mov.vel = mov.vel.lerp(Vector2(velocity.x, velocity.z), 0.5)

	if mov.deu_passo:
		_tocar(_passos.pick_random(), -26.0 if mov.agachado else (-6.0 if mov.correndo_de_fato() else -14.0), randf_range(0.92, 1.08))
		_barulho(mov.som_do_passo())
	if mov.pulou:
		_tocar(_passos[0], -16, 1.25)
		_barulho(mov.som_pulo)
	var q := Locomocao.som_da_queda(mov.impacto)
	if q > 0:
		_tocar(_passos[0], -4, 0.75)
		_barulho(q)
	_animar(dt, sentido)

func _pode_levantar() -> bool:
	if not mov.agachado:
		return true
	var s := CapsuleShape3D.new()
	s.radius = RAIO * 0.9
	s.height = EM_PE - 0.35
	var p := PhysicsShapeQueryParameters3D.new()
	p.shape = s
	p.collision_mask = 1
	p.transform = Transform3D(Basis(), global_position + Vector3.UP * (0.37 + s.height / 2.0))
	return get_world_3d().direct_space_state.intersect_shape(p, 1).is_empty()

func _tocar(s: AudioStream, db: float, tom: float) -> void:
	_som.stream = s
	_som.volume_db = db
	_som.pitch_scale = tom
	_som.play()

func _barulho(alcance: float) -> void:
	var k := 1.0
	piso = "Terra"
	var r := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3, global_position + Vector3.DOWN * 0.6, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(r)
	if h and h.collider.has_meta("piso"):
		piso = h.collider.get_meta("piso")
		k = h.collider.get_meta("som")
	elif ler_piso.is_valid():
		var v: Array = ler_piso.call(global_position)
		piso = v[0]
		k = v[1]
	ultimo_som = alcance * k
	ultimo_som_em = Time.get_ticks_msec() / 1000.0
	Ruido.emitir(global_position, ultimo_som)

func _animar(dt: float, sentido: int) -> void:
	_no_ar = 0.0 if mov.no_chao else _no_ar + dt
	var v := mov.velocidade()
	var n := "Parado"
	if mov.pulou or _no_ar > 0.15 or (_atual == "Ar" and not mov.no_chao):
		n = "Ar"
	elif mov.agachado:
		n = "AgachadoAndar" if v > 0.25 else "AgachadoParado"
	elif v > 0.25:
		n = "Correr" if mov.correndo_de_fato() else "Andar"
	var passada := n in ["Andar", "Correr", "AgachadoAndar"]
	if n != _atual:
		_atual = n
		_anim.play(n, 0.2)
	if passada:                # o pe toca o chao junto com o som
		var t := _anim.current_animation_length
		_anim.speed_scale = sentido * v / (2.0 * mov.comprimento_passo()) * t
		var erro := wrapf(_anim.current_animation_position / t - mov.fase, -0.5, 0.5)
		if absf(erro) > 0.06:
			_anim.seek(mov.fase * t, true)
	else:
		_anim.speed_scale = 1.0

func mostrar_corpo(sim: bool) -> void:
	for m in _corpo:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sim else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

## Chamado pela camera, depois que ela se posiciona.
func mirar_lanterna(t: Transform3D, dt: float) -> void:
	var olho := get_global_transform_interpolated().origin + Vector3.UP * (0.85 if mov.agachado else 1.4)
	_facho.global_position = olho + t.basis * Vector3(0.22, 0, -0.35)
	_facho.global_basis = Basis(_facho.global_basis.get_rotation_quaternion().slerp(t.basis.get_rotation_quaternion(), 1.0 - exp(-12.0 * dt)))
