class_name Encontros
extends Node3D
## O primeiro encontro com um animal: uma cena curta, uma vez por especie em cada jogo salvo, que da para pular.
## O mundo inteiro pausa enquanto ela roda: ninguem ataca, e nenhuma conversa anda sem o jogador.
## O animal da cena e o que esta ali mesmo. Quando ela acaba, ele continua de onde estava.

signal comecou(especie: String)
signal acabou(especie: String)

## especie: [mais perto, mais longe, quanto o jogador precisa estar virado para ele]
const QUANDO := {"trex": [16.0, 52.0, 0.25], "brachiosaurus": [11.0, 42.0, 0.55], "compsognathus": [1.8, 11.0, 0.60],
	"spinosaurus": [10.0, 44.0, 0.70], "carnotaurus": [17.0, 48.0, 0.45], "quetzalcoatlus": [14.0, 38.0, 0.40], "deinonychus": [11.3, 25.0, 0.80], "triceratops": [15.0, 34.0, 0.60], "dilophosaurus": [9.0, 36.0, 0.65]}
const FRASE := {"trex": "Dono do campo aberto", "brachiosaurus": "Quarenta toneladas, nenhuma pressa", "compsognathus": "Pequeno. Curioso. Nunca sozinho.",
	"spinosaurus": "A água é dele", "carnotaurus": "Corre reto. Não sabe parar.", "quetzalcoatlus": "A sombra chega antes dele", "deinonychus": "Um se mostra. Dois dão a volta.", "triceratops": "Três chifres entre você e o filhote", "dilophosaurus": "Foge da luz. Nunca vem sozinho.", "cerca": "Só a cerca entre vocês"}
## A da cerca abre o jogo: o T. rex ainda tem a sua, no campo aberto.
const NA_CERCA := "cerca"
const PULAR := ["pegar", "saltar", "confirmar", "pausa"]

var cena: Regiao
var ui: Interface
var em_cena := ""
var plano := 0                   # em que tomada esta: usado pelos testes e pelas fotos
var olho: Camera3D
var _pulou := false
var _relogio := 0.0
var _visto := 0.0
var _espera := 3.0               # nada acontece logo ao chegar
var _outra := false              # outra cena de cinema esta rodando
var _treme := 0.0
var _leva := Callable()          # o que ele carrega, a cada quadro
var _olha := Callable()          # para onde a camera aponta, a cada quadro
var _volta := Callable()         # poe o animal de volta onde estava
var _soltos: Array = []          # quem continua se mexendo com o mundo parado: [no, modo de antes]
var _coisas: Array[Node] = []    # o que so existe durante a cena
var _aparados: Array[Node3D] = []  # o que some durante a cena
var _filmando := false
var _tinha := true
var _tela := CanvasLayer.new()
var _barras: Array[ColorRect] = []
var _nome := Label.new()
var _frase := Label.new()
var _dica := Label.new()

static func criar(c: Regiao, i: Interface = null) -> Encontros:
	var e := Encontros.new()
	e.cena = c
	e.ui = i
	c.add_child(e)
	return e

## Em que lugares cada um tem a sua cena. Dentro de casa e nas travessias, que ja sao cinema, nao.
static func serve(c: Regiao) -> bool:
	return c is Campo or c is Vale and not c is Travessia and not c is Migracao or c.get_script() in [Aldeia, Planicie, Cidade, Centro, Pantano, Cerca]

func _ready() -> void:
	add_to_group("encontros")
	process_mode = Node.PROCESS_MODE_ALWAYS
	cena.cinema.connect(func(sim: bool) -> void: _outra = sim)
	_tela.layer = 5
	_tela.visible = false
	add_child(_tela)
	for k in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.set_anchors_preset(Control.PRESET_BOTTOM_WIDE if k else Control.PRESET_TOP_WIDE)
		_tela.add_child(b)
		_barras.append(b)
	for q: Array in [[_nome, 40, -178.0, Color(0.93, 0.89, 0.80)], [_frase, 19, -124.0, Color(0.78, 0.74, 0.66)], [_dica, 15, -40.0, Color(0.62, 0.60, 0.56)]]:
		var r: Label = q[0]
		r.add_theme_font_size_override("font_size", q[1])
		r.add_theme_color_override("font_color", q[3])
		r.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		r.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		r.offset_left = 74
		r.offset_right = -46
		r.offset_top = q[2]
		_tela.add_child(r)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _exit_tree() -> void:
	if em_cena != "":
		get_tree().paused = false

static func visto(e: String) -> bool:
	return Missoes.tem("encontro_" + e)

# ---------- a hora certa ----------

func _physics_process(dt: float) -> void:
	if em_cena != "" or get_tree().paused:
		return
	_espera -= dt
	if _espera > 0 or not _livre():
		_visto = 0.0
		return
	if cena is Cerca:
		if not visto(NA_CERCA) and Missoes.passo["cerca"] == 0 and cena.davi.global_position.z < Cerca.PORTAO.y + 9.5:
			rodar(cena.visita, NA_CERCA)
		return
	var quem := _quem()
	_visto = _visto + dt if quem else 0.0
	if _visto > 0.4:
		_visto = 0.0
		rodar(quem)

## Nada de cena no meio de um ataque, de outra cena, de uma escada ou com um ovo nos bracos.
func _livre() -> bool:
	var d := cena.davi
	if _outra or not d or not d.controle or d.morto or d.carregando or d.cam.zoom or d.agua > 0.6 or not d.mov.no_chao or not d.cam.current:
		return false
	if cena is Campo and cena.licoes.em != "":           # no meio de uma licao, nao
		return false
	if cena.has_method("em_perigo") and cena.em_perigo() or cena.get("bando") and cena.bando.ativo:
		return false
	for p: Node in get_tree().get_nodes_in_group("animais"):
		if p is Predador and p.ativo and (p.estado in [Predador.ALERTA, Predador.ATAQUE] or p.atencao > 0.6 and p.distancia(d.global_position) < 40):
			return false
	return true

func _quem() -> Vulto:
	var d := cena.davi
	for e: String in QUANDO:
		if visto(e):
			continue
		var melhor: Vulto = null
		for v: Node in get_tree().get_nodes_in_group("animais"):
			if v is Vulto and v.especie == e and _pode(v) and (not melhor or v.distancia(d.global_position) < melhor.distancia(d.global_position)):
				melhor = v
		if melhor:
			return melhor
	return null

func _pode(v: Vulto) -> bool:
	var nada: bool = v is Espino and v.nadando
	if not v.is_visible_in_tree() or v.ocupado or v.passo != "" and not nada or not v.is_physics_processing() or v.has_meta("sem_cena") or v.scale.x < 0.8 or not v.anim.current_animation in ["Parado", "Andar", "Nadar"]:
		return false
	if v is Predador and (not v.ativo or v.estado != Predador.ROTINA):
		return false
	if v is Espino and (not nada or cena.davi.agua > 0.0 or v.fundura.call(v.global_position.x, v.global_position.z) < 2.2):
		return false                                 # da margem, com ele no fundo
	if v.especie == "deinonychus" and not (cena is Campo and v == cena._rapt_ativo and cena.na_trilha(v.global_position)):
		return false                                 # so o que espreita entre as arvores, na trilha
	if v.especie == "dilophosaurus" and not (cena is Campo and v in cena.fauna.cacadores):
		return false                                 # os das missoes tem a sua propria historia
	if v.especie == "triceratops":                   # so o pai de uma familia em paz
		var fam := _familia()
		if not fam or v != fam.macho or fam.estado != Chifres.CALMO or fam.raiva > 0.25 or fam.filhote.ocupado and fam.filhote.passo != "":
			return false
	var q: Array = QUANDO[v.especie]
	var d := v.distancia(cena.davi.global_position)
	if d < q[0] or d > q[1]:
		return false
	var c := cena.davi.cam.global_transform
	var alvo := v.global_position + Vector3.UP * v.centro()
	if nada:                                         # so a vela esta de fora
		alvo.y = v.agua + 0.6
	var plano_ := ((alvo - c.origin) * Vector3(1, 0, 1)).normalized()
	return plano_.dot((-c.basis.z * Vector3(1, 0, 1)).normalized()) > q[2] and _ve(c.origin, alvo, v)

func _ve(de: Vector3, ate: Vector3, v: Vulto = null) -> bool:
	var r := PhysicsRayQueryParameters3D.create(de, ate, 1, [cena.davi.get_rid()])
	var h := cena.get_world_3d().direct_space_state.intersect_ray(r)
	return h.is_empty() or v != null and v.is_ancestor_of(h.collider)

# ---------- a cena ----------

func rodar(v: Vulto, qual := "") -> void:
	var e := qual if qual != "" else v.especie
	em_cena = e
	Missoes.itens["encontro_" + e] = true
	_pulou = false
	_relogio = 0.0
	plano = 0
	_treme = 0.0
	var d := cena.davi
	_tinha = d.controle
	d.controle = false
	get_tree().paused = true
	_soltar_do_tempo(v)
	olho = Camera3D.new()
	olho.near = 0.05
	olho.far = 1500
	olho.fov = d.cam.fov
	olho.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(olho)
	olho.global_transform = d.cam.global_transform
	olho.make_current()
	_abrir_tela()
	comecou.emit(e)
	match e:
		"trex": await _rex(v)
		"brachiosaurus": await _gigante(v)
		"compsognathus": await _pequeno(v)
		"spinosaurus": await _do_lago(v)
		"carnotaurus": await _investida(v)
		"quetzalcoatlus": await _da_lua(v)
		"deinonychus": await _o_cerco(v)
		"triceratops": await _o_muro(v)
		"dilophosaurus": await _a_lanterna(v)
		NA_CERCA: await _do_outro_lado(v)
	_fechar(v)

## Os mansos e o ambiente seguem vivos; os cacadores, as conversas e os relogios das missoes param.
func _soltar_do_tempo(v: Vulto) -> void:
	_soltos.clear()
	for n: Node in get_tree().get_nodes_in_group("animais"):
		if n is Vulto and (n == v or not n is Predador and n.distancia(v.global_position) < 60):
			_soltos.append([n, n.process_mode, n.is_physics_processing()])
			n.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in cena.get_children():
		if n is AudioStreamPlayer and n.playing or cena is Cerca and n is AudioStreamPlayer3D and n in cena._zumbido:
			_soltos.append([n, n.process_mode, false])
			n.process_mode = Node.PROCESS_MODE_ALWAYS
	v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # a cena o move a cada quadro
	v.set_physics_process(false)                     # quem manda nele agora e a cena
	v.parar()

func _fechar(v: Vulto) -> void:
	if not is_inside_tree():
		return
	var e := em_cena
	for q: Array in _soltos:
		if is_instance_valid(q[0]):
			q[0].process_mode = q[1]
			if q[0] is Vulto:
				q[0].set_physics_process(q[2])
	if is_instance_valid(v):
		if _volta.is_valid():
			_volta.call()
		v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		v.reset_physics_interpolation()
		v.vida.forcado = false
		v.vida.gesto = Vector2.ZERO
		v.vida.boca = 0.0
		v.anim.speed_scale = 1.0
		if v is Predador:                            # ele nao guarda nada da cena contra o jogador
			v.atencao = 0.0
			v.ultimo = Vector3.INF
	for n in _coisas:
		if is_instance_valid(n):
			n.queue_free()
	_coisas.clear()
	for m in _aparados:
		if is_instance_valid(m):
			m.visible = true
	_aparados.clear()
	_olha = Callable()
	_leva = Callable()
	_volta = Callable()
	var d := cena.davi
	d.mostrar_corpo(d.cam._visivel)
	d.cam.make_current()
	olho.queue_free()
	d.controle = _tinha
	if cena is Campo:
		cena._tregua = maxf(cena._tregua, 10.0)
	_fechar_tela()
	get_tree().paused = false
	em_cena = ""
	_espera = 14.0                                   # uma de cada vez
	Caderno.observar(v.especie if is_instance_valid(v) else e, 0.25)
	acabou.emit(e)

func _process(dt: float) -> void:
	if em_cena == "":
		return
	_relogio += dt
	_treme = maxf(0.0, _treme - dt * 0.7)
	if _leva.is_valid():
		_leva.call()
	if cena._lago_mat:                               # os aneis na agua seguem com o mundo parado
		cena._lago_mat.set_shader_parameter("agora", Time.get_ticks_msec() / 1000.0)
	if _olha.is_valid():
		var t: Transform3D = _olha.call(_relogio)
		var s: float = _treme * _treme * Opcoes.v.tremor
		olho.global_transform = t * Transform3D(Basis.from_euler(Vector3(sin(_relogio * 41.0) * 0.012, sin(_relogio * 33.0) * 0.009, sin(_relogio * 27.0) * 0.010) * s), Vector3.UP * sin(_relogio * 47.0) * 0.02 * s)

