class_name Promessa
extends Node3D
## Secundaria A Promessa, a parte da mata: uma lamparina que nunca foi acesa, um rastro, o corpo de Anselmo,
## e um Compsognathus que levou o relogio dele. O resto acontece na aldeia (Vigilia).

const MISSAO := "promessa"
const LAMPARINA := Vector2(-20, -52)
const CORPO := Vector2(-32, -48)
const RODA := [Vector2(-39, -44.5), Vector2(-34, -41), Vector2(-26.5, -43.5), Vector2(-29, -54.5), Vector2(-37.5, -53)]      # por onde o pequeno foge
const VE := 6.5                              # em pe, ele foge antes disto

var l: Lugares
var campo: Node3D
var lampada: Ponto
var bolsa: Ponto
var carta: Ponto
var relogio: Ponto
var ladrao: Vulto
var largou := false                          # o relogio ficou no chao
var fugas := 0
var _onde := 0
var _brilho: Node3D
var _come := 0.0
var _cena := 0

static func limpo(p: Vector2) -> bool:
	if p.distance_to(LAMPARINA) < 2.2 or p.distance_to(CORPO) < 3.6 or p.distance_to(Geometry2D.get_closest_point_to_segment(p, LAMPARINA, CORPO)) < 1.5:
		return true
	return RODA.any(func(q: Vector2) -> bool: return p.distance_to(q) < 1.8 or p.distance_to(Geometry2D.get_closest_point_to_segment(p, q, CORPO)) < 0.9)

func _chao(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, campo.altura(q.x, q.y) + y, q.y)

static func relogio_de_bolso(m: Lugares, pai: Node3D) -> void:
	m._roda(pai, Vector3.ZERO, 0.055, 0.022, m._cor(Color(0.80, 0.62, 0.25), 0.03, 0.25)).rotation = Vector3(0.5, 0, 0)
	m._roda(pai, Vector3(0, 0.012, 0.006), 0.045, 0.012, m._cor(Color(0.88, 0.86, 0.78), 0.03)).rotation = Vector3(0.5, 0, 0)
	for k in 4:
		m._bola(pai, Vector3(0.03 * k, -0.01, 0.07 + 0.025 * k), 0.012, m._cor(Color(0.80, 0.62, 0.25), 0.02, 0.3))

## De querosene: base, vidro, tampa e alca. O pavio branco diz se ja foi usada.
static func lamparina(m: Lugares, pai: Node3D, acesa: bool) -> void:
	var lata := Sala.velho("metal")
	m._roda(pai, Vector3(0, 0.045, 0), 0.095, 0.09, lata, 0.075)
	m._roda(pai, Vector3(0, 0.10, 0), 0.05, 0.03, lata)
	var vidro := StandardMaterial3D.new()
	vidro.albedo_color = Color(0.80, 0.90, 0.88, 0.22)
	vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidro.roughness = 0.08
	m._bola(pai, Vector3(0, 0.195, 0), 0.075, vidro, 1.15)
	m._roda(pai, Vector3(0, 0.135, 0), 0.012, 0.05, m._cor(Color(0.90, 0.87, 0.78), 0.15))
	if acesa:
		m._bola(pai, Vector3(0, 0.185, 0), 0.024, m._cor(Color(1, 0.66, 0.25), 5.0), 1.8)
	m._roda(pai, Vector3(0, 0.30, 0), 0.065, 0.05, lata, 0.03)
	for x: float in [-0.085, 0.085]:
		m._bloco(pai, Vector3(x, 0.20, 0), Vector3(0.010, 0.22, 0.016), lata, false)
	var alca := TorusMesh.new()
	alca.inner_radius = 0.075
	alca.outer_radius = 0.085
	m._malha(pai, alca, Vector3(0, 0.33, 0), lata, Vector3(PI / 2, 0, 0))

