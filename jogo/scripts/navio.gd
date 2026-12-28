class_name Navio
extends Bairro
## Missao O Navio Nao Partiu: o cargueiro da Genesis, encalhado entre o cais e o pantano. O conves partiu ao meio e
## so se atravessa por dentro. As alavancas do lastro fazem o navio adernar, e a carga solta corre para o lado baixo:
## abre uma porta e fecha outra. Dois Dilophosaurus vivem no porao; a lanterna segura um de cada vez.
## No fim a proa se solta, o navio balanca sozinho, e as portas abrem e fecham no ritmo dele.

const MISSAO := "navio"
const ALT := 5.4
const CASCO := Rect2(-8, -62, 16, 74)
const CABINE := Rect2(-8, -30, 4.8, 6)
const PORTAS := [[0.0, -4.5], [-18.0, 4.5], [-36.0, 0.0], [-43.0, -4.5], [-50.0, 4.5], [-57.0, -4.5]]      # z da antepara, x da porta
const RASGO := Vector2(0, -62)
const LEVAS := [Vector2(7.3, 5.0), Vector2(7.3, -13.0), Vector2(-7.3, -21.4), Vector2(-7.4, -28.6)]           # a ultima fica na cabine
## Carga solta: z, tamanho, x com o navio para a esquerda e x com ele para a direita. Os que comecam por "porta" tapam uma.
const CARGA := [["porta", 1.45, Vector3(7.8, 2.9, 2.4), -4.0, 4.0, 0], ["porta", -16.55, Vector3(7.8, 2.9, 2.4), -4.0, 4.0, 1],
	["cabine", -27.0, Vector3(2.2, 2.7, 4.8), -1.95, 6.7, 2], ["porta", -41.55, Vector3(7.8, 2.9, 2.4), -4.0, 4.0, 3],
	["porta", -48.55, Vector3(7.8, 2.9, 2.4), -4.0, 4.0, 1], ["porta", -55.55, Vector3(7.8, 2.9, 2.4), -4.0, 4.0, 0],
	["caixa", -7.3, Vector3(2.0, 1.5, 1.6), -6.7, 2.4, 4], ["caixa", -13.3, Vector3(2.2, 1.5, 1.7), -6.2, 4.2, 4], ["caixa", -32.6, Vector3(2.0, 1.5, 1.7), -6.4, 0.2, 4]]
## Carga presa, que nao sai do lugar: centro, tamanho, cor.
const PRESA := [[Vector2(2.0, -4.2), Vector3(6.0, 2.7, 2.2), 0], [Vector2(-3.0, -10.4), Vector3(6.0, 2.7, 2.2), 2], [Vector2(5.4, -9.4), Vector3(2.2, 2.7, 3.6), 1],
	[Vector2(1.4, -22.2), Vector3(5.0, 2.7, 2.2), 3], [Vector2(4.6, -32.6), Vector3(2.4, 2.7, 2.4), 0], [Vector2(-2.0, 7.6), Vector3(5.6, 2.7, 2.2), 1]]
const CORES := [Color(1.05, 0.34, 0.20), Color(0.30, 0.56, 0.78), Color(1.10, 0.74, 0.22), Color(0.36, 0.66, 0.44), Color(0.72, 0.60, 0.44)]
const RONDA_P := [[Vector2(-1.5, -7.0), Vector2(3.0, -13.2), Vector2(-4.5, -13.6), Vector2(2.5, -7.3), Vector2(-5.5, -7.0)],
	[Vector2(0.0, -33.6), Vector2(6.4, -30.5), Vector2(6.6, -22.0), Vector2(1.5, -26.8), Vector2(-3.8, -33.4)]]
const REGRA := "A luz segura um de cada vez.\nQuebre a visão, ou tombe o navio e feche a porta entre vocês."
const REGRA_FIM := "Passe na luz verde. Se a porta fechar,\nsegure um com a lanterna e espere o navio voltar."
const REGRA_CARGA := "Quando o casco geme, a carga vai correr.\nSaia da frente dela."
const GEME := 0.9                                # segundos entre o gemido e a carga correr
const RITMO := 4.6                               # a cada quanto o navio balanca, no fim
const VEM := 3.5
enum {RONDA, OUVIR, CACA, FOGE, TONTO}

var lista: Ponto
var alavancas: Array[Ponto] = []
var fita: Ponto
var chave: Ponto
var volante: Ponto
var bichos: Array[Vulto] = []
var lado := -1.0                                 # para onde o navio pende: -1 esquerda, 1 direita
var correndo := -1.0                             # ha quanto tempo a carga corre; -1 parada
var fuga := -1.0
var balanco := 0.0
var _de := 0.0                                   # de onde a carga saiu, de 0 a 1
var _k := 0.0                                    # onde a carga esta
var _dura := 2.2
var _solta: Array[AnimatableBody3D] = []
var _grade_a := AStarGrid2D.new()
var _fixo := {}
var _pronto := false
var _barra := {}
var _folha_proa: Node3D
var _luzes: Array = []                           # [material, luz, porta]
var _lampadas: Array[Node3D] = []
var _poca: MeshInstance3D
var _som_carga: AudioStreamPlayer3D
var _som_batida: AudioStreamPlayer3D
var _radio: AudioStreamPlayer
var _coracao: AudioStreamPlayer
var _bate := 0.0
var _range := 8.0
var _saiu := false

func passo() -> int:
	return Missoes.passo[MISSAO]

func altura(x: float, z: float) -> float:
	return 0.0 if CASCO.grow(0.6).has_point(Vector2(x, z)) else super(x, z)

func _alt(x: float, z: float) -> float:
	if z > 12.0 and absf(x) < 15.0:
		return 0.0
	if z < -61.0:                                   # a margem do pantano
		return lerpf(-0.10, 0.5, smoothstep(6.0, 26.0, absf(x))) + 0.10 * sin(x * 0.7) * sin(z * 0.5) * smoothstep(2.0, 6.0, absf(x))
	return -2.6

func piso(p: Vector3) -> Array:
	if p.z < -62.0:
		return ["Lama", 0.8]
	if CASCO.has_point(Vector2(p.x, p.z)):
		return ["Metal", 1.15]
	return ["Concreto", 1.0]

func _ready() -> void:
	numero = 34
	missao = MISSAO
	meia = 60.0
	z_sul = 60.0
	z_norte = -100.0
	seguro = Vector2(5.5, 31.0)
	_rng.seed = 113
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color(0.035, 0.050, 0.062)
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.36, 0.45, 0.50)
	_amb.ambient_light_energy = 0.85
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.fog_enabled = true
	_amb.fog_light_color = Color(0.036, 0.050, 0.060)
	_amb.fog_density = 0.020
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.6
	_amb.ssao_radius = 1.4
	_amb.ssao_intensity = 3.0
	_amb.adjustment_enabled = true
	_amb.adjustment_contrast = 1.06
	var w := WorldEnvironment.new()
	w.environment = _amb
	add_child(w)
	var lua := DirectionalLight3D.new()
	lua.light_color = Color(0.58, 0.74, 0.92)
	lua.light_energy = 0.55
	lua.shadow_enabled = true
	lua.directional_shadow_max_distance = 70
	lua.look_at_from_position(Vector3(-22, 30, 20), Vector3.ZERO)
	add_child(lua)
	_malha_do_chao(Sala.velho("concreto"), func(_x: float, _z: float) -> Color: return Color.WHITE)
	_montar_pecas()
	_agua_e_cais()
	_por_fora()
	_porao()
	_cabine()
	_carga()
	_lastro()
	_proa()
	_criar_davi(seguro, 0.0)
	for i in 2:
		var b := _novo("dilophosaurus", _em(Vector2(-4 + i * 8, -30)), 0.84 - 0.05 * i)
		b.remove_from_group("animais")
		b.corpo = 0.35
		b.giro = 5.0
		b.atingido.connect(func(_q: String) -> void:
			if b.visible and fuga < 0:
				_foge(b))
		bichos.append(b)
	_radio = Kit.fonte(self, "nav_1", -4)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "vento_loop", -26).play()
	Kit.fonte(self, "gotas_loop", -26).play()
	_som_carga = Kit.fonte3d(l, 70.0, 6.0)
	_som_batida = Kit.fonte3d(l, 70.0, 5.0)
	Ruido.ouvido.connect(func(p: Vector3, a: float) -> void: _escutar(p, a, false))
	Ruido.distracao.connect(func(p: Vector3, a: float, _s: String) -> void: _escutar(p, a, true))
	Missoes.achar(MISSAO)
	Missoes.avancar(MISSAO, 0)
	Missoes.seguida = MISSAO
	repor()
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_inside_tree():
		_fazer_grade()

# ---------- por onde os bichos passam ----------

func _celula(q: Vector2) -> Vector2i:
	return Vector2i(floori((q.x + 8.0) / 0.5), floori((q.y + 62.0) / 0.5))

func _fazer_grade() -> void:
	_grade_a.region = Rect2i(0, 0, 32, 148)
	_grade_a.cell_size = Vector2(0.5, 0.5)
	_grade_a.offset = Vector2(-7.75, -61.75)
	_grade_a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grade_a.update()
	var f := SphereShape3D.new()
	f.radius = 0.45
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.collision_mask = 1
	q.exclude = [davi.get_rid()]
	for c in _solta:                                  # a carga solta muda de lugar: entra depois, a cada tombo
		q.exclude = q.exclude + [c.get_rid()]
	for k: String in _barra:
		q.exclude = q.exclude + [(_barra[k] as StaticBody3D).get_rid()]
	var e := get_world_3d().direct_space_state
	for i in 32:
		for j in 148:
			var c := Vector2i(i, j)
			var p := _grade_a.get_point_position(c)
			q.transform.origin = Vector3(p.x, 0.75, p.y)
			_fixo[c] = CABINE.grow(0.3).has_point(p) or not CASCO.grow(-0.3).has_point(p) or not e.intersect_shape(q, 1).is_empty()
	_pronto = true
	_marcar()

