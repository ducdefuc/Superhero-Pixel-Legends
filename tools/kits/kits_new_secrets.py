"""The two Secrets of 2026-12-30 (docs/BOSS_FIGHTS.md has the five bosses that came with them): Dark Bolt and
Masteros. The owner named them, their rarity and their origins; the kits are Claude's. kits.py imports this file for
their stats (KitLabData, HeroDefinitions). The kits in words: docs/NEW_SECRETS.md.

    python tools/kits/kits_new_secrets.py         checks every kit against its budget
    python tools/kits/kits_new_secrets.py doc     prints them for docs/NEW_SECRETS.md
"""

import sys

import price
from kitlib import H, KITS, P, U

POINTS = 4.5  # passive points for 1 BP a round
ROUND = 12  # seconds: an ultimate comes about once a round
SCREEN = price.SCREEN
ULTIMATE = price.BUDGET["Secret"]
AURA = 351  # points for a whole team that deals 100% more damage: 6.5 BP a second, POINTS a BP a round

# id: name, class, origin, rarity, ascended name (Secrets don't ascend).
HEROES = {
    "DarkBolt": ("Dark Bolt", "Range", "Cosmic", "Secret", None),
    "Masteros": ("Masteros", "Tank", "Science", "Secret", None),
}

# ----------------------------------------------------------------------------------------- Dark Bolt

WORD = 2.7
# Three echoes, each half as strong as the one before (0.875 words in all). With the other heroes' ultimates in
# between, about every second one is a loud one: 1.94 words.
ECHOES = 1.94
SPECIAL = 12.5  # what an enemy's special does to the team, in BP: a quarter of everybody's HP
H("DarkBolt", "Standard", "New",
  "He has said one word since the war. It was \"no\", and there used to be a mountain there.",
  U("One Word", "Says one word: 2.7x attack to every enemy on the screen. It comes back as an echo every 2 s, three times, "
    "each half as strong as the one before. If another hero uses its ultimate while it's still in the air, the next echo "
    "is as loud as the word was.",
    shape="screen", power=WORD, extra=[(WORD * ECHOES * price.IN_PLACE, "three echoes")]),
  "Big: everything goes quiet first: the sound rings on his suit close and the field goes dark. Then he opens his mouth. "
  "The sheet's biggest wave stands as high as the sky, three more behind it, and rolls over the whole line. The echoes come "
  "back from the edge of the screen, smaller and fainter, or as big as the word if a friend sang along.",
  P("Not a Word", "Every second he keeps quiet makes his next One Word 1% stronger, up to 40%. And every 45 s, from the "
    "start of the battle, the next enemy special (a boss's ultimate, if there's a boss) stops in "
    "its throat and doesn't happen.",
    ROUND * 0.01 * ULTIMATE * POINTS + ROUND / 45 * SPECIAL * POINTS))

# ------------------------------------------------------------------------------------------ Masteros

SLAMS = 4  # of the five, on average, until something falls
SLAM, BACK = 1.15, 12
WALL = 0.65  # how much of the time the enemy he hits has its origin on the wall
H("Masteros", "Standard", "New",
  "Old age hasn't made him weaker. It has made him less patient.",
  U("Until Something Breaks", "Slams both fists into the ground until something breaks: up to 5 times, 1.15x attack to every "
    "enemy in place each time. He stops as soon as an enemy falls, and every slam he didn't need gives him 12 energy back. "
    "He Taunts for 4 s and takes 40% less damage for 4 s (Guard).",
    shape="passes", hits=SLAMS, power=SLAM, self=[("Taunt", 4, None), ("Guard", 4, 0.4)],
    extra=[((5 - SLAMS) * BACK / 100 * ULTIMATE, "the slams he didn't need")]),
  "Big: every slam opens the ground wider than the one before: a small green flame, cracked rocks, bursts to both sides, a "
  "pillar, and with the fifth the sheet's giant eruption, higher than the heroes and as wide as the line. When something "
  "falls he stops with his fists in the air.",
  P("Trophy Room", "The first enemy of each origin to fall goes up on his wall, for the whole battle (a boss does when it has "
    "lost a quarter of its HP). Against an origin on the wall every hero deals 10% more damage, and it has no upper hand "
    "over anybody: its hits are never Strong, and nobody's hits on it are Weak.",
    WALL * 0.1 * AURA + 5))


def rows():
    for hid, (name, cls, origin, rarity, ascended) in HEROES.items():
        k = KITS[hid]
        parts = [(price.price(k["ult"].spec, cls)[0], price.BUDGET[rarity]),
                 (k["passive"].points, price.passive_budget(rarity, cls))]
        yield hid, name, cls, origin, rarity, ascended, k, parts


if __name__ == "__main__":
    if "doc" in sys.argv:
        for hid, name, cls, origin, rarity, ascended, k, p in rows():
            s = [f"({v:.1f} of {b:g})" for v, b in p]
            print(f"### {name} (`{hid}`): {rarity} {cls}, {origin}\n\n{k['why']}\n")
            print(f"- **Ultimate: {k['ult'].name}** {s[0]}. {k['ult'].text}\n  - *Look:* {k['look']}")
            print(f"- **Passive: {k['passive'].name}** {s[1]}. {k['passive'].text}\n")
    else:
        off = 0
        for hid, name, _, _, _, _, _, p in rows():
            off += sum(abs(v / b - 1) > 0.15 for v, b in p)
            print(name, " | ".join(f"{v:.1f} of {b:g}" for v, b in p))
        print(f"{len(HEROES)} kits; {off} parts off their budget by more than 15%")
