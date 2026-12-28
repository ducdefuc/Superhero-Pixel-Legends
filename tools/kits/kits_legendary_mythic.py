"""The Legendary and Mythic heroes' kits (docs/KIT_PLAN.md). See kits.py."""

import price
from kitlib import H, P, U

# -------------------------------------------------------------------------------------- Legendary

H("GiantBuster", "Wall", "Rework",
  "A barrier for the team with a Taunt is right for the Hulkbuster (Giant Buster), but the reactor beam it showed "
  "isn't on the redrawn sheet. The same idea shown with his slam and rocks, with a little damage.",
  U("Buster Barrier", "Slams the ground: 1.5x attack to the front enemies, and rock walls rise in front of the "
    "team: every hero takes 35% less damage (Guard) for 5 s. He Taunts for 5 s.",
    shape="front", power=1.5, team=[("Guard", 5, 0.35)], self=[("Taunt", 5, None)]),
  "New look: the redrawn sheet's slam and rocks (the reactor beam is gone); a rock wall in front of each hero.",
  P("Modular Armor", "The first time each wave his HP drops below 50%, a fresh layer of armor deploys: a Shield of "
    "30% of his max HP. He always takes 5% less damage.", 18.8),
  U("Buster Barrier: Veronica", "Guard 40%.",
    shape="front", power=1.5, team=[("Guard", 5, 0.4)], self=[("Taunt", 5, None)]),
  P("Modular Armor, ascended", "The fresh armor also Taunts for 3 s.", 21))

H("JuggTitan", "Wall", "New",
  "New hero (stand-in: Hold the Line). Juggernaut: nothing stops him.",
  U("Unstoppable Charge", "Charges through the whole line to the back: 2x attack to every enemy in place and 4x "
    "more to the one at the back; he takes 40% less damage (Guard) for 5 s. Nothing stops him, and he stops no one.",
    shape="all", power=2, self=[("Guard", 5, 0.4)], extra=[(4, "the back enemy")]),
  "New: his sheet's charge, straight through the line, and a heavy impact on the back enemy.",
  P("Unstoppable", "Nothing holds him: he can't be Stunned, Frozen, Slowed or Time stopped. +8% max HP, and he "
    "takes 4% less damage.", 18.7),
  U("Unstoppable Charge: Crimson Gem", "2.5x attack.",
    shape="all", power=2.5, self=[("Guard", 5, 0.4)], extra=[(4, "the back enemy")]),
  P("Unstoppable, ascended", "+10% max HP.", 20.7))

H("RockHero", "Wall", "Retune",
  "Flattening the front enemies is the Thing's (Rock Hero's) and the best joke in the game, but 6 s of Flattened "
  "on all of them was 1.5 times a Legendary's budget.",
  U("Boulder Crash", "Clobbers the front enemies: 2.5x attack, and they're Flattened for 4 s (they take 20% more "
    "damage and attack 20% slower).",
    shape="front", power=2.5, enemy=[("Flattened", "hit", 4, 0.2)]),
  "Kept.",
  P("Rock Skin", "He takes 6% less damage, and deals 30% more to Flattened enemies.", 20.5),
  U("Boulder Crash: Clobbering Time", "Flattened for 5 s.",
    shape="front", power=2.5, enemy=[("Flattened", "hit", 5, 0.2)]),
  P("Rock Skin, ascended", "8% less damage.", 23.9))

H("SteelMutant", "Standard", "Retune",
  "One huge punch with Armor break is Colossus (Steel Mutant), but as a Tank's move: a little less damage, and he "
  "draws the enemies onto himself.",
  U("Titanium Haymaker", "One huge punch on the enemy with the most HP: 12x attack, Armor break 20% for 5 s; he "
    "Taunts for 4 s.",
    shape="single", power=12, enemy=[("ArmorBreak", "hit", 5, 0.2)], self=[("Taunt", 4, None)]),
  "Kept.",
  P("Organic Steel", "The first time he's hit each wave, he turns to steel: he takes 40% less damage (Guard) and "
    "deals 20% more for 4 s.", 19),
  U("Titanium Haymaker: Steel Colossus", "14x attack, Armor break 25%.",
    shape="single", power=14, enemy=[("ArmorBreak", "hit", 5, 0.25)], self=[("Taunt", 4, None)]),
  P("Organic Steel, ascended", "For 5 s.", 23.75))

