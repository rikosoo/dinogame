class_name Incendio
extends Object
## O que as missoes no fogo tem em comum: o ceu, as linguas de fogo, os rolos de fumaca, as brasas e a cinza no ar.

static var _ruido_t: NoiseTexture2D

static func ruido() -> NoiseTexture2D:
	if not _ruido_t:
		_ruido_t = NoiseTexture2D.new()
		_ruido_t.seamless = true
		_ruido_t.width = 256
		_ruido_t.height = 256
		_ruido_t.generate_mipmaps = true
		var fn := FastNoiseLite.new()
		fn.frequency = 0.018
		fn.fractal_octaves = 4
		_ruido_t.noise = fn
	return _ruido_t

static func de(nome: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/%s.gdshader" % nome)
	m.set_shader_parameter("ruido", ruido())
	return m

## sul: de que lado vem o clarao do incendio.
static func clarao(c_: Regiao, sul := false) -> ShaderMaterial:
	var sol := DirectionalLight3D.new()               # o incendio do norte: contra ele tudo vira silhueta
	sol.light_color = Color(1.0, 0.54, 0.25)
	sol.light_energy = 1.25
	sol.light_volumetric_fog_energy = 0.5
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 90
	sol.shadow_blur = 1.8
	sol.look_at_from_position(Vector3(-0.32, 0.46, 1.0 if sul else -1.0) * 40, Vector3.ZERO)
	c_.add_child(sol)
	var _ceu_m := de("ceu_fogo")
	var c := Sky.new()
	c.sky_material = _ceu_m
	c_._amb.background_mode = Environment.BG_SKY
	c_._amb.sky = c
	c_._amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	c_._amb.ambient_light_color = Color(0.46, 0.40, 0.43)
	c_._amb.ambient_light_energy = 0.95
	c_._amb.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	c_._amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	c_._amb.tonemap_white = 1.7
	c_._amb.fog_enabled = true
	c_._amb.fog_light_color = Color(0.40, 0.185, 0.092)
	c_._amb.fog_density = 0.0105
	c_._amb.fog_sky_affect = 0.0
	c_._amb.volumetric_fog_enabled = true
	c_._amb.volumetric_fog_density = 0.010
	c_._amb.volumetric_fog_albedo = Color(0.82, 0.55, 0.40)
	c_._amb.volumetric_fog_emission = Color(0.040, 0.014, 0.006)
	c_._amb.volumetric_fog_length = 90
	c_._amb.volumetric_fog_sky_affect = 0.1
	c_._amb.glow_enabled = true
	c_._amb.glow_intensity = 0.7
	c_._amb.glow_bloom = 0.06
	c_._amb.ssao_radius = 1.2
	c_._amb.ssao_intensity = 2.4
	c_._amb.adjustment_enabled = true
	c_._amb.adjustment_contrast = 1.10
	c_._amb.adjustment_saturation = 0.86
	var we := WorldEnvironment.new()
	we.environment = c_._amb
	c_.add_child(we)
	c_._montanhas([[420.0, 80.0, 20.0]], Color(0.34, 0.12, 0.045), Color(0.05, 0.03, 0.028), 12)
	return _ceu_m

static func po(c_: Node3D, n: int, dura: float, tam: Vector3, cor: Color, brilho: float, q: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = n
	g.lifetime = dura
	g.preprocess = dura
	g.visibility_aabb = AABB(Vector3(-22, -12, -22), Vector3(44, 30, 44))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = tam
	m.scale_min = 0.5
	m.scale_max = 1.3
	g.process_material = m
	var qm := QuadMesh.new()
	qm.size = Vector2(q, q)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = Cheia._pinga()
	sm.albedo_color = cor * maxf(1.0, brilho)
	sm.albedo_color.a = 1.0 if brilho > 0 else 0.75
	qm.material = sm
	g.draw_pass_1 = qm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c_.add_child(g)
	return g

## Um punhado de linguas de fogo. lista: [posicao, largura, altura].
static func chamas(pai: Node3D, lista: Array, mat: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.instance_count = lista.size()
	var cx := AABB(lista[0][0], Vector3.ZERO)
	for i in lista.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(lista[i][1], lista[i][2], 1)), lista[i][0]))
		cx = cx.expand(lista[i][0]).expand(lista[i][0] + Vector3.UP * lista[i][2] * 1.3)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = cx.grow(3.0)
	pai.add_child(mi)
	return mi

static func rolos(rng: RandomNumberGenerator, pai: Node3D, lista: Array, mat: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = lista.size()
	for i in lista.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * lista[i][1]), lista[i][0]))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-120, -4, -200), Vector3(240, 110, 400))
	pai.add_child(mi)
	return mi

## Brasas que sobem e cinza que cai: [brasas, cinza]. Quem usa as leva junto com o jogador.
static func no_ar(c_: Node3D) -> Array[GPUParticles3D]:
	var fa := po(c_, 420, 5.0, Vector3(17, 4, 17), Color(1.0, 0.42, 0.08), 3.4, 0.035)
	var a := fa.process_material as ParticleProcessMaterial
	a.gravity = Vector3(0.5, 0.45, 0.2)
	a.initial_velocity_min = 0.5
	a.initial_velocity_max = 1.9
	a.direction = Vector3(0.3, 1, 0.1)
	a.spread = 35
	a.turbulence_enabled = true
	a.turbulence_noise_strength = 1.2
	var ci := po(c_, 420, 7.0, Vector3(17, 5, 17), Color(0.42, 0.38, 0.35), 0.0, 0.040)
	var b := ci.process_material as ParticleProcessMaterial
	b.gravity = Vector3(0.10, -0.10, 0.05)
	b.initial_velocity_min = 0.3
	b.initial_velocity_max = 0.7
	b.direction = Vector3(0.6, -1, 0.2)
	b.spread = 40
	return [fa, ci]
