class_name Centro
extends Bairro
## Missao 9, O Dono da Avenida. O centro da cidade, de noite. O T. rex ronda a rua sem parar; quem quer chegar a
## central telefonica atravessa a farmacia, o mercado, o cinema e o hotel por dentro. Um despertador de corda
## leva o bicho ate a vitrine enquanto se sai pela outra porta.

const COMECO := Vector2(0, 37)
const FARMACIA := Rect2(-22, -4, 14, 34)
const MERCADO := Rect2(8, -44, 14, 40)
const CINEMA := Rect2(8, -96, 16, 36)
const HOTEL := Rect2(-22, -140, 14, 52)
const SALAS: Array[Rect2] = [FARMACIA, MERCADO, CINEMA, HOTEL]
const VIDRO := Rect2(8, -86, 16, 14)             # o corredor do cinema, coberto de cacos
const CENTRAL := Vector2(0, -159.4)
const PORTAS := {"farmacia": Vector2(-8, 26), "farmacia2": Vector2(-8, -1), "mercado": Vector2(8, -8), "mercado2": Vector2(16, -44), "cinema": Vector2(16, -60), "cinema2": Vector2(8, -92), "hotel": Vector2(-8, -100), "hotel2": Vector2(-8, -136)}
const RONDA := [[0, -20], [0, 16], [0, -30], [0, -52], [44, -52], [0, -52], [-44, -52], [0, -52], [0, -96], [0, -146], [0, -110], [0, -70]]
const REGRA := "Ele vê quem fica em pé perto das vitrines ou no meio da rua.\nDê corda em um despertador e saia pela outra porta."
const FUNDO := 4.2                               # a esta distancia da vitrine ele ja nao alcanca

var dono: Dono
var vitrines: Array[Vector3] = []               # x, z, largura
var relogios: Array[Dictionary] = []
var entrada: Ponto                               # a porta da central
var livro: Ponto
var volta: Ponto
var _coracao: AudioStreamPlayer
var _bate := 0.0
var _caco := 0.0
var _cabeca := 0                                 # o susto do hotel: 1 a tabua caiu, 2 ele ja rugiu
var _atras := 25.0                               # de vez em quando a ronda passa perto do jogador
var _marcado := -1

func piso(p: Vector3) -> Array:
	if _no_vidro(p):
		return ["Metal", 1.0]
	return ["Madeira", 1.0] if dentro(p) else ["Concreto", 1.0]

func sala(p: Vector3) -> int:
	for i in SALAS.size():
		if SALAS[i].has_point(Vector2(p.x, p.z)):
			return i
	return -1

func dentro(p: Vector3) -> bool:
	return sala(p) >= 0

## Longe das vitrines, ou agachado debaixo do peitoril.
func abrigado(p: Vector3) -> bool:
	if not dentro(p):
		return false
	return davi.mov.agachado or absf(p.x) - 8.0 > FUNDO or not vitrines.any(func(v: Vector3) -> bool: return v.x * p.x > 0 and absf(p.z - v.y) < v.z / 2 + 1.7)

func _no_vidro(p: Vector3) -> bool:
	return VIDRO.has_point(Vector2(p.x, p.z))

func _ready() -> void:
	numero = 9
	missao = "avenida"
	meia = 90.0
	z_sul = 100.0
	z_norte = -230.0
	seguro = COMECO
	ruas = [Rect2(-7.6, -158, 15.2, 180), Rect2(-70, -58.6, 140, 13.2)]
	_rng.seed = 91
	_entardecer(1.0)
	_asfalto(-52.0, Vector4(500, 500, 510, 510))
	_fechar(4.0)
	_montar_pecas()
	_quarteiroes()
	_a_farmacia()
	_o_mercado()
	_o_cinema()
	_o_hotel()
	_a_central()
	_na_rua()
	_criar_davi(seguro, 0)
	dono = _novo("trex", _em(Vector2(0, -90)), 1.0, Dono.new())
	dono.desviar = _na_rua_larga
	dono.abrigado = abrigado
	dono.coberto = _atras_de_carro
	dono.longe_de = [[COMECO, 15.0]]
	dono.preparar(davi)
	dono.usar_regra(REGRA)
	dono.chega = 5.0
	dono.recolher()
	dono.comecar(RONDA, 0)
	dono.avisou.connect(func(_e: String) -> void: davi.cam.tremor = maxf(davi.cam.tremor, 0.9))
	predadores.append(dono)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "vento_loop", -8).play()
	Kit.fonte(self, "insetos_loop", -28).play()
	Missoes.achar(missao)
	Missoes.seguida = missao
	repor()