H("StoneGiant", "Bruiser", "Retune",
  "The slam with Slow is right and near budget; it gets a Taunt, as a Tank's should.",
  U("Seismic Slam", "Leaps and slams the ground, rock spikes rising under every enemy in place: 3x attack, Slow "
    "30% for 3 s; he Taunts for 4 s.",
    shape="all", power=3, enemy=[("Slow", "hit", 3, 0.3)], self=[("Taunt", 4, None)]),
  "Kept, with the redrawn sheet's club and rock spikes.",
  P("Mountain's Weight", "His attacks Slow their target 15% for 2 s.", 17.6),
  U("Seismic Slam: Mountain Breaker", "Slow 30% for 4 s.",
    shape="all", power=3, enemy=[("Slow", "hit", 4, 0.3)], self=[("Taunt", 4, None)]),
  P("Mountain's Weight, ascended", "Slow 20%.", 23))

H("SymbioteVigilante", "Bruiser", "Retune",
  "Tendrils bursting up across the screen is Venom (Symbiote Vigilante), but it was 1.4 times a Legendary's "
  "budget.",
  U("Tendril Eruption", "Tendrils burst up under every enemy on the screen: 2x attack, each held for 1 s and "
    "Poisoned (1% of its max HP a second, 6 s).",
    shape="screen", power=2, hold=1, hold_to="screen", enemy=[("Poison", "hit", 6, 0.01)]),
  "Kept.",
  P("We Are Venom", "His attacks Poison their target (1% of its max HP a second, 3 s), and when an enemy he hit "
    "falls, he heals 8% of his max HP.", 17.1),
  U("Tendril Eruption: Lethal Protector", "2.5x attack, the same hold, Poison 1.5%.",
    shape="screen", power=2.5, hold=1, hold_to="screen", enemy=[("Poison", "hit", 6, 0.015)]),
  P("We Are Venom, ascended", "He heals 12%.", 21.6))

H("ClawMutant", "Brawler", "Keep",
  "Feral Lunge (one huge hit, Wither, Regen) is Wolverine (Claw Mutant), on budget, and suits his new Fighter "
  "class.",
  U("Feral Lunge", "Leaps at the enemy with the most HP and carves an X: 17x attack, Wither 16% for 4 s; he "
    "regenerates (Regen) for 4 s.",
    shape="single", power=17, enemy=[("Wither", "hit", 4, 0.16)], self=[("Regen", 4, 0.03)]),
  "Kept, with the redrawn sheet's claws.",
  P("Berserker", "He regenerates 1.5% of his max HP a second; below 50% HP he deals 25% more damage and attacks "
    "10% faster.", 18),
  U("Feral Lunge: Weapon X", "17x attack.",
    shape="single", power=17, enemy=[("Wither", "hit", 4, 0.16)], self=[("Regen", 4, 0.03)]),
  P("Berserker, ascended", "2% a second.", 20.3))

H("DrSquidHero", "Brawler", "New",
  "New hero (stand-in: Finishing Blow). Doctor Octopus: tentacles bursting up from the ground.",
  U("Tentacle Rampage", "Tentacles burst up under every enemy on the screen and strike twice, 1.6x attack each "
    "time; one seizes the front enemy (held 1.5 s), and every one hit is Armor broken 15% for 4 s.",
    shape="screen", power=1.6, hold=1.5, hold_to="first", enemy=[("ArmorBreak", "hit", 4, 0.15)],
    extra=[(1.6 * 3.3, "the second strike")]),
  "New: his sheet's tentacles bursting from the ground.",
  P("Eight Limbs", "A tentacle catches the first hit he takes every 4 s: half damage, and it lashes the attacker "
    "for 80% of his attack.", 19.2),
  U("Tentacle Rampage: Superior", "1.8x each time.",
    shape="screen", power=1.8, hold=1.5, hold_to="first", enemy=[("ArmorBreak", "hit", 4, 0.15)],
    extra=[(1.8 * 3.3, "the second strike")]),
  P("Eight Limbs, ascended", "The lash deals 100%.", 21.9))

