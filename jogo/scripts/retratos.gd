class_name Retratos
extends Node3D
## Secundaria O Album de Otto. Um fotografo morreu num esconderijo de lona ao lado da campina, com doze dos treze retratos.
## A camera dele passa a ser do jogador: com o binoculo no rosto, um clique tira uma foto de verdade, que toma o lugar
## do esboco no caderno. Vale em qualquer regiao. Missoes.fotos guarda {especie: [arquivo, estrelas]}.

const MISSAO := "retratos"
const LUGAR := Vector2(-98.5, 61.0)
const METAS := {1: 3, 2: 8, 3: 13}               # passo: quantos animais diferentes
const LENTES: Array[float] = [12.0, 17.0, 24.0, 34.0, 46.0]      # graus; a primeira e o binoculo de sempre
const TAMANHO := Vector2i(704, 484)
const FALTAVA := "deinonychus"                   # o que Otto nunca conseguiu
## O que ele escreveu atras de cada retrato.
const OTTO := {
	"trex": "“Dois meses para uma foto. Ele sabia que eu estava ali desde o primeiro dia.”",
	"spinosaurus": "“Esperei a água ficar lisa. Ela nunca fica.”",
	"quetzalcoatlus": "“De longe, uma girafa. De perto, um juiz.”",
	"carnotaurus": "“Tirei esta correndo. Por isso está torta. Por isso eu estou vivo.”",
	"dilophosaurus": "“O flash espantou. Guarde essa informação, quem achar isto.”",
	"brachiosaurus": "“O chão tremeu e eu, pela primeira vez aqui, não tive medo.”",
	"triceratops": "“Ela me deixou chegar a vinte passos. No décimo nono, bufou.”",
	"parasaurolophus": "“Cantam no fim da tarde. Depois do canto, um a menos.”",
	"stegosaurus": "“Dorme em pé. Eu também, agora.”",
	"ankylosaurus": "“Parece uma pedra até você sentar nela.”",
	"pachycephalosaurus": "“Bateram cabeça a tarde inteira por causa de uma moita.”",
	"compsognathus": "“O único que veio até mim. Queria o sanduíche.”",
}
## Onde procurar cada um na floresta; os outros vivem do outro lado dela.
const ONDE := {
	"triceratops": [Mundo.CAMPINA, "Procure na campina ao lado do esconderijo de Otto."],
	"parasaurolophus": [Mansos.CENTRO, "Procure na estrada velha, perto de onde você acordou."],
	"pachycephalosaurus": [Cabecas.CASA, "Procure na clareira perto da encruzilhada."],
	"stegosaurus": [Vector2(32, 62), "Procure ao norte da estrada do leste."],
	"ankylosaurus": [Vector2(32, 4), "Procure no campo ao norte do Posto 3."],
	"brachiosaurus": [Vector2(-212, 2), "Procure perto do ninho, no fim da estrada velha."],
	"trex": [Vector2(126, 6), "Procure na charneca. De muito longe."],
	"dilophosaurus": [Vector2(-82, -42), "Procure na mata ao sul do Mirante Velho."],
	"carnotaurus": [Vector2(84, -20), "Procure entre o Posto 3 e a charneca."],
	"spinosaurus": [Mundo.LAGO, "Procure no lago. Fique na margem."],
	"quetzalcoatlus": [Vector2(-1, -40), "Procure ao norte do lago, na trilha."],
	"deinonychus": [Vector2.INF, "Ele é que acha você, quase sempre de noite e em bando."],
	"compsognathus": [Vector2.INF, "Procure na Cidade Abandonada."],
	"cryolophosaurus": [Vector2.INF, "Procure no lago gelado, depois do planalto das antenas."],
	"nanuqsaurus": [Aurora.ONDE, "Procure onde o céu fica verde, a oeste da trilha."],
	"leaellynasaura": [Aurora.ONDE, "Procure onde o céu fica verde, a oeste da trilha."],
	"sanajeh": [Mundo.LAGO, "Procure na margem do lago, enrolada."],
}

static var pasta := "user://fotos/"
static var _prontas := {}                        # arquivo -> textura, para nao ler do disco toda hora

var campo: Node3D
var l: Lugares
var pegar: Ponto
var _maquina: Node3D
var _luz: OmniLight3D

static func limpo(q: Vector2) -> bool:
	return q.distance_to(LUGAR) < 4.6

