"""Extract only the three cursors used by MyWizard from the original ZIP."""

from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
ARCHIVE = ROOT / "source_assets" / "cursors-pack.zip"
DEST = ROOT / "assets" / "ui" / "cursors"
FILES = {
    "cursors/gold/arrow.png": "menu_arrow.png",
    "cursors/gold/hand.png": "menu_hand.png",
    "cursors/arcane/crosshair.png": "game_crosshair.png",
}


def main() -> None:
    DEST.mkdir(parents=True, exist_ok=True)
    with ZipFile(ARCHIVE) as archive:
        for source, target in FILES.items():
            image = Image.open(BytesIO(archive.read(source))).convert("RGBA")
            # Native OS cursor pixels, independent of the game's viewport scaling.
            image.resize((48, 48), Image.Resampling.NEAREST).save(DEST / target)
            print("[OK]", source, "->", target)
        credit = ROOT / "docs" / "licenses" / "Laphkal-Cursors-LICENSE.txt"
        credit.write_bytes(archive.read("LICENSE.txt"))


if __name__ == "__main__":
    main()
