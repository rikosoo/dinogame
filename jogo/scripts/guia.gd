class_name Guia
extends Node3D
## Missao 3, A Moca da Mata. Panos vermelhos levam a um laco; Iara solta Davi e o guia no escuro.
## Um estalo de lingua: pare. Dois: ande. Luz, pressa e barulho enchem a suspeita, e o bando vem.

enum {ANDA, PARE, SONO, CACADA}
const PANOS := [Vector2(-3.5, -79.5), Vector2(-9, -77.5), Vector2(-19, -80), Vector2(-28.5, -77)]
const ROTA := [Vector2(-38, -76.5), Vector2(-46, -72), Vector2(-54, -63), Vector2(-62, -55), Vector2(-70, -54), Vector2(-79, -58), Vector2(-81, -67), Vector2(-73, -75), Vector2(-65.5, -78)]
const P_PARE := 2               # aqui ela manda parar
const P_SONO := 3               # daqui ate P_FIM eles dormem ao lado
const P_FIM := 6
const DORMEM := [Vector2(-67, -50.2), Vector2(-74.2, -51.6), Vector2(-73.0, -59.5)]
const LONGE := 9.0              # ela espera quem fica para tras

var l: Lugares
var campo: Node3D
var iara: Vulto
var isca: Ponto
var conversa: Ponto
var desenho: Ponto
var descida: Ponto
var dorminhocos: Array[Vulto] = []
var passante: Vulto
var estado := ANDA
var i := 0                      # proximo ponto da rota
var salvo := 0                  # de onde recomeca quem morre
var suspeita := 0.0
var alarmes := 0
var em_cena := false
var _t := 0.0
var _t_estado := 0.0
var _t_fala := 0.0
var _pendurado: Camera3D
var _pe := Vector3.ZERO
var _corda: MeshInstance3D
var _fogo: OmniLight3D
var _voz: AudioStreamPlayer3D
var _disse_luz := 0.0
var _passou := false            # o Deinonychus ja cruzou
var _vez_dele := 0              # vem, fareja, vai embora
var _cena := 0

# ---------- montagem ----------

static func ate_rota(p: Vector2) -> float:
	var m := 99.0
	for k in ROTA.size() - 1:
		m = minf(m, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ROTA[k], ROTA[k + 1])))
	return m

static func ate_panos(p: Vector2) -> float:
	var m := 99.0
	for k in PANOS.size():
		var b: Vector2 = PANOS[k + 1] if k < PANOS.size() - 1 else Mundo.LACO
		m = minf(m, p.distance_to(Geometry2D.get_closest_point_to_segment(p, PANOS[k], b)))
	return m

## Onde nao nasce arvore nem pedra: o laco, o caminho dela, o ninho deles e o abrigo.
static func limpo(p: Vector2) -> bool:
	return p.distance_to(Mundo.LACO) < 4.5 or p.distance_to(Mundo.REFUGIO) < 7.5 or ate_rota(p) < 1.7 or ate_panos(p) < 1.8 or DORMEM.any(func(q: Vector2) -> bool: return p.distance_to(q) < 2.6)

func _chao(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, campo.altura(q.x, q.y) + y, q.y)

func montar() -> void:
	campo = l.campo
	for k in PANOS.size():
		_pano(PANOS[k], k)
	_laco()
	_refugio()
	iara = campo._novo("iara", _chao(ROTA[0]), 1.0)
	iara.remove_from_group("animais")
	iara.desviar = campo.desviar
	iara.corpo = 0.3
	_voz = Kit.fonte3d(iara, 40, 6)
	_voz.position.y = 1.5
	l._luz(iara, Vector3(0, 1.9, -0.5), Color(0.75, 0.85, 1.0), 0.35, 3.0)
	for k in DORMEM.size():
		var d: Vulto = campo._novo("deinonychus", _chao(DORMEM[k]), 1.3)
		d.rotation.y = k * 2.2
		d.position.y -= 0.72                     # deitado, com as patas dobradas embaixo do corpo
		d.rotation.z = 0.10 * (k - 1)
		d.set_physics_process(false)
		d.anim.speed_scale = 0.35
		dorminhocos.append(d)
		for a in 4:                              # a cama de folhas
			var s := Kit.modelo("samambaia")
			s.scale = Vector3.ONE * 0.8
			s.position = _chao(DORMEM[k] + Vector2.RIGHT.rotated(a * 1.6 + k) * 1.35)
			s.rotation.y = a * 2.0
			add_child(s)
	passante = campo._novo("deinonychus", _chao(Vector2(-70, -66)), 1.3)
	passante.desviar = campo.desviar
	passante.corpo = 0.4
	Ruido.ouvido.connect(_ouvir)
	repor()

