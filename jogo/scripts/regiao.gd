class_name Regiao
extends Node3D
## Base das regioes do mundo: jogador, plantas, montanhas e animais.

signal legenda(texto: String, segundos: float)
signal cinema(ligado: bool)
signal terminou
signal viajar                    # entrar em um lugar que e outra cena

var predadores: Array[Predador] = []   # a depuracao desenha os sentidos deles
var davi: Davi
var eventos := {}               # o que ja aconteceu; usado tambem pelos testes
var _rng := RandomNumberGenerator.new()
var _amb := Environment.new()
var _capim: Array[MultiMeshInstance3D] = []

## Volta ao ultimo ponto seguro depois de uma morte.
func renascer() -> void:
	pass

## Ponto seguro: a mochila e as coisas pegas ficam registradas.
func guardar() -> void:
	Mochila.guardar()
	for p: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if p.pego:
			p.queue_free()
		p.solto = false

func _devolver() -> void:
	Mochila.restaurar()
	for p: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if p.solto:
			p.queue_free()
		elif p.pego:
			p.voltar()
	for f in get_tree().get_nodes_in_group("fogo"):
		f.queue_free()

func altura(_x: float, _z: float) -> float:
	return 0.0

func piso(_p: Vector3) -> Array:
	return ["Terra", 1.0]

func qualidade(_n: int) -> void:
	pass

func _criar_davi(p: Vector2, yaw: float) -> void:
	davi = Davi.new()
	davi.cam = CameraJogador.new()
	davi.cam.dono = davi
	davi.position = Vector3(p.x, altura(p.x, p.y) + 0.05, p.y)
	davi.rotation.y = yaw
	davi.ler_piso = piso
	add_child(davi)
	add_child(davi.cam)
	davi.cam.make_current()
	davi.reset_physics_interpolation()

func _parede(centro: Vector3, tam: Vector3, giro := 0.0) -> void:
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	f.shape = b
	c.add_child(f)
	c.position = centro
	c.rotation.y = giro
	add_child(c)

## Cordilheiras em anel: cada item e [raio, altura, altura da nevoa]. As mais longe ficam mais apagadas.
func _montanhas(lista: Array, nevoa: Color, rocha: Color, semente := 21) -> Array[ShaderMaterial]:
	var rn := FastNoiseLite.new()
	rn.seed = semente
	rn.frequency = 0.9
	rn.fractal_octaves = 6
	var saida: Array[ShaderMaterial] = []
	for k in lista.size():
		var raio: float = lista[k][0]
		var alt: float = lista[k][1]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 420
		for i in n + 1:
			var a := TAU * i / n
			var h := alt * (0.42 + 0.95 * absf(rn.get_noise_3d(cos(a) * 1.7, sin(a) * 1.7, k * 7.0)) + 0.35 * rn.get_noise_3d(cos(a) * 6, sin(a) * 6, k * 3.0))
			for y in [-40.0, h]:
				st.set_color(Color(k / maxf(1, lista.size() - 1), 0, 0))
				st.add_vertex(Vector3(cos(a) * raio, y, sin(a) * raio))
		for i in n:
			for q in [0, 1, 2, 1, 3, 2]:
				st.add_index(i * 2 + q)
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/montanha.gdshader")
		m.set_shader_parameter("nevoa", nevoa)
		m.set_shader_parameter("rocha", rocha)
		m.set_shader_parameter("base", lista[k][2])
		m.set_shader_parameter("topo", alt * 0.95)
		st.set_material(m)
		saida.append(m)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	return saida

func _espalhar(malha: String, lista: Array, fim := 0.0, sombra := true, cor := Color.WHITE) -> void:
	# divide em blocos de 34 m para a Godot descartar o que esta fora da tela
	var blocos := {}
	for t: Transform3D in lista:
		var c := Vector2i(int(floorf(t.origin.x / 34.0)), int(floorf(t.origin.z / 34.0)))
		if not blocos.has(c):
			blocos[c] = []
		blocos[c].append(t)
	for c: Vector2i in blocos:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Kit.malha(malha)
		mm.instance_count = blocos[c].size()
		var centro := Vector3(c.x * 34.0 + 17.0, 0, c.y * 34.0 + 17.0)
		for i in blocos[c].size():
			var t: Transform3D = blocos[c][i]
			t.origin -= centro
			mm.set_instance_transform(i, t)
			var v := _rng.randf_range(0.65, 1.2)
			mm.set_instance_color(i, Color(v * _rng.randf_range(0.9, 1.15), v, v * 0.95) * cor)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = centro
		if not sombra:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if fim > 0:
			mi.visibility_range_end = fim
			mi.visibility_range_end_margin = 6
			mi.set_meta("fim", fim)
			_capim.append(mi)
		add_child(mi)

func _tr(x: float, z: float, esc: float, afunda := 0.0, tomba := 0.0) -> Transform3D:
	var b := Basis.from_euler(Vector3(_rng.randf_range(-tomba, tomba), _rng.randf() * TAU, _rng.randf_range(-tomba, tomba))).scaled(Vector3.ONE * esc)
	return Transform3D(b, Vector3(x, altura(x, z) - afunda, z))

func _tronco_fisico(corpo: StaticBody3D, x: float, z: float, e: float) -> void:
	var f := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 0.30 * e
	c.height = 5
	f.shape = c
	f.position = Vector3(x, altura(x, z) + 2, z)
	corpo.add_child(f)

func _novo(especie: String, p: Vector3, escala := 1.0, v := Vulto.new()) -> Vulto:
	add_child(v)
	v.iniciar(especie, altura, davi.cam, escala)
	v.colocar(p)
	return v

func _volume_nevoa(tam: Vector3, centro: Vector3, densidade: float, alto: float, base: float, cor: Color) -> ShaderMaterial:
	var fog := FogVolume.new()
	fog.size = tam
	fog.position = centro
	var fm := ShaderMaterial.new()
	fm.shader = load("res://scripts/nevoa.gdshader")
	var nt := NoiseTexture3D.new()
	nt.width = 64
	nt.height = 32
	nt.depth = 64
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.035
	nt.noise = fn
	fm.set_shader_parameter("ruido", nt)
	fm.set_shader_parameter("densidade", densidade)
	fm.set_shader_parameter("altura", alto)
	fm.set_shader_parameter("base", base)
	fm.set_shader_parameter("cor", cor)
	fog.material = fm
	add_child(fog)
	return fm

func _esperar(s: float) -> void:
	await get_tree().create_timer(s, false, true).timeout
