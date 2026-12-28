"""The Rare and Epic heroes' kits (docs/KIT_PLAN.md). See kits.py.

Their ascended kits here (the last two parts of each H) are the 2026-12-12 plan: the base move bigger and
one number raised. The 2026-12-15 design in ascended_rare_epic.py (docs/ASCENSION.md, A2) replaces them;
they stay as the record, and as where its "Bigger" kits started."""

import price
from kitlib import H, P, U

# ------------------------------------------------------------------------------------------- Rare

H("Beasto", "Bruiser", "Retune",
  "Bounding from enemy to enemy is still right for Beast (Beasto), but it was a Fighter's move (damage, and Might "
  "on himself) and he's a Tank now: less damage, and he draws the enemies onto himself.",
  U("Bounding Fury", "Bounds from enemy to enemy: 2.5x attack to every enemy in place. Then he Taunts for 4 s and, "
    "agile as ever, dodges 20% of attacks for 4 s.",
    shape="all", power=2.5, self=[("Taunt", 4, None)],
    extra=[(price.buff("Guard", 4, 0.3, "Tank", True), "dodge 20% for 4 s (worth Guard 30% on a Tank)")]),
  "Kept: the bounding scene he has now.",
  P("Bounce Back", "The first time each wave his HP drops below 50%, he springs back: he heals 15% of his max HP "
    "and dodges 25% of attacks for 3 s.", 11.6),
  U("Bounding Fury: Unleashed", "As Bounding Fury, and he heals 3% of his max HP for each enemy he hits.",
    shape="all", power=2.5, self=[("Taunt", 4, None)], self_heal=0.09,
    extra=[(price.buff("Guard", 4, 0.3, "Tank", True), "dodge 20% for 4 s (worth Guard 30% on a Tank)")]),
  P("Bounce Back, ascended", "He heals 25% instead of 15%.", 16))

H("InvisibleWarrior", "Bruiser", "Replace",
  "Unseen Frenzy (five hits on one enemy, and Blind) is a Fighter's move and cost 1.6 times a Rare's budget; he's "
  "a Tank now. Thrown away for a spin with both knives that holds the enemies' attention.",
  U("Destroyer's Spin", "Spins through the enemies with both knives: 2.5x attack to every enemy in place, and they "
    "Wither (8% of attack a second, 4 s). Then he Taunts for 5 s and sends 30% of the damage he takes back at the "
    "attacker (Reflect) for 5 s.",
    shape="all", power=2.5, enemy=[("Wither", "hit", 4, 0.08)], self=[("Taunt", 5, None), ("Reflect", 5, 0.3)]),
  "New: the redrawn sheet's knives and spin pose; an X of knife cuts on each enemy.",
  P("Grudge", "When an enemy hits him, he hits back for 30% of his attack (at most once a second).", 13),
  U("Destroyer's Spin: Twin Blades", "Two spins of 1.5x attack each through every enemy in place, with the same "
    "Wither, Taunt and Reflect.",
    shape="passes", hits=2, power=1.5, enemy=[("Wither", "hit", 4, 0.08)],
    self=[("Taunt", 5, None), ("Reflect", 5, 0.3)]),
  P("Grudge, ascended", "His hit-backs also make the attacker Wither (8% of attack a second, 4 s).", 17))

H("Mpaku", "Standard", "Replace",
  "Great Ape Spirit needs the gorilla, which the redrawn sheet doesn't have, and cost 1.7 times a Rare's budget. "
  "Replaced with a club slam that fits his new sheet and a Tank.",
  U("Great Ape Slam", "Leaps and slams his club: 2x attack to the front enemies, they deal 20% less damage "
    "(Weaken) for 4 s, and he Taunts for 3 s.",
    shape="front", power=2, enemy=[("Weaken", "hit", 4, 0.2)], self=[("Taunt", 3, None)]),
  "New: the club and slam poses of the redrawn sheet; a crack in the ground under the front enemies.",
  P("Gorilla Grip", "When an enemy hits him, 15% of the time he grabs it: it's Stunned for 1 s (on a boss, its "
    "special is pushed back).", 10.8),
  U("Great Ape Slam: Chieftain", "2.5x attack to the front enemies, Weaken 25% for 4 s, and he Taunts for 4 s.",
    shape="front", power=2.5, enemy=[("Weaken", "hit", 4, 0.25)], self=[("Taunt", 4, None)]),
  P("Gorilla Grip, ascended", "20% of the time.", 14.4))

