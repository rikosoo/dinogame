class_name Treino
extends Regiao
## Acampamento da Genesis: um lugar cercado onde se aprende tudo fazendo, antes de haver perigo.
## Nada aqui mata. O Deinonychus esta preso na jaula, e os herbivoros pastam do lado de fora da cerca.

const PASSOS := [
	["Olhe em volta", "Mova o mouse para olhar.\nVocê está seguro aqui."],
	["Ande até a fogueira", "{W} {A} {S} {D} andam.\nV troca entre 1ª e 3ª pessoa."],
	["Observe de longe", "Segure o botão direito para usar o binóculo e mire nos Brachiosaurus, à esquerda."],
	["Abra o caderno", "Aperte Tab. O que você observa vira anotação, e ela ajuda a sobreviver.\nTab fecha."],
	["Abra o mapa", "Aperte M. Ele mostra onde você está, as tarefas e para onde ir.\nM fecha."],
	["Acenda a lanterna", "Passe pela porta e entre na caixa de metal com a placa ENTRADA. Lá dentro, aperte F.\nNo escuro ela ajuda, mas também mostra onde você está."],
	["Dê corda na lanterna", "A bateria está acabando. Segure T até carregar.\nA manivela faz barulho."],
	["Pule a barreira", "Ande para a frente e aperte Espaço."],
	["Passe por baixo", "Segure Ctrl, ou aperte C para ficar agachado, e atravesse."],
	["Cuide do ferimento", "O arame cortou você. Pegue o curativo com E. Depois fique parado e segure o botão esquerdo."],
	["Correr faz barulho", "Segure Shift e corra perto da jaula. O anel no chão mostra até onde o som chega."],
	["Encare o Deinonychus", "Ele ataca pelas costas. Pare, acenda a lanterna e olhe para ele até que recue."],
	["Jogue uma pedra", "Pegue uma com E. Segure o botão esquerdo para mirar e solte. Jogue longe: ele vai atrás do som."],
	["Acenda um sinalizador", "Pegue com E e escolha com 2 ou com a roda do mouse. Jogue perto da jaula: ele teme o fogo."],
	["Grave a voz dele", "Pegue o gravador com E. Quando ele assobiar, aperte G."],
	["Toque a fita", "Escolha o gravador com 3 e aperte o botão esquerdo. Ele vai até a voz e deixa o caminho livre."],
	["Passe sem ser visto", "Apague a lanterna com F e siga agachado ao lado da jaula. Se ele notar, você volta."],
	["Atravesse a água", "Quem mora na água sente ela se mexer. Vá agachado, sem balançar as latas."],
	["Abra o portão", "Segure E no portão. Lá fora nenhum deles está preso."],
]
const OLHAR := 0
const ANDAR := 1
const BINOCULO := 2
const CADERNO := 3
const MAPA := 4
const LANTERNA := 5
const CORDA := 6
const PULAR := 7
const AGACHAR := 8
const CURAR := 9
const CORRER := 10
const ENCARAR := 11
const PEDRA := 12
const FOGO := 13
const GRAVAR := 14
const TOCAR := 15
const FURTIVO := 16
const AGUA := 17
const PORTAO := 18

const LADO := 7.0                                    # metade da largura do corredor
const JAULA := Rect2(3.2, -70, 10, 26)               # x, z, largura, comprimento
const FOLGA := 1.9                                   # o focinho chega na grade, o corpo nao
const NIVEL := -0.12                                 # altura da agua

var passo := 0
var quanto := 0.0               # 0..1 do passo atual
var aparece := 0.0              # o quadro surge e some entre os passos
var pular := 0.0
var preso: Vulto                # o Deinonychus da jaula
var manada: Array[Vulto] = []
var atencao := 0.0              # no trecho furtivo e na agua
var _feito := false
var _pausa := 1.5
var _r := FastNoiseLite.new()
var _portoes := {}              # passo que o abre -> porta
var _yaw := 0.0
var _pitch := 0.0
var _marca := false             # o acontecimento que o passo espera
var _som := Vector3.INF
var _som_t := 0.0
var _calma := 0.0
var _pasto := 2.0
var _voz := 0.0
var _portao: Ponto
var _latas: Array[Node3D] = []
var _bate := 0.0
var _saiu := false

