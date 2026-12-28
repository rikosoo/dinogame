class_name Campo
extends Regiao
## Noite na Floresta dos Sussurros: mata, campo com nevoa, charco de arvores mortas e a torre.
## A trilha principal vai de z = +92 ate z = -92; as estradas a oeste e a leste levam a vila, a clareira,
## a charneca e a estacao de escuta. A geografia esta em Mundo, e o que ha em cada lugar, em Lugares.

signal salvar                    # segurou E numa estaca acesa
signal lugar(nome: String)       # chegou a um lugar pela primeira vez

const LIM := Mundo.LIM
const PASSO := 1.6               # malha do terreno

const LAGO := Mundo.LAGO
const POSTO := Mundo.POSTO

var torre := Vector3.ZERO
var posto := Posto.new()
var _patamar := NAN              # altura do chao em volta do posto
var _r1 := FastNoiseLite.new()
var _r2 := FastNoiseLite.new()
var _insetos: AudioStreamPlayer
var _calado := 0.0
var bando := Bando.new()
var _raptores: Array[Predador] = []
var _rapt_prox := 6.0
var _rapt_olhado := 0.0
var _rapt_ativo: Predador
var _rex: Rex
var _ptero: Predador
var _espino: Espino
var _filhotes: Array[Vulto] = []
var _pasto := 0.0
var cerca_lago: StaticBody3D       # quem esta na balsa passa
var agua := NAN                  # altura da superficie do lago
var _tensao: AudioStreamPlayer
var _obst := {}                  # troncos e pedras em celulas de 4 m, para os animais desviarem
var _seguro := 92.0              # z do ultimo ponto seguro
var _dica := {}
var _lampada: OmniLight3D
var _troncos: Array[Vector2] = []
var lugares := Lugares.new()
var fauna := Fauna.new()
var cabecas := Cabecas.new()
var retratos := Retratos.new()                   # a secundaria O Album de Otto
var lembrancas := Lembrancas.new()               # a secundaria A Casa Que Ele Ronda
var sinais := Sinais.new()
var cobras: Cobras
var iris := Iris.new()
var sacos := Sacos.new()                         # a secundaria Cabeca Dura
var licoes := Licoes.new()
var marcado := false             # o abrigo foi escolhido numa estaca
var _caindo := false
var _seco := true
var _volta_rex := 75.0
var _salva_vidas: Vulto
var abrigo := Vector2.INF       # ponto seguro fora da trilha
var _niveis: Array[float] = []  # altura de cada terreno aplainado
var _niveis_t: Array[float] = []             # o chao das tres torres
var _alturas := PackedFloat32Array()
var _na_vila := false           # a cacada em curso e fora da trilha
var _bando_antes := false
var _t_leste := 7.0
var _n_itens := 0
var _n_extras := 0
var mansos := Mansos.new()
var _socorro := 6.0
var _firme := [Vector3.INF, Vector3.INF]  # ultimos lugares onde deu para ficar de pe
var _t_firme := 0.0
var _t_preso := 0.0
var _onde_preso := Vector3.INF
var _atraiu := 0.0               # o quanto a correria ja chamou o bando
var _tregua := 20.0              # ao nascer e renascer, ninguem ataca por alguns segundos

const FUNDO := -7.9                            # o chao do vale atras da torre
const BARRANCO := -91.5                         # dali para baixo nao se sobe mais
const RUMO := -1.79                             # olhando pela estrada, para a placa

func trilha(z: float) -> float:
	return Mundo.trilha(z)

func altura(x: float, z: float) -> float:
	var h := _r1.get_noise_2d(x, z) * 5.0 + _r2.get_noise_2d(x, z) * 0.5
	var campo := smoothstep(-12.0, 4.0, z) * (1.0 - smoothstep(36.0, 50.0, z))
	h = lerpf(h, h * 0.35 - 0.9, campo)
	h -= 1.6 * smoothstep(-52.0, -40.0, z) * (1.0 - smoothstep(-22.0, -12.0, z))      # charco
	h += 7.0 * smoothstep(-58.0, -90.0, z)                                              # colina da torre
	var d := absf(x - trilha(z))
	h = lerpf(h - 0.18, h, smoothstep(0.6, 2.4, d))
	h += pow(maxf(0.0, maxf(absf(x) - 150.0, z) - 88.0) / 16.0, 2.0) * 9.0                     # encosta que fecha o mapa
	if not is_nan(agua):
		h = _escavar(h, x, z)
	h -= 14.0 * smoothstep(-89.0, -101.0, z)                                            # atras da torre, o barranco para o vale
	if not is_nan(_patamar):
		h = lerpf(_patamar, h, smoothstep(1.5, 8.0, _do_posto(x, z)))
	if absf(x) > 42:
		for i in _niveis.size():
			var pl: Array = Mundo.PLANOS[i]
			var d2 := Vector2(x, z).distance_to(pl[0])
			if d2 < pl[1] + 14.0:
				h = lerpf(_niveis[i], h, smoothstep(pl[1], pl[1] + 14.0, d2))
	if absf(x) > 185:
		for i in _niveis_t.size():
			var d3 := Vector2(x, z).distance_to(Mundo.TORRES[i])
			if d3 < 18.0:
				h = lerpf(_niveis_t[i], h, smoothstep(8.0, 18.0, d3))
	return h

## O lago: [distancia ao centro, em raios; metros de agua]. Um braco raso alaga a trilha.
func _lago(x: float, z: float) -> Vector2:
	var o := _r2.get_noise_2d(x * 0.6, z * 0.6) * 0.14
	var e := Vector2((x - LAGO.x) / 16.0, (z - LAGO.y) / 10.0).length() + o
	var v := Vector2((x + 8.0) / 12.5, (z - LAGO.y) / 7.0).length() + o
	return Vector2(minf(e, v), maxf(3.4 * (1.0 - smoothstep(0.35, 1.0, e)), 0.46 * (1.0 - smoothstep(0.66, 1.0, v))))

func fundura(x: float, z: float) -> float:
	return _lago(x, z).y if x > -24 and x < 30 and z > -40 and z < -14 else 0.0

func _escavar(h: float, x: float, z: float) -> float:
	var l := _lago(x, z)
	h = lerpf(maxf(h, agua + 0.10), h, smoothstep(1.35, 1.9, l.x))      # margem sempre acima da agua
	return lerpf(h, agua - l.y, 1.0 - smoothstep(0.98, 1.12, l.x))

func molhado(p: Vector3) -> bool:
	return p.y < agua and fundura(p.x, p.z) > 0.05

func _encher_lago() -> void:
	add_to_group("lago")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in range(-26, 32):
		for j in range(-42, -12):
			if _lago(i + 0.5, j + 0.5).x < 1.2:
				for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
					st.add_vertex(Vector3(i + q[0], agua, j + q[1]))
	_criar_agua()
	st.set_material(_lago_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# daqui para o fundo ninguem passa a pe
	var c := StaticBody3D.new()
	cerca_lago = c
	c.collision_layer = 8
	add_child(c)
	var borda: Array[Vector2] = []
	for i in 40:
		var dir := Vector2.from_angle(TAU * i / 40.0)
		var r := 1.0
		while fundura(LAGO.x + dir.x * (r + 0.2), LAGO.y + dir.y * (r + 0.2)) > 1.3:
			r += 0.2
		borda.append(LAGO + dir * r)
	for i in 40:
		var a := borda[i]
		var b := borda[(i + 1) % 40]
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(a.distance_to(b) + 0.2, 6, 0.4)
		f.shape = s
		f.position = Vector3((a.x + b.x) / 2, agua, (a.y + b.y) / 2)
		f.rotation.y = -(b - a).angle()
		c.add_child(f)

## Distancia ate as paredes do posto (0 dentro).
func _do_posto(x: float, z: float) -> float:
	return Vector2(maxf(0, absf(x - POSTO.x) - Posto.LX), maxf(0, absf(z - POSTO.y) - Posto.LZ)).length()

## Distancia ate o caminho de terra que liga a trilha a porta.
func _do_caminho(x: float, z: float) -> float:
	var a := Vector2(trilha(POSTO.y - 4), POSTO.y - 4)
	var b := Vector2(POSTO.x - Posto.LX - 1, POSTO.y)
	var p := Vector2(x, z + sin(x * 0.35) * 0.9)
	return minf(p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)), Mundo.da_estrada(x, z))

## O corpo do T. rex nao cabe a menos de 2,6 m das paredes. Atras do posto e mata: ele so passa pela frente.
func _fora_do_posto(p: Vector3) -> Vector3:
	var mx := Posto.LX + 2.6
	var norte := POSTO.y - Posto.LZ - 2.6
	if absf(p.x - POSTO.x) >= mx or p.z <= norte:
		return p
	var oeste := p.x - (POSTO.x - mx)
	var leste := POSTO.x + mx - p.x
	var cima := p.z - norte
	if cima <= minf(oeste, leste):
		return Vector3(p.x, p.y, norte)
	return Vector3(POSTO.x + (-mx if oeste < leste else mx), p.y, p.z)

func _rodear_posto(de: Vector3, ate: Vector3) -> Vector3:
	if not _corta_posto(de, ate):
		return ate
	if _corta_posto(de, de):                      # encostou na parede: primeiro se afasta
		return _fora_do_posto(de)
	var melhor := ate
	var menor := INF
	for i in 2:
		var q: Array[Vector3] = [Vector3(POSTO.x - Posto.LX - 3.4, 0, POSTO.y - Posto.LZ - 3.4), Vector3(POSTO.x + Posto.LX + 3.4, 0, POSTO.y - Posto.LZ - 3.4)]
		if _corta_posto(de, q[i]):
			continue
		var custo := de.distance_to(q[i]) + (q[i].distance_to(q[1 - i]) + q[1 - i].distance_to(ate) if _corta_posto(q[i], ate) else q[i].distance_to(ate))
		if custo < menor:
			menor = custo
			melhor = q[i]
	return melhor

