class_name Minas
extends Node3D
## Secundaria O Ultimo Passo: um campo que a Genesis minou para segurar os bichos, e gente. Inacio o limpava sozinho.
## O aparelho apita mais depressa perto de uma mina. Quem pisa ouve um clique, e so sai dali com uma pedra no lugar do pe.
## As bandeiras depois servem de defesa: o Carnotauro corre reto e nao sabe ler.

const MISSAO := "minas"
const CENTRO := Vector2(-144, 6)
const RAIO := 16.5
const ENTRADA := Vector2(-141, 23.0)
const SEGURO := Vector2(-140.4, 25.6)
const INACIO := Vector2(-145, 3)
const PEDRA := Vector2(-148.4, 5.0)              # a quatro metros dele
const ONDE: Array[Vector2] = [Vector2(-140.2, 16.8), Vector2(-144.6, 13.6), Vector2(-138.5, 11.5), Vector2(-146.8, 8.8), Vector2(-141.2, 7.6),
	Vector2(-151.5, 13), Vector2(-151.5, 1.0), Vector2(-139, 1), Vector2(-145.5, -4.5), INACIO]      # a ultima e a dele
const VEM := [[-155, -20], [-145.5, -4.5], [-145, 3], [-141.2, 7.6]]                     # por onde o Carnotauro chega
const BASTAM := 5
const LONGE := 52.0
const REGRA := "Quando ouvir o clique, não tire o pé.\nPonha uma pedra no lugar dele."
const CADERNO := [["“Vinte e seis minas tiradas. Faltam dez. Quero que dê para passar.”", 5.4],
	["“Hoje pisei em uma. Ouvi o clique. A pedra mais perto está a quatro metros.”", 6.0],
	["“Gritei dois dias. Se alguém ler isto: traga uma pedra.”", 5.6]]
enum {ESCONDIDA, MARCADA, ESTOUROU}

var l: Lugares
var campo: Node3D
var carno: Cacador
var situacao: Array[int] = []
var ativo := false
var pisada := -1                             # a mina que esta debaixo do pe
var tabua: Ponto
var aparelho: Ponto
var marcar: Array[Ponto] = []
var peso: Ponto
var caderno: Ponto
var pedra: Ponto
var trocar: Ponto
var estourar: Ponto
var deixar: Ponto
var manada: Array[Vulto] = []
var _bandeiras: Array[Node3D] = []
var _terra: Array[Node3D] = []               # a terra mexida em cima de cada uma
var _crateras: Array[Node3D] = []
var _sentado: Node3D
var _deitado: Node3D
var _no_lugar: Node3D
var _mao: Node3D
var _led: StandardMaterial3D
var _bipe: AudioStreamPlayer
var _t_bipe := 0.0
var _t_trava := 0.0
var _pe := Vector3.ZERO
var _t_vem := 0.0
var _fugiu := false
var _cena := 0
var _fumaca: GradientTexture2D
var _t_pasto := 3.0

static func limpo(p: Vector2) -> bool:
	return p.distance_to(CENTRO) < RAIO + 1.0 or p.distance_to(ENTRADA) < 4.0

## O capim voltou a crescer no campo, menos onde a terra foi mexida.
static func capim(p: Vector2) -> bool:
	return p.distance_to(CENTRO) < RAIO and p.distance_to(ENTRADA) > 5.0 and p.distance_to(INACIO) > 2.2 and p.distance_to(PEDRA) > 1.4 and ONDE.all(func(q: Vector2) -> bool: return p.distance_to(q) > 1.5)

func _chao(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, campo.altura(q.x, q.y) + y, q.y)

func passo() -> int:
	return Missoes.passo[MISSAO]

func achadas() -> int:
	return range(9).filter(func(k: int) -> bool: return situacao[k] != ESCONDIDA).size()

# ---------- montagem ----------