## Refaz o que esta livre com a carga no lado para onde o navio pende.
func _marcar() -> void:
	if not _pronto:
		return
	var r := []
	for c: Array in CARGA:
		var x: float = c[4] if lado > 0 else c[3]
		r.append(Rect2(x - c[2].x / 2, c[1] - c[2].z / 2, c[2].x, c[2].z).grow(0.42))
	if (_barra.proa as StaticBody3D).collision_layer == 1:
		r.append(Rect2(-1.3, -36.5, 2.6, 1.0))
	for c: Vector2i in _fixo:
		var p := _grade_a.get_point_position(c)
		_grade_a.set_point_solid(c, _fixo[c] or r.any(func(k: Rect2) -> bool: return k.has_point(p)))

func _livre_em(q: Vector2) -> Vector2i:
	var c := _celula(q)
	for r in 8:
		var melhor := Vector2i(-1, -1)
		var menor := INF
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var k := c + Vector2i(i, j)
				if maxi(absi(i), absi(j)) == r and _grade_a.is_in_boundsv(k) and not _grade_a.is_point_solid(k):
					var d := _grade_a.get_point_position(k).distance_to(q)
					if d < menor:
						menor = d
						melhor = k
		if melhor.x >= 0:
			return melhor
	return c

func _rota(b: Vulto, p: Vector3) -> Array:
	if not _pronto:
		return []
	var r := []
	for q: Vector2 in _grade_a.get_point_path(_livre_em(Vector2(b.global_position.x, b.global_position.z)), _livre_em(Vector2(p.x, p.z)), true):
		r.append(_em(q))
	if r.size() > 1:
		r.pop_front()
	return r

# ---------- o lugar ----------

static var _latas := {}

## Chapa pintada, enferrujada, quase sem musgo: aqui dentro nao entra sol.
static func _lata(c: Color) -> ShaderMaterial:
	if not _latas.has(c):
		var m := Sala.velho("metal").duplicate() as ShaderMaterial
		m.set_shader_parameter("cor", c)
		m.set_shader_parameter("musgo", 0.10)
		m.set_shader_parameter("metalico", 0.12)
		m.set_shader_parameter("aspereza", 0.62)
		_latas[c] = m
	return _latas[c]

