class_name Gigante
extends Node3D
## Secundaria O Gigante Ferido: uma Triceratops enorme, presa numa cerca de aco, e o filhote que nao sai do lado dela.
## Ela nao quer ferir ninguem: esta com medo. Quem chega de pe, correndo ou pela frente leva uma chifrada.
## O alicate fica com o jogador e abre os depositos acorrentados da floresta.

const MISSAO := "gigante"
const ESCALA := 1.28
const DEPOSITOS: Array[Vector2] = [Vector2(-110, -20), Vector2(-205, 88), Vector2(235, 20)]
const REGRA := "Ela só está com medo.\nChegue agachado, pelo lado, e pare quando ela bufar."
const NOTAS := ["“Depósito 1. Se o portão estiver aberto, alguém como nós passou aqui. Deixe alguma coisa para o próximo.”",
	"“Depósito 2. A cerca elétrica devia segurar os bichos fora. Só segurou os que estavam dentro.”",
	"“Depósito 3. Contei 31 rastros indo para o norte. Os filhotes vão no meio.”"]

var l: Lugares
var campo: Node3D
var mae: Vulto
var filhote: Vulto
var chave: Ponto
var correntes: Array[Ponto] = []
var caixas: Array[Ponto] = []
var medo := 0.0
var cena := ""                                   # a despedida: "ergue", "vem", "olha", "vai"
var _t := 0.0
var _calma := 0.0
var _golpe := 0.0                                # segundos ate poder dar outra chifrada
var _berro := 0.0
var _gemido := 2.0
var _pio := 5.0
var _anda := 0.0
var _painel := []
var _faisca: OmniLight3D
var _zumbido: AudioStreamPlayer3D
var _musica: AudioStreamPlayer
var _portas: Array[Node3D] = []
var _lampada: MeshInstance3D
var _bufou := false
var _nevoa := -1.0

static func limpo(q: Vector2) -> bool:
	return DEPOSITOS.any(func(d: Vector2) -> bool: return q.distance_to(d) < 3.6)

func passo() -> int:
	return Missoes.passo[MISSAO]

static func desligada() -> bool:
	return Missoes.tem("cerca_gigante") or Missoes.passo[MISSAO] >= 2      # partidas antigas ja cortavam

func montar() -> void:
	campo = l.campo
	Ruido.ouvido.connect(_ouvir)
	_musica = Kit.fonte(self, "musica_gigante", -8)
	for i in DEPOSITOS.size():
		_deposito(i)
	if Missoes.feita(MISSAO):
		_cerca(true)
		_o_posto()
		_arrumar()
		return
	mae = campo._novo("triceratops", Vector3(Mundo.GIGANTE.x, 0, Mundo.GIGANTE.y), ESCALA)
	mae.remove_from_group("animais")
	mae.rotation.y = PI + 0.5
	mae.ocupado = true
	mae.reset_physics_interpolation()
	Restos.sangue(mae, Vector3(0.9, 0, 0.6), 2.6, 0.4)
	Restos.sangue(mae, Vector3(-1.0, 0, 1.4), 1.8, 1.4)
	filhote = campo._novo("triceratops", _onde(Vector2(2.6, 3.2)), 0.44)
	filhote.remove_from_group("animais")
	filhote.corpo = 0.5
	filhote.forca = 0.0
	filhote.desviar = _longe_da_mae
	_cerca(false)
	_o_posto()
	_deitar()
	_arrumar()

func _onde(q: Vector2) -> Vector3:
	return Vector3(Mundo.GIGANTE.x + q.x, 0, Mundo.GIGANTE.y + q.y)

func _longe_da_mae(p: Vector3, r: float) -> Vector3:
	p = campo.desviar(p, r)
	var d := Vector2(p.x - mae.global_position.x, p.z - mae.global_position.z)
	if d.length() < 2.7 and d.length() > 0.01:
		d = d.normalized() * 2.7
		p = Vector3(mae.global_position.x + d.x, p.y, mae.global_position.z + d.y)
	return p

func _deitar() -> void:
	mae.anim.play("Baixar")
	mae.anim.seek(mae.anim.get_animation("Baixar").length * 0.5, true)
	mae.anim.speed_scale = 0.0

