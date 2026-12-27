class_name Mapa
extends Control
## O mapa de papel: onde voce esta, para onde ir, as tarefas e quanto do jogo ja foi feito.
## M abre e fecha; W e S escolhem a tarefa que a bussola segue.

signal ir(c: int, p: Vector2)

const TINTA := Color(0.17, 0.13, 0.10)
const SANGUE := Color(0.60, 0.10, 0.06)
const QUADRO := Rect2(-592, -262, 800, 330)
const K := 800.0 / (Mundo.LARGO * 2)

## Como sair de cada lugar a pe.
const VOLTA := {5: "Para a floresta: a estaca de pano, na entrada sul da aldeia.", 7: "Para a aldeia: a placa no começo da estrada.", 8: "Para a aldeia: a placa na entrada da cidade. De lá se volta à floresta."}
const AZUL := Color(0.08, 0.30, 0.46)
const AREA := Rect2(-592, -262, 452, 330)         # o mapa do lugar; a direita dele, a viagem

var cena: Node3D                 # onde ele esta, para a folha do lugar
var numero := 0
var folha := 0                   # a cena da folha aberta
var pode := true                 # se da para viajar agora
var recado := ""                # por que nao da
var escolhido := []              # [nome, ponto] do primeiro clique
var _alvos := []                 # [onde no papel, [nome, ponto]]
var _abas := []                  # [retangulo, cena]
var _sobre := -1
var _botoes := []                # [retangulo, tarefa, "seguir" ou "ocultar"]
var _botao := -1
var quem := Vector2.INF          # onde o jogador esta; INF esconde a seta
var rumo := 0.0
var _arvores: Array[Vector3] = []
var _capim: Array[Vector2] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 1500:
		var p := Vector2(rng.randf_range(-246, 246), rng.randf_range(-92, 100))
		var campo := p.y < 45 and p.y > -9 and absf(p.x) < 60 or Mundo.CHARNECA.has_point(p)
		if absf(p.x - Mundo.trilha(p.y)) < 6 or Mundo.da_estrada(p.x, p.y) < 5 or Vector2((p.x - 6) / 24, (p.y + 27) / 13).length() < 1:
			continue
		if Mundo.PLANOS.any(func(pl: Array) -> bool: return p.distance_to(pl[0]) < pl[1] * 0.85 + 5) or p.distance_to(Mundo.POSTO) < 16 or p.distance_to(Mundo.torre()) < 10:
			continue
		if campo:
			if i % 4 == 0:
				_capim.append(p)
		elif i % 3 > 0:
			_arvores.append(Vector3(p.x, p.y, rng.randf_range(0.8, 1.3)))
	_arvores.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)

func aqui(c: Node3D, n: int, nao := "") -> void:
	cena = c
	numero = 0 if n in [2, 3, 4, 6, 20, 24] else n
	folha = numero
	recado = nao
	pode = nao == ""
	escolhido = []
	_sobre = -1

## As folhas que ele pode virar: os lugares onde esteve, e este.
func folhas() -> Array:
	var l := Viagem.paginas()
	for c: int in [0, numero]:
		if not c in l:
			l.append(c)
	l.sort_custom(func(a: int, b: int) -> bool: return Viagem.ORDEM.find(a) < Viagem.ORDEM.find(b))
	return l

func virar(n := 1) -> void:
	var l := folhas()
	abrir_folha(l[posmod(l.find(folha) + n, l.size())])

func abrir_folha(c: int) -> void:
	folha = c
	escolhido = []
	_sobre = -1
	queue_redraw()

func confirmar() -> void:
	if escolhido.size() and pode:
		ir.emit(folha, escolhido[1])

## O rato, nas medidas do papel.
func _no_papel(p: Vector2) -> Vector2:
	return ((p - size / 2) / minf(size.x / 1280.0, size.y / 720.0)).rotated(0.004)

func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouse:
		return
	var p := _no_papel(e.position)
	var clicou: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	var k := -1
	for i in _alvos.size():
		if _alvos[i][0].distance_to(p) < 13 and (k < 0 or _alvos[i][0].distance_to(p) < _alvos[k][0].distance_to(p)):
			k = i
	var b := -1
	for i in _botoes.size():
		if _botoes[i][0].has_point(p):
			b = i
			break
	if k != _sobre or b != _botao:
		_botao = b
		_sobre = k
		queue_redraw()
	if not clicou:
		return
	if b >= 0:
		var id: String = _botoes[b][1]
		if _botoes[b][2] == "seguir":
			Missoes.seguir(id)
		else:
			Missoes.esconder(id)
		queue_redraw()
		return
	for a: Array in _abas:
		if a[0].has_point(p):
			abrir_folha(a[1])
			return
	if k >= 0:
		var x: Array = _alvos[k][1]
		if escolhido == x:
			confirmar()
		else:
			escolhido = x
			queue_redraw()