## O posto e, depois dele, as pedras: contorna por fora em vez de empurrar.
func _rodear(de: Vector3, ate: Vector3) -> Vector3:
	var q := _rodear_posto(de, ate)
	if q != ate:
		return q
	var a := Vector2(de.x, de.z)
	var b := Vector2(ate.x, ate.z)
	var longe := minf(a.distance_to(b), 14.0)
	if longe < 1.0:
		return ate
	var rumo := (b - a).normalized()
	var melhor := Vector3.INF
	var perto := INF
	var vistas := {}
	for k in range(0, int(longe) + 4, 4):
		var c := Vector2i(((a + rumo * k) / 4).floor())
		for i in range(-1, 2):
			for j in range(-1, 2):
				var cel := c + Vector2i(i, j)
				if vistas.has(cel):
					continue
				vistas[cel] = true
				for o: Vector3 in _obst.get(cel, []):
					var v := Vector2(o.x, o.y) - a
					var t := v.dot(rumo)
					if t > 0 and t < minf(longe, perto) and absf(v.dot(rumo.orthogonal())) < o.z + _rex.corpo + 0.15:
						perto = t
						melhor = o
	if melhor == Vector3.INF:
		return ate
	var lado := rumo.orthogonal() * (-1.0 if (Vector2(melhor.x, melhor.y) - a).dot(rumo.orthogonal()) > 0 else 1.0)
	var folga := melhor.z + _rex.corpo + 1.1
	for s: float in [1.0, -1.0]:                  # pelo lado mais curto; se houver outra pedra ali, pelo outro
		var p := Vector2(melhor.x, melhor.y) + lado * s * folga
		var v3 := Vector3(p.x, 0, p.y)
		if desviar(v3, _rex.corpo).distance_to(v3) < 0.05:
			return v3
	return ate

func _corta_posto(a: Vector3, b: Vector3) -> bool:
	var r := Rect2(POSTO - Vector2(Posto.LX + 1.5, Posto.LZ + 1.5), Vector2(Posto.LX * 2 + 3, 30))
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	if r.has_point(p) or r.has_point(q):
		return true
	var c: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(p, q, c[i], c[(i + 1) % 4]) != null:
			return true
	return false

func _limpo(x: float, z: float) -> bool:
	return _do_posto(x, z) > 0.8 and _do_caminho(x, z) > 1.0 and fundura(x, z) < 0.16

func piso(p: Vector3) -> Array:
	if molhado(p):
		return ["Água", 1.15]
	if absf(p.x - trilha(p.z)) < 1.5 or Mundo.da_estrada(p.x, p.z) < 1.7:
		return ["Trilha", 1.0]
	if Mundo.CHARNECA.has_point(Vector2(p.x, p.z)):
		return ["Capim", 0.9]
	if p.z < -16 and p.z > -50:
		return ["Lama", 0.7]
	if p.z < 44 and p.z > -8:
		return ["Capim", 0.9]
	return ["Folhas secas", 1.5]

func _ready() -> void:
	_rng.seed = 11
	_r1.seed = 4
	_r1.frequency = 0.012
	_r2.seed = 9
	_r2.frequency = 0.11
	var nivel := 99.0
	for z in range(-33, -20, 2):
		nivel = minf(nivel, altura(trilha(z), z))
	agua = nivel + 0.12
	_patamar = altura(POSTO.x, POSTO.y)
	var nv: Array[float] = []
	for pl: Array in Mundo.PLANOS:
		nv.append(altura(pl[0].x, pl[0].y))
	_niveis = nv
	var nt: Array[float] = []
	for q: Vector2 in Mundo.TORRES:
		nt.append(altura(q.x, q.y))
	_niveis_t = nt
	_noite()
	_volume_nevoa(Vector3(96, 22, 112), Vector3(129, 7, 2), 0.11, 4.6, -0.5, Color(0.50, 0.80, 0.80))
	_terreno()
	_montanhas([[390.0, 74.0, 8.0], [620.0, 138.0, 20.0], [960.0, 250.0, 45.0]], Color(0.075, 0.185, 0.195), Color(0.030, 0.068, 0.078))
	_encher_lago()
	_mata()
	lugares.campo = self
	add_child(lugares)
	_erguer_posto()
	_torre_radio()
	_criar_davi(Mundo.INICIO, RUMO)
	_insetos = Kit.fonte(self, "insetos_loop", -17)
	_insetos.play()
	Kit.fonte(self, "vento_loop", -13).play()
	_suprimentos()
	_tensao = Kit.fonte(self, "perseguicao_loop", -60)
	_animais()
	lugares.montar()
	lugares.animais()
	add_child(fauna)
	fauna.montar(self)
	add_child(cabecas)
	cabecas.montar(self)
	sacos.montar(self)
	retratos.montar(self)
	lembrancas.montar(self)
	sinais.montar(self)
	iris.montar(self)
	Aurora.montar(self, lugares)
	cobras = Cobras.criar(self, agua, Cobras.LAGO)
	add_child(licoes)
	licoes.montar(self)
	_mata_nova()
	_radios()
	add_child(mansos)
	mansos.montar(self)
	_fartar_o_chao()
	_miudezas(Rect2(-236, -94, 472, 188), _chao_livre, {
		"arbusto1": [2600, 0.7, 1.5, Color(0.9, 1.0, 0.85), 60.0], "arbusto2": [900, 0.7, 1.5, Color(0.9, 0.85, 0.8), 55.0], "galhos": [1300, 0.6, 1.2, Color(1.1, 1.0, 0.9), 45.0],
		"toco": [260, 0.7, 1.5, Color(1.1, 1.0, 0.9), 0.0], "folhas_chao": [4200, 0.8, 1.6, Color(1.0, 0.9, 0.8), 34.0], "pedra1": [2200, 0.07, 0.24, Color(0.9, 0.95, 0.95), 40.0]})
	Ruido.ouvido.connect(_ouvir)

## Os arbustos e tocos ficam longe da trilha e das estradas; folhas e pedrinhas podem cair nelas.
func _chao_livre(p: Vector2, nome: String) -> bool:
	var x := p.x
	var z := p.y
	var baixo := nome in ["folhas_chao", "pedra1"]
	if not _limpo(x, z) or fundura(x, z) > 0.02 or corre(p) or Guia.limpo(p) or Paradas.limpo(p) or _do_posto(x, z) < 2.0 or Vector2(x - torre.x, z - torre.z).length() < 5:
		return false
	if baixo:
		return true
	var folga := 1.6 if nome == "galhos" else 2.6
	if absf(x - trilha(z)) < folga or _do_caminho(x, z) < folga:
		return false
	return nome == "galhos" or not (z < 44 and z > -8 and absf(x) < 62)          # o campo aberto do T. rex continua aberto

func qualidade(n: int) -> void:
	_amb.volumetric_fog_enabled = n > 0
	_amb.ssao_enabled = n == 2
	_amb.fog_density = 0.0125 if n > 0 else 0.026
	for c in _capim:
		c.visibility_range_end = [22.0, 38.0, 55.0][n] if c.get_meta("fim") < 100.0 else c.get_meta("fim")

## Terreno em faixas de 50 m, para a Godot descartar o que esta fora da tela.
func _terreno() -> void:
	var nx := int(Mundo.LARGO * 2 / PASSO)
	var nz := int(LIM * 2 / PASSO)
	_alturas.resize((nx + 1) * (nz + 1))
	var cor := PackedColorArray()
	cor.resize(_alturas.size())
	# a conta e grande e cada linha e independente: divide entre os nucleos
	var linhas := []
	linhas.resize(nz + 1)
	var grupo := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var hs := PackedFloat32Array()
		var cs := PackedColorArray()
		for i in nx + 1:
			var x := -Mundo.LARGO + i * PASSO
			var z := -LIM + j * PASSO
			hs.append(altura(x, z))
			cs.append(Color(1.0 - smoothstep(0.7, 2.2, minf(absf(x - trilha(z)), _do_caminho(x, z) + 0.3) + _r2.get_noise_2d(x * 4, z * 4)), 0, 0))
		linhas[j] = [hs, cs], nz + 1)
	WorkerThreadPool.wait_for_group_task_completion(grupo)
	for j in nz + 1:
		for i in nx + 1:
			_alturas[j * (nx + 1) + i] = linhas[j][0][i]
			cor[j * (nx + 1) + i] = linhas[j][1][i]
	var mat := _chao()
	var faixa := 35
	for de in range(0, nx, faixa):
		var ate := mini(de + faixa, nx)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in nz + 1:
			for i in range(de, ate + 1):
				var a := j * (nx + 1) + i
				var e := _alturas[a - 1] if i > 0 else _alturas[a]
				var d := _alturas[a + 1] if i < nx else _alturas[a]
				var c := _alturas[a - nx - 1] if j > 0 else _alturas[a]
				var b := _alturas[a + nx + 1] if j < nz else _alturas[a]
				st.set_color(cor[a])
				st.set_normal(Vector3(e - d, 2.0 * PASSO, c - b).normalized())
				st.set_uv(Vector2(i, j) * PASSO)
				st.add_vertex(Vector3(-Mundo.LARGO + i * PASSO, _alturas[a], -LIM + j * PASSO))
		var l := ate - de + 1
		for j in nz:
			for i in ate - de:
				var a := j * l + i
				for k in [a, a + 1, a + l, a + 1, a + l + 1, a + l]:
					st.add_index(k)
		st.generate_tangents()
		st.set_material(mat)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		add_child(mi)
		mi.create_trimesh_collision()
	_contorno()

## O vale la embaixo, as estacas e as paredes que fecham o mapa.
func _contorno() -> void:
	var vale := MeshInstance3D.new()      # o vale la embaixo, onde a manada passa
	var pl := PlaneMesh.new()
	pl.size = Vector2(1300, 260)
	var mato: StandardMaterial3D = Kit.material("mato").duplicate()
	mato.roughness = 1.0                  # sem brilho: molhado, parecia um lago
	mato.metallic_specular = 0.1
	pl.material = mato
	vale.mesh = pl
	vale.position = Vector3(0, FUNDO, -229)
	add_child(vale)
	var antes := _rng                     # o sorteio da mata nao pode mudar por causa daqui
	_rng = RandomNumberGenerator.new()
	_rng.seed = 61
	var r := RandomNumberGenerator.new()
	r.seed = 61
	var arv := []
	for i in 260:
		var q := Vector2(r.randf_range(-260, 260), r.randf_range(-250, -106))
		if q.y > -141 and q.x > -150 and q.x < 140:      # por aqui passa a manada
			continue
		arv.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.3)), Vector3(q.x, FUNDO - 0.2, q.y)))
	_espalhar("arvore1", arv)
	var moitas := []
	for i in 500:
		moitas.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(1.2, 2.6)), Vector3(r.randf_range(-130, 130), FUNDO - 0.1, r.randf_range(-170, -101))))
	_espalhar("samambaia", moitas, 120.0, false)
	_rng = antes
	_estacas()
	for q in [[Vector3(246, 20, 0), Vector3(1, 80, 220)], [Vector3(-246, 20, 0), Vector3(1, 80, 220)], [Vector3(0, 20, 98), Vector3(520, 80, 1)], [Vector3(0, 20, -98), Vector3(520, 80, 1)]]:
		_parede(q[0], q[1])