## Costelas de chapa ao longo do eixo x (ou z), dos dois lados.
func _costelas(g: Node3D, comp: float, alto: float, fora: float, m: Material, no_z := false, y := 0.0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3(0.09, alto, 0.20) if no_z else Vector3(0.20, alto, 0.09)
	b.material = m
	mm.mesh = b
	var n := int(comp / 0.42)
	mm.instance_count = n * 2
	for i in n:
		var a := (i + 0.5) * 0.42 - n * 0.21
		for s in 2:
			var f := fora * (1 if s else -1)
			mm.set_instance_transform(i * 2 + s, Transform3D(Basis(), Vector3(f, y, a) if no_z else Vector3(a, y, f)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	g.add_child(mi)

## Um conteiner em volta da origem do pai. As marcas mudam com a cor.
func _conteiner(g: Node3D, tam: Vector3, cor: int) -> void:
	var m := _lata(CORES[cor])
	var esc := Sala.velho("escuro")
	l._bloco(g, Vector3.ZERO, tam - Vector3(0.12, 0.10, 0.12), m, false)
	var no_z := tam.z > tam.x
	_costelas(g, maxf(tam.x, tam.z) - 0.3, tam.y - 0.34, minf(tam.x, tam.z) / 2 - 0.05, m, no_z)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			l._bloco(g, Vector3(x * (tam.x / 2 - 0.07), 0, z * (tam.z / 2 - 0.07)), Vector3(0.14, tam.y, 0.14), esc, false)
		for y: float in [-1.0, 1.0]:
			l._bloco(g, Vector3(0, y * (tam.y / 2 - 0.07), x * (tam.z / 2 - 0.05)), Vector3(tam.x, 0.14, 0.10), esc, false)
			l._bloco(g, Vector3(x * (tam.x / 2 - 0.05), y * (tam.y / 2 - 0.07), 0), Vector3(0.10, 0.14, tam.z), esc, false)
	if tam.y > 2:
		if no_z:
			l._placa(g, "GÊNESIS", Vector3(-tam.x / 2 - 0.03, 0.35, 0), 0.0075, Color(0.86, 0.83, 0.72), Vector3(0, -PI / 2, 0))
		else:
			l._placa(g, "GÊNESIS", Vector3(0, 0.35, tam.z / 2 + 0.03), 0.0075, Color(0.86, 0.83, 0.72))
			for x: float in [-1.0, 1.0]:                # as portas do conteiner, com as travas
				for z: float in [-0.5, 0.5]:
					l._roda(g, Vector3(x * (tam.x / 2 + 0.02), 0, z), 0.025, tam.y - 0.4, esc)

## Madeira pregada e rede: a carga miuda, que serve de esconderijo.
func _engradado(g: Node3D, tam: Vector3) -> void:
	var mad := Sala.velho("madeira")
	l._bloco(g, Vector3.ZERO, tam - Vector3(0.1, 0.06, 0.1), Sala.velho("telha"), false)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			l._bloco(g, Vector3(0, -tam.y / 2 + 0.16 + k * (tam.y - 0.3) / 4, s * (tam.z / 2 - 0.03)), Vector3(tam.x, 0.17, 0.05), mad, false)
			l._bloco(g, Vector3(s * (tam.x / 2 - 0.03), -tam.y / 2 + 0.16 + k * (tam.y - 0.3) / 4, 0), Vector3(0.05, 0.17, tam.z), mad, false)
		for t: float in [-1.0, 1.0]:
			l._bloco(g, Vector3(s * (tam.x / 2 - 0.08), 0, t * tam.z / 2), Vector3(0.14, tam.y, 0.05), mad, false)
	l._placa(g, tr("CARGA VIVA"), Vector3(0, 0.05, tam.z / 2 + 0.035), 0.0032, Color(0.55, 0.08, 0.05), Vector3(0, 0, 0.05))

func _agua_e_cais() -> void:
	var con := Sala.velho("concreto")
	var esc := Sala.velho("escuro")
	_criar_agua()
	_lago_mat.set_shader_parameter("cor", Color(0.022, 0.034, 0.036))
	_lago_mat.set_shader_parameter("horizonte", Color(0.070, 0.105, 0.125))
	for r: Rect2 in [Rect2(-60, -100, 51.4, 160), Rect2(8.6, -100, 51.4, 160)]:
		var m := PlaneMesh.new()
		m.size = r.size
		m.material = _lago_mat
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = Vector3(r.get_center().x, -0.55, r.get_center().y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	l._bloco(l, Vector3(0, -0.55, 28.2), Vector3(32, 1.12, 31.6), con)
	for s: float in [-1.0, 1.0]:                        # a beira: meio-fio amarelo, cabecos e corrente
		l._bloco(l, Vector3(s * 15.7, 0.12, 28.2), Vector3(0.5, 0.24, 31.6), Sala.velho("amarelo"), false)
		_parede(Vector3(s * 15.4, 3, 28), Vector3(0.5, 8, 34))
		for k in 4:
			l._roda(l, Vector3(s * 14.9, 0.32, 15.5 + k * 8), 0.20, 0.64, esc)
			l._roda(l, Vector3(s * 14.9, 0.66, 15.5 + k * 8), 0.29, 0.10, esc)
	for s: float in [-1.0, 1.0]:
		_parede(Vector3(s * 12.2, 3, 12.6), Vector3(7.0, 8, 0.6))
	_parede(Vector3(0, 3, 43.4), Vector3(32, 8, 0.6))
	# o amontoado de carga que nunca subiu
	for q: Array in [[Vector2(-10.5, 20.0), 0.1, 0, 1.45], [Vector2(-10.2, 20.3), -0.12, 3, 4.3], [Vector2(-11.0, 25.5), 1.45, 2, 1.45], [Vector2(11.2, 18.6), 1.6, 1, 1.45], [Vector2(11.0, 28.4), -0.15, 0, 1.45], [Vector2(11.2, 28.0), 0.06, 1, 4.3]]:
		var g := l._grupo(q[0], q[1])
		g.position.y = q[3]
		_conteiner(g, Vector3(6.0, 2.8, 2.4), q[2])
		_corpo(g, Vector3(6.0, 2.8, 2.4))
	# gaiolas vazias, de porta aberta
	for q: Array in [[Vector2(-5.6, 24.0), 0.3], [Vector2(-6.4, 17.0), -0.2]]:
		_gaiola(q[0], q[1])
	# o guindaste, parado com o gancho no ar
	for x: float in [-13.0, 13.0]:
		for z: float in [33.0, 37.0]:
			l._bloco(l, Vector3(x, 6, z), Vector3(0.45, 12, 0.45), esc)
		for k in 5:
			l._bloco(l, Vector3(x, 1.6 + k * 2.3, 35), Vector3(0.14, 0.14, 4.6), esc, false, Vector3(0.52 if k % 2 else -0.52, 0, 0))
	for z: float in [34.0, 36.0]:
		l._bloco(l, Vector3(0, 12.0, z), Vector3(27, 0.6, 0.4), esc, false)
	l._bloco(l, Vector3(3.4, 9.0, 35), Vector3(0.05, 5.6, 0.05), esc, false)
	l._bloco(l, Vector3(3.4, 6.0, 35), Vector3(0.45, 0.6, 0.25), Sala.velho("amarelo"), false, Vector3(0, 0.5, 0))
	# luz do cais
	for q: Array in [[Vector2(-8.0, 29.5), 1.0], [Vector2(8.4, 15.4), -1.0]]:
		var g := l._grupo(q[0])
		l._bloco(g, Vector3(0, 2.6, 0), Vector3(0.12, 5.2, 0.12), esc)
		l._bloco(g, Vector3(0.6 * q[1], 5.2, 0), Vector3(1.3, 0.08, 0.08), esc, false)
		l._bola(g, Vector3(1.2 * q[1], 5.1, 0), 0.13, l._cor(Color(1.0, 0.72, 0.40), 4.0))
		l._luz(g, Vector3(1.2 * q[1], 4.7, 0), Color(1.0, 0.64, 0.32), 3.6, 14.0, true)
	_volume_nevoa(Vector3(60, 7, 50), Vector3(0, 2.4, 30), 0.10, 2.6, -0.5, Color(0.62, 0.72, 0.80))
	_o_onibus()
	# a mesa da lista, com as malas do lado
	Caos.caixote(l, Vector3(3.4, 0, 21.6), 0.2)
	lista = l._ponto(l, Vector3(3.4, 0.80, 21.6), "Ler a lista de embarque", 0.0, 2.4)
	l._bloco(lista, Vector3(0, -0.16, 0), Vector3(0.30, 0.02, 0.42), Sala.velho("madeira"), false, Vector3(0, 0.3, 0))
	l._bloco(lista, Vector3(0, -0.145, 0), Vector3(0.26, 0.012, 0.36), l._cor(Color(0.82, 0.78, 0.66), 0.12, 0.9), false, Vector3(0, 0.3, 0))
	lista.usado.connect(_ler_lista)
	for k in 7:
		l._bloco(l, Vector3(5.2 + 0.62 * (k % 4), 0.26 if k < 4 else 0.74, 21.2 + 0.15 * (k % 3)), Vector3(0.52, 0.44 if k % 2 else 0.50, 0.24), l._cor([Color(0.24, 0.13, 0.08), Color(0.10, 0.15, 0.18), Color(0.26, 0.22, 0.12)][k % 3], 0, 0.8), false, Vector3(0, 0.2 * (k % 3) - 0.2, 0))
	l._bloco(l, Vector3(6.2, 0.45, 21.3), Vector3(2.6, 0.9, 0.7), esc).visible = false

func _corpo(pai: Node3D, tam: Vector3) -> void:
	var s := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = tam
	f.shape = c
	s.add_child(f)
	pai.add_child(s)

func _gaiola(p: Vector2, giro: float) -> void:
	var g := l._grupo(p, giro)
	var esc := Sala.velho("escuro")
	for y: float in [0.06, 2.3]:
		l._bloco(g, Vector3(0, y, 0), Vector3(2.6, 0.12, 1.9), esc)
	for k in 9:
		for z: float in [-0.92, 0.92]:
			l._bloco(g, Vector3(-1.25 + k * 0.31, 1.18, z), Vector3(0.05, 2.2, 0.05), esc, false)
	for k in 6:
		l._bloco(g, Vector3(-1.25, 1.18, -0.85 + k * 0.34), Vector3(0.05, 2.2, 0.05), esc, false)
	for z: float in [-0.92, 0.92]:
		l._bloco(g, Vector3(0, 1.18, z), Vector3(2.6, 2.2, 0.08), esc).visible = false
	var folha_ := Node3D.new()
	folha_.position = Vector3(1.25, 0, 0.92)
	folha_.rotation.y = -2.1
	g.add_child(folha_)
	for k in 6:
		l._bloco(folha_, Vector3(0, 1.18, -0.05 - k * 0.34), Vector3(0.05, 2.2, 0.05), esc, false)
	for y: float in [0.15, 2.2]:
		l._bloco(folha_, Vector3(0, y, -0.9), Vector3(0.06, 0.08, 1.8), esc, false)

## O onibus dois, parado onde bateu: com os farois acesos, virado para o navio.
func _o_onibus() -> void:
	var g := l._grupo(Vector2(8.8, 36.0), PI + 0.32)
	var lata := _lata(Color(0.62, 0.40, 0.14))
	var esc := Sala.velho("escuro")
	l._bloco(g, Vector3(0, 0.5, 0), Vector3(2.5, 0.16, 10.4), esc)
	l._bloco(g, Vector3(0, 2.55, 0), Vector3(2.5, 0.14, 10.4), lata, false)
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(1.22 * s, 1.0, 0), Vector3(0.08, 0.95, 10.4), lata)
		for k in 8:
			l._bloco(g, Vector3(1.22 * s, 1.95, -5.1 + k * 1.44), Vector3(0.08, 1.1, 0.14), lata, false)
		for z: float in [-3.6, 3.4]:
			l._roda(g, Vector3(1.10 * s, 0.46, z), 0.48, 0.34, esc).rotation.z = PI / 2
		l._roda(g, Vector3(0.7 * s, 0.95, 6.82), 0.14, 0.05, l._cor(Color(1.0, 0.88, 0.62), 2.6, 0.2)).rotation.x = PI / 2
		var f := SpotLight3D.new()
		f.position = Vector3(0.7 * s, 1.0, 6.95)
		f.rotation = Vector3(0.04, PI, 0)
		f.light_color = Color(1.0, 0.86, 0.60)
		f.light_energy = 5.0
		f.light_volumetric_fog_energy = 1.6
		f.spot_range = 30
		f.spot_angle = 26
		g.add_child(f)
	l._bloco(g, Vector3(0, 1.6, -5.2), Vector3(2.5, 2.0, 0.08), lata)
	l._bloco(g, Vector3(0, 0.95, 5.2), Vector3(2.5, 0.85, 0.08), lata)
	l._bloco(g, Vector3(0, 0.92, 6.0), Vector3(1.9, 0.75, 1.6), lata, true, Vector3(0.06, 0, 0.05))
	for i in 5:
		for x: float in [-0.75, 0.75]:
			l._bloco(g, Vector3(x, 1.25, 1.95 - i * 1.4), Vector3(0.9, 0.95, 0.12), l._cor(Color(0.20, 0.13, 0.11), 0, 0.9), false)

## O que se ve do cais: a popa, o nome, o castelo escuro la em cima. Tudo um pouco torto, como encalhou.
func _por_fora() -> void:
	var casco := _lata(Color(0.27, 0.31, 0.35))
	var fer := _lata(Color(0.72, 0.30, 0.18))
	var claro := _lata(Color(0.95, 0.93, 0.84))
	var esc := Sala.velho("escuro")
	l._muro(l, Vector2(-9, 12.05), Vector2(9, 12.05), 3.4, fer, [[9.0, 4.6, 0.0, 3.2]])
	var g := Node3D.new()
	g.rotation.z = 0.045
	l.add_child(g)
	l._bloco(g, Vector3(0, 6.2, 9.0), Vector3(18.4, 5.7, 6.2), casco, false)
	l._bloco(g, Vector3(0, 9.3, 9.2), Vector3(18.8, 0.5, 6.6), fer, false)
	l._bloco(g, Vector3(0, 12.0, 5.0), Vector3(14.5, 5.4, 6.4), claro, false)
	l._bloco(g, Vector3(0, 15.6, 4.4), Vector3(16.5, 2.4, 4.6), claro, false)
	for k in 9:                                          # as janelas da ponte, apagadas
		l._bloco(g, Vector3(-6.8 + k * 1.7, 15.7, 6.72), Vector3(1.35, 1.1, 0.06), l._cor(Color(0.02, 0.03, 0.04), 0, 0.15), false)
	for k in 6:
		l._roda(g, Vector3(-5.2 + k * 2.1, 12.4, 8.22), 0.32, 0.06, l._cor(Color(0.02, 0.03, 0.04), 0, 0.15)).rotation.x = PI / 2
	l._roda(g, Vector3(3.0, 19.0, 3.0), 1.3, 5.0, fer)
	l._bloco(g, Vector3(-4.5, 20.0, 3.4), Vector3(0.16, 7.0, 0.16), esc, false)
	l._bloco(g, Vector3(-4.5, 21.6, 3.4), Vector3(3.0, 0.12, 0.12), esc, false)
	l._placa(g, tr("ÚLTIMA MARÉ"), Vector3(0, 7.5, 12.14), 0.0215, Color(0.82, 0.79, 0.68))
	l._placa(g, "GÊNESIS", Vector3(0, 5.6, 12.14), 0.0100, Color(0.62, 0.60, 0.52))
	for x: float in [-9.15, 9.15]:                        # os costados, que somem na nevoa
		l._bloco(l, Vector3(x, 3.4, -25.0), Vector3(0.3, 9.0, 74.4), casco)
	for q: Array in [[-6.5, 5.6, 3.2], [5.6, 4.6, 2.4], [2.4, 4.2, 1.6]]:      # ferrugem que escorreu
		l._bloco(g, Vector3(q[0], q[1], 12.115), Vector3(0.5, q[2], 0.02), fer, false)
	# a rampa baixada
	l._bloco(l, Vector3(0, 0.03, 14.0), Vector3(4.6, 0.10, 4.2), esc)
	for s: float in [-1.0, 1.0]:
		l._bloco(l, Vector3(2.35 * s, 1.8, 13.9), Vector3(0.05, 0.05, 5.2), esc, false, Vector3(0.75, 0, 0))
		l._bloco(l, Vector3(2.35 * s, 1.7, 12.2), Vector3(0.3, 3.4, 0.3), Sala.velho("amarelo"), false)
	# o bote, pendurado por um cabo so
	var bote := Node3D.new()
	bote.position = Vector3(-6.4, 9.3, 13.3)
	bote.rotation = Vector3(0.10, 0.0, -0.62)
	g.add_child(bote)
	var laranja := _lata(Color(1.2, 0.46, 0.14))
	var fundo_ := l._bola(bote, Vector3.ZERO, 1.0, laranja, 0.8)
	fundo_.scale = Vector3(2.1, 0.85, 0.85)
	l._bloco(bote, Vector3(0, 0.12, 0), Vector3(4.3, 0.14, 1.78), claro, false)
	l._bloco(bote, Vector3(0, 0.62, 0), Vector3(2.2, 0.75, 1.2), laranja, false)
	for k in 3:
		l._bloco(bote, Vector3(-0.7 + k * 0.7, 0.70, 0.61), Vector3(0.4, 0.28, 0.02), l._cor(Color(0.02, 0.03, 0.04), 0, 0.15), false)
	l._bloco(g, Vector3(-7.9, 11.4, 13.2), Vector3(0.05, 2.6, 0.05), esc, false)
	for x: float in [-8.0, -4.4]:                           # os turcos do bote
		l._bloco(g, Vector3(x, 11.0, 12.2), Vector3(0.18, 3.2, 0.18), esc, false)
		l._bloco(g, Vector3(x, 12.6, 12.9), Vector3(0.18, 0.18, 1.6), esc, false)
	for y: float in [9.95, 10.4]:                           # a amurada, com um pedaco arrancado
		l._bloco(g, Vector3(1.6, y, 12.3), Vector3(9.6, 0.05, 0.05), esc, false)
	for k in 9:
		l._bloco(g, Vector3(-3.0 + k * 1.15, 9.95, 12.3), Vector3(0.05, 0.95, 0.05), esc, false)
	for k in 6:                                             # marcas de calado
		l._placa(g, str(8 + k * 2), Vector3(7.7, 3.9 + k * 0.42, 12.14), 0.0036, Color(0.80, 0.77, 0.66))
	l._bola(g, Vector3(-4.5, 23.6, 3.4), 0.16, l._cor(Color(1, 0.12, 0.06), 5.0))      # a luz do mastro ainda acende
	l._luz(g, Vector3(-4.5, 23.6, 3.8), Color(1, 0.12, 0.06), 3.0, 12.0)
	# uma janela da ponte acesa, e alguem nela
	l._bloco(g, Vector3(3.4, 15.7, 6.76), Vector3(1.35, 1.1, 0.04), l._cor(Color(1.0, 0.66, 0.30), 1.6), false)
	l._bola(g, Vector3(3.5, 15.75, 6.80), 0.15, l._cor(Color(0.01, 0.01, 0.01), 0, 1.0))
	l._bloco(g, Vector3(3.5, 15.38, 6.80), Vector3(0.46, 0.46, 0.03), l._cor(Color(0.01, 0.01, 0.01), 0, 1.0), false)

func _porao() -> void:
	var ch := _lata(Color(0.50, 0.46, 0.42))
	var fer := _lata(Color(0.70, 0.44, 0.32))
	var esc := Sala.velho("escuro")
	l._bloco(l, Vector3(0, -0.15, -25), Vector3(17.6, 0.3, 74), ch)
	l._bloco(l, Vector3(0, ALT + 0.15, -25), Vector3(17.8, 0.3, 74), fer)
	for s: float in [-1.0, 1.0]:
		l._bloco(l, Vector3(8.2 * s, ALT / 2, -25), Vector3(0.4, ALT, 74), fer)
	for k in 25:                                          # as cavernas do casco
		var z := 11.0 - k * 3.0
		if PORTAS.any(func(q: Array) -> bool: return absf(q[0] - z) < 0.4):
			continue
		for s: float in [-1.0, 1.0]:
			l._bloco(l, Vector3(7.90 * s, ALT / 2, z), Vector3(0.22, ALT, 0.16), esc, false)
			l._bloco(l, Vector3(7.2 * s, ALT - 0.45, z), Vector3(1.6, 0.14, 0.14), esc, false, Vector3(0, 0, -0.55 * s))
		l._bloco(l, Vector3(0, ALT - 0.12, z), Vector3(15.8, 0.24, 0.16), esc, false)
	for z: float in [2.6, 0.3, -15.4, -17.7, -40.4, -42.7, -47.4, -49.7, -54.4, -56.7]:      # trilhos por onde a carga corre, gastos ate brilhar
		l._bloco(l, Vector3(0, 0.012, z), Vector3(15.8, 0.02, 0.12), l._cor(Color(0.42, 0.40, 0.37), 0, 0.35), false)
	for i in PORTAS.size():
		var q: Array = PORTAS[i]
		l._muro(l, Vector2(-8, q[0]), Vector2(8, q[0]), ALT, fer, [[q[1] + 8.0, 2.4, 0.0, 3.0]])
		for s: float in [-1.0, 1.0]:
			l._bloco(l, Vector3(q[1] + 1.27 * s, 1.5, q[0]), Vector3(0.16, 3.0, 0.30), Sala.velho("amarelo"), false)
			if i != 2:
				var m := l._cor(Color(1, 0.1, 0.05), 3.0)
				l._bola(l, Vector3(q[1], 3.55, q[0] + 0.24 * s), 0.11, m)
				var u := l._luz(l, Vector3(q[1], 3.5, q[0] + 0.7 * s), Color(1, 0.1, 0.05), 1.7, 6.5)
				_luzes.append([m, u, i])
		l._bloco(l, Vector3(q[1], 3.08, q[0]), Vector3(2.7, 0.16, 0.30), Sala.velho("amarelo"), false)
		l._placa(l, tr("PORÃO %d") % (i + 1), Vector3(q[1] + (3.0 if q[1] < 1 else -3.0), 4.2, q[0] + 0.11), 0.0068, Color(0.80, 0.76, 0.62))
	# lampadas em corrente: sao elas que mostram o quanto o navio pende
	for q: Array in [[Vector2(3.5, 8.5), 1], [Vector2(-5.0, -2.4), 0], [Vector2(4.6, -6.0), 0], [Vector2(-5.4, -14.6), 1], [Vector2(3.4, -14.2), 0], [Vector2(4.4, -20.0), 0], [Vector2(-5.4, -21.0), 1], [Vector2(-0.6, -29.8), 0], [Vector2(5.8, -34.4), 0], [Vector2(-1.5, -38.6), 1], [Vector2(1.0, -46.0), 1], [Vector2(-1.0, -53.0), 1]]:
		var n := Node3D.new()
		n.position = Vector3(q[0].x, ALT - 0.2, q[0].y)
		l.add_child(n)
		l._bloco(n, Vector3(0, -0.55, 0), Vector3(0.03, 1.1, 0.03), esc, false)
		l._roda(n, Vector3(0, -1.12, 0), 0.24, 0.16, esc, 0.08)
		l._bola(n, Vector3(0, -1.22, 0), 0.08, l._cor(Color(1, 0.70, 0.38), 4.5))
		l._luz(n, Vector3(0, -1.4, 0), Color(1.0, 0.68, 0.38), 3.0, 10.5, q[1] == 1)
		_lampadas.append(n)
	# frestas no conves: a lua entra em laminas
	for q: Vector2 in [Vector2(-3.4, -5.2), Vector2(5.8, -26.5), Vector2(3.4, -52.0)]:
		var f := SpotLight3D.new()
		f.position = Vector3(q.x, ALT - 0.1, q.y)
		f.rotation = Vector3(-PI / 2 + 0.16, 0, 0)
		f.light_color = Color(0.55, 0.74, 1.0)
		f.light_energy = 5.0
		f.light_volumetric_fog_energy = 3.0
		f.spot_range = 8
		f.spot_angle = 17
		l.add_child(f)
		l._bloco(l, Vector3(q.x, ALT - 0.01, q.y), Vector3(1.5, 0.02, 0.35), l._cor(Color(0.50, 0.66, 0.95), 1.6), false)
	_volume_nevoa(Vector3(16, 5.4, 74), Vector3(0, 2.7, -25), 0.05, 3.0, 0.0, Color(0.66, 0.70, 0.72))
	for q: Array in PRESA:
		var g := l._grupo(q[0])
		g.position.y = q[1].y / 2
		_conteiner(g, q[1], q[2])
		_corpo(g, q[1])
		l._bloco(g, Vector3(0, 0.1, q[1].z / 2 + 0.05), Vector3(q[1].x + 0.1, 0.07, 0.03), Sala.velho("amarelo"), false, Vector3(0, 0, 0.28))      # cintas
	# rastros: alguem foi puxado para dentro
	Restos.rastro(self, [Vector2(-4.5, 1.0), Vector2(-4.7, -3.0), Vector2(-6.4, -8.4)], altura, 0.9, 0.9)
	Restos.corpo(l, Vector3(-6.7, 0.0, -11.6), 2.0, "Tome", false, false)
	Caos.registro(l, self, Vector3(-5.6, 0.0, -12.3), "Manifesto de carga", ["“Porões 2 e 3: dois adultos, Dilophosaurus. Sempre juntos. Não acender luz: eles se separam para cercar.”",
		"“Porão 4: catorze ovos. Porão 5: uma caixa sem etiqueta. Se ela chamar, não responda.”"])
	Restos.rastro(self, [Vector2(5.6, -27.6), Vector2(5.0, -31.0)], altura, 0.8, 0.9)
	# a agua que entra pelo casco e escorre para o lado baixo
	var pl := PlaneMesh.new()
	pl.size = Vector2(16.4, 62)
	var am := StandardMaterial3D.new()
	am.albedo_color = Color(0.020, 0.028, 0.028, 0.86)
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.roughness = 0.06
	am.metallic_specular = 0.8
	pl.material = am
	_poca = MeshInstance3D.new()
	_poca.mesh = pl
	_poca.position = Vector3(0, -0.02, -31)
	_poca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(_poca)

func _cabine() -> void:
	var cl := _pele("CENTRAL", 1)
	var mad := Sala.velho("madeira")
	var esc := Sala.velho("escuro")
	l._muro(l, Vector2(-3.2, -24), Vector2(-3.2, -30), 2.8, cl, [[3.0, 1.4, 0.0, 2.3]])
	l._muro(l, Vector2(-8, -24), Vector2(-3.2, -24), 2.8, cl)
	l._muro(l, Vector2(-8, -30), Vector2(-3.2, -30), 2.8, cl)
	l._bloco(l, Vector3(-5.6, 2.87, -27), Vector3(5.0, 0.14, 6.2), esc)
	l._placa(l, tr("CAPITÃ"), Vector3(-3.08, 2.52, -27), 0.0044, Color(0.86, 0.82, 0.68), Vector3(0, PI / 2, 0))
	l._luz(l, Vector3(-5.8, 2.3, -27.2), Color(1.0, 0.74, 0.44), 2.6, 6.0, true)
	l._bola(l, Vector3(-5.8, 2.68, -27.2), 0.10, l._cor(Color(1, 0.76, 0.46), 4.0))
	l._bloco(l, Vector3(-7.3, 0.76, -25.6), Vector3(1.0, 0.06, 2.2), mad)
	l._bloco(l, Vector3(-7.3, 0.38, -25.6), Vector3(0.9, 0.72, 2.0), mad)
	# o radio e a fita
	l._bloco(l, Vector3(-7.45, 1.0, -26.2), Vector3(0.4, 0.42, 0.7), esc, false)
	for k in 3:
		l._bola(l, Vector3(-7.24, 1.08, -26.4 + k * 0.18), 0.022, l._cor([Color(1, 0.3, 0.1), Color(0.3, 1, 0.4), Color(1, 0.7, 0.2)][k], 3.0))
	fita = l._ponto(l, Vector3(-7.1, 0.95, -25.4), "Ouvir a última mensagem", 0.0, 2.2)
	l._bloco(fita, Vector3(0, -0.10, 0), Vector3(0.22, 0.10, 0.34), l._cor(Color(0.14, 0.14, 0.13), 0, 0.4), false)
	for z: float in [-0.08, 0.08]:
		l._roda(fita, Vector3(0, -0.04, z), 0.06, 0.02, l._cor(Color(0.7, 0.67, 0.58), 0, 0.5))
	fita.usado.connect(_ouvir)
	# Odete, no banco dela, com a chave na mao
	Restos.corpo(l, Vector3(-6.1, 0.0, -28.9), 0.9, "Nilda", false, true)
	chave = l._ponto(l, Vector3(-5.5, 0.72, -28.4), "Pegar a chave da proa", 0.0, 2.2)
	l._bloco(chave, Vector3.ZERO, Vector3(0.05, 0.02, 0.22), l._cor(Color(0.72, 0.58, 0.24), 0.5, 0.3), false, Vector3(0, 0.6, 0))
	l._roda(chave, Vector3(0.07, 0, 0.10), 0.05, 0.02, l._cor(Color(0.72, 0.58, 0.24), 0.5, 0.3))
	l._bloco(chave, Vector3(0.14, 0, 0.18), Vector3(0.12, 0.03, 0.07), l._cor(Color(0.60, 0.08, 0.05), 0.2, 0.5), false, Vector3(0, 0.6, 0))
	chave.usado.connect(_pegou_chave)
	l._placa(l, tr("“DAQUI NÃO SAI.”"), Vector3(-5.6, 1.75, -29.89), 0.0052, Color(0.50, 0.06, 0.04), Vector3(0, 0, 0.04))
	# quarenta e um cracha pendurados, um por um
	for k in 41:
		l._bloco(l, Vector3(-7.4 + 0.27 * (k % 14), 2.1 - 0.30 * floorf(k / 14.0), -24.12), Vector3(0.13, 0.19, 0.012), l._cor(Color(0.72, 0.69, 0.58), 0.05, 0.8), false, Vector3(0, 0, 0.08 * sin(k * 2.1)))

func _carga() -> void:
	for c: Array in CARGA:
		var b := AnimatableBody3D.new()
		b.sync_to_physics = false
		b.position = Vector3(c[3], c[2].y / 2 + 0.03, c[1])
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = c[2]
		f.shape = s
		b.add_child(f)
		if c[0] == "caixa":
			_engradado(b, c[2])
		else:
			_conteiner(b, c[2], c[5])
		l.add_child(b)
		_solta.append(b)

func _lastro() -> void:
	var esc := Sala.velho("escuro")
	for i in LEVAS.size():
		var q: Vector2 = LEVAS[i]
		var s := signf(q.x)
		l._bloco(l, Vector3(q.x + 0.35 * s, 0.75, q.y), Vector3(0.5, 1.5, 0.9), _lata(Color(0.30, 0.31, 0.27)))
		l._roda(l, Vector3(q.x + 0.08 * s, 1.18, q.y), 0.20, 0.05, l._cor(Color(0.80, 0.76, 0.62), 0.25, 0.4)).rotation.z = PI / 2      # o ponteiro de adernar
		for k in 3:                                        # os canos do lastro, que descem para o casco
			l._roda(l, Vector3(q.x + 0.5 * s, 2.9, q.y - 0.3 + 0.3 * k), 0.07, 5.0, esc)
		if i < 3:
			l._placa(l, tr("LASTRO"), Vector3(q.x + 0.09 * s, 1.72, q.y), 0.0034, Color(0.86, 0.80, 0.55), Vector3(0, -PI / 2 * s, 0))
		l._luz(l, Vector3(q.x - 0.7 * s, 2.3, q.y), Color(1.0, 0.80, 0.42), 2.2, 5.0)
		var n := l._ponto(l, Vector3(q.x, 1.0, q.y), "Segure para tombar o navio", 1.2, 2.2)
		var braco := Node3D.new()
		braco.name = "Braco"
		n.add_child(braco)
		l._bloco(braco, Vector3(0.05 * s, 0.28, 0), Vector3(0.05, 0.62, 0.05), l._cor(Color(0.55, 0.08, 0.05), 0.15, 0.4), false)
		l._bola(braco, Vector3(0.05 * s, 0.60, 0), 0.06, l._cor(Color(0.70, 0.10, 0.06), 0.3, 0.3))
		n.usado.connect(_puxar.bind(i))
		alavancas.append(n)
	l._placa(l, tr("A CARGA CORRE PARA O LADO BAIXO"), Vector3(7.72, 2.7, 8.6), 0.0026, Color(0.86, 0.72, 0.30), Vector3(0, -PI / 2, 0))

func _proa() -> void:
	var fer := _lata(Color(0.70, 0.44, 0.32))
	var esc := Sala.velho("escuro")
	# a porta estanque
	_folha_proa = Node3D.new()
	_folha_proa.position = Vector3(-1.2, 0, -36)
	l.add_child(_folha_proa)
	l._bloco(_folha_proa, Vector3(1.2, 1.5, 0), Vector3(2.36, 2.96, 0.14), _lata(Color(0.42, 0.42, 0.36)), false)
	for y: float in [0.5, 1.5, 2.5]:
		l._bloco(_folha_proa, Vector3(1.2, y, 0.09), Vector3(2.2, 0.10, 0.06), esc, false)
	_fechar_vao("proa", Vector3(0, 1.5, -36), Vector3(2.4, 3.0, 0.3))
	volante = l._ponto(l, Vector3(0, 1.3, -35.75), "Segure para abrir a proa", 2.2, 2.3)
	var aro := TorusMesh.new()
	aro.inner_radius = 0.26
	aro.outer_radius = 0.31
	l._malha(volante, aro, Vector3.ZERO, l._cor(Color(0.62, 0.10, 0.06), 0.25, 0.4), Vector3(PI / 2, 0, 0))
	for k in 3:
		l._bloco(volante, Vector3.ZERO, Vector3(0.56, 0.035, 0.03), esc, false, Vector3(0, 0, k * PI / 3))
	volante.usado.connect(_abrir_proa)
	l._luz(l, Vector3(0, 3.2, -35.2), Color(1.0, 0.62, 0.30), 1.4, 5.0)
	# o rasgo: chapas dobradas para fora, e a lua entrando por ele
	l._muro(l, Vector2(-8, -62), Vector2(8, -62), ALT, fer, [[8.0, 4.4, 0.0, 3.8]])
	for q: Array in [[-2.1, 0.8, 0.5, 1.7], [-1.9, 2.5, 0.9, 1.6], [2.1, 0.9, -0.55, 1.8], [1.9, 2.7, -0.9, 1.7], [-0.8, 3.8, 1.8, 1.4], [0.9, 3.7, -1.9, 1.6]]:
		var pr := PrismMesh.new()
		pr.size = Vector3(q[3], q[3] * 0.8, 0.06)
		l._malha(l, pr, Vector3(q[0], q[1], -62.25), fer, Vector3(-0.5, 0, -q[2] * 1.3))
	var f := SpotLight3D.new()
	f.position = Vector3(1.5, 7.5, -76)
	f.light_color = Color(0.56, 0.74, 1.0)
	f.light_energy = 14.0
	f.light_volumetric_fog_energy = 2.4
	f.spot_range = 34
	f.spot_angle = 26
	f.shadow_enabled = true
	l.add_child(f)
	f.look_at(Vector3(0, 1.0, -58))
	var lama := l._cor(Color(0.075, 0.066, 0.048), 0, 0.55)
	l._bloco(l, Vector3(0, -0.36, -78), Vector3(18, 0.6, 32), lama)
	var junco := l._cor(Color(0.10, 0.12, 0.055), 0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var haste := CylinderMesh.new()
	haste.bottom_radius = 0.02
	haste.top_radius = 0.006
	haste.height = 1.8
	haste.radial_segments = 4
	haste.rings = 1
	haste.material = junco
	mm.mesh = haste
	mm.instance_count = 900
	for i in 900:
		var x := _rng.randf_range(3.0, 22.0) * (1.0 if i % 2 else -1.0)
		var z := _rng.randf_range(-92.0, -64.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2))).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.4)), Vector3(x, 0.7, z)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	l.add_child(mi)
	var tronco := l._cor(Color(0.035, 0.035, 0.032), 0, 1.0)
	for k in 34:
		var p := Vector2(_rng.randf_range(4.5, 26.0) * (1.0 if k % 2 else -1.0), _rng.randf_range(-98.0, -68.0))
		var alto := _rng.randf_range(6, 11)
		l._roda(l, Vector3(p.x, alto / 2 - 0.3, p.y), _rng.randf_range(0.16, 0.34), alto, tronco, 0.05)
		for j in 3:
			l._bloco(l, Vector3(p.x, alto * (0.45 + 0.17 * j), p.y), Vector3(1.8 - 0.4 * j, 0.07, 0.07), tronco, false, Vector3(0, k + j * 2.0, 0.5))
	_volume_nevoa(Vector3(60, 6, 40), Vector3(0, 2, -82), 0.16, 1.8, -0.2, Color(0.62, 0.78, 0.74))

