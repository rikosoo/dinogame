# The Silent Age (nome provisório)

Aventura de sobrevivência com dinossauros que você não pode matar. Godot 4 + Blender.

- [Documento de design](docs/GDD.md)
- [As missões principais](docs/MISSOES.md)
- [Prompts de desenvolvimento, por etapa](docs/PROMPTS.md)

## O que já dá para jogar
**Acampamento Genesis** (treino, uns 5 min): a primeira partida começa aqui. São 19 tarefas curtas que ensinam cada controle e cada regra na prática, com uma manada pastando ao lado e um Deinonychus preso na jaula. Não dá para morrer. Segure N para pular; N na pausa refaz.

**Noite na Floresta dos Sussurros** (3 a 5 min): siga a trilha até a torre de luz vermelha. Os predadores atacam, e você não pode matá-los:

| Animal | Regra |
|---|---|
| Deinonychus (trio) | Caçam na mata depois do lago e ouvem quem corre; quem anda passa. Se cercarem: encare com a lanterna, jogue uma pedra longe, ou agache parado no escuro até desistirem. Quando um eriça as penas, é ele que vai atacar |
| T. rex | Percebe movimento, barulho, luz e sangue. Apague a lanterna, agache no capim, espere. Se rugir, corra para as árvores |
| Espinossauro | Mora no lago que alaga a trilha e sente a água se mexer. Atravesse agachado, jogue uma pedra na água longe de você ou contorne pelo seco. Se bramir, saia da água |
| Quetzalcoatlus | Estala o bico antes de bicar. Abaixe-se ou espere |
| Triceratops (família) | Não caça: pasta na Campina dos Chifres, ao lado da estrada oeste. Se balançar os chifres, recue devagar. Quem corre ou insiste leva a investida; saia de lado, porque ele quase não faz curva |
| Pachycephalosaurus (grupo de quatro) | Não caça: vive na mata, a oeste da trilha. Os machos disputam a cabeçadas. Se abaixar a cabeça para você, dê espaço; se vier, saia de lado. Num tronco, fica tonto. Nunca mata. A voz deles no gravador faz os machos brigarem |
| Carnotauro | Anda sozinho pelo mapa, longe do começo. Investe em linha reta: espere e saia de lado. Foge do fogo e do rugido do T. rex |
| Dilofossauro (dupla) | Ronda no escuro. Foge da lanterna nos olhos e do urro do Carnotauro |
| Parassaurolofo, Estegossauro, Anquilossauro | 12 manadas que pastam, chamam e mudam de lugar. Quando param de comer e olham para um lado, há um carnívoro ali. Os dois últimos dão com a cauda em quem encosta |

**Dificuldade** (perguntada na primeira vez; J na pausa): Passeio (ninguém ataca), Explorador, Sobrevivente e Selvagem (sem dicas nem marcas, animais mais atentos).

**Estacas acesas**: segure E para marcar o ponto onde volta ao morrer e, se quiser, guardar o jogo em um de três espaços separados. B na pausa abre um deles.

Três ferimentos matam (o T. rex mata com um golpe, o Espinossauro e o Triceratops com dois) e você volta ao último ponto seguro. Ferimentos saram devagar, ou na hora com um curativo.

| Ferramenta | Deinonychus | T. rex |
|---|---|---|
| Pedra | Acertar faz recuar | Vai ver onde ela caiu |
| Sinalizador | Não chegam perto do fogo | É atraído, até no meio da perseguição |
| Gravador | Cercam o aparelho; fogem do rugido do T. rex | Vai investigar |

**Fora da trilha**: na placa perto do começo saem duas estradas, que dão a volta e retornam antes da torre. São 500 x 200 m de mata, charneca e lugares abandonados.

| Lugar | Missão | O que revela |
|---|---|---|
| Vila dos Funcionários (oeste) | Ninguém Cortou o Bolo | Lia avisou as famílias antes do acidente |
| Clareira dos Cabos (oeste) | O Gigante Ferido: solte os três cabos enquanto o bando ronda | Ele reaparece no Vale, com a cicatriz |
| Estação de Escuta (leste, depois da charneca do T. rex) | Não Responda | A primeira pista da Imitadora |
| Três torres de rádio (oeste, leste e sul) | Três Torres Mudas | O que a Lia de verdade mandava, noite após noite |
| Ossada, margem do lago e Mirante Velho | O Rosto na Foto, que começa na placa | Lia mais velha |
| Acampamento dos Caçadores e Ninho (oeste) | O Ovo Perdido: leve o ovo ao ninho sem correr, com o bando no rastro | Alguém ainda compra em nome da Gênesis |
| Mata a leste da torre e Bebedouro | Água para o Filhote: guie o filhote com folhas, ou com a voz da manada no gravador, e feche a porteira | A manada responde |
| Posto 3 (no campo) | O Posto 3 | Quem pedia socorro não era gente |

**Mapa por região** (M): mostra o lugar onde você está, com ruas, saídas e objetivo; ao lado, a viagem inteira e como voltar. A e D viram as folhas dos outros lugares.

**Viajar**: os pontos azuis do mapa são os lugares já visitados. Um clique escolhe, outro leva; T abre a lista. O bondinho faz o mesmo, com estação na floresta, na aldeia, na estrada, na cidade, no centro, no pântano e nas montanhas. "Onde a história parou" devolve à missão principal. Não funciona com um carnívoro atrás de você nem no meio de uma cena.

**Gravador**: com ele na mão, G alterna entre REPRODUZIR e CAPTAR. Em reproduzir, R escolhe o som, um toque no botão larga o gravador tocando e segurar toca na mão. Em captar, o botão grava o animal que acabou de chamar.

**Pausa** (Esc): um menu com salvar, abrir, dificuldade, idioma, imagem, controles e treino.

