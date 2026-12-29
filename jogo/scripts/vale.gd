class_name Vale
extends Regiao
## Vale dos Gigantes ao nascer do sol. Sem objetivo, sem perigo: a cena acaba quando o jogador vai embora.

const X := 172.0
const Z0 := 146.0
const Z1 := -334.0
const PASSO := 2.4
const TOPO := 30.0
const AGUA := -0.6
const MIRANTE := Vector3(-6, TOPO, 87)
const FIM_Z := -140.0
const FUMACA := Vector2(12, -211)       # a aldeia, vista de longe

var rebanhos: Array[Pasto] = []
var cobras: Cobras
var sol_nasceu := 0.0           # 0..1
var caminho: Array[Vector3] = []
var manada: Array[Vulto] = []
var marcha: Array[Vulto] = []             # os que cruzam o vale quando o sol nasce
var marcado: Vulto            # o gigante solto na floresta
var filhote: Vulto
var mae: Vulto
var chifres: Chifres
var norte := -168.0             # onde o vale acaba; a aldeia (Aldeia) vai mais longe
var bravos := false             # se os Triceratops investem
var _nx := 0
var _nz := 0
var _grade := PackedFloat32Array()
var _r := FastNoiseLite.new()
var _rf := FastNoiseLite.new()
var _sol := DirectionalLight3D.new()
var _ceu := ShaderMaterial.new()
var _nevoa: ShaderMaterial
var _serras: Array[ShaderMaterial] = []
var _musica: AudioStreamPlayer
var _aves: AudioStreamPlayer
var _bandos: Array[Node3D] = []
var _encontro := "longe"
var _quieto := 0.0
var _mexeu := 0.0
var _relogio := 0.0

func rio(z: float) -> float:
	return -6.0 + 18.0 * sin(z * 0.022 + 3.06) + 8.0 * sin(z * 0.051 + 0.887)

## Beirada do planalto: o jogador chega por cima; a esquerda o paredao avanca, com a cachoeira.
func _beira(x: float) -> float:
	return 92.0 - 34.0 * smoothstep(-30.0, -52.0, x) + _r.get_noise_2d(x * 2.0, 50) * 5.0

func _alt(x: float, z: float) -> float:
	var h := 0.75 + _r.get_noise_2d(x, z) * 1.6 + _rf.get_noise_2d(x, z) * 0.25
	var lado := smoothstep(48.0, 165.0, absf(x + 6.0 * sin(z * 0.02)) + _r.get_noise_2d(x * 1.5, z * 1.5) * 26.0)
	h += lado * (46.0 + _r.get_noise_2d(x * 2.2, z * 2.2) * 34.0)
	if z < 80.0:
		var larg := 8.0 + 3.0 * sin(z * 0.07) + 4.0 * smoothstep(20.0, -30.0, z) * smoothstep(-90.0, -40.0, z)
		var d := absf(x - rio(z))
		h = lerpf(-1.25, h, smoothstep(larg * 0.55, larg + 5.0, d))
	var m := smoothstep(-2.5, 4.5, z - _beira(x))
	h = lerpf(h, maxf(h, TOPO + _rf.get_noise_2d(x, z) * 0.3 + maxf(0, absf(x) - 70.0) * 0.12), m)
	# o caminho corta a encosta
	var p := Vector2(x, z)
	var melhor := 1e9
	var alto := 0.0
	for i in caminho.size() - 1:
		var a := Vector2(caminho[i].x, caminho[i].z)
		var b := Vector2(caminho[i + 1].x, caminho[i + 1].z)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0, 1)
		var d := p.distance_to(a.lerp(b, t))
		if d < melhor:
			melhor = d
			alto = lerpf(caminho[i].y, caminho[i + 1].y, t)
	return _aplainar(lerpf(alto, h, smoothstep(2.6, 10.0, melhor)), x, z)

func _aplainar(h: float, _x: float, _z: float) -> float:
	return h

## Aqui nada barra os animais; as regioes que herdam daqui tem os seus obstaculos.
func desviar(p: Vector3, _raio: float) -> Vector3:
	return p

