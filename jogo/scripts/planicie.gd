class_name Planicie
extends Passagem
## Missao 7, A Estrada Reta. Uma planicie aberta e um Carnotauro que nao sabe fazer curva: quem sai de lado
## na hora certa faz ele bater. E assim que se abre o caminhao da Genesis, onde esta o alicate de corte.

const COMECO := Vector2(0, 116)
const CAMINHAO := Vector2(6.5, 18)              # atravessado no acostamento
const TAM_CAMINHAO := Vector2(2.7, 7.6)         # largura e comprimento
const PORTAO := Vector2(0, -118)
const FIM_Z := -138.0

const ROTA := [[-24, 44], [-14, 30], [-30, -4], [-8, -26], [-36, 6]]

var vento := Vento.new()                        # a secundaria Contra o Vento
var patio := Patio.new()                        # a secundaria Busca, Pingo
var bicho: Cacador
var batentes: Array[Rect2] = []                 # onde ele pode bater
var porta: Ponto                                # so no Passeio: ali ele nao investe
var alicate: Ponto
var buzina: Ponto                               # chama o bicho quando o jogador esta pronto
var corrente: Ponto
var trancado: Ponto                             # a corrente, para quem chega sem o alicate
var volta: Ponto
var manadas: Array[Pasto] = []
var caos: Caos
var tonto := 0.0
var batidas := 0
var provocado := false                          # so caca depois da buzina ou do barulho na porta
var _lona: Node3D
var _folhas: Array[Node3D] = []
var _barra: StaticBody3D
var _nevoa: ShaderMaterial
var _r := FastNoiseLite.new()
var _coracao: AudioStreamPlayer
var _bate := 0.0

func _alt(x: float, z: float) -> float:
	var h := _r.get_noise_2d(x, z) * 2.2 * smoothstep(5.0, 24.0, absf(x))
	return h * (1.0 - Patio.plano(x, z)) + pow(maxf(0.0, absf(x) - 82.0) / 14.0, 2.0) * 6.0

func piso(p: Vector3) -> Array:
	return ["Concreto", 1.0] if absf(p.x) < 3.4 else ["Capim", 0.9]

func no_capim(p: Vector3) -> bool:
	return absf(p.x) > 6.0

