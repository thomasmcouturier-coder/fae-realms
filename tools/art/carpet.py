"""Bake four seamless-edged habitat patches. The bank reveals each from the centre."""
from math import cos, pi, sin, sqrt
from random import Random
from PIL import Image, ImageDraw, ImageFilter
from prepare_bank_art import save

CELL = 320
S = CELL / 80


def patch(zone, colors):
    rng = Random(394 + zone)
    uniform = rng.uniform
    base, dark, middle, light, glint = colors
    floor = Image.new("RGB", (CELL, CELL), base)
    pen = ImageDraw.Draw(floor, "RGBA")

    def point(x, y):
        return ((40 + x) * S, (40 + y) * S)

    def pad(x, y, r, fill):
        pen.ellipse((*point(x-r, y-r*.62), *point(x+r, y+r*.62)), fill)

    def stroke(x, y, dx, dy, color, width):
        pen.line([point(x, y), point(x+dx, y+dy)], color, round(S*width))

    def spot():
        a, r = uniform(0, 2*pi), 39*sqrt(rng.random())
        return r*cos(a), r*sin(a)

    for _ in range(190):
        x, y = spot()
        pad(x, y, uniform(3, 9), rng.choice([dark, middle, light]) + "56")
    floor = floor.filter(ImageFilter.GaussianBlur(3.1))
    pen = ImageDraw.Draw(floor, "RGBA")
    for _ in range(235):
        x, y = spot()
        r = uniform(.5, 3.2)
        if zone in (0, 1):
            pad(x, y, r, dark + "90")
            pad(x, y-r*.28, r*.93, rng.choice([middle, middle, light]) + "d0")
            pad(x-r*.24, y-r*.53, r*.48, glint + "90")
        elif zone == 2:
            angle = uniform(0, pi)
            dx, dy = r*2*cos(angle), r*1.25*sin(angle)
            stroke(x, y+.5, dx, dy, dark+"bf", 1)
            stroke(x, y, dx, dy, rng.choice([middle, light, glint])+"cf", .55)
        else:
            for side in [-1, 1]:
                stroke(x, y, r*side*.68, -r, rng.choice([middle, light, dark])+"ad", .8)
    for _ in range(24):
        x, y = spot()
        for side in [1, -1]:
            stroke(x, y, side*1.6, -uniform(1, 3), dark, 1.4)
            stroke(x, y-.5, side*1.6, -uniform(1, 3), light, .8)
        if zone == 3 or (zone == 0 and rng.random() < .4):
            pad(x, y-3, 1.45, dark)
            pad(x, y-3.6, 1.2, rng.choice(["#ffefad", "#fff8dc", "#ffe081"]))
            pad(x, y-3.5, .5, "#dc8e46")
    mask = Image.new("L", floor.size)
    soft = ImageDraw.Draw(mask)
    for i in range(65):
        x, y = spot()
        r = uniform(5, 12)
        soft.ellipse((*point(x-r, y-r), *point(x+r, y+r)), 186)
    soft.ellipse((*point(-23, -23), *point(23, 23)), 205)
    floor.putalpha(mask.filter(ImageFilter.GaussianBlur(8)))
    return floor


if __name__ == "__main__":
    atlas = Image.new("RGBA", (CELL*2, CELL*2))
    for zone, palette in enumerate([
        ("#60864a", "#395d41", "#7e9e4d", "#aec05b", "#e0d581"),
        ("#326f49", "#234d3b", "#49844b", "#80a750", "#c1d378"),
        ("#685841", "#44382f", "#826047", "#b07b52", "#d7a472"),
        ("#639045", "#3c7039", "#76a24c", "#a0c464", "#e3c467"),
    ]):
        atlas.paste(patch(zone, palette), ((zone % 2)*CELL, (zone // 2)*CELL))
    save("flora/carpet", atlas)
