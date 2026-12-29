class_name Mata
extends Passagem
## Base das secundarias em lugares fechados: clareiras ligadas por trilhas, com encosta e arvores em volta.
## Quem herda diz as clareiras, as trilhas e as moitas; daqui saem o chao, o caminho no mapa e por onde os animais andam.

var livres: Array = []                           # [centro, raio]
var trilhas: Array = []                          # [de, ate, meia largura]
var moitas: Array = []                           # [centro, raio]: capim alto, onde agachado se some
var limpos: Array = []                           # [centro, raio]: sem planta nenhuma
var barreiras: Array = []                       # [centro, raio, porta]: construcoes que o caminho contorna; de dentro so se sai pela porta
var desvios: Array = []                          # pontos a mais na rede
var encosta := 9.0
var volta: Ponto
var cena_da_volta := Vector2.ZERO
var _r := FastNoiseLite.new()
var _rede := AStar2D.new()
var _coracao: AudioStreamPlayer
var _bate := 0.0

func passo() -> int:
	return Missoes.passo[missao]

func _fora(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var d := INF
	for c: Array in livres:
		d = minf(d, q.distance_to(c[0]) - c[1])
	for t: Array in trilhas:
		d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, t[0], t[1])) - t[2])
	return d + _r.get_noise_2d(x * 3.0, z * 3.0) * 1.8

func _alt(x: float, z: float) -> float:
	var d := _fora(x, z)
	return _r.get_noise_2d(x, z) * 0.6 + smoothstep(0.0, 9.0, d) * (encosta + _r.get_noise_2d(x * 1.4, z * 1.4) * encosta * 0.6) + maxf(0.0, d - 9.0) * 0.2

func piso(_p: Vector3) -> Array:
	return ["Terra", 1.0]

func na_moita(p: Vector3) -> bool:
	return moitas.any(func(m: Array) -> bool: return Vector2(p.x, p.z).distance_to(m[0]) < m[1])

## Os animais ficam no lugar deles.
func desviar(p: Vector3, raio: float) -> Vector3:
	p = super(p, raio)
	for k in 2:
		var d := _fora(p.x, p.z) + raio
		if d <= 0:
			break
		var n := Vector2(_fora(p.x + 0.5, p.z) - _fora(p.x - 0.5, p.z), _fora(p.x, p.z + 0.5) - _fora(p.x, p.z - 0.5)).normalized()
		p -= Vector3(n.x, 0, n.y) * minf(d, 1.5)
	return p

func _livre_reto(a: Vector2, b: Vector2) -> bool:
	for c: Array in barreiras:
		var da: bool = a.distance_to(c[0]) < c[1]
		var db: bool = b.distance_to(c[0]) < c[1]
		if da and db:
			continue
		if da or db:
			if (b if da else a).distance_to(c[2]) > 1.5:
				return false
		elif (c[0] as Vector2).distance_to(Geometry2D.get_closest_point_to_segment(c[0], a, b)) < c[1]:
			return false
	var n := maxi(1, int(a.distance_to(b) / 2.0))
	for k in range(1, n):
		var q := a.lerp(b, float(k) / n)
		if _fora(q.x, q.y) > -0.8:
			return false
	return true

func _montar_rede() -> void:
	var pts: Array[Vector2] = []
	for c: Array in livres:
		pts.append(c[0])
	for t: Array in trilhas:
		pts.append(t[0])
		pts.append(t[1])
	pts.append_array(desvios)
	for c: Array in barreiras:
		pts.append(c[2])
	for i in pts.size():
		_rede.add_point(i, pts[i])
	for i in pts.size():
		for j in i:
			if _livre_reto(pts[i], pts[j]):
				_rede.connect_points(i, j)

## Os pontos por onde passar, sem contar o de partida.
func rota(de: Vector2, ate: Vector2) -> PackedVector2Array:
	if _livre_reto(de, ate):
		return PackedVector2Array([ate])
	var a := -1
	var b := -1
	for i in _rede.get_point_count():
		var q := _rede.get_point_position(i)
		if (a < 0 or q.distance_to(de) < _rede.get_point_position(a).distance_to(de)) and _livre_reto(de, q):
			a = i
		if (b < 0 or q.distance_to(ate) < _rede.get_point_position(b).distance_to(ate)) and _livre_reto(ate, q):
			b = i
	if a < 0 or b < 0:
		return PackedVector2Array([ate])
	var r := _rede.get_point_path(a, b)
	while r.size() > 1 and _livre_reto(de, r[1]):
		r.remove_at(0)
	r.append(ate)
	return r

func _rodear(de: Vector3, ate: Vector3) -> Vector3:
	var q := rota(Vector2(de.x, de.z), Vector2(ate.x, ate.z))[0]
	return Vector3(q.x, 0, q.y)

