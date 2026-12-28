"""The Legendary and Mythic heroes' ascended kits: batch A3 of docs/ASCENSION.md (Claude's design, approved
by the owner 2026-12-15: "Approve"). Each replaces the 2026-12-12 plan's asc_ult and asc_passive in kits_legendary_mythic.py.

The rules are A2's (ascended_rare_epic.py; ASCENSION.md, "The ascended kits"): a new, creative move from the
ascended sheet wherever one makes sense, the base move bigger only where nothing newer fits (kind "Bigger",
with the reason); the next rarity's budget (Legendary 18.5 BP, Mythic 24.5); the base passive unchanged plus
one line from the ascended form. A Legendary's scene is bigger and better than its base one with no
world-scale layer; a Mythic's is a Big scene (KIT_PLAN.md, "Big ultimates"): one piece at the battlefield's
scale, and the world reacts.

Prices the model can't make are an `extra` with a note, from the same round model as A2's (8 hits taken a
round in front, 1.5 enemies the hero hit fall a round, 3 other ultimates a round, a once-a-wave save worth
1.6 BP, a hero falling about once in 7 rounds). A Range hero is hit about 3 times a round.
"""

import price
from kitlib import A, P, U

WAVE = 1.5  # rounds a wave lasts, for once-a-wave effects
POINTS = 4.5  # passive points for 1 BP a round
FALLS = 7  # rounds between a hero's falls, for when-he-falls effects

# ------------------------------------------------------------------------------------- Legendary

A("GiantBuster", "New",
  "A must: his ascended sheet trades the rock walls for the arc reactor's unibeam (its start, middle and "
  "end pieces), the repulsor fist and target reticles. Still a Tank: the reactor overcharge draws the "
  "enemies onto him and hardens the armor while the beam burns.",
  U("Unibeam Overdrive", "His arc reactor overcharges: he Taunts and takes 30% less damage (Guard) for 4 s "
    "while reticles lock onto every enemy in place and the chest unibeam burns through the line in three "
    "pulses of 1x attack. Then his repulsor fist rockets into the enemy with the most HP: 2.5x, stunned for "
    "1 s.",
    shape="passes", hits=3, power=1, hold=1, hold_to="first", self=[("Taunt", 4, None), ("Guard", 4, 0.3)],
    extra=[(2.5, "the rocket fist on the enemy with the most HP")]),
  "Blue lightning crackles over him as the reactor flares; cyan reticles snap onto each enemy; the sheet's "
  "unibeam (start, middle segments, end) spans the line and pulses three times; the repulsor fist rockets "
  "out and lands on the biggest enemy in the big starburst.",
  P("Arc Plating", "While his Modular Armor's Shield holds, blue lightning runs over it: he sends 40% of the "
    "damage it takes back at the attacker (Reflect).",
    price.buff("Reflect", 4, 0.4, "Tank", True) * 0.6 / WAVE * POINTS))

A("JuggTitan", "New",
  "Unstoppable Charge runs the line. The ascended sheet draws what the charge leaves behind: the rock trail, "
  "the ground erupting and rocks thrown up. So the torn ground stays under the enemies, slows them, and "
  "erupts: the line can't get away from where he has been.",
  U("Crimson Earthbreaker", "Charges through the whole line to the back, tearing up the ground: 2x attack to "
    "every enemy in place and 4x more to the one at the back. The torn ground stays under the enemy line for "
    "3 s (every enemy on it, and every one walking in, is Slowed 20%), then erupts: 1.2x attack to every enemy "
    "on it. He takes 30% less damage (Guard) for 4 s.",
    shape="all", power=2, enemy=[("Slow", "hit", 3, 0.2)], self=[("Guard", 4, 0.3)],
    extra=[(4, "the back enemy"), (1.2 * 3, "the eruption")]),
  "The sheet's red charge crescents and the long red streak through the line; a trail of broken rock (the "
  "rock trail) cracks under the enemies; then the ground eruptions burst up, rocks thrown into the air.",
  P("Can't Stop Me", "Each time a Stun, Freeze, Slow or Time stop fails to touch him (Unstoppable), the gem "
    "gives him 4 energy.", 1.0 * 4 * price.ENERGY * POINTS))

A("RockHero", "New",
  "Boulder Crash clobbers the front. The Thing at his best picks up the biggest thing near him and throws it: "
  "the ascended sheet's rock fists and boulders. So he clobbers the front enemy and throws it into the rest, "
  "and the whole line is Flattened, which his Rock Skin feeds on.",
  U("Clobberin' Time", "Grabs the front enemy and clobbers it twice (2x attack each), then hurls it into the "
    "line: it and every enemy it hits take 1.5x, and they're all Flattened for 4 s (they take 20% more damage "
    "and attack 20% slower).",
    shape="hits_single", hits=2, power=2,
    extra=[(1.5 * 3, "the throw: every enemy in place"),
           (price.enemy_effect("Flattened", 3, 4, 0.2), "Flattened on every enemy in place")]),
  "Two rock-fist clobbers on the front enemy (the gold crescents); he lifts it over his head and hurls it "
  "down the line; the flat gold shock rings and dust where it lands, ground cracks under every enemy. A boss "
  "is too heavy to lift: he rips up a boulder (the sheet's) and throws that instead.",
  P("Shake It Off", "Every 10 s his rock skin shakes off one debuff.", 1.2 * 0.35 * POINTS))

