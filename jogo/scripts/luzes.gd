class_name Luzes
extends Bairro
## Secundaria Nao Apague as Luzes: o subsolo da estacao de escuta, de onde sai a voz da frequencia 17.
## Dois Deinonychus moram nas salas escuras e nao entram na luz, mas o gerador so acende duas salas por vez.
## A transmissao era uma gravacao de anos atras. Ao desliga-la, tudo apaga, e alguem responde ao vivo.

const MISSAO := "luzes"
const ALCAPAO := Vector2(190.5, -11.5)           # na Floresta, atras da estacao
const LADO := 5.0                                # meia sala
const ALT := 3.6
enum {CENTRO, DORMITORIO, ARQUIVO, TRANSMISSOR, LABORATORIO, REFEITORIO, ENTRADA}
const SALAS: Array[Vector2] = [Vector2(0, -5), Vector2(-10, -5), Vector2(-10, -15), Vector2(0, -15), Vector2(10, -15), Vector2(10, -5), Vector2(0, 4)]
## [sala, sala, porta]
const PORTAS := [[CENTRO, DORMITORIO, Vector2(-5, -5)], [DORMITORIO, ARQUIVO, Vector2(-10, -10)], [ARQUIVO, TRANSMISSOR, Vector2(-5, -15)], [TRANSMISSOR, LABORATORIO, Vector2(5, -15)],
	[LABORATORIO, REFEITORIO, Vector2(10, -10)], [REFEITORIO, CENTRO, Vector2(5, -5)], [ENTRADA, CENTRO, Vector2(0, 0)], [CENTRO, TRANSMISSOR, Vector2(0, -10)]]
const NOMES := {DORMITORIO: "DORMITÓRIO", ARQUIVO: "ARQUIVO", LABORATORIO: "LABORATÓRIO", REFEITORIO: "REFEITÓRIO", TRANSMISSOR: "TRANSMISSOR"}
const REGRA := "Eles não entram na luz.\nNo escuro, ande agachado e use o barulho para mandá-los para outra sala."
enum {RONDA, OUVIR, CACA, FOGE}

var chaves := {}                                 # sala -> interruptor
var fitas: Array[Ponto] = []
var teclados: Array[Ponto] = []
var desligar: Ponto
var falantes: Array[Ponto] = []
var saida: Ponto
var acesas: Array[int] = []                      # na ordem em que foram ligadas
var apagou := false                              # a transmissao foi desligada
var bichos: Array[Vulto] = []
var _lamp := {}
var _tubo := {}
var _folhas: Array = []                          # as portas do transmissor
var _rolos: Array[Node3D] = []
var _voz: AudioStreamPlayer
var _alto: Array[AudioStreamPlayer3D] = []
var _loop: AudioStreamPlayer3D
var _coracao: AudioStreamPlayer
var _bate := 0.0
var _vem := 0.0                                  # quanto falta para eles virem ver
var _vermelha: OmniLight3D

func piso(_p: Vector3) -> Array:
	return ["Concreto", 1.0]

func sala(p: Vector3) -> int:
	for i in SALAS.size():
		if absf(p.x - SALAS[i].x) <= (LADO if i != ENTRADA else 4.0) and absf(p.z - SALAS[i].y) <= (LADO if i != ENTRADA else 4.0):
			return i
	return ENTRADA if p.z > 0 else CENTRO

func clara(i: int) -> bool:
	return i == ENTRADA or i in acesas or not apagou and i in [CENTRO, TRANSMISSOR]

func aberta(k: int) -> bool:                     # a porta k deixa passar
	if k in [2, 3]:
		return passo() >= 3
	return k != 7 or apagou

func passo() -> int:
	return Missoes.passo[MISSAO]

func ouvidas() -> int:
	return range(3).filter(func(i: int) -> bool: return Missoes.tem("luz_fita_%d" % i)).size()

