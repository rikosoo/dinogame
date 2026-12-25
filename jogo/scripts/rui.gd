class_name Rui
extends Node3D
## Secundaria Quem Responde: tres vozes pedem socorro na mata. Duas sao caixas dos cacadores, que so repetem.
## A terceira responde: Rui, trancado numa jaula, com um Dilofossauro em volta. As caixas servem para enganar o bicho.

const MISSAO := "rui"
const MORTO := Vector2(172, -55)             # Nei, o unico que voltou
const JAULA := Vector2(180, -78)
const CAIXAS: Array[Vector2] = [Vector2(164, -82), Vector2(196, -73)]     # oeste, leste
const ESTRADA := Vector2(175.5, -51)
const VOLTA_JAULA := [[184, -73.5], [185, -81], [177, -83], [175, -75]]
const LONGE := 66.0
const LIGADA := 45.0                         # quanto dura a pilha da caixa, depois que se mexe nela
const REPETE := ["radio_socorro", "— Socorro. Tem alguém aí? Eu estou aqui embaixo."]
const CHAMA := [["rui_aqui", "— Ei! Tem alguém andando aí? Por favor."], ["rui_perna", "— A minha perna... Alguém? Eu ouvi um galho."], ["rui_gente", "— Eu sou gente. Juro que sou gente."]]
const RESPONDE := [["rui_nome", "RUI — Rui! O meu nome é Rui. Não vá embora.", 4.0],
	["rui_caixas", "RUI — As caixas são nossas. Uma voz pede socorro, e os bichos vêm ouvir.", 5.6],
	["rui_porta", "RUI — Eu me tranquei e a porta entortou. Tem um pé de cabra na caixa a leste.", 5.6]]
const SOLTO := [["rui_noite", "RUI — Chamei a noite toda. Eles responderam: alguém desliga essa caixa.", 5.4],
	["rui_estrada", "RUI — A estrada fica ao sul. Devagar, a perna não ajuda.", 4.4]]
const FIM := [["rui_nei", "RUI — Esse é o Nei. Foi o único que voltou para ver.", 4.6],
	["rui_perguntou", "RUI — Você perguntou o meu nome. Ninguém mais perguntou.", 4.6]]
const DEPOIS := ["rui_calmo", "[rádio] — Aqui é o Rui. Achei a estrada. Está tudo calmo."]

var l: Lugares
var campo: Node3D
var rui: Vulto
var dilo: Cacador
var radio: Ponto
var perguntas: Array[Ponto] = []             # as duas caixas e, por ultimo, a jaula
var chaves: Array[Ponto] = []                # ligar as caixas
var cabra: Ponto
var abrir: Ponto
var vigia: Ponto
var casa: Ponto
var acordado := false
var ouvidas := [false, false]                # caixas que ele ja sabe que sao caixas
var ligada := [0.0, 0.0]
var andou := 0.0
var _segue := false
var _emboscada := false
var _vozes: Array[AudioStreamPlayer3D] = []
var _luzes: Array[MeshInstance3D] = []
var _porta: Node3D
var _trava: CollisionShape3D
var _na_caixa: Node3D
var _t_voz := 2.0
var _vez := 0
var _cena := 0
var _falando := false
var _gota := Vector3.INF
var _gotas: Array[Node] = []
var _t_espera := 0.0
var _t_mapa := 0.0
var _t_radio := 150.0

static func limpo(p: Vector2) -> bool:
	if p.distance_to(MORTO) < 3.2 or p.distance_to(JAULA) < 6.0 or p.distance_to(ESTRADA) < 4.2 or CAIXAS.any(func(q: Vector2) -> bool: return p.distance_to(q) < 3.2):
		return true
	for k: Array in [[MORTO, JAULA], [CAIXAS[0], JAULA], [CAIXAS[1], JAULA], [MORTO, ESTRADA]]:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, k[0], k[1])) < 1.6:
			return true
	return false

func _chao(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, campo.altura(q.x, q.y) + y, q.y)

# ---------- montagem ----------

