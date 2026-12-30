"""Batches S3-5 and S3-6 of Story Act 3's heroes (docs/STORY_ACT3.md): six Legendaries and five Mythics. Claude's
design. kits.py imports this file for their stats (KitLabData, HeroDefinitions).

    python tools/kits/kits_act3_s5.py         checks every kit against its budget
    python tools/kits/kits_act3_s5.py doc     prints them for docs/ACT3_HEROES.md
"""

import sys

import price
from kitlib import A, H, KITS, P, U
from kits_act3_s4 import CRIT, FALLS, GUARD, ONE_HERO, POINTS, ROUND, STOPPED, TAKEN, TANK_CRIT, WAVE

SPD = ROUND  # a Fighter's attacks a round (Standard: one a second)
MIGHT = price.TEAM["Might"] * ROUND  # every hero dealing 100% more damage, a round
ONE_MIGHT = MIGHT / 4  # one hero of the team
SAVE = 10  # a hero that would have fallen (price.py's one revive)
LOST = 14  # what a hero in front loses a round, in multiples of its attack (8 hits of 6% of a Tank's max HP)

# id: name, rarity, class, origin, ascended name.
HEROES = {
    "BladetoothHero": ("Bladetooth", "Legendary", "Fighter", "Mutant", "Savage Maneater"),
    "BBombHero": ("B-Bomb", "Legendary", "Tank", "Science", "Cobalt Meltdown"),
    "WonderSkrollLieutenantHero": ("Wonder Skroll Lieutenant", "Legendary", "Support", "Cosmic", "Skroll Field Marshal"),
    "AberrantCroHero": ("Aberrant Cro", "Legendary", "Fighter", "Science", "Perfect Organism"),
    "TyranHero": ("Tyran", "Legendary", "Support", "Tech", "Evergreen Caesar"),
    "RedCenturiHero": ("Red Centuri", "Legendary", "Range", "Tech", "Zero-Hour Centurion"),
    "WonderSkrollHero": ("Wonder Skroll", "Mythic", "Fighter", "Cosmic", "Fourfold Emperor"),
    "AbomHero": ("Abom", "Mythic", "Tank", "Science", "Living Catastrophe"),
    "RedAngryHeroHero": ("Red Angry Hero", "Mythic", "Fighter", "Science", "Scorched General"),
    "ExudosHero": ("Exudos", "Mythic", "Support", "Mutant", "Twilight Templar"),
    "MoleGuyGagintoHero": ("Mole Guy & Gaginto", "Mythic", "Tank", "Skill", "Kings of the Underworld"),
}

# ------------------------------------------------------------------------------------------ Bladetooth

LOW = 0.3 * SPD * CRIT  # attacks a round on an enemy that's nearly done
H("BladetoothHero", "Standard", "New",
  "Every year he turns up on Claw Mutant's birthday. Nobody invites him. He never brings a cake.",
  U("Many Happy Returns", "Claws through every enemy in place: 2.8x attack, and he's gone. For 2.5 s nobody can reach him. "
    "Then he's back, from behind: 2.6x attack to every enemy in place.",
    shape="all", power=2.8, extra=[(2.6 * 3, "he's back"), (GUARD["Other"] * 2.5 - 2.5 * 0.7, "gone, but not attacking")]),
  "He tears through the line with the sheet's claw marks and leaps out of the picture. Two eyes glint behind the enemies. "
  "Then he comes back through them the other way, with the golden cross on every one.",
  P("Plays With His Food", "When he attacks an enemy below 30% HP, he takes his time: each attack heals him 3% of his max HP "
    "and gives him 5 energy.", LOW * (0.03 * price.SELF_HEAL["Other"] + 5 * price.ENERGY) * POINTS))
A("BladetoothHero", "New",
  "The ascended sheet has him in the air, and crosses of claws bigger than he is. A cat has nine lives, and he uses all "
  "of them at once.",
  U("Nine Lives", "Nine pounces, each on the enemy with the least HP: 1.75x attack. For 5 s from the first one he can't fall "
    "(Undying).", shape="hits_least", hits=9, power=1.75, self=[("Undying", 5, None)]),
  "He's in the air and stays there: from one enemy to the next, a different claw mark each time, and a number counts his "
  "lives down. The ninth is the sheet's giant burst of claws.",
  P("Dessert", "An enemy that falls to him makes him hungrier: he attacks 25% faster for 3 s.",
    0.8 * 3 * 0.25 * CRIT * POINTS))