func altura(x: float, z: float) -> float:
	var fx := clampf((x + X) / PASSO, 0, _nx - 1.001)
	var fz := clampf((z - Z1) / PASSO, 0, _nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var a := lerpf(_grade[j * _nx + i], _grade[j * _nx + i + 1], fx - i)
	return lerpf(a, lerpf(_grade[(j + 1) * _nx + i], _grade[(j + 1) * _nx + i + 1], fx - i), fz - j)

## Onde pasta a familia de Triceratops.
func _campina() -> Vector2:
	return Vector2(rio(-84) + 41, -84)

func _encher() -> void:
	_miudezas(Rect2(-90, -165, 180, 300), func(p: Vector2, nome: String) -> bool:
		if altura(p.x, p.y) < AGUA + 0.15 or not _livre(p) or absf(p.x - rio(p.y)) > 62:
			return false
		return nome in ["folhas_chao", "pedra1"] or ate_caminho(p) > 2.4 and p.distance_to(Vector2(MIRANTE.x, MIRANTE.z)) > 10, {
		"arbusto1": [1500, 0.7, 1.5, Color(1.5, 1.6, 0.8), 75.0], "arbusto2": [300, 0.7, 1.3, Color(1.4, 1.2, 0.9), 60.0], "galhos": [420, 0.6, 1.2, Color(1.3, 1.1, 0.9), 45.0],
		"toco": [110, 0.7, 1.4, Color(1.3, 1.1, 0.9), 0.0], "folhas_chao": [900, 0.8, 1.5, Color(1.4, 1.2, 0.8), 34.0], "pedra1": [1500, 0.08, 0.28, Color.WHITE, 45.0]})

func ate_caminho(p: Vector2) -> float:
	var m := 1e9
	for i in caminho.size() - 1:
		m = minf(m, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(caminho[i].x, caminho[i].z), Vector2(caminho[i + 1].x, caminho[i + 1].z))))
	return m

func piso(p: Vector3) -> Array:
	if p.y < AGUA - 0.05:
		return ["Água", 1.6]
	if p.distance_to(MIRANTE) < 9:
		return ["Pedra", 0.9]
	return ["Trilha", 1.0] if ate_caminho(Vector2(p.x, p.z)) < 1.6 else ["Capim", 0.9]

func _ready() -> void:
	_rng.seed = 7
	_r.seed = 12
	_r.frequency = 0.011
	_rf.seed = 5
	_rf.frequency = 0.09
	_tracar_caminho()
	_terreno()
	_luz()
	_agua()
	_plantas()
	_criar_davi(_onde_nasce(), 0.1)
	_animais()
	_sons()
	_comecar()

func _rio_no_mapa(de: int, ate: int) -> Array:
	var r := []
	for z in range(de, ate, 5):
		r.append(Vector2(rio(z), z))
	return r

func folha() -> Dictionary:
	return {"area": Rect2(-95, -172, 215, 312), "mato": 90, "agua": [_rio_no_mapa(-170, 84)], "vias": [caminho.map(func(q: Vector3) -> Vector2: return Vector2(q.x, q.z))],
		"marcas": [["Mirante", Vector2(MIRANTE.x, MIRANTE.z)], ["Três chifres", _campina()]], "saidas": [["Aldeia do Rio", Vector2(caminho[-1].x, maxf(caminho[-1].z, FIM_Z - 10))]]}

func _onde_nasce() -> Vector2:
	return Vector2(2, 130)

func _comecar() -> void:
	_amanhecer(0.0)
	fumaca(self, Vector3(FUMACA.x, 2, FUMACA.y), 5.0)
	Missoes.achar("amanhecer")
	# em fila, com os filhotes no meio
	for q: Array in [[0.0, 0.0, 1.18], [15.0, 3.0, 1.02], [27.0, -1.0, 0.40], [33.0, 4.0, 0.34], [42.0, 1.0, 1.08], [58.0, 5.0, 0.96]]:
		var b := _novo("brachiosaurus", Vector3(rio(26) + 26 + q[0], 0, 26 + q[1]), q[2])
		b.rotation.y = PI / 2
		b.forca = 0.55
		b.reset_physics_interpolation()
		marcha.append(b)
	_volume_nevoa(Vector3(150, 9, 200), Vector3(rio(0), 1.5, 0), 0.10, 2.6, -0.5, Color(0.95, 0.88, 0.78))

## A fila atravessa o rio devagar; quem chega ao outro lado vai pastar com os outros.
func _marchar() -> void:
	for k in marcha.size():
		var b := marcha[k]
		var fim := Vector3(rio(26) - 44 + k * 7.0, 0, 30 + (k % 3) * 9.0)
		b.ir(fim, 2.0)
		b.chegou.connect(func() -> void:
			b.set_meta("lado", fim.x - rio(fim.z))
			b.set_meta("espera", 4.0)
			manada.append(b), CONNECT_ONE_SHOT)

