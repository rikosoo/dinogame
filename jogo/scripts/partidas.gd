class_name Partidas
extends RefCounted
## Tres jogos guardados a parte do automatico: um nunca apaga o outro sem o jogador escolher.

const QUANTAS := 3
static var pasta := "user://"

static func _arquivo(n: int) -> String:
	return pasta + "jogo_%d.sav" % (n + 1)

static func ler(n: int) -> Dictionary:
	var f := FileAccess.open(_arquivo(n), FileAccess.READ)
	var v: Variant = f.get_var() if f and f.get_length() > 4 else null
	return v if v is Dictionary and v.has("missoes") else {}

static func gravar(n: int, lugar: String) -> bool:
	var d := Time.get_datetime_dict_from_system()
	var f := FileAccess.open(_arquivo(n), FileAccess.WRITE)
	if not f:
		return false
	f.store_var({"missoes": Missoes.dados(), "caderno": Caderno.visto.duplicate(), "nivel": Nivel.atual, "lugar": lugar, "pc": Missoes.porcento(),
		"quando": "%02d/%02d  %02d:%02d" % [d.day, d.month, d.hour, d.minute]})
	return true

static func abrir(n: int) -> bool:
	var v := ler(n)
	if v.is_empty():
		return false
	Missoes.zerar()
	Missoes.aplicar(v.missoes)
	Missoes.salvar()
	for e in v.caderno:
		if Caderno.visto.has(e):
			Caderno.visto[e] = v.caderno[e]
	Caderno.salvar()
	Nivel.usar(v.nivel)
	return true

## Uma linha para a lista: [nome, descricao].
static func linha(n: int) -> Array:
	var v := ler(n)
	var nome := TranslationServer.translate("Jogo %d") % (n + 1)
	if v.is_empty():
		return [nome, str(TranslationServer.translate("vazio"))]
	return [nome, "%s    %d%%    %s    %s" % [TranslationServer.translate(v.lugar), v.pc, TranslationServer.translate(Nivel.NOMES[v.nivel]), v.quando]]