func _fechar_vao(nome: String, p: Vector3, tam: Vector3) -> void:
	var g := Node3D.new()
	g.position = p
	l.add_child(g)
	_corpo(g, tam)
	_barra[nome] = g.get_child(0)

func _barrar(nome: String, sim: bool) -> void:
	(_barra[nome] as StaticBody3D).collision_layer = 1 if sim else 0

# ---------- o navio tomba ----------

func aberta(i: int) -> bool:
	return PORTAS[i][1] * lado < 0 and (correndo == -1.0 or correndo > _dura * 0.75)

## O casco geme, e logo depois a carga corre para o outro lado.
func tombar(para: float, dura := 2.2, geme := GEME) -> void:
	if para == lado and correndo == -1.0:
		return
	lado = para
	_de = _k
	_dura = dura
	correndo = -geme
	_carregou = false
	_marcar()
	davi._tocar(Kit.som("nav_gemido"), -2, _rng.randf_range(0.92, 1.08))
	acertar()

var _carregou := false                           # a carga ja comecou a correr neste tombo

func _mover_carga(dt: float) -> void:
	var antes := correndo
	correndo += dt
	if correndo < 0 and antes < 0 and not _carregou:
		return
	if not _carregou:
		_carregou = true
		_som_carga.position = Vector3(0, 1.5, clampf(davi.global_position.z, -56, 1))
		_som_carga.stream = Kit.som("nav_corre")
		_som_carga.pitch_scale = 2.2 / _dura
		_som_carga.play()
	var k := clampf(correndo / _dura, 0, 1)
	var fim := 1.0 if lado > 0 else 0.0
	_por_carga(lerpf(_de, fim, k * k))             # pega velocidade, como coisa pesada
	_empurrar(davi)
	for b in bichos:
		if b.visible:
			_empurrar(b)
	if k >= 1:
		correndo = -1.0
		_k = fim
		_som_batida.position = Vector3(7.0 * lado, 1.5, _som_carga.position.z)
		_som_batida.stream = Kit.som("nav_bate")
		_som_batida.play()
		davi.cam.tremor = maxf(davi.cam.tremor, 0.9)
		_marcar()
		acertar()