static func tem_camera() -> bool:
	return Missoes.passo[MISSAO] >= 1 or Missoes.tem("camera_iris")

static func quantos() -> int:
	return Missoes.fotos.size()

static func estrelas(e: String) -> int:
	return Missoes.fotos[e][1] if Missoes.fotos.has(e) else 0

## No mapa: o primeiro da lista que ainda falta.
static func alvo(p: int) -> Vector2:
	if p == 0:
		return LUGAR
	for e: String in ONDE:
		if not Missoes.fotos.has(e) and ONDE[e][0] != Vector2.INF:
			return ONDE[e][0]
	return Missoes.DESCIDA

# ---------- a foto ----------

## 1 qualquer pedaco, 2 o corpo inteiro, 3 inteiro, de perto e sem ser pelas costas.
static func nota(inteiro: float, grande: float, de_costas: bool) -> int:
	if inteiro < 0.9:
		return 1
	return 3 if grande >= 1.0 and not de_costas else 2

## Fotografa o que a camera do jogo ve, sem a interface por cima. O clarao acende perto do bicho.
static func revelar(cam: Camera3D, bicho: Vulto) -> Image:
	if DisplayServer.get_name() == "headless":
		var vazia := Image.create(TAMANHO.x / 4, TAMANHO.y / 4, false, Image.FORMAT_RGB8)
		vazia.fill(Color(0.3, 0.35, 0.3))
		return vazia
	var sv := SubViewport.new()
	sv.size = TAMANHO
	sv.world_3d = cam.get_world_3d()
	sv.msaa_3d = Viewport.MSAA_2X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var c := Camera3D.new()
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	c.fov = cam.fov * 0.96
	c.near = cam.near
	c.far = cam.far
	c.cull_mask = cam.cull_mask
	c.environment = cam.environment
	c.attributes = cam.attributes
	sv.add_child(c)
	cam.add_child(sv)
	c.global_transform = cam.global_transform
	c.current = true
	var clarao := OmniLight3D.new()
	clarao.top_level = true
	clarao.light_color = Color(1.0, 0.96, 0.88)
	var ate := bicho.global_position + Vector3.UP * bicho.centro()
	var perto := clampf(bicho.centro() * 2.2 + 1.5, 2.5, 9.0)
	clarao.omni_range = perto * 4.0
	clarao.light_energy = 1.6 * perto
	cam.add_child(clarao)
	clarao.global_position = ate + (cam.global_position - ate).limit_length(perto) + Vector3.UP * perto * 0.25
	var arvore := cam.get_tree()
	for i in 3:
		await arvore.process_frame
	await RenderingServer.frame_post_draw
	if not is_instance_valid(sv):
		return null
	var img := sv.get_texture().get_image()
	sv.queue_free()
	clarao.queue_free()
	return img

## Guarda se for a primeira ou se nao for pior que a anterior.
static func guardar(e: String, img: Image, n: int) -> bool:
	if n < estrelas(e):
		return false
	var nome := "%s_%d_%d.jpg" % [e, int(Time.get_unix_time_from_system()), Time.get_ticks_msec() % 1000]
	_prontas[nome] = ImageTexture.create_from_image(img)
	if Missoes.gravar:
		DirAccess.make_dir_recursive_absolute(pasta)
		img.save_jpg(pasta + nome, 0.88)
	Missoes.fotos[e] = [nome, n]
	Missoes.salvar()
	return true

static func foto(e: String) -> Texture2D:
	if not Missoes.fotos.has(e):
		return null
	var nome: String = Missoes.fotos[e][0]
	if not _prontas.has(nome):
		var img := Image.load_from_file(pasta + nome) if FileAccess.file_exists(pasta + nome) else null
		_prontas[nome] = ImageTexture.create_from_image(img) if img else null
	return _prontas[nome]

## Anda com a tarefa. Verdade se acabou agora.
static func conferir() -> bool:
	for p: int in METAS:
		if quantos() >= METAS[p]:
			Missoes.avancar(MISSAO, p)
	return Missoes.feita(MISSAO)

static func estrela(onde: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		p.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * r * (1.0 if i % 2 == 0 else 0.42))
	onde.draw_colored_polygon(p, cor)

# ---------- o esconderijo ----------

