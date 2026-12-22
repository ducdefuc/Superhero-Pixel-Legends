"""Generates hand-pixelled 16-bit 9-slice armor frames, console plates, recessed wells, and plaques
for the Raids UI (Hub posters, Boss War Room showcase, Console sections, Telemetry trays, Popups,
and Party Lobby) so every border matches the game's chunky Comic-Tech Arcade pixel aesthetic.

Every sprite is drawn pixel-by-pixel on an integer grid with stepped chamfered pixel corners,
1px dark comic ink outlines (10, 13, 22), directional top-left metallic lighting, armored corner
clasps & rivets, and nearest-neighbor upscaled 3x for crisp ScaleType.Slice + Pixelated rendering.

Outputs:
  src/assets/UI/slice_raid_*.png
  build/raid_slices_preview.png
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "build" / "raid_slices_preview.png"

SCALE = 3
INK = (10, 13, 22, 255)
CLEAR = (0, 0, 0, 0)


def rgba(r: int, g: int, b: int, a: int = 255) -> tuple[int, int, int, int]:
    return (r, g, b, a)


# ---------------------------------------------------------------------------
# 1. Transparent-Center 9-Slice Armored Boss Showcase Frame (36x36 -> 108x108)
#    SliceCenter = Rect.new(36, 36, 72, 72) (12 base px corner -> 36px at 3x)
#    - 2px stepped chamfered outer corners + crisp 1px dark comic ink silhouette
#    - 3px beveled directional metallic rim (hi top/left, mid body, lo/dk bot/right)
#    - 1px crisp dark inner ink bezel framing the transparent center window
#    - Sculpted L-shaped armored corner clasps with 2x2 glowing rivets/gems!
# ---------------------------------------------------------------------------
def make_raid_armor_frame(
    rim_hi: tuple[int, int, int, int],
    rim_mid: tuple[int, int, int, int],
    rim_lo: tuple[int, int, int, int],
    rim_dk: tuple[int, int, int, int],
    clasp_hi: tuple[int, int, int, int],
    clasp_mid: tuple[int, int, int, int],
    clasp_lo: tuple[int, int, int, int],
    gem_hi: tuple[int, int, int, int],
    gem_mid: tuple[int, int, int, int],
    gem_lo: tuple[int, int, int, int],
) -> Image.Image:
    w, h = 36, 36
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()

    def is_outside(x: int, y: int) -> bool:
        # 2px stepped pixel chamfer at all 4 outer corners
        if (x in (0, w - 1) and y in (0, 1, h - 2, h - 1)) or (y in (0, h - 1) and x in (0, 1, w - 2, w - 1)):
            return True
        return False

    def is_outer_ink(x: int, y: int) -> bool:
        if is_outside(x, y):
            return False
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = x + dx, y + dy
            if nx < 0 or ny < 0 or nx >= w or ny >= h or is_outside(nx, ny):
                return True
        return False

    # First pass: draw the continuous 5px straight armored frame (rings 0..4)
    for y in range(h):
        for x in range(w):
            if is_outside(x, y):
                continue
            if is_outer_ink(x, y):
                px[x, y] = INK
                continue

            ring = min(x, y, w - 1 - x, h - 1 - y)
            if ring > 4:
                continue

            if ring == 4:
                # Inner dark ink groove bordering the live artwork
                px[x, y] = INK
                continue

            top_left = (y == ring and y < h // 2) or (x == ring and x < w // 2)
            if ring == 1:
                px[x, y] = rim_hi if top_left else rim_dk
            elif ring == 2:
                px[x, y] = rim_mid if top_left else rim_lo
            else:  # ring == 3
                px[x, y] = rim_lo if top_left else rim_mid

    # Second pass: reinforce the 4 corners with sculpted L-shaped armor clasps (within 11x11 corner box)
    # Drawn symmetrically in local corner coordinates (lx, ly) from 0..10 where (0,0) is the corner tip.
    clasp_shape = [
        # (lx, ly) inside the corner clasp plate (outer edge follows the 2px chamfer)
        # Arm along top/bottom leg: lx 2..9, ly 1..4  + extra step lx 2..5, ly 5
        # Arm along left/right leg: lx 1..4, ly 2..9  + extra step lx 5, ly 2..5
    ]
    clasp_mask: set[tuple[int, int]] = set()
    for lx in range(2, 10):
        for ly in range(1, 5):
            clasp_mask.add((lx, ly))
    for ly in range(2, 10):
        for lx in range(1, 5):
            clasp_mask.add((lx, ly))
    # Subtle inner diagonal corner gusset pixel at (5, 5) + (4, 5) + (5, 4) for strong armored corner!
    for pt in ((5, 4), (4, 5), (5, 5), (6, 4), (4, 6)):
        clasp_mask.add(pt)

    # Outer ink boundary for the extra inward clasp pixels (ly == 5 or lx == 5 or cap at 10)
    clasp_ink: set[tuple[int, int]] = set()
    for lx, ly in clasp_mask:
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = lx + dx, ly + dy
            if (nx, ny) not in clasp_mask and nx >= 1 and ny >= 1:
                # Only add ink border inside the frame/window edge (don't overwrite rim center beyond 9)
                if nx >= 5 or ny >= 5 or nx == 10 or ny == 10:
                    clasp_ink.add((nx, ny))

    corners = (
        (False, False),  # top-left
        (True, False),   # top-right
        (False, True),   # bottom-left
        (True, True),    # bottom-right
    )

    for flip_x, flip_y in corners:
        def map_pt(lx: int, ly: int) -> tuple[int, int]:
            return (w - 1 - lx if flip_x else lx, h - 1 - ly if flip_y else ly)

        # Draw clasp inner ink crease first
        for lx, ly in clasp_ink:
            gx, gy = map_pt(lx, ly)
            if not is_outside(gx, gy) and not is_outer_ink(gx, gy):
                px[gx, gy] = INK

        # Draw beveled clasp metal plate
        for lx, ly in clasp_mask:
            gx, gy = map_pt(lx, ly)
            if is_outside(gx, gy) or is_outer_ink(gx, gy):
                continue
            # Directional shading based on global top-left light source
            lit_top = (gy <= 2) or (not flip_y and ly == 1) or (not flip_x and lx == 1)
            deep_bot = (flip_y and ly == 1) or (flip_x and lx == 1) or (lx >= 5 and ly >= 5)
            if lit_top and not deep_bot:
                px[gx, gy] = clasp_hi
            elif deep_bot:
                px[gx, gy] = clasp_lo
            else:
                px[gx, gy] = clasp_mid

        # Highlight bevel edge along clasp inner lip
        for lx, ly in ((2, 2), (3, 2), (2, 3), (4, 2), (2, 4), (6, 2), (2, 6)):
            gx, gy = map_pt(lx, ly)
            if not flip_x and not flip_y:
                px[gx, gy] = clasp_hi
            elif flip_x and flip_y:
                px[gx, gy] = clasp_lo

        # Crisp 2x2 glowing corner rivet/gem at local (2..3, 2..3), always lit from global top-left
        gx0 = w - 4 if flip_x else 2
        gy0 = h - 4 if flip_y else 2
        px[gx0, gy0] = gem_hi
        px[gx0 + 1, gy0] = gem_mid
        px[gx0, gy0 + 1] = gem_mid
        px[gx0 + 1, gy0 + 1] = gem_lo

        # Crisp tiny end-cap rivets at local (8, 2) and (2, 8)
        for lx, ly in ((8, 2), (2, 8)):
            gx, gy = map_pt(lx, ly)
            px[gx, gy] = clasp_hi if (not flip_x or not flip_y) else clasp_mid

    return img


# ---------------------------------------------------------------------------
# 2. Armored Tactical Console Plate (32x32 -> 96x96, Opaque Dark Navy Center)
#    SliceCenter = Rect.new(30, 30, 66, 66) (10 base px border -> 30px at 3x)
#    - Stepped 1px chamfered corners + 1px dark ink contour
#    - 3px beveled tactical blue-steel metallic rim + corner rivets
#    - 1px inner ink groove + subtle 1px top interior specular sheen
# ---------------------------------------------------------------------------
def make_raid_console_plate() -> Image.Image:
    w, h = 32, 32
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()

    steel_hi = rgba(138, 168, 214)
    steel_mid = rgba(76, 98, 142)
    steel_lo = rgba(46, 62, 98)
    steel_dk = rgba(28, 38, 64)

    rivet_hi = rgba(196, 218, 250)
    rivet_mid = rgba(114, 140, 186)
    rivet_lo = rgba(36, 48, 78)

    body_gleam = rgba(32, 46, 84)
    body_top = rgba(20, 30, 56)
    body_mid = rgba(14, 21, 42)
    body_bot = rgba(10, 15, 32)

    def is_outside(x: int, y: int) -> bool:
        return (x in (0, w - 1) and y in (0, h - 1))

    def is_outer_ink(x: int, y: int) -> bool:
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
            if is_outer_ink(x, y):
                px[x, y] = INK
                continue

            ring = min(x, y, w - 1 - x, h - 1 - y)
            if ring <= 4:
                if ring == 4:
                    px[x, y] = INK
                elif ring == 1:
                    px[x, y] = steel_hi if (y == 1 or x == 1) else steel_dk
                elif ring == 2:
                    px[x, y] = steel_mid if (y <= 2 or x <= 2) else steel_lo
                else:  # ring == 3
                    px[x, y] = steel_lo if (y == 3 or x == 3) else steel_mid
            else:
                if y == 5:
                    px[x, y] = body_gleam
                elif y <= 7:
                    px[x, y] = body_top
                elif y >= h - 7:
                    px[x, y] = body_bot
                else:
                    px[x, y] = body_mid

    # Corner machined brackets + crisp 2x2 brushed steel rivets at corners
    for rx, ry in ((2, 2), (w - 4, 2), (2, h - 4), (w - 4, h - 4)):
        px[rx, ry] = rivet_hi
        px[rx + 1, ry] = rivet_mid
        px[rx, ry + 1] = rivet_mid
        px[rx + 1, ry + 1] = rivet_lo

    # Subtle machined seam ticks in the corners (never stretched by 9-slice)
    for tx, ty in ((7, 2), (2, 7), (w - 8, 2), (w - 3, 7), (7, h - 3), (2, h - 8), (w - 8, h - 3), (w - 3, h - 8)):
        px[tx, ty] = steel_dk

    return img


# ---------------------------------------------------------------------------
# 3. Recessed Tactical Display Well (24x24 -> 72x72, Carved-In Sunken Screen)
#    SliceCenter = Rect.new(21, 21, 51, 51) (7 base px border -> 21px at 3x)
#    - Stepped 1px pixel corners + crisp INK outer seam
#    - Sunken top/left shadow bevel + subtle metallic bottom/right catch-light lip
#    - Deep dark obsidian display well — zero thin neon wireframe!
# ---------------------------------------------------------------------------
def make_raid_tray() -> Image.Image:
    w, h = 24, 24
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()

    lip_hi = rgba(82, 108, 158)
    lip_mid = rgba(52, 70, 112)
    shadow_top = rgba(5, 7, 16)
    shadow_sub = rgba(8, 12, 24)
    well_mid = rgba(10, 15, 30)
    well_bot = rgba(14, 21, 40)

    def is_outside(x: int, y: int) -> bool:
        return (x in (0, w - 1) and y in (0, h - 1))

    def is_outer_ink(x: int, y: int) -> bool:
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
            if is_outer_ink(x, y):
                px[x, y] = INK
                continue

            # Bottom/right inner lip catches overhead light; top/left sits in carved shadow
            if y == h - 2:
                px[x, y] = lip_hi if 2 <= x <= w - 3 else lip_mid
            elif x == w - 2:
                px[x, y] = lip_mid
            elif y == 1 or x == 1:
                px[x, y] = shadow_top
            elif y == 2 or x == 2:
                px[x, y] = shadow_sub
            elif y == h - 3:
                px[x, y] = well_bot
            else:
                px[x, y] = well_mid

    return img


# ---------------------------------------------------------------------------
# 4. Embossed Metallic Nameplate / Plaque (20x20 -> 60x60)
#    SliceCenter = Rect.new(18, 18, 42, 42) (6 base px border -> 18px at 3x)
#    - Compact heavy pixel nameplate for RAID I..IV, LV 95, OPEN, GRADE S, etc.
#    - Stepped corners, crisp ink outline, 2px metallic bevel, dark plate body
# ---------------------------------------------------------------------------
def make_raid_plaque() -> Image.Image:
    w, h = 20, 20
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()

    rim_hi = rgba(154, 182, 224)
    rim_mid = rgba(86, 108, 152)
    rim_lo = rgba(44, 58, 92)
    plate_top = rgba(24, 34, 62)
    plate_mid = rgba(15, 22, 44)
    plate_bot = rgba(10, 14, 30)

    def is_outside(x: int, y: int) -> bool:
        return (x in (0, w - 1) and y in (0, h - 1))

    def is_outer_ink(x: int, y: int) -> bool:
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
            if is_outer_ink(x, y):
                px[x, y] = INK
                continue

            ring = min(x, y, w - 1 - x, h - 1 - y)
            if ring == 1:
                px[x, y] = rim_hi if (y == 1 or x == 1) else rim_lo
            elif ring == 2:
                px[x, y] = rim_mid
            elif ring == 3:
                px[x, y] = INK
            else:
                if y == 4:
                    px[x, y] = plate_top
                elif y >= h - 5:
                    px[x, y] = plate_bot
                else:
                    px[x, y] = plate_mid

    # Tiny 1px corner rivets on the raised metallic rim
    for rx, ry in ((2, 2), (w - 3, 2), (2, h - 3), (w - 3, h - 3)):
        px[rx, ry] = rim_hi
    return img


ARMOR_FRAME_PALETTES = {
    # Raid I — Deceptive God: Enchanted jade-steel + Asgardian gold clasps + emerald jewels
    "slice_raid_frame_deceptive": (
        rgba(124, 244, 174),
        rgba(46, 172, 108),
        rgba(24, 104, 68),
        rgba(14, 58, 42),
        rgba(255, 240, 152),
        rgba(226, 172, 46),
        rgba(138, 86, 16),
        rgba(186, 255, 212),
        rgba(64, 232, 138),
        rgba(20, 128, 74),
    ),
    # Raid II — Mad Robot: Brushed gunmetal titanium + scarlet-chrome clasps + glowing red LEDs
    "slice_raid_frame_robot": (
        rgba(182, 196, 220),
        rgba(106, 118, 144),
        rgba(62, 70, 92),
        rgba(34, 38, 54),
        rgba(255, 136, 144),
        rgba(218, 52, 72),
        rgba(122, 22, 38),
        rgba(255, 206, 206),
        rgba(255, 62, 82),
        rgba(146, 18, 36),
    ),
    # Raid III — Gauntlet Titan: Cosmic violet-amethyst armor + Infinity Gold clasps + starlight studs
    "slice_raid_frame_titan": (
        rgba(222, 156, 255),
        rgba(154, 72, 224),
        rgba(96, 38, 156),
        rgba(52, 20, 92),
        rgba(255, 242, 162),
        rgba(238, 182, 44),
        rgba(148, 92, 18),
        rgba(255, 252, 218),
        rgba(255, 214, 72),
        rgba(180, 112, 18),
    ),
    # Raid IV — Dr. Demise: Latverian riveted dark iron + arcane Doom-green clasps + emerald jewels
    "slice_raid_frame_demise": (
        rgba(154, 174, 192),
        rgba(80, 98, 116),
        rgba(46, 58, 74),
        rgba(24, 32, 46),
        rgba(154, 255, 182),
        rgba(46, 204, 108),
        rgba(18, 106, 56),
        rgba(220, 255, 224),
        rgba(72, 248, 140),
        rgba(18, 138, 66),
    ),
    # Gold Hover / Champion Frame
    "slice_raid_frame_gold": (
        rgba(255, 248, 182),
        rgba(250, 198, 52),
        rgba(196, 126, 22),
        rgba(128, 74, 12),
        rgba(255, 252, 210),
        rgba(255, 214, 74),
        rgba(168, 102, 16),
        rgba(255, 255, 240),
        rgba(255, 232, 120),
        rgba(202, 132, 22),
    ),
    # Locked / Neutral Armored Steel Frame
    "slice_raid_frame_steel": (
        rgba(148, 170, 208),
        rgba(84, 102, 138),
        rgba(50, 62, 92),
        rgba(28, 36, 56),
        rgba(176, 196, 232),
        rgba(104, 122, 160),
        rgba(56, 68, 98),
        rgba(206, 222, 248),
        rgba(126, 148, 188),
        rgba(64, 78, 110),
    ),
    # Silver: the gold frame's light and shade without its color, for tinting (a VIP level's color on
    # the player card). Steel is half as bright, so a tint on it goes dull.
    "slice_raid_frame_silver": (
        rgba(255, 255, 255),
        rgba(222, 222, 226),
        rgba(150, 150, 160),
        rgba(94, 94, 106),
        rgba(255, 255, 255),
        rgba(236, 236, 240),
        rgba(128, 128, 140),
        rgba(255, 255, 255),
        rgba(246, 246, 250),
        rgba(156, 156, 166),
    ),
}


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)

    rendered: list[tuple[str, Image.Image]] = []

    for name, pal in ARMOR_FRAME_PALETTES.items():
        base = make_raid_armor_frame(*pal)
        up = base.resize((base.width * SCALE, base.height * SCALE), Image.Resampling.NEAREST)
        up.save(OUT_DIR / f"{name}.png")
        rendered.append((name, up))

    for name, fn in (
        ("slice_raid_plate", make_raid_console_plate),
        ("slice_raid_tray", make_raid_tray),
        ("slice_raid_plaque", make_raid_plaque),
    ):
        base = fn()
        up = base.resize((base.width * SCALE, base.height * SCALE), Image.Resampling.NEAREST)
        up.save(OUT_DIR / f"{name}.png")
        rendered.append((name, up))

    # Build a magnified contact preview sheet showing each sprite cleanly over a subtle grid backdrop
    cols = 3
    cell_w, cell_h = 180, 160
    rows_n = (len(rendered) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell_w + 20, rows_n * cell_h + 20), (16, 22, 42, 255))
    draw = ImageDraw.Draw(sheet)

    for idx, (name, img) in enumerate(rendered):
        c, r = idx % cols, idx // cols
        x0 = 10 + c * cell_w
        y0 = 10 + r * cell_h
        # Draw subtle dark checker behind transparent-center frames so the cutout reads clearly
        draw.rectangle([x0 + 16, y0 + 10, x0 + cell_w - 16, y0 + cell_h - 32], fill=(24, 34, 62, 255))
        px_x = x0 + (cell_w - img.width) // 2
        px_y = y0 + (cell_h - 24 - img.height) // 2
        sheet.alpha_composite(img, (px_x, px_y))
        draw.text((x0 + 10, y0 + cell_h - 24), name.replace("slice_raid_", ""), fill=(235, 242, 255, 255))

    sheet.save(PREVIEW_PATH)
    print(f"Generated {len(rendered)} Raid 9-slice sprites -> {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