func guia(id: String) -> PackedVector2Array:
	var a := alvo(id)
	if a == Vector2.INF:
		return PackedVector2Array()
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	var r := PackedVector2Array([p])
	r.append_array(rota(p, a))
	return r

func guardar() -> void:                          # fechar o jogo aqui devolve o lugar de onde ele veio
	Mochila.guardar()

func em_perigo() -> bool:
	return predadores.any(func(b: Variant) -> bool: return b is Cacador and b.cacando())

# ---------- montagem ----------

## cor da nevoa, densidade, cor da luz, forca da luz e de onde ela vem.
func _ar(nevoa: Color, denso: float, luz: Color, forca: float, de: Vector3) -> void:
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = nevoa
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = nevoa.lerp(Color.WHITE, 0.45)
	_amb.ambient_light_energy = 0.62
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.fog_enabled = true
	_amb.fog_light_color = nevoa
	_amb.fog_density = denso
	_amb.fog_sky_affect = 0.0
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_albedo = nevoa.lerp(Color.WHITE, 0.7)
	_amb.volumetric_fog_density = 0.011
	_amb.volumetric_fog_length = 80
	_amb.ssao_radius = 1.6
	_amb.ssao_intensity = 2.6
	_amb.adjustment_enabled = true
	_amb.adjustment_saturation = 0.85
	_amb.adjustment_contrast = 1.08
	var w := WorldEnvironment.new()
	w.environment = _amb
	add_child(w)
	var s := DirectionalLight3D.new()
	s.light_color = luz
	s.light_energy = forca
	s.shadow_enabled = true
	s.directional_shadow_max_distance = 80
	s.shadow_blur = 2.0
	s.look_at_from_position(de * 40, Vector3.ZERO)
	add_child(s)

func _solo(verde: Color, terra: Color, larg := 1.6) -> void:
	_r.seed = numero
	_r.frequency = 0.028
	_rng.seed = numero * 7
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/chao_vale.gdshader")
	m.set_shader_parameter("grama", load("res://texturas/mato.png"))
	m.set_shader_parameter("rocha", load("res://texturas/concreto.png"))
	_malha_do_chao(m, func(x: float, z: float) -> Color:
		var q := Vector2(x, z)
		var d := INF
		for t: Array in trilhas:
			d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, t[0], t[1])))
		return verde.lerp(terra, smoothstep(larg + 1.8, larg - 0.4, d + _r.get_noise_2d(x * 9, z * 9) * 1.6)))
	_montar_rede()

## Mata fechada na encosta, moitas de capim alto e o resto ralo.
func _verde(cor: Color, arvores := 520, capim := 7000) -> void:
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var arv := {"arvore1": [], "arvore2": [], "arvore3": []}
	var limpo := func(q: Vector2, f: float) -> bool: return limpos.any(func(c: Array) -> bool: return q.distance_to(c[0]) < c[1] + f)
	for i in arvores:
		var q := Vector2(_rng.randf_range(-meia + 4, meia - 4), _rng.randf_range(z_norte + 4, z_sul - 4))
		var d := _fora(q.x, q.y)
		if d < 0.8 or limpo.call(q, 1.0):
			continue
		var e := _rng.randf_range(0.7, 1.25)
		arv[["arvore1", "arvore2", "arvore3"][_rng.randi() % 3]].append(_tr(q.x, q.y, e, 0.2, 0.06))
		if d < 7:
			_tronco_fisico(corpo, q.x, q.y, e)
	for a: String in arv:
		_espalhar(a, arv[a], 0.0, true, cor)
	var cap := []
	var sam := []
	for m: Array in moitas:
		for i in int(m[1] * m[1] * 11.0):
			var q: Vector2 = m[0] + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * m[1]
			cap.append(_tr(q.x, q.y, _rng.randf_range(1.5, 2.1), 0.03, 0.08))
	for i in capim:
		var q := Vector2(_rng.randf_range(-meia, meia), _rng.randf_range(z_norte, z_sul))
		var d := _fora(q.x, q.y)
		if d > 4 or limpo.call(q, 0.0) or trilhas.any(func(t: Array) -> bool: return q.distance_to(Geometry2D.get_closest_point_to_segment(q, t[0], t[1])) < 1.7) or _r.get_noise_2d(q.x * 4, q.y * 4) < -0.12:
			continue
		(sam if i % 5 == 0 else cap).append(_tr(q.x, q.y, _rng.randf_range(0.5, 1.0), 0.03, 0.1))
	_espalhar("capim", cap, 46.0, false, cor)
	_espalhar("samambaia", sam, 60.0, false, cor)
	var pe := []
	for i in 260:
		var q := Vector2(_rng.randf_range(-meia, meia), _rng.randf_range(z_norte, z_sul))
		var d := _fora(q.x, q.y)
		if d > -1.5 and d < 3.0 and not limpo.call(q, 1.0):
			pe.append(_tr(q.x, q.y, _rng.randf_range(0.25, 0.9), 0.1, 0.4))
	_espalhar("pedra1", pe, 0.0, true, Color(0.8, 0.82, 0.8))
	_encher.bind(cor).call_deferred()

