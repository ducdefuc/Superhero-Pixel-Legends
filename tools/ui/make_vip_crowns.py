"""Draws the 15 VIP crowns (docs/MONETIZATION.md, "VIP levels"), one sheet, a crown per level.

Drawn by Claude (2026-12-22) for the owner's VIP system. Same look as `make_shop_icons.py`: a 1px
comic-ink outline, tones lit from the top-left, 4x nearest-neighbour upscaling. Each crown is built
from the same parts (a band, points, gems, wings, rays, stars), so the levels read as one family that
grows from a plain bronze circlet to INFINITY's rainbow wings.

Outputs (base size -> upload size):
  src/assets/UI/vip_crowns.png      5 x 3 cells of 44x36 -> 880x432 (VIP 1 top-left, row by row)
  build/vip_crowns_preview.png      magnified on the levels' card colours

The id goes in `src/ReplicatedStorage/Features/UI/UiIcons.luau` (VipCrowns) after uploading it; its
cell size there is CELL times UPLOAD_SCALE. Level names and colours: `Features/Shop/VipConfig.luau`.
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT_PATH = ROOT / "src" / "assets" / "UI" / "vip_crowns.png"
PREVIEW_PATH = ROOT / "build" / "vip_crowns_preview.png"
UPLOAD_SCALE = 4
CELL = (44, 36)
COLUMNS = 5

INK = (10, 13, 22)
WHITE = (255, 255, 255)
CX = 21  # every crown is symmetric around this column; the cell's last column stays empty

Color = tuple[int, int, int]
Ramp = tuple[Color, Color, Color, Color]  # light, main, shade, deep


def rgb(text: str) -> Color:
    return (int(text[0:2], 16), int(text[2:4], 16), int(text[4:6], 16))


def ramp(*colors: str) -> Ramp:
    return tuple(rgb(color) for color in colors)  # type: ignore[return-value]


BRONZE = ramp("FFD3A0", "E08E4C", "A85A2C", "6A3218")
STEEL = ramp("F2FAFF", "B2CCE4", "7490B4", "42587C")
GREEN = ramp("D6FFC4", "62DC6E", "2C9C50", "155C38")
RED = ramp("FFC2A8", "F45448", "B42436", "6C1228")
SILVER = ramp("FFFFFF", "D8D0F8", "9C90D0", "5C5290")
GOLD = ramp("FFF6B4", "FFCC40", "D88C1C", "8C4E10")
CYAN = ramp("E0FFFF", "58DCF0", "2094C0", "105480")
VIOLET = ramp("E0D0FF", "9870FF", "5C38CC", "321C80")
MAGENTA = ramp("FFD4FC", "F45CE8", "B428B4", "681470")
MINT = ramp("E8FFF4", "74F4C0", "28B48C", "106C60")
FIRE = ramp("FFF4A0", "FFA02C", "EC4420", "981830")
BLUE = ramp("E0F0FF", "68A8FF", "3058E0", "1C2890")
PURPLE = ramp("F8E0FF", "C878FF", "8038DC", "481C94")
PEARL = ramp("FFFFFF", "F4EEFF", "C4BCE8", "8478B8")
OBSIDIAN = ramp("C8A8C8", "6C4C74", "44304C", "281A30")
RUBY = ramp("FFC8D0", "FF4C70", "C01848", "700C34")
RAINBOW = [
    ramp("FFD8E0", "FF5C80", "D02C60", "80184C"),
    ramp("FFE8C0", "FFA444", "E06820", "8C3820"),
    ramp("FFFFCC", "FFE448", "DCA420", "886010"),
    ramp("E0FFD0", "6CEC78", "2CB05C", "18684C"),
    ramp("D8FFFF", "54DCFF", "2094DC", "105890"),
    ramp("E8DCFF", "9C84FF", "6048DC", "382890"),
]


class Canvas:
    def __init__(self) -> None:
        self.pixels: dict[tuple[int, int], Color] = {}
        self.loose: dict[tuple[int, int], Color] = {}  # stars and sparks: no outline

    def put(self, x: int, y: int, color: Color) -> None:
        if 0 <= x < CELL[0] and 0 <= y < CELL[1]:
            self.pixels[(x, y)] = color

    def spark(self, x: int, y: int, size: int, color: Color = WHITE) -> None:
        for step in range(-size, size + 1):
            self.loose[(x + step, y)] = color
            self.loose[(x, y + step)] = color

    def image(self) -> Image.Image:
        made = Image.new("RGBA", CELL, (0, 0, 0, 0))
        for (x, y) in self.pixels:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                spot = (x + dx, y + dy)
                if spot not in self.pixels and 0 <= spot[0] < CELL[0] and 0 <= spot[1] < CELL[1]:
                    made.putpixel(spot, (*INK, 255))
        for spot, color in self.pixels.items():
            made.putpixel(spot, (*color, 255))
        for spot, color in self.loose.items():
            if 0 <= spot[0] < CELL[0] and 0 <= spot[1] < CELL[1] and spot not in self.pixels:
                made.putpixel(spot, (*color, 255))
        return made


def feather(canvas: Canvas, x: float, y: float, angle: float, length: float, width: float, tones: Ramp) -> None:
    """A tapered feather from (x, y) outwards on both sides, `angle` degrees above the horizontal."""
    turn = math.radians(angle)
    ux, uy = math.cos(turn), -math.sin(turn)
    for py in range(CELL[1]):
        for px in range(CX + 1, CELL[0]):
            dx, dy = px - (CX + x), py - y
            along = dx * ux + dy * uy
            across = -dx * uy + dy * ux  # positive below the feather's spine
            if not -0.5 <= along <= length:
                continue
            share = max(along, 0) / length
            half = width * (0.55 + 0.75 * share) if share < 0.6 else width * (1 - (share - 0.6) / 0.4) ** 0.6
            if abs(across) > half:
                continue
            if across > half - 1.0:
                tone = 3
            elif across < -half * 0.25:
                tone = 0
            else:
                tone = 1 if share > 0.3 else 2
            canvas.put(px, py, tones[tone])
            canvas.put(2 * CX - px, py, tones[tone])


def wings(canvas: Canvas, y: float, feathers: list[tuple[float, float, float, Ramp]], x: float = 7) -> None:
    for angle, length, width, tones in feathers:
        feather(canvas, x, y, angle, length, width, tones)


def crown(
    canvas: Canvas,
    base: int,
    half: int,
    points: list[tuple[int, int]],
    valley: int,
    tones: Ramp,
    band: Ramp | None = None,
    flare: float = 0.0,
) -> None:
    """The crown's body: `points` are (distance from the middle, height above the band), with the
    dips between them `valley` high. Each point is lit on its left side and shaded on its right."""
    band = band or tones
    spots = sorted({(side * at, height) for at, height in points for side in (-1, 1)})
    top = max(height for _, height in points)
    for row in range(0, top + 1):
        widen = round(flare * row)
        for dx in range(-half - widen, half + widen + 1):
            at = dx * half / (half + widen) if half + widen else 0
            best, tone = -1.0, 1
            for index, (spot, height) in enumerate(spots):
                left = spots[index - 1][0] if index > 0 else spot - 1
                right = spots[index + 1][0] if index < len(spots) - 1 else spot + 1
                reach = (spot - left) / 2 if at <= spot else (right - spot) / 2
                away = abs(at - spot) / max(reach, 0.5)
                if away > 1.001:
                    continue
                here = height - (height - valley) * away
                if here > best:
                    best = here
                    tone = 0 if at < spot - 0.4 else (1 if at < spot + 0.6 else 2)
            if row <= best + 0.35:
                shade = tone if row > valley * 0.5 else min(tone + 1, 3)
                canvas.put(CX + dx, base - row, tones[shade])
    for dx in range(-half, half + 1):
        sag = round(1.6 * (1 - (dx / half) ** 2))
        side = 0 if dx < -half * 0.3 else (1 if dx < half * 0.5 else 2)
        for row in range(base, base + 1 + sag):
            canvas.put(CX + dx, row, tones[3])
        canvas.put(CX + dx, base + 1 + sag, band[side])
        canvas.put(CX + dx, base + 2 + sag, band[min(side + 1, 3)])
        canvas.put(CX + dx, base + 3 + sag, band[3])


def ball(canvas: Canvas, dx: int, y: int, tones: Ramp) -> None:
    """A round stud, 3x3 without its corners, on both sides (once in the middle)."""
    for side in {dx, -dx}:
        x = CX + side
        for ox, oy, tone in ((0, -1, 0), (-1, 0, 0), (0, 0, 1), (1, 0, 2), (0, 1, 2)):
            canvas.put(x + ox, y + oy, tones[tone])


def gem(canvas: Canvas, dx: int, y: int, size: int, tones: Ramp) -> None:
    """A diamond-cut gem in its own dark setting."""
    for side in {dx, -dx}:
        x = CX + side
        for oy in range(-size - 1, size + 2):
            for ox in range(-size - 1, size + 2):
                far = abs(ox) + abs(oy)
                if far == size + 1:
                    canvas.put(x + ox, y + oy, tones[3])
                elif far <= size:
                    if ox + oy < 0 and ox <= 0:
                        tone = 0
                    elif ox > 0 and oy >= 0:
                        tone = 2
                    else:
                        tone = 1
                    canvas.put(x + ox, y + oy, tones[tone])
        if size >= 2:
            canvas.put(x - 1, y - 1, WHITE)


def star(canvas: Canvas, dx: int, y: int, size: int, tones: Ramp) -> None:
    """A four-pointed star."""
    for side in {dx, -dx}:
        for oy in range(-size, size + 1):
            for ox in range(-size, size + 1):
                if abs(ox) * abs(oy) <= max(size - 2, 0) and abs(ox) + abs(oy) <= size:
                    canvas.put(CX + side + ox, y + oy, tones[0 if ox + oy < 0 else (1 if ox + oy < 2 else 2)])
        canvas.put(CX + side, y, WHITE)


def rays(canvas: Canvas, y: int, count: int, inner: float, outer: float, tones: Ramp, spread: float = 150) -> None:
    """Thin light rays fanned out behind the crown, long and short in turn (light: no outline)."""
    for index in range(count):
        angle = 90 + (index - (count - 1) / 2) * spread / (count - 1)
        length = outer if index % 2 == 0 else outer * 0.78
        for step in range(int(inner * 2), int(length * 2)):
            distance = step / 2
            x = CX + math.cos(math.radians(angle)) * distance
            top = y - math.sin(math.radians(angle)) * distance
            canvas.loose[(round(x), round(top))] = tones[0 if distance > length * 0.7 else 1]


def halo(canvas: Canvas, y: int, wide: float, tall: float, tones: Ramp) -> None:
    """A ring around the crown's top, brighter on its left."""
    for step in range(720):
        turn = math.radians(step / 2)
        x, top = CX + math.cos(turn) * wide, y - math.sin(turn) * tall
        canvas.put(round(x), round(top), tones[0 if math.cos(turn) < -0.2 else (1 if math.cos(turn) < 0.6 else 2)])


