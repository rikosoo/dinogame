class_name Viagem
extends RefCounted
## Para onde ja da para voltar: os lugares do mundo, os pontos de cada um e ate onde a historia chegou.

const NOMES := ["Floresta dos Sussurros", "Vale dos Gigantes", "", "", "", "Aldeia do Rio", "A Cerca", "A Estrada Reta", "Cidade Abandonada", "O Centro", "Central Telefônica", "A Sirene", "Pântano dos Esquecidos", "O Laboratório Submerso", "A Porta de Dentro", "Acima das Nuvens", "De Onde Vem a Voz", "O Abrigo de Lia", "Três Cartões", "A Voz de Davi", "A Travessia", "Silêncio", "O Abrigo de Lia", "Antes do Silêncio", "Não Apague as Luzes", "A Última Migração", "Escola do Vale", "A Estrada Velha", "A Garganta", "O Pátio da Cerca", "Estação do Morro", "O Vale das Fendas", "A Passagem da Manada", "Centro de Visitantes", "Última Maré", "Galeria 4", "A Mata em Chamas", "O Lago Gelado", "O Vale da Brigada", "A Ilha do Leste", "A Noite Mais Longa", "Casa de Força"]
const ORDEM := [0, 1, 5, 7, 8, 23, 9, 10, 11, 33, 34, 12, 13, 14, 35, 41, 15, 16, 17, 36, 18, 19, 21, 22]          # do comeco ao fim
const PAGINAS := [0, 5, 7, 8, 9, 11, 12, 15, 16, 17]                  # os lugares abertos, que tem folha no mapa
## A missao que leva a cada cena: achada, ele ja esteve la.
const MISSAO := {7: "estrada", 8: "mesa", 9: "avenida", 11: "sirene", 12: "pantano", 15: "nuvens", 16: "antenas", 17: "abrigo"}

static func chegou(c: int) -> bool:
	if c == 0:
		return Missoes.feita("cerca") or Missoes.passo["principal"] > 0
	if c == 5:
		return Missoes.feita("amanhecer")
	return Missoes.achada(MISSAO[c])

static func paginas() -> Array:
	return PAGINAS.filter(chegou)

## A cena onde a historia espera por ele.
static func fronteira() -> int:
	if Missoes.feita("voz"):
		return 22 if Missoes.passo["silencio"] == Epilogo.ULTIMO else 21
	if Missoes.feita("sirene") and not Missoes.feita("refeitorio"):      # tambem para quem ja tinha passado, numa partida antiga
		return 33
	if Missoes.feita("refeitorio") and not Missoes.feita("navio"):
		return 34
	if Missoes.feita("dentro") and not Missoes.feita("cheia"):
		return 35
	if Missoes.feita("cheia") and not Missoes.feita("represa"):
		return 41
	if Missoes.feita("abrigo") and not Missoes.feita("extincao"):
		return 36
	for q: Array in [["cartoes", 19], ["abrigo", 18], ["antenas", 17], ["nuvens", 16], ["represa", 15], ["submerso", 14], ["pantano", 13], ["navio", 12], ["avisou", 11], ["avenida", 10], ["mesa", 9], ["estrada", 8]]:
		if Missoes.feita(q[0]):
			return q[1]
	if Missoes.feita("caio"):
		return 7
	return 5 if Missoes.feita("amanhecer") else 1 if Missoes.feita("principal") else 0

## [nome, ponto] do que ele ja visitou no lugar. O ponto e onde ele aparece.
static func pontos(c: int) -> Array:
	var l := []
	if Bonde.ONDE.has(c):
		l.append(["Estação do bondinho", Bonde.porta(c)])
	match c:
		0:
			l.append(["Começo da trilha", Mundo.INICIO])
			for id: String in Lugares.ABRIGOS:
				if Missoes.lugares.has(id):
					l.append([Mundo.LUGARES[id][0], Lugares.ABRIGOS[id]])
		5:
			if Missoes.lugares.has("aldeia"):
				l.append(["Dentro da aldeia", Aldeia.CENTRO + Vector2(0, Aldeia.RAIO - 5)])
		7:
			if Missoes.feita("estrada"):
				l.append(["Portão", Planicie.PORTAO + Vector2(0, 7)])
			if Missoes.passo["vento"] > 2:
				l.append(["Posto do tempo", Vento.SEGURO])
			if Missoes.passo["pingo"] >= 0:
				l.append(["Pátio de carga", Patio.ENTRADA])
		8:
			if Missoes.feita("mesa"):
				l.append(["Praça", Vector2(15, 20)])
		11: l.append(["Começo da rua", Sirene.COMECO])
	return l + Paradas.pontos(c)

## A folha de um lugar onde ele nao esta agora.
static func folha(c: int) -> Dictionary:
	return Folhas.DADOS.get(c, {})
