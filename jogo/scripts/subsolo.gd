class_name Subsolo
extends Passagem
## Base dos andares da Genesis: o chao livre vira paredes, teto e a grade por onde a Imitadora anda.

const VERGA := 2.5                                    # altura das passagens

var salas := {}                                       # nome -> [Rect2i em metros, altura do teto]
var vaos: Array[Rect2i] = []
var proibido: Array[Rect2i] = []                      # onde ela nunca entra
var grande := -1                                      # o vao da porta de 3 m
var teto := 5.6
var limites := Rect2i()
var _malha := Caminhos.new()
var _piscas: Array[OmniLight3D] = []
var _falando := false
var apagado := false                                  # a energia caiu

func altura(_x: float, _z: float) -> float:
	return 0.0

func _medir() -> void:
	limites = Rect2i()
	for n: String in salas:
		limites = limites.merge(salas[n][0]) if limites.has_area() else salas[n][0]
	limites = limites.grow(2)
	z_sul = limites.end.y
	z_norte = limites.position.y
	meia = 60.0

func _solida(p: Vector3) -> bool:
	return _malha.solida(p)

func livre(p: Vector3) -> Vector3:
	return _malha.livre(p)

func livre_centro(p: Vector3) -> Vector3:
	return _malha.livre_centro(p)

func rota(de: Vector3, ate: Vector3) -> PackedVector3Array:
	return _malha.rota(de, ate)

func sala_de(p: Vector3) -> String:
	for n: String in salas:
		if Rect2(salas[n][0]).has_point(Vector2(p.x, p.z)):
			return n
	return ""

func _ambiente() -> void:
	_amb.background_mode = Environment.BG_COLOR
	_amb.background_color = Color(0.01, 0.015, 0.018)
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.ambient_light_color = Color(0.34, 0.46, 0.50)
	_amb.ambient_light_energy = 0.80
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.tonemap_exposure = 1.3
	_amb.volumetric_fog_enabled = true
	_amb.volumetric_fog_density = 0.022
	_amb.volumetric_fog_albedo = Color(0.66, 0.76, 0.78)
	_amb.volumetric_fog_anisotropy = 0.4
	_amb.volumetric_fog_length = 32
	_amb.volumetric_fog_ambient_inject = 0.12
	_amb.ssao_enabled = true
	_amb.ssao_radius = 1.0
	_amb.ssao_intensity = 3.0
	_amb.glow_enabled = true
	_amb.glow_intensity = 0.6
	_amb.adjustment_enabled = true
	_amb.adjustment_saturation = 0.92
	_amb.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = _amb
	add_child(we)

func _livre1(x: int, z: int) -> bool:
	for n: String in salas:
		if (salas[n][0] as Rect2i).has_point(Vector2i(x, z)):
			return true
	for r in vaos:
		if r.has_point(Vector2i(x, z)):
			return true
	return false

## As paredes saem do chao livre: onde ele acaba, sobe uma parede, em trechos inteiros.
func _predio() -> void:
	_medir()
	var par := Sala.velho("azulejo", 1)
	var conc := Sala.velho("concreto")
	l._bloco(l, Vector3(limites.get_center().x, -0.2, limites.get_center().y), Vector3(limites.size.x + 2, 0.4, limites.size.y + 2), Sala.velho("concreto", 2))
	for n: String in salas:
		var r := Rect2(salas[n][0])
		l._bloco(l, Vector3(r.get_center().x, salas[n][1] + 0.2, r.get_center().y), Vector3(r.size.x + 0.6, 0.4, r.size.y + 0.6), conc)
	for i in vaos.size():
		var r := Rect2(vaos[i])
		var alto := teto - VERGA
		if i != grande:
			l._bloco(l, Vector3(r.get_center().x, VERGA + alto / 2, r.get_center().y), Vector3(r.size.x, alto, r.size.y), conc)
		else:                                         # a grande e mais alta
			l._bloco(l, Vector3(r.get_center().x, 3.0 + (teto - 3.0) / 2, r.get_center().y), Vector3(r.size.x, teto - 3.0, r.size.y), conc)
	const G := 0.3
	for z in range(limites.position.y, limites.end.y):                          # paredes que olham para norte e sul
		for lado: int in [-1, 1]:
			var de := 999
			for x in range(limites.position.x, limites.end.x):
				var tem := _livre1(x, z) and not _livre1(x, z + lado)
				if tem and de == 999:
					de = x
				elif not tem and de != 999:
					_trecho(de, x, z, lado, false, par, G)
					de = 999
	for x in range(limites.position.x, limites.end.x):
		for lado: int in [-1, 1]:
			var de := 999
			for z in range(limites.position.y, limites.end.y):
				var tem := _livre1(x, z) and not _livre1(x + lado, z)
				if tem and de == 999:
					de = z
				elif not tem and de != 999:
					_trecho(de, z, x, lado, true, par, G)
					de = 999

