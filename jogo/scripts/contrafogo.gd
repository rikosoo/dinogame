class_name Contrafogo
extends Mata
## Secundaria Terra Queimada: uma queimada sobe o vale de capim seco e nao para. Quem quer parar o fogo queima o capim antes dele.
## Tres linhas, tres pontas cada. Os Deinonychus fogem do mesmo fogo e so respeitam a tocha de quem os encara.
## A ultima ponta fica do lado errado da linha: dali so se sai debaixo da lona prateada, com o fogo por cima.

const MISSAO := "contrafogo"
const ONDE := Vector2(-3.5, -13.0)                   # no terreno da cabana de Lia
const INICIO := Vector2(0, 92)
const CARRO := Vector2(-7.5, 79)
const LINHAS := [34.0, -4.0, -42.0]
const PONTAS := [[Vector2(-14, 32), Vector2(1, 32), Vector2(14, 32)], [Vector2(15, -6), Vector2(-1, -6), Vector2(-15, -6)], [Vector2(-14, -44), Vector2(13, -44), Vector2(4, -26)]]
const LONA := Vector2(-1.5, -25)
const FIM := Vector2(0, -80)
const OTAVIO := Vector2(6.5, -72)
const LARGO := 23.0
const PASSOU := 500.0                                # frente apagada
const VEL := [0.0, 0.0, 1.2, 0.56, 0.56, 1.9]
const REGRA_F := "O fogo não volta onde já queimou.\nFique na frente dele, ou no chão preto."
const REGRA_D := "Eles temem a tocha, mas só de frente.\nVire-se para quem assobiar."
const REGRA_L := "O fogo passa por cima da lona.\nEntre nela antes que ele chegue."
enum {CERCA, AVISO, BOTE, FOGE}

var folha_: Ponto
var pagina: Ponto
var lona: Ponto
var fim_: Ponto
var pontas: Array = []                               # por linha: [{ponto, feixe, acesa, chama}]
var faixas: Array[Dictionary] = []                   # {no, mat, forca, queimada, t}
var frente := PASSOU                                 # z do fogo que sobe
var espera := 0.0                                    # segundos ate ele saltar a linha
var bichos: Array[Vulto] = []
var rebanho: Array[Vulto] = []
var sob := -1.0                                      # ha quanto tempo esta debaixo da lona
var modos: Array[int] = [CERCA, CERCA]
var _tm: Array[float] = [0.0, 0.0]
var _bote: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _costas: Array[float] = [0.0, 0.0]
var _ang: Array[float] = [0.6, 2.6]
var _folga := 0.0                                    # os dois nao atacam juntos
var _chao_m: ShaderMaterial
var _chama_m: ShaderMaterial
var _frente_m: ShaderMaterial
var _frente_no: Node3D
var _luzes: Array[OmniLight3D] = []
var _capins: Array = []                              # [z, no]
var _ar_: Array[GPUParticles3D] = []
var _tocha: Node3D
var _tocha_z: OmniLight3D
var _tenda: Node3D
var _tenda_m: ShaderMaterial
var _tenda_z: OmniLight3D
var _som: AudioStreamPlayer
var _forca := 0.0
var _quente := 0.0