# --------------------------------------------------------------------------------------------- B-Bomb

COVERS = 1.5  # a round: a hero drops below 40%, at most once in 8 s for each
H("BBombHero", "Brawler", "New",
  "Everybody's sidekick, and now he's the size of a truck. He still asks if he can carry something.",
  U("Pick Up the Spare", "Curls up and bowls himself through the line: 3x attack to every enemy in place. He Taunts for 2 s, "
    "and whoever still stands is a spare: he rolls back through them for 2.2x.",
    shape="all", power=3.0, extra=[(2.2 * 3, "the way back")], self=[("Taunt", 2, None)]),
  "He folds up into the sheet's ball, takes a run-up and goes through them like ten pins: they really fly. A pause. Then he "
  "comes back for the ones that are left.",
  P("Duck and Cover", "When another hero drops below 40% HP, he curls up around it: for 4 s he takes every hit meant for it, and "
    "30% less damage from them. At most once in 8 s for each hero.",
    COVERS * 4 * GUARD["Other"] * (1 - 0.5 * 0.7) * POINTS))
A("BBombHero", "New",
  "The ascended sheet has him with both fists up in a ring of blue fire: he's about to go off. Better not hit him now.",
  U("Contents Under Pressure", "He Taunts for 3 s and holds it in. Then he lets go: 4.3x attack to every enemy in place, and "
    "0.35x more for every hit he took meanwhile (up to 2.1x more).",
    shape="none", self=[("Taunt", 3, None)], extra=[((4.3 + 0.35 * 4) * 3, "the bang, with 4 hits taken")]),
  "He swells up. The blue ring closes in on him, and every hit makes him rounder and the cracks brighter. Then all of the "
  "sheet's eruptions at once, the biggest one under him.",
  P("First Aid Kit", "The hero he covers also heals 4% of its max HP.", COVERS * 0.04 * ONE_HERO * POINTS))

# --------------------------------------------------------------------------- Wonder Skroll Lieutenant

RANKS = FALLS * WAVE / 2  # promotions standing on average: they grow through the wave
H("WonderSkrollLieutenantHero", "Standard", "New",
  "Second in command of the Skroll Empire. He has the same four powers as his boss, and he does the paperwork too.",
  U("Knock, Knock", "Closes a force field round the enemies and knocks, once: the fist goes through it. 1.7x attack to every enemy "
    "in place, and they take 20% more damage (Armor break) for 6 s. Then the door's open: the next 2 attacks of every hero "
    "deal 50% more.",
    shape="all", power=1.7, enemy=[("ArmorBreak", "hit", 6, 0.2)], extra=[(4 * 2 * 0.5, "the door's open")]),
  "The sheet's hexagon dome comes down over the line. His arm goes round it once, looking for the spot, and the burning fist "
  "goes through: the dome breaks into pieces over all of them.",
  P("Field Promotion", "A hero that fells an enemy is promoted on the spot: it deals 11% more damage until the wave ends, up to 33%.",
    RANKS * 0.11 * ONE_MIGHT * POINTS))
A("WonderSkrollLieutenantHero", "New",
  "The ascended sheet is fists: one, two, three at a time, with green fire behind them. Three at a time, seven times, is a "
  "proper military salute.",
  U("Twenty-One Fist Salute", "Seven volleys of three fists, 21 in all, each at a random enemy: 0.5x attack. Every hero stands a "
    "little straighter: 20% more damage (Might) for 7 s.", shape="random", hits=21, power=0.5, team=[("Might", 7, 0.2)]),
  "He salutes. Fists in green fire go up behind him in threes and come down on the line, seven times, faster each time. The "
  "last three are burning, and as big as he is.",
  P("Danger Pay", "Each promotion also comes with 2 energy.", FALLS * 2 * price.ENERGY * POINTS))

# --------------------------------------------------------------------------------------- Aberrant Cro

