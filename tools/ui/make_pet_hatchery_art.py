"""Generates bespoke 16-bit Superhero Bio-Hatchery pixel-art assets (3x nearest-neighbor).

Completely distinct from the cosmic Hero Summon theme:
- Warm emerald/teal/gold Superhero Bio-Lab Chamber with twin bubbling containment coils
- Translucent Glass Incubator Pod (with armored top cap, specular streaks & glowing base)
- Physical Jagged Cracked Eggshell Top Cap & Bottom Cup (tintable per rarity!)
- 16-bit Comic Sunburst Radiance Wheel (for pet burst climax & x10 spotlights)
- Glowing Zigzag Crack Light Beams (pre-shatter tension beams leaking from egg)
- Crisp Pixel Paw-Print Confetti / Stamp Emblem
- Sleek Isometric Bio-Nest Emitter Pad (for Nursery Bay x10 summary & hatching floor)
"""

from __future__ import annotations

import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_DIR = os.path.join(ROOT, "src", "assets", "UI")
PREVIEW_PATH = os.path.join(ROOT, "tools", "ui", "preview_bio_hatchery.png")

BAYER4 = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


def lerp_rgb(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(round(a[0] + (b[0] - a[0]) * t)),
        int(round(a[1] + (b[1] - a[1]) * t)),
        int(round(a[2] + (b[2] - a[2]) * t)),
    )


def dither_pick(x: int, y: int, t: float) -> bool:
    return t > (BAYER4[y & 3][x & 3] + 0.5) / 16.0


def upscale(img: Image.Image, factor: int = 3) -> Image.Image:
    return img.resize((img.width * factor, img.height * factor), Image.Resampling.NEAREST)


def add_ink_outline(img: Image.Image, ink: tuple[int, int, int, int] = (10, 12, 22, 255)) -> Image.Image:
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                touch = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 110:
                        touch = True
                        break
                if touch:
                    dst[x, y] = ink
    return out