func _alt(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var d := _fora(x, z)
	return _r.get_noise_2d(x, z) * 0.25 + smoothstep(0.0, 11.0, d) * (encosta + _r.get_noise_2d(x * 1.4, z * 1.4) * encosta * 0.6) + maxf(0.0, d - 11.0) * 0.25 + 0.0 * q.x

func _ready() -> void:
	numero = 38
	missao = MISSAO
	meia = 76.0
	z_sul = 130.0
	z_norte = -130.0
	seguro = INICIO
	livres = [[FIM, 17.0]]
	trilhas = [[Vector2(0, 92), Vector2(0, -48), LARGO], [Vector2(0, -44), FIM, 13.0]]
	limpos = [[CARRO, 4.5], [LONA, 1.8], [OTAVIO, 2.0], [INICIO, 3.0]]
	encosta = 9.0
	Incendio.clarao(self, true)
	_amb.ambient_light_color = Color(0.50, 0.44, 0.44)
	_r.seed = numero
	_r.frequency = 0.028
	_rng.seed = numero * 7
	_chao_m = Incendio.de("chao_queimado")
	for q: Array in [["folhas", "folhico"], ["folhas_n", "folhico_n"], ["terra", "mato"], ["manchas", "manchas"]]:
		_chao_m.set_shader_parameter(q[0], load("res://texturas/%s.png" % q[1]))
	_chao_m.set_shader_parameter("faixas", Vector3(LINHAS[0], LINHAS[1], LINHAS[2]))
	_malha_do_chao(_chao_m, func(x: float, z: float) -> Color: return Color(1.0 - smoothstep(1.4, 3.0, absf(x - sin(z * 0.05) * 3.0)), 0, 0, 1))
	_montar_rede()
	_montar_pecas()
	_chama_m = Incendio.de("chama")
	_frente_m = Incendio.de("chama")
	_o_carro()
	_as_linhas()
	_a_lona()
	_o_vale()
	_criar_davi(seguro, 0)
	_o_mato()
	_a_frente()
	_ar_ = Incendio.no_ar(self)
	_a_tocha()
	for i in 2:
		var b := _novo("deinonychus", _em(Vector2(0, -60)), 1.0)
		b.desviar = desviar
		b.corpo = 0.4
		b.giro = 5.0
		b.visible = false
		bichos.append(b)
	for q: Array in [["triceratops", Vector2(-4, -86), 1.0], ["triceratops", Vector2(3.5, -90), 0.9], ["triceratops", Vector2(3.4, -74.5), 0.42], ["parasaurolophus", Vector2(-10, -78), 1.0], ["parasaurolophus", Vector2(-11, -86), 0.9]]:
		var v := _novo(q[0], _em(q[1]), q[2])
		v.desviar = desviar
		v.rotation.y = _rng.randf_range(2.2, 4.0)
		rebanho.append(v)
	_som = Kit.fonte(self, "ext_fogo_loop", -30)
	_som.play()
	Kit.fonte(self, "vento_loop", -12).play()
	_comecou()

# ---------- montagem ----------

func _o_carro() -> void:
	var g := l._grupo(CARRO, 0.35)
	var verm := Navio._lata(Color(0.62, 0.10, 0.07))
	var pre := l._cor(Color(0.035, 0.032, 0.03), 0.05, 0.95)
	l._bloco(g, Vector3(0, 1.0, 0), Vector3(2.2, 0.9, 5.4), verm)
	l._bloco(g, Vector3(0, 1.95, 1.7), Vector3(2.1, 1.1, 1.9), verm)
	l._bloco(g, Vector3(0, 2.05, 2.62), Vector3(1.8, 0.7, 0.06), l._cor(Color(0.05, 0.06, 0.07), 0, 0.1), false)
	l._roda(g, Vector3(0, 1.95, -0.9), 0.85, 2.9, Navio._lata(Color(0.60, 0.58, 0.52))).rotation.x = PI / 2
	for x: float in [-1.05, 1.05]:
		for z: float in [-1.7, 1.8]:
			l._roda(g, Vector3(x, 0.45, z), 0.46, 0.3, pre).rotation.z = PI / 2
	l._placa(g, tr("BRIGADA DE FOGO"), Vector3(1.12, 1.15, -0.6), 0.0034, Color(0.92, 0.88, 0.76), Vector3(0, PI / 2, 0))
	for k in 3:
		_obstaculo(CARRO.x + (k - 1) * 0.6, CARRO.y + (k - 1) * 1.8, 1.4)
	l._luz(g, Vector3(2.2, 2.2, -0.6), Color(1.0, 0.74, 0.44), 1.4, 7.0)
	var m := l._grupo(CARRO + Vector2(3.0, 0.4), 0.35)
	l._bloco(m, Vector3(0, 0.36, 0), Vector3(0.6, 0.72, 0.6), Sala.velho("madeira"))
	folha_ = _papel(m, Vector3(0, 0.76, 0), "Ler o plano da brigada", "Plano da brigada", ["“Queimada no vale. Vento do sul, capim seco. Água acabou às duas. Só resta uma coisa que o fogo respeita: chão que já queimou.”", "“Três linhas. Três pontas em cada uma. Acendam as três antes que ele chegue. A faixa queima, e ele morre de fome nela.”", "“Os de garra fogem do mesmo fogo e vêm para cima de nós. Não gostam da tocha, mas só recuam de quem olha para eles.”", "“No fundo do vale há um rebanho preso contra a pedra. Tem filhote. Se a terceira linha falhar, não sobra nenhum.”", "“A última ponta fica do lado de lá. Quem for acender leva uma lona. — Otávio, chefe da brigada”"], func() -> void:
		if Missoes.avancar(MISSAO, 1):
			davi._tocar(Kit.som("gelo_acende"), -4, 0.9)
			abrigar(Vector2(0, 74))
			_recomecar_frente()
			acertar()
			legenda.emit("O pinga-fogo da brigada ainda tem querosene. Atrás de você, o vale começou a arder.", 5.5))
	_placa_de_volta(INICIO + Vector2(3.4, 3.0), 0.0, "Segure para voltar à cabana", "CABANA")

func _linguas(de: float, ate: float, z: float, alto: float, passo_ := 0.9) -> Array:
	var r := []
	var x := de
	while x < ate:
		for f: float in [-0.7, 0.3]:
			var q := Vector2(x + _rng.randf_range(-0.4, 0.4), z + f + _rng.randf_range(-0.4, 0.4))
			r.append([Vector3(q.x, altura(q.x, q.y) - 0.15, q.y - z), _rng.randf_range(1.3, 2.4), _rng.randf_range(0.7, 1.3) * alto])
		x += passo_
	return r

func _as_linhas() -> void:
	for i in 3:
		var no := Node3D.new()
		no.position.z = LINHAS[i]
		add_child(no)
		var m := _chama_m.duplicate() as ShaderMaterial
		Incendio.chamas(no, _linguas(-31, 31, LINHAS[i], 2.6), m)
		var z := l._luz(l, Vector3(0, 2.4, LINHAS[i]), Color(1.0, 0.42, 0.13), 0.0, 24.0)
		faixas.append({"no": no, "mat": m, "forca": 0.0, "queimada": 0.0, "t": -1.0, "luz": z})
		var pt := []
		for k in 3:
			var q: Vector2 = PONTAS[i][k]
			var g := l._grupo(q, _rng.randf() * TAU)
			for f in 7:                               # um monte de capim cortado, amarrado no meio
				l._modelo(g, "capim", Vector3(cos(f * 0.9) * 0.10, 0, sin(f * 0.9) * 0.10), Vector3(0.22 * sin(f * 0.9), f * 1.3, -0.22 * cos(f * 0.9)), 1.5)
			l._roda(g, Vector3(0, 0.34, 0), 0.17, 0.05, l._cor(Color(0.45, 0.30, 0.12), 0.03, 1.0))
			l._bloco(g, Vector3(0.5, 0.9, 0), Vector3(0.05, 1.8, 0.05), Sala.velho("madeira"), false)
			l._bloco(g, Vector3(0.68, 1.62, 0), Vector3(0.34, 0.24, 0.02), l._cor(Color(1.0, 0.42, 0.05), 0.5, 0.9), false)
			var n := l._ponto(g, Vector3(0, 0.8, 0), "Segure para acender o capim", 1.1, 2.4)
			n.usado.connect(_acender.bind(i, k))
			var c := Node3D.new()
			c.position = _em(q)
			add_child(c)
			var cm := _chama_m.duplicate() as ShaderMaterial
			Incendio.chamas(c, [[Vector3(-0.4, -0.1, 0), 1.3, 1.5], [Vector3(0.4, -0.1, 0.2), 1.4, 1.9], [Vector3(0, -0.1, -0.3), 1.6, 2.2]], cm)
			c.visible = false
			pt.append({"ponto": n, "chama": c, "acesa": false})
		pontas.append(pt)

func _a_frente() -> void:
	_frente_no = Node3D.new()
	add_child(_frente_no)
	Incendio.chamas(_frente_no, _linguas(-28, 28, 10.0, 4.6, 0.8), _frente_m)
	for x: float in [-15.0, 0.0, 15.0]:
		_luzes.append(l._luz(_frente_no, Vector3(x, 3.0, 0), Color(1.0, 0.42, 0.13), 0.0, 24.0))
	# o que ja arde la atras, e a fumaca por cima
	var li := []
	for i in 46:
		li.append([_em(Vector2(_rng.randf_range(-64, 64), _rng.randf_range(112, 126)), -0.3), _rng.randf_range(5, 10), _rng.randf_range(6, 14)])
	Incendio.chamas(self, li, _chama_m)
	var fum := []
	for i in 30:
		var y := _rng.randf_range(10, 58)
		fum.append([Vector3(_rng.randf_range(-80, 80), y, _rng.randf_range(118, 150)), 20.0 + y * 0.5])
	var alto := Incendio.de("fumaca")
	alto.set_shader_parameter("cor", Color(0.075, 0.050, 0.043))
	alto.set_shader_parameter("brasa", Color(0.34, 0.11, 0.035))
	Incendio.rolos(_rng, self, fum, alto)

func _o_mato() -> void:
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var arv := {"arvore1": [], "arvore2": [], "arvore3": []}
	for i in 520:
		var q := Vector2(_rng.randf_range(-72, 72), _rng.randf_range(-126, 126))
		var d := _fora(q.x, q.y)
		if d < 1.0 or absf(q.y - INICIO.y) < 6 and absf(q.x) < 8:
			continue
		var e := _rng.randf_range(0.7, 1.25)
		arv[["arvore1", "arvore2", "arvore3"][_rng.randi() % 3]].append(_tr(q.x, q.y, e, 0.2, 0.05))
		if d < 7:
			_tronco_fisico(corpo, q.x, q.y, e)
	for a: String in arv:
		_espalhar(a, arv[a], 0.0, true, Color(0.62, 0.46, 0.34))
	# o capim vai em tiras: cada uma some quando o fogo passa por ela
	var z := 104.0
	while z > -96.0:
		var li := []
		for i in 300:
			var q := Vector2(_rng.randf_range(-29, 29), z - _rng.randf() * 4.0)
			if _fora(q.x, q.y) > 4.0 or absf(q.x - sin(q.y * 0.05) * 3.0) < 1.5 or limpos.any(func(c: Array) -> bool: return q.distance_to(c[0]) < c[1]):
				continue
			li.append(_tr(q.x, q.y, _rng.randf_range(0.6, 1.35), 0.03, 0.1))
		var n := _capim.size()
		_espalhar("capim", li, 62.0, false, Color(3.6, 2.5, 1.1))
		for k in range(n, _capim.size()):
			_capins.append([z - 2.0, _capim[k]])
		z -= 4.0
	var pe := []
	for i in 110:
		var q := Vector2(_rng.randf_range(-26, 26), _rng.randf_range(-94, 98))
		if _fora(q.x, q.y) < 3.0 and absf(q.x) > 4.0 and not PONTAS.any(func(p: Array) -> bool: return p.any(func(w: Vector2) -> bool: return w.distance_to(q) < 3.0)) and not limpos.any(func(c: Array) -> bool: return q.distance_to(c[0]) < c[1] + 1.0):
			pe.append(_tr(q.x, q.y, _rng.randf_range(0.2, 0.7), 0.1, 0.4))
	_espalhar("pedra1", pe, 0.0, true, Color(0.75, 0.62, 0.52))

func _saco(q: Vector2, giro: float) -> Node3D:
	var g := l._grupo(q, giro)
	var m := Incendio.de("lona")
	l._malha(g, _prisma(0.70, 0.46, 2.3), Vector3.ZERO, m)
	m.set_shader_parameter("clara", 1.0)
	l._luz(g, Vector3(0.6, 1.3, 0.3), Color(1.0, 0.62, 0.36), 0.7, 4.0)
	return g

## Uma tenda baixa: duas aguas e as pontas fechadas. O chao dela fica aberto.
func _prisma(meia_: float, alto: float, fundo: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	var volta_ := 10
	for i in n:
		for j in volta_:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := float(i + k.x) / n
				var a := PI * float(j + k.y) / volta_
				var fecha := pow(sin(PI * clampf(u, 0.0, 1.0)), 0.35)
				var amassa := 1.0 + 0.10 * sin(u * 31.0 + a * 5.0) + 0.06 * sin(u * 13.0 - a * 11.0)
				st.add_vertex(Vector3(cos(a) * meia_ * fecha * amassa, sin(a) * alto * fecha * amassa, (u - 0.5) * fundo))
	st.generate_normals()
	return st.commit()

func _a_lona() -> void:
	var g := l._grupo(LONA, 0.3)
	l._bloco(g, Vector3(0, 0.10, 0), Vector3(0.55, 0.16, 0.34), l._cor(Color(0.62, 0.64, 0.67), 0.05, 0.3), false)
	l._bloco(g, Vector3(0, 0.19, 0), Vector3(0.10, 0.02, 0.36), l._cor(Color(0.9, 0.35, 0.05), 0.4), false)
	lona = l._ponto(g, Vector3(0, 0.5, 0), "Segure para entrar debaixo da lona", 0.8, 2.6)
	lona.usado.connect(_cobrir)
	for q: Array in [[Vector2(-9.5, -31), 0.5, "“Edson” está escrito na lona. O fecho está preso por dentro."], [Vector2(9.0, -32), -0.8, "“Miro”. Ele chegou a entrar. Não chegou a fechar."]]:
		var s := _saco(q[0], q[1])
		var v := l._ponto(s, Vector3(0, 0.4, 0), "Ver a lona", 0.0, 2.4)
		v.usado.connect(func() -> void: legenda.emit(q[2], 4.5))
	_tenda = Node3D.new()
	add_child(_tenda)
	_tenda_m = Incendio.de("lona")
	l._malha(_tenda, _prisma(1.30, 1.55, 4.4), Vector3.ZERO, _tenda_m)
	_tenda_z = l._luz(_tenda, Vector3(0, 0.7, 0), Color(1.0, 0.40, 0.12), 0.0, 5.0)
	_tenda.visible = false

func _o_vale() -> void:
	var g := l._grupo(OTAVIO, -0.5)
	Restos.corpo(g, Vector3.ZERO, PI, "Bento", false, true)
	pagina = _papel(g, Vector3(0.75, 0.10, 0.2), "Ler a página de Otávio", "Página de Otávio", ["“A terceira linha pegou. O fogo parou nela. O rebanho está inteiro.”", "“Edson e Miro foram acender a última ponta. Eu disse: levem as lonas. Eu disse: vão, que eu espero.”", "“Um filhote dorme encostado em mim. Ele não sabe o preço. É melhor assim.”", "“Vou esperar mais um pouco. Eles sempre demoram.”"], func() -> void:
		if Missoes.avancar(MISSAO, 6):
			acertar()
			legenda.emit("Outro filhote dorme no mesmo lugar, anos depois.", 5.0))
	var t := l._grupo(FIM + Vector2(-7.5, 5.5), 0.5)
	fim_ = l._ponto(t, Vector3(0, 1.2, 0), "Segure para voltar à cabana", 1.2, 2.4)
	l._bloco(fim_, Vector3(0, -0.2, 0), Vector3(0.12, 2.2, 0.12), Sala.velho("madeira"))
	l._bloco(fim_, Vector3(0, 0.65, 0.08), Vector3(1.5, 0.4, 0.06), Sala.velho("madeira"), false)
	l._placa(fim_, tr("CABANA"), Vector3(0, 0.65, 0.12), 0.0034, Color(0.88, 0.84, 0.70))
	fim_.usado.connect(func() -> void:
		fim_.progresso = 0.0
		Missoes.avancar(MISSAO, 7)
		_sair())

func _a_tocha() -> void:
	_tocha = Node3D.new()
	_tocha.position = Vector3(0.36, -0.34, -0.72)
	_tocha.rotation = Vector3(-0.25, 0, -0.10)
	davi.cam.add_child(_tocha)
	var lata := Navio._lata(Color(0.62, 0.10, 0.07))
	l._roda(_tocha, Vector3(0, -0.14, 0), 0.075, 0.24, lata)
	l._roda(_tocha, Vector3(0, 0.06, 0), 0.014, 0.22, Sala.velho("metal"))
	l._bola(_tocha, Vector3(0, 0.18, 0), 0.028, l._cor(Color(1.0, 0.55, 0.15), 5.0))
	Incendio.chamas(_tocha, [[Vector3(0, 0.16, 0), 0.16, 0.26], [Vector3(0.01, 0.16, 0.01), 0.12, 0.20]], _chama_m)
	for m: Node in _tocha.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tocha_z = l._luz(davi, Vector3(0.3, 1.5, -0.6), Color(1.0, 0.56, 0.24), 0.0, 11.0)

# ---------- estado ----------

func linha() -> int:                                 # a que falta acender
	return clampi(passo() - 2, 0, 2)

func acesas(i: int) -> int:
	return pontas[i].filter(func(p: Dictionary) -> bool: return p.acesa).size()

func distancia_do_fogo() -> float:
	return frente - davi.global_position.z

## Onde o fogo comeca neste passo.
func _recomecar_frente() -> void:
	espera = 0.0
	match passo():
		2: frente = 108.0
		3:
			frente = LINHAS[0]
			espera = 7.0
		4:
			frente = LINHAS[1]
			espera = 7.0
		5: frente = -4.0
		_: frente = PASSOU

func repor() -> void:
	super()
	var p := passo()
	for i in 3:
		var ja := p > i + 2
		var f := faixas[i]
		f.forca = 0.0
		f.queimada = 1.0 if ja else 0.0
		f.t = -1.0
		for q: Dictionary in pontas[i]:
			q.acesa = ja
			q.chama.visible = false
	sob = -1.0
	_tenda.visible = false
	_quente = 0.0
	davi.controle = true
	davi.encolhido = false
	davi.ferramentas.ocupadas = p in [2, 3, 4]
	_recomecar_frente()
	_folga = 4.5
	for i in 2:
		var b := bichos[i]
		b._acao += 1
		b.ocupado = false
		b.parar()
		modos[i] = CERCA
		_tm[i] = 0.0
		_costas[i] = 0.0
		b.visible = p in [3, 4] and not Nivel.paz()
		b.solido(b.visible)
		b.colocar(_em(Vector2(-12 + 24 * i, clampf(davi.global_position.z - 32, -58, 90))), davi.global_position)
	acertar()
	_pintar()

func acertar() -> void:
	var p := passo()
	folha_.ativo = p == 1
	volta.ativo = p <= 1
	pagina.ativo = p == 6
	fim_.ativo = p == 7
	lona.ativo = p == 5 and sob < 0
	for i in 3:
		for k in 3:
			var q: Dictionary = pontas[i][k]
			q.ponto.ativo = p == i + 2 and not q.acesa and (i < 2 or k < 2 or acesas(2) == 2)

func alvo(id: String) -> Vector2:
	if id != MISSAO:
		return Vector2.INF
	var p := passo()
	match p:
		1: return CARRO + Vector2(3.0, 0.4)
		2, 3, 4:
			var melhor := Vector2.INF
			var aqui := Vector2(davi.global_position.x, davi.global_position.z)
			for k in 3:
				if pontas[p - 2][k].ponto.ativo and (melhor == Vector2.INF or aqui.distance_to(PONTAS[p - 2][k]) < aqui.distance_to(melhor)):
					melhor = PONTAS[p - 2][k]
			return melhor
		5: return LONA if sob < 0 else Vector2.INF
		6: return OTAVIO
		7: return FIM + Vector2(-7.5, 5.5)
	return Vector2.INF

func levando() -> Array:
	var p := passo()
	if p in [2, 3, 4]:
		return [tr("Pontas acesas: %d de 3") % acesas(p - 2), tr("Fogo na linha em %d m") % maxi(0, int(frente - LINHAS[p - 2]))]
	return [tr("O fogo está a %d m") % maxi(0, int(distancia_do_fogo()))] if p == 5 and sob < 0 else []

func folha() -> Dictionary:
	return {"area": Rect2(-40, -104, 80, 206), "mato": 100, "vias": [[INICIO, FIM]], "marcas": [["Carro da brigada", CARRO], ["Linha 1", Vector2(0, LINHAS[0])], ["Linha 2", Vector2(0, LINHAS[1])], ["Linha 3", Vector2(0, LINHAS[2])], ["Rebanho", FIM]], "saidas": [["A cabana", INICIO]]}

func em_perigo() -> bool:
	return passo() in [2, 3, 4, 5]

# ---------- o que acontece ----------

func _acender(i: int, k: int) -> void:
	var q: Dictionary = pontas[i][k]
	q.ponto.progresso = 0.0
	if passo() != i + 2 or q.acesa:
		return
	q.acesa = true
	q.chama.visible = true
	davi._tocar(Kit.som("gelo_acende"), 0, 0.85)
	acertar()
	if acesas(i) < 3:
		if i == 2 and acesas(2) == 2:
			legenda.emit("Falta a ponta do lado de lá. Foi essa que eles foram acender.", 5.0)
		return
	faixas[i].t = 0.0
	davi._tocar(Kit.som("ext_vapor"), 2, 0.6)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.5)
	Missoes.avancar(MISSAO, i + 2)
	match i:
		0:
			abrigar(Vector2(0, 22))
			legenda.emit("A linha pegou. O fogo vai morrer nela.", 4.0)
			_depois(8.0, func() -> void:
				_entram()
				legenda.emit("O vento levou brasas por cima da linha. E alguma coisa assobiou no capim.", 5.0))
		1:
			abrigar(Vector2(0, -16))
			legenda.emit("A segunda também. Falta uma.", 3.5)
		2:
			seguro = LONA + Vector2(0.8, 1.6)
			guardar()
			_expulsar()
			frente = minf(frente, 4.0)
			espera = 0.0
			legenda.emit("A linha fechou, e você ficou do lado de cá. A lona! Entre debaixo da lona!", 5.0)
	acertar()

func _depois(s: float, faz: Callable) -> void:
	var esta := _cena
	await _esperar(s)
	if esta == _cena and is_inside_tree() and not davi.morto:
		faz.call()

func _entram() -> void:
	if Nivel.paz() or passo() != 3 or bichos[0].visible:
		return
	for i in 2:
		var b := bichos[i]
		b.visible = true
		b.solido(true)
		b.colocar(_em(Vector2(-16 + 32 * i, clampf(davi.global_position.z - 30, -56, 60))), davi.global_position)
		modos[i] = CERCA
	bichos[0].falar("assobio", 10)
	_folga = 3.5

func _expulsar() -> void:
	for i in 2:
		var b := bichos[i]
		b._acao += 1
		b.ocupado = false
		modos[i] = FOGE
		_tm[i] = -60.0
		b.ir(_em(Vector2(-30 + 60 * i, davi.global_position.z)), 6.5)
		b.falar("assobio", 6)

func _cobrir() -> void:
	lona.progresso = 0.0
	if passo() != 5 or sob >= 0:
		return
	sob = 0.0
	acertar()
	davi.controle = false
	davi.velocity = Vector3.ZERO
	davi.encolhido = true
	_tenda.position = _em(LONA)
	_tenda.rotation.y = 0.0
	_tenda.visible = true
	davi.global_position = _em(LONA, 0.02)
	davi.reset_physics_interpolation()
	davi.cam.primeira = true
	davi.cam.yaw = -PI / 2
	davi.cam.pitch = 0.10
	for b in bichos:
		b.visible = false
		b.solido(false)
	frente = minf(frente, LONA.y + 9.0)
	davi._tocar(Kit.som("pagina"), 2, 0.7)
	cinema.emit(true)
	legenda.emit("Rosto no chão. Não solte a lona.", 3.5)

func _debaixo(dt: float) -> void:
	var antes := sob
	sob += dt
	frente -= dt * 0.6                                 # o resto quem anda e o quadro
	var k := smoothstep(2.0, 5.0, sob) * (1.0 - smoothstep(10.5, 14.0, sob))
	_tenda_m.set_shader_parameter("fogo", k * 1.25)
	_tenda_z.light_energy = k * (0.7 + 0.2 * sin(_t * 19.0) + 0.12 * sin(_t * 7.0))
	_tenda.rotation.z = 0.035 * k * sin(_t * 23.0)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.42 * k)
	var v := -1.0
	for q: float in [3.2, 4.3, 8.0]:
		if sob > q and sob < q + 0.85:
			v = (sob - q) / 0.85
		if antes < q and sob >= q:
			davi._tocar(Kit.som("assobio" if q < 5 else "bufo"), 4, 1.0)
	_tenda_m.set_shader_parameter("vulto", v)
	if antes < 6.0 and sob >= 6.0:
		davi._tocar(Kit.som("ext_tosse"), -4, 1.0)
		legenda.emit("O fogo está em cima de você.", 3.0)
	if antes < 11.0 and sob >= 11.0:
		legenda.emit("Alguém bate na lona, do lado de fora. Três vezes. Depois para.", 4.5)
		for q in 3:
			_depois(q * 0.55, func() -> void: davi._tocar(Kit.som("pedra_bate"), -2, 0.6))
	if sob < 16.5:
		return
	sob = -1.0
	frente = PASSOU
	_forca = 0.0
	_tenda.visible = false
	_tenda_z.light_energy = 0.0
	davi.controle = true
	davi.encolhido = false
	cinema.emit(false)
	Missoes.avancar(MISSAO, 5)
	abrigar(LONA + Vector2(0.4, -1.4))
	davi.ferramentas.ocupadas = false
	acertar()
	legenda.emit("Chão preto. Mais duas lonas ao lado da sua. Nenhuma se mexe.", 5.5)