func montar() -> void:
	campo = l.campo
	_nei()
	for k in 2:
		_caixa(k)
	_jaula()
	rui = campo._novo("bento", _chao(JAULA), 0.98)
	rui.remove_from_group("animais")
	rui.corpo = 0.3
	var ferida := ShaderMaterial.new()
	ferida.shader = load("res://scripts/sangue_roupa.gdshader")
	ferida.set_shader_parameter("ruido", Restos._ruido())
	ferida.set_shader_parameter("quanto", 0.4)
	ferida.set_shader_parameter("seco", 0.2)
	for mi: MeshInstance3D in rui.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 4
		mi.material_overlay = ferida
	dilo = campo._novo("dilophosaurus", _chao(CAIXAS[0]), 1.0, Cacador.new())
	dilo.desviar = campo.desviar
	dilo.preparar(campo.davi)
	dilo.recolher()
	dilo.comecar([[CAIXAS[0].x, CAIXAS[0].y]], 0)
	dilo.avisou.connect(func(_e: String) -> void:
		campo._dizer("dilophosaurus", "Dilofossauro: ele tem medo de luz. Encare-o com a lanterna."))
	campo.predadores.append(dilo)
	repor()

## O morto junto da estrada. O radio dele ainda esta ligado.
func _nei() -> void:
	var g := l._grupo(MORTO, 0.5)
	Restos.corpo(g, Vector3.ZERO, 0.0, "Bento", false, false)
	Restos.sangue(g, Vector3(0.2, 0, 0.2), 2.2, 0.7)
	radio = l._achado(g, Vector3(0.75, 0.16, 0.5), "radio_cacador", "Pegar o rádio do caçador", "[rádio] — Nei, volta. É só a caixa.", _pegou_radio, 2.8)
	var preto := l._cor(Color(0.07, 0.075, 0.07), 0, 0.5)
	l._bloco(radio, Vector3(0, -0.10, 0), Vector3(0.09, 0.045, 0.20), preto, false, Vector3(0, 0.4, 0))
	l._roda(radio, Vector3(-0.06, -0.10, -0.17), 0.008, 0.20, preto).rotation = Vector3(PI / 2, 0.4, 0)
	l._bola(radio, Vector3(0.02, -0.07, -0.05), 0.012, l._cor(Color(1.0, 0.22, 0.08), 5.0))
	l._luz(radio, Vector3(0, 0.25, 0), Color(1.0, 0.45, 0.25), 0.8, 2.6)
	l._luz(g, Vector3(0.6, 1.9, 0.9), Color(0.72, 0.84, 0.90), 1.5, 5.0)

## Um alto-falante de corneta em cima de um caixote, com bateria e uma luz que pisca quando fala.
func _caixa(k: int) -> void:
	var q := CAIXAS[k]
	var rumo := JAULA - q
	var g := l._grupo(q, atan2(-rumo.x, -rumo.y) + PI)
	var ferro := Sala.velho("escuro")
	var tinta := l._cor(Color(0.30, 0.33, 0.24), 0, 0.8)
	l._modelo(g, "Caixote", Vector3.ZERO, Vector3(0, 0.2, 0), 0.9)
	campo._obstaculo(q.x, q.y, 0.6)
	var corpo := Kit.caixa(g, Vector3(0, 0.37, 0), Vector3(0.75, 0.74, 0.75), "metal")
	for mi: Node in corpo.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visible = false                # so a colisao
	l._bloco(g, Vector3(0, 0.87, -0.05), Vector3(0.30, 0.26, 0.30), tinta, false)
	l._roda(g, Vector3(0, 0.95, 0.28), 0.25, 0.42, tinta, 0.07).rotation.x = -PI / 2
	l._roda(g, Vector3(0, 0.95, 0.485), 0.20, 0.02, l._cor(Color(0.02, 0.02, 0.02))).rotation.x = -PI / 2
	l._bloco(g, Vector3(0.62, 0.14, 0.1), Vector3(0.34, 0.28, 0.22), ferro, false, Vector3(0, 0.3, 0))
	l._roda(g, Vector3(0.40, 0.55, 0.05), 0.012, 0.8, l._cor(Color(0.05, 0.05, 0.05))).rotation.z = 0.45
	l._placa(g, "GÊNESIS", Vector3(0, 0.40, 0.385), 0.0012, Color(0.80, 0.78, 0.68))
	Restos.sangue(g, Vector3(0.4, 0, 1.2), 1.6, k * 2.0)
	_luzes.append(l._bola(g, Vector3(0.10, 0.93, 0.115), 0.022, l._cor(Color(1.0, 0.15, 0.06), 6.0)))
	l._luz(g, Vector3(0.1, 1.5, 0.9), Color(1.0, 0.50, 0.30), 0.55, 3.4)
	var v := Kit.fonte3d(g, 62, 3.0)
	v.position = Vector3(0, 0.95, 0.4)
	_vozes.append(v)
	var p := l._ponto(g, Vector3(0, 1.0, 0.6), "Perguntar: qual é o seu nome?", 0.0, 4.6)
	p.usado.connect(_perguntar.bind(k))
	perguntas.append(p)
	var c := l._ponto(g, Vector3(0, 1.0, 0.45), "Ligar a caixa", 0.0, 2.8)
	c.usado.connect(_ligar.bind(k))
	chaves.append(c)
	if k == 1:
		cabra = l._achado(g, Vector3(-0.55, 0.45, 0.5), "pe_de_cabra", "Pegar o pé de cabra", "Pesado. A ponta tem tinta da jaula.", _pegou_cabra, 2.9)
		_pe_de_cabra(cabra)

