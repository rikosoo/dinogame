class_name Cacador
extends Predador
## Carnivoros que andam pelo mapa: Carnotauro e Dilofossauro. Fazem a ronda, param na carcaca e
## vao atras das manadas. O Carnotauro corre reto e quase nao faz curva; o Dilofossauro tem medo de luz.

signal avisou(especie: String)

const VOZ := {"carnotaurus": "urro", "dilophosaurus": "chiado", "trex": "rugido", "deinonychus": "assobio", "cryolophosaurus": "crio_grito", "nanuqsaurus": "nanuq_ronco"}

var rota: Array = []            # [x, z] ou [x, z, "come"]
var i := 0
var perto_de := Vector3.INF     # manada que resolveu seguir
var longe_de: Array = []        # [centro, raio]: abrigos e o comeco do jogo
var trava := 0.0                # a menos disto do alvo a investida nao corrige mais o rumo
var chega := 9.0                # a que distancia do barulho ele para e olha
var afoito := false             # perdeu o medo da lanterna
var sossego := false            # em trechos guiados ninguem se mete
var pedradas := 0               # nesta investida
## Quanto ele insiste no jogador antes de perder o interesse, e por quanto tempo o esquece. Zero: nunca desiste (missoes).
var insiste := 0.0
var esquece := 0.0
var _atras := 0.0
var _parada := 0.0
var _cego := 0.0
var _encarado := 0.0
var _onde := Vector2.ZERO       # por onde anda quando esta longe demais para ser visto

func preparar(jogador: Davi) -> void:
	super(jogador)
	atingido.connect(_pedrada)

## A pedrada certeira: o Dilofossauro foge, o Carnotauro perde o rumo e as vezes a vontade.
func _pedrada(_tipo: String) -> void:
	if not ativo or estado == DESISTE or _golpe >= 0 or especie not in ["dilophosaurus", "carnotaurus"]:
		return
	if especie == "dilophosaurus":
		falar(VOZ[especie], 4)
		_largar(davi.global_position)
	elif estado == ATAQUE:
		pedradas += 1
		parar()
		agir("Farejar" if anim.has_animation("Farejar") else _gesto(["Alerta"]), "bufo", 6)
		if pedradas >= 2:
			_largar(davi.global_position)

func comecar(r: Array, em: int) -> void:
	rota = r
	i = em
	_onde = Vector2(r[em][0], r[em][1])

func lugar() -> Vector2:
	return Vector2(global_position.x, global_position.z) if ativo else _onde

func limitar(p: Vector3) -> Vector3:
	for q: Array in longe_de:
		var d := Vector2(p.x, p.z) - (q[0] as Vector2)
		if d.length() < q[1]:
			d = (d.normalized() if d.length() > 0.1 else Vector2.RIGHT) * q[1]
			p = Vector3(q[0].x + d.x, p.y, q[0].y + d.y)
	return p

## Longe do jogador so o ponto anda pela ronda.
func ao_longe(dt: float) -> void:
	esquece = maxf(0.0, esquece - dt)
	var a := Vector2(rota[i][0], rota[i][1])
	_onde = _onde.move_toward(a, dados.ronda * dt)
	if _onde.distance_to(a) < 1.0:
		i = (i + 1) % rota.size()

func acordar(p: Vector3) -> void:
	parar()                                       # o destino de antes ja nao vale
	ativar(Vector3(_onde.x, 0, _onde.y), Vector3(rota[i][0], 0, rota[i][1]) if _onde.distance_to(Vector2(rota[i][0], rota[i][1])) > 1.0 else p)

## Sai da ronda dele para cruzar o caminho do jogador, uma vez.
var visita := 0.0
var _rota_dele: Array = []

func visitar(r: Array) -> void:
	if _rota_dele.is_empty():
		_rota_dele = rota
	rota = r
	i = 1
	visita = 32.0
	_onde = Vector2(r[0][0], r[0][1])
	parar()
	_parada = 0.0
	ativar(Vector3(r[0][0], 0, r[0][1]), Vector3(r[1][0], 0, r[1][1]))

