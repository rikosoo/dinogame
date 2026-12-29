class_name Gelo
extends Mata
## Secundaria Debaixo do Gelo: um lago gelado, uma nevasca e um rebanho que so atravessa seguindo luzes.
## Gelo branco aguenta e guarda pegadas; gelo escuro nao guarda, mas quebra com quem para em cima.
## O Criolofossauro caca pelas pegadas: a trilha que o traz e a mesma que o leva para o gelo fino.

const MISSAO := "gelo"
const ONDE := Vector2(-9.0, 38.0)                    # no planalto das antenas
const INICIO := Vector2(0, 96)
const CASA := Vector2(-9, 82)
const FIM := Vector2(0, -78)
const ABRIGO := Vector2(8, -80)
const EIXOS := Vector2(38, 47)                       # do lago
const FUROS := [Vector2(1, 36), Vector2(-14, 19), Vector2(-3, 1), Vector2(14, -14), Vector2(3, -34)]
const LINHA := [Vector2(4, 74), Vector2(2, 50), Vector2(1, 36), Vector2(-14, 19), Vector2(-3, 1), Vector2(14, -14), Vector2(3, -34), Vector2(0, -52), Vector2(-3, -84)]
## [centro, raio]: gelo limpo e fino, por onde se ve o fundo.
const JANELAS := [[Vector2(14, 26), 9.0], [Vector2(-16, 1), 8.0], [Vector2(13, 5), 8.0], [Vector2(-6, -20), 10.0], [Vector2(-24, 12), 5.5], [Vector2(25, -8), 5.5], [Vector2(11.5, -33), 5.5]]
const RONDA_G := [[-24, -16], [-10, -40], [20, -36], [28, 8], [22, 32], [-22, 34]]
## [adiante, de lado, especie, escala]; o filhote vai por ultimo.
const REBANHO := [[9.0, 0.6, "parasaurolophus", 1.0], [5.0, -2.6, "parasaurolophus", 0.92], [3.0, 2.8, "triceratops", 0.9], [-1.0, -0.4, "parasaurolophus", 1.05], [-4.6, 2.6, "parasaurolophus", 0.9], [-6.0, -2.8, "triceratops", 0.82], [-9.5, 0.3, "parasaurolophus", 0.95], [-13.5, -0.8, "parasaurolophus", 0.46]]
const ANDAM := 1.45
const REGRA := "Ele segue pegadas na neve.\nNo gelo escuro você não deixa nenhuma."
const REGRA_G := "Gelo escuro quebra com quem para.\nAbaixado, ou passando depressa, ele aguenta."
const VIDA_P := 45.0                                 # segundos que uma pegada dura na nevasca

var rex: Cacador                                     # o Criolofossauro
var bichos: Array[Vulto] = []
var lampioes: Array[Dictionary] = []                 # {ponto, luz, vidro, aceso}
var caderno: Ponto
var ultimo_: Ponto
var fim_: Ponto
var s := 0.0                                         # quanto o rebanho ja andou
var pegadas: Array[Vector3] = []                     # x, z, hora
var peso := {}                                       # celula de 2 m -> quanto ja cedeu
var _curva := Curve2D.new()
var _n := FastNoiseLite.new()
var _firme := Vector3.ZERO                           # o ultimo gelo bom em que pisou
var _ultima := Vector3.INF
var _marcas: MultiMesh
var _im := 0
var _gelo_m: ShaderMaterial
var _trincas: Array[Vector4] = []
var _buracos: Array[Node3D] = []
var _caiu := -1.0                                    # ha quanto tempo ele esta na agua
var _caiu_em := Vector3.ZERO
var _seguia := -1
var _susto := 0.0
var _neve: GPUParticles3D
var _musica: AudioStreamPlayer

# ---------- o lago ----------

static func lago(q: Vector2) -> float:                # 1 no meio, 0 na margem
	return 1.0 - (q / EIXOS).length()

## 1 aguenta tudo; perto de 0 so se passa depressa.
func grosso(q: Vector2) -> float:
	var f := lago(q)
	if f < 0.10:
		return 1.0
	var d := INF
	for i in LINHA.size() - 1:
		d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, LINHA[i], LINHA[i + 1])))
	var g := smoothstep(-0.22, 0.12, _n.get_noise_2d(q.x, q.y))
	for j: Array in JANELAS:
		g = minf(g, smoothstep(j[1] - 2.0, j[1] + 1.0, q.distance_to(j[0])))
	return maxf(maxf(g, 1.0 - smoothstep(3.6, 5.6, d)), 1.0 - smoothstep(0.10, 0.16, f))

func no_gelo(q: Vector2) -> bool:
	return lago(q) > 0.035

func neve(q: Vector2) -> bool:
	return not no_gelo(q) or grosso(q) > 0.5

func _alt(x: float, z: float) -> float:
	var f := lago(Vector2(x, z))
	if f > 0:
		return lerpf(0.12, -5.5, smoothstep(0.0, 0.22, f))
	return 0.12 + absf(super(x, z)) * smoothstep(0.0, -0.12, f)

func altura(x: float, z: float) -> float:
	return maxf(0.0, super(x, z)) if lago(Vector2(x, z)) > -0.02 else super(x, z)

func piso(p: Vector3) -> Array:
	var q := Vector2(p.x, p.z)
	return ["Terra", 0.7] if neve(q) else ["Pedra", 0.9]

