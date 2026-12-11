"""Generates true 16-bit pixel-art 9-slice UI button frames, panels, and badges.

Every sprite is hand-pixelled on an exact integer pixel grid (stepped chamfered corners,
crisp 1px dark comic ink outline, 2-band arcade pixel shading, inner top specular bevel,
chunky 3px 3D bottom lip) and nearest-neighbor upscaled 3x so Roblox's 9-slice
(`ScaleType = Enum.ScaleType.Slice`, `ResampleMode = Enum.ResamplerMode.Pixelated`)
keeps corners and borders razor sharp at ANY resolution — zero smooth UICorner curves
or muddy linear gradients.

Outputs:
  src/assets/UI/slice_*.png     9-slice PNGs ready for Roblox upload
  build/ui_slices_preview.png   Magnified preview sheet showing stretched buttons & tiles
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "build" / "ui_slices_preview.png"

SCALE = 3
INK = (10, 13, 22, 255)
CLEAR = (0, 0, 0, 0)


def rgba(r: int, g: int, b: int, a: int = 255) -> tuple[int, int, int, int]:
    return (r, g, b, a)


# ---------------------------------------------------------------------------
# 1. 9-slice 16-bit Arcade Button (24x24 grid -> 72x72 PNG)
#    SliceCenter = Rect.new(21, 21, 51, 51) (7px border in base grid -> 21px at 3x)
#    Features:
#    - 2px stepped chamfered pixel corners + 1px dark ink outline
#    - 1px crisp top inner specular highlight + bright corner glint pixels
#    - 2-band stepped pixel fill (light upper band, rich mid body, shaded lower bevel)
#    - 1px inner dark separator + chunky 3px 3D bottom arcade lip
# ---------------------------------------------------------------------------
def make_arcade_button(
    highlight: tuple[int, int, int, int],
    top_band: tuple[int, int, int, int],
    body: tuple[int, int, int, int],
    shade: tuple[int, int, int, int],
    lip_top: tuple[int, int, int, int],
    lip_bottom: tuple[int, int, int, int],
) -> Image.Image:
    w, h = 24, 24
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()

    def is_outside(x: int, y: int) -> bool:
        # 2px chamfered corner cutout on all 4 corners
        if (x == 0 and y in (0, 1, h - 2, h - 1)) or (x == w - 1 and y in (0, 1, h - 2, h - 1)):
            return True
        if (y == 0 and x in (0, 1, w - 2, w - 1)) or (y == h - 1 and x in (0, 1, w - 2, w - 1)):
            return True
        return False

    def is_outline(x: int, y: int) -> bool:
        if is_outside(x, y):
            return False
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = x + dx, y + dy
            if nx < 0 or ny < 0 or nx >= w or ny >= h or is_outside(nx, ny):
                return True
        return False

    for y in range(h):
        for x in range(w):
            if is_outside(x, y):
                continue
            if is_outline(x, y):
                px[x, y] = INK
                continue

            # Bottom 3D lip region (y = h-5 .. h-2)
            if y == h - 2:
                px[x, y] = lip_bottom
            elif y in (h - 4, h - 3):
                px[x, y] = lip_top if (x not in (1, w - 2)) else lip_bottom
            elif y == h - 5:
                # Crisp dark pixel crease separating raised face from 3D lip
                px[x, y] = shade
            # Raised face interior (y = 1 .. h-6)
            elif y == 1:
                px[x, y] = highlight
            elif y == 2:
                # Stepped top inner sheen + bright corner pixels
                if x in (2, w - 3):
                    px[x, y] = highlight
                elif x in (1, w - 2):
                    px[x, y] = top_band
                else:
                    px[x, y] = top_band
            elif y in (3, 4):
                px[x, y] = top_band if x not in (1, w - 2) else body
            elif y == h - 6:
                px[x, y] = shade
            else:
                if x == 1:
                    px[x, y] = top_band
                elif x == w - 2:
                    px[x, y] = shade
                else:
                    px[x, y] = body

    # Subtle 1px dark inner notch at the 4 inner corner steps for crisp pixel geometry
    for cx, cy in ((2, 1), (w - 3, 1)):
        px[cx, cy] = highlight
    return img


# ---------------------------------------------------------------------------
# 2. 9-slice Pixel Sidebar Tile (28x28 grid -> 84x84 PNG)
#    Designed specifically for square-ish left-rail tiles (PLAY, HEROES):
#    - Stepped pixel corner bevel + thick crisp ink border
#    - Metallic inner rim frame (top/left highlight, bottom/right shade)
#    - Rich 2-tone stepped upper window + deep shaded bottom 3D base
#    - Built-in corner pixel accent ticks so the tile looks hand-crafted!
#    SliceCenter = Rect.new(24, 24, 60, 60) (8px border -> 24px at 3x)
# ---------------------------------------------------------------------------
def make_sidebar_tile(
    rim_hi: tuple[int, int, int, int],
    rim_mid: tuple[int, int, int, int],
    rim_lo: tuple[int, int, int, int],
    face_hi: tuple[int, int, int, int],
    face_mid: tuple[int, int, int, int],
    face_lo: tuple[int, int, int, int],
    lip_col: tuple[int, int, int, int],
) -> Image.Image:
    w, h = 28, 28
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()

    def is_outside(x: int, y: int) -> bool:
        if (x in (0, w - 1) and y in (0, 1, h - 2, h - 1)) or (y in (0, h - 1) and x in (0, 1, w - 2, w - 1)):
            return True
        return False

    def is_outline(x: int, y: int) -> bool:
        if is_outside(x, y):
            return False
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = x + dx, y + dy
            if nx < 0 or ny < 0 or nx >= w or ny >= h or is_outside(nx, ny):
                return True
        return False

    for y in range(h):
        for x in range(w):
            if is_outside(x, y):
                continue
            if is_outline(x, y):
                px[x, y] = INK
                continue

            # Bottom 3D lip
            if y in (h - 2, h - 3):
                px[x, y] = lip_col
                continue
            if y == h - 4:
                px[x, y] = INK
                continue

            # Outer colored metallic rim (uniform along stretch edges so 9-slice stays crisp)
            if y == 1:
                px[x, y] = rim_hi
            elif y == h - 5:
                px[x, y] = rim_lo
            elif x == 1:
                px[x, y] = rim_hi if y <= 5 else rim_mid
            elif x == w - 2:
                px[x, y] = rim_lo
            # Inner colored bevel frame separating rim from tile face
            elif y == 2 or y == h - 6 or x == 2 or x == w - 3:
                px[x, y] = rim_mid if y == 2 else rim_lo
            else:
                # Crisp uniform horizontal bands so 9-slice scaling never stretches dots
                if y in (3, 4):
                    px[x, y] = face_hi
                elif y >= h - 8:
                    px[x, y] = face_lo
                else:
                    px[x, y] = face_mid

    # Tiny crisp corner glint pixels inside the frame corners
    px[3, 3] = rim_hi
    px[w - 4, 3] = rim_hi
    return img


# ---------------------------------------------------------------------------
# 3. 9-slice Pixel Comic-Tech Panel (28x28 grid -> 84x84 PNG)
#    Stepped pixel corners, crisp 1px ink outline, 2px metallic bezel rim,
#    inner dark ink groove, corner pixel rivets baked cleanly into corners!
#    SliceCenter = Rect.new(27, 27, 57, 57) (9px border -> 27px at 3x)
# ---------------------------------------------------------------------------
def make_panel_frame(
    rim_hi: tuple[int, int, int, int],
    rim_mid: tuple[int, int, int, int],
    rim_lo: tuple[int, int, int, int],
    body_top: tuple[int, int, int, int],
    body_mid: tuple[int, int, int, int],
    body_bot: tuple[int, int, int, int],
    rivets: bool = True,
) -> Image.Image:
    w, h = 28, 28
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()

    def is_outside(x: int, y: int) -> bool:
        return (x in (0, w - 1) and y in (0, h - 1))

    def is_outline(x: int, y: int) -> bool:
        if is_outside(x, y):
            return False
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = x + dx, y + dy
            if nx < 0 or ny < 0 or nx >= w or ny >= h or is_outside(nx, ny):
                return True
        return False

    for y in range(h):
        for x in range(w):
            if is_outside(x, y):
                continue
            if is_outline(x, y):
                px[x, y] = INK
                continue

            # 2px metallic pixel rim
            if y == 1:
                px[x, y] = rim_hi
            elif y == 2 and 1 <= x <= w - 2:
                px[x, y] = rim_mid
            elif y == h - 2:
                px[x, y] = rim_lo
            elif y == h - 3 and 1 <= x <= w - 2:
                px[x, y] = rim_mid
            elif x == 1:
                px[x, y] = rim_hi if y <= 6 else rim_mid
            elif x == 2:
                px[x, y] = rim_mid
            elif x == w - 2:
                px[x, y] = rim_lo
            elif x == w - 3:
                px[x, y] = rim_mid
            # 1px dark inner ink bevel
            elif y in (3, h - 4) or x in (3, w - 4):
                px[x, y] = INK
            else:
                # Stepped hero-navy interior
                if y == 4:
                    px[x, y] = body_top
                elif y >= h - 7:
                    px[x, y] = body_bot
                else:
                    px[x, y] = body_mid

    if rivets:
        # 1px bright pixel rivets tucked crisply in the 4 inner corners (never collide with text!)
        for rx, ry in ((5, 5), (w - 6, 5), (5, h - 6), (w - 6, h - 6)):
            px[rx, ry] = rim_hi
    return img


def make_forge_plate() -> Image.Image:
    """A 32x32 forged-iron plate for the GEAR screen: a 4px bevelled iron rim with hammer dents,
    a brass rivet in each corner, and a flat soot-dark middle (the 9-slice centre).
    SliceCenter = Rect.new(30, 30, 66, 66) at 3x (10px border)."""
    w, h = 32, 32
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    iron_hi, iron, iron_lo, iron_dk = rgba(150, 142, 136), rgba(104, 96, 92), rgba(70, 64, 62), rgba(44, 40, 40)
    soot_top, soot = rgba(40, 32, 30), rgba(28, 22, 20)
    brass_hi, brass, brass_lo = rgba(255, 236, 170), rgba(214, 160, 70), rgba(120, 78, 26)
    for y in range(h):
        for x in range(w):
            corner = (x in (0, w - 1) and y in (0, h - 1))
            if corner:
                continue
            edge = x in (0, w - 1) or y in (0, h - 1)
            if edge:
                px[x, y] = INK
                continue
            ring = min(x, y, w - 1 - x, h - 1 - y)
            if ring <= 4:
                # Lit from the top left: top and left lighter, bottom and right darker.
                if ring == 1:
                    c = iron_hi if (y == 1 or x == 1) else iron_dk
                elif ring == 4:
                    c = INK
                else:
                    c = iron if (y < h // 2 and x < w - 6) or x < 6 else iron_lo
                px[x, y] = c
            else:
                px[x, y] = soot_top if y <= 6 else soot
    # Hammer dents in the rim (the 9-slice keeps the corners; the edges stretch evenly).
    for dx, dy in ((2, 9), (9, 2), (w - 3, 20), (20, h - 3), (2, 22), (22, 2)):
        px[dx, dy] = iron_lo
    # Brass rivets, 2x2 with a glint, in the four corners of the rim.
    for rx, ry in ((2, 2), (w - 4, 2), (2, h - 4), (w - 4, h - 4)):
        px[rx, ry] = brass_hi
        px[rx + 1, ry] = brass
        px[rx, ry + 1] = brass
        px[rx + 1, ry + 1] = brass_lo
    return img


# ---------------------------------------------------------------------------
# 4. Crisp 12x12 Pixel Notification Badge (zero UICorner black-box artifacts!)
# ---------------------------------------------------------------------------
def make_notify_badge() -> Image.Image:
    rows = [
        "....kkkk....",
        "..kkRRRRkk..",
        ".kRWWrrrrrk.",
        ".kRWWrrrrrk.",
        "kRRrrrrrrrmk",
        "krrrrrrrrrmk",
        "krrrrrrrrrmk",
        "krrrrrrrrmmk",
        ".krrrrrrmmk.",
        ".krmmmmmmmk.",
        "..kkmmmmkk..",
        "....kkkk....",
    ]
    pal = {
        ".": CLEAR,
        "k": INK,
        "W": rgba(255, 245, 190),
        "R": rgba(255, 118, 124),
        "r": rgba(232, 42, 62),
        "m": rgba(148, 18, 36),
    }
    img = Image.new("RGBA", (12, 12), CLEAR)
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            px[x, y] = pal[ch]
    return img


BUTTON_PALETTES = {
    "slice_btn_crimson": (
        rgba(255, 152, 152),
        rgba(246, 86, 94),
        rgba(220, 44, 62),
        rgba(176, 26, 46),
        rgba(138, 18, 36),
        rgba(96, 12, 26),
    ),
    "slice_btn_cobalt": (
        rgba(154, 194, 255),
        rgba(86, 134, 252),
        rgba(52, 96, 232),
        rgba(38, 70, 186),
        rgba(28, 50, 144),
        rgba(18, 34, 102),
    ),
    "slice_btn_gold": (
        rgba(255, 248, 186),
        rgba(255, 218, 84),
        rgba(246, 182, 34),
        rgba(214, 134, 18),
        rgba(176, 96, 12),
        rgba(126, 64, 8),
    ),
    "slice_btn_emerald": (
        rgba(170, 255, 196),
        rgba(78, 232, 136),
        rgba(40, 198, 102),
        rgba(26, 154, 78),
        rgba(18, 116, 58),
        rgba(12, 82, 40),
    ),
    "slice_btn_cyan": (
        rgba(188, 250, 255),
        rgba(84, 214, 255),
        rgba(38, 166, 236),
        rgba(26, 126, 196),
        rgba(18, 92, 158),
        rgba(12, 64, 114),
    ),
    "slice_btn_purple": (
        rgba(228, 182, 255),
        rgba(164, 104, 244),
        rgba(116, 68, 214),
        rgba(86, 48, 174),
        rgba(64, 34, 136),
        rgba(42, 22, 96),
    ),
    "slice_btn_slate": (
        rgba(138, 154, 192),
        rgba(88, 102, 138),
        rgba(56, 68, 98),
        rgba(40, 50, 74),
        rgba(28, 36, 56),
        rgba(18, 24, 38),
    ),
    # The GEAR screen's blacksmith look (owner, 2026-12-11): glowing hot metal, forged iron, brass.
    "slice_btn_ember": (
        rgba(255, 238, 176),
        rgba(255, 168, 64),
        rgba(240, 110, 30),
        rgba(188, 66, 18),
        rgba(136, 40, 12),
        rgba(86, 22, 8),
    ),
    "slice_btn_iron": (
        rgba(170, 162, 156),
        rgba(112, 104, 100),
        rgba(80, 74, 72),
        rgba(58, 52, 52),
        rgba(42, 38, 38),
        rgba(26, 22, 24),
    ),
    "slice_btn_brass": (
        rgba(255, 240, 184),
        rgba(232, 194, 104),
        rgba(198, 150, 62),
        rgba(158, 110, 40),
        rgba(118, 78, 26),
        rgba(78, 50, 16),
    ),
}

TILE_PALETTES = {
    "slice_tile_crimson": (
        rgba(255, 184, 166),
        rgba(226, 68, 76),
        rgba(140, 22, 38),
        rgba(252, 104, 96),
        rgba(222, 48, 62),
        rgba(178, 28, 46),
        rgba(116, 16, 30),
    ),
    "slice_tile_cobalt": (
        rgba(176, 214, 255),
        rgba(72, 118, 244),
        rgba(32, 56, 154),
        rgba(96, 148, 255),
        rgba(54, 98, 234),
        rgba(38, 70, 192),
        rgba(22, 42, 126),
    ),
    # The left rail's PETS tile.
    "slice_tile_emerald": (
        rgba(178, 255, 206),
        rgba(46, 200, 110),
        rgba(14, 108, 54),
        rgba(98, 236, 150),
        rgba(42, 204, 108),
        rgba(26, 160, 82),
        rgba(12, 96, 48),
    ),
    # The left rail's BAG tile.
    "slice_tile_amber": (
        rgba(255, 228, 164),
        rgba(236, 148, 32),
        rgba(136, 72, 10),
        rgba(255, 192, 84),
        rgba(240, 152, 36),
        rgba(202, 114, 22),
        rgba(126, 64, 8),
    ),
    # The left rail's MORE tile (sky cyan, distinct from HEROES cobalt).
    "slice_tile_cyan": (
        rgba(186, 248, 255),
        rgba(56, 188, 244),
        rgba(18, 96, 168),
        rgba(104, 224, 255),
        rgba(42, 174, 238),
        rgba(26, 134, 204),
        rgba(14, 78, 144),
    ),
    # The left rail's SHOP tile (deep berry magenta-purple so the hot-pink diamond pops).
    "slice_tile_magenta": (
        rgba(255, 178, 238),
        rgba(196, 54, 158),
        rgba(106, 18, 96),
        rgba(226, 78, 184),
        rgba(166, 36, 138),
        rgba(128, 22, 112),
        rgba(84, 12, 78),
    ),
}

PANEL_PALETTES = {
    "slice_panel_gold": (
        rgba(255, 240, 154),
        rgba(244, 190, 48),
        rgba(174, 108, 18),
        rgba(36, 50, 90),
        rgba(22, 32, 62),
        rgba(14, 20, 42),
    ),
    "slice_panel_steel": (
        rgba(174, 198, 236),
        rgba(92, 116, 162),
        rgba(46, 60, 94),
        rgba(34, 48, 86),
        rgba(20, 30, 58),
        rgba(13, 19, 38),
    ),
    "slice_panel_crimson": (
        rgba(255, 142, 148),
        rgba(226, 48, 66),
        rgba(134, 18, 36),
        rgba(46, 24, 48),
        rgba(28, 16, 36),
        rgba(16, 10, 24),
    ),
}


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)

    rendered: list[tuple[str, Image.Image]] = []

    for name, pal in BUTTON_PALETTES.items():
        base = make_arcade_button(*pal)
        up = base.resize((base.width * SCALE, base.height * SCALE), Image.Resampling.NEAREST)
        up.save(OUT_DIR / f"{name}.png")
        rendered.append((name, up))

    for name, pal in TILE_PALETTES.items():
        base = make_sidebar_tile(*pal)
        up = base.resize((base.width * SCALE, base.height * SCALE), Image.Resampling.NEAREST)
        up.save(OUT_DIR / f"{name}.png")
        rendered.append((name, up))

    for name, pal in PANEL_PALETTES.items():
        base = make_panel_frame(*pal, rivets=True)
        up = base.resize((base.width * SCALE, base.height * SCALE), Image.Resampling.NEAREST)
        up.save(OUT_DIR / f"{name}.png")
        rendered.append((name, up))

    plate = make_forge_plate()
    plate_up = plate.resize((plate.width * SCALE, plate.height * SCALE), Image.Resampling.NEAREST)
    plate_up.save(OUT_DIR / "slice_panel_forge.png")
    rendered.append(("slice_panel_forge", plate_up))

    badge = make_notify_badge()
    badge_up = badge.resize((badge.width * 4, badge.height * 4), Image.Resampling.NEAREST)
    badge_up.save(OUT_DIR / "slice_badge_notify.png")
    rendered.append(("slice_badge_notify", badge_up))

    # Build preview sheet
    cols = 4
    cell_w, cell_h = 150, 120
    rows_n = (len(rendered) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell_w + 20, rows_n * cell_h + 20), (14, 18, 34, 255))
    draw = ImageDraw.Draw(sheet)
    for idx, (name, img) in enumerate(rendered):
        c, r = idx % cols, idx // cols
        x0 = 10 + c * cell_w
        y0 = 10 + r * cell_h
        px = x0 + (cell_w - img.width) // 2
        py = y0 + (cell_h - 24 - img.height) // 2
        sheet.alpha_composite(img, (px, py))
        draw.text((x0 + 8, y0 + cell_h - 20), name.replace("slice_", ""), fill=(235, 242, 255, 255))
    sheet.save(PREVIEW_PATH)
    print(f"Generated {len(rendered)} pixel 9-slice UI sprites -> {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
