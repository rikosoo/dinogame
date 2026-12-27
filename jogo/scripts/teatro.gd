class_name Teatro
extends Node3D
## Secundaria Teatro de Sombras: um lencol na mata, uma maquina de manivela e quatro figuras de papel.
## Cecilia contava uma historia para oito criancas, e a sombra maior espantava os bichos enquanto elas saiam.
## Quem segura a manivela vira a luz com o olhar. O Dilofossauro daqui perdeu o medo de lanterna, mas nao daquela sombra.

const MISSAO := "teatro"
const CENTRO := Vector2(-62, 20)
const MAQUINA := CENTRO + Vector2(0, 3.4)
const ATRAS := CENTRO + Vector2(0.9, -7.6)
const SEGURO := CENTRO + Vector2(1.6, 5.4)
const LONGE := 58.0
const FIGURAS := ["casa", "dilo", "menino", "trex"]          # na ordem do cartaz
const ONDE := {"casa": Vector2(-10.6, -2.4), "dilo": Vector2(8.8, -8.6), "menino": Vector2(-7.4, 10.2), "trex": Vector2(11.4, 5.6)}
const PEGA := {"casa": "Pegar a casa de papel", "dilo": "Pegar o bicho de papel", "menino": "Pegar o menino de papel", "trex": "Pegar a figura grande"}
const POE := {"casa": "Segure para pôr a casa", "dilo": "Segure para pôr o bicho de crista", "menino": "Segure para pôr o menino com a luz", "trex": "Segure para pôr a figura grande"}
const VERSO := {
	"casa": "Atrás, a lápis: “Bia, 7 anos. Fiz as oito cabeças na janela.”",
	"dilo": "Atrás, a lápis: “Téo, 9 anos. Eu fazia o chiado.”",
	"menino": "Atrás, a lápis: “Nico, 6 anos. Este aqui sou eu.”",
	"trex": "Atrás, oito nomes: “Esta todo mundo segura junto.”"}
const CONTA := {
	"casa": "[fita] — A casa dormia. Eram oito lá dentro, e ninguém fazia barulho.",
	"dilo": "[fita] — O de crista veio cheirar a porta. Ele ouve até quem prende a respiração.",
	"menino": "[fita] — Então o menor de todos acendeu a luz.",
	"trex": "[fita] — E a maior sombra da floresta era a deles."}
const DIARIO := [["“Oito nomes na chamada. Ao lado de cada um, a mesma palavra: saiu.”", 5.6],
	["“Os bichos olham para a sombra. Enquanto olharem, ninguém vê as crianças.”", 5.8],
	["“Alguém precisa girar a manivela. O nono nome é o meu.”", 5.4]]
const VEM := [Vector2(24, 18), Vector2(-28, 6), Vector2(6, 31)]                  # de onde ele aparece, a cada vez
const VEZES := 3

var l: Lugares
var campo: Node3D
var dilo: Cacador
var ativo := false
var vez := 0                                 # quantas vezes ja o espantou
var na_maquina := ""                         # a figura que esta no vidro
var girando := false
var cartaz: Ponto
var pegar := {}
var por := {}
var girar: Ponto
var diario: Ponto
var levar: Ponto
var deixar: Ponto
var _varal := {}
var _cabeca: Node3D
var _manivela: Node3D
var _foco: SpotLight3D
var _brilho: OmniLight3D
var _pano: ShaderMaterial
var _vulto: MeshInstance3D
var _nevoa: ShaderMaterial
var _som: AudioStreamPlayer3D
var _luz := 0.0
var _gira := 0.0                             # segundos que a manivela ainda roda
var _carga := 0.0
var _t := 0.0
var _mostra := 0.0
var _posta := 0
var _saida := -1.0                           # as oito sombras atravessando o lencol
var _cena := 0

static var espera_ver := false               # enquanto as sombras passam, nenhum losango por cima delas

static func limpo(p: Vector2) -> bool:
	return p.distance_to(CENTRO) < 9.5 or p.distance_to(ATRAS) < 3.5

