class_name Portas
extends Node3D
## Secundaria Chave de Oito Toneladas, na cidade. Um chaveiro deixou tres chamados sem atender. As portas de aco nao abrem
## com nada que o jogador tenha, mas o T. rex cala qualquer coisa que toque: o alarme de um carro, um sinalizador, o gravador.
## Cada loja aberta passa a ser um abrigo. Missoes.portas guarda quais ja cederam.

const MISSAO := "portas"
## [nome, meio da fachada, giro (a frente e +z), quanto dura o alarme do carro; 0 nao tem carro]
const LOJAS := [["PADARIA", Vector2(-40, -27), 0.0, 32.0], ["RELOJOARIA", Vector2(42, -27), 0.0, 10.0], ["CHAVEIRO", Vector2(-8, -50), PI / 2, 0.0]]
const LARGO := 8.4
const FUNDO := 6.5
const VAO := 3.6                                 # largura da porta de aco
const ALTO := 2.7
## [onde, giro (a boca e +z)]: bancas de rua, de lata grossa. Ali ele nao alcanca.
const BANCAS := [[Vector2(-31, -14.6), PI], [Vector2(33, -14.6), PI], [Vector2(6.4, -47.5), -PI / 2]]
const PRETO := Color(0.03, 0.03, 0.035)

var c: Cidade
var l: Lugares
var caderno: Ponto
var fogo: Ponto
var fim: Ponto
var montes: Array[Ponto] = []
var bilhetes: Array[Ponto] = []
var sacolas: Array[Ponto] = []
var alarme := -1                                 # a loja cujo chamariz esta tocando
var falta := 0.0                                 # quanto ainda toca
var _grupos: Array[Node3D] = []
var _laminas: Array = []
var _trancas: Array[StaticBody3D] = []
var _carros: Array = []
var _piscas: Array = []
var _som: AudioStreamPlayer3D
var _pede := 0.0
var _t := 0.0

static func aberta(k: int) -> bool:
	return k in Missoes.portas

func passo() -> int:
	return Missoes.passo[MISSAO]

## Onde deixar buraco nas fileiras de predios.
static func borda(k: int) -> Vector2:
	var meio: float = LOJAS[k][1].x if LOJAS[k][2] == 0.0 else LOJAS[k][1].y
	return Vector2(meio - LARGO / 2, meio + LARGO / 2)

func _local(k: int, p: Vector3) -> Vector3:
	return _grupos[k].to_local(p)

func na_loja(k: int, p: Vector3) -> bool:
	var q := _local(k, p)
	return absf(q.x) < LARGO / 2 and q.z < -0.7 and q.z > -FUNDO

func na_banca(p: Vector3) -> int:
	for i in BANCAS.size():
		var q: Vector2 = (Vector2(p.x, p.z) - BANCAS[i][0]).rotated(BANCAS[i][1])
		if absf(q.x) < 1.35 and absf(q.y) < 1.0:
			return i
	return -1

func dentro(p: Vector3) -> bool:
	return na_banca(p) >= 0 or range(3).any(func(k: int) -> bool: return na_loja(k, p))

# ---------- montagem ----------

func montar(cidade: Cidade) -> void:
	c = cidade
	l = c.l
	c.add_child(self)
	for k in 3:
		_loja(k)
	_padaria(_grupos[0])
	_relojoaria(_grupos[1])
	_chaveiro(_grupos[2])
	for k in 3:
		_banca(k)
	_som = Kit.fonte3d(self, 120, 4)
	Ruido.distracao.connect(_barulho)