def arch(canvas: Canvas, base: int, half: int, top: int, tones: Ramp) -> None:
    """A crown's closing arches: two bows from the band's ends to the middle."""
    for dx in range(-half, half + 1):
        y = base - round((top) * math.sqrt(max(0, 1 - (dx / half) ** 2)))
        canvas.put(CX + dx, y, tones[0 if dx < 0 else 1])
        canvas.put(CX + dx, y + 1, tones[2])


def velvet(canvas: Canvas, base: int, half: int, top: int, tones: Ramp) -> None:
    for dx in range(-half, half + 1):
        height = round(top * math.sqrt(max(0, 1 - (dx / half) ** 2)))
        for row in range(height + 1):
            canvas.put(CX + dx, base - row, tones[1 if dx < -half * 0.3 else (2 if dx < half * 0.4 else 3)])


def flame(canvas: Canvas, dx: int, y: int, height: int, width: int) -> None:
    """A tongue of fire leaning outwards."""
    for side in {dx, -dx}:
        lean = 0 if side == 0 else (1 if side > 0 else -1)
        for row in range(height + 1):
            share = row / height
            half = width * (1 - share) ** 0.7 * (0.75 + 0.35 * math.sin(share * 5))
            middle = CX + side + lean * share * share * 2.5
            for x in range(math.ceil(middle - half - 0.3), math.floor(middle + half + 0.3) + 1):
                deep = abs(x - middle) / max(half, 0.6)
                tone = 0 if deep < 0.35 and share < 0.55 else (1 if deep < 0.75 and share < 0.8 else 2)
                canvas.put(x, y - row, FIRE[tone])


