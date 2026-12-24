class_name Pagina
extends Control
## O caderno aberto. Tab abre e fecha; A e D viram a pagina.

const TINTA := Color(0.17, 0.13, 0.10)
var i := 0
var _esbocos := {}             # guardados: o desenho na tela nao segura a imagem sozinho

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	for e: String in Caderno.ORDEM:
		_esbocos[e] = load("res://texturas/esboco_%s.png" % e)

func virar(n: int) -> void:
	i = posmod(i + n, Caderno.ORDEM.size())
	queue_redraw()

func _draw() -> void:
	var f := ThemeDB.fallback_font
	var e: String = Caderno.ORDEM[i]
	var n := Caderno.nivel(e)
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
	for k in 13:
		draw_line(Vector2(40, -170 + k * 34), Vector2(520, -170 + k * 34), Color(0.35, 0.40, 0.50, 0.28), 1.7, true)
	var nome: String = Caderno.PAGINAS[e][0] if n > 0 else "?"
	draw_string(f, Vector2(-510, -236), nome, HORIZONTAL_ALIGNMENT_LEFT, 480, 32, TINTA)
	if n > 0:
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
	draw_string(f, Vector2(44, 268), tr("Observe de longe com o binóculo para completar a página."), HORIZONTAL_ALIGNMENT_LEFT, 480, 14, Color(TINTA, 0.6))
	draw_string(f, Vector2(-510, 268), Idioma.t("%d de %d      {A} / {D} vira a página      Tab fecha") % [i + 1, Caderno.ORDEM.size()], HORIZONTAL_ALIGNMENT_LEFT, 480, 14, Color(TINTA, 0.6))
	draw_set_transform(Vector2.ZERO)
