class_name Rugidos
extends Node
## Rugidos muito longe, de tempos em tempos. So clima: quem esta perto usa a propria voz, mais alta e com aviso.

var davi: Davi
var sons: Array = []
var de := 40.0
var ate := 90.0
var longe := 1.0                 # menor que 1: abafado, atraves de paredes
var tocados := 0
var _falta := 0.0
var _voz: AudioStreamPlayer3D

static func criar(cena: Node3D, d: Davi, quais: Array, min_ := 40.0, max_ := 90.0, forca := 1.0) -> Rugidos:
	var r := Rugidos.new()
	r.davi = d
	r.sons = quais
	r.de = min_
	r.ate = max_
	r.longe = forca
	r._falta = randf_range(min_ * 0.4, max_ * 0.6)
	cena.add_child(r)
	return r

func _ready() -> void:
	_voz = Kit.fonte3d(self, 420, 6)
	_voz.attenuation_filter_cutoff_hz = 2600.0 if longe >= 1.0 else 700.0

func _physics_process(dt: float) -> void:
	_falta -= dt
	if _falta > 0 or not davi.controle or davi.morto:
		return
	_falta = randf_range(de, ate)
	tocar()

func tocar() -> void:
	var a := randf() * TAU
	_voz.global_position = davi.global_position + Vector3(cos(a), 0.12, sin(a)) * randf_range(115, 180)
	_voz.stream = Kit.som(sons.pick_random())
	_voz.pitch_scale = randf_range(0.80, 0.98)
	_voz.volume_db = 7.0 if longe >= 1.0 else 3.0
	_voz.play()
	tocados += 1
