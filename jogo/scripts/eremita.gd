class_name Eremita
extends Node3D
## Secundaria O Homem da Floresta: Elias, que foi guarda da Genesis, vive ha anos ao lado de uma T. rex velha.
## Ele ensina a lama, que tira o cheiro. Depois e preciso arrancar um rastreador do pescoco dela, dormindo.

const MISSAO := "homem"
const CAMA := Vector2(134, 80)
const VEM := [Vector2(100, 80), Vector2(111, 79.5), Vector2(124, 79.5)]        # por onde ela chega
const PEGADAS := [Vector2(101, 52.5), Vector2(106, 57.5), Vector2(110, 63), Vector2(112.6, 70.5)]
const POCAS: Array[Vector2] = [Vector2(113.6, 74.6), Vector2(-78.2, 70.6), Vector2(-150, 44), Vector2(-190.9, 14.5), Vector2(-155.2, -45), Vector2(-18.5, 55.3), Vector2(9.3, -12.5),
	Vector2(-3.1, -37.1), Vector2(98.7, 56.1), Vector2(146.8, 13.3), Vector2(194.3, -14.3), Vector2(136.5, -63.3), Vector2(59.6, 77.7)]
const FOLEGO := 2.8                          # segundos em que ela prende a respiracao para escutar
const REGRA := "Ela dorme de ouvido aberto.\nQuando parar de respirar, pare também."

enum {FORA, CHEGA, DORME, ACORDADA}

var l: Lugares
var campo: Node3D
var elias: Vulto
var velha: Vulto
var conversa: Ponto
var dardo: Ponto
var quebrar: Ponto
var guardar: Ponto
var pocas: Array[Ponto] = []
var estado := DORME
var sono := 0.0                              # 0 dorme fundo, 1 acorda
var escuta := 0.0                            # segundos que ainda prende a respiracao
var vezes := 0                               # quantas vezes acordou
var em_cena := false
var _ciclo := 6.0
var _de_olho := true
var _pose: Deitar
var _tw: Tween
var _deixa := 0.0                            # tirado o dardo, ela deixa voce ir embora
var _palpebra := StandardMaterial3D.new()
var _t := 0.0
var _t_sopro := 0.0
var _bate := 0.0
var _cena := 0
var _fala: AudioStreamPlayer3D
var _sopro: AudioStreamPlayer3D
var _corpo: AnimatableBody3D
var _no_dardo: Node3D
var _na_mesa: Node3D
var _depois: Node3D                          # o que fica quando a Genesis passa por aqui

static func limpo(p: Vector2) -> bool:
	if p.distance_to(Mundo.ELIAS) < 6.5 or p.distance_to(CAMA) < 7.5 or POCAS.any(func(q: Vector2) -> bool: return p.distance_to(q) < 1.9):
		return true
	for k in PEGADAS.size() - 1:                     # o rastro fica a vista
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, PEGADAS[k], PEGADAS[k + 1])) < 2.0:
			return true
	for k in VEM.size():
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, VEM[k], VEM[k + 1] if k < VEM.size() - 1 else CAMA)) < 2.6:
			return true
	return false

func _chao(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, campo.altura(q.x, q.y) + y, q.y)

