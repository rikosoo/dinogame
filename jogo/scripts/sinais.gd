class_name Sinais
extends Node3D
## O radio de Davi. Com as tres torres no ar ele ouve o pedido que sai de baixo da estacao de escuta;
## com o radio melhorado do subsolo, ele diz o nome e o rumo de quem ainda nao foi achado.

const RAIO := 150.0
const RUMOS := ["ao norte", "a nordeste", "a leste", "a sudeste", "ao sul", "a sudoeste", "a oeste", "a noroeste"]

var campo: Node3D
var alcapao: Ponto
var _g: Node3D
var _voz: AudioStreamPlayer
var _t := 14.0
var _t_radio := 25.0
var _ditos := {}                                 # os sinais que ja anunciou nesta partida

static func limpo(q: Vector2) -> bool:
	return q.distance_to(Luzes.ALCAPAO) < 3.4

static func melhorado() -> bool:
	return Missoes.tem("radio_bom")

func montar(c: Node3D) -> void:
	campo = c
	c.add_child(self)
	var l: Lugares = c.lugares
	_g = l._grupo(Luzes.ALCAPAO, 0.3)
	l._bloco(_g, Vector3(0, 0.12, 0), Vector3(2.0, 0.42, 2.0), Sala.velho("concreto"))
	l._bloco(_g, Vector3(0, 0.36, 0), Vector3(1.3, 0.08, 1.3), Sala.velho("metal"), false)
	for k in 5:
		l._bloco(_g, Vector3(-0.5 + 0.25 * k, 0.405, 0), Vector3(0.10, 0.02, 1.2), Sala.velho("amarelo"), false)
	l._roda(_g, Vector3(0.35, 0.46, 0), 0.16, 0.04, Kit.material("metal"))
	l._bloco(_g, Vector3(-1.25, 1.0, -0.7), Vector3(0.10, 2.2, 0.10), Sala.velho("escuro"), false)
	l._luz(_g, Vector3(-1.2, 2.2, -0.6), Color(1, 0.45, 0.2), 1.0, 5.0)
	l._bola(_g, Vector3(-1.25, 2.12, -0.7), 0.05, l._cor(Color(1, 0.45, 0.2), 5.0))
	l._placa(_g, tr("SUBSOLO"), Vector3(-0.9, 1.6, -0.64), 0.0024, Color(0.86, 0.78, 0.50))
	campo._obstaculo(Luzes.ALCAPAO.x, Luzes.ALCAPAO.y, 1.4)
	alcapao = l._ponto(_g, Vector3(0, 0.7, 0), "Segure para abrir o alçapão", 1.4, 2.4)
	alcapao.usado.connect(_descer)
	_voz = Kit.fonte(self, "chiado", -5)

func _descer() -> void:
	alcapao.progresso = 0.0
	if not Missoes.feita(Torres.MISSAO):
		campo.legenda.emit("Sem energia. As três torres de rádio alimentam esta trava.", 4.5)
		Missoes.achar(Torres.MISSAO)
		return
	if not campo.davi.controle or campo.em_perigo():
		campo.legenda.emit("Agora não. Tem um predador por perto.", 3.0)
		return
	Missoes.achar(Luzes.MISSAO)
	campo.davi.controle = false
	campo.davi._tocar(Kit.som("porta_aco"), -4, 0.9)
	var q := Luzes.ALCAPAO + Vector2(2.6, 1.6)
	campo.eventos["ir"] = [24, [q.x, q.y, 0.0], "O ar da mata outra vez."]
	campo.viajar.emit()

## Para onde fica, em palavras.
static func rumo(d: Vector2) -> String:
	return RUMOS[wrapi(roundi(d.angle_to(Vector2.UP) / (-TAU / 8.0)), 0, 8)]

func _livre() -> bool:
	return not campo.em_perigo() and not campo.davi.morto and not campo.lugares.guia.guiando() and not campo.lugares.torres.no_alto and not campo.lugares.torres.na_escada

func vigiar(dt: float, p: Vector3) -> void:
	alcapao.ativo = not Missoes.feita(Luzes.MISSAO)
	if Missoes.feita(Torres.MISSAO) and not Missoes.achada(Luzes.MISSAO):
		if _livre():
			_t -= dt
		if _t < 0:
			_t = 30.0
			Missoes.achar(Luzes.MISSAO)
			_voz.stream = Kit.som("luz_pedido")
			_voz.play()
			campo.legenda.emit("[rádio] — Se alguém estiver ouvindo, por favor, não apague as luzes. Eles estão aqui.", 6.5)
			await campo._esperar(7.0)
			if is_inside_tree():
				campo.legenda.emit("DAVI — As três torres cruzam no mesmo lugar: embaixo da estação de escuta.", 5.0)
		return
	if not melhorado():
		return
	_t_radio -= dt
	if _t_radio > 0 or not _livre():
		return
	_t_radio = 20.0
	if Missoes.LISTA.has("migracao") and not Missoes.tem("iris"):
		_iris()
		_t_radio = 60.0
		return
	var q := Vector2(p.x, p.z)
	var melhor := ""
	var menor := RAIO
	for id: String in Missoes.LISTA:
		var o: Vector2 = Missoes.LISTA[id].pista
		if o == Vector2.INF or Missoes.achada(id) or _ditos.has(id):
			continue
		var d := q.distance_to(o)
		if d < menor and d > 24:
			menor = d
			melhor = id
	if melhor != "":
		_ditos[melhor] = true
		_t_radio = 75.0
		campo.davi._tocar(Kit.som("chiado"), -14, 1.2)
		campo.legenda.emit("[rádio] — " + tr("Sinal fraco") + " " + tr(rumo(Missoes.LISTA[melhor].pista - q)) + ", " + str(int(menor / 10) * 10) + " m: “" + tr(Missoes.LISTA[melhor].nome) + "”", 6.0)

func _iris() -> void:
	Missoes.pegar("iris")
	_voz.stream = Kit.som("iris_nome")
	_voz.play()
	campo.legenda.emit("[ao vivo] — Você saiu. Meu nome é Íris. Estou numa barraca ao pé do mirante velho.\nMinhas pernas não sobem mais. Preciso de alguém que suba por mim.", 9.0)
	Missoes.achar("migracao")
