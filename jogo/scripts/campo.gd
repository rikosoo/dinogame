class_name Campo
extends Node3D
## Noite na Floresta dos Sussurros: mata, campo com nevoa, charco de arvores mortas e a torre.
## O jogador caminha de z = +92 ate z = -92.

signal legenda(texto: String, segundos: float)
signal terminou

const LIM := 104.0
const LUA := Vector3(-0.22, 0.42, -1.0)

var davi: Davi
var eventos := {}               # usado tambem pelos testes
var torre := Vector3.ZERO
var _r1 := FastNoiseLite.new()
var _r2 := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _amb: Environment
var _insetos: AudioStreamPlayer
var _calado := 0.0
var _capim: Array[MultiMeshInstance3D] = []
var _raptores: Array[Vulto] = []
var _rapt_prox := 6.0
var _rapt_olhado := 0.0
var _rapt_ativo: Vulto
var _rex: Vulto
var _ptero: Vulto
var _lampada: OmniLight3D
var _fog: FogVolume
var _troncos: Array[Vector2] = []

func trilha(z: float) -> float:
	return sin(z * 0.045) * 9.0 + sin(z * 0.11 + 1.0) * 2.5

func altura(x: float, z: float) -> float:
	var h := _r1.get_noise_2d(x, z) * 5.0 + _r2.get_noise_2d(x, z) * 0.5
	var campo := smoothstep(-12.0, 4.0, z) * (1.0 - smoothstep(36.0, 50.0, z))
	h = lerpf(h, h * 0.35 - 0.9, campo)
	h -= 1.6 * smoothstep(-52.0, -40.0, z) * (1.0 - smoothstep(-22.0, -12.0, z))      # charco
	h += 7.0 * smoothstep(-58.0, -90.0, z)                                              # colina da torre
	var d := absf(x - trilha(z))
	h = lerpf(h - 0.18, h, smoothstep(0.6, 2.4, d))
	h += pow(maxf(0.0, maxf(absf(x), z) - 88.0) / 16.0, 2.0) * 9.0                     # encosta que fecha o mapa
	h -= 14.0 * smoothstep(-89.0, -101.0, z)                                            # atras da torre, o barranco para o vale
	return h

func piso(p: Vector3) -> Array:
	if absf(p.x - trilha(p.z)) < 1.5:
		return ["Trilha", 1.0]
	if p.z < -16 and p.z > -50:
		return ["Lama", 0.7]
	if p.z < 44 and p.z > -8:
		return ["Capim", 0.9]
	return ["Folhas secas", 1.5]

func _ready() -> void:
	_rng.seed = 11
	_r1.seed = 4
	_r1.frequency = 0.012
	_r2.seed = 9
	_r2.frequency = 0.11
	_luz()
	_terreno()
	_montanhas()
	_mata()
	_torre_radio()
	davi = Davi.new()
	davi.cam = CameraJogador.new()
	davi.cam.dono = davi
	davi.position = Vector3(trilha(92), altura(trilha(92), 92) + 0.05, 92)
	davi.ler_piso = piso
	add_child(davi)
	add_child(davi.cam)
	davi.cam.make_current()
	davi.cam.yaw = atan2(trilha(92) - trilha(82), 10.0)
	davi.rotation.y = davi.cam.yaw
	davi.reset_physics_interpolation()
	_insetos = Kit.fonte(self, "insetos_loop", -17)
	_insetos.play()
	Kit.fonte(self, "vento_loop", -13).play()
	_animais()
	Ruido.ouvido.connect(_ouvir)

