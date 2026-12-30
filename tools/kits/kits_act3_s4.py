"""Batch S3-4 of Story Act 3's heroes (docs/STORY_ACT3.md): five Epics. Claude's design. kits.py imports this file for
their stats (KitLabData, HeroDefinitions).

    python tools/kits/kits_act3_s4.py         checks every kit against its budget
    python tools/kits/kits_act3_s4.py doc     prints them for docs/ACT3_HEROES.md
"""

import sys

import price
from kitlib import A, H, KITS, P, U

POINTS = 4.5  # passive points for 1 BP a round
ROUND = 12  # seconds
TAKEN = 8  # hits a hero in front takes a round (ascended_rare_epic.py)
FALLS = 3.2  # enemies the whole team finishes a round (4 heroes, 0.8 each: tools/gear/gear_plan.py, KILLS)
WAVE = 1.5  # rounds a wave lasts (ascended_rare_epic.py)
CRIT = 1.075  # what 15% crits add to an attack
TANK_CRIT = 1.04
GUARD = {"Tank": price.TEAM["Guard"] * price.SELF_SHARE["Tank"]["Guard"],  # a second of taking no damage, for the hero alone
         "Other": price.TEAM["Guard"] * price.SELF_SHARE["Other"]["Guard"]}
# One enemy attack that never reaches a hero, as in kits_new_heroes_n4.py.
STOPPED = (price.ENEMY["Blind"] * 1.4 + price.SELF_HEAL["Tank"] * 0.05) / 2
ONE_HERO = price.HEAL / 4  # a heal on one hero of any class, a share of its max HP

# id: name, class, origin, ascended name. All five are Epic.
HEROES = {
    "MorphiqueHero": ("Morphique", "Range", "Mutant", "Thousandface"),
    "BokpaiHero": ("Bokpai", "Tank", "Cosmic", "Storm Geode"),
    "ArkangelHero": ("Arkangel", "Range", "Mutant", "Pale Horseman"),
    "AbsorbingGuyHero": ("Absorbing Guy", "Tank", "Mystic", "Magma Convict"),
    "RamaTitHero": ("Rama Tit", "Support", "Tech", "Eternal Pharaoh"),
}

# ------------------------------------------------------------------------------------------- Morphique

SHOTS = ROUND / 0.95  # a round (Gunner)
FACES = (GUARD["Other"] * ROUND * 0.25,  # a Tank's
         SHOTS * 0.8 * CRIT * 0.3,  # a Fighter's (a Gunner's shot is 0.8 of a usual one)
         SHOTS * 0.8 * CRIT * 0.3,  # a Range hero's
         ONE_HERO * 0.02 * ROUND)  # a Support's
H("MorphiqueHero", "Gunner", "New",
  "Nobody knows which one she is, and she's the only one who enjoys that. Job Master copies moves; she copies people, on "
  "both sides of the line.",
  U("He's the Fake!", "Takes the face of the enemy with the most HP and points at the real one. Every other enemy in "
    "place falls for it and spends its next attack on it: 2.2x attack each. Then she drops the act: a kick for 5.4x. "
    "If it stands alone, she kicks it twice.",
    shape="single", power=5.4, extra=[(2 * 2.2, "two enemies hit it"), (2 * STOPPED, "two attacks spent")]),
  "The sheet's blue shapes run out of her and into the line. A second one of the biggest enemy stands beside it, "
  "pointing. The others turn on it one by one; the fake one turns blue, and it's her, with her foot in its face and the "
  "sheet's big blue wedge behind the kick.",
  P("Borrowed Face", "Each wave she wears the face of the next hero in the team, and gets what its class does best. A "
    "Tank's: she takes 25% less damage. A Fighter's: she deals 30% more. A Range hero's: she attacks 30% faster. A "
    "Support's: the hero with the least HP regenerates 2% a second.",
    sum(FACES) / 4 * POINTS))
A("MorphiqueHero", "New",
  "On the ascended sheet there are two of her, then three, all shooting. With that many faces the enemies can't "
  "trust the one beside them either.",
  U("Trust No One", "Every enemy in place takes the one beside it for her, and spends its next attack on it, "
    "twice as hard as it meant to: 2.4x attack. Then the three of her step out and fire at the enemy with the most HP: 3 "
    "shots of 1x attack. One with nobody beside it gets that volley three times.",
    shape="none", extra=[(3 * 2.4, "three enemies hit each other"), (3 * STOPPED, "three attacks spent"),
                         (3 * 1.0, "the volley")]),
  "The ring of shards closes over the line and her face flickers over every enemy's. They swing at each other. Then the "
  "ring bursts, and the sheet's three shooters stand where one stood.",
  P("Curtain Call", "When the hero whose face she wears uses its ultimate, she takes a bow with it: a shot at the enemy "
    "with the most HP for 80% of her attack.", 0.8 * CRIT * POINTS))

