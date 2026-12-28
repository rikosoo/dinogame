class_name Cheia
extends Bairro
## Missao A Agua Sobe: a drenagem da represa, numa tempestade, entre a Porta de Dentro e a montanha.
## Duas valvulas mandam na cisterna. Vazia, os Deinonychus andam no fundo e o Espinossauro so alcanca a beira do poco.
## Cheia, os ligeiros fogem e o Espinossauro nada por tudo; a passagem e pelas passarelas e pelos flutuadores.
## No fim a represa abre, e a agua corre atras do jogador pela galeria do norte.

enum {RONDA, OUVIR, CACA, FOGE}

const MISSAO := "cheia"
const ENTRADA := 1.2                             # altura do canal, la fora
const CIMA := 3.1                                # passarelas, casa de bombas e sala dos medidores
const SAIDA := 3.4
const TETO_G := 4.4
const TETO_C := 6.6
const CISTERNA := Rect2(-15, -46, 30, 28)
const POCO := Rect2(-7, -38, 14, 12)
const BOMBAS := Rect2(-22, -42, 7, 15)
const MEDIDORES := Rect2(15, -45, 7, 8)
const VAZIA := -0.35
const CHEIO := 2.5
const VALVULAS := [Vector2(-8.5, -1.0), Vector2(-18.5, -27.5), Vector2(21.4, -39.0)]
const GRADE_Z := -8.0
const MEIO_Z := -62.0
const BOTE := 3.4                                # ate onde ele alcanca, da beira do poco
const RONDAS := [Vector2(-10.8, -21.0), Vector2(-12.6, -27.0), Vector2(-12.8, -35.0), Vector2(-11.4, -41.6), Vector2(0.0, -20.4), Vector2(9.0, -21.0), Vector2(11.0, -27.0), Vector2(11.0, -37.0), Vector2(7.6, -42.0), Vector2(-2.0, -42.2)]
const CANO := Vector2(13.6, -19.6)               # por onde os ligeiros entram e saem
const REGRA_L := "Com a água baixa, eles caçam no fundo.\nAndar agachado não chama. A beira do poço também é perigosa para eles."
const REGRA_E := "Ele sente os flutuadores mexerem.\nAtravesse agachado, e pare se a vela virar para você."
const REGRA_P := "O poço é dele. Fique longe da beira\nenquanto a cisterna estiver vazia."
const REGRA_A := "A água funda leva você.\nBaixe o nível ou ande por cima."
const REGRA_F := "Feche a comporta do meio para ganhar tempo.\nNão gaste o fôlego antes dela."

## O Espinossauro da cisterna: para ele, andar no flutuador e o mesmo que mexer na agua.
class Senhor extends Nadador:
	var no_flutuador := Callable()

	func na_agua() -> float:
		return 0.35 if no_flutuador.is_valid() and no_flutuador.call() else super()

var valvulas: Array[Ponto] = []
var aviso: Ponto
var fita: Ponto
var manivela: Ponto                              # da comporta do norte
var trava: Ponto                                 # da comporta do meio
var dono: Senhor
var bichos: Array[Vulto] = []
var nivel_g := 1.34                              # a agua da galeria do sul
var nivel_c := VAZIA                             # e a da cisterna
var fuga := -1.0                                 # segundos desde que a represa abriu
var frente := -14.0                              # onde a onda esta, em metros do caminho
var fechada := -1.0                              # ha quanto tempo a onda bate na comporta do meio
var _alvo_g := 1.34
var _alvo_c := VAZIA
var _comportas := {}
var _flutua: Array[AnimatableBody3D] = []
var _planos := {}
var _onda: Node3D
var _espuma: GPUParticles3D
var _jorros: Array[GPUParticles3D] = []
var _chuva: GPUParticles3D
var _raio: DirectionalLight3D
var _queda: ShaderMaterial
var _volta_raio := 4.0
var _clarao := 0.0
var _trovao := -1.0
var _grade_a := AStarGrid2D.new()
var _pronto := false
var _poco_t := 0.0                               # ha quanto tempo ele vigia alguem na beira
var _poco_folga := 0.0
var _poco_quem: Node3D
var _poco_bote := -1.0
var _poco_de := Vector3.ZERO
var _na_boca: Vulto
var _saiu := false
var _bateu := 0
var _radio: AudioStreamPlayer
var _coracao: AudioStreamPlayer
var _som_agua: AudioStreamPlayer
var _som_onda: AudioStreamPlayer
var _bate := 0.0

func passo() -> int:
	return Missoes.passo[MISSAO]

# ---------- o chao e a agua ----------

func altura(x: float, z: float) -> float:
	var q := Vector2(x, z)
	if z > 14.0 or z < -100.0:
		return super(x, z)
	if BOMBAS.has_point(q):
		if z > -31.0:
			return CIMA
		return CIMA * clampf((z + 39.0) / 8.0, 0.0, 1.0) if x < -19.0 else 0.0
	if MEDIDORES.has_point(q):
		return CIMA
	if POCO.has_point(q):
		return -3.5
	if z > 2.0 and absf(x) < 3.2:
		return ENTRADA * clampf((z - 2.0) / 6.0, 0.0, 1.0)
	if z < -92.0:
		return SAIDA * clampf((-92.0 - z) / 8.0, 0.0, 1.0)
	return 0.0

func _alt(x: float, z: float) -> float:
	if z >= 14.0:
		return ENTRADA + (smoothstep(8.0, 20.0, absf(x)) * 7.0 if absf(x) > 8.0 else 0.0)
	if z <= -100.0:
		return SAIDA + smoothstep(7.0, 26.0, absf(x + 15.0)) * 5.0 + 0.14 * sin(x * 0.6) * sin(z * 0.45) * smoothstep(-104.0, -110.0, z)
	return -6.0

## A superficie da agua em um ponto do chao.
func nivel(x: float, z: float) -> float:
	if z > -17.0:
		return nivel_g
	if z > -46.0:
		return -9.0 if MEDIDORES.has_point(Vector2(x, z)) else nivel_c
	return 1.7 if fuga >= 0 and _caminho(Vector2(x, z)) < frente else -9.0

func fundura(x: float, z: float) -> float:
	return maxf(0.0, nivel(x, z) - altura(x, z))

func _fundura_dele(x: float, z: float) -> float:
	return fundura(x, z) if CISTERNA.grow(-1.4).has_point(Vector2(x, z)) else 0.0

## Quantos metros da galeria do norte ja ficaram para tras.
func _caminho(p: Vector2) -> float:
	if p.y > -72.0 and p.x > 7.0:
		return -46.0 - p.y
	if p.x > -12.0:
		return 26.0 + (13.5 - p.x)
	return maxf(51.5, -20.5 - p.y)

func piso(p: Vector3) -> Array:
	if p.z < -100.0 or p.z > 14.0:
		return ["Lama", 0.8]
	if CISTERNA.has_point(Vector2(p.x, p.z)) and p.y > 2.0:
		return ["Metal", 1.15]
	return ["Concreto", 1.0]

# ---------- montagem ----------

func _ready() -> void:
	numero = 35
	missao = MISSAO
	meia = 60.0
	z_sul = 50.0
	z_norte = -200.0
	seguro = Vector2(0, 31)
	_rng.seed = 350
	add_to_group("lago")
	_ambiente()
	_malha_do_chao(_chao(), func(_x: float, _z: float) -> Color: return Color.WHITE)
	_montar_pecas()
	_encher()
	_la_fora()
	_galeria()
	_cisterna()
	_casa_de_bombas()
	_medidores()
	_norte()
	_criar_davi(seguro, 0.0)
	_corpos()
	_criar_bichos()
	_radio = Kit.fonte(self, "che_1", -3)
	_coracao = Kit.fonte(self, "coracao", -20)
	_som_agua = Kit.fonte(self, "che_agua_loop", -40)
	_som_agua.play()
	_som_onda = Kit.fonte(self, "che_onda_loop", -60)
	Kit.fonte(self, "gotas_loop", -20).play()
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

func _ambiente() -> void:
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color(0.030, 0.042, 0.052)
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.32, 0.44, 0.46)
	_amb.ambient_light_energy = 1.15
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.fog_enabled = true
	_amb.fog_light_color = Color(0.030, 0.044, 0.052)
	_amb.fog_density = 0.013
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.6
	_amb.ssao_radius = 1.4
	_amb.ssao_intensity = 3.0
	_amb.adjustment_enabled = true
	_amb.adjustment_contrast = 1.07
	_amb.volumetric_fog_density = 0.010
	_amb.volumetric_fog_albedo = Color(0.55, 0.70, 0.74)
	var w := WorldEnvironment.new()
	w.environment = _amb
	add_child(w)
	var ceu := DirectionalLight3D.new()
	ceu.light_color = Color(0.52, 0.68, 0.84)
	ceu.light_energy = 0.40
	ceu.shadow_enabled = true
	ceu.directional_shadow_max_distance = 80
	ceu.look_at_from_position(Vector3(-18, 40, 14), Vector3.ZERO)
	add_child(ceu)
	_raio = DirectionalLight3D.new()
	_raio.light_color = Color(0.80, 0.88, 1.0)
	_raio.light_energy = 0.0
	_raio.shadow_enabled = true
	_raio.directional_shadow_max_distance = 90
	_raio.look_at_from_position(Vector3(20, 34, 26), Vector3.ZERO)
	add_child(_raio)

static var _paredes_m: ShaderMaterial

## Concreto de drenagem: escorrido, com pouco musgo. Aqui dentro nao entra sol.
static func _umido() -> ShaderMaterial:
	if not _paredes_m:
		_paredes_m = Sala.velho("concreto").duplicate() as ShaderMaterial
		_paredes_m.set_shader_parameter("cor", Color(1.02, 1.02, 0.94))
		_paredes_m.set_shader_parameter("musgo", 0.0)
		_paredes_m.set_shader_parameter("tipo", 4)
		_paredes_m.set_shader_parameter("chao", 2.55)
		_paredes_m.set_shader_parameter("aspereza", 0.62)
	return _paredes_m

