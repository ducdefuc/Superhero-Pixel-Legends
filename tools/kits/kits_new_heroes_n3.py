"""Batch N3 of the new heroes (docs/NEW_HEROES.md): four Epics. Approved by the owner on 2026-12-24. kits.py
imports this file for their stats (KitLabData, HeroDefinitions).

    python tools/kits/kits_new_heroes_n3.py         checks every kit against its budget
    python tools/kits/kits_new_heroes_n3.py doc     prints them for docs/NEW_HEROES.md
"""

import sys

import price
from kitlib import A, H, KITS, P, U

POINTS = 4.5  # passive points for 1 BP a round
FINISHES = 0.8  # enemies one hero finishes a round (tools/gear/gear_plan.py, KILLS)
ATTACKS = 12  # a Fighter's attacks a round
CRIT = 1.075  # what a Fighter's 15% crits add to an attack
VANISH = price.UNDYING_SELF  # a second out of every enemy's reach
ONE_HERO_HEAL = price.HEAL / 4  # healing one hero, by share of its max HP
TEAM_ATTACKS = 1 / 1.3 + 1 / 1.0 + 1 / 1.2 + 1 / 1.1  # a second, one hero of each class
ENEMY_ATTACKS = 3 / 1.4  # a second, from three enemies in place
BATTLE = 7  # rounds a battle lasts, for once-a-battle effects

# id: name, class, origin, ascended name. All four are Epic.
HEROES = {
    "SevenElevenShield": ("7/11 Shield Hero", "Fighter", "Science", "Nightshift Patriot"),
    "MsWonder": ("Ms. Wonder", "Fighter", "Cosmic", "Amethyst Idol"),
    "VaspHero": ("Vasp Hero", "Support", "Science", "Gossamer Queen"),
    "YellowcoatHero": ("Yellowcoat", "Fighter", "Science", "Hive Baron"),
}

# ------------------------------------------------------------------------------------- 7/11 Shield Hero

H("SevenElevenShield", "Brawler", "New",
  "Shield Hero from the corner store: same shield, half the price, open all night. Shield Hero charges and leads, Red "
  "Protector stands in the way; this one throws cheap shields until they break.",
  U("Buy One, Get One", "Throws his shield at the enemy with the most HP: 3x attack, and the cheap thing shatters, 1.3x "
    "attack to every enemy in place. Luckily it was two for one: he does it all again.",
    shape="none", extra=[(2 * 3, "two throws"), (2 * 1.3 * 3, "two shatters")]),
  "The shield hits, cracks and bursts into the sheet's star of metal shards. He looks at his empty arm; a spare drops "
  "in from above, still with its scraps flying, and off it goes.",
  P("Open 24/7", "Every 7th attack he hands the hero with the least HP a snack: it heals 7% of its max HP. Every 11th "
    "attack is a heavy one: 160% more damage.",
    (ATTACKS / 7 * ONE_HERO_HEAL * 0.07 + ATTACKS / 11 * 1.6 * CRIT) * POINTS))
A("SevenElevenShield", "New",
  "The ascended shield doesn't break any more: it throws red crescents, one, two, three at a time. The copy is finally "
  "as good as the real thing.",
  U("Price Match", "Whoever hits harder, he matches it: this ultimate uses the highest attack in the team (up to 30% "
    "more than his own). Two throws through the line, 1.3x attack to every enemy in place each, then he slams the shield "
    "into the ground: 1.6x.",
    shape="all", power=1.3 * 2 + 1.6, extra=[(0.25 * 4.2 * 3, "about 25% more attack, matched")]),
  "One crescent flies out with the first throw, three with the second; he braces, and the slam runs along the floor as "
  "the sheet's long red eruption.",
  P("Loyalty Card", "Every enemy that falls to him is a stamp. The 7th stamp gives him 40 energy.",
    FINISHES / 7 * 40 * price.ENERGY * POINTS))

# ------------------------------------------------------------------------------------------- Ms. Wonder

CHEERS = 1.9  # a guess: 1.6 a round without crit gear, 2.3 with 30% crit on the others
H("MsWonder", "Standard", "New",
  "She's every hero's biggest fan, and now she's on the team. Everything she does gets bigger because of the others.",
  U("Go Big", "Raises a fist of light over the enemies. For 3 s every hit the team lands makes it bigger, then it comes "
    "down: 2.6x attack to every enemy in place, plus 0.2x for each hit (up to 3x more). If the wave ends first, it falls "
    "on the next one.",
    shape="all", power=2.6, extra=[(3 * TEAM_ATTACKS * 0.2 * 3, "about 10 hits in 3 s")]),
  "She throws both arms up and shouts; the sheet's tiny fist appears in the sky and grows with every hit, one size at a "
  "time, until it drops and the crystals burst out of the ground.",
  P("Fangirl", "When another hero lands a critical hit, she cheers and her next attack is a giant fist: 160% more damage "
    "(at most once every 4 s).", CHEERS * 1.6 * CRIT * POINTS))
