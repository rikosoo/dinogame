class_name Migracao
extends Vale
## A Ultima Migracao. O mesmo vale, no fim da tarde: tres postos, tres pegadas, tres especies,
## o territorio do Carnotauro e o ponto mais alto. No fim, dezenas de animais atravessam e a nevoa abre.
## Ali nao ha tarefa, relogio nem perigo: acaba quando ele quiser ir embora.

const MISSAO := "migracao"
const TOPO_ := Vector2(78, -52)
const ALTO_ := 19.0
const PES := [["brachiosaurus", -9.0], ["parasaurolophus", -35.0], ["carnotaurus", -53.0]]
const POSTOS := [[3.0, -6.4], [-23.0, 7.0], [-47.0, -6.6]]        # z, e quanto para o lado do caminho
const ENTRA := -58.0                               # daqui em diante e do Carnotauro
const SOBE := Vector2(58, -120)
const SUBIDA := 150.0                              # segundos entre a encosta e o sol na serra
const FOLHAS := [
	["“Daqui conto os que bebem. Hoje foram sete. No ano em que cheguei, eram sessenta.”",
		"“Como ler o chão:\nBrachiosaurus: redonda, do tamanho de uma bacia.\nParasaurolophus: três dedos grossos, sem garra.\nCarnotaurus: três dedos finos, com a garra na ponta.”"],
	["“Eles não se guiam pelo sol nem pelo rio. Uma velha vai na frente e pisa onde a mãe dela pisou.”",
		"“Caí desta plataforma no oitavo ano. Contei noventa e dois animais antes de pedir ajuda.”"],
	["“Daqui para a frente é dele. O Carnotauro corre em linha reta e quase não faz curva. O capim alto é de quem anda agachado.”",
		"“Nunca vi ele matar em dia de migração. Ele para e olha, igual a mim.”"]]
const ERRO := {"brachiosaurus": "Não é. Brachiosaurus deixa uma marca redonda, sem dedos.", "parasaurolophus": "Não é. A pata do Parasaurolophus tem três dedos grossos, sem garra.", "carnotaurus": "Não é. Carnotaurus tem dedos finos, com um risco de garra na ponta."}

var l := Lugares.new()
var postos: Array[Ponto] = []
var estacas := []                                  # por pegada: [Ponto, Ponto, Ponto]
var bicho: Cacador
var pastos: Array[Pasto] = []
var fila: Array[Vulto] = []                        # quem migra
var saida: Ponto
var sair: Ponto
var seguro := Vector2.ZERO
var no_fim := false
var _sol_t := 0.0                                  # 0 tarde, 1 o sol na serra
var _limpo := 0.0                                  # 0 nevoa, 1 vale aberto
var _tempo := 0.0
var _na_pedra := false
var _dica := {}
var _obst := {}
var _falta: Array = []
var _t_falta := 0.0
var _canta := 9.0
var _bate := 0.0
var _coracao: AudioStreamPlayer
var _t_diz := 0.0

func _tracar_caminho() -> void:
	for q in [[60, 40, 5.5], [52, 32, 3.4], [44, 24, 2.4]]:
		caminho.append(Vector3(q[0], q[2], q[1]))
	for z in range(8, -119, -14):
		caminho.append(Vector3(rio(z) + 19.0, 0.8 + 0.2 * sin(z), z))
	for q in [[50, -124, 3], [64, -117, 6.5], [75, -99, 11.5], [79, -76, 16], [78, -52, 19]]:
		caminho.append(Vector3(q[0], q[2], q[1]))

func _aplainar(h: float, x: float, z: float) -> float:
	# plano em volta da cadeira; do lado do vale a beirada cai logo, para nada tampar a vista
	var d := Vector2((x - TOPO_.x) * (1.8 if x < TOPO_.x else 1.0), z - TOPO_.y).length()
	return lerpf(ALTO_, h, smoothstep(5.0, 10.0, d))

func _lado(z: float, fora: float) -> Vector2:
	return Vector2(rio(z) + 19.0 + fora, z)