func _ready() -> void:
	numero = 37
	missao = MISSAO
	meia = 80.0
	z_sul = 126.0
	z_norte = -120.0
	seguro = INICIO
	_n.seed = 12
	_n.frequency = 0.055
	for v: Vector2 in LINHA:
		_curva.add_point(v)
	livres = [[Vector2(15, 66), 15.0], [INICIO, 9.0], [CASA, 7.0], [Vector2.ZERO, 37.0], [Vector2(0, 22), 29.0], [Vector2(0, -22), 29.0], [FIM, 13.0], [ABRIGO, 6.0]]
	trilhas = [[INICIO, Vector2(2, 50), 8.0], [Vector2(0, -46), FIM, 10.0]]
	limpos = [[CASA, 4.6], [ABRIGO, 4.2]]
	encosta = 10.0
	_ar(Color(0.30, 0.355, 0.41), 0.0195, Color(0.74, 0.82, 0.95), 0.85, Vector3(0.5, 0.42, -0.75))
	_amb.ambient_light_energy = 0.75
	_amb.volumetric_fog_density = 0.018
	_volume_nevoa(Vector3(160, 14, 220), Vector3(0, 5, 0), 0.050, 3.0, -0.5, Color(0.84, 0.90, 0.96))
	_montanhas([[300.0, 90.0, 0.0], [560.0, 180.0, 10.0]], Color(0.30, 0.355, 0.41), Color(0.10, 0.125, 0.15), 37)
	_solo(Color(1.4, 1.3, 1.2, 0.3), Color(1.4, 1.3, 1.2, 0.3), 3.0)
	for mi: Node in get_children():
		if mi is MeshInstance3D and mi.mesh is ArrayMesh and mi.mesh.surface_get_material(0) is ShaderMaterial:
			var cm := mi.mesh.surface_get_material(0) as ShaderMaterial
			cm.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
			cm.set_shader_parameter("penhasco", 1.0)
			cm.set_shader_parameter("neve", 2.6)
	_montar_pecas()
	_lago_()
	_fundo()
	_casa()
	_abrigo_do_norte()
	_os_lampioes()
	_criar_davi(seguro, 0)
	_mata_branca()
	_nevasca()
	for q: Array in REBANHO:
		var b := _novo(q[2], _em(LINHA[0]), q[3])
		b.desviar = desviar
		b.corpo = 0.9
		b.giro = 1.0
		b.forca = 0.5
		bichos.append(b)
	rex = _predador("cryolophosaurus", RONDA_G, 0)
	rex.dados.regra = REGRA
	rex.rodear = _contornar
	rex.desviar = func(p: Vector3, raio: float) -> Vector3:      # por conta propria ele nao pisa no escuro; atras de alguem, sim
		p = desviar(p, raio)
		if not _cego_de_fome():
			for j: Array in JANELAS:
				var o := _q(p) - (j[0] as Vector2)
				if o.length() < j[1] + 1.2:
					o = o.normalized() * (j[1] + 1.2) + o.normalized().orthogonal() * 0.04
					p = Vector3(j[0].x + o.x, p.y, j[0].y + o.y)
		return p
	rex.sossego = false
	davi.ferido.connect(func() -> void:              # um bote so, e recua para farejar de novo
		if rex.cacando() and not davi.morto:
			_recuar.call_deferred())
	_marcas = MultiMesh.new()
	_marcas.transform_format = MultiMesh.TRANSFORM_3D
	_marcas.use_colors = true
	var qm := QuadMesh.new()
	qm.size = Vector2(0.30, 0.56)
	qm.orientation = PlaneMesh.FACE_Y
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = Cheia._pinga()
	sm.vertex_color_use_as_albedo = true
	sm.roughness = 1.0
	sm.render_priority = 2                            # o gelo e transparente: sem isto ele cobre as marcas
	qm.material = sm
	_marcas.mesh = qm
	_marcas.instance_count = 260
	for i in 260:
		_marcas.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -20, 0)))
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = _marcas
	mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.custom_aabb = AABB(Vector3(-80, -1, -120), Vector3(160, 20, 246))
	add_child(mm)
	_musica = Kit.fonte(self, "musica_travessia", -11)
	Kit.fonte(self, "gelo_vento_loop", -5).play()
	_comecou()

