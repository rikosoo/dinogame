class_name Marcas
extends Mata
## Secundaria O Que Deixou Estas Marcas: uma ilha do pantano e um animal que nao esta no caderno. So observar.
## Ela bate tres vezes na madeira e escuta o que a batida devolve. Quem se mexe nessa hora, ela vem ver de perto.
## Nao fere: na terceira vez leva o jogador de volta para o bote. No fim, ele a ve bater em quatro pedras e esperar resposta.

const MISSAO := "marcas"
const ONDE := Vector2(37.2, -31.8)                   # no pantano, ao lado do bote da Genesis
const INICIO := Vector2(0, 74)
const BOTE := Vector2(-3.4, 80)
const POSTO := Vector2(-7, 60)
const LUGARES := [Vector2(15, 36), Vector2(-16, 18), Vector2(15, -6), Vector2(-14, -28)]
const VIGIA := Vector2(1, -58)                       # o esconderijo
const RODA := Vector2(0, -71)                        # as quatro pedras
const QUATRO := [Vector2(-3.4, 1.6), Vector2(-1.3, -1.6), Vector2(1.7, -1.5), Vector2(3.5, 1.8)]
const LONGES := [25.0, 15.0, 8.0]                    # a que distancia ela fica, conforme quantas vezes ele se mexeu
const ESCUTA := 3.6
const ANOTAR := ["Segure para anotar as pegadas", "Segure para anotar os riscos", "Segure para anotar os objetos", "Segure para anotar a gravação"]
const NOTAS := [
	"Pegadas compridas, de quem pisa devagar. Vão até uma árvore, param, e recomeçam na seguinte.",
	"Riscos na altura do meu peito. Sempre de três em três. Não é caça nem fome. Parece que ela conta.",
	"Botas aos pares. Um rádio. Um capacete. Tudo virado para o mesmo lado, como gente sentada à mesa.",
	"[gravação] — Três batidas. Quatro minutos de silêncio. Três batidas. E Ulisses, bem baixo: “Ela está esperando alguém responder.”"]
enum {ANDA, BATE, OUVE}

var ela: Vulto
var folha_: Ponto
var pontos_: Array[Ponto] = []
var bolsa: Ponto
var bater: Ponto
var bote: Ponto
var modo := ANDA
var chegou := 0                                      # quantas vezes ele se mexeu na hora errada
var falta := 10.0                                    # segundos ate a proxima mudanca
var vendo := -1.0                                    # a cena das pedras, vista do esconderijo
var _pedra_n := 0
var _mexeu := 0.0
var _batidas := 0
var _tb := 0.0
var _presente: Node3D
var _riscos: Node3D

func notas() -> int:
	var n := 0
	for k in 4:
		n += 1 if int(eventos.get("notas", 0)) & (1 << k) else 0
	return n

func piso(_p: Vector3) -> Array:
	return ["Lama", 0.8]

func _ready() -> void:
	numero = 39
	missao = MISSAO
	meia = 60.0
	z_sul = 108.0
	z_norte = -112.0
	seguro = INICIO
	livres = [[INICIO, 9.0], [POSTO, 6.0], [VIGIA, 6.0], [RODA, 13.0]]
	for q: Vector2 in LUGARES:
		livres.append([q, 9.0])
	trilhas = [[INICIO, Vector2(0, 54), 5.0], [Vector2(0, 54), LUGARES[0], 4.5], [LUGARES[0], LUGARES[1], 4.5], [LUGARES[1], LUGARES[2], 4.5], [LUGARES[2], LUGARES[3], 4.5], [LUGARES[3], VIGIA, 4.5], [VIGIA, RODA, 6.0]]
	limpos = [[POSTO, 3.2], [VIGIA, 2.4], [RODA, 6.0], [BOTE, 3.0]]
	for q: Vector2 in LUGARES:
		limpos.append([q, 2.2])
	encosta = 5.0
	_ar(Color(0.085, 0.120, 0.100), 0.034, Color(0.62, 0.84, 0.72), 0.85, Vector3(-0.4, 0.7, -0.6))
	_volume_nevoa(Vector3(118, 5, 216), Vector3(0, 1.2, -2), 0.12, 1.8, 0.0, Color(0.58, 0.80, 0.68))
	_solo(Color(0.62, 0.72, 0.50, 1.0), Color(0.70, 0.62, 0.50, 0.0), 2.4)
	_montar_pecas()
	_agua()
	_posto()
	_as_marcas()
	_vigia()
	_as_pedras()
	_o_bote()
	_criar_davi(seguro, 0)
	_verde(Color(0.72, 0.90, 0.66), 620, 7000)
	ela = _novo("imitadora", _em(Vector2(0, -90)), 1.05)
	ela.desviar = desviar
	ela.corpo = 0.4
	ela.giro = 5.0
	Kit.fonte(self, "vento_loop", -20).play()
	Kit.fonte(self, "insetos_loop", -24).play()
	_comecou()