# ---------------------------------------------------------------------------------------------- Bokpai

GROWN = 5.5  # splinters in the ground at a cast: 8 hits a round, 6 at most
H("BokpaiHero", "Wall", "New",
  "Crystals grow on him like barnacles. Hitting him is easy; the pieces that come off are the problem.",
  U("Crystal Garden", "Drives both fists into the ground and Taunts for 3 s: 2.35x attack to every enemy in place, and every "
    "splinter lying in the ground shoots up into a full crystal: 0.35x more for each, up to 2.1x.",
    shape="all", power=2.35 + 0.35 * GROWN, self=[("Taunt", 3, None)]),
  "Every piece that came off him is still there on the ground. He slams, and they all go up at once, small ones "
  "first, the sheet's biggest crystal last, with lightning between the tips.",
  P("Rough Edges", "Each hit he takes breaks a splinter off him: it flies at a random enemy for 40% of his attack and stays "
    "in the ground, up to 6.", TAKEN * 0.4 * TANK_CRIT * POINTS))
A("BokpaiHero", "New",
  "The ascended sheet has one crystal twice his size with lightning running round it. You'd want to touch it. You "
  "shouldn't.",
  U("Do Not Touch", "A crystal as tall as a house grows in front of the team and takes every hit meant for a hero, until "
    "it has taken 25% of his max HP. If they break it, it goes off in their faces: 3.6x attack to every enemy in place. If "
    "it still stands after 6 s, he takes it back and heals 20% of his max HP.",
    shape="none", extra=[(price.SELF_HEAL["Tank"] * 0.25 * 0.85, "the hits it takes"),
                         (0.6 * price.SELF_HEAL["Tank"] * 0.1, "the hit that breaks it, all of it"),
                         (0.6 * 3.6 * 3, "it breaks 6 times in 10"),
                         (0.4 * price.SELF_HEAL["Tank"] * 0.2, "or he takes it back")]),
  "The ground splits and the sheet's giant crystal pushes up in front of the heroes. Every hit puts a crack in it "
  "and a bolt into the crack. It bursts in a white-cyan star; or it sinks, and the light runs back into him.",
  P("Conductor", "Every 6 s lightning runs through the splinters in the ground and jumps at the enemy with the most HP: 8% "
    "of his attack for each.", 2 * GROWN * 0.08 * TANK_CRIT * POINTS))

# -------------------------------------------------------------------------------------------- Arkangel

# Feathers that move on: 10 shots a round, 3 a fall; with 4.8 falls a wave, 3 + 6 + 9 + 10 of them do (the last enemy's have
# nowhere to go).
MOVED = (3 + 6 + 9 + 10) / WAVE
H("ArkangelHero", "Standard", "New",
  "He used to be the one with the nice wings. Death's horseman takes his time, and never throws a feather away.",
  U("Last Rites", "Steel feathers through every enemy in place: 2.4x attack. They stay in, and 4 s later the "
    "sentence is carried out: whoever is below 15% of its HP falls, and the others take 1.6x attack (a boss always "
    "takes the hit).",
    shape="all", power=2.4 + 1.6, extra=[(2.0, "the ones that fall")]),
  "His wings open and the sheet's fan of feathers goes through the line. One feather stands over each enemy's head, turning "
  "slowly, point down. Four turns. Then it drops.",
  P("Next of Kin", "Each shot leaves a feather in its target, up to 10. When that enemy falls, its feathers move on to the "
    "next one, all at once: 18% of his attack each. And they stay in that one.", MOVED * 0.18 * POINTS))
A("ArkangelHero", "New",
  "The ascended sheet has him off the ground with a whirlwind of blades below. A horseman doesn't pick favorites: "
  "in the end everybody gets the same.",
  U("The Great Equalizer", "A whirlwind of feathers cuts through the line three times: 1.1x attack to every enemy in place. Then he "
    "strikes the weakest one for 1.5x and makes them even: every other enemy in place drops to the HP it has left, in "
    "percent, for at most 3.5x attack each. If it falls, they all take the 3.5x. One that stands alone takes 3.5x.",
    shape="passes", hits=3, power=1.1, extra=[(1.5, "the weakest one"), (2 * (0.35 * 3.5 + 0.65 * 2.3), "two enemies brought down")]),
  "He rises off the ground and the sheet's feather tornado walks the line. Then he strikes the weakest one, and the same "
  "blade of feathers falls on every other one, as long as its bar is too long.",
  P("Early Bird", "At the start of each wave two of his feathers are already in the front enemy.",
    (2 + 2 + 1) / WAVE * 0.18 * POINTS))

