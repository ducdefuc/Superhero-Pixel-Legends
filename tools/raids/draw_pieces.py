"""Draws the raid bosses' pieces that their sheets don't have (docs/RAIDS.md, "The art", batch RD3).

- Mad Robot's target reticle for Threat Assessment, in his sheet's reds and pinks: a ring with four
  ticks and a center dot, and apart from it four corner brackets that can close in on the locked hero.
- Deceptive God's question mark, which pops over him and his fakes when they trade places, in the
  greens of his sheet's rift and ripple.

Each is drawn on a grid of art pixels three sheet pixels wide, the size the sheets' own pixels are,
then the sprite cut (tools/sprites/heroes.json, each boss's `extraEffects`) sizes it.

    python tools/raids/draw_pieces.py
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "src" / "assets" / "Raids_Mode"
PIXEL = 3  # sheet pixels per art pixel

# Mad Robot's sheet (his bolts and bursts), dark to light.
RED = {
    "outline": (13, 0, 1),
    "dark": (69, 2, 11),
    "deep": (155, 0, 21),
    "red": (228, 11, 44),
    "bright": (250, 71, 98),
    "pink": (253, 157, 177),
    "white": (254, 220, 232),
}
# Deceptive God's rift and ripple, dark to light, and the copies' outline.
GREEN = {
    "outline": (3, 22, 9),
    "dark": (2, 99, 40),
    "green": (2, 117, 39),
    "mid": (9, 133, 48),
    "bright": (21, 187, 58),
    "pale": (151, 235, 166),
    "white": (251, 252, 251),
}


def canvas(width: int, height: int) -> np.ndarray:
    return np.zeros((height, width, 4), dtype=np.uint8)


def paint(art: np.ndarray, mask: np.ndarray, color: tuple[int, int, int]) -> None:
    art[mask] = (*color, 255)


def outline(art: np.ndarray, color: tuple[int, int, int]) -> None:
    """A one-art-pixel outline round everything drawn (8 neighbours), as the sheets outline their pieces."""
    solid = art[:, :, 3] > 0
    grown = solid.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            grown |= np.roll(np.roll(solid, dy, 0), dx, 1)
    paint(art, grown & ~solid, color)


def blow_up(art: np.ndarray) -> Image.Image:
    return Image.fromarray(art, "RGBA").resize((art.shape[1] * PIXEL, art.shape[0] * PIXEL), Image.NEAREST)


def reticle() -> np.ndarray:
    """The ring with ticks and a center dot, 37 art pixels square, lit from the top left."""
    size = 37
    art = canvas(size, size)
    c = size // 2
    y, x = np.mgrid[0:size, 0:size]
    dx, dy = x - c, y - c
    r = np.hypot(dx, dy)
    ring = (r >= 13.2) & (r <= 16.2)
    # Light from the top left: the ring's top-left half is brighter, its inner rim lightest.
    lit = (dx + dy) < 0
    paint(art, ring, RED["red"])
    paint(art, ring & (r <= 14.2), RED["bright"])
    paint(art, ring & (r <= 14.2) & lit, RED["pink"])
    paint(art, ring & (r >= 15.4) & ~lit, RED["deep"])
    # Four ticks across the ring, pointing at the middle, with a hot core.
    for horizontal in (True, False):
        along, across = (dx, dy) if horizontal else (dy, dx)
        tick = (np.abs(along) >= 8) & (np.abs(along) <= 18) & (np.abs(across) <= 1)
        paint(art, tick, RED["red"])
        paint(art, tick & (across == 0), RED["white"])
        paint(art, tick & (across == 0) & (np.abs(along) <= 9), RED["pink"])
    # The center: a small diamond with a white heart.
    diamond = (np.abs(dx) + np.abs(dy)) <= 2
    paint(art, diamond, RED["red"])
    paint(art, (np.abs(dx) + np.abs(dy)) <= 1, RED["white"])
    outline(art, RED["outline"])
    return art


def brackets() -> np.ndarray:
    """Four L-shaped corner brackets round a square as wide as the reticle, apart so each is its own part."""
    size = 45
    art = canvas(size, size)
    arm, thick = 9, 2
    for flip_x in (False, True):
        for flip_y in (False, True):
            piece = canvas(arm, arm)
            piece[:thick, :, :] = (*RED["red"], 255)
            piece[:, :thick, :] = (*RED["red"], 255)
            piece[0, :, :] = (*RED["pink"], 255)
            piece[:, 0, :] = (*RED["pink"], 255)
            piece[0, 0, :] = (*RED["white"], 255)
            if flip_x:
                piece = piece[:, ::-1]
            if flip_y:
                piece = piece[::-1, :]
            x0 = size - 1 - arm if flip_x else 1
            y0 = size - 1 - arm if flip_y else 1
            art[y0 : y0 + arm, x0 : x0 + arm] = piece
    outline(art, RED["outline"])
    return art


QUESTION = [
    "...######...",
    "..########..",
    ".####..####.",
    ".###....###.",
    ".###....###.",
    "........###.",
    ".......####.",
    "......####..",
    ".....####...",
    "....####....",
    "....###.....",
    "....###.....",
    "............",
    "....###.....",
    "....###.....",
    "....###.....",
]


def question() -> np.ndarray:
    """A bold question mark, bright green, lit from the top left with a pale rim and a white glint."""
    rows, cols = len(QUESTION), len(QUESTION[0])
    art = canvas(cols + 2, rows + 2)
    shape = np.array([[ch == "#" for ch in row] for row in QUESTION])
    mask = np.zeros(art.shape[:2], dtype=bool)
    mask[1:-1, 1:-1] = shape
    paint(art, mask, GREEN["bright"])
    # Shade: art pixels with nothing above or to the left are lit, with nothing below or right, dark.
    up = np.roll(mask, 1, 0)
    left = np.roll(mask, 1, 1)
    down = np.roll(mask, -1, 0)
    right = np.roll(mask, -1, 1)
    paint(art, mask & ~down, GREEN["mid"])
    paint(art, mask & ~right & down, GREEN["mid"])
    paint(art, mask & ~down & ~right, GREEN["dark"])
    paint(art, mask & (~up | ~left), GREEN["pale"])
    paint(art, mask & ~up & ~left, GREEN["white"])
    outline(art, GREEN["outline"])
    return art


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    ring, frame = reticle(), brackets()
    gap = 4
    sheet = canvas(ring.shape[1] + gap + frame.shape[1], max(ring.shape[0], frame.shape[0]))
    sheet[(sheet.shape[0] - ring.shape[0]) // 2 :][: ring.shape[0], : ring.shape[1]] = ring
    sheet[(sheet.shape[0] - frame.shape[0]) // 2 :][: frame.shape[0], ring.shape[1] + gap :] = frame
    blow_up(sheet).save(OUT / "mad_robot_reticle.png")
    blow_up(question()).save(OUT / "deceptive_question.png")
    print("Wrote mad_robot_reticle.png and deceptive_question.png")


if __name__ == "__main__":
    main()