# ---------- montagem ----------

func _agua() -> void:                                # pocas nas trilhas e agua fechada em volta do bote
	_criar_agua()
	_lago_mat.set_shader_parameter("cor", Color(0.030, 0.046, 0.028))
	_lago_mat.set_shader_parameter("horizonte", Color(0.100, 0.180, 0.140))
	_lago_mat.set_shader_parameter("alto", Color(0.022, 0.050, 0.045))
	var m := PlaneMesh.new()
	m.size = Vector2(meia * 2, z_sul - z_norte)
	m.material = _lago_mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = Vector3(0, -0.16, (z_sul + z_norte) / 2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _lampiao(g: Node3D, p: Vector3, forca := 1.2) -> void:
	l._bola(g, p, 0.07, l._cor(Color(1.0, 0.66, 0.30), 3.4)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l._roda(g, p - Vector3(0, 0.10, 0), 0.08, 0.04, Sala.velho("metal"))
	l._luz(g, p + Vector3(0, 0.25, 0), Color(1.0, 0.70, 0.40), forca, 6.5)

func _posto() -> void:
	var mad := Sala.velho("madeira")
	var g := l._grupo(POSTO, 0.9)
	for q: Array in [[Vector3(-1.5, 1.1, 0), Vector3(0.12, 2.4, 2.8)], [Vector3(0, 1.1, -1.4), Vector3(3.0, 2.4, 0.12)]]:
		l._bloco(g, q[0], q[1], mad)
	l._bloco(g, Vector3(0.1, 2.38, 0), Vector3(3.5, 0.10, 3.3), Sala.velho("telha"), false, Vector3(0, 0, -0.10))
	l._bloco(g, Vector3(1.5, 1.15, 1.35), Vector3(0.12, 2.5, 0.12), mad)
	l._bloco(g, Vector3(-0.9, 0.72, -0.6), Vector3(0.9, 0.08, 1.3), mad)
	_lampiao(g, Vector3(-1.1, 0.92, -1.0))
	l._bloco(g, Vector3(-1.0, 0.84, -0.1), Vector3(0.34, 0.16, 0.24), Navio._lata(Color(0.20, 0.23, 0.20)), false)
	folha_ = _papel(g, Vector3(-0.8, 0.78, -0.5), "Ler o caderno de Ulisses", "Caderno de Ulisses", ["“Não é nenhum dos que estão no caderno. Não deixa ossos, não deixa sangue. Deixa marcas, e sempre três.”", "“Ela não enxerga. Bate três vezes na madeira e escuta o que volta. Eu ouço as batidas e fico parado até passar.”", "“Se eu me mexo, ela vem olhar. Do jeito dela. Na terceira vez, acordei dentro do bote.”", "“Quatro lugares para anotar. Depois, o esconderijo do norte. Só olhar. Nunca tocar, nunca responder.”"], func() -> void:
		if Missoes.avancar(MISSAO, 1):
			abrigar(POSTO + Vector2(3.4, 1.0))
			falta = 7.0
			acertar()
			legenda.emit("Três batidas, e silêncio. Quando ouvir, não se mexa.", 5.0))

func _tres(g: Node3D, p: Vector3, giro := 0.0) -> void:
	for k in 3:
		l._bloco(g, p + Vector3(cos(giro), 0, -sin(giro)) * (k - 1) * 0.11, Vector3(0.026, 0.44 - 0.05 * absi(k - 1), 0.03), l._cor(Color(0.80, 0.72, 0.56), 0.10, 0.9), false, Vector3(0, giro, 0.10))

func _as_marcas() -> void:
	var lama := l._cor(Color(0.012, 0.014, 0.011), 0.0, 0.75)
	for k in 4:
		var c: Vector2 = LUGARES[k]
		var g := l._grupo(c)
		match k:
			0:
				for i in 9:
					var q := c + Vector2(-4.2 + i * 1.05, 0.42 * (1 if i % 2 else -1) + sin(i * 0.5) * 0.6)
					for d: float in [-0.10, 0.10]:
						var o := l._bola(self, _em(q + Vector2(0, d), 0.02), 0.09, lama)
						o.scale = Vector3(2.4, 0.16, 0.7)
						o.rotation.y = -d * 2.5
			1:
				for i in 3:
					var t := l._grupo(c + Vector2([-1.7, 0.0, 1.8][i], [0.4, -0.5, 0.5][i]))
					l._roda(t, Vector3(0, 1.5, 0), 0.27, 3.4, Sala.velho("madeira"))
					_obstaculo(t.position.x, t.position.z, 0.35)
					_tres(t, Vector3(0, 1.32, 0.27))
					_tres(t, Vector3(0, 0.72, 0.27))
			2:
				var couro := l._cor(Color(0.10, 0.065, 0.04), 0.0, 0.7)
				for i in 4:
					for d: float in [-0.13, 0.13]:
						l._bloco(g, Vector3(-1.5 + i + d, 0.16, 0), Vector3(0.14, 0.34, 0.15), couro, false)
						l._bloco(g, Vector3(-1.5 + i + d, 0.06, 0.10), Vector3(0.14, 0.12, 0.30), couro, false)
				l._bloco(g, Vector3(-0.5, 0.14, -0.75), Vector3(0.42, 0.26, 0.18), Navio._lata(Color(0.30, 0.30, 0.26)), false)
				l._bola(g, Vector3(0.7, 0.10, -0.75), 0.16, Navio._lata(Color(0.85, 0.66, 0.16)))
			3:
				l._bloco(g, Vector3(0, 0.40, 0), Vector3(0.7, 0.8, 0.5), Sala.velho("madeira"))
				l._modelo(g, "Gravador", Vector3(0, 0.82, 0), Vector3(0, 0.3, 0), 1.3)
				_obstaculo(c.x, c.y, 0.5)
				_tres(g, Vector3(0, 0.42, 0.27))
		var h := l._grupo(c + Vector2(1.7, 1.1) if k != 1 else c + Vector2(3.0, 1.2))
		l._bloco(h, Vector3(0, 0.55, 0), Vector3(0.05, 1.2, 0.05), Sala.velho("madeira"), false)
		_lampiao(h, Vector3(0, 1.24, 0), 1.3)
		var n := l._ponto(g, Vector3(0, 0.75, 0.3), ANOTAR[k], 2.2, 2.6)
		n.usado.connect(_anotar.bind(k))
		pontos_.append(n)

func _vigia() -> void:
	var mad := Sala.velho("madeira")
	var g := l._grupo(VIGIA)
	for x: float in [-1.45, 1.45]:
		l._bloco(g, Vector3(x, 0.9, 0), Vector3(0.10, 2.0, 2.0), mad)
	l._bloco(g, Vector3(0, 0.42, -1.0), Vector3(3.0, 1.0, 0.10), mad)
	l._bloco(g, Vector3(0, 1.86, -1.0), Vector3(3.0, 0.30, 0.10), mad)
	l._bloco(g, Vector3(0, 2.02, 0), Vector3(3.3, 0.08, 2.4), Sala.velho("telha"), false)

func _as_pedras() -> void:
	for k in 4:
		var q: Vector2 = RODA + QUATRO[k]
		var alto: float = [1.25, 1.10, 0.95, 0.70][k]
		var g := l._grupo(q, 0.22 * (k - 1.5))
		var laje := CylinderMesh.new()                 # pedra em pe, torta e mais fina em cima
		laje.radial_segments = 7
		laje.rings = 1
		laje.height = alto + 0.2
		laje.bottom_radius = 0.40
		laje.top_radius = 0.25
		var m := l._malha(g, laje, Vector3(0, alto / 2 - 0.1, 0), Kit.material("pedra"))
		m.scale.z = 0.62
		m.rotation = Vector3(0, 0.45, [0.03, -0.04, 0.04, -0.03][k])
		for i in 3:
			l._modelo(g, "pedra1", Vector3([-0.5, 0.45, 0.1][i], -0.05, [0.1, 0.2, -0.4][i]), Vector3(0, i * 2.1 + k, 0), 0.16 + 0.05 * i)
		_tres(g, Vector3(0, alto * 0.62, 0.23))
		_obstaculo(q.x, q.y, 0.5)
	var c := l._grupo(RODA + Vector2(0.2, 1.2))
	l._bloco(c, Vector3(0, 0.12, 0), Vector3(0.5, 0.26, 0.30), l._cor(Color(0.26, 0.20, 0.12), 0.05, 0.9), false)
	bolsa = _papel(c, Vector3(0, 0.28, 0), "Ler a última página", "Última página de Ulisses", ["“Quatro pedras. Uma para cada um que nasceu com ela, eu acho. Ela bate em todas e espera.”", "“Fiquei onze noites. Nenhuma pedra respondeu. Ela volta sempre.”", "“Se eu puser isto no caderno, alguém vem buscar. Então estas marcas não são de ninguém.”"], func() -> void:
		if Missoes.avancar(MISSAO, 4):
			acertar()
			legenda.emit("Ulisses parou de anotar. Dá para ir embora em silêncio. Ou não.", 5.5))
	bater = l._ponto(l._grupo(RODA + QUATRO[3] + Vector2(0, 0.5)), Vector3(0, 0.6, 0), "Segure para bater três vezes", 1.6, 2.2)
	bater.usado.connect(_responder)
	l._luz(self, _em(RODA, 4.2), Color(0.66, 0.92, 0.80), 3.2, 15.0)

func _o_bote() -> void:
	var mad := Sala.velho("madeira")
	var g := l._grupo(BOTE, 0.35)
	l._bloco(g, Vector3(0, 0.12, 0), Vector3(1.1, 0.08, 3.4), mad, false)
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(s * 0.58, 0.36, 0), Vector3(0.08, 0.5, 3.4), mad, false, Vector3(0, 0, -s * 0.2))
	for z: float in [-1.7, 1.7]:
		l._bloco(g, Vector3(0, 0.36, z), Vector3(1.2, 0.5, 0.08), mad, false)
	l._bloco(g, Vector3(0, 0.42, 0.3), Vector3(1.1, 0.06, 0.3), mad, false)
	_obstaculo(BOTE.x, BOTE.y, 0.9)
	_lampiao(g, Vector3(0.0, 0.62, -1.4), 1.4)
	volta = l._ponto(g, Vector3(0.5, 0.7, 0), "Segure para voltar ao pântano", 1.2, 2.8)
	volta.usado.connect(_sair)
	bote = l._ponto(g, Vector3(0.5, 0.7, -0.1), "Segure para ir embora", 1.6, 2.8)
	bote.usado.connect(_partir)
	_presente = Node3D.new()
	g.add_child(_presente)
	l._modelo(_presente, "Pedra", Vector3(0, 0.50, 0.3), Vector3(0, 0.6, 0), 1.6)
	_riscos = Node3D.new()
	g.add_child(_riscos)
	_tres(_riscos, Vector3(0.66, 0.44, 0.6), PI / 2)

# ---------- estado ----------

func repor() -> void:
	super()
	var p := passo()
	vendo = -1.0
	chegou = 0
	_mexeu = 0.0
	modo = ANDA
	falta = 8.0
	davi.controle = true
	ela._acao += 1
	ela.ocupado = false
	ela.parar()
	ela.visible = p in [2, 3]
	_por_longe()
	acertar()

func acertar() -> void:
	var p := passo()
	folha_.ativo = p == 1
	volta.ativo = p <= 1
	bote.ativo = p == 6
	bolsa.ativo = p == 4
	bater.ativo = p == 5
	_presente.visible = p == 6 and eventos.has("respondeu")
	_riscos.visible = p == 6 and not eventos.has("respondeu")
	for k in 4:
		pontos_[k].ativo = p == 2 and not int(eventos.get("notas", 0)) & (1 << k)

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	match passo():
		1: return POSTO
		2:
			for k in 4:
				if pontos_[k].ativo:
					return LUGARES[k]
		3: return VIGIA
		4: return RODA + Vector2(0.2, 1.2)
		5, 6: return BOTE
	return Vector2.INF

func levando() -> Array:
	var r := []
	if passo() == 2:
		r.append(tr("Lugares anotados: %d de 4") % notas())
	if modo != ANDA and passo() in [2, 3]:
		r.append(tr("Ela está escutando: não se mexa"))
	return r

func folha() -> Dictionary:
	return {"area": Rect2(-42, -96, 84, 190), "mato": 110, "vias": [[INICIO, Vector2(0, 54), LUGARES[0], LUGARES[1], LUGARES[2], LUGARES[3], VIGIA, RODA]], "marcas": [["Posto de Ulisses", POSTO], ["Esconderijo", VIGIA]], "saidas": [["O bote", BOTE]]}

func em_perigo() -> bool:
	return false

# ---------- ela ----------

## Um lugar livre, na distancia certa, de preferencia onde ele nao esta olhando.
func _por_longe() -> void:
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	var frente := -davi.cam.global_basis.z
	var olha := Vector2(frente.x, frente.z).normalized()
	var melhor := Vector2(0, -90)
	var nota := -INF
	for k in 40:
		var v := Vector2.from_angle(k * TAU / 20.0)
		var q: Vector2 = p + v * (LONGES[mini(chegou, 2)] + (4.0 if k > 19 else 0.0))
		var f := _fora(q.x, q.y)
		var n := -absf(minf(f + 1.0, 0.0) * 0.1) - maxf(0.0, f + 1.0) * 2.0 - v.dot(olha) * 3.0 + _rng.randf()
		if n > nota:
			nota = n
			melhor = q
	ela.colocar(_em(melhor), davi.global_position)

func _bater(db := 8.0) -> void:
	ela.falar("batida", db)

func _vez(dt: float) -> void:
	falta -= dt
	match modo:
		ANDA:
			var d := ela.distancia(davi.global_position)
			if ela.visible and d < LONGES[mini(chegou, 2)] * 0.55:      # ela nao deixa ninguem chegar perto
				if not davi.encara(ela.global_position + Vector3.UP, 0.5):
					_por_longe()
				elif ela.destino == Vector3.INF:
					var foge := ela.global_position + ((ela.global_position - davi.global_position) * Vector3(1, 0, 1)).normalized() * 12.0
					ela.ir(_em(Vector2(foge.x, foge.z)), 4.2)
			if falta <= 0:
				if ela.distancia(davi.global_position) > LONGES[mini(chegou, 2)] + 7.0 or not ela.visible:
					_por_longe()
				ela.parar()
				ela.visible = true
				modo = BATE
				_batidas = 0
				_tb = 0.0
		BATE:
			_tb -= dt
			ela.rotation.y = rotate_toward(ela.rotation.y, _para(davi.global_position), dt * 3.0)
			if _tb <= 0:
				if _batidas == 3:
					modo = OUVE
					falta = ESCUTA
					_mexeu = 0.0
					_dizer("bate", "Três batidas. Ela está escutando: não se mexa.", 3.5)
				else:
					_batidas += 1
					_tb = 0.62 if _batidas < 3 else 0.75      # a ultima deixa tempo de parar
					_bater()
		OUVE:
			var v := Vector2(davi.velocity.x, davi.velocity.z).length()
			_mexeu = _mexeu + dt if v > 0.35 or davi.mov.impacto > 3.0 else _mexeu
			if _mexeu > 0.45:
				_veio()
			elif falta <= 0:
				chegou = maxi(0, chegou - 1)
				eventos["parou"] = eventos.get("parou", 0) + 1
				_descansa()

func _para(p: Vector3) -> float:
	return atan2(-(p.x - ela.global_position.x), -(p.z - ela.global_position.z))

func _descansa() -> void:
	modo = ANDA
	falta = _rng.randf_range(9.0, 14.0) / Nivel.sente()

## Ele se mexeu: ela chega mais perto. Na terceira vez, o leva embora.
func _veio() -> void:
	eventos["mexeu"] = eventos.get("mexeu", 0) + 1
	chegou += 1
	if Nivel.paz():
		chegou = mini(chegou, 2)
	if chegou >= 3:
		_levar()
		return
	_descansa()
	falta = 6.5
	var p := davi.global_position
	var lado := ((ela.global_position - p) * Vector3(1, 0, 1)).normalized()
	var a: Vector3 = p + lado * LONGES[chegou]
	ela.falar("garra2", 6)
	ela.ir(_em(Vector2(a.x, a.z)), 4.2)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.25)
	legenda.emit("Ela ouviu você. Está mais perto." if chegou == 1 else "Ela está ao seu lado. Mais uma vez, e ela pega você.", 3.5)

