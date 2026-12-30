"""Batch N5 of the new heroes (docs/NEW_HEROES.md): four Legendaries. Planned and built in one go on 2026-12-24 (the
owner: "Plan and build next"). kits.py imports this file for their stats (KitLabData, HeroDefinitions).

    python tools/kits/kits_new_heroes_n5.py         checks every kit against its budget
    python tools/kits/kits_new_heroes_n5.py doc     prints them for docs/NEW_HEROES.md
"""

import sys

import price
from kitlib import A, H, KITS, P, U

POINTS = 4.5  # passive points for 1 BP a round
ROUND = 12  # seconds
WAVE = 1.5  # rounds a wave lasts (ascended_rare_epic.py)
CRIT = 1.075  # what 15% crits add to an attack
SELF_HEAL = price.SELF_HEAL["Other"]  # a hero's own HP, for the HP Aldich Kian burns too
HIDDEN = price.TEAM["Guard"] * price.SELF_SHARE["Other"]["Guard"]  # a second no enemy can attack him
SWING = 1.4  # seconds between one enemy's attacks

# id: name, class, origin, ascended name. All four are Legendary.
HEROES = {
    "AldichKianHero": ("Aldich Kian", "Fighter", "Science", "Molten Dragon"),
    "FireForceHero": ("Fire Force", "Range", "Tech", "Inferno Bombardier"),
    "KlavHero": ("Klav", "Range", "Science", "Ultrasonic Maestro"),
    "RadioactiveGuyHero": ("Radioactive Guy", "Tank", "Science", "Fallout Behemoth"),
}

# ----------------------------------------------------------------------------------------- Aldich Kian

HOT = 0.65  # the share of the time he runs hot: a guess
H("AldichKianHero", "Standard", "New",
  "He put the fire in his own blood, and it burns whatever it finds. Angry Hero hits harder the less HP he has; he pays "
  "for his fire in HP, grows it back and starts again.",
  U("Flash Point", "Burns a fifth of the HP he has left, all at once, and breathes it out over the line: 3.8x attack to "
    "every enemy in place, and 0.2x more for every 10% of HP he had (up to 2x). They Burn (10% of attack a second, 5 s).",
    shape="all", power=3.8 + 0.2 * 6, enemy=[("Burn", "hit", 5, 0.1)],
    extra=[(-0.2 * 0.6 * SELF_HEAL, "the HP he burns")]),
  "The cracks in his skin light up from his chest to his throat; he leans back, and the sheet's flame waves pour out of his "
  "mouth, each wider than the last, over a floor of fire.",
  P("Runs Hot", "Each attack burns 1.2% of his max HP and deals 40% more damage. At 35% HP the fire goes out: no extra "
    "damage, but he grows back 4% of his max HP a second, until he's at 70%.",
    (ROUND * HOT * (0.4 * CRIT - 0.012 * SELF_HEAL) + ROUND * (1 - HOT) * 0.04 * SELF_HEAL) * POINTS))
A("AldichKianHero", "New",
  "On the ascended sheet he's on fire from head to toe, with a dragon over his chest and a wall of flame as big as "
  "he is. So he stops holding it in: all of him burns.",
  U("Spontaneous Combustion", "Goes up in flames, all of him: 3.3x attack to every enemy in place. For 2 s there's nothing "
    "left of him but fire: no enemy can attack him, and it burns the line four times for 0.4x. Then he grows back out of "
    "it and heals 15% of his max HP.",
    shape="all", power=3.3 + 0.4 * 4, self_heal=0.15, extra=[(2 * HIDDEN, "no enemy can attack him for 2 s")]),
  "He glows white and bursts into the sheet's great wall of fire; ash drifts where he stood. The fire runs along the line "
  "and back, draws together into a pillar, and he steps out of it, whole.",
  P("Let It Out", "When the fire goes out (Runs Hot), it goes out through the line: 40% of his attack to every enemy in "
    "place.", 0.6 * 0.4 * 3 * POINTS))

# ------------------------------------------------------------------------------------------ Fire Force

SHOTS = ROUND / 1.2
H("FireForceHero", "Standard", "New",
  "Battle Machine empties his guns at what he sees, and Metal Monger's missiles don't always work. His always do, only "
  "not yet: he's shooting at where the enemy is going to be.",
  U("Time on Target", "Six missiles go up one after another, each on a shorter path, and all of them land at the same "
    "moment: 4.6x attack to every enemy in place (of the next wave, if this one ends first). The missiles he already has "
    "in the air land with them, twice as hard.",
    shape="all", power=4.6, extra=[(6 / (3 * 1.2) * 1.2, "the missiles in the air, twice as hard")]),
  "The tubes on his back tip up and fire the sheet's missiles one by one: the first almost straight up, the last nearly "
  "flat. For a moment nothing happens. Then six points of light come together and the whole line goes up.",
  P("Fire and Forget", "Every 3rd shot also sends a missile straight up. 6 s later it comes down on the enemy with the "
    "most HP for 120% of his attack, in the next wave too.", SHOTS / 3 * 1.2 * POINTS))
