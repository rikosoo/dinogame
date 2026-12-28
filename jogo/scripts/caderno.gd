extends Node
## Caderno de campo: observar um animal preenche a pagina dele com informacao que ajuda a sobreviver.
## Fica salvo entre partidas.

signal aprendeu(texto: String)

const ARQUIVO := "user://caderno.json"
const NIVEIS := [0.25, 0.6, 1.0]
const ORDEM := ["deinonychus", "trex", "spinosaurus", "quetzalcoatlus", "carnotaurus", "dilophosaurus", "brachiosaurus", "triceratops", "parasaurolophus", "stegosaurus", "ankylosaurus", "pachycephalosaurus", "compsognathus", "cryolophosaurus", "nanuqsaurus", "leaellynasaura", "sanajeh"]
const PAGINAS := {
	"deinonychus": ["Deinonychus", "Vivem em trio. Um se mostra enquanto os outros dão a volta.", "Assobiam para combinar o ataque e rosnam antes do bote. Recuam de quem para e encara. Correr só os anima.", "A luz e o fogo os afastam. Nunca saem da mata: o campo aberto é do T. rex. Fogem do rugido dele, mesmo gravado."],
	"trex": ["Tyrannosaurus rex", "Dono do campo aberto. Anda devagar, para e cheira o ar. Os insetos se calam quando ele chega.", "Percebe movimento, barulho, luz e sangue. Ruge antes de perseguir.", ""],
	"spinosaurus": ["Spinosaurus", "Mora no lago do charco. Nada com só a vela de fora e quase não enxerga em terra.", "Sente a água se mexer. Ergue-se e brame antes de atacar, mas não sai da água.", "Quem anda agachado quase não faz onda. Uma pedra na água o leva para longe."],
	"quetzalcoatlus": ["Quetzalcoatlus", "Mais alto que uma girafa. Caça andando, imóvel entre os troncos.", "Estala o bico antes de atacar. Quem se abaixa deixa de parecer uma presa.", "Uma pedra certeira basta para ele ir embora."],
	"brachiosaurus": ["Brachiosaurus", "Andam em manada ao longo do rio, com os filhotes no meio.", "Não atacam, mas não fique embaixo deles: não olham onde pisam.", "Os filhotes são curiosos e só chegam perto de quem fica parado. Se um se assusta, a mãe entra no meio."],
	"triceratops": ["Triceratops", "Pasta em família, longe do rio. Enxerga mal: de longe, só reage a barulho.", "Balança os chifres e se põe na frente do filhote. É um aviso: recue devagar. Quem corre ou insiste leva a investida.", "É pesado e quase não faz curva: saia de lado, ou ponha uma árvore no meio. O fogo o faz recuar."],
	"carnotaurus": ["Carnotaurus", "Anda sozinho, longe da trilha. Os chifres curtos e os braços minúsculos não enganam: é rápido.", "Urra e investe em linha reta, mais depressa do que você corre.", "Quase não faz curva: espere e saia de lado. Cansa logo. Foge do fogo e do rugido do T. rex."],
	"dilophosaurus": ["Dilophosaurus", "Anda em dupla, de noite. As duas cristas aparecem antes do corpo.", "Chia antes de atacar. É cauteloso e prefere quem está de costas ou no escuro.", "Não suporta luz: a lanterna nos olhos o põe para correr. O urro do Carnotauro também."],
	"parasaurolophus": ["Parasaurolophus", "Pasta em manada, no campo e na charneca. A crista é oca e soa como um trombone.", "Quando a manada para de comer e olha para um lado, há um carnívoro ali. Ela foge para o lado seguro.", "Atende ao próprio chamado gravado. Foge de quem corre, mas deixa chegar perto quem anda."],
	"stegosaurus": ["Stegosaurus", "Lento, quase sempre em dupla. As placas mudam de cor quando ele se irrita.", "Não ataca, mas a cauda tem quatro espinhos. Se ele a balançar, afaste-se.", "Os carnívoros pensam duas vezes antes de chegar perto dele."],
	"ankylosaurus": ["Ankylosaurus", "Um tanque baixo, coberto de osso. Come o que alcança do chão.", "A clava na ponta da cauda quebra ossos. Ele avisa uma vez.", "Enxerga mal e ouve mal: dá para passar a poucos passos, se você não parar atrás dele."],
	"pachycephalosaurus": ["Pachycephalosaurus", "O topo do crânio é osso maciço, da grossura de um punho. Vive em grupos pequenos, na mata.", "Os machos disputam a cabeçadas. O estalo se ouve de longe, e eles não olham para mais nada.", "Abaixa a cabeça antes de investir e só corre em linha reta. Se bater num tronco, fica tonto."],
	"compsognathus": ["Compsognathus", "Do tamanho de uma galinha, sempre em bando. Mora nas casas vazias da cidade.", "Não morde, mas grita quando alguém corre perto. O grito chama o T. rex.", "Rouba tudo o que brilha e larga na hora por comida. Ande devagar: ele só dá licença."],
	"cryolophosaurus": ["Cryolophosaurus", "Mora no frio, no alto do planalto. Penugem branca e uma crista vermelha atravessada na testa, como um leque aberto.", "Na nevasca ele quase não enxerga: caça de cabeça baixa, de pegada em pegada, até alcançar quem as deixou.", "Gelo escuro não guarda pegada, e não aguenta o peso dele. Quem atravessa depressa faz com que ele caia na água."],
	"nanuqsaurus": ["Nanuqsaurus", "Um tiranossauro pequeno, coberto de penugem, dos lugares onde a noite dura meses.", "Caça com a luz do céu. Quando a aurora acende, ele enxerga longe. Quando ela apaga, ele para e espera.", "Ande no escuro e pare na luz. No capim, abaixado, ele não encontra ninguém."],
	"leaellynasaura": ["Leaellynasaura", "Pequena, de cauda três vezes maior que o corpo. Os olhos enormes brilham no escuro.", "O bando inteiro olha para o mesmo lado quando um caçador se mexe. É a melhor bússola da mata.", "Quem corre a espanta. Quem anda devagar pode ir atrás dela: ela conhece o caminho sem luz."],
	"sanajeh": ["Sanajeh indicus", "Não é um dinossauro. É uma cobra do mesmo tempo, de três metros e meio, sempre perto da água.", "Já foi achada enrolada em volta de ovos, dentro de um ninho. Esperava eles abrirem.", "Ergue a cabeça e silva antes de tudo. Dê dois passos para trás: ela prefere a água a você."],
}