H("Reptile", "Standard", "New",
  "New hero (stand-in: Hold the Line). The Lizard: claws, a tail and limbs that grow back, so a Tank that lasts by "
  "healing himself.",
  U("Tail Sweep", "His tail sweeps the front enemies: 2x attack, and they're Slowed 25% for 3 s. He regenerates "
    "3% of his max HP a second (Regen) for 4 s.",
    shape="front", power=2, enemy=[("Slow", "hit", 3, 0.25)], self=[("Regen", 4, 0.03)]),
  "New: the tail and claw pieces of his sheet; a tail arc through the front enemies.",
  P("Regrowth", "While his HP is below 50%, he regenerates 3% of his max HP a second.", 12.2),
  U("Tail and Claw", "As Tail Sweep, and his claws make every enemy hit Wither (8% of attack a second, 4 s); the "
    "Regen lasts 5 s.",
    shape="front", power=2, enemy=[("Slow", "hit", 3, 0.25), ("Wither", "hit", 4, 0.08)],
    self=[("Regen", 5, 0.03)]),
  P("Regrowth, ascended", "It starts below 60% HP.", 16.2))

H("RinoHero", "Wall", "New",
  "New hero (stand-in: Hold the Line). Rhino: armor and a charge, so both his ultimate and his passive are charges "
  "that stun.",
  U("Rhino Charge", "Charges through the line: 2.5x attack to every enemy in place, and the front one is stunned "
    "for 1.5 s. He takes 30% less damage (Guard) for 3 s.",
    shape="all", power=2.5, hold=1.5, hold_to="first", self=[("Guard", 3, 0.3)]),
  "New: his sheet's charge pose, horn first, dust behind him.",
  P("Battering Ram", "His first attack in each wave is a charge: double damage, and it stuns its target for "
    "1.5 s.", 12.9),
  U("Rhino Stampede", "2x attack to every enemy in place, each stunned for 1 s, and Guard 30% for 3 s.",
    shape="all", power=2, hold=1, self=[("Guard", 3, 0.3)]),
  P("Battering Ram, ascended", "The charge deals triple damage.", 16.1))

H("Trunk", "Wall", "Retune",
  "Rooting the front enemies is right for a Tank, but holding them 2.5 s with 3x damage was twice a Rare's budget. "
  "A shorter hold, less damage, and bark, which is how Trunk protects.",
  U("Root Snare", "Roots burst up under the front enemies: 1.5x attack, and they're held for 1 s. Bark covers "
    "him: a Shield of 15% of his max HP.",
    shape="front", power=1.5, hold=1, self=[("Shield", None, 0.15)]),
  "Kept, with the redrawn sheet's roots and root cage.",
  P("Bark Shield", "When another hero drops below 30% HP, Trunk wraps it in bark: a Shield of 15% of that hero's "
    "max HP (once per hero each wave).", 10.8),
  U("Root Cage", "As Root Snare, and the hero with the least HP gets a bark Shield of 15% of its max HP too.",
    shape="front", power=1.5, hold=1, self=[("Shield", None, 0.15)], extra=[(2.25, "ally shield")]),
  P("Bark Shield, ascended", "The bark Shield is 20%.", 14.5))

H("AgentHero", "Duelist", "Retune",
  "Shock Chain fits Black Widow (Agent Hero), but a 1.5 s stun on every enemy plus 2.5x was 1.4 times a Rare's "
  "budget.",
  U("Widow's Line", "Swings on her grapple line to the enemy at the back: 5x attack, and it's stunned for 1.5 s; "
    "her batons shock every enemy in place on the way for 1.5x.",
    shape="all", power=1.5, hold=1.5, hold_to="first", extra=[(5, "grapple strike on the back enemy")]),
  "New: her grapple line from the sheet, a swing over the line to the back, and the baton sparks.",
  P("Widow's Bite", "Every 4th attack is a shock baton strike: 80% more damage, 160% more against a Stunned, "
    "Frozen or Slowed enemy.", 13),
  U("Widow's Line: Red Room", "5.5x to the back enemy, stunned for 1.8 s; the batons deal 1.8x.",
    shape="all", power=1.8, hold=1.8, hold_to="first", extra=[(5.5, "grapple strike on the back enemy")]),
  P("Widow's Bite, ascended", "Baton strikes deal 100% more, 200% more against a Stunned, Frozen or Slowed "
    "enemy.", 16.25))

H("Akoya", "Standard", "Retune",
  "Six spear thrusts that break armor are right for her, but cost 1.4 times a Rare's budget. Lighter thrusts.",
  U("Spear Storm", "Six spear thrusts of 1.6x attack at the front enemy (if it falls, the rest go to the next "
    "one); each breaks its armor: Armor break 20% for 5 s.",
    shape="hits_single", hits=6, power=1.6, enemy=[("ArmorBreak", "hit", 5, 0.2)]),
  "Kept, with the redrawn sheet's spear.",
  P("Spear Through", "Every 4th thrust pierces: its target and the enemy behind it each take 100%.", 13.5),
  U("Spear Storm: Dora Milaje", "Seven thrusts of 1.6x, Armor break 25% for 5 s.",
    shape="hits_single", hits=7, power=1.6, enemy=[("ArmorBreak", "hit", 5, 0.25)]),
  P("Spear Through, ascended", "The piercing thrust deals 120% to each.", 16.2))