func _chao(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, campo.altura(q.x, q.y) + y, q.y)

func passo() -> int:
	return Missoes.passo[MISSAO]

func _tex(n: String) -> Texture2D:
	return load("res://texturas/teatro_%s.png" % n)

# ---------- montagem ----------

func montar() -> void:
	campo = l.campo
	_palco()
	_maquina()
	_escondidas()
	_varal_de_figuras()
	_atras_do_lencol()
	dilo = campo._novo("dilophosaurus", _chao(CENTRO + VEM[0]), 1.0, Cacador.new())
	dilo.desviar = campo.desviar
	dilo.afoito = true
	dilo.preparar(campo.davi)
	dilo.recolher()
	dilo.comecar([[CENTRO.x + 30, CENTRO.y + 20], [CENTRO.x - 30, CENTRO.y + 14]], 0)
	dilo.avisou.connect(campo.fauna._avisar)
	campo.predadores.append(dilo)
	dilo.atingido.connect(func(_tipo: String) -> void:           # uma pedrada tambem o manda embora
		if dilo.ativo and dilo.estado == Predador.DESISTE and dilo.t < 0.1:
			_contou())
	repor()

## O lencol entre dois postes e os oito tocos, cada um com um numero de giz.
func _palco() -> void:
	var g := l._grupo(CENTRO + Vector2(0, -5.6))
	var mad := Sala.velho("madeira")
	for x: float in [-3.1, 3.1]:
		l._roda(g, Vector3(x, 1.9, 0), 0.09, 4.4, mad)
		campo._obstaculo(CENTRO.x + x, CENTRO.y - 5.6, 0.2)
	l._roda(g, Vector3(0, 3.95, 0), 0.035, 6.4, mad).rotation.z = PI / 2
	var m := PlaneMesh.new()
	m.orientation = PlaneMesh.FACE_Z
	m.size = Vector2(5.7, 3.35)
	m.subdivide_width = 20
	m.subdivide_depth = 12
	_pano = ShaderMaterial.new()
	_pano.shader = load("res://scripts/lencol.gdshader")
	var mi := l._malha(g, m, Vector3(0, 2.22, 0), _pano)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 8:
		var q := CENTRO + Vector2((i % 4 - 1.5) * 1.35 + 0.15 * sin(i * 2.0), -1.9 + (i / 4) * 1.5)
		var t := l._grupo(q, i * 0.7)
		l._roda(t, Vector3(0, 0.15, 0), 0.20, 0.36, mad, 0.18)
		l._placa(t, str(i + 1), Vector3(0, 0.335, 0), 0.002, Color(0.80, 0.78, 0.70), Vector3(-PI / 2, 0, 0))
	l._modelo(self, "Lanterna", _chao(CENTRO + Vector2(-3.6, -3.2)), Vector3(0, 0.6, 0))
	l._luz(self, _chao(CENTRO + Vector2(-3.4, -2.8), 1.5), Color(1.0, 0.74, 0.42), 1.0, 6.5)