func _pe_de_cabra(pai: Node3D) -> void:
	var m := l._cor(Color(0.42, 0.07, 0.05), 0, 0.45)
	l._roda(pai, Vector3(0, 0, 0), 0.018, 0.80, m).rotation.x = -0.35
	l._bloco(pai, Vector3(0, 0.38, -0.10), Vector3(0.035, 0.03, 0.13), m, false, Vector3(0.5, 0, 0))

## Uma jaula de transporte, do tamanho de um bicho medio. Quem esta dentro fechou por dentro.
func _jaula() -> void:
	var g := l._grupo(JAULA)
	var ferro := Sala.velho("escuro")
	var mad := Sala.velho("madeira")
	campo._obstaculo(JAULA.x, JAULA.y, 1.5)
	l._bloco(g, Vector3(0, 0.02, 0), Vector3(2.4, 0.16, 2.4), mad)
	l._bloco(g, Vector3(0, 2.06, 0), Vector3(2.4, 0.08, 2.4), ferro)
	for x: float in [-1.16, 1.16]:
		for z: float in [-1.16, 1.16]:
			l._bloco(g, Vector3(x, 1.05, z), Vector3(0.09, 2.0, 0.09), ferro, false)
		l._bloco(g, Vector3(x, 1.05, 0), Vector3(0.05, 0.06, 2.3), ferro, false)
		for i in 9:
			l._roda(g, Vector3(x, 1.05, -0.96 + i * 0.24), 0.016, 2.0, ferro)
	for i in 9:
		l._roda(g, Vector3(-0.96 + i * 0.24, 1.05, -1.16), 0.016, 2.0, ferro)
	l._bloco(g, Vector3(0, 1.05, -1.16), Vector3(2.3, 0.06, 0.05), ferro, false)
	_porta = Node3D.new()                                     # a frente (+z) olha para o sul, de onde ele vem
	_porta.position = Vector3(-1.10, 1.05, 1.16)
	g.add_child(_porta)
	for i in 9:
		var barra := l._roda(_porta, Vector3(0.12 + i * 0.245, 0, 0), 0.016, 1.94, ferro)
		if i in [6, 7]:                                       # onde o bicho forcou
			barra.rotation = Vector3(0.10, 0, 0.06 * (i - 5))
	for y: float in [-0.94, 0.0, 0.94]:
		l._bloco(_porta, Vector3(1.10, y, 0), Vector3(2.16, 0.06, 0.05), ferro, false, Vector3(0, 0, 0.02 * y))
	l._bloco(_porta, Vector3(2.02, 0.02, 0.05), Vector3(0.22, 0.18, 0.08), l._cor(Color(0.35, 0.10, 0.07), 0, 0.5), false, Vector3(0, 0, 0.3))
	var corpo := StaticBody3D.new()
	g.add_child(corpo)
	for q: Array in [[Vector3(-1.16, 1, 0), Vector3(0.1, 2, 2.4)], [Vector3(1.16, 1, 0), Vector3(0.1, 2, 2.4)], [Vector3(0, 1, -1.16), Vector3(2.4, 2, 0.1)], [Vector3(0, 1, 1.16), Vector3(2.4, 2, 0.1)]]:
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = q[1]
		f.shape = s
		f.position = q[0]
		corpo.add_child(f)
		_trava = f                                            # a ultima e a porta
	Restos.sangue(g, Vector3(0.3, 0.12, 0.2), 1.5, 0.4)
	Restos.sangue(g, Vector3(1.2, 0, 2.1), 2.0, 2.2)
	l._luz(g, Vector3(0.3, 1.75, 0.2), Color(1.0, 0.78, 0.50), 0.7, 4.2)
	l._modelo(g, "Lanterna", Vector3(0.80, 0.12, 0.75), Vector3(0, 2.4, 0))
	var v := Kit.fonte3d(g, 62, 3.0)
	v.position = Vector3(0, 1.0, 0)
	_vozes.append(v)
	var p := l._ponto(g, Vector3(0, 1.2, 1.3), "Perguntar: qual é o seu nome?", 0.0, 5.0)
	p.usado.connect(_perguntar.bind(2))
	perguntas.append(p)
	abrir = l._ponto(g, Vector3(0.9, 1.1, 1.3), "Segure para forçar a porta", 3.2, 2.8)
	abrir.girou.connect(func() -> void:
		campo.davi._tocar(Kit.som("batida"), -9, randf_range(1.2, 1.5))
		Ruido.emitir(abrir.global_position, 9.0))
	abrir.usado.connect(_abriu)
	var e := l._grupo(ESTRADA)
	vigia = l._ponto(e, Vector3(-1.5, 0.9, 0.2), "Segure para pedir que Rui fique de vigia", 1.6, 2.6)
	vigia.usado.connect(_decidir.bind("vigia"))
	casa = l._ponto(e, Vector3(1.5, 0.9, 0.2), "Segure para mandar Rui para casa", 1.6, 2.6)
	casa.usado.connect(_decidir.bind("casa"))
	for q: Array in [[vigia, Color(0.40, 0.75, 1.0)], [casa, Color(1.0, 0.70, 0.30)]]:      # um radio e um saco de viagem
		l._luz(q[0], Vector3(0, 0.2, 0), q[1], 0.6, 2.2)
	l._luz(e, Vector3(0.2, 1.9, 0.6), Color(1.0, 0.82, 0.60), 0.7, 5.0)
	_na_caixa = Node3D.new()
	e.add_child(_na_caixa)
	l._modelo(_na_caixa, "Caixote", Vector3(-1.5, 0, 0.2), Vector3(0, 0.3, 0), 0.7)
	l._bloco(_na_caixa, Vector3(-1.5, 0.68, 0.2), Vector3(0.10, 0.20, 0.06), l._cor(Color(0.07, 0.075, 0.07), 0, 0.5), false, Vector3(-0.2, 0.3, 0))
	var pano := l._cor(Color(0.20, 0.21, 0.13), 0, 0.95)       # o saco de viagem, com os sinalizadores em cima
	var tira := l._cor(Color(0.09, 0.07, 0.05), 0, 0.8)
	l._roda(_na_caixa, Vector3(1.5, 0.17, 0.2), 0.17, 0.62, pano).rotation = Vector3(0, 0.3, PI / 2)
	for x: float in [-0.17, 0.17]:
		l._roda(_na_caixa, Vector3(1.5 + x * cos(0.3), 0.17, 0.2 - x * sin(0.3)), 0.178, 0.04, tira).rotation = Vector3(0, 0.3, PI / 2)
	for k in 2:
		l._roda(_na_caixa, Vector3(1.42 + 0.12 * k, 0.36, 0.2), 0.018, 0.24, l._cor(Color(0.65, 0.09, 0.06), 0.1)).rotation = Vector3(PI / 2, 0.5 * k, 0)