# ---------- o lugar ----------

func _quarteiroes() -> void:
	seed(91)
	for q: Array in [[-1, 96, 30], [-1, -4, -44], [-1, -60, -88], [-1, -140, -160], [1, 96, -4], [1, -96, -160]]:
		_fileira(Vector2(8 * q[0], q[1]), Vector2(8 * q[0], q[2]), Vector2(q[0], 0), 15, 3, 7)
	for s: float in [-1.0, 1.0]:
		_fileira(Vector2(25 * s, -44), Vector2(74 * s, -44), Vector2.DOWN, 13, 3, 6)
		_fileira(Vector2(25 * s, -60), Vector2(74 * s, -60), Vector2.UP, 13, 4, 7)
		_fileira(Vector2(15 * s, -160), Vector2(74 * s, -160), Vector2.UP, 14, 4, 7)
		_predio(Rect2(s * 80 - 7, -66, 14, 28), 16.7, TONS[2])

## Terreo aberto, com paredes de verdade, e o predio inteiro por cima.
## vaos: lado ("o", "l", "n", "s") -> [[posicao no mundo, largura, baixo, alto]]
func _salao(r: Rect2, andares: int, tom: Color, vaos: Dictionary, nome: String, placa: Vector2) -> void:
	var a := r.position
	var b := r.end
	var reb := _pele(nome, 1)
	var meio := r.get_center()
	l._bloco(l, Vector3(meio.x, -0.10, meio.y), Vector3(r.size.x, 0.24, r.size.y), _pele(nome, 2))
	l._bloco(l, Vector3(meio.x, 3.44, meio.y), Vector3(r.size.x - 0.1, 0.08, r.size.y - 0.1), _pele(nome, 0))
	var viga := Sala.velho("concreto")
	for k in range(1, int(r.size.y / 6.0) + 1):       # vigas e pilares no fundo
		var z := a.y + k * r.size.y / (int(r.size.y / 6.0) + 1)
		l._bloco(l, Vector3(meio.x, 3.24, z), Vector3(r.size.x - 0.2, 0.34, 0.30), viga, false)
		var lamp := Node3D.new()                      # sem energia ha vinte e dois anos
		lamp.position = Vector3(meio.x - 1.5, 3.30, z + 2.2)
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
		l._muro(l, de, ate, 3.4, reb, lista)
	var alto := 3.5 + 3.2 * andares
	var cima := l._bloco(l, Vector3(meio.x, 3.5 + (alto - 3.5) / 2, meio.y), Vector3(r.size.x, alto - 3.5, r.size.y), _tijolo)
	cima.set_instance_shader_parameter("tom", tom)
	cima.set_instance_shader_parameter("caixa", Vector3(r.size.x, alto + 3.5, r.size.y))
	cima.set_instance_shader_parameter("semente", r.position.y)
	l._bloco(l, Vector3(meio.x, alto, meio.y), Vector3(r.size.x + 0.7, 0.32, r.size.y + 0.7), Sala.velho("concreto"), false)
	l._bloco(l, Vector3(meio.x, 3.5, meio.y), Vector3(r.size.x + 1.6, 0.16, r.size.y + 0.3), Sala.velho("concreto"), false)
	var s := signf(placa.x)
	var g := l._grupo(placa, -s * PI / 2)
	l._bloco(g, Vector3(0, 4.25, 0), Vector3(7.4, 1.0, 0.14), l._cor(tom.darkened(0.55)), false)
	l._placa(g, tr(nome), Vector3(0, 4.25, 0.09), 0.010, Color(0.86, 0.82, 0.68))

