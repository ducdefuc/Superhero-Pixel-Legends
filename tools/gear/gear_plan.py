"""Claude's plan for the 81 gear pieces: their stats, their passives and the Mythic pieces' abilities
(docs/GEAR_PLAN.md). The owner took the gear design off Codex and gave it to Claude on 2026-12-12.

    python tools/gear/gear_plan.py          checks every piece against its budget
    python tools/gear/gear_plan.py doc      also rewrites the generated parts of docs/GEAR_PLAN.md

Prices use the kit plan's price list (tools/kits/price.py, docs/KIT_PLAN.md "How a kit is priced"):
BP is damage in multiples of the wearer's attack, 4.5 points are 1 BP every 12 s round. A passive is
priced at its best wearer (a defensive piece as if a Tank wears it, an attacking one a damage dealer),
so no wearer makes it too strong.
"""

import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "kits"))
import price  # noqa: E402

POINTS_PER_BP = 4.5
# A piece's points at its best roll (quality 1, the top of S), by rarity (GearConfig.RARITY_POINTS), and what a point buys (GearConfig.POINT).
RARITY_POINTS = {"Rare": 10, "Epic": 15, "Legendary": 22, "Mythic": 30, "Secret": 38, "Divine": 46}
POINT = {"attack": 0.01, "maxHp": 0.01, "energyGain": 0.01, "attackSpeed": 0.008, "critChance": 0.005,
         "damageReduction": 0.006, "critDamage": 0.02, "special": 0.01, "lifesteal": 0.003, "dodge": 0.004}
# The stats panel's names, in its order.
STAT_NAME = {"maxHp": "HP", "attack": "ATK", "attackSpeed": "SPEED", "critChance": "CRIT",
             "critDamage": "CRIT DMG", "energyGain": "ENERGY", "special": "SPECIAL", "lifesteal": "LIFESTEAL",
             "damageReduction": "DEFENSE", "dodge": "DODGE"}
# Owner, 2026-12-12: a piece's passive is worth half its points.
PASSIVE_SHARE = 0.5
# Claude's proposal: an ability is worth this much BP every 12 s round, about a fifth of a Mythic hero's
# ultimate (21 BP), so a hero with three Mythic pieces adds about two thirds of an ultimate a round.
ABILITY_BP = {"Mythic": 4.5, "Secret": 5.5, "Divine": 6.5}
TOLERANCE = 0.15

# The typical 12 s round for a passive's best wearer.
ATTACKS = 10  # normal attacks (a Fighter makes 12, a Tank 9, a Range hero 10)
CRITS = 1.5  # crits among them (15% crit chance)
HITS = 8  # hits taken by the front hero
KILLS = 0.8  # enemies it finishes
LOW = 0.3  # share of the round a front hero spends below 50% HP
NEW_ENEMIES = 2.5  # enemies it hits for the first time
LOW_TARGETS = 0.28  # share of its damage dealt to enemies below 40% HP
RANGED_HITS = 0.4  # share of the hits it takes that come from ranged enemies
HIT_SIZE = 0.05  # one enemy hit, as a share of a front hero's max HP
# A buff on the wearer alone, as a share of the team's price (price.SELF_SHARE, at its best wearer).
SELF = {"Might": 0.27, "Haste": 0.27, "Guard": 0.45, "Reflect": 0.45, "Regen": 0.4}
SELF_HEAL = 25  # a heal on the wearer, per share of max HP (a Tank's price)
SELF_SHIELD = 18  # a Shield on the wearer, per share of max HP
ENERGY = 0.15  # BP for one energy, to the wearer or to each other hero
LIFESTEAL = 1.84  # points for 1% lifesteal: a Range hero heals about 0.2 of its max HP a round at 6%
DODGES = 1.0  # dodges a round by a hero wearing dodge gear in front
TEAM_KILLS = 3  # enemies the whole team finishes a round
HIT_KILLS = 1.5  # enemies it hit that fall a round
OTHER_ULTS = 3  # the other heroes' ultimates a round
ALLY_LOW = 0.4  # times another hero drops below half HP a round (once per hero each wave)
BURNING_KILLS = 1.0  # Burning enemies that fall a round, with its own burns
TOUGH = 0.25  # share of its damage dealt to Elites and Bosses
POISONED = 0.4  # share of its damage dealt to Poisoned enemies, with its own poison
SAME_TARGET = 0.13  # what a same-target stack of 6% a hit, up to 24%, averages
# Guesses, for the balance pass (the kit lab can measure them):
FALL_SAVE = 1.6  # a once-a-wave save from falling: a front hero would fall about every other round
CLEANSE = 0.25  # ending one debuff on the front hero
IMMUNE_SLOW = 0.6  # Slows avoided a round


# Pricers: each returns BP for one use.
def hit(power, enemies=1):
    return power * enemies


def debuff(effect, seconds, strength=None, enemies=1, focus=False):
    return price.enemy_effect(effect, enemies, seconds, strength, focus)


