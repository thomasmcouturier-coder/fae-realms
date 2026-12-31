"""Paint a fixed woodland surround, independent of the playable shoreline."""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageColor

W, H = 1152, 648
S = 2
rng = random.Random(5729)
rand = rng.uniform
out = Path(__file__).resolve().parents[2] / "art/bank"
out.mkdir(exist_ok=True, parents=True)
canvas = Image.new("RGB", (S*W, S*H), "#426568")
pen = ImageDraw.Draw(canvas, "RGBA")


def poly(points, colour):
    pen.polygon([(x*S, y*S) for x, y in points], colour)


def line(points, colour, width=1):
    pen.line([(x*S, y*S) for x, y in points], colour, max(1, round(S*width)), joint="curve")


def oval(x, y, w, h, colour):
    pen.ellipse(((x-w)*S, (y-h)*S, (x+w)*S, (y+h)*S), colour)


def leaf(x, y, dx, dy, width, colour, light=None):
    def point(t, bulge):
        return x+t*dx-bulge*dy*width, y+t*dy+bulge*dx*width

    edge = [point(0, 0), point(.28, .85), point(.56, 1), point(.84, .6), point(1, 0)]
    poly(edge + [point(.65, -.55), point(.3, -.65)], colour)
    if light:
        poly(edge + [point(.56, .18)], light)
        line([edge[0], point(.6, .16), edge[-1]], (240, 248, 169, 55), .6)


def frond(x, y, length, lean, dark, light):
    def at(t):
        return x+length*lean*t**1.4, y-length*(1.5*t-.68*t*t)

    line([at(i/20) for i in range(21)], light, 1.3)
    for i in range(2, 18):
        t = i/18
        span = length*(.05+.17*math.sin(math.pi*t))*(1-.6*t)
        for side in (1, -1):
            leaf(*at(t), span*(side+lean*.43), span*(side*lean*.78-.6), .15, dark, light)


def bush(x, y, radius, colours):
    for _ in range(33):
        dx = rand(-1, 1)
        h = math.sqrt(1-dx*dx)
        oval(x+radius*dx, y-rand(0, .65)*radius*h,
             radius*rand(.15, .4), radius*rand(.1, .32), rng.choice(colours))
    for _ in range(48):
        dx = rand(-1, 1)
        leaf(x+dx*radius, y-rand(0, .6)*radius, rand(-.18, .18)*radius,
             -rand(.06, .22)*radius, .22, rng.choice(colours))


def tree(x, y, w, colour, shade, light):
    slope = rand(-.16, .16)
    def stem(t):
        return x + slope*y*t + math.sin(t*5)*w*.32, y-(y+60)*t

    for side in (-1, 1):
        p = stem(rand(.33, .66))
        for _ in range(3):
            q = p[0]+side*rand(1, 2)*w, p[1]-rand(1, 2)*w
            poly([(p[0]-w*.24, p[1]), (p[0]+w*.28, p[1]), q, (q[0], q[1]-w*.24)], colour)
            line([q, (q[0]+w*side*.55, q[1]-w*1.7)], colour, w*.09)
            p = q
    for i in range(13):
        t = i/13
        a, b = stem(t), stem(t+1/13)
        r1, r2 = w*(.6-.28*t), w*(.6-.28*(t+1/13))
        poly([(a[0]-r1, a[1]+1), (a[0]+r1, a[1]+1),
              (b[0]+r2, b[1]), (b[0]-r2, b[1])], colour)
    for side in (-1, 1):
        for _ in range(4):
            tip = x+side*rand(.9, 1.65)*w, y+rand(-.3, .45)*w
            poly([stem(.28), (x+side*w*.7, y-w*.3), tip, (x, y+5)], colour)
            line([stem(.21), (x+side*w*.55, y-6), tip], shade, 1)
    for _ in range(int(w*1.6)):
        along, base = rand(-.48, .48), rand(0, 1)
        points = []
        for i in range(9):
            t = base+i*.019
            a, b = stem(t)
            points.append((a+w*(1-.5*t)*along+math.sin(t*27)*.045*w, b))
        line(points, light if along*(580-x) > 0 else shade, rand(.3, 1.7))


# Tapered trunks and layers of mist behind the grassy floor.
for count, size, level, tint in [(72, 12, 113, "#35595c"), (36, 22, 139, "#22464d"),
                                 (19, 43, 160, "#183c40")]:
    for _ in range(count):
        x = rand(-30, 1180)
        tree(x, level+rand(-25, 14), rand(.3, 1.1)*size, tint, (7, 31, 52, 50), (106, 153, 128, 45))
    for _ in range(40):
        bush(rand(0, W), level+12, rand(9, 33), [tint, (45, 88, 78, 70)])
    canvas = canvas.filter(ImageFilter.GaussianBlur(2.3))
    pen = ImageDraw.Draw(canvas, "RGBA")
    pen.rectangle((0, 0, W*S, H*S), (156, 200, 164, 33))

y, x = np.mgrid[:H*S, :W*S].astype(np.float32)/S
noise = np.random.default_rng(173)


def field(w, h):
    small = Image.fromarray(noise.standard_normal((h, w)).astype(np.float32))
    return np.array(small.resize(canvas.size, Image.Resampling.BICUBIC))


