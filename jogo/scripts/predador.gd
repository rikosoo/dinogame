class_name Predador
extends Vulto
## Um animal que percebe o jogador. A atencao sobe com o que ele ve, ouve e cheira:
## 0,35 desperta a curiosidade e 1 e certeza. O que ele faz com isso fica em Rex e Bando.

enum {ROTINA, CURIOSO, ALERTA, ATAQUE, DESISTE}
const NOMES := ["rotina", "curioso", "ALERTA", "ATAQUE", "desiste"]

var dados: Especie
var davi: Davi
var estado := ROTINA
var t := 0.0                    # tempo no estado atual
var atencao := 0.0
var ultimo := Vector3.INF       # onde acha que o jogador esta
var vendo := false
var ativo := false              # fora de cena quando falso
var coberto := Callable()       # (posicao) -> bool: capim alto esconde quem se agacha
var distraido := 0.0            # segundos em que presta atencao em outra coisa
var _golpe := -1.0              # tempo desde o inicio do golpe

func preparar(jogador: Davi) -> void:
	davi = jogador
	dados = load("res://dados/%s.tres" % especie)
	giro = dados.giro
	corpo = dados.corpo
	Ruido.ouvido.connect(_escutar)
	Ruido.distracao.connect(_distrair)

func mudar(e: int) -> void:
	estado = e
	t = 0.0

func ativar(p: Vector3, olhar := Vector3.INF) -> void:
	colocar(p, olhar)
	recolher()
	ativo = true
	visible = true

## Volta ao estado inicial. Tambem interrompe golpe e rugido.
func recolher() -> void:
	ativo = false
	visible = false
	ocupado = false
	_acao += 1
	_golpe = -1.0
	atencao = 0.0
	distraido = 0.0
	ultimo = Vector3.INF
	vendo = false
	parar()
	mudar(ROTINA)

## Quanto o jogador aparece: 1 e andando em pe.
static func visibilidade(d: Davi, no_capim: bool) -> float:
	var v := d.mov.velocidade()
	var k := 0.45 if v < 0.3 else (1.35 if d.mov.correndo_de_fato() else 1.0)
	if d.mov.agachado:
		k *= 0.35 if no_capim else 0.55
	if d.lama > 0:
		k *= 0.75
	if d.iluminado():
		k = maxf(k, 0.6) * 1.7
	return k

func _escutar(pos: Vector3, alcance: float) -> void:
	if not ativo or davi.morto:
		return
	var a := alcance * dados.audicao
	var d := distancia(pos)
	if d < a:
		atencao = minf(0.8 if Nivel.paz() else 1.0, atencao + lerpf(0.42, 0.10, d / a) * Nivel.sente())
		ultimo = pos

## Pedra, fogo ou fita: desperta curiosidade, nunca certeza.
func _distrair(pos: Vector3, alcance: float, som: String) -> void:
	if not ativo or distancia(pos) > alcance * (1.0 if som == "fogo" else dados.audicao):
		return
	atencao = clampf(atencao, 0.6, 0.75)
	distraido = 1.6 if som == "fogo" else 7.0
	ultimo = pos

func perceber(dt: float) -> void:
	vendo = false
	distraido = maxf(0.0, distraido - dt)
	var p := davi.global_position
	var d := distancia(p)
	var ganho := 0.0
	if not davi.morto:
		var longe := dados.visao * visibilidade(davi, coberto.is_valid() and coberto.call(p))
		var dir := ((p - global_position) * Vector3(1, 0, 1)).normalized()
		if d < longe and frente().dot(dir) > cos(deg_to_rad(dados.angulo)) and _linha_livre(p):
			vendo = true
			ganho = lerpf(1.9, 0.25, d / longe) * (0.3 if distraido > 0 and d > 9 else 1.0)
			if distraido <= 0 or atencao >= 1.0:
				ultimo = p
		var nariz := dados.olfato * (1.0 + davi.ferimentos * 0.5) * (0.2 if davi.lama > 0 else 1.0)
		if d < nariz:
			ganho += 0.16 * (1.0 - d / nariz)
			if atencao > 0.35 and distraido <= 0:
				ultimo = p
	_farto -= dt
	# abaixado no capim, sem luz e sem sangrar: ele sente que ha algo, e passa
	var quieto: bool = davi.mov.agachado and davi.ferimentos == 0 and not davi.lanterna() and coberto.is_valid() and coberto.call(p)
	if quieto and not vendo and d > 5.0 and atencao <= 0.35 and atencao + ganho * dt > 0.3:
		ganho = 0.0
	if _farto > 0 and not vendo and atencao <= 0.3:      # so o cheiro nao o chama de novo tao cedo
		ganho = 0.0
	atencao = clampf(atencao + (ganho * Nivel.sente() if ganho > 0 else (0.0 if distraido > 0 else -0.10)) * dt, 0.0, 0.8 if Nivel.paz() else 1.0)