func _ready() -> void:
	numero = 7
	missao = "estrada"
	meia = 110.0
	z_sul = 176.0
	z_norte = -230.0
	seguro = COMECO
	_rng.seed = 31
	_r.seed = 14
	_r.frequency = 0.02
	_tarde()
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/chao_vale.gdshader")
	m.set_shader_parameter("grama", load("res://texturas/mato.png"))
	m.set_shader_parameter("rocha", load("res://texturas/concreto.png"))
	_malha_do_chao(m, func(x: float, z: float) -> Color: return Color(3.3, 2.5, 1.35, 1).lerp(Color(2.9, 2.1, 1.4, 0), 1.0 - smoothstep(3.6, 6.5, absf(x) + _r.get_noise_2d(x * 8, z * 8) * 2.0)))
	_fechar(24.0)
	_montar_pecas()
	_estrada()
	_caminhao()
	_portao()
	_cidade()
	_mato()
	_criar_davi(seguro, 0)
	caos = Caos.criar(self)
	caos.estrada()
	Rugidos.criar(self, davi, ["urro", "rugido", "trombone"], 35, 80)
	Restos.corpo(self, _em(Vector2(10.5, 9.0)), 0.8, "Bento", true, false)
	Restos.rastro(self, [Vector2(8.6, 14.5), Vector2(10.5, 9.0)], altura, 0.9, 0.9)
	Restos.corpo(self, _em(Vector2(-10.4, -58.5)), 2.4, "Nilda", true, false)
	Restos.rastro(self, [Vector2(-3, -54), Vector2(-10.4, -58.5)], altura, 0.9, 0.9)
	bicho = _novo("carnotaurus", _em(Vector2(-20, 20)), 1.0, Cacador.new())
	bicho.desviar = desviar
	bicho.coberto = no_capim
	bicho.longe_de = [[COMECO, 30.0], Patio.FORA]
	bicho.preparar(davi)
	bicho.trava = 10.0
	bicho.dados = bicho.dados.duplicate()
	bicho.dados.folego = 10.0                       # aqui nao ha arvores: ele corre mais tempo
	bicho.recolher()
	bicho.comecar(ROTA, 2)
	bicho.avisou.connect(func(_e: String) -> void: if not Licoes.sabe("carnotaurus"): _dizer("carno", "Carnotauro: ele corre reto e quase não faz curva. Saia de lado."))
	predadores.append(bicho)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "vento_loop", -9).play()
	Kit.fonte(self, "capim_loop", -14).play()
	# a planicie tem dono, mas nao e vazia
	manadas.append(Pasto.criar(self, ["parasaurolophus", "parasaurolophus", "parasaurolophus", "parasaurolophus"], [1.0, 0.92, 0.88, 0.5], Vector2(-23, 98), 8.0))
	manadas.append(Pasto.criar(self, ["stegosaurus", "stegosaurus"], [1.0, 0.6], Vector2(25, -66), 7.0))
	manadas.append(Pasto.criar(self, ["pachycephalosaurus", "pachycephalosaurus", "pachycephalosaurus"], [1.0, 0.9, 0.8], Vector2(-15, -108), 5.0))
	volta = l._ponto(l._grupo(COMECO + Vector2(4.6, 3.0)), Vector3(0, 1.2, 0), "Segure para voltar à aldeia", 1.2, 2.2)
	l._bloco(volta, Vector3(0, -0.2, 0), Vector3(0.12, 2.2, 0.12), Sala.velho("madeira"))
	l._bloco(volta, Vector3(0, 0.65, 0.08), Vector3(1.3, 0.4, 0.06), Sala.velho("madeira"), false)
	l._placa(volta, tr("ALDEIA"), Vector3(0, 0.65, 0.12), 0.0034, Color(0.88, 0.84, 0.70))
	volta.usado.connect(func() -> void:
		eventos["aldeia"] = true
		terminou.emit())
	Missoes.achar(missao)
	Missoes.avancar(missao, 0)
	if not Missoes.feita(missao):
		Missoes.seguida = missao
	vento.montar(self)
	patio.montar(self)
	Carga.montar(self)
	Cercado.montar(self)
	Meio.montar(self)
	repor()

## Fim de tarde seco: sol baixo a oeste e poeira no ar.
func _tarde() -> void:
	var dir := Vector3(-1.0, 0.30, -0.35).normalized()
	var sol := DirectionalLight3D.new()
	sol.light_color = Color(1, 0.72, 0.46)
	sol.light_energy = 2.3
	sol.light_volumetric_fog_energy = 0.7
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 150
	sol.look_at_from_position(dir * 50, Vector3.ZERO)
	add_child(sol)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/ceu_dia.gdshader")
	sm.set_shader_parameter("dia", 0.88)
	sm.set_shader_parameter("sol_dir", dir)
	var c := Sky.new()
	c.sky_material = sm
	_amb.background_mode = Environment.BG_SKY
	_amb.sky = c
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.58, 0.56, 0.60)
	_amb.ambient_light_energy = 0.85
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.tonemap_white = 1.6
	_amb.fog_enabled = true
	_amb.fog_sky_affect = 0.0
	_amb.fog_light_color = Color(0.66, 0.50, 0.36)
	_amb.fog_density = 0.0115
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_albedo = Color(0.95, 0.80, 0.62)
	_amb.volumetric_fog_density = 0.012
	_amb.volumetric_fog_length = 160
	_amb.volumetric_fog_sky_affect = 0.0
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.5
	_amb.ssao_radius = 1.4
	_amb.ssao_intensity = 2.5
	var we := WorldEnvironment.new()
	we.environment = _amb
	add_child(we)
	_montanhas([[620.0, 90.0, 20.0], [950.0, 190.0, 45.0]], Color(0.70, 0.52, 0.38), Color(0.40, 0.32, 0.30), 37)
	_nevoa = _volume_nevoa(Vector3(240, 22, 420), Vector3(0, 8, -27), 0.075, 3.2, -0.5, Color(1.0, 0.84, 0.64))

