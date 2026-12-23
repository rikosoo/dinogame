class_name Ferramentas
extends Node3D
## As maos do jogador: pegar, mirar e arremessar, gravar, curar, dar corda na lanterna e observar.

const TEMPO_CURATIVO := 3.0
const GASTO := 1.0 / 170.0
const CORDA := 0.10

signal dica(texto: String)

var davi: Davi
var mirando := false
var binoculo := false
var girando := false            # a manivela
var progresso := 0.0            # do curativo, 0..1
var ponto: Ponto                # o que da para usar com E agora
var alvo: Pegavel               # o que da para pegar agora
var chamado := ""               # ultima voz ouvida, que ainda da para gravar
var observado := ""
var _chamado_t := 0.0
var _obs := 0.0
var _clique := 0.0
var _mao: BoneAttachment3D
var _vista: Node3D
var _na_mao := ""
var _pontos := MultiMeshInstance3D.new()
var _som: AudioStreamPlayer
var _primeira := {}

func _ready() -> void:
	_som = Kit.fonte(self)
	_som.max_polyphony = 2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := SphereMesh.new()
	s.radius = 0.02
	s.height = 0.04
	s.radial_segments = 6
	s.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.9, 0.88, 0.75)
	s.material = m
	mm.mesh = s
	mm.instance_count = 60
	mm.visible_instance_count = 0
	_pontos.multimesh = mm
	_pontos.top_level = true
	_pontos.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pontos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pontos)
	var esq: Skeleton3D = davi.find_children("*", "Skeleton3D", true, false)[0]
	_mao = BoneAttachment3D.new()
	_mao.bone_name = "maoD"
	esq.add_child(_mao)
	_vista = Node3D.new()
	_vista.position = Vector3(0.27, -0.23, -0.58)
	davi.cam.add_child(_vista)
	Ruido.chamado.connect(_ouvir_animal)
	Mochila.mudou.connect(_segurar)
	_segurar()

func _tocar(som: String, db := -6.0) -> void:
	_som.stream = Kit.som(som)
	_som.volume_db = db
	_som.play()

func _explicar(chave: String, texto: String) -> void:
	if not _primeira.has(chave):
		_primeira[chave] = true
		dica.emit(texto)

func _segurar() -> void:
	var q: String = Mochila.atual if Mochila.tem(Mochila.atual) else ""
	if q == _na_mao:
		return
	_na_mao = q
	for lugar: Node3D in [_mao, _vista]:
		for f in lugar.get_children():
			f.queue_free()
		if q != "":
			var m := Kit.modelo(q.capitalize())
			if lugar == _vista:            # a lanterna fica colada na mao e estouraria o objeto
				for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
					mi.layers = 2
			if lugar == _mao:
				m.position = Vector3(0, 0.10, 0.02)
			lugar.add_child(m)

func _ouvir_animal(_especie: String, som: String, pos: Vector3) -> void:
	if Mochila.FITAS.has(som) and Mochila.tem("gravador") and pos.distance_to(davi.global_position) < 70:
		chamado = som
		_chamado_t = 6.0

func _process(_dt: float) -> void:
	_mao.visible = davi.cam._visivel and not davi.morto
	_vista.visible = not davi.cam._visivel and not binoculo and not davi.morto
	if not mirando:
		_pontos.multimesh.visible_instance_count = 0
		return
	var l := Arremesso.curva(get_world_3d(), _origem(), _impulso())
	_pontos.global_transform = Transform3D.IDENTITY
	_pontos.multimesh.visible_instance_count = l.size()
	for i in l.size():
		_pontos.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (3.0 if i == l.size() - 1 else 1.0)), l[i]))

func _origem() -> Vector3:
	var b := Basis(Vector3.UP, davi.cam.yaw)
	return davi.get_global_transform_interpolated().origin + Vector3.UP * (1.0 if davi.mov.agachado else 1.6) + b * Vector3(0.22, 0, -0.35)

func _impulso() -> Vector3:
	var c := davi.cam
	return Basis.from_euler(Vector3(clampf(c.pitch + 0.17, -1.2, 1.2), c.yaw, 0)) * Vector3(0, 0, -Arremesso.FORCA[Mochila.atual])

func _physics_process(dt: float) -> void:
	_chamado_t -= dt
	if _chamado_t < 0:
		chamado = ""
	_lanterna(dt)
	if not davi.controle:
		mirando = false
		binoculo = false
		progresso = 0
		alvo = null
		ponto = null
		davi.cam.zoom = false
		return
	binoculo = Input.is_action_pressed("binoculo")
	davi.cam.zoom = binoculo
	_procurar()
	if ponto:
		if Input.is_action_pressed("pegar"):
			ponto.usar(dt, Input.is_action_just_pressed("pegar"))
	elif alvo and Input.is_action_just_pressed("pegar"):
		_pegar()
	if chamado != "" and Input.is_action_just_pressed("gravar"):
		Mochila.fita = chamado
		_tocar("clique")
		dica.emit("Gravado: " + Mochila.FITAS[chamado])
		chamado = ""
		Mochila.mudou.emit()
	for i in 4:
		if Input.is_action_just_pressed("item%d" % (i + 1)):
			Mochila.escolher(Mochila.ORDEM[i])
			mirando = false
	if Input.is_action_just_pressed("item_mais"):
		Mochila.girar(1)
		mirando = false
	if Input.is_action_just_pressed("item_menos"):
		Mochila.girar(-1)
		mirando = false
	_usar(dt)
	_obs -= dt
	if _obs < 0:
		_obs = 0.2
		_observar(0.2)

