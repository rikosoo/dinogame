# The Silent Age (nome provisório): documento de design

> Você não precisa dominar a natureza para sobreviver. Precisa aprender a fazer parte dela.

**Em uma frase:** aventura de sobrevivência em mundo semiaberto, em 1ª ou 3ª pessoa, em que você procura sua irmã numa região tomada por dinossauros que você **não pode matar**, só entender.

| | |
|---|---|
| Gênero | Aventura, sobrevivência e suspense, um jogador |
| Público | Maduro: sangue, corpos, ataques |
| Exploração | Regiões conectadas; o conhecimento e as ferramentas abrem caminhos |
| Narrativa | Caminho principal claro e histórias secundárias que mudam o sentido dele |
| Motor | Godot 4 (GDScript), modelos no Blender |

**Pilares.** Toda ideia nova precisa servir a pelo menos um:
1. **Animais, não monstros.** Todo ataque tem um motivo que o jogador pode descobrir.
2. **Conhecimento é a arma.** Você fica mais forte porque entende mais, não porque causa mais dano.
3. **Medo e beleza se alternam.** Depois de cada trecho tenso vem um respiro.
4. **A névoa esconde e protege.** Ela esconde o predador de você e você dele.

---

## 1. História

### Situação
Há 22 anos, a organização **Gênesis** perdeu o controle da região do Vale. O governo isolou tudo e chamou de acidente químico.

**Protagonista: Davi Moura, 36 anos**, técnico de rádio. Tinha 14 quando a irmã, **Lia**, bióloga da Gênesis, sumiu no colapso. Uma noite, ele capta a voz dela na frequência 17:

> "Davi. Eu estou aqui embaixo. Vem me buscar."

**A pista escondida à vista de todos:** Lia teria 48 anos hoje. A voz no rádio continua com 26, e a frase é sempre idêntica, até na respiração.

### A verdade
- **O objetivo real:** trazer os dinossauros de volta era só a fachada para investidores. A Gênesis queria animais que obedecessem à voz humana.
- **Eles conseguiram.** A última espécie, a **Imitadora** (cega, pálida, criada no escuro), aprendeu a repetir vozes. Depois aprendeu para que elas servem: chamar gente.
- **Por que abandonaram o projeto:** porque deu certo, e ele seria entregue como arma. Lia e parte da equipe soltaram os outros animais, trancaram a Imitadora no subsolo e derrubaram as comunicações. **O colapso foi uma escolha.**
- **A transmissão:** a Imitadora aprendeu a frase com a própria Lia, que a dizia no rádio esperando por Davi. Quando alguém religou a energia do Complexo, a voz voltou ao ar.
- **Quem religou:** Tomé, líder dos sobreviventes, que precisava da energia para a enfermaria e não sabia o que havia embaixo.

### Capítulos

| # | Região | O que acontece | Pergunta que fica |
|---|---|---|---|
| Prólogo | Fronteira | Davi atravessa a cerca à noite. Primeiro ataque: ele perde o equipamento e se fere | Quem mantém a cerca ligada? |
| 1 | Floresta dos Sussurros | Aprende a se esconder. Conhece **Iara**, rastreadora de 19 anos nascida ali | Como há gente viva aqui? |
| 2 | Vale dos Gigantes | A cena do amanhecer. Chega à comunidade de Tomé | Por que ninguém fala do Complexo? |
| 3 | Cidade Abandonada | Descobre que a cidade foi evacuada **antes** do colapso | Quem avisou? |
| 4 | Pântano dos Esquecidos | Laboratório submerso, gravações de Lia | Ela causou isso? |
| 5 | Montanhas do Silêncio | A torre da frequência 17. A transmissão vem de baixo da terra | Quem está falando? |
| 6 | Complexo Gênesis | Terror fechado. A voz da irmã no escuro, e depois a voz do próprio Davi | — |

As missões principais estão em [MISSOES.md](MISSOES.md).

### Finais
A escolha é uma ação no jogo, não um menu. As missões secundárias mudam quem está presente e o que Davi sabe.
- **Silêncio:** cortar a energia. A Imitadora fica presa e a comunidade perde a enfermaria.
- **Porta aberta:** revelar tudo ao mundo. A verdade sai, e com ela quem quer a tecnologia.
- **Coexistência** (exige a secundária "Três Torres Mudas"): levar a Imitadora para uma caverna isolada, guiando-a com a voz gravada de Lia.