func _ready() -> void:
	numero = 24
	missao = MISSAO
	meia = 30.0
	z_sul = 24.0
	z_norte = -34.0
	seguro = Vector2(0, 5.0)
	_rng.seed = 17
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color.BLACK
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.30, 0.40, 0.44)
	_amb.ambient_light_energy = 0.55
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.fog_enabled = true
	_amb.fog_light_color = Color(0.012, 0.020, 0.022)
	_amb.fog_density = 0.02
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.6
	_amb.ssao_radius = 1.4
	_amb.ssao_intensity = 3.0
	_amb.adjustment_enabled = true
	_amb.adjustment_contrast = 1.06
	var w := WorldEnvironment.new()
	w.environment = _amb
	add_child(w)
	_malha_do_chao(Sala.velho("concreto"), func(_x: float, _z: float) -> Color: return Color.WHITE)
	_montar_pecas()
	_paredes()
	_mobilia()
	_transmissor()
	_criar_davi(seguro, 0)
	for i in 2:
		var b := _novo("deinonychus", _em(SALAS[[ARQUIVO, LABORATORIO][i]]), 1.0)
		b.remove_from_group("animais")
		b.corpo = 0.4
		b.giro = 5.0
		b.atingido.connect(func(_q: String) -> void: _foge(b))
		b.set_meta("sala", [ARQUIVO, LABORATORIO][i])
		bichos.append(b)
	_voz = Kit.fonte(self, "chiado", -4)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "gotas_loop", -20).play()
	Ruido.ouvido.connect(func(p: Vector3, a: float) -> void: _escutar(p, a, false))
	Ruido.distracao.connect(func(p: Vector3, a: float, _s: String) -> void: _escutar(p, a, true))
	Missoes.achar(MISSAO)
	Missoes.avancar(MISSAO, 0)
	Missoes.seguida = MISSAO
	repor()

## Nao e um lugar onde a partida recomeca: quem fecha o jogo volta para a mata, com o que ja descobriu.
func guardar() -> void:
	Mochila.guardar()

# ---------- o lugar ----------

func _paredes() -> void:
	var con := Sala.velho("concreto")
	var azu := Sala.velho("reboco")
	var p := func(a: Vector2, b: Vector2, vaos: Array) -> void: l._muro(l, a, b, ALT, con if a.x == b.x else azu, vaos)
	p.call(Vector2(-15, 0), Vector2(15, 0), [[15.0, 1.5, 0.0, 2.3]])
	p.call(Vector2(-15, -10), Vector2(15, -10), [[5.0, 1.6, 0.0, 2.4], [15.0, 1.8, 0.0, 2.5], [25.0, 1.6, 0.0, 2.4]])
	p.call(Vector2(-15, -20), Vector2(15, -20), [])
	for x: float in [-15.0, 15.0]:
		p.call(Vector2(x, -20), Vector2(x, 0), [])
	for x: float in [-5.0, 5.0]:
		p.call(Vector2(x, -20), Vector2(x, 0), [[5.0, 1.6, 0.0, 2.4], [15.0, 1.6, 0.0, 2.4]])
	p.call(Vector2(-4, 8), Vector2(4, 8), [])
	for x: float in [-4.0, 4.0]:
		p.call(Vector2(x, 0), Vector2(x, 8), [])
	l._bloco(l, Vector3(0, ALT + 0.1, -10), Vector3(30, 0.2, 20), con, false)
	l._bloco(l, Vector3(0, ALT + 0.1, 4), Vector3(8, 0.2, 8), con, false)
	var esc := Sala.velho("escuro")
	for i in SALAS.size():
		var s := SALAS[i]
		l._bloco(l, Vector3(s.x, ALT - 0.12, s.y), Vector3(1.6, 0.10, 0.26), esc, false)
		var t := l._bloco(l, Vector3(s.x, ALT - 0.19, s.y), Vector3(1.4, 0.05, 0.12), l._cor(Color(0.9, 0.95, 0.85), 4.0), false)
		var luz := l._luz(l, Vector3(s.x, ALT - 0.5, s.y), Color(0.92, 0.95, 0.78) if i != TRANSMISSOR else Color(1, 0.42, 0.22), 2.6 if i != TRANSMISSOR else 1.8, 9.5, true)
		_tubo[i] = t
		_lamp[i] = luz
		l._bloco(l, Vector3(s.x + 1.5, ALT - 0.15, s.y), Vector3(0.10, 0.10, 9.6 if i != ENTRADA else 7.6), esc, false)      # canos
		if NOMES.has(i):
			for k in PORTAS.size():
				if i in [PORTAS[k][0], PORTAS[k][1]]:
					var d: Vector2 = PORTAS[k][2]
					var fora := (d - s).normalized()
					l._placa(l, tr(NOMES[i]), Vector3(d.x, 2.75, d.y) + Vector3(fora.x, 0, fora.y) * 0.16, 0.0030, Color(0.86, 0.78, 0.50), Vector3(0, atan2(fora.x, fora.y), 0))
	_vermelha = l._luz(l, Vector3(0, 2.9, 7.2), Color(1, 0.10, 0.05), 0.0, 9.0)
	for q: Array in [[2, PI / 2], [3, PI / 2], [7, 0.0]]:      # as tres portas do transmissor
		var c: Vector2 = PORTAS[q[0]][2]
		var g := Node3D.new()
		g.position = Vector3(c.x, 0, c.y)
		g.rotation.y = q[1]
		l.add_child(g)
		var larg := 1.8 if q[0] == 7 else 1.6
		l._bloco(g, Vector3(0, 1.22, 0), Vector3(larg, 2.5, 0.12), Sala.velho("metal"))
		l._bloco(g, Vector3(0, 1.1, 0.08), Vector3(larg * 0.7, 0.10, 0.05), Sala.velho("amarelo"), false)
		l._bloco(g, Vector3(0, 1.1, -0.08), Vector3(larg * 0.7, 0.10, 0.05), Sala.velho("amarelo"), false)
		_folhas.append([q[0], g])
	# os interruptores: cada um acende a sala seguinte
	for q: Array in [[DORMITORIO, Vector3(-4.82, 1.3, -3.6), PI / 2], [REFEITORIO, Vector3(4.82, 1.3, -3.6), -PI / 2], [ARQUIVO, Vector3(-8.6, 1.3, -9.82), 0.0], [LABORATORIO, Vector3(8.6, 1.3, -9.82), 0.0]]:
		var n := l._ponto(l, q[1], "Acender a sala", 0.0, 2.0)
		var g := Node3D.new()
		g.rotation.y = q[2]
		n.add_child(g)
		l._bloco(g, Vector3.ZERO, Vector3(0.30, 0.44, 0.10), Sala.velho("metal"), false)
		l._bloco(g, Vector3(0, 0.04, 0.09), Vector3(0.05, 0.18, 0.06), l._cor(Color(0.75, 0.16, 0.08), 0.6), false, Vector3(0.4, 0, 0))
		l._placa(g, tr(NOMES[q[0]]), Vector3(0, 0.32, 0.06), 0.0012, Color(0.86, 0.78, 0.50))
		l._luz(n, Vector3(0, 0.3, 0) + g.basis.z * 0.4, Color(1, 0.4, 0.2), 0.35, 1.6)
		n.usado.connect(_ligar.bind(q[0]))
		chaves[q[0]] = n