func _estrada() -> void:
	var asfalto := StandardMaterial3D.new()
	asfalto.albedo_texture = load("res://texturas/concreto.png")
	asfalto.albedo_color = Color(0.36, 0.34, 0.33)
	asfalto.uv1_scale = Vector3(4, 120, 1)
	asfalto.roughness = 0.95
	var pl := PlaneMesh.new()
	pl.size = Vector2(6.6, 400)
	l._malha(l, pl, Vector3(0, 0.03, -27), asfalto)
	var faixa := l._cor(Color(0.72, 0.62, 0.34), 0.0, 0.95)
	var z := 160.0
	while z > -215:
		if _rng.randf() < 0.75:
			l._bloco(l, Vector3(0, 0.04, z), Vector3(0.14, 0.012, 2.6), faixa, false)
		z -= 6.5
	# postes de luz sem fio nenhum aceso
	var mad := Sala.velho("madeira")
	for k in 12:
		var g := l._grupo(Vector2(-7.5, 150 - k * 30))
		var torto := _rng.randf_range(-0.07, 0.07) if k != 5 else 0.5
		g.rotation.z = torto
		l._bloco(g, Vector3(0, 3.9, 0), Vector3(0.24, 8.2, 0.24), mad)
		l._bloco(g, Vector3(0, 7.3, 0), Vector3(2.0, 0.16, 0.16), mad, false)
		_obstaculo(-7.5, 150 - k * 30, 0.3)
	for q: Array in [[2.4, 96, 0.4, Color(0.42, 0.16, 0.12)], [-3.4, 62, -0.7, Color(0.24, 0.30, 0.34)], [-2.6, -22, 1.4, Color(0.45, 0.42, 0.36)], [3.6, -58, 0.2, Color(0.20, 0.27, 0.22)], [-12, -84, 2.2, Color(0.42, 0.33, 0.18)]]:
		_carro(Vector2(q[0], q[1]), q[2], q[3])
	# marcas de pneu frescas, que saem da estrada e vao ate o caminhao
	var terra := l._cor(Color(0.10, 0.075, 0.055), 0.0, 1.0)
	for s: float in [-0.95, 0.95]:
		for k in 46:
			var zz := 112.0 - k * 2.0
			var x := 1.6 + s + smoothstep(50.0, 26.0, zz) * 4.9
			l._bloco(l, Vector3(x, altura(x, zz) + 0.055, zz), Vector3(0.30, 0.012, 1.7), terra, false)

func _carro(p: Vector2, giro: float, cor: Color) -> void:
	var g := l._grupo(p, giro)
	l._sedan(g, cor * 1.6)
	batentes.append(Rect2(p - Vector2(1.7, 1.7), Vector2(3.4, 3.4)))
	_obstaculo(p.x, p.y, 1.7)

