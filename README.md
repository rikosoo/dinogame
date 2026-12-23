# The Silent Age (nome provisório)

Aventura de sobrevivência com dinossauros que você não pode matar. Unity + Blender.

- [Documento de design](docs/GDD.md)
- [Prompts de desenvolvimento, por etapa](docs/PROMPTS.md)

## O que já existe: protótipo "Ninhada"
Fase curta em primeira pessoa, base do Complexo Gênesis. Ache o fusível, ligue o gerador e volte ao elevador. A criatura é cega e caça pelo som.

**Abrir:** Unity Hub > Add > Add project from disk > esta pasta, com Unity 6. A cena se monta sozinha na primeira vez; depois, Play. Se não montar, use o menu **Ninhada > Montar cena**.

**Controles:** WASD, Shift correr, Ctrl/C agachar, F lanterna, R (segurar) manivela, E usar, Esc pausa.

**Estado:** o código compila contra as bibliotecas da Unity 2021 e o mapa foi verificado por script. Ainda não foi aberto no editor da Unity.

`Tools/` tem os scripts que geram modelos (Blender), texturas e sons. Os arquivos editáveis estão em `Tools/blend/`.
