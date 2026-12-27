class_name Lugares
extends Node3D
## O que existe fora da trilha: a vila, a clareira dos cabos, o mirante velho, a estacao de escuta e a ossada.
## Cada lugar guarda uma missao; o andamento fica em Missoes.

const ABRIGOS := {"vila": Vector2(-146, 48), "gigante": Vector2(-184, -22), "mirante": Vector2(-95, -69.5), "estacao": Vector2(178, 6), "ossada": Vector2(158, -51),
	"acampamento": Vector2(-108, 27), "ninho": Vector2(-193.5, 0), "bebedouro": Vector2(84, -72), "campina": Vector2(-84, 72.3),
	"torre_o": Vector2(-220.5, 45), "torre_l": Vector2(212, -37), "torre_s": Vector2(214, 53), "homem": Vector2(112.5, 66), "helena": Cinco.ESCONDERIJO + Vector2(3.6, 1.6), "rui": Vector2(172, -49.5), "cabana": Lembrancas.CABANA + Vector2(-0.6, 1.2)}
const ENTRADA_LESTE := Vector2(76, 68)       # ultimo ponto seguro antes da charneca
const CORES_FESTA := [Color(0.9, 0.25, 0.2), Color(0.95, 0.75, 0.25), Color(0.25, 0.6, 0.85), Color(0.35, 0.75, 0.4)]

var campo: Node3D               # a Floresta
var telefone: Ponto
var cartao: Ponto
var diario: Ponto
var transmissor: Ponto
var cabos: Array[Ponto] = []
var fotos: Array[Ponto] = []
var ferido: Vulto
var pasto: Array[Vulto] = []
var crias := Crias.new()
var chifres := Chifres.new()
var guia := Guia.new()
var torres := Torres.new()
var eremita := Eremita.new()
var alicate: Ponto
var promessa := Promessa.new()
var cinco := Cinco.new()
var rui := Rui.new()
var balsa := Balsa.new()
var minas := Minas.new()
var teatro := Teatro.new()
var paredes: Array[Rect2] = []  # onde nao nasce planta
var _toque: AudioStreamPlayer3D
var _radio: AudioStreamPlayer3D
var _tubos: Array[MeshInstance3D] = []
var _luz_radio: OmniLight3D
var _t_toque := 0.0
var _t_radio := 3.0
var _t_gemido := 2.0
var _t_pasto := 3.0
var _respira := 0.0

# ---------- pecas ----------

func _grupo(p: Vector2, giro := 0.0) -> Node3D:
	var g := Node3D.new()
	g.position = Vector3(p.x, campo.altura(p.x, p.y), p.y)
	g.rotation.y = giro
	add_child(g)
	return g

