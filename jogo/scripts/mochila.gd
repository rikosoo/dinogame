extends Node
## O que o jogador carrega. Pouca coisa, toda util. Volta ao ponto seguro junto com ele.

signal mudou

const ORDEM := ["pedra", "sinalizador", "gravador", "curativo"]
const MAXIMO := {"pedra": 10, "sinalizador": 5, "gravador": 1, "curativo": 5}
## Com a mochila de Nino cabe mais.
const A_MAIS := {"pedra": 4, "sinalizador": 1, "gravador": 0, "curativo": 1}
const NOMES := {"pedra": "pedra", "sinalizador": "sinalizador", "gravador": "gravador", "curativo": "curativo"}
const FITAS := {"radio_socorro": "pedido de socorro", "assobio": "assobio do Deinonychus", "rugido": "rugido do T. rex", "matraca": "bico do Quetzalcoatlus", "bramido": "bramido do Espinossauro", "canto_gigante": "canto do Brachiosaurus", "canto_filhote": "chamado do filhote", "trombone": "chamado do Parassaurolofo", "alarme": "alarme da manada", "grunhido": "grunhido do Estegossauro", "ronco": "ronco do Anquilossauro", "urro": "urro do Carnotauro", "chiado": "chiado do Dilofossauro", "pio_grito": "grito do Compsognathus", "voz_imitada": "a voz que pede socorro", "davi_imitado": "a sua voz, na boca dela", "lia_chama": "a voz de Lia"}

var itens := {}
var fita := "":                  # a que toca agora; toda fita usada entra na colecao
	set(v):
		fita = v
		if v != "" and is_node_ready():
			Missoes.sons[v] = true
var captar := false             # o gravador na mao: captar um som do mato, ou reproduzir um que ja tem
var bateria := 1.0
var atual := "pedra"
var emprestado := false        # a historia ficou com o gravador; nesta cena ele nao volta sozinho
var _salvo := {}

## O gravador, uma vez dele, e dele para sempre. Quem ja saiu do comeco da trilha tambem tem: os jogos
## salvos de antes podiam te-lo perdido no chao.
func dono_do_gravador() -> bool:
	return Missoes.itens.has("gravador") or Missoes.passo.get("cerca", -1) >= 0 or Missoes.passo.get("principal", -1) >= 2

func _com_gravador(i: Dictionary) -> Dictionary:
	if dono_do_gravador():
		i["gravador"] = 1
	return i

func _ready() -> void:
	zerar()

func zerar() -> void:
	itens = {"pedra": 0, "sinalizador": 0, "gravador": 0, "curativo": 0}
	fita = "radio_socorro"         # a fita que ja estava dentro
	captar = false
	bateria = 0.75
	atual = "pedra"
	guardar()
	mudou.emit()

func maximo(q: String) -> int:
	return MAXIMO[q] + (A_MAIS[q] if Missoes.itens.has("mochila_nino") else 0)

func tem(q: String) -> bool:
	return itens[q] > 0

func cabe(q: String) -> bool:
	return itens[q] < maximo(q)

func por(q: String, n := 1) -> void:
	itens[q] = clampi(itens[q] + n, 0, maximo(q))
	if q == "gravador" and n > 0 and get_tree().get_nodes_in_group("treino").is_empty():
		Missoes.itens["gravador"] = true
	if n > 0 and not tem(atual):
		atual = q
	mudou.emit()

func escolher(q: String) -> void:
	atual = q
	mudou.emit()

func girar(passo: int) -> void:
	var i := ORDEM.find(atual)
	for k in 4:
		i = posmod(i + passo, 4)
		if tem(ORDEM[i]):
			break
	escolher(ORDEM[i])

## As gravacoes que ele ja tem, sempre na mesma ordem. Ficam com ele mesmo depois de morrer.
func fitas() -> Array:
	return FITAS.keys().filter(func(f: String) -> bool: return f == "radio_socorro" or f == fita or Missoes.sons.has(f))

func trocar_fita(passo: int) -> void:
	var l := fitas()
	fita = l[posmod(l.find(fita) + passo, l.size())]
	mudou.emit()

func guardar() -> void:
	_salvo = {"itens": _com_gravador(itens.duplicate()), "fita": fita, "bateria": bateria}

func copia() -> Dictionary:
	return _salvo.duplicate(true)

func carregar(m: Dictionary) -> void:
	_salvo = m.duplicate(true)
	restaurar()

func restaurar() -> void:
	itens = _com_gravador(_salvo.itens.duplicate())
	fita = _salvo.fita
	bateria = maxf(_salvo.bateria, 0.4)
	mudou.emit()
