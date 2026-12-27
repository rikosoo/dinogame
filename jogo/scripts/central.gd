class_name Central
extends Bairro
## Missao 10, Quem Avisou. A central telefonica por dentro: baterias, cortinas de aco, arquivo e a mesa das
## telefonistas. As cinco ligacoes daquela noite estao gravadas; cada uma fala da anterior, e e assim que se
## descobre a ordem. O T. rex da a volta no predio o tempo todo e responde a sino, a luz e a quem fica na janela.

const COMECO := Vector2(0, -2.6)
const W := 13.0                                  # meia largura do predio
const NORTE := -30.0
const SALAO := -9.0                              # entre a entrada e o salao da mesa
const FUNDOS := -21.0                            # entre o salao e as salas de tras
const ORDEM := ["HOSPITAL", "ESCOLA", "BAIRRO", "HOTEL", "GÊNESIS"]
const LUGAR := [3, 0, 4, 1, 2]                   # em que posicao da mesa fica cada linha
const SONS := ["lig_hospital", "lig_escola", "lig_bairro", "lig_hotel", "lig_genesis"]
const FALAS := ["— Comecem por quem não anda. Vocês são os primeiros que eu aviso. Ainda dá tempo.", "— O hospital já está saindo. Não mandem as crianças para casa. Levem todas para o ônibus.",
	"— As crianças da escola já estão no ônibus. Tranquem a casa e saiam com calma.", "— O bairro já está vazio. Saiam às duas da tarde. Não esperem pelo caminhão.",
	"— Quem está nessa linha? A ordem era esperar.\nLIA — O hotel foi o último. A cidade está vazia. Agora podem vir me buscar."]
const REGRA := "A luz e o barulho trazem o T. rex até as janelas.\nBaixe as cortinas de aço, ou passe agachado."
const FUNDO := 4.2
const VOLTAS := [[0, 11], [-19, 11], [-19, -24], [-19, 11], [0, 11], [19, 11], [19, -24], [19, 11]]

var dono: Dono
var janelas: Array[Dictionary] = []              # as duas da frente, depois as quatro do salao
var telefone: Ponto
var chave_geral: Ponto
var cabo: Ponto
var registro: Ponto
var linhas: Array[Dictionary] = []
var sexta: Ponto
var saida: Ponto
var ouvidas := {}
var certas := 0
var erros := 0
var _lampadas: Array[OmniLight3D] = []
var _tubos: Array[MeshInstance3D] = []
var _aceso: StandardMaterial3D
var _apagado: StandardMaterial3D
var _alavanca: Node3D
var _porta: Node3D
var _lamp_sexta: MeshInstance3D
var _toque: AudioStreamPlayer3D
var _voz: AudioStreamPlayer3D
var _motor: AudioStreamPlayer3D
var _coracao: AudioStreamPlayer
var _bate := 0.0
var _tranco := 12.0
var _ronda := 30.0
var _tocando := false                            # uma gravacao de cada vez
var _linha := -1                                 # a que esta tocando
var _fita := 0                                   # troca quando a gravacao acaba ou e cortada

func piso(p: Vector3) -> Array:
	return ["Madeira", 1.0] if dentro(p) else ["Concreto", 1.0]

func dentro(p: Vector3) -> bool:
	return absf(p.x) < W and p.z < 0 and p.z > NORTE

## A janela aberta por onde ele alcanca quem esta em p.
func _vao(p: Vector3) -> Array:
	if not dentro(p):
		return []
	for j in janelas:
		if j.fechada:
			continue
		var d := Vector2(p.x, p.z) - (j.p as Vector2)
		var n: Vector2 = j.n
		if d.dot(n) > -0.3 and d.dot(n) < FUNDO and absf(d.dot(n.orthogonal())) < j.larg / 2 + 1.7:
			return _como_vao(j)
	return []

func _como_vao(j: Dictionary) -> Array:
	return [Vector3(j.p.x, 0, j.p.y), Vector3(j.n.x, 0, j.n.y), j.larg]

func _exposto(p: Vector3) -> bool:
	return not _vao(p).is_empty()

func abrigado(p: Vector3) -> bool:
	return dentro(p) and (davi.mov.agachado or not _exposto(p))