## Onde pode nascer planta. A campina dos Triceratops fica aberta.
func _livre(p: Vector2) -> bool:
	return p.distance_to(_campina()) >= 13 and not (get_script() == load("res://scripts/vale.gd") and _ninhos().any(func(q: Array) -> bool: return p.distance_to(q[0]) < 2.8))

var _beiras: Array = []

## Onde dormem as cobras, na margem do rio.
func _ninhos() -> Array:
	if _beiras.is_empty():
		for q: Array in [[-12.0, 1.35, false], [-74.0, 1.25, true], [22.0, 1.2, false]]:
			var x := rio(q[0]) + 3.0
			while altura(x, q[0]) < AGUA + 0.12:
				x += 0.25
			_beiras.append([Vector2(x + 1.0, q[0]), Vector2(x - 5.0, q[0] + 2.0), q[1], q[2]])
	return _beiras

func _com_capim(_p: Vector2) -> bool:
	return true

## Uma coluna que sobe torta e se desfaz. e: 1 uma fogueira, 5 a aldeia inteira vista do mirante.
static func fumaca(pai: Node, p: Vector3, e: float) -> void:
	var g := GPUParticles3D.new()
	g.amount = 46
	g.lifetime = 9.0 * sqrt(e)
	g.preprocess = g.lifetime
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0.10, 1, 0.05)
	m.spread = 4.0
	m.initial_velocity_min = 0.75 * sqrt(e)
	m.initial_velocity_max = 1.0 * sqrt(e)
	m.gravity = Vector3(0.045, 0, 0.02) * sqrt(e)
	m.angle_min = -180
	m.angle_max = 180
	var c := Curve.new()
	c.add_point(Vector2(0, 0.25))
	c.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	m.scale_min = 0.8
	m.scale_max = 1.2
	var cor := Gradient.new()
	cor.offsets = PackedFloat32Array([0, 0.12, 0.6, 1])
	cor.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.42 if e < 2 else 0.75), Color(1, 1, 1, 0.22 if e < 2 else 0.5), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = cor
	m.color_ramp = gt
	g.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.6 * e
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if e > 2 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	sm.vertex_color_use_as_albedo = true
	sm.disable_fog = e > 2
	sm.albedo_color = Color(0.36, 0.31, 0.28) if e > 2 else Color(0.80, 0.74, 0.68)
	var bola := GradientTexture2D.new()
	bola.fill = GradientTexture2D.FILL_RADIAL
	bola.fill_from = Vector2(0.5, 0.5)
	bola.fill_to = Vector2(1.0, 0.5)
	bola.gradient = Gradient.new()
	bola.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	sm.albedo_texture = bola
	q.material = sm
	g.draw_pass_1 = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.position = p
	g.visibility_aabb = AABB(Vector3(-12, -2, -12) * e, Vector3(24, 16, 24) * e)
	pai.add_child(g)

func _tracar_caminho() -> void:
	for q in [[2, 132, 30.3], [-2, 112, 30], [-6, 95, 30], [14, 101, 30], [40, 99, 29.6], [60, 88, 25.5], [76, 66, 17], [68, 42, 8.5], [44, 24, 2.4]]:
		caminho.append(Vector3(q[0], q[2], q[1]))
	for z in range(8, -161, -14):
		caminho.append(Vector3(rio(z) + 19.0, 0.8 + 0.2 * sin(z), z))

func _luz() -> void:
	_sol.light_color = Color(1, 0.70, 0.42)
	_sol.shadow_enabled = true
	_sol.directional_shadow_max_distance = 190
	_sol.directional_shadow_split_1 = 0.08
	_sol.directional_shadow_split_2 = 0.22
	_sol.shadow_blur = 1.2
	add_child(_sol)
	_ceu.shader = load("res://scripts/ceu_dia.gdshader")
	var c := Sky.new()
	c.sky_material = _ceu
	c.radiance_size = Sky.RADIANCE_SIZE_128
	c.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	_amb.background_mode = Environment.BG_SKY
	_amb.sky = c
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.tonemap_white = 1.6
	_amb.fog_enabled = true
	_amb.fog_sky_affect = 0.0
	_amb.fog_sun_scatter = 0.25
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_albedo = Color(1.0, 0.90, 0.78)
	_amb.volumetric_fog_anisotropy = 0.6
	_amb.volumetric_fog_length = 200
	_amb.volumetric_fog_sky_affect = 0.0
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.5
	_amb.ssao_radius = 1.6
	_amb.ssao_intensity = 2.5
	var we := WorldEnvironment.new()
	we.environment = _amb
	add_child(we)
	_serras = _montanhas([[470.0, 80.0, 14.0], [700.0, 150.0, 30.0], [1050.0, 270.0, 60.0]], Color.WHITE, Color.WHITE, 33)
	_nevoa = _volume_nevoa(Vector3(320, 34, 460), Vector3(0, 14, -140), 0.05, 5.0, AGUA, Color(1, 0.92, 0.82))