# ---------- os de garra ----------

func _rondar(dt: float, p: Vector3) -> void:
	_folga -= dt
	for i in 2:
		var b := bichos[i]
		if not b.visible:
			continue
		_tm[i] += dt
		var visto := davi.encara(b.global_position + Vector3.UP * 0.8, 0.55)
		_costas[i] = 0.0 if visto else _costas[i] + dt
		match modos[i]:
			CERCA:
				if b.ocupado:
					continue
				# procura as costas dele, na beira da luz da tocha
				var tras := atan2(davi.cam.global_basis.z.z, davi.cam.global_basis.z.x) + (0.55 if i == 0 else -0.55)
				_ang[i] = rotate_toward(_ang[i], tras, dt * 0.75)
				var raio := 8.5 if not visto else 11.0
				var q := Vector2(p.x, p.z) + Vector2.from_angle(_ang[i]) * raio
				q.y = minf(q.y, frente - 4.0)
				var a := _em(Vector2(clampf(q.x, -LARGO + 1, LARGO - 1), clampf(q.y, -60, 98)))
				if b.distancia(a) > 1.2:
					b.ir(a, clampf(b.distancia(a) * 0.9, 1.6, 6.2))
				if _folga <= 0 and _costas[i] > 2.0 and b.distancia(p) < 12.5 and modos[1 - i] == CERCA:
					modos[i] = AVISO
					_tm[i] = 0.0
					_folga = 8.5 / Nivel.sente()
					b.parar()
					b.agir("Alerta", "assobio", 13)
					_dizer("assobio", "Assobio atrás de você. Vire a tocha para ele!", 3.5)
			AVISO:
				b.rotation.y = rotate_toward(b.rotation.y, atan2(-(p.x - b.global_position.x), -(p.z - b.global_position.z)), dt * 6.0)
				if visto and _tm[i] > 0.15:
					eventos["encarou"] = eventos.get("encarou", 0) + 1
					_recuar(i, p)
				elif _tm[i] > 1.5:
					b._acao += 1
					b.ocupado = false
					modos[i] = BOTE
					_tm[i] = 0.0
			BOTE:
				b.ir(p, 7.4 * Nivel.rapidez())
				if visto and b.distancia(p) > 2.6:
					_recuar(i, p)
				elif b.distancia(p) < 1.7:
					davi.ferir(Nivel.dano(1), b.global_position, REGRA_D)
					_recuar(i, p)
				elif _tm[i] > 4.0:
					_recuar(i, p)
			FOGE:
				if _tm[i] > 3.2:
					modos[i] = CERCA

