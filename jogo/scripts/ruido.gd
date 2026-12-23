extends Node
## Todo barulho do jogador passa por aqui. Os animais escutam este sinal.

signal ouvido(pos: Vector3, alcance: float)

func emitir(pos: Vector3, alcance: float) -> void:
	ouvido.emit(pos, alcance)