## Um ponto a mais de 60 m do jogador, o mais em frente possivel.
func _saida_de(p: Vector3) -> Array:
	var fora := Vector2(global_position.x - p.x, global_position.z - p.z).normalized()
	for g: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var q := Vector2(p.x, p.z) + fora.rotated(g) * 66.0
		var l := limitar(Vector3(q.x, 0, q.y))
		if absf(l.x) < 232 and l.z > -84 and l.z < 88 and l.distance_to(Vector3(p.x, 0, p.z)) > 56:
			return [l.x, l.z]
	return [_rota_dele[0][0], _rota_dele[0][1]]

func _ir_embora() -> void:
	rota = _rota_dele
	_rota_dele = []
	i = 0
	visita = 0.0
	recolher()
	_onde = Vector2(rota[0][0], rota[0][1])

func dormir() -> void:
	if not _rota_dele.is_empty():
		_ir_embora()
		return
	_onde = lugar()
	recolher()

func cacando() -> bool:
	return ativo and estado in [ALERTA, ATAQUE]

## Fogo e a voz de um maior afastam. O resto so desperta curiosidade.
func _distrair(pos: Vector3, alcance: float, som: String) -> void:
	if not ativo or estado == DESISTE:
		return
	var medo: bool = som == "fogo" and distancia(pos) < 16 or som == "rugido" and distancia(pos) < 45 or especie == "dilophosaurus" and som == "urro" and distancia(pos) < 45
	if medo:
		_largar(pos)
		return
	if estado == ATAQUE and som in ["pedra", "agua"]:
		return
	super(pos, alcance, som)

func _largar(de: Vector3) -> void:
	if ocupado and _golpe >= 0:
		return
	ocupado = false
	_acao += 1
	atencao = 0.0
	ultimo = Vector3.INF
	mudar(DESISTE)
	_desinteressar()
	var fora := ((global_position - de) * Vector3(1, 0, 1)).normalized()
	ir(limitar(global_position + fora * 30.0), dados.ataque * 0.7)

func _physics_process(dt: float) -> void:
	super(dt)
	if not ativo:
		return
	t += dt
	if not _rota_dele.is_empty():
		visita -= dt
		if estado == DESISTE:                         # espantado nao volta a passar por perto
			visita = minf(visita, 0.0)
		if visita <= 0 and estado == ROTINA and (rota.size() > 1 or distancia(Vector3(rota[0][0], 0, rota[0][1])) < 5.0):
			rota = [_saida_de(davi.global_position)]
			i = 0
			parar()
			_parada = 0.0
		if (visita <= 0 or estado == DESISTE and t > 4.0) and not cacando() and distancia(davi.global_position) > 48:
			_ir_embora()
			return
	_conduzir_golpe(dt)
	_cansar(dt)
	if (sossego or esquece > 0) and estado != DESISTE:
		atencao = 0.0
		if cacando():
			_largar(davi.global_position)
	elif estado != DESISTE:
		perceber(dt)
	if estado in [CURIOSO, ALERTA, ATAQUE] and _luz_nos_olhos(dt):
		return
	match estado:
		ROTINA:
			_rondar(dt)
		CURIOSO:
			if atencao >= 1.0:
				_alertar()
			elif atencao < 0.12:
				parar()
				_parada = 1.0
				mudar(ROTINA)
			else:
				var alvo := limitar(ultimo)
				if cansou_de_olhar(dt, distancia(alvo) <= chega):
					_parada = 0.0
					mudar(ROTINA)
				elif t > 1.6 and distancia(alvo) > chega:
					ir(alvo, dados.ronda * 0.85)
				else:
					parar()
					olhar_para(ultimo, dt)
		ALERTA:
			olhar_para(davi.global_position, dt)
			if not ocupado:
				_cego = 0.0
				mudar(ATAQUE)
		ATAQUE:
			_cacar(dt)
		DESISTE:
			if not ocupado and (destino == Vector3.INF or t > 9.0):
				atencao = 0.0
				parar()
				_parada = 4.0
				if t > 12.0 or destino == Vector3.INF and t > 5.0:
					mudar(ROTINA)

## Um cacador solto no mapa nao segue ninguem para sempre: depois de um tempo atras dele, ou espantado, segue a vida
## dele na outra ponta da ronda, e por uns minutos nem repara no jogador.
func _cansar(dt: float) -> void:
	esquece = maxf(0.0, esquece - dt)
	if insiste <= 0:
		return
	if estado in [CURIOSO, ALERTA, ATAQUE] and distancia(davi.global_position) < 60.0:
		_atras += dt
		if _atras > insiste and _golpe < 0:
			_largar(davi.global_position)
	elif estado == ROTINA:
		_atras = maxf(0.0, _atras - dt * 0.15)