## Altura lida da malha pronta: bem mais barata que a conta inteira.
func _h(x: float, z: float) -> float:
	var nx := int(Mundo.LARGO * 2 / PASSO)
	var u := clampf((x + Mundo.LARGO) / PASSO, 0, nx - 1.001)
	var v := clampf((z + LIM) / PASSO, 0, int(LIM * 2 / PASSO) - 1.001)
	var a := int(v) * (nx + 1) + int(u)
	return lerpf(lerpf(_alturas[a], _alturas[a + 1], fmod(u, 1.0)), lerpf(_alturas[a + nx + 1], _alturas[a + nx + 2], fmod(u, 1.0)), fmod(v, 1.0))

## Estacas da Genesis: marcam a trilha com uma luz fraca.
func _estacas() -> void:
	for i in 9:
		var z := 84.0 - i * 20.5
		if z < 44 and z > -8:
			continue            # no campo aberto elas sumiram
		_estaca(trilha(z) + (1.7 if i % 2 == 0 else -1.7), z, i)

func _estaca(x: float, z: float, i := 0) -> void:
	var y := altura(x, z)
	Kit.caixa(self, Vector3(x, y + 0.45, z), Vector3(0.07, 1.1, 0.07), "metal").rotation = Vector3(0.06, i, 0.08)
	var b := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.035
	s.height = 0.07
	s.material = Kit.material("brilho")
	b.mesh = s
	b.position = Vector3(x, y + 1.05, z)
	add_child(b)
	var l := OmniLight3D.new()
	l.position = b.position
	l.light_color = Color(1, 0.72, 0.38)
	l.light_energy = 0.7
	l.omni_range = 4.5
	add_child(l)
	var n := Ponto.criar(self, Vector3(x, y + 0.9, z), "Segure para salvar aqui", 0.7)
	n.alcance = 1.6
	n.cede = true
	n.usado.connect(func() -> void:
		n.progresso = 0.0
		if em_perigo():
			legenda.emit("Agora não. Tem um predador por perto.", 3.0)
			return
		abrigar(Vector2(davi.global_position.x, davi.global_position.z), true)
		salvar.emit())

## Clareiras das secundarias: ali a planta some, mas continua no sorteio.
## O mesmo, para o que barra a corrida: o capim fica.
static func corre(q: Vector2) -> bool:
	return aberto(q) or Lembrancas.corre(q) or q.distance_to(Geometry2D.get_closest_point_to_segment(q, Licoes.MANCHA, Vector2(3.4, 50))) < 1.8

static func aberto(q: Vector2) -> bool:
	return Iris.limpo(q) or Promessa.limpo(q) or Cinco.limpo(q) or Rui.limpo(q) or Balsa.limpo(q) or Minas.limpo(q) or Teatro.limpo(q) or Cabecas.limpo(q) or Licoes.limpo(q) or Bonde.limpo(q) or Retratos.limpo(q) or Lembrancas.limpo(q) or Gigante.limpo(q) or Sinais.limpo(q) or Aurora.limpo(q) or Cobras.limpo(q)

func _mata() -> void:
	var arv := {"arvore1": [], "arvore2": [], "arvore3": []}
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var tenta := 0
	while tenta < 5200:
		tenta += 1
		var x := _rng.randf_range(-100, 100)
		var z := _rng.randf_range(-100, 100)
		var d := absf(x - trilha(z))
		var campo := z < 45 and z > -9
		var charco := z <= -9 and z > -56
		var chance := 0.5
		if campo:
			chance = 0.42 if absf(x) > 58 else 0.004
		elif charco:
			chance = 0.20
		elif z <= -56:
			chance = 0.06 if absf(x - torre_x()) < 26 else 0.35
		if d < 2.6 or _rng.randf() > chance or Vector2(x - torre_x(), z + 84).length() < 9:
			continue
		var ok := true
		for q in _troncos:
			if q.distance_squared_to(Vector2(x, z)) < (7.0 if not charco else 11.0):
				ok = false
				break
		if not ok:
			continue
		_troncos.append(Vector2(x, z))
		var tipo: String = "arvore3" if charco or _rng.randf() < 0.12 else ["arvore1", "arvore2"][_rng.randi() % 2]
		var e := _rng.randf_range(0.8, 1.3)
		var onde := _tr(x, z, e, 0.1, 0.05)
		if _do_posto(x, z) < 5.5 or _do_caminho(x, z) < 2 or fundura(x, z) > 0.22 or Vector2(x, z).distance_to(Mundo.BEBEDOURO) < 11 or Vector2(x, z).distance_to(Mundo.CAMPINA) < 14.5 or Guia.limpo(Vector2(x, z)) or Paradas.limpo(Vector2(x, z)) or Vector2(x, z).distance_to(Crias.ONDE_FILHOTE) < 5.5:
			continue                    # o sorteio segue igual, so nao planta
		if corre(Vector2(x, z)):
			arv[tipo].append(onde.scaled_local(Vector3.ONE * 0.001))
			continue
		_obstaculo(x, z, 0.3)
		arv[tipo].append(onde)
		_tronco_fisico(corpo, x, z, e)
	for a in arv:
		_espalhar(a, arv[a])
	var sam := []
	var cap := []
	for i in 6500:
		var x := _rng.randf_range(-75, 75)
		var z := _rng.randf_range(-97, 97)
		var d := absf(x - trilha(z))
		var campo := z < 44 and z > -8
		if d < 1.7 or (campo and _rng.randf() > 0.10) or _r1.get_noise_2d(x * 5, z * 5) < -0.12:
			continue
		var s := _tr(x, z, _rng.randf_range(0.7, 1.75) * (1.15 if d < 5 else 1.0), 0.04, 0.15)
		if _limpo(x, z):
			sam.append(s.scaled_local(Vector3.ONE * 0.001) if aberto(Vector2(x, z)) else s)
	for i in 30000:
		var x := _rng.randf_range(-62, 62)
		var z := _rng.randf_range(-97, 97)
		var d := absf(x - trilha(z))
		var campo := z < 48 and z > -12
		if d < 1.1 or (not campo and _rng.randf() > 0.22):
			continue
		var c := _tr(x, z, _rng.randf_range(0.8, 1.6) * (1.25 if campo and d > 3 else 0.8))
		if _limpo(x, z):
			cap.append(c.scaled_local(Vector3.ONE * 0.001) if aberto(Vector2(x, z)) else c)
	_espalhar("samambaia", sam, 60.0, false)
	_espalhar("capim", cap, 38.0, false)
	for nome in ["pedra1", "pedra2"]:
		var l := []
		for i in (70 if nome == "pedra1" else 34):
			var x := _rng.randf_range(-60, 60)
			var z := _rng.randf_range(-95, 95)
			if absf(x - trilha(z)) < 3.4 or Vector2(x - torre_x(), z + 84).length() < 6:
				continue
			var t := _tr(x, z, _rng.randf_range(0.5, 1.5), 0.1, 0.3)
			if _do_posto(x, z) < 7 or _do_caminho(x, z) < 1.8 or fundura(x, z) > 0.1 or Guia.limpo(Vector2(x, z)) or Paradas.limpo(Vector2(x, z)):
				continue
			if corre(Vector2(x, z)):
				l.append(t.scaled_local(Vector3.ONE * 0.001))
				continue
			l.append(t)
			_obstaculo(x, z, 0.75 * t.basis.get_scale().x)
			var f := CollisionShape3D.new()
			f.shape = Kit.casco(nome)
			f.transform = t
			corpo.add_child(f)
		_espalhar(nome, l)
	var tr := []
	for q in [[4.6, 74.0], [-5.4, 58.0], [5.0, -12.0], [-5.8, -38.5], [6.2, -47.0]]:
		var x: float = trilha(q[1]) + q[0]
		var t := _tr(x, q[1], 1.0, 0.05)
		t.basis = Basis(Vector3.UP, atan2(1.0, 0.45) + q[0] * 0.05)
		tr.append(t)
		var f := CollisionShape3D.new()
		var c := BoxShape3D.new()
		c.size = Vector3(7, 0.62, 0.62)
		f.shape = c
		f.transform = t.translated_local(Vector3(0, 0.32, 0))
		corpo.add_child(f)
	_espalhar("tronco", tr)

