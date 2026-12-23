# The Silent Age (nome provisório)

Aventura de sobrevivência com dinossauros que você não pode matar. Godot 4 + Blender.

- [Documento de design](docs/GDD.md)
- [Prompts de desenvolvimento, por etapa](docs/PROMPTS.md)

## O que já dá para jogar
**Noite na Floresta dos Sussurros** (3 a 5 min): siga a trilha até a torre de luz vermelha. Os predadores atacam, e você não pode matá-los:

| Animal | Regra |
|---|---|
| Deinonychus (trio) | Atacam pelas costas. Pare e encare; a lanterna os afasta. Correr piora |
| T. rex | Percebe movimento, barulho, luz e sangue. Apague a lanterna, agache no capim, espere. Se rugir, corra para as árvores |
| Quetzalcoatlus | Estala o bico antes de bicar. Abaixe-se ou espere |

Três ferimentos matam (o T. rex mata com um) e você volta ao último ponto seguro. Ferimentos saram devagar, ou na hora com um curativo.

| Ferramenta | Deinonychus | T. rex |
|---|---|---|
| Pedra | Acertar faz recuar | Vai ver onde ela caiu |
| Sinalizador | Não chegam perto do fogo | É atraído, até no meio da perseguição |
| Gravador | Cercam o aparelho; fogem do rugido do T. rex | Vai investigar |

**Amanhecer no Vale dos Gigantes**: chega-se a ele pelo fim da floresta, ou com F2. Não há objetivo nem perigo. Pare no mirante, desça até o rio e fique imóvel perto do filhote.

| Tecla | Ação |
|---|---|
| WASD, Shift, Ctrl/C, Espaço | Andar, correr, agachar, pular |
| V | Trocar entre 1ª e 3ª pessoa |
| F | Lanterna. Gasta bateria: segure **T** para dar corda (faz barulho) |
| E | Pegar |
| 1 a 4 ou roda do mouse | Escolher: pedra, sinalizador, gravador, curativo |
| Botão esquerdo | Usar. Pedra e sinalizador: segure para mirar, solte para jogar. Curativo: segure parado |
| Botão direito | Binóculo |
| G | Gravar a voz do animal que acabou de chamar |
| Tab | Caderno de campo |
| F1 | Depuração: números, alcance do som, visão e estado dos predadores |
| F2 | Trocar entre a floresta, o Vale e a área de teste |
| F3 | Qualidade: baixa, média, alta |
| Esc | Pausa (R recomeça, Q sai) |

## Pastas
- `jogo/`: projeto da Godot 4.4. Abra `jogo/project.godot`.
- `jogo/dados/`: sentidos, velocidade e dano de cada predador. Dá para ajustar a dificuldade sem mexer no código.
- `Tools/`: scripts que geram modelos (Blender), texturas e sons. Editáveis em `Tools/blend/`.

## Testes
```bash
godot --headless --path jogo res://testes/testes.tscn -- regras
```
Troque `regras` por `area` (movimento e câmera na física real), `campo` (jogador cuidadoso), `campo correndo` (imprudente), `predador` (a regra de cada animal), `ferramentas` (cada ferramenta e cinco saídas para o bando), `vida` (T. rex sozinho por 10 min), `vale` (filhote se aproxima) ou `vale mexendo` (a mãe intervém). O fluxo do jogo inteiro, com pausa e final, está em `res://testes/fluxo.tscn`.

## Gerar o executável
```bash
godot --headless --path jogo --export-release Windows ../builds/TheSilentAge.exe
```

O protótipo antigo em Unity está no histórico, no commit `0cac12a`.