func _loja(k: int) -> void:
	var q: Array = LOJAS[k]
	var g := l._grupo(q[1], q[2])
	_grupos.append(g)
	var reb := Sala.velho("reboco")
	var beira := Sala.velho("concreto")
	l._bloco(g, Vector3(0, -0.10, -FUNDO / 2), Vector3(LARGO, 0.24, FUNDO), Sala.velho("azulejo" if k == 0 else "madeira"))
	l._muro(g, Vector2(-LARGO / 2, 0), Vector2(LARGO / 2, 0), 3.4, reb, [[LARGO / 2, VAO, 0.04, ALTO]])
	l._muro(g, Vector2(-LARGO / 2 + 0.1, -FUNDO), Vector2(-LARGO / 2 + 0.1, 0), 3.4, reb)
	l._muro(g, Vector2(LARGO / 2 - 0.1, -FUNDO), Vector2(LARGO / 2 - 0.1, 0), 3.4, reb)
	l._bloco(g, Vector3(0, 1.7, -FUNDO), Vector3(LARGO, 3.4, 0.2), reb)
	l._bloco(g, Vector3(0, 3.42, -FUNDO / 2), Vector3(LARGO, 0.08, FUNDO), reb, false)
	var tom: Color = [Color(0.66, 0.50, 0.36), Color(0.46, 0.50, 0.54), Color(0.60, 0.55, 0.44)][k]
	var alto: float = [10.3, 13.5, 13.5][k]
	for q2: Array in [[Vector3(0, (3.46 + alto) / 2, -6.8), Vector3(LARGO, alto - 3.46, 13.6), Vector3(LARGO, alto + 3.46, 13.6)], [Vector3(0, 1.73, -10.1), Vector3(LARGO, 3.46, 7.0), Vector3(LARGO, 3.46, 7.0)]]:
		var b := l._bloco(g, q2[0], q2[1], c._tijolo)
		b.set_instance_shader_parameter("tom", tom)
		b.set_instance_shader_parameter("caixa", q2[2])
		b.set_instance_shader_parameter("semente", 5.0 + k * 7.0)
	l._bloco(g, Vector3(0, alto, -6.8), Vector3(LARGO + 0.5, 0.32, 14.2), beira, false)
	l._bloco(g, Vector3(0, 3.95, 0.12), Vector3(5.6, 0.8, 0.14), l._cor([Color(0.34, 0.13, 0.08), Color(0.08, 0.16, 0.15), Color(0.32, 0.25, 0.07)][k]), false)
	l._placa(g, tr(q[0]), Vector3(0, 3.95, 0.21), 0.0078, Color(0.90, 0.84, 0.66))
	l._bloco(g, Vector3(0, ALTO + 0.18, 0.02), Vector3(VAO + 0.3, 0.42, 0.42), Sala.velho("metal"), false)      # a caixa do rolo
	for x: float in [-1.0, 1.0]:
		l._bloco(g, Vector3(x * (VAO / 2 + 0.03), ALTO / 2, 0.08), Vector3(0.10, ALTO, 0.12), Sala.velho("metal"), false)
	var aco := Sala.velho("metal").duplicate() as ShaderMaterial
	aco.set_shader_parameter("cor", Color(1.05, 1.0, 0.92))
	aco.set_shader_parameter("musgo", 0.08)
	var lam := []
	var n := 15
	for i in n:                                       # a porta, lamina por lamina
		var y := (i + 0.5) * ALTO / n
		var m := l._bloco(g, Vector3(0, y, 0.05), Vector3(VAO, ALTO / n + 0.004, 0.045), aco, false, Vector3(0.16, 0, 0))
		m.set_meta("casa", m.transform)
		lam.append(m)
	_laminas.append(lam)
	var t := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(VAO + 0.1, 3.2, 0.24)
	f.shape = s
	t.position = Vector3(0, 1.6, 0.05)
	t.add_child(f)
	g.add_child(t)
	_trancas.append(t)
	if q[3] > 0:
		_carro(k, g)
	else:
		_carros.append(null)
		_piscas.append([])