## A mata a leste e a oeste. Sorteio proprio: o centro continua igual.
func _mata_nova() -> void:
	var antes := _rng
	_rng = RandomNumberGenerator.new()
	_rng.seed = 23
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var ocupado := {}
	var arv := {"arvore1": [], "arvore2": [], "arvore3": []}
	var planta := func(x: float, z: float, e: float, afunda: float, tomba: float) -> Transform3D:
		var b := Basis.from_euler(Vector3(_rng.randf_range(-tomba, tomba), _rng.randf() * TAU, _rng.randf_range(-tomba, tomba))).scaled(Vector3.ONE * e)
		return Transform3D(b, Vector3(x, _h(x, z) - afunda, z))
	var vaga := func(x: float, z: float, folga: float) -> bool:
		if Mundo.da_estrada(x, z) < folga:
			return false
		for r in lugares.paredes:
			if r.grow(folga * 0.3).has_point(Vector2(x, z)):
				return false
		return true
	for i in 7400:
		var x := _rng.randf_range(100, 250) * (1 if _rng.randf() < 0.5 else -1)
		var z := _rng.randf_range(-101, 101)
		var q := Vector2(x, z)
		var chance := 0.46
		if Mundo.CHARNECA.grow(4).has_point(q):
			chance = 0.012
		elif x > 0:
			chance = 0.34
		if _rng.randf() > chance:
			continue
		var perto := false
		for pl: Array in Mundo.PLANOS:
			perto = perto or q.distance_to(pl[0]) < pl[1] * (0.62 if pl[0] == Mundo.VILA else 0.95) + (4.0 if pl[0] == Mundo.ESTACAO else 0.0)
		if perto or Vector2(x + 215, z).length() < 19:                   # o pasto dos Brachiosaurus
			continue
		var c := Vector2i(floori(x / 2.9), floori(z / 2.9))
		var livre := true
		for a in range(-1, 2):
			for b in range(-1, 2):
				var o: Vector2 = ocupado.get(c + Vector2i(a, b), Vector2.INF)
				livre = livre and o.distance_squared_to(q) > 8.0
		if not livre or not vaga.call(x, z, 3.7):
			continue
		ocupado[c] = q
		var e := _rng.randf_range(0.8, 1.35)
		var tipo: String = "arvore3" if _rng.randf() < (0.5 if x > 90 else 0.12) else ["arvore1", "arvore2"][_rng.randi() % 2]
		var onde: Transform3D = planta.call(x, z, e, 0.1, 0.05)
		if Torres.limpo(q) or Eremita.limpo(q) or aberto(q):                        # some, mas continua na conta: _espalhar tambem sorteia
			arv[tipo].append(onde.scaled_local(Vector3.ONE * 0.001))
			continue
		arv[tipo].append(onde)
		_obstaculo(x, z, 0.3)
		_tronco_fisico(corpo, x, z, e)
	for a in arv:
		_espalhar(a, arv[a])
	var sam := []
	var cap := []
	for i in 9000:
		var x := _rng.randf_range(68, 244) * (1 if _rng.randf() < 0.5 else -1)
		var z := _rng.randf_range(-97, 97)
		if _r1.get_noise_2d(x * 5, z * 5) < -0.12 or Mundo.CHARNECA.has_point(Vector2(x, z)) and _rng.randf() > 0.08 or not vaga.call(x, z, 1.7):
			continue
		var s: Transform3D = planta.call(x, z, _rng.randf_range(0.7, 1.75), 0.04, 0.15)
		sam.append(s.scaled_local(Vector3.ONE * 0.001) if Torres.limpo(Vector2(x, z)) or Eremita.limpo(Vector2(x, z)) or aberto(Vector2(x, z)) else s)
	for i in 30000:
		var x := _rng.randf_range(62, 244) * (1 if _rng.randf() < 0.5 else -1)
		var z := _rng.randf_range(-97, 97)
		if i > 9000:                               # a charneca e um mar de capim
			x = _rng.randf_range(Mundo.CHARNECA.position.x - 4, Mundo.CHARNECA.end.x + 6)
			z = _rng.randf_range(Mundo.CHARNECA.position.y - 4, Mundo.CHARNECA.end.y + 4)
		if vaga.call(x, z, 1.4):
			var s: Transform3D = planta.call(x, z, _rng.randf_range(0.8, 1.7), 0.0, 0.0)
			var fora := not Eremita.limpo(Vector2(x, z)) and (not aberto(Vector2(x, z)) or Minas.capim(Vector2(x, z))) and Vector2(x, z).distance_to(Torres.MORTO) > 2.6 and Mundo.TORRES.all(func(t: Vector2) -> bool: return t.distance_to(Vector2(x, z)) > 3.6)
			cap.append(s if fora else s.scaled_local(Vector3.ONE * 0.001))
	_espalhar("samambaia", sam, 60.0, false)
	_espalhar("capim", cap, 38.0, false)
	for nome in ["pedra1", "pedra2"]:
		var l := []
		for i in 70:
			var x := _rng.randf_range(66, 242) * (1 if _rng.randf() < 0.5 else -1)
			var z := _rng.randf_range(-95, 95)
			if not vaga.call(x, z, 4.6) or Vector2(x, z).distance_to(Mundo.GIGANTE) < 9:
				continue
			var t: Transform3D = planta.call(x, z, _rng.randf_range(0.5, 1.6), 0.1, 0.3)
			if Vector2(x, z).distance_to(Mundo.CAMPINA) < 14 or Guia.limpo(Vector2(x, z)) or Paradas.limpo(Vector2(x, z)):
				continue
			if Torres.limpo(Vector2(x, z)) or Eremita.limpo(Vector2(x, z)) or aberto(Vector2(x, z)):
				l.append(t.scaled_local(Vector3.ONE * 0.001))
				continue
			l.append(t)
			_obstaculo(x, z, 0.75 * t.basis.get_scale().x)
			var f := CollisionShape3D.new()
			f.shape = Kit.casco(nome)
			f.transform = t
			corpo.add_child(f)
		_espalhar(nome, l)
	for via: Array in [Mundo.OESTE, Mundo.LESTE]:     # estacas acesas nas estradas, uma a cada curva
		for i in range(1, via.size() - 1):
			var lado: Vector2 = (via[i + 1] - via[i - 1]).normalized().orthogonal() * (2.9 if i % 2 else -2.9)
			var q: Vector2 = via[i] + lado
			if lugares.paredes.all(func(r: Rect2) -> bool: return not r.has_point(q)):
				_estaca(q.x, q.y, i)
	_rng = antes

## O que ele leva para uma tarefa.
func levando() -> Array:
	var t := []
	if Licoes.quantos() and Missoes.passo["iara"] < 4:
		t.append(tr("Desenhos") + "  " + str(Licoes.quantos()) + "/5")
	if Missoes.tem("alicate_torre") and not Missoes.feita("gigante"):
		t.append(tr("Alicate"))
	if Missoes.passo["filhote"] in [1, 2] and lugares.crias.folhas > 0:
		t.append(tr("Folhas") + "  " + str(lugares.crias.folhas))
	if davi.carregando:
		t.append(tr("Ovo de dinossauro"))
	var p: int = Missoes.passo[Promessa.MISSAO]
	if p >= 0 and p < 4:
		t.append(tr("Lamparina"))
	if p in [1, 2, 3]:
		t.append(tr("Bolsa de Anselmo"))
	if p in [2, 3]:
		t.append(tr("Relógio de bolso"))
	t.append_array(lugares.cinco.levando())
	t.append_array(lugares.rui.levando())
	t.append_array(lugares.balsa.levando())
	t.append_array(lugares.minas.levando())
	t.append_array(lugares.teatro.levando())
	t.append_array(sacos.levando())
	t.append_array(retratos.levando())
	t.append_array(lembrancas.levando())
	return t

## O posto no meio do campo: e preciso atravessar o territorio do T. rex para chegar nele.
func _erguer_posto() -> void:
	posto.position = Vector3(POSTO.x, _patamar, POSTO.y)
	add_child(posto)
	posto.entrar.connect(func() -> void:
		if davi.controle:
			davi.controle = false
			viajar.emit())
	for x in range(-7, 8, 2):                     # os animais contornam o predio
		for z in range(-6, 7, 2):
			if absi(x) > 5 or absi(z) > 4:
				_obstaculo(POSTO.x + x, POSTO.y + z, 2.0)
	for t: float in [0.30, 0.68]:                 # estacas acesas no caminho
		var a := Vector2(trilha(POSTO.y - 4), POSTO.y - 4).lerp(Vector2(POSTO.x - Posto.LX - 1, POSTO.y), t)
		_estaca(a.x, a.y - 1.9)

## Tudo que precisa sobreviver a uma visita ao posto.
func estado() -> Dictionary:
	var levados := range(_n_itens) + range(1000, 1000 + _n_extras) + sacos.ids()
	for p: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if p.has_meta("id") and not p.pego and not p.is_queued_for_deletion():
			levados.erase(p.get_meta("id"))
	return {"cena": 0, "posto": posto.ligado, "abrigo": abrigo, "eventos": eventos.duplicate(), "seguro": _seguro, "marcado": marcado, "dica": _dica.duplicate(), "levados": levados, "bando": bando.acabado, "filhote": lugares.crias.onde_filhote(), "guia": lugares.guia.salvo}

## Sai pela porta dos fundos do posto, com o mundo como estava.
func voltar(e: Dictionary) -> void:
	_repor_mundo(e)
	eventos["posto"] = true
	Missoes.avancar("posto", 2)
	eventos["rex"] = "silencio" if eventos.get("rex") != "rugiu" else "rugiu"
	eventos["rex_saiu"] = true                    # ele anda por ai: barulho no campo o traz de volta
	posto.ligar()
	var x := POSTO.x + 3.0
	var z := POSTO.y - Posto.LZ - 1.6
	davi.reviver(Vector3(x, altura(x, z) + 0.05, z), 0.75)
	guardar()
	legenda.emit("A luz do posto voltou. Dá para ver de longe.", 5.0)

func _repor_mundo(e: Dictionary) -> void:
	eventos = e.eventos.duplicate()
	_seguro = e.seguro
	abrigo = e.abrigo
	marcado = e.get("marcado", false)
	_dica = e.dica.duplicate()
	bando.acabado = e.bando
	if eventos.get("ptero", "") != "":
		eventos["ptero"] = "saiu"
		_ptero.recolher()
	for p: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if p.get_meta("id", -1) in e.levados:
			p.remove_from_group("pegaveis")
			p.queue_free()
	lugares.crias.repor(e.get("filhote", Vector2.INF))
	lugares.guia.repor(e.get("guia", 0))
	lugares.torres.repor()
	lugares.eremita.repor()
	lugares.promessa.repor()
	lugares.cinco.repor()
	lugares.rui.repor()
	lugares.balsa.repor()
	lugares.minas.repor()
	lugares.teatro.repor()
	lugares.gigante.repor()
	cabecas.repor()
	sacos.repor()
	retratos.repor()
	lembrancas.repor()
	licoes.repor()

## Continua uma partida guardada, no ultimo ponto seguro.
func continuar(e: Dictionary) -> void:
	_repor_mundo(e)
	if e.posto:
		posto.ligar()
	Mochila.carregar(e.mochila)
	var mortes: int = eventos.get("mortes", 0)
	renascer()
	eventos["mortes"] = mortes

## Desce do mirante velho, depois de ver o vale. O mundo esta como ficou.
func voltar_do_mirante(e: Dictionary) -> void:
	_repor_mundo(e)
	if e.posto:
		posto.ligar()
	var onde: Array = e.get("onde", [Mundo.MIRANTE.x, Mundo.MIRANTE.y + 7.5, PI])
	davi.reviver(Vector3(onde[0], altura(onde[0], onde[1]) + 0.05, onde[1]), onde[2])
	guardar()
	legenda.emit(e.get("diz", "Anoitece de novo na floresta."), 4.0)

## Todo ponto seguro tambem grava a partida.
func guardar() -> void:
	super()
	var e := estado()
	e["mochila"] = Mochila.copia()
	Missoes.guardar_partida(e)

func abrigar(p: Vector2, estaca := false) -> void:
	abrigo = p
	marcado = estaca
	guardar()

