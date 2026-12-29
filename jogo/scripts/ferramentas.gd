class_name Ferramentas
extends Node3D
## As maos do jogador: pegar, mirar e arremessar, gravar, curar, dar corda na lanterna e observar.

const TEMPO_CURATIVO := 3.0
const GASTO := 1.0 / 170.0
const CORDA := 0.10

signal dica(texto: String)
signal fotografou(especie: String)      # toda foto com um animal, mesmo a que nao entra no album

var davi: Davi
var mirando := false
var binoculo := false
var girando := false            # a manivela
var progresso := 0.0            # do curativo, 0..1
var ponto: Ponto                # o que da para usar com E agora
var alvo: Pegavel               # o que da para pegar agora
var chamado := ""               # ultima voz ouvida, que ainda da para gravar
var observado := ""
var inteiro := 0.0              # quanto do corpo dele cabe na imagem, 0..1
var grande := 0.0               # e quanto da imagem ele ocupa
var retrato := {}               # a ultima foto, para a interface: {especie, estrelas, textura, t}
var _qual: Vulto
var _foto_t := -9.0
var _visto := ""
var _visto_em := 0
var _chamado_t := 0.0
var _obs := 0.0
var _clique := 0.0
var _mao: BoneAttachment3D
var _vista: Node3D
var _bracos := Node3D.new()      # o que se ve em 1a pessoa
var _esquerda := Node3D.new()
var _reflexo := OmniLight3D.new()
var _ergue_e := 0.0
var _ergue_d := 0.0
var _lanco := 0.0
var _olhar := Vector2.ZERO
var _na_mao := ""
var _pontos := MultiMeshInstance3D.new()
var _som: AudioStreamPlayer
var _primeira := {}

func _ready() -> void:
	Mochila.emprestado = false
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
	davi.cam.add_child(_bracos)
	_bracos.scale = Vector3.ONE * 0.5           # menor e mais perto: igual na tela e nao entra nas paredes
	_bracos.add_child(_vista)
	_montar_lanterna()
	_preparar_casca()
	Ruido.chamado.connect(_ouvir_animal)
	Mochila.mudou.connect(_segurar)
	davi.carregou.connect(_segurar)
	_segurar()

func _tocar(som: String, db := -6.0) -> void:
	_som.stream = Kit.som(som)
	_som.volume_db = db
	_som.play()

func _explicar(chave: String, texto: String) -> void:
	if not Nivel.dicas():
		return
	if not _primeira.has(chave):
		_primeira[chave] = true
		dica.emit(texto)

func _montar_lanterna() -> void:
	_bracos.add_child(_esquerda)
	var m := _mao_de_perto()
	m.basis = Basis(Vector3.BACK, PI) * Basis.from_euler(Vector3(1.0, PI, 0)) * Basis.from_scale(Vector3(-1, 1, 1))
	_esquerda.add_child(m)
	var l := Kit.modelo("Lanterna")
	l.rotation.y = PI
	l.position.z = -0.03
	_esquerda.add_child(l)
	_camada(_esquerda)
	_reflexo.light_color = Color(1, 0.86, 0.66)   # a luz que sobra nas maos
	_reflexo.omni_range = 0.7
	_reflexo.light_cull_mask = 2
	_reflexo.position = Vector3(-0.02, 0.03, -0.42)
	_bracos.add_child(_reflexo)

func _mao_de_perto() -> Node3D:
	var m := Kit.modelo("Mao")
	m.rotation.y = PI
	return m

