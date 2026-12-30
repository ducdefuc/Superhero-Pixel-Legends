"""Makes the guilds' own art (docs/GUILDS.md, "The look"): a night city of guild towers and the inside of your own.

Drawn here pixel by pixel, then enlarged:
  emblems.png                   the 24 banner emblems on one white sheet, in GuildBanners.EMBLEMS' order, to tint
  banner_cloth.png, banner_trim.png  a guild's banner: grey cloth to tint and its gold
  sky.png                       the night sky over the city, behind everything
  tower_roof_N, tower_body_N, tower_base_N (.png, and *_trim.png in white to tint)  the skyline's towers, 3 designs;
                                the body tiles upwards, so a higher level is a taller tower
  room_war, room_lab, room_trophy, room_missions, room_hall, room_vault (.png)  the headquarters' rooms, cut open
  roof.png                      the headquarters' roof edge, to tile
  slab.png                      a floor between two rooms, to tile
  projector.png, beam.png, spot.png  the hero signal: the lamp, its light and the disc on the clouds
  frame.png                     a card's frame in pale metal to tint, the size of the raid ones (cardBevel)
  panel.png                     a window's border, 9-slice, and panel_light.png its light strip to tint
  sign.png                      a room's name plate, 9-slice
  token.png, crate.png, crate_open.png  the guild's coin and the boss's supply crate
  valor.png                     VALOR: a hero's medal, a golden star on a blue ribbon
  ticket.png                    a guild boss ticket: the arena's in the guild token's violet, with a horned boss on it
  city_map.png                  CITY PATROL's map: the city at night from above, its eight places and the headquarters
  street.png                    the street a patrol walks, for its strip under the map
  pin.png                       a marker on the map, in white to tint
  secret_hero.png, secret_skin.png  stand-ins for the pass's last rewards until the real ones are drawn
  bag.png                       the Silent King's Bag, cut from its gear sheet (src/assets/Guild/silent_king_gear.png)
  bag_small.png                 the same for a small icon: no empty border, lighter, with a light rim

Run from the repo root: python tools/ui/make_guild_art.py
Everything goes to src/assets/UI/Guild, with build/guild_art_preview.png to look at. After uploading, the ids go in
UiIcons.Guild (src/ReplicatedStorage/Features/UI/UiIcons.luau).
"""

from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI" / "Guild"
PREVIEW_PATH = ROOT / "build" / "guild_art_preview.png"

INK = (10, 13, 22, 255)
CLEAR = (0, 0, 0, 0)
GOLD = [(255, 240, 160), (250, 200, 70), (206, 140, 34), (138, 84, 22)]
STEEL = [(196, 210, 236), (128, 146, 184), (78, 92, 128), (46, 56, 84), (28, 34, 54)]
WARM = (255, 214, 120)
CYAN = (110, 236, 255)


def new(width: int, height: int, color=CLEAR) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    image = Image.new("RGBA", (width, height), color)
    return image, ImageDraw.Draw(image)


def enlarge(image: Image.Image, scale: int) -> Image.Image:
    return image.resize((image.width * scale, image.height * scale), Image.Resampling.NEAREST)


def mix(a, b, t: float):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def bands(draw: ImageDraw.ImageDraw, box, top, bottom, steps: int):
    """A wall's color from top to bottom in a few flat steps."""
    x0, y0, x1, y1 = box
    height = y1 - y0 + 1
    for step in range(steps):
        a, b = y0 + height * step // steps, y0 + height * (step + 1) // steps - 1
        draw.rectangle((x0, a, x1, b), fill=mix(top, bottom, step / max(steps - 1, 1)))


def glow(image: Image.Image, center, radius, color, strength: float, steps: int = 5, squash: float = 1.0):
    """Light around a point, in flat rings, added to what's there."""
    data = np.asarray(image).astype(np.float32)
    ys, xs = np.mgrid[0 : image.height, 0 : image.width]
    far = np.sqrt((xs - center[0]) ** 2 + ((ys - center[1]) / squash) ** 2) / radius
    light = np.ceil(np.clip(1 - far, 0, 1) * steps) / steps * strength
    light = light * (data[..., 3] > 0)
    for c in range(3):
        data[..., c] = np.clip(data[..., c] + color[c] * light, 0, 255)
    image.paste(Image.fromarray(data.astype(np.uint8), "RGBA"))


def cone(image: Image.Image, top, half_top: float, bottom: float, half_bottom: float, color, strength: float):
    """A lamp's light falling from `top`, in flat bands that fade."""
    data = np.asarray(image).astype(np.float32)
    ys, xs = np.mgrid[0 : image.height, 0 : image.width]
    down = (ys - top[1]) / (bottom - top[1])
    half = half_top + (half_bottom - half_top) * down
    inside = (down >= 0) & (down <= 1) & (np.abs(xs - top[0]) <= half)
    light = inside * np.ceil((1 - down) * 4) / 4 * strength
    for c in range(3):
        data[..., c] = np.clip(data[..., c] + color[c] * light, 0, 255)
    image.paste(Image.fromarray(data.astype(np.uint8), "RGBA"))


def box(draw, x0, y0, x1, y1, face, light=None, dark=None, outline=INK):
    """A solid block with an ink outline, a lit top edge and a dark bottom one."""
    draw.rectangle((x0, y0, x1, y1), fill=face, outline=outline)
    if x1 - x0 > 2 and y1 - y0 > 2:
        draw.line((x0 + 1, y0 + 1, x1 - 1, y0 + 1), fill=light or mix(face, (255, 255, 255), 0.28))
        draw.line((x0 + 1, y1 - 1, x1 - 1, y1 - 1), fill=dark or mix(face, (0, 0, 0), 0.32))


# --- Emblems -------------------------------------------------------------------------------------------------------

CELL = 32
FINE = 16


class Stamp:
    """A shape on a 32 by 32 grid, drawn finely and then cut to whole pixels."""

    def __init__(self):
        self.mask = Image.new("L", (CELL * FINE, CELL * FINE), 0)
        self.draw = ImageDraw.Draw(self.mask)

    @staticmethod
    def up(points):
        return [(x * FINE, y * FINE) for x, y in points]

    def poly(self, points, on=True):
        self.draw.polygon(self.up(points), fill=255 if on else 0)
        return self

    def oval(self, cx, cy, rx, ry=None, on=True):
        ry = rx if ry is None else ry
        self.draw.ellipse(((cx - rx) * FINE, (cy - ry) * FINE, (cx + rx) * FINE, (cy + ry) * FINE), fill=255 if on else 0)
        return self

    def rect(self, x0, y0, x1, y1, on=True):
        self.draw.rectangle((x0 * FINE, y0 * FINE, x1 * FINE - 1, y1 * FINE - 1), fill=255 if on else 0)
        return self

    def line(self, points, width, on=True):
        fine = self.up(points)
        self.draw.line(fine, fill=255 if on else 0, width=round(width * FINE), joint="curve")
        for x, y in (fine[0], fine[-1]):
            r = width * FINE / 2
            self.draw.ellipse((x - r, y - r, x + r, y + r), fill=255 if on else 0)
        return self

    def ring(self, cx, cy, rx, ry, angle, width, on=True):
        turn = math.radians(angle)
        points = []
        for step in range(73):
            a = step / 72 * math.tau
            x, y = math.cos(a) * rx, math.sin(a) * ry
            points.append((cx + x * math.cos(turn) - y * math.sin(turn), cy + x * math.sin(turn) + y * math.cos(turn)))
        return self.line(points, width, on)

    def picture(self) -> Image.Image:
        small = np.asarray(self.mask.resize((CELL, CELL), Image.Resampling.BOX)) >= 128
        out = np.zeros((CELL, CELL, 4), np.uint8)
        pad = np.pad(small, 2)
        around = np.zeros_like(small)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                around |= pad[2 + dy : 2 + dy + CELL, 2 + dx : 2 + dx + CELL]
        out[around & ~small] = INK
        # Lit from the top left: the lower right edge is a step darker, and a little the lower half.
        below = pad[3 : 3 + CELL, 2 : 2 + CELL] & pad[2 : 2 + CELL, 3 : 3 + CELL]
        above = pad[1 : 1 + CELL, 2 : 2 + CELL] & pad[2 : 2 + CELL, 1 : 1 + CELL]
        shade = np.where(np.arange(CELL)[:, None] > 17, 226, 242) * np.ones((CELL, CELL))
        shade = np.where(~below, 184, np.where(~above, 255, shade))
        for c in range(3):
            out[..., c] = np.where(small, shade, out[..., c])
        out[..., 3] = np.where(small | around, 255, 0)
        return Image.fromarray(out, "RGBA")


def star(cx, cy, outer, inner, points=5, turn=-90):
    return [
        (
            cx + math.cos(math.radians(turn + i * 180 / points)) * (outer if i % 2 == 0 else inner),
            cy + math.sin(math.radians(turn + i * 180 / points)) * (outer if i % 2 == 0 else inner),
        )
        for i in range(points * 2)
    ]