func _luz() -> void:
	var lua := DirectionalLight3D.new()
	lua.light_color = Color(0.62, 0.84, 0.88)
	lua.light_energy = 0.6
	lua.light_volumetric_fog_energy = 0.75
	lua.shadow_enabled = true
	lua.directional_shadow_max_distance = 110
	lua.shadow_blur = 1.6
	lua.look_at_from_position(LUA.normalized() * 50, Vector3.ZERO)
	add_child(lua)
	_amb = Environment.new()
	var ceu := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/ceu.gdshader")
	sm.set_shader_parameter("lua_dir", LUA)
	ceu.sky_material = sm
	_amb.background_mode = Environment.BG_SKY
	_amb.sky = ceu
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.30, 0.46, 0.50)
	_amb.ambient_light_energy = 1.7
	_amb.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.tonemap_exposure = 1.3
	_amb.fog_enabled = true
	_amb.fog_light_color = Color(0.060, 0.125, 0.135)
	_amb.fog_density = 0.0085
	_amb.fog_sky_affect = 0.0
	_amb.fog_sun_scatter = 0.15
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_density = 0.008
	_amb.volumetric_fog_albedo = Color(0.50, 0.72, 0.74)
	_amb.volumetric_fog_emission = Color(0.012, 0.026, 0.028)
	_amb.volumetric_fog_emission_energy = 1.0
	_amb.volumetric_fog_anisotropy = 0.55
	_amb.volumetric_fog_length = 110
	_amb.volumetric_fog_sky_affect = 0.15
	_amb.ssao_radius = 1.2
	_amb.ssao_intensity = 3.5
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.55
	_amb.adjustment_enabled = true
	_amb.adjustment_saturation = 0.82
	_amb.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = _amb
	add_child(we)
	_fog = FogVolume.new()
	_fog.size = Vector3(230, 26, 230)
	_fog.position.y = 9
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
	_fog.material = fm
	add_child(_fog)

func qualidade(n: int) -> void:
	_amb.volumetric_fog_enabled = n > 0
	_amb.ssao_enabled = n == 2
	_amb.fog_density = 0.0085 if n > 0 else 0.022
	for c in _capim:
		c.visibility_range_end = [22.0, 38.0, 55.0][n]

func _terreno() -> void:
	var passo := 1.6
	var n := int(LIM * 2 / passo)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			var x := -LIM + i * passo
			var z := -LIM + j * passo
			var t := 1.0 - smoothstep(0.7, 2.2, absf(x - trilha(z)) + _r2.get_noise_2d(x * 4, z * 4))
			st.set_color(Color(0.62, 0.72, 0.62).lerp(Color(1.5, 1.28, 1.05), t))
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, altura(x, z), z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for k in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(k)
	st.generate_normals()
	var m := Kit.material("mato").duplicate()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.75
	m.normal_scale = 0.45
	m.uv1_scale = Vector3.ONE * 0.3
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	add_child(mi)
	mi.create_trimesh_collision()
	var vale := MeshInstance3D.new()      # o vale la embaixo, onde a manada passa
	var pl := PlaneMesh.new()
	pl.size = Vector2(700, 260)
	pl.material = m
	vale.mesh = pl
	vale.position = Vector3(0, 1.5, -230)
	add_child(vale)
	_estacas()
	for q in [[Vector3(98, 20, 0), Vector3(1, 80, 220)], [Vector3(-98, 20, 0), Vector3(1, 80, 220)], [Vector3(0, 20, 98), Vector3(220, 80, 1)], [Vector3(0, 20, -98), Vector3(220, 80, 1)]]:
		var c := StaticBody3D.new()
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = q[1]
		f.shape = b
		c.add_child(f)
		c.position = q[0]
		add_child(c)

## Estacas da Genesis: marcam a trilha com uma luz fraca.
func _estacas() -> void:
	for i in 9:
		var z := 84.0 - i * 20.5
		if z < 44 and z > -8:
			continue            # no campo aberto elas sumiram
		var x := trilha(z) + (1.7 if i % 2 == 0 else -1.7)
		var y := altura(x, z)
		Kit.caixa(self, Vector3(x, y + 0.45, z), Vector3(0.07, 1.1, 0.07), "metal").rotation = Vector3(0.06, i, 0.08)
		var b := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.035
		s.height = 0.07
		s.material = Kit.material("brilho")
		b.mesh = s
		b.position = Vector3(x, y + 1.05, z)
		add_child(b)
		var l := OmniLight3D.new()
		l.position = b.position
		l.light_color = Color(1, 0.72, 0.38)
		l.light_energy = 0.7
		l.omni_range = 4.5
		add_child(l)

