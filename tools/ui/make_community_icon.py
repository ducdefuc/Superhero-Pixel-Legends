"""The community popup's picture (Client/More/CommunityInvite): a chat bubble holding a secret, a gold "?".

Drawn with the palette and outline of make_more_icons.py. It mustn't show or name another platform:
Roblox only lets a game say "join our community server, link on our game's page" (docs/COMMUNITY.md).

Outputs:
  src/assets/UI/icon_community.png   48x44 -> 192x176; its id goes in UiIcons.Community after uploading
  build/community_icon_preview.png   the same, bigger, on the popup's background
"""

from __future__ import annotations

from PIL import Image

from make_more_icons import OUT_DIR, ROOT, UPLOAD_SCALE, add_outline, make_grid, put, rect, render_icon

W, H = 48, 44

QUESTION = [
    ".yyyyyy.",
    "yyyyyyyy",
    "yyy..yyy",
    ".....yyy",
    "....yyy.",
    "...yyy..",
    "...yyy..",
    "........",
    "...yyy..",
    "...yyy..",
]


def bubble(g, x0, y0, x1, y1, light, main, mid, deep):
    """A rounded box, lit from the top left."""
    for y in range(y0, y1 + 1):
        edge = min(y - y0, y1 - y)
        inset = {0: 3, 1: 1, 2: 1}.get(edge, 0)
        share = (y - y0) / (y1 - y0)
        rect(g, x0 + inset, y, x1 - inset, y, main if share < 0.55 else mid)
    rect(g, x0 + 3, y0, x1 - 3, y0, light)
    rect(g, x0 + 1, y0 + 1, x0 + 3, y0 + 1, light)
    rect(g, x0, y0 + 3, x0, y0 + 9, light)
    rect(g, x0 + 3, y1, x1 - 3, y1, deep)
    rect(g, x1, y0 + 9, x1, y1 - 3, deep)
    rect(g, x1 - 2, y1 - 1, x1 - 1, y1 - 1, deep)


def build() -> list[str]:
    # The answer behind it: a small cyan bubble with three dots, its tail to the right.
    back = make_grid(W, H)
    bubble(back, 26, 22, 45, 36, "C", "c", "b", "B")
    for step in range(4):
        rect(back, 39 + step, 37 + step, 43, 37 + step, "b" if step < 2 else "B")
    for x in (30, 35, 40):
        rect(back, x, 32, x + 1, 33, "W")
    back = [list(row) for row in add_outline(["".join(row) for row in back])]

    # The secret in front: the big violet bubble, its tail to the left.
    front = make_grid(W, H)
    bubble(front, 2, 2, 35, 28, "P", "p", "v", "V")
    for step in range(6):
        rect(front, 8, 29 + step, 15 - step, 29 + step, "v" if step < 3 else "V")
    # The "?": a dark drop shadow, then gold, lit at the top and deeper below.
    for dx, dy, shadow in ((1, 1, True), (0, 0, False)):
        for row, line in enumerate(QUESTION):
            for column, char in enumerate(line):
                if char == ".":
                    continue
                color = "V" if shadow else ("Y" if row < 2 else "y" if row < 6 else "g")
                for sub in range(2):
                    rect(front, 11 + column * 2 + dx, 5 + row * 2 + sub + dy, 12 + column * 2 + dx, 5 + row * 2 + sub + dy, color)
    put(front, 6, 5, "W")
    rect(front, 5, 6, 5, 8, "W")
    front = [list(row) for row in add_outline(["".join(row) for row in front])]

    for y in range(H):
        for x in range(W):
            if front[y][x] != ".":
                back[y][x] = front[y][x]
    return ["".join(row) for row in back]


def main() -> None:
    image = render_icon("community", build())
    image = image.resize((W * UPLOAD_SCALE, H * UPLOAD_SCALE), Image.NEAREST)
    image.save(OUT_DIR / "icon_community.png")
    preview = Image.new("RGBA", (W * 12, H * 12), (24, 34, 66, 255))
    preview.alpha_composite(image.resize((W * 12, H * 12), Image.NEAREST))
    (ROOT / "build").mkdir(exist_ok=True)
    preview.save(ROOT / "build" / "community_icon_preview.png")
    print("icon_community.png", image.size)


if __name__ == "__main__":
    main()
