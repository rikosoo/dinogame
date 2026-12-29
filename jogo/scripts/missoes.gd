extends Node
## O que ha para fazer, o quanto ja foi feito e a partida guardada em disco.
## Cada missao anda um passo de cada vez, na ordem.

signal mudou(id: String, aviso: String)

## pista: onde fica o "?" do mapa antes de ser descoberta.
const LISTA := {
	"cerca": {"nome": "A Cerca", "pista": Vector2.INF,
		"historia": 1, "fim": "A cerca tem energia. Alguém ainda cuida dela.",
		"passos": ["Siga a trilha até a cerca.", "Siga o cabo amarelo até a caixa de força e desligue a cerca.", "Atravesse pelo rombo, a leste, antes que a energia volte.", "Siga a trilha pela mata.", "Pare, acenda a lanterna e encare quem vier.", "Siga a trilha até a floresta."]},
	"principal": {"nome": "A voz na frequência 17", "pista": Vector2.ZERO,
		"historia": 2, "fim": "Lia desapareceu há 22 anos. A voz não envelheceu.",
		"passos": ["Um rádio chama do outro lado da mata. Vá até ele.", "Outro rádio responde, depois do campo aberto. Atravesse sem ser visto.", "O terceiro rádio fica depois do charco alagado.", "A voz vem da torre da luz vermelha. Vá até ela."]},
	"iara": {"nome": "A Moça da Mata", "pista": Vector2.INF,
		"historia": 3, "fim": "Iara nasceu aqui. Ela conhece o nome de Lia, e não quis dizer de onde.",
		"passos": ["Há um pano vermelho perto da torre. Siga os panos para oeste.", "Há uma mochila no chão. Veja o que tem nela.", "Siga a moça. Sem luz e sem correr. Se ela parar, pare.", "Fale com ela.", "Desça ao vale pelo caminho ao lado do abrigo."]},
	"amanhecer": {"nome": "Amanhecer", "pista": Vector2.INF,
		"historia": 4, "fim": "Há fumaça do outro lado do vale. Alguém vive ali.",
		"passos": ["Desça ao Vale dos Gigantes e pare no mirante.", "Siga pelo vale, junto do rio."]},
	"ficaram": {"nome": "Os Que Ficaram", "pista": Vector2.INF,
		"historia": 5, "fim": "A aldeia tem luz de sobra, e Tomé não disse a verdade sobre ela.",
		"passos": ["Fale com Tomé, na aldeia.", "Aprenda os chamados da manada com Nilda e suba na torre.", "Descanse junto do fogo até a noite.", "Fique de vigia: a manada olha para o perigo. Se tudo calar, apague a luz.", "Busque os curativos na enfermaria.", "Leve os curativos a Tomé."]},
	"caio": {"nome": "O Ninho", "pista": Vector2.INF,
		"historia": 6, "fim": "A mãe de Caio morreu há quatro anos. Mesmo assim, alguém o chamou.",
		"passos": ["Siga as pegadas de Caio para o sul, até a campina.", "Tire Caio do meio dos três chifres. Sem correr.", "Leve Caio pela mão até a aldeia. Não corra e não responda.", "Fale com Tomé."]},
	"estrada": {"nome": "A Estrada Reta", "pista": Vector2.INF,
		"historia": 7, "fim": "As marcas de pneu são de hoje. Os caminhões têm o símbolo da Gênesis.",
		"passos": ["Saia da aldeia pela placa da cidade, ao lado do portão.", "Siga a estrada para o norte.", "Abra o caminhão: force a porta ou buzine, espere o Carnotauro na frente dela e saia de lado.", "Pegue o alicate de corte no baú do caminhão.", "Corte a corrente do portão, mais ao norte.", "Siga a estrada até a cidade."]},
	"mesa": {"nome": "Mesa Posta", "pista": Vector2.INF,
		"historia": 8, "fim": "As casas foram trancadas com calma. Ninguém fugiu correndo.",
		"passos": ["Entre na cidade.", "Uma casa tem a porta aberta. Entre nela.", "Pegue a chave do correio, em cima da mesa.", "Os pequenos levaram a chave. Pegue comida na despensa.", "Leve a lata até a praça, sem correr, e deixe no chão.", "Pegue a chave no ninho enquanto eles comem.", "Abra o correio, do outro lado da avenida.", "Pegue o mapa na parede do fundo do correio.", "Siga a avenida para o norte."]},
	"avenida": {"nome": "O Dono da Avenida", "pista": Vector2.INF,
		"historia": 9, "fim": "Toda noite ele ronda a avenida e para na porta da central. Algo ali o chama.",
		"passos": ["Ele ronda a rua. Entre na farmácia, ao lado do ônibus.", "Dê corda no despertador, junto da vitrine.", "Enquanto ele olha o barulho, saia pela outra porta e vá até o mercado.", "Ache a saída dos fundos do mercado.", "Atravesse a rua até o cinema.", "Passe pelo cinema. Há vidro no chão: ande agachado.", "Atravesse a avenida até o hotel.", "Siga pelo hotel. Agache debaixo das janelas.", "Chegue à porta da central telefônica."]},
	"avisou": {"nome": "Quem Avisou", "pista": Vector2.INF,
		"historia": 10, "fim": "Lia ligou para a cidade inteira dois dias antes do acidente. Ninguém morreu aqui.",
		"passos": ["Um telefone toca no salão. Atenda, longe das janelas.", "Ache um cabo de bateria no salão e ligue a chave, na sala dos fundos à esquerda.", "Baixe as quatro cortinas de aço do salão.", "Leia o registro no arquivo, nos fundos à direita.", "Ouça as cinco ligações na mesa das telefonistas.", "Ligue as cinco linhas na ordem em que foram feitas.", "Uma sexta linha acendeu. Ouça.", "Ele arrancou uma cortina. Desligue as baterias.", "Passe agachado e saia pela porta do arquivo."]},
	"sirene": {"nome": "A Sirene", "pista": Vector2.INF,
		"historia": 11, "fim": "A sirene foi ligada por rádio, de fora da cidade. Alguém sabe que ele está aqui.",
		"passos": ["Três alto-falantes chamam tudo o que caça. Corte o cabo de um poste.", "Corte o cabo do outro poste, quando o T. rex sair de lá.", "Entre no quartel dos bombeiros, embaixo da torre.", "Corte o cabo da torre, no fundo do quartel.", "Atravesse o pátio e desça pela galeria."]},
	"refeitorio": {"nome": "Esperem no Refeitório", "pista": Vector2.INF,
		"historia": 12, "fim": "A Gênesis mandou 41 pessoas esperarem e trancou a porta por fora. No mapa dela, um nome do pântano foi raspado.",
		"passos": ["Entre no centro de visitantes.", "Leia o livro de turno, no balcão do saguão.", "A porta do refeitório está presa por fora. Solte a corrente.", "A chave da cozinha ficou com Nara, a supervisora. Ache-a no fundo do refeitório.", "Três deles entraram. Chegue à porta da cozinha sem ser visto. O aviso gravado atrai os três.", "Ouça a fita do despacho, depois da cozinha.", "Pegue o mapa da ilha, na parede do despacho.", "Corra até o ônibus, do outro lado da garagem.", "Solte o freio do ônibus."]},
	"navio": {"nome": "O Navio Não Partiu", "pista": Vector2.INF,
		"historia": 13, "fim": "A capitã encalhou o navio para a carga não sair da ilha. Dos quarenta e um passageiros, nenhum embarcou.",
		"passos": ["Chegue ao cais.", "Leia a lista de embarque, no cais.", "Entre no navio pela rampa e puxe a alavanca do lastro.", "A carga corre para o lado baixo. Ache a segunda alavanca, no porão 2.", "Passe ao porão 3 e tombe o navio de novo. A cabine da capitã está atrás da carga.", "Ouça a última mensagem da capitã, na cabine.", "Pegue a chave da proa.", "Abra a porta da proa, no fundo do porão 3.", "O navio balança sozinho. Passe na luz verde e saia pelo rasgo no casco."]},
	"pantano": {"nome": "Água Parada", "pista": Vector2.INF,
		"historia": 14, "fim": "A corrente leva a um prédio da Gênesis, debaixo d'água. As luzes ainda estão acesas.",
		"passos": ["Atravesse até a primeira ilha, de pedra em pedra.", "Siga pelas pedras até a luz da casa de bombas.", "O volante da comporta sumiu. Ache-o na casa de bombas e abra a água.", "São três caminhos. Siga as folhas secas que a água leva.", "Abra a escotilha, no telhado do prédio afundado."]},
	"submerso": {"nome": "O Laboratório Submerso", "pista": Vector2.INF,
		"historia": 15, "fim": "A Gênesis queria animais que obedecessem à voz humana. Um deles aprendeu a responder.",
		"passos": ["Pegue a gravação, na sala de observação.", "Toque a voz de Lia no painel, junto do vidro.", "Ele foi até a voz. Vá pela borda até a sala de treino e pegue a segunda gravação.", "Chame ele de novo no painel e siga pela borda até o arquivo.", "Chame ele mais uma vez e chegue ao auditório.", "Toque as três gravações no projetor."]},
	"dentro": {"nome": "A Porta de Dentro", "pista": Vector2.INF,
		"historia": 16, "fim": "O colapso foi uma escolha. Lia soltou todos os animais para esconder um só.",
		"passos": ["Passe agachado pelo rombo da parede.", "Bata na chapa da sala do vigia. Quando ele erguer a cauda, saia de lado.", "Ouça o registro na mesa do vigia.", "Faça ele quebrar a parede que diz para não abrir. Vai precisar de dois golpes.", "Ouça a última gravação de Lia.", "Gire a manivela e solte ele pelo portão.", "Saia atrás dele."]},
	"cheia": {"nome": "A Água Sobe", "pista": Vector2.INF,
		"historia": 17, "fim": "A água não vinha da chuva. As comportas da represa ainda se abrem, e não há ninguém lá para abrir.",
		"passos": ["Chegue à boca da galeria.", "A água tapa a grade. Ache a válvula e esvazie a galeria.", "Passe agachado por baixo da grade.", "Chegue à casa de bombas e gire a válvula. Longe da beira do poço.", "Cruze a cisterna cheia pelos flutuadores, agachado, até a sala dos medidores.", "Ouça a gravação, na mesa dos medidores.", "Gire a válvula e esvazie a cisterna.", "Desça a escada e abra a comporta do norte. Eles voltaram para o fundo.", "Corra! Solte a comporta do meio e suba a escada."]},
	"represa": {"nome": "O Que a Represa Esconde", "pista": Vector2.INF,
		"historia": 18, "fim": "A Gênesis afundou as jaulas trancadas e fez um lago por cima. A quinta máquina ainda manda luz para debaixo da terra, e alguém cuida dela.",
		"passos": ["Entre na casa de força pela porta de serviço.", "Ligue a primeira máquina. Desligada, ele ouve cada passo.", "Ligue a segunda máquina. Com barulho ele não ouve, mas a luz mostra você.", "Ligue a terceira máquina.", "A porta do comando abriu, no fundo do salão. Suba.", "Ouça o registro do turno, na mesa de comando.", "A quinta máquina não está na planta. Desça pela porta sem acesso.", "Gire o volante e solte as comportas.", "Tudo parou. Volte em silêncio pelo salão e chame o elevador.", "Fique longe dele até o elevador chegar. Depois entre.", "Ligue os refletores, no meio da crista.", "Siga pela crista até o portão da montanha."]},
	"nuvens": {"nome": "Acima das Nuvens", "pista": Vector2.INF,
		"historia": 19, "fim": "A torre da montanha só repete. O sinal vem de outro lugar.",
		"passos": ["Pegue o gancho no abrigo da equipe da torre.", "Lance o gancho na argola amarela e suba.", "Ande dentro da nuvem e abaixe-se no céu limpo. Suba o segundo paredão.", "Passe por ele abaixado. Suba o último paredão.", "Chegue à torre e ouça o registro.", "Desligue a repetidora.", "Escute."]},
	"antenas": {"nome": "De Onde Vem a Voz", "pista": Vector2.INF,
		"historia": 20, "fim": "A voz vem de baixo da terra. Não é gravação: ela responde.",
		"passos": ["Entre no posto de escuta e ligue o receptor.", "Alinhe as três antenas: gire até a voz ficar limpa.", "Faltam duas antenas. Use o alto-falante como isca.", "Falta uma antena.", "Volte ao posto e veja no mapa onde as linhas se cruzam.", "Vá até o lugar onde as três linhas se cruzam.", "Escute."]},
	"abrigo": {"nome": "O Abrigo de Lia", "pista": Vector2.INF,
		"historia": 21, "fim": "Lia viveu catorze anos aqui, chamando. A voz lá embaixo não é dela.",
		"passos": ["Siga Iara.", "Entre na cabana.", "Veja o que Lia deixou na cabana: são quatro coisas.", "Conserte o gravador: ache uma correia e pilhas na cabana.", "Procure Iara, atrás da cabana.", "Deixe alguma coisa para Lia.", "Escute."]},
	"extincao": {"nome": "Protocolo de Extinção", "pista": Vector2.INF,
		"historia": 22, "fim": "Era a torre que respondia por todos. Davi a desligou, e a ilha começou a queimar.",
		"passos": ["Desça pela estrada queimada.", "O fogo fechou a estrada. Siga o cano amarelo e abra o registro.", "Atravesse a mata até o segundo registro. Na fumaça ele não vê você.", "Passe pela água e siga a estrada.", "O cano secou. Toque o sino e saia de perto da torre: deixe que ele a derrube.", "Corra para o abrigo do operador e erga a porta!", "Ouça a gravação, na mesa.", "Confirme no painel que ainda há alguém."]},
	"cartoes": {"nome": "Três Cartões", "pista": Vector2.INF,
		"historia": 23, "fim": "Tomé religou a energia para a enfermaria. Ela agora sabe dizer o seu nome.",
		"passos": ["Desça com o cartão de Lia. Passe na porta.", "Ache os três cartões: energia, vozes e berçário, em qualquer ordem.", "Passe os três cartões na porta grande do salão.", "A porta está abrindo. Fique longe do barulho.", "Passe pela porta sem ser ouvido."]},
	"voz": {"nome": "A Voz de Davi", "pista": Vector2.INF,
		"historia": 24, "fim": "Ela aprendeu a frase com Lia. Ela chama porque chamar funciona.",
		"passos": ["Pegue o gravador, perto do corpo.", "Ela chama com a sua voz. Grave quando ela falar: [G].", "Largue a fita longe da porta e passe quando ela for atrás.", "Ouça a bobina de Lia, no arquivo.", "Abra a porta do Núcleo: ela só aceita a sua voz.", "Entre no Núcleo.", "Olhe os controles."]},
	"silencio": {"nome": "Silêncio", "pista": Vector2.INF,
		"historia": 25, "fim": "Ninguém mais desce atrás de uma voz.",
		"passos": ["Os três controles do Núcleo decidem tudo. Puxe um.",
			"Tudo apagou e as travas soltaram. Atravesse o reator até o arquivo.", "Solte o contrapeso: a porta de aço cai e ela fica presa.", "Não responda.", "Suba pela galeria até a saída.",
			"O sinal está fraco. Ligue os dois amplificadores, nas salas dos lados do reator.", "Falta um amplificador.", "Volte ao Núcleo.", "Conte ao mundo, no microfone. Em voz alta.", "Suba pelo elevador de serviço.",
			"Chame ela com a voz de Lia, no alto-falante do Núcleo.", "Vá na frente dela. Toque o alto-falante no meio do túnel.", "Toque o último alto-falante, na boca da caverna.", "Deixe a voz de Lia na pedra, no fundo da caverna.", "Volte pelas beiradas, em silêncio, e feche a grade.",
			"Vá até o túmulo de Lia."]},
	"posto": {"nome": "O Posto 3", "pista": Mundo.POSTO,
		"fim": "A luz do posto voltou. A voz que pedia socorro não era de gente.",
		"passos": ["Alguém pede socorro no campo. Siga a luz vermelha até a porta do posto.", "Ligue o gerador do posto.", "Saia do posto."]},
	"aniversario": {"nome": "Ninguém Cortou o Bolo", "pista": Mundo.VILA,
		"fim": "Lia avisou as famílias dois dias antes do acidente. Ela sabia.",
		"passos": ["Há luzes acesas em uma casa da vila. Entre nela.", "Descubra por que a família saiu no meio da festa.", "Atenda o telefone."]},
	"vozes": {"nome": "Não Responda", "pista": Mundo.ESTACAO,
		"fim": "O transmissor está desligado, e a voz continua lá fora.",
		"passos": ["Uma transmissão pede ajuda. Entre na estação de escuta.", "Procure quem está falando.", "Desligue o transmissor."]},
	"frequencia": {"nome": "Três Torres Mudas", "pista": Mundo.TORRES[0],
		"fim": "As três torres falam de novo. O que Lia mandou, noite após noite, enfim chegou.",
		"passos": ["Três torres de rádio estão apagadas: a oeste, a leste e ao sul. Ligue a primeira.", "Uma torre está ligada. Ligue a segunda.", "Falta uma torre.", "Decida, no quadro de qualquer torre: abrir a rede para fora ou fechá-la no vale."]},
	"homem": {"nome": "O Homem da Floresta", "pista": Eremita.PEGADAS[0],
		"fim": "Elias guardou um portão fechado por ordem dos outros. Agora só guarda quem ele escolheu.",
		"passos": ["Há pegadas de gente ao lado das pegadas de um T. rex. Siga-as.", "Fale com o homem.", "Cubra-se de lama na poça ao lado da lona.", "Vá agachado até a Velha e tire o dardo do pescoço dela. Quando ela parar de respirar, pare.", "Mostre o dardo a Elias.", "Decida: quebre o rastreador no cepo ou guarde-o na bolsa, junto do barril."]},
	"promessa": {"nome": "A Promessa", "pista": Promessa.LAMPARINA,
		"fim": "Anselmo morreu de dia, a caminho de casa. Nilda não deixou ninguém no portão.",
		"passos": ["Siga o rastro de sangue, a oeste da lamparina.", "Um bicho pequeno levou o relógio. Chegue agachado, ou jogue uma pedra perto dele.", "Leve as coisas a Nilda, na aldeia do fim do vale.", "Mostre a Nilda as coisas que provam a que horas ele morreu.", "Descanse junto do fogo até a noite.", "Fique no portão com Nilda, sem luz. Se ela andar para fora, segure a mão dela.", "Fale com Nilda, ao lado do portão."]},
	"l_luz": {"nome": "Nos Olhos Dele", "pista": Licoes.LUZ,
		"fim": "O Dilofossauro foge de luz nos olhos. Alguém ensinou isso a uma criança.",
		"passos": ["Um desenho mostra um bicho que foge da luz. Toque o chocalho para chamá-lo.", "Acenda a lanterna e mire nos olhos do Dilofossauro até ele fugir.", "Pegue o desenho na árvore."]},
	"l_pedra": {"nome": "Uma Pedra Basta", "pista": Licoes.PEDRA,
		"fim": "Abaixado, você não parece uma presa. E uma pedra manda o Quetzalcoatlus embora.",
		"passos": ["Um desenho mostra um pescoço comprido e alguém abaixado. Toque o chocalho.", "Agache perto do Quetzalcoatlus e depois acerte uma pedra nele.", "Pegue o desenho na árvore."]},
	"l_parado": {"nome": "O Que Não se Mexe", "pista": Licoes.PARADO,
		"fim": "O T. rex procura o que se mexe. Agachado no capim, sem luz, você some.",
		"passos": ["Um desenho mostra alguém parado ao lado de um T. rex. Toque o chocalho.", "Agache no capim, junto do pano vermelho, sem luz, e deixe o T. rex passar.", "Pegue o desenho na árvore."]},
	"l_agua": {"nome": "Longe de Você", "pista": Licoes.AGUA,
		"fim": "O Espinossauro vai atrás da água que se mexe. Então mexa a água longe de você.",
		"passos": ["Um desenho mostra uma vela na água, atrás de uma pedra. Toque o chocalho.", "Jogue uma pedra longe, no lago, e vá agachado até o pano vermelho.", "Pegue o desenho na árvore."]},
	"l_lado": {"nome": "Saia da Frente", "pista": Licoes.LADO,
		"fim": "O Carnotauro corre reto. Quem espera e sai de lado fica para trás dele.",
		"passos": ["Um desenho mostra um bicho de chifres passando reto. Toque o chocalho.", "Espere o Carnotauro chegar perto e saia de lado.", "Pegue o desenho na árvore."]},
	"antes": {"nome": "Antes do Silêncio", "pista": Vector2.INF,
		"fim": "A cidade sabia, e escolheu não avisar. O silêncio começou antes do acidente.",
		"passos": ["Pegue o lampião, na traseira da ambulância.", "Leve o lampião ao hospital e deixe-o no balcão.", "Ouça a fita da doutora, no balcão.", "As pilhas acabaram. Ache outras na ala dos leitos.", "Volte ao balcão e ouça o resto da fita, perto da luz.", "Pegue a chave da sala 3 no casaco da doutora.", "Leve o lampião até a escola, apagado na rua.", "Abra a sala 3 e deixe o lampião na mesa.", "Ouça a votação. Repare em quem levanta a mão.", "Ache a cadeira de quem não levantou a mão.", "Ouça a fita que ele escondeu.", "Decida: leve a fita a Tomé ou deixe-a na cadeira dele.", "Fale com Tomé, na aldeia."]},
	"helena": {"nome": "Os Cinco de Helena", "pista": Cinco.CRACHA,
		"fim": "Helena morreu de febre, no meio deles. Não foram eles.",
		"passos": ["Siga as fitas amarelas até o esconderijo e ouça a fita.", "Pegue a matraca no esconderijo e corte carne da carcaça, ao sul.", "Leve a carne até a pedra chata. Vá agachado e sem luz: eles dormem perto.", "Volte ao esconderijo e bata a matraca.", "Eles estão comendo. Vá agachado, por fora, até a toca.", "Agache, apague a luz e não se mexa.", "Ouça a última fita de Helena.", "Decida: deixe a matraca com Helena ou leve-a com você."]},
	"rui": {"nome": "Quem Responde", "pista": Rui.MORTO,
		"fim": "Rui pediu socorro a noite toda. Os colegas acharam que era a caixa.",
		"passos": ["Três vozes pedem socorro, ao norte. Duas só repetem. Pergunte o nome a cada uma.", "Pegue o pé de cabra, junto da caixa a leste.", "Force a porta da jaula. Se o Dilofossauro estiver perto, ligue uma caixa para chamá-lo.", "Leve Rui até a estrada, ao sul. Ele manca, e o sangue deixa rastro.", "Decida: peça a Rui que fique de vigia ou mande-o para casa."]},
	"balsa": {"nome": "O Balseiro", "pista": Balsa.PLACA,
		"fim": "Vinte e três pessoas atravessaram o lago. Damião ficou tocando o sino.",
		"passos": ["A balsa está presa: falta a roldana. Procure no bote virado, na margem.", "Ponha a roldana no poste da balsa.", "Puxe o cabo até a boia, no meio do lago. Se a vela vier para você, pare.", "Puxe a caixa que está presa na boia.", "Siga até a outra margem. A corda da balsa toca o sino.", "Veja o que há na outra margem.", "Decida, na balsa: deixe a corda no sino ou solte-a."]},
	"minas": {"nome": "Não Tire o Pé", "pista": Minas.ENTRADA,
		"fim": "Inácio esperou quatro metros por uma pedra. Davi levou.",
		"passos": ["Pegue o aparelho e as bandeiras, na tábua da entrada.", "Ache cinco minas. Quanto mais perto, mais depressa o aparelho apita. Se ouvir um clique, não tire o pé.", "Vá até o homem sentado no meio do campo.", "Traga uma pedra. A mais perto está a quatro metros dele.", "Ponha a pedra no lugar de Inácio.", "O Carnotauro vem vindo. Deixe uma bandeira entre você e ele.", "Decida, na entrada: estoure todas as minas ou deixe as bandeiras."]},
	"teatro": {"nome": "Teatro de Sombras", "pista": Teatro.MAQUINA,
		"fim": "Oito crianças saíram da mata. Cecília ficou girando a manivela.",
		"passos": ["Ache as quatro figuras de papel que as crianças esconderam em volta do lençol.", "Ponha as figuras na máquina, na ordem do cartaz.", "Este Dilofossauro perdeu o medo de lanterna. Segure a manivela e vire a sombra grande para ele, três vezes.", "Há uma sombra no lençol que não é de papel. Veja quem está atrás dele.", "Decida, na máquina: leve a figura grande ou deixe a sombra ali."]},
	"retratos": {"nome": "O Álbum de Otto", "pista": Retratos.LUGAR,
		"fim": "Treze retratos. O álbum que Otto não terminou está no seu caderno.",
		"passos": ["Veja o esconderijo de lona ao lado da campina.", "Fotografe 3 animais diferentes: segure o botão direito e clique com o esquerdo. Há Triceratops logo ali.", "Fotografe 8 animais diferentes. No caderno, a página de cada um diz onde procurar.", "Complete os 13 retratos. O que falta está no caderno."]},
	"sacos": {"nome": "Cabeça Dura", "pista": Sacos.RASGADO,
		"fim": "Zélia voltou onze quintas-feiras seguidas. Ninguém acendeu fogo.",
		"passos": ["Há um saco com paraquedas caído perto da estrada. Leia a etiqueta.", "Fique na frente de uma árvore com paraquedas e jogue uma pedra num Paquicefalossauro. Quando ele correr, saia de lado: a cabeçada derruba o saco.", "Derrube os outros sacos do mesmo jeito. São cinco árvores, e cada uma só tem um.", "Leia a etiqueta do último saco."]},
	"vento": {"nome": "Contra o Vento", "pista": Vector2.INF,
		"fim": "Moacir soltou quarenta balões. Todos caíram na planície.",
		"passos": ["Um balão vermelho caiu no capim, a oeste da Estrada Reta. Veja o que ele traz.", "Ache os outros dois balões. Ande com o vento no rosto: o Carnotauro caça pelo cheiro.", "Os bilhetes vêm de um posto a oeste da estrada. Entre nele e leia o diário.", "Pegue uma lata de peixe no posto e abra na estaca de onde o vento sopra para o Carnotauro.", "Encha o balão, ao lado do posto. Se o vento virar para ele, entre no posto até passar.", "Decida, junto do balão: solte com o bilhete ou amarre no telhado do posto."]},
	"carga": {"nome": "Carga Viva", "pista": Vector2.INF,
		"fim": "Ela nunca correu atrás de você. Correu atrás do que era dela.",
		"passos": ["Há um caminhão parado no começo da Estrada Reta. Alguma coisa chora dentro dele.", "Ligue o motor.", "Leve o caminhão pela estrada velha. O filhote chora quando você bate ou passa em buraco, e a mãe segue o choro.", "O motor morreu na ponte. Fique quieto, espere ela empurrar e pegue no tranco.", "Leve o filhote até a clareira e pare o caminhão.", "Abra o baú.", "Apague os faróis e fique quieto. Ela quer ver quem está no banco.", "Leia o caderno que caiu do porta-luvas."]},
	"cercado": {"nome": "O Lado Dela", "pista": Vector2.INF,
		"fim": "Ela está do lado de dentro. À noite, encosta a cabeça na grade.",
		"passos": ["A cerca de contenção da Estrada Reta caiu. Siga a cerca, a leste, no começo da estrada.", "Veja o portão arrancado.", "Religue o painel 1, a oeste.", "Religue o painel 2, a leste. Vá de caixa em caixa.", "Chegue ao abrigo, no meio do pátio.", "Toque a sineta da comida e espere ela entrar no cercado. Depois feche o portão.", "Saia pela placa. O atalho para a cidade está aberto."]},
	"motor": {"nome": "Eles Ouvem o Motor", "pista": Vector2.INF,
		"fim": "Heitor marcou onde ainda havia gente. O motor roncou até secar.",
		"passos": ["Um rádio, no norte da cidade, repete a voz de um homem. Siga o sinal.", "Siga a luz vermelha da torre até a cabana.", "Ache os três fusíveis. A equipe caiu perto das trilhas.", "Ponha os fusíveis no painel, ao lado da cabana.", "Ligue o gerador e corra para a cabana.", "Ouça a gravação e segure as trancas das janelas.", "Pegue o mapa e saia andando, enquanto o motor os distrai."]},
	"especie": {"nome": "O Ninho Vazio", "pista": Vector2.INF,
		"fim": "Uma crista branca corre na beira da aldeia. O Tricerátopo nunca vai longe.",
		"passos": ["Há uma luz acesa na chocadeira velha, perto do portão da aldeia.", "Leia a ficha ao lado do último ovo.", "Pegue o ovo.", "Leve o ovo de fenda em fenda até o ninho. Ele esfria longe do vapor.", "Afaste-se do ninho devagar.", "Fique parado. Ele quer cheirar o ovo.", "Siga a trilha atrás do ninho, de volta à aldeia."]},
	"meio": {"nome": "No Meio Deles", "pista": Vector2.INF,
		"fim": "Eles ainda param nas pedras toda noite. Agora também pastam ao lado da estrada.",
		"passos": ["Pegadas enormes saem da Estrada Reta, a oeste, perto do começo. Siga-as.", "Leia a folha na cabana de Olga.", "Entre no meio da manada.", "Ande no meio deles até a água e leia o bilhete na estaca.", "Atravesse o vale sem se afastar da manada.", "Leia o caderno, no meio das pedras.", "Volte pela trilha atrás das pedras."]},
	"gelo": {"nome": "Debaixo do Gelo", "pista": Vector2.INF,
		"fim": "O rebanho para sobre a sexta luz todo inverno. Depois segue para o norte.",
		"passos": ["Há um trenó parado no planalto das antenas, com um lampião aceso. Siga as marcas dele.", "Leia o caderno na cabana de Noemi, à beira do lago.", "Acenda os cinco lampiões sobre o lago. Gelo branco aguenta, mas guarda pegadas. Gelo escuro quebra com quem para em cima.", "O rebanho está atravessando. Faça o Criolofossauro seguir você por cima do gelo escuro.", "Siga o rebanho até a outra margem.", "Leia a última página de Noemi, no abrigo do norte.", "Volte pela placa, atrás do abrigo."]},
	"contrafogo": {"nome": "Terra Queimada", "pista": Vector2.INF,
		"fim": "O capim já nasce verde nas três faixas pretas. Os filhotes comem ali primeiro.",
		"passos": ["O rádio da brigada chama na cabana de Lia. Atenda.", "Leia o plano da brigada, ao lado do carro vermelho.", "Primeira linha: acenda as três pontas de capim antes que o fogo chegue.", "Segunda linha, mais ao norte. Se ouvir um assobio, vire a tocha para ele.", "Terceira linha. A última ponta fica do lado do fogo.", "Entre debaixo da lona prateada antes que o fogo chegue.", "Leia a página de Otávio, no fundo do vale.", "Volte pela placa, ao lado do rebanho."]},
	"marcas": {"nome": "O Que Deixou Estas Marcas", "pista": Vector2.INF,
		"fim": "Ela ainda bate nas quatro pedras, toda noite. O caderno continua sem o nome dela.",
		"passos": ["O bote da ilha do leste, no pântano, apareceu riscado. Saia nele.", "Leia o caderno de Ulisses, no posto de escuta.", "Anote os quatro lugares que ela marcou. Quando ouvir três batidas, não se mexa.", "Vá ao esconderijo do norte e observe. Parado.", "Leia a última página, no meio das quatro pedras.", "Bata três vezes na pedra menor, ou vá embora em silêncio.", "Volte ao bote."]},
	"aurora": {"nome": "A Noite Mais Longa", "pista": Aurora.ONDE,
		"fim": "Três chapas. Em uma delas, você não está sozinho.",
		"passos": ["Um fio de luz verde desce sobre a mata, a oeste da trilha. Vá até ele.", "Leia o caderno de Ivo, na cúpula de metal.", "Abra o obturador das três máquinas com o céu aceso e esconda-se no capim até a chapa gravar. Ande quando o céu apagar.", "O céu apagou. Siga os olhos que piscam até a cúpula, sem lanterna e sem correr. O par que não pisca é o dele.", "Revele as três chapas sob a luz vermelha.", "Volte pela placa. O céu está aceso, mas ele não olha para você."]},
	"isca": {"nome": "Enquanto Ela Come", "pista": Vector2.INF,
		"fim": "Rosa e Abílio voltaram. Alguém ficou na pedra no lugar deles.",
		"passos": ["Rosa e Abílio desceram à Garganta e não voltaram. Desça pela corda, perto do portão da aldeia.", "Siga a trilha para o norte e veja o que fecha a passagem.", "Leve um animal até a pedra manchada: toque o sino para o Velho seguir você, ou corte carne na toca do Dilofossauro e deixe que ele o persiga.", "Saia de perto da pedra e se abaixe atrás das rochas, a oeste.", "Passe enquanto ela come. Quando a mastigação parar, não se mexa.", "Traga Rosa e Abílio de volta. Eles param quando ela levanta a cabeça.", "Suba pela corda."]},
	"pingo": {"nome": "Busca, Pingo", "pista": Vector2.INF,
		"fim": "Pingo ainda busca a pedra. Só não traz mais de volta.",
		"passos": ["Alguém bate numa chapa no pátio de carga, a leste da Estrada Reta. Encha a mochila de pedras na entrada e veja quem é.", "Jogue uma pedra para longe de você. Ele vai atrás dela e, por cinco segundos, não ataca.", "Leve o bicho de pedra em pedra até o contêiner vermelho, no fundo do pátio.", "Jogue uma pedra dentro do contêiner e fique do lado de fora.", "Fale com Dalva, ao lado do contêiner.", "Decida: passe o pino na porta ou abra a porta dos fundos."]},
	"gigante": {"nome": "O Gigante Ferido", "pista": Mundo.GIGANTE,
		"fim": "Ela está livre e levou o filhote para o norte, na direção do vale. O alicate ficou com você.",
		"passos": ["Um animal enorme geme na mata. Chegue perto, agachado e devagar.", "No posto junto da torre caída, desligue a cerca e ache uma ferramenta. Depois solte o primeiro cabo.", "Solte o segundo cabo. O sangue atraiu os Deinonychus: distraia o bando ou encare um por um.", "Solte o último cabo."]},
	"luzes": {"nome": "Não Apague as Luzes", "pista": Vector2.INF,
		"fim": "O pedido era uma fita de vinte anos. Quem respondeu está viva. O rádio agora reconhece os outros sinais.",
		"passos": ["Abra o alçapão atrás da estação de escuta e desça.", "Ouça as três gravações dos pesquisadores. Eles não entram na luz, mas o gerador só acende duas salas por vez.", "Digite o código numa das portas do transmissor.", "Desligue a transmissão.", "Suba a escada, no escuro. Toque a voz numa sala vazia para mandar os dois para lá e saia pelo outro lado."]},
	"chamada": {"nome": "Vinte e Três Nomes", "pista": Vector2.INF,
		"fim": "Vinte presentes. Três silêncios. Nenhum nome em branco.",
		"passos": ["Entre na escola, no fim da rua leste da cidade.", "Ache o diário de classe, na sala 3.", "Um aluno não subiu no ônibus: Nino. Ache os três desenhos dele. Quando o sino toca, os dois correm para ele.", "Pegue a chave da despensa, na câmara fria da cozinha.", "Dê corda no relógio dentro da câmara, esconda-se fora dela e feche a porta com um deles lá dentro.", "Abra a despensa, no fundo da cozinha.", "Leia a carta da professora Marta.", "Leia a chamada no microfone da secretaria, do outro lado do corredor."]},
	"migracao": {"nome": "A Última Migração", "pista": Iris.BARRACA,
		"fim": "Onze anos e um dia. A última página do caderno tem a sua letra.",
		"passos": ["Fale com a mulher da barraca, perto do mirante velho.", "Ache os três postos de observação no vale. Desça pela trilha ao lado da barraca.", "Fotografe três espécies diferentes: segure o botão direito e clique com o esquerdo.", "Identifique as três pegadas ao lado da trilha. As anotações do primeiro posto ensinam.", "Atravesse o território do Carnotauro. Vá agachado, pelo capim alto.", "Suba ao ponto mais alto do vale antes do pôr do sol.", "Fique o quanto quiser. Quando quiser, volte à barraca.", "Conte a Íris o que você viu."]},
	"lembrancas": {"nome": "A Casa Que Ele Ronda", "pista": Lembrancas.CABANA,
		"fim": "A caixa está na mesa e a luz continua acesa. A cabana é sua.",
		"passos": ["Fale com o homem da cabana.", "Vá até o casarão, a leste. Um T. rex dá voltas na casa: espere ele virar a esquina e entre.", "Procure as pistas nos quatro cômodos. Ande devagar. Se ele parar numa janela, agache-se.", "A caixa está embaixo da cama de Clara, no quarto dos desenhos.", "Saia da propriedade com a caixa. Ele não passa da cerca.", "Leve a caixa a Joaquim, na cabana."]},
	"portas": {"nome": "Chave de Oito Toneladas", "pista": Vector2.INF,
		"fim": "Três portas abertas, vinte e dois anos atrasadas.",
		"passos": ["Veja a banca do chaveiro, na avenida da Cidade Abandonada.", "Abra a padaria, na travessa a oeste. Jogue uma pedra no carro da frente: o alarme chama o T. rex. Espere dentro da banca de lata.", "Veja o que há na padaria. Depois abra a relojoaria, a leste. O alarme desse carro dura pouco: tenha outra pedra na mão.", "Veja a relojoaria. Falta o chaveiro, na avenida. Ali não há carro: deixe um sinalizador ou o gravador tocando na frente da porta.", "Leia a última página de Osmar, dentro da loja."]},
	"foto": {"nome": "O Rosto na Foto", "pista": Vector2(-3, 88),
		"fim": "A última foto mostra Lia mais velha. A data é de seis anos depois do acidente.",
		"passos": ["Ache o lugar da foto: “O gigante que dorme, a leste, onde a charneca acaba.”", "Ache o lugar da foto: “A margem leste do lago. Não entre na água.”", "Ache o lugar da foto: “O mirante velho, a oeste. Dali se vê o vale.”"]},
	"ovo": {"nome": "O Ovo Perdido", "pista": Mundo.ACAMPAMENTO,
		"fim": "O ovo voltou ao ninho. Quem o encomendou assina como Gênesis, com a data deste mês.",
		"passos": ["Há fumaça na mata, longe da estrada. Veja de quem é a fogueira.", "Pegue o ovo que está na jaula.", "Leve o ovo ao ninho, no pasto dos gigantes.", "Afaste-se do ninho sem correr."]},
	"filhote": {"nome": "Água para o Filhote", "pista": Vector2(48, -76),
		"fim": "O filhote está seguro no bebedouro. A manada já sabe onde ele está.",
		"passos": ["Um filhote chama a leste da torre. Encontre-o.", "Colha folhas para ele.", "Leve o filhote até o bebedouro: dê folhas e ande devagar, ou toque a voz da manada.", "Feche a porteira."]},
	"travessia": {"nome": "A Travessia", "pista": Mundo.MIRANTE,
		"fim": "A manada atravessou o vale na névoa. Ninguém fugia de nada.",
		"passos": ["Suba no mirante velho e espere o amanhecer.", "Fique o quanto quiser. Quando quiser, volte pela mata."]},
}
# quanto vale cada parte na porcentagem do jogo; as secundarias dividem a fatia delas
## Os tres finais: o passo em que cada um comeca. O ultimo passo da missao e o mesmo para todos.
const FINAIS := {"silencio": 1, "porta": 5, "coexistencia": 10}
const DESCIDA := Mundo.REFUGIO + Vector2(3.4, -4.6)      # de onde se desce ao vale
const PESO_PRINCIPAL := 40.0
const PESO_LADO := 50.0
const PESO_CADERNO := 10.0