H("CondorHero", "Assassin", "New",
  "New hero (stand-in: Finishing Blow). A winged hunter: he circles, then dives on the weakest enemy.",
  U("Talon Dive", "Razor feathers rain on every enemy in place (1x attack each), then he dives onto the enemy with "
    "the least HP for 7x. If it falls, he gets 30 energy back.",
    shape="all", power=1, extra=[(7 * 0.95, "dive"), (2.2, "energy back on a kill")]),
  "New: his sheet's mech wings, feathers and dive pose.",
  P("Circling", "Every 6 s he swoops on the enemy with the least HP for 150% of his attack.", 13.5),
  U("Talon Dive: Apex", "Feathers of 1.5x each, a dive of 8x, and 30 energy back if it kills.",
    shape="all", power=1.5, extra=[(8 * 0.95, "dive"), (2.2, "energy back on a kill")]),
  P("Circling, ascended", "Every 5 s.", 16.2))

H("CrossSkeletonHero", "Brawler", "New",
  "New hero (stand-in: Finishing Blow). Crossbones: explosive punches and a short temper.",
  U("Detonator Punch", "Punches a charge onto the front enemy: 4x attack. 2 s later it blows: 2.5x attack to every "
    "enemy in place (it blows even if that enemy has fallen).",
    shape="all", power=2.5, extra=[(4, "the punch")]),
  "New: his sheet's explosive punch; a blinking charge on the enemy, then a blast cloud along the line.",
  P("Short Fuse", "The first time each wave his HP drops below 50%, he blows up: 150% of his attack to every "
    "enemy in place, and Might 30% for 5 s.", 13.7),
  U("Detonator Punch: Payload", "A 5x punch, and the blast deals 3x.",
    shape="all", power=3, extra=[(5, "the punch")]),
  P("Short Fuse, ascended", "The blast deals 200%.", 16.6))

H("DareDemon", "Duelist", "Retune",
  "The billy club bouncing along the line is right, but Blind on every enemy it touched (50% for 4 s) made it "
  "twice a Rare's budget.",
  U("Billy Club Ricochet", "Six bounces of 1.3x attack along the line, front to back and back again; each enemy "
    "hit is Blinded 25% for 3 s.",
    shape="sweep", hits=6, power=1.3, enemy=[("Blind", "hit", 3, 0.25)]),
  "Kept.",
  P("Radar Sense", "He can't be Blinded, and he deals 40% more damage to Blinded enemies.", 12),
  U("Billy Club Ricochet: Without Fear", "Seven bounces of 1.3x, Blind 30% for 3 s.",
    shape="sweep", hits=7, power=1.3, enemy=[("Blind", "hit", 3, 0.3)]),
  P("Radar Sense, ascended", "60% more damage to Blinded enemies.", 17))

H("StingerHero", "Standard", "New",
  "New hero (stand-in: Finishing Blow). Scorpion: a venom tail, so Poison.",
  U("Venom Tail", "The tail stabs the enemy with the most HP three times for 2.5x attack each, Poisons it (2% of "
    "its max HP a second, 6 s) and Weakens it 25% for 5 s.",
    shape="hits_single", hits=3, power=2.5, enemy=[("Poison", "hit", 6, 0.02), ("Weaken", "hit", 5, 0.25)]),
  "New: his sheet's tail and venom pieces.",
  P("Neurotoxin", "His attacks Poison their target (1.5% of its max HP a second, 3 s).", 12.2),
  U("Venom Tail: Spreading Venom", "As Venom Tail, and the Poison spreads to every other enemy in place.",
    shape="hits_single", hits=3, power=2.5, enemy=[("Poison", "hit", 6, 0.02), ("Weaken", "hit", 5, 0.25)],
    extra=[(3.6, "poison on the others")]),
  P("Neurotoxin, ascended", "2% of max HP a second.", 16.2))

H("ArrowHero", "Standard", "Retune",
  "The explosive arrow is right for Hawkeye (Arrow Hero); it was a little under a Rare's budget. More splash and a "
  "hotter Burn.",
  U("Explosive Arrow", "An arrow bursts on the front enemy: 6x attack, 2x to every enemy behind it, and they all "
    "Burn (10% of attack a second, 5 s).",
    shape="single", power=6, splash=2, enemy=[("Burn", "hit", 5, 0.1)]),
  "Kept as it is (the owner's review, 2026-12-13: good already).",
  P("Trick Arrows", "Every 5th shot is an explosive arrow: 60% more damage to its target, and 30% of his attack to "
    "every other enemy in place.", 10.8),
  U("Explosive Volley", "7x to the front enemy, 2.5x to every enemy behind it, Burn 10% for 5 s.",
    shape="single", power=7, splash=2.5, enemy=[("Burn", "hit", 5, 0.1)]),
  P("Trick Arrows, ascended", "Every 4th shot.", 13.5))