**O destino de Lia:** ela viveu mais catorze anos na região. Davi encontra o abrigo e o túmulo dela, cuidado por Iara, a criança que Lia criou.

---

## 2. Mundo

```
            Montanhas do Silêncio
                     |
 Floresta ---- Vale dos Gigantes ---- Cidade Abandonada
 dos Sussurros       |                      |
     |               |                      |
 (Fronteira)   Pântano dos Esquecidos ------+
                     |
              Complexo Gênesis (subsolo)
```

O Vale é o centro e fica visível de quase todo lugar. A torre na montanha é o ponto de referência que nunca some: o jogador sempre sabe para onde ir.

| Região | Névoa | Espécies principais | O que abre o caminho |
|---|---|---|---|
| Floresta dos Sussurros | Densa, constante | Deinonychus, Compsognathus | Início |
| Vale dos Gigantes | Rasteira, só ao amanhecer | Brachiosaurus, Triceratops, Parasaurolophus, Carnotaurus | Binóculo |
| Cidade Abandonada | Em bolsões, entre prédios | T. rex, Compsognathus | Alicate de corte |
| Pântano dos Esquecidos | Baixa, esverdeada | Spinosaurus, Ankylosaurus, Quetzalcoatlus | Caderno: ler sinais na água |
| Montanhas do Silêncio | Nuvens que passam e cegam | Carnotaurus, T. rex em migração | Gancho de escalada, roupa de frio |
| Complexo Gênesis | Vapor, poeira | A Imitadora | Três cartões de acesso |

---

## 3. Dinossauros

Cada espécie tem um **sentido forte**, um **aviso** antes de atacar e um **jeito de resolver**. Sem o aviso, a morte parece injusta.

| Espécie | Dieta / perigo | Sentido forte | Aviso | Como lidar |
|---|---|---|---|---|
| **Tyrannosaurus rex** | Carnívoro, extremo | Olfato | Pássaros calam, água treme | Lama, vento a favor, lugar estreito |
| **Deinonychus** | Carnívoro, alto | Visão, em grupo | Assobios em lados opostos | Quebrar o cerco: subir, fechar porta, ficar perto de herbívoros grandes |
| **Spinosaurus** | Carnívoro, alto | Vibração na água | Bolhas, peixes fugindo | Atravessar por pedras, jogar isca longe |
| **Carnotaurus** | Carnívoro, alto | Visão de movimento | Raspa o chão | Parar, ou fazê-lo errar a curva: é rápido e vira mal |
| **Compsognathus** | Carnívoro, baixo | Curiosidade | Risadinha | Dar comida; se assustado, denuncia você |
| **Triceratops** | Herbívoro, moderado | Visão curta | Balança a cabeça, fica na frente do filhote | Recuar devagar, nunca correr. **No jogo**: uma família na Campina dos Chifres, na floresta, e outra no Vale, que só avisa |
| **Ankylosaurus** | Herbívoro, moderado | Vibração no chão | Bate a cauda | Contornar; a cauda dele abre paredes |
| **Parasaurolophus** | Herbívoro, baixo | Audição | O canto muda de tom | É o alarme do mundo: aprender os chamados |
| **Brachiosaurus** | Herbívoro, baixo | — | Passos no chão | Não ficar embaixo; abre caminho na mata |
| **Quetzalcoatlus** | Carnívoro, moderado | Visão, de cima | Fica imóvel entre os troncos; estala o bico | Não passar por baixo; árvores fechadas o atrapalham |
| **A Imitadora** | Fictícia, extremo | Audição (cega) | Uma frase que se repete igual | Silêncio e sons como isca |

**O dilema da luz:** a lanterna afasta os Deinonychus e atrai o T. rex. Toda região deve ter uma escolha assim, em que a defesa contra um animal expõe a outro.

*Os comportamentos são adaptados para o jogo e não têm intenção científica.*

### Como a IA decide
**Necessidades** (fome, sede, sono, medo, filhote, território) sobem com o tempo. A maior define o objetivo, e o que ele percebe pode interromper.

