class_name Pegavel
extends Node3D
## Algo no chao que da para guardar na mochila.

var tipo := ""
var pego := false
var solto := false              # apareceu durante o jogo; some ao renascer

static func criar(pai: Node, qual: String, p: Vector3, giro := Vector3.ZERO) -> Pegavel:
	var n := Pegavel.new()
	n.tipo = qual
	n.add_child(Kit.modelo(qual.capitalize()))
	n.position = p
	n.rotation = giro
	n.add_to_group("pegaveis")
	pai.add_child(n)
	return n

func pegar() -> void:
	pego = true
	visible = false
	Mochila.por(tipo)

func voltar() -> void:
	pego = false
	visible = true
