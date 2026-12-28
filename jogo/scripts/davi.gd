class_name Davi
extends CharacterBody3D
## O jogador. Une controles, fisica, animacao e barulho.

const EM_PE := 1.78
const AGACHADO := 1.2
const RAIO := 0.28
const VIDAS := 3
const SARAR := 50.0             # segundos sem apanhar para melhorar sozinho; o curativo e na hora

signal ferido
signal carregou
signal morreu(regra: String)

var mov := Locomocao.new()
var cam: CameraJogador
var controle := true            # falso durante cenas
var encolhido := false          # abaixado a forca, mesmo sem controle
var ferimentos := 0
var morto := false
var carregando := false         # um ovo nos bracos: nao corre nem usa os itens
var piso := "Terra"
var ultimo_som := 0.0
var agua := 0.0                 # metros de agua em volta das pernas
var ultimo_som_em := -99.0
## funcao opcional da cena: (Vector3) -> [nome do piso, multiplicador do som]
var ler_piso := Callable()

var _forma := CollisionShape3D.new()
var _capsula := CapsuleShape3D.new()
var _visual := Node3D.new()
var _anim: AnimationPlayer
var _passos: Array[AudioStream] = []
var _som: AudioStreamPlayer
var _facho := SpotLight3D.new()
var ferramentas: Ferramentas
var _gesto := 0.0
var _corpo: Array[MeshInstance3D] = []
var sujo := 0.0                 # sangue na roupa, 0 a 1; seca, e so sai na agua
var _manchas := ShaderMaterial.new()
var lama := 0.0                 # segundos sem cheiro; a agua leva
var _barro := ShaderMaterial.new()
var _no_ar := 0.0
var _atual := ""
var _pular := false
var baixo := false              # C agacha e fica; Ctrl so enquanto segura
var _sem_dano := 0.0
var _sarando := 0.0
var _gota := 0.0
var _poca: Array[Decal] = []
var _jorro := CPUParticles3D.new()
var _coracao: AudioStreamPlayer
var _dor: AudioStreamPlayer

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 8            # 8: o fundo do lago, que so segura o jogador
	floor_max_angle = deg_to_rad(48)
	floor_snap_length = 0.35
	_capsula.radius = RAIO
	_forma.shape = _capsula
	add_child(_forma)
	_altura(EM_PE)
	add_child(_visual)
	var m := Kit.modelo("Davi")
	m.rotation.y = PI          # o modelo olha para +Z; a Godot usa -Z como frente
	_visual.add_child(m)
	for x in m.find_children("*", "MeshInstance3D", true, false):
		_corpo.append(x)
		x.material_overlay = _manchas
	_anim = m.find_children("*", "AnimationPlayer", true, false)[0]
	for a in _anim.get_animation_list():
		if a not in ["Cair", "Arremessar"]:
			_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_preparar_manchas()
	_barro.shader = _manchas.shader
	_barro.set_shader_parameter("ruido", _manchas.get_shader_parameter("ruido"))
	_barro.set_shader_parameter("fresco", Vector3(0.060, 0.040, 0.024))
	_barro.set_shader_parameter("velho", Vector3(0.150, 0.112, 0.076))
	_preparar_sangue()
	_som = Kit.fonte(self)
	_som.max_polyphony = 3
	for i in 4:
		_passos.append(Kit.som("passo%d" % (i + 1)))
	_facho.spot_range = 24
	_facho.light_cull_mask = ~2
	_facho.spot_angle = 27
	_facho.spot_attenuation = 0.8
	_facho.light_energy = 5
	_facho.light_color = Color(1, 0.9, 0.72)
	_facho.light_volumetric_fog_energy = 1.4
	_facho.shadow_enabled = true
	_facho.visible = false
	_facho.top_level = true
	_facho.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_facho)
	vidro()
	ferramentas = Ferramentas.new()
	ferramentas.davi = self
	(func() -> void: add_child(ferramentas)).call_deferred()   # depois da camera

func _altura(h: float) -> void:
	_capsula.height = h
	_forma.position.y = h / 2.0

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("abaixar") and controle:
		baixo = not baixo
	if e.is_action_pressed("saltar"):
		_pular = not baixo
		baixo = false
	if e.is_action_pressed("lanterna") and controle:
		_facho.visible = not _facho.visible
		_tocar(Kit.som("clique"), -8, 1)
		_barulho(1.5)

