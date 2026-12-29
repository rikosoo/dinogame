class_name Mansos
extends Node3D
## Tres Parassaurolofos ao lado de onde Davi comeca: a primeira coisa viva que ele encontra nao quer machuca-lo.
## Nao fogem de gente. O filhote chega perto de quem fica calmo, e come da mao. Vem uma vez, e volta para a mae.

const CENTRO := Vector2(-60, 69.5)
const LONGE := 95.0
const VISITA := 26.0             # segundos de curiosidade; depois, so se forem ate ele

var campo: Node3D
var grupo: Array[Vulto] = []
var pontos: Array[Ponto] = []
var _pasto := [2.0, 4.0, 1.0]
var _medo := 0.0
var _visita := 0.0               # ha quanto tempo o filhote anda atras dele
var _rng := RandomNumberGenerator.new()

func montar(c: Node3D) -> void:
	campo = c
	_rng.seed = 32
	for i in 3:
		var a := i * 2.2 + 0.4
		var v: Vulto = campo._novo("parasaurolophus", Vector3(CENTRO.x + cos(a) * 3.6, 0, CENTRO.y + sin(a) * 3.0), [0.98, 0.88, 0.46][i])
		v.desviar = campo.desviar
		v.corpo = 0.9 * v.scale.x
		v.forca = 0.3
		v.colocar(campo.desviar(v.global_position, 1.3), Vector3(Mundo.INICIO.x, 0, Mundo.INICIO.y + i * 8.0 - 4.0))
		grupo.append(v)
		var n := Ponto.criar(self, v.global_position, "Segure para dar folhas ao filhote" if i == 2 else "Segure para fazer carinho", 0.9)
		n.alcance = 2.4 if i == 2 else 3.4
		n.cede = true
		n.usado.connect(_usou.bind(i))
		pontos.append(n)
	Ruido.distracao.connect(_ouvir)

func _ouvir(pos: Vector3, alcance: float, som: String) -> void:
	if som in Fauna.CARNIVOROS and grupo[0].visible and grupo[0].distancia(pos) < alcance * 1.5:
		_medo = 12.0
		grupo[0].falar("alarme", 6)
		for v in grupo:
			var fora := ((v.global_position - pos) * Vector3(1, 0, 1)).normalized()
			_livre(v)
			v.ir(_bom(v.global_position + fora * 13.0), v._d.correr * 0.8)

func _livre(v: Vulto) -> void:
	v.ocupado = false
	v._acao += 1

## Fora dos troncos, e fora da estrada.
func _bom(p: Vector3) -> Vector3:
	p.z = minf(p.z, 74.5)
	return campo.desviar(p, 1.2)

func _usou(i: int) -> void:
	var v := grupo[i]
	pontos[i].progresso = 0.0
	pontos[i].ativo = false
	_livre(v)
	v.parar()
	if i == 2:
		_visita = maxf(_visita, VISITA - 8.0)      # comeu: ja pode voltar
		v.agir("Baixar", "mastiga", 0)
		campo._dizer("manso", "Ele come da sua mão e encosta o focinho no seu braço.")
	else:
		v.agir("Alerta", "trombone", -2)
		campo._dizer("manso2", "Ela fecha os olhos e canta baixo. O peito inteiro vibra.")
	if Caderno.visto["parasaurolophus"] < 0.6:
		Caderno.observar("parasaurolophus", 0.3)
	_pasto[i] = 6.0

func vigiar(dt: float, p: Vector3) -> void:
	var perto := Vector2(p.x, p.z).distance_to(CENTRO) < LONGE
	if perto != grupo[0].visible:
		for v in grupo:
			v.visible = perto
			v.solido(perto)
			v.process_mode = Node.PROCESS_MODE_INHERIT if perto else Node.PROCESS_MODE_DISABLED
	for n in pontos:
		n.ativo = n.ativo and perto
	if not perto:
		return
	_medo -= dt
	var calmo: bool = campo.davi.mov.velocidade() < 2.4 and not campo.davi.morto
	for i in 3:
		var v := grupo[i]
		var n := pontos[i]
		n.global_position = v.global_position + v.frente() * 1.5 * v.scale.x + Vector3.UP * 0.9
		n.ativo = _medo <= 0 and not v.ocupado and not campo.em_perigo()
		_pasto[i] -= dt
		var d := v.distancia(p)
		if _medo > 0 or v.ocupado:
			continue
		if i == 2 and _visita >= VISITA and _visita < 900.0:      # matou a curiosidade: volta para junto da mae
			_visita = 999.0
			_pasto[i] = 9.0
			v.ir(_bom(Vector3(CENTRO.x + 1.5, 0, CENTRO.y - 3.0)), 1.5)
			continue
		if i == 2 and _visita < VISITA and d < 19.0:
			_visita += dt
		if i == 2 and _visita < VISITA and calmo and d < 19.0 and d > 2.3 and _pasto[i] < 0 and Vector2(p.x, p.z).distance_to(CENTRO) < 20.0:      # curioso: vem ver quem chegou
			var de := ((v.global_position - p) * Vector3(1, 0, 1)).normalized()
			v.ir(campo.desviar(p + de * 2.0, 0.6), 1.1)
			continue
		if d < 4.0 or i == 2 and d < 2.6:
			v.parar()
			var g := p - v.global_position
			v.rotation.y = rotate_toward(v.rotation.y, atan2(-g.x, -g.z), dt * 0.9)
			continue
		if v.destino != Vector3.INF or _pasto[i] > 0:
			continue
		_pasto[i] = _rng.randf_range(2.5, 6.0)
		if _rng.randf() < 0.6:
			v.agir("Baixar", "mastiga", -6)
		else:
			var a := _rng.randf() * TAU
			v.ir(_bom(Vector3(CENTRO.x + cos(a) * 5.0, 0, CENTRO.y + sin(a) * 4.0)), v._d.andar)
