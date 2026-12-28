"""The Rare and Epic heroes' ascended kits: batch A2 of docs/ASCENSION.md (Claude's design, approved by
the owner 2026-12-15: "approve all"). Each replaces the 2026-12-12 plan's asc_ult and asc_passive in kits_rare_epic.py.

The rules (ASCENSION.md, "The ascended kits"): a new, creative move from the ascended sheet wherever one
makes sense, the base move bigger only where nothing newer fits (kind "Bigger", with the reason); the next
rarity's budget (Rare 14 BP, Epic 16.5); the base passive unchanged plus one line from the ascended form.
A Rare's or Epic's scene is bigger and better than its base one, but has no world-scale layer.

Prices the model can't make are an `extra` with a note; most come from the gear's round model
(tools/gear/gear_plan.py: 8 hits taken a round in front, 1.5 enemies it hit fall a round, 3 other
ultimates a round, a once-a-wave save worth 1.6 BP). A hero Taunting takes about 1.5 hits a second.
"""

import price
from kitlib import A, P, U

TAUNT_HITS = 1.5  # hits a second on a hero that Taunts
WAVE = 1.5  # rounds a wave lasts, for once-a-wave effects
POINTS = 4.5  # passive points for 1 BP a round

# ------------------------------------------------------------------------------------------- Rare

A("Beasto", "New",
  "Beast at his most agile: Bounding Fury bounds through the line; this one turns his dodging into a "
  "weapon. He draws the enemies on, slips their hits, and rakes back every one he slips.",
  U("Alpha Instinct", "Crashes down in the middle of the line: 2x attack to every enemy in place. He Taunts "
    "for 5 s and dodges 20% of attacks for 5 s, and each attack he dodges, he rakes the attacker with a claw "
    "swipe for 1.2x attack.",
    shape="all", power=2, self=[("Taunt", 5, None)],
    extra=[(price.buff("Guard", 5, 0.3, "Tank", True), "dodge 20% for 5 s"),
           (5 * TAUNT_HITS * 0.2 * 1.2, "a claw swipe on each dodge")]),
  "He leaps and lands among the enemies: the sheet's blue ground eruption with its rocks, then the shock "
  "ring. A blue aura while he Taunts; each dodge flashes a blue claw swipe on the attacker.",
  P("Wildheart", "Each attack he dodges makes him deal 3% more damage, up to 15%, until the wave ends.", 3.5))

A("InvisibleWarrior", "New",
  "Destroyer's Spin spins and sends back a share of the damage. The ascended sheet throws its knives, so "
  "now he hurls them through the line and answers every hit he takes with a thrown knife: his Grudge "
  "without its once-a-second limit while he Taunts.",
  U("Null Vendetta", "Hurls both knives through the line twice: 1.2x attack to every enemy in place each "
    "time, and they Wither (8% of attack a second, 4 s). Then he Taunts for 5 s, and while he Taunts every "
    "hit he takes, he throws a knife back at the attacker for 50% of his attack (Grudge, with no limit).",
    shape="passes", hits=2, power=1.2, enemy=[("Wither", "hit", 4, 0.08)], self=[("Taunt", 5, None)],
    extra=[(5 * TAUNT_HITS * 0.5, "a knife back at each hit while he Taunts")]),
  "The sheet's thrown knife pairs cross the line and come back; a red X of cuts on each enemy. While he "
  "Taunts, a red knife streaks back at each attacker.",
  P("Null", "The first hit he takes each wave passes through him: it deals no damage.",
    price.SELF_HEAL["Tank"] * 0.05 / WAVE * POINTS))

A("Mpaku", "New",
  "Great Ape Spirit was dropped because the redrawn sheet had no gorilla; the ascended sheet has it, "
  "rising out of the rocks. Its roar cows the enemies and stops their specials (Seal), which no Rare does.",
  U("Roar of the Jabari", "Slams his club: 2x attack to the front enemies. The great ape spirit rises behind "
    "him and roars: every enemy in place is Weakened 20% for 4 s and Sealed for 3 s (its special stops), and "
    "he Taunts for 3 s.",
    shape="front", power=2, enemy=[("Weaken", "hit", 4, 0.2), ("Seal", "hit", 3, None)],
    self=[("Taunt", 3, None)]),
  "The club slam raises the sheet's rock ridge under the front enemies; the gorilla spirit climbs out of "
  "the rocks behind him, as tall as two of him, and roars (the shock ring). A grey seal mark over each "
  "enemy while it's Sealed.",
  P("Chest Beat", "Every 10 s he beats his chest and Taunts for 2 s.", price.TAUNT * 2 * 1.2 * POINTS))

