class_name Vulto
extends Node3D
## O corpo de um dinossauro: anda por pontos, desvia dos troncos e faz o chao tremer.
## Quem percebe e ataca e o Predador, que herda daqui.

signal chegou
signal atingido(tipo: String)    # levou uma pedra ou um sinalizador

# velocidade natural das animacoes (m/s), som da pisada, tremor
const ESPECIES := {
	"trex": {"andar": 2.66, "correr": 7.3, "pisada": "pisada", "db": 6.0, "tremor": 1.25, "alcance": 90.0},
	"deinonychus": {"andar": 1.25, "correr": 4.6, "pisada": "folhas", "db": -14.0, "tremor": 0.0, "alcance": 30.0},
	"brachiosaurus": {"andar": 1.45, "correr": 1.45, "pisada": "pisada", "db": 2.0, "tremor": 0.55, "alcance": 140.0},
	"quetzalcoatlus": {"andar": 1.7, "correr": 1.7, "pisada": "garra1", "db": -8.0, "tremor": 0.0, "alcance": 40.0},
	"spinosaurus": {"andar": 2.06, "correr": 5.5, "nadar": 2.4, "pisada": "agua2", "db": 4.0, "tremor": 0.7, "alcance": 60.0},
	"triceratops": {"andar": 0.95, "correr": 5.0, "pisada": "pisada", "db": -4.0, "tremor": 0.5, "alcance": 55.0},
	"parasaurolophus": {"andar": 0.92, "correr": 5.2, "pisada": "pisada", "db": -12.0, "tremor": 0.12, "alcance": 45.0},
	"stegosaurus": {"andar": 0.95, "correr": 3.9, "pisada": "pisada", "db": -8.0, "tremor": 0.25, "alcance": 45.0},
	"ankylosaurus": {"andar": 0.63, "correr": 2.5, "pisada": "pisada", "db": -10.0, "tremor": 0.2, "alcance": 45.0},
	"pachycephalosaurus": {"andar": 0.51, "correr": 2.04, "nadar": 2.04, "pisada": "folhas", "db": -14.0, "tremor": 0.0, "alcance": 28.0},      # nadar: aqui, a corrida de cabeca baixa
	"carnotaurus": {"andar": 1.63, "correr": 5.06, "pisada": "pisada", "db": -4.0, "tremor": 0.35, "alcance": 60.0},
	"dilophosaurus": {"andar": 1.24, "correr": 4.3, "pisada": "folhas", "db": -10.0, "tremor": 0.0, "alcance": 45.0},
	"cryolophosaurus": {"andar": 1.4, "correr": 4.86, "pisada": "folhas", "db": -6.0, "tremor": 0.15, "alcance": 55.0},
	"nanuqsaurus": {"andar": 1.49, "correr": 5.21, "pisada": "pisada", "db": -8.0, "tremor": 0.3, "alcance": 60.0},
	"leaellynasaura": {"andar": 0.32, "correr": 1.39, "pisada": "folhas", "db": -20.0, "tremor": 0.0, "alcance": 16.0},
	"sanajeh": {"andar": 0.55, "correr": 1.44, "nadar": 0.75, "pisada": "folhas", "db": -40.0, "tremor": 0.0, "alcance": 6.0},
	"compsognathus": {"andar": 0.45, "correr": 1.65, "pisada": "folhas", "db": -26.0, "tremor": 0.0, "alcance": 12.0},
	"iara": {"modelo": "Iara", "andar": 1.4, "correr": 3.9, "nadar": 1.05, "pisada": "folhas", "db": -18.0, "tremor": 0.0, "alcance": 14.0},
	"tome": {"modelo": "Tome", "andar": 1.4, "correr": 3.9, "nadar": 1.05, "pisada": "folhas", "db": -18.0, "tremor": 0.0, "alcance": 14.0},
	"nilda": {"modelo": "Nilda", "andar": 1.4, "correr": 3.9, "nadar": 1.05, "pisada": "folhas", "db": -18.0, "tremor": 0.0, "alcance": 14.0},
	"bento": {"modelo": "Bento", "andar": 1.4, "correr": 3.9, "nadar": 1.05, "pisada": "folhas", "db": -18.0, "tremor": 0.0, "alcance": 14.0},
	"caio": {"modelo": "Caio", "andar": 0.98, "correr": 2.8, "nadar": 0.75, "pisada": "folhas", "db": -20.0, "tremor": 0.0, "alcance": 12.0},
	"imitadora": {"modelo": "Criatura", "andar": 1.6, "correr": 4.2, "pisada": "garra1", "db": -7.0, "tremor": 0.0, "alcance": 26.0},
}

