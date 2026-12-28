class_name Momentos
extends RefCounted
## Cenas curtas que acontecem uma vez so: o T. rex na nevoa, o raptor na janela, o abrigo que nao e seguro
## e o apagao do laboratorio. Ninguem perde o controle; em todas da para olhar, fugir ou ficar quieto.

# ---------- O T. rex na nevoa ----------

## A nevoa fecha, os passos chegam e a silhueta cruza a trilha. Ele para, vira a cabeca para a luz e segue.
static func rex_na_nevoa(c: Campo) -> void:
	c.eventos["nevoa"] = "fecha"
	var amb := c._amb
	var denso := amb.fog_density
	var sobe := c.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	sobe.tween_property(amb, "fog_density", 0.034, 4.0)
	sobe.tween_property(amb, "fog_light_color", Color(0.055, 0.085, 0.092), 4.0)
	var p := c.davi.global_position
	var z := clampf(p.z - 25.0, -4.0, 30.0)
	var x := c.trilha(z)
	var s: Vulto = c._novo("trex", Vector3(x + 21.0, 0, z + 2.0), c._rex.scale.x)
	s.remove_from_group("animais")
	s.colocar(s.global_position, Vector3(x, 0, z))
	s.forca = 1.2
	var pele := silhueta(s)
	pele.set_shader_parameter("forca", 0.0)
	c.create_tween().tween_property(pele, "shader_parameter/forca", 1.0, 5.0)
	c._dizer("nevoa", "Não corra. Fique parado.")
	s.ir(Vector3(x + 0.5, 0, z), 2.4)
	await _ate(c, func() -> bool: return s.destino == Vector3.INF or s.distancia(c.davi.global_position) < 11.0, 16.0)
	if not c.is_inside_tree():
		return
	c.eventos["nevoa"] = "olha"
	s.parar()
	s.vida.forcado = true                              # agora ele olha para quem esta na trilha
	var halo := contraluz(c, s)
	c.cinema.emit(true)
	await c._esperar(1.6)
	s.falar("ronco", 9)
	c.davi.cam.tremor = maxf(c.davi.cam.tremor, 0.5)
	await c._esperar(2.6)
	s.vida.forcado = false
	c.cinema.emit(false)
	var apaga := c.create_tween()
	apaga.tween_property(halo, "light_energy", 0.0, 3.0)
	apaga.tween_callback(halo.queue_free)
	s.ir(Vector3(-54, 0, z - 3.0), 3.6)
	c.create_tween().tween_property(pele, "shader_parameter/forca", 0.0, 7.0)
	await _ate(c, func() -> bool: return s.destino == Vector3.INF or s.distancia(c.davi.global_position) > 44.0, 20.0)
	if not c.is_inside_tree():
		return
	s.queue_free()
	c.eventos["nevoa"] = "passou"
	var desce := c.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	desce.tween_property(amb, "fog_density", denso, 9.0)
	desce.tween_property(amb, "fog_light_color", Color(0.060, 0.125, 0.135), 9.0)

## Espera a condicao, com prazo. O tempo so corre com o jogo andando.
static func _ate(c: Regiao, pronto: Callable, prazo: float) -> void:
	var t := 0.0
	while c.is_inside_tree() and t < prazo and not pronto.call():
		await c.get_tree().physics_frame
		if c.is_inside_tree() and not c.get_tree().paused:
			t += c.get_physics_process_delta_time()

## Um vulto escuro que a nevoa nao lava, e que se desfaz nela na entrada e na saida.
static func silhueta(s: Vulto) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/silhueta.gdshader")
	m.set_shader_parameter("chao", s.global_position.y)
	for q: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		q.material_override = m
	return m

## Um clarao frio atras dele, dentro da nevoa: e isso que recorta a silhueta.
static func contraluz(c: Regiao, s: Vulto) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(0.55, 0.85, 0.90)
	l.light_energy = 0.0
	l.light_volumetric_fog_energy = 5.0
	l.omni_range = 13.0
	l.omni_attenuation = 0.8
	c.add_child(l)
	var fora := (s.global_position - c.davi.global_position) * Vector3(1, 0, 1)
	l.global_position = s.global_position + fora.normalized() * 8.0 + Vector3(0, 5.0, 0)
	c.create_tween().tween_property(l, "light_energy", 3.0, 1.4)
	return l

