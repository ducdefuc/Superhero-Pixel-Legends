"""Generates the Comic-Tech Arcade 6-wedge hexagonal radial hub art for OriginBossMenu.luau.

Design:
- All 6 Origin Bosses are rendered as UNIFORM-SCALE, dramatic close-up head-and-shoulders busts
  cleanly clipped to their exact polygonal comic wedge — matching a 6-way anime/comic VS screen.
- Left 3 bosses (ML: The Creator, TL: Mister Wicked, BL: Odin) face RIGHT toward the center hex.
- Right 3 bosses (MR: Elevated Evolusionary, TR: Xu Wenxu, BR: Dormama) face LEFT toward the center.
- Every bust gets a cohesive origin-colored comic rim-light aura and smooth shoulder shadow fade
  so it locks seamlessly behind the comic-ink panel gutters.

Outputs in src/assets/UI/:
  origin_hub_backdrop.png       (1024x512) 6-panel moody comic splash backdrop
  origin_hub_frame.png          (1024x512) comic-ink gutters + glowing tech seam + gold center hex
  origin_hub_hex_glow.png       (cropped)  white inner-rim glow mask for center hexagon
  origin_hub_wedge_<slot>.png   (6 cropped) white polygon highlight/dim masks per wedge
  origin_hub_boss_<slot>.png    (6 cropped) uniform-scale, polygon-clipped boss bust portraits

Preview in build/:
  origin_hub_preview.png        full composite preview with text & UI mockups for inspection

Run from repo root:
    python tools/ui/make_origin_boss_hub.py
"""

from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "ui"))
sys.path.insert(0, str(ROOT / "tools" / "sprites"))

from make_icons import ORIGIN_ICONS, add_outline, render_icon  # noqa: E402
from sheetlib import cut, label_parts, load_rgba  # noqa: E402

OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "build" / "origin_hub_preview.png"
SPRITES = ROOT / "tools" / "sprites" / "heroes.json"

# Low-res pixel-art canvas (2x nearest-upscaled to 1024x512)
W, H = 512, 256
SCALE = 2
OUT_W, OUT_H = W * SCALE, H * SCALE

# Normalized center hexagon geometry (shared 1-to-1 with OriginBossMenu.luau!)
# Slightly sleeker center hex so all 6 close-up boss busts have huge, balanced presence.
CX, CY = 0.500, 0.500
HX = 0.124  # half-width of center hex
HY = 0.205  # apex half-height of center hex
HF = 0.104  # flat vertical side half-height of center hex

V0 = (CX, CY - HY)          # (0.500, 0.295) Top apex
V1 = (CX + HX, CY - HF)     # (0.624, 0.396) Top-Right
V2 = (CX + HX, CY + HF)     # (0.624, 0.604) Bottom-Right
V3 = (CX, CY + HY)          # (0.500, 0.705) Bottom apex
V4 = (CX - HX, CY + HF)     # (0.376, 0.604) Bottom-Left
V5 = (CX - HX, CY - HF)     # (0.376, 0.396) Top-Left

HEX_VERTS = [V0, V1, V2, V3, V4, V5]

DIVIDERS = [
    (V0, (0.500, 0.000)),
    (V1, (1.000, 0.000)),
    (V2, (1.000, 1.000)),
    (V3, (0.500, 1.000)),
    (V4, (0.000, 1.000)),
    (V5, (0.000, 0.000)),
]

