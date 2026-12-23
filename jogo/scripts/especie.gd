class_name Especie
extends Resource
## Os sentidos e o temperamento de um predador. Um arquivo por especie em res://dados.

@export var nome := ""
@export_group("Sentidos")
@export var visao := 30.0          ## alcance em metros contra alguem de pe e andando
@export var angulo := 60.0         ## metade do cone de visao, em graus
@export var audicao := 1.0         ## multiplica o alcance de cada barulho do jogador
@export var olfato := 0.0          ## alcance em metros; dobra se o jogador sangra
@export var altura_olhos := 1.2
@export_group("Movimento")
@export var ronda := 2.0
@export var ataque := 6.0
@export var giro := 4.0            ## radianos por segundo
@export var folego := 10.0         ## segundos de perseguicao ate desistir
@export var corpo := 0.4           ## raio que nao atravessa os troncos
@export_group("Golpe")
@export var dano := 1
@export var alcance := 1.8
@export var preparo := 0.3         ## segundos entre abrir a boca e acertar
@export_multiline var regra := ""  ## o que a morte ensina
