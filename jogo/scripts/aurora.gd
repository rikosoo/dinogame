class_name Aurora
extends Mata
## Secundaria A Noite Mais Longa: um canto da mata onde a aurora acende e apaga. Aceso, o ceu mostra tudo ao Nanuqsaurus;
## apagado, ele para. As chapas de Ivo so gravam com o ceu aceso: e preciso abrir o obturador e sumir no capim.
## O bando de Leaellynasaura olha sempre para onde o cacador esta. No fim, sem luz nenhuma, sao os olhos delas que levam de volta.

const MISSAO := "aurora"
const ONDE := Vector2(-90, 30)                       # na Floresta dos Sussurros, a oeste da trilha
const INICIO := Vector2(0, 84)
const CUPULA := Vector2(9, 64)
const RAIO := 3.4                                    # da cupula, por dentro
const CHAPAS := [Vector2(-16, 32), Vector2(17, 8), Vector2(-3, -28)]
const ABRIGOS_C := [[Vector2(-19.4, 29.0), 2.7], [Vector2(21.0, 5.6), 2.7], [Vector2(-7.4, -25.6), 2.7]]     # o capim ao lado de cada uma
const LAGOA := Vector2(3, -46)
const EIXOS_L := Vector2(14, 9.5)
const BANDO := [Vector2(-9, 39), Vector2(11, 14), Vector2(-10, -33), Vector2(4, 58)]
const RONDA_N := [[4, 22], [22, 16], [12, -6], [2, -22], [-8, -36], [0, -4], [-12, 26]]
const OLHOS := [Vector2(-14, -26), Vector2(-25, -20), Vector2(-34, -8), Vector2(-38.5, 6), Vector2(-37, 21), Vector2(-30, 36), Vector2(-20, 49), Vector2(-8, 57), Vector2(3, 60)]
const FALSO := Vector2(4, -15)                       # no caminho de ida, o par de olhos que nao pisca
const ACESO := 17.0
const APAGADO := 12.0
const EXPOE := 8.0                                   # segundos de ceu aceso que uma chapa pede
const REGRA := "Com o céu aceso, ele enxerga longe.\nAnde no escuro. Na luz, abaixe-se no capim."
const REGRA_O := "Ele não pisca.\nSiga os olhos pequenos, sem luz e sem correr."

var rex: Cacador
var bando: Array[Vulto] = []
var caderno: Ponto
var maquinas: Array[Ponto] = []
var revelar: Ponto
var brilho := 0.6
var ciclo := 0.0                                     # segundos desde que o ceu acendeu
var aberta := -1                                     # a chapa com o obturador aberto
var luz_c := 0.0                                     # quanto ela ja recebeu
var feitas := 0                                      # um bit por chapa
var reveladas := 0
var par := 0                                         # ate que par de olhos ele ja chegou
var _pressa := 0.0
var _t_falso := 0.0
var _atras := false
var _porta: Node3D
var _sol: DirectionalLight3D
var _ceu_m: ShaderMaterial
var _agua_m: ShaderMaterial
var _olhos: Array[StandardMaterial3D] = []
var _pisca: Array[float] = []
var _reflexos: Array = []                            # por animal, os dois halos
var _lampada: OmniLight3D
var _papeis: Array[StandardMaterial3D] = []
var _hum: AudioStreamPlayer
var _espera: Array[float] = []
var _onde_bando := Vector2.ZERO
var _susto := 0.0
var _duble: Node3D

func aceso() -> bool:
	return brilho > 0.5

func quantas() -> int:
	return (feitas & 1) + (feitas >> 1 & 1) + (feitas >> 2 & 1)

func _alt(x: float, z: float) -> float:
	var h := super(x, z)
	var f := ((Vector2(x, z) - LAGOA) / EIXOS_L).length() + _r.get_noise_2d(x * 2.0, z * 2.0) * 0.12
	h = lerpf(minf(h, 0.35), h, smoothstep(1.25, 1.9, f))
	h = lerpf(-0.62, h, smoothstep(0.72, 1.12, f))
	return lerpf(0.25, h, smoothstep(4.6, 7.5, Vector2(x, z).distance_to(CUPULA)))

func piso(p: Vector3) -> Array:
	return ["Pedra", 0.8] if Vector2(p.x, p.z).distance_to(CUPULA) < RAIO + 0.3 else ["Terra", 1.0]

