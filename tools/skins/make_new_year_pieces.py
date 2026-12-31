"""The ultimate pieces the New Year skins' sheets have none of (storm clouds, the surfer's board, streamers for the
sorcerer's grasp, the crack in the queen's floor, Canto's gems...), recolored from the ones on the heroes' own sheets to the skins'
black and gold.

    python tools/skins/make_new_year_pieces.py [sheet ...]

Writes src/assets/Skins/new_year/pieces_<hero>.png, one per skin that needs any, the pieces left to right with a clear
gap between them; heroes.json names their parts in that skin's `extraEffects`. It prints each piece's part number.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))
from build import cut_value  # noqa: E402
from sheetlib import label_parts, load_rgba  # noqa: E402

OUT = ROOT / "src/assets/Skins/new_year"
GAP = 24
# From the darkest pixel of a piece to its lightest.
GOLD = [(0, (20, 10, 0)), (0.25, (112, 66, 6)), (0.5, (214, 146, 22)), (0.72, (252, 200, 64)), (0.88, (255, 238, 160)), (1, (255, 254, 244))]
DEEP_GOLD = [(0, (24, 12, 0)), (0.5, (150, 94, 12)), (1, (255, 214, 92))]
NIGHT = [(0, (6, 5, 9)), (0.4, (30, 27, 37)), (0.68, (62, 56, 70)), (0.84, (140, 104, 48)), (1, (248, 204, 96))]
STORM = [(0, (8, 8, 12)), (0.4, (46, 45, 56)), (0.7, (104, 102, 118)), (1, (216, 214, 224))]
STONE = [(0, (8, 8, 10)), (0.5, (72, 71, 80)), (1, (184, 182, 192))]
SMOKE = [(0, (14, 13, 18)), (0.5, (74, 72, 84)), (1, (190, 186, 196))]
SILK = [(0, (4, 3, 6)), (0.5, (36, 31, 42)), (1, (112, 98, 104))]


def ramp(piece: np.ndarray, stops: list, where: np.ndarray) -> None:
    """Recolors the pixels in `where` by how light they are among themselves."""
    if not where.any():
        return
    level = piece[..., :3].astype(float) @ np.array([0.35, 0.5, 0.15])
    low, high = np.percentile(level[where], [1, 99.5])
    share = np.clip((level - low) / max(1, high - low), 0, 1)
    for channel in range(3):
        channel_stops = [color[channel] for _, color in stops]
        colors = np.interp(share, [stop for stop, _ in stops], channel_stops).round()
        piece[..., channel] = np.where(where, colors, piece[..., channel])


def solid(piece: np.ndarray) -> np.ndarray:
    return piece[..., 3] > 0


def channels(piece: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    return tuple(piece[..., index].astype(int) for index in range(3))


def everything(stops: list):
    def recolor(piece: np.ndarray) -> None:
        ramp(piece, stops, solid(piece))

    return recolor


def cool_only(stops: list):
    """Only the blue and purple pixels: gold lightning, silver and black outlines stay."""

    def recolor(piece: np.ndarray) -> None:
        red, green, blue = channels(piece)
        ramp(piece, stops, solid(piece) & (blue - np.minimum(red, green) > 24) & (blue + 12 > red))

    return recolor


def streamer(piece: np.ndarray) -> None:
    """A tentacle turned into a party streamer: its back black silk, its red underside gold."""
    red, green, blue = channels(piece)
    under = solid(piece) & (red > blue + 8) & (red - green > 30)
    back = solid(piece) & ~under
    ramp(piece, SILK, back)
    ramp(piece, GOLD, under)


def marble(piece: np.ndarray) -> None:
    """Rock with something glowing green in it: the rock black and gray, the glow gold."""
    red, green, blue = channels(piece)
    bright = (green > 205) | ((green > 170) & (green >= red) & (green - blue > 15))
    glow = solid(piece) & (((green > red * 1.18) & (green - blue > 45)) | bright)
    ramp(piece, STONE, solid(piece) & ~glow)
    ramp(piece, GOLD, glow)


def gold_seam(piece: np.ndarray) -> None:
    """Rock with something glowing orange in it: only the glow changes, to gold."""
    red, _, blue = channels(piece)
    ramp(piece, GOLD, solid(piece) & (red > 130) & (red - blue > 85))


def same(_piece: np.ndarray) -> None:
    """Already gold."""


def robot_beam() -> np.ndarray:
    """The robot's sheet draws only the beam's front: its shaft, laid end to end and every other one mirrored, is the
    long beam the scene stretches from his chest to the enemy."""
    x0, y0, x1, y1 = 471, 820, 515, 914
    shaft = load_rgba(str(OUT / "mad_robot.webp"))[y0:y1, x0:x1].copy()
    shaft[shaft[..., 3] <= 128] = 0
    return np.concatenate([shaft, shaft[:, ::-1]] * 5, axis=1)


# From a gem's dark edge to its light: Canto's ten rings, but the red one, which his sheet has.
GEMS = {
    "ice": [(0, 48, 74), (36, 178, 228), (206, 250, 255)],
    "dusk": [(38, 4, 78), (136, 62, 220), (226, 196, 255)],
    "ember": [(92, 28, 0), (244, 118, 22), (255, 222, 160)],
    "dawn": [(104, 84, 40), (255, 236, 164), (255, 255, 250)],
    "green": [(0, 54, 14), (34, 168, 56), (188, 255, 190)],
    "violet": [(74, 0, 72), (212, 62, 196), (255, 200, 250)],
    "amber": [(104, 58, 0), (255, 192, 36), (255, 246, 190)],
    "white": [(84, 84, 98), (220, 220, 232), (255, 255, 255)],
    "blue": [(0, 18, 96), (42, 92, 230), (188, 214, 255)],
}


def gem_ring(name: str):
    """The sheet's ring with the red gem, with a gem of another color."""

    def draw() -> np.ndarray:
        rgba = load_rgba(str(OUT / "canto.webp"))
        labels, _ = label_parts(rgba, 128, 1)
        ring = cut_value(rgba, labels, 62).copy()
        red, green, blue = channels(ring)
        # Red, and the pink light on it: gold has far less blue than green.
        gem = solid(ring) & (red > 50) & ((red > green * 2.1) | ((red > green * 1.12) & (blue > green * 0.75)))
        ramp(ring, list(zip((0, 0.55, 1), GEMS[name])), gem)
        return ring

    return draw