func _camada(n: Node) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Balanco dos passos, atraso do olhar e o gesto de jogar.
func _mover_bracos(dt: float) -> void:
	var c := davi.cam
	var acesa := davi._facho.visible or girando
	_ergue_e = move_toward(_ergue_e, 1.0 if acesa else 0.0, dt * 3.5)
	_ergue_d = move_toward(_ergue_d, 1.0 if _na_mao != "" else 0.0, dt * 3.5)
	_lanco = maxf(0.0, _lanco - dt * 2.6)
	var olhar := Vector2(c.yaw, c.pitch)
	var atraso := (olhar - _olhar).limit_length(0.09)
	_olhar = _olhar.lerp(olhar, 1.0 - exp(-11.0 * dt))
	var f := davi.mov.fase * TAU
	var k := c._passada
	var passo := Vector3(sin(f) * 0.020, -absf(cos(f)) * 0.022, 0) * k
	var respira := sin(c._t * 1.4) * 0.004
	_bracos.position = Vector3(atraso.x * 0.35, -atraso.y * 0.35 + respira, 0) * 0.5
	_bracos.rotation = Vector3(-atraso.y * 0.5, -atraso.x * 0.5, 0)
	var e := smoothstep(0.0, 1.0, _ergue_e)
	_esquerda.position = Vector3(-0.27, -0.235 - 0.4 * (1.0 - e), -0.52) + passo * Vector3(1, 1, 1)
	_esquerda.rotation = Vector3(0.05 - 0.7 * (1.0 - e), -0.10, 0.10)
	if girando:
		_esquerda.position += Vector3(cos(c._t * 11.0), sin(c._t * 11.0), 0) * 0.012
	_esquerda.visible = e > 0.01
	var g := smoothstep(0.0, 1.0, _ergue_d)
	var puxa := 1.0 if mirando else 0.0
	_vista.position = _vista.position.lerp(Vector3(0.28 + 0.05 * puxa, -0.235 - 0.4 * (1.0 - g) + 0.10 * puxa, -0.54 + 0.14 * puxa) + passo * Vector3(1, -1, 1) + Vector3(-0.12, 0.10, -0.25) * _lanco, 1.0 - exp(-16.0 * dt))
	_vista.rotation = Vector3(0.10 + 0.45 * puxa - 0.9 * _lanco, 0.12, -0.12)
	_reflexo.visible = davi._facho.visible
	_reflexo.light_energy = davi._facho.light_energy * 0.014

func _segurar() -> void:
	var q: String = "ovo" if davi.carregando else (Mochila.atual if Mochila.tem(Mochila.atual) else "")
	if q == _na_mao:
		return
	_na_mao = q
	for lugar: Node3D in [_mao, _vista]:
		for f in lugar.get_children():
			f.queue_free()
		if lugar == _vista and q != "":
			if q != "ovo":                       # o ovo vai junto do peito, nos dois bracos
				_vista.add_child(_mao_de_perto())
			_vista.position.y = -0.6             # troca por baixo da tela
			_ergue_d = 0.0
		if q != "":
			var m: Node3D = _casca() if q == "ovo" and lugar == _vista else Kit.modelo(q.capitalize())
			if lugar == _vista:
				if q == "pedra":               # aparece por cima do punho
					m.position = Vector3(-0.005, 0.058, -0.012)
					m.scale = Vector3.ONE * 1.15
				if q == "ovo":
					m.position = Vector3(-0.22, -0.20, 0.0)
					m.rotation = Vector3(0.25, 0.6, 0.12)
					m.scale = Vector3.ONE * 0.5
				if q == "curativo":
					m.scale = Vector3.ONE * 0.75
				if q == "gravador":
					m.position = Vector3(0, 0.055, -0.03)
					m.rotation.y = PI
			if lugar == _mao:
				m.position = Vector3(0, 0.10, 0.02)
				if q == "ovo":
					m.scale = Vector3.ONE * 0.6
			lugar.add_child(m)
	_camada(_vista)

## So a casca, sem os gravetos do ninho grudados nela. Feita uma vez, com o mesmo material do ovo que esta no chao:
## pegar o ovo nao pede nada de novo a placa de video.
static var _casca_malha: ArrayMesh
func _casca() -> Node3D:
	var g := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _casca_malha
	g.add_child(mi)
	return g