## Nada de arvore na frente da vista do alto, nem em cima dos postos.
func _livre(p: Vector2) -> bool:
	if p.distance_to(TOPO_) < 10:
		return false
	for q: Array in POSTOS:
		if p.distance_to(_lado(q[0], q[1])) < 5:
			return false
	for q: Array in PES:
		if p.distance_to(_lado(q[1], 5.0)) < 5:
			return false
	if p.x > 18 and p.x < TOPO_.x + 4 and absf(p.y - TOPO_.y) < 22 + (TOPO_.x - p.x) * 1.7:
		var linha := lerpf(ALTO_ + 1.0, 0.0, clampf((TOPO_.x - p.x) / 66.0, 0, 1))
		if altura(p.x, p.y) + 13.0 > linha:
			return false
	return true

func _com_capim(p: Vector2) -> bool:
	return p.distance_to(TOPO_) > 5.5 and not POSTOS.any(func(q: Array) -> bool: return p.distance_to(_lado(q[0], q[1])) < 2.2) and not PES.any(func(q: Array) -> bool: return p.distance_to(_lado(q[1], 5.0)) < 3.2)

func _onde_nasce() -> Vector2:
	return Vector2(51, 31)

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

func no_capim(p: Vector3) -> bool:
	return ate_caminho(Vector2(p.x, p.z)) > 1.5

# ---------- montagem ----------

func _comecar() -> void:
	l.campo = self
	for q: Node in [l.crias, l.chifres, l.guia, l.torres, l.eremita, l.promessa, l.cinco, l.rui, l.balsa, l.minas, l.teatro, l.gigante]:      # aqui so servem as pecas de montar
		q.free()
	add_child(l)
	_parede(Vector3(60, 10, 45), Vector3(60, 60, 1), 0.3)
	_poente()
	for i in 3:
		_posto(i)
		_pegadas(i)
	_no_alto()
	_mato_alto()
	saida = l._ponto(l._grupo(Vector2(56, 36.5)), Vector3(0, 1.1, 0), "Segure para voltar à barraca", 1.2, 2.4)
	l._bloco(saida, Vector3(0, -0.2, 0), Vector3(0.12, 2.0, 0.12), Sala.velho("madeira"))
	l._luz(saida, Vector3(0, 0.9, 0.2), Color(1.0, 0.70, 0.40), 1.2, 5.0)
	l._bloco(saida, Vector3(0, 0.75, 0.1), Vector3(0.12, 0.18, 0.12), l._cor(Color(1.0, 0.66, 0.30), 2.2), false)
	saida.usado.connect(_ir_embora)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "capim_loop", -20).play()
	_musica.stream = Kit.som("musica_migracao")
	_aves.volume_db = -20
	davi.ferramentas.fotografou.connect(_fotografou)
	Missoes.achar(MISSAO)
	if Missoes.passo[MISSAO] == 0:
		Missoes.passo[MISSAO] = 1
	Missoes.pegar("camera_iris")
	repor()
	Mochila.guardar()

func repor() -> void:
	var p: int = Missoes.passo[MISSAO]
	for i in 3:
		for n: Ponto in estacas[i]:
			n.ativo = not Missoes.tem("mig_pe_%d" % i)
	if p >= 6:                                      # ja esta la em cima: so ver, quantas vezes quiser
		seguro = TOPO_ + Vector2(1.0, 0)
		davi.reviver(_em(seguro, 0.05), PI / 2)
		if not no_fim:
			_final()
		return
	if seguro == Vector2.ZERO:
		seguro = Vector2(rio(-112) + 26, -120) if p == 5 else _onde_nasce()
		davi.reviver(_em(seguro, 0.05), 0.75)
	_sol_t = maxf(_sol_t if p == 5 else 0.0, 0.10 * (p - 1))
	_poente()
	bicho.recolher()
	bicho.comecar(_ronda(), 0)

func _ronda() -> Array:
	return [[rio(-92) + 34, -92], [rio(-76) + 11, -76], [rio(-68) + 30, -68], [rio(-86) + 32, -86], [rio(-104) + 12, -104], [rio(-100) + 32, -100]]