A("SteelMutant", "New",
  "Titanium Haymaker is one punch. The ascended sheet draws the ground answering it: silver shockwaves and "
  "spiked ground rings that grow. Rings that ripple out land hardest on the front enemy, the one hitting the "
  "team, so it's a Tank's move.",
  U("Steelquake", "Slams the ground and three spiked steel rings ripple out from him, each reaching one enemy "
    "further: the front enemy is hit by all three, the next by two and the one behind by one, 1.6x attack a "
    "ring, and each ring breaks armor (Armor break 8% a ring, 5 s). He Taunts for 4 s and takes 20% less "
    "damage (Guard) for 3 s.",
    self=[("Taunt", 4, None), ("Guard", 3, 0.2)],
    extra=[(6 * 1.6, "6 ring hits: 3 on the front enemy, 2 on the next, 1 on the third"),
           (price.enemy_effect("ArmorBreak", 1, 5, 0.48), "Armor break 8% a ring: 24%, 16% and 8%")]),
  "His fist goes into the ground (the cracked-ground patch); the sheet's spiked rings expand one after "
  "another, crystal and rock spikes jutting from each; silver whirl rings circle him while he Taunts.",
  P("Steelborn", "While he's steel (Organic Steel), every enemy that hits him cracks its armor on him: Armor "
    "break 10% for 2 s.", 2.7 * price.enemy_effect("ArmorBreak", 1, 2, 0.1) / WAVE * POINTS))

A("StoneGiant", "New",
  "Seismic Slam is one slam. The ascended sheet plants the mace in the ground with crystal spikes erupting "
  "round it in growing sizes: so the mace stays in the enemy line and the earth keeps rising under them, "
  "harder each second, while he holds their attention.",
  U("Tectonic Mace", "Hurls his lava mace into the middle of the enemy line, where it plants itself for 4 s: "
    "crystal spikes erupt round it every second, each bigger than the last (0.6x, 0.8x, 1x and 1.2x attack to "
    "every enemy in place), and its lava cracks Slow every enemy in place 20%. He Taunts for 5 s.",
    shape="all", enemy=[("Slow", "hit", 4, 0.2)], self=[("Taunt", 5, None)],
    extra=[(3 * (0.6 + 0.8 + 1.0 + 1.2), "4 spike eruptions, each bigger")]),
  "The mace spins through the air (the sheet's throw arc) and plants itself in the line, its lava core "
  "glowing; the sheet's crystal spikes burst up round it, bigger each second, and lava cracks spread under "
  "the enemies' feet.",
  P("Molten Core", "His attacks on Slowed enemies also Burn them (5% of attack a second, 3 s).", 0.6 * POINTS))

A("SymbioteVigilante", "New",
  "Tendril Eruption holds the screen. Voidbound, the symbiote is hungry: the ascended sheet's grabbing "
  "tendrils and the tendril cage. It seizes the line and eats the weakest enemy whole, which no other hero "
  "does, and it feeds him.",
  U("Devour", "Tendrils seize every enemy in place: 2.3x attack, and they're Poisoned (1.5% of max HP a "
    "second, 4 s). Then the symbiote devours the weakest one: if its HP is below 25% it falls at once (a boss "
    "takes 4x attack instead), and he heals 15% of his max HP. He Taunts for 4 s.",
    shape="all", power=2.3, enemy=[("Poison", "hit", 4, 0.015)], self_heal=0.15, self=[("Taunt", 4, None)],
    extra=[(3, "devours an enemy below 25% HP")]),
  "The sheet's grabbing tendrils shoot out of the ground and wrap each enemy; the tendril arch closes over "
  "the weakest like jaws, a purple burst, and it's gone. Purple veins pulse over him while he Taunts.",
  P("Lethal Protector", "When another hero drops below 30% HP, he Taunts for 3 s (once each wave).",
    0.8 * (price.buff("Taunt", 3) + 0.6) / WAVE * POINTS))

A("ClawMutant", "New",
  "Feral Lunge is one leap. The ascended sheet is a berserker's: gold claw slashes, X slashes and the huge "
  "claw starburst. He tears through the line, and the more he's hurt the more he slashes, as his Berserker "
  "passive is.",
  U("Berserker Frenzy", "Tears along the line: 8 claw slashes, front to back and back, 1.5x attack each, plus "
    "one more slash for every 10% of HP he's missing (up to 5 more); each Withers its target (8% of attack a "
    "second, 4 s). The last buries both claws in the enemy with the most HP: 5x, and the claws burst out of "
    "it.",
    shape="sweep", hits=8, power=1.5, enemy=[("Wither", "hit", 4, 0.08)],
    extra=[(2 * 1.5, "about 2 more slashes (missing about 20% HP)"), (5, "the last on the enemy with the most HP")]),
  "Gold claw slashes and X slashes flash along the line, faster and faster; the last plunges into the "
  "biggest enemy and the sheet's claw starburst explodes out of it, sparks flying.",
  P("Adamantium Edge", "His crits carve an X: their target Withers (8% of attack a second, 4 s).",
    2.5 * price.enemy_effect("Wither", 1, 4, 0.08) * POINTS))

