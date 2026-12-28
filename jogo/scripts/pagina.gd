class_name Pagina
extends Control
## O caderno aberto. Tab abre e fecha; A e D viram a pagina. A primeira (-1) e o resumo do jogo.

const TINTA := Color(0.17, 0.13, 0.10)
var i := -1
var _esbocos := {}             # guardados: o desenho na tela nao segura a imagem sozinho

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	for e: String in Caderno.ORDEM:
		_esbocos[e] = load("res://texturas/esboco_%s.png" % e)

func virar(n: int) -> void:
	i = posmod(i + 1 + n, Caderno.ORDEM.size() + 1) - 1
	queue_redraw()

func _draw() -> void:
	var f := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.72))
	var esc := minf(size.x / 1280.0, size.y / 720.0)
	draw_set_transform(size / 2, -0.008, Vector2.ONE * esc)
	draw_rect(Rect2(-560, -300, 1130, 612), Color(0.10, 0.07, 0.05))
	for p: Rect2 in [Rect2(-548, -290, 548, 588), Rect2(2, -290, 552, 588)]:
		draw_rect(p, Color(0.80, 0.74, 0.60))
		for k in 14:
			draw_rect(p.grow(-k * 3.0), Color(0.45, 0.33, 0.18, 0.012), false, 6)
	for k in 12:                        # sombra da lombada
		draw_rect(Rect2(-k * 4 - 2, -290, k * 8 + 4, 588), Color(0.2, 0.12, 0.05, 0.03))
	if i < 0:
		_resumo(f)
		draw_set_transform(Vector2.ZERO)
		return
	var e: String = Caderno.ORDEM[i]
	var n := Caderno.nivel(e)
	for k in 13:
		draw_line(Vector2(40, -170 + k * 34), Vector2(520, -170 + k * 34), Color(0.35, 0.40, 0.50, 0.28), 1.7, true)
	var nome: String = Caderno.PAGINAS[e][0] if n > 0 else "?"
	draw_string(f, Vector2(-510, -236), nome, HORIZONTAL_ALIGNMENT_LEFT, 480, 32, TINTA)
	if n > 0:
		var foto := Retratos.foto(e)
		if foto:
			draw_rect(Rect2(-494, -222, 438, 306), Color(0.90, 0.87, 0.79))
			draw_texture_rect(foto, Rect2(-486, -214, 422, 290), false)
			for k in 3:
				Retratos.estrela(self, Vector2(-128 + k * 24, 58), 10, Color(0.97, 0.75, 0.30) if k < Retratos.estrelas(e) else Color(0, 0, 0, 0.45))
		else:
			draw_texture_rect(_esbocos[e], Rect2(-486, -214, 422, 290), false)
		var fi: Array = Caderno.FICHA[e]
		for k in 3:
			draw_string(f, Vector2(-510, 98 + k * 25), tr(["Come", "Tamanho", "Peso"][k]), HORIZONTAL_ALIGNMENT_LEFT, 100, 16, Color(TINTA, 0.6))
			draw_string(f, Vector2(-408, 98 + k * 25), tr(fi[k]), HORIZONTAL_ALIGNMENT_LEFT, 380, 17, TINTA)
		draw_string(f, Vector2(-510, 173), tr("Perigo"), HORIZONTAL_ALIGNMENT_LEFT, 100, 16, Color(TINTA, 0.6))
		for k in 3:
			draw_circle(Vector2(-401 + k * 20, 168), 6, Color(0.45, 0.10, 0.07) if k < fi[3] else Color(TINTA, 0.16))
	else:
		draw_string(f, Vector2(-510, -20), tr("Ainda não observei este animal."), HORIZONTAL_ALIGNMENT_CENTER, 480, 20, Color(TINTA, 0.55))
	draw_rect(Rect2(-510, 196, 470, 6), Color(TINTA, 0.18))
	draw_rect(Rect2(-510, 196, 470 * Caderno.visto[e], 6), Color(0.45, 0.10, 0.07))
	draw_string(f, Vector2(-510, 228), tr("Observação: %d%%") % (Caderno.visto[e] * 100), HORIZONTAL_ALIGNMENT_LEFT, 470, 16, Color(TINTA, 0.8))
	var vistos := Caderno.ORDEM.filter(func(q: String) -> bool: return Caderno.nivel(q) > 0).size()
	draw_string(f, Vector2(44, -244), tr("Animais observados: %d de %d") % [vistos, Caderno.ORDEM.size()], HORIZONTAL_ALIGNMENT_LEFT, 480, 17, Color(TINTA, 0.75))
	var y := -206.0
	var letra := 20                     # encolhe ate caber acima do ponto fraco
	while letra > 13 and n > 0 and range(3).reduce(func(soma: float, k: int) -> float: return soma + maxf(70.0, f.get_multiline_string_size(Caderno.texto(e, k + 1) if n > k else ".", HORIZONTAL_ALIGNMENT_LEFT, 470, letra).y + 18), -206.0) > 124.0:
		letra -= 1
	for k in 3:
		var t: String = Caderno.texto(e, k + 1) if n > k else ". . . . . . . . . ."
		draw_multiline_string(f, Vector2(44, y), t, HORIZONTAL_ALIGNMENT_LEFT, 470, letra, -1, TINTA if n > k else Color(TINTA, 0.35))
		y += maxf(70.0, f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, 470, letra).y + 18)
	if n > 0:
		for k in 2:
			var c: Color = [Color(0.45, 0.10, 0.07), Color(0.12, 0.27, 0.36)][k]
			var r := Rect2(38, 128 + k * 62, 488, 58)
			draw_rect(r, Color(c, 0.10))
			draw_rect(Rect2(r.position, Vector2(4, 58)), Color(c, 0.8))
			draw_string(f, r.position + Vector2(14, 16), tr(["PONTO FRACO", "NO GRAVADOR"][k]), HORIZONTAL_ALIGNMENT_LEFT, 460, 12, c)
			draw_multiline_string(f, r.position + Vector2(14, 34), tr([Caderno.FRACO, Caderno.SOM][k][e]), HORIZONTAL_ALIGNMENT_LEFT, 468, 16, 2, TINTA)
	var falta := Retratos.tem_camera() and not Missoes.fotos.has(e)
	draw_string(f, Vector2(44, 268), tr("Sem foto.") + "  " + tr(Retratos.ONDE[e][1]) if falta else tr("Observe de longe com o binóculo para completar a página."), HORIZONTAL_ALIGNMENT_LEFT, 480, 14, Color(0.45, 0.10, 0.07) if falta else Color(TINTA, 0.6))
	draw_string(f, Vector2(-510, 268), Idioma.t("%d de %d      {A} / {D} vira a página      Tab fecha") % [i + 1, Caderno.ORDEM.size()], HORIZONTAL_ALIGNMENT_LEFT, 480, 14, Color(TINTA, 0.6))
	draw_set_transform(Vector2.ZERO)

