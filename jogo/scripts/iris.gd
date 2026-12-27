class_name Iris
extends Node3D
## A pesquisadora da barraca, ao pe do mirante velho. Comeca e termina a secundaria A Ultima Migracao:
## dali se desce ao vale (Migracao) e ali ela recebe o que ele viu.

const MISSAO := "migracao"
const BARRACA := Vector2(-115, -70)
const CARTA := [
	"“Ano 1. Contei 412. Passaram três dias seguidos. Eu chorei e errei a conta duas vezes.”",
	"“Ano 6. Contei 97. A Gênesis fechou a passagem do sul com uma cerca. Ninguém perguntou a eles.”",
	"“Ano 11. Minhas pernas não dobram mais. Se passarem quarenta, eu durmo feliz.”"]

var campo: Node3D
var l: Lugares
var iris: Vulto
var falar: Ponto
var descer: Ponto
var em_cena := false
var _g: Node3D
var _voz: AudioStreamPlayer3D

static func limpo(q: Vector2) -> bool:
	return q.distance_to(BARRACA) < 5.2

func montar(c: Node3D) -> void:
	campo = c
	l = c.lugares
	c.add_child(self)
	_g = l._grupo(BARRACA, 0.55)
	var lona := l._cor(Color(0.30, 0.31, 0.20), 0, 1.0)
	lona.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mad := Sala.velho("madeira")
	for s: float in [-1.0, 1.0]:                     # a barraca, aberta para a frente
		l._bloco(_g, Vector3(s * 0.95, 1.02, -1.1), Vector3(2.75, 0.04, 3.0), lona, false, Vector3(0, 0, -s * 0.86))
		l._bloco(_g, Vector3(s * 0.02, 1.0, -1.1 + s * 1.45), Vector3(0.07, 2.1, 0.07), mad)
	l._bloco(_g, Vector3(0, 0.03, -1.1), Vector3(2.6, 0.05, 2.8), l._cor(Color(0.20, 0.17, 0.13), 0, 1.0), false)
	l._bloco(_g, Vector3(-0.55, 0.20, -1.3), Vector3(0.8, 0.26, 1.9), l._cor(Color(0.30, 0.20, 0.18), 0, 1.0), false)
	# o radio, as fichas e a lamparina
	Caos.caixote(l, _g.to_global(Vector3(-1.35, 0, 1.15)), 0.4)
	l._bloco(_g, Vector3(-1.35, 0.80, 1.15), Vector3(0.44, 0.30, 0.24), Sala.velho("escuro"), false, Vector3(0, 0.4, 0))
	l._bloco(_g, Vector3(-1.52, 1.25, 1.10), Vector3(0.012, 0.7, 0.012), Sala.velho("metal"), false)
	l._bola(_g, Vector3(-1.22, 0.86, 1.30), 0.018, l._cor(Color(0.2, 1, 0.35), 5.0))
	l._bloco(_g, Vector3(0.0, 1.88, 0.42), Vector3(0.12, 0.18, 0.12), l._cor(Color(1.0, 0.66, 0.30), 2.4), false)
	l._luz(_g, Vector3(0.1, 1.7, 0.9), Color(1.0, 0.72, 0.42), 1.9, 8.5)
	for k in 11:                                     # um risco por ano, na estaca
		l._bloco(_g, Vector3(0.03, 0.5 + k * 0.075, 0.395), Vector3(0.07, 0.010, 0.012), l._cor(Color(0.72, 0.66, 0.50), 0, 1.0), false)
	l._bola(_g, Vector3(0.75, 0.20, 0.86), 0.24, mad)
	iris = campo._novo("nilda", _g.to_global(Vector3(0.75, 0, 1.2)), 0.98)
	iris.remove_from_group("animais")
	var branco := l._cor(Color(0.66, 0.64, 0.60), 0, 0.95)
	var azul := l._cor(Color(0.13, 0.15, 0.17), 0, 0.95)
	for mi: MeshInstance3D in iris.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var n := mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			if n in ["iara_cabelo", "nilda_lenco"]:
				mi.set_surface_override_material(i, branco)
			elif n in ["nilda_manto", "nilda_camisa"]:
				mi.set_surface_override_material(i, azul)
	iris.set_physics_process(false)
	iris.colocar(_g.to_global(Vector3(0.75, 0, 1.2)), _g.to_global(Vector3(0.2, 0, 5.0)))
	iris.anim.play("Sentada")
	campo._obstaculo(BARRACA.x, BARRACA.y, 2.4)
	falar = l._ponto(iris, Vector3(0, 0.9, 0), "Falar com a mulher da barraca", 0.0, 2.8)
	falar.usado.connect(_falar)
	descer = l._ponto(_g, Vector3(2.9, 1.0, 0.6), "Segure para descer ao vale", 1.4, 2.2)
	descer.usado.connect(_descer)
	l._bloco(_g, Vector3(2.9, 0.8, 0.5), Vector3(0.10, 1.9, 0.10), mad)
	l._bloco(_g, Vector3(2.9, 1.5, 0.58), Vector3(1.0, 0.30, 0.04), mad, false, Vector3(0, 0, 0.06))
	l._placa(_g, "VALE", Vector3(2.82, 1.5, 0.61), 0.0024, Color(0.86, 0.80, 0.62), Vector3(0, 0, 0.06))
	l._placa(_g, ">", Vector3(3.29, 1.53, 0.61), 0.0026, Color(0.86, 0.80, 0.62), Vector3(0, 0, 0.06))
	var c1 := Caos.registro(l, campo, _g.to_global(Vector3(-1.35, 0.62, 1.42)), "Caderno de Íris", CARTA)
	c1.alcance = 1.7
	_voz = Kit.fonte3d(self, 40, 5)
	repor()