**Várias tarefas ao mesmo tempo**: cada tarefa descoberta abre o seu losango na tela, na bússola e no mapa; a seguida é dourada. No mapa, W/S escolhe, E mostra ou esconde, F deixa só aquela. O losango fica onde a tarefa acontece, e os pontos dourados no chão mostram o caminho da história, que agora passa por três rádios. **Progresso** (Tab): porcentagens e oito troféus, com a Platina. **Nome**: ao começar um jogo novo, a pessoa escolhe como será chamada; as falas gravadas que dizem "Davi" têm uma versão sem o nome (`scripts/nomeados.gd`). **Encontros**: depois de um tempo sem ver nenhum carnívoro, um Dilofossauro cruza o caminho; luz nos olhos o espanta. Testes: `novidades` com `radios`, `chao`, `mansos`, `trofeus`, `gravador`, `rex`, `luz` ou `encontro`.

**Mapa, bússola e porcentagem**: M abre o mapa de papel com a sua posição, as tarefas, o "?" do que falta descobrir e quanto do jogo foi completado (missão principal 40%, as secundárias dividem 50%, caderno 10%). A bússola no alto aponta para a tarefa escolhida.

**A partida é gravada** em cada ponto seguro e a cada tarefa. Abrir o jogo continua de onde parou. Na pausa, R volta ao começo da trilha sem perder as tarefas, e Delete duas vezes apaga tudo.

**Amanhecer no Vale dos Gigantes**: chega-se a ele pelo fim da floresta, ou com F2. Não há objetivo nem perigo. Pare no mirante, desça até o rio e fique imóvel perto do filhote. No fim do caminho está a aldeia.

**A Cerca** (história, missão 1): começa assim que o treino acaba. A cerca é elétrica: siga o cabo amarelo, segure a alavanca e passe pelo rombo antes que a energia volte. Depois vem o primeiro ataque, que leva a mochila. Quem já tem partida pode jogá-la refazendo o treino (Esc, depois N) sem perder o que fez; segurar N pula o treino.

**A Estrada Reta** (história, missão 7): depois do Ninho, use a placa da cidade ao lado do portão da aldeia. O Carnotauro corre reto: buzine no caminhão da Gênesis, espere na frente da porta e saia de lado para ele bater nela.

**Mesa Posta** (história, missão 8): no fim da planície começa a cidade. Ande devagar perto dos Compsognathus: correr os faz gritar, e o segundo grito chama o T. rex. Dentro de um prédio ele não alcança.

**O Dono da Avenida** (história, missão 9): depois da avenida começa o centro, e o T. rex ronda a rua sem parar. Atravesse por dentro da farmácia, do mercado, do cinema e do hotel. Dê corda em um despertador junto da vitrine e saia pela outra porta enquanto ele vai ver o barulho. De pé perto de uma janela, ele alcança; agachado, não.

**Quem Avisou** (história, missão 10): dentro da central telefônica. Atenda o telefone, ligue as baterias e baixe as cortinas de aço antes que a luz traga o T. rex. Ouça as cinco ligações: cada uma fala da anterior, e é assim que se descobre a ordem. Errar toca uma sineta, e ele escuta.

**A Sirene** (história, missão 11): na saída da central, três alto-falantes chamam tudo o que caça. Enquanto tocam, ninguém escuta seus passos, e o T. rex vai de um para o outro. Corte o cabo de cada poste quando ele estiver longe; nos becos ele não cabe. Depois do último cabo, tudo volta a escutar: atravesse o pátio agachado até a galeria.

**Esperem no Refeitório** (história, missão 12): a galeria da sirene sai no centro de visitantes da Gênesis. Leia o livro de turno, solte a corrente e pegue a chave com Nara. Quando os três Deinonychus entrarem, agache atrás das mesas; um deles sobe nelas para olhar por cima. Os dois painéis vermelhos ligam o **aviso gravado**, que leva os três para o canto da entrada por 14 segundos e depois precisa rebobinar. O carrinho de bandejas também chama. Depois da cozinha, ouça a fita, pegue o mapa e corra: siga as setas, bata a grade atrás de você e entre no ônibus. Testes: `refeitorio`, `refeitorio regras`, `refeitorio lento`.

**Primeiro encontro** (`scripts/encontros.gd`): na primeira vez que o jogador vê um T. rex, um Brachiosaurus, um Compsognathus, um Spinosaurus (da margem), um Carnotaurus, um Quetzalcoatlus, o Deinonychus que espreita a trilha, uma família de Triceratops ou um Dilophosaurus em ronda, uma cena de 5 a 10 segundos o apresenta, uma vez por jogo salvo. O mundo inteiro pausa enquanto ela roda, E pula, e no fim a ficha entra no caderno. Ela não começa com um caçador atacando, em outra cena ou com um ovo nos braços. A Cerca abre o jogo com outra, de uns 10 segundos: o T. rex vem até os fios, leva o choque, ruge e vai embora para o norte. A do campo aberto continua lá. Testes: `encontros`, e `encontros` com `cerca`, `spinosaurus`, `carnotaurus`, `quetzalcoatlus`, `deinonychus`, `triceratops` ou `dilophosaurus`. Fotos, com `--fixed-fps 12`: `enc_rex`, `enc_brac_vale`, `enc_compy`, `enc_cerca`, `enc_espino`, `enc_carno`, `enc_ptero`, `enc_deino`, `enc_trice` e `enc_dilo`.

Se o jogo fechar sozinho, a tela inicial seguinte mostra “O jogo fechou sozinho?”, que abre a pasta com `diario_da_queda.txt` (o que ele fazia, segundo a segundo) e `logs/godot.log`.

No Passeio e no Explorador, enquanto se tem menos de cinco pedras sempre nasce mais alguma por perto, fora da vista (`scripts/pedras.gd`). Os caçadores soltos na mata desistem depois de um tempo e esquecem o jogador por alguns minutos; na primeira missão, nenhum caça na trilha.

Uma cena em vídeo, com som: `--write-movie cena.avi --fixed-fps 24 res://testes/foto.tscn -- <pasta> enc_dilo filme`. O teste escreve em que quadro ela começa e em qual acaba.

