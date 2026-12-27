class_name Sacos
extends Node3D
## Secundaria Cabeca Dura. Um aviao soltou mantimentos sobre a mata e cinco sacos ficaram presos nas copas, em volta
## da clareira dos Pachycephalosaurus. Uma pedrada num macho o faz investir; contra o tronco, o saco cai.
## Cada arvore larga o seu uma vez so: sao cinco no jogo inteiro (Missoes.sacos guarda quais, na ordem).

const MISSAO := "sacos"
const ONDE: Array[Vector2] = [Vector2(-3, 58), Vector2(-17, 73.6), Vector2(-26.5, 68), Vector2(-28, 56.5), Vector2(-19.5, 48.8)]
const RASGADO := Vector2(-10.5, 75)              # o sexto, que caiu perto da estrada
const DENTRO := ["pedra", "curativo", "sinalizador", "pedra"]      # o que cai de cada um
const ID := 2000                                 # numero dos itens na partida guardada: ID + arvore * 10 + item
const ALTO := 3.1                                # altura do saco pendurado
const BATE := 1.75                               # do meio do bicho ao meio do tronco, quando a testa encosta

static var perto := Vector2.INF                  # a arvore cheia mais proxima, para o mapa

var campo: Node3D
var l: Lugares
var ler: Ponto
var brita: Ponto
var etiqueta: Ponto
var _grupos: Array[Node3D] = []
var _presos: Array[Node3D] = []                  # o saco pendurado de cada arvore
var _luzes: Array[OmniLight3D] = []
var _t := 0.0

static func limpo(q: Vector2) -> bool:
	return q.distance_to(RASGADO) < 2.6 or ONDE.any(func(o: Vector2) -> bool: return q.distance_to(o) < 3.0)

func passo() -> int:
	return Missoes.passo[MISSAO]

func em_cena() -> bool:
	var p: Vector3 = campo.davi.global_position
	return passo() >= 0 and passo() < 4 and Vector2(p.x, p.z).distance_to(Cabecas.CASA) < 24

func montar(c: Node3D) -> void:
	campo = c
	l = c.lugares
	c.add_child(self)
	var corpo := StaticBody3D.new()
	add_child(corpo)
	for k in ONDE.size():
		_arvore(k, corpo)
	_o_rasgado()
	campo.cabecas.bateu.connect(_bateu)
	campo.cabecas.troncos = ONDE
	repor()

func _arvore(k: int, corpo: StaticBody3D) -> void:
	var q := ONDE[k]
	var g := l._grupo(q, atan2(Cabecas.CASA.x - q.x, Cabecas.CASA.y - q.y))      # +z olha para a clareira
	var m := Kit.modelo("arvore1" if k % 2 == 0 else "arvore2")
	m.position.y = -0.1
	m.rotation.y = k * 1.9
	g.add_child(m)
	campo._obstaculo(q.x, q.y, 0.3)
	campo._tronco_fisico(corpo, q.x, q.y, 1.0)
	_grupos.append(g)
	_velame(g, Vector3(0.25, 5.4, 1.5), Vector3(0.55, 0.4 * k, 0.12), 2.1)
	var s := Node3D.new()
	s.position = Vector3(0.2, ALTO, 1.75)
	g.add_child(s)
	_saco(s, Vector3.ZERO)
	var corda := l._cor(Color(0.62, 0.58, 0.48), 0, 0.9)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.7, 0.8]:
			var ponta := Vector3(x, 2.0, z - 0.2)
			var de := Vector3(x * 0.18, 0.42, 0)
			var f := l._roda(s, (de + ponta) / 2.0, 0.010, de.distance_to(ponta), corda)
			f.basis = Basis(Quaternion(Vector3.UP, (ponta - de).normalized()))
	var luz := l._luz(s, Vector3(0, -0.1, 0.55), Color(1.0, 0.55, 0.18), 1.6, 7.0)      # a luz de queda, que ainda pisca
	l._bola(s, Vector3(0, 0.02, 0.36), 0.035, l._cor(Color(1.0, 0.55, 0.18), 6.0))
	_luzes.append(luz)
	_presos.append(s)

## Um saco de lona com duas cintas e o carimbo.
func _saco(pai: Node3D, p: Vector3, deitado := false) -> Node3D:
	var g := Node3D.new()
	g.position = p
	pai.add_child(g)
	var lona := l._cor(Color(0.30, 0.31, 0.19), 0, 0.95)
	var cinta := l._cor(Color(0.13, 0.11, 0.08), 0, 0.8)
	var c := CapsuleMesh.new()
	c.radius = 0.32
	c.height = 0.98
	l._malha(g, c, Vector3.ZERO, lona)
	for y: float in [-0.17, 0.17]:
		l._roda(g, Vector3(0, y, 0), 0.335, 0.055, cinta)
	l._roda(g, Vector3(0, 0.50, 0), 0.07, 0.14, cinta, 0.12)
	l._placa(g, "ZÉLIA", Vector3(0, 0.0, 0.352), 0.0015, Color(0.86, 0.82, 0.68))
	if deitado:
		g.rotation = Vector3(0.25, 0.7, PI / 2 - 0.1)
	return g