func _animais() -> void:
	for q in [[24.0, -3.0, 1.0], [-14.0, -20.0, 1.08], [-30.0, 1.0, 0.95], [-52.0, -18.0, 1.0]]:
		var b := _novo("brachiosaurus", Vector3(rio(q[0]) + q[1], 0, q[0]), q[2])
		b.set_meta("lado", q[1])
		b.set_meta("espera", _rng.randf_range(0, 5))
		b.rotation.y = _rng.randf() * TAU
		b.forca = 0.3
		manada.append(b)
	pastos.append(Pasto.criar(self, ["parasaurolophus", "parasaurolophus", "parasaurolophus", "parasaurolophus"], [1.0, 0.92, 0.9, 0.5], _lado(9, 14), 5.5))
	pastos.append(Pasto.criar(self, ["stegosaurus", "stegosaurus"], [1.0, 0.55], _lado(-30, 21), 4.0))
	bicho = _novo("carnotaurus", Vector3(rio(-92) + 34, 0, -92), 1.0, Cacador.new())
	bicho.desviar = desviar
	bicho.coberto = no_capim
	bicho.longe_de = [[_lado(-34, 0), 25.0], [Vector2(68, -117), 25.0], [_lado(ENTRA, 0), 30.0]]
	bicho.preparar(davi)
	bicho.trava = 10.0
	bicho.recolher()
	bicho.comecar(_ronda(), 0)
	bicho.avisou.connect(func(_e: String) -> void:
		if not Licoes.sabe("carnotaurus"):
			_dizer("carno", "Carnotauro: ele corre reto e quase não faz curva. Saia de lado."))
	predadores.append(bicho)
	_bandos_no_ceu()

## Tudo depende da altura do sol e de quanto a nevoa ja abriu.
func _poente() -> void:
	var e := smoothstep(0.0, 1.0, _sol_t)
	var n := smoothstep(0.0, 1.0, _limpo)
	var dir := Vector3(-1.0, lerpf(0.42, 0.115, e), -0.25).normalized()
	_sol.look_at_from_position(dir * 50, Vector3.ZERO)
	_sol.light_color = Color(1, 0.80, 0.56).lerp(Color(1, 0.58, 0.30), e)
	_sol.light_energy = lerpf(1.7, 2.3, maxf(e * 0.5, n))
	_sol.light_volumetric_fog_energy = lerpf(0.55, 0.8, e)
	_ceu.set_shader_parameter("dia", lerpf(0.92, 0.80, e))
	_ceu.set_shader_parameter("sol_dir", dir)
	_amb.fog_sun_scatter = 0.14
	_amb.ambient_light_color = Color(0.58, 0.58, 0.62).lerp(Color(0.62, 0.50, 0.52), e)
	_amb.ambient_light_energy = 0.85
	var nev := Color(0.58, 0.50, 0.42).lerp(Color(0.72, 0.46, 0.30), e)
	_amb.fog_light_color = nev
	_amb.fog_density = lerpf(0.0135, 0.0026, n)
	_amb.volumetric_fog_density = lerpf(0.015, 0.0016, n)
	_nevoa.set_shader_parameter("densidade", lerpf(0.085, 0.020, n))
	for i in _serras.size():
		_serras[i].set_shader_parameter("nevoa", nev.lerp(Color(0.96, 0.60, 0.36), 0.5))
		_serras[i].set_shader_parameter("rocha", Color(0.34, 0.27, 0.27).lerp(Color(0.52, 0.34, 0.30), e))