# All 6 bosses calibrated to UNIFORM close-up bust scale (measured by face + shoulder width/height!).
# `scale`: multiplier applied to native source sprite (1024x512 output space) so every boss has
#          matching head & shoulder size across all 6 wedges.
# `anchor`: (u, v) where the boss's face/upper-chest center sits inside the 1024x512 canvas.
# `faceRatio`: vertical fraction (0..1) of the sprite where the face-center/collar sits.
# `mirror`: True on right-side bosses so all 6 look fiercely inward across the center hexagon!
SLOTS = [
    {
        "slot": "ml",
        "origin": "Tech",
        "bossId": "TheCreator",
        "color": (48, 156, 255),
        "deep": (7, 16, 42),
        "mid": (18, 56, 126),
        "scale": 1.66,
        "anchor": (0.168, 0.545),
        "faceRatio": 0.39,
        "mirror": False,
    },
    {
        "slot": "tl",
        "origin": "Mutant",
        "bossId": "MisterWicked",
        "color": (255, 202, 42),
        "deep": (32, 16, 8),
        "mid": (108, 62, 14),
        "scale": 1.82,
        "anchor": (0.372, 0.215),
        "faceRatio": 0.31,
        "mirror": False,
    },
    {
        "slot": "tr",
        "origin": "Skill",
        "bossId": "XuWenxu",
        "color": (238, 52, 68),
        "deep": (36, 8, 14),
        "mid": (118, 20, 34),
        "scale": 1.68,
        "anchor": (0.628, 0.210),
        "faceRatio": 0.25,
        "mirror": True,
    },
    {
        "slot": "mr",
        "origin": "Science",
        "bossId": "ElevatedEvolusionary",
        "color": (108, 236, 48),
        "deep": (8, 28, 14),
        "mid": (28, 92, 30),
        "scale": 1.80,
        "anchor": (0.838, 0.415),
        "faceRatio": 0.24,
        "mirror": True,
    },
    {
        "slot": "br",
        "origin": "Mystic",
        "bossId": "Dormama",
        "color": (214, 78, 255),
        "deep": (24, 8, 42),
        "mid": (88, 24, 130),
        "scale": 1.74,
        "anchor": (0.628, 0.830),
        "faceRatio": 0.30,
        "mirror": True,
    },
    {
        "slot": "bl",
        "origin": "Cosmic",
        "bossId": "Odin",
        "color": (54, 228, 255),
        "deep": (6, 22, 40),
        "mid": (16, 82, 122),
        "scale": 1.66,
        "anchor": (0.372, 0.835),
        "faceRatio": 0.36,
        "mirror": False,
    },
]

INK = (10, 13, 22)
GOLD_LIGHT = (255, 238, 146)
GOLD_MID = (250, 198, 52)
GOLD_DEEP = (176, 106, 16)
CYAN_EDGE = (120, 222, 255)
STEEL_LIGHT = (156, 194, 236)
STEEL_MID = (56, 82, 128)
NAVY_TOP = (20, 31, 62)
NAVY_BOT = (8, 13, 28)

BAYER = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


def to_px(pt: tuple[float, float], w: int = W, h: int = H) -> tuple[float, float]:
    return (pt[0] * w, pt[1] * h)


def mix(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        round(a[0] + (b[0] - a[0]) * t),
        round(a[1] + (b[1] - a[1]) * t),
        round(a[2] + (b[2] - a[2]) * t),
    )


def hex_signed_dist_px(x_px: float, y_px: float, w: int = W, h: int = H) -> float:
    """True Euclidean signed distance (in pixels of w x h) to the center hexagon boundary."""
    dx = abs(x_px - CX * w)
    dy = abs(y_px - CY * h)
    hx_px = HX * w
    hy_px = HY * h
    hf_px = HF * h
    d_side = dx - hx_px
    nx = hy_px - hf_px
    ny = hx_px
    nlen = math.hypot(nx, ny)
    d_slant = (nx * dx + ny * dy - hx_px * hy_px) / nlen
    return max(d_side, d_slant)


def classify_slot(u: float, v: float) -> str | None:
    """Exact match to OriginBossMenu.luau's hit-testing math."""
    dx = abs(u - CX)
    dy = abs(v - CY)
    if dx <= HX and dy <= HY - (HY - HF) * (dx / HX):
        return None
    slope = (CY - HF) / (CX - HX)
    if u < CX:
        if v < slope * u:
            return "tl"
        if v > 1.0 - slope * u:
            return "bl"
        return "ml"
    else:
        if v < slope * (1.0 - u):
            return "tr"
        if v > 1.0 - slope * (1.0 - u):
            return "br"
        return "mr"