def level_1(c: Canvas) -> None:
    crown(c, 22, 9, [(9, 6), (0, 8)], 2, BRONZE)


def level_2(c: Canvas) -> None:
    crown(c, 22, 10, [(10, 8), (0, 10)], 2, STEEL)
    ball(c, 10, 13, BLUE)
    ball(c, 0, 11, BLUE)
    gem(c, 0, 21, 1, BLUE)


def level_3(c: Canvas) -> None:
    crown(c, 23, 11, [(11, 9), (5, 8), (0, 12)], 3, GREEN)
    ball(c, 11, 13, GOLD)
    ball(c, 0, 10, GOLD)
    gem(c, 0, 21, 2, GOLD)


def level_4(c: Canvas) -> None:
    crown(c, 24, 11, [(11, 13), (6, 9), (0, 16)], 4, RED, GOLD, 0.12)
    gem(c, 0, 18, 2, GOLD)
    gem(c, 7, 23, 1, STEEL)


def level_5(c: Canvas) -> None:
    crown(c, 25, 12, [(12, 11), (6, 10), (0, 13)], 3, SILVER, PURPLE, 0.1)
    star(c, 0, 9, 4, GOLD)
    ball(c, 13, 13, PURPLE)
    ball(c, 6, 14, PURPLE)
    gem(c, 0, 21, 2, PURPLE)