## Os pontos aonde da para ir: um clique escolhe, outro vai.
func _pontos(em: Callable) -> void:
	_alvos.clear()
	if not folha in Viagem.PAGINAS or not Viagem.chegou(0):
		return
	for x: Array in Viagem.pontos(folha):
		var q: Vector2 = em.call(x[1])
		while _alvos.any(func(a: Array) -> bool: return a[0].distance_to(q) < 15):        # dois no mesmo canto nao se cobrem
			q.x += 16
		_alvos.append([q, x])
	for p: Vector2 in Paradas.apagadas(folha):          # lampioes que ele ainda nao acendeu
		var q: Vector2 = em.call(p)
		draw_circle(q, 5.0, Color(0.93, 0.90, 0.80, 0.8))
		draw_arc(q, 5.0, 0, TAU, 20, Color(AZUL, 0.75), 1.6, true)
	for i in _alvos.size():
		var q: Vector2 = _alvos[i][0]
		var forte: bool = escolhido == _alvos[i][1] or i == _sobre
		var cor := AZUL if pode else Color(TINTA, 0.55)
		draw_circle(q, 10.0 if forte else 7.5, Color(0.93, 0.90, 0.80))
		draw_circle(q, 8.0 if forte else 5.5, cor)
		draw_circle(q, 2.2, Color(0.93, 0.90, 0.80))
	for i in _alvos.size():
		if escolhido == _alvos[i][1] or i == _sobre:
			_escrito(_alvos[i][0] + Vector2(0, -15), tr(_alvos[i][1][0]), 16, AZUL)

func abrir(p: Vector2, yaw: float) -> void:
	quem = p
	rumo = yaw
	visible = true
	queue_redraw()

## Tarefas na ordem da lista: as em curso primeiro, depois as feitas.
func lista() -> Array:
	return Missoes.ativas() + Missoes.LISTA.keys().filter(func(id: String) -> bool: return Missoes.feita(id))

func escolher(n: int) -> void:
	var l := Missoes.ativas()
	if l.size():
		Missoes.seguir(l[posmod(l.find(Missoes.seguida) + n, l.size())])
	queue_redraw()

func esconder() -> void:
	if Missoes.achada(Missoes.seguida) and not Missoes.feita(Missoes.seguida):
		Missoes.esconder(Missoes.seguida)
	queue_redraw()

func so_esta() -> void:
	if Missoes.achada(Missoes.seguida) and not Missoes.feita(Missoes.seguida):
		Missoes.so_esta(Missoes.seguida)
	queue_redraw()

func _em(p: Vector2) -> Vector2:
	return QUADRO.position + (p + Vector2(Mundo.LARGO, Mundo.LIM)) * K

func _linha(pontos: Array, cor: Color, largo: float) -> void:
	draw_polyline(PackedVector2Array(pontos.map(func(v: Vector2) -> Vector2: return _em(v))), cor, largo, true)

func _escrito(p: Vector2, t: String, tam: int, cor: Color, meio := true) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var x := clampf(p.x - (w / 2 if meio else 0.0), QUADRO.position.x + 6, QUADRO.end.x - w - 6) if meio else p.x
	if meio:
		draw_string_outline(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0.80, 0.74, 0.60, 0.9))
	draw_string(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.74))
	draw_set_transform(size / 2, -0.004, Vector2.ONE * minf(size.x / 1280.0, size.y / 720.0))
	draw_rect(Rect2(-616, -340, 1232, 680), Color(0.10, 0.07, 0.05))
	var papel := Rect2(-608, -332, 1216, 664)
	draw_rect(papel, Color(0.80, 0.74, 0.60))
	for k in 16:
		draw_rect(papel.grow(-k * 3.0), Color(0.45, 0.33, 0.18, 0.013), false, 6)
	var fora := folha != 0
	_abas.clear()
	if fora:
		_lugar()
		_viagem()
	else:
		_terreno()
	for x: float in [-304.0, 0.0, 304.0]:            # dobras do papel
		for k in 5:
			draw_rect(Rect2(x - k * 1.6, -332, k * 3.2 + 1, 664), Color(0.25, 0.16, 0.07, 0.022))
	draw_rect(Rect2(-608, -2, 1216, 3), Color(0.25, 0.16, 0.07, 0.06))
	if not fora:
		_marcas()
		_pontos(_em)
	_textos()
	draw_set_transform(Vector2.ZERO)