func _recuar(i: int, p: Vector3) -> void:
	var b := bichos[i]
	b._acao += 1
	b.ocupado = false
	modos[i] = FOGE
	_tm[i] = 0.0
	_costas[i] = 0.0
	var fora := ((b.global_position - p) * Vector3(1, 0, 1)).normalized()
	var a := b.global_position + fora * 11.0
	b.ir(_em(Vector2(clampf(a.x, -LARGO, LARGO), minf(a.z, frente - 4.0))), 6.4)
	b.falar("rosnado", 2)

# ---------- o fogo ----------

func _subir(dt: float, p: Vector3) -> void:
	var ps := passo()
	for i in 3:
		var f := faixas[i]
		if f.t < 0:
			continue
		f.t += dt
		f.forca = smoothstep(1.2, 4.0, f.t) * (1.0 - smoothstep(7.5, 11.0, f.t))      # da tempo de sair de cima dela
		f.queimada = smoothstep(3.5, 7.0, f.t)
		if f.t > 11.5:
			f.t = -1.0
			for q: Dictionary in pontas[i]:
				q.chama.visible = false
	if frente >= PASSOU:
		return
	if espera > 0:
		espera -= dt
		return
	if sob < 0:
		if ps in [3, 4] and frente > LINHAS[ps - 3]:      # corre ate a linha acesa e morre nela; depois as brasas saltam
			frente = maxf(LINHAS[ps - 3], frente - 6.0 * dt)
			if frente <= LINHAS[ps - 3]:
				espera = 9.0
			return
		frente -= VEL[clampi(ps, 0, 5)] * dt * lerpf(1.0, Nivel.sente(), 0.5)
	if ps in [2, 3, 4] and frente <= LINHAS[ps - 2] + 0.5:
		legenda.emit("O fogo passou pela linha antes de você. Do outro lado, o rebanho começou a gritar.", 5.0)
		eventos["passou"] = eventos.get("passou", 0) + 1
		frente = PASSOU
		_depois(3.0, renascer)
		return
	if ps == 5 and sob < 0 and frente < p.z + 1.4:
		davi.ferir(3, Vector3(p.x, p.y, frente + 2), REGRA_L)