func _prateleira(p: Vector3, giro: float) -> void:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = giro
	l.add_child(g)
	var met := Sala.velho("metal")
	for y: float in [0.3, 0.95, 1.6, 2.2]:
		l._bloco(g, Vector3(0, y, 0), Vector3(2.4, 0.05, 0.5), met, y == 0.95)
	for x: float in [-1.18, 1.18]:
		l._bloco(g, Vector3(x, 1.15, 0), Vector3(0.05, 2.3, 0.5), met, false)
	for k in 12:
		var cor := [Color(0.36, 0.30, 0.20), Color(0.20, 0.24, 0.22), Color(0.42, 0.38, 0.30)][k % 3] as Color
		l._bloco(g, Vector3(-0.95 + 0.62 * (k % 4), [0.48, 1.13, 1.78][k / 4], 0), Vector3(0.40, 0.30, 0.36), l._cor(cor, 0, 0.95), false, Vector3(0, 0.12 * sin(k * 2.0), 0))
	l._bloco(g, Vector3(0, 0.9, 0), Vector3(2.4, 1.8, 0.4), met).visible = false

func _mobilia() -> void:
	var mad := Sala.velho("madeira")
	var met := Sala.velho("metal")
	var con := Sala.velho("concreto")
	# entrada: a escada de mao
	for x: float in [-0.3, 0.3]:
		l._bloco(l, Vector3(x, 1.8, 7.7), Vector3(0.07, 3.6, 0.07), met, false)
	for k in 11:
		l._bloco(l, Vector3(0, 0.3 + 0.32 * k, 7.7), Vector3(0.6, 0.04, 0.05), met, false)
	saida = l._ponto(l, Vector3(0, 1.2, 7.4), "Subir para a floresta", 0.6, 2.2)
	saida.usado.connect(_sair)
	l._modelo(l, "Barril", Vector3(-3.2, 0, 7.0))
	l._modelo(l, "Caixote", Vector3(3.1, 0, 6.8), Vector3(0, 0.3, 0))
	l._placa(l, tr("NÃO APAGUE AS LUZES"), Vector3(0, 2.75, 0.16), 0.0050, Color(0.75, 0.10, 0.06))
	l._modelo(l, "Gerador", Vector3(-2.8, 0, 3.0), Vector3(0, PI / 2, 0))
	l._bloco(l, Vector3(-2.8, 0.6, 3.0), Vector3(1.0, 1.3, 2.0), con).visible = false
	# centro: mesa de reuniao virada contra a porta
	l._modelo(l, "Mesa", Vector3(-2.6, 0, -8.4), Vector3(0, 0.1, 0))
	l._cadeira(l, Vector3(2.8, 0, -8.2), 2.4, 1.45)
	Restos.sangue(l, Vector3(1.6, 0.1, -7.6), 1.8, 0.4)
	# dormitorio: quatro camas de campanha
	for k in 4:
		var c := Vector3(-13.6, 0, -1.6 - k * 2.2)
		l._bloco(l, c + Vector3(0, 0.38, 0), Vector3(1.9, 0.08, 0.85), met)
		l._bloco(l, c + Vector3(0, 0.46, 0), Vector3(1.85, 0.12, 0.80), l._cor(Color(0.28, 0.30, 0.24), 0, 1.0), false)
		l._bloco(l, c + Vector3(-0.72, 0.56, 0), Vector3(0.36, 0.12, 0.5), l._cor(Color(0.5, 0.48, 0.40), 0, 1.0), false)
		for s: float in [-0.85, 0.85]:
			l._bloco(l, c + Vector3(s, 0.2, 0), Vector3(0.05, 0.4, 0.8), met, false)
	Restos.corpo(l, Vector3(-7.2, 0, -8.3), 2.2, "Bento", true)
	# arquivo: estantes que escondem
	for q: Array in [[-13.6, -12.6], [-13.6, -17.2], [-7.4, -18.4], [-12.6, -19.4]]:
		_prateleira(Vector3(q[0], 0, q[1]), 0.0)
	# laboratorio: jaulas abertas, por dentro
	for k in 2:
		var g := Node3D.new()
		g.position = Vector3(13.4, 0, -12.4 - k * 4.8)
		l.add_child(g)
		for x in 9:
			l._bloco(g, Vector3(-1.2, 1.1, -1.4 + x * 0.35), Vector3(0.04, 2.2, 0.04), met, false)
		for y: float in [0.05, 2.2]:
			l._bloco(g, Vector3(-1.2, y, 0), Vector3(0.06, 0.06, 2.9), met, false)
		l._bloco(g, Vector3(0, 1.1, -1.45), Vector3(2.4, 2.2, 0.06), met)
		if k == 0:
			l._bloco(g, Vector3(-1.2, 1.1, 0.5), Vector3(0.1, 2.2, 1.9), met).visible = false
		Restos.sangue(g, Vector3(0.1, 0.1, 0), 1.5, k * 2.0)
	l._modelo(l, "Bancada", Vector3(8.0, 0, -19.2))
	Restos.rastro(l, [Vector2(12.4, -17), Vector2(9.5, -14), Vector2(10, -10.6), Vector2(9, -6)], altura, 1.0, 0.9)
	# refeitorio
	for k in 2:
		l._bloco(l, Vector3(12.4, 0.76, -2.4 - k * 5.0), Vector3(3.2, 0.07, 1.0), mad)
		for x: float in [-1.4, 1.4]:
			l._bloco(l, Vector3(12.4 + x, 0.38, -2.4 - k * 5.0), Vector3(0.08, 0.74, 0.8), met, false)
		l._cadeira(l, Vector3(11.6, 0, -3.6 - k * 5.0), PI, 0.0)
	Restos.corpo(l, Vector3(7.4, 0, -1.2), 0.6, "Nilda", true, true)
	# as tres gravacoes
	for q: Array in [[0, Vector3(-12.3, 0.56, -3.8), "luz_g1", "[gravação] — Dia 3. Somos onze aqui embaixo. Eles não entram onde tem luz. O primeiro número é 1."],
			[1, Vector3(11.6, 0.82, -7.4), "luz_g2", "[gravação] — Dia 19. O gerador só aguenta duas salas. Hoje sorteamos quem dorme no escuro. O segundo número é 7."],
			[2, Vector3(8.0, 0.95, -18.9), "luz_g3", "[gravação] — Dia 40. Sobrei eu. Vou deixar a mensagem tocando. Ninguém deve desligar. O último número é 0."]]:
		var n := l._ponto(l, q[1], "Ouvir a gravação", 0.0, 2.3)
		l._modelo(n, "Gravador", Vector3(0, -0.02, 0), Vector3(0, 0.6, 0), 1.2)
		l._luz(n, Vector3(0, 0.35, 0.1), Color(1, 0.55, 0.25), 0.5, 1.8)
		n.usado.connect(_ouvir_fita.bind(q[0], q[2], q[3]))
		fitas.append(n)

