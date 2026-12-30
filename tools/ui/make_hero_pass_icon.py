"""Makes the 512x512 icon of the HERO PASS's developer product (docs/HERO_PASS.md): the pass's skin before his own ring of
gems in green, with the pass's ticket from the MORE menu, in the look of the skins' (tools/skins).

    python tools/ui/make_hero_pass_icon.py

It needs the skin cut (`python tools/sprites/build.py cut MasterosSecret`), and writes
`src/assets/HeroPass/product_icons/hero_pass_masteros.png` and `build/hero_pass_icon_preview.png` (at full size, and as the
150 and 60 pixel circles Roblox may show). It goes on the product with Open Cloud's `imageFile`. A later pass's skin takes
its place in SKIN and RING, under a new name in OUT.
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
OUT = ROOT / "src" / "assets" / "HeroPass" / "product_icons" / "hero_pass_masteros.png"
PREVIEW = ROOT / "build" / "hero_pass_icon_preview.png"
MIDDLE, GOLD = event.MIDDLE, event.GOLD
SKIN, RING, WIDE = "MasterosSecret", "MasterosSecretUltGems", 460
# The background's dark edge, its lit middle, and the skin's green light.
COLORS = ((8, 26, 14), (40, 104, 40), (150, 250, 96))
# The skin's own art, and where its top is; the ticket's middle (inside the circle) and its pixels' size.
SCALE, TOP = 2, 6
TICKET, TICKET_SCALE = (372, 372), 6


def sprite(name: str, width: int | None = None) -> art.Sprite:
    image = Image.open(CUT / f"{name}.png").convert("RGBA")
    if width:
        image = image.resize((width, round(image.height * width / image.width)), Image.Resampling.NEAREST)
    pixels = np.asarray(image).astype(float)
    return art.Sprite(pixels[..., :3], pixels[..., 3] >= 128)


def main() -> None:
    c = event.background(COLORS, 67)
    ring = sprite(RING, WIDE)
    high, wide = ring.mask.shape
    c.blaze(ring, MIDDLE - wide // 2, MIDDLE - high // 2, 1, ((8, 0.3), (30, 0.4)), 0.4)
    him = sprite(f"{SKIN}Card")
    x = MIDDLE - him.mask.shape[1] * SCALE // 2
    _, area = c.layer(him, x, TOP, SCALE)
    c.shadow(area, 16, 0.8)
    c.halo(area, COLORS[2], 12, 0.5)
    c.put(him, x, TOP, SCALE)
    ticket = event.small_art(event.UI / "icon_more_hero_pass.png")
    event.place(c, ticket, *TICKET, TICKET_SCALE, GOLD[2], 0.6)

    image = Image.fromarray(np.clip(c.rgb, 0, 255).round().astype(np.uint8))
    assert image.size == (event.SIZE, event.SIZE)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    image.save(OUT, optimize=True)
    sheet = Image.new("RGBA", (740, 530), (36, 38, 46, 255))
    sheet.paste(image, (10, 9))
    sheet.alpha_composite(event.circle(image, 150), (545, 69))
    sheet.alpha_composite(event.circle(image, 60), (590, 269))
    sheet.convert("RGB").save(PREVIEW)
    print(f"{OUT.relative_to(ROOT)}, preview {PREVIEW.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
