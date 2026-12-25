class_name Licoes
extends Node3D
## Cinco secundarias curtas no caminho do comeco. Em cada uma, um desenho de crianca numa arvore e um chocalho:
## quem toca chama um carnivoro e aprende, fazendo, como se livrar dele. Quem ja aprendeu nao ve mais aquela dica.

const LUZ := Vector2(-3.2, 71.5)
const PEDRA := Vector2(11.4, 56.5)
const PARADO := Vector2(11.4, 48.8)
const AGUA := Vector2(-9.6, -10.6)
const LADO := Vector2(20, 84.4)
const ONDE := {"l_luz": LUZ, "l_pedra": PEDRA, "l_parado": PARADO, "l_agua": AGUA, "l_lado": LADO}
const DESENHO := {"l_luz": "desenho_luz", "l_pedra": "desenho_pedra", "l_parado": "desenho_parado", "l_agua": "desenho_agua", "l_lado": "desenho_lado"}
const BICHO := {"l_luz": "dilophosaurus", "l_pedra": "quetzalcoatlus", "l_parado": "trex", "l_agua": "spinosaurus", "l_lado": "carnotaurus"}
const MANCHA := Vector2(0.5, 40.5)               # onde se agachar no capim
const POSTE := Vector2(-8.4, -20.6)              # o pano, dentro da agua
const VEM := {"l_luz": Vector2(25, 78), "l_pedra": Vector2(8.5, 36), "l_lado": Vector2(48, 77)}
const VE := {                                    # o que ele repara no desenho
	"l_luz": "Um desenho de criança: um bicho de duas cristas foge de uma luz.",
	"l_pedra": "Um desenho de criança: um pescoço comprido, e alguém pequeno, abaixado.",
	"l_parado": "Um desenho de criança: um bicho enorme passa por alguém que não se mexe.",
	"l_agua": "Um desenho de criança: uma vela na água vai atrás de uma pedra.",
	"l_lado": "Um desenho de criança: um bicho de chifres passa reto por alguém."}
const FAZ := {                                   # o que se treina, repetido enquanto for preciso
	"l_luz": ["Ele tem medo de luz. Acenda a lanterna: [F].\nPare e mire nos olhos dele até ele fugir."],
	"l_pedra": ["Ele estala o bico antes de atacar. Agache: [Ctrl].\nAbaixado, você não parece uma presa.", "Agora mande ele embora. Segure o botão esquerdo,\nmire no corpo dele e solte a pedra."],
	"l_parado": ["Vá até o pano vermelho, no capim. Apague a luz e agache: [Ctrl].", "Fique agachado e não se mexa. Ele percebe movimento, não você."],
	"l_agua": ["Ele sente a água se mexer. Jogue uma pedra longe, dentro do lago.", "Ele foi atrás da pedra. Entre na água agachado\ne vá até o pano vermelho, no poste."],
	"l_lado": ["Ele corre reto e quase não faz curva. Fique na estrada,\nespere ele chegar perto e saia de lado."]}
const BEM := {
	"l_luz": "Ele não suporta luz nos olhos. Uma pedrada também serve.",
	"l_pedra": "Uma pedra basta. Ele não volta tão cedo.",
	"l_parado": "Ele passou. Se um dia ele rugir para você, corra para as árvores.",
	"l_agua": "Uma pedra longe, e ele vai atrás. Agachado, a água quase não se mexe.",
	"l_lado": "Ele passa direto. Uma pedrada ou uma árvore no caminho deixam ele tonto."}
const VERSO := {                                 # a letra atras do papel
	"l_luz": "Atrás, letra de criança: “Ele chora quando vê a luz. Eu também chorava.”",
	"l_pedra": "Atrás, letra de criança: “Ela disse que não precisa machucar. Só avisar.”",
	"l_parado": "Atrás, letra de criança: “Contei até duzentos. Ele foi embora.”",
	"l_agua": "Atrás, letra de criança: “Ela jogou a pedra. Eu fui buscar o pano.”",
	"l_lado": "Atrás, letra de criança: “Caí. Levantei. De lado é mais fácil.”"}
## As dicas do jogo que cada licao dispensa.
const DISPENSA := {"dilophosaurus": "l_luz", "rex": "l_parado", "capim": "l_parado", "vau": "l_agua", "bramido": "l_agua", "carnotaurus": "l_lado", "mira": "l_pedra"}

