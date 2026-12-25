class_name Epilogo
extends Abrigo
## O fim, no tumulo de Lia. O mesmo lugar da missao 17; o que se ve e se ouve depende do controle que ele puxou.

const ULTIMO := 15
const CHEGADA := Vector2(12.6, -22.5)
const FALAS := {
	"silencio": [["iara_apagou", "IARA — A enfermaria apagou de noite. O Tomé acendeu velas.", 4.8], ["", "DAVI — E quem estava doente?", 2.8], ["iara_velas", "IARA — A gente cuida com o que tem. Como antes.", 4.4], ["iara_nada", "IARA — Escuta. Nada.", 4.6]],
	"porta": [["iara_longe", "IARA — Estão vindo. Eu nunca vi nada tão alto.", 4.4], ["", "DAVI — Uns vêm ajudar. Outros vêm buscar ela.", 4.0], ["iara_quais", "IARA — Como a gente sabe quais?", 3.4], ["", "DAVI — Escutando.", 3.0]],
	"coexistencia": [["iara_ouviu", "IARA — Ouviu? Não é socorro. Ela está dizendo vem cá.", 4.8], ["", "DAVI — É o que a Lia dizia para acalmar os animais.", 4.2], ["iara_respondeu", "IARA — E a manada respondeu.", 4.0]]}
const ADEUS := {
	"silencio": "DAVI — Pronto, Lia. Agora dá para ouvir o vento.",
	"porta": "DAVI — Eles ouviram, Lia. Todos eles.",
	"coexistencia": "DAVI — Ela ficou com a sua voz. Eu fico com o resto."}

var radio: Node3D
var _luzes: Array[MeshInstance3D] = []
var _voo: Array[Node3D] = []
var _giram: Array[Node3D] = []
var _longe: AudioStreamPlayer3D
var _passou := false                                  # ja viu o que mudou no vale
var _conversou := false
var _deixou := false
var _chamada := 4.0

func _init() -> void:
	numero = 22
	missao = "silencio"
	seguro = CHEGADA

func _ready() -> void:
	if not Missoes.final in FALAS:
		Missoes.final = "silencio"
	Missoes.passo[missao] = ULTIMO
	super()

func _sol_de_agora() -> float:
	return {"silencio": 0.55, "porta": 0.42, "coexistencia": 1.0}.get(Missoes.final, 1.0)

func _o_tumulo() -> void:
	super()
	var g: Node3D = pedra.get_parent()
	radio = Kit.modelo("Gravador")
	radio.scale = Vector3.ONE * 1.5
	radio.position = Vector3(0.42, 0.33, -0.55)
	radio.rotation = Vector3(-0.3, 0.35, 0)
	g.add_child(radio)
	pedra.texto = "Deixar o rádio"
	_o_vale()

## La embaixo, as luzes da aldeia; a branca e a da enfermaria.
func _o_vale() -> void:
	for k in 9:
		var p := TUMULO + Vector2(-34 + k * 7.5 + 3.0 * sin(k * 2.3), -112 - 9.0 * absf(sin(k * 1.7)))
		var m := l._cor(Color(0.86, 0.95, 1.0) if k == 4 else Color(1.0, 0.62, 0.26), 6.0)
		m.disable_fog = true
		_luzes.append(l._bola(self, Vector3(p.x, -3.5 + 1.8 * sin(k * 3.1), p.y), 0.95 if k == 4 else 0.42, m))
	_longe = Kit.fonte3d(self, 400, 0)
	_longe.unit_size = 60
	_longe.position = Vector3(-60, 20, -120)
	if Missoes.final != "porta":
		return
	for k in 3:
		var h := Node3D.new()
		add_child(h)
		var esc := l._cor(Color(0.05, 0.055, 0.05), 0.0, 0.5)
		l._bola(h, Vector3.ZERO, 1.5, esc, 0.85)
		l._bloco(h, Vector3(0, 0.3, 3.4), Vector3(0.45, 0.5, 5.0), esc, false)
		l._bloco(h, Vector3(0, 0.9, 5.7), Vector3(0.12, 1.5, 0.8), esc, false)
		for s: float in [-1.0, 1.0]:
			l._bloco(h, Vector3(s * 1.0, -1.7, 0.2), Vector3(0.1, 0.1, 3.4), esc, false)
		var r := Node3D.new()
		r.position.y = 1.75
		h.add_child(r)
		for a in 2:
			l._bloco(r, Vector3.ZERO, Vector3(10.5, 0.05, 0.3), esc, false, Vector3(0, a * PI / 2, 0))
		_giram.append(r)
		l._bola(h, Vector3(0, -0.9, -1.3), 0.22, l._cor(Color(1, 0.97, 0.88), 9.0))
		l._bola(h, Vector3(0, 1.7, 5.7), 0.12, l._cor(Color(1, 0.15, 0.1), 8.0))
		var f := SpotLight3D.new()
		f.position = Vector3(0, -1.0, -1.4)
		f.rotation = Vector3(-0.75, 0, 0)
		f.light_color = Color(1, 0.97, 0.88)
		f.light_energy = 14.0
		f.spot_range = 80
		f.spot_angle = 9
		f.light_volumetric_fog_energy = 5.0
		h.add_child(f)
		h.position = _rota_de(k, 0.0)
		h.visible = false
		var som := Kit.fonte3d(h, 260, 2)
		som.unit_size = 22
		som.stream = Kit.som("helice_loop")
		h.set_meta("som", som)
		_voo.append(h)

