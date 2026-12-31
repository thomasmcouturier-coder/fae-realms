"""Bake the isolated bank's PNGs. Coordinates below are on the original 1344x756 sheets."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops

ROOT = Path(__file__).resolve().parents[2]
SHEETS = ROOT / "my_assets/inspo/character-designs"
ART = ROOT / "art"


def save(name, image, width=None):
    path = ART / (name + ".png")
    path.parent.mkdir(parents=True, exist_ok=True)
    if width:
        image = image.resize((width, round(image.height * width / image.width)), Image.Resampling.LANCZOS)
    image.save(path)


def extract(name, gaps=()):
    rgb = Image.open(SHEETS / (name + ".jpg")).convert("RGB")
    assert rgb.size == (1344, 756)
    pixels = np.asarray(rgb)
    paper = (pixels.min(2) >= 232) & (np.ptp(pixels, axis=2) < 22)
    # A one-pixel apron connects ALL sheet edges before any cropping.
    mask = Image.fromarray(np.pad(paper.astype("uint8"), 1, constant_values=1)).copy()
    ImageDraw.floodfill(mask, (0, 0), 2)
    for x, y in gaps:  # Only reviewed pockets of paper within the broadleaf scene.
        assert mask.getpixel((x + 1, y + 1)) in (1, 2)
        ImageDraw.floodfill(mask, (x + 1, y + 1), 2)
    outside = np.asarray(mask)[1:-1, 1:-1] == 2
    rim = np.asarray(Image.fromarray(outside).convert("L").filter(ImageFilter.MaxFilter(5))) > 0
    # Recover fractional coverage against white only along exposed ink edges.
    alpha = np.ones(paper.shape, dtype=np.float32)
    alpha[rim] = np.clip((255.0 - pixels.min(2)[rim]) / 186, 0, 1)
    alpha[outside] = 0
    clean = 255 - (255.0 - pixels) / np.maximum(alpha[:, :, None], 0.01)
    rgba = Image.fromarray(clean.clip(0, 255).astype("uint8"))
    rgba.putalpha(Image.fromarray((alpha * 255).astype("uint8")))
    return rgba


def cut(image, points):
    mask = Image.new("L", image.size)
    ImageDraw.Draw(mask).polygon(points, 255)
    result = image.copy()
    result.putalpha(ImageChops.multiply(mask, image.getchannel("A")))
    return result


def flowers():
    seeds = extract("seeds-basic")
    red = cut(seeds, [(540, 240), (804, 240), (804, 541), (718, 534), (694, 541),
                      (650, 542), (628, 535), (540, 540)])
    # Reinforce the two original ink dots so they survive reduction to 22 px.
    for x in (635, 709):
        ImageDraw.Draw(red).ellipse((x-12, 370, x+12, 395), "#552136")
    save("materials/red", red.crop((545, 248, 798, 543)), 88)
    save("materials/moonbell", seeds.crop((932, 193, 1155, 541)), 80)
    sheet = extract("flowers-seedstates")
    bloom = sheet.crop((110, 218, 318, 510))
    save("flora/red", bloom, 156)
    # Only petals take a warm charge tint. Exclude the gold centre and foliage.
    rgb = np.asarray(bloom)
    y, x = np.indices(rgb.shape[:2])
    petals = (rgb[:, :, 0] > rgb[:, :, 1]) & ((x-114)**2 + (y-91)**2 > 34**2)
    accents = bloom.copy()
    accents.putalpha(Image.fromarray(np.where(petals, rgb[:, :, 3], 0).astype("uint8")))
    save("flora/petals", accents, 156)
    bell = cut(sheet, [(400, 230), (640, 230), (640, 355), (608, 366), (588, 372), (571, 369),
                       (563, 370), (550, 386), (528, 394), (501, 381), (501, 511), (400, 511)])
    # Replace the white-backed halo and floating sparks with a short gold stamen.
    pen = ImageDraw.Draw(bell)
    pen.polygon([(560, 371), (589, 368), (571, 378)], '#756792')
    pen.line([(569, 370), (575, 384)], "#bc864c", 7)
    pen.ellipse((570, 378, 582, 390), "#ffdf94", "#b27950", 2)
    save("flora/moonbell", bell.crop((404, 237, 632, 511)), 171)


def trim_foliage(wood):
    rgba = np.array(wood)
    foliage = rgba[:, :, 1] > rgba[:, :, 0]
    rgba[foliage, 3] = 0
    return Image.fromarray(rgba)


def broadleaf():
    tree = extract("image_20e51d3b", [(239, 405), (343, 406), (380, 440)])
    # Trace the shared edge of the right crown, then the scalloped underside.
    cap = cut(tree, [(128, 98), (421, 98), (418, 226), (418, 234), (432, 245),
                     (442, 261), (447, 284), (444, 307), (434, 328), (416, 341), (397, 347),
                     (371, 344), (349, 339), (327, 336), (300, 322), (273, 316),
                     (258, 329), (234, 337), (208, 344), (181, 349), (133, 332)])
    save("flora/crown", cap.crop((134, 104, 450, 352)))
    wood = cut(tree, [(209, 333), (226, 328), (237, 350), (230, 330), (247, 320),
                      (255, 350), (272, 372), (269, 306), (315, 308), (317, 375),
                      (337, 355), (353, 330), (365, 331), (357, 351), (370, 335),
                      (376, 343), (364, 361), (340, 381), (328, 401), (328, 443),
                      (332, 503), (338, 523), (352, 542), (368, 552), (371, 560),
                      (338, 558), (333, 554), (340, 571), (329, 575), (304, 565),
                      (293, 563), (282, 572), (264, 570), (269, 555), (235, 562),
                      (229, 559), (235, 550), (258, 532), (268, 504), (272, 447),
                      (273, 416), (265, 393), (250, 378), (224, 364)])
    hollow = tree.crop((287, 430, 318, 483))
    eyes = Image.new("RGBA", hollow.size)
    for x in (11, 20):
        box = (x-4, 27, x+4, 35)
        eyes.paste(hollow.crop(box), box)
        ImageDraw.Draw(hollow).ellipse(box, "#756051")
    save("flora/eyes", eyes)
    save("flora/hollow", hollow)
    ImageDraw.Draw(wood).rectangle((288, 431, 316, 481), "#604a44")
    trunk = wood.crop((200, 298, 380, 506))
    save("flora/trunk", trim_foliage(trunk))
    save("flora/roots", trim_foliage(wood.crop((200, 499, 380, 579))))
    # A separate pendulous shoot. The loop's other end belongs to the crown.
    vine = cut(tree, [(190, 335), (199, 335), (196, 393), (207, 404),
                      (207, 447), (198, 449), (188, 449), (174, 436), (189, 389), (189, 361)])
    save("flora/vine", vine.crop((174, 335, 208, 449)))


def small_art():
    # Original supporting pieces drawn in the character palette.
    ink = "#302936"
    sapling = Image.new("RGBA", (136, 164))
    pen = ImageDraw.Draw(sapling)
    for colour, width in [(ink, 16), ("#97614d", 8)]:
        pen.line([(65, 141), (76, 103), (59, 66), (68, 31)], colour, width, joint="curve")
    for points in [[(62, 68), (35, 66), (12, 50), (6, 20), (33, 23), (55, 39)],
                   [(72, 89), (80, 61), (102, 46), (130, 43), (121, 74), (98, 91)],
                   [(64, 40), (64, 21), (79, 7), (100, 4), (93, 25), (77, 39)]]:
        pen.polygon(points, "#689961")
        pen.polygon(points[:4], "#bfd878")
        pen.line(points+[points[0]], ink, 5, joint="curve")
        pen.line([points[0], points[3]], "#3c5a44", 3)
    pen.ellipse((41, 119, 91, 155), "#845446", ink, 6)
    for x in (45, 60, 76):
        pen.line([(x+8, 136), (x, 150), (x-5, 159)], ink, 5)
    save("materials/sapling", sapling)
    dew = Image.new("RGBA", (80, 104))
    pen = ImageDraw.Draw(dew)
    pen.ellipse((4, 27, 76, 100), "#9385e9", "#342c55", 6)
    pen.polygon([(7, 50), (39, 3), (72, 50)], "#342c55")
    pen.polygon([(12, 55), (39, 15), (67, 55)], "#81cfed")
    pen.ellipse((11, 36, 68, 85), "#81cfed")
    pen.arc((18, 40, 61, 86), 164, 273, "#fff9ce", 9)
    pen.ellipse((48, 66, 58, 76), "#f6f5ff")
    save("materials/dew", dew)
    bud = Image.new("RGBA", (60, 86))
    pen = ImageDraw.Draw(bud)
    facets = [(29, 3), (55, 31), (50, 60), (29, 82), (8, 60), (4, 31)]
    pen.polygon(facets, "#899aae")
    pen.polygon([facets[0], facets[1], (27, 60), facets[-1]], "#d3d8c9")
    pen.polygon([facets[0], (27, 60), facets[-1]], "#abbfbf")
    pen.line(facets + [facets[0]], "#383241", 7, joint="curve")
    save("flora/crystal", bud)


if __name__ == "__main__":
    small_art()
    flowers()
    broadleaf()