func _pano(q: Vector2, k: int) -> void:
	var g := l._grupo(q, k * 0.9)
	l._bloco(g, Vector3(0, 0.95, 0), Vector3(0.11, 2.1, 0.11), Sala.velho("madeira"), true, Vector3(0.05, 0, 0.06))
	l._bloco(g, Vector3(0.02, 1.62, 0), Vector3(0.17, 0.15, 0.17), Kit.material("iara_pano"), false, Vector3(0, 0.4, 0.1))
	l._bloco(g, Vector3(0.13, 1.36, 0.05), Vector3(0.09, 0.52, 0.02), Kit.material("iara_pano"), false, Vector3(0.12, 0.5, 0.16))
	l._luz(g, Vector3(0.5, 1.7, 0.5), Color(1, 0.45, 0.35), 0.9, 3.5)

func _laco() -> void:
	var g := l._grupo(Mundo.LACO)
	for x: float in [-1.5, 1.5]:                  # a forquilha que segura a corda
		l._bloco(g, Vector3(x, 2.0, -0.7), Vector3(0.18, 4.6, 0.18), Sala.velho("madeira"), true, Vector3(0, 0, -x * 0.06))
	l._bloco(g, Vector3(0, 4.05, -0.7), Vector3(3.6, 0.16, 0.16), Sala.velho("madeira"), false)
	_corda = l._bloco(g, Vector3(0, 2.05, -0.7), Vector3(0.025, 4.0, 0.025), Sala.velho("madeira"), false)
	isca = l._ponto(g, Vector3(0, 0.25, 0), "Segure para abrir a mochila", 0.8, 1.9)
	l._bloco(isca, Vector3(0, 0.0, 0), Vector3(0.42, 0.5, 0.28), Kit.material("davi_mochila"), false, Vector3(-0.5, 0.4, 0.1))
	l._bloco(isca, Vector3(0.02, 0.12, 0.13), Vector3(0.3, 0.2, 0.1), Kit.material("davi_couro"), false, Vector3(-0.5, 0.4, 0.1))
	l._luz(isca, Vector3(0, 0.9, 0.4), Color(1, 0.72, 0.38), 0.8, 3.0)
	isca.usado.connect(_prender)