func montar() -> void:
	campo = l.campo
	for k in ONDE.size():
		situacao.append(ESCONDIDA)
		_mina(k)
	_cerca()
	_entrada()
	_inacio()
	_na_mao()
	peso = l._ponto(self, Vector3.ZERO, "Segure para pôr uma pedra no lugar do pé", 2.6, 2.4)
	peso.usado.connect(_pos_peso)
	carno = campo._novo("carnotaurus", _chao(Vector2(VEM[0][0], VEM[0][1])), 1.0, Cacador.new())
	carno.desviar = campo.desviar
	carno.preparar(campo.davi)
	carno.recolher()
	carno.comecar(VEM, 0)
	carno.avisou.connect(campo.fauna._avisar)
	campo.predadores.append(carno)
	for k in 3:
		var v: Vulto = campo._novo("parasaurolophus", _chao(CENTRO + Vector2(5, 0).rotated(k * 2.1)), 0.55 if k == 2 else 1.0)
		v.desviar = campo.desviar
		v.corpo = 0.9 * v.scale.x
		v.forca = 0.35
		manada.append(v)
	Ruido.distracao.connect(_caiu)
	repor()

func _mina(k: int) -> void:
	var g := l._grupo(ONDE[k], k * 1.3)
	var solta := l._cor(Color(0.10, 0.075, 0.05), 0, 1.0)
	var t := Node3D.new()
	g.add_child(t)
	l._roda(t, Vector3(0, 0.0, 0), 0.34, 0.05, solta, 0.22)
	l._roda(t, Vector3(0, 0.03, 0), 0.10, 0.04, l._cor(Color(0.17, 0.19, 0.13), 0, 0.6))
	_terra.append(t)
	var b := Node3D.new()
	b.position = Vector3(0.36, 0, 0.1)
	g.add_child(b)
	l._roda(b, Vector3(0, 0.50, 0), 0.010, 1.0, l._cor(Color(0.55, 0.55, 0.5), 0, 0.5))
	l._bloco(b, Vector3(0.15, 0.88, 0), Vector3(0.29, 0.21, 0.008), l._cor(Color(0.72, 0.09, 0.05), 0.25, 0.9), false, Vector3(0, 0, -0.08))
	_bandeiras.append(b)
	var c := Node3D.new()                                      # o buraco que fica
	g.add_child(c)
	for i in 3:                                                # terra queimada, com a borda irregular
		Restos.sangue(c, Vector3(0.3 * sin(i * 2.0 + k), 0, 0.3 * cos(i * 2.0)), 3.4 - i * 0.7, i * 2.1 + k).modulate = Color(0.035, 0.03, 0.028, 1.0)
	for i in 26:
		var a := i * 2.4 + k
		var r := 0.85 + 0.75 * absf(sin(i * 1.7 + k))
		var t2 := 0.035 + 0.075 * absf(sin(i * 2.9))
		var w := ONDE[k] + (Vector2(cos(a), sin(a)) * r).rotated(-g.rotation.y)
		l._bola(c, Vector3(cos(a) * r, campo.altura(w.x, w.y) - g.position.y + t2 * 0.3, sin(a) * r), t2, solta, 0.7)
	_crateras.append(c)
	var p := l._ponto(g, Vector3(0, 0.3, 0), "Segure para pôr a bandeira", 1.3, 2.7)
	p.usado.connect(_marcou.bind(k))
	marcar.append(p)

## Estacas e uma fita velha em volta. A entrada fica ao sul.
func _cerca() -> void:
	var mad := Sala.velho("madeira")
	var fio := l._cor(Color(0.16, 0.14, 0.12), 0, 0.6)
	var antes := Vector3.INF
	for i in 25:
		var a := 0.33 + (TAU - 0.31) * i / 24.0                  # o vao fica em volta de 0,17 rad, ao sul
		var q := CENTRO + Vector2(sin(a), cos(a)) * RAIO
		var p := _chao(q)
		l._roda(self, p + Vector3(0, 0.45, 0), 0.045, 1.15, mad).rotation = Vector3(0.09 * sin(i * 2.1), 0, 0.09 * cos(i * 1.7))
		var topo := p + Vector3(0, 0.88, 0)
		if antes != Vector3.INF and i % 7 != 5:                # aqui e ali a fita caiu
			var y := (topo - antes).normalized()
			var x := y.cross(Vector3.UP).normalized()
			l._roda(self, (topo + antes) / 2, 0.009, topo.distance_to(antes), fio).basis = Basis(x, y, x.cross(y))
		antes = topo
		if i % 5 == 2:
			var g := l._grupo(q, a)
			l._bloco(g, Vector3(0, 1.08, 0.05), Vector3(0.62, 0.36, 0.03), l._cor(Color(0.50, 0.40, 0.08), 0, 0.8), false, Vector3(0, 0, 0.06 * sin(i)))
			l._placa(g, "MINAS", Vector3(0, 1.08, 0.072), 0.0015, Color(0.06, 0.05, 0.04))

