class_name Torres
extends Node3D
## Secundaria Tres Torres Mudas: religar as tres torres de radio, em qualquer ordem. Cada uma falha de um jeito:
## a oeste falta o fusivel, a leste o gerador faz barulho, ao sul o cabo soltou la em cima.

const MISSAO := "frequencia"
const OESTE := 0
const LESTE := 1
const SUL := 2
const LUGAR := ["torre_o", "torre_l", "torre_s"]
const MORTO := Vector2(-211, 53)             # o tecnico que levou o fusivel
const CARGA := 36.0                          # segundos de gerador
const FOGE_DAQUI := 60.0                     # quem se afasta demais deixa o motor morrer
const ALTO := 12.0                           # a plataforma da torre sul
const PE := 3.45                             # onde Davi fica na escada, em z
const SOBE := 1.9
const ELA_FICA := 17.0
const RONDA := [[196, -84], [206, -66], [232, -70], [236, -40], [204, -44]]

var l: Lugares
var campo: Node3D
var grupos: Array[Node3D] = []
var chaves: Array[Ponto] = []                # o quadro de cada torre
var abrir: Array[Ponto] = []
var fechar: Array[Ponto] = []
var fusivel: Ponto
var motor: Ponto
var subir: Ponto
var descer: Ponto
var cabo: Ponto
var guarda: Cacador                          # o Carnotauro que vem pelo barulho
var carga := -1.0                            # -1 desligado; de 0 a CARGA
var na_escada := false
var no_alto := false
var u := 0.0
var embaixo := 0.0                           # segundos em que ela ainda espera no pe da escada
var _luzes: Array[OmniLight3D] = []
var _bolas: Array[MeshInstance3D] = []
var _carga_luz: Array[MeshInstance3D] = []
var _falantes: Array[AudioStreamPlayer3D] = []
var _som: AudioStreamPlayer3D
var _ela: AudioStreamPlayer3D
var _no_fusivel: Node3D
var _fio: Node3D
var _cena := 0
var _t := 0.0
var _t_ruido := 0.0
var _t_chama := 20.0
var _t_ela := 0.0
var _passo := 0.0

## Nada nasce em cima das torres, nem do tecnico.
static func limpo(p: Vector2) -> bool:
	return Mundo.TORRES.any(func(q: Vector2) -> bool: return p.distance_to(q) < 7.5) or p.distance_to(MORTO) < 2.6

static func acesa(i: int) -> bool:
	return Missoes.torres & (1 << i) != 0 or Missoes.passo[MISSAO] >= 3

static func quantas() -> int:
	return int(acesa(0)) + int(acesa(1)) + int(acesa(2))

func montar() -> void:
	campo = l.campo
	for i in 3:
		_torre(i)
	_oeste(grupos[OESTE])
	_leste(grupos[LESTE])
	_sul(grupos[SUL])
	_ela = Kit.fonte3d(self, 45, 2)
	guarda = campo._novo("carnotaurus", Vector3(RONDA[0][0], 0, RONDA[0][1]), 1.0, Cacador.new())
	guarda.desviar = campo.desviar
	guarda.coberto = campo.no_capim
	guarda.preparar(campo.davi)
	guarda.comecar(RONDA, 0)
	guarda.recolher()
	campo.predadores.append(guarda)
	repor()

