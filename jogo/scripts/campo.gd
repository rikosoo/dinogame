class_name Campo
extends Regiao
## Noite na Floresta dos Sussurros: mata, campo com nevoa, charco de arvores mortas e a torre.
## O jogador caminha de z = +92 ate z = -92.

const LIM := 104.0
const LUA := Vector3(-0.22, 0.42, -1.0)

const LAGO := Vector2(10, -27)    # centro do lago, no charco
const POSTO := Vector2(38, 31)   # centro do posto cientifico, no campo

var torre := Vector3.ZERO
var posto := Posto.new()
var _patamar := NAN              # altura do chao em volta do posto
var _r1 := FastNoiseLite.new()
var _r2 := FastNoiseLite.new()
var _insetos: AudioStreamPlayer
var _calado := 0.0
var bando := Bando.new()
var _raptores: Array[Predador] = []
var _rapt_prox := 6.0
var _rapt_olhado := 0.0
var _rapt_ativo: Predador
var _rex: Rex
var _ptero: Predador
var _espino: Espino
var agua := NAN                  # altura da superficie do lago
var _lago_mat: ShaderMaterial
var _aneis: Array[Vector4] = []
var _tensao: AudioStreamPlayer
var _obst := {}                  # troncos e pedras em celulas de 4 m, para os animais desviarem
var _seguro := 92.0              # z do ultimo ponto seguro
var _dica := {}
var _lampada: OmniLight3D
var _troncos: Array[Vector2] = []
var _n_itens := 0
var _socorro := 6.0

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
	if not is_nan(agua):
		h = _escavar(h, x, z)
	h -= 14.0 * smoothstep(-89.0, -101.0, z)                                            # atras da torre, o barranco para o vale
	if not is_nan(_patamar):
		h = lerpf(_patamar, h, smoothstep(1.5, 8.0, _do_posto(x, z)))
	return h

## O lago: [distancia ao centro, em raios; metros de agua]. Um braco raso alaga a trilha.
func _lago(x: float, z: float) -> Vector2:
	var o := _r2.get_noise_2d(x * 0.6, z * 0.6) * 0.14
	var e := Vector2((x - LAGO.x) / 16.0, (z - LAGO.y) / 10.0).length() + o
	var v := Vector2((x + 8.0) / 12.5, (z - LAGO.y) / 7.0).length() + o
	return Vector2(minf(e, v), maxf(3.4 * (1.0 - smoothstep(0.35, 1.0, e)), 0.46 * (1.0 - smoothstep(0.66, 1.0, v))))

func fundura(x: float, z: float) -> float:
	return _lago(x, z).y if x > -24 and x < 30 and z > -40 and z < -14 else 0.0

func _escavar(h: float, x: float, z: float) -> float:
	var l := _lago(x, z)
	h = lerpf(maxf(h, agua + 0.10), h, smoothstep(1.35, 1.9, l.x))      # margem sempre acima da agua
	return lerpf(h, agua - l.y, 1.0 - smoothstep(0.98, 1.12, l.x))

func molhado(p: Vector3) -> bool:
	return p.y < agua and fundura(p.x, p.z) > 0.05

## Abre um anel na agua.
func onda(p: Vector3, forca: float) -> void:
	_aneis.push_back(Vector4(p.x, p.z, Time.get_ticks_msec() / 1000.0, forca))
	if _aneis.size() > 12:
		_aneis.pop_front()
	_lago_mat.set_shader_parameter("aneis", _aneis)

