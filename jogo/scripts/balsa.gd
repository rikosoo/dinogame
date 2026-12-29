class_name Balsa
extends Node3D
## Secundaria O Balseiro: a balsa de Damiao atravessa o lago puxada a mao por um cabo, com o Espinossauro embaixo.
## Puxar mexe a agua; parar acalma; uma pedra longe distrai. No meio, a boia do sino conta como ele fez vinte e tres pessoas passarem.

const MISSAO := "balsa"
const A := Vector2(2.3, -33.0)               # encostada na margem noroeste
const B := Vector2(20.9, -21.2)              # e na sudeste
const PLACA := Vector2(-0.2, -36.2)
const BOTE := Vector2(7.5, -39.2)
const NOMES := Vector2(24.6, -18.2)
const SEGURO := Vector2(1.6, -37.0)
const ALTO := 0.24                           # o tabuado, acima da agua
const RAPIDEZ := 0.75
const MEIO := 11.0                           # onde a balsa passa pela boia
const LONGE := 46.0
const LIVRO := [["“Primeira viagem: seis pessoas. Ele veio atrás da balsa.”", 5.0],
	["“Quando o sino toca, ele vai para o sino. Fiquei na boia, e a balsa passou.”", 6.0],
	["“Quarta viagem. Chegaram todos. Agora falta alguém tocar para mim.”", 6.0]]

var l: Lugares
var campo: Node3D
var casco: Node3D
var andou := 0.0                             # metros desde A
var volta := false                           # esta voltando para A
var puxando := false
var a_bordo := false
var ativo := false
var placa: Ponto
var roldana: Ponto
var por: Ponto
var puxar: Ponto
var caixa: Ponto
var nomes: Ponto
var deixar: Ponto
var soltar: Ponto
var _polia: Node3D
var _na_boia: Node3D
var _boia: Node3D
var cabo: MeshInstance3D
var _corda: MeshInstance3D
var _fim: Array[CollisionShape3D] = []       # as duas pontas da balsa: [A, B]
var _sino: AudioStreamPlayer3D
var _range: AudioStreamPlayer3D
var _t_sino := 0.0
var _t_aviso := 0.0
var _t_anel := 0.0
var _t := 0.0
var _show := false
var _cena := 0

static func rumo() -> Vector2:
	return (B - A).normalized()

static func boia() -> Vector2:
	return A + rumo() * MEIO + rumo().orthogonal() * 2.7

static func limpo(p: Vector2) -> bool:
	return p.distance_to(A) < 5.0 or p.distance_to(B) < 5.0 or p.distance_to(PLACA) < 2.6 or p.distance_to(BOTE) < 3.2 or p.distance_to(NOMES) < 3.0

func _chao(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, campo.altura(q.x, q.y) + y, q.y)

func _tona(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, campo.agua + y, q.y)

func onde() -> Vector2:
	return A + rumo() * andou

func passo() -> int:
	return Missoes.passo[MISSAO]

# ---------- montagem ----------

func montar() -> void:
	campo = l.campo
	_margens()
	_montar_casco()
	_montar_boia()
	_memorial()
	repor()

## Uma vara entre dois pontos.
func _vara(pai: Node3D, a: Vector3, b: Vector3, raio: float, mat: Material) -> MeshInstance3D:
	var m := l._roda(pai, (a + b) / 2, raio, a.distance_to(b), mat)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	m.basis = Basis(x, y, x.cross(y))
	return m