## Tres postes de aco e os paineis que cairam por cima dela. Ligada, a cerca estala.
func _cerca(caida: bool) -> void:
	var g := l._grupo(Mundo.GIGANTE)
	var aco := Sala.velho("escuro")
	for i in 3:
		var a: float = [0.5, 2.2, 3.9][i]
		var fora := Vector3(sin(a) * 5.6, 0, cos(a) * 5.0)
		var perna := Vector3(sin(a) * 1.0, 1.0, cos(a) * 1.3)
		l._bloco(g, fora + Vector3(0, 0.45, 0), Vector3(0.55, 1.1, 0.55), Sala.velho("amarelo"))
		var p := Node3D.new()                       # o painel, encostado nela
		var b := a + 1.05
		p.position = Vector3(sin(b) * 3.5, 0.0, cos(b) * 3.3)
		p.rotation = Vector3(0, b, 0)
		g.add_child(p)
		var inc := Node3D.new()
		inc.rotation.x = -0.42 if not caida else 1.46
		p.add_child(inc)
		_grade(inc, 3.6, 2.5, aco)
		_painel.append(inc)
		var n := l._ponto(g, fora + Vector3(0, 1.05, 0), "Segure para soltar o cabo", 3.5, 2.1)
		l._roda(n, Vector3.ZERO, 0.22, 0.2, aco).rotation.x = PI / 2
		var r := perna - fora - Vector3(0, 1.05, 0)
		var cabo := l._roda(n, r / 2.0, 0.035, r.length(), aco)
		cabo.basis = Basis(Quaternion(Vector3.UP, r.normalized()))
		cabo.name = "cabo"
		n.girou.connect(func() -> void:
			campo.davi._tocar(Kit.som("manivela"), -2, 0.6)
			Ruido.emitir(campo.davi.global_position, 12))
		n.usado.connect(_soltar.bind(n))
		l.cabos.append(n)
	_faisca = l._luz(g, Vector3(2.4, 1.4, -1.8), Color(0.55, 0.8, 1.0), 0.0, 6.0)
	_zumbido = Kit.fonte3d(g, 22, -6)
	_zumbido.stream = Kit.som("cerca_loop")

func _grade(pai: Node3D, larg: float, alt: float, mat: Material, passo_x := 0.3) -> void:
	for y: float in [0.05, alt * 0.5, alt]:
		l._bloco(pai, Vector3(0, y, 0), Vector3(larg, 0.06, 0.06), mat, false)
	var n := int(larg / passo_x)
	for k in n + 1:
		l._bloco(pai, Vector3(-larg / 2 + larg * k / n, alt / 2, 0), Vector3(0.035, alt, 0.035), mat, false)

## O posto da cerca, abandonado: um telheiro com a caixa de ferramentas e a chave geral.
func _o_posto() -> void:
	var g := l._grupo(Mundo.GIGANTE + Vector2(-8.6, -3.6), 0.5)
	var mad := Sala.velho("madeira")
	var met := Sala.velho("metal")
	for x: float in [-1.5, 1.5]:
		l._bloco(g, Vector3(x, 1.15, -1.0), Vector3(0.12, 2.4, 0.12), mad)
	l._bloco(g, Vector3(0, 1.1, -1.0), Vector3(3.0, 2.2, 0.06), Sala.velho("telha"))
	l._bloco(g, Vector3(0, 2.32, -0.5), Vector3(3.5, 0.06, 1.9), Sala.velho("telha"), false, Vector3(0.12, 0, 0))
	l._placa(g, "PERIGO  12 000 V", Vector3(-0.55, 1.75, -0.95), 0.0022, Color(0.90, 0.72, 0.20))
	var verm := l._cor(Color(0.42, 0.08, 0.05), 0.0, 0.5)
	l._bloco(g, Vector3(0, 0.12, 0), Vector3(0.62, 0.24, 0.30), verm)
	l._bloco(g, Vector3(0, 0.33, -0.22), Vector3(0.62, 0.05, 0.30), verm, false, Vector3(1.2, 0, 0))
	l._luz(g, Vector3(0, 0.9, 0.4), Color(1, 0.72, 0.42), 0.8, 3.4)
	l.alicate = l._achado(g, Vector3(0, 0.3, 0), "alicate_torre", "Pegar o alicate", "Um alicate de cortar cabo. O dono não voltou para buscar.", _arrumar, 2.6)
	for s: float in [-1.0, 1.0]:
		l._bloco(l.alicate, Vector3(s * 0.05, 0.0, 0.10), Vector3(0.03, 0.03, 0.34), l._cor(Color(0.65, 0.42, 0.06)), false, Vector3(0, s * 0.16, 0))
	l._bloco(l.alicate, Vector3(0, 0.0, -0.12), Vector3(0.08, 0.03, 0.12), Kit.material("metal"), false)
	l._bloco(g, Vector3(1.0, 1.25, -0.88), Vector3(0.44, 0.62, 0.18), met, false)
	_lampada = l._bola(g, Vector3(1.0, 1.44, -0.77), 0.035, l._cor(Color(0.9, 0.12, 0.06), 4.0))
	chave = l._ponto(g, Vector3(1.0, 1.15, -0.72), "Segure para desligar a cerca", 1.4, 2.4)
	l._bloco(chave, Vector3(0, 0.05, 0), Vector3(0.05, 0.24, 0.06), verm, false, Vector3(-0.5, 0, 0))
	chave.usado.connect(func() -> void:
		chave.progresso = 0.0
		if Missoes.pegar("cerca_gigante"):
			campo.davi._tocar(Kit.som("energia_cai"), -6, 1.2)
			campo.legenda.emit("A cerca parou de estalar.", 3.5)
			_arrumar())