func em_perigo() -> bool:
	return bando.ativo or lembrancas.atacando() or licoes.atacando() or cabecas.atacando() or lugares.cinco.atacando() or lugares.rui.atacando() or lugares.minas.atacando() or lugares.teatro.atacando() or lugares.chifres.atacando() or fauna.em_perigo() or lugares.torres.guarda.cacando() or _rex.ativo and _rex.estado in [Predador.ALERTA, Predador.ATAQUE]

## Perto da trilha principal valem as cenas dela; longe, as dos outros lugares.
func na_trilha(p: Vector3, folga := 26.0) -> bool:
	return absf(p.x - trilha(p.z)) < folga

func torre_x() -> float:
	return trilha(-84.0) + 5.0

func _torre_radio() -> void:
	torre = Vector3(torre_x(), altura(torre_x(), -84), -84)
	var t := Kit.modelo("torre")
	t.position = torre
	add_child(t)
	_lampada = OmniLight3D.new()
	_lampada.light_color = Color(1, 0.08, 0.04)
	_lampada.omni_range = 30
	_lampada.light_volumetric_fog_energy = 5
	_lampada.position = torre + Vector3.UP * 28
	add_child(_lampada)
	Kit.caixa(self, torre + Vector3(0, 0.55, 1.3), Vector3(0.9, 1.3, 0.5), "metal", "Metal", 1.8)
	Kit.caixa(self, torre + Vector3(0, -0.2, 0), Vector3(3.4, 0.6, 3.8), "concreto", "Concreto", 1.1)
	var l := OmniLight3D.new()
	l.position = torre + Vector3(0, 1.0, 1.75)
	l.light_color = Color(1, 0.65, 0.3)
	l.omni_range = 5
	l.light_energy = 1.2
	add_child(l)

func _animais() -> void:
	bando.davi = davi
	for i in 3:
		var r: Predador = _novo("deinonychus", Vector3(60 + i * 3, 0, 80), 1.3, Predador.new())
		_raptores.append(r)
	bando.membros = _raptores
	add_child(bando)
	bando.comecou.connect(func() -> void:
		if _na_vila:
			return
		eventos["caca"] = "cercado"
		if not _dica.has("bando") and not Missoes.feita("cerca"):      # A Cerca ja ensinou
			_dica["bando"] = true
			legenda.emit("Eles cercaram você. Encare-os com a lanterna, jogue uma pedra longe,\nou agache no escuro e fique parado até que desistam.", 9.0))
	bando.perderam.connect(func() -> void: legenda.emit("Eles perderam você de vista.", 4.0))
	bando.acabou.connect(func() -> void:
		if _na_vila:                       # essa cacada nao conta para a da trilha
			_na_vila = false
			bando.acabado = _bando_antes
			_limites()
		else:
			eventos["caca"] = "escapou")
	_rex = _novo("trex", Vector3(-66, 0, 4), 1.0, Rex.new())
	_rex.rodear = _rodear
	_rex.fora = _fora_do_posto
	_rex.rugiu.connect(func() -> void:
		eventos["rex"] = "rugiu"
		_dizer("rex", "Corra para as árvores."))
	_rex.saiu.connect(func() -> void:
		if _rex.campo.position.x > 60:
			_t_leste = 45.0
			return
		if eventos.get("rex") != "rugiu":
			eventos["rex"] = "silencio"
		eventos["rex_saiu"] = true
		_calado = 0)
	_ptero = _novo("quetzalcoatlus", Vector3.ZERO, 1.12, Predador.new())
	_espino = _novo("spinosaurus", Vector3(LAGO.x, 0, LAGO.y), 1.0, Espino.new())
	_espino.fundura = fundura
	_espino.centro_lago = LAGO
	_espino.agua = agua
	_espino.molhar = onda
	_espino.mergulhar()
	_espino.preparar(davi)
	_espino.recolher()
	predadores.append(_espino)
	_espino.curioso.connect(func() -> void: _dizer("vau", "Ele sente a água se mexer. Pare, ou ande devagar."))
	_espino.bramiu.connect(func() -> void:
		eventos["espino"] = "atacou"
		_dizer("bramido", "Saia da água!"))
	for v: Predador in _raptores + [_rex, _ptero]:
		v.desviar = desviar
		v.coberto = no_capim
		v.preparar(davi)
		v.recolher()
		predadores.append(v)
	_ptero.atingido.connect(func(_t: String) -> void: _espantar_ptero())
	_por_ptero()
	# filhotes pastando perto do comeco: enquanto estao calmos, esta tudo bem
	for q in [[-4.6, 85.5, 0.30], [5.6, 82.5, 0.36]]:
		var f := _novo("brachiosaurus", Vector3(trilha(q[1]) + q[0], 0, q[1]), q[2])
		f.desviar = desviar
		f.forca = 0.0
		f.rotation.y = _rng.randf() * TAU
		_filhotes.append(f)
	bando.comecou.connect(_debandar)
	# manada que passa atras da torre, em fila
	for i in 4:
		var esc: float = [1.0, 0.92, 0.45, 1.05][i]
		var b := _novo("brachiosaurus", Vector3(-88 - i * 15.0 + (5.0 if i == 2 else 0.0), 0, -122 - i % 2 * 9.0), esc)
		b.altura = func(_x: float, _z: float) -> float: return FUNDO
		b.colocar(b.global_position, b.global_position + Vector3.RIGHT)
		b.visible = false
		b.set_meta("manada", true)

## Caixas da Genesis e pedras soltas ao longo da trilha.
func _suprimentos() -> void:
	for q in [[86.0, 2.6, ["gravador", "sinalizador", "curativo"]], [50.5, -2.8, ["sinalizador", "curativo"]], [-15.0, 2.7, ["sinalizador"]]]:
		var x: float = trilha(q[0]) + q[1]
		var y := altura(x, q[0])
		Kit.caixa(self, Vector3(x, y + 0.24, q[0]), Vector3(0.95, 0.52, 0.6), "metal").rotation.y = 0.3
		var l := OmniLight3D.new()
		l.position = Vector3(x, y + 1.0, q[0])
		l.light_color = Color(1, 0.72, 0.38)
		l.light_energy = 0.8
		l.omni_range = 3.2
		add_child(l)
		for i in q[2].size():
			var t: String = q[2][i]
			var deitado := Vector3(PI / 2, 0.8, 0) if t == "sinalizador" else Vector3(0, PI + 0.4 * i, 0)
			Pegavel.criar(self, t, Vector3(x - 0.28 + i * 0.28, y + (0.52 if t == "sinalizador" else 0.56), q[0] + 0.02 * i), deitado)
	lugares.suprir()
	var perto_do_inicio := []
	for q: Array in [["curativo", -67.5, 80.2], ["sinalizador", -66.9, 80.4], ["pedra", -60.0, 79.6], ["pedra", -44.0, 83.2], ["pedra", -25.0, 84.4]]:
		perto_do_inicio.append(q)
	for x: float in [-61.0, -48.0, -24.0, -13.0]:           # estacas acesas da partida ate a placa
		var za := 78.0 + (x + 66.0) * 7.0 / 32.0 if x < -34 else 85.0 - (x + 34.0) * 5.0 / 27.0
		_estaca(x, za + (2.3 if int(x) % 2 == 0 else -2.3))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for onde: float in [89, 84, 80, 73, 66, 59, 52, 44, 34, 24, 12, 2, -8, -17.5, -19, -46]:
		var lado := rng.randf_range(0.5, 1.2) * (1 if rng.randf() < 0.5 else -1)
		var z := onde
		while Licoes.ONDE.values().any(func(q: Vector2) -> bool: return q.distance_to(Vector2(trilha(z) + lado, z)) < 4.8):
			z -= 1.0                              # longe do chocalho, para o [E] nao pegar pedra
		var x := trilha(z) + lado
		Pegavel.criar(self, "pedra", Vector3(x, altura(x, z) + 0.03, z), Vector3(0, rng.randf() * TAU, 0))
	for q: Array in perto_do_inicio:
		Pegavel.criar(self, q[0], Vector3(q[1], altura(q[1], q[2]) + 0.05, q[2]), Vector3(PI / 2, 0.8, 0) if q[0] == "sinalizador" else Vector3.ZERO)
	for p in get_children():
		if p is Pegavel:
			p.set_meta("id", _n_itens)
			_n_itens += 1
	_fartura()

## A dificuldade muda quanto ha para achar. Os numeros dos itens de sempre nao mudam, para a partida guardada valer.
func _fartura() -> void:
	var k := 0
	for p in get_children():
		if not p is Pegavel or not p.tipo in ["curativo", "sinalizador"]:
			continue
		k += 1
		if Nivel.fartura() == 0 and k % 2 == 0:
			p.remove_from_group("pegaveis")
			p.queue_free()
		elif Nivel.fartura() == 2:
			var outro := Pegavel.criar(self, p.tipo, p.position + Vector3(0.16, 0.01, 0.13), p.rotation + Vector3(0, 0.7, 0))
			outro.set_meta("id", _n_itens)
			_n_itens += 1

