"""Generates crisp 16-bit Comic-Tech Arcade pixel-art icons for the MORE hub and SETTINGS menus.

All icons follow the exact visual standard of `make_icons.py` and `make_nav_icons.py`:
  - Shared Comic-Tech Arcade palette with crisp 1px comic-ink outlines (`k`)
  - 3-tone shading (highlight, mid, shadow) with clean silhouettes that read at any UI scale
  - 4x nearest-neighbor upscaling so Roblox texture compression stays razor sharp under
    `ResampleMode = Enum.ResamplerMode.Pixelated`.

Outputs:
  src/assets/UI/icon_more_*.png   24x24 -> 96x96 hub tile icons (Rewards, Codes, Settings,
                                  Leaderboard, Auction House, Guild, Hero Pass)
  src/assets/UI/icon_set_*.png    20x20 -> 80x80 Settings row icons (Damage Numbers, Screen
                                  Shake, Flashes, Comic Words, Master/Battle/Menu Audio)
  build/more_icons_preview.png    Magnified contact sheet on themed tile backgrounds for review
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "build" / "more_icons_preview.png"
UPLOAD_SCALE = 4

PALETTE: dict[str, tuple[int, int, int, int]] = {
    ".": (0, 0, 0, 0),
    # Comic ink outline
    "k": (10, 13, 22, 255),
    # Whites & metallic silvers
    "W": (255, 255, 255, 255),
    "s": (214, 232, 252, 255),
    "S": (136, 158, 194, 255),
    "d": (72, 88, 122, 255),
    # Hero Gold / Yellow / Amber / Bronze
    "Y": (255, 246, 168, 255),
    "y": (255, 206, 52, 255),
    "g": (232, 146, 24, 255),
    "o": (162, 78, 16, 255),
    # Hero Crimson / Red
    "R": (255, 128, 128, 255),
    "r": (234, 50, 68, 255),
    "m": (158, 22, 42, 255),
    "M": (94, 12, 28, 255),
    # Tech Cyan / Electric Cobalt Blue
    "C": (205, 252, 255, 255),
    "c": (64, 222, 255, 255),
    "b": (36, 138, 236, 255),
    "B": (18, 72, 162, 255),
    # Cosmic Violet / Purple
    "P": (244, 198, 255, 255),
    "p": (186, 92, 255, 255),
    "v": (116, 42, 208, 255),
    "V": (64, 20, 134, 255),
    # Arcade Magenta (Codes ticket)
    "Q": (255, 178, 238, 255),
    "q": (232, 64, 196, 255),
    "u": (132, 22, 114, 255),
    # Tactical Emerald
    "E": (188, 255, 214, 255),
    "e": (58, 224, 124, 255),
    "f": (22, 148, 78, 255),
    # Warm Wood (Auction Gavel)
    "L": (218, 152, 92, 255),
    "l": (162, 96, 46, 255),
    "w": (106, 56, 24, 255),
}


def make_grid(w: int, h: int) -> list[list[str]]:
    return [["." for _ in range(w)] for _ in range(h)]


def put(g: list[list[str]], x: int, y: int, ch: str) -> None:
    if 0 <= y < len(g) and 0 <= x < len(g[0]):
        g[y][x] = ch


def rect(g: list[list[str]], x0: int, y0: int, x1: int, y1: int, ch: str) -> None:
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(g, x, y, ch)


def add_outline(rows: list[str]) -> list[str]:
    """Inks every transparent pixel orthogonally adjacent to a colored pixel."""
    h, w = len(rows), len(rows[0])
    out = [list(r) for r in rows]
    for y in range(h):
        for x in range(w):
            if rows[y][x] != ".":
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and rows[ny][nx] not in ".k":
                    out[y][x] = "k"
                    break
    return ["".join(r) for r in out]


# ---------------------------------------------------------------------------
# 24x24 MORE HUB ICONS
# ---------------------------------------------------------------------------

def build_more_rewards() -> list[str]:
    """24x24 Gold-trimmed royal gift box with lush golden ribbon bow and comic sparkles."""
    return [
        "........................",
        "..Y..kkkk......kkkk.....",
        ".YWYkYYYYk....kYYYYk....",
        "..YkYYyyggk..kggyyYYk...",
        "...kYyykggkkkkggkyyYk.Y.",
        "....kggkYyyyyyyYkggk.YWY",
        "..kkkggkkYyyyyYkkggkkkY.",
        ".kRRRRRRkYyyyyYkRRRRRRk.",
        ".kRrrrrrkYyyyyYkrrrrrmk.",
        ".kRrrrrrkYyyyyYkrrrrrmk.",
        ".kmmmmmmkggggggkmmmmmmk.",
        "..kkkkkkkggggggkkkkkkk..",
        "..kRRRRrkYyyyyYkrrmmmk..",
        "..kRrrrrkYyyyyYkrrrmmk..",
        "..kRrrrrkYyyyyYkrrrmmk..",
        "..kRrrrrkYyyyyYkrrrmmk..",
        "..kRrrrrkYyyyyYkrrrmmk..",
        "..kRrrrrkYyyyyYkrrrmmk..",
        "..krmmmmkggggggkmmmmMk..",
        "..kmmMMmkgoooogkmmMMMk..",
        "..kkkkkkkkkkkkkkkkkkkk..",
        "........................",
        "........................",
        "........................",
    ]


def build_more_codes() -> list[str]:
    """24x24 Notched VIP arcade promo voucher / ticket with bright golden `#` emblem."""
    return [
        "........................",
        "........................",
        "........................",
        "..kkkkkkkkkkkkkkkkkkkk..",
        ".kYYYYYYYYYYYYYYYYYYYYk.",
        ".kYQQQQQQQQQQQQQQQQQQgk.",
        ".kYQqqqqqqqqqqqqqqqqqgk.",
        ".kYQqqkYYkqqqqkYYkqqqgk.",
        ".kkQqqkYykqqqqkYykqqqkk.",
        "..kQqkYYYYYYYYYYYYkqqk..",
        "..kQqkYyyyyyyyyyyykqqk..",
        "..kQqqkYykqqqqkYykqqqk..",
        "..kQqqkYykqqqqkYykqqqk..",
        "..kQqkYYYYYYYYYYYYkqqk..",
        "..kQqkYyyyyyyyyyyykqqk..",
        ".kkQqqkggkqqqqkggkqqqkk.",
        ".kYQqqkggkqqqqkggkqqqgk.",
        ".kYuuuuuuuuuuuuuuuuuugk.",
        ".kYggggggggggggggggggok.",
        "..kkkkkkkkkkkkkkkkkkkk..",
        "........................",
        "........................",
        "........................",
        "........................",
    ]


def build_more_settings() -> list[str]:
    """24x24 Chunky 8-tooth metallic silver cogwheel with glowing cyan mechanical core."""
    import math

    g = make_grid(24, 24)
    cx, cy = 11.5, 11.5
    for y in range(24):
        for x in range(24):
            dx, dy = x - cx, y - cy
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            # 8 crisp gear teeth around perimeter
            tooth = math.cos(8 * ang)
            outer_r = 9.9 if tooth > 0.22 else 7.6
            if 3.7 <= r <= outer_r:
                # Top-left metallic highlight, bottom-right deep steel
                shade = dx * 0.65 + dy * 0.85
                if r > outer_r - 1.2 and shade < -1.5:
                    ch = "W"
                elif shade < -2.2:
                    ch = "s"
                elif shade < 3.0:
                    ch = "S"
                else:
                    ch = "d"
                # Inner metallic bevel ring around core
                if 3.7 <= r <= 4.8:
                    ch = "d" if shade < 0 else "s"
                g[y][x] = ch
            elif r < 3.7:
                # Glowing cyan power core with dark ink separator
                if r >= 2.7:
                    g[y][x] = "k"
                elif dx + dy < -0.5:
                    g[y][x] = "C"
                elif r < 1.9:
                    g[y][x] = "c"
                else:
                    g[y][x] = "b"
    rows = ["".join(r) for r in g]
    return add_outline(rows)


def build_more_leaderboard() -> list[str]:
    """24x24 Golden championship trophy cup with handles, gleaming star, and dark pedestal."""
    return [
        "........................",
        ".....kkkkkkkkkkkkkk.....",
        "....kWWYYYYYYYYYYYYk....",
        ".kkkkYyyyyyyyyyyyygkkkk.",
        "kYYykYyyyyykkkyyyygkyggk",
        "kYgkYyyyyykWWkyyyyygkggk",
        "kYgkYyykkWWYYWWkkyygkggk",
        "kYgkkYyyykYYYYkyyygkkggk",
        ".kYgkYyyyykYYkyyyygkgok.",
        "..kggkYyyyykkyyyyygkook.",
        "...kkkYyyyyyyyyyygkkk...",
        ".....kYyyyyyyyyyygk.....",
        "......kYyyyyyyyygk......",
        ".......kYyyyyyygk.......",
        "........kggggggk........",
        ".........kYyygk.........",
        ".........kYyygk.........",
        "........kYYyyggk........",
        ".......kYYYYggggk.......",
        ".....kkkkkkkkkkkkkk.....",
        "....kssSSSSSSSSSSddk....",
        "....kSSdddddddddddkk....",
        "....kkkkkkkkkkkkkkkk....",
        "........................",
    ]


def build_more_auction() -> list[str]:
    """24x24 Angled gold-banded wooden auction gavel above a beveled sound block with impact sparks."""
    return [
        "........................",
        ".........kkkkk..........",
        "........kWWYYYk.........",
        ".......kYLLLyygk........",
        "......kYLLLLlyygk.......",
        ".....kYLLLLlllyygk......",
        "....kYLLLllllllgggk.....",
        "....kYLLllllllwwggk.....",
        "....kYggllllwwwggk......",
        ".....kYggllwwwggk.......",
        "......kYgggggggk........",
        ".......kYggglggk........",
        "....Y...kkkkLllk........",
        "...YWY.....kLLllk.......",
        "....Y.......kLLllk......",
        "..kkkkkkkkkk.kLLllk.....",
        ".kWWYYYYYYYYk.kLLllk....",
        ".kYLLLLLLLLLgkkLLlwk....",
        "kYLLLLlllllllgk.klwwk...",
        "kgggggggggggggok.kwwk...",
        "kkkkkkkkkkkkkkkk..kk....",
        "........................",
        "........................",
        "........................",
    ]


def build_more_guild() -> list[str]:
    """24x24 Heroic guild heraldry shield with golden crown top, royal cobalt/crimson halves, gold star."""
    return [
        "........................",
        "....kk....kkkk....kk....",
        "...kYYk..kWWYYk..kYYk...",
        "...kYyk..kYyyYk..kyYk...",
        "...kYYykkYYyyYYkkyYYk...",
        "...kYYYYYYYYYYYYYYYYk...",
        "...kYgggggggggggggggk...",
        "..kkYYYYYYYYYYYYYYYYkk..",
        ".kYYkccccccccrrrrrrkYYk.",
        ".kYgkccbbbbbbrmmmmmkggk.",
        ".kYgkcbBBBBkYYkmmmmkggk.",
        ".kYgkcbBBBkYyyYkmmmkggk.",
        ".kYgkcbbkYYYYYYYYkmkggk.",
        ".kYgkcbBBkYyyyyYkmMkggk.",
        "..kYkcbbBBkYyyYkmmMkYk..",
        "..kYgkcbBBkYkkYkmmkgok..",
        "...kYgkcbBBkBmkmmmkgok..",
        "....kYgkcbBBmmMMkgok....",
        ".....kYgkcbbmmMkgok.....",
        "......kYgkcbmMkgok......",
        ".......kYgkbbkgok.......",
        "........kYgkkook........",
        ".........kkkkkk.........",
        "........................",
    ]


def build_more_hero_pass() -> list[str]:
    """24x24 Gold-framed emerald pass card with a hero star over three rising steps (its tiers)."""
    return [
        "........................",
        ".....kkkkkkkkkkkkkk.....",
        "....kYYYYYYYYYYYYYYk....",
        "....kYyyyykkkkyyyygk....",
        "....kYykkkkkkkkkkygk....",
        "....kYkEEEeeeeeeekgk....",
        "....kYkEeeekkeeeekgk....",
        "....kYkEeekYYkeeekgk....",
        "....kYkekkkYYkkkekgk....",
        "....kYkkYYYYYYYYkkgk....",
        "....kYkekYYyyYYkekgk....",
        "....kYkeekYyyYkeekgk....",
        "....kYkekYykkyYkekgk....",
        "....kYkekykeekykfkgk....",
        "....kYkeekeeeekffkgk....",
        "....kYkeeeeefkkkkkgk....",
        "....kYkeeekkkkYYYkgk....",
        "....kYkkkkYYYkYyykgk....",
        "....kYkYYkYyykYyykgk....",
        "....kYkYykYyykYyykgk....",
        "....kYkkkkkkkkkkkkgk....",
        "....kgggggggggggggok....",
        ".....kkkkkkkkkkkkkk.....",
        "........................",
    ]


# ---------------------------------------------------------------------------
# 20x20 SETTINGS ROW ICONS
# ---------------------------------------------------------------------------

def build_set_damage() -> list[str]:
    """20x20 Crisp arcade '99!' damage popup in blazing gold/orange with corner impact sparks."""
    return [
        "....................",
        ".................Y..",
        "................YWY.",
        "..kkkkkk..kkkkkk.Y..",
        ".kWWYYYYkkWWYYYYk...",
        ".kYyyyygkkYyyyygk...",
        ".kYykgggkkYykgggk...",
        ".kYykgggkkYykgggk...",
        ".kYyyyygkkYyyyygk...",
        "..kgggggk.kgggggk...",
        "......kggk....kggk..",
        ".kkkkkkggkkkkkkggk..",
        ".kYyyyyggkYyyyyggk..",
        ".kgggggok.kgggggok..",
        "..kkkkkk...kkkkkk...",
        ".R..................",
        "RrR.................",
        ".R..................",
        "....................",
        "....................",
    ]


def build_set_shake() -> list[str]:
    """20x20 Comic-Tech screen frame with curved golden vibration/quake arcs on left and right."""
    return [
        "....................",
        "....................",
        ".....kkkkkkkkkk.....",
        "....kssssssssssk....",
        "..kkksBBBBBBBBskkk..",
        ".kYYksBCCCCCCBskYYk.",
        ".kYk.sBCccbbCBs.kYk.",
        "kYYk.sBCcWbbCBs.kYYk",
        "kYk..sBCbbbbCBs..kYk",
        "kYk..sBCbbbbCBs..kYk",
        "kYYk.sBCbbbbCBs.kYYk",
        ".kYk.sBBBBBBBBs.kYk.",
        ".kggksSddddddSskggk.",
        "..kkk.kkkkkkkk.kkk..",
        ".......kSddSk.......",
        ".....kksssssskk.....",
        ".....kkkkkkkkkk.....",
        "....................",
        "....................",
        "....................",
    ]


def build_set_flash() -> list[str]:
    """20x20 Radiant comic starburst flash in pure white, electric cyan, and gold."""
    return [
        ".........kk.........",
        "........kCCk........",
        "........kCWk........",
        "...kk...kCWk...kk...",
        "..kYYk..kCWk..kYYk..",
        "...kYyk.kCWk.kyYk...",
        "....kYykCWWCkyYk....",
        ".....kCCWWWWCCk.....",
        ".kkkkkCWWWWWWCkkkkk.",
        "kCCWWWWWWWWWWWWWWCCk",
        "kccWWWWWWWWWWWWWWcck",
        ".kkkkkCWWWWWWCkkkkk.",
        ".....kCCWWWWCCk.....",
        "....kYykCWWCkyYk....",
        "...kYyk.kCWk.kyYk...",
        "..kYYk..kCWk..kYYk..",
        "...kk...kCWk...kk...",
        "........kCck........",
        "........kcck........",
        ".........kk.........",
    ]


def build_set_comic() -> list[str]:
    """20x20 Spiky comic-book action burst callout with a bold exclamation mark inside."""
    return [
        ".........kk.........",
        "........kYYk........",
        "..kk...kYyyYk...kk..",
        ".kYYk..kYyyYk..kYYk.",
        ".kYyykkYyyyyYkkYyyk.",
        "..kYyyyYrrrrYyyyYk..",
        "..kYyyYrWWWrryyyYk..",
        ".kYyyyYrWWWrryyyyYk.",
        "kYYyyyYrWWWrryyyyYYk",
        "kYyyyyYrWWWrryyyyyYk",
        ".kYyyyYrrmrrryyyyYk.",
        "..kYyyYrrrrrryyyYk..",
        "..kYyyYrWWWrryyyYk..",
        ".kYyygYrWWWrrygyyYk.",
        ".kggk.kYrmrrYk.kggk.",
        "..kk..kggggggk..kk..",
        ".....kYyk..kggk.....",
        "....kYgk....kk......",
        "....kkk.............",
        "....................",
    ]


def build_set_audio() -> list[str]:
    """20x20 16-bit metallic speaker cone with three bright cyan sound waves."""
    return [
        "....................",
        "..........kk........",
        ".........kssk.......",
        "........kssSk..kk...",
        ".......kssSSk.kCCk..",
        "..kkkkkssSSSk..kCck.",
        ".kssssssSSSSk.kkcCk.",
        ".ksSSSSsSSSSkkCCkck.",
        ".ksSSSSsSSSSk.kCkkck",
        ".ksSSSSsSSSSk.kCkkck",
        ".ksSSSSsSSSSk.kCkkck",
        ".ksddddsSSSSkkCCkck.",
        ".kddddddsSSSk.kkcCk.",
        "..kkkkkdsSSSk..kCck.",
        ".......kddSSk.kCCk..",
        "........kddSk..kk...",
        ".........kddk.......",
        "..........kk........",
        "....................",
        "....................",
    ]


def build_set_sfx_battle() -> list[str]:
    """20x20 Crimson/gold speaker cone with blazing comic combat impact waves."""
    return [
        "....................",
        "..........kk........",
        ".........kRRk.......",
        "........kRrrk..kk...",
        ".......kRrrrk.kYYk..",
        "..kkkkkRrrrrk..kYyk.",
        ".kRRRRRRrrrrk.kkyYk.",
        ".kRrrrrRrrrrkkYYkyk.",
        ".kRrrrrRrrrrk.kYkkgk",
        ".kRrrrrRrrrrk.kYkkgk",
        ".kRrrrrRrrrrk.kYkkgk",
        ".kRmmmmRrrrrkkYYkyk.",
        ".kmmmmmmrrrrk.kkyYk.",
        "..kkkkkmrrrrk..kYyk.",
        ".......kmmrrk.kYYk..",
        "........kmmrk..kk...",
        ".........kmmk.......",
        "..........kk........",
        "....................",
        "....................",
    ]


def build_set_sfx_menu() -> list[str]:
    """20x20 Crisp golden double eighth-note chime for menu clicks & UI audio."""
    return [
        "....................",
        "........kkkkkkkkkk..",
        ".......kYYYYYYYYYYk.",
        ".......kYyyyyyyyygk.",
        ".......kYggggggggok.",
        ".......kYyk....kYyk.",
        ".......kYyk....kYyk.",
        ".......kYyk....kYyk.",
        ".......kYyk....kYyk.",
        ".......kYyk....kYyk.",
        "....kkkkYyk.kkkkYyk.",
        "...kYYYYyykkYYYYyyk.",
        "..kYYyyyyykkYyyyyygk",
        "..kYyyyyggkkYyyyggok",
        "..kgggggok.kgggggok.",
        "...kkkkkk...kkkkkk..",
        "....................",
        "....................",
        "....................",
        "....................",
    ]


def fix_rows(name: str, rows: list[str], expected_w: int, expected_h: int) -> list[str]:
    cleaned = [r.strip() for r in rows]
    if len(cleaned) != expected_h:
        raise ValueError(f"{name}: height {len(cleaned)} != {expected_h}")
    for i, r in enumerate(cleaned):
        if len(r) != expected_w:
            raise ValueError(f"{name} row {i}: width {len(r)} != {expected_w} ({r!r})")
    return cleaned


def render_icon(name: str, rows: list[str]) -> Image.Image:
    h, w = len(rows), len(rows[0])
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch not in PALETTE:
                raise ValueError(f"{name}: unknown color key {ch!r} at ({x}, {y})")
            px[x, y] = PALETTE[ch]
    return img


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)

    hub_specs = [
        ("icon_more_rewards", build_more_rewards(), 24, 24, (130, 36, 54, 255)),
        ("icon_more_codes", build_more_codes(), 24, 24, (108, 40, 134, 255)),
        ("icon_more_settings", build_more_settings(), 24, 24, (40, 64, 118, 255)),
        ("icon_more_leaderboard", build_more_leaderboard(), 24, 24, (58, 68, 92, 255)),
        ("icon_more_auction", build_more_auction(), 24, 24, (58, 68, 92, 255)),
        ("icon_more_guild", build_more_guild(), 24, 24, (58, 68, 92, 255)),
        ("icon_more_hero_pass", build_more_hero_pass(), 24, 24, (44, 112, 40, 255)),
    ]
    set_specs = [
        ("icon_set_damage", build_set_damage(), 20, 20, (26, 38, 68, 255)),
        ("icon_set_shake", build_set_shake(), 20, 20, (26, 38, 68, 255)),
        ("icon_set_flash", build_set_flash(), 20, 20, (26, 38, 68, 255)),
        ("icon_set_comic", build_set_comic(), 20, 20, (26, 38, 68, 255)),
        ("icon_set_audio", build_set_audio(), 20, 20, (26, 38, 68, 255)),
        ("icon_set_sfx_battle", build_set_sfx_battle(), 20, 20, (26, 38, 68, 255)),
        ("icon_set_sfx_menu", build_set_sfx_menu(), 20, 20, (26, 38, 68, 255)),
    ]

    all_specs = hub_specs + set_specs
    rendered: list[tuple[str, Image.Image, tuple[int, int, int, int]]] = []

    for name, raw_rows, w, h, bg in all_specs:
        rows = fix_rows(name, raw_rows, w, h)
        base = render_icon(name, rows)
        upscaled = base.resize((base.width * UPLOAD_SCALE, base.height * UPLOAD_SCALE), Image.Resampling.NEAREST)
        out_path = OUT_DIR / f"{name}.png"
        upscaled.save(out_path)
        rendered.append((name, base, bg))
        print(f"Wrote {out_path.name} ({w}x{h} -> {upscaled.width}x{upscaled.height})")

    cols = 5
    cell = 156
    rows_count = (len(rendered) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell + 20, rows_count * cell + 20), (14, 20, 38, 255))
    draw = ImageDraw.Draw(sheet)
    for idx, (name, base, bg) in enumerate(rendered):
        col = idx % cols
        row = idx // cols
        x0 = 10 + col * cell
        y0 = 10 + row * cell
        draw.rectangle([x0 + 6, y0 + 6, x0 + cell - 6, y0 + cell - 26], fill=bg, outline=(248, 198, 62, 255), width=2)
        prev_scale = 4
        preview = base.resize((base.width * prev_scale, base.height * prev_scale), Image.Resampling.NEAREST)
        px = x0 + (cell - preview.width) // 2
        py = y0 + 6 + (cell - 32 - preview.height) // 2
        sheet.alpha_composite(preview, (px, py))
        draw.text((x0 + 10, y0 + cell - 22), name.replace("icon_", ""), fill=(240, 245, 255, 255))

    sheet.save(PREVIEW_PATH)
    print(f"Wrote preview sheet: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
