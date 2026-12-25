class_name Vigilia
extends Node3D
## Secundaria A Promessa, a parte da aldeia. Nilda nao quer as coisas do pai: ouviu a voz dele no portao
## a noite inteira, seguiu a regra e nao respondeu. As coisas provam que ele ja tinha morrido, de dia.

const MISSAO := "promessa"
const MESA := Vector2(11.2, -192.6)
const LUGAR := Vector2(17.3, -180.0)         # onde ela para, do lado de dentro do portao
const DAVI := Vector2(15.4, -181.0)
const LINHA := -172.5                        # dai para fora, ela se foi
const CRUZ := Vector2(22.5, -181.5)
const LONGE := Vector2(20, -148)             # onde a voz aparece
const CHAMA := [["voz_pai1", "— Nilda. Sou eu, filha. Abre.", 1.05], ["voz_pai2", "— Eu voltei, como prometi. Está frio aqui fora.", 1.45], ["voz_pai3", "— Nilda. Por que você não responde?", 0.8]]
const LUZ := 5.0                             # segundos de luz que a criatura aguenta

var a: Node3D                                # a Aldeia
var l: Lugares
var falar: Ponto
var mao: Ponto
var coisas := {}                             # nome -> Ponto
var mostrou := {}
var noite := false
var vez := 0
var indo := false                            # Nilda esta andando para o portao
var claro := 0.0
var quedas := 0
var _pausa := 0.0
var _tumulo: Node3D

func montar() -> void:
	falar = l._ponto(a.nilda, Vector3(0, 1.2, 0), "Falar com Nilda", 0.0, 2.8)
	falar.usado.connect(_com_nilda)
	mao = l._ponto(a.nilda, Vector3(0, 1.0, 0), "Segurar a mão de Nilda", 0.0, 2.6)
	mao.usado.connect(_segurar)
	var g := l._grupo(MESA, 0.3)
	l._bloco(g, Vector3(0, 0.62, 0), Vector3(1.9, 0.08, 0.7), Sala.velho("madeira"))
	for x: float in [-0.75, 0.75]:
		l._bloco(g, Vector3(x, 0.3, 0), Vector3(0.12, 0.62, 0.55), Sala.velho("madeira"))
	for q: Array in [["lamparina", -0.68, "Mostrar a lamparina"], ["relogio", 0.0, "Mostrar o relógio"], ["carta", 0.68, "Mostrar a carta"]]:
		var c := l._ponto(g, Vector3(q[1], 0.8, 0), q[2], 0.0, 1.5)
		coisas[q[0]] = c
		c.usado.connect(_mostrar.bind(q[0]))
	var pe := Node3D.new()
	pe.position.y = -0.14
	coisas.lamparina.add_child(pe)
	Promessa.lamparina(l, pe, false)
	Promessa.relogio_de_bolso(l, coisas.relogio)
	l._bloco(coisas.carta, Vector3(0, -0.12, 0), Vector3(0.24, 0.012, 0.16), l._cor(Color(0.78, 0.74, 0.60), 0.05), false, Vector3(0, 0.3, 0))
	_tumulo = l._grupo(CRUZ)
	l._bola(_tumulo, Vector3(0, 0, 0.5), 0.75, Sala.velho("concreto"), 0.35)
	l._bloco(_tumulo, Vector3(0, 0.55, -0.3), Vector3(0.10, 1.1, 0.10), Sala.velho("madeira"))
	l._bloco(_tumulo, Vector3(0, 0.75, -0.24), Vector3(0.62, 0.20, 0.05), Sala.velho("madeira"), false)
	l._placa(_tumulo, "ANSELMO", Vector3(0, 0.75, -0.20), 0.0021, Color(0.88, 0.84, 0.70))
	var acesa := Node3D.new()
	acesa.position = Vector3(0.55, 0.0, -0.1)
	_tumulo.add_child(acesa)
	Promessa.lamparina(l, acesa, true)
	l._luz(_tumulo, Vector3(0.5, 0.55, 0.05), Color(1, 0.66, 0.32), 1.2, 5.0)      # agora ela fica acesa