var especie := ""
var destino := Vector3.INF
var vel := 0.0
var altura := Callable()        # (x, z) -> altura do chao
var cam: CameraJogador
var anim: AnimationPlayer
var forca := 1.0               # multiplica o tremor das pisadas
var ocupado := false            # tocando uma animacao unica (rugir, alerta)
var voz: AudioStreamPlayer3D
var _pes: AudioStreamPlayer3D
var _d: Dictionary
var giro := 0.0                 # radianos por segundo
var corpo := 0.0
var desviar := Callable()       # (posicao, raio) -> posicao fora dos troncos
var rodear := Callable()        # (de, ate) -> proximo ponto, para dar a volta em construcoes
var _fase := 0.0
var _marco := Vector3.INF       # onde estava ha meio segundo: serve para notar que nao avancou
var _t_marco := 0.0
var _preso := 0                 # quantas vezes seguidas ficou preso entre troncos
var _contorna := 0.0            # segundos que ainda anda de lado para sair
var _acao := 0
var _penas := 0.0
var _tw: Tween
var _solido: AnimatableBody3D
var vida: Vida                 # so os dinossauros
var passo := ""                # animacao que substitui parado, andar e correr (nadar)

func iniciar(qual: String, chao: Callable, camera: CameraJogador, escala := 1.0) -> void:
	especie = qual
	altura = chao
	add_to_group("animais")
	cam = camera
	_d = ESPECIES[qual]
	giro = 0.9 if _d.tremor > 0 else 4.0
	var m := Kit.modelo(_d.get("modelo", qual))
	m.rotation.y = PI
	add_child(m)
	scale = Vector3.ONE * escala
	anim = m.find_children("*", "AnimationPlayer", true, false)[0]
	for a in ["Parado", "Andar", "Correr", "Farejar", "Nadar", "Investir", "AgachadoParado", "AgachadoAndar", "Sentada"]:
		if anim.has_animation(a):
			anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	if not _d.has("modelo"):
		vida = Vida.new()
		vida.ligar(self, m.find_children("*", "Skeleton3D", true, false)[0])
	voz = Kit.fonte3d(self, maxf(_d.alcance * 1.6, 110.0 if qual == "deinonychus" else 0.0), 4.0)
	voz.position.y = 2.0
	_pes = Kit.fonte3d(self, _d.alcance, _d.db)
	if qual == "brachiosaurus":
		_pernas_fisicas(escala)
	elif TRONCO.has(qual):
		_tronco_fisico(escala)
	anim.play("Parado")
	anim.seek(randf() * 2.0)

## Quatro colunas que acompanham o animal, para o jogador nao atravessar as pernas.
func _pernas_fisicas(e: float) -> void:
	var c := AnimatableBody3D.new()
	c.sync_to_physics = false
	c.scale = Vector3.ONE / e
	for q in [Vector2(0.8, -1.0), Vector2(-0.8, -1.0), Vector2(0.74, 2.0), Vector2(-0.74, 2.0)]:
		var f := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = 0.42 * e
		s.height = 3.6 * e
		f.shape = s
		f.position = Vector3(q.x, 1.8, q.y) * e
		c.add_child(f)
	add_child(c)

## Caixas do corpo: [tamanho, centro].
const TRONCO := {
	"triceratops": [[Vector3(1.7, 2.4, 4.2), Vector3(0, 1.4, 0.3)], [Vector3(1.0, 1.5, 1.5), Vector3(0, 1.4, -2.6)]],
	"parasaurolophus": [[Vector3(1.1, 2.1, 3.4), Vector3(0, 1.3, 0.2)]],
	"stegosaurus": [[Vector3(1.6, 2.6, 4.0), Vector3(0, 1.4, 0.3)]],
	"ankylosaurus": [[Vector3(1.8, 1.4, 3.6), Vector3(0, 0.75, 0.0)]],
	"pachycephalosaurus": [[Vector3(0.7, 1.3, 1.7), Vector3(0, 0.95, 0.0)]],
}

## O corpo dos herbivoros baixos barra o caminho inteiro.
func _tronco_fisico(e: float) -> void:
	_solido = AnimatableBody3D.new()
	_solido.sync_to_physics = false
	_solido.scale = Vector3.ONE / e
	for q: Array in TRONCO[especie]:
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = q[0] * e
		f.shape = s
		f.position = q[1] * e
		_solido.add_child(f)
	add_child(_solido)

func solido(sim: bool) -> void:
	if _solido:
		_solido.collision_layer = 1 if sim else 0

func colocar(p: Vector3, olhar := Vector3.INF) -> void:
	global_position = Vector3(p.x, altura.call(p.x, p.z), p.z)
	destino = Vector3.INF
	if olhar != Vector3.INF:
		rotation.y = atan2(-(olhar.x - p.x), -(olhar.z - p.z))
	reset_physics_interpolation()

func ir(p: Vector3, velocidade: float) -> void:
	destino = p
	vel = velocidade

## Levanta as penas (0 a 1), em um instante.
func ericar(k: float) -> void:
	if is_equal_approx(k, _penas):
		return
	var de := _penas
	_penas = k
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_method(_por_penas, de, k, 0.35 if k > de else 1.2)

func _por_penas(k: float) -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.set_instance_shader_parameter("ericar", k)

func parar() -> void:
	destino = Vector3.INF