A("Reptile", "New",
  "The ascended sheet is acid: green flames in the grass and an acid burst. A pool that eats the enemies' "
  "armor is a new shape: it hurts the ones walking in too.",
  U("Acid Mire", "Slashes the ground and acid floods the enemy line for 4 s: every enemy in it, and every one "
    "that walks in, takes 0.6x attack a second and is Armor broken 15%. He regenerates 3% of his max HP a "
    "second while it lasts (Regen).",
    shape="all", enemy=[("ArmorBreak", "hit", 4, 0.15)], self=[("Regen", 4, 0.03)],
    extra=[(3 * 0.6 * 4 * 1.1, "the acid: 0.6x a second on every enemy in it, 4 s")]),
  "His claws rake the ground (the green claw slashes) and the sheet's acid fire spreads under the whole "
  "enemy line, bubbling, with the acid burst under each enemy as it walks in.",
  P("Acid Hide", "When an enemy hits him, 15% of the time his acid hide splashes it: Armor break 10% for "
    "3 s.", 8 * 0.15 * price.enemy_effect("ArmorBreak", 1, 3, 0.1) * POINTS))

A("RinoHero", "Bigger",
  "Kept: the horn charge is who Rhino is, and his ascended sheet draws that charge stronger (the gold "
  "horn, the cracks, the gold-cracked rocks). Nothing newer fits a rhino better, so he charges through the "
  "line and back.",
  U("Rhino Charge: Ironhorn", "Charges through the line and back: 1.4x attack to every enemy in place each "
    "way, and the front one is stunned for 1.5 s. He takes 30% less damage (Guard) for 4 s.",
    shape="passes", hits=2, power=1.4, hold=1.5, hold_to="first", self=[("Guard", 4, 0.3)]),
  "The gold horn charge (the sheet's chevrons) out and back, the ground cracking gold behind him and "
  "gold-cracked rocks bursting up under each enemy.",
  P("Gold Cracks", "His Battering Ram charge also cracks its target's armor: Armor break 10% for 3 s.",
    price.enemy_effect("ArmorBreak", 1, 3, 0.1, True) / WAVE * POINTS))

A("Trunk", "New",
  "Root Snare guards himself. The Worldroot Guardian guards everyone: as Groot wraps his friends in "
  "branches, the bark covers the whole team.",
  U("Worldroot Cocoon", "Branches burst from the ground and wrap every hero in bark: a Shield of 12% of its "
    "max HP. Roots cage the front enemy (held 1.5 s) and thorns rake every enemy in place for 1.2x attack.",
    shape="all", power=1.2, hold=1.5, hold_to="first", shield=0.12),
  "The sheet's glowing tree rises behind the team, its branches curling round each hero; the root cage "
  "closes on the front enemy and thorn vines lash along the line.",
  P("Sapling", "When he falls, a sapling grows where he stood: every hero regenerates 3% of its max HP a "
    "second for 5 s.", 7.5 * 0.5 / 7 * POINTS))

A("AgentHero", "New",
  "Widow's Line swings to the back. The ascended sheet is all shock batons and a lightning ring, so she "
  "sets the whole line up for her Widow's Bite: everyone Slowed, and her next attacks are baton strikes.",
  U("Red Room Protocol", "Drives both batons into the ground: a lightning ring shocks every enemy in place for "
    "1.2x attack and Slows them 25% for 3 s. Her next 3 attacks are baton strikes (Widow's Bite: 80% more, "
    "160% more against a Slowed enemy).",
    shape="all", power=1.2, enemy=[("Slow", "hit", 3, 0.25)], extra=[(3 * 1.6, "3 baton strikes on Slowed enemies")]),
  "The sheet's lightning ring spreads from her batons under the line, crackling; her batons glow blue for "
  "the 3 strikes.",
  P("Vanish", "The first time each wave her HP drops below 40%, she slips into the shadows: she dodges every "
    "attack for 2 s.", 2 * 0.67 * 0.05 * price.SELF_HEAL["Other"] / WAVE * POINTS))

A("Akoya", "New",
  "Spear Storm stays on one enemy. Her ascended spear hums with vibranium: each thrust charges it, and "
  "the charge breaks out as the sheet's chevron shockwave through the whole line.",
  U("Vibranium Resonance", "Five spear thrusts of 1.6x attack at the front enemy (if it falls, the rest go "
    "to the next one), each breaking its armor (Armor break 20%, 5 s). Then the charged spear releases a "
    "shockwave: 1.2x attack to every enemy in place.",
    shape="hits_single", hits=5, power=1.6, enemy=[("ArmorBreak", "hit", 5, 0.2)], extra=[(3.6, "the shockwave")]),
  "Five thrusts with cyan trails, the spear glowing brighter with each; then she slams it down and the "
  "sheet's cyan chevrons roll through the line.",
  P("Loyal", "When another hero drops below 30% HP, she deals 20% more damage (Might) for 4 s (once for each "
    "hero each wave).", 0.3 * price.buff("Might", 4, 0.2, "Fighter", True) * POINTS))

