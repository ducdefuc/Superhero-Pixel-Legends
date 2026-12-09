"""Generate a pure-white 16-bit pixel-art Comic Impact Shockwave Ring (tintable
to any hero/rarity color via ImageColor3) for high-dopamine Summon Reveal
portal detonations and Legendary/Mythic spotlight rings.

Output (upscaled 3x nearest-neighbor for razor-sharp ResampleMode.Pixelated):
- src/assets/UI/shockwave_ring.png  (192x192, native 64x64)
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "tools" / "ui" / "preview_shockwave_ring.png"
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


def make_shockwave_ring() -> Image.Image:
    size = 64
    img = Image.new("RGBA", (size, size), CLEAR)
    px = img.load()
    cx = cy = (size - 1) / 2.0

    for y in range(size):
        for x in range(size):
            dx = x - cx
            dy = y - cy
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            b = bayer(x, y)

            # Energetic comic jagged outer edge with 12 starburst flares + crisp inner shock ring
            spikes = (math.sin(ang * 12.0) * 0.5 + 0.5) ** 2.2 * 4.2
            mini_spikes = (math.sin(ang * 24.0 + 0.7) * 0.5 + 0.5) * 1.5
            outer_r = 25.5 + spikes + mini_spikes
            inner_r = 21.0 + spikes * 0.35

            if inner_r <= r <= outer_r:
                # Bright solid white leading shockwave crest fading inward with Bayer pixel dithering
                t = (r - inner_r) / max(outer_r - inner_r, 0.001)
                if t > 0.55:
                    px[x, y] = (255, 255, 255, 255)
                elif t > 0.25 + b * 0.35:
                    px[x, y] = (255, 255, 255, 200)
                elif t > b * 0.35:
                    px[x, y] = (255, 255, 255, 115)
            elif 16.5 <= r <= 18.2:
                # Subtle crisp secondary inner pixel echo ring
                if (int(round(ang * 16)) & 1) == 0 or b > 0.45:
                    px[x, y] = (255, 255, 255, 145)

    return img


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)

    base = make_shockwave_ring()
    up = base.resize((base.width * SCALE, base.height * SCALE), Image.Resampling.NEAREST)
    out_path = OUT_DIR / "shockwave_ring.png"
    up.save(out_path)
    print(f"Saved {out_path} ({up.width}x{up.height})")

    sheet = Image.new("RGBA", (220, 220), (14, 16, 36, 255))
    sheet.alpha_composite(up, (14, 14))
    draw = ImageDraw.Draw(sheet)
    draw.text((14, 204), "shockwave_ring (192x192)", fill=(255, 238, 146, 255))
    sheet.save(PREVIEW_PATH)


if __name__ == "__main__":
    main()
