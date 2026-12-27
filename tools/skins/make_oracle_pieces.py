"""The pieces of Radiant Aegis (RadiantAegis.luau) that Oracle's Secret skin's sheet has none of, recolored from the
gold ones on Oracle's own sheet to the skin's cyan: the boost's flat ring (`glyph`), the ring behind each hero
(`ring`), the ray to the sky (`beam`) and the shield round each hero (`dome`; the sheet's floating stones hid the team).

    python tools/skins/make_oracle_pieces.py

Writes src/assets/Skins/oracle_pieces.png; heroes.json names its parts in the skin's `extraEffects`.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))
from sheetlib import cut, label_parts, load_rgba  # noqa: E402

SHEET = ROOT / "src/assets/Heroes/Support/Secret/orace.png"
OUT = ROOT / "src/assets/Skins/oracle_pieces.png"
# The part numbers on his own sheet (his entry in heroes.json), left to right on the picture.
PIECES = {"glyph": [118], "ring": [98], "beam": [107], "dome": list(range(119, 133))}
GAP = 12
# From the dark outline to the white middle, in the colors of the skin's sheet.
RAMP = [(0, (0, 0, 0)), (60, (0, 58, 72)), (120, (0, 140, 160)), (175, (0, 214, 230)), (225, (120, 248, 252)), (255, (244, 255, 255))]


def cyan(piece: np.ndarray) -> np.ndarray:
    level = piece[..., :3].astype(float) @ np.array([0.35, 0.5, 0.15])
    stops = [stop for stop, _ in RAMP]
    out = piece.copy()
    for channel in range(3):
        out[..., channel] = np.interp(level, stops, [color[channel] for _, color in RAMP]).round()
    return out


def main() -> None:
    sheet = load_rgba(str(SHEET))
    labels, _ = label_parts(sheet, 128, 1)
    pieces = [cyan(cut(sheet, labels, parts)) for parts in PIECES.values()]
    width = sum(piece.shape[1] + GAP for piece in pieces) + GAP
    picture = np.zeros((max(piece.shape[0] for piece in pieces) + 2 * GAP, width, 4), np.uint8)
    x = GAP
    for piece in pieces:
        picture[GAP : GAP + piece.shape[0], x : x + piece.shape[1]] = piece
        x += piece.shape[1] + GAP
    Image.fromarray(picture).save(OUT)


if __name__ == "__main__":
    main()
