class_name Lembrancas
extends Node3D
## Secundaria A Casa Que Ele Ronda. Joaquim, velho e doente, pede a caixa de lembrancas da filha, que ficou no casarao da familia.
## Um T. rex circula pela propriedade e escuta pelas janelas. Quando o jogador volta, a cabana esta vazia: so ha uma carta.
## Missoes.achados guarda as pistas ("lemb_0" a "lemb_3").

const MISSAO := "lembrancas"
const CABANA := Vector2(76, 21)
const CASA := Vector2(164, 73)
const GIRO := -PI / 2                            # as duas frentes dao para oeste
const LX := 7.5                                  # meia largura e meia profundidade do casarao
const LZ := 5.5
const ALTO := 4.3
const TERRENO := 25.0                            # ate onde ele vai
const PISTAS := 4
const CORREDOR := 1.2
## [meio da janela, para dentro, largura], no espaco da casa
const JANELAS := [[Vector3(-4.3, 0, LZ), Vector3(0, 0, -1), 2.6], [Vector3(4.3, 0, LZ), Vector3(0, 0, -1), 2.6], [Vector3(-4.3, 0, -LZ), Vector3(0, 0, 1), 2.6], [Vector3(LX, 0, -2.8), Vector3(-1, 0, 0), 2.6]]
const REGRA := "Ele escuta pelas janelas.\nLá dentro, ande devagar. Quando ele parar do lado de fora, agache-se."

var l: Lugares
var campo: Node3D
var joaquim: Vulto
var dono: Dono
var conversa: Ponto
var pistas: Array[Ponto] = []
var caixa: Ponto
var carta: Ponto
var cama: Ponto
var em_cena := false
var _g: Node3D                                   # o casarao
var _c: Node3D                                   # a cabana
var _vela: Node3D
var _na_mesa: Node3D
var _voz: AudioStreamPlayer3D
var _cena := 0
var _ronda := 0.0
var _volta := 0
var _surdo := 0.0                                # segundos ate ele poder vir a janela de novo
var _bate := 0.0
var _coracao: AudioStreamPlayer
var _balanco: Node3D
var _t := 0.0

static func limpo(q: Vector2) -> bool:
	var d := (q - CASA).abs()
	return d.x < LZ + 1.6 and d.y < LX + 1.6 or q.distance_to(CABANA) < 7.0 or absf(q.y - CASA.y) < 1.4 and q.x < CASA.x and q.x > CASA.x - TERRENO - 3.0

## Sem troncos nem pedras no caminho dele; o capim fica, e esconde.
static func corre(q: Vector2) -> bool:
	return q.distance_to(CASA) < TERRENO + 1.0

func passo() -> int:
	return Missoes.passo[MISSAO]

func _chao(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, campo.altura(q.x, q.y) + y, q.y)

func dentro(p: Vector3) -> bool:
	var q := _g.to_local(p)
	return absf(q.x) < LX and absf(q.z) < LZ

func _na_cabana(p: Vector3) -> bool:
	var q := _c.to_local(p)
	return absf(q.x) < 4.5 and absf(q.z) < 3.5

func achadas() -> int:
	return range(PISTAS).filter(func(i: int) -> bool: return Missoes.tem("lemb_%d" % i)).size()

func _janela(i: int) -> Array:
	var j: Array = JANELAS[i]
	var p := _g.to_global(j[0])
	return [Vector3(p.x, 0, p.z), _g.global_basis * (j[1] as Vector3), j[2]]

func _vao(p: Vector3) -> Array:
	if not dentro(p):
		return []
	var q := _g.to_local(p)
	for i in JANELAS.size():
		var d: Vector3 = q - JANELAS[i][0]
		var n: Vector3 = JANELAS[i][1]
		if d.dot(n) < Dono.FUNDO and absf(d.dot(n.cross(Vector3.UP))) < JANELAS[i][2] / 2 + 1.0:
			return _janela(i)
	return []

## Dentro, longe das janelas; fora, com a casa inteira no meio: ele nao enxerga pelas duas portas do corredor.
func abrigado(p: Vector3) -> bool:
	if dentro(p):
		return campo.davi.mov.agachado or _vao(p).is_empty()
	var a := _g.to_local(dono.global_position)
	var b := _g.to_local(p)
	return a.z * b.z < 0 and absf(a.z) > LZ and absf(b.z) > LZ and absf(lerpf(a.x, b.x, a.z / (a.z - b.z))) < LX

# ---------- montagem ----------

func montar(c: Node3D) -> void:
	campo = c
	l = c.lugares
	c.add_child(self)
	_a_cabana()
	_o_casarao()
	_o_quintal()
	joaquim = campo._novo("tome", _c.to_global(Vector3(-2.6, 0.04, -1.5)), 0.97)
	joaquim.remove_from_group("animais")
	var branco := l._cor(Color(0.62, 0.61, 0.57), 0, 0.95)
	var pano := l._cor(Color(0.26, 0.23, 0.20), 0, 0.95)
	for mi: MeshInstance3D in joaquim.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var n := mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			if n in ["tome_barba", "iara_cabelo"]:
				mi.set_surface_override_material(i, branco)
			elif n in ["tome_roupa", "iara_manto"]:
				mi.set_surface_override_material(i, pano)
	joaquim.set_physics_process(false)
	conversa = l._ponto(joaquim, Vector3(0, 1.0, 0), "Falar com o homem", 0.0, 2.8)
	conversa.usado.connect(_falar)
	dono = campo._novo("trex", _chao(CASA + Vector2(0, 18)), 1.0, Dono.new())
	dono.desviar = _desviar
	dono.rodear = _rodear
	dono.abrigado = abrigado
	dono.vao = _vao
	dono.coberto = campo.no_capim
	dono.preparar(campo.davi)
	dono.usar_regra(REGRA)
	dono.chega = 5.0
	dono.recolher()
	dono.comecar(_rota(), 0)
	campo.predadores.append(dono)
	_voz = Kit.fonte3d(self, 40, 5)
	_coracao = Kit.fonte(self, "coracao", -20)
	Ruido.ouvido.connect(_ouvir)
	repor()