def buff(effect, seconds, strength):
    return price.TEAM[effect] * strength * seconds * SELF[effect]


def team(effect, seconds, strength):
    return price.TEAM[effect] * strength * seconds


def shield(share):
    return SELF_SHIELD * share


def heal(share):
    return SELF_HEAL * share


def energy(points, heroes=1):
    return ENERGY * points * heroes


def stat(name, value, uptime=1.0):
    """Points for a stat, kept up this share of the round."""
    return value / POINT[name] * uptime


def curse(options, seconds):
    """A random one of these debuffs (effect, strength) on one enemy: their average."""
    return sum(debuff(effect, seconds, strength) for effect, strength in options) / len(options)


class Passive:
    def __init__(self, name, text, bp=0.0, points=0.0, note=""):
        self.name, self.text, self.note = name, text, note
        self.points = bp * POINTS_PER_BP + points


class Ability:
    def __init__(self, name, text, cooldown, bp, look):
        self.name, self.text, self.cooldown, self.bp, self.look = name, text, cooldown, bp, look


ITEMS = []


def G(act, gear_id, stats, passive, ability=None):
    ITEMS.append({"act": act, "id": gear_id, "stats": stats, "passive": passive, "ability": ability})


ACTS = {1: "Cowseye", 2: "Bosspin", 3: "Cross Skeleton", 4: "Jobmaster, Cold Soldier", 5: "Red Skeleton",
        6: "Zapper, Rino", 7: "Condor, Gravelman, Electric", 8: "Stinger, Enigma, Dr. Squid",
        9: "Hob, Green Imp, Mister Positive, the Symbiote"}

# Weapons: attack (weight 1) and one stat that fits (0.3). Armor: max HP (1) and one (0.3). Accessories: two
# stats (0.65 each). Every piece is worth 1.3 times its points, as now.
W = lambda extra: {"attack": 1, extra: 0.3}  # noqa: E731
A = lambda extra: {"maxHp": 1, extra: 0.3}  # noqa: E731
C = lambda a, b: {a: 0.65, b: 0.65}  # noqa: E731

# ---------------------------------------------------------------- Act 1 · Cowseye
G(1, "BaseballBat", W("critDamage"),
  Passive("Sweet Spot", "Each attack has a 20% chance to deal 55% more damage.", bp=ATTACKS * 0.2 * hit(0.55)))
G(1, "BrassKnuckles", W("attackSpeed"),
  Passive("Double Tap", "Every 3rd attack strikes its target again for 0.35x attack.", bp=ATTACKS / 3 * hit(0.35)))
G(1, "StreetFighterJacket", A("dodge"),
  Passive("Duck and Weave", "After it dodges, its next attack deals 110% more damage.", bp=DODGES * hit(1.1)))
G(1, "GangBandana", C("critChance", "energyGain"),
  Passive("Street Cred", "Each enemy it finishes gives it 10 energy.", bp=KILLS * energy(10)))
G(1, "ReinforcedCrowbar", W("critChance"),
  Passive("Pry Open", "Its first attack on each enemy breaks its armor 10% for 2 s.", bp=NEW_ENEMIES * debuff("ArmorBreak", 2, 0.1, focus=True)))
G(1, "VigilanteVest", A("damageReduction"),
  Passive("Step In", "When another hero drops below 50% HP (once per hero each wave), it Taunts for 3 s and gets Guard 30% for 3 s.", bp=ALLY_LOW * (price.buff("Taunt", 3) + buff("Guard", 3, 0.3))))
G(1, "CowseyesThrowingCards", W("critChance"),
  Passive("Stacked Deck", "When an enemy it hit falls, it gets 11% more crit chance for 4 s.",
          points=stat("critChance", 0.11, HIT_KILLS * 4 / 12)))
G(1, "CowseyesMask", A("critChance"),
  Passive("Center the Sight", "Its first crit each wave: Might 25% for 6 s.", bp=buff("Might", 6, 0.25)))
G(1, "CowseyesAdamantiumSai", W("critDamage"),
  Passive("Pin Down", "Its crits pin their target: Slowed 30% and Armor broken 10% for 2 s.",
          bp=CRITS * (debuff("Slow", 2, 0.3) + debuff("ArmorBreak", 2, 0.1, focus=True))),
  Ability("Snap Decision", "Three sai throws: 1.8x attack at the front enemy, 2.2x at the one with the least HP "
          "and 2.6x at the back one; each one hit Bleeds (8% of attack a second, 4 s).", 20,
          hit(6.6) + debuff("Bleed", 4, 0.08, enemies=3),
          "Three spinning sai streak out one after another, each leaving a red slash on its enemy."))

# ---------------------------------------------------------------- Act 2 · Bosspin
G(2, "TommyGun", W("attackSpeed"),
  Passive("Long Burst", "Every 5th attack sprays every enemy in place for 0.2x attack each.",
          bp=ATTACKS / 5 * hit(0.2, 3)))