func _levar() -> void:
	var esta := _cena
	modo = ANDA
	falta = 99.0
	davi.controle = false
	davi.velocity = Vector3.ZERO
	var f := -davi.cam.global_basis.z
	var q := davi.global_position + Vector3(f.x, 0, f.z).normalized() * 3.0
	ela.visible = true
	ela.colocar(_em(Vector2(q.x, q.z)), davi.global_position)
	ela.falar("garra3", 6)
	davi.cam.tremor = 0.7
	eventos["levou"] = eventos.get("levou", 0) + 1
	cinema.emit(true)
	legenda.emit("Ela encosta a mão no seu rosto. Devagar, como quem lê.", 4.0)
	await _esperar(4.2)
	if esta != _cena or not is_inside_tree():
		return
	cinema.emit(false)
	davi.reviver(_em(INICIO, 0.05), 0.0)
	repor()
	falta = 14.0
	legenda.emit("Você acorda ao lado do bote. Inteiro. Com lama no rosto, em forma de dedos.", 5.5)

# ---------- o que acontece ----------

func _anotar(k: int) -> void:
	pontos_[k].progresso = 0.0
	if passo() != 2 or int(eventos.get("notas", 0)) & (1 << k):
		return
	eventos["notas"] = int(eventos.get("notas", 0)) | (1 << k)
	davi._tocar(Kit.som("pagina"), -4, 1.0)
	guardar()
	seguro = LUGARES[k] + Vector2(0, 2.4)
	legenda.emit(NOTAS[k], 6.5 if k < 3 else 8.0)
	if notas() == 4:
		Missoes.avancar(MISSAO, 2)
	acertar()

