"""Batch N4 of the new heroes (docs/NEW_HEROES.md): four Epics. Approved by the owner on 2026-12-24. kits.py
imports this file for their stats (KitLabData, HeroDefinitions).

    python tools/kits/kits_new_heroes_n4.py         checks every kit against its budget
    python tools/kits/kits_new_heroes_n4.py doc     prints them for docs/NEW_HEROES.md
"""

import sys

import price
from kitlib import A, H, KITS, P, U

POINTS = 4.5  # passive points for 1 BP a round
ROUND = 12  # seconds
FINISHES = 0.8  # enemies one hero finishes a round (tools/gear/gear_plan.py, KILLS)
WAVE = 1.5  # rounds a wave lasts (ascended_rare_epic.py)
CRIT = 1.075  # what 15% crits add to an attack
TANK_CRIT = 1.04
GUARD = {"Tank": price.TEAM["Guard"] * price.SELF_SHARE["Tank"]["Guard"],  # a second of taking no damage, for the hero alone
         "Other": price.TEAM["Guard"] * price.SELF_SHARE["Other"]["Guard"]}
# One enemy attack that never lands. A guess, halfway between two prices: Blind's (an attack every 1.4 s) and Red
# Protector's blocked hit (5% of a front hero's max HP).
STOPPED = (price.ENEMY["Blind"] * 1.4 + price.SELF_HEAL["Tank"] * 0.05) / 2

# id: name, class, origin, ascended name. All four are Epic.
HEROES = {
    "BeatleFlyer": ("Beatle Hero", "Range", "Tech", "Scarab Virtuoso"),
    "MetalMongerHero": ("Metal Monger", "Tank", "Tech", "Plasma Warlord"),
    "PhantomHero": ("Phantom", "Fighter", "Tech", "Riftwalker"),
    "WhirlgustHero": ("Whirlgust", "Fighter", "Tech", "Cyclone Ripper"),
}

# ----------------------------------------------------------------------------------------- Beatle Hero

DOWNBEATS = ROUND / 1.2 / 4  # a round
H("BeatleFlyer", "Standard", "New",
  "The spelling is the idea: she fights to a beat, and the team plays along. Shield Hero gives orders and Ms. Wonder "
  "cheers; she keeps time.",
  U("Count-In", "One, two, three, four: four volleys on the beat, 1.4x attack a bolt. One bolt at the front enemy, one at "
    "each of the first two, one at each of the first three, then four at once at the enemy with the most HP.",
    shape="none", extra=[(10 * 1.4, "ten bolts")]),
  "The sheet's volleys in order: the single bolt, the pair, the three, the four. Her wings snap open wider on each beat, "
  "and the last four run together into the sheet's big pink cluster.",
  P("Backbeat", "Every 4th shot is the downbeat: every other hero's next attack deals 40% more.",
    DOWNBEATS * 3 * 0.4 * CRIT * POINTS))
A("BeatleFlyer", "New",
  "On the ascended sheet she's in the air and her burst opens into four petals: one for each hero in the team. She "
  "isn't the soloist any more, she leads the band.",
  U("Everybody Solos", "Each hero in the team takes a solo, one after another: an extra attack at once, for 150% of its "
    "damage. Then the finale: 3.5x attack to every enemy in place (of the next wave, if this one ends first).",
    shape="all", power=3.5, extra=[(4 * 1.5, "four solos")]),
  "A pink light falls on each hero in turn as it strikes, with winged bolts flying beside the blow. Then she shoots up, "
  "and the four-petal flower opens over the line, one petal for each solo.",
  P("Upbeat", "Her first shot each wave is a downbeat too.", 3 * 0.4 * CRIT / WAVE * POINTS))

# ---------------------------------------------------------------------------------------- Metal Monger

RELOADS = ROUND / (8 * 1.3 / 1.4 + 3)  # a round: 8 shots at 40% faster, then 3 s
H("MetalMongerHero", "Blaster", "New",
  "He deals in weapons and is wearing the whole catalogue. Giant Buster and Shield Hero cover the team; he's a gun "
  "emplacement that has to reload.",
  U("Three Duds", "Fires six missiles at the line and Taunts for 3 s. Three of them work: 2.4x attack to every enemy in "
    "place. The other three stay stuck in the ground until any hero uses its next ultimate, and then they go off after "
    "all: 1.9x attack to every enemy in place.",
    shape="all", power=2.4 + 1.9, self=[("Taunt", 3, None)]),
  "Both shoulder racks open and six missiles arc over. Three blow up in the sheet's big smoke and fire; three land nose "
  "down, fizzing, and he looks at them. At the next ultimate they light up red and blow.",
  P("Reload", "He fires 8 shots 40% faster. Then he reloads for 3 s behind his armor: no shots, but he takes 35% less "
    "damage.", RELOADS * 3 * 0.35 * GUARD["Tank"] * POINTS))