func _margens() -> void:
	var mad := Sala.velho("madeira")
	var aco := l._cor(Color(0.16, 0.17, 0.17), 0, 0.5)
	var lado := rumo().orthogonal() * -1.12
	var pontas: Array[Vector3] = []
	for q: Array in [[A, -1.0], [B, 1.0]]:
		var fora: Vector2 = q[0] + rumo() * q[1] * 3.4
		var g := l._grupo(fora + lado)
		l._roda(g, Vector3(0, 0.6, 0), 0.11, 2.0, mad)
		pontas.append(Vector3(fora.x + lado.x, campo.agua + 1.15, fora.y + lado.y))
		# a prancha, do chao firme ate o tabuado
		var perto: Vector2 = q[0] + rumo() * q[1] * 1.72
		var de := _chao(fora, -0.03)
		var ate := _tona(perto, ALTO - 0.03)
		var z := (ate - de).normalized()
		var x := Vector3.UP.cross(z).normalized()
		var p := Node3D.new()
		p.transform = Transform3D(Basis(x, z.cross(x), z), (de + ate) / 2)
		add_child(p)
		for k in 3:
			l._bloco(p, Vector3(-0.52 + k * 0.52, 0, 0), Vector3(0.48, 0.06, de.distance_to(ate)), mad)
	cabo = _vara(self, pontas[0], pontas[1], 0.014, aco)
	var t := l._grupo(PLACA, 0.5 + PI)
	l._roda(t, Vector3(0, 0.7, 0), 0.05, 1.6, mad)
	l._bloco(t, Vector3(0, 1.25, 0.06), Vector3(0.95, 0.52, 0.05), mad, false, Vector3(0, 0, 0.03))
	l._placa(t, "TRAVESSIA", Vector3(0, 1.36, 0.092), 0.0016, Color(0.88, 0.85, 0.74))
	l._placa(t, "DAMIÃO", Vector3(0, 1.17, 0.092), 0.0012, Color(0.80, 0.76, 0.62))
	l._modelo(t, "Lanterna", Vector3(0.38, 0, 0.35), Vector3(0, 0.4, 0))
	l._luz(t, Vector3(0.3, 1.5, 0.8), Color(1.0, 0.74, 0.40), 1.1, 6.5)
	placa = l._ponto(t, Vector3(0, 1.2, 0.2), "Ler a tábua", 0.0, 2.6)
	placa.usado.connect(_ler_placa)
	var b := l._grupo(BOTE, 0.9)                               # o bote virado, com a roldana embaixo da proa
	var fundo := l._bola(b, Vector3(0, 0.10, 0), 1.0, mad, 0.9)
	fundo.scale = Vector3(0.62, 0.62, 1.75)
	l._bloco(b, Vector3(0, 0.62, 0), Vector3(0.07, 0.10, 1.7), mad, false)
	Kit.caixa(b, Vector3(0, 0.3, 0), Vector3(1.0, 0.6, 2.8), "madeira").visible = false
	campo._obstaculo(BOTE.x, BOTE.y, 1.3)
	roldana = l._achado(b, Vector3(0.95, 0.12, 0.9), "roldana", "Pegar a roldana", "O ferro está gasto no meio. Atrás, riscado: Damião.", _pegou_roldana, 2.8)
	_roldana(roldana)
	l._luz(b, Vector3(1.2, 1.1, 1.1), Color(1.0, 0.82, 0.55), 0.7, 3.0)

func _roldana(pai: Node3D) -> void:
	var f := l._cor(Color(0.36, 0.20, 0.12), 0, 0.55)
	l._roda(pai, Vector3.ZERO, 0.13, 0.05, f).rotation.z = PI / 2
	for x: float in [-0.03, 0.03]:
		l._roda(pai, Vector3(x, 0, 0), 0.155, 0.012, f).rotation.z = PI / 2
	l._bloco(pai, Vector3(0, 0.12, 0), Vector3(0.09, 0.26, 0.05), l._cor(Color(0.12, 0.12, 0.12), 0, 0.5), false)