func _comecar_a_ver() -> void:
	vendo = 0.0
	_pedra_n = 0
	chegou = 0
	modo = ANDA
	ela.visible = true
	ela.colocar(_em(RODA + Vector2(-9, -9)), _em(RODA))
	ela.ir(_frente_da_pedra(0), 1.5)
	legenda.emit("Alguma coisa branca sai do mato, do outro lado das pedras.", 4.5)

func _frente_da_pedra(k: int) -> Vector3:
	return _em(RODA + QUATRO[k] + (QUATRO[k] as Vector2).normalized() * 1.25)

func _ver(dt: float, p: Vector3) -> void:
	var la := Vector2(p.x, p.z).distance_to(VIGIA) < 2.2
	if vendo < 0:
		modo = ANDA
		falta -= dt
		if la and falta <= 0:
			_comecar_a_ver()
		elif la:
			_dizer("vigia", "Fique aqui dentro, sem se mexer.", 4.0)
		return
	vendo += dt
	if not la:
		_espantar("Você saiu do esconderijo. Ela sumiu no mato. Volte e espere.")
		return
	if _pedra_n >= 4:
		if vendo > 7.0 and ela.destino == Vector3.INF:
			ela.ir(_em(RODA + Vector2(8, -10)), 1.4)
		if vendo > 13.0:
			ela.visible = false
			vendo = -1.0
			Missoes.avancar(MISSAO, 3)
			abrigar(VIGIA + Vector2(0, 2.4))
			acertar()
			legenda.emit("Ela foi embora. Ninguém respondeu.", 4.0)
		return
	match modo:
		ANDA:
			if ela.distancia(_frente_da_pedra(_pedra_n)) < 0.8 or vendo > 16.0:
				ela.parar()
				modo = BATE
				_batidas = 0
				_tb = 0.9
		BATE:
			ela.rotation.y = rotate_toward(ela.rotation.y, _para(_em(RODA + QUATRO[_pedra_n])), dt * 4.0)
			_tb -= dt
			if _tb <= 0:
				if _batidas == 3:
					modo = OUVE
					falta = 4.4
					_mexeu = 0.0
				else:
					_batidas += 1
					_tb = 0.62 if _batidas < 3 else 0.75
					ela.falar("pedra_bate", 10)
					if _batidas == 1:
						ela.agir("Farejar")
		OUVE:
			falta -= dt
			if Vector2(davi.velocity.x, davi.velocity.z).length() > 0.35:
				_mexeu += dt
			if _mexeu > 0.3:
				_espantar("Ela ouviu você. Sumiu no mato. Fique parado e espere ela voltar.")
			elif falta <= 0:
				_pedra_n += 1
				vendo = 0.0
				modo = ANDA
				if _pedra_n < 4:
					ela.ir(_frente_da_pedra(_pedra_n), 1.4)
					if _pedra_n == 2:
						legenda.emit("Ela bate, inclina a cabeça e espera.", 4.0)
				else:
					legenda.emit("Na quarta pedra, a menor, ela fica mais tempo.", 5.0)