## Muita pedra pelo chao, e aqui e ali um sinalizador ou um curativo. Tudo fora dos lugares de tarefa.
func _fartar_o_chao() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var ocupado := []
	for n: Node3D in get_tree().get_nodes_in_group("pontos") + get_tree().get_nodes_in_group("pegaveis"):
		if n.has_meta("fora_da_conta"):
			continue
		ocupado.append([Vector2(n.global_position.x, n.global_position.z), 5.0 if n is Ponto else 2.2])
	for q: Vector2 in Licoes.ONDE.values():
		ocupado.append([q, 6.0])
	ocupado.append([Mundo.INICIO, 2.0])
	var bom := func(q: Vector2) -> bool:
		if absf(q.x) > 236 or absf(q.y) > 90 or fundura(q.x, q.y) > 0.02 or aberto(q) or Guia.limpo(q) or Paradas.limpo(q) or _do_posto(q.x, q.y) < 2.0:
			return false
		var v := Vector3(q.x, 0, q.y)
		return desviar(v, 0.35).distance_to(v) < 0.01 and ocupado.all(func(o: Array) -> bool: return q.distance_to(o[0]) > o[1])
	var por := func(tipo: String, q: Vector2) -> void:
		if q.distance_to(Sacos.RASGADO) < 5.5:          # ali fica o saco rasgado; o numero segue contando, por causa das partidas salvas
			rng.randf()
			_n_extras += 1
			return
		var no := Pegavel.criar(self, tipo, Vector3(q.x, altura(q.x, q.y) + (0.03 if tipo == "pedra" else 0.06), q.y), Vector3(PI / 2, rng.randf() * TAU, 0) if tipo == "sinalizador" else Vector3(0, rng.randf() * TAU, 0))
		no.set_meta("id", 1000 + _n_extras)
		_n_extras += 1
		no.set_meta("extra", true)
		ocupado.append([q, 1.0])
		for m: GeometryInstance3D in no.find_children("*", "GeometryInstance3D", true, false):
			m.visibility_range_end = 60.0
	var passo := 5.5 if Nivel.fartura() > 0 else 11.0
	var linhas := [Mundo.OESTE, Mundo.LESTE]
	var t := []
	for z in range(88, -80, -4):
		t.append(Mundo.na_trilha(z))
	linhas.append(t)
	var n := 0
	for via: Array in linhas:                      # pela trilha e pelas duas estradas
		for i in via.size() - 1:
			var a: Vector2 = via[i]
			var b: Vector2 = via[i + 1]
			var s := 0.0 if a.distance_to(b) > passo else rng.randf_range(0, passo)
			while s < a.distance_to(b):
				var lado := (b - a).normalized().orthogonal() * rng.randf_range(0.9, 3.4) * (1 if rng.randf() < 0.5 else -1)
				var q := a.move_toward(b, s) + lado
				s += passo
				if not bom.call(q):
					continue
				n += 1
				var raro := 9 if Nivel.fartura() > 1 else 14
				por.call("sinalizador" if n % raro == 4 else "curativo" if n % (raro + 2) == 8 else "pedra", q)
	for r: Array in [[Rect2(-52, 0, 104, 36), 16], [Mundo.CHARNECA.grow(-6), 18]]:      # e no campo aberto, onde o T. rex anda
		for k: int in r[1] if Nivel.fartura() > 0 else r[1] / 2:
			var q: Vector2 = r[0].position + Vector2(rng.randf() * r[0].size.x, rng.randf() * r[0].size.y)
			if bom.call(q):
				por.call("pedra", q)

## As pedras a mais voltam depois de um tempo, longe dos olhos dele. Sinalizador e curativo, nao.
var _t_brota := 0.0
func _brotar(dt: float, p: Vector3) -> void:
	_t_brota += dt
	if _t_brota < 5.0:
		return
	_t_brota = 0.0
	for n: Pegavel in get_tree().get_nodes_in_group("pegaveis"):
		if n.pego and n.tipo == "pedra" and n.has_meta("extra"):
			n.set_meta("faz", n.get_meta("faz", 0) + 5)
			if n.get_meta("faz") > 120 and n.global_position.distance_to(p) > 45:
				n.set_meta("faz", 0)
				n.voltar()

## Um radio de campanha em cada etapa da historia: chegou, ele fala.
func _radios() -> void:
	for i in 3:
		var q := Mundo.radio(i)
		var g := Node3D.new()
		add_child(g)
		g.position = Vector3(q.x, altura(q.x, q.y), q.y)
		g.rotation.y = -0.5 if Mundo.RADIOS[i][1] > 0 else 0.5
		lugares._bloco(g, Vector3(0, 0.27, 0), Vector3(0.72, 0.58, 0.5), Sala.velho("madeira"))
		var verde := lugares._cor(Color(0.09, 0.12, 0.075), 0.0, 0.7)
		var preto := lugares._cor(Color(0.02, 0.02, 0.02), 0.0, 0.5)
		lugares._bloco(g, Vector3(0, 0.76, 0), Vector3(0.5, 0.36, 0.26), verde, false)
		lugares._bloco(g, Vector3(-0.1, 0.78, 0.135), Vector3(0.22, 0.24, 0.02), preto, false)
		for k in 2:
			lugares._bloco(g, Vector3(0.12, 0.70 + k * 0.13, 0.14), Vector3(0.05, 0.05, 0.03), preto, false)
		lugares._bloco(g, Vector3(0.2, 1.45, -0.06), Vector3(0.014, 1.1, 0.014), preto, false)
		lugares._luz(g, Vector3(0.0, 1.05, 0.45), Color(1.0, 0.42, 0.16), 1.3, 5.0)
		lugares._bloco(g, Vector3(0.2, 2.0, -0.06), Vector3(0.05, 0.05, 0.05), lugares._cor(Color(1, 0.3, 0.1), 3.0, 0.5), false)
		var s := Kit.fonte3d(g, 45, 5)
		s.position.y = 0.8
		_vozes_radio.append(s)

var _vozes_radio: Array[AudioStreamPlayer3D] = []
const RADIO := ["[rádio] — Tem alguém aí? Aqui é a frequência dezessete.", "[rádio] — Eu ouvi você no campo. Não para.", "[rádio] — Falta pouco. Siga a luz vermelha."]

func _radio(i: int) -> void:
	if eventos.has("radio%d" % i):
		return
	eventos["radio%d" % i] = true
	_vozes_radio[i].stream = Kit.som("voz17_%d" % (i + 1))
	_vozes_radio[i].play()
	legenda.emit(RADIO[i], 4.5)
	if i == 0:
		await _esperar(5.0)
		if not davi.morto:
			legenda.emit("DAVI — É a voz dela. Vinte e dois anos, e é igual.", 4.5)

func _espantar_ptero() -> void:
	if _ptero.ativo and eventos.get("ptero", "") != "saiu":
		eventos["ptero"] = "saiu"
		_ptero._golpe = -1.0
		_ptero.ocupado = false
		_ptero.ir(Vector3(trilha(-36) - 46, 0, -48), _ptero.dados.ronda * 1.5)

func _por_ptero() -> void:
	_ptero.ativar(Vector3(trilha(-36) - 5.5, 0, -36.5))
	_ptero.rotation.y = -0.9
	_ptero.reset_physics_interpolation()

func _obstaculo(x: float, z: float, r: float) -> void:
	var c := Vector2i(floori(x / 4), floori(z / 4))
	if not _obst.has(c):
		_obst[c] = []
	_obst[c].append(Vector3(x, z, r))

## Empurra um animal para fora dos troncos, escorregando de lado para nunca travar de frente.
func desviar(p: Vector3, raio: float) -> Vector3:
	var c := Vector2i(floori(p.x / 4), floori(p.z / 4))
	for i in range(-1, 2):
		for j in range(-1, 2):
			for o: Vector3 in _obst.get(c + Vector2i(i, j), []):
				var d := Vector2(p.x - o.x, p.z - o.y)
				var folga := raio + o.z - d.length()
				if folga > 0:
					var n := d.normalized() if d.length() > 0.001 else Vector2.RIGHT
					d = n * folga + n.orthogonal() * 0.03
					p += Vector3(d.x, 0, d.y)
	return p

func no_capim(p: Vector3) -> bool:
	if p.x > 75:
		return Mundo.CHARNECA.has_point(Vector2(p.x, p.z)) and Mundo.da_estrada(p.x, p.z) > 1.8
	return p.z < 46 and p.z > -10 and absf(p.x - trilha(p.z)) > 1.8

## Uma dica por situacao, so na primeira vez.
func _dizer(chave: String, texto: String) -> void:
	if not _dica.has(chave) and Nivel.dicas() and not Licoes.sabe(chave):
		_dica[chave] = true
		legenda.emit(texto, 4)

func renascer() -> void:
	_devolver()
	fauna.repor.call_deferred()
	bando.recolher()
	if _na_vila:
		_na_vila = false
		_limites()
		bando.acabado = _bando_antes
	_t_leste = 12.0
	lugares.crias.repor(lugares.crias.onde_filhote())
	lugares.chifres.repor()
	lugares.guia.repor()
	lugares.torres.repor()
	lugares.eremita.repor()
	lugares.promessa.repor()
	lugares.cinco.repor()
	lugares.rui.repor()
	lugares.balsa.repor()
	lugares.minas.repor()
	lugares.teatro.repor()
	lugares.gigante.repor()
	cabecas.repor()
	sacos.repor()
	retratos.repor()
	lembrancas.repor()
	licoes.repor()
	_rex.recolher()
	_caindo = false
	_espino.recolher()
	_rapt_ativo = null
	_rapt_prox = 7.0
	_rapt_olhado = 0.0
	_calado = 0.0
	_tregua = 25.0
	_atraiu = 0.0
	if eventos.get("caca", "") == "cercado":          # morreu para eles: tentam mais uma vez, e so
		eventos["bando"] = eventos.get("bando", 0) + 1
	eventos.erase("rex_saiu")
	eventos.erase("caca")
	eventos["raptor"] = 0
	bando.acabado = bando.acabado or eventos.get("bando", 0) >= 2
	if _seguro > -10:
		eventos.erase("rex")
	if _seguro > -50:
		eventos.erase("ptero")
		_ptero.recolher()
		_por_ptero()
	eventos["mortes"] = eventos.get("mortes", 0) + 1
	if abrigo != Vector2.INF:
		davi.reviver(Vector3(abrigo.x, altura(abrigo.x, abrigo.y) + 0.05, abrigo.y), davi.cam.yaw)
		return
	if _seguro > 60:
		davi.reviver(Vector3(Mundo.INICIO.x, altura(Mundo.INICIO.x, Mundo.INICIO.y) + 0.05, Mundo.INICIO.y), RUMO)
		return
	var x := trilha(_seguro)
	davi.reviver(Vector3(x, altura(x, _seguro) + 0.05, _seguro), atan2(x - trilha(_seguro - 8), 8.0))

func _process(dt: float) -> void:
	_lampada.light_energy = 9.0 if fmod(Time.get_ticks_msec() / 1000.0, 2.4) < 0.55 else 0.0
	_calado = maxf(0.0, _calado - dt)
	_lago_mat.set_shader_parameter("agora", Time.get_ticks_msec() / 1000.0)
	_insetos.volume_db = move_toward(_insetos.volume_db, -60.0 if _calado > 0 else -17.0, dt * (60.0 if _calado > 0 else 9.0))
	var perigo := (bando.ativo or lembrancas.atacando() or licoes.atacando() or cabecas.atacando() or lugares.cinco.atacando() or lugares.rui.atacando() or lugares.minas.atacando() or lugares.teatro.atacando() or fauna.em_perigo() or lugares.torres.guarda.cacando() or lugares.chifres.atacando() or _rex.ativo and _rex.estado in [Predador.ALERTA, Predador.ATAQUE] or _espino.ativo and _espino.estado in [Predador.ALERTA, Predador.ATAQUE]) and not davi.morto
	_tensao.volume_db = move_toward(_tensao.volume_db, -13.0 if perigo else -60.0, dt * (45.0 if perigo else 12.0))
	if perigo and not _tensao.playing:
		_tensao.play()
	elif _tensao.volume_db <= -59 and _tensao.playing:
		_tensao.stop()