func _encher_lago() -> void:
	add_to_group("lago")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in range(-26, 32):
		for j in range(-42, -12):
			if _lago(i + 0.5, j + 0.5).x < 1.2:
				for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
					st.add_vertex(Vector3(i + q[0], agua, j + q[1]))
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
	st.set_material(_lago_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# daqui para o fundo ninguem passa a pe
	var c := StaticBody3D.new()
	c.collision_layer = 8
	add_child(c)
	var borda: Array[Vector2] = []
	for i in 40:
		var dir := Vector2.from_angle(TAU * i / 40.0)
		var r := 1.0
		while fundura(LAGO.x + dir.x * (r + 0.2), LAGO.y + dir.y * (r + 0.2)) > 1.3:
			r += 0.2
		borda.append(LAGO + dir * r)
	for i in 40:
		var a := borda[i]
		var b := borda[(i + 1) % 40]
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(a.distance_to(b) + 0.2, 6, 0.4)
		f.shape = s
		f.position = Vector3((a.x + b.x) / 2, agua, (a.y + b.y) / 2)
		f.rotation.y = -(b - a).angle()
		c.add_child(f)

## Distancia ate as paredes do posto (0 dentro).
func _do_posto(x: float, z: float) -> float:
	return Vector2(maxf(0, absf(x - POSTO.x) - Posto.LX), maxf(0, absf(z - POSTO.y) - Posto.LZ)).length()

## Distancia ate o caminho de terra que liga a trilha a porta.
func _do_caminho(x: float, z: float) -> float:
	var a := Vector2(trilha(POSTO.y - 4), POSTO.y - 4)
	var b := Vector2(POSTO.x - Posto.LX - 1, POSTO.y)
	var p := Vector2(x, z + sin(x * 0.35) * 0.9)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))

## O corpo do T. rex nao cabe a menos de 2,6 m das paredes. Atras do posto e mata: ele so passa pela frente.
func _fora_do_posto(p: Vector3) -> Vector3:
	var mx := Posto.LX + 2.6
	var norte := POSTO.y - Posto.LZ - 2.6
	if absf(p.x - POSTO.x) >= mx or p.z <= norte:
		return p
	var oeste := p.x - (POSTO.x - mx)
	var leste := POSTO.x + mx - p.x
	var cima := p.z - norte
	if cima <= minf(oeste, leste):
		return Vector3(p.x, p.y, norte)
	return Vector3(POSTO.x + (-mx if oeste < leste else mx), p.y, p.z)

func _rodear_posto(de: Vector3, ate: Vector3) -> Vector3:
	if not _corta_posto(de, ate):
		return ate
	if _corta_posto(de, de):                      # encostou na parede: primeiro se afasta
		return _fora_do_posto(de)
	var melhor := ate
	var menor := INF
	for i in 2:
		var q: Array[Vector3] = [Vector3(POSTO.x - Posto.LX - 3.4, 0, POSTO.y - Posto.LZ - 3.4), Vector3(POSTO.x + Posto.LX + 3.4, 0, POSTO.y - Posto.LZ - 3.4)]
		if _corta_posto(de, q[i]):
			continue
		var custo := de.distance_to(q[i]) + (q[i].distance_to(q[1 - i]) + q[1 - i].distance_to(ate) if _corta_posto(q[i], ate) else q[i].distance_to(ate))
		if custo < menor:
			menor = custo
			melhor = q[i]
	return melhor

func _corta_posto(a: Vector3, b: Vector3) -> bool:
	var r := Rect2(POSTO - Vector2(Posto.LX + 1.5, Posto.LZ + 1.5), Vector2(Posto.LX * 2 + 3, 30))
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	if r.has_point(p) or r.has_point(q):
		return true
	var c: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(p, q, c[i], c[(i + 1) % 4]) != null:
			return true
	return false

func _limpo(x: float, z: float) -> bool:
	return _do_posto(x, z) > 0.8 and _do_caminho(x, z) > 1.0 and fundura(x, z) < 0.16