func _carro(k: int, g: Node3D) -> void:
	var onde := g.to_global(Vector3(0.1, 0, 1.75))
	var v := l._carro(Vector2(onde.x, onde.z), g.rotation.y + PI / 2 + 0.04)
	v.set_meta("casa", v.transform)
	var lata := Sala.velho("metal").duplicate() as ShaderMaterial
	lata.set_shader_parameter("cor", Color(0.62, 0.20, 0.13) if k == 0 else Color(0.20, 0.36, 0.52))
	for m: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		if m.material_override == Sala.velho("metal"):
			m.material_override = lata
	var vidro := l._cor(Color(0.10, 0.13, 0.15), 0, 0.08)
	var cromo := l._cor(Color(0.46, 0.45, 0.42), 0, 0.3)
	var preto := l._cor(PRETO, 0, 0.8)
	for z: float in [-0.78, 1.28]:                    # para-brisa e vidro de tras, inclinados
		l._bloco(v, Vector3(0, 1.02, z), Vector3(1.34, 0.56, 0.04), vidro, false, Vector3(0.55 if z < 0 else -0.55, 0, 0))
	l._bloco(v, Vector3(0, 0.84, -1.25), Vector3(1.50, 0.10, 1.25), lata, false, Vector3(-0.05, 0, 0))
	l._bloco(v, Vector3(0, 0.84, 1.62), Vector3(1.50, 0.10, 0.62), lata, false)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.20, 0.70]:
			l._bloco(v, Vector3(x * 0.735, 1.04, z), Vector3(0.02, 0.40, 0.78), vidro, false)
			l._bloco(v, Vector3(x * 0.832, 0.68, z + 0.22), Vector3(0.02, 0.03, 0.14), cromo, false)
		for z: float in [-0.64, 0.25, 1.14]:           # colunas e o vinco das portas
			l._bloco(v, Vector3(x * 0.735, 1.04, z), Vector3(0.05, 0.56, 0.06), lata, false)
			l._bloco(v, Vector3(x * 0.829, 0.54, z), Vector3(0.008, 0.46, 0.012), preto, false)
		for z: float in [-1.25, 1.25]:
			l._roda(v, Vector3(x * 0.80, 0.30, z), 0.38, 0.06, preto).rotation.z = PI / 2      # a caixa da roda
			l._roda(v, Vector3(x * 0.90, 0.26, z), 0.30, 0.10, Sala.velho("escuro")).rotation.z = PI / 2
			l._roda(v, Vector3(x * 0.955, 0.26, z), 0.15, 0.02, cromo).rotation.z = PI / 2
		l._bloco(v, Vector3(x * 0.88, 0.92, -0.62), Vector3(0.14, 0.10, 0.08), lata, false)
	for z: float in [-1.99, 1.99]:
		l._bloco(v, Vector3(0, 0.36, z), Vector3(1.66, 0.13, 0.10), cromo, false)
		l._bloco(v, Vector3(0, 0.60, z * 0.985), Vector3(0.72 if z < 0 else 0.40, 0.14, 0.03), preto, false)
	var luzes := []
	for z: float in [-1.96, 1.96]:
		for x: float in [-0.62, 0.62]:
			luzes.append(l._bloco(v, Vector3(x, 0.60, z), Vector3(0.26, 0.13, 0.05), l._cor(Color(1.0, 0.48, 0.06), 7.0), false))
		luzes.append(l._luz(v, Vector3(0, 0.75, z * 1.35), Color(1.0, 0.50, 0.12), 3.2, 9.0))
	_piscas.append(luzes)
	_carros.append(v)

func _banca(i: int) -> void:
	var g := l._grupo(BANCAS[i][0], BANCAS[i][1])
	var lata := Sala.velho("metal").duplicate() as ShaderMaterial
	lata.set_shader_parameter("cor", [Color(0.24, 0.40, 0.30), Color(0.24, 0.40, 0.30), Color(0.56, 0.42, 0.14)][i])
	l._bloco(g, Vector3(0, 1.25, -0.98), Vector3(2.8, 2.5, 0.08), lata)
	for x: float in [-1.38, 1.38]:
		l._bloco(g, Vector3(x, 1.25, 0), Vector3(0.08, 2.5, 1.96), lata)
	l._bloco(g, Vector3(0, 2.52, 0.1), Vector3(3.1, 0.08, 2.5), lata, true, Vector3(0.05, 0, 0))
	l._bloco(g, Vector3(0, 2.82, 1.12), Vector3(2.7, 0.5, 0.08), l._cor(Color(0.10, 0.13, 0.11) if i < 2 else Color(0.28, 0.20, 0.05)), false)
	l._placa(g, tr("JORNAIS") if i < 2 else tr("CHAVES"), Vector3(0, 2.82, 1.17), 0.0052, Color(0.90, 0.84, 0.66))
	l._bloco(g, Vector3(0, 0.95, -0.76), Vector3(2.6, 0.05, 0.36), Sala.velho("madeira"), false)
	l._luz(g, Vector3(0, 2.2, 0.1), Color(1.0, 0.78, 0.46), 1.0, 4.5)
	l._bola(g, Vector3(0, 2.36, 0.1), 0.06, l._cor(Color(1.0, 0.78, 0.46), 3.0))
	var r := RandomNumberGenerator.new()
	r.seed = 40 + i
	if i < 2:
		for k in 9:
			l._bloco(g, Vector3(-1.05 + (k % 5) * 0.5, 0.99 + 0.02 * (k % 2), -0.78), Vector3(0.36, 0.03 + 0.05 * r.randf(), 0.26), l._cor(Color(0.52, 0.49, 0.41) * r.randf_range(0.6, 1.0), 0, 0.95), false, Vector3(0, r.randf_range(-0.3, 0.3), 0))
		for k in 16:                                  # o reboco que caiu da marquise
			l._bola(g, Vector3(2.35 + r.randf_range(-0.5, 0.5), 0.05, 0.1 + r.randf_range(-0.5, 0.5)), r.randf_range(0.06, 0.13), Kit.material("pedra"), 0.75)
		var m := l._ponto(g, Vector3(2.35, 0.4, 0.1), "Encher a mochila de pedras", 0.0, 2.2)
		m.usado.connect(func() -> void:
			c.davi._tocar(Kit.som("pedra_bate"), -10, 1.2)
			Mochila.por("pedra", Mochila.maximo("pedra"))
			Mochila.escolher("pedra"))
		montes.append(m)
		return
	_chaves(g, Vector3(0, 1.75, -0.92), 2.4, 3, r)
	caderno = l._ponto(g, Vector3(-0.35, 1.05, -0.7), "Ler o caderno do chaveiro", 0.0, 2.3)
	l._bloco(caderno, Vector3(0, -0.04, 0), Vector3(0.34, 0.03, 0.25), l._cor(Color(0.72, 0.68, 0.55), 0.10, 0.9), false, Vector3(0, 0.15, 0))
	caderno.usado.connect(_leu)
	fogo = l._ponto(g, Vector3(0.75, 1.05, -0.7), "Pegar um sinalizador", 0.0, 2.3)
	var s := Kit.modelo("Sinalizador")
	s.rotation = Vector3(PI / 2, 0.8, 0)
	fogo.add_child(s)
	fogo.usado.connect(func() -> void:
		c.davi._tocar(Kit.som("item"), -8, 1)
		Mochila.por("sinalizador", 1)
		Mochila.escolher("sinalizador")
		acertar())