A("DrSquidHero", "New",
  "Tentacle Rampage strikes with every tentacle at once. The Kraken Overlord's tentacles think for themselves "
  "(the sheet's X formation, the four round a green core, the tentacle beam): each does its own job.",
  U("Kraken Protocol", "His four tentacles each take a job: one seizes the enemy with the most HP (held 1.5 s, "
    "Armor break 20% for 4 s), one fires a green beam through every enemy in place (2.4x attack), one hammers "
    "the enemy with the least HP three times (1.5x each), and one guards him (he takes 30% less damage for "
    "4 s).",
    shape="all", power=2.4, hold=1.5, hold_to="first", enemy=[("ArmorBreak", "first", 4, 0.2)],
    self=[("Guard", 4, 0.3)], extra=[(3 * 1.5 * 0.95, "3 strikes on the enemy with the least HP")]),
  "The four tentacles fan out in the sheet's X; one coils round the biggest enemy, one fires the green beam "
  "down the line, one hammers the weakest, one curls in front of him as a shield; the green core bursts "
  "between them.",
  P("Long Reach", "When another hero drops below 30% HP, a tentacle catches it: a Shield of 8% of its max HP "
    "(once for each hero each wave).", 0.6 * price.SHIELD / 4 * 0.08 * POINTS))

A("Magika", "New",
  "Limbo Step drops one enemy through a disc. The ascended sheet draws Limbo itself: gold-rimmed portals "
  "with swords flying out of them, 1, 2, 3 and 5 at a time, and swords converging in a star. Her soulsword, "
  "multiplied by Limbo.",
  U("Limbo Gates", "Limbo portals open round the enemy line and swords fly out in growing volleys: 1, 2 and 3 "
    "swords at random enemies (1.5x attack each), then 5 at once that converge on the enemy with the most HP "
    "(1.5x each): it's pinned for 1 s and Sealed for 4 s (no specials).",
    shape="random", hits=6, power=1.5, hold=1, hold_to="first", enemy=[("Seal", "first", 4, None)],
    extra=[(5 * 1.5, "5 converging swords on the enemy with the most HP")]),
  "Purple portals with gold rims open round the line; swords fly out of them in growing volleys, then five "
  "converge on the biggest enemy in the sheet's star, and the purple vortex swirls round it.",
  P("Soul Cut", "Her Stepping Disc cut also Seals its target for 1.5 s (no specials).",
    2.4 * price.enemy_effect("Seal", 1, 1.5) * POINTS))

A("PantherHero", "New",
  "Kinetic Burst releases what the suit stored. The Vibranium Monarch stores it on purpose: he draws the "
  "enemies onto him, takes their hits for nothing and gives it all back at once (the sheet's big kinetic ring "
  "with its gold markers).",
  U("Vibranium Absorption", "Opens his arms and lets them come: he Taunts for 3 s and his suit absorbs every "
    "hit (he takes no damage), each one charging it. Then the release: 2x attack to every enemy in place, "
    "plus 0.4x for each hit absorbed, and every other hero gets 12 energy.",
    shape="all", power=2, energy=12, self=[("Taunt", 3, None), ("Guard", 3, 1.0)],
    extra=[(4.5 * 0.4 * 3, "0.4x a hit absorbed (about 4.5)")]),
  "Purple kinetic rings ripple over his suit with each hit he absorbs, brighter each time; then the big "
  "kinetic ring with the gold triangle markers bursts out of him over the line, and the purple eruption under "
  "the enemies.",
  P("King's Rally", "Each time his Kinetic Release goes off, every hero deals 5% more damage (Might) for 3 s.",
    0.67 * price.buff("Might", 3, 0.05) * POINTS))

A("Rowg", "New",
  "Power Drain takes from one enemy. The Power Devourer takes from them all: the ascended sheet's big drain "
  "vortex and its wide drain eruption. The more enemies she drains, the stronger she gets.",
  U("Devouring Vortex", "A drain vortex opens over the enemy line and pulls their power into her for 3 s: every "
    "enemy in place takes 1x attack a second and is Weakened 25%, and every hero heals 5% of its max HP. For "
    "each enemy in it, she deals 10% more damage (Might) for 6 s.",
    shape="passes", hits=3, power=1, enemy=[("Weaken", "hit", 3, 0.25)], heal=0.05, self=[("Might", 6, 0.3)]),
  "The sheet's green drain vortex spins up over the line, green swirls pulled out of each enemy into her "
  "hands; her outline glows greener with each one; the wide drain eruption as it closes.",
  P("Stolen Strength", "When an enemy she hit falls, she keeps a piece of its power: 3% more damage until the "
    "wave ends (up to 15%).", 3.4))

A("SpiderHero", "New",
  "Web Barrage sticks the line. His ascended suit is cosmic, and so are its webs: the sheet draws the nets "
  "growing, then cosmic-shattered webs breaking into purple shards. The web holds them, then breaks on them.",
  U("Shatterweb", "A cosmic web net grows over the enemy line: 1x attack to every enemy in place, stuck for 1 s. "
    "Then the web shatters into purple shards: 3.2x attack to each of them, and the shards stay in them: they "
    "take 10% more damage (Armor break 10%) for 4 s.",
    shape="all", power=1, hold=1, enemy=[("ArmorBreak", "hit", 4, 0.1)], extra=[(3.2 * 3, "the web shatters")]),
  "Web shots fly and the net grows over the line (the sheet's growing nets), glowing purple; it cracks like "
  "glass and shatters into the purple shards, which stick in the enemies and glitter.",
  P("Cosmic Sense", "Each attack he dodges, a web shard flies back at the attacker: 100% of his attack.",
    0.56 * 1.0 * POINTS))