func _espantar(texto: String) -> void:
	eventos["espantou"] = eventos.get("espantou", 0) + 1
	vendo = -1.0
	falta = 7.0
	modo = ANDA
	_pedra_n = 0
	ela._acao += 1
	ela.ocupado = false
	ela.ir(_em(RODA + Vector2(-9, -11)), 4.2)
	ela.falar("garra1", 6)
	legenda.emit(texto, 4.5)

## Ulisses mandou nunca responder. Quem responde ganha companhia ate o bote.
func _responder() -> void:
	bater.progresso = 0.0
	if passo() != 5:
		return
	eventos["respondeu"] = true
	Missoes.avancar(MISSAO, 5)
	bater.ativo = false
	var esta := _cena
	for k in 3:
		davi._tocar(Kit.som("pedra_bate"), 2, 1.0)
		await _esperar(0.6)
	if esta != _cena or not is_inside_tree():
		return
	acertar()
	await _esperar(2.6)
	if esta != _cena or not is_inside_tree():
		return
	chegou = 1
	_por_longe()
	ela.visible = true
	ela.falar("pedra_bate", 10)
	legenda.emit("Do mato, três batidas. Pela primeira vez, alguém respondeu a ela.", 5.5)

## De volta ao bote ela so acompanha, de longe. Nao faz mal.
func _acompanhar(dt: float, p: Vector3) -> void:
	if not ela.visible or not eventos.has("respondeu"):
		return
	var d := ela.distancia(p)
	if d > 13.0:
		var lado := ((ela.global_position - p) * Vector3(1, 0, 1)).normalized()
		var a := p + lado * 10.0
		ela.ir(_em(Vector2(a.x, a.z)), 3.6)
	elif ela.destino == Vector3.INF:
		ela.rotation.y = rotate_toward(ela.rotation.y, _para(p), dt * 3.0)
	falta -= dt
	if falta <= 0:
		falta = 12.0
		_bater(4.0)