## Fileiras de chaves penduradas em pregos.
func _chaves(g: Node3D, p: Vector3, larg: float, linhas: int, r: RandomNumberGenerator) -> void:
	var cores := [Kit.material("latao"), l._cor(Color(0.44, 0.43, 0.40), 0, 0.35), l._cor(Color(0.30, 0.22, 0.13), 0, 0.6)]
	for y in linhas:
		for x in int(larg / 0.11):
			if r.randf() < 0.12:
				continue
			var n := Node3D.new()
			n.position = p + Vector3(-larg / 2 + x * 0.11, -y * 0.24, 0.03)
			n.rotation.z = r.randf_range(-0.12, 0.12)
			g.add_child(n)
			var m: Material = cores[r.randi() % 3]
			l._roda(n, Vector3.ZERO, 0.024, 0.008, m).rotation.x = PI / 2
			l._bloco(n, Vector3(0, -0.065, 0), Vector3(0.011, 0.09, 0.007), m, false)
			l._bloco(n, Vector3(0.012, -0.10, 0), Vector3(0.020, 0.018, 0.007), m, false)

func _bilhete(g: Node3D, p: Vector3, t: String, fala: String) -> Ponto:
	var n := l._ponto(g, p, t, 0.0, 2.4)
	l._bloco(n, Vector3(0, -0.05, 0), Vector3(0.24, 0.012, 0.17), l._cor(Color(0.72, 0.68, 0.55), 0.12, 0.9), false, Vector3(0, 0.3, 0))
	n.usado.connect(func() -> void:
		c.davi._tocar(Kit.som("pagina"), -6, 1.0)
		if not c.ler("Bilhete no balcão", [fala]):
			c.legenda.emit(fala, 7.0))
	bilhetes.append(n)
	return n

func _sacola(g: Node3D, p: Vector3, k: int, o_que: Dictionary) -> void:
	var n := l._ponto(g, p, "Pegar os mantimentos", 0.0, 2.8)
	for q: Array in {"curativo": [["Curativo", Vector3(-0.16, 0, 0), Vector3(0, 0.4, 0)]], "sinalizador": [["Sinalizador", Vector3(0.14, 0.0, 0.05), Vector3(PI / 2, 0.8, 0)], ["Sinalizador", Vector3(0.20, 0.0, -0.06), Vector3(PI / 2, 1.1, 0)]]}.values().reduce(func(a: Array, b: Array) -> Array: return a + b, []):
		var m := Kit.modelo(q[0])
		m.position = q[1]
		m.rotation = q[2]
		n.add_child(m)
	n.usado.connect(func() -> void:
		if not Missoes.pegar("portas_%d" % k):
			return
		for q: String in o_que:
			Mochila.por(q, o_que[q])
		c.davi._tocar(Kit.som("item"), -6, 1)
		acertar()
		if not c.dono.ativo:
			var s := _grupos[k].to_global(Vector3(0, 0, -2.4))
			c.abrigar(Vector2(s.x, s.z)))
	sacolas.append(n)