func _transmissor() -> void:
	var met := Sala.velho("metal")
	var esc := Sala.velho("escuro")
	l._bloco(l, Vector3(0, 0.45, -18.9), Vector3(5.2, 0.9, 1.0), met)
	l._bloco(l, Vector3(0, 1.75, -19.4), Vector3(5.2, 1.7, 0.6), esc)
	for x: float in [-0.55, 0.55]:                    # os dois rolos, girando desde aquele dia
		var r := Node3D.new()
		r.position = Vector3(x, 1.75, -19.06)
		l.add_child(r)
		l._roda(r, Vector3.ZERO, 0.38, 0.05, l._cor(Color(0.42, 0.40, 0.36), 0, 0.4)).rotation.x = PI / 2
		for k in 3:
			l._bloco(r, Vector3(cos(k * TAU / 3) * 0.2, sin(k * TAU / 3) * 0.2, 0.03), Vector3(0.12, 0.12, 0.02), l._cor(Color(0.03, 0.03, 0.03)), false, Vector3(0, 0, k * TAU / 3))
		_rolos.append(r)
	for k in 14:
		l._bola(l, Vector3(-2.3 + k * 0.35 + (1.6 if k > 3 and k < 7 else 0.0), 2.35, -19.08), 0.03, l._cor([Color(1, 0.4, 0.1), Color(0.3, 1.0, 0.4)][k % 2], 4.0))
	l._placa(l, tr("GRAVADO HÁ 20 ANOS. REPETIR SEMPRE."), Vector3(0, 1.18, -19.05), 0.0014, Color(0.86, 0.82, 0.66))
	l._cadeira(l, Vector3(2.9, 0, -16.6), 0.8, 1.45)
	Restos.corpo(l, Vector3(-1.9, 0, -17.2), 0.3, "Tome", true, true)
	_loop = Kit.fonte3d(l, 16, 0)
	_loop.position = Vector3(0, 1.8, -18.8)
	desligar = l._ponto(l, Vector3(0, 1.05, -18.5), "Segure para desligar a transmissão", 2.5, 2.4)
	l._bloco(desligar, Vector3(0, -0.02, -0.25), Vector3(0.10, 0.26, 0.10), l._cor(Color(0.62, 0.08, 0.05), 0.4), false, Vector3(-0.5, 0, 0))
	desligar.usado.connect(_desligou)
	for q: Array in [[DORMITORIO, -1.7, "Tocar a voz no dormitório"], [REFEITORIO, 1.7, "Tocar a voz no refeitório"]]:
		var n := l._ponto(l, Vector3(q[1], 1.05, -18.4), q[2], 0.0, 2.1)
		l._bloco(n, Vector3(0, -0.08, -0.1), Vector3(0.34, 0.12, 0.26), esc, false)
		l._bola(n, Vector3(0, 0.0, -0.1), 0.04, l._cor(Color(0.3, 1.0, 0.4), 4.0))
		n.usado.connect(_tocar_longe.bind(n, q[0]))
		falantes.append(n)
		var a := Kit.fonte3d(l, 40, 4)
		a.position = Vector3(SALAS[q[0]].x, 2.8, SALAS[q[0]].y)
		_alto.append(a)
	for q: Array in [[Vector3(-5.2, 1.3, -13.7), -PI / 2], [Vector3(5.2, 1.3, -13.7), PI / 2]]:
		var n := l._ponto(l, q[0], "Olhar o teclado", 0.0, 2.0)
		var g := Node3D.new()
		g.rotation.y = q[1]
		n.add_child(g)
		l._bloco(g, Vector3.ZERO, Vector3(0.24, 0.34, 0.08), met, false)
		for k in 9:
			l._bloco(g, Vector3(-0.06 + 0.06 * (k % 3), 0.06 - 0.06 * (k / 3), 0.045), Vector3(0.04, 0.04, 0.02), l._cor(Color(0.8, 0.75, 0.55), 0.4), false)
		n.usado.connect(_teclado.bind(n))
		teclados.append(n)

