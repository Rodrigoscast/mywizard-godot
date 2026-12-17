<div align="center">

# 🧙 MyWizard

### Uma aventura de ação e magia em pixel art

Explore masmorras, sobreviva a dez fases e descubra novos feitiços neste jogo
top-down feito com **Godot 4**.

<p>
  <img alt="Godot Engine" src="https://img.shields.io/badge/Godot-4.7-478CBF?logo=godot-engine&logoColor=white">
  <img alt="Linguagem GDScript" src="https://img.shields.io/badge/Linguagem-GDScript-355570">
  <img alt="Gênero" src="https://img.shields.io/badge/Gênero-Action%20RPG-8B5CF6">
  <img alt="Plataforma" src="https://img.shields.io/badge/Plataforma-Windows%20%7C%20Godot-22C55E">
</p>

[▶ Jogar MyWizard no navegador](https://rodrigoscast.github.io/mywizard-godot/)

[Visão geral](#-sobre-o-jogo) · [Como jogar](#-como-jogar) ·
[Executar](#-como-executar) · [Tecnologias](#-tecnologias-e-projeto) ·
[Créditos](#-créditos-e-licenças)

</div>

---

<div align="center">
  <img src="docs/fase-01-preview.png" alt="Mago explorando a primeira masmorra, enfrentando slimes e procurando um baú" width="800">
  <br>
  <em>Uma das salas da campanha: derrote as criaturas e encontre o baú.</em>
</div>

## ✨ Sobre o jogo

MyWizard é um jogo de ação em visão superior sobre um mago que atravessa uma
campanha de **dez salas**. Enfrente ondas de criaturas, desvie dos ataques dos
chefes e abra baús para continuar avançando. O combate combina mira livre,
movimentação ágil e feitiços com efeitos e tempos de recarga diferentes.

### O que você vai encontrar

- **Dez fases** com ondas e combinações de inimigos que evoluem ao longo da campanha.
- **Seis magias** desbloqueáveis, de projéteis precisos a ataques em área.
- **Chefes nas fases 5, 8 e 10**, com ataques telegrafados para dar tempo de reagir.
- **Baús, poções e moedas**; poções não usadas acompanham o mago entre as fases.
- **Progresso salvo localmente**, com opção para continuar a campanha.
- **Trilha sonora e efeitos** para menu, exploração, combate, criaturas e feitiços.
- **Visual pixel art** com sprites animados, interface e efeitos desenhados para o jogo.

## 🎮 Como jogar

### Controles

| Teclas | Ação |
|---|---|
| `WASD` ou `↑ ↓ ← →` | Mover o mago |
| Mouse esquerdo | Conjurar mirando na posição do cursor |
| `Espaço` | Conjurar na direção em que o mago está olhando |
| `1` a `6` | Selecionar uma magia desbloqueada |
| `E` | Abrir um baú próximo |
| `Q` | Usar uma poção de vida |
| `F` | Usar uma poção de mana |
| `R` | Reiniciar a fase |
| `Enter` ou `N` | Avançar após vencer |
| `Esc` | Voltar ao menu |

### Grimório

O mago começa com **5 pontos de vida** e **10 de mana**. A mana regenera
automaticamente; cada feitiço consome uma quantidade diferente e tem sua própria
recarga. Encontre o ritmo certo entre lançar magias e se reposicionar.

| Magia | Desbloqueio | Custo de mana | Recarga | Especialidade |
|---|---:|---:|---:|---|
| Bola de fogo | Início | 2 | 0,34 s | Projétil rápido |
| Nova gélida | Fase 1 | 4 | 5 s | Dano em área e lentidão |
| Lança arcana | Fase 3 | 3 | 1,3 s | Dano alto e perfuração |
| Círculo de chamas | Fase 5 | 5 | 7 s | Área de fogo persistente |
| Raio em cadeia | Fase 7 | 6 | 8 s | Atinge vários inimigos |
| Meteoro arcano | Fase 9 | 8 | 11 s | Grande explosão |

Concluir uma fase desbloqueia a recompensa correspondente. A barra de feitiços
mostra a seleção atual, o custo, as magias liberadas e o tempo restante da
recarga.

### Campanha

Cada fase combina inimigos com características próprias; a dificuldade aumenta
com a quantidade e a composição das ondas. Os chefes aparecem nas fases **5, 8
e 10**. Ao vencer, moedas são concedidas uma única vez por fase, e o progresso
é salvo para que você possa continuar depois. Baús oferecem poções de vida ou
mana, e os itens não usados permanecem no inventário entre as fases.

## 🕹️ Jogue no navegador

**[▶ Abrir MyWizard no GitHub Pages](https://rodrigoscast.github.io/mywizard-godot/)**

O jogo roda no navegador com WebAssembly e WebGL 2. A primeira abertura baixa
os arquivos do jogo, então pode levar alguns instantes; use um navegador
atualizado e os controles de teclado e mouse descritos acima.

## 🚀 Como executar

1. Instale o **Godot 4**. O projeto foi configurado e validado com Godot 4.7.
2. Abra `project.godot` no Godot e aguarde a importação dos recursos.
3. Pressione **F6** para executar a cena atual ou **F5** para iniciar pelo menu.

O jogo salva o progresso em `user://mywizard_progress.cfg`, no diretório de
dados do usuário do Godot.

### Executar os testes de fumaça

Com o executável do Godot disponível no `PATH`, rode os testes a partir da raiz
do projeto:

```powershell
godot --headless --path . --script res://tools/magic_smoke.gd
godot --headless --path . --script res://tools/campaign_runtime_smoke.gd
godot --headless --path . --script res://tools/audio_smoke.gd
```

Os testes adicionais estão na pasta [`tools/`](tools/).

## 🧩 Tecnologias e projeto

- **Godot 4.7** — engine e cenas do jogo.
- **GDScript** — gameplay, inimigos, magias, interface, áudio e salvamento.
- **Pixel art 2D** — spritesheets, tilesets, animações e efeitos.

```text
MyWizard/
├── assets/       # Sprites, tiles, áudio e interface
├── docs/         # Design, sistema de magias e licenças de assets
├── scenes/       # Menu, personagem, inimigos e dez fases
├── scripts/      # Gameplay, progressão, HUD e áudio
├── tools/        # Testes de fumaça e utilitários
└── project.godot
```

Documentação relacionada:

- [Sistema de magias e progressão](docs/MAGIC_SYSTEM.md)
- [Design da campanha](docs/CAMPAIGN_DESIGN.md)
- [Catálogo visual de assets](docs/ASSET_CATALOG.md)
- [Plano de gameplay](docs/GAMEPLAY_PLAN.md)

A cada atualização enviada para `main`, o GitHub Actions exporta a versão Web e
publica o build no GitHub Pages. Os arquivos gerados em `dist_web/` são
temporários e ficam fora do controle de versão.

## 🎨 Créditos e licenças

O projeto reúne recursos de terceiros com licenças próprias. Os termos e
atribuições estão documentados em [`docs/licenses/`](docs/licenses/). Em
particular, a música de **JP Soundworks** requer atribuição:
“Music by JP Soundworks — https://www.youtube.com/c/JPSoundworks/”.

Os pacotes ZIP originais não fazem parte do projeto publicado. Os recursos
incluídos em `assets/` são os utilizados pelo jogo; consulte as licenças antes
de reutilizá-los fora dele. A autorização para incluir publicamente os efeitos
selecionados de `RPG_Essentials_Free.zip` foi confirmada pelo responsável pelo
projeto; o pacote original não é redistribuído.

**Código do projeto:** este repositório não declara uma licença de software.
Sua publicação pública não concede, por si só, permissão para reutilizar ou
redistribuir o código.

---

<div align="center">
  Feito com ✨ e magia no Godot
</div>