func repor() -> void:
	noite = false
	indo = false
	vez = 0
	claro = 0.0
	mostrou.clear()
	a._vulto_branco.visible = false
	if Missoes.passo[MISSAO] == 5:                       # a noite recomeca do descanso
		Missoes.passo[MISSAO] = 4
	if Missoes.passo[MISSAO] >= 3 and Missoes.passo[MISSAO] < 5:
		a.nilda.colocar(a._em(MESA + Vector2(0.5, 1.6)), a._em(MESA))
	elif Missoes.passo[MISSAO] >= 6:
		a.nilda.colocar(a._em(CRUZ + Vector2(-1.3, 1.0)), a._em(CRUZ))
	acertar()

func levando() -> Array:
	return [tr("Bolsa de Anselmo"), tr("Relógio de bolso"), tr("Lamparina")] if Missoes.passo[MISSAO] in [2, 3] else []

func acertar() -> void:
	var p: int = Missoes.passo[MISSAO]
	var livre: bool = Missoes.feita("caio") and not a.em_cena
	falar.ativo = livre and p in [2, 6]
	mao.ativo = noite and indo
	for q: String in coisas:
		coisas[q].visible = p in [3, 4]
		coisas[q].ativo = livre and p == 3 and not mostrou.has(q)
	_tumulo.visible = p >= 6
	if p == 4:
		a.descanso.ativo = livre

func alvo() -> Vector2:
	var n := Vector2(a.nilda.global_position.x, a.nilda.global_position.z)
	return [Vector2.INF, Vector2.INF, n if Missoes.feita("caio") else Vector2.INF, MESA, Aldeia.FOGO + Vector2(1.2, 1.6), n, n][clampi(Missoes.passo[MISSAO], 0, 6)]

func _dizer(som: String, texto: String, s: float) -> void:
	a._voz(a.nilda, som)
	a.legenda.emit(texto, s)

# ---------- de dia ----------

func _com_nilda() -> void:
	if a.em_cena:
		return
	var n: Vulto = a.nilda
	falar.ativo = false
	if Missoes.passo[MISSAO] == 6:
		_despedida()
		return
	if not await a._conversa([
			[n, "pai_onde", "NILDA — Essa bolsa. Onde você achou?", 3.2],
			[null, "", "DAVI — Na mata. Com o seu pai. Eu sinto muito.", 3.8],
			[n, "pai_leva", "NILDA — Leva embora. Eu não quero.", 3.2],
			[n, "pai_voltou", "NILDA — Ele prometeu voltar antes do escuro. E voltou. Chamou no portão a noite inteira.", 6.2],
			[n, "pai_regra", "NILDA — A regra é não responder. Eu não respondi. Deixei meu pai lá fora.", 5.8],
			[null, "", "DAVI — Me deixa pôr na mesa. Só para você ver.", 3.4]]):
		acertar()
		return
	if Missoes.avancar(MISSAO, 2):
		n.ir(a._em(MESA + Vector2(0.5, 1.6)), 1.3)
		a.guardar()
	acertar()

