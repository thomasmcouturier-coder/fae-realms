"""Prepare bank sheets at 4–5x game size. Run from any directory with Pillow and NumPy."""
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
import numpy as np
from prepare_bank_art import ART, SHEETS, cut, save

INK = "#3b3532"


def paper(name):
    # The white gaps inside a runner are background too. Preserve cream flowers and spores.
    rgb = np.asarray(Image.open(SHEETS / name).convert("RGB"), dtype=float)
    a = np.clip((246 - rgb.min(2)) / 27, 0, 1)
    if name == "woodland-undergrowth.png":
        for x, y in [(435, 97), (450, 81), (472, 112), (464, 138), (491, 80), (515, 74)]:
            a[y-4:y+4, x-4:x+4] = 1
    rgb = 255 - (255 - rgb) / np.maximum(a[:, :, None], .01)
    result = Image.fromarray(rgb.clip(0, 255).astype("uint8"))
    result.putalpha(Image.fromarray((255*a).astype("uint8")))
    return result


def trim(im):
    return im.crop(im.getchannel("A").point(lambda a: 255 if a > 80 else 0).getbbox())


def rim(im, size=7):
    ink = Image.new("RGBA", im.size, INK)
    ink.putalpha(im.getchannel("A").filter(ImageFilter.MaxFilter(size)))
    return Image.alpha_composite(ink, im)