func montar() -> void:
	campo = l.campo
	_acampamento()
	_pegadas()
	for q in POCAS:
		_poca(q)
	elias = campo._novo("bento", _chao(Mundo.ELIAS + Vector2(1.0, -0.6)), 1.03)
	elias.remove_from_group("animais")
	var barro: ShaderMaterial = campo.davi._barro.duplicate()       # lama seca da cabeca aos pes
	barro.set_shader_parameter("quanto", 1.12)
	barro.set_shader_parameter("seco", 0.9)
	for mi: MeshInstance3D in elias.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = barro
	conversa = l._ponto(elias, Vector3(0, 1.1, 0), "Falar com o homem", 0.0, 2.6)
	conversa.usado.connect(_falar)
	velha = campo._novo("trex", _chao(CAMA), 1.04)
	velha.remove_from_group("animais")
	_palpebra.albedo_color = Color(0.045, 0.05, 0.045)
	_palpebra.roughness = 0.9
	_pose = Deitar.new(velha)
	_corpo = AnimatableBody3D.new()
	_corpo.sync_to_physics = false
	for q: Array in [[Vector3(2.3, 3.0, 5.2), Vector3(0, 3.2, 0.2)], [Vector3(1.3, 2.4, 2.4), Vector3(0, 3.4, -3.0)]]:
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = q[0]
		f.shape = s
		f.position = q[1]
		_corpo.add_child(f)
	velha.add_child(_corpo)
	_no_dardo = Node3D.new()
	add_child(_no_dardo)
	velha.global_position = _chao(CAMA)
	velha.rotation = Vector3.ZERO
	_pose.por(1.0)
	_no_dardo.global_position = _pose.onde("pescoco2") + Vector3(-0.60, 0.32, 0.22)        # espetado no pescoco
	l._bloco(_no_dardo, Vector3.ZERO, Vector3(0.34, 0.07, 0.07), l._cor(Color(0.55, 0.56, 0.58), 0, 0.3), false, Vector3(0, 0.2, 0.3))
	l._bola(_no_dardo, Vector3(-0.18, -0.05, 0), 0.045, l._cor(Color(0.2, 0.75, 1.0), 5.0))
	l._luz(_no_dardo, Vector3(-0.4, 0, 0), Color(0.3, 0.75, 1.0), 0.7, 2.4)
	dardo = l._ponto(_no_dardo, Vector3(-0.4, 0, 0), "Segure para puxar o dardo", 4.5, 2.2)
	dardo.usado.connect(_arrancou)
	_fala = Kit.fonte3d(self, 40, 5)
	_sopro = Kit.fonte3d(self, 38, 3)
	Ruido.ouvido.connect(_ouvir)
	Ruido.distracao.connect(func(p: Vector3, _a: float, _s: String) -> void:
		if estado == DORME and Vector2(p.x, p.z).distance_to(CAMA) < 13:
			sono += 0.35)
	repor()