func _montar_casco() -> void:
	casco = Node3D.new()                                       # a frente (-z) olha para B
	casco.rotation.y = atan2(-rumo().x, -rumo().y)
	add_child(casco)
	var mad := Sala.velho("madeira")
	for x: float in [-0.95, 0.0, 0.95]:
		l._roda(casco, Vector3(x, 0.0, 0), 0.20, 3.3, Kit.material("casca")).rotation.x = PI / 2
	for k in 9:
		l._bloco(casco, Vector3(0.02 * sin(k * 3.0), ALTO - 0.03, -1.52 + k * 0.38), Vector3(2.6, 0.06, 0.35), mad, false, Vector3(0, 0.02 * sin(k * 5.0), 0))
	var piso := StaticBody3D.new()                             # so o corpo do piso, para nao tropecar nas tabuas
	casco.add_child(piso)
	_parede(piso, Vector3(0, ALTO - 0.1, 0), Vector3(2.6, 0.2, 3.44))
	var beira := StaticBody3D.new()                            # ninguem cai da balsa
	beira.collision_layer = 8
	casco.add_child(beira)
	for x: float in [-1.36, 1.36]:
		_parede(beira, Vector3(x, 1.7, 0), Vector3(0.1, 3.0, 3.6))
	for z: float in [1.78, -1.78]:
		_fim.append(_parede(beira, Vector3(0, 1.7, z), Vector3(2.8, 3.0, 0.1)))
	for z: float in [-1.35, 1.35]:                             # o corrimao do lado do cabo
		l._roda(casco, Vector3(1.12, 0.70, z), 0.045, 0.95, mad)
		l._roda(casco, Vector3(-1.2, 0.60, z), 0.04, 0.75, mad)
	_vara(casco, Vector3(-1.2, 0.93, -1.4), Vector3(-1.2, 0.93, 1.4), 0.03, mad)
	_polia = Node3D.new()
	_polia.position = Vector3(1.12, 1.05, -0.55)
	casco.add_child(_polia)
	l._roda(_polia, Vector3(0, -0.45, 0), 0.05, 0.9, mad)
	_roldana(_polia)
	por = l._ponto(casco, Vector3(1.0, 1.0, -0.55), "Segure para pôr a roldana", 1.6, 2.8)
	por.usado.connect(_pos_roldana)
	puxar = l._ponto(casco, Vector3(1.0, 1.1, -0.2), "Segure para puxar o cabo", 600.0, 2.6)
	puxar.cede = true
	puxar.girou.connect(_rangeu)
	deixar = l._ponto(casco, Vector3(0.6, 0.9, 1.35), "Segure para deixar a corda no sino", 1.8, 2.4)
	deixar.usado.connect(_decidir.bind("amarrou"))
	soltar = l._ponto(casco, Vector3(-0.8, 0.9, 1.35), "Segure para soltar a corda do sino", 1.8, 2.4)
	soltar.usado.connect(_decidir.bind("soltou"))
	l._modelo(casco, "Lanterna", Vector3(-1.0, ALTO, -1.35), Vector3(0, 0.5, 0))
	l._luz(casco, Vector3(-0.6, 1.5, -0.8), Color(1.0, 0.72, 0.38), 0.9, 6.0)
	_range = Kit.fonte3d(casco, 30, 0.0)
	_corda = MeshInstance3D.new()
	add_child(_corda)

func _parede(corpo: StaticBody3D, p: Vector3, tam: Vector3) -> CollisionShape3D:
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	f.shape = s
	f.position = p
	corpo.add_child(f)
	return f

func _montar_boia() -> void:
	_boia = Node3D.new()
	_boia.position = _tona(boia())
	add_child(_boia)
	var ferro := Sala.velho("escuro")
	var verm := l._cor(Color(0.45, 0.12, 0.07), 0, 0.7)
	l._roda(_boia, Vector3(0, 0.05, 0), 0.62, 0.55, verm)
	l._roda(_boia, Vector3(0, 0.36, 0), 0.62, 0.06, ferro)
	for k in 4:
		var a := TAU * k / 4 + 0.4
		_vara(_boia, Vector3(cos(a) * 0.5, 0.36, sin(a) * 0.5), Vector3(cos(a) * 0.10, 1.75, sin(a) * 0.10), 0.025, ferro)
	var bronze := l._cor(Color(0.42, 0.30, 0.10), 0, 0.35)
	bronze.metallic = 0.7
	l._roda(_boia, Vector3(0, 1.36, 0), 0.20, 0.30, bronze, 0.10)
	l._roda(_boia, Vector3(0, 1.20, 0), 0.23, 0.04, bronze)
	l._bola(_boia, Vector3(0, 1.17, 0), 0.05, ferro)
	l._bola(_boia, Vector3(0, 1.82, 0), 0.05, l._cor(Color(1.0, 0.3, 0.1), 3.0))
	l._luz(_boia, Vector3(0, 2.1, 0), Color(1.0, 0.45, 0.22), 0.9, 6.0)
	# o chapeu dele, preso no ferro ha vinte e dois anos
	l._roda(_boia, Vector3(-0.34, 0.41, 0.30), 0.19, 0.015, l._cor(Color(0.34, 0.27, 0.16), 0, 0.95))
	l._roda(_boia, Vector3(-0.34, 0.47, 0.30), 0.10, 0.11, l._cor(Color(0.34, 0.27, 0.16), 0, 0.95), 0.08)
	_na_boia = Node3D.new()
	_boia.add_child(_na_boia)
	l._bloco(_na_boia, Vector3(0.30, 0.50, -0.22), Vector3(0.36, 0.22, 0.26), l._cor(Color(0.20, 0.25, 0.20), 0, 0.5), false, Vector3(0, 0.6, 0))
	caixa = l._ponto(_boia, Vector3(0, 0.8, 0), "Segure para puxar a caixa", 3.4, 4.0)
	caixa.usado.connect(_pegou_caixa)
	caixa.girou.connect(func() -> void: campo.davi._tocar(Kit.som("agua1"), -12, randf_range(0.8, 1.0)))
	_sino = Kit.fonte3d(_boia, 95, 6.0)
	_sino.position.y = 1.3
	_sino.stream = Kit.som("sino_boia")