## Uma plataforma baixa de madeira, com um teto de lona, uma mesa e o caderno dela.
func _posto(i: int) -> void:
	var q := _lado(POSTOS[i][0], POSTOS[i][1])
	var fora: float = POSTOS[i][1]
	var g := l._grupo(q, PI / 2 if fora < 0 else -PI / 2)      # aberto para o caminho
	var mad := Sala.velho("madeira")
	var lona := l._cor([Color(0.33, 0.30, 0.18), Color(0.24, 0.29, 0.22), Color(0.36, 0.24, 0.16)][i], 0, 1.0)
	l._bloco(g, Vector3(0, 0.06, 0), Vector3(3.2, 0.22, 2.6), mad)
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.2, 1.2]:
			l._bloco(g, Vector3(x, 1.25, z), Vector3(0.10, 2.5, 0.10), mad)
		l._bloco(g, Vector3(x, 1.0, 0), Vector3(0.06, 0.08, 2.4), mad)
	l._bloco(g, Vector3(0, 1.0, -1.2), Vector3(3.0, 0.08, 0.06), mad)
	l._bloco(g, Vector3(0, 2.48, 0), Vector3(3.7, 0.04, 3.1), lona, false, Vector3(0.10, 0, 0.04))
	l._bloco(g, Vector3(-0.6, 0.86, -0.85), Vector3(1.3, 0.06, 0.6), mad)
	l._bloco(g, Vector3(-0.6, 0.45, -0.85), Vector3(0.9, 0.7, 0.08), mad, false)
	l._bloco(g, Vector3(0.95, 1.15, -1.0), Vector3(0.09, 0.09, 0.42), Sala.velho("escuro"), false, Vector3(-0.1, 0.2, 0))      # a luneta
	l._bloco(g, Vector3(0.95, 0.65, -1.0), Vector3(0.05, 1.0, 0.05), mad, false)
	l._placa(g, str(i + 1), Vector3(0, 2.25, 1.27), 0.006, Color(0.92, 0.84, 0.62))
	l._bloco(g, Vector3(0, 2.25, 1.24), Vector3(0.5, 0.5, 0.04), mad, false)
	l._luz(g, Vector3(0.2, 2.1, 0.2), Color(1.0, 0.72, 0.42), 1.0, 6.0)
	_obstaculo(q.x, q.y, 2.2)
	var n := l._ponto(g, Vector3(-0.6, 1.0, -0.75), "Ler as anotações do posto", 0.0, 2.4)
	l._bloco(n, Vector3(0, -0.09, 0), Vector3(0.44, 0.03, 0.30), l._cor(Color(0.80, 0.75, 0.62), 0.10, 0.9), false, Vector3(0, 0.15, 0))
	n.usado.connect(_leu.bind(i))
	postos.append(n)

## Um rastro fresco ao lado do caminho e tres estacas, uma com cada nome.
func _pegadas(i: int) -> void:
	var z: float = PES[i][1]
	var c := _lado(z, 5.0)
	var barro := l._cor(Color(0.030, 0.021, 0.013), 0, 1.0)
	barro.metallic_specular = 0.05
	var qual: String = PES[i][0]
	var passo_ := {"brachiosaurus": 1.55, "parasaurolophus": 1.15, "carnotaurus": 1.35}[qual] as float
	for k in 5:
		var s := 1.0 if k % 2 else -1.0
		var larg := {"brachiosaurus": 0.55, "parasaurolophus": 0.34, "carnotaurus": 0.10}[qual] as float
		var q := c + Vector2(s * larg, (k - 2) * passo_)
		var g := Node3D.new()
		g.position = _em(q, 0.0)
		g.rotation.y = 0.12 * sin(k * 2.0)
		l.add_child(g)
		match qual:
			"brachiosaurus":
				l._bola(g, Vector3(0, 0, 0), 0.50, barro, 0.05)
				l._bola(g, Vector3(0, 0.0, 0), 0.56, l._cor(Color(0.075, 0.055, 0.032), 0, 1.0), 0.03)
			"parasaurolophus":
				l._bola(g, Vector3(0, 0, 0.10), 0.22, barro, 0.11)
				for t: Array in [[0.0, -0.24, 0.0], [0.19, -0.14, -0.7], [-0.19, -0.14, 0.7]]:
					var m := l._bola(g, Vector3(t[0], 0, t[1]), 0.13, barro, 0.18)
					m.scale.z = 1.5
					m.rotation.y = t[2]
			"carnotaurus":
				l._bola(g, Vector3(0, 0, 0.12), 0.13, barro, 0.17)
				for t: Array in [[0.0, -0.26, 0.0], [0.19, -0.16, -0.6], [-0.19, -0.16, 0.6]]:
					var m := l._bola(g, Vector3(t[0], 0, t[1]), 0.065, barro, 0.34)
					m.scale.z = 3.6
					m.rotation.y = t[2]
					var u := Vector3(t[0], 0.0, t[1]) * 2.05 + Vector3(0, 0, -0.03)
					l._bola(g, u, 0.03, barro, 0.6).scale.z = 2.2
	var lista: Array[Ponto] = []
	for k in 3:
		var nome: String = PES[k][0]
		var q := c + Vector2(1.9, (k - 1) * 1.45)
		var g := l._grupo(q, -PI / 2)
		l._bloco(g, Vector3(0, 0.45, 0), Vector3(0.07, 1.1, 0.07), Sala.velho("madeira"), false)
		l._bloco(g, Vector3(0, 0.95, 0.05), Vector3(1.25, 0.26, 0.04), Sala.velho("madeira"), false)
		l._placa(g, (Caderno.PAGINAS[nome][0] as String), Vector3(0, 0.95, 0.08), 0.0019, Color(0.92, 0.86, 0.68))
		var n := l._ponto(g, Vector3(0, 0.95, 0.3), tr("A pegada é de %s") % Caderno.PAGINAS[nome][0], 0.0, 2.0)
		n.usado.connect(_marcou.bind(i, nome))
		lista.append(n)
	estacas.append(lista)