func _maquina() -> void:
	var g := l._grupo(MAQUINA)
	var mad := Sala.velho("madeira")
	var preto := l._cor(Color(0.17, 0.19, 0.16), 0, 0.5)
	var latao := l._cor(Color(0.42, 0.30, 0.12), 0, 0.35)
	l._modelo(g, "Caixote", Vector3(0, 0, 0), Vector3(0, 0.08, 0), 1.0)
	campo._obstaculo(MAQUINA.x, MAQUINA.y, 0.5)
	_cabeca = Node3D.new()
	_cabeca.position = Vector3(0, 1.28, 0)
	g.add_child(_cabeca)
	l._roda(g, Vector3(0, 1.06, 0), 0.05, 0.30, latao)
	l._bloco(_cabeca, Vector3(0, 0.05, 0.05), Vector3(0.34, 0.36, 0.52), preto, false)
	l._roda(_cabeca, Vector3(0, 0.05, -0.32), 0.085, 0.26, latao, 0.10).rotation.x = PI / 2
	l._roda(_cabeca, Vector3(0, 0.31, 0.12), 0.06, 0.20, preto, 0.09)
	for z: float in [-0.12, 0.26]:                             # os dois rolos de fita
		l._roda(_cabeca, Vector3(-0.21, 0.24, z), 0.15, 0.03, latao).rotation.z = PI / 2
	_manivela = Node3D.new()
	_manivela.position = Vector3(0.19, 0.05, 0.12)
	_cabeca.add_child(_manivela)
	l._bloco(_manivela, Vector3(0.04, 0.08, 0), Vector3(0.025, 0.20, 0.03), latao, false)
	l._roda(_manivela, Vector3(0.10, 0.17, 0), 0.022, 0.12, mad).rotation.z = PI / 2
	_brilho = l._luz(_cabeca, Vector3(0, 0.12, -0.55), Color(1.0, 0.72, 0.40), 0.0, 5.0)
	_foco = SpotLight3D.new()
	_foco.position = Vector3(0, 0.05, -0.5)
	_foco.light_color = Color(1.0, 0.74, 0.44)
	_foco.spot_range = 34
	_foco.spot_angle = 27
	_foco.spot_attenuation = 0.7
	_foco.light_energy = 0
	_foco.light_volumetric_fog_energy = 2.2
	_foco.shadow_enabled = true
	_foco.visible = false
	_cabeca.add_child(_foco)
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = Vector2(21, 14)
	_nevoa = ShaderMaterial.new()
	_nevoa.shader = load("res://scripts/sombra_nevoa.gdshader")
	_nevoa.set_shader_parameter("figura", _tex("trex"))
	_vulto = l._malha(_cabeca, q, Vector3(0, 4.9, -17), _nevoa)
	_vulto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vulto.visible = false
	_som = Kit.fonte3d(_cabeca, 40, -2)
	_som.stream = Kit.som("projetor_loop")
	cartaz = l._ponto(g, Vector3(-1.25, 1.35, 0.1), "Ler o cartaz", 0.0, 2.6)
	l._roda(g, Vector3(-1.25, 0.75, 0), 0.045, 1.6, mad)
	l._bloco(g, Vector3(-1.25, 1.45, 0.05), Vector3(0.80, 0.92, 0.03), l._cor(Color(0.55, 0.49, 0.37), 0, 0.95), false, Vector3(0, 0, 0.03))
	l._placa(g, "TEATRO DE SOMBRAS", Vector3(-1.25, 1.80, 0.07), 0.00075, Color(0.40, 0.08, 0.05), Vector3(0, 0, 0.03))
	for i in 4:
		l._placa(g, ["1. A CASA", "2. O BICHO", "3. A LUZ", "4. A SOMBRA"][i], Vector3(-1.25, 1.64 - i * 0.14, 0.07), 0.0009, Color(0.10, 0.07, 0.05), Vector3(0, 0, 0.03))
	cartaz.usado.connect(_leu)
	girar = l._ponto(g, Vector3(0, 1.3, 0.35), "Segure a manivela e mire a luz", 60.0, 2.3)
	girar.girou.connect(_girou)
	levar = l._ponto(g, Vector3(0.75, 1.35, 0.4), "Segure para levar a figura grande", 1.8, 2.4)
	levar.usado.connect(_decidir.bind("levou"))
	deixar = l._ponto(g, Vector3(-0.75, 1.35, 0.4), "Segure para deixar a sombra aqui", 1.8, 2.4)
	deixar.usado.connect(_decidir.bind("deixou"))