H("Magika", "Assassin", "New",
  "New hero (stand-in: Finishing Blow). Magik: the Soulsword and stepping discs.",
  U("Limbo Step", "Drops the enemy with the most HP through a disc into Limbo: it's held for 2 s, then the "
    "Soulsword cuts it as it falls out: 8x attack, and it's Sealed for 4 s (no specials). A boss resists Limbo's hold "
    "but still takes the cut. The Soulsword cuts the other enemies in place for 2x.",
    shape="single", power=8, splash=2, hold=2, hold_to="first", enemy=[("Seal", "first", 4, None)]),
  "New: her sheet's Soulsword and golden teleport discs; the enemy drops through a disc and falls back out of "
  "another into the cut.",
  P("Stepping Discs", "Every 5th attack she steps through a disc and cuts the enemy at the back for 160%.", 17.3),
  U("Limbo Step: Darkchylde", "A 9x cut, Sealed for 5 s, and 2.5x to the others.",
    shape="single", power=9, splash=2.5, hold=2, hold_to="first", enemy=[("Seal", "first", 5, None)]),
  P("Stepping Discs, ascended", "200%.", 21.6))

H("PantherHero", "Duelist", "Rework",
  "Storing and releasing kinetic energy for the team is right for Black Panther (Panther Hero), slightly over "
  "budget; the redrawn sheet's spear and shield replace the claw dashes.",
  U("Kinetic Burst", "Releases the stored energy on every enemy in place: 3x attack; every other hero gets 22 "
    "energy, and he sends 30% of the damage he takes back (Reflect) for 5 s.",
    shape="all", power=3, energy=22, self=[("Reflect", 5, 0.3)]),
  "New look: the redrawn sheet's spear and shield; a purple kinetic ring bursting out of the shield.",
  P("Kinetic Release", "Every 12 hits he takes charge his suit, and his next attack releases it: 100% of his attack "
    "to every enemy in place, and 5 energy to every hero.", 17.7),
  U("Kinetic Burst: King of Wakanda", "3.5x attack, 18 energy.",
    shape="all", power=3.5, energy=18, self=[("Reflect", 5, 0.3)]),
  P("Kinetic Release, ascended", "Every 10 hits.", 21))

H("Rowg", "Brawler", "New",
  "New hero (stand-in: Finishing Blow). Rogue: her touch drains life and power.",
  U("Power Drain", "Grabs the enemy with the most HP and drains it: 8x attack, it's Weakened 30% for 5 s, and every "
    "hero heals 10% of its max HP.",
    shape="single", power=8, enemy=[("Weaken", "hit", 5, 0.3)], heal=0.1),
  "New: her sheet's green drain and absorb pose.",
  P("Leech Touch", "She heals 20% of the damage she deals, and deals 20% more to enemies with more max HP than "
    "her.", 17.6),
  U("Power Drain: Total Absorption", "9x attack, heal 12%.",
    shape="single", power=9, enemy=[("Weaken", "hit", 5, 0.3)], heal=0.12),
  P("Leech Touch, ascended", "25% of the damage, 25% more.", 22))

H("SpiderHero", "Duelist", "Retune",
  "Webbing every enemy is Spider-Man (Spider Hero), but 2.5 s on all of them was over budget, and bosses can't be "
  "held now.",
  U("Web Barrage", "Web shots at every enemy in place: 2.25x attack, each stuck for 2 s.",
    shape="all", power=2.25, hold=2),
  "Kept.",
  P("Spider-Sense", "He dodges 7% of attacks; after a dodge, his next attack webs its target (Slow 20%, 2 s).",
    18.5),
  U("Web Barrage: Amazing", "1.8x, stuck for 2 s, and they take 15% more damage while stuck (Armor break 15%, "
    "2 s).",
    shape="all", power=1.8, hold=2, enemy=[("ArmorBreak", "hit", 2, 0.15)]),
  P("Spider-Sense, ascended", "He dodges 8%.", 21))

