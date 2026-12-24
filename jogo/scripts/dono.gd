class_name Dono
extends Cacador
## O T. rex da cidade. Vem quando os pequenos gritam, e nao alcanca quem esta dentro de um predio.

var abrigado := Callable()      # (posicao) -> bool

func _linha_livre(p: Vector3) -> bool:
	return not (abrigado.is_valid() and abrigado.call(p)) and super(p)

func _acerta() -> bool:
	return not (abrigado.is_valid() and abrigado.call(davi.global_position)) and super()

func perceber(dt: float) -> void:
	super(dt)
	if abrigado.is_valid() and abrigado.call(davi.global_position):      # sente o cheiro, mas nao entra
		atencao = minf(atencao, 0.7)