var arquivo := "user://partida.dat"
var gravar := false              # so o jogo de verdade grava; os testes nao mexem na partida de ninguem
var passo := {}                  # missao -> passo atual; -1 ainda nao descoberta
var seguida := "principal"
var parada := {}                 # onde ele estava na historia quando foi visitar outro lugar
var floresta := {}               # como a floresta ficou quando ele saiu dela de viagem
var lugares := {}                # lugares ja visitados, que ganham nome no mapa
var onde_guia := Mundo.LACO      # onde Iara esta, para a bussola
var partida := {}                # onde continuar
var tempo := 0.0                 # segundos jogados
var mortes := 0
var nome := "":                  # como os outros chamam o jogador; vazio e Davi
	set(v):
		nome = Idioma.limpo(v)
		Idioma.nomear(nome)
var sons := {}                   # vozes que ele ja gravou, uma vez cada
var trofeus := {}                # os que ja foram anunciados
var ocultas := {}                # tarefas abertas que ele escondeu no mapa
var elite := false               # ja viu os parabens pelos 100%
var final := ""                  # o ultimo controle que ele puxou
var finais := {}                 # os finais ja vistos
var torres := 0                  # Tres Torres Mudas: torres ligadas, um bit cada
var rede := ""                   # "aberta" para fora do vale ou "fechada" nele
var rastreador := ""             # O Homem da Floresta: "quebrou", "guardou" ou "levaram"
var fita := ""                   # Antes do Silencio: "levou" a fita a Tome ou "deixou" na cadeira
var matraca := ""                # Os Cinco de Helena: "deixou" com ela ou "levou"
var rui := ""                    # Quem Responde: "vigia" ou "casa"
var balsa := ""                  # O Balseiro: "amarrou" a corda no sino ou "soltou"
var teatro := ""                 # Teatro de Sombras: "levou" ou "deixou"
var vento := ""                  # Contra o Vento: "soltou" ou "amarrou"
var sacos := []                  # Cabeca Dura: as arvores que ja largaram o saco, na ordem
var fotos := {}                  # O Album de Otto: {especie: [arquivo, estrelas]}
var onde_lembra := Lembrancas.CABANA
var portas := []                 # Chave de Oito Toneladas: as lojas que o T. rex abriu
var cria := ""                   # No Meio Deles: o filhote, "salva" ou "perdida"
var isca := ""                   # Enquanto Ela Come: quem ficou na pedra, "velho" ou "dilo"
var pingo := ""                  # Busca, Pingo: "preso" ou "solto"
var minas := ""                  # Nao Tire o Pe: "limpou" ou "deixou"
var cacadores_no_mapa := []      # [onde, especie], para quem deixou Rui de vigia
var itens := {}                  # coisas achadas para uma tarefa: "volante", "alicate_torre"...
var carta := ""                  # A Promessa: "aberta" se ele leu a carta de Anselmo
var rex_no_mapa := Vector2.INF   # onde anda o T. rex da charneca, para quem ficou com o rastreador
var onde_torre := Mundo.TORRES[0]  # a torre apagada mais perto, para o mapa

