extends Node3D
## Retratos de um animal de perto: xvfb-run godot res://testes/retrato.tscn -- pasta especie
## Serve para olhar pele, olhos e dentes sem precisar encontrar o bicho no jogo.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color(0.20, 0.23, 0.25)
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.5, 0.55, 0.6)
	amb.ambient_light_energy = 0.7
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = amb
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 0.7, 0)
	sol.light_energy = 2.2
	sol.light_color = Color(1, 0.93, 0.82)
	sol.shadow_enabled = true
	add_child(sol)
	var facho := SpotLight3D.new()
	facho.spot_range = 30
	facho.spot_angle = 26
	facho.light_energy = 0
	add_child(facho)
	var m := Kit.modelo(a[1])
	add_child(m)
	var anim: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	var s: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var cam := Camera3D.new()
	cam.fov = 38
	add_child(cam)
	cam.make_current()
	# nome: [animacao, segundo, de onde (em volta da cabeca), quanto acima, noite]
	var fotos := {"lado": ["Parado", 0.0, Vector3(3.4, 0.3, 0.8), 0.0, false], "olho": ["Parado", 0.0, Vector3(1.6, 0.1, 0.9), 0.45, false],
		"frente": ["Parado", 0.0, Vector3(0.9, 0.1, 4.6), 0.0, false], "ruge": ["Rugir", 1.4, Vector3(3.6, -0.2, 2.8), 0.0, false],
		"corpo": ["Andar", 0.4, Vector3(8.5, 0.6, 5.5), -1.2, false], "noite": ["Parado", 0.0, Vector3(1.6, -0.5, 3.4), 0.0, true]}
	for n: String in fotos:
		if a.size() > 2 and not n in a[2].split(","):
			continue
		var f: Array = fotos[n]
		if not anim.has_animation(f[0]):
			continue
		anim.play(f[0])
		anim.seek(f[1], true)
		anim.pause()
		await get_tree().process_frame
		var c := s.global_transform * s.get_bone_global_pose(s.find_bone("cabeca")).origin + Vector3(0, f[3], 0.75 if f[3] >= 0.0 else -1.8)
		cam.global_position = c + f[2]
		cam.look_at(c)
		sol.light_energy = 0.12 if f[4] else 2.2
		amb.background_color = Color(0.012, 0.02, 0.024) if f[4] else Color(0.20, 0.23, 0.25)
		amb.ambient_light_energy = 0.10 if f[4] else 0.7
		facho.light_energy = 5.0 if f[4] else 0.0
		facho.global_transform = cam.global_transform.translated_local(Vector3(0.25, -0.2, 0))
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/retrato_%s_%s.png" % [a[0], a[1], n])
	get_tree().quit()