func _por_carga(k: float) -> void:
	_k = k
	for i in _solta.size():
		_solta[i].position.x = lerpf(CARGA[i][3], CARGA[i][4], k)

## A carga nao atravessa ninguem: joga para o lado e machuca.
func _empurrar(n: Node3D) -> void:
	var folga := 0.36 if n == davi else 0.55
	for i in _solta.size():
		var c: Array = CARGA[i]
		var o := _solta[i].position
		var d := n.global_position - o
		var mx: float = c[2].x / 2 + folga
		var mz: float = c[2].z / 2 + folga
		if absf(d.x) >= mx or absf(d.z) >= mz or signf(d.x) != lado and absf(d.x) > 0.6:
			continue
		if c[0] == "cabine" and d.x < 0:
			n.global_position.x = o.x - mx
		elif c[0] == "porta":                          # atras dele esta a antepara: so ha saida para ca, ou ja no vao
			n.global_position.z = o.z - mz - 0.05 if d.z < -c[2].z / 2 else o.z + mz + 0.02
		else:
			n.global_position.z = o.z + (mz + 0.02) * (1.0 if d.z > 0 else -1.0)
		if n == davi:
			if not Nivel.paz() and not eventos.has("bateu"):
				eventos["bateu"] = true                  # uma vez por tombo
				davi.ferir(1, o, REGRA_CARGA)
		elif n.get_meta("modo") != FOGE:
			eventos["carga_nele"] = true
			_foge(n)
			n.falar("grunhido", 4)
			_dizer("carga_nele", "A carga acertou ele. Ele vai pensar duas vezes.", 4.0)