func _input(e: InputEvent) -> void:
	if em_cena == "":
		return
	if e is InputEventKey or e is InputEventMouse or e is InputEventJoypadButton or e is InputEventJoypadMotion:
		if _relogio > 0.3 and PULAR.any(func(a: String) -> bool: return InputMap.has_action(a) and e.is_action_pressed(a)):
			_pulou = true
		get_viewport().set_input_as_handled()

func _ate(t: float) -> bool:
	while is_inside_tree() and _relogio < t and not _pulou:
		await get_tree().process_frame
	return is_inside_tree() and not _pulou

func _tomada(n: int, camera: Callable, fov: float) -> void:
	plano = n
	_olha = camera
	olho.fov = fov

# ---------- a tela ----------

func _abrir_tela() -> void:
	if ui:
		_filmando = ui.filmando
		ui.filmar(true)
	_tela.visible = true
	for b in _barras:
		b.offset_top = 0
		b.offset_bottom = 0
	_nome.modulate.a = 0
	_frase.modulate.a = 0
	_dica.text = Idioma.t("[E] pular")
	_dica.modulate.a = 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_barras[0], "offset_bottom", 74.0, 0.5)
	tw.tween_property(_barras[1], "offset_top", -74.0, 0.5)
	tw.tween_property(_dica, "modulate:a", 0.8, 0.6)

func _apresentar(e: String) -> void:
	_nome.text = Caderno.PAGINAS["trex" if e == NA_CERCA else e][0]
	_frase.text = Idioma.t(FRASE[e])
	var tw := create_tween().set_parallel()
	tw.tween_property(_nome, "modulate:a", 1.0, 0.5)
	tw.tween_property(_frase, "modulate:a", 1.0, 0.7).set_delay(0.25)

func _fechar_tela() -> void:
	_tela.visible = false
	if ui:
		ui.filmar(_filmando)

# ---------- ferramentas ----------

func _cabeca(v: Vulto) -> Vector3:
	var s: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
	return s.global_transform * s.get_bone_global_pose(s.find_bone("cabeca")).origin

func _chao(p: Vector3, y := 0.0) -> Vector3:
	return Vector3(p.x, cena.altura(p.x, p.z) + y, p.z)

static func _mira(de: Vector3, para: Vector3) -> Transform3D:
	return Transform3D(Basis(), de).looking_at(para)

## Um lugar com vista livre para o alvo, a tantos metros, o mais perto possivel do rumo pedido.
func _vaga(alvo: Vector3, rumo: Vector3, longe: float, alto: float, v: Vulto) -> Vector3:
	var melhor := Vector3.INF
	for giro: float in [0.0, 0.3, -0.3, 0.6, -0.6, 1.0, -1.0, 1.5, -1.5, 2.1, -2.1, PI]:
		var p := _chao(alvo + rumo.rotated(Vector3.UP, giro) * longe, alto)
		if melhor == Vector3.INF:
			melhor = p
		if _ve(p, alvo, v):
			return p
	return melhor

## Onde por o jogador para ele ver este ponto: usado pelos testes e pelas fotos.
func livre_em_volta(q: Vector2, longe: float) -> Vector3:
	var alvo := _chao(Vector3(q.x, 0, q.y), 1.6)
	for k in 24:
		var p := _chao(alvo + Vector3(0, 0, longe).rotated(Vector3.UP, k * TAU / 24), 1.6)
		var l := ((alvo - p) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP)
		if _ve(p, alvo) and _ve(p + l * 0.6, alvo + l * 0.6) and _ve(p - l * 0.6, alvo - l * 0.6) and (cena.desviar(p, 0.6) as Vector3).distance_to(p) < 0.05:
			return p - Vector3.UP * 1.55
	return _chao(alvo + Vector3(0, 0, longe), 0.05)

func _coisa(n: Node3D, p: Vector3) -> Node3D:
	add_child(n)
	n.global_position = p
	_coisas.append(n)
	return n

## A camera nunca fica debaixo da agua.
func _fora_da_agua(p: Vector3, y: float) -> Vector3:
	return Vector3(p.x, maxf(p.y, cena.agua + y), p.z) if cena is Campo else p

## Some com o capim em volta da camera, ate a cena acabar.
func _aparar(p: Vector3) -> void:
	for m: MultiMeshInstance3D in cena._capim:
		if is_instance_valid(m) and m.visible and Vector2(m.global_position.x - p.x, m.global_position.z - p.z).length() < 24.0:
			m.visible = false
			_aparados.append(m)

## Um fio de luz fria no rosto do animal: sem ela, de noite, de perto so se ve um vulto.
func _luz(p: Vector3, alcance: float, forca := 1.5) -> void:
	var o := OmniLight3D.new()
	o.light_color = Color(0.74, 0.88, 0.95)
	o.omni_range = alcance
	o.omni_attenuation = 0.7
	o.light_volumetric_fog_energy = 0.0
	o.light_energy = 0.0
	_coisa(o, p)
	create_tween().tween_property(o, "light_energy", forca, 0.5)

func _virar(v: Vulto, para: Vector3, s: float) -> void:
	var a := atan2(-(para.x - v.global_position.x), -(para.z - v.global_position.z))
	create_tween().tween_property(v, "rotation:y", v.rotation.y + angle_difference(v.rotation.y, a), s).set_trans(Tween.TRANS_SINE)

func _som(nome: String, p: Vector3, db: float, tom := 1.0) -> void:
	var a := Kit.fonte3d(self, 140, db)
	a.global_position = p
	a.stream = Kit.som(nome)
	a.pitch_scale = tom
	a.play()
	a.finished.connect(a.queue_free)

# ---------- T. rex ----------

## A poca treme, os passaros fogem, ele vira a cabeca e ruge.
func _rex(v: Vulto) -> void:
	var d := cena.davi
	var ate_ele := ((v.global_position - d.global_position) * Vector3(1, 0, 1)).normalized()
	var onde := _chao(d.global_position + ate_ele * 1.7, 0.03)
	var poca := MeshInstance3D.new()
	var disco := PlaneMesh.new()
	disco.size = Vector2(2.6, 2.0)
	poca.mesh = disco
	var agua := ShaderMaterial.new()
	agua.shader = load("res://scripts/poca.gdshader")
	poca.material_override = agua
	_coisa(poca, onde)
	var nx := cena.altura(onde.x - 0.5, onde.z) - cena.altura(onde.x + 0.5, onde.z)
	var nz := cena.altura(onde.x, onde.z - 0.5) - cena.altura(onde.x, onde.z + 0.5)
	poca.global_basis = Basis(Quaternion(Vector3.UP, Vector3(nx, 1, nz).normalized()))
	# 1: a agua, aos pes dele
	var de := onde - ate_ele * 1.05 + Vector3.UP * 0.62
	_tomada(1, func(t: float) -> Transform3D: return _mira(de + ate_ele * t * 0.07, onde + ate_ele * 0.10), 50)
	for i in 2:
		if not await _ate(0.25 + i * 0.75):
			return
		_som("pisada", onde + ate_ele * 9.0, 2.0 + i * 3.0, 0.85)
		agua.set_shader_parameter("batida", _relogio)
		create_tween().tween_method(func(k: float) -> void: agua.set_shader_parameter("idade", k), 0.0, 1.4, 1.4)
		_treme = 0.7 + i * 0.35
	if not await _ate(1.65):
		return
	# 2: por cima do ombro, com ele ao fundo; a camera se aproxima
	d.mostrar_corpo(true)
	for n: Node in get_tree().get_nodes_in_group("animais"):      # nenhuma manada pasta calma ao lado dele
		if n is Vulto and n != v and n.visible and n.distancia(v.global_position) < 20:
			n.visible = false
			_aparados.append(n)
	_revoada(v)
	v.anim.play("Parado", 0.3)
	_virar(v, d.global_position, 1.7)
	v.vida.forcado = true
	var lado := ate_ele.cross(Vector3.UP)
	var alvo := v.global_position + Vector3.UP * v.centro() * 1.05
	var tras := Vector3.INF
	for s: float in [0.75, -0.75, 1.5, -1.5]:
		var p := _chao(d.global_position - ate_ele * 2.5 + lado * s, 1.95)
		if tras == Vector3.INF or _ve(p, alvo, v) and not _ve(tras, alvo, v):
			tras = p
	if not _ve(d.global_position + Vector3.UP * 1.7, tras):        # parede ou tronco nas costas: dos olhos dele
		tras = d.cam.global_position
		d.mostrar_corpo(false)
	var ini := _relogio
	_tomada(2, func(t: float) -> Transform3D:
		olho.fov = lerpf(46, 25, smoothstep(0.1, 2.0, t - ini))
		return _mira(tras, alvo), 46)
	v.falar("ronco", 8)
	if not await _ate(3.55):
		return
	# 3: de perto e de baixo, o rugido
	d.mostrar_corpo(false)
	var cab := _cabeca(v)
	var f := v.frente()
	var perto := _vaga(cab, f.rotated(Vector3.UP, 0.42), 5.6, 1.7, v)
	_aparar(perto)
	_luz(perto + Vector3.UP * 2.2, 10.0)
	ini = _relogio
	v.anim.speed_scale = 1.15
	v.agir("Rugir", "rugido", 13)
	_apresentar("trex")
	_tomada(3, func(t: float) -> Transform3D:
		var q := cab.lerp(_cabeca(v), 0.55)
		return _mira(perto + (q - perto).normalized() * (t - ini) * 0.18, q + Vector3.DOWN * 0.25), 58)
	for k in 5:
		if not await _ate(4.0 + k * 0.42):
			return
		_treme = maxf(_treme, 1.7 - k * 0.12)
	await _ate(6.5)

## Aves pretas saem das copas em volta dele.
func _revoada(v: Vulto) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		for q: Vector3 in [Vector3(0, 0, -0.10), Vector3(s * 0.42, 0, 0.06), Vector3(0, 0, 0.12)]:
			st.add_vertex(q)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ave.gdshader")
	st.set_material(m)
	var malha := st.commit()
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in 22:
		var a := MeshInstance3D.new()
		a.mesh = malha
		var p := v.global_position + Vector3(r.randf_range(-9, 9), r.randf_range(5, 8), r.randf_range(-7, 7))
		_coisa(a, p)
		var vai := Vector3(r.randf_range(-1, 1), r.randf_range(0.5, 1.1), r.randf_range(-1, 1)).normalized()
		a.look_at(p + vai * Vector3(1, 0.2, 1))
		a.scale = Vector3.ONE * r.randf_range(0.9, 1.5)
		create_tween().tween_property(a, "global_position", p + vai * r.randf_range(22, 34), 3.4).set_delay(r.randf() * 0.35)
	_som("asas", v.global_position + Vector3.UP * 6, 6)

# ---------- Brachiosaurus ----------