H("CowseyeHero", "Sniper", "New",
  "New hero (stand-in: Barrage). Bullseye: he never misses, and he finishes what's hurt.",
  U("Bullseye", "Five knives of 2.3x attack, each at the enemy with the least HP at that moment; a knife at an "
    "enemy below 30% HP deals double.",
    shape="hits_least", hits=5, power=2.3, extra=[(1.6, "double below 30% HP")]),
  "Kept (the owner's review, 2026-12-13: good already): the stand-in Barrage's falling knives, now on the enemy with the least HP.",
  P("Ricochet Shot", "+2% crit chance, and each crit bounces to another enemy for 100% of his attack.", 13),
  U("Bullseye: Never Miss", "Six knives.",
    shape="hits_least", hits=6, power=2.3, extra=[(1.6, "double below 30% HP")]),
  P("Ricochet Shot, ascended", "The bounce deals 130%.", 16))

H("GalaxyLord", "Gunner", "Retune",
  "Twin Blasters fits Star-Lord (Galaxy Lord); one more shot brings it to a Rare's budget.",
  U("Twin Blasters", "Seven blaster shots of 1.7x attack at the front enemy (if it falls, the rest go to the next "
    "one).",
    shape="hits_single", hits=7, power=1.7),
  "Kept as it is (the owner's review, 2026-12-13: good already).",
  P("Awesome Mix", "At the start of each wave, every hero attacks 15% faster (Haste) for 3 s.", 13.5),
  U("Twin Blasters: Legendary Outlaw", "Eight shots of 1.7x.", shape="hits_single", hits=8, power=1.7),
  P("Awesome Mix, ascended", "And he gets 8 energy at the start of each wave.", 16.6))

H("RedSkeleton", "Standard", "Retune",
  "The cube's beams on the weakest enemies fit Red Skull (Red Skeleton); a little over budget.",
  U("Cube Surge", "Three tesseract beams of 2x attack at the enemy with the most HP, and he gives the order: every "
    "hero deals 20% more damage (Might) for 4 s.",
    shape="hits_single", hits=3, power=2, team=[("Might", 4, 0.2)]),
  "Changed (the owner's review, 2026-12-13): he doesn't throw the cube any more; the beams shoot from his gun into the strongest enemy. "
  "A red command glow over the team.",
  P("Cube Hunger", "Every enemy he finishes gives him 20 energy, and he deals 15% more damage to enemies below 50% "
    "HP.", 12.9),
  U("Cube Surge: Cosmic Cube", "Four beams.", shape="hits_single", hits=4, power=2, team=[("Might", 4, 0.2)]),
  P("Cube Hunger, ascended", "25 energy a kill, and 20% more damage below 50% HP.", 16.5))

H("RocketVermin", "Gunner", "Retune",
  "Grenades on the front enemies fit Rocket; it was under budget, so they break armor now.",
  U("Grenade Barrage", "Grenades on the front enemies: 3x attack, Armor break 15% for 4 s.",
    shape="front", power=3, enemy=[("ArmorBreak", "hit", 4, 0.15)]),
  "Changed (the owner's review, 2026-12-13): the grenades scatter from the launcher at once, one to each enemy, instead of one cluster "
  "round that splits over the line.",
  P("Big Guns", "Every 4th shot is a rocket: 35% of his attack to every enemy in place.", 11.8),
  U("Grenade Barrage: Heavy Payload", "3.5x attack, Armor break 15% for 4 s.",
    shape="front", power=3.5, enemy=[("ArmorBreak", "hit", 4, 0.15)]),
  P("Big Guns, ascended", "The rocket deals 45%.", 15.2))

H("ZapperHero", "Standard", "New",
  "New hero (stand-in: Barrage). Shocker: vibro-blasts that shake the whole line.",
  U("Vibro Shockwave", "A shockwave rolls through the line: 2x attack to every enemy in place, Slow 30% for 3 s.",
    shape="all", power=2, enemy=[("Slow", "hit", 3, 0.3)]),
  "New (the owner's review, 2026-12-13: needs a look of its own): his sheet's vibro waves and ground rings.",
  P("Vibro Gauntlets", "Each shot also shakes the enemy behind its target: 25% of his attack.", 11),
  U("Vibro Shockwave: Aftershock", "2.3x to every enemy in place, Slow 30% for 3 s, and the front one is stunned "
    "for 0.5 s.",
    shape="all", power=2.3, enemy=[("Slow", "hit", 3, 0.3)], hold=0.5, hold_to="first"),
  P("Vibro Gauntlets, ascended", "35%.", 15.4))

H("NicholasFurios", "Standard", "Retune",
  "Orders that speed the team up are right for Nick Fury (Nicholas Furios), but +50% attack speed for 6 s and 15 "
  "energy was nearly three times a Rare's budget: the strongest ultimate in the game for its rarity.",
  U("Field Orders", "Every hero attacks 30% faster (Haste) for 4 s, and every other hero gets 16 energy.",
    team=[("Haste", 4, 0.3)], energy=16),
  "Kept.",
  P("Marked Target", "His shots mark their target: it takes 8% more damage from every hero for 3 s (Armor break "
    "8%). At the start of a battle every hero has 10 energy.", 16.2),
  U("Field Orders: Director", "Haste 20% for 5 s, and 12 energy to every other hero.",
    team=[("Haste", 5, 0.2)], energy=12),
  P("Marked Target, ascended", "The mark is 10%.", 19.7))