func _puxar(i: int) -> void:
	alavancas[i].progresso = 0.0
	if correndo != -1.0 or fuga >= 0:
		return
	eventos.erase("bateu")
	davi._tocar(Kit.som("corrente"), -4, 0.8)
	tombar(-lado)
	for b in bichos:
		if b.visible:
			_atordoar(b)
	var s := passo()
	if s == 2 and i == 0:
		Missoes.avancar(MISSAO, 2)
		abrigar(Vector2(6.2, 6.4))
		bichos[0].visible = true
		bichos[0].falar("chiado", 2)
		legenda.emit("O navio inteiro virou de lado. Uma porta abriu, e algo chiou lá dentro.", 5.5)
	elif s == 3 and i == 1:
		Missoes.avancar(MISSAO, 3)
		abrigar(Vector2(6.3, -13.0))
		bichos[1].visible = true
		legenda.emit("A porta da direita abriu. São dois.", 4.0)
	elif s == 4 and i == 2:
		Missoes.avancar(MISSAO, 4)
		abrigar(Vector2(-6.4, -21.2))
		legenda.emit("O contêiner saiu da frente da cabine.", 4.0)
	acertar()

# ---------- estado ----------

func repor() -> void:
	_cena += 1
	fuga = -1.0
	balanco = 0.0
	correndo = -1.0
	_saiu = false
	eventos.erase("fita")
	eventos.erase("bateu")
	davi.set_physics_process(true)
	davi.controle = true
	if passo() == 8:                                 # de novo a corrida, com o vento a favor
		Missoes.saltar(MISSAO, 7)
	var s := passo()
	lado = 1.0 if s in [3, 5, 6, 7] else -1.0
	_por_carga(1.0 if lado > 0 else 0.0)
	_marcar_depois(s)
	for i in 2:
		var b := bichos[i]
		b._acao += 1
		b.ocupado = false
		b.parar()
		b.set_meta("espera", 1.0 + i * 1.7)
		b.set_meta("viu", 0.0)
		b.set_meta("rota", [])
		b.set_meta("isca", false)
		b.set_meta("encara", 0.0)
		b.set_meta("perdeu", 0.0)
		b.set_meta("zona", i)
		b.visible = s >= 3 + i and s < 9
		b.colocar(_em([Vector2(5.0, -7.0) if s == 3 else Vector2(-6.0, -4.0), Vector2(6.4, -30.0)][i]))
		_mudar(b, RONDA)
	acertar()

func _marcar_depois(s: int) -> void:
	_barrar("proa", s < 8)
	_folha_proa.rotation.y = 0.0 if s < 8 else 1.7
	_marcar()

func acertar() -> void:
	var s := passo()
	lista.ativo = s == 1
	var parado := correndo == -1.0
	for i in 4:
		alavancas[i].ativo = parado and fuga < 0 and s >= [2, 3, 4, 5][i] and s < 8
		alavancas[i].get_node("Braco").rotation.x = 0.55 * lado
	fita.ativo = s == 5 and not eventos.has("fita")
	chave.ativo = s == 6
	chave.visible = s <= 6
	volante.ativo = s == 7
	for q: Array in _luzes:
		var c := Color(0.15, 1.0, 0.40) if aberta(q[2]) else Color(1.0, 0.10, 0.05)
		(q[0] as StandardMaterial3D).albedo_color = c
		(q[0] as StandardMaterial3D).emission = c
		(q[1] as OmniLight3D).light_color = c