func piso(p: Vector3) -> Array:
	if molhado(p):
		return ["Água", 1.15]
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
	var nivel := 99.0
	for z in range(-33, -20, 2):
		nivel = minf(nivel, altura(trilha(z), z))
	agua = nivel + 0.12
	_patamar = altura(POSTO.x, POSTO.y)
	_luz()
	_terreno()
	_montanhas([[330.0, 62.0, 8.0], [560.0, 125.0, 20.0], [900.0, 235.0, 45.0]], Color(0.075, 0.185, 0.195), Color(0.030, 0.068, 0.078))
	_encher_lago()
	_mata()
	_erguer_posto()
	_torre_radio()
	_criar_davi(Vector2(trilha(92), 92), atan2(trilha(92) - trilha(82), 10.0))
	_insetos = Kit.fonte(self, "insetos_loop", -17)
	_insetos.play()
	Kit.fonte(self, "vento_loop", -13).play()
	_suprimentos()
	_tensao = Kit.fonte(self, "perseguicao_loop", -60)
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
	_volume_nevoa(Vector3(230, 26, 230), Vector3(0, 9, 0), 0.058, 3.6, -0.5, Color(0.50, 0.80, 0.80))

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
			var t := 1.0 - smoothstep(0.7, 2.2, minf(absf(x - trilha(z)), _do_caminho(x, z) + 0.3) + _r2.get_noise_2d(x * 4, z * 4))
			st.set_color(Color(t, 0, 0))
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, altura(x, z), z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for k in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/chao_mata.gdshader")
	for q: String in ["folhico", "mato"]:
		m.set_shader_parameter({"folhico": "folhas", "mato": "terra"}[q], load("res://texturas/%s.png" % q))
		m.set_shader_parameter({"folhico": "folhas_n", "mato": "terra_n"}[q], load("res://texturas/%s_n.png" % q))
	m.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	add_child(mi)
	mi.create_trimesh_collision()
	var vale := MeshInstance3D.new()      # o vale la embaixo, onde a manada passa
	var pl := PlaneMesh.new()
	pl.size = Vector2(700, 260)
	pl.material = Kit.material("mato")
	vale.mesh = pl
	vale.position = Vector3(0, 1.5, -230)
	add_child(vale)
	_estacas()
	for q in [[Vector3(98, 20, 0), Vector3(1, 80, 220)], [Vector3(-98, 20, 0), Vector3(1, 80, 220)], [Vector3(0, 20, 98), Vector3(220, 80, 1)], [Vector3(0, 20, -98), Vector3(220, 80, 1)]]:
		_parede(q[0], q[1])

## Estacas da Genesis: marcam a trilha com uma luz fraca.
func _estacas() -> void:
	for i in 9:
		var z := 84.0 - i * 20.5
		if z < 44 and z > -8:
			continue            # no campo aberto elas sumiram
		_estaca(trilha(z) + (1.7 if i % 2 == 0 else -1.7), z, i)

func _estaca(x: float, z: float, i := 0) -> void:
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
		var onde := _tr(x, z, e, 0.1, 0.05)
		if _do_posto(x, z) < 3 or _do_caminho(x, z) < 2 or fundura(x, z) > 0.22:
			continue                    # o sorteio segue igual, so nao planta
		_obstaculo(x, z, 0.3)
		arv[tipo].append(onde)
		if d < 45:
			_tronco_fisico(corpo, x, z, e)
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
		var s := _tr(x, z, _rng.randf_range(0.7, 1.75) * (1.15 if d < 5 else 1.0), 0.04, 0.15)
		if _limpo(x, z):
			sam.append(s)
	for i in 30000:
		var x := _rng.randf_range(-62, 62)
		var z := _rng.randf_range(-97, 97)
		var d := absf(x - trilha(z))
		var campo := z < 48 and z > -12
		if d < 1.1 or (not campo and _rng.randf() > 0.22):
			continue
		var c := _tr(x, z, _rng.randf_range(0.8, 1.6) * (1.25 if campo and d > 3 else 0.8))
		if _limpo(x, z):
			cap.append(c)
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
			if _do_posto(x, z) < 2 or _do_caminho(x, z) < 1.8 or fundura(x, z) > 0.1:
				continue
			l.append(t)
			_obstaculo(x, z, 0.75 * t.basis.get_scale().x)
			var f := CollisionShape3D.new()
			f.shape = Kit.malha(nome).create_convex_shape(true, true)
			f.transform = t
			corpo.add_child(f)
		_espalhar(nome, l)
	var tr := []
	for q in [[4.6, 74.0], [-5.4, 58.0], [5.0, -12.0], [-5.8, -38.5], [6.2, -47.0]]:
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