func _padaria(g: Node3D) -> void:
	var mad := Sala.velho("madeira")
	l._bloco(g, Vector3(-0.6, 0.52, -3.9), Vector3(4.4, 1.0, 0.6), mad)
	l._bloco(g, Vector3(-0.6, 1.03, -3.9), Vector3(4.6, 0.05, 0.72), Sala.velho("azulejo"), false)
	for y in 3:                                       # cestos vazios
		l._bloco(g, Vector3(-1.4, 0.9 + y * 0.55, -6.2), Vector3(4.6, 0.05, 0.45), mad, false)
		for x in 5:
			l._bloco(g, Vector3(-3.3 + x * 0.95, 1.0 + y * 0.55, -6.2), Vector3(0.62, 0.14, 0.36), l._cor(Color(0.30, 0.21, 0.12), 0, 0.95), false)
	l._bloco(g, Vector3(2.9, 0.9, -5.6), Vector3(1.9, 1.8, 1.5), Sala.velho("concreto"))      # o forno
	l._bloco(g, Vector3(2.9, 1.0, -4.83), Vector3(1.0, 0.5, 0.05), l._cor(PRETO), false)
	for k in 5:                                       # velas gastas ate o fim
		l._roda(g, Vector3(2.5 + 0.22 * (k % 3), 0.06, -1.5 - 0.2 * k), 0.035, 0.05 + 0.03 * (k % 2), l._cor(Color(0.60, 0.56, 0.44), 0, 0.6), 0.03)
	Restos.corpo(g, Vector3(-3.2, 0.02, -1.6), 1.1, "Nilda", false, true)
	Restos.corpo(g, Vector3(-3.3, 0.02, -2.7), 1.4, "Bento", false, true)
	for k in 31:                                      # dias riscados na parede
		l._bloco(g, Vector3(3.98, 1.65 - 0.26 * (k / 10), -1.0 - 0.11 * (k % 10)), Vector3(0.012, 0.17, 0.016), l._cor(PRETO), false, Vector3(0.10 * sin(k * 2.0), 0, 0))
	l._luz(g, Vector3(0, 2.7, -2.6), Color(0.86, 0.76, 0.60), 1.1, 6.5)
	_bilhete(g, Vector3(-1.5, 1.12, -3.8), "Ler o bilhete no balcão", "“O Osmar disse no rádio que já vem. Hoje faz trinta e um dias.\nAcabou a farinha.”")
	_sacola(g, Vector3(0.6, 1.10, -3.8), 0, {"curativo": 1, "sinalizador": 1})

func _relojoaria(g: Node3D) -> void:
	var mad := Sala.velho("madeira")
	var r := RandomNumberGenerator.new()
	r.seed = 19
	l._bloco(g, Vector3(0.4, 0.5, -3.7), Vector3(4.0, 0.95, 0.7), mad)
	var face := l._cor(Color(0.70, 0.67, 0.56), 0.06, 0.6)
	for k in 17:                                      # cada relogio parou numa hora
		var x := -3.5 + (k % 6) * 1.35 + r.randf_range(-0.15, 0.15)
		var y := 1.25 + (k / 6) * 0.68 + r.randf_range(-0.08, 0.08)
		var raio := r.randf_range(0.17, 0.27)
		var n := Node3D.new()
		n.position = Vector3(x, y, -6.36)
		g.add_child(n)
		l._roda(n, Vector3.ZERO, raio, 0.07, mad).rotation.x = PI / 2
		l._roda(n, Vector3(0, 0, 0.03), raio * 0.86, 0.03, face).rotation.x = PI / 2
		for q: Array in [[raio * 0.72, 0.012], [raio * 0.48, 0.020]]:
			var a := r.randf() * TAU
			l._bloco(n, Vector3(sin(a), cos(a), 0) * q[0] / 2 + Vector3(0, 0, 0.05), Vector3(q[1], q[0], 0.006), l._cor(PRETO), false, Vector3(0, 0, -a))
	for x: float in [-3.3, 3.4]:                      # dois de pe
		l._bloco(g, Vector3(x, 1.05, -5.9), Vector3(0.55, 2.1, 0.42), mad)
		l._roda(g, Vector3(x, 1.72, -5.68), 0.19, 0.03, face).rotation.x = PI / 2
		l._roda(g, Vector3(x, 0.95, -5.67), 0.09, 0.02, Kit.material("latao")).rotation.x = PI / 2
	Restos.corpo(g, Vector3(2.9, 0.02, -1.9), -1.3, "Nilda", false, true)
	l._luz(g, Vector3(0, 2.7, -3.0), Color(0.70, 0.78, 0.86), 1.2, 6.5)
	_bilhete(g, Vector3(-0.6, 1.08, -3.6), "Ler o bilhete no balcão", "“Dei corda em todos, para não ficar sozinha com o silêncio.\nHoje minha mão não fechou mais.”")
	_sacola(g, Vector3(1.4, 1.06, -3.6), 1, {"curativo": 1, "sinalizador": 1})

