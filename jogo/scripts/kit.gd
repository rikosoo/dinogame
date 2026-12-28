class_name Kit
extends RefCounted
## Materiais, modelos, sons e formas usados por todas as cenas.

static var _mats := {}
static var _malhas := {}
static var _cascos := {}

const CORES := {
	"casca": [Color(0.95, 0.95, 0.95), 0.9, "casca"], "folhagem": [Color(0.13, 0.23, 0.13), 0.62, ""], "capim": [Color(0.20, 0.26, 0.14), 0.7, ""],
	"pedra": [Color(0.42, 0.44, 0.42), 0.55, "concreto"], "concreto": [Color(1, 1, 1), 0.8, "concreto"], "azulejo": [Color(1, 1, 1), 0.45, "azulejo"], "metal": [Color(0.8, 0.8, 0.8), 0.55, "metal"],
	"mato": [Color(1, 1, 1), 0.85, "mato"], "lama": [Color(0.5, 0.42, 0.35), 0.2, "mato"], "folhas": [Color(1.5, 0.95, 0.5), 0.95, "mato"],
	"carne": [Color(1, 1, 1), 0.3, "carne"], "pele": [Color(1, 1, 1), 0.4, "pele"], "osso": [Color(0.55, 0.48, 0.36), 0.45, ""], "bico": [Color(0.30, 0.24, 0.16), 0.4, ""], "penas": [Color(0.09, 0.075, 0.065), 0.7, ""],
	"dino_trice": [Color(0.27, 0.27, 0.19), 0.6, "pele"], "dino_spino": [Color(0.20, 0.23, 0.19), 0.55, "pele"], "plumas": [Color.WHITE, 0.6, "pele"], "vela": [Color.WHITE, 0.5, "pele"],
	"dino_ankyl": [Color(0.31, 0.28, 0.19), 0.65, "pele"], "dino_stego": [Color(0.26, 0.29, 0.18), 0.6, "pele"], "dino_paras": [Color(0.24, 0.31, 0.20), 0.55, "pele"], "dino_carno": [Color(0.38, 0.19, 0.13), 0.6, "pele"], "dino_dilop": [Color(0.17, 0.26, 0.17), 0.5, "pele"], "dino_cryol": [Color(0.40, 0.42, 0.42), 0.6, "pele"], "dino_nanuq": [Color(0.34, 0.36, 0.38), 0.6, "pele"], "dino_leael": [Color(0.30, 0.33, 0.24), 0.55, "pele"], "dino_cobra": [Color(0.36, 0.31, 0.18), 0.38, "pele"], "olho_lua": [Color(0.42, 1.0, 0.72), 0.1, ""], "olho_gelo": [Color(0.55, 0.85, 1.0), 0.1, ""], "dino_leque": [Color(0.62, 0.13, 0.06), 0.5, "pele"], "dino_placa": [Color(0.50, 0.21, 0.11), 0.6, "pele"], "dino_couro": [Color(0.50, 0.44, 0.31), 0.7, "pele"],
	"dino_pachy": [Color(0.33, 0.27, 0.17), 0.6, "pele"], "dino_cupula": [Color(0.55, 0.43, 0.25), 0.6, "pele"],
	"dino_trex": [Color(0.43, 0.39, 0.34), 0.6, "pele"], "dino_trex_mao": [Color(0.21, 0.18, 0.145), 0.6, "pele"], "dente": [Color(0.62, 0.56, 0.42), 0.32, ""], "garra": [Color(0.09, 0.075, 0.06), 0.75, ""], "pupila": [Color(0.01, 0.01, 0.01), 0.1, ""], "gengiva": [Color(0.22, 0.05, 0.045), 0.25, ""], "dino_compsognathus": [Color(0.50, 0.50, 0.26), 0.7, ""], "dino_deinonychus": [Color(0.26, 0.24, 0.20), 0.55, "pele"], "dino_brachiosaurus": [Color(0.38, 0.36, 0.31), 0.7, "pele"], "dino_quetzalcoatlus": [Color(0.30, 0.31, 0.30), 0.5, "pele"],
	"davi_jaqueta": [Color(0.27, 0.31, 0.23), 0.8, ""], "davi_calca": [Color(0.25, 0.23, 0.21), 0.9, ""], "davi_pele": [Color(0.66, 0.50, 0.41), 0.55, ""], "davi_cabelo": [Color(0.11, 0.09, 0.08), 0.8, ""],
	"davi_couro": [Color(0.25, 0.17, 0.12), 0.6, ""], "davi_mochila": [Color(0.40, 0.33, 0.24), 0.85, ""], "davi_gorro": [Color(0.36, 0.17, 0.15), 0.95, ""], "davi_metal": [Color(0.45, 0.45, 0.45), 0.4, ""],
	"iara_pele": [Color(0.55, 0.36, 0.26), 0.55, ""], "iara_cabelo": [Color(0.055, 0.045, 0.045), 0.45, ""], "iara_manto": [Color(0.33, 0.28, 0.20), 0.95, ""], "iara_camisa": [Color(0.38, 0.36, 0.28), 0.9, ""], "iara_calca": [Color(0.20, 0.19, 0.16), 0.9, ""], "iara_labio": [Color(0.42, 0.20, 0.17), 0.45, ""], "iara_pano": [Color(0.55, 0.07, 0.06), 0.9, ""],
	"tome_pele": [Color(0.47, 0.31, 0.23), 0.6, ""], "tome_barba": [Color(0.66, 0.64, 0.60), 0.85, ""], "tome_roupa": [Color(0.24, 0.25, 0.29), 0.9, ""], "nilda_pele": [Color(0.36, 0.23, 0.17), 0.55, ""], "nilda_lenco": [Color(0.62, 0.42, 0.13), 0.9, ""], "nilda_manto": [Color(0.27, 0.31, 0.24), 0.95, ""], "nilda_camisa": [Color(0.42, 0.25, 0.19), 0.9, ""],
	"caio_pele": [Color(0.52, 0.34, 0.25), 0.55, ""], "caio_camisa": [Color(0.66, 0.56, 0.30), 0.9, ""], "caio_calca": [Color(0.24, 0.27, 0.32), 0.9, ""], "bento_roupa": [Color(0.40, 0.33, 0.24), 0.9, ""], "bento_gorro": [Color(0.22, 0.27, 0.23), 0.95, ""], "bento_pele": [Color(0.57, 0.41, 0.32), 0.55, ""],
	"folha_seca": [Color(0.30, 0.20, 0.10), 0.9, ""], "tijolo": [Color(0.40, 0.19, 0.13), 0.9, "concreto"], "lataria": [Color(0.40, 0.42, 0.40), 0.5, "metal"], "vidro_carro": [Color(0.05, 0.065, 0.07), 0.12, ""], "farol": [Color(0.62, 0.62, 0.54), 0.15, ""],
	"escuro": [Color(0.10, 0.10, 0.11), 0.6, ""], "amarelo": [Color(0.6, 0.42, 0.08), 0.6, ""], "vermelho": [Color(0.55, 0.06, 0.05), 0.5, ""], "papel": [Color(0.65, 0.61, 0.5), 0.9, ""], "vidro": [Color(0.3, 0.42, 0.38), 0.1, ""], "latao": [Color(0.7, 0.52, 0.22), 0.4, ""],
	"brilho": [Color(1, 0.9, 0.6), 0.5, ""], "olho_trice": [Color(0.20, 0.10, 0.03), 0.12, ""], "olho_dino": [Color(0.8, 0.5, 0.1), 0.15, ""], "luz_vermelha": [Color(1, 0.1, 0.05), 0.5, ""], "luz_verde": [Color(0.15, 1, 0.35), 0.5, ""],
}