A("StarHero", "Bigger",
  "Kept: her Binary Afterglow passive is built on Binary Beam (her blasts splash for 5 s after it), and the "
  "ascended sheet draws the same photon beams and star bursts, bigger. So the beam sweeps the line and back.",
  U("Binary Beam: Photon Captain", "Goes Binary, and the beam sweeps the line there and back: 2.4x attack to "
    "every enemy in place each way, and they Burn (10% of attack a second, 5 s). She attacks 30% faster "
    "(Haste) for 4 s.",
    shape="passes", hits=2, power=2.4, enemy=[("Burn", "hit", 5, 0.1)], self=[("Haste", 4, 0.3)]),
  "Her gold glow flares to Binary; the sheet's photon beam sweeps out along the line and back, gold star "
  "bursts popping on each enemy, the gold ring round her as she speeds up.",
  P("Photon Absorption", "When an enemy's special hits her, she absorbs it: she takes 30% less from it and gets "
    "10 energy.", 0.5 * (10 * price.ENERGY + 0.4) * POINTS))

A("EbonyMao", "New",
  "Debris Storm hurls rubble. Ebony Maw's real power is his tongue: the Void Whisperer talks an enemy into "
  "fighting for him. A new effect (an enemy turned), with the sheet's debris rings and cracked boulder for "
  "the rest.",
  U("Void Whisper", "Whispers to the enemy with the most HP: for 3 s it fights for him, attacking the other "
    "enemies (a boss won't turn: it Despairs 40% for 3 s instead). Orbiting debris rings close round the rest: "
    "2.5x attack to every other enemy in place, and they Despair 20% for 3 s. A cracked boulder hits the "
    "target after 3 s for 4.5x attack or 9x against a boss. If the boss is alone in place, both spare "
    "rings add 2.5x each for a 14x hit.",
    shape="single", power=4.5, splash=2.5, enemy=[("Despair", "others", 3, 0.2)],
    # The boss resists turning. Price the stronger of the two outcomes.
    extra=[(max(8, 9 - 4.5 + price.enemy_effect("Despair", 1, 3, 0.4)), "turn for 3 s or boss Despair and a stronger boulder")]),
  "A purple whisper curls into the biggest enemy's ear and its eyes glow purple; it turns on its friends. The "
  "sheet's debris rings orbit the others, growing, and close in; the cracked boulder flies at the turned one "
  "as it wakes.",
  P("Debris Ring", "When an enemy hits him, 20% of the time orbiting debris strikes back: it Despairs 15% for "
    "2 s.", 3 * 0.2 * price.enemy_effect("Despair", 1, 2, 0.15) * POINTS))

A("ElectricHero", "New",
  "Chain Lightning runs along the line. The Voltage Sovereign calls the sky down instead (the sheet's "
  "lightning field and vertical sky bolts), and his Static Charge, which grows with every ultimate in the "
  "fight, adds bolts: the longer the fight, the bigger the storm.",
  U("Sovereign Storm", "A lightning field crackles under the enemy line, Slowing every enemy in place 20% for "
    "3 s, and bolts fall from the sky: 6 bolts at random enemies (2x attack each), plus one more for each "
    "Static Charge he has (up to 5 more).",
    shape="random", hits=6, power=2, enemy=[("Slow", "hit", 3, 0.2)],
    extra=[(2.5 * 2 * 0.9, "about 2.5 more bolts from his Static Charge")]),
  "The sheet's lightning field spreads over the ground under the enemies, crackling gold; vertical bolts "
  "fall one after another, the big branching lightning last, with the ground bolt impact under each.",
  P("Last Spark", "When he falls, his charge bursts out of him: every enemy in place is stunned for 1 s (on a "
    "boss, its special is pushed back).", price.enemy_effect("Stun", 3, 1) / FALLS * POINTS))

A("FlameHero", "New",
  "The owner kept Fire Tornado as it is, and the ascended sheet draws fire tornadoes in every size. So now "
  "there's one on every enemy, and they merge into a giant one: the tornado stays his, as a new shape.",
  U("Firestorm", "Three fire tornadoes rise, one on each enemy in place, and spin for 2 s: three touches of 1.1x "
    "attack each, every touch Burning (15% of attack a second, 5 s). Then they merge into one giant tornado "
    "that runs down the line: 2.4x attack to every enemy in place.",
    shape="passes", hits=3, power=1.1, enemy=[("Burn", "hit", 5, 0.15)], extra=[(2.4 * 3, "the giant tornado")]),
  "Three of the sheet's fire tornadoes rise under the enemies, the fire ring spreading on the ground between "
  "them; they lean in and merge into the biggest tornado, which tears down the line and bursts.",
  P("Wildfire", "Every 6 s the fire spreads: each Burning enemy sets the one behind it Burning (8% of attack a "
    "second, 3 s).", 2 * 2 * price.enemy_effect("Burn", 1, 3, 0.08) * POINTS))

A("GreenImp", "Bigger",
  "Kept: the owner kept Pumpkin Bombs as it is (2026-12-13), and the ascended sheet draws the same bombs in "
  "volleys of 1 to 5, thrown from the glider. So it's the bombs, more of them, from the glider, and the gas "
  "stays.",
  U("Pumpkin Bombs: Hallow Overlord", "Swoops over the line on his glider dropping growing volleys: 1, 2, 3, 4 "
    "and 5 pumpkin bombs (15 in all) at random enemies, 1.15x attack each. Their gas hangs over the line for "
    "4 s: every enemy in it, and every one walking in, is Poisoned (1.5% of max HP a second).",
    shape="random", hits=15, power=1.15, enemy=[("Poison", "hit", 4, 0.015)]),
  "He rides the sheet's glider over the enemy line; the volleys (1 to 5 bombs) drop one after another; big "
  "green-orange explosions, and the green gas hangs over the line.",
  P("Glider Swoop", "Every 10 s his glider swoops at the enemy with the least HP: 60% of his attack.",
    1.2 * 0.6 * POINTS))