func _partir() -> void:
	bote.progresso = 0.0
	if passo() != 6 or eventos.has("fim"):
		return
	bote.ativo = false
	davi.controle = false
	legenda.emit("Há uma pedra no banco do bote, posta com cuidado. Ainda está morna." if eventos.has("respondeu") else "Três riscos novos na madeira do bote. Não estavam aí quando você chegou.", 5.5)
	await _esperar(5.6)
	Missoes.avancar(MISSAO, 6)
	_sair()

func _process(_dt: float) -> void:
	_lago_mat.set_shader_parameter("agora", Time.get_ticks_msec() / 1000.0)

func _physics_process(dt: float) -> void:
	_t += dt
	if davi.morto or not davi.controle:
		return
	var p := davi.global_position
	match passo():
		2: _vez(dt)
		3:
			if Vector2(p.x, p.z).distance_to(VIGIA) < 12.0 or vendo >= 0:
				_ver(dt, p)
			else:
				_vez(dt)
		5:
			if Vector2(p.x, p.z).distance_to(RODA) > 14.0:      # foi embora sem responder
				Missoes.avancar(MISSAO, 5)
				abrigar(VIGIA + Vector2(0, 2.4))
				acertar()
				legenda.emit("Você não respondeu. Atrás de você, três batidas. Depois, mais três.", 5.5)
				davi._tocar(Kit.som("pedra_bate"), -8, 0.8)
		6: _acompanhar(dt, p)
	if modo == OUVE:
		_bate -= dt
		if _bate <= 0:
			_bate = 0.75
			_coracao.volume_db = -9
			_coracao.play()