static func feito() -> bool:
	var c := ConfigFile.new()
	c.load(Idioma.ARQUIVO)
	return c.get_value("jogo", "treino", false)

static func marcar(sim: bool) -> void:
	var c := ConfigFile.new()
	c.load(Idioma.ARQUIVO)
	c.set_value("jogo", "treino", sim)
	c.save(Idioma.ARQUIVO)

func altura(x: float, z: float) -> float:
	var h := _r.get_noise_2d(x, z) * 3.0 * smoothstep(LADO + 6.0, LADO + 26.0, absf(x + 2.0))
	h += pow(maxf(0.0, absf(x) - 48.0) / 14.0, 2.0) * 5.0
	return h - 0.52 * smoothstep(0.0, 1.6, minf(z + 88.5, -77.5 - z)) * (1.0 - smoothstep(LADO + 1.0, LADO + 3.0, absf(x)))

func fundura(x: float, z: float) -> float:
	return maxf(0.0, NIVEL - altura(x, z)) if absf(x) < LADO + 3 and z < -77 and z > -89 else 0.0

func molhado(p: Vector3) -> bool:
	return p.y < NIVEL and fundura(p.x, p.z) > 0.05

func piso(p: Vector3) -> Array:
	return ["Água", 1.15] if molhado(p) else ["Terra", 1.0]

func _ready() -> void:
	_rng.seed = 5
	_r.seed = 3
	_r.frequency = 0.03
	_noite()
	_terreno()
	_montanhas([[330.0, 62.0, 8.0], [560.0, 125.0, 20.0], [900.0, 235.0, 45.0]], Color(0.075, 0.185, 0.195), Color(0.030, 0.068, 0.078))
	_mata()
	_acampamento()
	_jaula()
	_vala()
	_criar_davi(Vector2(0, 6), 0)
	davi.mov.vel = Vector2.ZERO
	(func() -> void:
		for q in Mochila.ORDEM:                      # o quadro ja explica
			davi.ferramentas._primeira[q] = true).call_deferred()
	Kit.fonte(self, "insetos_loop", -19).play()
	Kit.fonte(self, "vento_loop", -15).play()
	_animais()
	Ruido.ouvido.connect(_ouvir)
	Ruido.distracao.connect(_distrair)
	_yaw = davi.cam.yaw

func _terreno() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 121
	var nz := 141
	for j in nz:
		for i in nx:
			var x := i - 60.0
			var z := 26.0 - j
			st.set_color(Color((1.0 - smoothstep(1.2, 3.6, absf(x) + _r.get_noise_2d(x * 9, z * 9) * 2.0)), 0, 0))
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, altura(x, z), z))
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			for k in [a, a + nx, a + 1, a + 1, a + nx, a + nx + 1]:
				st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	st.set_material(_chao())
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	add_child(mi)
	mi.create_trimesh_collision()

## Floresta em volta, com uma clareira a esquerda para a manada.
func _mata() -> void:
	var arv := {"arvore1": [], "arvore2": []}
	for i in 900:
		var x := _rng.randf_range(-58, 58)
		var z := _rng.randf_range(-112, 24)
		var dentro := absf(x) < LADO + 2.5 and z < 14 or x > 0 and x < 16 and z < -40 and z > -74
		var clareira := Vector2((x + 24) / 21.0, (z + 8) / 24.0).length() < 1.0
		if dentro or clareira:
			continue
		arv["arvore1" if _rng.randf() < 0.5 else "arvore2"].append(_tr(x, z, _rng.randf_range(0.8, 1.35), 0.1, 0.05))
	for a in arv:
		_espalhar(a, arv[a])
	var sam := []
	var cap := []
	for i in 7000:
		var x := _rng.randf_range(-48, 40)
		var z := _rng.randf_range(-108, 18)
		if absf(x) < 3.2 or fundura(x, z) > 0.02 or JAULA.grow(0.5).has_point(Vector2(x, z)):
			continue
		if i % 6 == 0 and absf(x) > LADO + 1:
			sam.append(_tr(x, z, _rng.randf_range(0.7, 1.5), 0.04, 0.15))
		elif i % 6 and (absf(x) > 5.2 or _rng.randf() < 0.3):
			cap.append(_tr(x, z, _rng.randf_range(0.6, 1.2)))
	_espalhar("samambaia", sam, 60.0, false)
	_espalhar("capim", cap, 38.0, false)

