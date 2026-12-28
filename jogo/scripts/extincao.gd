class_name Extincao
extends Passagem
## Missao Protocolo de Extincao: a mata em volta da cabana de Lia pega fogo, e um T. rex caca no meio dele.
## A fumaca esconde o jogador, mas tira o ar. Duas barreiras de fogo se abrem com a agua dos registros; a terceira
## so apaga quando ele derruba a caixa-d'agua. A Genesis mandava queimar tudo se ninguem respondesse a noite, e
## quem respondia era a torre que Davi desligou.

const MISSAO := "extincao"
const COMECO := Vector2(0, 88)
const BARREIRAS := [40.0, -22.0, -84.0]              # z de cada linha de fogo
const VAO := 5.0                                     # meia largura da passagem que a agua abre
const REGISTROS := [Vector2(-17, 47), Vector2(22, -6)]
const TORRE := Vector2(3, -72)
const SINO := Vector2(0.4, -69.4)
const PORTA := -124.0
const BUNKER := Rect2(-5, -137, 10, 13)
const LARGO := 32.0                                  # ate onde se anda para os lados
const TETO := 3.4
## [centro, raio] de cada banco de fumaca. Eles andam devagar com o vento.
const FUMACA := [[Vector2(5, 67), 5.5], [Vector2(-7, 28), 6.0], [Vector2(8, 12), 6.0], [Vector2(18, 0), 5.0], [Vector2(-15, 4), 7.0], [Vector2(3, -11), 6.0], [Vector2(-12, -58), 7.0], [Vector2(15, -62), 6.5], [Vector2(-9, -74), 6.0], [Vector2(-7, -100), 6.0]]
const RONDA_B := [[-18, 20], [12, 27], [25, 10], [9, -7], [-21, -9]]
const RONDA_C := [[-22, -72], [4, -77], [24, -70], [22, -49], [-20, -49]]
const REGRA_R := "Na fumaça ele não vê você.\nVá de um banco de fumaça a outro, e respire no caminho."
const REGRA_F := "A fumaça esconde, mas sufoca.\nAbaixado, o ar dura mais."
const REGRA_C := "Fogo queima antes de encostar.\nA água dos registros abre a passagem."
const REGRA_T := "Quando a árvore estalar, saia de baixo."

## O T. rex do incendio: a fumaca o cega, e o fogo o prende num pedaco da mata.
class Fera extends Cacador:
	var na_fumaca := Callable()
	var zona := Rect2(-28, -16, 56, 48)

	func limitar(p: Vector3) -> Vector3:
		return Vector3(clampf(p.x, zona.position.x, zona.end.x), p.y, clampf(p.z, zona.position.y, zona.end.y))

	func _linha_livre(p: Vector3) -> bool:
		if distancia(p) > 4.5 and na_fumaca.is_valid() and na_fumaca.call(p):
			return false
		return super(p)

var rex: Fera
var registros: Array[Ponto] = []
var sino: Ponto
var tranca: Ponto
var fita: Ponto
var painel: Ponto
var ar := 1.0
var barreiras: Array[Dictionary] = []                # {z, vao, forca, alvo, corpo, luz, jato}
var bancos: Array[Dictionary] = []                   # {no, base, raio, forca}
var caida := false                                   # a caixa-d'agua
var _tosses := 0
var _tosse_t := 0.0
var _quente := 0.0
var _apagando := false
var _fogo := 1.0
var _ruido_t: NoiseTexture2D
var _chamas_m: ShaderMaterial
var _fumaca_m: ShaderMaterial
var _chao_m: ShaderMaterial
var _ceu_m: ShaderMaterial
var _luzes: Array[OmniLight3D] = []
var _torre: Node3D
var _agua: GPUParticles3D
var _folha: AnimatableBody3D
var _porta_y := 0.0
var _arvores: Array[Dictionary] = []                 # as que caem: {no, z, giro, caiu, corpo, de, ate}
var _fuga: Array[Vulto] = []
var _faiscas: GPUParticles3D
var _cinza: GPUParticles3D
var _vermelhas: Array[OmniLight3D] = []
var _tela: Label3D
var _radio: AudioStreamPlayer
var _alto: AudioStreamPlayer3D
var _som_fogo: AudioStreamPlayer
var _coracao: AudioStreamPlayer
var _bate := 0.0
var _acorda := -1.0                                  # quanto falta para ele se levantar depois da caixa
var _chamado := false                                # ja vem para o sino
var _batidas := 0
var _bate_porta := 0.0
var _r := FastNoiseLite.new()

func passo() -> int:
	return Missoes.passo[MISSAO]

func _alt(x: float, z: float) -> float:
	var h := _r.get_noise_2d(x, z) * 2.4 * smoothstep(5.0, 16.0, absf(x))
	h *= smoothstep(-108.0, -96.0, z)                 # em volta do abrigo e plano
	for q: Vector2 in REGISTROS + [TORRE]:
		h *= smoothstep(3.0, 8.0, Vector2(x, z).distance_to(q))
	return h + pow(maxf(0.0, absf(x) - LARGO - 2.0) / 10.0, 1.6) * 5.0

func piso(p: Vector3) -> Array:
	return ["Concreto", 0.9] if BUNKER.has_point(Vector2(p.x, p.z)) else ["Terra", 0.8]

func dentro(p: Vector3) -> bool:
	return BUNKER.has_point(Vector2(p.x, p.z))

func na_fumaca(p: Vector3) -> bool:
	for b in bancos:
		if b.forca > 0.5 and Vector2(b.no.position.x - p.x, b.no.position.z - p.z).length() < b.raio:
			return true
	return false

func _init() -> void:
	numero = 36
	missao = MISSAO
	seguro = COMECO

func _ready() -> void:
	meia = 78.0
	z_sul = 130.0
	z_norte = -190.0
	_rng.seed = 36
	_r.seed = 41
	_r.frequency = 0.03
	_ruido_t = NoiseTexture2D.new()
	_ruido_t.seamless = true
	_ruido_t.width = 256
	_ruido_t.height = 256
	_ruido_t.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.018
	fn.fractal_octaves = 4
	_ruido_t.noise = fn
	_chamas_m = _de("chama")
	_fumaca_m = _de("fumaca")
	_clarao()
	_chao_m = _de("chao_queimado")
	for q: Array in [["folhas", "folhico"], ["folhas_n", "folhico_n"], ["terra", "mato"], ["manchas", "manchas"]]:
		_chao_m.set_shader_parameter(q[0], load("res://texturas/%s.png" % q[1]))
	_malha_do_chao(_chao_m, func(x: float, z: float) -> Color:
		var perto := 0.0
		for b: float in BARREIRAS:
			perto = maxf(perto, 1.0 - smoothstep(2.0, 12.0, absf(z - b)))
		return Color(1.0 - smoothstep(1.8, 3.6, absf(x - _curva(z))), maxf(perto, smoothstep(24.0, 33.0, absf(x)) - 1.6 * smoothstep(36.0, 44.0, absf(x))), 0, 1))
	_montar_pecas()
	for q: Array in [[Vector3(-LARGO - 0.5, 10, -20), Vector3(1, 80, 240)], [Vector3(LARGO + 0.5, 10, -20), Vector3(1, 80, 240)], [Vector3(0, 10, 97), Vector3(80, 80, 1)], [Vector3(0, 10, -139), Vector3(80, 80, 1)]]:
		_parede(q[0], q[1]).collision_layer = 8
	_mata()
	for i in 3:
		_barreira(i)
	_ao_longe()
	_encanamento()
	_caixa_dagua()
	_abrigo_de_concreto()
	_restos()
	for q: Array in FUMACA:
		_banco(q[0], q[1])
	_criar_davi(seguro, 0)
	_no_ar_()
	for q: Array in [[Vector2(-3.6, -98), -1.0], [Vector2(6.4, -110), 1.0], [Vector2(9.0, 20), 1.0]]:
		_arvore_que_cai(q[0], q[1])
	rex = _novo("trex", _em(Vector2(-18, 20)), 1.0, Fera.new())
	rex.na_fumaca = na_fumaca
	rex.desviar = desviar
	rex.preparar(davi)
	l._luz(rex, Vector3(0, 3.4, -5.4), Color(1.0, 0.50, 0.22), 1.5, 8.0)      # o fogo no couro dele
	rex.dados = rex.dados.duplicate()
	rex.dados.regra = REGRA_R
	rex.dados.visao = 27.0
	rex.dados.olfato = 7.0                            # com tanta fumaca, o cheiro nao serve
	rex.dados.ataque = 5.4
	rex.recolher()
	predadores.append(rex)
	for i in 5:
		var v := _novo(["parasaurolophus", "parasaurolophus", "triceratops", "parasaurolophus", "deinonychus"][i], _em(Vector2(30, 60)), [1.0, 0.9, 0.9, 0.5, 1.0][i])
		v.visible = false
		v.solido(false)
		v.set_physics_process(false)
		_fuga.append(v)
	_radio = Kit.fonte(self, "", -3)
	_alto = Kit.fonte3d(self, 160, 10)
	_alto.position = _em(Vector2(-6.5, 60), 5.0)
	_coracao = Kit.fonte(self, "coracao", -20)
	_som_fogo = Kit.fonte(self, "ext_fogo_loop", -8)
	_som_fogo.play()
	Kit.fonte(self, "vento_loop", -16).play()
	Missoes.achar(MISSAO)
	Missoes.avancar(MISSAO, 0)
	if not Missoes.feita(MISSAO):
		Missoes.seguida = MISSAO
	repor()