**Quetzalcoatlus no céu** (`scripts/revoo.gd`): de tempos em tempos, nas regiões a céu aberto, um deles vem do fundo, estala o bico, passa por cima do jogador e some. Nunca ataca. As constantes `PRIMEIRO` e `ENTRE` dizem de quantos em quantos segundos. Teste: `revoo`. Fotos: `enc_revoo`.

**Neblina**: os bancos rentes ao chão de todas as regiões usam `scripts/nevoa.gdshader`; a constante `FORCA` sobe ou desce todos de uma vez. A névoa ao longe é o `fog_density` de cada região.

**Cinco cenas** (`scripts/momentos.gd`): o T. rex na névoa, o raptor na janela, a marcha dos gigantes, a cabana de Joaquim e o apagão do Complexo. Teste: `momentos nevoa`, `janela`, `abrigo`, `abrigo luz`, `apagao`, `vale`. Foto: `mom_nevoa` e assim por diante. Onde ver cada uma: seção 9.1 de `docs/GDD.md`.

**Visual**: `scripts/vida.gd` dá respiração, peso na cauda e olhar a todos os bichos, por cima das animações; `Tools/criar_miudezas.py` gera arbustos, galhos, tocos, folhas, entulho e o carro; `fachada.gdshader` tem quatro tipos de prédio. O caminho no chão fica em Configurações, "Controles e legendas": desligado, discreto (padrão) ou marcado.

**O Navio Não Partiu** (história, missão 13): o ônibus para no cais, e o cargueiro Última Maré está encalhado até o pântano. O convés partiu, então a passagem é pelo porão. Segure uma **alavanca do lastro** e o navio tomba: a carga solta corre para o lado baixo, abre uma porta e fecha outra (luz verde, luz vermelha). O casco geme antes de a carga correr; saia da frente. Dois Dilophosaurus vivem ali: a **lanterna segura um**, e o outro continua vindo. A carga também acerta neles. Ouça Odete na cabine, pegue a chave da proa e corra: no fim o navio balança sozinho. Testes: `navio`, `navio regras` e `navio lento`.

**Água Parada** (história, missão 14): o pântano, de pedra em pedra. O Espinossauro sente a água se mexer: entre agachado e descanse nas pedras. Onde os sapos calam e os vaga-lumes apagam, ele está. Abra a comporta da casa de bombas e siga as folhas secas que a água leva, até o prédio afundado.

**O Laboratório Submerso** (história, missão 15): quatro salas em volta de um tanque, e o Espinossauro dentro dele. A voz de Lia nos alto-falantes ainda manda nele: toque a fita em um painel, espere ele ir até a voz e atravesse pela borda do outro lado. Na terceira vez a fita arrebenta no meio do caminho; os destroços são o lugar para esperar.

**A Porta de Dentro** (história, missão 16): atrás da parede selada há um curral, e um Anquilossauro preso nele. Só a cauda dele quebra as paredes: bata na chapa, espere ele virar as costas e saia de lado quando a cauda subir. A segunda parede pede dois golpes e perde a chapa no primeiro; daí em diante é preciso correr ou jogar uma pedra para chamá-lo. No fim, é você quem abre o portão para ele.

**A Água Sobe** (história, missão 17): a tempestade fechou a estrada da montanha, e o caminho é pela drenagem da represa. Segure as **válvulas** para encher ou esvaziar a cisterna. Vazia: dois Deinonychus andam no fundo, e o Espinossauro fica preso no poço, mas puxa quem corre perto da beira, eles também. Cheia: eles fogem, ele nada por tudo, e a passagem é pelas passarelas e pelos flutuadores, agachado. No fim a represa abre: solte a comporta do meio para segurar a água e suba a escada.

**O Que a Represa Esconde** (história, missão 18): a estrada da montanha passa por cima da represa, e só se sobe por dentro da casa de força. **Máquina desligada, o Carnotauro não enxerga, mas ouve cada passo; ligada, ele não ouve, mas a luz mostra você.** Ligue três máquinas para abrir o comando, ouça o registro de Zulmira e desça até a quinta, que não está na planta. Soltas as comportas, tudo para: volte agachado, chame o elevador e fique longe até ele chegar. Ele corre reto: ponha uma máquina no meio e ele bate nela. Na crista, ligue os refletores. Testes: `represa` e `represa regras`.

**Acima das Nuvens** (história, missão 19): a encosta tem três paredões, subidos com gancho e corda (W sobe, S desce). O Quetzalcoatlus vigia do alto: no céu limpo ele mergulha em quem está de pé, e na corda não há como se esconder. Uma nuvem passa de tempos em tempos, e dentro dela dá para andar e subir. Na crista ele pousa e caminha entre as pedras: passe abaixado, ou acerte uma pedra nele.

**De Onde Vem a Voz** (história, missão 20): três antenas em um planalto com neve. Com a manivela na mão, A e D giram o prato (Shift gira rápido e faz barulho) e cinco luzes contam quanto da voz chega. A do leste tem um eco que engana, e a do norte está presa no gelo: o sinalizador derrete em silêncio, a pedra quebra com barulho. Cada antena pronta ganha um alto-falante, que atrai o Carnotauro. No posto, o mapa mostra onde as três linhas se cruzam.

**O Abrigo de Lia** (história, missão 21): sem perigo nenhum. Iara guia até a cabana, e ela espera quem fica para trás. Quatro coisas contam a vida das duas, em qualquer ordem; depois Davi conserta o gravador e ouve a última fita. O sol sobe a cada passo. No túmulo, quem fez O Rosto na Foto deixa a foto; os outros, uma pedra.

**Protocolo de Extinção** (história, missão 22): a mata em volta da cabana de Lia pega fogo, e um T. rex caça no meio dele. Na **fumaça** ele não vê você, mas o ar acaba (abaixado, dura o dobro); sem ar, Davi tosse, e a tosse chama. Três linhas de fogo fecham a estrada: siga o cano amarelo e abra os **registros**, que jogam água nas duas primeiras. Na terceira o cano secou: toque o sino de incêndio, saia de perto e deixe o T. rex derrubar a caixa-d'água em cima do fogo. Depois corra até o abrigo do operador, com árvores em chamas caindo na estrada, e erga a porta antes que ele chegue.