## A camera sobe pelo pescoco ate a copa; ele arranca um galho, e as folhas caem no jogador.
func _gigante(v: Vulto) -> void:
	var d := cena.davi
	v.anim.play("Parado", 0.0)
	v.anim.seek(0.0, true)
	v.anim.speed_scale = 0.5
	await get_tree().process_frame
	await get_tree().process_frame
	var f := v.frente()
	var cab := _cabeca(v)
	var e := v.scale.x
	# a arvore de que ele come: a ponta dos galhos chega a boca, e o tronco fica longe para a copa nao tapar a cabeca
	var arv := MeshInstance3D.new()
	arv.mesh = Kit.malha("arvore2")
	arv.rotation.y = 0.7
	var tam := clampf((cab.y - _chao(cab + f * 3.0).y) / (16.6 * 0.60), 0.5, 1.4)
	var copa := 0.0                                  # ate onde os galhos vao, na altura da boca e virados para ele
	for p: Vector3 in arv.mesh.get_faces():
		var q := (arv.basis * p) * tam
		if absf(q.y - (cab.y - _chao(cab + f * 3.0).y)) < 0.7 and (q * Vector3(1, 0, 1)).normalized().dot(-f) > 0.9:
			copa = maxf(copa, Vector2(q.x, q.z).length())
	var pe := _chao(cab + f * (0.95 * e + maxf(copa - 1.5 * e, 0.45)))
	_coisa(arv, pe)
	arv.scale = Vector3.ONE * tam
	var lado := f.cross(Vector3.UP) * (1.0 if f.cross(Vector3.UP).dot(d.global_position - v.global_position) > 0 else -1.0)
	# 1: do peito a cabeca
	_luz(cab + lado * 5.0 * e + f * 1.0 + Vector3.UP * 2.5, 13.0 * e)
	var peito := v.global_position + f * 1.5 * e + Vector3.UP * 3.0 * e
	var baixo := _vaga(peito, (lado - f * 0.15).normalized(), 10.0 * e, 1.0, v)
	var alto := Vector3(baixo.x, cab.y - 1.2, baixo.z).lerp(Vector3(cab.x, cab.y - 1.2, cab.z), 0.18)
	_tomada(1, func(t: float) -> Transform3D:
		var k := smoothstep(0.15, 2.5, t)
		return _mira(baixo.lerp(alto, k), peito.lerp(_cabeca(v) + f * 0.8 * e, k)), 56)
	create_tween().tween_property(v.vida, "gesto", Vector2(0, 0.30), 1.6).set_trans(Tween.TRANS_SINE)
	v.falar("canto_gigante", 8)
	if not await _ate(2.6):
		return
	# 2: a mordida
	var c2 := _cabeca(v)
	var cam2 := c2 + lado * 4.8 * e - f * 0.5 * e + Vector3.DOWN * 0.9 * e
	var ini := _relogio
	_tomada(2, func(t: float) -> Transform3D: return _mira(cam2 - lado * (t - ini) * 0.25, _cabeca(v) + f * 0.75 * e), 48)
	_apresentar("brachiosaurus")
	create_tween().tween_property(v.vida, "boca", 0.42, 0.45)
	if not await _ate(3.15):
		return
	create_tween().tween_property(v.vida, "boca", 0.10, 0.14)
	var galho := _galho(v)
	_som("estalo_mata", c2, 8)
	if not await _ate(3.35):
		return
	var tw := create_tween().set_trans(Tween.TRANS_BACK)          # o puxao
	tw.tween_property(v.vida, "gesto", Vector2(0.34, 0.06), 0.32)
	tw.tween_property(v.vida, "gesto", Vector2(0.10, 0.16), 0.7)
	var tr := create_tween()
	tr.tween_property(arv, "rotation:z", 0.05, 0.12)
	for k: float in [-0.04, 0.025, -0.012, 0.0]:
		tr.tween_property(arv, "rotation:z", k, 0.22)
	_som("folhas", c2, 8, 0.8)
	_folhas(c2 + f * 1.6, 2.6, 160)
	for k in 3:                                                  # mastiga
		if not await _ate(3.8 + k * 0.32):
			return
		create_tween().tween_property(v.vida, "boca", 0.04 if k % 2 else 0.22, 0.25)
		_som("mastiga", c2, 2, 0.7)
	if not await _ate(4.6):
		return
	# 3: dos olhos do jogador, la embaixo, com as folhas chegando
	galho.visible = true
	var eu := d.cam.global_position
	var ate := (_cabeca(v) - eu).normalized()
	_folhas(eu + (ate * Vector3(1, 0, 1)).normalized() * 1.9 + Vector3.UP * 1.9, 1.7, 90, 0.6)
	ini = _relogio
	_tomada(3, func(t: float) -> Transform3D:
		olho.fov = lerpf(48, 44, smoothstep(0, 1.4, t - ini))
		return _mira(eu, _cabeca(v).lerp(v.global_position + Vector3.UP * 3.0 * e, 0.35)), 48)
	await _ate(6.1)

## O galho na boca, no rumo da cabeca.
func _galho(v: Vulto) -> Node3D:
	var g := Node3D.new()
	for k in 3:
		var m := MeshInstance3D.new()
		m.mesh = Kit.malha("samambaia")
		m.position = Vector3(0, -0.05, 0.10 * k)
		m.rotation = Vector3(0.5 - 0.3 * k, 1.9 * k, 2.4 - 0.5 * k)
		m.scale = Vector3.ONE * (0.38 - 0.06 * k)
		g.add_child(m)
	_coisa(g, _cabeca(v))
	var o: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
	_leva = func() -> void:
		var t := o.global_transform * o.get_bone_global_pose(o.find_bone("cabeca"))
		var rumo := v.frente().rotated(Vector3.UP, v.vida.gesto.x)
		g.global_transform = Transform3D(Basis(), t.origin + (rumo * 0.52 + Vector3.UP * 0.34) * v.scale.x).looking_at(t.origin + rumo * 9.0)
	return g

func _folhas(p: Vector3, espalha: float, n: int, ja := 0.0) -> void:
	var c := CPUParticles3D.new()
	var st := SurfaceTool.new()                       # folha comprida, de ponta fina
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: Vector3 in [Vector3(0, 0.07, 0), Vector3(0.022, 0.01, 0.006), Vector3(-0.022, 0.01, 0.006), Vector3(0.022, 0.01, 0.006), Vector3(0, -0.06, 0), Vector3(-0.022, 0.01, 0.006)]:
		st.set_normal(Vector3.BACK)
		st.add_vertex(k)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.30, 0.42, 0.15)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	st.set_material(m)
	c.mesh = st.commit()
	c.amount = n
	c.lifetime = 4.0
	c.explosiveness = 0.75
	c.preprocess = ja
	c.one_shot = true
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(espalha, espalha * 0.35, espalha) * 0.5
	c.direction = Vector3.DOWN
	c.spread = 60
	c.gravity = Vector3(0.15, -1.1, 0.1)
	c.initial_velocity_min = 0.2
	c.initial_velocity_max = 0.9
	c.particle_flag_rotate_y = true
	c.angle_min = -180
	c.angle_max = 180
	c.angular_velocity_min = -260
	c.angular_velocity_max = 260
	c.scale_amount_min = 0.7
	c.scale_amount_max = 1.5
	_coisa(c, p)
	c.emitting = true

# ---------- Compsognathus ----------

## Fuca uma lata, prende o focinho, se solta, da com o jogador e foge com ela.
func _pequeno(v: Vulto) -> void:
	var d := cena.davi
	var para := ((d.global_position - v.global_position) * Vector3(1, 0, 1)).normalized()
	v.rotation.y = atan2(-para.x, -para.z) + 1.15            # de lado para a camera
	v.reset_physics_interpolation()
	var f := v.frente()
	var e := v.scale.x
	v.anim.play("Parado", 0.0)
	v.anim.seek(0.0, true)
	var lata := _lata()
	var chao := _chao(v.global_position + f * 0.52 * e, 0.045)
	_coisa(lata, chao)
	lata.global_basis = Basis.from_euler(Vector3(0, v.rotation.y + 0.25, 0))
	var meio := v.global_position + f * 0.35 * e + Vector3.UP * 0.27
	var cam1 := _vaga(meio, para, 1.75, 0.30, v)
	_tomada(1, func(t: float) -> Transform3D: return _mira(cam1.lerp(meio, t * 0.03), meio), 42)
	# 1: o focinho na lata
	v.anim.play("Baixar", 0.25)
	v.falar("pio", 2)
	for k in 3:
		if not await _ate(0.55 + k * 0.32):
			return
		_som("clique", chao, 4, 0.55 + k * 0.1)
		create_tween().tween_property(lata, "global_position", chao + f * 0.035 * (k + 1), 0.10)
	if not await _ate(1.5):
		return
	# 2: presa
	plano = 2
	v.anim.play("Parado", 0.3)
	_leva = _vestir.bind(v, lata, 0.085 * e)
	_som("chapa", chao, -8, 2.2)
	var tw := create_tween()
	for k in 5:
		tw.tween_property(v.vida, "gesto", Vector2(0.95 if k % 2 else -0.95, 0.35), 0.15)
	tw.tween_property(v.vida, "gesto", Vector2(0.0, 0.5), 0.14)
	for k in 3:
		if not await _ate(1.65 + k * 0.28):
			return
		_som("garra2", chao, 2, 1.7)
	if not await _ate(2.55):
		return
	# 3: ela voa, e ele da com o jogador
	plano = 3
	_leva = Callable()
	var solta := lata.global_position
	var voa := _chao(chao + f * 0.02 + para * 0.22, 0.045)
	var sobe := create_tween()
	sobe.tween_method(func(k: float) -> void:
		lata.global_position = solta.lerp(voa, k) + Vector3.UP * sin(k * PI) * 0.16
		lata.rotation = Vector3(k * 9.0, 0.4, k * 4.0), 0.0, 1.0, 0.42)
	sobe.tween_property(lata, "rotation", Vector3(0, v.rotation.y + 1.2, 0), 0.08)
	create_tween().tween_property(v.vida, "gesto", Vector2.ZERO, 0.2)
	if not await _ate(2.98):
		return
	_som("clique", voa, 8, 0.6)
	v.vida.forcado = true
	_virar(v, d.global_position, 0.3)
	_apresentar("compsognathus")
	if not await _ate(3.35):
		return
	v.agir("Alerta", "pio", 6)
	if not await _ate(4.35):
		return
	# 4: pega a lata e some
	plano = 4
	_virar(v, voa, 0.18)
	v.anim.play("Baixar", 0.12)
	if not await _ate(4.75):
		return
	_leva = _vestir.bind(v, lata, 0.085 * e)
	v.vida.forcado = false
	v._acao += 1
	v.ocupado = false
	var foge := v.global_position
	for giro: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
		foge = v.global_position - para.rotated(Vector3.UP, giro + 0.5) * 6.0
		if _ve(v.global_position + Vector3.UP * 0.25, foge + Vector3.UP * 0.25, v):
			break
	v.anim.play("Correr", 0.1)
	v.anim.speed_scale = 1.6
	v.falar("pio_grito", -6)
	_virar(v, foge, 0.16)
	var ini := _relogio
	var parte := v.global_position
	while is_inside_tree() and _relogio < 6.0 and not _pulou:
		var p := parte.move_toward(foge, maxf(0.0, _relogio - ini - 0.1) * 3.4)
		v.global_position = _chao(p)
		await get_tree().process_frame

## Uma lata de racao da Genesis, aberta de um lado, com a frente para -z.
func _lata() -> Node3D:
	var g := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.50, 0.47, 0.42)
	m.metallic = 0.7
	m.roughness = 0.42
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rot := StandardMaterial3D.new()
	rot.albedo_color = Color(0.55, 0.14, 0.09)
	rot.roughness = 0.75
	rot.cull_mode = BaseMaterial3D.CULL_DISABLED
	for q: Array in [[0.043, 0.12, m, true], [0.0442, 0.078, rot, false]]:
		var c := MeshInstance3D.new()
		var t := CylinderMesh.new()
		t.top_radius = q[0]
		t.bottom_radius = q[0]
		t.height = q[1]
		t.cap_top = false
		t.cap_bottom = q[3]
		t.radial_segments = 20
		t.material = q[2]
		c.mesh = t
		c.rotation.x = PI / 2                          # a boca vira para +z, onde esta o focinho
		g.add_child(c)
	var r := Label3D.new()
	r.text = "GENESIS"
	r.font_size = 34
	r.pixel_size = 0.0005
	r.outline_size = 0
	r.modulate = Color(0.92, 0.88, 0.78)
	r.position = Vector3(0, 0.0465, 0)
	r.rotation = Vector3(-PI / 2, PI / 2, 0)
	g.add_child(r)
	return g

## A lata enfiada no focinho, no rumo da cabeca.
func _vestir(v: Vulto, lata: Node3D, longe: float) -> void:
	var o: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
	var t := o.global_transform * o.get_bone_global_pose(o.find_bone("cabeca"))
	var rumo := t.basis.y.normalized()
	lata.global_transform = Transform3D(Basis(), t.origin + rumo * longe).looking_at(t.origin + rumo * (longe + 1.0), Vector3.UP if absf(rumo.y) < 0.95 else Vector3.RIGHT)

# ---------- na cerca: T. rex ----------

