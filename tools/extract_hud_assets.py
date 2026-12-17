"""Copia apenas os recursos Larchrow usados pela fase 01 do ZIP original."""

from pathlib import Path
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parent.parent
ZIP = ROOT / "source_assets/larchrow-16x16-hud-ui-icons.zip"
FILES = (
    "Tiles/heart_red_full.png",
    "Tiles/heart_empty.png",
    "Tiles/orb_blue_full.png",
    "Tiles/coin_gold.png",
    "Tiles/bar_icon_hp.png",
    "Tiles/bar_icon_mp.png",
    "Tiles/slot_normal.png",
    "Tiles/mm_heal.png",
    "Tiles/heart_red_mini.png",
    "Tiles/quest_scroll.png",
    "NineSlice/panel_dark_48x48.png",
    "NineSlice/panel_stone_48x48.png",
    "NineSlice/bar_frame_stone_64x16.png",
    "NineSlice/bar_fill_blue_64x16.png",
    "NineSlice/bar_fill_green_64x16.png",
)


def main() -> None:
    with ZipFile(ZIP) as archive:
        prefix = "larchrow-16x16-hud-ui-icons/"
        for name in FILES:
            destination = ROOT / "assets/ui/larchrow" / name
            destination.parent.mkdir(parents=True, exist_ok=True)
            destination.write_bytes(archive.read(prefix + name))
            print("[HUD]", destination.relative_to(ROOT))
        license_path = ROOT / "docs/licenses/Larchrow-LICENSE.txt"
        license_path.parent.mkdir(parents=True, exist_ok=True)
        license_path.write_bytes(archive.read(prefix + "LICENSE.txt"))


if __name__ == "__main__":
    main()