func _physics_process(dt: float) -> void:
	var p := davi.global_position
	davi.agua = maxf(0.0, agua - p.y) if fundura(p.x, p.z) > 0 else 0.0
	_tregua -= dt
	if davi.morto:
		return
	fauna.vigiar(dt, p)
	mansos.vigiar(dt, p)
	_brotar(dt, p)
	cabecas.vigiar(dt, p)
	sacos.vigiar(dt, p)
	retratos.vigiar(p)
	lembrancas.vigiar(dt, p)
	sinais.vigiar(dt, p)
	licoes.vigiar(dt, p)
	if _caindo:
		return
	var molhou := davi.agua > 0.7
	if molhou and _seco and davi.mov.impacto > 3.0:
		_espino.susto(p)
	_seco = davi.agua < 0.05
	if eventos.has("rex_saiu") and not _rex.ativo and _tregua < 0 and na_trilha(p, 60) and p.z < 42 and p.z > -8 and not lugares.guia.guiando():
		_volta_rex -= dt                    # ele nao some: de tempos em tempos cruza o campo de novo
		if _volta_rex < 0:
			_volta_rex = 80.0
			_por_rex(false, Vector3(-50, 0, 12), [Vector3(-14, 0, 22), Vector3(16, 0, 6), Vector3(60, 0, 8)])
	if not lugares.torres.na_escada:
		_resgatar(dt, p)
	if _caindo:
		return
	var perto := na_trilha(p)
	if perto:
		for i in 3:
			var z: float = [49.0, -14.0, -54.0][i]
			var aqui: bool = p.z < z or Vector2(p.x, p.z).distance_to(Mundo.radio(i)) < 5.0      # chegou no radio, ou ja passou por ele
			if aqui and _seguro > z and not em_perigo() and (i == 0 or Missoes.passo["principal"] >= i):
				_seguro = z
				abrigo = Vector2.INF
				Missoes.avancar("principal", i)
				guardar()
				_radio(i)
			elif p.z < z - 2:
				Missoes.avancar("principal", i)
		if abrigo != Vector2.INF and not marcado and absf(p.x - trilha(p.z)) < 9:
			abrigo = Vector2.INF
			guardar()
	lugares.vigiar(dt, p)
	_leste(dt, p)
	_pastar(dt)
	if not bando.ativo:
		_espreitar(dt, p)
		_atraiu = maxf(0.0, _atraiu - dt * 0.07)
		if _atraiu >= 1.0 and perto and _tregua < 0 and not bando.acabado and p.z < -50 and p.z > -76:
			_cacada()
	if na_trilha(p, 60) and _tregua < 0 and p.z < 47 and p.z > -10 and not eventos.has("rex"):
		eventos["rex"] = "espera"
		_cena_rex()
	if _ptero.ativo:
		_vigiar_ptero(dt, p)
	if not _espino.ativo and absf(p.x) < 62 and p.z < -4 and p.z > -52:
		_espino.ativar(Vector3(LAGO.x + 4, 0, LAGO.y - 1), Vector3(LAGO.x - 8, 0, LAGO.y + 2))
	elif _espino.ativo and (p.z < -60 or absf(p.x) > 85):
		_espino.recolher()
	if perto and p.z < -15.5 and p.z > -30 and not eventos.has("lago"):
		eventos["lago"] = "chegou"
		_dizer("lago", "A trilha está alagada. Alguma coisa nada ali.")
	if p.z < -35 and eventos.has("lago") and not eventos.has("espino"):
		eventos["espino"] = "passou"
	if not posto.ligado and na_trilha(p, 62) and p.z < 45 and p.z > -4:   # o alto-falante do posto chama quem esta no campo
		_socorro -= dt
		if _socorro < 0 and not _rex.ativo:
			_socorro = 26.0
			posto.chamar()
			Missoes.achar("posto")
			if p.distance_to(posto.global_position) < 48:
				_dizer("posto", "— Socorro. Tem alguém aí? Eu estou aqui embaixo.")
	if na_trilha(p, 60) and p.z < -52 and not eventos.has("manada"):
		eventos["manada"] = "passando"
		_cena_manada()
	if Vector2(p.x - torre.x, p.z - torre.z).length() < 5.0 and not eventos.has("torre"):
		eventos["torre"] = "ouviu"
		for i in 3:
			Missoes.avancar("principal", i)
		Missoes.avancar("principal", 3)
		_cena_torre()

## Pastam sem pressa; quando o bando chega, somem na mata.
func _pastar(dt: float) -> void:
	_pasto -= dt
	if _pasto > 0 or bando.ativo:
		return
	_pasto = _rng.randf_range(4, 8)
	var f: Vulto = _filhotes.pick_random()
	if f.visible and not f.ocupado and f.destino == Vector3.INF:
		if _rng.randf() < 0.6:
			f.agir("Baixar")
		else:
			var z := clampf(f.global_position.z + _rng.randf_range(-3, 3), 81, 88)
			f.ir(Vector3(trilha(z) + signf(f.global_position.x - trilha(z)) * _rng.randf_range(4.4, 7.0), 0, z), 0.5)

func _debandar() -> void:
	if _na_vila:
		return
	for f in _filhotes:
		f.ocupado = false
		f._acao += 1
		f.falar("canto_filhote", 2)
		f.ir(f.global_position + Vector3(signf(f.global_position.x - trilha(f.global_position.z)) * 40, 0, 0), 2.4)