**Três Cartões** (história, missão 23): o subsolo da Gênesis, no escuro, com a Imitadora solta. Ela não enxerga, então a lanterna é segura. São três alas, em qualquer ordem: na energia, o exaustor cobre o rangido da trava; nas vozes, há vidro no chão e uma mesa de som que a chama para o salão; no berçário, há outra dormindo. Os cartões ficam com Davi se ele morrer. A porta grande faz barulho ao abrir, e ela vem.

**A Voz de Davi** (história, missão 24): a quarta Imitadora chama com a voz dele. Pedra e motor não a enganam; ela só vai atrás de voz. Grave a fala dela [G], largue a fita longe e passe. A mesma voz engana por menos tempo a cada vez. A porta do Núcleo só aceita a voz de Davi: a fita dela serve, e falar também abre, mas ela vem correndo.

**Silêncio** (história, missão 25, a última): três alavancas no Núcleo, três finais. **Cortar a energia**: atravesse o reator no escuro, tranque a porta e não responda. **Abrir a transmissão**: ligue os dois amplificadores e conte tudo no microfone. **Abrir a saída de carga** (pede a secundária Frequência 17): chame a criatura com a voz de Lia e vá na frente dela até a gruta. Depois do epílogo o mundo continua aberto, e a placa da aldeia leva de volta para escolher outro final.

**Três Torres Mudas** (secundária): três torres apagadas na floresta, em qualquer ordem. **Oeste**: falta o fusível, e o rastro de sangue leva a quem o tirou. **Leste**: o gerador leva 36 segundos para carregar e chama o Carnotauro; espere na cabine de concreto. **Sul**: suba 12 metros, prenda o cabo e não desça enquanto a voz chamar do pé da escada. No fim, abra a rede para fora ou feche-a no vale. Libera o terceiro final. Testes: `frequencia`, `frequencia gerador`, `frequencia escada`, `frequencia rede`.

**O Homem da Floresta** (secundária): na estrada ao sul da charneca há pegadas de gente ao lado das de um T. rex. Siga-as e não corra quando ela chegar: a Velha só passa e vai dormir. Elias ensina a **lama**: segure `E` numa poça e, por dois minutos e meio, nenhum animal sente o seu cheiro e todos o veem pior (a água leva a lama). São 13 poças pela floresta, e continuam servindo depois da missão. Para tirar o dardo do pescoço dela, vá agachado, coberto de lama e com a lanterna apagada; quando ela **abrir os olhos e parar de respirar, pare**. No fim, quebre o rastreador no cepo ou guarde-o na bolsa: guardado, ele mostra no mapa onde anda o T. rex da charneca, mas tem um preço. Testes: `homem`, `homem acorda`, `homem fim`.

**A Promessa** (secundária): há uma lamparina caída na mata, a oeste da trilha, ao norte do charco. O rastro leva a Anselmo. Um Compsognathus levou o relógio dele: chegue agachado, ou jogue uma pedra perto. A carta pode ser aberta ou não, e a filha repara. Leve tudo a Nilda, na aldeia (depois de O Ninho). Ela recusa: mostre na mesa as coisas que provam a hora da morte; uma só não basta. À noite, fique com ela no portão, sem luz, e segure a mão dela quando ela andar para fora. O apito de Anselmo serve duas vezes em cada subida da missão 19: quando o Quetzalcoatlus vir você, aperte `E`. Testes: `promessa`, `promessa aldeia`, `promessa portao`, `promessa apito`.

**Antes do Silêncio** (secundária): depois de Quem Avisou (missão 10), segure `E` na tabuleta "Hospital", na estrada ao norte da aldeia ou no começo da rua da sirene. Pegue o lampião na ambulância; `F` acende e apaga enquanto ele está na mão. **Dentro dos prédios** o Dilofossauro não entra na luz; **na rua** ela chama o T. rex. O querosene acaba, e os galões vermelhos enchem de novo. Deixe o lampião no balcão do hospital e na mesa da sala 3 da escola, e as pessoas daquela noite aparecem em volta da luz enquanto a fita toca. Repare em quem não levanta a mão, ache a cadeira dessa pessoa e decida o que fazer com a fita escondida. Testes: `vespera`, `vespera escola`, `vespera rua`, `vespera mordida`, `vespera deixa`, `vespera tome`.

**O que você leva**: os itens das tarefas (lampião, pilhas, chaves, fitas, cartões, ovo, curativos) aparecem no canto esquerdo da tela.

**Cinco lições** (secundárias, no caminho da primeira história): uma árvore com um desenho de criança e um chocalho pendurado. Segure `E` no chocalho para chamar o animal, faça o que o desenho mostra e pegue a folha. Ninguém vem sem ser chamado. **Nos Olhos Dele**: luz nos olhos do Dilofossauro. **Uma Pedra Basta**: agache e acerte uma pedra no Quetzalcoatlus. **O Que Não se Mexe**: agachado no capim, sem luz, o T. rex passa. **Longe de Você**: pedra longe no lago, e vá agachado até o poste. **Saia da Frente**: espere o Carnotauro chegar perto e saia de lado. Quem aprendeu não vê mais o texto de ajuda daquele animal. Testes: `licoes`, `licoes erros` e `licoes l_luz` (ou `l_pedra`, `l_parado`, `l_agua`, `l_lado`).

**Itens das missões**: o alicate (O Gigante Ferido), o cabo de bateria (missão 10), a chave da proa (missão 13), o volante (missão 14), a correia e as pilhas (missão 21). Sem o item, `E` só conta o que falta. O que está na mão aparece na tela e é salvo com o jogo.

**Contra o Vento** (secundária): na Estrada Reta, depois de cortar a corrente do portão, um balão vermelho cai a oeste da estrada. Ali o Carnotauro caça pelo cheiro, e o vento mostra se ele sente você: olhe a fita no pulso, a grama e os panos. Ache três balões dando a volta com o vento no rosto. No posto do tempo, abra a lata de peixe na estaca de pano amarelo, a leste, e encha o balão; quando o vento virar, espere dentro do posto. No fim, solte o balão (na volta à estrada há uma resposta) ou amarre-o no posto (o Carnotauro não chega mais perto dali).