## Uma cabana de um comodo: cama, mesa, uma vela e uma cadeira vazia na frente da dele.
func _a_cabana() -> void:
	_c = l._casa(CABANA, GIRO, 0)
	var mad := Sala.velho("madeira")
	l._bloco(_c, Vector3(0.53, 1.1, 4.08), Vector3(1.05, 2.1, 0.06), mad, false, Vector3(0, 1.72, 0))
	l._bloco(_c, Vector3(-1.2, 0.78, -1.0), Vector3(1.5, 0.07, 0.9), mad)
	for x: float in [-1.85, -0.55]:
		for z: float in [-1.35, -0.65]:
			l._bloco(_c, Vector3(x, 0.4, z), Vector3(0.08, 0.72, 0.08), mad, false)
	l._cadeira(_c, Vector3(-0.1, 0.04, -1.0), PI / 2, 0.0)
	l._bloco(_c, Vector3(-2.75, 0.22, -1.5), Vector3(0.50, 0.44, 0.44), mad, false)
	l._bloco(_c, Vector3(3.3, 0.34, -1.9), Vector3(1.3, 0.5, 2.4), mad)      # a cama, feita
	l._bloco(_c, Vector3(3.3, 0.64, -1.9), Vector3(1.2, 0.14, 2.3), l._cor(Color(0.42, 0.40, 0.34), 0, 1.0), false)
	l._bloco(_c, Vector3(3.3, 0.69, -1.5), Vector3(1.24, 0.12, 1.6), l._cor(Color(0.34, 0.13, 0.10), 0, 1.0), false)
	l._bloco(_c, Vector3(3.3, 0.76, -2.75), Vector3(0.7, 0.14, 0.4), l._cor(Color(0.58, 0.55, 0.47), 0, 1.0), false)
	l._modelo(_c, "Barril", Vector3(-3.8, 0.04, 2.6))
	l._bloco(_c, Vector3(-3.9, 0.55, -2.7), Vector3(0.8, 1.1, 0.8), Sala.velho("escuro"))      # o fogao de lenha
	l._bloco(_c, Vector3(-3.9, 0.5, -2.28), Vector3(0.36, 0.22, 0.04), l._cor(Color(1, 0.38, 0.10), 2.6), false)
	l._roda(_c, Vector3(-3.9, 2.0, -2.9), 0.09, 1.9, Sala.velho("escuro"))
	l._luz(_c, Vector3(-3.7, 0.7, -1.9), Color(1, 0.45, 0.16), 1.0, 4.5)
	_vela = Node3D.new()
	_vela.position = Vector3(-1.6, 0.82, -1.2)
	_c.add_child(_vela)
	l._roda(_vela, Vector3(0, 0.07, 0), 0.03, 0.14, l._cor(Color(0.66, 0.62, 0.50), 0, 0.6))
	l._bola(_vela, Vector3(0, 0.17, 0), 0.016, l._cor(Color(1, 0.72, 0.30), 7.0), 2.0)
	l._luz(_vela, Vector3(0, 0.4, 0), Color(1, 0.64, 0.30), 1.6, 7.0, true)
	carta = l._ponto(_c, Vector3(-1.05, 0.95, -0.85), "Ler a carta de Joaquim", 0.0, 2.6)
	l._bloco(carta, Vector3(0, -0.12, 0), Vector3(0.24, 0.012, 0.32), l._cor(Color(0.76, 0.72, 0.60), 0.16, 0.9), false, Vector3(0, 0.25, 0))
	carta.usado.connect(_leu)
	_na_mesa = Node3D.new()                           # a caixa aberta, para sempre na mesa
	_na_mesa.position = Vector3(-0.75, 0.82, -1.25)
	_c.add_child(_na_mesa)
	_caixinha(_na_mesa, true)
	cama = l._ponto(_c, Vector3(3.0, 1.0, -1.6), "Segure para descansar e salvar", 1.2, 2.6)
	cama.usado.connect(_descansar)

## A caixa de lembrancas, pintada por uma crianca.
func _caixinha(g: Node3D, aberta: bool) -> void:
	var tinta := l._cor(Color(0.20, 0.36, 0.44), 0.05, 0.7)
	l._bloco(g, Vector3(0, 0.07, 0), Vector3(0.36, 0.14, 0.24), tinta, false)
	l._bloco(g, Vector3(0, 0.16, 0) if not aberta else Vector3(0, 0.24, -0.15), Vector3(0.38, 0.03, 0.26), tinta, false, Vector3(1.25, 0, 0) if aberta else Vector3.ZERO)
	for k in 5:
		l._roda(g, Vector3(-0.13 + 0.065 * k, 0.07, 0.122), 0.020, 0.006, l._cor([Color(0.85, 0.70, 0.25), Color(0.75, 0.25, 0.20)][k % 2], 0.1)).rotation.x = PI / 2

