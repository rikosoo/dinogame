class_name Restos
extends Object
## O que ficou de quem morreu aqui: sangue, rastros, corpos e carcacas. So visual.

static var _mancha: NoiseTexture2D

static func _ruido() -> NoiseTexture2D:
	if not _mancha:
		_mancha = NoiseTexture2D.new()
		_mancha.width = 256
		_mancha.height = 256
		_mancha.seamless = true
		_mancha.generate_mipmaps = true
		var n := FastNoiseLite.new()
		n.seed = 9
		n.frequency = 0.022
		_mancha.noise = n
	return _mancha

static func sangue(pai: Node3D, p: Vector3, tam: float, giro := 0.0, forca := 1.0, forma := 1.0) -> Decal:
	var d := Decal.new()
	d.texture_albedo = load("res://texturas/sangue.png")
	d.size = Vector3(tam, 1.4, tam * forma)
	d.position = p
	d.rotation.y = giro
	d.modulate = Color(1.5, 0.62, 0.52, clampf(forca, 0.0, 1.0))
	d.albedo_mix = 1.0
	d.cull_mask = 1
	d.distance_fade_enabled = true
	d.distance_fade_begin = 45
	d.distance_fade_length = 12
	pai.add_child(d)
	return d

## Alguem foi arrastado, ou andou sangrando, pelos pontos dados. chao: (x, z) -> altura.
static func rastro(pai: Node3D, pontos: Array, chao: Callable, tam := 0.8, passo := 0.7) -> void:
	var k := 0
	for i in pontos.size() - 1:
		var a: Vector2 = pontos[i]
		var b: Vector2 = pontos[i + 1]
		var n := maxi(1, int(a.distance_to(b) / passo))
		for j in n:
			var q := a.lerp(b, float(j) / n)
			var lado := (b - a).orthogonal().normalized() * 0.14 * sin(k * 2.3)
			q += lado
			sangue(pai, Vector3(q.x, chao.call(q.x, q.y), q.y), tam * (0.65 + 0.35 * absf(sin(k * 1.7))), atan2(a.x - b.x, a.y - b.y), 0.9, 1.9)
			k += 1

## Um pesquisador, vinte anos depois: jaleco encardido, pele seca, sangue velho.
static func corpo(pai: Node3D, p: Vector3, giro := 0.0, quem := "Bento", jaleco := true, sentado := false) -> Node3D:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = giro
	pai.add_child(n)
	var m := Kit.modelo(quem)
	n.add_child(m)
	var a: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	var nome := "Sentada" if sentado and a.has_animation("Sentada") else "Cair"
	a.play(nome)
	a.seek(a.get_animation(nome).length - 0.02, true)
	a.pause()
	var pele := StandardMaterial3D.new()
	pele.albedo_color = Color(0.17, 0.125, 0.09)
	pele.roughness = 0.95
	var pano := StandardMaterial3D.new()
	pano.albedo_color = Color(0.46, 0.44, 0.38) if jaleco else Color(0.16, 0.17, 0.13)
	pano.roughness = 1.0
	var ferida := ShaderMaterial.new()              # a mesma mancha da roupa de Davi, ja seca
	ferida.shader = load("res://scripts/sangue_roupa.gdshader")
	ferida.set_shader_parameter("ruido", _ruido())
	ferida.set_shader_parameter("quanto", 0.9)
	ferida.set_shader_parameter("seco", 0.6)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 4                                   # a poca no chao nao pinta o corpo
		mi.material_overlay = ferida
		for i in mi.mesh.get_surface_count():
			var q := mi.mesh.surface_get_material(i).resource_name
			if "pele" in q or "labio" in q:
				mi.set_surface_override_material(i, pele)
			elif "roupa" in q or "manto" in q or "camisa" in q or "jaqueta" in q:
				mi.set_surface_override_material(i, pano)
	if nome == "Sentada":                           # morreu sentado num caixote
		var c := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.50, 0.44, 0.44)
		b.material = Sala.velho("madeira")
		c.mesh = b
		c.position = Vector3(0, 0.22, -0.12)
		c.rotation.y = 0.15
		n.add_child(c)
	sangue(n, Vector3(0, 0.3, 0.3 if sentado else 0.7), 2.2, giro * 3.0)
	return n