## O posto no meio do campo: e preciso atravessar o territorio do T. rex para chegar nele.
func _erguer_posto() -> void:
	posto.position = Vector3(POSTO.x, _patamar, POSTO.y)
	add_child(posto)
	posto.entrar.connect(func() -> void:
		if davi.controle:
			davi.controle = false
			viajar.emit())
	for x in range(-7, 8, 2):                     # os animais contornam o predio
		for z in range(-6, 7, 2):
			if absi(x) > 5 or absi(z) > 4:
				_obstaculo(POSTO.x + x, POSTO.y + z, 2.0)
	for t: float in [0.30, 0.68]:                 # estacas acesas no caminho
		var a := Vector2(trilha(POSTO.y - 4), POSTO.y - 4).lerp(Vector2(POSTO.x - Posto.LX - 1, POSTO.y), t)
		_estaca(a.x, a.y - 1.9)

## Tudo que precisa sobreviver a uma visita ao posto.
func estado() -> Dictionary:
	var levados := range(_n_itens)
	for p: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if p.has_meta("id") and not p.pego and not p.is_queued_for_deletion():
			levados.erase(p.get_meta("id"))
	return {"eventos": eventos.duplicate(), "seguro": _seguro, "dica": _dica.duplicate(), "levados": levados, "bando": bando.acabado}

## Sai pela porta dos fundos do posto, com o mundo como estava.
func voltar(e: Dictionary) -> void:
	eventos = e.eventos
	eventos["posto"] = true
	eventos["rex"] = "silencio" if eventos.get("rex") != "rugiu" else "rugiu"
	eventos["rex_saiu"] = true                    # ele anda por ai: barulho no campo o traz de volta
	_seguro = e.seguro
	_dica = e.dica
	bando.acabado = e.bando
	if eventos.get("ptero", "") != "":
		eventos["ptero"] = "saiu"
		_ptero.recolher()
	for p: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if p.get_meta("id") in e.levados:
			p.remove_from_group("pegaveis")
			p.queue_free()
	posto.ligar()
	var x := POSTO.x + 3.0
	var z := POSTO.y - Posto.LZ - 1.6
	davi.reviver(Vector3(x, altura(x, z) + 0.05, z), 0.75)
	guardar()
	legenda.emit("A luz do posto voltou. Dá para ver de longe.", 5.0)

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

func _animais() -> void:
	bando.davi = davi
	for i in 3:
		var r: Predador = _novo("deinonychus", Vector3(60 + i * 3, 0, 80), 1.3, Predador.new())
		_raptores.append(r)
	bando.membros = _raptores
	add_child(bando)
	bando.comecou.connect(func() -> void:
		eventos["caca"] = "cercado"
		_dizer("bando", "Eles estão em volta. Não dê as costas."))
	bando.acabou.connect(func() -> void: eventos["caca"] = "escapou")
	_rex = _novo("trex", Vector3(-66, 0, 4), 1.0, Rex.new())
	_rex.rodear = _rodear_posto
	_rex.fora = _fora_do_posto
	_rex.rugiu.connect(func() -> void:
		eventos["rex"] = "rugiu"
		_dizer("rex", "Corra para as árvores."))
	_rex.saiu.connect(func() -> void:
		if eventos.get("rex") != "rugiu":
			eventos["rex"] = "silencio"
		eventos["rex_saiu"] = true
		_calado = 0)
	_ptero = _novo("quetzalcoatlus", Vector3.ZERO, 1.12, Predador.new())
	_espino = _novo("spinosaurus", Vector3(LAGO.x, 0, LAGO.y), 1.0, Espino.new())
	_espino.fundura = fundura
	_espino.centro_lago = LAGO
	_espino.agua = agua
	_espino.molhar = onda
	_espino.mergulhar()
	_espino.preparar(davi)
	_espino.recolher()
	predadores.append(_espino)
	_espino.curioso.connect(func() -> void: _dizer("vau", "Ele sente a água se mexer. Pare, ou ande devagar."))
	_espino.bramiu.connect(func() -> void:
		eventos["espino"] = "atacou"
		_dizer("bramido", "Saia da água!"))
	for v: Predador in _raptores + [_rex, _ptero]:
		v.desviar = desviar
		v.coberto = no_capim
		v.preparar(davi)
		v.recolher()
		predadores.append(v)
	_ptero.atingido.connect(func(_t: String) -> void: _espantar_ptero())
	_por_ptero()
	# manada que passa atras da torre, em fila
	for i in 4:
		var esc: float = [1.0, 0.92, 0.45, 1.05][i]
		var b := _novo("brachiosaurus", Vector3(-88 - i * 15.0 + (5.0 if i == 2 else 0.0), 0, -122 - i % 2 * 9.0), esc)
		b.altura = func(_x: float, _z: float) -> float: return 1.5
		b.colocar(b.global_position, b.global_position + Vector3.RIGHT)
		b.visible = false
		b.set_meta("manada", true)