func _entrada() -> void:
	var g := l._grupo(ENTRADA, 0.0)                            # a frente (+z) olha para quem chega
	var mad := Sala.velho("madeira")
	var branco := l._cor(Color(0.72, 0.71, 0.66), 0, 0.9)
	l._roda(g, Vector3(-1.5, 0.75, 0), 0.055, 1.7, mad)
	l._bloco(g, Vector3(-1.5, 1.35, 0.07), Vector3(1.15, 0.52, 0.05), mad, false, Vector3(0, 0, -0.03))
	l._placa(g, "LIMPO ATÉ AQUI", Vector3(-1.5, 1.45, 0.102), 0.0013, Color(0.90, 0.87, 0.78))
	l._placa(g, "INÁCIO", Vector3(-1.5, 1.25, 0.102), 0.0011, Color(0.80, 0.76, 0.62))
	l._modelo(g, "Lanterna", Vector3(-0.9, 0, 0.5), Vector3(0, 0.7, 0))
	l._luz(g, Vector3(-0.9, 1.7, 1.1), Color(1.0, 0.76, 0.44), 1.1, 6.5)
	for i in 10:                                               # as pedras pintadas do caminho que ele ja fez
		var q := ENTRADA + Vector2(-0.95 if i % 2 else 0.95, 3.4 - (i / 2) * 1.35)
		l._bola(self, _chao(q, 0.03), 0.13 + 0.03 * sin(i * 2.0), branco, 0.7)
	tabua = l._ponto(g, Vector3(-1.5, 1.2, 0.2), "Ler a tábua", 0.0, 2.8)
	tabua.usado.connect(_leu)
	aparelho = l._achado(g, Vector3(-1.72, 0.55, 0.25), "detector", "Pegar o aparelho e as bandeiras", "Ainda tem pilha. Perto de metal, ele apita.", _pegou, 2.8)
	_vareta(aparelho)
	for i in 5:
		l._bloco(aparelho, Vector3(0.30 + i * 0.03, -0.12, 0.05 * sin(i * 2.0)), Vector3(0.012, 0.8, 0.012), l._cor(Color(0.72, 0.09, 0.05), 0.2), false, Vector3(0, 0, -0.10 - 0.05 * i))
	l._modelo(g, "Caixote", Vector3(1.7, 0, 0), Vector3(0, -0.25, 0), 0.75)                   # o disparador, ja ligado
	l._bloco(g, Vector3(1.7, 0.76, 0), Vector3(0.30, 0.24, 0.22), l._cor(Color(0.20, 0.23, 0.15), 0, 0.6), false, Vector3(0, -0.25, 0))
	l._roda(g, Vector3(1.7, 0.95, 0), 0.014, 0.20, l._cor(Color(0.5, 0.5, 0.48), 0, 0.4))
	l._bloco(g, Vector3(1.7, 1.05, 0), Vector3(0.22, 0.03, 0.03), l._cor(Color(0.45, 0.07, 0.04), 0, 0.5), false, Vector3(0, -0.25, 0))
	estourar = l._ponto(g, Vector3(1.7, 0.95, 0.2), "Segure para estourar todas", 2.2, 2.4)
	estourar.usado.connect(_decidir.bind("limpou"))
	deixar = l._ponto(g, Vector3(-1.5, 1.2, 0.25), "Segure para deixar as bandeiras", 1.8, 2.4)
	deixar.usado.connect(_decidir.bind("deixou"))

