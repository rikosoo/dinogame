class_name Planador
extends Predador
## Quetzalcoatlus da montanha. No ar da voltas sobre o abismo e mergulha em quem anda em pe no claro;
## na crista desce e caminha entre as pedras. Quem se abaixa deixa de parecer uma presa.
## O modelo so tem animacoes de chao: em voo os ossos sao postos aqui, com a pele da asa entre eles.

enum {FORA, RONDA, MERGULHO, SOBE, POUSA, ANDA, CACA, PARTE}
const ESTADOS := ["fora", "ronda", "MERGULHO", "sobe", "pousa", "anda", "CAÇA", "parte"]
const DESCE := 2.7                  # segundos do aviso ate passar no chao
const REGRA := "Ele mergulha em quem anda de pé no céu limpo.\nAbaixe-se, ou espere a nuvem."
const REGRA_PE := "Quem está de pé parece presa.\nAbaixe-se e deixe ele passar."
const GIRO_VOO := 0.34

signal avisou
signal passou(acertou: bool)
signal pousou

var modo := FORA
var nuvem := Callable()             # 0 ceu limpo, 1 dentro da nuvem
var na_corda := false
var centro_voo := Vector2(-40, 0)
var raio_voo := 21.0
var teto := 20.0                    # altura da ronda
var manso := false                  # so da voltas
var rota: Array[Vector2] = []
var _tv := 0.0                      # tempo no modo
var _ang := 0.0
var _de := Vector3.ZERO
var _alvo := Vector3.ZERO
var _sai := Vector3.ZERO
var _i := 0
var _espera := 0.0
var _sumiu := 0.0                   # segundos sem ver o jogador durante a caca
var _abre := 1.0                    # 1 asas abertas
var _bate := 0.0
var _esq: Skeleton3D
var _osso := {}
var _pele: ImmediateMesh
var _pele_mi := MeshInstance3D.new()
var _mat_pele := StandardMaterial3D.new()

func preparar(jogador: Davi) -> void:
	super(jogador)
	dados = dados.duplicate()
	dados.regra = REGRA_PE
	_esq = find_children("*", "Skeleton3D", true, false)[0]
	for b in _esq.get_bone_count():
		_osso[_esq.get_bone_name(b)] = b
	_mat_pele.albedo_color = Color(0.085, 0.075, 0.068)
	_mat_pele.albedo_texture = load("res://texturas/escamas.png")
	_mat_pele.roughness = 0.75
	_mat_pele.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_pele.backlight_enabled = true
	_mat_pele.backlight = Color(0.16, 0.07, 0.05)
	_pele = ImmediateMesh.new()
	_pele_mi.mesh = _pele
	_esq.add_child(_pele_mi)
	atingido.connect(_atingido)

func _por(m: int) -> void:
	modo = m
	_tv = 0.0

func voando() -> bool:
	return modo in [RONDA, MERGULHO, SOBE, POUSA, PARTE]

func perigoso() -> bool:
	return modo in [MERGULHO, CACA] or _golpe >= 0

func sumir() -> void:
	recolher()
	_chao()
	_por(FORA)

## Comeca a dar voltas; pos so importa na primeira vez.
func rondar(c: Vector2, r: float, alto: float) -> void:
	var estava := voando()
	centro_voo = c
	raio_voo = r
	teto = alto
	atencao = 0.0
	ativo = true
	visible = true
	ocupado = false
	_golpe = -1.0
	anim.stop()
	if estava:
		_volta()
	else:
		_ang = 2.4
		global_position = _na_ronda(_ang)
		reset_physics_interpolation()
		_por(RONDA)

func pousar(em: Vector2, por: Array[Vector2]) -> void:
	rota = por
	_i = 0
	if not voando():
		global_position = Vector3(em.x - 60, altura.call(em.x, em.y) + 26, em.y - 10)
		reset_physics_interpolation()
	ativo = true
	visible = true
	ocupado = false
	_golpe = -1.0
	atencao = 0.0
	anim.stop()
	_de = global_position
	_alvo = Vector3(em.x, altura.call(em.x, em.y), em.y)
	_por(POUSA)

## Direto no chao, sem cena: ao renascer e nas fotos.
func no_chao(em: Vector2, por: Array[Vector2]) -> void:
	recolher()
	ativo = true
	visible = true
	rota = por
	_i = 0
	_chao()
	colocar(Vector3(em.x, 0, em.y), Vector3(por[0].x, 0, por[0].y))
	_por(ANDA)

func _chao() -> void:
	_pele_mi.visible = false
	_esq.reset_bone_poses()
	anim.play("Parado")

func _na_ronda(a: float) -> Vector3:
	return Vector3(centro_voo.x + cos(a) * raio_voo, teto + sin(a * 2.0) * 1.6, centro_voo.y + sin(a) * raio_voo)