## Sem fogo e quase sem luz: uma lona entre dois troncos, ossos pendurados e uma lanterna coberta.
func _acampamento() -> void:
	var g := l._grupo(Mundo.ELIAS)
	var mad := Sala.velho("madeira")
	var lona := l._cor(Color(0.17, 0.17, 0.12), 0, 0.95)
	lona.cull_mode = BaseMaterial3D.CULL_DISABLED
	for x: float in [-1.7, 1.9]:
		l._bloco(g, Vector3(x, 0.9, -2.2), Vector3(0.13, 2.0, 0.13), mad)
	l._bloco(g, Vector3(0.1, 1.86, -2.2), Vector3(3.8, 0.10, 0.10), mad, false)
	l._bloco(g, Vector3(0.1, 1.0, -3.2), Vector3(3.6, 0.03, 2.6), lona, true, Vector3(-0.72, 0, 0))
	l._bloco(g, Vector3(0.1, 0.04, -2.5), Vector3(1.9, 0.10, 0.8), l._cor(Color(0.24, 0.19, 0.13)), false)
	for k in 5:                                      # ossos que batem com o vento
		var x := -1.2 + k * 0.6
		l._bloco(g, Vector3(x, 1.62 - 0.05 * (k % 2), -2.2), Vector3(0.01, 0.42, 0.01), mad, false)
		l._bloco(g, Vector3(x, 1.32 - 0.05 * (k % 2), -2.2), Vector3(0.05, 0.24, 0.05), Kit.material("osso"), false, Vector3(0.1 * k, 0, 0.12))
	l._roda(g, Vector3(-1.6, 0.25, 0.4), 0.36, 0.55, mad)                     # o cepo
	l._modelo(g, "Lanterna", Vector3(-1.75, 0.53, 0.55), Vector3(0, 2.0, 0))
	l._luz(g, Vector3(-1.5, 0.95, 0.3), Color(1, 0.62, 0.28), 0.9, 5.0)
	l._modelo(g, "Barril", Vector3(2.6, 0, -1.6))
	l._bloco(g, Vector3(2.55, 1.2, -1.3), Vector3(0.24, 0.32, 0.02), l._cor(Color(0.42, 0.40, 0.33)), false, Vector3(-0.3, 0.2, 0))
	l._bola(g, Vector3(2.45, 0.2, -0.95), 0.26, l._cor(Color(0.23, 0.17, 0.10), 0, 0.9), 0.8)      # a bolsa
	_na_mesa = Node3D.new()
	_na_mesa.position = Vector3(-1.5, 0.56, 0.3)
	g.add_child(_na_mesa)
	l._bloco(_na_mesa, Vector3.ZERO, Vector3(0.34, 0.07, 0.07), l._cor(Color(0.55, 0.56, 0.58), 0, 0.3), false, Vector3(0, 0.5, 0))
	l._bola(_na_mesa, Vector3(-0.16, 0.03, 0.08), 0.045, l._cor(Color(0.2, 0.75, 1.0), 5.0))
	quebrar = l._ponto(g, Vector3(-1.95, 0.7, 0.5), "Segure para quebrar o rastreador", 1.6, 2.0)
	quebrar.usado.connect(_decidir.bind("quebrou"))
	guardar = l._ponto(g, Vector3(2.45, 0.9, -1.1), "Segure para ficar com o rastreador", 1.6, 2.0)
	guardar.usado.connect(_decidir.bind("guardou"))
	_depois = Node3D.new()
	add_child(_depois)
	Restos.rastro(_depois, [Mundo.ELIAS + Vector2(1, -0.6), Mundo.ELIAS + Vector2(-2.4, -4.5), Mundo.ELIAS + Vector2(-8, -11)], campo.altura, 1.1, 1.3)
	Restos.rastro(_depois, [CAMA + Vector2(-2, -1), CAMA + Vector2(3, 5), CAMA + Vector2(11, 6)], campo.altura, 1.8, 1.5)
	var marca := l._bloco(_depois, _chao(CAMA + Vector2(-3.0, -2.0), 0.5), Vector3(0.05, 1.1, 0.05), Sala.velho("metal"), false)
	marca.rotation.z = 0.2
	l._bloco(_depois, _chao(CAMA + Vector2(-3.0, -2.0), 1.0), Vector3(0.42, 0.26, 0.02), l._cor(Color(0.75, 0.62, 0.15), 0.1), false, Vector3(0, -0.5, 0.2))

## As dela, enormes, e as de gente, bem ao lado. Ninguem correu.
func _pegadas() -> void:
	var barro := l._cor(Color(0.035, 0.026, 0.018), 0, 0.25)
	var n := 0
	for k in PEGADAS.size() - 1:
		var a: Vector2 = PEGADAS[k]
		var b: Vector2 = PEGADAS[k + 1]
		var dir := (b - a).normalized()
		var d := 0.0
		while d < a.distance_to(b):
			var lado := dir.orthogonal() * (0.55 if n % 2 else -0.55)
			var g := Node3D.new()
			g.position = _chao(a + dir * d + lado, -0.02)
			g.rotation.y = atan2(-dir.x, -dir.y)
			add_child(g)
			for t: Array in [[0.0, -0.42, 0.0], [0.27, -0.30, -0.55], [-0.27, -0.30, 0.55]]:
				var m := l._bola(g, Vector3(t[0], 0, t[1]), 0.13, barro, 0.32)
				m.scale = Vector3(0.8, 1, 2.3)
				m.rotation.y = t[2]
			l._bola(g, Vector3(0, 0, 0.05), 0.27, barro, 0.16)
			for s in 2:                                  # dois passos de gente para cada um dela
				var q := a + dir * (d + s * 0.8) + dir.orthogonal() * (1.55 + (0.12 if s else -0.12))
				var m2 := l._bola(self, _chao(q, -0.01), 0.09, barro, 0.3)
				m2.scale = Vector3(1, 1, 1.9)
				m2.rotation.y = g.rotation.y
			d += 1.7
			n += 1