func repor() -> void:
	descer.ativo = Missoes.passo[MISSAO] >= 1
	falar.ativo = Missoes.passo[MISSAO] <= 0 or Missoes.passo[MISSAO] >= 7
	falar.texto = "Falar com Íris" if Missoes.tem("iris") else "Falar com a mulher da barraca"

func _conversa(falas: Array) -> bool:
	em_cena = true
	for q: Array in falas:
		if q[0] != "":
			_voz.global_position = iris.global_position + Vector3.UP
			_voz.stream = Kit.som(q[0])
			_voz.play()
		campo.legenda.emit(q[1], q[2])
		await campo._esperar(q[2] + 0.3)
		if not is_inside_tree() or campo.davi.morto or campo.davi.global_position.distance_to(iris.global_position) > 14:
			_voz.stop()
			em_cena = false
			return false
	em_cena = false
	return true

func _falar() -> void:
	if em_cena or campo.em_perigo():
		return
	var p: int = Missoes.passo[MISSAO]
	if Missoes.feita(MISSAO):
		_conversa([["iris_diario", "ÍRIS — O caderno é seu. Agora são onze anos e um dia.", 4.6]])
		return
	if p <= 0:
		Missoes.pegar("iris")
		Missoes.achar(MISSAO)
		if not await _conversa([
				["iris_conta", "ÍRIS — Onze anos contando patas. Minhas pernas desistiram antes de mim.", 5.6],
				["iris_hoje", "ÍRIS — Eles passam hoje, no fim da tarde. Acho que é a última vez.\nSe ninguém registrar, é como se não tivesse acontecido.", 9.4],
				["", "DAVI — O que eu preciso fazer?", 2.4],
				["iris_tres", "ÍRIS — Três postos. Três pegadas. Três espécies na foto.\nE o alto do vale, antes do sol cair.", 8.2],
				["iris_leve", "ÍRIS — Leve o meu caderno e a câmera. Eles pesam menos que as minhas pernas.", 5.6]]):
			repor()
			return
		Missoes.pegar("camera_iris")
		campo.davi._tocar(Kit.som("item"), -6, 0.9)
		if Missoes.avancar(MISSAO, 0):
			Missoes.seguir(MISSAO)
		campo.guardar()
		repor()
	elif p == 7:
		if not await _conversa([
				["iris_chao", "ÍRIS — Eu senti daqui. O chão contou antes de você.", 4.6],
				["", "DAVI — O Carnotauro ficou parado, olhando. Não atacou ninguém.", 4.0],
				["iris_sempre", "ÍRIS — Ele sempre olha. Achei que ninguém ia acreditar em mim.", 5.4],
				["iris_diario", "ÍRIS — O caderno é seu. Agora são onze anos e um dia.", 4.8]]):
			return
		_premio()

## O caderno dela: o que ela sabia de cada especie, e no mapa onde cada manada costuma estar.
func _premio() -> void:
	if not Missoes.avancar(MISSAO, 7):
		return
	Missoes.pegar("caderno_iris")
	for e: String in ["brachiosaurus", "parasaurolophus", "stegosaurus", "triceratops", "carnotaurus"]:
		Caderno.observar(e, 0.5)
	campo.davi._tocar(Kit.som("pagina"), -4, 1.0)
	campo.legenda.emit("O caderno de Íris marca no mapa onde cada animal costuma estar.", 5.5)
	campo.guardar()
	repor()

func _descer() -> void:
	descer.progresso = 0.0
	if not campo.davi.controle or campo.em_perigo():
		campo.legenda.emit("Agora não. Tem um predador por perto.", 3.0)
		return
	campo.davi.controle = false
	var q := _g.to_global(Vector3(2.6, 0, 3.2))
	campo.eventos["ir"] = [25, [q.x, q.z, 0.55 + PI / 2], "De volta à barraca de Íris."]
	campo.viajar.emit()