# 1. FULL-SCREEN 16-BIT BIO-HATCHERY SANCTUARY CHAMBER (160x90 -> 480x270)
def make_chamber_bg() -> Image.Image:
    w, h = 160, 90
    img = Image.new("RGBA", (w, h), (10, 18, 28, 255))
    px = img.load()

    # Palette: rich superhero bio-lab slate-teal + emerald glow + warm gold accents
    wall_top = (14, 24, 38)
    wall_mid = (18, 36, 52)
    wall_bot = (12, 24, 36)
    floor_top = (18, 44, 56)
    floor_bot = (10, 22, 32)
    beam_col = (84, 232, 182)
    gold_col = (248, 206, 86)
    steel_hi = (78, 108, 134)
    steel_mid = (42, 62, 84)
    steel_dk = (18, 28, 42)
    ink = (8, 12, 20)

    horizon_y = 58

    # Wall & floor vertical gradients with crisp pixel paneling
    for y in range(h):
        for x in range(w):
            if y < horizon_y:
                t = y / max(horizon_y - 1, 1)
                c = lerp_rgb(wall_top, wall_mid, t * 1.1) if t < 0.7 else lerp_rgb(wall_mid, wall_bot, (t - 0.7) / 0.3)
                # Subtle armored vertical wall panel seams every 20px
                if x % 20 == 0:
                    c = lerp_rgb(c, ink, 0.45)
                elif x % 20 == 1:
                    c = lerp_rgb(c, steel_hi, 0.16)
                # Horizontal architectural rib lines
                if y in (14, 34, 56):
                    c = lerp_rgb(c, ink, 0.55)
                elif y in (15, 35):
                    c = lerp_rgb(c, steel_hi, 0.18)
                px[x, y] = (*c, 255)
            else:
                # Perspective lab floor with radial emerald tech conduits
                ft = (y - horizon_y) / max(h - horizon_y - 1, 1)
                c = lerp_rgb(floor_top, floor_bot, ft)
                # Subtle floor perspective grid lines converging to center
                dx = (x - w / 2) / max(0.35 + ft * 1.65, 0.1)
                if abs(dx % 18) < 0.8 or y in (63, 71, 81):
                    c = lerp_rgb(c, (42, 148, 132), 0.28 * (1.0 - ft * 0.4))
                px[x, y] = (*c, 255)

    # Overhead spotlight volumetric light cone (dithered!) descending to center pad
    for y in range(6, 78):
        cy = (y - 6) / 72.0
        half_w = 18.0 + cy * 38.0
        for x in range(w):
            dist = abs(x - w / 2)
            if dist < half_w:
                radial = 1.0 - (dist / half_w) ** 1.6
                fade_y = (1.0 - cy * 0.45) if y < 64 else max(0.0, 1.0 - (y - 64) / 14.0)
                strength = radial * fade_y * 0.42
                if strength > 0.04 and dither_pick(x, y, strength * 1.35):
                    cur = px[x, y][:3]
                    lit = lerp_rgb(cur, beam_col, min(0.55, strength * 1.25))
                    px[x, y] = (*lit, 255)

    # Central glowing hexagonal sanctuary hatching pad on floor (centered x=80, y=66)
    cx, cy_pad = 80, 67
    for y in range(56, 80):
        for x in range(36, 124):
            nx = (x - cx) / 38.0
            ny = (y - cy_pad) / 10.5
            d = math.hypot(nx, ny)
            if d <= 1.05:
                if d > 0.92:
                    px[x, y] = (*ink, 255)
                elif d > 0.80:
                    c = lerp_rgb(steel_mid, gold_col, 0.55 if y < cy_pad else 0.18)
                    px[x, y] = (*c, 255)
                elif d > 0.68:
                    # Bright glowing emerald ring
                    glow = lerp_rgb((46, 224, 168), (185, 255, 232), 0.45 if y < cy_pad else 0.15)
                    px[x, y] = (*glow, 255)
                else:
                    # Inner energy core pad
                    core = lerp_rgb((36, 130, 128), (18, 52, 66), d / 0.68)
                    if dither_pick(x, y, 0.35 * (1.0 - d)):
                        core = lerp_rgb(core, (120, 248, 210), 0.35)
                    px[x, y] = (*core, 255)

    # Twin Glass Bio-Containment Coils on left (x=6..21) and right (x=139..154)
    for side_x in (6, w - 22):
        tx0, tx1 = side_x, side_x + 15
        ty0, ty1 = 10, 74
        # Outer dark ink casing
        for y in range(ty0, ty1 + 1):
            for x in range(tx0, tx1 + 1):
                if x in (tx0, tx1) or y in (ty0, ty1):
                    px[x, y] = (*ink, 255)
                elif y < ty0 + 7 or y > ty1 - 8:
                    # Armored metallic endcaps with gold trim band
                    if y in (ty0 + 5, ty1 - 6):
                        px[x, y] = (*gold_col, 255)
                    elif x < tx0 + 4:
                        px[x, y] = (*steel_hi, 255)
                    elif x > tx1 - 4:
                        px[x, y] = (*steel_dk, 255)
                    else:
                        px[x, y] = (*steel_mid, 255)
                else:
                    # Glowing emerald/cyan bio-fluid interior
                    rx = (x - (tx0 + 7.5)) / 7.0
                    fluid_t = (y - ty0) / max(ty1 - ty0, 1)
                    base = lerp_rgb((42, 232, 180), (16, 120, 118), fluid_t)
                    if abs(rx) > 0.72:
                        base = lerp_rgb(base, (12, 48, 56), 0.55)
                    # Crisp glass highlight streak on left side of tube
                    if x in (tx0 + 3, tx0 + 4) and y % 2 == 0:
                        base = lerp_rgb(base, (220, 255, 246), 0.68)
                    # Horizontal containment coil ribs
                    if y in (26, 42, 58):
                        base = steel_dk
                    elif y in (27, 43, 59):
                        base = steel_hi
                    px[x, y] = (*base, 255)
        # Cute pixel energy bubbles inside each bio-tube
        for bx, by, br in ((tx0 + 6, 22, 1), (tx0 + 10, 34, 2), (tx0 + 7, 49, 1), (tx0 + 11, 55, 1), (tx0 + 6, 62, 1)):
            for dy in range(-br, br + 1):
                for dx in range(-br, br + 1):
                    if dx * dx + dy * dy <= br * br:
                        nx, ny = bx + dx, by + dy
                        if tx0 + 1 < nx < tx1 - 1 and ty0 + 7 < ny < ty1 - 8:
                            px[nx, ny] = (210, 255, 242, 255) if dx <= 0 and dy <= 0 else (120, 245, 212, 255)

    # Top overhead comic-tech ceiling rig & 3 warm spotlight lenses
    for y in range(0, 8):
        for x in range(w):
            if y == 7:
                px[x, y] = (*ink, 255)
            elif y == 6:
                px[x, y] = (*steel_dk, 255)
            elif y in (1, 2):
                px[x, y] = (*steel_hi, 255)
            else:
                px[x, y] = (*steel_mid, 255)
    # 3 overhead floodlight bulbs centered above the chamber
    for lx in (58, 80, 102):
        for x in range(lx - 6, lx + 7):
            px[x, 5] = (*ink, 255)
            px[x, 6] = (230, 255, 240, 255) if abs(x - lx) <= 4 else (*gold_col, 255)
            px[x, 7] = (140, 255, 218, 255) if abs(x - lx) <= 3 else (*ink, 255)

    # Floating glowing pixel bio-motes / golden fireflies
    motes = [
        (32, 22, gold_col),
        (44, 38, (130, 255, 215)),
        (126, 24, gold_col),
        (115, 42, (130, 255, 215)),
        (38, 52, (160, 245, 255)),
        (122, 50, (160, 245, 255)),
        (60, 18, (220, 255, 240)),
        (100, 19, gold_col),
    ]
    for mx, my, mc in motes:
        px[mx, my] = (255, 255, 255, 255)
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            cur = px[mx + dx, my + dy][:3]
            px[mx + dx, my + dy] = (*lerp_rgb(cur, mc, 0.65), 255)

    return upscale(img, 3)