H("Wung", "Standard", "New",
  "New hero (stand-in: Guardian Field). Wong: a golden dome, sling-ring portals and healing sparkles.",
  U("Shield of the Seraphim", "A golden dome over the team: every hero takes 20% less damage (Guard) for 4 s, heals "
    "10% of its max HP, and loses its debuffs.",
    team=[("Guard", 4, 0.2)], heal=0.1, extra=[(2, "debuffs end")]),
  "New: his sheet's golden dome and heal sparkles.",
  P("Ward of Kamar-Taj", "Every 5 s, the hero with the least HP regenerates 2% of its max HP a second for 3 s.",
    16.2),
  U("Shield of the Seraphim: Sorcerer's Dome", "Guard 25% for 5 s, heal 10%, debuffs end.",
    team=[("Guard", 5, 0.25)], heal=0.1, extra=[(2, "debuffs end")]),
  P("Ward of Kamar-Taj, ascended", "The ward also ends one debuff on that hero.", 19))

# ------------------------------------------------------------------------------------------- Epic

H("BosspinHero", "Wall", "New",
  "New hero (stand-in: Hold the Line). Kingpin: a heavyweight who shrugs off hits and crushes the front.",
  U("Kingpin's Crush", "Grabs the front enemy and hurls it through the line: 6x attack to it, and it lands Stunned "
    "for 1.5 s (on a boss, its special is pushed back); every enemy behind it takes 2.5x. He Taunts for 4 s.",
    shape="single", power=6, splash=2.5, hold=1.5, hold_to="first", self=[("Taunt", 4, None)]),
  "New: his sheet's brawler grab; the thrown enemy tumbles through the line and lands dazed.",
  P("Heavyweight", "Every 5th hit he takes deals half damage.", 16.7),
  U("Kingpin's Crush: Kingpin of Crime", "5x to the thrown enemy, Stunned for 2 s; 3x to the ones behind it.",
    shape="single", power=5, splash=3, hold=2, hold_to="first", self=[("Taunt", 4, None)]),
  P("Heavyweight, ascended", "While he Taunts, every 4th hit is halved instead.", 18))

H("CullObsi", "Bruiser", "New",
  "New hero (stand-in: Hold the Line). Cull Obsidian: a chain hammer and a hide like rock.",
  U("Chain Hammer", "Swings the hammer on its chain through the line: 2.5x attack to every enemy in place, the "
    "front one stunned for 1.5 s, and every one hit Armor broken 15% for 4 s.",
    shape="all", power=2.5, hold=1.5, hold_to="first", enemy=[("ArmorBreak", "hit", 4, 0.15)]),
  "New: his sheet's chain hammer and slam.",
  P("Obsidian Hide", "Every 8 s his hide hardens: he takes 25% less damage (Guard) for 3 s.", 14.6),
  U("Chain Hammer: Black Order", "3x attack, with the same stun and Armor break.",
    shape="all", power=3, hold=1.5, hold_to="first", enemy=[("ArmorBreak", "hit", 4, 0.15)]),
  P("Obsidian Hide, ascended", "Guard 30%.", 17.5))

H("GravelmanHero", "Standard", "New",
  "New hero (stand-in: Hold the Line). Sandman: shots pass through sand, and he can grow into a giant.",
  U("Sand Giant", "Grows into a giant of sand for 5 s: he takes 35% less damage (Guard), Taunts, and his attacks "
    "hit every enemy in place.",
    self=[("Guard", 5, 0.35), ("Taunt", 5, None)], extra=[(7.7, "5 s of attacks on every enemy in place")]),
  "New: his sheet's giant sand form and sand fists; he grows for the 5 s.",
  P("Sand Body", "Shots pass through him: he takes 25% less damage from ranged enemies.", 16.7),
  U("Sand Giant: Sandstorm", "The same, for 6 s.",
    self=[("Guard", 6, 0.35), ("Taunt", 6, None)], extra=[(9.2, "6 s of attacks on every enemy in place")]),
  P("Sand Body, ascended", "30% less damage from ranged enemies.", 20))

H("InsectMan", "Bruiser", "Retune",
  "Growing giant and stomping fits Ant-Man (Insect Man), but it dealt no damage and its 2.5 s stun on the whole "
  "screen was over budget; and bosses can't be held now.",
  U("Quantum Quake", "Grows giant and stomps: 1.5x attack to every enemy on the screen, each stunned for 1.5 s.",
    shape="screen", power=1.5, hold=1.5, hold_to="screen"),
  "Kept.",
  P("Shrink", "While his HP is below 50%, he shrinks: he dodges 20% of attacks.", 15),
  U("Quantum Quake: Giant-Size", "1.8x attack, with the same stun.",
    shape="screen", power=1.8, hold=1.5, hold_to="screen"),
  P("Shrink, ascended", "He dodges 25%.", 18.75))