G(2, "MafiaSuit", A("damageReduction"),
  Passive("Keep It Buttoned", "When it's hit (at most once every 6 s), that hit is halved.", bp=12 / 6 * heal(HIT_SIZE / 2)))
G(2, "GoldenWatch", C("attackSpeed", "energyGain"),
  Passive("On the Minute", "Every 12 s in a fight, it gains 8 energy.", bp=energy(8)))
G(2, "BodyguardVest", A("damageReduction"),
  Passive("Under the Jacket", "When another hero drops below 40% HP (once each a wave), that hero gets a Shield of "
          "6% of its max HP.", bp=0.3 * 60 * 0.06))
G(2, "EnforcersKnuckles", W("critDamage"),
  Passive("Shakedown", "It deals 30% more damage to Elites and Bosses.", points=stat("attack", 0.3, TOUGH)))
G(2, "SyndicateSignetRing", C("attack", "special"),
  Passive("Pay Up", "Each enemy it finishes gives every hero 3.5 energy.", bp=KILLS * energy(3.5, 4)))
G(2, "BosspinsWhiteSuit", A("damageReduction"),
  Passive("Untouchable Entrance", "At the start of each wave: a Shield of 8% of its max HP, and Guard 10% for 3 s.",
          bp=shield(0.08) + buff("Guard", 3, 0.1)))
G(2, "BosspinsDiamondRing", C("critChance", "critDamage"),
  Passive("Diamond Due", "Its ultimate breaks the armor of every enemy in place 10% for 4 s.",
          bp=debuff("ArmorBreak", 4, 0.1, enemies=3)))
G(2, "BosspinsEnergyCane", W("special"),
  Passive("Collect on Contact", "When an enemy it hit falls, it gains 8 energy and the enemy with the most HP takes 1.2x attack.", bp=HIT_KILLS * (energy(8) + hit(1.2))),
  Ability("Protection Racket", "He slams the cane down: every hero gets a Shield of 8% of its max HP, and every "
          "enemy in place is Sealed for 4 s (no specials).", 22,
          60 * 0.08 + debuff("Seal", 4, enemies=3),
          "The cane strikes the ground in a gold ring; diamond-bright shields close over the heroes."))

# ---------------------------------------------------------------- Act 3 · Cross Skeleton
G(3, "CombatKnife", W("critChance"),
  Passive("Find the Seam", "Its crits make the target Bleed (18% of attack a second, 4 s).", bp=CRITS * debuff("Bleed", 4, 0.18)))
G(3, "TacticalHelmet", A("damageReduction"),
  Passive("Radio Check", "Every 8 s it calls a target: the enemy with the most HP is Armor broken 12% for 3 s.",
          bp=12 / 8 * debuff("ArmorBreak", 3, 0.12)))
G(3, "RiotShield", C("damageReduction", "maxHp"),
  Passive("Visor Down", "It takes 8% less damage from ranged enemies.",
          points=stat("damageReduction", 0.08, RANGED_HITS)))
G(3, "CombatMedicPouch", C("maxHp", "energyGain"),
  Passive("Field Dressing", "While below 50% HP, it regenerates 1.2% of its max HP a second.", bp=heal(LOW * 12 * 0.012)))
G(3, "MercenaryAssaultRifle", W("attackSpeed"),
  Passive("Three-Round Burst", "Each attack has an 18% chance to fire three 0.35x attack shots at random enemies.", bp=ATTACKS * 0.18 * hit(0.35 * 3 * 0.9)))
G(3, "ReinforcedTacticalArmor", A("damageReduction"),
  Passive("Last Plate", "The first time each wave it drops below 30% HP, a plate breaks off and strikes the front "
          "enemy for 0.35x attack, and it gets Guard 15% for 3 s.", bp=hit(0.35) + buff("Guard", 3, 0.15),
          note="a guess: about once a round"))
G(3, "CrossSkeletonsSkullMask", C("attack", "critDamage"),
  Passive("Last Rites", "It deals 40% more damage to enemies below 40% HP.", points=stat("attack", 0.4, LOW_TARGETS)))
G(3, "CrossSkeletonsExoskeleton", A("attack"),
  Passive("Load-Bearing Frame", "Each hit it takes: 2% less damage taken until the wave ends (up to 10%).",
          points=stat("damageReduction", 0.07)))
G(3, "CrossSkeletonsPowerGauntlets", W("critDamage"),
  Passive("Redline", "At the start of each wave, its next 3 attacks deal 110% more damage.", bp=hit(3 * 1.1)),
  Ability("Bunker Buster", "He punches the ground: every enemy in place takes 0.8x attack and is Stunned for "
          "0.75 s, then the enemy with the most HP takes a 3x attack blow.", 25,
          hit(0.8, 3) + debuff("Stun", 0.75, enemies=3) + hit(3),
          "The gauntlets flare red; the punch cracks the ground in a blast, and a second blow lands with a flash."))

# ---------------------------------------------------------------- Act 4 · Jobmaster, Cold Soldier
G(4, "HydraRifle", W("critChance"),
  Passive("Tracer Paint", "Its first attack each wave breaks its target's armor 10% for 3.5 s.",
          bp=debuff("ArmorBreak", 3.5, 0.1, focus=True)))