func _torre(i: int) -> void:
	var g := l._grupo(Mundo.TORRES[i])
	grupos.append(g)
	var m := Kit.modelo("torre")
	m.scale = Vector3.ONE * 0.85
	g.add_child(m)
	l._bloco(g, Vector3(0, -0.25, 0), Vector3(3.4, 0.6, 3.6), Sala.velho("concreto"))
	l._bloco(g, Vector3(0, 0.8, 1.25), Vector3(1.0, 1.5, 0.4), Sala.velho("metal"))
	campo._obstaculo(Mundo.TORRES[i].x, Mundo.TORRES[i].y, 1.8)
	l._placa(g, ["TORRE OESTE", "TORRE LESTE", "TORRE SUL"][i], Vector3(0, 1.36, 1.46), 0.0016, Color(0.85, 0.80, 0.62))
	l._luz(g, Vector3(0, 1.75, 1.9), Color(1, 0.66, 0.32), 0.9, 4.0)
	for k in 5:
		_carga_luz.append(l._bola(g, Vector3(-0.28 + k * 0.14, 1.12, 1.46), 0.032, l._cor(Color(1, 0.2, 0.1), 1.5)))
	_bolas.append(l._bola(g, Vector3(0, 23.95, 0), 0.24, l._cor(Color(1, 0.1, 0.05), 5.0)))
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 23.8, 0)
	luz.light_color = Color(1, 0.08, 0.04)
	luz.omni_range = 26
	luz.light_volumetric_fog_energy = 5
	g.add_child(luz)
	_luzes.append(luz)
	var v := Kit.fonte3d(g, 90, 6)
	v.position = Vector3(0, 5, 0.6)
	_falantes.append(v)
	var c := l._ponto(g, Vector3(0, 1.1, 1.7), "Ligar a torre", 0.0, 1.9)
	c.usado.connect(_quadro.bind(i))
	chaves.append(c)
	var a := l._ponto(g, Vector3(-0.75, 1.1, 1.7), "Segure para abrir a rede para fora do vale", 1.6, 1.9)
	a.usado.connect(_decidir.bind("aberta"))
	abrir.append(a)
	var f := l._ponto(g, Vector3(0.75, 1.1, 1.7), "Segure para fechar a rede no vale", 1.6, 1.9)
	f.usado.connect(_decidir.bind("fechada"))
	fechar.append(f)

## Falta o fusivel. O tecnico saiu com ele no bolso, atras de uma voz.
func _oeste(_g: Node3D) -> void:
	var o: Vector2 = Mundo.TORRES[OESTE]
	var p := Vector3(MORTO.x, campo.altura(MORTO.x, MORTO.y), MORTO.y)
	Restos.corpo(self, p, 2.4, "Bento", true)
	Restos.rastro(self, [o + Vector2(2.6, 3.2), o.lerp(MORTO, 0.55) + Vector2(-1.3, 1.0), MORTO], campo.altura, 1.0, 1.2)
	_no_fusivel = Node3D.new()
	_no_fusivel.position = p + Vector3(0.75, 0.06, 0.7)
	add_child(_no_fusivel)
	l._modelo(_no_fusivel, "Fusivel", Vector3.ZERO, Vector3(PI / 2, 0.7, 0), 1.4)
	l._luz(_no_fusivel, Vector3(0, 0.6, 0.2), Color(1, 0.78, 0.45), 0.8, 2.8)
	fusivel = l._ponto(_no_fusivel, Vector3(0, 0.1, 0), "Pegar o fusível", 0.0, 2.2)
	fusivel.usado.connect(_pegou_fusivel)

