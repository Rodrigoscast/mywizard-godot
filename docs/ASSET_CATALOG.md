# Catálogo de assets — MyWizard

Seleção inicial para dungeon *top-down* em Godot 4. As imagens foram copiadas sem alterações; os ZIPs completos permanecem em `source_assets/`. Todos os caminhos neste documento são relativos à raiz do projeto.

| Grupo | Local | Conteúdo | Situação |
|---|---|---|---|
| Protagonista | `assets/characters/mage/sheets/` | 20 faixas: `idle`, `walk`, `attack`, `hurt`, `death` × 4 direções | Completo para o protótipo |
| Slime | `assets/enemies/slime_green/sheets/` | 20 faixas: `idle`, `move`, `attack`, `hurt`, `death` × 4 direções | Completo |
| Goblin | `assets/enemies/goblin/sheets/` | Mesmas 20 faixas do slime | Completo |
| Abóbora | `assets/enemies/jack_o_lantern/sheets/` | Ataque virado para baixo, 10 quadros | **Incompleto**, reservar para expansão |
| Inimigos estáticos | `assets/enemies/placeholders_static/` | Demon, ghost, spider da Kenney (16×16) | Apenas placeholders, sem animação |
| Minotauro | `assets/bosses/minotaur/` | `idle_right`, 12 quadros de **192×192** | **Incompleto**, outra escala; futuro chefe |
| Dungeon | `assets/environment/dungeon/tileset/` | Atlas compacto **192×176**, atlas espaçado **203×186** e 132 tiles individuais 16×16 | Pronto para iniciar TileSet |
| Objetos da dungeon | `assets/environment/dungeon/props/` | Seleção de baús (4), portas (3), tochas (2) e armadilha (1) | Gráficos individuais estáticos |
| Magias | `assets/spells/{fire,ice,lightning,arcane}/` | **24 spritesheets** (20 efeitos + 4 versões de projéteis em 8 direções) | Prontas para animação |
| Magia de fogo extra | `assets/spells/fire/alternatives/` | Projétil e impacto do mesmo pacote do mago | Alternativas visuais |
| Itens | `assets/items/icons/` | 7 ícones 32×32: pergaminho de fogo, livro, chave, anel, moeda, elmo e escudo | Prontos para inventário/baús |
| Drops | `assets/items/pickups/` | 3 animações: moeda, coração e chave | Prontos para animação |
| HUD | `assets/ui/hud/` | 7 ícones 32×32: vida, mana e moeda | Prontos para interface |
| HUD Larchrow | `assets/ui/larchrow/` | Corações, orbe de mana, cura, moeda, slot, painéis e barras 16×16 / 9-slice | **Usados na interface da fase 1** |

## Tiles úteis identificados (Kenney)

O atlas `atlas_packed.png` tem **12 colunas × 11 linhas**, com índice começando em 0. Os nomes originais `tile_####.png` representam os IDs numéricos. Use o [índice visual numerado](dungeon-tile-index.png) para selecionar peças e desenhar as salas.

| Elemento | IDs | Diretório de acesso rápido |
|---|---|---|
| Baús e variações visuais | `0089–0092` | `props/chests/` |
| Portas | `0045–0047` | `props/doors/` |
| Tochas | `0029`, `0032` | `props/torches/` |
| Armadilha | `0041` | `props/traps/` |
| Possíveis inimigos temporários | `0110`, `0121`, `0122` | `assets/enemies/placeholders_static/` |

As peças em `props/` também existem no tileset principal; os atalhos foram duplicados para encontrá-las facilmente. **O baú da fase 1 já abre com E quando o personagem se aproxima e fornece uma poção.** Portas e outros baús ainda não possuem comportamento interativo.

## Animações e tamanhos

O catálogo `assets/animation_manifest.json` descreve **60 animações** dos três personagens principais. Cada uma é uma faixa horizontal com quadros de **32×32**:

| Movimento | Quadros | Velocidade sugerida | Loop |
|---|---:|---:|---|
| Parado (`idle`) | 4 | 6,25 FPS | Sim |
| Caminhar (`walk` ou `move`) | 6 | 10 FPS | Sim |
| Atacar (`attack`) | 5 | ~11,11 FPS | Não |
| Sofrer dano (`hurt`) | 3 | 10 FPS (mago) / ~11,11 FPS (inimigos) | Não |
| Morrer (`death`) | 5 | ~7,69 FPS (mago) / ~8,33 FPS (inimigos) | Não |

Os 20 efeitos de magia têm **8 quadros de preparação**, **8 de projétil**, **10 de impacto**, **12 de aura** e **8 de dissipação** conforme a categoria. As linhas e os quadros exatos ficam em `assets/spells/manifest.json`. As versões de projétil em oito direções usam **8 linhas × 8 colunas**, com a ordem das linhas definida no próprio manifesto.

## Ideias para os primeiros itens e feitiços

- `fire_scroll.png`: pergaminho para desbloquear bola de fogo; `spellbook.png`: grimório ou menu de habilidades.
- `iron_key.png`: chave para portas ou baús trancados; `ancient_coin.png` e pickup de moeda: recompensa.
- Fireball / Fire Burst; Ice Shard / Ice Shatter; Spark Orb / Lightning Strike; Arcane Missile / Void Collapse: quatro pares simples de projétil e impacto.
- Flame Pillar, Frost Nova, Storm Ring e Rune Ring: magias de área para salas com múltiplos inimigos.

Esses são **usos sugeridos para o design**, sem comportamentos implementados ainda.

## O que ainda falta

Ainda não há áudio, música, fontes, menus completos, cenas Godot, definição de colisão, IA, inventário, geração/ligação de salas ou scripts. O minotauro e a abóbora têm apenas animações isoladas; para combates completos precisarão de mais animações ou adaptações. A seleção do tileset é suficiente para ambientes básicos, mas alguns objetos são tiles estáticos.

## Licenças

- Kenney, **Tiny Dungeon 1.0**: CC0, crédito opcional; detalhes em `docs/licenses/Kenney-TinyDungeon-LICENSE.txt`.
- RetroLabStudioCo, **RPG Pixel Art Sampler Free v4.1**: uso pessoal/comercial permitido; não redistribuir como pack; `docs/licenses/RetroLabStudioCo-LICENSE.txt`.
- Mira Forge, **Free Pixel Spell Effects v1.0.2**: uso pessoal/comercial permitido; não redistribuir como pack; `docs/licenses/MiraForge-LICENSE.txt`.
- Larchrow, **16x16 HUD & UI Icons**: uso em jogos permitido, crédito opcional; não redistribuir os assets como pacote; `docs/licenses/Larchrow-LICENSE.txt`.

Consulte os textos completos antes de distribuir o projeto. Os ZIPs estão excluídos do controle de versão pela `.gitignore`.