var campo: Node3D
var em := ""                                     # a licao em curso
var etapa := 0
var t := 0.0
var sinos := {}
var folhas := {}
var visto := false                               # nesta passagem o T. rex notou
var acertou := false                             # uma pedrada tambem serve
var _papeis := {}
var _dilo: Cacador
var _carno: Cacador
var _ave: Predador
var _bicho: Predador
var _lembra := 0.0
var _abaixado := 0.0
var _perto := INF
var _dor := 0
var _estalo := 0.0
var _sem := 0.0
var _nariz: Especie                              # os sentidos do T. rex, de verdade
var _guarda_rex := {}
var _limpar_rex := false
var _pano: Node3D
var _antes := "principal"
var _cena := 0

static func sabe(chave: String) -> bool:
	return DISPENSA.has(chave) and Missoes.feita(DISPENSA[chave])

static func quantos() -> int:
	return ONDE.keys().filter(func(id: String) -> bool: return Missoes.feita(id)).size()

static func alvo(id: String, p: int) -> Vector2:
	if p == 1:
		return {"l_parado": MANCHA, "l_agua": POSTE}.get(id, Vector2.INF)
	return ONDE[id]

static func limpo(p: Vector2) -> bool:
	for id: String in ONDE:
		var q: Vector2 = ONDE[id]
		var trilha := Vector2(q.x, 80) if id == "l_lado" else Mundo.na_trilha(q.y)
		if p.distance_to(q) < 1.8 or p.distance_to(Geometry2D.get_closest_point_to_segment(p, q, trilha)) < 1.1:
			return true
	return p.distance_to(MANCHA) < 0.7

func _em(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, campo.altura(q.x, q.y) + y, q.y)

func montar(c: Node3D) -> void:
	campo = c
	for id: String in ONDE:
		_arvore(id)
	_pano = _bandeira(MANCHA, 0.0)
	_bandeira(POSTE, maxf(0.0, campo.agua - campo.altura(POSTE.x, POSTE.y)))
	_dilo = _cacador("dilophosaurus")
	_dilo.atingido.connect(func(_q: String) -> void: acertou = true)
	_carno = _cacador("carnotaurus")
	_ave = campo._novo("quetzalcoatlus", Vector3.ZERO, 1.05, Predador.new())
	_ave.desviar = campo.desviar
	_ave.preparar(campo.davi)
	_ave.recolher()
	_ave.atingido.connect(func(_q: String) -> void:
		if em == "l_pedra" and _ave.ativo:
			_passou())
	campo.predadores.append(_ave)
	campo._rex.rugiu.connect(func() -> void:
		if em == "l_parado":
			visto = true
			campo.legenda.emit("Ele viu você. Corra para as árvores!", 4.0))
	campo._rex.saiu.connect(_rex_saiu)
	campo._espino.bramiu.connect(func() -> void:
		if em == "l_agua":
			etapa = 0
			_lembra = 6.0
			campo.legenda.emit("Saia da água!", 3.5))
	Ruido.distracao.connect(func(p: Vector3, _a: float, som: String) -> void:
		if em == "l_agua" and etapa == 0 and som == "agua" and t > 0.5 and p.distance_to(campo.davi.global_position) > 8:
			_etapa(1))
	repor()

func _cacador(qual: String) -> Cacador:
	var v: Cacador = campo._novo(qual, Vector3.ZERO, 1.0, Cacador.new())
	v.desviar = campo.desviar
	v.coberto = campo.no_capim
	v.preparar(campo.davi)
	v.dados = v.dados.duplicate()                 # aqui ele machuca, mas quase nunca mata
	v.dados.dano = 1
	v.dados.folego = 11.0
	v.recolher()
	v.comecar([[VEM[BICHO.find_key(qual)].x, VEM[BICHO.find_key(qual)].y]], 0)
	campo.predadores.append(v)
	return v

