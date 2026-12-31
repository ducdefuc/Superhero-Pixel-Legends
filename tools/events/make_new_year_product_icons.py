"""Makes the 512x512 icons of the New Year skins' developer products (docs/NEW_YEAR_EVENT.md): for each skin one of
the skin in front of the great clock, and one of its gift, in the look of the Secret skins' (tools/skins). And one for
each pack of fireworks, over the event's night, and one for the LIMITED HERO's bundle: him in both his looks.

    python tools/events/make_new_year_product_icons.py

It needs the skins cut (`python tools/sprites/build.py cut <id>`), reads their names and colors from SkinDefinitions,
and writes `src/assets/UI/NewYear/product_icons/<skin>.png`, `gift_<skin>.png`, `<pack>.png` and `<hero>Bundle.png` plus
a preview, `build/new_year_product_icons_preview.png`.
"""

from __future__ import annotations

import re
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "events"))
import make_product_icons as event  # noqa: E402

art = event.art
MIDDLE, GOLD = event.MIDDLE, event.GOLD
CUT = ROOT / "build" / "sprites"
NEW_YEAR = ROOT / "src" / "assets" / "UI" / "NewYear"
OUT = NEW_YEAR / "product_icons"
DEFINITIONS = ROOT / "src" / "ReplicatedStorage" / "Features" / "Skins" / "SkinDefinitions.luau"
PREVIEW = ROOT / "build" / "new_year_product_icons_preview.png"
# The clock's width, the skin's own art twice as big, and how far down its top is.
RING, SCALE, TOP = 478, 2, 40
# These are wide or low, so the whole of them shows further down.
RED, GOLDEN, BLUE, PURPLE = (255, 104, 92), (255, 196, 84), (104, 168, 255), (200, 128, 255)
# The packs' ids in NewYearConfig, their pictures, their light, and the bursts in the sky behind them.
PACKS = {
    "Fireworks100": ("pack_1.png", RED, (("peony", GOLDEN),)),
    "Fireworks500": ("pack_2.png", GOLDEN, (("peony", RED), ("ring", GOLDEN))),
    "Fireworks1500": ("pack_3.png", BLUE, (("willow", GOLDEN), ("star", BLUE), ("peony", RED))),
    "Fireworks5000": ("pack_4.png", PURPLE, (("crown", GOLDEN), ("peony", PURPLE), ("star", BLUE), ("ring", RED))),
}
# Where the bursts are (their middle) and how wide, and which of a burst's 16 pictures.
SKY = ((MIDDLE, 132, 400), (92, 150, 330), (420, 150, 330), (330, 70, 240))
BLOOM = 6
TOPS = {"JeanGravyNewYear": 62, "HelleneNewYear": 40, "AbomHeroNewYear": 56, "SkullRiderNewYear": 36}


def skins() -> dict[str, tuple[int, int, int]]:
    text = DEFINITIONS.read_text(encoding="utf-8")
    found = re.findall(r"(\w+NewYear) = newYear\(\s*\"[^\"]+\",\s*\"\w+\",\s*Color3\.fromRGB\((\d+), (\d+), (\d+)\)", text)
    return {skin: (int(r), int(g), int(b)) for skin, r, g, b in found}


def sprite(path: Path, width: int | None = None) -> art.Sprite:
    image = Image.open(path).convert("RGBA")
    if width:
        image = image.resize((width, round(image.height * width / image.width)), Image.Resampling.NEAREST)
    pixels = np.asarray(image).astype(float)
    return art.Sprite(pixels[..., :3], pixels[..., 3] >= 128)


