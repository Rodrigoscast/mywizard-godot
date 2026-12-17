# MyWizard — campanha das dez salas

O jogador percorre dez salas consecutivas no Godot 4. A sala possui um mapa maior que o protótipo, câmera seguindo o mago, baús posicionados fora das paredes, ondas de inimigos, HUD com fase/onda, música de combate e persistência da maior fase concluída. Após vencer, `Enter`/`N` avança; `Esc` volta ao menu; `Continuar` carrega a próxima fase ainda não vencida.

Cada espécie tem vida, velocidade, dano, alcance e ritmo fixos, independentemente da fase. A dificuldade aumenta por composição e quantidade de inimigos e por reforços em novas ondas. Tipos: slime (corpo a corpo básico), goblin (caçador solitário), aranha (horda), fantasma (magia à distância), abóbora (artilharia à distância), demônio (caçador pesado), minotauro (chefe com investida). Minotauros entram nas fases 5, 8 e 10, com até três na última. Inimigos e projéteis respeitam paredes; hordas se agrupam ao perseguir.

Cada fase gera 1 a 3 baús com poções e recompensa de moedas ao derrotar a última onda. As moedas de cada fase são concedidas apenas uma vez e acumuladas no progresso salvo. Efeitos distintos por espécie (ataque, dano e morte), surgimento de inimigos, magias, vitória e baús. Áudio usa o gerenciador compartilhado e os ZIPs originais são preservados. Para reconstruir os sons do projeto, execute `python tools/extract_audio_assets.py`; o extrator valida entradas e destinos, sem depender de cópias anteriores.

## Validação

- `tools/campaign_smoke.gd`: abertura das dez cenas, atributos imutáveis dos arquétipos, tipos de IA, ondas, chefes, baús, câmera e passagem de fase.
- `tools/campaign_runtime_smoke.gd`: execução das dez fases e todas as ondas, verificando posições válidas de spawn, uso da área expandida, grupos de aranhas, avanço das ondas, vitórias, moedas e progresso salvo.
- `tools/smoke_game.gd`, `tools/audio_smoke.gd`, `tools/menu_progress_smoke.gd`, `tools/navigation_smoke.gd`: regressão da fase inicial, interfaces, áudio, salvamento e A*.
