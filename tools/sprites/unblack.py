"""Gives a sheet that arrived on solid black (a picture sent through the chat) its transparency back, so
find_parts.py and build.py can cut it. A sheet that's transparent already doesn't need this.

    python tools/sprites/unblack.py <sheet.png> <out.png> --poses 345 [--lit 32] [--strong 110] [--dim 21] [--holes 120]

What's bright is solid. A black outline is kept: it's a thin line between two bright areas, or on an open edge
the dark just inside the faint rim of light the sheets have round every body. Haze becomes see-through light.
Dark cloth and small black holes are filled in the pose row only (above --poses), since the effects' rings are
really empty. Look at the result on a light ground before cutting it.
"""

from __future__ import annotations

import argparse

import numpy as np
from PIL import Image, ImageDraw

from sheetlib import label_parts

# How far an outline reaches from what it goes round, and half the widest gap that still counts as a line.
OUTLINE_REACH = 4
LINE_HALF = 3
# The rim of light outside an outline is brighter than this.
RIM = 12
# Haze stays under the cut's alpha (128).
HAZE_MOST = 0.45


def grow(mask: np.ndarray, radius: int) -> np.ndarray:
    """The mask grown by a disk."""
    out = mask.copy()
    height, width = mask.shape
    for dy in range(-radius, radius + 1):
        for dx in range(-radius, radius + 1):
            if (dx or dy) and dx * dx + dy * dy <= radius * radius + radius * 0.5:
                out[max(dy, 0) : height + min(dy, 0), max(dx, 0) : width + min(dx, 0)] |= mask[
                    max(-dy, 0) : height + min(-dy, 0), max(-dx, 0) : width + min(-dx, 0)
                ]
    return out


def shrink(mask: np.ndarray, radius: int) -> np.ndarray:
    return ~grow(~mask, radius)


def spread(seed: np.ndarray, within: np.ndarray) -> np.ndarray:
    """Everything in `within` that's joined to `seed`."""
    current = seed & within
    while True:
        grown = grow(current, 1) & within
        if (grown == current).all():
            return current
        current = grown


def outside_of(wall: np.ndarray) -> np.ndarray:
    """What the sheet's edge reaches without crossing the wall."""
    image = Image.fromarray(np.pad(np.where(wall, 255, 0).astype(np.uint8), 1))
    ImageDraw.floodfill(image, (0, 0), 128)
    return np.asarray(image)[1:-1, 1:-1] == 128


def small_holes(solid: np.ndarray, most: int) -> np.ndarray:
    holes = ~solid & ~outside_of(solid)
    rgba = np.zeros(holes.shape + (4,), np.uint8)
    rgba[..., 3] = holes * 255
    labels, parts = label_parts(rgba, 0, 0)
    small = np.zeros(len(parts) + 1, bool)
    for part in parts:
        small[part.id] = part.pixels <= most
    return small[labels]


def unblack(rgb: np.ndarray, poses: int, lit: int, strong: int, dim: int | None, holes: int) -> np.ndarray:
    rgb = rgb.astype(float)
    light = rgb.max(axis=2)
    # The rim outside an outline isn't joined to anything bright, so it's left out here.
    solid = spread(light >= strong, light > lit)
    if dim is not None:
        # Broad dim cloth that black lines shut off from the bright parts.
        cloth = (light > dim) & ~solid
        cloth[poses:] = False
        solid |= spread(shrink(cloth, LINE_HALF), cloth)
    rest = ~solid
    seam = rest & ~grow(shrink(rest, LINE_HALF + 1), LINE_HALF + 1)
    rim = rest & (light > RIM) & ~grow(solid, 2)
    edge = rest & grow(solid, OUTLINE_REACH) & (light <= lit) & grow(rim, OUTLINE_REACH)
    solid = solid | seam | edge
    solid[:poses] |= small_holes(solid[:poses], holes)

    alpha = np.where(solid, 1, np.clip(light / 255, 0, HAZE_MOST))
    out = np.zeros(light.shape + (4,))
    out[..., :3] = np.clip(rgb / np.maximum(alpha, 1e-6)[..., None], 0, 255)
    out[..., 3] = alpha * 255
    return out.round().astype(np.uint8)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("sheet")
    parser.add_argument("out")
    parser.add_argument("--poses", type=int, required=True, help="the first row of pixels below the poses")
    parser.add_argument("--lit", type=int, default=32, help="brighter than this is solid, if joined to something strong")
    parser.add_argument("--strong", type=int, default=110, help="as bright as this is solid; lower it for a dark sheet")
    parser.add_argument("--dim", type=int, default=None, help="dark cloth in the poses is brighter than this")
    parser.add_argument("--holes", type=int, default=120, help="the biggest black hole in a pose to fill, in pixels")
    args = parser.parse_args()
    sheet = np.asarray(Image.open(args.sheet).convert("RGB"))
    Image.fromarray(unblack(sheet, args.poses, args.lit, args.strong, args.dim, args.holes)).save(args.out)


if __name__ == "__main__":
    main()