A("CondorHero", "New",
  "Talon Dive rains feathers. The ascended wings whip up the sheet's green vortex: it shreds the line "
  "three times before he dives through it onto the weakest.",
  U("Talon Cyclone", "His energy wings whip up a vortex in the enemy line: three passes of 1x attack through "
    "every enemy in place. Then he dives through it onto the enemy with the least HP for 4x; if it falls, he "
    "gets 30 energy back.",
    shape="passes", hits=3, power=1, extra=[(4 * 0.95, "dive"), (2.2, "energy back on a kill")]),
  "The sheet's green vortex swirls spin up over the line, feathers flying through it; then the dive, a "
  "green arrow of wind, and the green burst.",
  P("Scavenger", "When an enemy he hit falls, he gets 2 energy.", 1.5 * 2 * price.ENERGY * POINTS))

A("CrossSkeletonHero", "New",
  "Crossbones blew himself up to take his enemies with him. Dead Man's Switch is that: a huge blast that "
  "hurts him too, which sets off his Short Fuse sooner.",
  U("Dead Man's Switch", "Slams both fists down and detonates his vest: 4.5x attack to every enemy in place, "
    "and they Burn (10% of attack a second, 5 s). The blast costs him 15% of his max HP (never below 1 HP).",
    shape="all", power=4.5, enemy=[("Burn", "hit", 5, 0.1)],
    extra=[(-price.SELF_HEAL["Other"] * 0.15, "he loses 15% HP"), (0.5, "Short Fuse sooner")]),
  "His gauntlets flare, he punches the ground and the sheet's big explosion swallows the line and him; "
  "he stands up out of the smoke, scorched.",
  P("Live Wire", "While his HP is below 50%, his attacks deal 10% more.", 0.4 * 10 * 0.55))

A("DareDemon", "New",
  "Daredevil fights best in the dark, where only he can see. Lights Out blinds every enemy on the screen "
  "(no Rare does that), then he works the line with his chained clubs.",
  U("Lights Out", "His radar pulse blacks out the enemies' sight: every enemy on the screen is Blinded 30% "
    "for 3 s. Then his chained clubs bounce along the line six times for 1.2x attack each.",
    shape="sweep", hits=6, power=1.2, enemy=[("Blind", "screen", 3, 0.3)]),
  "The sheet's red radar rings pulse out over the enemy line and it goes dark around them (only around "
  "them, no screen tint); the chained clubs bounce through, red trails in the dark.",
  P("Without Fear", "Weaken and Despair don't touch him.", 2.5))

A("StingerHero", "New",
  "Venom Tail stabs one enemy. The ascended tail sprays venom over the whole line, then its sting makes "
  "the venom in its target burst: all the Poison at once.",
  U("Venom Burst", "His tail sprays venom over the line: every enemy in place is Poisoned (2% of its max HP a "
    "second, 6 s). Then it stings the enemy with the most HP twice for 2.5x attack, Weakens it 25% for 5 s, "
    "and its Poison bursts: it takes the rest of the Poison's damage at once.",
    shape="hits_single", hits=2, power=2.5, enemy=[("Weaken", "hit", 5, 0.25)],
    extra=[(price.enemy_effect("Poison", 3, 6, 0.02), "Poison on every enemy in place"),
           (0.5, "the Poison burst, sooner")]),
  "The sheet's green venom spray arcs over the line; two tail strikes on the biggest enemy, and the venom "
  "bursts out of it (the venom ground burst).",
  P("Venom Feast", "When a Poisoned enemy falls, he heals 4% of his max HP.",
    1.2 * price.SELF_HEAL["Other"] * 0.04 * POINTS))

A("ArrowHero", "New",
  "A must: his ascended sheet has no bow, only katanas (Ronin). A sword draw so fast the cuts open a beat "
  "later.",
  U("Ghost Iaido", "Draws his katana in one flash: a gold crescent cuts every enemy in place for 2x attack, "
    "and they Wither (8% of attack a second, 4 s). A second later the cuts open: 2.5x attack more to every "
    "enemy still standing.",
    shape="all", power=2, enemy=[("Wither", "hit", 4, 0.08)], extra=[(2.5 * 3, "the cuts opening")]),
  "He stands still, hand on the hilt; a gold line flashes across the enemy line (the sheet's gold "
  "crescent), a beat of stillness, then gold X slashes burst on every enemy.",
  P("Iaido Draw", "His first attack each wave is a sword draw: double damage, and its target Withers (8% of "
    "attack a second, 4 s).", (1 + 0.32) / WAVE * POINTS))

A("CowseyeHero", "New",
  "Bullseye throws anything, and his ascended cards ricochet (the sheet's zigzag pieces). One card "
  "bounces along the line and back, harder every bounce.",
  U("Trick Shot", "A card ricochets along the line and back six times, each bounce 15% harder than the last "
    "(1.4x attack up to 2.45x); a bounce on an enemy below 30% HP deals double.",
    extra=[(sum(1.4 + 0.21 * k for k in range(6)), "6 bounces, each harder"), (1.6, "double below 30% HP")]),
  "One target card, its red zigzag trail bouncing front to back and back; it glows brighter each bounce, "
  "and the last one bursts (the sheet's target burst).",
  P("Target Lock", "His crits mark their target: Armor break 5% for 2 s.",
    2 * price.enemy_effect("ArmorBreak", 1, 2, 0.05) * POINTS))