func _ready() -> void:
	numero = 10
	missao = "avisou"
	meia = 70.0
	z_sul = 60.0
	z_norte = -70.0
	seguro = COMECO
	ruas = [Rect2(-25, 1.8, 50, 17.6), Rect2(-25, -32, 11.4, 45), Rect2(13.6, -32, 11.4, 45)]
	_rng.seed = 110
	_entardecer(1.0)
	_asfalto(11.0, Vector4(500, 500, 510, 510))
	_fechar(4.0)
	_montar_pecas()
	_aceso = l._cor(Color(1, 0.80, 0.50), 4.0)
	_apagado = l._cor(Color(0.34, 0.36, 0.34), 0, 0.3)
	_em_volta_dele()
	_o_predio()
	_a_entrada()
	_a_mesa()
	_as_baterias()
	_o_arquivo()
	_criar_davi(seguro, 0)
	dono = _novo("trex", _em(Vector2(0, 11)), 1.0, Dono.new())
	dono.desviar = _na_rua_larga
	dono.rodear = _pela_rua
	dono.abrigado = abrigado
	dono.vao = _vao
	dono.preparar(davi)
	dono.usar_regra(REGRA)
	dono.chega = 4.5
	dono.recolher()
	dono.comecar(VOLTAS, 0)
	dono.avisou.connect(func(_e: String) -> void: davi.cam.tremor = maxf(davi.cam.tremor, 0.9))
	predadores.append(dono)
	_coracao = Kit.fonte(self, "coracao", -20)
	Kit.fonte(self, "vento_loop", -14).play()
	Kit.fonte(self, "ambiente_loop", -16).play()
	_voz = _alto_falante(Vector3(0, 1.6, FUNDOS + 0.8), 12.0)
	_toque = _alto_falante(Vector3(-9.6, 1.2, -13), 9.0)
	_toque.stream = Kit.som("telefone_loop")
	_motor = _alto_falante(Vector3(-7, 1.0, -26), 4.0)
	_motor.stream = Kit.som("central_loop")
	Missoes.achar(missao)
	Missoes.seguida = missao
	repor()

func _alto_falante(p: Vector3, tamanho: float) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.unit_size = tamanho
	a.max_distance = 80.0
	a.position = p
	add_child(a)
	return a

# ---------- o lugar ----------

func _em_volta_dele() -> void:
	seed(110)
	_fileira(Vector2(-60, 21), Vector2(-7, 21), Vector2.DOWN, 13, 4, 6)
	_fileira(Vector2(7, 21), Vector2(60, 21), Vector2.DOWN, 13, 4, 6)
	_fileira(Vector2(-26, 2), Vector2(-26, -50), Vector2.LEFT, 13, 4, 6)
	_fileira(Vector2(26, 2), Vector2(26, -50), Vector2.RIGHT, 13, 4, 6)
	_fileira(Vector2(-25, -40), Vector2(25, -40), Vector2.UP, 13, 4, 6)
	for q: Array in [[Vector2(-5, 15), 1.4], [Vector2(16, 17), 0.2], [Vector2(-22, -8), 0.1], [Vector2(22.5, -18), 3.0]]:
		l._carro(q[0], q[1])
	for q: Array in [[Vector2(7.4, 8), true], [Vector2(-15, -3), false], [Vector2(15, -26), true]]:
		_poste(q[0], q[1])

func _o_predio() -> void:
	var par := _pele("CENTRAL", 1)
	var meio := NORTE / 2
	l._bloco(l, Vector3(0, -0.10, meio), Vector3(W * 2, 0.24, -NORTE), _pele("CENTRAL", 2))
	l._bloco(l, Vector3(0, TETO + 0.04, meio), Vector3(W * 2 - 0.1, 0.08, -NORTE - 0.1), _pele("CENTRAL", 0))
	l._bloco(l, Vector3(0, 23, meio), Vector3(W * 2, 37, -NORTE), Sala.velho("concreto"))
	l._bloco(l, Vector3(0, TETO + 0.1, meio), Vector3(W * 2 + 1.4, 0.18, -NORTE + 1.4), Sala.velho("concreto"), false)
	# por fora: porta em x 0 e duas janelas na frente, duas de cada lado, porta de servico atras
	l._muro(l, Vector2(-W, 0), Vector2(W, 0), TETO, par, [[W - 7, 3.4, 0.8, VAO], [W, 1.7, 0.04, 2.4], [W + 7, 3.4, 0.8, VAO]])
	for s: float in [-1.0, 1.0]:
		l._muro(l, Vector2(W * s, NORTE), Vector2(W * s, 0), TETO, par, [[-17.2 - NORTE, 3.2, 0.8, VAO], [-12.6 - NORTE, 3.2, 0.8, VAO]])
	l._muro(l, Vector2(-W, NORTE), Vector2(W, NORTE), TETO, par, [[W + 8, 1.3, 0.04, 2.3]])
	# por dentro
	l._muro(l, Vector2(-W, SALAO), Vector2(W, SALAO), TETO, par, [[W, 2.6, 0.04, 2.6]])
	l._muro(l, Vector2(-W, FUNDOS), Vector2(W, FUNDOS), TETO, par, [[W - 10.4, 1.4, 0.04, 2.35], [W + 10.4, 1.4, 0.04, 2.35]])
	l._muro(l, Vector2(0, NORTE), Vector2(0, FUNDOS), TETO, par)
	for z: float in [-3.4, -12.0, -15.0, -18.0, -25.5]:
		l._bloco(l, Vector3(0, TETO - 0.16, z), Vector3(W * 2 - 0.2, 0.32, 0.28), Sala.velho("concreto"), false)
	var met := Sala.velho("metal")
	for s: float in [-0.43, 0.43]:                  # a porta da rua fecha atras dele
		l._bloco(l, Vector3(s, 1.2, 0), Vector3(0.84, 2.36, 0.10), met)
	l._bloco(l, Vector3(0, 1.1, -0.12), Vector3(1.5, 0.12, 0.10), Sala.velho("madeira"), false)
	_porta = Node3D.new()
	_porta.position = Vector3(8.65, 0, NORTE)
	l.add_child(_porta)
	l._bloco(_porta, Vector3(-0.65, 1.15, 0), Vector3(1.28, 2.26, 0.10), met)
	for q: Array in [[Vector2(-7, 0), Vector2(0, -1), 3.4], [Vector2(7, 0), Vector2(0, -1), 3.4], [Vector2(-W, -12.6), Vector2(1, 0), 3.2], [Vector2(-W, -17.2), Vector2(1, 0), 3.2], [Vector2(W, -12.6), Vector2(-1, 0), 3.2], [Vector2(W, -17.2), Vector2(-1, 0), 3.2]]:
		_janela(q[0], q[1], q[2])
	for q: Array in [[-7, -4.6], [7, -4.6], [-8, -13.5], [-2.5, -13.5], [3, -13.5], [8.5, -13.5], [-7, -25.5], [7, -25.5], [-5, -18.6], [5, -18.6]]:
		var tubo := l._bloco(l, Vector3(q[0], 3.92, q[1]), Vector3(1.2, 0.05, 0.14), _apagado, false)
		l._bloco(l, Vector3(q[0], 4.0, q[1]), Vector3(1.3, 0.09, 0.24), met, false)
		_tubos.append(tubo)
		_lampadas.append(l._luz(l, Vector3(q[0], 3.4, q[1]), Color(1, 0.78, 0.50), 1.7, 9.0, q[1] == -13.5 and absf(q[0]) < 4))