func _refugio() -> void:
	var g := l._grupo(Mundo.REFUGIO)
	var mad := Sala.velho("madeira")
	var couro := Kit.material("iara_manto")
	# meia-agua de galhos e couro, aberta para o fogo
	for x: float in [-2.1, -0.7, 0.7, 2.1]:
		l._bloco(g, Vector3(x, 1.05, -2.4), Vector3(0.1, 0.1, 3.5), mad, false, Vector3(-0.72, 0, 0.02 * x))
	l._bloco(g, Vector3(0, 1.12, -2.45), Vector3(4.5, 0.05, 3.3), couro, true, Vector3(-0.72, 0, 0))
	for x: float in [-2.1, 2.1]:
		l._bloco(g, Vector3(x, 1.05, -1.1), Vector3(0.12, 2.3, 0.12), mad)
	l._bloco(g, Vector3(0, 2.15, -1.12), Vector3(4.6, 0.11, 0.11), mad, false)
	for k in 9:                                    # folhas por cima
		var s := Kit.modelo("samambaia")
		s.scale = Vector3.ONE * 0.9
		s.position = Vector3(-2.0 + k * 0.5, 1.75 - (k % 3) * 0.6, -1.75 - (k % 3) * 0.72)
		s.rotation.y = k * 1.7
		g.add_child(s)
	l._bloco(g, Vector3(-1.1, 0.10, -2.1), Vector3(1.7, 0.14, 0.8), couro, false)
	l._modelo(g, "Caixote", Vector3(1.5, 0, -1.9), Vector3(0, 0.25, 0), 0.8)
	for k in 5:                                    # panos e ossos pendurados
		l._bloco(g, Vector3(-1.8 + k * 0.85, 1.86, -1.08), Vector3(0.05, 0.4 + 0.12 * (k % 2), 0.02), Kit.material("iara_pano" if k % 2 == 0 else "osso"), false, Vector3(0, 0.3 * k, 0.05))
	var f := Vector3(0, 0, 1.0)
	for k in 7:
		var a := TAU * k / 7
		l._bola(g, f + Vector3(cos(a) * 0.45, 0.06, sin(a) * 0.45), 0.13, Sala.velho("concreto"), 0.75)
	for k in 3:
		l._roda(g, f + Vector3(0, 0.11, 0), 0.045, 0.62, Sala.velho("escuro")).rotation = Vector3(PI / 2 - 0.2, k * 1.05, 0)
	for k in 5:
		l._bola(g, f + Vector3(sin(k * 2.4) * 0.13, 0.12, cos(k * 2.4) * 0.13), 0.05, l._cor(Color(1, 0.35, 0.08), 5.0))
	_fogo = l._luz(g, f + Vector3(0, 0.7, 0), Color(1, 0.55, 0.22), 2.2, 9.0, true)
	desenho = l._ponto(g, Vector3(1.5, 0.75, -1.75), "Olhar o desenho", 0.0, 1.9)
	l._bloco(desenho, Vector3(0, 0.0, 0), Vector3(0.30, 0.01, 0.22), l._cor(Color(0.72, 0.66, 0.50), 0.10), false, Vector3(0.1, 0.3, 0))
	desenho.usado.connect(_ver_desenho)
	descida = l._ponto(g, Vector3(3.4, 1.0, -4.6), "Segure para descer ao vale", 1.2, 2.4)
	l._bloco(descida, Vector3(0, -0.1, 0), Vector3(0.11, 2.1, 0.11), mad)
	l._bloco(descida, Vector3(0.02, 0.62, 0), Vector3(0.17, 0.15, 0.17), Kit.material("iara_pano"), false)
	l._luz(descida, Vector3(0, 1.1, 0.5), Color(1, 0.45, 0.35), 1.0, 4.0)
	descida.usado.connect(_descer)
	conversa = l._ponto(g, Vector3(-1.2, 0.8, 0.9), "Falar com a moça", 0.0, 2.6)
	conversa.usado.connect(_conversar)

# ---------- andamento ----------

func comecar() -> void:
	if Missoes.achada("iara"):
		return
	Missoes.achar("iara")
	repor()
	campo.abrigar(Vector2(campo.torre.x - 2.0, campo.torre.z + 4.0))
	campo.legenda.emit("Um pano vermelho, amarrado há pouco tempo. Alguém passou aqui.", 6.0)

func guiando() -> bool:
	return Missoes.passo["iara"] == 2

func onde() -> Vector2:
	return Vector2(iara.global_position.x, iara.global_position.z)

func _lugar_dela() -> Vector2:
	return Mundo.REFUGIO + Vector2(-1.2, 0.9)

