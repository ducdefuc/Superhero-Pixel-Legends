"""Draws the Mythic token coin and the PLAYERS and STATS HUD button icons.

Drawn by Claude (2026-12-16) after the owner asked for a Mythic coin for the mythic token and
icons for the PLAYERS and STATS buttons. Same look as `make_icons.py`, `make_nav_icons.py` and
`make_more_icons.py`: 1px comic-ink outline (`k`), three tones lit from the top-left, and 4x
nearest-neighbour upscaling so the art stays sharp with `ResampleMode = Pixelated`.

  - Mythic token: a round pink coin in Mythic's rarity colour (255, 68, 132) with a milled rim, a
    dark wine face and a faceted four-point star. It is round and its star has four points so it
    can't be mistaken for the gold Emblem token (an eight-sided medallion with a five-point star).
  - PLAYERS: two masked heroes, cyan in front and gold behind.
  - STATS: three rising bars (crimson, gold, cyan) on a steel base with a sparkle.

Outputs:
  src/assets/UI/icon_mythic_token.png   20x20 -> 80x80
  src/assets/UI/icon_hud_players.png    20x20 -> 80x80
  src/assets/UI/icon_hud_stats.png      20x20 -> 80x80
  build/hud_icons_preview.png           magnified sheet on the BAG plate and HUD button colours

The ids are listed in `src/ReplicatedStorage/Features/UI/UiIcons.luau` (MythicToken, Players,
Stats) after uploading the PNGs to Roblox.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "build" / "hud_icons_preview.png"
UPLOAD_SCALE = 4

PALETTE: dict[str, tuple[int, int, int, int]] = {
    ".": (0, 0, 0, 0),
    # Comic ink outline
    "k": (10, 13, 22, 255),
    "W": (255, 255, 255, 255),
    # Mythic pinks, lightest to darkest (Mythic itself is 3)
    "7": (255, 236, 246, 255),
    "1": (255, 214, 232, 255),
    "2": (255, 150, 192, 255),
    "3": (255, 68, 132, 255),
    "4": (206, 32, 98, 255),
    "5": (138, 14, 66, 255),
    "6": (78, 6, 40, 255),
    "8": (96, 18, 70, 255),
    "9": (52, 8, 40, 255),
    # Tech cyan (same as make_icons.py)
    "C": (205, 252, 255, 255),
    "c": (64, 222, 255, 255),
    "b": (32, 138, 236, 255),
    "B": (18, 72, 162, 255),
    # Hero gold
    "Y": (255, 245, 168, 255),
    "y": (255, 206, 52, 255),
    "g": (236, 148, 24, 255),
    "o": (172, 86, 16, 255),
    # Hero crimson
    "R": (255, 124, 124, 255),
    "r": (235, 52, 68, 255),
    "m": (158, 22, 40, 255),
    # Steel
    "s": (210, 226, 248, 255),
    "S": (132, 152, 186, 255),
}

ICONS: dict[str, list[str]] = {
    # 20x20 MYTHIC TOKEN: milled pink coin, wine face, faceted four-point star, rim glint.
    "icon_mythic_token": [
        "......kkkkkkkk......",
        "....kk12121212kk....",
        "...k217222222232k...",
        "..k22W55555555332k..",
        ".k22W5555995586632k.",
        ".k1255559W79888633k.",
        "k12555559W798888655k",
        "k2255559WW779888654k",
        "k125599WWW777998655k",
        "k2259WWWWW777779654k",
        "k125911111222229655k",
        "k225599111222998654k",
        "k125588911229888655k",
        "k225888891298888654k",
        ".k3368889129888654k.",
        ".k2366888998886655k.",
        "..k23366666666555k..",
        "...k235555555545k...",
        "....kk54545454kk....",
        "......kkkkkkkk......",
    ],
    # 20x20 PLAYERS: two masked heroes, cyan in front, gold behind.
    "icon_hud_players": [
        "............kkkk....",
        "...........kYYYyk...",
        "..........kYYYyygk..",
        "..........koWooWok..",
        "....kkkk..kYyyggok..",
        "...kCCCck.kyyggook..",
        "..kCCCccbk.kggook...",
        "..kBWBBWBk..kkkk....",
        "..kCccbbbk...kkkk...",
        "..kccbbBBk.kkYYyykk.",
        "...kbbBBk.kYyyyggook",
        "....kkkk.kYYyyyggook",
        "...kkkkkkkYYyyyggook",
        "..kCCCCccckYyyyggook",
        ".kCCccccbbBkyyyggook",
        "kCCCccccbbBBkyyggook",
        "kCCCccccbbBBkyyggook",
        "kCCCccccbbBBkyyggook",
        "kCCCccccbbBBkyyggook",
        ".kkkkkkkkkkk.kkkkkk.",
    ],
    # 20x20 STATS: three rising bars on a steel base, with a sparkle.
    "icon_hud_stats": [
        "....................",
        "....k........kkkk...",
        "...kCk......kCCCck..",
        "..kCWCk.....kCccbk..",
        "...kCk......kCccbk..",
        "....k...kkkkkCccbk..",
        ".......kYYYykCccbk..",
        ".......kYyygkCccbk..",
        ".......kYyygkCccbk..",
        "...kkkkkYyygkCccbk..",
        "..kRRRrkYyygkCccbk..",
        "..kRrrmkYyygkCccbk..",
        "..kRrrmkYyygkCccbk..",
        "..kRrrmkYyygkCccbk..",
        "..kRrrmkYyygkCccbk..",
        ".kkkkkkkkkkkkkkkkkk.",
        "ksssssssssssssssssSk",
        "kSSSSSSSSSSSSSSSSSSk",
        ".kkkkkkkkkkkkkkkkkk.",
        "....................",
    ],
}

# Preview backgrounds: the BAG item plate for the token, the purple HUD button for the others.
PREVIEW_BG: dict[str, tuple[int, int, int, int]] = {
    "icon_mythic_token": (34, 49, 88, 255),
    "icon_hud_players": (82, 70, 186, 255),
    "icon_hud_stats": (82, 70, 186, 255),
}


def render_icon(name: str, rows: list[str]) -> Image.Image:
    width = len(rows[0])
    for idx, row in enumerate(rows):
        if len(row) != width:
            raise ValueError(f"{name} row {idx} has width {len(row)}, expected {width}")
    img = Image.new("RGBA", (width, len(rows)), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch not in PALETTE:
                raise ValueError(f"{name}: unknown palette key {ch!r} at ({x}, {y})")
            px[x, y] = PALETTE[ch]
    return img


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)

    rendered: list[tuple[str, Image.Image]] = []
    for name, rows in ICONS.items():
        base = render_icon(name, rows)
        upscaled = base.resize(
            (base.width * UPLOAD_SCALE, base.height * UPLOAD_SCALE),
            Image.Resampling.NEAREST,
        )
        upscaled.save(OUT_DIR / f"{name}.png")
        rendered.append((name, base))
        print(f"Wrote {name}.png ({base.width}x{base.height} -> {upscaled.width}x{upscaled.height})")

    # Each icon at 8x, then at 28, 44 and 64 px (about the sizes the game shows them at).
    big = 8
    cell_w = 20 * big + 24
    sizes = (28, 44, 64)
    small_h = max(sizes) + 16
    sheet = Image.new("RGBA", (len(rendered) * cell_w + 16, 20 * big + 24 + small_h + 28), (14, 20, 38, 255))
    draw = ImageDraw.Draw(sheet)
    for idx, (name, base) in enumerate(rendered):
        x0 = 8 + idx * cell_w
        bg = PREVIEW_BG[name]
        draw.rectangle([x0 + 4, 8, x0 + cell_w - 4, 8 + 20 * big + 8], fill=bg)
        sheet.alpha_composite(base.resize((base.width * big, base.height * big), Image.Resampling.NEAREST), (x0 + 12, 12))
        y_small = 20 * big + 24
        draw.rectangle([x0 + 4, y_small, x0 + cell_w - 4, y_small + small_h], fill=bg)
        x = x0 + 10
        for size in sizes:
            sheet.alpha_composite(base.resize((size, size), Image.Resampling.NEAREST), (x, y_small + 8))
            x += size + 8
        draw.text((x0 + 8, y_small + small_h + 8), name.replace("icon_", ""), fill=(240, 245, 255, 255))

    sheet.save(PREVIEW_PATH)
    print(f"Wrote preview sheet: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