func _rota_de(k: int, t: float) -> Vector3:
	return Vector3(TUMULO.x - 26 + k * 15 + t * 0.5, 30 + k * 3 + sin(t * 0.7 + k) * 0.8, -330 - k * 14 + t * 14.0)

func repor() -> void:
	_cena += 1
	falando = false
	_passou = false
	_conversou = false
	_deixou = false
	iara.parar()
	iara.passo = ""
	iara.colocar(_em(TUMULO + Vector2(-2.2, 1.0)), _em(TUMULO))
	radio.visible = false
	_acertar(ULTIMO)

func _acertar(_s: int) -> void:
	for k in 4:
		pontos[k].ativo = false
	gravador.ativo = false
	pedra.ativo = _conversou and not _deixou and not falando
	pedra.texto = "Deixar o rádio"
	_foto.visible = Missoes.feita("foto")
	_posta.visible = not _foto.visible

func alvo(id: String) -> Vector2:
	return TUMULO + Vector2(0, 2) if id == missao else Vector2.INF

## O que mudou aparece antes das palavras.
func _mudou() -> void:
	_passou = true
	abrigar(Vector2(13.6, -40.0))
	match Missoes.final:
		"silencio":
			var m := _luzes[4].material_override as StandardMaterial3D
			var t := create_tween()
			for e: float in [0.6, 5.0, 0.4, 3.0, 0.0]:
				t.tween_property(m, "emission_energy_multiplier", e, 0.22)
			t.tween_callback(func() -> void: _luzes[4].visible = false)
		"porta":
			for h in _voo:
				h.visible = true
				h.set_meta("t", 0.0)
				h.get_meta("som").play()

func _falar_com_iara() -> void:
	_conversou = true
	abrigar(TUMULO + Vector2(-0.6, 6.4))
	_musica.play()
	create_tween().tween_property(_musica, "volume_db", -14.0, 5.0)
	if Missoes.final == "coexistencia":
		_ao_longe("ela_vem")
		legenda.emit("— Vem cá. Devagar. Isso.", 4.0)
		await _esperar(4.4)
		if is_inside_tree():
			_ao_longe("trombone")
	_conversa(FALAS[Missoes.final])

func _ao_longe(som: String) -> void:
	_longe.stream = Kit.som(som)
	_longe.play()

func _deixar() -> void:
	if _deixou or not _conversou:
		return
	_deixou = true
	radio.visible = true
	davi._tocar(Kit.som("clique"), -4, 0.7)
	_acertar(ULTIMO)
	if not await _conversa([
		["", ADEUS[Missoes.final], 5.0],
		["iara_esperando", "IARA — Vem. Tem gente esperando você.", 4.4]]):
		return
	Missoes.finais[Missoes.final] = true
	Missoes.avancar(missao, ULTIMO)
	eventos["fim"] = true
	terminou.emit()

func _physics_process(dt: float) -> void:
	_t += dt
	_pastar(dt)
	_virar(dt)
	for r in _giram:
		r.rotation.y += dt * 31.0
	for k in _voo.size():
		if _voo[k].visible:
			var t: float = _voo[k].get_meta("t") + dt
			_voo[k].set_meta("t", t)
			_voo[k].position = _rota_de(k, t)
			_voo[k].rotation = Vector3(0, PI, 0)
			if t > 48.0:
				_voo[k].visible = false
				_voo[k].get_meta("som").stop()
	var q := Vector2(davi.global_position.x, davi.global_position.z)
	if davi.morto:
		return
	if not _passou and q.y < -36.0:
		_mudou()
	if _passou and not _conversou and q.distance_to(TUMULO) < 6.0:
		_falar_com_iara()
	if _conversou and Missoes.final == "coexistencia" and not falando:
		_chamada -= dt
		if _chamada < 0:
			_chamada = 13.0
			_ao_longe("ela_vem")