## Onze anos de tardes no mesmo lugar: uma cadeira, o tripe e um monte de pedras com onze riscos.
func _no_alto() -> void:
	var g := l._grupo(TOPO_, PI / 2)                  # +z da peca aponta para o leste, a cadeira olha o vale
	var mad := Sala.velho("madeira")
	l._cadeira(g, Vector3(-1.9, 0, -1.4), PI, 0.0)
	for k in 3:
		l._bloco(g, Vector3(-3.2 + 0.22 * cos(k * TAU / 3), 0.55, -1.7 + 0.22 * sin(k * TAU / 3)), Vector3(0.04, 1.15, 0.04), mad, false, Vector3(0.25 * sin(k * TAU / 3), 0, -0.25 * cos(k * TAU / 3)))
	for k in 6:
		l._bola(g, Vector3(2.8 + 0.04 * (k % 2), 0.12 + 0.19 * k, -1.4 + 0.03 * (k % 3)), 0.40 - 0.045 * k, Sala.velho("concreto"), 0.62)
	l._ponto(g, Vector3(2.8, 0.9, -1.4), "Olhar o monte de pedras", 0.0, 2.0).usado.connect(func() -> void:
		legenda.emit("Onze riscos, um por ano. Embaixo sobrou lugar para mais um.", 4.5))
	sair = l._ponto(g, Vector3(0.4, 1.0, 3.4), "Segure para voltar à barraca", 1.4, 1.9)
	l._bloco(sair, Vector3(0, -0.3, 0), Vector3(0.10, 1.6, 0.10), mad)
	sair.ativo = false
	sair.usado.connect(_ir_embora)

func _mato_alto() -> void:
	var t := []
	for i in 2600:
		var z := _rng.randf_range(-116, -57)
		var q := Vector2(rio(z) + _rng.randf_range(9, 40), z)
		if ate_caminho(q) < 1.7 or sin(q.x * 0.35 + z * 0.2) + sin(z * 0.31) < -0.35 or absf(altura(q.x + 1, z) - altura(q.x, z)) > 0.7:
			continue
		t.append(_tr(q.x, z, _rng.randf_range(1.7, 2.5)))
	_espalhar("capim", t, 70.0, false, Color(2.3, 2.1, 0.9))

# ---------- o que falta ----------

func _conta(pre: String) -> int:
	return range(3).filter(func(i: int) -> bool: return Missoes.tem("%s_%d" % [pre, i])).size()

func especies() -> int:
	return mini(3, Missoes.itens.keys().filter(func(k: String) -> bool: return k.begins_with("mig_foto_")).size())

func levando() -> Array:
	if Missoes.passo[MISSAO] > 4 or no_fim:
		return []
	return [tr("Postos") + "  %d/3" % _conta("mig_posto"), tr("Espécies na foto") + "  %d/3" % especies(), tr("Pegadas") + "  %d/3" % _conta("mig_pe")]

## As tres coisas podem ser feitas em qualquer ordem; a tarefa mostra a primeira que falta.
func _conferir() -> void:
	if _conta("mig_posto") >= 3:
		Missoes.avancar(MISSAO, 1)
	if especies() >= 3:
		Missoes.avancar(MISSAO, 2)
	if _conta("mig_pe") >= 3:
		Missoes.avancar(MISSAO, 3)

func _leu(i: int) -> void:
	davi._tocar(Kit.som("pagina"), -6, 1.0)
	if not ler(tr("Posto %d") % (i + 1), FOLHAS[i]):
		legenda.emit(FOLHAS[i][0], 6.0)
	if Missoes.pegar("mig_posto_%d" % i):
		abrigar(_lado(POSTOS[i][0], 1.0 * signf(POSTOS[i][1])))
	_conferir()