func pedir_pulo() -> void:
	_pular = true

func _physics_process(dt: float) -> void:
	var m := Input.get_vector("esquerda", "direita", "frente", "tras") if controle else Vector2.ZERO
	var d3 := Basis(Vector3.UP, cam.yaw) * Vector3(m.x, 0, m.y)
	var d := Vector2(d3.x, d3.z)
	# em 1a pessoa o corpo segue o olhar; em 3a vira para onde anda
	var alvo := rotation.y
	if cam.primeira:
		alvo = cam.yaw
	elif d.length() > 0.1:
		alvo = atan2(-d.x, -d.y)
	rotation.y = lerp_angle(rotation.y, alvo, 1.0 - exp(-(25.0 if cam.primeira else 11.0) * dt))
	var frente := Vector2(-sin(rotation.y), -cos(rotation.y))
	var sentido := -1 if frente.dot(mov.vel) < -0.2 else 1

	if Input.is_action_just_pressed("correr"):
		baixo = false
	var y := mov.atualizar(dt, d, controle and not carregando and Input.is_action_pressed("correr"), encolhido or controle and (baixo or Input.is_action_pressed("agachar")), _pular and controle, is_on_floor(), _pode_levantar(), sentido)
	_pular = false
	_altura(AGACHADO if mov.agachado else EM_PE)
	_ferimentos(dt)
	_sujar(dt)
	_secar(dt)
	velocity = Vector3(mov.vel.x, y, mov.vel.y)
	floor_snap_length = 0.0 if mov.vel_y > 0 else 0.35
	move_and_slide()
	if is_on_ceiling() and mov.vel_y > 0:
		mov.vel_y = 0
	if is_on_wall():
		mov.vel = mov.vel.lerp(Vector2(velocity.x, velocity.z), 0.5)

	if mov.deu_passo:
		_tocar(Kit.som(["agua1", "agua2"].pick_random()) if agua > 0.05 else _passos.pick_random(), -26.0 if mov.agachado else (-6.0 if mov.correndo_de_fato() else -14.0), randf_range(0.92, 1.08))
		_barulho(mov.som_do_passo())
	if mov.pulou:
		_tocar(_passos[0], -16, 1.25)
		_barulho(mov.som_pulo)
	var q := Locomocao.som_da_queda(mov.impacto)
	if q > 0:
		_tocar(_passos[0], -4, 0.75)
		_barulho(q)
	_animar(dt, sentido)

func _pode_levantar() -> bool:
	if not mov.agachado:
		return true
	var s := CapsuleShape3D.new()
	s.radius = RAIO * 0.9
	s.height = EM_PE - 0.35
	var p := PhysicsShapeQueryParameters3D.new()
	p.shape = s
	p.collision_mask = 1
	p.transform = Transform3D(Basis(), global_position + Vector3.UP * (0.37 + s.height / 2.0))
	return get_world_3d().direct_space_state.intersect_shape(p, 1).is_empty()

func _tocar(s: AudioStream, db: float, tom: float) -> void:
	_som.stream = s
	_som.volume_db = db
	_som.pitch_scale = tom
	_som.play()

func _barulho(alcance: float) -> void:
	var k := 1.0
	piso = "Terra"
	var r := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3, global_position + Vector3.DOWN * 0.6, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(r)
	if h and h.collider.has_meta("piso"):
		piso = h.collider.get_meta("piso")
		k = h.collider.get_meta("som")
	elif ler_piso.is_valid():
		var v: Array = ler_piso.call(global_position)
		piso = v[0]
		k = v[1]
	ultimo_som = alcance * k
	ultimo_som_em = Time.get_ticks_msec() / 1000.0
	Ruido.emitir(global_position, ultimo_som)

func _animar(dt: float, sentido: int) -> void:
	if morto:
		return
	_no_ar = 0.0 if mov.no_chao else _no_ar + dt
	var v := mov.velocidade()
	_gesto = maxf(0.0, _gesto - dt)
	if _gesto > 0 and v < 0.6:
		return
	var n := "Parado"
	if mov.pulou or _no_ar > 0.15 or (_atual == "Ar" and not mov.no_chao):
		n = "Ar"
	elif mov.agachado:
		n = "AgachadoAndar" if v > 0.25 else "AgachadoParado"
	elif v > 0.25:
		n = "Correr" if mov.correndo_de_fato() else "Andar"
	var passada := n in ["Andar", "Correr", "AgachadoAndar"]
	if n != _atual:
		_atual = n
		_anim.play(n, 0.2)
	if passada:                # o pe toca o chao junto com o som
		var t := _anim.current_animation_length
		_anim.speed_scale = sentido * v / (2.0 * mov.comprimento_passo()) * t
		var erro := wrapf(_anim.current_animation_position / t - mov.fase, -0.5, 0.5)
		if absf(erro) > 0.06:
			_anim.seek(mov.fase * t, true)
	else:
		_anim.speed_scale = 1.0

