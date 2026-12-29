class_name Cerca
extends Passagem
## Missao 1. A cerca eletrica entre o acampamento e a floresta: desligar, atravessar antes que ela volte,
## perder a mochila para os Deinonychus e encarar os que ficaram.

const LINHA := -40.0                            # z da cerca
const PORTAO := Vector2(0, -36.5)
const CAIXA := Vector2(9, -37.4)
const ROMBO := Vector2(37, -40)
const SAIDA := Vector2(0, -122)
const VISITA := -4.0                            # x por onde o T. rex chega ate a cerca, na abertura
const DESLIGADA := [40.0, 34.0, 27.0, 22.0]     # segundos sem energia, por dificuldade
const REGRA_FIO := "A cerca está ligada.\nDesligue na caixa e passe antes que ela volte."
const REGRA := "O Deinonychus ataca quem foge ou lhe dá as costas.\nPare, acenda a lanterna e olhe para ele."

var caminho: Array[Vector2] = [Vector2(0, 30), Vector2(-5, 8), Vector2(3, -14), Vector2(0, -36), Vector2(9, -35.5), Vector2(37, -36), Vector2(37, -46), Vector2(26, -62), Vector2(8, -82), Vector2(-4, -102), Vector2(0, -124)]
var ligada := true
var volta := 0.0                                # segundos ate a energia voltar
var alavanca: Ponto
var bichos: Array[Vulto] = []
var visita: Vulto                               # so aparece na cena de abertura (Encontros)
var atacando := -1                              # qual deles vem agora
var olhado := 0.0
var espantados := 0
var _fuga := 0.0
var _choque := 0.0
var _lampadas: Array[OmniLight3D] = []
var _aceso: StandardMaterial3D
var _barra: StaticBody3D
var _zumbido: Array[AudioStreamPlayer3D] = []
var _faisca: CPUParticles3D
var _folha: Node3D
var _saco: Node3D
var _r := FastNoiseLite.new()

func _alt(x: float, z: float) -> float:
	var h := _r.get_noise_2d(x, z) * 2.6
	h = lerpf(0.0, h, smoothstep(2.0, 12.0, minf(_ate(Vector2(x, z)), absf(z - LINHA) + 1.0)))
	return h + pow(maxf(0.0, absf(x) - 52.0) / 14.0, 2.0) * 5.0

func _ate(p: Vector2) -> float:
	var m := 1e9
	for i in caminho.size() - 1:
		m = minf(m, p.distance_to(Geometry2D.get_closest_point_to_segment(p, caminho[i], caminho[i + 1])))
	return m

func piso(p: Vector3) -> Array:
	return ["Trilha", 1.0] if _ate(Vector2(p.x, p.z)) < 1.6 else ["Capim", 0.9]

func _ready() -> void:
	numero = 6
	missao = "cerca"
	meia = 78.0
	z_sul = 44.0
	z_norte = -140.0
	seguro = Vector2(0, 28)
	_rng.seed = 23
	_r.seed = 8
	_r.frequency = 0.035
	_noite()
	_amb.fog_density = 0.0090                        # aqui ele precisa aparecer do outro lado dos fios
	_amb.volumetric_fog_density = 0.0085
	_malha_do_chao(_chao(), func(x: float, z: float) -> Color: return Color(1.0 - smoothstep(0.8, 2.6, _ate(Vector2(x, z)) + _r.get_noise_2d(x * 9, z * 9)), 0, 0))
	_fechar(12.0)
	_volume_nevoa(Vector3(150, 12, 190), Vector3(0, 4, -48), 0.020, 2.8, -0.5, Color(0.50, 0.80, 0.80))
	_montanhas([[330.0, 62.0, 8.0], [560.0, 125.0, 20.0], [900.0, 235.0, 45.0]], Color(0.075, 0.185, 0.195), Color(0.030, 0.068, 0.078))
	_mata()
	_montar_pecas()
	_erguer_cerca()
	_criar_davi(seguro, 0)
	Rugidos.criar(self, davi, ["rugido", "bramido"], 50, 110)
	for i in 3:
		var v := _novo("deinonychus", _em(Vector2(20 - i * 6, -80)), 1.25)
		v.desviar = desviar
		v.corpo = 0.4
		v.visible = false
		bichos.append(v)
	visita = _novo("trex", _em(Vector2(VISITA, -70)))
	visita.visible = false
	visita.chegou.connect(func() -> void: visita.visible = false)
	Kit.fonte(self, "insetos_loop", -18).play()
	Kit.fonte(self, "vento_loop", -15).play()
	Missoes.achar(missao)
	Missoes.seguida = missao
	repor()