## Acerta tudo com o passo atual: ao montar, ao continuar e ao renascer.
func repor(de := -1) -> void:
	if de >= 0:
		salvo = de
	var p: int = Missoes.passo["iara"]
	_soltar_camera()
	suspeita = 0.0
	estado = ANDA
	_t_estado = 0.0
	_passou = salvo > P_PARE
	_vez_dele = 0
	passante._acao += 1
	passante.ocupado = false
	i = salvo
	passante.visible = false
	passante.parar()
	_ninho(p < 3 and salvo < P_FIM)
	iara._acao += 1
	iara.ocupado = false
	iara.parar()
	iara.visible = p >= 2
	isca.ativo = p in [0, 1]
	isca.visible = p in [0, 1]
	_corda.visible = p in [0, 1]
	conversa.ativo = p == 3
	desenho.ativo = p >= 3
	descida.ativo = p >= 4
	if p >= 3:
		iara.colocar(_chao(_lugar_dela()), _chao(Mundo.REFUGIO + Vector2(0, 1.6)))
		_posar("Sentada")
	else:
		iara.colocar(_chao(ROTA[i]), _chao(ROTA[mini(i + 1, ROTA.size() - 1)]))
		_posar("")

func _ninho(dormindo: bool) -> void:
	for d in dorminhocos:
		d.visible = dormindo

## Troca a animacao de base dela; "" volta a de quem anda em pe.
func _posar(n: String) -> void:
	iara.passo = n

func _fala(som: String, texto: String, s := 4.0) -> void:
	_t_fala = s
	_voz.stream = Kit.som("iara_" + som)
	_voz.play()
	campo.legenda.emit(texto, s)

func _estalo(n: int) -> void:
	_voz.stream = Kit.som("estalo%d" % n)
	_voz.play()

# ---------- o laco ----------

func _prender() -> void:
	if em_cena or Missoes.passo["iara"] > 1:
		return
	Missoes.avancar("iara", 0)
	em_cena = true
	_cena += 1
	var esta := _cena
	var davi: Davi = campo.davi
	davi.controle = false
	davi._facho.visible = false
	campo._tregua = 60.0
	isca.ativo = false
	isca.visible = false
	davi._tocar(Kit.som("corda"), 0, 1)
	_pe = _chao(Mundo.LACO)
	_pendurado = Camera3D.new()
	_pendurado.fov = 72
	_pendurado.far = 1500
	_pendurado.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_pendurado)
	_t = 0.0
	_balancar(0.0)
	_pendurado.make_current()
	campo.cinema.emit(true)
	iara.visible = true
	iara.colocar(_chao(Mundo.LACO + Vector2(-9, 8)), _pe)
	campo.legenda.emit("Um laço. A mochila era a isca.", 4.0)
	await campo._esperar(4.0)
	if esta != _cena:
		return
	campo.davi._tocar(Kit.som("assobio"), -9, 1)
	iara.ir(_chao(Mundo.LACO + Vector2(-0.6, 2.3)), 1.5)
	await campo._esperar(5.5)
	for f: Array in [["grita", "MOÇA — Não grita. Eles estão perto.", 3.5], ["quem", "MOÇA — Quem é você?", 2.6]]:
		if esta != _cena:
			return
		_fala(f[0], f[1], f[2])
		await campo._esperar(f[2] + 0.3)
	campo.legenda.emit("DAVI — Davi. Davi Moura. Estou procurando a minha irmã. Lia.", 4.5)
	await campo._esperar(6.6)                       # ela demora a responder
	if esta != _cena:
		return
	_fala("nome", "MOÇA — ...Não conheço esse nome.", 3.6)
	await campo._esperar(3.9)
	if esta != _cena:
		return
	_fala("solto", "MOÇA — Vou soltar você. Sem luz. Faz o que eu fizer.", 4.2)
	await campo._esperar(4.4)
	if esta != _cena:
		return
	iara.agir("Chamar")
	davi._tocar(Kit.som("corda"), -4, 1.4)
	await campo._esperar(0.8)
	if esta != _cena:
		return
	davi.global_position = _chao(Mundo.LACO, 0.05)
	davi.reset_physics_interpolation()
	davi.cam.yaw = atan2(-(iara.global_position.x - davi.global_position.x), -(iara.global_position.z - davi.global_position.z))
	davi.cam.pitch = 0.1
	_soltar_camera()
	davi.cam.golpe(Vector3.RIGHT)
	davi._tocar(Kit.som("impacto"), -6, 0.8)
	davi.controle = true
	Missoes.avancar("iara", 1)
	salvo = 0
	i = 0
	_corda.visible = false
	campo.abrigar(Mundo.LACO)
	_fala("regra", "MOÇA — Um estalo: pare. Dois: ande. Sem correr.", 5.0)