static func material(nome: String) -> Material:
	nome = nome.get_slice(".", 0)
	if _mats.has(nome):
		return _mats[nome]
	if nome in ["folhagem", "capim", "vela", "plumas"] or nome.begins_with("dino_"):
		_mats[nome] = _sombreado(nome)
		return _mats[nome]
	if nome == "olho_rex":
		_mats[nome] = ShaderMaterial.new()
		_mats[nome].shader = load("res://scripts/olho.gdshader")
		return _mats[nome]
	var m := StandardMaterial3D.new()
	if not CORES.has(nome):
		push_warning("material desconhecido: " + nome)
	var c: Array = CORES.get(nome, [Color.MAGENTA, 0.8, ""])
	m.albedo_color = c[0]
	m.roughness = c[1]
	if c[2] != "":
		m.albedo_texture = load("res://texturas/%s.png" % c[2])
		m.normal_enabled = true
		m.normal_texture = load("res://texturas/%s_n.png" % c[2])
	if nome in ["concreto", "azulejo", "metal", "mato", "lama", "folhas", "pedra"]:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = nome != "pedra"
		m.uv1_scale = Vector3.ONE * 0.42
	if nome == "penas":
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.backlight_enabled = true
		m.backlight = Color(m.albedo_color) * 0.8
	if nome == "folha_seca":
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
	if nome == "dente":                    # raiz encardida, ponta clara
		m.vertex_color_use_as_albedo = true
	if nome == "casca":
		m.normal_scale = 1.6
		m.vertex_color_use_as_albedo = true
	if nome in ["brilho", "luz_vermelha", "luz_verde", "olho_dino", "olho_lua", "olho_gelo"]:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = {"olho_dino": 3.0, "olho_lua": 1.3, "olho_gelo": 1.6}.get(nome, 5.0)
	_mats[nome] = m
	return m