# ---------- estado ----------

func repor() -> void:
	_cena += 1
	apagou = false
	acesas = []
	_vem = 0.0
	if passo() == 4:                                 # quem cai na fuga volta para antes de desligar
		Missoes.passo[MISSAO] = 3
	for i in bichos.size():
		var b := bichos[i]
		var s: int = [ARQUIVO, LABORATORIO][i]
		b._acao += 1
		b.ocupado = false
		b.parar()
		b.colocar(_em(SALAS[s] + Vector2(1.5, 1.0)))
		b.set_meta("sala", s)
		b.set_meta("espera", 2.0 + i * 3.0)
		b.set_meta("viu", 0.0)
		b.set_meta("rota", [])
		b.set_meta("alvo", Vector3.INF)
		b.set_meta("encara", 0.0)
		_mudar(b, RONDA)
	for r in _rolos:
		r.rotation.z = 0.0
	acertar()
	_loop.stream = Kit.som("luz_pedido")
	_loop.play()

func acertar() -> void:
	var p := passo()
	for i in SALAS.size():
		var on := clara(i)
		_lamp[i].visible = on and not (i == ENTRADA and apagou)
		(_tubo[i].material_override as StandardMaterial3D).emission_energy_multiplier = 4.0 if _lamp[i].visible else 0.0
	_vermelha.light_energy = 3.0 if apagou else 0.0
	for s: int in chaves:
		chaves[s].ativo = not apagou
		chaves[s].texto = "Apagar a sala" if s in acesas else "Acender a sala"
	for i in 3:
		fitas[i].ativo = not Missoes.tem("luz_fita_%d" % i)
	for n in teclados:
		n.ativo = p < 3
		n.texto = "Segure para digitar 1 7 0" if p == 2 else "Olhar o teclado"
		n.segurar = 1.5 if p == 2 else 0.0
	desligar.ativo = p == 3
	for n in falantes:
		n.ativo = apagou and not n.has_meta("gasto")
	for f: Array in _folhas:
		(f[1] as Node3D).position.y = 2.42 if aberta(f[0]) else 0.0

