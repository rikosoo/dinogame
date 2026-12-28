extends Node
## Cria os controles. Usa a posicao fisica da tecla, entao WASD funciona em qualquer teclado.

const TECLAS := {
	"frente": [KEY_W, KEY_UP], "tras": [KEY_S, KEY_DOWN], "esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
	"correr": [KEY_SHIFT], "agachar": [KEY_CTRL], "abaixar": [KEY_C], "saltar": [KEY_SPACE], "camera": [KEY_V], "lanterna": [KEY_F],
	"pegar": [KEY_E], "gravar": [KEY_G], "fita": [KEY_R], "manivela": [KEY_T], "caderno": [KEY_TAB],
	"item1": [KEY_1], "item2": [KEY_2], "item3": [KEY_3], "item4": [KEY_4],
	"depurar": [KEY_F1], "trocar_cena": [KEY_F2], "qualidade": [KEY_F3], "filmar": [KEY_F9], "tela_cheia": [KEY_F11], "idioma": [KEY_L], "pausa": [KEY_ESCAPE], "reiniciar": [KEY_R], "sair": [KEY_Q], "treino": [KEY_N], "mapa": [KEY_M], "apagar": [KEY_DELETE], "inicio": [KEY_I], "dificuldade": [KEY_J], "partidas": [KEY_B], "salvar": [KEY_K], "confirmar": [KEY_ENTER, KEY_KP_ENTER],
}
const MOUSE := {"usar": MOUSE_BUTTON_LEFT, "binoculo": MOUSE_BUTTON_RIGHT, "item_menos": MOUSE_BUTTON_WHEEL_UP, "item_mais": MOUSE_BUTTON_WHEEL_DOWN}

func _enter_tree() -> void:
	for acao in TECLAS:
		InputMap.add_action(acao)
		for t in TECLAS[acao]:
			var e := InputEventKey.new()
			e.physical_keycode = t
			InputMap.action_add_event(acao, e)
	for acao in MOUSE:
		InputMap.add_action(acao)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE[acao]
		InputMap.action_add_event(acao, e)
