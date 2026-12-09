"""Generate a standalone 16-bit pixel-art Cosmic Star-Galaxy Nebula sprite with
organic transparent edges (zero card border or heavy frame!) to sit directly
behind the floating purple Summon orb on the Battle HUD.

Output (upscaled 3x nearest-neighbor for razor-sharp ResampleMode.Pixelated):
- src/assets/UI/summon_galaxy.png  (216x168, native 72x56)
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "tools" / "ui" / "preview_summon_galaxy.png"
SCALE = 3

CLEAR = (0, 0, 0, 0)

BAYER_4 = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


def bayer(x: int, y: int) -> float:
    return (BAYER_4[y & 3][x & 3] + 0.5) / 16.0


def rgba(r: int, g: int, b: int, a: int = 255) -> tuple[int, int, int, int]:
    return (r, g, b, a)


def make_summon_galaxy() -> Image.Image:
    w, h = 72, 56
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()

    # Rich 16-bit cosmic purple-galaxy palette with soft stepped alpha falloff at outer arms
    neb_outer = rgba(46, 22, 104, 165)
    neb_deep = rgba(74, 30, 152, 225)
    neb_mid = rgba(126, 48, 212, 255)
    neb_hi = rgba(186, 74, 246, 255)
    neb_pink = rgba(238, 116, 255, 255)
    neb_cyan = rgba(114, 232, 255, 255)
    neb_gold = rgba(255, 232, 136, 255)
    star_white = rgba(255, 252, 246, 255)

    cx, cy = 35.5, 24.5

    for y in range(h):
        for x in range(w):
            # Sweeping tilted spiral galaxy wrapping richly around the central purple orb
            ux = x - cx
            uy = y - cy
            cos_t = math.cos(-0.26)
            sin_t = math.sin(-0.26)
            rx = (ux * cos_t - uy * sin_t) / 33.5
            ry = (ux * sin_t + uy * cos_t) / 23.5
            r = math.hypot(rx, ry)
            if r > 1.12:
                continue

            ang = math.atan2(ry, rx)
            b = bayer(x, y)

            # Two bold luminous spiral arms + delicate cosmic stardust filaments
            arm_phase = ang * 2.0 - r * 4.6
            arms = (math.sin(arm_phase) * 0.5 + 0.5) ** 1.45
            wisps = (math.sin(ang * 3.0 - r * 6.8 + 1.0) * 0.5 + 0.5) ** 1.9

            # Radiant cosmic core + bright spiral arms sweeping past the orb edges into pure alpha
            core = max(0.0, 1.0 - r / 0.72)
            radial = max(0.0, 1.0 - r / 1.08)
            density = core * 0.85 + radial * (0.28 + 0.78 * arms) + radial * 0.20 * wisps

            # Organic dithered alpha cutoff — ZERO hard circle or box edge!
            if density < 0.24 + b * 0.30:
                continue

            # Inner luminous cosmic glow + cyan/pink spiral highlights along the sweeping arms
            if r < 0.26:
                px[x, y] = star_white if r < 0.15 else neb_pink
            elif density > 0.86 + (b - 0.5) * 0.18:
                px[x, y] = neb_cyan if (arms > 0.68 and r > 0.34 and r < 0.80) else neb_pink
            elif density > 0.66 + (b - 0.5) * 0.20:
                px[x, y] = neb_hi
            elif density > 0.48 + (b - 0.5) * 0.22:
                px[x, y] = neb_mid
            elif density > 0.34 + (b - 0.5) * 0.20:
                px[x, y] = neb_deep
            else:
                px[x, y] = neb_outer

    # Crisp 4-point twinkling pixel stars & diamond sparkles floating around the galaxy
    big_stars = [
        (11, 14, star_white, neb_cyan),
        (60, 11, star_white, neb_gold),
        (64, 31, star_white, neb_pink),
        (14, 37, star_white, neb_gold),
        (48, 7, star_white, neb_cyan),
    ]
    for sx, sy, core_c, halo_c in big_stars:
        px[sx, sy] = core_c
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = sx + dx, sy + dy
            if 0 <= nx < w and 0 <= ny < h:
                px[nx, ny] = halo_c
        # Extra 1px vertical/horizontal glint on largest stars
        if sx in (11, 60):
            for dx, dy in ((-2, 0), (2, 0), (0, -2), (0, 2)):
                nx, ny = sx + dx, sy + dy
                if 0 <= nx < w and 0 <= ny < h:
                    px[nx, ny] = rgba(halo_c[0], halo_c[1], halo_c[2], 150)

    # Fine scattered pixel stardust dots floating organically around the outer silhouette
    tiny_stars = [
        (6, 24, neb_cyan), (18, 8, neb_gold), (27, 5, star_white),
        (54, 18, neb_cyan), (66, 21, neb_gold), (56, 39, neb_cyan),
        (22, 41, neb_pink), (8, 32, neb_pink), (42, 42, neb_gold),
        (31, 44, neb_cyan), (49, 34, star_white), (19, 20, star_white),
    ]
    for sx, sy, col in tiny_stars:
        if 0 <= sx < w and 0 <= sy < h:
            px[sx, sy] = col

    return img


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)

    base = make_summon_galaxy()
    up = base.resize((base.width * SCALE, base.height * SCALE), Image.Resampling.NEAREST)
    out_path = OUT_DIR / "summon_galaxy.png"
    up.save(out_path)
    print(f"Saved {out_path} ({up.width}x{up.height})")

    # Preview over BOTH checkerboard AND the actual dark bottom-dock slate color (16, 14, 30)
    sheet = Image.new("RGBA", (500, 220), (16, 14, 30, 255))
    draw = ImageDraw.Draw(sheet)
    for cy in range(16, 16 + 172, 8):
        for cx in range(16, 16 + 220, 8):
            c = (44, 48, 72, 255) if ((cx + cy) // 8) % 2 == 0 else (30, 34, 54, 255)
            draw.rectangle([cx, cy, cx + 7, cy + 7], fill=c)

    sheet.alpha_composite(up, (18, 18))
    sheet.alpha_composite(up, (260, 18))

    # Also composite the existing purple orb on the right preview to see them together!
    orb_path = OUT_DIR / "icon_summon.png"
    if orb_path.exists():
        orb = Image.open(orb_path).convert("RGBA").resize((96, 96), Image.Resampling.NEAREST)
        sheet.alpha_composite(orb, (260 + (up.width - 96) // 2, 18 + (up.height - 96) // 2 - 4))

    draw.text((18, 196), "Alpha cutout (216x168)", fill=(255, 238, 146, 255))
    draw.text((260, 196), "With purple orb on dark dock", fill=(255, 238, 146, 255))
    sheet.save(PREVIEW_PATH)
    print(f"Preview saved to {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
