class_name Regiao
extends Node3D
## Base das regioes do mundo: jogador, plantas, montanhas e animais.

const LUA := Vector3(-0.22, 0.42, -1.0)

signal legenda(texto: String, segundos: float)
signal cinema(ligado: bool)
signal terminou
signal viajar                    # entrar em um lugar que e outra cena
signal ver(o: Dictionary)         # abrir uma foto, um registro ou um desenho na tela

var predadores: Array[Predador] = []   # a depuracao desenha os sentidos deles
var davi: Davi
var bonde: Bonde                       # a estacao daqui, quando ha
var eventos := {}               # o que ja aconteceu; usado tambem pelos testes
var _rng := RandomNumberGenerator.new()
var _amb := Environment.new()
var _capim: Array[MultiMeshInstance3D] = []
var _lago_mat: ShaderMaterial
var _aneis: Array[Vector4] = []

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

## O que o mapa de papel desenha deste lugar: area, ruas, vias, agua, casas, marcas e saidas. Vazio: nao ha planta.
func folha() -> Dictionary:
	return {}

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
	if not has_method("sem_pedras"):
		Pedras.criar(self)

func _parede(centro: Vector3, tam: Vector3, giro := 0.0) -> StaticBody3D:
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	f.shape = b
	c.add_child(f)
	c.position = centro
	c.rotation.y = giro
	c.set_meta("invisivel", true)
	add_child(c)
	return c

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
			if malha in ["capim", "samambaia"] and Fauna.pisado(t.origin.x, t.origin.z):
				t = t.scaled_local(Vector3.ONE * 0.001)      # some sem mudar o sorteio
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

## Arbustos, galhos, tocos e folhas caidas: so enfeite, sem corpo. Tem sorteio proprio, para nao mexer em quem ja esta no lugar.
## quantos: malha -> [quantidade, menor, maior, cor, ate onde se ve]
func _miudezas(area: Rect2, livre: Callable, quantos: Dictionary) -> void:
	var guarda := _rng
	_rng = RandomNumberGenerator.new()
	_rng.seed = 5151
	var ocupado := {}                                 # nada nasce em cima do que se pega ou se usa
	for n: Node3D in get_tree().get_nodes_in_group("pegaveis") + get_tree().get_nodes_in_group("pontos"):
		var c := Vector2i((Vector2(n.global_position.x, n.global_position.z) / 1.6).floor())
		for k in 9:
			ocupado[c + Vector2i(k % 3 - 1, k / 3 - 1)] = true
	for nome: String in quantos:
		var q: Array = quantos[nome]
		var l_ := []
		for i in int(q[0]):
			var p := area.position + Vector2(_rng.randf(), _rng.randf()) * area.size
			var e := _rng.randf_range(q[1], q[2])
			if ocupado.has(Vector2i((p / 1.6).floor())) or not livre.call(p, nome):
				continue
			var t := _tr(p.x, p.y, e, 0.02)
			if nome.begins_with("arbusto"):                # nem todos do mesmo jeito: uns altos, outros espalhados
				t = t.scaled_local(Vector3(_rng.randf_range(0.8, 1.35), _rng.randf_range(0.7, 1.25), _rng.randf_range(0.8, 1.35)))
			l_.append(t)
		_espalhar(nome, l_, q[4], nome.begins_with("arbusto") or nome == "toco", q[3])
	_rng = guarda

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

## Abre algo para ver de perto. Falso se nao ha tela: quem chama mostra como legenda.
func mostrar(o: Dictionary) -> bool:
	if ver.get_connections().is_empty():
		return false
	ver.emit(o)
	return true

## Um registro de uma ou mais folhas. Cada folha e um texto, ou [texto, segundos].
## lado: -1 ergue a folha a esquerda e deixa ver o que esta atras dela.
func ler(titulo: String, folhas: Array, lado := 0.0) -> bool:
	return mostrar({"tipo": "texto", "lado": lado, "titulo": titulo, "folhas": folhas.map(func(f: Variant) -> String: return f[0] if f is Array else f)})

func _esperar(s: float) -> void:
	await get_tree().create_timer(s, false, true).timeout

## Lua, ceu e nevoa das cenas noturnas.
func _noite() -> void:
	var lua := DirectionalLight3D.new()
	lua.light_color = Color(0.62, 0.84, 0.88)
	lua.light_energy = 0.85
	lua.light_volumetric_fog_energy = 0.75
	lua.shadow_enabled = true
	lua.directional_shadow_max_distance = 110
	lua.shadow_blur = 1.6
	lua.look_at_from_position(LUA.normalized() * 50, Vector3.ZERO)
	add_child(lua)
	var ceu := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/ceu.gdshader")
	sm.set_shader_parameter("lua_dir", LUA)
	sm.set_shader_parameter("lua_tex", load("res://texturas/lua.png"))
	sm.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	ceu.sky_material = sm
	_amb.background_mode = Environment.BG_SKY
	_amb.sky = ceu
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.33, 0.45, 0.48)
	_amb.ambient_light_energy = 2.9
	_amb.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.tonemap_exposure = 1.3
	_amb.fog_enabled = true
	_amb.fog_light_color = Color(0.060, 0.125, 0.135)
	_amb.fog_density = 0.0115
	_amb.fog_sky_affect = 0.0
	_amb.fog_sun_scatter = 0.15
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_density = 0.011
	_amb.volumetric_fog_albedo = Color(0.50, 0.72, 0.74)
	_amb.volumetric_fog_emission = Color(0.012, 0.026, 0.028)
	_amb.volumetric_fog_emission_energy = 1.0
	_amb.volumetric_fog_anisotropy = 0.55
	_amb.volumetric_fog_length = 110
	_amb.volumetric_fog_sky_affect = 0.15
	_amb.ssao_radius = 1.2
	_amb.ssao_intensity = 2.6
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.55
	_amb.adjustment_enabled = true
	_amb.adjustment_saturation = 0.82
	_amb.adjustment_contrast = 1.12
	var we := WorldEnvironment.new()
	we.environment = _amb
	add_child(we)
	_volume_nevoa(Vector3(530, 26, 230), Vector3(0, 9, 0), 0.090, 3.6, -0.5, Color(0.50, 0.80, 0.80))

func _chao() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/chao_mata.gdshader")
	for q: String in ["folhico", "mato"]:
		m.set_shader_parameter({"folhico": "folhas", "mato": "terra"}[q], load("res://texturas/%s.png" % q))
		m.set_shader_parameter({"folhico": "folhas_n", "mato": "terra_n"}[q], load("res://texturas/%s_n.png" % q))
	m.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	return m

func _criar_agua() -> void:
	_lago_mat = ShaderMaterial.new()
	_lago_mat.shader = load("res://scripts/lago.gdshader")
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 6
	nt.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.014
	nt.noise = fn
	_lago_mat.set_shader_parameter("ondas", nt)
	for i in 12:
		_aneis.append(Vector4.ZERO)
	_lago_mat.set_shader_parameter("aneis", _aneis)

## Abre um anel na agua.
func onda(p: Vector3, forca: float) -> void:
	_aneis.push_back(Vector4(p.x, p.z, Time.get_ticks_msec() / 1000.0, forca))
	if _aneis.size() > 12:
		_aneis.pop_front()
	_lago_mat.set_shader_parameter("aneis", _aneis)