# ---------- a luz e o ar ----------

func _de(nome: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/%s.gdshader" % nome)
	m.set_shader_parameter("ruido", _ruido_t)
	return m

func _clarao() -> void:
	var sol := DirectionalLight3D.new()               # o incendio do norte: contra ele tudo vira silhueta
	sol.light_color = Color(1.0, 0.54, 0.25)
	sol.light_energy = 1.25
	sol.light_volumetric_fog_energy = 0.5
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 90
	sol.shadow_blur = 1.8
	sol.look_at_from_position(Vector3(-0.32, 0.46, -1.0) * 40, Vector3.ZERO)
	add_child(sol)
	_ceu_m = _de("ceu_fogo")
	var c := Sky.new()
	c.sky_material = _ceu_m
	_amb.background_mode = Environment.BG_SKY
	_amb.sky = c
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.46, 0.40, 0.43)
	_amb.ambient_light_energy = 0.95
	_amb.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.tonemap_white = 1.7
	_amb.fog_enabled = true
	_amb.fog_light_color = Color(0.40, 0.185, 0.092)
	_amb.fog_density = 0.0105
	_amb.fog_sky_affect = 0.0
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_density = 0.010
	_amb.volumetric_fog_albedo = Color(0.82, 0.55, 0.40)
	_amb.volumetric_fog_emission = Color(0.040, 0.014, 0.006)
	_amb.volumetric_fog_length = 90
	_amb.volumetric_fog_sky_affect = 0.1
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.7
	_amb.glow_bloom = 0.06
	_amb.ssao_radius = 1.2
	_amb.ssao_intensity = 2.4
	_amb.adjustment_enabled = true
	_amb.adjustment_contrast = 1.10
	_amb.adjustment_saturation = 0.86
	var we := WorldEnvironment.new()
	we.environment = _amb
	add_child(we)
	_montanhas([[420.0, 80.0, 20.0]], Color(0.34, 0.12, 0.045), Color(0.05, 0.03, 0.028), 12)

## Brasas que sobem e cinza que cai, sempre em volta de quem anda.
func _no_ar_() -> void:
	_faiscas = _po(420, 5.0, Vector3(17, 4, 17), Color(1.0, 0.42, 0.08), 3.4, 0.035)
	var a := _faiscas.process_material as ParticleProcessMaterial
	a.gravity = Vector3(0.5, 0.45, 0.2)
	a.initial_velocity_min = 0.5
	a.initial_velocity_max = 1.9
	a.direction = Vector3(0.3, 1, 0.1)
	a.spread = 35
	a.turbulence_enabled = true
	a.turbulence_noise_strength = 1.2
	_cinza = _po(420, 7.0, Vector3(17, 5, 17), Color(0.42, 0.38, 0.35), 0.0, 0.040)
	var b := _cinza.process_material as ParticleProcessMaterial
	b.gravity = Vector3(0.10, -0.10, 0.05)
	b.initial_velocity_min = 0.3
	b.initial_velocity_max = 0.7
	b.direction = Vector3(0.6, -1, 0.2)
	b.spread = 40

func _po(n: int, dura: float, tam: Vector3, cor: Color, brilho: float, q: float) -> GPUParticles3D:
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
	add_child(g)
	return g

## Um punhado de linguas de fogo. lista: [posicao, largura, altura].
func _chamas(pai: Node3D, lista: Array, mat: ShaderMaterial) -> MultiMeshInstance3D:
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

func _tremula(p: Vector3, e: float, alcance: float, sombra := false) -> OmniLight3D:
	var z := l._luz(l, p, Color(1.0, 0.42, 0.13), e, alcance, sombra)
	z.set_meta("e", e)
	z.set_meta("f", _rng.randf() * 9.0)
	_luzes.append(z)
	return z

# ---------- a mata ----------

func _curva(z: float) -> float:
	return sin(z * 0.045) * 2.2 * smoothstep(100.0, 70.0, z) * smoothstep(-90.0, -60.0, z)

func _livre(p: Vector2, folga: float) -> bool:
	if absf(p.x - _curva(p.y)) < 3.4 + folga or p.distance_to(COMECO) < 7 or p.distance_to(TORRE) < 9 or p.distance_to(SINO) < 6 or BUNKER.grow(4.0).has_point(p):
		return false
	for q: Vector2 in REGISTROS:
		if p.distance_to(q) < 4.5:
			return false
	for q: Array in RONDA_B + RONDA_C:
		if p.distance_to(Vector2(q[0], q[1])) < 4.5:
			return false
	for z: float in BARREIRAS:
		if absf(p.y - z) < 3.5 or absf(p.y - z) < 11 and absf(p.x) < VAO + 1.0 + folga:
			return false
	return true