func _papel(pai: Node3D, n: String, larg: float, p: Vector3) -> MeshInstance3D:
	var m := PlaneMesh.new()
	m.orientation = PlaneMesh.FACE_Z
	m.size = Vector2(larg, larg * 2.0 / 3.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex(n)
	mat.albedo_color = Color(3.2, 2.7, 2.2)                    # papelao escuro, nao preto
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	return l._malha(pai, m, p, mat)

## Onde cada crianca escondeu a sua: fincada ao lado de um toco de vela.
func _escondidas() -> void:
	for n: String in FIGURAS:
		var q: Vector2 = CENTRO + ONDE[n]
		var g := l._grupo(q, atan2(-ONDE[n].x, -ONDE[n].y) + 0.25)
		var p := l._achado(g, Vector3(0, 0.55, 0.1), "fig_" + n, PEGA[n], VERSO[n], _pegou, 2.8)
		_papel(p, n, 1.7 if n == "trex" else 1.15, Vector3(0, 0.0 if n != "trex" else 0.15, -0.1))
		l._roda(g, Vector3(0.55, 0.05, 0.3), 0.05, 0.12, l._cor(Color(0.72, 0.68, 0.55), 0, 0.6))
		l._bola(g, Vector3(0.55, 0.15, 0.3), 0.022, l._cor(Color(1.0, 0.62, 0.22), 5.0))
		l._luz(g, Vector3(0.45, 0.75, 0.9), Color(1.0, 0.68, 0.34), 1.0, 4.2)
		pegar[n] = p

## Um barbante ao lado da maquina, com as figuras penduradas fora de ordem.
func _varal_de_figuras() -> void:
	var g := l._grupo(MAQUINA + Vector2(2.9, 0.2), -0.35)
	var mad := Sala.velho("madeira")
	for x: float in [-1.75, 1.75]:
		l._roda(g, Vector3(x, 0.8, 0), 0.04, 1.8, mad)
	l._roda(g, Vector3(0, 1.62, 0), 0.007, 3.5, l._cor(Color(0.30, 0.26, 0.2))).rotation.z = PI / 2
	l._modelo(g, "Lanterna", Vector3(-1.45, 0, 0.35), Vector3(0, 0.5, 0))
	l._luz(g, Vector3(0.0, 1.7, 1.3), Color(1.0, 0.76, 0.46), 0.9, 4.0)
	var ordem := ["menino", "trex", "casa", "dilo"]
	for i in 4:
		var n: String = ordem[i]
		var x := -1.26 + i * 0.84
		_varal[n] = _papel(g, n, 0.80, Vector3(x, 1.33, 0.02))
		var p := l._ponto(g, Vector3(x, 1.25, 0.15), POE[n], 0.9, 2.7)
		p.usado.connect(_pos.bind(n))
		por[n] = p

func _atras_do_lencol() -> void:
	var g := l._grupo(ATRAS, PI)
	Restos.corpo(g, Vector3.ZERO, 0.0, "Nilda", false, true)
	l._modelo(g, "Lanterna", Vector3(0.75, 0, 0.35), Vector3(0, 1.0, 0))
	l._luz(g, Vector3(0.4, 1.5, 1.2), Color(1.0, 0.72, 0.40), 0.9, 4.5)
	l._bloco(g, Vector3(-0.55, 0.04, 0.45), Vector3(0.26, 0.04, 0.36), l._cor(Color(0.28, 0.08, 0.06), 0, 0.8), false, Vector3(0, 0.4, 0))
	diario = l._ponto(g, Vector3(-0.5, 0.5, 0.5), "Ler o diário de classe", 0.0, 2.8)
	diario.usado.connect(_ler_diario)
	var pes: Array = []                                         # os pes pequenos que sairam por ali
	for i in 8:
		pes.append(_chao(ATRAS + Vector2(-1.6 - i * 0.25, -1.2 - i * 1.5)))
	for i in pes.size():
		l._bola(self, pes[i] + Vector3(0.12 * (1 if i % 2 else -1), 0.01, 0), 0.07, l._cor(Color(0.60, 0.58, 0.52), 0, 1.0), 0.16)

# ---------- estado ----------

func repor() -> void:
	_cena += 1
	vez = 0
	_t = 5.0
	_parar()
	_saida = -1.0
	espera_ver = false
	_posta = 0
	na_maquina = "trex" if passo() == 2 or passo() == 4 or Missoes.teatro == "deixou" else ""
	dilo.recolher()
	acertar()

func acertar() -> void:
	var p := passo()
	cartaz.ativo = p < 0 or p == 1
	for i in 4:
		var n: String = FIGURAS[i]
		pegar[n].ativo = p == 0 and not Missoes.tem("fig_" + n)
		pegar[n].visible = p <= 0 and not Missoes.tem("fig_" + n)
		_varal[n].visible = p == 1 and _posta <= i
		por[n].ativo = p == 1 and _posta <= i and _mostra <= 0
		por[n].progresso = 0.0
	girar.ativo = p == 2 or Missoes.teatro == "deixou"
	diario.ativo = p == 3
	levar.ativo = p == 4
	deixar.ativo = p == 4
	levar.progresso = 0.0
	deixar.progresso = 0.0
	campo.davi.vidro()

func atacando() -> bool:
	return dilo.cacando()

func em_cena() -> bool:
	return ativo and passo() >= 0 and passo() < 5

func levando() -> Array:
	if passo() == 0:
		return [tr("Figuras: %d de 4") % _quantas()]
	return [tr("Figuras de papel")] if passo() == 1 else []

func _quantas() -> int:
	return FIGURAS.filter(func(n: String) -> bool: return Missoes.tem("fig_" + n)).size()

func _parar() -> void:
	_gira = 0.0
	girando = false
	_mostra = 0.0
	_carga = 0.0

# ---------- a tarefa ----------

func _leu() -> void:
	campo.davi._tocar(Kit.som("pagina"), -10, 0.9)
	if not campo.ler("Cartaz", ["“A casa. O bicho. A luz. A sombra. Hoje, às oito. Tragam os pequenos.”"]):
		campo.legenda.emit("“A casa. O bicho. A luz. A sombra. Hoje, às oito. Tragam os pequenos.”", 5.5)
	if passo() < 0:
		Missoes.achar(MISSAO)
		campo.abrigar(SEGURO, true)
	acertar()

func _pegou() -> void:
	if _quantas() == 4 and Missoes.avancar(MISSAO, 0):
		campo.guardar()
	acertar()

## A ordem e a do cartaz. A figura errada tambem aparece no lencol, mas a historia espera.
func _pos(n: String) -> void:
	if passo() != 1 or _mostra > 0:
		return
	na_maquina = n
	_mostra = 6.0
	campo.davi._tocar(Kit.som("manivela"), -8, 1.1)
	if FIGURAS[_posta] != n:
		_mostra = 2.4
		campo.legenda.emit("Esta ainda não. O cartaz diz a ordem.", 3.0)
		acertar()
		return
	campo.legenda.emit(CONTA[n], 5.6)
	_fala("cecilia_%d" % (_posta + 1))
	_posta += 1
	acertar()
	if _posta < 4:
		return
	var esta := _cena
	await campo._esperar(6.2)
	if esta != _cena or not is_inside_tree() or not Missoes.avancar(MISSAO, 1):
		return
	for f: String in FIGURAS:
		Missoes.itens.erase("fig_" + f)
	na_maquina = "trex"
	_t = 3.0
	acertar()
	campo.abrigar(SEGURO, true)
	campo.guardar()
	campo.legenda.emit("Um chiado na mata. A luz chamou alguém. Gire a manivela.", 4.5)

func _fala(n: String) -> void:
	var v := Kit.fonte3d(_cabeca, 30, 5)
	v.stream = Kit.som(n)
	v.finished.connect(v.queue_free)
	v.play()

func _girou() -> void:
	_gira = 0.65
	campo.davi._tocar(Kit.som("manivela"), -14, randf_range(0.95, 1.1))

func _ler_diario() -> void:
	if not Missoes.avancar(MISSAO, 3):
		return
	na_maquina = "trex"
	_saida = -1.0
	acertar()
	campo.guardar()
	_cena += 1
	var esta := _cena
	if campo.ler("Diário de classe", DIARIO):
		return
	for f: Array in DIARIO:
		campo.davi._tocar(Kit.som("pagina"), -14, 1.0)
		campo.legenda.emit(f[0], f[1])
		await campo._esperar(f[1] + 0.3)
		if esta != _cena or not is_inside_tree():
			return

func _decidir(o_que: String) -> void:
	if passo() != 4:
		return
	Missoes.teatro = o_que
	Missoes.avancar(MISSAO, 4)
	Caderno.observar("dilophosaurus", 0.4)
	_cena += 1
	na_maquina = "trex" if o_que == "deixou" else ""
	campo.davi._tocar(Kit.som("pagina" if o_que == "levou" else "manivela"), -8, 0.9)
	acertar()
	campo.legenda.emit("A figura cabe no vidro da lanterna. Agora a sombra anda com você." if o_que == "levou" else "A máquina fica. Quem passar por aqui com medo tem uma sombra maior.", 5.5)
	campo.guardar()

# ---------- a sombra ----------

## Para onde a luz aponta, no chao.
func rumo() -> Vector2:
	var f := -_cabeca.global_basis.z
	return Vector2(f.x, f.z).normalized()

## O bicho esta dentro da sombra?
func na_sombra(q: Vector2) -> bool:
	var v := q - MAQUINA
	return v.length() < 34.0 and (v.length() < 2.0 or absf(rumo().angle_to(v)) < 0.42)

## No varal vale a figura para onde ele olha, e nao a mais perto.
func _escolher() -> void:
	var cam: Camera3D = campo.davi.cam
	var melhor := ""
	var maior := -INF
	for i in range(_posta, 4):
		var v: Vector3 = (por[FIGURAS[i]].global_position - cam.global_position) * Vector3(1, 0, 1)
		var k := v.normalized().dot((-cam.global_basis.z * Vector3(1, 0, 1)).normalized())
		if k > maior:
			maior = k
			melhor = FIGURAS[i]
	for n: String in FIGURAS:
		por[n].ativo = n == melhor
		if n != melhor:
			por[n].progresso = 0.0

func _espanta(dt: float) -> void:
	if na_maquina != "trex" or not girando or passo() == 1:
		_carga = 0.0
		return
	var alguem := false
	for c: Cacador in [dilo] + (campo.fauna.cacadores as Array):
		if not c.ativo or c.estado == Predador.DESISTE or c._golpe >= 0 or not na_sombra(Vector2(c.global_position.x, c.global_position.z)):
			continue
		alguem = true
		if _carga > 0.9:
			c.falar(Cacador.VOZ[c.especie], 6)
			c._largar(_chao(MAQUINA))
			_foge(c)
	_carga = minf(_carga + dt, 1.0) if alguem else 0.0

func _foge(c: Cacador) -> void:
	_carga = 0.0
	campo.davi._tocar(Kit.som("rugido"), -20, 0.6)
	if c == dilo:
		_contou()

func _contou() -> void:
	if passo() != 2:
		return
	vez += 1
	_t = 5.5
	if vez < VEZES:
		campo.legenda.emit(["", "Ele recuou. Vai tentar por outro lado.", "Mais uma vez. Escute de onde vem."][vez], 3.6)
		return
	Missoes.avancar(MISSAO, 2)
	_saida = 0.0
	espera_ver = true
	na_maquina = "saida"
	acertar()
	campo.abrigar(SEGURO, true)
	campo.guardar()
	campo.legenda.emit("Ele não volta. A máquina gira sozinha, sem nenhuma figura.", 5.0)

# ---------- quadro a quadro ----------

func vigiar(dt: float, p: Vector3) -> void:
	var q := Vector2(p.x, p.z)
	var perto := q.distance_to(CENTRO) < LONGE
	if perto != ativo:
		ativo = perto
		if not ativo:
			dilo.recolher()
			_parar()
			_mostrar_luz(1.0)
			_som.stop()
	if not ativo:
		return
	if passo() < 0 and q.distance_to(CENTRO) < 15:
		campo._dizer("teatro", "Um lençol estendido entre dois postes, no meio da mata.")
	_gira = maxf(0.0, _gira - dt)
	girando = _gira > 0 and not campo.davi.morto
	if _mostra > 0:
		_mostra -= dt
		if _mostra <= 0:
			acertar()
	elif passo() == 1:
		_escolher()
	var alvo := 0.0                                              # sem ninguem na manivela, olha para o lencol
	if girando:
		alvo = campo.davi.cam.yaw
	_cabeca.rotation.y = rotate_toward(_cabeca.rotation.y, wrapf(alvo, -PI, PI), dt * (3.4 if girando else 1.6))
	if girar.ativo:
		girar.progresso = _carga * 0.9 if girando else 0.0
	_espanta(dt)
	_mostrar_luz(dt)
	if passo() == 2 and not campo.davi.morto:
		_ataque(dt, p)
	elif dilo.ativo and dilo.distancia(p) > 45:
		dilo.recolher()

func _ataque(dt: float, p: Vector3) -> void:
	if dilo.ativo and dilo.estado == Predador.DESISTE:
		_t -= dt
		if _t < 0 or dilo.distancia(p) > 34:
			dilo.recolher()
			_t = 2.0
		return
	if dilo.ativo:
		if not dilo.cacando() and dilo.t > 6.0:                 # perdeu o rumo: volta a procurar
			dilo.ultimo = p
			dilo.atencao = 0.8 if Nivel.paz() else 1.0
		return
	_t -= dt
	if _t > 0 or Vector2(p.x, p.z).distance_to(CENTRO) > 26 or campo._tregua > 0:
		return
	var de: Vector2 = CENTRO + VEM[vez]
	dilo.parar()
	dilo.ativar(campo.desviar(_chao(de), 0.8), p)
	dilo.ultimo = p
	dilo.atencao = 0.8 if Nivel.paz() else 1.0
	dilo.falar("chiado", 8)

func _mostrar_luz(dt: float) -> void:
	var sozinha := _saida >= 0
	var acesa := girando or _mostra > 0 or sozinha
	_luz = move_toward(_luz, 1.0 if acesa else 0.0, dt * 2.5)
	if acesa:
		_manivela.rotation.x += dt * 5.0
	if acesa != _som.playing:
		_som.playing = acesa
	_foco.visible = _luz > 0.01
	_foco.light_energy = 18.0 * _luz
	_brilho.light_energy = 1.4 * _luz
	var torto := absf(wrapf(_cabeca.rotation.y, -PI, PI))
	var no_pano := _luz * (1.0 - smoothstep(0.25, 0.45, torto))
	_pano.set_shader_parameter("luz", no_pano)
	var fora := _luz * smoothstep(0.25, 0.45, torto) if na_maquina == "trex" else 0.0
	_vulto.visible = fora > 0.01
	_nevoa.set_shader_parameter("forca", fora)
	if sozinha:
		_saida += dt
		espera_ver = _saida < 13.0
		_pano.set_shader_parameter("figura", _tex("saida"))
		_pano.set_shader_parameter("tem_figura", 1.0)
		_pano.set_shader_parameter("desliza", -0.95 + minf(_saida / 13.0, 1.0) * 2.0)      # elas passam e saem
		_pano.set_shader_parameter("outra", _tex("mulher"))
		_pano.set_shader_parameter("tem_outra", smoothstep(6.0, 9.0, _saida))                 # e uma fica
		return
	_pano.set_shader_parameter("tem_outra", 0.0)
	_pano.set_shader_parameter("desliza", 0.0)
	_pano.set_shader_parameter("tem_figura", 1.0 if na_maquina != "" else 0.0)
	if na_maquina != "":
		_pano.set_shader_parameter("figura", _tex(na_maquina))