G(4, "HydraCombatHelmet", A("damageReduction"),
  Passive("Dig In", "Below 50% HP: it takes 10% less damage.", points=stat("damageReduction", 0.1, LOW)))
G(4, "HydraBattleVest", A("energyGain"),
  Passive("Rally Plate", "When it uses its ultimate, it gets a Shield of 6% of its max HP.", bp=shield(0.06)))
G(4, "OfficersInsignia", C("energyGain", "special"),
  Passive("Chain of Command", "When another hero uses its ultimate, it gains 2.5 energy.", bp=OTHER_ULTS * energy(2.5)))
G(4, "HydraHeavyCannon", W("special"),
  Passive("Bore Charge", "Its ultimate also fires a shell: 0.4x attack to every enemy in place and 0.5x to the enemy with the most HP.", bp=hit(0.4, 3) + hit(0.5)))
G(4, "JobmastersSword", W("attackSpeed"),
  Passive("Parry", "When it's hit (at most once every 4 s), its next attack that lands Weakens its target 13% for "
          "2 s.", bp=12 / 4 * debuff("Weaken", 2, 0.13)))
G(4, "JobmastersShield", C("damageReduction", "dodge"),
  Passive("Counter Read", "After it dodges, it strikes the attacker for 1.3x attack and gets a Shield of 6% of its max HP.", bp=DODGES * (hit(1.3) + shield(0.06))))
G(4, "ColdSoldiersMask", C("critChance", "dodge"),
  Passive("Cold Start", "In the first 5 s of each wave: +10% crit chance and 6% faster attacks.", points=stat("critChance", 0.1, 5 / 12) + stat("attackSpeed", 0.06, 5 / 12)))
G(4, "ColdSoldiersBionicArm", W("attackSpeed"),
  Passive("Bullet Catch", "When a ranged enemy's shot lands, half the time the arm catches it: half damage, and it "
          "throws it back for 1.5x attack.", bp=HITS * RANGED_HITS * 0.5 * (HIT_SIZE / 2 * SELF_HEAL + hit(1.5))),
  Ability("Dead-Stop Piston", "He braces (a Shield of 10% of his max HP), then punches the front enemy for 3x "
          "attack and breaks its armor: Armor break 20% for 3 s.", 18,
          shield(0.1) + hit(3) + debuff("ArmorBreak", 3, 0.2, focus=True),
          "The arm's plates shift and whir and its red star glows; the piston punch sends rings out."))

# ---------------------------------------------------------------- Act 5 · Red Skeleton
G(5, "HydraEnergyPistol", W("energyGain"),
  Passive("Return Current", "Every 3rd attack gives it 2.5 energy.", bp=ATTACKS / 3 * energy(2.5)))
G(5, "ScientistsGoggles", C("critChance", "critDamage"),
  Passive("Weak Point", "Its attacks deal 20% more damage to enemies with a debuff.",
          points=0.2 * 0.5 * 0.55 * 100))
G(5, "ExperimentalCombatSuit", A("lifesteal"),
  Passive("Stress Test", "The first time each wave it drops below 60% HP, it gains 8 energy.", bp=energy(8)))
G(5, "EnergyCell", C("energyGain", "special"),
  Passive("Charge Ramp", "Each attack: +1% energy gain until the wave ends (up to 8%).",
          points=stat("energyGain", 0.052)))
G(5, "TesseractPoweredRifle", W("special"),
  Passive("Overexposed", "Every 5 s, the enemy with the most HP Burns (18% of attack a second, 4 s).", bp=12 / 5 * debuff("Burn", 4, 0.18)))
G(5, "SuperSoldierArmor", A("attackSpeed"),
  Passive("Powered Joints", "Each hit it takes: +3% attack speed until the wave ends (up to 9%).",
          points=stat("attackSpeed", 0.065)))
G(5, "SuperSoldierSerum", C("maxHp", "attack"),
  Passive("Second Wind Dose", "The first time each wave it drops below 50% HP: it heals 6% of its max HP and gets "
          "Haste 10% for 4 s.", bp=heal(0.06) + buff("Haste", 4, 0.1)))
G(5, "RedSkeletonsCommandCoat", A("energyGain"),
  Passive("Field Directive", "When it uses its ultimate, every other hero gets 6 energy.", bp=energy(6, 3)))
G(5, "TesseractFragment", W("energyGain"),
  Passive("Three Bright Faces", "Each attack: +5% damage until the wave ends (up to 20%).",
          points=stat("attack", 0.17)),
  Ability("Blue Room", "A cube of blue light opens over the battlefield: every enemy on the screen takes 2.5x "
          "attack and is Slowed 15% for 3 s.", 30,
          hit(2.5, price.SCREEN) + debuff("Slow", 3, 0.15, enemies=price.SCREEN),
          "A blue cube unfolds over the enemies, they flicker inside it, and it folds shut with a flash."))