## Quem levou a figura de Teatro de Sombras tem um T. rex no vidro da lanterna.
func vidro() -> void:
	_facho.light_projector = load("res://texturas/teatro_lanterna.png") if Missoes.teatro == "levou" else null

func lanterna() -> bool:
	return _facho.visible and Mochila.bateria > 0.02

## Olhando de frente para algo? Conta o rumo, com folga na altura: de perto e agachado o olhar passa por baixo do bicho.
func encara(p: Vector3, abertura := 0.90) -> bool:
	var c := cam.global_transform
	var v := p - c.origin
	var f := -c.basis.z
	var plano := Vector2(v.x, v.z)
	return Vector2(f.x, f.z).normalized().dot(plano.normalized()) > abertura and absf(asin(clampf(f.y, -1, 1)) - atan2(v.y, plano.length())) < 0.65

## Lanterna acesa ou fogo por perto: da para ver o jogador de longe.
func iluminado() -> bool:
	return lanterna() or perto_do_fogo(6.0)

func perto_do_fogo(raio: float) -> bool:
	return get_tree().get_nodes_in_group("fogo").any(func(f: Node3D) -> bool: return f.global_position.distance_to(global_position) < raio)

## Movimento de corpo inteiro, so quando parado.
func gesto(nome: String) -> void:
	if mov.velocidade() < 0.6 and not mov.agachado:
		rotation.y = cam.yaw
		_gesto = _anim.get_animation(nome).length
		_atual = nome
		_anim.speed_scale = 1.0
		_anim.play(nome, 0.08)

func carregar(sim: bool) -> void:
	carregando = sim
	carregou.emit()

func curar() -> void:
	ferimentos = maxi(0, ferimentos - 1)
	_sarando = SARAR

func _preparar_manchas() -> void:
	_manchas.shader = load("res://scripts/sangue_roupa.gdshader")
	_manchas.set_shader_parameter("ruido", Restos._ruido())

## Ferido, a roupa se encharca; curado, o sangue seca e fica. So a agua leva.
func _sujar(dt: float) -> void:
	sujo = maxf(sujo, [0.0, 0.62, 0.95][mini(ferimentos, 2)])
	if agua > 0.3:
		sujo = move_toward(sujo, 0.0 if ferimentos == 0 else 0.4, dt * 0.06)
	_manchas.set_shader_parameter("quanto", sujo)
	_manchas.set_shader_parameter("seco", move_toward(float(_manchas.get_shader_parameter("seco") if _manchas.get_shader_parameter("seco") != null else 0.0), 0.0 if ferimentos > 0 else 1.0, dt * (4.0 if ferimentos > 0 else 0.02)))

## Coberto de lama: sem cheiro e com menos vulto, ate secar.
const LAMA := 150.0

func enlamear() -> void:
	lama = LAMA
	_tocar(Kit.som("agua1"), -6, 0.6)

func _secar(dt: float) -> void:
	var antes := lama
	lama = maxf(0.0, lama - dt * (25.0 if agua > 0.3 else 1.0))
	if antes > 0 and lama <= 0 and ferramentas:
		ferramentas.dica.emit(tr("A lama saiu. Eles voltam a sentir o seu cheiro."))
	if (_manchas.next_pass != null) != (lama > 0):
		_manchas.next_pass = _barro if lama > 0 else null
	if lama > 0:
		_barro.set_shader_parameter("quanto", minf(1.35, 0.6 + lama / 60.0))
		_barro.set_shader_parameter("seco", 1.0 - lama / LAMA)

