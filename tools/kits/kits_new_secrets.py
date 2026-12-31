"""The two Secrets of 2026-12-30 (docs/BOSS_FIGHTS.md has the five bosses that came with them), Dark Bolt and
Masteros, and the New Year event's, Happy Homan (`HappyHogan`, 2026-12-31, docs/NEW_YEAR_EVENT.md). The owner named them, their
rarity, class and origins; the kits are Claude's. kits.py imports this file for their stats (KitLabData, HeroDefinitions). The kits in words: docs/NEW_SECRETS.md.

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
    "HappyHogan": ("Happy Homan", "Support", "Skill", "Secret", None),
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

# --------------------------------------------------------------------------------------- Happy Homan

THROWS, EACH = 4, 0.55
BURGERS, BITE, THROW = 5, 0.08, 1.0
EATEN = 3  # of the five, on average: the rest are thrown
ONE = 1 / 4  # one hero's share of a price for the team
MEAL, STRONG, FULL = 0.05, 0.2, 3
SAVES = 0.9  # how often a wave needs his Head of Security
H("HappyHogan", "Standard", "New",
  "Head of security, retired boxer, and the only one on the team who remembers that everybody has to eat.",
  U("Lunch Is on Me", "Throws burgers, 4 times, at every enemy in place at once: 0.55x attack each time. Every hero "
    "gets one too: it heals 12% of max HP and gives 20% Might for 5 s. A box of 5 more stays with the "
    "team, in the next waves too. Every 1.5 s a hero below 80% HP eats one and heals 8% of max HP. If nobody is, he throws "
    "it at a random enemy for 1x attack.",
    shape="passes", hits=THROWS, power=EACH, heal=0.12, team=[("Might", 5, 0.2)],
    extra=[(EATEN * price.HEAL * BITE * ONE + (BURGERS - EATEN) * THROW, "the box")]),
  "Big: a cardboard box as high as his chest slams down in front of him, and a burger flies out to every hero. Then he "
  "throws, arm up and over, four times in a second and a half, a burger at every enemy each time, and lettuce comes down after "
  "the last. (No giant one: owner, 2026-12-31.) The box stays, and gets emptier with every burger. In his New Year skin he "
  "throws fireworks and strings of firecrackers in turn.",
  P("Nobody Skips Lunch", "Every 5 s the hero with the least HP gets a burger (the one with the most attack, if nobody is "
    "hurt): it heals 5% of max HP and gives 20% Might for 3 s. Head of Security: the first time each wave a hero drops "
    "below 35% HP, that hero gets a Shield of 15% of its max HP and the enemy at the front is Stunned for 1 s.",
    ROUND / 5 * (price.HEAL * MEAL * ONE + price.TEAM["Might"] * STRONG * FULL * ONE) * POINTS
    + SAVES * (price.SHIELD * 0.15 * ONE + price.ENEMY["Hold"]) * POINTS))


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