func _ready() -> void:
	numero = 40
	missao = MISSAO
	meia = 66.0
	z_sul = 110.0
	z_norte = -88.0
	livres = [[INICIO, 9.0], [CUPULA, 9.0], [CHAPAS[0], 12.0], [CHAPAS[1], 13.0], [Vector2(0, -36), 19.0], [Vector2(-36, 4), 7.0]]
	trilhas = [[INICIO, Vector2(1, 62), 5.0], [Vector2(1, 62), CHAPAS[0], 4.5], [CHAPAS[0], CHAPAS[1], 4.5], [CHAPAS[1], Vector2(0, -26), 4.5],
		[Vector2(-10, -28), Vector2(-34, -8), 4.0], [Vector2(-34, -8), Vector2(-38, 18), 4.0], [Vector2(-38, 18), Vector2(-20, 49), 4.0], [Vector2(-20, 49), Vector2(1, 62), 4.0]]
	moitas = ABRIGOS_C + [[Vector2(-1, 17), 2.4], [Vector2(10, -11), 2.4], [Vector2(8, 26), 2.4]]
	limpos = [[CUPULA, 5.2], [CHAPAS[0], 1.8], [CHAPAS[1], 1.8], [CHAPAS[2], 1.8]]
	encosta = 8.0
	match Missoes.passo.get(MISSAO, 1):              # quem saiu no meio volta para o trecho em que estava
		3: seguro = CHAPAS[2] + Vector2(0, 2)
		4, 5: seguro = CUPULA + Vector2(-1.2, 0.6)
		_: seguro = INICIO
	_ar(Color(0.020, 0.045, 0.045), 0.012, Color(0.42, 1.0, 0.66), 1.0, Vector3(0.25, 0.85, -0.45))
	_ceu()
	_montanhas([[300.0, 70.0, 0.0], [560.0, 150.0, 10.0]], Color(0.020, 0.050, 0.050), Color(0.010, 0.018, 0.022), 40)
	_solo(Color(0.72, 0.86, 0.66, 1.0), Color(0.62, 0.60, 0.50, 0.0), 1.8)
	_montar_pecas()
	_lagoa()
	_cupula()
	_as_maquinas()
	_placa_de_volta(INICIO + Vector2(-3.4, 4.6), 0.4, "Segure para voltar à floresta", "FLORESTA")
	_criar_davi(seguro, 0)
	_verde(Color(0.62, 0.80, 0.70), 640, 7000)
	for i in 9:
		var v := _novo("leaellynasaura", _em(BANDO[0]), [1.0, 0.92, 1.06, 0.55, 0.96, 1.02, 0.6, 0.9, 1.04][i])
		v.desviar = desviar
		v.rodear = _rodear
		v.corpo = 0.3
		v.giro = 5.0
		bando.append(v)
		_espera.append(_rng.randf_range(0.5, 4.0))
		_pisca.append(_rng.randf_range(1.0, 5.0))
		_olhos.append(_olho_proprio(v, "olho_lua"))
	rex = _predador("nanuqsaurus", RONDA_N, 3)
	rex.dados.regra = REGRA
	for x: Array in moitas:                          # o capim alto e abrigo: ele chega ate a beira e desiste
		rex.longe_de.append([x[0], x[1] + 1.6])
	rex.desviar = _por_fora
	_olhos.append(_olho_proprio(rex, "olho_gelo"))
	_duble = Kit.modelo("Davi")
	add_child(_duble)
	_duble.visible = false
	Kit.fonte(self, "vento_loop", -24).play()
	_hum = Kit.fonte(self, "aurora_loop", -16)
	_hum.play()
	_comecou()

# ---------- montagem ----------

## Ele da a volta nas moitas.
func _por_fora(p: Vector3, raio: float) -> Vector3:
	for x: Array in moitas:
		var d := Vector2(p.x, p.z) - (x[0] as Vector2)
		var falta: float = x[1] + 0.9 - d.length()
		if falta > 0:
			var n := d.normalized() if d.length() > 0.01 else Vector2.RIGHT
			d = n * minf(falta, 0.4) + n.orthogonal() * 0.02
			p += Vector3(d.x, 0, d.y)
	return desviar(p, raio)

func _ceu() -> void:
	_ceu_m = ShaderMaterial.new()
	_ceu_m.shader = load("res://scripts/ceu_aurora.gdshader")
	var c := Sky.new()
	c.sky_material = _ceu_m
	c.radiance_size = Sky.RADIANCE_SIZE_32
	c.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	_amb.sky = c
	_amb.background_mode = Environment.BG_SKY
	_amb.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.7
	_amb.adjustment_saturation = 1.05
	for n in get_children():
		if n is DirectionalLight3D:
			_sol = n

## Cada animal com o proprio par de olhos, para piscar sozinho.
func _olho_proprio(v: Vulto, nome: String) -> StandardMaterial3D:
	var m: StandardMaterial3D = Kit.material(nome).duplicate()
	m.set_meta("olho", true)
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.get_surface_override_material(i) == Kit.material(nome):
				mi.set_surface_override_material(i, m)
	_reflexos.append(_reflexo(v, nome))
	return m