# ---------- estado ----------

func passo() -> int:
	return Missoes.passo[MISSAO]

func repor() -> void:
	_cena += 1
	_falando = false
	_segue = false
	_emboscada = false
	andou = 0.0
	ligada = [0.0, 0.0]
	if passo() < 0:
		ouvidas = [false, false]
	_gota = Vector3.INF
	dilo.recolher()
	_de_longe()
	_por_rui()
	acertar()

func _por_rui() -> void:
	rui._acao += 1
	rui.ocupado = false
	rui.desviar = Callable()
	rui.passo = "Sentada"
	var p := passo()
	rui.visible = not Missoes.feita(MISSAO) or Missoes.rui == "vigia"
	if p <= 2:
		rui.colocar(_chao(JAULA + Vector2(-0.35, -0.45), 0.0), _chao(JAULA + Vector2(0.3, 8)))
		rui.global_position.y += 0.10
	elif p == 3:
		rui.colocar(_chao(JAULA + Vector2(0.6, 2.9)), _chao(MORTO))
	else:
		rui.colocar(_chao(ESTRADA + Vector2(0, -1.4)), _chao(ESTRADA + Vector2(0, 8)))

func acertar() -> void:
	var p := passo()
	radio.ativo = p < 0
	radio.visible = not Missoes.tem("radio_cacador")
	for k in 2:
		perguntas[k].ativo = p == 0 and not ouvidas[k]
		chaves[k].ativo = p in [1, 2, 3] and ligada[k] <= 0
		chaves[k].cede = true
		_luzes[k].visible = _fala_agora(k)
	perguntas[2].ativo = p == 0
	cabra.visible = not Missoes.tem("pe_de_cabra")
	cabra.ativo = p == 1 and cabra.visible
	abrir.ativo = p == 2
	vigia.ativo = p == 4 and not _falando
	casa.ativo = vigia.ativo
	_na_caixa.visible = p >= 4
	for n: Ponto in [abrir, vigia, casa]:
		n.progresso = 0.0
	_porta.rotation.y = -1.9 if p >= 3 else 0.0
	_trava.set_deferred("disabled", p >= 3)