func _marcou(i: int, nome: String) -> void:
	if nome != PES[i][0]:
		davi._tocar(Kit.som("clique"), -8, 0.7)
		legenda.emit(ERRO[nome], 5.0)
		return
	if not Missoes.pegar("mig_pe_%d" % i):
		return
	davi._tocar(Kit.som("item"), -8, 1.0)
	legenda.emit(["Brachiosaurus. As marcas vão todas para o norte.", "Parasaurolophus. Uma pequena, bem no meio das grandes.", "Carnotaurus. As pegadas param aqui, viradas para o vale. Ele ficou olhando."][i], 5.0)
	for n: Ponto in estacas[i]:
		n.ativo = false
	_conferir()

func _fotografou(e: String) -> void:
	if no_fim or especies() >= 3 or not Missoes.pegar("mig_foto_" + e):
		return
	legenda.emit(tr("Para o caderno de Íris: %s.") % Caderno.PAGINAS[e][0], 3.5)
	_conferir()

func _dizer(chave: String, texto: String, s := 5.0) -> void:
	if not _dica.has(chave) and Nivel.dicas():
		_dica[chave] = true
		legenda.emit(texto, s)

func abrigar(p: Vector2) -> void:
	seguro = p
	guardar()

func renascer() -> void:
	_devolver()
	eventos["mortes"] = eventos.get("mortes", 0) + 1
	davi.reviver(_em(seguro, 0.05), 0.0)
	repor()

func em_perigo() -> bool:
	return not no_fim and bicho.cacando()

# ---------- a cada quadro ----------

func _process(dt: float) -> void:
	for i in _bandos.size():
		_bandos[i].rotation.y += dt * (0.09 - i * 0.016)
	var s := _sol_t
	var n := _limpo
	if no_fim:
		_limpo = minf(1.0, _limpo + dt / 38.0)
		_sol_t = minf(1.0, _sol_t + dt / 70.0)
	elif Missoes.passo[MISSAO] == 5:
		_sol_t = minf(0.94, _sol_t + dt * 0.5 / SUBIDA)
	else:
		_sol_t = move_toward(_sol_t, 0.10 * maxi(0, Missoes.passo[MISSAO] - 1), dt * 0.01)
	if s != _sol_t or n != _limpo:
		_poente()

func _physics_process(dt: float) -> void:
	var p := davi.global_position
	var q := Vector2(p.x, p.z)
	var s: int = Missoes.passo[MISSAO]
	_t_diz -= dt
	if no_fim:
		_contemplar(dt, p)
		return
	_pastar(dt)
	if s <= 5:
		_dizer("camera", "Segure o botão direito para olhar pela câmera e clique com o esquerdo para fotografar.", 6.0)
	_vigiar(dt, p)
	if p.z < ENTRA and p.z > ENTRA - 6 and not eventos.has("dele") and s <= 4:
		eventos["dele"] = true
		if s == 4:
			abrigar(_lado(ENTRA + 5, 0))
		legenda.emit("O capim aqui é alto e ninguém pasta. Este pedaço é do Carnotauro.", 5.0)
	if q.distance_to(SOBE) < 9:
		if s == 4 and not bicho.cacando():
			Missoes.avancar(MISSAO, 4)
			_sol_t = maxf(_sol_t, 0.5)
			abrigar(Vector2(rio(-112) + 26, -120))
			davi._tocar(Kit.som("chiado"), -14, 1.2)
			davi._tocar(Kit.som("iris_corre"), -4, 1.0)
			legenda.emit("[rádio] — Já ouço daqui. Suba. Suba!", 4.0)
			_convocar()
		elif s < 4 and _t_diz <= 0:
			_t_diz = 20.0
			legenda.emit("Ainda falta registrar coisas lá atrás. Veja o canto da tela.", 4.5)
	if s == 5:
		if fila.is_empty():
			_convocar()
		if q.distance_to(TOPO_) < 6.5:
			Missoes.avancar(MISSAO, 5)
			abrigar(TOPO_ + Vector2(1.0, 0))
			_final()