```
Rotina -> Curioso -> Alerta (aviso) -> Ataque ou Fuga -> Desiste -> Rotina
```
- **Desistir é obrigatório:** cansaço, distância do território ou presa melhor encerram a perseguição.
- **Um animal alimentado ignora o jogador.** Isso pode ser usado a seu favor.
- **Longe do jogador**, o bando vira simulação simples (posição e necessidades), sem corpo na cena.

---

## 4. Jogabilidade

**Ciclo:** observar → planejar → atravessar → descobrir → descansar e registrar.

- **Caderno de campo (o "nível" do jogador).** Observar um animal preenche a página dele. Página completa libera informação real: alcance da audição, horários, chamados. Substitui pontos de experiência.
- **Três medidores para o animal:** som, visão e cheiro. Na tela aparecem só por sinais discretos.
- **Ferramentas:** pedra, sinalizador, gravador (grava e toca sons), binóculo, isca, lama, gancho, lanterna a manivela.
- **Ferimentos com consequência:** sangramento deixa rastro de cheiro, perna machucada manca. Curar leva tempo e exige um lugar seguro.
- **Abrigos:** salvam, passam o tempo e iniciam conversas.
- **Câmera:** 3ª pessoa para explorar, 1ª para tensão. Troca com uma tecla. O Complexo é melhor em 1ª, sem obrigar.
- **Sem repetição vazia:** nada de coletar 20 galhos. Poucos itens, todos úteis.

---

## 5. Missões secundárias

Regra: cada uma tem pessoa, escolha e consequência, e acrescenta algo à história principal.

