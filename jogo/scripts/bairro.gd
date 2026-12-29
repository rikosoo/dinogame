class_name Bairro
extends Passagem
## As pecas de rua da Cidade Abandonada: luz do fim do dia, asfalto, fileiras de predios e as ruas por onde
## os animais podem andar. Cidade e Centro herdam daqui.

const TONS := [Color(0.66, 0.58, 0.46), Color(0.58, 0.42, 0.34), Color(0.50, 0.53, 0.50), Color(0.70, 0.66, 0.56), Color(0.42, 0.47, 0.52), Color(0.62, 0.50, 0.36)]

const TETO := 4.4                 # pe-direito dos predios em que se entra: as janelas vao quase ate ele
const VAO := 4.1                  # onde acaba o vao das janelas, alto o bastante para a cabeca do T. rex

var carros: Array[Vector2] = []
var ruas: Array[Rect2] = []
var _tijolo: ShaderMaterial
var _loja := -1                   # a proxima loja da rua; cada cidade comeca de um lugar da lista

## Lojas das fachadas: nome, cor do painel, cor da letra, jeito (toldo, painel, letras, pendurada).
const LOJAS := [["BARBEARIA", Color(0.44, 0.09, 0.08), Color(0.92, 0.88, 0.78), "pendurada"], ["LANCHES DO REX", Color(0.62, 0.30, 0.06), Color(0.98, 0.86, 0.45), "painel"], ["LIVRARIA", Color(0.08, 0.20, 0.15), Color(0.86, 0.74, 0.44), "toldo"],
	["SAPATARIA", Color(0.30, 0.18, 0.10), Color(0.90, 0.84, 0.70), "letras"], ["DISCOS E FITAS", Color(0.10, 0.10, 0.16), Color(0.90, 0.35, 0.50), "painel"], ["FLORES", Color(0.20, 0.32, 0.18), Color(0.94, 0.80, 0.82), "toldo"],
	["AÇOUGUE", Color(0.42, 0.06, 0.05), Color(0.95, 0.92, 0.88), "toldo"], ["ÓTICA", Color(0.08, 0.24, 0.36), Color(0.88, 0.92, 0.94), "pendurada"], ["BRINQUEDOS", Color(0.12, 0.30, 0.44), Color(0.98, 0.80, 0.25), "painel"],
	["ALFAIATE", Color(0.16, 0.14, 0.20), Color(0.84, 0.78, 0.62), "letras"], ["FOTO GÊNESIS", Color(0.50, 0.40, 0.10), Color(0.10, 0.10, 0.10), "painel"], ["CASA DE CHÁ", Color(0.26, 0.36, 0.30), Color(0.93, 0.90, 0.78), "pendurada"]]