func _linha_livre(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * dados.altura_olhos, p + Vector3.UP * (0.8 if davi.mov.agachado else 1.4), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func olhar_para(p: Vector3, dt: float) -> void:
	rotation.y = rotate_toward(rotation.y, atan2(-(p.x - global_position.x), -(p.z - global_position.z)), dt * giro)

## Sente o cheiro e nao acha ninguem: a atencao nao subia nem caia, e o bicho ficava parado encarando uma pedra.
## Depois de um tempo olhando sem ver, desiste e segue a vida.
var _fixo := 0.0
var _farto := 0.0

func cansou_de_olhar(dt: float, parado: bool) -> bool:
	if vendo or distraido > 0:
		_fixo = 0.0
		return false
	_fixo += dt * (1.0 if parado else 0.35)
	if _fixo < 7.0:
		return false
	_fixo = 0.0
	_farto = 14.0
	atencao = 0.0
	ultimo = Vector3.INF
	parar()
	return true

## O T. rex ruge toda vez que aparece na tela, depois de um tempo fora dela. Parado ou na ronda, ele para e abre a boca;
## no meio de outra coisa, so a voz.
const SUMIDO := 5.0
const CALADO := 11.0
var _fora_da_tela := 99.0
var _rugiu_ha := 99.0
var _olhada := 0.0

func falar(som: String, db := 4.0) -> void:
	super(som, db)
	if som == "rugido":
		if db >= 12.0 and voz:                      # inteiro, para os momentos grandes
			voz.stream = Kit.som("rugido_inteiro")
			voz.play()
		_rugiu_ha = 0.0

func na_tela() -> bool:
	var c := get_viewport().get_camera_3d()
	var meio := global_position + Vector3.UP * centro()
	if not c or not visible or c.global_position.distance_to(meio) > 62.0 or not c.is_position_in_frustum(meio):
		return false
	for q: Vector3 in [meio, meio + frente() * 2.5 * scale.x + Vector3.UP * 1.3 * scale.x]:
		if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position, q, 1)).is_empty():
			return true
	return false

func rugir_ao_aparecer(dt: float, com_gesto := true) -> void:
	_rugiu_ha += dt
	_fora_da_tela += dt
	_olhada -= dt
	if _olhada > 0:
		return
	_olhada = 0.15
	if not na_tela():
		return
	var novo := _fora_da_tela > SUMIDO
	_fora_da_tela = 0.0
	if not novo or _rugiu_ha < CALADO or davi.morto:
		return
	var d := distancia(davi.global_position)
	davi.cam.tremor = maxf(davi.cam.tremor, clampf(1.25 - d / 55.0, 0.15, 1.0))
	if com_gesto and estado == ROTINA and not ocupado and _golpe < 0:
		agir("Rugir", "rugido", 12)
	else:
		falar("rugido", 12)

## Ate onde o corpo pode ir. O T. rex fica preso ao campo.
func limitar(p: Vector3) -> Vector3:
	return p

func golpear(som: String) -> void:
	parar()
	ocupado = true
	_acao += 1
	_golpe = 0.0
	anim.speed_scale = 1.0
	anim.play("Golpe", 0.08)
	falar(som, 4)

## Conduz o golpe. Devolve true no quadro em que ele termina.
func _conduzir_golpe(dt: float) -> bool:
	if _golpe < 0:
		return false
	var antes := _golpe
	_golpe += dt
	if antes < dados.preparo:
		olhar_para(davi.global_position, dt * 0.6)
		if distancia(davi.global_position) > dados.alcance * 0.6:     # o bote avanca junto
			var p := limitar(global_position + frente() * dados.ataque * dt)
			if desviar.is_valid():
				p = desviar.call(p, corpo)
			global_position = Vector3(p.x, altura.call(p.x, p.z), p.z)
		if _golpe >= dados.preparo and _acerta():
			davi.ferir(Nivel.dano(dados.dano), global_position, dados.regra)
	if _golpe > anim.get_animation("Golpe").length:
		_golpe = -1.0
		ocupado = false
		return true
	return false

func _acerta() -> bool:
	var d := distancia(davi.global_position)
	var dir := ((davi.global_position - global_position) * Vector3(1, 0, 1)).normalized()
	return d < dados.alcance * 1.12 and (frente().dot(dir) > 0.55 or d < dados.alcance * 0.4)