## Um tronco seco com o desenho, o chocalho de ossos e um vidro que brilha.
func _arvore(id: String) -> void:
	var l: Lugares = campo.lugares
	var q: Vector2 = ONDE[id]
	var frente := (Vector2(q.x - 3, 80) if id == "l_lado" else Mundo.na_trilha(q.y + 3)) - q
	var g := l._grupo(q, atan2(frente.x, frente.y))
	var casca := Kit.material("casca")
	l._roda(g, Vector3(0, 1.5, 0), 0.25, 3.4, casca, 0.17).rotation = Vector3(0.03, 0, 0.04)
	l._roda(g, Vector3(0.34, 2.35, 0.05), 0.05, 0.9, casca, 0.03).rotation = Vector3(0, 0, -1.1)
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.26
	s.height = 3.4
	f.shape = s
	f.position.y = 1.5
	corpo.add_child(f)
	g.add_child(corpo)
	campo._obstaculo(q.x, q.y, 0.3)
	var papel := QuadMesh.new()
	papel.size = Vector2(0.52, 0.40)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://texturas/%s.png" % DESENHO[id])
	m.roughness = 1.0
	_papeis[id] = l._malha(g, papel, Vector3(0, 1.42, 0.262), m, Vector3(-0.03, 0, 0.05))
	var osso := Kit.material("osso")
	for k in 4:                                    # o chocalho, pendurado no galho
		l._bloco(g, Vector3(0.52 + 0.06 * k, 2.12, 0.06), Vector3(0.006, 0.5 - 0.05 * (k % 2), 0.006), l._cor(Color(0.3, 0.05, 0.04)), false)
		l._roda(g, Vector3(0.52 + 0.06 * k, 1.80 - 0.04 * (k % 2), 0.06), 0.017, 0.17, osso, 0.012).rotation = Vector3(0.2 * k, 0, 0.12 * (k - 1.5))
	# um bastao de luz quimica, amarrado no tronco
	l._roda(g, Vector3(0.05, 1.02, 0.262), 0.012, 0.17, l._cor(Color(0.35, 0.78, 0.30), 1.3, 0.3)).rotation.z = 0.12
	for y: float in [0.94, 1.10]:
		l._roda(g, Vector3(0.05, y, 0.262), 0.0145, 0.02, l._cor(Color(0.05, 0.05, 0.05)))
	l._luz(g, Vector3(0.1, 0.98, 0.85), Color(0.74, 0.92, 0.64), 0.42, 3.6)
	var n := l._ponto(g, Vector3(0.45, 1.6, 0.25), "Segure para tocar o chocalho", 1.2, 2.9)
	n.girou.connect(func() -> void: campo.davi._tocar(Kit.som("chocalho"), -4, randf_range(0.92, 1.08)))
	n.usado.connect(_tocar.bind(id))
	sinos[id] = n
	var d := l._ponto(g, Vector3(0, 1.42, 0.3), "Pegar o desenho", 0.0, 2.9)
	d.usado.connect(_guardar_desenho.bind(id))
	folhas[id] = d

func _bandeira(q: Vector2, sobe: float) -> Node3D:
	var l: Lugares = campo.lugares
	var g := l._grupo(q)
	l._roda(g, Vector3(0, 0.75 + sobe, 0), 0.035, 1.7 + sobe, Sala.velho("madeira"))
	l._bloco(g, Vector3(0.16, 1.42 + sobe, 0), Vector3(0.32, 0.24, 0.015), l._cor(Color(0.55, 0.05, 0.04), 0.25, 0.9), false, Vector3(0, 0.2, -0.12))
	l._luz(g, Vector3(0.1, 1.7 + sobe, 0.3), Color(1, 0.45, 0.35), 0.4, 2.6)
	return g

func repor() -> void:
	_cena += 1
	em = ""
	for v: Predador in [_dilo, _carno, _ave]:
		v.recolher()
	_soltar_rex()
	for id: String in ONDE:
		if Missoes.passo[id] == 1:                 # morreu no meio: toca de novo quando quiser
			Missoes.passo[id] = 0
			if Missoes.seguida == id:
				Missoes.seguida = _antes if not Missoes.feita(_antes) else "principal"
	acertar()

func acertar() -> void:
	for id: String in ONDE:
		sinos[id].ativo = em == "" and Missoes.passo[id] <= 0
		sinos[id].progresso = 0.0
		folhas[id].ativo = Missoes.passo[id] == 2
		_papeis[id].visible = Missoes.passo[id] < 3

func atacando() -> bool:
	return em != "" and _bicho != null and _bicho.ativo and _bicho.estado in [Predador.ALERTA, Predador.ATAQUE]

# ---------- comecar e terminar ----------