A("LaserEye", "Bigger",
  "Kept: the owner kept Optic Blast as it is (2026-12-13), and the ascended sheet draws the same beam in "
  "growing sizes, a long beam and a triple beam. So the visor opens all the way and the beam grows as it "
  "holds.",
  U("Optic Blast: Crimson Gaze", "Opens his visor all the way: the beam widens as it holds, three pulses "
    "through every enemy in place (1x, 1.5x and 2.2x attack); the last knocks the front one down (stunned "
    "1 s) and breaks their armor (Armor break 15% for 3 s).",
    shape="all", hold=1, hold_to="first", enemy=[("ArmorBreak", "hit", 3, 0.15)],
    extra=[(3 * (1 + 1.5 + 2.2), "3 pulses, each wider")]),
  "The visor slides up; the sheet's red beams in growing sizes, one after another, the last the long triple "
  "beam filling the line; the red ring bursts on the front enemy.",
  P("Opening Orders", "For the first 5 s of each wave, every hero deals 4% more damage (Might).",
    price.buff("Might", 5, 0.04) / WAVE * POINTS))

A("MetalHero", "New",
  "Pulse Barrage is one weapon. The Arc Paragon's nanotech is all of them: the sheet's wing blades, the fan "
  "of beams converging on a point and the unibeam triangle. Every weapon still goes into the one enemy (as "
  "the owner wanted), with the blades keeping the rest busy.",
  U("Nano Arsenal", "His nanotech grows every weapon at once: a fan of five repulsor beams converges on the "
    "enemy with the most HP (1.8x attack each, Armor break 15% for 4 s), the nano wing blades fly out and cut "
    "every other enemy in place (1.5x), and the unibeam finishes the target: 4x (if it fell, the next one).",
    shape="hits_single", hits=5, power=1.8, enemy=[("ArmorBreak", "hit", 4, 0.15)],
    extra=[(1.5 * 2, "the wing blades on the other enemies"), (4, "the unibeam")]),
  "Nano armor ripples and grows wing blades and weapon pods; the sheet's fan of beams converges on the "
  "biggest enemy, the wing blades spin out along the line, then the unibeam triangle on his chest fires and "
  "the big blast.",
  P("Reactor Surge", "When an enemy falls to his ultimate, he gets 12 energy back.",
    0.4 * 12 * price.ENERGY * POINTS))

A("DeceptiveGod", "New",
  "A must: the ascended sheet trades the illusion clones for the world tree, its branches and roots. Still a "
  "Support: the tree feeds the team and its roots slow the enemies; and the illusions, his trick, step out "
  "of it to fight beside the heroes.",
  U("Yggdrasil", "The world tree rises behind the team for 5 s. Its branches hang over the heroes: every hero "
    "regenerates 2% of its max HP a second, and an illusion of each steps out of the tree to fight beside it "
    "(every hero deals 20% more damage, Might). Its roots spread under the enemy line: every enemy on the "
    "screen is Slowed 25% for 4 s.",
    team=[("Regen", 5, 0.02), ("Might", 5, 0.2)], enemy=[("Slow", "screen", 4, 0.25)]),
  "Green wisps gather and the sheet's world tree grows behind the team, three heroes tall; its branches "
  "spread over them, green stars falling; roots run along the ground under the enemy line and wrap their "
  "feet; a green copy of each hero steps out of the trunk.",
  P("Mirage Guard", "Every 6 s an illusion steps in front of the hero with the least HP and takes the next hit "
    "meant for it.", 2 * price.HEAL / 4 * 0.045 * POINTS))

A("StretchyHero", "Bigger",
  "Kept: the body wall that guards and reflects is Mister Fantastic's, and the ascended sheet draws it bigger: "
  "the wall is a dome now (the sheet's big elastic domes). The sheet's elastic punch is the addition: the "
  "dome snaps out at the end.",
  U("Elastic Wall: Boundless Dome", "Stretches into a dome over the whole team: every hero takes 35% less "
    "damage (Guard) and sends 30% back (Reflect) for 5 s, and heals 4% of its max HP. When the dome lets go it "
    "snaps out: 1x attack to every enemy in place.",
    team=[("Guard", 5, 0.35), ("Reflect", 5, 0.3)], heal=0.04, extra=[(3, "the snap: 1x to every enemy in place")]),
  "He stretches up and over into the sheet's blue elastic dome, covering the whole team; hits bounce off it "
  "in ripples; it lets go and snaps out at the enemy line like a slingshot.",
  P("Bounce Back", "Once a wave, when a hero is Stunned or Frozen, his arm snaps it out: the hold ends at "
    "once.", 1.6 / WAVE * POINTS))

# ----------------------------------------------------------------------------------------- Mythic