## Quanto falta de cada coisa, e os trofeus.
func _resumo(f: Font) -> void:
	var sangue := Color(0.45, 0.10, 0.07)
	draw_string(f, Vector2(-510, -236), tr("Progresso"), HORIZONTAL_ALIGNMENT_LEFT, 300, 32, TINTA)
	draw_string(f, Vector2(-510, -236), "%d%%" % Missoes.porcento(), HORIZONTAL_ALIGNMENT_RIGHT, 470, 36, sangue)
	var y := -186.0
	for q: Array in [["historia", "História principal"], ["todas", "Todas as missões"], ["lados", "Secundárias"], ["dinos", "Animais no caderno"], ["fotos", "Retratos"], ["sons", "Vozes gravadas"], ["lugares", "Lugares descobertos"], ["finais", "Finais vistos"]]:
		var c := Trofeus.conta(q[0])
		var parte := Trofeus.parte(q[0])
		draw_string(f, Vector2(-510, y), tr(q[1]), HORIZONTAL_ALIGNMENT_LEFT, 290, 18, TINTA)
		draw_string(f, Vector2(-240, y), tr("%d de %d") % c, HORIZONTAL_ALIGNMENT_RIGHT, 110, 14, Color(TINTA, 0.6))
		draw_string(f, Vector2(-120, y), "%d%%" % int(parte * 100 + 0.001), HORIZONTAL_ALIGNMENT_RIGHT, 80, 18, sangue)
		draw_rect(Rect2(-510, y + 9, 470, 8), Color(TINTA, 0.18))
		draw_rect(Rect2(-510, y + 9, 470 * parte, 8), Color(0.20, 0.36, 0.16) if parte >= 0.999 else sangue)
		y += 52
	draw_string(f, Vector2(44, -236), tr("Troféus"), HORIZONTAL_ALIGNMENT_LEFT, 300, 32, TINTA)
	y = -188.0
	for id: String in Trofeus.LISTA:
		var tem := Trofeus.tem(id)
		var platina := id == "platina"
		var cor := (Color(0.30, 0.42, 0.52) if platina else Color(0.62, 0.40, 0.08)) if tem else Color(TINTA, 0.28)
		if platina:
			draw_rect(Rect2(38, y - 22, 488, 50), Color(0.30, 0.42, 0.52, 0.16))
		_taca(Vector2(64, y + 2), cor, 1.25 if platina else 1.0)
		draw_string(f, Vector2(94, y), tr(Trofeus.LISTA[id][0]), HORIZONTAL_ALIGNMENT_LEFT, 340, 19, TINTA if tem else Color(TINTA, 0.65))
		draw_string(f, Vector2(94, y + 19), tr(Trofeus.LISTA[id][1]), HORIZONTAL_ALIGNMENT_LEFT, 420, 14, Color(TINTA, 0.6))
		var c := Trofeus.conta(id)
		draw_string(f, Vector2(420, y), "%d/%d" % c, HORIZONTAL_ALIGNMENT_RIGHT, 98, 15, cor if tem else Color(TINTA, 0.55))
		y += 48
	draw_string(f, Vector2(-510, 268), Idioma.t("{A} / {D} vira a página: os animais vêm a seguir      Tab fecha"), HORIZONTAL_ALIGNMENT_LEFT, 480, 14, Color(TINTA, 0.6))

func _taca(c: Vector2, cor: Color, e: float) -> void:
	var p := PackedVector2Array()
	for v: Vector2 in [Vector2(-10, -14), Vector2(10, -14), Vector2(8, -3), Vector2(2.5, 3), Vector2(2.5, 9), Vector2(8, 13), Vector2(-8, 13), Vector2(-2.5, 9), Vector2(-2.5, 3), Vector2(-8, -3)]:
		p.append(c + v * e)
	draw_colored_polygon(p, cor)
	for l: float in [-1.0, 1.0]:
		draw_arc(c + Vector2(10 * l, -9) * e, 5 * e, -PI / 2 if l > 0 else PI / 2, PI / 2 if l > 0 else PI * 1.5, 12, cor, 2.2 * e, true)