## O jogo abre com ele: vem da mata ate a cerca, encosta no fio, leva o choque, ruge e vai embora.
func _do_outro_lado(v: Vulto) -> void:
	var c := cena as Cerca
	var d := c.davi
	var x := Cerca.VISITA
	v.visible = true
	v.rotation.y = PI
	v.anim.play("Parado", 0.0)
	v.anim.seek(0.0, true)
	await get_tree().process_frame
	await get_tree().process_frame
	v.global_position = _chao(Vector3(x, 0, Cerca.LINHA - 20))
	var para := Cerca.LINHA - 0.28 - (_focinho(v) - v.global_position.z)      # para antes do fio
	var de := para - 9.0
	const ANDA := 2.95
	v.global_position = _chao(Vector3(x, 0, de))
	v.rotation.y = PI
	_volta = func() -> void:                         # quem pula tambem o ve indo embora
		v.parar()
		v.rotation.y = 0.0
		v.global_position = _chao(Vector3(x, 0, minf(v.global_position.z, para - 6.0)))
		v._acao += 1
		v.ocupado = false
		c.despedir()
	v.anim.play("Andar", 0.0)
	v.anim.speed_scale = ANDA / 2.66
	var parte := 0.55
	var recuo: Array[float] = [0.0]
	_leva = func() -> void:
		var z: float = minf(para, de + maxf(0.0, _relogio - parte) * ANDA) - recuo[0]
		var passa: float = _focinho(v) - v.global_position.z + z - (Cerca.LINHA - FOLGA)
		if passa > 0.0:                              # nada dele atravessa os fios: em vez disso, ele recua
			recuo[0] += passa
			z -= passa
		v.global_position = _chao(Vector3(x, 0, z))
	d.cam.yaw = atan2(d.global_position.x - x, d.global_position.z - Cerca.LINHA)
	d.cam.pitch = 0.0
	# 1: a placa, e o chao que bate
	var placa := Vector3(0, c.altura(0, Cerca.LINHA) + 2.35, Cerca.LINHA)
	var p1 := _chao(Vector3(1.5, 0, Cerca.LINHA + 3.6), 1.5)
	_tomada(1, func(t: float) -> Transform3D: return _mira(p1.lerp(placa, t * 0.05), placa + Vector3(-0.5, 0, 0)), 44)
	for k in 2:
		if not await _ate(0.35 + k * 0.82):
			return
		_passada(v, 0.75 + k * 0.4)
	if not await _ate(1.75):
		return
	# 2: por cima do ombro, com ele saindo da nevoa
	d.mostrar_corpo(true)
	var rumo := ((Vector3(x, 0, Cerca.LINHA) - d.global_position) * Vector3(1, 0, 1)).normalized()
	var lado := rumo.cross(Vector3.UP)
	var tras := Vector3.INF
	for s: float in [0.8, -0.8, 1.5, -1.5]:
		var p := _chao(d.global_position - rumo * 2.6 + lado * s, 1.95)
		if tras == Vector3.INF or _ve(p, _cabeca(v), v) and not _ve(tras, _cabeca(v), v):
			tras = p
	if not _ve(d.global_position + Vector3.UP * 1.7, tras):
		tras = d.cam.global_position
		d.mostrar_corpo(false)
	_tomada(2, func(t: float) -> Transform3D:
		olho.fov = lerpf(52, 27, smoothstep(1.9, 4.0, t))
		return _mira(tras, _cabeca(v) + Vector3.DOWN * 0.9), 52)
	for k in 3:
		if not await _ate(1.99 + k * 0.82):
			return
		_passada(v, 1.0 + k * 0.25)
	v.anim.play("Parado", 0.45)
	v.anim.speed_scale = 1.0
	if not await _ate(4.15):
		return
	# 3: o focinho desce ate o fio
	d.mostrar_corpo(false)
	var p3 := _chao(Vector3(x - 1.75, 0, Cerca.LINHA + 3.1), 2.5)
	_luz(p3 + Vector3(0.5, 2.0, 0.8), 9.0)
	_tomada(3, func(t: float) -> Transform3D: return _mira(p3 + Vector3(0.1, 0, -0.12) * (t - 4.15), _cabeca(v) + Vector3(0.1, -0.35, 0.6)), 52)
	create_tween().tween_property(v.vida, "gesto", Vector2(0.0, -0.62), 0.95).set_trans(Tween.TRANS_SINE)
	v.falar("ronco", 9)
	if not await _ate(5.2):
		return
	var toque := Vector3(x, c.altura(x, Cerca.LINHA) + 3.05, Cerca.LINHA)      # o arco salta do fio para o focinho
	_faiscar(toque)
	_treme = 1.1
	var tw := create_tween()
	tw.tween_property(v.vida, "gesto", Vector2(0.45, 0.0), 0.16)
	create_tween().tween_method(func(k: float) -> void: recuo[0] = maxf(recuo[0], k), recuo[0], recuo[0] + 0.7, 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(v.vida, "gesto", Vector2(0.0, 0.10), 0.5)
	if not await _ate(5.75):
		return
	# 4: o rugido, do lado de ca
	v.agir("Rugir", "rugido", 13)
	v.anim.speed_scale = 1.15
	_apresentar(NA_CERCA)
	var p4 := _chao(Vector3(x - 1.5, 0, Cerca.LINHA + 3.7), 1.35)
	var cab := _cabeca(v)
	_tomada(4, func(t: float) -> Transform3D:
		var q := cab.lerp(_cabeca(v), 0.55)
		return _mira(p4 + (q - p4).normalized() * (t - 5.75) * 0.2, q + Vector3.DOWN * 0.35), 60)
	for k in 5:
		if not await _ate(6.2 + k * 0.40):
			return
		_treme = maxf(_treme, 1.7 - k * 0.12)
	if not await _ate(8.15):
		return
	# 5: dos olhos do jogador, ele da as costas e some na nevoa
	v._acao += 1
	v.ocupado = false
	v.vida.gesto = Vector2.ZERO
	v.anim.play("Andar", 0.0)
	v.anim.speed_scale = ANDA / 2.66
	const VAI := 0.42                                # em diagonal, para o portao nao o esconder
	_leva = func() -> void:
		var a := (_relogio - 8.15) * ANDA
		v.rotation.y = VAI
		v.global_position = _chao(Vector3(x - 0.6 - sin(VAI) * a, 0, para - 1.0 - cos(VAI) * a))
	var eu := d.cam.global_position
	_tomada(5, func(_t: float) -> Transform3D: return _mira(eu, Vector3(x - 0.8, eu.y + 0.9, Cerca.LINHA - 5)), 42)
	for k in 2:
		if not await _ate(8.4 + k * 0.82):
			return
		_passada(v, 0.7 - k * 0.2)
	await _ate(9.7)

const FOLGA := 0.15               # do focinho ao fio

## Ate onde vai a cabeca dele, em z: a ponta do focinho, o queixo e os lados.
func _focinho(v: Vulto) -> float:
	var o: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
	var m := -INF
	for q: Array in [["cabeca", Vector3(0, 2.26, 0)], ["cabeca", Vector3(0, 1.9, 0.5)], ["cabeca", Vector3(0.6, 1.6, 0)], ["cabeca", Vector3(-0.6, 1.6, 0)], ["mandibula", Vector3(0, 1.99, 0)], ["mandibula", Vector3(0, 1.7, 0.46)], ["mandibula", Vector3(0, 1.7, -0.2)]]:
		m = maxf(m, (o.global_transform * o.get_bone_global_pose(o.find_bone(q[0])) * (q[1] as Vector3)).z)
	return m

## Uma pisada dele: o chao bate, e as luzes da cerca fraquejam.
func _passada(v: Vulto, k: float) -> void:
	_som("pisada", v.global_position, 5.0 + k * 3.0, 0.85)
	_treme = maxf(_treme, k)
	for q: OmniLight3D in cena._lampadas:
		var tw := create_tween()
		tw.tween_property(q, "light_energy", 0.25, 0.05)
		tw.tween_property(q, "light_energy", 1.2, 0.35)

func _faiscar(p: Vector3) -> void:
	var f: CPUParticles3D = cena._faisca.duplicate()
	f.one_shot = true
	f.amount = 220
	f.scale_amount_min = 0.15
	f.scale_amount_max = 0.55
	f.emitting = false
	f.explosiveness = 0.95
	f.direction = Vector3(0, 0.5, 1)
	f.spread = 75
	f.initial_velocity_max = 5.5
	_coisa(f, p)
	f.restart()
	var o := OmniLight3D.new()
	o.light_color = Color(0.62, 0.82, 1.0)
	o.omni_range = 15
	o.light_energy = 7.0
	_coisa(o, p + Vector3(0, 0.1, 0.5))
	var tw := create_tween()
	for e: float in [1.0, 6.0, 0.5, 3.5, 0.0]:
		tw.tween_property(o, "light_energy", e, 0.07)
	_som("choque", p, 6)

# ---------- Spinosaurus ----------

## A vela corta a agua, para, e o lago inteiro se levanta.
func _do_lago(v: Vulto) -> void:
	var b := v as Espino
	var d := cena.davi
	var ini := b.global_position
	var vira := b.rotation.y
	var agua: float = b.agua
	_volta = func() -> void:
		b._acao += 1
		b.ocupado = false
		b.nadando = true
		b.passo = "Nadar"
		b.anim.play("Nadar", 0.0)
		b.global_position = ini
		b.rotation.y = vira
		b.molhar.call(ini, 1.2)
	var fundo := func(p: Vector3) -> float: return b.fundura.call(p.x, p.z)
	var para := ((d.global_position - ini) * Vector3(1, 0, 1)).normalized()
	# o rumo com mais agua, de lado para quem ve
	var rumo := para.cross(Vector3.UP)
	var melhor := -1.0
	for giro: float in [0.0, PI, 0.45, PI - 0.45, -0.45, PI + 0.45, 1.0, PI - 1.0]:
		var q := para.cross(Vector3.UP).rotated(Vector3.UP, giro)
		var nota := 0.0
		for m: float in [2.0, 4.0, 6.0, 8.0]:
			nota += minf(fundo.call(ini + q * m), 2.4)
		if nota > melhor + 0.3:
			melhor = nota
			rumo = q
	b.rotation.y = atan2(-rumo.x, -rumo.z)
	b.anim.play("Nadar", 0.2)
	b.anim.speed_scale = 0.8
	if cena is Campo:                                # o cabo da balsa passaria por dentro dele
		for n: Node3D in [cena.lugares.balsa.cabo, cena.lugares.balsa._boia]:
			if n and n.visible:
				n.visible = false
				_aparados.append(n)
	# 1: rente a agua, a vela passando
	var nivel := agua - 4.1
	var p1 := ini + rumo * 5.0 + para * 4.6
	p1.y = maxf(agua + 0.38, cena.altura(p1.x, p1.z) + 0.38)
	_leva = func() -> void: b.global_position = Vector3(ini.x, nivel, ini.z) + rumo * minf(_relogio, 2.0) * 1.7
	_tomada(1, func(_t: float) -> Transform3D: return _mira(p1, Vector3(b.global_position.x, agua + 0.55, b.global_position.z) + rumo * 0.6), 50)
	for k in 6:
		if not await _ate(0.1 + k * 0.33):
			return
		b.molhar.call(b.global_position + rumo * 1.5, 0.8)
	_som("agua2", b.global_position, 2, 0.7)
	if not await _ate(2.15):
		return
	# 2: a agua incha, e ele sobe de frente
	var onde := b.global_position
	b.rotation.y = atan2(-para.x, -para.z)
	b.anim.play("Parado", 0.0)
	b.anim.speed_scale = 1.0
	b.passo = ""
	b.vida.forcado = true
	var em_pe := maxf(cena.altura(onde.x, onde.z), agua - 1.9)
	_leva = func() -> void: b.global_position = Vector3(onde.x, lerpf(nivel, em_pe, smoothstep(2.35, 3.35, _relogio)), onde.z)
	var lado := para.cross(Vector3.UP)
	var p2 := onde + para * 9.5 + lado * 2.4
	p2.y = maxf(agua + 0.55, cena.altura(p2.x, p2.z) + 0.5)
	_aparar(p2)
	_luz(onde + para * 6.5 + lado * 2.5 + Vector3.UP * (agua - onde.y + 4.0), 13.0)
	_tomada(2, func(t: float) -> Transform3D: return _mira(p2, Vector3(onde.x, agua + lerpf(0.5, 1.7, smoothstep(2.3, 3.3, t)), onde.z) + para * 1.5), 54)
	_som("mergulho", onde, 8, 0.75)
	for k in 4:
		if not await _ate(2.35 + k * 0.22):
			return
		b.molhar.call(onde + para * (0.5 + k * 0.7), 1.6)
		_jorro(Vector3(onde.x, agua, onde.z) + para * (k * 0.9 - 0.6), 34)
		_treme = maxf(_treme, 0.8)
	if not await _ate(3.55):
		return
	# 3: o bramido
	b.agir("Rugir", "bramido", 13)
	_apresentar("spinosaurus")
	var cab := _cabeca(b)
	var p3 := cab + para * 5.4 - lado * 2.7
	p3.y = maxf(agua + 0.7, cena.altura(p3.x, p3.z) + 0.6)
	_aparar(p3)
	_luz(p3 + Vector3.UP * 2.4, 10.0)
	_escorre(b)
	_tomada(3, func(t: float) -> Transform3D:
		var q := cab.lerp(_cabeca(b), 0.9)
		return _mira(p3 + (q - p3).normalized() * (t - 3.55) * 0.2, q + Vector3.UP * 0.35), 64)
	for k in 5:
		if not await _ate(4.0 + k * 0.42):
			return
		_treme = maxf(_treme, 1.4 - k * 0.12)
	if not await _ate(6.0):
		return
	# 4: dos olhos do jogador, ele afunda e o lago se fecha
	b._acao += 1
	b.ocupado = false
	b.anim.play("Parado", 0.3)
	_leva = func() -> void: b.global_position = Vector3(onde.x, lerpf(em_pe, nivel - 1.6, smoothstep(6.15, 7.3, _relogio)), onde.z)
	var eu := d.cam.global_position
	_tomada(4, func(_t: float) -> Transform3D: return _mira(eu, Vector3(onde.x, agua + 0.9, onde.z)), 46)
	_som("mergulho", onde, 6, 0.85)
	for k in 3:
		if not await _ate(6.2 + k * 0.3):
			return
		b.molhar.call(onde, 1.5)
		_jorro(Vector3(onde.x, agua, onde.z), 24)
	await _ate(7.4)

## Agua que salta da superficie.
func _jorro(p: Vector3, n: int) -> void:
	var c := _gotas(n, 1.1)
	c.one_shot = true
	c.explosiveness = 0.85
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 1.1
	c.direction = Vector3.UP
	c.spread = 38
	c.initial_velocity_min = 2.0
	c.initial_velocity_max = 5.5
	_coisa(c, p)
	c.emitting = true

## Agua escorrendo da boca e do pescoco.
func _escorre(v: Vulto) -> void:
	var c := _gotas(110, 0.9)
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(0.35, 0.15, 0.8)
	c.direction = Vector3.DOWN
	c.spread = 15
	c.initial_velocity_max = 0.5
	c.preprocess = 0.6
	_coisa(c, _cabeca(v))
	c.rotation.y = v.rotation.y
	var antes := _leva
	_leva = func() -> void:
		antes.call()
		if is_instance_valid(c):
			c.global_position = _cabeca(v) + v.frente() * 0.4 + Vector3.DOWN * 0.3

func _gotas(n: int, vida_: float) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var q := SphereMesh.new()
	q.radius = 0.022
	q.height = 0.085
	q.radial_segments = 5
	q.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.74, 0.76, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.1
	q.material = m
	c.mesh = q
	c.amount = n
	c.lifetime = vida_
	c.gravity = Vector3(0, -9.8, 0)
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.5
	return c

# ---------- Carnotaurus ----------

## Raspa o chao feito touro, bufa e investe em um tronco seco. A cena ja ensina a fraqueza: ele so corre reto.
func _investida(v: Vulto) -> void:
	var d := cena.davi
	var ini := v.global_position
	var vira := v.rotation.y
	_volta = func() -> void:
		v._acao += 1
		v.ocupado = false
		v.global_position = ini
		v.rotation.y = vira
	var para := ((d.global_position - ini) * Vector3(1, 0, 1)).normalized()
	const CORRE := 12.5
	# o corredor mais livre, de lado para o jogador
	var rumo := para.cross(Vector3.UP)
	var melhor := -INF
	for giro: float in [0.0, PI, 0.4, PI - 0.4, -0.4, PI + 0.4, -0.8, PI + 0.8, 0.8, PI - 0.8, -1.2, PI + 1.2]:
		var q := para.cross(Vector3.UP).rotated(Vector3.UP, giro)
		var nota := -absf(sin(giro))
		for s: float in [-0.9, 0.0, 0.9]:
			var l := q.cross(Vector3.UP) * s
			nota += 4.0 if _ve(_chao(ini + l, 1.3), _chao(ini + l + q * CORRE, 1.3), v) else 0.0
		nota -= absf(cena.altura(ini.x + q.x * CORRE, ini.z + q.z * CORRE) - ini.y) * 0.8
		if cena.has_method("fundura") and cena.fundura(ini.x + q.x * CORRE, ini.z + q.z * CORRE) > 0.1:
			nota -= 20.0
		if nota > melhor:
			melhor = nota
			rumo = q
	v.rotation.y = atan2(-rumo.x, -rumo.z)
	v.reset_physics_interpolation()
	var lado := rumo.cross(Vector3.UP) * (1.0 if rumo.cross(Vector3.UP).dot(para) > 0 else -1.0)
	var fim := ini + rumo * CORRE
	var seco := _tronco_seco(_chao(fim + rumo * 1.9, -0.1))
	# o corpo balanca um nada: parado de todo, com o mundo em pausa, o giro de cima nao chegaria a tela
	_leva = func() -> void: v.global_transform = Transform3D(Basis(Vector3.UP, atan2(-rumo.x, -rumo.z) + sin(_relogio * 5.0) * 0.01).scaled(v.scale), ini)
	# 1: a pata raspando
	v.anim.play("Andar", 0.0)
	v.anim.speed_scale = 1.35
	var p1 := _chao(ini + lado * 2.5 + rumo * 1.5, 0.42)
	_aparar(p1)
	_luz(p1 + Vector3.UP * 1.8 + lado * 0.5, 9.0)
	_tomada(1, func(t: float) -> Transform3D: return _mira(p1, ini + Vector3.UP * (0.45 + t * 0.12)), 48)
	for k in 3:
		if not await _ate(0.15 + k * 0.5):
			return
		_som("garra2", ini, 6, 0.55 + k * 0.06)
		_poeira(ini - rumo * 0.3, 26, -rumo)
		_treme = maxf(_treme, 0.35)
	if not await _ate(1.6):
		return
	# 2: os chifres, e o bafo
	v.anim.play("Parado", 0.2)
	v.anim.speed_scale = 1.0
	create_tween().tween_property(v.vida, "gesto", Vector2(0.0, -0.28), 1.1).set_trans(Tween.TRANS_SINE)
	var cab := _cabeca(v)
	var p2 := cab + rumo * 3.4 + lado * 1.7 + Vector3.DOWN * 0.55
	_aparar(p2)
	_luz(cab + rumo * 2.6 + lado * 2.4 + Vector3.UP * 1.4, 8.0)
	_tomada(2, func(t: float) -> Transform3D: return _mira(p2 - rumo * (t - 1.6) * 0.35, _cabeca(v) + rumo * 0.35), 44)
	for k in 2:
		if not await _ate(1.8 + k * 0.65):
			return
		_som("bufo", cab, 9, 0.72)
		_bafo(_cabeca(v) + rumo * 0.95 + Vector3.DOWN * 0.15, rumo)
	if not await _ate(3.0):
		return
	# 3: a corrida, vista de perto do tronco
	v.vida.gesto = Vector2(0.0, -0.22)
	v.anim.play("Correr", 0.08)
	v.anim.speed_scale = 2.0
	_leva = func() -> void:
		var k := maxf(0.0, _relogio - 3.0)
		v.global_position = _chao(ini + rumo * minf(CORRE, 3.5 * k + 5.6 * k * k))
	var p3 := _vaga(fim + Vector3.UP, (lado + rumo * 0.55).normalized(), 5.2, 0.85, v)
	_aparar(p3)
	_luz(p3 + Vector3.UP * 2.4 - rumo * 2.0, 13.0)
	_tomada(3, func(_t: float) -> Transform3D: return _mira(p3, v.global_position + Vector3.UP * 1.9 + rumo * 1.2), 60)
	v.falar("urro", 8)
	for k in 5:
		if not await _ate(3.05 + k * 0.23):
			return
		_som("pisada", v.global_position, 2, 1.1)
		_poeira(v.global_position, 16, -rumo)
		_treme = maxf(_treme, 0.5 + k * 0.12)
	if not await _ate(4.22):
		return
	# 4: o choque
	_apresentar("carnotaurus")
	_treme = 1.9
	_som("cabecada", fim, 12, 0.8)
	_som("estalo_mata", fim, 10, 0.8)
	_lascas(_chao(fim + rumo * 1.7, 2.0), rumo)
	_poeira(fim + rumo * 1.5, 50, Vector3.UP)
	var eixo := rumo.cross(Vector3.DOWN).normalized()
	var tb := seco.global_basis
	var cai := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	cai.tween_method(func(a: float) -> void: seco.global_basis = Basis(eixo, a) * tb, 0.0, 1.50, 0.85)
	v.anim.play("Parado", 0.18)
	v.anim.speed_scale = 1.0
	var tw := create_tween()
	for k in 4:                                      # sacode a cabeca, tonto
		tw.tween_property(v.vida, "gesto", Vector2(0.38 if k % 2 else -0.38, 0.0), 0.15)
	tw.tween_property(v.vida, "gesto", Vector2.ZERO, 0.15)
	if not await _ate(5.07):
		return
	_som("desaba", fim + rumo * 4.0, 2, 1.3)
	_poeira(fim + rumo * 4.5, 40, Vector3.UP)
	_treme = maxf(_treme, 0.8)
	v.agir("Rugir", "urro", 12)
	cab = _cabeca(v)
	_tomada(5, func(t: float) -> Transform3D: return _mira(p3 + (cab - p3).normalized() * smoothstep(5.0, 6.6, t) * 0.9, cab.lerp(_cabeca(v), 0.5) + Vector3.DOWN * 0.25), 48)
	await _ate(6.9)

## Um tronco morto, em pe, com dois tocos de galho.
func _tronco_seco(p: Vector3) -> Node3D:
	var g := Node3D.new()
	for q: Array in [[Vector3(0, 2.6, 0), 5.2, 0.27, 0.15, Vector3.ZERO], [Vector3(0.45, 3.7, 0), 1.3, 0.08, 0.03, Vector3(0, 0, -0.95)], [Vector3(-0.38, 4.4, 0.1), 1.1, 0.07, 0.02, Vector3(0.3, 0, 0.8)]]:
		var m := MeshInstance3D.new()
		var t := CylinderMesh.new()
		t.height = q[1]
		t.bottom_radius = q[2]
		t.top_radius = q[3]
		t.radial_segments = 9
		t.material = Kit.material("casca")
		m.mesh = t
		m.position = q[0]
		m.rotation = q[4]
		g.add_child(m)
	return _coisa(g, p)

func _lascas(p: Vector3, rumo: Vector3) -> void:
	var c := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.035, 0.24, 0.03)
	b.material = Kit.material("casca")
	c.mesh = b
	c.amount = 80
	c.lifetime = 1.6
	c.one_shot = true
	c.explosiveness = 1.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.35
	c.direction = (rumo + Vector3.UP * 0.6).normalized()
	c.spread = 65
	c.initial_velocity_min = 3.0
	c.initial_velocity_max = 9.0
	c.gravity = Vector3(0, -9.8, 0)
	c.angle_min = -180
	c.angle_max = 180
	c.particle_flag_rotate_y = true
	c.scale_amount_min = 0.4
	c.scale_amount_max = 1.6
	_coisa(c, p)
	c.emitting = true