func _tocar(id: String) -> void:
	sinos[id].progresso = 0.0
	if em != "" or campo.em_perigo() or id == "l_parado" and campo._rex.ativo:
		campo.legenda.emit("Agora não. Tem um predador por perto.", 3.0)
		return
	Missoes.achar(id)
	if not Missoes.avancar(id, 0):
		return
	_cena += 1
	_antes = Missoes.seguida
	Missoes.seguir(id)
	em = id
	campo.abrigar(Vector2(campo.davi.global_position.x, campo.davi.global_position.z), true)
	Ruido.emitir(campo.davi.global_position, 8.0)
	_bicho = {"l_luz": _dilo, "l_pedra": _ave, "l_parado": campo._rex, "l_agua": campo._espino, "l_lado": _carno}[id]
	acertar()
	if id == "l_parado":
		_prender_rex()
	elif id == "l_agua":
		if not campo._espino.ativo:
			campo._espino.ativar(Vector3(Mundo.LAGO.x + 4, 0, Mundo.LAGO.y - 1), Vector3(POSTE.x, 0, POSTE.y))
		campo._espino._distrair(Vector3(-1, 0, -24), 60, "agua")      # mostra a vela
	_pedras(3)
	_etapa(0)

func _etapa(n: int) -> void:
	etapa = n
	t = 0.0
	_perto = INF
	_abaixado = 0.0
	_dor = campo.davi.ferimentos
	_lembra = 0.0

func _pedras(ate: int) -> void:
	if em in ["l_pedra", "l_agua"] and Mochila.itens.pedra < ate:
		Mochila.por("pedra", ate - Mochila.itens.pedra)
		Mochila.escolher("pedra")
		campo.davi._tocar(Kit.som("item"), -10, 0.9)

func _passou() -> void:
	var id := em
	var esta := _cena
	em = ""
	campo.davi.ferimentos = 0
	campo._tregua = maxf(campo._tregua, 25.0)
	Caderno.observar(BICHO[id], 0.3)
	Missoes.avancar(id, 1)
	acertar()
	campo.guardar()
	campo.legenda.emit(BEM[id], 5.0)
	if id == "l_pedra":
		_ave._golpe = -1.0
		_ave.ocupado = false
		_ave._acao += 1
		_ave.ir(_em(VEM[id] + Vector2(14, -6)), _ave.dados.ronda * 1.7)
	await campo._esperar(9.0)
	if esta == _cena and is_inside_tree():
		for v: Predador in [_dilo, _carno, _ave]:
			v.recolher()

func _cancelar() -> void:
	repor()
	campo.legenda.emit("O chocalho parou. Dá para tocar de novo.", 3.5)

func _guardar_desenho(id: String) -> void:
	if not Missoes.avancar(id, 2):
		return
	if Missoes.seguida == id and not Missoes.feita(_antes):
		Missoes.seguir(_antes)
	campo.davi._tocar(Kit.som("pagina"), -4, 1.0)
	acertar()
	campo.guardar()
	var esta := _cena
	campo.legenda.emit(VERSO[id], 5.5)
	if quantos() < ONDE.size():
		return
	Mochila.por("curativo")
	await campo._esperar(6.0)
	if esta == _cena and is_inside_tree():
		campo.legenda.emit("DAVI — Cinco desenhos. Alguém ensinou essa criança a viver aqui.", 5.0)

# ---------- quadro a quadro ----------

func vigiar(dt: float, p: Vector3) -> void:
	var q := Vector2(p.x, p.z)
	if em == "":
		for id: String in ONDE:
			if Missoes.passo[id] < 0 and q.distance_to(ONDE[id]) < 7.0 and not campo.em_perigo():
				Missoes.achar(id)
				campo.legenda.emit(VE[id], 5.0)
		return
	t += dt
	if q.distance_to(ONDE[em]) > (75.0 if em == "l_lado" else 48.0):
		_cancelar()
		return
	if em == "l_parado" and etapa == 1 and visto:
		pass                                      # quem corre nao le dica
	else:
		_lembra -= dt
		if _lembra <= 0:
			_lembra = 9.0
			campo.legenda.emit(FAZ[em][etapa], 7.0)
	match em:
		"l_luz", "l_lado": _com_cacador(dt, p)
		"l_pedra": _com_ave(dt, p)
		"l_parado": _com_rex(dt, q)
		"l_agua": _com_espino(dt, q)