A("GalaxyLord", "Bigger",
  "Kept: the owner kept Twin Blasters as it is (2026-12-13), and his ascended sheet draws the same "
  "blasters, more bolts and one big burst; so it's the volley with a nova shot to finish, fired from his "
  "jet boots.",
  U("Twin Blasters: Nova Outlaw", "Rockets up on his jet boots and fires six shots of 1.7x attack at the front "
    "enemy (if it falls, the rest go to the next one), then a nova shot: 1.3x attack to every enemy in place.",
    shape="hits_single", hits=6, power=1.7, extra=[(1.3 * 3, "the nova shot")]),
  "He lifts off on the sheet's jet flames, firing the cyan bolts in pairs, then the big cyan burst.",
  P("Jet Dodge", "The first enemy special aimed at him each wave misses: his jet boots carry him out of the "
    "way.", 2))

A("RedSkeleton", "New",
  "Cube Surge shoots the strongest enemy. The ascended cube builds a tesseract cage round it (the sheet's "
  "wireframe cube): held, cracked open for the team, and blasted.",
  U("Tesseract Cage", "The cube cages the enemy with the most HP: it's held for 2 s, Armor broken 25% for 4 s, "
    "and two cube beams hit it for 2x attack each. Then he gives the order: every hero deals 15% more damage "
    "(Might) for 4 s.",
    shape="hits_single", hits=2, power=2, hold=2, hold_to="first", enemy=[("ArmorBreak", "hit", 4, 0.25)],
    team=[("Might", 4, 0.15)]),
  "The sheet's wireframe tesseract closes round the enemy, its frames turning; two blue cube beams from his "
  "hand, then a red command glow over the team.",
  P("Tesseract Pulse", "Every 10 s the cube pulses and gives him 3 energy.", 3 * 1.2 * price.ENERGY * POINTS))

A("RocketVermin", "New",
  "Grenade Barrage throws at the front. The ascended launcher fires the sheet's missile swarm: it locks "
  "onto the enemies and splits among them.",
  U("Missile Swarm", "Locks on and fires nine homing missiles of 1.3x attack at random enemies, each breaking "
    "the armor of the one it hits (Armor break 15%, 4 s).",
    shape="random", hits=9, power=1.3, enemy=[("ArmorBreak", "hit", 4, 0.15)]),
  "A cyan reticle snaps onto each enemy, then the sheet's missile fan streams out of the launcher and "
  "curves in; the big blue explosion on the last one.",
  P("Locked and Loaded", "His first shot each wave is a rocket (Big Guns).", 1.05 / WAVE * POINTS))

A("ZapperHero", "New",
  "Vibro Shockwave slows the line. The ascended gauntlets set it resonating: while the enemies shake, "
  "every hit on one also shakes the ones next to it. A new effect, Resonance.",
  U("Resonance", "Sets the line vibrating: 1.5x attack to every enemy in place, Slowed 25% for 4 s. For those "
    "4 s they resonate: any hit on one of them also hits the enemies next to it for 10% of that hit.",
    shape="all", power=1.5, enemy=[("Slow", "hit", 4, 0.25)],
    extra=[(price.TEAM_RATE * 4 * 0.1 * 1.3, "Resonance: 10% of the team's hits on the neighbours, 4 s")]),
  "The sheet's gold vibro crescents roll out from both gauntlets and keep rippling over the enemies; each "
  "hit on one sends a gold ring to its neighbours.",
  P("Aftershock", "His shots deal 15% more to Slowed enemies.", 10 * 0.5 * 0.15 * POINTS))

A("NicholasFurios", "New",
  "A must: his ascended sheet is drones, target brackets and a drone strike. Still a Support: the strike "
  "marks the strongest enemy for the team and his orders give them energy.",
  U("Director's Strike", "Marks the enemy with the most HP: it takes 25% more damage from every hero for 5 s "
    "(Armor break 25%). His drones strike it three times for 1.5x attack, and every other hero gets 18 "
    "energy.",
    shape="hits_single", hits=3, power=1.5, enemy=[("ArmorBreak", "hit", 5, 0.25)], energy=18),
  "He raises a hand; the sheet's target brackets lock onto the enemy; a drone formation sweeps in over "
  "the line and strikes inside the brackets; a cyan glow on each hero.",
  P("Eyes Everywhere", "Every 15 s a drone marks the enemy with the most HP: Armor break 8% for 3 s.",
    price.enemy_effect("ArmorBreak", 1, 3, 0.08, True) * 0.8 * POINTS))

