"""Draws the plain egg (the one in the bag and the drop, before it's hatched): the owner's eggs sheet
has one egg per rarity and no plain one. Codex's look (2026-12-10): the Rare egg's rounded shape, warm
ivory with pale cream shading, a muted taupe paw print, a smooth shell and a bare, rounded base. It's
a stand-in until the owner draws one: save a drawing over src/assets/Pets/egg_plain.png and cut again.

    python tools/sprites/plain_egg.py

The paw is the Rare egg's own paw, so it matches the other eggs. The egg is drawn on a coarse grid
(PIXEL sheet pixels to a square) with hard edges and a few flat shades, the way pixel art is drawn.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image

from sheetlib import cut, label_parts, load_rgba

ROOT = Path(__file__).resolve().parents[2]
SHEET = ROOT / "src" / "assets" / "Pets" / "eggs.png"
OUT = ROOT / "src" / "assets" / "Pets" / "egg_plain.png"
RARE_EGG = 2
# Sheet pixels to one square of the drawing, and the drawing's size in squares.
PIXEL = 3
WIDTH, HEIGHT = 58, 68
# The outline's thickness in squares, about as thick as the sheet's eggs draw theirs.
OUTLINE_SQUARES = 2

# The paw is drawn this much bigger than the Rare egg's pads, about as big as the paw and its glow
# together on the other eggs.
PAW_SCALE = 1.35
OUTLINE = (42, 32, 26)
# Shell shades, lightest first: highlight, ivory, cream, shadow.
SHELL = [(255, 251, 238), (243, 233, 210), (226, 210, 178), (201, 181, 146)]
PAW = (150, 132, 116)
PAW_EDGE = (112, 96, 84)


def egg_mask() -> np.ndarray:
    """An egg, narrower at the top, filling the drawing."""
    ys, xs = np.mgrid[0:HEIGHT, 0:WIDTH]
    t = (ys + 0.5) / HEIGHT * 2 - 1  # -1 at the top, 1 at the bottom
    half = (WIDTH / 2) * np.sqrt(np.clip(1 - t**2, 0, 1)) * (1 + 0.1 * t) / 1.06
    return np.abs(xs + 0.5 - WIDTH / 2) <= half


def rare_paw() -> np.ndarray:
    """The Rare egg's paw (its dark navy pads inside the cyan glow), on the drawing's grid."""
    rgba = load_rgba(str(SHEET))
    labels, _ = label_parts(rgba, 128, 1)
    egg = cut(rgba, labels, [RARE_EGG]).astype(int)
    r, g, b = egg[:, :, 0], egg[:, :, 1], egg[:, :, 2]
    # The glow round the paw is the bright cyan in the middle of the egg (the crystals at its base
    # are bright too); the pads are the navy inside it (the cracks are blue as well, but they're
    # outside the glow).
    height, width = r.shape
    middle = np.zeros(r.shape, dtype=bool)
    middle[int(height * 0.25) : int(height * 0.7), int(width * 0.2) : int(width * 0.8)] = True
    glow_ys, glow_xs = np.nonzero(middle & (g > 170) & (b > 170) & (r < 140))
    inside = np.zeros(r.shape, dtype=bool)
    inside[glow_ys.min() : glow_ys.max() + 1, glow_xs.min() : glow_xs.max() + 1] = True
    navy = inside & (b > r + 25) & (r + g + b < 260) & (egg[:, :, 3] > 128)
    # Keep the pads, which are round blobs, and drop the bits of crack near them, which are thin lines.
    mask = np.zeros((*navy.shape, 4), dtype=np.uint8)
    mask[navy] = 255
    blobs, parts = label_parts(mask, 128, 0)
    pads = [part.id for part in parts if part.pixels >= 40 and part.pixels >= 0.45 * (part.x1 - part.x0) * (part.y1 - part.y0)]
    navy = np.isin(blobs, pads)
    ys, xs = np.nonzero(navy)
    box = navy[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1]
    size = (max(1, round(box.shape[1] * PAW_SCALE / PIXEL)), max(1, round(box.shape[0] * PAW_SCALE / PIXEL)))
    small = Image.fromarray((box * 255).astype(np.uint8)).resize(size, Image.BOX)
    return np.asarray(small) >= 128


def outline_of(mask: np.ndarray, squares: int = 1) -> np.ndarray:
    """The squares within `squares` of the edge of a mask, inside it."""
    inner = mask
    for _ in range(squares):
        padded = np.pad(inner, 1)
        inner = padded[1:-1, 1:-1] & padded[:-2, 1:-1] & padded[2:, 1:-1] & padded[1:-1, :-2] & padded[1:-1, 2:]
    return mask & ~inner


def draw() -> np.ndarray:
    shell = egg_mask()
    art = np.zeros((HEIGHT, WIDTH, 4), dtype=np.uint8)
    # Light from the top left: shade by how far each square is toward the bottom right.
    ys, xs = np.mgrid[0:HEIGHT, 0:WIDTH]
    nx = (xs + 0.5 - WIDTH / 2) / (WIDTH / 2)
    ny = (ys + 0.5 - HEIGHT * 0.55) / (HEIGHT / 2)
    light = -0.55 * nx - 0.65 * ny - 0.6 * (nx**2 + ny**2)
    bands = np.digitize(-light, [-0.2, 0.3, 0.85])  # 0 brightest .. 3 darkest
    for band, color in enumerate(SHELL):
        art[shell & (bands == band)] = (*color, 255)
    # A small shine at the top left.
    shine = ((xs - WIDTH * 0.32) / 2.2) ** 2 + ((ys - HEIGHT * 0.22) / 4.5) ** 2 <= 1
    art[shell & shine] = (*SHELL[0], 255)
    # The paw, a little above the middle, like on the other eggs.
    paw = rare_paw()
    top = round(HEIGHT * 0.46 - paw.shape[0] / 2)
    left = round(WIDTH / 2 - paw.shape[1] / 2)
    region = art[top : top + paw.shape[0], left : left + paw.shape[1]]
    region[paw] = (*PAW, 255)
    region[outline_of(paw)] = (*PAW_EDGE, 255)
    art[outline_of(shell, OUTLINE_SQUARES)] = (*OUTLINE, 255)
    return art.repeat(PIXEL, axis=0).repeat(PIXEL, axis=1)


def main() -> None:
    Image.fromarray(draw()).save(OUT)
    print(f"wrote {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