A("AngryHero", "New",
  "Rage Smash hits the front. The Primal Worldbreaker breaks the world: the ascended sheet's green shock "
  "rings in growing sizes, gamma eruptions and the gamma ball. His thunderclap shakes the whole screen three "
  "times, harder each time, and he stands in the middle of it roaring.",
  U("Worldbreaker", "Claps three times, each harder: three gamma shock rings roll across the whole screen, 1.2x, "
    "1.6x and 2x attack to every enemy on it; the last stuns them for 0.5 s (on a boss, its special is pushed "
    "back). He roars: he Taunts for 5 s and takes 30% less damage (Guard) for 5 s.",
    shape="screen", hold=0.5, hold_to="screen", self=[("Taunt", 5, None), ("Guard", 5, 0.3)],
    extra=[((1.2 + 1.6 + 2.0) * price.SCREEN, "three shock rings, each harder")]),
  "Big: the sky goes green-black and his gamma nodes glow; he gathers gamma into the sheet's cracked gamma "
  "ball between his hands and claps it: three shock rings across the whole battlefield, each bigger, the "
  "ground splitting and gamma erupting through the cracks, gamma rocks thrown into the air; the screen "
  "shakes harder each time.",
  P("Gamma Healing", "Below 30% HP he regenerates 3% of his max HP a second.",
    price.buff("Regen", 12, 0.03, "Tank", True) * 0.15 * POINTS))

A("RingHero", "New",
  "Ten Rings runs the line. The Ten-Ring Emperor commands them at any size: the ascended sheet's double row "
  "of rings (a wall) and the ring vortex. The rings guard the team first, then become a vortex over the "
  "enemies.",
  U("Ten-Ring Dominion", "The ten rings grow huge. First they stand in a double row in front of the team: every "
    "hero takes 20% less damage (Guard) for 4 s. Then they spiral up into a vortex over the enemies: three "
    "passes through every enemy on the screen, 1.65x attack each, and they're Slowed 30% for 3 s.",
    shape="screen", power=1.65, enemy=[("Slow", "hit", 3, 0.3)], team=[("Guard", 4, 0.2)],
    extra=[(2 * 1.65 * price.SCREEN, "two more passes")]),
  "Big: the rings rise off his arms and grow as tall as he is; they slam down in a double row in front of the "
  "team (the sheet's ring wall), then lift and spiral into a gold vortex that fills the sky over the "
  "battlefield, sweeping the enemies three times; gold light floods the screen, and the ring sunburst flares "
  "as they come home.",
  P("Returning Ring", "When an enemy he Slowed falls, its ring comes back to him: he gets 5 energy.",
    1.0 * 5 * price.ENERGY * POINTS))

A("ThunderHero", "Bigger",
  "Kept: the storm over the whole screen is Thor, and it's this plan's own example (Thunder Storm: Ragnarok); "
  "the ascended sheet draws it bigger, Mjolnir in a lightning pillar and the Bifrost circles. The sheet's "
  "three hammers are the addition.",
  U("Thunder Storm: Ragnarok", "A Bifrost rune circle opens over the battlefield and the storm comes through "
    "it: lightning strikes every enemy on the screen twice (2.2x attack each), stunning them for 0.5 s (on a "
    "boss, its special is pushed back). Then three hammers fall through rune circles onto the three enemies "
    "with the most HP: 1.5x each. He deals 25% more damage (Might) for 5 s.",
    shape="screen", power=2.2, hold=0.5, hold_to="screen", self=[("Might", 5, 0.25)],
    extra=[(2.2 * price.SCREEN, "the second strike"), (3 * 1.5, "three hammers")]),
  "Big: the sky darkens and a Bifrost rune circle opens across it, rainbow-edged; lightning floods down "
  "through it onto every enemy twice, the ground lightning starburst under each; three hammers drop through "
  "smaller rune circles onto the biggest enemies, and Mjolnir lands back in his hand in a lightning pillar.",
  P("Bifrost Mark", "Where his hammer throw (Mjolnir) lands, a rune circle stays under its target: the next "
    "hit any hero lands on it deals 50% more.", 2.4 * 0.5 * POINTS))

A("Conqueror", "New",
  "Time Rift stops time. The Tyrant of Ages bends it: the ascended sheet's clock dials in growing sizes and "
  "the vertical rift. A time loop is a new rule: every hit the team lands in it happens twice.",
  U("Temporal Echo", "Clock dials spin up over the battlefield and a rift strike hits every enemy on the screen "
    "(2.5x attack); time stops for them for 1 s (they take 20% more damage while stopped). They're caught in a "
    "time loop for 4 s: when it ends, every hit they took in it lands again at 35%.",
    shape="screen", power=2.5, enemy=[("TimeStop", "screen", 1, 0.2)],
    extra=[(price.TEAM_RATE * 4 * 0.35, "the echo: 35% of the team's hits on them for 4 s")]),
  "Big: the screen tints cyan and purple; giant clock dials (the sheet's time circles) spin up over the "
  "enemy line, their hands racing; the rift portal tears open and the strike comes out of it; when the loop "
  "closes, the dials run backward and every hit flashes again on the enemies at once.",
  P("Time Slip", "Every 15 s time stops for the enemy with the most HP for 0.5 s (it takes 20% more damage "
    "while stopped; on a boss, its special is pushed back).",
    0.8 * price.enemy_effect("TimeStop", 1, 0.5, 0.2, True) * POINTS))