func _mata() -> void:
	var arv := {"arvore1": [], "arvore2": []}
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var postos: Array[Vector2] = []
	for i in 1500:
		var p := Vector2(_rng.randf_range(-74, 74), _rng.randf_range(-136, 42))
		var perto := _ate(p)
		if perto < 3.6 or absf(p.y - LINHA) < 5.5 or postos.any(func(q: Vector2) -> bool: return q.distance_squared_to(p) < 9.0):
			continue
		postos.append(p)
		var e := _rng.randf_range(0.8, 1.35)
		var qual := "arvore1" if _rng.randf() < 0.5 else "arvore2"
		var lugar := _tr(p.x, p.y, e, 0.1, 0.05)
		if absf(p.x - VISITA) < 4.5 and p.y < LINHA and p.y > -78:       # por aqui passa o T. rex
			continue
		arv[qual].append(lugar)
		_tronco_fisico(corpo, p.x, p.y, e)
	for a in arv:
		_espalhar(a, arv[a])
	var sam := []
	var cap := []
	for i in 9000:
		var p := Vector2(_rng.randf_range(-50, 60), _rng.randf_range(-134, 40))
		if _ate(p) < 1.5 or absf(p.y - LINHA) < 0.7:
			continue
		if i % 6 == 0:
			sam.append(_tr(p.x, p.y, _rng.randf_range(0.7, 1.4), 0.04, 0.15))
		else:
			cap.append(_tr(p.x, p.y, _rng.randf_range(0.5, 1.1)))
	_espalhar("samambaia", sam, 60.0, false)
	_espalhar("capim", cap, 38.0, false)