func _plano(nome: String, r: Rect2, y: float) -> void:
	var m := PlaneMesh.new()
	m.size = r.size
	m.material = _lago_mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = Vector3(r.get_center().x, y, r.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_planos[nome] = mi

func _encher() -> void:
	_criar_agua()
	_lago_mat.set_shader_parameter("cor", Color(0.052, 0.066, 0.048))
	_lago_mat.set_shader_parameter("horizonte", Color(0.150, 0.200, 0.165))
	_lago_mat.set_shader_parameter("alto", Color(0.010, 0.016, 0.015))
	_lago_mat.set_shader_parameter("lua_dir", Vector3(0, 1, 0))
	_plano("g", Rect2(-9, -17, 12, 31), 1.34)
	_plano("f", Rect2(-7.1, 14, 14.2, 29), 1.34)
	_plano("c", CISTERNA, VAZIA)
	_plano("b", BOMBAS, VAZIA)
	_plano("n1", Rect2(7.5, -78, 6, 32), 1.7)
	_plano("n2", Rect2(-18, -78, 25.5, 6), 1.7)
	_plano("n3", Rect2(-18, -100, 6, 22), 1.7)

func _laje(r: Rect2, y: float, mat: Material, grossa := 0.4) -> void:
	l._bloco(l, Vector3(r.get_center().x, y - grossa / 2, r.get_center().y), Vector3(r.size.x, grossa, r.size.y), mat)

func _forro(r: Rect2, y: float, mat: Material) -> void:
	l._bloco(l, Vector3(r.get_center().x, y + 0.2, r.get_center().y), Vector3(r.size.x + 0.4, 0.4, r.size.y + 0.4), mat)

## Rampa com degraus desenhados: a colisao e lisa. de e ate: (x, z) do meio de cada ponta, com a altura.
func _escada(de: Vector3, ate: Vector3, larg: float, mat: Material) -> void:
	var v := ate - de
	var plano := Vector2(v.x, v.z).length()
	var comp := v.length()
	var g := Node3D.new()
	l.add_child(g)
	g.look_at_from_position((de + ate) / 2.0, ate)
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(larg, 0.3, comp)
	f.shape = s
	f.position.y = -0.15
	corpo.add_child(f)
	g.add_child(corpo)
	var n := int(plano / 0.32)
	for i in n:
		var p := de.lerp(ate, (i + 0.5) / n)
		var giro := atan2(v.x, v.z)
		l._bloco(l, p - Vector3.UP * 0.13, Vector3(larg, 0.22, plano / n + 0.03), mat, false, Vector3(0, giro, 0))

## Arcos de concreto e os cantos de cima quebrados: a galeria parece um tunel, nao uma caixa. ao_z: corre no eixo z.
func _tunel(r: Rect2, ao_z: bool, mat: Material, teto := TETO_G) -> void:
	_forro(r, teto, mat)
	var c := r.get_center()
	var comp: float = r.size.y if ao_z else r.size.x
	var larg: float = r.size.x if ao_z else r.size.y
	var g := Node3D.new()
	g.position = Vector3(c.x, 0, c.y)
	g.rotation.y = 0.0 if ao_z else PI / 2
	l.add_child(g)
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(s * (larg / 2 - 0.30), teto - 0.30, 0), Vector3(0.2, 1.7, comp), mat, false, Vector3(0, 0, s * PI / 4))
	var n := maxi(1, int(comp / 4.6))
	for i in n:
		var z := -comp / 2 + comp * (i + 0.5) / n
		for s: float in [-1.0, 1.0]:
			l._bloco(g, Vector3(s * (larg / 2 - 0.16), teto / 2 - 0.3, z), Vector3(0.34, teto, 0.42), mat)
			l._bloco(g, Vector3(s * (larg / 2 - 0.62), teto - 0.62, z), Vector3(0.34, 1.9, 0.42), mat, false, Vector3(0, 0, s * PI / 4))
		l._bloco(g, Vector3(0, teto - 0.14, z), Vector3(larg - 1.6, 0.34, 0.42), mat, false)

func _tubo(a: Vector3, b: Vector3, raio: float, mat: Material) -> void:
	var m := l._roda(l, (a + b) / 2.0, raio, a.distance_to(b), mat)
	var d := (b - a).normalized()
	m.quaternion = Quaternion(Vector3.UP, d) if d.dot(Vector3.UP) > -0.999 else Quaternion(Vector3.RIGHT, PI)

## Lampada de grade, com o halo na parede.
func _lampada(p: Vector3, c: Color, e := 2.4, alcance := 9.0, sombra := false) -> OmniLight3D:
	l._bloco(l, p, Vector3(0.22, 0.30, 0.22), Sala.velho("escuro"), false)
	l._bola(l, p - Vector3.UP * 0.18, 0.12, l._cor(c, 3.5))
	return l._luz(l, p - Vector3.UP * 0.45, c, e, alcance, sombra)

func _volante(pai: Node3D, p: Vector3, giro: float, raio := 0.42) -> Node3D:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = giro
	pai.add_child(g)
	var roda := Node3D.new()
	roda.name = "Roda"
	g.add_child(roda)
	var verm := Navio._lata(Color(1.25, 0.22, 0.14))
	var t := TorusMesh.new()
	t.inner_radius = raio - 0.045
	t.outer_radius = raio + 0.045
	l._malha(roda, t, Vector3.ZERO, verm, Vector3(PI / 2, 0, 0))
	for k in 3:
		l._bloco(roda, Vector3.ZERO, Vector3(raio * 2, 0.05, 0.04), verm, false, Vector3(0, 0, k * PI / 3))
	l._bola(roda, Vector3.ZERO, 0.09, verm)
	var eixo := l._roda(g, Vector3(0, 0, -0.18), 0.05, 0.36, Sala.velho("escuro"))
	eixo.rotation.x = PI / 2
	return g

func _comporta(nome: String, p: Vector3, tam: Vector3, sobe: float) -> void:
	var c := AnimatableBody3D.new()
	c.sync_to_physics = false
	c.position = p
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	f.shape = s
	c.add_child(f)
	var g := Node3D.new()
	g.name = "Folha"
	c.add_child(g)
	var m := Navio._lata(Color(0.62, 0.50, 0.36))
	l._bloco(g, Vector3.ZERO, tam, m, false)
	for k in 3:
		l._bloco(g, Vector3(0, -tam.y / 2 + tam.y * (k + 0.5) / 3, 0), Vector3(tam.x, 0.16, tam.z + 0.22), m, false)
	l._bloco(g, Vector3(0, -tam.y / 2 + 0.10, 0), Vector3(tam.x, 0.2, tam.z + 0.06), Sala.velho("amarelo"), false)
	add_child(c)
	c.set_meta("em", p.y)
	c.set_meta("sobe", sobe)
	_comportas[nome] = c