# ---------------------------------------------------------------- Act 6 · Zapper, Rino
G(6, "SteelSledgehammer", W("critDamage"),
  Passive("Ringing Blow", "Its crits Stun their target for 0.4 s.", bp=CRITS * debuff("Stun", 0.4)))
G(6, "IndustrialHelmet", A("damageReduction"),
  Passive("Hard-Hat Reflex", "The first hit it takes each wave: Guard 10% for 4 s.", bp=buff("Guard", 4, 0.1)))
G(6, "ReinforcedSteelVest", A("damageReduction"),
  Passive("Angled Ribs", "Every hit it takes deals 0.14x its attack back to the attacker.", bp=HITS * hit(0.14)))
G(6, "HydraulicBracers", C("attack", "attackSpeed"),
  Passive("Pressure Release", "Each enemy it finishes: Haste 20% for 3 s.", bp=KILLS * buff("Haste", 3, 0.2)))
G(6, "SeismicHammer", W("critChance"),
  Passive("Tremor", "When an enemy it hit falls, a quake hits every enemy in place for 0.37x attack.", bp=HIT_KILLS * hit(0.37, 3)))
G(6, "ZappersInsulatedSuit", A("energyGain"),
  Passive("Ground Fault", "Every 5th hit it takes puts a random curse on the attacker for 3 s: Weaken 15%, Slow 20% or Blind 15%.", bp=HITS / 5 * curse([("Weaken", 0.15), ("Slow", 0.2), ("Blind", 0.15)], 3)))
G(6, "ZappersVibroGauntlets", W("attackSpeed"),
  Passive("Resonance", "For 5 s after it uses its ultimate, it attacks 21% faster.",
          points=stat("attackSpeed", 0.21, 5 / 12)))
G(6, "RinosHorn", A("attack"),
  Passive("Thick Hide", "The first hit it takes each wave deals half damage and gives it 12 energy.",
          bp=HIT_SIZE / 2 * SELF_HEAL + energy(12)))
G(6, "RinosArmoredExoskeleton", A("damageReduction"),
  Passive("Armor Plated", "It can't be Stunned or Slowed, and every 4th hit it takes gives it a Shield of 5% of its max HP.", bp=1.1 + IMMUNE_SLOW + HITS / 4 * shield(0.05), note="a guess: the stuns and Slows it avoids"),
  Ability("Spiked Plates", "For 5 s he Taunts and takes 30% less damage (Guard), and every hero sends 40% of the "
          "damage it takes back at its attacker (Reflect).", 25,
          0.4 * 5 + buff("Guard", 5, 0.3) + team("Reflect", 5, 0.4),
          "His plates slam shut and bristle with spikes; grey spikes flick up on every hero's outline."))

# ---------------------------------------------------------------- Act 7 · Condor, Gravelman, Electric
G(7, "ShockBaton", W("energyGain"),
  Passive("Static Build", "When any enemy falls, its next attack Seals its target for 1.2 s (no specials).", bp=TEAM_KILLS * debuff("Seal", 1.2)))
G(7, "InsulatedArmor", A("damageReduction"),
  Passive("Grounded", "It can't be Stunned.", bp=1.1, note="a guess: about 0.8 s of stun a round avoided"))
G(7, "HighVoltageCapacitor", C("energyGain", "critChance"),
  Passive("Peak Charge", "Its first crit each wave gives it 7 energy.", bp=energy(7)))
G(7, "ElectricalResistanceBoots", A("dodge"),
  Passive("Quick Step", "After it dodges: Haste 15% for 3 s.", bp=DODGES * buff("Haste", 3, 0.15)))
G(7, "CondorsFlightHelmet", A("critChance"),
  Passive("Dive Sight", "For 4 s after its ultimate: +12% crit chance.", points=stat("critChance", 0.12, 4 / 12)))
G(7, "GravelmansSandstoneFist", W("critChance"),
  Passive("Grit in the Eyes", "Each attack has a 20% chance to Blind its target 20% for 2 s.", bp=ATTACKS * 0.2 * debuff("Blind", 2, 0.2)))
G(7, "CondorsMechanicalWings", A("dodge"),
  Passive("Slipstream", "After it dodges, every hero gets Haste 9% for 3 s.", bp=DODGES * team("Haste", 3, 0.09)))
G(7, "GravelmansLivingSandCore", C("maxHp", "damageReduction"),
  Passive("Shifting Sands", "It regenerates 0.8% of its max HP a second.", bp=heal(12 * 0.008)))
G(7, "ElectricsLightningCore", C("attackSpeed", "special"),
  Passive("Arc Relay", "When any hero uses its ultimate, lightning jumps to three random enemies (one can be hit "
          "twice): 0.3x attack each.", bp=(OTHER_ULTS + 1) * hit(3 * 0.3 * 0.9)),
  Ability("Circuit Breaker", "The core discharges into the enemy with the most HP: 3.5x attack, and it's Sealed for "
          "4 s (no specials); every other hero gets 8 energy.", 20,
          hit(3.5) + debuff("Seal", 4) + energy(8, 3),
          "The core crackles; one thick yellow bolt slams the strongest enemy, and sparks jump back to the heroes."))