A("FireForceHero", "New",
  "The ascended sheet's launchers stand open and glowing, loaded, with a palm out like a stop sign. He doesn't wait to be "
  "shot at any more.",
  U("Pre-Emptive Strike", "For 5 s he shoots first: each time an enemy attacks, one of his missiles hits it before its "
    "attack lands, for 0.9x attack. If that fells it, the attack never comes. Then both racks fire at once: 2.8x attack "
    "to every enemy in place.",
    shape="all", power=2.8, extra=[(3 * 5 / SWING * 0.9, "a missile for each enemy attack")]),
  "Red locks close on every enemy. Whenever one raises its arm, a missile is already there. Then the racks empty "
  "themselves in the sheet's swarms of three, into its great cloud of smoke and fire.",
  P("Standing Order", "A missile is already on its way when a wave arrives: 100% of his attack.", 1.0 / WAVE * POINTS))

# ------------------------------------------------------------------------------------------------ Klav

H("KlavHero", "Standard", "New",
  "Zapper Hero shakes the line and White Noise drowns it out. He's a collector: his cannon records every hit the "
  "team lands, and plays back the best ones.",
  U("Greatest Hits", "Plays back the three hardest hits the team has landed in this battle, one after another, at the enemy "
    "with the most HP: each as hard as it was, up to 3.4x his attack. Then he turns it up all the way: 2.2x attack to "
    "every enemy in place.",
    shape="all", power=2.2, extra=[(3 * 3.4 * 0.95, "three hits, nearly always at the limit")]),
  "Three of the sheet's sound discs come up over his cannon like records, small, middle and large. Each spins and fires its "
  "beam, wider every time; then the biggest one breaks into rings that roll over the line.",
  P("Playback", "His cannon records the hardest hit the team lands. Every 8 s it plays it back at the enemy with the most "
    "HP: the same hit again, up to 250% of his attack.", ROUND / 8 * 2.4 * POINTS))
A("KlavHero", "New",
  "The ascended cannon is made of vibranium and lets go of nothing. The sheet shows waves crossing and a ring lying flat on "
  "the floor: a dance floor, with everyone on it.",
  U("The Drop", "The build-up: eight beats, each a little sooner than the last, 0.3x attack to every enemy in place. Then "
    "a moment of silence: they hang in the air for 0.6 s. Then the drop: 2.7x attack to every enemy in place.",
    shape="all", power=8 * 0.3 + 2.7, hold=0.6),
  "The sheet's flat ring beats on the floor under the line, faster and faster, and the enemies bounce with it. Everything "
  "stops: they float, the light dims. Then the four-petal disc drops on them.",
  P("B-Side", "After each Playback he turns the record over: 20% of that hit to every other enemy in place.",
    ROUND / 8 * 2.4 * 0.2 * 2 * POINTS))

# ------------------------------------------------------------------------------------ Radioactive Guy

DOSED = 0.08  # the average dose on the enemies that hit him, of at most 10%
H("RadioactiveGuyHero", "Blaster", "New",
  "Stinger and Green Imp poison; radiation goes by numbers. What he gives off halves every second, and what the enemies "
  "pick up from him stays until they fall, and then moves on.",
  U("Half-Life", "Opens up and irradiates the line: 2.8x attack to every enemy in place, and he Taunts for 4 s. Every "
    "second it hits again for half as much: 1.4x, 0.7x and 0.35x.",
    shape="all", power=2.8 * (1 + 1 / 2 + 1 / 4 + 1 / 8), self=[("Taunt", 4, None)]),
  "The sheet's biggest trefoil opens over the line, and a ring goes through it. A second later a trefoil half the size, "
  "then half of that: each beat smaller and quieter, down to a single click.",
  P("Daily Dose", "Every hit he takes gives the attacker a dose: it deals 2% less damage for each, up to 10%, until it "
    "falls. Then its doses pass to the enemy with the most HP.",
    price.ENEMY["Weaken"] * DOSED * 2 * ROUND * POINTS))
A("RadioactiveGuyHero", "New",
  "The ascended sheet is full of splitting rings and sparks flying apart. The base form halves; this one doubles.",
  U("Chain Reaction", "One hit, then two, then four, then eight: 1.05x attack each, at random enemies, and every one leaves "
    "a dose (Daily Dose). He Taunts for 4 s.",
    shape="random", power=1.05, hits=15, self=[("Taunt", 4, None)],
    extra=[(price.ENEMY["Weaken"] * 0.05 * 3 * 8, "the doses")]),
  "He presses his hands together and lets one bright spark go. It splits where it hits, and each half splits again, until "
  "the line is full of green sparks and the last eight go off in the sheet's pillar.",
  P("Glow in the Dark", "An enemy with all five doses glows: every hero deals 3% more damage to it.",
    price.ENEMY["ArmorBreak"] * 0.03 * 2 * 0.6 * ROUND * POINTS))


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