func _chaveiro(g: Node3D) -> void:
	var mad := Sala.velho("madeira")
	var r := RandomNumberGenerator.new()
	r.seed = 8
	_chaves(g, Vector3(0, 2.5, -6.36), 6.6, 7, r)
	l._bloco(g, Vector3(0.2, 0.42, -4.6), Vector3(3.0, 0.84, 0.75), mad)
	l._modelo(g, "Caixote", Vector3(3.2, 0.02, -5.2), Vector3(0, 0.3, 0))
	l._bloco(g, Vector3(-1.0, 0.92, -4.6), Vector3(0.34, 0.20, 0.24), Sala.velho("escuro"), false)      # o radio
	l._roda(g, Vector3(-1.12, 1.25, -4.68), 0.008, 0.5, Kit.material("metal"))
	l._bola(g, Vector3(-0.90, 0.95, -4.47), 0.014, l._cor(Color(0.9, 0.1, 0.05), 3.0))
	Restos.corpo(g, Vector3(0.5, 0.02, -3.2), 0.1, "Bento", false, true)
	l._luz(g, Vector3(0, 2.8, -3.0), Color(0.95, 0.78, 0.48), 1.3, 7.0, true)
	fim = l._ponto(g, Vector3(0.6, 0.95, -4.3), "Ler a última página de Osmar", 0.0, 3.0)
	l._bloco(fim, Vector3(0, -0.07, -0.2), Vector3(0.34, 0.03, 0.25), l._cor(Color(0.72, 0.68, 0.55), 0.14, 0.9), false, Vector3(0, -0.2, 0))
	fim.usado.connect(_terminar)
	_sacola(g, Vector3(-2.6, 0.12, -2.0), 2, {"curativo": 2, "sinalizador": 2})

# ---------- estado ----------

func repor() -> void:
	_calar()
	for k in 3:
		_por(k, aberta(k))
	acertar()

func acertar() -> void:
	var p := passo()
	var pode: bool = Missoes.passo["mesa"] >= 8
	caderno.ativo = pode and p <= 0
	fogo.ativo = p == 3 and Mochila.itens.sinalizador == 0
	fogo.visible = fogo.ativo
	for m in montes:
		m.ativo = p > 0
	for k in 2:
		bilhetes[k].ativo = aberta(k)
	for k in 3:
		sacolas[k].ativo = aberta(k) and not Missoes.tem("portas_%d" % k)
		sacolas[k].visible = not Missoes.tem("portas_%d" % k)
	fim.ativo = p == 4

## A porta e o carro no lugar, ou ja como o T. rex deixou.
func _por(k: int, sim: bool) -> void:
	_trancas[k].collision_layer = 0 if sim else 1
	for i in _laminas[k].size():
		_laminas[k][i].transform = _caida(k, i) if sim else _laminas[k][i].get_meta("casa")
	if _carros[k]:
		_carros[k].transform = _virado(k) if sim else _carros[k].get_meta("casa")

## As de cima ficam presas no rolo, tortas; as outras caem para dentro.
func _caida(k: int, i: int) -> Transform3D:
	var de: Transform3D = _laminas[k][i].get_meta("casa")
	var n: int = _laminas[k].size()
	if i >= n - 3:
		return Transform3D(Basis.from_euler(Vector3(0.5 + 0.2 * (n - i), 0, 0.03 * (i % 2))), de.origin + Vector3(0, 0.08 * (n - i), -0.05 * (n - i)))
	return Transform3D(Basis.from_euler(Vector3(PI / 2 + 0.05 * sin(i * 2.0), 0.55 * sin(i * 3.7 + k), 0.04 * cos(i))), Vector3(0.5 * sin(i * 5.1 + k), 0.05 + 0.015 * i, -0.5 - 0.13 * i))

## De rodas para cima, na calcada ao lado.
func _virado(k: int) -> Transform3D:
	var g := _grupos[k]
	return g.transform * Transform3D(Basis.from_euler(Vector3(PI, 0.55, 0.08)), Vector3(5.7, 1.36, 2.2))