func em_perigo() -> bool:
	return fuga >= 0 and not _saiu or passo() >= 3 and bichos.any(func(b: Vulto) -> bool: return b.visible and b.get_meta("modo", RONDA) == CACA)

func levando() -> Array:
	var t := []
	var s := passo()
	if s in [2, 3, 4, 5, 6, 7]:
		t.append(tr("Navio tombado para a direita") if lado > 0 else tr("Navio tombado para a esquerda"))
	if s in [7, 8]:
		t.append(tr("Chave da proa"))
	return t

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	var z := davi.global_position.z
	match passo():
		1: return Vector2(3.4, 21.6)
		2: return LEVAS[0] if z < 12 else Vector2(0, 12)
		3: return LEVAS[1] if z < 0 else Vector2(-4.5, 0) if lado > 0 else LEVAS[0]
		4: return LEVAS[2] if z < -18 else Vector2(4.5, -18) if lado < 0 else LEVAS[1]
		5: return Vector2(-7.1, -25.4) if lado > 0 or z < -24 and davi.global_position.x < -3.2 else LEVAS[2]
		6: return Vector2(-5.5, -28.4)
		7: return Vector2(0, -36)
		8:
			for i in [3, 4, 5]:
				if z > PORTAS[i][0]:
					return Vector2(PORTAS[i][1], PORTAS[i][0])
			return RASGO
	return Vector2.INF

# ---------- as tarefas ----------

func _ler_lista() -> void:
	if not Missoes.avancar(MISSAO, 1):
		return
	davi._tocar(Kit.som("pagina"), -5, 1.0)
	if not ler("Lista de embarque", ["“Navio Última Maré. Passageiros: quarenta e um.” Os quarenta e um nomes estão riscados, com régua.",
			"Por cima, outra letra: “Vai a carga. O pessoal espera a próxima viagem.”", "“Capitã: Odete.” Ao lado do nome, no lugar da assinatura, alguém escreveu: “Não.”"]):
		legenda.emit("Quarenta e um nomes riscados. Por cima: “Vai a carga.”", 6.0)
	acertar()
	abrigar(Vector2(1.6, 19.0))
	davi._tocar(Kit.som("nav_apito"), -10, 1.0)

func _ouvir() -> void:
	if passo() != 5 or eventos.has("fita"):
		return
	eventos["fita"] = true
	fita.ativo = false
	davi._tocar(Kit.som("clique"), -6, 0.9)
	abrigar(Vector2(-5.2, -26.2))
	var esta := _cena
	for q: Array in [["nav_1", "[fita] — Cais, aqui é a capitã Odete. O porão está cheio. Cadê o meu pessoal?"], ["nav_2", "[fita] — Não tem pessoal, capitã. A carga é a viagem. Saia com a maré."],
			["nav_3", "[fita] — A carga respira. E ela chamou o meu imediato pelo nome."], ["nav_4", "[fita] — Uma mulher me achou no rádio, na dezessete. Disse: se isso sair da ilha, não para mais."],
			["nav_5", "[fita] — Então eu abri o lastro e encalhei o navio. Daqui não sai."]]:
		_radio.stream = Kit.som(q[0])
		_radio.play()
		var s := _radio.stream.get_length()
		legenda.emit(q[1], s + 0.4)
		await _esperar(s + 0.5)
		if esta != _cena or not is_inside_tree():
			eventos.erase("fita")
			return
	eventos.erase("fita")
	Missoes.avancar(MISSAO, 5)
	acertar()

func _pegou_chave() -> void:
	if not Missoes.avancar(MISSAO, 6):
		return
	Missoes.pegar("chave_proa")
	davi._tocar(Kit.som("item"), -6, 1.0)
	acertar()
	abrigar(Vector2(-5.2, -26.6))
	legenda.emit("DAVI — Ela ficou a bordo para ninguém ligar isto de novo.", 5.0)

func _abrir_proa() -> void:
	volante.progresso = 0.0
	if not Missoes.avancar(MISSAO, 7):
		return
	fuga = 0.0
	balanco = 0.0
	davi._tocar(Kit.som("porta_aco"), 0, 0.7)
	create_tween().tween_property(_folha_proa, "rotation:y", 1.7, 0.7)
	_barrar("proa", false)
	eventos.erase("bateu")
	if lado < 0:
		tombar(1.0, 1.0, 0.3)
	_marcar()
	acertar()
	davi.cam.tremor = 0.8
	legenda.emit("O lastro soltou. O navio vai balançar sozinho. Passe na luz verde.", 5.0)