## O paraquedas, murcho sobre os galhos: gomos laranja e brancos.
func _velame(pai: Node3D, p: Vector3, giro: Vector3, raio: float, baixo := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	var v := func(a: int, b: int) -> Vector3:
		var ang := TAU * a / n
		var k := b / 5.0
		var r := raio * sin(k * 1.45) * (1.0 + 0.10 * sin(ang * 3.0 + p.x * 9.0) * k + (0.10 * k if a % 3 == 0 else -0.05 * k))
		var y := (0.10 if baixo else 0.62) * raio * cos(k * 1.5) - 0.45 * k * k * (0.0 if baixo else 1.0 + sin(ang * 2.0 + p.z * 5.0)) + 0.07 * sin(ang * 5.0 + k * 6.0)
		return Vector3(cos(ang) * r, y, sin(ang) * r)
	for a in n:
		for b in 5:
			var q := [v.call(a, b), v.call(a + 1, b), v.call(a + 1, b + 1), v.call(a, b + 1)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				var aa: int = a + int(i in [1, 2])
				var bb: int = b + int(i in [2, 3])
				var sujo := 1.0 - 0.12 * bb * (0.65 + 0.35 * sin((aa % n) * TAU / n * 5.0 + bb * 1.3 + p.x * 11.0))      # anos de chuva: mais escuro na barra
				st.set_color((Color(0.50, 0.17, 0.05) if (a / 3) % 2 == 0 else Color(0.44, 0.41, 0.33)) * sujo)
				st.add_vertex(q[i])
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.85
	m.backlight_enabled = true
	m.backlight = Color(0.25, 0.12, 0.05)
	l._malha(pai, st.commit(), p, m, giro)

func _o_rasgado() -> void:
	var g := l._grupo(RASGADO, 0.5)
	_velame(g, Vector3(-0.9, 0.12, -0.8), Vector3(0.05, 0.7, 0.04), 1.9, true)
	_saco(g, Vector3(0.45, 0.28, 0.2), true)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for k in 18:                                  # veio com pedra de lastro
		l._bola(g, Vector3(0.9 + r.randf_range(-0.5, 0.5), 0.06, 1.35 + r.randf_range(-0.5, 0.5)), r.randf_range(0.06, 0.12), Kit.material("pedra"), 0.75)
	l._luz(g, Vector3(0.3, 1.1, 0.6), Color(1.0, 0.72, 0.40), 1.1, 5.0)
	ler = l._ponto(g, Vector3(0.3, 0.6, 0.4), "Ler a etiqueta do saco", 0.0, 2.6)
	ler.usado.connect(_leu)
	brita = l._ponto(g, Vector3(0.9, 0.4, 1.35), "Encher a mochila de pedras", 0.0, 2.6)
	brita.usado.connect(func() -> void:
		campo.davi._tocar(Kit.som("pedra_bate"), -10, 1.2)
		Mochila.por("pedra", Mochila.maximo("pedra"))
		Mochila.escolher("pedra"))
	etiqueta = l._ponto(self, Vector3.ZERO, "Ler a etiqueta do saco", 0.0, 2.8)
	etiqueta.usado.connect(_fim)
	for n: Ponto in [ler, brita, etiqueta]:
		n.set_meta("fora_da_conta", true)         # as pedras soltas da mata continuam onde estavam

func repor() -> void:
	for k in ONDE.size():
		var caiu := k in Missoes.sacos
		if caiu and _presos[k].visible:
			_presos[k].visible = false
			_no_chao(k, false)
	acertar()

func acertar() -> void:
	var p := passo()
	ler.ativo = p <= 0
	brita.ativo = p > 0
	etiqueta.ativo = p == 3 and not Missoes.sacos.is_empty()
	if etiqueta.ativo:
		etiqueta.position = _p(Missoes.sacos.back(), Vector2(2.0, 1.7), 0.4)

## Um lugar em volta da arvore: y e para o lado da clareira.
func _p(k: int, q: Vector2, y := 0.0) -> Vector3:
	var o := _grupos[k].to_global(Vector3(q.x, 0, q.y))
	return Vector3(o.x, campo.altura(o.x, o.z) + y, o.z)

## O que estava no saco, espalhado ao pe da arvore. Fica ali ate ele pegar, mesmo que morra ou saia do jogo.
func _no_chao(k: int, cai: bool) -> void:
	var s := _saco(self, _p(k, Vector2(2.0, 1.7), 0.28), true)
	l._luz(self, _p(k, Vector2(0.1, 2.5), 0.9), Color(1.0, 0.62, 0.28), 0.9, 4.0)
	if cai:
		_cai(s, _presos[k].global_position, 0.0)
	for j in DENTRO.size():
		var a := 0.5 + j * 0.75
		var onde := _p(k, Vector2(-1.3 + j * 0.62, 2.6 + 0.5 * sin(a * 3.0)), {"pedra": 0.03, "curativo": 0.06, "sinalizador": 0.05}[DENTRO[j]])
		var n := Pegavel.criar(campo, DENTRO[j], onde, Vector3(PI / 2, 0.8, 0) if DENTRO[j] == "sinalizador" else Vector3(0, a, 0))
		n.set_meta("id", ID + k * 10 + j)
		n.set_meta("fora_da_conta", true)
		if cai:
			_cai(n, _presos[k].global_position, 0.12 + 0.07 * j)

func _cai(n: Node3D, de: Vector3, espera: float) -> void:
	var ate := n.global_position
	n.global_position = de
	n.reset_physics_interpolation()
	var t := create_tween()
	t.tween_interval(espera)
	t.tween_method(func(k: float) -> void:
		if is_instance_valid(n):
			n.global_position = Vector3(lerpf(de.x, ate.x, k), lerpf(de.y, ate.y, k * k), lerpf(de.z, ate.z, k)), 0.0, 1.0, 0.75)
	t.tween_method(func(k: float) -> void:        # um pulo curto
		if is_instance_valid(n):
			n.global_position = ate + Vector3.UP * 0.22 * sin(k * PI), 0.0, 1.0, 0.28)

func ids() -> Array:
	var r := []
	for k: int in Missoes.sacos:
		for j in DENTRO.size():
			r.append(ID + k * 10 + j)
	return r

func levando() -> Array:
	return [tr("Sacos") + "  " + str(Missoes.sacos.size()) + "/5"] if passo() in [1, 2] else []


# ---------- a tarefa ----------

func _leu() -> void:
	Missoes.achar(MISSAO)
	if not Missoes.avancar(MISSAO, 0):
		return
	campo.davi._tocar(Kit.som("pagina"), -6, 1.0)
	if not campo.ler("Etiqueta do saco", ["“Seis sacos por viagem. Se algum ficar na copa, sacudam a árvore. — Zélia, do avião.”"]):
		campo.legenda.emit("“Seis sacos por viagem. Se algum ficar na copa, sacudam a árvore. — Zélia, do avião.”", 6.0)
	Mochila.por("pedra", 4)
	acertar()
	campo.abrigar(RASGADO + Vector2(0.6, 2.2))
	if not Missoes.sacos.is_empty():              # ja tinha derrubado algum por acaso
		Missoes.avancar(MISSAO, 1)
		_contou()

func _bateu(k: int) -> void:
	_galhos(k)
	if k in Missoes.sacos:
		return
	Missoes.sacos.append(k)
	_no_chao(k, true)
	_presos[k].visible = false
	campo.davi._tocar(Kit.som("estalo_mata"), 0, 0.9)
	Missoes.salvar()
	if passo() == 1 and Missoes.avancar(MISSAO, 1):
		campo.legenda.emit("O saco caiu. Pedras, um curativo e um sinalizador.", 4.5)
	_contou()

func _contou() -> void:
	if Missoes.sacos.size() >= ONDE.size():
		Missoes.avancar(MISSAO, 2)
	acertar()

func _fim() -> void:
	if passo() != 3:
		return
	campo.davi._tocar(Kit.som("pagina"), -6, 1.0)
	campo.legenda.emit("“Dei três voltas. Ninguém acendeu fogo. Volto na quinta. E na outra. E na outra.”", 6.5)
	Missoes.avancar(MISSAO, 3)
	Caderno.observar("pachycephalosaurus", 0.4)
	acertar()
	campo.guardar()

## Folhas que caem com a pancada, e a copa inteira que balanca.
func _galhos(k: int) -> void:
	var g := _grupos[k]
	var t := create_tween()
	for i in 5:
		t.tween_property(g, "rotation:x", 0.022 * (1 if i % 2 else -1) * (1.0 - i / 5.0), 0.08)
	t.tween_property(g, "rotation:x", 0.0, 0.1)
	var f := CPUParticles3D.new()
	var m := PlaneMesh.new()
	m.size = Vector2(0.10, 0.05)
	var c := l._cor(Color(0.16, 0.20, 0.07), 0, 0.9)
	c.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material = c
	f.mesh = m
	f.amount = 70
	f.lifetime = 3.2
	f.one_shot = true
	f.explosiveness = 0.75
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 1.9
	f.gravity = Vector3(0, -1.6, 0)
	f.initial_velocity_max = 0.7
	f.spread = 180
	f.angular_velocity_max = 260
	f.angle_max = 360
	f.particle_flag_rotate_y = true
	f.position.y = 4.6
	g.add_child(f)
	f.finished.connect(f.queue_free)
	f.emitting = true

func vigiar(dt: float, p: Vector3) -> void:
	_t += dt
	var q := Vector2(p.x, p.z)
	perto = Vector2.INF
	for k in ONDE.size():
		_luzes[k].light_energy = 1.6 if fmod(_t + k * 0.37, 1.7) < 0.22 else 0.12
		if k not in Missoes.sacos and (perto == Vector2.INF or q.distance_to(ONDE[k]) < q.distance_to(perto)):
			perto = ONDE[k]
	if passo() < 0 and q.distance_to(RASGADO) < 13 and campo.licoes.em == "" and not campo.em_perigo():
		Missoes.achar(MISSAO)
		campo.legenda.emit("Um paraquedas no chão, perto da estrada. Há outros, presos nas copas.", 5.0)
		acertar()