FULL = 2 * 0.07 * SPD * CRIT * 2 + 2 * 0.07 * GUARD["Other"] * ROUND  # all six
H("AberrantCroHero", "Standard", "New",
  "Evolution takes millions of years. This one does it between two waves, and not always well.",
  U("Group Hug", "Winds its tentacles round every enemy in place and squeezes: 2.9x attack. For 4 s they're tied together: 15% of "
    "the damage one of them takes hits each of the others too.",
    shape="all", power=2.9, extra=[(4 * price.TEAM_RATE * 0.15 * 2, "what they share")]),
  "Tentacles come out of the ground behind the enemies, go round all of them and pull tight: they really slide together. "
  "The knot stays on them, and it glows with every hit.",
  P("Trial and Error", "At the start of each wave it grows something new, and keeps it: claws (7% more damage), sinews (attacks 7% "
    "faster) or hide (7% less damage taken). At random, up to two of each.", 0.75 * FULL * POINTS))
A("AberrantCroHero", "New",
  "The ascended sheet has a golden sun with claws round it. It's the light in its chest. It can take it out.",
  U("Heart to Heart", "Takes its own heart out and throws it into the line. It beats three times, harder each time: 1.2x, 1.7x and "
    "2.5x attack to every enemy in place. Then it comes home, and heals 15% of its max HP.",
    shape="none", extra=[((1.2 + 1.7 + 2.5) * 3, "three beats")], self_heal=0.15),
  "The golden core leaves its chest and hangs over the enemies, with the claws round it. Every beat is a wave of gold light, "
  "bigger than the last one. The third one fills the sky. Then the heart flies back and it closes the door.",
  P("Good Genes", "It starts a battle with two of them already.", 0.45 * FULL / 3 * POINTS))

# ---------------------------------------------------------------------------------------------- Tyran

H("TyranHero", "Caster", "New",
  "The last emperor of an empire nobody remembers. He's 1,500 years old and doesn't look a day over 25. Ask him how. No, don't.",
  U("Undermined", "His drills have been under them for days. The ground gives way under every enemy in place: 1.8x attack, they're "
    "in the hole for 1 s (Stun), and they climb out 20% slower (Slow) for 4 s.",
    shape="all", power=1.8, hold=1, enemy=[("Slow", "hit", 4, 0.2)]),
  "He points down. The ground hums, and a row of rocks runs towards the enemies. Then the sheet's golden drills come up under "
  "every one of them, and they drop into the hole that's left.",
  P("Skincare Routine", "Every hero regenerates 0.6% of its max HP a second. What it doesn't need becomes a Shield, up to 8% of "
    "its max HP.", (price.HEAL * 0.006 * ROUND + 1.4) * POINTS))
A("TyranHero", "New",
  "On the ascended sheet the drill has a fortress round it, and green light shoots out of the ground. He's found the spring.",
  U("Fountain of Youth", "The big drill breaks through to the spring. Geysers go up under every enemy in place: 2.4x attack. And it "
    "rains on the heroes: each heals 14% of its max HP, what it doesn't need becomes a Shield, and it attacks 15% faster "
    "(Haste) for 5 s.", shape="all", power=2.4, heal=0.14, team=[("Haste", 5, 0.15)]),
  "The drill fortress rises between the lines and goes down into the ground. A second of nothing. Then green geysers along the "
  "whole line, the tallest up to the sky, and it comes down on the heroes as soft green light.",
  P("Exfoliation", "Every 8 s it takes a debuff off the hero with the least HP.", ROUND / 8 * 0.5 * POINTS))

# ---------------------------------------------------------------------------------------- Red Centuri

RIGHT = 2  # times a round the one he named falls
H("RedCenturiHero", "Standard", "New",
  "Conqueror from another century, or the other way round. He's seen how this ends, and he can't keep it to himself.",
  U("Five Minutes Ago", "He fired these arrows five minutes ago, and they arrive now, from behind: 3.2x attack to every enemy in "
    "place. The attack each of them was about to make never happened: it has to start over.",
    shape="all", power=3.2, extra=[(3 * STOPPED, "three attacks that never happened")]),
  "He just folds his arms. A red crosshair closes on every enemy, and one after the other the arrows come out of nowhere "
  "behind them. Only then does he raise his arm and fire.",
  P("Spoiler Alert", "He says who falls next: the enemy with the least HP. He goes after that one, and it takes 9% more damage from "
    "every hero until it falls. Then he was right: his next attack deals 40% more, and he names the next.",
    (price.ENEMY["ArmorBreak"] * 0.09 * ROUND * 1.25 + RIGHT * 0.4 * CRIT) * POINTS))