H("ShieldHero", "Standard", "Retune",
  "The shield charge is Captain America's (Shield Hero), but 4x, a 1.5 s stun on every front enemy and Guard on "
  "himself was 1.8 times an Epic's budget. Now he leads the charge: the team speeds up behind him.",
  U("Shield Charge", "Charges the front enemies with his shield: 2x attack, the front one stunned for 1 s; he "
    "signals the advance: every hero attacks 25% faster (Haste) for 4 s.",
    shape="front", power=2, hold=1, hold_to="first", team=[("Haste", 4, 0.25)]),
  "Kept.",
  P("Shield Bounce", "Every 4th attack throws his shield: it bounces through every enemy in place for 50% of his "
    "attack.", 15.6),
  U("Avengers Assemble", "2.5x attack, the front one stunned for 1 s, and Haste 18% for 4 s on the team.",
    shape="front", power=2.5, hold=1, hold_to="first", team=[("Haste", 4, 0.18)]),
  P("Shield Bounce, ascended", "60%.", 18.7))

H("AmericaMaria", "Brawler", "New",
  "New hero (stand-in: Finishing Blow). America Chavez: she punches through star portals.",
  U("Star Portal Barrage", "Four punches through star portals at random enemies, 2.5x attack each, then a star "
    "burst of 1.5x on every enemy in place.",
    shape="random", hits=4, power=2.5, extra=[(4.5, "star burst")]),
  "New: her sheet's blue star portals.",
  P("Portal Opener", "Her first hit on each enemy comes through a portal: 120% more damage.", 16.2),
  U("Star Portal Barrage: Utopian", "Five punches.",
    shape="random", hits=5, power=2.5, extra=[(4.5, "star burst")]),
  P("Portal Opener, ascended", "150% more.", 20))

H("ColdSoldier", "Standard", "Retune",
  "The metal-arm shockwave with Freeze and Slow is Winter Soldier's (Cold Soldier), but it was 1.5 times an Epic's "
  "budget.",
  U("Iron Arm Shockwave", "Punches the front enemy for 5x attack and Freezes it for 1.5 s; the shockwave hits "
    "every enemy behind it for 1.5x and Slows them 25% for 3 s.",
    shape="single", power=5, splash=1.5, hold=1.5, hold_to="first", enemy=[("Slow", "others", 3, 0.25)]),
  "Kept.",
  P("Bionic Arm", "Every 4th attack is a metal-arm punch for double damage; against a Slowed or Frozen enemy it's "
    "a crit as well.", 15.5),
  U("Iron Arm Shockwave: Winter's Fist", "5.5x and Freeze 1.5 s on the front one, 2x and Slow 25% for 3 s on the "
    "ones behind it.",
    shape="single", power=5.5, splash=2, hold=1.5, hold_to="first", enemy=[("Slow", "others", 3, 0.25)]),
  P("Bionic Arm, ascended", "Every 3rd attack.", 20.5))

H("CorveGlavius", "Assassin", "New",
  "New hero (stand-in: Finishing Blow). Corvus Glaive: a glaive that keeps him alive.",
  U("Glaive Crescent", "Throws the glaive in a crescent through every enemy in place for 3x attack; it comes back "
    "through them for 1.5x, and they Wither (8% of attack a second, 4 s).",
    shape="all", power=3, enemy=[("Wither", "hit", 4, 0.08)], extra=[(4.5, "the glaive coming back")]),
  "New: his sheet's glaive throw and crescents.",
  P("Black Order Zeal", "Each hit on the same enemy deals 8% more than the last, up to 40% more; a new target "
    "starts over. Once a wave, when he would fall, he's left at 1 HP and can't drop below it (Undying) for 2 s.",
    15.75),
  U("Glaive Crescent: Glaive of Immortality", "3.5x out, 1.5x back, and the same Wither.",
    shape="all", power=3.5, enemy=[("Wither", "hit", 4, 0.08)], extra=[(4.5, "the glaive coming back")]),
  P("Black Order Zeal, ascended", "Up to 50% more.", 19))

H("DeathMonger", "Duelist", "Keep",
  "Blade Volley fits him and is on budget (1.1).",
  U("Blade Volley", "Eight daggers and spears of 2x attack at random enemies, each making its target Wither (8% of "
    "attack a second, 4 s).",
    shape="random", hits=8, power=2, enemy=[("Wither", "hit", 4, 0.08)]),
  "Kept, with the redrawn sheet's dagger and spear.",
  P("Withering Edge", "His crits make their target Wither (8% of attack a second, 4 s), and he deals 15% more damage to "
    "Withering enemies.", 16.3),
  U("Blade Volley: Death's Harvest", "Nine blades, Wither 10%.",
    shape="random", hits=9, power=2, enemy=[("Wither", "hit", 4, 0.1)]),
  P("Withering Edge, ascended", "20% more to Withering enemies.", 20.5))