H("StarHero", "Blaster", "Retune",
  "Binary Beam fits Captain Marvel (Star Hero) and was under budget; stronger, and she goes Binary after it.",
  U("Binary Beam", "4.5x attack to every enemy in place, Burn 10% for 5 s; she attacks 30% faster (Haste) for 4 s.",
    shape="all", power=4.5, enemy=[("Burn", "hit", 5, 0.1)], self=[("Haste", 4, 0.3)]),
  "Kept.",
  P("Binary Afterglow", "For 5 s after her ultimate, her blasts also hit every other enemy in place for 40%.", 18),
  U("Binary Beam: Binary", "5x attack.",
    shape="all", power=5, enemy=[("Burn", "hit", 5, 0.1)], self=[("Haste", 4, 0.3)]),
  P("Binary Afterglow, ascended", "50%.", 22.5))

H("EbonyMao", "Caster", "New",
  "New hero (stand-in: Barrage). Ebony Maw: telekinetic debris and a silver tongue.",
  U("Debris Storm", "Hurls seven pieces of debris at random enemies (2x attack each) while he whispers to them: "
    "every enemy hit Despairs 20% for 3 s (deals 20% less damage, and its special charges at half "
    "speed).",
    shape="random", hits=7, power=2, enemy=[("Despair", "hit", 3, 0.2)]),
  "New (the owner's review, 2026-12-13: needs a look of its own): his sheet's telekinetic debris.",
  P("Silver Tongue", "Every 4th attack whispers to its target: Despair 20% for 3 s.", 19.6),
  U("Debris Storm: Black Order", "Eight pieces, Despair 25%.",
    shape="random", hits=8, power=2, enemy=[("Despair", "hit", 3, 0.25)]),
  P("Silver Tongue, ascended", "Despair 25%.", 23.3))

H("ElectricHero", "Gunner", "New",
  "New hero (stand-in: Barrage). Electro: chain lightning, and every jolt in the fight makes him faster.",
  U("Chain Lightning", "Lightning jumps eight times along the line, 2x attack each, and the first enemy hit is "
    "stunned for 0.5 s.",
    shape="sweep", hits=8, power=2, hold=0.5, hold_to="first"),
  "New (the owner's review, 2026-12-13: needs a look of its own): his sheet's chain lightning.",
  P("Static Charge", "Each time any hero uses its ultimate, he attacks 5% faster until the wave ends (up to 25% "
    "faster).", 18.75),
  U("Chain Lightning: Overload", "Nine jumps.", shape="sweep", hits=9, power=2, hold=0.5, hold_to="first"),
  P("Static Charge, ascended", "Up to 30% faster.", 22.5))

H("FlameHero", "Gunner", "Retune",
  "A fire tornado running down the line is Flame Hero's, and the owner kept it (2026-12-13; the plan had replaced "
  "it with a ring of fire). It was 0.7 of a Legendary's budget: hotter now, and he becomes the team's Burn hero.",
  U("Fire Tornado", "A fire tornado runs down the line and touches down six times, 2.4x attack each, and every "
    "enemy it touches Burns (15% of attack a second, 5 s).",
    shape="sweep", hits=6, power=2.4, enemy=[("Burn", "hit", 5, 0.15)]),
  "Kept as it is (the owner's review, 2026-12-13: good already).",
  P("Flame On", "His attacks Burn their target (5% of attack a second, 4 s), and he deals 15% more damage to "
    "Burning enemies.", 17),
  U("Fire Tornado: Nova", "2.6x attack, Burn 20%.",
    shape="sweep", hits=6, power=2.6, enemy=[("Burn", "hit", 5, 0.2)]),
  P("Flame On, ascended", "20% more to Burning enemies.", 21.7))

H("GreenImp", "Standard", "Retune",
  "Pumpkin bombs that Poison are Green Goblin (Green Imp), and the owner kept the six bombs (2026-12-13; the plan "
  "had one big bomb). A little under budget: a stronger Poison now.",
  U("Pumpkin Bombs", "Six pumpkin bombs at random enemies, 2.1x attack each, and every enemy hit is Poisoned (2% "
    "of max HP a second, 6 s).",
    shape="random", hits=6, power=2.1, enemy=[("Poison", "hit", 6, 0.02)]),
  "Kept as it is (the owner's review, 2026-12-13: good already).",
  P("Goblin Formula", "When a Poisoned enemy falls, its gas spreads: every enemy in place is Poisoned (1.5% of max "
    "HP a second, 4 s). He deals 15% more to Poisoned enemies.", 18.2),
  U("Pumpkin Bombs: Goblin King", "Seven bombs.",
    shape="random", hits=7, power=2.1, enemy=[("Poison", "hit", 6, 0.02)]),
  P("Goblin Formula, ascended", "The spreading gas Poisons 2% a second.", 22.2))

