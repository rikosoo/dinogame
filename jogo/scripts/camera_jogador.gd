class_name CameraJogador
extends Camera3D
## Uma camera para as duas visoes. A 3a pessoa e a 1a com um braco esticado ate o ombro:
## trocar so encolhe ou estica o braco, sem mexer no olhar nem no movimento.

const DISTANCIA := 2.7
const OMBRO := 0.48
const TROCA := 0.35
const RAIO := 0.18
const SUMIR := 0.75       # mais perto que isto, o corpo some e fica so a sombra

var dono: Davi
var primeira := true       # V troca
var atento := 0.0          # 0 a 1: a cena pede que ele repare em algo ao longe
var _atento := 0.0
var zoom := false          # binoculo: olha pela 1a pessoa e aproxima
var lente := 12.0          # abertura do binoculo; com a camera de Otto, a roda do mouse muda
var _lente := 12.0
var yaw := 0.0
var pitch := 0.0
var sensibilidade := 0.0022
var tremor := 0.0         # pisadas de animais grandes
var aderna := 0.0         # o chao inteiro pende para um lado (o navio)
var distancia_real := 0.0

var _troca := 0.0
var _olhos := 1.64
var _braco := DISTANCIA
var _lado := OMBRO
var _passada := 0.0
var _visivel := true
var _esfera := SphereShape3D.new()
var _t := 0.0
var _perto := 0.0
var _tombo := Vector3.ZERO  # sacudida de um golpe

func _ready() -> void:
	top_level = true
	process_priority = 10
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	near = 0.05
	far = 1500
	_esfera.radius = RAIO
	yaw = dono.rotation.y

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = sensibilidade * Opcoes.v.mouse * (0.22 * lente / 12.0 if zoom else 1.0)
		yaw -= e.relative.x * s
		pitch = clampf(pitch - e.relative.y * s * (-1.0 if Opcoes.v.inverter else 1.0), -1.35, 1.3)
	if e.is_action_pressed("camera"):
		primeira = not primeira

## Empurra o olhar para o lado oposto do golpe.
func golpe(fora: Vector3) -> void:
	tremor = 1.25
	var l := global_basis.inverse() * fora
	_tombo = Vector3(-0.16, 0, -0.22 * (signf(l.x) if absf(l.x) > 0.2 else 1.0))

func _process(dt: float) -> void:
	_t += dt
	_troca = move_toward(_troca, 0.0 if primeira or zoom else 1.0, dt / TROCA)
	var t := smoothstep(0.0, 1.0, _troca)
	_olhos = lerpf(_olhos, 0.28 if dono.morto else (1.02 if dono.mov.agachado else 1.64), 1.0 - exp(-10.0 * dt))
	_tombo = _tombo.lerp(Vector3(0.1, 0, 1.15) * (1.0 - t) if dono.morto else Vector3.ZERO, 1.0 - exp(-4.5 * dt))
	var b := Basis.from_euler(Vector3(pitch, yaw, 0))
	if aderna != 0.0:
		b = Basis(Vector3.BACK, aderna * minf(1.0, Opcoes.v.tremor)) * b
	var pes := dono.get_global_transform_interpolated().origin
	if pes.distance_to(dono.global_position) > 1.5:      # renasceu ou mudou de area: salta junto, sem varrer o caminho
		pes = dono.global_position
	var p := pes + Vector3.UP * _olhos
	_passada = lerpf(_passada, clampf(dono.mov.velocidade() / 4.0, 0, 1) if dono.mov.no_chao else 0.0, 1.0 - exp(-8.0 * dt))
	var f := dono.mov.fase * TAU
	p += (Vector3.UP * cos(f * 2.0) * 0.028 + b.x * sin(f) * 0.018) * _passada * (1.0 - t)
	# primeiro para o ombro, depois para tras; encolhe na hora e volta devagar
	_lado = _livre(p, b.x, OMBRO * t, _lado, dt)
	var o := p + b.x * _lado
	var tras := (b * Vector3(0, 0.12, 1)).normalized()
	_braco = _livre(o, tras, DISTANCIA * t, _braco, dt)
	var pos := o + tras * _braco
	distancia_real = pos.distance_to(p)
	tremor = maxf(0.0, tremor - dt * 1.6)
	var s: float = tremor * tremor * Opcoes.v.tremor
	global_transform = Transform3D(b * Basis.from_euler(_tombo) * Basis.from_euler(Vector3(sin(_t * 41.0) * 0.012, sin(_t * 33.0) * 0.007, sin(_t * 27.0) * 0.010) * s), pos + Vector3.UP * sin(_t * 47.0) * 0.012 * s)
	_perto = move_toward(_perto, 1.0 if zoom and _troca < 0.05 else 0.0, dt * 5.0)
	_atento = move_toward(_atento, atento, dt * 2.5)
	_lente = lerpf(_lente, lente, 1.0 - exp(-12.0 * dt))
	fov = lerpf(lerpf(lerpf(Opcoes.v.campo, Opcoes.v.campo - 12.0, t), 26.0, smoothstep(0.0, 1.0, _atento)), _lente, _perto) + clampf((dono.mov.velocidade() - 3.0) / 2.0, 0, 1) * 4.0 * (1.0 - _perto)
	var v := distancia_real > (SUMIR if _visivel else SUMIR + 0.1)
	if v != _visivel:
		_visivel = v
		dono.mostrar_corpo(v)
	dono.mirar_lanterna(global_transform, dt)

func _livre(de: Vector3, dir: Vector3, quer: float, atual: float, dt: float) -> float:
	var limite := quer
	if quer > 0.001:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = _esfera
		q.transform = Transform3D(Basis(), de)
		q.motion = dir * quer
		q.collision_mask = 1
		limite = quer * get_world_3d().direct_space_state.cast_motion(q)[0]
	if atual > limite:
		return limite
	return minf(limite, lerpf(atual, limite, 1.0 - exp(-9.0 * dt)))