def curve(a, b, c, steps=14):
    """A bend from a to c pulled towards b."""
    return [
        (
            (1 - t) ** 2 * a[0] + 2 * (1 - t) * t * b[0] + t * t * c[0],
            (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * b[1] + t * t * c[1],
        )
        for t in (i / steps for i in range(steps + 1))
    ]


def emblems() -> list[Image.Image]:
    made = []

    def add(stamp: Stamp):
        made.append(stamp.picture())

    # Star
    add(Stamp().poly(star(16, 17, 14.5, 6.2)))
    # Bolt
    add(Stamp().poly([(18.5, 2), (6, 18), (14, 18), (10.5, 30), (26, 12.5), (17.5, 12.5), (23, 2)]))
    # Shield
    s = Stamp().poly([(4, 5), (16, 2), (28, 5)] + curve((28, 5), (28.5, 22), (16, 30)) + curve((16, 30), (3.5, 22), (4, 5)))
    s.poly([(7, 7.6), (16, 5.3), (25, 7.6)] + curve((25, 7.6), (25, 20.5), (16, 26.8)) + curve((16, 26.8), (7, 20.5), (7, 7.6)), False)
    s.poly(star(16, 15.5, 7.6, 3.4))
    add(s)
    # Fist
    s = Stamp()
    for i, top in enumerate((6, 4, 4, 6)):
        s.rect(6 + i * 5, top, 10 + i * 5, 15)
    s.rect(2, 12, 5, 22).rect(6, 16, 19, 21).rect(20, 16, 26, 21).rect(5, 22, 25, 25).rect(8, 26, 23, 30)
    add(s)
    # Crown
    s = Stamp().poly([(3, 9), (9.5, 16.5), (16, 5), (22.5, 16.5), (29, 9), (26, 23), (6, 23)])
    s.oval(3.5, 8, 2.2).oval(16, 4, 2.4).oval(28.5, 8, 2.2).rect(6, 24.4, 26, 28)
    add(s)
    # Skull
    s = Stamp().oval(16, 13, 12, 11).rect(9.5, 21, 22.5, 29)
    s.oval(10.8, 14, 3.4, 3.8, False).oval(21.2, 14, 3.4, 3.8, False).poly([(16, 17.4), (13.8, 21.4), (18.2, 21.4)], False)
    for x in (12, 16, 20):
        s.rect(x, 25, x + 1, 30, False)
    add(s)
    # Flame
    s = Stamp().poly(
        curve((17, 2), (26, 11), (26.5, 19)) + curve((26.5, 19), (26.5, 29.5), (16, 30)) + curve((16, 30), (5.5, 29.5), (5.5, 20))
        + curve((5.5, 20), (6, 14), (10, 10)) + curve((10, 10), (11, 15), (13.5, 15.6)) + curve((13.5, 15.6), (18, 11), (17, 2))
    )
    s.poly(curve((17, 16), (23, 21), (20.5, 26)) + curve((20.5, 26), (16, 30), (11.5, 26)) + curve((11.5, 26), (11, 23), (14, 21)) + curve((14, 21), (17, 20), (17, 16)), False)
    add(s)
    # Wing
    s = Stamp()
    s.poly(curve((3, 26), (4, 6), (29, 3)) + curve((29, 3), (27, 9.5), (17, 11)) + curve((17, 11), (8, 13), (3, 26)))
    s.poly(curve((8, 18.5), (13, 12.6), (26, 11)) + curve((26, 11), (23, 16.6), (15.5, 17.4)) + curve((15.5, 17.4), (10, 18), (6.5, 23)))
    s.poly(curve((8, 24.4), (13, 19), (22.5, 18)) + curve((22.5, 18), (20, 23), (14, 23.4)) + curve((14, 23.4), (9, 24), (5, 29)))
    add(s)
    # Swords
    s = Stamp()
    for side in (1, -1):
        def m(x, y, side=side):
            return (16 + (x - 16) * side, y)
        if side == -1:
            s.line([m(7, 26), m(27, 4)], 6.4, False)
        s.poly([m(28.5, 3), m(28, 7.6), m(12.6, 23), m(9, 19.4), m(24, 3.6)])
        s.line([m(6.6, 17.4), m(14.6, 25.4)], 2.4)
        s.line([m(8.6, 23.4), m(4.4, 27.6)], 2.8)
    add(s)
    # Eye
    s = Stamp().poly(curve((1.5, 16), (16, 0.5), (30.5, 16)) + curve((30.5, 16), (16, 31.5), (1.5, 16)))
    s.oval(16, 16, 6.4, None, False).oval(16, 16, 4.4).oval(17.6, 14.4, 1.2, None, False)
    add(s)
    # Atom
    s = Stamp()
    for angle in (0, 60, 120):
        s.ring(16, 16, 14, 5, angle, 1.7)
    s.oval(16, 16, 4.6, None, False).oval(16, 16, 3.3)
    add(s)
    # Wolf
    s = Stamp().poly([(4.5, 1.5), (11.5, 8.5), (20.5, 8.5), (27.5, 1.5), (29, 14), (27, 20), (21, 22.5), (18.6, 29), (13.4, 29), (11, 22.5), (5, 20), (3, 14)])
    s.poly([(7.6, 13.6), (13.6, 17), (10, 18.6)], False).poly([(24.4, 13.6), (18.4, 17), (22, 18.6)], False)
    s.poly([(13.8, 25), (18.2, 25), (16, 27.6)], False)
    s.poly([(16, 10), (17.2, 16), (14.8, 16)], False)
    add(s)
    # Spider
    s = Stamp().oval(16, 20, 4.6, 6.4).oval(16, 11.6, 3.2, 3)
    for side in (1, -1):
        def m(x, y, side=side):
            return (16 + (x - 16) * side, y)
        s.line([m(17, 12), m(23, 8), m(24.6, 1.8)], 1.5).line([m(18, 13.6), m(26, 12), m(29.6, 6.6)], 1.5)
        s.line([m(18, 15.4), m(26, 17.4), m(29.8, 23)], 1.5).line([m(17.6, 16.6), m(23.6, 22), m(25, 30)], 1.5)
    add(s)
    # Hammer
    s = Stamp().rect(4, 4, 28, 15).poly([(2.4, 6), (4.5, 4), (4.5, 15), (2.4, 13)]).poly([(29.6, 6), (27.5, 4), (27.5, 15), (29.6, 13)])
    s.rect(8.6, 4, 9.8, 15, False).rect(22.2, 4, 23.4, 15, False)
    s.rect(14, 16, 18, 27).rect(13, 27.8, 19, 30.4)
    add(s)
    # Moon
    s = Stamp().oval(14.6, 16, 13).oval(20.4, 12.6, 10.6, None, False).poly(star(23.4, 11.6, 5.4, 2.2))
    add(s)
    # Sun
    s = Stamp()
    for i in range(8):
        a = math.radians(i * 45)
        side = math.radians(i * 45 + 90)
        s.poly([
            (16 + math.cos(a) * 14.8, 16 + math.sin(a) * 14.8),
            (16 + math.cos(a) * 9.6 + math.cos(side) * 3, 16 + math.sin(a) * 9.6 + math.sin(side) * 3),
            (16 + math.cos(a) * 9.6 - math.cos(side) * 3, 16 + math.sin(a) * 9.6 - math.sin(side) * 3),
        ])
    s.oval(16, 16, 9.2, None, False).oval(16, 16, 7.4)
    add(s)
    # Diamond
    s = Stamp().poly([(8.5, 4), (23.5, 4), (30, 12.4), (16, 29.6), (2, 12.4)])
    s.line([(3, 12.4), (29, 12.4)], 1.1, False).line([(11.6, 12.4), (16, 28)], 1, False).line([(20.4, 12.4), (16, 28)], 1, False)
    s.line([(11.6, 12.4), (16, 4)], 1, False).line([(20.4, 12.4), (16, 4)], 1, False)
    add(s)
    # Claw
    s = Stamp()
    for i in range(3):
        x = 9 * i
        s.poly(curve((9.4 + x, 2.6), (5.4 + x, 14), (1.6 + x, 29.4)) + curve((1.6 + x, 29.4), (11.4 + x, 18), (9.4 + x, 2.6)))
    add(s)
    # Rocket
    s = Stamp().poly(curve((16, 1), (23.6, 8), (22, 21)) + curve((10, 21), (8.4, 8), (16, 1)))
    s.poly([(8.6, 13), (3.6, 20), (3.6, 26), (9.4, 21.4)]).poly([(23.4, 13), (28.4, 20), (28.4, 26), (22.6, 21.4)])
    s.oval(16, 11, 2.8, None, False).poly([(11.6, 22.6), (20.4, 22.6), (18.6, 26), (16, 31), (13.4, 26)])
    add(s)
    # Heart
    add(Stamp().oval(9.7, 10.6, 7.2).oval(22.3, 10.6, 7.2).poly([(3, 13.4), (29, 13.4), (16, 29.4)]).rect(9, 9, 23, 14))
    # Snake
    s = Stamp().line(
        curve((8, 28), (26, 31), (25, 23.4)) + curve((25, 23.4), (23, 18), (15, 18)) + curve((15, 18), (5, 17.4), (7, 10.6)) + curve((7, 10.6), (9, 5), (17, 5.6)),
        4,
    )
    s.oval(20, 6.6, 5.4, 4.2).oval(21.6, 5.4, 1.1, None, False).line([(25, 7.4), (28.4, 8)], 1.2).line([(28, 8), (30.2, 6.4)], 1).line([(28, 8), (30.2, 9.8)], 1)
    add(s)
    # Planet
    s = Stamp().ring(16, 16, 14.6, 4.6, -24, 2.2).oval(16, 16, 10, None, False).oval(16, 16, 8.4)
    s.line([(4, 20.4), (10, 20), (17, 18.4), (24, 14.6), (28.4, 11.2)], 4.6, False).line([(3.2, 21), (10, 20), (17, 18.4), (24, 14.6), (28.8, 10.6)], 2.1)
    add(s)
    # Mask
    s = Stamp().poly(
        curve((1.5, 9), (9, 5.6), (16, 9.4)) + curve((16, 9.4), (23, 5.6), (30.5, 9)) + curve((30.5, 9), (30, 22), (22, 23.4))
        + curve((22, 23.4), (18, 23), (16, 18.6)) + curve((16, 18.6), (14, 23), (10, 23.4)) + curve((10, 23.4), (2, 22), (1.5, 9))
    )
    s.poly(curve((5.6, 13), (10, 11), (13.6, 16)) + curve((13.6, 16), (9, 20), (5.6, 13)), False)
    s.poly(curve((26.4, 13), (22, 11), (18.4, 16)) + curve((18.4, 16), (23, 20), (26.4, 13)), False)
    add(s)
    # Tower
    s = Stamp().rect(15.2, 1, 16.8, 7).rect(12, 6, 20, 12).rect(9, 11, 23, 30).rect(3.6, 18, 8, 30).rect(24, 20, 28.4, 30)
    for y in (14, 18, 22):
        for x in (11.4, 15.2, 19):
            s.rect(x, y, x + 1.8, y + 2, False)
    s.rect(14.4, 26, 17.6, 30, False)
    add(s)
    assert len(made) == 24
    return made


def emblem_sheet() -> Image.Image:
    sheet = Image.new("RGBA", (CELL * 6, CELL * 4), CLEAR)
    for index, picture in enumerate(emblems()):
        sheet.alpha_composite(picture, (index % 6 * CELL, index // 6 * CELL))
    return enlarge(sheet, 4)


# --- The banner ----------------------------------------------------------------------------------------------------

BANNER = (64, 100)


def banner_shape(inset: int):
    w, h = BANNER
    left, right = 6 + inset, w - 7 - inset
    return [(left, 8 + inset), (right, 8 + inset), (right, h - 26 - inset // 2), (w // 2, h - 6 - inset * 1.4), (w // 2 - 1, h - 6 - inset * 1.4), (left, h - 26 - inset // 2)]


def banner() -> dict[str, Image.Image]:
    w, h = BANNER
    mask = Image.new("L", BANNER, 0)
    ImageDraw.Draw(mask).polygon(banner_shape(0), fill=255)
    ys, xs = np.mgrid[0:h, 0:w]
    # Folds: soft waves that lean with the height, in five greys.
    wave = np.sin(xs * 0.36 + np.sin(ys * 0.05) * 1.6) * 0.5 + np.sin(xs * 0.15 + ys * 0.02 + 1) * 0.5
    grey = 196 + np.round(wave * 2.2) * 13 - np.round((ys / h) * 3) * 6
    grey = np.where(ys < 13, grey - 26, grey)
    data = np.zeros((h, w, 4), np.uint8)
    for c in range(3):
        data[..., c] = np.clip(grey, 0, 255)
    data[..., 3] = np.asarray(mask)
    cloth = Image.fromarray(data, "RGBA")

    trim, draw = new(w, h)
    outer = banner_shape(0)
    draw.line(outer + outer[:1], fill=INK, width=5)
    draw.line(outer + outer[:1], fill=GOLD[1], width=3)
    draw.line([outer[0], outer[-1]], fill=GOLD[0], width=1)
    draw.line([outer[1], outer[2], outer[3]], fill=GOLD[2], width=1)
    inner = banner_shape(5)
    draw.line(inner + inner[:1], fill=(*GOLD[1], 150), width=1)
    # The rod, with a spear head at each end, and the point's tassel.
    draw.rectangle((1, 3, w - 2, 9), fill=INK)
    draw.rectangle((2, 4, w - 3, 8), fill=GOLD[1])
    draw.line((2, 4, w - 3, 4), fill=GOLD[0])
    draw.line((2, 8, w - 3, 8), fill=GOLD[3])
    for x in (0, w - 7):
        draw.rectangle((x, 2, x + 6, 10), fill=INK)
        draw.rectangle((x + 1, 3, x + 5, 9), fill=GOLD[2])
        draw.rectangle((x + 1, 3, x + 4, 6), fill=GOLD[0])
    draw.rectangle((w // 2 - 3, h - 9, w // 2 + 2, h - 1), fill=INK)
    draw.rectangle((w // 2 - 2, h - 8, w // 2 + 1, h - 2), fill=GOLD[1])
    draw.line((w // 2 - 2, h - 8, w // 2 - 2, h - 2), fill=GOLD[0])
    return {"banner_cloth": enlarge(cloth, 4), "banner_trim": enlarge(trim, 4)}


# --- The sky -------------------------------------------------------------------------------------------------------


def sky() -> Image.Image:
    rng = random.Random(7)
    w, h = 320, 180
    image, draw = new(w, h, (0, 0, 0, 255))
    stops = [(0, (8, 10, 30)), (0.3, (17, 22, 58)), (0.55, (38, 38, 96)), (0.76, (84, 58, 136)), (0.9, (150, 84, 146)), (1, (208, 118, 138))]
    levels = 30
    for y in range(h):
        # Flat bands with a dithered seam.
        for x in range(w):
            t = y / h + (0.012 if (x + y) % 2 else 0)
            t = min(math.floor(t * levels) / levels, 1)
            for (a, ca), (b, cb) in zip(stops, stops[1:]):
                if a <= t <= b:
                    image.putpixel((x, y), (*mix(ca, cb, (t - a) / (b - a)), 255))
                    break
    for _ in range(120):
        x, y = rng.randrange(w), int(rng.random() ** 1.6 * h * 0.62)
        shine = rng.choice([(255, 255, 255), (190, 208, 255), (255, 232, 200)])
        image.putpixel((x, y), (*mix(image.getpixel((x, y)), shine, rng.choice([0.35, 0.6, 1])), 255))
    # A big moon behind the clouds.
    for r, color in ((17, (62, 66, 128)), (13, (214, 220, 246)), (12, (240, 242, 255))):
        draw.ellipse((262 - r, 34 - r, 262 + r, 34 + r), fill=color)
    for cx, cy, r in ((257, 30, 3), (266, 38, 2), (264, 27, 1), (258, 40, 1)):
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(206, 212, 240))
    # Clouds: long flat puffs.
    for cx, cy, width, color in ((60, 52, 74, (30, 34, 84)), (180, 40, 60, (28, 32, 80)), (270, 58, 80, (42, 42, 100)), (120, 78, 90, (54, 48, 112)), (30, 92, 60, (74, 58, 128)), (250, 92, 90, (84, 62, 134))):
        for i in range(9):
            x = cx - width / 2 + width * i / 8
            r = 3 + 5 * math.sin(math.pi * i / 8) * (0.7 + 0.3 * rng.random())
            draw.ellipse((x - r * 2, cy - r, x + r * 2, cy + r * 0.45), fill=color)
        draw.rectangle((cx - width / 2, cy + 1, cx + width / 2, cy + 2), fill=mix(color, (120, 120, 190), 0.14))
    # The far city, three rows deep.
    for base, tall, color, window, step in (
        (150, 44, (64, 48, 116), None, 9),
        (164, 40, (42, 34, 88), (150, 110, 150), 12),
        (180, 38, (22, 21, 54), (255, 206, 120), 15),
    ):
        x = -4
        while x < w:
            width = rng.randrange(step - 3, step + 6)
            top = base - rng.randrange(tall // 3, tall)
            draw.rectangle((x, top, x + width, h), fill=color)
            style = rng.random()
            if style < 0.3:
                draw.rectangle((x + 2, top - 4, x + width - 2, top), fill=color)
            if style < 0.18:
                draw.line((x + width // 2, top - 12, x + width // 2, top), fill=color)
            if window:
                for wy in range(top + 3, min(base + 10, h), 4):
                    for wx in range(x + 2, x + width - 1, 3):
                        if rng.random() < 0.34:
                            draw.point((wx, wy), fill=mix(color, window, rng.choice([0.4, 0.7, 1])))
            x += width + rng.randrange(0, 3)
    return enlarge(image, 3)


# --- Towers --------------------------------------------------------------------------------------------------------

TOWER_W = 72


def windows(draw, x0, x1, y0, y1, gap_x, gap_y, size, rng, on, off, share=0.55):
    for y in range(y0, y1 - size[1] + 1, gap_y):
        for x in range(x0, x1 - size[0] + 1, gap_x):
            lit = rng.random() < share
            draw.rectangle((x, y, x + size[0] - 1, y + size[1] - 1), fill=on if lit else off)
            if lit and size[1] > 2:
                draw.line((x, y, x + size[0] - 1, y), fill=mix(on, (255, 255, 255), 0.5))


def towers() -> dict[str, Image.Image]:
    made: dict[str, Image.Image] = {}
    walls = [((52, 60, 96), (34, 40, 70)), ((66, 56, 88), (42, 34, 62)), ((44, 70, 88), (28, 46, 62))]
    lights = [WARM, (255, 190, 130), (160, 236, 255)]
    for design in range(3):
        rng = random.Random(design + 3)
        face, side = walls[design]
        light, dark = mix(face, (255, 255, 255), 0.16), mix(side, (0, 0, 0), 0.4)
        off = mix(side, (0, 0, 0), 0.25)
        x0, x1 = 6, TOWER_W - 7
        # The body: one storey-block that repeats upwards.
        body, draw = new(TOWER_W, 32)
        draw.rectangle((x0, 0, x1, 31), fill=face)
        draw.rectangle((x1 - 9, 0, x1, 31), fill=side)
        draw.line((x0 + 1, 0, x0 + 1, 31), fill=light)
        draw.line((x0, 0, x0, 31), fill=INK)
        draw.line((x1, 0, x1, 31), fill=INK)
        draw.line((x0 + 1, 31, x1 - 1, 31), fill=dark)
        draw.line((x0 + 1, 0, x1 - 1, 0), fill=light)
        if design == 1:
            windows(draw, x0 + 5, x1 - 10, 4, 30, 8, 9, (4, 6), rng, lights[1], off)
            windows(draw, x1 - 7, x1 - 1, 4, 30, 5, 9, (3, 6), rng, mix(lights[1], side, 0.4), off)
        elif design == 2:
            for y in (4, 13, 22):
                draw.rectangle((x0 + 4, y, x1 - 12, y + 5), fill=off)
                for x in range(x0 + 4, x1 - 12, 6):
                    if rng.random() < 0.6:
                        draw.rectangle((x, y, x + 4, y + 5), fill=mix(lights[2], face, 0.2))
                        draw.line((x, y, x + 4, y), fill=(230, 252, 255))
                draw.rectangle((x1 - 8, y, x1 - 2, y + 5), fill=mix(off, lights[2], 0.2))
        else:
            windows(draw, x0 + 4, x1 - 10, 3, 31, 6, 7, (3, 4), rng, lights[0], off)
            windows(draw, x1 - 7, x1 - 1, 3, 31, 4, 7, (2, 4), rng, mix(lights[0], side, 0.4), off)
        made[f"tower_body_{design + 1}"] = enlarge(body, 3)
        trim, tdraw = new(TOWER_W, 32)
        for x in (x0 + 2, x1 - 11):
            tdraw.line((x, 0, x, 31), fill=(255, 255, 255, 255))
        made[f"tower_body_{design + 1}_trim"] = enlarge(trim, 3)
        # The roof.
        roof, draw = new(TOWER_W, 56)
        trim, tdraw = new(TOWER_W, 56)
        mid = TOWER_W // 2
        if design == 0:
            box(draw, 14, 36, TOWER_W - 15, 55, face, light, dark)
            draw.rectangle((TOWER_W - 24, 38, TOWER_W - 16, 54), fill=side)
            box(draw, 24, 22, TOWER_W - 25, 36, face, light, dark)
            draw.polygon([(26, 22), (TOWER_W - 27, 22), (mid + 2, 8), (mid - 3, 8)], fill=side, outline=INK)
            draw.line((mid, 0, mid, 9), fill=INK, width=3)
            draw.line((mid, 0, mid, 9), fill=STEEL[0])
            windows(draw, 18, TOWER_W - 26, 41, 53, 6, 6, (3, 3), rng, lights[0], off)
            tdraw.rectangle((15, 37, TOWER_W - 16, 38), fill=(255, 255, 255))
            tdraw.rectangle((25, 23, TOWER_W - 26, 24), fill=(255, 255, 255))
            tdraw.rectangle((mid - 1, 0, mid + 1, 2), fill=(255, 255, 255))
        elif design == 1:
            box(draw, 9, 42, TOWER_W - 10, 55, face, light, dark)
            # A water tank and a flat cornice.
            draw.rectangle((16, 34, 18, 42), fill=INK)
            draw.rectangle((30, 34, 32, 42), fill=INK)
            box(draw, 13, 18, 35, 35, (112, 78, 62), (152, 112, 86), (74, 48, 42))
            for x in (18, 24, 30):
                draw.line((x, 20, x, 33), fill=(84, 56, 48))
            draw.polygon([(12, 18), (36, 18), (24, 9)], fill=(82, 58, 60), outline=INK)
            box(draw, 44, 30, 58, 42, side, face, dark)
            tdraw.rectangle((10, 43, TOWER_W - 11, 45), fill=(255, 255, 255))
            tdraw.rectangle((45, 31, 57, 32), fill=(255, 255, 255))
        else:
            box(draw, 8, 44, TOWER_W - 9, 55, face, light, dark)
            draw.pieslice((16, 16, TOWER_W - 17, 72), 180, 360, fill=mix(lights[2], face, 0.35), outline=INK)
            draw.pieslice((20, 20, TOWER_W - 27, 64), 190, 262, fill=mix(lights[2], (255, 255, 255), 0.4))
            box(draw, 8, 44, TOWER_W - 9, 55, face, light, dark)
            for x in (28, mid, 44):
                draw.line((x, 18 if x == mid else 21, x, 43), fill=dark)
            draw.line((mid, 4, mid, 17), fill=INK, width=3)
            draw.line((mid, 4, mid, 17), fill=STEEL[0])
            tdraw.rectangle((9, 45, TOWER_W - 10, 47), fill=(255, 255, 255))
            tdraw.rectangle((mid - 1, 2, mid + 1, 5), fill=(255, 255, 255))
        made[f"tower_roof_{design + 1}"] = enlarge(roof, 3)
        made[f"tower_roof_{design + 1}_trim"] = enlarge(trim, 3)
        # The foot, with the door.
        base, draw = new(TOWER_W, 30)
        box(draw, 2, 4, TOWER_W - 3, 29, side, face, dark)
        draw.rectangle((3, 9, TOWER_W - 4, 10), fill=dark)
        draw.rectangle((mid - 9, 13, mid + 8, 29), fill=INK)
        draw.rectangle((mid - 8, 14, mid - 1, 29), fill=mix(lights[design], (60, 40, 40), 0.25))
        draw.rectangle((mid + 1, 14, mid + 7, 29), fill=mix(lights[design], (60, 40, 40), 0.1))
        for x in (9, 18, TOWER_W - 26, TOWER_W - 17):
            draw.rectangle((x, 15, x + 6, 23), fill=INK)
            draw.rectangle((x + 1, 16, x + 5, 22), fill=mix(lights[design], side, 0.35))
        made[f"tower_base_{design + 1}"] = enlarge(base, 3)
        trim, tdraw = new(TOWER_W, 30)
        tdraw.rectangle((mid - 13, 10, mid + 12, 12), fill=(255, 255, 255))
        tdraw.rectangle((3, 5, TOWER_W - 4, 6), fill=(255, 255, 255))
        made[f"tower_base_{design + 1}_trim"] = enlarge(trim, 3)
    return made


# --- The headquarters' rooms ---------------------------------------------------------------------------------------


def panels(draw, w, top, bottom, step, color):
    """The seams of a wall's plates."""
    for x in range(step // 2, w, step):
        draw.line((x, top, x, bottom), fill=color)
    draw.line((0, (top + bottom) // 2, w, (top + bottom) // 2), fill=color)


def floor(draw, w, y0, h, near, far, line):
    """Tiles running towards you."""
    bands(draw, (0, y0, w, h), far, near, 4)
    draw.line((0, y0, w, y0), fill=INK)
    draw.line((0, y0 + 1, w, y0 + 1), fill=mix(far, (255, 255, 255), 0.2))
    for i in range(-14, 15):
        draw.line((w / 2 + i * w / 18, y0 + 2, w / 2 + i * w / 10, h), fill=line)
    draw.line((0, y0 + (h - y0) * 0.42, w, y0 + (h - y0) * 0.42), fill=line)


def screen(draw, x0, y0, x1, y1, back, grid_color, step=6):
    draw.rectangle((x0 - 3, y0 - 3, x1 + 3, y1 + 3), fill=INK)
    draw.rectangle((x0 - 2, y0 - 2, x1 + 2, y1 + 2), fill=STEEL[2])
    draw.line((x0 - 2, y0 - 2, x1 + 2, y0 - 2), fill=STEEL[1])
    draw.rectangle((x0 - 1, y0 - 1, x1 + 1, y1 + 1), fill=INK)
    draw.rectangle((x0, y0, x1, y1), fill=back)
    for x in range(x0 + step, x1, step):
        draw.line((x, y0, x, y1), fill=grid_color)
    for y in range(y0 + step, y1, step):
        draw.line((x0, y, x1, y), fill=grid_color)


def room_war() -> Image.Image:
    w, h = 188, 114
    rng = random.Random(11)
    image, draw = new(w, h, (0, 0, 0, 255))
    bands(draw, (0, 0, w, 88), (22, 20, 40), (44, 32, 58), 6)
    panels(draw, w, 0, 88, 30, (16, 14, 30))
    floor(draw, w, 88, h, (26, 20, 36), (52, 34, 54), (18, 14, 28))
    # Alarm lights along the ceiling.
    draw.rectangle((0, 0, w, 5), fill=(18, 16, 30))
    draw.line((0, 6, w, 6), fill=INK)
    for x in range(12, w, 27):
        box(draw, x - 5, 4, x + 5, 8, (224, 48, 62), (255, 140, 130), (140, 20, 40))
    # The big monitor: he's shown on it by the game.
    screen(draw, 46, 15, 141, 74, (38, 10, 26), (62, 16, 38), 8)
    # Side monitors: a radar, bars, a map and a pulse.
    screen(draw, 8, 18, 33, 40, (10, 26, 34), (16, 42, 52))
    draw.ellipse((13, 21, 28, 37), outline=(60, 200, 190))
    draw.ellipse((17, 25, 24, 33), outline=(40, 130, 130))
    draw.line((20, 29, 26, 23), fill=(150, 255, 236))
    draw.point((25, 32), fill=(255, 90, 90))
    screen(draw, 8, 50, 33, 70, (28, 14, 30), (46, 22, 44))
    for i, tall in enumerate((6, 11, 8, 15, 12)):
        draw.rectangle((10 + i * 5, 69 - tall, 12 + i * 5, 69), fill=(255, 98, 88) if tall > 11 else (230, 160, 80))
    screen(draw, 154, 18, 179, 40, (24, 12, 26), (42, 20, 40))
    points = [(154 + i, 30 - (0 if i % 9 < 5 else (7 if i % 9 == 6 else -5 if i % 9 == 7 else 1))) for i in range(26)]
    draw.line(points, fill=(255, 120, 110))
    screen(draw, 154, 50, 179, 70, (12, 24, 36), (18, 38, 54))
    draw.polygon([(157, 60), (163, 53), (170, 56), (176, 54), (175, 64), (166, 67), (158, 66)], fill=(40, 104, 116), outline=(90, 200, 200))
    draw.rectangle((168, 59, 169, 60), fill=(255, 80, 80))
    # Consoles in front, their keys lit.
    for x0 in (16, 118):
        draw.polygon([(x0, 90), (x0 + 53, 90), (x0 + 57, 99), (x0 - 4, 99)], fill=STEEL[2], outline=INK)
        box(draw, x0 - 4, 99, x0 + 57, 110, STEEL[3], STEEL[2], STEEL[4])
        for i in range(9):
            for j in range(2):
                color = rng.choice([(255, 90, 84), (255, 200, 90), CYAN, STEEL[1], STEEL[1]])
                draw.rectangle((x0 + 4 + i * 5, 92 + j * 3, x0 + 6 + i * 5, 93 + j * 3), fill=color)
        draw.rectangle((x0 + 6, 103, x0 + 46, 104), fill=(255, 74, 80))
    glow(image, (94, 46), 88, (120, 22, 40), 0.55, 6, 0.8)
    for x in range(12, w, 27):
        glow(image, (x, 8), 15, (190, 40, 44), 0.6, 4)
    return image


def flask(draw, x, y, color):
    draw.rectangle((x - 1, y - 8, x + 1, y - 4), fill=(186, 220, 230))
    draw.polygon([(x - 1, y - 5), (x + 1, y - 5), (x + 5, y), (x - 5, y)], fill=color, outline=INK)
    draw.point((x - 1, y - 2), fill=(255, 255, 255))


def room_lab() -> Image.Image:
    w, h = 188, 114
    rng = random.Random(5)
    image, draw = new(w, h, (0, 0, 0, 255))
    bands(draw, (0, 0, w, 88), (14, 30, 48), (24, 58, 76), 6)
    panels(draw, w, 0, 88, 26, (12, 26, 42))
    floor(draw, w, 88, h, (16, 32, 46), (36, 70, 84), (12, 24, 38))
    # Pipes along the ceiling, down into the reactor.
    for y, color in ((4, (72, 108, 128)), (10, (52, 80, 104))):
        draw.rectangle((0, y, w, y + 4), fill=color)
        draw.line((0, y, w, y), fill=mix(color, (255, 255, 255), 0.4))
        draw.line((0, y + 5, w, y + 5), fill=INK)
        for x in range(10, w, 34):
            box(draw, x, y - 1, x + 5, y + 5, mix(color, (255, 255, 255), 0.12))
    # The reactor: its tube glows (the game pulses it).
    box(draw, 72, 8, 116, 20, STEEL[1])
    box(draw, 77, 20, 111, 25, STEEL[2])
    draw.rectangle((79, 25, 109, 82), fill=INK)
    bands(draw, (81, 25, 107, 82), (90, 226, 246), (24, 120, 190), 6)
    draw.rectangle((90, 25, 98, 82), fill=(200, 255, 255))
    draw.rectangle((92, 25, 96, 82), fill=(255, 255, 255))
    draw.line((83, 25, 83, 82), fill=(190, 250, 255))
    for y in (36, 54, 71):
        draw.line((80, y, 108, y), fill=(20, 70, 110))
    box(draw, 77, 82, 111, 88, STEEL[2])
    box(draw, 70, 88, 118, 99, STEEL[1])
    for x in range(76, 114, 8):
        draw.rectangle((x, 92, x + 4, 94), fill=CYAN)
    # A bench with flasks on the left, and shelves over it.
    box(draw, 6, 74, 62, 79, STEEL[1])
    box(draw, 9, 79, 14, 100, STEEL[3])
    box(draw, 54, 79, 59, 100, STEEL[3])
    for x, color in ((15, (110, 240, 140)), (29, (236, 110, 220)), (43, (255, 176, 70))):
        flask(draw, x, 74, color)
    box(draw, 50, 63, 58, 74, (210, 224, 240))
    draw.rectangle((52, 65, 56, 67), fill=(70, 220, 160))
    box(draw, 8, 42, 60, 45, STEEL[2])
    for x in range(11, 56, 7):
        color = rng.choice([(236, 90, 96), (250, 200, 80), (96, 170, 255), (150, 230, 170)])
        box(draw, x, 42 - rng.choice([7, 9, 11]), x + 5, 42, color)
    # Computers on the right.
    for x in (128, 146, 164):
        box(draw, x, 28, x + 15, 100, STEEL[3], STEEL[2], STEEL[4])
        for y in range(33, 92, 7):
            draw.rectangle((x + 3, y, x + 12, y + 3), fill=(18, 26, 44))
            for i in range(4):
                if rng.random() < 0.6:
                    draw.point((x + 4 + i * 2, y + 1), fill=rng.choice([(100, 255, 160), CYAN, (255, 210, 90)]))
    glow(image, (94, 54), 62, (30, 130, 160), 0.6, 6, 1.1)
    return image


def cup(draw, x, y, light, face, dark):
    draw.rectangle((x - 5, y - 13, x + 5, y - 7), fill=face, outline=INK)
    draw.polygon([(x - 5, y - 7), (x + 5, y - 7), (x + 2, y - 4), (x - 2, y - 4)], fill=dark, outline=INK)
    draw.line((x - 3, y - 12, x - 3, y - 8), fill=light)
    draw.rectangle((x - 1, y - 4, x + 1, y - 2), fill=dark)
    draw.rectangle((x - 4, y - 2, x + 4, y), fill=face, outline=INK)


def room_trophy() -> Image.Image:
    w, h = 188, 114
    image, draw = new(w, h, (0, 0, 0, 255))
    bands(draw, (0, 0, w, 88), (30, 18, 56), (64, 36, 96), 6)
    for x in range(0, w, 12):
        draw.line((x, 8, x, 88), fill=(40, 24, 70))
    floor(draw, w, 88, h, (44, 22, 66), (92, 52, 116), (34, 18, 54))
    # Gold mouldings.
    for y in (4, 80):
        draw.rectangle((0, y, w, y + 3), fill=GOLD[2])
        draw.line((0, y, w, y), fill=GOLD[0])
        draw.line((0, y + 4, w, y + 4), fill=INK)
    # Shelves of cups in the middle.
    for y in (36, 64):
        box(draw, 80, y, 108, y + 3, (120, 74, 48))
        cup(draw, 87, y, GOLD[0], GOLD[1], GOLD[2])
        cup(draw, 101, y, *((255, 255, 255), (206, 216, 236), (130, 144, 176)) if y == 36 else ((255, 214, 170), (222, 142, 84), (150, 86, 48)))
    # Two glass cases, a lamp over each: what's in them the game shows.
    for x0 in (16, 118):
        x1 = x0 + 54
        box(draw, x0 + 18, 8, x1 - 18, 13, STEEL[1])
        draw.rectangle((x0, 17, x1, 90), fill=(20, 14, 42), outline=INK)
        draw.rectangle((x0 + 1, 18, x1 - 1, 89), outline=GOLD[1])
        draw.rectangle((x0 + 2, 19, x1 - 2, 88), outline=GOLD[3])
        box(draw, x0 - 3, 90, x1 + 3, 97, GOLD[1], GOLD[0], GOLD[2])
        box(draw, x0 - 1, 97, x1 + 1, 106, (74, 42, 98), (112, 70, 138), (48, 26, 70))
        draw.rectangle((x0 + 17, 99, x1 - 17, 103), fill=GOLD[1], outline=INK)
        cone(image, (x0 + 27, 19), 5, 88, 24, (255, 226, 150), 0.34)
        # The glass shines.
        for off in (0, 3):
            draw.line((x0 + 6 + off, 40, x0 + 18 + off, 22), fill=(150, 140, 190))
    return image


def room_missions() -> Image.Image:
    w, h = 154, 120
    rng = random.Random(2)
    image, draw = new(w, h, (0, 0, 0, 255))
    draw.rectangle((0, 0, w, 92), fill=(74, 42, 40))
    for row, y in enumerate(range(0, 92, 7)):
        for x in range(-8 if row % 2 else 0, w, 16):
            tone = rng.choice([(96, 54, 46), (88, 49, 43), (104, 60, 50)])
            draw.rectangle((x, y, x + 14, y + 5), fill=tone)
            draw.line((x, y, x + 14, y), fill=mix(tone, (255, 220, 180), 0.12))
    floor(draw, w, 92, h, (54, 32, 30), (104, 66, 48), (40, 24, 24))
    # The board: papers, photos and a red thread.
    draw.rectangle((16, 12, 138, 74), fill=INK)
    draw.rectangle((17, 13, 137, 73), fill=(126, 82, 46))
    draw.rectangle((20, 16, 134, 70), fill=(190, 138, 84))
    for _ in range(150):
        draw.point((rng.randrange(21, 134), rng.randrange(17, 70)), fill=(170, 118, 70))
    sheets = [(26, 20, 22, 20), (54, 19, 28, 17), (90, 21, 17, 22), (112, 19, 18, 18), (25, 46, 18, 20), (50, 42, 24, 24), (82, 48, 24, 17), (112, 44, 17, 22)]
    for i, (x, y, sw, sh) in enumerate(sheets):
        paper = (244, 236, 214) if i % 3 else (208, 224, 244)
        draw.rectangle((x + 1, y + 1, x + sw + 1, y + sh + 1), fill=(120, 80, 48))
        draw.rectangle((x, y, x + sw, y + sh), fill=paper)
        if i in (2, 5):
            draw.rectangle((x + 2, y + 2, x + sw - 2, y + sh - 6), fill=(70, 78, 110))
            draw.ellipse((x + sw // 2 - 3, y + 4, x + sw // 2 + 3, y + 10), fill=(170, 150, 150))
            draw.rectangle((x + sw // 2 - 5, y + 11, x + sw // 2 + 5, y + sh - 6), fill=(40, 46, 76))
        else:
            for line in range(y + 5, y + sh - 2, 3):
                draw.line((x + 3, line, x + sw - 3 - (line % 4), line), fill=mix(paper, (60, 60, 90), 0.55))
        draw.rectangle((x + sw // 2, y - 1, x + sw // 2 + 1, y), fill=(232, 56, 60))
    draw.line([(37, 20), (99, 21), (62, 42), (121, 44)], fill=(214, 40, 52))
    # A lamp, a desk with folders and a mug.
    draw.line((77, 0, 77, 5), fill=INK, width=2)
    draw.polygon([(68, 10), (86, 10), (82, 4), (72, 4)], fill=(60, 120, 104), outline=INK)
    box(draw, 22, 90, 132, 97, (142, 90, 52), (190, 130, 78), (98, 58, 36))
    box(draw, 27, 97, 38, 116, (112, 68, 42))
    box(draw, 116, 97, 127, 116, (112, 68, 42))
    for i, color in enumerate(((236, 190, 90), (224, 90, 80), (92, 150, 220))):
        box(draw, 34 + i, 86 - i * 3, 58 + i, 89 - i * 3, color)
    box(draw, 98, 82, 105, 90, (226, 232, 242))
    draw.rectangle((105, 84, 107, 87), outline=INK)
    cone(image, (77, 10), 9, 92, 70, (255, 206, 120), 0.32)
    glow(image, (77, 12), 24, (190, 130, 60), 0.5, 4)
    return image


def room_hall() -> Image.Image:
    w, h = 256, 120
    rng = random.Random(9)
    image, draw = new(w, h, (0, 0, 0, 255))
    bands(draw, (0, 0, w, 90), (32, 38, 70), (62, 72, 118), 6)
    for x in range(0, w, 16):
        draw.line((x, 0, x, 90), fill=(38, 46, 82))
    # Tall windows on the city.
    for x0 in (18, 56, 168, 206):
        x1 = x0 + 32
        draw.rectangle((x0 - 3, 9, x1 + 3, 84), fill=INK)
        draw.rectangle((x0 - 2, 10, x1 + 2, 83), fill=STEEL[1])
        bands(draw, (x0, 12, x1, 81), (22, 26, 70), (168, 96, 148), 8)
        x = x0
        while x < x1:
            width = rng.randrange(5, 9)
            top = rng.randrange(44, 66)
            right = min(x + width, x1)
            draw.rectangle((x, top, right, 81), fill=(28, 24, 58))
            for wy in range(top + 2, 80, 4):
                for wx in range(x + 1, right, 3):
                    if rng.random() < 0.45:
                        draw.point((wx, wy), fill=WARM)
            x += width + 1
        draw.line((x0 + 16, 12, x0 + 16, 81), fill=STEEL[2])
        draw.line((x0, 40, x1, 40), fill=STEEL[2])
        for off in (0, 4):
            draw.line((x0 + 3 + off, 34, x0 + 12 + off, 16), fill=(130, 130, 190))
    # Pillars, and the alcove the banner hangs in.
    for x in (4, 93, 156, 245):
        box(draw, x - 1, 6, x + 7, 90, (178, 190, 218), (236, 242, 255), (112, 126, 164))
        draw.line((x + 1, 8, x + 1, 88), fill=(230, 236, 250))
        draw.line((x + 5, 8, x + 5, 88), fill=(130, 142, 178))
        box(draw, x - 3, 2, x + 9, 7, GOLD[1], GOLD[0], GOLD[3])
        box(draw, x - 3, 86, x + 9, 92, GOLD[1], GOLD[0], GOLD[3])
    bands(draw, (103, 4, 152, 90), (24, 28, 56), (44, 50, 88), 4)
    draw.rectangle((0, 0, w, 2), fill=(20, 24, 44))
    floor(draw, w, 91, h, (56, 62, 98), (128, 138, 180), (48, 54, 90))
    # A red carpet from the banner to you.
    draw.polygon([(112, 92), (144, 92), (172, h), (84, h)], fill=(150, 30, 50))
    draw.line((112, 92, 84, h), fill=GOLD[1], width=2)
    draw.line((144, 92, 172, h), fill=GOLD[1], width=2)
    glow(image, (128, 30), 74, (70, 66, 40), 0.7, 5)
    return image


def crate_picture(opened: bool) -> Image.Image:
    image, draw = new(34, 32)
    if opened:
        draw.polygon([(3, 9), (30, 9), (27, 1), (6, 1)], fill=STEEL[3], outline=INK)
        draw.polygon([(7, 8), (26, 8), (24, 3), (9, 3)], fill=(28, 34, 58))
        draw.rectangle((4, 9, 29, 14), fill=(255, 226, 120), outline=INK)
        draw.rectangle((7, 10, 26, 12), fill=(255, 252, 214))
        top = 13
    else:
        box(draw, 2, 5, 31, 14, STEEL[1], STEEL[0], STEEL[2])
        draw.rectangle((13, 5, 20, 14), fill=(236, 168, 46), outline=INK)
        top = 13
    box(draw, 3, top, 30, 30, STEEL[2], STEEL[1], STEEL[3])
    for x in (3, 25):
        box(draw, x, top, x + 5, 30, STEEL[1], STEEL[0], STEEL[2])
    draw.rectangle((12, 16, 21, 25), fill=INK)
    draw.rectangle((13, 17, 20, 24), fill=(236, 168, 46))
    draw.polygon([(17, 18), (15, 21), (17, 21), (16, 24), (19, 20), (17, 20), (18, 18)], fill=(255, 248, 200))
    draw.line((9, 27, 24, 27), fill=(255, 204, 80))
    return image


def room_vault() -> Image.Image:
    w, h = 154, 120
    rng = random.Random(8)
    image, draw = new(w, h, (0, 0, 0, 255))
    bands(draw, (0, 0, w, 92), (22, 42, 44), (42, 78, 70), 6)
    panels(draw, w, 0, 92, 24, (18, 34, 38))
    for x in range(6, w, 24):
        for y in (4, 50, 86):
            draw.point((x, y), fill=(120, 160, 150))
    floor(draw, w, 92, h, (30, 48, 48), (70, 104, 92), (22, 36, 38))
    # The round door, open: the light of the treasure behind it.
    cx, cy = 48, 52
    for r, color in ((41, INK), (40, STEEL[2]), (36, STEEL[1]), (33, INK), (32, (90, 60, 24))):
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=color)
    for i in range(12):
        a = i / 12 * math.tau
        x, y = cx + math.cos(a) * 38, cy + math.sin(a) * 38
        draw.rectangle((x - 1, y - 1, x + 1, y + 1), fill=STEEL[0])
    for r, color in ((30, (166, 112, 34)), (24, (222, 164, 54)), (15, (255, 214, 104))):
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=color)
    # Gold bars inside.
    for row, count in enumerate((5, 4, 3)):
        for i in range(count):
            x = cx - count * 5 + i * 10
            y = 74 - row * 6
            draw.polygon([(x, y + 5), (x + 9, y + 5), (x + 7, y), (x + 2, y)], fill=GOLD[1], outline=INK)
            draw.line((x + 2, y + 1, x + 7, y + 1), fill=GOLD[0])
    # The shelves.
    for y in (34, 62, 90):
        box(draw, 98, y, 148, y + 3, STEEL[1])
    for x in (98, 146):
        box(draw, x, 8, x + 2, 93, STEEL[2])
    small = crate_picture(False).resize((20, 19), Image.Resampling.NEAREST)
    for x, y in ((102, 15), (124, 15), (113, 43)):
        image.alpha_composite(small, (x, y))
    for x, color in ((104, (96, 190, 255)), (138, (236, 120, 240))):
        draw.polygon([(x, 56), (x + 4, 52), (x + 8, 56), (x + 4, 62)], fill=color, outline=INK)
        draw.line((x + 2, 55, x + 4, 53), fill=(255, 255, 255))
    for i in range(3):
        x = 103 + i * 14
        draw.rectangle((x, 80, x + 10, 90), fill=INK)
        draw.rectangle((x + 1, 81, x + 9, 89), fill=rng.choice([(196, 70, 80), (80, 120, 210), (90, 170, 110)]))
        draw.rectangle((x + 4, 81, x + 6, 89), fill=GOLD[1])
    glow(image, (cx, cy), 66, (110, 80, 20), 0.7, 6)
    return image


def roof() -> Image.Image:
    """The parapet over the top rooms, to tile."""
    image, draw = new(48, 14)
    draw.rectangle((0, 0, 47, 13), fill=STEEL[3])
    draw.rectangle((0, 0, 47, 3), fill=STEEL[1])
    draw.line((0, 0, 47, 0), fill=STEEL[0])
    draw.line((0, 4, 47, 4), fill=INK)
    draw.line((0, 13, 47, 13), fill=INK)
    draw.line((0, 12, 47, 12), fill=STEEL[4])
    for x in (0, 24):
        draw.rectangle((x + 3, 7, x + 20, 10), fill=STEEL[4])
        draw.line((x + 3, 7, x + 20, 7), fill=INK)
        draw.point((x + 1, 8), fill=STEEL[0])
    return image


def slab() -> Image.Image:
    image, draw = new(48, 8)
    draw.rectangle((0, 0, 47, 7), fill=STEEL[2])
    draw.line((0, 0, 47, 0), fill=INK)
    draw.line((0, 1, 47, 1), fill=STEEL[0])
    draw.line((0, 6, 47, 6), fill=STEEL[3])
    draw.line((0, 7, 47, 7), fill=INK)
    for x in range(0, 48, 12):
        draw.line((x, 6, x + 6, 2), fill=STEEL[3])
        draw.line((x + 6, 2, x + 12, 6), fill=STEEL[3])
    return image


# --- The signal ----------------------------------------------------------------------------------------------------


def projector() -> Image.Image:
    image, draw = new(48, 44)
    draw.polygon([(20, 28), (27, 28), (35, 43), (30, 43), (24, 32), (18, 43), (12, 43)], fill=STEEL[2], outline=INK)
    box(draw, 8, 41, 39, 43, STEEL[1])
    draw.rectangle((6, 6, 41, 30), fill=INK)
    bands(draw, (7, 9, 40, 29), STEEL[1], STEEL[3], 5)
    draw.line((7, 9, 7, 29), fill=STEEL[0])
    for x in (14, 20, 26, 32):
        draw.line((x, 16, x, 27), fill=STEEL[4])
    draw.ellipse((2, 0, 45, 13), fill=INK)
    draw.ellipse((3, 1, 44, 12), fill=GOLD[1])
    draw.ellipse((6, 2, 41, 11), fill=INK)
    draw.ellipse((7, 3, 40, 10), fill=(255, 250, 214))
    draw.ellipse((12, 4, 35, 8), fill=(255, 255, 255))
    return image


def beam() -> Image.Image:
    """The light going up: narrow at the bottom, wide at the top, in flat steps."""
    w, h = 128, 128
    ys, xs = np.mgrid[0:h, 0:w]
    down = ys / (h - 1)
    half = 62 + (16 - 62) * down
    across = np.abs(xs - (w - 1) / 2) / half
    light = np.clip(1 - across, 0, 1)
    alpha = np.ceil(light * 6) / 6 * (0.34 + 0.46 * down) * (across <= 1)
    data = np.full((h, w, 4), 255, np.uint8)
    data[..., 3] = (np.clip(alpha, 0, 1) * 255).astype(np.uint8)
    return Image.fromarray(data, "RGBA")


def spot() -> Image.Image:
    w, h = 96, 72
    ys, xs = np.mgrid[0:h, 0:w]
    far = np.sqrt(((xs - 47.5) / 47) ** 2 + ((ys - 35.5) / 35) ** 2)
    alpha = np.where(far <= 0.86, 0.9 - 0.12 * np.ceil(far * 5) / 5, np.where(far <= 0.93, 0.5, np.where(far <= 1, 0.24, 0)))
    data = np.full((h, w, 4), 255, np.uint8)
    data[..., 3] = (alpha * 255).astype(np.uint8)
    return Image.fromarray(data, "RGBA")


# --- Frames --------------------------------------------------------------------------------------------------------


def frame() -> Image.Image:
    """A card's trim, 36 pixels a side of it at three times the size: a thin rail with brackets on the corners."""
    n = 36
    image, draw = new(n, n)
    pale = [(255, 255, 255), (214, 220, 232), (160, 168, 186), (104, 112, 132)]
    draw.rectangle((0, 0, n - 1, n - 1), outline=INK, width=4)
    draw.rectangle((1, 1, n - 2, n - 2), outline=pale[2], width=2)
    draw.line((1, 1, n - 2, 1), fill=pale[1])
    draw.line((1, 1, 1, n - 2), fill=pale[1])
    draw.line((2, n - 2, n - 2, n - 2), fill=pale[3])
    draw.line((n - 2, 2, n - 2, n - 2), fill=pale[3])
    for sx in (0, 1):
        for sy in (0, 1):
            def at(x, y):
                return (x if sx == 0 else n - 1 - x, y if sy == 0 else n - 1 - y)

            def rect(x0, y0, x1, y1, fill):
                a, b = at(x0, y0), at(x1, y1)
                draw.rectangle((min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1])), fill=fill)

            rect(0, 0, 10, 4, INK)
            rect(0, 0, 4, 10, INK)
            rect(0, 0, 5, 5, INK)
            rect(1, 1, 9, 3, pale[1])
            rect(1, 1, 3, 9, pale[1])
            rect(1, 1, 9, 1, pale[0])
            rect(1, 1, 1, 9, pale[0])
            rect(4, 4, 4, 4, pale[2])
    # The slice's middle has to be clear.
    data = np.asarray(image).copy()
    data[12:24, 12:24] = 0
    return Image.fromarray(data, "RGBA")


def panel() -> dict[str, Image.Image]:
    """A window: dark plates with cut corners. The light strip is a picture of its own, to tint."""
    n = 40
    def cut(inset, size=7):
        a, b, c = inset, n - 1 - inset, size
        return [(a + c, a), (b - c, a), (b, a + c), (b, b - c), (b - c, b), (a + c, b), (a, b - c), (a, a + c)]
    image, draw = new(n, n)
    draw.polygon(cut(0), fill=INK)
    draw.polygon(cut(1), fill=STEEL[1])
    draw.polygon(cut(2), fill=STEEL[2])
    draw.polygon(cut(5, 6), fill=INK)
    draw.polygon(cut(6, 6), fill=(20, 25, 44))
    draw.line((9, 1, n - 10, 1), fill=STEEL[0])
    for x, y in ((8, 3), (n - 9, 3), (8, n - 4), (n - 9, n - 4)):
        draw.point((x, y), fill=STEEL[0])
    light, ldraw = new(n, n)
    ldraw.polygon(cut(4, 6), outline=(255, 255, 255))
    ldraw.polygon(cut(5, 6), outline=(255, 255, 255, 110))
    return {"panel": enlarge(image, 3), "panel_light": enlarge(light, 3)}


def sign() -> Image.Image:
    """A room's name plate, 9-slice: a dark plate on a pale rail."""
    image, draw = new(32, 14)
    draw.rectangle((2, 0, 29, 13), fill=INK)
    draw.rectangle((0, 2, 31, 11), fill=INK)
    draw.rectangle((2, 1, 29, 12), fill=(236, 240, 250))
    draw.rectangle((1, 2, 30, 11), fill=(236, 240, 250))
    draw.rectangle((3, 3, 28, 10), fill=(16, 19, 34))
    draw.line((3, 12, 28, 12), fill=(150, 158, 180))
    return image


# --- CITY PATROL ---------------------------------------------------------------------------------------------------

# The map's roads. PatrolBoard.luau draws the patrols' ways over them and its pins over the places: keep both in step.
MAP_W, MAP_H = 256, 134
MAP_ROWS = (50, 86, 122)
MAP_COLUMNS = (62, 190)


def lit_windows(draw, x0, y0, x1, y1, color, rng, share=0.5, step=(3, 4)):
    for y in range(y0, y1, step[1]):
        for x in range(x0, x1, step[0]):
            if rng.random() < share:
                draw.rectangle((x, y, x, y + 1), fill=color)


def house(draw, x, base, w, h, depth, face, rng, window=WARM, share=0.4):
    """A building from the front and a little from above."""
    roof = mix(face, (120, 140, 210), 0.22)
    draw.rectangle((x - 1, base - h - depth - 1, x + w, base), fill=INK)
    draw.rectangle((x, base - h - depth, x + w - 1, base - h), fill=roof)
    draw.line((x, base - h - depth, x + w - 1, base - h - depth), fill=mix(roof, (200, 215, 255), 0.25))
    draw.rectangle((x, base - h, x + w - 1, base - 1), fill=face)
    draw.line((x, base - h, x + w - 1, base - h), fill=mix(face, (0, 0, 0), 0.35))
    if w > 9 and depth > 5:
        draw.rectangle((x + 2, base - h - depth + 2, x + 5, base - h - 3), fill=mix(roof, (0, 0, 0), 0.3))
    lit_windows(draw, x + 2, base - h + 2, x + w - 2, base - 2, window, rng, share)


def map_ground(rng) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    image, draw = new(MAP_W, MAP_H, (24, 29, 58, 255))
    for _ in range(420):
        draw.point((rng.randrange(MAP_W), rng.randrange(MAP_H)), fill=rng.choice([(28, 34, 66), (20, 25, 50)]))
    road, edge, line = (52, 60, 98), (16, 20, 40), (112, 124, 176)
    streets = [(0, y - 3, MAP_W, y + 3) for y in MAP_ROWS] + [(x - 3, 0, x + 3, MAP_H) for x in MAP_COLUMNS]
    for x0, y0, x1, y1 in streets:
        draw.rectangle((x0 - 1, y0 - 1, x1 + 1, y1 + 1), fill=edge)
    for x0, y0, x1, y1 in streets:
        draw.rectangle((x0, y0, x1, y1), fill=road)
    for y in MAP_ROWS:
        for x in range(1, MAP_W, 7):
            draw.line((x, y, x + 2, y), fill=line)
    for x in MAP_COLUMNS:
        for y in range(1, MAP_H, 7):
            draw.line((x, y, x, y + 2), fill=line)
    for x in MAP_COLUMNS:
        for y in MAP_ROWS:
            draw.rectangle((x - 3, y - 3, x + 3, y + 3), fill=road)
            for i in (-2, 0, 2):
                draw.point((x + i, y - 3), fill=(190, 200, 232))
                draw.point((x + i, y + 3), fill=(190, 200, 232))
    return image, draw


def map_water(image, draw, rng):
    shore = [(211, 0), (241, 0), (242, 30), (240, 58), (256, 74), (256, 134), (204, 134), (202, 108), (212, 78), (214, 44)]
    draw.polygon(shore, fill=(22, 62, 112), outline=(10, 22, 48))
    inside = Image.new("L", image.size, 0)
    ImageDraw.Draw(inside).polygon(shore, fill=255)
    for _ in range(150):
        x, y = rng.randrange(204, 254), rng.randrange(0, 133)
        if inside.getpixel((x, y)) and inside.getpixel((x + 2, y)) and inside.getpixel((x - 1, y)):
            draw.line((x, y, x + rng.choice([1, 2]), y), fill=rng.choice([(38, 92, 150), (58, 124, 184), (28, 76, 130)]))


def place_tower(draw, x, base):
    draw.polygon([(x - 17, base), (x - 9, base - 7), (x + 8, base - 8), (x + 17, base)], fill=(38, 74, 74), outline=INK)
    top = base - 34
    for i in range(27):
        half = 1 + i * 0.27
        y = top + 1 + i
        draw.point((round(x - half), y), fill=(226, 232, 246))
        draw.point((round(x + half), y), fill=(150, 162, 196))
        if i % 5 == 4:
            draw.line((round(x - half), y, round(x + half), y), fill=(232, 84, 84) if i % 10 == 4 else (226, 232, 246))
    draw.rectangle((x - 1, top - 2, x + 1, top), fill=(255, 96, 90))
    draw.point((x, top - 3), fill=(255, 220, 200))
    box(draw, x - 13, base - 9, x - 4, base - 1, (92, 104, 144))
    draw.rectangle((x - 10, base - 5, x - 8, base - 2), fill=WARM)
    draw.pieslice((x + 4, base - 15, x + 14, base - 5), 120, 300, fill=(222, 230, 246), outline=INK)
    for r, color in ((6, (92, 214, 240)), (10, (58, 142, 190))):
        draw.arc((x - r, top - 1 - r, x + r, top - 1 + r), 310, 50, fill=color)
        draw.arc((x - r, top - 1 - r, x + r, top - 1 + r), 130, 230, fill=color)


def place_museum(draw, x, base):
    stone, light, dark = (214, 200, 176), (246, 236, 214), (150, 134, 118)
    draw.polygon([(x - 19, base - 19), (x, base - 30), (x + 19, base - 19)], fill=stone, outline=INK)
    draw.polygon([(x - 11, base - 21), (x, base - 27), (x + 11, base - 21)], fill=dark)
    draw.rectangle((x - 1, base - 25, x + 1, base - 22), fill=GOLD[1])
    box(draw, x - 18, base - 19, x + 18, base - 15, light)
    draw.rectangle((x - 16, base - 15, x + 16, base - 4), fill=(86, 60, 62))
    draw.rectangle((x - 2, base - 13, x + 2, base - 4), fill=WARM)
    for i in range(6):
        cx = x - 16 + round(i * 6.1)
        draw.rectangle((cx, base - 15, cx + 2, base - 4), fill=light)
        draw.line((cx + 2, base - 15, cx + 2, base - 4), fill=dark)
    draw.line((x - 17, base - 15, x - 17, base - 4), fill=INK)
    draw.line((x + 17, base - 15, x + 17, base - 4), fill=INK)
    for i, half in enumerate((17, 19, 21)):
        draw.line((x - half, base - 3 + i, x + half, base - 3 + i), fill=(light, stone, dark)[i])


def place_lab(image, draw, x, base):
    wall = (196, 212, 236)
    box(draw, x - 20, base - 13, x + 20, base, wall)
    for i in range(6):
        draw.rectangle((x - 17 + i * 6, base - 9, x - 14 + i * 6, base - 6), fill=(80, 236, 200) if i % 2 else (52, 150, 190))
    draw.rectangle((x - 3, base - 5, x + 3, base - 1), fill=(40, 52, 84))
    draw.pieslice((x - 14, base - 30, x + 8, base - 6), 180, 360, fill=(86, 214, 196), outline=INK)
    draw.arc((x - 11, base - 27, x + 5, base - 9), 190, 260, fill=(220, 255, 246))
    for i in (-9, -3, 3):
        draw.line((x + i, base - 28 + abs(i + 3) // 2, x + i, base - 19), fill=(46, 140, 140))
    draw.rectangle((x - 15, base - 18, x + 9, base - 14), fill=STEEL[1], outline=INK)
    box(draw, x + 11, base - 26, x + 17, base - 13, (150, 164, 200))
    draw.line((x + 12, base - 22, x + 16, base - 22), fill=(255, 120, 90))
    for dx, up, r, color in ((0, 29, 2, (120, 240, 170)), (2, 33, 2, (92, 206, 150)), (5, 37, 1, (70, 160, 128))):
        draw.ellipse((x + 14 + dx - r, base - up - r, x + 14 + dx + r, base - up + r), fill=color)
    glow(image, (x - 3, base - 18), 20, (30, 120, 90), 0.5, 4)


def place_bridge(draw, x, road):
    steel, light = (222, 96, 72), (255, 160, 120)
    draw.rectangle((x - 24, road - 5, x + 24, road + 5), fill=INK)
    draw.rectangle((x - 24, road - 4, x + 24, road + 3), fill=(70, 78, 120))
    draw.line((x - 24, road - 4, x + 24, road - 4), fill=light)
    draw.line((x - 24, road + 4, x + 24, road + 4), fill=steel)
    for i in range(-22, 24, 7):
        draw.line((x + i, road, x + i + 2, road), fill=(200, 208, 236))
    for side in (-13, 13):
        cx = x + side
        draw.rectangle((cx - 3, road - 29, cx + 3, road - 4), fill=INK)
        draw.rectangle((cx - 2, road - 28, cx + 2, road - 5), fill=steel)
        draw.line((cx - 2, road - 28, cx - 2, road - 5), fill=light)
        draw.rectangle((cx, road - 24, cx, road - 17), fill=INK)
        draw.rectangle((cx, road - 14, cx, road - 8), fill=INK)
        draw.point((cx, road - 30), fill=(255, 240, 200))
    for i in range(-24, 25):
        if abs(i) <= 13:
            drop = 27 - 17 * (1 - (i / 13) ** 2)
        else:
            drop = 27 - 22 * (abs(i) - 13) / 11
        y = round(road - drop)
        draw.point((x + i, y), fill=(255, 214, 170))
        if i % 3 == 0 and y < road - 6:
            draw.line((x + i, y + 1, x + i, road - 5), fill=(150, 84, 88))


def place_subway(draw, x, base):
    stone = (108, 116, 160)
    draw.pieslice((x - 19, base - 28, x + 19, base + 10), 180, 360, fill=stone, outline=INK)
    draw.rectangle((x - 19, base - 9, x + 19, base), fill=stone)
    draw.pieslice((x - 14, base - 23, x + 14, base + 5), 180, 360, fill=(12, 12, 24))
    draw.rectangle((x - 14, base - 9, x + 14, base), fill=(12, 12, 24))
    for angle in range(195, 350, 26):
        rad = math.radians(angle)
        draw.line((x + math.cos(rad) * 15, base - 9 + math.sin(rad) * 15, x + math.cos(rad) * 18, base - 9 + math.sin(rad) * 18), fill=(74, 82, 122))
    # The train, coming out.
    draw.rectangle((x - 9, base - 17, x + 9, base - 1), fill=INK)
    draw.rectangle((x - 8, base - 16, x + 8, base - 2), fill=(196, 206, 226))
    draw.rectangle((x - 8, base - 6, x + 8, base - 4), fill=(48, 176, 120))
    draw.rectangle((x - 6, base - 14, x - 1, base - 9), fill=(38, 60, 104))
    draw.rectangle((x + 1, base - 14, x + 6, base - 9), fill=(38, 60, 104))
    for side in (-6, 5):
        draw.rectangle((x + side, base - 3, x + side + 1, base - 2), fill=(255, 246, 190))
    draw.rectangle((x - 7, base - 32, x + 7, base - 26), fill=INK)
    draw.rectangle((x - 6, base - 31, x + 6, base - 27), fill=(40, 170, 110))
    draw.line((x - 4, base - 29, x + 4, base - 29), fill=(236, 255, 244))


def place_bank(draw, x, base):
    wall, light = (96, 142, 128), (150, 198, 176)
    box(draw, x - 18, base - 25, x + 18, base, wall, light)
    box(draw, x - 20, base - 29, x + 20, base - 24, GOLD[1], GOLD[0], GOLD[3])
    for side in (-16, 12):
        draw.rectangle((x + side, base - 23, x + side + 4, base - 1), fill=(206, 224, 208))
        draw.line((x + side + 4, base - 23, x + side + 4, base - 1), fill=(120, 150, 140))
    draw.ellipse((x - 10, base - 22, x + 10, base - 2), fill=INK)
    draw.ellipse((x - 9, base - 21, x + 9, base - 3), fill=(176, 188, 214))
    draw.ellipse((x - 6, base - 18, x + 6, base - 6), fill=(110, 124, 160), outline=(70, 80, 114))
    for i in range(8):
        rad = math.radians(45 * i)
        draw.point((round(x + math.cos(rad) * 8), round(base - 12 + math.sin(rad) * 8)), fill=(70, 80, 114))
    draw.line((x - 4, base - 12, x + 4, base - 12), fill=GOLD[0])
    draw.line((x, base - 16, x, base - 8), fill=GOLD[0])
    draw.ellipse((x - 5, base - 38, x + 5, base - 28), fill=GOLD[1], outline=INK)
    draw.ellipse((x - 3, base - 36, x + 3, base - 30), fill=GOLD[2])
    draw.rectangle((x - 1, base - 35, x, base - 31), fill=GOLD[0])


def place_park(image, draw, x, base, rng):
    draw.rounded_rectangle((x - 19, base - 27, x + 17, base), 5, fill=(34, 92, 72), outline=INK)
    for _ in range(60):
        draw.point((rng.randrange(x - 17, x + 16), rng.randrange(base - 25, base - 1)), fill=(48, 120, 86))
    draw.line([(x - 6, base), (x - 3, base - 8), (x + 6, base - 14), (x + 4, base - 26)], fill=(190, 172, 130), width=3)
    draw.ellipse((x + 4, base - 11, x + 15, base - 4), fill=(52, 128, 186), outline=(24, 60, 74))
    draw.line((x + 7, base - 8, x + 10, base - 8), fill=(150, 212, 240))
    for tx, ty, r in ((-14, -23, 5), (0, -26, 4), (11, -23, 5), (-15, -12, 5), (0, -2, 4)):
        cx, cy = x + tx, base + ty
        draw.rectangle((cx - 1, cy + r - 2, cx, cy + r + 1), fill=(92, 60, 50))
        draw.ellipse((cx - r, cy - r, cx + r - 1, cy + r - 2), fill=(44, 146, 92), outline=INK)
        draw.ellipse((cx - r + 1, cy - r + 1, cx, cy - 1), fill=(98, 200, 116))
    for ex, ey, color in ((-4, -17, (255, 150, 220)), (11, -14, (150, 220, 255)), (-9, -2, (255, 226, 130))):
        cx, cy = x + ex, base + ey
        glow(image, (cx, cy), 9, mix(color, (0, 0, 0), 0.5), 0.4, 3)
        for row, half in enumerate((1, 2, 3, 3, 4, 4, 3, 2)):
            draw.line((cx - half, cy - 5 + row, cx + half, cy - 5 + row), fill=INK)
        for row, half in enumerate((1, 2, 2, 3, 3, 2)):
            draw.line((cx - half, cy - 4 + row, cx + half, cy - 4 + row), fill=color)
        draw.point([(cx - 1, cy - 3), (cx - 1, cy - 2)], fill=(255, 255, 255))
        draw.point([(cx + 1, cy - 1), (cx - 2, cy)], fill=mix(color, (60, 40, 90), 0.45))


def place_harbor(draw, x, base):
    # The pier with its boxes, a crane, and a ship beside it.
    draw.rectangle((x - 28, base - 5, x + 3, base), fill=INK)
    draw.rectangle((x - 27, base - 4, x + 2, base - 1), fill=(142, 96, 62))
    for i in range(-26, 3, 4):
        draw.line((x + i, base - 4, x + i, base - 1), fill=(98, 62, 44))
    for i, (bx, by, color) in enumerate(((-26, -5, (222, 92, 72)), (-17, -5, (70, 150, 214)), (-22, -11, (240, 184, 76)))):
        box(draw, x + bx, base + by - 6, x + bx + 9, base + by, color)
        draw.line((x + bx + 3, base + by - 4, x + bx + 3, base + by - 2), fill=mix(color, (0, 0, 0), 0.35))
        draw.line((x + bx + 6, base + by - 4, x + bx + 6, base + by - 2), fill=mix(color, (0, 0, 0), 0.35))
    yellow = (250, 196, 70)
    draw.rectangle((x - 4, base - 31, x - 1, base - 5), fill=yellow, outline=INK)
    for y in range(base - 28, base - 6, 5):
        draw.line((x - 3, y, x - 2, y + 2), fill=(150, 100, 30))
    draw.line((x - 14, base - 30, x + 17, base - 30), fill=INK, width=4)
    draw.line((x - 13, base - 30, x + 16, base - 30), fill=yellow, width=2)
    draw.line((x + 13, base - 28, x + 13, base - 20), fill=(214, 220, 236))
    box(draw, x + 9, base - 20, x + 17, base - 15, (116, 200, 130))
    draw.polygon([(x + 3, base - 7), (x + 27, base - 7), (x + 23, base + 1), (x + 6, base + 1)], fill=(172, 48, 62), outline=INK)
    draw.line((x + 5, base - 6, x + 25, base - 6), fill=(244, 236, 226))
    box(draw, x + 18, base - 14, x + 24, base - 7, (232, 238, 248))
    draw.rectangle((x + 20, base - 12, x + 22, base - 11), fill=WARM)


def headquarters(image, draw, x, base):
    """The guild's tower, with its searchlight."""
    face, light = (58, 84, 170), (120, 160, 246)
    draw.rectangle((x - 13, base - 30, x + 13, base), fill=INK)
    draw.rectangle((x - 12, base - 29, x + 12, base - 1), fill=face)
    draw.rectangle((x - 12, base - 29, x - 10, base - 1), fill=light)
    draw.rectangle((x + 9, base - 29, x + 12, base - 1), fill=(36, 54, 118))
    draw.rectangle((x - 9, base - 38, x + 9, base - 30), fill=INK)
    draw.rectangle((x - 8, base - 37, x + 8, base - 31), fill=(80, 112, 206))
    draw.rectangle((x - 1, base - 44, x + 1, base - 38), fill=GOLD[1])
    for y in range(base - 27, base - 9, 4):
        for wx in range(x - 7, x + 8, 3):
            if abs(wx - x) > 4 or y > base - 14 or y < base - 25:
                draw.rectangle((wx, y, wx + 1, y + 1), fill=WARM)
    draw.polygon([(x + math.cos(math.radians(-90 + 36 * i)) * (7 if i % 2 == 0 else 3), base - 19 + math.sin(math.radians(-90 + 36 * i)) * (7 if i % 2 == 0 else 3)) for i in range(10)], fill=GOLD[1], outline=GOLD[3])
    draw.rectangle((x - 3, base - 7, x + 3, base - 1), fill=(24, 30, 60))
    draw.rectangle((x - 2, base - 6, x + 2, base - 1), fill=GOLD[0])
    glow(image, (x, base - 18), 34, (60, 60, 26), 0.6, 4)


def city_map() -> Image.Image:
    rng = random.Random(12)
    image, draw = map_ground(rng)
    map_water(image, draw, rng)
    faces = [(44, 50, 96), (54, 46, 98), (38, 58, 100), (62, 52, 88), (46, 44, 82)]
    # The rest of the city, dark: rows of (from, to, base), back to front.
    blocks = [
        (0, 57, 12), (67, 185, 12), (195, 209, 12), (244, 256, 14),
        (0, 12, 46), (52, 58, 46), (67, 71, 46), (115, 137, 46), (183, 186, 46), (195, 208, 46), (246, 256, 44),
        (0, 57, 66), (67, 110, 66), (143, 185, 66), (195, 211, 66), (246, 256, 66),
        (0, 57, 82), (67, 110, 82), (143, 185, 82), (195, 207, 82),
        (0, 9, 118), (51, 58, 118), (110, 146, 101), (110, 146, 118), (0, 58, 133), (67, 185, 133),
    ]
    for start, stop, base in blocks:
        x = start + 1
        while x < stop - 4:
            w = min(rng.randrange(7, 14), stop - x - 1)
            if stop - x - w < 5:
                w = stop - x - 1
            tall = rng.randrange(5, 9) if base > 125 else rng.randrange(5, 11)
            house(draw, x, base, w, tall, rng.randrange(3, 6), rng.choice(faces), rng, rng.choice([WARM, WARM, (150, 200, 255)]), 0.32)
            x += w + 2
    # Street lamps.
    for y in MAP_ROWS:
        for x in range(12, 210 if y != 86 else 200, 19):
            draw.point((x, y - 4), fill=(255, 236, 170))
            glow(image, (x, y - 2), 6, (90, 66, 24), 0.8, 3)
    place_tower(draw, 32, 46)
    place_museum(draw, 92, 45)
    place_lab(image, draw, 160, 46)
    place_bridge(draw, 228, 50)
    place_subway(draw, 30, 118)
    place_bank(draw, 88, 118)
    place_park(image, draw, 168, 118, rng)
    place_harbor(draw, 228, 119)
    headquarters(image, draw, 127, 84)
    # Night at the edges.
    data = np.asarray(image).astype(np.float32)
    ys, xs = np.mgrid[0:MAP_H, 0:MAP_W]
    edge = np.minimum(np.minimum(xs, MAP_W - 1 - xs) / 14, np.minimum(ys, MAP_H - 1 - ys) / 8)
    shade = 0.72 + 0.28 * np.ceil(np.clip(edge, 0, 1) * 4) / 4
    data[..., :3] *= shade[..., None]
    return Image.fromarray(data.astype(np.uint8), "RGBA")


def street() -> Image.Image:
    rng = random.Random(4)
    w, h, curb = 256, 56, 43
    image, draw = new(w, h, (14, 17, 38, 255))
    x = 0
    shops = [(224, 92, 84), (70, 170, 190), (240, 178, 70), (150, 108, 220), (92, 186, 120)]
    while x < w:
        width = rng.randrange(26, 40)
        face = rng.choice([(44, 48, 92), (58, 46, 88), (38, 56, 98), (66, 50, 80)])
        draw.rectangle((x, 0, x + width - 1, curb), fill=face)
        draw.line((x, 0, x, curb), fill=mix(face, (180, 200, 255), 0.25))
        draw.line((x + width - 1, 0, x + width - 1, curb), fill=INK)
        for wy in (3, 13):
            for wx in range(x + 4, x + width - 6, 8):
                on = rng.random() < 0.45
                draw.rectangle((wx - 1, wy - 1, wx + 4, wy + 6), fill=mix(face, (0, 0, 0), 0.4))
                draw.rectangle((wx, wy, wx + 3, wy + 5), fill=rng.choice([WARM, (190, 214, 255)]) if on else (26, 32, 62))
        color = shops.pop(0)
        shops.append(color)
        draw.rectangle((x + 3, 28, x + width - 4, curb), fill=INK)
        draw.rectangle((x + 4, 31, x + width - 14, curb - 2), fill=mix(WARM, color, 0.25))
        draw.rectangle((x + width - 11, 31, x + width - 5, curb), fill=mix(color, (0, 0, 0), 0.5))
        for i in range(x + 2, x + width - 3):
            draw.line((i, 25, i, 29), fill=color if (i - x) // 4 % 2 else (240, 240, 250))
        draw.line((x + 2, 24, x + width - 4, 24), fill=INK)
        draw.line((x + 2, 30, x + width - 4, 30), fill=INK)
        x += width
    draw.rectangle((0, curb, w, curb + 4), fill=(92, 102, 144))
    draw.line((0, curb, w, curb), fill=(140, 152, 196))
    for i in range(0, w, 12):
        draw.line((i, curb + 1, i - 2, curb + 4), fill=(66, 74, 112))
    draw.rectangle((0, curb + 5, w, h), fill=(38, 44, 76))
    draw.line((0, curb + 5, w, curb + 5), fill=INK)
    for i in range(4, w, 22):
        draw.rectangle((i, 51, i + 11, 52), fill=(170, 180, 214))
    # Darker behind the heroes, so they stand out.
    data = np.asarray(image).astype(np.float32)
    data[:curb, :, :3] *= 0.62
    image = Image.fromarray(data.astype(np.uint8), "RGBA")
    draw = ImageDraw.Draw(image)
    for i in (22, 86, 170, 234):
        draw.rectangle((i, 8, i + 1, curb + 1), fill=(20, 24, 44))
        draw.rectangle((i - 3, 6, i + 4, 9), fill=(20, 24, 44))
        draw.rectangle((i - 2, 9, i + 3, 10), fill=(255, 240, 180))
        cone(image, (i + 0.5, 10), 3, curb + 4, 15, (120, 92, 40), 0.5)
    return image


def pin() -> Image.Image:
    w, h = 26, 30
    image, draw = new(w, h)
    draw.rounded_rectangle((0, 0, w - 1, 24), 4, fill=INK)
    draw.polygon([(8, 23), (17, 23), (13, 29), (12, 29)], fill=INK)
    draw.rounded_rectangle((1, 1, w - 2, 23), 3, fill=(255, 255, 255))
    draw.polygon([(9, 23), (16, 23), (13, 27), (12, 27)], fill=(255, 255, 255))
    draw.line((2, 23, w - 3, 23), fill=(176, 176, 190))
    draw.rounded_rectangle((3, 3, w - 4, 21), 2, fill=(34, 34, 48))
    draw.line((4, 3, w - 5, 3), fill=(18, 18, 28))
    return image


# --- Things --------------------------------------------------------------------------------------------------------


def token() -> Image.Image:
    """The guilds' currency: a golden shield with the guild's white tower. Its shape alone tells it from the round tokens."""
    image, draw = new(24, 24)
    light, gold, dark = (255, 246, 186), (255, 208, 78), (214, 142, 34)

    def shield(top, halves, fill):
        for row, half in enumerate(halves):
            draw.line((12 - half, top + row, 11 + half, top + row), fill=fill)

    shield(0, (4, 9, *(11,) * 11, 10, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1), INK)
    shield(1, (3, 8, *(10,) * 10, 9, 9, 8, 7, 6, 5, 4, 3, 2, 1), gold)
    draw.line((4, 2, 19, 2), fill=light)
    for y in range(3, 13):
        draw.point((2, y), fill=light)
        draw.point((21, y), fill=dark)
    for y, x in zip(range(13, 22), (3, 3, 4, 5, 6, 7, 8, 9, 10)):
        draw.point((x, y), fill=light)
        draw.point((23 - x, y), fill=dark)
    # The violet field, lit from the top left.
    for row, half in enumerate((7, *(8,) * 9, 7, 7, 6, 5, 4, 3, 2, 1)):
        y = 3 + row
        for x in range(12 - half, 12 + half):
            shine = x + y
            color = (134, 98, 248) if shine < 12 else (108, 70, 230) if shine < 19 else (88, 52, 204)
            draw.point((x, y), fill=color)
        draw.point((11 + half, y), fill=(62, 34, 150))
    draw.line((5, 3, 18, 3), fill=(62, 34, 150))
    # The tower: battlements, its walls and a door.
    for x in (8, 11, 14):
        draw.rectangle((x, 5, x + 1, 6), fill=(255, 255, 255))
    draw.rectangle((8, 7, 15, 8), fill=(255, 255, 255))
    draw.rectangle((9, 9, 14, 15), fill=(216, 224, 255))
    draw.line((9, 9, 9, 15), fill=(255, 255, 255))
    draw.line((14, 9, 14, 15), fill=(150, 158, 218))
    draw.line((9, 9, 14, 9), fill=(150, 158, 218))
    draw.rectangle((11, 12, 12, 15), fill=(58, 32, 128))
    return image


def person(kind: str) -> Image.Image:
    """A dark figure nobody knows yet, lit from behind, with a question mark on it."""
    fine = 8
    w, h = 56, 72
    mask = Image.new("L", (w * fine, h * fine), 0)
    draw = ImageDraw.Draw(mask)
    def poly(points):
        draw.polygon([(x * fine, y * fine) for x, y in points], fill=255)
    if kind == "hero":
        # A cape in the wind, a high collar, swept hair, fists on the hips.
        poly([(20, 20), (36, 20), (50, 50), (53, 66), (44, 62), (38, 67), (28, 60), (18, 67), (12, 62), (3, 66), (6, 50)])
        poly([(22, 8), (21, 4), (25, 4), (27, 1), (33, 2), (37, 5), (34, 8), (34, 14), (31, 18), (25, 18), (22, 14)])
        poly([(24, 16), (32, 16), (32, 22), (24, 22)])
        poly([(18, 14), (22, 17), (28, 22), (34, 17), (38, 14), (38, 22), (18, 22)])
        poly([(15, 20), (41, 20), (46, 27), (43, 38), (36, 36), (35, 42), (21, 42), (20, 36), (13, 38), (10, 27)])
        poly([(21, 40), (35, 40), (38, 56), (37, 70), (30, 70), (28.6, 52), (27.4, 52), (26, 70), (19, 70), (18, 56)])
    else:
        # A suit on a stand: mask, chest and gloves.
        poly([(23, 4), (33, 4), (35, 10), (33, 17), (28, 20), (23, 17), (21, 10)])
        poly([(26, 18), (30, 18), (30, 22), (26, 22)])
        poly([(13, 21), (43, 21), (47, 28), (44, 44), (38, 44), (38, 30), (36, 30), (35, 50), (21, 50), (20, 30), (18, 30), (18, 44), (12, 44), (9, 28)])
        poly([(21, 51), (35, 51), (36, 66), (30, 66), (28, 56), (26, 66), (20, 66)])
        poly([(14, 67), (42, 67), (44, 71), (12, 71)])
    solid = np.asarray(mask.resize((w, h), Image.Resampling.BOX)) >= 128
    pad = np.pad(solid, 1)
    inner = pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    data = np.zeros((h, w, 4), np.uint8)
    data[solid] = (26, 22, 48, 255)
    ys = np.arange(h)[:, None] * np.ones((h, w))
    data[solid & (ys < 30)] = (36, 30, 64, 255)
    data[solid & ~inner] = (255, 255, 255, 255)
    image = Image.fromarray(data, "RGBA")
    # "?" on the chest.
    draw = ImageDraw.Draw(image)
    cx, y = w // 2, 24 if kind == "hero" else 25
    shape = ["01110", "11011", "00011", "00110", "00100", "00000", "00100"]
    for j, row in enumerate(shape):
        for i, bit in enumerate(row):
            if bit == "1":
                draw.rectangle((cx - 5 + i * 2, y + j * 2, cx - 4 + i * 2, y + j * 2 + 1), fill=(255, 255, 255))
    return image


# -------------------------------------------------------------------------------------------------------------------


def bag() -> Image.Image:
    """The Silent King's Bag, from the eighth cell of its gear sheet, as the World Boss bags are cut from theirs."""
    sys.path.insert(0, str(ROOT / "tools" / "ui"))
    from make_world_boss_art import cut_bag

    gear = json.loads((ROOT / "tools" / "sprites" / "heroes.json").read_text(encoding="utf-8"))["gear"]
    return cut_bag("GuildSilentKing", gear, 1, 2)


def bag_small(whole: Image.Image) -> Image.Image:
    """The bag as a small icon. It's black on dark cards, so it's lighter there and has a light rim."""
    size, rim = 60, 3
    cut = whole.crop(whole.getbbox())
    scale = (size - 2 * rim) / max(cut.size)
    cut = cut.resize((round(cut.width * scale), round(cut.height * scale)), Image.LANCZOS)
    pixels = np.asarray(cut).astype(float)
    solid = pixels[..., 3] >= 128
    # Lifts the blacks and leaves the lights as they are.
    lifted = 255 * (pixels[..., :3] / 255) ** 0.68
    out = np.zeros((size, size, 4), dtype=np.uint8)
    top, left = (size - cut.height) // 2, (size - cut.width) // 2
    mask = np.zeros((size, size), dtype=bool)
    mask[top : top + cut.height, left : left + cut.width] = solid
    out[top : top + cut.height, left : left + cut.width, :3] = np.clip(lifted, 0, 255).astype(np.uint8)
    out[..., 3] = np.where(mask, 255, 0)
    grown = mask.copy()
    for _ in range(rim - 1):
        wide = grown.copy()
        wide[1:] |= grown[:-1]
        wide[:-1] |= grown[1:]
        wide[:, 1:] |= grown[:, :-1]
        wide[:, :-1] |= grown[:, 1:]
        grown = wide
    out[grown & ~mask] = (166, 226, 255, 255)
    return enlarge(Image.fromarray(out, "RGBA"), 3)


VALOR_STAR = """
.......#.......
......###......
......###......
.....#####.....
###############
.#############.
..###########..
...#########...
...#########...
..###########..
..#####.#####..
.####.....####.
.##.........##.
"""


def valor() -> Image.Image:
    """VALOR, which fills the pass and the guild's level: a medal, so it isn't taken for POWER's lightning."""
    image, draw = new(24, 24)
    star_rows = VALOR_STAR.split()
    left, top = 4, 10
    # The ribbon, a white stripe down the middle of the blue, narrower towards the star.
    ribbon = {}
    for y in range(1, 12):
        half = 7 if y < 6 else 7 - (y - 5) // 2
        for x in range(12 - half, 12 + half):
            edge = min(x - (12 - half), 11 + half - x)
            shade = (66, 148, 255) if x < 12 else (40, 104, 226)
            ribbon[x, y] = (255, 255, 255) if x in (10, 11, 12, 13) else (28, 66, 168) if edge == 0 else shade
    medal = {}
    for row, line in enumerate(star_rows):
        for column, mark in enumerate(line):
            if mark == "#":
                medal[left + column, top + row] = True
    for shape in (ribbon, medal):
        for x, y in shape:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) not in shape:
                    draw.point((x + dx, y + dy), fill=INK)
        for (x, y), color in shape.items():
            draw.point((x, y), fill=color if shape is ribbon else (255, 204, 66))
    # Lit from the top left.
    for x, y in medal:
        lit = (x - 1, y) not in medal or (x, y - 1) not in medal
        dim = (x + 1, y) not in medal or (x, y + 1) not in medal
        if dim:
            draw.point((x, y), fill=(206, 128, 26))
        elif lit:
            draw.point((x, y), fill=(255, 246, 186))
    for x, y in ((10, 15), (11, 15), (10, 16), (11, 14)):
        draw.point((x, y), fill=(255, 236, 146))
    return image


# A boss's horned head: # bone, o its burning eyes.
BOSS_HEAD = """
#.........#
##.......##
###.###.###
.#########.
..#######..
..#oo#oo#..
..##o#o##..
...#####...
...#.#.#...
"""


def ticket() -> Image.Image:
    """One more fight against the guild boss."""
    image, draw = new(28, 28)
    light, face, dark = (166, 134, 255), (108, 70, 230), (66, 38, 158)
    top, bottom = 5, 21
    draw.rectangle((1, top, 26, bottom), fill=INK)
    draw.rectangle((0, top + 1, 27, bottom - 1), fill=INK)
    draw.rectangle((1, top + 1, 26, bottom - 1), fill=face)
    draw.line((1, top + 1, 26, top + 1), fill=light)
    draw.rectangle((1, bottom - 3, 26, bottom - 1), fill=dark)
    # Torn off at a notch on each side.
    for x, inner in ((0, 1), (27, 26)):
        draw.rectangle((min(x, inner), 12, max(x, inner), 14), fill=INK)
        draw.point((x, 13), fill=CLEAR)
    # The holes and the stub's stripe.
    for y in range(top + 3, bottom - 3, 2):
        draw.point((20, y), fill=dark)
        draw.point((23, y), fill=GOLD[0] if y < 13 else GOLD[1])
    for row, line in enumerate(BOSS_HEAD.split()):
        for column, mark in enumerate(line):
            x, y = 5 + column, 8 + row
            if mark == "#":
                draw.point((x, y), fill=GOLD[0] if row < 2 else (255, 255, 255) if row < 4 else (214, 208, 240))
            elif mark == "o":
                draw.point((x, y), fill=(255, 74, 58) if row == 5 else (122, 20, 40))
    return image


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    made: dict[str, Image.Image] = {"emblems": emblem_sheet(), **banner(), "sky": sky(), **towers()}
    for name, draw in (("war", room_war), ("lab", room_lab), ("trophy", room_trophy), ("missions", room_missions), ("hall", room_hall), ("vault", room_vault)):
        made[f"room_{name}"] = enlarge(draw(), 4)
    made["roof"] = enlarge(roof(), 3)
    made["slab"] = enlarge(slab(), 3)
    made["projector"] = enlarge(projector(), 4)
    made["beam"] = enlarge(beam(), 2)
    made["spot"] = enlarge(spot(), 3)
    made["frame"] = enlarge(frame(), 3)
    made.update(panel())
    made["sign"] = enlarge(sign(), 3)
    made["token"] = enlarge(token(), 4)
    made["valor"] = enlarge(valor(), 4)
    made["ticket"] = enlarge(ticket(), 4)
    made["crate"] = enlarge(crate_picture(False), 4)
    made["crate_open"] = enlarge(crate_picture(True), 4)
    made["city_map"] = enlarge(city_map(), 4)
    made["street"] = enlarge(street(), 4)
    made["pin"] = enlarge(pin(), 4)
    made["secret_hero"] = enlarge(person("hero"), 4)
    made["secret_skin"] = enlarge(person("skin"), 4)
    made["bag"] = bag()
    made["bag_small"] = bag_small(made["bag"])
    for name, image in made.items():
        assert max(image.size) <= 1024, name
        image.save(OUT_DIR / f"{name}.png", optimize=True)

    preview = Image.new("RGBA", (1900, 2300), (44, 50, 78, 255))
    x = y = tall = 0
    for name, image in made.items():
        shown = image
        if x + shown.width > preview.width:
            x, y, tall = 0, y + tall + 10, 0
        preview.alpha_composite(shown, (x, y))
        x, tall = x + shown.width + 10, max(tall, shown.height)
    preview.crop((0, 0, 1900, min(y + tall, 2300))).save(PREVIEW_PATH)
    print(f"{len(made)} pictures in {OUT_DIR}")


if __name__ == "__main__":
    main()
