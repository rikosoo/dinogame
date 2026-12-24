class_name Dono
extends Cacador
## O T. rex da cidade. Vem quando os pequenos gritam ou quando algo toca, e nao alcanca quem esta no fundo
## de um predio. De perto ele abaixa a cabeca: enxerga por baixo das marquises e pelas vitrines.

var abrigado := Callable()      # (posicao) -> bool

func seguro(p: Vector3) -> bool:
	return abrigado.is_valid() and abrigado.call(p)

func usar_regra(r: String) -> void:
	dados = dados.duplicate()
	dados.regra = r

func _linha_livre(p: Vector3) -> bool:
	if seguro(p):
		return false
	var olho := lerpf(1.7, dados.altura_olhos, clampf((distancia(p) - 9.0) / 14.0, 0, 1))
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * olho, p + Vector3.UP * (0.8 if davi.mov.agachado else 1.4), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _acerta() -> bool:
	return not seguro(davi.global_position) and super()

## Quem esta abrigado nao tem cheiro nem vulto: so o barulho conta.
func perceber(dt: float) -> void:
	if not seguro(davi.global_position):
		super(dt)
		return
	vendo = false
	distraido = maxf(0.0, distraido - dt)
	atencao = clampf(atencao - (0.0 if distraido > 0 else 0.10) * dt, 0.0, 0.75)

func _physics_process(dt: float) -> void:
	super(dt)
	if ativo and estado == CURIOSO and distraido > 0 and destino != Vector3.INF:      # algo toca: vai depressa
		vel = 5.2