## Cada predio com a sua parede, o seu piso e o seu teto: 0 teto, 1 parede, 2 piso.
func _pele(nome: String, parte: int) -> ShaderMaterial:
	var q: Array = {"FARMÁCIA": ["azulejo", Color(0.42, 0.62, 0.52), "azulejo", Color(0.80, 0.90, 0.84)], "MERCADO": ["azulejo", Color(0.74, 0.62, 0.36), "concreto", Color(0.62, 0.60, 0.54)],
		"CINEMA": ["madeira", Color(0.34, 0.09, 0.08), "madeira", Color(0.62, 0.36, 0.30)], "HOTEL": ["madeira", Color(0.30, 0.38, 0.46), "madeira", Color(1.0, 0.82, 0.62)]}[nome]
	var m := Sala.velho("concreto" if parte == 0 else q[0 if parte == 1 else 2]).duplicate() as ShaderMaterial
	m.set_shader_parameter("musgo", [0.05, 0.30, 0.40][parte])
	m.set_shader_parameter("tipo", parte)
	m.set_shader_parameter("buraco", Vector3(900, 0, 900))
	if parte == 1:
		m.set_shader_parameter("tinta", q[1])
	else:
		m.set_shader_parameter("cor", Color(0.50, 0.50, 0.47) if parte == 0 else q[3])
	return m

## Vitrine sem vidro: peitoril, cacos presos na moldura e uma fresta de luz da rua.
func _vitrine(x: float, z: float, larg := 3.0) -> void:
	var s := signf(x)
	vitrines.append(Vector3(x, z, larg))
	l._bloco(l, Vector3(x, 0.92, z), Vector3(0.34, 0.06, larg), Sala.velho("madeira"), false)
	for k in 5:
		var c := l._bloco(l, Vector3(x, 0.98 + 0.06 * (k % 3), z - larg / 2 + 0.3 + k * larg / 5), Vector3(0.012, 0.16 + 0.08 * (k % 3), 0.22), l._cor(Color(0.30, 0.38, 0.40), 0, 0.08), false, Vector3(0.5 * (k % 2) + 0.3, 0, 0))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l._luz(l, Vector3(x + s * 1.6, 2.0, z), Color(0.50, 0.68, 0.92), 0.7, 5.5)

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

## O despertador de lata, com duas campainhas.
func _relogio(p: Vector3) -> void:
	var g := Node3D.new()
	g.position = p
	l.add_child(g)
	var lata := l._cor(Color(0.66, 0.20, 0.10), 0.05, 0.3)
	l._roda(g, Vector3(0, 0.10, 0), 0.10, 0.07, lata).rotation = Vector3(0, 0, PI / 2)
	for s: float in [-1.0, 1.0]:
		l._roda(g, Vector3(s * 0.041, 0.10, 0), 0.085, 0.006, l._cor(Color(0.86, 0.82, 0.66), 0.5, 0.5)).rotation = Vector3(0, 0, PI / 2)
		l._bola(g, Vector3(0, 0.215, s * 0.055), 0.045, Kit.material("latao"), 0.8)
		l._bloco(g, Vector3(0, 0.0, s * 0.05), Vector3(0.02, 0.06, 0.02), Kit.material("latao"), false)
	l._luz(g, Vector3(0, 0.4, 0), Color(1, 0.72, 0.38), 0.7, 2.8)
	var n := l._ponto(g, Vector3(0, 0.1, 0), "Segure para dar corda no despertador", 1.4, 2.4)
	var som := AudioStreamPlayer3D.new()
	som.stream = Kit.som("despertador")
	som.unit_size = 14.0
	som.max_distance = 140.0
	g.add_child(som)
	var d := {"no": g, "ponto": n, "som": som, "t": -1.0, "eco": 0.0, "lado": p}
	relogios.append(d)
	n.girou.connect(func() -> void: davi._tocar(Kit.som("corda"), -16, 2.2))
	n.usado.connect(_dar_corda.bind(d))