H("Deathpool", "Brawler", "Keep",
  "Katana Cyclone (damage, a big heal on himself, Undying) is exactly Deadpool (Deathpool), and on budget.",
  U("Katana Cyclone", "Spins through every enemy in place for 3x attack, then heals 30% of his max HP and can't "
    "drop below 1 HP (Undying) for 3 s.",
    shape="all", power=3, self_heal=0.3, self=[("Undying", 3, None)]),
  "Kept.",
  P("Healing Factor", "His crits deal 15% more and heal him 4% of his max HP. And he can't stay down: twice a "
    "battle, when he falls, he gets back up 5 s later with 20% HP.", 15.4),
  U("Katana Cyclone: Maximum Effort", "3.5x attack, with the same heal and Undying.",
    shape="all", power=3.5, self_heal=0.3, self=[("Undying", 3, None)]),
  P("Healing Factor, ascended", "His crits heal 6%.", 17.3))

H("JobMasterHero", "Duelist", "New",
  "New hero (stand-in: Finishing Blow). Taskmaster: he copies every fighting style he sees, with a sword and a "
  "bouncing shield.",
  U("Copycat Combo", "Throws his shield along the line (four bounces of 1.5x attack), then cuts the front enemy "
    "with his sword for 6x and breaks its armor (Armor break 15%, 4 s).",
    shape="sweep", hits=4, power=1.5, enemy=[("ArmorBreak", "first", 4, 0.15)], extra=[(6, "sword cut")]),
  "New: his sheet's sword and bouncing shield.",
  P("Photographic Reflexes", "After another hero uses its ultimate, his next 2 attacks deal 50% more.", 13.5),
  U("Copycat Combo: Master Mimic", "Five bounces, a 6x cut, Armor break 20%.",
    shape="sweep", hits=5, power=1.5, enemy=[("ArmorBreak", "first", 4, 0.2)], extra=[(6, "sword cut")]),
  P("Photographic Reflexes, ascended", "60% more.", 16.2))

H("MisterPositiveHero", "Standard", "New",
  "New hero (stand-in: Finishing Blow). Mister Negative: a dark sword, and two sides to him.",
  U("Darkforce Slash", "His dark sword cuts every enemy in place for 2.8x attack, and they lose hope: Despair 20% "
    "for 4 s (they deal 20% less damage, and their specials charge at half speed).",
    shape="all", power=2.8, enemy=[("Despair", "hit", 4, 0.2)]),
  "New: his sheet's dark sword and darkforce.",
  P("Two Faces", "His crits make their target Despair 15% for 2 s, and he deals 15% more damage to enemies in "
    "Despair or Weakened.", 15.2),
  U("Darkforce Slash: Inner Demon", "3x attack, Despair 20% for 5 s.",
    shape="all", power=3, enemy=[("Despair", "hit", 5, 0.2)]),
  P("Two Faces, ascended", "20% more damage.", 17.7))

H("ProximaNight", "Assassin", "New",
  "New hero (stand-in: Finishing Blow). Proxima Midnight: a spear thrower who hunts the weak.",
  U("Starlight Spears", "Three starlight spears, each through every enemy in place for 1.6x attack.",
    shape="passes", hits=3, power=1.6),
  "New: her sheet's spear volleys.",
  P("Hunter's Spear", "She always attacks the enemy with the least HP, and deals 25% more to enemies below 50% HP.",
    15),
  U("Starlight Spears: Black Order", "Three spears of 1.8x.", shape="passes", hits=3, power=1.8),
  P("Hunter's Spear, ascended", "35% more.", 19))

H("SpeedySilver", "Speedster", "Retune",
  "Mach Blitz is Quicksilver (Speedy Silver); it was 1.3 times an Epic's budget, so lighter runs.",
  U("Mach Blitz", "Three runs through the line, 1.3x attack to every enemy in place on each; then he attacks 30% "
    "faster (Haste) for 4 s.",
    shape="passes", hits=3, power=1.3, self=[("Haste", 4, 0.3)]),
  "Kept.",
  P("First to Move", "In the first 5 s of each wave he attacks 40% faster.", 16.1),
  U("Mach Blitz: Blur", "Four runs of 1.2x, then Haste 30% for 4 s.",
    shape="passes", hits=4, power=1.2, self=[("Haste", 4, 0.3)]),
  P("First to Move, ascended", "50% faster.", 20.1))

H("BattleMachine", "Standard", "Retune",
  "Full Arsenal (every gun along the line, and Armor break) is War Machine (Battle Machine); it was 1.3 times an "
  "Epic's budget.",
  U("Full Arsenal", "Bullets and missiles sweep the line three times: 1.1x attack to every enemy in place each "
    "time, Armor break 15% for 4 s.",
    shape="passes", hits=3, power=1.1, enemy=[("ArmorBreak", "hit", 4, 0.15)]),
  "Kept as it is (the owner's review, 2026-12-13: good already).",
  P("Suppressing Fire", "The enemy he shoots deals 10% less damage for 2 s (Weaken), and he attacks 3% faster.",
    15.45),
  U("Full Arsenal: Iron Patriot", "Three sweeps of 1.2x, Armor break 20%.",
    shape="passes", hits=3, power=1.2, enemy=[("ArmorBreak", "hit", 4, 0.2)]),
  P("Suppressing Fire, ascended", "Weaken 12%.", 17.8))