## O brilho que se ve de longe: um halo em cada olho, preso na cabeca, que nao encolhe com a distancia.
func _reflexo(v: Vulto, nome: String) -> Array:
	var r := []
	for sk: Skeleton3D in v.find_children("*", "Skeleton3D", true, false):
		var osso := sk.find_bone("cabeca")
		var soma := [Vector3.ZERO, Vector3.ZERO]
		var n := [0, 0]
		for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var sm: Material = mi.get_surface_override_material(i)
				if sm == null or not sm.has_meta("olho"):
					continue
				for x: Vector3 in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					var k := int(x.x > 0)
					soma[k] += x
					n[k] += 1
		if osso < 0 or n[0] == 0 or n[1] == 0:
			continue
		var pega := BoneAttachment3D.new()
		sk.add_child(pega)
		pega.bone_idx = osso
		var volta_ := sk.get_bone_global_rest(osso).affine_inverse()
		var cor: Color = Color(0.42, 1.0, 0.66) if nome == "olho_lua" else Color(0.55, 0.85, 1.0)
		for k in 2:
			var g := GradientTexture2D.new()
			g.gradient = Gradient.new()
			g.gradient.offsets = PackedFloat32Array([0.0, 0.14, 0.26, 1.0])
			g.gradient.colors = PackedColorArray([Color.WHITE, cor, Color(cor, 0.10), Color(cor, 0.0)])
			g.fill = GradientTexture2D.FILL_RADIAL
			g.fill_from = Vector2(0.5, 0.5)
			g.fill_to = Vector2(1.0, 0.5)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			m.billboard_keep_scale = true
			m.disable_fog = true
			m.albedo_texture = g
			var q := QuadMesh.new()
			q.size = Vector2.ONE
			q.material = m
			var h := MeshInstance3D.new()
			h.mesh = q
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pega.add_child(h)
			var c: Vector3 = soma[k] / n[k]
			h.position = volta_ * (c + Vector3(signf(c.x) * 0.03, 0.01, -0.03))
			r.append(h)
	return r

