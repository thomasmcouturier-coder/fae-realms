"""Bake four variations each of marsh, shade, needle litter and meadow."""
from math import cos, pi, sin, sqrt
from random import Random
from PIL import Image, ImageDraw, ImageFilter
from prepare_bank_art import save
from prepare_botany import grass_studies

CELL = 320
S = CELL / 80
PALETTES = [
    ("#61744a", "#394f43", "#647f50", "#98a864", "#c1b280", "#896b4c"),
    ("#415d44", "#293f36", "#4b6740", "#758e55", "#9fa466", "#715e42"),
    ("#695d47", "#493f34", "#736849", "#a28558", "#b29670", "#536249"),
    ("#687d49", "#475e41", "#72874b", "#98a663", "#c1b978", "#897448"),
]


def patch(zone, variant, grasses):
    rng = Random(394 + zone * 101 + variant * 19)
    uniform, choose = rng.uniform, rng.choice
    base, dark, mid, light, sun, soil = PALETTES[zone]
    floor = Image.new("RGB", (CELL, CELL), base)
    mask = Image.new("L", floor.size)
    alpha = ImageDraw.Draw(mask)
    pen = ImageDraw.Draw(floor, "RGBA")

    def point(x, y):
        return (40 + x) * S, (40 + y) * S

    def oval(x, y, r, squash=0.65):
        return *point(x - r, y - r * squash), *point(x + r, y + r * squash)

    def scatter(radius):
        angle = uniform(0, 2 * pi)
        r = radius * sqrt(rng.random())
        return r * cos(angle), r * sin(angle)

    def stroke(x, y, dx, dy, color, width):
        pen.line([point(x, y), point(x + dx, y + dy)], color, round(S * width))

    # The outside edge is a handful of overlapping islands, with gaps between lobes.
    islands = [(0, 0, 16)]
    for i in range(12):
        x, y = scatter(29)
        islands.append((x, y, uniform(8, 19)))
    for x, y, r in islands:
        alpha.ellipse(oval(x, y, r, uniform(.63, 1.13)), rng.randint(145, 210))
        pen.ellipse(oval(x, y, r), choose([dark, mid, light, soil]) + "83")
    alpha.ellipse(oval(0, 0, 8, 1), 204)
    for _ in range(120):
        x, y = scatter(38)
        pen.ellipse(oval(x, y, uniform(2, 8)), choose([dark, mid, light, soil]) + "60")
    floor = floor.filter(ImageFilter.GaussianBlur(5))
    pen = ImageDraw.Draw(floor, "RGBA")
    for _ in range(220):
        x, y = scatter(39)
        r = uniform(.55, 3.0)
        if zone == 2:
            angle = uniform(0, pi)
            dx, dy = r * 2 * cos(angle), r * 1.25 * sin(angle)
            stroke(x, y + .55, dx, dy, dark + "bc", 1)
            stroke(x, y, dx, dy, choose([mid, light, sun, soil]) + "cf", .55)
        elif zone == 3:
            for side in [-1, 1]:
                stroke(x, y, r * side * .68, -r, choose([mid, light, dark, soil]) + "ab", .7)
        else:
            pen.ellipse(oval(x, y, r), dark + "85")
            pen.ellipse(oval(x, y - r * .28, r * .93), choose([mid, mid, light]) + "c5")
            pen.ellipse(oval(x - r * .24, y - r * .53, r * .48), sun + "85")
    for _ in range(12):
        x, y = scatter(36)
        if zone == 2:
            pen.ellipse(oval(x, y, 1.5), dark)
            pen.ellipse(oval(x, y - .45, 1.35), soil)
        else:
            for a in [0, 2.1, 4.2]:
                pen.ellipse(oval(x + 1.2 * cos(a), y + sin(a), 1.0), choose([mid, light, sun]))
            if zone == 3 and rng.random() < .28:
                pen.ellipse(oval(x, y - 2, .9), "#ebd899")
    floor.putalpha(mask.filter(ImageFilter.GaussianBlur(11)))
    # Bake upright, softly rooted grass into the carpet itself. No extra garden objects.
    for side in [-1, 1]:
        tuft = choose(grasses).copy()
        size = rng.randint(44, 74)
        tuft.thumbnail((size, size), Image.Resampling.LANCZOS)
        tuft.putalpha(tuft.getchannel("A").point(lambda a: a * .77))
        x, y = point(side * uniform(9, 20), uniform(-5, 19))
        floor.alpha_composite(tuft, (round(x - tuft.width / 2), round(y - tuft.height)))
    return floor


if __name__ == "__main__":
    atlas = Image.new("RGBA", (CELL * 4, CELL * 4))
    for row in range(4):
        grasses = grass_studies(row)
        for column in range(4):
            atlas.paste(patch(row, column, grasses), (column * CELL, row * CELL))
    save("flora/carpet", atlas)