A("RedCenturiHero", "New",
  "The targets on the ascended sheet have hands and numbers: they're clocks. And they're all about to strike.",
  U("Time's Up", "A clock as big as the sky opens over the line. Its hand goes round three times: 1.25x attack to every enemy in "
    "place each time. Then it stops, and so do they: Time stop for 1 s.",
    shape="passes", hits=3, power=1.25, enemy=[("TimeStop", "hit", 1, 0.2)]),
  "The sheet's biggest dial fills the sky, and a beam of light is its hand: it sweeps over them once, twice, three times, "
  "faster each time. TICK. TOCK. Then everything's still, and the dial breaks.",
  P("Cliffhanger", "Each time he was right, the next attack of every other hero deals 12% more too.", RIGHT * 3 * 0.12 * POINTS))

# -------------------------------------------------------------------------------------- Wonder Skroll

ALONE = 0.3  # of the time only one enemy is in place
H("WonderSkrollHero", "Standard", "New",
  "Rock, fire, rubber and force fields. He stole all four powers, and he's better with them than the family he got them from. "
  "He says.",
  U("Knuckle Sandwich", "Both arms go round the line, one from each side: 2.5x attack to every enemy in place from the front, and "
    "2.5x from the back. What's in between is Flattened for 3 s: it takes 15% more damage and attacks 15% slower.",
    shape="all", power=2.5, extra=[(2.5 * 3, "the other fist")], enemy=[("Flattened", "hit", 3, 0.15)]),
  "He stretches one arm along the ground and one through the sky, over all of them. The two rock fists, as big as he is, "
  "clap the whole line together, and they're flat.",
  P("The Right Tool", "One enemy left? Rock: he deals 45% more damage. More of them? Fire: each attack also hits every other "
    "enemy in place for 20%. Below half his HP? Force field: he takes 30% less damage.",
    (ALONE * SPD * CRIT * 0.45 + (1 - ALONE) * SPD * 2.1 * 0.2 * 0.85 + 0.35 * GUARD["Other"] * ROUND * 0.3) * POINTS))
A("WonderSkrollHero", "New",
  "On the ascended sheet one fist has everything round it at once: rock, fire, the purple arm and the force field.",
  U("Four Against One", "All four powers. The arm: 1.3x attack to every enemy in place. The fire: 1.5x. Then the force field closes "
    "over them, so the rock fist can't get out again: it hits them twice, 2.6x each.",
    shape="none", extra=[((1.3 + 1.5 + 2.6 * 2) * 3, "four powers")]),
  "The arm sweeps them off their feet, the sheet's fire spiral walks through them, the blue dome slams down over the line. "
  "Then the fist with all four round it goes in, and the whole blast bounces back off the inside.",
  P("Spare Parts", "He heals 1.5% of his max HP every time he changes tools.", 4 * 0.015 * price.SELF_HEAL["Other"] * 1.2 * POINTS))

# ----------------------------------------------------------------------------------------------- Abom

H("AbomHero", "Wall", "New",
  "He could have been Angry Hero. He tells everyone. He can't turn back either, and it's everybody's fault but his.",
  U("Temper Tantrum", "Lies down and pounds the ground with both fists: 6 blows in 3 s, each 0.75x attack to every enemy in place, "
    "and he Taunts. Every hit he takes meanwhile sets him off again: one more blow (up to 4 more).",
    shape="none", self=[("Taunt", 3, None)], extra=[((6 + 2.6) * 0.75 * 3, "6 blows, and 2.6 more")]),
  "Left, right, left, right. Every blow has its own crater and its own green wave through the line, and he gets louder. When "
  "somebody hits him, he starts over.",
  P("Misery Loves Company", "When he's hurt, everybody's hurt: every enemy in place takes 12% of the damage he takes.",
    LOST * 0.12 * 3 * POINTS))