# ---------- O raptor na janela ----------

## Ele ergue o papel para ler, e a janela fica do lado da folha. Alguma coisa ja estava la.
## fora: onde o bicho esta, no chao. vao: o meio da janela. Devolve o raptor.
static func olhar_pela_janela(c: Regiao, fora: Vector3, vao: Vector3) -> Vulto:
	c.eventos["janela"] = "olha"
	var r: Vulto = c._novo("deinonychus", fora, 1.32)
	r.remove_from_group("animais")
	r.global_position = fora
	r.rotation.y = atan2(-(vao.x - fora.x), -(vao.z - fora.z))
	r.reset_physics_interpolation()
	r.set_physics_process(false)                       # nao anda enquanto olha
	r.process_mode = Node.PROCESS_MODE_ALWAYS          # respira com o jogo parado na leitura
	r.vida.forcado = true
	var luz := OmniLight3D.new()                       # um fio de lua na cara dele
	luz.light_color = Color(0.62, 0.85, 0.95)
	luz.light_energy = 3.2
	luz.omni_range = 3.2
	c.add_child(luz)
	luz.global_position = vao.lerp(fora, 0.25) + Vector3(0.7, 0.75, 0)
	r.tree_exiting.connect(luz.queue_free)
	# ele vira para a mesa e a folha sobe do lado esquerdo
	var cam := c.davi.cam
	var d := vao - c.davi.global_position - Vector3(0, 1.62, 0)
	var tw := c.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(cam, "yaw", cam.yaw + angle_difference(cam.yaw, atan2(-d.x, -d.z) + 0.40), 0.45)
	tw.tween_property(cam, "pitch", clampf(atan2(d.y, Vector2(d.x, d.z).length()) - 0.04, -0.3, 0.3), 0.45)
	_sumir_da_janela(c, r, vao)
	return r

static func _sumir_da_janela(c: Regiao, r: Vulto, vao: Vector3) -> void:
	await c._esperar(0.75)                             # so volta a contar quando a folha desce
	if not is_instance_valid(r):
		return
	await _ate(c, func() -> bool: return c.davi.global_position.distance_to(vao) < 1.7, 1.9)
	if not is_instance_valid(r) or not c.is_inside_tree():
		return
	r.falar("assobio", 2)
	await r.agir("Alerta")
	if not is_instance_valid(r) or not c.is_inside_tree():
		return
	c.eventos["janela"] = "foi"
	c.legenda.emit("Ele estava ali fora. Há quanto tempo?", 4.0)
	r.process_mode = Node.PROCESS_MODE_INHERIT
	r.vida.forcado = false
	r.set_physics_process(true)
	r.falar("folhas", 0)
	var foge := (r.global_position - vao) * Vector3(1, 0, 1)
	r.ir(r.global_position + foge.normalized().rotated(Vector3.UP, 0.7) * 26.0, 6.4)
	await c._esperar(4.0)
	if is_instance_valid(r):
		r.queue_free()

# ---------- O abrigo nao e seguro ----------