## Postes, oito fios e, no meio, um portao com corrente. A leste, uma arvore caiu por cima dos fios.
func _erguer_cerca() -> void:
	var metal := Sala.velho("metal")
	var escuro := Sala.velho("escuro")
	_aceso = l._cor(Color(1, 0.12, 0.05), 3.0)
	var x := -66.0
	while x <= 66.0:
		if absf(x) > 2 and absf(x - ROMBO.x) > 2.5:
			var g := l._grupo(Vector2(x, LINHA))
			l._bloco(g, Vector3(0, 1.9, 0), Vector3(0.18, 4.2, 0.18), metal, false)
			for k in 8:
				l._roda(g, Vector3(0, 0.35 + k * 0.45, 0.12), 0.045, 0.1, l._cor(Color(0.85, 0.85, 0.80)))
			if int(x + 66) % 12 == 0:
				l._bola(g, Vector3(0, 4.1, 0), 0.10, _aceso)
				_lampadas.append(l._luz(g, Vector3(0, 4.0, 0.3), Color(1, 0.15, 0.06), 1.1, 7.0))
		x += 6.0
	for lado: Array in [[-66.0, ROMBO.x - 1.6], [ROMBO.x + 1.6, 66.0]]:
		var m: float = (lado[0] + lado[1]) / 2
		var w: float = lado[1] - lado[0]
		for k in 8:
			l._bloco(l, Vector3(m, 0.35 + k * 0.45, LINHA), Vector3(w, 0.022, 0.022), metal, false)
		var c := StaticBody3D.new()
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(w, 9, 0.3)
		f.shape = s
		c.collision_layer = 8
		c.position = Vector3(m, 3, LINHA)
		c.add_child(f)
		add_child(c)
	_parede(Vector3(ROMBO.x, 2, LINHA), Vector3(3.4, 9, 0.3))                  # so barra enquanto ha energia
	_barra = get_child(get_child_count() - 1)
	_barra.collision_layer = 8
	# o rombo: fios soltos, um tronco caido e faiscas
	var r := l._grupo(ROMBO)
	for k in 6:
		var s := -1.0 if k % 2 else 1.0
		l._bloco(r, Vector3(s * 1.35, 0.5 + k * 0.4, 0.1), Vector3(0.02, 0.9, 0.02), metal, false, Vector3(0.3, 0, s * 0.7))
	l._roda(r, Vector3(3.2, 0.9, -1.2), 0.24, 7.5, Kit.material("casca"), 0.16).rotation = Vector3(1.32, 0.25, 0)
	_faisca = CPUParticles3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.018
	bm.height = 0.036
	bm.radial_segments = 4
	bm.rings = 2
	bm.material = l._cor(Color(0.7, 0.88, 1.0), 6.0)
	_faisca.mesh = bm
	_faisca.amount = 26
	_faisca.lifetime = 0.7
	_faisca.explosiveness = 0.8
	_faisca.direction = Vector3(-1, 0.6, 0.2)
	_faisca.spread = 50
	_faisca.initial_velocity_min = 1.5
	_faisca.initial_velocity_max = 4.0
	_faisca.position = Vector3(1.2, 1.4, 0.1)
	r.add_child(_faisca)
	_lampadas.append(l._luz(r, Vector3(0.8, 1.5, 0.5), Color(0.6, 0.8, 1.0), 1.4, 6.0))
	# portao principal
	var g := l._grupo(Vector2(0, LINHA))
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(s * 2.1, 2.2, 0), Vector3(0.4, 4.6, 0.4), Sala.velho("concreto"), false)
		l._bloco(g, Vector3(s * 0.98, 1.6, 0), Vector3(1.85, 3.1, 0.09), escuro, false)
	l._bloco(g, Vector3(0, 1.4, 0.1), Vector3(0.7, 0.14, 0.08), l._cor(Color(0.55, 0.5, 0.4)), false, Vector3(0, 0, 0.25))
	l._bloco(g, Vector3(0, 2.45, 0.09), Vector3(1.7, 0.75, 0.05), l._cor(Color(0.85, 0.66, 0.12)), false)
	l._placa(g, tr("PERIGO"), Vector3(0, 2.58, 0.13), 0.0042, Color(0.05, 0.05, 0.05))
	l._placa(g, tr("10.000 V"), Vector3(0, 2.26, 0.13), 0.0030, Color(0.05, 0.05, 0.05))
	l._luz(g, Vector3(0, 4.0, 1.2), Color(1, 0.75, 0.42), 1.6, 9.0)
	# a caixa de forca, com o cabo amarelo que leva ate ela
	var q := l._grupo(CAIXA)
	l._bloco(q, Vector3(0, 0.95, -0.4), Vector3(1.0, 1.9, 0.5), escuro)
	l._bloco(q, Vector3(0, 1.45, -0.13), Vector3(0.7, 0.5, 0.04), metal, false)
	_folha = Node3D.new()
	_folha.position = Vector3(0, 1.15, -0.1)
	q.add_child(_folha)
	l._bloco(_folha, Vector3(0, 0.18, 0.1), Vector3(0.09, 0.42, 0.09), l._cor(Color(0.75, 0.10, 0.06)), false)
	l._luz(q, Vector3(0, 2.4, 0.7), Color(1, 0.75, 0.42), 1.5, 7.0)
	for k in 9:
		l._bloco(l, _em(Vector2(k * 0.95 + 0.5, LINHA + 2.4 + sin(k * 1.4) * 0.3), 0.05), Vector3(1.05, 0.06, 0.06), l._cor(Color(0.85, 0.66, 0.12)), false, Vector3(0, cos(k * 1.4) * 0.35, 0))
	alavanca = l._ponto(q, Vector3(0, 1.1, 0.2), "Segure para desligar a cerca", 0.9, 2.2)
	alavanca.usado.connect(_desligar)
	for p: Vector2 in [Vector2(-10, LINHA), Vector2(14, LINHA), ROMBO]:
		var z := Kit.fonte3d(self, 26, -8)
		z.position = Vector3(p.x, 1.5, p.y)
		z.unit_size = 4.0
		z.stream = Kit.som("cerca_loop")
		z.play()
		_zumbido.append(z)
	# do outro lado, a estrada velha
	var pl := l._grupo(SAIDA + Vector2(2.6, 1))
	l._bloco(pl, Vector3(0, 0.9, 0), Vector3(0.1, 1.9, 0.1), Sala.velho("madeira"))
	l._bloco(pl, Vector3(0, 1.7, 0.06), Vector3(1.5, 0.45, 0.05), Sala.velho("madeira"), false)
	l._placa(pl, tr("FLORESTA"), Vector3(0, 1.7, 0.10), 0.0030, Color(0.85, 0.80, 0.65))
	l._luz(pl, Vector3(-1.5, 2.2, 1.0), Color(0.7, 0.85, 1.0), 1.0, 8.0)

