"""Generates the arena's icons (docs/ARENA.md) in the style and palette of `make_more_icons.py`.

Outputs (20x20 -> 80x80):
  src/assets/UI/icon_arena_token.png    a steel-blue coin with crossed swords: ARENA TOKENS
  src/assets/UI/icon_arena_ticket.png   a crimson ticket with a gold star: a fight
  build/arena_icons_preview.png         both on the colors they sit on, for review

The ids go in `src/ReplicatedStorage/Features/UI/UiIcons.luau` (Arena) after uploading.
"""

from __future__ import annotations

from PIL import Image

from make_more_icons import OUT_DIR, ROOT, UPLOAD_SCALE, add_outline, make_grid, put, rect, render_icon

SIZE = 20
PREVIEW_PATH = ROOT / "build" / "arena_icons_preview.png"


def rows(grid: list[list[str]]) -> list[str]:
    return add_outline(["".join(row) for row in grid])


def build_token() -> list[str]:
    grid = make_grid(SIZE, SIZE)
    middle = 9.5
    for y in range(SIZE):
        for x in range(SIZE):
            away = ((x - middle) ** 2 + (y - middle) ** 2) ** 0.5
            lit = (x - middle) + (y - middle)
            if away <= 6.4:
                put(grid, x, y, "b" if lit < 3 else "B")
            elif away <= 8.7:
                put(grid, x, y, "W" if lit < -8 else ("s" if lit < -2 else ("S" if lit < 6 else "d")))
    # Two crossed swords: steel blades up, gold hilts down.
    for step in range(8):
        x, y = 13 - step, 5 + step
        put(grid, x, y, "W")
        put(grid, x + 1, y, "s")
    for step in range(8):
        x, y = 6 + step, 5 + step
        put(grid, x, y, "W")
        put(grid, x - 1, y, "s")
    for x, y in ((5, 11), (6, 12), (7, 13), (14, 11), (13, 12), (12, 13)):
        put(grid, x, y, "y")
    for x, y in ((5, 14), (14, 14)):
        put(grid, x, y, "g")
    for x, y in ((6, 13), (13, 13)):
        put(grid, x, y, "Y")
    return rows(grid)


def build_ticket() -> list[str]:
    grid = make_grid(SIZE, SIZE)
    rect(grid, 1, 5, 18, 14, "r")
    rect(grid, 1, 5, 18, 5, "R")
    rect(grid, 1, 13, 18, 14, "m")
    # Bitten sides, and the line it tears along.
    for y in (9, 10):
        put(grid, 1, y, ".")
        put(grid, 18, y, ".")
    for y in range(6, 14, 2):
        put(grid, 14, y, "M")
    # A gold star.
    star = (
        "...Y...",
        "...y...",
        "yyyyyyy",
        ".yyyyy.",
        "..yyy..",
        ".gg.gg.",
        ".g...g.",
    )
    for y, line in enumerate(star):
        for x, ch in enumerate(line):
            if ch != ".":
                put(grid, 4 + x, 6 + y, ch)
    for y in (8, 10, 12):
        put(grid, 16, y, "Y")
    return rows(grid)


def main() -> None:
    icons = {"token": build_token(), "ticket": build_ticket()}
    preview = Image.new("RGBA", (2 * 180, 260), (18, 27, 52, 255))
    for index, (name, drawn) in enumerate(icons.items()):
        base = render_icon(name, drawn)
        path = OUT_DIR / f"icon_arena_{name}.png"
        base.resize((SIZE * UPLOAD_SCALE, SIZE * UPLOAD_SCALE), Image.NEAREST).save(path)
        print(f"Wrote {path.name}")
        for row, color in enumerate(((24, 34, 66, 255), (36, 150, 84, 255))):
            preview.paste(color, (index * 180 + 5, row * 130 + 5, index * 180 + 175, row * 130 + 125))
            preview.alpha_composite(base.resize((100, 100), Image.NEAREST), (index * 180 + 8, row * 130 + 14))
            preview.alpha_composite(base.resize((40, 40), Image.NEAREST), (index * 180 + 122, row * 130 + 44))
    preview.save(PREVIEW_PATH)


if __name__ == "__main__":
    main()