# --------------------------------------------------------------------------------------- Absorbing Guy

H("AbsorbingGuyHero", "Standard", "New",
  "He turns into whatever he touches. So far that's been stone, steel, and once, by accident, a mattress.",
  U("Hit the Floor", "Touches the ground and becomes it. For 3 s there's nothing left of him but floor: he Taunts, and takes "
    "50% less damage. Then the floor gets up: 2.8x attack to every enemy in place.",
    shape="all", power=2.8, self=[("Taunt", 3, None), ("Guard", 3, 0.5)]),
  "He sinks into the ground up to his scalp and cracks run out under the enemies. Everybody stamps on him. Then the "
  "sheet's rocks and grey spikes throw the whole line up, and he climbs out of the hole with his ball.",
  P("Made of You", "He's made of whatever he attacked last: he takes 28% less damage from that enemy (14% if it's a boss).",
    GUARD["Tank"] * ROUND / 3 * 0.28 * POINTS))
A("AbsorbingGuyHero", "New",
  "The ascended sheet is all lava. He was the floor before, so now the floor is lava.",
  U("The Floor Is Lava", "For 4 s the ground under the enemies is lava. Every enemy in it, and every one that walks in, takes 0.55x "
    "attack a second, and hops from foot to foot: it attacks 20% slower (Slow). Then his ball comes down in the middle: "
    "1.2x attack to every enemy in place.",
    shape="none", extra=[(4 * 0.55 * price.SCREEN, "4 s of lava"), (price.enemy_effect("Slow", price.SCREEN, 4, 0.2), "hopping"),
                         (3 * 1.2, "the ball")]),
  "Lava cracks run along the line and the enemies really hop. Geysers go up under whoever lands. Then the "
  "giant ball drops on its chain, and the sheet's big eruption takes the line.",
  P("Leftovers", "When the enemy he's made of falls, he absorbs the rest of it: he heals 2% of his max HP.",
    1.5 * 0.02 * price.SELF_HEAL["Tank"] * POINTS))

# -------------------------------------------------------------------------------------------- Rama Tit

H("RamaTitHero", "Caster", "New",
  "A con man from the future who told ancient Egypt he was a god. The scheme is a pyramid. It has always been a pyramid.",
  U("Life Insurance", "Sells every hero a policy: an ankh for 8 s. The first time its HP drops below 40%, the ankh pays out: "
    "it heals 25% of its max HP. An ankh nobody needed pays 8 energy instead. And every hero attacks 20% faster "
    "(Haste) for 5 s.",
    shape="none", team=[("Haste", 5, 0.2)],
    extra=[(price.HEAL * 0.25 * 0.6, "6 in 10 ankhs heal"), (price.TEAM_ULT_ENERGY * 8 * 4 * 0.4, "4 in 10 pay energy")]),
  "He raises the staff and a glowing ankh stamps itself over every hero, one after another. It hangs there. It breaks "
  "into light when it pays.",
  P("Pyramid Scheme", "Every 6 s each other hero that is still charging its ultimate pays in 3 energy, and the one closest "
    "to it gets 22 back.",
    (22 - 3 * 3) * ROUND / 6 * price.ENERGY * POINTS))
A("RamaTitHero", "New",
  "On the ascended sheet a gate opens and the pyramids fly out of it.",
  U("They Were Never Tombs", "The gate opens and three pyramid ships fly out. For 5 s each fires once a second at a random enemy: "
    "0.45x attack, and the hero with the least HP heals 2% of its max HP. Every hero attacks 20% faster (Haste) for "
    "those 5 s.",
    shape="none", team=[("Haste", 5, 0.2)],
    extra=[(15 * 0.45, "15 shots"), (15 * 0.02 * ONE_HERO, "15 small heals")]),
  "The golden gate rises behind the team and the sheet's three ships come through it, one, two, three, and take "
  "their places over the heroes. Green beams go out, green sparks come down. They leave the way they came.",
  P("Top of the Pyramid", "Whoever gets the payout also deals 10% more damage for 3 s.",
    2 * 3 * 0.1 * price.TEAM_RATE / 4 * POINTS))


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