func _janela(p: Vector2, n: Vector2, larg: float) -> void:
	var g := Node3D.new()                             # +z local aponta para dentro
	g.position = Vector3(p.x, 0, p.y)
	g.rotation.y = atan2(n.x, n.y)
	l.add_child(g)
	l._bloco(g, Vector3(0, 0.82, 0), Vector3(larg, 0.06, 0.34), Sala.velho("madeira"), false)
	for k in 5:
		var c := l._bloco(g, Vector3(-larg / 2 + 0.3 + k * larg / 5, 0.88 + 0.06 * (k % 3), 0), Vector3(0.22, 0.16 + 0.08 * (k % 3), 0.012), l._cor(Color(0.30, 0.38, 0.40), 0, 0.08), false, Vector3(0, 0, 0.5 * (k % 2) + 0.3))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var clara := l._luz(g, Vector3(0, 2.0, 1.4), Color(0.50, 0.68, 0.92), 0.8, 6.0)
	var d := {"p": p, "n": n, "larg": larg, "fechada": false, "luz": clara, "no": g}
	janelas.append(d)
	if n.y != 0:
		return                                          # as da frente nao tem cortina
	var met := Sala.velho("metal")
	l._bloco(g, Vector3(0, 4.22, 0.22), Vector3(larg + 0.3, 0.36, 0.36), met, false)
	var pano := Node3D.new()
	g.add_child(pano)
	for k in 16:
		l._bloco(pano, Vector3(0, 0.90 + k * 0.205, 0.16), Vector3(larg + 0.1, 0.19, 0.05), met, false)
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(larg + 0.1, 3.4, 0.10)
	f.shape = caixa
	f.position = Vector3(0, 2.4, 0.16)
	corpo.add_child(f)
	g.add_child(corpo)
	l._bloco(g, Vector3(larg / 2 + 0.45, 1.25, 0.16), Vector3(0.22, 0.34, 0.14), Sala.velho("escuro"), false)
	l._bloco(g, Vector3(larg / 2 + 0.45, 1.25, 0.34), Vector3(0.05, 0.30, 0.05), Kit.material("latao"), false)
	var n_ := l._ponto(g, Vector3(larg / 2 + 0.45, 1.2, 0.3), "Segure para baixar a cortina de aço", 2.0, 2.0)
	d["pano"] = pano
	d["corpo"] = corpo
	d["ponto"] = n_
	n_.girou.connect(func() -> void:
		davi._tocar(Kit.som("manivela"), -8, 0.8)
		Ruido.emitir(n_.global_position, 5.0))
	n_.usado.connect(_baixar.bind(d))

func _a_entrada() -> void:
	var mad := Sala.velho("madeira")
	l._bloco(l, Vector3(0, 0.55, -5.9), Vector3(4.0, 1.1, 0.7), mad)
	for s: float in [-1.0, 1.0]:
		for k in 4:
			l._cadeira(l._grupo(Vector2(s * (9.0 + (k % 2) * 1.2), -5.2 - k * 0.9)), Vector3.ZERO, s * 1.5 + k * 0.1, k == 2)
	l._bloco(l, Vector3(-4.4, 1.9, SALAO + 0.12), Vector3(3.6, 1.2, 0.05), l._cor(Color(0.10, 0.14, 0.13)), false)
	l._placa(l, tr("ELA VEM PELA LINHA 6"), Vector3(-4.4, 1.9, SALAO + 0.16), 0.0040, Color(0.80, 0.78, 0.70))