## Antes de alguem mexer nelas, as caixas falam sem parar.
func _fala_agora(k: int) -> bool:
	return passo() <= 0 and not ouvidas[k] or ligada[k] > 0

func atacando() -> bool:
	return dilo.cacando()

## Enquanto a tarefa anda, os outros cacadores do mapa ficam longe.
func em_cena() -> bool:
	return acordado and passo() >= 0 and passo() < 4

func levando() -> Array:
	var r := []
	if Missoes.tem("radio_cacador"):
		r.append(tr("Rádio do caçador"))
	if Missoes.tem("pe_de_cabra") and passo() < 3:
		r.append(tr("Pé de cabra"))
	return r

## So aparece com o pe de cabra na mao, e vem do lado da caixa de oeste.
func _de_longe() -> void:
	dilo.comecar(_ronda(), 0)
	dilo._onde = CAIXAS[0]

func _ronda() -> Array:
	for k in 2:
		if ligada[k] > 0:
			return [[CAIXAS[k].x + (1.8 if k == 0 else -1.8), CAIXAS[k].y + 0.6]]
	return VOLTA_JAULA

# ---------- a tarefa ----------

func _falas(lista: Array) -> bool:
	_cena += 1
	var esta := _cena
	_falando = true
	for f: Array in lista:
		rui.voz.stream = Kit.som(f[0])
		rui.voz.pitch_scale = 1.0
		rui.voz.play()
		campo.legenda.emit(f[1], f[2])
		await campo._esperar(f[2] + 0.3)
		if esta != _cena or not is_inside_tree():
			return false
	_falando = false
	return true

func _pegou_radio() -> void:
	Missoes.achar(MISSAO)
	campo.davi._tocar(Kit.som("rui_volta"), -2, 1.0)
	_t_voz = 5.0
	acertar()
	campo.guardar()

func _perguntar(k: int) -> void:
	if passo() != 0 or _falando:
		return
	_t_voz = 9.0
	if k == 2:
		Missoes.avancar(MISSAO, 0)
		acertar()
		campo.guardar()
		_falas(RESPONDE)
		return
	ouvidas[k] = true
	perguntas[k].ativo = false
	_vozes[k].stream = Kit.som(REPETE[0])
	_vozes[k].play()
	campo.legenda.emit(REPETE[1], 4.0)
	await campo._esperar(4.4)
	if is_inside_tree() and passo() == 0:
		campo.legenda.emit("As mesmas palavras. É só uma caixa com um alto-falante.", 4.5)
		acertar()

func _pegou_cabra() -> void:
	Missoes.avancar(MISSAO, 1)
	_de_longe()
	_vozes[2].stream = Kit.som("chiado")                        # ele chegou na jaula
	_vozes[2].play()
	acertar()
	campo.guardar()