func _mata() -> void:
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var grupos := {"arvore1": [], "arvore2": [], "arvore3": []}
	var arde: Array = []
	for i in 620:
		var fora := i >= 150
		var p := Vector2(_rng.randf_range(-31, 31), _rng.randf_range(-118, 96)) if not fora else Vector2((1 if _rng.randf() < 0.5 else -1) * _rng.randf_range(33, 70), _rng.randf_range(-180, 124))
		if not fora and not _livre(p, 1.2):
			continue
		var e := _rng.randf_range(0.7, 1.25)
		grupos[["arvore1", "arvore2", "arvore3"][_rng.randi() % 3]].append(_tr(p.x, p.y, e, 0.2, 0.05))
		if not fora:
			_tronco_fisico(corpo, p.x, p.y, e)
		if _rng.randf() < (0.16 if not fora else 0.42) and p.y < 70:
			for k in 3:
				arde.append([_em(p, _rng.randf_range(0.0, 5.0)) + Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4)), _rng.randf_range(1.3, 2.6), _rng.randf_range(2.2, 4.6)])
	for nome: String in grupos:
		_espalhar(nome, grupos[nome], 0.0, true, Color(0.30, 0.22, 0.18))
	for k in range(0, arde.size(), 60):
		_chamas(self, arde.slice(k, k + 60), _chamas_m)
	var pedras := []
	for i in 46:
		var p := Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-116, 90))
		if not _livre(p, 1.5):
			continue
		var e := _rng.randf_range(0.7, 1.7)
		var t := _tr(p.x, p.y, e, 0.2, 0.3)
		pedras.append(t)
		var f := CollisionShape3D.new()
		f.shape = Kit.casco("pedra1")
		f.transform = t
		corpo.add_child(f)
		_obstaculo(p.x, p.y, e * 0.8)
	_espalhar("pedra1", pedras, 0.0, true, Color(0.55, 0.46, 0.42))
	_miudezas(Rect2(-34, -120, 68, 216), func(p: Vector2, _n: String) -> bool: return _livre(p, -1.0), {
		"arbusto2": [260, 0.5, 1.2, Color(0.35, 0.24, 0.18), 70.0], "galhos": [420, 0.6, 1.3, Color(0.45, 0.34, 0.28), 50.0],
		"toco": [70, 0.7, 1.4, Color(0.35, 0.26, 0.22), 0.0], "pedra1": [700, 0.06, 0.30, Color(0.5, 0.42, 0.38), 50.0]})

## O incendio que cerca tudo: paredes de fogo altas atras das arvores e um mar delas ao norte.
func _ao_longe() -> void:
	var li := []
	for lado: float in [-1.0, 1.0]:
		var z := -170.0
		while z < 84.0:
			var x := lado * _rng.randf_range(37, 62)
			li.append([_em(Vector2(x, z), -0.3), _rng.randf_range(5, 9), _rng.randf_range(6, 13)])
			z += 2.1
	for i in 60:
		li.append([_em(Vector2(_rng.randf_range(-72, 72), _rng.randf_range(-178, -146)), -0.3), _rng.randf_range(7, 13), _rng.randf_range(9, 20)])
	for k in range(0, li.size(), 40):
		_chamas(self, li.slice(k, k + 40), _chamas_m)
	for q: Array in [[Vector2(-36, 60), 2.6], [Vector2(36, 24), 2.6], [Vector2(-36, 4), 2.6], [Vector2(36, -44), 2.6], [Vector2(-36, -62), 2.6], [Vector2(34, -106), 2.6], [Vector2(-34, -112), 2.6]]:
		_tremula(_em(q[0], 5.0), q[1], 26.0)
	# colunas de fumaca que sobem do fogo do norte
	var fum := []
	for i in 34:
		var y := _rng.randf_range(10, 62)
		fum.append([Vector3(_rng.randf_range(-90, 90), y, _rng.randf_range(-185, -150)), 22.0 + y * 0.5])
	var alto := _fumaca_m.duplicate() as ShaderMaterial
	alto.set_shader_parameter("cor", Color(0.075, 0.050, 0.043))
	alto.set_shader_parameter("brasa", Color(0.34, 0.11, 0.035))
	_rolos(self, fum, alto)

func _rolos(pai: Node3D, lista: Array, mat: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = lista.size()
	for i in lista.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * lista[i][1]), lista[i][0]))
		mm.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-120, -4, -200), Vector3(240, 110, 400))
	pai.add_child(mi)
	return mi

## Um banco de fumaca baixo, onde o jogador some.
func _banco(p: Vector2, raio: float) -> void:
	var g := Node3D.new()
	g.position = _em(p)
	add_child(g)
	var li := []
	for i in 22:
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * raio * 0.86
		li.append([Vector3(cos(a) * d, _rng.randf_range(0.5, 3.0), sin(a) * d), _rng.randf_range(3.6, 5.6)])
	var m := _fumaca_m.duplicate() as ShaderMaterial
	_rolos(g, li, m)
	bancos.append({"no": g, "base": p, "raio": raio, "forca": 1.0, "mat": m, "f": bancos.size() * 1.9})

func _barreira(i: int) -> void:
	var z: float = BARREIRAS[i]
	var lados := []
	var meio := []
	var x := -LARGO - 5.0
	while x < LARGO + 5.0:
		for f: float in [-0.9, 0.0, 0.9]:
			var q := [_em(Vector2(x + _rng.randf_range(-0.4, 0.4), z + f + _rng.randf_range(-0.3, 0.3)), -0.15), _rng.randf_range(1.6, 2.8), _rng.randf_range(2.2, 4.9)]
			(meio if absf(x) < VAO else lados).append(q)
		x += 0.95
	_chamas(self, lados, _chamas_m)
	var m := _chamas_m.duplicate() as ShaderMaterial
	var vao := _chamas(self, meio, m)
	for s: float in [-1.0, 1.0]:
		_parede(Vector3(s * (VAO + LARGO + 2) / 2, 3, z), Vector3(LARGO + 2 - VAO, 14, 1.0)).collision_layer = 8
	var corpo := _parede(Vector3(0, 3, z), Vector3(VAO * 2, 14, 1.0))
	corpo.collision_layer = 8
	# o que queima: troncos derrubados de um lado a outro
	var carvao := Sala.velho("madeira").duplicate() as ShaderMaterial
	carvao.set_shader_parameter("cor", Color(0.16, 0.12, 0.10))
	carvao.set_shader_parameter("musgo", 0.0)
	for k in 13:
		var xx := -36.0 + k * 6.0
		if absf(xx) > VAO + 2.5:
			l._roda(l, _em(Vector2(xx, z + _rng.randf_range(-0.7, 0.7)), 0.3), 0.30, 6.4, carvao, 0.18).rotation = Vector3(0, _rng.randf_range(-0.2, 0.2), PI / 2 + _rng.randf_range(-0.05, 0.05))
	for xx: float in [-22.0, 22.0]:
		_tremula(_em(Vector2(xx, z), 2.6), 3.2, 17.0)
	barreiras.append({"z": z, "vao": vao, "mat": m, "forca": 1.0, "alvo": 1.0, "corpo": corpo, "luz": _tremula(_em(Vector2(0, z), 2.6), 4.0, 20.0, i == 0), "jato": _chuvisco(Vector3(0, 6.4, z))})

