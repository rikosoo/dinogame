class_name Ultima
extends Mata
## Secundaria O Ninho Vazio: o ultimo ovo de uma chocadeira abandonada. Fora dela ele esfria, e so o calor das fendas
## da terra o mantem vivo. O ninho e guardado por um Triceratops, que nao come ninguem e ataca quem chega de pe.
## Com o ovo no lugar, quem fica quieto ve por que ele nunca saiu dali.

const MISSAO := "especie"
const ONDE := Aldeia.PLACA + Vector2(-9.5, 5.5)  # na aldeia
const INICIO := Vector2(0, 70)
const LAB := Vector2(0, 52)
const NINHO := Vector2(0, -50)
const SAIDA := Vector2(-1, -72)
const FENDAS := [Vector2(-6, 33), Vector2(-18, 15), Vector2(-4, 1), Vector2(14, -12), Vector2(3, -30)]
const PASTOS := [Vector2(9, -45), Vector2(-8, -57), Vector2(-9, -44)]
const RONDA := [[-24, 8], [-10, 22], [2, 8], [16, -4], [6, -14], [-8, 4]]
const PERTO := 3.2                               # do calor
const REGRA := "Ele guarda o ninho.\nVá agachado, quando ele estiver comendo ou de costas. Se ele bufar, recue."
const REGRA_DILO := "Com o ovo nos braços não dá para usar a lanterna.\nAgache no capim alto e deixe o Dilofossauro passar."
const REGRA_FRIO := "O ovo esfriou.\nVá de fenda em fenda. O vapor o aquece."
enum {PASTA, OLHA, INVESTE, VOLTA, CHEIRA, DEITA}

var pegar: Ponto
var por: Ponto
var ficha: Ponto
var tri: Vulto
var dilo: Cacador
var filhote: Vulto
var quente := 1.0
var modo := PASTA
var _tm := 0.0
var _pasto := 0
var _quieto := 0.0
var _mira := Vector3.ZERO
var _no_ninho: Node3D
var _luz_ovo: OmniLight3D
var _tic := 0.0
var _bufou := false

func _ready() -> void:
	numero = 31
	missao = MISSAO
	meia = 60.0
	z_sul = 94.0
	z_norte = -92.0
	seguro = INICIO
	livres = [[INICIO, 7.5], [LAB, 9.5], [Vector2(-8, 26), 12.0], [Vector2(-15, 10), 14.0], [Vector2(4, -4), 13.0], [Vector2(12, -14), 11.0], [Vector2(4, -29), 7.5], [NINHO, 19.0], [SAIDA, 6.0]]
	trilhas = [[INICIO, LAB, 4.0], [LAB, Vector2(-8, 26), 4.0], [Vector2(-8, 26), Vector2(-15, 10), 5.0], [Vector2(-15, 10), Vector2(4, -4), 5.0], [Vector2(4, -4), Vector2(12, -14), 5.0], [Vector2(12, -14), NINHO, 4.2], [NINHO, SAIDA, 3.6]]
	moitas = [[Vector2(-12, 21), 3.8], [Vector2(-22, 8), 4.0], [Vector2(-10, 6), 3.8], [Vector2(3, 3), 3.8], [Vector2(8, -7), 3.6], [Vector2(9, -20), 3.4], [Vector2(5, -36), 3.4], [Vector2(-5, -39), 3.4], [Vector2(6, -51), 2.6]]
	limpos = [[LAB, 6.5], [NINHO, 3.0]]
	encosta = 10.0
	_ar(Color(0.30, 0.30, 0.27), 0.019, Color(1.0, 0.86, 0.66), 1.0, Vector3(-0.7, 0.55, -0.3))
	_volume_nevoa(Vector3(120, 6, 190), Vector3(0, 2.0, 0), 0.07, 2.0, 0.0, Color(0.95, 0.90, 0.80))
	_solo(Color(1.05, 1.1, 0.75, 1.0), Color(1.5, 1.25, 0.95, 0.0))
	_montar_pecas()
	_chocadeira()
	_fendas()
	_ninho()
	_criar_davi(seguro, 0)
	_verde(Color(1.0, 1.05, 0.8), 560, 8500)
	tri = _novo("triceratops", _em(PASTOS[0]), 1.0)
	tri.desviar = desviar
	tri.corpo = 1.3
	tri.giro = 1.5
	filhote = _novo("parasaurolophus", _em(NINHO), 0.22)
	filhote.solido(false)
	branquear(filhote)
	dilo = _predador("dilophosaurus", RONDA, 3)
	dilo.dados.regra = REGRA_DILO
	davi.ferido.connect(_ferido_com_ovo)
	dilo.longe_de = [[INICIO, 14.0], [LAB, 9.0], [NINHO, 20.0]]
	Kit.fonte(self, "insetos_loop", -16).play()
	Kit.fonte(self, "vento_loop", -20).play()
	_comecou()