func _preparar_casca() -> void:
	if _casca_malha:
		return
	var o := Kit.modelo("Ovo")
	var de: MeshInstance3D = o.find_children("*", "MeshInstance3D", true, false)[0]
	_casca_malha = ArrayMesh.new()
	_casca_malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, de.mesh.surface_get_arrays(0))
	_casca_malha.surface_set_material(0, de.get_surface_override_material(0))
	o.free()

const SEGURA := 0.35            # menos que isso larga o gravador no chao; mais, toca na mao
var tocando := 0.0              # ha quanto tempo ele segura o botao
var ouvido := ""                # o ultimo som ao alcance que ele ja tinha, so para a tela dizer
var _ouvido_t := 0.0
var _fala := AudioStreamPlayer.new()
var _chama_t := 0.0

func _ouvir_animal(_especie: String, som: String, pos: Vector3) -> void:
	if not Mochila.FITAS.has(som) or not Mochila.tem("gravador") or pos.distance_to(davi.global_position) >= 70:
		return
	if Missoes.sons.has(som) and not davi.get_parent() is Treino:      # essa ele ja tem
		ouvido = som
		_ouvido_t = 4.0
	else:
		chamado = som
		_chamado_t = 6.0

## No banco do caminhao: so usa o que esta no painel.
var ocupadas := false

func _process(dt: float) -> void:
	_mover_bracos(dt)
	_mao.visible = davi.cam._visivel and not davi.morto
	_bracos.visible = not davi.cam._visivel and not binoculo and not davi.morto and not ocupadas
	if not Arremesso.FORCA.has(Mochila.atual):      # trocou de item com o braco erguido
		mirando = false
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
	_ouvido_t -= dt
	if _ouvido_t < 0:
		ouvido = ""
	_lanterna(dt)
	if not davi.controle:
		_calar()
		mirando = false
		binoculo = false
		progresso = 0
		alvo = null
		ponto = null
		davi.cam.zoom = false
		return
	binoculo = Input.is_action_pressed("binoculo")
	davi.cam.zoom = binoculo
	_foto_t -= dt
	if retrato:
		retrato.t -= dt
		if retrato.t < 0:
			retrato = {}
	if binoculo and Retratos.tem_camera() and Input.is_action_just_pressed("usar"):
		fotografar()
	if not binoculo or not Retratos.tem_camera():
		if davi.cam._perto <= 0:
			davi.cam.lente = Retratos.LENTES[0]
	elif Input.is_action_just_pressed("item_mais") or Input.is_action_just_pressed("item_menos"):      # a roda abre e fecha o zoom
		var k := Retratos.LENTES.find(davi.cam.lente) + (1 if Input.is_action_just_pressed("item_mais") else -1)
		davi.cam.lente = Retratos.LENTES[clampi(k, 0, Retratos.LENTES.size() - 1)]
	_procurar()
	if ponto:
		if Input.is_action_pressed("pegar"):
			ponto.usar(dt, Input.is_action_just_pressed("pegar"))
	elif alvo and Input.is_action_just_pressed("pegar"):
		_pegar()
	if ocupadas:
		return
	var na_mao := Mochila.atual == "gravador" and Mochila.tem("gravador")
	if Input.is_action_just_pressed("gravar"):
		if chamado != "":
			_captar()
		elif na_mao:
			Mochila.captar = not Mochila.captar
			_tocar("clique")
	if na_mao and not Mochila.captar and Input.is_action_just_pressed("fita"):
		_calar()
		Mochila.trocar_fita(1)
		_tocar("clique", -10)
	_voltar_gravador()
	for i in 4:
		if Input.is_action_just_pressed("item%d" % (i + 1)):
			if Mochila.ORDEM[i] == "gravador" and not Mochila.tem("gravador"):
				if not Mochila.emprestado and Mochila.dono_do_gravador():
					_recolher_gravador()
				else:
					dica.emit("Você ainda não tem um gravador.")
			Mochila.escolher(Mochila.ORDEM[i])
			mirando = false
	var roda := not (binoculo and Retratos.tem_camera())
	if roda and Input.is_action_just_pressed("item_mais"):
		Mochila.girar(1)
		mirando = false
	if roda and Input.is_action_just_pressed("item_menos"):
		Mochila.girar(-1)
		mirando = false
	_usar(dt)
	_obs -= dt
	if _obs < 0:
		_obs = 0.2
		_observar(0.2)