**Busca, Pingo** (secundária): na Estrada Reta, ao passar pelo pátio de carga (a leste, antes do caminhão), ouvem-se batidas numa chapa. Lá dentro há um T. rex jovem que ataca quem entra, mas larga tudo para buscar uma pedra: enquanto vai até ela, e por pelo menos cinco segundos, não ataca. Encha a mochila na brita da entrada, leve-o de pedra em pedra até o contêiner vermelho e jogue a última lá dentro; a porta fecha sozinha, desde que você esteja do lado de fora. Fora do pátio ele desiste. No fim, passe o pino (Dalva fica com ele) ou abra os fundos (ele vai para a serra). Testes: `pingo`, `pingo erros`, `pingo paz` e `rugido`.

**A Casa Que Ele Ronda** (secundária): fale com Joaquim, na cabana, e vá ao casarão a leste. Um T. rex dá voltas na casa: entre quando ele virar a esquina, procure as pistas nos quatro cômodos e agache-se se ele parar numa janela. Traga a caixa que está embaixo da cama de Clara; depois a cabana fica sua. Teste: `lembrancas`.

**O Gigante Ferido** (secundária): solte os três cabos que prendem o Brachiosaurus enquanto o bando ronda; as ferramentas estão em três depósitos. Ele reaparece no Vale. Teste: `gigante`.

**Não Apague as Luzes** (secundária): um alçapão atrás da estação de escuta desce ao laboratório enterrado. Os animais não entram na luz, mas o gerador só acende duas salas por vez. Ouça as três gravações, digite o código, desligue a transmissão e suba no escuro. Teste: `luzes`.

**Vinte e Três Nomes** (secundária): no fim da rua leste da cidade há uma escola onde o sino ainda toca sozinho. O diário de classe diz que 22 alunos subiram no ônibus, mas a turma tinha 23. Dois Deinonychus rondam as salas e correm para o sino a cada 36 segundos: ande enquanto ele toca. Os desenhos de Nino ensinam o resto. Na cozinha, passe agachado atrás das bancadas, evite os talheres no chão, dê corda no relógio dentro da câmara fria e feche a porta com um deles lá dentro. No fim, Davi lê a chamada no microfone e a turma responde. A mochila de Nino aumenta o que Davi carrega (+4 pedras, +1 sinalizador, +1 curativo). Testes: `chamada`, `chamada ronda` e `chamada jogo`.

**Carga Viva** (secundária): no começo da Estrada Reta há um caminhão da Gênesis com um filhote de T. rex preso no baú. Davi dirige de noite pela estrada velha (W/A/S/D, clique buzina, F apaga os faróis) com a mãe no retrovisor. O filhote chora com buracos, batidas, mato e buzina, e o choro faz a mãe correr mais; ela pode bater quatro vezes antes de virar o caminhão. No caminho há uma manada, um Braquiossauro para passar por baixo e uma ponte onde o motor morre e a mãe empurra. Na clareira, abra o baú, apague os faróis e espere. Testes: `carga`, `carga ruim` e `carga jogo`.

**Enquanto Ela Come** (secundária): perto do portão da aldeia, depois de cuidar de Caio, uma corda desce à Garganta. Um T. rex faminto fecha a única passagem, com Rosa e Abílio presos do outro lado, e só sai dali por comida. Escolha a isca: o Velho, um Parassaurolofo cego que segue o sino de madeira (clique toca, ele anda até onde você tocou, e precisa ser acalmado na entrada), ou o Dilofossauro, que persegue quem leva carne (clique solta). Deixe a isca na pedra manchada, abaixe-se atrás das rochas e passe enquanto ela mastiga: quando o som para, ela levanta a cabeça e vê quem se mexe. A primeira vez é um aviso. Na volta, os dois seguem Davi e param sozinhos. A escolha muda a conversa final e o que fica ao lado da corda. Testes: `isca`, `isca velho`, `isca ruim` e `isca jogo`.

**O Lado Dela** (secundária): no começo da Estrada Reta, a leste, depois de passar pela estrada. Ligue o painel 1 e as luzes mostram a T. rex do seu lado da cerca. Vá de capim em capim até o painel 2, corra para o abrigo, toque a sineta e feche o portão quando ela entrar. Prêmio: um atalho da estrada para a cidade.

**Eles Ouvem o Motor** (secundária): um rádio no norte da cidade, depois da mesa da Gênesis. Ache três fusíveis, ligue o gerador, corra para a cabana e segure as trancas enquanto ouve a fita de Heitor. Saia andando enquanto o motor distrai os Deinonychus. Prêmio: o mapa marca as tarefas da floresta que faltavam.

**O Ninho Vazio** (secundária): placa CHOCADEIRA perto do portão da aldeia, depois de cuidar de Caio. O ovo esfria nos braços e o vapor das fendas o aquece. Chegue agachado ao ninho quando o Tricerátopo estiver comendo e fique parado depois. Prêmio: o troféu Crista Branca e um filhote na aldeia.

**No Meio Deles** (secundária): pegadas a oeste, no começo da Estrada Reta, depois de passar por ela. Leia a folha de Olga na cabana e entre no meio dos Brachiosaurus: a manada só anda com você dentro. Quem se afasta uns segundos é caçado por um de dois Carnotauros, e quem anda embaixo das patas se machuca. Na metade, o filhote prende a perna num cabo: solte três voltas e, a cada investida, ponha o filhote entre você e o Carnotauro. Ir embora também é possível, e ele não chega. Prêmio: o troféu Um Deles e a manada pastando ao lado da estrada, onde o Carnotauro não entra. Testes: `mata meio`, `mata abandona`, `mata ruim4`, `mata jogo4`. Fotos: `mat_d_...`.

Testes das três anteriores: `mata cercado`, `mata motor`, `mata especie`, `mata ruim1` a `ruim3`, `mata jogo1` a `jogo3`. Fotos: `mat_...`.