func _a_farmacia() -> void:
	_salao(FARMACIA, 3, Color(0.44, 0.52, 0.46), {"l": [[26, 1.5, 0.04, 2.35], [20, 3.0, 0.9, 2.5], [11, 3.0, 0.9, 2.5], [-1, 1.5, 0.04, 2.35]]}, "FARMÁCIA", Vector2(-7.88, 15.5))
	_vitrine(-8, 20)
	_vitrine(-8, 11)
	for z: float in [22.0, 13.5, 5.0]:
		_estante(Vector2(-13.4, z), 5.6)
		_estante(Vector2(-16.6, z), 5.6)
	_estante(Vector2(-21.3, 13), 22.0, true, 0.5)
	var mad := Sala.velho("madeira")
	l._bloco(l, Vector3(-18.0, 0.55, -0.6), Vector3(4.6, 1.1, 0.7), mad)
	l._bloco(l, Vector3(-9.0, 0.42, 20), Vector3(0.7, 0.84, 1.6), mad)
	l._bloco(l, Vector3(-19.5, 2.2, -3.85), Vector3(0.4, 1.3, 0.06), l._cor(Color(0.10, 0.42, 0.22), 0.5), false)
	l._bloco(l, Vector3(-19.5, 2.2, -3.84), Vector3(1.3, 0.4, 0.06), l._cor(Color(0.10, 0.42, 0.22), 0.5), false)
	_relogio(Vector3(-9.0, 0.87, 20))
	l._luz(l, Vector3(-18, 2.8, 0.5), Color(0.55, 0.85, 0.66), 0.8, 8.0)
	l._luz(l, Vector3(-11, 2.6, 26), Color(0.55, 0.68, 0.90), 0.7, 6.0)

func _o_mercado() -> void:
	_salao(MERCADO, 4, Color(0.56, 0.44, 0.30), {"o": [[-8, 1.5, 0.04, 2.35], [-15, 3.0, 0.9, 2.5], [-24, 3.0, 0.9, 2.5], [-33, 3.0, 0.9, 2.5]], "n": [[16, 1.6, 0.04, 2.35]]}, "MERCADO", Vector2(7.88, -20))
	for z: float in [-15.0, -24.0, -33.0]:
		_vitrine(8, z)
	for x: float in [13.6, 17.0, 20.4]:
		_estante(Vector2(x, -17), 9.0, true, 0.45)
		_estante(Vector2(x, -31), 11.0, true, 0.45)
	var mad := Sala.velho("madeira")
	l._bloco(l, Vector3(9.0, 0.42, -24), Vector3(0.7, 0.84, 1.6), mad)
	_relogio(Vector3(9.0, 0.87, -24))
	for k in 3:
		l._bloco(l, Vector3(11.4, 0.5, -7.0 - k * 1.7), Vector3(1.7, 1.0, 0.6), mad)      # caixas
	for q: Array in [[Vector2(12.0, -38.5), 0.4], [Vector2(19.5, -39.5), 1.2], [Vector2(16.3, -23.4), 0.1]]:
		var c := l._grupo(q[0], q[1])                  # carrinhos tombados
		var ara := Sala.velho("metal")
		for y: float in [0.45, 0.62, 0.80]:
			for s: float in [-0.26, 0.26]:
				l._bloco(c, Vector3(s, y, 0), Vector3(0.02, 0.02, 0.9), ara, false)
				l._bloco(c, Vector3(0, y, s * 1.7), Vector3(0.52, 0.02, 0.02), ara, false)
		l._bloco(c, Vector3(0, 0.40, 0), Vector3(0.52, 0.03, 0.9), ara)
		l._bloco(c, Vector3(0, 0.98, 0.52), Vector3(0.56, 0.04, 0.04), l._cor(Color(0.5, 0.12, 0.08)), false)
	l._luz(l, Vector3(16, 2.7, -41), Color(0.55, 0.80, 0.62), 1.0, 7.0)
	l._luz(l, Vector3(18.6, 2.8, -24), Color(0.55, 0.66, 0.88), 0.5, 8.0)

