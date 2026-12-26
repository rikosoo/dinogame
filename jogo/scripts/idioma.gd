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

## O nome que o jogador escolheu, no lugar de Davi. Vazio: Davi.
var nome := ""
var _proprias: Array[Translation] = []
var _de_fabrica := {}

func nomear(n: String) -> void:
	n = limpo(n)
	if n == nome:
		return
	nome = n
	for t_ in _proprias:
		TranslationServer.remove_translation(t_)
	_proprias.clear()
	for q: String in NOMES:
		if not _de_fabrica.has(q):
			_de_fabrica[q] = load("res://textos/idiomas.%s.translation" % q)
		if nome == "":
			continue
		var nova := Translation.new()
		nova.locale = q
		for k: String in Nomeados.CHAVES:
			nova.add_message(k, String(_de_fabrica[q].get_message(k)).replace("Davi", nome).replace("DAVI", nome.to_upper()))
		_proprias.append(nova)
	for t_: Translation in _de_fabrica.values():                  # a primeira da lista e a que vale
		TranslationServer.remove_translation(t_)
	for t_: Translation in _proprias + _de_fabrica.values():
		TranslationServer.add_translation(t_)
	mudou.emit()

## So letras, numeros, espaco, hifen e apostrofo: o resto confundiria as frases.
static func limpo(n: String) -> String:
	var r := ""
	for c in n.strip_edges():
		if c in " -'" or c.to_upper() != c.to_lower() or c.is_valid_int():
			r += c
	r = r.left(14).strip_edges()
	return "" if r.to_lower() == "davi" else r

func proximo() -> void:
	var l := NOMES.keys()
	usar(l[(l.find(atual) + 1) % l.size()])

## Traduz e poe o nome certo das teclas. Texto ja traduzido passa sem mudar.
func t(texto: String) -> String:
	return tr(texto).format(_letras) if texto != "" else ""