**A Última Migração** (secundária): Íris está numa barraca perto do Mirante Velho e conta os animais há onze anos. Pegue a câmera, desça ao vale e ache três postos, fotografe três espécies e identifique três pegadas, em qualquer ordem (as anotações do primeiro posto ensinam a ler o chão). Passe agachado pelo capim alto do Carnotauro e suba antes do pôr do sol. Lá em cima não há tarefa, relógio nem perigo: a névoa abre, 38 animais atravessam o vale e, parado, a tela fica limpa. Fique o quanto quiser; dá para voltar depois. O caderno de Íris marca no mapa onde cada animal costuma estar. Testes: `migracao`, `migracao barraca` e `migracao jogo`.

**Coisas para olhar de perto**: fotografias, fichas, cartas, desenhos no papel e na parede abrem numa tela com zoom (roda do mouse). Há registros em todos os mapas, móveis para revistar na cidade e postes azuis de ponto seguro. **O gravador nunca se perde**, nem no primeiro ataque. Teste: `achados`.

**Debaixo do Gelo** (secundária): depois de De Onde Vem a Voz, siga o trenó com o lampião aceso no planalto das antenas. O **gelo branco** aguenta, mas guarda pegadas; o **gelo escuro** não guarda nenhuma, quebra com quem para em cima e deixa ver o rebanho que afundou noutro inverno. O **Criolofossauro** (animal novo, com página no caderno) segue a trilha na neve, pegada por pegada: atravesse o gelo escuro depressa e ele cai na água. Acenda os cinco lampiões, tire o caçador de perto do filhote e atravesse com o rebanho. Testes: `gelo`, `gelo regras`, `gelo jogo`.

**Terra Queimada** (secundária): depois de Protocolo de Extinção, atenda o rádio ao lado da cabana de Lia. **O fogo não volta onde já queimou.** Cada linha tem três pontas; acesas as três, a faixa queima e o incêndio morre nela, até o vento levar brasas adiante. Os Deinonychus assobiam antes de atacar: vire a tocha para o assobio. A última ponta fica do lado errado, e dali só se sai debaixo da **lona prateada**.

**O Que Deixou Estas Marcas** (secundária): depois de Água Parada, saia no bote da ilha do leste, no pântano. **Três batidas, e ela escuta por quase quatro segundos**: pare. Quem se mexe a traz mais perto; na terceira vez, acorda no bote. Ela nunca fere, e nunca entra no caderno. No fim, dá para responder às batidas ou ir embora, e isso muda o que ele encontra no bote.

**A Noite Mais Longa** (secundária): na Floresta dos Sussurros, siga o fio de luz verde a oeste da trilha. **Com o céu aceso, ele enxerga longe; apagado, ele para.** Abra o obturador das três máquinas e esconda-se no capim até a chapa gravar. O bando olha sempre para onde ele está. Depois da terceira chapa, siga os olhos que piscam até a cúpula, sem lanterna e sem correr.

**Bandos e cobras**: onze cantos vazios da floresta ganham, a cada visita, um bando sorteado de animais que não atacam. Há manadas pequenas também no Vale e no planalto das antenas. Na beira do lago, do rio e do pântano dormem cobras (Sanajeh): erguem-se, silvam e fogem para a água. Nenhuma fere.

**O Álbum de Otto** (secundária): na estrada velha, logo a oeste de onde se acorda, há um varal com fotografias e um esconderijo de lona virado para a campina dos Triceratops. Pegue a câmera no tripé. Daí em diante, em qualquer região, com o binóculo no rosto (botão direito), o botão esquerdo tira uma foto de verdade e a roda do mouse muda o zoom. A foto toma o lugar do esboço no caderno, com uma a três estrelas (corpo inteiro; grande na imagem e sem ser de costas), e uma pior nunca substitui uma melhor. A página de quem ainda não tem foto diz onde procurar. São três passos: 3, 8 e 13 animais dos 14 do caderno. As imagens ficam na pasta `fotos` dos dados do jogo. Teste: `retratos`.

**Chave de Oito Toneladas** (secundária): na avenida da Cidade Abandonada, depois do correio, a banca do chaveiro Osmar guarda três chamados que ninguém atendeu. As portas de aço não abrem com ferramenta nenhuma, mas o T. rex cala tudo o que toca. Na padaria, uma pedrada no carro da frente dispara o alarme. Na relojoaria o alarme dura só 10 segundos e pede mais de uma pedra. No chaveiro não há carro: é preciso um sinalizador ou o gravador na frente da porta. As bancas de lata são o abrigo enquanto ele vem, e cada loja aberta vira abrigo também, para sempre.

**Cabeça Dura** (secundária): perto da estrada, ao norte da clareira dos Paquicefalossauros, há um saco com paraquedas; outros cinco ficaram presos nas copas em volta. Acerte uma pedra num macho, fique na frente de uma árvore com saco e saia de lado: a cabeçada derruba pedras, um curativo e um sinalizador. Cada árvore larga o seu uma vez só, cinco no jogo inteiro, e o que caiu fica no chão até ser pego. Testes: `sacos` e `sacos paz`.

**Teatro de Sombras** (secundária): entre a vila e a trilha, um lençol está estendido na mata, com oito tocos na frente e uma máquina de manivela. Ache as quatro figuras de papel em volta e ponha cada uma na máquina, na ordem do cartaz: a professora Cecília conta a história na fita. A luz chama um Dilofossauro que já não teme lanterna. Segure `E` na manivela e olhe para ele: a luz vira junto e joga a sombra de um T. rex na névoa. São três vezes, cada uma de um lado. Depois a máquina gira sozinha. No fim, a figura grande vai para o vidro da lanterna (espanta mais longe e mais rápido) ou fica na máquina, que continua servindo de abrigo. Testes: `teatro`, `teatro erros` e `teatro paz`.