# ---------------------------------------------------------------- Act 8 · Stinger, Enigma, Dr. Squid
G(8, "RoboticClaw", W("critChance"),
  Passive("Grip Check", "Its first attack each wave Slows its target 20% for 2.5 s.",
          bp=debuff("Slow", 2.5, 0.2)))
G(8, "TitaniumPlating", A("damageReduction"),
  Passive("Panel Reset", "At the start of each wave and every 10 s, its panels reset: a Shield of 3% of its max HP.",
          bp=(1 + 12 / 10) * shield(0.03)))
G(8, "TargetingVisor", C("critChance", "attack"),
  Passive("Lock On", "Its first attack on each enemy is a crit.", bp=NEW_ENEMIES * 0.85 * hit(0.5)))
G(8, "RepairModule", C("maxHp", "lifesteal"),
  Passive("Salvage", "Each enemy it finishes heals it 5.5% of its max HP.", bp=KILLS * heal(0.055)))
G(8, "StingersArmoredSuit", A("damageReduction"),
  Passive("Carapace Snap", "Every 4th hit it takes deals 0.4x its attack back to the attacker and Slows it 10% for "
          "2 s.", bp=HITS / 4 * (hit(0.4) + debuff("Slow", 2, 0.1))))
G(8, "EnigmasHolographicProjector", C("dodge", "energyGain"),
  Passive("Mirror Trick", "After it dodges, the attacker gets a random curse for 3.5 s: Armor break 20%, Slow 25% or "
          "Moonless 20%.", bp=DODGES * curse([("ArmorBreak", 0.2), ("Slow", 0.25), ("Moonless", 0.2)], 3.5)))
G(8, "StingersMechanicalTail", W("lifesteal"),
  Passive("Nerve Drain", "Its crits Seal their target for 3 s (no specials) and heal it 3% of its max HP.",
          bp=CRITS * (debuff("Seal", 3) + heal(0.03))))
G(8, "EnigmasIllusionHelmet", A("dodge"),
  Passive("Wrong Silhouettes", "When it uses its ultimate, it ends one debuff on itself and dodges 10% more for 5 s.",
          points=stat("dodge", 0.1, 5 / 12), bp=CLEANSE))
G(8, "DrSquidsMechanicalArms", W("attackSpeed"),
  Passive("Extra Hands", "The first time it's hit each wave, it Taunts for 3 s and regenerates 2.5% of its max HP a "
          "second for 4 s.", bp=price.buff("Taunt", 3) + buff("Regen", 4, 0.025)),
  Ability("Four-Point Lock", "The four arms lash out: four 1.6x attack strikes, front and back in turn, and both "
          "enemies are Slowed 15% for 4 s.", 24, hit(6.4) + debuff("Slow", 4, 0.15, enemies=2),
          "Four steel arms shoot out, two slam each enemy, and the claws drag at them as they pull back."))

# ---------------------------------------------------------------- Act 9 · Hob, Green Imp, Mister Positive, the Symbiote
G(9, "OscorpPlasmaRifle", W("special"),
  Passive("Heat Sink", "Each enemy it finishes: +1% damage until the battle ends (up to 5%).", points=stat("attack", 0.045), note="about +4.5% on average over a battle"))
G(9, "InnerDemonMask", C("critDamage", "lifesteal"),
  Passive("Bared Teeth", "Below 50% HP: +8% crit chance.", points=stat("critChance", 0.08, LOW)))
G(9, "OscorpExperimentalArmor", A("damageReduction"),
  Passive("Reactive Lining", "Every 4th hit it takes ends a debuff on it and heals it 1.2% of its max HP.", bp=HITS / 4 * (heal(0.012) + CLEANSE), note="a guess: what ending a debuff is worth"))
G(9, "CorruptedEnergyCrystal", C("energyGain", "special"),
  Passive("Fault Line", "When another hero uses its ultimate, the enemy with the most HP takes 0.55x attack.", bp=OTHER_ULTS * hit(0.55)))
G(9, "HobsFlamingSword", W("critChance"),
  Passive("Wildfire", "Every 5th attack Burns its target (10% of attack a second, 4 s), and when a Burning enemy falls, every enemy in place Burns (10%, 3 s).", bp=ATTACKS / 5 * debuff("Burn", 4, 0.1) + BURNING_KILLS * debuff("Burn", 3, 0.1, enemies=3)))
G(9, "GreenImpsPumpkinBombs", W("special"),
  Passive("Three Mean Grins", "Its ultimate also throws three pumpkin bombs at random enemies, 0.9x attack each.",
          bp=hit(3 * 0.9 * 0.9)))
G(9, "MisterPositivesDarkEnergyBlade", W("lifesteal"),
  Passive("Negative Edge", "Its first attack on each enemy Weakens it 15% for 3 s.",
          bp=NEW_ENEMIES * debuff("Weaken", 3, 0.15)))