func em_perigo() -> bool:
	return bichos.any(func(b: Vulto) -> bool: return b.get_meta("modo", RONDA) == CACA)

func levando() -> Array:
	var t := []
	if passo() == 1:
		t.append(tr("Gravações") + "  " + str(ouvidas()) + "/3")
	if not apagou and not acesas.is_empty():
		t.append(tr("Salas acesas") + "  " + str(acesas.size()) + "/2")
	return t

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	match passo():
		1:
			for i in 3:
				if not Missoes.tem("luz_fita_%d" % i):
					return Vector2(fitas[i].position.x, fitas[i].position.z)
		2: return Vector2(teclados[1].position.x, teclados[1].position.z)
		3: return Vector2(0, -18.0)
		4: return Vector2(0, 7.0)
	return Vector2.INF

## So duas de cada vez: a terceira derruba a mais antiga.
func _ligar(s: int) -> void:
	davi._tocar(Kit.som("clique"), -4, 0.8)
	Ruido.emitir(davi.global_position, 5.0)
	if s in acesas:
		acesas.erase(s)
	else:
		acesas.append(s)
		if acesas.size() > 2:
			acesas.pop_front()
			davi._tocar(Kit.som("energia_cai"), -14, 1.5)
			legenda.emit("O gerador só aguenta duas salas. A mais antiga apagou.", 4.0)
	acertar()

func _ouvir_fita(i: int, som: String, fala: String) -> void:
	if not Missoes.pegar("luz_fita_%d" % i):
		return
	_voz.stream = Kit.som(som)
	_voz.play()
	legenda.emit(fala, 9.0)
	if ouvidas() >= 3:
		Missoes.avancar(MISSAO, 1)
	acertar()

func _teclado(n: Ponto) -> void:
	n.progresso = 0.0
	if passo() != 2:
		davi._tocar(Kit.som("bipe"), -8, 0.6)
		legenda.emit("Três números. As gravações devem dizer quais são.", 4.0)
		return
	davi._tocar(Kit.som("porta_aco"), -4, 1.0)
	Missoes.avancar(MISSAO, 2)
	acertar()
	abrigar(Vector2(n.position.x + (1.6 if n.position.x < 0 else -1.6), -15.0))
	legenda.emit("DAVI — Tem alguém aqui dentro? Eu ouvi você no rádio.", 4.0)

func _desligou() -> void:
	desligar.progresso = 0.0
	if passo() != 3 or apagou:
		return
	apagou = true
	acesas = []
	for n in falantes:
		n.remove_meta("gasto")
	_loop.stop()
	davi._tocar(Kit.som("energia_cai"), 0, 0.8)
	Missoes.avancar(MISSAO, 3)
	acertar()
	for f: Array in _folhas:
		if f[0] == 7:
			f[1].position.y = 0.0
			create_tween().tween_property(f[1], "position:y", 2.42, 1.6)
	_vem = 13.0
	var esta := _cena
	for q: Array in [[2.6, "", "DAVI — Vinte anos. Não tinha ninguém. Era só a fita.", 4.0], [4.6, "iris_parou", "[ao vivo] — Parou. Seis anos escutando essa fita, e hoje ela parou. Quem está aí?", 6.6], [7.0, "iris_saia", "[ao vivo] — Você apagou as luzes. Saia daí. Agora.", 4.6]]:
		await _esperar(q[0])
		if esta != _cena or not is_inside_tree():
			return
		if q[1] != "":
			_voz.stream = Kit.som(q[1])
			_voz.play()
		legenda.emit(q[2], q[3])
	await _esperar(4.8)
	if esta == _cena and is_inside_tree() and sala(davi.global_position) == TRANSMISSOR:
		_dizer("falantes", "A mesa ainda tem bateria: mande a voz para uma sala vazia e saia pelo outro lado.", 6.0)

func _tocar_longe(n: Ponto, s: int) -> void:
	n.set_meta("gasto", true)
	n.ativo = false
	var a := _alto[0 if s == DORMITORIO else 1]
	a.stream = Kit.som("luz_pedido")
	a.play()
	legenda.emit("[alto-falante] — Se alguém estiver ouvindo, por favor, não apague as luzes.", 4.5)
	var esta := _cena
	for k in 5:                                       # enquanto a voz toca, eles procuram por ela
		if esta != _cena or not is_inside_tree():
			return
		Ruido.distrair(_em(SALAS[s], 1.0), 60.0, "voz")
		await _esperar(3.0)