A("Wung", "New",
  "Shield of the Seraphim is the dome alone. The ascended sheet adds the sling-ring portal: it pulls the "
  "hero in the most danger out of the fight before the dome comes down.",
  U("Sling Ring Sanctuary", "A sling-ring portal opens under the hero with the least HP and pulls it out of "
    "the fight for 2 s (no enemy can attack it); it heals 20% of its max HP. Then the golden dome rises over "
    "the team: every hero takes 20% less damage (Guard) for 4 s, heals 5% of its max HP and loses its "
    "debuffs.",
    team=[("Guard", 4, 0.2)], heal=0.05,
    extra=[(price.HEAL / 4 * 0.2, "20% heal on one hero"), (2, "2 s out of the fight"), (2, "debuffs end")]),
  "The sheet's sling-ring oval opens under the hero and closes over it; it steps back out 2 s later. The "
  "golden mandala dome builds over the team, piece by piece.",
  P("Mandala", "Every 8 s a mandala ends one debuff on every hero.", 1.5 * 4 * 0.4 * 0.25 * POINTS))

# ------------------------------------------------------------------------------------------- Epic

A("BosspinHero", "New",
  "Kingpin rules by money: Price on Your Head puts a bounty on the strongest enemy. The team hits it "
  "harder, and if it falls in time, every hero is paid in energy. A new rule, a bounty.",
  U("Price on Your Head", "Slams his gold cane on the enemy with the most HP: 6x attack, and a shock ring hits "
    "every other enemy in place for 1.5x. A bounty goes on it: it takes 25% more damage (Armor break 25%) for "
    "6 s, and if it falls in those 6 s, every other hero gets 20 energy. He Taunts for 4 s.",
    shape="single", power=6, splash=1.5, enemy=[("ArmorBreak", "first", 6, 0.25)], self=[("Taunt", 4, None)],
    extra=[(20 * 3 * price.ENERGY * 0.35, "the bounty: 20 energy each if it falls (about 1 in 3)")]),
  "The cane slam and the sheet's purple-gold shock ring; a gold bounty mark (a coin) hangs over the enemy "
  "for 6 s, and bursts into gold coins over the team if it falls.",
  P("Gold Cane", "Every 6th attack is a cane strike: it Weakens its target 10% for 2 s.",
    9 / 6 * price.enemy_effect("Weaken", 1, 2, 0.1) * POINTS))

A("CullObsi", "New",
  "Chain Hammer is a swing. The ascended sheet plants the axe in lava cracks: he becomes the volcano, "
  "hardening while he holds the enemies on him, and burning everyone who hits him until it erupts.",
  U("Obsidian Eruption", "Plants his axe: lava cracks race through the line, 1x attack to every enemy in place. "
    "For 4 s he takes 35% less damage (Guard) and Taunts, and every enemy that hits him Burns (10% of attack "
    "a second, 3 s). Then the ground erupts: 2.5x attack to every enemy in place.",
    shape="all", power=1, self=[("Guard", 4, 0.35), ("Taunt", 4, None)],
    extra=[(1.2, "Burn on the enemies that hit him"), (2.5 * 3, "the eruption")]),
  "The axe goes into the ground (the sheet's planted axe and its lava cracks); a glow of lava round him "
  "while he Taunts, a flame on each attacker; then lava fissures erupt under the whole line.",
  P("Molten Hide", "Each time his hide hardens (every 8 s), lava seeps out: every enemy in place Burns (5% of "
    "attack a second, 3 s).", price.enemy_effect("Burn", 3, 3, 0.05) * 1.5 * POINTS))

A("GravelmanHero", "Bigger",
  "Kept: the sand giant is who Sandman is, and his ascended sheet draws it bigger (two giant poses); a new "
  "move would lose it. The sheet's sand hands are the addition.",
  U("Sand Giant: Dune Titan", "Grows into a giant of sand for 5 s, as Sand Giant: he takes 35% less damage "
    "(Guard), Taunts, and his attacks hit every enemy in place. As he rises, sand hands grab the front enemy: "
    "it's held for 1 s.",
    hold=1, hold_to="first", self=[("Guard", 5, 0.35), ("Taunt", 5, None)],
    extra=[(7.7, "5 s of attacks on every enemy in place")]),
  "He rises as the sheet's bigger sand giant; the two sand hands burst from the ground round the front "
  "enemy and squeeze.",
  P("Sandblast", "When a ranged enemy hits him, 20% of the time sand flies back: it's Blinded 20% for 2 s.",
    8 * 0.4 * 0.2 * price.enemy_effect("Blind", 1, 2, 0.2) * POINTS))

A("InsectMan", "New",
  "Quantum Quake grows and stomps. The ascended sheet has both his sizes, tiny and giant, and growing "
  "fists: he shrinks out of sight, then grows giant mid-punch under the strongest enemy.",
  U("Pym Punch", "Shrinks out of sight, darts to the enemy with the most HP and grows giant mid-punch: 5x "
    "attack, Armor break 20% for 4 s. He lands with a stomp: 1.2x attack to every other enemy in place, and "
    "every enemy hit is stunned for 1 s.",
    shape="single", power=5, splash=1.2, hold=1, enemy=[("ArmorBreak", "first", 4, 0.2)]),
  "The sheet's tiny pose zips across, then the giant pose rises out of it, the giant red fist uppercutting "
  "the enemy; a stomp ring on landing.",
  P("Ant Swarm", "Every 12 s his ants swarm his target: Armor break 10% for 3 s.",
    price.enemy_effect("ArmorBreak", 1, 3, 0.1, True) * 1.0 * POINTS))