## Tres cordilheiras em anel, cada vez mais altas e mais apagadas.
func _montanhas() -> void:
	var rn := FastNoiseLite.new()
	rn.seed = 21
	rn.frequency = 0.9
	rn.fractal_octaves = 6
	for k in 3:
		var raio: float = [330.0, 560.0, 900.0][k]
		var alt: float = [62.0, 125.0, 235.0][k]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 420
		for i in n + 1:
			var a := TAU * i / n
			var h := alt * (0.42 + 0.95 * absf(rn.get_noise_3d(cos(a) * 1.7, sin(a) * 1.7, k * 7.0)) + 0.35 * rn.get_noise_3d(cos(a) * 6, sin(a) * 6, k * 3.0))
			for y in [-40.0, h]:
				st.set_color(Color(k / 2.0, 0, 0))
				st.add_vertex(Vector3(cos(a) * raio, y, sin(a) * raio))
		for i in n:
			for q in [0, 1, 2, 1, 3, 2]:
				st.add_index(i * 2 + q)
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/montanha.gdshader")
		m.set_shader_parameter("nevoa", Color(0.075, 0.185, 0.195))
		m.set_shader_parameter("rocha", Color(0.030, 0.068, 0.078))
		m.set_shader_parameter("base", [8.0, 20.0, 45.0][k])
		m.set_shader_parameter("topo", alt * 0.95)
		st.set_material(m)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _espalhar(malha: String, lista: Array, fim := 0.0, sombra := true) -> void:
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
			mm.set_instance_color(i, Color(v * _rng.randf_range(0.9, 1.15), v, v * 0.95))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = centro
		if not sombra:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if fim > 0:
			mi.visibility_range_end = fim
			mi.visibility_range_end_margin = 6
			_capim.append(mi)
		add_child(mi)

func _tr(x: float, z: float, esc: float, afunda := 0.0, tomba := 0.0) -> Transform3D:
	var b := Basis.from_euler(Vector3(_rng.randf_range(-tomba, tomba), _rng.randf() * TAU, _rng.randf_range(-tomba, tomba))).scaled(Vector3.ONE * esc)
	return Transform3D(b, Vector3(x, altura(x, z) - afunda, z))