def level_6(c: Canvas) -> None:
    velvet(c, 24, 11, 13, RUBY)
    arch(c, 24, 12, 15, GOLD)
    crown(c, 25, 13, [(13, 11), (7, 8), (0, 11)], 3, GOLD, GOLD, 0.08)
    ball(c, 14, 13, RUBY)
    gem(c, 0, 7, 2, RUBY)
    gem(c, 0, 21, 2, BLUE)
    gem(c, 8, 25, 1, RUBY)


def level_7(c: Canvas) -> None:
    wings(c, 24, [(8, 11, 1.8, STEEL), (28, 13, 2.0, CYAN), (50, 14, 2.1, STEEL)], 6)
    crown(c, 26, 9, [(9, 9), (4, 9), (0, 15)], 3, CYAN, STEEL, 0.05)
    gem(c, 0, 19, 2, BLUE)
    ball(c, 0, 10, GOLD)


def level_8(c: Canvas) -> None:
    halo(c, 15, 11, 10, GOLD)
    crown(c, 27, 12, [(12, 17), (6, 10), (0, 17)], 3, VIOLET, GOLD, 0.16)
    gem(c, 0, 14, 3, CYAN)
    ball(c, 6, 16, GOLD)
    ball(c, 0, 5, GOLD)
    gem(c, 8, 27, 1, CYAN)
    ball(c, 15, 9, GOLD)


def level_9(c: Canvas) -> None:
    wings(c, 27, [(12, 10, 2.0, VIOLET), (36, 13, 2.2, MAGENTA)], 8)
    crown(c, 27, 12, [(12, 14), (8, 17), (4, 14), (0, 21)], 6, MAGENTA, PEARL, 0.1)
    gem(c, 0, 20, 3, PEARL)
    gem(c, 8, 21, 1, GOLD)
    star(c, 0, 5, 3, PEARL)
    c.spark(5, 8, 1)
    c.spark(37, 8, 1)


def level_10(c: Canvas) -> None:
    halo(c, 14, 10, 11, PEARL)
    wings(c, 26, [(-4, 11, 1.9, GREEN), (16, 14, 2.1, MINT), (36, 16, 2.2, PEARL), (56, 16, 2.1, MINT)], 6)
    crown(c, 27, 10, [(10, 11), (5, 12), (0, 19)], 4, MINT, GOLD, 0.05)
    gem(c, 0, 18, 3, CYAN)
    star(c, 0, 6, 4, GOLD)
    c.spark(4, 6, 1)
    c.spark(38, 6, 1)


def level_11(c: Canvas) -> None:
    for dx, y, height, width in ((15, 28, 12, 3), (11, 26, 18, 4), (6, 22, 18, 4), (0, 20, 17, 4)):
        flame(c, dx, y, height, width)
    crown(c, 27, 12, [(12, 11), (6, 9), (0, 14)], 3, OBSIDIAN, GOLD, 0.05)
    gem(c, 0, 20, 3, GOLD)
    gem(c, 8, 27, 1, RUBY)
    ball(c, 13, 15, GOLD)
    for x, y in ((4, 9), (38, 9), (8, 4), (34, 4)):
        c.spark(x, y, 0, FIRE[1])


def level_12(c: Canvas) -> None:
    halo(c, 15, 12, 12, CYAN)
    wings(
        c,
        27,
        [(-8, 11, 1.9, VIOLET), (10, 14, 2.1, BLUE), (28, 16, 2.2, PEARL), (46, 18, 2.2, BLUE), (62, 17, 2.0, PEARL)],
        6,
    )
    crown(c, 28, 10, [(10, 11), (5, 13), (0, 20)], 4, BLUE, PEARL, 0.05)
    gem(c, 0, 18, 3, MAGENTA)
    star(c, 0, 5, 4, PEARL)
    ball(c, 5, 14, MAGENTA)
    c.spark(3, 5, 1)
    c.spark(39, 5, 1)
    c.spark(10, 2, 0)
    c.spark(32, 2, 0)


