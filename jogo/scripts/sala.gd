class_name Sala
extends Regiao
## A sala do gerador do posto cientifico. Uma sala so, para acertar visual, criatura e ferramentas
## antes de crescer. O gerador so pega na manivela, e a manivela conta onde voce esta.

const W := 8.0                  # meia largura (x)
const F := 6.5                  # meio fundo (z)
const ALTO := 4.4
const MONTE := Vector3(0.4, 0.85, -0.5)      # entulho embaixo do buraco; y e a altura
const PORTA_X := 5.4
const INICIO := Vector3(-5.2, 0.05, 4.3)
const COVIL := Vector3(3.6, 0, -4.4)
const CELA := 0.25
const FOLGA := 0.5              # espaco que ela precisa em volta dos moveis

var ela := Imitadora.new()
var pontos_ronda: Array[Vector3] = [Vector3(-4.6, 0, 4.4), Vector3(0.2, 0, 4.6), Vector3(5.2, 0, 3.6), Vector3(5.6, 0, 0.6), Vector3(5.2, 0, -4.8), Vector3(0.4, 0, -4.8), Vector3(-5.2, 0, -4.4), Vector3(-5.4, 0, -0.8), Vector3(-5.9, 0, 1.0), Vector3(0.4, 0, -0.5)]
var fusivel: Ponto
var encaixe: Ponto
var manivela: Ponto
var saida: Ponto
var energia := false
var _grade := AStarGrid2D.new()
var _porta: Node3D
var _porta_fisica: StaticBody3D
var _eixo := Node3D.new()
var _luzes: Array[OmniLight3D] = []
var _tubos: Array[MeshInstance3D] = []
var _farol: OmniLight3D
var _farol_bolha: MeshInstance3D
var _piloto: OmniLight3D
var _pilha: OmniLight3D
var _motor: AudioStreamPlayer3D
var _tensao: AudioStreamPlayer
var _t := 0.0
var _zumbido := 0.0
static var _velhos := {}

func altura(x: float, z: float) -> float:
	var r := Vector2((x - MONTE.x) / 2.35, (z - MONTE.z) / 1.85).length()
	return MONTE.y * clampf((1.0 - r) / 0.62, 0.0, 1.0)

func piso(p: Vector3) -> Array:
	return ["Entulho", 1.6] if altura(p.x, p.z) > 0.02 else ["Piso", 1.0]

func _ready() -> void:
	_ambiente()
	_criar_grade()
	_casca()
	_moveis()
	_plantas()
	_iluminar()
	_criar_davi(Vector2(INICIO.x, INICIO.z), -0.75)
	davi._facho.light_volumetric_fog_energy = 0.7
	add_child(ela)
	ela.iniciar("imitadora", altura, davi.cam)
	ela.preparar(self)
	ela.recolher(COVIL)
	ela.disse.connect(func(s: String) -> void: legenda.emit(s, 5.0))
	_mecanismo()
	Kit.fonte(self, "ambiente_loop", -8).play()
	_tensao = Kit.fonte(self, "perseguicao_loop", -60)
	_tensao.play()
	guardar()

# ---------- visual ----------

## Material envelhecido, com a mesma umidade e o mesmo musgo em tudo.
static func velho(nome: String, tipo := 0) -> ShaderMaterial:
	var chave := "%s%d" % [nome, tipo]
	if _velhos.has(chave):
		return _velhos[chave]
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/envelhecido.gdshader")
	#           textura, cor, aspereza, metal, escala, musgo
	var d: Array = {
		"concreto": ["concreto", Color(0.80, 0.82, 0.78), 0.85, 0.0, 0.42, 1.0], "azulejo": ["azulejo", Color(0.95, 1.0, 0.95), 0.38, 0.0, 0.62, 1.0],
		"metal": ["metal", Color(0.62, 0.70, 0.68), 0.48, 0.35, 0.55, 0.8], "escuro": ["metal", Color(0.20, 0.21, 0.21), 0.5, 0.3, 0.55, 0.6],
		"amarelo": ["concreto", Color(1.25, 0.82, 0.22), 0.55, 0.0, 0.8, 0.7], "mato": ["mato", Color(0.75, 0.75, 0.7), 0.95, 0.0, 0.5, 1.0],
		"madeira": ["madeira", Color(1.5, 1.42, 1.3), 0.8, 0.0, 0.55, 0.5], "reboco": ["concreto", Color(1.55, 1.36, 1.05), 0.85, 0.0, 0.40, 0.9], "telha": ["madeira", Color(0.85, 0.72, 0.68), 0.7, 0.0, 0.8, 1.0],
	}[nome]
	m.set_shader_parameter("base", load("res://texturas/%s.png" % d[0]))
	m.set_shader_parameter("relevo", load("res://texturas/%s_n.png" % d[0]))
	m.set_shader_parameter("base2", load("res://texturas/concreto.png"))
	m.set_shader_parameter("musgo_t", load("res://texturas/mato.png"))
	m.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	m.set_shader_parameter("cor", d[1])
	m.set_shader_parameter("aspereza", d[2])
	m.set_shader_parameter("metalico", d[3])
	m.set_shader_parameter("escala", d[4])
	m.set_shader_parameter("musgo", d[5])
	m.set_shader_parameter("tipo", tipo)
	_velhos[chave] = m
	return m