| Missão | História | O que revela ou muda |
|---|---|---|
| Enquanto Ela Come (feita) | Davi leva um animal vivo até um T. rex faminto e passa enquanto ela come | Dá para escolher quem morre: o manso que confiou ou o caçador que perseguiu |
| O Lado Dela (feita) | Religar uma cerca com o T. rex solto e trancá-lo com a sineta da comida | Ao acender as luzes, ela já estava do lado de Davi |
| Eles Ouvem o Motor (feita) | Três fusíveis, um gerador que chama os Deinonychus e uma fita para ouvir até o fim | O barulho que matou a equipe é o que deixa Davi sair vivo |
| O Ninho Vazio (feita) | Levar um ovo que esfria, de fenda em fenda, até um ninho guardado | O guardião não é predador, e o ninho estava vazio havia anos |
| No Meio Deles (feita) | Atravessar um vale de noite no meio de uma manada de Brachiosaurus, com Carnotauros nas bordas | Os animais param toda noite nas pedras onde Olga morreu. Dá para salvar o filhote ou deixá-lo para trás |
| Carga Viva (feita) | Davi dirige à noite com um filhote de T. rex no baú e a mãe no retrovisor | A Gênesis usava filhotes de isca; um motorista desistiu no meio do caminho e abriu a porta |
| Ninguém Cortou o Bolo (feita) | Uma casa com a mesa posta. A família fugiu no meio da festa | A evacuação foi avisada por telefone, por Lia |
| Não Responda (feita) | Uma transmissão pede ajuda e leva a um lugar vazio | Primeira pista da Imitadora |
| O Gigante Ferido (feita) | Brachiosaurus preso em uma estrutura; o sangue atrai predadores | Ele reaparece no Vale, com a cicatriz |
| O Ovo Perdido (feita) | Caçadores roubaram um ovo por encomenda. Devolver ao ninho | A encomenda é assinada pela Gênesis, com data deste mês |
| Água para o Filhote (feita) | Guiar um filhote com comida até um bebedouro seguro | A manada responde ao longe |
| A Promessa (feita) | Levar os pertences de Anselmo à filha, Nilda, que não quer recebê-los: ela ouviu a voz dele no portão e não respondeu | O relógio e a lamparina juntos provam que ele morreu de dia, e que a voz era a Imitadora. O apito dele espanta o Quetzalcoatlus no capítulo 5 |
| Três Torres Mudas (feita) | Religar três torres: uma sem fusível, uma com gerador barulhento, uma com o cabo solto no alto | As gravações da Lia verdadeira dizem "não vem". Abrir ou fechar a rede muda a floresta e o final Porta Aberta. Necessária para o final Coexistência |
| O Rosto na Foto (feita) | Achar os lugares das fotos de um pesquisador | A última foto mostra Lia mais velha |
| O Homem da Floresta (feita) | Um eremita que vive ao lado de um T. rex há anos | Ensina a lama; ele era guarda da Gênesis, e não abriu o portão para uma moça que tinha um irmão esperando. Quebrar o rastreador protege os dois; guardá-lo mostra o T. rex da charneca no mapa, mas a Gênesis vem buscá-los |
| Cinco lições: Nos Olhos Dele, Uma Pedra Basta, O Que Não se Mexe, Longe de Você, Saia da Frente (feitas) | Desenhos de criança em árvores, no começo da história. Um chocalho chama o animal, e o jogador pratica como escapar dele | Alguém ensinou uma criança a viver ali: os desenhos são de Iara, aos nove anos. O texto de ajuda daquele animal não aparece mais |
| Teatro de Sombras (feita) | Quatro figuras de papel, uma máquina de manivela, e a sombra de um T. rex jogada na névoa contra um Dilofossauro que perdeu o medo de lanterna | Cecília tirou oito crianças da mata enquanto os bichos olhavam a sombra. No diário, o nono nome, o dela, não tem a palavra "saiu". A figura vai para a lanterna ou fica guardando o lugar |
| Não Tire o Pé (feita) | Um campo minado: achar as minas pelo apito, não tirar o pé depois do clique, e usar as bandeiras contra o Carnotauro | A Gênesis minou para segurar os bichos e segurou gente. Inácio limpou vinte e seis minas e morreu esperando uma pedra que estava a quatro metros. Estourar todas devolve o campo à manada; deixar as bandeiras o torna uma defesa |
| O Balseiro (feita) | Atravessar o lago numa balsa puxada à mão, aos poucos, com o Espinossauro embaixo. No meio, a boia do sino | Damião fez vinte e três pessoas passarem tocando o sino, e ninguém ficou para tocar para ele. Deixar a corda no sino acalma a trilha; soltar deixa o sino em silêncio |
| Quem Responde (feita) | Três vozes pedem socorro; duas são caixas de isca, uma é gente. Perguntar o nome, usar a caixa contra o Dilofossauro, levar o ferido até a estrada | Os colegas de Rui ouviram, e acharam que era a caixa. De vigia, ele marca os caçadores no mapa; em casa, a voz dele no rádio passa a repetir |
| Os Cinco de Helena (feita) | Uma pesquisadora viveu com cinco Deinonychus. Carne na pedra, matraca, e ficar parado enquanto eles cheiram as mãos de Davi | Ela morreu de febre, e eles ainda trocam as folhas em cima dela. Deixar a matraca mantém os cinco ali; levá-la ajuda contra outros bandos, mas eles vão embora |
| Antes do Silêncio (feita) | Reconstruir a última noite da cidade por três fitas, com um lampião que protege dentro e denuncia na rua | Cinco pessoas sabiam que não seria acidente e votaram por não avisar a Gênesis. Tomé não levantou a mão, ligou e desligou. Levar a fita a ele acrescenta uma fala à transmissão final |

**Acontecimentos no mundo:** migração cruzando a estrada, caçada entre animais, tempestade que muda rotas, pedido de socorro que pode ser verdadeiro ou não.

---

## 6. A cena do Vale

> Primeira versão jogável em `jogo/scripts/vale.gd`: sem objetivo e sem cronômetro. O contraste entre terror e beleza é a identidade emocional do jogo.

Vem logo depois da pior perseguição da floresta.
1. Davi sai da mata ferido, no escuro. A música some e só resta a respiração.
2. O chão treme. O jogador espera um predador.
3. O sol nasce e a névoa se abre: são Brachiosaurus, com filhotes entre as patas.
4. Um filhote para e olha. Se o jogador ficar parado, ele chega perto; se andar, a mãe se coloca na frente.
5. Sem objetivo na tela e sem tempo. **A cena termina quando o jogador decide sair.**

A inspiração é o sentimento de encanto. Local, animais, enquadramento e desfecho são próprios.

