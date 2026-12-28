"""Draws the VIP seasons' looks (docs/VIP_SEASONS.md): the three champions' crowns, and for each theme a season's
border and crown, plain and animated.

Drawn by Claude (2026-12-28) with `make_vip_crowns.py`'s parts, so they're one family with the VIP crowns: a 1px
comic-ink outline, tones lit from the top-left, 4x nearest-neighbour upscaling.

Outputs (upload size):
  src/assets/UI/champion_crowns.png    3 cells of 56x46, first to third place -> 672x184
  src/assets/UI/season_<theme>.png     960x672: two rows of 5 crowns (44x36), then two of 5 borders (48x48). In both
                                       the first is the plain one and the next 8 are the animated one's frames.
  build/season_looks_preview.png       everything, magnified, with the borders around a dark picture

A new theme: a function pair and an entry in THEMES here, its colours in `Features/Shop/VipSeasonConfig.luau` (same
order), then upload the sheet and add its id to `UiIcons.Seasons`.
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_vip_crowns as m  # noqa: E402

UI = m.ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = m.ROOT / "build" / "season_looks_preview.png"
SCALE = 4
CROWN, BORDER, CHAMPION = (44, 36), (48, 48), (56, 46)
FRAMES = 8
COLUMNS = 5

ramp = m.ramp
ICE = ramp("F4FFFF", "A4E8FF", "4CA8F0", "1C4CA4")
SNOW = ramp("FFFFFF", "E4F4FF", "A8C8EC", "5474B0")
PETAL = ramp("FFF0F8", "FFA8D0", "EC5CA0", "8C2468")
LEAF = ramp("E0FFC0", "84DC64", "38A04C", "14583C")
STORM = ramp("E4D4FF", "A074FF", "6438D4", "341A84")
BOLT = ramp("FFFFE0", "FFF06C", "F0B828", "94641C")
JADE = ramp("DCFFE4", "68E49C", "20A870", "0C5C48")
SUN = ramp("FFFBD0", "FFD84C", "F49420", "9C4A10")
EMBER = ramp("FFE8A8", "FFB03C", "F07420", "98380C")
SILVER = ramp("FFFFFF", "D4E2F2", "8CA4C6", "46587C")


def on(cell: tuple[int, int]) -> m.Canvas:
    """A fresh canvas of that size; the crowns' parts are symmetric around its middle."""
    m.CELL = cell
    m.CX = (cell[0] - 1) // 2 if cell != CHAMPION else 27
    return m.Canvas()


# --- parts ---------------------------------------------------------------------------------------


def blade(put, x: float, y: float, angle: float, length: float, width: float, tones, kind: str = "shard") -> None:
    """A shard, leaf or ray from (x, y), `angle` degrees (0 right, 90 up), lit along its upper edge."""
    turn = math.radians(angle)
    ux, uy = math.cos(turn), -math.sin(turn)
    reach = math.ceil(length + width + 1)
    for py in range(math.floor(y) - reach, math.ceil(y) + reach + 1):
        for px in range(math.floor(x) - reach, math.ceil(x) + reach + 1):
            dx, dy = px - x, py - y
            along, across = dx * ux + dy * uy, -dx * uy + dy * ux
            if not -0.4 <= along <= length + 0.2:
                continue
            share = min(max(along, 0) / length, 1)
            if kind == "leaf":
                half = width * math.sin(math.pi * min(0.12 + share * 0.88, 1)) ** 0.8
            elif kind == "ray":
                half = width * (1 - share)
            else:
                half = width * (0.75 + 0.5 * share) if share < 0.45 else width * (1 - (share - 0.45) / 0.55)
            if abs(across) > half + 0.25:
                continue
            lit = across * (1 if ux >= 0 else -1)
            tone = 0 if lit < -half * 0.2 else (1 if lit < half * 0.45 else 2)
            put(px, py, tones[tone])


