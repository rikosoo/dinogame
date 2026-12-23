extends Node
## Todo barulho passa por aqui. Os animais escutam estes sinais.

signal ouvido(pos: Vector3, alcance: float)                    # feito pelo jogador
signal distracao(pos: Vector3, alcance: float, som: String)    # pedra, fogo ou gravador: atrai para la
signal chamado(especie: String, som: String, pos: Vector3)     # voz de um animal, que o gravador registra

func emitir(pos: Vector3, alcance: float) -> void:
	ouvido.emit(pos, alcance)

func distrair(pos: Vector3, alcance: float, som: String) -> void:
	distracao.emit(pos, alcance, som)