func _poca(q: Vector2) -> void:
	var g := l._grupo(q)
	var m := l._cor(Color(0.075, 0.052, 0.034), 0, 0.12)
	l._bola(g, Vector3(0, -0.04, 0), 1.25, m, 0.09)
	l._bola(g, Vector3(0.75, -0.04, 0.5), 0.75, m, 0.12)
	l._bola(g, Vector3(-0.6, -0.03, -0.65), 0.6, m, 0.12)
	var p := l._ponto(g, Vector3(0, 0.3, 0), "Segure para se cobrir de lama", 1.8, 1.9)
	p.cede = true
	p.girou.connect(func() -> void: campo.davi._tocar(Kit.som("agua2"), -14, 0.7))
	p.usado.connect(func() -> void:
		p.progresso = 0.0
		campo.davi.enlamear()
		campo._dizer("lama", "A lama tira o cheiro e disfarça o vulto por dois minutos e meio. A água leva embora.")
		if Missoes.avancar(MISSAO, 2):
			acertar()
			_dizer("Agora ela não sente você. Só escuta.", 4.0))
	pocas.append(p)

# ---------- estado ----------

## A Genesis ja veio buscar os dois.
static func levaram() -> bool:
	return Missoes.rastreador == "levaram"

func repor() -> void:
	_cena += 1
	em_cena = false
	_deixa = 0.0
	sono = 0.0
	escuta = 0.0
	_ciclo = 6.0
	_fala.stop()
	velha.ocupado = false
	velha._acao += 1
	velha.parar()
	if Missoes.passo[MISSAO] < 2 or levaram():
		estado = FORA
		_levantar(0.0)
		velha.visible = false
		velha.colocar(_chao(VEM[0]), _chao(VEM[1]))
		velha.set_physics_process(false)
	else:
		_deitar(0.0)
	acertar()

func acertar() -> void:
	var p: int = Missoes.passo[MISSAO]
	elias.visible = not levaram()
	conversa.ativo = not levaram() and p != 2 and p != 3 and p != 5 and not em_cena
	_depois.visible = levaram()
	_no_dardo.visible = p in [2, 3] and estado == DORME
	dardo.ativo = p == 3 and estado == DORME
	quebrar.ativo = p == 5
	guardar.ativo = p == 5
	_na_mesa.visible = p == 5
	for q in pocas:                                  # antes de aprender, e so uma poca
		q.ativo = p >= 2
	_corpo.process_mode = Node.PROCESS_MODE_DISABLED if estado == FORA else Node.PROCESS_MODE_INHERIT
	for c: CollisionShape3D in _corpo.get_children():
		c.set_deferred("disabled", estado == FORA or estado == CHEGA)

func _deitar(s: float) -> void:
	estado = DORME
	_t = 0.0
	sono = 0.0
	escuta = 0.0
	_ciclo = 6.0
	velha.visible = true
	velha.ocupado = false
	velha.parar()
	velha.set_physics_process(false)
	velha.anim.play("Parado")
	velha.anim.speed_scale = 1.0
	_corpo.position.y = -2.2                     # as caixas descem com o tronco
	var y: float = campo.altura(CAMA.x, CAMA.y)
	if _tw:
		_tw.kill()
	if s <= 0:
		velha.global_position = Vector3(CAMA.x, y, CAMA.y)
		velha.rotation = Vector3.ZERO
		_pose.por(1.0)
		velha.reset_physics_interpolation()
	else:
		_tw = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_tw.tween_property(velha, "global_position", Vector3(CAMA.x, y, CAMA.y), s).set_trans(Tween.TRANS_SINE)
		_tw.tween_method(_pose.por, 0.0, 1.0, s).set_trans(Tween.TRANS_SINE)
		_tw.tween_property(velha, "rotation:y", velha.rotation.y + wrapf(-velha.rotation.y, -PI, PI), s)
	acertar()

## Das pernas dobradas ate ficar de pe.
func _levantar(s: float) -> void:
	if _tw:
		_tw.kill()
	_corpo.position.y = 0.0
	if s <= 0:
		_pose.por(0.0)
		return
	_tw = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tw.tween_method(_pose.por, 1.0, 0.0, s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)

# ---------- andamento ----------

