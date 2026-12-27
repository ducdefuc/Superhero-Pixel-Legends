"""Draw the hourglass countdown icons for an event from the game's own icon.

    python tools/events/make_countdown_icons.py

Writes 2_days.png, 1_day.png and now.png (1024x1024) to thumbnails/countdown. Put them on the game page by
hand in the Creator Dashboard; the normal icon is thumbnails/Roblox-Icon-Doom-1024.png.

The timer is white only, centred, and drawn in square blocks with no smoothing.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "thumbnails" / "Roblox-Icon-Doom-1024.png"
OUT = ROOT / "thumbnails" / "countdown"

SIZE = 1024
WHITE = (255, 255, 255)
# Square, his face in the middle, and it stops where the icon's logo starts.
CROP = (192, 0, 868, 676)
DIM = 0.36

HOURGLASS_CELL = 18
HOURGLASS_TOP = 96
TEXT_MIDDLE = 822
TEXT_WIDTH = 880
TEXT_CELL = 26

# 5 wide, 7 high, except the narrower 1 and the wider W and N.
GLYPHS = {
    "0": ["#####", "#####", "##.##", "##.##", "##.##", "#####", "#####"],
    "1": [".##.", "###.", "###.", ".##.", ".##.", "####", "####"],
    "2": ["#####", "#####", "...##", "#####", "##...", "#####", "#####"],
    "3": ["#####", "#####", "...##", ".####", "...##", "#####", "#####"],
    "4": ["##.##", "##.##", "##.##", "#####", "#####", "...##", "...##"],
    "5": ["#####", "#####", "##...", "#####", "...##", "#####", "#####"],
    "6": ["#####", "#####", "##...", "#####", "##.##", "#####", "#####"],
    "7": ["#####", "#####", "...##", "..###", "..##.", "..##.", "..##."],
    "8": ["#####", "#####", "##.##", "#####", "##.##", "#####", "#####"],
    "9": ["#####", "#####", "##.##", "#####", "...##", "#####", "#####"],
    "A": [".###.", "#####", "##.##", "##.##", "#####", "##.##", "##.##"],
    "D": ["####.", "#####", "##.##", "##.##", "##.##", "#####", "####."],
    "H": ["##.##", "##.##", "##.##", "#####", "#####", "##.##", "##.##"],
    "N": ["##..##", "###.##", "######", "######", "##.###", "##..##", "##..##"],
    "O": [".###.", "#####", "##.##", "##.##", "##.##", "#####", ".###."],
    "R": ["####.", "#####", "##.##", "####.", "#####", "##.##", "##.##"],
    "S": [".####", "#####", "##...", "#####", "...##", "#####", "####."],
    "U": ["##.##", "##.##", "##.##", "##.##", "##.##", "#####", ".###."],
    "W": ["##...##", "##...##", "##.#.##", "##.#.##", "#######", "###.###", "##...##"],
    "Y": ["##.##", "##.##", "#####", ".###.", ".###.", ".###.", ".###."],
}

# The hourglass in blocks, 23 wide: a cap, the top bulb, the neck, the bottom bulb, a cap.
CAP = 11  # half widths, not counting the middle block
BULB = [9, 9, 9, 9, 9, 8, 8, 7, 6, 5, 4, 3]  # outside of the glass, rim to neck
WALL = 2
CAP_ROWS = 3


def backdrop() -> Image.Image:
    """The part of the icon above its logo, dark enough for white to stand out."""
    base = Image.open(BASE).convert("RGB").crop(CROP).resize((SIZE, SIZE), Image.BICUBIC)
    return ImageEnhance.Brightness(base).enhance(DIM)


def text_mask(text: str) -> Image.Image:
    widths = [3 if c == " " else len(GLYPHS[c][0]) + 1 for c in text]
    grid = Image.new("L", (sum(widths) - 1, 7), 0)
    x = 0
    for c, width in zip(text, widths):
        for y, row in enumerate(GLYPHS.get(c, [])):
            for dx, on in enumerate(row):
                if on == "#":
                    grid.putpixel((x + dx, y), 255)
        x += width
    cell = min(TEXT_CELL, TEXT_WIDTH // grid.width)
    return grid.resize((grid.width * cell, grid.height * cell), Image.NEAREST)


def hourglass_mask(left: float) -> Image.Image:
    """The hourglass with `left` (1 to 0) of the sand still on top."""
    halves = [*BULB, 2, *BULB[::-1]]
    height = len(halves) + CAP_ROWS * 2
    grid = Image.new("L", (CAP * 2 + 1, height), 0)

    def put(x: int, y: int) -> None:
        grid.putpixel((CAP + x, y), 255)

    for y in (*range(CAP_ROWS), *range(height - CAP_ROWS, height)):
        # The outer corners are cut, so the caps look rounded.
        half = CAP - 1 if y in (0, height - 1) else CAP
        for x in range(-half, half + 1):
            put(x, y)
    for i, half in enumerate(halves):
        for x in range(half - WALL + 1, half + 1):
            put(x, CAP_ROWS + i)
            put(-x, CAP_ROWS + i)

    # Sand keeps one block clear of the glass. It's counted in blocks, so what leaves the top
    # arrives at the bottom.
    def sand_half(half: int) -> int:
        return half - WALL - 1

    top = [
        (x, CAP_ROWS + i)
        for i, half in enumerate(BULB)
        if i >= 3
        for x in range(-sand_half(half), sand_half(half) + 1)
    ]
    # Lowest row last to go; within a row the middle goes first, so the surface dips.
    top.sort(key=lambda c: (-c[1], -abs(c[0])))
    keep = round(len(top) * left)
    for x, y in top[:keep]:
        put(x, y)

    floor = height - CAP_ROWS - 2
    pile = [
        (x, floor - i)
        for i, half in enumerate(BULB[1:])
        for x in range(-sand_half(half), sand_half(half) + 1)
    ]
    # A heap: the middle fills before the sides.
    pile.sort(key=lambda c: (floor - c[1] + abs(c[0]) * 0.5, abs(c[0])))
    for x, y in pile[: len(top) - keep]:
        put(x, y)
    if 0 < left < 1:
        for y in range(CAP_ROWS + len(BULB) - 1, floor + 1):
            put(0, y)
    return grid.resize((grid.width * HOURGLASS_CELL, grid.height * HOURGLASS_CELL), Image.NEAREST)


def icon(text: str, left: float) -> Image.Image:
    canvas = backdrop()
    glass = hourglass_mask(left)
    canvas.paste(WHITE, ((SIZE - glass.width) // 2, HOURGLASS_TOP), glass)
    label = text_mask(text)
    canvas.paste(WHITE, ((SIZE - label.width) // 2, TEXT_MIDDLE - label.height // 2), label)
    return canvas


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    icon("2 DAYS", 1.0).save(OUT / "2_days.png")
    icon("1 DAY", 0.5).save(OUT / "1_day.png")
    icon("NOW", 0.0).save(OUT / "now.png")
    print(f"wrote 2_days.png, 1_day.png and now.png to {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