**Não Tire o Pé** (secundária): a leste da vila, na floresta, há um campo cercado com placas de minas. A entrada fica ao sul. Pegue o detector e as bandeiras na tábua e marque cinco minas: ele apita mais depressa quanto mais perto. Se pisar em uma, ouve-se um clique: fique parado e segure E para pôr uma pedra no lugar do pé. Uma pedra atirada também as estoura, de longe. No meio está Inácio, que não tinha ninguém para trazer a pedra dele. Depois vem um Carnotauro: ponha uma bandeira entre você e ele. No fim, estourar todas traz uma manada para o campo; deixar as bandeiras faz das minas uma defesa contra qualquer carnívoro que persiga você ali. Testes: `minas`, `minas erros` e `minas paz`.

**O Balseiro** (secundária): no lago ao lado da trilha, na margem noroeste, há uma tábua com o nome de Damião. Pegue a roldana ao lado do bote virado, ponha no poste da balsa e puxe o cabo. Puxar mexe a água: quando a vela virar para você, solte e espere, ou jogue uma pedra longe. Na boia do meio, puxe a caixa. Dali em diante a corda toca o sino, e o Espinossauro vai para ele. No fim, a corda fica no sino (o Espinossauro dá voltas na boia, longe da trilha alagada) ou é solta (ele acompanha a balsa sem atacar). A balsa continua funcionando nos dois sentidos. Testes: `balsa`, `balsa erros` e `balsa paz`.

**Quem Responde** (secundária): ao norte da estrada do leste, entre a Ossada e a Torre Leste, há um caçador morto com o rádio ligado. Três vozes pedem socorro na mata. Duas são caixas com alto-falante, que os caçadores usam de isca e só repetem a mesma frase. A terceira é Rui, trancado numa jaula. Pergunte o nome, pegue o pé de cabra na caixa a leste e force a porta. Ligar uma caixa chama o Dilofossauro para longe por 45 segundos. Depois leve Rui até a estrada: ele manca, e o sangue atrai o animal. No fim, Rui fica de vigia (os caçadores aparecem no mapa) ou vai para casa (deixa sinalizadores e um curativo, e mais tarde chama pelo rádio). Testes: `rui`, `rui erros` e `rui paz`.

**Os Cinco de Helena** (secundária): a oeste da Clareira dos Cabos há um crachá preso numa estaca com fitas amarelas. Elas levam ao esconderijo de Helena, que estudava cinco Deinonychus. Pegue a matraca, corte carne da carcaça ao sul e deixe na pedra chata, agachado e sem luz. Bata a matraca dentro do esconderijo e, enquanto eles comem (um minuto), dê a volta por fora até a toca. Quando voltarem, fique agachado, no escuro e parado. No fim, a matraca fica com ela (os cinco aceitam você na toca) ou vai com você (os outros bandos demoram mais a atacar e desistem antes, mas os cinco vão embora). Testes: `cinco`, `cinco erros` e `cinco paz`.

**A Travessia** (secundária): suba no mirante velho, a oeste da floresta, e espere o amanhecer. Sem objetivo, sem perigo e sem relógio: a manada atravessa o vale com os filhotes, e você fica o quanto quiser. Parado na pedra, a tela fica limpa.

**O T. rex ruge ao aparecer**: toda vez que ele entra na tela depois de alguns segundos fora dela. O modelo sai de `Tools/preparar_trex.py` e `Tools/esculpir_trex.py`; para vê-lo de perto, rode a cena `testes/retrato.tscn -- <pasta> trex`.

**100%**: história, secundárias e caderno completos dão os parabéns, com tempo e mortes, e um carimbo no mapa. O mundo continua aberto.

**Sangue e restos**: ferido, a roupa de Davi se mancha; curado, o sangue seca e só sai na água. Há corpos e rastros na floresta e nas outras regiões (`scripts/restos.gd`), e rugidos muito longe (`scripts/rugidos.gd`). A cidade não tem corpos de propósito: ninguém morreu lá.

**Salvar**: o automático nunca passa por cima dos três jogos salvos à mão (na estaca acesa, ou Esc e K). Começar ou abrir outro jogo guarda o automático que havia em "Automático anterior", e todos aparecem em Abrir jogo salvo.

**Ponto fraco**: cada página do caderno diz como escapar do animal e o que a voz dele faz no gravador, já na primeira observação.

**Tela inicial**: Continuar, Novo jogo, Abrir jogo salvo e Demo. Novo jogo e Demo perguntam a dificuldade, que muda a agressividade dos animais e a quantidade de recursos. A Demo começa direto na floresta e não grava nada. Durante o jogo, Esc e depois I voltam para lá.

**Aldeia do Rio** (história, missões 5 e 6): fale com Tomé.
- **Os Que Ficaram**: a manada de Parasaurolophus olha para o lado de onde vem o perigo. Da torre, puxe a corda daquele lado para acender a fogueira. Se tudo calar, até os insetos, apague a lamparina e não se mexa. São três bichos: cada fogo certo faz o bicho empinar e fugir na luz, e três erros repetem só ele.
- **O Ninho**: Caio está sentado entre os Triceratops. Vá agachado, dê a mão a ele e volte sem correr. Aqui eles investem.
- A lamparina sobre o caixote, junto do fogo, salva o jogo. A estaca com pano vermelho, no caminho ao sul, leva de volta à floresta.

| Tecla | Ação |
|---|---|
| WASD, Shift, Ctrl/C, Espaço | Andar, correr, agachar, pular |
| V | Trocar entre 1ª pessoa (padrão) e 3ª pessoa |
| L | Trocar o idioma: português, inglês, francês, espanhol |
| F | Lanterna. Gasta bateria: segure **T** para dar corda (faz barulho) |
| E | Pegar |
| 1 a 4 ou roda do mouse | Escolher: pedra, sinalizador, gravador, curativo |
| Botão esquerdo | Usar. Pedra e sinalizador: segure para mirar, solte para jogar. Curativo: segure parado |
| Botão direito | Binóculo |
| G | Gravar a voz do animal que acabou de chamar; com o gravador na mão, alterna entre reproduzir e captar |
| Tab | Caderno de campo, aberto na página do animal que você está vendo |
| M | Mapa do lugar e tarefas (A e D viram a folha; W e S escolhem a que a bússola segue) |
| T no mapa | Lista de lugares para viajar |
| N | Segurar pula o treino; na pausa, refaz |
| F1 | Depuração: números, alcance do som, visão e estado dos predadores |
| F2 | Trocar entre a floresta, a sala do gerador, o Vale, a aldeia, a planície e a área de teste |
| F3 | Qualidade: baixa, média, alta |
| Esc | Menu da pausa (atalhos: J dificuldade, B jogos salvos, R recomeça a trilha, Delete duas vezes apaga o progresso, Q sai) |