func _vigiar(dt: float, p: Vector3) -> void:
	bicho.sossego = p.z > ENTRA or p.y > 5.0 or Missoes.passo[MISSAO] > 4
	var q := Vector2(p.x, p.z)
	# enquanto o jogador nao entra, ele fica do meio para la: ninguem cruza a linha e ja leva o golpe
	var porta: Array = bicho.longe_de[2]
	var onde := Vector2(bicho.global_position.x, bicho.global_position.z) if bicho.ativo else bicho._onde
	porta[1] = 0.0 if p.z < ENTRA - 4.0 else (30.0 if onde.distance_to(porta[0]) > 30.0 else porta[1])
	if not bicho.ativo and p.z > ENTRA:
		bicho._onde = Vector2(bicho.limitar(Vector3(onde.x, 0, onde.y)).x, bicho.limitar(Vector3(onde.x, 0, onde.y)).z)
	if not bicho.ativo:
		bicho.ao_longe(dt)
		var longe := bicho._onde.distance_to(q)
		if longe < 78 and longe > 24:
			bicho.acordar(p)
		return
	var d := bicho.distancia(p)
	_bate -= dt
	if d < 34 and _bate < 0 and not davi.morto and not bicho.sossego:
		_bate = lerpf(1.35, 0.62, 1.0 - d / 34.0)
		_coracao.volume_db = lerpf(-22, -6, 1.0 - d / 34.0)
		_coracao.play()

# ---------- a migracao ----------

const QUEM := ["brachiosaurus", "parasaurolophus", "parasaurolophus", "stegosaurus", "parasaurolophus", "triceratops", "brachiosaurus", "parasaurolophus", "ankylosaurus", "parasaurolophus", "triceratops", "parasaurolophus"]
const FAIXA := {"brachiosaurus": [25.0, -20.0], "parasaurolophus": [10.5, 15.0], "stegosaurus": [-27.0, 37.0], "triceratops": [31.5, -13.0], "ankylosaurus": [19.8, 19.8]}
const ESPACO := {"brachiosaurus": 31.0, "parasaurolophus": 21.0, "stegosaurus": 44.0, "triceratops": 33.0, "ankylosaurus": 52.0}      # entre um e outro
const DE := 66.0                                    # de onde saem da nevoa
const ATE := -292.0
const TOTAL := 38

func _faixa(z: float, lado: float) -> Vector3:
	return Vector3(rio(z) + lado, 0, z)

## Chegam aos poucos, enquanto ele sobe, ja espalhados pelo vale e escondidos pela nevoa.
func _convocar() -> void:
	if not fila.is_empty():
		return
	var lugar := {}
	var vezes := {}
	for i in TOTAL:
		var e: String = QUEM[i % QUEM.size()]
		var cria: bool = i % 5 == 4
		var onde := (i / 3) % 2 if FAIXA[e][0] != FAIXA[e][1] else 0
		var ordem: Array = lugar.get([e, onde], [0, vezes.size() * 23 % 60])
		lugar[[e, onde]] = [ordem[0] + 1, ordem[1]]
		vezes[[e, onde]] = true
		# na mesma faixa, um atras do outro com folga
		var z: float = DE - 4.0 - fposmod(ordem[1] + ordem[0] * ESPACO[e], 230.0)
		var lado: float = FAIXA[e][onde] + _rng.randf_range(-0.7, 0.7)
		var v := _novo(e, _faixa(z, lado), (_rng.randf_range(0.36, 0.55) if cria else _rng.randf_range(0.88, 1.1)))
		v.forca = 0.12
		v.solido(false)
		v.set_meta("lado", lado)
		v.set_meta("passo", v._d.andar * 1.05)      # o mesmo passo na mesma faixa: ninguem atropela ninguem
		v.colocar(_faixa(z, lado), _faixa(z - 10, lado))
		fila.append(v)
		if i % 2 == 1:
			await get_tree().process_frame
			if not is_inside_tree():
				return

func _andar_da_fila(p: Vector3) -> void:
	for v in fila:
		var z := v.global_position.z
		if z < ATE:
			v.colocar(_faixa(DE, v.get_meta("lado")), _faixa(DE - 10, v.get_meta("lado")))
			continue
		if v.distancia(p) < 6.0 * maxf(1.0, v.scale.x):
			v.parar()
			continue
		if v.destino == Vector3.INF or v.distancia(v.destino) < 5.0:
			v.ir(_faixa(z - 12.0, v.get_meta("lado")), v.get_meta("passo"))

