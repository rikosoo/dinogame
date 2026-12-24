class_name Travessia
extends Vale
## Secundaria "A Travessia". Do mirante velho, ao amanhecer: a manada atravessa a nevoa do vale.
## Sem objetivo, sem perigo, sem relogio. So acaba quando o jogador quer ir embora.

const MISSAO := "travessia"
const VOLTA := Vector3(-2, 30, -8)       # o caminho da manada: uma elipse que cruza o rio duas vezes
const RAIO_X := 40.0
const RAIO_Z := 36.0
const FILA := 0.36                        # radianos entre um adulto e o seguinte
const DURA_SOL := 70.0

var fila: Array[Vulto] = []               # adultos
var crias: Array[Vulto] = []              # cada uma ao lado de um adulto
var saida: Ponto
var _na_pedra := false
var _tempo := 0.0                         # quanto ja ficou olhando
var _canta := 12.0

func _comecar() -> void:
	_amanhecer(0.0)
	_parede(Vector3(0, 20, FIM_Z), Vector3(340, 100, 1))
	saida = Ponto.criar(self, Vector3(2, altura(2, 133.5) + 1.0, 133.5), "Voltar para a floresta", 0.8)
	saida.alcance = 2.6
	saida.usado.connect(_ir_embora)
	Kit.fonte(self, "capim_loop", -26).play()

## O mesmo sol do vale, com o ar mais limpo: o verde aparece e a nevoa fica rente ao rio.
func _amanhecer(t: float) -> void:
	super(t)
	var e := smoothstep(0.0, 1.0, t)
	_amb.fog_light_color = _amb.fog_light_color.lerp(Color(0.60, 0.66, 0.66), e)
	_amb.fog_density = lerpf(0.009, 0.0008, e)
	_amb.volumetric_fog_density = lerpf(0.022, 0.0004, e)
	_nevoa.set_shader_parameter("densidade", lerpf(0.10, 0.022, e))

func _lugar(a: float) -> Vector3:
	return Vector3(VOLTA.x + cos(a) * RAIO_X, 0, VOLTA.z + sin(a) * RAIO_Z)

func _animais() -> void:
	for i in 9:
		var a := 1.25 + i * FILA
		var b := _novo("brachiosaurus", _lugar(a), [1.05, 0.92, 1.0, 1.1, 0.88, 0.97, 1.04, 0.9, 0.82][i])
		b.set_meta("a", a)
		b.colocar(_lugar(a), _lugar(a + 0.1))
		fila.append(b)
		if i in [1, 2, 4, 6, 7]:
			var c := _novo("brachiosaurus", _lugar(a), [0.34, 0.42, 0.30, 0.38, 0.36][crias.size()])
			c.set_meta("dono", b)
			c.set_meta("lado", 5.4 if crias.size() % 2 else -5.4)
			c.colocar(_ao_lado(c), _lugar(a + 0.1))
			crias.append(c)
	for q in [[40.0, -9.0, 0.95], [22.0, 11.0, 1.0]]:         # dois que ficaram bebendo
		var b := _novo("brachiosaurus", Vector3(rio(q[0]) + q[1], 0, q[0]), q[2])
		b.set_meta("lado", q[1])
		b.set_meta("espera", _rng.randf_range(0, 5))
		b.rotation.y = _rng.randf() * TAU
		manada.append(b)
	for b: Vulto in fila + crias + manada:
		b.forca = 0.25
	_bandos_no_ceu()

func _ao_lado(c: Vulto) -> Vector3:
	var b: Vulto = c.get_meta("dono")
	var f := -b.global_basis.z.normalized()
	return b.global_position + f.cross(Vector3.UP) * float(c.get_meta("lado")) - f * 1.5

func _process(dt: float) -> void:
	for i in _bandos.size():
		_bandos[i].rotation.y += dt * (0.08 - i * 0.015)
	if eventos.has("mirante") and sol_nasceu < 1.0:
		_amanhecer(minf(1.0, sol_nasceu + dt / DURA_SOL))
		_aves.volume_db = lerpf(-40, -14, sol_nasceu)

func _physics_process(dt: float) -> void:
	var p := davi.global_position
	_andar_da_manada(p)
	_pastar(dt)
	var ali := Vector2(p.x - MIRANTE.x, p.z - MIRANTE.z).length() < 9.5
	if ali and not eventos.has("mirante"):
		_chegar()
	if not eventos.has("mirante"):
		return
	# na pedra, parado: as faixas do cinema fecham e a tela fica limpa. Andou, ela volta.
	var quer := ali and davi.mov.velocidade() < 0.4
	if quer != _na_pedra:
		_na_pedra = quer
		cinema.emit(quer)
	if ali:
		_tempo += dt
		if _tempo > 40 and not eventos.has("fala"):
			eventos["fala"] = true
			legenda.emit("DAVI — Ninguém aqui está fugindo de nada.", 5.0)
		if _tempo > 62 and not eventos.has("lia"):
			eventos["lia"] = true
			legenda.emit("DAVI — Você viu isto, Lia. Tomara que tenha visto.", 6.0)
	_canta -= dt
	if _canta < 0:
		_canta = _rng.randf_range(14, 30)
		if _rng.randf() < 0.3:
			crias.pick_random().falar("canto_filhote", 6)
		else:
			fila.pick_random().falar("canto_gigante", 11)

## Guarda a lanterna e as ferramentas: aqui nao precisa de nada disso.
func _chegar() -> void:
	eventos["mirante"] = true
	davi._facho.visible = false
	davi._tocar(Kit.som("clique"), -12, 0.9)
	Missoes.achar(MISSAO)
	Missoes.avancar(MISSAO, 0)
	_musica.stream = Kit.som("musica_travessia")
	_musica.play()
	create_tween().tween_property(_musica, "volume_db", -9.0, 9.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## Em fila, sem pressa. Quem tem alguem na frente dos pes espera.
func _andar_da_manada(p: Vector3) -> void:
	for b in fila:
		if b.distancia(p) < 9:
			b.parar()
			continue
		var a: float = b.get_meta("a")
		if b.destino == Vector3.INF or b.distancia(_lugar(a)) < 7:
			while b.distancia(_lugar(a)) < 11:
				a += 0.04
			b.set_meta("a", a)
			b.ir(_lugar(a), 1.3)
	for c in crias:
		var q := _ao_lado(c)
		var d := c.distancia(q)
		if c.distancia(p) < 5 or d < 1.2:
			c.parar()
		elif c.destino == Vector3.INF and d > 2.6 or c.destino != Vector3.INF:
			c.ir(q, clampf(0.9 + d * 0.16, 1.0, 2.2))

func _ir_embora() -> void:
	if eventos.has("fim"):
		return
	eventos["fim"] = true
	Missoes.avancar(MISSAO, 1)
	cinema.emit(false)
	create_tween().tween_property(_musica, "volume_db", -40.0, 2.5)
	terminou.emit()

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	return Vector2.INF if eventos.has("mirante") else Vector2(MIRANTE.x, MIRANTE.z)