func _queimar(dt: float, p: Vector3) -> void:
	var onde := INF
	if frente < PASSOU and espera <= 0 and absf(p.z - frente) < 1.8:
		onde = frente
	for i in 3:
		if faixas[i].forca > 0.4 and absf(p.z - LINHAS[i]) < 1.7:
			onde = LINHAS[i]
	_quente = _quente + dt if onde < INF else maxf(0.0, _quente - dt * 2.0)
	if _quente < 0.45 or davi.morto:
		return
	_quente = 0.0
	davi.ferir(Nivel.dano(1), Vector3(p.x, p.y, onde), REGRA_F)

func _pintar() -> void:
	_chao_m.set_shader_parameter("queimou", frente if frente < PASSOU else ([-36.0, -4.0, 34.0, 110.0][3 - clampi(passo() - 2, 0, 3)] if passo() > 2 else 110.0))
	_chao_m.set_shader_parameter("queimadas", Vector3(faixas[0].queimada, faixas[1].queimada, faixas[2].queimada))
	var ate: float = frente if frente < PASSOU else (LINHAS[2] if passo() > 5 else PASSOU)
	for c: Array in _capins:
		var foi: bool = c[0] > ate - 1.0
		for i in 3:
			foi = foi or faixas[i].queimada > 0.35 and absf(c[0] - LINHAS[i]) < 4.0
		c[1].visible = not foi

