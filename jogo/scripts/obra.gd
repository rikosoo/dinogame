class_name Obra
extends Bairro
## Pecas de concreto e ferro das obras da represa: lajes, escadas, canos, volantes e comportas.
## A drenagem (Cheia) e a casa de forca (Represa) herdam daqui.

const TETO_G := 4.4

var _comportas := {}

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
