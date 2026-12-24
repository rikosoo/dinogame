class_name Ponto
extends Node3D
## Algo que se usa com E: tocar uma vez ou segurar ate completar.

signal usado
signal girou                    # a cada volta, enquanto segura

var texto := ""
var segurar := 0.0              # segundos; 0 usa na hora
var progresso := 0.0
var ativo := true
var cede := false               # so vale se nao houver mais nada para usar ali
var alcance := 1.7
var _volta := 0.0

static func criar(pai: Node, p: Vector3, t: String, tempo := 0.0) -> Ponto:
	var n := Ponto.new()
	n.texto = t
	n.segurar = tempo
	n.position = p
	n.add_to_group("pontos")
	pai.add_child(n)
	return n

## Chamado a cada quadro em que o jogador segura E. Devolve true enquanto ha o que fazer.
func usar(dt: float, apertou: bool) -> bool:
	if segurar <= 0:
		if apertou:
			usado.emit()
		return false
	progresso += dt / segurar
	_volta -= dt
	if _volta < 0:
		_volta = 0.5
		girou.emit()
	if progresso >= 1:
		progresso = 1
		usado.emit()
		return false
	return true