## A agua que cai dos bicos por cima da passagem.
func _chuvisco(p: Vector3) -> GPUParticles3D:
	var g := _po(700, 1.1, Vector3(VAO, 0.1, 0.9), Color(0.62, 0.72, 0.78, 1), 0.0, 0.035)
	(g.draw_pass_1 as QuadMesh).size = Vector2(0.03, 0.5)
	((g.draw_pass_1 as QuadMesh).material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	((g.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_color.a = 0.34
	var m := g.process_material as ParticleProcessMaterial
	m.direction = Vector3.DOWN
	m.spread = 6
	m.initial_velocity_min = 4.0
	m.initial_velocity_max = 6.0
	g.position = p
	g.emitting = false
	return g

# ---------- o encanamento, a caixa e o abrigo ----------

func _tubo(a: Vector3, b: Vector3, raio: float, mat: Material) -> void:
	var m := l._roda(l, (a + b) / 2.0, raio, a.distance_to(b), mat)
	var d := (b - a).normalized()
	m.quaternion = Quaternion(Vector3.UP, d) if absf(d.dot(Vector3.UP)) < 0.999 else Quaternion.IDENTITY

func _amarelo() -> ShaderMaterial:
	return Navio._lata(Color(1.15, 0.72, 0.16))

func _encanamento() -> void:
	var am := _amarelo()
	for i in 2:
		var r: Vector2 = REGISTROS[i]
		var z: float = BARREIRAS[i]
		var s := signf(r.x)
		# do registro ate a passagem, e o portico com os bicos por cima dela
		var volta := z + 3.2
		var pts := [r, Vector2(r.x, volta), Vector2(s * (VAO + 1.2), volta)]
		for k in 2:
			var n := maxi(1, int(pts[k].distance_to(pts[k + 1]) / 3.0))
			for j in n:
				_tubo(_em(pts[k].lerp(pts[k + 1], float(j) / n), 0.35), _em(pts[k].lerp(pts[k + 1], float(j + 1) / n), 0.35), 0.13, am)
		if i == 0:                                   # da estrada ate o registro: e o que ele segue
			for j in 5:
				_tubo(_em(Vector2(-3.4, 58).lerp(r, j / 5.0), 0.3), _em(Vector2(-3.4, 58).lerp(r, (j + 1) / 5.0), 0.3), 0.13, am)
		_registro(i, r)
	for i in 3:
		var z: float = BARREIRAS[i]
		for s: float in [-1.0, 1.0]:
			_tubo(_em(Vector2(s * (VAO + 1.2), z + 3.2), 0.2), _em(Vector2(s * (VAO + 1.2), z + 3.2), 6.6), 0.13, am)
			_tubo(_em(Vector2(s * (VAO + 1.2), z + 3.2), 6.5), Vector3(s * (VAO + 1.2), altura(s * (VAO + 1.2), z + 3.2) + 6.5, z), 0.10, am)
			_obstaculo(s * (VAO + 1.2), z + 3.2, 0.3)
		_tubo(Vector3(-VAO - 1.3, 6.6, z), Vector3(VAO + 1.3, 6.6, z), 0.13, am)
	# postes de alto-falante e placas ao longo da estrada
	for q: Array in [[Vector2(-6.5, 60), true], [Vector2(7.0, -36), true], [Vector2(-6.0, -112), true]]:
		var g := l._grupo(q[0])
		l._bloco(g, Vector3(0, 2.7, 0), Vector3(0.16, 5.4, 0.16), Sala.velho("escuro"))
		l._roda(g, Vector3(0, 5.2, 0.28), 0.12, 0.5, Navio._lata(Color(0.7, 0.66, 0.58)), 0.34).rotation.x = -PI / 2
		l._bola(g, Vector3(0, 5.62, 0), 0.09, l._cor(Color(1, 0.10, 0.05), 6.0))
	var pl := l._grupo(Vector2(4.4, 80), -0.25)
	l._bloco(pl, Vector3(0, 0.9, 0), Vector3(0.10, 1.8, 0.10), Sala.velho("escuro"))
	l._bloco(pl, Vector3(0, 1.75, 0.04), Vector3(2.3, 1.0, 0.05), Navio._lata(Color(0.92, 0.80, 0.42)), false)
	l._placa(pl, tr("ZONA DE EXTINÇÃO"), Vector3(0, 1.95, 0.08), 0.0030, Color(0.10, 0.06, 0.04))
	l._luz(pl, Vector3(-0.3, 2.9, 1.5), Color(1.0, 0.80, 0.55), 2.0, 5.0)
	l._placa(pl, tr("SE A SIRENE TOCAR, NÃO VOLTE"), Vector3(0, 1.58, 0.08), 0.0017, Color(0.45, 0.05, 0.03))

func _registro(i: int, r: Vector2) -> void:
	var g := l._grupo(r)
	l._bloco(g, Vector3(0, 0.10, 0), Vector3(1.7, 0.24, 1.7), Sala.velho("concreto"), true)
	l._roda(g, Vector3(0, 0.7, 0), 0.20, 1.1, _amarelo())
	_obstaculo(r.x, r.y, 0.6)
	var n := l._ponto(g, Vector3(0, 1.35, 0), "Segure para abrir o registro", 3.0, 2.4)
	var a := TorusMesh.new()
	a.inner_radius = 0.24
	a.outer_radius = 0.30
	var vermelho := l._cor(Color(0.62, 0.06, 0.03), 0.0, 0.5)
	l._malha(n, a, Vector3(0, 0, 0), vermelho)
	for k in 3:
		l._bloco(n, Vector3.ZERO, Vector3(0.52, 0.03, 0.03), vermelho, false, Vector3(0, k * PI / 3, 0))
	l._luz(g, Vector3(0, 2.4, 0), Color(1.0, 0.80, 0.45), 1.4, 6.0)
	n.girou.connect(func() -> void:
		n.rotation.y += 0.5
		davi._tocar(Kit.som("che_valvula"), -10, randf_range(0.95, 1.1)))
	n.usado.connect(_abrir.bind(i))
	registros.append(n)

## A caixa-d'agua sobre quatro pes finos. Ela cai para o norte, em cima do fogo.
func _caixa_dagua() -> void:
	_torre = l._grupo(TORRE + Vector2(0, -1.6))         # o eixo da queda fica nos pes de tras
	var fer := Navio._lata(Color(0.52, 0.36, 0.28))
	for q: Vector2 in [Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(-1.5, 3.2), Vector2(1.5, 3.2)]:
		l._bloco(_torre, Vector3(q.x, 3.8, q.y), Vector3(0.20, 7.6, 0.20), fer, false)
	for y: float in [2.4, 5.0]:
		for z: float in [0.0, 3.2]:
			l._bloco(_torre, Vector3(0, y, z), Vector3(3.2, 0.10, 0.10), fer, false)
		for x: float in [-1.5, 1.5]:
			l._bloco(_torre, Vector3(x, y, 1.6), Vector3(0.10, 0.10, 3.2), fer, false)
			l._bloco(_torre, Vector3(x, y - 1.2, 1.6), Vector3(0.07, 0.07, 4.0), fer, false, Vector3(0.75, 0, 0))
	l._bloco(_torre, Vector3(0, 7.6, 1.6), Vector3(4.0, 0.16, 4.0), fer, false)
	l._roda(_torre, Vector3(0, 9.3, 1.6), 2.0, 3.2, Navio._lata(Color(0.62, 0.58, 0.50)))
	l._roda(_torre, Vector3(0, 11.3, 1.6), 2.1, 0.9, fer, 0.15)
	l._placa(_torre, "GÊNESIS", Vector3(0, 9.4, 3.65), 0.012, Color(0.12, 0.10, 0.09))
	for q: Vector2 in [Vector2(-1.5, -1.6), Vector2(1.5, -1.6), Vector2(-1.5, 1.6), Vector2(1.5, 1.6)]:
		_obstaculo(TORRE.x + q.x, TORRE.y + q.y, 0.3)
	_corpo_torre = StaticBody3D.new()
	for q: Vector2 in [Vector2(-1.5, -1.6), Vector2(1.5, -1.6), Vector2(-1.5, 1.6), Vector2(1.5, 1.6)]:
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(0.24, 7, 0.24)
		f.shape = s
		f.position = _em(TORRE + q, 3.5)
		_corpo_torre.add_child(f)
	add_child(_corpo_torre)
	var g := l._grupo(SINO)
	l._bloco(g, Vector3(0, 1.3, 0), Vector3(0.14, 2.6, 0.14), Sala.velho("madeira"))
	l._bloco(g, Vector3(0.3, 2.55, 0), Vector3(0.8, 0.10, 0.10), Sala.velho("madeira"), false)
	l._roda(g, Vector3(0.6, 2.24, 0), 0.24, 0.36, Kit.material("latao"), 0.10)
	_obstaculo(SINO.x, SINO.y, 0.3)
	sino = l._ponto(g, Vector3(0.5, 1.4, 0.1), "Segure para tocar o sino", 1.6, 2.4)
	l._bloco(sino, Vector3(0.1, 0.15, -0.1), Vector3(0.03, 0.9, 0.03), l._cor(Color(0.55, 0.48, 0.36)), false)
	l._placa(g, tr("SINO DE INCÊNDIO"), Vector3(0, 1.95, 0.09), 0.0018, Color(0.85, 0.78, 0.60))
	l._luz(g, Vector3(0.4, 2.9, 0.6), Color(1.0, 0.80, 0.45), 1.6, 7.0)
	sino.girou.connect(func() -> void: davi._tocar(Kit.som("ext_sino"), 0, randf_range(0.98, 1.03)))
	sino.usado.connect(_tocar_sino)

var _corpo_torre: StaticBody3D

func _abrigo_de_concreto() -> void:
	var con := Cheia._umido().duplicate() as ShaderMaterial
	con.set_shader_parameter("cor", Color(0.86, 0.80, 0.74))
	con.set_shader_parameter("chao", -4.0)
	var c := BUNKER.get_center()
	l._bloco(l, Vector3(c.x, -0.12, c.y), Vector3(BUNKER.size.x, 0.3, BUNKER.size.y), con)
	l._bloco(l, Vector3(c.x, TETO + 0.35, c.y), Vector3(BUNKER.size.x + 1.6, 0.7, BUNKER.size.y + 1.6), con)
	for s: float in [-1.0, 1.0]:
		l._bloco(l, Vector3(s * 5.3, 1.7, c.y), Vector3(0.6, 3.8, BUNKER.size.y + 1.2), con)
		l._bloco(l, Vector3(s * 3.3, 1.7, PORTA), Vector3(4.0, 3.8, 0.6), con)
		l._bloco(l, Vector3(s * 7.2, 1.2, PORTA + 0.6), Vector3(3.6, 3.4, 1.4), con, true, Vector3(0, s * -0.35, s * -0.30))
	l._bloco(l, Vector3(0, 1.7, -137.3), Vector3(11.2, 3.8, 0.6), con)
	l._bloco(l, Vector3(0, 3.1, PORTA), Vector3(2.8, 0.9, 0.6), con)
	l._placa(l, tr("ABRIGO DO OPERADOR"), Vector3(0, 3.55, PORTA + 0.82), 0.0060, Color(0.88, 0.80, 0.62))
	# a porta de aco sobe pelo trilho
	_folha = AnimatableBody3D.new()
	_folha.sync_to_physics = false
	_folha.position = Vector3(0, 0, PORTA)
	add_child(_folha)
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(2.7, 2.7, 0.24)
	f.shape = s
	f.position.y = 1.35
	_folha.add_child(f)
	var aco := Navio._lata(Color(0.46, 0.44, 0.42))
	l._bloco(_folha, Vector3(0, 1.35, 0), Vector3(2.66, 2.7, 0.20), aco, false)
	for y: float in [0.4, 1.35, 2.3]:
		l._bloco(_folha, Vector3(0, y, 0.13), Vector3(2.6, 0.14, 0.08), aco, false)
	var g := l._grupo(Vector2(1.9, PORTA + 0.5))
	tranca = l._ponto(g, Vector3(0, 1.35, 0.1), "Segure para erguer a porta", 1.2, 2.6)
	l._bloco(tranca, Vector3(0, 0, -0.08), Vector3(0.34, 0.5, 0.10), _amarelo(), false)
	l._bloco(tranca, Vector3(0, 0.12, 0.05), Vector3(0.07, 0.40, 0.07), l._cor(Color(0.62, 0.06, 0.03)), false, Vector3(0.5, 0, 0))
	l._luz(g, Vector3(-1.9, 3.0, 1.6), Color(0.70, 0.95, 0.75), 2.2, 9.0)
	tranca.usado.connect(_abrir_porta)
	# dentro: a mesa do operador, o painel e as fitas
	for q: Array in [[Vector3(-3.2, 3.0, -130), 1.9], [Vector3(3.2, 3.0, -134), 1.9]]:
		l._bloco(l, q[0] + Vector3.UP * 0.2, Vector3(0.24, 0.16, 0.24), Sala.velho("escuro"), false)
		_vermelhas.append(l._luz(l, q[0], Color(1.0, 0.13, 0.06), q[1], 9.0, true))
	var mad := Navio._lata(Color(0.46, 0.50, 0.44))
	l._bloco(l, Vector3(-2.7, 0.78, -135.6), Vector3(3.0, 0.08, 1.1), mad)
	for x: float in [-4.1, -1.3]:
		l._bloco(l, Vector3(x, 0.4, -135.6), Vector3(0.08, 0.8, 1.0), mad)
	fita = l._ponto(l, Vector3(-2.2, 0.98, -135.4), "Segure para ouvir a gravação", 0.8, 2.4)
	l._bloco(fita, Vector3(0, -0.04, 0), Vector3(0.42, 0.18, 0.28), l._cor(Color(0.05, 0.05, 0.05)), false)
	l._bola(fita, Vector3(0.14, 0.07, 0.08), 0.025, l._cor(Color(1, 0.12, 0.05), 6.0))
	l._luz(l, Vector3(-2.6, 2.4, -134.6), Color(1.0, 0.76, 0.46), 1.7, 5.0)
	fita.usado.connect(_ouvir)
	l._bloco(l, Vector3(2.5, 1.3, -136.7), Vector3(3.4, 2.5, 0.5), mad)
	l._bloco(l, Vector3(2.5, 1.75, -136.42), Vector3(2.7, 1.0, 0.05), l._cor(Color(0.015, 0.02, 0.018), 0.0, 0.2), false)
	_tela = Label3D.new()
	_tela.font_size = 64
	_tela.pixel_size = 0.0020
	_tela.outline_size = 0
	_tela.line_spacing = 6
	_tela.position = Vector3(2.5, 1.77, -136.38)
	add_child(_tela)
	painel = l._ponto(l, Vector3(2.5, 1.0, -136.3), "Segure para confirmar presença", 2.0, 2.4)
	l._bola(painel, Vector3(0, 0, 0), 0.11, l._cor(Color(1.0, 0.16, 0.06), 3.0), 0.7)
	painel.usado.connect(_confirmar)
	for k in 9:                                       # as noites riscadas na parede
		for j in 7:
			l._bloco(l, Vector3(-4.97, 1.0 + k * 0.17, -129.0 - j * 0.40), Vector3(0.012, 0.11, 0.022), l._cor(Color(0.80, 0.76, 0.66)), false, Vector3(0.15 * sin(k * 3.0 + j), 0, 0))
	l._placa(l, tr("“TODA NOITE, ALGUÉM RESPONDE.”"), Vector3(-4.97, 2.75, -130.4), 0.0042, Color(0.80, 0.76, 0.66), Vector3(0, PI / 2, 0))
	l._modelo(l, "Armario", Vector3(4.3, 0.03, -128.0), Vector3(0, -PI / 2, 0))
	l._modelo(l, "Barril", Vector3(-4.2, 0.03, -126.0))

func _restos() -> void:
	Restos.corpo(self, Vector3(-3.3, 0.03, -134.5), 2.9, "Bento", true, true)
	Restos.corpo(self, _em(Vector2(2.7, 53.5)), 0.6, "Tome", false, false)
	Restos.rastro(self, [Vector2(1.0, 50), Vector2(2.7, 53.5)], altura, 0.9, 0.8)
	Restos.corpo(self, _em(Vector2(-3.8, -34.0)), 2.2, "Nilda", true, false)
	var oss := l._modelo(l, "ossada", _em(Vector2(-9.5, 8.0), 0.05), Vector3(0, 0.8, 0), 1.0)
	oss.scale = Vector3.ONE * 1.1

## Uma arvore em chamas que cai atravessada na estrada quando ele chega perto.
func _arvore_que_cai(p: Vector2, lado: float) -> void:
	var g := Node3D.new()
	g.position = _em(p + Vector2(lado * 5.0, 0))
	add_child(g)
	var carvao := l._cor(Color(0.035, 0.026, 0.022), 0.0, 1.0)
	l._roda(g, Vector3(0, 4.6, 0), 0.34, 9.2, carvao, 0.14)
	for k in 5:
		l._roda(g, Vector3(sin(k * 2.2) * 0.5, 4.2 + k * 0.95, cos(k * 2.2) * 0.5), 0.07, 1.5, carvao, 0.02).rotation = Vector3(cos(k * 2.2) * 0.9, 0, -sin(k * 2.2) * 0.9)
	var li := []
	for k in 13:
		li.append([Vector3(_rng.randf_range(-0.2, 0.2), 0.6 + k * 0.66, 0), _rng.randf_range(1.1, 1.8), _rng.randf_range(1.6, 2.7)])
	_chamas(g, li, _chamas_m).custom_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 24, 24))
	_tremula(_em(p + Vector2(lado * 5.0, 0), 4.0), 2.2, 11.0)
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(8.6, 0.8, 0.6)
	f.shape = s
	f.position = _em(p + Vector2(lado * 0.4, 0), 0.3)
	corpo.add_child(f)
	corpo.collision_layer = 0
	add_child(corpo)
	_arvores.append({"no": g, "z": p.y, "lado": lado, "t": -1.0, "corpo": corpo, "de": p.x + lado * 5.0, "ate": p.x - lado * 4.0})

# ---------- estado ----------

func repor() -> void:
	super()
	var s := passo()
	_acorda = -1.0
	_chamado = false
	_apagando = false
	_batidas = 0
	ar = 1.0
	_tosses = 0
	_quente = 0.0
	eventos.erase("fita")
	davi.set_physics_process(true)
	davi.controle = true
	for i in 3:
		var aberta: bool = s > [1, 2, 4][i]
		var b := barreiras[i]
		b.alvo = 0.0 if aberta else 1.0
		b.forca = b.alvo
		b.jato.emitting = aberta and i < 2
		(b.corpo as StaticBody3D).collision_layer = 0 if aberta else 8
	caida = s > 4
	_torre.rotation.x = -PI / 2 * 0.98 if caida else 0.0
	_corpo_torre.collision_layer = 0 if caida else 1
	for a in _arvores:
		a.t = -1.0
		a.no.rotation.z = 0.0
		a.corpo.collision_layer = 0
	_porta_y = 0.0
	_folha.position.y = 0.0
	for v in _fuga:
		v.visible = false
		v.set_physics_process(false)
	_por_rex()
	acertar()

func _por_rex() -> void:
	var s := passo()
	rex.recolher()
	rex.anim.speed_scale = 1.0
	rex.rotation.x = 0.0
	rex.dados.ataque = 5.6 if s == 5 else 5.4      # na corrida final ele vem com tudo
	rex.dados.folego = 30.0 if s == 5 else 12.0
	rex.dados.visao = 70.0 if s == 5 else 27.0
	match s:
		1, 2, 3:
			rex.zona = Rect2(-28, -16, 56, 48)
			var de := 0 if s == 3 else 3                  # quem recomeca no segundo registro nao o encontra em cima
			rex.comecar(RONDA_B, de)
			rex.ativar(_em(Vector2(RONDA_B[de][0], RONDA_B[de][1])), Vector3(-18, 0, 20) if s < 3 else Vector3(12, 0, 27))
		4:
			rex.zona = Rect2(-28, -78, 56, 48)
			rex.comecar(RONDA_C, 1)
			rex.ativar(_em(Vector2(-22, -72)), Vector3(4, 0, -77))
		5:
			rex.zona = Rect2(-28, PORTA + 3.4, 56, 90)
			rex.comecar(RONDA_C, 2)
			rex.ativar(_em(Vector2(3, -65)), Vector3(3, 0, -90))
			_acorda = 1.4
			rex.ocupado = true

func acertar() -> void:
	var s := passo()
	registros[0].ativo = s == 1
	registros[1].ativo = s == 2
	sino.ativo = s == 4 and not _chamado
	tranca.ativo = s == 5 and _porta_y < 0.1
	fita.ativo = s == 6 and not eventos.has("fita")
	painel.ativo = s == 7
	_tela.text = tr("PRESENÇA CONFIRMADA\nPRÓXIMA CHAMADA EM 24 H") if s >= 8 else tr("SEM RESPOSTA HÁ 9 NOITES\nQUEIMA EM ANDAMENTO")
	_tela.modulate = Color(0.45, 1.0, 0.55) if s >= 8 else Color(1.0, 0.25, 0.10)

func em_perigo() -> bool:
	return rex.cacando() or passo() == 5

func levando() -> Array:
	if not na_fumaca(davi.global_position) and ar > 0.6 or passo() > 5:
		return []
	return [tr("Sem ar: saia da fumaça!") if ar < 0.3 else tr("Na fumaça: ele não vê você")] if na_fumaca(davi.global_position) else [tr("Recuperando o ar")]

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	match passo():
		1: return REGISTROS[0]
		2: return REGISTROS[1] if davi.global_position.z < BARREIRAS[0] - 1.0 else Vector2(0, BARREIRAS[0] - 2.0)
		3: return Vector2(0, -52) if davi.global_position.z < BARREIRAS[1] else Vector2(0, BARREIRAS[1])
		4: return SINO
		5: return Vector2(0, BARREIRAS[2]) if davi.global_position.z > BARREIRAS[2] else Vector2(1.2, PORTA + 1.2)
		6: return Vector2(-2.2, -135.4)
		7: return Vector2(2.5, -136.0)
	return Vector2.INF

func folha() -> Dictionary:
	return {"area": Rect2(-44, -146, 88, 246), "mato": 120, "vias": [[COMECO, Vector2(0, PORTA)]], "marcas": [["REGISTRO", REGISTROS[0]], ["REGISTRO", REGISTROS[1]], ["CAIXA-D'ÁGUA", TORRE], ["ABRIGO DO OPERADOR", BUNKER.get_center()]], "saidas": []}

# ---------- o que acontece ----------

func _abrir(i: int) -> void:
	registros[i].progresso = 0.0
	if passo() != i + 1:
		return
	Missoes.avancar(MISSAO, i + 1)
	_apagar(i)
	acertar()
	if i == 0:
		abrigar(Vector2(-1.0, 45.5))
		legenda.emit("A água ainda corre. O fogo abriu uma passagem.", 4.0)
	else:
		abrigar(REGISTROS[1] + Vector2(-1.6, 1.2))
		_dizer("ouviu", "Ele ouviu o cano. Entre na fumaça antes que ele chegue.", 4.5)
		Ruido.distrair(_em(REGISTROS[1]), 60, "pedra")

func _apagar(i: int) -> void:
	var b := barreiras[i]
	b.alvo = 0.0
	b.jato.emitting = i < 2
	(b.corpo as StaticBody3D).collision_layer = 0
	davi._tocar(Kit.som("ext_vapor"), 2, 1.0)

func _tocar_sino() -> void:
	sino.progresso = 0.0
	if passo() != 4 or _chamado:
		return
	_chamado = true
	acertar()
	davi._tocar(Kit.som("ext_sino"), 6, 0.94)
	rex.sossego = false
	rex._acao += 1
	rex.ocupado = false
	rex.falar("rugido", 12)
	rex.mudar(Predador.DESISTE)                       # quem o conduz agora e _ao_sino()
	rex.ir(_em(TORRE + Vector2(0, 5.0)), 5.0 * Nivel.rapidez())
	_dizer("vem", "Ele vem para o sino. Saia de perto da torre.", 4.0)

## Ele corre ate o sino e bate na torre. Quem ficou no caminho apanha.
func _ao_sino(_dt: float) -> void:
	var p := davi.global_position
	var meta := _em(TORRE + Vector2(0, 5.0))
	rex.t = 0.0
	rex.atencao = 0.0
	if rex.distancia(p) < 5.0 and not davi.morto and not na_fumaca(p) and not rex.ocupado:
		rex.golpear("rosnado")
		_chamado = false                              # pegou ou errou: daqui em diante ele caca, e o sino volta a servir
		rex.mudar(Predador.ATAQUE)
		acertar()
		return
	if rex.ocupado:
		return
	if rex.distancia(meta) < 1.6:
		rex.colocar(rex.global_position, _em(TORRE))
		_derrubar()
	elif rex.destino == Vector3.INF:
		rex.ir(meta, 5.0 * Nivel.rapidez())

func _derrubar() -> void:
	if caida:
		return
	caida = true
	var esta := _cena
	rex.agir("Golpe", "rosnado", 8)
	await _esperar(0.55)
	if esta != _cena or not is_inside_tree():
		return
	davi._tocar(Kit.som("batida_aco"), 4, 0.7)
	davi.cam.tremor = 0.9
	_corpo_torre.collision_layer = 0
	create_tween().tween_property(_torre, "rotation:x", -PI / 2 * 0.98, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _esperar(1.5)
	if esta != _cena or not is_inside_tree():
		return
	davi._tocar(Kit.som("desaba"), 6, 0.9)
	davi.cam.tremor = 1.6
	if not davi.morto and absf(davi.global_position.x - TORRE.x) < 2.6 and davi.global_position.z < TORRE.y - 1 and davi.global_position.z > -86:
		davi.ferir(Nivel.dano(2), _em(TORRE), REGRA_T)
	Missoes.avancar(MISSAO, 4)
	_apagar(2)
	_vapor()
	rex.zona = Rect2(-28, PORTA + 3.4, 56, 90)
	rex.dados.ataque = 5.6
	rex.dados.folego = 30.0
	rex.dados.visao = 70.0
	rex.parar()
	rex.agir(rex._gesto(["Alerta", "Farejar"]), "bufo", 6)
	_acorda = 7.0
	acertar()
	abrigar(Vector2(0, -88.0))
	legenda.emit("A caixa caiu em cima do fogo. Corra, antes que ele se levante!", 4.5)

func _vapor() -> void:
	var m := _fumaca_m.duplicate() as ShaderMaterial
	m.set_shader_parameter("cor", Color(0.62, 0.56, 0.52))
	m.set_shader_parameter("brasa", Color(0.80, 0.55, 0.40))
	var li := []
	for i in 20:
		li.append([_em(Vector2(_rng.randf_range(-7, 7), BARREIRAS[2] + _rng.randf_range(-2, 3)), _rng.randf_range(0.5, 4.5)), _rng.randf_range(3.5, 6.5)])
	var mi := _rolos(self, li, m)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: m.set_shader_parameter("forca", k), 1.3, 0.0, 6.0)
	tw.tween_callback(mi.queue_free)

func _abrir_porta() -> void:
	tranca.progresso = 0.0
	if passo() != 5:
		return
	davi._tocar(Kit.som("che_comporta"), -4, 1.2)
	create_tween().tween_property(self, "_porta_y", 2.55, 0.5)
	tranca.ativo = false

func _entrou() -> void:
	if not Missoes.avancar(MISSAO, 5):
		return
	create_tween().tween_property(self, "_porta_y", 0.0, 0.25)
	davi._tocar(Kit.som("porta_aco"), 4, 0.9)
	davi.cam.tremor = 0.7
	abrigar(Vector2(0, -128.4))
	acertar()
	_bate_porta = 1.4
	legenda.emit("A porta desceu.", 2.5)

func _ouvir() -> void:
	if passo() != 6 or eventos.has("fita"):
		return
	eventos["fita"] = true
	fita.ativo = false
	var esta := _cena
	for q: Array in [["ext_2", "[fita] — Aurélio, operador do protocolo. Toda noite a máquina pergunta se ainda há alguém."],
			["ext_3", "[fita] — Se ninguém responde nove noites seguidas, ela queima a mata inteira. Com tudo dentro."],
			["ext_4", "[fita] — Eu não aguento mais. Pus a torre da montanha para responder por mim."],
			["ext_5", "[fita] — Não desliguem a torre."]]:
		_radio.stream = Kit.som(q[0])
		_radio.play()
		var s := _radio.stream.get_length()
		legenda.emit(q[1], s + 0.4)
		await _esperar(s + 0.6)
		if esta != _cena or not is_inside_tree():
			return
	legenda.emit("DAVI — Fui eu. Eu desliguei a torre.", 4.0)
	eventos.erase("fita")
	Missoes.avancar(MISSAO, 6)
	acertar()

func _confirmar() -> void:
	painel.progresso = 0.0
	if not Missoes.avancar(MISSAO, 7):
		return
	_apagando = true
	acertar()
	var esta := _cena
	for q in _vermelhas:
		create_tween().tween_property(q, "light_color", Color(0.55, 0.95, 0.65), 1.2)
	davi._tocar(Kit.som("energia_cai"), -4, 1.0)
	await _esperar(1.2)
	if esta != _cena or not is_inside_tree():
		return
	_radio.stream = Kit.som("ext_6")
	_radio.play()
	legenda.emit("[alto-falante] — Presença confirmada. Queima suspensa. Próxima chamada em vinte e quatro horas.", _radio.stream.get_length() + 0.6)
	await _esperar(_radio.stream.get_length() + 1.2)
	if esta != _cena or not is_inside_tree():
		return
	legenda.emit("DAVI — Amanhã alguém vai ter que responder.", 4.2)
	await _esperar(4.6)
	if esta != _cena or not is_inside_tree():
		return
	legenda.emit("Atrás do painel, uma escada de serviço desce. O cartão de Lia abre a grade.", 5.0)
	await _esperar(5.2)
	if esta != _cena or not is_inside_tree() or eventos.has("fim"):
		return
	eventos["fim"] = true
	Missoes.achar("cartoes")
	Mochila.guardar()
	terminou.emit()

# ---------- quadro a quadro ----------

func _debandada() -> void:
	eventos["debandada"] = true
	for i in _fuga.size():
		var v := _fuga[i]
		v.visible = true
		v.set_physics_process(true)
		v.colocar(_em(Vector2(31 + (i % 3) * 3.0, 63 + (i % 2) * 5.0 - i * 0.8)), _em(Vector2(-30, 74)))
		v.ir(_em(Vector2(-46 - i, 72 + (i % 2) * 4.0)), [6.2, 5.8, 5.6, 5.4, 6.6][i])
	_fuga[0].falar("trombone", 8)
	_fuga[2].falar("bufo", 6)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.5)