## O aparelho: uma vara, um prato e uma caixa com luz. Devolve a luz.
func _vareta(pai: Node3D) -> StandardMaterial3D:
	var cinza := l._cor(Color(0.36, 0.39, 0.30), 0, 0.55)
	var luz := l._cor(Color(0.25, 1.0, 0.35), 2.0)
	l._roda(pai, Vector3(0, 0, 0), 0.014, 1.0, cinza)
	l._roda(pai, Vector3(0, -0.50, 0), 0.15, 0.03, cinza)
	l._bloco(pai, Vector3(0, 0.38, 0.035), Vector3(0.085, 0.15, 0.06), l._cor(Color(0.09, 0.10, 0.08), 0, 0.5), false)
	l._bola(pai, Vector3(0, 0.42, 0.07), 0.013, luz)
	return luz

func _na_mao() -> void:
	_mao = Node3D.new()
	_mao.position = Vector3(0.30, -0.42, -0.92)
	_mao.rotation = Vector3(0.80, 0.16, 0.0)
	_mao.scale = Vector3.ONE * 0.85
	campo.davi.cam.add_child(_mao)
	_led = _vareta(_mao)
	for mi: MeshInstance3D in _mao.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mao.visible = false                          # so aparece dentro do campo minado
	_bipe = Kit.fonte(self, "bipe", -14)

func _inacio() -> void:
	var g := l._grupo(INACIO, 0.35)
	_sentado = Node3D.new()
	g.add_child(_sentado)
	Restos.corpo(_sentado, Vector3.ZERO, 0.0, "Bento", false, true)
	_deitado = Node3D.new()
	g.add_child(_deitado)
	Restos.corpo(_deitado, Vector3(1.9, 0, -0.6), 0.5, "Bento", false, false)
	for b: Node3D in [_sentado, _deitado]:                    # ele nao sangrou: so esperou
		for x: Node in b.find_children("*", "Decal", true, false):
			(x as Decal).visible = false
		for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = null
	_no_lugar = Node3D.new()
	g.add_child(_no_lugar)
	l._modelo(_no_lugar, "Pedra", Vector3(0, 0.12, 0), Vector3(0.2, 0.8, 0), 2.6)
	l._bloco(g, Vector3(0.62, 0.03, 0.35), Vector3(0.20, 0.03, 0.27), l._cor(Color(0.30, 0.17, 0.08), 0, 0.8), false, Vector3(0, 0.4, 0))
	l._modelo(g, "Lanterna", Vector3(-0.7, 0, 0.5), Vector3(0, 2.0, 0))
	l._luz(g, Vector3(0.3, 1.9, 1.1), Color(0.78, 0.86, 0.92), 1.3, 5.5)
	caderno = l._ponto(g, Vector3(0.5, 0.5, 0.5), "Ler o caderno", 0.0, 3.0)
	caderno.usado.connect(_ler_caderno)
	trocar = l._ponto(g, Vector3(0, 0.6, 0.3), "Segure para pôr a pedra no lugar dele", 3.0, 3.0)
	trocar.usado.connect(_trocou)
	var h := l._grupo(PEDRA)
	pedra = l._achado(h, Vector3(0, 0.12, 0), "pedra_inacio", "Pegar a pedra", "Pesa mais ou menos o que pesa um homem sentado.", _pegou_pedra, 2.8)
	l._modelo(pedra, "Pedra", Vector3.ZERO, Vector3(0.2, 0.8, 0), 2.6)
	l._luz(h, Vector3(0, 1.2, 0.4), Color(0.80, 0.86, 0.90), 0.5, 2.6)

# ---------- estado ----------

func repor() -> void:
	_cena += 1
	_soltar_pe()
	carno.recolher()
	carno.comecar(VEM, 0)
	_t_vem = 5.0
	_fugiu = false
	for k in ONDE.size():
		if Missoes.feita(MISSAO):
			situacao[k] = ESTOUROU if Missoes.minas == "limpou" else MARCADA
		elif passo() >= 2:                                     # o mapa dele mostra as que faltavam
			situacao[k] = MARCADA if k < BASTAM or passo() >= 3 else ESCONDIDA
		elif passo() < 1:
			situacao[k] = ESCONDIDA
	acertar()