func _o_casarao() -> void:
	_g = l._grupo(CASA, GIRO)
	l.paredes.append(Rect2(CASA - Vector2(LZ + 1, LX + 1), Vector2(LZ + 1, LX + 1) * 2))
	var reb := Sala.velho("reboco")
	var mad := Sala.velho("madeira")
	var con := Sala.velho("concreto")
	l._bloco(_g, Vector3(0, -0.22, 0), Vector3(LX * 2 + 0.3, 0.52, LZ * 2 + 0.3), mad)
	for s: float in [-1.0, 1.0]:                      # degraus baixos das duas portas
		l._bloco(_g, Vector3(0, -0.07, s * (LZ + 0.75)), Vector3(2.6, 0.2, 1.3), con)
	var frente := [[LX - 4.3, 2.6, 0.7, 3.8], [LX, 1.5, 0.04, 2.6], [LX + 4.3, 2.6, 0.7, 3.8]]
	l._muro(_g, Vector2(-LX, LZ), Vector2(LX, LZ), ALTO, reb, frente)
	l._muro(_g, Vector2(-LX, -LZ), Vector2(LX, -LZ), ALTO, reb, [[LX - 4.3, 2.6, 0.7, 3.8], [LX, 1.5, 0.04, 2.6]])
	l._muro(_g, Vector2(-LX, -LZ), Vector2(-LX, LZ), ALTO, reb)
	l._muro(_g, Vector2(LX, -LZ), Vector2(LX, LZ), ALTO, reb, [[LZ - 2.8, 2.6, 0.7, 3.8]])
	for s: float in [-1.0, 1.0]:
		l._muro(_g, Vector2(s * CORREDOR, -LZ), Vector2(s * CORREDOR, LZ), ALTO, reb, [[LZ - 2.8, 1.5, 0.04, 2.5], [LZ + 2.8, 1.5, 0.04, 2.5]])
		l._muro(_g, Vector2(CORREDOR if s > 0 else -LX, 0), Vector2(LX if s > 0 else -CORREDOR, 0), ALTO, reb)
	l._bloco(_g, Vector3(0, ALTO + 0.05, 0), Vector3(LX * 2, 0.1, LZ * 2), mad, false)
	var sobe := 2.5
	var pr := PrismMesh.new()
	pr.size = Vector3(LZ * 2 + 0.1, sobe, LX * 2)
	l._malha(_g, pr, Vector3(0, ALTO + 0.1 + sobe / 2, 0), reb, Vector3(0, PI / 2, 0))
	for s: float in [-1.0, 1.0]:
		l._bloco(_g, Vector3(0, ALTO + 0.18 + sobe / 2 - 0.12, s * (LZ / 2 + 0.25)), Vector3(LX * 2 + 1.0, 0.14, 6.9), Sala.velho("telha"), false, Vector3(s * atan2(sobe, LZ), 0, 0))
	for j: Array in JANELAS:                          # caixilho quebrado e cacos
		var n: Vector3 = j[1]
		var lado := n.cross(Vector3.UP)
		for q: Array in [[lado * 1.27, Vector3(0.12, 3.1, 0.12)], [-lado * 1.27, Vector3(0.12, 3.1, 0.12)]]:
			l._bloco(_g, j[0] + q[0] + Vector3(0, 2.25, 0), q[1], mad, false)
		for k in 7:
			l._bloco(_g, j[0] + n * (0.3 + 0.1 * (k % 4)) + lado * (-1.0 + 0.33 * k) + Vector3(0, 0.05, 0), Vector3(0.13, 0.008, 0.09), l._cor(Color(0.42, 0.52, 0.52), 0, 0.05), false, Vector3(0, k * 1.3, 0))
		l._luz(_g, j[0] + n * 0.9 + Vector3(0, 2.6, 0), Color(0.48, 0.68, 0.78), 1.1, 6.5)
	_sala()
	_cozinha()
	_dos_pais()
	_da_clara()
	# o corredor: retratos na parede e o sangue que vai para os fundos
	for k in 4:
		_quadro(_g, Vector3(-CORREDOR + 0.12 if k % 2 else CORREDOR - 0.12, 1.8, -4.4 + k * 0.45 + (4.4 if k > 1 else 0.0)), PI / 2 if k % 2 else -PI / 2, 0.05 * (k - 1), k)
	for k in 7:
		Restos.sangue(_g, Vector3(0.3 * sin(k * 2.1), 0.1, 2.6 - k * 1.15), 0.9 + 0.3 * (k % 3), k * 1.9, 0.9, 1.7)
	for x: float in [-5.5, -2.5, 2.5, 5.5]:           # os animais nao entram: os troncos fingidos seguram os outros
		for z: float in [-3.0, 3.0]:
			var q := _g.to_global(Vector3(x, 0, z))
			campo._obstaculo(q.x, q.z, 3.0)