## A frente de uma loja, colada na parede: p e o meio da fachada no chao, n aponta para a rua.
func _frente_de_loja(p: Vector2, n: Vector2, larg: float) -> void:
	var q: Array = LOJAS[_loja % LOJAS.size()]
	_loja += 1
	var g := l._grupo(p + n * 0.02, atan2(n.x, n.y))
	var w := minf(larg - 1.2, 6.4)
	var ferro := Sala.velho("escuro")
	var painel := l._cor(q[1], 0, 0.7)
	var torto := 0.05 * sin(p.x + p.y * 1.7)                    # um parafuso cedeu
	match q[3]:
		"painel":
			l._bloco(g, Vector3(0, 3.05, 0.14), Vector3(w, 0.74, 0.14), painel, false, Vector3(0, 0, torto * 0.6))
			l._bloco(g, Vector3(0, 3.44, 0.14), Vector3(w + 0.1, 0.06, 0.20), ferro, false, Vector3(0, 0, torto * 0.6))
			l._placa(g, tr(q[0]), Vector3(0, 3.05, 0.23), 0.0070, q[2], Vector3(0, 0, torto * 0.6))
			for x: float in [-0.35, 0.35]:                       # as lampadas que iluminavam o letreiro
				l._bloco(g, Vector3(w * x, 3.62, 0.42), Vector3(0.04, 0.04, 0.55), ferro, false)
				l._bloco(g, Vector3(w * x, 3.57, 0.68), Vector3(0.22, 0.10, 0.14), ferro, false)
		"toldo":
			for k in 10:                                          # listras, com um rasgo
				if k == int(absf(p.x + p.y)) % 10:
					continue
				var x := (k - 4.5) * w / 10
				l._bloco(g, Vector3(x, 2.88, 0.62), Vector3(w / 10, 0.03, 1.35), painel if k % 2 else l._cor(Color(0.60, 0.57, 0.48), 0, 0.95), false, Vector3(0.42, 0, 0))
				l._bloco(g, Vector3(x, 2.52, 1.23), Vector3(w / 10, 0.20, 0.02), painel if k % 2 else l._cor(Color(0.60, 0.57, 0.48), 0, 0.95), false)
			for x: float in [-w / 2, w / 2]:
				l._bloco(g, Vector3(x, 2.62, 0.6), Vector3(0.04, 0.04, 1.2), ferro, false)
			l._bloco(g, Vector3(0, 3.24, 0.10), Vector3(w, 0.42, 0.10), painel, false)
			l._placa(g, tr(q[0]), Vector3(0, 3.24, 0.17), 0.0048, q[2])
		"letras":                                               # letras soltas na parede, com a sombra das que cairam
			l._placa(g, tr(q[0]), Vector3(0.03, 3.02, 0.05), 0.0095, Color(0.05, 0.045, 0.04))
			l._placa(g, tr(q[0]), Vector3(0, 3.06, 0.12), 0.0095, q[2])
			l._bloco(g, Vector3(0, 2.62, 0.10), Vector3(w, 0.05, 0.16), ferro, false)
		"pendurada":                                            # de quina para a rua, le-se dos dois lados
			var h := Node3D.new()
			h.position = Vector3(-w * 0.32, 3.02, 0.0)
			h.rotation.x = torto * 1.5
			g.add_child(h)
			l._bloco(h, Vector3(0, 0.46, 0.75), Vector3(0.05, 0.05, 1.5), ferro, false)
			for z: float in [0.35, 1.25]:
				l._bloco(h, Vector3(0, 0.36, z), Vector3(0.02, 0.22, 0.02), ferro, false)
			l._bloco(h, Vector3(0, -0.02, 0.80), Vector3(0.09, 0.56, 1.36), painel, false)
			for s: float in [-1.0, 1.0]:
				var cabe := minf(0.0042, 1.20 / ThemeDB.fallback_font.get_string_size(tr(q[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x)
				l._placa(h, tr(q[0]), Vector3(s * 0.055, -0.02, 0.80), cabe, q[2], Vector3(0, s * PI / 2, 0))

## Quem tem ruas tem planta: as ruas claras no meio das quadras.
func folha() -> Dictionary:
	if ruas.is_empty():
		return {}
	var a := ruas[0]
	for r in ruas:
		a = a.merge(r)
	a = a.grow(14)
	return {"area": a, "quadras": [a], "ruas": ruas}

func _asfalto(cruza := -20.0, praca := Vector4(8, -13, 44, 34)) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/rua.gdshader")
	for q: Array in [["concreto", "concreto"], ["concreto_n", "concreto_n"], ["mato", "mato"], ["manchas", "manchas"]]:
		m.set_shader_parameter(q[0], load("res://texturas/%s.png" % q[1]))
	m.set_shader_parameter("cruza", cruza)
	m.set_shader_parameter("praca", praca)
	_malha_do_chao(m, func(_x: float, _z: float) -> Color: return Color.WHITE)
	_sujar.call_deferred()

## O que vinte e dois anos juntaram na beira das ruas: entulho das fachadas, folhas, galhos e mato novo.
func _sujar() -> void:
	if ruas.is_empty():
		return
	var a := ruas[0]
	for r in ruas:
		a = a.merge(r)
	var n := a.get_area() / 1000.0
	_miudezas(a, func(p: Vector2, nome: String) -> bool:
		var d := 0.0                                      # ate a parede mais perto, por dentro da rua
		for r in ruas:
			if r.has_point(p):
				d = maxf(d, minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y)))
		if d < 0.35 or d > {"entulho": 1.9, "arbusto1": 1.4, "arbusto2": 1.6, "galhos": 3.0}.get(nome, 99.0):
			return false
		return carros.all(func(c: Vector2) -> bool: return c.distance_to(p) > 1.0), {
		"entulho": [n * 22, 0.55, 1.15, Color(1, 1, 1), 70.0], "arbusto1": [n * 14, 0.4, 0.95, Color(1.0, 1.05, 0.8), 60.0], "arbusto2": [n * 8, 0.5, 0.9, Color(1.2, 1.1, 1.0), 50.0],
		"galhos": [n * 8, 0.5, 1.0, Color(1.3, 1.2, 1.1), 45.0], "folhas_chao": [n * 26, 0.8, 1.7, Color(0.55, 0.62, 0.62), 42.0]})

## O sol ja se foi: ceu ainda claro a oeste, rua azul.
func _entardecer(noite := 0.0) -> void:
	var dir := Vector3(-1.0, 0.16, -0.42).normalized()
	var luz := DirectionalLight3D.new()
	luz.light_color = Color(0.94, 0.84, 0.76).lerp(Color(0.56, 0.72, 0.92), noite)
	luz.light_energy = lerpf(1.15, 0.85, noite)
	luz.light_volumetric_fog_energy = 0.6
	luz.shadow_enabled = true
	luz.shadow_blur = 2.5
	luz.directional_shadow_max_distance = 110
	luz.look_at_from_position(Vector3(-0.55, 0.95, 0.35) * 50, Vector3.ZERO)
	add_child(luz)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/ceu_dia.gdshader")
	sm.set_shader_parameter("dia", lerpf(0.34, 0.05, noite))
	sm.set_shader_parameter("sol_dir", dir)
	var c := Sky.new()
	c.sky_material = sm
	_amb.background_mode = Environment.BG_SKY
	_amb.sky = c
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.54, 0.57, 0.64).lerp(Color(0.46, 0.56, 0.68), noite)
	_amb.ambient_light_energy = lerpf(1.75, 1.5, noite)
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.tonemap_exposure = 1.25
	_amb.fog_enabled = true
	_amb.fog_sky_affect = 0.0
	_amb.fog_light_color = Color(0.255, 0.25, 0.265).lerp(Color(0.085, 0.125, 0.155), noite)
	_amb.fog_density = 0.0175
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_albedo = Color(0.82, 0.81, 0.82)
	_amb.volumetric_fog_density = 0.022
	_amb.volumetric_fog_emission = Color(0.030, 0.029, 0.031)
	_amb.volumetric_fog_length = 120
	_amb.volumetric_fog_sky_affect = 0.0
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.6
	_amb.ssao_radius = 1.6
	_amb.ssao_intensity = 2.2
	_amb.adjustment_enabled = true
	_amb.adjustment_saturation = 0.92
	_amb.adjustment_contrast = 1.13
	var we := WorldEnvironment.new()
	we.environment = _amb
	add_child(we)
	_montanhas([[520.0, 70.0, 14.0], [860.0, 150.0, 34.0]], Color(0.26, 0.26, 0.31).lerp(Color(0.08, 0.10, 0.13), noite), Color(0.10, 0.11, 0.14).lerp(Color(0.04, 0.05, 0.07), noite), 43)
	_volume_nevoa(Vector3(200, 18, 380), Vector3(0, 6, -80), 0.22, 3.6, -0.5, Color(0.82, 0.80, 0.80))