## O caminhao da Genesis: cabine a norte, bau atras, a porta do bau virada para a estrada.
func _caminhao() -> void:
	var g := l._grupo(CAMINHAO)
	var verde := Sala.velho("metal").duplicate() as ShaderMaterial
	verde.set_shader_parameter("cor", Color(0.42, 0.50, 0.40))
	verde.set_shader_parameter("musgo", 0.0)
	var escuro := Sala.velho("escuro")
	l._bloco(g, Vector3(0, 0.75, 0), Vector3(2.3, 0.3, 7.4), escuro)
	l._bloco(g, Vector3(0, 1.75, -2.85), Vector3(2.4, 1.8, 1.7), verde)                       # cabine
	l._bloco(g, Vector3(0, 2.15, -3.72), Vector3(2.1, 0.75, 0.05), l._cor(Color(0.05, 0.06, 0.07), 0.0, 0.2), false)
	l._bloco(g, Vector3(0, 3.35, 1.0), Vector3(2.5, 0.1, 5.4), verde)                         # teto do bau
	l._bloco(g, Vector3(0, 1.0, 1.0), Vector3(2.5, 0.2, 5.4), verde)
	l._bloco(g, Vector3(1.2, 2.2, 1.0), Vector3(0.1, 2.4, 5.4), verde)
	for z: float in [-1.65, 3.65]:
		l._bloco(g, Vector3(0, 2.2, z), Vector3(2.5, 2.4, 0.1), verde)
	for z: Array in [[-0.95, 1.4], [2.95, 1.4]]:
		l._bloco(g, Vector3(-1.2, 2.2, z[0]), Vector3(0.1, 2.4, z[1]), verde)
	_lona = Node3D.new()                                # a porta lateral, que cai com a pancada
	_lona.position = Vector3(-1.24, 1.05, 1.0)
	g.add_child(_lona)
	l._bloco(_lona, Vector3(0, 1.15, 0), Vector3(0.09, 2.3, 2.5), verde, false)
	l._placa(_lona, "GÊNESIS", Vector3(-0.06, 1.55, 0), 0.0050, Color(0.92, 0.90, 0.80), Vector3(0, -PI / 2, 0))
	for k in 3:                                         # o simbolo: tres aneis abertos
		var a := TorusMesh.new()
		a.inner_radius = 0.13 + k * 0.09
		a.outer_radius = 0.16 + k * 0.09
		l._malha(_lona, a, Vector3(-0.06, 0.85, 0), l._cor(Color(0.92, 0.90, 0.80)), Vector3(0, 0, PI / 2)).scale = Vector3(1, 0.2, 1)
	for x: float in [-1.0, 1.0]:
		for z: float in [-2.7, 1.6, 2.8]:
			l._roda(g, Vector3(x, 0.45, z), 0.48, 0.34, l._cor(Color(0.05, 0.05, 0.05))).rotation.z = PI / 2
	var pisca := l._luz(g, Vector3(-1.1, 2.9, -3.0), Color(1, 0.55, 0.12), 1.6, 7.0)
	pisca.set_meta("pisca", true)
	_folhas.append(pisca)
	l._modelo(g, "Caixote", Vector3(0.6, 1.1, 2.6), Vector3(0, 0.4, 0))
	l._modelo(g, "Barril", Vector3(0.6, 1.1, -0.9))
	batentes.append(Rect2(CAMINHAO - TAM_CAMINHAO / 2, TAM_CAMINHAO))
	for z: float in [-3.0, -1.0, 1.0, 3.0]:
		_obstaculo(CAMINHAO.x, CAMINHAO.y + z, 1.35)
	alicate = l._ponto(g, Vector3(-0.7, 1.45, 1.0), "Segure para pegar o alicate", 0.8, 2.6)
	l._bloco(alicate, Vector3(0.2, -0.2, 0), Vector3(0.05, 0.05, 0.75), l._cor(Color(0.70, 0.10, 0.06)), false, Vector3(0, 0.2, 0))
	l._bloco(alicate, Vector3(0.3, -0.2, 0), Vector3(0.05, 0.05, 0.75), l._cor(Color(0.70, 0.10, 0.06)), false, Vector3(0, -0.1, 0))
	l._bloco(alicate, Vector3(0.25, -0.2, -0.42), Vector3(0.12, 0.05, 0.2), Kit.material("metal"), false)
	l._luz(alicate, Vector3(-0.2, 0.7, 0), Color(1, 0.85, 0.6), 0.9, 3.5)
	alicate.usado.connect(_pegar)
	buzina = l._ponto(g, Vector3(-1.45, 1.5, -2.85), "Segure para buzinar", 0.7, 2.4)
	buzina.usado.connect(_buzinar)
	porta = l._ponto(g, Vector3(-1.5, 1.3, 1.0), "Segure para forçar a porta", 3.0 if Nivel.paz() else 9.0, 2.4)
	porta.girou.connect(func() -> void:
		davi._tocar(Kit.som("manivela"), -8, 0.7)
		if not Nivel.paz() and porta.progresso > 0.3:
			provocado = true
			Ruido.emitir(davi.global_position, 24.0))
	porta.usado.connect(_abrir_porta)