# Skin sheet: the hero's entry in heroes.json, his piece, and how it's recolored (or a piece's name and what draws it).
PIECES = {
    "thunder_hero": [("ThunderHero", "cloud", everything(NIGHT)), ("ThunderHero_A", "gate", same)],
    "mad_robot": [("beam", robot_beam)],
    "storm_mutant": [("StormMutant_A", "cloud", cool_only(STORM)), ("StormMutant_A", "sky", cool_only(STORM))],
    "metal_surfer": [
        ("MetalSurfer", "crescent", everything(GOLD)),
        ("MetalSurfer_A", "comet", cool_only(GOLD)),
        ("MetalSurfer_A", "board", cool_only(GOLD)),
        ("MetalSurfer_A", "turn", cool_only(GOLD)),
        ("MetalSurfer_A", "catch", cool_only(GOLD)),
    ],
    "sorcerer_hero": [("SorcererHero_A", name, streamer) for name in ("grasp", "claw", "coil")],
    "mind_professor": [("MindProfessor", "brain", everything(GOLD)), ("MindProfessor_A", "halo", everything(GOLD))],
    "hellene": [("Hellene", "seam", everything(DEEP_GOLD))],
    "skull_rider": [("SkullRider", "eye", everything(GOLD))],
    "conqueror": [("Conqueror", "bar", everything(GOLD))],
    "canto": [(name, gem_ring(name)) for name in GEMS],
    "wonder_skroll": [
        ("WonderSkrollHero", "ring", everything(GOLD)),
        ("WonderSkrollHero_A", "spiral", everything(GOLD)),
        ("WonderSkrollHero_A", "ring", everything(GOLD)),
    ],
    "abom": [
        ("AbomHero", "crack", everything(GOLD)),
        ("AbomHero_A", "slab", marble),
        ("AbomHero_A", "spikes", marble),
        ("AbomHero_A", "veins", everything(GOLD)),
        ("AbomHero_A", "dust", everything(SMOKE)),
    ],
    "red_angry_hero": [
        ("RedAngryHeroHero_A", "dust", everything(SMOKE)),
        ("RedAngryHeroHero_A", "smoke", everything(SMOKE)),
    ],
    "mole_guy_gaginto": [
        ("MoleGuyGagintoHero", "crack", everything(GOLD)),
        ("MoleGuyGagintoHero_A", "crack", gold_seam),
        ("MoleGuyGagintoHero_A", "veins", gold_seam),
    ],
    "exudos": [("ExudosHero_A", name, everything(GOLD)) for name in ("disc", "shield", "table", "rim")],
}


def main() -> None:
    heroes = json.loads((ROOT / "tools/sprites/heroes.json").read_text(encoding="utf-8"))["heroes"]
    for sheet_name in sys.argv[1:] or PIECES:
        wanted = PIECES[sheet_name]
        pieces = []
        for spec in wanted:
            if len(spec) == 2:
                pieces.append((spec[0], spec[1]()))
                continue
            hero_id, name, recolor = spec
            hero = heroes[hero_id]
            sheet = hero.get("effectsSheet", hero)
            rgba = load_rgba(str(ROOT / sheet["source"]))
            labels, _ = label_parts(rgba, sheet["alpha"], sheet["dilate"])
            piece = cut_value(rgba, labels, hero["ultimateEffects"][name]).copy()
            recolor(piece)
            pieces.append((name, piece))
        width = sum(piece.shape[1] + GAP for _, piece in pieces) + GAP
        picture = np.zeros((max(piece.shape[0] for _, piece in pieces) + 2 * GAP, width, 4), np.uint8)
        x, spans = GAP, []
        for name, piece in pieces:
            picture[GAP : GAP + piece.shape[0], x : x + piece.shape[1]] = piece
            spans.append((name, x, x + piece.shape[1]))
            x += piece.shape[1] + GAP
        Image.fromarray(picture).save(OUT / f"pieces_{sheet_name}.png")
        _, parts = label_parts(picture, 128, 1)
        for name, start, end in spans:
            print(sheet_name, name, [part.id for part in parts if start - 2 <= part.x0 and part.x1 <= end + 2])


if __name__ == "__main__":
    main()