func _poeira(p: Vector3, n: int, rumo: Vector3) -> void:
	_nuvem(_chao(p, 0.12), n, rumo + Vector3.UP * 0.7, 0.55, 1.1, Color(0.36, 0.32, 0.26, 0.17))

func _bafo(p: Vector3, rumo: Vector3) -> void:
	_nuvem(p, 26, rumo + Vector3.DOWN * 0.25, 0.30, 0.8, Color(0.80, 0.88, 0.90, 0.13))

func _nuvem(p: Vector3, n: int, rumo: Vector3, tam: float, dura: float, cor: Color) -> void:
	var c := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * tam
	var m := StandardMaterial3D.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.02)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color.WHITE)
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	m.albedo_texture = g
	m.albedo_color = cor
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	c.mesh = q
	c.amount = n
	c.lifetime = dura
	c.one_shot = true
	c.explosiveness = 0.8
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = tam * 0.3
	c.direction = rumo.normalized()
	c.spread = 28
	c.gravity = Vector3(0, 0.25, 0)
	c.initial_velocity_min = 0.6
	c.initial_velocity_max = 2.2
	c.damping_min = 1.0
	c.damping_max = 2.0
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.8
	var some := Gradient.new()
	some.set_color(0, Color.WHITE)
	some.set_color(1, Color(1, 1, 1, 0))
	c.color_ramp = some
	_coisa(c, p)
	c.emitting = true

# ---------- Quetzalcoatlus ----------