## Abre ou fecha uma comporta. dura 0: ja no lugar.
func mover(nome: String, abrir: bool, dura := 0.0) -> void:
	var c: AnimatableBody3D = _comportas[nome]
	var y: float = c.get_meta("em") + (c.get_meta("sobe") if abrir else 0.0)
	c.set_meta("aberta", abrir)
	if c.has_meta("tw") and (c.get_meta("tw") as Tween).is_valid():
		(c.get_meta("tw") as Tween).kill()
	c.rotation = Vector3.ZERO
	c.collision_layer = 1
	if dura <= 0:
		c.position.y = y
		return
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(c, "position:y", y, dura).set_ease(Tween.EASE_IN if not abrir else Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	c.set_meta("tw", tw)

func aberta(nome: String) -> bool:
	return (_comportas[nome] as Node).get_meta("aberta", false)

func _gotas(p: Vector3, tam: Vector3, quantas: int, dura: float, cor: Color, larg := 0.018, comp := 0.55, cai := 13.0) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = quantas
	g.lifetime = dura
	g.preprocess = dura
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = tam
	m.direction = Vector3(0.10, -1, 0.04)
	m.spread = 1.5
	m.initial_velocity_min = cai * 0.85
	m.initial_velocity_max = cai
	m.gravity = Vector3(0, -4, 0)
	g.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(larg, comp)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = cor
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	sm.albedo_texture = _pinga()
	q.material = sm
	g.draw_pass_1 = q
	g.visibility_aabb = AABB(Vector3(-20, -24, -20), Vector3(40, 34, 40))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.position = p
	add_child(g)
	return g

static var _pinga_t: GradientTexture2D

## Mancha redonda e macia: sem ela cada gota e um quadradinho.
static func _pinga() -> GradientTexture2D:
	if not _pinga_t:
		var gr := Gradient.new()
		gr.set_color(0, Color.WHITE)
		gr.set_color(1, Color(1, 1, 1, 0))
		_pinga_t = GradientTexture2D.new()
		_pinga_t.gradient = gr
		_pinga_t.width = 32
		_pinga_t.height = 32
		_pinga_t.fill = GradientTexture2D.FILL_RADIAL
		_pinga_t.fill_from = Vector2(0.5, 0.5)
		_pinga_t.fill_to = Vector2(1.0, 0.5)
	return _pinga_t

## Um cano quebrado que despeja agua. A cortina e feita de riscos que caem.
func _jorro(p: Vector3, para: Vector3, raio := 0.32) -> void:
	_tubo(p - para * 1.2, p, raio, Navio._lata(Color(0.55, 0.42, 0.32)))
	var g := _gotas(p + para * 0.25, Vector3(raio * 0.7, 0.1, raio * 0.7), 340, 0.85, Color(0.58, 0.70, 0.72, 0.15), 0.022, 0.32, 5.0)
	(g.process_material as ParticleProcessMaterial).direction = Vector3(para.x * 0.5, -1, para.z * 0.5)
	_jorros.append(g)

func _la_fora() -> void:
	var con := Sala.velho("concreto")
	var esc := Sala.velho("escuro")
	# o canal: dois muros altos e a boca da galeria no fim
	for s: float in [-1.0, 1.0]:
		l._bloco(l, Vector3(s * 7.6, 3.4, 28), Vector3(1.0, 5.4, 30), con)
		l._bloco(l, Vector3(s * 7.6, 6.2, 28), Vector3(1.3, 0.25, 30), con, false)
		for k in 5:
			l._bloco(l, Vector3(s * 6.95, 3.4, 17 + k * 5.5), Vector3(0.4, 5.4, 0.5), con)
		l._bloco(l, Vector3(s * 5.6, 4.0, 14.2), Vector3(5.0, 7.0, 1.2), con)
	l._bloco(l, Vector3(0, 6.4, 14.2), Vector3(7.0, 3.6, 1.2), con)
	_parede(Vector3(0, 4, 43.0), Vector3(18, 12, 0.6))
	l._bloco(l, Vector3(0, 0.9, 11.2), Vector3(6.4, 0.6, 6.6), con)
	l._placa(l, tr("DRENAGEM — GALERIA 4"), Vector3(0, 5.6, 14.84), 0.008, Color(0.80, 0.76, 0.62))
	l._placa(l, tr("NÃO ENTRE COM CHUVA"), Vector3(0, 4.95, 14.84), 0.0048, Color(0.86, 0.34, 0.20))
	_lampada(Vector3(3.6, 4.5, 15.0), Color(1.0, 0.62, 0.30), 3.4, 13.0, true)
	# um caminhao da represa, abandonado no canal
	var g := l._grupo(Vector2(4.1, 24.5), 0.16)
	l._bloco(g, Vector3(0, 1.45, 0.6), Vector3(2.1, 1.5, 3.8), Navio._lata(Color(0.72, 0.60, 0.24)))
	l._bloco(g, Vector3(0, 1.25, -2.2), Vector3(2.0, 1.7, 1.6), Navio._lata(Color(0.72, 0.60, 0.24)))
	l._bloco(g, Vector3(0, 1.72, -3.02), Vector3(1.7, 0.66, 0.05), l._cor(Color(0.02, 0.03, 0.035), 0, 0.15), false)
	for x: float in [-0.95, 0.95]:
		for z: float in [-2.2, 1.6]:
			var r := l._roda(g, Vector3(x, 0.45, z), 0.45, 0.3, esc)
			r.rotation.z = PI / 2
	l._placa(g, tr("REPRESA"), Vector3(-1.07, 1.7, 0.6), 0.006, Color(0.15, 0.12, 0.08), Vector3(0, -PI / 2, 0))
	_espalhar_mato()
	_chuva = _gotas(Vector3(0, 10, 30), Vector3(13, 1, 13), 3200, 1.1, Color(0.66, 0.76, 0.84, 0.20), 0.011, 0.5)
	# a saida, no pe da montanha: a represa ao fundo, aberta
	l._bloco(l, Vector3(-18.6, 4.6, -100.4), Vector3(1.2, 4.6, 1.4), con)
	l._bloco(l, Vector3(-11.4, 4.6, -100.4), Vector3(1.2, 4.6, 1.4), con)
	l._bloco(l, Vector3(-15, 7.0, -100.4), Vector3(8.4, 0.9, 1.8), con)
	for s: float in [-1.0, 1.0]:
		_parede(Vector3(-15 + s * 10.5, 5, -114), Vector3(0.6, 14, 30))
	_parede(Vector3(-15, 5, -122), Vector3(30, 14, 0.6))
	var parede_ := StandardMaterial3D.new()              # sem nevoa: um vulto contra o ceu, que o relampago recorta
	parede_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	parede_.disable_fog = true
	parede_.albedo_color = Color(0.014, 0.020, 0.026)
	var topo := parede_.duplicate() as StandardMaterial3D
	topo.albedo_color = Color(0.024, 0.033, 0.041)
	_queda = ShaderMaterial.new()
	_queda.shader = load("res://scripts/queda.gdshader")
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.width = 256
	nt.height = 256
	var fn := FastNoiseLite.new()
	fn.frequency = 0.03
	nt.noise = fn
	_queda.set_shader_parameter("ruido", nt)
	for k in 13:
		var a := (k - 6) * 0.13
		var c := Vector3(-15 + sin(a) * 90, 0, -88 - cos(a) * 90)
		l._bloco(l, c + Vector3.UP * 13, Vector3(12.6, 46, 5), parede_, false, Vector3(0, -a, 0))
		l._bloco(l, c + Vector3.UP * 36.4, Vector3(12.8, 1.2, 7), topo, false, Vector3(0, -a, 0))
		l._bloco(l, c + Vector3(sin(a) * -3, 24, cos(a) * 3), Vector3(1.6, 25, 3), topo, false, Vector3(0, -a, 0))
	for k in 3:
		var a := (k - 1) * 0.26
		var qm := QuadMesh.new()
		qm.size = Vector2(9.0, 36)
		l._malha(l, qm, Vector3(-15 + sin(a) * 85, 13.5, -88 - cos(a) * 85), _queda, Vector3(0, -a, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l._bola(l, Vector3(-15 + sin(a) * 86, 38.2, -88 - cos(a) * 86), 0.45, l._cor(Color(1.0, 0.16, 0.08), 6.0))
	_volume_nevoa(Vector3(110, 14, 60), Vector3(-15, 7, -150), 0.05, 5.0, 2.0, Color(0.55, 0.66, 0.72))

func _espalhar_mato() -> void:
	for k in 26:                                     # o que a enxurrada trouxe
		var z := _rng.randf_range(16, 41)
		var s := 1.0 if k % 2 else -1.0
		var x := s * _rng.randf_range(4.6, 6.6)
		if z > 20 and z < 30 and s > 0:
			continue
		var t := l._roda(l, Vector3(x, ENTRADA + 0.1, z), _rng.randf_range(0.04, 0.12), _rng.randf_range(0.8, 2.6), Sala.velho("madeira"))
		t.rotation = Vector3(PI / 2 + _rng.randf_range(-0.2, 0.2), _rng.randf() * TAU, 0)

func _galeria() -> void:
	var con := _umido()
	_laje(Rect2(-3, -18, 6, 20), 0.0, con)
	_escada(Vector3(0, 0, 2), Vector3(0, ENTRADA, 8), 6.0, con)
	_tunel(Rect2(-3, -18, 6, 32), true, con)
	l._muro(l, Vector2(3, 14), Vector2(3, -18), TETO_G, con)
	l._muro(l, Vector2(-3, 14), Vector2(-3, -18), TETO_G, con, [[15.0, 1.7, 0.0, 2.6]])
	# a sala da primeira valvula
	_laje(Rect2(-9.2, -4, 6.2, 6), 0.0, con)
	_forro(Rect2(-9.2, -4, 6.0, 6), 3.4, con)
	l._muro(l, Vector2(-9.2, 2), Vector2(-3, 2), 3.4, con)
	l._muro(l, Vector2(-9.2, -4), Vector2(-3, -4), 3.4, con)
	l._muro(l, Vector2(-9.2, 2), Vector2(-9.2, -4), 3.4, con)
	var cano := Navio._lata(Color(0.40, 0.46, 0.40))
	_tubo(Vector3(-8.7, -0.3, -1), Vector3(-8.7, 3.6, -1), 0.24, cano)
	for z: float in [1.2, -3.2]:
		_tubo(Vector3(-8.8, 2.6, -1), Vector3(-8.8, 2.6, z), 0.16, cano)
	_por_valvula(0, Vector3(-8.35, 1.75, -1), PI / 2, "Segure para esvaziar a galeria")
	_lampada(Vector3(-6.0, 3.3, 1.5), Color(1.0, 0.66, 0.34), 4.9, 8.0, true)
	_lampada(Vector3(-2.7, 3.4, 5.0), Color(1.0, 0.66, 0.34), 3.8, 9.0)
	_lampada(Vector3(2.7, 3.4, -5.6), Color(0.55, 0.90, 0.70), 4.2, 9.0, true)
	_lampada(Vector3(-2.7, 3.4, -13.5), Color(1.0, 0.30, 0.16), 3.4, 9.0)
	# a grade: nao chega ao chao
	var esc := Sala.velho("escuro")
	for i in 17:
		l._bloco(l, Vector3(-2.8 + i * 0.35, 2.9, GRADE_Z), Vector3(0.07, 3.0, 0.07), esc, false)
	for y: float in [1.42, 2.3, 3.4]:
		l._bloco(l, Vector3(0, y, GRADE_Z), Vector3(6, 0.10, 0.12), esc, false)
	_parede(Vector3(0, 2.9, GRADE_Z), Vector3(6, 3.0, 0.14))
	for i in 9:                                      # o lixo preso nela
		var t := l._roda(l, Vector3(_rng.randf_range(-2.6, 2.6), _rng.randf_range(1.3, 1.7), GRADE_Z + 0.18), 0.05, _rng.randf_range(0.7, 1.6), Sala.velho("madeira"))
		t.rotation = Vector3(_rng.randf_range(-0.4, 0.4), 0, PI / 2 + _rng.randf_range(-0.4, 0.4))
	# o aviso da equipe
	l._bloco(l, Vector3(2.88, 2.7, 9.6), Vector3(0.06, 0.95, 1.3), Sala.velho("madeira"), false)
	for k in 3:
		l._bloco(l, Vector3(2.83, 2.72 + 0.1 * (k % 2), 9.2 + k * 0.4), Vector3(0.012, 0.42, 0.30), l._cor(Color(0.80, 0.77, 0.66), 0.10, 0.9), false, Vector3(0.06 * (k - 1), 0, 0))
	aviso = l._ponto(l, Vector3(2.6, 2.6, 9.6), "Ler o aviso da equipe", 0.0, 2.3)
	aviso.usado.connect(func() -> void:
		davi._tocar(Kit.som("pagina"), -5, 1.0)
		ler("Equipe da drenagem", ["“Cisterna vazia: os ligeiros descem pelo cano. Cisterna cheia: o grande sai do poço. Escolham.”",
			"“O Jurandir e a Nair ficam nos medidores até a chuva parar.”", "Embaixo, com outra caneta: “Não parou.”"]))
	_comporta("sul", Vector3(0, 2.2, -16.6), Vector3(5.9, 4.4, 0.24), 4.7)
	l._placa(l, tr("CISTERNA"), Vector3(0, 3.55, -17.0), 0.006, Color(0.82, 0.78, 0.62))

func _por_valvula(i: int, p: Vector3, giro: float, texto: String) -> void:
	var g := _volante(l, p, giro)
	var n := l._ponto(l, p + g.basis.z * 0.25, texto, 1.6, 2.3)
	n.set_meta("roda", g.get_node("Roda"))
	n.usado.connect(_girar.bind(i))
	valvulas.append(n)

func _cisterna() -> void:
	var con := _umido()
	var ama := Sala.velho("amarelo")
	var gradil := Navio._lata(Color(0.60, 0.44, 0.30))
	var c := CISTERNA
	for r: Rect2 in [Rect2(-15, -26, 30, 8), Rect2(-15, -46, 30, 8), Rect2(-15, -38, 8, 12), Rect2(7, -38, 8, 12)]:
		_laje(r, 0.0, con)
	_laje(POCO.grow(0.4), -3.5, con)
	for q: Array in [[Vector2(-7.15, -32), Vector3(0.3, 3.2, 12.6)], [Vector2(7.15, -32), Vector3(0.3, 3.2, 12.6)], [Vector2(0, -25.85), Vector3(14.6, 3.2, 0.3)], [Vector2(0, -38.15), Vector3(14.6, 3.2, 0.3)]]:
		l._bloco(l, Vector3(q[0].x, -2.0, q[0].y), q[1], con)
	for s: float in [-1.0, 1.0]:                        # a faixa amarela da beira
		l._bloco(l, Vector3(s * 7.3, 0.012, -32), Vector3(0.35, 0.02, 13.0), ama, false)
		l._bloco(l, Vector3(0, 0.012, -32 + s * 6.3), Vector3(14.2, 0.02, 0.35), ama, false)
	_forro(c, TETO_C, con)
	l._muro(l, Vector2(-15, -18), Vector2(15, -18), TETO_C, con, [[15.0, 5.7, 0.0, 4.1]])
	l._muro(l, Vector2(-15, -18), Vector2(-15, -46), TETO_C, con, [[11.5, 1.5, CIMA, 5.4], [22.0, 1.7, 0.0, 1.36]])
	l._muro(l, Vector2(15, -18), Vector2(15, -46), TETO_C, con, [[23.0, 1.6, CIMA, 5.4]])
	l._muro(l, Vector2(-15, -46), Vector2(15, -46), TETO_C, con, [[25.5, 3.4, 0.0, 2.8]])
	for k in 5:                                      # vigas do teto e pilares nas paredes
		var z := -20.5 - k * 5.8
		l._bloco(l, Vector3(0, TETO_C - 0.35, z), Vector3(30, 0.7, 0.5), con, false)
		for s: float in [-1.0, 1.0]:
			if not (s < 0 and k in [2, 3]) and not (s > 0 and k in [3]):
				l._bloco(l, Vector3(s * 14.75, TETO_C / 2, z), Vector3(0.5, TETO_C, 0.6), con)
	# passarelas
	for r: Rect2 in [Rect2(-15, -46, 2.7, 18.6), Rect2(-12.3, -46, 6.3, 2.5), Rect2(6, -46, 6.3, 2.5), Rect2(12.3, -46, 2.7, 10)]:
		_laje(r, CIMA, gradil, 0.14)
	_escada(Vector3(13.65, 0, -29), Vector3(13.65, CIMA, -36), 2.5, gradil)
	for a: Array in [[Vector2(-12.35, -27.5), Vector2(-12.35, -43.5)], [Vector2(-12.35, -43.5), Vector2(-6.1, -43.5)], [Vector2(6.1, -43.5), Vector2(12.35, -43.5)], [Vector2(12.35, -43.5), Vector2(12.35, -36.2)], [Vector2(-15, -27.5), Vector2(-12.35, -27.5)]]:
		_corrimao(a[0], a[1], CIMA)
	for q: Vector2 in [Vector2(-12.4, -29), Vector2(-12.4, -36), Vector2(-12.4, -43.6), Vector2(-6.4, -43.6), Vector2(6.4, -43.6), Vector2(12.4, -43.6), Vector2(12.4, -37)]:
		l._bloco(l, Vector3(q.x, CIMA / 2, q.y), Vector3(0.26, CIMA, 0.26), gradil)
	# os flutuadores: tabuas em cima de tambores, presas numa corrente
	for i in 4:
		var f := AnimatableBody3D.new()
		f.sync_to_physics = false
		f.position = Vector3(-4.5 + i * 3.0, 0.6, -44.75)
		var fs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.94, 0.6, 2.4)
		fs.shape = bs
		fs.position.y = -0.3
		f.add_child(fs)
		f.set_meta("piso", "Madeira")
		f.set_meta("som", 1.0)
		var v := Node3D.new()
		v.name = "Tabuas"
		f.add_child(v)
		for k in 6:
			l._bloco(v, Vector3(-1.22 + k * 0.49, -0.05, 0), Vector3(0.44, 0.09, 2.4), Sala.velho("madeira"), false, Vector3(0, _rng.randf_range(-0.02, 0.02), 0))
		for s: float in [-0.8, 0.8]:
			var t := l._roda(v, Vector3(0, -0.36, s), 0.28, 2.7, Navio._lata([Color(0.25, 0.40, 0.62), Color(0.80, 0.30, 0.16)][i % 2]))
			t.rotation.z = PI / 2
		add_child(f)
		_flutua.append(f)
	# onde se esconder no fundo
	for q: Array in [[Vector2(-4.0, -21.4), Vector3(3.0, 1.35, 1.0)], [Vector2(-9.4, -23.6), Vector3(1.1, 1.35, 2.8)], [Vector2(-9.9, -31.0), Vector3(1.0, 1.4, 3.4)], [Vector2(-9.6, -37.6), Vector3(2.4, 1.35, 1.0)], [Vector2(9.8, -32.6), Vector3(1.0, 1.35, 3.0)],
			[Vector2(9.6, -39.4), Vector3(2.4, 1.35, 1.0)], [Vector2(5.0, -21.6), Vector3(1.4, 1.35, 1.4)], [Vector2(0.8, -40.6), Vector3(2.6, 1.35, 0.9)]]:
		_maquina(q[0], q[1])
	# reguas do nivel: a agua conta a historia
	for q: Array in [[Vector3(-2.6, 0, -18.14), PI], [Vector3(4.6, 0, -45.86), 0.0], [Vector3(-14.86, 0, -24.5), PI / 2]]:
		var g := Node3D.new()
		g.position = q[0]
		g.rotation.y = q[1]
		l.add_child(g)
		l._bloco(g, Vector3(0, 1.75, 0), Vector3(0.34, 3.5, 0.03), l._cor(Color(0.72, 0.70, 0.60), 0.05), false)
		for k in 8:
			l._bloco(g, Vector3(-0.07 * (k % 2), k * 0.5, 0.02), Vector3(0.32 - 0.14 * (k % 2), 0.04, 0.012), l._cor(Color(0.55, 0.08, 0.05)), false)
		for k in 3:
			l._placa(g, str(k + 1), Vector3(0.0, k + 1.17, 0.03), 0.0034, Color(0.5, 0.07, 0.05))
	# o cano dos ligeiros, com o rastro
	var boca := l._roda(l, Vector3(CANO.x, 1.0, -18.35), 1.05, 0.7, Navio._lata(Color(0.42, 0.34, 0.28)))
	boca.rotation.x = PI / 2
	var furo := l._roda(l, Vector3(CANO.x, 1.0, -18.72), 0.88, 0.05, l._cor(Color(0.004, 0.005, 0.005), 0, 1.0))
	furo.rotation.x = PI / 2
	Restos.rastro(self, [Vector2(CANO.x, -19.4), Vector2(9.5, -23.0), Vector2(8.4, -26.0)], altura, 0.8, 0.8)
	_jorro(Vector3(-3.2, 5.6, -18.6), Vector3(0, 0, -1))
	_jorro(Vector3(14.4, 5.7, -24.0), Vector3(-1, 0, 0))
	_jorro(Vector3(-9.0, 5.7, -45.6), Vector3(0, 0, 1))
	_lampada(Vector3(-14.6, 5.8, -33.0), Color(1.0, 0.64, 0.32), 5.7, 14.0, true)
	_lampada(Vector3(14.6, 5.8, -41.0), Color(1.0, 0.64, 0.32), 5.7, 13.0, true)
	_lampada(Vector3(-14.6, 1.9, -40.0), Color(0.40, 1.0, 0.60), 4.2, 7.0)
	_lampada(Vector3(10.5, 3.0 + 3.0, -45.7), Color(1.0, 0.26, 0.12), 4.9, 10.0)
	_lampada(Vector3(6.0, 5.8, -18.4), Color(0.55, 0.86, 0.90), 4.9, 13.0, true)
	# o respiro do teto: um facho frio em cima do poco
	for k in 7:
		l._bloco(l, Vector3(-2.4 + k * 0.8, TETO_C - 0.12, -32), Vector3(0.10, 0.10, 4.4), Sala.velho("escuro"), false)
	l._bloco(l, Vector3(0, TETO_C - 0.05, -32), Vector3(5.2, 0.06, 4.4), l._cor(Color(0.30, 0.42, 0.48), 0.5), false)
	var facho := SpotLight3D.new()
	facho.position = Vector3(0, TETO_C - 0.8, -32)
	facho.rotation.x = -PI / 2
	facho.light_color = Color(0.58, 0.82, 0.90)
	facho.light_energy = 13.0
	facho.light_volumetric_fog_energy = 3.0
	facho.spot_range = 16.0
	facho.spot_angle = 52.0
	facho.shadow_enabled = true
	l.add_child(facho)
	l._luz(l, Vector3(0, 4.4, -32), Color(0.50, 0.76, 0.78), 3.4, 20.0)
	l._placa(l, tr("CASA DE BOMBAS"), Vector3(-14.88, 1.95, -40.0), 0.0052, Color(0.86, 0.82, 0.66), Vector3(0, PI / 2, 0))
	l._placa(l, tr("MEDIDORES"), Vector3(14.88, 5.75, -41.0), 0.0052, Color(0.86, 0.82, 0.66), Vector3(0, -PI / 2, 0))
	l._placa(l, tr("COMPORTA NORTE"), Vector3(6.9, 1.9, -45.88), 0.0046, Color(0.86, 0.82, 0.66))
	l._placa(l, tr("“O FUNDO É DELE.”"), Vector3(-6.0, 1.7, -45.88), 0.0075, Color(0.62, 0.05, 0.03), Vector3(0, 0, -0.03))
	_comporta("norte", Vector3(10.5, 1.4, -46.0), Vector3(3.4, 2.8, 0.22), 2.75)
	var v := _volante(l, Vector3(8.1, 1.35, -45.6), 0.0, 0.36)
	manivela = l._ponto(l, Vector3(8.1, 1.35, -45.3), "Segure para abrir a comporta do norte", 3.0, 2.2)
	manivela.set_meta("roda", v.get_node("Roda"))
	manivela.usado.connect(_abrir_norte)

func _corrimao(a: Vector2, b: Vector2, y: float) -> void:
	var m := Navio._lata(Color(0.86, 0.62, 0.20))
	var d := a.distance_to(b)
	var giro := -(b - a).angle()
	var c := (a + b) / 2.0
	for h: float in [0.55, 1.05]:
		l._bloco(l, Vector3(c.x, y + h, c.y), Vector3(d, 0.05, 0.05), m, false, Vector3(0, giro, 0))
	for k in int(d / 1.6) + 1:
		var q := a.lerp(b, minf(1.0, k * 1.6 / d))
		l._bloco(l, Vector3(q.x, y + 0.52, q.y), Vector3(0.05, 1.05, 0.05), m, false)
	_parede(Vector3(c.x, y + 0.6, c.y), Vector3(d, 1.2, 0.08), giro)

func _maquina(p: Vector2, tam: Vector3) -> void:
	var g := l._grupo(p)
	var m := Navio._lata([Color(0.34, 0.48, 0.44), Color(0.58, 0.36, 0.26), Color(0.42, 0.44, 0.46)][_rng.randi() % 3])
	l._bloco(g, Vector3(0, tam.y / 2, 0), tam, m)
	l._bloco(g, Vector3(0, 0.09, 0), Vector3(tam.x + 0.24, 0.18, tam.z + 0.24), _umido(), false)
	var ao_x := tam.x > tam.z
	for k in 3:
		var o := (k - 1) * maxf(tam.x, tam.z) * 0.32
		l._bloco(g, Vector3(o if ao_x else 0.0, tam.y / 2, 0.0 if ao_x else o), Vector3(0.10 if ao_x else tam.x + 0.10, tam.y + 0.04, tam.z + 0.10 if ao_x else 0.10), Sala.velho("escuro"), false)
	l._roda(g, Vector3(0, tam.y + 0.10, 0), 0.24, 0.22, Sala.velho("escuro"))

func _casa_de_bombas() -> void:
	var con := _umido()
	var r := BOMBAS
	_laje(Rect2(-22, -42, 7, 11), 0.0, con)
	_laje(Rect2(-22, -31, 7, 4), CIMA, con, 0.3)
	l._bloco(l, Vector3(-18.5, 1.4, -31.0), Vector3(7, 2.9, 0.2), con)
	_escada(Vector3(-20.5, 0, -39), Vector3(-20.5, CIMA, -31), 2.9, Navio._lata(Color(0.60, 0.44, 0.30)))
	_corrimao(Vector2(-19.0, -31.0), Vector2(-15.1, -31.0), CIMA)
	_forro(r, TETO_C, con)
	l._muro(l, Vector2(-22, -27), Vector2(-15, -27), TETO_C, con)
	l._muro(l, Vector2(-22, -42), Vector2(-15, -42), TETO_C, con)
	l._muro(l, Vector2(-22, -27), Vector2(-22, -42), TETO_C, con)
	# a porta de enrolar, parada no meio
	for k in 7:
		l._bloco(l, Vector3(-14.94, 1.42 + k * 0.10, -40), Vector3(0.10, 0.085, 1.8), Sala.velho("escuro"), false)
	var m := Navio._lata(Color(0.28, 0.44, 0.40))
	for q: Vector2 in [Vector2(-17.2, -36.6), Vector2(-17.2, -33.4)]:
		l._bloco(l, Vector3(q.x, 0.25, q.y), Vector3(2.0, 0.5, 2.0), con)
		l._roda(l, Vector3(q.x, 1.2, q.y), 0.72, 1.5, m)
		l._roda(l, Vector3(q.x, 2.05, q.y), 0.50, 0.3, Sala.velho("escuro"))
		_tubo(Vector3(q.x, 2.1, q.y), Vector3(q.x, TETO_C, q.y), 0.17, m)
		_parede(Vector3(q.x, 1.2, q.y), Vector3(1.3, 2.4, 1.3))
	_tubo(Vector3(-18.5, 3.2, -27.25), Vector3(-18.5, TETO_C, -27.25), 0.26, m)
	_por_valvula(1, Vector3(-18.5, CIMA + 1.15, -27.55), PI, "Segure para encher a cisterna")
	_lampada(Vector3(-21.6, 5.9, -29.0), Color(1.0, 0.66, 0.34), 5.3, 10.0, true)
	_lampada(Vector3(-15.4, 3.0, -41.5), Color(0.40, 1.0, 0.60), 3.4, 8.0)
	l._placa(l, tr("ENCHER"), Vector3(-17.5, CIMA + 1.7, -27.12), 0.0042, Color(0.86, 0.82, 0.66), Vector3(0, PI, 0))

func _medidores() -> void:
	var con := _umido()
	var mad := Sala.velho("madeira")
	var r := MEDIDORES
	_laje(r, CIMA, con)
	_forro(r, 6.2, con)
	l._muro(l, Vector2(15, -37), Vector2(22, -37), TETO_C, con)
	l._muro(l, Vector2(15, -45), Vector2(22, -45), TETO_C, con)
	l._muro(l, Vector2(22, -37), Vector2(22, -45), TETO_C, con)
	# a mesa e o painel dos relogios
	l._bloco(l, Vector3(18.6, CIMA + 0.80, -44.35), Vector3(3.2, 0.08, 0.95), mad)
	for x: float in [17.15, 20.05]:
		l._bloco(l, Vector3(x, CIMA + 0.4, -44.35), Vector3(0.1, 0.8, 0.8), mad, false)
	l._bloco(l, Vector3(18.6, CIMA + 1.85, -44.86), Vector3(4.2, 1.2, 0.12), Navio._lata(Color(0.34, 0.44, 0.42)), false)
	for i in 5:
		var q := Vector3(16.9 + i * 0.85, CIMA + 1.9, -44.78)
		var d := l._roda(l, q, 0.28, 0.05, l._cor(Color(0.62, 0.60, 0.48), 0.06))
		d.rotation.x = PI / 2
		l._bloco(l, q + Vector3(0, 0.08, 0.04), Vector3(0.025, 0.24, 0.01), l._cor(Color(0.55, 0.05, 0.03)), false, Vector3(0, 0, -1.1 if i != 2 else 0.9))
	l._placa(l, tr("REPRESA — COMPORTAS ABERTAS: 3"), Vector3(18.6, CIMA + 2.33, -44.78), 0.0030, Color(0.90, 0.30, 0.16))
	fita = l._ponto(l, Vector3(17.9, CIMA + 0.98, -44.2), "Ouvir a gravação", 0.0, 2.3)
	l._bloco(fita, Vector3(0, -0.06, 0), Vector3(0.34, 0.14, 0.22), Sala.velho("escuro"), false, Vector3(0, 0.2, 0))
	l._bola(fita, Vector3(0.10, 0.02, 0.07), 0.02, l._cor(Color(1.0, 0.12, 0.05), 4.0))
	fita.usado.connect(_ouvir)
	var m := Navio._lata(Color(0.28, 0.44, 0.40))
	_tubo(Vector3(21.75, CIMA, -39), Vector3(21.75, 6.4, -39), 0.24, m)
	_por_valvula(2, Vector3(21.4, CIMA + 1.15, -39), -PI / 2, "Segure para esvaziar a cisterna")
	l._placa(l, tr("ESVAZIAR"), Vector3(21.88, CIMA + 1.95, -40.0), 0.0042, Color(0.86, 0.82, 0.66), Vector3(0, -PI / 2, 0))
	# o cano por onde a voz vinha, tapado com pano e tabua
	var furo := l._roda(l, Vector3(16.6, CIMA + 1.5, -37.16), 0.40, 0.10, Sala.velho("escuro"))
	furo.rotation.x = PI / 2
	for k in 3:
		l._bloco(l, Vector3(16.6, CIMA + 1.25 + k * 0.26, -37.26), Vector3(1.2, 0.16, 0.04), mad, false, Vector3(0, 0, 0.14 - 0.13 * k))
	l._placa(l, tr("“NÃO RESPONDAM.”"), Vector3(18.9, CIMA + 1.7, -37.12), 0.0066, Color(0.62, 0.05, 0.03), Vector3(0, PI, 0.03))
	_lampada(Vector3(19.4, 6.0, -41.2), Color(1.0, 0.74, 0.50), 1.8, 9.0, true)

func _norte() -> void:
	var con := _umido()
	_laje(Rect2(-18, -92.2, 31.5, 46.2), 0.0, con)      # uma laje so: na emenda de duas ele enganchava o pe, com a onda atras
	_escada(Vector3(-15, 0, -92), Vector3(-15, SAIDA + 0.0425, -100.1), 6.0, con)
	_laje(Rect2(-18, -103, 6, 2.9), SAIDA + 0.04, con)
	_tunel(Rect2(7.5, -72, 6, 26), true, con)        # as duas curvas ficam sem pilar: ninguem bate em nada fugindo
	_forro(Rect2(7.5, -78, 6, 6), TETO_G, con)
	_tunel(Rect2(-12, -78, 19.5, 6), false, con)
	_forro(Rect2(-18, -78, 6, 6), TETO_G, con)
	_tunel(Rect2(-18, -92, 6, 14), true, con)
	_forro(Rect2(-18, -100, 6, 8), 7.4, con)
	l._bloco(l, Vector3(-15, 5.9, -92.0), Vector3(6, 3.0, 0.3), con)
	l._muro(l, Vector2(13.5, -46), Vector2(13.5, -78), TETO_G, con)
	l._muro(l, Vector2(7.5, -46), Vector2(7.5, -72), TETO_G, con)
	l._muro(l, Vector2(13.5, -78), Vector2(-12, -78), TETO_G, con)
	l._muro(l, Vector2(7.5, -72), Vector2(-18, -72), TETO_G, con)
	l._muro(l, Vector2(-18, -72), Vector2(-18, -100), 7.4, con)
	l._muro(l, Vector2(-12, -78), Vector2(-12, -100), 7.4, con)
	_comporta("meio", Vector3(10.5, 2.2, MEIO_Z), Vector3(5.9, 4.4, 0.26), 4.7)
	l._bloco(l, Vector3(13.1, 0.7, MEIO_Z - 1.5), Vector3(0.4, 1.4, 0.4), Sala.velho("escuro"))
	var g := _volante(l, Vector3(12.8, 1.4, MEIO_Z - 1.5), -PI / 2, 0.34)
	trava = l._ponto(l, Vector3(12.6, 1.35, MEIO_Z - 1.5), "Segure para soltar a comporta", 0.8, 2.6)
	trava.set_meta("roda", g.get_node("Roda"))
	trava.usado.connect(_soltar_meio)
	# entulho no caminho: obriga a mudar de lado
	for q: Array in [[Vector2(3.0, -73.2), Vector3(1.4, 1.5, 2.3)], [Vector2(-3.4, -76.8), Vector3(1.4, 1.5, 2.3)], [Vector2(-16.8, -83.0), Vector3(2.2, 1.3, 1.2)]]:
		l._bloco(l, Vector3(q[0].x, q[1].y / 2 - 0.1, q[0].y), q[1], con, true, Vector3(0, 0.12, 0))
		l._bloco(l, Vector3(q[0].x + 0.4, 0.2, q[0].y + 0.5), Vector3(0.8, 0.5, 0.7), con, false, Vector3(0.3, 0.8, 0.2))
	var cano := Navio._lata(Color(0.42, 0.34, 0.28))
	_tubo(Vector3(7.95, 3.0, -46.4), Vector3(7.95, 3.0, -77.6), 0.2, cano)
	_tubo(Vector3(7.5, 3.0, -77.5), Vector3(-17.6, 3.0, -77.5), 0.2, cano)
	for q: Vector3 in [Vector3(13.1, 3.4, -52), Vector3(13.1, 3.4, -66), Vector3(5, 3.4, -72.4), Vector3(-7, 3.4, -72.4), Vector3(-17.6, 3.4, -80), Vector3(-12.4, 3.4, -89)]:
		_lampada(q, Color(1.0, 0.22, 0.10), 2.8, 10.0)
	l._luz(l, Vector3(-15, 6.2, -99), Color(0.60, 0.78, 0.92), 3.0, 12.0)
	l._placa(l, tr("SAÍDA"), Vector3(-15, 5.0, -91.82), 0.012, Color(0.60, 0.95, 0.70))
	for k in 3:
		l._placa(l, "→", Vector3(7.62, 1.8, -50.0 - k * 9.0), 0.012, Color(0.82, 0.74, 0.40), Vector3(0, PI / 2, 0))
	# a onda: espuma rolando na frente da agua
	_onda = Node3D.new()
	add_child(_onda)
	var pm_ := PlaneMesh.new()
	pm_.size = Vector2(5.9, 7.6)
	pm_.subdivide_width = 44
	pm_.subdivide_depth = 60
	var om := ShaderMaterial.new()
	om.shader = load("res://scripts/onda.gdshader")
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.width = 256
	nt.height = 256
	var fn := FastNoiseLite.new()
	fn.frequency = 0.022
	nt.noise = fn
	om.set_shader_parameter("ruido", nt)
	pm_.material = om
	pm_.center_offset = Vector3(0, 0, -1.9)
	var mi := MeshInstance3D.new()
	mi.mesh = pm_
	mi.custom_aabb = AABB(Vector3(-3, 0, -6), Vector3(6, 4, 9))
	_onda.add_child(mi)
	_espuma = _gotas(Vector3.ZERO, Vector3(2.7, 0.5, 0.4), 520, 0.6, Color(0.50, 0.52, 0.46, 0.22), 0.035, 0.05, 4.4)
	var pm := _espuma.process_material as ParticleProcessMaterial
	pm.direction = Vector3(0, 0.8, 1)
	pm.spread = 40
	pm.gravity = Vector3(0, -9, 0)
	remove_child(_espuma)
	_espuma.position = Vector3(0, 1.7, 0.6)
	_onda.add_child(_espuma)

func _corpos() -> void:
	Restos.corpo(self, _em(Vector2(1.9, -10.6)), 0.7, "Tome", false, true)
	Restos.rastro(self, [Vector2(0.4, -8.6), Vector2(1.9, -10.6)], altura, 0.8, 0.7)
	Restos.corpo(self, Vector3(19.5, CIMA, -43.4), 2.8, "Bento", false, true)
	Restos.corpo(self, Vector3(20.9, CIMA, -43.2), -2.6, "Nilda", true, true)
	Restos.corpo(self, _em(Vector2(-8.6, -73.2)), 1.2, "Bento", false, false)

func _criar_bichos() -> void:
	for i in 2:
		var b := _novo("deinonychus", _em(RONDAS[i * 4]), 1.0 - 0.06 * i)
		b.remove_from_group("animais")
		b.corpo = 0.35
		b.giro = 6.0
		b.atingido.connect(func(_q: String) -> void:
			if b.visible and b != _na_boca:
				_foge(b))
		bichos.append(b)
	dono = _novo("spinosaurus", Vector3(0, 0, -32), 0.94, Senhor.new()) as Senhor
	dono.fundura = _fundura_dele
	dono.agua = VAZIA
	dono.molhar = onda
	dono.sala = CISTERNA.grow(-1.6)
	dono.perto = func() -> Vector2: return Vector2(0, -38)
	dono.no_flutuador = no_flutuador
	dono.preparar(davi)
	dono.dados = dono.dados.duplicate()
	dono.dados.regra = REGRA_E
	dono.mergulhar()
	dono.recolher()
	dono.bramiu.connect(func() -> void: _dizer("bramiu", "Pare de mexer! Ele sente o flutuador.", 3.5))
	predadores.append(dono)

func no_flutuador() -> bool:
	var p := davi.global_position
	return nivel_c > 2.0 and absf(p.x) < 6.0 and p.z < -43.4 and p.z > -46.0 and p.y > 2.6

# ---------- por onde os ligeiros passam ----------

func _fazer_grade() -> void:
	_grade_a.region = Rect2i(0, 0, 60, 56)
	_grade_a.cell_size = Vector2(0.5, 0.5)
	_grade_a.offset = CISTERNA.position + Vector2(0.25, 0.25)
	_grade_a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grade_a.update()
	var f := SphereShape3D.new()
	f.radius = 0.42
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.collision_mask = 1
	q.exclude = [davi.get_rid()]
	for b: AnimatableBody3D in _flutua:
		q.exclude = q.exclude + [b.get_rid()]
	var e := get_world_3d().direct_space_state
	for i in 60:
		for j in 56:
			var c := Vector2i(i, j)
			var p := _grade_a.get_point_position(c)
			q.transform.origin = Vector3(p.x, 0.75, p.y)
			_grade_a.set_point_solid(c, POCO.grow(0.7).has_point(p) or absf(p.x) < 6.4 and p.y < -43.0 or not CISTERNA.grow(-0.4).has_point(p) or not e.intersect_shape(q, 1).is_empty())
	_pronto = true

func _livre_em(q: Vector2) -> Vector2i:
	var c := Vector2i(floori((q.x + 15.0) / 0.5), floori((q.y + 46.0) / 0.5))
	for r in 9:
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
	return c.clamp(Vector2i.ZERO, Vector2i(59, 55))

func _rota(b: Vulto, p: Vector3) -> Array:
	if not _pronto:
		return []
	var r := []
	for q: Vector2 in _grade_a.get_point_path(_livre_em(Vector2(b.global_position.x, b.global_position.z)), _livre_em(Vector2(p.x, p.z)), true):
		r.append(_em(q))
	if r.size() > 1:
		r.pop_front()
	return r

# ---------- as valvulas ----------

func _girar(i: int) -> void:
	valvulas[i].progresso = 0.0
	davi._tocar(Kit.som("che_valvula"), -2, 1.0)
	create_tween().tween_property(valvulas[i].get_meta("roda"), "rotation:z", 9.0, 1.4).as_relative()
	var s := passo()
	if i == 0 and s == 1:
		Missoes.avancar(MISSAO, 1)
		_alvo_g = 0.04
		abrigar(Vector2(-6.0, -1.0))
		legenda.emit("A água desce. A grade não chega ao chão.", 4.5)
	elif i == 1 and s == 3:
		Missoes.avancar(MISSAO, 3)
		_alvo_c = CHEIO
		abrigar(Vector2(-18.0, -29.0))
		legenda.emit("A cisterna está enchendo. Os ligeiros correm para o cano.", 5.0)
		for b in bichos:
			if b.visible and b != _na_boca:
				_ir_embora(b)
	elif i == 2 and s == 6:
		Missoes.avancar(MISSAO, 6)
		_alvo_c = VAZIA
		abrigar(Vector2(18.0, -41.0))
		_do_cano()
	acertar()

## Jurandir esta morto na cadeira. A voz dele vem do cano.
func _do_cano() -> void:
	var esta := _cena
	legenda.emit("A água desce. Ele volta para o poço.", 4.0)
	await _esperar(4.6)
	if esta != _cena or not is_inside_tree() or passo() != 7:
		return
	_radio.stream = Kit.som("che_6")
	_radio.play()
	legenda.emit("[cano] — Nair? Você ainda está aí?", 3.6)
	await _esperar(4.2)
	if esta == _cena and is_inside_tree() and passo() == 7:
		legenda.emit("DAVI — Se a voz vier do cano, não responda.", 4.0)

func _ouvir() -> void:
	if passo() != 5 or eventos.has("fita"):
		return
	eventos["fita"] = true
	fita.ativo = false
	davi._tocar(Kit.som("clique"), -6, 0.9)
	var esta := _cena
	for q: Array in [["che_1", "[fita] — Jurandir, da drenagem. A represa abriu as comportas de novo. Ninguém mandou."],
			["che_2", "[fita] — Vazia, os ligeiros descem. Cheia, o grande sobe. Não tem hora boa para passar."],
			["che_3", "[fita] — Ontem a Nair me chamou do fundo do cano. Pelo nome."],
			["che_4", "[fita] — A Nair estava do meu lado. Ela também ouviu."],
			["che_5", "[fita] — Se a voz vier do cano, não respondam."]]:
		_radio.stream = Kit.som(q[0])
		_radio.play()
		var s := _radio.stream.get_length()
		legenda.emit(q[1], s + 0.4)
		await _esperar(s + 0.6)
		if esta != _cena or not is_inside_tree():
			eventos.erase("fita")
			return
	eventos.erase("fita")
	Missoes.avancar(MISSAO, 5)
	acertar()

func _abrir_norte() -> void:
	manivela.progresso = 0.0
	if passo() != 7:
		return
	Missoes.avancar(MISSAO, 7)
	for b in bichos:                                 # eles ouvem a agua antes dele
		if b.visible and b != _na_boca:
			_ir_embora(b)
	mover("norte", true, 1.6)
	davi._tocar(Kit.som("che_comporta"), -4, 0.8)
	abrigar(Vector2(10.5, -48.4))
	fuga = -3.0                                      # da tempo de passar antes de a agua chegar
	frente = -10.0
	acertar()
	davi._tocar(Kit.som("sirene_longe"), -4, 1.0)
	davi.cam.tremor = 0.7
	legenda.emit("A represa abriu inteira. Corra!", 4.0)

func _soltar_meio() -> void:
	trava.progresso = 0.0
	if passo() != 8 or aberta("meio") == false:
		return
	mover("meio", false, 0.35)
	eventos["fechou"] = true
	davi._tocar(Kit.som("che_comporta"), 2, 1.0)
	davi.cam.tremor = 0.8
	acertar()
	_dizer("fechou", "Ela não segura muito. Continue!", 3.5)

# ---------- estado ----------

func repor() -> void:
	_cena += 1
	_saiu = false
	_bateu = 0
	fechada = -1.0
	eventos.erase("fita")
	eventos.erase("fechou")
	eventos.erase("rompeu")
	eventos.erase("levado")
	eventos.erase("desceram")
	davi.set_physics_process(true)
	davi.controle = true
	var s := passo()
	_alvo_g = 1.34 if s <= 1 else 0.04
	nivel_g = _alvo_g
	_alvo_c = CHEIO if s in [4, 5, 6] else VAZIA
	nivel_c = _alvo_c
	fuga = -3.0 if s == 8 else -1.0
	frente = -10.0
	mover("sul", s < 4)
	mover("norte", s >= 8)
	mover("meio", true)
	_na_boca = null
	_poco_t = 0.0
	_poco_folga = 2.0
	_poco_bote = -1.0
	_poco_quem = null
	_onda.visible = false
	for i in 2:
		_por_bicho(i, s in [3, 7])
	_modo_do_dono()
	_mostrar_agua()
	acertar()

func _por_bicho(i: int, sim: bool) -> void:
	var b := bichos[i]
	b._acao += 1
	b.ocupado = false
	b.parar()
	for k: Array in [["viu", 0.0], ["rota", []], ["isca", false], ["perdeu", 0.0], ["volta", 0.0], ["sai", false], ["espera", 1.0 + i * 1.6]]:
		b.set_meta(k[0], k[1])
	b.visible = sim
	b.colocar(_em([Vector2(9.0, -21.0), Vector2(-12.6, -35.0)][i] if passo() == 3 else [Vector2(-10.8, -21.0), Vector2(-11.4, -41.6)][i]))
	_mudar(b, RONDA)

func _modo_do_dono() -> void:
	dono._acao += 1
	dono.ocupado = false
	dono.recolher()
	dono.agua = nivel_c
	dono.colocar(Vector3(0, altura(0, -32), -32))
	if passo() in [4, 5, 6]:
		dono.set_physics_process(true)
		dono.ativar(Vector3(0, 0, -30))
	else:                                            # preso no poco: quem o move e _poco()
		dono.nadando = true
		dono.set_physics_process(false)
		dono.visible = passo() in [3, 7]
		dono.anim.play("Nadar")
		dono.global_position.y = -4.4
		dono.reset_physics_interpolation()

func acertar() -> void:
	var s := passo()
	valvulas[0].ativo = s == 1
	valvulas[1].ativo = s == 3
	valvulas[2].ativo = s == 6
	fita.ativo = s == 5 and not eventos.has("fita")
	manivela.ativo = s == 7
	trava.ativo = s == 8 and aberta("meio")

func em_perigo() -> bool:
	return passo() == 8 and not _saiu or dono.ativo and dono.estado in [Predador.ALERTA, Predador.ATAQUE] or bichos.any(func(b: Vulto) -> bool: return b.visible and b.get_meta("modo", RONDA) == CACA)

func levando() -> Array:
	var s := passo()
	if s in [3, 7]:
		return [tr("Cisterna vazia: eles andam no fundo")]
	if s in [4, 5, 6]:
		return [tr("Cisterna cheia: ele nada por tudo")]
	return []

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	var p := davi.global_position
	match passo():
		1:
			if p.z > 0.5 and p.x > -3:
				return Vector2(-2.6, -1.0)
			return VALVULAS[0]
		2: return Vector2(0, GRADE_Z)
		3:
			if p.x < -15:
				return VALVULAS[1]
			return Vector2(-15, -40) if p.z < -18 else Vector2(0, -18)
		4:
			if p.x < -15:
				return Vector2(-15, -29.5)
			if p.x < -6:
				return Vector2(-6, -44.75)
			return Vector2(6, -44.75) if p.x < 5.5 else Vector2(16, -41)
		5: return Vector2(17.9, -44.2)
		6: return VALVULAS[2]
		7:
			if p.y > 2.6:
				return Vector2(15, -41) if p.x > 15 else Vector2(13.65, -36)
			return Vector2(8.1, -45.3)
		8:
			if p.z > MEIO_Z:
				return Vector2(10.5, MEIO_Z)
			if trava.ativo and p.x > 7 and p.z > -70:
				return Vector2(12.6, MEIO_Z - 1.5)
			if p.z > -72 and p.x > 7:
				return Vector2(10.5, -75)
			return Vector2(-15, -75) if p.x > -12 else Vector2(-15, -101)
	return Vector2.INF

# ---------- os ligeiros ----------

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

func _foge(b: Vulto) -> void:
	var q: Vector2 = RONDAS[0]
	for k: Vector2 in RONDAS:
		if _em(k).distance_to(davi.global_position) > _em(q).distance_to(davi.global_position):
			q = k
	b._acao += 1
	b.ocupado = false
	b.set_meta("rota", _rota(b, _em(q)))
	b.set_meta("viu", 0.0)
	_mudar(b, FOGE)
	b.falar("rosnado", -4)

## A agua sobe: eles voltam para o cano.
func _ir_embora(b: Vulto) -> void:
	b._acao += 1
	b.ocupado = false
	b.set_meta("sai", true)
	b.set_meta("rota", _rota(b, _em(CANO)))
	b.set_meta("viu", 0.0)
	_mudar(b, FOGE)
	b.falar("grito", 0)

func _escutar(p: Vector3, alcance: float, isca: bool) -> void:
	if passo() not in [3, 7] or not _pronto or _alvo_c > 0 or not CISTERNA.grow(1.0).has_point(Vector2(p.x, p.z)) and not isca:
		return
	for b in bichos:
		var m: int = b.get_meta("modo", RONDA)
		if not b.visible or b == _na_boca or m in [FOGE, CACA] or b.distancia(p) > alcance * (1.0 if isca else 1.2) or not isca and alcance < 5.5 or m == OUVIR and b.get_meta("isca") and not isca:
			continue
		var r := _rota(b, p)
		if r.is_empty():
			continue
		if m != OUVIR:
			b.falar("chiado", -4)
		b.set_meta("rota", r)
		b.set_meta("isca", isca)
		_mudar(b, OUVIR)

func _limpo(b: Vulto, p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(b.global_position + Vector3.UP * 1.1 + b.frente() * 0.2, p, 1)
	q.exclude = [davi.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _ve(b: Vulto) -> bool:
	var p := davi.global_position
	if davi.morto or p.y > 1.6 or not CISTERNA.has_point(Vector2(p.x, p.z)):
		return false
	var d := b.distancia(p)
	var f := b.frente().dot(((p - b.global_position) * Vector3(1, 0, 1)).normalized())
	var ate := 13.0 if davi.lanterna() else 4.4 if davi.mov.agachado else 9.5
	if d > ate or f < 0.3 and d > 1.3:
		return false
	return _limpo(b, p + Vector3.UP * (0.45 if davi.mov.agachado else 1.35))

func _bicho(b: Vulto, dt: float) -> void:
	var m: int = b.get_meta("modo")
	var t: float = b.get_meta("t") + dt
	b.set_meta("t", t)
	var p := davi.global_position
	var ve := _ve(b)
	var ganho := 1.3 if davi.lanterna() else 0.7 if davi.mov.agachado else 1.0
	var viu := clampf(float(b.get_meta("viu")) + (dt * ganho * Nivel.sente() if ve else -dt * 0.4), 0.0, 1.0)
	b.set_meta("viu", viu)
	match m:
		RONDA:
			if viu >= 0.75:
				_ataca(b)
			elif _seguir(b, 1.2) and not b.ocupado:
				var e: float = b.get_meta("espera") - dt
				b.set_meta("espera", e)
				if e < 0:
					b.set_meta("espera", _rng.randf_range(1.4, 3.6))
					b.set_meta("rota", _rota(b, _em(RONDAS.pick_random())))
		OUVIR:
			if viu >= 0.75:
				_ataca(b)
			elif _seguir(b, 3.4 if b.get_meta("isca") else 2.1) and t > (6.0 if b.get_meta("isca") else 3.5):
				b.set_meta("isca", false)
				_mudar(b, RONDA)
		CACA:
			var perdeu: float = 0.0 if ve else float(b.get_meta("perdeu")) + dt
			b.set_meta("perdeu", perdeu)
			if davi.morto or t > 16.0 or perdeu > 3.0:
				b.parar()
				b.set_meta("viu", 0.0)
				b.set_meta("rota", [])
				_mudar(b, RONDA)
				return
			if b.distancia(p) < 1.9 and ve:
				b.parar()
				b.agir("Golpe", "rosnado", 3)
				if not Nivel.paz():
					davi.ferir(Nivel.dano(1), b.global_position, REGRA_L)
				for o in bichos:                      # depois do golpe os dois recuam: da tempo de sumir de novo
					if o.visible and o != _na_boca:
						_foge(o)
				return
			if ve and fmod(t, 0.35) < dt or (b.get_meta("rota") as Array).is_empty():
				b.set_meta("rota", _rota(b, p))
			_seguir(b, 4.0 * Nivel.rapidez())
		FOGE:
			if _seguir(b, 4.6):
				if b.get_meta("sai"):
					b.visible = false
				elif t > 4.0:
					b.set_meta("viu", 0.0)
					_mudar(b, RONDA)

func _ataca(b: Vulto) -> void:
	_dizer("viram", "Ele viu você. Quebre a visão, ou faça ele passar na beira do poço.", 4.5)
	b.falar("grito", 4)
	b.set_meta("perdeu", 0.0)
	b.set_meta("rota", [])
	_mudar(b, CACA)

# ---------- o poco ----------

func _da_beira(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	return q.distance_to(q.clamp(POCO.position, POCO.end))

## Com a cisterna vazia ele so tem o poco. Quem corre perto da beira, seja quem for, e puxado.
func _poco(dt: float) -> void:
	if not dono.visible:
		return
	_poco_folga -= dt
	if _poco_bote >= 0:
		_bote(dt)
		return
	var quem: Node3D
	var menor := BOTE
	for b in bichos:
		if b.visible and b != _na_boca and b.vel > 2.0 and b.destino != Vector3.INF and _da_beira(b.global_position) < menor:
			menor = _da_beira(b.global_position)
			quem = b
	var p := davi.global_position
	var d := _da_beira(p)
	if not davi.morto and p.y < 1.6 and d < menor and CISTERNA.has_point(Vector2(p.x, p.z)) and (d < 0.9 or davi.mov.velocidade() > 0.4 and not davi.mov.agachado):
		quem = davi
	if _poco_folga > 0:
		quem = null
	if quem == null:
		_poco_t = maxf(0.0, _poco_t - dt)
	else:
		if _poco_t <= 0:
			dono.falar("mergulho", -2)
			onda(dono.global_position + dono.frente() * 3.0, 1.4)
		if quem == davi:
			_dizer("poco", "A água do poço mexeu. Saia da beira!", 3.5)
		_poco_t += dt
		_poco_quem = quem
	var sobe := _poco_t > 0.15 and quem != null
	dono.global_position.y = lerpf(dono.global_position.y, -1.5 if sobe else -4.4, 1.0 - exp(-(3.4 if sobe else 1.4) * dt))
	dono.global_position = dono.global_position.move_toward(Vector3(0, dono.global_position.y, -32), dt * 2.0)
	if quem != null:
		var v := quem.global_position - dono.global_position
		dono.rotation.y = rotate_toward(dono.rotation.y, atan2(-v.x, -v.z), dt * 3.2)
	elif _t - floorf(_t / 9.0) * 9.0 < 4.0:
		dono.rotation.y += dt * 0.16
	if quem != null and _poco_t > (0.85 if quem != davi else 1.25 / Nivel.rapidez()):
		_poco_bote = 0.0
		_poco_de = dono.global_position
		dono.agir("Golpe", "bramido", 8)
		davi.cam.tremor = maxf(davi.cam.tremor, 0.6)

func _bote(dt: float) -> void:
	var antes := _poco_bote
	_poco_bote += dt
	var q := _poco_quem.global_position
	var v := ((q - _poco_de) * Vector3(1, 0, 1))
	var vai := _poco_de + v.normalized() * clampf(v.length() - 4.3, 0.0, 5.2)
	var k := smoothstep(0.0, 0.42, _poco_bote) * (1.0 - smoothstep(1.1, 2.3, _poco_bote))
	dono.global_position = Vector3(lerpf(_poco_de.x, vai.x, k), lerpf(-3.0, -1.0, k), lerpf(_poco_de.z, vai.z, k))
	if v.length() > 0.5 and _poco_bote < 0.42:
		dono.rotation.y = rotate_toward(dono.rotation.y, atan2(-v.x, -v.z), dt * 5.0)
	if antes < 0.42 and _poco_bote >= 0.42 and _da_beira(q) < BOTE + 0.4:
		if _poco_quem == davi:
			if not Nivel.paz():
				davi.ferir(Nivel.dano(2), dono.global_position, REGRA_P)
		else:
			_na_boca = _poco_quem as Vulto
			_na_boca._acao += 1
			_na_boca.parar()
			_na_boca.set_physics_process(false)
			_na_boca.falar("grito", 8)
			Restos.rastro(self, [Vector2(q.x, q.z), Vector2(q.x, q.z).move_toward(POCO.get_center(), 1.4)], altura, 1.0, 0.5)
			eventos["comeu"] = eventos.get("comeu", 0) + 1
			_dizer("comeu", "O poço também não perdoa eles.", 4.5)
	if _na_boca:
		var osso: Node3D = dono._osso if dono._osso else Kit.no_osso(dono, "mandibula")
		dono._osso = osso
		_na_boca.global_position = osso.global_position + dono.frente() * 0.7 - Vector3.UP * 0.7
		_na_boca.rotation.z = lerpf(_na_boca.rotation.z, 1.2, dt * 5.0)
	if _poco_bote > 2.5:
		_poco_bote = -1.0
		_poco_t = 0.0
		_poco_folga = 3.0
		onda(dono.global_position, 1.8)
		dono.falar("mergulho", 2)
		if _na_boca:
			_na_boca.visible = false
			_na_boca.rotation = Vector3.ZERO
			_na_boca.set_physics_process(true)
			_na_boca.set_meta("volta", 28.0)
			_na_boca = null
		dono.anim.play("Nadar", 0.4)

# ---------- a corrida ----------

func _no_caminho(s: float) -> Vector3:
	if s < 29.0:
		return Vector3(10.5, 0, -46.0 - s)
	if s < 54.5:
		return Vector3(10.5 - (s - 29.0), 0, -75)
	return Vector3(-15, 0, -75 - (s - 54.5))

func _correr(dt: float) -> void:
	fuga += dt
	var p := davi.global_position
	var eu := _caminho(Vector2(p.x, p.z))
	if fuga < 0:
		return
	if not _onda.visible:
		_onda.visible = true
		_som_onda.play()
	var v := 5.5 * Nivel.rapidez()
	var trava_em := -46.0 - MEIO_Z - 1.6
	if not aberta("meio") and fechada < 9.0:
		if frente >= trava_em:
			frente = trava_em
			fechada = maxf(fechada, 0.0) + dt
			if _bateu < 3 and fechada > 1.6 + _bateu * 2.6:
				_bateu += 1
				davi._tocar(Kit.som("batida_aco"), 4, 0.6)
				davi.cam.tremor = maxf(davi.cam.tremor, 0.9)
				(_comportas.meio as Node3D).rotation.x = -0.05 * _bateu
				if _bateu == 1:
					legenda.emit("Ele veio com a água. Está batendo na comporta.", 4.0)
			if fechada >= 9.0:
				var c: AnimatableBody3D = _comportas.meio
				c.collision_layer = 0
				create_tween().tween_property(c, "rotation:x", -1.5, 0.35)
				create_tween().tween_property(c, "position:y", 0.4, 0.35)
				davi._tocar(Kit.som("che_comporta"), 6, 0.7)
				davi.cam.tremor = 1.2
				eventos["rompeu"] = true
			v = 0.0
		else:
			v = minf(v, (trava_em - frente) / maxf(dt, 0.001))
	if not eventos.has("fechou") and frente > trava_em:      # sem a comporta para frear, ela vem inteira
		v *= 1.35
	frente += v * dt
	if Nivel.paz():
		frente = minf(frente, maxf(eu - 3.0, -10.0))
	frente = minf(frente, 74.0)
	var onde := _no_caminho(frente)
	var de := _no_caminho(frente - 1.0)
	_onda.position = onde + Vector3.UP * (0.10 * sin(fuga * 7.0))
	var dir := onde - de
	_onda.rotation.y = lerp_angle(_onda.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-6.0 * dt))
	# a vela dele corta a agua atras da onda
	if eventos.has("rompeu"):
		dono.visible = true
		var s := frente - 5.4
		var q := _no_caminho(s)
		dono.global_position = Vector3(q.x, -1.75 + 0.15 * sin(fuga * 3.0), q.z)
		var a := _no_caminho(s + 2.0) - q
		dono.rotation.y = lerp_angle(dono.rotation.y, atan2(-a.x, -a.z), 1.0 - exp(-5.0 * dt))
		if dono.anim.current_animation != "Andar" and not dono.ocupado:
			dono.anim.play("Andar", 0.3)
			dono.anim.speed_scale = 1.8
	if not davi.morto and eu < frente - 0.4 and p.y < 2.0 and not Nivel.paz():
		eventos["levado"] = true
		davi.ferir(3, onde, REGRA_F)

func _sair() -> void:
	_saiu = true
	var esta := _cena
	if not Missoes.avancar(MISSAO, 8):
		return
	Missoes.achar("nuvens")
	acertar()
	_som_onda.volume_db = -10
	dono.visible = true
	dono.global_position = Vector3(-15, -1.2, -88.5)
	dono.rotation.y = 0.0
	dono.agir("Rugir", "bramido", 10)
	davi.cam.tremor = 1.0
	legenda.emit("A água parou na escada. Ele não sobe.", 4.0)
	await _esperar(3.4)
	if esta != _cena or not is_inside_tree():
		return
	relampago(1.0)
	await _esperar(1.0)
	if esta != _cena or not is_inside_tree():
		return
	legenda.emit("A água não vem da chuva. A represa está aberta.", 5.0)
	await _esperar(5.4)
	if esta == _cena and is_inside_tree():
		davi._tocar(Kit.som("radio_lia"), -8, 1)
		legenda.emit("O rádio volta a chiar. A voz ainda vem do alto da montanha.", 5.0)
	await _esperar(5.4)
	if esta == _cena and is_inside_tree():
		Mochila.guardar()
		terminou.emit()

# ---------- quadro a quadro ----------

func relampago(k := 1.0) -> void:
	_clarao = k
	_trovao = _rng.randf_range(0.5, 1.8)

func _tempestade(dt: float, p: Vector3) -> void:
	var fora := p.z > 13.0 or p.z < -99.0
	_chuva.global_position = Vector3(p.x, p.y + 9.0, p.z) if fora else Vector3(0, 10, 28) if p.z > -40 else Vector3(-15, 12, -114)
	_volta_raio -= dt
	if _volta_raio < 0:
		_volta_raio = _rng.randf_range(7, 16)
		relampago(_rng.randf_range(0.6, 1.0))
	_clarao = maxf(0.0, _clarao - dt * 1.5)
	var pisca := _clarao * (0.35 + 0.65 * absf(sin(_clarao * 21.0)))
	_raio.light_energy = pisca * 3.2 if fora or p.z > 0 else 0.0
	_amb.background_color = Color(0.030, 0.042, 0.052).lerp(Color(0.30, 0.38, 0.46), pisca * 0.5 * (1.0 if fora else 0.0))
	_amb.fog_light_color = Color(0.030, 0.044, 0.052).lerp(Color(0.16, 0.21, 0.26), pisca * 0.5 * (1.0 if fora else 0.0))
	_queda.set_shader_parameter("clarao", pisca)
	if _trovao > 0:
		_trovao -= dt
		if _trovao <= 0:
			davi._tocar(Kit.som("che_trovao"), -4 if fora else -15, _rng.randf_range(0.85, 1.1))
	_som_agua.volume_db = lerpf(_som_agua.volume_db, -13.0 if fora else -12.0 if absf(nivel_c - _alvo_c) > 0.05 or absf(nivel_g - _alvo_g) > 0.05 else -23.0, 1.0 - exp(-2.0 * dt))

func _mostrar_agua() -> void:
	_planos.g.position.y = nivel_g
	_planos.f.position.y = nivel_g
	_planos.c.position.y = nivel_c
	_planos.b.position.y = nivel_c
	for i in 4:
		var y := maxf(0.6, nivel_c + 0.6)
		_flutua[i].position.y = y
		(_flutua[i].get_node("Tabuas") as Node3D).position.y = (0.025 * sin(_t * 1.4 + i * 1.3) - 0.02) if nivel_c > 0.2 else 0.0
	for k: Array in [["n1", 7.5, 0.0, 32.0], ["n2", 0.0, 32.0, 57.5], ["n3", 0.0, 57.5, 79.5]]:
		var m: MeshInstance3D = _planos[k[0]]
		m.visible = fuga >= 0 and frente > k[2]
		if not m.visible:
			continue
		var f := clampf((frente - k[2]) / (k[3] - k[2]), 0.02, 1.0)
		match k[0]:
			"n1":
				m.scale.z = f
				m.position.z = -46.0 - 16.0 * f
			"n2":
				m.scale.x = f
				m.position.x = 7.5 - 12.75 * f
			"n3":
				m.scale.z = f
				m.position.z = -78.0 - 11.0 * f

## A agua funda leva: ferido e de volta ao seco mais perto.
func _levar(p: Vector3) -> void:
	davi._tocar(Kit.som("mergulho"), 0, 1.0)
	davi.ferir(1, p + Vector3(0, 0, 1), REGRA_A)
	if davi.morto:
		return
	var s := passo()
	var q := Vector3(0, 0.05, -20.6)
	if s in [4, 5, 6]:
		q = Vector3(-10.0, CIMA + 0.05, -44.75) if p.x < 0 else Vector3(9.0, CIMA + 0.05, -44.75)
		if p.x < -15:
			q = Vector3(-18, CIMA + 0.05, -29.2)
	elif s in [3, 7]:
		q = Vector3(clampf(p.x * 1.6, -11, 11), 0.05, -21.5 if p.z > -32 else -41.8)
	davi.global_position = q
	davi.mov.vel = Vector2.ZERO
	davi.reset_physics_interpolation()
	eventos["levou"] = eventos.get("levou", 0) + 1

func _physics_process(dt: float) -> void:
	_t += dt
	_lago_mat.set_shader_parameter("agora", Time.get_ticks_msec() / 1000.0)
	var p := davi.global_position
	var s := passo()
	_tempestade(dt, p)
	nivel_g = move_toward(nivel_g, _alvo_g, dt * 0.45)
	nivel_c = move_toward(nivel_c, _alvo_c, dt * 0.62)
	_mostrar_agua()
	for q: Ponto in valvulas + [manivela, trava]:
		if q.progresso > 0:
			(q.get_meta("roda") as Node3D).rotation.z += dt * 2.2
	davi.agua = maxf(0.0, nivel(p.x, p.z) - p.y) if p.z < 42.0 and p.z > -100.0 else 0.0
	if davi.agua > 0.05 and davi.mov.deu_passo:
		onda(p, 0.25 if davi.mov.agachado else 0.8)
	if not _pronto or _saiu:
		return
	if davi.agua > 1.75 and s != 8 and not davi.morto:
		_levar(p)
		return
	if dono.ativo:
		dono.agua = nivel_c
	match s:
		1:
			if _t > 1.5:
				_dizer("chuva", "O caminho para a montanha é por baixo, pela drenagem.", 5.0)
			if p.z < 4:
				_dizer("grade", "A grade está debaixo d'água. Tem uma porta à esquerda.", 5.0)
		2:
			if p.z < GRADE_Z - 1.2:
				Missoes.avancar(MISSAO, 2)
				abrigar(Vector2(0, -12.6))
				for i in 2:
					_por_bicho(i, true)
				_modo_do_dono()
				acertar()
		3:
			if p.z < -19.0 and aberta("sul") and not davi.morto:
				mover("sul", false, 0.5)
				davi._tocar(Kit.som("che_comporta"), -2, 1.0)
				davi.cam.tremor = 0.5
				legenda.emit("A comporta desceu atrás de você.", 3.5)
			if p.x < -15.4 and p.y > 2.6:
				_dizer("casa", "Eles não cabem na porta. Aqui em cima a água não chega.", 4.5)
		4:
			if p.x < -6.5 and p.x > -15 and nivel_c > 2.3:
				_dizer("vela", "Ele saiu do poço. Nos flutuadores, só agachado.", 5.0)
			if p.x > 15.6 and p.y > 2.6:
				Missoes.avancar(MISSAO, 4)
				abrigar(Vector2(17.0, -41.0))
				acertar()
				legenda.emit("Dois na mesa. Ninguém os atacou.", 4.5)
		7:
			if nivel_c <= _alvo_c + 0.01 and not eventos.has("desceram"):
				eventos["desceram"] = true
				_modo_do_dono()
				for i in 2:
					_por_bicho(i, true)
			if p.x < 14.6 and eventos.has("desceram") and not eventos.has("mostrou"):      # de cima ele ve um dos ligeiros passar perto demais
				eventos["mostrou"] = true
				var b := bichos[1]
				b.colocar(_em(Vector2(-10.5, -41.4)))
				b.set_meta("rota", [_em(Vector2(-3.0, -39.6)), _em(Vector2(4.0, -39.4)), _em(Vector2(7.6, -42.0))])
				b.set_meta("isca", true)
				_mudar(b, OUVIR)
				_poco_folga = 0.0
		8:
			_correr(dt)
			if p.z < -101.2 and not davi.morto:
				_sair()
				return
	if s == 8 and frente > 0:
		for b in bichos:
			b.visible = false
	if (s in [3, 7] or s == 8 and frente <= 0) and nivel_c < 0.4 or s == 4 and nivel_c < 1.2:
		for b in bichos:
			if b.visible and b != _na_boca:
				_bicho(b, dt)
			elif not b.visible and s in [3, 7] and _alvo_c < 0 and float(b.get_meta("volta")) > 0:
				b.set_meta("volta", float(b.get_meta("volta")) - dt)
				if float(b.get_meta("volta")) <= 0 and _em(CANO).distance_to(p) > 9:      # desce outro pelo cano
					var i := bichos.find(b)
					_por_bicho(i, true)
					b.colocar(_em(CANO), _em(Vector2(9, -24)))
					b.falar("chiado", -2)
	elif s in [4, 5, 6]:
		for b in bichos:
			b.visible = false
	if s in [3, 7] and not dono.ativo:
		_poco(dt)
	var perto := INF
	for b in bichos:
		if b.visible:
			perto = minf(perto, b.distancia(p))
	if dono.ativo and dono.estado != Predador.ROTINA and no_flutuador():
		perto = minf(perto, dono.distancia(p) * 0.6)
	if s == 8 and fuga > 0:
		var falta := _caminho(Vector2(p.x, p.z)) - frente
		perto = minf(perto, falta * 0.6)
		_som_onda.volume_db = lerpf(4.0, -22.0, clampf(falta / 34.0, 0.0, 1.0))
		davi.cam.tremor = maxf(davi.cam.tremor, 0.35 * (1.0 - clampf(falta / 12.0, 0.0, 1.0)))
	_bate -= dt
	if perto < 9 and _bate < 0 and not davi.morto and p.z < -17:
		_bate = lerpf(0.45, 1.2, clampf(perto / 9.0, 0, 1))
		_coracao.volume_db = lerpf(-6, -20, clampf(perto / 9.0, 0, 1))
		_coracao.play()

## A planta da drenagem.
func folha() -> Dictionary:
	return {"area": Rect2(-34, -112, 68, 152), "ruas": [Rect2(-6, 14, 12, 28), Rect2(-3, -18, 6, 32), Rect2(-9, -4, 6, 6), CISTERNA, BOMBAS, MEDIDORES, Rect2(7.5, -78, 6, 32), Rect2(-18, -78, 25.5, 6), Rect2(-18, -101, 6, 23)],
		"agua": [[Vector2(-7, -32), Vector2(7, -32)]], "marcas": [["GALERIA 4", Vector2(0, 6)], ["POÇO", Vector2(0, -32)], ["BOMBAS", Vector2(-18.5, -35)], ["MEDIDORES", Vector2(18.5, -41)]], "saidas": [["Montanha", Vector2(-15, -106)]]}