## Cenas de referência
Imagens enviadas por Henrique, usadas como clima, não como cópia.

| Cena | Onde entra | Estado |
|---|---|---|
| Silhueta de um grande predador contra a névoa verde-azulada | Floresta dos Sussurros, o campo | Feita |
| Pterossauro imóvel entre troncos mortos e samambaias | Charco da floresta | Feita |
| Brachiosaurus num rio, nascer do sol dourado, montanhas com pinheiros | Vale dos Gigantes, a cena acima | Feita |
| Mirante na beira do penhasco, cachoeira, rio e manadas lá embaixo | Chegada ao Vale, primeira vista do mapa | Feita |

## 7. Violência
O sangue informa: rastro indica direção, carcaça indica território, roupa manchada atrai predador. Ataques são rápidos e pesados, sem câmera lenta sobre o sofrimento. Opções: reduzir sangue, avisos de conteúdo, reduzir sustos.

## 8. Som
O som é metade do jogo. Áudio 3D com cada espécie reconhecível de ouvido. **O silêncio é um aviso:** quando os insetos param, há um predador perto. Música quase só em abrigos e no Vale.

---

## 9. Demo: "A Floresta e o Vale" (20 a 30 min)

| Min | Trecho | Testa |
|---|---|---|
| 0–4 | Mata com névoa, rádio, tutorial | Movimento, câmeras, atmosfera |
| 4–10 | Compsognathus roubam comida; rastros de Deinonychus | Som e distração |
| 10–18 | Posto científico: achar o cartão, religar a luz, sair | Suspense em ambiente fechado |
| 18–22 | Deinonychus cercam na volta | IA em grupo |
| 22–28 | O Vale ao amanhecer, Brachiosaurus | Emoção |

- **Espécies:** Compsognathus, Deinonychus, Brachiosaurus.
- **Secundárias:** *Ninguém Cortou o Bolo* e *Não Responda*, em versão curta.
- **Pronta quando:** pessoas de fora terminam sem ajuda, conseguem explicar por que morreram e param para olhar no Vale.

**Fora da demo:** escalada livre, natação, fabricação, clima completo, as outras regiões.

## 9.1 Cinco cenas para gravar
Cada uma acontece uma vez por jogo e ninguém perde o controle. Servem ao jogador primeiro; o vídeo é consequência.

| Cena | Onde acontece | Como provocar | O que mostrar no vídeo |
|---|---|---|---|
| O T. rex na névoa | Trilha do posto, no primeiro encontro com o T. rex | Seguir a trilha com a lanterna acesa | Começar no som dos passos; cortar quando ele vira a cabeça |
| O raptor na janela | Vila, casa da festa (*Ninguém Cortou o Bolo*) | Ler o cartão de aniversário | Deixar o papel na tela 3 s sem comentar a janela |
| O vale dos gigantes | Mirante do Vale, ao amanhecer | Chegar à beira do mirante | Plano aberto, só com a música |
| O abrigo não é seguro | Cabana de Joaquim (*A Casa Que Ele Ronda*) | Terminar a primeira conversa e ficar lá dentro | Agachado, luz apagada, ele na porta |
| O apagão | Complexo Gênesis, com o segundo cartão na mão | Pegar dois dos três cartões | Os três clarões e a voz atrás dele |

Formato curto (15 a 30 s, em pé): gancho nos primeiros 2 s, uma cena por vídeo, sem logotipo antes do susto. A tecla F9 esconde setas, legendas e itens; aperte de novo para voltar.

## 10. Riscos
- **Tamanho.** Campanha de 12 a 18 h em mundo aberto é trabalho de estúdio. A demo decide se vale expandir, e uma versão menor (3 regiões, 4 a 6 h) já conta a história inteira.
- **Realismo.** O estilo recomendado é realismo estilizado: formas simples, luz e névoa fortes. Combina com o tom e cabe numa equipe pequena.
- **Nome.** Já existe um jogo chamado *The Silent Age* (House on Fire, aventura). *The Lost Wild* também é um jogo de dinossauros. Alternativas da lista: **Primal Silence**, **Beneath the Mist**, **Where Giants Roam**. Pesquisar em lojas e registro de marca antes de decidir.
