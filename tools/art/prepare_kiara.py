"""Cut Kiara's resting pose and alert portrait from the supplied sanctuary study."""
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
import numpy as np
from prepare_bank_art import SHEETS, cut, save


def main():
    study = Image.open(SHEETS / "kiara-sanctuary.jpg").convert("RGBA")
    rest = study.crop((45, 60, 345, 260))
    # The sleeping sketch has a clean white surround. Keep the fine outer hairs.
    alpha = np.clip((236 - np.asarray(rest.convert("L"), dtype=float)) / 122, 0, 1)
    edge = np.asarray(rest.convert("L").filter(ImageFilter.MaxFilter(3))) > 225
    rest.paste("#3b3532", mask=Image.fromarray(edge & (np.asarray(rest.convert("L")) > 149)))
    rest.putalpha(Image.fromarray((255 * alpha).astype("uint8")))
    rest = ImageEnhance.Color(rest).enhance(1.08)
    # Recolour the tucked toes in place, preserving the original ink. Keep the
    # two patches separate so the pose can attach each to its anatomical paw.
    def straw(path):
        mask = Image.new("L", rest.size)
        ImageDraw.Draw(mask).polygon([(x-45, y-60) for x, y in path], 255)
        mask = mask.filter(ImageFilter.GaussianBlur(0.8))
        values = np.asarray(rest.convert("L"))
        paint = np.stack([np.interp(values, [25, 53, 80, 115, 165], channel) for channel in
                          [(45, 150, 216, 242, 255), (38, 121, 183, 216, 238), (32, 84, 127, 161, 204)]], 2)
        patched = rest.copy()
        patched.paste(Image.fromarray(paint.astype("uint8")), mask=mask)
        return patched

    front = straw([(122, 225), (137, 222), (143, 224), (148, 222), (156, 227), (159, 227),
                    (154, 231), (151, 235), (145, 238), (131, 239), (122, 235)])
    back = straw([(195, 212), (197, 208), (201, 208), (203, 209),
                  (205, 212), (203, 215), (199, 216), (196, 215)])
    # Soft cream below the muzzle. The moving paw highlights live on the rig.
    ink = Image.new("RGBA", rest.size)
    pen = ImageDraw.Draw(ink)
    pen.polygon([(104, 161), (116, 160), (124, 161), (132, 158), (128, 164),
                 (119, 166), (113, 165)], "#ffe1babc")
    rest.alpha_composite(ink.filter(ImageFilter.GaussianBlur(1)))

    head = study.crop((210, 350, 490, 640))
    head = cut(head, [(20, 91), (19, 67), (22, 39), (30, 17), (36, 12), (50, 16),
                      (91, 65), (104, 75), (116, 71), (126, 75), (139, 69), (151, 75),
                      (177, 88), (194, 77), (230, 65), (266, 54), (265, 89), (259, 111),
                      (248, 139), (239, 144), (243, 155), (231, 171), (235, 184),
                      (225, 194), (234, 202), (214, 211), (223, 214), (194, 237),
                      (156, 251), (135, 268), (119, 277), (99, 274), (81, 259),
                      (51, 239), (40, 225), (26, 210), (16, 189), (26, 190),
                      (13, 172), (20, 172), (11, 151), (17, 143), (14, 133)])
    head.putalpha(Image.fromarray(np.minimum(np.asarray(head.getchannel("A")),
        np.where(np.asarray(head.convert("L")) > 223, 0, 255)).astype("uint8")))
    head = ImageEnhance.Color(head).enhance(1.12)
    for x, y in [(77, 181), (164, 198)]:
        eye = head.crop((x-20, y-18, x+20, y+18))
        mask = Image.new("L", eye.size)
        ImageDraw.Draw(mask).ellipse((5, 4, 34, 32), 255)
        head.paste(ImageEnhance.Brightness(eye).enhance(1.23), (x-20, y-18), mask)

    # The alert study's pale forefoot is well defined. Leave the tail
    # and both hind legs out of this crop and articulate them independently.
    paw = cut(study.crop((228, 624, 318, 704)), [
        (6, 32), (9, 17), (21, 8), (38, 4), (52, 9), (62, 20), (73, 34),
        (82, 48), (78, 63), (61, 70), (40, 66), (31, 55), (20, 53)])
    paw = ImageEnhance.Color(paw).enhance(.82)
    gold = np.array(paw)
    gold[:, :, 1] = np.minimum(255, gold[:, :, 1].astype(float) * 1.09)
    paw = Image.fromarray(gold)

    # A separate dark foot below the body has three clean toes. Reuse only
    # that silhouette. The far hind paw carries one small straw-coloured fleck.
    foot = cut(study.crop((400, 731, 490, 801)), [
        (4, 44), (9, 32), (15, 24), (23, 19), (36, 16), (54, 10),
        (70, 7), (84, 12), (86, 38), (83, 49), (66, 56), (50, 66),
        (41, 67), (33, 64), (24, 67), (16, 64), (11, 58), (6, 55)])
    fleck = Image.new("L", foot.size)
    ImageDraw.Draw(fleck).polygon([(23, 39), (29, 34), (34, 31), (41, 32), (45, 35),
                                   (46, 44), (40, 48), (34, 50), (26, 47)], 255)
    spotted_foot = foot.copy()
    spotted_foot.paste("#edd29b", mask=fleck.filter(ImageFilter.GaussianBlur(1.5)))

    # A continuous sample from the back, wide enough to shade the whole
    # arched spine. Keep the fur opaque all the way to the silhouette.
    flank = study.crop((477, 505, 626, 648))
    asleep = cut(rest, [(6, 95), (52, 82), (68, 67), (88, 54), (116, 18),
                        (130, 44), (139, 72), (149, 88), (146, 120), (139, 147),
                        (128, 163), (110, 166), (76, 163), (48, 148), (8, 117)])
    sheet = Image.new("RGBA", (600, 448))
    sheet.alpha_composite(asleep.crop((4, 15, 151, 168)), (0, 206))
    sheet.alpha_composite(foot, (505, 304))
    sheet.alpha_composite(spotted_foot, (164, 359))
    sheet.alpha_composite(front.crop((72, 159, 122, 185)), (310, 310))
    sheet.alpha_composite(back.crop((140, 141, 173, 164)), (370, 310))
    sheet.alpha_composite(paw, (414, 306))
    sheet.alpha_composite(rest)
    sheet.alpha_composite(head, (310, 0))
    sheet.alpha_composite(flank.resize((149, 80), Image.Resampling.LANCZOS), (0, 364))
    ribs = rest.crop((119, 0, 269, 127))
    y, x = np.indices((127, 150))
    fade = np.clip(np.minimum.reduce([x, 149 - x, 110 - y]) / 33, 0, 1)
    ribs.putalpha(Image.fromarray((np.asarray(ribs.getchannel("A")) * fade).astype("uint8")))
    sheet.alpha_composite(ribs, (154, 210))
    save("fauna/kiara", sheet)


if __name__ == "__main__":
    main()