H("LaserEye", "Standard", "Retune",
  "Optic Blast was the weakest Legendary ultimate (0.55 of its budget). Full power now, and the blast knocks the "
  "front enemy off its feet.",
  U("Optic Blast", "A full-power beam through the line: 5x attack to every enemy in place, the front one stunned "
    "for 1 s.",
    shape="all", power=5, hold=1, hold_to="first"),
  "Kept as it is (the owner's review, 2026-12-13: good already).",
  P("Field Leader", "Every hero deals 2% more damage, and when he uses Optic Blast every hero deals 8% more (Might) "
    "for 4 s.", 17.4),
  U("Optic Blast: Full Visor", "5.5x attack.", shape="all", power=5.5, hold=1, hold_to="first"),
  P("Field Leader, ascended", "3% more damage.", 21.4))

H("MetalHero", "Caster", "Retune",
  "Repulsor blasts on the biggest enemy fit Iron Man (Metal Hero); one more blast brings it to budget.",
  U("Pulse Barrage", "Six repulsor blasts of 2.8x attack at the enemy with the most HP.",
    shape="hits_single", hits=6, power=2.8),
  "Changed (the owner's review, 2026-12-13): he stays on the ground (no jet lift), and every blast goes into the one enemy.",
  P("Arc Reactor", "He charges energy 10% faster and his ultimate deals 8% more; his shots always go to the enemy "
    "with the most HP.", 18),
  U("Pulse Barrage: Unibeam Finale", "Seven blasts.", shape="hits_single", hits=7, power=2.8),
  P("Arc Reactor, ascended", "12% faster, 9% more.", 21))

H("DeceptiveGod", "Standard", "Retune",
  "Illusion clones that make the enemies miss are Loki (Deceptive God) and his redrawn sheet; it was a little under "
  "budget.",
  U("Trickster's Mirage", "Illusions of the heroes appear beside them: every enemy on the screen is Blinded 50% for "
    "5 s, and its misses hit the illusions.",
    enemy=[("Blind", "screen", 5, 0.5)]),
  "Kept, with the redrawn sheet's illusion clones.",
  P("Mischief", "Every 5 s a random enemy is Blinded 30% for 3 s.", 21),
  U("Mirage of Asgard", "Blind 45% for 5 s, and the illusions strike every enemy on the screen for 1x attack.",
    shape="screen", power=1, enemy=[("Blind", "screen", 5, 0.45)]),
  P("Mischief, ascended", "Every 4 s.", 26))

H("StretchyHero", "Melee", "Retune",
  "Stretching into a wall that guards the team is Mister Fantastic (Stretchy Hero), but it was under budget; a "
  "stronger wall and a small heal.",
  U("Elastic Wall", "Stretches into a wall in front of the team: every hero takes 35% less damage (Guard) and sends "
    "30% back (Reflect) for 5 s, and heals 5% of its max HP.",
    team=[("Guard", 5, 0.35), ("Reflect", 5, 0.3)], heal=0.05),
  "Kept, with the redrawn sheet's body wall.",
  P("Rubber Body", "Every hero sends 15% of the damage it takes back at its attacker (Reflect). Stuns, Freezes and "
    "Slows on him last half as long.", 22.2),
  U("Elastic Wall: Fantastic", "For 6 s.",
    team=[("Guard", 6, 0.35), ("Reflect", 6, 0.3)], heal=0.05),
  P("Rubber Body, ascended", "18% back.", 25.4))

# ----------------------------------------------------------------------------------------- Mythic

H("AngryHero", "Bruiser", "Retune",
  "Rage Smash with a Taunt is Hulk (Angry Hero), but it was 0.8 of a Mythic's budget; stronger, and he can take "
  "the hits he draws.",
  U("Rage Smash", "Smashes the front enemies: 5x attack; he Taunts for 5 s and takes 40% less damage (Guard) for "
    "5 s.",
    shape="front", power=5, self=[("Taunt", 5, None), ("Guard", 5, 0.4)]),
  "Kept.",
  P("The Madder He Gets", "He deals 1% more damage for every 2% of HP he's missing (up to 40% more); below 30% HP "
    "he also takes 20% less damage.", 22.5),
  U("World Breaker Smash", "6x attack.",
    shape="front", power=6, self=[("Taunt", 5, None), ("Guard", 5, 0.4)]),
  P("The Madder He Gets, ascended", "Up to 50% more, and 25% less damage below 30% HP.", 27))