A("MsWonder", "New",
  "The ascended sheet has a bangle that opens like a ring and fists flying in twos and threes. She used to watch the "
  "others fight; now every one of them fights with her fists.",
  U("High Five", "Her bangle opens a ring beside every hero. For 5 s each attack a hero lands comes with a fist of light: "
    "0.4x her attack to the same enemy. Then all the fists join into one: 3x attack to every enemy in place (of the next "
    "wave, if this one ends first).",
    shape="all", power=3, extra=[(5 * TEAM_ATTACKS * 0.4, "a fist with each of the team's attacks for 5 s")]),
  "A spiked violet ring spins open at each hero's shoulder; fists with cyan trails fly beside every attack; then they "
  "gather into the huge fist and the crystal ridge tears through the line.",
  P("You're Amazing!", "The hero she cheers for (Fangirl) gets 2 energy.", CHEERS * 2 * price.ENERGY * POINTS))

# -------------------------------------------------------------------------------------------- Vasp Hero

FITTINGS = 12 / 8  # times a round
H("VaspHero", "Standard", "New",
  "A fashion designer who can change anyone's size. The other Epic Supports heal, blind or arm the team; she takes one "
  "fighter in and lets another out.",
  U("Swat Team", "Shrinks and buzzes around the enemies' heads for 3 s. They swat at her instead of fighting: 60% of the "
    "attacks of every enemy in place miss (Blind), and each miss gets stung for 0.5x attack.",
    shape="all", power=0, enemy=[("Blind", "hit", 3, 0.6)],
    extra=[(3 * ENEMY_ATTACKS * 0.6 * 0.5, "about 4 misses stung")]),
  "She stays on screen, tiny, drawing loops round their heads with the sheet's blue wing streaks; every swing that "
  "misses gets a gold sting back. She pops up to full size at the end.",
  P("Alterations", "Every 8 s she takes the enemy with the most HP in a size (it deals 25% less damage for 3 s) and lets "
    "the hero with the most attack out a size (it deals 25% more for 3 s).",
    FITTINGS * (price.enemy_effect("Weaken", 1, 3, 0.25) + price.buff("Might", 3, 0.25, self_only=True)) * POINTS))
A("VaspHero", "New",
  "Every dart on the ascended sheet is half blue, half gold: one half shrinks, the other grows. She used to shrink "
  "herself; now she does it to everyone.",
  U("Growing Pains", "Blue stings shrink every enemy in place for 4 s: they deal 25% less damage. Gold ones let the team "
    "out a size: every hero deals 15% more. Then the enemies snap back to full size too fast: 2x attack to each.",
    shape="all", power=2, enemy=[("Weaken", "hit", 4, 0.25)], team=[("Might", 4, 0.15)]),
  "The whole battlefield changes scale: the enemies run around at half size, the heroes stand a head taller; then the "
  "big blue and gold star bursts on each enemy as it pops back.",
  P("Perfect Fit", "The hero she lets out also heals 4% of its max HP.", FITTINGS * ONE_HERO_HEAL * 0.04 * POINTS))

# ------------------------------------------------------------------------------------------- Yellowcoat

H("YellowcoatHero", "Blaster", "New",
  "A businessman in a stolen suit: every enemy is an investment. Barber and Vasp Hero shrink to get around an enemy; he "
  "shrinks to get inside it.",
  U("Inside Job", "Shrinks and slips inside the enemy with the most HP for 2 s, where no enemy can attack him: four stings "
    "of 1.5x attack from within. Then he grows back and bursts out: 4x attack to it, and 1.2x to every other enemy in "
    "place. If it falls while he's inside, he's out at once: the stings that were left and the 4x go at the enemy with "
    "the most HP.",
    shape="none", extra=[(4 * 1.5, "four stings"), (4, "bursts out"), (1.2 * 2, "the others"),
                         (2 * VANISH, "out of reach for 2 s")]),
  "He's gone; the enemy glows from inside, twitches, and a gold beam shoots out of it for each sting, a new side every "
  "time. Then the sheet's big star, and he's standing there at full size.",
  P("Return on Investment", "When an enemy falls, 16% of all the damage he dealt to it is paid out: it hits the enemy "
    "with the most HP. If no enemy is left, it's added to the next one.", (ATTACKS * CRIT + price.BUDGET["Epic"]) * 0.8 * 0.16 * POINTS))
A("YellowcoatHero", "New",
  "The ascended sheet turns his stings into a hexagon that locks and bursts. He doesn't wait for an enemy to fall any "
  "more: he closes every account at once.",
  U("Liquidation", "Seven stings along the line, 1.2x attack each. Then a hexagon locks on every enemy in place and cashes "
    "out: each takes 30% of all the damage he has dealt to it so far (up to 5x attack).",
    shape="sweep", hits=7, power=1.2, extra=[(3 * 2.6, "about 2.6x cashed out on each")]),
  "All his stingers fire in turn, one, two, three, four darts at a time; a gold hexagon snaps round each enemy, and the "
  "more he has put into it, the bigger it blows.",
  P("Golden Parachute", "Once a battle, when he would fall, he bails out instead: he's left at 20% HP and no enemy can "
    "attack him for 2 s.",
    (0.32 * 0.6 + (price.SELF_HEAL["Other"] * 0.2 + 2 * VANISH) / BATTLE) * POINTS))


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