func _usar(dt: float) -> void:
	var q: String = Mochila.atual
	if binoculo or not Mochila.tem(q):
		mirando = false
		progresso = 0
		return
	match q:
		"pedra", "sinalizador":
			if Input.is_action_just_pressed("usar"):
				mirando = true
			elif mirando and not Input.is_action_pressed("usar"):
				mirando = false
				arremessar()
		"gravador":
			if Input.is_action_just_pressed("usar"):
				largar_gravador()
		"curativo":
			if Input.is_action_pressed("usar") and davi.ferimentos > 0 and davi.mov.velocidade() < 0.3:
				if progresso == 0:
					_tocar("curativo", -8)
				progresso += dt / TEMPO_CURATIVO
				if progresso >= 1:
					progresso = 0
					davi.curar()
					Mochila.por("curativo", -1)
			else:
				progresso = 0

func arremessar() -> void:
	var q: String = Mochila.atual
	davi.gesto("Arremessar")
	if q == "sinalizador":
		_tocar("sinalizador_acende", -2)
	Arremesso.lancar(davi.get_parent(), q, _origem(), _impulso())
	Mochila.por(q, -1)

func largar_gravador() -> void:
	_tocar("clique")
	var f := Vector3(-sin(davi.cam.yaw), 0, -cos(davi.cam.yaw))
	var de := davi.global_position + f * 0.7 + Vector3.UP
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + Vector3.DOWN * 3, 1))
	Gravador.tocar(davi.get_parent(), Mochila.fita, h.position if h else davi.global_position, davi.cam.yaw)
	Mochila.por("gravador", -1)

func _procurar() -> void:
	alvo = null
	ponto = null
	var menor := 2.0
	for p: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if p.pego:
			continue
		var d := p.global_position - davi.global_position
		if absf(d.y) < 1.8 and Vector2(d.x, d.z).length() < menor:
			menor = Vector2(d.x, d.z).length()
			alvo = p

	# entre varias coisas ao alcance, vale a que ele esta olhando
	var olhar := -davi.cam.global_basis.z * Vector3(1, 0, 1)
	var nota := func(p: Vector3) -> float:
		var d := (p - davi.global_position) * Vector3(1, 0, 1)
		return d.length() - 0.8 * olhar.normalized().dot(d.normalized())
	var melhor: float = nota.call(alvo.global_position) if alvo else INF
	for p: Ponto in get_tree().get_nodes_in_group("pontos"):
		var d := p.global_position - davi.global_position
		if p.ativo and Vector2(d.x, d.z).length() < p.alcance and nota.call(p.global_position) < melhor:
			melhor = nota.call(p.global_position)
			ponto = p
	if ponto:
		alvo = null

func _pegar() -> void:
	if not Mochila.cabe(alvo.tipo):
		dica.emit("Não cabe mais: " + Mochila.NOMES[alvo.tipo])
		return
	_tocar("item", -10)
	alvo.pegar()
	match alvo.tipo:
		"pedra": _explicar("pedra", "Segure o botão esquerdo para mirar e solte para jogar. O barulho atrai quem escuta.")
		"sinalizador": _explicar("sinalizador", "Fogo afasta os Deinonychus. O T. rex vai até ele.")
		"gravador": _explicar("gravador", "Toca uma fita no chão e chama quem ouvir. [G] grava a voz de um animal.")
		"curativo": _explicar("curativo", "Ferido, fique parado e segure o botão esquerdo.")
	alvo = null

func _lanterna(dt: float) -> void:
	if davi._facho.visible:
		Mochila.bateria = maxf(0.0, Mochila.bateria - GASTO * dt)
	girando = davi.controle and Input.is_action_pressed("manivela") and not davi.mov.correndo and Mochila.bateria < 1.0
	if girando:
		Mochila.bateria = minf(1.0, Mochila.bateria + CORDA * dt)
		_clique -= dt
		if _clique < 0:                 # dar corda faz barulho
			_clique = 0.55
			_tocar("manivela", -12)
			davi._barulho(10.0)
	var b: float = Mochila.bateria
	var pisca := 1.0 if b > 0.12 else 0.55 + 0.45 * signf(sin(Time.get_ticks_msec() * 0.021) + 0.4)
	davi._facho.light_energy = 5.0 * smoothstep(0.0, 0.3, b) * pisca

## Animal a vista, perto do centro da tela e sem nada na frente: a pagina dele vai enchendo.
func _observar(dt: float) -> void:
	observado = ""
	var c := davi.cam
	var melhor := 0.985 if binoculo else 0.90
	var longe := 170.0 if binoculo else 45.0
	for v: Vulto in get_tree().get_nodes_in_group("animais"):
		if not v.is_visible_in_tree() or not Caderno.PAGINAS.has(v.especie):
			continue
		var p := v.global_position + Vector3.UP * v.centro()
		var d := p - c.global_position
		var k := (-c.global_basis.z).dot(d.normalized())
		if d.length() > longe or k < melhor:
			continue
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position, p, 1))
		if h and h.position.distance_to(p) > 2.5 * v.scale.x + 0.5:
			continue
		melhor = k
		observado = v.especie
	if observado != "":
		Caderno.observar(observado, dt / (14.0 if binoculo else 45.0))