func _usar(dt: float) -> void:
	var q: String = Mochila.atual
	if q != "gravador" or not Mochila.tem(q) or binoculo or davi.carregando:
		_calar()
	if binoculo or davi.carregando or not Mochila.tem(q):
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
			_usar_gravador(dt)
		"curativo":
			if davi.ferimentos == 0:
				if Input.is_action_just_pressed("usar"):
					_tocar("clique", -14)
					dica.emit("Você está inteiro. Guarde o curativo.")
				progresso = 0
			elif Input.is_action_pressed("usar") and davi.ferimentos > 0 and davi.mov.velocidade() < 0.3:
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
	_lanco = 1.0
	if q == "sinalizador":
		_tocar("sinalizador_acende", -2)
	Arremesso.lancar(davi.get_parent(), q, _origem(), _impulso())
	Mochila.por(q, -1)

## Captar: o botao grava o que acabou de soar. Reproduzir: um toque larga no chao, tocando; segurar toca na mao.
func _usar_gravador(dt: float) -> void:
	if Mochila.captar:
		_calar()
		if Input.is_action_just_pressed("usar"):
			if chamado != "":
				_captar()
			else:
				_tocar("clique", -10)
				dica.emit(tr("Esse som você já tem.") if ouvido != "" else tr("Nada para captar agora. Espere um animal chamar."))
		return
	if Input.is_action_just_pressed("usar"):
		tocando = 0.001
	elif tocando > 0:
		if not Input.is_action_pressed("usar"):
			var curto := tocando < SEGURA
			_calar()
			if curto:
				largar_gravador()
			return
		tocando += dt
		if tocando < SEGURA:
			return
		if not _fala.is_inside_tree():
			_fala.volume_db = 0
			add_child(_fala)
		if not _fala.playing:
			_fala.stream = Kit.som(Mochila.fita)
			_fala.play()
		_chama_t -= dt
		if _chama_t < 0:
			_chama_t = 2.0
			Ruido.distrair(davi.global_position, 30, Mochila.fita)

func _calar() -> void:
	tocando = 0.0
	_chama_t = 0.0
	if _fala.playing:
		_fala.stop()

func _captar() -> void:
	Mochila.fita = chamado
	_tocar("clique")
	dica.emit(tr("Gravado: %s") % tr(Mochila.FITAS[chamado]) + "\n" + tr("Com o gravador na mão, [R] escolhe qual som tocar."))
	chamado = ""
	Mochila.captar = false             # ja fica pronto para tocar o que captou
	Mochila.mudou.emit()

## O gravador nunca se perde: longe dele, ou numa cena nova, volta para a mochila. A tecla 3 chama antes.
const LONGE := 30.0

func _no_chao() -> Gravador:
	for g: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if g is Gravador and not g.pego and not g.is_queued_for_deletion():
			return g
	return null

func _voltar_gravador() -> void:
	if Mochila.tem("gravador") or Mochila.emprestado or not Mochila.dono_do_gravador() or davi.get_parent() is Treino:
		return
	var g := _no_chao()
	if g == null or g.global_position.distance_to(davi.global_position) > LONGE:
		_recolher_gravador()

func _recolher_gravador() -> void:
	var g := _no_chao()
	if g:
		g.pegar()
		g.queue_free()
		dica.emit("O gravador voltou para a mochila.")
	else:
		Mochila.por("gravador")
	_tocar("item", -12)