func _process(dt: float) -> void:
	_t += dt
	_fogo = move_toward(_fogo, 0.22 if _apagando or passo() >= 8 else 1.0, dt * 0.18)
	_chamas_m.set_shader_parameter("forca", _fogo)
	_ceu_m.set_shader_parameter("forca", lerpf(0.35, 1.0, _fogo))
	for z in _luzes:
		var f: float = z.get_meta("f")
		z.light_energy = float(z.get_meta("e")) * _fogo * (0.80 + 0.14 * sin(_t * 9.0 + f) + 0.12 * sin(_t * 23.0 + f * 3.0))
	for b in barreiras:
		b.forca = move_toward(b.forca, b.alvo, dt * 0.75)
		(b.mat as ShaderMaterial).set_shader_parameter("forca", b.forca * _fogo)
		(b.vao as Node3D).visible = b.forca > 0.02
		(b.luz as OmniLight3D).light_energy *= lerpf(0.18, 1.0, b.forca)
	for b in bancos:
		var q: Vector2 = b.base + Vector2(sin(_t * 0.13 + b.f) * 2.4, cos(_t * 0.10 + b.f * 1.7) * 1.4)
		(b.no as Node3D).position = _em(q)
	var p := davi.global_position
	_faiscas.global_position = p + Vector3.UP * 3.0
	_cinza.global_position = p + Vector3.UP * 5.0
	var la := dentro(p)
	_faiscas.visible = not la
	_cinza.visible = not la
	_folha.position.y = _porta_y
	var na := na_fumaca(p) and not la
	_amb.fog_density = lerpf(_amb.fog_density, 0.14 if na else 0.0105, 1.0 - exp(-3.0 * dt))
	_amb.fog_light_color = _amb.fog_light_color.lerp(Color(0.20, 0.105, 0.060) if na else Color(0.40, 0.185, 0.092), 1.0 - exp(-3.0 * dt))
	_som_fogo.volume_db = lerpf(_som_fogo.volume_db, (-22.0 if la else -7.0) + (linear_to_db(maxf(_fogo, 0.05))), 1.0 - exp(-3.0 * dt))

