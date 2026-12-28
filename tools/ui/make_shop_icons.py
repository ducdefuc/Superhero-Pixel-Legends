"""Draws the Robux shop's art: the rainbow Infinity Gem, the five pack pictures, the 14 pass badges
and the upgrade products' badges.

Drawn by Claude (2026-12-16) for the owner's monetization request (docs/MONETIZATION.md): a separate
rainbow-themed currency called Infinity Gems, and a badge for every gamepass. Same look as
`make_icons.py` and `make_hud_icons.py`: a 1px comic-ink outline (`k`), tones lit from the top-left,
and 4x nearest-neighbour upscaling so the art stays sharp with `ResampleMode = Pixelated`.

  - Infinity Gem: the HUD gem's silhouette and facets (make_icons.py `icon_gem`), each facet's tone
    kept and its colour swept through the rainbow on a diagonal, with a white glint.
  - Packs: piles of 1, 2, 3, 5 and 8 Infinity Gems with sparkles, bigger pack, bigger pile.
  - Pass badges: a round medallion in the pass's colours (ShopConfig.PASSES top/deep), a symbol
    (the game's own icons where one fits: gem, speed, scroll, sword, boss, shield, emblem, bag,
    pets, heroes; a crown, a clover and a skip mark drawn here) and a tag in a 3x5 pixel font (2X, 3X,
    VIP, SKIP, AUTO, +200, +100, SELL).
  - Upgrade badges: a pass's badge with a green arrow up and what one upgrade adds (ShopConfig.UPGRADES).

Outputs (base size -> upload size):
  src/assets/UI/icon_infinity_gem.png        18x16 -> 72x64
  src/assets/UI/shop_pack_<id>.png           40x32 -> 160x128 (Pouch, Handful, Stack, Chest, Vault)
  src/assets/UI/shop_pass_<id>.png           40x40 -> 160x160 (one per ShopConfig pass id)
  src/assets/UI/shop_upgrade_<id>_512.png    40x40 -> 512x512 (an upgrade product's icon on Roblox only)
  build/shop_icons_preview.png               magnified sheet on the shop's card colours

The ids go in `src/ReplicatedStorage/Features/UI/UiIcons.luau` (InfinityGem, Shop.Packs,
Shop.Passes) after uploading the PNGs to Roblox.
"""

from __future__ import annotations

import colorsys
import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "build" / "shop_icons_preview.png"
UPLOAD_SCALE = 4

INK = (10, 13, 22, 255)
WHITE = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)

# make_icons.py's 18x16 gem: its silhouette and facet tones (W glint, C light, c, b, B dark).
GEM = [
    "..................",
    "....kkkkkkkkkk....",
    "...kCCCCCCCCCCk...",
    "..kCWWCCCCCCccCk..",
    ".kCWWWCCccccbbbbk.",
    ".kCWWCccbbbbBBBBk.",
    ".kCccbbbBBBBBBBBk.",
    "..kccbbbBBBBBBBk..",
    "...kcbbbBBBBBBk...",
    "....kbbbBBBBBk....",
    ".....kbbBBBBk.....",
    "......kbBBBk......",
    ".......kBBk.......",
    "........kk........",
    "..................",
    "..................",
]
TONE = {"C": 0, "c": 1, "b": 2, "B": 3}

# The rainbow, red to violet: each hue's four tones, light to dark.
RAINBOW_HUES = [0.98, 0.07, 0.15, 0.32, 0.5, 0.62, 0.8]
TONE_SV = [(0.38, 1.0), (0.72, 1.0), (0.88, 0.9), (0.92, 0.62)]


def hue_rgba(hue: float, tone: int) -> tuple[int, int, int, int]:
    s, v = TONE_SV[tone]
    r, g, b = colorsys.hsv_to_rgb(hue, s, v)
    return (round(r * 255), round(g * 255), round(b * 255), 255)