func _soltar_camera() -> void:
	if _pendurado:
		campo.davi.cam.make_current()
		_pendurado.queue_free()
		_pendurado = null
		campo.cinema.emit(false)
	em_cena = false
	_cena += 1

## De cabeca para baixo, balancando na corda.
func _balancar(_dt: float) -> void:
	var k := exp(-_t * 0.10)
	var a := sin(_t * 1.75) * 0.22 * k
	var giro := sin(_t * 0.55) * 0.55 * k
	var p := _pe + Vector3(sin(a) * 2.4, 1.45 + (1.0 - cos(a)) * 2.4 - 1.1 * exp(-_t * 5.0), -0.7)
	var ate := iara.global_position + Vector3.UP * 1.35 - p
	var yaw := atan2(-ate.x, -ate.z) + giro * (0.35 if _t > 9 else 1.0)
	_pendurado.global_transform = Transform3D(Basis.from_euler(Vector3(-0.06, yaw, PI + a)), p)

func _process(dt: float) -> void:
	_t += dt
	if _pendurado:
		_balancar(dt)
	if _fogo:
		_fogo.light_energy = 2.0 + 0.4 * sin(_t * 9.0) + 0.25 * sin(_t * 23.0)

# ---------- atras dela ----------

func vigiar(dt: float, p: Vector3) -> void:
	var m: int = Missoes.passo["iara"]
	if m < 0 or em_cena:
		return
	if m == 0 and Vector2(p.x, p.z).distance_to(Mundo.LACO) < 13:
		Missoes.avancar("iara", 0)
	if m != 2:
		return
	Missoes.onde_guia = onde()
	_t_estado += dt
	_t_fala -= dt
	_disse_luz -= dt
	campo._rapt_prox = maxf(campo._rapt_prox, 6.0)       # so os desta cena
	if estado == CACADA:
		_esperar_a_cacada()
		return
	_suspeitar(dt, p)
	if suspeita >= 1.0:
		_alarme()
		return
	var d := iara.distancia(p)
	_andar_como()
	match estado:
		ANDA, SONO:
			if iara.ocupado:
				return
			if i >= ROTA.size():
				_chegar(d)
				return
			var alvo := _chao(ROTA[i])
			if iara.distancia(alvo) < 0.9:
				_no_ponto(d)
			elif d > LONGE:                          # espera, e chama de vez em quando
				iara.parar()
				_olhar(p, dt)
				if _t_estado > 7.0 and d < 30:
					_t_estado = 0.0
					iara.agir("Chamar")
					_estalo(2)
			else:
				iara.ir(alvo, 1.05 if estado == SONO else 1.75)
		PARE:
			_parada(dt, p)

func _andar_como() -> void:
	var anda := iara.destino != Vector3.INF
	if estado == SONO:
		iara.passo = "AgachadoAndar" if anda else "AgachadoParado"
	else:
		iara.passo = ""

func _olhar(p: Vector3, dt: float) -> void:
	iara.rotation.y = rotate_toward(iara.rotation.y, atan2(iara.global_position.x - p.x, iara.global_position.z - p.z), dt * 4.0)