## Grade de a ate b. So segura o jogador: pedras e o olhar passam entre as barras.
func _grade(a: Vector2, b: Vector2, alto := 1.0) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 1.9))
	var l := []
	var giro := -(b - a).angle()
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		l.append(Transform3D(Basis(Vector3.UP, giro).scaled(Vector3(a.distance_to(b) / n / 1.96, alto, 1)), Vector3(p.x, altura(p.x, p.y) - 0.05, p.y)))
	_espalhar("Grade", l)
	_barrar(Vector3((a.x + b.x) / 2, 2, (a.y + b.y) / 2), Vector3(a.distance_to(b), 6, 0.2), giro)

func _barrar(centro: Vector3, tam: Vector3, giro := 0.0) -> StaticBody3D:
	_parede(centro, tam, giro)
	var c: StaticBody3D = get_child(get_child_count() - 1)
	c.collision_layer = 8
	return c

## Cerca de lado a lado com um portao de correr no meio, que se abre quando o passo termina.
func _divisoria(z: float, abre: int, x := 0.0, ate := LADO) -> void:
	_grade(Vector2(-LADO, z), Vector2(x - 1.3, z))
	_grade(Vector2(x + 1.3, z), Vector2(ate, z))
	if abre < 0:
		return
	var p := _barrar(Vector3(x, 1.2, z), Vector3(2.6, 2.5, 0.2))
	for k in [-0.65, 0.65]:
		var g := Kit.modelo("Grade")
		g.position = Vector3(k, -1.2, 0)
		g.scale.x = 0.66
		p.add_child(g)
	var l := _luzinha(Vector3(x + 1.3, 2.55, z + 0.1), Color(1, 0.1, 0.05))
	_portoes[abre] = [p, l]

