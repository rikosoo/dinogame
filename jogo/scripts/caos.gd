class_name Caos
extends Node3D
## O que sobrou do dia em que tudo parou: lixo, papeis, sangue, desenhos de crianca, recados na parede, corpos e
## carcacas, com coisas para pegar no meio. Enche as ruas da cidade, as lojas, o cinema e a estrada.

const SORTE := ["pedra", "pedra", "pedra", "sinalizador", "curativo"]
const PAPEL := [Color(0.62, 0.58, 0.47), Color(0.50, 0.47, 0.40), Color(0.66, 0.63, 0.56)]

static var vazio := false                        # as fotografias antigas sao de antes do caos
var c: Passagem
var b                                            # a mesma cena, para o que so ela tem
var l: Lugares
var buscas: Array[Ponto] = []
var bichos: Array[Vulto] = []                    # os que se assustam: compsognathus nas carcacas
var ronda: Cacador                               # o Dilofossauro da travessa
var filme: Ponto
var _r := RandomNumberGenerator.new()
var _vez := -1
var _t_filme := 0.0
var _feixe: SpotLight3D
var _tela: StandardMaterial3D
var _projetor: AudioStreamPlayer3D
var _eco := 0.0

static func criar(cena: Passagem) -> Caos:
	var n := Caos.new()
	n.c = cena
	n.b = cena
	n.l = cena.l
	n._r.seed = 300 + cena.numero
	cena.add_child(n)
	return n

func _em(p: Vector2, y := 0.0) -> Vector3:
	return c._em(p, y)

# ---------- pecas ----------

## Revirar algo: da uma coisa so, e volta a ter depois de morrer.
func busca(p: Vector3, texto: String, da := "", quantos := 1, diz := "") -> Ponto:
	var n := l._ponto(l, p, texto, 0.7, 2.0)
	n.cede = true
	var q: String = da if da != "" else SORTE[_r.randi() % SORTE.size()]
	var qt := quantos if q != "pedra" else maxi(quantos, 2)
	n.usado.connect(func() -> void:
		n.ativo = false
		n.progresso = 0.0
		var cabe := Mochila.cabe(q)
		if cabe:
			Mochila.por(q, qt)
		c.davi._tocar(Kit.som("item" if cabe else "clique"), -8, 1.0)
		var t := tr("Você achou: %s") % tr(Mochila.NOMES[q]) + (" x%d" % qt if qt > 1 else "") if cabe else tr("Não cabe mais: %s") % tr(Mochila.NOMES[q])
		c.legenda.emit((tr(diz) + "\n" if diz != "" else "") + t, 5.0 if diz != "" else 2.5))
	buscas.append(n)
	return n

func lixeira(p: Vector2, tombada := false) -> void:
	var g := l._grupo(p, _r.randf() * TAU)
	var lata := Sala.velho("metal").duplicate() as ShaderMaterial
	lata.set_shader_parameter("cor", [Color(0.30, 0.38, 0.30), Color(0.40, 0.40, 0.42), Color(0.42, 0.26, 0.16)][_r.randi() % 3])
	var corpo := Node3D.new()
	g.add_child(corpo)
	if tombada:
		corpo.position = Vector3(0, 0.30, 0)
		corpo.rotation.x = PI / 2 - 0.05
	else:
		corpo.position.y = 0.45
	l._roda(corpo, Vector3.ZERO, 0.27, 0.88, lata, 0.31)
	for y: float in [-0.25, 0.1, 0.42]:
		l._roda(corpo, Vector3(0, y, 0), 0.315, 0.03, lata)
	l._roda(corpo, Vector3(0, 0.445, 0), 0.27, 0.01, l._cor(Color(0.02, 0.02, 0.02), 0, 1.0))
	l._roda(g, Vector3(0.62, 0.05, 0.2), 0.33, 0.04, lata).rotation.x = 0.1      # a tampa
	for k in 9:
		var a := _r.randf() * TAU
		var d := _r.randf_range(0.45, 1.3)
		var q := Vector3(cos(a) * d, 0.05, sin(a) * d) if not tombada else Vector3(_r.randf_range(-0.6, 0.6), 0.05, _r.randf_range(0.5, 1.7))
		if k % 3 == 0:
			l._roda(g, q, 0.045, 0.13, l._cor([Color(0.46, 0.14, 0.09), Color(0.20, 0.32, 0.24)][k % 2], 0, 0.4)).rotation = Vector3(PI / 2, a, 0)
		else:
			l._bloco(g, q, Vector3(0.22, 0.02 + 0.08 * (k % 2), 0.17), l._cor(PAPEL[k % 3], 0, 1.0), false, Vector3(_r.randf_range(-0.2, 0.2), a, 0.1))
	c._obstaculo(p.x, p.y, 0.35)
	var h := g.global_position
	busca(h + Vector3(0, 0.7, 0), "Segure para revirar o lixo")

func papeis(p: Vector2, n := 14, raio := 2.4, chao := 0.0) -> void:
	for k in n:
		var q := p + Vector2.from_angle(_r.randf() * TAU) * raio * sqrt(_r.randf())
		var m := l._bloco(l, _em(q, 0.045 + chao + 0.004 * (k % 4)), Vector3(0.21, 0.004, 0.29), l._cor(PAPEL[k % 3], 0, 1.0), false, Vector3(_r.randf_range(-0.08, 0.08), _r.randf() * TAU, _r.randf_range(-0.08, 0.08)))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pedras(lista: Array) -> void:
	for q: Vector2 in lista:
		var n := Pegavel.criar(c, "pedra", _em(q, 0.04), Vector3(0, _r.randf() * TAU, 0))
		n.set_meta("extra", true)

