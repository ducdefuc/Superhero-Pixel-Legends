"""Generates crisp pixel-art HUD icons for Superhero Pixel Legends.

Each icon is defined on an exact integer pixel grid with a Comic-Tech Arcade palette,
strictly validated for uniform row width, then nearest-neighbor upscaled 4x so Roblox
texture compression never blurs edges while `ResampleMode = Pixelated` stays razor sharp.

Outputs:
  src/assets/UI/<name>.png      Individual transparent PNG icons ready for upload
  build/ui_icons_preview.png    Magnified contact sheet on themed backgrounds for review
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "build" / "ui_icons_preview.png"
UPLOAD_SCALE = 4

# Shared Comic-Tech Arcade pixel palette
PALETTE: dict[str, tuple[int, int, int, int]] = {
    ".": (0, 0, 0, 0),
    # Comic ink outline
    "k": (10, 13, 22, 255),
    # Whites & silvers
    "W": (255, 255, 255, 255),
    "s": (210, 226, 248, 255),
    "S": (132, 152, 186, 255),
    "d": (68, 82, 114, 255),
    # Warm hero skin tones (for superhero bust icon)
    "h": (255, 214, 174, 255),
    "H": (224, 166, 126, 255),
    # Aged parchment tones (for XP scrolls)
    "a": (255, 246, 220, 255),
    "A": (236, 210, 158, 255),
    "t": (188, 150, 96, 255),
    "T": (132, 94, 52, 255),
    # Hero Gold / Yellow / Amber
    "Y": (255, 245, 168, 255),
    "y": (255, 206, 52, 255),
    "g": (236, 148, 24, 255),
    "o": (172, 86, 16, 255),
    # Hero Crimson / Red
    "R": (255, 124, 124, 255),
    "r": (235, 52, 68, 255),
    "m": (158, 22, 40, 255),
    # Tech Cyan / Diamond Blue
    "C": (205, 252, 255, 255),
    "c": (64, 222, 255, 255),
    "b": (32, 138, 236, 255),
    "B": (18, 72, 162, 255),
    "N": (12, 26, 84, 255),
    # Hero Royal Indigo / Cosmic Violet
    "P": (240, 192, 255, 255),
    "p": (182, 92, 255, 255),
    "v": (112, 42, 208, 255),
    "V": (60, 20, 134, 255),
    "Z": (8, 4, 14, 255),
    # Tactical Emerald / Support Mint
    "E": (188, 255, 214, 255),
    "e": (58, 224, 124, 255),
    "f": (22, 148, 78, 255),
    # Mystic Magenta (the Mystic origin)
    "Q": (255, 170, 236, 255),
    "q": (226, 64, 196, 255),
    "u": (124, 22, 108, 255),
    # Status-effect badges: a debuff's and a buff's background
    "x": (52, 18, 34, 255),
    "z": (14, 48, 44, 255),
}

ICONS: dict[str, list[str]] = {
    # 20x20 PLAY icon: Crossed superhero energy blades with golden star-bolt guards
    "icon_play": [
        "....................",
        ".kkkk..........kkkk.",
        ".kWWCk........kCWWk.",
        ".kWCCbk......kbCCWk.",
        "..kWCCbk....kbCCWk..",
        "...kWCCbk..kbCCWk...",
        "....kWCCbkkbCCWk....",
        ".....kWCCbbCCWk.....",
        "......kWCYYCWk......",
        ".......kYyyYk.......",
        "......kWCYYCWk......",
        ".....kWCCbbCCWk.....",
        "....kWkkbkkbkkWk....",
        "...kYYyk....kyYYk...",
        "..kYygk......kgyYk..",
        "..kggk........kggk..",
        ".krok..........kork.",
        ".kmmk..........kmmk.",
        "..kk............kk..",
        "....................",
    ],
    # 20x20 HEROES icon: Classic masked superhero bust with winged cowl, glowing comic eyes & gold crest
    "icon_heroes": [
        "....................",
        "......kkkkkkkk......",
        "....kkbbbbbbbbkk....",
        "...kbbccccccccbbk...",
        "..kbbccbbbbbbccbbk..",
        ".kkbbcbYYYYYYbcbbkk.",
        "kYYkbbcbYyyYbcbbkYYk",
        ".kYkkbbbbbbbbbbkkYk.",
        "..kkbbbkkkkkkbbbkk..",
        "...kbbkWWbbWWkbbk...",
        "...kbbkWbbbbWkbbk...",
        "...kbbbkkkkkkbbbk...",
        "....kbbhhhhhhbbk....",
        "....kbbhHHHHhbbk....",
        "...kkbbkkhhkkbbkk...",
        "..krrkbbbbbbbbkrrk..",
        ".krrrmkbYYYYbkmrrrk.",
        ".krrrmkbbYYbbkmrrrk.",
        "..kkkkkkkkkkkkkkkk..",
        "....................",
    ],
    # 20x20 SUMMON icon: Radiant round cosmic hero portal orb with 4-point comic star & sparkles
    "icon_summon": [
        ".........kk.........",
        "........kYYk........",
        "..k....kkYYkk....k..",
        ".kYk..kPPPPPPk..kYk.",
        "..k..kPPppppPPk..k..",
        "....kPPpvWWvpPPk....",
        "...kPPpvVWWVvppPk...",
        "..kPPpvVCWWCVvpPPk..",
        "..kPpvVCWWWWCVvpPk..",
        ".kYPpvWWWWWWWWvpPYk.",
        ".kYPpvWWWWWWWWvpPYk.",
        "..kPpvVCWWWWCVvpPk..",
        "..kPPpvVCWWCVvpPPk..",
        "...kPPpvVWWVvppPk...",
        "....kPPpvWWvpPPk....",
        "..k..kVVvvvvVVk..k..",
        ".kYk..kVVVVVVk..kYk.",
        "..k....kkYYkk....k..",
        "........kYYk........",
        ".........kk.........",
    ],
    # 18x16 GEM icon: Multi-faceted sparkling hero crystal diamond
    "icon_gem": [
        "..................",
        "....kkkkkkkkkk....",
        "...kCCCCCCCCCCk...",
        "..kCWWCCCCCCccCk..",
        ".kCWWWCCccccbbbbk.",
        ".kCWWCccbbbbBBBBk.",
        ".kCccbbbBBBBBBBBk.",
        "..kccbbbBBBBBBBk..",
        "...kcbbbBBBBBBk...",
        "....kbbbBBBBBk....",
        ".....kbbBBBBk.....",
        "......kbBBBk......",
        ".......kBBk.......",
        "........kk........",
        "..................",
        "..................",
    ],
    # 16x16 POWER icon: Blazing golden hero lightning bolt
    "icon_power": [
        "........kkkkkk..",
        ".......kYYYYYk..",
        "......kYYyyyyk..",
        ".....kYYyyyk....",
        "....kYYyyyk.....",
        "...kYYyyykkkk...",
        "..kYYyyyyyyyyk..",
        "..kYyyyyyyyyyk..",
        "..kkkkkkyyyggk..",
        ".......kyyggk...",
        "......kyyggk....",
        ".....kyyggk.....",
        "....kyyggk......",
        "...kyoggk.......",
        "...koggk........",
        "...kkkk.........",
    ],
    # 16x16 TANK role icon: Steel-blue hero shield with gold core star
    "icon_role_tank": [
        "....kkkkkkkk....",
        "..kkCCCCCCCCkk..",
        ".kCCbbbbbbbbCCk.",
        ".kCbbBBBBBBbbCk.",
        ".kCbBBkYYkBBbCk.",
        ".kCbBkYyyYkBbCk.",
        ".kCbBkYYYYkBbCk.",
        ".kCbBBkYYkBBbCk.",
        "..kCbBBBBBBbCk..",
        "..kCbbBBBBbbCk..",
        "...kCbbBBbbCk...",
        "....kCbbbbCk....",
        ".....kCbbCk.....",
        "......kCCk......",
        ".......kk.......",
        "................",
    ],
    # 16x16 FIGHTER role icon: Sharp clenched crimson-gold superhero power gauntlet
    "icon_role_fighter": [
        "................",
        "..kkk.kkk.kkk...",
        ".kRRrkRRrkRRrk..",
        ".kRrkkrrkkrrkk..",
        ".kRrrkrrrkrrrk..",
        ".kRrrrrrrrrrrmk.",
        "kkRrrrrrrrrrrmk.",
        "kRRkrrrrrrrrrmk.",
        "kRrkYYYYYYYYrmk.",
        ".kkkyyyyyyyymk..",
        "..krmmmmmmmmmk..",
        "..kmyYYYYYYymk..",
        "..kmooooooommk..",
        "...kkkkkkkkkk...",
        "................",
        "................",
    ],
    # 16x16 RANGE role icon: Electric-cyan hero targeting reticle & blast core
    "icon_role_range": [
        ".......kk.......",
        "......kCCk......",
        "....kkCccCkk....",
        "...kCCckkcCCk...",
        "..kCcck..kccCk..",
        "..kCck.kk.kcCk..",
        ".kCCk.kYYk.kCCk.",
        "kCCckkYyyYkkcCCk",
        "kCCckkYyyYkkcCCk",
        ".kCCk.kYYk.kCCk.",
        "..kCck.kk.kcCk..",
        "..kCcck..kccCk..",
        "...kCCckkcCCk...",
        "....kkCccCkk....",
        "......kCCk......",
        ".......kk.......",
    ],
    # 16x16 SUPPORT role icon: Radiant emerald hero cross with crisp white core
    "icon_role_support": [
        ".....kkkkkk.....",
        "....kEEEEEEk....",
        "....kEeeeeEk....",
        "....kEeWWeEk....",
        ".kkkkEeWWeEkkkk.",
        "kEEEEeeWWeeEEEEk",
        "kEeeeWWWWWWeeeEk",
        "kEeeWWWWWWWWeeEk",
        "kEeeeWWWWWWeeeEk",
        "kfffffeWWeeffffk",
        ".kkkkfeWWefkkkk.",
        "....kfeWWefk....",
        "....kfeffefk....",
        "....kffffffk....",
        ".....kkkkkk.....",
        "................",
    ],
    # 13x13 STAR icon: Crisp glowing pixel-art hero star
    "icon_star": [
        "......k......",
        ".....kYk.....",
        "....kYYyk....",
        "....kYyyk....",
        "kkkkYyyyykkkk",
        "kYYYyyyyyyggk",
        ".kYYyyyyyggk.",
        "..kYyyyyggk..",
        "..kYyykoggk..",
        ".kYyyk.koggk.",
        ".kggk...kggk.",
        ".kkk.....kkk.",
        ".............",
    ],
    # 13x13 SECRET STAR: Blazing neon-purple outer points framing a pitch-black void center
    # with a piercing white-violet heart spark (shown as 7 stars for Secret rarity).
    "icon_star_secret": [
        "......k......",
        ".....kPk.....",
        "....kPppk....",
        "....kpZZk....",
        "kkkkppZZpkkkk",
        "kPPpZZWZZppvk",
        ".kPpZZPZZpvk.",
        "..kpZZZZvvk..",
        "..kppZkZvvk..",
        ".kppZk.kZvvk.",
        ".kvvk...kvvk.",
        ".kkk.....kkk.",
        ".............",
    ],
    # 36x16 DIVINE GALAXY EMBLEM: One sweeping Challenger Gold + Electric Sapphire-Blue spiral
    # galaxy with a radiant starlight core and twin orbiting gold sparkles (replaces 7 stars for Divine).
    "icon_star_divine": [
        "....................................",
        "..Y............................C....",
        ".YWy.........kkkkkkkkkkk............",
        "..y........kkNbcccccccbbkkk.........",
        "..........kBbcyyyyyycccccbBkk.......",
        ".........kNBbYYyyyybbbBBbccbBk......",
        ".........kNNbyYYYYYggbNNNkBbbBk.....",
        ".....kkk.kNNbYYYWWWWYgbNNNkkNbBk....",
        "....kBbNkkNNNbgYWWWWYYYbNNk.kkk.....",
        ".....kBbbBkNNNbggYYYYYybNNk.........",
        "......kBbccbBBbbbyyyyYYbBNk.........",
        ".......kkBbcccccyyyyyycbBk..........",
        ".........kkkbbcccccccbNkk........Y..",
        "............kkkkkkkkkkk.........YWy.",
        "....C............................y..",
        "....................................",
    ],
    # 16x16 SPEED icon: Crisp double fast-forward chevrons >>
    "icon_speed": [
        "................",
        ".kkk....kkk.....",
        ".kWWk...kWWk....",
        ".kWWCk..kWWCk...",
        ".kWWCCk.kWWCCk..",
        ".kWWCCCkkWWCCCk.",
        ".kWWCCCCkWWCCCCk",
        ".kWWCCCCkWWCCCCk",
        ".kWWCCCkkWWCCCk.",
        ".kWWCCk.kWWCCk..",
        ".kWWCk..kWWCk...",
        ".kWWk...kWWk....",
        ".kkk....kkk.....",
        "................",
        "................",
        "................",
    ],
    # 16x16 PAUSE icon: Chunky crisp arcade pause bars ||
    "icon_pause": [
        "................",
        "..kkkkk..kkkkk..",
        ".kWWWWWk.kWWWWWk",
        ".kWssWWk.kWssWWk",
        ".kWssWWk.kWssWWk",
        ".kWssWWk.kWssWWk",
        ".kWssWWk.kWssWWk",
        ".kWssWWk.kWssWWk",
        ".kWssWWk.kWssWWk",
        ".kWssWWk.kWssWWk",
        ".kWSSWWk.kWSSWWk",
        ".kSSSSSk.kSSSSSk",
        "..kkkkk..kkkkk..",
        "................",
        "................",
        "................",
    ],
    # 16x16 RESUME icon: Chunky crisp arcade play triangle >
    "icon_resume": [
        "................",
        "...kkk..........",
        "...kWWkk........",
        "...kWWsskk......",
        "...kWWsssskk....",
        "...kWWsssssskk..",
        "...kWWssssssssk.",
        "...kWWssssssssk.",
        "...kWWsssssskk..",
        "...kWWsssskk....",
        "...kWWsskk......",
        "...kWWkk........",
        "...kkk..........",
        "................",
        "................",
        "................",
    ],
    # 16x16 BOSS icon: Symmetrical menacing pixel villain skull with crimson eyes
    "icon_boss": [
        "....kkkkkkkk....",
        "..kkWWWWWWWWkk..",
        ".kWWWWWWWWWWWWk.",
        ".kWWssssssssWWk.",
        "kWWssWWssWWssWWk",
        "kWsskkksSkkkssWk",
        "kWsskrrksrrkssWk",
        "kWsskkksSkkkssWk",
        "kWssssskksssssWk",
        ".kWssskkkksssWk.",
        ".kSSssssssssSSk.",
        "..kSSkSkSkkSSk..",
        "...kkSkSkSkkk...",
        "....kkkkkkkk....",
        "................",
        "................",
    ],
    # 16x16 HP stat icon: Crisp pixel comic heart with bright white specular glint
    "icon_hp": [
        "................",
        "..kkkk....kkkk..",
        ".kRRRRk..krrrrk.",
        "kRWWrrrkkrrmmmrk",
        "kRWrrrrkkrrrrrmk",
        "kRrrrrrrrrrrrrmk",
        "kRrrrrrrrrrrrrmk",
        ".krrrrrrrrrrrmk.",
        "..krrrrrrrrrmk..",
        "...krrrrrrrmk...",
        "....krrrrrmk....",
        ".....krrrmk.....",
        "......krmk......",
        ".......kk.......",
        "................",
        "................",
    ],
    # 16x16 ATK stat icon: Diagonal pixel energy blade for hero stat sheet
    "icon_atk": [
        "...........kkkk.",
        "..........kWWCCk",
        ".........kWWCCbk",
        "........kWWCCbk.",
        ".......kWWCCbk..",
        "......kWWCCbk...",
        ".....kWWCCbk....",
        "...kkWWCCbk.....",
        "..kYYkCCbk......",
        "...kYykck.......",
        "..kYyyYk........",
        ".kggkYyyk.......",
        ".krmk.kk........",
        ".kmmk...........",
        "..kk............",
        "................",
    ],
    # 16x16 CHECK icon: Crisp emerald equipped checkmark badge
    "icon_check": [
        "................",
        "................",
        "............kkk.",
        "...........kEEEk",
        "..........kEEeEk",
        ".........kEEeefk",
        "..kkk...kEEeefk.",
        ".kEEEk.kEEeefk..",
        ".kEeEEkEEeefk...",
        "..kEeeeeeefk....",
        "...kEeeeefk.....",
        "....kEeefk......",
        ".....kefk.......",
        "......kk........",
        "................",
        "................",
    ],
    # 16x16 LOCK icon: Steel-gold comic padlock for locked heroes & modes
    "icon_lock": [
        "................",
        ".....kkkkkk.....",
        "....kssssSSk....",
        "...ksskkkkSSk...",
        "...ksSk..kSSk...",
        "...ksSk..kSSk...",
        "..kkkkkkkkkkkk..",
        ".kYYYYYYYYYYYYk.",
        ".kYyyyyyyyyyygk.",
        ".kYyyykkkkkyygk.",
        ".kYyyykddkkyygk.",
        ".kYyyyykdkkyygk.",
        ".kggyyyyyyyyggk.",
        ".kggggggggggggk.",
        "..kkkkkkkkkkkk..",
        "................",
    ],
    # 16x16 SPARK icon: Electric starburst glint for Ultimate Ready & Summon Ready
    "icon_spark": [
        ".......kk.......",
        "......kYYk......",
        "......kWWk......",
        ".....kYWWYk.....",
        "..k..kYWWYk..k..",
        ".kYk.kYWWYk.kYk.",
        "..kkkYWWWWYkkk..",
        "kYYWWWWWWWWWWYYk",
        "kYYWWWWWWWWWWYYk",
        "..kkkYWWWWYkkk..",
        ".kYk.kYWWYk.kYk.",
        "..k..kYWWYk..k..",
        ".....kYWWYk.....",
        "......kWWk......",
        "......kYYk......",
        ".......kk.......",
    ],
    # 20x20 BAG icon: a crimson satchel with a gold buckle and a front pocket stripe, for the left rail's BAG
    # tile. A stand-in until the owner's own art.
    "icon_bag": [
        "....................",
        "......kkkkkkkk......",
        ".....krrrrrrrrk.....",
        ".....krk....krk.....",
        "..kkkkrkkkkkkrkkkk..",
        ".kRRRRRRRRRRRRRRRRk.",
        ".kRrrrrrrrrrrrrrrrk.",
        ".krrrrrrkkkkrrrrrrk.",
        ".kkkkkkkkYWkkkkkkkk.",
        ".krrrrrrkyykrrrrrrk.",
        ".krrrrrrkkkkrrrrrrk.",
        ".krrrrrrrrrrrrrrrmk.",
        ".krrrrrrrrrrrrrrrmk.",
        ".krrkkkkkkkkkkkkrmk.",
        ".krrkyyyyyyyyyykrmk.",
        ".krrkrrrrrrrrrrkrmk.",
        ".krrkkkkkkkkkkkkrmk.",
        ".kmmmmmmmmmmmmmmmmk.",
        "..kkkkkkkkkkkkkkkk..",
        "....................",
    ],
    # 17x17 CRIT icon: Crimson-red precision crosshair reticle with blazing gold-white bullseye
    "icon_crit": [
        ".......kkk.......",
        ".......kRk.......",
        "....kkkkRkkkk....",
        "...kRRrrRrrmmk...",
        "..kRrk.kRk.krmk..",
        "..kRk...k...kmk..",
        "..kRk..kkk..kmk..",
        "kkkkk.kYWYk.kkkkk",
        "kRRrRk.WrW.krmmmk",
        "kkkkk.kygyk.kkkkk",
        "..kmk..kkk..kmk..",
        "..kmk...k...kmk..",
        "..krmk.kmk.kmmk..",
        "...kmmrmrmmmmk...",
        "....kkkkmkkkk....",
        ".......kmk.......",
        ".......kkk.......",
    ],
    # 17x17 CRIT DMG icon: Jagged blazing crimson-orange-gold comic impact starburst
    "icon_crit_dmg": [
        ".......kkk.......",
        ".kk...kRRk....kk.",
        ".kRk..kRrk...kRRk",
        "..kRkkkrykkkkrRk.",
        "..kRrrryyyyrrmmk.",
        ".kkryYYYYYYyrrkk.",
        "kRRyYYWWWWYYygRRk",
        ".kRyYWWWWWWYYgrrk",
        "..kyYWWWWWWYygk..",
        ".kRyyYWWWWYYygrrk",
        "kRRyYYyyyyyygRRmk",
        ".kkryyyggyyyrrkk.",
        "..krmkkygkkrmmk..",
        ".krmk..kgk..krmk.",
        ".kkk...krk...kkk.",
        ".......kmk.......",
        ".......kkk.......",
    ],
    # 62x62 BOND icon: a dap-up, copied pixel for pixel from the owner's reference picture
    # (2026-12-11), re-pixeled on an even grid. Its colours are its own (ICON_PALETTES below).
    "icon_bond": [
        "..............................................................",
        "..............................................................",
        "..............................................................",
        "..............................................................",
        "..............................................................",
        "..............................................................",
        "...............................kkk............................",
        ".........................kkkk.kkkkkk..........................",
        "........................kkkkkkkhhhhkk.........................",
        "....................kkkkkjjjkkhhhhhhkk........................",
        "...................kkkkkkjjkhhhhhhhhhkkkk.....................",
        "..................kkjjjjjkhhhhhHHhhhhhhkkkk...................",
        "..................kJjjjjjkkhhHHHHhhhhhhkhhkk..................",
        ".................kkJJjjjjjkkkkkkHHhhhhhkhhhk..................",
        "................kkkkJJJjjjjjjjjjkHHHHHkhhhhk..................",
        "...............kkjjjkkJJjjjjjjjjjkkkkkkhhhHk..................",
        "...............kjjjjjjkkJJjjjjjjjjjkhhhhhHkk..................",
        "...............kJjjjjjjjkkJjjjjjjjkhhhhhHHkhkk................",
        "...............kJJjjjjjjjjjJJjjjjkkhhhHHkkhhhk................",
        "..............kkkkJJjjjjjjjjjjjjjkkHHkkkkhhhHk................",
        ".............kkjjjkkJjjjjjjjjjjjjjkkkkkhhhhhHk................",
        ".............kJjjjjjkJJjjJJjjjjjjjjkhhhhhhHHkk................",
        ".............kJjjjjjjkJJjjJJjjjjjjkhhhhhHHHkkk................",
        ".............kkJJjjjjjjjjjjJJjjjjjkhhhhHHkkhhhk...............",
        "..............kkJJjjjjjjjjjjjJjjjjkkHHkkkhhhhHk...............",
        "............kkkkkkJjjjjjjjjjjjJjjjjkkkkhhhhhhHk...............",
        "............kjjjkkkJJjjjjJjjjjjjjjjjkhhhhhhHHkk...............",
        "............kJjjjjkkJjjjjjJjjjjjjjjjkkhhhHHHkkk...............",
        "............kkJjjjjjkJjjjjJJjjjjjjjjkkHhHkkkhhHk..............",
        ".............kkJJjjjjjjjjjjjJJjjjjjjjkkkkkhhhhHk..............",
        "..............kkJjjjjjjjjjjjjJJjjjjjjjjJkhhhhHHk..............",
        "..............kkkJJjjjjjJJjjjjjJJjjjjjjjkHhhkkk...............",
        "...........kkkhhHkkJJjjjjJJjjjjjJJjjjjjjjkkkkkkk..............",
        ".........kkkWkhhhHkJJjjjjjJJJjjjjjjjjjjjjjjjkWWkkkk...........",
        "........kkWWWWkhhhHkJJJjjjjJJJJjjjjjjjjjjjjkWWWWkRkkk.........",
        ".......kkkkWWWWkhhhHkkJJjjjJJJJJJjjjjjjjjjkWWWWkkRRRkk........",
        "......kkcckkWWWWkhhhHkkJJJJJJJJJJJJjjjjjjkWWWWkkRRRRRkk.......",
        ".....kkcccckWWWWkkhhhHHkJJJJJJJJJJJJJjjjkWWWWkRRRRRRRRkkk.....",
        "....kkcccccbkWWWWWkhhhHkkJJJJJJJJJJJJjjkkWWWkkRRRRRRRRRkk.....",
        "...kkcccccbbbkWWWWkkhhHHJkkJJJJJJJJJJJkkWWWWkRRRRRRRRRRRkk....",
        "..kkcccccbbbbbkkWWWkkHHHHkkkkkkkJJJJJJkWWWWkRRRRRRRRRRRRRkkk..",
        ".kkkccccbbbbbbbkkWWWkkHkkk.....kkkJJJkWWWWWkRRRRRRRRRRRRRRkkk.",
        ".kccccbbbbbbbbbbkkWWSkkk.........kkJJkSWWWkRRRRRRRRRRRRRRRRkk.",
        ".kcccbbbbbbbbbbbBkkSSSk...........kkkSSSWkmmRRRRRRRRRRRRRRRRk.",
        ".kcccbbbbbbbbbbBBBkkSSk.............kSSSSkmmmRRRRRRRRRRRRRRRk.",
        ".kccbbbbbbbbbbBBBBBkSkk.............kSSkkmmmmmRRRRRRRRRRRRRRk.",
        ".kkkbbbbbbbbbBBBBBBkkk..............kkkSkmmmmmmmRRRRRRRRRRkkk.",
        ".kkkbbbbbbbBBBBBBBBkk................kkkkmmmmmmmmRRRRRRRRRkkk.",
        "..kkkbbbbbBBBBBBBkkk...................kkkmmmmmmmmRRRRRRRkkk..",
        "....kkbbbBBBBBBBkkk......................kkmmmmmmmmRRRRRkk....",
        ".....kkbBBBBBBBkkk.......................kkkmmmmmmmmRRRkk.....",
        ".....kkkBBBBBBBkk.........................kkkmmmmmmmmRkkk.....",
        "......kkkBBBBBkk............................kkmmmmmmmkkk......",
        "........kkBBkkk..............................kkkmmmkkk........",
        ".........kkkkk................................kkkkkkk.........",
        ".........kkkk..................................kkkkkk.........",
        "..............................................................",
        "..............................................................",
        "..............................................................",
        "..............................................................",
        "..............................................................",
        "..............................................................",
    ],
    # 21x21 EMBLEM icon: Round ornate gold-rimmed crimson superhero medallion with centered gold star
    "icon_emblem": [
        ".......kkkkkkk.......",
        ".....kkYYYYyyykk.....",
        "...kkYYyyyyyyyggkk...",
        "..kYYykkkkkkkkkggok..",
        ".kYYykRRrrrrrrrmkgok.",
        ".kYykRRrrrkrrmmmkggk.",
        ".kYykRrrrkYkrmmmkggk.",
        "kYykRrrrkYYykrmmkggok",
        "kYykRkkkkYyykkkkmkgok",
        "kYykRkYYYyyyyggkmkgok",
        "kYykRrkYYyyyygkmmkgok",
        "kgykRrrkYyyygkmmmkgok",
        "kgykRrkYyykyggkmmkgok",
        "kgykRrkYykmkggkmmkgok",
        ".kgykrmkkkrmkkkmmgok.",
        ".kggkmmrrrrrrrrrmgok.",
        ".kggokmmmmmmmmmmgook.",
        "..kggokkkkkkkkkgoook.",
        "...kkgggggggggoookk..",
        ".....kkgggoooookk....",
        ".......kkkkkkk.......",
    ],
    # 20x20 SMALL XP SCROLL (Rare Cyan-Blue, 100 XP): compact upright parchment scroll with
    # cyan-blue rolled caps and glowing cyan wax seal.
    "icon_scroll_small": [
        "....................",
        "....kkkkkkkkkkkk....",
        "..kkCccccccccccbkk..",
        ".kCbkCccccccccbbkbBk",
        ".kbbkbbbbbbbbbbbkBBk",
        "..kkttttttttttttkk..",
        "....kaaaaaaaaaAk....",
        "....kaaaaCcaAAtk....",
        "....kaaaCWWcAAtk....",
        "....kaaaCcWbAAtk....",
        "....kaaaabBAAAtk....",
        "....kaaaaAAAAAtk....",
        "....kaaTTTTTTAtk....",
        "....kttttttttttk....",
        "..kkCccccccccccbkk..",
        ".kCbkbbbbbbbbbbbkbBk",
        ".kbbkBBBBBBBBBBbkBBk",
        "..kkkkkkkkkkkkkkkk..",
        "....................",
        "....................",
    ],
    # 20x20 MEDIUM XP SCROLL (Epic Vivid Purple, 1,000 XP): fuller scroll with silver-capped
    # Epic Purple rollers, faceted glowing purple crystal seal, and a violet sparkle.
    "icon_scroll_medium": [
        "....................",
        "...kkkkkkkkkkkkkk...",
        ".kkPppppppppppppvkk.",
        "kWskPppppppppppvksSk",
        "ksSkvvvvvvvvvvvvksSk",
        ".kkkttttttttttttkkk.",
        "...kaaaaaaaaaaaAk...",
        ".P.kaaaavPPvAAAtk...",
        "PWPkaaavPWWpvAAtk...",
        ".P.kaaavpWWvvAAtk...",
        "...kaaaavpvvAAAtk...",
        "...kaaaaaVVAAAAtk...",
        "...kaaaTTTTTTAAtk...",
        "...kttttttttttttk...",
        ".kkPppppppppppppvkk.",
        "kWskvvvvvvvvvvvvksSk",
        "ksSkVVVVVVVVVVVVksSk",
        ".kkkkkkkkkkkkkkkkkk.",
        "....................",
        "....................",
    ],
    # 20x20 LARGE XP SCROLL (Legendary Radiant Gold, 10,000 XP): ornate gilded royal scroll with
    # gleaming gold rollers, gilded parchment trim, radiant starburst seal, and twin sparkles.
    "icon_scroll_large": [
        "....................",
        "...kkkkkkkkkkkkkk...",
        ".kkYyyyyyyyyyyyygkk.",
        "kYYkYyyyyyyyyyygkggk",
        "kyykggggggggggggkook",
        ".kkkttttttttttttkkk.",
        "...kyaaaaaaaaaayk...",
        ".Y.kyaaaayyAAAAgk...",
        "YWYkyaaagWWyAAAgk...",
        ".Y.kyaayYWWYgAAgk.Y.",
        "...kyaaagYygAAAgkYWY",
        "...kyaaaagoAAAAgk.Y.",
        "...kyaaTTTTTTAAgk...",
        "...kggttttttttggk...",
        ".kkYyyyyyyyyyyyygkk.",
        "kYYkggggggggggggkggk",
        "kyykooooooooooookook",
        ".kkkkkkkkkkkkkkkkkk.",
        "....................",
        "....................",
    ],
}

# 16x16 origin icons (see src/ReplicatedStorage/Features/Origins/Origins.luau), one per origin in
# its color. They're drawn without their ink outline: render_icon adds it round every shape.
ORIGIN_ICONS: dict[str, list[str]] = {
    # TECH: a microchip with a glowing core
    "icon_origin_tech": [
        "................",
        "....SS....SS....",
        "....SS....SS....",
        "...cccccccccc...",
        ".SScbbbbbbbbBSS.",
        ".SScbbbbbbbbBSS.",
        "...cbddddddbB...",
        "...cbdCCCCdbB...",
        "...cbdCWWCdbB...",
        "...cbdCWWCdbB...",
        "...cbdCCCCdbB...",
        ".SScbddddddbBSS.",
        ".SScbbbbbbbbBSS.",
        "...BBBBBBBBBB...",
        "....SS....SS....",
        "....SS....SS....",
    ],
    # MUTANT: a green double helix
    "icon_origin_mutant": [
        "................",
        "....Eessssef....",
        ".....Eessef.....",
        "......Eeef......",
        ".......ef.......",
        "......efEe......",
        ".....efssEe.....",
        "....efssssEe....",
        "....efssssEe....",
        ".....efssEe.....",
        "......efEe......",
        ".......Ee.......",
        "......Eeef......",
        ".....Eessef.....",
        "....Eessssef....",
        "................",
    ],
    # SKILL: a steel throwing star round a red ring
    "icon_origin_skill": [
        "................",
        ".......WW.......",
        ".......WW.......",
        "......WWss......",
        "......Wsss......",
        ".....WssssS.....",
        "...WWsRRrrSSS...",
        ".WWWssRmmrSSSdd.",
        ".WWsssrmmrSSddd.",
        "...sssrrrrSdd...",
        ".....SSSSSd.....",
        "......SSSd......",
        "......SSdd......",
        ".......dd.......",
        ".......dd.......",
        "................",
    ],
    # SCIENCE: a flask of bubbling amber liquid
    "icon_origin_science": [
        "................",
        ".....SSSSSS.....",
        "......Wsss......",
        "......Wsss......",
        "......WYss......",
        "......Wsss......",
        ".....Wsssss.....",
        "....WsssYsss....",
        "....Wsssssss....",
        "...YYYYYYYYYY...",
        "...yyyyyyYygg...",
        "..yyyyWyyyyygg..",
        "..yyyYyyyyYygg..",
        "..yggggggggggg..",
        "................",
        "................",
    ],
    # MYSTIC: an all-seeing eye with a magenta iris
    "icon_origin_mystic": [
        "................",
        ".......qq.......",
        "...q...qq...q...",
        "....q......q....",
        ".....WWWWWW.....",
        "...WWWWQQWWWW...",
        "..WWWWQQqqWWWW..",
        ".WWWWQWkkqqWWWW.",
        ".ssssQqkkqqssss.",
        ".ssssqquuqqssss.",
        "..ssssqqqqssss..",
        "...ssssqqssss...",
        ".....ssssss.....",
        "................",
        "................",
        "................",
    ],
    # COSMIC: a violet ringed planet and a little star
    "icon_origin_cosmic": [
        "................",
        ".............Y..",
        "............YWY.",
        "......PPpp...Y..",
        ".....PPppppp....",
        "....PPpppppv....",
        "..YYPpppppvvyy..",
        ".Y..ppppppvv..y.",
        ".Y..pppppvvV..y.",
        "..YYYYYYyyyyyy..",
        ".....vvvvvVV....",
        "......vVVV......",
        "................",
        "..Y.............",
        "................",
        "................",
    ],
}


# Status-effect icons (see src/ReplicatedStorage/Features/Battle/StatusEffects.luau), shown over a
# fighter's HP bar. Each glyph is 12x12; status_badge puts it on a 16x16 badge with an ink edge, a
# red rim for a debuff or a green one for a buff, and a dark background.
STATUS_ICONS: dict[str, tuple[bool, list[str]]] = {
    # BURN: a flame
    "burn": (False, [
        ".....r......",
        ".....rr.....",
        "....rgr.....",
        "....rggr..r.",
        "...rggyr.rr.",
        "..rrgyygrgr.",
        "..rgyyyygr..",
        ".rgyyYYyygr.",
        ".rgyYWWYygr.",
        ".rgyYWWYygr.",
        "..rgyYYygr..",
        "...rrrrrr...",
    ]),
    # POISON: a green drop
    "poison": (False, [
        "......e.....",
        ".....eE.....",
        ".....eEe....",
        "....eEEe..E.",
        "...eEEeee...",
        "...eEeeee...",
        "..eEeeeeef..",
        "..eEeeeeef..",
        "..eeeeeeff..",
        "...eeeefff..",
        "....ffff....",
        "............",
    ]),
    # BLEED: drops of blood
    "bleed": (False, [
        "..R.........",
        "..r......R..",
        ".rRr.....r..",
        ".rrr....rRr.",
        "rRrrm...rrrm",
        "rrrrm....m..",
        ".rmm........",
        "............",
        "....R.......",
        "...rRr......",
        "...rrm......",
        "....m.......",
    ]),
    # FREEZE: a snowflake
    "freeze": (False, [
        ".....W......",
        "...c.W.c....",
        "....cWc.....",
        ".c..cWc..c..",
        "..ccCWCcc...",
        "WWWWWWWWWWW.",
        "..ccCWCcc...",
        ".c..cWc..c..",
        "....cWc.....",
        "...c.W.c....",
        ".....W......",
        "............",
    ]),
    # STUN: stars circling over a ring
    "stun": (False, [
        "............",
        ".y.......y..",
        "yYy.....yYy.",
        ".y...y...y..",
        "....yYy.....",
        ".....y......",
        "............",
        "..gggggggg..",
        ".g........g.",
        ".g........g.",
        "..gggggggg..",
        "............",
    ]),
    # TIME STOP: a clock
    "timestop": (False, [
        "...cccccc...",
        "..cWWWWWWc..",
        ".cWWWWbWWWc.",
        "cWWWWWbWWWWc",
        "cWWWWWbWWWWc",
        "cWWWWWbWWWWc",
        "cWWWWWbbbbWc",
        "cWWWWWWWWWWc",
        "cWWWWWWWWWWc",
        ".cWWWWWWWWc.",
        "..cWWWWWWc..",
        "...cccccc...",
    ]),
    # SLOW: a snail
    "slow": (False, [
        "............",
        "......pppp..",
        ".....pPPPPp.",
        "....pPpppPp.",
        "S.S.pPpPpPp.",
        "S.S.pPpPPPp.",
        "SSS.pPppppp.",
        "SSSSSpPPPPp.",
        "SSSSSSpppp..",
        ".SSSSSSSSSS.",
        "............",
        "............",
    ]),
    # WEAKEN: a sword and a red arrow down
    "weaken": (False, [
        "..s.........",
        "..W.........",
        "..W......r..",
        "..W......r..",
        "..W......r..",
        "..W......r..",
        "..W....rrrrr",
        "yyyyy...rrr.",
        "..o......r..",
        "..o.........",
        "..y.........",
        "............",
    ]),
    # ARMOR BREAK: a cracked shield
    "armorbreak": (False, [
        ".SSSSSSSSSS.",
        ".SsssksssdS.",
        ".SssskssddS.",
        ".SsssskdddS.",
        ".SssskkdddS.",
        "..SsskdddS..",
        "..SssskddS..",
        "...SskddS...",
        "...SsskdS...",
        "....SskS....",
        ".....SS.....",
        "............",
    ]),
    # BLIND: an eye struck through
    "blind": (False, [
        "...........r",
        "..........r.",
        "...WWWWWWr..",
        "..WWskksrW..",
        ".WWskkkrsWW.",
        "WWsskkrkssWW",
        ".WWskrkksWW.",
        "..WWrkksW...",
        "...rWWWW....",
        "..r.........",
        ".r..........",
        "r...........",
    ]),
    # SEAL: a padlock
    "seal": (False, [
        "....SSSS....",
        "...SS..SS...",
        "...S....S...",
        "...S....S...",
        "..yyyyyyyy..",
        "..yYYYYYYg..",
        "..yYYkkYYg..",
        "..yYYkkYgg..",
        "..yYYkYggg..",
        "..yggggggg..",
        "..gggggggg..",
        "............",
    ]),
    # DESPAIR: a storm cloud raining
    "despair": (False, [
        "............",
        "....dddd....",
        "..ddSSSSdd..",
        ".dSSSSSSSSd.",
        "dSSSSSSSSSSd",
        "dddddddddddd",
        "............",
        "..c...c...c.",
        ".c...c...c..",
        "............",
        "...c...c....",
        "..c...c.....",
    ]),
    # MOONLESS: a dark moon with a thin rim of light
    "moonless": (False, [
        "....pppp....",
        "..ppVVVVpp..",
        ".pVVVVVVVVp.",
        ".pVVVVVVVVP.",
        "pVVVVVVVVVVP",
        "pVVVVVVVVVVP",
        "pVVVVVVVVVVP",
        "pVVVVVVVVVVP",
        ".pVVVVVVVVP.",
        ".pVVVVVVVVP.",
        "..ppVVVVPP..",
        "....pppp....",
    ]),
    # FLATTENED: a press coming down on a flattened face
    "flattened": (False, [
        "..SSSSSSSS..",
        "..SWWWWWWS..",
        "..SddddddS..",
        ".....dd.....",
        ".....dd.....",
        ".....dd.....",
        ".YYY....YYY.",
        "..Y......Y..",
        ".hhhhhhhhhh.",
        "hHkhhhhhhkHh",
        ".HHHHHHHHHH.",
        "............",
    ]),
    # SHIELD: a barrier bubble
    "shield": (True, [
        "....cccc....",
        "..ccCCbbcc..",
        ".cCWCbbbbbc.",
        ".cWCbbbbbbc.",
        "cCCbbbbbbbbc",
        "cCbbbbbbbbbc",
        "cbbbbbbbbbbc",
        "cbbbbbbbbbBc",
        ".cbbbbbbbBc.",
        ".cbbbbbbBBc.",
        "..ccbbBBcc..",
        "....cccc....",
    ]),
    # REGEN: a green cross
    "regen": (True, [
        "............",
        "....eEEe....",
        "....eEEe....",
        "....eEEe....",
        ".eeeeEEeeee.",
        ".EEEEEEEEEE.",
        ".EEEEEEEEEE.",
        ".ffffEEffff.",
        "....eEEf....",
        "....eEEf....",
        "....ffff....",
        "............",
    ]),
    # HASTE: two chevrons rushing forward
    "haste": (True, [
        "............",
        ".CC...cc....",
        "..CC...cc...",
        "...CC...cc..",
        "....CC...cc.",
        ".....CC...cc",
        ".....CC...cc",
        "....CC...cc.",
        "...CC...cc..",
        "..CC...cc...",
        ".CC...cc....",
        "............",
    ]),
    # MIGHT: a sword and a gold arrow up
    "might": (True, [
        "..s......Y..",
        "..W.....YYY.",
        "..W....YYYYY",
        "..W......Y..",
        "..W......Y..",
        "..W......Y..",
        "..W......Y..",
        "yyyyy....Y..",
        "..o.........",
        "..o.........",
        "..y.........",
        "............",
    ]),
    # GUARD: a steel shield with a gold crest
    "guard": (True, [
        ".SSSSSSSSSS.",
        ".SWsssssddS.",
        ".SWssyysddS.",
        ".SWsyYYyddS.",
        ".SWsyYYyddS.",
        "..SssyyddS..",
        "..SsssdddS..",
        "...SssddS...",
        "...SssddS...",
        "....SsdS....",
        ".....SS.....",
        "............",
    ]),
    # TAUNT: a red target
    "taunt": (True, [
        "....rrrr....",
        "..rrWWWWrr..",
        ".rWWrrrrWWr.",
        ".rWrrWWrrWr.",
        "rWWrWWWWrWWr",
        "rWrrWrrWrrWr",
        "rWrrWrrWrrWr",
        "rWWrWWWWrWWr",
        ".rWrrWWrrWr.",
        ".rWWrrrrWWr.",
        "..rrWWWWrr..",
        "....rrrr....",
    ]),
    # UNDYING: a heart under a halo
    "undying": (True, [
        "..yyyyyyyy..",
        ".y........y.",
        "..yyyyyyyy..",
        "............",
        "..rRr..rRr..",
        ".rRRrrrRRrr.",
        ".rRrrrrrrrr.",
        ".rrrrrrrrrm.",
        "..rrrrrrrm..",
        "...rrrrrm...",
        "....rrmm....",
        ".....mm.....",
    ]),
    # REFLECT: an arrow bouncing off a mirror
    "reflect": (True, [
        ".pP.....y...",
        ".pP....y....",
        ".pP...y.....",
        ".pP..y......",
        ".pP.y.......",
        ".pPW........",
        ".pP.Y.......",
        ".pP..Y......",
        ".pP...Y.....",
        ".pP....Y.Y..",
        ".pP.....YY..",
        ".pP....YYY..",
    ]),
}


# Colours one icon uses in place of the shared palette's (keyed by icon, then by palette key).
ICON_PALETTES: dict[str, dict[str, tuple[int, int, int, int]]] = {
    # The owner's dap-up: royal-blue and red sleeves, white cuffs with grey shade, light and brown hands.
    "icon_bond": {
        "S": (206, 206, 206, 255),
        "c": (1, 76, 252, 255),
        "b": (0, 45, 205, 255),
        "B": (0, 21, 137, 255),
        "R": (238, 16, 25, 255),
        "m": (169, 2, 7, 255),
        "h": (253, 194, 141, 255),
        "H": (229, 129, 69, 255),
        "j": (155, 72, 36, 255),
        "J": (82, 29, 11, 255),
    },
}


def status_badge(buff: bool, glyph: list[str]) -> list[str]:
    """Puts a 12x12 glyph on a 16x16 badge: ink edge, rim (green for a buff, red for a debuff),
    dark background."""
    rim = "f" if buff else "m"
    back = "z" if buff else "x"
    rows = []
    for y in range(16):
        row = []
        for x in range(16):
            edge = x in (0, 15) or y in (0, 15)
            corner = x in (0, 15) and y in (0, 15)
            if corner:
                row.append(".")
            elif edge:
                row.append("k")
            elif x in (1, 14) or y in (1, 14):
                row.append(rim)
            else:
                ch = glyph[y - 2][x - 2]
                row.append(back if ch == "." else ch)
        rows.append("".join(row))
    return rows


def add_outline(rows: list[str]) -> list[str]:
    """Inks every empty pixel next to (not diagonal from) a colored one."""
    height, width = len(rows), len(rows[0])
    out = [list(row) for row in rows]
    for y in range(height):
        for x in range(width):
            if rows[y][x] != ".":
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < width and 0 <= ny < height and rows[ny][nx] not in ".k":
                    out[y][x] = "k"
                    break
    return ["".join(row) for row in out]


def render_icon(name: str, rows: list[str]) -> Image.Image:
    width = len(rows[0])
    for idx, row in enumerate(rows):
        if len(row) != width:
            raise ValueError(f"{name} row {idx} has width {len(row)}, expected {width}")
    height = len(rows)
    palette = {**PALETTE, **ICON_PALETTES.get(name, {})}
    img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch not in palette:
                raise ValueError(f"{name}: unknown palette key {ch!r} at ({x}, {y})")
            px[x, y] = palette[ch]
    return img


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)

    rendered: list[tuple[str, Image.Image]] = []
    icons = dict(ICONS)
    icons.update({name: add_outline(rows) for name, rows in ORIGIN_ICONS.items()})
    for name, (buff, glyph) in STATUS_ICONS.items():
        if len(glyph) != 12 or any(len(row) != 12 for row in glyph):
            raise ValueError(f"status icon {name} must be 12x12")
        icons[f"icon_status_{name}"] = status_badge(buff, glyph)
    for name, rows in icons.items():
        base = render_icon(name, rows)
        upscaled = base.resize(
            (base.width * UPLOAD_SCALE, base.height * UPLOAD_SCALE),
            Image.Resampling.NEAREST,
        )
        upscaled.save(OUT_DIR / f"{name}.png")
        rendered.append((name, base))
        print(f"Wrote {name}.png ({base.width}x{base.height} -> {upscaled.width}x{upscaled.height})")

    cols = 5
    cell = 136
    rows_count = (len(rendered) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell + 20, rows_count * cell + 20), (14, 20, 38, 255))
    draw = ImageDraw.Draw(sheet)
    bg_colors = {
        "icon_play": (212, 48, 60, 255),
        "icon_heroes": (52, 92, 224, 255),
        "icon_summon": (244, 186, 42, 255),
    }
    for idx, (name, base) in enumerate(rendered):
        col = idx % cols
        row = idx // cols
        x0 = 10 + col * cell
        y0 = 10 + row * cell
        bg = bg_colors.get(name, (26, 38, 68, 255))
        draw.rectangle([x0 + 6, y0 + 6, x0 + cell - 6, y0 + cell - 24], fill=bg, outline=(248, 198, 62, 255), width=2)
        prev_scale = max(1, min(4, (cell - 16) // max(base.width, base.height)))
        preview = base.resize((base.width * prev_scale, base.height * prev_scale), Image.Resampling.NEAREST)
        px = x0 + (cell - preview.width) // 2
        py = y0 + 6 + (cell - 30 - preview.height) // 2
        sheet.alpha_composite(preview, (px, py))
        draw.text((x0 + 10, y0 + cell - 20), name.replace("icon_", ""), fill=(240, 245, 255, 255))

    sheet.save(PREVIEW_PATH)
    print(f"Wrote preview sheet: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