func _mostrar(qual: String) -> void:
	if a.em_cena or Missoes.passo[MISSAO] != 3:
		return
	mostrou[qual] = true
	coisas[qual].ativo = false
	var n: Vulto = a.nilda
	match qual:
		"carta":
			await a._conversa([[n, "pai_letra", "NILDA — A letra é dele. Isso não muda quem estava no portão.", 4.6]] if Missoes.carta == "" else
				[[n, "pai_leu", "NILDA — Está aberta. Você leu.", 3.0], [null, "", "DAVI — Li.", 1.8], [n, "pai_letra", "NILDA — A letra é dele. Isso não muda quem estava no portão.", 4.6]])
		"relogio":
			await a._conversa([[n, "pai_parou", "NILDA — Quatro e dez. Da tarde ou da madrugada? O relógio não diz.", 5.2]])
		"lamparina":
			await a._conversa([[n, "pai_pavio", "NILDA — Fui eu que troquei o pavio, naquela manhã. Ele acendia assim que escurecia.", 5.8],
				[null, "", "O pavio nunca foi aceso.", 3.0]])
	if not is_inside_tree() or a.em_cena:
		return
	if not (mostrou.has("relogio") and mostrou.has("lamparina")):
		acertar()
		return
	if not await a._conversa([
			[null, "", "DAVI — Quatro e dez, e a lamparina apagada. Era de tarde. Ainda era dia.", 5.4],
			[n, "pai_quem", "NILDA — Então quem me chamou a noite inteira?", 3.6],
			[null, "", "DAVI — Não era ele.", 2.4],
			[n, "pai_fica", "NILDA — Hoje ela vem de novo. Eu quero ouvir sabendo. Fica comigo no portão?", 5.6]]):
		acertar()
		return
	if Missoes.avancar(MISSAO, 3):
		a.guardar()
	acertar()

# ---------- a noite ----------

func anoitecer() -> void:
	if a.em_cena or Missoes.passo[MISSAO] != 4:
		return
	a._cena += 1
	var esta: int = a._cena
	a.em_cena = true
	a.descanso.ativo = false
	a.davi.controle = false
	a.cinema.emit(true)
	var k := 0.0
	while k < 1.0:
		await get_tree().physics_frame
		if esta != a._cena or not is_inside_tree():
			return
		k = minf(1.0, k + get_physics_process_delta_time() / 6.0)
		a._noite_em(smoothstep(0.0, 1.0, k))
	a.cinema.emit(false)
	a.em_cena = false
	a.davi.controle = true
	Missoes.avancar(MISSAO, 4)
	_no_portao()
	_dizer("pai_luz", "NILDA — Sem luz. Se eu andar para fora, segura a minha mão.", 5.0)

func _no_portao() -> void:
	noite = true
	indo = false
	vez = 0
	claro = 0.0
	_pausa = 9.0
	a.nilda.colocar(a._em(LUGAR), a._em(LONGE))
	a.davi.global_position = a._em(DAVI, 0.05)
	a.davi.mov.vel = Vector2.ZERO
	a.davi.cam.yaw = atan2(-(LUGAR.x + 1.5 - DAVI.x), -(LINHA - DAVI.y))
	a.davi.cam.pitch = 0.0
	a.davi.reset_physics_interpolation()
	a._vulto_branco.visible = false
	a._insetos.volume_db = -17
	acertar()

func vigiar(dt: float) -> void:
	if not noite:
		return
	a._insetos.volume_db = move_toward(a._insetos.volume_db, -60.0 if vez > 0 else -17.0, dt * 30.0)
	var n: Vulto = a.nilda
	_pausa -= dt
	if a.davi.lanterna() and vez > 0:
		claro += dt * Nivel.sente()
		if claro > 1.5 and not a.eventos.has("luz_portao"):
			a.eventos["luz_portao"] = true
			_dizer("apaga", "NILDA — Apague! Apague!", 2.6)
		if claro > LUZ and not Nivel.paz():
			_perdeu("Ela viu a luz. Fique no escuro.")
			return
	if indo:
		if n.global_position.z > LINHA:
			if Nivel.paz():
				_segurar()
			else:
				_perdeu("Nilda saiu pelo portão. Segure a mão dela antes disso.")
		return
	if _pausa > 0:
		return
	if vez >= CHAMA.size():
		_ela_sabe()
		return
	_chamar()