## A mesa das telefonistas: cinco lugares, centenas de furos, um cabo pendurado em cada um.
func _a_mesa() -> void:
	var mad := Sala.velho("madeira")
	var esc := Sala.velho("escuro")
	l._bloco(l, Vector3(0, 0.40, FUNDOS + 0.75), Vector3(16.4, 0.80, 0.9), mad)
	l._bloco(l, Vector3(0, 1.62, FUNDOS + 0.34), Vector3(16.4, 1.66, 0.30), mad)
	var furos := []
	for k in 6:
		var x := -6.75 + k * 2.7
		l._bloco(l, Vector3(x, 1.52, FUNDOS + 0.50), Vector3(2.4, 1.10, 0.04), esc, false)
		for i in 15:
			for j in 6:
				furos.append(Transform3D(Basis.IDENTITY, Vector3(x - 1.05 + i * 0.15, 1.10 + j * 0.13, FUNDOS + 0.525)))
		for c in 5:                                     # cabos pendurados e plugues em pe na mesa
			var cor: Color = [Color(0.45, 0.10, 0.08), Color(0.12, 0.26, 0.16), Color(0.45, 0.38, 0.18)][(k + c) % 3]
			l._roda(l, Vector3(x - 0.8 + c * 0.4, 0.88, FUNDOS + 0.98), 0.022, 0.14, Kit.material("latao"))
			l._bloco(l, Vector3(x - 0.8 + c * 0.4, 0.62, FUNDOS + 1.215), Vector3(0.02, 0.42, 0.02), l._cor(cor), false)
		var banco := l._grupo(Vector2(x - 0.95, FUNDOS + 1.8 + 0.25 * (k % 2)))
		l._roda(banco, Vector3(0, 0.56, 0), 0.19, 0.06, mad)
		l._roda(banco, Vector3(0, 0.28, 0), 0.03, 0.54, esc)
		if k == 5:
			continue
		var i_ := LUGAR.find(k)
		l._bloco(l, Vector3(x, 2.24, FUNDOS + 0.51), Vector3(1.5, 0.26, 0.03), l._cor(Color(0.66, 0.61, 0.48)), false)
		l._placa(l, tr(ORDEM[i_]), Vector3(x, 2.24, FUNDOS + 0.535), 0.0028, Color(0.10, 0.08, 0.06))
		var lamp := l._bola(l, Vector3(x, 1.98, FUNDOS + 0.53), 0.055, _apagado)
		var n := l._ponto(l, Vector3(x, 1.25, FUNDOS + 1.0), "Ouvir esta linha", 0.0, 2.3)
		linhas.append({"i": i_, "ponto": n, "lamp": lamp})
		n.usado.connect(_na_linha.bind(i_))
	linhas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.i < b.i)
	var x6 := 6.75
	l._bloco(l, Vector3(x6, 2.24, FUNDOS + 0.51), Vector3(1.5, 0.26, 0.03), l._cor(Color(0.66, 0.61, 0.48)), false)
	l._placa(l, "6", Vector3(x6, 2.24, FUNDOS + 0.535), 0.0032, Color(0.10, 0.08, 0.06))
	_lamp_sexta = l._bola(l, Vector3(x6, 1.98, FUNDOS + 0.53), 0.055, _apagado)
	sexta = l._ponto(l, Vector3(x6, 1.25, FUNDOS + 1.0), "Ouvir a linha 6", 0.0, 2.3)
	sexta.usado.connect(_ouvir_sexta)
	var bola := SphereMesh.new()
	bola.radius = 0.022
	bola.height = 0.044
	bola.radial_segments = 8
	bola.rings = 4
	bola.material = Kit.material("latao")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bola
	mm.instance_count = furos.size()
	for i in furos.size():
		mm.set_instance_transform(i, furos[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	l.add_child(mi)
	# a mesa da supervisora, no meio do salao, com o telefone que toca
	l._bloco(l, Vector3(-9.6, 0.38, -13), Vector3(1.0, 0.76, 1.8), mad)
	l._bloco(l, Vector3(3.4, 0.38, -13.4), Vector3(2.0, 0.76, 0.9), mad)
	l._bloco(l, Vector3(-9.6, 0.82, -13), Vector3(0.24, 0.12, 0.22), esc, false)
	l._bloco(l, Vector3(-9.6, 0.92, -13), Vector3(0.08, 0.06, 0.30), esc, false)
	telefone = l._ponto(l, Vector3(-9.6, 0.95, -13), "Atender o telefone", 0.0, 2.4)
	telefone.usado.connect(_atender)

func _as_baterias() -> void:
	var met := Sala.velho("metal")
	for f in 2:
		l._bloco(l, Vector3(-7.4, 0.30 + f * 0.95, NORTE + 0.8), Vector3(9.6, 0.08, 0.8), met)
		for k in 12:
			var x := -11.8 + k * 0.80
			l._bloco(l, Vector3(x, 0.62 + f * 0.95, NORTE + 0.8), Vector3(0.52, 0.56, 0.52), l._cor(Color(0.18, 0.26, 0.26), 0, 0.15), false)
			l._bloco(l, Vector3(x, 0.93 + f * 0.95, NORTE + 0.8), Vector3(0.30, 0.05, 0.08), Kit.material("latao"), false)
	l._bloco(l, Vector3(-0.35, 1.5, -25.5), Vector3(0.3, 1.8, 2.2), Sala.velho("escuro"))
	for k in 5:
		l._roda(l, Vector3(-0.53, 2.05, -26.3 + k * 0.4), 0.13, 0.03, l._cor(Color(0.76, 0.74, 0.64))).rotation = Vector3(0, 0, PI / 2)
	_alavanca = Node3D.new()
	_alavanca.position = Vector3(-0.56, 1.25, -25.5)
	l.add_child(_alavanca)
	l._bloco(_alavanca, Vector3(0, 0.22, 0), Vector3(0.05, 0.44, 0.05), Kit.material("latao"), false)
	l._bloco(_alavanca, Vector3(0, 0.44, 0), Vector3(0.07, 0.07, 0.40), l._cor(Color(0.55, 0.09, 0.06)), false)
	l._luz(l, Vector3(-1.4, 1.9, -25.5), Color(0.95, 0.35, 0.20), 0.5, 4.0)
	chave_geral = l._ponto(l, Vector3(-0.8, 1.3, -25.5), "Segure para ligar as baterias", 1.6, 2.2)
	chave_geral.usado.connect(_virar_chave)
	# o cabo entre as baterias e a chave ficou na outra mesa do salao
	cabo = l._achado(l, Vector3(3.4, 0.86, -13.4), "cabo_bateria", "Pegar o cabo de bateria", "Um cabo grosso, com garras. É o que falta nas baterias.", _acertar_cabo, 2.5)
	for k in 3:
		var aro := TorusMesh.new()
		aro.inner_radius = 0.15
		aro.outer_radius = 0.18
		l._malha(cabo, aro, Vector3(0.01 * k, -0.07 + k * 0.03, 0), l._cor(Color(0.32, 0.05, 0.04), 0.0, 0.6))
	for s: float in [-0.10, 0.10]:
		l._bloco(cabo, Vector3(s, -0.06, 0.26), Vector3(0.05, 0.04, 0.16), Kit.material("latao"), false, Vector3(0, s * 3, 0))

func _o_arquivo() -> void:
	for x: float in [3.4, 6.2]:
		_estante(Vector2(x, -25.8), 4.6, true, 0.7)
	_estante(Vector2(12.4, -26), 6.0, true, 0.7)
	l._bloco(l, Vector3(9.6, 0.38, -23.2), Vector3(1.5, 0.76, 0.8), Sala.velho("madeira"))
	registro = l._ponto(l, Vector3(9.6, 0.80, -23.2), "Ler o registro da noite", 0.0, 2.2)
	l._bloco(registro, Vector3.ZERO, Vector3(0.55, 0.05, 0.40), l._cor(Color(0.60, 0.55, 0.42)), false)
	registro.usado.connect(_ler)
	l._luz(l, Vector3(9.6, 1.8, -23.6), Color(0.55, 0.68, 0.90), 0.5, 4.0)
	saida = l._ponto(l, Vector3(8.0, 1.2, NORTE + 0.2), "Segure para sair pelos fundos", 1.5, 2.2)
	saida.usado.connect(_sair)

# ---------- por onde ele anda ----------

func _lado(p: Vector3) -> int:
	return 0 if p.z > 4.0 else (1 if p.x > 0 else -1)

## Da volta pela frente: entre um lado do predio e o outro ha sempre a esquina.
func _pela_rua(de: Vector3, ate: Vector3) -> Vector3:
	var a := _lado(de)
	var b := _lado(ate)
	if a == b:
		return ate
	if a != 0:
		return Vector3(19 * a, 0, 11)
	return ate if signf(de.x) == b and absf(de.x) > 15.0 else Vector3(19 * b, 0, 11)

# ---------- estado ----------

func repor() -> void:
	super()
	var s: int = Missoes.passo[missao]
	eventos.erase("saida")
	davi.controle = true
	_tocando = false
	_linha = -1
	_fita += 1
	_voz.stop()
	_tranco = 14.0
	_ronda = 30.0
	certas = 0
	ouvidas.clear()
	if s == 4:                                         # o que ele ja ouviu fica guardado com a partida
		for k in 5:
			if Missoes.itens.has("linha_%d" % k):
				ouvidas[k] = true
	_acender_linhas()
	for j in janelas:
		if j.has("pano"):
			_cortina(j, s >= 3 or s == 2 and j.fechada)
	if s >= 7:
		_cortina(janelas[5], false)
	_energia(s >= 2 and s < 8)
	_porta.rotation.y = 0.0
	_pontos()
	if s == 0:
		_toque.play()
	else:
		_toque.stop()
	dono.recolher()
	dono.sossego = false
	dono.comecar(VOLTAS, 6 if seguro.x < 0 else 2)
	dono.acordar(_em(Vector2(0, 11)))

func _pontos() -> void:
	var s: int = Missoes.passo[missao]
	telefone.ativo = s == 0
	chave_geral.ativo = s == 1 or s == 7
	chave_geral.progresso = 0.0
	chave_geral.texto = "Segure para desligar as baterias" if s == 7 else "Segure para ligar as baterias"
	_acertar_cabo()
	registro.ativo = s >= 3
	sexta.ativo = s == 6
	_lamp_sexta.material_override = _aceso if s == 6 else _apagado
	saida.ativo = s >= 8
	saida.progresso = 0.0
	for q in linhas:
		q.ponto.ativo = s in [4, 5]
		var faz := "Parar" if q.i == _linha else "Ligar" if s == 5 else "Ouvir de novo" if ouvidas.has(q.i) else "Ouvir"
		q.ponto.texto = tr(faz) + ": " + tr(ORDEM[q.i])
	for j in janelas:
		if j.has("ponto"):
			j.ponto.ativo = not j.fechada and s >= 2 and s < 7

func _acertar_cabo() -> void:
	var s: int = Missoes.passo[missao]
	var falta: bool = s < 2 and not Missoes.tem("cabo_bateria")
	cabo.ativo = falta
	cabo.visible = falta
	chave_geral.segurar = 0.0 if falta else 1.6
	if falta:
		chave_geral.texto = "Olhar a chave geral"

func levando() -> Array:
	return [tr("Cabo de bateria")] if Missoes.tem("cabo_bateria") and Missoes.passo[missao] == 1 else []

func _energia(sim: bool) -> void:
	for q in _lampadas:
		q.visible = sim
	for q in _tubos:
		q.material_override = _aceso if sim else _apagado
	_alavanca.rotation.z = -0.5 if sim else 0.5
	if sim:
		_motor.play()
	else:
		_motor.stop()

func _cortina(j: Dictionary, desce: bool) -> void:
	j.fechada = desce
	j.pano.visible = desce
	j.corpo.collision_layer = 1 if desce else 0
	j.luz.visible = not desce
	j.ponto.progresso = 0.0

func fechadas() -> int:
	return janelas.filter(func(j: Dictionary) -> bool: return j.fechada).size()

func alvo(id: String) -> Vector2:
	if id != missao or Missoes.feita(id):
		return Vector2.INF
	var p := davi.global_position
	var sala_ := 0 if p.z > SALAO else 1 if p.z > FUNDOS else 2 if p.x < 0 else 3
	match Missoes.passo[id]:
		0: return Vector2(0, SALAO) if sala_ == 0 else Vector2(-9.6, -13)
		1 when cabo.ativo and sala_ != 0: return Vector2(3.4, -13.4) if sala_ == 1 else Vector2(-10.4 if sala_ == 2 else 10.4, FUNDOS)
		1, 7: return Vector2(0, SALAO) if sala_ == 0 else Vector2(-0.8, -25.5) if sala_ == 2 else Vector2(-10.4, FUNDOS) if sala_ == 1 else Vector2(10.4, FUNDOS)
		2:
			if sala_ == 2:
				return Vector2(-10.4, FUNDOS)
			var melhor := Vector2.INF
			for j in janelas:
				if j.has("ponto") and not j.fechada:
					var q := Vector2(j.ponto.global_position.x, j.ponto.global_position.z)
					if melhor == Vector2.INF or q.distance_to(Vector2(p.x, p.z)) < melhor.distance_to(Vector2(p.x, p.z)):
						melhor = q
			return melhor
		3: return Vector2(9.6, -23.2) if sala_ == 3 else Vector2(10.4, FUNDOS) if sala_ != 2 else Vector2(-10.4, FUNDOS)
		4, 5: return Vector2(_x_da_vez(), FUNDOS + 1.4) if sala_ == 1 else Vector2(0, SALAO) if sala_ == 0 else Vector2(10.4 if sala_ == 3 else -10.4, FUNDOS)
		6: return Vector2(6.75, FUNDOS + 1.0)
		8: return Vector2(8, NORTE) if sala_ == 3 else Vector2(10.4, FUNDOS) if sala_ == 1 else Vector2(-10.4, FUNDOS)
	return Vector2.INF

## Diante de qual linha ele deve parar: a que falta ouvir e, depois de um erro, a proxima a ligar.
func _x_da_vez() -> float:
	var k := _linha
	if Missoes.passo[missao] == 5:
		k = certas if erros > 0 or Nivel.paz() else -1
	elif k < 0:
		for i in 5:
			if not ouvidas.has(i):
				k = i
				break
	return 0.0 if k < 0 or k > 4 else -6.75 + LUGAR[k] * 2.7

func em_perigo() -> bool:
	return dono.cacando()

func _passar(n: int) -> bool:
	if not Missoes.avancar(missao, n):
		return false
	_pontos()
	return true

func _atender() -> void:
	if not _passar(0):
		return
	_toque.stop()
	davi._tocar(Kit.som("clique"), -6, 0.8)
	davi._tocar(Kit.som("respiro"), -10, 1.0)
	legenda.emit("Ninguém fala. Só uma respiração. Depois, a linha cai.", 5.0)
	abrigar(Vector2(-6.4, -14.6))

func _virar_chave() -> void:
	if cabo.ativo:
		legenda.emit("Falta o cabo entre as baterias e a chave. Deve haver um no salão.", 4.5)
		return
	var liga: bool = Missoes.passo[missao] == 1
	if not _passar(1 if liga else 7):
		return
	_energia(liga)
	davi._tocar(Kit.som("choque"), -8, 0.7)
	abrigar(Vector2(-4.0, -24.0))
	if liga:
		Ruido.distrair(Vector3(-12, 1, -17), 60.0, "luz")
		legenda.emit("As luzes voltaram. Da rua se vê tudo aqui dentro.", 5.0)
	else:
		dono.atencao = minf(dono.atencao, 0.3)
		legenda.emit("DAVI — Escuro de novo. Agora devagar, até o arquivo.", 5.0)

func _baixar(j: Dictionary) -> void:
	_cortina(j, true)
	davi._tocar(Kit.som("batida"), -14, 1.5)
	_pontos()
	if fechadas() >= 4 and _passar(2):
		legenda.emit("Fechado. As luzes não aparecem mais na rua.", 4.0)
		abrigar(Vector2(0, -15.5))

func _ler() -> void:
	davi._tocar(Kit.som("pagina"), -6, 1)
	if not ler("Registro da noite", ["“Dia 12. Cinco ligações, todas da mesma voz, uma puxando a outra.\nPediu a mesa emprestada e nos mandou para casa.” O acidente foi no dia 14."]):
		legenda.emit("“Dia 12. Cinco ligações, todas da mesma voz, uma puxando a outra.\nPediu a mesa emprestada e nos mandou para casa.” O acidente foi no dia 14.", 9.0)
	if _passar(3):
		abrigar(Vector2(9.0, -22.4))

func _falar(som: String, texto: String) -> float:
	var a: AudioStreamWAV = Kit.som(som)
	_voz.stream = a
	_voz.play()
	var dura := maxf(a.get_length(), 3.0)
	legenda.emit(texto, dura + 1.0)
	return dura

func _na_linha(i: int) -> void:
	davi._tocar(Kit.som("clique"), -4, 0.9)
	if Missoes.passo[missao] == 5:
		_ligar(i)
		return
	if _linha == i:                                    # E de novo: desliga
		_fim_da_linha()
		return
	var primeira := ouvidas.is_empty()
	_fita += 1
	var esta := _fita
	_linha = i
	_tocando = true
	ouvidas[i] = true                                  # vale desde o comeco: cortar nao faz perder
	Missoes.itens["linha_%d" % i] = true
	_acender_linhas()
	_pontos()
	await _esperar(_falar(SONS[i], "[" + tr(ORDEM[i]) + "]\n" + tr(FALAS[i])))
	if esta != _fita or not is_inside_tree():
		return
	_fim_da_linha()
	if primeira:
		legenda.emit("DAVI — Essa voz… Lia?", 3.5)

func _fim_da_linha() -> void:
	_fita += 1
	_linha = -1
	_tocando = false
	_voz.stop()
	_acender_linhas()
	if ouvidas.size() == 5 and _passar(4):
		_apagar_linhas()
		legenda.emit("Cada ligação fala da anterior. Ligue as cinco na ordem em que foram feitas.", 7.0)
		abrigar(Vector2(0, -15.5))
		return
	_pontos()
	legenda.emit(tr("Ligações ouvidas: %d de 5.") % ouvidas.size(), 3.0)

func _acender_linhas() -> void:
	var s: int = Missoes.passo[missao]
	for k in 5:
		linhas[k].lamp.material_override = _aceso if s > 5 and s < 8 or s == 4 and ouvidas.has(k) or s == 5 and k < certas else _apagado

func _apagar_linhas() -> void:
	certas = 0
	_acender_linhas()

func _ligar(i: int) -> void:
	if i < certas:
		legenda.emit(tr("%s já está ligada. Falta a que veio depois dela.") % tr(ORDEM[i]), 3.5)
		return
	if i == certas:
		certas += 1
		_acender_linhas()
		davi._tocar(Kit.som("item"), -8, 0.8 + certas * 0.08)
		if certas == 5:
			if _passar(5):
				legenda.emit("As cinco linhas acesas. E mais uma, sem nome.", 4.5)
				abrigar(Vector2(0, -15.5))
			return
		legenda.emit(tr("Linhas ligadas: %d de 5.") % certas, 3.0)
		return
	erros += 1
	davi._tocar(Kit.som("sineta"), -2, 1.0)
	if Nivel.paz():                                    # no Explorador, nada se perde
		legenda.emit("Ainda não é essa. O losango dourado mostra a próxima.", 4.0)
		return
	_apagar_linhas()
	Ruido.distrair(Vector3(0, 1, FUNDOS + 1), 70.0, "sineta")
	legenda.emit("Ordem errada: a sineta tocou, e ele ouviu. Comece de novo pela linha do losango." if erros < 2 else "Escute o que cada uma diz: hospital, escola, bairro, hotel. A Gênesis ligou por último.", 5.0)

func _ouvir_sexta() -> void:
	if _tocando:
		return
	_tocando = true
	sexta.ativo = false
	var esta := _cena
	dono.sossego = true
	davi._tocar(Kit.som("clique"), -4, 0.9)
	await _esperar(_falar("lig_mae", "LIA — Mãe, leva o Davi para longe. Diz que eu viajei.\nE não deixa ele vir me procurar.") + 1.2)
	if esta != _cena or not is_inside_tree():
		return
	legenda.emit("DAVI — Foi ela. Ela tirou todo mundo daqui.", 4.0)
	await _esperar(4.0)
	if esta != _cena or not is_inside_tree():
		return
	_tocando = false
	_passar(6)
	_quebrar()

## A cortina do lado leste nao aguenta.
func _quebrar() -> void:
	dono.sossego = false
	dono.recolher()
	dono._onde = Vector2(17.0, -17.2)
	dono.i = 6
	dono.acordar(_em(Vector2(8, -17.2)))
	dono.olhar_para(_em(Vector2(8, -17.2)), 10.0)
	_cortina(janelas[5], false)
	_pontos()
	davi._tocar(Kit.som("batida"), 2, 0.8)
	davi._tocar(Kit.som("vidro"), 0, 0.7)
	davi.cam.tremor = 1.6
	dono.colocar(_em(Vector2(13 + Dono.LONGE, -17.2)), _em(Vector2(8, -17.2)))
	dono.bote(_como_vao(janelas[5]))
	dono.atencao = 0.5
	dono.ultimo = _em(Vector2(13, -17.2))
	legenda.emit("Ele arrancou uma cortina! Desligue as baterias, e agachado.", 5.0)

func _sair() -> void:
	if eventos.has("saida"):
		return
	eventos["saida"] = true
	saida.ativo = false
	davi.controle = false
	dono.sossego = true
	Missoes.avancar(missao, 8)
	Missoes.achar("sirene")
	davi._tocar(Kit.som("porta"), -2, 0.8)
	create_tween().tween_property(_porta, "rotation:y", -1.5, 1.4)
	await _esperar(1.8)
	Kit.fonte(self, "sirene_longe", -4).play()
	legenda.emit("Na cidade inteira, uma sirene começa a tocar. Ninguém a ligou daqui.", 6.0)
	await _esperar(6.0)
	eventos["fim"] = true
	terminou.emit()

# ---------- quadro a quadro ----------

func _physics_process(dt: float) -> void:
	_t += dt
	var p := davi.global_position
	var s: int = Missoes.passo[missao]
	_pulso(dt, p)
	if davi.morto or eventos.has("saida"):
		return
	if _linha >= 0:                                    # a que esta tocando pisca
		linhas[_linha].lamp.material_override = _aceso if fmod(_t, 0.7) < 0.45 else _apagado
	if s == 0 and _t > 4.0:                            # o telefone chama os dois
		_t = 0.0
		Ruido.distrair(Vector3(-13, 1, -13), 60.0, "telefone")
		_dizer("telefone", "Um telefone toca no salão. Lá fora, ele também escuta.", 4.5)
	_ronda -= dt * (1.6 if _lampadas[0].visible else 1.0)
	if _ronda < 0:
		_ronda = 34.0
		if dono.estado == Predador.ROTINA and dono.distancia(p) > 16:
			dono.perto_de = _nas_ruas(p, 2.0)
	_tranco -= dt
	if _tranco < 0 and dono.ativo and not dono.ocupado and not dono.cacando():      # esbarra na cortina fechada
		for j in janelas:
			if j.fechada and dono.distancia(_em(j.p)) < 8.0:
				_tranco = _rng.randf_range(16, 28)
				_voz_da_cortina(j)
				break

func _voz_da_cortina(j: Dictionary) -> void:
	var a := _alto_falante(Vector3(j.p.x, 1.8, j.p.y), 10.0)
	a.stream = Kit.som("batida")
	a.pitch_scale = 1.2
	a.play()
	a.finished.connect(a.queue_free)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.6)
	var volta := create_tween()
	volta.tween_property(j.pano, "position:z", 0.10, 0.06)
	volta.tween_property(j.pano, "position:z", 0.0, 0.35)

func _pulso(dt: float, p: Vector3) -> void:
	_bate -= dt
	var d := dono.distancia(p)
	if dono.ativo and d < 24 and _bate < 0 and not davi.morto and not _tocando:
		var k := 1.0 - d / 24.0
		_bate = lerpf(1.35, 0.6, k)
		_coracao.volume_db = lerpf(-24, -6, k)
		_coracao.play()