func _terreno() -> void:
	draw_rect(QUADRO, Color(0.74, 0.69, 0.53))
	var mato := Color(0.60, 0.60, 0.40, 0.55)
	draw_colored_polygon(_mancha(Rect2(-60, -10, 120, 56)), mato)
	draw_colored_polygon(_mancha(Mundo.CHARNECA), mato)
	var agua := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40
		var r := 1.0 + 0.07 * sin(a * 3) + 0.05 * sin(a * 5 + 1)
		agua.append(_em(Vector2(4 + cos(a) * 21 * r, -27 + sin(a) * 10 * r)))
	draw_colored_polygon(agua, Color(0.42, 0.52, 0.52))
	agua.append(agua[0])
	draw_polyline(agua, Color(TINTA, 0.7), 1.2, true)
	for i in 3:
		draw_line(_em(Vector2(-6 + i * 7, -30 + i * 3)), _em(Vector2(2 + i * 7, -30 + i * 3)), Color(TINTA, 0.35), 1, true)
	for via: Array in [Mundo.OESTE, Mundo.LESTE]:
		_linha(via, Color(0.45, 0.33, 0.20, 0.8), 2.2)
	var t := []
	for z in range(-84, 97, 4):
		t.append(Mundo.na_trilha(z))
	_linha(t, Color(0.36, 0.22, 0.12), 3.4)
	for p in _capim:
		var q := _em(p)
		draw_line(q, q + Vector2(-1.5, -4), Color(TINTA, 0.38), 1, true)
		draw_line(q, q + Vector2(1.5, -4), Color(TINTA, 0.38), 1, true)
	for p in _arvores:
		var q := _em(Vector2(p.x, p.y))
		draw_colored_polygon(PackedVector2Array([q + Vector2(-3.2, 0) * p.z, q + Vector2(3.2, 0) * p.z, q + Vector2(0, -8.5) * p.z]), Color(0.36, 0.40, 0.27, 0.75))
		draw_line(q + Vector2(3.2, 0) * p.z, q + Vector2(0, -8.5) * p.z, Color(TINTA, 0.5), 1, true)
	for i in 84:                                     # o barranco que da no vale
		var x := -248.0 + i * 6.0
		var q := _em(Vector2(x, -93 + 1.6 * sin(x * 0.11)))
		draw_line(q, q + Vector2(0, -7 - 3 * absf(sin(x))), Color(TINTA, 0.55), 1.2, true)
	draw_rect(QUADRO, Color(TINTA, 0.8), false, 2)