func _quadro(g: Node3D, p: Vector3, giro: float, torto: float, qual: int) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation = Vector3(0, giro, torto)
	g.add_child(n)
	l._bloco(n, Vector3.ZERO, Vector3(0.46, 0.58, 0.03), Sala.velho("madeira"), false)
	l._bloco(n, Vector3(0, 0, 0.018), Vector3(0.38, 0.50, 0.006), l._cor(Color(0.50, 0.45, 0.35), 0.05, 0.9), false)
	var vulto := l._cor(Color(0.14, 0.11, 0.085), 0, 0.9)      # tres pessoas, desbotadas
	for q: Array in [[-0.10, 0.03, 0.30], [0.03, 0.0, 0.26], [0.13, -0.07, 0.17]].slice(0, 3 - qual % 2):
		l._bloco(n, Vector3(q[0], q[1] - 0.09, 0.024), Vector3(0.09, q[2], 0.004), vulto, false)
		l._roda(n, Vector3(q[0], q[1] + q[2] / 2 - 0.05, 0.024), 0.034, 0.004, vulto).rotation.x = PI / 2

func _pista(i: int, p: Vector3, t: String, fala: String) -> Ponto:
	var n := l._ponto(_g, p, t, 0.0, 2.8)
	n.usado.connect(func() -> void:
		if not Missoes.pegar("lemb_%d" % i):
			return
		campo.davi._tocar(Kit.som("pagina"), -8, 0.95)
		if not campo.mostrar({"tipo": "foto", "titulo": "Clara, 9 anos", "tex": "velha_familia", "verso": fala} if i == 0 else {"tipo": "texto", "titulo": ["", "Carta na mesa", "Caderno da mãe", "Bilhete no boneco"][i], "folhas": [fala]}):
			campo.legenda.emit(fala, 7.5)
		if achadas() >= PISTAS:
			Missoes.avancar(MISSAO, 2)
		acertar()
		if achadas() == 2 and dono.ativo and not Nivel.paz():      # ele chega perto uma vez, sem aviso de barulho
			_chamar_a_janela())
	pistas.append(n)
	return n

func _papel(n: Node3D, tam := Vector2(0.22, 0.30)) -> void:
	l._bloco(n, Vector3(0, -0.10, 0), Vector3(tam.x, 0.010, tam.y), l._cor(Color(0.74, 0.70, 0.58), 0.12, 0.9), false, Vector3(0, 0.35, 0))

func _sala() -> void:
	var mad := Sala.velho("madeira")
	var pano := l._cor(Color(0.24, 0.17, 0.13), 0, 1.0)
	l._bloco(_g, Vector3(-6.4, 0.38, 2.6), Vector3(0.9, 0.5, 2.3), pano)      # o sofa, rasgado
	l._bloco(_g, Vector3(-6.95, 0.85, 2.6), Vector3(0.25, 0.9, 2.3), pano, false)
	l._bloco(_g, Vector3(-3.6, 0.42, 0.45), Vector3(1.8, 0.8, 0.45), mad)      # o aparador das fotografias
	for k in 3:
		_quadro(_g, Vector3(-4.2 + k * 0.6, 1.12, 0.42), 0.15 * (k - 1), 0.0, k)
	for k in 4:
		_quadro(_g, Vector3(-6.2 + k * 0.75, 2.1 + 0.15 * (k % 2), 0.13), 0.0, 0.06 * (k % 3 - 1), k)
	var p := _pista(0, Vector3(-3.0, 0.98, 0.65), "Olhar a fotografia", "Joaquim, a mulher e uma menina. Atrás: “Clara, 9 anos. O papai prometeu voltar para o bolo.”")
	l._bloco(p, Vector3(0, -0.12, 0), Vector3(0.20, 0.008, 0.15), l._cor(Color(0.62, 0.56, 0.44), 0.12, 0.6), false, Vector3(0, 0.5, 0))
	l._bloco(_g, Vector3(-4.0, 0.06, 2.8), Vector3(2.6, 0.02, 2.0), l._cor(Color(0.20, 0.07, 0.06), 0, 1.0), false)
	Restos.sangue(_g, Vector3(-2.6, 0.1, 2.9), 1.8, 0.4)

func _cozinha() -> void:
	var mad := Sala.velho("madeira")
	l._bloco(_g, Vector3(4.6, 0.78, 2.4), Vector3(2.0, 0.07, 1.1), mad)
	for x: float in [3.75, 5.45]:
		for z: float in [1.95, 2.85]:
			l._bloco(_g, Vector3(x, 0.4, z), Vector3(0.08, 0.72, 0.08), mad, false)
	l._cadeira(_g, Vector3(3.3, 0.04, 2.4), -PI / 2, 0.0)
	l._cadeira(_g, Vector3(5.2, 0.04, 3.7), 0.4, 1.45)      # caiu
	l._bloco(_g, Vector3(6.9, 0.48, 1.6), Vector3(0.75, 0.92, 2.6), Sala.velho("azulejo"))
	l._bloco(_g, Vector3(6.9, 1.35, 0.6), Vector3(0.7, 0.9, 0.6), Sala.velho("metal"), false)
	l._roda(_g, Vector3(4.8, 0.86, 2.5), 0.22, 0.09, l._cor(Color(0.20, 0.13, 0.09), 0, 1.0))      # o bolo, inteiro
	for k in 9:
		var a := TAU * k / 9
		l._roda(_g, Vector3(4.8 + cos(a) * 0.15, 0.95, 2.5 + sin(a) * 0.15), 0.008, 0.10, l._cor(Color(0.64, 0.58, 0.46), 0.03))
	var p := _pista(1, Vector3(4.2, 0.95, 2.3), "Ler a carta na mesa", "“Joaquim: a sirene tocou e você não chegou. Vou esperar até o bolo esfriar.\nDepois tranco tudo. Clara está com medo do barulho lá fora.”")
	_papel(p)
	Restos.sangue(_g, Vector3(3.0, 0.1, 3.9), 1.5, 1.2)