## Folhas e peles usam shaders proprios.
static func _sombreado(nome: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var c: Array = CORES[nome]
	if nome in ["vela", "plumas"]:
		m.shader = load("res://scripts/%s.gdshader" % nome)
		m.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
		if nome == "plumas":
			return m
		m.set_shader_parameter("relevo", load("res://texturas/escamas_n.png"))
		return m
	var planta := not nome.begins_with("dino_")
	m.shader = load("res://scripts/%s.gdshader" % ("planta" if planta else "pele"))
	m.set_shader_parameter("cor", c[0])
	m.set_shader_parameter("aspereza", c[1])
	m.set_shader_parameter("manchas", load("res://texturas/manchas.png"))
	if planta:
		m.set_shader_parameter("ponta", Color(0.42, 0.44, 0.20) if nome == "capim" else Color(0.22, 0.33, 0.13))
		m.set_shader_parameter("altura", 0.9 if nome == "capim" else 0.6)
	else:
		m.set_shader_parameter("escamas", load("res://texturas/escamas.png"))
		m.set_shader_parameter("relevo", load("res://texturas/escamas_n.png"))
		m.set_shader_parameter("lama", {"dino_trex": 1.3, "dino_deinonychus": 0.35, "dino_brachiosaurus": 1.6, "dino_compsognathus": 0.25}.get(nome, 0.6))
	if nome in ["dino_spino", "dino_trice", "dino_ankyl", "dino_stego", "dino_paras", "dino_carno", "dino_dilop", "dino_cryol", "dino_nanuq", "dino_leael", "dino_cobra", "dino_leque", "dino_placa", "dino_couro", "dino_pachy", "dino_cupula"]:
		m.set_shader_parameter("pintada", true)
		m.set_shader_parameter("escala", 1.6 if nome == "dino_spino" else 1.35)
		m.set_shader_parameter("cor_tex", load("res://texturas/escamas.png"))
		m.set_shader_parameter("relevo_tex", load("res://texturas/escamas_n.png"))
	if nome == "dino_trex":
		m.set_shader_parameter("pintada", true)
		m.set_shader_parameter("fino", 1.0)
		m.set_shader_parameter("escamas_n", load("res://texturas/escamas_n.png"))
		m.set_shader_parameter("cor_tex", load("res://texturas/trex_cor.png"))
		m.set_shader_parameter("relevo_tex", load("res://texturas/trex_n.png"))
	return m

static func pintar(no: Node) -> void:
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var orig := mi.mesh.surface_get_material(i)
			mi.set_surface_override_material(i, material(orig.resource_name if orig else ""))

static func modelo(nome: String) -> Node3D:
	var n: Node3D = load("res://modelos/%s.glb" % nome).instantiate()
	pintar(n)
	return n

## Malha unica de um objeto sem esqueleto, com os materiais do jogo, para MultiMesh.
static func malha(nome: String) -> Mesh:
	if not _malhas.has(nome):
		var n: Node = load("res://modelos/%s.glb" % nome).instantiate()
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		var m: Mesh = mi.mesh.duplicate()
		for i in m.get_surface_count():
			m.surface_set_material(i, material(mi.mesh.surface_get_material(i).resource_name))
		_malhas[nome] = m
		n.free()
	return _malhas[nome]

## Forma fisica de uma pedra. A conta demora: uma vez por modelo basta.
static func casco(nome: String) -> Shape3D:
	if not _cascos.has(nome):
		_cascos[nome] = malha(nome).create_convex_shape(true, true)
	return _cascos[nome]

static func som(nome: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load("res://sons/%s.wav" % (nome + "_sem" if Idioma.nome != "" and nome in Nomeados.SONS else nome))
	if nome.ends_with("_loop") and s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s

static func fonte(pai: Node, nome := "", db := 0.0) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.volume_db = db
	if nome != "":
		a.stream = som(nome)
	pai.add_child(a)
	return a

static func fonte3d(pai: Node, alcance := 60.0, db := 0.0) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.max_distance = alcance
	a.unit_size = 9.0
	a.volume_db = db
	a.max_polyphony = 4
	pai.add_child(a)
	return a

## Um no que acompanha um osso do animal.
static func no_osso(v: Node3D, osso: String) -> Node3D:
	var a := BoneAttachment3D.new()
	a.bone_name = osso
	v.find_children("*", "Skeleton3D", true, false)[0].add_child(a)
	return a

static func caixa(pai: Node, centro: Vector3, tam: Vector3, mat: String, piso := "", som_k := 1.0) -> StaticBody3D:
	var c := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	b.material = material(mat)
	mi.mesh = b
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	f.shape = s
	c.add_child(mi)
	c.add_child(f)
	c.position = centro
	if piso != "":
		c.set_meta("piso", piso)
		c.set_meta("som", som_k)
	pai.add_child(c)
	return c

## Escada subindo para -Z. Os degraus sao so visuais; quem anda sobe por uma rampa invisivel, sem trancos.
static func escada(pai: Node, base: Vector3, n: int, alto: float, fundo: float, largura: float, mat: String) -> void:
	for i in n:
		var c := caixa(pai, base + Vector3(0, alto * (i + 1) / 2.0, -fundo * (i + 0.5)), Vector3(largura, alto * (i + 1), fundo), mat)
		c.collision_layer = 0
	var f := CollisionShape3D.new()
	var s := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for x in [-largura / 2.0, largura / 2.0]:
		pts.append_array([Vector3(x, 0, fundo * 0.5), Vector3(x, 0, -n * fundo), Vector3(x, n * alto, -(n - 0.5) * fundo), Vector3(x, n * alto, -n * fundo)])
	s.points = pts
	f.shape = s
	var corpo := StaticBody3D.new()
	corpo.add_child(f)
	corpo.position = base
	pai.add_child(corpo)