func _exit_tree() -> void:
	if not _fala.is_inside_tree():
		_fala.free()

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
	var menor := INF
	for p: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if p.pego:
			continue
		var d := p.global_position - davi.global_position
		var a := Vector2(d.x, d.z).length() - (1.2 if p is Gravador else 0.0)      # o gravador largado se pega de mais longe
		if absf(d.y) > 1.8 or a >= 2.0:
			continue
		if not p is Gravador and not Mochila.cabe(p.tipo):      # o que nao cabe nao tampa o que esta do lado
			a += 5.0
		if a < menor:
			menor = a
			alvo = p

	# entre varias coisas ao alcance, vale a que ele esta olhando
	var olhar := -davi.cam.global_basis.z * Vector3(1, 0, 1)
	var nota := func(p: Vector3) -> float:
		var d := (p - davi.global_position) * Vector3(1, 0, 1)
		return d.length() - 0.8 * olhar.normalized().dot(d.normalized())
	var folga := func(q: Ponto) -> float: return 20.0 if q.cede else 0.0
	var melhor: float = nota.call(alvo.global_position) if alvo else INF
	for p: Ponto in get_tree().get_nodes_in_group("pontos"):
		var d := p.global_position - davi.global_position
		if p.ativo and Vector2(d.x, d.z).length() < p.alcance and nota.call(p.global_position) + folga.call(p) < melhor:
			melhor = nota.call(p.global_position) + folga.call(p)
			ponto = p
	if ponto:
		alvo = null

func _pegar() -> void:
	if not Mochila.cabe(alvo.tipo) and not alvo is Gravador:
		dica.emit(tr("Não cabe mais: %s") % tr(Mochila.NOMES[alvo.tipo]))
		return
	_tocar("item", -10)
	alvo.pegar()
	match alvo.tipo:
		"pedra" when Missoes.feita("l_pedra") or Missoes.feita("l_agua"): pass
		"pedra": _explicar("pedra", "Segure o botão esquerdo para mirar e solte para jogar. O barulho atrai quem escuta.")
		"sinalizador": _explicar("sinalizador", "Fogo afasta os Deinonychus. O T. rex vai até ele.")
		"gravador": _explicar("gravador", "Toca uma fita no chão e chama quem ouvir. [G] grava um animal, [R] escolhe o som.")
		"curativo": _explicar("curativo", "Ferido, fique parado e segure o botão esquerdo.")
	alvo = null

## O que se disse da ultima foto ja saiu da tela.
func sem_recado() -> bool:
	return _foto_t < -3.8 or not Retratos.tem_camera()

## Um clique com o binoculo no rosto. O barulho e pequeno, mas quem esta do lado escuta.
func fotografar() -> void:
	if _foto_t > 0 or davi.cam._perto < 0.6:
		return
	_foto_t = 1.2
	_tocar("obturador", -6)
	Ruido.emitir(davi.global_position, 7.0)
	_observar(0.0)
	if observado == "":
		dica.emit(tr("Nenhum animal na foto. Ponha ele no meio da imagem."))
		return
	var e := observado
	var v := _qual
	var costas := v.frente().dot((davi.cam.global_position - v.global_position).normalized()) < -0.35
	var n := Retratos.nota(inteiro, grande, costas)
	var cortado := inteiro < 0.9
	var img: Image = await Retratos.revelar(davi.cam, v)
	if img == null or not is_inside_tree():
		return
	fotografou.emit(e)
	var nova: bool = not Missoes.fotos.has(e)
	if not Retratos.guardar(e, img, n):
		dica.emit(tr("A foto que você já tem de %s é melhor. Ficou com ela.") % Caderno.PAGINAS[e][0])
		return
	retrato = {"especie": e, "estrelas": n, "textura": Retratos.foto(e), "t": 4.5}
	if nova:
		Caderno.observar(e, maxf(0.15 * n, Caderno.NIVEIS[0] - Caderno.visto[e]))
	if Missoes.passo[Retratos.MISSAO] < 4 and Retratos.conferir():
		_tocar("elite", -8)
		return
	dica.emit(tr("Foto perfeita.") if n == 3 else tr("Cortou um pedaço. Gire a roda do mouse para abrir a imagem.") if cortado else tr("Ele está de costas. De frente ou de lado vale mais uma estrela.") if costas else tr("Corpo inteiro, mas pequeno. Aproxime com a roda do mouse."))