func _predio(r: Rect2, alto: float, tom: Color) -> MeshInstance3D:
	if not _tijolo:
		_tijolo = ShaderMaterial.new()
		_tijolo.shader = load("res://scripts/fachada.gdshader")
		_tijolo.set_shader_parameter("base", load("res://texturas/concreto.png"))
		_tijolo.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
		_tijolo.set_shader_parameter("musgo_t", load("res://texturas/mato.png"))
	var c := r.get_center()
	var tam := Vector3(r.size.x, alto, r.size.y)
	var mi := l._bloco(l, Vector3(c.x, alto / 2, c.y), tam, _tijolo)
	mi.set_instance_shader_parameter("tom", tom * _rng.randf_range(0.8, 1.1))
	mi.set_instance_shader_parameter("caixa", tam)
	mi.set_instance_shader_parameter("semente", _rng.randf_range(0, 40))
	var beira := Sala.velho("concreto")
	for y: float in [alto, 3.45]:                    # cornija e marquise
		if y < alto and alto < 5:
			continue
		var sai := 0.35 if y == alto else 0.16
		l._bloco(l, Vector3(c.x, y, c.y), Vector3(tam.x + sai * 2, 0.32 if y == alto else 0.16, tam.z + sai * 2), beira, false)
	if alto > 9 and _rng.randf() < 0.6:               # caixa d'agua
		l._bloco(l, Vector3(c.x + _rng.randf_range(-2, 2), alto + 1.1, c.y), Vector3(2.6, 2.2, 2.6), beira, false)
	return mi