def infinity_gem() -> Image.Image:
    """The rainbow Infinity Gem: the gem's facets, coloured by a diagonal rainbow sweep."""
    height = len(GEM)
    width = len(GEM[0])
    image = Image.new("RGBA", (width, height), CLEAR)
    # Bands run across the gem's own extent, top-left (red) to bottom-right (violet), steep so each
    # facet column gets its own colour.
    low, high = 2.0 + 1 * 0.3, 15.0 + 13 * 0.3
    for y, row in enumerate(GEM):
        for x, char in enumerate(row):
            if char == ".":
                continue
            if char == "k":
                image.putpixel((x, y), INK)
            elif char == "W":
                image.putpixel((x, y), WHITE)
            else:
                along = (x + y * 0.3 - low) / (high - low)
                band = min(len(RAINBOW_HUES) - 1, max(0, int(along * len(RAINBOW_HUES))))
                image.putpixel((x, y), hue_rgba(RAINBOW_HUES[band], TONE[char]))
    return image


def paste(base: Image.Image, sprite: Image.Image, x: int, y: int) -> None:
    """Pastes a sprite's opaque pixels onto base (later pastes sit in front)."""
    for sy in range(sprite.height):
        for sx in range(sprite.width):
            pixel = sprite.getpixel((sx, sy))
            tx, ty = x + sx, y + sy
            if pixel[3] > 0 and 0 <= tx < base.width and 0 <= ty < base.height:
                base.putpixel((tx, ty), pixel)


SPARKLE = ["..W..", "..W..", "WWWWW", "..W..", "..W.."]
SMALL_SPARKLE = [".W.", "WWW", ".W."]


def stamp(base: Image.Image, rows: list[str], x: int, y: int, color=WHITE) -> None:
    for sy, row in enumerate(rows):
        for sx, char in enumerate(row):
            if char != "." and 0 <= x + sx < base.width and 0 <= y + sy < base.height:
                base.putpixel((x + sx, y + sy), color)


def trimmed_gem() -> Image.Image:
    """The gem without its empty bottom rows, for piles."""
    gem = infinity_gem()
    return gem.crop((0, 0, gem.width, 14))


# Where each pack's gems sit on its 40x32 canvas (back first), and its sparkles.
PILES: dict[str, dict] = {
    "Pouch": {"gems": [(11, 10)], "sparkles": [(30, 6)], "small": [(6, 24)]},
    "Handful": {"gems": [(5, 11), (17, 13)], "sparkles": [(32, 5)], "small": [(3, 6), (35, 24)]},
    "Stack": {
        "gems": [(11, 4), (3, 15), (19, 15)],
        "sparkles": [(33, 3), (2, 4)],
        "small": [(36, 26)],
    },
    "Chest": {
        "gems": [(5, 4), (17, 4), (0, 15), (11, 15), (22, 15)],
        "sparkles": [(34, 2)],
        "small": [(1, 2), (37, 14)],
    },
    "Vault": {
        "gems": [(11, 0), (4, 7), (18, 7), (0, 15), (11, 13), (22, 15), (6, 18), (17, 18)],
        "sparkles": [(34, 1), (1, 3)],
        "small": [(37, 24), (31, 11)],
    },
}


def pack_picture(pack_id: str) -> Image.Image:
    canvas = Image.new("RGBA", (40, 32), CLEAR)
    gem = trimmed_gem()
    spec = PILES[pack_id]
    for gx, gy in spec["gems"]:
        paste(canvas, gem, gx, gy)
    for sx, sy in spec["sparkles"]:
        stamp(canvas, SPARKLE, sx, sy)
    for sx, sy in spec["small"]:
        stamp(canvas, SMALL_SPARKLE, sx, sy)
    return canvas


# A 3x5 pixel font for the badges' tags.
FONT = {
    "0": ["###", "#.#", "#.#", "#.#", "###"],
    "1": [".#.", "##.", ".#.", ".#.", "###"],
    "2": ["###", "..#", "###", "#..", "###"],
    "3": ["###", "..#", ".##", "..#", "###"],
    "X": ["#.#", "#.#", ".#.", "#.#", "#.#"],
    "V": ["#...#", "#...#", ".#.#.", ".#.#.", "..#.."],
    "I": ["###", ".#.", ".#.", ".#.", "###"],
    "P": ["##.", "#.#", "##.", "#..", "#.."],
    "+": ["...", ".#.", "###", ".#.", "..."],
    "S": [".##", "#..", ".#.", "..#", "##."],
    "K": ["#.#", "#.#", "##.", "#.#", "#.#"],
    "A": [".#.", "#.#", "###", "#.#", "#.#"],
    "U": ["#.#", "#.#", "#.#", "#.#", "###"],
    "T": ["###", ".#.", ".#.", ".#.", ".#."],
    "O": ["###", "#.#", "#.#", "#.#", "###"],
    "E": ["###", "#..", "##.", "#..", "###"],
    "L": ["#..", "#..", "#..", "#..", "###"],
    "%": ["#.#", "..#", ".#.", "#..", "#.#"],
    ".": [".", ".", ".", ".", "#"],
}