## O gerador, e uma cabine de concreto para esperar sem ser visto.
func _leste(g: Node3D) -> void:
	var con := Sala.velho("concreto")
	l._modelo(g, "Gerador", Vector3(-4.4, 0.05, 1.6), Vector3(0, 0.5, 0))
	l._bloco(g, Vector3(-4.4, 0.6, 1.6), Vector3(2.0, 1.3, 1.0), con, true, Vector3(0, 0.5, 0)).visible = false
	campo._obstaculo(Mundo.TORRES[LESTE].x - 4.4, Mundo.TORRES[LESTE].y + 1.6, 1.0)
	motor = l._ponto(g, Vector3(-4.1, 1.0, 2.2), "Segure para dar partida no gerador", 2.0, 2.0)
	motor.usado.connect(_partida)
	_som = Kit.fonte3d(g, 110, 4)
	_som.position = Vector3(-4.4, 1, 1.6)
	var c := Vector2(5.4, 0.8)
	l._bloco(g, Vector3(c.x, -0.22, c.y), Vector3(3.4, 0.5, 3.2), con)
	l._muro(g, c + Vector2(-1.6, 1.5), c + Vector2(1.6, 1.5), 2.4, con, [[0.75, 0.9, 0.0, 2.05]])
	l._muro(g, c + Vector2(-1.6, -1.5), c + Vector2(1.6, -1.5), 2.4, con)
	l._muro(g, c + Vector2(-1.6, -1.5), c + Vector2(-1.6, 1.5), 2.4, con, [[1.4, 1.0, 1.25, 1.6]])
	l._muro(g, c + Vector2(1.6, -1.5), c + Vector2(1.6, 1.5), 2.4, con)
	l._bloco(g, Vector3(c.x, 2.5, c.y), Vector3(3.6, 0.2, 3.4), con)
	l._modelo(g, "Caixote", Vector3(c.x + 1.0, 0.04, c.y - 0.9), Vector3(0, 0.3, 0), 0.8)
	for x: float in [-0.7, 0.7]:
		campo._obstaculo(Mundo.TORRES[LESTE].x + c.x + x, Mundo.TORRES[LESTE].y + c.y, 2.0)

## Escada e plataforma. Quem sobe e conduzido pela escada, como nas cordas da serra.
func _sul(g: Node3D) -> void:
	var fer := Sala.velho("metal")
	var esc := Sala.velho("escuro")
	l._bloco(g, Vector3(0, ALTO - 0.08, 1.9), Vector3(3.0, 0.16, 2.2), fer)
	for x: float in [-1.4, 1.4]:
		l._bloco(g, Vector3(x, ALTO / 2, 2.9), Vector3(0.12, ALTO, 0.12), esc)
		l._bloco(g, Vector3(x * 0.72, ALTO - 1.0, 1.3), Vector3(0.09, 2.4, 0.09), esc, false, Vector3(0, 0, -0.5 * signf(x)))
		l._bloco(g, Vector3(x, ALTO + 1.0, 1.9), Vector3(0.07, 0.07, 2.2), fer, false)
		l._bloco(g, Vector3(x, ALTO + 0.5, 1.9), Vector3(0.05, 0.05, 2.2), fer, false)
		for z: float in [0.85, 2.95]:
			l._bloco(g, Vector3(x, ALTO + 0.5, z), Vector3(0.07, 1.0, 0.07), fer, false)
		l._bloco(g, Vector3(x * 0.68, ALTO + 1.0, 2.95), Vector3(0.85, 0.07, 0.07), fer, false)
	for q: Array in [[Vector3(-1.5, ALTO + 1.2, 1.9), Vector3(0.1, 2.4, 2.4)], [Vector3(1.5, ALTO + 1.2, 1.9), Vector3(0.1, 2.4, 2.4)], [Vector3(0, ALTO + 1.2, 3.0), Vector3(3.0, 2.4, 0.1)], [Vector3(0, ALTO + 1.2, 0.72), Vector3(3.0, 2.4, 0.1)]]:
		l._bloco(g, q[0], q[1], fer).visible = false       # ninguem cai por engano
	for x: float in [-0.28, 0.28]:
		l._bloco(g, Vector3(x, (ALTO + 1.0) / 2, 3.1), Vector3(0.06, ALTO + 1.0, 0.06), fer, false)
	for k in int(ALTO / 0.32):
		l._bloco(g, Vector3(0, 0.3 + k * 0.32, 3.1), Vector3(0.52, 0.035, 0.035), fer, false)
	l._luz(g, Vector3(0.9, ALTO + 1.9, 1.1), Color(1, 0.66, 0.32), 0.9, 4.5)
	l._bloco(g, Vector3(0.55, ALTO + 1.1, 0.72), Vector3(0.5, 0.6, 0.25), esc, false)
	_fio = Node3D.new()
	_fio.position = Vector3(0.55, ALTO + 0.85, 0.9)
	g.add_child(_fio)
	l._bloco(_fio, Vector3(0, -0.4, 0.05), Vector3(0.05, 0.9, 0.05), l._cor(Color(0.75, 0.52, 0.10), 0.15), false)
	subir = l._ponto(g, Vector3(0, 1.2, 3.1), "Subir na torre", 0.0, 1.9)
	subir.usado.connect(_na_escada.bind(0.0))
	descer = l._ponto(g, Vector3(0, ALTO + 0.9, 2.85), "Descer", 0.0, 1.5)
	descer.usado.connect(_na_escada.bind(ALTO))
	cabo = l._ponto(g, Vector3(0.55, ALTO + 1.1, 1.0), "Segure para prender o cabo", 3.0, 1.9)
	cabo.girou.connect(func() -> void: campo.davi._tocar(Kit.som("manivela"), -12, 1.3))
	cabo.usado.connect(_prendeu)