func _respirar(dt: float, p: Vector3) -> void:
	if na_fumaca(p) and not davi.morto:
		ar = maxf(0.0, ar - dt / (26.0 if davi.mov.agachado else 12.0))
		_dizer("fumaca", "A fumaça esconde você, mas o ar acaba. Abaixado, dura o dobro.", 5.0)
	else:
		ar = minf(1.0, ar + dt / 5.0)
		if ar > 0.7:
			_tosses = 0
	if ar > 0.02 or davi.morto:
		return
	_tosse_t -= dt
	if _tosse_t > 0:
		return
	_tosse_t = 2.4
	_tosses += 1
	eventos["tossiu"] = eventos.get("tossiu", 0) + 1
	davi._tocar(Kit.som("ext_tosse"), 0, randf_range(0.95, 1.05))
	davi.cam.tremor = maxf(davi.cam.tremor, 0.35)
	Ruido.emitir(p, 9.0)
	if _tosses >= 3:
		davi.ferir(Nivel.dano(1), p + Vector3(0, 0, 0.5), REGRA_F)

func _queimar(dt: float, p: Vector3) -> void:
	var perto := false
	for b in barreiras:
		if absf(p.z - b.z) < 1.7 and (b.forca > 0.35 or absf(p.x) > VAO - 0.3):
			perto = true
	_quente = _quente + dt if perto else maxf(0.0, _quente - dt * 2.0)
	if _quente > 0.6 and not davi.morto:
		_quente = 0.0
		var z: float = BARREIRAS.reduce(func(a: float, b: float) -> float: return b if absf(b - p.z) < absf(a - p.z) else a)
		davi.ferir(Nivel.dano(1), Vector3(p.x, p.y, z), REGRA_C)
		_dizer("queima", "O calor queima antes da chama. Fique longe das barreiras.", 4.0)

