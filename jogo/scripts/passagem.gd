class_name Passagem
extends Regiao
## Base dos lugares pequenos entre duas regioes: terreno em grade, troncos que barram os animais,
## ponto seguro e partida gravada. Cerca e Planicie herdam daqui.

const PASSO := 2.0

var numero := 0                  # a cena, em Jogo
var missao := ""
var meia := 80.0                 # meia largura
var z_sul := 40.0
var z_norte := -120.0
var l := Lugares.new()
var seguro := Vector2.ZERO
var _alturas := PackedFloat32Array()
var _nx := 0
var _nz := 0
var _obst := {}
var _dica := {}
var _t := 0.0
var _cena := 0                   # troca quando algo interrompe uma cena

func _alt(_x: float, _z: float) -> float:
	return 0.0

## 1 no meio do caminho, 0 fora dele.
func _terra(_x: float, _z: float) -> float:
	return 0.0

func altura(x: float, z: float) -> float:
	var fx := clampf((x + meia) / PASSO, 0, _nx - 1.001)
	var fz := clampf((z - z_norte) / PASSO, 0, _nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var a := lerpf(_alturas[j * _nx + i], _alturas[j * _nx + i + 1], fx - i)
	return lerpf(a, lerpf(_alturas[(j + 1) * _nx + i], _alturas[(j + 1) * _nx + i + 1], fx - i), fz - j)

func _em(q: Vector2, y := 0.0) -> Vector3:
	return Vector3(q.x, altura(q.x, q.y) + y, q.y)

func _malha_do_chao(mat: Material, cor: Callable) -> void:
	_nx = int(meia * 2 / PASSO) + 1
	_nz = int((z_sul - z_norte) / PASSO) + 1
	_alturas.resize(_nx * _nz)
	for j in _nz:
		for i in _nx:
			_alturas[j * _nx + i] = _alt(-meia + i * PASSO, z_norte + j * PASSO)
	var faixa := 25
	for de in range(0, _nz - 1, faixa):              # em faixas, para descartar o que esta fora da tela
		var ate := mini(de + faixa, _nz - 1)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in range(de, ate + 1):
			for i in _nx:
				var x := -meia + i * PASSO
				var z := z_norte + j * PASSO
				var e := _alturas[j * _nx + maxi(i - 1, 0)] - _alturas[j * _nx + mini(i + 1, _nx - 1)]
				var f := _alturas[maxi(j - 1, 0) * _nx + i] - _alturas[mini(j + 1, _nz - 1) * _nx + i]
				st.set_color(cor.call(x, z))
				st.set_normal(Vector3(e, 2 * PASSO, f).normalized())
				st.set_uv(Vector2(x, z))
				st.add_vertex(Vector3(x, _alturas[j * _nx + i], z))
		for j in ate - de:
			for i in _nx - 1:
				var a := j * _nx + i
				for k in [a, a + 1, a + _nx, a + 1, a + _nx + 1, a + _nx]:
					st.add_index(k)
		st.generate_tangents()
		st.set_material(mat)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		add_child(mi)
		mi.create_trimesh_collision()

## Paredes invisiveis nas quatro bordas.
func _fechar(folga: float) -> void:
	var meio := (z_sul + z_norte) / 2
	var fundo := z_sul - z_norte
	for s in [-1, 1]:
		_parede(Vector3(s * (meia - folga), 10, meio), Vector3(1, 60, fundo))
	_parede(Vector3(0, 10, z_sul - folga), Vector3(meia * 2, 60, 1))
	_parede(Vector3(0, 10, z_norte + folga), Vector3(meia * 2, 60, 1))

func _montar_pecas() -> void:
	l.campo = self
	for q: Node in [l.crias, l.chifres, l.guia, l.torres, l.eremita, l.promessa, l.cinco, l.rui, l.balsa, l.minas, l.teatro, l.gigante]:      # aqui so servem as pecas de montar
		q.free()
	add_child(l)

func _obstaculo(x: float, z: float, r: float) -> void:
	var c := Vector2i(floori(x / 4), floori(z / 4))
	if not _obst.has(c):
		_obst[c] = []
	_obst[c].append(Vector3(x, z, r))

func _tronco_fisico(corpo: StaticBody3D, x: float, z: float, e: float) -> void:
	super(corpo, x, z, e)
	_obstaculo(x, z, 0.3)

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

## Cone baixo que sai da agua: da para subir andando, ate agachado.
func _pedra(q: Vector2, mat: Material, chao: float, raio: float) -> void:
	var base := chao - 0.15
	var alto := 0.15 - base
	var m := CylinderMesh.new()
	m.top_radius = raio
	m.bottom_radius = raio + alto * 1.15
	m.height = alto
	m.radial_segments = 11
	m.rings = 1
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = Vector3(q.x, base + alto / 2, q.y)
	mi.rotation.y = _rng.randf() * TAU
	var c := StaticBody3D.new()
	c.set_meta("piso", "Pedra")
	c.set_meta("som", 1.0)
	var f := CollisionShape3D.new()
	f.shape = m.create_convex_shape()
	c.add_child(f)
	mi.add_child(c)
	add_child(mi)
	_obstaculo(q.x, q.y, 0.7)

## Acerta tudo com o passo da missao: ao entrar, ao continuar e ao renascer.
func repor() -> void:
	_cena += 1

func alvo(_id: String) -> Vector2:
	return Vector2.INF

func abrigar(p: Vector2) -> void:
	seguro = p
	guardar()

## Quem refaz o comeco com uma partida mais adiante nao perde essa partida.
func guardar() -> void:
	super()
	if Missoes.partida.is_empty() or Missoes.partida.get("cena", -1) == numero:
		Missoes.guardar_partida({"cena": numero, "seguro": seguro, "mochila": Mochila.copia()})

func continuar(e: Dictionary) -> void:
	if e.has("mochila"):
		Mochila.carregar(e.mochila)
	seguro = e.get("seguro", seguro)
	davi.reviver(_em(seguro, 0.05), 0.0)
	repor()

func renascer() -> void:
	_devolver()
	eventos["mortes"] = eventos.get("mortes", 0) + 1
	davi.reviver(_em(seguro, 0.05), 0.0)
	repor()

func _dizer(chave: String, texto: String, s := 5.0) -> void:
	if not _dica.has(chave) and Nivel.dicas():
		_dica[chave] = true
		legenda.emit(texto, s)

func qualidade(n: int) -> void:
	_amb.volumetric_fog_enabled = n > 0
	_amb.ssao_enabled = n == 2
	for c in _capim:
		c.visibility_range_end = c.get_meta("fim") * [0.55, 0.8, 1.2][n]
