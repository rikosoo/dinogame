class_name Cobras
extends Node3D
## Sanajeh, a cobra do Cretaceo: dorme enrolada na beira da agua. Nao fere ninguem: ergue-se, silva e, se a pessoa insiste,
## da um bote que nao acerta e foge para a agua. As que guardam ovos nao saem do lugar.

enum {ENROLADA, AVISO, FOGE, LONGE}
## As do lago da floresta: [onde dorme, para onde foge, tamanho, guarda ovos]
const LAGO := [[Vector2(26.6, -21.6), Vector2(19, -26), 1.0, false], [Vector2(0.6, -16.8), Vector2(6, -23), 0.9, true], [Vector2(-21.4, -27.6), Vector2(-12, -27), 1.1, false], [Vector2(19.0, -36.8), Vector2(12, -30), 0.95, false]]
const VE := 5.2
const PERTO := 2.0
const SOME := 62.0

var c: Node3D
var agua := 0.0
var _avisou := false
var todas: Array[Dictionary] = []                    # {v, casa, refugio, ovos, modo, t, bote}

## Em volta delas a planta some: uma cobra que ninguem ve nao avisa ninguem.
static func limpo(q: Vector2) -> bool:
	return LAGO.any(func(c: Array) -> bool: return q.distance_to(c[0]) < 3.6)

## lista: [onde dorme, para onde foge, tamanho, guarda ovos]
static func criar(cena: Node3D, nivel: float, lista: Array) -> Cobras:
	var n := Cobras.new()
	n.c = cena
	n.agua = nivel
	cena.add_child(n)
	for de: Array in lista:
		var q := [n._livre(de[0]), de[1], de[2], de[3]]
		var v: Vulto = cena._novo("sanajeh", Vector3(q[0].x, 0, q[0].y), q[2])
		v.altura = n._chao
		v.desviar = cena.desviar
		v.corpo = 0.3
		v.giro = 2.6
		v.colocar(Vector3(q[0].x, 0, q[0].y), Vector3(q[0].x + 3.0, 0, q[0].y + 1.0))
		if q[3]:
			var g := Node3D.new()
			n.add_child(g)
			g.position = Vector3(q[0].x, n._chao(q[0].x, q[0].y) + 0.02, q[0].y)
			for k in 5:
				var o := Kit.modelo("Ovo")
				o.scale = Vector3.ONE * 0.55
				o.position = Vector3(cos(k * 1.35) * 0.13 * float(k > 0), 0.05, sin(k * 1.35) * 0.13 * float(k > 0))
				o.rotation = Vector3(1.2, k * 1.7, 0.3)
				g.add_child(o)
		n.todas.append({"v": v, "casa": q[0], "refugio": q[1], "ovos": q[3], "modo": ENROLADA, "t": 0.0, "bote": false})
	return n

## O ponto seco mais perto, sem pedra nem tronco em cima.
func _livre(p: Vector2) -> Vector2:
	for k in 220:
		var q := p + Vector2.from_angle(k * 0.8) * k * 0.022
		if c.altura(q.x, q.y) > agua + 0.08 and c.desviar(Vector3(q.x, 0, q.y), 1.1).distance_to(Vector3(q.x, 0, q.y)) < 0.01:
			return q
	return p

## Na agua ela nada com o corpo a tona.
func _chao(x: float, z: float) -> float:
	return maxf(c.altura(x, z), agua - 0.05)

func _avisar() -> void:
	if not _avisou:
		_avisou = true
		c.legenda.emit("Uma cobra. Ela só está avisando: dê dois passos para trás.", 4.5)

func _nada(v: Vulto) -> bool:
	return c.altura(v.global_position.x, v.global_position.z) < agua - 0.04

func _physics_process(dt: float) -> void:
	var p: Vector3 = c.davi.global_position
	for q in todas:
		var v: Vulto = q.v
		var d := v.distancia(p)
		var perto := d < SOME
		if perto != v.visible:
			v.visible = perto
			v.process_mode = Node.PROCESS_MODE_INHERIT if perto else Node.PROCESS_MODE_DISABLED
		if not perto:
			if q.modo != ENROLADA:                    # quando ninguem esta olhando, ela volta
				_voltar(q, true)
			continue
		q.t += dt
		if v.destino != Vector3.INF and _nada(v):
			v.passo = "Nadar"
			if c.get("_lago_mat") and int(q.t * 2.0) != int((q.t - dt) * 2.0):
				c.onda(v.global_position, 0.35)
		else:
			v.passo = ""
		match q.modo:
			ENROLADA:
				if d < VE and not c.davi.morto:
					q.modo = AVISO
					q.t = 0.0
					q.bote = false
					v.ocupado = false
					v.agir("Alerta", "cobra_silvo", 2)
					_avisar()
			AVISO:
				var g := p - v.global_position
				if not q.bote:
					v.rotation.y = rotate_toward(v.rotation.y, atan2(-g.x, -g.z), dt * 3.0)
				if d < PERTO and q.t > 0.9 and not q.bote:      # o bote sempre para antes
					q.bote = true
					q.t = 0.0
					v.ocupado = false
					v.agir("Golpe", "cobra_silvo", 5)
					c.davi.cam.tremor = maxf(c.davi.cam.tremor, 0.22)
				elif q.bote and q.t > 0.9 or not q.ovos and d < 3.4 and q.t > 2.2:
					if q.ovos:
						q.bote = false
						q.t = -1.0
					else:
						_fugir(q)
				elif d > VE + 1.5 and not v.ocupado:
					q.modo = ENROLADA
				elif not v.ocupado and q.t > 3.4:
					q.t = 0.0
					v.agir("Alerta", "cobra_silvo", 0)
			FOGE:
				if v.destino == Vector3.INF or q.t > 14.0:
					v.parar()
					q.modo = LONGE
					q.t = 0.0
			LONGE:
				if q.t > 20.0 and d > 16.0:
					_voltar(q, false)
				elif d < 2.6 and q.t > 2.0 and not v.ocupado:
					q.t = 0.0
					v.agir("Alerta", "cobra_silvo", 0)

func _fugir(q: Dictionary) -> void:
	var v: Vulto = q.v
	q.modo = FOGE
	q.t = 0.0
	v.ocupado = false
	v._acao += 1
	v.ir(Vector3(q.refugio.x, 0, q.refugio.y), 1.9)

func _voltar(q: Dictionary, ja: bool) -> void:
	var v: Vulto = q.v
	v.ocupado = false
	v._acao += 1
	v.parar()
	q.modo = ENROLADA
	q.t = 0.0
	if ja:
		v.colocar(Vector3(q.casa.x, 0, q.casa.y), Vector3(q.casa.x + 3.0, 0, q.casa.y + 1.0))
	else:
		v.ir(Vector3(q.casa.x, 0, q.casa.y), 0.7)
