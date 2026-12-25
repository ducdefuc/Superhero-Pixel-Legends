"""Makes the 512x512 icons of the Emperor God event's nine developer products (docs/EMPEROR_GOD.md).

Everything on them is the game's own art, scaled by whole numbers with nearest-neighbor; only the light and the
"+3" are made here. Roblox shows a product's icon small and can cut it to a circle, so each has one subject and
nothing that matters in the corners. The numbers of a pack aren't on its icon: they'd have to change with it.

    python tools/events/make_product_icons.py

It writes `src/assets/Limited_Events/product_icons/<product>.png` and `build/product_icons_preview.png` (each at
full size, and as the 150 and 60 pixel circles). They go on the products with Open Cloud's `imageFile`.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "ui"))
import make_event_thumbnail as art  # noqa: E402
import make_shop_icons as shop  # noqa: E402

SIZE = 512
art.W = art.H = SIZE
ROOT = art.ROOT
OUT = art.ART / "product_icons"
UI = ROOT / "src" / "assets" / "UI"
PREVIEW = ROOT / "build" / "product_icons_preview.png"
DEMISE = ROOT / "src" / "assets" / "Heroes" / "Range" / "Divine" / "dr_demise.png"

MIDDLE = SIZE // 2
# A background: its dark edge, its lit middle, and the light behind the subject.
GOLD = ((22, 12, 26), (122, 66, 20), (255, 176, 48))
GREEN = ((6, 20, 22), (14, 92, 58), (72, 240, 140))
RED = ((30, 8, 22), (140, 28, 44), (255, 150, 90))
VIOLET = ((14, 8, 36), (74, 36, 128), (190, 150, 255))


PLUS_THREE = [
    ".........######.",
    "........########",
    "..##....##....##",
    "..##..........##",
    "######.....####.",
    "######.....####.",
    "..##..........##",
    "..##....##....##",
    "........########",
    ".........######.",
]


def background(colors, seed: int, beams: int = 18) -> art.Canvas:
    """A lit middle with beams, in blocks of 4 like the art on it."""
    edge, middle, light = (np.array(c, dtype=float) for c in colors)
    y, x = np.mgrid[0 : SIZE // 4, 0 : SIZE // 4] * 4 + 2
    far = np.clip(np.hypot(x - MIDDLE, y - MIDDLE) / 330, 0, 1)
    far = (np.round(far * 9) / 9)[..., None]
    small = middle * (1 - far) + edge * far
    c = art.Canvas(small.repeat(4, 0).repeat(4, 1))
    c.screen(art.rays(MIDDLE, MIDDLE, beams, 420, seed)[..., None] * light, 0.34)
    c.screen(np.clip(1 - art.radial(MIDDLE, MIDDLE, 250, 250), 0, 1)[..., None] ** 1.6 * light, 0.42)
    return c


def small_art(path: Path, pixel: int = 4) -> art.Sprite:
    """An icon saved in big pixels, read back one pixel a square and cut to what's drawn."""
    image = Image.open(path).convert("RGBA")
    image = image.resize((image.width // pixel, image.height // pixel), Image.Resampling.NEAREST)
    image = image.crop(image.getbbox())
    pixels = np.asarray(image).astype(float)
    return art.Sprite(pixels[..., :3], pixels[..., 3] >= 128)


def pose(path: Path, box: tuple[int, int, int, int], clear: tuple[tuple[int, int], ...] = ()) -> art.Sprite:
    """A hero cut from a sheet: crisp, without the loose sparks and the pale fringe. `clear`: corners at the top
    left (their width and height) with an effect that touches him."""
    pixels = np.array(Image.open(path).convert("RGBA").crop(box)).astype(float)
    for wide, high in clear:
        pixels[:high, :wide, 3] = 0
    mask = art.biggest(pixels[..., 3] >= 128, 900)
    rgb = art.crisp(pixels[..., :3])
    return art.Sprite(rgb, art.without_fringe(rgb, mask))


def place(c: art.Canvas, sprite: art.Sprite, cx: int, cy: int, scale: int, light, glow: float = 0.8) -> None:
    """The sprite centred on (cx, cy), with its shadow and a rim of light."""
    x, y = cx - sprite.mask.shape[1] * scale // 2, cy - sprite.mask.shape[0] * scale // 2
    _, area = c.layer(sprite, x, y, scale)
    c.shadow(area, 14, 0.8, 8)
    c.halo(area, light, 12, glow)
    c.put(sprite, x, y, scale)


def tokens(pile: int, scale: int, seed: int) -> art.Canvas:
    c = background(GREEN if pile < 4 else GOLD, seed, 12 + pile * 4)
    coins = small_art(art.ART / f"doom_tokens_{pile}.png")
    middle = MIDDLE + 6
    if pile == 4:
        # The Vault's is twice as high: the same pile again behind it.
        place(c, coins.flip(), MIDDLE, middle - 64, scale, GOLD[2], 1.0)
        middle += 44
    place(c, coins, MIDDLE, middle, scale, GOLD[2], 0.4 + pile * 0.15)
    return c


def emperor(colors, seed: int, cx: int = MIDDLE, top: int = 62) -> art.Canvas:
    """The Emperor God before his seal, down to where the icon ends."""
    c = background(colors, seed)
    c.blaze(art.piece("BossUltSealGrand", outlined=True), MIDDLE - 287, MIDDLE - 292, 1, ((8, 0.4), (30, 0.5)), 0.7)
    him = pose(art.ART / "emperor_god.webp", (12, 48, 220, 285), clear=((49, 112),))
    scale = 3
    x = cx - 122 * scale
    _, area = c.layer(him, x, top, scale)
    c.shadow(area, 16, 0.8)
    c.halo(area, GOLD[2], 12, 0.8)
    c.put(him, x, top, scale)
    return c


def skin() -> art.Canvas:
    return emperor(GOLD, 3)


def gift() -> art.Canvas:
    c = emperor(RED, 5, top=30)
    place(c, small_art(UI / "icon_more_rewards.png"), MIDDLE + 6, 388, 9, GOLD[2], 0.6)
    return c


def bundle() -> art.Canvas:
    c = emperor(VIOLET, 7, top=22)
    for name, cx, cy, scale in (
        ("icon_ore", 112, 346, 6),
        ("icon_emblem", 386, 356, 6),
        ("icon_gem", 184, 424, 8),
        ("icon_infinity_gem", 316, 412, 10),
    ):
        place(c, small_art(UI / f"{name}.png"), cx, cy, scale, GOLD[2], 0.35)
    return c


def demise() -> art.Canvas:
    c = background(GREEN, 11)
    ring = pose(DEMISE, (300, 365, 485, 535))
    c.blaze(ring, MIDDLE - 277, MIDDLE - 262, 3, ((8, 0.4), (30, 0.6)), 0.55)
    him = pose(DEMISE, (6, 20, 180, 208), clear=((66, 30), (52, 48)))
    x, y = MIDDLE - 112 * 4, 66
    _, area = c.layer(him, x, y, 4)
    c.shadow(area, 16, 0.8)
    c.halo(area, GREEN[2], 12, 0.9)
    c.put(him, x, y, 4)
    return c


def luck() -> art.Canvas:
    """The event's mask in the rainbow of SUPER LUCK, and how many fights."""
    c = background(VIOLET, 13)
    y, x = np.mgrid[0 : SIZE // 4, 0 : SIZE // 4] * 4 + 2 - MIDDLE
    beams = art.rays(MIDDLE, MIDDLE, 24, 460, 13)
    around = (np.arctan2(y, x) / (2 * np.pi)) % 1
    c.screen(art.rainbow(around, 0.0).repeat(4, 0).repeat(4, 1) * np.sqrt(beams)[..., None], 1.0)
    helm = art.true_pixels("emperor_god_gear.png", (694, 118, 1032, 470), (8.0, 10.2), (11.87, 10.78))
    place(c, helm, MIDDLE, 184, 10, (255, 255, 255), 0.7)
    lit = np.pad(np.array([[cell == "#" for cell in row] for row in PLUS_THREE]), 1)
    mask = lit.copy()
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            mask |= art.shifted(lit, dx, dy)
    along = np.repeat(np.linspace(0, 0.85, lit.shape[1])[None], lit.shape[0], 0)
    ink = np.array(shop.INK[:3], dtype=float)
    place(c, art.Sprite(np.where(lit[..., None], art.rainbow(along, 0.05), ink), mask), MIDDLE, 400, 14, (255, 255, 255), 0.6)
    return c


PRODUCTS = {
    "emperor_god_skin": skin,
    "gift_emperor_god_skin": gift,
    "emperor_god_bundle": bundle,
    "dr_demise": demise,
    "super_luck_fights": luck,
    "doom_token_pouch": lambda: tokens(1, 8, 21),
    "doom_token_sack": lambda: tokens(2, 6, 22),
    "doom_token_chest": lambda: tokens(3, 5, 23),
    "doom_token_vault": lambda: tokens(4, 4, 24),
}


def circle(image: Image.Image, size: int) -> Image.Image:
    mask = Image.new("L", (size * 4, size * 4), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, size * 4 - 1, size * 4 - 1), fill=255)
    small = image.resize((size, size), Image.Resampling.LANCZOS).convert("RGBA")
    small.putalpha(mask.resize((size, size), Image.Resampling.LANCZOS))
    return small


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (3 * 740, 3 * 530), (36, 38, 46, 255))
    for index, (name, draw) in enumerate(PRODUCTS.items()):
        image = Image.fromarray(np.clip(draw().rgb, 0, 255).round().astype(np.uint8))
        assert image.size == (SIZE, SIZE)
        image.save(OUT / f"{name}.png", optimize=True)
        x, y = index % 3 * 740 + 10, index // 3 * 530 + 9
        sheet.paste(image, (x, y))
        sheet.alpha_composite(circle(image, 150), (x + 535, y + 60))
        sheet.alpha_composite(circle(image, 60), (x + 580, y + 260))
        print(f"{name}.png  {(OUT / f'{name}.png').stat().st_size / 1000:.0f} KB")
    sheet.convert("RGB").save(PREVIEW)
    print(PREVIEW.relative_to(ROOT))


if __name__ == "__main__":
    main()