## Todo o clima depende so de t: 0 e o fim da madrugada, 1 e o sol nascido.
func _amanhecer(t: float) -> void:
	sol_nasceu = t
	var e := smoothstep(0.0, 1.0, t)
	var dir := Vector3(0.30, lerpf(0.06, 0.27, e), -1).normalized()
	_sol.look_at_from_position(dir * 50, Vector3.ZERO)
	_sol.light_color = Color(1, 0.66, 0.45).lerp(Color(1, 0.83, 0.62), e)
	_amb.fog_sun_scatter = 0.12 * e
	_sol.light_energy = lerpf(0.0, 2.6, e)
	_sol.light_volumetric_fog_energy = lerpf(0.4, 0.9, e)
	_ceu.set_shader_parameter("dia", e)
	_ceu.set_shader_parameter("sol_dir", dir)
	_amb.ambient_light_color = Color(0.36, 0.44, 0.56).lerp(Color(0.62, 0.64, 0.70), e)
	_amb.ambient_light_energy = lerpf(1.0, 0.95, e)
	var nev := Color(0.20, 0.25, 0.31).lerp(Color(0.74, 0.66, 0.54), e)
	_amb.fog_light_color = nev
	_amb.fog_density = lerpf(0.0120, 0.0030, e)
	_amb.volumetric_fog_density = lerpf(0.026, 0.0032, e)
	_nevoa.set_shader_parameter("densidade", lerpf(0.10, 0.045, e))
	for i in _serras.size():
		_serras[i].set_shader_parameter("nevoa", nev.lerp(Color(0.92, 0.66, 0.42), e * 0.5))
		_serras[i].set_shader_parameter("rocha", Color(0.10, 0.13, 0.17).lerp(Color(0.30, 0.32, 0.33).lerp(Color(0.58, 0.48, 0.42), i * 0.35), e))

func qualidade(n: int) -> void:
	_amb.volumetric_fog_enabled = n > 0
	_amb.ssao_enabled = n == 2
	_amb.ssr_enabled = n == 2
	for c in _capim:
		c.visibility_range_end = c.get_meta("fim") * [0.55, 0.8, 1.2][n]

func _terreno() -> void:
	_nx = int(2 * X / PASSO) + 1
	_nz = int((Z0 - Z1) / PASSO) + 1
	_grade.resize(_nx * _nz)
	for j in _nz:
		for i in _nx:
			_grade[j * _nx + i] = _alt(-X + i * PASSO, Z1 + j * PASSO)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in _nz:
		for i in _nx:
			var p := Vector3(-X + i * PASSO, _grade[j * _nx + i], Z1 + j * PASSO)
			var t := 1.0 - smoothstep(0.8, 2.8, ate_caminho(Vector2(p.x, p.z)))
			st.set_color(Color(2.7, 2.5, 1.6, 1).lerp(Color(2.9, 2.0, 1.45, 0), t))
			st.add_vertex(p)
	for j in _nz - 1:
		for i in _nx - 1:
			var a := j * _nx + i
			for k in [a, a + 1, a + _nx, a + 1, a + _nx + 1, a + _nx]:
				st.add_index(k)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/chao_vale.gdshader")
	m.set_shader_parameter("grama", load("res://texturas/mato.png"))
	m.set_shader_parameter("rocha", load("res://texturas/concreto.png"))
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	add_child(mi)
	mi.create_trimesh_collision()
	# limites invisiveis, para ninguem cair do planalto nem sair do mapa
	var x := -100.0
	while x < 34.0:
		if absf(x - MIRANTE.x) > 7.0:
			var a := Vector2(x, _beira(x) + 1.5)
			var b := Vector2(x + 4.0, _beira(x + 4.0) + 1.5)
			_parede(Vector3((a.x + b.x) / 2, TOPO + 6, (a.y + b.y) / 2), Vector3(a.distance_to(b) + 0.6, 24, 0.5), -(b - a).angle())
		x += 4.0
	_parede(MIRANTE + Vector3(0, 5, -7.0), Vector3(9, 14, 0.4))
	for s in [-1, 1]:
		_parede(MIRANTE + Vector3(s * 4.3, 5, 0), Vector3(0.4, 14, 15))
	_parede(Vector3(0, 20, 138), Vector3(340, 100, 1))
	_parede(Vector3(0, 20, norte), Vector3(340, 100, 1))
	for s in [-1, 1]:
		_parede(Vector3(s * 112, 20, (145.0 + norte - 17.0) / 2), Vector3(1, 120, 145.0 - norte + 17.0))
	var laje := MeshInstance3D.new()
	laje.mesh = Kit.malha("mirante")
	var ml: ShaderMaterial = m.duplicate()
	ml.set_shader_parameter("laje", 1.0)
	laje.material_override = ml
	laje.position = MIRANTE + Vector3(0, 0.12, 0)
	add_child(laje)
	laje.create_trimesh_collision()