# ---------- estado ----------

## Ao montar, ao continuar a partida e ao renascer. Uma torre ligada fica ligada; o que estava no meio recomeca.
func repor() -> void:
	_cena += 1
	_desligar_motor()
	carga = -1.0
	embaixo = 0.0
	_ela.stop()
	na_escada = false
	no_alto = false
	u = 0.0
	guarda.recolher()
	acertar()

func acertar() -> void:
	var p: int = Missoes.passo[MISSAO]
	for i in 3:
		var viva := acesa(i)
		chaves[i].ativo = not viva and not no_alto       # o alcance nao olha a altura
		abrir[i].ativo = p == 3 and not no_alto
		fechar[i].ativo = p == 3 and not no_alto
		_bolas[i].visible = viva
		_luzes[i].visible = viva
		_mostrar_carga(i, 5 if viva else 0)
	var tem: bool = campo.eventos.has("fusivel17")
	fusivel.ativo = not acesa(OESTE) and not tem
	_no_fusivel.visible = fusivel.ativo
	motor.ativo = not acesa(LESTE) and carga < 0
	subir.ativo = not no_alto and not na_escada and p >= 0
	descer.ativo = no_alto and not na_escada
	cabo.ativo = no_alto and not acesa(SUL)
	_fio.rotation.z = 0.0 if acesa(SUL) else 0.9
	chaves[LESTE].texto = "Ligar a torre"

func _mostrar_carga(i: int, n: int) -> void:
	for k in 5:
		var c := Color(0.25, 1.0, 0.45) if k < n else Color(1, 0.2, 0.1)
		var m: StandardMaterial3D = _carga_luz[i * 5 + k].material_override
		m.albedo_color = c
		m.emission = c

## A torre apagada mais perto de Davi, para o mapa.
func _mais_perto(q: Vector2) -> Vector2:
	var melhor: Vector2 = Mundo.TORRES[0]
	var menor := INF
	for i in 3:
		var d := q.distance_to(Mundo.TORRES[i])
		if d < menor and (not acesa(i) or Missoes.passo[MISSAO] == 3):
			menor = d
			melhor = Mundo.TORRES[i]
			if i == OESTE and fusivel.ativo and Missoes.passo[MISSAO] < 3 and campo._dica.has("quadro0"):
				melhor = MORTO
	return melhor

# ---------- andamento ----------