func _final() -> void:
	no_fim = true
	eventos["fim_da_tarde"] = true
	bicho.recolher()
	predadores.clear()
	_convocar()
	sair.ativo = true
	saida.ativo = false
	davi._facho.visible = false
	davi._sem_dano = 1e9
	# ele tambem veio olhar: parado na encosta, sem cacar ninguem
	var olha := _novo("carnotaurus", _em(Vector2(54, -76)), 1.0)
	olha.colocar(_em(Vector2(54, -76)), _faixa(-70, 0))
	olha.set_physics_process(false)
	eventos["olha"] = olha
	_musica.play()
	create_tween().tween_property(_musica, "volume_db", -7.0, 8.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(_aves, "volume_db", -13.0, 20.0)
	await _esperar(9.0)
	if is_inside_tree() and not eventos.has("fim") and not Missoes.feita(MISSAO):
		davi._tocar(Kit.som("iris_olha"), -5, 1.0)
		legenda.emit("[rádio] — Não me conte agora. Só olha.", 4.5)

## Parado, a tela fica limpa: sem bussola, sem tarefa. Andou, ela volta.
func _contemplar(dt: float, p: Vector3) -> void:
	_andar_da_fila(p)
	_pastar(dt)
	_tempo += dt
	var quer: bool = davi.mov.velocidade() < 0.4 and not eventos.has("fim")
	if quer != _na_pedra:
		_na_pedra = quer
		cinema.emit(quer)
	if _tempo > 55 and not eventos.has("dezenas") and not Missoes.feita(MISSAO):
		eventos["dezenas"] = true
		legenda.emit("DAVI — Perdi a conta. Acho que ela ia gostar disso.", 5.0)
	_canta -= dt
	if _canta < 0 and not fila.is_empty():
		_canta = _rng.randf_range(6, 15)
		var v: Vulto = fila.pick_random()
		v.falar({"brachiosaurus": "canto_gigante", "parasaurolophus": "trombone"}.get(v.especie, "canto_gigante") if v.scale.x > 0.6 else "canto_filhote", 9)

func _ir_embora() -> void:
	if eventos.has("fim"):
		return
	eventos["fim"] = true
	if no_fim:
		Missoes.avancar(MISSAO, 6)
	cinema.emit(false)
	Mochila.guardar()
	create_tween().tween_property(_musica, "volume_db", -40.0, 2.5)
	terminou.emit()

# ---------- mapa e bussola ----------

func alvo(id: String) -> Vector2:
	if id != MISSAO or no_fim:
		return Vector2.INF
	var p := Vector2(davi.global_position.x, davi.global_position.z)
	match Missoes.passo[id]:
		1:
			for i in 3:
				if not Missoes.tem("mig_posto_%d" % i):
					return _lado(POSTOS[i][0], POSTOS[i][1])
		2:
			var perto := Vector2.INF
			for q: Array in [["parasaurolophus", pastos[0].centro], ["stegosaurus", pastos[1].centro], ["brachiosaurus", Vector2(manada[2].global_position.x, manada[2].global_position.z)]]:
				if not Missoes.tem("mig_foto_" + q[0]) and (perto == Vector2.INF or p.distance_to(q[1]) < p.distance_to(perto)):
					perto = q[1]
			return perto
		3:
			for i in 3:
				if not Missoes.tem("mig_pe_%d" % i):
					return _lado(PES[i][1], 5.0)
		4: return SOBE
		5: return TOPO_
	return Vector2.INF

func guia(id: String) -> PackedVector2Array:
	var a := alvo(id)
	if a == Vector2.INF:
		return PackedVector2Array()
	var linha := []
	for q in caminho:
		linha.append(Vector2(q.x, q.z))
	return Mundo.trecho(Vector2(davi.global_position.x, davi.global_position.z), linha, a)

func folha() -> Dictionary:
	var m := []
	for i in 3:
		m.append([tr("Posto %d") % (i + 1), _lado(POSTOS[i][0], POSTOS[i][1])])
	m.append(["O alto do vale", TOPO_])
	return {"area": Rect2(-75, -150, 215, 200), "mato": 90, "agua": [_rio_no_mapa(-150, 50)], "vias": [caminho.map(func(q: Vector3) -> Vector2: return Vector2(q.x, q.z))],
		"marcas": m, "saidas": [["Barraca de Íris", Vector2(56, 36.5)]]}
