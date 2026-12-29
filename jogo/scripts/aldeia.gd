class_name Aldeia
extends Vale
## O fim do Vale: a gente que sobrou. Missao 5 (Os Que Ficaram): aprender os chamados e ficar de vigia
## uma noite. Missao 6 (O Ninho): tirar Caio do meio dos Triceratops sem correr.
## Dia e noite dependem so de _escuro: 0 e a manha, 1 e a noite fechada.

const CENTRO := Vector2(16, -205)
const RAIO := 30.0                              # a cerca
const TORRE := Vector2(7, -197)
const ALTO := 6.5                               # o piso da torre
const PASTO := Vector2(25, -204)                # onde a manada passa a noite
const FOGO := Vector2(12, -211)
const ENFERMARIA := Vector2(4, -226)
const CHEGADA := Vector2(8.0, -146)
const PLACA := CENTRO + Vector2(5.2, RAIO + 4)     # a placa da cidade, do lado de fora do portao
const CASAS := [[-2.85, 23.0, 5.0, 4.4], [2.75, 23.0, 4.6, 4.4], [0.75, 23.5, 5.0, 4.6], [2.05, 24.0, 4.4, 4.0], [-0.75, 23.5, 5.2, 4.4]]      # angulo, distancia, largura, fundo
const LADOS := {"norte": Vector2(0, -1), "leste": Vector2(1, 0), "sul": Vector2(0, 1)}
const CORES := {"norte": Color(0.35, 0.55, 0.85), "leste": Color(0.9, 0.75, 0.25), "sul": Color(0.85, 0.25, 0.2)}
## A noite: quem vem e de que lados. O ultimo trecho nao tem bicho nenhum.
const NOITE := [["deinonychus", 1], ["dilophosaurus", 1], ["carnotaurus", 1], ["", 0]]
const ERROS := 3
const QUEIMA := 12.0
const RECARGA := 5.0
const SEGUE := 12.0                             # a que distancia Caio solta a mao

signal salvar

var l := Lugares.new()
var vigilia := Vigilia.new()
var tome: Vulto
var nilda: Vulto
var caio: Vulto
var gente: Array[Vulto] = []
var paras: Array[Vulto] = []
var falar_tome: Ponto
var falar_nilda: Ponto
var subir: Ponto
var descer: Ponto
var descanso: Ponto
var curativos: Ponto
var lamparina: Ponto
var mao_caio: Ponto
var volta: Ponto
var saida: Ponto
var travessa: Ponto
var cordas := {}                                # lado -> Ponto
var fogueiras := {}                             # lado -> {luz, chama, t}
var no_alto := false
var em_cena := false
var acesa := true                               # a lamparina da torre
# a vigia
var vigiando := false
var turno := 0
var erros := 0
var vindo: Array[Dictionary] = []               # {v, lado, t}
var recarga := 0.0
var treinando := false                          # a aula de Nilda, de dia
var calou := false                              # a hora em que tudo para
var exposto := 0.0
var quieto := 0.0
# Caio
var de_mao := false
var chamado := 0                                # quantas vezes a voz ja chamou por ele
var seguro := CHEGADA
var _escuro := 0.0
var _t := 0.0
var _t_onda := 0.0
var _pausa := 0.0
var _voz_t := 0.0
var _corre := 0.0
var _cena := 0
var _dica := {}
var _lua := DirectionalLight3D.new()
var _luz_torre: OmniLight3D
var _fogo: OmniLight3D
var _insetos: AudioStreamPlayer
var _fala: AudioStreamPlayer3D
var _vulto_branco: Vulto
var _obst := {}
var _sorte := RandomNumberGenerator.new()

# ---------- o lugar ----------

func _init() -> void:
	norte = -248.0
	bravos = true

func _tracar_caminho() -> void:
	super()
	caminho.append(Vector3(6, 1.0, -168))
	caminho.append(Vector3(CENTRO.x, 1.2, CENTRO.y + RAIO + 2))
	caminho.append(Vector3(CENTRO.x - 2, 1.2, CENTRO.y + 10))

func _aplainar(h: float, x: float, z: float) -> float:
	return lerpf(1.2, h, smoothstep(31.0, 38.0, Vector2(x, z).distance_to(CENTRO)))

func _livre(p: Vector2) -> bool:
	if p.distance_to(CENTRO) < RAIO + 11:
		return false
	for q: String in LADOS:                          # nada tampa a vista da torre para as fogueiras
		var de: Vector2 = CENTRO + LADOS[q] * RAIO
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, de, de + LADOS[q] * 48.0)) < 7:
			return false
	return p.distance_to(_campina()) >= 18

func _com_capim(p: Vector2) -> bool:
	if p.distance_to(FOGO) < 4.5 or p.distance_to(TORRE) < 2.2 or absf(p.x - ENFERMARIA.x) < 4.9 and absf(p.y - ENFERMARIA.y) < 3.4:
		return false
	return not CASAS.any(func(q: Array) -> bool: return p.distance_to(CENTRO + Vector2.from_angle(q[0]) * q[1]) < 3.5)

func folha() -> Dictionary:
	var casas := CASAS.map(func(q: Array) -> Vector2: return CENTRO + Vector2.from_angle(q[0]) * q[1])
	var s := [["Floresta dos Sussurros", CHEGADA + Vector2(2.6, 3)]]
	if Missoes.feita("caio"):
		s.append(["Cidade Abandonada", PLACA])
	return {"area": Rect2(-62, -246, 190, 186), "mato": 70, "agua": [_rio_no_mapa(-245, -58)], "vias": [caminho.map(func(q: Vector3) -> Vector2: return Vector2(q.x, q.z))],
		"cercas": [[CENTRO, RAIO]], "casas": casas, "marcas": [["Torre", TORRE], ["Enfermaria", ENFERMARIA], ["Três chifres", _campina()]], "saidas": s}

func _onde_nasce() -> Vector2:
	return CHEGADA

func _comecar() -> void:
	_sorte.randomize()
	l.campo = self
	for q: Node in [l.crias, l.chifres, l.guia, l.torres, l.eremita, l.promessa, l.cinco, l.rui, l.balsa, l.minas, l.teatro, l.gigante]:      # aqui so servem as pecas de montar
		q.free()
	add_child(l)
	_lua.light_color = Color(0.62, 0.78, 0.95)
	_lua.light_energy = 0.0
	_lua.shadow_enabled = true
	_lua.directional_shadow_max_distance = 90
	_lua.look_at_from_position(Vector3(-0.5, 0.9, -0.5) * 50, Vector3.ZERO)
	add_child(_lua)
	_cerca()
	_torre()
	_casas()
	_fogueiras()
	_gente()
	Caos.aldeia(l, self, _em)
	vigilia.a = self
	vigilia.l = l
	add_child(vigilia)
	vigilia.montar()
	Isca.montar(self)
	Ultima.montar(self)
	_insetos = Kit.fonte(self, "insetos_loop", -60)
	_insetos.play()
	_aves.volume_db = -17
	chifres.manso = 0.30
	volta = l._ponto(l._grupo(CHEGADA + Vector2(2.6, 3)), Vector3(0, 1.0, 0), "Segure para voltar à floresta", 1.2, 2.0)
	l._bloco(volta, Vector3(0, -0.2, 0), Vector3(0.12, 1.8, 0.12), Sala.velho("madeira"))
	l._bloco(volta, Vector3(0.02, 0.5, 0), Vector3(0.18, 0.15, 0.18), Kit.material("iara_pano"), false)
	volta.usado.connect(func() -> void:
		if em_cena or vigiando or vigilia.noite or de_mao:
			volta.progresso = 0
			return
		eventos["floresta"] = true
		terminou.emit())
	var placa := l._grupo(PLACA)
	l._bloco(placa, Vector3(0, 1.0, 0), Vector3(0.14, 2.2, 0.14), Sala.velho("madeira"))
	l._bloco(placa, Vector3(0, 1.85, 0.08), Vector3(1.5, 0.42, 0.06), Sala.velho("madeira"), false)
	l._placa(placa, tr("CIDADE"), Vector3(0, 1.85, 0.12), 0.0034, Color(0.88, 0.84, 0.70))
	saida = l._ponto(placa, Vector3(0, 1.2, 0.2), "Segure para ir à cidade", 1.2, 2.2)
	saida.usado.connect(func() -> void:
		if em_cena or vigiando or vigilia.noite or de_mao:
			saida.progresso = 0
			return
		eventos["cidade"] = true
		terminou.emit())
	travessa = l.tabuleta(PLACA + Vector2(2.4, 0.4), -0.25)
	travessa.usado.connect(func() -> void:
		if em_cena or vigiando or vigilia.noite or de_mao:
			travessa.progresso = 0
			return
		eventos["travessa"] = true
		terminou.emit())
	if Missoes.feita("avisou"):
		Missoes.achar("antes")
	if not Missoes.achada("ficaram"):
		Missoes.achar("ficaram")
	elif Missoes.feita("ficaram") and not Missoes.feita("caio"):
		Missoes.achar("caio")
	elif Missoes.feita("caio"):
		Missoes.achar("estrada")
	Missoes.seguida = "silencio" if Missoes.achada("silencio") and not Missoes.feita("silencio") else "voz" if Missoes.achada("voz") and not Missoes.feita("voz") else "cartoes" if Missoes.achada("cartoes") and not Missoes.feita("cartoes") else "extincao" if Missoes.achada("extincao") and not Missoes.feita("extincao") else "abrigo" if Missoes.achada("abrigo") and not Missoes.feita("abrigo") else "antenas" if Missoes.achada("antenas") and not Missoes.feita("antenas") else "nuvens" if Missoes.achada("nuvens") and not Missoes.feita("nuvens") else "represa" if Missoes.achada("represa") and not Missoes.feita("represa") else "cheia" if Missoes.achada("cheia") and not Missoes.feita("cheia") else "dentro" if Missoes.achada("dentro") and not Missoes.feita("dentro") else "submerso" if Missoes.achada("submerso") and not Missoes.feita("submerso") else "pantano" if Missoes.achada("pantano") and not Missoes.feita("pantano") else "navio" if Missoes.achada("navio") and not Missoes.feita("navio") else "refeitorio" if Missoes.achada("refeitorio") and not Missoes.feita("refeitorio") else "sirene" if Missoes.achada("sirene") and not Missoes.feita("sirene") else "avisou" if Missoes.achada("avisou") and not Missoes.feita("avisou") else "avenida" if Missoes.achada("avenida") and not Missoes.feita("avenida") else "mesa" if Missoes.achada("mesa") and not Missoes.feita("mesa") else "estrada" if Missoes.achada("estrada") else ("caio" if Missoes.achada("caio") else "ficaram")
	if Missoes.passo["antes"] == 12:                     # veio da cidade com a fita
		Missoes.seguida = "antes"
	repor()