A("ShieldHero", "New",
  "A must: his ascended sheet gives him the lightning hammer. He calls the lightning down, throws the "
  "hammer at the strongest enemy, and the storm charges his team's weapons: he still leads the charge.",
  U("Worthy", "Raises the hammer: lightning strikes every enemy in place for 2.3x attack, and the front one is "
    "stunned for 1 s. He throws the hammer at the enemy with the most HP for 3.5x. The lightning charges every "
    "hero: their next 2 attacks deal 40% more.",
    shape="all", power=2.3, hold=1, hold_to="first",
    extra=[(3.5, "the hammer on the enemy with the most HP"), (4 * 2 * 0.4, "every hero's next 2 attacks +40%")]),
  "He lifts the hammer; the sheet's lightning bolts fall on each enemy; the hammer flies to the biggest one "
  "and back into his hand; blue sparks run along each hero's weapon.",
  P("Lightning Call", "Every 10 s lightning strikes the enemy with the most HP: 60% of his attack.",
    0.6 * 1.2 * POINTS))

A("AmericaMaria", "Bigger",
  "Kept: punching through star portals is her power, and her ascended sheet draws those stars bigger (the "
  "giant purple stars); so it's the barrage, with a giant star crashing down to finish.",
  U("Star Portal Barrage: Paragon", "Five punches through star portals at random enemies, 2.3x attack each, "
    "then a giant star crashes down: 2x attack to every enemy in place.",
    shape="random", hits=5, power=2.3, extra=[(2 * 3, "the giant star")]),
  "The punches come out of the sheet's star portals; then the giant purple star falls onto the line and "
  "bursts into the small stars.",
  P("Star Trail", "Her first hit on each enemy (Portal Opener) also heals her 2% of her max HP.",
    2.5 * price.SELF_HEAL["Other"] * 0.02 * POINTS))

A("ColdSoldier", "New",
  "The trigger words. Iron Arm Shockwave is one punch; Winter Protocol opens with it, then his metal arm "
  "takes over: his next attacks are all Bionic Arm punches.",
  U("Winter Protocol", "Punches the front enemy for 4x attack and Freezes it for 1.5 s; the shockwave hits the "
    "enemies behind it for 1x and Slows them 25% for 3 s. Then his next 5 attacks are metal-arm punches "
    "(Bionic Arm: double damage, a crit against a Slowed or Frozen enemy).",
    shape="single", power=4, splash=1, hold=1.5, hold_to="first", enemy=[("Slow", "others", 3, 0.25)],
    extra=[(4.5, "5 metal-arm punches")]),
  "The sheet's metal-fist punch with its red trail, the ground punch's red-and-silver shockwave; a red "
  "glow stays on the arm for the 5 punches.",
  P("Cryo", "Freeze and Slow don't touch him.", 2.5))

A("CorveGlavius", "New",
  "Corvus Glaive can't die while his glaive stands. The ascended sheet rains glaives (the falling glaive "
  "pieces); then the glaive keeps him alive and feeds him.",
  U("Immortal Zeal", "Glaives rain through the line twice: 1.8x attack to every enemy in place each time, and "
    "they Wither (8% of attack a second, 4 s). For 4 s he can't drop below 1 HP (Undying) and heals 25% of the "
    "damage his attacks deal.",
    shape="passes", hits=2, power=1.8, enemy=[("Wither", "hit", 4, 0.08)], self=[("Undying", 4, None)],
    extra=[(1.0, "25% lifesteal for 4 s")]),
  "The sheet's purple glaives fall point-first along the line, twice; the glaive in his hand glows purple "
  "while he's Undying.",
  P("Eternal Zeal", "When he changes target, his Zeal drops to half instead of starting over.", 3.3))

A("DeathMonger", "New",
  "Blade Volley throws blades at random. Grim Harvester sows first and reaps second: spears make the enemies "
  "Wither, then a gold crescent reaps the line, double on every Withering enemy.",
  U("Harvest Moon", "Four spears at random enemies, 1.5x attack each, and they Wither (8% of attack a second, "
    "4 s). Then a gold crescent reaps every enemy in place for 2x attack, double against a Withering enemy.",
    shape="random", hits=4, power=1.5, enemy=[("Wither", "hit", 4, 0.08)],
    extra=[(2 * 3 * 1.7, "the crescent, double on most of them")]),
  "The sheet's gold spears fly in, then the big gold crescent sweeps the line; Withering enemies flash dark "
  "as it passes.",
  P("Kill Scars", "Each enemy he finishes gives him a scar: 1% more damage for the battle, up to 5%.", 2.5))