## Um Dilofossauro da a volta na cabana e enfia a cabeca na porta. g: a casa; pontos no chao dela.
## Quem se abaixa, no escuro e quieto, nao e achado. Devolve verdade se ele nao foi notado.
static func do_lado_de_fora(c: Regiao, g: Node3D, vela: Node3D, dentro: Callable) -> bool:
	c.eventos["abrigo"] = "volta"
	var chao := func(q: Vector2) -> Vector3:
		var w := g.to_global(Vector3(q.x, 0, q.y))
		return Vector3(w.x, c.altura(w.x, w.z), w.z)
	var volta := [Vector2(-7.2, 5.4), Vector2(-6.6, -5.6), Vector2(-1.8, -5.3), Vector2(6.6, -5.6), Vector2(6.8, 6.4), Vector2(1.2, 7.4)]
	var b: Vulto = c._novo("dilophosaurus", chao.call(volta[0]), 0.92)
	b.remove_from_group("animais")
	b.colocar(b.global_position, chao.call(volta[1]))
	var luzes := vela.find_children("*", "Light3D", true, false)
	for q: Light3D in luzes:                           # o vento da porta apaga a vela
		c.create_tween().tween_property(q, "light_energy", 0.0, 0.6)
	b.falar("grunhido", 3)
	c._dizer("abrigo_1", "Passos do lado de fora. Abaixe-se e apague a luz.")
	var notou := false
	var davi := c.davi
	var ouviu := func() -> bool:
		if davi.lanterna() or davi.mov.velocidade() > 1.5:
			return true
		return not davi.mov.agachado and davi.mov.velocidade() > 0.4
	for i in range(1, volta.size()):
		b.ir(chao.call(volta[i]), 2.1)
		await _ate(c, func() -> bool: return b.destino == Vector3.INF, 9.0)
		if not c.is_inside_tree() or davi.morto:
			b.queue_free()
			return true
		if i == 2:                                     # para na janela dos fundos e escuta
			b.falar("respiro", 6)
			var ate_la: Vector3 = g.to_global(Vector3(-1.9, 1.5, -3.5))
			b.rotation.y = atan2(-(ate_la.x - b.global_position.x), -(ate_la.z - b.global_position.z))
			await c._esperar(2.6)
	c.eventos["abrigo"] = "porta"
	# a cabeca entra pela porta
	b.ir(chao.call(Vector2(1.2, 4.9)), 1.2)
	var lua := luar(c, g)
	b.tree_exiting.connect(lua.queue_free)
	await _ate(c, func() -> bool: return b.destino == Vector3.INF, 6.0)
	if c.is_inside_tree() and not davi.morto:
		var la: Vector3 = g.to_global(Vector3(1.2, 0, 0))
		b.rotation.y = atan2(-(la.x - b.global_position.x), -(la.z - b.global_position.z))
		b.falar("respiro", 9)
		var t := 0.0
		while t < 6.0 and c.is_inside_tree() and not notou and dentro.call(davi.global_position):
			await c.get_tree().physics_frame
			if not c.get_tree().paused:
				t += c.get_physics_process_delta_time()
			notou = t > 1.2 and ouviu.call()            # um instante para obedecer
	if not c.is_inside_tree():
		return true
	if notou and not davi.morto:
		c.eventos["abrigo"] = "notou"
		b.agir("Rugir", "grito", 7)
		b.create_tween().tween_property(b, "global_position", chao.call(Vector2(1.2, 4.0)), 0.45)      # o bote, pescoco para dentro
		await c._esperar(0.5)
		if is_instance_valid(b) and b.distancia(davi.global_position) < 5.5:
			davi.ferir(1, b.global_position, "Ele ouviu. Abaixado, parado e no escuro, ele não acha você.")
		await c._esperar(0.9)
		b.create_tween().tween_property(b, "global_position", chao.call(Vector2(1.6, 6.4)), 0.7)
		await c._esperar(0.8)
		b.rotation.y = lerp_angle(b.rotation.y, b.rotation.y + PI, 0.5)
	if not c.is_inside_tree():
		return not notou
	b.ocupado = false
	b.ir(chao.call(Vector2(9.0, 24.0)), 3.0 if not notou else 5.0)
	await _ate(c, func() -> bool: return b.destino == Vector3.INF, 9.0)
	if not c.is_inside_tree():
		return not notou
	b.queue_free()
	for q: Light3D in luzes:
		c.create_tween().tween_property(q, "light_energy", 1.6, 1.2)
	c.eventos["abrigo"] = "passou"
	return not notou

## Um fio de lua no vao da porta, para o focinho aparecer no escuro.
static func luar(c: Regiao, g: Node3D) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(0.60, 0.85, 0.95)
	l.light_energy = 3.0
	l.omni_range = 3.0
	l.shadow_enabled = true
	c.add_child(l)
	l.global_position = g.to_global(Vector3(2.3, 1.9, 4.1))
	return l

# ---------- O apagao ----------