func _mata() -> void:
	var arv := {"arvore1": [], "arvore2": [], "arvore3": []}
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var tenta := 0
	while tenta < 5200:
		tenta += 1
		var x := _rng.randf_range(-100, 100)
		var z := _rng.randf_range(-100, 100)
		var d := absf(x - trilha(z))
		var campo := z < 45 and z > -9
		var charco := z <= -9 and z > -56
		var chance := 0.5
		if campo:
			chance = 0.42 if absf(x) > 58 else 0.004
		elif charco:
			chance = 0.20
		elif z <= -56:
			chance = 0.06 if absf(x - torre_x()) < 26 else 0.35
		if d < 2.6 or _rng.randf() > chance or Vector2(x - torre_x(), z + 84).length() < 9:
			continue
		var ok := true
		for q in _troncos:
			if q.distance_squared_to(Vector2(x, z)) < (7.0 if not charco else 11.0):
				ok = false
				break
		if not ok:
			continue
		_troncos.append(Vector2(x, z))
		var tipo: String = "arvore3" if charco or _rng.randf() < 0.12 else ["arvore1", "arvore2"][_rng.randi() % 2]
		var e := _rng.randf_range(0.8, 1.3)
		arv[tipo].append(_tr(x, z, e, 0.1, 0.05))
		if d < 45:
			var f := CollisionShape3D.new()
			var c := CylinderShape3D.new()
			c.radius = 0.30 * e
			c.height = 5
			f.shape = c
			f.position = Vector3(x, altura(x, z) + 2, z)
			corpo.add_child(f)
	for a in arv:
		_espalhar(a, arv[a])
	var sam := []
	var cap := []
	for i in 6500:
		var x := _rng.randf_range(-75, 75)
		var z := _rng.randf_range(-97, 97)
		var d := absf(x - trilha(z))
		var campo := z < 44 and z > -8
		if d < 1.7 or (campo and _rng.randf() > 0.10) or _r1.get_noise_2d(x * 5, z * 5) < -0.12:
			continue
		sam.append(_tr(x, z, _rng.randf_range(0.7, 1.75) * (1.15 if d < 5 else 1.0), 0.04, 0.15))
	for i in 30000:
		var x := _rng.randf_range(-62, 62)
		var z := _rng.randf_range(-97, 97)
		var d := absf(x - trilha(z))
		var campo := z < 48 and z > -12
		if d < 1.1 or (not campo and _rng.randf() > 0.22):
			continue
		cap.append(_tr(x, z, _rng.randf_range(0.8, 1.6) * (1.25 if campo and d > 3 else 0.8)))
	_espalhar("samambaia", sam, 60.0, false)
	_espalhar("capim", cap, 38.0, false)
	for nome in ["pedra1", "pedra2"]:
		var l := []
		for i in (70 if nome == "pedra1" else 34):
			var x := _rng.randf_range(-60, 60)
			var z := _rng.randf_range(-95, 95)
			if absf(x - trilha(z)) < 3.4 or Vector2(x - torre_x(), z + 84).length() < 6:
				continue
			var t := _tr(x, z, _rng.randf_range(0.5, 1.5), 0.1, 0.3)
			l.append(t)
			var f := CollisionShape3D.new()
			f.shape = Kit.malha(nome).create_convex_shape(true, true)
			f.transform = t
			corpo.add_child(f)
		_espalhar(nome, l)
	var tr := []
	for q in [[4.6, 74.0], [-5.4, 58.0], [5.0, -24.0], [-5.8, -37.0], [6.2, -47.0]]:
		var x: float = trilha(q[1]) + q[0]
		var t := _tr(x, q[1], 1.0, 0.05)
		t.basis = Basis(Vector3.UP, atan2(1.0, 0.45) + q[0] * 0.05)
		tr.append(t)
		var f := CollisionShape3D.new()
		var c := BoxShape3D.new()
		c.size = Vector3(7, 0.62, 0.62)
		f.shape = c
		f.transform = t.translated_local(Vector3(0, 0.32, 0))
		corpo.add_child(f)
	_espalhar("tronco", tr)

func torre_x() -> float:
	return trilha(-84.0) + 5.0

func _torre_radio() -> void:
	torre = Vector3(torre_x(), altura(torre_x(), -84), -84)
	var t := Kit.modelo("torre")
	t.position = torre
	add_child(t)
	_lampada = OmniLight3D.new()
	_lampada.light_color = Color(1, 0.08, 0.04)
	_lampada.omni_range = 30
	_lampada.light_volumetric_fog_energy = 5
	_lampada.position = torre + Vector3.UP * 28
	add_child(_lampada)
	Kit.caixa(self, torre + Vector3(0, 0.55, 1.3), Vector3(0.9, 1.3, 0.5), "metal", "Metal", 1.8)
	Kit.caixa(self, torre + Vector3(0, -0.2, 0), Vector3(3.4, 0.6, 3.8), "concreto", "Concreto", 1.1)
	var l := OmniLight3D.new()
	l.position = torre + Vector3(0, 1.0, 1.75)
	l.light_color = Color(1, 0.65, 0.3)
	l.omni_range = 5
	l.light_energy = 1.2
	add_child(l)

func _novo(especie: String, p: Vector3, escala := 1.0) -> Vulto:
	var v := Vulto.new()
	add_child(v)
	v.iniciar(especie, altura, davi.cam, escala)
	v.colocar(p)
	return v