func _process(dt: float) -> void:
	var quer := 0.0 if frente >= PASSOU else 0.45 if espera > 0 else 1.0
	_forca = move_toward(_forca, quer, dt * 0.5)
	_frente_no.visible = _forca > 0.02 and not (sob >= 0 and absf(frente - LONA.y) < 5.0)      # as chamas nao atravessam a lona
	_frente_no.position.z = minf(frente, 130.0)
	_frente_m.set_shader_parameter("forca", _forca)
	for i in 3:
		_luzes[i].light_energy = _forca * (3.6 + 0.6 * sin(_t * 9.0 + i * 2.0) + 0.5 * sin(_t * 23.0 + i))
		var f := faixas[i]
		f.no.visible = f.forca > 0.02
		(f.mat as ShaderMaterial).set_shader_parameter("forca", f.forca)
		f.luz.light_energy = f.forca * 4.5
	var p := davi.global_position
	_ar_[0].visible = sob < 0
	_ar_[1].visible = sob < 0
	_ar_[0].global_position = p + Vector3.UP * 3.0
	_ar_[1].global_position = p + Vector3.UP * 5.0
	var com := passo() in [2, 3, 4] and not davi.morto
	_tocha.visible = com and not davi.cam._visivel
	_tocha_z.light_energy = (1.9 + 0.3 * sin(_t * 13.0) + 0.2 * sin(_t * 31.0)) if com else 0.0
	var perto := clampf(1.0 - absf(minf(frente, 300.0) - p.z) / 60.0, 0.0, 1.0)
	_som.volume_db = lerpf(_som.volume_db, 2.0 if sob > 2.5 else lerpf(-24.0, -3.0, perto), 1.0 - exp(-2.0 * dt))
	_pintar()