func _desinteressar() -> void:
	if insiste <= 0 or esquece > 0:
		return
	_atras = 0.0
	esquece = [240.0, 200.0, 120.0, 60.0][Nivel.atual]
	if _rota_dele.is_empty():                     # vai para o ponto da ronda mais longe dele
		var p := Vector2(davi.global_position.x, davi.global_position.z)
		for k in rota.size():
			if Vector2(rota[k][0], rota[k][1]).distance_to(p) > Vector2(rota[i][0], rota[i][1]).distance_to(p):
				i = k

func _rondar(dt: float) -> void:
	if atencao >= 1.0:
		_alertar()
		return
	if atencao > 0.35 and ultimo != Vector3.INF:
		ocupado = false
		_acao += 1
		parar()
		mudar(CURIOSO)
		return
	if destino != Vector3.INF or ocupado:
		return
	_parada -= dt
	if _parada > 0:
		return
	if perto_de != Vector3.INF:
		var q := perto_de
		perto_de = Vector3.INF
		ir(limitar(q), dados.ronda * 1.3)
		_parada = 2.0
		return
	var a := limitar(Vector3(rota[i][0], 0, rota[i][1]))
	if distancia(a) > 4.0:
		ir(a, dados.ronda)
		return
	if rota[i].size() > 2:                    # chegou na carcaca: come
		agir(_gesto(["Baixar"]), "mastiga", 2)
		_parada = 1.0
		if randf() < 0.6:
			return
	elif randf() < 0.5:
		agir(_gesto(["Alerta", "Rugir"]), VOZ[especie], 2)
	i = (i + 1) % rota.size()

## O primeiro gesto que o modelo tem.
func _gesto(nomes: Array) -> String:
	for n: String in nomes:
		if anim.has_animation(n):
			return n
	return "Farejar" if anim.has_animation("Farejar") else "Parado"

func _alertar() -> void:
	parar()
	pedradas = 0
	ocupado = false
	mudar(ALERTA)
	if especie == "carnotaurus":
		davi.cam.tremor = maxf(davi.cam.tremor, 0.7)
	agir(_gesto(["Rugir", "Alerta"]), VOZ[especie], 12)
	avisou.emit(especie)

## Encarado com luz, perde a coragem: vale desde a hora em que ele repara no jogador, de pe ou agachado.
func _luz_nos_olhos(dt: float) -> bool:
	if afoito or especie not in ["dilophosaurus", "deinonychus"] or _golpe >= 0 or davi.morto:
		return false
	var olhando := davi.lanterna() and distancia(davi.global_position) < (26 if Missoes.teatro == "levou" else 16) and davi.encara(global_position + Vector3.UP * centro(), 0.93)
	_encarado = _encarado + dt if olhando else maxf(0.0, _encarado - dt * 0.5)
	if _encarado <= (0.3 if Missoes.teatro == "levou" else 0.8 if _rota_dele.is_empty() else 0.5):
		return false
	_encarado = 0.0
	falar(VOZ[especie], 4)
	_largar(davi.global_position)
	return true

func _cacar(dt: float) -> void:
	if ocupado:
		return
	var p := davi.global_position
	var d := distancia(p)
	_cego = 0.0 if vendo or d < 6 else _cego + dt
	if _cego < 1.0:
		ultimo = p
	var alvo := limitar(ultimo)
	if davi.morto or t > dados.folego or _cego > 3.5 or alvo.distance_to(ultimo) > 1.5 and distancia(alvo) < 2.0:
		falar(VOZ[especie], 0)
		_largar(p)
	elif _acerta() and _linha_livre(p):
		golpear("rosnado")
	elif especie == "carnotaurus":            # investida: passa direto por quem sai de lado
		if destino == Vector3.INF or d > trava and (t < 0.4 or frente().dot(((alvo - global_position) * Vector3(1, 0, 1)).normalized()) > 0.80):
			ir(limitar(alvo + ((alvo - global_position) * Vector3(1, 0, 1)).normalized() * 7.0), dados.ataque * Nivel.rapidez())
	else:
		ir(alvo, dados.ataque * Nivel.rapidez())
