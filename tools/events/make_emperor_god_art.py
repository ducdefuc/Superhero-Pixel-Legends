"""Makes the Emperor God event's art that his sheet doesn't have (docs/EMPEROR_GOD.md, batch EG1), by
recoloring Dr Demise's in the golds and ivories of the Emperor God's own sheet:

- emperor_god_pieces.png: the pieces of Doom's Judgement (EmeraldHex) his sheet has no golden one for (the
  pillars, the crown, the quake, the bolts, the meteor's core, the splash ...), and his seal with its four
  diamonds gone dark, for the fight's Four Seals.
- emperor_god_gear.png: Dr Demise's five raid pieces, green cloth to ivory and green gems to gold, with a
  crescent in the amulet.
- emperor_god_map.png: Dr Demise's raid map, its green light turned gold and its stone warmer.

The sprite cut (tools/sprites/heroes.json: the hero sheet EmperorGod and the enemy EmperorGodBoss) takes
the pieces by part number, so this prints each piece's numbers, and `--check` compares them with
heroes.json.

    python tools/events/make_emperor_god_art.py
    python tools/events/make_emperor_god_art.py --check
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))

from sheetlib import cut, label_parts, load_rgba  # noqa: E402

OUT = ROOT / "src" / "assets" / "Limited_Events"
SHEET = OUT / "emperor_god.webp"
PIECES = OUT / "emperor_god_pieces.png"
GEAR = OUT / "emperor_god_gear.png"
MAP = OUT / "emperor_god_map.png"
HEROES = ROOT / "tools" / "sprites" / "heroes.json"

NEW_SHEET = ROOT / "src/assets/Heroes/Range/Divine/dr_demise.png"
OLD_SHEET = ROOT / "src/assets/Heroes_old_effects/DrDemise.webp"
RAID_GEAR = ROOT / "src/assets/Raids_Mode/dr_demise_gear.webp"
RAID_MAP = ROOT / "src/assets/Maps/demise_boss_map.png"

ALPHA, DILATE = 128, 1

# How light a green is, and the color it becomes. The golds, creams and outlines are the Emperor God sheet's.
GOLD = [
    (0, (8, 4, 1)),
    (22, (21, 9, 2)),
    (45, (84, 56, 8)),
    (62, (136, 96, 20)),
    (88, (208, 156, 34)),
    (122, (236, 182, 40)),
    (165, (247, 208, 88)),
    (205, (252, 236, 164)),
    (232, (255, 252, 238)),
    (255, (255, 255, 255)),
]
IVORY = [
    (0, (4, 3, 4)),
    (18, (47, 44, 46)),
    (34, (92, 85, 90)),
    (50, (132, 123, 124)),
    (70, (172, 162, 152)),
    (95, (212, 203, 189)),
    (120, (236, 229, 218)),
    (150, (250, 246, 239)),
    (255, (255, 255, 255)),
]
# The gems and the light in them: brighter than the gold trim beside them.
GEM = [
    (0, (30, 14, 2)),
    (40, (150, 92, 10)),
    (70, (206, 140, 22)),
    (120, (248, 190, 44)),
    (170, (255, 222, 96)),
    (210, (255, 246, 190)),
    (255, (255, 255, 255)),
]

# The pieces of Doom's Judgement to recolor, by the names its scene uses: the sheet and its part
# numbers there (Dr Demise's entry in heroes.json).
FROM_NEW = {
    "crown": [45],
    "pillarA": [36],
    "pillarB": [37],
    "pillarC": [38],
    "quake": [34],
    "fireRing": [35],
    "boltA": [24],
    "boltB": [26],
}
FROM_OLD = {
    "core": [317],
    "flame": [128],
    "ground": [93],
    "splash": [221],
    "star": [25],
    "sparkle": [266],
    "chunk": [158],
    "chunk2": [159],
    # His own sheet's comet is his attack; as the meteor its pointed head sat apart from the round core.
    "meteor": [34],
}
# The seal on his sheet (row 3, fifth), whose four diamonds go dark one by one in the fight.
SEAL = 82


def light(rgb: np.ndarray) -> np.ndarray:
    return rgb[..., 0] * 0.299 + rgb[..., 1] * 0.587 + rgb[..., 2] * 0.114


def ramp(level: np.ndarray, stops: list[tuple[int, tuple[int, int, int]]]) -> np.ndarray:
    at = [stop[0] for stop in stops]
    return np.stack([np.interp(level, at, [stop[1][c] for stop in stops]) for c in range(3)], axis=-1)


def golden(piece: np.ndarray) -> np.ndarray:
    out = piece.copy()
    out[..., :3] = np.clip(ramp(light(piece[..., :3].astype(float)), GOLD), 0, 255).astype(np.uint8)
    return out


def dark_seal(piece: np.ndarray) -> np.ndarray:
    """The seal with its four diamonds burnt out: their gold and white become dark stone."""
    out = piece.copy()
    height, width = piece.shape[:2]
    ys, xs = np.mgrid[0:height, 0:width]
    middle_x, middle_y = (width - 1) / 2, (height - 1) / 2
    inset, reach = 20, 17  # a diamond's middle from the seal's edge, and half its width inside the outline
    level = light(piece[..., :3].astype(float))
    stone = ramp(level, [(0, (6, 5, 8)), (60, (30, 27, 34)), (180, (66, 61, 70)), (255, (96, 90, 98))])
    for x, y in ((middle_x, inset), (middle_x, height - 1 - inset), (inset, middle_y), (width - 1 - inset, middle_y)):
        inside = np.abs(xs - x) + np.abs(ys - y) <= reach
        out[inside, :3] = stone[inside].astype(np.uint8)
    return out


def make_pieces() -> dict[str, list[int]]:
    art: dict[str, np.ndarray] = {}
    for path, names in ((NEW_SHEET, FROM_NEW), (OLD_SHEET, FROM_OLD)):
        rgba = load_rgba(str(path))
        labels, _ = label_parts(rgba, ALPHA, DILATE)
        for name, ids in names.items():
            art[name] = golden(cut(rgba, labels, ids))
    rgba = load_rgba(str(SHEET))
    labels, _ = label_parts(rgba, ALPHA, DILATE)
    art["sealDark"] = dark_seal(cut(rgba, labels, [SEAL]))

    # Laid out in rows with room between, so the part finder keeps them apart.
    gap, limit = 24, 1200
    x = y = gap
    row = 0
    places: dict[str, tuple[int, int]] = {}
    for name, piece in art.items():
        height, width = piece.shape[:2]
        if x + width + gap > limit:
            x, y, row = gap, y + row + gap, 0
        places[name] = (x, y)
        x += width + gap
        row = max(row, height)
    sheet = np.zeros((y + row + gap, limit, 4), dtype=np.uint8)
    for name, piece in art.items():
        x, y = places[name]
        sheet[y : y + piece.shape[0], x : x + piece.shape[1]] = piece
    Image.fromarray(sheet, "RGBA").save(PIECES)

    _, parts = label_parts(sheet, ALPHA, DILATE)
    numbers = {}
    for name, piece in art.items():
        x, y = places[name]
        inside = [p for p in parts if x <= p.x0 and p.x1 <= x + piece.shape[1] and y <= p.y0 and p.y1 <= y + piece.shape[0]]
        numbers[name] = [p.id for p in inside if p.pixels >= 12]
    return numbers


# The gems on Dr Demise's gear picture, by the box each sits in; every other green is cloth.
GEMS = {
    "glove": (160, 255, 230, 325),
    "staff": (530, 130, 630, 240),
    "amulet": (1512, 288, 1612, 392),
}


def make_gear() -> None:
    rgba = load_rgba(str(RAID_GEAR))
    rgb = rgba[..., :3].astype(float)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    # How green a pixel is, 0 to 1: the soft edges between cloth and metal turn only part of the way.
    green = np.clip((g - np.maximum(r * 0.92, b)) / 16, 0, 1)
    level = light(rgb)
    turned = ramp(level, IVORY)
    ys, xs = np.mgrid[0 : rgba.shape[0], 0 : rgba.shape[1]]
    for x0, y0, x1, y1 in GEMS.values():
        inside = (xs >= x0) & (xs < x1) & (ys >= y0) & (ys < y1)
        turned[inside] = ramp(level[inside], GEM)
    out = rgba.copy()
    out[..., :3] = np.clip(rgb * (1 - green[..., None]) + turned * green[..., None], 0, 255).astype(np.uint8)
    x0, y0, x1, y1 = GEMS["amulet"]
    gem = (green > 0.12) & (xs >= x0) & (xs < x1) & (ys >= y0) & (ys < y1)
    x0, y0, x1, y1 = MOON_BOX  # nothing but the gem, its white highlight too
    gem |= (xs >= x0) & (xs < x1) & (ys >= y0) & (ys < y1)
    crescent(out, gem, level)
    Image.fromarray(out, "RGBA").save(GEAR)


# The amulet's moon: six of the picture's art pixels a side, in the clear space between the four claws
# (`w` its lit edge, `o` gold). Around it the gem's facets stay, as dark night glass.
MOON = [
    ".www..",
    "ww....",
    "wo....",
    "oo....",
    "ooo..o",
    ".oooo.",
]
MOON_BOX = (1529, 311, 1593, 374)
NIGHT = [(0, (18, 14, 28)), (60, (36, 30, 54)), (170, (58, 49, 84)), (255, (92, 80, 126))]


def crescent(art: np.ndarray, gem: np.ndarray, level: np.ndarray) -> None:
    """Turns the amulet's gem (`gem` marks its pixels, `level` how light each was) into dark glass with a
    golden crescent on it."""
    art[gem, :3] = ramp(level[gem], NIGHT).astype(np.uint8)
    x0, y0, x1, y1 = MOON_BOX
    for i, line in enumerate(MOON):
        for j, mark in enumerate(line):
            if mark == ".":
                continue
            top, bottom = (y0 + round((y1 - y0) * k / len(MOON)) for k in (i, i + 1))
            left, right = (x0 + round((x1 - x0) * k / len(line)) for k in (j, j + 1))
            art[top:bottom, left:right, :3] = {"o": (236, 182, 40), "w": (255, 240, 170)}[mark]


def make_map() -> None:
    rgb = np.asarray(Image.open(RAID_MAP).convert("RGB")).astype(float)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    level = light(rgb)
    # The green light, 0 to 1, soft so its glow on the stone turns with it: by how much greener a pixel is,
    # and by its share of it, so the dark greens in the sky count too.
    other = np.maximum(r, b)
    green = np.clip(np.maximum((g - other * 1.02) / 26, (g / np.maximum(other, 1) - 1.04) / 0.3), 0, 1)
    gold = ramp(
        level,
        [
            (0, (6, 4, 6)),
            (30, (44, 29, 16)),
            (60, (104, 68, 18)),
            (100, (176, 122, 28)),
            (150, (236, 182, 46)),
            (200, (253, 226, 128)),
            (255, (255, 255, 250)),
        ],
    )
    # The rest: the blue night a little warmer and lighter, toward the ivory of his cloak.
    stone = np.stack([level * 1.10 + 7, level * 1.02 + 4, level * 1.02 + 9], axis=-1)
    rest = rgb * 0.35 + stone * 0.65
    out = rest * (1 - green[..., None]) + gold * green[..., None]
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGB").save(MAP)


def check(numbers: dict[str, list[int]]) -> bool:
    """Whether heroes.json still names each recolored piece by its numbers on the picture."""
    config = json.loads(HEROES.read_text(encoding="utf-8"))
    fine = True
    for group, fighter in (("heroes", "EmperorGod"), ("enemies", "EmperorGodBoss")):
        listed = config[group][fighter].get("extraEffects", {}).get("ultimateEffects", {})
        for name, value in listed.items():
            ids = value if isinstance(value, list) else [value]
            if sorted(ids) != sorted(numbers.get(name, [])):
                print(f"{fighter}.{name}: heroes.json has {ids}, the picture has {numbers.get(name)}")
                fine = False
    return fine


def main() -> None:
    numbers = make_pieces()
    make_gear()
    make_map()
    if "--check" in sys.argv:
        print("OK: heroes.json matches the picture" if check(numbers) else "heroes.json doesn't match")
        return
    print(json.dumps(numbers))


if __name__ == "__main__":
    main()