func _dos_pais() -> void:
	var mad := Sala.velho("madeira")
	l._bloco(_g, Vector3(-6.2, 0.34, -1.6), Vector3(2.2, 0.5, 1.7), mad)
	l._bloco(_g, Vector3(-6.2, 0.66, -1.6), Vector3(2.1, 0.16, 1.6), l._cor(Color(0.40, 0.37, 0.31), 0, 1.0), false)
	l._modelo(_g, "Armario", Vector3(-2.0, 0.04, -0.5), Vector3(0, 0, 0))
	l._bloco(_g, Vector3(-6.7, 0.45, -3.2), Vector3(0.6, 0.8, 0.6), mad)
	var p := _pista(2, Vector3(-6.4, 1.0, -3.2), "Ler o caderno da mãe", "“Ele voltou, sim. Bateu panela na estrada até o bicho ir atrás dele.\nClara viu da janela. Ela disse: o papai cumpriu.”")
	_papel(p, Vector2(0.26, 0.20))
	Restos.sangue(_g, Vector3(-3.4, 0.1, -4.4), 2.0, 2.2)

func _da_clara() -> void:
	var mad := Sala.velho("madeira")
	l._bloco(_g, Vector3(2.3, 0.44, -4.75), Vector3(1.9, 0.10, 1.0), mad)      # a cama, alta, com vao embaixo
	for x: float in [1.45, 3.15]:
		l._bloco(_g, Vector3(x, 0.45, -4.75), Vector3(0.09, 0.9, 1.0), mad, false)
	l._bloco(_g, Vector3(2.3, 0.56, -4.75), Vector3(1.7, 0.14, 0.94), l._cor(Color(0.36, 0.20, 0.24), 0, 1.0), false)
	for k in 6:                                       # os desenhos dela
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.52, 0.40)
		q.mesh = qm
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://texturas/desenho_%s.png" % ["casa", "tres", "luz", "lago", "agua", "parado"][k])
		m.albedo_color = Color(0.80, 0.76, 0.68)
		m.roughness = 0.95
		q.material_override = m
		q.position = Vector3(1.9 + 0.75 * (k % 3), 1.6 + 0.55 * (k / 3), -LZ + 0.12)
		q.rotation.z = 0.07 * (k % 3 - 1)
		_g.add_child(q)
	var b := Node3D.new()                             # um boneco de pano no chao, e blocos
	b.position = Vector3(4.6, 0.12, -1.0)
	b.rotation = Vector3(0, 0.6, 0)
	_g.add_child(b)
	_boneco(b)
	for k in 9:
		l._bloco(_g, Vector3(5.6 + 0.24 * (k % 3), 0.12 + (0.17 if k > 6 else 0.0), -0.7 - 0.23 * (k / 3 % 2)), Vector3.ONE * 0.16, l._cor([Color(0.46, 0.14, 0.10), Color(0.16, 0.30, 0.40), Color(0.52, 0.42, 0.14)][k % 3], 0, 0.8), false, Vector3(0, k * 0.7, 0))
	var p := _pista(3, Vector3(5.0, 0.55, -1.2), "Olhar os brinquedos", "Um bilhete no bolso do boneco: “Mamãe disse para correr sem parar.\nDeixei a caixa embaixo da cama, para o papai achar.”")
	l._bloco(p, Vector3(-0.25, -0.36, 0.1), Vector3(0.10, 0.008, 0.07), l._cor(Color(0.80, 0.76, 0.62), 0.2), false)
	caixa = l._ponto(_g, Vector3(2.5, 0.55, -4.1), "Segure para puxar a caixa", 2.4, 2.6)
	var cx := Node3D.new()
	cx.position = Vector3(0, -0.50, -0.15)
	cx.rotation.y = 0.3
	caixa.add_child(cx)
	_caixinha(cx, false)
	l._luz(cx, Vector3(0, 0.4, 0.4), Color(0.7, 0.85, 1.0), 0.6, 2.2)
	caixa.usado.connect(_pegou)

func _boneco(b: Node3D) -> void:
	var pano := l._cor(Color(0.50, 0.42, 0.32), 0, 1.0)
	var roupa := l._cor(Color(0.42, 0.11, 0.09), 0, 1.0)
	l._bola(b, Vector3(0, 0.02, 0), 0.10, roupa, 0.8)
	l._bola(b, Vector3(0, 0.03, -0.17), 0.075, pano)
	for s: float in [-1.0, 1.0]:
		l._bloco(b, Vector3(0.14 * s, -0.04, -0.04), Vector3(0.16, 0.05, 0.05), pano, false, Vector3(0, 0.5 * s, 0))
		l._bloco(b, Vector3(0.05 * s, -0.04, 0.17), Vector3(0.05, 0.05, 0.18), pano, false)
		l._bola(b, Vector3(0.028 * s, 0.09, -0.19), 0.012, l._cor(Color(0.02, 0.02, 0.02), 0, 0.2))

