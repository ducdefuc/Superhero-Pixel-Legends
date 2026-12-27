"""Draws the Lucky Recruit, the BAG item that pays for an INFINITY recruit (docs/MONETIZATION.md): a
four-leaf clover in the Infinity Gem's rainbow, with the ink outline of `make_more_icons.py`.

Outputs:
  src/assets/UI/icon_lucky_recruit.png   20x20 -> 80x80
  build/lucky_icon_preview.png           big, on a BAG tile's size and on a price's, next to its neighbors

The id goes in `src/ReplicatedStorage/Features/UI/UiIcons.luau` (LuckyRecruit) after uploading.
"""

from __future__ import annotations

from PIL import Image

from make_more_icons import OUT_DIR, PALETTE, ROOT, UPLOAD_SCALE
from make_shop_icons import RAINBOW_HUES, hue_rgba

SIZE = 20
# The top left of the 2x2 heart the leaves meet at.
MIDDLE = 9
PREVIEW_PATH = ROOT / "build" / "lucky_icon_preview.png"

# One leaf, its tip down; the other three are this one turned.
LEAF = [
    ".##..##.",
    "########",
    "########",
    "########",
    ".######.",
    "..####..",
    "...##...",
]
SPARKLE = [(17, 1), (16, 2), (17, 2), (18, 2), (17, 3), (2, 16), (1, 17), (2, 17), (3, 17), (2, 18)]


def leaves() -> set[tuple[int, int]]:
    points = set()
    for y, row in enumerate(LEAF):
        for x, key in enumerate(row):
            if key == "#":
                across = MIDDLE + 1 + x - len(row) // 2
                away = len(LEAF) - y
                points |= {
                    (across, MIDDLE - away),
                    (across, MIDDLE + 1 + away),
                    (MIDDLE - away, across),
                    (MIDDLE + 1 + away, across),
                }
    return points


def tone(x: int, y: int, points: set[tuple[int, int]]) -> int:
    """0 (light, at the top left of a leaf) to 3 (dark, at its foot)."""
    up, left = (x, y - 1) in points, (x - 1, y) in points
    down, right = (x, y + 1) in points, (x + 1, y) in points
    if not up and not left:
        return 0
    if not up:
        return 1 if right else 2
    if not left:
        return 1
    if not down or not right:
        return 3
    return 2 if (x, y + 2) not in points or (x + 2, y) not in points else 1


def render() -> Image.Image:
    image = Image.new("RGBA", (SIZE, SIZE))
    points = leaves()
    for x, y in points:
        # The gem's rainbow, from the top left to the bottom right.
        band = int((x + y * 0.45 - 3) / 22 * len(RAINBOW_HUES))
        hue = RAINBOW_HUES[min(len(RAINBOW_HUES) - 1, max(0, band))]
        image.putpixel((x, y), hue_rgba(hue, tone(x, y, points)))
    for x in (MIDDLE, MIDDLE + 1):
        for y in (MIDDLE, MIDDLE + 1):
            image.putpixel((x, y), PALETTE["W"] if x + y < 2 * MIDDLE + 2 else PALETTE["Y"])
    inked = image.copy()
    for y in range(SIZE):
        for x in range(SIZE):
            if image.getpixel((x, y))[3] == 0 and any(
                0 <= x + dx < SIZE and 0 <= y + dy < SIZE and image.getpixel((x + dx, y + dy))[3]
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
            ):
                inked.putpixel((x, y), PALETTE["k"])
    for point in SPARKLE:
        inked.putpixel(point, PALETTE["W"])
    return inked


def main() -> None:
    icon = render()
    path = OUT_DIR / "icon_lucky_recruit.png"
    icon.resize((SIZE * UPLOAD_SCALE, SIZE * UPLOAD_SCALE), Image.NEAREST).save(path)
    print(f"Wrote {path.name}")

    neighbors = [
        Image.open(OUT_DIR / f"icon_{name}.png").convert("RGBA")
        for name in ("mythic_token", "emblem", "infinity_gem", "arena_ticket")
    ]
    preview = Image.new("RGBA", (900, 330), (40, 30, 84, 255))
    preview.alpha_composite(icon.resize((280, 280), Image.NEAREST), (20, 25))
    for index, picture in enumerate([icon, *neighbors]):
        for row, side in enumerate((100, 24)):
            shape = (side, round(side * picture.height / picture.width))
            preview.alpha_composite(picture.resize(shape, Image.NEAREST), (330 + index * 112, 60 + row * 150))
    preview.save(PREVIEW_PATH)


if __name__ == "__main__":
    main()
