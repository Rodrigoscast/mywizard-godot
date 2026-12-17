"""Validação offline do menu e da primeira fase (não substitui executar o Godot)."""

import re
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parent.parent


def check(condition: bool, message: str) -> None:
    if not condition:
        raise AssertionError(message)
    print("[OK]", message)


def main() -> None:
    project = ROOT / "project.godot"
    text = project.read_text(encoding="utf-8")
    check('run/main_scene="res://scenes/main_menu.tscn"' in text, "Menu principal definido como cena inicial")
    check((ROOT / "scenes/stage_01.tscn").exists(), "Fase 1 disponível para jogar")
    check((ROOT / "scripts/game_progress.gd").exists(), "Persistência de progresso configurada")
    check("renderer/rendering_method=" in text, "Renderizador configurado")

    resources: set[str] = set()
    for extension in ("*.gd", "*.tscn"):
        for file in ROOT.rglob(extension):
            # Scripts de teste podem apontar para arquivos temporários criados
            # apenas durante a execução (ex.: save isolado de teste).
            if "source_assets" in file.parts or "tools" in file.parts:
                continue
            source = file.read_text(encoding="utf-8")
            resources.update(re.findall(r"res://[\w/.-]+", source))
    # Uma fase seguinte usa caminho dinamico formatado (stage_%02d.tscn).
    # O prefixo literal isolado nao e uma referencia a arquivo.
    resources.discard("res://scenes/stage_")
    missing = [resource for resource in sorted(resources) if not (ROOT / resource[6:]).exists()]
    check(not missing, f"Recursos em caminhos válidos ({len(resources)} referências); ausentes: {missing}")

    atlas = ROOT / "assets/environment/dungeon/tileset/atlas_packed.png"
    with Image.open(atlas) as image:
        check(image.size == (192, 176), "Atlas Kenney 12x11 tiles de 16x16")

    with Image.open(ROOT / "assets/spells/fire/fireball_32x32_8dir_sheet.png") as image:
        check(image.size == (256, 256), "Bola de fogo: oito linhas de oito quadros")

    with Image.open(ROOT / "assets/spells/fire/fire_burst_32x32_sheet.png") as image:
        check(image.size == (320, 32), "Impacto: dez quadros")

    for actor, prefix, move_action in (
        ("characters/mage", "mage", "walk"),
        ("enemies/slime_green", "slime_green", "move"),
    ):
        for action, amount in (("idle", 4), (move_action, 6), ("attack", 5), ("hurt", 3), ("death", 5)):
            for direction in ("down", "left", "right", "up"):
                path = ROOT / f"assets/{actor}/sheets/{prefix}_{action}_{direction}.png"
                with Image.open(path) as image:
                    check(image.size == (32 * amount, 32), f"{prefix} {action}/{direction}")

    print("Validação de assets e referências concluída. Teste de execução requer o Godot 4.")


if __name__ == "__main__":
    main()