## Uma sombra passa por cima do jogador; ele cruza a lua, pousa e desce a cabeca ate ficar cara a cara.
## No ar quem aparece e um Planador, que sabe voar; no chao, o animal de sempre.
func _da_lua(v: Vulto) -> void:
	var d := cena.davi
	var s := v.global_position
	var vira := v.rotation.y
	_volta = func() -> void:
		v._acao += 1
		v.ocupado = false
		v.global_position = s
		v.rotation.y = vira
	v.visible = false
	_aparados.append(v)                              # volta sozinho, mesmo se a cena for pulada
	var para := ((d.global_position - s) * Vector3(1, 0, 1)).normalized()
	var de_frente := atan2(-para.x, -para.z)
	var ave := Planador.new()
	_coisa(ave, s)
	ave.iniciar("quetzalcoatlus", cena.altura, d.cam, v.scale.x)
	ave.remove_from_group("animais")
	ave.preparar(d)
	ave.set_physics_process(false)
	ave.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ave.vida.free()
	ave.vida = null
	ave.anim.stop()
	ave.visible = false
	var voa := func(p: Vector3, yaw: float, bate: float, cai: float) -> void:
		ave.global_position = p
		ave.rotation.y = yaw
		ave._bate += get_process_delta_time() * (1.5 + bate * 4.5)
		ave._posar(bate, cai)
	# 1: do alto, a sombra alcanca o jogador pelas costas e segue em frente
	d.mostrar_corpo(true)
	var pe := d.global_position
	var sombra := Decal.new()
	sombra.texture_albedo = _silhueta()
	sombra.size = Vector3(10.5, 9.0, 10.5)
	sombra.upper_fade = 0.01
	sombra.lower_fade = 0.01
	sombra.rotation.y = atan2(para.x, para.z)
	_luz(pe + para * 2.0 + Vector3.UP * 7.5, 20.0, 3.2)      # sem luz nao ha sombra
	sombra.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_coisa(sombra, pe + para * 12.0)
	var alto := pe + para * 3.4 + Vector3.UP * 9.0
	if not _ve(pe + Vector3.UP * 1.7, alto):
		alto = pe + para * 2.2 + Vector3.UP * 3.4
	_leva = func() -> void: sombra.global_position = pe + para * lerpf(12.0, -11.0, clampf((_relogio - 0.30) / 1.75, 0.0, 1.0))
	_tomada(1, func(t: float) -> Transform3D: return _mira(alto + Vector3.UP * t * 0.12, pe - para * 1.4), 58)
	if not await _ate(0.5):
		return
	_som("rasante", pe + Vector3.UP * 12, 6, 0.8)
	if not await _ate(1.2):
		return
	_som("asas", pe + Vector3.UP * 9, 8, 0.6)
	_treme = 0.5
	if not await _ate(2.1):
		return
	# 2: a lua, e ele saindo dela
	d.mostrar_corpo(false)
	sombra.visible = false
	var lua := Regiao.LUA.normalized()
	var mirante := _chao(pe, 8.0)
	var vem := atan2(lua.x, lua.z)
	ave.visible = true
	_leva = func() -> void:
		var k := clampf((_relogio - 2.1) / 1.8, 0.0, 1.0)
		voa.call(mirante + lua * lerpf(62.0, 20.0, k * k * 0.4 + k * 0.6) + Vector3.DOWN * lerpf(2.6, 0.6, k), vem, 0.75, 0.10)
	_leva.call()
	_tomada(2, func(_t: float) -> Transform3D: return _mira(mirante, mirante + lua * 50.0), 27)
	_som("matraca", mirante + lua * 30.0, 6, 0.7)
	for k in 2:
		if not await _ate(2.4 + k * 0.75):
			return
		_som("asas", mirante + lua * (34.0 - k * 14.0), 8, 0.62)
	if not await _ate(3.85):
		return
	# 3: rente ao chao, ele pousa
	var tras := -para
	for giro: float in [0.0, 0.35, -0.35, 0.7, -0.7]:
		tras = (-para).rotated(Vector3.UP, giro)
		if _ve(s + Vector3.UP * 5.0, s + tras * 15.0 + Vector3.UP * 11.0):
			break
	var contra := (lua * Vector3(-1, 0, -1)).normalized()      # daqui a lua fica atras dele
	var p3 := _vaga(s + Vector3.UP * 2.5, contra.rotated(Vector3.UP, 0.10), 9.5, 0.55, v)
	p3 = _fora_da_agua(p3, 0.45)
	_aparar(p3)
	_luz(p3 + Vector3.UP * 3.0, 14.0)
	_leva = func() -> void:
		var k := clampf((_relogio - 3.85) / 1.65, 0.0, 1.0)
		var u := 1.0 - pow(1.0 - k, 1.7)
		voa.call(s + tras * 15.0 * (1.0 - u) + Vector3.UP * 10.0 * pow(1.0 - k, 1.35), de_frente, 0.9 + k * 0.6, -0.28 * k)
	_leva.call()
	_tomada(3, func(_t: float) -> Transform3D: return _mira(p3, ave.global_position + Vector3.UP * 3.0), 70)
	for k in 3:
		if not await _ate(4.05 + k * 0.5):
			return
		_som("asas", ave.global_position, 9, 0.6 + k * 0.04)
		_poeira(s + para * (k - 1.0), 18 + k * 14, para)
	if not await _ate(5.5):
		return
	# 4: de pe contra a lua: o tamanho dele
	_som("pisada", s, 4, 0.9)
	_poeira(s, 40, Vector3.UP)
	_treme = 1.1
	ave.visible = false
	v.visible = true
	v.anim.play("Parado", 0.0)
	_leva = func() -> void: v.global_transform = Transform3D(Basis(Vector3.UP, de_frente + sin(_relogio * 4.0) * 0.008).scaled(v.scale), s)
	_leva.call()
	var p4 := _vaga(s + Vector3.UP * 3.0, contra.rotated(Vector3.UP, 0.30), 7.6, 0.40, v)
	p4 = _fora_da_agua(p4, 0.40)
	_aparar(p4)
	_luz(s + contra * 3.5 + contra.cross(Vector3.UP) * 2.5 + Vector3.UP * 3.6, 9.0)
	_apresentar("quetzalcoatlus")
	_tomada(4, func(t: float) -> Transform3D: return _mira(p4, s + Vector3.UP * lerpf(1.6, 3.3, smoothstep(5.5, 6.9, t))), 56)
	if not await _ate(7.1):
		return
	# 5: a altura dos olhos de quem esta em pe: a cabeca desce, o bico estala e vem
	v.vida.forcado = true
	create_tween().tween_property(v.vida, "gesto", Vector2(0.0, -0.40), 0.9).set_trans(Tween.TRANS_SINE)
	var p5 := _vaga(s + Vector3.UP * 3.0, para.rotated(Vector3.UP, 0.62), 5.4, 1.65, v)
	p5 = _fora_da_agua(p5, 0.9)
	_aparar(p5)
	_luz(p5.lerp(_cabeca(v), 0.55) + Vector3.UP * 0.4, 8.0)
	_tomada(5, func(_t: float) -> Transform3D: return _mira(p5, _cabeca(v).lerp(s + Vector3.UP * 3.2, 0.25) + para * 0.5), 52)
	if not await _ate(7.5):
		return
	_som("matraca", _cabeca(v), 11)
	if not await _ate(8.15):
		return
	create_tween().tween_property(v.vida, "gesto", Vector2.ZERO, 0.3)
	v.agir("Golpe", "matraca", 11)
	if not await _ate(8.95):
		return
	_som("garra2", p5, 6, 0.7)
	_treme = 1.5
	await _ate(9.3)

## A sombra dele no chao: asas abertas, vista de cima, de borda macia.
static func _silhueta() -> ImageTexture:
	var meia := [Vector2(0, -0.66), Vector2(0.035, -0.50), Vector2(0.05, -0.24), Vector2(0.34, -0.29), Vector2(0.62, -0.22), Vector2(0.96, 0.12), Vector2(0.55, 0.03), Vector2(0.27, 0.12), Vector2(0.11, 0.28), Vector2(0.10, 0.52), Vector2(0.0, 0.36)]
	var forma := PackedVector2Array(meia)
	for i in range(meia.size() - 2, 0, -1):
		forma.append(Vector2(-meia[i].x, meia[i].y))
	const N := 72
	var im := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var q := Vector2(x + 0.5, y + 0.5) / N * 2.0 - Vector2.ONE
			im.set_pixel(x, y, Color(0, 0, 0, 0.95 if Geometry2D.is_point_in_polygon(q, forma) else 0.0))
	im.resize(256, 256, Image.INTERPOLATE_CUBIC)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

# ---------- Deinonychus ----------

## Um para na trilha e encara. Enquanto o jogador olha para ele, os outros dois ja deram a volta.
## Os dois de tras so existem aqui: depois da cena, o bando de verdade ainda esta por vir.
func _o_cerco(v: Vulto) -> void:
	var d := cena.davi
	var pe := d.global_position
	var s := v.global_position
	var vira := v.rotation.y
	_volta = func() -> void:
		v._acao += 1
		v.ocupado = false
		v.global_position = s
		v.rotation.y = vira
		v.ericar(0.0)
	var ate_ele := ((s - pe) * Vector3(1, 0, 1)).normalized()
	var lado := ate_ele.cross(Vector3.UP)
	var a_frente := atan2(ate_ele.x, ate_ele.z)      # de frente para o jogador
	v.vida.forcado = true
	var quieto := func() -> void: v.global_transform = Transform3D(Basis(Vector3.UP, a_frente + sin(_relogio * 3.0) * 0.012).scaled(v.scale), s)
	var outros: Array[Vulto] = []
	for k in 2:
		var o := Vulto.new()
		_coisa(o, pe)
		o.iniciar("deinonychus", cena.altura, d.cam, v.scale.x * (0.97 - k * 0.05))
		o.remove_from_group("animais")
		o.set_physics_process(false)
		o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		o.vida.forcado = true
		o.visible = false
		outros.append(o)
	# anda em volta do jogador: ang 0 e na frente dele, positivo para a esquerda; vira = quanto encara o jogador
	var ronda := func(o: Vulto, ang: float, raio: float, encara: float, sentido: float) -> void:
		var r := ate_ele.rotated(Vector3.UP, ang)
		var q: Vector3 = cena.desviar(pe + r * raio, 0.5)
		var segue := atan2(-r.rotated(Vector3.UP, PI / 2 * sentido).x, -r.rotated(Vector3.UP, PI / 2 * sentido).z)
		o.global_transform = Transform3D(Basis(Vector3.UP, lerp_angle(segue, atan2(r.x, r.z), encara)).scaled(o.scale), _chao(q))
	var b := outros[0]
	var c := outros[1]
	# 1: por cima do ombro: ele, parado na trilha
	d.mostrar_corpo(true)
	v.anim.play("Parado", 0.2)
	_leva = quieto
	var alvo := s + Vector3.UP * 1.15
	var p1 := Vector3.INF
	for q: float in [0.7, -0.7, 1.3, -1.3]:
		var t_ := _chao(pe - ate_ele * 1.9 + lado * q, 1.75)
		if p1 == Vector3.INF or _ve(t_, alvo, v) and not _ve(p1, alvo, v):
			p1 = t_
	_aparar(s)
	_luz(s + ate_ele * -2.2 + lado * 1.0 + Vector3.UP * 2.2, 7.0, 4.0)
	_tomada(1, func(t: float) -> Transform3D:
		olho.fov = lerpf(46, 15, smoothstep(0.3, 2.1, t))
		return _mira(p1, alvo), 46)
	v.falar("rosnado", 5)
	if not await _ate(1.25):
		return
	v.ericar(1.0)
	create_tween().tween_property(v.vida, "gesto", Vector2(0.30, 0.10), 0.5).set_trans(Tween.TRANS_SINE)      # inclina a cabeca
	_som("assobio", pe - ate_ele * 14.0 + lado * 9.0, 9)
	if not await _ate(2.3):
		return
	# 2: rente ao chao, as garras do segundo
	d.mostrar_corpo(false)
	b.visible = true
	b.anim.play("Andar", 0.0)
	b.anim.speed_scale = 0.8
	var anda: float = b._d.andar * b.scale.x * 0.8 / 7.5      # radianos por segundo, no passo da animacao
	_leva = func() -> void:
		quieto.call()
		ronda.call(b, 1.75 + (_relogio - 2.3) * anda, 7.5, 0.0, 1.0)
	_leva.call()
	var meio := ate_ele.rotated(Vector3.UP, 1.75 + anda * 1.1)
	var p2 := _chao(pe + meio * 5.7, 0.24)
	_aparar(p2)
	_luz(p2 + Vector3.UP * 1.9, 6.0)
	_tomada(2, func(_t: float) -> Transform3D: return _mira(p2, b.global_position + Vector3.UP * 0.42), 50)
	for k in 3:
		if not await _ate(2.45 + k * 0.5):
			return
		_som("folhas", b.global_position, 4, 0.9 + k * 0.05)
	_som("garra1", b.global_position, 0, 0.8)
	if not await _ate(3.95):
		return
	# 3: o rosto de quem olha para a frente, e o que sai do escuro atras dele
	d.mostrar_corpo(true)
	var saida := 0.36                                # um pouco de lado, para nao ficar atras da cabeca
	_leva = func() -> void:
		quieto.call()
		var k := smoothstep(3.95, 5.7, _relogio)
		ronda.call(b, PI - saida, lerpf(8.0, 4.2, k), 1.0, 1.0)
		b.anim.speed_scale = 1.0 - k * 0.6
	_leva.call()
	var p3 := _chao(pe + ate_ele * 2.1 + lado * 0.35, 1.62)
	_aparar(b.global_position)
	_luz(pe - ate_ele * 3.0 + Vector3.UP * 3.2, 8.0)
	_luz(p3 + Vector3.UP * 1.0 + lado * 0.8, 5.0, 0.8)
	_tomada(3, func(_t: float) -> Transform3D: return _mira(p3, pe - ate_ele * 1.5 - lado * 0.5 + Vector3.UP * 1.38), 44)
	_som("assobio", pe + lado * 13.0, 8, 1.08)
	if not await _ate(5.0):
		return
	b.ericar(1.0)
	if not await _ate(5.8):
		return
	# 4: do alto: sao tres, e fecham a roda
	c.visible = true
	c.anim.play("Andar", 0.0)
	b.anim.play("Andar", 0.0)
	b.anim.speed_scale = 1.1
	c.anim.speed_scale = 1.1
	c.ericar(0.8)
	_apresentar("deinonychus")
	_leva = func() -> void:
		var k := _relogio - 5.8
		ronda.call(v, k * 0.26, lerpf(4.6, 3.7, k / 2.0), 0.3, 1.0)
		ronda.call(b, TAU / 3 + k * 0.26, lerpf(4.2, 3.4, k / 2.0), 0.3, 1.0)
		ronda.call(c, -2.62 + k * 0.12, lerpf(4.4, 3.5, k / 2.0), 0.3, 1.0)
	_leva.call()
	v.anim.play("Andar", 0.0)
	var p4 := pe - ate_ele * 6.6 + lado * 1.5 + Vector3.UP * 7.6
	if not _ve(pe + Vector3.UP * 1.7, p4):
		p4 = pe - ate_ele * 5.4 - lado * 2.5 + Vector3.UP * 7.6
	_aparar(pe)
	_luz(pe + Vector3.UP * 5.0, 15.0, 6.5)
	_tomada(4, func(t: float) -> Transform3D: return _mira(p4 + lado * (t - 5.8) * 0.35, pe - ate_ele * 0.2 + Vector3.UP * 0.7), 64)
	for k in 3:
		if not await _ate(5.95 + k * 0.6):
			return
		_som(["garra1", "rosnado", "garra2"][k], outros[k % 2].global_position, 3, 0.95)
	if not await _ate(7.8):
		return
	# 5: dos olhos do jogador: o da frente inclina a cabeca; o do lado ja esta ali
	d.mostrar_corpo(false)
	var olhos := _chao(pe, 1.62)
	v.anim.play("Parado", 0.0)
	b.visible = false
	c.anim.play("Parado", 0.0)
	c.anim.speed_scale = 1.0
	c.ericar(1.0)
	var perto := 1.45                                # o lado sem tronco, nem na frente nem atras dele
	var nota := -INF
	for ang: float in [1.45, -1.45, 1.1, -1.1, 1.8, -1.8, 2.2, -2.2]:
		var r := ate_ele.rotated(Vector3.UP, ang)
		var q := pe + r * 2.6
		var vale: float = -(cena.desviar(q, 0.7) as Vector3).distance_to(q) * 10.0 - absf(absf(ang) - 1.45)
		for giro: float in [-0.25, 0.0, 0.25]:
			vale += 1.0 if _ve(olhos, olhos + r.rotated(Vector3.UP, giro) * 8.0) else 0.0
		if vale > nota:
			nota = vale
			perto = ang
	_leva = func() -> void:
		quieto.call()
		ronda.call(c, perto, lerpf(3.0, 2.3, smoothstep(8.7, 8.95, _relogio)), 1.0, 1.0)
	_leva.call()
	_luz(olhos + ate_ele.rotated(Vector3.UP, perto * 0.72) * 1.2 + Vector3.UP * 0.8, 5.0, 2.4)
	_tomada(5, func(t: float) -> Transform3D:
		var k := smoothstep(8.35, 8.62, t)            # o susto: a cabeca vira de uma vez
		olho.fov = lerpf(30, 50, k)
		var um := s + Vector3.UP * 1.2 - olhos
		var dois := _cabeca(c) + Vector3.DOWN * 0.15 - olhos
		var rumo := (Vector3(um.x, 0, um.z).normalized()).rotated(Vector3.UP, perto * k)
		var certo := (rumo + Vector3.UP * lerpf(um.y / um.length(), dois.y / dois.length(), k)).normalized()
		return _mira(olhos, olhos + certo.slerp(dois.normalized(), k * k)), 30)
	if not await _ate(8.35):
		return
	_som("rosnado", c.global_position, 11, 1.1)
	if not await _ate(8.66):
		return
	create_tween().tween_property(c.vida, "boca", 0.30, 0.12)
	_som("grito", c.global_position, 9, 1.15)
	_treme = 1.4
	await _ate(9.45)