func _obstaculo(x: float, z: float, r: float) -> void:
	var c := Vector2i(floori(x / 4), floori(z / 4))
	if not _obst.has(c):
		_obst[c] = []
	_obst[c].append(Vector3(x, z, r))

func _tronco_fisico(corpo: StaticBody3D, x: float, z: float, e: float) -> void:
	super(corpo, x, z, e)
	_obstaculo(x, z, 0.3)

func desviar(p: Vector3, raio: float) -> Vector3:
	var c := Vector2i(floori(p.x / 4), floori(p.z / 4))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for o: Vector3 in _obst.get(c + Vector2i(i, j), []):
				var d := Vector2(p.x - o.x, p.z - o.y)
				var folga := raio + o.z - d.length()
				if folga > 0:
					var n := d.normalized() if d.length() > 0.001 else Vector2.RIGHT
					d = n * folga + n.orthogonal() * 0.03
					p += Vector3(d.x, 0, d.y)
	return p

func _em(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, altura(q.x, q.y) + y, q.y)

## Estacas em roda, com a porta ao sul. O desenho e um so; quem barra sao caixas por dentro.
func _cerca() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var m := CylinderMesh.new()
	m.bottom_radius = 0.15
	m.top_radius = 0.05
	m.height = 3.2
	m.radial_segments = 7
	m.material = Sala.velho("madeira")
	mm.mesh = m
	var onde: Array[Transform3D] = []
	var n := 520
	for i in n:
		var a := TAU * i / n
		var fora := absf(wrapf(a - PI / 2, -PI, PI)) * RAIO
		if fora < 2.6:
			continue
		var p := CENTRO + Vector2.from_angle(a) * RAIO
		var b := Basis.from_euler(Vector3(_sorte.randf_range(-0.05, 0.05), a, _sorte.randf_range(-0.05, 0.05)))
		onde.append(Transform3D(b.scaled(Vector3(1, _sorte.randf_range(0.86, 1.08), 1)), _em(p, 0.75)))
	mm.instance_count = onde.size()
	for i in onde.size():
		mm.set_instance_transform(i, onde[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
	for i in 48:
		var a := TAU * (i + 0.5) / 48
		if absf(wrapf(a - PI / 2, -PI, PI)) * RAIO < 3.6:
			continue
		var p := CENTRO + Vector2.from_angle(a) * RAIO
		_parede(_em(p, 2.0), Vector3(0.35, 6, TAU * RAIO / 48 + 0.1), -a)
	var g := l._grupo(CENTRO + Vector2(0, RAIO))
	for x: float in [-2.8, 2.8]:
		l._bloco(g, Vector3(x, 2.2, 0), Vector3(0.32, 5.0, 0.32), Sala.velho("madeira"))
		l._luz(g, Vector3(x, 2.6, 0.6), Color(1, 0.62, 0.28), 0.8, 5.0)
		l._bloco(g, Vector3(x, 2.5, 0.35), Vector3(0.16, 0.24, 0.16), l._cor(Color(1, 0.62, 0.28), 2.2), false)
	l._bloco(g, Vector3(0, 4.3, 0), Vector3(6.6, 0.24, 0.24), Sala.velho("madeira"), false)
	for k in 5:
		l._bloco(g, Vector3(-1.8 + k * 0.9, 3.85, 0), Vector3(0.05, 0.6 + 0.15 * (k % 2), 0.03), Kit.material("osso" if k % 2 else "iara_pano"), false)

func _torre() -> void:
	var g := l._grupo(TORRE)
	var mad := Sala.velho("madeira")
	for x: float in [-1.7, 1.7]:
		for z: float in [-1.7, 1.7]:
			l._bloco(g, Vector3(x, (ALTO + 2.2) / 2, z), Vector3(0.2, ALTO + 3.2, 0.2), mad)
	for k in 9:
		l._bloco(g, Vector3(-1.76 + k * 0.44, ALTO - 0.08, 0), Vector3(0.40, 0.12, 3.8), mad, false)
	var piso_ := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(3.9, 0.3, 3.9)
	f.shape = s
	piso_.position = Vector3(0, ALTO - 0.15, 0)
	piso_.add_child(f)
	g.add_child(piso_)
	for q: Array in [[Vector3(0, 0, -1.8), Vector3(3.8, 0.1, 0.1)], [Vector3(0, 0, 1.8), Vector3(3.8, 0.1, 0.1)], [Vector3(-1.8, 0, 0), Vector3(0.1, 0.1, 3.8)], [Vector3(1.8, 0, 0), Vector3(0.1, 0.1, 3.8)]]:
		for y: float in [0.5, 0.95]:
			l._bloco(g, q[0] + Vector3(0, ALTO + y, 0), q[1], mad, false)
		var c := StaticBody3D.new()                      # ninguem cai de la
		c.set_meta("invisivel", true)
		var cf := CollisionShape3D.new()
		var cs := BoxShape3D.new()
		cs.size = Vector3(maxf(q[1].x, 0.15), 3.0, maxf(q[1].z, 0.15))
		cf.shape = cs
		c.position = q[0] + Vector3(0, ALTO + 1.5, 0)
		c.add_child(cf)
		g.add_child(c)
	l._bloco(g, Vector3(0, ALTO + 2.7, -1.05), Vector3(4.6, 0.08, 2.5), mad, false, Vector3(-0.35, 0, 0))
	l._bloco(g, Vector3(0, ALTO + 2.7, 1.05), Vector3(4.6, 0.08, 2.5), mad, false, Vector3(0.35, 0, 0))
	for k in int(ALTO / 0.42):                         # a escada
		l._bloco(g, Vector3(0, 0.3 + k * 0.42, 2.02), Vector3(0.7, 0.07, 0.07), mad, false)
	for x: float in [-0.38, 0.38]:
		l._bloco(g, Vector3(x, ALTO / 2 + 0.1, 2.02), Vector3(0.08, ALTO + 0.4, 0.08), mad, false)
	subir = l._ponto(g, Vector3(0, 1.0, 2.4), "Subir na torre", 0.0, 1.7)
	subir.usado.connect(_subir)
	descer = l._ponto(g, Vector3(-1.2, ALTO + 0.9, 1.2), "Descer da torre", 0.0, 1.95)
	descer.usado.connect(_descer)
	for q: String in LADOS:
		var d := Vector3(LADOS[q].x, 0, LADOS[q].y)
		var c := l._ponto(g, d * 1.45 + Vector3(0, ALTO + 1.15, 0), {"norte": "Puxar a corda: fogueira do norte", "leste": "Puxar a corda: fogueira do leste", "sul": "Puxar a corda: fogueira do sul"}[q], 0.0, 1.95)
		l._bloco(c, Vector3(0, 0.6, 0), Vector3(0.05, 1.9, 0.05), l._cor(CORES[q].darkened(0.3)), false)
		l._bloco(c, Vector3(0, -0.25, 0), Vector3(0.13, 0.22, 0.13), l._cor(CORES[q], 0.25), false)
		l._placa(c, tr("N L S O").split(" ")[["norte", "leste", "sul"].find(q)], d * 0.28 + Vector3(0, -0.05, 0), 0.0042, CORES[q].lightened(0.3), Vector3(0, atan2(-d.x, -d.z), 0))
		c.usado.connect(_puxar.bind(q))
		cordas[q] = c
	lamparina = l._ponto(g, Vector3(-1.45, ALTO + 1.25, 0), "Apagar a lamparina", 0.0, 1.95)
	l._bloco(lamparina, Vector3.ZERO, Vector3(0.18, 0.28, 0.18), l._cor(Color(1, 0.66, 0.32), 2.5), false)
	_luz_torre = l._luz(lamparina, Vector3(0.25, 0.1, 0), Color(1, 0.66, 0.32), 1.5, 7.0)
	lamparina.usado.connect(func() -> void: _acender(not acesa))

func _casas() -> void:
	var mad := Sala.velho("madeira")
	for q: Array in CASAS:
		var p: Vector2 = CENTRO + Vector2.from_angle(q[0]) * q[1]
		var g := l._grupo(p, atan2(CENTRO.x - p.x, CENTRO.y - p.y))
		_casa(g, q[2], q[3], mad)
	# a enfermaria: parede de painel velho, luz branca demais, cabo grosso que entra no chao
	var g := l._grupo(ENFERMARIA)
	var apagada: bool = Missoes.final == "silencio" and Missoes.finais.has("silencio")      # ele cortou a energia
	_casa(g, 8.4, 5.0, Sala.velho("azulejo"), Color(1.0, 0.62, 0.28) if apagada else Color(0.80, 0.93, 1.0), 0.45 if apagada else 2.0)
	l._bloco(g, Vector3(0, 2.75, 2.62), Vector3(0.9, 0.9, 0.05), l._cor(Color(0.75, 0.75, 0.72)), false)
	l._bloco(g, Vector3(0, 2.75, 2.66), Vector3(0.62, 0.18, 0.03), l._cor(Color(0.7, 0.10, 0.08), 0.3), false)
	l._bloco(g, Vector3(0, 2.75, 2.66), Vector3(0.18, 0.62, 0.03), l._cor(Color(0.7, 0.10, 0.08), 0.3), false)
	for k in 3:
		l._roda(g, Vector3(4.55, 0.10 + k * 0.17, -0.6 + k * 0.1), 0.085, 2.2, Sala.velho("escuro")).rotation = Vector3(PI / 2, 0.5, 0)
		l._bloco(g, Vector3(5.1, 0.1, 0.4 + k * 0.22), Vector3(1.6, 0.13, 0.13), Sala.velho("escuro"), false, Vector3(0, 0, -0.12))
	var z := Kit.fonte3d(g, 26, -13)
	z.stream = Kit.som("gerador_loop")
	if not apagada:
		z.play()
	l._modelo(g, "Mesa", Vector3(-2.6, 0, -1.0), Vector3(0, 0.2, 0))
	l._modelo(g, "Armario", Vector3(2.8, 0, -1.6), Vector3.ZERO)
	for x: float in [-1.0, 1.0]:                           # camas
		l._bloco(g, Vector3(x, 0.4, -1.3), Vector3(0.9, 0.12, 1.9), l._cor(Color(0.62, 0.62, 0.58)))
		l._bloco(g, Vector3(x, 0.52, -2.0), Vector3(0.6, 0.12, 0.35), l._cor(Color(0.75, 0.74, 0.68)), false)
	curativos = l._ponto(g, Vector3(-2.6, 1.0, -0.9), "Segure para pegar os curativos", 0.8, 2.8)
	l._modelo(curativos, "Curativo", Vector3(0, -0.12, 0), Vector3(0, 0.4, 0))
	curativos.usado.connect(_pegar_curativos)
	# horta, lenha e barris
	for k in 4:
		var h := l._grupo(CENTRO + Vector2(-17 + k * 1.3, 4))
		l._bloco(h, Vector3(0, 0.05, 0), Vector3(0.8, 0.16, 6.0), Sala.velho("madeira"), false)
		for j in 6:
			var s := Kit.modelo("samambaia")
			s.scale = Vector3.ONE * 0.34
			s.position = Vector3(0, 0.1, -2.5 + j)
			s.rotation.y = j * 1.9 + k
			h.add_child(s)
	for k in 3:
		l._modelo(l._grupo(CENTRO + Vector2(-9.5 + k * 0.9, 19 - k * 0.3), k), "Barril" if k else "Caixote", Vector3.ZERO)
	# o fogo do meio
	var f := l._grupo(FOGO)
	for k in 9:
		var a := TAU * k / 9
		l._bola(f, Vector3(cos(a) * 0.75, 0.08, sin(a) * 0.75), 0.18, Sala.velho("concreto"), 0.75)
	for k in 4:
		l._roda(f, Vector3(0, 0.16, 0), 0.07, 1.0, Sala.velho("escuro")).rotation = Vector3(PI / 2 - 0.25, k * 0.8, 0)
	for k in 7:
		l._bola(f, Vector3(sin(k * 2.4) * 0.24, 0.18, cos(k * 2.4) * 0.24), 0.08, l._cor(Color(1, 0.35, 0.08), 5.0))
	_fogo = l._luz(f, Vector3(0, 1.0, 0), Color(1, 0.55, 0.22), 2.4, 13.0, true)
	for k in 4:
		var a := 0.5 + k * 1.5
		l._roda(f, Vector3(cos(a) * 2.5, 0.2, sin(a) * 2.5), 0.2, 1.7, mad).rotation = Vector3(PI / 2, -a, 0)
	fumaca(self, _em(FOGO, 1.0), 1.0)
	descanso = l._ponto(f, Vector3(1.2, 0.6, 1.6), "Segure para descansar até a noite", 1.4, 2.4)
	descanso.usado.connect(_anoitecer)
	var caixa := l._ponto(l._grupo(FOGO + Vector2(-3.6, 3.4)), Vector3(0, 0.6, 0), "Salvar jogo", 0.8, 1.8)
	l._modelo(caixa, "Caixote", Vector3(0, -0.6, 0))
	l._bloco(caixa, Vector3(0, 0.42, 0), Vector3(0.15, 0.24, 0.15), l._cor(Color(1, 0.66, 0.32), 2.5), false)
	l._luz(caixa, Vector3(0, 0.7, 0), Color(1, 0.66, 0.32), 0.7, 4.0)
	caixa.usado.connect(func() -> void:
		caixa.progresso = 0
		if em_cena or vigiando or vigilia.noite:
			return
		abrigar(CENTRO + Vector2(0, 8))
		salvar.emit())

func _casa(g: Node3D, w: float, d: float, parede: Material, luz := Color(1, 0.66, 0.34), forca := 1.0) -> void:
	var mad := Sala.velho("madeira")
	l._bloco(g, Vector3(0, 0.04, 0), Vector3(w, 0.1, d), mad, false)
	l._bloco(g, Vector3(0, 1.2, -d / 2), Vector3(w, 2.5, 0.14), parede)
	for s: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(s * w / 2, 1.2, 0), Vector3(0.14, 2.5, d), parede)
		var vao := 0.75
		l._bloco(g, Vector3(s * (w / 4 + vao / 2), 1.2, d / 2), Vector3(w / 2 - vao, 2.5, 0.14), parede)
		l._bloco(g, Vector3(0, 3.0, s * d * 0.27), Vector3(w + 0.8, 0.12, d * 0.70), mad, false, Vector3(s * 0.52, 0, 0))
	for k in int(w * 2.2):                             # palha no telhado
		for s: float in [-1.0, 1.0]:
			var t := Kit.modelo("samambaia")
			t.scale = Vector3.ONE * 0.75
			t.position = Vector3(-w / 2 + k / 2.2, 2.75 + 0.5 * (k % 2), s * (d * 0.40 - 0.55 * (k % 2)))
			t.rotation.y = k * 1.3 + s
			g.add_child(t)
	l._luz(g, Vector3(0, 2.0, 0), luz, 1.3 * forca, 6.5)
	l._bloco(g, Vector3(0, 2.25, 0), Vector3(0.5 if forca > 1 else 0.14, 0.08, 0.14), l._cor(luz, 3.0), false)

func _fogueiras() -> void:
	for q: String in LADOS:
		var g := l._grupo(CENTRO + LADOS[q] * (RAIO + 6))
		for k in 7:
			l._roda(g, Vector3(sin(k * 0.9) * 0.3, 0.55, cos(k * 0.9) * 0.3), 0.08, 1.9, Sala.velho("madeira"), 0.05).rotation = Vector3(0.45 * cos(k * 0.9), 0, -0.45 * sin(k * 0.9))
		var chama := Node3D.new()
		g.add_child(chama)
		for k in 16:                                   # larga embaixo, em ponta em cima
			var h := k / 15.0
			l._bola(chama, Vector3(sin(k * 2.4) * 0.75 * (1 - h), 0.5 + 2.6 * h, cos(k * 2.4) * 0.75 * (1 - h)), lerpf(0.62, 0.16, h), l._cor(Color(1, lerpf(0.55, 0.28, h), 0.08), lerpf(4.5, 2.5, h)), 1.6)
		var luz := l._luz(g, Vector3(0, 2.6, 0), Color(1, 0.52, 0.2), 0.0, 26.0)
		luz.distance_fade_enabled = false
		var facho := SpotLight3D.new()                 # o clarao joga luz para fora da cerca, em quem vem
		facho.light_color = Color(1, 0.56, 0.24)
		facho.spot_range = 62.0
		facho.spot_angle = 34.0
		facho.spot_attenuation = 0.35
		facho.light_volumetric_fog_energy = 0.5
		facho.light_energy = 0.0
		facho.position = Vector3(0, 3.4, 0)
		facho.shadow_enabled = false
		g.add_child(facho)
		facho.look_at_from_position(_em(CENTRO + LADOS[q] * (RAIO + 6), 3.4), _em(CENTRO + LADOS[q] * (RAIO + 40), 1.2))
		var som := Kit.fonte3d(g, 90, 6)
		som.stream = Kit.som("fogueira")
		chama.visible = false
		fogueiras[q] = {"facho": facho, "luz": luz, "chama": chama, "t": 0.0, "som": som}

func _uma_pessoa(qual: String, p: Vector2, olhar: Vector2, e := 1.0) -> Vulto:
	var v := _novo(qual, _em(p), e)
	v.colocar(_em(p), _em(olhar))
	v.remove_from_group("animais")
	return v

func _gente() -> void:
	tome = _uma_pessoa("tome", FOGO + Vector2(1.6, 3.2), CENTRO + Vector2(0, RAIO))
	falar_tome = l._ponto(tome, Vector3(0, 1.2, 0), "Falar com Tomé", 0.0, 2.8)
	falar_tome.usado.connect(_com_tome)
	nilda = _uma_pessoa("nilda", TORRE + Vector2(1.4, 3.6), CENTRO + Vector2(0, RAIO))
	falar_nilda = l._ponto(nilda, Vector3(0, 1.2, 0), "Falar com Nilda", 0.0, 2.8)
	falar_nilda.usado.connect(_com_nilda)
	for q: Array in [["bento", FOGO + Vector2(-2.3, 1.0), 1.0], ["nilda", FOGO + Vector2(-0.8, -2.4), 0.96], ["bento", CENTRO + Vector2(-12, 7.5), 0.97]]:
		var v := _uma_pessoa(q[0], q[1], FOGO, q[2])
		v.passo = "Sentada" if q[1].distance_to(FOGO) < 4 else ""
		gente.append(v)
	gente[2].colocar(_em(CENTRO + Vector2(-16, 7.5)), _em(CENTRO + Vector2(-13, 4)))
	caio = _uma_pessoa("caio", _ninho(), _campina())
	mao_caio = l._ponto(caio, Vector3(0, 0.8, 0), "Dar a mão a Caio", 0.0, 2.7)
	mao_caio.usado.connect(_pegar_caio)
	_fala = Kit.fonte3d(self, 45, 6)
	for k in 4:
		var v := _novo("parasaurolophus", _em(PASTO + Vector2.from_angle(k * 1.6) * 4.6), 0.5 if k == 3 else 0.92 + k * 0.05)
		v.corpo = 1.0
		v.forca = 0.25
		v.set_meta("espera", k * 1.5)
		v.set_meta("casa", PASTO + Vector2.from_angle(k * 1.6) * 4.6)
		v.rotation.y = k * 1.7
		paras.append(v)
	_vulto_branco = _novo("imitadora", _em(CENTRO + Vector2(0, -70)))
	_vulto_branco.remove_from_group("animais")
	_vulto_branco.visible = false
	var palida := l._luz(_vulto_branco, Vector3(0, 1.6, -1.4), Color(0.72, 0.85, 1.0), 1.1, 5.0)
	palida.distance_fade_enabled = false
	# o que Caio foi deixando cair
	for k in 5:
		var q := _pista(k)
		var g := l._grupo(q, k * 1.3)
		l._bloco(g, Vector3(0, 0.12, 0), Vector3(0.10, 0.10, 0.26), Sala.velho("madeira"), false, Vector3(0, 0, 0.2))
		l._bloco(g, Vector3(0, 0.20, -0.14), Vector3(0.05, 0.16, 0.05), Sala.velho("madeira"), false, Vector3(0.4, 0, 0))
		l._bloco(g, Vector3(0.05, 0.13, 0.1), Vector3(0.14, 0.05, 0.05), Kit.material("caio_camisa"), false)
		l._luz(g, Vector3(0, 0.7, 0), Color(1, 0.8, 0.45), 0.5, 2.4)
		g.name = "Pista%d" % k
		g.set_meta("pista", true)

func _pista(k: int) -> Vector2:
	var z := -160.0 + k * 15.0
	return Vector2(rio(z) + 19.0 + (0.9 if k % 2 else -0.9), z)

func _ninho() -> Vector2:
	return _campina() + Vector2(4.6, -8.6)

# ---------- estado ----------

## Acerta tudo com o passo das missoes: ao entrar, ao continuar e ao renascer.
func repor() -> void:
	_cena += 1
	em_cena = false
	vigiando = false
	treinando = false
	calou = false
	no_alto = false
	de_mao = false
	erros = 0
	recarga = 0.0
	_limpar_onda()
	_vulto_branco.visible = false
	for q: String in LADOS:
		fogueiras[q].t = 0.0
		cordas[q].ativo = false
	if Missoes.passo["ficaram"] == 3:                 # a vigia recomeca do descanso
		Missoes.passo["ficaram"] = 2
	var p: int = Missoes.passo["ficaram"]
	var c: int = Missoes.passo["caio"]
	nilda.visible = true
	_acender(true)
	lamparina.ativo = false
	subir.ativo = p in [1, 2] or p > 3
	descer.ativo = false
	descanso.ativo = p == 2
	curativos.ativo = p == 4
	curativos.visible = p <= 4
	falar_tome.ativo = p in [0, 5] or c == 3 or _depois_do_fim() or Missoes.passo["antes"] == 12
	travessa.ativo = Missoes.feita("avisou") and Missoes.passo["antes"] < 12
	travessa.get_parent().visible = travessa.ativo
	falar_nilda.ativo = p == 1
	for g in l.get_children():
		if g.has_meta("pista"):
			g.visible = c in [0, 1]
	if Missoes.feita("caio"):
		caio.colocar(tome.global_position + Vector3(1.0, 0, 0.6), _em(FOGO))
		caio.passo = "Sentada"
	elif c == 3:
		caio.colocar(tome.global_position + Vector3(1.0, 0, 0.6), tome.global_position)
		caio.passo = ""
	else:
		caio.colocar(_em(_ninho()), _em(_campina() + Vector2(1, -5.5)))
		caio.passo = "Sentada"
		if c == 2:
			Missoes.passo["caio"] = 1
			chamado = 0
	caio.visible = c >= 0
	mao_caio.ativo = Missoes.passo["caio"] == 1
	saida.ativo = Missoes.feita("caio")
	chifres.repor()
	_noite_em(0.0)
	vigilia.repor()

func alvo(id: String) -> Vector2:
	var p: int = Missoes.passo[id]
	if id == "amanhecer":
		return Vector2.INF
	var pt := Vector2(tome.global_position.x, tome.global_position.z)
	if id == "ficaram" and p < 6:
		return [pt, TORRE + Vector2(0, 2.4) if not no_alto else Vector2.INF, FOGO + Vector2(1.2, 1.6), Vector2.INF, ENFERMARIA, pt][p]
	if id == "caio" and p >= 0 and p < 4:
		return [_pista(4), Vector2(caio.global_position.x, caio.global_position.z), pt if de_mao else Vector2(caio.global_position.x, caio.global_position.z), pt][p]
	if id == "promessa" and p >= 0 and p < 7:
		return vigilia.alvo()
	if id == "antes" and Missoes.passo[id] >= 0 and not Missoes.feita(id):
		return pt if Missoes.passo[id] == 12 else PLACA + Vector2(2.4, 0.4)
	if id == Ultima.MISSAO:
		return Ultima.ONDE if Missoes.achada(id) and not Missoes.feita(id) and Missoes.feita("caio") else Vector2.INF
	if id == "isca":
		return Isca.CORDA if Missoes.achada(id) and not Missoes.feita(id) and Missoes.feita("caio") else Vector2.INF
	if id in ["estrada", "mesa", "avenida", "avisou", "sirene", "refeitorio", "navio", "pantano", "submerso", "dentro", "cheia", "represa", "nuvens", "antenas", "abrigo", "extincao", "cartoes", "voz", "silencio"]:
		return PLACA
	return Vector2.INF

## Os pontos no chao, pelo caminho do vale, para o que estiver longe.
func guia(id: String) -> PackedVector2Array:
	var a := alvo(id)
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	if a == Vector2.INF or p.distance_to(a) < 25 or no_alto:
		return PackedVector2Array()
	return Mundo.trecho(p, caminho.map(func(q: Vector3) -> Vector2: return Vector2(q.x, q.z)), a)

func abrigar(p: Vector2) -> void:
	seguro = p
	guardar()

func guardar() -> void:
	super()
	Missoes.guardar_partida({"cena": 5, "seguro": seguro, "mochila": Mochila.copia()})

func continuar(e: Dictionary) -> void:
	if e.has("mochila"):
		Mochila.carregar(e.mochila)
	seguro = e.get("seguro", CHEGADA)
	davi.reviver(_em(seguro, 0.05), 0.0)

func renascer() -> void:
	_devolver()
	davi.controle = true
	eventos["mortes"] = eventos.get("mortes", 0) + 1
	repor()
	davi.reviver(_em(seguro, 0.05), PI if Missoes.passo["caio"] in [0, 1, 2] else 0.0)

func em_perigo() -> bool:
	return vigiando or vigilia.noite or chifres.atacando()

## 0 manha, 1 noite fechada.
func _noite_em(k: float) -> void:
	_escuro = k
	_amanhecer(1.0 - k)
	_amb.ambient_light_color = _amb.ambient_light_color.lerp(Color(0.22, 0.32, 0.46), k)
	_amb.ambient_light_energy = lerpf(0.95, 0.62, k)
	_amb.fog_density = lerpf(0.0035, 0.0075, k)
	_amb.volumetric_fog_density = lerpf(0.004, 0.010, k)
	_nevoa.set_shader_parameter("densidade", lerpf(0.030, 0.045, k))
	_lua.light_energy = 0.55 * k
	_lua.visible = k > 0.02
	_sol.visible = k < 0.98
	_aves.volume_db = lerpf(-17, -60, k)

func _dizer(chave: String, texto: String, s := 5.0) -> void:
	if not _dica.has(chave) and Nivel.dicas():
		_dica[chave] = true
		legenda.emit(texto, s)

## Falas em sequencia: [quem, som, texto, segundos]. Devolve false se algo interrompeu.
func _conversa(falas: Array) -> bool:
	_cena += 1
	var esta := _cena
	em_cena = true
	for f: Array in falas:
		if f[0]:
			_voz(f[0], f[1])
			if f[0] != caio or not de_mao:
				_virar(f[0], davi.global_position)
		legenda.emit(f[2], f[3])
		await _esperar(f[3] + 0.35)
		if esta != _cena or not is_inside_tree():
			return false
	em_cena = false
	return true

func _voz(quem: Vulto, som: String) -> void:
	_fala.global_position = quem.global_position + Vector3.UP * 1.5
	_fala.unit_size = 9.0
	_fala.stream = Kit.som(quem.especie + "_" + som)
	_fala.play()

func _virar(v: Vulto, p: Vector3) -> void:
	if v.passo == "" and v.destino == Vector3.INF:
		create_tween().tween_property(v, "rotation:y", v.rotation.y + wrapf(atan2(v.global_position.x - p.x, v.global_position.z - p.z) - v.rotation.y, -PI, PI), 0.5)

# ---------- a cada quadro ----------

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	_pastar(dt)
	chifres.vigiar(dt, p)
	_manada(dt)
	_queimar(dt)
	if vigiando:
		_vigia(dt)
	elif treinando:
		recarga -= dt
	vigilia.vigiar(dt)
	if Missoes.passo["caio"] in [0, 1, 2]:
		_levar_caio(dt, p)
	var longe := Vector2(p.x, p.z).distance_to(CENTRO)
	if longe < RAIO + 3 and Missoes.lugares.get("aldeia") == null:
		Missoes.lugares["aldeia"] = true
		legenda.emit("Gente. Depois de tanto tempo, gente.", 4.5)
		abrigar(CENTRO + Vector2(0, RAIO - 5))

func _process(dt: float) -> void:
	super(dt)
	var tremula := 0.85 + 0.12 * sin(_t * 9.0) + 0.08 * sin(_t * 23.0)
	_fogo.light_energy = lerpf(1.2, 2.6, _escuro) * tremula
	var repara := false
	for e in vindo:                                                # a vista fecha no bicho que o fogo pegou, se ele olha para la
		if e.foge and vigiando and no_alto and is_instance_valid(e.v) and e.t - e.foi < 4.2:
			var r: Vector3 = (e.v.global_position + Vector3.UP * 1.5 - davi.cam.global_position).normalized()
			var o := -davi.cam.global_basis.z
			if o.dot(r) > 0.80:
				repara = true
				davi.cam.yaw = lerp_angle(davi.cam.yaw, atan2(-r.x, -r.z), dt * 3.0)
				davi.cam.pitch = lerpf(davi.cam.pitch, asin(r.y), dt * 3.0)
	davi.cam.atento = 1.0 if repara else 0.0
	for q: String in LADOS:
		var f: Dictionary = fogueiras[q]
		f.luz.light_energy = move_toward(f.luz.light_energy, 5.0 * tremula if f.t > 0 else 0.0, dt * 9.0)
		var clarao := smoothstep(QUEIMA - 2.2, QUEIMA, f.t)       # pega fogo de uma vez, e depois assenta
		f.facho.light_energy = move_toward(f.facho.light_energy, (50.0 + 40.0 * clarao) * tremula if f.t > 0 else 0.0, dt * 160.0)
		for e in vindo:                                            # a luz acompanha o bicho ate ele sumir
			if e.lado == q and e.foge and is_instance_valid(e.v) and f.t > 0:
				f.facho.look_at(e.v.global_position + Vector3.UP * 1.6)
		f.facho.visible = f.facho.light_energy > 0.01
		f.chama.visible = f.t > 0
		f.chama.scale = Vector3(1, 0.9 + 0.25 * tremula, 1) * (1.0 + 0.7 * clarao)
		f.chama.rotation.y += dt * 2.0

func _queimar(dt: float) -> void:
	for q: String in LADOS:
		fogueiras[q].t = maxf(0.0, fogueiras[q].t - dt)

## De quem a manada tem medo agora: o que estiver mais perto da cerca.
func _perigo() -> Dictionary:
	var m := {}
	for e in vindo:
		if not e.foge and (m.is_empty() or e.v.distancia(_em(CENTRO)) < m.v.distancia(_em(CENTRO))):
			m = e
	return m

func _manada(dt: float) -> void:
	var e := _perigo()
	var olhar := Vector3.INF
	if not e.is_empty():
		olhar = e.v.global_position
	elif treinando:
		olhar = _em(CENTRO + LADOS["leste"] * 60)
	elif calou:
		olhar = _em(CENTRO + LADOS["norte"] * 60)
	for v in paras:
		if olhar != Vector3.INF:
			if v.destino != Vector3.INF or v.anim.current_animation == "Baixar":
				v.parar()
				v._acao += 1
				v.ocupado = false
			v.rotation.y = rotate_toward(v.rotation.y, atan2(v.global_position.x - olhar.x, v.global_position.z - olhar.z), dt * 1.6)
			if not v.ocupado and not calou:
				v.agir("Alerta")
			continue
		if v.ocupado or v.destino != Vector3.INF:
			continue
		var w: float = v.get_meta("espera") - dt
		if w < 0:
			w = _sorte.randf_range(1.5, 5.0)
			if _sorte.randf() < 0.7:
				v.agir("Baixar", "mastiga", -6)
			elif _sorte.randf() < 0.25:
				v.falar("trombone", -5)
			else:
				v.ir(_em(v.get_meta("casa") + Vector2.from_angle(_sorte.randf() * TAU) * _sorte.randf_range(0.6, 1.6)), 0.85)
		v.set_meta("espera", w)

# ---------- missao 5: os que ficaram ----------

func _depois_do_fim() -> bool:
	return not Missoes.finais.is_empty() and Missoes.feita("ficaram") and Missoes.feita("caio")

## O que Davi leva para uma tarefa.
func levando() -> Array:
	var t := vigilia.levando()
	if vigiando:
		t.append(tr("Bichos espantados: %d de %d") % [mini(turno, NOITE.size() - 1), NOITE.size() - 1])
	if Missoes.passo["ficaram"] == 5:
		t.append(tr("Curativos"))
	if Missoes.passo["antes"] == 12:
		t.append(tr("Fita de Tomé"))
	return t

## O fim de Antes do Silencio: a fita volta para quem a gravou.
func _a_fita() -> void:
	falar_tome.ativo = false
	if not await _conversa([
			[null, "", "DAVI — Achei a sua cadeira, Tomé. Na sala três.", 3.6],
			[tome, "anos", "TOMÉ — Vinte e dois anos. E você foi sentar lá.", 3.8],
			[tome, "irmao", "TOMÉ — Meu irmão estava de turno. Eu disse a todos que foi acidente.", 5.0],
			[null, "", "DAVI — A minha irmã também estava.", 3.0],
			[tome, "toque", "TOMÉ — Toque a fita aqui, perto do fogo. Eles têm o direito de ouvir.", 5.0]]):
		falar_tome.ativo = true
		return
	Missoes.avancar("antes", 12)
	guardar()
	falar_tome.ativo = _depois_do_fim()

func _com_tome() -> void:
	if em_cena:
		return
	if Missoes.passo["antes"] == 12:
		_a_fita()
		return
	if _depois_do_fim():
		falar_tome.ativo = false
		await _conversa([{
			"silencio": [tome, "velas", "TOMÉ — A enfermaria ficou no escuro. Mas hoje todo mundo dormiu.", 5.2],
			"porta": [tome, "medico", "TOMÉ — O rádio não para. Vem médico. Vem soldado também.", 5.0],
			"coexistencia": [tome, "calou", "TOMÉ — A luz continua, e ninguém chama lá fora. Obrigado.", 5.0]}[Missoes.final]])
		falar_tome.ativo = true
		return
	if Missoes.passo["caio"] == 3:
		_final()
		return
	falar_tome.ativo = false
	match Missoes.passo["ficaram"]:
		0:
			if not await _conversa([
					[tome, "devagar", "TOMÉ — Devagar, moço. Aqui ninguém corre.", 3.6],
					[tome, "iara", "TOMÉ — A Iara avisou que vinha alguém.", 3.2],
					[null, "", "DAVI — Procuro a minha irmã. Lia Moura.", 3.4],
					[tome, "perdeu", "TOMÉ — Aqui todo mundo perdeu alguém.", 3.4],
					[tome, "trabalha", "TOMÉ — Quem come aqui, trabalha aqui. Hoje a vigia é sua. Procure a Nilda, na torre.", 6.4]]):
				return
			Missoes.avancar("ficaram", 0)
			abrigar(CENTRO + Vector2(0, 8))
			repor()
		5:
			if not await _conversa([
					[tome, "direito", "TOMÉ — A manada dormiu. Você fez direito.", 3.8],
					[null, "", "DAVI — Uma voz me chamou pelo nome. Lá fora.", 3.6],
					[tome, "resposta", "TOMÉ — Aqui a gente não responde.", 3.2],
					[null, "", "DAVI — E a enfermaria? De onde vem tanta energia?", 3.6],
					[tome, "rio", "TOMÉ — ...Do rio.", 2.6],
					[null, "", "Não há roda nem turbina no rio. Ele sabe que você viu.", 4.6]]):
				return
			Missoes.avancar("ficaram", 5)
			Caderno.observar("parasaurolophus", 0.5)
			guardar()
			await _esperar(2.0)
			if not is_inside_tree() or em_cena:
				return
			nilda.ir(_em(CENTRO + Vector2(-1, 3)), 3.4)
			if not await _conversa([
					[nilda, "caio", "NILDA — Caio! Alguém viu o Caio?", 3.4],
					[nilda, "sul", "NILDA — As pegadas vão para a campina, no sul. Lá é dos três chifres. Pelo amor de Deus, não corra.", 7.6]]):
				return
			Missoes.achar("caio")
			chamado = 0
			abrigar(CENTRO + Vector2(0, RAIO - 5))
			repor()

func _regra() -> bool:
	return await _conversa([
			[nilda, "come", "NILDA — Se a manada come, você pode respirar.", 3.6],
			[nilda, "para", "NILDA — Se ela para e olha, o bicho está daquele lado. Puxe a corda de lá.", 5.4]])

func _com_nilda() -> void:
	if em_cena or Missoes.passo["ficaram"] != 1:
		return
	falar_nilda.ativo = false
	if not await _regra():
		return
	eventos["nilda"] = true
	_dizer("sobe", "Suba na torre.")

func _subir() -> void:
	if em_cena and not no_alto:
		_cena += 1
		em_cena = false
	no_alto = true
	davi.global_position = _em(TORRE, ALTO + 0.06)
	davi.mov.vel = Vector2.ZERO
	davi.cam.yaw = -PI / 2
	davi.cam.pitch = -0.10
	davi.reset_physics_interpolation()
	davi._tocar(Kit.som("passo2"), -4, 0.8)
	subir.ativo = false
	descer.ativo = true
	lamparina.ativo = true
	if Missoes.passo["ficaram"] == 1:
		falar_nilda.ativo = false
		_treinar()

func _descer() -> void:
	if vigiando or em_cena:
		_dizer("fica", "Fique na torre até amanhecer.")
		return
	no_alto = false
	davi.global_position = _em(TORRE + Vector2(0, 2.9), 0.05)
	davi.reset_physics_interpolation()
	descer.ativo = false
	lamparina.ativo = false
	treinando = false
	for q: String in LADOS:
		cordas[q].ativo = false
	subir.ativo = true

## A aula, de dia: o berrante assusta a manada e ele diz para que lado ela olhou.
func _treinar() -> void:
	nilda.colocar(_em(TORRE + Vector2(1.4, 3.6)), _em(TORRE))
	await _esperar(1.0)
	if not is_inside_tree() or not no_alto or em_cena or treinando:
		return
	if not eventos.has("nilda"):                      # subiu sem falar com ela: ela explica de la de baixo
		if not await _regra():
			return
		eventos["nilda"] = true
	treinando = true
	for q: String in LADOS:
		cordas[q].ativo = true
	davi._tocar(Kit.som("berrante"), 0, 1)
	paras[0].falar("alarme", 4)
	_voz(nilda, "treino")
	legenda.emit("NILDA — Agora você. Para que lado eles olham?", 5.0)

func _puxar(q: String) -> void:
	if recarga > 0 or not (vigiando or treinando):
		_dizer("recarga", "A corda ainda está voltando.", 2.5)
		return
	recarga = RECARGA
	davi._tocar(Kit.som("corda"), -4, 1.2)
	fogueiras[q].t = QUEIMA
	fogueiras[q].som.play()
	Ruido.distrair(_em(CENTRO + LADOS[q] * (RAIO + 6)), 26, "fogo")
	if treinando:
		if q != "leste":
			_voz(nilda, "errado")
			legenda.emit("NILDA — Não. Olhe para eles, não para mim.", 3.6)
			return
		_aprendeu()
		return
	var certo := false
	for e in vindo:
		if e.lado == q and not e.foge:
			certo = true
			_espantar(e)
	if certo:
		var faltam := NOITE.size() - 2 - turno
		legenda.emit(tr("O fogo o segurou. Olhe ele ir embora. Faltam %d.") % faltam if faltam > 0 else tr("O fogo segurou o último."), 3.6)
	else:
		_errar("Fogo do lado errado. A manada se assustou.")

func _aprendeu() -> void:
	treinando = false
	if not await _conversa([
			[nilda, "isso", "NILDA — Isso. O fogo segura quase todos.", 3.2],
			[nilda, "quieto", "NILDA — E se tudo ficar quieto, até os insetos, apague a luz e não responda.", 5.8],
			[null, "", "DAVI — Responder a quem?", 2.2],
			[nilda, "quem", "NILDA — Não responda.", 2.4]]):
		return
	if not Missoes.avancar("ficaram", 1):
		return
	_descer()
	abrigar(CENTRO + Vector2(0, 8))
	descanso.ativo = true
	_voz(tome, "fogo")
	legenda.emit("TOMÉ — Descanse junto do fogo. A noite é comprida.", 4.0)

## O dia passa em poucos segundos, e ele ja esta na torre.
func _anoitecer() -> void:
	if Missoes.feita("ficaram"):
		descanso.progresso = 0
		vigilia.anoitecer()
		return
	if em_cena or Missoes.passo["ficaram"] != 2:
		return
	_cena += 1
	var esta := _cena
	em_cena = true
	descanso.ativo = false
	davi.controle = false
	davi.cam.pitch = 0.12
	cinema.emit(true)
	var k := 0.0
	while k < 1.0:
		await get_tree().physics_frame
		if esta != _cena or not is_inside_tree():
			return
		k = minf(1.0, k + get_physics_process_delta_time() / 7.0)
		_noite_em(smoothstep(0.0, 1.0, k))
	Missoes.avancar("ficaram", 2)
	cinema.emit(false)
	em_cena = false
	davi.controle = true
	nilda.visible = false
	_subir()
	_comecar_vigia()

func _comecar_vigia() -> void:
	vigiando = true
	turno = 0
	erros = 0
	calou = false
	recarga = 0.0
	_t_onda = 0.0
	_pausa = 7.0
	_limpar_onda()
	_acender(true)
	for q: String in LADOS:
		cordas[q].ativo = true
	_dizer("vigia", "Olhe a manada. Ela vê antes de você.", 5.0)

func _limpar_onda() -> void:
	for e in vindo:
		if is_instance_valid(e.v):
			predadores.erase(e.v)
			e.v.queue_free()
	vindo.clear()

## Quem vem passa ao lado da fogueira, nunca atras dela: da torre se ve o bicho inteiro.
func _via(q: String, d: float) -> Vector2:
	return CENTRO + LADOS[q] * d + (Vector2(0, -1) if q == "leste" else Vector2(1, 0)) * 11.0

func _acender(sim: bool) -> void:
	acesa = sim
	_luz_torre.visible = sim
	lamparina.get_child(0).visible = sim
	lamparina.texto = "Apagar a lamparina" if sim else "Acender a lamparina"
	davi._tocar(Kit.som("clique"), -12, 0.8)

func _vigia(dt: float) -> void:
	recarga -= dt
	_t_onda += dt
	_insetos.volume_db = move_toward(_insetos.volume_db, -60.0 if calou else -17.0, dt * (30.0 if calou else 14.0))
	if calou:
		_silencio(dt)
		return
	if vindo.is_empty():
		if _t_onda < _pausa:
			return
		if NOITE[turno][1] == 0:
			_calar()
			return
		_mandar(NOITE[turno][0], NOITE[turno][1])
		return
	var acabou := true
	for e in vindo:
		e.t += dt
		if e.t < 0:
			acabou = false
			continue
		var v: Vulto = e.v
		if not v.visible:
			v.visible = true
			paras[0].falar("alarme", 7)
			Ruido.chamado.emit("parasaurolophus", "alarme", paras[0].global_position)
			e.voz = 3.0
		var d := v.distancia(_em(CENTRO))
		if e.foge:
			if e.susto > 0:                               # ve o fogo, empina e grita; so entao corre
				e.susto -= dt
				acabou = false
				v.rotation.y = rotate_toward(v.rotation.y, atan2(v.global_position.x - CENTRO.x, v.global_position.z - CENTRO.y), dt * 3.0)
				if e.susto <= 0:
					v.ocupado = false
					v._acao += 1
					v.giro = 3.5
					v.ir(_em(_via(e.lado, 82.0)), 6.2)
				continue
			acabou = acabou and (d > 74 or v.destino == Vector3.INF)
			continue
		acabou = false
		e.voz -= dt
		if e.voz < 0:
			e.voz = 7.0
			paras.pick_random().falar("alarme", 5)
			v.falar({"deinonychus": "assobio", "dilophosaurus": "chiado", "carnotaurus": "urro"}[v.especie], 2)
		if d < RAIO + 2.6:                             # chegou na cerca
			davi.cam.tremor = maxf(davi.cam.tremor, 0.9)
			v.falar("impacto", 8)
			_espantar(e)
			_errar("Ele alcançou a cerca.")
			if not vigiando or vindo.is_empty():
				return
	if acabou:
		_limpar_onda()
		turno += 1
		_t_onda = 0.0
		_pausa = _sorte.randf_range(3.0, 5.0)

func _mandar(especie: String, n: int) -> void:
	var lados: Array = LADOS.keys()
	for i in range(lados.size() - 1, 0, -1):
		var j := _sorte.randi() % (i + 1)
		var x: String = lados[i]
		lados[i] = lados[j]
		lados[j] = x
	for k in n:
		var q: String = lados[k]
		var v := _novo(especie, _em(_via(q, 68.0)), 1.5 if especie == "deinonychus" else 1.25)
		v.colocar(_em(_via(q, 68.0)), _em(CENTRO))
		v.visible = false
		var s: float = [34.0, 30.0, 25.0, 18.0][Nivel.atual]
		v.ir(_em(_via(q, RAIO - 2)), 38.0 / s)
		if k:                                         # o segundo so parte depois
			v.set_physics_process(false)
			get_tree().create_timer(k * (RECARGA + 2.0), false, true).timeout.connect(func() -> void:
				if is_instance_valid(v):
					v.set_physics_process(true))
		vindo.append({"v": v, "lado": q, "t": -k * (RECARGA + 2.0), "foge": false, "voz": 0.0, "susto": 0.0, "foi": 0.0})

func _espantar(e: Dictionary) -> void:
	e.foge = true
	e.foi = e.t
	var v: Vulto = e.v
	v.falar({"deinonychus": "assobio", "dilophosaurus": "chiado", "carnotaurus": "urro"}[v.especie], 6)
	e.susto = 1.7
	v.parar()
	v.ocupado = false
	v._acao += 1
	v.agir("Rugir" if v.anim.has_animation("Rugir") else "Alerta")

func _errar(texto: String) -> void:
	if Nivel.paz():
		return
	erros += 1
	legenda.emit(tr(texto) + "  " + tr("Erro %d de %d.") % [erros, ERROS], 3.4)
	if erros < ERROS:
		return
	_limpar_onda()                                    # repete so este bicho: o que ja foi espantado nao volta
	erros = 0
	_t_onda = 0.0
	_pausa = 9.0
	_voz(tome, "calma")
	legenda.emit("TOMÉ — Calma. Respira, e começa de novo.", 4.0)

## Nenhum som. Quem mantem a luz acesa, mexe-se ou puxa uma corda e achado.
func _calar() -> void:
	calou = true
	exposto = 0.0
	quieto = 0.0
	_t_onda = 0.0
	_voz_t = 6.0
	eventos["calou"] = eventos.get("calou", 0) + 1
	for q: String in LADOS:
		cordas[q].ativo = false
		fogueiras[q].t = 0.0
	_vulto_branco.colocar(_em(CENTRO + Vector2(3, -56)), _em(CENTRO))
	_vulto_branco.visible = true
	_vulto_branco.passo = ""
	legenda.emit("Tudo parou. Nem os insetos.", 4.0)

func _silencio(dt: float) -> void:
	_voz_t -= dt
	var claro := acesa or davi.lanterna()
	var mexe := davi.mov.velocidade() > 0.5
	if _voz_t < 0:
		_voz_t = 7.5
		_fala.global_position = _vulto_branco.global_position + Vector3.UP * 1.5
		_fala.max_distance = 130
		_fala.unit_size = 22.0
		_fala.stream = Kit.som("voz_davi")
		_fala.play()
		legenda.emit("— Davi. Eu estou aqui embaixo.", 4.0)
	if _t_onda < 5.0:
		return
	if claro and _t_onda > 6.5:
		_dizer("cala", "Apague a lamparina e a lanterna, e fique parado até os insetos voltarem.", 5.5)
	if claro or mexe:
		exposto += dt * (1.0 if claro else 0.6) * Nivel.sente()
		quieto = maxf(0.0, quieto - dt)
		_vulto_branco.ir(_em(CENTRO + Vector2(3, -44)), 1.6)
		if exposto > 5.0 and not eventos.has("apaga"):
			eventos["apaga"] = true
			_fala.stream = Kit.som("nilda_apaga")
			_fala.global_position = _em(TORRE + Vector2(1.4, 3.6), 1.5)
			_fala.play()
			legenda.emit("NILDA — Apague! Apague!", 3.0)
		if exposto > 14.0 and not Nivel.paz():
			exposto = 0.0
			quieto = 0.0
			eventos.erase("apaga")
			davi.cam.tremor = 1.2
			davi._tocar(Kit.som("grito"), -2, 1)
			_vulto_branco.colocar(_em(CENTRO + Vector2(3, -56)), _em(CENTRO))
			_vulto_branco.parar()
			_t_onda = 0.0
			_errar("Ela sabe onde você está. Apague tudo e não se mexa.")
		return
	quieto += dt
	_vulto_branco.parar()
	if quieto > 13.0:
		_clarear()

func _clarear() -> void:
	vigiando = false
	calou = false
	eventos["vigia"] = true
	_vulto_branco.visible = false
	_cena += 1
	var esta := _cena
	em_cena = true
	_insetos.volume_db = -20
	paras[1].falar("trombone", 4)
	legenda.emit("Os insetos voltaram. Ela foi embora.", 4.5)
	await _esperar(4.0)
	var k := 0.0
	while k < 1.0:
		await get_tree().physics_frame
		if esta != _cena or not is_inside_tree():
			return
		k = minf(1.0, k + get_physics_process_delta_time() / 9.0)
		_noite_em(1.0 - smoothstep(0.0, 1.0, k))
	_insetos.volume_db = -60
	em_cena = false
	nilda.visible = true
	Missoes.avancar("ficaram", 3)
	abrigar(CENTRO + Vector2(0, 8))
	curativos.ativo = true
	lamparina.ativo = false
	_descer()
	_voz(tome, "curativo")
	legenda.emit("TOMÉ — Acabou? Então busque os curativos na enfermaria. Tem gente machucada.", 5.5)

func _pegar_curativos() -> void:
	if Missoes.passo["ficaram"] != 4 or em_cena:
		return
	curativos.ativo = false
	curativos.visible = false
	davi._tocar(Kit.som("item"), -6, 1)
	Mochila.por("curativo", 1)
	Missoes.avancar("ficaram", 4)
	falar_tome.ativo = true
	guardar()
	legenda.emit("O chão zumbe. Um cabo da grossura do braço desce para a terra, para o norte.", 6.0)

# ---------- missao 6: o ninho ----------

func _levar_caio(dt: float, p: Vector3) -> void:
	var c: int = Missoes.passo["caio"]
	var d := caio.distancia(p)
	if c == 0:
		if Vector2(p.x, p.z).distance_to(_campina()) < 30:
			Missoes.avancar("caio", 0)
			mao_caio.ativo = true
			abrigar(Vector2(rio(-98) + 19, -98))
			legenda.emit("Ele está sentado no meio deles, conversando com alguém que não está ali.", 6.0)
		return
	if c == 1:
		if d < 18:
			_dizer("abaixa", "Agachado, eles se incomodam menos. Se um levantar a cabeça, pare.", 6.0)
		return
	if de_mao:
		# so perto da manada correr solta a mao; fora dali ele corre junto
		var entre := Vector2(p.x, p.z).distance_to(_campina()) < 27.0
		_corre = _corre + dt if entre and davi.mov.correndo_de_fato() else 0.0
		if _corre > 0.6 or d > SEGUE:
			_soltar_caio("espera", "CAIO — Espera!")
			return
		var baixo := davi.mov.agachado
		var alvo_ := p + (caio.global_position - p).normalized() * 1.25
		if d > 1.7:
			caio.ir(Vector3(alvo_.x, 0, alvo_.z), clampf((d - 0.6) * 1.7, 0.9, 6.5))
		elif d < 1.35:
			caio.parar()
		var anda := caio.destino != Vector3.INF
		caio.passo = ("AgachadoAndar" if anda else "AgachadoParado") if baixo else ""
	elif caio.has_meta("vai"):                       # vai atras da voz ate a beira do mato
		if caio.destino == Vector3.INF and _vulto_branco.visible and d < 9:
			_vulto_branco.visible = false
	if _vulto_branco.visible and _vulto_branco.distancia(p) < 17:
		_vulto_branco.visible = false                # quem chega perto nao acha ninguem
	if chamado == 0 and de_mao and p.z < -122:
		_chamar(1)
	elif chamado == 1 and de_mao and p.z < -152 and not em_cena:
		_chamar(2)
	if de_mao and Vector2(p.x, p.z).distance_to(Vector2(tome.global_position.x, tome.global_position.z)) < 6.5:
		_entregar()

func _pegar_caio() -> void:
	var c: int = Missoes.passo["caio"]
	if em_cena or de_mao or c not in [1, 2]:
		return
	de_mao = true
	_corre = 0.0
	caio.remove_meta("vai")
	caio.passo = ""
	mao_caio.ativo = false
	davi._tocar(Kit.som("item"), -14, 0.8)
	if c == 1:
		Missoes.avancar("caio", 1)
		_voz(caio, "mae")
		legenda.emit("CAIO — Minha mãe está aqui. Ela me chamou.", 4.5)
		await _esperar(4.8)
		if de_mao and is_inside_tree():
			legenda.emit("DAVI — Vem comigo. Sem correr.", 3.0)

func _soltar_caio(som := "", texto := "") -> void:
	de_mao = false
	caio.parar()
	caio.passo = ""
	mao_caio.ativo = true
	if som != "":
		_voz(caio, som)
		legenda.emit(texto, 3.0)

## A voz da mae, do lado do mato.
func _chamar(n: int) -> void:
	chamado = n
	var p := davi.global_position
	var lado := Vector2(p.x + 24.0, p.z + 5.0)
	_vulto_branco.colocar(_em(lado + Vector2(9, 2)), p)
	_vulto_branco.visible = true
	_fala.max_distance = 90
	_fala.unit_size = 14.0
	_fala.global_position = _vulto_branco.global_position + Vector3.UP * 1.5
	_fala.stream = Kit.som("voz_mae" if n == 1 else "voz_davi")
	_fala.play()
	if n == 1:
		legenda.emit("— Caio. Vem com a mãe.", 3.5)
		_soltar_caio()
		mao_caio.ativo = true
		caio.set_meta("vai", true)
		caio.ir(_em(lado), 1.15)
		await _esperar(3.6)
		if not is_inside_tree() or de_mao or Missoes.passo["caio"] != 2:
			return
		_voz(caio, "ouviu")
		legenda.emit("CAIO — É ela! Você ouviu?", 3.0)
		await _esperar(3.0)
		if is_inside_tree() and not de_mao:
			_dizer("mao", "Alcance o menino e dê a mão a ele. Não corra.")
	else:
		legenda.emit("— Davi. Eu estou aqui embaixo.", 3.5)
		await _esperar(4.0)
		if is_inside_tree() and Missoes.passo["caio"] == 2:
			_voz(caio, "nome")
			legenda.emit("CAIO — Viu? Ela sabe o seu nome também.", 4.0)

func _entregar() -> void:
	de_mao = false
	mao_caio.ativo = false
	_vulto_branco.visible = false
	caio.passo = ""
	caio.ir(tome.global_position + Vector3(1.0, 0, 0.6), 1.8)
	Missoes.avancar("caio", 2)
	falar_tome.ativo = true
	abrigar(CENTRO + Vector2(0, 8))

func _final() -> void:
	falar_tome.ativo = false
	if not await _conversa([
			[tome, "onde", "TOMÉ — Caio! Onde você estava?", 3.0],
			[caio, "mato", "CAIO — A mamãe chamou. Ela estava no mato.", 4.2],
			[tome, "morreu", "TOMÉ — A mãe dele morreu há quatro anos.", 4.0],
			[null, "", "DAVI — Eu também ouvi.", 2.6],
			[tome, "luz", "TOMÉ — Desde que a luz voltou, ela chama. Cada noite mais perto.", 5.2],
			[tome, "central", "TOMÉ — Na cidade tem uma central telefônica. Se alguém guardou aquela noite, foi lá.", 6.2]]):
		falar_tome.ativo = true
		return
	Missoes.avancar("caio", 3)
	Caderno.observar("triceratops", 0.4)
	guardar()
	await _esperar(5.0)
	if is_inside_tree():
		eventos["fim"] = true
		saida.ativo = true
		Missoes.achar("estrada")
		Missoes.seguida = "estrada"