def blossom(put, x: int, y: int, size: float, tones, heart) -> None:
    """A five-petalled flower."""
    for petal in range(5):
        turn = math.radians(90 + petal * 72)
        cx, cy = x + math.cos(turn) * size, y - math.sin(turn) * size
        for py in range(math.floor(cy - size), math.ceil(cy + size) + 1):
            for px in range(math.floor(cx - size), math.ceil(cx + size) + 1):
                if math.hypot(px - cx, py - cy) <= size * 0.82:
                    away = (px - cx) + (py - cy)
                    put(px, py, tones[0 if away < -size * 0.35 else (1 if away < size * 0.55 else 2)])
    put(x, y, heart[0])
    for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        put(x + ox, y + oy, heart[1])


def bolt(put, spots: list[tuple[float, float]], width: float, tones) -> None:
    """A lightning bolt through `spots`, thinner towards its end."""
    steps = 40
    for index in range(len(spots) - 1):
        (ax, ay), (bx, by) = spots[index], spots[index + 1]
        for step in range(steps + 1):
            share = (index + step / steps) / (len(spots) - 1)
            x, y = ax + (bx - ax) * step / steps, ay + (by - ay) * step / steps
            half = width * (1 - share * 0.75)
            for ox in range(-3, 4):
                if abs(ox) <= half:
                    put(round(x) + ox, round(y), tones[0 if ox < 0 else (1 if ox == 0 else 2)])


def mirrored(canvas: m.Canvas):
    """Puts on both sides of the crown's middle."""

    def put(x: int, y: int, color) -> None:
        canvas.put(x, y, color)
        canvas.put(2 * m.CX - x, y, color)

    return put


def cornered(canvas: m.Canvas):
    """Puts in all four corners of a border."""
    wide, tall = BORDER

    def put(x: int, y: int, color) -> None:
        for px in (x, wide - 1 - x):
            for py in (y, tall - 1 - y):
                canvas.put(px, py, color)

    return put