func _tombar(dt: float, p: Vector3) -> void:
	for a in _arvores:
		if a.t < 0:
			var d: float = p.z - a.z
			if d > 0 and d < 11.0 and absf(p.x) < 12 and passo() in [2, 5]:
				a.t = 0.0
				davi._tocar(Kit.som("estalo_mata"), 6, 0.7)
			continue
		if a.t > 3.0:
			continue
		var antes: float = a.t
		a.t += dt
		var k := smoothstep(0.0, 1.0, clampf((a.t - 0.5) / 1.1, 0.0, 1.0))
		a.no.rotation.z = a.lado * PI / 2 * k * k * 0.97
		if antes < 1.6 and a.t >= 1.6:
			davi._tocar(Kit.som("desaba"), 0, 1.2)
			davi.cam.tremor = maxf(davi.cam.tremor, 0.8)
			var x0 := minf(a.de, a.ate)
			var x1 := maxf(a.de, a.ate)
			if absf(p.z - a.z) < 0.9 and p.x > x0 and p.x < x1 and not davi.morto:
				davi.ferir(Nivel.dano(1), Vector3(p.x, p.y, a.z - signf(a.z - p.z) * 0.5), REGRA_T)
			else:
				a.corpo.collision_layer = 1

func _physics_process(dt: float) -> void:
	var p := davi.global_position
	var s := passo()
	_respirar(dt, p)
	_queimar(dt, p)
	_tombar(dt, p)
	match s:
		1:
			rex.sossego = true
			if p.z < 82:
				if not eventos.has("aviso"):
					eventos["aviso"] = true
					_alto.stream = Kit.som("ext_1")
					_alto.play()
					legenda.emit("[alto-falante] — Protocolo de Extinção. Nenhuma resposta há nove noites. Queima em andamento.", 7.0)
			if p.z < 76 and not eventos.has("debandada"):
				_debandada()
			if p.z < 58:
				_dizer("cano", "O fogo fechou a estrada. O cano amarelo leva a um registro de água.", 5.0)
		2, 3:
			rex.sossego = p.z > BARREIRAS[0] - 3.0 or p.z < BARREIRAS[1] + 1.0
			if s == 2 and p.z < BARREIRAS[0] - 1.5:
				_dizer("rex", "T. rex. Na fumaça ele não vê você. Vá de um banco a outro.", 5.0)
			if s == 3 and p.z < BARREIRAS[1] - 3.0:
				if not eventos.has("passou"):
					eventos["passou"] = true
					abrigar(Vector2(0, -28.0))
				if p.z < -42:
					Missoes.avancar(MISSAO, 3)
					abrigar(Vector2(_curva(-42), -42))
					_por_rex()
					rex.falar("rugido", 12)
					acertar()
					legenda.emit("O último cano está seco. Só sobrou a água da caixa, lá em cima.", 5.0)
		4:
			rex.sossego = p.z > -34
			if _chamado and not caida:
				_ao_sino(dt)
			elif not _chamado and not caida:
				_dizer("torre", "A torre está podre. Um empurrão dele basta. O sino chama tudo o que caça.", 6.0)
				sino.ativo = true
		5:
			rex.sossego = false
			if _acorda > 0:
				_acorda -= dt
				rex.ocupado = true
				rex.atencao = 0.0
				if _acorda <= 0:
					rex.ocupado = false
					rex._acao += 1
					rex.ultimo = p
					rex.atencao = 1.0
					rex._cego = 0.0
					rex.mudar(Predador.ATAQUE)
					rex.falar("rugido", 12)
					rex.avisou.emit("trex")
			elif rex.estado == Predador.DESISTE or rex.estado == Predador.ROTINA:      # aqui ele nao desiste
				if not davi.morto and not na_fumaca(p) and rex.t > 1.0:
					rex.ultimo = p
					rex.atencao = 1.0
					rex.mudar(Predador.ATAQUE)
			if p.z < PORTA - 1.4 and dentro(p) and not davi.morto:
				_entrou()
		6, 7:
			rex.sossego = true
			rex.visible = false
			rex.ativo = false
			if _batidas < 3:
				_bate_porta -= dt
				if _bate_porta < 0:
					_bate_porta = 2.6
					_batidas += 1
					davi._tocar(Kit.som("batida_aco"), 6 - _batidas * 2, 0.6)
					davi.cam.tremor = maxf(davi.cam.tremor, 1.0 - _batidas * 0.2)
					_folha.position.z = PORTA - 0.05 * _batidas
					if _batidas == 1:
						_dizer("bate", "Ele está batendo na porta. Ela aguenta.", 4.0)
	var d := rex.distancia(p)
	_bate -= dt
	if rex.ativo and d < 30 and _bate < 0 and not davi.morto:
		_bate = lerpf(0.55, 1.35, clampf(d / 30.0, 0, 1))
		_coracao.volume_db = lerpf(-5, -22, clampf(d / 30.0, 0, 1))
		_coracao.play()