func _lago_() -> void:
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.width = 512
	nt.height = 512
	nt.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.008
	nt.noise = fn
	_gelo_m = ShaderMaterial.new()
	_gelo_m.shader = load("res://scripts/gelo.gdshader")
	_gelo_m.set_shader_parameter("ruido", nt)
	_gelo_m.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := int(EIXOS.x) * 2 + 3
	var nz := int(EIXOS.y) * 2 + 3
	for j in nz:
		for i in nx:
			var q := Vector2(i - EIXOS.x - 1, j - EIXOS.y - 1)
			st.set_color(Color(grosso(q), 0, 0))
			st.set_normal(Vector3.UP)
			st.set_uv(q)
			st.add_vertex(Vector3(q.x, 0, q.y))
	for j in nz - 1:
		for i in nx - 1:
			if lago(Vector2(i - EIXOS.x - 0.5, j - EIXOS.y - 0.5)) < -0.03:
				continue
			var a := j * nx + i
			for k in [a, a + 1, a + nx, a + 1, a + nx + 1, a + nx]:
				st.add_index(k)
	st.set_material(_gelo_m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_parede(Vector3(0, -0.25, 0), Vector3(EIXOS.x * 2, 0.5, EIXOS.y * 2)).remove_meta("invisivel")
	for i in 10:
		_trincas.append(Vector4.ZERO)
	_por_trincas()

func _por_trincas() -> void:
	var v := PackedVector4Array(_trincas)
	_gelo_m.set_shader_parameter("trincas", v)

func _trincar(q: Vector2, raio: float, forca: float) -> void:
	for i in _trincas.size():                         # a que ja existe ali cresce
		var a := _trincas[i]
		if a.w > 0 and Vector2(a.x, a.y).distance_to(q) < 1.8:
			_trincas[i] = Vector4(a.x, a.y, maxf(a.z, raio), maxf(a.w, forca))
			_por_trincas()
			return
	_trincas.push_back(Vector4(q.x, q.y, raio, forca))
	_trincas.pop_front()
	_por_trincas()

## O rebanho de outro inverno, do jeito que afundou.
func _fundo() -> void:
	for q: Array in [[Vector2(14, 26), -3.1, 0.5, "parasaurolophus", 1.0, 0.25], [Vector2(18, 23), -3.6, 1.4, "triceratops", 0.9, -0.3], [Vector2(-16, 2), -3.2, -0.7, "parasaurolophus", 1.05, -0.35], [Vector2(-19, -2), -2.0, 0.3, "parasaurolophus", 0.5, 0.5],
			[Vector2(13, 5), -3.3, 2.4, "parasaurolophus", 0.95, 0.4], [Vector2(-7, -19), -3.2, 0.2, "parasaurolophus", 1.0, 0.2], [Vector2(-3, -23), -3.7, -1.0, "triceratops", 1.0, 0.35], [Vector2(-24, 12), -3.4, 1.0, "parasaurolophus", 0.9, -0.2], [Vector2(25, -8), -3.3, 2.0, "parasaurolophus", 1.0, 0.3]]:
		var m := Kit.modelo(q[3])
		m.position = Vector3(q[0].x, q[1], q[0].y)
		m.rotation = Vector3(q[5], q[2], q[5] * 0.8)
		m.scale = Vector3.ONE * q[4]
		add_child(m)
		var a: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
		var nome := "Correr" if a.has_animation("Correr") else "Andar"
		a.play(nome)
		a.seek(a.get_animation(nome).length * _rng.randf(), true)
		a.pause()
	var c := Restos.corpo(self, Vector3(11.4, -1.05, -33.2), 0.6, "Nilda", true, false)
	c.scale = Vector3.ONE * 1.0
	_lampiao(self, Vector3(12.0, -0.75, -32.1), true)
	l._luz(self, Vector3(12.0, -0.45, -32.0), Color(1.0, 0.62, 0.30), 1.5, 4.0)

func _mata_branca() -> void:
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var arv := {"arvore1": [], "arvore2": [], "arvore3": [], "tronco": []}
	for i in 760:
		var q := Vector2(_rng.randf_range(-76, 76), _rng.randf_range(-116, 122))
		var d := _fora(q.x, q.y)
		if d < 1.5 or lago(q) > -0.10:
			continue
		var e := _rng.randf_range(0.6, 1.15)
		arv[["arvore1", "arvore2", "arvore3"][_rng.randi() % 3]].append(_tr(q.x, q.y, e, 0.2, 0.06))
		if d < 7:
			_tronco_fisico(corpo, q.x, q.y, e)
	for a: String in arv:
		if not arv[a].is_empty():
			_espalhar(a, arv[a], 0.0, true, Color(1.55, 1.75, 2.0))
	var pe := []
	for i in 420:
		var q := Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-110, 116))
		var d := _fora(q.x, q.y)
		if d > -2.0 and d < 4.0 and lago(q) < -0.03:
			pe.append(_tr(q.x, q.y, _rng.randf_range(0.2, 1.0), 0.15, 0.4))
	_espalhar("pedra1", pe, 0.0, true, Color(1.2, 1.3, 1.45))
	var cap := []
	for i in 900:                                     # capim seco que ainda fura a neve, so na margem
		var a := _rng.randf() * TAU
		var q := Vector2(cos(a), sin(a)) * EIXOS * _rng.randf_range(1.02, 1.16)
		if _fora(q.x, q.y) < 3.0:
			cap.append(_tr(q.x, q.y, _rng.randf_range(0.3, 0.8)))
	_espalhar("capim", cap, 46.0, false, Color(1.6, 1.35, 1.0))

func _nevasca() -> void:
	_neve = GPUParticles3D.new()
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(18, 5, 18)
	p.direction = Vector3(1, -0.42, 0.25)
	p.spread = 11.0
	p.initial_velocity_min = 4.5
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0.3, -0.5, 0)
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 1.2
	p.scale_min = 0.5
	p.scale_max = 1.5
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Cheia._pinga()
	m.albedo_color = Color(0.86, 0.92, 0.98, 0.85)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.6
	m.distance_fade_max_distance = 1.8
	q.material = m
	_neve.process_material = p
	_neve.draw_pass_1 = q
	_neve.amount = 3400
	_neve.lifetime = 4.0
	_neve.preprocess = 4.0
	_neve.visibility_aabb = AABB(Vector3(-40, -16, -40), Vector3(80, 32, 80))
	_neve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_neve)

# ---------- as construcoes ----------

func _cabana(q: Vector2, giro: float) -> Node3D:
	var mad := Sala.velho("madeira")
	var branco := l._cor(Color(0.72, 0.78, 0.84), 0.0, 0.95)
	var g := l._grupo(q, giro)
	for b: Array in [[Vector3(-2.2, 1.3, 0), Vector3(0.14, 2.8, 4.0)], [Vector3(0, 1.3, 2.0), Vector3(4.4, 2.8, 0.14)], [Vector3(0, 1.3, -2.0), Vector3(4.4, 2.8, 0.14)]]:
		l._bloco(g, b[0], b[1], mad)
	l._bloco(g, Vector3(0.1, 2.78, 0), Vector3(5.0, 0.12, 4.6), Sala.velho("telha"), false, Vector3(0, 0, -0.08))
	l._bloco(g, Vector3(0.1, 2.93, 0), Vector3(5.1, 0.20, 4.7), branco, false, Vector3(0, 0, -0.08))
	l._bloco(g, Vector3(-1.4, 0.75, 0), Vector3(0.9, 0.1, 1.8), mad)
	l._luz(g, Vector3(-1.1, 1.7, 0.5), Color(1.0, 0.68, 0.36), 1.9, 8.0)
	_lampiao(g, Vector3(-1.4, 0.80, 0.55), true)
	return g