func _sair() -> void:
	saida.progresso = 0.0
	if eventos.has("fim"):
		return
	if em_perigo():
		legenda.emit("Agora não.", 2.0)
		return
	eventos["fim"] = true
	if passo() == 4:
		Missoes.avancar(MISSAO, 4)
		Missoes.pegar("radio_bom")
	terminou.emit()

# ---------- os dois do escuro ----------

func _mudar(b: Vulto, m: int) -> void:
	b.set_meta("modo", m)
	b.set_meta("t", 0.0)

## Salas por onde passar de uma a outra. So pelo escuro, a nao ser que esteja fugindo da luz.
func _caminho(de: int, para: int, so_escuro := true) -> Array:
	var de_onde := {de: -1}
	var fila := [de]
	while not fila.is_empty():
		var s: int = fila.pop_front()
		if s == para:
			break
		for k in PORTAS.size():
			if not aberta(k) or not s in [PORTAS[k][0], PORTAS[k][1]]:
				continue
			var v: int = PORTAS[k][1] if PORTAS[k][0] == s else PORTAS[k][0]
			if de_onde.has(v) or so_escuro and clara(v) or v == ENTRADA:
				continue
			de_onde[v] = k
			fila.append(v)
	if not de_onde.has(para):
		return []
	var r := []
	var s := para
	while s != de:
		var k: int = de_onde[s]
		r.push_front([k, s])
		s = PORTAS[k][0] if PORTAS[k][1] == s else PORTAS[k][1]
	return r

## Pontos ate um lugar: o meio de cada porta, um passo antes e um depois.
func _rota(b: Vulto, p: Vector3, so_escuro := true) -> Array:
	var de := sala(b.global_position)
	var para := sala(p)
	var c := _caminho(de, para, so_escuro)
	if c.is_empty() and de != para:
		return []
	var r := []
	var s := de
	for q: Array in c:
		var d: Vector2 = PORTAS[q[0]][2]
		var n := (SALAS[q[1]] - d).normalized()
		r.append(_em(d - n * 1.1))
		r.append(_em(d + n * 1.1))
		s = q[1]
	r.append(_em(Vector2(p.x, p.z)))
	return r

func _seguir(b: Vulto, v: float) -> bool:
	var r: Array = b.get_meta("rota")
	if r.is_empty():
		return true
	if b.distancia(r[0]) < 0.55:
		r.pop_front()
		b.set_meta("rota", r)
		if r.is_empty():
			b.parar()
			return true
	b.ir(r[0], v)
	return false

func _foge(b: Vulto) -> void:
	var de := sala(b.global_position)
	var melhor := -1
	var menos := 99
	for s in [CENTRO, DORMITORIO, ARQUIVO, TRANSMISSOR, LABORATORIO, REFEITORIO]:
		if s == de or clara(s) or s == sala(davi.global_position):
			continue
		var c := _caminho(de, s, false)
		if not c.is_empty() and c.size() + _rng.randf() * 0.5 < menos:
			menos = c.size()
			melhor = s
	b._acao += 1
	b.ocupado = false
	b.set_meta("rota", _rota(b, _canto(melhor), false) if melhor >= 0 else [])
	_mudar(b, FOGE)
	b.falar("rosnado", 0)

func _canto(s: int) -> Vector3:
	return _em(SALAS[s] + Vector2(_rng.randf_range(-1.8, 1.8), _rng.randf_range(-1.8, 1.8)))

func _escutar(p: Vector3, alcance: float, isca: bool) -> void:
	for b in bichos:
		var m: int = b.get_meta("modo", RONDA)
		if m == FOGE or m == CACA and not isca or b.distancia(p) > alcance * (1.0 if isca else 1.3):
			continue
		if not isca and alcance < 5.5:
			continue
		var r := _rota(b, p)
		if r.is_empty():                              # nao da para chegar: vem ate a beira da luz
			continue
		if m != OUVIR or isca:
			if m != OUVIR:
				b.falar("assobio", 0)
			b.set_meta("rota", r)
			b.set_meta("isca", isca)
			_mudar(b, OUVIR)

func _ve(b: Vulto) -> bool:
	var p := davi.global_position
	if davi.morto or sala(p) != sala(b.global_position) or clara(sala(p)):
		return false
	var d := b.distancia(p)
	var f := b.frente().dot(((p - b.global_position) * Vector3(1, 0, 1)).normalized())
	if d < 1.6:
		return true
	if davi.lanterna():
		return d < 9.0
	return d < (3.6 if davi.mov.agachado else 7.5) and f > 0.25