func _mancha(r: Rect2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 36:
		var a := TAU * i / 36
		var d := Vector2(cos(a), sin(a))
		d /= pow(pow(absf(d.x), 4) + pow(absf(d.y), 4), 0.25)
		p.append(_em(r.get_center() + d * r.size / 2 * (0.97 + 0.05 * sin(a * 7))))
	return p

func _marcas() -> void:
	var nomes: Array[Rect2] = []
	var c := Color(TINTA, 0.9)
	# construcoes
	if Missoes.lugares.has("vila"):
		for v: Vector2 in [Vector2(-184, 57), Vector2(-150, 60), Vector2(-181, 27), Vector2(-149, 34), Mundo.CASA]:
			var q := _em(v)
			draw_colored_polygon(PackedVector2Array([q + Vector2(-5, 3), q + Vector2(-5, -2), q + Vector2(0, -7), q + Vector2(5, -2), q + Vector2(5, 3)]), c)
	if Missoes.achada("posto"):
		draw_rect(Rect2(_em(Mundo.POSTO) - Vector2(8, 6), Vector2(16, 11)), c)
	if Missoes.lugares.has("estacao"):
		var q := _em(Mundo.ESTACAO)
		draw_rect(Rect2(q - Vector2(6, 2), Vector2(12, 7)), c)
		draw_arc(q + Vector2(1, -9), 6, 0.3, PI + 0.3, 14, c, 2, true)
	if Missoes.lugares.has("ossada"):
		var q := _em(Mundo.OSSADA)
		draw_line(q + Vector2(-13, 0), q + Vector2(13, 2), c, 1.6, true)
		for i in 6:
			draw_arc(q + Vector2(-7 + i * 3, 0), 4, PI, TAU, 8, c, 1.2, true)
	if Missoes.lugares.has("mirante"):
		var q := _em(Mundo.MIRANTE)
		draw_rect(Rect2(q - Vector2(5, 9), Vector2(10, 4)), c)
		for x in [-4, 4]:
			draw_line(q + Vector2(x, -6), q + Vector2(x, 3), c, 1.5, true)
	if Missoes.lugares.has("gigante"):
		var q := _em(Mundo.GIGANTE + Vector2(0, -7))
		draw_line(q + Vector2(-14, 2), q + Vector2(14, -2), c, 3, true)
	if Missoes.feita("gigante"):                      # os depositos que o alicate abre: cadeado fechado ou aberto
		for i in Gigante.DEPOSITOS.size():
			var q := _em(Gigante.DEPOSITOS[i])
			var aberto := Missoes.tem("dep_%d" % i)
			draw_rect(Rect2(q - Vector2(5, 2), Vector2(10, 8)), c, not aberto, -1.0 if not aberto else 1.4)
			draw_arc(q + Vector2(0 if not aberto else 5, -2), 4, PI, TAU, 10, c, 1.8, true)
	if Missoes.lugares.has("acampamento"):
		var q := _em(Mundo.ACAMPAMENTO)
		draw_polyline(PackedVector2Array([q + Vector2(-7, 4), q + Vector2(0, -7), q + Vector2(7, 4), q + Vector2(-7, 4)]), c, 1.8, true)
	if Missoes.lugares.has("ninho"):
		var q := _em(Mundo.NINHO)
		draw_arc(q, 6, 0, PI, 14, c, 2, true)
		for x in [-3, 1]:
			draw_circle(q + Vector2(x + 1, -1), 2.4, c)
	if Missoes.lugares.has("bebedouro"):
		draw_rect(Rect2(_em(Mundo.BEBEDOURO) - Vector2(7, 5), Vector2(14, 10)), c, false, 1.6)
		draw_rect(Rect2(_em(Mundo.BEBEDOURO) + Vector2(2, -3), Vector2(3, 6)), Color(0.25, 0.42, 0.46))
	if Missoes.lugares.has("campina"):                 # tres chifres
		var q := _em(Mundo.CAMPINA)
		draw_arc(q + Vector2(0, 3), 6, PI, TAU, 14, c, 2, true)
		for x in [-5, 0, 5]:
			draw_line(q + Vector2(x * 0.7, -1), q + Vector2(x * 1.3, -9 if x else -6), c, 1.8, true)
	if Missoes.lugares.has("refugio"):
		var q := _em(Mundo.REFUGIO)
		draw_polyline(PackedVector2Array([q + Vector2(-8, 4), q + Vector2(5, -7), q + Vector2(5, 4)]), c, 1.8, true)
		draw_circle(q + Vector2(-1, 2), 2.0, SANGUE)
	if Missoes.rex_no_mapa != Vector2.INF:            # o rastreador que ele guardou
		var q := _em(Missoes.rex_no_mapa)
		draw_circle(q, 5, SANGUE)
		draw_arc(q, 9, 0, TAU, 20, SANGUE, 1.6, true)
		_escrito(q + Vector2(0, -14), "T. rex", 13, SANGUE)
	for x: Array in Missoes.cacadores_no_mapa:        # o que Rui avisa pelo radio
		var q := _em(x[0])
		draw_circle(q, 4, SANGUE)
		_escrito(q + Vector2(0, -10), tr((load("res://dados/" + x[1] + ".tres") as Especie).nome), 12, SANGUE)
	if Missoes.lugares.has("homem"):                  # uma lona
		var q := _em(Mundo.ELIAS)
		draw_line(q + Vector2(-7, -5), q + Vector2(7, -5), c, 1.8, true)
		draw_line(q + Vector2(-7, -5), q + Vector2(-7, 4), c, 1.8, true)
		draw_line(q + Vector2(7, -5), q + Vector2(9, 4), c, 1.8, true)
	if Missoes.achada("frequencia"):                  # apagadas so no traco, acesas com a luz
		for i in 3:
			var q := _em(Mundo.TORRES[i])
			for x in [-4, 4]:
				draw_line(q + Vector2(x, 4), q + Vector2(0, -12), c, 1.6, true)
			if Torres.acesa(i):
				draw_circle(q + Vector2(0, -13), 3, SANGUE)
			else:
				draw_arc(q + Vector2(0, -13), 3, 0, TAU, 12, c, 1.2, true)
	var t := _em(Mundo.torre())
	draw_line(t + Vector2(-4, 4), t + Vector2(0, -13), c, 1.6, true)
	draw_line(t + Vector2(4, 4), t + Vector2(0, -13), c, 1.6, true)
	draw_circle(t + Vector2(0, -14), 3, SANGUE)
	# nomes, so do que ele ja viu
	for l: String in Mundo.LUGARES:
		var sabe: bool = Missoes.lugares.has(l) or l == "posto" and Missoes.achada("posto") or l == "lago" and Missoes.passo["principal"] >= 2
		if sabe:
			_escrito(_em(Mundo.LUGARES[l][1]) + Vector2(0, 21 if l != "lago" else 24), tr(Mundo.LUGARES[l][0]), 13, c)
	_escrito(Vector2(t.x + 12, QUADRO.position.y - 7), tr("Vale dos Gigantes"), 14, c)
	var seta := Vector2(t.x - 62, QUADRO.position.y - 12)
	draw_colored_polygon(PackedVector2Array([seta + Vector2(0, -7), seta + Vector2(6, 5), seta + Vector2(-6, 5)]), c)
	if Missoes.tem("caderno_iris"):                       # onde cada animal costuma estar, segundo ela
		for e: String in Retratos.ONDE:
			var o: Vector2 = Retratos.ONDE[e][0]
			if o != Vector2.INF:
				draw_circle(_em(o), 3.0, Color(0.16, 0.32, 0.13))
				_escrito(_em(o) + Vector2(0, 15), Caderno.PAGINAS[e][0], 11, Color(0.16, 0.32, 0.13))
	# o que ainda nao foi descoberto
	for id: String in Missoes.LISTA:
		if not Missoes.achada(id):
			if Missoes.LISTA[id].pista == Vector2.INF:      # a historia nao se acha pelo mapa
				continue
			var q := _em(Missoes.LISTA[id].pista)
			draw_circle(q, 11, Color(0.80, 0.74, 0.60, 0.92))
			draw_arc(q, 11, 0, TAU, 28, Color(TINTA, 0.75), 1.4, true)
			draw_string(ThemeDB.fallback_font, q + Vector2(-10, 6), "?", HORIZONTAL_ALIGNMENT_CENTER, 20, 17, TINTA)
			if Sinais.melhorado():                         # o radio diz de quem e o sinal
				for k in 2:
					draw_arc(q, 15 + 4 * k, -0.9, 0.9, 10, Color(SANGUE, 0.8), 1.6, true)
					draw_arc(q, 15 + 4 * k, PI - 0.9, PI + 0.9, 10, Color(SANGUE, 0.8), 1.6, true)
				_escrito(q + Vector2(0, 26), tr(Missoes.LISTA[id].nome), 12, TINTA)
	for id: String in Missoes.ativas():
		var a := Missoes.alvo(id)
		if a == Vector2.INF:
			continue
		var q := _em(a)
		q.y = maxf(q.y, QUADRO.position.y + 9)
		if Missoes.ocultas.has(id):
			draw_arc(q, 4, 0, TAU, 16, Color(TINTA, 0.35), 1.2, true)
			continue
		if id == Missoes.seguida:
			if quem != Vector2.INF and numero == 0:
				if Missoes.LISTA[id].has("historia") and id != "iara":                          # por onde ir, e nao em linha reta
					var l := Mundo.caminho(quem, a)
					for i in range(1, l.size()):
						draw_line(_em(l[i - 1]), _em(l[i]), Color(SANGUE, 0.8), 3.5, true)
				else:
					draw_dashed_line(_em(quem), q, Color(SANGUE, 0.55), 1.6, 6, true, true)
			draw_arc(q, 13, 0, TAU, 32, SANGUE, 3, true)
			for s in [-1, 1]:
				draw_line(q + Vector2(-5 * s, -5), q + Vector2(5 * s, 5), SANGUE, 3, true)
		else:
			draw_circle(q, 5, Color(SANGUE, 0.75))
			draw_arc(q, 5, 0, TAU, 20, TINTA, 1.2, true)
			var n := tr(Missoes.LISTA[id].nome)
			var tam := Vector2(ThemeDB.fallback_font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 13)
			var o := q + Vector2(0, -9)
			for desce: float in [-9.0, 19.0, -23.0, 33.0]:            # um nome nao cobre o outro
				o = q + Vector2(0, desce)
				if not nomes.any(func(r: Rect2) -> bool: return r.intersects(Rect2(o - Vector2(tam.x / 2, 11), tam))):
					break
			nomes.append(Rect2(o - Vector2(tam.x / 2, 11), tam))
			_escrito(o, n, 12, SANGUE)
	if quem != Vector2.INF and numero == 0:
		var q := _em(Vector2(clampf(quem.x, -248, 248), clampf(quem.y, -103, 103)))
		_seta(q)

func _seta(q: Vector2) -> void:
	var pts := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -12), Vector2(8, 8), Vector2(0, 4), Vector2(-8, 8)]:
		pts.append(q + v.rotated(-rumo))
	draw_colored_polygon(pts, Color(0.08, 0.20, 0.34))
	pts.append(pts[0])
	draw_polyline(pts, Color(0.95, 0.92, 0.82), 1.6, true)
	if folha == 0:                        # na folha do lugar a seta azul basta: ha pouco espaco
		_escrito(q + Vector2(14, 16), tr("Você"), 14, Color(0.08, 0.20, 0.34))