A("Hellene", "New",
  "Blade Field brings the swords up. Hela's power is the dead: the Helheim Empress raises the ones she kills, "
  "with the ascended sheet's thorn crown, swords from the ground and the big sword. The dead fighting their "
  "own side is new.",
  U("Army of Hel", "Her thorn crown blazes and Helheim opens under the battlefield: swords burst up under every "
    "enemy on the screen (3.5x attack), and they're Moonless for 4 s (20% more damage taken, no healing). For "
    "6 s every enemy that falls (not a boss) rises as one of her dead and fights the others for 4 s. Then the big sword "
    "falls on the enemy with the most HP: 3x.",
    shape="screen", power=3.5, enemy=[("Moonless", "hit", 4, 0.2)],
    extra=[(4, "the fallen rise and fight for her (about 1)"), (3, "the big sword")]),
  "Big: the screen goes black and green, green ghost light in the sky; her thorn crown flares; swords burst "
  "up under every enemy (the sheet's fans of 3 and 5), the ground turning to Helheim's black stone; the "
  "fallen rise as green shades and turn on their own; the big sword with its small ones drops from the sky "
  "onto the biggest enemy.",
  P("Thorn Crown", "The first time each wave her HP drops below 50%, her crown flares: every enemy in place is "
    "Moonless 10% for 3 s.", 0.5 * price.enemy_effect("Moonless", 3, 3, 0.1) / WAVE * POINTS))

A("MadRobot", "New",
  "Annihilation Ray is one ray. Dominion Omega is a legion: the ascended sheet's vertical ring portal, "
  "reticle cores and the long beam. His drones pour through the portal, then the ray comes from it.",
  U("Legion of Ultron", "A ring portal opens over the battlefield and his legion pours through: 12 drone rays at "
    "random enemies (1.3x attack each), then the long ray from the portal onto the enemy with the most HP: "
    "8x, Armor break 25% for 5 s.",
    shape="random", hits=12, power=1.3,
    extra=[(8, "the long ray"), (price.enemy_effect("ArmorBreak", 1, 5, 0.25, True), "Armor break 25% on it")]),
  "Big: the sky turns red; the sheet's vertical ring portal opens above the battlefield, a broken ring of red "
  "light; red-eyed drones stream out of it raining red rays; the portal flares and the long beam drives "
  "down onto the biggest enemy, the big explosion.",
  P("Learning Machine", "When another hero uses its ultimate, he learns from it: his next shot deals 30% more.",
    3 * 0.3 * POINTS))

A("MetalSurfer", "New",
  "Power Cosmic blasts the screen. The Herald of Worlds rides the cosmos: the ascended sheet's comet "
  "streaks, board dives and the thrown board. He comes down as a comet three times, then throws the board.",
  U("Comet Run", "Dives out of the sky as a comet three times, through every enemy in place each time (1.3x "
    "attack), the cosmic trail Slowing them 25% for 3 s. Then he throws his board across the whole screen and "
    "it comes back: 1.2x to every enemy on the screen each way.",
    shape="passes", hits=3, power=1.3, enemy=[("Slow", "hit", 3, 0.25)],
    extra=[(2 * 1.2 * price.SCREEN, "the board, there and back")]),
  "Big: the sky turns to deep space, stars over the battlefield; three comet streaks dive across the screen "
  "through the enemy line, each impact flaring cosmic blue; the board flies across the whole field and back "
  "like a boomerang, and the cosmic starburst as he catches it.",
  P("Mark for Galactus", "When an enemy falls, he marks the next world: the enemy with the most HP takes 6% "
    "more damage (Armor break 6%) for 3 s.", 2 * price.enemy_effect("ArmorBreak", 1, 3, 0.06, True) * POINTS))

A("MindProfessor", "New",
  "Mind Lock holds minds still. The Psionic Overmind reads them: the ascended sheet's giant Cerebro target "
  "circles over every enemy. Knowing every move they'll make, the team dodges them.",
  U("Overmind", "Cerebro's circles lock onto every enemy on the screen and he links their minds to his: "
    "psychic arrows hit each for 2x attack, and they Despair 20% for 4 s. Through the link he reads their every "
    "move: every hero dodges 20% of attacks for 5 s.",
    shape="screen", power=2, enemy=[("Despair", "hit", 4, 0.2)],
    extra=[(price.buff("Guard", 5, 0.3), "every hero dodges 20% for 5 s (a dodge is worth 1.5 times its Guard)")]),
  "Big: the screen dims to purple; giant Cerebro target circles appear over every enemy and the orbit ring "
  "spins round him; purple psychic arrows fly from him into each; a faint purple glow on each hero while it "
  "dodges.",
  P("Foresight", "Every 8 s he reads the mind of the enemy closest to its special: its special is pushed back "
    "2 s.", 1.5 * price.enemy_effect("Seal", 1, 2) * POINTS))

A("SentiRobot", "New",
  "Sentinel Beam is one sweep. Overseer Prime contains: the ascended sheet's gold hexagon cores make a grid "
  "that locks every power inside it, and its double beam sweeps the grid twice.",
  U("Containment Grid", "A gold hexagon grid drops over the enemy line for 4 s: every enemy in it, and every one "
    "that walks in, is Sealed (no specials) and takes 15% more damage (Armor break 15%). The double beam "
    "sweeps the grid twice: 2.8x attack to every enemy in place each time.",
    shape="passes", hits=2, power=2.8, enemy=[("Seal", "hit", 4, None), ("ArmorBreak", "hit", 4, 0.15)]),
  "Big: gold hexagons tile out across the sky and drop over the enemy line, the grid glowing; the screen "
  "tints gold; the double beam from his chest sweeps the grid there and back, and the big burst.",
  P("Mutant Hunter", "He deals 15% more damage to Sealed enemies.", 3.4))