def transition(a, b, v):
    t = np.clip((v-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def paint(rgb, colour, amount):
    rgb += (np.array(ImageColor.getrgb(colour), dtype=np.float32)-rgb)*amount[:, :, None]


def pool(cx, cy, w, h):
    return np.exp(-((x-cx)/w)**2 - ((y-cy)/h)**2)


patches = field(13, 16)*.55+field(31, 67)*.24+field(81, 170)*.12
floor = transition(95, 182, y+patches*18)
moss = np.asarray(canvas).astype(np.float32)
paint(moss, "#204744", floor)
paint(moss, "#659460", floor*pool(555, 313, 489, 263))
paint(moss, "#a2b865", .58*floor*pool(532, 230, 216, 145))
paint(moss, "#7ca573", .55*floor*pool(293, 451, 184, 74))
paint(moss, "#6e9772", .43*floor*pool(827, 472, 206, 84))
moss += (patches*12*floor)[:, :, None]
canvas = Image.fromarray(moss.clip(0, 255).astype("uint8"))
pen = ImageDraw.Draw(canvas, "RGBA")

for _ in range(5100):
    a, b = rand(0, W), rand(138, H)
    contrast = .38 if 328 < a < 844 and 145 < b < 452 else 1
    colour = rng.choice([(174, 202, 113, int(38*contrast)), (10, 46, 52, int(34*contrast))])
    oval(a, b, rand(1, 11), rand(.5, 2.1), colour)
    if rng.random() < .17:
        for lean in [-4, 0, 4]:
            leaf(a, b, lean, rand(-7, -3), .13, colour)

for _ in range(110):
    a, b = rand(-10, W+10), rand(125, 191)
    if 395 < a < 810:
        b -= 52
    bush(a, b, rand(10, 38), ["#284d43", "#355d49", "#39614d", "#456f55"])

for a, b, w in [(237, 191, 39), (908, 205, 49), (124, 277, 63), (1044, 302, 69),
                (-5, 398, 110), (1143, 394, 128)]:
    tree(a, b, w, "#152f36", "#102834", "#27443f")
    for _ in range(11):
        bush(a+rand(-1.6, 1.6)*w, b+rand(-14, 26), rand(19, 61),
             ["#1a393a", "#24473f", "#2f5747"])
    for _ in range(7):
        frond(a+rand(-1.6, 1.6)*w, b+rand(8, 33), rand(24, 74), rand(-1, 1), "#356451", "#57805a")

# Trunks across the far rim fade into the warm mist.
for a in [316, 365, 393, 435, 472, 516, 531, 557, 609, 659, 687, 713, 768, 795, 831]:
    b = rand(85, 133)
    w = rand(3, 13)
    shift = rand(-20, 20)
    poly([(a-w, -5), (a+w, -5), (a+shift+w*1.3, b), (a+shift-w*1.5, b)], (14, 49, 51, 128))
    line([(a+shift, b), (a+shift*.6, b*.6), (a+shift*.6+rand(-40, 40), 4)], (18, 45, 43, 104), w*.64)
    bush(a+shift, b+7, rand(14, 31), ["#30574b", "#39644e", "#44694b"])

# Light shafts converge above the opening. Keep their edges soft across playable soil.
lit = np.asarray(canvas).astype(np.float32)
paint(lit, "#ffe69a", .46*pool(606, 22, 193, 138))
for a, width, k in [(527, 25, .17), (566, 9, .12), (620, 36, .22), (665, 12, .09), (740, 21, .15)]:
    paint(lit, "#fff2b5", k*np.exp(-((x-a+y*.46)/(width+y*.07))**2-(y/223)**2))
paint(lit, "#f6d373", .22*pool(506, 252, 128, 98))
paint(lit, "#0e2233", .52*transition(390, 676, np.hypot(x-572, (y-334)*1.6)))
canvas = Image.fromarray(lit.clip(0, 255).astype("uint8"))
pen = ImageDraw.Draw(canvas, "RGBA")

for i in range(115):
    a = rand(-40, W+40)
    b = 675 - ((a-562)/600)**2*109 + rand(-25, 35)
    bush(a, b, rand(32, 83), ["#112d35", "#143537", "#0d2632", "#1a3939"])
    if i % 3 == 0:
        frond(a, b-27, rand(46, 124), rand(-1, 1), "#225047", "#47755c")
for a in range(-35, W+55, 22):
    bush(a, 20+abs(a-600)*.16+rand(-32, 4), rand(38, 96), ["#0d2832", "#153539", "#1a403e"])
    if rng.random() < .28:
        b = rand(78, 143)
        line([(a, 0), (a+6, b*.72), (a, b)], "#163331", 2)
        for j in range(6):
            leaf(a+2, b-j*10, (-1)**j*rand(6, 15), rand(6, 17), .27, "#193e3c", "#35614a")

for a, b, d in [(15, 608, 1), (165, 669, 1), (1094, 636, -1), (1153, 501, -1),
                (76, 279, 1), (966, 244, -1), (272, 643, 1), (894, 648, -1)]:
    for _ in range(14):
        dx, dy = d*rand(-44, 98), -rand(26, 123)
        leaf(a+rand(-30, 30), b, dx, dy, rand(.11, .25), "#123337", "#255047")
    for _ in range(3):
        frond(a, b, rand(70, 126), d*rand(.13, 1.3), "#39664c", "#7d9961")
    for i in range(8):
        px, py = a+d*rand(32, 110), b-rand(2, 56)
        line([(a, b), (px, py)], "#516946")
        oval(px, py, 3, 4, "#d57b53")
        oval(px-1, py-2, 1, 1, "#ffce83")

paper = np.asarray(canvas).astype(np.float32)
paper += noise.normal(0, 2.5, (S*H, S*W, 1))
Image.fromarray(paper.clip(0, 255).astype("uint8")).resize(
    (W, H), Image.Resampling.LANCZOS).save(out / "woodland.png")
