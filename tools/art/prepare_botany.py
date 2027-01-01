"""Prepare 10B sheets at 4–5x game size. Run from any directory with Pillow and NumPy."""
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
import numpy as np
from prepare_bank_art import SHEETS, save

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
    save("flora/climbers", atlas)
    return tips


def row(sheet, edges):
    return [sheet.crop((a, 0, b, sheet.height)) for a, b in zip(edges, edges[1:])]


def main():
    meadow = paper("red-and-meadow.png")
    bloom(meadow)
    moss = paper("moss-study.jpg")
    bank = row(paper("lakeside-marshy-undergrowth.png"), [60, 360, 658, 986, 1270])
    bank += [moss.crop(box) for box in [(472, 417, 871, 723), (894, 430, 1300, 702)]]
    shade = row(paper("woodland-undergrowth.png"), [53, 231, 380, 530, 681, 853, 998, 1118, 1285])
    shade[1].paste((0, 0, 0, 0), (0, 161, 25, 274))
    fern = paper("fern-variations.jpg")
    ferns = [fern.crop((x, y, x+404, bottom)) for y, bottom in [(55, 365), (375, 706)] for x in [62, 450, 861]]
    pine = paper("pine-undergrowth.jpg")
    needles = [pine.crop((85, 50, 456, 363))]
    needles += row(paper("pine-undergrowth.png"), [45, 402, 661, 960, 1280])
    needles.append(pine.crop((885, 425, 1260, 706)))
    # Match Botany.SPECIES, then the four Book illustrations and shoreline stone.
    subjects = bank + shade[:5] + [shade[7], shade[5]] + ferns + needles
    subjects += row(meadow, [301, 580, 784, 1034, 1272])
    subjects += climbers(moss) + [moss.crop((58, 442, 442, 718))]
    atlas = Image.new("RGBA", (960, 960))
    for i, subject in enumerate(subjects):
        atlas.alpha_composite(tile(subject), (160*(i%6), 160*(i//6)))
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