## Troca os materiais comuns de um modelo pelos envelhecidos.
static func envelhecer(n: Node3D) -> Node3D:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var q := mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			if q == "folhagem":                    # hera presa na parede quase nao balanca
				mi.set_instance_shader_parameter("vento", 0.12)
			if q in ["concreto", "azulejo", "metal", "escuro", "amarelo", "mato"]:
				mi.set_surface_override_material(i, velho(q))
	return n

func _peca(nome: String, p: Vector3, giro := 0.0) -> Node3D:
	var n := envelhecer(Kit.modelo(nome))
	n.position = p
	n.rotation.y = giro
	add_child(n)
	return n

func _bloco(c: Vector3, tam: Vector3, mat: ShaderMaterial, solido := true) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	b.material = mat
	mi.mesh = b
	mi.position = c
	add_child(mi)
	if solido:
		_parede(c, tam)

## Movel: modelo, colisao e o espaco que ela tem de contornar.
func _movel(nome: String, p: Vector3, tam: Vector3, giro := 0.0) -> Node3D:
	_parede(p + Vector3.UP * tam.y / 2, tam, giro)
	var c := absf(cos(giro))
	var s := absf(sin(giro))
	_ocupar(p.x, p.z, (tam.x * c + tam.z * s) / 2, (tam.x * s + tam.z * c) / 2)
	return _peca(nome, p, giro)

func _ambiente() -> void:
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color(0.085, 0.150, 0.170)
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.36, 0.52, 0.55)
	_amb.ambient_light_energy = 0.85
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.tonemap_exposure = 1.35
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_density = 0.024
	_amb.volumetric_fog_albedo = Color(0.62, 0.78, 0.80)
	_amb.volumetric_fog_anisotropy = 0.45
	_amb.volumetric_fog_length = 26
	_amb.volumetric_fog_ambient_inject = 0.25
	_amb.ssao_radius = 1.0
	_amb.ssao_intensity = 3.0
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.6
	_amb.adjustment_enabled = true
	_amb.adjustment_saturation = 0.88
	_amb.adjustment_contrast = 1.10
	var we := WorldEnvironment.new()
	we.environment = _amb
	add_child(we)

func qualidade(n: int) -> void:
	_amb.volumetric_fog_enabled = n > 0
	_amb.ssao_enabled = n > 0
	_amb.ssr_enabled = n == 2