## Um lampiao de querosene. Devolve [no, vidro].
func _lampiao(pai: Node3D, p: Vector3, aceso: bool) -> Array:
	var n := Node3D.new()
	n.position = p
	pai.add_child(n)
	var ferro := Sala.velho("metal")
	l._roda(n, Vector3(0, 0.05, 0), 0.10, 0.10, ferro)
	l._roda(n, Vector3(0, 0.37, 0), 0.09, 0.05, ferro, 0.04)
	for k in 3:
		l._bloco(n, Vector3(cos(k * 2.1) * 0.085, 0.22, sin(k * 2.1) * 0.085), Vector3(0.012, 0.28, 0.012), ferro, false)
	var vidro := l._bola(n, Vector3(0, 0.21, 0), 0.068, l._cor(Color(1.0, 0.60, 0.25), 4.0) if aceso else l._cor(Color(0.20, 0.22, 0.24), 0.0, 0.2), 1.5)
	vidro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return [n, vidro]

func _casa() -> void:
	var g := _cabana(CASA, -0.9)
	caderno = _papel(g, Vector3(-1.4, 0.82, -0.3), "Ler o caderno de Noemi", "Caderno de Noemi", ["“Eles passam para o norte na primeira nevasca. O gelo aguenta, mas só numa linha.”", "“No inverno em que cheguei, ninguém marcou a linha. Quarenta e um entraram no lago. Ainda estão lá. Olhe para baixo, onde o gelo é escuro.”", "“Desde então acendo cinco lampiões. Eles aprenderam a seguir a luz. Gelo branco aguenta. Gelo escuro, só de passagem, sem parar.”", "“O de crista vem atrás deles. Na nevasca ele quase não enxerga: ele segue pegadas. Gelo escuro não guarda pegada.”"], func() -> void:
		if Missoes.avancar(MISSAO, 1):
			davi._tocar(Kit.som("item"), -6, 0.8)
			legenda.emit("Cinco lampiões na sacola. Os furos de Noemi ainda estão no gelo.", 5.0)
			abrigar(CASA + Vector2(3.0, 2.0))
			acertar())
	for k in 5:                                       # os lampioes, na prateleira
		l._bloco(g, Vector3(-1.98, 1.72, -1.3 + k * 0.65), Vector3(0.30, 0.03, 0.5), Sala.velho("madeira"), false)
	_placa_de_volta(INICIO + Vector2(3.2, 3), 0.0, "Segure para voltar ao planalto", "PLANALTO DAS ANTENAS")
	var pl := l._grupo(Vector2(6.6, 56), -0.3)
	l._bloco(pl, Vector3(0, 0.8, 0), Vector3(0.10, 1.8, 0.10), Sala.velho("madeira"))
	l._bloco(pl, Vector3(0, 1.45, 0.06), Vector3(1.9, 0.62, 0.05), Sala.velho("madeira"), false)
	l._placa(pl, tr("NÃO PARE NO ESCURO"), Vector3(0, 1.45, 0.10), 0.0024, Color(0.75, 0.10, 0.06))

func _abrigo_do_norte() -> void:
	var g := _cabana(ABRIGO, PI + 0.5)
	ultimo_ = _papel(g, Vector3(-1.4, 0.82, -0.3), "Ler a última página", "Última página de Noemi", ["“Trinta e oito chegaram este ano. Contei duas vezes, para acreditar.”", "“A quinta luz apagou. Os últimos ainda estão na outra margem, olhando para o escuro.”", "“O gelo lá mudou de cor desde ontem. Vou depressa, sem parar. Levo um lampião só. Se eu não voltar, a luz mostra onde é.”"], _leu_ultima)
	for k in 38:
		l._bloco(g, Vector3(-2.11, 1.35 + 0.42 * (k / 13), -1.7 + (k % 13) * 0.26), Vector3(0.02, 0.26, 0.03), l._cor(Color(0.72, 0.66, 0.54), 0.1, 0.9), false, Vector3(0.08 * sin(k * 2.0), 0, 0))
	var t := l._grupo(FIM + Vector2(2, -8.5), -0.1)
	fim_ = l._ponto(t, Vector3(0, 1.2, 0), "Segure para voltar ao planalto", 1.2, 2.4)
	l._bloco(fim_, Vector3(0, -0.2, 0), Vector3(0.12, 2.2, 0.12), Sala.velho("madeira"))
	l._bloco(fim_, Vector3(0, 0.65, 0.08), Vector3(1.9, 0.4, 0.06), Sala.velho("madeira"), false)
	l._placa(fim_, tr("PLANALTO DAS ANTENAS"), Vector3(0, 0.65, 0.12), 0.0026, Color(0.88, 0.84, 0.70))
	fim_.usado.connect(func() -> void:
		fim_.progresso = 0.0
		Missoes.avancar(MISSAO, 6)
		_sair())

