class_name Mapa
extends Control
## O mapa de papel: onde voce esta, para onde ir, as tarefas e quanto do jogo ja foi feito.
## M abre e fecha; W e S escolhem a tarefa que a bussola segue.

const TINTA := Color(0.17, 0.13, 0.10)
const SANGUE := Color(0.60, 0.10, 0.06)
const QUADRO := Rect2(-592, -262, 800, 330)
const K := 800.0 / (Mundo.LARGO * 2)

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
	_terreno()
	for x: float in [-304.0, 0.0, 304.0]:            # dobras do papel
		for k in 5:
			draw_rect(Rect2(x - k * 1.6, -332, k * 3.2 + 1, 664), Color(0.25, 0.16, 0.07, 0.022))
	draw_rect(Rect2(-608, -2, 1216, 3), Color(0.25, 0.16, 0.07, 0.06))
	_marcas()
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
	# o que ainda nao foi descoberto
	for id: String in Missoes.LISTA:
		if not Missoes.achada(id):
			if Missoes.LISTA[id].pista == Vector2.INF:      # a historia nao se acha pelo mapa
				continue
			var q := _em(Missoes.LISTA[id].pista)
			draw_circle(q, 11, Color(0.80, 0.74, 0.60, 0.92))
			draw_arc(q, 11, 0, TAU, 28, Color(TINTA, 0.75), 1.4, true)
			draw_string(ThemeDB.fallback_font, q + Vector2(-10, 6), "?", HORIZONTAL_ALIGNMENT_CENTER, 20, 17, TINTA)
	for id: String in Missoes.ativas():
		var a := Missoes.alvo(id)
		if a == Vector2.INF:
			continue
		var q := _em(a)
		q.y = maxf(q.y, QUADRO.position.y + 9)
		if id == Missoes.seguida:
			if quem != Vector2.INF:
				if id == "principal":                          # por onde ir, e nao em linha reta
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
	if quem != Vector2.INF:
		var q := _em(Vector2(clampf(quem.x, -248, 248), clampf(quem.y, -103, 103)))
		var pts := PackedVector2Array()
		for v: Vector2 in [Vector2(0, -12), Vector2(8, 8), Vector2(0, 4), Vector2(-8, 8)]:
			pts.append(q + v.rotated(-rumo))
		draw_colored_polygon(pts, Color(0.08, 0.20, 0.34))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.95, 0.92, 0.82), 1.6, true)
		_escrito(q + Vector2(14, 16), tr("Você"), 14, Color(0.08, 0.20, 0.34))

func _textos() -> void:
	var f := ThemeDB.fallback_font
	_escrito(Vector2(-592, -296), tr("Floresta dos Sussurros"), 25, TINTA, false)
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
	for id: String in lista():
		var feita := Missoes.feita(id)
		var cor := Color(TINTA, 0.5) if feita else TINTA
		if id == Missoes.seguida and not feita:
			draw_rect(Rect2(x - 8, y - 20, larg + 12, 42), Color(SANGUE, 0.13))
			draw_rect(Rect2(x - 8, y - 20, 4, 42), SANGUE)
		draw_string(f, Vector2(x + 6, y - 1), tr(Missoes.LISTA[id].nome), HORIZONTAL_ALIGNMENT_LEFT, larg - 44, 18, cor)
		if feita:
			draw_polyline(PackedVector2Array([Vector2(x + larg - 24, y - 6), Vector2(x + larg - 17, y + 1), Vector2(x + larg - 4, y - 14)]), Color(0.20, 0.36, 0.16), 3, true)
		else:
			draw_string(f, Vector2(x, y - 1), "%d/%d" % [Missoes.caminho(id).find(Missoes.passo[id]), Missoes.caminho(id).size()], HORIZONTAL_ALIGNMENT_RIGHT, larg, 16, cor)
		draw_string(f, Vector2(x + 6, y + 15), tr("concluída") if feita else (tr("história: siga esta") if Missoes.LISTA[id].has("historia") else tr("secundária, opcional")), HORIZONTAL_ALIGNMENT_LEFT, larg - 44, 12, Color(cor, 0.65))
		y += 47
	var faltam := Missoes.LISTA.keys().filter(func(id: String) -> bool: return not Missoes.achada(id)).size()
	if faltam:
		draw_string(f, Vector2(x + 6, y), tr("%d por descobrir: procure os ? no mapa.") % faltam, HORIZONTAL_ALIGNMENT_LEFT, larg - 6, 14, Color(TINTA, 0.7))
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
	draw_string(f, Vector2(-592, 318), Idioma.t("{W} / {S} escolhe a tarefa que a bússola segue      M fecha"), HORIZONTAL_ALIGNMENT_LEFT, 800, 14, Color(TINTA, 0.65))