## Come, tamanho, peso, perigo (0 a 3). Medidas aproximadas dos animais reais.
const FICHA := {
	"deinonychus": ["Carnívoro: caça em grupo", "3,4 m de comprimento", "75 kg", 2],
	"trex": ["Carnívoro: grandes herbívoros", "12 m de comprimento", "8 toneladas", 3],
	"spinosaurus": ["Carnívoro: peixes e o que cair na água", "14 m de comprimento", "7 toneladas", 3],
	"quetzalcoatlus": ["Carnívoro: animais pequenos", "5 m de altura, 10 m de asa a asa", "200 kg", 1],
	"brachiosaurus": ["Herbívoro: folhas do alto das árvores", "22 m de comprimento", "40 toneladas", 0],
	"triceratops": ["Herbívoro: plantas baixas", "8,5 m de comprimento", "7 toneladas", 2],
	"carnotaurus": ["Carnívoro: o que conseguir alcançar", "8 m de comprimento", "1,5 tonelada", 3],
	"dilophosaurus": ["Carnívoro: animais pequenos", "6 m de comprimento", "400 kg", 2],
	"parasaurolophus": ["Herbívoro: folhas, galhos e capim", "9,5 m de comprimento", "2,5 toneladas", 0],
	"stegosaurus": ["Herbívoro: samambaias e musgos", "9 m de comprimento", "5 toneladas", 1],
	"ankylosaurus": ["Herbívoro: plantas rasteiras", "7 m de comprimento", "6 toneladas", 1],
	"pachycephalosaurus": ["Herbívoro: folhas, frutos e sementes", "4,5 m de comprimento", "450 kg", 1],
	"compsognathus": ["Carnívoro: insetos, lagartos e restos", "1 m de comprimento", "3 kg", 0],
	"cryolophosaurus": ["Carnívoro: rebanhos na neve", "6,5 m de comprimento", "460 kg", 2],
	"nanuqsaurus": ["Carnívoro: o que a aurora mostrar", "6 m de comprimento", "900 kg", 3],
	"leaellynasaura": ["Herbívoro: samambaias e brotos", "2 a 3 m, quase tudo cauda", "20 kg", 0],
	"sanajeh": ["Carnívoro: filhotes e ovos", "3,5 m de comprimento", "20 kg", 0],
}