func _ligar(k: int) -> void:
	if ligada[k] > 0 or passo() not in [1, 2, 3]:
		return
	ligada = [0.0, 0.0]
	ligada[k] = LIGADA
	campo.davi._tocar(Kit.som("clique"), -4, 0.9)
	_t_voz = 1.0
	if not dilo.cacando():
		dilo.parar()
		dilo._parada = 0.0
	dilo.comecar(_ronda(), 0)
	acertar()
	campo.legenda.emit("A caixa voltou a chamar. Saia de perto dela.", 4.0)

func _abriu() -> void:
	abrir.progresso = 0.0
	if not Missoes.avancar(MISSAO, 2):
		return
	Missoes.itens.erase("pe_de_cabra")
	campo.davi._tocar(Kit.som("porta"), 0, 0.8)
	acertar()
	rui.passo = ""
	rui.ir(_chao(JAULA + Vector2(0.6, 2.9)), 0.9)
	campo.guardar()
	_falas(SOLTO)

func _chegou() -> void:
	_segue = false
	rui.desviar = campo.desviar
	rui.passo = ""
	rui.ir(_chao(ESTRADA + Vector2(0, -1.4)), 1.0)
	Missoes.avancar(MISSAO, 3)
	dilo.recolher()
	acertar()
	campo.guardar()
	vigia.ativo = false
	casa.ativo = false
	if await _falas(FIM):
		acertar()

func _decidir(o_que: String) -> void:
	if passo() != 4:
		return
	Missoes.rui = o_que
	Missoes.avancar(MISSAO, 4)
	Caderno.observar("dilophosaurus", 1.0)
	acertar()
	if o_que == "vigia":
		rui.passo = "Sentada"
		_falas([["rui_fico", "RUI — Eu fico. Sei por onde eles andam. Vou marcando no seu mapa.", 5.2]])
	else:
		campo.davi._tocar(Kit.som("item"), -8, 1.0)
		Mochila.por("sinalizador", 2)
		Mochila.por("curativo", 1)
		rui.desviar = campo.desviar
		rui.ir(_chao(Vector2(150, -53)), 1.2)
		_t_radio = 150.0
		_falas([["rui_vou", "RUI — Leva os sinalizadores. Quando eu achar a estrada, eu chamo.", 5.2]])
	campo.guardar()

# ---------- quadro a quadro ----------

func vigiar(dt: float, p: Vector3) -> void:
	var d := JAULA.distance_to(Vector2(p.x, p.z))
	if Missoes.feita(MISSAO):
		_depois(dt, p)
	if not acordado:
		if d < LONGE:
			acordado = true
			rui.process_mode = Node.PROCESS_MODE_INHERIT
			repor()
		return
	if d > LONGE + 12 and not (passo() == 3 and _segue):
		acordado = false
		dilo.recolher()
		rui.process_mode = Node.PROCESS_MODE_DISABLED
		return
	if campo.davi.morto:
		return
	_chamados(dt, p)
	for k in 2:
		if ligada[k] > 0:
			ligada[k] -= dt
			if dilo.ativo and dilo.estado == Predador.ROTINA and dilo.destino != Vector3.INF:
				dilo.vel = 3.4                                # a voz tem pressa, e ele tambem
			if ligada[k] <= 0:                                # a pilha acabou
				ligada[k] = 0.0
				acertar()
				dilo.comecar(_ronda(), 0)
	var solto: bool = (passo() == 2 or passo() == 3 and _emboscada) and campo._tregua <= 0
	if solto and not dilo.ativo and dilo._onde.distance_to(Vector2(p.x, p.z)) > 14:
		dilo.acordar(p)
	# enquanto a caixa fala ele so ouve a caixa, a nao ser que Davi chegue perto
	dilo.sossego = (ligada[0] > 0 or ligada[1] > 0) and dilo.distancia(p) > 8 or passo() == 3 and not _emboscada
	if passo() == 3:
		_levar(dt, p)