func _o_cinema() -> void:
	_salao(CINEMA, 4, Color(0.52, 0.30, 0.28), {"s": [[16, 1.8, 0.04, 2.4]], "o": [[-92, 1.6, 0.04, 2.35]]}, "CINEMA", Vector2(7.88, -78))
	l._placa(l._grupo(Vector2(16, -59.86)), tr("CINEMA"), Vector3(0, 2.95, 0.02), 0.008, Color(0.90, 0.40, 0.24))
	var pano := l._cor(Color(0.30, 0.05, 0.05), 0, 0.95)
	var mad := Sala.velho("madeira")
	l._bloco(l, Vector3(11.5, 0.6, -63.5), Vector3(4.0, 1.2, 0.8), mad)      # a bilheteria
	for x: float in [9.0, 13.0, 19.0, 23.0]:          # a cortina entre a entrada e a sala
		l._bloco(l, Vector3(x, 1.7, -68), Vector3(3.2 if x > 9 else 2.0, 3.3, 0.12), pano)
	for fila in 6:
		for k in 5:
			for s: float in [0.0, 6.6]:
				if (fila * 5 + k + int(s)) % 7 == 3:
					continue
				var c := l._grupo(Vector2(10.2 + s + k * 0.72 + (0.9 if s > 0 else 0.0), -73.4 - fila * 2.0), 0.0)
				l._bloco(c, Vector3(0, 0.42, 0), Vector3(0.58, 0.12, 0.52), pano, false)
				l._bloco(c, Vector3(0, 0.78, 0.26), Vector3(0.58, 0.72, 0.10), pano)
	l._bloco(l, Vector3(16.5, 1.95, -95.6), Vector3(11, 2.5, 0.08), l._cor(Color(0.52, 0.52, 0.48), 0.10, 0.95), false)
	l._bloco(l, Vector3(14.0, 1.4, -95.5), Vector3(0.12, 1.5, 0.06), l._cor(Color(0.03, 0.03, 0.03)), false, Vector3(0, 0, 0.3))
	var caco := l._cor(Color(0.50, 0.62, 0.66), 0.12, 0.05)
	for k in 170:
		var p := Vector2(_rng.randf_range(VIDRO.position.x + 0.4, VIDRO.end.x - 0.4), _rng.randf_range(VIDRO.position.y, VIDRO.end.y))
		var v := l._bloco(l, Vector3(p.x, 0.035, p.y), Vector3(_rng.randf_range(0.04, 0.14), 0.008, _rng.randf_range(0.03, 0.10)), caco, false, Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, 0))
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l._luz(l, Vector3(16, 2.6, -63), Color(0.90, 0.42, 0.28), 0.8, 6.0)
	l._luz(l, Vector3(16.2, 2.9, -80), Color(0.60, 0.72, 0.90), 1.1, 9.0, true)
	l._luz(l, Vector3(12, 2.6, -92), Color(0.50, 0.68, 0.92), 0.9, 6.5)

func _o_hotel() -> void:
	var janelas := [-109.0, -115.5, -122.0, -128.5]
	var vaos := [[-92, 3.0, 0.9, 2.5], [-100, 1.6, 0.04, 2.35], [-136, 1.5, 0.04, 2.35]]
	for z: float in janelas:
		vaos.append([z, 3.8, 0.9, 3.1])
		_vitrine(-8, z, 3.8)
	_salao(HOTEL, 5, Color(0.46, 0.46, 0.52), {"l": vaos}, "HOTEL", Vector2(-7.88, -103.5))
	_vitrine(-8, -92)
	var mad := Sala.velho("madeira")
	l._bloco(l, Vector3(-9.0, 0.42, -92), Vector3(0.7, 0.84, 1.6), mad)
	_relogio(Vector3(-9.0, 0.87, -92))
	l._bloco(l, Vector3(-18.4, 0.55, -96), Vector3(0.8, 1.1, 6.0), mad)      # a recepcao
	l._bloco(l, Vector3(-21.8, 1.7, -96), Vector3(0.10, 1.5, 5.0), mad, false)
	for y in 4:                                       # nenhuma chave falta
		for k in 9:
			l._bola(l, Vector3(-21.70, 2.2 - y * 0.32, -98.0 + k * 0.5), 0.035, Kit.material("latao"), 1.6)
	livro = l._ponto(l, Vector3(-18.4, 1.14, -96), "Ler o livro do hotel", 0.0, 2.2)
	l._bloco(livro, Vector3(0, 0, 0), Vector3(0.36, 0.05, 0.50), l._cor(Color(0.60, 0.55, 0.42)), false)
	livro.usado.connect(func() -> void: legenda.emit("“Saída às 14h, todos os quartos. A moça da central ligou de novo: não esperem pelo caminhão.”", 7.0))
	for k in 6:                                       # malas em fila, etiquetadas
		l._bloco(l, Vector3(-13.6 - k * 0.55, 0.32, -89.0), Vector3(0.34, 0.56, 0.7), l._cor([Color(0.26, 0.15, 0.08), Color(0.14, 0.18, 0.22), Color(0.30, 0.24, 0.14)][k % 3]))
		l._bloco(l, Vector3(-13.6 - k * 0.55, 0.45, -89.4), Vector3(0.10, 0.07, 0.01), l._cor(Color(0.70, 0.66, 0.54)), false)
	# o teto do corredor desabou: so se passa rente as janelas
	l._bloco(l, Vector3(-17.1, 1.7, -119), Vector3(9.6, 3.4, 25), Sala.velho("concreto"))
	for k in 7:
		l._modelo(l, "sala_entulho", Vector3(-11.9, 0.0, -107.5 - k * 3.8), Vector3(0, k * 1.3, 0), 0.7)
	l._luz(l, Vector3(-15, 2.7, -96), Color(0.92, 0.74, 0.46), 0.7, 7.5, true)
	l._luz(l, Vector3(-14, 2.6, -136), Color(0.50, 0.68, 0.92), 0.8, 7.0)