func montar(c: Node3D) -> void:
	campo = c
	l = c.lugares
	c.add_child(self)
	var g := l._grupo(LUGAR, atan2(Mundo.CAMPINA.x - LUGAR.x, Mundo.CAMPINA.y - LUGAR.y))      # +z olha para a campina
	var mad := Sala.velho("madeira")
	for x: float in [-1.35, 1.35]:
		l._bloco(g, Vector3(x, 0.9, 0.7), Vector3(0.08, 1.95, 0.08), mad)
	l._bloco(g, Vector3(0, 1.84, 0.7), Vector3(2.9, 0.07, 0.07), mad, false)
	_lona(g)
	Restos.corpo(g, Vector3(-0.55, 0, -0.05), 0.25, "Bento", false, true)
	l._modelo(g, "Caixote", Vector3(0.85, 0, -0.35), Vector3(0, 0.3, 0), 0.75)
	_tripe(g, Vector3(0.45, 0, 1.15))
	_luz = l._luz(g, Vector3(0.85, 1.05, -0.2), Color(1.0, 0.72, 0.38), 1.5, 7.5)
	l._bola(g, Vector3(0.85, 0.72, -0.35), 0.06, l._cor(Color(1.0, 0.72, 0.38), 3.5))
	_varal()
	pegar = l._ponto(g, Vector3(0.45, 1.2, 1.15), "Pegar a câmera", 0.0, 2.4)
	pegar.set_meta("fora_da_conta", true)
	pegar.usado.connect(_pegou)
	repor()