## A cerca baixa, o balanco e o rastro que sai pelos fundos e se perde na mata. So um sapato ficou.
func _o_quintal() -> void:
	var mad := Sala.velho("madeira")
	var arr := []
	for k in 56:
		var a := TAU * k / 56
		if absf(wrapf(a - PI, -PI, PI)) < 0.22 or k % 7 == 3 or k % 11 == 5:      # o portao, e os trechos derrubados
			continue
		var q := CASA + Vector2.from_angle(a) * (TERRENO + 1.5)
		arr.append(q)
		l._bloco(l, _chao(q, 0.5), Vector3(0.10, 1.2, 0.10), mad, false, Vector3(0.12 * sin(k * 3.0), -a, 0.10 * cos(k * 5.0)))
		if k % 3:
			l._bloco(l, _chao(q, 0.72), Vector3(0.05, 0.10, 2.9), mad, false, Vector3(0.05 * sin(k * 2.0), -a, 0))
	for s: float in [-2.2, 2.2]:
		l._bloco(l, _chao(CASA + Vector2(-TERRENO - 1.5, s), 1.2), Vector3(0.2, 2.6, 0.2), mad)
	var g := l._grupo(CASA + Vector2(-13.5, 8.0), 0.5)
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.7, 0.7]:
			l._bloco(g, Vector3(x, 1.25, z), Vector3(0.09, 2.75, 0.09), mad, false, Vector3(-0.45 * signf(z), 0, 0))
	l._bloco(g, Vector3(0, 2.4, 0), Vector3(3.3, 0.10, 0.10), mad, false)
	_balanco = Node3D.new()
	_balanco.position = Vector3(0, 2.4, 0)
	g.add_child(_balanco)
	for x: float in [-0.25, 0.25]:
		l._bloco(_balanco, Vector3(x, -0.95, 0), Vector3(0.018, 1.9, 0.018), Kit.material("metal"), false)
	l._bloco(_balanco, Vector3(0, -1.9, 0), Vector3(0.62, 0.04, 0.24), mad, false)
	Restos.sangue(g, Vector3(0.2, 0, 0.5), 1.3, 0.8)
	var fundos := CASA + Vector2(LZ + 1.5, 0)
	Restos.rastro(self, [fundos, fundos + Vector2(6, 2.5), fundos + Vector2(12, 1.0), fundos + Vector2(17, 4.0)], campo.altura, 1.1, 1.2)
	var sap := l._grupo(fundos + Vector2(12.6, 1.7), 0.8)      # um sapato vermelho, pequeno
	var verm := l._cor(Color(0.52, 0.05, 0.04), 0.06, 0.4)
	l._bola(sap, Vector3(0, 0.05, 0), 0.06, verm, 0.8).scale = Vector3(0.8, 0.9, 1.9)
	l._bola(sap, Vector3(0, 0.07, 0.05), 0.045, l._cor(Color(0.02, 0.015, 0.01)), 0.8)

# ---------- por onde ele anda ----------

func _rota() -> Array:
	return [[-13, 13], [13, 13], [15, -4], [13, -15], [-13, -14], [-16, 0]].map(func(q: Array) -> Array: return [CASA.x + q[0], CASA.y + q[1]])

func _fora_da_casa(p: Vector3, folga: float) -> Vector3:
	var d := Vector2(p.x, p.z) - CASA
	var m := Vector2(LZ + folga, LX + folga)
	if absf(d.x) >= m.x or absf(d.y) >= m.y:
		return p
	if m.x - absf(d.x) < m.y - absf(d.y):
		d.x = m.x * (1.0 if d.x >= 0 else -1.0)
	else:
		d.y = m.y * (1.0 if d.y >= 0 else -1.0)
	return Vector3(CASA.x + d.x, p.y, CASA.y + d.y)

func _desviar(p: Vector3, _raio: float) -> Vector3:
	p = _fora_da_casa(p, 1.7)
	var d := (Vector2(p.x, p.z) - CASA).limit_length(TERRENO)
	return Vector3(CASA.x + d.x, p.y, CASA.y + d.y)

func _corta(a: Vector2, b: Vector2) -> bool:
	var m := Vector2(LZ + 2.0, LX + 2.0)
	var r := Rect2(CASA - m, m * 2)
	if r.has_point(a) or r.has_point(b):
		return true
	var q: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	return range(4).any(func(i: int) -> bool: return Geometry2D.segment_intersects_segment(a, b, q[i], q[(i + 1) % 4]) != null)

## A volta mais curta pelos cantos do casarao.
func _rodear(de: Vector3, ate: Vector3) -> Vector3:
	var a := Vector2(de.x, de.z)
	var b := Vector2(ate.x, ate.z)
	var fora := _fora_da_casa(ate, 2.1)                # a janela fica colada na parede
	b = Vector2(fora.x, fora.z)
	if not _corta(a, b):
		return ate
	var m := Vector2(LZ + 4.2, LX + 4.2)
	var q: Array[Vector2] = [CASA + Vector2(-m.x, -m.y), CASA + Vector2(m.x, -m.y), CASA + m, CASA + Vector2(-m.x, m.y)]
	var melhor := ate
	var menor := INF
	for i in 4:
		if _corta(a, q[i]) and a.distance_to(q[i]) > 0.5:
			continue
		for s: int in [1, 3]:                          # para um lado e para o outro
			var custo := a.distance_to(q[i])
			var k := i
			while _corta(q[k], b) and custo < 200.0:
				var n := (k + s) % 4
				custo += q[k].distance_to(q[n])
				k = n
			custo += q[k].distance_to(b)
			if a.distance_to(q[i]) < 1.2:              # ja esta neste canto: vale o seguinte
				custo += 6.0
			if custo < menor:
				menor = custo
				melhor = Vector3(q[i].x, 0, q[i].y)
	if a.distance_to(Vector2(melhor.x, melhor.z)) < 1.2:
		return ate
	return melhor

