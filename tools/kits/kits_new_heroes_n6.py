"""Batch N6 of the new heroes (docs/NEW_HEROES.md): the last three Legendaries. Planned and built in one go on
2026-12-25 (the owner: "plan and build n6"). kits.py imports this file for their stats (KitLabData, HeroDefinitions).

    python tools/kits/kits_new_heroes_n6.py         checks every kit against its budget
    python tools/kits/kits_new_heroes_n6.py doc     prints them for docs/NEW_HEROES.md
"""

import sys

import price
from kitlib import A, H, KITS, P, U

POINTS = 4.5  # passive points for 1 BP a round
ROUND = 12  # seconds
SWING = 1.4  # seconds between one enemy's attacks
SHARE = price.SELF_SHARE["Tank"]
HIDDEN = price.TEAM["Guard"] * SHARE["Guard"]  # a second no enemy can attack a Tank

# id: name, class, origin, ascended name. All three are Legendary.
HEROES = {
    "EzzkilStenHero": ("Ezzkil Sten", "Support", "Tech", "Voltaic Prodigy"),
    "RedDynamoHero": ("Red Dynamo", "Tank", "Tech", "Redline Reactor"),
    "TitaniumGuyHero": ("Titanium Guy", "Tank", "Tech", "Emerald Goliath"),
}

# ----------------------------------------------------------------------------------------- Ezzkil Sten

CRITS = 0.08 + 0.15 + 0.15 + 0.10  # the crit chances of one hero of each class, added up
CRIT_WORTH = 1.0  # what a crit adds to a hit: 0.5 without gear, about 1.5 on a maxed hero
CRITTING = 0.75  # the share of the team's hits that aren't crits yet
H("EzzkilStenHero", "Standard", "New",
  "Shukri builds the team new gear and Nicholas Furios gives it orders. He thinks good ideas should be free: he hacks "
  "what the heroes already have, wires them together and shares it out.",
  U("Shared Drive", "A shock runs through the line: 1.5x attack to every enemy in place. Then he wires the heroes together "
    "for 6 s: every hit on one of them is split evenly between them all, and they take 20% less damage (Guard).",
    shape="all", power=1.5, team=[("Guard", 6, 0.2)], extra=[(4.0, "every hit split evenly for 6 s: a guess")]),
  "The window on his chest lights up and the sheet's widest bolt forks through the line. Then he throws his arms out: his "
  "own current runs from hero to hero, and every hit races along it to all of them.",
  P("Open Source", "While he stands, every hero has 15% of each other hero's crit chance on top of its own.",
    0.15 * 3 * CRITS * CRIT_WORTH * 100))
A("EzzkilStenHero", "New",
  "The ascended sheet has a glowing window with sparks on every side, and bolts that find their way through anything. He "
  "stops sharing and starts breaking in.",
  U("Zero-Day", "Finds the hole in every enemy's armor: 2x attack to every enemy in place. For 2.5 s, every attack and "
    "ultimate hit the team lands is a critical hit. And the heroes are wired together for 6 s: every hit on one of them is "
    "split evenly between them all.",
    shape="all", power=2,
    # (Without the wires he got fewer waves far ascended than new: 92.2 to 93.7, level 100. With them 94.2.)
    extra=[(price.TEAM["Might"] * CRIT_WORTH * 0.7 * CRITTING * 2.5, "every hit a crit for 2.5 s"),
           (4.0, "every hit split evenly for 6 s: a guess")]),
  "The screen goes dark and the sheet's windows pop up all over the enemy line, one on top of the other. The big bolt goes "
  "in through all of them at once, and a crack stays open on every enemy.",
  P("Bug Bounty", "Every 10th critical hit the team lands, a bolt strikes the enemy with the most HP: 80% of his attack.",
    40 * 0.27 / 10 * 0.8 * POINTS))

# ------------------------------------------------------------------------------------------ Red Dynamo

BLOWS = 3 * ROUND  # both sides' hits a round: 1.6 to 3.7 a second, measured in Infinite and against a boss
TURNS, SPARK = 30, 1.1  # his dynamo's turns, and its discharge
H("RedDynamoHero", "Blaster", "New",
  "Electric throws lightning around. He's a power station: he turns everything that moves into current, and decides who gets "
  "any.",
  U("Rolling Blackout", "Switches the enemies off, one after another down the line, five times: 0.6x attack, and that "
    "enemy is out for 0.7 s (on a boss, its special is pushed back). Then the power comes back all at once: 1.2x attack to "
    "every enemy in place. He Taunts for 4 s and takes 20% less damage (Guard).",
    shape="all", power=1.2, self=[("Taunt", 4, None), ("Guard", 4, 0.2)],
    extra=[(5 * 0.6, "five switches"), (5 * 0.7 * price.ENEMY["Hold"], "one enemy out for 3.5 s in all")]),
  "The lights go down. He closes his fist, and one enemy at a time goes black with a last spark over its head. Then he "
  "opens both hands, and the sheet's great net of lightning lights the whole line at once.",
  P("Nothing Wasted", "Every hit in the battle, theirs or ours, gives his dynamo a turn. At 30 turns it discharges: 110% of "
    "his attack to every enemy in place.", BLOWS / TURNS * SPARK * 3 * POINTS))