func _com_cacador(dt: float, p: Vector3) -> void:
	var v := _bicho as Cacador
	if not v.ativo:
		if t > 2.5:
			v.ativar(_em(VEM[em]), p)
			v._alertar()                           # foi chamado: ja vem sabendo
			_dor = campo.davi.ferimentos
			_perto = INF
			acertou = false
		return
	var d := v.distancia(p)
	if em == "l_lado" and v.estado == Predador.ATAQUE:
		if campo.davi.ferimentos > _dor:
			_dor = campo.davi.ferimentos
			_perto = INF
			campo.legenda.emit("Cedo demais, ele corrige. Espere mais um pouco e saia de lado.", 4.5)
		_perto = minf(_perto, d)
		if _perto < 6.0 and d > _perto + 3.5 and v._golpe < 0:
			v._largar(p)
			_passou()
			return
	if v.estado == Predador.DESISTE:
		if em == "l_luz" and (v._encarado > 0.8 or acertou):
			_passou()
		elif v.t > 5.0:                            # cansou sozinho: vem outra vez
			v.recolher()
			t = -3.0

## Chega andando, estala o bico e bica quem esta em pe por perto.
func _com_ave(dt: float, p: Vector3) -> void:
	if not _ave.ativo:
		if t > 2.0:
			_ave.ativar(_em(VEM[em]), p)
			_estalo = 3.0
		return
	var fim := _ave._conduzir_golpe(dt)
	if _ave._golpe >= 0:
		return
	var davi: Davi = campo.davi
	var d := _ave.distancia(p)
	_estalo -= dt
	if d > 7.5:
		if not _ave.ocupado:
			_ave.ir(p, _ave.dados.ronda * 1.3)
	else:
		_ave.parar()
		_ave.olhar_para(p, dt)
		if _estalo < 0 and not _ave.ocupado:
			_estalo = 5.0
			_ave.agir("Alerta", "matraca", 2)
			_perto = 0.0
		elif d < _ave.dados.alcance and not davi.mov.agachado and _perto < INF and _estalo < 3.2 and not fim:
			_ave.golpear("matraca")
			_estalo = 6.0
	if etapa == 0:
		_abaixado = _abaixado + dt if davi.mov.agachado and d < 9.5 else 0.0
		if _abaixado > 3.0:
			_etapa(1)
	_mais_pedras(dt)

func _mais_pedras(dt: float) -> void:
	_sem = _sem + dt if Mochila.itens.pedra == 0 else 0.0
	if _sem > 3.0:
		_sem = 0.0
		_pedras(2)

func _com_rex(dt: float, q: Vector2) -> void:
	var r: Rex = campo._rex
	var davi: Davi = campo.davi
	var no_lugar := q.distance_to(MANCHA) < 4.0
	if etapa == 0:
		_abaixado = _abaixado + dt if no_lugar and davi.mov.agachado and not davi.lanterna() else 0.0
		if _abaixado > 1.0 and not r.ativo:
			visto = false
			campo._calado = 40.0
			r.entrar(Vector3(-44, 0, 21), [Vector3(17, 0, 27.5), Vector3(60, 0, 8)] as Array[Vector3])
			_etapa(1)
		return
	if not visto and r.ativo and r.global_position.x > MANCHA.x + 13:
		if no_lugar:
			_limpar_rex = true
			_passou()
		else:
			_etapa(0)

func _com_espino(dt: float, q: Vector2) -> void:
	_mais_pedras(dt)
	if etapa == 1 and q.distance_to(POSTE) < 2.3 and not atacando():
		_passou()

# ---------- o T. rex emprestado ----------

## A cena de verdade espera a licao acabar.
func _prender_rex() -> void:
	_guarda_rex = {}
	for k: String in ["rex", "rex_saiu"]:
		if campo.eventos.has(k):
			_guarda_rex[k] = campo.eventos[k]
	campo.eventos["rex"] = "licao"
	campo.eventos.erase("rex_saiu")
	_nariz = campo._rex.dados
	campo._rex.dados = _nariz.duplicate()
	campo._rex.dados.olfato = 3.0

func _soltar_rex() -> void:
	_limpar_rex = false
	if _nariz == null:
		return
	campo._rex.dados = _nariz
	_nariz = null
	campo._rex.recolher()
	for k: String in ["rex", "rex_saiu"]:
		campo.eventos.erase(k)
		if _guarda_rex.has(k):
			campo.eventos[k] = _guarda_rex[k]
	campo._tregua = maxf(campo._tregua, 20.0)

func _rex_saiu() -> void:
	if em == "l_parado":                           # notou, ou passou sem ninguem no lugar: de novo
		campo.eventos["rex"] = "licao"
		campo.eventos.erase("rex_saiu")
		visto = false
		_etapa(0)
	elif _limpar_rex:
		_soltar_rex()