## Uma fileira de predios de a ate b, crescendo para o lado dado.
func _fileira(a: Vector2, b: Vector2, lado: Vector2, fundo: float, baixo: int, alto: int) -> void:
	var dir := (b - a).normalized()
	var falta := a.distance_to(b)
	var x := 0.0
	while falta > 0.5:
		var w := _rng.randf_range(9, 15)
		if falta - w < 8:
			w = falta
		var p := a + dir * x
		var q := p + dir * w + lado * (fundo + _rng.randf_range(-1.5, 2))
		var r := Rect2(p, Vector2.ZERO).expand(q)
		_predio(r, 0.7 + 3.2 * _rng.randi_range(baixo, alto), TONS.pick_random())
		if _loja < 0:
			_loja = numero * 5
		if int(absf(p.x * 1.3 + p.y)) % 5 < 3 and _so_rua(p + dir * w / 2 - lado * 1.2):
			_frente_de_loja(p + dir * w / 2, -lado, w)
		x += w
		falta -= w

func _so_rua(p: Vector2) -> bool:
	return ruas.any(func(r: Rect2) -> bool: return r.has_point(p))

## Terreo aberto, com paredes de verdade, e o predio inteiro por cima.
## vaos: lado ("o", "l", "n", "s") -> [[posicao no mundo, largura, baixo, alto]]
func _salao(r: Rect2, andares: int, tom: Color, vaos: Dictionary, nome: String, placa: Vector2) -> void:
	var a := r.position
	var b := r.end
	var reb := _pele(nome, 1)
	var meio := r.get_center()
	l._bloco(l, Vector3(meio.x, -0.10, meio.y), Vector3(r.size.x, 0.24, r.size.y), _pele(nome, 2))
	l._bloco(l, Vector3(meio.x, TETO + 0.04, meio.y), Vector3(r.size.x - 0.1, 0.08, r.size.y - 0.1), _pele(nome, 0))
	var viga := Sala.velho("concreto")
	for k in range(1, int(r.size.y / 6.0) + 1):       # vigas e pilares no fundo
		var z := a.y + k * r.size.y / (int(r.size.y / 6.0) + 1)
		l._bloco(l, Vector3(meio.x, TETO - 0.16, z), Vector3(r.size.x - 0.2, 0.34, 0.30), viga, false)
		var lamp := Node3D.new()                      # sem energia ha vinte e dois anos
		lamp.position = Vector3(meio.x - 1.5, TETO - 0.1, z + 2.2)
		lamp.rotation = Vector3(0, PI / 2 * (k % 2), 0.10 * (k % 3))
		l.add_child(lamp)
		l._bloco(lamp, Vector3.ZERO, Vector3(1.3, 0.07, 0.22), Sala.velho("metal"), false)
		for s: float in [-0.055, 0.055]:
			l._bloco(lamp, Vector3(0, -0.05, s), Vector3(1.2, 0.03, 0.03), l._cor(Color(0.34, 0.36, 0.34), 0, 0.3), false)
	for lado: String in ["o", "l", "n", "s"]:
		var lista := []
		for v: Array in vaos.get(lado, []):
			lista.append([v[0] - (a.y if lado in "ol" else a.x), v[1], v[2], v[3]])
		lista.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var de: Vector2 = {"o": a, "l": Vector2(b.x, a.y), "n": a, "s": Vector2(a.x, b.y)}[lado]
		var ate: Vector2 = {"o": Vector2(a.x, b.y), "l": b, "n": Vector2(b.x, a.y), "s": b}[lado]
		l._muro(l, de, ate, TETO, reb, lista)
	var base := TETO + 0.1
	var alto := base + 3.2 * andares
	var cima := l._bloco(l, Vector3(meio.x, (base + alto) / 2, meio.y), Vector3(r.size.x, alto - base, r.size.y), _tijolo)
	cima.set_instance_shader_parameter("tom", tom)
	cima.set_instance_shader_parameter("caixa", Vector3(r.size.x, alto + base, r.size.y))
	cima.set_instance_shader_parameter("semente", r.position.y)
	l._bloco(l, Vector3(meio.x, alto, meio.y), Vector3(r.size.x + 0.7, 0.32, r.size.y + 0.7), Sala.velho("concreto"), false)
	l._bloco(l, Vector3(meio.x, base, meio.y), Vector3(r.size.x + 1.6, 0.16, r.size.y + 0.3), Sala.velho("concreto"), false)
	var s := signf(placa.x)
	var g := l._grupo(placa, -s * PI / 2)
	l._bloco(g, Vector3(0, 5.15, 0), Vector3(7.4, 1.0, 0.14), l._cor(tom.darkened(0.55)), false)
	l._placa(g, tr(nome), Vector3(0, 5.15, 0.09), 0.010, Color(0.86, 0.82, 0.68))