## Na outra margem: vinte e tres estacas, e uma com o chapeu desenhado.
func _memorial() -> void:
	var g := l._grupo(NOMES, atan2(-rumo().x, -rumo().y))
	var mad := Sala.velho("madeira")
	for k in 23:
		var a := -1.25 + 2.5 * k / 22.0
		var q := Vector2(sin(a), -cos(a)) * (1.9 + 0.12 * sin(k * 2.3))
		var w := NOMES + q.rotated(-g.rotation.y)
		var y: float = campo.altura(w.x, w.y) - campo.altura(NOMES.x, NOMES.y)
		l._roda(g, Vector3(q.x, y + 0.30, q.y), 0.035, 0.75 + 0.12 * sin(k * 1.7), mad, 0.022).rotation = Vector3(0.07 * sin(k * 3.1), 0, 0.07 * cos(k * 2.0))
		if k % 3 == 0:
			l._bloco(g, Vector3(q.x, y + 0.52, q.y), Vector3(0.09, 0.03, 0.09), l._cor([Color(0.45, 0.10, 0.08), Color(0.12, 0.20, 0.34), Color(0.50, 0.42, 0.22)][(k / 3) % 3], 0, 0.95), false, Vector3(0, k, 0))
	l._roda(g, Vector3(0, 0.55, -0.7), 0.06, 1.4, mad)
	l._bloco(g, Vector3(0, 1.05, -0.63), Vector3(1.05, 0.50, 0.05), mad, false)
	l._placa(g, "DAMIÃO", Vector3(0, 1.15, -0.60), 0.0017, Color(0.90, 0.87, 0.76))
	l._placa(g, "23", Vector3(0, 0.95, -0.60), 0.0016, Color(0.80, 0.76, 0.62))
	l._luz(g, Vector3(0, 1.7, 0.4), Color(0.72, 0.84, 0.90), 0.9, 5.0)
	nomes = l._ponto(g, Vector3(0, 1.0, -0.4), "Ler a tábua", 0.0, 2.8)
	nomes.usado.connect(_ler_nomes)

# ---------- estado ----------

## Quem morre no lago volta para a margem, e a balsa tambem.
func repor() -> void:
	_cena += 1
	if passo() == 3:
		Missoes.passo[MISSAO] = 2
	andou = 22.03 if passo() in [5, 6] else 0.0
	volta = passo() in [5, 6]
	puxando = false
	a_bordo = false
	_show = false
	_t_aviso = 0.0
	_mover(0.0)
	_grade(true)
	acertar()

func acertar() -> void:
	var p := passo()
	placa.ativo = p < 0
	roldana.ativo = p == 0
	roldana.visible = not Missoes.tem("roldana") and p <= 0
	por.ativo = p == 1
	_polia.visible = p >= 2
	puxar.ativo = p in [2, 4] or p >= 7
	caixa.ativo = p == 3
	_na_boia.visible = p < 4
	nomes.ativo = p == 5
	deixar.ativo = p == 6
	soltar.ativo = p == 6
	for n: Ponto in [por, caixa, deixar, soltar]:
		n.progresso = 0.0
	_esticar()

func levando() -> Array:
	var r := []
	if Missoes.tem("roldana") and passo() == 1:
		r.append(tr("Roldana"))
	if Missoes.tem("livro_damiao"):
		r.append(tr("Caderno de Damião"))
	return r

## Enquanto ele cuida da balsa, o que caca em terra fica longe.
func em_cena() -> bool:
	return ativo and (a_bordo or passo() >= 0 and passo() < 7)