func _ready() -> void:
	zerar()
	ler()

func zerar() -> void:
	for id in LISTA:
		passo[id] = -1
	passo["principal"] = 0
	seguida = "principal"
	lugares = {}
	partida = {}
	tempo = 0.0
	mortes = 0
	nome = ""
	sons = {}
	trofeus = {}
	ocultas = {}
	elite = false
	final = ""
	finais = {}
	torres = 0
	rastreador = ""
	carta = ""
	fita = ""
	matraca = ""
	rui = ""
	balsa = ""
	minas = ""
	teatro = ""
	vento = ""
	pingo = ""
	isca = ""
	cria = ""
	sacos = []
	portas = []
	onde_lembra = Lembrancas.CABANA
	fotos = {}
	cacadores_no_mapa = []
	itens = {}
	parada = {}
	floresta = {}
	rex_no_mapa = Vector2.INF
	rede = ""
	onde_torre = Mundo.TORRES[0]

func ler() -> void:
	var f := FileAccess.open(arquivo, FileAccess.READ)
	var v: Variant = f.get_var() if f and f.get_length() > 4 else null
	if v is Dictionary:
		aplicar(v)

func aplicar(v: Dictionary) -> void:
	for id in LISTA:
		if id == "amanhecer" and not v.get("passo", {}).has(id):        # partida de antes: o vale era o fim da principal
			passo[id] = maxi(-1, int(v.get("passo", {}).get("principal", 0)) - 4) if int(v.get("passo", {}).get("principal", 0)) > 4 else -1
			continue
		if id in ["refeitorio", "navio"] and not v.get("passo", {}).has(id):       # partida de antes: a galeria ia direto ao pantano
			passo[id] = 0 if int(v.get("passo", {}).get("pantano", -1)) >= 0 else -1
			continue
		if id == "cheia" and not v.get("passo", {}).has(id):       # partida de antes: o curral dava direto na montanha
			passo[id] = 0 if int(v.get("passo", {}).get("nuvens", -1)) >= 0 else -1
			continue
		if id == "represa" and not v.get("passo", {}).has(id):       # partida de antes: a drenagem dava direto na montanha
			passo[id] = 0 if int(v.get("passo", {}).get("nuvens", -1)) >= 0 else -1
			continue
		if id == "extincao" and not v.get("passo", {}).has(id):       # partida de antes: o abrigo dava direto no Complexo
			passo[id] = 0 if int(v.get("passo", {}).get("cartoes", -1)) >= 0 else -1
			continue
		passo[id] = clampi(int(v.get("passo", {}).get(id, passo[id])), -1, total(id))
	seguida = v.get("seguida", seguida) if v.get("seguida", "") in LISTA else "principal"
	if v.get("v", 1) < 3 and (int(v.get("passo", {}).get("principal", 0)) > 0 or not v.get("partida", {}).is_empty()):
		passo["cerca"] = total("cerca")                    # quem ja estava na floresta nao volta para a cerca
	if v.get("v", 1) < 2 and not feita("principal"):       # antes, uma secundaria tomava o lugar da historia
		seguida = "principal"
	lugares = v.get("lugares", {})
	partida = v.get("partida", {})
	tempo = v.get("tempo", 0.0)
	mortes = v.get("mortes", 0)
	nome = v.get("nome", "")
	sons = v.get("sons", {}).duplicate()
	trofeus = v.get("trofeus", {}).duplicate()
	ocultas = v.get("ocultas", {}).duplicate()
	elite = v.get("elite", false)
	final = v.get("final", "")
	finais = v.get("finais", {})
	torres = v.get("torres", 0)
	rede = v.get("rede", "")
	rastreador = v.get("rastreador", "")
	carta = v.get("carta", "")
	fita = v.get("fita", "")
	matraca = v.get("matraca", "")
	rui = v.get("rui", "")
	balsa = v.get("balsa", "")
	minas = v.get("minas", "")
	teatro = v.get("teatro", "")
	vento = v.get("vento", "")
	pingo = v.get("pingo", "")
	isca = v.get("isca", "")
	cria = v.get("cria", "")
	sacos = v.get("sacos", []).duplicate()
	portas = v.get("portas", []).duplicate()
	fotos = v.get("fotos", {}).duplicate(true)
	itens = v.get("itens", {}).duplicate()
	parada = v.get("parada", {}).duplicate()
	floresta = v.get("floresta", {}).duplicate(true)