func _pastar(dt: float) -> void:
	for i in rebanho.size():
		var b := rebanho[i]
		if i == 2:                                    # o filhote dorme ao lado de Otavio
			if b.anim.has_animation("Baixar") and b.anim.current_animation != "Baixar" and not b.ocupado:
				b.agir("Baixar")
			continue
		if not b.ocupado and _rng.randf() < dt * 0.10:
			b.agir("Alerta" if passo() < 6 and b.anim.has_animation("Alerta") else "Baixar")

func _physics_process(dt: float) -> void:
	_t += dt
	_pastar(dt)
	if davi.morto:
		return
	var p := davi.global_position
	_subir(dt, p)
	if sob >= 0:
		_debaixo(dt)
		return
	_queimar(dt, p)
	if passo() in [3, 4]:
		_rondar(dt, p)
	var c: bool = modos[0] in [AVISO, BOTE] and bichos[0].visible or modos[1] in [AVISO, BOTE] and bichos[1].visible or passo() == 5
	_bate -= dt
	if c and _bate <= 0:
		_bate = 0.6
		_coracao.volume_db = -8
		_coracao.play()

# ---------- na cabana de Lia ----------

static func montar(c: Regiao) -> void:
	var l_: Lugares = c.l
	var g := l_._grupo(ONDE, 0.7)
	l_._bloco(g, Vector3(0, 0.30, 0), Vector3(0.55, 0.60, 0.45), Sala.velho("madeira"))
	l_._bloco(g, Vector3(0, 0.75, 0), Vector3(0.42, 0.28, 0.20), Navio._lata(Color(0.62, 0.10, 0.07)))
	l_._bloco(g, Vector3(0.16, 1.15, -0.04), Vector3(0.012, 0.6, 0.012), Sala.velho("metal"), false)
	l_._bola(g, Vector3(-0.13, 0.82, 0.11), 0.016, l_._cor(Color(1, 0.12, 0.05), 6.0))
	if Missoes.feita(MISSAO):
		return
	var e := l_._ponto(g, Vector3(0, 0.95, 0.1), "Segure para atender a brigada", 1.0, 2.6)
	e.usado.connect(func() -> void:
		e.progresso = 0.0
		if c.em_perigo() or c.eventos.has("vai"):
			return
		c.eventos["vai"] = 38
		Missoes.achar(MISSAO)
		c.abrigar(ONDE + Vector2(1.6, 1.2))
		c.terminou.emit())

static func chamar(c: Regiao) -> void:
	Missoes.achar(MISSAO)
	c.legenda.emit("[rádio] — Aqui é a brigada. O fogo voltou a subir o vale. Quem ouvir isto na cabana, não traga água. Traga fogo.", 6.5)