## A corda da boia vai atras da balsa.
func _esticar() -> void:
	var tem: bool = passo() in [4, 5, 6] or Missoes.balsa == "amarrou"
	_corda.visible = tem
	if not tem:
		return
	var a := _boia.position + Vector3(0, 1.2, 0)
	var b := casco.to_global(Vector3(0, ALTO + 0.05, 1.6))
	var c := CylinderMesh.new()
	c.top_radius = 0.012
	c.bottom_radius = 0.012
	c.height = a.distance_to(b)
	c.radial_segments = 5
	c.material = l._cor(Color(0.42, 0.36, 0.24), 0, 0.95)
	_corda.mesh = c
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP).normalized()
	_corda.global_transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2)

## A parede invisivel do lago some enquanto ele esta na balsa.
func _grade(fechada: bool) -> void:
	campo.cerca_lago.collision_layer = 8 if fechada else 0

func _mover(dt: float) -> void:
	var antes := casco.position
	casco.position = _tona(onde(), 0.0)
	if dt <= 0:
		casco.reset_physics_interpolation()
	elif a_bordo:
		campo.davi.global_position += casco.position - antes
	_fim[0].disabled = andou <= 0.05
	_fim[1].disabled = andou >= 22.0

# ---------- a tarefa ----------

func _ler_placa() -> void:
	Missoes.achar(MISSAO)
	campo.davi._tocar(Kit.som("pagina"), -10, 0.9)
	if not campo.ler("Tábua do barqueiro", ["“De graça. Puxe devagar. Se a vela virar para você, pare.”"]):
		campo.legenda.emit("“De graça. Puxe devagar. Se a vela virar para você, pare.”", 5.5)
	campo.abrigar(SEGURO, true)
	acertar()

func _pegou_roldana() -> void:
	Missoes.avancar(MISSAO, 0)
	acertar()

func _pos_roldana() -> void:
	if not Missoes.avancar(MISSAO, 1):
		return
	Missoes.itens.erase("roldana")
	campo.davi._tocar(Kit.som("corrente"), -8, 1.2)
	campo._dizer("balsa", "Puxar mexe a água. Solte o cabo para ele se acalmar,\nou jogue uma pedra longe.")
	acertar()
	campo.abrigar(SEGURO, true)
	campo.guardar()

func _pegou_caixa() -> void:
	if not Missoes.avancar(MISSAO, 3):
		return
	Missoes.itens["livro_damiao"] = true
	campo.davi._tocar(Kit.som("item"), -6, 0.8)
	acertar()
	campo.guardar()
	_cena += 1
	var esta := _cena
	campo.legenda.emit("Um caderno seco. Davi amarra a corda do sino na balsa.", 5.0)
	await campo._esperar(5.3)
	if campo.ler("Livro de bordo", LIVRO):
		return
	for f: Array in LIVRO:
		if esta != _cena or not is_inside_tree():
			return
		campo.davi._tocar(Kit.som("pagina"), -14, 1.0)
		campo.legenda.emit(f[0], f[1])
		await campo._esperar(f[1] + 0.4)

func _ler_nomes() -> void:
	if not Missoes.avancar(MISSAO, 5):
		return
	campo.davi._tocar(Kit.som("pagina"), -12, 0.8)
	campo.legenda.emit("Vinte e três estacas, uma por pessoa. A tábua diz: “Ele tocou até o fim.”", 6.0)
	acertar()
	campo.guardar()

func _decidir(o_que: String) -> void:
	if passo() != 6:
		return
	Missoes.balsa = o_que
	Missoes.avancar(MISSAO, 6)
	Caderno.observar("spinosaurus", 1.0)
	campo.davi._tocar(Kit.som("corda"), -8, 0.8)
	acertar()
	if o_que == "soltou":
		_acompanhar()
	campo.legenda.emit("O sino toca com a água. A vela dá voltas na boia, longe da trilha." if o_que == "amarrou" else "O sino para. A vela vem até perto da balsa e espera.", 6.0)
	campo.guardar()

func _tocar_sino(db := 6.0) -> void:
	_sino.volume_db = db
	_sino.pitch_scale = randf_range(0.97, 1.03)
	_sino.play()

func _rangeu() -> void:
	_range.stream = Kit.som("balsa_range")
	_range.pitch_scale = randf_range(0.9, 1.1)
	_range.play()

# ---------- quadro a quadro ----------