# ---------- Triceratops ----------

func _familia() -> Chifres:
	return cena.lugares.chifres if cena is Campo else cena.get("chifres")

## O filhote vem ver quem e. O pai chega antes, e os dois adultos fecham a passagem.
func _o_muro(v: Vulto) -> void:
	var d := cena.davi
	var fam := _familia()
	var mae := fam.femea
	var cria := fam.filhote
	var todos: Array[Vulto] = [v, mae, cria]
	var antes := todos.map(func(a: Vulto) -> Transform3D: return a.global_transform)
	var s := v.global_position
	var para := ((d.global_position - s) * Vector3(1, 0, 1)).normalized()
	var lado := para.cross(Vector3.UP)
	var lugar := func(u: float, w: float, y := 0.0) -> Vector3: return _chao(s + para * u + lado * w, y)      # u: na direcao do jogador
	if not _ve(lugar.call(3.0, 5.4, 1.0), lugar.call(2.0, 0.0, 1.2), v) or not _ve(lugar.call(-7.0, 2.6, 2.7), lugar.call(-1.0, 0.8, 1.8), v):
		lado = -lado
		lugar = func(u: float, w: float, y := 0.0) -> Vector3: return _chao(s + para * u + lado * w, y)
	_volta = func() -> void:
		for k in 3:
			var a := todos[k]
			a._acao += 1
			a.ocupado = false
			a.global_transform = antes[k]
			a.vida.forcado = false
			a.vida.gesto = Vector2.ZERO
			a.vida.boca = 0.0
			a.anim.speed_scale = 1.0
			a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
			a.reset_physics_interpolation()
		fam.raiva = 0.0
		fam._tregua = maxf(fam._tregua, 8.0)
	for a in todos:
		a._acao += 1
		a.ocupado = false
		a.parar()
		a.set_physics_process(false)
		a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var por := func(a: Vulto, u: float, w: float, gira := 0.0) -> void:
		var r := para.rotated(Vector3.UP, gira + sin(_relogio * 2.3 + a.scale.x * 7.0) * 0.012)
		var ali: Vector3 = lugar.call(u, w)
		var passo: float = 1.6 * a.scale.x               # o corpo acompanha o declive: as quatro patas no chao
		var na_frente := _chao(ali + r * passo)
		var atras := _chao(ali - r * passo)
		ali.y = minf(ali.y, (na_frente.y + atras.y) / 2.0)
		a.global_transform = Transform3D((Basis(Vector3.UP, atan2(-r.x, -r.z)) * Basis(Vector3.RIGHT, atan2(na_frente.y - atras.y, passo * 2.0)) * Basis.from_scale(a.scale)), ali)
	# 1: o filhote sai do capim, curioso; la atras, o pai pasta
	cria.vida.forcado = true
	cria.anim.play("Andar", 0.0)
	cria.anim.speed_scale = 2.0
	v.anim.play("Baixar", 0.0)
	v.anim.seek(0.6, true)
	v.anim.speed_scale = 0.5
	mae.anim.play("Parado", 0.0)
	_leva = func() -> void:
		por.call(cria, 0.8 + 0.8 * minf(_relogio, 2.3), 0.4)
		por.call(v, -5.2, -4.3, 0.25)
		por.call(mae, -13.0, -9.0, -0.7)
	_leva.call()
	var p1: Vector3 = lugar.call(6.3, 1.2, 0.62)
	_aparar(p1)
	_luz(lugar.call(4.6, 2.2, 2.2), 7.0, 2.0)
	_luz(lugar.call(0.2, -4.0, 4.2), 9.0, 1.6)
	_tomada(1, func(t: float) -> Transform3D:
		olho.fov = lerpf(44, 36, smoothstep(0.0, 2.3, t))
		return _mira(p1, cria.global_position - lado * 0.7 + Vector3.UP * lerpf(1.15, 0.95, t / 2.3)), 44)
	if not await _ate(0.5):
		return
	cria.falar("balido", 4)
	if not await _ate(1.3):
		return
	create_tween().tween_property(cria.vida, "gesto", Vector2(0.35, 0.18), 0.45).set_trans(Tween.TRANS_SINE)      # inclina a cabeca
	_som("bufo", v.global_position, 6, 0.8)
	if not await _ate(2.3):
		return
	# 2: a sombra do pai passa por tras dele
	cria.anim.play("Parado", 0.2)
	cria.anim.speed_scale = 1.0
	v.vida.forcado = true
	v.anim.play("Andar", 0.0)
	v.anim.speed_scale = 2.4
	var entra := func(t: float) -> float: return lerpf(-4.2, 0.0, 1.0 - pow(1.0 - clampf((t - 2.3) / 1.5, 0, 1), 1.6))
	_leva = func() -> void:
		por.call(cria, 2.64, 0.5, 0.0)
		por.call(v, entra.call(_relogio), -1.5)
		por.call(mae, -8.0, -5.0)
	_leva.call()
	var p2: Vector3 = lugar.call(3.4, 5.4, 0.75)
	_aparar(p2)
	_luz(lugar.call(4.6, 3.6, 3.4), 11.0, 2.4)
	_tomada(2, func(t: float) -> Transform3D: return _mira(p2, lugar.call(2.3, 0.0, lerpf(0.9, 1.45, smoothstep(2.4, 3.6, t)))), 50)
	for k in 3:
		if not await _ate(2.42 + k * 0.45):
			return
		_som("pisada", v.global_position, 5, 0.85)
		_poeira(v.global_position + para * 1.6, 22, para)
		_treme = maxf(_treme, 0.55 + k * 0.15)
		if k == 1:
			create_tween().tween_property(cria.vida, "gesto", Vector2(-0.4, 0.30), 0.25)      # olha para cima
	if not await _ate(3.95):
		return
	# 3: de frente: os chifres baixam
	v.anim.play("Parado", 0.0)
	v.anim.speed_scale = 1.0
	_leva = func() -> void:
		por.call(cria, -3.2, 1.1)
		por.call(v, 0.0, 0.0)
		por.call(mae, -12.0, -7.0)
	_leva.call()
	v.vida.gesto = Vector2(0, 0.10)
	var cab := _cabeca(v)
	var p3 := cab + para * 5.0 + lado * 1.3 + Vector3.DOWN * 0.8
	p3.y = maxf(p3.y, _chao(p3, 0.35).y)
	_aparar(p3)
	_luz(cab + para * 3.2 + lado * 2.2 + Vector3.UP * 1.6, 8.0, 2.0)
	_tomada(3, func(t: float) -> Transform3D: return _mira(p3 - para * (t - 3.95) * 0.30, _cabeca(v) + para * 0.6 + Vector3.DOWN * 0.10), 48)
	create_tween().tween_property(v.vida, "gesto", Vector2(0, -0.26), 0.7).set_trans(Tween.TRANS_SINE)
	for k in 2:
		if not await _ate(4.2 + k * 0.7):
			return
		_som("bufo", cab, 9, 0.7 + k * 0.05)
		_nuvem(_cabeca(v) + para * 2.0 + Vector3.DOWN * 1.1, 16, para * 1.4 + Vector3.DOWN * 0.3, 0.55, 1.3, Color(0.80, 0.88, 0.90, 0.045))
		create_tween().tween_property(v.vida, "gesto:x", 0.22 if k == 0 else -0.18, 0.3).set_trans(Tween.TRANS_SINE)
	if not await _ate(5.5):
		return
	# 4: de tras do filhote: o pai, a mae que chega, e o jogador do outro lado
	d.mostrar_corpo(true)
	_apresentar("triceratops")
	v.vida.gesto = Vector2(0, -0.05)
	mae.vida.forcado = true
	mae.anim.play("Andar", 0.0)
	mae.anim.speed_scale = 1.9
	cria.vida.gesto = Vector2(0, 0.15)
	_leva = func() -> void:
		por.call(cria, -3.2, 1.1)
		por.call(v, 0.0, 0.0)
		por.call(mae, lerpf(-3.4, -0.6, smoothstep(5.3, 7.0, _relogio)), 3.7)
	_leva.call()
	var p4: Vector3 = lugar.call(-8.8, 3.3, 2.7)
	_aparar(p4)
	_aparar(lugar.call(6.0, 1.5))
	_luz(lugar.call(-4.6, 1.8, 5.0), 11.0, 2.2)
	_luz(d.global_position + Vector3.UP * 2.6 - para * 1.4, 5.0, 2.5)
	_tomada(4, func(t: float) -> Transform3D:
		return _mira(p4 + Vector3.UP * (t - 5.5) * 0.22, lugar.call(3.0, 1.7, 1.5)), 46)
	v.falar("brado", 9)
	for k in 3:
		if not await _ate(5.65 + k * 0.5):
			return
		_som("pisada", mae.global_position, 3, 0.95)
	if not await _ate(7.35):
		return
	# 5: dos olhos do jogador: um passo, o chao treme; e o filhote espia entre os dois
	d.mostrar_corpo(false)
	mae.anim.play("Parado", 0.0)
	mae.anim.speed_scale = 1.0
	cria.anim.play("Andar", 0.0)
	cria.anim.speed_scale = 2.0
	v.anim.play("Alerta", 0.15)
	_leva = func() -> void:
		por.call(cria, lerpf(-2.2, 1.5, smoothstep(7.7, 9.0, _relogio)), 1.85)
		por.call(v, 0.0, 0.0)
		por.call(mae, -0.6, 3.7)
	_leva.call()
	var olhos := _chao(d.global_position, 1.62)
	_aparar(olhos)
	_aparar(s)
	_luz(lugar.call(6.5, 1.8, 3.2), 11.0, 2.6)
	_tomada(5, func(t: float) -> Transform3D:
		olho.fov = lerpf(34, 22, smoothstep(7.4, 9.1, t))
		return _mira(olhos, lugar.call(2.0, 1.6, lerpf(1.7, 1.2, smoothstep(7.7, 9.0, t)))), 34)
	if not await _ate(7.75):
		return
	_som("pisada", s, 9, 0.75)
	_poeira(lugar.call(1.8, 0.0), 40, para)
	_treme = 1.2
	if not await _ate(8.6):
		return
	cria.anim.play("Parado", 0.3)
	cria.falar("balido", 5)
	create_tween().tween_property(cria.vida, "gesto", Vector2(0.3, 0.12), 0.4).set_trans(Tween.TRANS_SINE)
	await _ate(9.5)

