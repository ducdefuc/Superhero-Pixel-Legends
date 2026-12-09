"""Generate crisp 16-bit pixel-art assets for the Summon Portal Gate HUD,
Summon Vault banner backdrop, and Summon Reveal card back.

Outputs (upscaled 3x nearest-neighbor for razor-sharp ResampleMode.Pixelated):
- src/assets/UI/portal_gate.png       (228x156, native 76x52 with transparent portal cutout)
- src/assets/UI/card_back.png         (144x198, native 48x66 comic vault card back)
- src/assets/UI/summon_banner_bg.png  (540x228, native 180x76 cosmic hero rift backdrop)
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "tools" / "ui" / "preview_summon_art.png"
SCALE = 3

CLEAR = (0, 0, 0, 0)
INK = (10, 13, 24, 255)


def rgba(r: int, g: int, b: int, a: int = 255) -> tuple[int, int, int, int]:
    return (r, g, b, a)


BAYER_4 = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


def bayer(x: int, y: int) -> float:
    return (BAYER_4[y & 3][x & 3] + 0.5) / 16.0


def lerp_color(
    c0: tuple[int, int, int, int],
    c1: tuple[int, int, int, int],
    t: float,
) -> tuple[int, int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(c0[0] + (c1[0] - c0[0]) * t + 0.5),
        int(c0[1] + (c1[1] - c0[1]) * t + 0.5),
        int(c0[2] + (c1[2] - c0[2]) * t + 0.5),
        255,
    )


def add_pixel_outline(img: Image.Image, outline_color: tuple[int, int, int, int] = INK) -> Image.Image:
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                continue
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                    dst[x, y] = outline_color
                    break
    return out


# ---------------------------------------------------------------------------
# 1. Sculpted 16-bit Dimensional Portal Gate (76x52 native -> 228x156)
#    Unmistakably a Cosmic Portal Gate machine — NOT a rectangular hero card!
#    Has a TRUE transparent oval/octagonal cutout in the center so the
#    pixel-art PortalBg cosmic vortex, orb & sparks shine right through it.
# ---------------------------------------------------------------------------
def make_portal_gate() -> Image.Image:
    w, h = 76, 52
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()

    gold_hi = rgba(255, 244, 168)
    gold_mid = rgba(246, 188, 42)
    gold_lo = rgba(176, 102, 16)
    gold_sh = rgba(114, 58, 12)

    crim_hi = rgba(255, 118, 128)
    crim_mid = rgba(214, 42, 64)
    crim_lo = rgba(132, 18, 38)

    obs_hi = rgba(76, 56, 124)
    obs_mid = rgba(44, 30, 84)
    obs_lo = rgba(24, 16, 52)

    cyan_hi = rgba(196, 252, 255)
    cyan_mid = rgba(68, 212, 255)
    mag_hi = rgba(255, 148, 255)
    mag_mid = rgba(196, 68, 242)

    cx = 37.5
    cy = 23.0

    # Inner portal cutout geometry (elliptical stepped octagonal opening)
    def in_window(x: int, y: int) -> bool:
        dx = (x - cx) / 21.5
        dy = (y - cy) / 15.0
        # Slight octagonal bevel via max of ellipse & Manhattan
        ell = dx * dx + dy * dy
        octa = abs(dx) + abs(dy)
        return ell < 0.94 and octa < 1.32 and y <= 36

    # Outer sculpted stargate ring
    def in_outer_ring(x: int, y: int) -> bool:
        dx = (x - cx) / 29.0
        dy = (y - cy) / 20.5
        ell = dx * dx + dy * dy
        octa = abs(dx) + abs(dy)
        return ell <= 1.0 and octa <= 1.36 and y >= 4 and y <= 40

    # 1) Paint sculpted obsidian-purple + gold beveled stargate collar
    for y in range(h):
        for x in range(w):
            if in_window(x, y):
                continue
            if in_outer_ring(x, y):
                dx = (x - cx) / 29.0
                dy = (y - cy) / 20.5
                d = math.hypot(dx, dy)
                # Outer gold rim band
                if d >= 0.88:
                    px[x, y] = gold_hi if y < 17 else (gold_mid if y < 30 else gold_lo)
                # Inner gold lip directly framing the cosmic portal cutout
                elif math.hypot((x - cx) / 22.8, (y - cy) / 16.2) <= 1.04:
                    px[x, y] = gold_hi if y > 26 else (gold_mid if y > 13 else gold_lo)
                else:
                    # Sculpted royal-obsidian armored ring with subtle top sheen
                    if y < 14:
                        px[x, y] = obs_hi
                    elif y < 29:
                        px[x, y] = obs_mid
                    else:
                        px[x, y] = obs_lo

    # 2) Crimson-gold winged side energy pylons (breaks rectangular silhouette completely!)
    for side in (-1, 1):
        for py in range(14, 34):
            # Stepped fin taper: wider near middle (y=19..28), narrower at top & bottom
            if 18 <= py <= 29:
                span = 8
            elif 16 <= py <= 31:
                span = 6
            else:
                span = 4
            for step in range(span):
                x = int(cx + side * (25 + step))
                if not (1 <= x <= w - 2):
                    continue
                if step == span - 1 or py in (14, 15, 32, 33):
                    px[x, py] = gold_hi if py < 22 else gold_lo
                elif 21 <= py <= 26 and 2 <= step <= span - 3:
                    # Glowing cyan/magenta energy conduit cell inside each wing pylon
                    px[x, py] = cyan_hi if py in (22, 23) else cyan_mid
                else:
                    px[x, py] = crim_hi if py < 20 else (crim_mid if py < 28 else crim_lo)

    # 3) Top Stepped Golden Keystone Crown Crest (y = 1..8, centered at cx)
    crest_rows = {
        1: 4,
        2: 7,
        3: 10,
        4: 12,
        5: 13,
        6: 11,
        7: 8,
    }
    for py, half_w in crest_rows.items():
        for x in range(int(cx - half_w + 0.5), int(cx + half_w + 0.5) + 1):
            if py == 1 or x in (int(cx - half_w + 0.5), int(cx + half_w + 0.5)):
                px[x, py] = gold_hi if py <= 3 else gold_lo
            elif py == 2:
                px[x, py] = gold_hi
            elif py >= 6:
                px[x, py] = gold_lo
            else:
                px[x, py] = gold_mid

    # Glowing cosmic crimson/cyan keystone gem inside top crown
    for py in range(3, 6):
        for x in range(35, 41):
            if abs(x - 37.5) + abs(py - 4) <= 2.2:
                px[x, py] = cyan_hi if (py == 3 and x in (36, 37)) else (mag_hi if py == 4 else mag_mid)

    # 4) Four Diagonal Rune Power Gems inlaid around the stargate ring
    rune_centers = [(18, 12), (57, 12), (16, 33), (59, 33)]
    for rx, ry in rune_centers:
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                dist = abs(dx) + abs(dy)
                if dist == 2:
                    px[rx + dx, ry + dy] = INK
                elif dist == 1:
                    px[rx + dx, ry + dy] = mag_mid
                elif dist == 0:
                    px[rx + dx, ry + dy] = cyan_hi

    # 5) Heavy Stepped Metallic Pedestal Base (y = 35..50) solidly anchored to the arch
    for py in range(35, 51):
        # Chamfered pedestal corners
        if py == 35:
            x0, x1 = 11, 64
        elif py == 36:
            x0, x1 = 8, 67
        elif py == 37:
            x0, x1 = 6, 69
        elif py <= 48:
            x0, x1 = 5, 70
        elif py == 49:
            x0, x1 = 6, 69
        else:
            x0, x1 = 8, 67

        for x in range(x0, x1 + 1):
            if py == 35 or (py == 36 and (x <= 11 or x >= 64)):
                px[x, py] = gold_hi
            elif py in (36, 37) and (x <= 10 or x >= 65 or py == 36):
                px[x, py] = gold_mid
            elif py == 50:
                px[x, py] = gold_sh
            elif py == 49:
                px[x, py] = gold_lo
            elif x <= x0 + 1 or x >= x1 - 1:
                px[x, py] = gold_mid if py < 44 else gold_lo
            elif x == x0 + 2 or x == x1 - 2 or py in (37, 48):
                px[x, py] = INK
            else:
                # Recessed base plate (frames the live SUMMON ribbon cleanly)
                px[x, py] = obs_mid if py < 43 else obs_lo

    # Corner gold rivets on pedestal base
    for rx, ry in ((9, 39), (66, 39), (9, 47), (66, 47)):
        px[rx, ry] = gold_hi

    # Crisp 1px comic-ink inner edge around the transparent portal window (stops above pedestal y=35)
    src = img.copy()
    spx = src.load()
    for y in range(1, 35):
        for x in range(1, w - 1):
            if in_window(x, y):
                px[x, y] = CLEAR
            elif spx[x, y][3] > 0:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    ny = y + dy
                    if ny < 35 and in_window(x + dx, ny):
                        px[x, y] = INK
                        break

    # Crisp 1px comic-ink outer silhouette outline
    img = add_pixel_outline(img, INK)
    return img


# ---------------------------------------------------------------------------
# 2. 16-bit Comic Vault Card Back (48x66 native -> 144x198)
#    Replaces the old flat MenuKit "?" box during SummonReveal!
# ---------------------------------------------------------------------------
def make_card_back() -> Image.Image:
    w, h = 48, 66
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()

    gold_hi = rgba(255, 244, 168)
    gold_mid = rgba(246, 188, 42)
    gold_lo = rgba(176, 102, 16)

    navy_top = rgba(36, 44, 96)
    navy_mid = rgba(22, 24, 62)
    navy_bot = rgba(14, 14, 40)
    purp_glow = rgba(128, 56, 214)
    cyan_glow = rgba(112, 232, 255)
    white = rgba(255, 252, 240)

    def is_outside(x: int, y: int) -> bool:
        d = min(x, w - 1 - x) + min(y, h - 1 - y)
        return d < 2

    cx, cy = (w - 1) / 2.0, (h - 1) / 2.0

    for y in range(h):
        for x in range(w):
            if is_outside(x, y):
                continue
            # Outer ink outline
            if (
                x in (0, w - 1)
                or y in (0, h - 1)
                or (min(x, w - 1 - x) + min(y, h - 1 - y) == 2)
            ):
                px[x, y] = INK
                continue
            # 2px metallic gold outer bezel
            if x in (1, 2, w - 2, w - 3) or y in (1, 2, h - 2, h - 3):
                if y <= 2 or x == 1:
                    px[x, y] = gold_hi if y <= 14 else gold_mid
                elif y >= h - 3 or x == w - 2:
                    px[x, y] = gold_lo
                else:
                    px[x, y] = gold_mid
                continue
            # Inner ink trim
            if x in (3, w - 4) or y in (3, h - 4):
                px[x, y] = INK
                continue

            # Inner cosmic-navy dithered field with radial glow behind crest
            dx = (x - cx) / 18.0
            dy = (y - cy) / 24.0
            dist = math.hypot(dx, dy)
            b = bayer(x, y)
            if dist < 0.72:
                t = max(0.0, 1.0 - dist / 0.72)
                px[x, y] = purp_glow if t > b * 0.85 else navy_top
            else:
                vy = (y - 4) / float(h - 8)
                px[x, y] = navy_mid if vy < 0.55 + (b - 0.5) * 0.25 else navy_bot

            # Diagonal halftone dots in corners
            if (x % 4 == 0 and y % 4 == 0) and dist > 0.75:
                px[x, y] = rgba(52, 62, 122)

    # Inner gold filigree frame border
    for x in range(6, w - 6):
        px[x, 6] = gold_lo
        px[x, h - 7] = gold_lo
    for y in range(6, h - 6):
        px[6, y] = gold_lo
        px[w - 7, y] = gold_lo

    # Bright gold corner diamonds
    for rx, ry in ((7, 7), (w - 8, 7), (7, h - 8), (w - 8, h - 8)):
        px[rx, ry] = gold_hi
        px[rx + (1 if rx < 10 else -1), ry] = gold_mid
        px[rx, ry + (1 if ry < 10 else -1)] = gold_mid

    # Center Superhero Diamond Crest Medallion
    for y in range(18, 48):
        for x in range(10, 38):
            m = abs(x - cx) / 12.0 + abs(y - cy) / 14.5
            if 0.92 <= m <= 1.06:
                px[x, y] = INK
            elif 0.78 <= m < 0.92:
                px[x, y] = gold_hi if y < cy else gold_lo
            elif 0.68 <= m < 0.78:
                px[x, y] = INK
            elif m < 0.68:
                px[x, y] = rgba(58, 30, 124) if y < cy else rgba(34, 16, 78)

    # Crisp 4-point Cosmic Hero Star burst inside the diamond crest
    for y in range(21, 45):
        for x in range(13, 35):
            ax = abs(x - cx)
            ay = abs(y - cy)
            # Four-pointed star formula: (ax^0.65 + ay^0.65)
            star_v = (ax / 9.5) ** 0.62 + (ay / 11.0) ** 0.62
            if star_v <= 0.45:
                px[x, y] = white
            elif star_v <= 0.68:
                px[x, y] = cyan_glow if (ax + ay) % 2 == 0 else gold_hi
            elif star_v <= 0.88:
                px[x, y] = gold_mid

    return img


# ---------------------------------------------------------------------------
# 3. 16-bit Cosmic Hero Vault Banner Backdrop (180x76 native -> 540x228)
#    Hand-dithered space rift behind the 3 featured Legendary heroes!
# ---------------------------------------------------------------------------
def make_summon_banner_bg() -> Image.Image:
    w, h = 180, 76
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()

    space_deep = rgba(12, 14, 34)
    space_mid = rgba(24, 24, 62)
    nebula_dark = rgba(52, 26, 102)
    nebula_mid = rgba(96, 38, 164)
    nebula_hi = rgba(164, 60, 224)
    rift_mag = rgba(232, 94, 236)
    rift_cyan = rgba(102, 226, 255)
    rift_gold = rgba(255, 228, 134)
    white = rgba(255, 252, 244)

    # Vortex centered behind the right-side featured hero trio
    vx, vy = 126.0, 35.0

    for y in range(h):
        for x in range(w):
            dx = (x - vx) * 0.85
            dy = (y - vy) * 1.15
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            b = bayer(x, y)

            # Swirl energy waves radiating smoothly from the cosmic rift
            swirl = math.sin(ang * 4.0 - r * 0.20) * 0.5 + 0.5
            rings = math.sin(r * 0.34 - ang * 2.0) * 0.5 + 0.5
            energy = swirl * 0.58 + rings * 0.42

            # Smooth organic falloff + gentle left-side darkening for readable typography (ZERO seam!)
            left_fade = max(0.0, min(1.0, (x - 28.0) / 62.0))
            falloff = max(0.0, 1.0 - r / 66.0) * (0.18 + 0.82 * left_fade)
            intensity = falloff * (0.64 + 0.44 * energy)

            if r < 6.0:
                px[x, y] = white if r < 3.2 else rift_gold
            elif r < 12.0:
                px[x, y] = rift_cyan if (r / 12.0) < b * 0.9 + 0.25 else rift_mag
            elif intensity > 0.62 + (b - 0.5) * 0.22:
                px[x, y] = rift_mag
            elif intensity > 0.46 + (b - 0.5) * 0.22:
                px[x, y] = nebula_hi
            elif intensity > 0.30 + (b - 0.5) * 0.22:
                px[x, y] = nebula_mid
            elif intensity > 0.16 + (b - 0.5) * 0.22:
                px[x, y] = nebula_dark
            elif intensity > 0.06 + (b - 0.5) * 0.22:
                px[x, y] = space_mid
            else:
                # Subtle deep space twilight gradient on the calm left side
                px[x, y] = space_mid if (y / 76.0) + (b - 0.5) * 0.35 < 0.36 else space_deep

    # Subtle comic halftone dots fading down the left edge
    for y in range(4, h - 14, 4):
        for x in range(4, 62, 4):
            if ((x + y) // 4) % 2 == 0 and x < 54 - y * 0.3:
                px[x, y] = rgba(34, 44, 88)

    # Pixel stars & cosmic sparkles scattered in the dark field
    stars = [
        (14, 10, white), (44, 16, rift_cyan), (66, 8, rift_gold),
        (82, 14, white), (92, 6, rift_cyan), (168, 10, white),
        (158, 22, rift_gold), (172, 34, rift_cyan), (88, 52, rift_gold),
        (74, 30, white), (148, 8, rift_mag), (164, 52, white),
        (24, 58, rift_cyan), (58, 54, rift_gold), (104, 10, white),
    ]
    for sx, sy, col in stars:
        if 1 <= sx < w - 1 and 1 <= sy < h - 1:
            px[sx, sy] = col
            if col in (white, rift_gold):
                dim = lerp_color(space_mid, col, 0.45)
                px[sx - 1, sy] = dim
                px[sx + 1, sy] = dim
                px[sx, sy - 1] = dim
                px[sx, sy + 1] = dim

    # Grounded Cosmic Hero Dais along the bottom of the right showcase (y = 63..75)
    for y in range(63, h):
        for x in range(w):
            # Subtle glowing golden-violet horizon ledge under the heroes
            if y == 63 and 68 <= x <= 176:
                dist_edge = min(x - 68, 176 - x)
                if dist_edge >= 6:
                    px[x, y] = rift_gold if (100 <= x <= 146) else nebula_hi
                else:
                    px[x, y] = nebula_mid
            elif y == 64:
                px[x, y] = rgba(32, 24, 68) if x >= 66 else rgba(16, 20, 44)
            else:
                # Subtle stepped platform floor
                t = (y - 64) / float(h - 64)
                px[x, y] = lerp_color(rgba(22, 18, 52), rgba(10, 12, 28), t)
                if y == 68 and 78 <= x <= 166 and (x % 6 < 3):
                    px[x, y] = rgba(46, 36, 94)

    return img


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)

    assets = [
        ("portal_gate", make_portal_gate()),
        ("card_back", make_card_back()),
        ("summon_banner_bg", make_summon_banner_bg()),
    ]

    upscaled: list[tuple[str, Image.Image]] = []
    for name, base in assets:
        up = base.resize((base.width * SCALE, base.height * SCALE), Image.Resampling.NEAREST)
        out_path = OUT_DIR / f"{name}.png"
        up.save(out_path)
        print(f"Saved {out_path} ({up.width}x{up.height})")
        upscaled.append((name, up))

    # Build a dark-background + checkerboard preview sheet to inspect alpha cutouts & clarity
    sheet = Image.new("RGBA", (860, 460), (22, 28, 48, 255))
    draw = ImageDraw.Draw(sheet)
    # Checkerboard behind portal_gate so transparent center cutout & outer silhouette are obvious
    for cy in range(20, 20 + 170, 8):
        for cx in range(20, 20 + 244, 8):
            c = (44, 52, 76, 255) if ((cx + cy) // 8) % 2 == 0 else (30, 36, 56, 255)
            draw.rectangle([cx, cy, cx + 7, cy + 7], fill=c)

    sheet.alpha_composite(upscaled[0][1], (28, 26))
    draw.text((28, 194), "portal_gate (228x156)", fill=(255, 238, 146, 255))

    sheet.alpha_composite(upscaled[1][1], (300, 16))
    draw.text((300, 218), "card_back (144x198)", fill=(255, 238, 146, 255))

    sheet.alpha_composite(upscaled[2][1], (28, 224))
    draw.text((28, 442), "summon_banner_bg (540x228)", fill=(255, 238, 146, 255))

    sheet.save(PREVIEW_PATH)
    print(f"Preview saved to {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