H("Gamble", "Standard", "New",
  "New hero (stand-in: Barrage). Gambit: kinetically charged cards.",
  U("Royal Flush", "Five charged cards of 2x attack at random enemies, each a random suit: hearts heal the hero "
    "with the least HP 4% of its max HP, diamonds break armor (Armor break 15%, 3 s), clubs Burn (5% of attack a "
    "second, 5 s), spades deal double.",
    shape="random", hits=5, power=2, extra=[(5 * (0.5 + 0.9675 + 0.25 + 1.8) / 4, "a random suit on each card")]),
  "New (the owner's review, 2026-12-13: needs a look of its own): his sheet's charged cards, each showing its suit (a red heart, a blue diamond, a green club, a black "
  "spade) as it lands.",
  P("Kinetic Charge", "Each card he throws is charged more than the last: 7% more damage, up to 35% more, until the "
    "wave ends.", 15.4),
  U("Royal Flush: Ace in the Hole", "Six cards.",
    shape="random", hits=6, power=2, extra=[(6 * (0.5 + 0.9675 + 0.25 + 1.8) / 4, "a random suit on each card")]),
  P("Kinetic Charge, ascended", "8% a card, up to 40%.", 17.6))

H("WingedHero", "Gunner", "Retune",
  "Wing Storm is Falcon (Winged Hero); the 4 s Slow on every enemy made it 1.35 times an Epic's budget.",
  U("Wing Storm", "A storm from his wings: 3.7x attack to every enemy in place, Slow 25% for 3 s.",
    shape="all", power=3.7, enemy=[("Slow", "hit", 3, 0.25)]),
  "Changed (the owner's review, 2026-12-13): he flies out over the enemy line, shooting down at each enemy as he passes, then flies "
  "home.",
  P("Gaining Altitude", "For each second he isn't hit he deals 3% more damage, up to 18% more; a hit starts it "
    "over.", 14),
  U("Wing Storm: Captain's Wings", "3.2x attack, Slow 30% for 3 s.",
    shape="all", power=3.2, enemy=[("Slow", "hit", 3, 0.3)]),
  P("Gaining Altitude, ascended", "Up to 24% more.", 19))

H("EmpathyAlien", "Standard", "Keep",
  "Empathic Bloom (a team heal and Regen) is exactly a healer's ultimate, and on budget.",
  U("Empathic Bloom", "Every hero heals 18% of its max HP and regenerates 3% a second for 4 s.",
    heal=0.18, team=[("Regen", 4, 0.03)]),
  "Kept.",
  P("Soothe", "When a hero drops below 40% HP, she soothes it: Regen 3% a second for 3 s (once every 10 s for each "
    "hero). And every 10 s she lulls the enemy with the most HP to sleep for 1 s (a hold: on a boss, its special is "
    "pushed back).", 18.3),
  U("Empathic Bloom: Full Bloom", "Heal 20%, and Regen 3% a second for 5 s.",
    heal=0.2, team=[("Regen", 5, 0.03)]),
  P("Soothe, ascended", "She lulls every 8 s.", 21))

H("EnigmaHero", "Standard", "New",
  "New hero (stand-in: Guardian Field). Mysterio: drones, green smoke and illusions.",
  U("Fishbowl Drones", "Four drone beams of 2x attack at random enemies, and green smoke Weakens every enemy on "
    "the screen 25% for 4 s.",
    shape="random", hits=4, power=2, enemy=[("Weaken", "screen", 4, 0.25)]),
  "New: his sheet's drones, green beams and illusion orb.",
  P("Smoke and Mirrors", "His attacks wrap their target in smoke: Blind 15% for 2 s.", 17.5),
  U("Fishbowl Drones: Grand Illusion", "Five beams, Weaken 25% for 5 s.",
    shape="random", hits=5, power=2, enemy=[("Weaken", "screen", 5, 0.25)]),
  P("Smoke and Mirrors, ascended", "Blind 20%.", 23))

H("Shukri", "Standard", "Retune",
  "Pulse Overdrive (+50% team damage for 6 s) was 1.4 times an Epic's budget, and Shuri's (Shukri's) redrawn "
  "sheet is hex shields and heals. Half the boost, and a hex shield with it.",
  U("Pulse Overdrive", "The team's gear surges: every hero deals 25% more damage (Might) for 5 s and gets a hex "
    "Shield of 10% of its max HP.",
    team=[("Might", 5, 0.25)], shield=0.1),
  "Kept, with her sheet's hex domes and shields.",
  P("Kimoyo Tech", "Every 8 s the hero with the least HP gets a hex Shield of 10% of its max HP, and every hero's "
    "ultimate deals 5% more (special).", 18),
  U("Pulse Overdrive: Wakandan Tech", "Might 30% for 5 s, Shields of 12%.",
    team=[("Might", 5, 0.3)], shield=0.12),
  P("Kimoyo Tech, ascended", "Ultimates deal 8% more.", 22.7))