func vigiar(dt: float, p: Vector3) -> void:
	var q := Vector2(p.x, p.z)
	var passo: int = Missoes.passo[MISSAO]
	var d := q.distance_to(Mundo.ELIAS)
	if passo < 0 and (q.distance_to(PEGADAS[0]) < 9 or d < 16):
		Missoes.achar(MISSAO)
		campo.legenda.emit("DAVI — Pegadas de T. rex. E de gente, bem ao lado. Ninguém correu.", 5.5)
		acertar()
	if passo == 0 and d < 7.0 and not campo.em_perigo() and Missoes.avancar(MISSAO, 0):
		acertar()
		_chegada()
	if Missoes.rastreador == "guardou" and d > 95:          # vieram pelo sinal, enquanto ele estava longe
		Missoes.rastreador = "levaram"
		Missoes.salvar()
		repor()
	elif levaram() and d < 9:
		campo._dizer("levaram", "DAVI — Marcas de pneu e de corrente. Vieram atrás do sinal que eu guardei.")
	Missoes.rex_no_mapa = Vector2(campo._rex.global_position.x, campo._rex.global_position.z) if campo._rex.ativo and Missoes.rastreador in ["guardou", "levaram"] else Vector2.INF
	if estado == DORME and velha.visible:
		_dormindo(dt, p)
	elif estado == ACORDADA:
		_brava(dt, p)

## Os olhos fecham para dormir. Abrem quando ela escuta: e o aviso.
func _olhos(abertos: bool) -> void:
	if abertos == _de_olho:
		return
	_de_olho = abertos
	for mi: MeshInstance3D in velha.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k)
			if m and m.resource_name.get_slice(".", 0) in ["olho_dino", "olho_rex", "pupila"]:
				if not abertos:
					mi.set_meta("olho%d" % k, mi.get_surface_override_material(k))
				mi.set_surface_override_material(k, mi.get_meta("olho%d" % k, null) if abertos else _palpebra)

## Ela respira fundo; de tempos em tempos prende o ar e escuta.
func _dormindo(dt: float, p: Vector3) -> void:
	var d := Vector2(p.x, p.z).distance_to(CAMA)
	if d > 40:
		return
	_olhos(escuta > 0)
	_pose.respirar(dt, 0.0 if escuta > 0 else 1.0)
	_t += dt
	_t_sopro -= dt
	if escuta <= 0:
		_ciclo -= dt
		if _t_sopro < 0:
			_t_sopro = 2.9
			_sopro.global_position = _chao(CAMA + Vector2(0, -3), 1.0)
			_sopro.stream = Kit.som("rex_dorme")
			_sopro.play()
		if _ciclo < 0:
			escuta = FOLEGO
			_sopro.stop()
			if d < 14:
				campo._calado = maxf(campo._calado, FOLEGO)
				if Missoes.passo[MISSAO] == 3:
					campo.legenda.emit("Ela parou de respirar.", 2.0)
	else:
		escuta -= dt
		if escuta <= 0:
			_ciclo = randf_range(5.0, 8.0)
			_t_sopro = 0.0
	if d > 13:
		sono = maxf(0.0, sono - dt * 0.12)
		return
	var davi: Davi = campo.davi
	var v: float = davi.mov.velocidade()
	var mexe := v > 0.3 or dardo.ativo and davi.ferramentas.ponto == dardo and Input.is_action_pressed("pegar")
	var k := 1.1 if davi.mov.correndo_de_fato() else ((0.035 if davi.mov.agachado else 0.24) if v > 0.3 else -0.05)
	if davi.lanterna() and d < 11:
		k += 0.16
	if davi.lama <= 0:
		k += 0.22
	if escuta > 0 and escuta < FOLEGO - 0.7 and mexe:       # um instante para reagir
		k += 0.75
	_deixa -= dt
	if _deixa > 0:
		k = minf(k, 0.0)
	sono = maxf(0.0, sono + k * dt * (Nivel.sente() if k > 0 else 1.0))
	if sono > 0.55:
		campo._dizer("sono17", "Ela está acordando. Pare, ou saia devagar.")
	if sono >= 1.0:
		_acordar()