func _a_central() -> void:
	var g := l._grupo(Vector2(0, -168))
	var con := Sala.velho("concreto")
	l._bloco(g, Vector3(0, 21, 0), Vector3(28, 42, 16), con)
	for x in 7:
		l._bloco(g, Vector3(-12 + x * 4, 22, 8.2), Vector3(0.7, 38, 0.5), con, false)
	var acesa := l._cor(Color(1, 0.72, 0.36), 6.0)
	l._bloco(g, Vector3(6, 33, 8.1), Vector3(2.4, 2.0, 0.1), acesa, false)
	l._luz(g, Vector3(6, 32, 11), Color(1, 0.72, 0.36), 4.0, 30.0)
	l._roda(g, Vector3(0, 48, 0), 0.3, 13, Sala.velho("escuro"), 0.1)
	l._bola(g, Vector3(0, 54.6, 0), 0.4, l._cor(Color(1, 0.12, 0.05), 5.0))
	l._bloco(g, Vector3(0, 0.14, 9.2), Vector3(6, 0.28, 2.4), con)
	l._bloco(g, Vector3(0, 3.3, 9.0), Vector3(6.4, 0.22, 2.6), con, false)
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(s * 0.72, 1.55, 8.1), Vector3(1.36, 2.6, 0.10), Sala.velho("metal"), false)
		l._bloco(g, Vector3(s * 0.12, 1.45, 8.2), Vector3(0.05, 0.6, 0.06), Kit.material("latao"), false)
	l._bloco(g, Vector3(0, 4.3, 8.6), Vector3(11, 1.1, 0.12), l._cor(Color(0.09, 0.14, 0.17)), false)
	l._placa(g, tr("CENTRAL TELEFÔNICA"), Vector3(0, 4.3, 8.7), 0.010, Color(0.86, 0.82, 0.68))
	l._luz(g, Vector3(0, 2.8, 9.6), Color(1, 0.72, 0.40), 1.6, 9.0, true)
	entrada = l._ponto(g, Vector3(0, 1.4, 8.4), "Segure para abrir a central", 2.0, 2.8)
	entrada.usado.connect(_entrar)

