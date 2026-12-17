# MyWizard — primeiro protótipo jogável (fase 1)

## Experiência

- Dungeon em pixel art, uma sala fechada com obstáculos e três slimes verdes.
- Mago caminha com WASD/setas, mira com o mouse e lança bolas de fogo por clique esquerdo (ou Espaço na direção que estiver olhando).
- Slimes perseguem o mago, causam dano por contato e morrem após três acertos.
- O mago tem cinco pontos de vida e pode reiniciar com R ao morrer.
- Baú interativo com E concede uma poção. Q consome uma poção e recupera dois pontos de vida.
- Derrotar todos os slimes conclui a sala e concede uma moeda simbólica. R permite repetir a fase.

## Implementação

1. Criar `project.godot`, uma cena principal e cenário desenhado com o atlas Kenney 16x16 e paredes com colisão.
2. Criar cenas e animações direcionais do mago e dos slimes usando os PNGs já organizados.
3. Criar projétil de fogo 8 direções, colisão e efeito de impacto.
4. Adicionar dano, vida, IA de perseguição, baú e HUD com instruções e conclusão da fase.
5. Conferir caminhos para os recursos e executar validação no Godot 4, quando o binário estiver disponível.

## Escopo posterior

Portas que carregam a próxima sala, outras magias, novos inimigos, geração de dungeon, inventário completo e evolução de personagens.