# ---------- estado ----------

func repor() -> void:
	_cena += 1
	em_cena = false
	_surdo = 0.0
	if dono.ativo:
		dono.recolher()
	dono.comecar(_rota(), 0)
	_voz.stop()
	joaquim.anim.play("Sentada")
	joaquim.colocar(_c.to_global(Vector3(-2.75, 0, -1.38)), _c.to_global(Vector3(-0.2, 0, -1.0)))
	joaquim.global_position.y = _c.to_global(Vector3(0, 0.04, 0)).y
	acertar()

func acertar() -> void:
	var p := passo()
	joaquim.visible = p < 5
	joaquim.process_mode = Node.PROCESS_MODE_INHERIT if p < 5 else Node.PROCESS_MODE_DISABLED
	conversa.ativo = p < 5 and not em_cena
	for i in PISTAS:
		pistas[i].ativo = p in [1, 2] and not Missoes.tem("lemb_%d" % i)
	caixa.ativo = p == 3
	caixa.visible = p <= 3
	carta.ativo = p >= 5
	carta.visible = p >= 5
	_na_mesa.visible = p >= 6
	cama.ativo = p >= 6
	Missoes.onde_lembra = alvo()

static func pronta() -> bool:
	return Missoes.feita(MISSAO)

func atacando() -> bool:
	return dono.cacando()

func levando() -> Array:
	var t := []
	if passo() == 2:
		t.append(tr("Pistas") + "  " + str(achadas()) + "/" + str(PISTAS))
	if passo() in [4, 5]:
		t.append(tr("Caixa de lembranças"))
	return t

func alvo() -> Vector2:
	match passo():
		0, 5: return CABANA + Vector2(-1.0, 1.0)
		1: return CASA + Vector2(-LZ - 2.0, 0)
		2:
			for i in PISTAS:
				if not Missoes.tem("lemb_%d" % i):
					var q := pistas[i].global_position
					return Vector2(q.x, q.z)
		3:
			var q := caixa.global_position
			return Vector2(q.x, q.z)
		4: return CASA + Vector2(-TERRENO - 8.0, 0)
	return Vector2.INF

func _falar() -> void:
	if em_cena:
		return
	if passo() < 0:
		Missoes.achar(MISSAO)
	if passo() == 0:
		if await _conversa([
				["joa_luz", "JOAQUIM — Entra. A luz é para quem estiver perdido.", 4.0],
				["", "DAVI — O senhor mora sozinho aqui?", 2.8],
				["joa_filha", "JOAQUIM — Eu tinha uma filha. Clara. Ela guardava tudo numa caixa azul.", 5.4],
				["joa_casa", "JOAQUIM — Ficou na nossa casa, a leste daqui. Minhas pernas não chegam mais lá.", 5.6],
				["joa_bicho", "JOAQUIM — O bicho nunca saiu de lá. Ele escuta pelas janelas.", 4.6],
				["joa_promete", "JOAQUIM — Você traz? É a última coisa que eu peço.", 4.2],
				["", "DAVI — Eu trago.", 2.4]]) and Missoes.avancar(MISSAO, 0):
			acertar()
			campo.abrigar(CABANA + Vector2(-0.6, 1.2))
			_visita()
	elif passo() < 5:
		_conversa([["joa_espero", "JOAQUIM — Eu espero. Esperar eu sei.", 3.6]])

## Enquanto ele ainda esta la dentro, alguma coisa vem conferir a cabana.
func _visita() -> void:
	if campo.eventos.has("abrigo") or Nivel.paz():
		return
	var esta := _cena
	await campo._esperar(1.0)
	if esta != _cena or not is_inside_tree() or not _na_cabana(campo.davi.global_position) or campo.em_perigo():
		return
	conversa.ativo = false
	var quieto := await Momentos.do_lado_de_fora(campo, _c, _vela, _na_cabana)
	if not is_inside_tree():
		return
	acertar()
	if _na_cabana(campo.davi.global_position) and not campo.davi.morto:
		campo.legenda.emit("JOAQUIM — Toda noite ele confere se tem alguém em casa." if quieto else "JOAQUIM — Da próxima vez, abaixe-se e espere.", 5.0)

func _conversa(falas: Array) -> bool:
	_cena += 1
	var esta := _cena
	em_cena = true
	conversa.ativo = false
	for f: Array in falas:
		if f[0] != "":
			_voz.global_position = joaquim.global_position + Vector3.UP
			_voz.stream = Kit.som(f[0])
			_voz.play()
		campo.legenda.emit(f[1], f[2] - 0.2)
		await campo._esperar(f[2])
		if esta != _cena or not is_inside_tree() or campo.davi.morto:
			return false
	em_cena = false
	acertar()
	return true

