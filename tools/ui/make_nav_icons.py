"""Generates cohesive 20x20 16-bit pixel-art left-rail menu emblems matching the visual
standard of the bottom-right RECRUIT orb (`icon_summon.png`).

Each emblem fills the 20x20 grid cleanly (90-100% vertical utilization so there is zero
wasted dead space inside the left-rail tiles), drawn with a crisp 1px comic-ink outline
and nearest-neighbor upscaled 4x (80x80) for razor-sharp `ResampleMode = Pixelated` display.

Outputs:
  src/assets/UI/icon_nav_play.png       (80x80)
  src/assets/UI/icon_nav_heroes.png     (80x80)
  src/assets/UI/icon_nav_bag.png        (80x80)
  src/assets/UI/icon_nav_pets.png       (80x80)
  src/assets/UI/icon_nav_more.png       (80x80)
  src/assets/UI/icon_nav_shop.png       (80x80)
  build/nav_icons_preview.png           Preview of all 6 left-rail tiles + RECRUIT
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "build" / "nav_icons_preview.png"

ICON_SCALE = 4
CLEAR = (0, 0, 0, 0)

# Shared Comic-Tech Arcade pixel palette (aligned with make_icons.py & icon_summon.png)
PALETTE: dict[str, tuple[int, int, int, int]] = {
    ".": CLEAR,
    # Comic ink outline
    "k": (10, 13, 22, 255),
    # Whites & steel silvers
    "W": (255, 255, 255, 255),
    "s": (214, 232, 252, 255),
    "S": (132, 152, 186, 255),
    # Hero Gold / Yellow / Amber / Bronze seams (richer metallic contrast)
    "Y": (255, 240, 148, 255),
    "y": (244, 192, 38, 255),
    "g": (204, 128, 18, 255),
    "o": (134, 62, 12, 255),
    "v": (54, 22, 10, 255),  # crisp dark brown fierce brow / jaw seam
    # Rich Leather Brown (for BAG loot pouch)
    "L": (184, 118, 66, 255),
    "l": (132, 74, 38, 255),
    "d": (84, 44, 22, 255),
    # Hero Crimson / Red (Iron Man metallic crimson armor)
    "R": (255, 90, 80, 255),
    "r": (214, 24, 34, 255),
    "m": (136, 14, 24, 255),
    "M": (82, 8, 18, 255),
    # Tech Cyan / Electric Cobalt Blue
    "C": (196, 248, 255, 255),
    "c": (52, 212, 255, 255),
    "b": (36, 132, 242, 255),
    "B": (20, 68, 166, 255),
    # Warm ivory egg + solid taupe paw (matching the hatchery egg)
    "I": (255, 253, 246, 255),
    "i": (244, 237, 214, 255),
    "t": (216, 204, 174, 255),
    "T": (178, 164, 136, 255),
    "p": (148, 136, 118, 255),
    "P": (112, 100, 86, 255),
    # Sparkling Ruby-Pink Diamond (for SHOP)
    "F": (255, 216, 244, 255),
    "f": (255, 92, 172, 255),
    "q": (216, 28, 118, 255),
    "Q": (138, 14, 76, 255),
}

# All six left-rail emblems on the exact 20x20 grid used by icon_summon.png
NAV_ICONS: dict[str, list[str]] = {
    # 1. PLAY: Clean crossed cyan-white superhero energy blades with golden guards & crimson hilts
    "icon_nav_play": [
        "....................",
        ".kkkk..........kkkk.",
        ".kWWCk........kCWWk.",
        ".kWCCbk......kbCCWk.",
        "..kWCCbk....kbCCWk..",
        "...kWCCbk..kbCCWk...",
        "....kWCCbkkbCCWk....",
        ".....kWCYWWYCWk.....",
        "......kYWWWWYk......",
        ".....kWCYWWYCWk.....",
        "....kWCCbkkbCCWk....",
        "..kkkCCbk..kbCCkkk..",
        ".kYYkCbk....kbCkYYk.",
        ".kYygkk......kkgyYk.",
        "..kkYygk....kgyYkk..",
        "..krokYyk..kyYkork..",
        ".kRrmk.kk..kk.kmrRk.",
        ".kmmk..........kmmk.",
        "..kk............kk..",
        "....................",
    ],
    # 2. HEROES: Exact 25x32 Spider-Man mask pixel grid matching user's reference
    "icon_nav_heroes": [
        "........kkkkkkkkk........",
        "......kkkrrrkrrrkkk......",
        "....kkrrrrrrkrrrrrrkk....",
        "...krkrrrrrrkrrrrrrkrk...",
        "..krrkrrrkkkkkkkrrrkrrk..",
        "..krrrkkkrrrkrrrkkkrrrk..",
        ".krrrkkrrrrrkrrrrrkkrrrk.",
        ".krrrkrkrrrrkrrrrkrkrrrk.",
        ".krrkrrkrrrrkrrrrkrrkrrk.",
        "krrrkrrrkrrrkrrrkrrrkrrrk",
        "krkkrrrrkrrkkkrrkrrrrkkkk",
        "krkkrrrrkkkrkrkkkrrrrkkrk",
        "krkkkrrrkkrrkrrkkrrrkkkrk",
        "kkkkkkrkrkrrkrrkrkrkkkkkk",
        "krkkWkkrrrkrkrkrrrkkWkkrk",
        "krkkWWkkrrkrkrkrrkkWWkkrk",
        "krkkWWWkkrrkkkrrkkWWWkkrk",
        ".krkWWWWkkrkrkrkkWWWWkrk.",
        ".kkkkWWWWkkrrrkkWWWWkkkk.",
        ".krrkWWWWWkkrkkWWWWWkrrk.",
        ".krrkkWWWWkkkkkWWWWkkrrk.",
        "..krkkkWWkkkrkkkWWkkkrk..",
        "..krrkkkkkkrrrkkkkkkrrk..",
        "...krrkkkkkrrrkkkkkrrk...",
        "...krkkrrrkkkkkrrrkkrk...",
        "....krrkrkrrrrrkrkrrk....",
        "....krrrkkrrrrrkkrrrk....",
        ".....krrrkkkkkkkrrrk.....",
        "......krkrrrrrrrkrk......",
        ".......kkrrrrrrrkk.......",
        "........krrrrrrrk........",
        ".........kkkkkkk.........",
    ],
    # 3. BAG: Plump rich saddle-brown leather loot pouch with ruffled drawstring top,
    #    gleaming gold cord & sparkling cyan-white hero diamond crest
    "icon_nav_bag": [
        "....................",
        ".....kkkkkkkkkk.....",
        "....kLLlddddllLk....",
        "....kLllllllllLk....",
        ".....kllllllllk.....",
        ".....kkYYYYYYkk.....",
        "....kYYyyyyyyggk....",
        ".....kkggggggkk.....",
        "....kLLllllllldk....",
        "...kLLlllkklllldk...",
        "..kLLlllkWWklllddk..",
        "..kLlllkCWWCkllldk..",
        "..kLllkCWWWWCklldk..",
        "..klllkCcWWcCklldk..",
        "..kllllkkCCkkllldk..",
        "..kldllllkkllllddk..",
        "...kldddddddddddk...",
        "....kkddddddddkk....",
        "......kkkkkkkk......",
        "....................",
    ],
    # 4. PETS: Classic ovoid ivory-cream mystery egg with curved 3-tone shading &
    #    symmetrical solid 4-toe + notched-pad warm taupe paw print
    "icon_nav_pets": [
        "........kkkk........",
        "......kkIIIIkk......",
        ".....kIIIIIIiik.....",
        "....kIIIIiiiiitk....",
        "...kIIIIiiiiiiitk...",
        "...kIIIiiiiiiiitk...",
        "..kIIiippiippiitTk..",
        "..kIIiippiippiitTk..",
        "..kIppiPPiiPPippTk..",
        "..kIpPiiiiiiiiPpTk..",
        "..kIiiiippppiiitTk..",
        "..kIiiippppppiitTk..",
        "..kIiipppppppPitTk..",
        "..kIiiPPPiiPPPitTk..",
        "...kIiiiiiiiitTTk...",
        "...kIiiiiiiitTTTk...",
        "....kIiiiiitTTTk....",
        ".....kkitTTTTkk.....",
        ".......kkkkkk.......",
        "....................",
    ],
    # 5. MORE: Full-height crisp comic speech bubble with 3 bold dots (...)
    "icon_nav_more": [
        "....................",
        "....kkkkkkkkkkkk....",
        "..kkWWWWWWWWWWWWkk..",
        ".kWWWWWWWWWWWWWWWWk.",
        "kWWssssssssssssssWWk",
        "kWssssssssssssssssWk",
        "kWssskksskksskksssWk",
        "kWssskksskksskksssWk",
        "kWssssssssssssssssWk",
        "kWssssssssssssssssWk",
        "kWssSSSSSSSSSSSSssWk",
        ".kWSSSSSSSSSSSSSSWk.",
        "..kkWSSSSSSSSSSSSkk.",
        "...kkkkWSSSSSSkkkk..",
        ".....kWWSSkkkk......",
        "....kWWSkk..........",
        "...kWSkk............",
        "...kkk..............",
        "....................",
        "....................",
    ],
    # 6. SHOP: Full-height sparkling faceted ruby-pink diamond gem (rows 1..18)
    "icon_nav_shop": [
        "....................",
        "....kkkkkkkkkkkk....",
        "...kFFFFFFFFFFFFk...",
        "..kFFWWWFFFFFFffFk..",
        ".kFFWWWWFFffffqqfFk.",
        "kFFWWWWFFffffqqqqfFk",
        "kFFWWFFffqqqqQQQQqfK",  # fix case below
        "kFfffqqqqQQQQQQQQqfk",
        ".kffqqqqqQQQQQQQqqk.",
        "..kfqqqqQQQQQQQQqk..",
        "...kqqqqQQQQQQQQk...",
        "....kqqqQQQQQQQk....",
        ".....kqqQQQQQQk.....",
        "......kqqQQQQk......",
        ".......kqQQQk.......",
        "........kQQk........",
        ".........kk.........",
        "....................",
        "....................",
        "....................",
    ],
}

# Clean SHOP row 6 & make diamond span rows 2..17 symmetrically
NAV_ICONS["icon_nav_shop"] = [
    "....................",
    "....kkkkkkkkkkkk....",
    "...kFFFFFFFFFFFFk...",
    "..kFFWWWFFFFFFffFk..",
    ".kFFWWWWFFffffqqfFk.",
    "kFFWWWWFFffffqqqqfFk",
    "kFFWWFFffqqqqQQQQqFk",
    "kFfffqqqqQQQQQQQQqfk",
    ".kffqqqqqQQQQQQQqqk.",
    "..kfqqqqQQQQQQQQqk..",
    "...kqqqqQQQQQQQQk...",
    "....kqqqQQQQQQQk....",
    ".....kqqQQQQQQk.....",
    "......kqqQQQQk......",
    ".......kqQQQk.......",
    "........kQQk........",
    ".........kk.........",
    "....................",
    "....................",
    "....................",
]
# Shift SHOP down 1px so rows 2..17 are dead centered inside 20x20 (or keep 1..16 + sparkle? 2..17 is centered!)
NAV_ICONS["icon_nav_shop"] = ["...................."] + NAV_ICONS["icon_nav_shop"][:-1]


def render_icon(name: str, rows: list[str]) -> Image.Image:
    h = len(rows)
    w = len(rows[0])
    assert w >= 16 and h >= 16, f"{name}: unexpected size {w}x{h}"
    for idx, row in enumerate(rows):
        assert len(row) == w, f"{name} row {idx}: length {len(row)} != {w}: {row!r}"
        for ch in row:
            assert ch in PALETTE, f"{name} row {idx}: unknown palette char {ch!r}"
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            px[x, y] = PALETTE[ch]
    return img


def fit_nearest(img: Image.Image, max_w: int, max_h: int) -> Image.Image:
    sc = min(max_w / img.width, max_h / img.height)
    nw = max(1, int(round(img.width * sc)))
    nh = max(1, int(round(img.height * sc)))
    return img.resize((nw, nh), Image.Resampling.NEAREST)


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)

    icon_imgs: dict[str, Image.Image] = {}
    for name, rows in NAV_ICONS.items():
        base = render_icon(name, rows)
        up = base.resize((base.width * ICON_SCALE, base.height * ICON_SCALE), Image.Resampling.NEAREST)
        up.save(OUT_DIR / f"{name}.png")
        icon_imgs[name] = up
        print(f"Saved {OUT_DIR / (name + '.png')} ({up.width}x{up.height})")

    entries = [
        ("PLAY", "icon_nav_play", "slice_tile_crimson"),
        ("HEROES", "icon_nav_heroes", "slice_tile_cobalt"),
        ("BAG", "icon_nav_bag", "slice_tile_amber"),
        ("PETS", "icon_nav_pets", "slice_tile_emerald"),
        ("MORE", "icon_nav_more", "slice_tile_cyan"),
        ("SHOP", "icon_nav_shop", "slice_tile_magenta"),
        ("RECRUIT", "icon_summon", None),
    ]

    cell_w, cell_h = 155, 170
    sheet = Image.new("RGBA", (len(entries) * cell_w + 20, cell_h * 2 + 20), (16, 14, 30, 255))
    draw = ImageDraw.Draw(sheet)

    for col, (label, icon_name, tile_name) in enumerate(entries):
        x0 = 10 + col * cell_w
        icon = icon_imgs.get(icon_name)
        if icon is None:
            icon = Image.open(OUT_DIR / f"{icon_name}.png").convert("RGBA")

        y0 = 10
        if tile_name is not None:
            tile = Image.open(OUT_DIR / f"{tile_name}.png").convert("RGBA").resize((106, 114), Image.Resampling.NEAREST)
            tx0 = x0 + (cell_w - tile.width) // 2
            ty0 = y0 + 20
            sheet.alpha_composite(tile, (tx0, ty0))
            draw.rectangle([tx0 + 7, ty0 + 83, tx0 + 99, ty0 + 101], fill=(10, 13, 22, 185))
            icon_fit = fit_nearest(icon, 74, 74)
            sheet.alpha_composite(
                icon_fit,
                (tx0 + (tile.width - icon_fit.width) // 2, ty0 + 6 + (74 - icon_fit.height) // 2),
            )
            draw.text((tx0 + tile.width // 2, ty0 + 92), label, fill=(255, 255, 255, 255), anchor="mm")
        else:
            galaxy = Image.open(OUT_DIR / "summon_galaxy.png").convert("RGBA").resize((140, 108), Image.Resampling.NEAREST)
            sheet.alpha_composite(galaxy, (x0 + (cell_w - 140) // 2, y0 + 18))
            icon_fit = fit_nearest(icon, 76, 76)
            sheet.alpha_composite(icon_fit, (x0 + (cell_w - icon_fit.width) // 2, y0 + 34))
            draw.text((x0 + cell_w // 2, y0 + 144), label, fill=(255, 238, 146, 255), anchor="mm")

        y1 = 10 + cell_h
        draw.rectangle([x0 + 8, y1 + 8, x0 + cell_w - 8, y1 + cell_h - 8], fill=(24, 28, 48, 255), outline=(60, 72, 108, 255))
        big = fit_nearest(icon, 104, 104)
        sheet.alpha_composite(big, (x0 + (cell_w - big.width) // 2, y1 + 20 + (104 - big.height) // 2))
        draw.text((x0 + cell_w // 2, y1 + 146), label, fill=(210, 226, 248, 255), anchor="mm")

    sheet.save(PREVIEW_PATH)
    print(f"Preview saved to {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
