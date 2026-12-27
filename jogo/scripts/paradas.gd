class_name Paradas
extends Node3D
## Os lampioes azuis: pontos no caminho, a pe de cada um da para voltar pelo mapa. Acendem quando ele passa perto.

const PERTO := 9.0
## cena: [chave, nome, onde]
const ONDE := {
	0: [["encruza", "Encruzilhada do sul", Vector2(-4.5, 82.5)], ["curva_o", "Curva da estrada velha", Vector2(-193, 18)], ["norte_o", "Estrada velha, ao norte", Vector2(-128, -49)], ["norte", "Encontro das estradas, ao norte", Vector2(-20, -60)],
		["lagoa", "Trilha do lago", Vector2(1, -14)], ["leste_s", "Estrada do leste, ao sul", Vector2(58, 77)], ["charco", "Beira da charneca", Vector2(141, 16)], ["ponta_l", "Ponta da estrada do leste", Vector2(203, -10)], ["norte_l", "Estrada do leste, ao norte", Vector2(66, -58.5)]],
	7: [["reta_1", "Estrada Reta, começo", Vector2(4.6, 66)], ["reta_2", "Caminhão da Gênesis", Vector2(4.4, 7)], ["reta_3", "Acampamento da família", Vector2(4.8, -36)], ["reta_4", "Barreira da estrada", Vector2(-4.8, -86)]],
	8: [["cid_casa", "Porta da casa aberta", Vector2(5.2, 44)], ["cid_cruz", "Esquina do correio", Vector2(5.0, -15.4)], ["cid_hosp", "Porta do hospital", Vector2(-60, -15.4)], ["cid_esc", "Porta da escola", Vector2(60, -15.4)], ["cid_praca", "Banco da praça", Vector2(38, 21)], ["cid_norte", "Barricada do ônibus", Vector2(5.2, -66)]],
	9: [["cen_farm", "Porta dos fundos da farmácia", Vector2(-5.6, -6)], ["cen_cruz", "Esquina do cinema", Vector2(5.4, -57)], ["cen_o", "Travessa oeste", Vector2(-58, -47)], ["cen_l", "Travessa leste", Vector2(58, -47)], ["cen_hotel", "Porta do hotel", Vector2(-5.6, -104)], ["cen_fim", "Escada da central", Vector2(-5.4, -153)]],
}

var _cena: Node3D
var _numero := 0
var _luzes := {}
var _t := 0.0

static func chave(k: String) -> String:
	return "azul_" + k

static func acesa(k: String) -> bool:
	return Missoes.itens.has(chave(k))

## [nome, ponto] das que ele ja acendeu.
static func pontos(c: int) -> Array:
	return ONDE.get(c, []).filter(func(q: Array) -> bool: return acesa(q[0])).map(func(q: Array) -> Array: return [q[1], q[2]])

static func apagadas(c: int) -> Array:
	return ONDE.get(c, []).filter(func(q: Array) -> bool: return not acesa(q[0])).map(func(q: Array) -> Vector2: return q[2])

## Na floresta, nenhuma arvore nasce em cima do lampiao.
static func limpo(q: Vector2) -> bool:
	return ONDE[0].any(func(o: Array) -> bool: return q.distance_to(o[2]) < 2.2)

static func criar(cena: Node3D, l: Lugares, numero: int) -> void:
	if not ONDE.has(numero):
		return
	var p := Paradas.new()
	p._cena = cena
	p._numero = numero
	cena.add_child(p)
	for q: Array in ONDE[numero]:
		p._lampiao(l, q)

func _lampiao(l: Lugares, q: Array) -> void:
	var o: Vector2 = q[2]
	var g := Node3D.new()                            # o poste fica ao lado; no ponto ele aparece em pe
	g.position = Vector3(o.x + 0.9, _cena.altura(o.x + 0.9, o.y), o.y)
	add_child(g)
	var ferro := Sala.velho("escuro")
	l._bloco(g, Vector3(0, 1.1, 0), Vector3(0.09, 2.3, 0.09), ferro)
	l._bloco(g, Vector3(-0.18, 2.2, 0), Vector3(0.42, 0.05, 0.05), ferro, false)
	for y: float in [1.72, 2.06]:
		l._roda(g, Vector3(-0.34, y, 0), 0.12, 0.04, ferro)
	var vidro := l._cor(Color(0.20, 0.52, 0.95), 0.25, 0.2)
	l._roda(g, Vector3(-0.34, 1.89, 0), 0.085, 0.28, vidro)
	var luz := l._luz(g, Vector3(-0.34, 1.9, 0.0), Color(0.35, 0.65, 1.0), 0.0, 7.0)
	_luzes[q[0]] = [luz, vidro]
	_pintar(q[0])

func _pintar(k: String) -> void:
	var sim := acesa(k)
	_luzes[k][0].light_energy = 2.2 if sim else 0.25
	_luzes[k][1].emission_energy_multiplier = 5.0 if sim else 0.5

func _physics_process(dt: float) -> void:
	_t -= dt
	if _t > 0 or not _cena.davi or not _cena.davi.controle or _cena.davi.morto:
		return
	_t = 0.4
	var p := Vector2(_cena.davi.global_position.x, _cena.davi.global_position.z)
	for q: Array in ONDE[_numero]:
		if not acesa(q[0]) and p.distance_to(q[2]) < PERTO:
			Missoes.itens[chave(q[0])] = true
			_pintar(q[0])
			_cena.davi._tocar(Kit.som("sinalizador_acende"), -20, 1.7)
			if Viagem.chegou(0):
				_cena.legenda.emit(tr("Lampião azul aceso") + ": " + tr(q[1]) + ". " + tr("Dá para voltar aqui pelo mapa."), 4.0)
			return