func _no_ponto(d: float) -> void:
	if i == P_PARE and not _passou:
		if d > 6.0:                                  # so manda parar com ele por perto
			iara.parar()
			_olhar(campo.davi.global_position, 0.02)
			return
		iara.parar()
		estado = PARE
		_t_estado = 0.0
		_estalo(1)
		iara.agir("Pare")
		campo.legenda.emit("Um estalo. Fique parado, sem luz.", 4.0)
		return
	if i == P_SONO:
		salvo = P_SONO
		if dorminhocos[0].visible:
			estado = SONO
			campo.abrigar(ROTA[P_SONO])
			_fala("dormem", "MOÇA — Estão dormindo. Abaixa, e não corre.", 4.5)
	elif i == P_FIM and estado == SONO:
		estado = ANDA
		salvo = P_FIM
		campo.abrigar(ROTA[P_FIM])
		_fala("bom", "MOÇA — Você aprende rápido.", 3.0)
	i += 1
	_t_estado = 0.0

## Um deles cruza o caminho, farejando. Quem se mexe e visto.
func _parada(dt: float, p: Vector3) -> void:
	var fareja := _chao(Vector2(-60.5, -57.5))
	match _vez_dele:
		0:
			if _t_estado > 1.6:
				_vez_dele = 1
				passante.colocar(_chao(Vector2(-69, -68)), fareja)
				passante.visible = true
				passante.falar("assobio", 9)
				passante.ir(fareja, 2.4)
		1:
			if passante.destino == Vector3.INF:
				_vez_dele = 2
				passante.agir("Alerta", "rosnado", -4)
		2:
			if not passante.ocupado:
				_vez_dele = 3
				passante.ir(_chao(Vector2(-44, -46)), 3.2)
		3:
			if passante.destino == Vector3.INF:
				passante.visible = false
				_passou = true
	if _passou:
		_estalo(2)
		iara._acao += 1
		iara.agir("Chamar")
		campo.legenda.emit("Dois estalos. Ande.", 3.0)
		estado = ANDA
		i += 1
		_t_estado = 0.0
		return
	if not iara.ocupado:
		iara.agir("Pare")
	_olhar(passante.global_position if passante.visible else p, dt)

## O que os acorda: luz, pressa e quem anda em pe ao lado do ninho.
func _suspeitar(dt: float, p: Vector3) -> void:
	var davi: Davi = campo.davi
	var v := davi.mov.velocidade()
	var ganho := -0.12
	var motivo := ""
	if davi.lanterna():
		ganho = 0.55 if estado != ANDA else 0.16
		motivo = "luz"
	elif estado == PARE and _t_estado > 1.4 and v > 0.35:
		ganho = 0.60
		motivo = "quieto"
	elif estado == SONO:
		var d := 99.0
		for s in dorminhocos:
			d = minf(d, s.distancia(p))
		if d < 9 and v > 0.35 and not davi.mov.agachado:
			ganho = lerpf(0.55, 0.16, d / 9.0)
			motivo = "abaixa"
		elif d < 1.4:
			ganho = 0.8
	suspeita = clampf(suspeita + ganho * dt, 0.0, 1.0)
	if motivo != "" and _disse_luz < 0 and suspeita > 0.10:
		_disse_luz = 4.5
		match motivo:
			"luz": _fala("luz", "MOÇA — A luz! Apaga.", 2.5)
			"quieto": _fala("quieto", "MOÇA — Não se mexe.", 2.5)
			"abaixa": _fala("abaixa", "MOÇA — Abaixa. Devagar.", 2.5)

## Correr perto deles nao tem perdao; longe, so assusta.
func _ouvir(pos: Vector3, alcance: float) -> void:
	if not guiando() or em_cena or estado == CACADA or alcance < 13 or iara.distancia(pos) > 40:
		return
	suspeita = minf(1.0, suspeita + (0.4 if estado in [PARE, SONO] else 0.07))

func _alarme() -> void:
	alarmes += 1
	_t_estado = 0.0
	suspeita = 0.0
	if estado == PARE:
		_passou = true
	estado = CACADA
	passante.visible = false
	_ninho(false)                                   # os que dormiam sao os que atacam
	iara._acao += 1
	iara.ocupado = false
	iara.passo = "AgachadoParado"
	iara.parar()
	_fala("costas", "MOÇA — Não dê as costas para eles!", 4.0)
	campo.cacada_fora("iara", "Eles acordaram. Encare-os com a luz até que desistam.")

