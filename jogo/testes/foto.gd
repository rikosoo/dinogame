extends Node
## Tira fotos do campo em pontos escolhidos. godot --path jogo res://testes/foto.tscn -- <pasta> <nome,...>
var campo: Campo

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a[1].begins_with("v_"):
		await _vale(a)
		return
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

func _vale(a: PackedStringArray) -> void:
	var v := Vale.new()
	add_child(v)
	v.qualidade(2)
	v.set_physics_process(false)
	for i in 4:
		await get_tree().physics_frame
	for n in a[1].split(","):
		v._amanhecer(0.0 if n == "v_antes" else 1.0)
		var q: Array = {"v_antes": [-6, 84, 0.0, -0.10], "v_mirante": [-5, 83, -0.05, -0.12], "v_cachoeira": [-4, 84, 0.85, -0.14], "v_vista": [-3, 81.5, -0.12, -0.32], "v_descida": [72, 55, 1.1, -0.06], "v_filhote": [v.rio(-22) + 19, -22, -0.9, 0.05], "v_rio": [v.rio(20) + 17, 20, 0.35, 0.03]}[n]
		var d := v.davi
		var y := v.altura(q[0], q[1])
		d.global_position = Vector3(q[0], (Vale.TOPO + 0.2) if n in ["v_antes", "v_mirante", "v_cachoeira", "v_vista"] else y + 0.05, q[1])
		d.rotation.y = q[2]
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.reset_physics_interpolation()
		if n == "v_filhote":
			var f := v.filhote
			f.colocar(d.global_position + Basis(Vector3.UP, q[2]) * Vector3(1.3, 0, -3.9), d.global_position)
			f.ocupado = true
			f.anim.play("Baixar")
			f.anim.seek(4.0, true)
			f.anim.pause()
			v.mae.colocar(d.global_position + Basis(Vector3.UP, q[2]) * Vector3(-7, 0, -17), d.global_position + Vector3(20, 0, 0))
		for i in 8:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()