## Uma pedra a cada passo da rua, ora de um lado, ora do outro.
func pedras_na_rua(a: Vector2, b: Vector2, meia: float, passo := 13.0) -> void:
	var lado := (b - a).normalized().orthogonal()
	var t := []
	var s := passo * 0.5
	var k := 0
	while s < a.distance_to(b):
		t.append(a.move_toward(b, s) + lado * (meia if k % 2 else -meia) * _r.randf_range(0.6, 1.0))
		s += passo
		k += 1
	pedras(t)

## Recado na parede, em vermelho, com o escorrido. giro: para onde a parede olha.
func recado(t: String, p: Vector3, giro: float, tam := 0.006) -> void:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = giro
	l.add_child(g)
	l._placa(g, tr(t), Vector3(0, 0, 0.03), tam, Color(0.46, 0.03, 0.02), Vector3(0, 0, _r.randf_range(-0.04, 0.04)))
	var larg := ThemeDB.fallback_font.get_string_size(tr(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x * tam
	for k in 6:
		var alto := _r.randf_range(0.12, 0.55)
		l._bloco(g, Vector3(_r.randf_range(-larg / 2, larg / 2), -36 * tam * 0.6 - alto / 2, 0.022), Vector3(0.018, alto, 0.004), l._cor(Color(0.36, 0.03, 0.02), 0, 0.5), false)

const DESENHOS := {
	"desenho_onibus": ["Turma do 2º ano", "“A gente foi no ônibus. Ele correu atrás até a ponte.”"],
	"desenho_janela": ["Ele olha", "“Toda noite ele vem ver se eu dormi. Eu finjo que sim.”"],
	"desenho_familia": ["Minha família", "“O papai foi pegar o carro. A mamãe disse para eu não desenhar mais ele.”"],
	"desenho_escuta": ["Psiu", "“Regra da professora: quando ele levanta a cabeça, ninguém respira.”"],
	"desenho_radio": ["A moça do rádio", "“Ela sabe o meu nome. A voz é da vovó, mas a vovó morreu.”"],
	"desenho_mapa": ["Onde ele passa", "“Azul é a minha casa. O X é onde ele dorme. Não vai no X.”"],
	"desenho_sino": ["O sino", "“O sino toca sozinho. Eles vão ver quem é. Aí a gente anda.”\nNino, 7 anos"],
	"desenho_frio": ["A porta grande", "“A profe disse: a porta grande só abre por fora.”\nNino, 7 anos"],
	"desenho_apito": ["O apito", "“Se eu ouvir o apito longe, eu corro para o outro lado.”\nNino, 7 anos"],
	"muro_rex": ["Na parede, a carvão", ""], "muro_olhos": ["Na parede, a carvão", ""], "muro_maos": ["Na parede, com as mãos", ""], "muro_fila": ["Na parede, a carvão", ""],
}

## Um desenho para ver de perto. "desenho_..." e papel pregado; "muro_..." foi feito na propria parede.
func desenho(p: Vector3, giro: float, qual: String) -> Ponto:
	return Caos.pregar(l, c, p, giro, qual, _r.randf_range(-0.07, 0.07))

static func pregar(l_: Lugares, cena: Node3D, p: Vector3, giro: float, qual: String, torto := 0.0) -> Ponto:
	var muro := qual.begins_with("muro")
	var g := Node3D.new()
	g.position = p
	g.rotation = Vector3(0, giro, 0.0 if muro else torto)
	l_.add_child(g)
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 1.8) if muro else Vector2(0.72, 0.555)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://texturas/%s.png" % qual)
	m.roughness = 1.0
	if muro:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	else:
		m.emission_enabled = true                        # o papel aparece um pouco no escuro
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.06
	l_._malha(g, q, Vector3(0, 0, 0.02), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := l_._ponto(l_, p + Basis(Vector3.UP, giro) * Vector3(0, -0.2, 0.25), "Ver o desenho na parede" if muro else "Ver o desenho", 0.0, 2.6 if muro else 2.0)
	n.cede = true
	var o := {"tipo": "muro" if muro else "desenho", "titulo": DESENHOS[qual][0], "tex": qual, "verso": DESENHOS[qual][1]}
	n.usado.connect(func() -> void:
		if not cena.mostrar(o) and o.verso != "":
			cena.legenda.emit(o.verso, 5.0))
	return n

## Uma fotografia antiga, em pe contra algo ou caida no chao. Da para aproximar e ver o verso.
static func foto(l_: Lugares, cena: Node3D, p: Vector3, giro: Vector3, tex: String, titulo: String, verso: String) -> Ponto:
	var g := Node3D.new()
	g.position = p
	g.rotation = giro
	l_.add_child(g)
	l_._bloco(g, Vector3.ZERO, Vector3(0.40, 0.29, 0.006), l_._cor(Color(0.80, 0.76, 0.66), 0.10, 0.6), false)
	var q := QuadMesh.new()
	q.size = Vector2(0.36, 0.25)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://texturas/%s.jpg" % tex)
	m.roughness = 0.5
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = 0.08
	l_._malha(g, q, Vector3(0, 0, 0.006), m)
	var n := l_._ponto(l_, p + Vector3(0, 0.12, 0), "Ver a fotografia", 0.0, 2.2)
	n.cede = true
	n.usado.connect(func() -> void:
		if not cena.mostrar({"tipo": "foto", "titulo": titulo, "tex": tex, "verso": verso}):
			cena.legenda.emit(verso, 6.0))
	return n

## Folhas escritas: um caderno, uma prancheta, um bilhete.
static func registro(l_: Lugares, cena: Node3D, p: Vector3, titulo: String, folhas: Array) -> Ponto:
	var n := l_._ponto(l_, p + Vector3(0, 0.15, 0), "Ler o registro", 0.0, 2.2)
	n.cede = true
	l_._bloco(n, Vector3(0, -0.13, 0), Vector3(0.25, 0.022, 0.33), l_._cor(Color(0.34, 0.12, 0.08), 0, 0.8), false, Vector3(0, 0.4, 0))
	l_._bloco(n, Vector3(0, -0.115, 0), Vector3(0.22, 0.012, 0.30), l_._cor(Color(0.80, 0.75, 0.62), 0.10, 0.9), false, Vector3(0, 0.44, 0))
	n.usado.connect(func() -> void:
		cena.davi._tocar(Kit.som("pagina"), -6, 1.0)
		if not cena.ler(titulo, folhas):
			cena.legenda.emit(folhas[0], 7.0))
	return n

func corpo(p: Vector2, giro: float, quem := "Bento", sentado := false, da := "curativo", diz := "") -> void:
	Restos.corpo(l, _em(p), giro, quem, _r.randf() < 0.5, sentado)
	if da != "":
		busca(_em(p, 0.6), "Segure para revistar", da, 1, diz)

## Um bicho morto, deitado, com o chao em volta manchado, moscas e os pequenos comendo.
func carcaca(p: Vector2, giro: float, especie: String, esc: float, pequenos := 3) -> void:
	var g := l._grupo(p, giro)
	var m := Kit.modelo(especie)
	m.scale = Vector3.ONE * esc
	m.rotation = Vector3(0, PI, 1.42)
	m.position.y = (0.72 if especie == "parasaurolophus" else 0.85) * esc
	g.add_child(m)
	var a: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	a.play("Morto")
	a.seek(0.1, true)
	a.pause()
	for d: Array in [[Vector3(0.4, 0, 0.6), 5.0], [Vector3(-1.8, 0, -1.0), 3.2], [Vector3(2.4, 0, 2.2), 2.2]]:
		Restos.sangue(g, d[0], d[1] * esc, d[1] * 2.0)
	l._luz(g, Vector3(0, 3.2, 1.2), Color(0.72, 0.84, 0.95), 0.9, 7.0)
	var som := Kit.fonte3d(g, 16, 2.0)
	som.stream = Kit.som("moscas_loop")
	som.volume_db = -8
	som.play()
	c._obstaculo(p.x, p.y, 1.4 * esc)
	for k in pequenos:
		var q := p + Vector2.from_angle(giro + 0.8 + k * TAU / 3) * 2.0 * esc
		var v: Vulto = c._novo("compsognathus", _em(q), _r.randf_range(0.9, 1.15))
		v.desviar = c.desviar
		v.corpo = 0.16
		v.giro = 7.0
		v.colocar(_em(q), _em(p))
		v.set_meta("casa", q)
		v.set_meta("come", p)
		v.set_meta("foge", 0.0)
		v.set_meta("espera", _r.randf() * 2.0)
		bichos.append(v)

## Barreira de sacos de areia e tabuas pintadas.
func barreira(p: Vector2, giro: float, larg := 5.0) -> void:
	var g := l._grupo(p, giro)
	var saco := l._cor(Color(0.36, 0.31, 0.21), 0, 1.0)
	for y in 3:
		for k in int(larg / 0.62) - y:
			var b := l._bola(g, Vector3(-larg / 2 + 0.31 * (y + 1) + k * 0.62, 0.15 + y * 0.24, 0.05 * sin(k * 2.0 + y)), 0.33, saco, 0.75)
			b.scale = Vector3(1.05, 0.62, 0.7)
	var corpo_ := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(larg, 1.0, 0.6)
	f.shape = s
	corpo_.position.y = 0.45
	corpo_.add_child(f)
	g.add_child(corpo_)
	for k in int(larg):
		var q := g.transform * Vector3(-larg / 2 + 0.5 + k, 0, 0)
		c._obstaculo(q.x, q.z, 0.5)
	for k in 2:
		l._bloco(g, Vector3(-0.9 + k * 1.8, 1.05, 0.30), Vector3(1.5, 0.22, 0.05), Sala.velho("amarelo"), false, Vector3(0, 0, 0.08 * (1 - 2 * k)))

func mala(p: Vector2, giro: float, cor: Color) -> void:
	var g := l._grupo(p, giro)
	l._bloco(g, Vector3(0, 0.10, 0), Vector3(0.72, 0.18, 0.48), l._cor(cor, 0, 0.8), false)
	l._bloco(g, Vector3(0, 0.30, -0.27), Vector3(0.72, 0.46, 0.06), l._cor(cor * 0.8, 0, 0.8), false, Vector3(-0.35, 0, 0))
	for k in 5:
		l._bloco(g, Vector3(-0.3 + k * 0.2, 0.21, 0.05 * sin(k * 3.0) + 0.1), Vector3(0.26, 0.05, 0.30), l._cor([Color(0.40, 0.16, 0.14), Color(0.20, 0.26, 0.36), Color(0.52, 0.48, 0.40)][k % 3], 0, 1.0), false, Vector3(0, k, 0))
	busca(_em(p, 0.5), "Segure para revistar a mala")

# ---------- as cenas ----------

## Uma mesa improvisada para o que foi deixado ali.
static func caixote(l_: Lugares, p: Vector3, giro := 0.3) -> void:
	l_._bloco(l_, p + Vector3(0, 0.31, 0), Vector3(0.75, 0.62, 0.55), Sala.velho("madeira"), true, Vector3(0, giro, 0))

func sirene() -> void:
	pedras_na_rua(Vector2(0, 56), Vector2(0, 8), 4.4, 11.0)
	pedras_na_rua(Vector2(-32, 46), Vector2(-32, -40), 3.6, 13.0)
	pedras_na_rua(Vector2(32, 46), Vector2(32, -40), 3.6, 13.0)
	pedras_na_rua(Vector2(-24, 4), Vector2(24, 4), 3.2, 12.0)
	for q: Vector2 in [Vector2(5.4, 56), Vector2(-27.4, 34), Vector2(27.4, 30), Vector2(-27.4, -26), Vector2(27.4, -24)]:
		lixeira(q, q.y < 0)
	for q: Vector2 in [Vector2(0, 52), Vector2(-31, 18), Vector2(30, -8), Vector2(0, -47)]:
		papeis(q, 12, 3.0)
	desenho(Vector3(11.84, 1.75, -57.0), -PI / 2, "muro_fila")
	caixote(l, _em(Vector2(-5.2, -67.6)))
	registro(l, c, _em(Vector2(-5.2, -67.6), 0.64), "Livro dos bombeiros", ["“Ocorrência 41: tocamos a sirene para juntar o povo na praça.”", "“Ocorrência 42: ele chegou antes do povo.”", "“Ocorrência 43: agora tocamos para ele não ouvir a gente sair. Alguém fica para segurar a alavanca. Sou eu.”"])

func pantano() -> void:
	desenho(Vector3(-5.0, 2.1, 77.06), PI, "muro_olhos")
	papeis(Vector2(3.4, 66), 8, 1.6)
	caixote(l, _em(Vector2(11.4, -17.0)))
	registro(l, c, _em(Vector2(11.4, -17.0), 0.64), "Caderno da bomba", ["“Se a bomba parar, a água sobe e ele chega até a estrada.”", "“Contei as ondas: ele só vira quando a água se mexe. Parado, eu sou uma pedra.”", "“O Dário parou para coçar o pé.”"])

func submerso() -> void:
	desenho(Vector3(-7.84, 2.0, 27.4), PI / 2, "muro_maos")
	caixote(l, Vector3(5.6, 0.3, 28.6), 0.1)
	registro(l, c, Vector3(5.6, 0.94, 28.6), "Ficha do tanque", ["“Dia 1. O filhote cabe na banheira. Os alunos deram o nome de Anzol.”", "“Dia 200. Anzol responde à voz da doutora Lia. Só à dela.”", "“Dia 611. Ele quebrou o vidro pelo lado de dentro. Não foi força. Ele esperou a troca de turno.”"])

## A aldeia ainda tem criancas: um mural perto do fogo, e as regras de quem sobreviveu.
static func mural(l_: Lugares, cena: Node3D, p: Vector3, giro: float) -> void:
	var g := Node3D.new()
	g.position = p
	g.rotation.y = giro
	l_.add_child(g)
	var mad := Sala.velho("madeira")
	for x: float in [-1.35, 1.35]:
		l_._bloco(g, Vector3(x, 0.95, -0.06), Vector3(0.10, 2.1, 0.10), mad)
	l_._bloco(g, Vector3(0, 1.45, -0.04), Vector3(2.7, 1.0, 0.05), mad)
	var i := 0
	for q: String in ["desenho_janela", "desenho_radio", "desenho_mapa"]:
		Caos.pregar(l_, cena, p + Basis(Vector3.UP, giro) * Vector3(-0.88 + i * 0.88, 1.47, 0.0), giro, q, [0.05, -0.04, 0.03][i])
		i += 1
	l_._luz(g, Vector3(0, 2.3, 0.8), Color(1.0, 0.72, 0.40), 0.7, 3.5)

static func aldeia(l_: Lugares, a: Node3D, p: Callable) -> void:
	mural(l_, a, p.call(Vector2(17.6, -214.6), 0.0), -0.9)
	caixote(l_, p.call(Vector2(8.4, -214.2), 0.0))
	registro(l_, a, p.call(Vector2(8.4, -214.2), 0.64), "As regras da aldeia", ["“1. Depois do sino, ninguém fala.”\n\n“2. Criança dorme no meio da casa, longe da parede.”", "“3. Se alguém chamar do mato, conte quem está em casa. Se estão todos, não responda.”", "“4. Quem ouvir a Lia no rádio acorda o Tomé. Não importa a hora.”"])
	foto(l_, a, p.call(Vector2(8.9, -213.4), 0.06), Vector3(-PI / 2, 0.8, 0), "velha_lago", "O lago, antes", "“Pescaria de domingo. Ninguém olhou para o fundo.”")

func cidade() -> void:
	if vazio:
		return
	pedras_na_rua(Vector2(0, 72), Vector2(0, -72), 5.2, 9.0)
	pedras_na_rua(Vector2(-12, -20), Vector2(-66, -20), 4.8, 9.0)
	pedras_na_rua(Vector2(12, -20), Vector2(66, -20), 4.8, 9.0)
	pedras([Vector2(12, 28), Vector2(19, 29), Vector2(29, 28), Vector2(38, 25), Vector2(39, 14), Vector2(38, 3), Vector2(31, -8), Vector2(21, -8), Vector2(12, 4), Vector2(12, 12)])
	var k := 0
	for q: Vector2 in [Vector2(5.9, 66), Vector2(-5.9, 53.5), Vector2(5.9, 36), Vector2(-5.9, 26), Vector2(-5.9, 6), Vector2(-5.9, -31), Vector2(5.9, -36), Vector2(5.9, -62), Vector2(-17, -15), Vector2(-52, -25), Vector2(18, -15), Vector2(52, -25), Vector2(40.5, 30)]:
		lixeira(q, k % 3 == 1)
		k += 1
	for q: Vector2 in [Vector2(3, 58), Vector2(-3, 34), Vector2(2, 8), Vector2(-2, -34), Vector2(-26, -20), Vector2(34, -20), Vector2(57, -18), Vector2(-57, -21), Vector2(26, 20)]:
		papeis(q)
	corpo(Vector2(-5.6, 31), PI / 2, "Bento", true)
	corpo(Vector2(24, -24.4), 0.4, "Nilda", false, "sinalizador", "Um crachá da escola. Na mão fechada, um apito.")
	corpo(Vector2(-46, -15.2), PI, "Tome", true, "curativo", "“Hospital cheio. Mandaram esperar aqui fora.”")
	corpo(Vector2(4.8, -53), 2.0, "Bento", false, "sinalizador")
	Restos.rastro(l, [Vector2(20, -20), Vector2(24, -24)], c.altura, 0.9)
	Restos.rastro(l, [Vector2(0, -44), Vector2(4.8, -53)], c.altura, 0.9)
	carcaca(Vector2(46, -21.5), 0.5, "parasaurolophus", 0.8, 3)
	carcaca(Vector2(-3.2, -47.5), 1.2, "pachycephalosaurus", 0.9, 0)
	recado("ELE ESCUTA", Vector3(-7.92, 2.6, 15), PI / 2, 0.010)
	recado("NÃO CORRAM", Vector3(7.92, 2.4, 58), -PI / 2, 0.009)
	recado("CADÊ TODO MUNDO?", Vector3(-54, 2.5, -13.08), PI, 0.008)
	recado("ESPEREM POR NÓS", Vector3(54, 2.4, -26.9), 0.0, 0.008)
	var turma := ["desenho_onibus", "desenho_escuta", "desenho_familia"]
	for i in 3:                                       # a turma da escola colou na parede
		desenho(Vector3(62 - i * 2.2, 1.5 + 0.12 * (i % 2), -13.10), PI, turma[i])
	desenho(Vector3(-7.92, 1.5, 28.0), PI / 2, "desenho_mapa")
	desenho(Vector3(7.92, 1.5, 20.0 - 58.0), -PI / 2, "muro_rex")
	desenho(Vector3(-36, 1.6, -13.08), PI, "muro_fila")
	foto(l, c, _em(Vector2(-5.5, 32.6), 0.06), Vector3(-PI / 2, 0.5, 0), "velha_rua", "Rua principal, domingo", "“Eu e o Beto, o último domingo com sol.\nSó na revelação a gente viu quem estava no fim da rua.”")
	foto(l, c, _em(Vector2(24.9, -23.6), 0.06), Vector3(-PI / 2, 2.2, 0), "velha_escola", "Escola do Vale", "“Turma de 1998. Vinte e dois alunos. Todos no ônibus.”")
	registro(l, c, _em(Vector2(-46.9, -15.5), 0.05), "Plantão do hospital", ["“23h. Chegaram onze. Mordida, mordida, queda, mordida. Acabou o soro.”", "“01h. Apagamos tudo. Um paciente ri no escuro. Ele diz que a filha está chamando da rua. A filha dele está aqui, dormindo.”", "“03h. Ele abriu a porta para a voz. Não era a filha.”"])
	registro(l, c, _em(Vector2(5.4, -52.0), 0.05), "Caderno de quem ficou", ["“Dia 3. Ele passa às seis e às onze. No meio, dá tempo de buscar água.”", "“Dia 9. Os pequenos vêm primeiro. Se eles somem, corra.”", "“Dia 15. Hoje ele não passou. Está parado na esquina, me esperando sair.”"])
	barreira(Vector2(-53, -17.0), 0.15, 4.4)
	barreira(Vector2(4.0, -70.5), 0.1, 4.4)
	mala(Vector2(4.4, 27.5), 0.4, Color(0.30, 0.16, 0.09))
	mala(Vector2(-4.6, -65), 2.2, Color(0.16, 0.20, 0.26))
	mala(Vector2(-63.5, -23.5), 1.0, Color(0.32, 0.27, 0.16))
	# quem ficou morando aqui: bichos pequenos que so pastam
	for q: Array in [[["pachycephalosaurus", "pachycephalosaurus"], [0.9, 0.7], Vector2(-60, -21), 3.0], [["pachycephalosaurus", "pachycephalosaurus"], [0.95, 0.8], Vector2(61, -21), 3.0], [["parasaurolophus", "parasaurolophus"], [0.6, 0.45], Vector2(0, -61), 3.0]]:
		Pasto.criar(c, q[0], q[1], q[2], q[3])
	_dilo()

## Um Dilofossauro magro ronda a travessa do hospital. Morde pouco, cansa cedo e tem medo de luz.
func _dilo() -> void:
	ronda = c._novo("dilophosaurus", _em(Vector2(-50, -20)), 0.86, Cacador.new())
	ronda.desviar = func(p: Vector3, raio: float) -> Vector3: return b._nas_ruas(c.desviar(p, raio), 0.8)
	ronda.longe_de = [[Cidade.COMECO, 40.0], [Vector2(-10, 46), 22.0]]
	ronda.preparar(c.davi)
	ronda.dados = ronda.dados.duplicate()
	ronda.dados.dano = 1
	ronda.dados.folego = 5.0
	ronda.dados.ataque *= 0.85
	ronda.dados.visao *= 0.7
	ronda.dados.regra = "O Dilofossauro da travessa tem medo de luz.\nAponte a lanterna para ele ou jogue uma pedra longe."
	ronda.recolher()
	ronda.comecar([[-50, -20], [-24, -18], [-5, -20], [-24, -22], [-60, -20]], 0)
	ronda.avisou.connect(func(_e: String) -> void: c._dizer("dilo_rua", "Um Dilofossauro ronda a travessa. Ele tem medo da lanterna.", 4.5))
	c.predadores.append(ronda)

func centro() -> void:
	if vazio:
		return
	pedras_na_rua(Vector2(0, 30), Vector2(0, -150), 5.4, 10.0)
	pedras_na_rua(Vector2(-12, -52), Vector2(-66, -52), 4.8, 10.0)
	pedras_na_rua(Vector2(12, -52), Vector2(66, -52), 4.8, 10.0)
	var k := 0
	for q: Vector2 in [Vector2(5.9, 22), Vector2(-5.9, -10), Vector2(5.9, -40), Vector2(-5.9, -70), Vector2(5.9, -90), Vector2(-5.9, -145), Vector2(-24, -46.8), Vector2(30, -57), Vector2(-52, -57), Vector2(52, -46.8)]:
		lixeira(q, k % 3 == 0)
		k += 1
	for q: Vector2 in [Vector2(2, 20), Vector2(-3, -14), Vector2(2, -46), Vector2(-24, -52), Vector2(30, -52), Vector2(0, -88), Vector2(-1, -130)]:
		papeis(q)
	corpo(Vector2(-46, -46.4), PI, "Bento", true, "sinalizador", "“A central disse que o caminhão já vem. Isso foi na terça.”")
	corpo(Vector2(47, -57.4), 0.0, "Nilda", true, "curativo")
	carcaca(Vector2(-58, -53), 0.8, "stegosaurus", 0.8, 3)
	carcaca(Vector2(58, -52), 2.2, "parasaurolophus", 0.85, 3)
	recado("ELE VÊ PELA JANELA", Vector3(-7.9, 2.6, -48.5 + 100), PI / 2, 0.008)
	recado("FIQUEM ABAIXADOS", Vector3(24.95, 2.4, -44.15) + Vector3(8, 0, 0), PI, 0.008)
	# farmacia: o que sobrou nas prateleiras
	busca(Vector3(-13.4, 1.0, 19.0), "Segure para procurar na prateleira", "curativo")
	busca(Vector3(-16.6, 1.0, 5.0), "Segure para procurar na prateleira", "curativo")
	busca(Vector3(-18.0, 1.0, -0.4), "Segure para procurar no balcão", "sinalizador")
	corpo(Vector2(-20.2, 25.5), PI / 2, "Nilda", true, "", "")
	papeis(Vector2(-11, 15), 12, 2.0)
	Restos.rastro(l, [Vector2(-9.5, 25), Vector2(-14.5, 24.8), Vector2(-19.5, 25.4)], c.altura, 0.9)
	recado("ACABOU", Vector3(-15.0, 2.6, 29.85), PI, 0.010)
	# mercado
	for q: Array in [[Vector3(13.6, 1.0, -20.0), "curativo"], [Vector3(17.0, 1.0, -14.5), ""], [Vector3(20.4, 1.0, -27.5), "sinalizador"], [Vector3(13.6, 1.0, -34.5), ""], [Vector3(17.0, 1.0, -34.0), "curativo"]]:
		busca(q[0], "Segure para procurar na prateleira", q[1])
	busca(Vector3(11.4, 1.1, -8.7), "Segure para abrir o caixa", "pedra", 3, "Só moedas e pedras. Alguém trocou o dinheiro por munição.")
	corpo(Vector2(20.4, -40.6), -PI / 2 - 0.3, "Bento", true, "sinalizador", "Uma lista: “água, vela, pilha, NADA QUE FAÇA BARULHO”.")
	Restos.corpo(l, _em(Vector2(9.6, -27.6)), 1.6, "Nilda", false, false)      # quem ficou de pe na janela
	Restos.sangue(l, _em(Vector2(9.8, -33.0), 0.1), 2.6, 0.4)
	Restos.rastro(l, [Vector2(9.0, -33), Vector2(11.5, -36.6), Vector2(16, -42)], c.altura, 0.9)
	papeis(Vector2(15.3, -24), 16, 2.6)
	papeis(Vector2(11, -11), 10, 1.8)
	l._modelo(l, "Caixote", Vector3(20.9, 0.02, -37.6), Vector3(0, 0.5, 0))
	l._modelo(l, "Caixote", Vector3(20.6, 0.02, -36.2), Vector3(0, 1.2, 0), 0.8)
	recado("LONGE DO VIDRO", Vector3(21.8, 2.7, -22.5), -PI / 2, 0.011)
	desenho(Vector3(21.82, 1.5, -8.2), -PI / 2, "desenho_janela")
	desenho(Vector3(21.82, 1.7, -30.0), -PI / 2, "muro_maos")
	registro(l, c, Vector3(11.4, 0.98, -10.2), "Caderno do mercado", ["“Vendi tudo até as pilhas. Quem ficou dorme no corredor do meio.”", "“Regra: ninguém em pé perto do vidro. A Marlene levantou para ver a chuva.”", "“Ele enfia a cabeça e fica quieto. Cheira. Espera. Aprendeu que a gente respira.”"])
	_cinema()
	# hotel
	busca(Vector3(-14.7, 0.8, -89.0), "Segure para revistar a mala", "curativo")
	busca(Vector3(-16.3, 0.8, -89.0), "Segure para revistar a mala", "sinalizador")
	corpo(Vector2(-20.4, -138.4), PI / 2, "Tome", true, "curativo", "“Quarto 12. Ouço ele respirar do outro lado da parede.”")
	Restos.rastro(l, [Vector2(-9.6, -112), Vector2(-10.2, -118), Vector2(-9.6, -124)], c.altura, 0.9)
	registro(l, c, Vector3(-17.6, 1.14, -96.0), "Quarto 12", ["“Pedi silêncio na recepção. O moço apontou para a janela e abaixou.”", "“Ele não é burro. Bateu na porta três vezes, igual gente.”"])
	recado("NÃO LEVANTE", Vector3(-12.1, 2.6, -112), PI / 2, 0.009)
	papeis(Vector2(-13, -101), 12, 2.4)

## A plateia que nao saiu. No palco, o que entrou pelos fundos e morreu ali. O projetor ainda tem um rolo.
func _cinema() -> void:
	for q: Array in [[Vector2(10.2, -74.5), "Nilda"], [Vector2(12.4, -78.4), "Bento"], [Vector2(18.4, -76.4), "Tome"], [Vector2(20.6, -82.4), "Bento"], [Vector2(19.2, -82.4), "Nilda"]]:
		Restos.corpo(l, _em(q[0], 0.05), PI, q[1], false, true)
	carcaca(Vector2(18.6, -91.2), 1.1, "parasaurolophus", 0.72, 3)
	l._modelo(l._grupo(Vector2(21.6, -88.4), 0.5), "ossada", Vector3(0, -0.05, 0), Vector3.ZERO, 0.17)
	Restos.rastro(l, [Vector2(16, -61.5), Vector2(15.4, -67), Vector2(15.6, -74), Vector2(15.4, -82), Vector2(17.6, -89)], c.altura, 1.0)
	recado("NINGUÉM SAIU", Vector3(16.5, 1.9, -95.55), 0.0, 0.017)
	recado("ELES SEGUEM O SOM", Vector3(8.2, 2.7, -66), PI / 2, 0.007)
	desenho(Vector3(23.8, 1.5, -64), -PI / 2, "desenho_radio")
	desenho(Vector3(23.82, 1.9, -72), -PI / 2, "muro_olhos")
	foto(l, c, Vector3(12.4, 1.16, -63.2), Vector3(-0.3, 0, 0), "velha_cinema", "Noite de estreia", "“Lotado! Até o pessoal da Gênesis veio.”\nNo verso, outra letra: “O som chamou eles. Ninguém desligou o filme.”")
	papeis(Vector2(12, -61.8), 12, 1.6)
	papeis(Vector2(15.6, -78), 12, 1.6)
	busca(Vector3(11.5, 1.3, -63.3), "Segure para procurar na bilheteria", "sinalizador")
	busca(Vector3(20.9, 0.9, -79.6), "Segure para revistar a poltrona", "curativo")
	lixeira(Vector2(22.8, -61.6), true)
	var g := l._grupo(Vector2(15.4, -70.4))
	var esc := Sala.velho("escuro")
	for s: float in [-0.3, 0.3]:
		l._bloco(g, Vector3(s, 0.55, 0), Vector3(0.05, 1.1, 0.4), esc, false)
	l._bloco(g, Vector3(0, 1.22, 0), Vector3(0.34, 0.34, 0.62), Sala.velho("metal"))
	l._roda(g, Vector3(0, 1.20, -0.38), 0.06, 0.16, esc).rotation.x = PI / 2
	for z: float in [-0.2, 0.24]:
		l._roda(g, Vector3(0, 1.60, z), 0.20, 0.03, esc).rotation.z = PI / 2
	filme = l._ponto(g, Vector3(0, 1.3, 0.3), "Segure para ligar o projetor", 1.2, 2.2)
	filme.usado.connect(_ligar_filme)
	_projetor = Kit.fonte3d(g, 30, 2)
	_projetor.stream = Kit.som("projetor_loop")
	_feixe = SpotLight3D.new()
	_feixe.position = Vector3(0, 1.25, -0.5)
	_feixe.light_color = Color(0.86, 0.90, 1.0)
	_feixe.spot_range = 32.0
	_feixe.spot_angle = 15.0
	_feixe.rotation.x = 0.03
	_feixe.light_volumetric_fog_energy = 4.0
	_feixe.visible = false
	g.add_child(_feixe)
	_tela = l._cor(Color(0.80, 0.84, 0.90), 0.01, 1.0)
	var t := l._bloco(l, Vector3(16.5, 1.95, -95.545), Vector3(8.4, 2.3, 0.01), _tela, false)
	t.visible = false
	t.name = "Filme"

func _ligar_filme() -> void:
	filme.ativo = false
	filme.progresso = 0.0
	_t_filme = 16.0
	_eco = 0.0
	_feixe.visible = true
	_projetor.play()
	c.legenda.emit("[filme] — Bem-vindos ao Vale dos Gigantes, onde nada pode dar errado.\nEste projetor é barulhento. Lá fora, alguém também escuta.", 7.0)

func _rodar_filme(dt: float) -> void:
	if _t_filme <= 0:
		return
	_t_filme -= dt
	_eco -= dt
	_feixe.light_energy = 9.0 * _r.randf_range(0.6, 1.1)
	if _eco < 0:                                      # chama o dono para a fachada do cinema
		_eco = 3.0
		Ruido.distrair(Vector3(8, 1, -72), 60.0, "projetor")
	if _t_filme <= 0:
		_feixe.visible = false
		_projetor.stop()
		filme.ativo = true

func estrada() -> void:
	if vazio:
		return
	pedras_na_rua(Vector2(0, 108), Vector2(0, -114), 3.6, 9.0)
	for q: Vector2 in [Vector2(5.4, 84), Vector2(-5.6, 40), Vector2(5.4, -48), Vector2(-5.6, -104)]:
		lixeira(q, true)
	# quem parou para o almoco
	mala(Vector2(5.6, 90), 0.3, Color(0.30, 0.16, 0.09))
	corpo(Vector2(-5.8, 74), PI / 2, "Bento", true, "sinalizador", "“Acabou a gasolina. Fui a pé buscar. Não saia do carro, Marta.”")
	Restos.rastro(l, [Vector2(-3.4, 64), Vector2(-5.8, 73)], c.altura, 0.9)
	# o acampamento da familia, meia estrada depois do caminhao
	var a := l._grupo(Vector2(9.6, -33), -PI / 2)
	var lona := l._cor(Color(0.42, 0.30, 0.14), 0, 1.0)
	for s: float in [-1.0, 1.0]:
		l._bloco(a, Vector3(s * 0.85, 0.85, 0), Vector3(2.3, 0.05, 2.8), lona, false, Vector3(0, 0, -s * 0.86))
	l._bloco(a, Vector3(0, 0.04, 0), Vector3(2.6, 0.05, 2.7), l._cor(Color(0.24, 0.20, 0.16), 0, 1.0), false)
	c._obstaculo(9.6, -33, 1.6)
	for i in 8:
		l._bola(l._grupo(Vector2(6.6, -29.5) + Vector2.from_angle(i * TAU / 8) * 0.55), Vector3(0, 0.08, 0), 0.15, Kit.material("pedra"), 0.8)
	l._cadeira(l._grupo(Vector2(7.6, -31.0)), Vector3.ZERO, 0.6, 1.4)
	corpo(Vector2(8.4, -28.2), -2.0, "Nilda", true, "curativo", "“Dia 6. As crianças ouviram um piano. Aqui não tem piano nenhum.”")
	busca(_em(Vector2(7.7, -33.4), 0.5), "Segure para procurar na barraca", "sinalizador")
	var tabua := l._grupo(Vector2(8.0, -36.6), -0.9)
	l._bloco(tabua, Vector3(0, 0.75, -0.03), Vector3(0.95, 1.5, 0.05), Sala.velho("madeira"), false)
	desenho(tabua.global_transform * Vector3(0, 1.15, 0), -0.9, "desenho_familia")
	foto(l, c, _em(Vector2(7.4, -29.0), 0.06), Vector3(-PI / 2, -0.6, 0), "velha_familia", "A família Prates", "“A casa nova! Emprego na Gênesis, escola perto, ar puro.”")
	registro(l, c, _em(Vector2(7.9, -28.7), 0.05), "Diário da estrada", ["“Dia 1. O carro morreu. O Bento foi a pé buscar gasolina.”", "“Dia 4. De noite alguém bate na lona. Bate e espera. Bate e espera.”", "“Dia 6. As crianças ouviram um piano. Aqui não tem piano nenhum.”"])
	foto(l, c, _em(Vector2(-3.6, -91.2), 0.06), Vector3(-PI / 2, 1.1, 0), "velha_genesis", "Equipe do Setor 4", "“Primeiro animal sedado. Ninguém se machucou.”\nEmbaixo, outra letra: “Ainda.”")
	papeis(Vector2(7.0, -32), 10, 2.0)
	# carcaca, com os pequenos em cima
	carcaca(Vector2(-7.0, -58 - 8), 0.9, "parasaurolophus", 0.95, 3)
	Restos.rastro(l, [Vector2(-1, -56), Vector2(-3, -61), Vector2(-6, -65)], c.altura, 1.1)
	# a barreira que ninguem defendeu
	barreira(Vector2(-3.4, -90), 0.08, 4.4)
	barreira(Vector2(4.2, -93), -0.12, 3.8)
	corpo(Vector2(-3.0, -92.2), 0.2, "Tome", false, "sinalizador", "Um rádio sem pilha. Na prancheta: “Ninguém passa. Ninguém volta.”")
	corpo(Vector2(5.2, -95.2), 1.4, "Bento", false, "curativo")
	Restos.sangue(l, _em(Vector2(0.6, -91), 0.1), 3.0, 0.8)
	papeis(Vector2(1, -94), 14, 2.6)
	var p := l._grupo(Vector2(-6.4, -88), 0.4)
	l._bloco(p, Vector3(0, 1.0, 0), Vector3(0.12, 2.0, 0.12), Sala.velho("madeira"), false)
	l._bloco(p, Vector3(0, 1.75, 0.08), Vector3(2.2, 0.7, 0.05), Sala.velho("madeira"), false)
	recado("VOLTEM", p.global_transform * Vector3(0, 1.75, 0.10), 0.4, 0.008)
	b.manadas.append(Pasto.criar(c, ["parasaurolophus", "parasaurolophus", "parasaurolophus"], [0.95, 0.8, 0.5], Vector2(20, -42), 6.0))

# ---------- quadro a quadro ----------

func _physics_process(dt: float) -> void:
	if not c.davi:
		return
	if c._cena != _vez:                               # recomecou: as buscas voltam a valer
		_vez = c._cena
		for n in buscas:
			n.ativo = true
			n.progresso = 0.0
		if ronda:
			ronda.recolher()
			ronda.comecar(ronda.rota, 0)
		if filme:
			_t_filme = minf(_t_filme, 0.001)
	_rodar_filme(dt)
	var p := c.davi.global_position
	for v in bichos:
		_pequeno(v, dt, p)
	if ronda:
		_rondar(dt, p)

func _pequeno(v: Vulto, dt: float, p: Vector3) -> void:
	var casa: Vector2 = v.get_meta("casa")
	var foge: float = v.get_meta("foge") - dt
	v.set_meta("foge", foge)
	if v.distancia(p) < (2.6 if c.davi.mov.agachado else 5.0) and foge < 1.0:
		if foge <= 0:
			v.falar("pio", -4)
		v.ocupado = false
		v._acao += 1
		var fora := ((v.global_position - p) * Vector3(1, 0, 1)).normalized()
		v.ir(c.desviar(v.global_position + fora * 6.0, 0.3), 4.4)
		v.set_meta("foge", 6.0)
		return
	if foge > 0 or v.ocupado or v.destino != Vector3.INF:
		return
	if v.distancia(_em(casa)) > 0.7:
		v.ir(_em(casa), 1.4)
		return
	var e: float = v.get_meta("espera") - dt
	v.set_meta("espera", e)
	if e < 0:
		v.set_meta("espera", _r.randf_range(0.6, 2.8))
		v.agir("Baixar")

func _rondar(dt: float, p: Vector3) -> void:
	# nas portas de aco o barulho e o T. rex ja bastam: ele nao se mete
	var portas: bool = b.get("portas") != null and (Missoes.passo["portas"] in [0, 1, 2, 3] or b.portas.alarme >= 0)
	var outro := portas or c.predadores.any(func(r: Predador) -> bool: return r != ronda and r.ativo)
	ronda.sossego = outro or b.dentro(p)
	if outro:                                         # o T. rex chegou: este some
		if ronda.ativo and not ronda.na_tela():
			ronda.dormir()
		return
	if ronda.ativo:
		if ronda.lugar().distance_to(Vector2(p.x, p.z)) > 70:
			ronda.dormir()
	else:
		ronda.ao_longe(dt)
		var d := ronda.lugar().distance_to(Vector2(p.x, p.z))
		if d < 60 and d > 24:
			ronda.acordar(p)