func _na_rua() -> void:
	for q: Array in [[Vector2(3.4, 14), 0.1], [Vector2(-3.8, 4), 3.0], [Vector2(3.6, -28), 0.2], [Vector2(-3.4, -36), 1.1], [Vector2(31, -49), 1.5], [Vector2(-20, -55), 1.7], [Vector2(-3.2, -76), 0.1], [Vector2(3.5, -112), 3.1], [Vector2(-3.4, -126), 0.4], [Vector2(3.6, -144), 1.3], [Vector2(-4.4, -150), 0.2]]:
		l._carro(q[0], q[1])
		carros.append(q[0])
	for k in 9:
		_poste(Vector2(6.2 if k % 2 else -6.2, 30 - k * 21), k % 2 == 1)
	# o onibus, agora pelo lado de dentro do centro
	_onibus(Vector2(0.4, 45), PI / 2 - 0.08)
	_parede(Vector3(0, 4, 43.4), Vector3(18, 12, 0.4))
	for x: float in [-7.0, 6.9]:
		l._modelo(l._grupo(Vector2(x, 43.6)), "Caixote", Vector3.ZERO, Vector3(0, x, 0), 1.3)
	volta = l._ponto(l, Vector3(5.6, 1.0, 42.4), "Segure para voltar à entrada da cidade", 1.2, 2.0)
	volta.usado.connect(func() -> void:
		eventos["volta"] = true
		terminou.emit())

var carros: Array[Vector2] = []

## Agachado junto de um carro, ele quase nao aparece.
func _atras_de_carro(p: Vector3) -> bool:
	return carros.any(func(c: Vector2) -> bool: return c.distance_to(Vector2(p.x, p.z)) < 3.2)

# ---------- estado ----------

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	eventos.erase("saida")
	davi.controle = true
	_cabeca = 0
	_atras = 30.0
	_marcado = sala(_em(seguro))
	entrada.progresso = 0.0
	entrada.ativo = true
	for r in relogios:
		_calar(r)
	var longe := 0                                    # recomeca com ele na outra ponta
	for k in RONDA.size():
		if Vector2(RONDA[k][0], RONDA[k][1]).distance_to(seguro) > Vector2(RONDA[longe][0], RONDA[longe][1]).distance_to(seguro):
			longe = k
	dono.recolher()
	dono.comecar(RONDA, longe)
	dono.i = (longe + 1) % RONDA.size()
	dono.acordar(_em(Vector2(0, -60)))
	if s >= Missoes.total(missao):
		legenda.emit("A central está logo ali.", 3.0)

func alvo(id: String) -> Vector2:
	if id != missao or Missoes.feita(id):
		return Vector2.INF
	var onde := sala(davi.global_position)
	match Missoes.passo[id]:
		0: return PORTAS.farmacia
		1: return Vector2(-9, 20) if onde == 0 else PORTAS.farmacia
		2: return PORTAS.farmacia2 if onde == 0 else PORTAS.mercado
		3: return PORTAS.mercado2 if onde == 1 else PORTAS.mercado
		4: return PORTAS.cinema
		5: return PORTAS.cinema2 if onde == 2 else PORTAS.cinema
		6: return PORTAS.hotel if onde != 2 else PORTAS.cinema2
		7: return PORTAS.hotel2 if onde == 3 else PORTAS.hotel
		8: return CENTRAL if onde != 3 else PORTAS.hotel2
	return Vector2.INF

func em_perigo() -> bool:
	return dono.cacando()

## Quem acha outro caminho nao fica com a tarefa para tras.
func _ate_passo(n: int) -> void:
	for k in range(Missoes.passo[missao], n):
		Missoes.avancar(missao, k)

func _dar_corda(r: Dictionary) -> void:
	r.ponto.ativo = false
	r.ponto.progresso = 0.0
	r.t = 0.0
	r.eco = 0.0
	davi._tocar(Kit.som("clique"), -8, 1.3)
	if Missoes.passo[missao] == 1:
		_ate_passo(2)
		legenda.emit("Vai tocar em cinco segundos. A outra porta fica no fundo da farmácia.", 5.0)
	else:
		_dizer("corda2", "Cinco segundos. Saia de perto da vitrine.", 3.5)

func _calar(r: Dictionary) -> void:
	r.t = -1.0
	r.som.stop()
	r.ponto.ativo = true
	r.ponto.progresso = 0.0
	r.no.rotation = Vector3.ZERO