func _animais() -> void:
	for i in 2:
		_raptores.append(_novo("deinonychus", Vector3(60 + i * 3, 0, 80), 1.3))
		_raptores[i].visible = false
	_rex = _novo("trex", Vector3(-66, 0, 4))
	_rex.visible = false
	_ptero = _novo("quetzalcoatlus", Vector3(trilha(-36) - 5.5, 0, -36.5), 1.12)
	_ptero.rotation.y = -0.9
	# manada que passa atras da torre, em fila
	for i in 4:
		var esc: float = [1.0, 0.92, 0.45, 1.05][i]
		var b := _novo("brachiosaurus", Vector3(-88 - i * 15.0 + (5.0 if i == 2 else 0.0), 0, -122 - i % 2 * 9.0), esc)
		b.altura = func(_x: float, _z: float) -> float: return 1.5
		b.colocar(b.global_position, b.global_position + Vector3.RIGHT)
		b.visible = false
		b.set_meta("manada", true)

func _process(dt: float) -> void:
	_lampada.light_energy = 9.0 if fmod(Time.get_ticks_msec() / 1000.0, 2.4) < 0.55 else 0.0
	_calado = maxf(0.0, _calado - dt)
	_insetos.volume_db = move_toward(_insetos.volume_db, -60.0 if _calado > 0 else -17.0, dt * (60.0 if _calado > 0 else 9.0))

func _physics_process(dt: float) -> void:
	var p := davi.global_position
	_espreitar(dt, p)
	if p.z < 47 and not eventos.has("rex"):
		eventos["rex"] = "espera"
		_cena_rex()
	if _ptero.distancia(p) < 13 and not eventos.has("ptero"):
		eventos["ptero"] = "viu"
		_cena_ptero()
	if p.z < -52 and not eventos.has("manada"):
		eventos["manada"] = "passando"
		_cena_manada()
	if Vector2(p.x - torre.x, p.z - torre.z).length() < 5.0 and not eventos.has("torre"):
		eventos["torre"] = "ouviu"
		_cena_torre()