func acertar() -> void:
	var p := passo()
	tabua.ativo = p < 0
	aparelho.ativo = p == 0
	aparelho.visible = p <= 0
	caderno.ativo = p == 2
	pedra.ativo = p == 3
	pedra.visible = p <= 3
	trocar.ativo = p == 4
	estourar.ativo = p == 6
	deixar.ativo = p == 6
	_sentado.visible = p <= 4
	_deitado.visible = p > 4
	_no_lugar.visible = p > 4 and situacao[9] != ESTOUROU
	for n: Ponto in [trocar, estourar, deixar]:
		n.progresso = 0.0
	for k in ONDE.size():
		_bandeiras[k].visible = situacao[k] == MARCADA and (k < 9 or p > 4)
		_terra[k].visible = situacao[k] != ESTOUROU and k < 9
		_crateras[k].visible = situacao[k] == ESTOUROU
	var pasta: bool = Missoes.minas == "limpou"
	for v in manada:
		v.visible = pasta
		v.solido(pasta)
		v.process_mode = Node.PROCESS_MODE_INHERIT if pasta and ativo else Node.PROCESS_MODE_DISABLED

func atacando() -> bool:
	return carno.cacando()

func em_cena() -> bool:
	return ativo and passo() >= 0 and passo() < 7

func levando() -> Array:
	var r := []
	if Missoes.tem("detector") and passo() in [1, 2]:
		r.append(tr("Detector"))
	if passo() == 4:
		r.append(tr("Pedra pesada"))
	return r

# ---------- a tarefa ----------

func _leu() -> void:
	Missoes.achar(MISSAO)
	campo.davi._tocar(Kit.som("pagina"), -10, 0.9)
	if not campo.ler("Tábua no portão", ["“A Gênesis minou para segurar os bichos. Segurou gente também.”"]):
		campo.legenda.emit("“A Gênesis minou para segurar os bichos. Segurou gente também.”", 5.5)
	acertar()
	campo.abrigar(SEGURO, true)

func _pegou() -> void:
	Missoes.avancar(MISSAO, 0)
	acertar()
	campo.guardar()

func _marcou(k: int) -> void:
	if situacao[k] != ESCONDIDA:
		return
	if pisada == k:
		_soltar_pe()
	situacao[k] = MARCADA
	campo.davi._tocar(Kit.som("item"), -10, 1.2)
	_contar()

func _contar() -> void:
	acertar()
	if passo() != 1:
		return
	if achadas() >= BASTAM:
		Missoes.avancar(MISSAO, 1)
		acertar()
		campo.abrigar(SEGURO, true)
		campo.guardar()
		campo.legenda.emit("Tem um homem sentado no meio do campo. Ele não se mexe.", 5.0)
	else:
		campo.legenda.emit(tr("Minas achadas: %d de 5.") % achadas(), 2.5)

func _ler_caderno() -> void:
	if not Missoes.avancar(MISSAO, 2):
		return
	for k in 9:
		if situacao[k] == ESCONDIDA:
			situacao[k] = MARCADA
	_soltar_pe()
	acertar()
	campo.guardar()
	_cena += 1
	var esta := _cena
	if campo.ler("Caderno das minas", CADERNO):
		return
	for f: Array in CADERNO:
		campo.davi._tocar(Kit.som("pagina"), -14, 1.0)
		campo.legenda.emit(f[0], f[1])
		await campo._esperar(f[1] + 0.3)
		if esta != _cena or not is_inside_tree():
			return

func _pegou_pedra() -> void:
	Missoes.avancar(MISSAO, 3)
	acertar()

func _trocou() -> void:
	if not Missoes.avancar(MISSAO, 4):
		return
	_cena += 1
	Missoes.itens.erase("pedra_inacio")
	situacao[9] = MARCADA
	_t_vem = 6.5
	campo.davi._tocar(Kit.som("pedra_bate"), -8, 0.7)
	acertar()
	campo.legenda.emit("A mina não estoura. Davi deita Inácio na grama, longe dela.", 5.5)
	campo.guardar()