A("Deathpool", "Bigger",
  "Kept: the cyclone with its heal and Undying is exactly Deadpool, and his ascended sheet adds his pistols, "
  "so the guns open the cyclone.",
  U("Katana Cyclone: Maximum Mayhem", "Guns blazing: six bullets at random enemies, 1.2x attack each. Then he "
    "spins through every enemy in place for 1.5x, heals 25% of his max HP and can't drop below 1 HP (Undying) "
    "for 3 s.",
    shape="random", hits=6, power=1.2, self_heal=0.25, self=[("Undying", 3, None)],
    extra=[(1.5 * 3, "the cyclone")]),
  "Both pistols from the sheet, muzzle flashes and the bullet volley, then the katana cyclone and the red "
  "slashes.",
  P("Back for More", "Each time he gets back up, he deals 25% more damage for 6 s.",
    0.2 * price.buff("Might", 6, 0.25, "Fighter", True) * POINTS))

A("JobMasterHero", "New",
  "Taskmaster copies what he sees. Grand Mimic copies the last ultimate another hero used, as his own: the "
  "most creative move in the batch, and the biggest engine part.",
  U("Mimic", "Copies the last ultimate another hero used this battle, from his own place: its damage and its "
    "effects on the enemies, rescaled so it's worth an Epic's ascended budget (16.5 BP); not its heals or "
    "buffs. With nothing to copy yet, he uses Copycat Combo.",
    extra=[(16.5, "a copy, rescaled to his budget")]),
  "His own sword and shield do the copied move's work, trailing the copied hero's color; a mirror flash "
  "first, with the copied hero's face in it.",
  P("Mirror Guard", "Every 8th hit he takes, his shield blocks half of it and he strikes back for 100% of his "
    "attack.", (0.025 * price.SELF_HEAL["Other"] + 1) * POINTS))

A("MisterPositiveHero", "New",
  "Duality Eclipse is both of him: the black strikes hurt and bring Despair, the white ones heal the team. "
  "Strikes that take turns are new.",
  U("Yin and Yang", "Six strikes along the line, black and white in turn: the black ones (1st, 3rd, 5th) deal "
    "2.3x attack and Despair 20% for 3 s; the white ones deal 0.5x and heal the hero with the least HP 6% of "
    "its max HP.",
    extra=[(3 * 2.3 + 3 * 0.5, "3 black strikes and 3 white"),
           (price.enemy_effect("Despair", 3, 3, 0.2), "Despair on each"),
           (3 * price.HEAL / 4 * 0.06, "3 heals of 6%")]),
  "The sheet's black and white darkforce crescents in turn along the line, the dark spikes rising under the "
  "black ones; the white ones fly back to the hurt hero.",
  P("Eclipse", "When an enemy in Despair falls, the light side heals the hero with the least HP 5% of its max "
    "HP.", 1 * price.HEAL / 4 * 0.05 * POINTS))

A("ProximaNight", "New",
  "Starlight Spears runs the line. The ascended sheet draws spears converging on one point: they hunt the "
  "weakest, as she does, then burst.",
  U("Converging Spears", "Four starlight spears converge on the enemy with the least HP, 2.8x attack each "
    "(double on it below 30% HP), staying on it until it falls. Then they burst: 1.5x attack to every enemy in "
    "place.",
    shape="hits_single", hits=4, power=2.8, extra=[(1.6, "double below 30% HP"), (1.5 * 2.5, "the burst")]),
  "The sheet's three-spear volleys fly in from three sides and meet on the enemy; the big burst with the "
  "spears converging.",
  P("Midnight Hunt", "When an enemy she hit falls, her next attack deals 50% more.", 1.5 * 0.5 * POINTS))

A("SpeedySilver", "New",
  "Mach Blitz runs the line. Quicksilver at his fastest stops the world: everyone frozen in the moment "
  "while he lands hit after hit.",
  U("Frozen Moment", "He moves so fast the world stops: every enemy on the screen is held for 1 s. In it he "
    "lands eight hits along the line, 1x attack each, then attacks 30% faster (Haste) for 3 s.",
    shape="sweep", hits=8, power=1, enemy=[("Stun", "screen", 1, None)], self=[("Haste", 3, 0.3)]),
  "The enemies freeze mid-step (speed lines stop around them); his blue streaks zip between them, an X slash "
  "on each, and they all move again at once.",
  P("Afterimage", "Every 10 s he leaves an afterimage: the next enemy attack on him hits it instead.",
    1.2 * 0.05 * price.SELF_HEAL["Other"] * POINTS))

A("BattleMachine", "Bigger",
  "Kept: the owner kept Full Arsenal as it is (2026-12-13), and his ascended sheet draws the same guns, "
  "more missiles and a big reticle; so the sweeps end with a missile salvo on the strongest enemy.",
  U("Full Arsenal: Warforge", "Bullets and missiles sweep the line three times: 1.1x attack to every enemy in "
    "place each time, Armor break 15% for 4 s. Then a missile salvo on the enemy with the most HP: 3x.",
    shape="passes", hits=3, power=1.1, enemy=[("ArmorBreak", "hit", 4, 0.15)], extra=[(3, "the salvo")]),
  "The sweeps as now, then the sheet's big red reticle on the biggest enemy and the missile volley into it.",
  P("Covering Fire", "When another hero uses its ultimate, he fires a missile at the enemy with the most HP: "
    "25% of his attack.", 3 * 0.25 * POINTS))