A("SkullRider", "New",
  "A must: the ascended sheet is chains and twin pistols, where Penance Stare is the eyes. The chains bind the "
  "whole screen in hellfire, and the guns judge them.",
  U("Hellfire Judgment", "Hellfire chains wrap every enemy on the screen: they're held for 1 s (on a boss, its "
    "special is pushed back) and Burn (15% of attack a second, 5 s). Then he draws both pistols: 10 hellfire "
    "bullets at random enemies, 1.4x attack each, and each bullet that hits a Burning enemy makes its fire "
    "flare for 0.5x more.",
    shape="screen", hold=1, hold_to="screen", enemy=[("Burn", "hit", 5, 0.15)],
    extra=[(10 * 1.4 * 0.9, "10 bullets at random enemies"), (10 * 0.5 * 0.9, "the flare on Burning enemies")]),
  "Big: hellfire washes over the screen (an orange-black tint, the ground burning); the sheet's chains lash "
  "out in every form, coiling round each enemy and locking in the chain cross; he draws both pistols and gold "
  "bullets rip through the burning line, the chain burst flaring on each.",
  P("Spirit of Vengeance", "When another hero falls, he deals 25% more damage for 8 s.",
    0.3 * price.buff("Might", 8, 0.25, "Range", True) * POINTS))

A("StormMutant", "New",
  "Thunder Squall is one squall. The Tempest Queen is the weather: the ascended sheet's big storm clouds, "
  "tornadoes and wind rings. The storm stays for 5 s, against the enemies and at the heroes' backs.",
  U("Tempest", "Calls a tempest over the battlefield for 5 s: lightning strikes a random enemy 11 times (1.2x "
    "attack each), the winds Slow every enemy on the screen 15%, and a tailwind makes every hero attack 25% "
    "faster (Haste).",
    shape="random", hits=11, power=1.2, enemy=[("Slow", "screen", 5, 0.15)], team=[("Haste", 5, 0.25)]),
  "Big: the sky turns to a black storm over the whole battlefield; the sheet's big storm cloud spans it, "
  "lightning falling from it; a big tornado spins behind the enemy line; wind rings blow past the heroes, "
  "their capes streaming forward.",
  P("Storm Front", "At the start of each wave a storm cloud hangs over the enemy line for 5 s: lightning "
    "strikes a random enemy each second for 50% of her attack.", 5 * 0.5 / WAVE * POINTS))

A("JeanGravy", "Bigger",
  "Kept: Phoenix Force is Jean's whole kit (the heal, the rebirth, the fire), and the ascended sheet draws "
  "the phoenix bigger, its wings spread over everything. The bigger fire brings back every fallen hero, not "
  "just the first, and burns their debuffs away.",
  U("Phoenix Force: Eternal", "The Phoenix spreads its wings over the battlefield: every hero heals 18% of its "
    "max HP and its debuffs burn away, and every fallen hero rises with 30% HP. Then it dives through the enemy "
    "line: 2x attack to every enemy on the screen, and they Burn (15% of attack a second, 5 s).",
    shape="screen", power=2, heal=0.18, enemy=[("Burn", "hit", 5, 0.15)],
    extra=[(2, "debuffs burn away"), (1.2 * 10 * 0.3, "every fallen hero rises (about 1.2) with 30% HP")]),
  "Big: the screen goes gold and red; the sheet's huge phoenix rises out of flames behind the team, its "
  "wings spreading across the whole battlefield; fire birds fly to each hero; the fallen rise out of the "
  "flames; then the phoenix dives through the enemy line and the ground burns.",
  P("Ashes", "When she rises (Rebirth), the flames heal every hero 20% of its max HP.",
    price.HEAL * 0.2 / FALLS * POINTS))

A("SorcererHero", "New",
  "A must: the ascended sheet is dark magic (sigils, a dark portal, tentacles, a demon's face in a sigil "
  "circle), where Time Loop is the Eye. Still a Support: the pact's power goes to the team, and he pays for "
  "it.",
  U("Dread Pact", "Opens a sigil circle and bargains with the dark dimension: a demon's face rises in it. Its "
    "tentacles grab every enemy on the screen (Weakened 25% for 5 s; the front one is held 1.5 s), and its "
    "power flows into the team: for 5 s every hero deals 35% more damage (Might) and heals 15% of the damage "
    "it deals, and every other hero gets 12 energy. The price: he loses 15% of his max HP.",
    shape="screen", hold=1.5, hold_to="first", enemy=[("Weaken", "hit", 5, 0.25)], team=[("Might", 5, 0.35)],
    energy=12, extra=[(3, "every hero heals 15% of its damage for 5 s"),
                     (-price.SELF_HEAL["Other"] * 0.15, "he loses 15% HP")]),
  "Big: the screen darkens to magenta and black; a huge sigil circle opens over the enemy line and the "
  "demon's face rises in it, purple tentacles pouring out to grab every enemy; magenta sigil bolts flow from "
  "it into each hero, who glows purple; he staggers, paying.",
  P("Mirror Sigil", "Once a wave, the first enemy special that hits a hero is caught in a sigil: the hero takes "
    "half of it, and the other half goes back at the enemy.", 2.0 / WAVE * POINTS))
