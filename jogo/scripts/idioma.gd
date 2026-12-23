extends Node
## Portugues, ingles, frances e espanhol. Os textos ficam em textos/idiomas.csv; a chave e a frase em portugues.
## Comeca no idioma do sistema e guarda a escolha.

signal mudou

const ARQUIVO := "user://opcoes.cfg"
const NOMES := {"pt": "Português", "en": "English", "fr": "Français", "es": "Español"}

var atual := "pt"
var _letras := {}              # a tecla fisica muda de nome: num teclado frances, WASD e ZQSD

func _ready() -> void:
	for t: Key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q]:
		var local := KEY_NONE if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_keycode_from_physical(t)
		_letras[OS.get_keycode_string(t)] = OS.get_keycode_string(local if local != KEY_NONE else t)
	var c := ConfigFile.new()
	c.load(ARQUIVO)
	var q: String = c.get_value("jogo", "idioma", OS.get_locale_language())
	usar(q if q in NOMES else "en", false)

func usar(q: String, salvar := true) -> void:
	atual = q
	TranslationServer.set_locale(q)
	if salvar:
		var c := ConfigFile.new()
		c.load(ARQUIVO)
		c.set_value("jogo", "idioma", q)
		c.save(ARQUIVO)
	mudou.emit()

func proximo() -> void:
	var l := NOMES.keys()
	usar(l[(l.find(atual) + 1) % l.size()])

## Traduz e poe o nome certo das teclas. Texto ja traduzido passa sem mudar.
func t(texto: String) -> String:
	return tr(texto).format(_letras) if texto != "" else ""