func _leu() -> void:
	Missoes.achar(MISSAO)
	if not Missoes.avancar(MISSAO, 0):
		return
	c.davi._tocar(Kit.som("pagina"), -6, 1.0)
	if not c.ler("Caderno do chaveiro", ["“Chamados. 1: padaria, gente presa. 2: relojoaria, gente presa. 3: a minha, por último.\nPorta de aço sem luz não sobe. Só derrubando.” — Osmar"]):
		c.legenda.emit("“Chamados. 1: padaria, gente presa. 2: relojoaria, gente presa. 3: a minha, por último.\nPorta de aço sem luz não sobe. Só derrubando.” — Osmar", 8.0)
	c.abrigar(BANCAS[2][0] + Vector2(-0.4, 0))
	acertar()
	_conferir()

func _conferir() -> void:
	for k in 3:
		if aberta(k):
			Missoes.avancar(MISSAO, k + 1)

func _terminar() -> void:
	if passo() != 4:
		return
	c.davi._tocar(Kit.som("pagina"), -6, 0.9)
	if not c.ler("Última página de Osmar", ["“Eu tinha a chave de todas. Ouvi os dois me chamarem no rádio, até pararem.\nEle estava na rua. Eu não fui.”"]):
		c.legenda.emit("“Eu tinha a chave de todas. Ouvi os dois me chamarem no rádio, até pararem.\nEle estava na rua. Eu não fui.”", 8.5)
	Missoes.avancar(MISSAO, 4)
	Caderno.observar("trex", 0.2)
	acertar()
	if not c.dono.ativo:
		var s := _grupos[2].to_global(Vector3(0, 0, -1.8))
		c.abrigar(Vector2(s.x, s.z))

func levando() -> Array:
	return [tr("Portas") + "  " + str(Missoes.portas.size()) + "/3"] if passo() in [1, 2, 3] else []

func _vec(k: int, p: Vector3) -> Vector2:
	var q := _grupos[k].to_global(p)
	return Vector2(q.x, q.z)

func alvo() -> Vector2:
	var p := passo()
	if p == 0:
		return BANCAS[2][0]
	if p < 0 or p > 4:
		return Vector2.INF
	if p == 4:
		return _vec(2, Vector3(0, 0, -3.4))
	if alarme >= 0 or c.dono.ativo:                  # ele vem: a banca mais perto
		var d := Vector2(c.davi.global_position.x, c.davi.global_position.z)
		var b: Vector2 = BANCAS[0][0]
		for q: Array in BANCAS:
			if d.distance_to(q[0]) < d.distance_to(b):
				b = q[0]
		return b
	if p > 1 and not Missoes.tem("portas_%d" % (p - 2)):      # primeiro ver o que havia na que abriu
		return _vec(p - 2, Vector3(0, 0, -2.6))
	return _vec(p - 1, Vector3(0, 0, 3.2))

func marcas() -> Array:
	return range(3).filter(func(k: int) -> bool: return passo() > 0).map(func(k: int) -> Array: return [LOJAS[k][0], _vec(k, Vector3(0, 0, 0.5))])

# ---------- o chamariz ----------

func _barulho(p: Vector3, _alcance: float, som: String) -> void:
	if passo() < 1 or passo() > 3 or som == "carro":
		return
	for k in 3:
		if aberta(k):
			continue
		var q := _local(k, p)
		if _carros[k]:
			if som == "pedra" and absf(q.x) < 2.5 and absf(q.z - 1.75) < 1.5 and p.y < 2.2:
				_disparar(k, LOJAS[k][3])
		elif som not in ["pedra", "agua"] and passo() == 3 and absf(q.x) < 4.0 and q.z > -0.5 and q.z < 5.0:
			_disparar(k, 4.0)

func _disparar(k: int, s: float) -> void:
	var novo := alarme != k
	if novo:
		_calar()
	alarme = k
	falta = s
	if _carros[k]:
		_som.global_position = _carros[k].global_position + Vector3.UP
		if novo:
			_som.stream = Kit.som("alarme_carro_loop")
			_som.play()
	c._fica = maxf(c._fica, 20.0)
	if not c.dono.ativo:
		c._chamar(c.davi.global_position)
		c._fica = 45.0
		c.legenda.emit("Ele ouviu. Entre na banca de lata e fique lá dentro.", 5.0)

func _calar() -> void:
	alarme = -1
	falta = 0.0
	if _som:
		_som.stop()
	for q: Array in _piscas:
		for m: Node3D in q:
			m.visible = false

## [o ponto que ele morde, para dentro, largura]
func _boca(k: int) -> Array:
	var g := _grupos[k]
	return [g.to_global(Vector3(0, 1.0, 2.5 if _carros[k] else 0.25)), -g.global_basis.z, 2.0]