func _luzinha(p: Vector3, cor: Color, raio := 4.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = cor
	l.light_energy = 1.1
	l.omni_range = raio
	add_child(l)
	return l

func _placa(t: String, p: Vector3) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 96
	l.pixel_size = 0.0036
	l.outline_size = 0
	l.modulate = Color(1.0, 0.80, 0.42)
	l.position = p
	add_child(l)

func _abrir(n: int) -> void:
	if not _portoes.has(n):
		return
	var p: StaticBody3D = _portoes[n][0]
	_portoes[n][1].light_color = Color(0.2, 1, 0.4)
	_portoes.erase(n)
	p.collision_layer = 0
	var s := Kit.fonte3d(self, 40, 0)
	s.position = p.position
	s.stream = Kit.som("porta")
	s.finished.connect(s.queue_free)
	s.play()
	create_tween().tween_property(p, "position:x", p.position.x - 2.7, 1.4).set_trans(Tween.TRANS_SINE)

func _objeto(nome: String, p: Vector2, giro := 0.0, y := 0.0) -> Node3D:
	var m := Kit.modelo(nome)
	m.position = Vector3(p.x, altura(p.x, p.y) + y, p.y)
	m.rotation.y = giro
	add_child(m)
	return m

func _acampamento() -> void:
	_grade(Vector2(-LADO, 11), Vector2(LADO, 11))
	_grade(Vector2(LADO, 11), Vector2(LADO, JAULA.end.y))
	_grade(Vector2(LADO, JAULA.position.y), Vector2(LADO, -95))
	_grade(Vector2(-LADO, -12), Vector2(-LADO, -95))
	_grade(Vector2(-LADO, 11), Vector2(-LADO, -12), 0.42)            # baixa: a manada aparece por cima
	# fogueira, barraca e caixas
	var f := _luzinha(Vector3(2.6, 0.7, -3.2), Color(1, 0.5, 0.18), 13)
	f.light_energy = 3.2
	f.shadow_enabled = true
	f.set_meta("fogueira", true)
	_portoes["fogo"] = [f, null]
	for i in 5:
		var t := Kit.caixa(self, Vector3(2.6, 0.10 + 0.05 * (i % 2), -3.2), Vector3(0.11, 0.11, 0.95), "casca")
		t.rotation = Vector3(0.12, i * 1.26, 0)
	var brasa := CPUParticles3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.05
	bm.height = 0.1
	bm.radial_segments = 5
	bm.rings = 3
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(2.6, 0.95, 0.22)
	mm.vertex_color_use_as_albedo = true
	bm.material = mm
	brasa.mesh = bm
	brasa.amount = 60
	brasa.lifetime = 0.8
	brasa.preprocess = 1
	brasa.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	brasa.emission_sphere_radius = 0.26
	brasa.direction = Vector3.UP
	brasa.spread = 12
	brasa.gravity = Vector3(0, 1.2, 0)
	brasa.initial_velocity_min = 0.4
	brasa.initial_velocity_max = 1.3
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0))
	brasa.scale_amount_curve = curva
	brasa.position = Vector3(2.6, 0.22, -3.2)
	add_child(brasa)
	_barrar(Vector3(2.6, 0.5, -3.2), Vector3(1.0, 1.4, 1.0))
	for lado in [-1.0, 1.0]:                                          # lona da barraca
		var b := Kit.caixa(self, Vector3(4.4 + lado * 0.85, 0.95, 4.5), Vector3(0.05, 2.45, 3.6), "davi_mochila")
		b.rotation.z = lado * 0.72
	for q in [["Caixote", 5.6, -6.0, 0.3], ["Caixote", 4.7, -6.3, 0.9], ["Barril", -5.8, -9.8, 0.0], ["Barril", -5.1, -10.5, 1.0], ["Barril", 5.9, -23.0, 0.4], ["Caixote", -5.7, -22.4, 0.2], ["Barril", -5.9, -46.0, 0.0], ["Caixote", -6.0, -92.5, 0.5], ["Barril", 5.9, -92.0, 0.5]]:
		_objeto(q[0], Vector2(q[1], q[2]), q[3])
		_barrar(Vector3(q[1], 0.45, q[2]), Vector3(0.7, 0.9, 0.7), q[3])
	# conteiner: a unica passagem, e e escuro
	_divisoria(-12, MAPA)
	_divisoria(-20, CORDA)
	for lado in [-1.0, 1.0]:
		Kit.caixa(self, Vector3(lado * 1.38, 1.25, -16), Vector3(0.12, 2.6, 7.7), "metal", "Metal", 1.6)
	Kit.caixa(self, Vector3(0, 2.6, -16), Vector3(2.9, 0.12, 7.7), "metal")
	Kit.caixa(self, Vector3(0, 0.01, -16), Vector3(2.7, 0.06, 7.7), "metal", "Metal", 1.6)
	Kit.caixa(self, Vector3(0, 2.95, -12.12), Vector3(1.9, 0.5, 0.06), "escuro")
	_placa("ENTRADA", Vector3(0, 2.95, -12.08))
	_luzinha(Vector3(0, 3.35, -11.3), Color(1, 0.72, 0.38), 5)
	# barreira de pular e arame de passar por baixo
	Kit.caixa(self, Vector3(0, 0.26, -25), Vector3(LADO * 2, 0.56, 0.45), "concreto", "Concreto")
	_luzinha(Vector3(-3, 1.8, -24), Color(1, 0.72, 0.38), 6)
	_divisoria(-31, -1)
	Kit.caixa(self, Vector3(0, 2.0, -31), Vector3(2.6, 1.30, 0.5), "concreto")
	for lado in [-1.0, 1.0]:
		Kit.caixa(self, Vector3(lado * 1.42, 1.33, -31), Vector3(0.28, 2.75, 0.55), "concreto")
	for k in 3:
		var arame := Kit.caixa(self, Vector3(0, 1.30 - k * 0.012, -31.2 + k * 0.2), Vector3(2.6, 0.02, 0.02), "metal")
		arame.rotation.z = 0.02 * (k - 1)
	_luzinha(Vector3(2.4, 2.4, -29.6), Color(1, 0.72, 0.38), 6)
	_divisoria(-40, CURAR)
	_mesa(Vector2(3.2, -36))
	_mesa(Vector2(-4.6, -43.5))
	# depois da jaula
	_divisoria(-52, TOCAR, -2.0, JAULA.position.x)
	_divisoria(-72, -1, -2.0)
	_luzinha(Vector3(-2, 2.6, -72.4), Color(1, 0.72, 0.38), 6)
	# portao de saida
	_grade(Vector2(-LADO, -95), Vector2(-1.9, -95), 1.35)
	_grade(Vector2(1.9, -95), Vector2(LADO, -95), 1.35)
	for lado in [-1.0, 1.0]:
		Kit.caixa(self, Vector3(lado * 1.75, 1.8, -95), Vector3(0.3, 3.7, 0.3), "concreto")
		var folha := Kit.caixa(self, Vector3(lado * 0.8, 1.5, -95), Vector3(1.55, 3.0, 0.1), "metal")
		folha.set_meta("folha", lado)
		_latas.append(folha)
	_luzinha(Vector3(0, 3.4, -94.3), Color(1, 0.72, 0.38), 8)
	_portao = Ponto.criar(self, Vector3(0, 1, -94.6), "Segure para abrir o portão", 2.5)
	_portao.ativo = false
	_portao.alcance = 2.2
	_portao.girou.connect(func() -> void: davi._tocar(Kit.som("manivela"), -8, 0.6))
	_portao.usado.connect(func() -> void: _marca = true)