func _arrumar() -> void:
	var tem := l.tem_alicate()
	l.alicate.ativo = not tem
	l.alicate.visible = not tem
	var off := desligada()
	chave.ativo = not off and passo() < 4
	_lampada.visible = not off
	for i in l.cabos.size():
		var n := l.cabos[i]
		n.texto = "Segure para soltar o cabo" if tem else "Olhar o cabo"
		n.segurar = 3.5 if tem and off else 0.0
	for i in clampi(passo() - 1, 0, 3):
		l.cabos[i].ativo = false
		l.cabos[i].get_node("cabo").visible = false
	for i in DEPOSITOS.size():
		var aberto := Missoes.tem("dep_%d" % i)
		correntes[i].ativo = not aberto
		correntes[i].visible = not aberto
		correntes[i].texto = "Segure para cortar a corrente" if tem else "Olhar a corrente"
		correntes[i].segurar = 1.8 if tem else 0.0
		caixas[i].ativo = aberto and not Missoes.tem("dep_%d_c" % i)
		_portas[i].rotation.y = 1.9 if aberto else 0.0
		(_portas[i].get_node("barra") as StaticBody3D).collision_layer = 0 if aberto else 1

func repor() -> void:
	medo = 0.0
	_calma = 0.0
	cena = ""
	_clarear()
	_musica.stop()
	if not mae:
		return
	if Missoes.feita(MISSAO):
		_sumir()
		return
	mae.ocupado = true
	mae.colocar(_onde(Vector2.ZERO))
	mae.rotation.y = PI + 0.5
	_deitar()
	filhote.ocupado = false
	filhote.parar()
	filhote.colocar(_onde(Vector2(2.6, 3.2)), mae.global_position)

func _sumir() -> void:
	for v: Vulto in [mae, filhote]:
		v.visible = false
		v.process_mode = Node.PROCESS_MODE_DISABLED

# ---------- os depositos ----------