## Do outro lado do rasgo, a lama. O navio aderna ate o fim e a carga tapa a saida.
func _sair() -> void:
	_saiu = true
	var esta := _cena
	if not Missoes.avancar(MISSAO, 8):
		return
	Missoes.achar("pantano")
	davi._tocar(Kit.som("nav_gemido"), 2, 0.8)
	for b in bichos:
		b.parar()
	var cx := Node3D.new()
	cx.position = Vector3(-6.0, 1.48, -60.4)
	l.add_child(cx)
	_conteiner(cx, Vector3(6.6, 2.9, 2.2), 3)
	_corpo(cx, Vector3(6.6, 2.9, 2.2))
	var tw := create_tween()
	tw.tween_property(cx, "position:x", 0.0, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	if esta != _cena or not is_inside_tree():
		return
	for b in bichos:
		b.visible = false
	_som_batida.position = Vector3(0, 1.5, -61)
	_som_batida.stream = Kit.som("nav_bate")
	_som_batida.play()
	davi.cam.tremor = 1.1
	legenda.emit("A carga tapou o rasgo. Eles ficaram a bordo. O navio não vai partir.", 5.5)
	await _esperar(1.6)
	if esta == _cena and is_inside_tree():
		davi._tocar(Kit.som("nav_apito"), -8, 0.9)
	await _esperar(3.8)
	if esta == _cena and is_inside_tree():
		Mochila.guardar()
		terminou.emit()

# ---------- os dois ----------

func _mudar(b: Vulto, m: int) -> void:
	b.set_meta("modo", m)
	b.set_meta("t", 0.0)

func _seguir(b: Vulto, v: float) -> bool:
	var r: Array = b.get_meta("rota")
	while not r.is_empty() and b.distancia(r[0]) < 0.6:
		r.pop_front()
	if r.is_empty():
		b.parar()
		return true
	b.ir(r[0], v)
	return false

## O adernar tira o chao dos dois. Depois eles vao ver quem mexeu.
func _atordoar(b: Vulto) -> void:
	b.parar()
	b.set_meta("viu", minf(b.get_meta("viu"), 0.4))
	b.set_meta("rota", [])
	b.set_meta("onde", davi.global_position)
	_mudar(b, TONTO)

func _foge(b: Vulto) -> void:
	var longe_: Vector2 = RONDA_P[b.get_meta("zona")][0]
	for q: Vector2 in RONDA_P[b.get_meta("zona")]:
		if _em(q).distance_to(davi.global_position) > _em(longe_).distance_to(davi.global_position):
			longe_ = q
	b._acao += 1
	b.ocupado = false
	b.set_meta("rota", _rota(b, _em(longe_)))
	b.set_meta("viu", 0.0)
	b.set_meta("encara", 0.0)
	_mudar(b, FOGE)
	b.falar("rosnado", 0)

func _escutar(p: Vector3, alcance: float, isca: bool) -> void:
	if passo() < 3 or passo() > 7 or not _pronto or fuga >= 0 or p.z > 0.5 and not isca:
		return
	for b in bichos:
		var m: int = b.get_meta("modo", RONDA)
		if not b.visible or m in [FOGE, CACA, TONTO] or b.distancia(p) > alcance * (1.0 if isca else 1.2) or not isca and alcance < 5.5 or m == OUVIR and b.get_meta("isca") and not isca:
			continue
		if absf(p.z - b.global_position.z) > 1 and (p.z < -18) != (b.global_position.z < -18) and lado > 0:      # a porta entre os poroes esta tapada
			continue
		var r := _rota(b, p + Vector3(0.9, 0, 0).rotated(Vector3.UP, bichos.find(b) * 3.0) * (1.0 if isca else 0.0))
		if r.is_empty():
			continue
		if m != OUVIR:
			b.falar("chiado", -4)
		b.set_meta("rota", r)
		b.set_meta("isca", isca)
		_mudar(b, OUVIR)

func _limpo(b: Vulto, p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(b.global_position + Vector3.UP * 1.45 + b.frente() * 0.2, p, 1)
	q.exclude = [davi.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _ve(b: Vulto) -> bool:
	var p := davi.global_position
	if davi.morto or p.z > 0.3 or CABINE.has_point(Vector2(p.x, p.z)):
		return false
	var d := b.distancia(p)
	var f := b.frente().dot(((p - b.global_position) * Vector3(1, 0, 1)).normalized())
	var ate := 13.0 if davi.lanterna() else 4.4 if davi.mov.agachado else 9.0
	if d > ate or f < 0.3 and d > 1.3:
		return false
	return _limpo(b, p + Vector3.UP * (0.45 if davi.mov.agachado else 1.35))

## Preso na luz: so o que esta bem no meio do facho. O outro continua andando.
func preso(b: Vulto) -> bool:
	return davi.lanterna() and not davi.morto and b.distancia(davi.global_position) < 11.0 and davi.encara(b.global_position + Vector3.UP * 1.2, 0.95) and _limpo(b, davi.global_position + Vector3.UP * 1.3)

func _na_luz(b: Vulto, dt: float) -> bool:
	if not preso(b):
		b.set_meta("encara", maxf(0.0, float(b.get_meta("encara")) - dt * 0.6))
		return false
	var k: float = b.get_meta("encara") + dt
	if k - dt <= 0.0:
		b.falar("chiado", 2)
	b.set_meta("encara", k)
	b.parar()
	var p := davi.global_position
	b.rotation.y = rotate_toward(b.rotation.y, atan2(b.global_position.x - p.x, b.global_position.z - p.z), dt * 5.0)
	_dizer("luz", "A luz segura este. Cuidado com o outro.", 4.0)
	return true

func _bicho(b: Vulto, dt: float) -> void:
	var m: int = b.get_meta("modo")
	var t: float = b.get_meta("t") + dt
	b.set_meta("t", t)
	var p := davi.global_position
	var ve := _ve(b)
	var ganho := 1.3 if davi.lanterna() else 0.7 if davi.mov.agachado else 1.0
	var viu := clampf(float(b.get_meta("viu")) + (dt * ganho * Nivel.sente() if ve else -dt * 0.4), 0.0, 1.0)
	b.set_meta("viu", viu)
	if m != FOGE and m != TONTO and _na_luz(b, dt):
		if float(b.get_meta("encara")) > 2.6:
			_foge(b)
		return
	match m:
		TONTO:
			if correndo == -1.0 and t > 3.6:
				var onde: Vector3 = b.get_meta("onde")
				b.set_meta("isca", false)
				var r := _rota(b, onde)
				b.set_meta("rota", r if not r.is_empty() and b.distancia(onde) < 22 else [])
				_mudar(b, OUVIR)
		RONDA:
			if viu >= 0.75:
				_ataca(b)
				return
			if _seguir(b, 1.15) and not b.ocupado:
				var e: float = b.get_meta("espera") - dt
				b.set_meta("espera", e)
				if e < 0:
					b.set_meta("espera", _rng.randf_range(1.4, 3.6))
					b.set_meta("zona", 0 if b.global_position.z > -18 else 1)
					b.set_meta("rota", _rota(b, _em((RONDA_P[b.get_meta("zona")] as Array).pick_random())))
		OUVIR:
			if viu >= 0.75:
				_ataca(b)
			elif _seguir(b, 3.4 if b.get_meta("isca", false) else 2.1) and t > (6.0 if b.get_meta("isca", false) else 3.5):
				b.set_meta("isca", false)
				_mudar(b, RONDA)
		CACA:
			var perdeu: float = 0.0 if ve else float(b.get_meta("perdeu")) + dt
			b.set_meta("perdeu", perdeu)
			if davi.morto or t > 18.0 or perdeu > 3.2:
				b.parar()
				b.set_meta("viu", 0.0)
				b.set_meta("rota", [])
				_mudar(b, RONDA)
				return
			var d := b.distancia(p)
			if d < 2.0 and ve:
				_golpe(b)
				for o in bichos:                      # depois do golpe os dois recuam: da tempo de sumir de novo
					if o.visible:
						_foge(o)
				return
			if ve and fmod(t, 0.35) < dt or (b.get_meta("rota") as Array).is_empty():
				b.set_meta("rota", _rota(b, p))
			_seguir(b, 3.9 * Nivel.rapidez())
		FOGE:
			if _seguir(b, 4.2) and t > 5.0:
				b.set_meta("viu", 0.0)
				_mudar(b, RONDA)

func _golpe(b: Vulto) -> void:
	b.parar()
	b.agir("Golpe", "rosnado", 4)
	if not Nivel.paz():
		davi.ferir(Nivel.dano(1), b.global_position, REGRA if fuga < 0 else REGRA_FIM)

## Um vem de frente; o outro da a volta.
func _ataca(b: Vulto) -> void:
	_dizer("viram", "Ele viu você. Mire a lanterna nele, ou quebre a visão com a carga.", 4.5)
	b.falar("chiado", 6)
	b.set_meta("perdeu", 0.0)
	b.set_meta("rota", [])
	_mudar(b, CACA)
	var de := (davi.global_position - b.global_position) * Vector3(1, 0, 1)
	for o in bichos:
		if o != b and o.visible and o.get_meta("modo") in [RONDA, OUVIR] and o.distancia(davi.global_position) < 20:
			o.set_meta("rota", _rota(o, davi.global_position + de.normalized().rotated(Vector3.UP, 1.4) * 3.5))
			o.set_meta("isca", false)
			_mudar(o, OUVIR)

## A corrida: o navio balanca no ritmo dele, e os dois vem atras.
func _correr(dt: float) -> void:
	var antes := fuga
	fuga += dt
	balanco += dt
	if balanco > RITMO and correndo == -1.0:
		balanco = 0.0
		eventos.erase("bateu")
		tombar(-lado, 0.9, 0.5)
	if antes < VEM and fuga >= VEM:
		for i in 2:
			var b := bichos[i]
			b._acao += 1
			b.ocupado = false
			b.visible = true
			b.set_meta("rota", [])
			b.set_meta("espera", 0.0)
			b.set_meta("encara", 0.0)
			b.colocar(_em([Vector2(-5.4, -20.6), Vector2(6.4, -21.2)][i]), _em(Vector2(0, -36)))
		bichos[0].falar("chiado", 8)
	if fuga < VEM:
		return
	var p := davi.global_position
	for i in 2:
		var b := bichos[i]
		if davi.morto:
			b.parar()
			continue
		var e: float = float(b.get_meta("espera")) - dt
		b.set_meta("espera", e)
		if _na_luz(b, dt):
			if float(b.get_meta("encara")) > 2.6:
				b.set_meta("encara", 0.0)
				b.set_meta("espera", 3.0)
				b.falar("rosnado", 0)
			continue
		if e > 0 or b.ocupado:
			b.parar()
			continue
		if (b.get_meta("rota") as Array).is_empty() or fmod(fuga + i * 0.1, 0.3) < dt:
			b.set_meta("rota", _rota(b, p))
		_seguir(b, (4.5 - 0.3 * i) * Nivel.rapidez())
		if b.distancia(p) < 1.9 and _limpo(b, p + Vector3.UP * 1.0):
			_golpe(b)
			for o in bichos:
				o.set_meta("espera", 2.8)

func _physics_process(dt: float) -> void:
	_t += dt
	_lago_mat.set_shader_parameter("agora", Time.get_ticks_msec() / 1000.0)
	if not _pronto:
		return
	var p := davi.global_position
	var s := passo()
	if s == 1 and _t > 1.5:
		_dizer("chegou", "O cais. O navio ainda está aqui.", 4.5)
	if s == 2 and p.z < 11:
		_dizer("porao", "O convés partiu ao meio. O outro lado só pelo porão.", 5.0)
	if correndo != -1.0:
		_mover_carga(dt)
	# o navio pende devagar; a camera e as lampadas mostram
	var a := 0.075 * lado if p.z < 12.0 and p.z > -62.5 else 0.0
	davi.cam.aderna = lerpf(davi.cam.aderna, a, 1.0 - exp(-1.9 * dt))
	for i in _lampadas.size():
		_lampadas[i].rotation.z = lerpf(_lampadas[i].rotation.z, 0.24 * lado + 0.05 * sin(_t * 1.7 + i), 1.0 - exp(-2.2 * dt))
	_poca.rotation.z = lerpf(_poca.rotation.z, -0.014 * lado, 1.0 - exp(-1.2 * dt))
	_poca.position.y = lerpf(_poca.position.y, 0.05 if fuga >= 0 else -0.04, 1.0 - exp(-0.4 * dt))
	_range -= dt
	if _range < 0 and p.z < 12:                      # o casco nunca fica quieto
		_range = _rng.randf_range(9, 19)
		if correndo == -1.0:
			davi._tocar(Kit.som("nav_range"), -16, _rng.randf_range(0.85, 1.1))
	if fuga >= 0 and not _saiu:
		_correr(dt)
		if p.z < -63.2 and not davi.morto:
			_sair()
	elif s in [3, 4, 5, 6, 7]:
		for b in bichos:
			if b.visible:
				_bicho(b, dt)
	var perto := INF
	for b in bichos:
		if b.visible and not _saiu:
			perto = minf(perto, b.distancia(p))
	_bate -= dt
	if perto < 9 and _bate < 0 and not davi.morto and p.z < 0.3:
		_bate = lerpf(0.45, 1.2, perto / 9.0)
		_coracao.volume_db = lerpf(-6, -20, perto / 9.0)
		_coracao.play()

## A planta do navio.
func folha() -> Dictionary:
	return {"area": Rect2(-34, -72, 68, 118), "ruas": [Rect2(-15, 12.5, 30, 30), Rect2(-7.7, 0.3, 15.4, 11.4), Rect2(-7.7, -17.7, 15.4, 17.4), Rect2(-7.7, -35.7, 15.4, 17.4), Rect2(-7.7, -42.7, 15.4, 6.4), Rect2(-7.7, -49.7, 15.4, 6.4), Rect2(-7.7, -56.7, 15.4, 6.4), Rect2(-7.7, -61.7, 15.4, 4.4)],
		"quadras": [Rect2(-9.4, -62.4, 18.8, 74.6)],
		"marcas": [["CAIS", Vector2(0, 28)], ["LASTRO", Vector2(3, 6)], ["CAPITÃ", Vector2(-5, -27)], ["PROA", Vector2(0, -59)]], "saidas": [["Pântano", Vector2(0, -68)]]}