A("RedDynamoHero", "New",
  "The ascended sheet has the dynamo itself, a wheel of crimson lightning with spokes. So he takes it out and sets it "
  "rolling.",
  U("Perpetual Motion", "A wheel of lightning rolls through the line and back, and he punches it off again every time: eight "
    "passes, each faster than the last, 0.5x attack to every enemy in place. It doesn't stop between waves. He Taunts for "
    "5 s and takes 25% less damage (Guard).",
    shape="passes", power=0.5, hits=8, self=[("Taunt", 5, None), ("Guard", 5, 0.25)],
    extra=[(8 * 3 / TURNS * SPARK * 3, "its hits turn his dynamo")]),
  "He pulls the wheel out of his chest, as tall as he is, and sends it off with a punch. It tears along the ground through "
  "every enemy, turns round at the back and comes home to his other fist, faster and faster.",
  P("Backup Power", "Once a battle, when he would fall, the dynamo starts him up again: he's left with 1% of his max HP for "
    "every turn it had (up to 30%), and it's empty.", 0.15 * price.SELF_HEAL["Tank"] / 6 * POINTS))

# ---------------------------------------------------------------------------------------- Titanium Guy

HP = 1500 * 1.10 / (52 * 0.90)  # his max HP in multiples of his attack (his build is Wall)
GROWN = 1.15  # how big he is on average when he uses his ultimate
RANGED = 0.55  # the share of the enemies that shoot
H("TitaniumGuyHero", "Wall", "New",
  "Gravelman and Insect Man turn into giants for a moment. He's just a guy who never stops growing, and he throws all of "
  "it around.",
  U("Belly Flop", "Fires both cannons at the ground and takes off; no enemy can attack him up there. After 0.8 s he lands flat "
    "on the enemy line with all his weight: 8% of his max HP as damage to every enemy in place, stunned for 0.6 s. Then he "
    "Taunts for 4 s.",
    shape="all", power=0.08 * HP * GROWN, hold=0.6, self=[("Taunt", 4, None)],
    extra=[(0.8 * HIDDEN, "no enemy can attack him for 0.8 s")]),
  "He points both cannons down and rides the sheet's twin beams up past the top of the screen. A shadow grows under the "
  "enemies, one of them looks up, and he lands flat on his face: rocks fly, and the ring rolls out.",
  P("Growth Spurt", "Every 6 s he grows: 2.5% more max HP, up to 25%, until the battle ends.", 0.75 * 25))
A("TitaniumGuyHero", "New",
  "On the ascended sheet his chest and both cannons are lit, and three beams run together into one. Pointed at the sky, "
  "that's a wall.",
  U("No-Fly Zone", "Holds up a wall of green light in front of the team for 3 s. No shot gets through it: ranged enemies' "
    "attacks burn up. Enemies that reach through burn themselves: 0.8x attack each time they attack. Then he shoves the wall "
    "through the line: 5% of his max HP as damage to every enemy in place.",
    shape="all", power=0.05 * HP * GROWN,
    extra=[(price.ENEMY["Weaken"] * 3 * RANGED * 3, "no ranged attacks for 3 s"),
           (0.8 * 3 * (1 - RANGED) * 3 / SWING, "melee enemies burn themselves")]),
  "The three beams meet in front of him and shoot straight up: a curtain of green fire from the floor to the sky. Shots "
  "flare up in it and are gone. Then he leans in, and the whole wall slides over the enemies.",
  P("Built Different", "No hit can take more than 8% of his max HP. Against a World Boss this grows as the fight goes on.", 3.0))


def rows():
    for hid, (name, cls, origin, ascended) in HEROES.items():
        k = KITS[hid]
        base, line = k["passive"].points, k["asc_line"].points
        yield hid, name, cls, origin, ascended, k, (
            (price.price(k["ult"].spec, cls)[0], price.BUDGET["Legendary"]),
            (base, price.passive_budget("Legendary", cls)),
            (price.price(k["asc_ult"].spec, cls)[0], price.ASCENDED_BUDGET["Legendary"]),
            (base + line, price.passive_budget("Legendary", cls, True)))


if __name__ == "__main__":
    if "doc" in sys.argv:
        for hid, name, cls, origin, ascended, k, p in rows():
            s = [f"({v:.1f} of {b:g})" for v, b in p]
            print(f"### {name} (`{hid}`): Legendary {cls}, {origin}; ascends as {ascended}\n\n{k['why']}\n")
            print(f"- **Ultimate: {k['ult'].name}** {s[0]}. {k['ult'].text}\n  - *Look:* {k['look']}")
            print(f"- **Passive: {k['passive'].name}** {s[1]}. {k['passive'].text}")
            print(f"- **Ascended ultimate: {k['asc_ult'].name}** {s[2]}. {k['asc_ult'].text}")
            print(f"  - *Why:* {k['asc_why']}\n  - *Look:* {k['asc_look']}")
            print(f"- **Ascended passive: + {k['asc_line'].name}** {s[3]}. {k['asc_line'].text}\n")
    else:
        off = 0
        for hid, name, _, _, _, _, p in rows():
            off += sum(abs(v / b - 1) > 0.15 for v, b in p)
            print(name, " | ".join(f"{v:.1f} of {b:g}" for v, b in p))
        print(f"{len(HEROES)} kits; {off} parts off their budget by more than 15%")