func _decidir(o_que: String) -> void:
	if passo() != 6:
		return
	Missoes.minas = o_que
	Missoes.avancar(MISSAO, 6)
	Caderno.observar("carnotaurus", 0.4)
	_cena += 1
	var esta := _cena
	if o_que == "limpou":
		campo.davi._tocar(Kit.som("manivela"), -6, 1.2)
		var fila := range(ONDE.size()).filter(func(k: int) -> bool: return situacao[k] == MARCADA)
		fila.sort_custom(func(a: int, b: int) -> bool: return ONDE[a].y > ONDE[b].y)
		campo.guardar()
		acertar()
		for v in manada:
			v.visible = false
		for k: int in fila:
			await campo._esperar(0.55)
			if esta != _cena or not is_inside_tree():
				return
			explodir(k)
		await campo._esperar(2.5)
		if esta != _cena or not is_inside_tree():
			return
		acertar()
		campo.legenda.emit("Não falta nenhuma. Agora dá para passar.", 5.0)
	else:
		campo.davi._tocar(Kit.som("item"), -8, 0.8)
		acertar()
		campo.legenda.emit("As bandeiras ficam. Quem sabe ler passa. O que caça, não.", 5.5)
		campo.guardar()

# ---------- minas ----------

func _pisou(k: int) -> void:
	pisada = k
	_pe = campo.davi.global_position
	_t_trava = 1.5
	campo.davi.mov.vel = Vector2.ZERO
	campo.davi.controle = false
	campo.davi._tocar(Kit.som("clique_mina"), 2, 1.0)
	peso.global_position = _chao(ONDE[k], 0.4)
	peso.progresso = 0.0
	peso.ativo = true
	campo.legenda.emit("Um clique. Não tire o pé daí.", 4.0)

func _soltar_pe() -> void:
	if pisada >= 0 and not campo.davi.morto:
		campo.davi.controle = true
	pisada = -1
	_t_trava = 0.0
	peso.ativo = false
	peso.progresso = 0.0

func _pos_peso() -> void:
	if pisada < 0:
		return
	var k := pisada
	_soltar_pe()
	campo.davi._tocar(Kit.som("pedra_bate"), -8, 0.8)
	situacao[k] = MARCADA
	_contar()

## Uma pedra atirada em cima de uma mina tambem a estoura.
func _caiu(pos: Vector3, _a: float, som: String) -> void:
	if som != "pedra" or not ativo or passo() < 1 or passo() == 6:
		return
	for k in ONDE.size():
		if _armada(k) and ONDE[k].distance_to(Vector2(pos.x, pos.z)) < 0.9:
			explodir.call_deferred(k)
			return

## A de Inacio so conta depois que a pedra esta no lugar dele.
func _armada(k: int) -> bool:
	return situacao[k] != ESTOUROU and (k < 9 or passo() > 4)

func explodir(k: int) -> void:
	if situacao[k] == ESTOUROU:
		return
	var nova := situacao[k] == ESCONDIDA
	situacao[k] = ESTOUROU
	var p := _chao(ONDE[k], 0.1)
	var d: float = p.distance_to(campo.davi.global_position)
	_estouro(p)
	campo.davi.cam.tremor = maxf(campo.davi.cam.tremor, 1.6 * clampf(1.0 - d / 45.0, 0.0, 1.0))
	if d < 3.0:
		campo.davi.ferir(Nivel.dano(2 if d < 1.6 else 1), p, REGRA)
	Ruido.distrair(p, 45, "estouro")
	for c: Cacador in campo.fauna.cacadores + [carno]:
		if c.ativo and c.distancia(p) < 4.5:
			_acertou(c, p)
	if nova:
		_contar()
	else:
		acertar()

## O bicho nao morre: sangra, urra e vai embora.
func _acertou(c: Cacador, p: Vector3) -> void:
	c._golpe = -1.0
	c.ocupado = false
	c.falar("urro", 12)
	c._largar(p)
	Restos.sangue(self, c.global_position, 1.8, randf() * TAU)
	if c == carno and passo() == 5:
		_fugiu = true
		_t_vem = 4.0
		campo.legenda.emit("O Carnotauro não sabe ler bandeiras. Ele foge, mancando.", 4.5)