## O que ele trouxe do acampamento.
func _encher() -> void:
	for q: Array in [["pedra", 3], ["sinalizador", 2], ["gravador", 1], ["curativo", 1]]:
		Mochila.por(q[0], maxi(0, q[1] - Mochila.itens[q[0]]))
	Mochila.bateria = maxf(Mochila.bateria, 0.8)
	Mochila.guardar()

func desviar(p: Vector3, raio: float) -> Vector3:
	p = super(p, raio)
	return Vector3(p.x, p.y, minf(p.z, LINHA - 2.0))      # a cerca tambem barra os animais

# ---------- a energia ----------

func _energia(sim: bool) -> void:
	ligada = sim
	_barra.collision_layer = 8 if sim else 0
	_faisca.emitting = sim
	_aceso.emission_energy_multiplier = 3.0 if sim else 0.0
	_folha.rotation.x = 0.0 if sim else 1.9
	for q in _lampadas:
		q.visible = sim
	for z in _zumbido:
		z.stream_paused = not sim

func _desligar() -> void:
	alavanca.progresso = 0
	if not ligada:
		return
	alavanca.ativo = false
	volta = DESLIGADA[Nivel.atual]
	_energia(false)
	davi._tocar(Kit.som("porta"), -2, 0.8)
	if Missoes.avancar(missao, 1):
		abrigar(CAIXA + Vector2(0, 1.8))
		legenda.emit("A graxa da alavanca está fresca. Alguém cuida desta cerca.", 5.0)
	_dizer("corre", "A cerca volta sozinha. Vá até o rombo, a leste.")

func _religar() -> void:
	_energia(true)
	alavanca.ativo = Missoes.passo[missao] <= 2
	davi._tocar(Kit.som("choque"), 0, 0.7)
	if Missoes.passo[missao] == 2:
		legenda.emit("A cerca voltou. Desligue de novo.", 4.0)

## Quem encosta nos fios com energia leva um choque e e jogado para tras.
func _encostar(dt: float, p: Vector3) -> void:
	_choque -= dt
	if not ligada or _choque > 0 or absf(p.z - LINHA) > 0.75 or davi.morto:
		return
	if absf(p.x) < 2.2:                               # o portao e de chapa
		return
	_choque = 1.8
	davi._tocar(Kit.som("choque"), 2, 1.0)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.8)
	if davi.ferimentos < Davi.VIDAS - 1:              # machuca, mas nao e o fio que mata
		davi.ferir(1, Vector3(p.x, p.y, LINHA), REGRA_FIO)
	davi.mov.vel = Vector2(0, signf(p.z - LINHA) * 6.0)
	_dizer("fio", "Dez mil volts. Não encoste nos fios.", 4.0)

# ---------- estado ----------

func repor() -> void:
	super()
	atacando = -1
	espantados = 0
	olhado = 0.0
	eventos.erase("roubo")
	davi.controle = true
	for v: Vulto in bichos + [visita]:
		v.parar()
		v.visible = false
	volta = 0.0
	_energia(true)
	var p: int = Missoes.passo[missao]
	if p == 2:                                       # do lado de ca, a cerca comeca ligada
		seguro = CAIXA + Vector2(0, 1.8)
	alavanca.ativo = p <= 2
	if p in [3, 4]:
		Missoes.passo[missao] = 3
	if p <= 4:
		_encher()
	if is_instance_valid(_saco):
		_saco.queue_free()

func alvo(id: String) -> Vector2:
	if id != missao or Missoes.passo[id] > 5 or Missoes.passo[id] < 0:
		return Vector2.INF
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	match Missoes.passo[id]:
		0: return PORTAO
		1: return CAIXA
		2: return CAIXA if ligada else (Vector2(ROMBO.x, ROMBO.y + 3) if p.x < ROMBO.x - 2 else ROMBO + Vector2(0, -4))
		3: return caminho[7]                     # onde eles atacam
		4: return Vector2.INF
	return SAIDA