## O animal a vista, ou o que estava ha pouco.
func visto_agora() -> String:
	_observar(0.0)
	return _visto if _visto != "" and Time.get_ticks_msec() - _visto_em < 4000 else ""

func _lanterna(dt: float) -> void:
	if davi._facho.visible:
		Mochila.bateria = maxf(0.0, Mochila.bateria - GASTO * Nivel.gasto() * dt)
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

## Comprimento de cada corpo, em metros, para saber quanto dele aparece.
const COMPRIDO := {"trex": 11.0, "deinonychus": 2.8, "brachiosaurus": 17.0, "quetzalcoatlus": 4.0, "spinosaurus": 12.0, "triceratops": 7.5, "parasaurolophus": 8.0, "stegosaurus": 8.0, "ankylosaurus": 6.0, "pachycephalosaurus": 3.8, "carnotaurus": 7.0, "dilophosaurus": 5.0, "cryolophosaurus": 6.0, "nanuqsaurus": 6.4, "leaellynasaura": 2.6, "sanajeh": 1.5, "compsognathus": 0.9}

## [quanto do corpo esta na imagem, quao grande ele aparece], de 0 a 1.
func enquadrado(v: Vulto) -> Vector2:
	var tela := get_viewport().get_visible_rect().size
	var de := Vector2.INF
	var ate := -Vector2.INF
	var dentro := 0
	for i in 5:
		for h: float in [0.25, 1.75]:
			var p: Vector3 = v.global_position + v.frente() * COMPRIDO[v.especie] * v.scale.x * (i - 2) * 0.23 + Vector3.UP * v.centro() * h
			if davi.cam.is_position_behind(p):
				continue
			var q := davi.cam.unproject_position(p) / tela
			var cabe := Rect2(0.04, 0.04, 0.92, 0.92)
			if binoculo:                          # as duas lentes redondas
				var c := (q - Vector2(0.5, 0.5)) * Vector2(tela.x / tela.y, 1.0)
				if minf(c.distance_to(Vector2(-0.24, 0)), c.distance_to(Vector2(0.24, 0))) > 0.44:
					continue
			elif not cabe.has_point(q):
				continue
			dentro += 1
			de = de.min(q)
			ate = ate.max(q)
	if dentro == 0:
		return Vector2.ZERO
	return Vector2(dentro / 10.0, clampf(maxf(ate.x - de.x, ate.y - de.y) / 0.28, 0, 1))

## O que tapa a vista entre os dois pontos. As paredes invisiveis, que so barram o corpo, nao contam.
func _na_frente(de: Vector3, ate: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(de, ate, 1)
	var fora: Array[RID] = []
	for i in 6:
		q.exclude = fora
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if not h or not h.collider.has_meta("invisivel"):
			return h
		fora.append(h.rid)
	return {}

## Animal a vista, perto do centro da tela e sem nada na frente: a pagina dele vai enchendo.
func _observar(dt: float) -> void:
	observado = ""
	inteiro = 0.0
	grande = 0.0
	var qual: Vulto = null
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
		var h := _na_frente(c.global_position, p)
		if h and not v.is_ancestor_of(h.collider) and h.position.distance_to(p) > 2.5 * v.scale.x + 0.5:
			continue
		melhor = k
		observado = v.especie
		qual = v
	_qual = qual
	if observado != "":
		_visto = observado
		_visto_em = Time.get_ticks_msec()
		var e := enquadrado(qual)
		inteiro = e.x
		grande = e.y
		# o corpo inteiro e grande na imagem enche em 3 s; so um pedaco, em 10
		var k := e.x * e.x * lerpf(0.35, 1.0, e.y)
		Caderno.observar(observado, dt * (lerpf(1.0 / 10.0, 1.0 / 3.0, k) if binoculo else lerpf(1.0 / 28.0, 1.0 / 8.0, k)))