func _portao() -> void:
	var l_ := []
	var x := -88.0
	while x < 88:
		if absf(x) > 3.2:
			l_.append(Transform3D(Basis().scaled(Vector3(1.02, 1.25, 1)), Vector3(x, altura(x, PORTAO.y) - 0.05, PORTAO.y)))
		x += 2.0
	_espalhar("Grade", l_)
	for s in [-1, 1]:
		_parede(Vector3(s * 47, 3, PORTAO.y), Vector3(88, 12, 0.4))
	var g := l._grupo(PORTAO)
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(s * 3.3, 2.0, 0), Vector3(0.6, 4.4, 0.6), Sala.velho("concreto"))
		var f := Node3D.new()
		f.position = Vector3(s * 3.0, 0, 0)
		g.add_child(f)
		for k in 7:
			l._bloco(f, Vector3(-s * (0.2 + k * 0.42), 1.5, 0), Vector3(0.05, 2.8, 0.05), Kit.material("metal"), false)
		for y: float in [0.3, 1.5, 2.8]:
			l._bloco(f, Vector3(-s * 1.45, y, 0), Vector3(2.9, 0.07, 0.07), Kit.material("metal"), false)
		f.set_meta("lado", s)
		_folhas.append(f)
	_parede(Vector3(0, 3, PORTAO.y), Vector3(6.2, 12, 0.3))
	_barra = get_child(get_child_count() - 1)
	_barra.collision_layer = 8
	l._bloco(g, Vector3(0, 4.6, 0), Vector3(7.4, 0.9, 0.14), l._cor(Color(0.16, 0.26, 0.20)), false)
	l._placa(g, tr("CIDADE  2 km"), Vector3(0, 4.6, 0.10), 0.0075, Color(0.88, 0.86, 0.76))
	corrente = l._ponto(g, Vector3(0, 1.4, 0.3), "Segure para cortar a corrente", 5.0, 3.0)
	for k in 6:
		l._bloco(corrente, Vector3(-0.3 + k * 0.12, 0.05 * sin(k * 1.8), -0.2), Vector3(0.13, 0.05, 0.05), Kit.material("latao"), false, Vector3(k * 1.5, 0, 0.3))
	corrente.girou.connect(func() -> void:                          # o ferro range, e ele escuta
		davi._tocar(Kit.som("corrente"), -4, randf_range(0.9, 1.1))
		Ruido.emitir(davi.global_position, 24.0))
	corrente.usado.connect(_cortar)
	trancado = l._ponto(g, Vector3(0, 1.4, 0.3), "Olhar a corrente", 0.0, 3.0)
	trancado.usado.connect(func() -> void: legenda.emit("A corrente é grossa demais para as mãos. O caminhão da Gênesis, lá atrás na estrada, deve ter um alicate.", 6.0))