func vigiar(dt: float, p: Vector3) -> void:
	var d := onde().distance_to(Vector2(p.x, p.z))
	ativo = d < LONGE
	if not ativo:
		return
	_t += dt
	_boia.position.y = campo.agua + 0.05 * sin(_t * 1.1)
	_boia.rotation = Vector3(0.05 * sin(_t * 0.9), 0, 0.06 * sin(_t * 1.3))
	casco.rotation.z = 0.008 * sin(_t * 1.2)
	var dentro := casco.to_local(p)
	var sobe := absf(dentro.x) < 1.4 and absf(dentro.z) < 1.8 and dentro.y > 0.0 and dentro.y < 2.0
	if sobe != a_bordo:
		a_bordo = sobe
		_grade(not sobe)
	var e: Espino = campo._espino
	_puxar(dt, e)
	_chamar(dt, e)

func _puxar(dt: float, e: Espino) -> void:
	puxando = puxar.progresso > 0.0 and a_bordo and puxar.ativo and not campo.davi.morto
	puxar.progresso = 0.0
	_t_aviso -= dt
	if not puxando:
		return
	andou = clampf(andou + (-dt if volta else dt) * RAPIDEZ, 0.0, 22.03)
	_mover(dt)
	_esticar()
	_t_anel -= dt
	if _t_anel < 0:
		_t_anel = 0.9
		campo.onda(_tona(onde()), 0.5)
	if passo() == 2:
		_mexer(e, 0.29, dt)
		if andou >= MEIO:
			andou = MEIO
			Missoes.avancar(MISSAO, 2)
			acertar()
			campo._dizer("boia", "A boia do sino. Há uma caixa presa nela.")
	elif passo() == 4 and not _show and andou > MEIO + 6.5:
		_mostrar(e)
	elif Missoes.balsa == "soltou":
		_acompanhar()                          # sem o sino, ele nada ao lado, como quem espera
	if andou >= 22.0 or andou <= 0.0:
		volta = andou > 1.0
		campo.davi._tocar(Kit.som("batida"), -12, 0.7)
		if passo() == 4:
			_chegou()

func _chegou() -> void:
	_show = false
	Missoes.avancar(MISSAO, 4)
	acertar()
	campo.abrigar(NOMES + Vector2(1.6, 1.4), true)
	campo.guardar()

func _acompanhar() -> void:
	var e: Espino = campo._espino
	if e.ativo and e.distraido < 2.0 and campo.licoes.em == "" and e.estado in [Predador.ROTINA, Predador.CURIOSO]:
		e._distrair(_tona(onde()), 60, "agua")

## O quanto puxar o cabo chama por ele.
func _mexer(e: Espino, k: float, dt: float) -> void:
	if not e.ativo or e.estado in [Predador.ALERTA, Predador.ATAQUE, Predador.DESISTE] or campo.davi.morto:
		return
	var aqui := _tona(onde())
	var d := e.distancia(aqui)
	if e.distraido > 0 and d > 7:
		return
	e.atencao = minf(0.8 if Nivel.paz() else 1.1, e.atencao + k * lerpf(1.25, 0.85, clampf(d / Espino.SENTE, 0, 1)) * Nivel.sente() * dt)
	if k > 0:
		e.ultimo = aqui
	if e.atencao > 0.55 and _t_aviso <= 0:
		_t_aviso = 12.0
		campo.legenda.emit("A vela virou para a balsa. Pare de puxar.", 3.5)

## O sino leva o Espinossauro para longe da balsa, ou da trilha.
func _chamar(dt: float, e: Espino) -> void:
	if passo() == 3 and caixa.progresso > 0 and Input.is_action_pressed("pegar"):
		_mexer(e, 0.16, dt)
	var toca: bool = passo() == 4 and puxando or Missoes.balsa == "amarrou"
	_t_sino -= dt
	if not toca or _t_sino > 0:
		return
	_t_sino = 2.6 if passo() == 4 else randf_range(7.0, 11.0)
	_tocar_sino(6.0 if passo() == 4 else 0.0)
	if e.ativo and not _show and campo.licoes.em == "" and e.estado in [Predador.ROTINA, Predador.CURIOSO]:
		e._distrair(_tona(boia()), 60, "agua")

## Ja longe da boia, ele se ergue em volta do sino, como fazia com Damiao.
func _mostrar(e: Espino) -> void:
	_show = true
	if not e.ativo:
		return
	e.parar()
	e.atencao = 0.0
	e.mudar(Predador.DESISTE)
	e._erguer(true)
	e.agir("Rugir", "bramido", 8)
	campo.legenda.emit("Ele vai para o sino. A balsa passa.", 4.0)
	_tocar_sino(8.0)