func montar() -> void:
	campo = l.campo
	var g := l._grupo(LAMPARINA)
	lampada = l._ponto(g, Vector3(0, 0.3, 0), "Pegar a lamparina", 0.0, 2.0)
	var deitada := Node3D.new()
	deitada.position = Vector3(-0.12, -0.17, 0)
	deitada.rotation = Vector3(0, 0.6, 1.45)
	lampada.add_child(deitada)
	lamparina(l, deitada, false)
	l._luz(lampada, Vector3(0, 0.5, 0), Color(0.75, 0.85, 1.0), 0.5, 2.6)
	lampada.usado.connect(_achou_lamparina)
	Restos.rastro(self, [LAMPARINA + Vector2(-1, 0.3), Vector2(-26, -51.2), CORPO + Vector2(0.8, -0.3)], campo.altura, 0.8, 1.0)
	Restos.corpo(self, _chao(CORPO), 1.9, "Tome", false, false)
	var t := l._grupo(CORPO + Vector2(-1.7, 0.4), 1.75)              # caiu junto de um tronco
	l._modelo(t, "tronco", Vector3.ZERO)
	var barra := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(6.6, 0.62, 0.62)
	f.shape = s
	f.position.y = 0.32
	barra.add_child(f)
	t.add_child(barra)
	bolsa = l._ponto(l._grupo(CORPO + Vector2(1.3, 0.9)), Vector3(0, 0.3, 0), "Segure para pegar a bolsa", 1.2, 2.0)
	l._bola(bolsa, Vector3(0, -0.14, 0), 0.24, l._cor(Color(0.27, 0.19, 0.11), 0, 0.9), 0.75)
	l._bloco(bolsa, Vector3(0.05, 0.04, 0.05), Vector3(0.20, 0.01, 0.13), l._cor(Color(0.72, 0.68, 0.55)), false, Vector3(0.1, 0.4, 0))
	bolsa.usado.connect(_pegou_bolsa)
	carta = l._ponto(l._grupo(CORPO + Vector2(1.3, 0.9)), Vector3(0, 0.3, 0), "Segure para abrir a carta", 2.0, 2.0)
	l._bloco(carta, Vector3(0, -0.25, 0), Vector3(0.24, 0.01, 0.16), l._cor(Color(0.78, 0.74, 0.60), 0.08), false, Vector3(0, 0.4, 0))
	carta.usado.connect(_abriu)
	ladrao = campo._novo("compsognathus", _chao(RODA[0]), 1.15)
	ladrao.corpo = 0.25
	ladrao.remove_from_group("animais")
	_brilho = Node3D.new()
	add_child(_brilho)
	relogio_de_bolso(l, _brilho)
	l._luz(_brilho, Vector3(0, 0.25, 0), Color(1, 0.82, 0.45), 0.45, 2.4)
	relogio = l._ponto(_brilho, Vector3(0, 0.1, 0), "Pegar o relógio", 0.0, 2.1)
	relogio.usado.connect(_pegou_relogio)
	Ruido.distracao.connect(func(p: Vector3, _a: float, _s: String) -> void:
		if Missoes.passo[MISSAO] == 1 and not largou and ladrao.visible and ladrao.distancia(p) < 6.0:
			_largar())
	repor()

func repor() -> void:
	_cena += 1
	largou = false
	fugas = 0
	_onde = 0
	_come = 0.0
	ladrao.colocar(_chao(RODA[0]), _chao(CORPO))
	acertar()

func acertar() -> void:
	var p: int = Missoes.passo[MISSAO]
	lampada.ativo = p < 0
	lampada.visible = p < 0
	bolsa.ativo = p == 0
	bolsa.visible = p <= 0
	carta.ativo = p in [1, 2] and Missoes.carta == ""
	carta.visible = p in [1, 2]
	ladrao.visible = p == 1
	ladrao.set_physics_process(p == 1)
	_brilho.visible = p == 1
	relogio.ativo = p == 1

