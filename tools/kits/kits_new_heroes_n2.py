"""Batch N2 of the new heroes (docs/NEW_HEROES.md): the four Rares the owner approved on 2026-12-24.

    python tools/kits/kits_new_heroes_n2.py         checks every kit against its budget
    python tools/kits/kits_new_heroes_n2.py doc     prints them for docs/NEW_HEROES.md
"""

import sys

import price
from kitlib import A, H, KITS, P, U

POINTS = 4.5  # passive points for 1 BP a round
FINISHES = 0.8  # enemies one hero finishes a round (tools/gear/gear_plan.py, KILLS)
WAVE = 1.5  # rounds a wave lasts
SHOTS = 12 / 0.95  # a Gunner's shots a round
ATTACKS = 12  # a Fighter's attacks a round
VANISH = price.UNDYING_SELF  # a second out of every enemy's reach

# id: name, class, origin, ascended name. All four are Rare.
HEROES = {
    "Barber": ("Barber", "Range", "Science", "Razor Hornet"),
    "SnowTempestHero": ("Snow Tempest", "Range", "Tech", "Polar Vortex"),
    "WhipFighter": ("Whip Hero", "Fighter", "Tech", "Arc Lasher"),
    "WingedJuan": ("Winged Juan", "Fighter", "Tech", "Jade Falconer"),
}

H("Barber", "Gunner", "New",
  "Small, quick and always taking a little more off. Stinger poisons one big enemy; she trims all of them down.",
  U("Buzz Cut", "Ten stings of 1x attack at random enemies. Each enemy stung three times or more is cut open: Armor "
    "break 15% for 4 s.", shape="random", hits=10, power=1,
    extra=[(price.enemy_effect("ArmorBreak", 2, 4, 0.15), "about 2 enemies are cut open")]),
  "She shrinks to a dot of light and the sheet's stings zip in from every side, in twos, threes and fives.",
  P("A Little Off the Top", "Each shot takes a bit off its target's attack: 2% weaker, up to 16%, until the wave ends.",
    price.enemy_effect("Weaken", 1, 12, 0.10) * POINTS))
A("Barber", "New",
  "The ascended sheet's stings close in on one point from all sides, and burst twice.",
  U("Close Shave", "Shrinks away, so no enemy can attack her for 1 s. Five stings close in on the enemy with the most "
    "HP from every side for 1.4x attack each, and burst: 2x attack to every enemy in place.",
    shape="hits_single", hits=5, power=1.4, extra=[(2 * 3, "the burst on every enemy in place"),
                                                   (VANISH, "out of reach for 1 s")]),
  "Everything goes quiet, she's gone; the ring of stings hangs around the enemy, snaps shut, and the double star "
  "bursts.",
  P("Next, Please!", "When an enemy falls to her, her next shot comes with two more stings of 50%.",
    FINISHES * 2 * 0.5 * POINTS))

CHILLS = SHOTS / 6
H("SnowTempestHero", "Gunner", "New",
  "The cold builds up: slowly at first, then all at once. No Rare freezes with its normal attacks.",
  U("Cold Front", "A wedge of ice drives through the line and grows as it goes: 1.5x attack to the first enemy, 2.25x "
    "to the second, 3x to the ones behind. Every enemy hit is Slowed 20% for 4 s.",
    shape="all", power=2.25, enemy=[("Slow", "hit", 4, 0.2)]),
  "The sheet draws it: a splinter of ice that's a bigger wedge at each enemy, until it stands up as a wall of spikes.",
  P("Frostbite", "Each shot chills its target. The 6th chill freezes it for 0.6 s and starts over (a boss takes 100% of "
    "his attack instead).", CHILLS * price.enemy_effect("Freeze", 1, 0.6) * POINTS))
A("SnowTempestHero", "New",
  "The ascended sheet has a tornado, a ring of ice and a forest of crystals; the base move is one straight wedge.",
  U("Snowed In", "An ice tornado wanders through the line for 3 s: 0.5x attack to every enemy in place, six times. Then "
    "the ice closes in around them: they Freeze for 0.8 s.", shape="passes", hits=6, power=0.5, hold=0.8),
  "The tornado grows as it wanders and leaves frost behind it; then the ring closes and the crystals shoot up.",
  P("Hairline Cracks", "When an enemy he froze thaws, it cracks for 35% of his attack.", CHILLS * 0.35 * POINTS))