## Caixas da Genesis e pedras soltas ao longo da trilha.
func _suprimentos() -> void:
	for q in [[86.0, 2.6, ["gravador", "sinalizador", "curativo"]], [50.5, -2.8, ["sinalizador", "curativo"]], [-15.0, 2.7, ["sinalizador"]]]:
		var x: float = trilha(q[0]) + q[1]
		var y := altura(x, q[0])
		Kit.caixa(self, Vector3(x, y + 0.24, q[0]), Vector3(0.95, 0.52, 0.6), "metal").rotation.y = 0.3
		var l := OmniLight3D.new()
		l.position = Vector3(x, y + 1.0, q[0])
		l.light_color = Color(1, 0.72, 0.38)
		l.light_energy = 0.8
		l.omni_range = 3.2
		add_child(l)
		for i in q[2].size():
			var t: String = q[2][i]
			var deitado := Vector3(PI / 2, 0.8, 0) if t == "sinalizador" else Vector3(0, PI + 0.4 * i, 0)
			Pegavel.criar(self, t, Vector3(x - 0.28 + i * 0.28, y + (0.52 if t == "sinalizador" else 0.56), q[0] + 0.02 * i), deitado)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for z: float in [89, 84, 80, 73, 66, 59, 52, 44, 34, 24, 12, 2, -8, -17.5, -19, -46]:
		var x := trilha(z) + rng.randf_range(0.5, 1.2) * (1 if rng.randf() < 0.5 else -1)
		Pegavel.criar(self, "pedra", Vector3(x, altura(x, z) + 0.03, z), Vector3(0, rng.randf() * TAU, 0))
	for p in get_children():
		if p is Pegavel:
			p.set_meta("id", _n_itens)
			_n_itens += 1

func _espantar_ptero() -> void:
	if _ptero.ativo and eventos.get("ptero", "") != "saiu":
		eventos["ptero"] = "saiu"
		_ptero._golpe = -1.0
		_ptero.ocupado = false
		_ptero.ir(Vector3(trilha(-36) - 46, 0, -48), _ptero.dados.ronda * 1.5)

func _por_ptero() -> void:
	_ptero.ativar(Vector3(trilha(-36) - 5.5, 0, -36.5))
	_ptero.rotation.y = -0.9
	_ptero.reset_physics_interpolation()

func _obstaculo(x: float, z: float, r: float) -> void:
	var c := Vector2i(floori(x / 4), floori(z / 4))
	if not _obst.has(c):
		_obst[c] = []
	_obst[c].append(Vector3(x, z, r))

## Empurra um animal para fora dos troncos, escorregando de lado para nunca travar de frente.
func desviar(p: Vector3, raio: float) -> Vector3:
	var c := Vector2i(floori(p.x / 4), floori(p.z / 4))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for o: Vector3 in _obst.get(c + Vector2i(i, j), []):
				var d := Vector2(p.x - o.x, p.z - o.y)
				var folga := raio + o.z - d.length()
				if folga > 0:
					var n := d.normalized() if d.length() > 0.001 else Vector2.RIGHT
					d = n * folga + n.orthogonal() * 0.03
					p += Vector3(d.x, 0, d.y)
	return p

func no_capim(p: Vector3) -> bool:
	return p.z < 46 and p.z > -10 and absf(p.x - trilha(p.z)) > 1.8

## Uma dica por situacao, so na primeira vez.
func _dizer(chave: String, texto: String) -> void:
	if not _dica.has(chave):
		_dica[chave] = true
		legenda.emit(texto, 4)