func _casca() -> void:
	var piso_m := velho("concreto", 2)
	var par := velho("azulejo", 1)
	var conc := velho("concreto")
	_bloco(Vector3(0, -0.2, 0), Vector3(17, 0.4, 14), piso_m)
	_bloco(Vector3(-W - 0.2, ALTO / 2, 0), Vector3(0.4, ALTO, 14), par)
	_bloco(Vector3(W + 0.2, ALTO / 2, 0), Vector3(0.4, ALTO, 14), par)
	_bloco(Vector3(0, ALTO / 2, F + 0.2), Vector3(17, ALTO, 0.4), par)
	var a := PORTA_X - 0.8
	var b := PORTA_X + 0.8
	_bloco(Vector3((a - 8.4) / 2, ALTO / 2, -F - 0.2), Vector3(a + 8.4, ALTO, 0.4), par)
	_bloco(Vector3((b + 8.4) / 2, ALTO / 2, -F - 0.2), Vector3(8.4 - b, ALTO, 0.4), par)
	_bloco(Vector3(PORTA_X, (ALTO + 2.36) / 2, -F - 0.2), Vector3(1.6, ALTO - 2.36, 0.4), par)
	for x: float in [-5.3, 5.9]:               # pilares embaixo das vigas do teto
		for z: float in [-F + 0.13, F - 0.13]:
			if not (x > 0 and z < 0):
				_bloco(Vector3(x, ALTO / 2, z), Vector3(0.4, ALTO, 0.26), conc)
	for z: float in [-4.9, 4.4]:
		for x: float in [-W + 0.13, W - 0.13]:
			_bloco(Vector3(x, ALTO / 2, z), Vector3(0.26, ALTO, 0.4), conc)
	# corredor escuro depois da porta
	for x: float in [a - 0.2, b + 0.2]:
		_bloco(Vector3(x, 1.4, -F - 2.4), Vector3(0.4, 2.8, 4), par)
	_bloco(Vector3(PORTA_X, 2.56, -F - 2.4), Vector3(2.4, 0.4, 4), conc)
	_bloco(Vector3(PORTA_X, 1.4, -F - 4.4), Vector3(2.4, 2.8, 0.4), par)
	_bloco(Vector3(PORTA_X, -0.2, -F - 2.4), Vector3(2.4, 0.4, 4.4), piso_m)
	_peca("sala_teto", Vector3.ZERO)
	_peca("sala_entulho", Vector3(MONTE.x, 0, MONTE.z))
	var f := CollisionShape3D.new()
	var s := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for i in 20:
		var g := TAU * i / 20
		pts.append(Vector3(cos(g) * 2.35, 0, sin(g) * 1.85))
		pts.append(Vector3(cos(g) * 2.35 * 0.38, MONTE.y, sin(g) * 1.85 * 0.38))
	s.points = pts
	f.shape = s
	var c := StaticBody3D.new()
	c.add_child(f)
	c.position = Vector3(MONTE.x, 0, MONTE.z)
	add_child(c)

func _moveis() -> void:
	_movel("Gerador", Vector3(-7.25, 0, -2.6), Vector3(2.0, 2.0, 1.1), PI / 2)
	_movel("Bancada", Vector3(-3.5, 0, 2.5), Vector3(2.4, 1.0, 0.9), 0.0)
	_movel("Bancada", Vector3(3.6, 0, 1.9), Vector3(2.4, 1.0, 0.9), PI + 0.12)
	_movel("Bancada", Vector3(-2.7, 0, -4.0), Vector3(2.4, 1.0, 0.9), 0.22)
	_movel("Mesa", Vector3(7.45, 0, 1.5), Vector3(1.8, 0.95, 0.8), -PI / 2)
	for z: float in [2.0, 2.95]:
		_movel("Armario", Vector3(-7.7, 0, z), Vector3(0.9, 2.0, 0.5), PI / 2)
	_movel("Armario", Vector3(1.6, 0, 6.2), Vector3(0.9, 2.0, 0.5), PI)
	_movel("Armario", Vector3(2.6, 0, 6.2), Vector3(0.9, 2.0, 0.5), PI)
	var tomb := _peca("Armario", Vector3(-1.0, 0.25, 5.4), 0.5)      # um tombado no caminho
	tomb.rotation = Vector3(-PI / 2, 0.6, 0)
	_parede(Vector3(-1.0 - sin(0.6), 0.25, 5.4 - cos(0.6)), Vector3(0.9, 0.5, 2.0), 0.6)
	_ocupar(-1.55, 4.55, 0.85, 1.0)
	_movel("Barril", Vector3(-7.4, 0, -5.4), Vector3(0.6, 0.92, 0.6))
	_movel("Barril", Vector3(-6.7, 0, -5.9), Vector3(0.6, 0.92, 0.6), 1.0)
	_movel("Caixote", Vector3(7.4, 0, -5.8), Vector3(0.8, 0.8, 0.8), 0.2)
	for z: float in [-4.6, -2.6, -0.6, 1.4, 3.4]:
		_peca("Canos", Vector3(-W + 0.35, 3.75, z))
		_peca("Canos", Vector3(W - 0.35, 3.75, z))
	# o ninho: o unico canto que nao e azul nem verde
	_peca("Ninho", Vector3(6.3, 0.05, 4.9), 0.7)
	for q: Array in [[6.0, 4.7, 0.0], [6.7, 5.1, 1.9], [6.35, 5.4, 4.0]]:
		_peca("Ovo", Vector3(q[0], 0.1, q[1]), q[2])
	var cas := _peca("Casulo", Vector3(7.5, 0, 3.7), -PI / 2)
	cas.scale = Vector3.ONE * 0.95
	_ocupar(6.6, 5.2, 1.0, 0.9)
	_parede(Vector3(6.5, 0.2, 5.2), Vector3(1.6, 0.4, 1.4))
	_peca("Porta", Vector3(INICIO.x, 0, F - 0.02), PI)               # por onde ele entrou; emperrou