func salvar() -> void:
	if not gravar:
		return
	var f := FileAccess.open(arquivo, FileAccess.WRITE)
	if f:
		f.store_var(dados())

func dados() -> Dictionary:
	return {"passo": passo.duplicate(), "seguida": seguida, "lugares": lugares.duplicate(), "partida": partida.duplicate(true), "tempo": tempo, "mortes": mortes, "elite": elite, "nome": nome, "sons": sons.duplicate(), "trofeus": trofeus.duplicate(), "ocultas": ocultas.duplicate(), "final": final, "finais": finais.duplicate(), "torres": torres, "rede": rede, "rastreador": rastreador, "carta": carta, "fita": fita, "matraca": matraca, "rui": rui, "balsa": balsa, "minas": minas, "teatro": teatro, "vento": vento, "pingo": pingo, "isca": isca, "cria": cria, "sacos": sacos.duplicate(), "portas": portas.duplicate(), "fotos": fotos.duplicate(true), "itens": itens.duplicate(), "parada": parada.duplicate(), "floresta": floresta.duplicate(true), "v": 3}

func guardar_partida(p: Dictionary) -> void:
	partida = p
	salvar()

func total(id: String) -> int:
	return LISTA[id].passos.size()

func achada(id: String) -> bool:
	return passo[id] >= 0