## Uma mancha redonda que some nas bordas.
func _nuvem() -> GradientTexture2D:
	if _fumaca == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
		_fumaca = GradientTexture2D.new()
		_fumaca.gradient = g
		_fumaca.fill = GradientTexture2D.FILL_RADIAL
		_fumaca.fill_from = Vector2(0.5, 0.5)
		_fumaca.fill_to = Vector2(0.98, 0.5)
	return _fumaca

func _estouro(p: Vector3) -> void:
	var g := Node3D.new()
	add_child(g)
	g.global_position = p
	var som := Kit.fonte3d(g, 220, 14.0)
	som.stream = Kit.som("explosao")
	som.pitch_scale = randf_range(0.9, 1.1)
	som.play()
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.62, 0.28)
	luz.light_energy = 14.0
	luz.omni_range = 26.0
	luz.position.y = 1.4
	g.add_child(luz)
	create_tween().tween_property(luz, "light_energy", 0.0, 0.45)
	for q: Array in [[190, Color(0.09, 0.065, 0.045), 0.04, 13.0, 1.8, -13.0, 22.0], [26, Color(0.20, 0.17, 0.145, 0.42), 1.5, 5.0, 3.4, 0.4, 55.0], [16, Color(1.0, 0.46, 0.13, 0.85), 1.1, 4.5, 0.45, 0.4, 60.0], [90, Color(1.0, 0.50, 0.14), 0.022, 12.0, 0.8, -6.0, 60.0]]:
		var f := CPUParticles3D.new()                         # terra, fumaca e fogo
		var m := SphereMesh.new()
		m.radius = q[2]
		m.height = q[2] * 2.0
		m.radial_segments = 8 if q[2] > 1.0 else 4        # os torroes e as faiscas tem quinas
		m.rings = 4 if q[2] > 1.0 else 1
		var cor := l._cor(q[1], 5.0 if q[2] < 0.03 else 3.0 if q[4] == 0.45 else 0.0, 1.0)
		if (q[1] as Color).a < 1.0:
			cor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cor.proximity_fade_enabled = true
			cor.proximity_fade_distance = 0.8
			cor.render_priority = 1 if q[4] == 0.45 else 0     # o fogo na frente da fumaca
			cor.vertex_color_use_as_albedo = true
			cor.albedo_texture = _nuvem()
			cor.emission_texture = _nuvem()
			cor.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			cor.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			cor.billboard_keep_scale = true
			f.angle_max = 360.0
			var some := Gradient.new()
			some.set_color(0, Color(1, 1, 1, 1))
			some.set_color(1, Color(1, 1, 1, 0))
			f.color_ramp = some
		m.material = cor
		f.mesh = m
		if (q[1] as Color).a < 1.0:
			var plano := QuadMesh.new()
			plano.size = Vector2.ONE * q[2] * 2.0
			plano.material = cor
			f.mesh = plano
		f.amount = q[0]
		f.one_shot = true
		f.explosiveness = 0.96
		f.lifetime = q[4]
		f.direction = Vector3.UP
		f.spread = q[6]
		f.initial_velocity_min = q[3] * 0.35
		f.initial_velocity_max = q[3]
		f.gravity = Vector3(0, q[5], 0)
		f.scale_amount_min = 0.4
		f.scale_amount_max = 1.2 if q[2] > 1.0 else 2.4
		if q[5] > 0:
			f.damping_min = 1.5
			f.damping_max = 2.5
		g.add_child(f)
		f.emitting = true
	get_tree().create_timer(5.0, false, true).timeout.connect(g.queue_free)

# ---------- quadro a quadro ----------