func _agua() -> void:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(170, 440)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/agua.gdshader")
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 6
	nt.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.014
	nt.noise = fn
	m.set_shader_parameter("ondas", nt)
	p.material = m
	mi.mesh = p
	mi.position = Vector3(0, AGUA, -138)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# cachoeira: uma fita que sai da borda e cai na nascente do rio
	var fora := Vector3(0.92, 0, -0.40)
	var lado := Vector3(0.40, 0, 0.92)
	var topo := Vector3(-41, TOPO + 0.4, 75) - fora * 4.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	for i in n + 1:
		var t := i / float(n)
		var queda := maxf(0.0, t - 0.12) / 0.88
		for s in 2:
			st.set_uv(Vector2(s, t))
			st.set_normal(fora)
			st.add_vertex(topo + fora * (t * 13.0 - queda * queda * 3.0) + lado * (s - 0.5) * lerpf(5.0, 8.5, t) - Vector3.UP * queda * queda * (TOPO + 1.6))
		if i:
			for k in [-2, -1, 0, -1, 1, 0]:
				st.add_index(i * 2 + k)
	var cm := ShaderMaterial.new()
	cm.shader = load("res://scripts/cachoeira.gdshader")
	var rt := NoiseTexture2D.new()
	rt.width = 256
	rt.height = 256
	rt.seamless = true
	rt.generate_mipmaps = true
	var rn := FastNoiseLite.new()
	rn.frequency = 0.03
	rt.noise = rn
	cm.set_shader_parameter("ruido", rt)
	st.set_material(cm)
	var c := MeshInstance3D.new()
	c.mesh = st.commit()
	add_child(c)
	var v := FogVolume.new()
	v.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	v.size = Vector3(26, 20, 26)
	v.position = topo + fora * 12 - Vector3.UP * 27
	var vm := FogMaterial.new()
	vm.density = 0.16
	vm.albedo = Color(1, 0.96, 0.9)
	vm.edge_fade = 0.8
	v.material = vm
	add_child(v)
	var a := Kit.fonte3d(self, 170, 2)
	a.position = v.position
	a.unit_size = 16
	a.stream = Kit.som("cachoeira_loop")
	a.play()
	for z in [40.0, 0.0, -40.0, -80.0, -120.0]:
		var b := Kit.fonte3d(self, 45, -10)
		b.position = Vector3(rio(z), 0, z)
		b.stream = Kit.som("rio_loop")
		b.play(_rng.randf() * 8.0)

