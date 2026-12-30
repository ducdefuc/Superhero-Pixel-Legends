"""Makes the 512x512 icons of the Arena Tickets' and the boss tickets' developer products (docs/ARENA.md and
docs/GUILDS.md, "Tickets for Robux"): one, two and three of the game's own tickets in front of crossed light, in the look
of the Emperor God's (tools/events).

    python tools/ui/make_ticket_product_icons.py

It writes `src/assets/Arena/product_icons/<product>.png`, `src/assets/Guild/product_icons/<product>.png` and `build/ticket_product_icons_preview.png` (each at full
size, and as the 150 and 60 pixel circles Roblox may show). They go on the products with Open Cloud's `imageFile`.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "events"))
import make_product_icons as event  # noqa: E402

ASSETS = ROOT / "src" / "assets"
PREVIEW = ROOT / "build" / "ticket_product_icons_preview.png"
ARENA, BOSS = ASSETS / "UI" / "icon_arena_ticket.png", ASSETS / "UI" / "Guild" / "ticket.png"
MIDDLE = event.MIDDLE
# The arena's bronze, crimson and gold: dark edge, lit middle, light.
BRONZE = ((24, 14, 18), (112, 66, 40), (255, 178, 96))
CRIMSON = ((28, 8, 18), (128, 30, 44), (255, 150, 96))
GOLD = event.GOLD
# The guilds' night blue and violet.
NIGHT = ((10, 14, 32), (44, 62, 122), (134, 180, 255))
VIOLET = ((18, 10, 42), (84, 50, 158), (196, 160, 255))


def ticket(picture: Path, lean: float) -> event.art.Sprite:
    """A ticket turned by `lean` degrees, still in whole pixels."""
    flat = event.small_art(picture)
    pixels = np.dstack([flat.rgb, flat.mask * 255.0]).round().astype(np.uint8)
    turned = Image.fromarray(pixels, "RGBA").resize((flat.mask.shape[1] * 4, flat.mask.shape[0] * 4), Image.Resampling.NEAREST)
    turned = turned.rotate(lean, Image.Resampling.NEAREST, expand=True)
    turned = turned.resize((turned.width // 4, turned.height // 4), Image.Resampling.NEAREST)
    turned = np.asarray(turned.crop(turned.getbbox())).astype(float)
    return event.art.Sprite(turned[..., :3], turned[..., 3] >= 128)


def pack(picture: Path, colors, seed: int, tickets) -> event.art.Canvas:
    """`tickets`, back to front: how far right of the middle and down, the lean, and the pixels' size."""
    c = event.background(colors, seed, 12 + 4 * len(tickets))
    for right, down, lean, scale in tickets:
        event.place(c, ticket(picture, lean), MIDDLE + right, MIDDLE + down, scale, GOLD[2], 0.7)
    return c


ONE = ((0, 0, 14, 16),)
TWO = ((44, -72, -14, 13), (-30, 62, 14, 14))
THREE = ((62, -100, -24, 11), (-62, -52, 26, 12), (6, 78, 4, 14))


def smaller(tickets):
    """The same pile for the boss ticket, which is drawn in more and finer pixels."""
    return tuple((right, down, lean, round(scale * 0.74)) for right, down, lean, scale in tickets)


# By the folder in src/assets.
PRODUCTS = {
    "Arena/product_icons/arena_tickets_5": lambda: pack(ARENA, BRONZE, 31, ONE),
    "Arena/product_icons/arena_tickets_15": lambda: pack(ARENA, CRIMSON, 32, TWO),
    "Arena/product_icons/arena_tickets_40": lambda: pack(ARENA, GOLD, 33, THREE),
    "Guild/product_icons/boss_tickets_5": lambda: pack(BOSS, NIGHT, 41, smaller(ONE)),
    "Guild/product_icons/boss_tickets_15": lambda: pack(BOSS, VIOLET, 42, smaller(TWO)),
    "Guild/product_icons/boss_tickets_40": lambda: pack(BOSS, GOLD, 43, smaller(THREE)),
}


def main() -> None:
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (len(PRODUCTS) * 740, 530), (36, 38, 46, 255))
    for index, (name, draw) in enumerate(PRODUCTS.items()):
        image = Image.fromarray(np.clip(draw().rgb, 0, 255).round().astype(np.uint8))
        assert image.size == (event.SIZE, event.SIZE)
        out = ASSETS / f"{name}.png"
        out.parent.mkdir(parents=True, exist_ok=True)
        image.save(out, optimize=True)
        x = index * 740 + 10
        sheet.paste(image, (x, 9))
        sheet.alpha_composite(event.circle(image, 150), (x + 535, 69))
        sheet.alpha_composite(event.circle(image, 60), (x + 580, 269))
        print(f"{name}.png  {out.stat().st_size / 1000:.0f} KB")
    sheet.convert("RGB").save(PREVIEW)
    print(PREVIEW.relative_to(ROOT))


if __name__ == "__main__":
    main()