func feita(id: String) -> bool:
	return passo[id] >= total(id)

func ativas() -> Array:
	return LISTA.keys().filter(func(id: String) -> bool: return achada(id) and not feita(id))

func achar(id: String) -> void:
	if achada(id):
		return
	passo[id] = 0
	if LISTA[id].has("historia") or feita(seguida):       # uma secundaria nunca toma o lugar da historia
		seguida = id
	salvar()
	mudou.emit(id, "Nova tarefa: %s    [M] mapa")

## So anda se o passo em curso for este: cada coisa acontece uma vez, na ordem.
func avancar(id: String, de: int) -> bool:
	if passo[id] != de:
		return false
	passo[id] = de + 1
	if feita(id) and seguida == id:
		var resto := ativas()
		seguida = resto[0] if resto.size() else id
	salvar()
	mudou.emit(id, "Tarefa concluída: %s" if feita(id) else "")
	return true

## A missao 25 se divide: cada final pula para os passos dele.
func saltar(id: String, para: int) -> void:
	passo[id] = para
	salvar()
	mudou.emit(id, "")

## Os passos que valem para esta partida, na ordem em que aparecem no mapa.
func caminho(id: String) -> Array:
	if id != "silencio":
		return range(total(id))
	if passo[id] <= 0:
		return [0]
	var de: int = FINAIS.get(final, 1)
	return [0] + range(de, {1: 5, 5: 10, 10: 15}[de]) + [15]