func _plantas() -> void:
	var arv := {"arvore1": [], "arvore2": [], "arvore3": []}
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var postos: Array[Vector2] = []
	for i in 9000:
		var x := _rng.randf_range(-166, 166)
		var z := _rng.randf_range(-325, 142)
		var h := altura(x, z)
		var p := Vector2(x, z)
		var alto := h > 27 and z > 50
		var chance := 0.42 if alto else smoothstep(3.0, 14.0, h) * 0.34 + (0.16 if _r.get_noise_2d(x * 3.0, z * 3.0) > 0.16 else 0.008)
		if _rng.randf() > chance or absf(x - rio(z)) < 15 and not alto or ate_caminho(p) < 4.2 or p.distance_to(Vector2(MIRANTE.x, MIRANTE.z)) < 17:
			continue
		# nada na frente da vista do mirante
		if alto and z < 104 and x > -30 and x < 24:
			continue
		if absf(altura(x + 2, z) - h) + absf(altura(x, z + 2) - h) > 3.6 or postos.any(func(q: Vector2) -> bool: return q.distance_squared_to(p) < 10.0):
			continue
		postos.append(p)
		var e := _rng.randf_range(0.75, 1.35)
		var tipo: String = "arvore3" if _rng.randf() < 0.05 else ["arvore1", "arvore2"][_rng.randi() % 2]
		var onde := _tr(x, z, e, 0.2, 0.04)
		if not _livre(p):                             # o sorteio segue igual, so nao planta
			continue
		arv[tipo].append(onde)
		if ate_caminho(p) < 30:
			_tronco_fisico(corpo, x, z, e)
	for a in arv:
		_espalhar(a, arv[a], 0.0, true, Color(1.25, 1.35, 0.8))
	var cap := []
	var sam := []
	for i in 52000:
		var x := _rng.randf_range(-75, 95)
		var z := _rng.randf_range(norte + 3, 138)
		var p := Vector2(x, z)
		var h := altura(x, z)
		if h < -0.1 or absf(altura(x + 1, z) - h) > 0.8:
			continue
		var d := ate_caminho(p)
		if d < 1.3 or d > 34 or not _com_capim(p) or _r.get_noise_2d(x * 4, z * 4) < -0.18 or p.distance_to(Vector2(MIRANTE.x, MIRANTE.z)) < 7.5:
			continue
		if i % 9 == 0 and (h > 4 or _r.get_noise_2d(x * 6, z * 6) > 0.22):
			sam.append(_tr(x, z, _rng.randf_range(0.7, 1.5), 0.04, 0.12))
		else:
			cap.append(_tr(x, z, _rng.randf_range(0.6, 1.25)))
	_espalhar("capim", cap, 48.0, false, Color(1.9, 2.3, 0.9))
	_espalhar("samambaia", sam, 75.0, false, Color(1.5, 1.9, 0.8))
	for nome in ["pedra1", "pedra2"]:
		var l := []
		for i in 90:
			var z := _rng.randf_range(-160, 74)
			var x := rio(z) + (1 if _rng.randf() < 0.5 else -1) * _rng.randf_range(6, 14) if i % 3 else _rng.randf_range(-90, 90)
			if ate_caminho(Vector2(x, z)) < 3.5:
				continue
			var t := _tr(x, z, _rng.randf_range(0.35, 1.5) * (2.4 if altura(x, z) > 6 else 1.0), 0.15, 0.4)
			if not _livre(Vector2(x, z)):
				continue
			l.append(t)
			if ate_caminho(Vector2(x, z)) < 25:
				var f := CollisionShape3D.new()
				f.shape = Kit.casco(nome)
				f.transform = t
				corpo.add_child(f)
		_espalhar(nome, l, 0.0, true, Color.WHITE)
	if get_script() == load("res://scripts/vale.gd"):
		_encher.call_deferred()