# 2. GLASS BIO-INCUBATOR POD (64x80 -> 192x240, translucent glass interior!)
def make_incubator_pod() -> Image.Image:
    w, h = 64, 80
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()

    ink = (10, 14, 24, 255)
    steel_hi = (122, 152, 182, 255)
    steel_mid = (64, 88, 114, 255)
    steel_dk = (32, 46, 66, 255)
    gold_hi = (255, 232, 118, 255)
    gold_mid = (232, 174, 44, 255)
    gold_dk = (156, 102, 20, 255)
    em_hi = (165, 255, 220, 255)
    em_mid = (44, 216, 156, 255)

    # Glass cylinder body (x=10..53, y=13..64) - softly tinted translucent glass!
    for y in range(13, 65):
        for x in range(10, 54):
            rx = (x - 31.5) / 21.5
            if abs(rx) > 0.92:
                px[x, y] = (140, 242, 230, 150)
            elif -0.82 < rx < -0.62:
                # Crisp left vertical specular glass highlight streak
                a = 135 if (y % 3 != 0) else 80
                px[x, y] = (225, 255, 252, a)
            elif 0.72 < rx < 0.84:
                # Subtle right glass rim reflection
                px[x, y] = (150, 245, 235, 90)
            else:
                # Faint cyan bio-chamber atmosphere with subtle horizontal scanlines
                a = 28 if y % 4 == 0 else 14
                px[x, y] = (70, 224, 204, a)

    # Glass cylinder side outlines & vertical brass/steel clamp struts
    for y in range(12, 66):
        px[9, y] = ink
        px[54, y] = ink
        if y % 14 in (0, 1, 2):
            # Side clamp rivets
            for sx in (6, 7, 8, 55, 56, 57):
                px[sx, y] = steel_hi if y % 14 == 0 else (steel_mid if y % 14 == 1 else steel_dk)
            px[5, y] = ink
            px[58, y] = ink

    # Top armored cap dome (y=2..13)
    for y in range(2, 14):
        inset = max(0, (7 - y) * 2) if y < 7 else 0
        x0 = 6 + inset
        x1 = w - 7 - inset
        for x in range(x0, x1 + 1):
            if y == 2 or x in (x0, x1) or y == 13:
                px[x, y] = ink
            elif y in (11, 12):
                # Glowing emerald emitter lip under top cap
                px[x, y] = em_hi if (16 <= x <= 47 and y == 12) else em_mid
            elif y in (9, 10):
                # Gold trim collar
                px[x, y] = gold_hi if x < 24 else (gold_mid if x < 46 else gold_dk)
            else:
                # Armored steel cap shading
                px[x, y] = steel_hi if (y <= 5 or x < x0 + 8) else (steel_dk if x > x1 - 8 else steel_mid)
    # 3 glowing status LEDs on top cap front
    for lx, lc in ((24, em_hi), (31, gold_hi), (32, gold_hi), (39, em_hi)):
        px[lx, 6] = lc
        px[lx, 7] = lc

    # Bottom heavy bio-incubator cradle base (y=64..77)
    for y in range(64, 78):
        outset = min(4, (y - 64) // 3)
        x0 = 6 - outset
        x1 = w - 7 + outset
        for x in range(x0, x1 + 1):
            if y in (64, 77) or x in (x0, x1):
                px[x, y] = ink
            elif y in (65, 66):
                # Bright glowing emerald floor cradle ring
                px[x, y] = em_hi if (14 <= x <= 49 and y == 65) else em_mid
            elif y in (67, 68):
                # Gold armored collar
                px[x, y] = gold_hi if x < 22 else (gold_mid if x < 46 else gold_dk)
            else:
                # Heavy steel pedestal base with recessed EKG monitor in center
                if 70 <= y <= 74 and 21 <= x <= 42:
                    px[x, y] = (12, 24, 34, 255)
                else:
                    px[x, y] = steel_hi if x < x0 + 7 else (steel_dk if x > x1 - 7 else steel_mid)

    # Crisp green EKG heartbeat wave drawn across the base monitor!
    ekg_y = {
        23: 72,
        24: 72,
        25: 72,
        26: 72,
        27: 71,
        28: 72,
        29: 73,
        30: 71,
        31: 70,
        32: 73,
        33: 74,
        34: 72,
        35: 72,
        36: 71,
        37: 72,
        38: 72,
        39: 72,
        40: 72,
    }
    for ex, ey in ekg_y.items():
        px[ex, ey] = em_hi if ey <= 71 else em_mid

    return upscale(img, 3)


# 3 & 4. PHYSICAL CRACKED EGGSHELL TOP CAP & BOTTOM CUP (48x32 -> 144x96, tintable!)
def make_egg_shells() -> tuple[Image.Image, Image.Image]:
    w, h = 48, 32
    top_img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bot_img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    tpx = top_img.load()
    bpx = bot_img.load()

    # Zigzag crack profile across width (y offsets in the full 48x56 egg space)
    def crack_y(x: int) -> float:
        # Dramatic cartoon jagged zigzag teeth
        pts = ((6, 26), (13, 30), (19, 23), (24, 31), (30, 24), (36, 30), (42, 25))
        for i in range(len(pts) - 1):
            x0, y0 = pts[i]
            x1, y1 = pts[i + 1]
            if x0 <= x <= x1:
                f = (x - x0) / max(x1 - x0, 1)
                return y0 + (y1 - y0) * f
        return 26.0

    # Render full crisp egg shape in virtual 48x56 coords and split along crack_y
    cx, cy = 23.5, 29.0
    for vy in range(4, 54):
        # Tapered egg width (narrower top, wider rounded bottom)
        ny = (vy - cy) / 23.5
        if abs(ny) > 1.0:
            continue
        taper = 1.0 - 0.22 * (-ny)
        rx = 18.0 * taper * math.sqrt(max(0.0, 1.0 - ny * ny))
        for vx in range(w):
            dx = vx - cx
            if abs(dx) <= rx:
                # 3D glossy warm ivory shading (white-based so ImageColor3 tints gorgeously!)
                light = (-dx / max(rx, 1.0)) * 0.45 + (-ny) * 0.35
                if light > 0.25:
                    col = (255, 255, 255, 255)
                elif light > -0.10:
                    col = (238, 240, 248, 255)
                elif light > -0.40:
                    col = (206, 212, 226, 255)
                else:
                    col = (168, 176, 198, 255)

                cy_split = crack_y(vx)
                if vy <= cy_split:
                    # Top cap mapped into top_img (vy 4..32 -> y 1..29)
                    ty = vy - 3
                    if 0 <= ty < h:
                        # Bright crack rim highlight right along jagged bottom edge
                        if cy_split - vy < 1.6:
                            col = (255, 255, 255, 255)
                        tpx[vx, ty] = col
                else:
                    # Bottom cup mapped into bot_img (vy 23..53 -> y 1..31)
                    by = vy - 22
                    if 0 <= by < h:
                        # Subtle darker inner rim just behind front crack teeth
                        if vy - cy_split < 1.6:
                            col = (255, 255, 255, 255)
                        bpx[vx, by] = col

    # Add glowing interior bowl rim peeking behind the bottom cup's zigzag edge!
    for vx in range(8, 40):
        by_edge = int(round(crack_y(vx))) - 22
        for dy in (-3, -2, -1):
            by = by_edge + dy
            if 1 <= by < h - 1 and bpx[vx, by][3] == 0:
                if abs(vx - 23.5) < 15.5:
                    bpx[vx, by] = (230, 238, 255, 255) if dy == -1 else (188, 200, 224, 255)

    top_out = add_ink_outline(top_img, (10, 12, 22, 255))
    bot_out = add_ink_outline(bot_img, (10, 12, 22, 255))
    return upscale(top_out, 3), upscale(bot_out, 3)


# 5. 16-BIT COMIC SUNBURST RADIANCE WHEEL (80x80 -> 240x240, tintable!)
def make_sunburst() -> Image.Image:
    w = h = 80
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cx = cy = (w - 1) / 2.0
    max_r = w * 0.49
    rays = 14

    for y in range(h):
        for x in range(w):
            dx, dy = x - cx, y - cy
            r = math.hypot(dx, dy)
            if r > max_r:
                continue
            ang = math.atan2(dy, dx)
            # Alternating long & medium sharp comic starburst spikes!
            wave = math.cos(ang * rays)
            alt = 0.86 if math.cos(ang * (rays / 2.0)) > 0 else 0.64
            spike_r = max_r * (0.42 + 0.58 * alt * max(0.0, (wave + 0.45) / 1.45))
            if r <= spike_r:
                frac = r / max(spike_r, 1.0)
                if frac < 0.34:
                    alpha = 255
                    col = (255, 255, 255)
                elif frac < 0.68:
                    alpha = 235
                    col = (250, 250, 255)
                else:
                    fade = 1.0 - (frac - 0.68) / 0.32
                    if dither_pick(x, y, fade * 1.15):
                        alpha = int(190 * fade + 40)
                        col = (235, 240, 255)
                    else:
                        continue
                px[x, y] = (*col, alpha)

    return upscale(img, 3)


# 6. GLOWING ZIGZAG CRACK LIGHT BEAMS (56x56 -> 168x168, tapered flaring god-rays!)
def make_crack_light() -> Image.Image:
    w = h = 56
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cx, cy = 27.5, 28.0

    # 8 tapered flaring pixel god-rays bursting outward from the cracking egg center!
    ray_angles = (-2.65, -2.05, -1.20, -0.52, 0.14, 0.72, 2.38, 2.98)
    for y in range(h):
        for x in range(w):
            dx, dy = x - cx, y - cy
            r = math.hypot(dx, dy)
            if r < 1.0 or r > 27.0:
                continue
            ang = math.atan2(dy, dx)
            best = 0.0
            for ra in ray_angles:
                da = abs((ang - ra + math.pi) % (2 * math.pi) - math.pi)
                # Cone widens gently as it travels outward!
                cone = 0.09 + 0.08 * (r / 27.0)
                if da < cone:
                    radial_fade = max(0.0, 1.0 - (r / 27.0) ** 1.25)
                    ang_fade = 1.0 - (da / cone)
                    best = max(best, radial_fade * (0.45 + 0.55 * ang_fade))
            # Hot inner glow around the zigzag seam
            if r < 11.0:
                best = max(best, (1.0 - r / 11.0) * 0.95)
            if best > 0.14:
                if best > 0.65:
                    px[x, y] = (255, 255, 255, 255)
                elif best > 0.36:
                    px[x, y] = (242, 248, 255, 220)
                elif dither_pick(x, y, best * 1.9):
                    px[x, y] = (228, 240, 255, 165)

    draw = ImageDraw.Draw(img)
    # Central crisp jagged zigzag crack glowing white-hot across the egg belly
    zig = [(11, 28), (17, 32), (22, 24), (28, 33), (34, 25), (39, 31), (45, 27)]
    draw.line(zig, fill=(10, 14, 24, 255), width=4)
    draw.line(zig, fill=(255, 255, 255, 255), width=2)

    return upscale(img, 3)


# 7. CRISP PIXEL PAW-PRINT CONFETTI / STAMP EMBLEM (18x18 -> 54x54, tintable!)
def make_paw_spark() -> Image.Image:
    w = h = 18
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # 4 cleanly separated cute toe beans + chunky central paw pad
    toes = ((2, 6, 4, 8), (5, 2, 7, 5), (10, 2, 12, 5), (13, 6, 15, 8))
    for box in toes:
        draw.ellipse(box, fill=(255, 255, 255, 255))
    draw.ellipse((4, 8, 13, 15), fill=(255, 255, 255, 255))
    draw.rectangle((6, 9, 11, 13), fill=(255, 255, 255, 255))

    out = add_ink_outline(img, (10, 12, 22, 255))
    return upscale(out, 3)


# 8. SLEEK ISOMETRIC BIO-NEST EMITTER PAD (40x16 -> 120x48, tintable accent!)
def make_nest_pad() -> Image.Image:
    w, h = 40, 16
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cx, cy = 19.5, 8.2

    for y in range(h):
        for x in range(w):
            nx = (x - cx) / 18.0
            ny = (y - cy) / 6.0
            d = math.hypot(nx, ny)
            if d <= 1.0:
                if d > 0.84:
                    # Crisp armored rim
                    c = (195, 210, 228) if y < cy else (96, 114, 136)
                    px[x, y] = (*c, 255)
                elif d > 0.62:
                    # Bright tintable energy ring!
                    c = (255, 255, 255) if y < cy else (220, 236, 255)
                    px[x, y] = (*c, 255)
                else:
                    # Soft glowing inner emitter disc
                    c = lerp_rgb((240, 250, 255), (145, 175, 200), d / 0.62)
                    px[x, y] = (*c, 230)

    out = add_ink_outline(img, (10, 12, 22, 255))
    return upscale(out, 3)


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    chamber = make_chamber_bg()
    pod = make_incubator_pod()
    shell_top, shell_bot = make_egg_shells()
    sunburst = make_sunburst()
    crack_light = make_crack_light()
    paw = make_paw_spark()
    nest = make_nest_pad()

    outputs = {
        "pet_chamber_bg.png": chamber,
        "incubator_pod.png": pod,
        "egg_shell_top.png": shell_top,
        "egg_shell_bottom.png": shell_bot,
        "pet_sunburst.png": sunburst,
        "egg_crack_light.png": crack_light,
        "paw_spark.png": paw,
        "nest_pad.png": nest,
    }
    for name, im in outputs.items():
        path = os.path.join(OUT_DIR, name)
        im.save(path)
        print(f"Saved {name}: {im.size}")

    # Build dark visual contact sheet so we inspect every sprite cleanly
    sheet = Image.new("RGBA", (980, 620), (14, 18, 30, 255))
    sheet.alpha_composite(chamber, (20, 20))
    sheet.alpha_composite(pod, (520, 20))
    sheet.alpha_composite(sunburst, (730, 20))
    sheet.alpha_composite(shell_top, (20, 320))
    sheet.alpha_composite(shell_bot, (20, 440))
    sheet.alpha_composite(crack_light, (200, 340))
    sheet.alpha_composite(nest, (400, 390))
    sheet.alpha_composite(paw.resize((96, 96), Image.Resampling.NEAREST), (560, 360))
    sheet.save(PREVIEW_PATH)
    print(f"Saved preview sheet -> {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