func renascer() -> void:
	_devolver()
	bando.recolher()
	_rex.recolher()
	_espino.recolher()
	_rapt_ativo = null
	_rapt_prox = 7.0
	_rapt_olhado = 0.0
	_calado = 0.0
	eventos.erase("rex_saiu")
	if _seguro > 60:
		bando.acabado = false
		eventos.erase("caca")
		eventos["raptor"] = 0
	if _seguro > -10:
		eventos.erase("rex")
	if _seguro > -50:
		eventos.erase("ptero")
		_ptero.recolher()
		_por_ptero()
	eventos["mortes"] = eventos.get("mortes", 0) + 1
	var x := trilha(_seguro)
	davi.reviver(Vector3(x, altura(x, _seguro) + 0.05, _seguro), atan2(x - trilha(_seguro - 8), 8.0))

func _process(dt: float) -> void:
	_lampada.light_energy = 9.0 if fmod(Time.get_ticks_msec() / 1000.0, 2.4) < 0.55 else 0.0
	_calado = maxf(0.0, _calado - dt)
	_lago_mat.set_shader_parameter("agora", Time.get_ticks_msec() / 1000.0)
	_insetos.volume_db = move_toward(_insetos.volume_db, -60.0 if _calado > 0 else -17.0, dt * (60.0 if _calado > 0 else 9.0))
	var perigo := (bando.ativo or _rex.ativo and _rex.estado in [Predador.ALERTA, Predador.ATAQUE] or _espino.ativo and _espino.estado in [Predador.ALERTA, Predador.ATAQUE]) and not davi.morto
	_tensao.volume_db = move_toward(_tensao.volume_db, -13.0 if perigo else -60.0, dt * (45.0 if perigo else 12.0))
	if perigo and not _tensao.playing:
		_tensao.play()
	elif _tensao.volume_db <= -59 and _tensao.playing:
		_tensao.stop()