func _animais() -> void:
	# [z ao longo do rio, distancia do rio, escala]
	for q in [[34.0, -4.0, 1.0], [6.0, -13.0, 1.05], [-22.0, 2.0, 0.95], [-62.0, -8.0, 1.1], [-96.0, 6.0, 0.9], [-128.0, -20.0, 1.0]]:
		var b := _novo("brachiosaurus", Vector3(rio(q[0]) + q[1], 0, q[0]), q[2])
		b.set_meta("lado", q[1])
		b.set_meta("espera", _rng.randf_range(0, 5))
		manada.append(b)
	if Missoes.feita("gigante"):             # ele conseguiu chegar
		marcado = _novo("triceratops", Vector3(rio(58) + 16, 0, 56), Gigante.ESCALA)
		marcado.set_meta("lado", 16.0)
		marcado.set_meta("espera", 1.0)
		manada.append(marcado)
		var cria := _novo("triceratops", Vector3(rio(58) + 20, 0, 58), 0.44)
		cria.set_meta("lado", 20.0)
		cria.set_meta("espera", 2.0)
		manada.append(cria)
	mae = _novo("brachiosaurus", Vector3(rio(-26) + 48, 0, -30), 1.0)
	filhote = _novo("brachiosaurus", Vector3(rio(-26) + 41, 0, -23), 0.36)
	var irmao := _novo("brachiosaurus", Vector3(rio(-62) - 1, 0, -54), 0.42)
	irmao.set_meta("lado", 0.0)
	irmao.set_meta("espera", 3.0)
	manada.append(irmao)
	if get_script() == load("res://scripts/vale.gd"):      # manadas pequenas nas margens, e cobras na beira
		rebanhos.append(Pasto.criar(self, ["parasaurolophus", "parasaurolophus", "parasaurolophus"], [1.0, 0.9, 0.5], Vector2(rio(-44) - 22, -44), 7.0))
		rebanhos.append(Pasto.criar(self, ["pachycephalosaurus", "pachycephalosaurus", "pachycephalosaurus"], [1.0, 0.9, 0.8], Vector2(rio(2) + 36, 2), 5.0))
		rebanhos.append(Pasto.criar(self, ["leaellynasaura", "leaellynasaura", "leaellynasaura", "leaellynasaura", "leaellynasaura"], [1.0, 0.92, 1.05, 0.6, 0.55], Vector2(rio(-112) + 33, -112), 5.0))
		cobras = Cobras.criar(self, AGUA, _ninhos())
	chifres = Chifres.new()                  # outra familia, longe do caminho: aqui so avisam
	add_child(chifres)
	chifres.montar(self, _campina(), bravos)
	for b: Vulto in manada + [mae, filhote]:
		b.forca = 0.3
		b.rotation.y = _rng.randf() * TAU
	_bandos_no_ceu()