## Pastas
- `jogo/`: projeto da Godot 4.4. Abra `jogo/project.godot`.
- `jogo/dados/`: sentidos, velocidade e dano de cada predador. Dá para ajustar a dificuldade sem mexer no código.
- `Tools/`: scripts que geram modelos (Blender), texturas e sons. Editáveis em `Tools/blend/`.

## Testes
```bash
godot --headless --path jogo res://testes/testes.tscn -- regras
```
Troque `regras` por `cabecas` (o grupo de Pachycephalosaurus), `idiomas` (tradução completa e cabendo na tela), `treino` (o acampamento inteiro, errando e acertando), `mundo` e `mundo leste` (as duas estradas, as missões e a gravação), `crias` e `crias filhote` (o ovo e o bebedouro), `trice` (o aviso e a investida do Triceratops), `aldeia`, `aldeia noite`, `aldeia erra`, `aldeia caio`, `aldeia corre` e `aldeia trice` (missões 5 e 6, acertando e errando), `cerca`, `cerca tarde`, `cerca foge` e `cerca passeio` (missão 1), `planicie`, `planicie parado` e `planicie passeio` (missão 7), `cidade`, `cidade corre`, `cidade rua` e `cidade passeio` (missão 8), `centro`, `centro reto`, `centro pe` e `centro passeio` (missão 9), `central`, `central pe` e `central passeio` (missão 10), `sirene`, `sirene reto`, `sirene barulho` e `sirene passeio` (missão 11), `pantano`, `pantano correndo`, `pantano cair`, `pantano errado` e `pantano passeio` (missão 14), `submerso`, `submerso calado`, `submerso voz` e `submerso passeio` (missão 15), `dentro`, `dentro lia`, `dentro parado`, `dentro vazio`, `dentro passeio` e `dentro passeio lia` (missão 16), `nuvens`, `nuvens claro`, `nuvens corda`, `nuvens crista` e `nuvens passeio` (missão 19), `antenas`, `antenas fim`, `antenas sinal`, `antenas ataque` e `antenas passeio` (missão 20), `abrigo` e `abrigo volta` (missão 21), `cartoes`, `cartoes energia`, `cartoes vozes`, `cartoes bercario`, `cartoes porta`, `cartoes vida` e `cartoes passeio` (missão 22), `silencio`, `silencio escuro`, `silencio porta`, `silencio caverna` e `silencio epilogo` (os três finais), `voz`, `voz fita`, `voz bobina`, `voz porta`, `voz boca` e `voz vida` (missão 23), `travessia`, `restos`, `elite`, `placas` e `placas 2` (as placas trocam de idioma na hora), `inicio` (a tela inicial, a demo e os recursos por dificuldade), `area` (movimento e câmera na física real), `campo` (jogador cuidadoso), `campo correndo` (imprudente), `predador` (a regra de cada animal), `lago` (cada jeito de atravessar a água), `ferramentas` (cada ferramenta e cinco saídas para o bando), `posto` (o prédio no campo), `sala` e `sala_vida` (a Imitadora e a sala do gerador), `vida` (T. rex sozinho por 10 min), `vale` (filhote se aproxima) ou `vale mexendo` (a mãe intervém). O fluxo do jogo inteiro, com pausa e final, está em `res://testes/fluxo.tscn`.

## Gerar o executável
```bash
godot --headless --path jogo --export-release Windows ../builds/TheSilentAge.exe
```

O protótipo antigo em Unity está no histórico, no commit `0cac12a`.

## Sala do gerador
O **posto científico** fica no meio do campo da floresta, a uns 30 m da trilha: siga a luz vermelha na névoa. A porta leva à sala do gerador e a saída devolve ao mesmo mundo, agora com a luz do posto acesa. Morrer lá dentro recomeça só o posto. **F2** também leva direto à sala.

- **A Imitadora é cega.** Ela não reage a luz nem a movimento, só a som. Um ruído a faz conferir; vários seguidos a fazem correr até **o lugar do som**.
- **As manivelas denunciam.** A da lanterna é ouvida a 10 m, a do gerador a 14 m. O progresso do gerador não se perde ao soltar.
- **Som contínuo cobre os passos.** Perto do gravador ou do motor ligado, ela ouve bem menos.
- **Material único:** `scripts/envelhecido.gdshader` põe a mesma umidade, musgo e tinta descascada em paredes, piso e móveis.

## Idiomas

Os textos ficam em `jogo/textos/idiomas.csv`, uma linha por frase e uma coluna por idioma. A chave é a frase em português que está no código. O jogo começa no idioma do sistema (inglês, se for outro) e guarda a escolha feita com L. Ao criar uma frase nova, acrescente a linha na planilha e rode o teste `idiomas`: ele acusa o que faltar. O painel de depuração (F1) e a área de teste continuam só em português.

## Configurações
Na tela inicial e na pausa. **Imagem**: tela inteira, janela ou exclusiva; monitor; tamanho da janela; qualidade; brilho e contraste (com quadros de ajuste); campo de visão; efeito de filme; sincronia vertical; limite e contador de quadros. **Som**: geral, animais e efeitos, vozes, ambiente e música, e som em segundo plano. **Controles e legendas**: sensibilidade, inverter o olhar, tremor da câmera e tamanho das legendas. F11 troca entre janela e tela inteira. O padrão é o jogo como sempre foi; só o que muda vai para `user://opcoes.cfg`. Código em `scripts/opcoes.gd`; teste: `opcoes`.
