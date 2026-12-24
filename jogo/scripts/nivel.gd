extends Node
## Dificuldade: o quanto os animais percebem, correm e machucam, e quanta ajuda aparece na tela.

const ARQUIVO := "user://opcoes.cfg"
const NOMES := ["Passeio", "Explorador", "Sobrevivente", "Selvagem"]
const DESCRICAO := ["Nenhum animal ataca. Para andar, ver os dinossauros e seguir a história.",
	"Eles atacam, mas avisam e percebem menos. Uma mordida nunca mata de primeira.",
	"O jogo como foi pensado. O T. rex mata com uma mordida.",
	"Animais mais atentos e rápidos. Nenhuma dica, nenhuma marca: só os seus olhos e ouvidos."]

var atual := 1
var escolhido := false

func _ready() -> void:
	var c := ConfigFile.new()
	c.load(ARQUIVO)
	escolhido = c.has_section_key("jogo", "nivel")
	atual = clampi(int(c.get_value("jogo", "nivel", 1)), 0, 3)

func usar(n: int, salvar := true) -> void:
	atual = clampi(n, 0, 3)
	escolhido = true
	if salvar:
		var c := ConfigFile.new()
		c.load(ARQUIVO)
		c.set_value("jogo", "nivel", atual)
		c.save(ARQUIVO)

func paz() -> bool:
	return atual == 0

## Ajuda na tela: dicas, marca do caminho e lado das vozes.
func dicas() -> bool:
	return atual < 3

func sente() -> float:
	return [0.6, 0.7, 1.0, 1.35][atual]

func rapidez() -> float:
	return [0.9, 0.92, 1.0, 1.1][atual]

func dano(n: int) -> int:
	return [0, mini(n, 2), n, maxi(n, 2)][atual]