func _mesa(p: Vector2) -> void:
	Kit.caixa(self, Vector3(p.x, 0.26, p.y), Vector3(1.3, 0.52, 0.6), "metal")
	_luzinha(Vector3(p.x, 1.5, p.y), Color(1, 0.72, 0.38), 5)

func _jaula() -> void:
	var a := JAULA.position
	var b := JAULA.end
	for q in [[a, Vector2(b.x, a.y)], [Vector2(b.x, a.y), b], [b, Vector2(a.x, b.y)], [Vector2(a.x, b.y), a]]:
		_grade(q[0], q[1], 1.35)
	for q in [a, b, Vector2(a.x, b.y), Vector2(b.x, a.y)]:
		Kit.caixa(self, Vector3(q.x, 1.7, q.y), Vector3(0.22, 3.5, 0.22), "metal")
	_luzinha(Vector3(a.x + 0.3, 3.0, b.y), Color(1, 0.72, 0.38), 9)
	_luzinha(Vector3(a.x + 5, 3.4, a.y + 9), Color(0.75, 0.9, 1.0), 10)

## Vala alagada com latas penduradas, que denunciam quem mexe na agua.
func _vala() -> void:
	add_to_group("lago")
	_criar_agua()
	var mi := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(LADO * 2 + 4, 12)
	pl.material = _lago_mat
	mi.mesh = pl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, NIVEL, -83)
	add_child(mi)
	for i in 9:
		var l := Node3D.new()
		l.position = Vector3(-6 + i * 1.5, 1.95, -86)
		var c := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.06
		cil.bottom_radius = 0.06
		cil.height = 0.17
		cil.material = Kit.material("latao")
		c.mesh = cil
		c.position.y = -0.55
		l.add_child(c)
		var fio := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.01, 0.5, 0.01)
		bx.material = Kit.material("escuro")
		fio.mesh = bx
		fio.position.y = -0.25
		l.add_child(fio)
		l.set_meta("lata", true)
		add_child(l)
		_latas.append(l)
	Kit.caixa(self, Vector3(0, 1.97, -86), Vector3(LADO * 2, 0.03, 0.03), "escuro")
	_luzinha(Vector3(-4, 2.6, -76), Color(1, 0.72, 0.38), 7)
	_luzinha(Vector3(4, 2.6, -90), Color(1, 0.72, 0.38), 7)