func vigiar(dt: float, p: Vector3) -> void:
	_t += dt
	var q := Vector2(p.x, p.z)
	var perto := q.distance_to(Mundo.TORRES[0])
	for i in 3:
		perto = minf(perto, q.distance_to(Mundo.TORRES[i]))
	if perto < 32 and not Missoes.achada(MISSAO):
		Missoes.achar(MISSAO)
		campo.legenda.emit("DAVI — Uma torre de rádio, apagada. O quadro ainda tem luz.", 5.0)
		acertar()
	if Missoes.achada(MISSAO) and not Missoes.feita(MISSAO):
		Missoes.onde_torre = _mais_perto(q)
	for i in 3:
		if _luzes[i].visible:                        # rede fechada: a luz fica fixa e fraca
			var pisca := fmod(_t + i * 0.8, 2.4) < 0.55
			_luzes[i].light_energy = 1.4 if Missoes.rede == "fechada" else (9.0 if pisca else 0.0)
			(_bolas[i].material_override as StandardMaterial3D).emission_energy_multiplier = 1.6 if Missoes.rede == "fechada" else (6.0 if pisca else 0.6)
	if na_escada:
		_escalar(dt)
	if carga >= 0 and carga < CARGA:
		_carregar(dt, q)
	if guarda.ativo and carga < 0 and guarda.lugar().distance_to(q) > 95:
		guarda.recolher()
	guarda.sossego = campo._tregua > 0 or campo.bando.ativo or l.rui.em_cena() and carga < 0
	if embaixo > 0:
		_esperando(dt)
	if Missoes.rede == "aberta" and perto < 70:
		_chamar(dt, q)

func _quadro(i: int) -> void:
	if acesa(i):
		return
	var pode: bool = [campo.eventos.has("fusivel17"), carga >= CARGA, false][i]
	if pode:
		_ligar(i)
		return
	campo.davi._tocar(Kit.som("clique"), -4, 0.6)
	campo._dica["quadro%d" % i] = true
	campo.legenda.emit([
		"Falta o fusível. Há sangue no chão, e vai para dentro da mata.",
		"Sem energia. O gerador ao lado carrega a torre, mas faz barulho.\nHá uma cabine de concreto para se esconder.",
		"Tem energia, mas não tem sinal. O cabo está solto lá em cima."][i], 6.0)

func _pegou_fusivel() -> void:
	campo.eventos["fusivel17"] = true
	campo.davi._tocar(Kit.som("item"), -8, 1)
	acertar()
	campo.guardar()
	var esta := _cena
	await campo._esperar(1.2)
	if esta != _cena:
		return
	_ela.global_position = Vector3(MORTO.x, campo.altura(MORTO.x, MORTO.y) + 0.3, MORTO.y)
	_ela.stream = Kit.som("tecnico_volta")           # o radio dele, com a voz dele
	_ela.play()
	campo.legenda.emit("[rádio do morto] — Achei a torre. Já volto.", 4.0)
	await campo._esperar(4.6)
	if esta == _cena:
		campo.legenda.emit("DAVI — Ele está aqui. Quem está falando?", 4.0)

# ---------- torre leste: o gerador ----------

func _partida() -> void:
	motor.progresso = 0.0
	if carga >= 0:
		return
	carga = 0.0
	motor.ativo = false
	_t_ruido = 0.0
	_som.stream = Kit.som("gerador_liga")
	_som.play()
	campo._dizer("motor17", "Isso se ouve de longe. Espere escondido até a quinta luz acender.")
	if campo.fauna.ligados and not guarda.ativo:
		var longe := 0
		var q := Vector2(campo.davi.global_position.x, campo.davi.global_position.z)
		for k in RONDA.size():
			if q.distance_to(Vector2(RONDA[k][0], RONDA[k][1])) > q.distance_to(Vector2(RONDA[longe][0], RONDA[longe][1])):
				longe = k
		guarda.comecar(RONDA, longe)
		guarda.ativar(Vector3(RONDA[longe][0], 0, RONDA[longe][1]), campo.davi.global_position)
		guarda.falar("urro", 6)

