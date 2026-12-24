class_name Locomocao
extends RefCounted
## Regras do movimento, sem fisica nem cena. Testadas em testes/testes.gd.

const COIOTE := 0.1    # ainda pula logo depois de sair da beirada
const MEMORIA := 0.12  # lembra do pulo pedido logo antes de tocar o chao

var andar := 1.9
var correr := 4.8
var agachado_vel := 1.1
var aceleracao := 14.0
var aceleracao_ar := 4.0
var altura_pulo := 0.75
var gravidade := 16.0
var folego_corrida := 9.0
var folego_descanso := 7.0
var custo_pulo := 0.1
var passo_andar := 0.8
var passo_correr := 1.55
var passo_agachado := 0.6
var som_agachado := 1.5
var som_andar := 4.0
var som_correr := 14.0
var som_pulo := 4.0

var vel := Vector2.ZERO       # horizontal (x, z)
var vel_y := 0.0
var folego := 1.0
var cansado := false
var agachado := false
var correndo := false
var no_chao := true
var fase := 0.0               # ciclo da passada; os pes tocam o chao em 0.25 e 0.75
var deu_passo := false
var pulou := false
var impacto := 0.0

var _fora := 0.0
var _querer := 99.0

func velocidade() -> float:
	return vel.length()

func correndo_de_fato() -> bool:
	return velocidade() > (andar + correr) / 2.0

## Devolve a velocidade vertical media do quadro.
func atualizar(dt: float, direcao: Vector2, quer_correr: bool, quer_agachar: bool, saltar: bool, tocando: bool, pode_levantar: bool, sentido := 1) -> float:
	deu_passo = false
	pulou = false
	impacto = 0.0
	var antes := no_chao
	no_chao = tocando and vel_y <= 0.0
	if no_chao and not antes:
		impacto = -vel_y
	if no_chao or antes:
		_fora = 0.0
	else:
		_fora += dt
	if no_chao:
		vel_y = 0.0

	agachado = quer_agachar or (agachado and not pode_levantar)
	if folego <= 0.0:
		cansado = true
	elif folego >= 0.3:
		cansado = false
	correndo = quer_correr and direcao.length() > 0.1 and not agachado and not cansado
	var alvo := agachado_vel if agachado else (correr if correndo else andar)
	vel = vel.move_toward(direcao * alvo, (aceleracao if no_chao else aceleracao_ar) * dt)
	folego = clampf(folego + (-dt / folego_corrida if correndo else dt / folego_descanso), 0.0, 1.0)

	_querer = 0.0 if saltar else _querer + dt
	if _querer < MEMORIA and _fora < COIOTE and vel_y <= 0.0 and not agachado and folego > custo_pulo:
		vel_y = sqrt(2.0 * gravidade * altura_pulo)
		pulou = true
		no_chao = false
		_querer = 99.0
		_fora = 99.0
		folego -= custo_pulo
	var media := 0.0
	if not no_chao:
		media = vel_y - gravidade * dt / 2.0
		vel_y = maxf(-30.0, vel_y - gravidade * dt)

	if no_chao and velocidade() > 0.25:
		var f := fase + sentido * velocidade() * dt / (2.0 * comprimento_passo())
		deu_passo = floorf(f * 2.0 - 0.5) != floorf(fase * 2.0 - 0.5)
		fase = fposmod(f, 1.0)
	return media

func comprimento_passo() -> float:
	return passo_agachado if agachado else (passo_correr if correndo_de_fato() else passo_andar)

func som_do_passo() -> float:
	return som_agachado if agachado else (som_correr if correndo_de_fato() else som_andar)

static func som_da_queda(v: float) -> float:
	return 0.0 if v < 1.5 else minf(22.0, 2.2 * v)