func _animais() -> void:
	preso = _novo("deinonychus", Vector3(8, 0, -60), 1.3)
	preso.desviar = func(p: Vector3, _r_: float) -> Vector3: return _na_jaula(p)
	# uma adulta e tres filhotes na clareira ao lado
	for q in [[-27.0, -12.0, 1.0], [-15.5, -4.5, 0.30], [-18.0, -13.0, 0.36], [-14.0, 3.5, 0.26]]:
		var b := _novo("brachiosaurus", Vector3(q[0], 0, q[1]), q[2])
		b.forca = 0.25
		b.rotation.y = _rng.randf() * TAU
		manada.append(b)

func _na_jaula(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, JAULA.position.x + FOLGA, JAULA.end.x - FOLGA), p.y, clampf(p.z, JAULA.position.y + FOLGA, JAULA.end.y - FOLGA))

# ---------- os passos ----------

func _process(dt: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	_lago_mat.set_shader_parameter("agora", t)
	_portoes["fogo"][0].light_energy = 3.0 + 0.5 * sin(t * 9.0) * sin(t * 5.3) + 0.25 * sin(t * 23.0)
	_bate = maxf(0.0, _bate - dt * 0.6)
	for i in _latas.size():
		if _latas[i].has_meta("lata"):
			_latas[i].rotation.x = sin(t * 1.3 + i) * 0.04 + sin(t * 13.0 + i * 2.0) * 0.5 * _bate
	aparece = move_toward(aparece, 0.0 if _pausa > 0 and not _feito else 1.0, dt * 3.0)

func _physics_process(dt: float) -> void:
	var p := davi.global_position
	davi.agua = maxf(0.0, NIVEL - p.y) if fundura(p.x, p.z) > 0 else 0.0
	_pastar(dt)
	_reagir(dt)
	if _saiu or not davi.controle:
		return
	pular = pular + dt / 1.2 if Input.is_action_pressed("treino") else 0.0
	if pular >= 1:
		eventos["pulou"] = true
		_sair()
		return
	_pausa -= dt
	if _pausa > 0:
		return
	if _feito:
		_feito = false
		passo += 1
		quanto = 0.0
		_marca = false
		atencao = 0.0
		_pausa = 0.35
		_comecar()
		return
	quanto = clampf(_medir(dt), 0.0, 1.0)
	if quanto >= 1:
		_feito = true
		_pausa = 1.1
		davi.ferramentas._tocar("item", -8)
		_abrir(passo)
		guardar()
		if passo == PORTAO:
			_sair()

func _sair() -> void:
	_saiu = true
	for f in _latas:
		if f.has_meta("folha") and not eventos.has("pulou"):
			f.get_child(1).disabled = true
			create_tween().tween_property(f, "position:x", f.position.x * 2.8, 1.6).set_trans(Tween.TRANS_SINE)
	eventos["fim"] = true
	terminou.emit()

func _comecar() -> void:
	match passo:
		CURAR:
			davi.ferir(1, davi.global_position + Vector3.BACK)
			_por("curativo", Vector2(3.2, -36))
		PEDRA:
			for i in 3:
				_por("pedra", Vector2(-5.0 + i * 0.4, -43.5))
		FOGO:
			_por("sinalizador", Vector2(-4.8, -43.5))
			_por("sinalizador", Vector2(-4.4, -43.5))
		GRAVAR:
			_por("gravador", Vector2(-4.6, -43.5))
			_voz = 2.5
		PORTAO:
			_portao.ativo = true

func _por(tipo: String, p: Vector2) -> void:
	Pegavel.criar(self, tipo, Vector3(p.x, 0.56, p.y), Vector3(PI / 2, 0.8, 0) if tipo == "sinalizador" else Vector3(0, PI, 0))

## Nunca deixa faltar o que o passo pede: a pedra pode ter ficado dentro da jaula.
func _repor(tipo: String) -> void:
	if Mochila.tem(tipo):
		return
	for g: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if g.tipo == tipo and not g.pego and g.global_position.x < JAULA.position.x and g.global_position.z > -52 and g.global_position.z < -40:
			return
	if tipo == "sinalizador" and not get_tree().get_nodes_in_group("fogo").is_empty():
		return
	_por(tipo, Vector2(-4.6, -43.5))

func _medir(dt: float) -> float:
	var p := davi.global_position
	match passo:
		OLHAR:
			quanto += (absf(davi.cam.yaw - _yaw) + absf(davi.cam.pitch - _pitch)) / 3.0
			_yaw = davi.cam.yaw
			_pitch = davi.cam.pitch
			return quanto
		ANDAR: return 1.0 - (Vector2(p.x - 1.2, p.z + 2.4).length() - 1.6) / 7.0
		BINOCULO:
			var olha := davi.ferramentas.binoculo and davi.ferramentas.observado == "brachiosaurus"
			return quanto + (dt / 2.5 if olha else 0.0)
		CADERNO, MAPA, PORTAO: return 1.0 if _marca else (_portao.progresso * 0.99)
		LANTERNA: return 1.0 if davi._facho.visible and p.z < -12.4 else 0.0
		CORDA: return Mochila.bateria / 0.5
		PULAR: return 1.0 if p.z < -25.7 else 0.0
		AGACHAR: return 1.0 if p.z < -32.0 else 0.0
		CURAR: return 1.0 if davi.ferimentos == 0 else 0.0
		CORRER: return 1.0 if _marca else 0.0
		ENCARAR: return quanto + (dt / 2.2 if _encarado() else -dt * 0.3)
		PEDRA:
			_repor("pedra")
			return 1.0 if _marca else 0.0
		FOGO:
			_repor("sinalizador")
			return 1.0 if _marca else 0.0
		GRAVAR:
			_repor("gravador")
			_voz -= dt
			if _voz < 0 and not preso.ocupado:
				_voz = 7.0
				preso.agir("Alerta", "assobio", 6)
			return 1.0 if Mochila.fita == "assobio" else 0.0
		TOCAR:
			_repor("gravador")
			return 1.0 if _marca else 0.0
		FURTIVO:
			_vigiar(dt, p)
			return maxf(0.0, (-53.0 - p.z) / 18.5)
		AGUA:
			_sentir(dt, p)
			return maxf(0.0, (-77.0 - p.z) / 12.0)
	return 0.0

## O Jogo avisa quando o caderno abre e fecha.
func caderno(aberto: bool) -> void:
	if passo == CADERNO and not aberto:
		_marca = true

func mapa(aberto: bool) -> void:
	if passo == MAPA and not aberto:
		_marca = true

func _voltar_para(z: float, texto: String) -> void:
	atencao = 0.0
	davi.reviver(Vector3(-2, altura(-2, z) + 0.05, z), 0)
	legenda.emit(texto, 4)

func renascer() -> void:
	_devolver()
	_voltar_para(davi.global_position.z, "")

func _vigiar(dt: float, p: Vector3) -> void:
	if p.z > -53 or p.z < -70.5:
		atencao = 0.0
		return
	var a := 0.0
	if davi.lanterna():
		a += 0.8
	if not davi.mov.agachado:
		a += 0.45
	atencao = clampf(atencao + (a if a > 0 else -0.25) * dt, 0, 1)
	if atencao >= 1:
		_investir()
		_voltar_para(-50.5, "Ele notou você. Lá fora, isso seria um ataque.")

func _sentir(dt: float, p: Vector3) -> void:
	var g := Espino.agitacao(davi.mov.velocidade(), davi.mov.agachado, davi.mov.correndo_de_fato(), davi.agua)
	atencao = clampf(atencao + (g if g > 0 else -0.11) * dt, 0, 1)
	_bate = maxf(_bate, atencao * 0.5 if g > 0.1 else 0.0)
	if atencao >= 1:
		_bate = 1.0
		davi._tocar(Kit.som("pedra_bate"), -2, 1.8)
		_voltar_para(-75.5, "As latas bateram. No lago, alguma coisa teria sentido.")

# ---------- os animais ----------

func _pastar(dt: float) -> void:
	_pasto -= dt
	if _pasto > 0:
		return
	_pasto = _rng.randf_range(2, 5)
	var b: Vulto = manada.pick_random()
	if b.ocupado or b.destino != Vector3.INF:
		return
	if _rng.randf() < 0.65:
		b.agir("Baixar")
	elif b.scale.x < 0.9:
		b.ir(Vector3(_rng.randf_range(-22, -12), 0, _rng.randf_range(-14, 6)), 0.55)
		if _rng.randf() < 0.4:
			b.falar("canto_filhote", -6)

func _encarado() -> bool:
	if davi.mov.velocidade() > 0.4 or not davi.lanterna():
		return false
	var c := davi.cam.global_transform
	return preso.distancia(davi.global_position) < 16 and (-c.basis.z).dot((preso.global_position + Vector3.UP - c.origin).normalized()) > 0.90

func _virar(alvo: Vector3, dt: float) -> void:
	preso.rotation.y = rotate_toward(preso.rotation.y, atan2(-(alvo.x - preso.global_position.x), -(alvo.z - preso.global_position.z)), dt * preso.giro)

func _ir(p: Vector3, v: float) -> void:
	p = _na_jaula(p)
	if preso.distancia(p) > 0.7:
		preso.ir(p, v)

## Corre ate a grade e morde o ar.
func _investir() -> void:
	preso.ericar(1.0)
	preso.agir("Golpe", "rosnado", 4)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.4)
	_calma = 3.0