func _carregar(dt: float, q: Vector2) -> void:
	carga += dt
	_t_ruido -= dt
	if not _som.playing or carga > 2.0 and _som.stream != Kit.som("gerador_loop"):
		_som.stream = Kit.som("gerador_loop")
		_som.play()
	if _t_ruido < 0:
		_t_ruido = 3.0
		Ruido.distrair(_som.global_position, 75.0, "gerador")
	_mostrar_carga(LESTE, int(carga / CARGA * 5))
	if q.distance_to(Mundo.TORRES[LESTE]) > FOGE_DAQUI:
		carga = -1.0
		_desligar_motor()
		motor.ativo = true
		_mostrar_carga(LESTE, 0)
		campo.legenda.emit("O gerador morreu lá atrás.", 4.0)
	elif carga >= CARGA:
		_desligar_motor()
		_mostrar_carga(LESTE, 5)
		campo.davi._tocar(Kit.som("clique"), -2, 1.2)
		campo.legenda.emit("O gerador parou. A torre tem carga: ligue no quadro.", 5.0)

func _desligar_motor() -> void:
	_som.stop()

# ---------- torre sul: a escada ----------

func _na_escada(de: float) -> void:
	var d: Davi = campo.davi
	if na_escada or not d.controle:
		return
	na_escada = true
	no_alto = false
	u = de
	d.set_physics_process(false)
	d.mov.vel = Vector2.ZERO
	d.mov.agachado = false
	d.baixo = false
	d.cam.yaw = 0.0
	d.rotation.y = 0.0
	acertar()
	if de < 1:
		campo._dizer("escada17", Idioma.t("Segure {W} para subir e {S} para descer."))
	else:
		u = ALTO - 0.05

func _escalar(dt: float) -> void:
	var d: Davi = campo.davi
	d._ferimentos(dt)
	var quer := Input.get_axis("tras", "frente") if d.controle else 0.0
	var antes := u
	u = clampf(u + SOBE * quer * dt * (1.0 if quer > 0 else 1.4), 0.0, ALTO)
	_passo += absf(u - antes)
	if _passo > 0.64:
		_passo = 0.0
		d._tocar(Kit.som("passo%d" % randi_range(1, 4)), -14, randf_range(1.2, 1.4))
	if embaixo > 0 and u < 4.0 and quer < 0:
		_bateu()
	d.global_position = grupos[SUL].global_position + Vector3(0, u + 0.05, PE)
	d.velocity = Vector3.ZERO
	if u >= ALTO:
		_sair(Vector3(0, ALTO + 0.05, 2.1))
		no_alto = true
		acertar()
		if not acesa(SUL):
			campo._dizer("vista17", "Daqui de cima só se vê mata. Nenhuma luz acesa.")
	elif u <= 0.0 and quer < 0:
		_sair(Vector3(0, 0.1, PE + 0.35))
		acertar()

func _sair(p: Vector3) -> void:
	na_escada = false
	var d: Davi = campo.davi
	var q := grupos[SUL].global_position + p
	if p.y < 1:
		q.y = maxf(q.y, campo.altura(q.x, q.z) + 0.05)
	d.global_position = q
	d.reset_physics_interpolation()
	if not d.morto:
		d.set_physics_process(true)

func _prendeu() -> void:
	cabo.progresso = 0.0
	if acesa(SUL) or not no_alto:
		return
	_ligar(SUL)

## Ela chama do pe da escada. Quem desce encontra; quem espera, nao.
func _chegou_embaixo() -> void:
	embaixo = ELA_FICA
	_t_ela = 0.0
	descer.ativo = true
	_ela.global_position = grupos[SUL].global_position + Vector3(1.2, 1.4, 5.0)

func _esperando(dt: float) -> void:
	embaixo -= dt
	_t_ela -= dt
	if _t_ela < 0 and embaixo > 3:
		_t_ela = 5.6
		_ela.stream = Kit.som("ela_desce")
		_ela.play()
		campo.legenda.emit("— Davi. Desce. Já passou.", 3.6)
	if embaixo <= 0:
		_ela.stream = Kit.som("folhas")
		_ela.play()
		campo.legenda.emit("Alguma coisa pesada sai andando pela mata. Depois, nada.", 5.0)