G(9, "GreenImpsGlider", C("attackSpeed", "dodge"),
  Passive("Pedal Down", "At the start of each wave: Haste 20% for 4 s and 8 energy.", bp=buff("Haste", 4, 0.2) + energy(8)),
  Ability("Buzzsaw Flyby", "The glider sweeps the line: 2x attack to every enemy in place, and the wearer rides the "
          "slipstream: Haste 20% for 3 s.", 20, hit(2, 3) + buff("Haste", 3, 0.2),
          "The glider screams across the line trailing buzzsaw blades, then swings back under the wearer in a green "
          "streak."))
G(9, "SymbiotesLivingArmor", A("lifesteal"),
  Passive("Feed and Cling", "It heals 4.5% of the damage it deals (lifesteal), and once a wave, when it would fall, it's left at 10% HP instead.", points=4.5 * LIFESTEAL, bp=FALL_SAVE, note="a guess: how often it saves the hero"),
  Ability("Black Graft", "Tendrils lash every enemy in place for 1.5x attack, then wrap the wearer: it heals 10% of "
          "its max HP and gets a Shield of 7%.", 20, hit(1.5, 3) + heal(0.1) + shield(0.07),
          "Black tendrils burst out of the armor, whip across the enemies and pull back around the wearer."))


# ---------------------------------------------------------------- checks and the doc
def read_gear():
    path = os.path.join(ROOT, "src", "ReplicatedStorage", "Features", "Gear", "GearDefinitions.luau")
    text = open(path, encoding="utf-8").read()
    out = {}
    for m in re.finditer(r'\t(\w+) = \{\n\t\tname = "([^"]+)",\n\t\tslot = "(\w+)",\n\t\trarity = "(\w+)",\n'
                         r'\t\tact = (\d),\n\t\tstats = \{([^}]*)\},\n(?:\t\tpassive = \{\n\t\t\tname = "([^"]+)")?', text):
        stats = {k: float(v) for k, v in re.findall(r"(\w+) = ([0-9.]+)", m.group(6))}
        out[m.group(1)] = {"name": m.group(2), "slot": m.group(3), "rarity": m.group(4), "act": int(m.group(5)),
                           "stats": stats, "passive": m.group(7), "ability": None}
    # Each piece's ability (its name and cooldown), inside the piece's entry.
    for m in re.finditer(r'\n\t(\w+) = \{\n(.*?)\n\t\},', text, re.S):
        a = re.search(r'\t\tability = \{\n\t\t\tname = "([^"]+)",\n\t\t\tcooldown = ([0-9.]+),', m.group(2))
        if a and m.group(1) in out:
            out[m.group(1)]["ability"] = (a.group(1), float(a.group(2)))
    return out


def pct(x):
    return f"{x * 100:.1f}".rstrip("0").rstrip(".") + "%"


def stats_text(item, rarity, scale=1.0):
    pts = RARITY_POINTS[rarity] * scale
    order = list(STAT_NAME)
    return ", ".join(f"+{pct(pts * w * POINT[s])} {STAT_NAME[s]}"
                     for s, w in sorted(item["stats"].items(), key=lambda kv: order.index(kv[0])))


def check(gear):
    problems = []
    if len(ITEMS) != len(gear) or {i["id"] for i in ITEMS} != set(gear):
        problems.append(f"the plan has {len(ITEMS)} pieces, the game {len(gear)}")
    for i in ITEMS:
        g = gear.get(i["id"])
        if not g:
            continue
        if g["act"] != i["act"]:
            problems.append(f"{i['id']}: act {i['act']} in the plan, {g['act']} in the game")
        if abs(sum(i["stats"].values()) - 1.3) > 1e-9:
            problems.append(f"{i['id']}: stat weights add to {sum(i['stats'].values())}")
        if g["stats"] != {k: float(v) for k, v in i["stats"].items()}:
            problems.append(f"{i['id']}: stats {g['stats']} in the game, {i['stats']} in the plan")
        if g["passive"] != i["passive"].name:
            problems.append(f"{i['id']}: passive {g['passive']!r} in the game, {i['passive'].name!r} in the plan")
        budget = RARITY_POINTS[g["rarity"]] * PASSIVE_SHARE
        r = i["passive"].points / budget
        if abs(r - 1) > TOLERANCE:
            problems.append(f"{i['id']}: passive {r:.2f} of its budget")
        if (g["rarity"] in ABILITY_BP) != (i["ability"] is not None):
            problems.append(f"{i['id']}: a {g['rarity']} piece {'needs' if i['ability'] is None else 'has'} an ability")
        if i["ability"]:
            a = i["ability"]
            if g["ability"] != (a.name, float(a.cooldown)):
                problems.append(f"{i['id']}: ability {g['ability']!r} in the game, {(a.name, a.cooldown)!r} in the plan")
            ra = a.bp / (ABILITY_BP[g["rarity"]] * a.cooldown / 12)
            if abs(ra - 1) > TOLERANCE:
                problems.append(f"{i['id']}: ability {ra:.2f} of its budget")
    return problems


