"""Makes the 512x512 icons of the Secret skins' developer products (docs/SKINS.md): for each skin on sale one of the
skin, one of its gift and one of its weekly bundle if it has one, in the look of the Emperor God's (tools/events).

    python tools/skins/make_product_icons.py

It needs the skins cut (`python tools/sprites/build.py cut <id>`), and writes
`src/assets/Skins/product_icons/<product>.png` and `build/skin_product_icons_preview.png` (each at full size, and as
the 150 and 60 pixel circles Roblox may show). They go on the products with Open Cloud's `imageFile`.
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
MIDDLE, GOLD = event.MIDDLE, event.GOLD
CUT = ROOT / "build" / "sprites"
OUT = ROOT / "src" / "assets" / "Skins" / "product_icons"
PREVIEW = ROOT / "build" / "skin_product_icons_preview.png"

# Each skin's file name, its background (edge, lit middle, light), the ring behind it, and how far right of the
# middle and down its picture's middle and top are.
SKINS = {
    "RedWitchSecret": ("scarlet_hex", ((26, 5, 14), (128, 20, 44), (255, 92, 122)), "Sigil", 0, 34),
    "ProfessorMagnetSecret": ("magnet_x", ((13, 9, 24), (72, 48, 112), (198, 150, 255)), "FieldRing", 0, 34),
    "CrisisSecret": ("mega_crisis", ((4, 10, 28), (16, 60, 130), (84, 196, 255)), "Core", 0, 34),
    "SaberSecret": ("crimson_beast", ((18, 12, 8), (96, 62, 26), (255, 206, 110)), "Burst", 0, 20),
    "InvisibleHeroSecret": ("ace_field", ((4, 13, 30), (20, 76, 138), (120, 220, 255)), "Lens", 0, 44),
    "OracleSecret": ("spectral_oracle", ((4, 17, 22), (18, 92, 106), (150, 246, 252)), "Halo", 0, 30),
    "GodKillerSecret": ("slayer_of_gods", ((13, 5, 24), (72, 26, 122), (206, 134, 255)), "Rift", 0, 34),
}
# The arena's skin is sold on its own only.
NO_BUNDLE = {"GodKillerSecret"}
# The ring's width, and the skin's own art twice as big.
RING, SCALE = 470, 2
# What's in the bundle, lying in front of them.
CONTENTS = (
    ("icon_ore", 112, 346, 6),
    ("icon_emblem", 386, 356, 6),
    ("icon_gem", 184, 424, 8),
    ("icon_infinity_gem", 316, 412, 10),
)


def sprite(name: str, width: int | None = None) -> art.Sprite:
    image = Image.open(CUT / f"{name}.png").convert("RGBA")
    if width:
        image = image.resize((width, round(image.height * width / image.width)), Image.Resampling.NEAREST)
    pixels = np.asarray(image).astype(float)
    return art.Sprite(pixels[..., :3], pixels[..., 3] >= 128)


def hero(skin: str, lift: int, seed: int) -> art.Canvas:
    _, colors, ring, right, top = SKINS[skin]
    c = event.background(colors, seed)
    behind = sprite(f"{skin}Ult{ring}", RING)
    high, wide = behind.mask.shape
    c.blaze(behind, MIDDLE - wide // 2, MIDDLE - high // 2, 1, ((8, 0.3), (30, 0.4)), 0.5)
    him = sprite(f"{skin}Card")
    x, y = MIDDLE + right - him.mask.shape[1] * SCALE // 2, top - lift
    _, area = c.layer(him, x, y, SCALE)
    c.shadow(area, 16, 0.8)
    c.halo(area, colors[2], 12, 0.6)
    c.put(him, x, y, SCALE)
    return c


def gift(skin: str, seed: int) -> art.Canvas:
    c = hero(skin, 24, seed)
    event.place(c, event.small_art(event.UI / "icon_more_rewards.png"), MIDDLE + 6, 388, 9, GOLD[2], 0.6)
    return c


def bundle(skin: str, seed: int) -> art.Canvas:
    c = hero(skin, 30, seed)
    for name, cx, cy, scale in CONTENTS:
        event.place(c, event.small_art(event.UI / f"{name}.png"), cx, cy, scale, GOLD[2], 0.35)
    return c


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (3 * 740, len(SKINS) * 530), (36, 38, 46, 255))
    for row, skin in enumerate(SKINS):
        name = SKINS[skin][0]
        made = {f"{name}_skin": hero(skin, 0, 31 + row), f"gift_{name}_skin": gift(skin, 41 + row)}
        if skin not in NO_BUNDLE:
            made[f"{name}_bundle"] = bundle(skin, 51 + row)
        for column, (product, canvas) in enumerate(made.items()):
            image = Image.fromarray(np.clip(canvas.rgb, 0, 255).round().astype(np.uint8))
            assert image.size == (event.SIZE, event.SIZE)
            image.save(OUT / f"{product}.png", optimize=True)
            x, y = column * 740 + 10, row * 530 + 9
            sheet.paste(image, (x, y))
            sheet.alpha_composite(event.circle(image, 150), (x + 535, y + 60))
            sheet.alpha_composite(event.circle(image, 60), (x + 580, y + 260))
    sheet.convert("RGB").save(PREVIEW)
    print(f"{len(SKINS) * 3 - len(NO_BUNDLE)} icons in {OUT.relative_to(ROOT)}, preview {PREVIEW.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
