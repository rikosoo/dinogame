class_name Pingo
extends Predador
## Um T. rex jovem, criado por gente. Ataca quem entra no patio, mas larga tudo para buscar uma pedra: foi ensinado
## assim. Enquanto vai ate ela e por uns segundos depois, nao ataca ninguem.
## ROTINA: em casa. ALERTA: ruge. ATAQUE: corre atras. CURIOSO: busca a pedra. DESISTE: volta para casa.

signal viu                       # percebeu o jogador
signal buscou                    # foi atras de uma pedra

const CALMA := 5.0               # segundos sem atacar desde que a pedra cai
const SOBRA := 2.4               # e pelo menos isto depois de chegar nela
const ESCALA := 0.5

var casa := Vector2.ZERO
var area := Rect2()              # so persegue aqui dentro
var calma := 0.0
var preso := false
var manso := false               # nao ataca mais
var olha := Vector3.INF          # em casa, fica virado para ca
var _chegou := false
var _pausa := 0.0

func criar(jogador: Davi) -> void:
	preparar(jogador)
	dados = dados.duplicate()
	dados.nome = "Pingo"
	dados.altura_olhos = 2.2
	dados.ataque = 5.2
	dados.corpo = 0.9
	dados.alcance = 3.1
	dados.dano = 1
	dados.preparo = 0.45
	dados.regra = "Jogue uma pedra para longe de você.\nEle vai atrás dela e, por cinco segundos, não ataca."
	corpo = 0.9
	giro = 3.4
	forca = 0.22
	voz.pitch_scale = 1.0
	atingido.connect(func(_q: String) -> void: _buscar(global_position + frente()))

func na_area(p: Vector3) -> bool:
	return area.has_point(Vector2(p.x, p.z))

func buscando() -> bool:
	return ativo and estado == CURIOSO

func cacando() -> bool:
	return ativo and not preso and estado in [ALERTA, ATAQUE]

## So a pedra e o fogo interessam. Ela vale ate no meio do ataque.
func _distrair(pos: Vector3, _alcance: float, som: String) -> void:
	if ativo and not preso and som in ["pedra", "fogo"] and distancia(pos) < 45.0 and (som == "pedra" or estado != CURIOSO):
		_buscar(pos)

func _escutar(_pos: Vector3, _alcance: float) -> void:
	pass

func _buscar(pos: Vector3) -> void:
	if not ativo or preso or davi.morto:
		return
	_golpe = -1.0
	ocupado = false
	_acao += 1
	_chegou = false
	calma = CALMA
	ultimo = limitar(pos)
	mudar(CURIOSO)
	ir(ultimo, 5.6)
	falar("pingo_pia", 6)
	buscou.emit()

func limitar(p: Vector3) -> Vector3:
	var a := area.grow(-1.0)
	return Vector3(clampf(p.x, a.position.x, a.end.x), p.y, clampf(p.z, a.position.y, a.end.y))

func prender() -> void:
	preso = true
	parar()
	ocupado = false
	_acao += 1
	_golpe = -1.0
	mudar(ROTINA)

func _physics_process(dt: float) -> void:
	super(dt)
	if not ativo:
		return
	t += dt
	if preso:
		return
	_conduzir_golpe(dt)
	var p := davi.global_position
	var dentro := na_area(p) and not davi.morto
	match estado:
		ROTINA:
			if dentro and not manso and distancia(p) < 34.0 and t > 0.6:
				_encarar()
			elif destino == Vector3.INF and not ocupado and olha != Vector3.INF:
				olhar_para(olha, dt)
		ALERTA:
			olhar_para(p, dt)
			if not ocupado and t > _pausa:
				mudar(ATAQUE)
		ATAQUE:
			_atras(p, dentro)
		CURIOSO:
			calma -= dt
			if not _chegou and destino == Vector3.INF:
				_chegou = true
				calma = maxf(calma, SOBRA)
				_farejar()
			if calma <= 0 and not ocupado:
				if dentro and not manso:
					falar("rosnado", 8)
					_pausa = 0.8
					parar()
					mudar(ALERTA)
				else:
					_voltar()
		DESISTE:
			if dentro and not manso and t > 2.5:
				mudar(ATAQUE)
			elif destino == Vector3.INF:
				mudar(ROTINA)

func _encarar() -> void:
	parar()
	_pausa = 1.4
	mudar(ALERTA)
	falar("rugido_novo", 12)
	davi.cam.tremor = maxf(davi.cam.tremor, 0.6)
	_gesto_de_rugir()
	viu.emit()

func _gesto_de_rugir() -> void:
	ocupado = true
	_acao += 1
	var esta := _acao
	anim.speed_scale = 1.45
	anim.play("Rugir", 0.2)
	await get_tree().create_timer(2.1, false, true).timeout
	if esta == _acao and is_inside_tree():
		ocupado = false

## Abaixa a cabeca ate a pedra.
func _farejar() -> void:
	ocupado = true
	_acao += 1
	var esta := _acao
	anim.speed_scale = 0.75
	anim.play("Golpe", 0.2)
	await get_tree().create_timer(1.5, false, true).timeout
	if esta == _acao and is_inside_tree():
		ocupado = false

func _atras(p: Vector3, dentro: bool) -> void:
	if ocupado:
		return
	if not dentro:
		_voltar()
	elif Nivel.paz():                                 # no Passeio ele so acompanha
		if distancia(p) > 5.5:
			ir(limitar(p), 2.4)
		else:
			parar()
			olhar_para(p, 0.016)
	elif _acerta():
		golpear("rosnado")
		_depois_do_bote()
	else:
		ir(limitar(p), dados.ataque * Nivel.rapidez())

## Depois de morder ele recua um pouco: da tempo de pegar a pedra.
func _depois_do_bote() -> void:
	var esta := _acao
	await get_tree().create_timer(anim.get_animation("Golpe").length + 0.05, false, true).timeout
	if esta == _acao and is_inside_tree() and ativo and estado == ATAQUE:
		_voltar()

func _voltar() -> void:
	mudar(DESISTE)
	ir(Vector3(casa.x, 0, casa.y), 3.0)
