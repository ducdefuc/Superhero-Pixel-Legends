"""Draws the pieces of Act 2's gear ability scenes that no sheet has (docs/GEAR_PLAN.md, "Story Act 2").

Each belongs to the boss whose Mythic plays it, in the colors of that Mythic's picture:

- Klav (White Noise): a wall of white sound, and a patch of static.
- Mpaku (Godpeak Falls): a crystal mountain peak, tip down, and a gust of snow.
- Death Monger (Daybreak): a half-disc sun with its rays.
- Whip Hero (Whiplash): an electric whip, and the coil it leaves round an enemy.
- Phantom (Cut the World): the long rift the cut opens.
- Red Dynamo (Crimson Curtain): one armor plate, which the curtain repeats.

Everything is drawn on a grid of art pixels three sheet pixels wide, the size the sheets' own pixels
are. The sprite cut takes the pieces in through each boss's `extraEffects` (tools/sprites/heroes.json).

    python tools/gear/draw_pieces.py             draws the pictures
    python tools/gear/draw_pieces.py config      also writes their extraEffects into heroes.json
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "src" / "assets" / "Story_Mode" / "Act_2" / "Ability_Scenes"
PIXEL = 3  # sheet pixels per art pixel
GAP = 8  # art pixels between two pieces of one picture

Color = tuple[int, int, int]


def canvas(width: int, height: int) -> np.ndarray:
    return np.zeros((height, width, 4), dtype=np.uint8)


def paint(art: np.ndarray, mask: np.ndarray, color: Color) -> None:
    art[mask] = (*color, 255)


def outline(art: np.ndarray, color: Color) -> None:
    """A one-art-pixel outline round everything drawn (8 neighbours), as the sheets outline their pieces."""
    solid = art[:, :, 3] > 0
    padded = np.pad(solid, 1)
    grown = padded.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            grown |= np.roll(np.roll(padded, dy, 0), dx, 1)
    paint(art, grown[1:-1, 1:-1] & ~solid, color)


def polygon(size: tuple[int, int], points: list[tuple[float, float]]) -> np.ndarray:
    """The art pixels inside a polygon."""
    image = Image.new("L", size, 0)
    ImageDraw.Draw(image).polygon(points, fill=255)
    return np.asarray(image) > 0


# Klav: White Noise. The cannon's white chamber and cyan glow.
SOUND = {"outline": (16, 34, 58), "deep": (62, 150, 214), "cyan": (140, 216, 250), "pale": (214, 242, 255), "white": (255, 255, 255)}


def wall() -> np.ndarray:
    """Three crescents of sound, one behind the other, the front one the tallest."""
    width, height = 44, 88
    art = canvas(width, height)
    y, x = np.mgrid[0:height, 0:width]
    middle = (height - 1) / 2
    for right, half, thick in ((14, 23, 5), (27, 33, 6), (41, 42, 7)):
        # A crescent: inside a tall ellipse whose right edge is at `right`, outside the same one moved left.
        across = half * 0.42
        inside = ((x - (right - across)) / across) ** 2 + ((y - middle) / half) ** 2 <= 1
        cut = ((x - (right - across - thick)) / across) ** 2 + ((y - middle) / half) ** 2 <= 1
        crescent = inside & ~cut & (x > right - across)
        paint(art, crescent, SOUND["cyan"])
        # From the back edge to the front: deep, cyan, pale, white.
        for shift, color in ((thick - 1, "deep"), (thick - 2, "cyan"), (thick / 2, "pale"), (1.6, "white")):
            band = ((x - (right - across - shift)) / across) ** 2 + ((y - middle) / half) ** 2 > 1
            paint(art, crescent & band, SOUND[color])
    outline(art, SOUND["outline"])
    return art


def static() -> np.ndarray:
    """A patch of television static: short blocks in uneven rows, bright ones over dark ones."""
    width, height = 40, 26
    art = canvas(width, height)
    rng = np.random.default_rng(7)
    colors = [(255, 255, 255), (214, 242, 255), (140, 216, 250), (150, 160, 184), (92, 100, 128), (24, 28, 46)]
    for row in range(0, height, 2):
        # Rows are longest in the middle and jump left and right.
        share = 1 - abs(row - height / 2) / (height / 2)
        reach = int(6 + 13 * math.sqrt(max(share, 0)))
        jump = int(rng.integers(-3, 4))
        x = width // 2 - reach + jump
        while x < width // 2 + reach + jump:
            length = int(rng.integers(1, 6))
            if rng.random() < 0.82:
                color = colors[int(rng.choice(len(colors), p=[0.3, 0.2, 0.16, 0.14, 0.1, 0.1]))]
                left, right = max(x, 0), min(x + length, width)
                if left < right:
                    art[row : row + 2, left:right] = (*color, 255)
            x += length
    return art


# Mpaku: Godpeak Falls. The cleaver's crystal and its carved stone.
ICE = {"outline": (18, 34, 66), "dark": (44, 92, 160), "mid": (86, 154, 214), "blue": (142, 204, 242), "pale": (200, 234, 252), "white": (250, 254, 255)}
STONE = {"dark": (56, 58, 74), "mid": (92, 94, 112), "light": (136, 138, 154), "snow": (236, 244, 252)}


def peak() -> np.ndarray:
    """A mountain of crystal broken off at its foot, turned over: carved stone above, the point below."""
    width, height = 76, 100
    size = (width, height)
    art = canvas(width, height)
    # Drawn standing up, then turned over. Each spire is a left face, a right face and a lit ridge.
    spires = [
        # foot left, foot right, tip x, tip y, ridge foot x
        (3, 24, 9, 50, 11),
        (54, 74, 68, 46, 65),
        (4, 42, 20, 27, 22),
        (36, 73, 58, 21, 54),
        (13, 64, 38, 2, 40),
    ]
    foot = 80
    for left, right, tip_x, tip_y, ridge in spires:
        paint(art, polygon(size, [(left, foot), (tip_x, tip_y), (ridge, foot)]), ICE["blue"])
        paint(art, polygon(size, [(ridge, foot), (tip_x, tip_y), (right, foot)]), ICE["mid"])
        # The left face catches the light near its edge, the right one darkens toward its own.
        paint(art, polygon(size, [(left, foot), (tip_x, tip_y), (left + (ridge - left) * 0.45, foot)]), ICE["pale"])
        paint(art, polygon(size, [(right - (right - ridge) * 0.4, foot), (tip_x, tip_y), (right, foot)]), ICE["dark"])
        # A white glint down the ridge.
        for step in range(tip_y + 2, foot, 1):
            share = (step - tip_y) / (foot - tip_y)
            column = round(tip_x + (ridge - tip_x) * share)
            if share < 0.55 or step % 9 < 5:
                art[step, column] = (*ICE["white"], 255)
        # An outline between spires, so each reads as its own.
        edge = Image.new("L", size, 0)
        ImageDraw.Draw(edge).line([(left, foot), (tip_x, tip_y), (right, foot)], fill=255)
        paint(art, np.asarray(edge) > 0, ICE["outline"])
    # The stone it broke away from: a jagged band with a carved line, snow along the break.
    top = [(2, 80), (8, 74), (16, 79), (24, 73), (33, 78), (42, 72), (51, 78), (60, 73), (68, 79), (74, 76)]
    paint(art, polygon(size, [*top, (72, 92), (62, 97), (50, 93), (38, 98), (26, 93), (14, 97), (4, 91)]), STONE["mid"])
    paint(art, polygon(size, [(38, 79), *top[5:], (72, 92), (62, 97), (50, 93), (38, 98)]), STONE["dark"])
    for x in range(6, 71):
        level = 85 + (1 if (x // 6) % 2 else 0)
        art[level, x] = (*STONE["light"], 255)
        if x % 12 in (3, 4, 5):
            art[level + 3, x] = (*STONE["light"], 255)
    solid = art[:, :, 3] > 0
    for x in range(width):
        rows = np.flatnonzero(solid[:, x])
        if len(rows) and rows[-1] >= 90:
            art[rows[-1] - 1 : rows[-1] + 1, x] = (*STONE["snow"], 255)
    art = np.ascontiguousarray(art[::-1])
    outline(art, ICE["outline"])
    return art


def snow() -> np.ndarray:
    """A gust: long wavy streaks that taper at both ends, with flakes riding in it."""
    width, height = 112, 56
    art = canvas(width, height)
    rng = np.random.default_rng(3)
    streaks = [(4, 92, 10, 1.6), (18, 108, 19, 2.4), (0, 74, 28, 2.0), (30, 110, 36, 2.6), (10, 88, 45, 1.8)]
    for start, end, level, thick in streaks:
        for x in range(start, end):
            share = (x - start) / (end - start)
            y = level + 2.6 * math.sin(share * math.pi * 2.1 + level)
            half = thick * math.sin(share * math.pi) ** 0.7
            for row in range(math.floor(y - half), math.ceil(y + half) + 1):
                if 0 <= row < height and abs(row - y) <= half:
                    near = abs(row - y) <= half * 0.45
                    art[row, x] = (*((248, 252, 255) if near else (190, 218, 244)), 255)
    for _ in range(26):
        x, y = int(rng.integers(3, width - 3)), int(rng.integers(3, height - 3))
        color = (255, 255, 255, 255) if rng.random() < 0.7 else (206, 230, 250, 255)
        art[y, x - 1 : x + 2] = color
        art[y - 1 : y + 2, x] = color
    return art


# Death Monger: Daybreak. The spear's gold.
SUN = {"outline": (92, 42, 10), "rim": (226, 120, 24), "orange": (248, 164, 40), "gold": (255, 206, 76), "light": (255, 234, 142), "core": (255, 250, 220)}


def dawn() -> np.ndarray:
    """The upper half of a sun on the horizon, with long and short rays."""
    width, height = 156, 80
    size = (width, height)
    art = canvas(width, height)
    cx, cy = width / 2 - 0.5, height - 1
    for index in range(13):
        angle = math.pi * index / 12
        long = index % 2 == 0
        length, spread = (76, 0.075) if long else (60, 0.055)
        tip = (cx - math.cos(angle) * length, cy - math.sin(angle) * length)
        base = [(cx - math.cos(angle + s) * 40, cy - math.sin(angle + s) * 40) for s in (-spread, spread)]
        paint(art, polygon(size, [base[0], tip, base[1]]), SUN["orange"] if long else SUN["rim"])
        middle = (cx - math.cos(angle) * length * 0.86, cy - math.sin(angle) * length * 0.86)
        inner = [(cx - math.cos(angle + s) * 40, cy - math.sin(angle + s) * 40) for s in (-spread / 2.4, spread / 2.4)]
        paint(art, polygon(size, [inner[0], middle, inner[1]]), SUN["gold"])
    y, x = np.mgrid[0:height, 0:width]
    distance = np.hypot(x - cx, y - cy)
    paint(art, distance <= 38, SUN["outline"])
    for radius, color in ((37, "rim"), (34.5, "orange"), (30, "gold"), (23, "light"), (15, "core")):
        paint(art, distance <= radius, SUN[color])
    outline(art, SUN["outline"])
    # Flat on the horizon: no outline under it.
    return art


# Whip Hero: Whiplash. The arcs between the gauntlets.
BOLT = {"outline": (10, 22, 62), "blue": (30, 108, 232), "cyan": (92, 202, 255), "white": (240, 252, 255)}


def stroke(art: np.ndarray, points: list[tuple[float, float]], widths: list[tuple[float, str]]) -> None:
    """A line through the points, drawn once per (half width, color), widest first."""
    height, width = art.shape[:2]
    y, x = np.mgrid[0:height, 0:width]
    distance = np.full((height, width), np.inf)
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        dx, dy = bx - ax, by - ay
        length = dx * dx + dy * dy or 1
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / length, 0, 1)
        distance = np.minimum(distance, np.hypot(x - (ax + t * dx), y - (ay + t * dy)))
    for half, color in widths:
        paint(art, distance <= half, BOLT[color])


def whip() -> np.ndarray:
    """An electric lash pointing right: a curve that tightens toward a bright tip, with sparks off it."""
    width, height = 118, 34
    art = canvas(width, height)
    middle = height / 2
    points = []
    for step in range(60):
        share = step / 59
        swing = 10.5 * (1 - share) ** 0.8 * math.sin(share * math.pi * 2.6 + 0.35)
        points.append((4 + share * 106, middle + swing))
    # Sparks fork off the outside of each bend.
    for at, dx, dy in ((9, 6, -8), (22, 7, 8), (34, 6, -7), (46, 6, 6)):
        ax, ay = points[at]
        stroke(art, [(ax, ay), (ax + dx * 0.5, ay + dy * 0.45), (ax + dx * 0.4, ay + dy * 0.7), (ax + dx, ay + dy)], [(1.1, "blue"), (0.5, "cyan")])
    stroke(art, points, [(2.7, "blue"), (1.8, "cyan"), (0.8, "white")])
    y, x = np.mgrid[0:height, 0:width]
    tip = np.abs(x - points[-1][0]) / 1.5 + np.abs(y - points[-1][1])
    paint(art, tip <= 4.4, BOLT["cyan"])
    paint(art, tip <= 2.6, BOLT["white"])
    outline(art, BOLT["outline"])
    return art


def coil() -> np.ndarray:
    """Three loops of the lash round a body: the front of each loop bright, its back thin and dark."""
    width, height = 60, 58
    art = canvas(width, height)
    cx = width / 2 - 0.5
    for level, reach, tilt in ((14, 23, 3), (29, 26, -3), (44, 22, 3)):
        back, front = [], []
        for step in range(33):
            angle = math.pi * step / 32
            x = cx - math.cos(angle) * reach
            lean = tilt * (x - cx) / reach
            back.append((x, level - 6 * math.sin(angle) + lean))
            front.append((x, level + 7 * math.sin(angle) + lean))
        stroke(art, back, [(1.0, "blue")])
        stroke(art, front, [(2.6, "blue"), (1.7, "cyan"), (0.8, "white")])
    outline(art, BOLT["outline"])
    return art


# Phantom: Cut the World. The blade's cyan crack and purple edge.
RIFT = {"outline": (20, 8, 40), "purple": (168, 74, 246), "violet": (98, 34, 176), "cyan": (84, 232, 246), "white": (248, 252, 255), "void": (14, 6, 30)}


def rift() -> np.ndarray:
    """A tear across the screen: jagged edges, cyan above and purple below, the dark showing through."""
    width, height = 236, 30
    art = canvas(width, height)
    rng = np.random.default_rng(11)
    middle = height / 2
    upper, lower = [], []
    corners = np.linspace(0, width - 1, 24)
    tops = [middle - 9.5 * math.sin(math.pi * i / 23) ** 0.6 * (0.55 + 0.45 * rng.random()) for i in range(24)]
    bottoms = [middle + 9.5 * math.sin(math.pi * i / 23) ** 0.6 * (0.55 + 0.45 * rng.random()) for i in range(24)]
    upper = np.interp(np.arange(width), corners, tops)
    lower = np.interp(np.arange(width), corners, bottoms)
    for x in range(width):
        top, bottom = upper[x], lower[x]
        for row in range(math.floor(top), math.ceil(bottom) + 1):
            if not 0 <= row < height or row < top - 0.5 or row > bottom + 0.5:
                continue
            down, up = row - top, bottom - row
            if bottom - top < 2.2 or min(down, up) < 1:
                color = RIFT["white"]
            elif down < 2.4:
                color = RIFT["cyan"]
            elif up < 2.4:
                color = RIFT["purple"]
            elif up < 4:
                color = RIFT["violet"]
            else:
                color = RIFT["void"]
            art[row, x] = (*color, 255)
    for _ in range(16):
        x = int(rng.integers(40, width - 40))
        row = int(rng.integers(math.ceil(upper[x]) + 3, max(math.ceil(upper[x]) + 4, math.floor(lower[x]) - 3)))
        if tuple(art[row, x][:3]) == RIFT["void"]:
            art[row, x] = (*(RIFT["white"] if rng.random() < 0.5 else RIFT["cyan"]), 255)
    outline(art, RIFT["outline"])
    return art


# Red Dynamo: Crimson Curtain. The armor's skirt plates.
PLATE = {"outline": (34, 8, 14), "dark": (112, 18, 30), "red": (176, 34, 42), "light": (220, 66, 62), "shine": (250, 150, 130), "gold": (246, 184, 60), "deepGold": (178, 110, 26), "paleGold": (255, 226, 140)}


def plate() -> np.ndarray:
    """One plate of the curtain: a rounded point at the bottom, gold along its edge, a rivet on top."""
    width, height = 34, 36
    size = (width, height)
    art = canvas(width, height)
    shape = polygon(size, [(2, 2), (31, 2), (31, 21), (26, 28), (16.5, 33), (7, 28), (2, 21)])
    inner = polygon(size, [(5, 5), (28, 5), (28, 20), (24, 25.5), (16.5, 29.5), (9, 25.5), (5, 20)])
    paint(art, shape, PLATE["gold"])
    y, x = np.mgrid[0:height, 0:width]
    paint(art, shape & ((x > 27) | (y > 26)), PLATE["deepGold"])
    paint(art, shape & (y <= 2), PLATE["paleGold"])
    paint(art, inner, PLATE["red"])
    paint(art, inner & (x >= 17), PLATE["dark"])
    paint(art, inner & (x >= 14) & (x <= 18), PLATE["light"])
    paint(art, inner & (y <= 7) & (x < 24), PLATE["light"])
    paint(art, inner & (x >= 7) & (x <= 9) & (y >= 8) & (y <= 18), PLATE["shine"])
    paint(art, np.hypot(x - 16.5, y - 9.5) <= 3.2, PLATE["deepGold"])
    paint(art, np.hypot(x - 16, y - 9) <= 2.1, PLATE["paleGold"])
    outline(art, PLATE["outline"])
    return art


# Each boss's picture: its pieces side by side.
PICTURES = {
    "Klav": {"wall": wall, "static": static},
    "MpakuBoss": {"peak": peak, "snow": snow},
    "DeathMongerBoss": {"dawn": dawn},
    "WhipHero": {"whip": whip, "coil": coil},
    "Phantom": {"rift": rift},
    "RedDynamo": {"plate": plate},
}
FILES = {
    "Klav": "white_noise.png",
    "MpakuBoss": "godpeak_falls.png",
    "DeathMongerBoss": "daybreak.png",
    "WhipHero": "whiplash.png",
    "Phantom": "cut_the_world.png",
    "RedDynamo": "crimson_curtain.png",
}


def trimmed(art: np.ndarray) -> np.ndarray:
    rows, columns = np.flatnonzero(art[:, :, 3].any(1)), np.flatnonzero(art[:, :, 3].any(0))
    return art[rows[0] : rows[-1] + 1, columns[0] : columns[-1] + 1]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    boxes: dict[str, dict[str, tuple[int, int, int, int]]] = {}
    for boss, pieces in PICTURES.items():
        arts = {name: trimmed(draw()) for name, draw in pieces.items()}
        width = sum(art.shape[1] for art in arts.values()) + GAP * (len(arts) + 1)
        height = max(art.shape[0] for art in arts.values()) + GAP * 2
        sheet = canvas(width, height)
        x = GAP
        boxes[boss] = {}
        for name, art in arts.items():
            sheet[GAP : GAP + art.shape[0], x : x + art.shape[1]] = art
            boxes[boss][name] = (x * PIXEL, GAP * PIXEL, art.shape[1] * PIXEL, art.shape[0] * PIXEL)
            x += art.shape[1] + GAP
        picture = Image.fromarray(sheet, "RGBA").resize((width * PIXEL, height * PIXEL), Image.NEAREST)
        picture.save(OUT / FILES[boss])
        print(FILES[boss], {name: box[2:] for name, box in boxes[boss].items()})
    if sys.argv[1:] == ["config"]:
        write_config(boxes)


def write_config(boxes: dict[str, dict[str, tuple[int, int, int, int]]]) -> None:
    """Each boss's extraEffects in heroes.json: the part ids inside each piece's box, and the height that
    keeps an art pixel three sheet pixels tall."""
    sys.path.insert(0, str(ROOT / "tools" / "sprites"))
    import build  # the sprite cut, for its part numbering

    path = ROOT / "tools" / "sprites" / "heroes.json"
    text = path.read_text(encoding="utf8")
    config = json.loads(text)
    for boss, pieces in boxes.items():
        fighter = config["enemies"][boss]
        source = OUT / FILES[boss]
        spec = {"source": source.relative_to(ROOT).as_posix(), "alpha": 128, "dilate": 1, "ultimateEffects": {}, "ultimateEffectHeights": {}}
        rgba = build.load_rgba(str(source))
        labels, _ = build.label_parts(rgba, spec["alpha"], spec["dilate"])
        body = config["pixelGrid"]["heroHeight"] * fighter.get("displayScale", 1.0)
        for name, (x, y, width, height) in pieces.items():
            inside = labels[y : y + height, x : x + width]
            ids = sorted(int(i) for i in np.unique(inside) if i > 0)
            spec["ultimateEffects"][name] = ids[0] if len(ids) == 1 else ids
            spec["ultimateEffectHeights"][name] = round(height / body, 4)
        fighter["extraEffects"] = spec
    path.write_text(json.dumps(config, indent=2, ensure_ascii=False) + ("\n" if text.endswith("\n") else ""), encoding="utf8", newline="\n")
    print("wrote extraEffects for", ", ".join(boxes))


if __name__ == "__main__":
    main()
