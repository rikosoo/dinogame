class_name Revoo
extends Node3D
## De vez em quando um Quetzalcoatlus cruza o ceu: vem do fundo, chama, passa por cima do jogador e some. Nunca ataca.
## Nao esta no grupo dos animais: ninguem foge dele, e ele nao nota ninguem. O gravador, se ligado, pega a voz.

const PRIMEIRO := [45.0, 90.0]      # segundos ate o primeiro
const ENTRE := [110.0, 230.0]       # e entre um e outro
const LONGE := 135.0                # de onde ele vem, e ate onde vai
const VOA := 14.0                   # metros por segundo
const ALTO := 18.0                  # acima do chao mais alto do caminho

var cena: Regiao
var ave: Planador
var falta := 60.0
var passando := false
var passadas := 0
var _de := Vector3.ZERO
var _ate := Vector3.ZERO
var _t := 0.0
var _chamou := 0
var _outra := false                 # uma cena de cinema esta rodando
var _r := RandomNumberGenerator.new()

static func criar(c: Regiao) -> Revoo:
	var r := Revoo.new()
	r.cena = c
	c.add_child(r)
	return r

## So onde ha ceu, e onde ele ainda nao e a ameaca da missao.
static func serve(c: Regiao) -> bool:
	return c is Campo or c is Vale and not c is Travessia or c.get_script() in [Aldeia, Planicie, Cidade, Centro, Pantano, Antenas, Gelo, Aurora]

func _ready() -> void:
	_r.randomize()
	falta = _r.randf_range(PRIMEIRO[0], PRIMEIRO[1])
	cena.cinema.connect(func(sim: bool) -> void: _outra = sim)

func _physics_process(dt: float) -> void:
	if passando:
		_voar(dt)
		return
	falta -= dt
	if falta < 0.0:
		var d := cena.davi
		if _outra or not d or d.morto or not d.controle or cena.has_method("em_perigo") and cena.em_perigo():
			falta = 8.0                              # agora nao: tenta daqui a pouco
			return
		passar()

func _criar_ave() -> void:
	ave = Planador.new()
	add_child(ave)
	ave.iniciar("quetzalcoatlus", cena.altura, cena.davi.cam, 1.55)
	ave.remove_from_group("animais")
	ave.preparar(cena.davi)
	ave.manso = true
	ave.set_physics_process(false)
	ave.vida.free()
	ave.vida = null
	ave.anim.stop()
	ave.voz.max_distance = 260.0
	ave.voz.unit_size = 26.0

## Vem de onde o jogador esta olhando, um pouco de lado, e passa quase por cima.
func passar() -> void:
	if not ave:
		_criar_ave()
	var d := cena.davi
	var p := d.global_position
	var vem := Vector3.ZERO
	var lado := Vector3.ZERO
	var chao := INF
	for n in 12:                                     # a primeira direcao sem montanha no caminho, perto de onde ele olha
		var a: float = d.cam.yaw + _r.randf_range(-0.45, 0.45) * (1.0 + n * 0.55)
		var vem_ := Vector3(-sin(a), 0, -cos(a))
		var lado_ := vem_.cross(Vector3.UP) * _r.randf_range(5.0, 14.0) * (1.0 if _r.randf() < 0.5 else -1.0)
		var alto := p.y
		for k in 49:
			var q := p + lado_ + vem_ * lerpf(LONGE, -LONGE, k / 48.0)
			var h: float = cena.altura(q.x, q.z)
			if is_finite(h):
				alto = maxf(alto, h)
		if alto < chao:
			chao = alto
			vem = vem_
			lado = lado_
		if chao < p.y + 20.0:
			break
	if chao > p.y + 45.0:                            # cercado de montanhas: fica para depois
		falta = 20.0
		return
	_de = Vector3(p.x, chao + ALTO + 6.0, p.z) + lado + vem * LONGE
	_ate = Vector3(p.x, chao + ALTO + 12.0, p.z) + lado - vem * LONGE
	_t = 0.0
	_chamou = 0
	passando = true
	passadas += 1
	ave.visible = true
	ave.global_position = _de
	ave.rotation.y = atan2(vem.x, vem.z)
	ave.reset_physics_interpolation()

func _voar(dt: float) -> void:
	_t += dt
	var u := _t * VOA / (LONGE * 2.0)
	if u >= 1.0:
		_sumir()
		return
	var antes := ave.global_position
	var p := _de.lerp(_ate, u)
	p.y -= sin(u * PI) * 6.0                         # desce um pouco para olhar, e volta a subir
	ave.global_position = p
	var v := p - antes
	# bate as asas em series, e plana entre elas
	var bate := 0.12 + 0.75 * smoothstep(0.1, 0.6, sin(_t * 0.95))
	ave._bate += dt * (1.5 + bate * 4.5)
	ave._posar(bate, clampf(-v.y / maxf(v.length(), 0.001), -0.4, 0.4))
	if _chamou == 0 and u > 0.27:                    # longe ainda: da tempo de olhar para cima
		_chamou = 1
		ave.falar("matraca", 7)
		ave.voz.pitch_scale = 0.72
	elif _chamou == 1 and u > 0.46:
		_chamou = 2
		ave.falar_asas()
	elif _chamou == 2 and u > 0.66:
		_chamou = 3
		ave.falar("matraca", 4)
		ave.voz.pitch_scale = 0.66

func _sumir() -> void:
	passando = false
	ave.visible = false
	falta = _r.randf_range(ENTRE[0], ENTRE[1])