## Tudo apaga. A cada clarao, a mesma figura, mais perto. Quando a luz volta, nao ha ninguem.
static func apagao(c: Complexo) -> void:
	c.eventos["apagao"] = "escuro"
	c.apagado = true
	var luzes := {}
	for q: Light3D in c.find_children("*", "Light3D", true, false):
		if not c.davi.is_ancestor_of(q) and not c.davi.cam.is_ancestor_of(q):
			luzes[q] = q.light_energy
			q.light_energy = 0.0
	var amb := c._amb.ambient_light_energy
	c._amb.ambient_light_energy = amb * 0.12
	c.davi._tocar(Kit.som("energia_cai"), 0, 1)
	var tinha: bool = c.davi._facho.visible
	c.davi._facho.visible = false
	c.legenda.emit("A energia caiu.", 2.4)
	var v: Vulto = c._novo("imitadora", c.davi.global_position + Vector3(0, 0, 900), 1.0)
	v.remove_from_group("animais")
	v.visible = false
	v.set_physics_process(false)
	var clarao := OmniLight3D.new()
	clarao.light_color = Color(0.80, 0.90, 1.0)
	clarao.omni_range = 13.0
	clarao.light_energy = 0.0
	clarao.shadow_enabled = true
	c.add_child(clarao)
	await c._esperar(2.6)
	for longe: float in [8.0, 5.5, 3.2]:
		if not c.is_inside_tree():
			return
		c.davi._facho.visible = false
		var onde := a_frente(c, longe)
		v.global_position = onde
		v.rotation.y = atan2(-(c.davi.global_position.x - onde.x), -(c.davi.global_position.z - onde.z))
		v.reset_physics_interpolation()
		v.visible = true
		clarao.global_position = onde.lerp(c.davi.global_position, 0.72) + Vector3(0, 2.0, 0)
		c.eventos["apagao"] = "clarao"
		c.davi._tocar(Kit.som("choque"), -10, 1.3)
		for e: float in [3.2, 0.0, 2.4, 0.4, 3.0, 0.0]:
			clarao.light_energy = e
			await c._esperar(0.11 if e > 0 else 0.06)
			if not c.is_inside_tree():
				return
		v.visible = false
		v.falar("garra1", -2)
		await c._esperar(1.25)
	if not c.is_inside_tree():
		return
	var costas := Kit.fonte3d(c, 12, 5)                # a voz vem de tras dele
	var f := Vector3(-sin(c.davi.cam.yaw), 0, -cos(c.davi.cam.yaw))
	costas.global_position = c.davi.global_position - f * 1.1 + Vector3(0, 1.6, 0)
	costas.stream = Kit.som("davi_imitado")
	costas.play()
	costas.finished.connect(costas.queue_free)
	c.legenda.emit("— Davi Moura.", 2.6)
	await c._esperar(2.8)
	if not c.is_inside_tree():
		return
	c.davi._tocar(Kit.som("gerador_liga"), -6, 1)
	c.apagado = false
	c._amb.ambient_light_energy = amb
	for q: Light3D in luzes:
		if is_instance_valid(q):
			q.light_energy = luzes[q]
	c.davi._facho.visible = tinha
	clarao.queue_free()
	v.queue_free()
	c.eventos["apagao"] = "voltou"
	c.legenda.emit("Não há ninguém. Mas o chão está arranhado.", 4.0)

## O lugar livre mais longe a frente dele, ate n metros, sem atravessar parede.
static func a_frente(c: Complexo, n: float) -> Vector3:
	var p := c.davi.global_position
	var melhor := p
	for giro: float in [0.0, 0.35, -0.35, 0.8, -0.8, 1.6, -1.6, PI]:
		var f := Vector3(-sin(c.davi.cam.yaw + giro), 0, -cos(c.davi.cam.yaw + giro))
		var k := 0.0
		while k < n and not c._solida(p + f * (k + 0.9)):
			k += 0.25
		if k > p.distance_to(melhor) + 0.8:
			melhor = p + f * k
		if k >= n * 0.8:
			break
	return Vector3(melhor.x, 0.0, melhor.z)