## forca: 0 fechado, 1 aberto no escuro.
func _luzir(i: int, forca: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for h: MeshInstance3D in _reflexos[i]:
		h.visible = forca > 0.02
		var t: float = clampf(h.global_position.distance_to(cam.global_position) * (0.028 if i == 9 else 0.016), 0.06, 0.8)
		h.scale = Vector3.ONE * t / maxf(0.01, h.get_parent().global_basis.get_scale().x)
		h.transparency = 1.0 - forca

func _lagoa() -> void:
	_criar_agua()                                    # as ondas saem dai
	_agua_m = ShaderMaterial.new()
	_agua_m.shader = load("res://scripts/espelho_aurora.gdshader")
	_agua_m.set_shader_parameter("ondas", _lago_mat.get_shader_parameter("ondas"))
	var p := PlaneMesh.new()
	p.size = Vector2(EIXOS_L.x * 2.7, EIXOS_L.y * 2.7)
	p.material = _agua_m
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.position = Vector3(LAGOA.x, 0.0, LAGOA.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## O observatorio de Ivo: doze paineis em roda, uma cupula com fenda e a luz vermelha de revelar.
func _cupula() -> void:
	var g := l._grupo(CUPULA)
	var lata := l._cor(Color(0.21, 0.24, 0.24), 0.0, 0.5)
	var mad := Sala.velho("madeira")
	for k in 12:
		var a := k * TAU / 12.0
		if k == 6:                                   # a porta olha para a trilha, a oeste
			continue
		l._bloco(g, Vector3(cos(a) * RAIO, 1.0, sin(a) * RAIO), Vector3(0.12, 2.75, 1.90), lata, true, Vector3(0, -a, 0))
	for j in 4:                                      # a cupula, em gomos, com a fenda para o norte
		for k in 12:
			if k == 9 and j < 3:
				continue
			var a := k * TAU / 12.0
			var e0 := j * PI / 8.0
			var e := e0 + PI / 16.0
			var r := RAIO * cos(e)
			l._bloco(g, Vector3(cos(a) * r, 2.30 + sin(e) * 2.7, sin(a) * r), Vector3(0.08, [1.30, 1.42, 1.50, 1.62][j], 2.0 * r * tan(PI / 12.0) + 0.16), lata, false, Vector3(0, -a, e - 0.12 * j))
	l._roda(g, Vector3(0, 0.0, 0), RAIO + 0.15, 0.10, Sala.velho("concreto"))
	l._bloco(g, Vector3(0, 0.80, -1.80), Vector3(2.3, 0.08, 0.7), mad)
	for q: Vector3 in [Vector3(-1.05, 0.4, -1.8), Vector3(1.05, 0.4, -1.8)]:
		l._bloco(g, q, Vector3(0.08, 0.8, 0.08), mad, false)
	for k in 3:                                      # as bacias
		l._bloco(g, Vector3(-0.85 + k * 0.52, 0.87, -1.78), Vector3(0.42, 0.06, 0.34), Navio._lata([Color(0.5, 0.5, 0.46), Color(0.30, 0.20, 0.16), Color(0.2, 0.24, 0.3)][k]), false)
	l._bloco(g, Vector3(0.0, 2.14, -2.45), Vector3(4.2, 0.012, 0.012), l._cor(Color(0.3, 0.28, 0.22)), false)       # o varal das chapas
	for k in 3:
		var q := QuadMesh.new()
		q.size = Vector2(1.26, 0.84)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.01, 0.012, 0.012)
		m.roughness = 0.75
		m.emission_enabled = true
		m.emission = Color.BLACK
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		_papeis.append(m)
		l._malha(g, q, Vector3((k - 1) * 1.32, 1.66, -2.40), m)
		l._bloco(g, Vector3((k - 1) * 1.32, 2.11, -2.44), Vector3(0.05, 0.09, 0.03), mad, false)
	_lampada = l._luz(g, Vector3(0.2, 2.3, -0.4), Color(1.0, 0.12, 0.06), 1.5, 7.0)
	l._bola(g, Vector3(0.2, 2.42, -0.4), 0.07, l._cor(Color(1.0, 0.10, 0.05), 3.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	caderno = _papel(g, Vector3(0.88, 0.86, -1.72), "Ler o caderno de Ivo", "Caderno de Ivo", ["“Aqui o céu acende. Dezessete segundos de luz, doze de escuro. As antenas do planalto fazem isso com ele.”", "“As pequenas têm olhos para noites que duram meses. O grande também. Mas ele só caça com o céu aceso. Quando apaga, ele para e olha para cima.”", "“Faltam três chapas. Abra o obturador com o céu aceso e saia de perto. O capim serve. Se o bando olhar todo para um lado, é de lá que ele vem.”", "“Ontem contei nove pares de olhos no escuro. Hoje, dez. O décimo fica mais alto. E não pisca.”"], func() -> void:
		if Missoes.avancar(MISSAO, 1):
			abrigar(CUPULA + Vector2(-5.0, 0))
			ciclo = ACESO - 3.0
			rex.comecar(RONDA_N, _longe_dele())
			rex.acordar(davi.global_position)
			acertar()
			legenda.emit("Três máquinas esperam na mata. Ande quando o céu apagar.", 5.0))
	revelar = l._ponto(g, Vector3(-0.2, 0.95, -1.7), "Segure para revelar a chapa", 2.2, 2.4)
	revelar.usado.connect(_revelar)
	_porta = Node3D.new()
	g.add_child(_porta)
	l._bloco(_porta, Vector3(-RAIO, 1.1, 0), Vector3(0.10, 2.5, 1.86), Navio._lata(Color(0.26, 0.20, 0.15)))
	l._luz(g, Vector3(-RAIO - 0.7, 2.3, 1.5), Color(1.0, 0.66, 0.34), 1.5, 8.0)      # o lampiao da porta
	l._bola(g, Vector3(-RAIO + 0.02, 2.2, 1.25), 0.09, l._cor(Color(1.0, 0.62, 0.28), 4.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:
		l._bloco(g, Vector3(-RAIO - 0.8 - k * 1.2, 0.02, 0), Vector3(0.9, 0.08, 1.2), Sala.velho("concreto"), false)

func _as_maquinas() -> void:
	var preto := l._cor(Color(0.05, 0.05, 0.05), 0.0, 0.5)
	for k in 3:
		var olha: float = [2.7, -2.4, 0.0][k]
		var g := l._grupo(CHAPAS[k], olha)
		for a in 3:
			l._bloco(g, Vector3(sin(a * TAU / 3) * 0.24, 0.62, cos(a * TAU / 3) * 0.24), Vector3(0.045, 1.34, 0.045), Sala.velho("madeira"), false, Vector3(-cos(a * TAU / 3) * 0.36, 0, sin(a * TAU / 3) * 0.36))
		l._bloco(g, Vector3(0, 1.42, 0.06), Vector3(0.36, 0.34, 0.30), Sala.velho("madeira"), false)
		l._roda(g, Vector3(0, 1.42, -0.18), 0.10, 0.24, preto).rotation.x = PI / 2
		l._roda(g, Vector3(0, 1.42, -0.31), 0.085, 0.02, l._cor(Color(0.10, 0.45, 0.32), 0.7, 0.05)).rotation.x = PI / 2
		l._bola(g, Vector3(0.14, 1.64, 0.1), 0.035, l._cor(Color(1.0, 0.5, 0.12), 3.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l._luz(g, Vector3(0.14, 1.85, 0.2), Color(1.0, 0.62, 0.28), 0.55, 4.5)
		_obstaculo(CHAPAS[k].x, CHAPAS[k].y, 0.4)
		var n := l._ponto(g, Vector3(0, 1.25, 0.25), "Segure para abrir o obturador", 1.2, 2.4)
		n.usado.connect(_abrir.bind(k))
		maquinas.append(n)

# ---------- estado ----------

func repor() -> void:
	super()
	var p := passo()
	aberta = -1
	luz_c = 0.0
	_pressa = 0.0
	_susto = 0.0
	par = 0
	_atras = false
	_duble.visible = false
	davi.controle = true
	feitas = 7 if p > 2 else int(eventos.get("chapas", 0))
	if p == 5:
		reveladas = 3
	ciclo = ACESO + 1.0                              # comeca no escuro: da para andar
	brilho = 0.0 if p == 3 else 0.3
	rex.recolher()
	rex.dados.regra = REGRA_O if p == 3 else REGRA
	rex.comecar(RONDA_N, _longe_dele())
	match p:
		2: rex.acordar(davi.global_position)
		3: _por_falso()
		5:
			rex.visible = true
			rex.colocar(_em(Vector2(-16, 46)), _em(Vector2(-16, 0)))
	_onde_bando = BANDO[3] if p in [1, 5] else BANDO[mini(quantas(), 2)]
	for i in bando.size():
		var v := bando[i]
		v.ocupado = false
		v._acao += 1
		v.parar()
		v.visible = p != 4
		if p == 3:
			v.colocar(_em(OLHOS[mini(i, OLHOS.size() - 1)] + Vector2(1.3 if i % 2 else -1.3, 0.4)), _em(OLHOS[maxi(i - 1, 0)]))
		else:
			v.colocar(_em(_lugar(i)), _em(_onde_bando))
	acertar()
	_iluminar()

func _longe_dele() -> int:
	var m := 0
	for k in RONDA_N.size():
		if Vector2(RONDA_N[k][0], RONDA_N[k][1]).distance_to(seguro) > Vector2(RONDA_N[m][0], RONDA_N[m][1]).distance_to(seguro):
			m = k
	return m

func acertar() -> void:
	var p := passo()
	caderno.ativo = p == 1
	volta.ativo = p in [1, 2, 5]
	revelar.ativo = p == 4 and reveladas < 3
	_porta.process_mode = Node.PROCESS_MODE_INHERIT
	_porta.visible = p == 4
	for b: CollisionObject3D in _porta.find_children("*", "CollisionObject3D", true, false):
		b.collision_layer = 1 if p == 4 else 0
	for k in 3:
		maquinas[k].ativo = p == 2 and aberta < 0 and not feitas & (1 << k)
	for k in 3:
		_mostrar(k, 1.0 if k < reveladas else 0.0)

func _proxima() -> int:
	for k in 3:
		if not feitas & (1 << k):
			return k
	return 2

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	match passo():
		1: return CUPULA + Vector2(0.88, -1.7)
		2: return CHAPAS[_proxima()]
		4: return CUPULA + Vector2(-0.2, -1.7)
		5: return INICIO + Vector2(-3.4, 4.6)
	return Vector2.INF                               # no escuro nao ha seta: so os olhos

func levando() -> Array:
	var r := []
	if passo() == 2:
		r.append(tr("Chapas: %d de 3") % quantas())
		if aberta >= 0:
			r.append(tr("Exposição: %d%%") % int(luz_c / EXPOE * 100))
		r.append(tr("Céu aceso: ele enxerga longe") if aceso() else tr("Céu apagado: ande agora"))
	elif passo() == 3:
		r.append(tr("Siga os olhos que piscam"))
	return r

func folha() -> Dictionary:
	return {"area": Rect2(-52, -66, 100, 164), "mato": 100, "agua": [[LAGOA + Vector2(-8, 0), LAGOA + Vector2(8, 0)]], "vias": [[INICIO, Vector2(1, 62), CHAPAS[0], CHAPAS[1], Vector2(0, -26)]], "marcas": [["Observatório de Ivo", CUPULA], ["1", CHAPAS[0]], ["2", CHAPAS[1]], ["3", CHAPAS[2]]], "saidas": [["Floresta dos Sussurros", INICIO]]}

# ---------- o ceu ----------

func _iluminar() -> void:
	var b := brilho
	_ceu_m.set_shader_parameter("forca", b)
	_agua_m.set_shader_parameter("forca", b)
	_sol.light_energy = lerpf(0.05, 0.95, b)
	_sol.light_color = Color(0.30, 0.55, 0.80).lerp(Color(0.56, 1.0, 0.80), b)
	_amb.ambient_light_color = Color(0.16, 0.24, 0.34).lerp(Color(0.34, 0.60, 0.58), b)
	_amb.ambient_light_energy = lerpf(0.42, 1.25, b) * (3.4 if passo() == 3 else 1.0)
	_amb.fog_light_color = Color(0.008, 0.014, 0.020).lerp(Color(0.022, 0.085, 0.060), b)
	_amb.volumetric_fog_emission = Color(0.0, 0.012, 0.007) * b
	_hum.volume_db = lerpf(-34, -11, b)
	rex.dados.visao = lerpf(6.0, 32.0, b)

func _girar_o_ceu(dt: float) -> void:
	var quer := 1.0
	match passo():
		1: quer = 0.75 + 0.2 * sin(_t * 0.4)
		2:
			var antes := ciclo
			ciclo = fmod(ciclo + dt, ACESO + APAGADO)
			quer = 1.0 if ciclo < ACESO else 0.0
			if antes < ACESO and ciclo >= ACESO:
				_dizer("apagou", "O céu apagou. Agora ele não enxerga longe: ande.", 4.0)
			elif antes > ciclo:
				_dizer("acendeu", "O céu acendeu. Abaixe-se no capim e espere.", 4.0)
		3: quer = 0.0
	brilho = move_toward(brilho, quer, dt / 2.2)
	_iluminar()

func _piscar(dt: float) -> void:
	for i in bando.size():
		_pisca[i] -= dt
		if _pisca[i] < -0.16:
			_pisca[i] = _rng.randf_range(1.6, 4.5)
		var e := 0.0 if _pisca[i] < 0 else lerpf(7.0, 1.2, brilho)
		if passo() == 3 and (i < par - 1 or i > par + 1):      # so os mais proximos se deixam ver
			e = minf(e, 0.25)
		_olhos[i].emission_energy_multiplier = e
		_luzir(i, clampf(e / 7.0, 0.0, 1.0) * (1.0 - brilho * 0.85))
		_olhos[i].albedo_color = Color(0.42, 1.0, 0.72) * (0.05 if _pisca[i] < 0 else 1.0)
	_luzir(9, 1.0 - brilho * 0.8)
	_olhos[-1].emission_energy_multiplier = lerpf(8.0, 1.4, brilho)

# ---------- o bando ----------

func _lugar(i: int) -> Vector2:
	return _onde_bando + Vector2.from_angle(i * 2.4) * (1.1 + 0.62 * i)

func _mudar_bando(para: Vector2, correndo: bool) -> void:
	_onde_bando = para
	for i in bando.size():
		var v := bando[i]
		v.ocupado = false
		v._acao += 1
		v.ir(_em(_lugar(i)), (3.4 if correndo else 1.7) * _rng.randf_range(0.92, 1.1))

func _pastar(dt: float) -> void:
	var centro := _em(_onde_bando)
	var perigo := passo() == 2 and rex.ativo and rex.distancia(centro) < 27.0
	_susto = maxf(0.0, _susto - dt)
	if perigo and _susto <= 0:
		_susto = 9.0
		bando[_rng.randi() % bando.size()].falar("leael_pio", 6)
		for v in bando:
			v.ocupado = false
			v._acao += 1
			v.parar()
			v.agir("Alerta")
		_dizer("olham", "Todas olham para o mesmo lado. É de lá que ele vem.", 4.5)
	if passo() == 2 and rex.ativo and rex.distancia(centro) < 8.0:
		var melhor: Vector2 = BANDO[0]
		for q: Vector2 in BANDO:
			if rex.distancia(_em(q)) > rex.distancia(_em(melhor)):
				melhor = q
		_mudar_bando(melhor, true)
		return
	for i in bando.size():
		var v := bando[i]
		_espera[i] -= dt
		if perigo and v.destino == Vector3.INF:
			var g := rex.global_position - v.global_position
			v.rotation.y = rotate_toward(v.rotation.y, atan2(-g.x, -g.z), dt * 5.0)
			continue
		if v.distancia(davi.global_position) < 1.8 and v.destino == Vector3.INF:
			var fora := ((v.global_position - davi.global_position) * Vector3(1, 0, 1)).normalized()
			v.ocupado = false
			v._acao += 1
			v.ir(desviar(v.global_position + fora * 3.0, 0.4), 1.6)
			_espera[i] = 2.0
		if v.ocupado or v.destino != Vector3.INF or _espera[i] > 0:
			continue
		_espera[i] = _rng.randf_range(2.0, 6.0)
		if _rng.randf() < 0.6:
			v.agir("Baixar", "mastiga", -16)
		else:
			v.ir(_em(_lugar(i) + Vector2.from_angle(_rng.randf() * TAU) * 1.6), 0.7)

# ---------- as chapas ----------

func _abrir(k: int) -> void:
	maquinas[k].progresso = 0.0
	if passo() != 2 or aberta >= 0 or feitas & (1 << k):
		return
	aberta = k
	luz_c = 0.0
	davi._tocar(Kit.som("chapa_abre"), 2, 1.0)
	rex.perto_de = _em(CHAPAS[k] + (Vector2(0, -8) - CHAPAS[k]).normalized() * 6.0)      # ele vem ver que estalo foi esse
	acertar()
	legenda.emit("Obturador aberto. Agora suma: abaixe-se no capim ao lado.", 4.5)

func _expor(dt: float, p: Vector3) -> void:
	if aberta < 0:
		return
	if Vector2(p.x, p.z).distance_to(CHAPAS[aberta]) > 11.0:
		davi._tocar(Kit.som("chapa_abre"), -4, 0.9)
		aberta = -1
		acertar()
		legenda.emit("Você se afastou demais, e o obturador fechou. Abra de novo.", 4.0)
		return
	if aceso():
		luz_c += dt * brilho
	if luz_c < EXPOE:
		return
	var k := aberta
	aberta = -1
	feitas |= 1 << k
	eventos["chapas"] = feitas
	davi._tocar(Kit.som("chapa_abre"), 2, 1.1)
	seguro = ABRIGOS_C[k][0]
	guardar()
	if feitas == 7:
		_apagar_tudo()
		return
	acertar()
	_mudar_bando(BANDO[_proxima()], false)
	legenda.emit("Chapa gravada. O bando já está indo para a próxima.", 4.5)

## A terceira chapa: o ceu apaga de vez.
func _apagar_tudo() -> void:
	Missoes.avancar(MISSAO, 2)
	seguro = CHAPAS[2] + Vector2(0, 2)
	guardar()
	davi._tocar(Kit.som("ceu_apaga"), 4, 1.0)
	rex.recolher()
	rex.dados.regra = REGRA_O
	par = 0
	for i in bando.size():
		var v := bando[i]
		v.ocupado = false
		v._acao += 1
		v.ir(_em(OLHOS[mini(i, OLHOS.size() - 1)] + Vector2(1.3 if i % 2 else -1.3, 0.4)), 4.2)
	acertar()
	legenda.emit("O céu apagou de vez. Não acenda nada. Siga os olhos que piscam.", 6.0)
	_t_falso = 3.0

func _por_falso() -> void:
	_t_falso = 0.0
	rex.recolher()
	rex.colocar(_em(FALSO), _em(CHAPAS[2]))
	rex.visible = true

# ---------- a volta no escuro ----------

func _seguir_olhos(dt: float, p: Vector3) -> void:
	var q := Vector2(p.x, p.z)
	while par < OLHOS.size() and q.distance_to(OLHOS[par]) < 5.0:
		par += 1
		if par <= bando.size():                       # a que ficou para tras passa a frente
			var v := bando[par - 1]
			v.falar("leael_pio", 0)
			v.ocupado = false
			v._acao += 1
			v.ir(_em(OLHOS[mini(par + 1, OLHOS.size() - 1)]), 3.6)
		if par == 4 and not _atras and not rex.ativo:
			_atras = true
			rex.visible = true
			rex.colocar(_em(OLHOS[0]), p)
			_dizer("passos", "Passos atrás de você. Quando você para, eles param.", 5.0)
	if _t_falso > 0:
		_t_falso -= dt
		if _t_falso <= 0:
			_por_falso()
	for v in bando:                                  # paradas, viram-se para quem vem
		if v.destino == Vector3.INF:
			var g := p - v.global_position
			v.rotation.y = rotate_toward(v.rotation.y, atan2(-g.x, -g.z), dt * 5.0)
	if rex.ativo or not rex.visible:                 # enquanto nao aparece, nao conta
		return
	if rex.destino == Vector3.INF:
		var o := p - rex.global_position
		rex.rotation.y = rotate_toward(rex.rotation.y, atan2(-o.x, -o.z), dt * 1.2)
	# de costas para ele, e melhor nao correr nem acender nada
	_pressa = _pressa + dt if davi.mov.correndo_de_fato() or davi.lanterna() else maxf(0.0, _pressa - dt)
	var d := rex.distancia(p)
	if _pressa > 1.3 and d < 40.0 or not _atras and d < 7.0:
		_soltar()
		return
	if _pressa > 0.5:
		_dizer("sem_luz", "Sem luz e sem correr. Ele está ouvindo.", 3.0)
	if _atras:                                       # acompanha pela mesma trilha, sempre a mesma distancia
		var anda := Vector2(davi.velocity.x, davi.velocity.z).length() > 0.4
		if anda and d > 13.0:
			var a := maxi(0, par - 2)
			var onde := p if d < 18.0 else _em(OLHOS[mini(a, OLHOS.size() - 1)])
			rex.ir(onde, 2.3 if d > 17.0 else 1.6)
		else:
			rex.parar()
	if q.distance_to(CUPULA) < RAIO - 0.7:
		_entrou()

func _soltar() -> void:
	var onde := rex.global_position
	rex.ativar(onde, davi.global_position)
	rex.dados.visao = 40.0
	rex.atencao = 1.0
	rex.ultimo = davi.global_position
	rex._alertar()

func _entrou() -> void:
	Missoes.avancar(MISSAO, 3)
	rex.recolher()
	seguro = CUPULA + Vector2(-1.2, 0.6)
	guardar()
	for v in bando:
		v.visible = false
	davi._tocar(Kit.som("porta_aco"), 0, 1.0)
	reveladas = 0
	acertar()
	legenda.emit("A porta fecha. Do lado de fora, alguma coisa respira e vai embora.", 5.0)
	_fotografar()

# ---------- a revelacao ----------

## As tres chapas saem do proprio jogo: uma camera em cada maquina. Na terceira, ele aparece atras do jogador.
func _fotografar() -> void:
	var esta := _cena
	await _esperar(2.6)                              # la fora o ceu volta
	if esta != _cena or not is_inside_tree() or passo() != 4:
		return
	var olha := [[CHAPAS[0], Vector2(-6, 10), 0.34], [CHAPAS[1], BANDO[1], -0.05], [CHAPAS[2], CHAPAS[2] + Vector2(1.2, -7.0), 0.10]]
	var meu: Vector2 = CHAPAS[2] + Vector2(0.4, -4.4)
	_duble.visible = true
	_duble.position = _em(meu)
	_duble.rotation.y = PI
	var a: AnimationPlayer = _duble.find_children("*", "AnimationPlayer", true, false)[0]
	a.play("Parado")
	rex.colocar(_em(CHAPAS[2] + Vector2(1.6, -8.6)), _em(meu))
	rex.visible = true
	rex.anim.play("Parado")
	for i in bando.size():
		bando[i].visible = true
		bando[i].colocar(_em(BANDO[1] + Vector2((i % 5) * 1.3 - 2.6, (i / 5) * 1.6)), _em(CHAPAS[1]))
	for k in 3:
		var sv := SubViewport.new()
		sv.size = Vector2i(768, 512)
		sv.world_3d = get_world_3d()
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(sv)
		var c := Camera3D.new()
		c.fov = 62
		sv.add_child(c)
		var de := _em(olha[k][0], 1.5)
		var ate := _em(olha[k][1], 1.5)
		c.look_at_from_position(de + (ate - de).normalized() * 0.7, ate + Vector3.UP * (ate - de).length() * tan(olha[k][2]))
		c.current = true
		_papeis[k].albedo_texture = sv.get_texture()
		_papeis[k].emission_texture = sv.get_texture()
		_papeis[k].set_meta("sv", sv)
	for i in 6:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	for m in _papeis:
		(m.get_meta("sv") as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
	_duble.visible = false
	if esta == _cena:
		rex.recolher()
		for v in bando:
			v.visible = false

func _mostrar(k: int, quanto: float) -> void:
	_papeis[k].albedo_color = Color(0.01, 0.012, 0.012).lerp(Color(0.35, 0.36, 0.33), quanto)
	_papeis[k].emission = Color(0.85, 0.95, 0.85) * 1.0 * quanto
	_papeis[k].emission_energy_multiplier = 1.0

func _revelar() -> void:
	revelar.progresso = 0.0
	if passo() != 4 or reveladas > 2 or not _papeis[2].has_meta("sv"):
		return
	var k := reveladas
	reveladas += 1
	revelar.ativo = false
	var esta := _cena
	davi._tocar(Kit.som("pagina"), -6, 0.8)
	legenda.emit(["Primeira chapa: o céu. Só o céu.", "Segunda chapa: nove pares de olhos. Todos olhando para você.", "Terceira chapa: você, de costas para a mata, olhando a máquina."][k], 4.5)
	var tw := create_tween()
	tw.tween_method(func(q: float) -> void: _mostrar(k, q), 0.0, 1.0, 3.0)
	await _esperar(4.6 if k == 2 else 3.2)
	if esta != _cena or not is_inside_tree():
		return
	if k < 2:
		revelar.ativo = true
		return
	davi.cam.tremor = maxf(davi.cam.tremor, 0.3)
	_coracao.play()
	legenda.emit("E ele, de pé, a quatro passos de você. A exposição durou oito segundos. Ele não se mexeu.", 7.0)
	await _esperar(6.0)
	if esta != _cena or not is_inside_tree():
		return
	Missoes.avancar(MISSAO, 4)
	_amanhece()

## A porta abre: o ceu inteiro aceso, e o bando passando na frente.
func _amanhece() -> void:
	seguro = CUPULA + Vector2(-1.2, 0.6)
	guardar()
	davi._tocar(Kit.som("porta_aco"), -4, 1.2)
	rex.visible = true
	rex.colocar(_em(Vector2(-16, 46)), _em(Vector2(-16, 0)))
	_onde_bando = Vector2(-6, 74)
	for i in bando.size():
		bando[i].visible = true
		bando[i].colocar(_em(Vector2(1 - (i % 3) * 1.2, 52 - i * 1.1)), _em(Vector2(0, 80)))
		bando[i].ir(_em(_lugar(i)), 1.5)
	acertar()
	legenda.emit("A porta abre sozinha. O céu está aceso, e ele olha para cima. Vá.", 6.0)

func _sair() -> void:
	if passo() == 5 and not eventos.has("fim"):
		Missoes.avancar(MISSAO, 5)
	super()

func _process(_dt: float) -> void:
	_lago_mat.set_shader_parameter("agora", Time.get_ticks_msec() / 1000.0)

func _physics_process(dt: float) -> void:
	_t += dt
	_girar_o_ceu(dt)
	_piscar(dt)
	if davi.morto or not davi.controle:
		return
	var p := davi.global_position
	match passo():
		1, 5: _pastar(dt)
		2:
			_pastar(dt)
			_expor(dt, p)
			if brilho < 0.3 and rex.ativo and rex.estado == Predador.ROTINA:      # sem ceu, ele para e olha para cima
				rex.parar()
				rex._parada = 0.6
		3: _seguir_olhos(dt, p)
	_pulsar(dt)

# ---------- na floresta ----------

static func chamar(c: Node3D) -> void:
	Missoes.achar(MISSAO)
	c.legenda.emit("[rádio] — Alguém mais está vendo? O céu a oeste da trilha acendeu. Verde. Meu nome é Ivo, e eu não posso acender a luz.", 7.0)

static func limpo(q: Vector2) -> bool:
	return q.distance_to(ONDE) < 3.4

static func montar(c: Node3D, l_: Lugares) -> void:
	if Missoes.feita(MISSAO):
		return
	var g := l_._grupo(ONDE, 0.5)
	for a in 3:
		l_._bloco(g, Vector3(sin(a * TAU / 3) * 0.24, 0.62, cos(a * TAU / 3) * 0.24), Vector3(0.045, 1.34, 0.045), Sala.velho("madeira"), false, Vector3(-cos(a * TAU / 3) * 0.36, 0, sin(a * TAU / 3) * 0.36))
	l_._bloco(g, Vector3(0, 1.42, 0.06), Vector3(0.36, 0.34, 0.30), Sala.velho("madeira"), false)
	l_._roda(g, Vector3(0, 1.42, -0.18), 0.10, 0.24, l_._cor(Color(0.05, 0.05, 0.05), 0.0, 0.5)).rotation.x = PI / 2
	l_._luz(g, Vector3(0, 3.4, -1.5), Color(0.20, 1.0, 0.55), 2.2, 11.0)
	var facho := CylinderMesh.new()                  # um fio de luz verde que desce do ceu
	facho.top_radius = 2.6
	facho.bottom_radius = 0.5
	facho.height = 34.0
	facho.cap_top = false
	facho.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.02, 0.16, 0.08, 0.55)
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 2.0
	facho.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = facho
	mi.position = Vector3(0, 17.4, -1.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	var e := l_._ponto(g, Vector3(0, 1.2, 0.25), "Segure para ir atrás da luz verde", 1.0, 2.6)
	e.usado.connect(func() -> void:
		e.progresso = 0.0
		if c.em_perigo():
			return
		Missoes.achar(MISSAO)
		c.eventos["ir"] = [40, [ONDE.x + 1.4, ONDE.y + 2.0, 0.6], "O céu daqui voltou a ser só escuro."]
		c.viajar.emit())