func _esperar_a_cacada() -> void:
	iara.passo = "AgachadoParado"
	if campo.bando.ativo or _t_estado < 3:
		return
	estado = ANDA
	i = maxi(i, P_PARE + 1)
	_t_estado = 0.0
	suspeita = 0.0
	_fala("volta", "MOÇA — Vem. Antes que voltem.", 3.0)

func _chegar(d: float) -> void:
	var lugar := _chao(_lugar_dela())
	if iara.distancia(lugar) > 0.9:
		iara.ir(lugar, 1.75)
		return
	iara.parar()
	if d > 8:
		return
	Missoes.avancar("iara", 2)
	campo.abrigar(Mundo.REFUGIO + Vector2(1.2, 2.6))
	repor()
	_fala("senta", "MOÇA — Aqui eles não sobem. Senta.", 4.0)

# ---------- o abrigo ----------

func _ver_desenho() -> void:
	campo.davi._tocar(Kit.som("pagina"), -4, 1)
	if not campo.mostrar({"tipo": "desenho", "titulo": "Para Iara. L.", "tex": "desenho_casa", "verso": "Uma menina e uma mulher de cabelo grisalho, de mãos dadas.\nEmbaixo, a lápis: “Para Iara. L.”"}):
		campo.legenda.emit("Uma menina e uma mulher de cabelo grisalho, de mãos dadas.\nEmbaixo, a lápis: “Para Iara. L.”", 6.0)
	if Missoes.passo["iara"] >= 4 or em_cena or has_meta("larga"):
		return
	set_meta("larga", true)
	await campo._esperar(6.2)
	if not em_cena:
		_fala("larga", "MOÇA — Larga isso. Não é seu.", 3.5)

func _conversar() -> void:
	if em_cena or Missoes.passo["iara"] != 3:
		return
	em_cena = true
	_cena += 1
	var esta := _cena
	conversa.ativo = false
	var falas := [
			["iara", "IARA — Meu nome é Iara. Nasci aqui. Tem mais gente, do outro lado do vale.", 5.6],
			["", "DAVI — Aqui? Disseram que ninguém tinha sobrevivido.", 4.2],
			["radio", "IARA — Você veio pela voz do rádio, não foi? Todos vêm.", 4.8],
			["voltou", "IARA — Quem vai atrás dela não volta.", 3.8],
			["", "DAVI — É a minha irmã. Você ficou diferente quando eu disse o nome dela.", 5.0],
			["rio", "IARA — De manhã, siga o rio. Procure o Tomé. E não fale dessa voz para ninguém.", 6.0],
			["leva", "IARA — Leva isto. E lembra: eles respeitam quem encara.", 4.6]]
	if Licoes.quantos() > 0:                        # ele trouxe os desenhos
		falas.insert(1, ["desenhos", "IARA — Esses desenhos são meus. Eu tinha nove anos.", 4.2])
		falas.insert(2, ["", "DAVI — Quem ensinou você?", 2.4])
		falas.insert(3, ["", "Ela olha para o fogo e não responde.", 3.0])
	for f: Array in falas:
		if esta != _cena:
			return
		if f[0] == "":
			campo.legenda.emit(f[1], f[2])
		else:
			_fala(f[0], f[1], f[2])
		await campo._esperar(f[2] + 0.4)
	if esta != _cena:
		return
	em_cena = false
	if not Missoes.avancar("iara", 3):
		return
	Mochila.por("sinalizador", 1)
	Mochila.por("curativo", 1)
	campo.davi._tocar(Kit.som("item"), -6, 1)
	Caderno.observar("deinonychus", 0.35)
	descida.ativo = true
	campo.guardar()

func _descer() -> void:
	if em_cena or Missoes.passo["iara"] < 4:
		return
	em_cena = true
	Missoes.avancar("iara", 4)
	campo.eventos["fim"] = true
	campo.terminou.emit()
