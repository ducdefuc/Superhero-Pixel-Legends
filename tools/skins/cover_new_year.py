"""Closes the neckline and the skirt's slit of the dresses on two of the New Year skins' sheets, Hellene's and Storm
Mutant's, with their own black cloth. Roblox gave the owner's account a warning for "sexual content" over the first
drawing of Jean Gravy's dress (2026-12-31); the owner drew her a new one, which is cut as it is.

    python tools/skins/cover_new_year.py

Reads src/assets/Skins/new_year/<sheet>.webp (the owner's, unchanged) and writes <sheet>_covered.png next to it, the
one heroes.json cuts. Only skin inside the boxes changes: gold trim, outlines, arms and faces stay.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image

SHEETS = Path(__file__).resolve().parents[2] / "src/assets/Skins/new_year"
# The skin's lightness to the cloth's color there.
CLOTH = [(40, (10, 8, 13)), (150, (31, 28, 37)), (255, (66, 60, 74))]
# On the sheet, pose by pose: x0, y0, x1, y1. In a neckline the gold trim stays; a leg is covered whole.
NECKS = {
    "hellene": [(86, 112, 118, 131), (253, 112, 287, 131), (436, 116, 458, 136), (643, 101, 672, 119), (805, 111, 834, 129)],
    "storm_mutant": [(120, 137, 172, 164), (374, 133, 415, 164), (616, 157, 654, 182), (896, 118, 936, 142), (1128, 152, 1157, 180)],
}
LEGS = {
    "hellene": [
        *[(98, 163, 120, 198), (268, 167, 280, 204), (452, 166, 466, 171), (452, 171, 482, 209)],
        *[(659, 157, 672, 197), (768, 158, 802, 209)],
    ],
    "storm_mutant": [(150, 204, 165, 253), (402, 204, 423, 253), (632, 216, 646, 254)],
}


def around(mask: np.ndarray) -> np.ndarray:
    """How many of the eight pixels around each one are in the mask."""
    padded = np.pad(mask.astype(int), 1)
    height, width = mask.shape
    total = sum(padded[y : y + height, x : x + width] for y in range(3) for x in range(3))
    return total - mask


def skin_in(box: np.ndarray, leg: bool) -> np.ndarray:
    red, green, blue = (box[..., channel].astype(float) for channel in range(3))
    bright = (box[..., 3] > 0) & (red > 62)
    gold = (green > red * 0.74) & (blue < red * 0.6)
    if leg:
        # The skirt's gold edge is the only other bright thing in these boxes, and it is a thin line.
        skin = bright & ~gold & (red > green * 1.05)
    else:
        skin = bright & ~gold & (red > green * 1.08)
    # Specks: what skin surrounds is skin, and a lone "skin" pixel in the trim is trim.
    for _ in range(4):
        beside = around(skin)
        skin = (skin & (beside >= 2)) | (bright & (beside >= 5))
    return skin


def main() -> None:
    for name in NECKS:
        sheet = np.asarray(Image.open(SHEETS / f"{name}.webp").convert("RGBA")).copy()
        covered = 0
        for boxes, leg in ((NECKS[name], False), (LEGS[name], True)):
            for x0, y0, x1, y1 in boxes:
                box = sheet[y0:y1, x0:x1]
                where = skin_in(box, leg)
                light = box[..., 0] * 0.35 + box[..., 1] * 0.5 + box[..., 2] * 0.15
                for channel in range(3):
                    cloth = np.interp(light, [stop for stop, _ in CLOTH], [color[channel] for _, color in CLOTH])
                    box[..., channel] = np.where(where, cloth.round(), box[..., channel])
                covered += int(where.sum())
        Image.fromarray(sheet).save(SHEETS / f"{name}_covered.png")
        print(name, covered, "pixels covered")


if __name__ == "__main__":
    main()