A("AbomHero", "New",
  "The ascended sheet has a whole slab of ground, cracked and glowing. He's lost, so he turns the table over.",
  U("Table Flip", "Gets his claws under the ground the enemies stand on and flips it over: 4.6x attack to every enemy in place, and "
    "they lie there for 1.2 s (Stun). Then the rest of it comes down on them: 1.2x.",
    shape="all", power=4.6, hold=1.2, extra=[(1.2 * 3, "the rest of it")]),
  "He digs in and heaves. The slab with the whole line on it goes up, stands on its edge, and turns over. Enemies, rocks and "
  "green light all over the sky. Then everything lands.",
  P("Nobody Asked", "Below half his HP it's 18%.", 0.35 * LOST * 0.06 * 3 * POINTS))

# ------------------------------------------------------------------------------------- Red Angry Hero

H("RedAngryHeroHero", "Standard", "New",
  "He was a general with a famous mustache. Now he's red, he's huge, and the mustache is gone. Don't bring it up.",
  U("Drop and Give Me Twenty", "Drops on the line and gives them twenty: 20 punches down the line, one enemy after the other and "
    "over again, 1.05x attack each.", shape="sweep", hits=20, power=1.05),
  "He lands in the middle of them. Fists everywhere, orange streaks and stars, and a number counts to twenty over his head. "
  "The last one is the big one, with the sheet's eruption.",
  P("Don't Ask About the Mustache", "The first enemy to hit him has asked. He goes after that one and nobody else, with 40% more "
    "damage, until it falls. Then the next one to hit him has asked.", 0.95 * SPD * CRIT * 0.4 * POINTS))
A("RedAngryHeroHero", "New",
  "The ascended sheet is one eruption after the other, each bigger than the last. A general has a name for that.",
  U("Shock and Awe", "Shock: eruptions run through the line and the last one takes all of it: 5.2x attack to every enemy in place. "
    "One that stands alone gets three of them, 5.2x each. Awe: they stand there for 0.7 s (Stun), and deal 25% less damage (Weaken) for 3 s.",
    shape="all", power=5.2, hold=0.7, enemy=[("Weaken", "hit", 3, 0.25)]),
  "Both fists into the ground. Fire goes up in front of him, then further, then under them, and then the sheet's two biggest "
  "eruptions over the whole line. When the smoke's gone they're still staring.",
  P("Cooling Off", "When the one that asked falls, he heals 5% of his max HP.", 1.5 * 0.05 * price.SELF_HEAL["Other"] * POINTS))

# --------------------------------------------------------------------------------------------- Exudos

CAUGHT = 0.5 / WAVE  # times a round: once a wave, every other wave
H("ExudosHero", "Caster", "New",
  "He draws his strength from what others believe about him. He tells them what to believe.",
  U("Higher Ground", "Lifts every hero off the ground for 3.5 s: melee enemies can't reach them. And from up there they hit harder: "
    "25% more damage (Might) for 4.5 s.", shape="none", team=[("Might", 4.5, 0.25)],
    extra=[(0.6 * price.TEAM["Guard"] * 3.5, "6 in 10 enemies fight up close")]),
  "He raises both hands. The sheet's purple rings open under every hero, and up they go, him too. The enemies swing at the "
  "air under their feet. Then he sets everyone down, gently.",
  P("Keep the Faith", "While nobody's faith has been tested this wave, every hero deals 6% more damage. Once a wave it catches a hero "
    "that would fall: every other hero gives it 8% of its own max HP, and it stands.",
    (0.75 * 0.06 * MIGHT + CAUGHT * SAVE) * POINTS))
A("ExudosHero", "New",
  "The ascended sheet has shields as round as a table, small ones and one that's huge. He used to be a knight.",
  U("Round Table", "A round shield for every hero: it takes damage worth 14% of its max HP, and the hero deals 20% more damage (Might) "
    "for 5 s. Then they come together as one table, and it falls on the enemies: 3.2x attack to every enemy in place.",
    shape="none", shield=0.14, team=[("Might", 5, 0.2)], extra=[(3.2 * 3, "the table")]),
  "A purple disc snaps into place in front of every hero. When the time's up they fly together over the enemies, and there it "
  "is, the sheet's biggest shield, flat as a table and as wide as the line. He lets go of it.",
  P("Answered Prayer", "The one it catches also gets 25 energy.", CAUGHT * 25 * price.ENERGY * POINTS))