func _ouvir(pos: Vector3, alcance: float) -> void:
	if estado == DORME and alcance > 13 and _deixa <= 0 and Vector2(pos.x, pos.z).distance_to(CAMA) < 13:
		sono += 0.2

func _acordar() -> void:
	estado = ACORDADA
	_olhos(true)
	_t = 0.0
	_bate = 1.3
	vezes += 1
	dardo.progresso = 0.0
	acertar()
	_sopro.stop()
	_levantar(0.8)
	velha.falar("rugido", 10)
	var esta := _cena
	get_tree().create_timer(0.8, false, true).timeout.connect(func() -> void:
		if esta == _cena and estado == ACORDADA:
			velha.agir("Rugir"))
	campo.davi.cam.tremor = 1.3
	campo._calado = 12
	campo.legenda.emit("Ela acordou. Afaste-se!", 3.0)

## De pe, ela so expulsa. Nao persegue: e Elias quem a acalma.
func _brava(dt: float, p: Vector3) -> void:
	_t += dt
	_bate -= dt
	var d := Vector2(p.x, p.z).distance_to(CAMA)
	if _t > 1.2:
		velha.rotation.y = rotate_toward(velha.rotation.y, atan2(-(p.x - CAMA.x), -(p.z - CAMA.y)), dt * 1.2)
	if _bate < 0 and d < 8.0 and not campo.davi.morto:
		_bate = 3.0
		velha.agir("Golpe", "rosnado", 6)
		var esta := _cena
		await campo._esperar(0.6)
		if esta == _cena and estado == ACORDADA and Vector2(campo.davi.global_position.x, campo.davi.global_position.z).distance_to(CAMA) < 9.0:
			campo.davi.ferir(1, velha.global_position, REGRA)
		return
	if _t > 7.0 and d > 10.0 and estado == ACORDADA:
		if not levaram():
			_dizer("ELIAS — Quieta, Velha. Quieta.", 3.2, "elias_quieta")
		_deitar(1.6)

# ---------- cenas ----------

func _dizer(t: String, s: float, som := "") -> void:
	campo.legenda.emit(t, s)
	if som != "":
		_fala.global_position = elias.global_position + Vector3.UP * 1.5
		_fala.stream = Kit.som(som)
		_fala.play()

func _conversa(falas: Array) -> bool:
	_cena += 1
	var esta := _cena
	em_cena = true
	acertar()
	for f: Array in falas:
		_dizer(f[1], f[2], f[0])
		if f[0] != "":
			_virar(campo.davi.global_position)
		await campo._esperar(f[2] + 0.35)
		if esta != _cena or not is_inside_tree():
			return false
	em_cena = false
	acertar()
	return true

func _virar(p: Vector3) -> void:
	create_tween().tween_property(elias, "rotation:y", elias.rotation.y + wrapf(atan2(elias.global_position.x - p.x, elias.global_position.z - p.z) - elias.rotation.y, -PI, PI), 0.5)

## Nao corre. A T. rex passa ao lado dos dois e vai deitar. Ela nem olha.
func _chegada() -> void:
	_cena += 1
	var esta := _cena
	em_cena = true
	acertar()
	var d: Davi = campo.davi
	d.controle = false
	d.mov.vel = Vector2.ZERO
	d._facho.visible = false
	_virar(d.global_position)
	_dizer("ELIAS — Não corre. Não fala. Ela está chegando.", 3.6, "elias_naocorre")
	estado = CHEGA
	_olhos(true)
	_levantar(0.0)
	velha.colocar(_chao(VEM[0]), _chao(VEM[1]))
	velha.set_physics_process(true)
	velha.anim.speed_scale = 1.0
	velha.visible = true
	await campo._esperar(1.6)
	var limite := 0.0
	for q: Vector2 in VEM.slice(1) + [CAMA]:
		if esta != _cena or not is_inside_tree():
			return
		velha.ir(_chao(q), 2.7)
		while velha.destino != Vector3.INF and limite < 30:
			var dt := get_physics_process_delta_time()
			limite += dt
			var o := velha.global_position - d.global_position        # o olhar vai atras dela
			d.cam.yaw = lerp_angle(d.cam.yaw, atan2(-o.x, -o.z), 1.0 - exp(-2.2 * dt))
			d.cam.pitch = lerpf(d.cam.pitch, atan2(3.2 - 1.6, Vector2(o.x, o.z).length()), 1.0 - exp(-2.2 * dt))
			await get_tree().physics_frame
			if esta != _cena or not is_inside_tree():
				return
	_deitar(2.4)
	await campo._esperar(2.6)
	if esta != _cena or not is_inside_tree():
		return
	d.controle = true
	if not await _conversa([
			["", "DAVI — Ela não atacou.", 2.6],
			["elias_cheira", "ELIAS — Primeiro ela cheira. Depois ela escuta. Olhar, quase não olha.", 5.4],
			["elias_lama", "ELIAS — Eu fiquei sem cheiro. Faz vinte anos.", 4.2],
			["elias_dardo", "ELIAS — Tem um dardo no pescoço dela. Minha mão já não tem força.", 5.2],
			["elias_passa", "ELIAS — Passa a lama primeiro. Depois vai lá e tira.", 4.4]]):
		return
	if Missoes.avancar(MISSAO, 1):
		acertar()
		campo.guardar()