func _chamar() -> void:
	var c: Array = CHAMA[vez]
	vez += 1
	if vez == 1:
		a.legenda.emit("Os insetos pararam.", 2.0)
	a._vulto_branco.colocar(a._em(LONGE + Vector2(-3.0 * vez, -4.0 * vez)), a._em(LUGAR))
	a._vulto_branco.passo = ""
	a._vulto_branco.visible = true
	a._fala.max_distance = 120
	a._fala.unit_size = 20.0
	a._fala.global_position = a._vulto_branco.global_position + Vector3.UP * 1.5
	a._fala.stream = Kit.som(c[0])
	a._fala.play()
	a.legenda.emit(c[1], 4.4)
	_pausa = 12.0
	var esta: int = a._cena
	await a._esperar(3.0)
	if esta != a._cena or not noite or not is_inside_tree():
		return
	if vez == CHAMA.size():                      # na terceira, ela da um passo e para sozinha
		a.nilda.ir(a._em(LUGAR + Vector2(0, 1.2)), 0.7)
		_pausa = 5.0
		return
	indo = true
	a.nilda.ir(a._em(Vector2(16.5, LINHA + 3.0)), c[2])
	acertar()

func _segurar() -> void:
	if not indo:
		return
	indo = false
	a.nilda.parar()
	a.davi._tocar(Kit.som("item"), -14, 0.8)
	_pausa = 6.5
	acertar()
	if vez == 1:
		_dizer("pai_igual", "NILDA — É igual. É igualzinha.", 3.2)
	else:
		_dizer("pai_filha", "NILDA — Ele me chamava assim. Só ele.", 3.4)
	var esta: int = a._cena
	await a._esperar(3.0)
	if esta == a._cena and noite and not indo and is_inside_tree():
		a.nilda.ir(a._em(LUGAR), 1.0)

func _perdeu(texto: String) -> void:
	quedas += 1
	a._cena += 1
	a.eventos.erase("luz_portao")
	a.davi.cam.tremor = 1.2
	a.davi._tocar(Kit.som("grito"), -2, 1)
	a.legenda.emit(texto, 4.5)
	_no_portao()

func _ela_sabe() -> void:
	noite = false
	var n: Vulto = a.nilda
	acertar()
	if not await a._conversa([[null, "", "Nilda não anda.", 2.2], [n, "pai_dia", "NILDA — Meu pai morreu de dia.", 3.6]]):
		return
	a._cena += 1
	var esta: int = a._cena
	a.em_cena = true
	a._fala.global_position = n.global_position + Vector3.UP * 1.5
	a._fala.stream = Kit.som("apito_osso")
	a._fala.play()
	a.legenda.emit("Ela sopra o apito do pai. Do outro lado, ninguém responde.", 4.6)
	a._vulto_branco.ir(a._em(LONGE + Vector2(6, 34)), 2.4)
	await a._esperar(5.0)
	if esta != a._cena or not is_inside_tree():
		return
	a._vulto_branco.visible = false
	a._insetos.volume_db = -20
	var k := 0.0
	while k < 1.0:
		await get_tree().physics_frame
		if esta != a._cena or not is_inside_tree():
			return
		k = minf(1.0, k + get_physics_process_delta_time() / 8.0)
		a._noite_em(1.0 - smoothstep(0.0, 1.0, k))
	a._insetos.volume_db = -60
	a.em_cena = false
	Missoes.avancar(MISSAO, 5)
	n.ir(a._em(CRUZ + Vector2(-1.3, 1.0)), 1.3)
	acertar()
	a.guardar()

func _despedida() -> void:
	var n: Vulto = a.nilda
	if not await a._conversa([
			[n, "pai_portao", "NILDA — “Se eu me atrasar, não me espere no portão.” Ele escreveu isso, e eu nunca saí de lá.", 6.6],
			[null, "", "DAVI — Agora pode sair.", 2.8],
			[n, "pai_fechada", "NILDA — Você podia ter lido, e me trouxe fechada. Obrigada.", 4.6]
				if Missoes.carta == "" else [n, "pai_verdade", "NILDA — Você leu, e não me escondeu. Obrigada.", 4.2],
			[n, "pai_apito", "NILDA — Leva o apito. Na montanha tem um bicho que vê tudo do alto. Ele odeia esse som.", 6.2]]):
		acertar()
		return
	Missoes.avancar(MISSAO, 6)
	a.davi._tocar(Kit.som("item"), -6, 1.0)
	acertar()
	a.guardar()