## Por onde ir ate la, para os pontos no chao.
func guia(id: String) -> PackedVector2Array:
	if id != missao or Missoes.passo[id] not in [0, 3, 5]:
		return PackedVector2Array()
	return Mundo.trecho(Vector2(davi.global_position.x, davi.global_position.z), caminho, alvo(id))

func em_perigo() -> bool:
	return atacando >= 0

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	var s: int = Missoes.passo[missao]
	if volta > 0:
		volta -= dt
		if volta < 6.0 and volta + dt >= 6.0:
			davi._tocar(Kit.som("choque"), -16, 1.5)
			_dizer("seis", "Os fios estalam. Ela vai voltar.", 3.0)
		if volta <= 0:
			_religar()
	_encostar(dt, p)
	for i in _lampadas.size():
		_lampadas[i].light_energy = 1.1 + 0.25 * sin(_t * 13.0 + i)
	if s == 0 and p.z < PORTAO.y + 5:
		Missoes.avancar(missao, 0)
		legenda.emit("Acorrentado. E os fios zumbem: ainda há energia aqui.", 4.5)
	elif s in [1, 2] and p.z < LINHA - 1.5:
		if s == 1:
			Missoes.passo[missao] = 2
		Missoes.avancar(missao, 2)
		volta = minf(volta, 2.5)
		abrigar(ROMBO + Vector2(0, -5))
		_atravessou()
	elif s == 3 and p.z < -62 and not eventos.has("roubo"):
		eventos["roubo"] = true
		_roubar()
	elif s == 4:
		_cercar(dt, p)
	elif s == 5 and p.z < SAIDA.y + 4 and not eventos.has("fim"):
		eventos["fim"] = true
		Missoes.avancar(missao, 5)
		terminou.emit()

## O T. rex da abertura segue para o norte e some: ele nao volta.
func despedir() -> void:
	visita.ir(_em(Vector2(VISITA, -76)), 2.95)
	_dizer("foi", "Os passos se afastam. A cerca segurou.", 4.5)

func _atravessou() -> void:
	var esta := _cena
	await _esperar(4.5)
	if is_inside_tree() and esta == _cena:
		legenda.emit("Ela se ligou sozinha. Ou alguém ligou.", 4.0)

## O primeiro ataque: assobios dos dois lados, um golpe pelas costas, e a mochila vai embora.
func _roubar() -> void:
	var esta := _cena
	var p := davi.global_position
	bichos[1].colocar(_em(Vector2(p.x - 20, p.z - 6)))
	bichos[1].falar("assobio", 10)
	await _esperar(1.6)
	if esta != _cena or not is_inside_tree():
		return
	bichos[2].colocar(_em(Vector2(p.x + 20, p.z - 4)))
	bichos[2].falar("assobio", 10)
	await _esperar(1.5)
	if esta != _cena or not is_inside_tree():
		return
	var ladrao := bichos[0]
	p = davi.global_position
	var tras := Vector2(sin(davi.cam.yaw), cos(davi.cam.yaw))
	ladrao.visible = true
	ladrao.colocar(_em(Vector2(p.x, p.z) + tras * 9.0), p)
	ladrao.ericar(1.0)
	ladrao.falar("rosnado", 8)
	var t := 0.0
	while ladrao.distancia(davi.global_position) > 2.0 and t < 4.0:
		ladrao.ir(davi.global_position, 9.0)
		await get_tree().physics_frame
		if esta != _cena or not is_inside_tree():
			return
		t += get_physics_process_delta_time()
	if Nivel.atual == 3:                              # na primeira missao o susto basta
		davi.ferir(1, ladrao.global_position)
	else:
		davi.cam.golpe((davi.global_position - ladrao.global_position) * Vector3(1, 0, 1))
		davi._tocar(Kit.som("impacto"), -4, 1)
	davi.cam.tremor = 1.2
	ladrao.falar("garra1", 6)
	Mochila.zerar()
	Mochila.bateria = 0.8
	Mochila.guardar()
	_por_saco(ladrao)
	legenda.emit("DAVI — A mochila!", 2.5)
	var fora := Vector2(p.x, p.z) + Vector2(-30, -26)
	ladrao.ir(_em(fora), 8.0)
	await _esperar(3.0)
	if esta != _cena or not is_inside_tree():
		return
	Missoes.avancar(missao, 3)
	legenda.emit("Eles são três. Pare, acenda a lanterna e olhe para quem vier.", 5.0)
	await _esperar(1.5)
	if esta != _cena or not is_inside_tree():
		return
	ladrao.visible = false
	_vir(1, 0.0)

