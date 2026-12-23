class_name Posto
extends Node3D
## O posto cientifico visto de fora, no meio do campo. A porta leva a sala do gerador.

const LX := 8.5                 # meia largura (x)
const LZ := 7.0                 # meio fundo (z)
const ALTO := 4.7

signal entrar

var porta: Ponto
var ligado := false
var _farol: OmniLight3D
var _bolha := MeshInstance3D.new()
var _janelas: Array[MeshInstance3D] = []
var _luzes: Array[Light3D] = []
var _radio: AudioStreamPlayer3D
var _t := 0.0

func _bloco(c: Vector3, tam: Vector3, mat: Material, solido := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	b.material = mat
	mi.mesh = b
	mi.position = c
	add_child(mi)
	if solido:
		var corpo := StaticBody3D.new()
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = tam
		f.shape = s
		corpo.add_child(f)
		corpo.position = c
		add_child(corpo)
	return mi

func _peca(nome: String, p: Vector3, giro := Vector3.ZERO, esc := 1.0) -> Node3D:
	var n := Sala.envelhecer(Kit.modelo(nome))
	n.position = p
	n.rotation = giro
	n.scale = Vector3.ONE * esc
	add_child(n)
	return n

func _ready() -> void:
	var par := Sala.velho("concreto", 3)
	par.set_shader_parameter("chao", global_position.y)
	var conc := Sala.velho("concreto")
	_bloco(Vector3(0, ALTO / 2 - 0.5, 0), Vector3(LX * 2, ALTO + 1, LZ * 2), par, true)
	_bloco(Vector3(0, 0.05, 0), Vector3(LX * 2 + 0.7, 0.5, LZ * 2 + 0.7), conc)
	_bloco(Vector3(0, ALTO + 0.12, 0), Vector3(LX * 2 + 0.9, 0.34, LZ * 2 + 0.9), conc)
	for z: float in [-6.8, -2.3, 2.3, 6.8]:
		_bloco(Vector3(-LX - 0.12, ALTO / 2, z), Vector3(0.35, ALTO, 0.45), conc)
	# marquise e porta, viradas para a trilha
	_bloco(Vector3(-LX - 1.0, 2.75, 0), Vector3(2.0, 0.2, 3.4), conc)
	_bloco(Vector3(-LX - 0.9, 0.06, 0), Vector3(1.8, 0.24, 2.6), conc, true)
	_peca("Porta", Vector3(-LX - 0.06, 0.18, 0), Vector3(0, -PI / 2, 0))
	_peca("Porta", Vector3(3.0, 0.1, -LZ - 0.06), Vector3(0, PI, 0))          # a saida, do outro lado
	for z: float in [-4.6, 4.6]:
		_janela(Vector3(-LX - 0.03, 2.35, z), true)
	for x: float in [-4.4, -0.6]:
		_janela(Vector3(x, 2.35, -LZ - 0.03), false)
	# o tempo passou por aqui
	for q: Array in [["sala_hera1", Vector3(-LX, 0, 4.9), -PI / 2], ["sala_hera2", Vector3(-LX, 0, -3.6), -PI / 2], ["sala_hera2", Vector3(-LX, 0, -5.9), -PI / 2], ["sala_hera1", Vector3(-6.6, 0, -LZ), PI], ["sala_hera2", Vector3(5.6, 0, -LZ), PI]]:
		_peca(q[0], q[1], Vector3(0, q[2], 0))
	_peca("sala_entulho", Vector3(3.5, ALTO + 0.1, 2.0))
	_peca("sala_entulho", Vector3(-LX - 0.4, -0.25, 7.6), Vector3(0, 0.6, 0), 0.75)
	_peca("Barril", Vector3(-LX - 0.7, 0.1, -2.9))
	_peca("Barril", Vector3(-LX - 1.4, 0.12, -3.3), Vector3(PI / 2, 0.7, 0))
	_peca("Caixote", Vector3(-LX - 0.8, 0.05, 3.1), Vector3(0, 0.4, 0))
	_peca("Canos", Vector3(-LX - 0.2, 4.2, -4.6))
	_peca("Canos", Vector3(-LX - 0.2, 4.2, 4.6))
	for i in 3:
		_peca("Grade", Vector3(-LX - 5.5, -0.1, -7.5 + i * 2.1 + (10.0 if i == 2 else 0.0)), Vector3(0.12 * i, PI / 2 + 0.1 * i, 0.18 - 0.2 * i))
	var mastro := _bloco(Vector3(5.5, ALTO + 3.6, -4.5), Vector3(0.09, 7.2, 0.09), Sala.velho("escuro"))
	mastro.rotation.z = 0.10
	for i in 4:
		_bloco(Vector3(5.5 - i * 0.12, ALTO + 4.4 + i * 0.75, -4.5), Vector3(0.04, 0.04, 1.8 - i * 0.35), Sala.velho("escuro"))
	var nome := Label3D.new()
	nome.text = "GÊNESIS   POSTO 3"
	nome.font_size = 96
	nome.pixel_size = 0.0045
	nome.modulate = Color(0.50, 0.54, 0.48, 0.8)
	nome.outline_size = 0
	nome.shaded = true
	nome.position = Vector3(-LX - 0.04, 3.55, 0)
	nome.rotation.y = -PI / 2
	add_child(nome)
	_farol = OmniLight3D.new()
	_farol.position = Vector3(-LX - 1.5, 3.25, 0)
	_farol.light_color = Color(1, 0.10, 0.05)
	_farol.omni_range = 13
	_farol.light_volumetric_fog_energy = 5
	add_child(_farol)
	var s := SphereMesh.new()
	s.radius = 0.11
	s.height = 0.22
	_bolha.mesh = s
	_bolha.material_override = Kit.material("luz_vermelha")
	_bolha.position = _farol.position - Vector3(0, 0.25, 0)
	add_child(_bolha)
	for q: Array in [[Vector3(-LX - 1.2, 2.5, -4.6), Vector3(-LX - 7, 0, -4.6)], [Vector3(-LX - 1.2, 2.5, 4.6), Vector3(-LX - 7, 0, 4.6)]]:
		var l := SpotLight3D.new()              # luz que vaza das janelas quando a energia volta
		l.light_color = Color(1, 0.58, 0.27)
		l.light_energy = 7
		l.spot_range = 20
		l.spot_angle = 42
		l.light_volumetric_fog_energy = 3
		l.visible = false
		add_child(l)
		l.look_at_from_position(global_transform * q[0], global_transform * q[1])
		_luzes.append(l)
	var fraca := OmniLight3D.new()                # a entrada nunca fica no breu
	fraca.position = Vector3(-LX - 1.0, 2.4, 0)
	fraca.light_color = Color(1, 0.62, 0.32)
	fraca.light_energy = 0.7
	fraca.omni_range = 4
	add_child(fraca)
	_radio = Kit.fonte3d(self, 55, 2)
	_radio.position = Vector3(-LX - 0.5, 3.0, 0)
	porta = Ponto.criar(self, Vector3(-LX - 0.7, 1.2, 0), "Entrar no posto")
	porta.alcance = 2.2
	porta.usado.connect(func() -> void: entrar.emit())

func _janela(p: Vector3, oeste: bool) -> void:
	var lado := Vector3(0.10, 1.15, 2.5) if oeste else Vector3(2.5, 1.15, 0.10)
	var vidro := StandardMaterial3D.new()
	vidro.albedo_color = Color(0.05, 0.07, 0.07)
	vidro.roughness = 0.15
	vidro.emission_enabled = true
	vidro.emission = Color(1, 0.60, 0.28)
	vidro.emission_energy_multiplier = 0.0
	_janelas.append(_bloco(p, lado, vidro))
	var fer := Sala.velho("escuro")
	for k: float in [-0.42, 0.0, 0.42]:            # grades e moldura
		_bloco(p + (Vector3(-0.05, 0, k * 2) if oeste else Vector3(k * 2, 0, -0.05)), Vector3(0.05, 1.2, 0.05), fer)
	_bloco(p + Vector3(0, -0.64, 0), (Vector3(0.34, 0.12, 2.8) if oeste else Vector3(2.8, 0.12, 0.34)), Sala.velho("concreto"))

func ligar() -> void:
	ligado = true
	porta.ativo = false
	_farol.light_color = Color(1, 0.55, 0.24)
	_bolha.material_override = Kit.material("brilho")
	for l in _luzes:
		l.visible = true

## O alto-falante da porta repete o pedido de socorro para quem passa no campo.
func chamar() -> void:
	if not _radio.playing:
		_radio.stream = Kit.som("radio_socorro")
		_radio.play()

func _process(dt: float) -> void:
	_t += dt
	_farol.light_energy = 3.0 if ligado else 4.5 * (0.35 + 0.65 * smoothstep(0.1, 0.6, sin(_t * 1.9)))
	for i in _janelas.size():
		var k := 2.6 if ligado else 0.0
		if ligado and i == 1 and fmod(_t, 4.7) < 0.4:
			k *= 0.3 + 0.7 * absf(sin(_t * 40.0))
		(_janelas[i].mesh.surface_get_material(0) as StandardMaterial3D).emission_energy_multiplier = k
