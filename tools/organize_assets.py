"""Prepara os assets selecionados dos ZIPs originais para uso no Godot 4.

Uso: python tools/organize_assets.py
Nao requer bibliotecas externas. Pode ser executado novamente sem duplicar arquivos.
"""

from __future__ import annotations

import json
import shutil
from pathlib import Path
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / "source_assets"
ASSETS = ROOT / "assets"
DOCS = ROOT / "docs"

ARCHIVES = {
    "dungeon": "kenney_tiny-dungeon.zip",
    "rpg": "rpg-pixel-art-sampler-free-v4.1.zip",
    "spells": "free-pixel-spell-effects-v1.0.2.zip",
}


def save(relative: str, content: bytes) -> None:
    destination = ROOT / relative
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.exists():
        if destination.read_bytes() != content:
            raise RuntimeError(f"Arquivo modificado; revise antes de sobrescrever: {relative}")
        return
    destination.write_bytes(content)


def copy_from(archive: ZipFile, origin: str, destination: str) -> None:
    save(destination, archive.read(origin))


def main() -> None:
    packs: dict[str, Path] = {}
    for key, filename in ARCHIVES.items():
        path = ROOT / filename
        if not path.exists():
            path = SOURCES / filename
        if not path.is_file():
            raise FileNotFoundError(f"Pacote original nao encontrado: {filename}")
        packs[key] = path

    animation_manifest: dict[str, object] = {
        "format": "godot4-spritesheet-catalog-v1",
        "actors": {},
    }

    with ZipFile(packs["rpg"]) as pack:
        prefix = "rpg-pixel-art-sampler-free/"
        actors = [
            ("characters", "mage", "characters", "mage"),
            ("monsters", "slime_green", "enemies", "slime_green"),
            ("monsters", "goblin", "enemies", "goblin"),
        ]
        for source_category, actor, target_category, name in actors:
            rows = []
            frames = {"idle": 4, "walk": 6, "move": 6, "attack": 5, "hurt": 3, "death": 5}
            durations_ms = (
                {"idle": 160, "walk": 100, "attack": 90, "hurt": 100, "death": 130}
                if actor == "mage"
                else {"idle": 160, "move": 100, "attack": 90, "hurt": 90, "death": 120}
            )
            for action, duration in durations_ms.items():
                for direction in ("down", "left", "right", "up"):
                    filename = f"{actor}_{action}_{direction}.png"
                    source = f"{prefix}{source_category}/{actor}/sheets/{filename}"
                    target = f"assets/{target_category}/{name}/sheets/{filename}"
                    copy_from(pack, source, target)
                    rows.append(
                        {
                            "name": f"{action}_{direction}",
                            "texture": f"res://{target}",
                            "frame_size": [32, 32],
                            "frames": frames[action],
                            "fps": round(1000 / duration, 3),
                            "loop": action in ("idle", "walk", "move"),
                        }
                    )
            animation_manifest["actors"][name] = rows

        special = {
            "monsters/jack_o_lantern/sheets/jack_o_lantern_attack_down.png":
                "assets/enemies/jack_o_lantern/sheets/jack_o_lantern_attack_down.png",
            "bosses/minotaur/minotaur_idle_right.png":
                "assets/bosses/minotaur/minotaur_idle_right.png",
            "spell_fx/fire_projectile/sheets/fire_projectile_strip.png":
                "assets/spells/fire/alternatives/fire_projectile_strip.png",
            "spell_fx/fire_impact/sheets/fire_impact_strip.png":
                "assets/spells/fire/alternatives/fire_impact_strip.png",
        }
        for origin, target in special.items():
            copy_from(pack, f"{prefix}{origin}", target)

        for icon in (
            "ancient_coin", "fire_scroll", "iron_key", "knight_helm",
            "ruby_ring", "spellbook", "tower_shield",
        ):
            copy_from(
                pack, f"{prefix}item_icons/32/{icon}.png",
                f"assets/items/icons/{icon}.png",
            )
        for icon in (
            "coin", "heart_empty", "heart_full", "heart_half",
            "mana_empty", "mana_full", "mana_half",
        ):
            copy_from(
                pack, f"{prefix}ui_icons/32/{icon}.png",
                f"assets/ui/hud/{icon}.png",
            )
        for filename in (
            "coin_star_classic_spin_32.png",
            "pickup_heart_classic_bounce_32.png",
            "pickup_key_classic_spin_32.png",
        ):
            copy_from(pack, f"{prefix}pickups/{filename}", f"assets/items/pickups/{filename}")
        copy_from(pack, f"{prefix}LICENSE.txt", "docs/licenses/RetroLabStudioCo-LICENSE.txt")
        copy_from(pack, f"{prefix}README.txt", "docs/licenses/RetroLabStudioCo-README.txt")

    with ZipFile(packs["dungeon"]) as pack:
        copy_from(pack, "Tilemap/tilemap_packed.png", "assets/environment/dungeon/tileset/atlas_packed.png")
        copy_from(pack, "Tilemap/tilemap.png", "assets/environment/dungeon/tileset/atlas_spaced.png")
        for tile_id in range(132):
            filename = f"tile_{tile_id:04d}.png"
            origin = f"Tiles/{filename}"
            copy_from(pack, origin, f"assets/environment/dungeon/tileset/tiles/{filename}")

        props = {
            "chests": [89, 90, 91, 92],
            "doors": [45, 46, 47],
            "torches": [29, 32],
            "traps": [41],
        }
        for category, tile_ids in props.items():
            for tile_id in tile_ids:
                filename = f"tile_{tile_id:04d}.png"
                copy_from(
                    pack, f"Tiles/{filename}",
                    f"assets/environment/dungeon/props/{category}/{filename}",
                )
        static_enemies = {"demon": 110, "ghost": 121, "spider": 122}
        for name, tile_id in static_enemies.items():
            copy_from(
                pack, f"Tiles/tile_{tile_id:04d}.png",
                f"assets/enemies/placeholders_static/{name}_{tile_id:04d}.png",
            )
        copy_from(pack, "License.txt", "docs/licenses/Kenney-TinyDungeon-LICENSE.txt")
        copy_from(pack, "Tilesheet.txt", "docs/licenses/Kenney-TinyDungeon-Tilesheet.txt")

    with ZipFile(packs["spells"]) as pack:
        prefix = "Free_Pixel_Spell_Effects/"
        info = json.loads(pack.read(prefix + "pack.json"))
        sheets = []
        for entry in info["sheets"]:
            if entry["frame_w"] != 32:
                continue
            target = f"assets/spells/{entry['element']}/{Path(entry['file']).name}"
            copy_from(pack, prefix + entry["file"], target)
            sheets.append(
                {
                    "effect": entry["effect"],
                    "element": entry["element"],
                    "kind": entry["kind"],
                    "texture": f"res://{target}",
                    "frame_size": [entry["frame_w"], entry["frame_h"]],
                    "frames": entry["frames"],
                    "columns": entry["columns"],
                    "rows": entry["rows"],
                    "fps": entry["fps"],
                    "loop": entry["loop"],
                    **({"row_directions": entry["row_directions"]} if "row_directions" in entry else {}),
                }
            )
        save(
            "assets/spells/manifest.json",
            (json.dumps({"format": "godot4-spell-sheets-v1", "sheets": sheets}, indent=2, ensure_ascii=False) + "\n").encode("utf-8"),
        )
        for name in ("LICENSE.txt", "README.txt", "CATALOG.txt"):
            copy_from(pack, prefix + name, f"docs/licenses/MiraForge-{name}")

    save(
        "assets/animation_manifest.json",
        (json.dumps(animation_manifest, indent=2, ensure_ascii=False) + "\n").encode("utf-8"),
    )
    save("source_assets/.gdignore", b"")
    save("docs/.gdignore", b"")
    save("tools/.gdignore", b"")

    SOURCES.mkdir(exist_ok=True)
    for archive in packs.values():
        target = SOURCES / archive.name
        if archive != target:
            shutil.move(str(archive), str(target))

    print("Assets selecionados extraidos e catalogos gerados.")
    print("Pacotes originais preservados em source_assets/.")


if __name__ == "__main__":
    main()