A("MetalMongerHero", "New",
  "The ascended sheet swaps the minigun for a rocket fist and a plasma arm. The fist can grab, so he takes his armor "
  "from the other side.",
  U("Borrowed Armor", "His rocket fist grabs the enemy with the most HP and holds it up in front of him for 2 s: it can't "
    "act, he Taunts, and every hit meant for him lands on it. Then he fires the plasma arm at point-blank range: 3.6x "
    "attack to it, 1.1x to every other enemy in place. A boss is too heavy to lift: he takes 40% less damage for those "
    "2 s instead.",
    shape="none", self=[("Taunt", 2, None)],
    extra=[(price.enemy_effect("Hold", 1, 2), "held for 2 s"), (2 * GUARD["Tank"], "no hit reaches him for 2 s"),
           (3.6, "point-blank"), (1.1 * 2, "the others")]),
  "The fist rockets out, clamps on and drags the enemy back; it jerks with every hit it takes for him. The plasma cells "
  "light up one by one, and the sheet's chevron beam blasts it back into the line.",
  P("Spare Hand", "Each time he reloads, his rocket fist flies at the enemy with the most HP: 60% of his attack.",
    RELOADS * 0.6 * TANK_CRIT * POINTS))

# --------------------------------------------------------------------------------------------- Phantom

LATE = 4  # seconds
H("PhantomHero", "Assassin", "New",
  "He's never quite in the same moment as everyone else. Invisible Warrior and Insect Man make a hit miss; his hits "
  "land, only later, and that gives him time to do something about it.",
  U("Double Exposure", "For 5 s he's here twice: a second Phantom steps out behind the line and, with each of his attacks, "
    "strikes the enemy at the back for the same damage. No enemy can target it. Then the two run at each other through "
    "the line: 2.9x attack to every enemy in place.",
    shape="all", power=2.9, extra=[(5 * CRIT, "5 s of attacks by the second one")]),
  "The sheet's cracks open in the air on both sides of the line. The second one flickers, half see-through. They cross in "
  "the middle in the big blue arrow of shards, and only one is left.",
  P("It Hasn't Hit Me Yet", "The damage he takes reaches him 4 s late. When an enemy falls to him, everything still on its "
    "way is gone.", FINISHES * LATE * GUARD["Other"] * POINTS))
A("PhantomHero", "New",
  "The ascended sheet has round rifts, and a fist coming out of one. He used to slip through the world himself; now he "
  "decides where other people's punches come out.",
  U("Wrong Door", "A rift tears open under the line: 1.9x attack to every enemy in place. For 4 s a small one waits in "
    "front of each of them: its next attack goes in and never lands, and Phantom's fist comes out behind it for 1.5x.",
    shape="all", power=1.9, extra=[(3 * STOPPED, "three attacks stopped"), (3 * 1.5, "three fists")]),
  "The jagged rift rips open and shuts. A thin teal slit hangs before each enemy; its shot or fist vanishes into it, a ring "
  "opens at its back, and the sheet's fist comes out.",
  P("Return to Sender", "When damage on its way to him is gone, it comes out of a rift at the enemy with the most HP: 100% "
    "of his attack.", FINISHES * POINTS))

# ------------------------------------------------------------------------------------------- Whirlgust

H("WhirlgustHero", "Standard", "New",
  "Saws and wind. Winged Hero slows a line and Flame Hero burns it; his storm uses the enemies themselves, and the more "
  "there are, the worse it gets.",
  U("Spin Cycle", "Spins up into a tornado and sweeps every enemy in place off its feet for 0.5 s (on a boss, its special is "
    "pushed back). They crash into each other: each takes 1.8x attack, and 0.9x more for every other enemy in the storm "
    "(up to 2.7x more).",
    shape="all", power=1.8 + 0.9 * 2, hold=0.5),
  "He becomes the sheet's tornado and runs down the line. The enemies go round inside it with his two saws, bump into "
  "each other with a spark each time, and drop back into their places.",
  P("Left Running", "One of his saws stays stuck in the enemy with the most HP and keeps cutting: 28% of his attack a "
    "second. When that enemy falls, it flies to the next one.", ROUND * 0.95 * 0.28 * POINTS))
A("WhirlgustHero", "New",
  "The ascended sheet has two tornadoes side by side, and they grow. One storm picks up what's there; two of them drag in "
  "the rest.",
  U("Landfall", "Two storms make landfall, and every enemy still walking in is dragged into place at once. Both saw through "
    "the line for 2 s: 0.6x attack to every enemy in place, four times. Then they meet, and everyone crashes together: "
    "1.3x attack, and 0.6x more for every other enemy in the storm (up to 1.8x more).",
    shape="screen", power=0.6 * 4 + 1.3 + 0.6 * (price.SCREEN - 1)),
  "One tornado rises at each end; enemies come tumbling in from the edge of the screen. The storms close in with saw teeth "
  "round their rims, and merge into the sheet's giant one with the green ring.",
  P("Carried Away", "When an enemy falls to him, the damage it had no HP left for blows on to the next one.",
    FINISHES * 0.9 * POINTS))


def rows():
    for hid, (name, cls, origin, ascended) in HEROES.items():
        k = KITS[hid]
        base, line = k["passive"].points, k["asc_line"].points
        yield hid, name, cls, origin, ascended, k, (
            (price.price(k["ult"].spec, cls)[0], price.BUDGET["Epic"]),
            (base, price.passive_budget("Epic", cls)),
            (price.price(k["asc_ult"].spec, cls)[0], price.ASCENDED_BUDGET["Epic"]),
            (base + line, price.passive_budget("Epic", cls, True)))


if __name__ == "__main__":
    if "doc" in sys.argv:
        for hid, name, cls, origin, ascended, k, p in rows():
            s = [f"({v:.1f} of {b:g})" for v, b in p]
            print(f"### {name} (`{hid}`): Epic {cls}, {origin}; ascends as {ascended}\n\n{k['why']}\n")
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