func _malha(pai: Node3D, m: Mesh, p: Vector3, mat: Material, giro := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = p
	mi.rotation = giro
	pai.add_child(mi)
	return mi

func _bloco(pai: Node3D, c: Vector3, tam: Vector3, mat: Material, solido := true, giro := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	var mi := _malha(pai, b, c, mat, giro)
	if solido:
		var corpo := StaticBody3D.new()
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = tam
		f.shape = s
		corpo.add_child(f)
		corpo.position = c
		corpo.rotation = giro
		pai.add_child(corpo)
	return mi

func _roda(pai: Node3D, p: Vector3, raio: float, alto: float, mat: Material, topo := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = raio
	c.top_radius = raio if topo < 0 else topo
	c.height = alto
	c.radial_segments = 18
	return _malha(pai, c, p, mat)

func _bola(pai: Node3D, p: Vector3, r: float, mat: Material, achata := 1.0) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2 * achata
	s.radial_segments = 16
	s.rings = 8
	return _malha(pai, s, p, mat)

func _cor(c: Color, brilho := 0.0, aspereza := 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = aspereza
	if brilho > 0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = brilho
	return m

func _luz(pai: Node3D, p: Vector3, c: Color, e: float, alcance: float, sombra := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = e
	l.omni_range = alcance
	l.shadow_enabled = sombra
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70
	l.distance_fade_length = 25
	pai.add_child(l)
	return l

func _modelo(pai: Node3D, nome: String, p: Vector3, giro := Vector3.ZERO, esc := 1.0) -> Node3D:
	var n := Sala.envelhecer(Kit.modelo(nome))
	n.position = p
	n.rotation = giro
	n.scale = Vector3.ONE * esc
	pai.add_child(n)
	return n

func _placa(pai: Node3D, t: String, p: Vector3, tam: float, cor: Color, giro := Vector3.ZERO) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 72
	l.pixel_size = tam
	l.modulate = cor
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = p
	l.rotation = giro
	pai.add_child(l)

## Parede reta de a ate b (x, z), com vaos: [distancia de a ate o meio, largura, baixo, alto].
func _muro(pai: Node3D, a: Vector2, b: Vector2, alto: float, mat: Material, vaos := []) -> void:
	var dir := (b - a).normalized()
	var giro := Vector3(0, -dir.angle(), 0)
	var pedaco := func(de: float, ate: float, y0: float, y1: float) -> void:
		if ate - de < 0.02 or y1 - y0 < 0.02:
			return
		var m := a + dir * (de + ate) / 2.0
		_bloco(pai, Vector3(m.x, (y0 + y1) / 2.0, m.y), Vector3(ate - de, y1 - y0, 0.18), mat, true, giro)
	var x := 0.0
	for v: Array in vaos:
		pedaco.call(x, v[0] - v[1] / 2.0, -0.6, alto)
		pedaco.call(v[0] - v[1] / 2.0, v[0] + v[1] / 2.0, -0.6, v[2])
		pedaco.call(v[0] - v[1] / 2.0, v[0] + v[1] / 2.0, v[3], alto)
		x = v[0] + v[1] / 2.0
	pedaco.call(x, a.distance_to(b), -0.6, alto)

## Casa de 9 x 7 m com a frente para +z. ruina: 0 inteira, 1 sem telhado, 2 fechada com tabuas.
func _casa(p: Vector2, giro: float, ruina: int) -> Node3D:
	var g := _grupo(p, giro)
	var reb := Sala.velho("reboco")
	var mad := Sala.velho("madeira")
	var alto := 2.7
	paredes.append(Rect2(p - Vector2(5.4, 4.4), Vector2(10.8, 8.8)))
	_bloco(g, Vector3(0, -0.12, 0), Vector3(9.2, 0.32, 7.2), mad)
	_bloco(g, Vector3(1.2, -0.02, 4.2), Vector3(2.4, 0.2, 1.3), Sala.velho("concreto"))
	_muro(g, Vector2(-4.5, 3.5), Vector2(4.5, 3.5), alto, reb, [[2.1, 1.7, 0.95, 2.1], [5.7, 1.1, 0.04, 2.15]])
	_muro(g, Vector2(-4.5, -3.5), Vector2(4.5, -3.5), alto if ruina != 1 else 1.7, reb, [[2.6, 1.4, 1.0, 2.0]] if ruina != 1 else [])
	_muro(g, Vector2(-4.5, -3.5), Vector2(-4.5, 3.5), alto, reb, [[3.5, 1.5, 0.95, 2.1]])
	_muro(g, Vector2(4.5, -3.5), Vector2(4.5, 3.5), alto if ruina != 1 else 2.0, reb, [[2.0, 1.2, 1.0, 1.95]])
	if ruina == 1:
		for i in 4:
			_bloco(g, Vector3(-3.4 + i * 2.2, 2.75 - i * 0.12, 0), Vector3(0.16, 0.18, 7.4), mad, false, Vector3(0.05 * i - 0.1, 0, 0))
		_modelo(g, "sala_entulho", Vector3(1.6, 0.05, -1.4))
		_modelo(g, "sala_hera1", Vector3(-4.4, 0, 0.8), Vector3(0, PI / 2, 0))
	else:
		var pr := PrismMesh.new()
		pr.size = Vector3(7.2, 1.7, 9.1)
		_malha(g, pr, Vector3(0, alto + 0.85, 0), reb, Vector3(0, PI / 2, 0))
		for l: float in [-1.0, 1.0]:
			_bloco(g, Vector3(0, alto + 0.86, l * 1.98), Vector3(10.2, 0.13, 4.75), Sala.velho("telha"), false, Vector3(l * atan2(1.7, 3.6), 0, 0))
	if ruina == 2:
		for k in 3:
			_bloco(g, Vector3(1.2, 0.5 + k * 0.62, 3.62), Vector3(1.6, 0.2, 0.05), mad, true, Vector3(0, 0, 0.14 - k * 0.13))
			_bloco(g, Vector3(-2.4, 1.1 + k * 0.4, 3.62), Vector3(2.0, 0.18, 0.05), mad, true, Vector3(0, 0, k * 0.1 - 0.08))
		_modelo(g, "sala_hera2", Vector3(3.6, 0, 3.6))
	for x in [-3, 3]:                             # os animais contornam as paredes
		for z in [-2, 2]:
			var q: Vector3 = g.transform * Vector3(x, 0, z)
			campo._obstaculo(q.x, q.z, 2.4)
	return g

func _ponto(pai: Node3D, p: Vector3, t: String, tempo := 0.0, alcance := 1.7) -> Ponto:
	var n := Ponto.criar(pai, p, t, tempo)
	n.alcance = alcance
	return n

## Um item de tarefa: pega-se uma vez por partida e aparece no canto da tela enquanto serve.
func _achado(pai: Node3D, p: Vector3, chave: String, t: String, diz: String, depois: Callable, alcance := 2.4) -> Ponto:
	var n := _ponto(pai, p, t, 0.0, alcance)
	n.usado.connect(func() -> void:
		if not Missoes.pegar(chave):
			return
		campo.davi._tocar(Kit.som("item"), -6, 0.9)
		campo.legenda.emit(diz, 4.5)
		depois.call())
	return n

# ---------- montagem ----------

## A tabuleta que leva a travessa do hospital, para a secundaria Antes do Silencio.
func tabuleta(p: Vector2, giro: float) -> Ponto:
	var g := _grupo(p, giro)
	_bloco(g, Vector3(0, 1.0, 0), Vector3(0.12, 2.2, 0.12), Sala.velho("madeira"))
	_bloco(g, Vector3(0, 1.85, 0.08), Vector3(1.5, 0.40, 0.06), Sala.velho("madeira"), false)
	_placa(g, tr("HOSPITAL"), Vector3(0, 1.85, 0.12), 0.0034, Color(0.80, 0.30, 0.22))
	return _ponto(g, Vector3(0, 1.2, 0.2), "Segure para ir à travessa do hospital", 1.2, 2.0)

func montar() -> void:
	_vila()
	_clareira()
	_mirante()
	_estacao()
	_ossada()
	_encruzilhada()
	crias.l = self
	add_child(crias)
	crias.montar()
	_atualizar()

func _encruzilhada() -> void:
	var g := _grupo(Vector2(Mundo.trilha(79) + 2.5, 79))
	var mad := Sala.velho("madeira")
	_bloco(g, Vector3(0, 1.0, 0), Vector3(0.12, 2.3, 0.12), mad)
	_bloco(g, Vector3(-0.35, 1.95, 0.08), Vector3(1.5, 0.26, 0.04), mad, false, Vector3(0, 0.12, 0.05))
	_bloco(g, Vector3(0.35, 1.60, 0.08), Vector3(1.5, 0.26, 0.04), mad, false, Vector3(0, -0.12, -0.03))
	_placa(g, "<  VILA", Vector3(-0.35, 1.95, 0.115), 0.0022, Color(0.85, 0.82, 0.7), Vector3(0, 0.12, 0.05))
	_placa(g, "ESTAÇÃO  >", Vector3(0.35, 1.60, 0.115), 0.0022, Color(0.85, 0.82, 0.7), Vector3(0, -0.12, -0.03))
	_bloco(g, Vector3(0, 2.30, 0.08), Vector3(1.35, 0.30, 0.04), mad, false)
	_placa(g, "^  TORRE", Vector3(0, 2.30, 0.115), 0.0026, Color(1.0, 0.78, 0.40))
	_luz(g, Vector3(0.3, 2.3, 0.7), Color(1, 0.72, 0.38), 1.3, 5.0)
	_modelo(g, "Caixote", Vector3(0.95, 0, 0.1), Vector3(0, 0.4, 0), 0.8)
	var f := _foto(g, Vector3(0.95, 0.68, 0.1), Vector3(-PI / 2, 0.3, 0))
	f.usado.connect(func() -> void:
		Missoes.achar("foto")
		_pegou_foto("“Fotografei quatro lugares antes de ir embora. Quem achar esta, procure as outras.”"))

func _foto(pai: Node3D, p: Vector3, giro := Vector3.ZERO) -> Ponto:
	var n := _ponto(pai, p, "Pegar a fotografia", 0.0, 2.0)
	var o := Node3D.new()
	o.rotation = giro
	n.add_child(o)
	for q: Array in [[Vector2(0.26, 0.20), Color(0.85, 0.82, 0.72), 0.0, 0.25], [Vector2(0.22, 0.15), Color(0.10, 0.13, 0.13), 0.004, 0.0]]:
		var m := QuadMesh.new()
		m.size = q[0]
		_malha(o, m, Vector3(0, 0.008 if q[2] > 0 else 0.0, q[2]), _cor(q[1], q[3], 0.35))
	fotos.append(n)
	return n

func _pegou_foto(t: String) -> void:
	campo.davi._tocar(Kit.som("pagina"), -4, 1)
	campo.legenda.emit(t, 6.0)
	_atualizar()

func _foto_do_lugar(pai: Node3D, p: Vector3, i: int, t: String, giro := Vector3.ZERO) -> void:
	_foto(pai, p, giro).usado.connect(func() -> void:
		if Missoes.avancar("foto", i):
			_pegou_foto(t))

# ---------- a vila ----------

func _vila() -> void:
	_casa(Vector2(-184, 57), PI, 1)
	_casa(Vector2(-150, 60), PI, 2)
	_casa(Vector2(-181, 27), 0, 2)
	_casa(Vector2(-149, 34), 0, 1)
	for q: Array in [[Vector2(-176, 50), 0.05], [Vector2(-158, 42.5), -0.16], [Vector2(-140, 52), 0.10]]:      # postes tortos
		var g := _grupo(q[0])
		_bloco(g, Vector3(0, 2.4, 0), Vector3(0.14, 5.4, 0.14), Sala.velho("madeira"), true, Vector3(0, 0, q[1]))
		_bloco(g, Vector3(-q[1] * 4.6, 4.8, 0), Vector3(1.5, 0.1, 0.1), Sala.velho("madeira"), false)
	for q: Array in [[Vector2(-171, 52.5), 0.4], [Vector2(-160.5, 52), -0.7]]:
		_carro(q[0], q[1])
	_modelo(_grupo(Vector2(-160, 40.5)), "Barril", Vector3.ZERO)
	_festa()

func _carro(p: Vector2, giro: float) -> Node3D:
	var g := _grupo(p, giro)
	var lata := Sala.velho("metal")
	var esc := Sala.velho("escuro")
	paredes.append(Rect2(p - Vector2(2.4, 2.4), Vector2(4.8, 4.8)))
	_bloco(g, Vector3(0, 0.52, 0), Vector3(1.65, 0.55, 3.9), lata)
	_bloco(g, Vector3(0, 1.02, 0.25), Vector3(1.45, 0.55, 1.9), esc, true)
	_bloco(g, Vector3(0, 1.32, 0.25), Vector3(1.5, 0.08, 1.95), lata, false)
	for x: float in [-0.82, 0.82]:
		for z: float in [-1.25, 1.25]:
			_roda(g, Vector3(x, 0.26, z), 0.30, 0.2, esc).rotation.z = PI / 2
	campo._obstaculo(p.x, p.y, 1.8)
	return g

## Vinte e dois anos depois, as luzes da festa continuam acesas.
func _festa() -> void:
	var g := _casa(Mundo.CASA, 0, 0)
	var mad := Sala.velho("madeira")
	_modelo(g, "sala_hera1", Vector3(-3.9, 0, 3.6))
	_bloco(g, Vector3(-0.9, 0.76, -0.7), Vector3(2.6, 0.07, 1.15), mad)
	for x: float in [-2.05, 0.25]:
		for z: float in [-1.15, -0.25]:
			_bloco(g, Vector3(x, 0.4, z), Vector3(0.08, 0.7, 0.08), mad, false)
	_bloco(g, Vector3(-0.9, 0.80, -0.7), Vector3(2.7, 0.012, 0.7), _cor(Color(0.42, 0.33, 0.27)), false)
	for q: Array in [[-1.9, 0.35, 0.2, 0.0], [-0.9, 0.45, -0.1, 0.0], [0.2, 0.7, 0.9, 1.45], [-1.5, -1.75, PI, 0.0], [-0.3, -1.8, PI + 0.3, 0.0]]:
		_cadeira(g, Vector3(q[0], 0.04, q[1]), q[2], q[3])
	var louca := _cor(Color(0.62, 0.60, 0.54), 0, 0.3)
	for q: Vector2 in [Vector2(-1.9, -0.32), Vector2(-0.95, -0.3), Vector2(0.05, -0.33), Vector2(-1.5, -1.06), Vector2(-0.3, -1.08)]:
		_roda(g, Vector3(q.x, 0.812, q.y), 0.12, 0.014, louca)
		_roda(g, Vector3(q.x + 0.2, 0.85, q.y + 0.02), 0.032, 0.09, _cor(CORES_FESTA[int(absf(q.x * 10)) % 4] * 0.6))
	# o bolo que ninguem cortou
	_roda(g, Vector3(-0.85, 0.87, -0.7), 0.22, 0.12, _cor(Color(0.24, 0.17, 0.12), 0, 0.9))
	_roda(g, Vector3(-0.85, 0.96, -0.7), 0.16, 0.07, _cor(Color(0.36, 0.36, 0.27), 0, 0.95))
	for i in 10:
		var a := TAU * i / 10
		_roda(g, Vector3(-0.85 + cos(a) * 0.12, 1.02, -0.7 + sin(a) * 0.12), 0.006, 0.07, _cor(CORES_FESTA[i % 4] * 0.8))
	for i in 3:                                   # chapeus de papel
		var q: Vector3 = [Vector3(-1.5, 0.88, -0.75), Vector3(0.1, 0.88, -0.95), Vector3(0.9, 0.09, 1.3)][i]
		_roda(g, q, 0.075, 0.17, _cor(CORES_FESTA[i] * 0.7), 0.004).rotation.z = 0.0 if i < 2 else 1.4
	for q: Array in [[Vector3(-3.7, 0.20, -2.7), Vector3(0.5, 0.36, 0.45), 0], [Vector3(-3.2, 0.14, -2.9), Vector3(0.35, 0.24, 0.3), 2], [Vector3(-3.7, 0.47, -2.75), Vector3(0.3, 0.18, 0.28), 1]]:
		_bloco(g, q[0], q[1], _cor(CORES_FESTA[q[2]] * 0.55, 0, 0.5), false, Vector3(0, 0.2 * q[2], 0))
		_bloco(g, q[0], q[1] * Vector3(0.14, 1.03, 1.03), _cor(CORES_FESTA[q[2] + 1] * 0.8, 0, 0.5), false, Vector3(0, 0.2 * q[2], 0))
	for i in 7:                                   # baloes murchos
		_bola(g, [Vector3(3.6, 0.11, 2.7), Vector3(3.9, 0.10, 2.2), Vector3(-3.9, 0.11, 2.8), Vector3(2.4, 0.09, -2.9), Vector3(-4.0, 0.10, 1.6), Vector3(0.4, 0.10, 2.4), Vector3(3.3, 0.09, -0.6)][i], 0.11 + 0.02 * (i % 3), _cor(CORES_FESTA[i % 4] * 0.65, 0, 0.35), 0.75)
	# varal de lampadas coloridas e bandeirinhas, de parede a parede
	for v in 2:
		for i in 13:
			var k := i / 12.0
			var p := Vector3(-4.3 + 8.6 * k, 2.55 - 0.5 * sin(PI * k), (-2.9 + 5.8 * k) * (1 if v == 0 else -1))
			_bola(g, p, 0.034, _cor(CORES_FESTA[(i + v) % 4], 0.15 if (i * 7 + v) % 5 == 0 else 3.5))
			if i % 2 == 1:
				var pr := PrismMesh.new()
				pr.size = Vector3(0.2, 0.24, 0.01)
				_malha(g, pr, p - Vector3(0, 0.15, 0), _cor(CORES_FESTA[(i / 2 + v) % 4] * 0.5), Vector3(PI, 0.6, 0))
	_luz(g, Vector3(-1.6, 1.95, 0.2), Color(1, 0.62, 0.34), 1.7, 6.0, true)
	_luz(g, Vector3(2.4, 2.1, 1.0), Color(0.95, 0.42, 0.30), 0.8, 4.5)
	_luz(g, Vector3(2.6, 2.1, -1.8), Color(0.35, 0.65, 0.9), 0.6, 4.0)
	var jan := SpotLight3D.new()                    # a janela acesa chama de longe
	jan.light_color = Color(1, 0.62, 0.34)
	jan.light_energy = 5
	jan.spot_range = 16
	jan.spot_angle = 38
	jan.light_volumetric_fog_energy = 4
	jan.position = Vector3(-2.4, 2.0, 2.9)
	jan.rotation = Vector3(-0.35, PI, 0)
	g.add_child(jan)
	_placa(g, "FELIZ ANIVERSÁRIO, BIA", Vector3(0.35, 1.72, -3.39), 0.0036, Color(1.0, 0.30, 0.20))
	# desenho da menina: ela, os pais e um dinossauro
	_malha(g, QuadMesh.new(), Vector3(2.6, 1.55, -3.395), _cor(Color(0.7, 0.66, 0.55))).scale = Vector3(0.6, 0.42, 1)
	for i in 4:
		_bloco(g, Vector3(2.42 + i * 0.1, 1.47, -3.392), Vector3(0.015, 0.09 + 0.05 * (i % 2), 0.002), _cor(CORES_FESTA[i] * 0.6), false)
		_bola(g, Vector3(2.42 + i * 0.1, 1.55 + 0.03 * (i % 2), -3.40), 0.022, _cor(CORES_FESTA[i] * 0.6))
	_bloco(g, Vector3(-1.75, 0.815, -0.62), Vector3(0.2, 0.004, 0.14), _cor(Color(0.85, 0.8, 0.66), 0.1), false, Vector3(0, 0.4, 0))
	cartao = _ponto(g, Vector3(-1.75, 0.95, -0.5), "Ler o cartão", 0.0, 2.0)
	cartao.usado.connect(func() -> void:
		campo.legenda.emit("“Feliz 10 anos, Bia! Papai vem assim que acabar o turno no Posto 3.”\nNinguém chegou a cortar o bolo.", 7.0)
		campo.davi._tocar(Kit.som("pagina"), -6, 1)
		if Missoes.avancar("aniversario", 1):
			_t_toque = 5.0
			_atualizar())
	# o telefone, em um aparador junto da parede do fundo
	_bloco(g, Vector3(3.6, 0.42, -3.05), Vector3(1.0, 0.8, 0.5), mad)
	var verm := _cor(Color(0.45, 0.05, 0.04), 0, 0.25)
	_bloco(g, Vector3(3.6, 0.87, -3.02), Vector3(0.24, 0.09, 0.20), verm, false)
	_bloco(g, Vector3(3.6, 0.95, -3.02), Vector3(0.28, 0.045, 0.06), verm, false)
	for x: float in [3.48, 3.72]:
		_bola(g, Vector3(x, 0.935, -3.02), 0.038, verm)
	_roda(g, Vector3(3.6, 0.92, -2.955), 0.05, 0.012, louca).rotation.x = 1.0
	_luz(g, Vector3(3.6, 1.5, -2.6), Color(1, 0.72, 0.42), 0.7, 2.2)
	telefone = _ponto(g, Vector3(3.6, 1.0, -2.8), "Atender o telefone", 0.0, 1.9)
	telefone.usado.connect(_atender)
	_toque = Kit.fonte3d(g, 70, 2)
	_toque.position = Vector3(3.6, 1, -3)

func _cadeira(g: Node3D, p: Vector3, giro: float, tomba: float) -> void:
	var c := Node3D.new()
	c.position = p + Vector3(0, 0.2 if tomba > 0 else 0.0, 0)
	c.rotation = Vector3(0, giro, tomba)
	g.add_child(c)
	var mad := Sala.velho("madeira")
	_bloco(c, Vector3(0, 0.45, 0), Vector3(0.40, 0.04, 0.40), mad, false)
	_bloco(c, Vector3(0, 0.75, 0.18), Vector3(0.40, 0.55, 0.035), mad, false)
	for x: float in [-0.17, 0.17]:
		for z: float in [-0.17, 0.17]:
			_bloco(c, Vector3(x, 0.22, z), Vector3(0.04, 0.44, 0.04), mad, false)

func _atender() -> void:
	if not Missoes.avancar("aniversario", 2):
		return
	_toque.stop()
	_atualizar()
	campo.davi._tocar(Kit.som("telefone_lia"), 0, 1)
	campo.legenda.emit("[telefone] — Aqui é Lia Moura, da Gênesis. Saiam agora.\nNão esperem o aviso oficial. Ele não vem.", 8.0)
	await campo._esperar(9.5)
	campo.legenda.emit("A gravação é de dois dias antes do acidente.", 5.0)
	await campo._esperar(4.0)
	campo.visita_na_vila()          # o toque foi ouvido la fora

# ---------- o gigante ----------

func _clareira() -> void:
	var g := _grupo(Mundo.GIGANTE)
	var t := _modelo(g, "torre", Vector3(-13, 0.75, -6.5), Vector3(0, 0.12, -PI / 2 + 0.03))
	_bloco(g, Vector3(1.0, 0.7, -8.2), Vector3(28, 1.5, 1.4), Sala.velho("metal"), true, Vector3(0, 0.12, 0)).visible = false
	t.name = "torre_caida"
	for x in range(-12, 15, 4):
		campo._obstaculo(Mundo.GIGANTE.x + x, Mundo.GIGANTE.y - 6.5 - x * 0.12, 1.6)
	if Missoes.feita("gigante"):
		_sangue(g)
		return
	ferido = campo._novo("brachiosaurus", Vector3(Mundo.GIGANTE.x, 0, Mundo.GIGANTE.y), 0.72)
	ferido.rotation.y = PI + 0.5
	ferido.ocupado = true
	ferido.anim.play("Baixar")
	ferido.anim.seek(ferido.anim.get_animation("Baixar").length * 0.5, true)
	ferido.anim.speed_scale = 0.0
	ferido.reset_physics_interpolation()
	_sangue(g)
	var aco := Sala.velho("escuro")
	for i in 3:
		var a: float = [0.5, 2.2, 3.9][i]
		var fora := Vector3(sin(a) * 5.6, 0, cos(a) * 5.0)
		var perna := Vector3(sin(a) * 1.0, 1.1, cos(a) * 1.3)
		_bloco(g, fora + Vector3(0, 0.45, 0), Vector3(0.55, 1.1, 0.55), Sala.velho("amarelo"))
		var n := _ponto(g, fora + Vector3(0, 1.05, 0), "Segure para soltar o cabo", 3.5, 2.1)
		_roda(n, Vector3.ZERO, 0.22, 0.2, aco).rotation.x = PI / 2
		var cabo := _roda(n, (perna - fora - Vector3(0, 1.05, 0)) / 2.0, 0.035, (perna - fora - Vector3(0, 1.05, 0)).length(), aco)
		cabo.basis = Basis(Quaternion(Vector3.UP, (perna - fora - Vector3(0, 1.05, 0)).normalized()))
		cabo.name = "cabo"
		n.girou.connect(func() -> void:
			campo.davi._tocar(Kit.som("manivela"), -2, 0.6)
			Ruido.emitir(campo.davi.global_position, 12))
		n.usado.connect(_soltar.bind(n))
		cabos.append(n)
	for i in clampi(Missoes.passo["gigante"] - 1, 0, 3):
		_cortado(cabos[i])
	# a caixa de ferramentas de quem subiu na torre
	var cx := _grupo(Mundo.GIGANTE + Vector2(-8.6, -3.6), 0.5)
	var verm := _cor(Color(0.42, 0.08, 0.05), 0.0, 0.5)
	_bloco(cx, Vector3(0, 0.12, 0), Vector3(0.62, 0.24, 0.30), verm)
	_bloco(cx, Vector3(0, 0.33, -0.22), Vector3(0.62, 0.05, 0.30), verm, false, Vector3(1.2, 0, 0))
	_luz(cx, Vector3(0, 0.9, 0.4), Color(1, 0.72, 0.42), 0.8, 3.4)
	alicate = _achado(cx, Vector3(0, 0.3, 0), "alicate_torre", "Pegar o alicate", "Um alicate de cortar cabo. O dono não voltou para buscar.", _com_alicate, 2.6)
	for s: float in [-1.0, 1.0]:
		_bloco(alicate, Vector3(s * 0.05, 0.0, 0.10), Vector3(0.03, 0.03, 0.34), _cor(Color(0.65, 0.42, 0.06)), false, Vector3(0, s * 0.16, 0))
	_bloco(alicate, Vector3(0, 0.0, -0.12), Vector3(0.08, 0.03, 0.12), Kit.material("metal"), false)
	_com_alicate()

func tem_alicate() -> bool:
	return Missoes.tem("alicate_torre") or Missoes.passo["gigante"] >= 2      # partidas antigas ja soltavam a mao

func _com_alicate() -> void:
	var tem := tem_alicate()
	alicate.ativo = not tem
	alicate.visible = not tem
	for n in cabos:
		n.texto = "Segure para soltar o cabo" if tem else "Olhar o cabo"
		n.segurar = 3.5 if tem else 0.0

func _sangue(g: Node3D) -> void:
	for q: Array in [[Vector3(1.6, 0, 1.4), 4.5], [Vector3(-1.4, 0, -1.6), 3.4], [Vector3(3.6, 0, 3.8), 1.8]]:
		var d := Decal.new()
		d.texture_albedo = load("res://texturas/sangue.png")
		d.size = Vector3(q[1], 1.6, q[1])
		d.position = q[0]
		d.rotation.y = q[1] * 2.0
		d.modulate = Color(0.75, 0.55, 0.5)
		g.add_child(d)

func _cortado(n: Ponto) -> void:
	n.ativo = false
	n.get_node("cabo").visible = false

func _soltar(n: Ponto) -> void:
	if not tem_alicate():
		campo.legenda.emit("O aço está esticado demais para soltar com a mão. Falta uma ferramenta.", 4.5)
		return
	_cortado(n)
	campo.davi._tocar(Kit.som("estalo"), 0, 0.7)
	ferido.falar("canto_gigante", 6)
	Missoes.avancar("gigante", Missoes.passo["gigante"])
	campo.guardar()
	if Missoes.feita("gigante"):
		await campo._esperar(1.5)
		ferido.anim.speed_scale = 0.6          # ergue a cabeca antes de ir
		await campo._esperar(ferido.anim.get_animation("Baixar").length)
		ferido.ocupado = false
		ferido.ir(Vector3(Mundo.GIGANTE.x + 34, 0, -34), 1.5)
		campo.legenda.emit("Ele está de pé. Os cabos deixaram uma cicatriz na perna.", 5.0)
	else:
		campo.cacada_do_sangue()

# ---------- mirante velho, estacao e ossada ----------

func _mirante() -> void:
	var g := _grupo(Mundo.MIRANTE)
	var mad := Sala.velho("madeira")
	paredes.append(Rect2(Mundo.MIRANTE - Vector2(3, 3), Vector2(6, 13)))
	_bloco(g, Vector3(0, 2.42, 0), Vector3(4.2, 0.16, 4.2), mad)
	for x: float in [-1.95, 1.95]:
		for z: float in [-1.95, 1.95]:
			_bloco(g, Vector3(x, 1.7, z), Vector3(0.18, 4.4, 0.18), mad)
		_bloco(g, Vector3(x, 3.4, 0), Vector3(0.08, 0.1, 4.0), mad)
	_bloco(g, Vector3(0, 3.4, -1.95), Vector3(4.0, 0.1, 0.08), mad)
	for x: float in [-1.35, 1.35]:
		_bloco(g, Vector3(x, 3.4, 1.95), Vector3(1.2, 0.1, 0.08), mad)
	Kit.escada(g, Vector3(0, 0, 4.9), 12, 2.5 / 12.0, 0.24, 1.3, "metal")
	_luz(g, Vector3(0, 4.3, -0.6), Color(1, 0.72, 0.38), 1.6, 8.0)
	_bola(g, Vector3(0, 4.3, -0.6), 0.06, Kit.material("brilho"))
	_foto_do_lugar(g, Vector3(0.6, 3.62, -1.9), 2, "A mulher da foto é Lia, de cabelo já grisalho.\nA data é de seis anos depois do acidente.")
	var p := Ponto.criar(g, Vector3(-1.2, 3.5, -1.7), "Esperar o amanhecer", 1.2)      # outra cena: Travessia
	p.alcance = 1.5
	p.usado.connect(func() -> void:
		if campo.davi.controle and not campo.em_perigo():
			campo.davi.controle = false
			campo.eventos["amanhecer"] = true
			campo.viajar.emit())

func _estacao() -> void:
	var g := _grupo(Mundo.ESTACAO)
	var con := Sala.velho("concreto")
	var esc := Sala.velho("escuro")
	paredes.append(Rect2(Mundo.ESTACAO - Vector2(4.6, 4.0), Vector2(9.2, 8.0)))
	_bloco(g, Vector3(0, -0.12, 0), Vector3(7.4, 0.32, 5.8), con)
	_muro(g, Vector2(-3.6, 2.8), Vector2(3.6, 2.8), 2.8, con, [[1.9, 1.3, 0.04, 2.25], [5.0, 1.8, 1.1, 1.9]])
	_muro(g, Vector2(-3.6, -2.8), Vector2(3.6, -2.8), 2.8, con)
	_muro(g, Vector2(-3.6, -2.8), Vector2(-3.6, 2.8), 2.8, con, [[2.8, 1.2, 1.3, 1.9]])
	_muro(g, Vector2(3.6, -2.8), Vector2(3.6, 2.8), 2.8, con)
	_bloco(g, Vector3(0, 2.92, 0), Vector3(7.8, 0.24, 6.2), con)
	for x in [-2, 2]:
		campo._obstaculo(Mundo.ESTACAO.x + x, Mundo.ESTACAO.y, 3.2)
	# a antena
	_bloco(g, Vector3(1.4, 4.2, -0.8), Vector3(0.18, 2.6, 0.18), esc, false)
	var prato := CylinderMesh.new()
	prato.top_radius = 2.0
	prato.bottom_radius = 0.25
	prato.height = 0.75
	prato.cap_top = false
	var lata := StandardMaterial3D.new()
	lata.albedo_color = Color(0.34, 0.35, 0.33)
	lata.albedo_texture = load("res://texturas/metal.png")
	lata.roughness = 0.6
	lata.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malha(g, prato, Vector3(1.4, 5.7, -0.6), lata, Vector3(0.9, 0.5, 0))
	_luz(g, Vector3(1.4, 6.6, -0.6), Color(1, 0.12, 0.06), 2.2, 9.0)
	_bola(g, Vector3(1.4, 6.6, -0.6), 0.07, Kit.material("luz_vermelha"))
	_modelo(g, "Bancada", Vector3(1.6, 0.04, -2.25))
	_modelo(g, "Armario", Vector3(3.2, 0.04, 0.4), Vector3(0, -PI / 2, 0))
	_modelo(g, "Caixote", Vector3(-3.0, 0.04, -2.2), Vector3(0, 0.3, 0))
	_modelo(g, "sala_hera2", Vector3(-3.4, 0, -0.6), Vector3(0, PI / 2, 0))
	_cadeira(g, Vector3(-0.5, 0.04, -1.2), 0.3, 0.0)
	# transmissor: caixa com mostrador e valvulas acesas
	_bloco(g, Vector3(-0.8, 0.42, -2.35), Vector3(1.6, 0.8, 0.7), Sala.velho("metal"))
	_bloco(g, Vector3(-0.8, 1.15, -2.45), Vector3(1.3, 0.65, 0.45), esc)
	for i in 5:
		_tubos.append(_bola(g, Vector3(-1.25 + i * 0.22, 1.28, -2.21), 0.045, _cor(Color(1, 0.45, 0.15), 4.0)))
	for x: float in [-1.2, -0.4]:
		_roda(g, Vector3(x, 1.0, -2.21), 0.09, 0.03, _cor(Color(0.75, 0.68, 0.48), 0.5)).rotation.x = PI / 2
	_luz_radio = _luz(g, Vector3(-0.8, 1.35, -1.7), Color(1, 0.5, 0.2), 1.8, 4.5, true)
	_radio = Kit.fonte3d(g, 95, 7)
	_radio.position = Vector3(-0.8, 1.4, -2.2)
	_bloco(g, Vector3(1.3, 0.955, -2.05), Vector3(0.22, 0.02, 0.3), _cor(Color(0.75, 0.70, 0.55), 0.12), false, Vector3(0, 0.3, 0))
	_luz(g, Vector3(1.4, 1.7, -1.7), Color(0.9, 0.85, 0.6), 0.6, 2.4)
	diario = _ponto(g, Vector3(1.3, 1.1, -1.9), "Ler o diário de escuta", 0.0, 1.9)
	diario.usado.connect(func() -> void:
		campo.legenda.emit("“Dia 9. A voz pede socorro na mesma hora, com as mesmas palavras.\nDia 12. Não é gravação. Hoje ela me chamou com a minha própria voz.”", 9.0)
		campo.davi._tocar(Kit.som("pagina"), -6, 1)
		if Missoes.avancar("vozes", 1):
			_atualizar())
	transmissor = _ponto(g, Vector3(-0.8, 1.2, -2.0), "Segure para desligar o transmissor", 2.5, 1.9)
	transmissor.usado.connect(_desligar)

func _desligar() -> void:
	if not Missoes.avancar("vozes", 2):
		return
	_atualizar()
	_radio.stop()
	campo.davi._tocar(Kit.som("clique"), 0, 0.6)
	campo._calado = 25.0
	await campo._esperar(4.5)
	var l := Kit.fonte3d(self, 60, 3)               # agora sem chiado, e do lado de fora
	l.global_position = Vector3(Mundo.ESTACAO.x - 13, campo.altura(Mundo.ESTACAO.x - 13, Mundo.ESTACAO.y + 9) + 1.4, Mundo.ESTACAO.y + 9)
	l.stream = Kit.som("voz_imitada")
	l.play()
	campo.legenda.emit("— Socorro. Tem alguém aí?", 4.0)
	await campo._esperar(5.0)
	campo.legenda.emit("O transmissor está desligado. A voz veio lá de fora.", 5.0)
	await campo._esperar(6.0)
	l.queue_free()

func _ossada() -> void:
	var g := _grupo(Mundo.OSSADA, PI / 2 + 0.25)
	var m := Kit.modelo("ossada")
	g.add_child(m)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		mi.create_trimesh_collision()
	for i in 6:
		var q: Vector3 = g.transform * Vector3(0, 0, -9 + i * 4)
		campo._obstaculo(q.x, q.z, 1.8)
	_foto_do_lugar(g, Vector3(1.32, 1.32, 11.4), 0, "Na foto, o esqueleto e duas crianças sentadas no crânio.\nAtrás: “A margem leste do lago. Não entre na água.”")
	_luz(g, Vector3(1.6, 2.1, 12.2), Color(1, 0.72, 0.38), 0.9, 4.0)
	_modelo(g, "Lanterna", Vector3(2.4, 0.12, 12.6), Vector3(0, 0.8, 0))
	var h := _grupo(Mundo.MARGEM)                   # a margem do lago
	_bloco(h, Vector3(0, 0.6, 0), Vector3(0.1, 1.5, 0.1), Sala.velho("madeira"))
	_foto_do_lugar(h, Vector3(0, 1.15, 0.08), 1, "Na foto, a vela de um Espinossauro corta a água ao pôr do sol.\nAtrás: “O mirante velho, a oeste. Dali se vê o vale.”")
	_luz(h, Vector3(0, 1.6, 0.5), Color(1, 0.72, 0.38), 0.9, 4.5)

## Coisas uteis para quem sai da trilha.
func suprir() -> void:
	for q: Array in [["curativo", Mundo.CASA + Vector2(-3.6, -1.2), 0.08], ["sinalizador", Mundo.CASA + Vector2(3.9, 0.4), 0.09], ["sinalizador", Mundo.ESTACAO + Vector2(2.6, -1.6), 0.09], ["curativo", Mundo.ESTACAO + Vector2(-3.0, -2.2), 0.72],
			["sinalizador", Mundo.GIGANTE + Vector2(-9, 7), 0.06], ["curativo", Mundo.GIGANTE + Vector2(-8.4, 7.4), 0.06], ["sinalizador", Mundo.OSSADA + Vector2(3, 5), 0.06], ["curativo", Mundo.ACAMPAMENTO + Vector2(2.6, -2.6), 0.84], ["sinalizador", Mundo.BEBEDOURO + Vector2(-6.4, 3.2), 0.06]]:
		var p: Vector2 = q[1]
		Pegavel.criar(campo, q[0], Vector3(p.x, campo.altura(p.x, p.y) + q[2], p.y), Vector3(PI / 2, 0.8, 0) if q[0] == "sinalizador" else Vector3(0, 0.6, 0))
	for p: Vector2 in [Vector2(-60, 80), Vector2(-130, 53), Vector2(-172, 48), Vector2(-194, 10), Vector2(-181, -26), Vector2(-178, -36), Vector2(-120, -55), Vector2(60, 73), Vector2(110, 40), Vector2(132, 18), Vector2(172, 7), Vector2(199, -8), Vector2(160, -51), Vector2(100, -64)]:
		Pegavel.criar(campo, "pedra", Vector3(p.x, campo.altura(p.x, p.y) + 0.03, p.y), Vector3(0, p.x, 0))

func animais() -> void:
	for q: Array in [[Vector2(-214, 2), 0.95], [Vector2(-218, -14), 0.4], [Vector2(-222, 18), 0.85]]:
		var b: Vulto = campo._novo("brachiosaurus", Vector3(q[0].x, 0, q[0].y), q[1])
		b.rotation.y = q[0].y
		b.forca = 0.0
		pasto.append(b)
	add_child(chifres)
	chifres.montar(campo, Mundo.CAMPINA)
	guia.l = self
	add_child(guia)
	guia.montar()
	torres.l = self
	add_child(torres)
	torres.montar()
	eremita.l = self
	add_child(eremita)
	eremita.montar()
	promessa.l = self
	add_child(promessa)
	promessa.montar()
	cinco.l = self
	add_child(cinco)
	cinco.montar()
	rui.l = self
	add_child(rui)
	rui.montar()
	balsa.l = self
	add_child(balsa)
	balsa.montar()
	minas.l = self
	add_child(minas)
	minas.montar()
	teatro.l = self
	add_child(teatro)
	teatro.montar()

# ---------- andamento ----------

func _atualizar() -> void:
	var a: int = Missoes.passo["aniversario"]
	cartao.ativo = a >= 0
	telefone.ativo = a == 2
	diario.ativo = Missoes.passo["vozes"] >= 0
	transmissor.ativo = Missoes.passo["vozes"] == 2
	var ligado: bool = not Missoes.feita("vozes")
	_luz_radio.visible = ligado
	for t in _tubos:
		(t.material_override as StandardMaterial3D).emission_energy_multiplier = 4.0 if ligado else 0.0
	for i in fotos.size():                          # 0 mirante, 1 ossada, 2 margem, 3 encruzilhada
		fotos[i].ativo = Missoes.passo["foto"] == [2, 0, 1, -1][i]
		fotos[i].visible = fotos[i].ativo

func _dentro(p: Vector3, centro: Vector2, meio: Vector2) -> bool:
	return absf(p.x - centro.x) < meio.x and absf(p.z - centro.y) < meio.y

## Chamado a cada passo de fisica com a posicao do jogador.
func vigiar(dt: float, p: Vector3) -> void:
	var q := Vector2(p.x, p.z)
	var aqui := ""                                 # so o mais perto: dois lugares vizinhos nao disputam o ponto seguro
	for l: String in ABRIGOS:
		if l == "cabana" and not Lembrancas.pronta():      # so depois que Joaquim a deixa para ele
			continue
		var longe := q.distance_to(Mundo.LUGARES[l][1])
		if longe < (22.0 if l == "campina" else 26.0) and (aqui == "" or longe < q.distance_to(Mundo.LUGARES[aqui][1])):
			aqui = l
	if aqui != "" and not guia.guiando() and q.distance_to(Mundo.REFUGIO) >= 11:              # la os pontos seguros sao os dela
		if campo.abrigo != ABRIGOS[aqui] and not campo.em_perigo():
			campo.abrigar(ABRIGOS[aqui])
			if Missoes.visitar(aqui):
				campo.lugar.emit(Mundo.LUGARES[aqui][0])
	if q.distance_to(ENTRADA_LESTE) < 9 and campo.abrigo != ENTRADA_LESTE and not campo.em_perigo():
		campo.abrigar(ENTRADA_LESTE)
	if q.distance_to(Mundo.CASA) < 55:
		Missoes.achar("aniversario")
		if _dentro(p, Mundo.CASA, Vector2(4.4, 3.4)) and Missoes.avancar("aniversario", 0):
			_atualizar()
			campo.legenda.emit("A mesa ainda está posta.", 4.0)
		cartao.ativo = true
	if Missoes.passo["aniversario"] == 2 and q.distance_to(Mundo.CASA) < 60:
		_t_toque -= dt
		if _t_toque < 0:
			_t_toque = 6.0
			_toque.stream = Kit.som("telefone_loop").duplicate()
			_toque.stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
			_toque.play()
			if q.distance_to(Mundo.CASA) < 9:
				campo._dizer("telefone", "O telefone está tocando.")
	if not Missoes.feita("vozes") and q.distance_to(Mundo.ESTACAO) < 85:
		_t_radio -= dt
		if _t_radio < 0 and not _radio.playing:
			_t_radio = 16.0
			_radio.stream = Kit.som("radio_socorro")
			_radio.play()
			campo._dizer("estacao", "[rádio] — Socorro. Tem alguém aí? Eu estou aqui embaixo.")
			Missoes.achar("vozes")
		if _dentro(p, Mundo.ESTACAO, Vector2(3.5, 2.7)) and Missoes.avancar("vozes", 0):
			_atualizar()
			campo.legenda.emit("Não há ninguém aqui. Só o rádio.", 4.0)
	if ferido and ferido.visible:
		_ferido(dt, q.distance_to(Vector2(ferido.global_position.x, ferido.global_position.z)))
	if Missoes.passo["iara"] >= 3 and q.distance_to(Mundo.REFUGIO) < 10 and Missoes.visitar("refugio"):
		campo.lugar.emit(Mundo.LUGARES["refugio"][0])
	crias.vigiar(dt, p)
	chifres.vigiar(dt, p)
	guia.vigiar(dt, p)
	torres.vigiar(dt, p)
	eremita.vigiar(dt, p)
	promessa.vigiar(dt, p)
	cinco.vigiar(dt, p)
	rui.vigiar(dt, p)
	balsa.vigiar(dt, p)
	minas.vigiar(dt, p)
	teatro.vigiar(dt, p)
	_t_pasto -= dt
	if _t_pasto < 0:
		_t_pasto = 5.0
		var b: Vulto = pasto.pick_random()
		if not b.ocupado and b.destino == Vector3.INF:      # nao para no meio do caminho
			b.agir("Baixar")

func _ferido(dt: float, d: float) -> void:
	if Missoes.feita("gigante"):
		if not ferido.ocupado and (d > 90 or ferido.destino == Vector3.INF and d > 40):
			ferido.visible = false
			ferido.process_mode = Node.PROCESS_MODE_DISABLED
		return
	_respira += dt
	ferido.anim.seek(ferido.anim.get_animation("Baixar").length * (0.5 + 0.03 * sin(_respira * 1.3)), true)
	if d > 80:
		return
	_t_gemido -= dt
	if _t_gemido < 0:
		_t_gemido = 15.0
		ferido.falar("canto_gigante", 5)
		Missoes.achar("gigante")
	if d < 13 and Missoes.avancar("gigante", 0):
		campo.legenda.emit("Os cabos da torre caída prendem as pernas dele.", 5.0)
	for c in cabos:
		c.ativo = Missoes.passo["gigante"] >= 1 and c.get_node("cabo").visible