## A lona vai da travessa ate o chao, atras, com um pano de cada lado.
func _lona(g: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := func(u: float, v: float) -> Vector3:      # u ao longo da travessa, v da frente para o chao
		return Vector3(lerpf(-1.5, 1.5, u), lerpf(1.88, 0.0, v) - 0.16 * sin(v * PI) * (0.6 + 0.4 * sin(u * 9.0)), lerpf(0.85, -1.5, v) + 0.05 * sin(u * 14.0 + v * 5.0))
	var quads := []
	for i in 14:
		for j in 8:
			quads.append([p.call(i / 14.0, j / 8.0), p.call((i + 1) / 14.0, j / 8.0), p.call((i + 1) / 14.0, (j + 1) / 8.0), p.call(i / 14.0, (j + 1) / 8.0)])
	for lado: float in [0.0, 1.0]:
		for j in 8:
			var a: Vector3 = p.call(lado, j / 8.0)
			var b: Vector3 = p.call(lado, (j + 1) / 8.0)
			quads.append([a, b, Vector3(b.x, 0, b.z), Vector3(a.x, 0, a.z)] if j > 1 else [a, b, b, a])
	for q: Array in quads:
		for i: int in [0, 1, 2, 0, 2, 3]:
			var v: Vector3 = q[i]
			st.set_uv(Vector2(v.x + v.z, v.y) * 0.6)
			st.set_color(Color(0.27, 0.28, 0.17) * (0.62 + 0.30 * clampf(v.y, 0, 1) + 0.10 * sin(v.x * 7.0 + v.y * 4.0)))
			st.add_vertex(v)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	l._malha(g, st.commit(), Vector3.ZERO, m)

func _tripe(g: Node3D, p: Vector3) -> void:
	var ferro := l._cor(Color(0.10, 0.10, 0.11), 0, 0.5)
	for i in 3:
		var pe := Vector3(cos(i * TAU / 3 + 0.5) * 0.36, 0, sin(i * TAU / 3 + 0.5) * 0.36)
		var topo := Vector3(0, 1.08, 0)
		var f := l._roda(g, p + (pe + topo) / 2, 0.014, pe.distance_to(topo), ferro)
		f.basis = Basis(Quaternion(Vector3.UP, (topo - pe).normalized()))
	_maquina = Node3D.new()
	_maquina.position = p + Vector3(0, 1.17, 0)
	_maquina.rotation.x = 0.06
	g.add_child(_maquina)
	var couro := l._cor(Color(0.07, 0.06, 0.055), 0, 0.7)
	var prata := l._cor(Color(0.48, 0.47, 0.44), 0, 0.35)
	l._bloco(_maquina, Vector3.ZERO, Vector3(0.19, 0.11, 0.075), couro, false)
	l._bloco(_maquina, Vector3(0, 0.066, 0), Vector3(0.19, 0.024, 0.070), prata, false)
	l._bloco(_maquina, Vector3(0, 0.092, 0), Vector3(0.07, 0.035, 0.06), prata, false)
	for q: Array in [[0.052, 0.05, 0.06], [0.044, 0.10, 0.10], [0.050, 0.06, 0.17]]:      # a lente, em aneis
		var a := l._roda(_maquina, Vector3(0, 0, q[2]), q[0], q[1], ferro)
		a.rotation.x = PI / 2
	l._bola(_maquina, Vector3(0, 0, 0.185), 0.042, l._cor(Color(0.10, 0.16, 0.24), 0.25, 0.08), 0.35)

## Doze retratos num varal, virados para a estrada, e um pregador vazio.
func _varal() -> void:
	var g := l._grupo(LUGAR + Vector2(0.2, 3.1), 0.12)
	var mad := Sala.velho("madeira")
	for x: float in [-1.75, 1.75]:
		l._bloco(g, Vector3(x, 0.95, 0), Vector3(0.07, 2.1, 0.07), mad)
	var preg := l._cor(Color(0.55, 0.44, 0.26), 0, 0.9)
	var papel := l._cor(Color(0.50, 0.47, 0.39), 0.0, 0.9)
	var i := 0
	for y: float in [1.92, 1.42]:
		l._bloco(g, Vector3(0, y, 0), Vector3(3.5, 0.012, 0.012), l._cor(Color(0.55, 0.50, 0.40), 0, 0.9), false)
		for k in (7 if y > 1.5 else 6):
			var x := -1.5 + k * 0.5 + (0.0 if y > 1.5 else 0.25)
			l._bloco(g, Vector3(x, y, 0.012), Vector3(0.018, 0.06, 0.02), preg, false)
			var e: String = Caderno.ORDEM[i]
			i += 1
			if e == FALTAVA:
				continue
			var n := Node3D.new()
			n.position = Vector3(x, y - 0.19, 0.014)
			n.rotation = Vector3(0.05 * sin(i * 2.1), 0.10 * sin(i * 1.7), 0.05 * sin(i * 3.3))
			g.add_child(n)
			l._bloco(n, Vector3.ZERO, Vector3(0.43, 0.32, 0.004), papel, false)
			var m := StandardMaterial3D.new()
			m.albedo_texture = load("res://texturas/otto_%s.jpg" % e)
			m.roughness = 0.6
			m.emission_enabled = true                  # o papel claro aparece um pouco no escuro
			m.emission_texture = m.albedo_texture
			m.emission_energy_multiplier = 0.10
			var q := QuadMesh.new()
			q.size = Vector2(0.39, 0.268)
			l._malha(n, q, Vector3(0, 0.006, 0.004), m)
			var v := l._ponto(g, Vector3(x, 1.2, 0.3), "Ver a fotografia", 0.0, 1.7)
			v.cede = true
			v.usado.connect(func() -> void:
				if not campo.mostrar({"tipo": "foto", "titulo": tr("%s, por Otto") % tr(Caderno.PAGINAS[e][0]), "tex": "otto_" + e, "verso": OTTO[e]}):
					campo.legenda.emit(OTTO[e], 5.0))
	l._luz(g, Vector3(0, 1.7, 1.1), Color(1.0, 0.80, 0.50), 1.1, 4.5)
	l._bloco(g, Vector3(1.75, 2.02, 0.10), Vector3(0.12, 0.16, 0.12), l._cor(Color(1.0, 0.66, 0.30), 1.6), false)

func repor() -> void:
	pegar.ativo = Missoes.passo[MISSAO] <= 0
	_maquina.visible = pegar.ativo

func levando() -> Array:
	return [tr("Retratos") + "  " + str(quantos()) + "/13"] if Missoes.passo[MISSAO] >= 1 and not Missoes.feita(MISSAO) else []

func _pegou() -> void:
	Missoes.achar(MISSAO)
	if not Missoes.avancar(MISSAO, 0):
		return
	campo.davi._tocar(Kit.som("item"), -6, 0.9)
	campo.legenda.emit("“Onze meses, doze retratos. Falta o que anda em bando.” — Otto\nA última foto da câmera é um Deinonychus, a dois metros, olhando para a lente.", 8.0)
	repor()
	campo.abrigar(LUGAR + Vector2(0.4, 5.2))

func vigiar(p: Vector3) -> void:
	if Missoes.passo[MISSAO] < 0 and Vector2(p.x, p.z).distance_to(LUGAR) < 11 and campo.licoes.em == "" and not campo.em_perigo():
		Missoes.achar(MISSAO)
		campo.legenda.emit("Fotografias num varal. Alguém morava aqui.", 5.0)