## Animacao unica com som; depois volta ao que estava fazendo.
func agir(nome: String, som := "", db := 6.0) -> void:
	ocupado = true
	_acao += 1
	var esta := _acao
	anim.speed_scale = 1.0
	anim.play(nome, 0.35)
	if som != "":
		falar(som, db)
	await get_tree().create_timer(anim.get_animation(nome).length, false, true).timeout
	if esta == _acao and is_inside_tree():
		ocupado = false

func corpo_leve() -> bool:
	return _d.tremor <= 0

## Altura do meio do corpo.
func centro() -> float:
	return {"trex": 3.2, "deinonychus": 0.95, "brachiosaurus": 4.2, "quetzalcoatlus": 2.4, "spinosaurus": 3.0, "triceratops": 1.7, "parasaurolophus": 1.6, "stegosaurus": 1.6, "ankylosaurus": 0.9, "pachycephalosaurus": 1.1, "carnotaurus": 2.1, "dilophosaurus": 1.7, "cryolophosaurus": 1.9, "nanuqsaurus": 2.0, "leaellynasaura": 0.65, "sanajeh": 0.2, "compsognathus": 0.3, "iara": 0.9, "tome": 0.9, "nilda": 0.9, "bento": 0.9, "caio": 0.7, "imitadora": 1.2}[especie] * scale.x

func acertou(p: Vector3) -> bool:
	var c := centro()
	return absf(p.y - global_position.y - c) < c * 0.75 + 0.2 and distancia(p) < c * 0.55 + 0.35

func falar(som: String, db := 4.0) -> void:
	Ruido.chamado.emit(especie, som, global_position)
	voz.stream = Kit.som(som)
	voz.volume_db = db
	voz.play()

func frente() -> Vector3:
	return Vector3(-sin(rotation.y), 0, -cos(rotation.y))

func distancia(p: Vector3) -> float:
	return Vector2(global_position.x - p.x, global_position.z - p.z).length()

func _physics_process(dt: float) -> void:
	if ocupado:
		return
	if destino == Vector3.INF:
		var fica := "Parado" if passo == "" else passo
		anim.speed_scale = 1.0 if passo == "" else 0.55
		if anim.current_animation != fica:
			anim.play(fica, 0.5)
		return
	var d := Vector3(destino.x - global_position.x, 0, destino.z - global_position.z)
	if d.length() < _chegada(dt):
		destino = Vector3.INF
		chegou.emit()
		return
	if rodear.is_valid():
		d = (rodear.call(global_position, destino) - global_position) * Vector3(1, 0, 1)
	rotation.y = rotate_toward(rotation.y, atan2(-d.x, -d.z), dt * giro)
	var rumo := Vector3(-sin(rotation.y), 0, -cos(rotation.y))
	if desviar.is_valid() and _sair_do_aperto(dt):
		var lado := (1.0 if _preso % 2 else -1.0) * minf(1.1 + 0.25 * _preso, 2.8)
		rumo = d.normalized().rotated(Vector3.UP, lado)
	var p := global_position + rumo * vel * dt
	if desviar.is_valid():
		p = desviar.call(p, corpo)
	p.y = lerpf(global_position.y, altura.call(p.x, p.z), 1.0 - exp(-8.0 * dt))
	global_position = p
	var corre: bool = anim.has_animation("Correr") and vel > (_d.andar + _d.correr) / 2.0
	var n := passo if passo != "" else ("Correr" if corre else "Andar")
	if anim.current_animation != n:
		anim.play(n, 0.4)
	if passo != "":
		anim.speed_scale = vel / _d.nadar
		return
	anim.speed_scale = vel / ((_d.correr if corre else _d.andar) * scale.x)
	var f := fposmod(anim.current_animation_position / anim.current_animation_length * 2.0 - 0.5, 1.0)
	if f < _fase - 0.5:
		_pisar()
	_fase = f

## Entre dois troncos juntos os empurroes se anulam. Quem nao avanca anda um pouco de lado, cada vez mais aberto.
func _sair_do_aperto(dt: float) -> bool:
	_contorna -= dt
	_t_marco += dt
	if _t_marco > 0.5:
		var andou := INF if _marco == Vector3.INF else distancia(_marco)
		if _contorna <= 0 and vel > 0.3:
			if andou < vel * _t_marco * 0.3:
				_preso += 1
				_contorna = 1.3
			else:
				_preso = maxi(0, _preso - 1) if andou > vel * _t_marco * 0.8 and _contorna < -3.0 else _preso
		_marco = global_position
		_t_marco = 0.0
	return _contorna > 0

func _chegada(dt: float) -> float:
	return maxf(0.4, vel * dt * 1.5)

func _pisar() -> void:
	_pes.stream = Kit.som(_d.pisada)
	_pes.pitch_scale = randf_range(0.88, 1.08)
	_pes.play()
	if _d.tremor > 0 and cam:
		var k := clampf(1.0 - distancia(cam.global_position) / (_d.alcance * 0.75), 0, 1)
		cam.tremor = maxf(cam.tremor, _d.tremor * k * forca)
