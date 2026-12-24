class_name Rex
extends Predador
## O dono do campo aberto. Faz a ronda, investiga barulho e luz, avisa rugindo e so entao persegue.
## Nao entra entre as arvores: a mata e o refugio.

signal rugiu
signal saiu

var campo := Rect2(-52, -3, 104, 41)    # x, z por onde o corpo passa; o focinho vai 6 m alem
var ronda: Array[Vector3] = []
var _i := 0
var fora := Callable()          # (posicao) -> posicao fora das construcoes
var _parada := 0.0
var _cego := 0.0

## Em plena perseguicao so o fogo e uma voz desviam o T. rex, e se o jogador nao estiver perto demais.
func _distrair(pos: Vector3, alcance: float, som: String) -> void:
	if estado == DESISTE or estado == ALERTA:
		return
	if estado == ATAQUE:
		if ocupado or som in ["pedra", "agua"] or distancia(davi.global_position) < 9 or pos.distance_to(davi.global_position) < 7:
			return
		super(pos, alcance, som)
		if distraido > 0:
			parar()
			mudar(CURIOSO)
		return
	super(pos, alcance, som)

func entrar(p: Vector3, pontos: Array[Vector3]) -> void:
	ronda = pontos
	_i = 0
	_parada = 0
	ativar(p, pontos[0])

func limitar(p: Vector3) -> Vector3:
	p = Vector3(clampf(p.x, campo.position.x, campo.end.x), 0, clampf(p.z, campo.position.y, campo.end.y))
	return fora.call(p) if fora.is_valid() else p

func _physics_process(dt: float) -> void:
	super(dt)
	if not ativo:
		return
	t += dt
	_conduzir_golpe(dt)
	if estado != DESISTE:
		perceber(dt)
	match estado:
		ROTINA:
			if atencao >= 1.0:
				_alertar()
			elif atencao > 0.35 and ultimo != Vector3.INF:
				parar()
				mudar(CURIOSO)
			elif destino == Vector3.INF:
				_parada -= dt
				if _parada <= 0:
					if _i >= ronda.size():
						recolher()
						saiu.emit()
						return
					ir(limitar(ronda[_i]) if ronda[_i].x > campo.position.x and ronda[_i].x < campo.end.x else ronda[_i], dados.ronda)
					_i += 1
					_parada = 2.8           # cheira o ar no fim de cada trecho
		CURIOSO:
			if atencao >= 1.0:
				_alertar()
			elif atencao < 0.12:
				_parada = 1.0
				parar()
				mudar(ROTINA)
			elif t > 1.4:
				var alvo := limitar(ultimo)
				if distancia(alvo) > 7.0:
					ir(alvo, dados.ronda * 0.85)
				else:
					parar()
					olhar_para(ultimo, dt)
			else:
				olhar_para(ultimo, dt)
		ALERTA:
			olhar_para(davi.global_position, dt)
			if not ocupado:
				_cego = 0
				mudar(ATAQUE)
		ATAQUE:
			_cacar(dt)
		DESISTE:
			if not ocupado and t > 3.0:
				atencao = 0
				if destino == Vector3.INF and t < 4.0:
					ir(ronda[-1], dados.ronda)
				elif destino == Vector3.INF:
					recolher()
					saiu.emit()
				elif t > 14.0:              # volta a prestar atencao no caminho de saida
					parar()
					_i = ronda.size() - 1
					_parada = 0
					mudar(ROTINA)

func _alertar() -> void:
	parar()
	mudar(ALERTA)
	davi.cam.tremor = 1.3
	agir("Rugir", "rugido", 12)
	rugiu.emit()

func _cacar(dt: float) -> void:
	if ocupado:
		return
	var p := davi.global_position
	var d := distancia(p)
	_cego = 0.0 if vendo or d < 9 else _cego + dt
	if _cego < 1.5:
		ultimo = p
	var alvo := limitar(ultimo)
	if davi.morto:
		mudar(DESISTE)
		parar()
	elif _acerta() and _linha_livre(p):
		golpear("rosnado")
	elif t > dados.folego or _cego > 5.0 or (distancia(alvo) < 2.0 and d > dados.alcance):
		parar()                             # cansou, perdeu de vista ou chegou na mata
		mudar(DESISTE)
		agir("Rugir", "rugido", 6)
		davi.cam.tremor = maxf(davi.cam.tremor, 0.8)
	else:
		ir(alvo, dados.ataque * Nivel.rapidez())