def point_seg_dist(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
    abx, aby = bx - ax, by - ay
    apx, apy = px - ax, py - ay
    ab2 = abx * abx + aby * aby
    if ab2 <= 1e-9:
        return math.hypot(apx, apy)
    t = max(0.0, min(1.0, (apx * abx + apy * aby) / ab2))
    cx, cy = ax + abx * t, ay + aby * t
    return math.hypot(px - cx, py - cy)


def make_backdrop() -> Image.Image:
    """Deep, moody Comic-Tech 6-panel splash backdrop so close-up boss busts and
    origin rim-lighting pop with dramatic high contrast."""
    img = Image.new("RGBA", (W, H), (*INK, 255))
    px = img.load()
    slot_by_id = {s["slot"]: s for s in SLOTS}

    rng = random.Random(42)
    ray_count = 144
    ray_intensity = [0.0] * ray_count
    for i in range(ray_count):
        r = rng.random()
        if r > 0.72:
            ray_intensity[i] = 0.50 + 0.50 * rng.random()
        elif r > 0.45:
            ray_intensity[i] = 0.20 * rng.random()

    for y in range(H):
        v = (y + 0.5) / H
        for x in range(W):
            u = (x + 0.5) / W
            slot_id = classify_slot(u, v)
            if slot_id is None:
                px[x, y] = (*NAVY_BOT, 255)
                continue
            spec = slot_by_id[slot_id]
            accent = spec["color"]
            deep = spec["deep"]
            mid = spec["mid"]

            rx = (u - CX) * (W / H)
            ry = v - CY
            dist = math.hypot(rx, ry)
            angle = math.atan2(ry, rx)

            t = max(0.0, min(1.0, (dist - 0.18) / 0.82))
            bayer_off = (BAYER[y & 3][x & 3] + 0.5) / 16.0 - 0.5
            steps = 7
            q = max(0.0, min(1.0, round(t * steps + bayer_off * 0.85) / steps))

            if q < 0.36:
                base = mix(accent, mid, q / 0.36)
            else:
                base = mix(mid, deep, (q - 0.36) / 0.64)

            # Darken outer corners even more for dramatic cinematic framing
            if t > 0.45:
                base = mix(base, INK, min(0.55, (t - 0.45) * 0.95))

            # Subtle comic halftone dots
            if t > 0.25:
                gx = (x + (y // 6) * 3) % 6
                gy = y % 6
                dot_d = math.hypot(gx - 2.5, gy - 2.5)
                dot_r = 0.55 + 0.95 * min(1.0, (t - 0.25) / 0.55)
                if dot_d < dot_r:
                    base = mix(base, INK, 0.24)

            # Dynamic radial comic speedlines radiating from center hex
            ray_idx = int(((angle + math.pi) / (2.0 * math.pi)) * ray_count) % ray_count
            ray_str = ray_intensity[ray_idx]
            if ray_str > 0.0:
                fade = max(0.0, 1.0 - abs(t - 0.30) * 1.55)
                boost = ray_str * fade * 0.36
                if boost > 0.05:
                    base = mix(base, mix(accent, (255, 255, 255), 0.45), boost)

            # Subtle origin micro-pattern
            if slot_id == "ml" and (x % 16 == 0 or y % 16 == 0) and 0.18 < t < 0.78:
                base = mix(base, accent, 0.12)
            elif slot_id == "tl" and ((x + y) % 18) < 2 and 0.18 < t < 0.72:
                base = mix(base, (255, 224, 110), 0.09)
            elif slot_id == "tr" and ((x - y) % 20) < 2 and 0.18 < t < 0.72:
                base = mix(base, (255, 130, 145), 0.10)
            elif slot_id == "mr" and int(dist * 70) % 9 == 0 and t > 0.18:
                base = mix(base, accent, 0.12)
            elif slot_id == "br" and ((x + y) % 18 == 0 or (x - y) % 18 == 0) and t > 0.20:
                base = mix(base, (240, 150, 255), 0.10)

            edge_d = min(x, W - 1 - x, y, H - 1 - y)
            if edge_d < 10:
                base = mix(base, INK, (10 - edge_d) / 13.0)

            px[x, y] = (*base, 255)

    # Subtle starfield / embers
    star_rng = random.Random(108)
    for _ in range(95):
        sx, sy = star_rng.randrange(W), star_rng.randrange(H)
        s_slot = classify_slot((sx + 0.5) / W, (sy + 0.5) / H)
        if s_slot == "bl":
            bright = star_rng.random()
            px[sx, sy] = (255, 252, 230, 255) if bright > 0.65 else (140, 238, 255, 255)
        elif s_slot == "br" and star_rng.random() > 0.4:
            px[sx, sy] = (255, 180, 90, 255) if star_rng.random() > 0.5 else (238, 130, 255, 255)
        elif s_slot == "mr" and star_rng.random() > 0.55:
            px[sx, sy] = (176, 255, 132, 255)

    return img


def make_frame() -> Image.Image:
    """Foreground comic-panel ink gutters with crisp luminous inner seam +
    uniform 3D gold-beveled center hexagon medallion."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    seg_px = [(to_px(a), to_px(b)) for a, b in DIVIDERS]

    # 1) Outer border + 6 energized comic-panel divider beams
    for y in range(H):
        for x in range(W):
            hd = hex_signed_dist_px(x + 0.5, y + 0.5)
            if hd <= 2.2:
                continue

            edge = min(x, W - 1 - x, y, H - 1 - y)
            if edge < 2:
                px[x, y] = (*INK, 255)
                continue
            if edge == 2:
                px[x, y] = (*STEEL_MID, 255)
                continue

            min_d = 999.0
            for (ax, ay), (bx, by) in seg_px:
                d = point_seg_dist(x + 0.5, y + 0.5, ax, ay, bx, by)
                if d < min_d:
                    min_d = d

            if min_d <= 0.85:
                px[x, y] = (*CYAN_EDGE, 255)
            elif min_d <= 1.75:
                px[x, y] = (*STEEL_MID, 255)
            elif min_d <= 3.7:
                px[x, y] = (*INK, 255)

    # 2) Uniform 3D Gold-Beveled Center Hexagon Medallion
    cx_px, cy_px = CX * W, CY * H
    for y in range(H):
        v = (y + 0.5) / H
        for x in range(W):
            hd = hex_signed_dist_px(x + 0.5, y + 0.5)
            if hd > 2.6:
                continue

            dx_px = x + 0.5 - cx_px
            dy_px = y + 0.5 - cy_px

            if hd > 0.2:
                px[x, y] = (*INK, 255)
            elif hd > -5.0:
                light = -(dx_px * 0.7 + dy_px * 1.1) / 88.0
                if hd > -1.0 and light > 0.12:
                    col = GOLD_LIGHT
                elif light > 0.22:
                    col = mix(GOLD_MID, GOLD_LIGHT, min(1.0, light * 0.85))
                elif light < -0.15:
                    col = mix(GOLD_MID, GOLD_DEEP, min(1.0, -light * 0.95))
                else:
                    col = GOLD_MID
                px[x, y] = (*col, 255)
            elif hd > -6.8:
                px[x, y] = (*INK, 255)
            else:
                t_y = max(0.0, min(1.0, (v - (CY - HY)) / (2.0 * HY)))
                core = mix(NAVY_TOP, NAVY_BOT, t_y)
                if y % 3 == 0:
                    core = mix(core, INK, 0.20)
                if hd > -9.0 and dy_px < 0:
                    core = mix(core, STEEL_LIGHT, 0.16)
                px[x, y] = (*core, 255)

    # 3) Six bright corner rivets on the gold bevel vertices
    for vx, vy in HEX_VERTS:
        vx_px, vy_px = vx * W, vy * H
        dx, dy = cx_px - vx_px, cy_px - vy_px
        mag = math.hypot(dx, dy)
        rx = round(vx_px + (dx / mag) * 3.0)
        ry = round(vy_px + (dy / mag) * 3.0)
        for oy in range(-1, 2):
            for ox in range(-1, 2):
                tx, ty = rx + ox, ry + oy
                if 0 <= tx < W and 0 <= ty < H:
                    if ox == 0 and oy == 0:
                        px[tx, ty] = (255, 250, 212, 255)
                    elif abs(ox) + abs(oy) == 1:
                        px[tx, ty] = (*GOLD_DEEP, 255)

    return img


def make_hex_glow() -> tuple[Image.Image, tuple[float, float, float, float]]:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    for y in range(H):
        for x in range(W):
            hd = hex_signed_dist_px(x + 0.5, y + 0.5)
            if -15.0 <= hd <= -6.6:
                if hd >= -8.6:
                    alpha = 240
                else:
                    t = (hd - (-15.0)) / ((-8.6) - (-15.0))
                    alpha = round(215 * (t * t))
                px[x, y] = (255, 255, 255, alpha)
    bbox = img.getbbox()
    assert bbox is not None
    x0, y0, x1, y1 = bbox
    return img.crop(bbox), (x0 / W, y0 / H, (x1 - x0) / W, (y1 - y0) / H)


def make_wedge_masks() -> dict[str, tuple[Image.Image, tuple[float, float, float, float]]]:
    seg_px = [(to_px(a), to_px(b)) for a, b in DIVIDERS]
    out: dict[str, tuple[Image.Image, tuple[float, float, float, float]]] = {}

    for spec in SLOTS:
        slot_id = spec["slot"]
        full = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        px = full.load()
        for y in range(H):
            v = (y + 0.5) / H
            for x in range(W):
                u = (x + 0.5) / W
                if classify_slot(u, v) != slot_id:
                    continue
                hd = hex_signed_dist_px(x + 0.5, y + 0.5)
                if hd < 1.8:
                    continue
                edge = min(x + 0.5, W - 0.5 - x, y + 0.5, H - 0.5 - y)
                if edge < 2.2:
                    continue
                min_div = 999.0
                for (ax, ay), (bx, by) in seg_px:
                    d = point_seg_dist(x + 0.5, y + 0.5, ax, ay, bx, by)
                    if d < min_div:
                        min_div = d
                if min_div < 3.0:
                    continue

                inset = min(hd - 1.8, edge - 2.2, min_div - 3.0)
                if inset <= 3.0:
                    alpha = 245
                elif inset <= 12.0:
                    t = 1.0 - (inset - 3.0) / 9.0
                    alpha = round(105 + 135 * (t * t))
                else:
                    alpha = 105
                px[x, y] = (255, 255, 255, alpha)

        bbox = full.getbbox()
        assert bbox is not None
        x0, y0, x1, y1 = bbox
        out[slot_id] = (full.crop(bbox), (x0 / W, y0 / H, (x1 - x0) / W, (y1 - y0) / H))
    return out


def first_idle(enemy: dict) -> Image.Image:
    rgba = load_rgba(str(ROOT / enemy["source"]))
    labels, _ = label_parts(rgba, enemy["alpha"], enemy["dilate"])
    ids = enemy["idle"][0] if isinstance(enemy["idle"][0], list) else [enemy["idle"][0]]
    art = cut(rgba, labels, ids)
    art[art[:, :, 3] <= enemy["alpha"]] = 0
    image = Image.fromarray(art, "RGBA")
    return image.crop(image.getbbox())


def build_wedge_clip_mask(slot_id: str) -> Image.Image:
    """High-res (1024x512) solid polygon mask matching each wedge's exact interior."""
    low = Image.new("L", (W, H), 0)
    px = low.load()
    seg_px = [(to_px(a), to_px(b)) for a, b in DIVIDERS]
    for y in range(H):
        v = (y + 0.5) / H
        for x in range(W):
            u = (x + 0.5) / W
            if classify_slot(u, v) != slot_id:
                continue
            if hex_signed_dist_px(x + 0.5, y + 0.5) < 0.8:
                continue
            edge = min(x + 0.5, W - 0.5 - x, y + 0.5, H - 0.5 - y)
            if edge < 1.5:
                continue
            min_div = 999.0
            for (ax, ay), (bx, by) in seg_px:
                d = point_seg_dist(x + 0.5, y + 0.5, ax, ay, bx, by)
                if d < min_div:
                    min_div = d
            if min_div < 1.8:
                continue
            px[x, y] = 255
    return low.resize((OUT_W, OUT_H), Image.NEAREST)


def make_boss_busts() -> dict[str, tuple[Image.Image, tuple[float, float, float, float]]]:
    """Renders 6 uniform-scale close-up boss bust portraits, each dramatically rim-lit in its
    origin color, mirrored on the right side to face inward, and cleanly clipped to its exact
    polygonal comic wedge."""
    enemies = json.loads(SPRITES.read_text())["enemies"]
    out: dict[str, tuple[Image.Image, tuple[float, float, float, float]]] = {}

    for spec in SLOTS:
        slot_id = spec["slot"]
        pose = first_idle(enemies[spec["bossId"]])
        if spec["mirror"]:
            pose = pose.transpose(Image.FLIP_LEFT_RIGHT)

        # Crisp scale preserving pixel-art punch (Lanczos premultiplied for clean non-integer scale,
        # OR nearest-neighbor? Wait: at ~1.65x-1.82x on ~165px sprites, let's check sharpness —
        # source sheets are ~165x210px already 2x-3x pixel-art, so LANCZOS keeps outlines razor crisp
        # without uneven nearest-neighbor row doubling!)
        sc = spec["scale"]
        new_size = (max(1, round(pose.width * sc)), max(1, round(pose.height * sc)))
        pose = pose.convert("RGBa").resize(new_size, Image.LANCZOS).convert("RGBA")

        # Add dramatic origin-colored silhouette rim-light / backlight aura behind the bust
        pad = 28
        padded = Image.new("RGBA", (pose.width + pad * 2, pose.height + pad * 2), (0, 0, 0, 0))
        padded.paste(pose, (pad, pad))
        alpha_bin = padded.getchannel("A").point(lambda a: 255 if a > 90 else 0)

        # Outer broad atmospheric origin glow
        outer_glow = Image.new("RGBA", padded.size, (*spec["color"], 0))
        outer_alpha = (
            alpha_bin.filter(ImageFilter.MaxFilter(9))
            .filter(ImageFilter.GaussianBlur(12))
            .point(lambda a: int(a * 0.72))
        )
        outer_glow.putalpha(outer_alpha)

        # Crisp bright inner rim highlight (white-tinted origin light hugging the silhouette)
        rim_col = mix(spec["color"], (255, 255, 255), 0.55)
        inner_rim = Image.new("RGBA", padded.size, (*rim_col, 0))
        inner_alpha = (
            alpha_bin.filter(ImageFilter.MaxFilter(5))
            .filter(ImageFilter.GaussianBlur(2))
            .point(lambda a: int(a * 0.85))
        )
        inner_rim.putalpha(inner_alpha)

        # Place bust onto full 1024x512 canvas using face/collar anchor
        full = Image.new("RGBA", (OUT_W, OUT_H), (0, 0, 0, 0))
        ax = round(spec["anchor"][0] * OUT_W)
        ay = round(spec["anchor"][1] * OUT_H)
        px_x = ax - padded.width // 2
        px_y = ay - pad - round(pose.height * spec["faceRatio"])

        for layer_art in (outer_glow, inner_rim, padded):
            layer = Image.new("RGBA", (OUT_W, OUT_H), (0, 0, 0, 0))
            layer.paste(layer_art, (px_x, px_y))
            full.alpha_composite(layer)

        # Clip cleanly to the exact wedge polygon so shoulders tuck behind the comic gutters!
        clip = build_wedge_clip_mask(slot_id)
        f_alpha = full.getchannel("A")
        f_px = f_alpha.load()
        c_px = clip.load()
        for y in range(OUT_H):
            for x in range(OUT_W):
                if c_px[x, y] == 0:
                    f_px[x, y] = 0
        full.putalpha(f_alpha)

        # Crop to exact wedge bounding box (same normalized rect as wedge mask for 1-to-1 alignment!)
        bbox = clip.getbbox()
        assert bbox is not None
        x0, y0, x1, y1 = bbox
        cropped = full.crop(bbox)
        norm_box = (x0 / OUT_W, y0 / OUT_H, (x1 - x0) / OUT_W, (y1 - y0) / OUT_H)
        out[slot_id] = (cropped, norm_box)

    return out


def make_preview(
    backdrop_2x: Image.Image,
    frame_2x: Image.Image,
    hex_glow_2x: Image.Image,
    hex_box: tuple[float, float, float, float],
    masks_2x: dict[str, tuple[Image.Image, tuple[float, float, float, float]]],
    bosses_2x: dict[str, tuple[Image.Image, tuple[float, float, float, float]]],
) -> Image.Image:
    """Renders a realistic preview showing all 6 uniform polygon-clipped boss busts,
    hover glow on TR (Xu Wenxu), cleared veil on BR (Dormama), origin icons, and center hex."""
    canvas = backdrop_2x.copy()

    # Hover glow demo on TR
    tr_mask, tr_box = masks_2x["tr"]
    tr_tint = Image.new("RGBA", tr_mask.size, (255, 92, 108, 255))
    tr_tint.putalpha(tr_mask.getchannel("A").point(lambda a: int(a * 0.75)))
    canvas.alpha_composite(tr_tint, (round(tr_box[0] * OUT_W), round(tr_box[1] * OUT_H)))

    # Composite all 6 uniform polygon-clipped boss busts
    for spec in SLOTS:
        b_img, b_box = bosses_2x[spec["slot"]]
        canvas.alpha_composite(b_img, (round(b_box[0] * OUT_W), round(b_box[1] * OUT_H)))

    # Cleared dark veil demo on BR
    br_mask, br_box = masks_2x["br"]
    br_dim = Image.new("RGBA", br_mask.size, (10, 13, 22, 255))
    br_dim.putalpha(br_mask.getchannel("A").point(lambda a: int(a * 0.58)))
    canvas.alpha_composite(br_dim, (round(br_box[0] * OUT_W), round(br_box[1] * OUT_H)))

    # Foreground comic frame + gold center hexagon
    canvas.alpha_composite(frame_2x)

    # Center hex inner glow
    hg = Image.new("RGBA", hex_glow_2x.size, (255, 214, 72, 255))
    hg.putalpha(hex_glow_2x.getchannel("A").point(lambda a: int(a * 0.65)))
    canvas.alpha_composite(hg, (round(hex_box[0] * OUT_W), round(hex_box[1] * OUT_H)))

    # Overlay origin icons at planned HUD corners to verify zero face overlap
    icon_spots = {
        "ml": (0.045, 0.24),
        "tl": (0.115, 0.055),
        "tr": (0.885, 0.055),
        "mr": (0.955, 0.24),
        "br": (0.885, 0.945),
        "bl": (0.115, 0.945),
    }
    for spec in SLOTS:
        icon = render_icon(
            f"icon_origin_{spec['origin'].lower()}",
            add_outline(ORIGIN_ICONS[f"icon_origin_{spec['origin'].lower()}"]),
        ).resize((36, 36), Image.NEAREST)
        ux, uy = icon_spots[spec["slot"]]
        canvas.alpha_composite(icon, (round(ux * OUT_W - 18), round(uy * OUT_H - 18)))

    draw = ImageDraw.Draw(canvas)
    draw.text((OUT_W // 2 - 28, OUT_H // 2 - 44), "RESET IN", fill=(160, 180, 220, 255))
    draw.text((OUT_W // 2 - 36, OUT_H // 2 - 18), "00:54:05", fill=(255, 238, 146, 255))
    draw.text((OUT_W // 2 - 66, OUT_H // 2 + 22), "ONLY SELECTED ORIGIN", fill=(235, 242, 255, 255))

    return canvas


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)

    backdrop = make_backdrop().resize((OUT_W, OUT_H), Image.NEAREST)
    backdrop.save(OUT_DIR / "origin_hub_backdrop.png")
    print(f"Wrote origin_hub_backdrop.png ({backdrop.width}x{backdrop.height})")

    frame = make_frame().resize((OUT_W, OUT_H), Image.NEAREST)
    frame.save(OUT_DIR / "origin_hub_frame.png")
    print(f"Wrote origin_hub_frame.png ({frame.width}x{frame.height})")

    hex_glow_1x, hex_box = make_hex_glow()
    hex_glow = hex_glow_1x.resize((hex_glow_1x.width * SCALE, hex_glow_1x.height * SCALE), Image.NEAREST)
    hex_glow.save(OUT_DIR / "origin_hub_hex_glow.png")
    print(f"Wrote origin_hub_hex_glow.png ({hex_glow.width}x{hex_glow.height}) box={tuple(round(v, 6) for v in hex_box)}")

    masks_1x = make_wedge_masks()
    masks_2x: dict[str, tuple[Image.Image, tuple[float, float, float, float]]] = {}
    for slot_id, (m1, box) in masks_1x.items():
        m2 = m1.resize((m1.width * SCALE, m1.height * SCALE), Image.NEAREST)
        m2.save(OUT_DIR / f"origin_hub_wedge_{slot_id}.png")
        masks_2x[slot_id] = (m2, box)
        print(f"Wrote origin_hub_wedge_{slot_id}.png ({m2.width}x{m2.height}) box={tuple(round(v, 6) for v in box)}")

    bosses_2x = make_boss_busts()
    for slot_id, (b2, box) in bosses_2x.items():
        b2.save(OUT_DIR / f"origin_hub_boss_{slot_id}.png")
        print(f"Wrote origin_hub_boss_{slot_id}.png ({b2.width}x{b2.height}) box={tuple(round(v, 6) for v in box)}")

    preview = make_preview(backdrop, frame, hex_glow, hex_box, masks_2x, bosses_2x)
    preview.save(PREVIEW_PATH)
    print(f"Wrote preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