## A mochila vai na boca dele.
func _por_saco(v: Vulto) -> void:
	_saco = Kit.no_osso(v, "mandibula")
	var lona := l._cor(Color(0.15, 0.115, 0.075), 0.0, 0.95)
	var couro := l._cor(Color(0.055, 0.038, 0.028), 0.0, 0.8)
	var m := l._bola(_saco, Vector3(0, 0.16, 0.13), 0.13, lona, 1.25)       # pende da boca pelas alcas
	m.scale = Vector3(0.95, 1, 0.8)
	l._bola(_saco, Vector3(0, 0.23, 0.15), 0.105, couro, 0.8)
	l._bola(_saco, Vector3(0, 0.08, 0.20), 0.07, lona, 0.9)
	for x: float in [-0.05, 0.05]:
		l._bloco(_saco, Vector3(x, 0.17, 0.02), Vector3(0.022, 0.03, 0.24), couro, false)

## O bicho i aparece a 17 m, no rumo dado em relacao a camera (0 e a frente).
func _vir(i: int, rumo: float) -> void:
	atacando = i
	olhado = 0.0
	_fuga = 0.0
	var a := davi.cam.yaw + rumo
	var p := davi.global_position
	var v := bichos[i]
	v.visible = true
	v.colocar(desviar(Vector3(p.x - sin(a) * 17.0, 0, p.z - cos(a) * 17.0), 0.5), p)
	v.ericar(0.5)
	v.falar("assobio", 10)

func _cercar(dt: float, p: Vector3) -> void:
	if atacando < 0 or davi.morto:
		return
	var v := bichos[atacando]
	if _fuga > 0:                                    # recuando
		_fuga -= dt
		if _fuga <= 0:
			if olhado >= 1.0:
				v.visible = false
				v.parar()
				espantados += 1
				if espantados < 2:
					_vir(2, PI)                          # o segundo vem pelas costas
					_dizer("costas", "O assobio veio de trás. Vire-se.", 3.0)
				else:
					atacando = -1
					Missoes.avancar(missao, 4)
					abrigar(Vector2(p.x, p.z))
					legenda.emit("Eles desistiram. Mas levaram tudo.", 4.5)
			else:
				v.ericar(0.6)
		return
	if v.ocupado:
		return
	var d := v.distancia(p)
	var correndo := davi.mov.correndo_de_fato()
	var visto := not correndo and davi.encara(v.global_position + Vector3.UP)
	olhado = clampf(olhado + (dt / 1.6 * (1.0 if davi.lanterna() else 0.4) if visto and d < 18 else -dt * 0.25), 0, 1)
	if olhado >= 1.0:
		_fugir(v, p, 16.0)
		v.falar("garra2", 4)
		return
	if d < 2.3 and not Nivel.paz():
		v.parar()
		v.agir("Golpe", "rosnado", 6)
		davi.ferir(Nivel.dano(1), v.global_position, REGRA)
		_recuo_depois(v)
		return
	if d < 3.6 and Nivel.paz():
		v.parar()
	else:
		v.ir(p, (7.0 if correndo else (0.9 if visto else 2.4)) * Nivel.rapidez())

func _recuo_depois(v: Vulto) -> void:
	await _esperar(0.7)
	if is_inside_tree() and atacando >= 0 and not davi.morto:
		v.ocupado = false
		olhado = 0.0
		_fugir(v, davi.global_position, 13.0)

func _fugir(v: Vulto, p: Vector3, quanto: float) -> void:
	v.ericar(0.0)
	v.ocupado = false
	var fora := ((v.global_position - p) * Vector3(1, 0, 1)).normalized()
	v.ir(v.global_position + fora * quanto, 7.0)
	_fuga = 2.6