func vigiar(dt: float, p: Vector3) -> void:
	var q := Vector2(p.x, p.z)
	var perto := q.distance_to(CENTRO) < LONGE
	if perto != ativo:
		ativo = perto
		if not ativo:
			_soltar_pe()
			carno.recolher()
			_mao.visible = false
		acertar()
	if not ativo:
		return
	var d: Davi = campo.davi
	var usa: bool = passo() in [1, 2] and q.distance_to(CENTRO) < RAIO + 5 and not d.morto
	_mao.visible = usa and d.cam.primeira
	if d.morto:
		return
	if passo() < 0 and q.distance_to(CENTRO) < RAIO + 3:
		campo._dizer("minas", "Um campo cercado. A entrada fica ao sul.")
	if usa:
		_apitar(dt, q)
	for k in ONDE.size():
		marcar[k].ativo = k < 9 and passo() in [1, 2] and situacao[k] == ESCONDIDA and pisada < 0
	if pisada >= 0:
		_de_pe_na_mina(dt, p)
	elif passo() in [1, 2] and d.is_on_floor():
		for k in 9:
			if situacao[k] == ESCONDIDA and q.distance_to(ONDE[k]) < 0.62:
				_pisou(k)
				break
	_bichos(dt, p)
	if Missoes.minas == "limpou":
		_t_pasto -= dt
		if _t_pasto < 0:
			_t_pasto = 4.0
			var v: Vulto = manada.pick_random()
			if not v.ocupado and v.destino == Vector3.INF:
				if randf() < 0.6:
					v.agir("Baixar")
				else:
					v.ir(_chao(CENTRO + Vector2(randf_range(-9, 9), randf_range(-9, 9))), 0.9)

## Quanto mais perto da mina, mais depressa e mais agudo.
func _apitar(dt: float, q: Vector2) -> void:
	var m := 99.0
	for k in 9:
		if situacao[k] == ESCONDIDA:
			m = minf(m, q.distance_to(ONDE[k]))
	_t_bipe -= dt
	var longe := clampf((m - 0.8) / 8.0, 0.0, 1.0)
	_led.emission_energy_multiplier = move_toward(_led.emission_energy_multiplier, 0.5, dt * 40.0)
	if m > 9.0 or _t_bipe > 0:
		return
	_t_bipe = lerpf(0.11, 1.25, longe)
	_led.emission = Color(1.0, 0.18, 0.08).lerp(Color(0.25, 1.0, 0.35), smoothstep(0.15, 0.55, longe))
	_led.albedo_color = _led.emission
	_led.emission_energy_multiplier = 7.0
	_bipe.pitch_scale = lerpf(1.35, 0.8, longe)
	_bipe.play()

func _de_pe_na_mina(dt: float, p: Vector3) -> void:
	if _t_trava > 0:
		_t_trava -= dt
		_pe = p
		if _t_trava <= 0:
			campo.davi.controle = true
			campo.legenda.emit("Fique parado e ponha uma pedra no lugar do pé.", 4.0)
		return
	if Vector2(p.x - _pe.x, p.z - _pe.z).length() > 0.45 or p.y > _pe.y + 0.35:
		var k := pisada
		_soltar_pe()
		explodir(k)

func _bichos(dt: float, p: Vector3) -> void:
	if passo() == 5:
		_t_vem -= dt
		if _fugiu:
			if _t_vem < 0:
				Missoes.avancar(MISSAO, 5)
				acertar()
				campo.abrigar(SEGURO, true)
				campo.guardar()
		elif not carno.ativo and _t_vem < 0 and Vector2(p.x, p.z).distance_to(CENTRO) < RAIO + 4 and campo._tregua <= 0:
			carno.comecar(VEM, 1)
			carno.ativar(_chao(Vector2(VEM[0][0], VEM[0][1])), p)
			carno.ultimo = p
			carno.atencao = 0.8 if Nivel.paz() else 1.0
	elif carno.ativo and carno.distancia(p) > 60:
		carno.recolher()
	if passo() < 5:
		return
	for c: Cacador in campo.fauna.cacadores + [carno]:
		if not c.ativo or c.estado == Predador.DESISTE or not (c == carno or c.cacando()):
			continue
		var q := Vector2(c.global_position.x, c.global_position.z)
		if q.distance_to(CENTRO) > RAIO + 3:
			continue
		for k in ONDE.size():
			if _armada(k) and q.distance_to(ONDE[k]) < 1.6:
				explodir(k)
				break
