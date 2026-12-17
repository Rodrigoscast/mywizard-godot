# MyWizard — magias e progressão

O jogador começa uma partida nova apenas com **Bola de fogo**. Cada vitória é
salva em `user://mywizard_progress.cfg`; a fase seguinte carrega automaticamente
as magias liberadas até então. O progresso anterior também é recuperado ao usar
**Continuar**. Repetir uma fase já vencida não concede uma segunda recompensa.

| Magia | Liberada após | Mana | Recarga | Efeito |
|---|---:|---:|---:|---|
| Bola de fogo | Início | 2 | 0,34 s | Projétil básico, 1 dano. |
| Nova gélida | Fase 1 | 4 | 5 s | 2 danos em raio de 90 px; reduz velocidade por 2,5 s. |
| Lança arcana | Fase 3 | 3 | 1,3 s | Projétil perfurante, 3 danos, até 3 alvos. |
| Círculo de chamas | Fase 5 | 5 | 7 s | Dano em raio de 65 px a cada 0,95 s, durante 4,8 s. |
| Raio em cadeia | Fase 7 | 6 | 8 s | 3 danos no primeiro alvo; salta para outros 3 alvos por 2 danos. |
| Meteoro arcano | Fase 9 | 8 | 11 s | Aviso de 0,8 s; 5 danos em raio de 108 px. |

Cada poder tem recarga independente. A mana é limitada a **10 pontos** e
regenera a **1,2 ponto por segundo**. Uma magia bloqueada, sem mana suficiente
ou ainda recarregando não é lançada.

**Controles:** `1`–`6` escolhem uma das magias (os espaços bloqueados são
mostrados na barra inferior). Clique esquerdo lança o poder selecionado em
direção ao cursor; `Espaço` o lança na direção atual do mago. O cursor define o
destino de círculos de chamas e meteoros, com alcance limitado. O jogador pode
segurar o botão para lançar novamente após cada recarga.

**Poções:** `E` abre o baú próximo. Na fase 1, o baú contém cura; a partir da
fase 2, o segundo baú contém mana e alguns baús adicionais também. Os baús
azulados são de mana. `Q` usa uma poção vermelha para curar até 2 pontos de
vida; `F` usa uma poção azul que restaura **6 pontos de mana**. O item não é
consumido se o atributo correspondente já estiver cheio. A HUD exibe ambos os
estoques, anima a coleta/uso e mostra os tempos de recarga.

**Balanceamento:** os atributos base de cada espécie permanecem fixos; a
quantidade e composição das ondas aumentam nas fases 6–10, levando em conta
as magias em área que se tornam disponíveis. As fases 5, 8 e 10 conservam os
chefes, incluindo três minotauros na fase final.

**Recursos:** sprites em `assets/spells/`, novos efeitos em `assets/audio/sfx/`
extraídos de `source_assets/music/` e ícones de poção em `assets/ui/`.
Reproduza os recursos com `python tools/extract_audio_assets.py` e
`python tools/create_potion_icon.py`.

**Testes:** `tools/magic_smoke.gd` verifica desbloqueio, custo e recarga;
`tools/magic_effect_smoke.gd` verifica dano, efeitos contínuos, encadeamento,
projétil e ciclo de coleta/uso de mana. Os testes de campanha existentes
continuam cobrindo as dez fases.
