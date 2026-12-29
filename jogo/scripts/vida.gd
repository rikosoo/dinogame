class_name Vida
extends SkeletonModifier3D
## O que a animacao gravada nao tem: o peito respira, o rabo atrasa nas curvas e a cabeca procura.
## So os que ja perceberam o jogador olham para ele; os outros varrem o lugar. Quem dorme so respira.

const LONGE := 75.0
const EIXO := Vector3.UP

var dono: Vulto
var forcado := false             # uma cena manda ele olhar
var gesto := Vector2.ZERO        # uma cena mexe o pescoco: para o lado, para cima
var boca := 0.0                  # e abre a boca (radianos)
var olhando := 0.0               # quanto a cabeca esta virada para ele, de 0 a 1
var _t := randf() * 40.0
var _antes := 0.0
var _yaw := 0.0
var _curva := 0.0                # radianos por segundo, suavizado
var _cab := Vector2.ZERO         # (para o lado, para cima)
var _peito := -1
var _boca := -1
var _pescoco: Array[int] = []
var _rabo: Array[int] = []

func ligar(v: Vulto, s: Skeleton3D) -> void:
	dono = v
	s.add_child(self)
	_peito = s.find_bone("peito")
	_boca = s.find_bone("mandibula")
	for n: String in ["pescoco", "pescoco1", "pescoco2", "pescoco3", "cabeca"]:
		if s.find_bone(n) >= 0:
			_pescoco.append(s.find_bone(n))
	for n: String in ["rabo0", "rabo1", "rabo2", "rabo3", "rabo4", "rabo5"]:
		if s.find_bone(n) >= 0:
			_rabo.append(s.find_bone(n))
	_yaw = v.rotation.y

func _process(dt: float) -> void:
	if not dono or not dono.is_visible_in_tree() or dt <= 0.0:
		return
	_t += dt
	var c := dono.get_viewport().get_camera_3d()
	active = c != null and dono.distancia(c.global_position) < LONGE
	_curva = lerpf(_curva, clampf(angle_difference(_yaw, dono.rotation.y) / dt, -2.5, 2.5), 1.0 - exp(-4.0 * dt))
	_yaw = dono.rotation.y
	if not active:
		return
	var quer := _para_onde()
	_cab = _cab.lerp(quer, 1.0 - exp(-(3.2 if _pequeno() else 1.7) * dt))

func _pequeno() -> bool:
	return dono.corpo_leve()

func _acordado() -> bool:
	return dono.is_physics_processing() and not dono.ocupado

## Sabe que ele esta ali? O predador, so depois de notar; o herbivoro, quando ele chega perto.
func _notou(d: float) -> bool:
	if forcado:
		return true
	if dono is Predador:
		return dono.ativo and (dono.atencao > 0.25 or dono.estado in [Predador.ALERTA, Predador.ATAQUE])
	return d < 16.0

func _para_onde() -> Vector2:
	olhando = 0.0
	if not forcado and not _acordado():
		return Vector2.ZERO
	if dono.cam:
		var alvo := dono.cam.global_position
		var d := dono.distancia(alvo)
		var q := dono.to_local(alvo)                    # a frente dele e -z
		var lado := atan2(-q.x, -q.z)
		if _notou(d) and absf(lado) < 1.9:
			olhando = 1.0
			return Vector2(clampf(lado, -0.95, 0.95), clampf(atan2(alvo.y - dono.global_position.y - dono.centro() * 1.3, d), -0.35, 0.25))
	return Vector2(0.30 * sin(_t * 0.37) * sin(_t * 0.23 + 1.0) * 1.6, 0.06 * sin(_t * 0.31))

func _process_modification() -> void:
	var s := get_skeleton()
	if not s or not dono:
		return
	var folego := sin(_t * (2.4 if _pequeno() else 1.25))
	if _peito >= 0:
		s.set_bone_pose_scale(_peito, Vector3.ONE * (1.0 + 0.014 * folego))
	var n := _pescoco.size()
	for i in n:
		_girar(s, _pescoco[i], EIXO, (_cab.x + gesto.x) / n)
		_girar(s, _pescoco[i], Vector3.RIGHT, -(_cab.y + gesto.y) / n + 0.010 * folego)
	if boca != 0.0 and _boca >= 0:
		_girar(s, _boca, Vector3.RIGHT, boca)
	for i in _rabo.size():
		var onda := (0.020 + 0.012 * i) * sin(_t * 1.1 - i * 0.75)
		_girar(s, _rabo[i], EIXO, onda - _curva * (0.05 + 0.03 * i))
		_girar(s, _rabo[i], Vector3.RIGHT, 0.010 * sin(_t * 0.8 - i * 0.6))

## Gira um osso em torno de um eixo do esqueleto, por cima do que a animacao fez.
func _girar(s: Skeleton3D, osso: int, eixo: Vector3, a: float) -> void:
	if absf(a) < 0.0005:
		return
	var pai := s.get_bone_parent(osso)
	var e := eixo
	if pai >= 0:
		e = (s.get_bone_global_pose(pai).basis.orthonormalized().inverse() * eixo).normalized()
	s.set_bone_pose_rotation(osso, Quaternion(e, a) * s.get_bone_pose_rotation(osso))