func _falar() -> void:
	if em_cena:
		return
	match Missoes.passo[MISSAO]:
		1:                                           # a cena foi interrompida: ele repete o que falta
			if estado != DORME:
				_deitar(0.0)
			if await _conversa([["elias_dardo", "ELIAS — Tem um dardo no pescoço dela. Minha mão já não tem força.", 5.2], ["elias_passa", "ELIAS — Passa a lama primeiro. Depois vai lá e tira.", 4.4]]) and Missoes.avancar(MISSAO, 1):
				acertar()
				campo.guardar()
		4:
			if await _conversa([
					["elias_sinal", "ELIAS — Isso apita. É assim que a Gênesis acha os bichos dela.", 4.8],
					["", "DAVI — Como você sabe?", 2.6],
					["elias_portao", "ELIAS — Eu era guarda. Na noite do acidente, o portão era meu.", 4.8],
					["elias_moca", "ELIAS — Uma moça pediu no rádio para eu abrir. Eu obedeci à ordem, e não abri.", 5.6],
					["", "DAVI — Ela disse o nome?", 2.8],
					["elias_irmao", "ELIAS — Não. Só disse que tinha um irmão esperando.", 4.6]]) and Missoes.avancar(MISSAO, 4):
				acertar()
				campo.guardar()
				_dizer("O rastreador mostra onde anda o T. rex da charneca. E mostra este lugar para a Gênesis.", 6.0)
		_:
			_conversa([["elias_fica", "ELIAS — Ela não é mansa. Só está velha, que nem eu.", 4.4]])

func _arrancou() -> void:
	dardo.progresso = 0.0
	if not Missoes.avancar(MISSAO, 3):
		return
	campo.davi._tocar(Kit.som("rosnado"), -6, 0.7)
	campo.davi.cam.tremor = 0.6
	sono = 0.0
	escuta = 0.0
	_deixa = 18.0
	acertar()
	campo.guardar()
	var esta := _cena
	campo.legenda.emit("Ela abre um olho. Olha para você.", 3.4)
	escuta = 3.6
	await campo._esperar(3.8)
	if esta == _cena and is_inside_tree() and estado == DORME:
		campo.legenda.emit("E fecha.", 2.4)

func _decidir(como: String) -> void:
	quebrar.progresso = 0.0
	guardar.progresso = 0.0
	if Missoes.passo[MISSAO] != 5:
		return
	Missoes.rastreador = como
	Missoes.avancar(MISSAO, 5)
	campo.davi._tocar(Kit.som("batida" if como == "quebrou" else "item"), -4, 1.3)
	acertar()
	campo.guardar()
	if como == "quebrou":
		_conversa([["elias_obrigado", "ELIAS — Então aqui não vem mais ninguém. Volta quando quiser.", 4.6]])
	else:
		_conversa([["elias_eles", "ELIAS — Se você sabe onde ela anda, eles também sabem.", 4.4], ["", "DAVI — Eu levo para longe daqui.", 3.2]])