A("Gamble", "New",
  "Gambit goes all in. The hand he draws decides how big the blast is, from a high card to a royal flush: a "
  "new rule, and his sheet has the whole hand.",
  U("All In", "Throws five charged cards at random enemies (1x attack each) and they show his hand. Then the "
    "hand blows on every enemy in place: high card 2.5x, a pair 3.5x, two pair 4x, three of a kind 5x, a flush "
    "6.5x, a full house 8x, a royal flush 12x (odds 30, 35, 18, 10, 5, 1.5 and 0.5%).",
    shape="random", hits=5, power=1,
    extra=[(3 * (0.3 * 2.5 + 0.35 * 3.5 + 0.18 * 4 + 0.1 * 5 + 0.05 * 6.5 + 0.015 * 8 + 0.005 * 12),
            "the hand's blast (3.7x on average)")]),
  "The sheet's fan of five cards opens over the line, showing the hand, its name in big letters; then the "
  "big card explosion, bigger the better the hand.",
  P("Card Trick", "When an enemy he hit falls, its charge bursts: 30% of his attack to the enemies near it.",
    1.5 * 0.3 * 1.5 * POINTS))

A("WingedHero", "New",
  "A must: his ascended sheet joins Cap's shield to the wings. He dives out of the sky shield first, and "
  "keeps it up as he climbs back.",
  U("Shield Dive", "Dives out of the sky shield first onto the front enemy: 6.5x attack, stunned for 1 s. His "
    "wings beat a gust through the enemies behind it: 3x attack, Slowed 25% for 3 s. He climbs back with "
    "the shield up: 25% less damage (Guard) for 4 s.",
    shape="single", power=6.5, splash=3, hold=1, hold_to="first", enemy=[("Slow", "others", 3, 0.25)],
    self=[("Guard", 4, 0.25)]),
  "He climbs out of the screen and drops on the front enemy behind the sheet's star shield; the wing gust "
  "(the cyan feather blades) sweeps the line; the shield ricochets back up with him.",
  P("Sky Cover", "The hero with the least HP takes 5% less damage while he stands.",
    price.TEAM["Guard"] / 4 * 0.05 * 12 * POINTS))

A("EmpathyAlien", "New",
  "Mantis puts people to sleep. Empathic Bloom only heals; Eden Lullaby sends the whole line to sleep while "
  "the team heals.",
  U("Eden Lullaby", "Her calm spreads: every enemy in place falls asleep for 1.5 s (a hold: a boss's special "
    "is pushed back instead). Every hero heals 10% of its max HP and regenerates 2% a second for 3 s.",
    shape="all", hold=1.5, heal=0.1, team=[("Regen", 3, 0.02)]),
  "Green waves roll out from her antennae; the sheet's green bloom domes open over the team, and sleep "
  "rings circle each enemy's head.",
  P("Gentle Waking", "The enemy Soothe lulls to sleep wakes up Weakened 10% for 3 s.",
    1.2 * price.enemy_effect("Weaken", 1, 3, 0.1) * POINTS))

A("EnigmaHero", "New",
  "Mysterio builds illusions. Inside his dome the enemies can't tell friend from foe: their misses hit each "
  "other. A new effect, Confuse.",
  U("Illusion Dome", "A green illusion dome closes over the enemy line for 4 s: every enemy in it misses 30% of "
    "its attacks, and each miss hits the enemy beside it instead (Confuse). Four drones beam random enemies "
    "for 1.5x attack.",
    shape="random", hits=4, power=1.5,
    extra=[(price.enemy_effect("Blind", 3, 4, 0.3) * 1.3, "Confuse 30% for 4 s (Blind, and the misses hit)")]),
  "The sheet's green wireframe dome drops over the enemies, smoke orbs drifting inside; the drones (the "
  "sheet's drone formation) beam in through it.",
  P("Smoke Screen", "The first time each wave a hero drops below 30% HP, smoke hides it: it dodges 40% of "
    "attacks for 3 s.", 0.4 * price.TEAM["Guard"] / 4 * 0.6 * 3 * POINTS))

A("Shukri", "New",
  "A must: her ascended sheet is the panther suit and the panther spirit. Still a team move: the spirit runs "
  "the enemy line, and its roar charges the team.",
  U("Spirit of Bast", "The panther spirit leaps from her and runs through the enemy line: 1.5x attack to every "
    "enemy in place. Its roar charges the team: every hero deals 20% more damage (Might) for 5 s, and every "
    "other hero gets 17 energy.",
    shape="all", power=1.5, team=[("Might", 5, 0.2)], energy=17),
  "The sheet's purple panther head grows into the full spirit and springs along the line, claws flashing; it "
  "turns and roars (the purple ring burst) over the team.",
  P("Bast's Blessing", "Once a battle, when a hero would fall, the panther spirit saves it: it stays up with "
    "20% of its max HP.", (1.6 / 5 + price.HEAL / 4 * 0.2 / 7) * POINTS))