func _nas_ruas(p: Vector3, folga: float) -> Vector3:
	var q := Vector2(p.x, p.z)
	var melhor := q
	var menor := INF
	for r in ruas:
		var d := r.grow(-folga)
		var c := q.clamp(d.position, d.end)
		if c.distance_squared_to(q) < menor:
			menor = c.distance_squared_to(q)
			melhor = c
	return Vector3(melhor.x, p.y, melhor.y)

func _na_rua_larga(p: Vector3, raio: float) -> Vector3:
	return _nas_ruas(super.desviar(p, raio), 1.6)

func _poste(p: Vector2, direita: bool) -> void:
	var g := l._grupo(p)
	g.rotation.z = _rng.randf_range(-0.05, 0.05)
	var s := -1.0 if direita else 1.0
	l._bloco(g, Vector3(0, 3.0, 0), Vector3(0.13, 6.2, 0.13), Sala.velho("escuro"))
	l._bloco(g, Vector3(0.9 * s, 6.0, 0), Vector3(1.9, 0.09, 0.09), Sala.velho("escuro"), false)
	l._bloco(g, Vector3(1.7 * s, 5.92, 0), Vector3(0.6, 0.12, 0.24), Sala.velho("metal"), false)
	_obstaculo(p.x, p.y, 0.2)

func _onibus(p: Vector2, giro: float) -> void:
	var o := l._grupo(p, giro)
	var lata_ := Sala.velho("metal").duplicate() as ShaderMaterial
	lata_.set_shader_parameter("cor", Color(0.62, 0.40, 0.14))
	l._bloco(o, Vector3(0, 0.95, 0), Vector3(2.5, 0.9, 11.5), lata_)
	l._bloco(o, Vector3(0, 2.0, 0), Vector3(2.4, 1.2, 11.3), l._cor(Color(0.03, 0.04, 0.05), 0, 0.15), false)
	l._bloco(o, Vector3(0, 2.75, 0), Vector3(2.5, 0.3, 11.5), lata_, false)
	for k in 7:
		l._bloco(o, Vector3(0, 2.0, -5.3 + k * 1.76), Vector3(2.46, 1.3, 0.16), lata_, false)
	for x: float in [-1.0, 1.0]:
		for z: float in [-3.8, 3.8]:
			l._roda(o, Vector3(x, 0.46, z), 0.48, 0.34, Sala.velho("escuro")).rotation.z = PI / 2

