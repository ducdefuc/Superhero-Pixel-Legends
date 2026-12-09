"""Crops chosen parts of a hero sheet into one labelled preview image, to pick ultimate pieces.

    python tools/sprites/crop_parts.py <sheet> <out.png> <alpha> <dilate> <zoom> 12 15 54+55+63

Part numbers come from find_parts.py with the same alpha and dilate. "a+b" shows parts merged into
one picture, the way a list of part numbers in heroes.json merges them. Each tile is labelled with
its parts and its size in sheet pixels.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sheetlib import label_parts, load_rgba  # noqa: E402

PAD = 8


def main() -> None:
    if len(sys.argv) < 7:
        sys.exit(__doc__)
    sheet, out = sys.argv[1], sys.argv[2]
    alpha, dilate, zoom = int(sys.argv[3]), int(sys.argv[4]), float(sys.argv[5])
    groups = [[int(x) for x in arg.split("+")] for arg in sys.argv[6:]]

    rgba = load_rgba(sheet)
    labels, _parts = label_parts(rgba, alpha, dilate)
    tiles = []
    for ids in groups:
        mask = np.isin(labels, ids)
        ys, xs = np.nonzero(mask)
        if len(ys) == 0:
            sys.exit(f"No part numbered {'+'.join(map(str, ids))} on this sheet")
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        crop = rgba[y0:y1, x0:x1].copy()
        crop[~mask[y0:y1, x0:x1]] = 0
        image = Image.fromarray(crop)
        size = (max(1, int(image.width * zoom)), max(1, int(image.height * zoom)))
        image = image.resize(size, Image.NEAREST)
        tiles.append((f"{'+'.join(map(str, ids))} {x1 - x0}x{y1 - y0}", image))

    width = sum(tile.width for _, tile in tiles) + PAD * (len(tiles) + 1)
    height = max(tile.height for _, tile in tiles) + 30
    canvas = Image.new("RGBA", (width, height), (40, 40, 50, 255))
    draw = ImageDraw.Draw(canvas)
    x = PAD
    for name, tile in tiles:
        canvas.alpha_composite(tile, (x, 22))
        draw.text((x, 4), name, fill=(255, 255, 0, 255))
        x += tile.width + PAD
    canvas.save(out)


if __name__ == "__main__":
    main()
