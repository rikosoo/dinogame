class_name Encontros
extends Node3D
## O primeiro encontro com um animal: uma cena curta, uma vez por especie em cada jogo salvo, que da para pular.
## O mundo inteiro pausa enquanto ela roda: ninguem ataca, e nenhuma conversa anda sem o jogador.
## O animal da cena e o que esta ali mesmo. Quando ela acaba, ele continua de onde estava.

signal comecou(especie: String)
signal acabou(especie: String)

## especie: [mais perto, mais longe, quanto o jogador precisa estar virado para ele]
const QUANDO := {"trex": [16.0, 52.0, 0.25], "brachiosaurus": [11.0, 42.0, 0.55], "compsognathus": [1.8, 11.0, 0.60]}
const FRASE := {"trex": "Dono do campo aberto", "brachiosaurus": "Quarenta toneladas, nenhuma pressa", "compsognathus": "Pequeno. Curioso. Nunca sozinho."}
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
	return c is Campo or c is Vale and not c is Travessia and not c is Migracao or c.get_script() in [Aldeia, Planicie, Cidade, Centro, Pantano]

func _ready() -> void:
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
	if not v.is_visible_in_tree() or v.ocupado or v.passo != "" or not v.is_physics_processing() or v.has_meta("sem_cena") or v.scale.x < 0.8 or not v.anim.current_animation in ["Parado", "Andar"]:
		return false
	if v is Predador and not v.ativo:
		return false
	var q: Array = QUANDO[v.especie]
	var d := v.distancia(cena.davi.global_position)
	if d < q[0] or d > q[1]:
		return false
	var c := cena.davi.cam.global_transform
	var alvo := v.global_position + Vector3.UP * v.centro()
	var plano_ := ((alvo - c.origin) * Vector3(1, 0, 1)).normalized()
	return plano_.dot((-c.basis.z * Vector3(1, 0, 1)).normalized()) > q[2] and _ve(c.origin, alvo, v)

func _ve(de: Vector3, ate: Vector3, v: Vulto = null) -> bool:
	var r := PhysicsRayQueryParameters3D.create(de, ate, 1, [cena.davi.get_rid()])
	var h := cena.get_world_3d().direct_space_state.intersect_ray(r)
	return h.is_empty() or v != null and v.is_ancestor_of(h.collider)

# ---------- a cena ----------

func rodar(v: Vulto) -> void:
	var e := v.especie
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
	_fechar(v)

## Os mansos e o ambiente seguem vivos; os cacadores, as conversas e os relogios das missoes param.
func _soltar_do_tempo(v: Vulto) -> void:
	_soltos.clear()
	for n: Node in get_tree().get_nodes_in_group("animais"):
		if n is Vulto and (n == v or not n is Predador and n.distancia(v.global_position) < 60):
			_soltos.append([n, n.process_mode, n.is_physics_processing()])
			n.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in cena.get_children():
		if n is AudioStreamPlayer and n.playing:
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
	_espera = 20.0                                   # uma de cada vez
	Caderno.observar(e, 0.25)
	acabou.emit(e)

func _process(dt: float) -> void:
	if em_cena == "":
		return
	_relogio += dt
	_treme = maxf(0.0, _treme - dt * 0.7)
	if _leva.is_valid():
		_leva.call()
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
	_nome.text = Caderno.PAGINAS[e][0]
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

func _coisa(n: Node3D, p: Vector3) -> Node3D:
	add_child(n)
	n.global_position = p
	_coisas.append(n)
	return n

## Some com o capim em volta da camera, ate a cena acabar.
func _aparar(p: Vector3) -> void:
	for m: MultiMeshInstance3D in cena._capim:
		if is_instance_valid(m) and m.visible and Vector2(m.global_position.x - p.x, m.global_position.z - p.z).length() < 24.0:
			m.visible = false
			_aparados.append(m)

## Um fio de luz fria no rosto do animal: sem ela, de noite, de perto so se ve um vulto.
func _luz(p: Vector3, alcance: float) -> void:
	var o := OmniLight3D.new()
	o.light_color = Color(0.74, 0.88, 0.95)
	o.omni_range = alcance
	o.omni_attenuation = 0.7
	o.light_volumetric_fog_energy = 0.0
	o.light_energy = 0.0
	_coisa(o, p)
	create_tween().tween_property(o, "light_energy", 1.5, 0.5)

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
	# a arvore de que ele come: a copa fica na altura da boca
	var arv := MeshInstance3D.new()
	arv.mesh = Kit.malha("arvore2")
	var pe := _chao(cab + f * (0.95 * e + 0.45))
	_coisa(arv, pe)
	arv.scale = Vector3.ONE * clampf((cab.y - pe.y) / (16.6 * 0.60), 0.5, 1.4)
	arv.rotation.y = 0.7
	var lado := f.cross(Vector3.UP) * (1.0 if f.cross(Vector3.UP).dot(d.global_position - v.global_position) > 0 else -1.0)
	# 1: do peito a cabeca
	_luz(cab + lado * 5.0 * e + f * 1.0 + Vector3.UP * 2.5, 13.0 * e)
	var peito := v.global_position + f * 1.5 * e + Vector3.UP * 3.0 * e
	var baixo := _vaga(peito, (lado + f * 0.7).normalized(), 10.0 * e, 1.0, v)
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
	var cam2 := c2 + lado * 4.6 * e + f * 1.6 * e + Vector3.DOWN * 0.9 * e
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
	_folhas(c2 + f * 1.2, 2.6, 160)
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
		g.global_transform = Transform3D(Basis(), t.origin + (rumo * 0.50 + Vector3.DOWN * 0.10) * v.scale.x).looking_at(t.origin + rumo * 9.0)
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