# ---------- no pantano ----------

static func montar(c: Regiao) -> void:
	if Missoes.feita(MISSAO):
		return
	var l_: Lugares = c.l
	var g := l_._grupo(ONDE)
	for k in 3:
		l_._bloco(g, Vector3(0.25 + (k - 1) * 0.11, 0.62, 0.05), Vector3(0.026, 0.40, 0.03), l_._cor(Color(0.80, 0.72, 0.56), 0.15, 0.9), false, Vector3(0, 0, 0.1))
	l_._bloco(g, Vector3(0.25, 0.45, 0), Vector3(0.5, 1.1, 0.08), Sala.velho("madeira"), false)
	l_._luz(g, Vector3(0.2, 1.6, 0.9), Color(1.0, 0.72, 0.42), 1.0, 6.0)
	var e := l_._ponto(g, Vector3(0.25, 0.85, 0.1), "Segure para sair de bote", 1.0, 2.6)
	e.usado.connect(func() -> void:
		e.progresso = 0.0
		if c.em_perigo() or c.eventos.has("vai"):
			return
		c.eventos["vai"] = 39
		Missoes.achar(MISSAO)
		c.abrigar(ONDE + Vector2(-1.2, -0.8))
		c.terminou.emit())

static func chamar(c: Regiao) -> void:
	Missoes.achar(MISSAO)
	c.legenda.emit("[rádio] — Posto de escuta do pântano. O bote da ilha do leste apareceu riscado. Três riscos. Ninguém aqui tem essas mãos.", 7.0)