func _bicho(b: Vulto, dt: float) -> void:
	var m: int = b.get_meta("modo")
	var t: float = b.get_meta("t") + dt
	b.set_meta("t", t)
	var p := davi.global_position
	var aqui := sala(b.global_position)
	if clara(aqui) and m != FOGE:                     # a luz acendeu em cima dele
		_foge(b)
		return
	var ve := _ve(b)
	var viu := clampf(float(b.get_meta("viu")) + (dt * (1.6 if davi.lanterna() else 1.0) if ve else -dt * 0.5), 0.0, 1.0)
	if b.get_meta("isca", false) and m == OUVIR and b.distancia(p) > 2.0:
		viu = minf(viu, 0.6)
	b.set_meta("viu", viu)
	match m:
		RONDA:
			if viu >= 0.75:
				_dizer("viram", "Ele viu você. Corra para a luz, ou aponte a lanterna para a cara dele.", 4.0)
				b.falar("rosnado", 4)
				_mudar(b, CACA)
				return
			if _seguir(b, 1.3) and not b.ocupado:
				var e: float = b.get_meta("espera") - dt
				b.set_meta("espera", e)
				if e < 0:
					b.set_meta("espera", _rng.randf_range(2.5, 6.0))
					if _rng.randf() < 0.35:
						b.agir("Alerta", "assobio", -6)
					else:
						var vai := [aqui]
						for k in PORTAS.size():
							if aberta(k) and aqui in [PORTAS[k][0], PORTAS[k][1]]:
								var v: int = PORTAS[k][1] if PORTAS[k][0] == aqui else PORTAS[k][0]
								if not clara(v):
									vai.append(v)
						b.set_meta("rota", _rota(b, _canto(vai.pick_random())))
		OUVIR:
			if viu >= 0.75:
				_mudar(b, CACA)
			elif _seguir(b, 2.8) and t > (7.0 if b.get_meta("isca", false) else 3.5):
				b.set_meta("isca", false)
				_mudar(b, RONDA)
		CACA:
			if davi.morto or clara(sala(p)) or t > 14.0:      # chegou a luz: ele para na soleira
				b.parar()
				b.set_meta("viu", 0.0)
				b.set_meta("rota", [])
				b.agir("Alerta", "assobio", 0)
				_mudar(b, RONDA)
				return
			var d := b.distancia(p)
			if d < 6.0 and davi.lanterna() and davi.encara(b.global_position + Vector3.UP * 0.9, 0.92):
				var k: float = b.get_meta("encara") + dt
				b.set_meta("encara", k)
				b.parar()
				b.rotation.y = rotate_toward(b.rotation.y, atan2(b.global_position.x - p.x, b.global_position.z - p.z), dt * 5.0)
				if k > 1.8:
					b.set_meta("encara", 0.0)
					_foge(b)
				return
			b.set_meta("encara", maxf(0.0, float(b.get_meta("encara")) - dt))
			if d < 1.7:
				b.parar()
				b.agir("Golpe", "rosnado", 4)
				if not Nivel.paz():
					davi.ferir(Nivel.dano(1), b.global_position, REGRA)
				_foge(b)
				return
			if fmod(t, 0.4) < dt or (b.get_meta("rota") as Array).is_empty():
				b.set_meta("rota", _rota(b, p))
			_seguir(b, 4.4 * Nivel.rapidez())
		FOGE:
			if _seguir(b, 5.0) and t > 5.0:
				b.set_meta("viu", 0.0)
				_mudar(b, RONDA)

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	if not apagou:
		for r in _rolos:
			r.rotation.z -= dt * 1.4
		if not _loop.playing:                         # a fita volta ao comeco
			_loop.play()
	if _t > 2.0:
		_dizer("chegou", "Eles vivem nas salas escuras. Acenda a próxima sala antes de entrar.", 5.5)
	for b in bichos:
		_bicho(b, dt)
	if apagou and _vem > 0:
		_vem -= dt
		if _vem <= 0:
			legenda.emit("Eles estão vindo.", 3.0)
			for b in bichos:
				if b.get_meta("modo") != FOGE:
					b.set_meta("rota", _rota(b, _em(SALAS[TRANSMISSOR] + Vector2(0, 1))))
					b.set_meta("isca", false)
					_mudar(b, OUVIR)
	var perto := INF
	for b in bichos:
		if not clara(sala(p)):
			perto = minf(perto, b.distancia(p))
	_bate -= dt
	if perto < 11 and _bate < 0 and not davi.morto:
		_bate = lerpf(0.5, 1.2, perto / 11.0)
		_coracao.volume_db = lerpf(-6, -20, perto / 11.0)
		_coracao.play()
