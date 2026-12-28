class_name Trofeus
## As conquistas e as porcentagens do jogo. Tudo sai do que ja esta guardado na partida; so se guarda quais ja foram anunciadas.

## [nome, como se consegue]
const LISTA := {
	"historia": ["A Voz de Lia", "Termine a história principal."],
	"lados": ["Ninguém Para Trás", "Termine todas as secundárias."],
	"dinos": ["Caderno de Campo", "Complete a página de todos os animais."],
	"sons": ["Dono das Vozes", "Tenha todas as vozes no gravador."],
	"lugares": ["Nenhum Canto Escuro", "Descubra todos os lugares do mapa."],
	"finais": ["Três Silêncios", "Veja os três finais."],
	"fugas": ["Quem Sabe Escapa", "Aprenda a escapar dos cinco caçadores."],
	"crista": ["Crista Branca", "Leve o último ovo até o ninho."],
	"manada": ["Um Deles", "Atravesse o vale no meio da manada."],
	"platina": ["Platina", "Consiga todos os outros troféus."],
}
const LICOES := ["l_luz", "l_pedra", "l_parado", "l_agua", "l_lado"]

static func _missoes(historia: Variant) -> Array:
	return Missoes.LISTA.keys().filter(func(id: String) -> bool: return historia == null or Missoes.LISTA[id].has("historia") == historia)

## [quantos, de quantos]
static func conta(id: String) -> Array:
	match id:
		"historia": return _feitas(_missoes(true))
		"lados": return _feitas(_missoes(false))
		"todas": return _feitas(_missoes(null))
		"dinos": return [Caderno.ORDEM.filter(func(e: String) -> bool: return Caderno.nivel(e) == 3).size(), Caderno.ORDEM.size()]
		"fotos": return [Missoes.fotos.size(), Caderno.ORDEM.size()]
		"sons": return [Mochila.fitas().size(), Mochila.FITAS.size()]
		"lugares": return [Mundo.LUGARES.keys().filter(func(l: String) -> bool: return conhece(l)).size(), Mundo.LUGARES.size()]
		"finais": return [Missoes.finais.size(), Missoes.FINAIS.size()]
		"fugas": return _feitas(LICOES)
		"manada": return _feitas(["meio"])
		"crista": return _feitas(["especie"])
	var outros := LISTA.keys().filter(func(t: String) -> bool: return t != "platina")
	return [outros.filter(tem).size(), outros.size()]

static func _feitas(l: Array) -> Array:
	return [l.filter(func(id: String) -> bool: return Missoes.feita(id) or id == "silencio" and not Missoes.finais.is_empty()).size(), l.size()]

## 0 a 1, contando tambem o que esta pela metade.
static func parte(id: String) -> float:
	var l: Array
	match id:
		"historia": l = _missoes(true)
		"lados": l = _missoes(false)
		"todas": l = _missoes(null)
		"dinos":
			return Caderno.ORDEM.reduce(func(s: float, e: String) -> float: return s + Caderno.visto[e], 0.0) / Caderno.ORDEM.size()
		_:
			var c := conta(id)
			return float(c[0]) / c[1]
	var soma := 0.0
	for m: String in l:
		soma += 1.0 if m == "silencio" and not Missoes.finais.is_empty() else clampf(float(Missoes.passo[m]) / Missoes.total(m), 0, 1)
	return soma / l.size()

static func tem(id: String) -> bool:
	var c := conta(id)
	return c[0] >= c[1]

static func conhece(l: String) -> bool:
	return Missoes.lugares.has(l) or l == "posto" and Missoes.achada("posto") or l == "lago" and Missoes.passo["principal"] >= 2

## Os que ele acabou de conseguir. A platina vem por ultimo.
static func novos() -> Array:
	var l := []
	for id: String in LISTA:
		if not Missoes.trofeus.has(id) and tem(id):
			Missoes.trofeus[id] = true
			l.append(id)
	if l.size():
		Missoes.salvar()
	return l