H("WhipFighter", "Standard", "New",
  "Two whips and a stolen reactor. He doesn't hit the line: he wires it together.",
  U("Jumper Cables", "A whip round each of the two front enemies: 2x attack to both. For 4 s they're wired together: 30% of "
    "the damage one takes hits the other too. If there's only one enemy, it takes both whips.",
    shape="none", extra=[(2 * 2, "both whips"), (price.TEAM_RATE * 4 * 0.3, "30% of the team's damage a second time")]),
  "Both whips fly out and coil round two enemies; blue current runs between them, and jumps across at every hit.",
  P("Left, Right", "His whips take turns: the left one hits 35% harder, the right one pulls its target back, so its "
    "special comes 0.3 s later.",
    (ATTACKS / 2 * 0.35 + price.enemy_effect("Seal", 1, ATTACKS / 2 * 0.3)) * POINTS))
A("WhipFighter", "New",
  "On the ascended sheet the steel is gone and the whips are pure current: they whirl in a spiral and strike the "
  "ground.",
  U("Full Circuit", "Whirls both whips in a spiral over the line: 0.7x attack to every enemy in place, four times. Then "
    "he drives them into the ground and the current runs along it: 1.3x attack, stunned for 0.3 s.",
    shape="passes", hits=4, power=0.7, hold=0.3, extra=[(1.3 * 3, "the current in the ground")]),
  "The sheet's blue spiral spins up around him, wider and faster; both whips come down and sparks race over the floor.",
  P("Residual Charge", "After his ultimate, his next 3 attacks lash twice: the second time for 25%.",
    3 * 0.25 * POINTS))

H("WingedJuan", "Standard", "New",
  "Winged Hero's student, and the wings are still new to him. Condor hunts the weakest and Winged Hero brings the "
  "storm; Juan gets better every time he tries.",
  U("Third Time's the Charm", "Flies through the line three times until he gets it right: 0.6x attack to every enemy in "
    "place, then 1.2x, then 2x. No enemy can attack him for 1 s.",
    shape="all", power=3.8, extra=[(VANISH, "out of reach for 1 s")]),
  "The first pass wobbles, the second is straight, the third is the sheet's huge blue comet and ends in the ground "
  "burst.",
  P("Fast Learner", "Each wave he deals 2% more damage than the last, up to 14%, until the battle ends.",
    0.10 * (ATTACKS * 1.075 + price.BUDGET["Rare"]) * POINTS))
A("WingedJuan", "New",
  "The ascended sheet gives him a flock of metal birds. He isn't learning to fly any more: he leads.",
  U("Wingmen", "Three metal birds each pick an enemy and dive at it for 5 s: 0.5x attack a second each. Then they form "
    "up behind him and they all fly through the line: 2.1x attack to every enemy in place.",
    shape="none", extra=[(3 * 5 * 0.5, "three birds for 5 s"), (2.1 * 3, "the flight through the line")]),
  "The birds circle and dive on their own; he whistles, they fall in behind him, and the flock crosses in one "
  "turquoise comet.",
  P("Air Support", "Once a wave, when a hero drops below 30% HP, a bird brings it a Shield of 8% of its max HP.",
    price.SHIELD / 4 * 0.08 / WAVE * POINTS))


def rows():
    for hid, (name, cls, origin, ascended) in HEROES.items():
        k = KITS[hid]
        base, line = k["passive"].points, k["asc_line"].points
        yield hid, name, cls, origin, ascended, k, (
            (price.price(k["ult"].spec, cls)[0], price.BUDGET["Rare"]),
            (base, price.passive_budget("Rare", cls)),
            (price.price(k["asc_ult"].spec, cls)[0], price.ASCENDED_BUDGET["Rare"]),
            (base + line, price.passive_budget("Rare", cls, True)))


if __name__ == "__main__":
    if "doc" in sys.argv:
        for hid, name, cls, origin, ascended, k, p in rows():
            s = [f"({v:.1f} of {b:g})" for v, b in p]
            print(f"### {name} (`{hid}`): Rare {cls}, {origin}; ascends as {ascended}\n\n{k['why']}\n")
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