func _reagir(dt: float) -> void:
	_som_t -= dt
	_calma -= dt
	if preso.ocupado:
		return
	var p := davi.global_position
	for f: Node3D in get_tree().get_nodes_in_group("fogo"):
		if preso.distancia(f.global_position) < 13:
			var fora := (preso.global_position - f.global_position) * Vector3(1, 0, 1)
			preso.ericar(0.0)
			_ir(preso.global_position + fora.normalized() * 6 + Vector3(0, 0, -4), 5.5)
			return
	if _som_t > 0:
		_ir(_som, 5.0)
		if preso.destino == Vector3.INF:
			_virar(_som, dt)
		return
	if passo < CORRER or passo >= FURTIVO:                       # distraido, anda de um lado para o outro
		preso.ericar(0.0)
		if preso.destino == Vector3.INF and _calma < 0:
			_calma = _rng.randf_range(2, 5)
			_ir(Vector3(_rng.randf_range(6, 11), 0, _rng.randf_range(-67, -56)), 1.3)
		return
	if passo >= ENCARAR and _encarado():
		preso.ericar(0.0)
		if passo == ENCARAR:
			var fora := (preso.global_position - p) * Vector3(1, 0, 1)
			_ir(preso.global_position + fora.normalized() * 3, 1.6)
			return
	elif _calma < 0:
		preso.ericar(0.4)
	if preso.destino == Vector3.INF or passo != ENCARAR:
		_ir(p, 1.5)
	if preso.destino == Vector3.INF:
		_virar(p, dt)

func _ouvir(pos: Vector3, alcance: float) -> void:
	if molhado(pos):
		onda(pos, clampf(alcance / 9.0, 0.35, 1.2))
	if passo == CORRER and alcance > 10 and preso.distancia(pos) < alcance + 3 and _pausa <= 0 and not _marca:
		_marca = true
		_investir()

func _distrair(pos: Vector3, _alcance: float, som: String) -> void:
	if som == "fogo":
		if passo == FOGO and preso.distancia(pos) < 13:
			_marca = true
		return
	_som = pos
	_som_t = 4.0
	preso.ericar(0.0)
	if passo == PEDRA and som == "pedra" and Vector2(pos.x - davi.global_position.x, pos.z - davi.global_position.z).length() > 6:
		_marca = true
	if passo == TOCAR and som == "assobio":
		_marca = true