func _pegou() -> void:
	caixa.progresso = 0.0
	if not Missoes.avancar(MISSAO, 3):
		return
	campo.davi._tocar(Kit.som("item"), -5, 0.8)
	acertar()
	campo.legenda.emit("Dentro: um dente de leite, uma vela de bolo e um desenho dos três.", 5.0)
	if Nivel.paz() or not dono.ativo:
		return
	var esta := _cena
	await campo._esperar(2.2)
	if esta != _cena or not is_inside_tree() or not dentro(campo.davi.global_position):
		return
	campo.legenda.emit("Ele está vindo para a janela do quarto. Agache-se e saia pelo corredor.", 5.0)
	_surdo = 14.0
	dono.espiar(_janela(3), 16.0)

func _leu() -> void:
	campo.davi._tocar(Kit.som("pagina"), -5, 0.9)
	if not campo.ler("Carta de Joaquim", ["“Você foi. Então ainda existe gente que cumpre o que diz.\nEu só precisava saber se ela me viu voltar. Agora eu sei.\nA cabana é sua. Deixe a luz acesa. — Joaquim”"]):
		campo.legenda.emit("“Você foi. Então ainda existe gente que cumpre o que diz.\nEu só precisava saber se ela me viu voltar. Agora eu sei.\nA cabana é sua. Deixe a luz acesa. — Joaquim”", 10.0)
	if Missoes.avancar(MISSAO, 5):
		acertar()
		campo.abrigar(CABANA + Vector2(-0.6, 1.2))
		_despedida()

func _despedida() -> void:
	var esta := _cena
	await campo._esperar(10.5)
	if esta != _cena or not is_inside_tree():
		return
	campo.legenda.emit("A cabana agora é um abrigo: a cama cura e salva, e o mapa traz você até aqui.", 6.0)

func _descansar() -> void:
	cama.progresso = 0.0
	if campo.em_perigo():
		campo.legenda.emit("Agora não. Tem um predador por perto.", 3.0)
		return
	campo.davi.ferimentos = 0
	campo.abrigar(CABANA + Vector2(-0.6, 1.2), true)
	campo.salvar.emit()

# ---------- quadro a quadro ----------

## Barulho la dentro chama a cabeca dele a janela mais perto.
func _ouvir(pos: Vector3, alcance: float) -> void:
	if alcance < 9.0 or _surdo > 0 or not dono.ativo or Nivel.paz() or not dentro(pos) or dono.na_janela() or dono.cacando():
		return
	_chamar_a_janela()

func _chamar_a_janela() -> void:
	var p: Vector3 = campo.davi.global_position
	var melhor := 0
	for i in JANELAS.size():
		if _janela(i)[0].distance_to(p) < _janela(melhor)[0].distance_to(p):
			melhor = i
	_surdo = 16.0
	dono.espiar(_janela(melhor), 18.0)
	campo.legenda.emit("Os passos pararam do lado de fora. Agache-se.", 4.0)

func vigiar(dt: float, p: Vector3) -> void:
	_t += dt
	_surdo -= dt
	var q := Vector2(p.x, p.z)
	var s := passo()
	if s < 0 and q.distance_to(CABANA) < 24 and not campo.em_perigo():
		Missoes.achar(MISSAO)
		campo.legenda.emit("Uma cabana com a luz acesa. Tem alguém em casa.", 4.0)
		acertar()
	var d := q.distance_to(CASA)
	if d > 90 and not dono.ativo:
		return
	if _balanco:
		_balanco.rotation.x = 0.16 * sin(_t * 1.5)
	if s == 1 and dentro(p):
		Missoes.avancar(MISSAO, 1)
		acertar()
		campo.abrigar(CASA + Vector2(-1.0, 0))
		campo.legenda.emit("Quatro cômodos. Ande devagar: qualquer correria chama ele à janela.", 5.0)
	elif s == 4 and d > TERRENO + 4.0 and not dono.cacando():
		Missoes.avancar(MISSAO, 4)
		acertar()
		campo.abrigar(CASA + Vector2(-TERRENO - 7.0, 0))
		campo.legenda.emit("Ele não passa da cerca. Leve a caixa a Joaquim.", 4.5)
	elif s == 5 and _na_cabana(p) and not campo.eventos.has("vazia"):
		campo.eventos["vazia"] = true
		campo.legenda.emit("DAVI — Joaquim?", 3.0)
	if Missoes.onde_lembra != alvo():
		Missoes.onde_lembra = alvo()
	# ele so existe enquanto a caixa esta em jogo
	var quer: bool = s in [1, 2, 3, 4] and d < 62 and not campo.davi.morto
	if quer and not dono.ativo and campo._tregua < 0:
		var longe := 0
		var r := _rota()
		for i in r.size():
			if q.distance_to(Vector2(r[i][0], r[i][1])) > q.distance_to(Vector2(r[longe][0], r[longe][1])):
				longe = i
		dono.comecar(r, longe)
		dono.i = (longe + 1) % r.size()
		dono.acordar(_chao(CASA))
		if s == 1:
			campo._dizer("casarao", "Um T. rex dá voltas na casa. Espere ele virar a esquina e entre.")
	elif not quer and dono.ativo and not dono.cacando():
		dono.dormir()
	if not dono.ativo:
		return
	dono.sossego = campo._tregua > 0
	if dono.cacando() and d > TERRENO + 3.0:
		dono._largar(p)
	_bate -= dt
	var dd := dono.distancia(p)
	if dd < 26 and _bate < 0 and not campo.davi.morto:
		_bate = lerpf(0.6, 1.3, dd / 26.0)
		_coracao.volume_db = lerpf(-6, -22, dd / 26.0)
		_coracao.play()