def doc_items(gear):
    out = []
    for act, title in ACTS.items():
        out += [f"### Act {act} · {title}", "",
                "| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |", "|---|---|---|---|---|---|"]
        for i in (i for i in ITEMS if i["act"] == act):
            g, p = gear[i["id"]], i["passive"]
            budget = RARITY_POINTS[g["rarity"]] * PASSIVE_SHARE
            name = g["name"] + (" ★" if i["ability"] else "")
            note = f" ({p.note})" if p.note else ""
            out.append(f"| {name} | {g['slot']} | {g['rarity']} | {stats_text(i, g['rarity'])} | **{p.name}.** "
                       f"{p.text} | {p.points:.1f} of {budget:g}{note} |")
        out.append("")
    return out


def doc_abilities(gear):
    out = []
    for i in (i for i in ITEMS if i["ability"]):
        g, a = gear[i["id"]], i["ability"]
        budget = ABILITY_BP[g["rarity"]] * a.cooldown / 12
        out += [f"#### {g['name']}: {a.name}", "",
                f"- **What it does at best S:** {a.text} Cooldown {a.cooldown:g} s.",
                f"- **Price:** {a.bp:.1f} BP of {budget:.1f} ({ABILITY_BP[g['rarity']]:g} BP a round over its "
                f"cooldown).",
                f"- **Look:** {a.look}", ""]
    return out


def doc_coverage(gear):
    counts = {s: {"Weapon": 0, "Armor": 0, "Accessory": 0} for s in STAT_NAME}
    for i in ITEMS:
        for s in i["stats"]:
            counts[s][gear[i["id"]]["slot"]] += 1
    out = ["| Stat | Weapons | Armor | Accessories | Pieces | Before |", "|---|---|---|---|---|---|"]
    before = {"attack": 41, "maxHp": 34, "attackSpeed": 20, "critChance": 24, "damageReduction": 20,
              "energyGain": 23}
    for s, c in counts.items():
        out.append(f"| {STAT_NAME[s]} | {c['Weapon']} | {c['Armor']} | {c['Accessory']} | {sum(c.values())} | "
                   f"{before.get(s, 0)} |")
    return out


ROUND = 12 * (1 + 0.15 * 0.5) + 12 + 12 / POINTS_PER_BP  # a Rare hero's damage a round, in BP (kits.py)


def set_index(rarity, level=0):
    """A Rare hero's damage a round in a full set of one rarity at best S, against the same hero bare."""
    pts = RARITY_POINTS[rarity] * (1 + 0.1 * level)
    offense = 2.1 * pts / 100  # attack from the weapon, and about 1.1 points in 1.9 of the rest that attack
    passives = 3 * RARITY_POINTS[rarity] * PASSIVE_SHARE / POINTS_PER_BP
    abilities = 3 * ABILITY_BP.get(rarity, 0)
    return (ROUND + passives + abilities) * (1 + offense) / ROUND


def doc_sets():
    out = ["| Full set (3 pieces at best S) | At +0 | At +10 | Of that, passives and abilities |", "|---|---|---|---|"]
    for r in ("Rare", "Epic", "Legendary", "Mythic"):
        extra = (3 * RARITY_POINTS[r] * PASSIVE_SHARE / POINTS_PER_BP + 3 * ABILITY_BP.get(r, 0)) / ROUND
        out.append(f"| {r} | {set_index(r):.2f}x | {set_index(r, 10):.2f}x | +{extra * 100:.0f}% of a round |")
    return out


def write_doc(gear):
    path = os.path.join(ROOT, "docs", "GEAR_PLAN.md")
    text = open(path, encoding="utf-8").read()
    for tag, lines in (("ITEMS", doc_items(gear)), ("ABILITIES", doc_abilities(gear)),
                       ("COVERAGE", doc_coverage(gear)), ("SETS", doc_sets())):
        start, end = f"<!-- {tag} START -->", f"<!-- {tag} END -->"
        block = start + "\n\n" + "\n".join(lines).rstrip() + "\n\n" + end
        text, n = re.subn(re.escape(start) + r".*?" + re.escape(end), lambda _: block, text, flags=re.S)
        if n != 1:
            raise SystemExit(f"docs/GEAR_PLAN.md has no {tag} markers")
    open(path, "w", encoding="utf-8", newline="\n").write(text)


if __name__ == "__main__":
    gear = read_gear()
    if len(sys.argv) > 1 and sys.argv[1] == "doc":
        write_doc(gear)
    misses = check(gear)
    ratios = [i["passive"].points / (RARITY_POINTS[gear[i["id"]]["rarity"]] * PASSIVE_SHARE) for i in ITEMS]
    print(f"{len(ITEMS)} pieces, passives at {min(ratios):.2f} to {max(ratios):.2f} of budget; "
          f"{len(misses)} problems")
    for m in misses:
        print("  " + m)
