class_name Escolha
extends Control
## Uma lista para escolher: dificuldade, onde salvar, qual jogo abrir. Teclado ou mouse.

var titulo := ""
var opcoes: Array = []          # [nome, descricao], ja traduzidos
var i := 0
var capa: Texture2D              # na tela inicial, a imagem do jogo ao fundo
var fecha := true               # Esc desiste
var _feito := Callable()
var digitando := false          # pede um texto em vez de mostrar uma lista
var explica := ""
var pausa := false              # o menu da pausa: as teclas de atalho continuam valendo
var nota := ""                  # um aviso curto, embaixo
var campo := LineEdit.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	campo.max_length = 14
	campo.visible = false
	campo.add_theme_font_size_override("font_size", 30)
	add_child(campo)
	campo.text_submitted.connect(func(t: String) -> void:
		if visible and digitando:
			fechar()
			_feito.call(t))

func fechar() -> void:
	visible = false
	digitando = false
	pausa = false
	nota = ""
	explica = ""
	campo.visible = false
	campo.release_focus()

## Uma linha para escrever. Enter confirma; vazio tambem vale.
func escrever(t: String, porque: String, dica: String, valor: String, feito: Callable) -> void:
	pausa = false
	nota = ""
	titulo = t
	explica = porque
	opcoes = []
	fecha = true
	digitando = true
	_feito = feito
	visible = true
	campo.placeholder_text = dica
	campo.text = valor
	campo.visible = true
	var r := _linha()
	campo.position = r.position
	campo.size = r.size
	campo.grab_focus()
	campo.caret_column = valor.length()
	queue_redraw()

func _linha() -> Rect2:
	return Rect2(70 if capa else size.x / 2 - 230, size.y / 2 - 20, 460, 58)

func abrir(t: String, o: Array, atual: int, feito: Callable, pode_fechar := true) -> void:
	fechar()
	titulo = t
	opcoes = o
	i = clampi(atual, 0, o.size() - 1)
	fecha = pode_fechar
	_feito = feito
	visible = true
	queue_redraw()

func andar(n: int) -> void:
	i = posmod(i + n, opcoes.size())
	queue_redraw()

func confirmar() -> void:
	visible = false
	_feito.call(i)

## Muitas opcoes: uma linha para cada, com o detalhe a direita.
func _baixa() -> bool:
	return opcoes.size() > 7 and not capa

func _caixa(k: int) -> Rect2:
	if _baixa():
		return Rect2(size.x / 2 - 330, size.y / 2 - opcoes.size() * 25.0 + 24 + k * 50.0, 660, 43)
	if explica != "" and not digitando:              # um texto em cima e a volta embaixo
		return Rect2(size.x / 2 - 200, size.y - 120, 400, 66)
	var alto := 84.0
	var y := size.y / 2 - opcoes.size() * alto / 2 + 30
	if capa:                       # a esquerda, com a imagem livre a direita
		return Rect2(70, y + k * (alto - 8) + 40, minf(760, size.x - 140) if fecha else 600.0, alto - 18)
	return Rect2(size.x / 2 - 380, y + k * alto, 760, alto - 10)

func rato(p: Vector2, clicou: bool) -> void:
	for k in opcoes.size():
		if _caixa(k).has_point(p):
			if i != k:
				i = k
				queue_redraw()
			if clicou:
				confirmar()
			return

func _draw() -> void:
	var f := ThemeDB.fallback_font
	if capa:
		var esc := maxf(size.x / capa.get_width(), size.y / capa.get_height())
		var t := capa.get_size() * esc
		draw_texture_rect(capa, Rect2(size - t, t), false)
		var escuro := Color(0.01, 0.015, 0.015, 0.94)
		var ate := size.x * (1.0 if fecha else 0.8)
		draw_polygon([Vector2.ZERO, Vector2(ate, 0), Vector2(ate, size.y), Vector2(0, size.y)], [escuro, Color(escuro, 0.0 if not fecha else 0.6), Color(escuro, 0.0 if not fecha else 0.6), escuro])
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.03, 0.88))
	if digitando:
		var r := _linha()
		var alinha := HORIZONTAL_ALIGNMENT_LEFT if capa else HORIZONTAL_ALIGNMENT_CENTER
		var x := 70.0 if capa else 0.0
		draw_string(f, Vector2(x, r.position.y - 62), titulo, alinha, size.x, 32, Color(0.92, 0.90, 0.82))
		draw_string(f, Vector2(x, r.position.y - 26), explica, alinha, size.x, 16, Color(0.92, 0.90, 0.82, 0.75))
		draw_string(f, Vector2(x, r.end.y + 34), tr("Enter confirma    Esc volta"), alinha, size.x, 15, Color(0.92, 0.90, 0.82, 0.6))
		return
	var topo := _caixa(0).position.y
	if explica != "":
		draw_string(f, Vector2(0, 96), titulo, HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color(0.92, 0.90, 0.82))
		draw_multiline_string(f, Vector2(size.x / 2 - 480, 160), explica, HORIZONTAL_ALIGNMENT_CENTER, 960, 20, -1, Color(0.92, 0.90, 0.82, 0.9))
		topo = -200.0
	if nota != "":
		draw_string(f, Vector2(0, size.y - 18), nota, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(0.95, 0.72, 0.36))
	if capa:
		draw_string(f, Vector2(70, topo - 34), titulo, HORIZONTAL_ALIGNMENT_LEFT, size.x, 54 if not fecha else 32, Color(0.92, 0.90, 0.82))
	else:
		draw_string(f, Vector2(0, topo - 34), titulo, HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color(0.92, 0.90, 0.82))
	for k in opcoes.size():
		var r := _caixa(k)
		draw_rect(r, Color(0.55, 0.14, 0.09, 0.55) if k == i else Color(0.10, 0.12, 0.12, 0.8))
		draw_rect(r, Color(0.95, 0.72, 0.36, 0.9 if k == i else 0.2), false, 1.5)
		if _baixa():
			draw_string(f, r.position + Vector2(18, 29), opcoes[k][0], HORIZONTAL_ALIGNMENT_LEFT, 330, 20, Color(0.95, 0.93, 0.86))
			draw_string(f, r.position + Vector2(350, 28), opcoes[k][1], HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 368, 16, Color(0.95, 0.80, 0.52, 0.85))
			continue
		draw_string(f, r.position + Vector2(20, 31), opcoes[k][0], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, 22, Color(0.95, 0.93, 0.86))
		draw_string(f, r.position + Vector2(20, 57), opcoes[k][1], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, 15, Color(0.95, 0.93, 0.86, 0.7))
	if explica == "":
		draw_string(f, Vector2(70 if capa else 0, _caixa(opcoes.size()).position.y + 24), Idioma.t("{W} / {S} escolhe    Enter confirma    Esc volta") if fecha else Idioma.t("{W} / {S} escolhe    Enter confirma"), HORIZONTAL_ALIGNMENT_LEFT if capa else HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(0.92, 0.90, 0.82, 0.6))