def tile(im):
    im = trim(im)
    im.thumbnail((136, 127), Image.Resampling.LANCZOS)
    out = Image.new("RGBA", (160, 160))
    out.alpha_composite(ImageEnhance.Color(im).enhance(1.22), ((160-im.width)//2, 146-im.height))
    # Fine stems have to keep a light core when reduced to a single screen pixel.
    return rim(ImageEnhance.Brightness(out).enhance(1.13), 7)


def vine_portrait(im):
    """Taper cropped sprays into transparent paper. Keep the study's own fine ink."""
    plant = feather(trim(im), 20)
    plant.thumbnail((136, 132), Image.Resampling.LANCZOS)
    plate = Image.new("RGBA", (160, 160))
    plate.alpha_composite(ImageEnhance.Color(plant).enhance(1.16),
                          ((160 - plant.width)//2, 146 - plant.height))
    ink = Image.new("RGBA", plate.size, INK)
    ink.putalpha(plate.getchannel("A").filter(ImageFilter.MaxFilter(3)).point(lambda a: a * .36))
    return Image.alpha_composite(ink, ImageEnhance.Brightness(plate).enhance(1.12))


def leaf(pen, foot, point, width, style="berry"):
    """Two-value cel shadow and a short central vein, in 3x plate coordinates."""
    base = np.array(foot)
    axis = np.array(point) - base
    normal = np.array([-axis[1], axis[0]]) * (width / np.linalg.norm(axis))

    def at(t, v):
        return tuple(np.rint(base + t*axis + v*normal).astype(int))

    if style == "berry":
        side = [(0, 0), (.12, .56), (.29, .88), (.53, 1), (.73, .87), (.89, .51), (1, 0)]
        shadow, sun, vein = "#355646", "#80a44d", "#cace76"
    elif style == "ivy":
        side = [(0, 0), (-.04, .28), (-.03, .5), (-.13, .74), (.14, .67),
                (.24, .5), (.32, .72), (.49, .8), (.6, 1), (.6, .63),
                (.54, .32), (.76, .25), (1, 0)]
        shadow, sun, vein = "#285451", "#629060", "#f3e1a2"
    else:
        side = [(0, 0), (-.19, .44), (-.36, .94), (-.06, 1), (.25, .88), (.56, .49), (1, 0)]
        shadow, sun, vein = "#407964", "#91bc57", "#d3df8e"
    left = [at(t, v) for t, v in side]
    right = [at(t, -v) for t, v in side]
    outline = left + right[-2:0:-1]
    pen.polygon(outline, shadow)
    pen.polygon(left, sun)
    if style == "ivy":
        for sign in (-1, 1):
            pen.polygon([at(t, v*sign) for t, v in side[1:]] +
                        [at(t, v*sign) for t, v in [(.69, .14), (.44, .18), (.49, .47),
                                                    (.37, .35), (.28, .21), (.12, .47), (.08, .3)]], vein)
            pen.line([at(.05, 0), at(.40, sign*.48)], vein, 3)
            pen.line([at(.05, 0), at(.08, sign*.4)], vein, 2)
    else:
        for pos in (.24, .46):
            pen.line([at(pos, 0), at(pos+.18, -.62)], "#94b859", 2)
            pen.line([at(pos, 0), at(pos+.16, .58)], "#b0c958", 2)
    pen.line(outline + [outline[0]], INK, 5, joint="curve")
    pen.line([at(.04, 0), at(.73, 0)], vein, 3)


def cranberry():
    plant = Image.new("RGBA", (480, 480))
    d = ImageDraw.Draw(plant)
    stems = [[(243, 425), (188, 334), (104, 313), (65, 261)],
             [(219, 420), (259, 304), (322, 251), (387, 240)],
             [(243, 405), (201, 260), (226, 187), (197, 137)],
             [(240, 409), (343, 356), (394, 337)]]
    for stem in stems:
        d.line(stem, INK, 11, joint="curve")
        d.line(stem, "#9b7243", 5, joint="curve")
        for i, (x, y) in enumerate(stem[1:]):
            for sign in [-1, 1]:
                leaf(d, (x, y), (x + sign*(44 + 5*i), y - 57 + 25*((i+sign) % 3)), 26)
    for x, y, dx, dy in [(124, 302, 17, -67), (207, 300, -52, -6), (284, 287, 12, -62),
                         (316, 366, 61, 8), (218, 390, 60, -52), (258, 370, -31, -68)]:
        leaf(d, (x, y), (x+dx, y+dy), 27)
    for x, y in [(88, 336), (144, 316), (219, 215), (268, 233), (331, 283), (370, 319), (187, 366)]:
        d.circle((x, y), 32, "#922038", INK, 5)
        d.circle((x-4, y-5), 23, "#df3640")
        d.ellipse((x-19, y-18, x-4, y-8), "#ffbb82")
        d.regular_polygon((x+7, y+6, 7), 5, fill="#602137")
    return plant


def ivy():
    plant = Image.new("RGBA", (480, 480))
    d = ImageDraw.Draw(plant)
    path = [(163, 427), (226, 335), (198, 244), (286, 158), (277, 77), (325, 50)]
    d.line(path, INK, 13, joint="curve")
    d.line(path, "#9d9859", 6, joint="curve")
    for stem, point in [(4, (193, 41)), (3, (404, 120)), (2, (78, 149)), (3, (355, 260)),
                        (1, (94, 327)), (1, (357, 389))]:
        leaf(d, path[stem], point, 70, "ivy")
    return plant


def arrowhead():
    plant = Image.new("RGBA", (480, 480))
    d = ImageDraw.Draw(plant)
    for x, y in [(159, 324), (341, 311), (246, 357)]:
        d.ellipse((x-92, y-37, x+92, y+37), "#23665388", "#93ddcbcc", 4)
        d.ellipse((x-77, y-33, x+77, y+24), "#659853", INK, 5)
        d.arc((x-64, y-26, x+60, y+13), 195, 310, "#b3c762", 5)
    for x, y in [(122, 228), (186, 175), (329, 215), (291, 273)]:
        d.line([(233, 337), (x, y)], INK, 11)
        d.line([(233, 337), (x, y)], "#adc76b", 5)
        leaf(d, (x, y), (x + (x-225)*.56, y-106), 53, "pad")
    d.line([(239, 346), (253, 99)], INK, 10)
    d.line([(239, 346), (253, 99)], "#acca59", 4)
    for x, y in [(252, 99), (286, 149), (230, 182)]:
        for a in np.arange(3)*2*np.pi/3:
            center = (x+17*np.sin(a), y-17*np.cos(a))
            d.circle(center, 22, "#f0d6ab", INK, 4)
            d.circle((center[0]-2, center[1]-3), 16, "#fffce6")
        d.circle((x, y), 11, "#f4b346", INK, 3)
    return plant


def rose():
    # One open flower on the spreading study. Exclude the separate stem at upper right.
    plant = paper("ground-rose-bush.png").crop((46, 244, 838, 682))
    plant = cut(plant, [(0, 0), (608, 0), (608, 100), (667, 120), (790, 200),
                        (790, 437), (0, 437)])
    # The pale inner petals share paper values. Restore only the blossom interior.
    core = Image.open(SHEETS / "ground-rose-bush.png").convert("RGB").crop((428, 297, 524, 381))
    mask = Image.new("L", core.size)
    ImageDraw.Draw(mask).ellipse((0, 0, 95, 83), 255)
    plant.paste(core, (382, 53), mask)
    return plant


def bloom(sheet):
    im = sheet.crop((99, 110, 300, 360))
    arr = np.array(im)
    r, g, b, _ = arr.astype(float).transpose(2, 0, 1)
    y, x = np.indices(r.shape)
    # Keep the painted veins and highlights, the original golden disk and the green stalk.
    mask = (r > g + 8) & (y < 171) & ((x-113)**2 + (y-83)**2 > 30**2)
    for index, stops in enumerate([(49, 109, 138, 190), (21, 31, 43, 90), (36, 58, 76, 111)]):
        arr[:, :, index][mask] = np.interp(g[mask], [47, 92, 115, 157], stops)
    save("flora/burgundy", Image.fromarray(arr), 156)


def foliage(im, moss=False):
    # Separate colored vegetation from the study's brown host wood, retaining its ink.
    r, g, b, a = np.array(im, dtype=float).transpose(2, 0, 1)
    selected = (g > r - 6) | ((b > g + 3) & (b > r - 20)) | (r > g*1.65)
    if moss:
        selected = (g >= r - 13) & (g > 74)
    mask = Image.fromarray((selected & (a > 35)).astype("uint8")*255)
    mask = mask.filter(ImageFilter.MedianFilter(3)).filter(ImageFilter.MaxFilter(5))
    img = im.copy()
    img.putalpha(Image.fromarray(np.minimum(np.array(mask), a).astype("uint8")))
    return img


def festoons(atlas):
    """Pack two hanging shapes for each climber into the spare lower-right moss cell."""
    for kind in range(4):
        for variant in range(2):
            plant = Image.new("RGBA", (160, 112))
            pen = ImageDraw.Draw(plant)
            curve = []
            for t in np.linspace(0, 1, 49):
                drop = 11*(1-t) + 15*np.sin(t*np.pi) + 2.8*np.sin(t*4*np.pi + variant*2.5 + kind)
                curve.append((round(8 + t*134), round(16 + drop*3)))
            pen.line(curve, INK, 8, joint="curve")
            pen.line(curve, "#83a064", 4, joint="curve")
            for i in [8, 16, 22, 32, 40]:
                x, y = curve[i]
                side = -1 if i == 22 else 1
                pen.polygon([(x, y), (x-2, y+10*side), (x+11, y+16*side), (x+9, y+5*side)],
                            "#809e57", INK, 2)
                if i in (16, 32):
                    if kind == 0:
                        for j, color in enumerate(["#88d6cf", "#d3a2dc", "#f3bdba"]):
                            pen.circle((x-10+j*6, y+8+j%2*4), 5, color, INK)
                    elif kind == 2:
                        for a in np.arange(5)*2*np.pi/5:
                            pen.circle((x+5*np.cos(a), y+5*np.sin(a)), 3, "#c095ea")
                        pen.circle((x, y), 3, "#ffd17a")
                        pen.circle((x-5, y+11), 5, "#bc3752", INK)
                    elif kind == 3:
                        for dx in [-11, -4]:
                            pen.line([(x, y), (x+dx, y+15)], "#f4c595", 5)
            atlas.alpha_composite(plant, (960 + variant*160, 448 + kind*112))


def growing_layers(atlas):
    """Bake four overlapping sprays. Side shoots lag the scalloped, tapering tip."""
    out = Image.new("RGBA", (1280, 896*4))
    y, x = np.indices((448, 320))
    for i in range(7):
        col, row = (i % 4)*320, (i // 4)*448
        art = feather(atlas.crop((col, row, col+320, row+448)), 24)
        alpha = np.array(art.getchannel("A"))
        # Root and crown margins differ between the full trunk and small moss studies.
        bottom, length = (424, 365) if i < 4 else (369, 275)
        height = bottom - y
        center = 145 + 50*np.sin(y*.024 + i*1.8)
        lag = .002*(x-center)**2 + 17*np.sin(x*.075+i) + 9*np.sin(x*.146 + y*.018)
        distance = height + lag
        for stage in range(4):
            # Overlap the feathers a little so mature stems remain continuous.
            base = (distance - length*stage/4 + 22)/24
            tip = (length*(stage+1)/4 - distance + 22)/26
            fade = np.minimum(1 if stage == 0 else base, 1 if stage == 3 else tip)
            layer = art.copy()
            layer.putalpha(Image.fromarray((alpha * np.clip(fade, 0, 1)).astype("uint8")))
            out.alpha_composite(layer, (col, row+stage*896))
    out.alpha_composite(atlas.crop((960, 448, 1280, 896)), (960, 448))
    return out


def climbers(moss):
    vines = paper("woodland-vine-chaotic.jpg")
    atlas = Image.new("RGBA", (4*320, 2*448))
    tips = []
    for i, x in enumerate([46, 372, 669, 987]):
        layer = foliage(vines.crop((x, 133, x+320, 541)))
        # Restore the thin dark stems over the wood where colour alone cannot separate them.
        lines = [
            [(181, 60), (168, 73), (128, 87), (113, 108), (99, 150), (136, 174), (159, 196), (94, 224), (58, 255), (64, 304), (130, 333), (177, 372)],
            [(151, 71), (171, 128), (148, 222), (110, 270), (74, 327), (81, 395)],
            [(133, 63), (178, 103), (194, 148), (143, 203), (159, 249), (219, 286), (169, 324), (112, 348), (103, 393)],
            [(82, 139), (111, 132), (123, 173), (139, 208), (190, 225), (238, 181), (252, 262), (207, 315), (145, 346), (136, 391)]
        ]
        backing = Image.new("RGBA", layer.size)
        d = ImageDraw.Draw(backing)
        for color, width in [(INK, 8), ("#99aa56", 4)]:
            d.line(lines[i], color, width, joint="curve")
        backing.alpha_composite(layer)
        atlas.alpha_composite(rim(backing, 3), (320*i, 24))
        tips.append(layer.crop([(34, 59, 217, 246), (42, 172, 206, 361),
                                (103, 56, 255, 207), (19, 75, 166, 242)][i]))
    for i, box in enumerate([(109, 104, 303, 369), (508, 106, 780, 351), (958, 92, 1147, 312)]):
        piece = moss.crop(box)
        layer = foliage(piece, True)
        if i == 1:
            layer.paste(piece.crop((0, 0, 188, 102)), (0, 0))
        if i == 2:
            layer.paste((0, 0, 0, 0), (124, 111, 189, 220))
        layer = trim(layer)
        layer.thumbnail((275, 300), Image.Resampling.LANCZOS)
        atlas.alpha_composite(rim(layer, 3), (i*320+(320-layer.width)//2, 448+(448-layer.height)//2))
    festoons(atlas)
    save("flora/climbers", growing_layers(atlas))
    return tips


def row(sheet, edges):
    return [sheet.crop((a, 0, b, sheet.height)) for a, b in zip(edges, edges[1:])]


def feather(im, border=16):
    """Soften the edges where a fragment meets the crop on a study sheet."""
    y, x = np.indices((im.height, im.width))
    distance = np.minimum.reduce([x, y, im.width - 1 - x, im.height - 1 - y])
    a = np.asarray(im.getchannel("A")) * np.clip(distance / border, 0, 1)
    im.putalpha(Image.fromarray(a.astype("uint8")))
    return im


def ground_tile(im, grass, index, ink_size=5):
    """A single padded, mipmapped quad in play. The paint meets the ground at y=144."""
    plant = im.crop(im.getchannel("A").point(lambda a: 255 if a > 5 else 0).getbbox())
    plant.thumbnail((138, 131), Image.Resampling.LANCZOS)
    plant = ImageEnhance.Color(plant).enhance(1.24)
    plant = ImageEnhance.Brightness(plant).enhance(1.12)
    # Keep thin stems legible without tracing a solid outline around the silhouette.
    layer = Image.new("RGBA", (160, 160))
    layer.alpha_composite(plant, ((160 - plant.width) // 2, 147 - plant.height))
    edge = Image.new("RGBA", layer.size, INK)
    edge.putalpha(layer.getchannel("A").filter(ImageFilter.MaxFilter(ink_size)).point(lambda a: a * .65))
    layer = Image.alpha_composite(edge, layer)

    # Let the actual terrain show through any painted paper shadow or little soil island.
    y, x = np.indices((160, 160))
    fade = np.clip((145 - y + 3*np.sin(x * .15 + index)) / 30, 0, 1)
    layer.putalpha(Image.fromarray((np.asarray(layer.getchannel("A")) * fade).astype("uint8")))
    result = Image.new("RGBA", layer.size, "#203420")
    shadow = np.exp(-((x - 80) / 42)**2 - ((y - 140) / 9)**2)
    result.putalpha(Image.fromarray((shadow * 144).astype("uint8")))
    result.alpha_composite(layer)
    # Tuck a few blades of local grass in front of the base. Vary the side per plate.
    tuft = grass.copy()
    tuft.thumbnail((46, 32 + 6*(index % 3)), Image.Resampling.LANCZOS)
    tuft.putalpha(tuft.getchannel("A").point(lambda a: a * .72))
    feather(tuft, 6)
    offset = (index % 2 * 2 - 1) * (12 + index * 11 % 29)
    result.alpha_composite(tuft, (80 + offset - tuft.width // 2, 148 - tuft.height))
    return result


GRASSES = [
    ("pond-marsh", (20, 224, 309, 537, 627, 849)),
    ("woodland", (28, 230, 335, 537, 631, 842)),
    ("pine-forest", (20, 228, 329, 542, 628, 844)),
    ("meadow", (25, 237, 324, 539, 633, 836)),
]


def grass_studies(zone):
    sheet, edges = GRASSES[zone]
    return [trim(plant) for plant in row(paper(sheet + "-grasses.png"), edges)]


def ground_studies(meadow, moss):
    bank = row(paper("lakeside-marshy-undergrowth.png"), [60, 360, 658, 986, 1270])
    trailing = moss.crop((472, 417, 871, 723))
    r, g, _, alpha = np.array(trailing, dtype=float).transpose(2, 0, 1)
    trailing.putalpha(Image.fromarray((alpha * np.clip((g - r + 8) / 10, 0, 1)).astype("uint8")))
    bank += [trailing, moss.crop((894, 430, 1300, 702))]

    # Recover the small trefoil study from warm paper and keep its pale blossoms.
    sorrel = Image.open(SHEETS / "undergrowth.jpg").convert("RGB").crop((851, 229, 1106, 382))
    rgb = np.array(sorrel, dtype=float)
    a = np.clip((230 - rgb[:, :, 0]) / 39, 0, 1)
    a = np.maximum(a, np.clip((rgb[:, :, 2] - 242) / 13, 0, 1))
    sorrel.putalpha(Image.fromarray((a * 255).astype("uint8")))
    spores = moss.crop((524, 140, 756, 306))
    cushion = foliage(spores, True)
    cushion.paste(spores.crop((0, 0, 160, 82)), (0, 0))
    cushion = cut(cushion, [(0, 91), (52, 0), (153, 0), (164, 57), (182, 71),
                             (195, 66), (188, 87), (226, 83), (207, 100), (231, 120),
                             (230, 160), (0, 160)])
    shade = row(paper("woodland-undergrowth.png"), [380, 530, 681, 853, 998, 1118, 1285])
    fern = paper("fern-variations.jpg")
    ferns = [fern.crop((x, y, x+404, bottom)) for y, bottom in [(55, 365), (375, 706)] for x in [62, 450, 861]]
    woodland = [feather(cushion, 32), feather(sorrel)] + shade[:3] + [shade[-1], paper("lilium-nightrider.png")] + ferns

    pine = paper("pine-undergrowth.jpg")
    needles = [pine.crop((85, 50, 456, 363))]
    needles += row(paper("pine-undergrowth.png"), [45, 402, 661, 960, 1280])
    needles[3] = paper("ghost-pipes.png").crop((491, 22, 796, 311))
    needles.append(pine.crop((885, 425, 1260, 706)))
    flowers = row(meadow, [301, 580, 784, 1034, 1272])
    # Follow BotanicalAtlas.SLOTS. Keep climbers off the ground.
    for zone, group in enumerate([bank, woodland, needles, flowers]):
        tuft = grass_studies(zone)[1]
        for plant in group:
            yield plant, tuft


def ground_stamps(atlas):
    """The last two slots share the existing mip chain with every colony."""
    y, x = np.indices((160, 160))
    shadow = Image.new("RGBA", (160, 160), "#162423")
    shadow.putalpha(Image.fromarray((np.exp(-((x-80)/41)**2 - ((y-80)/28)**2) * 139).astype("uint8")))
    atlas.alpha_composite(shadow, (640, 800))
    for zone in range(4):
        tuft = grass_studies(zone)[3]
        tuft.thumbnail((70, 68), Image.Resampling.LANCZOS)
        feather(tuft, 5)
        atlas.alpha_composite(tuft, (800 + (zone % 2)*80 + (80-tuft.width)//2,
                                     800 + (zone // 2)*80 + 74-tuft.height))


def habitat_studies(atlas):
    """Append two rows without moving any of the old plates or subtiles."""
    rush, wood, pine, field = [grass_studies(i) for i in range(4)]
    clover = field[0].crop((0, field[0].height - 61, field[0].width, field[0].height))
    y, x = np.indices((clover.height, clover.width))
    fade = np.clip((y - 23 + 9*np.sin(x*.08)) / 12, 0, 1)
    clover.putalpha(Image.fromarray((np.asarray(clover.getchannel("A")) * fade).astype("uint8")))
    grasses = [rush[0], rush[2], wood[0], wood[4], pine[0], field[2], feather(clover, 10)]
    studies = [ground_tile(im, grasses[i], i) for i, im in enumerate(grasses)]
    studies.append(ground_tile(paper("kiara-sanctuary.jpg").crop((646, 885, 811, 1092)), field[1], 7))
    studies.append(ground_tile(paper("bog-lantern-iris.png"), rush[1], 8))
    lily = trim(paper("nymphaea-ghost-waterlily.png"))
    lily.thumbnail((146, 136), Image.Resampling.LANCZOS)
    pad = Image.new("RGBA", (160, 160))
    pad.alpha_composite(lily, ((160-lily.width)//2, (160-lily.height)//2))
    studies.append(rim(ImageEnhance.Color(pad).enhance(1.25), 3))
    # The hanging spray on the left is free of the painted host.
    vine = paper("ampelopsis.png").crop((80, 48, 312, 329))
    vine = cut(vine, [(0, 0), (209, 0), (213, 58), (197, 75), (211, 120),
                      (232, 116), (232, 134), (215, 139), (221, 154), (193, 186),
                      (160, 205), (151, 230), (127, 255), (126, 281), (0, 281)])
    studies.append(tile(vine))
    studies.append(ground_tile(cranberry(), pine[1], 11, 3))
    studies.append(ground_tile(rose(), wood[1], 12, 3))
    studies.append(vine_portrait(ivy()))
    pad = Image.new("RGBA", (160, 160))
    pad.alpha_composite(arrowhead().resize(pad.size, Image.Resampling.LANCZOS))
    studies.append(pad)
    for i, study in enumerate(studies):
        atlas.alpha_composite(study, (160*(i % 6), 960 + 160*(i // 6)))


def tucked_seed():
    """Lowered eyelids with just a trace of ember underneath."""
    seed = ImageEnhance.Color(Image.open(ART / "materials/red.png").convert("RGBA")).enhance(.72)
    brush = ImageDraw.Draw(seed)
    for x in (31, 57):
        brush.ellipse((x-5, 42, x+5, 52), "#622937")
        brush.ellipse((x-4, 46, x+4, 50), "#ee9563")
        brush.line((x-5, 45, x+5, 45), "#462533", 2)
        brush.ellipse((x-2, 47, x+1, 49), "#ffd7a0")
    save("materials/tucked", seed)


def main():
    tucked_seed()
    meadow = paper("red-and-meadow.png")
    bloom(meadow)
    moss = paper("moss-study.jpg")
    atlas = Image.new("RGBA", (960, 1440))
    ground = list(ground_studies(meadow, moss))
    assert len(ground) == 29
    subjects = [ground_tile(plant, grass, i) for i, (plant, grass) in enumerate(ground)]
    subjects += [vine_portrait(im) for im in climbers(moss)]
    subjects.append(tile(moss.crop((58, 442, 442, 718))))
    for i, subject in enumerate(subjects):
        atlas.alpha_composite(subject, (160*(i%6), 160*(i//6)))
    ground_stamps(atlas)
    habitat_studies(atlas)
    save("flora/botany", atlas)
    charged = paper("seeds-cultist-mode.jpg").crop((512, 243, 832, 540))
    charged.paste((0, 0, 0, 0), (0, 0, 93, 100))
    charged.paste((0, 0, 0, 0), (225, 0, 320, 83))
    for x in (123, 197):
        glow = Image.new("RGBA", charged.size)
        ImageDraw.Draw(glow).ellipse((x-27, 113, x+27, 167), "#ffbd1588")
        charged.alpha_composite(glow.filter(ImageFilter.GaussianBlur(7)))
        eye = ImageDraw.Draw(charged)
        eye.ellipse((x-17, 122, x+17, 157), "#a24b19")
        eye.ellipse((x-14, 125, x+14, 154), "#ffde4f")
        eye.ellipse((x-10, 128, x+10, 150), "#fffbd9")
    save("materials/charged", charged, 120)


if __name__ == "__main__":
    main()