def sided(canvas: m.Canvas):
    """Puts in the middle of a border's four sides: drawn once for the top, around x = 0."""
    wide, tall = BORDER

    def put(x: int, y: int, color) -> None:
        for flip in (x, -1 - x):
            canvas.put(wide // 2 + flip, y, color)
            canvas.put(wide // 2 + flip, tall - 1 - y, color)
            canvas.put(y, tall // 2 + flip, color)
            canvas.put(wide - 1 - y, tall // 2 + flip, color)

    return put


def frame(canvas: m.Canvas, tones, inset: int = 5, thick: int = 5) -> None:
    """The border's metal, lit from the top-left."""
    wide, tall = BORDER
    for y in range(inset, tall - inset):
        for x in range(inset, wide - inset):
            left, top, right, bottom = x - inset, y - inset, wide - inset - 1 - x, tall - inset - 1 - y
            deep = min(left, top, right, bottom)
            if deep >= thick:
                continue
            bright = deep == min(left, top)
            if deep == 0:
                tone = 0 if bright else 1
            elif deep == thick - 1:
                tone = 3
            elif deep == thick - 2:
                tone = 2
            else:
                tone = 1 if bright else 2
            canvas.put(x, y, tones[tone])


# --- the animated ones' light ---------------------------------------------------------------------


def shine(image: Image.Image, frame_index: int, far: float) -> None:
    """A band of light that crosses the picture in the frames 2 to 6."""
    if not 1 <= frame_index <= 5:
        return
    middle = -4 + (far + 8) * (frame_index - 1) / 4
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = image.getpixel((x, y))
            if a == 0 or (r, g, b) == m.INK:
                continue
            away = abs(x + (image.height - y) * 0.45 - middle)
            if away < 4:
                share = 0.75 if away < 2 else 0.4
                image.putpixel((x, y), tuple(round(c + (255 - c) * share) for c in (r, g, b)) + (a,))


def twinkle(canvas: m.Canvas, spots: list[tuple[int, int]], frame_index: int, color) -> None:
    """Sparks that swell and fade one after another."""
    for index, (x, y) in enumerate(spots):
        step = (frame_index + index * 3) % FRAMES
        size = {0: 0, 1: 1, 2: 2, 3: 1, 4: 0}.get(step)
        if size is not None:
            canvas.spark(x, y, size, m.WHITE if size < 2 else color)


# --- the themes -------------------------------------------------------------------------------------
# Each draws its crown and its border; `plus` is the animated one, with more on it.


def frost_crown(c: m.Canvas, plus: bool) -> None:
    put = mirrored(c)
    if plus:
        for angle, length in ((8, 15), (30, 17), (52, 17)):
            blade(put, m.CX + 7, 25, angle, length, 2.0, SNOW if angle == 30 else ICE)
    for dx, y, angle, length, width in ((11, 24, 68, 12, 1.9), (6, 23, 80, 14, 2.0), (0, 22, 90, 18, 2.4)):
        blade(put, m.CX + dx, y, angle, length, width, ICE)
    m.crown(c, 27, 12, [(12, 6), (6, 7), (0, 8)], 4, ICE, SNOW, 0.05)
    m.gem(c, 0, 22, 3, m.BLUE)
    m.gem(c, 8, 26, 1, m.BLUE)
    if plus:
        m.star(c, 0, 5, 4, SNOW)
        m.ball(c, 14, 16, SNOW)


def frost_border(c: m.Canvas, plus: bool) -> None:
    frame(c, ICE)
    put, side = cornered(c), sided(c)
    blade(put, 9, 9, 135, 11, 2.0, SNOW)
    blade(put, 14, 8, 112, 7, 1.6, ICE)
    blade(put, 8, 14, 158, 7, 1.6, ICE)
    if plus:
        blade(put, 19, 8, 100, 6, 1.4, SNOW)
        blade(put, 8, 19, 170, 6, 1.4, SNOW)
        for y in range(3, 11):
            for x in range(0, 1 + min(y - 3, 10 - y, 3)):
                side(x, y, m.BLUE[0 if y < 6 else (1 if y < 8 else 2)])


def bloom_crown(c: m.Canvas, plus: bool) -> None:
    put = mirrored(c)
    if plus:
        for angle, length in ((-4, 13), (18, 15), (42, 16), (64, 15)):
            blade(put, m.CX + 7, 26, angle, length, 2.1, LEAF if angle in (-4, 42) else PETAL, "leaf")
    m.crown(c, 27, 12, [(12, 11), (6, 9), (0, 13)], 3, m.GOLD, PETAL, 0.08)
    for dx, y, angle in ((13, 20, 30), (4, 13, 60)):
        blade(put, m.CX + dx, y, angle, 6, 1.5, LEAF, "leaf")
    blossom(c.put, m.CX, 11, 3.6, PETAL, m.GOLD)
    blossom(put, m.CX + 12, 15, 2.5, PETAL, m.GOLD)
    m.gem(c, 0, 24, 2, m.MAGENTA)
    m.ball(c, 7, 27, LEAF)
    if plus:
        m.star(c, 0, 2, 2, m.PEARL)


def bloom_border(c: m.Canvas, plus: bool) -> None:
    frame(c, PETAL)
    put, side = cornered(c), sided(c)
    blade(put, 12, 7, 20, 7, 1.8, LEAF, "leaf")
    blade(put, 7, 12, -110, 7, 1.8, LEAF, "leaf")
    blossom(put, 7, 7, 3.4, ramp("FFFFFF", "FFD8EC", "F490C0", "A03C78"), m.GOLD)
    if plus:
        blade(put, 20, 6, 14, 5, 1.5, m.GOLD, "leaf")
        blade(put, 6, 20, -104, 5, 1.5, m.GOLD, "leaf")
        for y in range(3, 11):
            for x in range(0, 1 + min(y - 3, 10 - y, 3)):
                side(x, y, m.MAGENTA[0 if y < 6 else (1 if y < 8 else 2)])


def storm_crown(c: m.Canvas, plus: bool) -> None:
    put = mirrored(c)
    if plus:
        for angle, length in ((-6, 13), (16, 16), (38, 17)):
            blade(put, m.CX + 7, 25, angle, length, 2.1, STORM if angle != 16 else SILVER)
    bolt(put, [(m.CX + 8, 24), (m.CX + 15, 15), (m.CX + 10, 14), (m.CX + 18, 2)], 2.2, BOLT)
    m.crown(c, 27, 12, [(12, 9), (6, 12), (0, 18)], 4, STORM, SILVER, 0.05)
    m.gem(c, 0, 20, 4, BOLT)
    m.ball(c, 6, 14, BOLT)
    m.gem(c, 8, 26, 1, BOLT)
    if plus:
        m.star(c, 0, 5, 4, BOLT)


def storm_border(c: m.Canvas, plus: bool) -> None:
    frame(c, STORM)
    put, side = cornered(c), sided(c)
    for size, x, y in ((5, 8, 8), (2, 16, 7), (2, 7, 16)):
        # Sharp stars of light, the big one on the corner.
        for angle in (0, 90, 180, 270):
            blade(put, x, y, angle, size + 2, size * 0.45, BOLT, "ray")
    bolt(put, [(9, 9), (4, 7), (7, 4), (1, 1)], 1.6, BOLT)
    if plus:
        for y in range(2, 11):
            for x in range(0, 1 + min(y - 2, 10 - y, 3)):
                side(x, y, BOLT[0 if y < 5 else (1 if y < 8 else 2)])


def jade_crown(c: m.Canvas, plus: bool) -> None:
    put = mirrored(c)
    if plus:
        for step in range(6):
            angle = -40 + step * 24
            turn = math.radians(angle)
            x, y = m.CX + math.cos(turn) * 15, 19 - math.sin(turn) * 13
            blade(put, x, y, angle + 62, 6.5, 1.8, m.GOLD if step % 2 else JADE, "leaf")
    m.crown(c, 27, 11, [(11, 12), (5, 11), (0, 16)], 4, m.GOLD, JADE, 0.08)
    for dx, y, angle in ((10, 22, 62), (4, 20, 76)):
        blade(put, m.CX + dx, y, angle, 9, 1.8, JADE, "leaf")
    blade(c.put, m.CX, 22, 90, 13, 2.4, JADE, "leaf")
    m.gem(c, 0, 21, 3, JADE)
    m.gem(c, 7, 27, 1, JADE)
    if plus:
        m.star(c, 0, 5, 4, m.PEARL)


def jade_border(c: m.Canvas, plus: bool) -> None:
    frame(c, JADE)
    put, side = cornered(c), sided(c)
    blade(put, 10, 10, 135, 12, 2.2, m.GOLD, "leaf")
    blade(put, 11, 8, 60, 6, 1.7, JADE, "leaf")
    blade(put, 12, 6, 14, 8, 1.7, m.GOLD, "leaf")
    blade(put, 8, 11, -150, 6, 1.7, JADE, "leaf")
    blade(put, 6, 12, -104, 8, 1.7, m.GOLD, "leaf")
    if plus:
        for y in range(3, 11):
            for x in range(0, 1 + min(y - 3, 10 - y, 3)):
                side(x, y, JADE[0 if y < 6 else (1 if y < 8 else 2)])


def solar_crown(c: m.Canvas, plus: bool) -> None:
    put = mirrored(c)
    rays = 7 if plus else 5
    for step in range(rays):
        angle = 90 - step * (84 / (rays - 1))
        blade(put, m.CX, 20, angle, (18 if step % 2 == 0 else 14) + (2 if plus else 0), 2.0, SUN if step % 2 == 0 else EMBER, "ray")
    for y in range(8, 24):
        for x in range(m.CX - 9, m.CX + 10):
            if math.hypot(x - m.CX, y - 17) <= 8.2:
                away = (x - m.CX) + (y - 17)
                c.put(x, y, SUN[0 if away < -4 else (1 if away < 5 else 2)])
    m.crown(c, 27, 12, [(12, 10), (6, 8), (0, 11)], 3, EMBER, m.GOLD, 0.08)
    m.gem(c, 0, 22, 3, m.FIRE)
    m.gem(c, 8, 26, 1, m.FIRE)
    if plus:
        m.ball(c, 13, 15, m.PEARL)


def solar_border(c: m.Canvas, plus: bool) -> None:
    frame(c, SUN)
    put, side = cornered(c), sided(c)
    for angle, length in ((135, 10), (100, 7), (170, 7), (62, 7), (208, 7)):
        blade(put, 9, 9, angle, length, 1.8, EMBER, "ray")
    for y in range(5, 14):
        for x in range(5, 14):
            if math.hypot(x - 9, y - 9) <= 3.6:
                away = x + y - 18
                put(x, y, m.PEARL[0] if away < -2 else SUN[1 if away < 3 else 2])
    if plus:
        for x, length in ((0, 8), (4, 6), (8, 5)):
            blade(side, x, 9, 90, length, 1.5, EMBER if x else SUN, "ray")


THEMES = [
    ("frost", frost_crown, frost_border, ICE[0]),
    ("bloom", bloom_crown, bloom_border, PETAL[1]),
    ("storm", storm_crown, storm_border, BOLT[1]),
    ("jade", jade_crown, jade_border, JADE[0]),
    ("solar", solar_crown, solar_border, SUN[1]),
]
CROWN_SPARKS = [(3, 6), (39, 9), (8, 1), (34, 2), (1, 20), (41, 22)]
BORDER_SPARKS = [(18, 2), (45, 17), (30, 45), (2, 31), (33, 3), (3, 14)]


def crown_cell(draw, frame_index: int | None, color) -> Image.Image:
    canvas = on(CROWN)
    draw(canvas, frame_index is not None)
    if frame_index is not None:
        twinkle(canvas, CROWN_SPARKS, frame_index, color)
    image = canvas.image()
    if frame_index is not None:
        shine(image, frame_index, CROWN[0] + CROWN[1] * 0.45)
    return image


def border_cell(draw, frame_index: int | None, color) -> Image.Image:
    canvas = on(BORDER)
    draw(canvas, frame_index is not None)
    if frame_index is not None:
        twinkle(canvas, BORDER_SPARKS, frame_index, color)
    image = canvas.image()
    if frame_index is not None:
        shine(image, frame_index, BORDER[0] + BORDER[1] * 0.45)
    return image


# --- the champions ------------------------------------------------------------------------------------

LAUREL_GOLD = ramp("FFF9C8", "FFD84C", "E09A20", "8C4E10")
LAUREL_SILVER = ramp("FFFFFF", "DCE8F6", "96AECC", "4C6286")
LAUREL_BRONZE = ramp("FFE0BC", "EE9E58", "B4622E", "6A3218")
DIGITS = {
    1: ("010", "110", "010", "010", "111"),
    2: ("111", "001", "111", "100", "111"),
    3: ("111", "001", "111", "001", "111"),
}


def laurel(c: m.Canvas, middle: float, rx: float, ry: float, count: int, tones) -> None:
    """Two branches around the crown: their stems, then leaves in pairs from the bottom up."""
    start, end = -72, 48
    for step in range(200):
        turn = math.radians(start + (end - start) * step / 199)
        for side in (1, -1):
            c.put(round(m.CX + side * math.cos(turn) * rx), round(middle - math.sin(turn) * ry), tones[2])
    for index in range(count):
        turn = math.radians(start + (end - start) * index / (count - 1))
        x, y = math.cos(turn) * rx, middle - math.sin(turn) * ry
        along = math.degrees(math.atan2(math.cos(turn) * ry, -math.sin(turn) * rx))
        length = 6.5 * (1 - 0.28 * index / (count - 1))
        m.feather(c, x, y, along - 38, length, 1.7, tones)
        if index < count - 1:
            m.feather(c, x, y, along + 34, length * 0.72, 1.45, tones)


def medal(c: m.Canvas, y: int, radius: int, rim, face, place: int) -> None:
    """A round medal with the place on it."""
    for oy in range(-radius - 1, radius + 2):
        for ox in range(-radius - 1, radius + 2):
            away = math.hypot(ox, oy)
            if away <= radius + 0.4:
                edge = away > radius - 1
                tone = (0 if ox + oy < 0 else 2) if edge else (2 if ox + oy < 1 else 3)
                c.put(m.CX + ox, y + oy, (rim if edge else face)[tone])
            elif away <= radius + 1.25:
                c.put(m.CX + ox, y + oy, m.INK)
    for row, line in enumerate(DIGITS[place]):
        for column, filled in enumerate(line):
            if filled == "1":
                c.put(m.CX - 1 + column, y - 2 + row, m.WHITE)


def first(c: m.Canvas) -> None:
    m.rays(c, 24, 7, 12, 22, m.GOLD, 76)
    laurel(c, 24, 20, 17, 7, LAUREL_GOLD)
    m.crown(c, 30, 13, [(13, 14), (7, 15), (0, 21)], 5, m.GOLD, m.RUBY, 0.12)
    m.gem(c, 0, 17, 3, m.RUBY)
    m.ball(c, 7, 14, m.PEARL)
    m.ball(c, 15, 15, m.RUBY)
    m.star(c, 0, 6, 5, m.PEARL)
    medal(c, 33, 6, m.GOLD, m.RUBY, 1)
    for x, y, size in ((5, 6, 1), (49, 6, 1), (13, 2, 0), (41, 2, 0), (2, 16, 0), (52, 16, 0)):
        c.spark(x, y, size)


def second(c: m.Canvas) -> None:
    laurel(c, 24, 20, 17, 7, LAUREL_SILVER)
    m.crown(c, 30, 12, [(12, 12), (6, 11), (0, 17)], 4, SILVER, m.BLUE, 0.1)
    m.gem(c, 0, 19, 2, m.BLUE)
    m.ball(c, 13, 17, m.BLUE)
    m.star(c, 0, 10, 4, m.CYAN)
    medal(c, 33, 6, SILVER, m.BLUE, 2)
    c.spark(7, 8, 1)
    c.spark(47, 8, 1)


def third(c: m.Canvas) -> None:
    laurel(c, 25, 19, 15, 6, LAUREL_BRONZE)
    m.crown(c, 30, 11, [(11, 10), (5, 9), (0, 14)], 3, m.BRONZE, m.GREEN, 0.08)
    m.gem(c, 0, 14, 2, m.GREEN)
    m.ball(c, 12, 19, m.GREEN)
    medal(c, 33, 6, m.BRONZE, m.GREEN, 3)


def grown(image: Image.Image, scale: int) -> Image.Image:
    return image.resize((image.width * scale, image.height * scale), Image.Resampling.NEAREST)


def main() -> None:
    champions = Image.new("RGBA", (CHAMPION[0] * 3, CHAMPION[1]), (0, 0, 0, 0))
    for index, draw in enumerate((first, second, third)):
        canvas = on(CHAMPION)
        draw(canvas)
        champions.paste(canvas.image(), (index * CHAMPION[0], 0))
    grown(champions, SCALE).save(UI / "champion_crowns.png")

    width = BORDER[0] * COLUMNS
    height = CROWN[1] * 2 + BORDER[1] * 2
    preview = Image.new("RGBA", (width * 2 + 8, (height + 8) * 3), (20, 28, 54, 255))
    for index, (name, crown, border, color) in enumerate(THEMES):
        sheet = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        back = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        for place in range(1 + FRAMES):
            frame_index = None if place == 0 else place - 1
            column, row = place % COLUMNS, place // COLUMNS
            sheet.paste(crown_cell(crown, frame_index, color), (column * CROWN[0], row * CROWN[1]))
            spot = (column * BORDER[0], CROWN[1] * 2 + row * BORDER[1])
            sheet.paste(border_cell(border, frame_index, color), spot)
            back.paste((9, 13, 28, 255), (spot[0] + 8, spot[1] + 8, spot[0] + 40, spot[1] + 40))
        grown(sheet, SCALE).save(UI / f"season_{name}.png")
        spot = (index % 2 * (width + 8), index // 2 * (height + 8))
        preview.alpha_composite(back, spot)
        preview.alpha_composite(sheet, spot)
    preview.alpha_composite(champions, (width + 8, (height + 8) * 2))
    PREVIEW_PATH.parent.mkdir(exist_ok=True)
    grown(preview, 3).save(PREVIEW_PATH)
    print("champions", champions.size, "sheet", (width * SCALE, height * SCALE))


if __name__ == "__main__":
    main()