func vigiar(dt: float, p: Vector3) -> void:
	if Missoes.passo[MISSAO] != 1:
		return
	if largou:
		return
	var d := ladrao.distancia(p)
	var davi: Davi = campo.davi
	_brilho.global_position = ladrao.global_position + ladrao.frente() * 0.42 + Vector3.UP * 0.36
	relogio.ativo = ladrao.destino == Vector3.INF
	if ladrao.destino != Vector3.INF:
		return
	_come -= dt
	if _come < 0 and not ladrao.ocupado:
		_come = randf_range(4.0, 8.0)
		ladrao.falar("pio_grito", -14)
	if not davi.mov.agachado and davi.mov.velocidade() > 0.3 and d < VE or davi.mov.correndo_de_fato() and d < VE * 1.8:
		_fugir(p)

func _fugir(p: Vector3) -> void:
	fugas += 1
	var melhor := _onde
	for i in RODA.size():
		if i != _onde and RODA[i].distance_to(Vector2(p.x, p.z)) > (RODA[melhor].distance_to(Vector2(p.x, p.z)) if melhor != _onde else 0.0):
			melhor = i
	_onde = melhor
	ladrao.falar("pio_grito", -5)
	ladrao.ir(_chao(RODA[melhor]), 4.6)
	if fugas in [1, 4]:
		campo.legenda.emit("Ele foge de quem chega em pé. Vá agachado, ou jogue uma pedra perto dele.", 5.0)

## Com o susto da pedra ele larga o que tem na boca.
func _largar() -> void:
	largou = true
	_brilho.global_position = _chao(Vector2(ladrao.global_position.x, ladrao.global_position.z), 0.12)
	relogio.ativo = true
	ladrao.falar("pio_grito", 0)
	var longe := Vector2(ladrao.global_position.x, ladrao.global_position.z) + Vector2(-9, 6)
	ladrao.ir(_chao(longe), 5.0)

func _achou_lamparina() -> void:
	Missoes.achar(MISSAO)
	campo.davi._tocar(Kit.som("item"), -8, 0.9)
	campo.legenda.emit("O vidro está inteiro e o pavio é novo. Há sangue no chão, indo para oeste.", 6.0)
	acertar()
	campo.guardar()

func _pegou_bolsa() -> void:
	bolsa.progresso = 0.0
	if not Missoes.avancar(MISSAO, 0):
		return
	_cena += 1
	var esta := _cena
	campo.davi._tocar(Kit.som("item"), -6, 0.8)
	acertar()
	campo.guardar()
	campo.legenda.emit("Uma carta fechada: “Para Nilda”. A corrente do relógio foi arrancada.", 5.0)
	await campo._esperar(5.3)
	if esta == _cena and is_inside_tree() and Missoes.passo[MISSAO] == 1:
		if Missoes.feita("ficaram"):
			campo.legenda.emit("DAVI — Nilda, da torre. Ela nunca falou do pai.", 4.0)
		else:
			campo.legenda.emit("DAVI — Alguém ainda espera por ele.", 3.6)

## Ninguem obriga. Ela vai notar.
func _abriu() -> void:
	carta.progresso = 0.0
	Missoes.carta = "aberta"
	campo.davi._tocar(Kit.som("item"), -12, 1.3)
	campo.legenda.emit("“Nilda: volto antes do escuro. Se eu me atrasar, não me espere no portão. Pai.”", 7.0)
	acertar()
	campo.guardar()

func _pegou_relogio() -> void:
	if not Missoes.avancar(MISSAO, 1):
		return
	campo.davi._tocar(Kit.som("item"), -6, 1.2)
	if not largou:
		ladrao.falar("pio_grito", -4)
	Caderno.observar("compsognathus", 0.15)
	acertar()
	campo.guardar()
	campo.legenda.emit("O vidro quebrou na queda. Os ponteiros pararam às quatro e dez.", 5.5)
