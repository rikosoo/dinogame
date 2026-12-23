class_name AreaTeste
extends Node3D
## Area para testar movimento, cameras e alcance do som.

signal legenda(texto: String, segundos: float)
signal cinema(ligado: bool)
signal terminou
signal viajar

var davi: Davi
var placas := []       # [posicao, texto]

func qualidade(_n: int) -> void:
	pass

func _ready() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-32, 50, 0)
	sol.light_color = Color(1, 0.85, 0.68)
	sol.shadow_enabled = true
	add_child(sol)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.40, 0.45, 0.46)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.62, 0.66)
	e.ambient_light_energy = 0.6
	e.fog_enabled = true
	e.fog_light_color = e.background_color
	e.fog_density = 0.012
	we.environment = e
	add_child(we)
	_c(0, -0.25, 0, 80, 0.5, 80, "mato")
	for q in [["Folhas secas", 1.5, 9.0, "folhas"], ["Lama", 0.7, 12.2, "lama"], ["Concreto", 1.1, 15.4, "concreto"], ["Metal", 1.8, 18.6, "metal"]]:
		Kit.caixa(self, Vector3(q[2], 0.02, 0), Vector3(3, 0.05, 14), q[3], q[0], q[1])
		placas.append([Vector3(q[2], 1.6, 5), "%s\nsom x%.1f" % [q[0], q[1]]])
	_c(-8, 0.01, 4, 1, 0.03, 1, "amarelo")
	placas.append([Vector3(-8, 2, 4), "Ande aqui: os postes\nacendem se ouvirem você"])
	for d in [2, 5, 10, 15]:
		_ouvinte(Vector3(-8, 0, 4 - d), d)
	_c(-2, 0.15, -9, 1.4, 0.3, 1.4, "concreto")
	_c(0, 0.3, -9, 1.4, 0.6, 1.4, "concreto")
	_c(2, 0.6, -9, 1.4, 1.2, 1.4, "concreto")
	placas.append([Vector3(0, 2.2, -9), "Pulo: 0,3 / 0,6 / 1,2 m"])
	_c(-1, 0.675, -16, 0.3, 1.35, 6, "concreto")
	_c(1, 0.675, -16, 0.3, 1.35, 6, "concreto")
	_c(0, 1.45, -16, 2.3, 0.2, 6, "concreto")
	placas.append([Vector3(0, 2.1, -13), "Túnel: agache"])
	Kit.escada(self, Vector3(-9, 0, -17), 12, 0.2, 0.3, 2.4, "concreto")
	_c(-9, 1.2, -22.6, 2.4, 2.4, 4, "concreto")
	placas.append([Vector3(-9, 3.6, -20), "Escada e queda"])
	for x in [-0.85, 0.85]:
		_c(x, 1.5, 14, 0.3, 3, 8, "concreto")
	_c(0, 3.1, 14, 2, 0.2, 8, "concreto")
	placas.append([Vector3(0, 2.4, 9.5), "Corredor de 1,4 m e sala"])
	_c(0, 1.5, 24, 6, 3, 0.3, "azulejo")
	_c(-3, 1.5, 21, 0.3, 3, 6, "azulejo")
	_c(3, 1.5, 21, 0.3, 3, 6, "azulejo")
	_c(-1.9, 1.5, 18, 2.2, 3, 0.3, "azulejo")
	_c(1.9, 1.5, 18, 2.2, 3, 0.3, "azulejo")
	_c(0, 3.1, 21, 6.3, 0.2, 6.3, "concreto")
	var l := OmniLight3D.new()
	l.position = Vector3(-1, 2.5, 21)
	l.light_color = Color(1, 0.75, 0.45)
	add_child(l)
	davi = Davi.new()
	davi.cam = CameraJogador.new()
	davi.cam.dono = davi
	davi.position.y = 0.05
	add_child(davi)
	add_child(davi.cam)
	davi.cam.make_current()

func _c(x: float, y: float, z: float, lx: float, ly: float, lz: float, m: String) -> StaticBody3D:
	return Kit.caixa(self, Vector3(x, y, z), Vector3(lx, ly, lz), m)

func _ouvinte(p: Vector3, d: int) -> void:
	_c(p.x, 0.75, p.z, 0.1, 1.5, 0.1, "escuro")
	placas.append([p + Vector3.UP * 2.1, "%d m" % d])
	var l := OmniLight3D.new()
	l.position = p + Vector3.UP * 1.7
	l.light_color = Color(1, 0.35, 0.1)
	l.light_energy = 0
	l.omni_range = 4
	add_child(l)
	var b := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.14
	s.height = 0.28
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.1, 0.1)
	m.emission_enabled = true
	m.emission = Color(1, 0.3, 0.08)
	m.emission_energy_multiplier = 0
	s.material = m
	b.mesh = s
	b.position = p + Vector3.UP * 1.6
	add_child(b)
	var ouvir := func(q: Vector3, alcance: float) -> void:
		if Vector2(q.x - p.x, q.z - p.z).length() > alcance:
			return
		var t := l.create_tween().set_parallel()
		t.tween_property(l, "light_energy", 0.0, 0.5).from(3.0)
		t.tween_property(m, "emission_energy_multiplier", 0.0, 0.5).from(6.0)
	Ruido.ouvido.connect(ouvir)
	l.tree_exiting.connect(func() -> void: Ruido.ouvido.disconnect(ouvir))