H("RingHero", "Duelist", "Keep",
  "Ten Rings along the line with Slow is Shang-Chi (Ring Hero), and on budget (1.1).",
  U("Ten Rings", "Ten rings of 1.3x attack along the line, front to back and again, each Slowing its target 40% for "
    "4 s.",
    shape="sweep", hits=10, power=1.3, enemy=[("Slow", "hit", 4, 0.4)]),
  "Kept.",
  P("The Ten Rings", "Every 10th attack recalls the rings: 100% of his attack to every enemy in place. He dodges 4% "
    "of attacks.", 24.7),
  U("Ten Rings: Master of the Rings", "Twelve rings.",
    shape="sweep", hits=12, power=1.3, enemy=[("Slow", "hit", 4, 0.4)]),
  P("The Ten Rings, ascended", "Every 8th attack.", 28.4))

H("ThunderHero", "Brawler", "Retune",
  "A storm over the whole screen is Thor (Thunder Hero), but it was 0.63 of a Mythic's budget; stronger, the "
  "lightning stuns for a moment, and he's charged up after it.",
  U("Thunder Storm", "Lightning strikes every enemy on the screen: 5x attack, each stunned for 0.5 s; he deals 25% "
    "more damage (Might) for 5 s.",
    shape="screen", power=5, hold=0.5, hold_to="screen", self=[("Might", 5, 0.25)]),
  "Kept.",
  P("Mjolnir", "Every 5th attack throws the hammer: 60% of his attack to every enemy in place, and it hits his "
    "target again on the way back. He can't be Stunned.", 23.6),
  U("Thunder Storm: God of Thunder", "6x attack.",
    shape="screen", power=6, hold=0.5, hold_to="screen", self=[("Might", 5, 0.25)]),
  P("Mjolnir, ascended", "75%.", 29))

H("Conqueror", "Caster", "Retune",
  "Stopping time on every enemy is Kang (Conqueror), but 2 s on all of them was 1.24 times a Mythic's budget, and "
  "bosses can't be held now.",
  U("Time Rift", "Rifts open under every enemy on the screen: 3x attack, and time stops for them for 1.5 s (they "
    "take 20% more damage while stopped).",
    shape="screen", power=3, enemy=[("TimeStop", "screen", 1.5, 0.2)]),
  "Kept as it is (the owner's review, 2026-12-13: good already).",
  P("Temporal Acceleration", "Whenever a hero uses its ultimate, every other hero gets 3 energy.", 24.3),
  U("Time Rift: Master of Time", "3.5x attack.",
    shape="screen", power=3.5, enemy=[("TimeStop", "screen", 1.5, 0.2)]),
  P("Temporal Acceleration, ascended", "3.5 energy.", 28.35))

H("Hellene", "Sniper", "Retune",
  "Blades from the ground across the screen with Wither are Hela (Hellene) and her redrawn sheet; it was 0.68 of a "
  "Mythic's budget. Stronger, and her targets don't heal.",
  U("Blade Field", "Swords burst up under every enemy on the screen: 4.5x attack, Wither 12% for 5 s, and Moonless "
    "for 4 s (20% more damage taken, no healing).",
    shape="screen", power=4.5, enemy=[("Wither", "hit", 5, 0.12), ("Moonless", "hit", 4, 0.2)]),
  "Kept as it is (the owner's review, 2026-12-13: good already).",
  P("Goddess of Death", "When an enemy falls, a blade erupts under the enemy with the least HP for 105% of her "
    "attack, and it can't heal: Moonless 8% for 2 s.",
    # Three kills a round. The blade changes, but Moonless still costs the same on the focused enemy.
    3 * (1.05 + price.enemy_effect("Moonless", 1, 2, 0.08, True)) * 4.5),
  U("Blade Field: Queen of the Dead", "5x attack.",
    shape="screen", power=5, enemy=[("Wither", "hit", 5, 0.12), ("Moonless", "hit", 4, 0.2)]),
  P("Goddess of Death, ascended", "The blade deals 175%.", 28.2))