## Cada predio com a sua parede, o seu piso e o seu teto: 0 teto, 1 parede, 2 piso.
func _pele(nome: String, parte: int) -> ShaderMaterial:
	var q: Array = {"FARMÁCIA": ["azulejo", Color(0.42, 0.62, 0.52), "azulejo", Color(0.80, 0.90, 0.84)], "MERCADO": ["azulejo", Color(0.74, 0.62, 0.36), "concreto", Color(0.62, 0.60, 0.54)],
		"CINEMA": ["madeira", Color(0.34, 0.09, 0.08), "madeira", Color(0.62, 0.36, 0.30)], "CENTRAL": ["madeira", Color(0.42, 0.50, 0.40), "madeira", Color(0.80, 0.70, 0.56)], "LABORATORIO": ["azulejo", Color(0.34, 0.50, 0.46), "azulejo", Color(0.55, 0.66, 0.60)], "BOMBEIROS": ["azulejo", Color(0.50, 0.20, 0.15), "concreto", Color(0.60, 0.56, 0.52)], "HOSPITAL": ["azulejo", Color(0.50, 0.60, 0.55), "azulejo", Color(0.62, 0.68, 0.64)], "ESCOLA": ["madeira", Color(0.46, 0.44, 0.30), "madeira", Color(0.80, 0.68, 0.52)], "HOTEL": ["madeira", Color(0.30, 0.38, 0.46), "madeira", Color(1.0, 0.82, 0.62)]}[nome]
	var m := Sala.velho("concreto" if parte == 0 else q[0 if parte == 1 else 2]).duplicate() as ShaderMaterial
	m.set_shader_parameter("musgo", [0.05, 0.30, 0.40][parte])
	m.set_shader_parameter("tipo", parte)
	m.set_shader_parameter("buraco", Vector3(900, 0, 900))
	if parte == 1:
		m.set_shader_parameter("tinta", q[1])
	else:
		m.set_shader_parameter("cor", Color(0.50, 0.50, 0.47) if parte == 0 else q[3])
	return m

func _estante(p: Vector2, comp: float, ao_longo_z := true, cheia := 0.35) -> void:
	var g := l._grupo(p, 0.0 if ao_longo_z else PI / 2)
	var met := Sala.velho("metal")
	l._bloco(g, Vector3(0, 0.95, 0), Vector3(0.08, 1.9, comp), met)
	for y: float in [0.12, 0.65, 1.18, 1.70]:
		l._bloco(g, Vector3(0, y, 0), Vector3(0.80, 0.04, comp), met, false)
		var n := int(comp / 0.34)
		for k in n:
			if _rng.randf() < cheia:
				var alto := _rng.randf_range(0.12, 0.30)
				l._bloco(g, Vector3([-0.24, 0.24].pick_random(), y + 0.02 + alto / 2, -comp / 2 + 0.2 + k * 0.34), Vector3(0.16, alto, 0.18), l._cor([Color(0.40, 0.14, 0.10), Color(0.18, 0.28, 0.24), Color(0.46, 0.40, 0.26), Color(0.22, 0.26, 0.36)].pick_random(), 0, 0.7), false, Vector3(0, _rng.randf_range(-0.4, 0.4), 0))
	var corpo := StaticBody3D.new()                 # as prateleiras barram o corpo, nao so a chapa do meio
	var f := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.8, 1.9, comp)
	f.shape = caixa
	corpo.position.y = 0.95
	corpo.add_child(f)
	g.add_child(corpo)