# --------------------------------------------------------------------------------- Mole Guy & Gaginto

ORDERS = ROUND / 4
ORDER = (1.8 * TANK_CRIT + 0.6 * 3 + 1.75) / 3  # BITE!, STOMP! and DUCK! (a hit that does nothing)
H("MoleGuyGagintoHero", "Brawler", "New",
  "Gaginto is forty tons of monster. Mole Guy is the one who shouts. He can't see where they're going, and that has never "
  "stopped him.",
  U("Finders Keepers", "Gaginto rears up, and emeralds burst out of the ground under every enemy in place: 4.7x attack. He Taunts "
    "for 3 s, and Mole Guy keeps what they find: for every enemy they hit, every hero gets a Shield worth 3% of its max HP.",
    shape="all", power=4.7, self=[("Taunt", 3, None)], extra=[(3 * 0.03 * price.SHIELD, "three emeralds")]),
  "Gaginto goes up on his hind legs, and the ground does the same: the sheet's emeralds, bigger and bigger down the line. A "
  "gem flies back from each of them to the heroes and breaks into a green shield.",
  P("Backseat Driver", "Every 4 s Mole Guy shouts an order, whichever comes to mind. BITE! 1.8x attack to the front enemy. STOMP! 0.6x to "
    "every enemy in place. DUCK! The next hit on them does nothing.", ORDERS * ORDER * POINTS))
A("MoleGuyGagintoHero", "New",
  "The crystals on the ascended sheet are amber. Things that get stuck in amber stay in there for a while.",
  U("Million-Year Nap", "Amber shoots up under the line and closes over every enemy in place: 3x attack, and they're stuck in it for "
    "1.5 s (Stun). Then Mole Guy shouts, and Gaginto smashes all of it: 2.2x.",
    shape="all", power=3.0, hold=1.5, extra=[(2.2 * 3, "the smash")]),
  "Rocks with amber in them grow up the line, and golden light runs together round every enemy until they stand there like "
  "flies in a museum. Mole Guy points. Gaginto comes down on it, and the sheet's giant amber mountain blows apart.",
  P("No Indoor Voice", "Each order also Taunts every enemy for 1 s.", ORDERS * price.TAUNT * POINTS))


def rows():
    for hid, (name, rarity, cls, origin, ascended) in HEROES.items():
        k = KITS[hid]
        base, line = k["passive"].points, k["asc_line"].points
        yield hid, name, rarity, cls, origin, ascended, k, (
            (price.price(k["ult"].spec, cls)[0], price.BUDGET[rarity]),
            (base, price.passive_budget(rarity, cls)),
            (price.price(k["asc_ult"].spec, cls)[0], price.ASCENDED_BUDGET[rarity]),
            (base + line, price.passive_budget(rarity, cls, True)))


if __name__ == "__main__":
    if "doc" in sys.argv:
        for hid, name, rarity, cls, origin, ascended, k, p in rows():
            s = [f"({v:.1f} of {b:g})" for v, b in p]
            print(f"### {name} (`{hid}`): {rarity} {cls}, {origin}; ascends as {ascended}\n\n{k['why']}\n")
            print(f"- **Ultimate: {k['ult'].name}** {s[0]}. {k['ult'].text}\n  - *Look:* {k['look']}")
            print(f"- **Passive: {k['passive'].name}** {s[1]}. {k['passive'].text}")
            print(f"- **Ascended ultimate: {k['asc_ult'].name}** {s[2]}. {k['asc_ult'].text}")
            print(f"  - *Why:* {k['asc_why']}\n  - *Look:* {k['asc_look']}")
            print(f"- **Ascended passive: + {k['asc_line'].name}** {s[3]}. {k['asc_line'].text}\n")
    else:
        off = 0
        for hid, name, rarity, cls, _, _, _, p in rows():
            miss = [abs(v / b - 1) > 0.15 for v, b in p]
            off += sum(miss)
            print(f"{name:25}", " | ".join(f"{v:5.1f} of {b:<5g}{'!' if m else ' '}" for (v, b), m in zip(p, miss)))
        print(f"{len(HEROES)} kits; {off} parts off their budget by more than 15%")
