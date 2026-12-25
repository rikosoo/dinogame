class_name Quarta
extends Imitadora
## A do quarto berco. Aprendeu a voz de Davi. Pedra e motor nao a enganam mais: ela so vai atras de voz,
## e a cada vez que ouve a mesma fita perde a paciencia mais cedo.

const VOZES := ["davi_imitado", "voz_imitada", "radio_socorro", "lia_chama", "lia_vem"]

signal desprezou                                      # ouviu uma pedra ou uma maquina e nao ligou

var fala_som := "davi_imitado"
var fala := "— Davi Moura."
var cada := Vector2(11, 17)                           # segundos entre uma fala e outra
var fiel := ""                                        # a voz de que ela nunca se cansa
var conhece := {}                                     # fita -> quantas vezes ja foi atras dela
var _fita_em := Vector3.INF
var _atras := 0.0                                     # ha quanto tempo esta com a fita

func recolher(p: Vector3) -> void:
	super(p)
	_fita_em = Vector3.INF
	conhece.clear()
	_voz_t = 3.0

func _distrair(pos: Vector3, alcance: float, som: String) -> void:
	if estado == MATA or davi.morto:
		return
	if not som in VOZES:
		if som != "fogo" and distancia(pos) < alcance:
			desprezou.emit()
		return
	if distancia(pos) > alcance:
		return
	if _fita_em.distance_to(pos) > 1.0:
		_fita_em = pos
		_atras = 0.0
		conhece[som] = conhece.get(som, 0) + 1
	if som != fiel and _atras > [99.0, 99.0, 7.0, 3.0][mini(conhece[som], 3)]:      # a mesma voz, de novo: larga e volta
		return
	ensurdecida = 2.6
	surdez = 0.4
	_seguir(pos, estado == CACA)

func _physics_process(dt: float) -> void:
	if _fita_em != Vector3.INF and distancia(_fita_em) < 1.8:
		_atras += dt
	super(dt)

func _vozes(dt: float) -> void:
	if estado == CACA or estado == MATA or estado == DORME:
		return
	_voz_t -= dt
	_ruido_t -= dt
	if _voz_t < 0:
		_voz_t = _rng.randf_range(cada.x, cada.y)
		_ruido_t = 5.0
		falar(fala_som, 6)
		disse.emit(fala)
	elif _ruido_t < 0:
		_ruido_t = _rng.randf_range(4, 9)
		falar("estalo" if _rng.randf() < 0.65 else "respiro", -4)
