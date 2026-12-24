class_name Escolha
extends Control
## Uma lista para escolher: dificuldade, onde salvar, qual jogo abrir. Teclado ou mouse.

var titulo := ""
var opcoes: Array = []          # [nome, descricao], ja traduzidos
var i := 0
var fecha := true               # Esc desiste
var _feito := Callable()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func abrir(t: String, o: Array, atual: int, feito: Callable, pode_fechar := true) -> void:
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

func _caixa(k: int) -> Rect2:
	var alto := 84.0
	var y := size.y / 2 - opcoes.size() * alto / 2 + 30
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
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.03, 0.88))
	var topo := _caixa(0).position.y
	draw_string(f, Vector2(0, topo - 34), titulo, HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color(0.92, 0.90, 0.82))
	for k in opcoes.size():
		var r := _caixa(k)
		draw_rect(r, Color(0.55, 0.14, 0.09, 0.55) if k == i else Color(0.10, 0.12, 0.12, 0.8))
		draw_rect(r, Color(0.95, 0.72, 0.36, 0.9 if k == i else 0.2), false, 1.5)
		draw_string(f, r.position + Vector2(20, 31), opcoes[k][0], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, 22, Color(0.95, 0.93, 0.86))
		draw_string(f, r.position + Vector2(20, 57), opcoes[k][1], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, 15, Color(0.95, 0.93, 0.86, 0.7))
	draw_string(f, Vector2(0, _caixa(opcoes.size()).position.y + 24), Idioma.t("{W} / {S} escolhe    Enter confirma    Esc volta") if fecha else Idioma.t("{W} / {S} escolhe    Enter confirma"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(0.92, 0.90, 0.82, 0.6))