func _plantas() -> void:
	_rng.seed = 6
	var raiz := Kit.material("casca").duplicate() as StandardMaterial3D
	raiz.disable_receive_shadows = true         # finas demais para a sombra da lua: ficavam chuviscadas
	raiz.normal_enabled = false
	raiz.albedo_texture = null
	raiz.albedo_color = Color(0.24, 0.21, 0.18)
	for mi: MeshInstance3D in _peca("sala_raizes", Vector3.ZERO).find_children("*", "MeshInstance3D", true, false):
		mi.set_surface_override_material(0, raiz)
	for q: Array in [["sala_hera1", Vector3(0.6, 0, -F), 0.0], ["sala_hera2", Vector3(-1.9, 0, -F), 0.0], ["sala_hera2", Vector3(W, 0, -2.6), -PI / 2], ["sala_hera1", Vector3(-W, 0, 0.4), PI / 2], ["sala_hera1", Vector3(4.2, 0, F), PI], ["sala_hera2", Vector3(3.0, 0, -F), 0.0]]:
		_peca(q[0], q[1], q[2])
	var sam: Array = []
	for i in 15:                               # no monte, onde bate a luz
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 0.95
		sam.append(_tr(MONTE.x + cos(a) * r * 2.4, MONTE.z + sin(a) * r * 1.9, _rng.randf_range(0.45, 0.95), 0.03, 0.2))
	for q: Vector2 in [Vector2(-7.5, -0.4), Vector2(-7.6, 0.7), Vector2(-0.6, -6.2), Vector2(1.5, -6.15), Vector2(7.6, -3.1), Vector2(7.5, -1.9), Vector2(3.6, 6.1), Vector2(-3.6, -6.2)]:
		sam.append(_tr(q.x, q.y, _rng.randf_range(0.45, 0.8), 0.02, 0.1))
	for i in 16:                               # na beira do buraco, la em cima
		var a := TAU * i / 16 + _rng.randf_range(-0.1, 0.1)
		var t := _tr(MONTE.x + cos(a) * 3.2, MONTE.z + sin(a) * 2.9, _rng.randf_range(0.8, 1.3), 0.0, 0.25)
		t.origin.y = ALTO + 0.32
		sam.append(t)
	_espalhar("samambaia", sam)
	var cap: Array = []
	for i in 46:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(0.55, 1.15)
		cap.append(_tr(MONTE.x + cos(a) * r * 2.4, MONTE.z + sin(a) * r * 1.9, _rng.randf_range(0.25, 0.55), 0.02, 0.2))
	_espalhar("capim", cap)
	for q: Array in [["arvore3", Vector3(-3.4, ALTO, -5.4), 0.4], ["arvore1", Vector3(5.6, ALTO, -5.5), 1.0], ["arvore3", Vector3(4.4, ALTO, 4.6), 2.0]]:
		var n := Kit.modelo(q[0])
		n.position = q[1]
		n.rotation.y = q[2]
		add_child(n)