func _preparar_sangue() -> void:
	_coracao = Kit.fonte(self, "coracao", -8)
	_dor = Kit.fonte(self)
	var m := SphereMesh.new()
	m.radius = 0.022
	m.height = 0.044
	m.radial_segments = 6
	m.rings = 3
	var c := StandardMaterial3D.new()
	c.albedo_color = Color(0.16, 0.005, 0.005)
	c.roughness = 0.25
	m.material = c
	_jorro.mesh = m
	_jorro.emitting = false
	_jorro.one_shot = true
	_jorro.explosiveness = 0.92
	_jorro.amount = 34
	_jorro.lifetime = 0.7
	_jorro.direction = Vector3.UP
	_jorro.spread = 70
	_jorro.initial_velocity_min = 1.2
	_jorro.initial_velocity_max = 4.0
	_jorro.gravity = Vector3(0, -11, 0)
	_jorro.local_coords = false
	_jorro.position.y = 1.15
	add_child(_jorro)

## Um golpe. Tres ferimentos matam; a regra e a frase que a morte ensina.
func ferir(n: int, de: Vector3, regra := "") -> void:
	if morto or _sem_dano > 0 or Nivel.paz() and regra != "":
		return
	ferimentos = mini(VIDAS, ferimentos + n)
	_sem_dano = 1.4
	_sarando = SARAR
	var fora := (global_position - de) * Vector3(1, 0, 1)
	fora = fora.normalized() if fora.length() > 0.01 else Vector3.BACK
	mov.vel += Vector2(fora.x, fora.z) * 3.5
	cam.golpe(fora)
	_jorro.restart()
	_pingar(1.5)
	_dor.stream = Kit.som("impacto")
	_dor.volume_db = -2
	_dor.play()
	ferido.emit()
	if ferimentos >= VIDAS:
		morto = true
		controle = false
		_facho.visible = false
		_atual = "Cair"
		_anim.speed_scale = 1.0
		_anim.play("Cair", 0.12)
		_pingar(3.2)
		morreu.emit(regra)

func reviver(p: Vector3, yaw: float) -> void:
	morto = false
	set_physics_process(true)
	controle = true
	baixo = false
	ferimentos = 0
	lama = 0.0
	_sem_dano = 2.0
	mov.vel = Vector2.ZERO
	mov.folego = 1.0
	global_position = p
	rotation.y = yaw
	cam.yaw = yaw
	cam.pitch = 0.0
	_atual = ""
	reset_physics_interpolation()

func _ferimentos(dt: float) -> void:
	_sem_dano = maxf(0.0, _sem_dano - dt)
	var k: float = [1.0, 0.92, 0.82, 0.82][ferimentos]     # manca
	k *= lerpf(1.0, 0.45, clampf(agua / 1.2, 0.0, 1.0))
	mov.andar = 1.9 * k
	mov.correr = 4.8 * k * lerpf(1.0, 0.6, clampf(agua / 0.4, 0.0, 1.0))      # correr na água quase não adianta
	if ferimentos == 0 or morto:
		return
	_sarando -= dt
	if _sarando <= 0:
		ferimentos -= 1
		_sarando = SARAR
	_gota -= dt * mov.velocidade()
	if _gota < 0:                      # deixa rastro, que o T. rex fareja
		_gota = 1.7
		_pingar(randf_range(0.25, 0.5))
	if not _coracao.playing:
		_coracao.volume_db = -14 + ferimentos * 4
		_coracao.play()

func _pingar(tam: float) -> void:
	var s: Decal
	if _poca.size() < 36:
		s = Decal.new()
		s.texture_albedo = load("res://texturas/sangue.png")
		s.top_level = true
		s.cull_mask = 1
		s.upper_fade = 0.1
		add_child(s)
	else:
		s = _poca.pop_front()
	_poca.append(s)
	s.size = Vector3(tam, 1.2, tam)
	s.global_position = global_position + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
	s.rotation.y = randf() * TAU
	s.reset_physics_interpolation()

func mostrar_corpo(sim: bool) -> void:
	for m in _corpo:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sim else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

## Chamado pela camera, depois que ela se posiciona.
func mirar_lanterna(t: Transform3D, dt: float) -> void:
	var olho := get_global_transform_interpolated().origin + Vector3.UP * (0.85 if mov.agachado else 1.4)
	_facho.global_position = olho + t.basis * Vector3(-0.2 if cam.primeira else 0.22, 0, -0.35)
	_facho.global_basis = Basis(_facho.global_basis.get_rotation_quaternion().slerp(t.basis.get_rotation_quaternion(), 1.0 - exp(-12.0 * dt)))
