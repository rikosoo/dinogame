# Prompts de desenvolvimento

Um prompt único para o jogo inteiro gera muita coisa pela metade. Use o **prompt mestre** uma vez por conversa e depois **uma etapa por vez**, passando para a próxima só quando a atual estiver jogável.

## Prompt mestre

```text
Você é o desenvolvedor principal de um jogo 3D single-player original em Godot 4 (GDScript), com
modelos feitos no Blender. Nome provisório: The Silent Age. Leia docs/GDD.md antes de começar;
ele é a fonte da verdade.

O JOGO
Aventura de sobrevivência em mundo semiaberto, em 1ª e 3ª pessoa. Davi, técnico de rádio,
procura a irmã Lia em uma região tomada por dinossauros após o colapso da organização Gênesis,
há 22 anos. Tom sombrio e melancólico, com momentos de beleza. Público maduro.

REGRAS QUE NUNCA MUDAM
1. O jogador não pode matar dinossauros. Não crie armas letais, barra de vida de animal nem
   recompensa por morte.
2. Dinossauros são animais: agem por fome, medo, território e filhotes. Todo ataque é
   precedido por um aviso que o jogador pode perceber.
3. Toda perseguição pode terminar com o animal desistindo.
4. Todo encontro tem pelo menos duas soluções entre furtividade, distração, fuga e conhecimento.
5. Interface mínima.
6. Nada copiado de outros jogos: personagens, mapas, cenas e interface são originais.

ARTE
Realismo estilizado: formas simples, luz e névoa fortes, cores dessaturadas. Sangue informa
(rastros, território) e nunca é enfeite.

TÉCNICA
- Sistemas independentes que conversam por eventos: jogador, câmera, percepção, IA, clima,
  missões, diálogo, inventário, salvamento, áudio, interface.
- Dados de espécies, itens e missões em arquivos Resource, fora do código.
- Meta: 60 quadros por segundo em PC intermediário.

COMO TRABALHAR
- Faça só a etapa pedida, até ficar jogável. Não deixe funções vazias nem "fazer depois".
- Se faltar uma decisão, escolha a opção mais simples que respeite as regras e avise.
- Ao terminar, diga o que foi feito, o que foi testado, o que não foi e como eu testo.
```

## Etapas da demo

**1. Jogador e câmeras** (feita)
```text
Crie o controle do jogador: andar, correr, agachar, saltar, com fôlego. Alternância entre 1ª e
3ª pessoa na tecla V, sem cortar o movimento e sem a câmera atravessar paredes. Cada ação emite
som com um alcance em metros. Monte uma área de teste.
Pronto quando: as duas câmeras são confortáveis e o alcance do som aparece no modo de depuração.
```
**2. Floresta e névoa** (primeira versão feita: noite, névoa e vultos; falta o amanhecer)
```text
Crie a Floresta dos Sussurros da demo, cerca de 300 x 300 m: terreno, árvores, samambaias, trilha
principal legível e dois desvios. Névoa que varia em densidade e se move em bancos. A névoa
reduz a visão dos animais tanto quanto a do jogador. Ciclo do escuro ao amanhecer.
Pronto quando: dá para se orientar sem mapa e a floresta mantém a meta de desempenho.
```
**3. Percepção e IA base** (feita para os predadores; faltam as necessidades: fome, sede, sono)
```text
Crie a base de IA de todas as espécies: sentidos (visão, audição, olfato com vento), necessidades
(fome, sede, sono, medo, filhote, território) e os estados Rotina, Curioso, Alerta, Ataque, Fuga
e Desiste. Cada espécie é um arquivo de dados. Inclua visualização de sentidos e estado.
Pronto quando: um animal de teste vive sozinho por 10 minutos sem travar e desiste de perseguir.
```
**4. As três espécies** (Deinonychus e Brachiosaurus feitos; falta o Compsognathus)
```text
Modele e anime no Blender: Compsognathus, Deinonychus e Brachiosaurus (parado, andar, correr,
comer, alerta e uma ação própria). Compsognathus rouba comida e denuncia. Deinonychus caça em
trio: um aparece, dois flanqueiam, e recuam diante de altura, porta fechada ou herbívoro grande.
Brachiosaurus anda em manada com filhotes.
Pronto quando: cada espécie é reconhecível só pela silhueta e só pelo som.
```
**5. Ferramentas, ferimentos e caderno** (feita)
```text
Crie pedra, sinalizador, binóculo, lanterna a manivela e gravador. Inventário pequeno.
Sangramento que deixa rastro de cheiro e curativo que leva tempo. Caderno de campo que se
preenche observando animais e revela informação útil.
Pronto quando: o encontro com os Deinonychus tem três soluções diferentes.
```
**6. Posto científico e missões** (uma sala feita: gerador e Imitadora; faltam missões, gravações, salvamento e o resto do posto)
```text
Crie o posto científico abandonado, com os objetos que já existem em jogo/modelos (gerador, portas, mesas, armários). Sistema de missões e gravações de áudio com legenda. Inclua a missão
principal e versões curtas de "O Último Aniversário" e "Vozes na Frequência". Salvamento nos
abrigos.
Pronto quando: dá para fechar o jogo no meio, voltar e terminar.
```
**7. O Vale** (primeira versão feita)
```text
Crie a cena do Vale descrita na seção 6 do GDD: silêncio, tremor, névoa abrindo ao nascer do sol,
manada com filhotes. O filhote se aproxima se o jogador ficar parado. O jogador mantém o
controle e a cena só termina quando ele sai.
Pronto quando: quem joga para e olha sem que ninguém peça.
```
**8. Acabamento**
```text
Jogue a demo do início ao fim. Corrija travamentos, mortes sem aviso, trechos em que o jogador se
perde e quedas de desempenho. Menu, opções de som e sensibilidade, opção de menos sangue. Gere
a versão para Windows.
```

## Prompt para imagens de conceito
```text
Vale enorme ao nascer do sol, névoa rasteira dourada, manada de Brachiosaurus com filhotes
atravessando em silêncio, uma pessoa pequena de costas com mochila e roupa manchada de lama em
primeiro plano, torre de rádio enferrujada distante na montanha, tom melancólico, cores
dessaturadas, cinematográfico, formato 16:9, sem texto
```
