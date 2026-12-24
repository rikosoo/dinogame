extends Node
## Caderno de campo: observar um animal preenche a pagina dele com informacao que ajuda a sobreviver.
## Fica salvo entre partidas.

signal aprendeu(texto: String)

const ARQUIVO := "user://caderno.json"
const NIVEIS := [0.25, 0.6, 1.0]
const ORDEM := ["deinonychus", "trex", "spinosaurus", "quetzalcoatlus", "brachiosaurus", "triceratops"]
const PAGINAS := {
	"deinonychus": ["Deinonychus", "Vivem em trio. Um se mostra enquanto os outros dão a volta.", "Assobiam para combinar o ataque e rosnam antes do bote. Recuam de quem para e encara. Correr só os anima.", "A luz e o fogo os afastam. Nunca saem da mata: o campo aberto é do T. rex. Fogem do rugido dele, mesmo gravado."],
	"trex": ["Tyrannosaurus rex", "Dono do campo aberto. Anda devagar, para e cheira o ar. Os insetos se calam quando ele chega.", "Percebe movimento, barulho, luz e sangue. Ruge antes de perseguir.", ""],
	"spinosaurus": ["Spinosaurus", "Mora no lago do charco. Nada com só a vela de fora e quase não enxerga em terra.", "Sente a água se mexer. Ergue-se e brame antes de atacar, mas não sai da água.", "Quem anda agachado quase não faz onda. Uma pedra na água o leva para longe."],
	"quetzalcoatlus": ["Quetzalcoatlus", "Mais alto que uma girafa. Caça andando, imóvel entre os troncos.", "Estala o bico antes de atacar. Quem se abaixa deixa de parecer uma presa.", "Uma pedra certeira basta para ele ir embora."],
	"brachiosaurus": ["Brachiosaurus", "Andam em manada ao longo do rio, com os filhotes no meio.", "Não atacam, mas não fique embaixo deles: não olham onde pisam.", "Os filhotes são curiosos e só chegam perto de quem fica parado. Se um se assusta, a mãe entra no meio."],
	"triceratops": ["Triceratops", "Pasta em família, longe do rio. Enxerga mal: de longe, só reage a barulho.", "Balança os chifres e se põe na frente do filhote. É um aviso: recue devagar. Quem corre ou insiste leva a investida.", "É pesado e quase não faz curva: saia de lado, ou ponha uma árvore no meio. O fogo o faz recuar."],
}

## Come, tamanho, peso, perigo (0 a 3). Medidas aproximadas dos animais reais.
const FICHA := {
	"deinonychus": ["Carnívoro: caça em grupo", "3,4 m de comprimento", "75 kg", 2],
	"trex": ["Carnívoro: grandes herbívoros", "12 m de comprimento", "8 toneladas", 3],
	"spinosaurus": ["Carnívoro: peixes e o que cair na água", "14 m de comprimento", "7 toneladas", 3],
	"quetzalcoatlus": ["Carnívoro: animais pequenos", "5 m de altura, 10 m de asa a asa", "200 kg", 1],
	"brachiosaurus": ["Herbívoro: folhas do alto das árvores", "22 m de comprimento", "40 toneladas", 0],
	"triceratops": ["Herbívoro: plantas baixas", "8,5 m de comprimento", "7 toneladas", 2],
}

var visto := {}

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
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(visto))