func _omni(p: Vector3, cor: Color, e: float, alc: float, sombra := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = cor
	l.light_energy = e
	l.omni_range = alc
	l.shadow_enabled = sombra
	add_child(l)
	return l

func _iluminar() -> void:
	var lua := SpotLight3D.new()
	lua.position = Vector3(-3.2, 15, 2.6)
	lua.spot_range = 24
	lua.spot_angle = 17
	lua.spot_attenuation = 0.35
	lua.spot_angle_attenuation = 0.4
	lua.light_color = Color(0.64, 0.86, 0.96)
	lua.light_energy = 10
	lua.light_volumetric_fog_energy = 15.0
	lua.shadow_bias = 0.12
	lua.shadow_normal_bias = 3.0
	lua.light_size = 0.12
	lua.shadow_enabled = true
	add_child(lua)
	lua.look_at_from_position(lua.position, Vector3(0.7, 0, -0.9))
	_omni(Vector3(0.6, 1.9, -0.7), Color(0.45, 0.72, 0.74), 0.9, 8.5).light_volumetric_fog_energy = 0.0   # o que o monte devolve
	_farol = _omni(Vector3(PORTA_X, 2.75, -F + 0.35), Color(1, 0.12, 0.06), 1.8, 5.0, true)
	_farol_bolha = _bolha(_farol.position + Vector3(0, 0, -0.2), "luz_vermelha", 0.07)
	_pilha = _omni(Vector3(6.95, 1.95, 1.6), Color(1, 0.66, 0.30), 1.7, 4.8, true)    # lampada de mesa: mostra o primeiro objetivo
	_bolha(_pilha.position, "brilho", 0.045)
	_bloco(Vector3(6.95, 3.2, 1.6), Vector3(0.015, 2.42, 0.015), velho("escuro"), false)
	_bloco(Vector3(6.95, 2.02, 1.6), Vector3(0.05, 0.07, 0.05), velho("escuro"), false)
	_piloto = _omni(Vector3(-6.4, 1.5, -2.6), Color(1, 0.55, 0.12), 1.0, 3.4)
	for q: Vector3 in [Vector3(-5.3, 3.98, 1.6), Vector3(-5.3, 3.98, -3.4), Vector3(5.9, 3.98, -2.4), Vector3(5.9, 3.98, 3.0)]:
		var n := _peca("Luminaria", q, PI / 2)
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			_tubos.append(mi)
			_acender_tubo(mi, false)
		var l := _omni(q + Vector3.DOWN * 0.7, Color(1, 0.80, 0.52), 0.0, 8.0, true)
		l.visible = false
		_luzes.append(l)
	var po := CPUParticles3D.new()               # poeira na luz
	var m := QuadMesh.new()
	m.size = Vector2.ONE * 0.012
	var mt := StandardMaterial3D.new()
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mt.albedo_color = Color(0.8, 0.95, 1.0)
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material = mt
	po.mesh = m
	po.amount = 220
	po.lifetime = 14
	po.preprocess = 14
	po.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	po.emission_box_extents = Vector3(2.4, 2.0, 2.0)
	po.position = Vector3(MONTE.x, 2.4, MONTE.z)
	po.gravity = Vector3.ZERO
	po.direction = Vector3(0.3, -1, 0.1)
	po.spread = 60
	po.initial_velocity_min = 0.02
	po.initial_velocity_max = 0.09
	add_child(po)

func _bolha(p: Vector3, mat: String, r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.material = Kit.material(mat)
	mi.mesh = s
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _liberar() -> void:
	_farol.light_color = Color(0.25, 1.0, 0.45)
	_farol_bolha.material_override = Kit.material("luz_verde")

func _acender_tubo(mi: MeshInstance3D, sim: bool) -> void:
	for i in mi.mesh.get_surface_count():
		if mi.mesh.surface_get_material(i).resource_name.begins_with("brilho"):
			mi.set_surface_override_material(i, Kit.material("brilho" if sim else "papel"))

# ---------- por onde ela anda ----------

func _criar_grade() -> void:
	_grade.region = Rect2i(int(-W / CELA), int(-F / CELA), int(W * 2 / CELA) + 1, int(F * 2 / CELA) + 1)
	_grade.cell_size = Vector2.ONE * CELA
	_grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grade.update()
	for x in range(_grade.region.position.x, _grade.region.end.x):
		for z in range(_grade.region.position.y, _grade.region.end.y):
			if absf(x * CELA) > W - FOLGA or absf(z * CELA) > F - FOLGA:
				_grade.set_point_solid(Vector2i(x, z))

func _ocupar(cx: float, cz: float, mx: float, mz: float) -> void:
	for x in range(int((cx - mx - FOLGA) / CELA), int((cx + mx + FOLGA) / CELA) + 1):
		for z in range(int((cz - mz - FOLGA) / CELA), int((cz + mz + FOLGA) / CELA) + 1):
			if _grade.is_in_bounds(x, z):
				_grade.set_point_solid(Vector2i(x, z))

func _solida(p: Vector3) -> bool:
	var c := Vector2i(roundi(p.x / CELA), roundi(p.z / CELA))
	return not _grade.is_in_boundsv(c) or _grade.is_point_solid(c)

func _celula(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x / CELA), roundi(p.z / CELA))
	var melhor := Vector2i.ZERO
	var menor := INF
	for r in range(0, 14):
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				if maxi(absi(x), absi(z)) != r:
					continue
				var q := c + Vector2i(x, z)
				if _grade.is_in_boundsv(q) and not _grade.is_point_solid(q):
					var d := Vector2(q.x * CELA - p.x, q.y * CELA - p.z).length()
					if d < menor:
						menor = d
						melhor = q
		if menor < r * CELA:
			break
	return melhor

func livre(p: Vector3) -> Vector3:
	return p if not _solida(p) else livre_centro(p)

func livre_centro(p: Vector3) -> Vector3:
	var c := _celula(p)
	return Vector3(c.x * CELA, p.y, c.y * CELA)

## Caminho livre de moveis, com as quinas cortadas.
func rota(de: Vector3, ate: Vector3) -> PackedVector3Array:
	var crua := _grade.get_id_path(_celula(de), _celula(ate))
	var saida_ := PackedVector3Array()
	var i := 0
	while i < crua.size() - 1:
		var j := crua.size() - 1
		while j > i + 1 and not _reta(crua[i], crua[j]):
			j -= 1
		saida_.append(Vector3(crua[j].x * CELA, 0, crua[j].y * CELA))
		i = j
	return saida_

func _reta(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(1, int(Vector2(b - a).length() * 6))
	for i in n + 1:
		var p := Vector2(a).lerp(Vector2(b), float(i) / n)
		var lado := Vector2(b - a).normalized().orthogonal() * 0.2
		for q in [p + lado, p - lado]:
			if _grade.is_point_solid(Vector2i(q.round())):
				return false
	return true

# ---------- regras ----------

func _mecanismo() -> void:
	var ler := Ponto.criar(self, Vector3(-3.5, 1.0, 2.9), "Ler a anotação")
	ler.usado.connect(func() -> void:
		legenda.emit("“O gerador só pega na manivela. Na última vez ela veio direto para o barulho.\nDeixe outra coisa fazendo som antes de girar.”", 8.0)
		eventos["leu"] = true)
	fusivel = Ponto.criar(self, Vector3(7.0, 0.98, 1.0), "Pegar o fusível")
	var m := Kit.modelo("Fusivel")
	m.rotation.z = PI / 2
	fusivel.add_child(m)
	fusivel.usado.connect(func() -> void:
		eventos["fusivel"] = true
		fusivel.ativo = false
		fusivel.visible = false
		davi._tocar(Kit.som("item"), -8, 1)
		legenda.emit("Um fusível. Deve servir no gerador.", 4.0))
	encaixe = Ponto.criar(self, Vector3(-6.45, 1.0, -3.0), "Encaixar o fusível")
	encaixe.usado.connect(func() -> void:
		if not eventos.has("fusivel"):
			legenda.emit("Falta um fusível.", 3.0)
			return
		eventos["encaixado"] = true
		encaixe.ativo = false
		manivela.ativo = true
		_piloto.light_energy = 1.4
		davi._tocar(Kit.som("clique"), -6, 0.8))
	manivela = Ponto.criar(self, Vector3(-6.45, 1.0, -2.1), "Segure para girar a manivela", 6.0)
	manivela.ativo = false
	manivela.girou.connect(func() -> void:
		davi._tocar(Kit.som("manivela"), 0, 0.72)
		Ruido.emitir(davi.global_position, 14))
	manivela.usado.connect(_ligar)
	_eixo.position = Vector3(-6.62, 1.05, -2.1)
	var braco := BoxMesh.new()
	braco.size = Vector3(0.05, 0.34, 0.05)
	var punho := CylinderMesh.new()
	punho.top_radius = 0.025
	punho.bottom_radius = 0.025
	punho.height = 0.16
	for q: Array in [[braco, Vector3(0, 0.15, 0), 0.0, "metal"], [punho, Vector3(0.09, 0.30, 0), PI / 2, "vermelho"], [punho, Vector3(-0.08, 0, 0), PI / 2, "metal"]]:
		var mi := MeshInstance3D.new()
		mi.mesh = q[0]
		mi.position = q[1]
		mi.rotation.z = q[2]
		mi.material_override = Kit.material(q[3])
		_eixo.add_child(mi)
	add_child(_eixo)
	_motor = Kit.fonte3d(self, 40, 2)
	_motor.position = Vector3(-7.2, 1, -2.6)
	_porta = _peca("Porta", Vector3(PORTA_X, 0, -F - 0.2))
	_porta_fisica = StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.6, 2.4, 0.3)
	f.shape = b
	_porta_fisica.add_child(f)
	_porta_fisica.position = Vector3(PORTA_X, 1.2, -F - 0.2)
	add_child(_porta_fisica)
	saida = Ponto.criar(self, Vector3(PORTA_X, 1.1, -F), "Abrir a porta")
	saida.usado.connect(func() -> void:
		if not energia:
			davi._tocar(Kit.som("clique"), -6, 0.7)
			legenda.emit("Sem energia.", 3.0)
			return
		saida.ativo = false
		_abrir_porta())
	var emperrada := Ponto.criar(self, Vector3(INICIO.x, 1.2, F), "Abrir a porta")
	emperrada.alcance = 1.2
	emperrada.usado.connect(func() -> void:
		davi._tocar(Kit.som("clique"), -6, 0.6)
		legenda.emit("Emperrou. Só resta a outra saída, e ela precisa de energia.", 4.0))
	for q: Vector3 in [Vector3(-1.6, 0, 1.6), Vector3(2.9, 0, -1.6), Vector3(-2.2, 0, -1.2)]:
		Pegavel.criar(self, "pedra", Vector3(q.x, altura(q.x, q.z) + 0.03, q.z), Vector3(0, q.x, 0))
	Pegavel.criar(self, "gravador", Vector3(-2.75, 1.0, 2.45), Vector3(0, 0.4, 0))

func _abrir_porta() -> void:
	var s := Kit.fonte3d(self, 40, 2)
	s.position = _porta.position + Vector3.UP
	s.stream = Kit.som("porta")
	s.play()
	Ruido.emitir(_porta.position, 12)
	var tw := create_tween()
	tw.tween_property(_porta, "position:y", 2.2, 1.6).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_porta_fisica.position.y += 2.4

func _ligar() -> void:
	Missoes.avancar("posto", 1)
	if energia:
		return
	energia = true
	eventos["ligou"] = true
	manivela.ativo = false
	_motor.stream = Kit.som("gerador_liga")
	_motor.play()
	legenda.emit("Ela ouviu.", 3.0)
	await _esperar(2.4)
	if not energia:
		return
	_motor.stream = Kit.som("gerador_loop")
	_motor.play()
	_liberar()
	for i in _luzes.size():
		await _esperar(0.35)
		if not energia:
			return
		_luzes[i].visible = true
		_acender_tubo(_tubos[i], true)

func _physics_process(dt: float) -> void:
	_t += dt
	if manivela.progresso > 0 and manivela.ativo:
		_eixo.rotation.x = manivela.progresso * TAU * 6.0
	if energia:
		_zumbido -= dt
		if _zumbido < 0:                       # o motor cobre os passos e chama ela
			_zumbido = 2.0
			Ruido.distrair(Vector3(-5.6, 0, -2.6), 40, "gerador")
		for i in _luzes.size():
			var falha := i == 2 and fmod(_t, 5.3) < 0.5
			_luzes[i].light_energy = 1.35 * (0.93 + 0.07 * sin(_t * 47.0 + i)) * (0.25 if falha and sin(_t * 60.0) > 0 else 1.0)
	else:
		_farol.light_energy = 1.8 * (0.55 + 0.45 * sin(_t * 2.6))
		_pilha.light_energy = 1.7 * (0.35 if fmod(_t, 3.7) < 0.12 or fmod(_t, 6.1) < 0.2 else 1.0)
	var perto := clampf(1.0 - (ela.distancia(davi.global_position) - 1.5) / 8.0, 0, 1)
	var alvo := (0.7 if ela.estado == Imitadora.CACA else 0.22 * perto) if not davi.morto else 0.0
	_tensao.volume_db = linear_to_db(maxf(0.001, lerpf(db_to_linear(_tensao.volume_db), alvo, 1.0 - exp(-2.5 * dt))))
	if davi.controle and davi.global_position.z < -F - 1.6 and not eventos.has("saiu"):
		eventos["saiu"] = true
		terminou.emit()

## O que ele ja descobriu fica; so a posicao dos dois recomeca.
func renascer() -> void:
	eventos["mortes"] = eventos.get("mortes", 0) + 1
	_devolver()
	manivela.progresso = minf(manivela.progresso, 0.5)
	ela.recolher(COVIL)
	davi.reviver(INICIO, -0.75)
