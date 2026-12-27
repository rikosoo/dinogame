extends Node3D
## As fotografias antigas do jogo: gente e bichos posando antes do acidente. Depois passam por Tools/fotos_velhas.py.
## xvfb-run godot --path jogo res://testes/velhas.tscn -- pasta nome

const GENTE := {
	# nome: [cena, de onde, para onde, abertura, [[modelo, onde, olha para a camera, tamanho, pose]...], [[bicho, onde, giro, escala, pose, segundo]...]]
	"trilha": ["campo", Vector3(-7, 1.6, 92), Vector3(-6, 1.7, 82), 46.0, [["Nilda", Vector2(-5.2, 86.8), 1.0, "Chamar"]], []],
	"ossada": ["campo", Vector3(0, 2.0, 0), Vector3.ZERO, 50.0, [], []],
	"lago": ["campo", Vector3(0, 0, 0), Vector3.ZERO, 40.0, [], []],
	"lia": ["campo", Vector3(-92.2, 6.4, -76.6), Vector3(-93.0, 5.4, -81), 48.0, [["Nilda", Vector2(-93.0, -79.4), 1.0, "Parado"]], []],
	"familia": ["cidade", Vector3(-3.0, 1.5, 45.6), Vector3(-9.0, 1.7, 46.4), 52.0, [["Bento", Vector2(-6.6, 47.0), 1.0, "Parado"], ["Nilda", Vector2(-6.6, 46.1), 0.97, "Parado"], ["Caio", Vector2(-6.0, 45.4), 0.9, "Parado"]], []],
	"rua": ["cidade", Vector3(0.4, 1.6, 40), Vector3(0.2, 2.5, 20), 50.0, [["Bento", Vector2(-1.3, 36.4), 1.0, "Parado"], ["Nilda", Vector2(-0.3, 36.2), 0.97, "Chamar"]], [["trex", Vector2(1.9, 8), 0.1, 1.0, "Parado", 0.3]]],
	"escola": ["cidade", Vector3(57, 1.7, -20), Vector3(68, 2.5, -20), 54.0, [], []],
	"cinema": ["centro", Vector3(4.2, 1.6, -57.0), Vector3(12, 2.8, -61.5), 60.0, [["Bento", Vector2(8.6, -58.4), 1.0, "Parado"], ["Nilda", Vector2(9.4, -59.0), 0.97, "Parado"], ["Tome", Vector2(10.3, -58.0), 1.02, "Chamar"], ["Bento", Vector2(11.4, -58.8), 0.94, "Parado"], ["Nilda", Vector2(7.6, -59.2), 0.92, "Chamar"]], []],
	"genesis": ["planicie", Vector3(1.0, 1.6, 34), Vector3(6.0, 1.4, 24.5), 52.0, [["Tome", Vector2(3.4, 27.6), 1.0, "Parado"], ["Bento", Vector2(4.6, 27.0), 0.98, "Pare"], ["Nilda", Vector2(7.8, 27.6), 0.97, "Parado"]], [["triceratops", Vector2(6.0, 23.4), 1.2, 0.9, "Morto", 0.1]]],
}

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Missoes.zerar()
	Caos.vazio = true
	var f: Array = GENTE[a[1]]
	var c: Node3D = {"campo": Campo, "cidade": Cidade, "centro": Centro, "planicie": Planicie}[f[0]].new()
	add_child(c)
	c.qualidade(1)
	for i in 4:
		await get_tree().physics_frame
	c.process_mode = Node.PROCESS_MODE_DISABLED
	c.davi.visible = false
	for v: Vulto in c.find_children("*", "Vulto", true, false):
		v.visible = false
	c._amb.volumetric_fog_enabled = false
	if f[0] == "campo":
		c._amb.background_mode = Environment.BG_COLOR
		c._amb.background_color = Color(0.72, 0.74, 0.76)
		c._amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		c._amb.ambient_light_color = Color(0.8, 0.82, 0.85)
		c._amb.ambient_light_energy = 0.9
		c._amb.fog_light_color = Color(0.6, 0.62, 0.64)
	c._amb.fog_density = 0.010 if a[1] != "rua" else 0.020
	var sol := DirectionalLight3D.new()
	sol.light_energy = 1.7
	sol.shadow_enabled = true
	add_child(sol)
	var de: Vector3 = f[1]
	var ate: Vector3 = f[2]
	var gente: Array = f[4].duplicate()
	var bichos: Array = f[5].duplicate()
	match a[1]:
		"ossada":
			var g := Transform3D(Basis(Vector3.UP, PI / 2 + 0.25), Vector3(Mundo.OSSADA.x, c.altura(Mundo.OSSADA.x, Mundo.OSSADA.y), Mundo.OSSADA.y))
			de = g * Vector3(-3.0, 2.0, 17.0)
			ate = g * Vector3(0.8, 1.6, 6.0)
			for q: Array in [["Caio", Vector3(0.9, 0, 12.3), 0.9], ["Nilda", Vector3(-0.3, 0, 12.8), 0.68]]:
				var w: Vector3 = g * (q[1] as Vector3)
				gente.append([q[0], Vector2(w.x, w.z), q[2], "Chamar" if q[0] == "Caio" else "Parado"])
		"lago":
			var m: Vector2 = Mundo.MARGEM
			var o: Vector2 = Mundo.LAGO
			var d := (o - m).normalized()
			de = Vector3(m.x, c.altura(m.x, m.y) + 2.2, m.y) + Vector3(d.x, 0, d.y) * 4.0
			var b := m + d * 17.0
			ate = Vector3(b.x, c.agua + 0.6, b.y)
			bichos.append(["spinosaurus", b, atan2(d.y, -d.x), 1.0, "Parado", 0.2, c.agua - 2.6])
		"escola":
			for i in 11:
				gente.append([["Caio", "Nilda", "Caio", "Bento"][i % 4], Vector2(63.0 + (i % 2) * 0.9, -23.0 + i * 0.55), (0.95 if i % 2 == 0 else 0.72) - 0.03 * (i % 3), "Parado"])
			gente.append(["Nilda", Vector2(63.6, -16.4), 1.0, "Parado"])
	if f[0] == "campo" and a[1] in ["trilha"]:
		de.y += c.altura(de.x, de.z)
		ate.y += c.altura(ate.x, ate.z)
	elif a[1] == "lia":
		de.y += c.altura(Mundo.MIRANTE.x, Mundo.MIRANTE.y) - 1.0
		ate.y += c.altura(Mundo.MIRANTE.x, Mundo.MIRANTE.y) - 1.0
	for q: Array in gente:
		var m := Kit.modelo(q[0])
		add_child(m)
		var y: float = c.altura(q[1].x, q[1].y)
		if a[1] == "lia":
			y += 2.5
		m.global_position = Vector3(q[1].x, y, q[1].y)
		m.scale = Vector3.ONE * q[2]
		m.look_at(Vector3(de.x, y, de.z), Vector3.UP, true)
		var an: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
		an.play(q[3])
		an.seek(0.5, true)
		an.pause()
	for q: Array in bichos:
		var m := Kit.modelo(q[0])
		add_child(m)
		m.global_position = Vector3(q[1].x, q[6] if q.size() > 6 else c.altura(q[1].x, q[1].y), q[1].y)
		m.rotation.y = q[2]
		m.scale = Vector3.ONE * q[3]
		if q[4] == "Morto":
			m.rotation.z = 1.42
			m.position.y += 0.9 * q[3]
		var an: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
		an.play(q[4])
		an.seek(q[5], true)
		an.pause()
	var cam := Camera3D.new()
	cam.fov = f[3]
	add_child(cam)
	cam.look_at_from_position(de, ate)
	cam.make_current()
	sol.look_at_from_position(de + Vector3(3, 9, 0) + (de - ate).normalized() * 3.0, ate)
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/v_%s.png" % [a[0], a[1]])
	get_tree().quit()