func _os_lampioes() -> void:
	for i in 5:
		var g := Node3D.new()
		g.position = _em(FUROS[i])
		add_child(g)
		l._roda(g, Vector3(0, 0.015, 0), 0.24, 0.03, l._cor(Color(0.02, 0.05, 0.07), 0.0, 0.1))
		l._bloco(g, Vector3(0.05, 0.75, 0), Vector3(0.07, 1.6, 0.07), Sala.velho("madeira"), false, Vector3(0, 0, 0.05))
		l._bloco(g, Vector3(0.20, 1.52, 0), Vector3(0.42, 0.05, 0.05), Sala.velho("madeira"), false)
		l._bloco(g, Vector3(-0.10, 1.35, 0), Vector3(0.02, 0.45, 0.30), l._cor(Color(0.45, 0.06, 0.05), 0.0, 0.9), false, Vector3(0, 0, 0.1))
		var n := l._ponto(g, Vector3(0.34, 1.0, 0), "Segure para acender o lampião", 1.6, 2.4)
		var q := _lampiao(g, Vector3(0.36, 1.08, 0), true)
		var z := l._luz(g, Vector3(0.36, 1.35, 0), Color(1.0, 0.60, 0.27), 3.4, 13.0)
		z.light_volumetric_fog_energy = 2.0
		z.distance_fade_enabled = false
		n.usado.connect(_acender.bind(i))
		lampioes.append({"ponto": n, "luz": z, "no": q[0], "aceso": false})

# ---------- estado ----------

func acesos() -> int:
	return lampioes.filter(func(a: Dictionary) -> bool: return a.aceso).size()

func fim_s() -> float:
	return _curva.get_baked_length()

func repor() -> void:
	super()
	var p := passo()
	if p == 3:                                        # recomeca com o rebanho ainda na margem
		seguro = FUROS[2] + Vector2(1.6, 1.0)
		davi.reviver(_em(seguro, 0.05), PI)
	for i in 5:
		lampioes[i].aceso = p > 2 or p == 2 and eventos.get("acesos", 0) & (1 << i) != 0
	s = 0.0 if p < 4 else fim_s() * 0.55 if p == 4 else fim_s()
	if p == 3:
		s = 14.0
	pegadas.clear()
	peso.clear()
	for i in _trincas.size():
		_trincas[i] = Vector4.ZERO
	_por_trincas()
	for b in _buracos:
		b.queue_free()
	_buracos.clear()
	_caiu = -1.0
	_seguia = -1
	_susto = 0.0
	_firme = davi.global_position
	_ultima = Vector3.INF
	for i in bichos.size():
		var b := bichos[i]
		b._acao += 1
		b.ocupado = false
		b.parar()
		b.visible = true
		var q := _lugar(i)
		b.colocar(_em(q), _em(q + Vector2(0, -6)))
	rex.recolher()
	rex.set_physics_process(true)
	if p == 2 and acesos() >= 2:
		_soltar_rex()
	elif p == 3:
		rex.comecar(RONDA_G, 0)
		rex.ativar(_em(Vector2(-27, -20)), _em(Vector2(0, 0)))
	acertar()

func _soltar_rex() -> void:
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	var i := 0
	for k in RONDA_G.size():                          # nasce no ponto mais longe
		if p.distance_to(Vector2(RONDA_G[k][0], RONDA_G[k][1])) > p.distance_to(Vector2(RONDA_G[i][0], RONDA_G[i][1])):
			i = k
	rex.comecar(RONDA_G, i)
	rex.ativar(_em(Vector2(RONDA_G[i][0], RONDA_G[i][1])), _em(Vector2.ZERO))

func acertar() -> void:
	var p := passo()
	caderno.ativo = p == 1
	ultimo_.ativo = p == 5
	volta.ativo = p <= 2
	fim_.ativo = p == 6
	for a in lampioes:
		a.ponto.ativo = p == 2 and not a.aceso
		a.luz.visible = a.aceso
		a.no.visible = a.aceso

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	match passo():
		1: return CASA + Vector2(0.4, -0.2)
		2:
			for i in 5:
				if not lampioes[i].aceso:
					return FUROS[i]
		3: return Vector2(rex.global_position.x, rex.global_position.z) if rex.visible else Vector2.INF
		4: return FIM
		5: return ABRIGO + Vector2(-0.6, 0.2)
		6: return FIM + Vector2(2, -8.5)
	return Vector2.INF

func guia(_id: String) -> PackedVector2Array:         # a linha dos lampioes e o caminho; o mapa nao a entrega
	return PackedVector2Array()

func levando() -> Array:
	var r := []
	if passo() == 2:
		r.append(tr("Lampiões: %d de 5") % acesos())
	if passo() in [2, 3] and rex.visible:
		r.append(tr("Neve: suas pegadas ficam") if neve(_q(davi.global_position)) else tr("Gelo escuro: sem pegadas"))
	return r

func folha() -> Dictionary:
	return {"area": Rect2(-52, -96, 104, 204), "mato": 100, "vias": [], "marcas": [["Abrigo de Noemi", CASA], ["Abrigo do norte", ABRIGO], ["Lago", Vector2(0, 0)]], "saidas": [["O planalto das antenas", INICIO]]}

func em_perigo() -> bool:
	return rex.cacando() or passo() == 3