# ---------- Deinonychus: aparecem entre as arvores e somem quando encarados ----------
func _espreitar(dt: float, p: Vector3) -> void:
	if _rapt_ativo:
		var r := _rapt_ativo
		if r.destino != Vector3.INF:
			return
		var olho := davi.cam.global_position
		var dir := (r.global_position + Vector3.UP - olho).normalized()
		var encarando := -davi.cam.global_basis.z.dot(dir) > 0.975
		_rapt_olhado += dt if encarando else -dt * 0.3
		_rapt_olhado = maxf(0.0, _rapt_olhado)
		_rapt_prox -= dt
		if _rapt_olhado > 1.6 or r.distancia(p) < 11 or _rapt_prox < 0:
			_fugir_raptor(r, p, encarando)
		return
	_rapt_prox -= dt
	if _rapt_prox > 0 or _tregua > 0 or p.z < -74 or p.z > -50 or bando.acabado or not na_trilha(p):
		return
	# escolhe um lugar a frente, fora da trilha
	var alvo := Vector3.ZERO
	for i in 14:
		var z := maxf(-81.0, p.z - _rng.randf_range(12, 19))
		alvo = Vector3(trilha(z) + (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(0.2, 2.4), 0, z)
		if _a_vista(alvo):
			break
	_rapt_ativo = _raptores[0]
	_rapt_ativo.ativar(alvo, p)
	_rapt_olhado = 0
	_rapt_prox = 14
	eventos["raptor"] = eventos.get("raptor", 0) + 1

## Sem tronco nem pedra entre a camera e o lugar.
func _a_vista(alvo: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(davi.cam.global_position, Vector3(alvo.x, altura(alvo.x, alvo.z) + 1.1, alvo.z), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _fugir_raptor(r: Vulto, p: Vector3, visto: bool) -> void:
	_rapt_prox = 99
	_rapt_olhado = -99
	if visto:
		await r.agir("Alerta", "assobio", 2)
	r.falar("rosnado", 0)
	var fora := (r.global_position - p) * Vector3(1, 0, 1)
	r.ir(r.global_position + Vector3(signf(r.global_position.x - trilha(r.global_position.z)) * 38, 0, 0) + fora.normalized() * 6, 6.5)
	await r.chegou
	if bando.ativo or _rapt_ativo != r:
		return
	r.recolher()
	_rapt_ativo = null
	_rapt_prox = _rng.randf_range(9, 17)

## O sangue do gigante chama o bando a cada cabo solto.
func cacada_do_sangue() -> void:
	cacada_fora("sangue", "O sangue atraiu os Deinonychus. Não dê as costas.")

## Uma cacada longe da trilha: nao conta para a da historia.
func cacada_fora(chave: String, texto: String) -> void:
	if bando.ativo or davi.morto:
		return
	_na_vila = true
	_bando_antes = bando.acabado
	bando.limite_z = -999.0
	bando.limite_sul = 999.0
	bando.iniciar()
	_dizer(chave, texto)

## Alguem veio ver por que o telefone tocou. So olha, e vai embora.
func visita_na_vila() -> void:
	if bando.ativo or davi.morto or _rapt_ativo:
		return
	var r := _raptores[0]
	_rapt_ativo = r
	r.ativar(Vector3(Mundo.CASA.x + 1.4, 0, Mundo.CASA.y + 9.5), davi.global_position)
	r.falar("assobio", 3)
	_rapt_olhado = 0.0
	_rapt_prox = 12.0
	eventos["visita"] = true

# ---------- a charneca: outro campo aberto, com o mesmo dono ----------
func _leste(dt: float, p: Vector3) -> void:
	var dentro := Mundo.CHARNECA.has_point(Vector2(p.x, p.z))
	if dentro and Missoes.visitar("charneca"):
		lugar.emit(Mundo.LUGARES["charneca"][0])
	if _rex.ativo and _rex.campo.position.x > 60:
		if p.x < 62 and not em_perigo():
			_rex.recolher()
		return
	if not dentro or _rex.ativo or _tregua > 0:
		return
	_t_leste -= dt
	if _t_leste < 0:
		_soltar_no_leste(p)

func _soltar_no_leste(p: Vector3) -> void:
	var c := Mundo.CHARNECA
	var norte := p.z > c.get_center().y
	_calado = 60
	_dizer("charneca", "A charneca ficou em silêncio. Agache no capim.")
	# passa ao lado, a uns 26 m: ele fareja ate 17. Quem sai da estrada e se abaixa no capim escapa
	var s := 1.0 if p.x < c.get_center().x else -1.0
	var v := 1.0 if norte else -1.0
	_por_rex(true, Vector3(p.x + 30 * s, 0, c.position.y - 12 if norte else c.end.y + 12),
		[Vector3(p.x + 27 * s, 0, p.z - 26 * v), Vector3(p.x + 27 * s, 0, p.z + 24 * v), Vector3(c.end.x + 16 if s > 0 else c.position.x - 16, 0, p.z + 10 * v)])

func _por_rex(no_leste: bool, p: Vector3, ronda: Array[Vector3]) -> void:
	_rex.campo = Mundo.CHARNECA.grow(-6) if no_leste else Rect2(-52, -3, 104, 41)
	_rex.entrar(p, ronda)

## Quem cai no barranco, ou fica escorregando sem sair do lugar, volta para o ultimo chao firme.
func _resgatar(dt: float, p: Vector3) -> void:
	var caiu := p.z < BARRANCO
	if davi.is_on_floor() and not caiu:
		_t_firme += dt
		if _t_firme > 1.0:
			_t_firme = 0.0
			_firme = [_firme[1], p]
	var tenta := davi.controle and Input.get_vector("esquerda", "direita", "frente", "tras").length() > 0.1
	if caiu:
		_t_preso += dt
	elif davi.is_on_floor() or _onde_preso.distance_to(p) > 0.8:
		_t_preso = 0.0
		_onde_preso = p
	elif tenta:
		_t_preso += dt
	if _t_preso < (0.8 if caiu else 2.0):
		return
	_t_preso = 0.0
	if caiu:
		_pescar()
		return
	var volta: Vector3 = _firme[0] if _firme[0] != Vector3.INF else _firme[1]
	if volta == Vector3.INF:
		volta = Vector3(p.x, altura(p.x, BARRANCO + 6) + 0.05, BARRANCO + 6)
	davi.global_position = volta + Vector3.UP * 0.05
	davi.mov.vel = Vector2.ZERO
	davi.reset_physics_interpolation()
	legenda.emit("Você escorregou e subiu de volta.", 4.0)

## Um Brachiosaurus do vale ergue pela mochila quem caiu no barranco e o devolve la em cima.
func _pescar() -> void:
	_caindo = true
	davi._sem_dano = 6.0
	davi.controle = false
	var volta: Vector3 = _firme[0] if _firme[0] != Vector3.INF else (_firme[1] if _firme[1] != Vector3.INF else Vector3(davi.global_position.x, 0, BARRANCO + 6))
	volta.y = altura(volta.x, volta.z) + 0.08
	var p := davi.global_position
	if not _salva_vidas:
		_salva_vidas = _novo("brachiosaurus", p, 1.5)
		_salva_vidas.set_meta("osso", Kit.no_osso(_salva_vidas, "cabeca"))
	var b := _salva_vidas
	b.visible = true
	b.process_mode = Node.PROCESS_MODE_INHERIT
	b.global_position = Vector3(p.x, FUNDO, p.z - 11.6)
	b.rotation.y = PI
	b.ocupado = true
	b.reset_physics_interpolation()
	var dur := b.anim.get_animation("Baixar").length
	b.anim.speed_scale = 1.0
	b.anim.play("Baixar")
	b.anim.seek(dur * 0.69, true)       # o pescoco ja esta embaixo, e vai subir
	var olhar := davi.cam.yaw
	davi.set_physics_process(false)
	davi.mov.vel = Vector2.ZERO
	b.falar("canto_gigante", 2)
	var osso: Node3D = b.get_meta("osso")
	var sobe := 0.0
	while sobe < 3.6 and is_inside_tree() and _caindo:
		await get_tree().physics_frame
		sobe += get_physics_process_delta_time()
		var k := smoothstep(0.0, 1.0, minf(1.0, sobe / 1.0))
		var boca := osso.global_position + Vector3(0, -2.4, 2.4)
		davi.cam.yaw = lerp_angle(olhar, 0.0, smoothstep(0.0, 0.6, sobe))
		davi.cam.pitch = lerpf(davi.cam.pitch, 0.10, 0.06)
		davi.global_position = p.lerp(boca, k)
	var de := davi.global_position
	var t := 0.0
	while t < 1.3 and is_inside_tree() and _caindo:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var k := smoothstep(0.0, 1.3, t)
		davi.global_position = de.lerp(volta, k) + Vector3.UP * sin(k * PI) * 0.8
	if not is_inside_tree():
		return
	b.visible = false
	b.process_mode = Node.PROCESS_MODE_DISABLED
	if not _caindo:                          # recomecou no meio
		return
	davi.set_physics_process(true)
	davi.controle = true
	davi.global_position = volta
	davi.reset_physics_interpolation()
	_caindo = false
	_t_preso = 0.0
	legenda.emit("Um Brachiosaurus ergueu você pela mochila.", 5.0)

func _limites() -> void:
	bando.limite_z = -80.0
	bando.limite_sul = -46.0

func _cacada() -> void:
	_atraiu = 0.0
	_rapt_ativo = null
	bando.iniciar()

func _ouvir(pos: Vector3, alcance: float) -> void:
	if davi.morto:
		return
	if molhado(pos):
		onda(pos, clampf(alcance / 9.0, 0.35, 1.2))
	# correr na mata chama o bando antes da hora
	if alcance > 13 and Mundo.CHARNECA.has_point(Vector2(pos.x, pos.z)) and not _rex.ativo:
		_t_leste = minf(_t_leste, 1.5)
	if not na_trilha(pos, 62):
		return
	if alcance > 13 and na_trilha(pos) and pos.z > -76 and pos.z < -50 and _tregua < 0 and not bando.ativo and not bando.acabado:
		_atraiu += 0.17
		if _atraiu > 0.3 and not eventos.has("avisou_bando"):
			eventos["avisou_bando"] = true
			_atraiu = 0.3
			_raptores[1].colocar(Vector3(trilha(pos.z) + 26, 0, pos.z - 10))
			_raptores[1].falar("assobio", 13)
			legenda.emit("Um assobio na mata. Eles ouvem quem corre. Ande.", 6.0)
	# e correr no campo traz o T. rex de volta
	if alcance > 13 and pos.z < 45 and pos.z > -6 and _tregua < 0 and eventos.get("rex", "") == "espera":
		eventos["rex"] = "correu"       # nem espera: vem cortar o caminho
		_calado = 120
		_por_rex(false, Vector3(trilha(pos.z) - 32, 0, clampf(pos.z - 25, 0, 30)), [Vector3(trilha(12), 0, 12), Vector3(20, 0, 24), Vector3(-10, 0, 6), Vector3(60, 0, 8)])
		_rex.atencao = 0.8
		_rex.ultimo = pos
	elif alcance > 13 and pos.z < 40 and pos.z > -6 and eventos.has("rex_saiu") and not _rex.ativo:
		eventos.erase("rex_saiu")
		_calado = 90
		_por_rex(false, Vector3(-50, 0, 12), [Vector3(clampf(pos.x, -40, 40), 0, clampf(pos.z, 0, 36)), Vector3(-10, 0, 6), Vector3(60, 0, 8)])

# ---------- T. rex: o silencio vem antes ----------
func _cena_rex() -> void:
	_calado = 120
	var vida: int = eventos.get("mortes", 0)
	await _esperar(3.0)
	var som := Kit.fonte3d(self, 160, 4)
	for i in 4:                      # so pisadas, sem nada visivel
		som.global_position = Vector3(-70 + i * 5, 2, 8)
		som.stream = Kit.som("pisada")
		som.play()
		davi.cam.tremor = maxf(davi.cam.tremor, 0.35 + i * 0.12)
		await _esperar(1.15)
	som.queue_free()
	if vida == 0 and Nivel.atual < 3 and not davi.morto and eventos.get("rex", "") == "espera":
		await Momentos.rex_na_nevoa(self)
		if not is_inside_tree():
			return
	if davi.morto or vida != eventos.get("mortes", 0) or eventos.get("rex", "") != "espera":
		return
	eventos["rex"] = "passando"
	_dizer("capim", "Agache no capim e apague a luz.")
	if Nivel.atual < 3 and vida == 0:              # primeiro ele so se mostra, do outro lado do campo
		_por_rex(false, Vector3(-52, 0, 20), [Vector3(-34, 0, 16), Vector3(-28, 0, 0), Vector3(-46, 0, -4), Vector3(-70, 0, 6)])
		return
	_por_rex(false, Vector3(-46, 0, 14), [Vector3(trilha(22) - 5, 0, 22), Vector3(24, 0, 9), Vector3(-6, 0, 2), Vector3(-22, 0, 26), Vector3(14, 0, 30), Vector3(60, 0, 6)])

# ---------- Quetzalcoatlus: avisa, e bica quem passa em pe por perto ----------
func _vigiar_ptero(dt: float, p: Vector3) -> void:
	var fim := _ptero._conduzir_golpe(dt)
	var d := _ptero.distancia(p)
	if not eventos.has("ptero"):
		if d < _ptero.dados.visao:
			eventos["ptero"] = "viu"
			_ptero.t = 0
			_calado = maxf(_calado, 9)
			_ptero.agir("Alerta", "matraca", 2)
		return
	if eventos["ptero"] == "saiu":
		if _ptero.destino == Vector3.INF:
			_ptero.recolher()
		return
	_ptero.t += dt
	if _ptero._golpe >= 0:
		return
	_ptero.olhar_para(p, dt)
	if d < _ptero.dados.alcance and _ptero.t > 1.6 and not davi.mov.agachado and not fim:
		eventos["bicou"] = true
		_ptero.golpear("matraca")
		_ptero.t = _ptero.dados.folego - 0.5
	elif _ptero.t > _ptero.dados.folego and not _ptero.ocupado:
		eventos["ptero"] = "saiu"
		_ptero.ir(Vector3(trilha(-36) - 46, 0, -48), _ptero.dados.ronda)

func _cena_manada() -> void:
	var m := get_children().filter(func(n: Node) -> bool: return n.has_meta("manada"))
	for b: Vulto in m:
		b.visible = true
		b.ir(b.global_position + Vector3(210, 0, 0), 1.7)
	await _esperar(5)
	m[0].falar("canto_gigante", 14)
	await _esperar(11)
	m[3].falar("canto_gigante", 12)

func _cena_torre() -> void:
	await _esperar(1.2)
	var r := Kit.fonte3d(self, 30, 6)
	r.global_position = torre + Vector3(0, 1, 1.5)
	r.stream = Kit.som("radio_lia")
	r.play()
	legenda.emit("[rádio] — Davi. Eu estou aqui embaixo. Vem me buscar.", 6)
	await _esperar(8)
	r.play()                         # identica, ate a respiracao
	legenda.emit("[rádio] — Davi. Eu estou aqui embaixo. Vem me buscar.", 6)
	await _esperar(7)
	if Missoes.feita("iara"):         # quem ja a conhece sabe o caminho
		eventos["fim"] = true
		terminou.emit()
	else:
		lugares.guia.comecar()
