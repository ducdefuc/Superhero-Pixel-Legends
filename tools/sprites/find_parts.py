"""Finds the separate pictures on a sprite sheet and saves a debug image with each one boxed and
numbered. Use the numbers in heroes.json to say which picture is which frame.

    python tools/sprites/find_parts.py <sheet.png> <debug-out.png> [--alpha 40] [--dilate 3] [--min-pixels 60]
"""

from __future__ import annotations

import argparse
import json

from PIL import Image, ImageDraw

from sheetlib import label_parts, load_rgba


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("sheet")
    parser.add_argument("debug_out")
    parser.add_argument("--alpha", type=int, default=40)
    parser.add_argument("--dilate", type=int, default=3)
    parser.add_argument("--min-pixels", type=int, default=60)
    args = parser.parse_args()

    rgba = load_rgba(args.sheet)
    _, parts = label_parts(rgba, args.alpha, args.dilate)
    parts = [p for p in parts if p.pixels >= args.min_pixels]

    image = Image.new("RGBA", (rgba.shape[1], rgba.shape[0]), (60, 60, 70, 255))
    image.alpha_composite(Image.fromarray(rgba))
    scale = 2 if rgba.shape[1] < 800 else 1
    if scale > 1:
        image = image.resize((image.width * scale, image.height * scale), Image.NEAREST)
    draw = ImageDraw.Draw(image)
    for part in parts:
        box = (part.x0 * scale, part.y0 * scale, part.x1 * scale - 1, part.y1 * scale - 1)
        draw.rectangle(box, outline=(255, 60, 60, 255), width=1)
        draw.text((box[0] + 2, box[1] + 1), str(part.id), fill=(255, 255, 0, 255), stroke_width=2, stroke_fill=(0, 0, 0, 255))
    image.save(args.debug_out)

    print(json.dumps([{"id": p.id, "box": [p.x0, p.y0, p.x1, p.y1], "pixels": p.pixels} for p in parts]))


if __name__ == "__main__":
    main()