func _q(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

# ---------- o que acontece ----------

func _acender(i: int) -> void:
	var a := lampioes[i]
	a.ponto.progresso = 0.0
	if passo() != 2 or a.aceso:
		return
	a.aceso = true
	eventos["acesos"] = eventos.get("acesos", 0) | (1 << i)
	davi._tocar(Kit.som("gelo_acende"), -4, 1.0)
	abrigar(FUROS[i] + Vector2(1.2, 0.8))
	acertar()
	match acesos():
		1: _dizer("claro", "Olhe para baixo, onde o gelo é escuro.", 4.5)
		2:
			_soltar_rex()
			rex.falar("crio_grito", 14)
			legenda.emit("Um grito na nevasca. Ele achou as suas pegadas.", 4.5)
		5:
			Missoes.avancar(MISSAO, 2)
			legenda.emit("Debaixo do gelo, alguém ainda segura um lampião.", 5.0)
			_comeca_a_travessia()

func _comeca_a_travessia() -> void:
	seguro = FUROS[2] + Vector2(1.6, 1.0)
	guardar()
	bichos[0].falar("trombone", 12)
	_musica.play()
	acertar()
	var esta := _cena
	await _esperar(5.5)
	if esta == _cena and is_inside_tree():
		legenda.emit("O rebanho entrou no gelo, e ele foi atrás do filhote. Chame a atenção dele e corra para o gelo escuro.", 7.0)

func _leu_ultima() -> void:
	if not Missoes.avancar(MISSAO, 5):
		return
	acertar()
	var esta := _cena
	bichos[0].falar("trombone", 6)
	legenda.emit("Lá fora, o rebanho parou. Todos olham para as cinco luzes.", 5.5)
	await _esperar(6.0)
	if esta == _cena and is_inside_tree():
		legenda.emit("Seis, contando a que está debaixo do gelo.", 5.0)

# ---------- o rebanho ----------

func _rumo(d: float) -> Vector2:
	return (_curva.sample_baked(minf(d + 2.0, fim_s())) - _curva.sample_baked(maxf(0.0, minf(d, fim_s()) - 2.0))).normalized()

func _lugar(i: int) -> Vector2:
	var q: Array = REBANHO[i]
	if passo() < 3:
		return Vector2(16, 64) + Vector2(-q[1] * 1.9, -q[0] * 0.6).rotated(0.5)
	if s >= fim_s() - 0.5:
		return FIM + Vector2(-9.0 + (i % 4) * 4.0, 9.0 - 5.0 * (i / 4))
	var d := clampf(s + q[0], 0.0, fim_s())
	var r := _rumo(d)
	return _curva.sample_baked(d) + r * (s + q[0] - d) + Vector2(-r.y, r.x) * q[1]

func _andar_rebanho(dt: float) -> void:
	var ps := passo()
	var anda: bool = ps >= 3 and s < fim_s()
	if anda:
		s = minf(fim_s(), s + ANDAM * dt * (0.55 if ps == 3 and s > fim_s() * 0.55 else 1.0))
	for i in bichos.size():
		var b := bichos[i]
		var q := _lugar(i)
		var d := q - _q(b.global_position)
		if not anda:
			if d.length() < 1.6:
				b.parar()
				if not b.ocupado and _rng.randf() < dt * 0.06:
					b.agir("Alerta" if ps < 3 else "Baixar")
				continue
			b.ir(_em(q), 1.4)
			continue
		if d.length() > 16.0 and b.distancia(davi.global_position) > 34.0:      # ficou preso la atras: alcanca os outros na nevasca
			b.colocar(_em(q), _em(q + _rumo(s) * 4))
			continue
		if b.ocupado and d.length() > 2.5:
			b._acao += 1
			b.ocupado = false
		var r := _rumo(s + REBANHO[i][0])
		b.ir(_em(q + r * 5.0), clampf(ANDAM + d.dot(r) * 0.3, 0.4, 3.4))

# ---------- o cacador ----------

func _pisadas(p: Vector3) -> void:
	if _ultima != Vector3.INF and _ultima.distance_to(p) < 0.78:
		return
	var q := _q(p)
	var antes := _ultima
	_ultima = p
	if antes == Vector3.INF or not neve(q):
		return
	pegadas.append(Vector3(q.x, q.y, _t))
	var lado := 1.0 if _im % 2 else -1.0
	var r := Vector2(p.x - antes.x, p.z - antes.z).normalized()
	var o := q + Vector2(-r.y, r.x) * 0.13 * lado
	_marcas.set_instance_transform(_im % 260, Transform3D(Basis(Vector3.UP, atan2(-r.x, -r.y)), _em(o, 0.035)))
	_marcas.set_instance_color(_im % 260, Color(0.08, 0.11, 0.15, 0.85))
	_im += 1

## Por fora das janelas, pelo lado mais curto que ainda e lago.
func _contornar(de: Vector3, ate: Vector3) -> Vector3:
	if _cego_de_fome():
		return ate
	var a := _q(de)
	var b := _q(ate)
	var melhor := Vector2.INF
	for j: Array in JANELAS:
		var c: Vector2 = j[0]
		var perto := Geometry2D.get_closest_point_to_segment(c, a, b)
		if perto.distance_to(c) > j[1] + 1.4 or perto.distance_to(a) < 0.3 or perto.distance_to(b) < 0.3 or melhor != Vector2.INF and a.distance_to(c) > a.distance_to(melhor):
			continue
		var n := (b - a).normalized().orthogonal()
		if n.dot(perto - c) < 0:
			n = -n
		if lago(c + n * (j[1] + 3.0)) < 0.06:
			n = -n
		melhor = c + n * (j[1] + 3.0)
	return ate if melhor == Vector2.INF else _em(melhor)

func _cego_de_fome() -> bool:
	return rex.cacando() or _seguia >= 0

## A trilha mais nova por perto manda nele: vai de pegada em pegada ate a ultima.
func _farejar(dt: float) -> void:
	while not pegadas.is_empty() and _t - pegadas[0].z > VIDA_P:
		pegadas.pop_front()
		_seguia = maxi(-1, _seguia - 1)
	if not rex.ativo or rex.estado != Predador.ROTINA or rex.ocupado or Nivel.paz():
		if rex.estado != Predador.ROTINA:
			_seguia = -1
		return
	var aqui := _q(rex.global_position)
	if _seguia < 0:
		for i in range(pegadas.size() - 1, -1, -1):
			if Vector2(pegadas[i].x, pegadas[i].y).distance_to(aqui) < 7.0:
				_seguia = i
				rex.agir(rex._gesto(["Alerta"]), "crio_grito", 8)
				_dizer("segue", "Ele achou a sua trilha. Pise no gelo escuro para ela acabar.", 5.0)
				return
		if passo() == 3:
			_espreitar(dt)
		return
	while _seguia < pegadas.size() and Vector2(pegadas[_seguia].x, pegadas[_seguia].y).distance_to(aqui) < 2.2:
		_seguia += 1
	if _seguia >= pegadas.size():                     # a trilha acabou no gelo escuro
		_seguia = -1
		pegadas.clear()
		rex.parar()
		rex.agir(rex._gesto(["Alerta"]), "bufo", 6)
		return
	rex._parada = 1.0
	rex.ir(_em(Vector2(pegadas[_seguia].x, pegadas[_seguia].y)), 3.2 * Nivel.rapidez())

## Na travessia ele vai para o filhote, sem pressa. Se chegar, o rebanho estoura.
func _espreitar(dt: float) -> void:
	var f := bichos[-1]
	rex._parada = 1.0
	var d := rex.distancia(f.global_position)
	if d > 7.0:
		rex.ir(f.global_position, 2.1)
		_susto = maxf(0.0, _susto - dt)
		return
	rex.parar()
	_susto += dt
	if _susto > 1.6:
		_estouro()

func _estouro() -> void:
	_susto = -99.0
	var esta := _cena
	rex.falar("crio_grito", 14)
	for b in bichos:
		b.falar("trombone", 6)
	davi.cam.tremor = 1.2
	legenda.emit("O rebanho se assustou e voltou para a margem. Eles vão tentar de novo.", 5.0)
	await _esperar(4.0)
	if esta == _cena and is_inside_tree() and not davi.morto:
		renascer()

# ---------- o gelo cede ----------

func _celula(q: Vector2) -> Vector2i:
	return Vector2i((q / 2.0).floor())

func _pesar(dt: float, p: Vector3) -> void:
	var q := _q(p)
	if not no_gelo(q) or grosso(q) > 0.42:
		if davi.is_on_floor():
			_firme = p
		return
	var v := davi.mov.velocidade()
	var k := 0.10 if davi.mov.agachado else 0.42 if v < 0.3 else 0.34
	var c := _celula(q)
	var antes: float = peso.get(c, 0.0)
	var agora := antes + dt * k * (0.6 if Nivel.paz() else 1.0)
	peso[c] = agora
	for lim: float in [0.12, 0.40, 0.70]:
		if antes < lim and agora >= lim:
			davi._tocar(Kit.som("gelo_racha"), -8 + lim * 12, randf_range(0.9, 1.15))
			_trincar(q, 1.6 + lim * 2.6, 0.4 + lim * 0.7)
			Ruido.emitir(p, 5.0 + lim * 5.0)
			_dizer("racha", "O gelo está cedendo. Não pare: siga em frente, ou abaixe-se.", 4.0)
	if agora >= 1.0:
		_afundar(q)

func _afundar(q: Vector2) -> void:
	peso.erase(_celula(q))
	_buraco(q, 1.2)
	eventos["afundou"] = eventos.get("afundou", 0) + 1
	davi._tocar(Kit.som("lago_quebra"), 4, 1.0)
	davi.cam.tremor = 1.2
	davi.ferir(Nivel.dano(1), Vector3(q.x, -1, q.y), REGRA_G)
	if davi.morto:
		return
	davi.global_position = _firme + Vector3.UP * 0.05
	davi.velocity = Vector3.ZERO
	davi.reset_physics_interpolation()
	legenda.emit("Água gelada até o pescoço. Você se arrasta de volta para o gelo branco.", 4.5)

func _buraco(q: Vector2, raio: float) -> void:
	var g := Node3D.new()
	g.position = Vector3(q.x, 0.012, q.y)
	add_child(g)
	var agua := l._cor(Color(0.006, 0.016, 0.022), 0.0, 0.04)
	l._roda(g, Vector3.ZERO, raio, 0.012, agua)
	var placa := l._cor(Color(0.48, 0.60, 0.66), 0.0, 0.25)
	for k in 9:
		var a := k * TAU / 9 + _rng.randf_range(-0.2, 0.2)
		var t := raio * _rng.randf_range(0.28, 0.5)
		l._bloco(g, Vector3(cos(a), 0.05, sin(a)) * Vector3(raio, 1, raio) * _rng.randf_range(0.85, 1.05), Vector3(t, 0.09, t * 0.8), placa, false, Vector3(_rng.randf_range(-0.6, 0.6), a, _rng.randf_range(-0.6, 0.6)))
	_buracos.append(g)
	_trincar(q, raio * 3.4, 1.0)

## Meia tonelada em cima de gelo fino: dura um instante.
func _pesar_rex(dt: float) -> void:
	if _caiu >= 0:
		_na_agua(dt)
		return
	if not rex.ativo or not _cego_de_fome():
		return
	var q := _q(rex.global_position)
	if not no_gelo(q) or grosso(q) > 0.34:
		return
	var c := Vector2i(999, 0)
	peso[c] = peso.get(c, 0.0) + dt
	if peso[c] > 0.45 and fmod(peso[c], 0.4) < dt:
		davi._tocar(Kit.som("gelo_racha"), 0, 0.8)
		_trincar(q, 3.5, 0.8)
	if peso[c] < 1.1:
		return
	peso.erase(c)
	_caiu = 0.0
	_caiu_em = rex.global_position
	rex.ativo = false
	rex._acao += 1
	rex._golpe = -1.0
	rex.parar()
	rex.ocupado = true
	rex.set_physics_process(false)
	_buraco(q, 2.6)
	davi._tocar(Kit.som("lago_quebra"), 8, 0.7)
	davi.cam.tremor = 1.5
	rex.falar("crio_grito", 14)
	rex.anim.speed_scale = 1.0
	rex.anim.play("Rugir", 0.1)
	eventos["quebrou"] = eventos.get("quebrou", 0) + 1

func _recuar() -> void:
	var esta := _cena
	await _esperar(0.9)
	if esta == _cena and is_inside_tree() and rex.cacando() and _caiu < 0:
		rex._golpe = -1.0
		_seguia = -1
		pegadas.clear()
		rex._largar(davi.global_position)

func _na_agua(dt: float) -> void:
	var antes := _caiu
	_caiu += dt
	if _caiu < 4.2:
		var k := smoothstep(0.0, 0.5, _caiu)
		rex.global_position.y = _caiu_em.y - 1.75 * k + 0.16 * sin(_caiu * 5.0) * k
		rex.rotation.x = 0.28 * k
		if int(antes / 1.3) != int(_caiu / 1.3):
			rex.anim.play("Rugir", 0.2)
			rex.falar("crio_grito", 8)
			davi._tocar(Kit.som("agua2"), 0, 0.7)
	elif _caiu < 5.4:                                 # sai pelo outro lado
		var k := smoothstep(4.2, 5.4, _caiu)
		var fora := ((_caiu_em - davi.global_position) * Vector3(1, 0, 1)).normalized()
		rex.anim.play("Andar", 0.2)
		rex.global_position = _caiu_em + fora * 4.6 * k - Vector3.UP * 1.75 * (1.0 - k)
		rex.rotation = Vector3(0.28 * (1.0 - k), atan2(-fora.x, -fora.z), 0)
	else:
		_caiu = -1.0
		rex.rotation.x = 0.0
		rex.set_physics_process(true)
		rex.ativo = true
		rex.ocupado = false
		_seguia = -1
		pegadas.clear()
		if passo() == 3:
			_foi_embora()
		else:
			rex._largar(davi.global_position)
			legenda.emit("Molhado e tremendo, ele se afasta. Por enquanto.", 4.0)

func _foi_embora() -> void:
	rex.estado = Predador.DESISTE
	var fora := _em(Vector2(signf(rex.global_position.x + 0.01) * 34, rex.global_position.z))
	rex.ir(fora, 4.4)
	rex.sossego = true
	Missoes.avancar(MISSAO, 3)
	abrigar(LINHA[4] + Vector2(1.6, 1.0))
	acertar()
	legenda.emit("Ele sai da água tremendo e vai embora. O filhote ainda está de pé.", 5.0)
	var esta := _cena
	await _esperar(7.0)
	if esta == _cena and is_inside_tree():
		rex.recolher()

func _physics_process(dt: float) -> void:
	_t += dt
	_neve.global_position = davi.global_position + Vector3(-7, 5, -1.5)
	_andar_rebanho(dt)
	if davi.morto:
		return
	var p := davi.global_position
	var ps := passo()
	_pisadas(p)
	_pesar(dt, p)
	_farejar(dt)
	_pesar_rex(dt)
	_pulsar(dt)
	if ps == 2 and p.z < 48:
		_dizer("gelo", "Gelo branco aguenta. Gelo escuro quebra com quem para em cima.", 5.0)
	if ps == 4 and p.z < -52 and s >= fim_s() * 0.9:
		if Missoes.avancar(MISSAO, 4):
			abrigar(FIM + Vector2(0, 8))
			acertar()
			legenda.emit("Todos chegaram. O filhote também.", 4.5)

# ---------- no planalto das antenas ----------

static func montar(c: Regiao) -> void:
	var l_: Lugares = c.l
	var g := l_._grupo(ONDE, 0.5)
	var mad := Sala.velho("madeira")
	for x: float in [-0.35, 0.35]:
		l_._bloco(g, Vector3(x, 0.10, 0), Vector3(0.07, 0.10, 2.4), mad, false)
	l_._bloco(g, Vector3(0, 0.26, 0.1), Vector3(0.95, 0.08, 1.7), mad)
	l_._bloco(g, Vector3(0, 0.50, 0.4), Vector3(0.7, 0.42, 0.7), l_._cor(Color(0.34, 0.26, 0.17), 0, 1.0), false)
	l_._bloco(g, Vector3(0.7, 0.9, -0.9), Vector3(0.07, 2.0, 0.07), mad, false)
	l_._bloco(g, Vector3(0.88, 1.6, -0.9), Vector3(0.36, 0.5, 0.02), l_._cor(Color(0.45, 0.06, 0.05), 0.05, 1.0), false, Vector3(0, 0, 0.1))
	l_._roda(g, Vector3(0, 0.75, 0.3), 0.10, 0.08, Sala.velho("metal"))
	l_._bola(g, Vector3(0, 0.88, 0.3), 0.068, l_._cor(Color(1.0, 0.60, 0.25), 4.0), 1.5)
	l_._roda(g, Vector3(0, 1.02, 0.3), 0.09, 0.05, Sala.velho("metal"), 0.04)
	l_._luz(g, Vector3(0, 1.15, 0.2), Color(1.0, 0.62, 0.30), 1.6, 6.0)
	if Missoes.feita(MISSAO):
		return
	var e := l_._ponto(g, Vector3(0, 0.9, -0.2), "Segure para seguir as marcas do trenó", 1.0, 2.6)
	e.usado.connect(func() -> void:
		e.progresso = 0.0
		if c.em_perigo() or c.eventos.has("vai"):
			return
		c.eventos["vai"] = 37
		Missoes.achar(MISSAO)
		c.abrigar(ONDE + Vector2(2.2, 1.6))
		c.terminou.emit())

static func chamar(c: Regiao) -> void:
	Missoes.achar(MISSAO)
	c.legenda.emit("[rádio] — No planalto das antenas há um trenó parado, com um lampião aceso. Ninguém voltou para apagar.", 6.5)