func _tocar_relogios(dt: float) -> void:
	for r in relogios:
		if r.t < 0:
			continue
		r.t += dt
		if r.t < 5.0:
			continue
		if not r.som.playing:
			r.som.play()
		r.no.rotation.x = sin(r.t * 70.0) * 0.05
		r.eco -= dt
		if r.eco <= 0:
			r.eco = 2.5
			Ruido.distrair(r.no.global_position, 70.0, "despertador")
		if r.t > 30.0:
			_calar(r)

func _entrar() -> void:
	if eventos.has("saida"):
		return
	eventos["saida"] = true
	entrada.ativo = false
	davi.controle = false
	dono.sossego = true
	davi._tocar(Kit.som("porta"), -2, 0.8)
	_ate_passo(8)
	Missoes.avancar(missao, 8)
	legenda.emit("Destrancada. Lá em cima, um telefone começa a tocar.", 5.0)
	var tel := Kit.fonte(self, "telefone_loop", -16)
	tel.play()
	await _esperar(5.0)
	eventos["fim"] = true
	terminou.emit()

# ---------- quadro a quadro ----------

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	var s: int = Missoes.passo[missao]
	var onde := sala(p)
	_tocar_relogios(dt)
	_pulso(dt, p)
	if davi.morto or eventos.has("saida"):
		return
	if onde >= 0:
		_ate_passo([1, 3, 5, 7][onde])
		if onde > _marcado:
			_marcado = onde
			abrigar([Vector2(-11, 26.5), Vector2(11, -5.2), Vector2(16, -62), Vector2(-11, -100)][onde])
			_ao_entrar(onde)
	elif s == 2 or s == 1 and p.z < 4:
		_ate_passo(2)
	elif s == 3 and p.z < -44.2:
		_ate_passo(4)
	elif s == 5 and p.x < 8 and p.z < -86:
		_ate_passo(6)
	elif s == 7 and p.z < -131:
		_ate_passo(8)
	if onde == 2 and _no_vidro(p):
		_caco -= dt * davi.mov.velocidade()
		if _caco < 0 and davi.mov.velocidade() > 0.4:
			_caco = 0.9
			davi._tocar(Kit.som("vidro"), -20 if davi.mov.agachado else -4, _rng.randf_range(0.85, 1.2))
			if not davi.mov.agachado:
				Ruido.emitir(p, 14.0)
				_dizer("vidro", "Vidro no chão. Agachado, quase não faz barulho.", 4.0)
	if onde == 3 and p.z < -107 and _cabeca == 0:      # uma tabua cai e o chama
		_cabeca = 1
		davi._tocar(Kit.som("estalo"), 0, 0.8)
		Ruido.distrair(Vector3(-8, 1, clampf(p.z - 9, -128, -110)), 60.0, "tabua")
		if not Nivel.paz():
			_dizer("tabua", "DAVI — Abaixa. Não levanta perto das janelas.", 4.5)
	elif _cabeca == 1 and onde == 3 and dono.distancia(p) < 8.0 and not dono.ocupado and not dono.cacando():
		_cabeca = 2
		dono.olhar_para(p, 6.0)
		dono.agir("Golpe", "rugido", 8)               # enfia o focinho na janela
		davi.cam.tremor = maxf(davi.cam.tremor, 1.0)
	_atras -= dt
	if _atras < 0:
		_atras = 45.0
		if dono.estado == Predador.ROTINA and dono.distancia(p) > 45:
			dono.perto_de = _nas_ruas(p, 2.0)

func _ao_entrar(onde: int) -> void:
	match onde:
		0: legenda.emit("DAVI — Pela rua, ele me vê de longe. Por dentro, não.", 4.5)
		1: legenda.emit("As prateleiras ainda estão cheias. Ninguém saqueou nada.", 4.0)
		2: legenda.emit("O cartaz anuncia uma sessão que não aconteceu.", 4.0)
		3: legenda.emit("Nenhuma chave falta no quadro. Todos fecharam a conta e saíram.", 4.5)

func _pulso(dt: float, p: Vector3) -> void:
	_bate -= dt
	var d := dono.distancia(p)
	if dono.ativo and d < 45 and _bate < 0 and not davi.morto:
		var k := 1.0 - d / 45.0
		_bate = lerpf(1.35, 0.6, k)
		_coracao.volume_db = lerpf(-22, -5, k)
		_coracao.play()
