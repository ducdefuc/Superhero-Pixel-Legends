"""Makes the 512x512 icon of ELITE's developer product (docs/GUILDS.md, "The guild pass"): the season's skin before its own
ring in the guilds' night violet, with the medal of VALOR, in the look of the skins' (tools/skins).

    python tools/ui/make_elite_product_icon.py

It needs the skin cut (`python tools/sprites/build.py cut DarkBoltSecret`), and writes
`src/assets/Guild/product_icons/guild_pass_elite.png` and `build/elite_product_icon_preview.png` (at full size, and as the
150 and 60 pixel circles Roblox may show). It goes on the product with Open Cloud's `imageFile`. A later season's skin takes
its place in SKIN and RING.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "events"))
import make_product_icons as event  # noqa: E402

art = event.art
CUT = ROOT / "build" / "sprites"
OUT = ROOT / "src" / "assets" / "Guild" / "product_icons" / "guild_pass_elite.png"
PREVIEW = ROOT / "build" / "elite_product_icon_preview.png"
MIDDLE, GOLD = event.MIDDLE, event.GOLD
SKIN, RING, WIDE = "DarkBoltSecret", "DarkBoltSecretUltRing", 480
# The background's dark edge, its lit middle, and the skin's cyan light.
COLORS = ((14, 8, 36), (66, 44, 140), (120, 244, 250))
# The skin's own art, twice as big, and where its top is; the medal's middle (inside the circle) and its pixels' size.
SCALE, TOP = 2, 26
MEDAL, MEDAL_SCALE = (366, 376), 6


def sprite(name: str, width: int | None = None) -> art.Sprite:
    image = Image.open(CUT / f"{name}.png").convert("RGBA")
    if width:
        image = image.resize((width, round(image.height * width / image.width)), Image.Resampling.NEAREST)
    pixels = np.asarray(image).astype(float)
    return art.Sprite(pixels[..., :3], pixels[..., 3] >= 128)


def main() -> None:
    c = event.background(COLORS, 61)
    ring = sprite(RING, WIDE)
    high, wide = ring.mask.shape
    c.blaze(ring, MIDDLE - wide // 2, MIDDLE - high // 2, 1, ((8, 0.3), (30, 0.4)), 0.5)
    him = sprite(f"{SKIN}Card")
    x = MIDDLE - him.mask.shape[1] * SCALE // 2
    _, area = c.layer(him, x, TOP, SCALE)
    c.shadow(area, 16, 0.8)
    c.halo(area, COLORS[2], 12, 0.6)
    c.put(him, x, TOP, SCALE)
    event.place(c, event.small_art(event.UI / "Guild" / "valor.png"), *MEDAL, MEDAL_SCALE, GOLD[2], 0.6)

    image = Image.fromarray(np.clip(c.rgb, 0, 255).round().astype(np.uint8))
    assert image.size == (event.SIZE, event.SIZE)
    image.save(OUT, optimize=True)
    sheet = Image.new("RGBA", (740, 530), (36, 38, 46, 255))
    sheet.paste(image, (10, 9))
    sheet.alpha_composite(event.circle(image, 150), (545, 69))
    sheet.alpha_composite(event.circle(image, 60), (590, 269))
    sheet.convert("RGB").save(PREVIEW)
    print(f"{OUT.relative_to(ROOT)}, preview {PREVIEW.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