func _bateu() -> void:
	var d: Davi = campo.davi
	u = 6.0
	d.cam.tremor = maxf(d.cam.tremor, 1.0)
	_ela.stream = Kit.som("batida")
	_ela.play()
	campo.legenda.emit("Alguma coisa agarrou a escada. Não desça enquanto ela chama.", 5.0)
	d.ferir(1, grupos[SUL].global_position, "Quando a voz chama do escuro, espere ela ir embora.")

# ---------- as torres ligadas ----------

func _ligar(i: int) -> void:
	Missoes.torres |= 1 << i
	if not Missoes.achada(MISSAO):
		Missoes.achar(MISSAO)
	carga = -1.0
	_desligar_motor()
	campo.davi._tocar(Kit.som("torre_liga"), 0, 1)
	Missoes.avancar(MISSAO, Missoes.passo[MISSAO])
	acertar()
	if i == SUL:
		descer.ativo = false                         # um instante: a gravacao toca, e entao ela chama
	campo.guardar()
	_mensagem(i, Missoes.passo[MISSAO])

## As torres guardaram o que nunca conseguiram mandar: a ordem e a das noites, nao a das torres.
func _mensagem(i: int, n: int) -> void:
	var esta := _cena
	var fala: Array = [
		["lia_noite41", "[gravação] — Noite 41. Davi, aqui é a Lia. Estou viva.", 5.6, "DAVI — A torre guardou o que nunca conseguiu mandar.", 4.4],
		["lia_noite900", "[gravação] — Noite 900. Tem uma coisa aqui que fala como eu.", 5.8, "DAVI — Novecentas noites.", 3.4],
		["lia_naovem", "[gravação] — Se ela pedir para você vir, não sou eu. Não vem.", 6.0, "DAVI — Ela nunca me chamou. Nunca foi ela.", 4.4]][clampi(n - 1, 0, 2)]
	await campo._esperar(2.0)
	if esta != _cena or not is_inside_tree():
		return
	_falantes[i].stream = Kit.som(fala[0])
	_falantes[i].play()
	campo.legenda.emit(fala[1], fala[2] - 0.6)
	await campo._esperar(fala[2])
	if esta != _cena or not is_inside_tree():
		return
	campo.legenda.emit(fala[3], fala[4] - 0.4)
	await campo._esperar(fala[4])
	if esta != _cena or not is_inside_tree():
		return
	if i == SUL and (no_alto or na_escada):
		_chegou_embaixo()
		await campo._esperar(ELA_FICA + 5.0)
		if esta != _cena or not is_inside_tree():
			return
	if n >= 3:
		campo.legenda.emit("As três torres estão no ar. Qualquer quadro decide até onde a voz vai.", 6.0)

func _decidir(como: String) -> void:
	for i in 3:
		abrir[i].progresso = 0.0
		fechar[i].progresso = 0.0
	if Missoes.passo[MISSAO] != 3:
		return
	Missoes.rede = como
	campo.davi._tocar(Kit.som("batida"), -6, 1.2)
	Missoes.avancar(MISSAO, 3)
	acertar()
	campo.guardar()
	_t_chama = 9.0
	campo.legenda.emit("DAVI — Que alguém lá fora escute. Mesmo que ela use também." if como == "aberta" else "DAVI — Daqui ela não chama mais ninguém de fora.", 5.0)

## Rede aberta: ela tambem usa as torres, e a voz no alto-falante atrai quem caca.
func _chamar(dt: float, q: Vector2) -> void:
	_t_chama -= dt
	if _t_chama > 0:
		return
	_t_chama = 48.0
	var i := 0
	for k in 3:
		if q.distance_to(Mundo.TORRES[k]) < q.distance_to(Mundo.TORRES[i]):
			i = k
	_falantes[i].stream = Kit.som("radio_lia")
	_falantes[i].play()
	Ruido.distrair(grupos[i].global_position, 45.0, "voz")
	campo.legenda.emit("[torre] — Davi. Eu estou aqui embaixo. Vem me buscar.", 5.0)