func _deposito(i: int) -> void:
	var g := l._grupo(DEPOSITOS[i], [0.4, PI - 0.3, -PI / 2][i])
	var aco := Sala.velho("escuro")
	for q: Array in [[Vector3(-1.6, 0, 0), PI / 2, 3.2], [Vector3(1.6, 0, 0), PI / 2, 3.2], [Vector3(0, 0, -1.6), 0.0, 3.2], [Vector3(-1.1, 0, 1.6), 0.0, 1.0], [Vector3(1.1, 0, 1.6), 0.0, 1.0]]:
		var p := Node3D.new()
		p.position = q[0]
		p.rotation.y = q[1]
		g.add_child(p)
		_grade(p, q[2], 2.2, aco, 0.22)
		l._bloco(p, Vector3(0, 1.1, 0), Vector3(q[2], 2.6, 0.08), aco).visible = false
	for x: float in [-1.6, 1.6]:
		for z: float in [-1.6, 1.6]:
			l._bloco(g, Vector3(x, 1.0, z), Vector3(0.1, 2.6, 0.1), Sala.velho("amarelo"), false)
	l._bloco(g, Vector3(0, 2.32, 0), Vector3(3.7, 0.06, 3.7), Sala.velho("telha"), false, Vector3(0.06, 0, 0.03))
	l._bloco(g, Vector3(0, -0.04, 0), Vector3(3.3, 0.14, 3.3), Sala.velho("concreto"))
	l._placa(g, str(i + 1), Vector3(-1.1, 1.75, 1.66), 0.006, Color(0.90, 0.72, 0.20))
	var dobra := Node3D.new()
	dobra.position = Vector3(0.6, 0, 1.6)
	g.add_child(dobra)
	var folha := Node3D.new()
	folha.position.x = -0.6
	dobra.add_child(folha)
	_grade(folha, 1.16, 2.1, aco, 0.22)
	var corpo := StaticBody3D.new()
	corpo.name = "barra"
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(1.2, 2.4, 0.08)
	f.shape = s
	f.position = Vector3(-0.6, 1.1, 0)
	corpo.add_child(f)
	dobra.add_child(corpo)
	_portas.append(dobra)
	var n := l._ponto(g, Vector3(-0.55, 1.1, 1.72), "Olhar a corrente", 0.0, 2.2)
	for k in 6:
		l._roda(n, Vector3(0.02 * sin(k * 2.0), 0.20 - 0.08 * k, 0.03), 0.045, 0.02, Kit.material("metal")).rotation = Vector3(PI / 2, 0, 0) if k % 2 else Vector3(0, 0, PI / 2)
	l._bloco(n, Vector3(0, -0.36, 0.03), Vector3(0.13, 0.15, 0.05), Sala.velho("amarelo"), false)
	n.usado.connect(func() -> void:
		n.progresso = 0.0
		if not l.tem_alicate():
			campo.legenda.emit("Corrente grossa. Um alicate de cortar cabo resolve.", 4.0)
			return
		if Missoes.pegar("dep_%d" % i):
			campo.davi._tocar(Kit.som("corrente"), -3, 1.0)
			Ruido.emitir(campo.davi.global_position, 9)
			_arrumar())
	correntes.append(n)
	l._modelo(g, "Caixote", Vector3(-0.9, 0.04, -1.0), Vector3(0, 0.2, 0))
	l._modelo(g, "Barril", Vector3(1.0, 0.04, -1.0))
	l._modelo(g, "Caixote", Vector3(0.05, 0.04, -1.05), Vector3(0, -0.15, 0), 0.9)
	l._luz(g, Vector3(0, 1.9, 0), Color(1, 0.72, 0.42), 0.7, 4.0)
	var c := l._ponto(g, Vector3(0.05, 0.85, -0.85), "Pegar os mantimentos", 0.0, 2.6)
	l._bloco(c, Vector3(0, -0.02, -0.15), Vector3(0.42, 0.16, 0.28), l._cor(Color(0.42, 0.40, 0.33)), false)
	l._bloco(c, Vector3(0, 0.065, -0.15), Vector3(0.18, 0.006, 0.24), l._cor(Color(0.76, 0.72, 0.60), 0.15), false)
	c.usado.connect(func() -> void:
		if not Missoes.pegar("dep_%d_c" % i):
			return
		for q: String in ["curativo", "sinalizador", "pedra", "pedra"]:
			Mochila.por(q)
		campo.davi._tocar(Kit.som("item"), -6, 1.0)
		campo.legenda.emit(NOTAS[i], 6.5)
		_arrumar())
	caixas.append(c)

# ---------- ela ----------

func _ouvir(pos: Vector3, alcance: float) -> void:
	if mae and passo() < 4 and alcance >= 13 and mae.distancia(pos) < alcance:
		medo = minf(1.0, medo + 0.35)

func _cabeca() -> Vector3:
	return mae.global_position + mae.frente() * 2.9 * ESCALA

