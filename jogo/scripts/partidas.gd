class_name Partidas
extends RefCounted
## Tres jogos guardados a parte do automatico: um nunca apaga o outro sem o jogador escolher.
## Quando um jogo novo ou aberto toma o lugar do automatico, o que estava em curso fica guardado em ANTES.

const QUANTAS := 3
const ANTES := 3
static var pasta := "user://"

static func _arquivo(n: int) -> String:
	return pasta + ("jogo_antes.sav" if n == ANTES else "jogo_%d.sav" % (n + 1))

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

## Guarda o automatico em curso, a menos que ele ja esteja igual em algum dos jogos salvos.
static func guardar_antes(lugar: String) -> void:
	var agora := _resumo(Missoes.dados())
	for n in QUANTAS + 1:
		var v := ler(n)
		if not v.is_empty() and _resumo(v.missoes) == agora:
			return
	gravar(ANTES, lugar)

## O que faz dois jogos serem o mesmo: as tarefas, o ponto seguro e a mochila.
static func _resumo(m: Dictionary) -> String:
	var p: Dictionary = m.get("partida", {})
	return var_to_str([m.get("passo"), p.get("cena"), p.get("seguro"), p.get("abrigo"), p.get("mochila")])

## em_curso: onde estava o automatico; vazio se nao havia nenhum.
static func abrir(n: int, em_curso := "") -> bool:
	var v := ler(n)
	if v.is_empty():
		return false
	if em_curso != "":
		guardar_antes(em_curso)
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
	var nome := str(TranslationServer.translate("Automático anterior")) if n == ANTES else str(TranslationServer.translate("Jogo %d") % (n + 1))
	if v.is_empty():
		return [nome, str(TranslationServer.translate("vazio"))]
	return [nome, "%s    %d%%    %s    %s" % [TranslationServer.translate(v.lugar), v.pc, TranslationServer.translate(Nivel.NOMES[v.nivel]), v.quando]]