# ---------- Deinonychus: aparecem entre as arvores e somem quando encarados ----------
func _espreitar(dt: float, p: Vector3) -> void:
	if _rapt_ativo:
		var r := _rapt_ativo
		if r.destino != Vector3.INF:
			return
		var olho := davi.cam.global_position
		var dir := (r.global_position + Vector3.UP - olho).normalized()
		var encarando := -davi.cam.global_basis.z.dot(dir) > 0.975
		_rapt_olhado += dt if encarando else -dt * 0.3
		_rapt_olhado = maxf(0.0, _rapt_olhado)
		_rapt_prox -= dt
		if _rapt_olhado > 1.6 or r.distancia(p) < 11 or _rapt_prox < 0:
			_fugir_raptor(r, p, encarando)
		return
	_rapt_prox -= dt
	if _rapt_prox > 0 or p.z < 50:
		return
	# escolhe um lugar a frente, fora da trilha
	var alvo := Vector3.ZERO
	for i in 14:
		var z := maxf(38.0, p.z - _rng.randf_range(12, 19))
		alvo = Vector3(trilha(z) + (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(0.2, 2.4), 0, z)
		if _a_vista(alvo):
			break
	_rapt_ativo = _raptores[0]
	_rapt_ativo.visible = true
	_rapt_ativo.colocar(alvo, p)
	_rapt_olhado = 0
	_rapt_prox = 14
	eventos["raptor"] = eventos.get("raptor", 0) + 1

## Sem tronco nem pedra entre a camera e o lugar.
func _a_vista(alvo: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(davi.cam.global_position, Vector3(alvo.x, altura(alvo.x, alvo.z) + 1.1, alvo.z), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _fugir_raptor(r: Vulto, p: Vector3, visto: bool) -> void:
	_rapt_prox = 99
	_rapt_olhado = -99
	if visto:
		await r.agir("Alerta", "assobio", 2)
	r.falar("rosnado", 0)
	var fora := (r.global_position - p) * Vector3(1, 0, 1)
	r.ir(r.global_position + Vector3(signf(r.global_position.x - trilha(r.global_position.z)) * 38, 0, 0) + fora.normalized() * 6, 6.5)
	await r.chegou
	r.visible = false
	_rapt_ativo = null
	_rapt_prox = _rng.randf_range(9, 17)

func _ouvir(pos: Vector3, alcance: float) -> void:
	# correr na mata: um segundo animal atravessa a trilha na frente
	if alcance > 13 and pos.z > 58 and pos.z < 84 and not eventos.has("cruzou"):
		eventos["cruzou"] = true
		var r := _raptores[1]
		var z := pos.z - 15
		r.visible = true
		r.colocar(Vector3(trilha(z) - 24, 0, z), Vector3(trilha(z), 0, z))
		r.falar("assobio", 3)
		r.ir(Vector3(trilha(z) + 34, 0, z - 6), 8.5)
		await r.chegou
		r.visible = false
	if eventos.get("rex", "") == "passando" and _rex.distancia(pos) < alcance * 4.5:
		eventos["rex"] = "ouviu"

# ---------- T. rex: o silencio vem antes ----------
func _cena_rex() -> void:
	_calado = 45
	await _esperar(3.5)
	var som := Kit.fonte3d(self, 160, 4)
	for i in 4:                      # so pisadas, sem nada visivel
		som.global_position = Vector3(-70 + i * 5, 2, 8)
		som.stream = Kit.som("pisada")
		som.play()
		davi.cam.tremor = maxf(davi.cam.tremor, 0.35 + i * 0.12)
		await _esperar(1.15)
	som.queue_free()
	var z := clampf(davi.global_position.z - 27, -4, 24)
	_rex.colocar(Vector3(-44, 0, z - 3), Vector3(0, 0, z))
	_rex.visible = true
	eventos["rex"] = "passando"
	_rex.ir(Vector3(trilha(z) - 3, 0, z), 3.3)
	while _rex.destino != Vector3.INF and eventos["rex"] == "passando":
		await get_tree().physics_frame
	if eventos["rex"] == "ouviu":    # ouviu voce: para, vira e ruge
		var alvo := davi.global_position
		_rex.ir(_rex.global_position + (alvo - _rex.global_position).normalized() * 5, 2.2)
		await _rex.chegou
		davi.cam.tremor = 1.3
		await _rex.agir("Rugir", "rugido", 12)
		eventos["rex"] = "rugiu"
		legenda.emit("Ele ouviu você.", 4)
	else:
		_rex.parar()
		await _esperar(5)
		eventos["rex"] = "silencio"
	_rex.ir(Vector3(62, 0, z - 14), 3.3)
	await _rex.chegou
	_rex.visible = false
	_calado = 0
	eventos["rex_saiu"] = true

func _cena_ptero() -> void:
	_calado = 9
	await _ptero.agir("Alerta", "matraca", 2)
	await _esperar(1.2)
	_ptero.ir(Vector3(trilha(-36) - 46, 0, -48), 2.6)
	await _ptero.chegou
	_ptero.visible = false
	eventos["ptero"] = "saiu"

func _cena_manada() -> void:
	var m := get_children().filter(func(n: Node) -> bool: return n.has_meta("manada"))
	for b: Vulto in m:
		b.visible = true
		b.ir(b.global_position + Vector3(210, 0, 0), 1.7)
	await _esperar(5)
	m[0].falar("canto_gigante", 14)
	await _esperar(11)
	m[3].falar("canto_gigante", 12)

func _cena_torre() -> void:
	await _esperar(1.2)
	var r := Kit.fonte3d(self, 30, 6)
	r.global_position = torre + Vector3(0, 1, 1.5)
	r.stream = Kit.som("radio_lia")
	r.play()
	legenda.emit("[rádio] — Davi. Eu estou aqui embaixo. Vem me buscar.", 6)
	await _esperar(8)
	r.play()                         # identica, ate a respiracao
	legenda.emit("[rádio] — Davi. Eu estou aqui embaixo. Vem me buscar.", 6)
	await _esperar(7)
	eventos["fim"] = true
	terminou.emit()

func _esperar(s: float) -> void:
	await get_tree().create_timer(s, false, true).timeout
