"""The pieces of Happy Homan's Lunch Is on Me (`HappyHogan`) his two sheets don't have as they are: his box cut into a back
and a front, so the burgers in it can go one by one. His New Year box is the same one in black and gold, with rockets in
it, and he throws strings of firecrackers too. (No giant burger, no clock, and his sheet's champagne bottle and glasses
aren't used: owner, 2026-12-31.)

    python tools/skins/make_happy_hogan_pieces.py

Writes src/assets/Heroes/Support/Secret/happy_hogan_pieces.png and src/assets/Skins/new_year/pieces_happy_hogan.png and
prints each piece's part number; heroes.json names them in `extraEffects`.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))
sys.path.insert(0, str(ROOT / "tools" / "skins"))
from build import palette_of, snap, trim  # noqa: E402
from make_new_year_pieces import GOLD, NIGHT, ramp  # noqa: E402
from sheetlib import label_parts, load_rgba  # noqa: E402

BASE = ROOT / "src/assets/Heroes/Support/Secret/happy_hogan.webp"
SKIN = ROOT / "src/assets/Skins/new_year/happy_hogan.webp"
GAP = 24
BOX = 74  # its part on the sheet
# The box's rim on the sheet: its left, front, right and back corner, and how high its lid is.
RIM = [(1000, 497), (1071, 512), (1116, 484), (1045, 468)]
LID = 14
OUTLINE = (12, 8, 8, 255)


def redraw(piece: np.ndarray, times: float, colors: int) -> np.ndarray:
    """The piece `times` as big with clean edges: smoothly enlarged, every pixel its nearest color, then halved."""
    height, width = piece.shape[:2]
    piece = piece.copy()
    piece[piece[..., 3] <= 128] = 0
    big = Image.fromarray(piece).convert("RGBa").resize((round(width * times * 2), round(height * times * 2)), Image.BICUBIC)
    art = np.asarray(big.convert("RGBA")).copy()
    solid = art[..., 3] >= 128
    palette = palette_of(piece[piece[..., 3] > 200][:, :3], colors)
    art[solid, :3] = snap(art[solid][:, :3], palette)
    art[..., 3] = np.where(solid, 255, 0)
    art[~solid] = 0
    half = Image.fromarray(art).convert("RGBa").resize((round(width * times), round(height * times)), Image.BOX)
    return trim(np.asarray(half.convert("RGBA")))


def box_front(sheet: np.ndarray) -> np.ndarray:
    """What's below the rim: the two sides in front."""
    left, front, right, _ = RIM
    labels, _ = label_parts(sheet, 128, 1)
    art = sheet.copy()
    art[labels != BOX] = 0
    ys, xs = np.mgrid[0 : art.shape[0], 0 : art.shape[1]]
    rim = np.where(
        xs <= front[0],
        left[1] + (xs - left[0]) * (front[1] - left[1]) / (front[0] - left[0]),
        front[1] + (xs - front[0]) * (right[1] - front[1]) / (right[0] - front[0]),
    )
    art[ys < rim - 1] = 0
    return art[left[1] - 40 : 560, left[0] - 6 : right[0] + 8]