def text_sprite(text: str, fill: tuple[int, int, int, int]) -> Image.Image:
    """The tag in the 3x5 font, 1px apart, with a 1px ink outline all round."""
    width = sum(len(FONT[char][0]) + 1 for char in text) - 1 + 2
    image = Image.new("RGBA", (width, 7), CLEAR)
    left = 1
    for char in text:
        glyph = FONT[char]
        for gy, row in enumerate(glyph):
            for gx, cell in enumerate(row):
                if cell == "#":
                    image.putpixel((left + gx, 1 + gy), fill)
        left += len(glyph[0]) + 1
    outlined = image.copy()
    for y in range(image.height):
        for x in range(image.width):
            if image.getpixel((x, y))[3] > 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < image.width and 0 <= ny < image.height and image.getpixel((nx, ny))[3] > 0:
                    outlined.putpixel((x, y), INK)
                    break
    return outlined


def game_icon(name: str) -> Image.Image:
    """One of the game's own icons at its base size (the PNGs are 4x)."""
    source = Image.open(OUT_DIR / f"{name}.png").convert("RGBA")
    return source.resize((source.width // UPLOAD_SCALE, source.height // UPLOAD_SCALE), Image.NEAREST)


def from_rows(rows: list[str], palette: dict[str, tuple[int, int, int, int]]) -> Image.Image:
    image = Image.new("RGBA", (len(rows[0]), len(rows)), CLEAR)
    for y, row in enumerate(rows):
        for x, char in enumerate(row):
            if char != ".":
                image.putpixel((x, y), palette[char])
    return image


GOLD = {
    "k": INK,
    "W": WHITE,
    "Y": (255, 245, 168, 255),
    "y": (255, 206, 52, 255),
    "g": (236, 148, 24, 255),
    "o": (172, 86, 16, 255),
    "r": (235, 52, 68, 255),
    "c": (64, 222, 255, 255),
}
CROWN = [
    "...k.....k.....k...",
    "..kYk...kYk...kYk..",
    "..kYk..kYYYk..kYk..",
    ".kYyyk.kYyyk.kYyyk.",
    ".kYyyykYyyyykYyyyk.",
    ".kYyyyyyyyyyyyyygk.",
    ".kYyyryyyycyyyrygk.",
    ".kyyyyyyyyyyyyyygk.",
    ".kggggggggggggggok.",
    ".kooooooooooooooook",
    "..kkkkkkkkkkkkkkkk.",
]

GREEN = {
    "k": INK,
    "W": WHITE,
    "L": (178, 255, 170, 255),
    "l": (86, 224, 104, 255),
    "e": (34, 160, 70, 255),
    "E": (14, 92, 40, 255),
}
CLOVER = [
    "...kkk...kkk...",
    "..kLLlk.kLlek..",
    "..kLlllkLlleek.",
    "..kllleklleeEk.",
    "...kkleklekkk..",
    ".kkk.kkekkk.kk.",
    "kLLlkklekklleEk",
    "kLllllekelleeEk",
    "kllleekkkeeeeEk",
    ".kkeeek.keeEkk.",
    "...kkk.ke.kkk..",
    "......kek......",
    ".....kek.......",
    "....kek........",
    "....kk.........",
]

SKIP = {
    "k": INK,
    "W": WHITE,
    "p": (255, 186, 236, 255),
    "P": (236, 96, 196, 255),
}
SKIP_MARK = [
    "kk....kk....kkk",
    "kWk...kWk...kWk",
    "kWWk..kWWk..kWk",
    "kWpWk.kWpWk.kWk",
    "kWppWkkWppWkkWk",
    "kWpppWkWpppWkWk",
    "kWppPkkWppPkkWk",
    "kWpPk.kWpPk.kWk",
    "kWPk..kWPk..kWk",
    "kPk...kPk...kPk",
    "kk....kk....kkk",
]


CHEST_COLORS = {
    "k": INK,
    "W": WHITE,
    "Y": (255, 245, 168, 255),
    "y": (255, 206, 52, 255),
    "g": (236, 148, 24, 255),
    "w": (196, 120, 62, 255),
    "n": (138, 76, 34, 255),
    "N": (86, 44, 18, 255),
    "s": (220, 234, 255, 255),
    "S": (150, 170, 204, 255),
}
# A loot chest, lid up, a sword's hilt and a glint inside.
CHEST = [
    "..........kk......",
    ".........kSsk.....",
    "..kkkkkkkkSsk.kk..",
    ".kwwwwwwkYkSkkWk..",
    ".kwYYYYwkyykkkk...",
    "kkkkkkkkkkkkkkkkk.",
    "kyyyyyyyykYykyyyk.",
    "kwwwwwwwkYgYkwwnk.",
    "kwwwwwwwkygykwwnk.",
    "kyyyyyyyykkkyyygk.",
    "kwwwwwwwwwwwwwwnk.",
    "knnnnnnnnnnnnnnNk.",
    "kgggggggggggggggk.",
    ".kkkkkkkkkkkkkkk..",
]

CHECK_COLORS = {"k": INK, "L": (178, 255, 170, 255), "l": (86, 224, 104, 255), "e": (34, 160, 70, 255)}
CHECK = [
    ".......kk",
    "......kLk",
    "kk...kLek",
    "klk.kLek.",
    "kelkLek..",
    ".kellek..",
    "..keek...",
    "...kk....",
]
BOLT_COLORS = {"k": INK, "W": WHITE, "Y": (255, 245, 168, 255), "y": (255, 206, 52, 255), "g": (236, 148, 24, 255)}
BOLT = [
    "...kkkk",
    "..kYYyk",
    "..kYyk.",
    ".kYyk..",
    ".kYykkk",
    "kYyyyyk",
    "kkkYygk",
    "..kYgk.",
    "..kygk.",
    ".kygk..",
    ".kgk...",
    ".kk....",
]


# A small gem, for badges about selling.
MINI_GEM = [
    ".kkkkkkk.",
    "kWWccbbBk",
    "kWccbbBBk",
    ".kcbbBBk.",
    "..kbBBk..",
    "...kBk...",
    "....k....",
]
MINI_GEM_COLORS = {
    "k": INK,
    "W": WHITE,
    "c": (120, 236, 255, 255),
    "b": (44, 162, 250, 255),
    "B": (22, 92, 200, 255),
}


# Gems going up: the Gem Multiplier's arrow.
UP_ARROW = [
    "....kk....",
    "...kLlk...",
    "..kLllek..",
    ".kLllleek.",
    "kLlllleeek",
    "kkkLllekkk",
    "..kLllek..",
    "..kLllek..",
    "..kLllek..",
    "..kkkkkk..",
]
UP_COLORS = CHECK_COLORS


def shade(color: tuple[int, int, int], amount: float) -> tuple[int, int, int, int]:
    """Mixes the colour toward white (amount > 0) or black (amount < 0)."""
    r, g, b = color
    if amount >= 0:
        return (round(r + (255 - r) * amount), round(g + (255 - g) * amount), round(b + (255 - b) * amount), 255)
    return (round(r * (1 + amount)), round(g * (1 + amount)), round(b * (1 + amount)), 255)


def medallion(top: tuple[int, int, int], deep: tuple[int, int, int]) -> Image.Image:
    """A round 40x40 badge: ink outline, a rim lit from the top-left, a dark face."""
    size = 40
    image = Image.new("RGBA", (size, size), CLEAR)
    centre = (size - 1) / 2
    outer = 19.4
    rim = 16.0
    for y in range(size):
        for x in range(size):
            dx, dy = x - centre, y - centre
            distance = math.hypot(dx, dy)
            if distance > outer:
                continue
            if distance > outer - 1.2:
                image.putpixel((x, y), INK)
                continue
            # Light from the top-left: -1 there, +1 at the bottom-right.
            light = (dx + dy) / (outer * 1.414)
            if distance > rim:
                if distance > rim + 0.9 and light < -0.35:
                    image.putpixel((x, y), shade(top, 0.55))
                elif light < 0.1:
                    image.putpixel((x, y), shade(top, 0.15))
                else:
                    image.putpixel((x, y), shade(deep, 0.2))
            elif distance > rim - 1.0:
                image.putpixel((x, y), INK)
            else:
                face = shade(deep, -0.35 + 0.25 * (1 - distance / rim))
                image.putpixel((x, y), face)
    return image


def centred(base: Image.Image, sprite: Image.Image, cx: int, cy: int) -> None:
    paste(base, sprite, cx - sprite.width // 2, cy - sprite.height // 2)


def pass_badge(spec: dict) -> Image.Image:
    badge = medallion(spec["top"], spec["deep"])
    symbol = spec["symbol"]()
    centred(badge, symbol, 20, spec.get("symbol_y", 17))
    for extra in spec.get("extras", []):
        sprite, x, y = extra()
        paste(badge, sprite, x, y)
    tag = spec.get("tag")
    if tag:
        text = text_sprite(tag, spec.get("tag_color", WHITE))
        centred(badge, text, 20, 31)
    return badge


def small(name: str, scale_down: int) -> Image.Image:
    icon = game_icon(name)
    return icon.resize((icon.width // scale_down, icon.height // scale_down), Image.NEAREST)


# Each pass: its card colours (ShopConfig.PASSES top/deep), symbol and tag.
PASSES: dict[str, dict] = {
    "VIP": {
        "top": (186, 128, 24),
        "deep": (92, 52, 8),
        "symbol": lambda: from_rows(CROWN, GOLD),
        "symbol_y": 16,
        "tag": "VIP",
        "tag_color": (255, 238, 146, 255),
    },
    "DoubleGems": {
        "top": (32, 138, 236),
        "deep": (14, 48, 112),
        "symbol": lambda: game_icon("icon_gem"),
        "tag": "2X",
    },
    "DoublePlaytime": {
        "top": (98, 96, 240),
        "deep": (34, 26, 112),
        # The PLAYTIME board's clock with the gems the streak pays.
        "symbol": lambda: Image.new("RGBA", (1, 1), CLEAR),
        "extras": [
            lambda: (game_icon("icon_board_playtime"), 8, 5),
            lambda: (from_rows(MINI_GEM, MINI_GEM_COLORS), 22, 18),
        ],
        "tag": "2X",
    },
    "DoubleLuck": {
        "top": (44, 164, 92),
        "deep": (14, 70, 38),
        "symbol": lambda: from_rows(CLOVER, GREEN),
        "symbol_y": 16,
        "tag": "2X",
    },
    "TripleSpeed": {
        "top": (24, 170, 206),
        "deep": (10, 66, 102),
        "symbol": lambda: game_icon("icon_speed"),
        "tag": "3X",
    },
    "SkipReveal": {
        "top": (196, 44, 150),
        "deep": (84, 14, 70),
        "symbol": lambda: from_rows(SKIP_MARK, SKIP),
        "symbol_y": 16,
        "tag": "SKIP",
    },
    "DoubleHeroXp": {
        "top": (124, 72, 214),
        "deep": (50, 24, 104),
        "symbol": lambda: game_icon("icon_scroll_large"),
        "symbol_y": 16,
        "tag": "2X",
    },
    "DoubleDrops": {
        "top": (214, 84, 30),
        "deep": (100, 30, 10),
        "symbol": lambda: from_rows(CHEST, CHEST_COLORS),
        "symbol_y": 16,
        "tag": "2X",
    },
    "SkipFight": {
        "top": (200, 40, 56),
        "deep": (88, 12, 24),
        "symbol": lambda: game_icon("icon_boss"),
        "tag": "SKIP",
    },
    "AutoEquip": {
        "top": (96, 110, 136),
        "deep": (36, 42, 60),
        # EQUIP BEST picks the strongest heroes (owner, 2026-12-18): a hero, ticked.
        "symbol": lambda: game_icon("icon_heroes"),
        "symbol_y": 15,
        "extras": [lambda: (from_rows(CHECK, CHECK_COLORS), 25, 14)],
        "tag": "AUTO",
    },
    "InstantEmblem": {
        "top": (168, 36, 46),
        "deep": (72, 10, 18),
        "symbol": lambda: game_icon("icon_emblem"),
        "symbol_y": 18,
        "extras": [lambda: (from_rows(BOLT, BOLT_COLORS), 26, 4), lambda: (from_rows(BOLT, BOLT_COLORS), 7, 4)],
    },
    "BiggerBag": {
        "top": (150, 92, 44),
        "deep": (68, 36, 14),
        "symbol": lambda: game_icon("icon_nav_bag"),
        "symbol_y": 16,
        "tag": "+200",
    },
    "BiggerPetBag": {
        "top": (24, 160, 140),
        "deep": (8, 66, 60),
        "symbol": lambda: game_icon("icon_nav_pets"),
        "symbol_y": 16,
        "tag": "+100",
    },
    "AutoSell": {
        "top": (156, 180, 40),
        "deep": (58, 72, 12),
        # A sword (gear) with the gems it sells for, clear of its blade.
        "symbol": lambda: Image.new("RGBA", (1, 1), CLEAR),
        "extras": [
            lambda: (game_icon("icon_atk"), 10, 7),
            lambda: (from_rows(MINI_GEM, MINI_GEM_COLORS), 23, 14),
            lambda: (from_rows(MINI_GEM, MINI_GEM_COLORS), 17, 20),
        ],
        "tag": "AUTO",
    },
    "MultiSell": {
        "top": (210, 66, 104),
        "deep": (88, 16, 46),
        # A pet with the gems it sells for.
        "symbol": lambda: game_icon("icon_nav_pets"),
        "symbol_y": 17,
        "extras": [
            lambda: (from_rows(MINI_GEM, MINI_GEM_COLORS), 22, 11),
            lambda: (from_rows(MINI_GEM, MINI_GEM_COLORS), 23, 19),
        ],
        "tag": "SELL",
    },
}


# What one upgrade adds, by pass (ShopConfig.UPGRADES), for the products' icons. Gems' says +20%: it was
# made for the Gem Multiplier, and 0.4x on 2x is the same 20%.
UPGRADES: dict[str, str] = {
    "DoubleGems": "+20%",
    "DoubleLuck": "+0.1X",
    "DoubleDrops": "+0.1X",
    "DoubleHeroXp": "+0.2X",
    "BiggerBag": "+20",
    "BiggerPetBag": "+20",
}


def upgrade_badge(pass_id: str) -> Image.Image:
    """The pass's badge with its symbol moved left for a green arrow up, and what one upgrade adds."""
    spec = PASSES[pass_id]
    badge = medallion(spec["top"], spec["deep"])
    centred(badge, spec["symbol"](), 15, spec.get("symbol_y", 17))
    paste(badge, from_rows(UP_ARROW, UP_COLORS), 23, 11)
    centred(badge, text_sprite(UPGRADES[pass_id], WHITE), 20, 31)
    return badge


def save(image: Image.Image, name: str) -> Image.Image:
    upscaled = image.resize((image.width * UPLOAD_SCALE, image.height * UPLOAD_SCALE), Image.NEAREST)
    upscaled.save(OUT_DIR / f"{name}.png")
    return upscaled


def save_icon(badge: Image.Image, name: str) -> None:
    """The badge as a pass's or product's icon on Roblox."""
    icon = Image.new("RGBA", (512, 512), CLEAR)
    icon.alpha_composite(badge.resize((480, 480), Image.NEAREST), (16, 16))
    icon.save(OUT_DIR / f"{name}.png")


def main() -> None:
    made: list[tuple[str, Image.Image]] = []
    made.append(("icon_infinity_gem", save(infinity_gem(), "icon_infinity_gem")))
    for pack_id in PILES:
        made.append((f"shop_pack_{pack_id}", save(pack_picture(pack_id), f"shop_pack_{pack_id}")))
    for pass_id in PASSES:
        made.append((f"shop_pass_{pass_id}", save(pass_badge(PASSES[pass_id]), f"shop_pass_{pass_id}")))
    save_icon(pass_badge(PASSES["DoublePlaytime"]), "shop_pass_DoublePlaytime_512")
    for pass_id in UPGRADES:
        badge = upgrade_badge(pass_id)
        made.append((f"shop_upgrade_{pass_id}", badge.resize((160, 160), Image.NEAREST)))
        save_icon(badge, f"shop_upgrade_{pass_id}_512")

    # Preview: every picture at upload size on the shop's card colours.
    cell = 180
    columns = 6
    rows = math.ceil(len(made) / columns)
    sheet = Image.new("RGBA", (columns * cell, rows * cell), (24, 34, 66, 255))
    for index, (name, image) in enumerate(made):
        x = (index % columns) * cell + (cell - image.width) // 2
        y = (index // columns) * cell + (cell - image.height) // 2
        sheet.alpha_composite(image, (x, y))
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(PREVIEW_PATH)
    print(f"made {len(made)} pictures; preview at {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