H("MadRobot", "Sniper", "Retune",
  "Annihilation Ray was 0.38 of a Mythic's budget, the weakest ultimate in the game for its rarity. Now it's a "
  "real boss killer.",
  U("Annihilation Ray", "A red ray at the enemy with the most HP: 18x attack, Armor break 25% for 5 s.",
    shape="single", power=18, enemy=[("ArmorBreak", "hit", 5, 0.25)]),
  "Kept as it is (the owner's review, 2026-12-13: good already).",
  P("Self-Upgrade", "Each time he uses his ultimate he upgrades, until the battle ends: 6% more damage and 2% "
    "faster energy, up to 5 times.", 25.3),
  U("Annihilation Ray: Omega", "20x attack.",
    shape="single", power=20, enemy=[("ArmorBreak", "hit", 5, 0.25)]),
  P("Self-Upgrade, ascended", "7% more damage a time.", 28.5))

H("MetalSurfer", "Standard", "New",
  "New hero (stand-in: Barrage). Silver Surfer: the Power Cosmic, and a herald who grows stronger with every enemy "
  "he finishes.",
  U("Power Cosmic", "Surfs across the screen and blasts every enemy on it: 4x attack, Slow 30% for 4 s.",
    shape="screen", power=4, enemy=[("Slow", "hit", 4, 0.3)]),
  "New (the owner's review, 2026-12-13: needs a look of its own): his sheet's cosmic blasts and board.",
  P("Herald", "Every enemy he finishes gives him 5% more attack until the wave ends (up to 30% more), and every "
    "enemy that falls gives him 6 energy.", 22.2),
  U("Power Cosmic: Sentinel of the Spaceways", "4.5x attack.",
    shape="screen", power=4.5, enemy=[("Slow", "hit", 4, 0.3)]),
  P("Herald, ascended", "8 energy a fall.", 26.2))

H("MindProfessor", "Caster", "Retune",
  "Holding minds still with Despair is Professor X (Mind Professor), but with a 2 s hold it was 1.25 times a "
  "Mythic's budget. The owner kept the move (2026-12-13; the plan had him take over two enemies): a shorter hold.",
  U("Mind Lock", "A psychic wave locks the mind of every enemy in place: 1.5x attack, held for 1.5 s (on a boss, "
    "its special is pushed back), and they Despair 20% for 4 s.",
    shape="all", power=1.5, hold=1.5, enemy=[("Despair", "hit", 4, 0.2)]),
  "Kept as it is (the owner's review, 2026-12-13: good already).",
  P("Cerebro", "Every hero charges energy 6% faster.", 24),
  U("Mind Lock: Cerebro Amplified", "Despair 25% for 5 s.",
    shape="all", power=1.5, hold=1.5, enemy=[("Despair", "hit", 5, 0.25)]),
  P("Cerebro, ascended", "7% faster.", 28))

H("SentiRobot", "Caster", "New",
  "New hero (stand-in: Barrage). A Sentinel: a giant hunter robot with a chest beam.",
  U("Sentinel Beam", "The chest beam sweeps the line: 5x attack to every enemy in place, Armor break 20% for "
    "4 s, and their powers shut down: Sealed for 3 s (no specials).",
    shape="all", power=5, enemy=[("ArmorBreak", "hit", 4, 0.2), ("Seal", "hit", 3, None)]),
  "New (the owner's review, 2026-12-13: needs a look of its own): his sheet's chest beam.",
  P("Target Lock", "Every 4th shot is a chest beam through every enemy in place for 50% of his attack; it locks "
    "onto the enemy with the most HP and Seals it for 2 s (no specials).", 23.6),
  U("Sentinel Beam: Mark II", "6x attack, Armor break 25%.",
    shape="all", power=6, enemy=[("ArmorBreak", "hit", 4, 0.25)]),
  P("Target Lock, ascended", "The beam deals 60%.", 27))