def box_back(inside: list[tuple[int, int, int]], edge: tuple[int, int, int]) -> np.ndarray:
    """The two sides behind, from the inside, down to the rim in front. Drawn at 4 times the size, then shrunk."""
    big = 4
    x0, y0 = RIM[0][0] - 6, RIM[0][1] - 40
    wide, tall = RIM[2][0] + 8 - x0, 560 - y0
    picture = Image.new("RGBA", (wide * big, tall * big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(picture)
    left, front, right, back = [((x - x0) * big, (y - y0) * big) for x, y in RIM]
    foot = (back[0], back[1] + 24 * big)
    draw.polygon([left, back, foot, front], fill=(*inside[0], 255))
    draw.polygon([back, right, front, foot], fill=(*inside[1], 255))
    draw.polygon([(left[0] + 24 * big, left[1] + 5 * big), foot, (right[0] - 20 * big, right[1] + 12 * big), front], fill=(*inside[2], 255))
    draw.line([left, back, right], fill=(*edge, 255), width=4 * big)
    for line in ([(left[0], left[1] - 8), (back[0], back[1] - 8), (right[0], right[1] - 8)],):
        draw.line(line, fill=OUTLINE, width=2 * big)
    return np.asarray(picture.convert("RGBa").resize((wide, tall), Image.BOX).convert("RGBA")).copy()


def festive(front: np.ndarray) -> None:
    """His New Year box: black like his tuxedo, the lid gold."""
    left, corner, right, _ = RIM
    x0, y0 = left[0] - 6, left[1] - 40
    ys, xs = np.mgrid[0 : front.shape[0], 0 : front.shape[1]]
    xs, ys = xs + x0, ys + y0
    rim = np.where(
        xs <= corner[0],
        left[1] + (xs - left[0]) * (corner[1] - left[1]) / (corner[0] - left[0]),
        corner[1] + (xs - corner[0]) * (right[1] - corner[1]) / (right[0] - corner[0]),
    )
    red = front[..., 0].astype(int)
    card = (front[..., 3] > 0) & (red > 70)
    lid = card & (ys < rim + LID + 1)
    ramp(front, GOLD, lid)
    ramp(front, [(0, (14, 12, 18)), (0.6, (44, 39, 52)), (1, (92, 82, 98))], card & ~lid)


def rocket(sheet: np.ndarray) -> np.ndarray:
    """His sheet's flying rocket without its flames, standing up."""
    outline = [(37, 41), (42, 38), (46, 37), (47, 32), (81, 18), (82, 14), (85, 11), (90, 11), (119, 23), (119, 26), (100, 47), (96, 49),
               (92, 48), (91, 44), (57, 54), (55, 56), (52, 55), (50, 52), (45, 53), (41, 51), (38, 47)]
    x0, y0 = 300, 330
    crop = sheet[y0 : y0 + 80, x0 : x0 + 125].copy()
    big = 8
    mask = Image.new("L", (125 * big, 80 * big), 0)
    ImageDraw.Draw(mask).polygon([((x + 0.5) * big, (y + 0.5) * big) for x, y in outline], fill=255)
    crop[..., 3] = np.minimum(crop[..., 3], np.asarray(mask.resize((125, 80), Image.BOX)))
    art = redraw(crop, 4, 28)
    turned = Image.fromarray(art).convert("RGBa").rotate(73, Image.BICUBIC, expand=True)
    size = (round(turned.width / 4), round(turned.height / 4))
    return trim(np.asarray(turned.resize(size, Image.LANCZOS).convert("RGBA")))


def crackers() -> np.ndarray:
    """A string of firecrackers, its fuse lit: red ones with gold bands, two by two down a braided cord. Drawn on a grid
    of the sheet's own pixels (2 of the picture's each)."""
    big, wide, tall = 8, 46, 60
    picture = Image.new("RGBA", (wide * big, tall * big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(picture)
    dark, cord = (46, 8, 10), (232, 176, 84)
    reds = [(116, 14, 20), (206, 32, 30), (246, 92, 62)]
    golds = [(170, 98, 20), (250, 194, 62), (255, 238, 158)]

    def stick(x: float, y: float, side: int) -> None:
        """One from its end on the cord out to the side and down."""
        long, thick = 16.0, 6.4
        ax, ay = 0.8 * side, 0.6
        nx, ny = -ay, ax

        def quad(start: float, end: float, low: float, high: float, color: tuple[int, int, int]) -> None:
            corners = [(start, low), (end, low), (end, high), (start, high)]
            draw.polygon([((x + ax * a + nx * n) * big, (y + ay * a + ny * n) * big) for a, n in corners], fill=(*color, 255))

        # (The light comes from above: which edge that is depends on the side.)
        top = -1 if ny * 1 > 0 else 1
        quad(-1.2, long + 1.2, -thick / 2 - 1.2, thick / 2 + 1.2, dark)
        for start, end, shades in ((0, long, reds), (1.6, 4.4, golds), (long - 4.4, long - 1.6, golds)):
            quad(start, end, -thick / 2, thick / 2, shades[1])
            quad(start, end, top * thick / 2, top * (thick / 2 - 1.8), shades[2])
            quad(start, end, -top * thick / 2, -top * (thick / 2 - 1.8), shades[0])

    middle = wide / 2
    for x0, y0, x1, y1 in ((middle, 13, middle, 46), (middle, 14, middle + 4, 8)):
        draw.line([(x0 * big, y0 * big), (x1 * big, y1 * big)], fill=(*dark, 255), width=round(4.2 * big))
        draw.line([(x0 * big, y0 * big), (x1 * big, y1 * big)], fill=(*cord, 255), width=round(1.8 * big))
    for y in (38, 27, 16):
        stick(middle + 1, y, 1)
        stick(middle - 1, y, -1)
    # The fuse's spark.
    x, y = middle + 4.5, 7.5
    for reach, inner, color in ((7.5, 2.6, (238, 140, 30)), (5.6, 2.0, (255, 214, 84)), (3.4, 1.5, (255, 252, 226))):
        points = []
        for i in range(16):
            out = reach * (1 if i % 4 == 0 else 0.68) if i % 2 == 0 else inner
            points.append(((x + out * np.sin(i * np.pi / 8)) * big, (y - out * np.cos(i * np.pi / 8)) * big))
        draw.polygon(points, fill=(*color, 255))
    small = np.asarray(picture.convert("RGBa").resize((wide, tall), Image.BOX).convert("RGBA")).copy()
    solid = small[..., 3] >= 128
    palette = np.array([dark, cord, *reds, *golds, (238, 140, 30), (255, 214, 84), (255, 252, 226)])
    small[solid, :3] = snap(small[solid][:, :3], palette)
    small[..., 3] = np.where(solid, 255, 0)
    small[~solid] = 0
    return trim(np.repeat(np.repeat(small, 2, axis=0), 2, axis=1))


def write(path: Path, pieces: list[tuple[str, np.ndarray]]) -> None:
    width = sum(piece.shape[1] + GAP for _, piece in pieces) + GAP
    picture = np.zeros((max(piece.shape[0] for _, piece in pieces) + 2 * GAP, width, 4), np.uint8)
    x, spans = GAP, []
    for name, piece in pieces:
        picture[GAP : GAP + piece.shape[0], x : x + piece.shape[1]] = piece
        spans.append((name, x, x + piece.shape[1]))
        x += piece.shape[1] + GAP
    Image.fromarray(picture).save(path)
    _, parts = label_parts(picture, 128, 1)
    for name, start, end in spans:
        found = [part for part in parts if start - 2 <= part.x0 and part.x1 <= end + 2]
        print(path.name, name, [(part.id, part.x1 - part.x0, part.y1 - part.y0) for part in found])


def main() -> None:
    base, skin = load_rgba(str(BASE)), load_rgba(str(SKIN))
    front = box_front(base)
    write(
        BASE.with_name("happy_hogan_pieces.png"),
        [
            ("boxFront", front),
            ("boxBack", box_back([(122, 74, 44), (150, 94, 58), (64, 36, 22)], (206, 146, 100))),
        ],
    )
    gold_front = front.copy()
    festive(gold_front)
    write(
        SKIN.parent / "pieces_happy_hogan.png",
        [
            ("boxFront", gold_front),
            ("boxBack", box_back([(30, 26, 38), (42, 36, 50), (10, 8, 14)], (250, 200, 72))),
            ("rocket", rocket(skin)),
            ("crackers", crackers()),
        ],
    )


if __name__ == "__main__":
    main()