func _volta() -> void:
	_de = global_position
	_ang = atan2(_de.z - centro_voo.y, _de.x - centro_voo.x) + 0.9
	_por(SOBE)

func _atingido(_tipo: String) -> void:
	if modo in [ANDA, CACA]:
		partir()

func partir() -> void:
	falar("matraca", 5)
	falar_asas()
	recolher()
	ativo = true
	visible = true
	anim.stop()
	_de = global_position
	_alvo = _de + Vector3(-70, 26, -20)
	_por(PARTE)

func falar_asas() -> void:
	_pes.stream = Kit.som("asas")
	_pes.volume_db = 4
	_pes.pitch_scale = randf_range(0.9, 1.05)
	_pes.play()

# ---------- percepcao ----------

func _coberto() -> bool:
	if na_corda:                      # no paredao nao ha onde se esconder
		return false
	var de := global_position + Vector3.UP * (2.6 if voando() else dados.altura_olhos) * scale.x
	var q := PhysicsRayQueryParameters3D.create(de, davi.global_position + Vector3.UP * (0.7 if davi.mov.agachado else 1.3), 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## Quanto ele percebe agora, por segundo. Negativo: vai esquecendo.
func _ganho() -> float:
	var n: float = nuvem.call()
	var baixo: bool = davi.mov.agachado and not na_corda
	if voando():
		if n > 0.55 or _coberto():
			return -0.35
		if baixo:
			return -0.12 if davi.mov.velocidade() < 0.3 else 0.02
		return 0.42 if na_corda else 0.65 if davi.mov.correndo_de_fato() else 0.30
	var d := distancia(davi.global_position)
	var ve := lerpf(26.0, 8.5, n) if not baixo else lerpf(5.0 if davi.mov.velocidade() > 0.3 else 3.0, 2.4, n)
	if absf(davi.global_position.y - global_position.y) > 5.5 or d > ve or _coberto():
		return -0.16
	return lerpf(1.5, 0.35, d / ve) * (0.55 if baixo else 1.0)

func _escutar(pos: Vector3, alcance: float) -> void:
	if not ativo or davi.morto or manso:
		return
	if modo in [ANDA, CACA] and distancia(pos) < alcance * 1.1:
		atencao = minf(0.95, atencao + (0.30 if alcance > 8 else 0.05) * Nivel.sente())
		ultimo = pos
	elif modo == RONDA and alcance > 12 and nuvem.call() < 0.55:
		atencao = minf(0.95, atencao + 0.04)

func _distrair(pos: Vector3, alcance: float, som: String) -> void:
	if som == "rugido" and modo in [ANDA, CACA] and distancia(pos) < 45:
		partir()
		return
	if modo in [ANDA, CACA] and distancia(pos) < alcance * 1.4:
		ultimo = pos
		distraido = 7.0
		if modo == ANDA:
			ir(pos, 2.4 * scale.x)
			_espera = 4.0

# ---------- quadro a quadro ----------

func _physics_process(dt: float) -> void:
	if modo == FORA or not is_inside_tree():
		return
	_tv += dt
	if voando():
		_voar(dt)
	else:
		_andar_por_ai(dt)

func _voar(dt: float) -> void:
	var antes := global_position
	var p := antes
	var bate := 0.35
	match modo:
		RONDA:
			_ang += GIRO_VOO * dt
			p = _na_ronda(_ang)
			if not manso:
				var g := _ganho()
				var era := atencao
				atencao = clampf(atencao + g * (Nivel.sente() if g > 0 else 1.0) * dt, 0.0, 1.0)
				if era < 0.45 and atencao >= 0.45:
					falar("matraca", 6)
					avisou.emit()
				if atencao >= 1.0 and not davi.morto and _tv > 2.0:
					_mergulhar()
		MERGULHO:
			var u := clampf(_tv / DESCE, 0.0, 1.0)
			if u < 0.68:                           # depois disso nao corrige mais
				_alvo = davi.global_position
			var fim := _alvo + Vector3.UP * (0.2 if not na_corda else -1.2)
			var meio := (_de + fim) / 2 + Vector3.UP * 4.0
			var k := u * u * (3.0 - 2.0 * u) * 0.6 + u * 0.4
			p = _de.lerp(meio, k).lerp(meio.lerp(fim, k), k)
			_abre = move_toward(_abre, 0.72, dt)
			bate = 0.05
			if u >= 1.0:
				_passar()
		SOBE:
			var u := clampf(_tv / 4.2, 0.0, 1.0)
			var k := u * u * (3.0 - 2.0 * u)
			p = _de.lerp(_de + _sai, sin(u * PI / 2)).lerp(_na_ronda(_ang), k)
			bate = 1.0
			if u >= 1.0:
				_por(RONDA)
		POUSA:
			var u := clampf(_tv / 4.5, 0.0, 1.0)
			var k := 1.0 - pow(1.0 - u, 2.2)
			p = _de.lerp(_alvo, k) + Vector3.UP * sin(u * PI) * 3.0
			bate = 0.3 + u * 1.1
			if u >= 1.0:
				_chao()
				colocar(_alvo)
				falar_asas()
				cam.tremor = maxf(cam.tremor, 0.6 * clampf(1.0 - distancia(cam.global_position) / 40.0, 0, 1))
				_espera = 1.5
				_por(ANDA)
				pousou.emit()
				return
		PARTE:
			var u := clampf(_tv / 5.0, 0.0, 1.0)
			p = _de.lerp(_alvo, u * u * 0.6 + u * 0.4)
			bate = 1.2
			if u >= 1.0:
				sumir()
				return
	if modo != MERGULHO:
		_abre = move_toward(_abre, 1.0, dt * 0.5)
	global_position = p
	var v := p - antes
	if Vector2(v.x, v.z).length() > 0.02:
		rotation.y = lerp_angle(rotation.y, atan2(-v.x, -v.z), 1.0 - exp(-3.5 * dt))
	_bate += dt * (1.5 + bate * 4.5)
	_posar(bate, clampf(-v.y / maxf(v.length(), 0.001), -0.6, 0.8))

func _mergulhar() -> void:
	_de = global_position
	falar("rasante", 9)
	_por(MERGULHO)

## Rente ao chao. So pega quem esta em pe, a descoberto e fora da nuvem.
func _passar() -> void:
	var d := davi.global_position.distance_to(_alvo)
	var pega: bool = d < 2.4 and (na_corda or not davi.mov.agachado) and nuvem.call() < 0.75 and not _coberto()
	atencao = 0.0 if pega else 0.25
	cam.tremor = maxf(cam.tremor, 0.9 * clampf(1.0 - d / 14.0, 0, 1))
	falar_asas()
	if pega:
		davi.ferir(Nivel.dano(1), global_position, REGRA)
	_de = global_position
	_sai = Vector3(-frente().x * -16.0, 7.0, frente().z * 16.0)
	_ang = atan2(_de.z - centro_voo.y, _de.x - centro_voo.x) + 1.4
	_por(SOBE)
	passou.emit(pega)

func _andar_por_ai(dt: float) -> void:
	super._physics_process(dt)
	distraido = maxf(0.0, distraido - dt)
	if _conduzir_golpe(dt):
		_espera = dados.folego * 0.6
	if davi.morto or ocupado:
		return
	var p := davi.global_position
	var d := distancia(p)
	var g := _ganho() if distraido <= 0 else -0.2
	var era := atencao
	atencao = clampf(atencao + g * (Nivel.sente() if g > 0 else 1.0) * dt, 0.0, 0.9 if Nivel.paz() else 1.0)
	if g > 0:
		ultimo = p
	if era < 0.45 and atencao >= 0.45:
		falar("matraca", 5)
		avisou.emit()
	if modo == ANDA:
		if atencao >= 1.0:
			_sumiu = 0.0
			_por(CACA)
			return
		if atencao > 0.45 and distraido <= 0:            # para e olha
			parar()
			if ultimo != Vector3.INF:
				olhar_para(ultimo, dt * 0.6)
			return
		if destino == Vector3.INF:
			_espera -= dt
			if _espera <= 0:
				_espera = 2.2
				_i = (_i + 1) % rota.size()
				ir(Vector3(rota[_i].x, 0, rota[_i].y), 1.7 * scale.x)
		return
	# CACA
	_sumiu = 0.0 if g > 0 else _sumiu + dt
	_espera -= dt
	var pegavel: bool = (na_corda or not davi.mov.agachado) and absf(p.y - global_position.y) < 5.5
	if d < dados.alcance * 0.8 and pegavel and _espera <= 0 and g > 0:
		golpear("matraca")
		return
	if _sumiu > 4.0:
		atencao = 0.3
		ultimo = Vector3.INF
		_espera = 1.0
		_por(ANDA)
	elif d > dados.alcance * 0.7 and ultimo != Vector3.INF and distancia(ultimo) > 2.5:
		ir(ultimo, 3.0 * Nivel.rapidez())
	else:
		parar()
		olhar_para(p, dt)

func _acerta() -> bool:
	return (na_corda or not davi.mov.agachado) and super()

# ---------- pose de voo ----------

func _apontar(nome: String, dir: Vector3, feito: Dictionary) -> void:
	var b: int = _osso[nome]
	var pai := _esq.get_bone_parent(b)
	var gp: Transform3D = feito.get(pai, _esq.get_bone_global_pose(pai) if pai >= 0 else Transform3D.IDENTITY)
	var rest := _esq.get_bone_global_rest(b).basis.orthonormalized()
	var g := Basis(Quaternion(rest.y.normalized(), dir.normalized())) * rest
	var t := Transform3D(g, gp * _esq.get_bone_rest(b).origin)
	feito[b] = t
	_esq.set_bone_pose_rotation(b, (gp.basis.orthonormalized().inverse() * g).get_rotation_quaternion())
	_esq.set_bone_pose_position(b, _esq.get_bone_rest(b).origin)

## bate: forca da batida; cai: quanto o corpo aponta para baixo.
func _posar(bate: float, cai: float) -> void:
	var f := {}
	var a := sin(_bate) * bate * 0.55 + 0.12
	var b := sin(_bate - 0.9) * bate * 0.5
	var incl := Basis(Vector3.RIGHT, cai * 0.8)
	var pes := {}
	_apontar("quadril", incl * Vector3(0, 0.12, 1), f)
	_apontar("peito", incl * Vector3(0, 0.10, 1), f)
	_apontar("pescoco1", incl * Vector3(0, 0.40, 0.92), f)
	_apontar("pescoco2", incl * Vector3(0, 0.16, 1), f)
	_apontar("cabeca", incl * Vector3(0, -0.16, 1), f)
	for s in ["E", "D"]:
		var k := 1.0 if s == "E" else -1.0
		_apontar("asa" + s, incl * Vector3(k, 0.25 + a, 0.28), f)
		_apontar("mao" + s, incl * Vector3(k * _abre, 0.02 + a, 0.35), f)
		_apontar("dobra" + s, incl * Vector3(k * _abre, b * 0.8 + 0.05, -0.30 - (1.0 - _abre) * 2.0), f)
		_apontar("coxa" + s, incl * Vector3(k * 0.30, -0.16, -1), f)
		_apontar("canela" + s, incl * Vector3(k * 0.16, -0.05, -1), f)
		_apontar("pe" + s, incl * Vector3(k * 0.10, -0.25, -1), f)
	for n: String in ["asaE", "asaD", "maoE", "maoD", "dobraE", "dobraD", "canelaE", "canelaD", "peE", "peD", "quadril"]:
		pes[n] = f[_osso[n]]
	_esticar(pes)

## A pele vai do ombro a ponta do dedo e volta em curva ate o tornozelo.
func _esticar(f: Dictionary) -> void:
	_pele_mi.visible = true
	_pele.clear_surfaces()
	_pele.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat_pele)
	for s in ["E", "D"]:
		var dobra: Transform3D = f["dobra" + s]
		var ombro: Vector3 = f["asa" + s].origin
		var cotovelo: Vector3 = f["mao" + s].origin
		var punho: Vector3 = dobra.origin
		var ponta := dobra * Vector3(0, 2.62, 0)
		var pe: Vector3 = f["pe" + s].origin
		var anca: Vector3 = f["canela" + s].origin.lerp(f["quadril"].origin, 0.6)
		var cima := [ombro, cotovelo, punho, punho.lerp(ponta, 0.35), punho.lerp(ponta, 0.7), ponta]
		var baixo := []
		for i in 6:
			var u := i / 5.0
			var q: Vector3 = (anca if i == 0 else pe.lerp(ponta, pow(u, 0.9)))
			if i > 0:
				var c: Vector3 = cima[i]
				q = q.lerp(c, sin(u * PI) * 0.34)            # bordo cavado
				q.y -= sin(u * PI) * 0.10
			baixo.append(q)
		for i in 5:
			for j in 3:                                       # tres faixas, com uma leve barriga
				var l0 := j / 3.0
				var l1 := (j + 1) / 3.0
				var v := []
				for w: Array in [[i, l0], [i + 1, l0], [i, l1], [i + 1, l1]]:
					var r: Vector3 = cima[w[0]].lerp(baixo[w[0]], w[1])
					r.y += sin(w[1] * PI) * 0.09
					v.append([r, Vector2(w[0] * 0.5, w[1] * 1.4)])
				for tri: Array in [[0, 1, 2], [1, 3, 2]]:
					var n: Vector3 = (v[tri[1]][0] - v[tri[0]][0]).cross(v[tri[2]][0] - v[tri[0]][0]).normalized()
					var ordem := tri if n.y < 0 else [tri[0], tri[2], tri[1]]      # as duas asas com o mesmo lado para cima
					n = n if n.y > 0 else -n
					for q: int in ordem:
						_pele.surface_set_normal(n)
						_pele.surface_set_uv(v[q][1])
						_pele.surface_add_vertex(v[q][0])
	_pele.surface_end()