func _trecho(de: int, ate: int, fixo: int, lado: int, em_z: bool, mat: Material, g: float) -> void:
	var fora := fixo + lado
	var a := float(de)
	var b := float(ate)
	if not (_livre1(fora, de - 1) if em_z else _livre1(de - 1, fora)):      # fecha a quina, sem invadir a passagem
		a -= g
	if not (_livre1(fora, ate) if em_z else _livre1(ate, fora)):
		b += g
	var p := fixo + (1.0 + g / 2 if lado > 0 else -g / 2)
	if em_z:
		l._bloco(l, Vector3(p, teto / 2, (a + b) / 2), Vector3(g, teto, b - a), mat)
	else:
		l._bloco(l, Vector3((a + b) / 2, teto / 2, p), Vector3(b - a, teto, g), mat)

func _grade_dela() -> void:
	var g := _malha.grade
	const C := Caminhos.CELA
	g.region = Rect2i(int(limites.position.x / C), int(limites.position.y / C), int(limites.size.x / C), int(limites.size.y / C))
	g.cell_size = Vector2.ONE * C
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	var chao := {}
	for x in range(limites.position.x - 1, limites.end.x + 1):
		for z in range(limites.position.y - 1, limites.end.y + 1):
			chao[Vector2i(x, z)] = _livre1(x, z)
	for r: Rect2i in proibido:      # aqui ela nunca entra
		for x in range(r.position.x, r.end.x):
			for z in range(r.position.y, r.end.y):
				chao[Vector2i(x, z)] = false
	const F := 0.5
	for x in range(g.region.position.x, g.region.end.x):
		for z in range(g.region.position.y, g.region.end.y):
			for q: Vector2 in [Vector2(-F, -F), Vector2(F, -F), Vector2(-F, F), Vector2(F, F)]:
				if not chao.get(Vector2i(floori(x * C + q.x), floori(z * C + q.y)), false):
					g.set_point_solid(Vector2i(x, z))
					break

func _ocupar(cx: float, cz: float, mx: float, mz: float) -> void:
	const C := Caminhos.CELA
	const F := 0.5
	for x in range(ceili((cx - mx - F) / C), floori((cx + mx + F) / C) + 1):
		for z in range(ceili((cz - mz - F) / C), floori((cz + mz + F) / C) + 1):
			if _malha.grade.is_in_bounds(x, z):
				_malha.grade.set_point_solid(Vector2i(x, z))

func _movel(nome: String, p: Vector3, tam: Vector3, giro := 0.0) -> Node3D:
	_parede(p + Vector3.UP * tam.y / 2, tam, giro)
	var c := absf(cos(giro))
	var s := absf(sin(giro))
	_ocupar(p.x, p.z, (tam.x * c + tam.z * s) / 2, (tam.x * s + tam.z * c) / 2)
	return l._modelo(l, nome, p, Vector3(0, giro, 0))

func _caixa_de(p: Vector3, tam: Vector3, mat: Material) -> void:
	l._bloco(l, p, tam, mat)
	_ocupar(p.x, p.z, tam.x / 2, tam.z / 2)

func _lampada(p: Vector3, cor: Color, e: float, alc: float, sombra := false, pisca := false) -> OmniLight3D:
	var n := l._luz(l, p, cor, e, alc, sombra)
	l._bola(l, p + Vector3.UP * 0.12, 0.07, l._cor(cor, 4.0))
	l._bloco(l, p + Vector3.UP * 0.22, Vector3(0.16, 0.08, 0.16), Sala.velho("escuro"), false)
	if pisca:
		n.set_meta("e", e)
		_piscas.append(n)
	return n

func _nome_de(t: String, p: Vector3, giro: float, cor := Color(0.86, 0.80, 0.62), tam := 0.0055) -> void:
	l._placa(l, tr(t), p, tam, cor, Vector3(0, giro, 0))

func _mancha(p: Vector2, r: float) -> void:
	for k in 5:
		var q := p + Vector2(_rng.randf_range(-r, r), _rng.randf_range(-r, r)) * 0.7
		l._roda(l, Vector3(q.x, 0.004 + k * 0.001, q.y), r * _rng.randf_range(0.3, 0.8), 0.006, l._cor(Color(0.10, 0.012, 0.010), 0.0, 0.25)).scale.z = _rng.randf_range(0.6, 1.3)

## Falas em sequencia: [som, texto, segundos]. Falso se algo interrompeu.
func _conversa(falas: Array) -> bool:
	var esta := _cena
	_falando = true
	for f: Array in falas:
		if f[0] != "":
			davi._tocar(Kit.som(f[0]), -2, 1)
		legenda.emit(f[1], f[2])
		await _esperar(f[2] + 0.3)
		if esta != _cena or not is_inside_tree():
			return false
	_falando = false
	return true

func _piscar() -> void:
	if apagado:
		return
	for i in _piscas.size():
		var falha := fmod(_t + i * 1.7, 4.3 + i) < 0.4 and sin(_t * 55.0) > 0
		_piscas[i].light_energy = _piscas[i].get_meta("e") * (0.25 if falha else 0.95 + 0.05 * sin(_t * 40.0 + i))

func _porta_som(p: Vector3) -> void:
	var s := Kit.fonte3d(self, 40, 2)
	s.position = p + Vector3.UP
	s.stream = Kit.som("porta")
	s.play()
	s.finished.connect(s.queue_free)
