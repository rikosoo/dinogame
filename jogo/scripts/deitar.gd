class_name Deitar
extends RefCounted
## Deita um T. rex como ave no ninho: barriga no chao, pernas dobradas, queixo na terra.
## O modelo nao tem essa animacao: a pose e feita aqui, osso a osso, a partir dele de pe.

const QUADRIL := 1.18                         # altura do quadril, deitado
## osso, para onde o seguinte aponta (x: lado de fora, y: cima, z: frente)
const RUMOS := [
	["quadril", "coluna", Vector3(0, -0.06, 1)], ["coluna", "peito", Vector3(0, -0.12, 1)], ["peito", "pescoco1", Vector3(0, 0.02, 1)],
	["pescoco1", "pescoco2", Vector3(0.10, -0.42, 1)], ["pescoco2", "cabeca", Vector3(0.25, -0.72, 1)],
	["coxaD", "canelaD", Vector3(-0.32, -0.36, 1)], ["canelaD", "metaD", Vector3(0, -0.20, -1)], ["metaD", "peD", Vector3(0, -0.10, 1)],
	["coxaE", "canelaE", Vector3(0.32, -0.36, 1)], ["canelaE", "metaE", Vector3(0, -0.20, -1)], ["metaE", "peE", Vector3(0, -0.10, 1)],
	["rabo1", "rabo2", Vector3(0.10, -0.50, -1)], ["rabo2", "rabo3", Vector3(0.45, -0.24, -1)], ["rabo3", "rabo4", Vector3(0.95, -0.02, -1)]]
const RETOS := {"cabeca": 0.10, "peD": 0.0, "peE": 0.0}      # ficam como de pe, so giradas para o lado

var s: Skeleton3D
var anim: AnimationPlayer
var de_pe: Array[Transform3D] = []
var deitado: Array[Transform3D] = []
var k := 0.0                                 # 0 de pe, 1 deitado
var _t := 0.0

func _init(v: Vulto) -> void:
	anim = v.anim
	s = v.find_children("*", "Skeleton3D", true, false)[0]
	var antes := anim.current_animation
	anim.play("Parado")
	anim.seek(0.0, true)
	for i in s.get_bone_count():
		de_pe.append(s.get_bone_pose(i))
	var reto := {}
	for n: String in RETOS:
		reto[n] = s.get_bone_global_pose(s.find_bone(n)).basis
	var q := s.find_bone("quadril")
	s.set_bone_pose_position(q, Vector3(de_pe[q].origin.x, QUADRIL, de_pe[q].origin.z))
	for r: Array in RUMOS:
		var i := s.find_bone(r[0])
		var g := s.get_bone_global_pose(i)
		var agora := s.get_bone_global_pose(s.find_bone(r[1])).origin - g.origin
		_girar(i, Basis(Quaternion(agora.normalized(), (r[2] as Vector3).normalized())) * g.basis)
	for n: String in RETOS:
		_girar(s.find_bone(n), Basis(Vector3.UP, RETOS[n]) * (reto[n] as Basis))
	var m := s.find_bone("mandibula")
	var gm := s.get_bone_global_pose(m)
	_girar(m, Basis(Vector3.RIGHT, -0.16) * gm.basis)                 # boca quase fechada
	for i in s.get_bone_count():
		deitado.append(s.get_bone_pose(i))
	if antes != "":
		anim.play(antes)

func _girar(i: int, b: Basis) -> void:
	var pai := s.get_bone_parent(i)
	var p := s.get_bone_global_pose(pai).basis if pai >= 0 else Basis.IDENTITY
	s.set_bone_pose_rotation(i, (p.inverse() * b).orthonormalized().get_rotation_quaternion())

## Enquanto a pose manda, a animacao fica parada.
func por(x: float) -> void:
	k = x
	anim.active = k <= 0.0
	if k <= 0.0:
		return
	for i in s.get_bone_count():
		var t := de_pe[i].interpolate_with(deitado[i], k)
		s.set_bone_pose_position(i, t.origin)
		s.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion())

## O peito enche e esvazia. forca 0: prendeu o ar.
func respirar(dt: float, forca: float) -> void:
	_t += dt * forca
	var i := s.find_bone("coluna")
	var e := 1.0 + 0.030 * (0.5 - 0.5 * cos(_t * TAU / 2.9))
	s.set_bone_pose_scale(i, Vector3(e, 1.0, e))
	for n: String in ["pescoco1", "bracoD", "bracoE"]:              # o resto nao cresce junto
		s.set_bone_pose_scale(s.find_bone(n), Vector3(1.0 / e, 1.0, 1.0 / e))

func onde(osso: String) -> Vector3:
	return s.global_transform * s.get_bone_global_pose(s.find_bone(osso)).origin
