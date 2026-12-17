"""Recria o pequeno frasco pixel-art da HUD (16x16, fundo transparente)."""

from pathlib import Path

from PIL import Image, ImageDraw

destination = Path(__file__).resolve().parents[1] / "assets/ui/potion_healing.png"
destination.parent.mkdir(parents=True, exist_ok=True)

image = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
draw = ImageDraw.Draw(image)
outline = "#24233a"
glass = "#8bc8cf"
glass_shadow = "#427e9b"
liquid = "#43d76d"
liquid_shadow = "#188c53"
liquid_highlight = "#abf99e"

draw.polygon(
    [(5, 4), (10, 4), (10, 5), (12, 7), (13, 9), (13, 13), (11, 15), (4, 15), (2, 13), (2, 9), (3, 7), (5, 5)],
    fill=outline,
)
draw.polygon(
    [(6, 5), (9, 5), (11, 7), (12, 9), (12, 12), (10, 14), (5, 14), (3, 12), (3, 9), (4, 7)],
    fill=glass_shadow,
)
draw.polygon([(5, 7), (10, 7), (11, 9), (11, 12), (9, 13), (5, 13), (4, 11), (4, 9)], fill=glass)
draw.polygon([(4, 10), (7, 9), (10, 10), (11, 10), (11, 12), (10, 14), (5, 14), (3, 12)], fill=liquid_shadow)
draw.polygon([(5, 10), (7, 10), (9, 11), (10, 11), (10, 13), (5, 13), (4, 12)], fill=liquid)
draw.rectangle((5, 8, 5, 10), fill="#ddfff0")
draw.point((6, 11), fill=liquid_highlight)
draw.point((8, 12), fill=liquid_highlight)
draw.rectangle((5, 3, 10, 5), fill=outline)
draw.rectangle((6, 4, 9, 5), fill=glass)
draw.rectangle((6, 0, 9, 3), fill=outline)
draw.rectangle((7, 0, 8, 2), fill="#d3a874")
draw.point((7, 1), fill="#f0cb89")
image.save(destination)
print(destination)

# A second blue vial uses the same pixel outline and glass shading.
mana_image = image.copy()
recolors = {
    (67, 215, 109): (71, 132, 255),
    (24, 140, 83): (39, 67, 186),
    (171, 249, 158): (173, 220, 255),
}
pixels = mana_image.load()
for y in range(mana_image.height):
    for x in range(mana_image.width):
        r, g, b, a = pixels[x, y]
        if (r, g, b) in recolors:
            pixels[x, y] = (*recolors[(r, g, b)], a)
mana_destination = destination.with_name("potion_mana.png")
mana_image.save(mana_destination)
print(mana_destination)