func _bandos_no_ceu() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		for v in [Vector3(0, 0, -0.18), Vector3(s * 0.75, 0, 0.1), Vector3(0, 0, 0.2)]:
			st.add_vertex(v)
	var am := ShaderMaterial.new()
	am.shader = load("res://scripts/ave.gdshader")
	st.set_material(am)
	var malha := st.commit()
	for b in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = malha
		mm.instance_count = 13
		for i in 13:
			var l := (i + 1) / 2 * (1 if i % 2 else -1)
			mm.set_instance_transform(i, Transform3D(Basis(), Vector3(l * 1.5, _rng.randf() * 0.8, absf(l) * 1.3) + Vector3(46 + b * 22, 0, 0)))
			mm.set_instance_custom_data(i, Color(_rng.randf(), 0, 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.custom_aabb = AABB(Vector3(-130, -20, -130), Vector3(260, 40, 260))
		mi.position = Vector3(-10, 34 + b * 9, 10 - b * 55)
		mi.rotation.y = b * 2.1 + 0.5
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # giram a cada quadro, em _process
		add_child(mi)
		_bandos.append(mi)

func _sons() -> void:
	_musica = Kit.fonte(self, "musica_vale", -60)
	_musica.finished.connect(func() -> void:
		await _esperar(25)
		if not eventos.has("fim"):
			_musica.play())
	_aves = Kit.fonte(self, "passaros_loop", -40)
	_aves.play()
	Kit.fonte(self, "vento_loop", -19).play()

func _process(dt: float) -> void:
	for i in _bandos.size():
		_bandos[i].rotation.y += dt * (0.11 - i * 0.02)
	if eventos.has("mirante") and sol_nasceu < 1.0:
		_amanhecer(minf(1.0, sol_nasceu + dt / 34.0))
		_aves.volume_db = lerpf(-40, -15, sol_nasceu)

func _physics_process(dt: float) -> void:
	var p := davi.global_position
	if marcado and not eventos.has("marcado") and marcado.distancia(p) < 24:
		eventos["marcado"] = true
		legenda.emit("As marcas do cabo na perna. É a mãe da clareira, e o filhote veio junto.", 5.0)
	if not eventos.has("mirante") and p.z < 97 and absf(p.x - MIRANTE.x) < 9:
		eventos["mirante"] = true
		Missoes.avancar("amanhecer", 0)
		_cena_mirante()
	_pastar(dt)
	_encontro_filhote(dt, p)
	chifres.vigiar(dt, p)
	if p.z < FIM_Z and not eventos.has("fim"):
		eventos["fim"] = true
		Missoes.avancar("amanhecer", 1)
		create_tween().tween_property(_musica, "volume_db", -40.0, 4.0)
		terminou.emit()

## Para a bussola: o mirante, e depois o fim do vale. Os pontos no chao mostram as curvas.
func alvo(id: String) -> Vector2:
	if id != "amanhecer" or Missoes.passo[id] > 1:
		return Vector2.INF
	if Missoes.passo[id] < 1:
		return Vector2(MIRANTE.x, MIRANTE.z)
	return Vector2(caminho[-1].x, caminho[-1].z)

func guia(id: String) -> PackedVector2Array:
	if id != "amanhecer" or alvo(id) == Vector2.INF:
		return PackedVector2Array()
	var l := []
	for q in caminho:
		l.append(Vector2(q.x, q.z))
	return Mundo.trecho(Vector2(davi.global_position.x, davi.global_position.z), l, alvo(id))

func _cena_mirante() -> void:
	if davi._facho.visible:          # guarda a lanterna
		davi._facho.visible = false
		davi._tocar(Kit.som("clique"), -10, 0.9)
	cinema.emit(true)
	_marchar()
	_musica.play()
	create_tween().tween_property(_musica, "volume_db", -9.0, 7.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _esperar(9)
	marcha[0].falar("canto_gigante", 11)
	await _esperar(6)
	marcha[2].falar("canto_filhote", 6)
	await _esperar(7)
	marcha[4].falar("canto_gigante", 12)
	await _esperar(14)
	cinema.emit(false)

## Andam devagar ao longo do rio, param, bebem.
func _pastar(dt: float) -> void:
	for b in manada:
		if b.ocupado or b.destino != Vector3.INF:
			continue
		var e: float = b.get_meta("espera") - dt
		b.set_meta("espera", e)
		if e > 0:
			continue
		b.set_meta("espera", _rng.randf_range(6, 16))
		if _rng.randf() < 0.45:
			b.agir("Baixar")
		else:
			var z := clampf(b.global_position.z + _rng.randf_range(-34, 30), -150, 46)
			b.ir(Vector3(rio(z) + b.get_meta("lado") + _rng.randf_range(-3, 3), 0, z), 1.25 * b.scale.x + 0.15)

## O filhote e curioso, mas so chega perto de quem fica parado. Quem se mexe encontra a mae.
func _encontro_filhote(dt: float, p: Vector3) -> void:
	if davi.mov.velocidade() > 0.4:
		_mexeu += dt
		_quieto = 0
	else:
		_quieto += dt
		if _quieto > 0.5:
			_mexeu = 0
	_relogio += dt
	var d := filhote.distancia(p)
	match _encontro:
		"longe":
			if d < 27:
				_encontro = "curioso"
				eventos["filhote"] = "viu"
				filhote.falar("canto_filhote", 2)
				_relogio = 0
		"curioso":
			if d > 50:
				_encontro = "longe"
			elif d < 6 and _mexeu > 0.3:
				_assustar(p)
			elif _quieto > 1.6 and _relogio > 2 and not filhote.ocupado:
				_encontro = "vem"
		"vem":
			if _mexeu > 0.6:
				if d < 14:
					_assustar(p)
				else:
					filhote.parar()
					_encontro = "curioso"
			else:
				var dir := (filhote.global_position - p) * Vector3(1, 0, 1)
				var alvo := p + dir.normalized() * 3.9
				if d < 4.6:
					filhote.parar()
					_encontro = "cheirando"
					_cheirar(p)
				else:
					filhote.ir(alvo, 0.85)
		"mae":
			if _relogio > 9 and _quieto > 3:
				_encontro = "curioso"

func _assustar(p: Vector3) -> void:
	_encontro = "mae"
	_relogio = 0
	eventos["mae"] = true
	filhote.falar("canto_filhote", 3)
	var fuga := (filhote.global_position - p) * Vector3(1, 0, 1)
	fuga = fuga.normalized() if fuga.length() > 0.1 else Vector3.RIGHT
	# a mae entra no meio; o filhote vai para tras dela
	var meio := p + fuga * 11.0
	mae.ir(meio, 2.3)
	filhote.ir(p + fuga * 21.0, 1.7)
	await _esperar(2)
	mae.falar("canto_gigante", 8)

func _cheirar(p: Vector3) -> void:
	eventos["filhote"] = "perto"
	filhote.rotation.y = atan2(-(p.x - filhote.global_position.x), -(p.z - filhote.global_position.z))
	filhote.falar("canto_filhote", -4)
	await filhote.agir("Baixar")
	eventos["filhote"] = "cheirou"
	await _esperar(2.5)
	filhote.ir(mae.global_position + Vector3(4, 0, 6), 0.9)
	_encontro = "feito"
