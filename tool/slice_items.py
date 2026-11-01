"""Cut item art and eating frames from tool/sheets/sheet1.png and sheet2.png.

Usage: python3 tool/slice_items.py [--preview out.png]
Output: assets/items/*.png (one per item), assets/sprites/eat_1_beans_12.png
Background (blue grid paper) is removed by flood fill from the crop edges.
Coordinates are sheet pixels (1024 x 559): (x0, x1, y0, y1).
"""
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SHEETS = ROOT / "tool" / "sheets"
ITEMS = ROOT / "assets" / "items"
SPRITES = ROOT / "assets" / "sprites"

# display coords on the 2x previews map to sheet coords with this factor
K = 0.512


def top(x0, x1, y0, y1):
    return (round(x0 * K), round(x1 * K), round(y0 * K), round(y1 * K))


def bot(x0, x1, y0, y1):
    return (round(x0 * K), round(x1 * K), 280 + round(y0 * K), 280 + round(y1 * K))


ROW_A = [32, 230, 425, 617, 806, 1000, 1195, 1387, 1577, 1770, 1965]
ACC = {  # name: cell index in row A
    "hat_bucket": 0, "glasses": 1, "cool_set": 2, "backpack": 3, "hat_party": 4,
    "jacket": 5, "necklace": 6, "flower": 7, "jacket_glasses": 8, "feather": 9,
}
ITEM_CELLS = {}
for n, i in ACC.items():
    ITEM_CELLS[n] = ("sheet1", top(ROW_A[i] + 6, ROW_A[i + 1] - 6, 98 if n == "feather" else 78, 246))

CANS = [32, 230, 425, 620, 806]
for n, i in {"can_closed": 0, "can_open": 1, "can_spoon": 2, "can_empty": 3}.items():
    ITEM_CELLS[n] = ("sheet1", top(CANS[i] + 6, CANS[i + 1] - 6, 335, 500))

PIZ = [32, 232, 432, 632]
for n, i in {"pizza_bite": 0, "pizza_chew": 1, "pizza_last": 2}.items():
    ITEM_CELLS[n] = ("sheet1", bot(PIZ[i] + 6, PIZ[i + 1] - 6, 295, 475))

FART = [1400, 1600, 1800, 1965]
for n, i in {"fart_rumble": 0, "fart_phoot": 1, "fart_fade": 2}.items():
    ITEM_CELLS[n] = ("sheet1", bot(FART[i] + 6, FART[i + 1] - 6, 415 if i == 0 else 295, 475))

# tickle hand with feather (4 frames), sheet1 bottom row 1
HAND = [32, 230, 425, 617, 806]
for n, i in {"tickle_caution": 0, "tickle_build": 2, "tickle_giggle": 3}.items():
    ITEM_CELLS[n] = ("sheet1", bot(HAND[i] + 4, HAND[i + 1] - 4, 38, 192))

# sheet2: whole pizza, slices taken, crusts, HA HA bubble (sheet coords from the 1024 px view)
ITEM_CELLS["pizza_whole"] = ("sheet2", (514, 609, 174, 252))
ITEM_CELLS["pizza_half"] = ("sheet2", (614, 708, 174, 252))
ITEM_CELLS["pizza_crusts"] = ("sheet2", (714, 804, 174, 252))
ITEM_CELLS["haha"] = ("sheet2", (420, 508, 300, 372))

# eating otter frames, in play order
EAT_ROW1 = [806, 1000, 1195, 1387, 1577, 1770, 1965]
EAT_ROW2 = [806, 1000, 1195, 1387, 1577, 1770, 1965]
EAT_FRAMES = []
for i in range(6):
    EAT_FRAMES.append(("sheet1", top(EAT_ROW1[i] + 2, EAT_ROW1[i + 1] - 2, 335, 502)))
for i in range(6):
    EAT_FRAMES.append(("sheet1", bot(EAT_ROW2[i] + 2, EAT_ROW2[i + 1] - 2, 20, 195)))


def is_paper(px):
    r, g, b = int(px[0]), int(px[1]), int(px[2])
    return r > 190 and g > 200 and b > 210 and b >= r - 2 and (b - r) < 40 and max(r, g, b) - min(r, g, b) < 45


def cut(img, box):
    x0, x1, y0, y1 = box
    crop = np.array(img.crop((x0, y0, x1, y1)).convert("RGBA"))
    h, w = crop.shape[:2]
    paper = np.zeros((h, w), bool)
    for y in range(h):
        for x in range(w):
            paper[y, x] = is_paper(crop[y, x])
    bg = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if paper[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if paper[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and paper[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))
    # eat one pixel of light fringe next to the background
    fringe = np.zeros_like(bg)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        shifted = np.roll(bg, (dy, dx), (0, 1))
        fringe |= shifted
    light = crop[:, :, :3].min(axis=2) > 170
    bg |= fringe & light & ~bg
    crop[bg, 3] = 0
    # drop tiny specks (leftover label letters)
    from scipy import ndimage
    lab, n = ndimage.label(crop[:, :, 3] > 0, structure=np.ones((3, 3)))
    if n:
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        for i, sz in enumerate(sizes, start=1):
            if sz < 40:
                crop[lab == i, 3] = 0
    return Image.fromarray(crop)


def trim(im, pad=2):
    a = np.array(im)[:, :, 3]
    ys, xs = np.nonzero(a > 20)
    if len(xs) == 0:
        return im
    return im.crop((max(xs.min() - pad, 0), max(ys.min() - pad, 0),
                    min(xs.max() + 1 + pad, im.width), min(ys.max() + 1 + pad, im.height)))


def main():
    sheets = {n: Image.open(SHEETS / f"{n}.png").convert("RGB") for n in ("sheet1", "sheet2")}
    ITEMS.mkdir(parents=True, exist_ok=True)
    made = {}
    for name, (sheet, box) in ITEM_CELLS.items():
        im = trim(cut(sheets[sheet], box))
        im.save(ITEMS / f"{name}.png")
        made[name] = im

    # eating strip: scale 1.2, equal frames, feet on the bottom edge, centred
    cuts = [trim(cut(sheets[s], b)) for s, b in EAT_FRAMES]
    scale = 1.2
    cuts = [c.resize((round(c.width * scale), round(c.height * scale)), Image.NEAREST) for c in cuts]
    fw = max(c.width for c in cuts) + 8
    fh = max(c.height for c in cuts) + 4
    strip = Image.new("RGBA", (fw * len(cuts), fh), (0, 0, 0, 0))
    for i, c in enumerate(cuts):
        strip.paste(c, (i * fw + (fw - c.width) // 2, fh - c.height - 2), c)
    strip.save(SPRITES / f"eat_1_beans_{len(cuts)}.png")
    print("items:", len(made), "eat strip", strip.size)

    if "--preview" in sys.argv:
        out = Path(sys.argv[sys.argv.index("--preview") + 1])
        names = list(made)
        cols = 8
        cell = 130
        rows = (len(names) + cols - 1) // cols + 2
        sheet = Image.new("RGBA", (cols * cell, rows * cell), (247, 161, 191, 255))
        for i, n in enumerate(names):
            im = made[n]
            s = min(1.0, (cell - 10) / max(im.size))
            im2 = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))))
            sheet.paste(im2, ((i % cols) * cell + 5, (i // cols) * cell + 5), im2)
        y = ((len(names) + cols - 1) // cols) * cell
        st = strip.copy()
        s = min(1.0, cols * cell / st.width)
        st = st.resize((round(st.width * s), round(st.height * s)))
        sheet.paste(st, (0, y), st)
        sheet.save(out)


if __name__ == "__main__":
    main()
