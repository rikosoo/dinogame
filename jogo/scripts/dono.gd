class_name Dono
extends Cacador
## O T. rex da cidade. Vem quando os pequenos gritam ou quando algo toca, e nao alcanca quem esta no fundo
## de um predio. De perto ele abaixa a cabeca: enxerga por baixo das marquises e pelas vitrines.
## Quem esta dentro so e mordido por uma janela: ele para na frente dela, abaixa o corpo e enfia a cabeca no vao.

const LONGE := 4.7               # do peito ao parapeito, antes do bote
const PERTO := 3.4               # e com a cabeca la dentro
const FUNDO := 3.7               # ate onde os dentes chegam depois da janela

var abrigado := Callable()      # (posicao) -> bool
var vao := Callable()           # (posicao) -> [meio da janela, para dentro, largura], ou [] se nao ha janela aberta por perto
var _janela: Array = []         # a janela do bote em curso
var _corte := 0.0
var _feriu := false
var _vai := []                  # janela para onde vai espiar, sem ter visto ninguem
var _inclina := 0.0
var _mirando := false            # de frente para uma janela: ali pode chegar perto
var _tempo_vai := 0.0
var _rapidez_vai := 4.5

func seguro(p: Vector3) -> bool:
	return abrigado.is_valid() and abrigado.call(p)

func usar_regra(r: String) -> void:
	dados = dados.duplicate()
	dados.regra = r

func _linha_livre(p: Vector3) -> bool:
	if seguro(p):
		return false
	var olho := lerpf(1.7, dados.altura_olhos, clampf((distancia(p) - 9.0) / 14.0, 0, 1))
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * olho, p + Vector3.UP * (0.8 if davi.mov.agachado else 1.4), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _acerta() -> bool:
	return not seguro(davi.global_position) and _vao_de(davi.global_position).is_empty() and super()

func _vao_de(p: Vector3) -> Array:
	return vao.call(p) if vao.is_valid() else []

## Quem esta abrigado nao tem cheiro nem vulto: so o barulho conta.
func perceber(dt: float) -> void:
	if not seguro(davi.global_position):
		super(dt)
		return
	vendo = false
	distraido = maxf(0.0, distraido - dt)
	atencao = clampf(atencao - (0.0 if distraido > 0 else 0.10) * dt, 0.0, 0.75)

func recolher() -> void:
	super()
	_janela = []
	_vai = []
	_inclinar(0.0, 1.0)

func na_janela() -> bool:
	return not _janela.is_empty()

## Vai ate a janela e enfia a cabeca, mesmo sem ter visto ninguem. So machuca quem estiver exposto.
func espiar(j: Array, tempo := 9.0, rapido := 4.5) -> void:
	if not j.is_empty() and not na_janela():
		_rapidez_vai = rapido
		_vai = j
		_tempo_vai = tempo

## Leva o bicho para a frente da janela. Devolve true quando ja esta no lugar e de frente.
func _posicionar(j: Array, dt: float, rapido: float) -> bool:
	var q: Vector3 = j[0] - j[1] * LONGE
	if distancia(q) > 0.7:
		ir(q, rapido)
		return false
	parar()
	_mirando = true
	global_position = global_position.move_toward(Vector3(q.x, global_position.y, q.z), dt * 2.6)
	olhar_para(j[0] + j[1] * 4.0, dt * 2.8)
	return frente().dot(j[1]) > 0.985 and distancia(q) < 0.12

func bote(j: Array) -> void:
	parar()
	_janela = j
	_vai = []
	_corte = 0.0
	_feriu = false
	ocupado = true
	_acao += 1
	anim.speed_scale = 1.0
	anim.play("Golpe", 0.08)
	falar("rugido", 8)
	voz.stream = Kit.som("rugido_curto")
	voz.play()
	davi.cam.tremor = maxf(davi.cam.tremor, clampf(1.4 - distancia(davi.global_position) / 14.0, 0.0, 1.0))

func _no_vao(dt: float) -> void:
	_corte += dt
	var j := _janela
	var fim := anim.get_animation("Golpe").length
	var entra := smoothstep(0.34, 0.58, _corte) * (1.0 - smoothstep(fim - 0.28, fim, _corte))
	var q: Vector3 = j[0] - j[1] * lerpf(LONGE, PERTO, entra)
	global_position = Vector3(q.x, global_position.y, q.z)
	rotation.y = atan2(-j[1].x, -j[1].z)
	_inclinar(smoothstep(0.0, 0.4, _corte) * (1.0 - smoothstep(fim - 0.2, fim, _corte)), 1.0)
	if not _feriu and _corte >= dados.preparo:
		_feriu = true
		var d: Vector3 = davi.global_position - j[0]
		if not seguro(davi.global_position) and d.dot(j[1]) < FUNDO and absf(d.dot(j[1].cross(Vector3.UP))) < j[2] / 2 + 0.9:
			davi.ferir(Nivel.dano(dados.dano), global_position, dados.regra)
	if _corte >= fim:
		_janela = []
		ocupado = false
		anim.play("Parado", 0.2)

func _inclinar(k: float, passo: float) -> void:
	_inclina = lerpf(_inclina, k, passo)
	if get_child_count() and anim:
		(anim.get_parent() as Node3D).rotation = Vector3(0.16 * _inclina, PI, 0) if anim.get_parent() is Node3D else Vector3.ZERO

## Atras de quem esta la dentro, procura a janela em vez de morder a parede.
func _cacar(dt: float) -> void:
	var j := _vao_de(davi.global_position)
	if j.is_empty() or davi.morto or t > dados.folego or seguro(davi.global_position):
		super(dt)
		return
	if not ocupado and _posicionar(j, dt, dados.ataque * maxf(1.0, Nivel.rapidez())):
		bote(j)

func _physics_process(dt: float) -> void:
	if ativo:
		rugir_ao_aparecer(dt, not na_janela() and _vai.is_empty())
	if na_janela():
		_no_vao(dt)
		return
	_mirando = false
	if not _vai.is_empty() and not cacando() and estado != DESISTE:      # decidido: nada o distrai no caminho
		atencao = minf(atencao, 0.3)
		_parada = 1.0
		if estado != ROTINA:
			mudar(ROTINA)
	super(dt)
	if not ativo:
		return
	if not _vai.is_empty():
		_tempo_vai -= dt
		if cacando() or _tempo_vai < 0:
			_vai = []
		elif not ocupado and _posicionar(_vai, dt, _rapidez_vai):
			bote(_vai)
			return
	if estado == CURIOSO and distraido > 0 and destino != Vector3.INF:      # algo toca: vai depressa
		vel = 5.2
	_afastar_da_parede(dt)

## O focinho fica 4 m a frente dos pes: ele recua ate a cabeca caber na rua.
func _afastar_da_parede(dt: float) -> void:
	if _mirando or not desviar.is_valid() or ocupado and _golpe >= 0:
		return
	var nariz := global_position + frente() * 4.1
	var cabe: Vector3 = desviar.call(nariz, 0.0)
	var sobra := (cabe - nariz) * Vector3(1, 0, 1)
	if sobra.length() > 1.0:
		sobra -= sobra.normalized() * 1.0        # a folga da calcada
		var p: Vector3 = desviar.call(global_position + sobra * minf(1.0, dt * 5.0), corpo)
		global_position = Vector3(p.x, global_position.y, p.z)