## As caixas repetem sempre igual. Rui nunca diz a mesma coisa duas vezes seguidas.
func _chamados(dt: float, p: Vector3) -> void:
	_t_voz -= dt
	if _t_voz > 0 or _falando or passo() > 3:
		return
	_t_voz = 6.5
	for i in 3:
		_vez = (_vez + 1) % 3
		if _vez < 2 and _fala_agora(_vez) or _vez == 2 and passo() <= 0:
			break
		if i == 2:
			return
	var f: Array = REPETE if _vez < 2 else CHAMA[randi() % 3]
	var v := _vozes[_vez]
	v.stream = Kit.som(f[0])
	v.play()
	if v.global_position.distance_to(p) < 24 and campo._calado <= 0:
		campo.legenda.emit(f[1], 3.6)

func _levar(dt: float, p: Vector3) -> void:
	var d := rui.distancia(p)
	var q := Vector2(rui.global_position.x, rui.global_position.z)
	if not _segue:
		if d < 9 and not rui.ocupado and rui.destino == Vector3.INF:
			_segue = true
			rui.passo = ""
			rui.desviar = campo.desviar
			_gota = rui.global_position
		return
	_t_espera -= dt
	if dilo.cacando() and dilo.distancia(rui.global_position) < 26:          # ele se encolhe ate passar
		rui.parar()
		rui.passo = "AgachadoParado"
	else:
		rui.passo = ""
		if d > 2.6:
			var alvo := p + (rui.global_position - p).normalized() * 1.8
			rui.ir(Vector3(alvo.x, 0, alvo.z), clampf(d * 0.4, 0.9, 1.5))
		elif d < 2.0:
			rui.parar()
		if d > 12 and _t_espera < 0 and not _falando:
			_t_espera = 14.0
			rui.falar("rui_espera", 4)
			campo.legenda.emit("RUI — Espera! Eu não consigo correr.", 3.0)
	if rui.global_position.distance_to(_gota) > 1.9:          # o rastro que ele deixa
		_gota = rui.global_position
		andou += 1.9
		_gotas.append(Restos.sangue(self, rui.global_position, randf_range(0.35, 0.65), randf() * TAU))
		if _gotas.size() > 40:
			(_gotas.pop_front() as Node).queue_free()
	if not _emboscada and andou > 5:
		_emboscada = true
		dilo.sossego = false
		_farejou(p)
	if q.distance_to(ESTRADA) < 4.5 and not dilo.cacando():
		_chegou()

## No meio do caminho o Dilofossauro acha o sangue.
func _farejou(p: Vector3) -> void:
	ligada = [0.0, 0.0]
	acertar()
	var atras := _chao(Vector2(p.x, p.z) + (JAULA - ESTRADA).normalized().rotated(0.7) * 21.0)
	dilo.ativar(atras, p)
	dilo.comecar([[MORTO.x, MORTO.y], [JAULA.x, JAULA.y + 5]], 0)
	dilo.ultimo = p
	dilo.atencao = 0.8 if Nivel.paz() else 1.0
	_cena += 1
	_falando = false
	rui.falar("rui_sangue", 5)
	campo.legenda.emit("RUI — Ele sentiu o meu sangue! A luz, nos olhos dele!", 4.5)

## O que fica: os cacadores no mapa, ou uma voz no radio.
func _depois(dt: float, p: Vector3) -> void:
	if Missoes.rui == "vigia":
		_t_mapa -= dt
		if _t_mapa < 0:
			_t_mapa = 1.0
			Missoes.cacadores_no_mapa = campo.fauna.cacadores.map(func(c: Cacador) -> Array: return [c.lugar(), c.especie])
		return
	if rui.visible and (rui.destino == Vector3.INF or rui.distancia(p) > 45):
		rui.visible = false
	if Missoes.tem("rui_3") or campo.em_perigo() or campo._calado > 0:
		return
	_t_radio -= dt
	if _t_radio > 0:
		return
	_t_radio = 240.0
	var n := 1 if not Missoes.tem("rui_1") else 2 if not Missoes.tem("rui_2") else 3
	Missoes.itens["rui_%d" % n] = true
	campo.davi._tocar(Kit.som(DEPOIS[0]), -3, 1.0)
	campo.legenda.emit(DEPOIS[1], 5.0)
	if n == 1:
		return
	await campo._esperar(6.0)
	if is_inside_tree():
		campo.legenda.emit("As mesmas palavras. A mesma pausa." if n == 2 else "Davi pergunta o nome dele. A voz diz que está tudo calmo.", 5.0)