func _physics_process(dt: float) -> void:
	var p := davi.global_position
	davi.agua = maxf(0.0, agua - p.y) if fundura(p.x, p.z) > 0 else 0.0
	if davi.morto:
		return
	for z: float in [49.0, -14.0, -54.0]:
		if p.z < z and _seguro > z and not bando.ativo and not (_rex.ativo and _rex.estado in [Predador.ALERTA, Predador.ATAQUE]):
			_seguro = z
			guardar()
	if not bando.ativo:
		_espreitar(dt, p)
		if not bando.acabado and p.z > 52 and (p.z < 71 or p.z < 78 and eventos.get("raptor", 0) > 0 and _rapt_ativo == null):
			_cacada()
	if p.z < 47 and not eventos.has("rex"):
		eventos["rex"] = "espera"
		_cena_rex()
	if _ptero.ativo:
		_vigiar_ptero(dt, p)
	if not _espino.ativo and p.z < -4 and p.z > -52:
		_espino.ativar(Vector3(LAGO.x + 4, 0, LAGO.y - 1), Vector3(LAGO.x - 8, 0, LAGO.y + 2))
	elif _espino.ativo and p.z < -60:
		_espino.recolher()
	if p.z < -15.5 and p.z > -30 and not eventos.has("lago"):
		eventos["lago"] = "chegou"
		_dizer("lago", "A trilha está alagada. Alguma coisa nada ali.")
	if p.z < -35 and eventos.has("lago") and not eventos.has("espino"):
		eventos["espino"] = "passou"
	if not posto.ligado and p.z < 45 and p.z > -4:   # o alto-falante do posto chama quem esta no campo
		_socorro -= dt
		if _socorro < 0 and not _rex.ativo:
			_socorro = 26.0
			posto.chamar()
			if p.distance_to(posto.global_position) < 48:
				_dizer("posto", "— Socorro. Tem alguém aí? Eu estou aqui embaixo.")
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
	if _rapt_prox > 0 or p.z < 50 or bando.acabado:
		return
	# escolhe um lugar a frente, fora da trilha
	var alvo := Vector3.ZERO
	for i in 14:
		var z := maxf(38.0, p.z - _rng.randf_range(12, 19))
		alvo = Vector3(trilha(z) + (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(0.2, 2.4), 0, z)
		if _a_vista(alvo):
			break
	_rapt_ativo = _raptores[0]
	_rapt_ativo.ativar(alvo, p)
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
	if bando.ativo or _rapt_ativo != r:
		return
	r.recolher()
	_rapt_ativo = null
	_rapt_prox = _rng.randf_range(9, 17)

func _cacada() -> void:
	_rapt_ativo = null
	bando.iniciar()

func _ouvir(pos: Vector3, alcance: float) -> void:
	if davi.morto:
		return
	if molhado(pos):
		onda(pos, clampf(alcance / 9.0, 0.35, 1.2))
	# correr na mata chama o bando antes da hora
	if alcance > 13 and pos.z > 58 and pos.z < 86 and not bando.ativo and not bando.acabado and is_physics_processing():
		_cacada()
	# e correr no campo traz o T. rex de volta
	if alcance > 13 and pos.z < 45 and pos.z > -6 and eventos.get("rex", "") == "espera":
		eventos["rex"] = "correu"       # nem espera: vem cortar o caminho
		_calado = 120
		_rex.entrar(Vector3(trilha(pos.z) - 32, 0, clampf(pos.z - 25, 0, 30)), [Vector3(trilha(12), 0, 12), Vector3(20, 0, 24), Vector3(-10, 0, 6), Vector3(60, 0, 8)])
		_rex.atencao = 0.8
		_rex.ultimo = pos
	elif alcance > 13 and pos.z < 40 and pos.z > -6 and eventos.has("rex_saiu") and not _rex.ativo:
		eventos.erase("rex_saiu")
		_calado = 90
		_rex.entrar(Vector3(-50, 0, 12), [Vector3(clampf(pos.x, -40, 40), 0, clampf(pos.z, 0, 36)), Vector3(-10, 0, 6), Vector3(60, 0, 8)])

# ---------- T. rex: o silencio vem antes ----------
func _cena_rex() -> void:
	_calado = 120
	var vida: int = eventos.get("mortes", 0)
	await _esperar(3.0)
	var som := Kit.fonte3d(self, 160, 4)
	for i in 4:                      # so pisadas, sem nada visivel
		som.global_position = Vector3(-70 + i * 5, 2, 8)
		som.stream = Kit.som("pisada")
		som.play()
		davi.cam.tremor = maxf(davi.cam.tremor, 0.35 + i * 0.12)
		await _esperar(1.15)
	som.queue_free()
	if davi.morto or vida != eventos.get("mortes", 0) or eventos.get("rex", "") != "espera":
		return
	eventos["rex"] = "passando"
	_dizer("capim", "Agache no capim e apague a luz.")
	_rex.entrar(Vector3(-46, 0, 14), [Vector3(trilha(22) - 5, 0, 22), Vector3(24, 0, 9), Vector3(-6, 0, 2), Vector3(-22, 0, 26), Vector3(14, 0, 30), Vector3(60, 0, 6)])

# ---------- Quetzalcoatlus: avisa, e bica quem passa em pe por perto ----------
func _vigiar_ptero(dt: float, p: Vector3) -> void:
	var fim := _ptero._conduzir_golpe(dt)
	var d := _ptero.distancia(p)
	if not eventos.has("ptero"):
		if d < _ptero.dados.visao:
			eventos["ptero"] = "viu"
			_ptero.t = 0
			_calado = maxf(_calado, 9)
			_ptero.agir("Alerta", "matraca", 2)
		return
	if eventos["ptero"] == "saiu":
		if _ptero.destino == Vector3.INF:
			_ptero.recolher()
		return
	_ptero.t += dt
	if _ptero._golpe >= 0:
		return
	_ptero.olhar_para(p, dt)
	if d < _ptero.dados.alcance and _ptero.t > 1.6 and not davi.mov.agachado and not fim:
		eventos["bicou"] = true
		_ptero.golpear("matraca")
		_ptero.t = _ptero.dados.folego - 0.5
	elif _ptero.t > _ptero.dados.folego and not _ptero.ocupado:
		eventos["ptero"] = "saiu"
		_ptero.ir(Vector3(trilha(-36) - 46, 0, -48), _ptero.dados.ronda)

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