## A crista branca, que so essa especie tinha.
static func branquear(v: Vulto) -> void:
	for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var o := mi.get_active_material(i)
			if o is ShaderMaterial and o.get_shader_parameter("cor") is Color:
				var n := o.duplicate() as ShaderMaterial
				n.set_shader_parameter("cor", (o.get_shader_parameter("cor") as Color).lerp(Color(1.0, 0.97, 0.90), 0.75))
				mi.set_surface_override_material(i, n)

func _chocadeira() -> void:
	var az := Sala.velho("azulejo")
	var met := Sala.velho("metal")
	var conc := Sala.velho("concreto")
	var g := l._grupo(LAB)
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(s * 4.6, 1.5, 0), Vector3(0.25, 3.2, 8.2), az)
		for z: float in [-4.0, 4.0]:
			l._bloco(g, Vector3(s * 3.0, 1.5, z), Vector3(3.2, 3.2, 0.25), az)
	l._bloco(g, Vector3(0, 0.0, 0), Vector3(9.2, 0.12, 8.0), conc)
	l._bloco(g, Vector3(-1.6, 3.15, 0), Vector3(6.4, 0.16, 8.6), conc)          # o resto do teto caiu
	l._bloco(g, Vector3(3.4, 1.4, -0.6), Vector3(3.6, 0.14, 3.4), conc, false, Vector3(0.1, 0.3, 1.0))
	for k in 6:                                       # as gavetas apagadas, com as cascas
		var x := -3.6 if k < 3 else 3.6
		var z := -2.6 + (k % 3) * 2.4
		l._bloco(g, Vector3(x, 0.55, z), Vector3(1.2, 1.0, 1.6), met)
		var m := Kit.modelo("Ovo")
		m.scale = Vector3.ONE * 0.5
		m.position = Vector3(x, 1.06, z)
		m.rotation = Vector3(1.3, k, 0.2)
		g.add_child(m)
	var berco := l._grupo(LAB + Vector2(0, -1.2))
	l._bloco(berco, Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 1.0), met)
	l._roda(berco, Vector3(0, 0.95, 0), 0.42, 0.14, l._cor(Color(0.36, 0.28, 0.14), 0, 1.0))
	l._luz(berco, Vector3(0, 1.9, 0), Color(1.0, 0.56, 0.26), 1.6, 6.0, true)
	l._bola(berco, Vector3(0, 2.1, 0), 0.09, l._cor(Color(1.0, 0.55, 0.25), 3.5)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pegar = l._ponto(berco, Vector3(0, 1.05, 0), "Segure para pegar o ovo", 1.2, 2.4)
	var o := Kit.modelo("Ovo")
	o.scale = Vector3.ONE * 0.62
	pegar.add_child(o)
	pegar.usado.connect(_pegou)
	ficha = _papel(berco, Vector3(0.48, 0.96, 0.34), "Ler a ficha", "Chocadeira 3", ["“Parassaurolofo de crista branca. Restam nove ovos. Restam quatro. Resta um.”", "“Ele só vive enquanto a lâmpada durar. O vapor das fendas, no vale de trás, tem a temperatura certa.”", "“O bando deles sumiu. Mas o ninho ainda está lá, e o velho Tricerátopo não deixa ninguém chegar perto. Nunca entendi por quê.”"], func() -> void:
		if Missoes.avancar(MISSAO, 1):
			acertar())
	_placa_de_volta(INICIO + Vector2(2.4, 3), 0.0, "Segure para voltar à aldeia", "ALDEIA")

## O chao rachado e quente, com vapor que se ve de longe.
func _fendas() -> void:
	for q: Vector2 in FENDAS:
		var g := l._grupo(q)
		for k in 9:
			var a := k * TAU / 9
			var m := MeshInstance3D.new()
			m.mesh = Kit.malha("pedra1" if k % 2 else "pedra2")
			m.position = Vector3(cos(a) * 0.9, -0.12, sin(a) * 0.7)
			m.rotation.y = k * 1.9
			m.scale = Vector3.ONE * (0.20 + 0.07 * (k % 3))
			g.add_child(m)
		l._bloco(g, Vector3(0, 0.03, 0), Vector3(1.4, 0.05, 0.35), l._cor(Color(1.0, 0.32, 0.08), 1.6), false, Vector3(0, q.x, 0))
		l._luz(g, Vector3(0, 0.7, 0), Color(1.0, 0.50, 0.22), 1.5, 6.5)
		Vale.fumaca(g, Vector3(0, 0.1, 0), 0.35)
		var som := Kit.fonte3d(g, 18, -10)
		som.stream = Kit.som("gas_loop")
		som.play()

func _ninho() -> void:
	var g := l._grupo(NINHO)
	var n := Kit.modelo("Ninho")
	n.scale = Vector3.ONE * 1.1
	var palha := (Kit.material("folhas") as StandardMaterial3D).duplicate() as StandardMaterial3D      # capim seco: este ninho esta vazio ha anos
	palha.albedo_color = Color(0.62, 0.50, 0.32)
	palha.roughness = 1.0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = palha
	g.add_child(n)
	_obstaculo(NINHO.x, NINHO.y, 1.2)
	por = l._ponto(g, Vector3(0, 0.5, 0), "Segure para pôr o ovo no ninho", 1.4, 3.2)
	por.usado.connect(_pos)
	_no_ninho = Node3D.new()
	_no_ninho.position = Vector3(0, 0.22, 0)
	g.add_child(_no_ninho)
	var o := Kit.modelo("Ovo")
	o.scale = Vector3.ONE * 0.62
	_no_ninho.add_child(o)
	_luz_ovo = l._luz(g, Vector3(0, 1.2, 0), Color(1.0, 0.86, 0.66), 0.0, 4.0)
	# os ossos da mae, em volta do ninho: foi aqui que ela ficou
	var os := Kit.modelo("ossada")
	os.scale = Vector3.ONE * 0.5
	os.position = Vector3(5.6, 0, -3.4)
	os.rotation.y = 2.2
	g.add_child(os)
	_obstaculo(NINHO.x + 5.6, NINHO.y - 3.4, 1.8)
	var s := l._grupo(SAIDA, PI)
	fim_ = l._ponto(s, Vector3(0, 1.2, 0), "Segure para voltar à aldeia", 1.2, 2.4)
	l._bloco(fim_, Vector3(0, -0.2, 0), Vector3(0.12, 2.2, 0.12), Sala.velho("madeira"))
	l._bloco(fim_, Vector3(0, 0.65, 0.08), Vector3(1.5, 0.4, 0.06), Sala.velho("madeira"), false)
	l._placa(fim_, tr("ALDEIA"), Vector3(0, 0.65, 0.12), 0.0034, Color(0.88, 0.84, 0.70))
	fim_.usado.connect(func() -> void:
		fim_.progresso = 0.0
		Missoes.avancar(MISSAO, 6)
		_sair())

var fim_: Ponto

# ---------- estado ----------

func repor() -> void:
	super()
	var s := passo()
	if s == 3 and seguro.y > 40:                      # fechou o jogo no caminho: o ovo volta para a chocadeira
		Missoes.passo[MISSAO] = 2
		s = 2
	quente = 1.0
	_quieto = 0.0
	_bufou = false
	davi.carregar(s == 3)
	if s == 5:                                        # a parte de ficar quieto recomeca
		Missoes.passo[MISSAO] = 4
		s = 4
	if s >= 4:
		seguro = NINHO + Vector2(0, 6.5)
		davi.reviver(_em(seguro, 0.05), 0.0)
	dilo.recolher()
	if s <= 3:
		dilo.comecar(RONDA, 3 if seguro.y > 10 else 0)
		dilo.acordar(davi.global_position)
	tri._acao += 1
	tri.ocupado = false
	_pasto = 0
	tri.colocar(_em(PASTOS[0]), _em(PASTOS[0] + Vector2(3, -6)))
	_mudar(PASTA if s < 4 else CHEIRA if s < 6 else DEITA)
	filhote.visible = s >= 6
	_no_ninho.visible = s in [4, 5]
	if s >= 6:
		tri.colocar(_em(NINHO + Vector2(3.4, 0)), _em(NINHO))
		filhote.colocar(_em(NINHO + Vector2(-1.9, 1.9)), _em(NINHO + Vector2(0, 6)))
	acertar()

func acertar() -> void:
	var s := passo()
	ficha.ativo = s == 1
	pegar.ativo = s == 2
	pegar.visible = s <= 2
	por.ativo = s == 3
	volta.ativo = s <= 2
	fim_.ativo = s == 6
	_luz_ovo.light_energy = 0.0 if s < 4 else 0.7

func _mudar(m: int) -> void:
	modo = m
	_tm = 0.0

func levando() -> Array:
	return [tr("Calor do ovo: %d de 100") % roundi(quente * 100)] if passo() == 3 else []

func em_perigo() -> bool:
	return super() or modo in [OLHA, INVESTE]

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	match passo():
		1, 2: return LAB + Vector2(0, -0.4)
		3:
			for k in FENDAS.size():                   # a proxima fenda; perto da ultima, o ninho
				var f: Vector2 = FENDAS[k]
				if _andou < k + 1:
					return f
			return NINHO
		6: return SAIDA
	return Vector2.INF

var _andou := 0                                  # fendas em que ja se aqueceu

func folha() -> Dictionary:
	return {"area": Rect2(-44, -80, 88, 162), "mato": 70, "vias": trilhas.map(func(t: Array) -> Array: return [t[0], t[1]]), "marcas": [["Chocadeira", LAB], ["Ninho", NINHO]] + FENDAS.map(func(f: Vector2) -> Array: return ["Fenda", f]), "saidas": [["Aldeia do Rio", INICIO]]}

# ---------- acoes ----------

func _pegou() -> void:
	pegar.progresso = 0.0
	if not Missoes.avancar(MISSAO, 2):
		return
	_andou = 0
	quente = 1.0
	Diario.anotar("pega o ultimo ovo")
	davi.carregar(true)
	davi._tocar(Kit.som("item"), -6, 0.8)
	legenda.emit("Ainda está quente. Alguma coisa bate lá dentro. Leve de fenda em fenda, antes que esfrie.", 6.0)
	acertar()

func _pos() -> void:
	por.progresso = 0.0
	if not Missoes.avancar(MISSAO, 3):
		return
	davi.carregar(false)
	_no_ninho.visible = true
	_quieto = 0.0
	seguro = NINHO + Vector2(0, 6.5)
	davi._tocar(Kit.som("folhas"), -6, 0.8)
	tri._acao += 1
	tri.ocupado = false
	_mudar(CHEIRA)
	legenda.emit("Ele ouviu. Não corra. Dê três passos para trás e fique parado.", 5.0)
	acertar()

func _esfriou() -> void:
	davi.morto = true
	davi.controle = false
	davi.carregar(false)
	davi.morreu.emit(REGRA_FRIO)

func _physics_process(dt: float) -> void:
	_t += dt
	_tm += dt
	_pulsar(dt)
	if davi.morto:
		return
	var p := davi.global_position
	var q := Vector2(p.x, p.z)
	if passo() == 3:
		_calor(dt, q)
	_guarda(dt, p, q)

func _calor(dt: float, q: Vector2) -> void:
	for k in FENDAS.size():
		if q.distance_to(FENDAS[k]) < PERTO:
			quente = minf(1.0, quente + dt * 0.22)
			if quente > 0.95 and _andou < k + 1:
				_andou = k + 1
				seguro = Vector2(FENDAS[k]) + Vector2(1.6, 1.6)
				_dizer("fenda", "Quente de novo. Procure o próximo vapor.", 4.0)
			return
	var antes := quente
	quente -= dt / 38.0 * Nivel.sente()
	if Nivel.paz():
		quente = maxf(quente, 0.1)
	_tic -= dt
	if quente < 0.35 and _tic < 0:                    # dentro da casca, cada vez mais devagar
		_tic = lerpf(2.4, 1.1, quente / 0.35)
		_coracao.volume_db = -10
		_coracao.play()
	if antes >= 0.35 and quente < 0.35:
		legenda.emit("Está esfriando. Ache um vapor depressa.", 3.5)
	if quente <= 0:
		_esfriou()

func _ferido_com_ovo() -> void:
	if passo() == 3:
		quente = maxf(0.05, quente - 0.2)

## Ele so ataca quem ve chegando: de pe, correndo ou perto demais na frente dele.
func _notou(p: Vector3) -> bool:
	var d := tri.distancia(p)
	var frente := tri.frente().dot(((p - tri.global_position) * Vector3(1, 0, 1)).normalized())
	if davi.mov.correndo_de_fato():
		return d < 17
	if davi.mov.agachado:
		return d < (6.5 if frente > 0.2 else 2.6) and not na_moita(p)
	return d < (13.0 if frente > 0.0 else 7.0)

func _guarda(dt: float, p: Vector3, q: Vector2) -> void:
	match modo:
		PASTA:
			var a: Vector2 = PASTOS[_pasto]
			if not tri.ocupado and tri.distancia(_em(a)) > 1.8:
				tri.ir(_em(a), 1.5)
			elif not tri.ocupado:
				tri.parar()
				if _tm > 13.0:
					_tm = 0.0
					_pasto = (_pasto + 1) % PASTOS.size()
				else:
					tri.agir("Baixar", "mastiga", -4)
			if passo() == 3 and q.distance_to(NINHO) < 21:
				_dizer("espera", "Ele não come carne. Só não quer ninguém perto do ninho. Espere ele baixar a cabeça e vá agachado.", 6.5)
				if _notou(p):
					tri._acao += 1
					tri.ocupado = false
					tri.agir("Alerta", "bufo", 8)
					_bufou = true
					_mudar(OLHA)
					legenda.emit("Ele viu você. Recue devagar.", 2.5)
		OLHA:
			tri.rotation.y = rotate_toward(tri.rotation.y, atan2(-(p.x - tri.global_position.x), -(p.z - tri.global_position.z)), dt * 2.0)
			if _tm > 2.1:
				if _notou(p) and not Nivel.paz():
					var d := ((p - tri.global_position) * Vector3(1, 0, 1)).normalized()
					_mira = tri.global_position + d * (tri.distancia(p) + 5.0)
					tri._acao += 1
					tri.ocupado = false
					tri.falar("rosnado", 8)
					_mudar(INVESTE)
				elif _tm > 3.6:
					_mudar(PASTA)
		INVESTE:
			tri.giro = 0.7
			tri.ir(_mira, 8.4)
			if tri.distancia(p) < 4.0 and tri.frente().dot(((p - tri.global_position) * Vector3(1, 0, 1)).normalized()) > 0.5:      # os chifres chegam antes do corpo
				davi.ferir(Nivel.dano(2), tri.global_position, REGRA)
			if tri.distancia(_mira) < 2.0 or _tm > 3.0:
				tri.giro = 1.5
				tri.parar()
				_mudar(VOLTA)
		VOLTA:
			if _tm > 1.4:
				_mudar(PASTA)
		CHEIRA:
			if passo() == 4:
				var aqui := _em(NINHO + Vector2(4.4, -0.6))
				if tri.distancia(aqui) > 1.4:
					tri.ir(aqui, 2.2)
				else:
					tri.colocar(tri.global_position, _em(NINHO))
					Missoes.avancar(MISSAO, 4)
					tri.agir("Baixar", "bufo", 2)
					_quieto = 0.0
			elif passo() == 5:
				if davi.mov.velocidade() > 0.35:
					if _quieto > 1.0:
						tri.falar("bufo", 6)
						legenda.emit("Ele levanta a cabeça. Fique parado.", 3.0)
					_quieto = 0.0
				_quieto += dt
				if not tri.ocupado and _quieto < 5.0:
					tri.agir("Baixar", "", 0)
				if _quieto > 7.0:
					_nasceu()
		DEITA:
			if filhote.destino == Vector3.INF and _tm > 3.0:
				_tm = 0.0
				filhote.ir(_em(NINHO + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(2.6, 3.6)), 0.7)
			if not tri.ocupado and _rng.randf() < dt * 0.2:
				tri.agir("Baixar", "", 0)

func _nasceu() -> void:
	if not Missoes.avancar(MISSAO, 5):
		return
	_mudar(DEITA)
	_no_ninho.visible = false
	davi._tocar(Kit.som("gelo_quebra"), -8, 1.7)
	filhote.visible = true
	filhote.colocar(_em(NINHO + Vector2(-1.9, 1.9)), _em(NINHO + Vector2(0, 6)))
	filhote.agir("Alerta", "canto_filhote", 4)
	acertar()
	var esta := _cena
	legenda.emit("A casca se abre. Uma crista branca, do tamanho da sua mão.", 5.5)
	await _esperar(6.0)
	if esta == _cena and is_inside_tree():
		legenda.emit("O Tricerátopo põe a cabeça ao lado dele. Ele guardou esse ninho vazio por anos.", 6.0)

# ---------- na aldeia ----------

static func montar(a: Aldeia) -> void:
	if not Missoes.feita("caio"):
		return
	var l_ := a.l
	var g := l_._grupo(ONDE, 0.35)
	var mad := Sala.velho("madeira")
	l_._bloco(g, Vector3(0, 1.0, 0), Vector3(0.12, 2.2, 0.12), mad)
	l_._bloco(g, Vector3(0, 1.85, 0.08), Vector3(1.7, 0.40, 0.06), mad, false)
	l_._placa(g, l_.tr("CHOCADEIRA"), Vector3(0, 1.85, 0.12), 0.0032, Color(0.88, 0.84, 0.70))
	if Missoes.feita(MISSAO):                         # cresceu um pouco, e vem ate a cerca
		var f := a._novo("parasaurolophus", a._em(ONDE + Vector2(2.6, 2.4)), 0.24)
		f.solido(false)
		f.colocar(a._em(ONDE + Vector2(2.6, 2.4)), a._em(ONDE + Vector2(0, 8)))
		branquear(f)
		var c := l_._ponto(f, Vector3(0, 2.0, 0), "Segure para dar capim ao filhote", 0.9, 2.6)
		c.usado.connect(func() -> void:
			c.progresso = 0.0
			f.agir("Baixar", "canto_filhote", 0)
			a.legenda.emit("A crista já está maior que a sua mão.", 3.5))
		return
	var e := l_._ponto(g, Vector3(0, 1.2, 0.2), "Segure para ir à chocadeira", 1.2, 2.2)
	e.usado.connect(func() -> void:
		if a.em_cena or a.vigiando or a.vigilia.noite or a.de_mao or a.eventos.has("vai"):
			e.progresso = 0.0
			return
		a.eventos["vai"] = 31
		Missoes.achar(MISSAO)
		a.abrigar(ONDE + Vector2(0.6, 2.4))
		a.terminou.emit())

static func chamar(c: Regiao) -> void:
	Missoes.achar(MISSAO)
	c.legenda.emit("[rádio] — Aqui é da aldeia. Tem uma luz acesa na chocadeira velha, atrás do portão. Ninguém liga aquilo há anos.", 6.5)
