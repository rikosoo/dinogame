class_name Gravador
extends Pegavel
## O gravador largado no chao: repete a fita por 16 segundos e chama quem estiver ouvindo.

var fita := ""
const DURA := 16.0

var _idade := -0.6
var _t := 0.0
var _som: AudioStreamPlayer3D

static func tocar(pai: Node, qual: String, p: Vector3, giro: float) -> Gravador:
	var g := Gravador.new()
	g.tipo = "gravador"
	g.fita = qual
	g.solto = true
	g.add_child(Kit.modelo("Gravador"))
	g.add_to_group("pegaveis")
	pai.add_child(g)
	g.global_position = p + Vector3.UP * 0.07
	g.rotation.y = giro
	g._som = Kit.fonte3d(g, 60, 3)
	g._som.stream = Kit.som(qual)
	return g

func _physics_process(dt: float) -> void:
	_idade += dt
	if pego or _idade < 0 or _idade > DURA:
		if pego:
			_som.stop()
		return
	if not _som.playing:
		_som.play()
	_t -= dt
	if _t < 0:
		_t = 2.0
		Ruido.distrair(global_position, 30, fita)
