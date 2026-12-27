class_name Mundo
extends RefCounted
## A geografia da Floresta dos Sussurros, usada pelo terreno, pelas missoes e pelo mapa de papel.
## x cresce para leste, z cresce para sul.

const LARGO := 252.0                # meia largura do terreno (x)
const LIM := 104.0                  # meio comprimento (z)
const LAGO := Vector2(10, -27)      # centro do lago, no charco
const POSTO := Vector2(38, 31)      # centro do posto cientifico, no campo
const VILA := Vector2(-168, 46)
const CASA := Vector2(-166, 35.5)   # a casa da festa
const GIGANTE := Vector2(-172, -44)
const MIRANTE := Vector2(-92, -80)
const ESTACAO := Vector2(188, -4)
const OSSADA := Vector2(146, -71)
const MARGEM := Vector2(31, -34)    # margem leste do lago
const ACAMPAMENTO := Vector2(-112, 22)       # cacadores, fora da estrada
const NINHO := Vector2(-204, -4)
const BEBEDOURO := Vector2(92, -78)
const CAMPINA := Vector2(-83, 55)            # a familia de Triceratops, ao lado da estrada velha
const INICIO := Vector2(-70, 76.8)             # onde Davi comeca: 1 minuto andando ate o primeiro carnivoro
const LACO := Vector2(-38, -79)               # a armadilha de Iara, depois do ultimo pano vermelho
const REFUGIO := Vector2(-62, -80)
const CHARNECA := Rect2(90, -46, 78, 96)      # campo aberto a leste: territorio do T. rex
const TORRES: Array[Vector2] = [Vector2(-226, 39), Vector2(220, -52), Vector2(208, 63)]     # oeste, leste, sul
const ELIAS := Vector2(118, 72)              # o homem da floresta, ao sul da charneca
## Terreno aplainado: [centro, raio]
const PLANOS := [[VILA, 27.0], [GIGANTE, 13.0], [ESTACAO, 9.0], [OSSADA, 13.0], [MIRANTE, 4.0], [ACAMPAMENTO, 6.0], [NINHO, 4.0], [BEBEDOURO, 8.0], [REFUGIO, 5.0], [Lembrancas.CABANA, 7.0], [Lembrancas.CASA, 15.0], [Luzes.ALCAPAO, 2.6], [Iris.BARRACA, 4.4], [Gigante.DEPOSITOS[0], 3.0], [Gigante.DEPOSITOS[1], 3.0], [Gigante.DEPOSITOS[2], 3.0]]
## As duas voltas saem perto do comeco e devolvem a trilha antes da torre.
const OESTE := [Vector2(-7, 80), Vector2(-34, 85), Vector2(-66, 78), Vector2(-104, 66), Vector2(-136, 49), Vector2(-168, 46), Vector2(-190, 34), Vector2(-196, 6), Vector2(-184, -22), Vector2(-160, -36), Vector2(-128, -52), Vector2(-92, -69), Vector2(-50, -66), Vector2(-1, -61)]
const LESTE := [Vector2(-7, 80), Vector2(38, 80), Vector2(76, 68), Vector2(104, 44), Vector2(128, 20), Vector2(154, 6), Vector2(176, 6), Vector2(200, 1), Vector2(207, -22), Vector2(184, -46), Vector2(150, -53), Vector2(112, -66), Vector2(66, -62), Vector2(-1, -61)]
const LUGARES := {
	"vila": ["Vila dos Funcionários", VILA], "gigante": ["Clareira dos Cabos", GIGANTE], "mirante": ["Mirante Velho", MIRANTE],
	"estacao": ["Estação de Escuta", ESTACAO], "ossada": ["Ossada", OSSADA], "charneca": ["Charneca", Vector2(126, 6)], "posto": ["Posto 3", POSTO], "lago": ["Lago", LAGO],
	"acampamento": ["Acampamento dos Caçadores", ACAMPAMENTO], "ninho": ["Ninho", NINHO], "bebedouro": ["Bebedouro", BEBEDOURO], "campina": ["Campina dos Chifres", CAMPINA], "refugio": ["Abrigo de Iara", REFUGIO],
	"torre_o": ["Torre Oeste", TORRES[0]], "torre_l": ["Torre Leste", TORRES[1]], "torre_s": ["Torre Sul", TORRES[2]],
	"homem": ["Toca da Velha", ELIAS],
	"helena": ["Esconderijo de Helena", Cinco.ESCONDERIJO],
	"cabana": ["Cabana de Joaquim", Lembrancas.CABANA],
	"rui": ["Mata das Vozes", Vector2(179, -70)],
}

static func trilha(z: float) -> float:
	return sin(z * 0.045) * 9.0 + sin(z * 0.11 + 1.0) * 2.5

static func na_trilha(z: float) -> Vector2:
	return Vector2(trilha(z), z)

## Por onde ir a pe ate um ponto da trilha: a estrada, a placa e a trilha.
static func caminho(de: Vector2, ate: Vector2) -> PackedVector2Array:
	var l := PackedVector2Array([de])
	var z := minf(de.y, 84.0)
	if de.x < trilha(de.y) - 9 and de.y > 58:
		for i in [2, 1, 0]:
			if OESTE[i].x > de.x + 2:
				l.append(OESTE[i])
		z = 78.0
	while z - 4 > ate.y + 2:
		z -= 4
		l.append(na_trilha(z))
	l.append(ate)
	return l

## Os tres radios da trilha principal: cada etapa da historia termina em um deles.
const RADIOS := [[49.2, -2.8], [-13.6, 2.7], [-53.4, 2.6]]

static func radio(i: int) -> Vector2:
	return Vector2(trilha(RADIOS[i][0]) + RADIOS[i][1], RADIOS[i][0])

## O pedaco de uma linha entre quem anda e onde ele tem que chegar.
static func trecho(p: Vector2, linha: Array, ate: Vector2) -> PackedVector2Array:
	var pega := func(q: Vector2) -> int:
		var k := 0
		var menor := INF
		for i in linha.size() - 1:
			var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q, linha[i], linha[i + 1]))
			if d < menor:
				menor = d
				k = i
		return k
	var l := PackedVector2Array([p])
	for i in range(pega.call(p) + 1, pega.call(ate) + 1):
		l.append(linha[i])
	l.append(ate)
	return l

static func torre() -> Vector2:
	return Vector2(trilha(-84.0) + 5.0, -84)

## Distancia ate a estrada de terra mais proxima; longe de todas devolve 99.
static func da_estrada(x: float, z: float) -> float:
	var melhor := 99.0
	var p := Vector2(x + sin(z * 0.21) * 0.9, z + sin(x * 0.17) * 1.3)
	for via: Array in [OESTE, LESTE]:
		for i in via.size() - 1:
			var a: Vector2 = via[i]
			var b: Vector2 = via[i + 1]
			if p.x < minf(a.x, b.x) - 5 or p.x > maxf(a.x, b.x) + 5 or p.y < minf(a.y, b.y) - 5 or p.y > maxf(a.y, b.y) + 5:
				continue
			melhor = minf(melhor, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return melhor
