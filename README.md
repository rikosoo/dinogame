# The Silent Age (nome provisório)

Aventura de sobrevivência com dinossauros que você não pode matar. Godot 4 + Blender.

- [Documento de design](docs/GDD.md)
- [Prompts de desenvolvimento, por etapa](docs/PROMPTS.md)

## O que já dá para jogar
**Noite na Floresta dos Sussurros** (3 a 5 min): siga a trilha até a torre de luz vermelha. Os animais escutam você, mas ainda não atacam.

**Amanhecer no Vale dos Gigantes**: chega-se a ele pelo fim da floresta, ou com F2. Não há objetivo nem perigo. Pare no mirante, desça até o rio e fique imóvel perto do filhote.

| Tecla | Ação |
|---|---|
| WASD, Shift, Ctrl/C, Espaço | Andar, correr, agachar, pular |
| V | Trocar entre 1ª e 3ª pessoa |
| F | Lanterna |
| F1 | Depuração: números e alcance do som |
| F2 | Trocar entre a floresta, o Vale e a área de teste |
| F3 | Qualidade: baixa, média, alta |
| Esc | Pausa (R recomeça, Q sai) |

## Pastas
- `jogo/`: projeto da Godot 4.4. Abra `jogo/project.godot`.
- `Tools/`: scripts que geram modelos (Blender), texturas e sons. Editáveis em `Tools/blend/`.

## Testes
```bash
godot --headless --path jogo res://testes/testes.tscn -- regras
```
Troque `regras` por `area` (movimento e câmera na física real), `campo` (percorre a floresta em silêncio) `campo correndo`, `vale` (filhote se aproxima) ou `vale mexendo` (a mãe intervém). O fluxo do jogo inteiro, com pausa e final, está em `res://testes/fluxo.tscn`.

## Gerar o executável
```bash
godot --headless --path jogo --export-release Windows ../builds/TheSilentAge.exe
```

O protótipo antigo em Unity está no histórico, no commit `0cac12a`.