## So a silhueta: predios de janelas escuras, longe, na poeira.
func _cidade() -> void:
	var m := l._cor(Color(0.30, 0.25, 0.23), 0.0, 1.0)
	for k in 34:
		var p := Vector2(_rng.randf_range(-150, 150), _rng.randf_range(-430, -330))
		if absf(p.x) < 9:
			continue
		var h := _rng.randf_range(14, 52) * (1.0 - absf(p.x) / 260.0)
		var mi := l._bloco(l, Vector3(p.x, h / 2 - 3, p.y), Vector3(_rng.randf_range(12, 24), h, 16), m, false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var chao := PlaneMesh.new()
	chao.size = Vector2(900, 900)
	var mato: StandardMaterial3D = Kit.material("mato").duplicate()
	mato.albedo_color = Color(0.62, 0.48, 0.30)
	mato.roughness = 1.0
	mato.metallic_specular = 0.1
	l._malha(l, chao, Vector3(0, -2.6, -230), mato).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _mato() -> void:
	var cap := []
	for i in 26000:
		var x := _rng.randf_range(-62, 62)
		var z := _rng.randf_range(-210, 165)
		if absf(x) < 4.4 + _rng.randf() * 3.0 or Vector2(x, z).distance_to(CAMINHAO) < 5.5:
			continue
		var t := _tr(x, z, _rng.randf_range(0.7, 1.4))
		if Vector2(x, z).distance_to(Vento.POSTO) > 3.6 and Vector2(x, z).distance_to(Vento.PASTO) > 2.4 and not Patio.sem_grama(Vector2(x, z)) and Vector2(x, z).distance_to(Carga.ONDE) > 5.0 and Vector2(x, z).distance_to(Meio.ONDE) > 2.0:
			cap.append(t)
	_espalhar("capim", cap, 52.0, false, Color(3.4, 2.3, 0.9))
	var corpo := StaticBody3D.new()
	add_child(corpo)
	for nome in ["pedra1", "pedra2"]:
		var li := []
		for i in 34:
			var p := Vector2((1 if _rng.randf() < 0.5 else -1) * _rng.randf_range(10, 80), _rng.randf_range(-200, 150))
			if p.distance_to(CAMINHAO) < 20 or absf(p.y - PORTAO.y) < 5:
				continue
			var e := _rng.randf_range(0.8, 2.2)
			var t := _tr(p.x, p.y, e, 0.2, 0.3)
			if Vento.limpo(p) or Patio.limpo(p) or p.distance_to(Carga.ONDE) < 7.0 or p.distance_to(Meio.ONDE) < 5.0:
				continue
			li.append(t)
			var f := CollisionShape3D.new()
			f.shape = Kit.casco(nome)
			f.transform = t
			corpo.add_child(f)
			_obstaculo(p.x, p.y, e * 0.8)
		_espalhar(nome, li, 0.0, true, Color(1.25, 1.05, 0.85))
	var arv := []
	for i in 60:
		var p := Vector2((1 if _rng.randf() < 0.5 else -1) * _rng.randf_range(16, 100), _rng.randf_range(-215, 160))
		if p.distance_to(CAMINHAO) < 24 or absf(p.y - PORTAO.y) < 5:
			continue
		var e := _rng.randf_range(0.6, 1.0)
		var t := _tr(p.x, p.y, e, 0.2, 0.05)
		if Vento.limpo(p) or Patio.limpo(p) or p.distance_to(Carga.ONDE) < 7.0 or p.distance_to(Meio.ONDE) < 5.0:
			continue
		arv.append(t)
		_tronco_fisico(corpo, p.x, p.y, e)
	_espalhar("arvore3", arv, 0.0, true, Color(1.3, 1.1, 0.8))
	_encher.call_deferred()

## O pasto seco: moitas de espinho, pedras e galhos ate a beira do asfalto.
func _encher() -> void:
	_miudezas(Rect2(-15, -205, 30, 362), func(p: Vector2, _n: String) -> bool: return absf(p.x) > 4.3 + absf(sin(p.y * 0.7)) and p.distance_to(CAMINHAO) > 5.0 and absf(p.y - PORTAO.y) > 1.2, {
		"arbusto2": [260, 0.6, 1.3, Color(1.9, 1.5, 1.1), 90.0], "capim": [1500, 0.35, 0.8, Color(3.4, 2.3, 0.9), 52.0], "pedra1": [900, 0.06, 0.26, Color(1.25, 1.05, 0.85), 50.0], "galhos": [120, 0.6, 1.0, Color(1.7, 1.4, 1.1), 50.0]})
	_miudezas(Rect2(-66, -210, 132, 372), func(p: Vector2, nome: String) -> bool:
		var beira := 3.7 if nome in ["folhas_chao", "pedra1"] else 5.2
		return absf(p.x) > beira and p.distance_to(CAMINHAO) > 5.0 and absf(p.y - PORTAO.y) > 1.2 and p.distance_to(Vento.POSTO) > 4.0 and p.distance_to(Vento.PASTO) > 3.0 and not Patio.sem_grama(p) and p.distance_to(Carga.ONDE) > 5.5 and p.distance_to(Meio.ONDE) > 3.0, {
		"arbusto2": [1500, 0.7, 1.9, Color(1.9, 1.5, 1.1), 90.0], "arbusto1": [500, 0.5, 1.0, Color(2.2, 1.5, 0.7), 80.0], "galhos": [380, 0.6, 1.2, Color(1.7, 1.4, 1.1), 50.0],
		"toco": [60, 0.7, 1.4, Color(1.6, 1.3, 1.1), 0.0], "pedra1": [2600, 0.08, 0.36, Color(1.25, 1.05, 0.85), 60.0], "folhas_chao": [900, 0.8, 1.5, Color(1.5, 1.2, 0.9), 34.0]})

# ---------- estado ----------

func repor() -> void:
	super()
	tonto = 0.0
	provocado = false
	var s: int = Missoes.passo[missao]
	alicate.ativo = s == 3
	alicate.visible = s <= 3
	porta.ativo = false
	corrente.ativo = s == 4
	corrente.visible = s <= 4
	trancado.ativo = s < 4
	_lona.rotation.z = 1.75 if s >= 3 else 0.0
	_abrir_portao(s >= 5)
	if bicho.ativo:
		bicho.dormir()
	bicho.comecar(ROTA, 2 if davi.global_position.z > 40 else 0)
	vento.repor()
	patio.repor()

func _abrir_portao(sim: bool) -> void:
	_barra.collision_layer = 0 if sim else 8
	for f in _folhas:
		if f.has_meta("lado"):
			f.rotation.y = -float(f.get_meta("lado")) * 1.7 if sim else 0.0

func levando() -> Array:
	return ([tr("Alicate de corte")] if Missoes.passo[missao] == 4 else []) + vento.levando() + patio.levando()

func alvo(id: String) -> Vector2:
	if id == Vento.MISSAO:
		return vento.alvo()
	if id == Patio.MISSAO:
		return patio.alvo()
	if id == Carga.MISSAO and Missoes.achada(id) and not Missoes.feita(id):
		return Carga.ONDE + Vector2(-2.6, -2.4)
	if id == Meio.MISSAO and Missoes.achada(id) and not Missoes.feita(id):
		return Meio.ONDE
	if id == Cercado.MISSAO and Missoes.achada(id) and not Missoes.feita(id):
		return Cercado.ONDE
	if id != missao:
		return Vector2.INF
	match Missoes.passo[id]:
		1: return Vector2(0, CAMINHAO.y + 24)
		2, 3: return CAMINHAO + Vector2(-2.6, 1)
		4: return PORTAO
		5: return Vector2(0, FIM_Z)
	return Vector2.INF

func folha() -> Dictionary:
	return {"area": Rect2(-70, -146, 140, 276), "mato": 150, "vias": [[Vector2(0, 128), Vector2(0, -145)]],
		"marcas": [["Caminhão da Gênesis", CAMINHAO], ["Portão", PORTAO]] + ([["Posto do tempo", Vento.POSTO]] if Missoes.passo["vento"] > 2 else []) + ([["Pátio de carga", Patio.AREA.get_center()]] if Missoes.passo["pingo"] >= 0 else []), "saidas": [["Aldeia do Rio", COMECO + Vector2(4.6, 3.0)], ["Cidade Abandonada", Vector2(0, FIM_Z)]]}

func guia(id: String) -> PackedVector2Array:
	var a := alvo(id)
	if a == Vector2.INF:
		return PackedVector2Array()
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	if p.distance_to(a) < 10 or id == Vento.MISSAO or id == Patio.MISSAO and p.x > Patio.ENTRADA.x:
		return PackedVector2Array([p, a])
	if id == Patio.MISSAO:                           # so se entra pelo portico
		return PackedVector2Array([p, Patio.ENTRADA, a])
	return PackedVector2Array([p, Vector2(0, move_toward(p.y, a.y, minf(absf(p.x), 12.0))), Vector2(0, a.y), a])

func em_perigo() -> bool:
	return bicho.cacando() or patio.pingo.cacando()

## Ele nao passa do portao nem sobe as encostas.
func desviar(p: Vector3, raio: float) -> Vector3:
	p = super(p, raio)
	return Vector3(clampf(p.x, -80, 80), p.y, clampf(p.z, PORTAO.y + 3.0, 128))

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	var s: int = Missoes.passo[missao]
	for f in _folhas:
		if f.has_meta("pisca"):
			f.visible = fmod(_t, 1.4) < 0.7
	_vigiar(dt, p)
	vento.vigiar(dt, p)
	patio.vigiar(dt, p)
	porta.ativo = s == 2 and tonto <= 0 and not bicho.cacando()
	if s in [2, 3] and p.z < PORTAO.y + 14:
		_dizer("tranca", "O portão da cidade está acorrentado. O alicate está no caminhão, lá atrás na estrada.", 6.0)
	buzina.ativo = s == 2 and not Nivel.paz() and tonto <= 0 and not bicho.cacando()
	if s == 1:
		if p.z < 108:
			_dizer("pneu", "Marcas de pneu. São de hoje.", 4.0)
		if p.z < CAMINHAO.y + 26:
			Missoes.avancar(missao, 1)
			abrigar(Vector2(0, CAMINHAO.y + 32))
			legenda.emit("Um caminhão com o motor ainda morno. A porta está emperrada.", 5.0)
			get_tree().create_timer(5.4, false).timeout.connect(func() -> void: _dizer("portas", "Dá para forçar a porta com as mãos, mas demora. Ou buzine e deixe o Carnotauro bater nela.", 6.0))
	elif s >= 5 and p.z < FIM_Z and not eventos.has("fim"):
		eventos["fim"] = true
		Missoes.avancar(missao, 5)
		Missoes.achar("mesa")
		guardar()
		terminou.emit()

func _vigiar(dt: float, p: Vector3) -> void:
	bicho.sossego = Missoes.passo[missao] < 2 or Missoes.passo[missao] == 2 and not provocado or Missoes.passo[missao] >= 5 and p.z < PORTAO.y      # antes do caminhao, so se ve ao longe
	if not bicho.ativo:
		bicho.ao_longe(dt)
		if bicho._onde.distance_to(Vector2(p.x, p.z)) < 85 and bicho._onde.distance_to(Vector2(p.x, p.z)) > 28:
			bicho.acordar(p)
		return
	var d := bicho.distancia(p)
	_bate -= dt
	if d < 36 and _bate < 0 and not davi.morto:
		var k := 1.0 - d / 36.0
		_bate = lerpf(1.35, 0.62, k)
		_coracao.volume_db = lerpf(-22, -5, k)
		_coracao.play()
	if tonto > 0:
		tonto -= dt
		if tonto <= 0:
			bicho.ocupado = false
			bicho._largar(p)
		return
	if bicho.estado != Predador.ATAQUE or bicho.ocupado or bicho.destino == Vector3.INF or bicho.vel < 5.0 or bicho.t < 0.5:
		return
	var nariz := bicho.global_position + bicho.frente() * 1.6
	for q in batentes:
		if q.grow(0.5).has_point(Vector2(nariz.x, nariz.z)):
			_bater(q)
			return

func _buzinar() -> void:
	buzina.progresso = 0
	provocado = true
	bicho.sossego = false
	davi._tocar(Kit.som("buzina"), 2, 1.0)
	if not bicho.ativo:
		bicho.acordar(davi.global_position)
	bicho.atencao = 1.0
	bicho.ultimo = davi.global_position
	bicho.ocupado = false
	bicho._alertar()
	_dizer("buzina", "Ele ouviu. Fique na frente da porta e só saia de lado quando ele estiver perto.", 5.0)

## A cabeca encontra a lata: ele fica tonto alguns segundos e desiste.
func _bater(q: Rect2) -> void:
	batidas += 1
	tonto = 4.0
	bicho.parar()
	bicho.ocupado = true
	bicho._acao += 1
	bicho.anim.speed_scale = 0.7
	bicho.anim.play("Alerta", 0.1)
	bicho.falar("batida", 12)
	davi.cam.tremor = maxf(davi.cam.tremor, 1.1)
	if q.has_point(CAMINHAO) and Missoes.passo[missao] == 2:
		_abrir_porta()
	else:
		_dizer("tonto", "Ele bateu. Aproveite enquanto está tonto.", 4.0)

func _abrir_porta() -> void:
	if not Missoes.avancar(missao, 2):
		return
	create_tween().tween_property(_lona, "rotation:z", 1.75, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	alicate.ativo = true
	abrigar(Vector2(0, CAMINHAO.y + 32))
	legenda.emit("A porta cedeu.", 3.0)

func _pegar() -> void:
	if Missoes.passo[missao] != 3:
		return
	alicate.ativo = false
	alicate.visible = false
	davi._tocar(Kit.som("item"), -6, 1)
	Missoes.avancar(missao, 3)
	corrente.ativo = true
	trancado.ativo = false
	guardar()
	legenda.emit("Alicate de corte. No baú, jaulas vazias com o símbolo da Gênesis.", 5.5)

func _cortar() -> void:
	if not Missoes.avancar(missao, 4):
		return
	corrente.ativo = false
	corrente.visible = false
	davi._tocar(Kit.som("porta"), 0, 0.9)
	_barra.collision_layer = 0
	for f in _folhas:
		if f.has_meta("lado"):
			create_tween().tween_property(f, "rotation:y", -float(f.get_meta("lado")) * 1.7, 1.6).set_trans(Tween.TRANS_SINE)
	abrigar(PORTAO + Vector2(0, -4))
	legenda.emit("A cidade. Nenhuma janela acesa, a não ser uma.", 5.0)