func _soltar(n: Ponto) -> void:
	n.progresso = 0.0
	if not l.tem_alicate():
		campo.legenda.emit("O aço está esticado demais para soltar com a mão. Falta uma ferramenta.", 4.5)
		return
	if not desligada():
		campo.davi._tocar(Kit.som("choque"), -8, 1.2)
		campo.legenda.emit("A cerca ainda está ligada. A chave fica no posto, junto da torre caída.", 4.5)
		medo = minf(1.0, medo + 0.3)
		return
	n.ativo = false
	n.get_node("cabo").visible = false
	campo.davi._tocar(Kit.som("estalo"), 0, 0.7)
	mae.falar("bramido", 4)
	var i := l.cabos.find(n)
	create_tween().tween_property(_painel[i], "rotation:x", 1.46, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	Missoes.avancar(MISSAO, passo())
	campo.guardar()
	if Missoes.feita(MISSAO):
		_cena("ergue")
		campo._tregua = maxf(campo._tregua, 60.0)
	else:
		campo.cacada_do_sangue()

func _cena(c: String) -> void:
	cena = c
	_t = 0.0

func vigiar(dt: float, p: Vector3) -> void:
	var d := Vector2(p.x, p.z).distance_to(Mundo.GIGANTE)
	var viva := not desligada() and d < 60
	if viva != _zumbido.playing:
		if viva:
			_zumbido.play()
		else:
			_zumbido.stop()
	_faisca.light_energy = (3.0 if randf() < 0.06 else maxf(0.0, _faisca.light_energy - dt * 14.0)) if viva else 0.0
	if not mae or not mae.visible:
		return
	_t += dt
	if cena != "":
		_despedida(dt, p)
		return
	_calma += dt
	mae.anim.seek(mae.anim.get_animation("Baixar").length * (0.5 - 0.16 * smoothstep(0.35, 1.0, medo) + 0.03 * sin(_calma * (1.3 + 2.0 * medo))), true) if not _batendo() else null
	if d > 80:
		return
	_gemido -= dt
	if _gemido < 0:
		_gemido = 15.0
		mae.falar("canto_gigante", 5)
		Missoes.achar(MISSAO)
	if d < 13:
		Missoes.achar(MISSAO)
	if d < 13 and Missoes.avancar(MISSAO, 0):
		campo.legenda.emit("Uma cerca de aço caiu sobre ela. O filhote não sai do lado.", 5.0)
	for c in l.cabos:
		c.ativo = passo() >= 1 and c.get_node("cabo").visible
	_sentir(dt, p)
	_do_filhote(dt, p)

func _batendo() -> bool:
	return mae.anim.current_animation == "Golpe"

## O medo sobe com quem vem de pe, corre ou para na frente dela. Agachado e quieto, passa.
func _sentir(dt: float, p: Vector3) -> void:
	_golpe -= dt
	_berro -= dt
	var davi: Davi = campo.davi
	var d := mae.distancia(p)
	var ganho := -0.16
	if d < 10 and not davi.morto and not campo.bando.ativo:
		var rumo := ((p - mae.global_position) * Vector3(1, 0, 1)).normalized()
		if davi.mov.correndo_de_fato():
			ganho = 0.8
		elif davi.mov.agachado:
			ganho = -0.10 if davi.mov.velocidade() > 0.3 else -0.24
		else:
			ganho = lerpf(0.30, 0.08, clampf((d - 5.0) / 5.0, 0, 1))
		if mae.frente().dot(rumo) > 0.88 and d < 7.0 and not davi.mov.agachado:
			ganho += 0.2
	medo = clampf(medo + ganho * dt, 0.0, 1.0)
	if medo > 0.5 and not _bufou:
		_bufou = true
		mae.falar("bufo", 5)
		campo._dizer("medo_mae", "Ela está com medo de você. Agache-se e espere ela se acalmar.")
	elif medo < 0.25:
		_bufou = false
	if medo >= 1.0 and _golpe < 0:
		_golpe = 4.0
		medo = 0.55
		_chifrada(p)

func _chifrada(p: Vector3) -> void:
	mae.falar("brado", 7)
	mae.anim.speed_scale = 1.0
	mae.anim.play("Golpe", 0.1)
	campo.davi.cam.tremor = maxf(campo.davi.cam.tremor, 0.7)
	await campo._esperar(0.45)
	if not is_inside_tree() or cena != "" or Missoes.feita(MISSAO):
		return
	var q: Vector3 = campo.davi.global_position
	if not Nivel.paz() and not campo.davi.morto and (Vector2(q.x, q.z).distance_to(Vector2(_cabeca().x, _cabeca().z)) < 3.4 or mae.distancia(q) < 3.6):
		campo.davi.ferir(Nivel.dano(1), mae.global_position, REGRA)
	await campo._esperar(maxf(0.1, mae.anim.get_animation("Golpe").length - 0.5))
	if not is_inside_tree() or cena != "":
		return
	_deitar()
	if _berro < 0 and passo() in [2, 3] and not Nivel.paz():      # o berro tambem chama quem esta por perto
		_berro = 60.0
		campo.cacada_do_sangue()

## Ele se esconde atras da mae. Quem fica agachado e quieto recebe uma visita.
func _do_filhote(dt: float, p: Vector3) -> void:
	_pio -= dt
	if _pio < 0:
		_pio = randf_range(9, 16)
		filhote.falar("canto_filhote", -2)
	_anda -= dt
	if _anda > 0 or filhote.ocupado:
		return
	_anda = 1.2
	var m := mae.global_position
	var rumo := ((p - m) * Vector3(1, 0, 1)).normalized()
	var d := mae.distancia(p)
	var davi: Davi = campo.davi
	if d > 16 or campo.bando.ativo:
		if filhote.distancia(m) > 4.2:
			filhote.ir(m + mae.basis.x.normalized() * 3.2, 1.6)
		elif randf() < 0.3:
			filhote.agir("Baixar")
	elif davi.mov.agachado and davi.mov.velocidade() < 0.3 and medo < 0.2:
		if filhote.distancia(p) > 2.3:
			filhote.ir(p + (filhote.global_position - p).normalized() * 1.9, 0.7)
		else:
			filhote.parar()
			_virar(filhote, p, 0.9)
			if randf() < 0.5:
				filhote.agir("Baixar", "canto_filhote", -8)
			campo._dizer("filhote_perto", "O filhote veio cheirar a sua mão.")
	else:
		var lado := rumo.cross(Vector3.UP)
		if (filhote.global_position - m).dot(rumo) > -1.0:     # da a volta por tras dela
			filhote.ir(m - rumo * 3.0 + lado * (1.6 if (filhote.global_position - m).dot(lado) > 0 else -1.6), 2.2)

func _virar(v: Vulto, p: Vector3, passo_y: float) -> void:
	v.rotation.y = rotate_toward(v.rotation.y, atan2(v.global_position.x - p.x, v.global_position.z - p.z), passo_y)

# ---------- a despedida ----------

func _clarear() -> void:
	if _nevoa >= 0:
		campo._amb.fog_density = _nevoa
		_nevoa = -1.0

func _despedida(dt: float, p: Vector3) -> void:
	match cena:
		"ergue":
			if _t > 1.6 and not _musica.playing:
				mae.anim.speed_scale = 0.6
				_musica.play()
				campo.legenda.emit("Ela está de pé.", 4.0)
			if _t > 1.7 + mae.anim.get_animation("Baixar").length:
				mae.anim.speed_scale = 1.0
				mae.ocupado = false
				mae.solido(false)
				mae.desviar = campo.desviar
				_cena("vem")
		"vem":                                       # devagar, ate parar diante do jogador
			var rumo := ((p - mae.global_position) * Vector3(1, 0, 1)).normalized()
			if mae.distancia(p) > 6.2 and _t < 16.0:
				mae.ir(p - rumo * 5.6, 0.95)
			else:
				mae.parar()
				_virar(mae, p, dt * 0.8)
				if mae.frente().dot(rumo) > 0.96 or _t > 20.0:
					_cena("olha")
					mae.solido(true)
					mae.agir("Baixar", "bufo", -4)
			_segue(p)
		"olha":
			filhote.parar()
			_virar(filhote, p, dt * 1.5)
			if _t > 6.5 and not mae.ocupado:
				_cena("vai")
				_nevoa = campo._amb.fog_density
				create_tween().tween_property(campo._amb, "fog_density", _nevoa * 3.2, 14.0)
				campo.legenda.emit("O alicate fica com você. Ele abre as correntes dos depósitos da floresta.", 6.0)
		"vai":
			mae.solido(false)
			if mae.destino == Vector3.INF and _t < 40:
				mae.ir(_onde(Vector2(34, 10 if p.z < mae.global_position.z else -8)), 1.35)
			_segue(p)
			if mae.distancia(p) > 46 or _t > 34:
				_sumir()
				cena = ""
				var volta := create_tween()
				var de := _nevoa
				_nevoa = -1.0
				volta.tween_property(campo._amb, "fog_density", de, 10.0)
				create_tween().tween_property(_musica, "volume_db", -40.0, 9.0)

func _segue(_p: Vector3) -> void:
	var q := mae.global_position - mae.frente() * 1.0 + mae.basis.x.normalized() * 3.0
	if filhote.distancia(q) > 1.4:
		filhote.ocupado = false
		filhote.ir(q, 1.9 if filhote.distancia(q) > 4 else 1.35)
