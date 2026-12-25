"""Batch N7 of the new heroes (docs/NEW_HEROES.md): the last three, two Mythics and a Divine. Planned and built in one go
on 2026-12-25 (the owner: "Plan and build N7"). kits.py imports this file for their stats (KitLabData, HeroDefinitions).

    python tools/kits/kits_new_heroes_n7.py         checks every kit against its budget
    python tools/kits/kits_new_heroes_n7.py doc     prints them for docs/NEW_HEROES.md
"""

import sys

import price
from kitlib import A, H, KITS, P, U

POINTS = 4.5  # passive points for 1 BP a round
ROUND = 12  # seconds
SCREEN = price.SCREEN

# id: name, class, origin, rarity, ascended name (Divines don't ascend).
HEROES = {
    "CantoHero": ("Canto", "Support", "Skill", "Mythic", "Tenfold Sovereign"),
    "LivingBeamHero": ("Living Beam", "Range", "Science", "Mythic", "Photon Wraith"),
    "Sentri": ("Sentri", "Tank", "Science", "Divine", None),
}

# ---------------------------------------------------------------------------------------------- Canto

HITS = 3 / 1.4  # hits on the team a second: three enemies, one attack each 1.4 s
BOWS = 4  # enemies that drop below half their HP a round
BOW = 0.5 * price.ENEMY["Hold"] + price.ENEMY["Weaken"] * 0.15 * 2  # held, then 15% weaker for the 2 s it has left
H("CantoHero", "Standard", "New",
  "Ring Hero throws the ten rings himself, over and over. Canto is a master with people for that: he lends his rings out, "
  "and he expects a bow.",
  U("On Loan", "Lends the team his ten rings. Each one catches a hit on a hero: the hero takes half the damage, and the "
    "ring flies on into whoever dealt it for 0.6x his attack. The rings stay until all ten are used.",
    extra=[(10 / HITS * 0.5 * price.TEAM["Guard"], "ten hits do half their damage"), (10 * 0.6, "ten rings fly back")]),
  "He opens both hands and the sheet's circle of ten rings slips off his fingers. They circle the heroes, two or three "
  "each. A hit rings like a bell on one of them, and it shoots back at the enemy and home to his hand.",
  P("Bow Down", "The first time an enemy drops below half its HP, a ring closes round it and it bows: it's held for 0.5 s, "
    "and deals 15% less damage until it falls.", BOWS * BOW * POINTS))
A("CantoHero", "New",
  "On the ascended sheet the ten rings have ten colors, and they fly in two rows of five: two hands. What the left hand "
  "takes, the right hand gives.",
  U("Give and Take", "Five rings fly at the enemies and take: every enemy on the screen deals 20% less damage for 4 s "
    "(Weaken), and its special comes 3 s later. Five fly to the heroes and give it to them: every hero deals 20% more "
    "damage for 4 s (Might), and every other hero gets 12 energy. Then both hands together: 2.4x attack to every enemy on "
    "the screen.",
    shape="screen", power=2.4, enemy=[("Weaken", "hit", 4, 0.2)], team=[("Might", 4, 0.2)], energy=12,
    extra=[(price.ENEMY["Seal"] * SCREEN * 3, "their specials come 3 s later")]),
  "Big: the sky turns deep green and the circle of ten rings opens in it, wider than the enemy line. Its gems light up one "
  "by one, each in its own color: five shoot down at the enemies, five at the heroes, and colored light runs from the first "
  "to the second. Then the circle closes, and the sheet's double row of rings crosses the screen as one green lance.",
  P("Pay Respects", "When an enemy bows, the hero with the least HP heals 2.5% of its max HP.",
    BOWS * 0.025 / 4 * price.HEAL * POINTS))

# ---------------------------------------------------------------------------------------- Living Beam

CRIT = 0.15  # his crit chance
H("LivingBeamHero", "Standard", "New",
  "Laser Eye, Star Hero and Mad Robot fire beams. He is one, and light doesn't stop because the first thing in its way is "
  "gone.",
  U("Cut Through", "One beam with 19x attack in it. It burns into the front enemy, and whatever it didn't need to fell it "
    "goes on into the next one, until the beam is spent.",
    shape="single", power=19, extra=[(2, "nothing is wasted: a guess")]),
  "He crosses his arms, the lights on his shoulders flare, and the sheet's widest beam stands between his hands and the "
  "front enemy. It turns white, breaks, and the beam jumps on to the next, a bit thinner each time.",
  P("Undivided Attention", "The fewer enemies there are, the narrower his beam: he deals 48% more damage to a lone enemy, "
    "and 12% less than that for every other one in place.", 24))