## A folha do lugar em que ele esta: ruas, agua, casas e saidas, com o objetivo e a seta. Cada cena diz o que tem.
func _lugar() -> void:
	draw_rect(AREA, Color(0.74, 0.69, 0.53))
	var estou := folha == numero and is_instance_valid(cena)
	var m: Dictionary = cena.folha() if estou else Viagem.folha(folha)
	_alvos.clear()
	var c := Color(TINTA, 0.9)
	if m.is_empty():                                  # corredores e salas: nao ha planta
		_escrito(AREA.get_center() + Vector2(0, -6), tr("Não há mapa deste lugar."), 18, Color(TINTA, 0.7))
		_escrito(AREA.get_center() + Vector2(0, 20), tr("Siga o losango dourado."), 14, Color(TINTA, 0.6))
		draw_rect(AREA, Color(TINTA, 0.8), false, 2)
		return
	var a: Rect2 = m.area
	var k := minf(AREA.size.x / a.size.x, AREA.size.y / a.size.y)
	var em := func(p: Vector2) -> Vector2:
		var q := AREA.get_center() + (p - a.get_center()) * k
		return q.clamp(AREA.position + Vector2(9, 9), AREA.end - Vector2(9, 9))
	var linha := func(l: Array, cor: Color, larg: float) -> void:
		var pts := PackedVector2Array()
		for p: Vector2 in l:
			if a.grow(4).has_point(p):
				pts.append(em.call(p))
		if pts.size() > 1:
			draw_polyline(pts, cor, larg, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = folha
	for r: Rect2 in m.get("quadras", []):              # onde ha predios, sombreado
		var de: Vector2 = em.call(r.position)
		draw_rect(Rect2(de, em.call(r.end) - de), Color(0.52, 0.46, 0.36, 0.85))
	for r: Rect2 in m.get("ruas", []):
		var de: Vector2 = em.call(r.position)
		draw_rect(Rect2(de, em.call(r.end) - de), Color(0.80, 0.75, 0.61))
	for i in m.get("mato", 0):
		var q: Vector2 = AREA.position + Vector2(rng.randf_range(10, AREA.size.x - 10), rng.randf_range(12, AREA.size.y - 6))
		draw_line(q, q + Vector2(-1.5, -4), Color(TINTA, 0.28), 1, true)
		draw_line(q, q + Vector2(1.5, -4), Color(TINTA, 0.28), 1, true)
	for l: Array in m.get("agua", []):
		linha.call(l, Color(0.42, 0.52, 0.52), 13.0 * k + 2.0)
	for l: Array in m.get("vias", []):
		linha.call(l, Color(0.40, 0.26, 0.15), 3.4)
	for q: Array in m.get("cercas", []):
		draw_arc(em.call(q[0]), q[1] * k, 0, TAU, 40, Color(TINTA, 0.8), 1.8, true)
	for p: Vector2 in m.get("casas", []):
		var q: Vector2 = em.call(p)
		draw_colored_polygon(PackedVector2Array([q + Vector2(-5, 3), q + Vector2(-5, -2), q + Vector2(0, -7), q + Vector2(5, -2), q + Vector2(5, 3)]), c)
	# as letras nunca caem em cima da seta, do objetivo ou umas das outras
	var eu: Vector2 = em.call(Vector2(cena.davi.global_position.x, cena.davi.global_position.z)) if estou else Vector2(-9999, 0)
	var usados: Array[Rect2] = [Rect2(eu - Vector2(14, 14), Vector2(28, 28))]
	for id: String in Missoes.ativas():
		var o: Vector2 = cena.alvo(id) if estou and cena.has_method("alvo") else Vector2.INF
		if o != Vector2.INF:
			usados.append(Rect2((em.call(o) as Vector2) - Vector2(14, 14), Vector2(28, 28)))
	for x: Array in Viagem.pontos(folha) if folha in Viagem.PAGINAS else []:
		usados.append(Rect2((em.call(x[1]) as Vector2) - Vector2(10, 10), Vector2(20, 20)))
	for x: Array in m.get("marcas", []):
		var q: Vector2 = em.call(x[1])
		draw_circle(q, 3.2, c)
		_lado(q, tr(x[0]), c, usados)
	for x: Array in m.get("saidas", []):               # por onde se sai, e para onde
		var q: Vector2 = em.call(x[1])
		draw_rect(Rect2(q - Vector2(6, 5), Vector2(12, 10)), Color(0.20, 0.36, 0.16))
		_lado(q, tr("Saída: %s") % tr(x[0]), Color(0.16, 0.32, 0.13), usados)
	if not estou:
		_pontos(em)
		draw_rect(AREA, Color(TINTA, 0.8), false, 2)
		return
	var p := Vector2(cena.davi.global_position.x, cena.davi.global_position.z)
	for id: String in Missoes.ativas():
		var o: Vector2 = cena.alvo(id) if cena.has_method("alvo") else Vector2.INF
		if o == Vector2.INF or Missoes.ocultas.has(id):
			continue
		var q: Vector2 = em.call(o)
		if id == Missoes.seguida:
			var g: PackedVector2Array = cena.guia(id) if cena.has_method("guia") else PackedVector2Array()
			if g.size() > 1:
				for i in range(1, g.size()):
					draw_line(em.call(g[i - 1]), em.call(g[i]), Color(SANGUE, 0.8), 3.0, true)
			else:
				draw_dashed_line(em.call(p), q, Color(SANGUE, 0.55), 1.6, 6, true, true)
			draw_arc(q, 12, 0, TAU, 32, SANGUE, 3, true)
			for s in [-1, 1]:
				draw_line(q + Vector2(-5 * s, -5), q + Vector2(5 * s, 5), SANGUE, 3, true)
		else:
			draw_circle(q, 5, Color(SANGUE, 0.75))
	_seta(em.call(p))
	_pontos(em)
	draw_rect(AREA, Color(TINTA, 0.8), false, 2)

## O nome ao lado do ponto, no primeiro canto livre: direita, esquerda, em cima, embaixo.
func _lado(q: Vector2, t: String, cor: Color, usados: Array[Rect2]) -> void:
	var w := ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var melhor := Rect2()
	for o: Vector2 in [Vector2(11 + w / 2, 5), Vector2(-11 - w / 2, 5), Vector2(0, -9), Vector2(0, 20), Vector2(11 + w / 2, 20), Vector2(-11 - w / 2, 20), Vector2(20 + w / 2, -11), Vector2(-20 - w / 2, -11)]:
		var r := Rect2(q + o - Vector2(w / 2, 12), Vector2(w, 15))
		if AREA.grow(-4).encloses(r) and not usados.any(func(u: Rect2) -> bool: return u.intersects(r)):
			melhor = r
			break
	if melhor.size == Vector2.ZERO:
		melhor = Rect2(q + Vector2(-w / 2, -21), Vector2(w, 15))
	usados.append(melhor)
	_dentro_de(Vector2(melhor.get_center().x, melhor.position.y + 12), t, 13, cor)

## Escreve sem passar da borda da folha do lugar.
func _dentro_de(p: Vector2, t: String, tam: int, cor: Color) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var q := Vector2(clampf(p.x - w / 2, AREA.position.x + 6, AREA.end.x - w - 6), clampf(p.y, AREA.position.y + 14, AREA.end.y - 6))
	draw_string_outline(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0.80, 0.74, 0.60, 0.9))
	draw_string(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

## A viagem inteira, do sul para o norte. Um clique abre a folha do lugar.
func _viagem() -> void:
	var f := ThemeDB.fallback_font
	var x := AREA.end.x + 34.0
	var l := folhas()
	var passo := minf(40.0, 268.0 / l.size())
	draw_string(f, Vector2(x - 10, AREA.position.y + 12), tr("A viagem"), HORIZONTAL_ALIGNMENT_LEFT, 300, 17, TINTA)
	for i in l.size():
		var y := AREA.end.y - 32.0 - i * passo
		var c: int = l[i]
		if i:
			draw_line(Vector2(x, y + 9), Vector2(x, y + passo - 9), Color(TINTA, 0.8), 2.4, true)
		if c == folha:
			draw_rect(Rect2(x + 14, y - 13, 296, 26), Color(SANGUE, 0.13))
		draw_circle(Vector2(x, y), 7, SANGUE if c == numero else Color(TINTA, 0.85))
		if c == numero:
			draw_arc(Vector2(x, y), 11, 0, TAU, 28, SANGUE, 1.6, true)
		draw_string(f, Vector2(x + 22, y + 6), tr(Viagem.NOMES[c]), HORIZONTAL_ALIGNMENT_LEFT, 284, 16, SANGUE if c == numero else TINTA)
		_abas.append([Rect2(x - 12, y - passo / 2, 322, passo), c])
	if folha == numero and VOLTA.has(folha):
		draw_multiline_string(f, Vector2(x - 10, AREA.end.y), tr(VOLTA[folha]), HORIZONTAL_ALIGNMENT_LEFT, 320, 13, 2, Color(0.16, 0.32, 0.13))

func _textos() -> void:
	var f := ThemeDB.fallback_font
	var nome := tr(Viagem.NOMES[folha])
	_escrito(Vector2(-592, -296), nome, 25, TINTA, false)
	if folhas().size() > 1:                          # as setas viram a folha, no teclado ou no clique
		var fim := -592 + f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 26
		for k in 2:
			var r := Rect2(fim + k * 58, -318, 50, 28)
			draw_rect(r, Color(TINTA, 0.14))
			draw_string(f, r.position + Vector2(0, 20), Idioma.t("‹ {A}" if k == 0 else "{D} ›"), HORIZONTAL_ALIGNMENT_CENTER, 50, 17, TINTA)
			var l := folhas()
			_abas.append([r, l[posmod(l.find(folha) + (1 if k else -1), l.size())]])
	if Viagem.chegou(0):
		var t := recado if not pode else tr("Ir para: %s. Clique de novo ou aperte Enter.") % tr(escolhido[0]) if escolhido.size() else tr("Clique num ponto azul para ir até ele, ou aperte T para a lista.")
		draw_string(f, Vector2(-592, 84), t, HORIZONTAL_ALIGNMENT_LEFT, 780, 14, Color(SANGUE, 0.9) if not pode else AZUL)
	var x := 232.0
	var larg := 352.0
	draw_string(f, Vector2(x, -300), tr("Jogo completado"), HORIZONTAL_ALIGNMENT_LEFT, larg - 80, 17, TINTA)
	var pc := Missoes.porcento()
	draw_string(f, Vector2(x, -296), "%d%%" % pc, HORIZONTAL_ALIGNMENT_RIGHT, larg, 28, SANGUE)
	draw_rect(Rect2(x, -286, larg, 8), Color(TINTA, 0.18))
	draw_rect(Rect2(x, -286, larg * pc / 100.0, 8), SANGUE)
	if Missoes.elite:                             # carimbo de quem fez tudo
		draw_set_transform(Vector2(20, 262), -0.12)
		draw_rect(Rect2(-88, -34, 176, 62), Color(SANGUE, 0.75), false, 3.5)
		draw_string(f, Vector2(-88, -4), "ELITE", HORIZONTAL_ALIGNMENT_CENTER, 176, 30, Color(SANGUE, 0.8))
		draw_string(f, Vector2(-88, 18), "100%", HORIZONTAL_ALIGNMENT_CENTER, 176, 17, Color(SANGUE, 0.8))
		draw_set_transform(Vector2.ZERO)
	draw_string(f, Vector2(x, -246), tr("Tarefas"), HORIZONTAL_ALIGNMENT_LEFT, larg, 21, TINTA)
	var y := -214.0
	var abertas := Missoes.ativas()
	var cabem := 9
	_botoes.clear()
	var de := clampi(abertas.find(Missoes.seguida) - 4, 0, maxi(0, abertas.size() - cabem))
	for id: String in abertas.slice(de, de + cabem):
		var some := Missoes.ocultas.has(id)
		var cor := Color(TINTA, 0.45) if some else TINTA
		if id == Missoes.seguida:
			draw_rect(Rect2(x - 8, y - 20, larg + 12, 42), Color(SANGUE, 0.13))
			draw_rect(Rect2(x - 8, y - 20, 4, 42), SANGUE)
		_olho(Vector2(x + 12, y - 1), some, cor)
		draw_string(f, Vector2(x + 30, y - 1), tr(Missoes.LISTA[id].nome), HORIZONTAL_ALIGNMENT_LEFT, larg - 74, 18, cor)
		draw_string(f, Vector2(x, y - 1), "%d/%d" % [Missoes.caminho(id).find(Missoes.passo[id]), Missoes.caminho(id).size()], HORIZONTAL_ALIGNMENT_RIGHT, larg, 16, cor)
		draw_string(f, Vector2(x + 30, y + 15), (tr("história: siga esta") if Missoes.LISTA[id].has("historia") else tr("secundária, opcional")) , HORIZONTAL_ALIGNMENT_LEFT, larg - 196, 12, Color(cor, 0.65))
		_botao_da_tarefa(Rect2(x + larg - 158, y + 2, 76, 18), id, "seguir", tr("Seguindo") if id == Missoes.seguida and not some else tr("Seguir"), id == Missoes.seguida and not some)
		_botao_da_tarefa(Rect2(x + larg - 78, y + 2, 76, 18), id, "ocultar", tr("Mostrar") if some else tr("Ocultar"), false)
		_botoes.append([Rect2(x - 8, y - 20, larg + 12, 22), id, "seguir"])          # o nome tambem e botao
		y += 47
	if abertas.size() > cabem:
		draw_string(f, Vector2(x + 6, y - 6), tr("%d tarefas abertas") % abertas.size(), HORIZONTAL_ALIGNMENT_LEFT, larg - 6, 13, Color(TINTA, 0.7))
		y += 16
	var feitas := Missoes.LISTA.keys().filter(func(id: String) -> bool: return Missoes.feita(id))
	feitas.reverse()
	var linhas := mini(feitas.size(), int((292.0 - y) / 21.0))
	for id: String in feitas.slice(0, linhas):
		draw_string(f, Vector2(x + 30, y - 1), tr(Missoes.LISTA[id].nome), HORIZONTAL_ALIGNMENT_LEFT, larg - 40, 14, Color(TINTA, 0.5))
		draw_polyline(PackedVector2Array([Vector2(x + 6, y - 6), Vector2(x + 11, y - 1), Vector2(x + 20, y - 12)]), Color(0.20, 0.36, 0.16, 0.8), 2, true)
		y += 21
	if feitas.size() > linhas:
		draw_string(f, Vector2(x + 30, y - 1), tr("e mais %d concluídas") % (feitas.size() - linhas), HORIZONTAL_ALIGNMENT_LEFT, larg - 40, 13, Color(TINTA, 0.5))
		y += 21
	var faltam := Missoes.LISTA.keys().filter(func(id: String) -> bool: return not Missoes.achada(id)).size()
	if faltam:
		draw_string(f, Vector2(x + 6, minf(y + 4, 318)), tr("%d por descobrir: procure os ? no mapa.") % faltam, HORIZONTAL_ALIGNMENT_LEFT, larg - 6, 14, Color(TINTA, 0.7))
	# a tarefa escolhida
	var s: String = Missoes.seguida
	draw_string(f, Vector2(-592, 108), tr(Missoes.LISTA[s].nome), HORIZONTAL_ALIGNMENT_LEFT, 780, 23, SANGUE)
	y = 138.0
	for i: int in Missoes.caminho(s):
		if i > Missoes.passo[s]:
			break
		var ja: bool = i < Missoes.passo[s]
		var cor := Color(TINTA, 0.45 if ja else 1.0)
		if ja:
			draw_polyline(PackedVector2Array([Vector2(-588, y - 6), Vector2(-583, y - 1), Vector2(-574, y - 12)]), Color(0.20, 0.36, 0.16, 0.8), 2, true)
		else:
			draw_circle(Vector2(-581, y - 6), 4, SANGUE)
		draw_string(f, Vector2(-562, y), tr(Missoes.LISTA[s].passos[i]), HORIZONTAL_ALIGNMENT_LEFT, 770, 17, cor)
		y += 25
	if Missoes.feita(s):
		draw_multiline_string(f, Vector2(-562, y + 4), tr(Missoes.LISTA[s].fim), HORIZONTAL_ALIGNMENT_LEFT, 770, 17, -1, TINTA)
	draw_string(f, Vector2(-592, 318), Idioma.t("{W} / {S} escolhe a tarefa    E oculta ou mostra    F só esta ou todas    M fecha    (ou clique nos botões)"), HORIZONTAL_ALIGNMENT_LEFT, 800, 14, Color(TINTA, 0.65))

func _botao_da_tarefa(r: Rect2, id: String, o_que: String, t: String, cheio: bool) -> void:
	var sobre := _botao == _botoes.size()
	_botoes.append([r, id, o_que])
	draw_rect(r, SANGUE if cheio else Color(TINTA, 0.32 if sobre else 0.12))
	draw_rect(r, Color(TINTA, 0.75 if sobre else 0.45), false, 1.0)
	draw_string(ThemeDB.fallback_font, r.position + Vector2(2, 13), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4, 12, Color(0.95, 0.91, 0.80) if cheio else TINTA)

## Olho aberto: a tarefa aparece na tela. Riscado: escondida.
func _olho(c: Vector2, fechado: bool, cor: Color) -> void:
	var cima := PackedVector2Array()
	var baixo := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		cima.append(c + Vector2(-9 + 18 * t, -5.5 * sin(PI * t)))
		baixo.append(c + Vector2(-9 + 18 * t, 5.5 * sin(PI * t)))
	draw_polyline(cima, cor, 1.6, true)
	draw_polyline(baixo, cor, 1.6, true)
	draw_circle(c, 2.8, cor)
	if fechado:
		draw_line(c + Vector2(-8, 7), c + Vector2(8, -7), cor, 2, true)