# ---------- Dilophosaurus ----------

## A lanterna falha. No escuro so se veem os olhos dele, e a cada vez mais perto. A luz volta e ele recua; o outro esta atras.
func _a_lanterna(v: Vulto) -> void:
	var d := cena.davi
	var pe := d.global_position
	var s := v.global_position
	var vira := v.rotation.y
	var acesa: bool = d._facho.visible
	_volta = func() -> void:
		v._acao += 1
		v.ocupado = false
		v.visible = true
		v.global_position = s
		v.rotation.y = vira
		d._facho.visible = acesa
	d._facho.visible = false
	var ate_ele := ((s - pe) * Vector3(1, 0, 1)).normalized()
	var lado := ate_ele.cross(Vector3.UP)
	var olhos := _chao(pe, 1.62)
	# u: metros na frente do jogador; w: para o lado; gira: 0 = de frente para ele
	var por := func(a: Vulto, u: float, w: float, gira := 0.0) -> void:
		var r := (-ate_ele * signf(u)).rotated(Vector3.UP, gira + sin(_relogio * 2.6) * 0.012)
		var q: Vector3 = cena.desviar(pe + ate_ele * u + lado * w, 0.5)
		a.global_transform = Transform3D(Basis(Vector3.UP, atan2(-r.x, -r.z)).scaled(a.scale), _chao(q))
	var longe := minf(11.0, v.distancia(pe))
	var outro := Vulto.new()
	_coisa(outro, pe)
	outro.iniciar("dilophosaurus", cena.altura, d.cam, v.scale.x * 0.95)
	outro.remove_from_group("animais")
	outro.set_physics_process(false)
	outro.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	outro.vida.forcado = true
	outro.visible = false
	# a lanterna da cena, e o olho que se fecha com ela
	var facho := SpotLight3D.new()
	facho.spot_range = 26
	facho.spot_angle = 24
	facho.spot_attenuation = 0.8
	facho.light_color = Color(1, 0.9, 0.72)
	facho.light_volumetric_fog_energy = 1.2
	facho.light_cull_mask = ~2
	facho.shadow_enabled = true
	facho.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_coisa(facho, _chao(pe, 1.4) + lado * 0.24 + ate_ele * 0.45)
	var vista := CameraAttributesPractical.new()
	olho.attributes = vista
	var brilho := func(k: float) -> void:
		facho.light_energy = 11.0 * k
		vista.exposure_multiplier = lerpf(0.075, 1.0, k)
	var aponta := func(p: Vector3) -> void: facho.global_transform = _mira(facho.global_position, p)
	# no escuro, os olhos dele devolvem a pouca luz
	var brasas: Array[MeshInstance3D] = []
	for k in 2:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.10
		var mt := StandardMaterial3D.new()
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.02)
		g.gradient = Gradient.new()
		g.gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.40, 1.0])
		g.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
		mt.albedo_texture = g
		mt.albedo_color = Color(7.0, 4.3, 1.0)
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mt.disable_fog = true
		q.material = mt
		m.mesh = q
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_coisa(m, pe)
		brasas.append(m)
	var esq: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
	var osso := esq.find_bone("cabeca")
	var olha_luz := func(sim: bool) -> void:
		var b := esq.global_transform * esq.get_bone_global_pose(osso) * esq.get_bone_global_rest(osso).affine_inverse()
		for k in 2:
			brasas[k].visible = sim and fposmod(_relogio, 0.9) > 0.07      # pisca
			brasas[k].global_position = b * Vector3(0.20 if k else -0.20, 2.44, 1.32)      # os olhos, no corpo em repouso
	# 1: o facho acha um vulto que passa; ele para e olha
	v.vida.forcado = false
	v.anim.play("Andar", 0.0)
	v.anim.speed_scale = 0.8
	_leva = func() -> void:
		var k := smoothstep(0.0, 1.0, _relogio)
		por.call(v, longe, lerpf(-1.5, 0.0, k), -1.15)
		aponta.call(v.global_position + Vector3.UP * 1.6)
		brilho.call(0.25 if fposmod(_relogio, 0.23) < 0.11 and _relogio > 1.65 else 1.0)
	_leva.call()
	_tomada(1, func(t: float) -> Transform3D:
		olho.fov = lerpf(48, 27, smoothstep(0.4, 2.0, t))
		return _mira(olhos, v.global_position + Vector3.UP * lerpf(1.4, 1.8, smoothstep(0.4, 2.0, t))), 48)
	_som("folhas", v.global_position, 5, 0.9)
	if not await _ate(0.95):
		return
	v.anim.play("Parado", 0.25)
	v.anim.speed_scale = 1.0
	v.vida.forcado = true
	_som("clique", olhos, -4)
	if not await _ate(1.65):
		return
	_som("clique", olhos, 0, 0.9)
	if not await _ate(2.1):
		return
	v.vida.forcado = false                           # de perfil, para as cristas
	# 2: as duas cristas, de perto
	_leva = func() -> void:
		por.call(v, longe, 0.0, -1.35)
		aponta.call(v.global_position + Vector3.UP * 1.9)
		brilho.call(0.45 + 0.45 * absf(sin(_relogio * 19.0) * sin(_relogio * 7.0)))
	_leva.call()
	v.force_update_transform()
	var cab := _cabeca(v)
	var f := v.frente()
	var para_mim := -ate_ele
	var p2 := cab + para_mim * 2.3 + f * 0.95 + Vector3.DOWN * 0.30
	_aparar(p2)
	_luz(cab + para_mim * 1.5 + f * 1.6 + Vector3.UP * 0.9, 5.0, 1.6)
	_luz(cab - para_mim * 1.6 + Vector3.UP * 1.2, 4.5, 2.2)
	_tomada(2, func(t: float) -> Transform3D: return _mira(p2 - para_mim * (t - 2.1) * 0.16, cab + f * 0.15 + Vector3.UP * 0.10), 42)
	if not await _ate(2.6):
		return
	create_tween().tween_property(v.vida, "boca", 0.32, 0.35)
	create_tween().tween_property(v.vida, "gesto", Vector2(0.0, 0.16), 0.4).set_trans(Tween.TRANS_SINE)
	v.falar("chiado", 8)
	if not await _ate(3.25):
		return
	v.vida.forcado = true                            # e entao ele olha para ca
	if not await _ate(3.7):
		return
	# 3: a luz apaga
	v.vida.boca = 0.0
	v.vida.gesto = Vector2.ZERO
	v.anim.play("Andar", 0.0)
	v.anim.speed_scale = 1.6
	_som("clique", olhos, 3, 0.8)
	_leva = func() -> void:
		var t := _relogio
		v.visible = t < 4.78 or t >= 5.06             # num clarao ele ja nao esta la
		if t < 4.85:
			por.call(v, lerpf(9.5, 5.6, smoothstep(3.7, 4.78, t)), 0.0)
		elif t < 5.5:                                # no escuro outra vez, ja bem mais perto
			por.call(v, lerpf(4.4, 3.5, smoothstep(5.06, 5.5, t)), 0.0)
		else:
			por.call(v, 3.3, 0.0)
		aponta.call(pe + ate_ele * 6.0 + Vector3.UP * 1.5)
		brilho.call(1.0 if t > 4.15 and t < 4.32 or t > 4.85 and t < 5.04 or t >= 5.5 else 0.0)
		olha_luz.call(t < 4.78 and not (t > 4.15 and t < 4.32) or t > 5.08 and t < 5.5)
	_leva.call()
	_tomada(3, func(t: float) -> Transform3D: return _mira(olhos + Vector3.UP * sin(t * 5.0) * 0.012, (Vector3(pe.x, olhos.y + 0.25, pe.z) + ate_ele * 5.0).lerp(_cabeca(v) + Vector3.DOWN * 0.12, smoothstep(5.42, 5.56, t))), 52)
	for k in 6:
		if not await _ate([3.8, 4.15, 4.45, 4.85, 5.05, 5.25][k]):
			return
		if k in [1, 3]:
			_som("clique", olhos, 2, 1.1)
		else:
			_som("folhas", pe + ate_ele * [8.5, 0.0, 6.0, 0.0, 4.0, 3.0][k] + lado * (2.0 if k == 4 else 0.0), 6, 0.9 + k * 0.03)
	if not await _ate(5.5):
		return
	v.anim.play("Parado", 0.0)
	v.vida.boca = 0.42
	v.vida.gesto = Vector2(0, -0.10)
	v.falar("chiado", 13)
	_som("grito", v.global_position, 6, 0.8)
	_treme = 1.5
	if not await _ate(6.05):
		return
	# 4: a luz nos olhos dele: ele vira a cara e recua
	d.mostrar_corpo(true)
	_apresentar("dilophosaurus")
	olha_luz.call(false)
	v.vida.boca = 0.2
	v.vida.forcado = false
	create_tween().tween_property(v.vida, "gesto", Vector2(0.75, -0.12), 0.35).set_trans(Tween.TRANS_BACK)
	v.anim.play("Andar", 0.0)
	v.anim.speed_scale = -1.7                        # de costas
	_leva = func() -> void:
		por.call(v, lerpf(3.0, 5.6, smoothstep(6.05, 7.7, _relogio)), 0.0, lerpf(0.0, 0.75, smoothstep(6.4, 7.7, _relogio)))
		aponta.call(v.global_position + Vector3.UP * 1.9)
		brilho.call(1.0)
	_leva.call()
	var meio := _chao(pe + ate_ele * 2.4, 1.35)
	var p4 := Vector3.INF                            # de onde se veem os dois, sem tronco no meio
	var nota4 := -INF
	for giro: float in [0.0, 0.3, -0.3, 0.55, -0.55, PI, PI + 0.3, PI - 0.3, PI + 0.55, PI - 0.55]:
		for raio: float in [6.0, 5.0]:
			var q := _chao(pe + ate_ele * 2.4 + lado.rotated(Vector3.UP, giro) * raio, 1.25)
			var nota := -absf(sin(giro)) - (6.0 - raio) * 0.2
			for u: float in [-0.4, 0.0, 0.4, 2.0, 3.0, 4.0, 5.0, 5.8]:
				nota += 1.0 if _ve(q, _chao(pe + ate_ele * u, 1.5), v) else 0.0
			if nota > nota4:
				nota4 = nota
				p4 = q
	_aparar(p4)
	_aparar(meio)
	_luz(pe + (p4 - meio).normalized() * 2.0 - ate_ele * 0.6 + Vector3.UP * 2.4, 5.0, 1.3)
	_tomada(4, func(t: float) -> Transform3D: return _mira(p4, meio + ate_ele * (t - 6.05) * 0.4), 50)
	for k in 3:
		if not await _ate(6.2 + k * 0.5):
			return
		_som("folhas", v.global_position, 5, 1.05)
	if not await _ate(7.7):
		return
	# 5: e atras do jogador, as cristas do outro
	outro.visible = true
	outro.anim.play("Andar", 0.0)
	outro.anim.speed_scale = 0.7
	v.anim.play("Correr", 0.0)
	v.anim.speed_scale = 1.0
	v.vida.gesto = Vector2.ZERO
	_leva = func() -> void:
		por.call(v, lerpf(7.0, 16.0, (_relogio - 7.7) / 1.8), 1.0, PI)
		por.call(outro, lerpf(-7.6, -6.4, smoothstep(7.7, 9.3, _relogio)), -0.55, 0.0)
		aponta.call(pe + ate_ele * 9.0 + Vector3.UP * 1.2)
		brilho.call(0.9)
	_leva.call()
	var p5 := _chao(pe - ate_ele * 9.6 + lado * 0.75, 2.25)
	_aparar(p5)
	_aparar(pe)
	_luz(p5 + lado * 1.4 + ate_ele * 1.6 + Vector3.UP * 1.0, 4.5, 1.1)
	_luz(pe - ate_ele * 1.6 + Vector3.UP * 2.6, 5.0, 1.6)
	_tomada(5, func(t: float) -> Transform3D: return _mira(p5 + ate_ele * (t - 7.7) * 0.25, _chao(pe, 1.55) + lado * 0.1), 40)
	_som("folhas", outro.global_position, 7, 0.8)
	if not await _ate(8.5):
		return
	outro.anim.play("Parado", 0.3)
	outro.vida.forcado = false
	create_tween().tween_property(outro.vida, "gesto", Vector2(-0.55, 0.10), 0.5).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(outro.vida, "boca", 0.28, 0.6)
	_som("chiado", outro.global_position, 9, 0.85)
	await _ate(9.5)
