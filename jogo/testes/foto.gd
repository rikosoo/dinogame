extends Node
## Tira fotos do campo em pontos escolhidos. godot --path jogo res://testes/foto.tscn -- <pasta> <nome,...>
var campo: Campo

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	campo = Campo.new()
	add_child(campo)
	campo.qualidade(2)
	campo.set_physics_process(false)
	for i in 4:
		await get_tree().physics_frame
	for n in a[1].split(","):
		await _foto(n)
		for i in 9:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

func _por(x: float, z: float, yaw: float, pitch := 0.0, primeira := false) -> void:
	var d := campo.davi
	d.global_position = Vector3(x, campo.altura(x, z) + 0.02, z)
	d.rotation.y = yaw
	d.reset_physics_interpolation()
	d.cam.yaw = yaw
	d.cam.pitch = pitch
	d.cam.primeira = primeira
	d.cam._troca = 0.0 if primeira else 1.0

func _foto(n: String) -> void:
	var t := campo.trilha
	match n:
		"inicio": _por(t.call(90), 90, campo.davi.cam.yaw)
		"raptor":
			_por(t.call(74), 74, 0.05, 0.02, true)
			campo._raptores[0].visible = true
			campo.davi.cam._process(0.016)
			campo._rng.seed = 3
			campo._rapt_prox = -1
			campo._espreitar(0.1, campo.davi.global_position)
			var r := campo._rapt_ativo.global_position
			campo.davi.cam.yaw = atan2(campo.davi.global_position.x - r.x, campo.davi.global_position.z - r.z) + 0.12
		"rex":
			_por(t.call(40), 40, 0.12, 0.05)
			campo._rex.visible = true
			campo._rex.colocar(Vector3(t.call(40) - 3.5, 0, 17), Vector3(60, 0, 14))
			campo._rex.anim.play("Andar")
		"rex_ruge":
			_por(t.call(36), 36, 0.15, 0.08, true)
			campo._rex.visible = true
			campo._rex.colocar(Vector3(t.call(36) - 3, 0, 19), Vector3(t.call(36) + 5, 0, 36))
			campo._rex.ocupado = true
			campo._rex.anim.play("Rugir")
			campo._rex.anim.seek(1.6, true)
		"ptero": _por(t.call(-23), -23, 0.28, 0.06)
		"manada":
			_por(t.call(-86), -86, 0.1, -0.02)
			var k := 0
			for b in campo.get_children():
				if b.has_meta("manada"):
					b.visible = true
					b.colocar(Vector3(-38 + k * 17, 0, -122 - k % 2 * 9), Vector3(200, 0, -122 - k % 2 * 9))
					k += 1
		"lanterna":
			_por(t.call(66), 66, 0.0, -0.03)
			campo.davi._facho.visible = true