def hero(skin: str, color: tuple[int, int, int], lift: int, seed: int) -> art.Canvas:
    night = (12, 8, 30)
    lit = tuple(round(n * 0.45 + c * 0.34) for n, c in zip((40, 22, 86), color))
    c = event.background((night, lit, color), seed)
    clock = sprite(NEW_YEAR / "dial.png", RING)
    high, wide = clock.mask.shape
    c.blaze(clock, MIDDLE - wide // 2, MIDDLE - high // 2, 1, ((8, 0.3), (30, 0.4)), 0.5)
    him = sprite(CUT / f"{skin}Card.png")
    x, y = MIDDLE - him.mask.shape[1] * SCALE // 2, TOPS.get(skin, TOP) - lift
    _, area = c.layer(him, x, y, SCALE)
    c.shadow(area, 16, 0.8)
    c.halo(area, color, 12, 0.6)
    c.put(him, x, y, SCALE)
    return c


def bundle(name: str) -> None:
    """The hero in front, his skin behind him, and the gems, ore and emblem tokens at their feet."""
    c = event.background(((12, 8, 30), (70, 36, 60), GOLDEN), 97)
    clock = sprite(NEW_YEAR / "dial.png", RING)
    high, wide = clock.mask.shape
    c.blaze(clock, MIDDLE - wide // 2, MIDDLE - high // 2, 1, ((8, 0.3), (30, 0.4)), 0.5)
    for cut, x, y in ((f"{name}NewYearCard", 196, 34), (f"{name}Card", -8, 50)):
        him = sprite(CUT / f"{cut}.png")
        _, area = c.layer(him, x, y, SCALE)
        c.shadow(area, 14, 0.8)
        c.halo(area, GOLDEN, 10, 0.55)
        c.put(him, x, y, SCALE)
    for icon, x, y, scale in (("icon_ore", 118, 432, 5), ("icon_emblem", 396, 432, 5), ("icon_gem", MIDDLE, 420, 6)):
        event.place(c, event.small_art(event.UI / f"{icon}.png"), x, y, scale, GOLD[2], 0.6)
    image = Image.fromarray(np.clip(c.rgb, 0, 255).round().astype(np.uint8))
    assert image.size == (event.SIZE, event.SIZE)
    image.save(OUT / f"{name}Bundle.png", optimize=True)


def make(job: tuple[int, str, tuple[int, int, int]]) -> None:
    index, skin, color = job
    gift = hero(skin, color, 24, 61 + index)
    event.place(gift, event.small_art(event.UI / "icon_more_rewards.png"), MIDDLE + 6, 388, 9, GOLD[2], 0.6)
    for name, canvas in ((skin, hero(skin, color, 0, 31 + index)), (f"gift_{skin}", gift)):
        image = Image.fromarray(np.clip(canvas.rgb, 0, 255).round().astype(np.uint8))
        assert image.size == (event.SIZE, event.SIZE)
        image.save(OUT / f"{name}.png", optimize=True)


def burst(name: str, wide: int, color: tuple[int, int, int]) -> art.Sprite:
    """One picture of a burst in full bloom, from its sheet of 4 by 4, in a color. The sparks' white hearts stay white."""

    def cell(sheet: str) -> np.ndarray:
        picture = Image.open(NEW_YEAR / f"{sheet}_{name}.png").convert("RGBA")
        side = picture.width // 4
        column, row = BLOOM % 4, BLOOM // 4
        picture = picture.crop((column * side, row * side, (column + 1) * side, (row + 1) * side))
        return np.asarray(picture.resize((wide, wide), Image.Resampling.NEAREST)).astype(float)

    body, heart = cell("burst"), cell("spark")
    rgb = body[..., :3] / 255 * np.array(color, dtype=float)
    hot = heart[..., 3:] / 255
    rgb = rgb * (1 - hot) + 255 * hot
    return art.Sprite(rgb, (body[..., 3] >= 90) | (heart[..., 3] >= 90))


def pack(name: str, index: int) -> None:
    picture, color, bursts = PACKS[name]
    c = event.background(((12, 8, 30), (52, 30, 104), color), 91 + index)
    for (x, y, wide), (kind, tint) in zip(SKY, bursts):
        c.blaze(burst(kind, wide, tint), x - wide // 2, y - wide // 2, 1, ((6, 0.35), (20, 0.3)), 0.9)
    box = sprite(NEW_YEAR / picture, 400)
    high, wide = box.mask.shape
    x, y = MIDDLE - wide // 2, event.SIZE - high - 22
    _, area = c.layer(box, x, y, 1)
    c.shadow(area, 16, 0.8)
    c.halo(area, color, 12, 0.5)
    c.put(box, x, y, 1)
    image = Image.fromarray(np.clip(c.rgb, 0, 255).round().astype(np.uint8))
    assert image.size == (event.SIZE, event.SIZE)
    image.save(OUT / f"{name}.png", optimize=True)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    found = skins()
    assert len(found) == 22, len(found)
    lines = 2 * ((len(found) + 6) // 7)
    with ProcessPoolExecutor(max_workers=6) as pool:
        list(pool.map(make, [(index, skin, color) for index, (skin, color) in enumerate(found.items())]))
    sheet = Image.new("RGB", (7 * 260, (lines + 1) * 260), (36, 38, 46))
    for index, name in enumerate(PACKS):
        pack(name, index)
        small = Image.open(OUT / f"{name}.png").resize((250, 250), Image.Resampling.LANCZOS)
        sheet.paste(small, (index * 260 + 5, lines * 260 + 5))
    bundle("HappyHogan")
    small = Image.open(OUT / "HappyHoganBundle.png").resize((250, 250), Image.Resampling.LANCZOS)
    sheet.paste(small, (len(PACKS) * 260 + 5, lines * 260 + 5))
    for index, skin in enumerate(found):
        for line, name in enumerate((skin, f"gift_{skin}")):
            small = Image.open(OUT / f"{name}.png").resize((250, 250), Image.Resampling.LANCZOS)
            sheet.paste(small, (index % 7 * 260 + 5, (index // 7 * 2 + line) * 260 + 5))
    sheet.save(PREVIEW)
    print(f"{len(found) * 2 + len(PACKS) + 1} icons in {OUT.relative_to(ROOT)}, preview {PREVIEW.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