## Um item de tarefa. Cada um so se acha uma vez por partida.
func pegar(q: String) -> bool:
	if itens.has(q):
		return false
	itens[q] = true
	salvar()
	mudou.emit("", "")
	return true

func tem(q: String) -> bool:
	return itens.has(q)

func visitar(lugar: String) -> bool:
	if lugares.has(lugar):
		return false
	lugares[lugar] = true
	salvar()
	mudou.emit("", "")
	return true

func seguir(id: String) -> void:
	seguida = id
	salvar()
	mudou.emit("", "")

## As tarefas abertas que ele quer ver agora: varias ao mesmo tempo, menos as que escondeu no mapa.
func visiveis() -> Array:
	return ativas().filter(func(id: String) -> bool: return not ocultas.has(id))

func esconder(id: String) -> void:
	if not ocultas.erase(id):
		ocultas[id] = true
	salvar()
	mudou.emit("", "")

## Esconde todas menos esta; se ja estava so ela, mostra todas de novo.
func so_esta(id: String) -> void:
	var so := visiveis() == [id]
	ocultas = {}
	if not so:
		for outra: String in ativas():
			if outra != id:
				ocultas[outra] = true
	salvar()
	mudou.emit("", "")

func texto(id: String) -> String:
	return LISTA[id].fim if feita(id) else LISTA[id].passos[passo[id]]