def level_13(c: Canvas) -> None:
    rays(c, 20, 9, 8, 19, GOLD, 120)
    wings(
        c,
        27,
        [
            (-14, 12, 2.0, VIOLET),
            (2, 13, 2.1, CYAN),
            (18, 14, 2.2, PURPLE),
            (34, 16, 2.2, CYAN),
            (50, 18, 2.2, PURPLE),
            (65, 16, 1.9, PEARL),
        ],
        6,
    )
    crown(c, 28, 10, [(10, 13), (5, 14), (0, 20)], 5, PURPLE, GOLD, 0.06)
    gem(c, 0, 18, 3, CYAN)
    gem(c, 6, 23, 1, PEARL)
    star(c, 0, 5, 4, CYAN)
    c.spark(3, 4, 1)
    c.spark(39, 4, 1)


def level_14(c: Canvas) -> None:
    rays(c, 20, 11, 8, 20, GOLD, 150)
    halo(c, 14, 11, 10, GOLD)
    wings(
        c,
        27,
        [
            (-14, 12, 2.1, GOLD),
            (2, 13, 2.2, BLUE),
            (18, 14, 2.3, GOLD),
            (34, 16, 2.3, PEARL),
            (50, 18, 2.2, GOLD),
            (65, 17, 2.0, PEARL),
        ],
        6,
    )
    crown(c, 28, 11, [(11, 12), (6, 14), (0, 20)], 5, GOLD, BLUE, 0.06)
    gem(c, 0, 18, 4, BLUE)
    ball(c, 6, 14, RUBY)
    star(c, 0, 5, 4, PEARL)
    c.spark(2, 5, 1)
    c.spark(40, 5, 1)


def level_15(c: Canvas) -> None:
    rays(c, 20, 13, 8, 20, PEARL, 170)
    halo(c, 15, 12, 11, GOLD)
    wings(
        c,
        27,
        [
            (-16, 12, 2.1, RAINBOW[0]),
            (0, 13, 2.3, RAINBOW[1]),
            (16, 14, 2.4, RAINBOW[2]),
            (32, 16, 2.4, RAINBOW[3]),
            (48, 19, 2.3, RAINBOW[4]),
            (64, 18, 2.1, RAINBOW[5]),
        ],
        6,
    )
    crown(c, 28, 11, [(11, 13), (6, 15), (0, 21)], 5, GOLD, PEARL, 0.06)
    gem(c, 0, 18, 4, MAGENTA)
    gem(c, 7, 23, 1, CYAN)
    ball(c, 6, 13, CYAN)
    star(c, 0, 5, 4, PEARL)
    for x, y, size in ((2, 4, 1), (40, 4, 1), (9, 1, 0), (33, 1, 0), (1, 31, 0), (41, 31, 0)):
        c.spark(x, y, size)


LEVELS = [
    level_1, level_2, level_3, level_4, level_5, level_6, level_7, level_8,
    level_9, level_10, level_11, level_12, level_13, level_14, level_15,
]  # fmt: skip

# The tiles behind the crowns in the preview (VipConfig's deep colours).
TILES = [
    "5C2E16", "243E64", "14522C", "68161A", "463A7A", "74480C", "0C5468", "301A7A",
    "68166C", "0C6254", "801422", "1A2480", "481C88", "284E82", "821E6E",
]  # fmt: skip


def main() -> None:
    rows = math.ceil(len(LEVELS) / COLUMNS)
    sheet = Image.new("RGBA", (CELL[0] * COLUMNS, CELL[1] * rows), (0, 0, 0, 0))
    preview = Image.new("RGBA", sheet.size, (18, 14, 40, 255))
    for index, draw in enumerate(LEVELS):
        canvas = Canvas()
        draw(canvas)
        made = canvas.image()
        spot = (index % COLUMNS * CELL[0], index // COLUMNS * CELL[1])
        sheet.paste(made, spot)
        tile = Image.new("RGBA", (CELL[0] - 2, CELL[1] - 2), (*rgb(TILES[index]), 255))
        preview.paste(tile, (spot[0] + 1, spot[1] + 1))
        preview.alpha_composite(made, spot)
    size = (sheet.width * UPLOAD_SCALE, sheet.height * UPLOAD_SCALE)
    sheet.resize(size, Image.Resampling.NEAREST).save(OUT_PATH)
    PREVIEW_PATH.parent.mkdir(exist_ok=True)
    preview.resize((sheet.width * 7, sheet.height * 7), Image.Resampling.NEAREST).save(PREVIEW_PATH)
    print(f"{OUT_PATH} {size}")


if __name__ == "__main__":
    main()