func vigiar(dt: float, p: Vector3) -> void:
	_t += dt
	var q := Vector2(p.x, p.z)
	if passo() < 0 and Missoes.passo["mesa"] >= 8 and q.distance_to(BANCAS[2][0]) < 15 and not c.dono.ativo:
		Missoes.achar(MISSAO)
		c.legenda.emit("Uma banca de chaveiro, com a luz acesa e um caderno aberto.", 4.5)
		acertar()
	if passo() == 3 and fogo.ativo != (Mochila.itens.sinalizador == 0):
		acertar()
	var dono := c.dono
	if alarme >= 0:
		falta -= dt
		var liga := fmod(_t, 0.62) < 0.31
		for m: Node3D in _piscas[alarme]:
			m.visible = liga
		_pede -= dt
		if _pede < 0:
			_pede = 0.9
			var b := _boca(alarme)
			Ruido.distrair(b[0], 130, "carro")
		c._fica = maxf(c._fica, 9.0)
		if dono.ativo and not dono.cacando() and not dono.na_janela() and dono._vai.is_empty() and dono.distancia(_boca(alarme)[0]) < 24:
			dono.espiar(_boca(alarme), 12.0)
		if falta <= 0 and not dono.na_janela():
			if _carros[alarme] and dono.ativo:
				c._dizer("calou", "O alarme parou antes de ele chegar. Jogue outra pedra no carro.", 4.5)
			_calar()
	if dono.na_janela() and dono._corte >= 0.52:
		for k in 3:
			if not aberta(k) and dono._janela[0].distance_to(_boca(k)[0]) < 0.3:
				_ceder(k)

## Ele abocanha o que toca: o carro voa e a porta vai junto.
func _ceder(k: int) -> void:
	Missoes.portas.append(k)
	_calar()
	_trancas[k].collision_layer = 0
	var s := Kit.fonte3d(self, 140, 8)
	s.global_position = _boca(k)[0]
	s.stream = Kit.som("porta_aco")
	s.finished.connect(s.queue_free)
	s.play()
	var perto := clampf(1.5 - c.dono.distancia(c.davi.global_position) / 22.0, 0.25, 1.1)
	c.davi.cam.tremor = maxf(c.davi.cam.tremor, perto)
	for i in _laminas[k].size():
		var m: Node3D = _laminas[k][i]
		var de: Transform3D = m.transform
		var ate := _caida(k, i)
		create_tween().tween_method(func(f: float) -> void:
			m.transform = Transform3D(Basis(de.basis.get_rotation_quaternion().slerp(ate.basis.get_rotation_quaternion(), f)), de.origin.lerp(ate.origin, f) + Vector3(0, 0.35 * sin(f * PI), 0)), 0.0, 1.0, 0.45 + 0.03 * i).set_delay(0.02 * i)
	if _carros[k]:
		var v: Node3D = _carros[k]
		var de: Transform3D = v.transform
		var ate := _virado(k)
		create_tween().tween_method(func(f: float) -> void:
			v.transform = Transform3D(Basis(de.basis.get_rotation_quaternion().slerp(ate.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, f))), de.origin.lerp(ate.origin, f) + Vector3(0, 2.6 * sin(f * PI), 0)), 0.0, 1.0, 0.85)
	_poeira(k)
	c._fica = 6.0
	Missoes.salvar()
	_conferir()
	acertar()
	c._dizer("cedeu", "A porta cedeu. Espere ele ir embora.", 4.5)

func _poeira(k: int) -> void:
	var f := CPUParticles3D.new()
	var m := QuadMesh.new()
	m.size = Vector2(1.5, 1.5)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _nuvem()
	mat.albedo_color = Color(0.50, 0.46, 0.40, 0.30)
	mat.roughness = 1.0
	m.material = mat
	f.mesh = m
	f.amount = 40
	f.lifetime = 2.6
	f.one_shot = true
	f.explosiveness = 0.9
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(1.8, 1.2, 0.4)
	f.direction = Vector3(0, 0.3, 1)
	f.spread = 60
	f.gravity = Vector3(0, -0.25, 0)
	f.initial_velocity_min = 0.6
	f.initial_velocity_max = 2.4
	f.damping_min = 0.8
	f.damping_max = 1.4
	f.scale_amount_min = 0.7
	f.scale_amount_max = 1.9
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	f.color_ramp = g
	mat.vertex_color_use_as_albedo = true
	f.position = Vector3(0, 1.3, 0.3)
	_grupos[k].add_child(f)
	f.finished.connect(f.queue_free)
	f.emitting = true

func _nuvem() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t