## Onde ir no mapa (x, z). O vale fica ao norte, fora dele.
func alvo(id: String) -> Vector2:
	var p: int = passo[id]
	if p < 0 or feita(id):
		return Vector2.INF
	match id:
		"principal": return Mundo.radio(p) if p < 3 else Mundo.torre()
		"iara": return [Mundo.LACO, Mundo.LACO, onde_guia, Mundo.REFUGIO, DESCIDA][p]
		"amanhecer", "antes", "vento", "pingo", "carga", "isca", "cercado", "motor", "especie", "meio", "gelo", "contrafogo", "marcas", "portas", "chamada", "ficaram", "caio", "estrada", "mesa", "avenida", "avisou", "sirene", "refeitorio", "navio", "pantano", "submerso", "dentro", "cheia", "represa", "nuvens", "antenas", "abrigo", "extincao", "cartoes", "voz", "silencio": return DESCIDA
		"posto": return Mundo.POSTO + Vector2(-9.5, 0)
		"aniversario": return Mundo.CASA + Vector2(1.2, 3.5)
		"vozes": return Mundo.ESTACAO + Vector2(-1.5, 2)
		"gigante": return Mundo.GIGANTE
		"frequencia": return onde_torre
		"homem": return [Mundo.ELIAS, Mundo.ELIAS, Eremita.POCAS[0], Eremita.CAMA + Vector2(-2.2, -2.5), Mundo.ELIAS, Mundo.ELIAS][p]
		"promessa": return [Promessa.CORPO, Promessa.CORPO, DESCIDA][mini(p, 2)]
		"l_luz", "l_pedra", "l_parado", "l_agua", "l_lado": return Licoes.alvo(id, p)
		"helena": return [Cinco.ESCONDERIJO, Cinco.PRESA if tem("matraca") else Cinco.ESCONDERIJO, Cinco.PEDRA, Cinco.ESCONDERIJO, Cinco.TOCA, Cinco.TOCA, Cinco.TOCA, Cinco.TOCA][p]
		"rui": return [Vector2(180, -67), Rui.CAIXAS[1], Rui.JAULA, Rui.ESTRADA, Rui.ESTRADA][p]
		"balsa": return [Balsa.BOTE, Balsa.A, Balsa.boia(), Balsa.boia(), Balsa.B, Balsa.NOMES, Balsa.B][p]
		"minas": return [Minas.ENTRADA, Minas.CENTRO, Minas.INACIO, Minas.PEDRA, Minas.INACIO, Minas.CENTRO, Minas.ENTRADA][p]
		"teatro": return [Teatro.MAQUINA, Teatro.MAQUINA, Teatro.MAQUINA, Vector2.INF if Teatro.espera_ver else Teatro.ATRAS, Teatro.MAQUINA][p]
		"sacos": return Sacos.RASGADO if p == 0 else Sacos.ONDE[sacos.back()] if p == 3 and not sacos.is_empty() else Sacos.perto
		"retratos": return Retratos.alvo(p)
		"lembrancas": return onde_lembra
		"luzes": return Luzes.ALCAPAO
		"aurora": return Aurora.ONDE
		"migracao": return Iris.BARRACA
		"foto": return [Mundo.OSSADA, Mundo.MARGEM, Mundo.MIRANTE][p]
		"ovo": return Mundo.ACAMPAMENTO if p < 2 else Mundo.NINHO
		"travessia": return Mundo.MIRANTE
		"filhote": return Vector2(48, -76) if p < 2 else Mundo.BEBEDOURO
	return Vector2.INF

func porcento() -> int:
	var soma := 0.0
	var historia := LISTA.values().filter(func(m: Dictionary) -> bool: return m.has("historia")).size()
	for id in LISTA:
		if id == "silencio" and not finais.is_empty():      # refazer a escolha nao tira o que ja foi feito
			soma += PESO_PRINCIPAL / historia
			continue
		soma += (PESO_PRINCIPAL / historia if LISTA[id].has("historia") else PESO_LADO / (LISTA.size() - historia)) * clampf(float(passo[id]) / total(id), 0, 1)
	for e in Caderno.ORDEM:
		soma += PESO_CADERNO * Caderno.visto[e] / Caderno.ORDEM.size()
	return int(soma + 0.001)
