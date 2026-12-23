# The Silent Age (nome provisório)

Aventura de sobrevivência com dinossauros que você não pode matar. Unity + Blender.

- [Documento de design](docs/GDD.md)
- [Prompts de desenvolvimento, por etapa](docs/PROMPTS.md)

## Abrir o projeto
Unity Hub > Add > Add project from disk > esta pasta, com Unity 6. As cenas se montam sozinhas na primeira vez e a área de teste fica aberta; aperte Play. Se não montar, use os menus **Silent Age** e **Ninhada**.

## Etapa 1: jogador e câmeras
Cena `Assets/SilentAge/Scenes/AreaDeTeste.unity`.

**Controles:** WASD, Shift correr, Ctrl/C agachar, Espaço pular, **V troca a câmera**, F1 depuração, Esc pausa.

**O que testar**
- Trocar de câmera correndo, no corredor estreito e encostado nas paredes.
- Postes à esquerda: acendem quando ouvem você a 2, 5, 10 e 15 m.
- Pisos à direita: folhas e metal fazem mais barulho, lama faz menos.
- Caixas de pulo, túnel (só agachado), escada, queda e rampa.

Os valores ficam no objeto **Davi** > Personagem > Config, e a câmera no objeto **Camera**.

As regras de movimento têm testes que rodam sem a Unity: `dotnet run --project Tools/testes`

## Protótipo "Ninhada"
Fase curta em primeira pessoa, base do Complexo Gênesis. Ache o fusível, ligue o gerador e volte ao elevador. A criatura é cega e caça pelo som.

Cena `Assets/Ninhada/Scenes/Ninhada.unity`.

**Controles:** WASD, Shift correr, Ctrl/C agachar, F lanterna, R (segurar) manivela, E usar, Esc pausa.

## Estado
O código compila contra as bibliotecas da Unity 2021 e o mapa do Ninhada foi verificado por script. O projeto ainda não foi aberto no editor da Unity.

`Tools/` tem os scripts que geram modelos (Blender), texturas e sons. Os arquivos editáveis estão em `Tools/blend/`.