## Como escapar de cada um. Aparece ja na primeira observacao: saber fugir nao pode depender de completar a pagina.
const FRACO := {
	"deinonychus": "Encare com a lanterna acesa. Nunca corra.",
	"trex": "Esconda-se entre as árvores, ou agache no capim, parado.",
	"spinosaurus": "Saia da água, ou jogue uma pedra longe dentro dela.",
	"quetzalcoatlus": "Abaixe-se: ele passa direto. Uma pedrada o manda embora.",
	"carnotaurus": "Espere ele chegar perto e saia de lado. Uma pedrada o atordoa.",
	"dilophosaurus": "Luz nos olhos dele, ou uma pedrada: ele foge.",
	"brachiosaurus": "Não é uma ameaça. Só não fique embaixo dele.",
	"triceratops": "Recue devagar. Se ele investir, saia de lado ou acenda um sinalizador.",
	"parasaurolophus": "Não ataca. Fique de olho nele: ele vê o perigo antes de você.",
	"stegosaurus": "Não chegue por trás. Se a cauda balançar, afaste-se.",
	"ankylosaurus": "Quando a cauda subir, saia de lado. Ele é lento.",
	"pachycephalosaurus": "Dê espaço. Se ele abaixar a cabeça, saia de lado.",
	"compsognathus": "Ande devagar perto dele. Ofereça comida.",
	"cryolophosaurus": "Pise no gelo escuro: a trilha acaba, e ele não aguenta em cima.",
	"nanuqsaurus": "Ande com o céu apagado. Com o céu aceso, abaixe-se no capim.",
	"leaellynasaura": "Não ataca. Olhe para onde ela olha.",
	"sanajeh": "Quando ela silvar, recue dois passos.",
}

## O que a voz dele faz quando sai do gravador.
const SOM := {
	"trex": "Gravado, espanta quase todos: manadas, chifres e os outros carnívoros.",
	"carnotaurus": "Gravado, espanta as manadas, os chifres e o Dilofossauro.",
	"deinonychus": "Gravado, espanta as manadas.",
	"dilophosaurus": "Gravado, espanta as manadas.",
	"spinosaurus": "Gravado, espanta as manadas.",
	"parasaurolophus": "Gravado, chama a própria manada.",
	"stegosaurus": "Gravado, chama a própria manada.",
	"ankylosaurus": "Gravado, chama a própria manada.",
	"brachiosaurus": "Gravado, acalma e guia os filhotes.",
	"quetzalcoatlus": "O bico gravado não assusta ninguém.",
	"pachycephalosaurus": "Gravado, faz os machos procurarem briga entre eles.",
	"compsognathus": "O grito gravado atrai o T. rex.",
	"cryolophosaurus": "Gravado, espanta as manadas.",
	"triceratops": "Teme o fogo e o rugido do T. rex, mesmo gravado.",
	"nanuqsaurus": "Gravado, espanta as manadas.",
	"leaellynasaura": "Gravado, chama o próprio bando.",
	"sanajeh": "O silvo gravado não assusta ninguém.",
}

var visto := {}
var gravar := true               # a demo nao mexe no caderno de ninguem

func _ready() -> void:
	var f := FileAccess.open(ARQUIVO, FileAccess.READ)
	var v: Variant = JSON.parse_string(f.get_as_text()) if f else null
	for e in PAGINAS:
		visto[e] = clampf(float(v.get(e, 0.0)), 0, 1) if v is Dictionary else 0.0

func zerar() -> void:
	for e in PAGINAS:
		visto[e] = 0.0
	salvar()

func nivel(e: String) -> int:
	return NIVEIS.filter(func(n: float) -> bool: return visto[e] >= n - 0.0001).size()

func observar(e: String, quanto: float) -> void:
	var antes := nivel(e)
	visto[e] = minf(1.0, visto[e] + quanto)
	if nivel(e) > antes:
		aprendeu.emit(tr("Caderno: %s — página completa    [Tab]" if nivel(e) == 3 else "Caderno: %s    [Tab]") % PAGINAS[e][0])
		salvar()

func texto(e: String, n: int) -> String:
	if e == "trex" and n == 3:       # os numeros vem dos dados reais do animal
		var d: Especie = load("res://dados/trex.tres")
		return tr("Vê alguém em pé a %d m; agachado no capim, só a %d m. Cansa depois de %d s de perseguição e não passa entre as árvores. Vai atrás de fogo e de barulho longe de você.") % [d.visao, d.visao * 0.45 * 0.35, d.folego]
	return tr(PAGINAS[e][n])

func salvar() -> void:
	if not gravar:
		return
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(visto))