func _encher(cor: Color) -> void:
	var n := meia * (z_sul - z_norte) / 1000.0        # por mil metros quadrados
	_miudezas(Rect2(-meia + 2, z_norte + 2, meia * 2 - 4, z_sul - z_norte - 4), func(q: Vector2, nome: String) -> bool:
		if _fora(q.x, q.y) > 6.0 or limpos.any(func(c: Array) -> bool: return q.distance_to(c[0]) < c[1] + 0.6):
			return false
		return nome in ["folhas_chao", "pedra1"] or not trilhas.any(func(t: Array) -> bool: return q.distance_to(Geometry2D.get_closest_point_to_segment(q, t[0], t[1])) < 2.4), {
		"arbusto1": [minf(n * 26, 500), 0.6, 1.2, cor, 60.0], "arbusto2": [minf(n * 10, 200), 0.6, 1.2, cor, 55.0], "galhos": [minf(n * 26, 500), 0.6, 1.2, cor, 45.0],
		"toco": [minf(n * 3, 50), 0.7, 1.3, cor, 0.0], "folhas_chao": [minf(n * 90, 1500), 0.8, 1.6, cor, 34.0], "pedra1": [minf(n * 60, 1000), 0.07, 0.22, cor, 40.0]})

## Uma caixa no chao que esconde quem esta atras e barra os animais. tam: x, y, z.
func _cobre(q: Vector2, tam: Vector3, mat: Material, giro := 0.0) -> Node3D:
	var g := l._grupo(q, giro)
	l._bloco(g, Vector3(0, tam.y / 2 - 0.1, 0), tam, mat)
	var n := maxi(1, ceili(maxf(tam.x, tam.z) / 2.0))
	for k in n:
		var f := (k + 0.5) / n - 0.5
		var o := Vector2(f * tam.x if tam.x > tam.z else 0.0, f * tam.z if tam.z >= tam.x else 0.0).rotated(-giro)
		_obstaculo(q.x + o.x, q.y + o.y, minf(tam.x, tam.z) / 2 + 0.2)
	return g

func _placa_de_volta(q: Vector2, giro: float, texto: String, para: String) -> void:
	volta = l._ponto(l._grupo(q, giro), Vector3(0, 1.2, 0), texto, 1.2, 2.4)
	l._bloco(volta, Vector3(0, -0.2, 0), Vector3(0.12, 2.2, 0.12), Sala.velho("madeira"))
	l._bloco(volta, Vector3(0, 0.65, 0.08), Vector3(1.5, 0.4, 0.06), Sala.velho("madeira"), false)
	l._placa(volta, tr(para), Vector3(0, 0.65, 0.12), 0.0034, Color(0.88, 0.84, 0.70))
	volta.usado.connect(_sair)

func _sair() -> void:
	volta.progresso = 0.0
	if em_perigo():
		legenda.emit("Agora não.", 2.0)
		return
	if eventos.has("fim"):
		return
	eventos["fim"] = true
	davi.carregar(false)
	davi.ferramentas.ocupadas = false
	terminou.emit()

func _papel(pai: Node3D, p: Vector3, texto: String, titulo: String, folhas: Array, depois := Callable()) -> Ponto:
	var n := l._ponto(pai, p, texto, 0.0, 2.4)
	l._bloco(n, Vector3.ZERO, Vector3(0.24, 0.012, 0.32), l._cor(Color(0.84, 0.79, 0.66), 0.08, 0.9), false, Vector3(0, 0.4, 0))
	n.usado.connect(func() -> void:
		if not ler(titulo, folhas):
			legenda.emit(folhas[0], 6.0)
		if depois.is_valid():
			depois.call())
	return n

func _predador(especie: String, r: Array, em := 0) -> Cacador:
	var b: Cacador = _novo(especie, _em(Vector2(r[em][0], r[em][1])), 1.0, Cacador.new())
	b.desviar = desviar
	b.rodear = _rodear
	b.coberto = na_moita
	b.preparar(davi)
	b.dados = b.dados.duplicate()
	b.recolher()
	b.comecar(r, em)
	predadores.append(b)
	return b

func _comecou() -> void:
	_coracao = Kit.fonte(self, "coracao", -18)
	Missoes.achar(missao)
	Missoes.avancar(missao, 0)
	Missoes.seguida = missao
	repor()

## Coracao batendo mais depressa quanto mais perto o perigo.
func _pulsar(dt: float) -> void:
	_bate -= dt
	if _bate > 0:
		return
	for b: Variant in predadores:
		if b is Cacador and b.cacando():
			_bate = 0.6
			_coracao.volume_db = lerpf(-6, -18, clampf(b.distancia(davi.global_position) / 30.0, 0, 1))
			_coracao.play()
			return
