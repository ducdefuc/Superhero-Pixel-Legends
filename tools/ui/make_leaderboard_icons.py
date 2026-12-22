"""Generates the LEADERBOARD page's own board icons (docs/LEADERBOARD.md, LB2) in the style and
palette of `make_more_icons.py`. The other three boards use icons the game already has (Power,
Heroes, Summon).

Outputs (20x20 -> 80x80):
  src/assets/UI/icon_board_level.png     two rank-up chevrons
  src/assets/UI/icon_board_wave.png      a planted flag with an infinity sign: Infinite
  src/assets/UI/icon_board_playtime.png  a gold stopwatch
  build/leaderboard_icons_preview.png    all three on the page's button colors, for review

The ids go in `src/ReplicatedStorage/Features/UI/UiIcons.luau` (Boards) after uploading.
"""

from __future__ import annotations

from PIL import Image

from make_more_icons import OUT_DIR, ROOT, UPLOAD_SCALE, add_outline, make_grid, put, rect, render_icon

SIZE = 20
PREVIEW_PATH = ROOT / "build" / "leaderboard_icons_preview.png"


def rows(grid: list[list[str]]) -> list[str]:
    return add_outline(["".join(row) for row in grid])


def build_level() -> list[str]:
    grid = make_grid(SIZE, SIZE)
    for top in (2, 9):
        for x in range(3, 17):
            # How far down this column's piece of the chevron starts.
            drop = int(abs(x - 9.5))
            for depth, ch in enumerate("EEeeff"[1:] if top == 2 else "Eeeff"):
                put(grid, x, top + drop + depth, ch)
    # A clean ink gap between the two.
    for x in range(3, 17):
        put(grid, x, 9 + int(abs(x - 9.5)) - 1, "k")
    return rows(grid)


def build_wave() -> list[str]:
    grid = make_grid(SIZE, SIZE)
    # The pole and its knob.
    rect(grid, 4, 3, 4, 17, "s")
    rect(grid, 5, 3, 5, 17, "S")
    rect(grid, 4, 1, 5, 2, "y")
    put(grid, 4, 1, "Y")
    # The flag, rippling: each column a little lower or higher than the last.
    ripple = [0, 0, 1, 1, 1, 0, 0, -1, -1, 0, 0]
    for index, shift in enumerate(ripple):
        x = 6 + index
        for depth in range(9):
            ch = "c" if depth == 0 else ("B" if depth >= 7 or index in (4, 5) and depth > 5 else "b")
            put(grid, x, 3 + shift + depth, ch)
    # A swallow tail.
    for y, cut in ((5, 1), (6, 2), (7, 3), (8, 2), (9, 1)):
        for step in range(cut):
            put(grid, 16 - step, y, ".")
    # An infinity sign on it.
    for y, line in enumerate((".WW.WW.", "W..W..W", "W..W..W", ".WW.WW.")):
        for x, ch in enumerate(line):
            if ch != ".":
                put(grid, 7 + x, 5 + y, ch)
    # The ground it's planted in.
    rect(grid, 2, 17, 8, 18, "d")
    rect(grid, 3, 16, 3, 16, "d")
    rect(grid, 6, 16, 7, 16, "S")
    rect(grid, 2, 17, 5, 17, "S")
    return rows(grid)


def build_playtime() -> list[str]:
    grid = make_grid(SIZE, SIZE)
    middle_x, middle_y = 9.5, 11.5
    for y in range(SIZE):
        for x in range(SIZE):
            away = ((x - middle_x) ** 2 + (y - middle_y) ** 2) ** 0.5
            if away <= 5.0:
                put(grid, x, y, "s" if x + y > 23 else "W")
            elif away <= 7.2:
                lit = (x - middle_x) + (y - middle_y)
                put(grid, x, y, "Y" if lit < -6 else ("o" if lit > 6 else ("g" if lit > 2 else "y")))
    # The button on top.
    rect(grid, 9, 3, 10, 3, "o")
    rect(grid, 8, 1, 11, 2, "y")
    rect(grid, 8, 1, 10, 1, "Y")
    put(grid, 11, 2, "g")
    # Quarter marks and the hands.
    for x, y in ((9, 7), (10, 7), (9, 16), (10, 16), (5, 11), (5, 12), (14, 11), (14, 12)):
        put(grid, x, y, "S")
    for y in range(8, 13):
        put(grid, 9, y, "k")
        put(grid, 10, y, "k")
    for x in range(10, 14):
        put(grid, x, 12, "r")
    return rows(grid)


def main() -> None:
    icons = {"level": build_level(), "wave": build_wave(), "playtime": build_playtime()}
    preview = Image.new("RGBA", (3 * 180, 260), (18, 27, 52, 255))
    for index, (name, drawn) in enumerate(icons.items()):
        base = render_icon(name, drawn)
        path = OUT_DIR / f"icon_board_{name}.png"
        base.resize((SIZE * UPLOAD_SCALE, SIZE * UPLOAD_SCALE), Image.NEAREST).save(path)
        print(f"Wrote {path.name}")
        for row, color in enumerate(((54, 66, 96, 255), (250, 198, 52, 255))):
            preview.paste(color, (index * 180 + 5, row * 130 + 5, index * 180 + 175, row * 130 + 125))
            big = base.resize((100, 100), Image.NEAREST)
            preview.alpha_composite(big, (index * 180 + 8, row * 130 + 14))
            preview.alpha_composite(base.resize((40, 40), Image.NEAREST), (index * 180 + 122, row * 130 + 44))
    preview.save(PREVIEW_PATH)


if __name__ == "__main__":
    main()