H("SkullRider", "Standard", "New",
  "New hero (stand-in: Barrage). Ghost Rider: the penance stare and a hellfire chain.",
  U("Penance Stare", "Stares into the enemy with the most HP: 14x attack, it Burns (20% of attack a second, 5 s) "
    "and Despairs 25% for 5 s; the hellfire chain lashes every other enemy in place for 2x.",
    shape="single", power=14, enemy=[("Burn", "hit", 5, 0.2), ("Despair", "hit", 5, 0.25)],
    extra=[(4, "chain on the others")]),
  "New (the owner's review, 2026-12-13: needs a look of its own): his sheet's penance eye, chain and hellfire.",
  P("Hellfire", "His attacks Burn their target (8% of attack a second, 4 s); a Burning enemy that falls explodes in "
    "hellfire: 100% of his attack to every enemy in place.", 24.3),
  U("Penance Stare: Spirit of Vengeance", "16x attack.",
    shape="single", power=16, enemy=[("Burn", "hit", 5, 0.2), ("Despair", "hit", 5, 0.25)],
    extra=[(4, "chain on the others")]),
  P("Hellfire, ascended", "The explosion deals 120%.", 28))

H("StormMutant", "Gunner", "Retune",
  "A lightning squall over random enemies is Storm (Storm Mutant), but it was 0.54 of a Mythic's budget. More "
  "bolts, and the winds Slow.",
  U("Thunder Squall", "Nine bolts of 2.2x attack at random enemies, and the winds Slow each enemy hit 25% for 3 s.",
    shape="random", hits=9, power=2.2, enemy=[("Slow", "hit", 3, 0.25)]),
  "Kept as it is (the owner's review, 2026-12-13: good already).",
  P("Lightning Storm", "Every 3 s lightning strikes a random enemy for 120% of her attack.", 21.6),
  U("Thunder Squall: Goddess of the Storm", "Ten bolts, Slow 30%.",
    shape="random", hits=10, power=2.2, enemy=[("Slow", "hit", 3, 0.3)]),
  P("Lightning Storm, ascended", "Every 2.5 s.", 26))

H("JeanGravy", "Standard", "New",
  "New hero (stand-in: Guardian Field). Phoenix: telekinesis, and a fire that brings the fallen back.",
  U("Phoenix Force", "The Phoenix spreads its wings: every hero heals 15% of its max HP, the first fallen hero "
    "rises with 40% HP, every hero takes 25% less damage (Guard) for 5 s, and every enemy on the screen Burns (15% "
    "of attack a second, 5 s).",
    heal=0.15, team=[("Guard", 5, 0.25)], enemy=[("Burn", "screen", 5, 0.15)], extra=[(4, "one revive")]),
  "New: her sheet's phoenix fire and telekinesis.",
  P("Rebirth", "Her telekinesis shields the hero with the least HP: it takes 20% less damage. Her attacks Burn. "
    "Once a battle, when she falls, she rises 3 s later with 50% HP.", 30),
  U("Phoenix Force: Rising Flame", "Heal 18%, the fallen hero rises with 50% HP, Guard 30%.",
    heal=0.18, team=[("Guard", 5, 0.3)], enemy=[("Burn", "screen", 5, 0.15)], extra=[(5, "one revive")]),
  P("Rebirth, ascended", "25% less damage.", 36))

H("SorcererHero", "Standard", "Retune",
  "Time Loop (a team heal that brings back the fallen) is Doctor Strange (Sorcerer Hero) and the team's safety "
  "net, but under budget: it heals more and charges the team.",
  U("Time Loop", "Time turns back 5 s for the heroes: each one's HP goes back to what it was then (if that was "
    "more), the heroes who fell in those 5 s are back, and every other hero gets 15 energy.",
    energy=15, extra=[(12.5, "HP back to 5 s ago (a guess)"), (4.8, "the fallen of those 5 s back")]),
  "Kept: the Time Loop scene, now played backwards: the heroes' bars run back as the green rings turn.",
  P("Eye of Agamotto", "Once a wave, when a hero would fall, time turns back for it: it's left at 1 HP and can't "
    "drop below it (Undying) for 2 s. Every hero takes 3% less damage.", 27.7),
  U("Time Loop: Sorcerer Supreme", "16 energy.",
    energy=16, extra=[(12.5, "HP back to 5 s ago (a guess)"), (4.8, "the fallen of those 5 s back")]),
  P("Eye of Agamotto, ascended", "4% less damage.", 34.6))