A("LivingBeamHero", "New",
  "The ascended sheet leaves the armor out: he's only light now. Its three beams side by side, its crossed ones and its "
  "eight-pointed star are what a laser grid is made of.",
  U("Nowhere to Duck", "Three walls of beams sweep across the screen. The first is low and hits every second enemy, the next "
    "is high and hits the others: 2x attack. The third is a grid from the floor to the sky, and it hits them all: 18x "
    "attack, split evenly between them.",
    shape="screen", power=18 / SCREEN, extra=[(2 * SCREEN, "each enemy is hit by one of the first two")]),
  "Big: the lights go out. Three beams side by side cross the screen at knee height, and the enemies they miss jump over "
  "them; the next three come at head height, and the others duck. Everyone looks relieved. Then a grid as high as the sky "
  "lights up from edge to edge, a star on every crossing, and rolls over the whole line.",
  P("Prism", "When an attack of his crits, the light splits: 0.3x attack to the two enemies nearest to the one it hit.",
    ROUND / 1.2 * CRIT * 2 * 0.3 * POINTS))

# --------------------------------------------------------------------------------------------- Sentri

STEP, LIGHT, GUARD = 2, 0.2, 0.02  # the sun: seconds a step, its light on each one, and the team's Guard for each
CLIMBED = 2  # how high it is on average (waves of 6 to 10 s, and bosses)
AURA = 351  # points for a whole team that takes 100% less damage: 6.5 BP a second, POINTS a BP a round
H("Sentri", "Standard", "New",
  "Azure Marvel burns antimatter and Quantum Light is a star for a moment. He has a million suns' worth, and behind him "
  "there's a shadow of the same size that he'd rather not talk about.",
  U("Total Eclipse", "Steps in front of the sun, and for 3 s it's dark. Something in the dark fights for the team: every hero "
    "takes 30% less damage (Guard), and everything the enemies do to them happens to the enemies too (Reflect 100%). He "
    "Taunts for 3 s. Then the sun comes back all at once: 4.2x attack to every enemy on the screen, and it's noon (Good "
    "Morning).",
    shape="screen", power=4.2, team=[("Guard", 3, 0.3), ("Reflect", 3, 1.0)], self=[("Taunt", 3, None)],
    extra=[(1, "it's noon for the rest of the wave")]),
  "Big (Divine): he rises, and the sun behind him goes black: only the sheet's ring of fire is left, as wide as the enemy "
  "line, and the whole screen is night. A shadow of himself, three times his size, stands up behind him with two lit eyes, "
  "and its arms strike back at whoever attacks. Then one bright point on the ring's edge, and the sun explodes over the "
  "whole battlefield.",
  P("Good Morning", "Each wave the sun comes up behind the team. Every 2 s it climbs a step, five at most, and its light hits "
    "every enemy in place for 20% of his attack; at noon it goes on. For each step, every hero takes 2% less damage.",
    ROUND / STEP * 3 * LIGHT * POINTS + CLIMBED * GUARD * AURA))


def rows():
    for hid, (name, cls, origin, rarity, ascended) in HEROES.items():
        k = KITS[hid]
        base = k["passive"].points
        parts = [(price.price(k["ult"].spec, cls)[0], price.BUDGET[rarity]), (base, price.passive_budget(rarity, cls))]
        if ascended:
            parts += [(price.price(k["asc_ult"].spec, cls)[0], price.ASCENDED_BUDGET[rarity]),
                      (base + k["asc_line"].points, price.passive_budget(rarity, cls, True))]
        yield hid, name, cls, origin, rarity, ascended, k, parts


if __name__ == "__main__":
    if "doc" in sys.argv:
        for hid, name, cls, origin, rarity, ascended, k, p in rows():
            s = [f"({v:.1f} of {b:g})" for v, b in p]
            form = f"ascends as {ascended}" if ascended else "doesn't ascend"
            print(f"### {name} (`{hid}`): {rarity} {cls}, {origin}; {form}\n\n{k['why']}\n")
            print(f"- **Ultimate: {k['ult'].name}** {s[0]}. {k['ult'].text}\n  - *Look:* {k['look']}")
            print(f"- **Passive: {k['passive'].name}** {s[1]}. {k['passive'].text}")
            if ascended:
                print(f"- **Ascended ultimate: {k['asc_ult'].name}** {s[2]}. {k['asc_ult'].text}")
                print(f"  - *Why:* {k['asc_why']}\n  - *Look:* {k['asc_look']}")
                print(f"- **Ascended passive: + {k['asc_line'].name}** {s[3]}. {k['asc_line'].text}")
            print()
    else:
        off = 0
        for hid, name, _, _, _, _, _, p in rows():
            off += sum(abs(v / b - 1) > 0.15 for v, b in p)
            print(name, " | ".join(f"{v:.1f} of {b:g}" for v, b in p))
        print(f"{len(HEROES)} kits; {off} parts off their budget by more than 15%")
