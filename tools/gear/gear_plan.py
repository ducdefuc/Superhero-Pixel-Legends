"""Claude's plan for the gear pieces (story Act 1's 80, story Act 2's 80, story Act 3's 80, the 40 Boss Rush pieces,
the 30 Origin Boss pieces, the 18 World Boss pieces and the 20 Raid pieces, planned in RD2): their stats, their passives and the
Mythic pieces' abilities (docs/GEAR_PLAN.md). The owner took the gear design off Codex and gave it to Claude on 2026-12-12.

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
BURN_COST = 0.045  # max HP a front hero loses to Burns and Poisons a round, where the enemies use them
BACK_DAMAGE = 0.2  # share of a front hero's damage taken that a damage dealer behind it takes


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


def G(act, gear_id, stats, passive, ability=None, boss=None, origin=None, planned=None, story=1):
    """`act` is a story piece's chapter, in the story act `story`. `act` 0 is a boss's piece: `boss` says which Boss Rush, Origin Boss or World Boss boss drops it, and `origin` is
    an Origin Boss piece's origin (its passive is 1.25x on a hero of that origin). `planned` is (name, slot, rarity) for
    a piece designed but not in GearDefinitions yet: it's checked against its budget but not against the game."""
    ITEMS.append({"act": act, "id": gear_id, "stats": stats, "passive": passive, "ability": ability, "boss": boss,
                  "origin": origin, "planned": planned, "story": story})


ACTS = {1: "Cowseye", 2: "Bosspin", 3: "Cross Skeleton", 4: "Jobmaster, Cold Soldier", 5: "Red Skeleton",
        6: "Zapper, Rino", 7: "Condor, Gravelman, Electric", 8: "Stinger, Enigma, Dr. Squid",
        9: "Mister Positive, the Symbiote", 10: "Reptile, Hob, Green Imp"}
# Boss Rush (act 0, owner 2026-12-13): its ten bosses in order, four pieces each (three Secret, one Divine).
BOSS_RUSH = ["Teflan", "Hargender", "Gameon", "Ezzon", "Nezzran", "Onege", "Zyraan", "Tiamout", "Scataan", "Arish"]

# Origin Boss (docs/ORIGIN_BOSS.md, owner 2026-12-14): six bosses, one per origin, five pieces each (three Legendary, one
# Mythic, one Secret). Anyone can wear them; on a hero of the piece's origin its passive's strengths are 1.25x (decided
# 4), so they're priced at budget without the bonus. Built in batch O5.
ORIGIN_BOSSES = {"Dormama": "Mystic", "Xu Wenxu": "Skill", "The Creator": "Tech", "Odin": "Cosmic",
                 "Mister Wicked": "Mutant", "Elevated Evolusionary": "Science"}
ORIGIN_BONUS = 1.25

# World Boss (docs/WORLD_BOSS.md, owner 2026-12-14): three rotating bosses, six pieces each (two Legendary weapons, two
# Mythic armors, two Secret accessories), from their loot bags. Anyone can wear them, with no origin bonus. Designed in
# batch W2, implemented in W6.
WORLD_BOSSES = ["Galaxus", "Infinity", "The Above All"]

# A piece's stats (owner, 2026-12-22): one more for each rarity, a fixed main stat and random extra ones, worth
# STAT_TOTAL times its points in all: 1.3 as when every piece had two, and a little more from Legendary up, so an average
# full set still gives the POWER it did (measured in Studio, 2026-12-22). The numbers are GearConfig's.
STAT_TOTAL = {"Rare": 1.3, "Epic": 1.3, "Legendary": 1.35, "Mythic": 1.37, "Secret": 1.44, "Divine": 1.39}
STAT_COUNT = {"Rare": 1, "Epic": 2, "Legendary": 3, "Mythic": 4, "Secret": 5, "Divine": 6}
MAIN_SHARE = {"Rare": 1, "Epic": 0.75, "Legendary": 0.6, "Mythic": 0.5, "Secret": 0.45, "Divine": 0.4}
FAVORED_WEIGHT = 3
EXTRA_POOL = {
    "Weapon": ["maxHp", "attackSpeed", "critChance", "critDamage", "energyGain", "special", "lifesteal"],
    "Armor": ["attack", "attackSpeed", "critChance", "energyGain", "lifesteal", "damageReduction", "dodge"],
    "Accessory": ["attack", "maxHp", "attackSpeed", "critChance", "critDamage", "energyGain", "special", "lifesteal",
                  "damageReduction", "dodge"],
}


def S(main, favored=None, always=False):
    """A piece's main stat, the extra stat it rolls most often (none for a Rare piece, which has no extras), and
    whether it always rolls that one (a passive that needs a dodge)."""
    return {"main": main, "favored": favored, "always": always}


# A weapon's main stat is attack and an armor's max HP.
W = lambda favored=None, always=False: S("attack", favored, always)  # noqa: E731
A = lambda favored=None, always=False: S("maxHp", favored, always)  # noqa: E731

# ---------------------------------------------------------------- Act 1 · Cowseye
G(1, "BaseballBat", W(),
  Passive("Sweet Spot", "Each attack has a 20% chance to deal 55% more damage.", bp=ATTACKS * 0.2 * hit(0.55)))
G(1, "StreetFighterJacket", S("dodge"),
  Passive("Duck and Weave", "After it dodges, its next attack deals 110% more damage.", bp=DODGES * hit(1.1)))
G(1, "GangBandana", S("critChance"),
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
G(2, "TommyGun", W(),
  Passive("Long Burst", "Every 5th attack sprays every enemy in place for 0.2x attack each.",
          bp=ATTACKS / 5 * hit(0.2, 3)))
G(2, "MafiaSuit", A(),
  Passive("Keep It Buttoned", "When it's hit (at most once every 6 s), that hit is halved.", bp=12 / 6 * heal(HIT_SIZE / 2)))
G(2, "GoldenWatch", S("attackSpeed"),
  Passive("On the Minute", "Every 12 s in a fight, it gains 8 energy.", bp=energy(8)))
G(2, "EnforcersKnuckles", W("critDamage"),
  Passive("Shakedown", "It deals 30% more damage to Elites and Bosses.", points=stat("attack", 0.3, TOUGH)))
G(2, "SyndicateSignetRing", S("attack", "special"),
  Passive("Pay Up", "Each enemy it finishes gives every hero 3.5 energy.", bp=KILLS * energy(3.5, 4)))
G(2, "BosspinsWhiteSuit", A("damageReduction"),
  Passive("Untouchable Entrance", "At the start of each wave: a Shield of 8% of its max HP, and Guard 10% for 3 s.",
          bp=shield(0.08) + buff("Guard", 3, 0.1)))
G(2, "BosspinsDiamondRing", S("critChance", "critDamage"),
  Passive("Diamond Due", "Its ultimate breaks the armor of every enemy in place 10% for 4 s.",
          bp=debuff("ArmorBreak", 4, 0.1, enemies=3)))
G(2, "BosspinsEnergyCane", W("special"),
  Passive("Collect on Contact", "When an enemy it hit falls, it gains 8 energy and the enemy with the most HP takes 1.2x attack.", bp=HIT_KILLS * (energy(8) + hit(1.2))),
  Ability("Protection Racket", "He slams the cane down: every hero gets a Shield of 8% of its max HP, and every "
          "enemy in place is Sealed for 4 s (no specials).", 22,
          60 * 0.08 + debuff("Seal", 4, enemies=3),
          "The cane strikes the ground in a gold ring; diamond-bright shields close over the heroes."))

# ---------------------------------------------------------------- Act 3 · Cross Skeleton
G(3, "CombatKnife", W(),
  Passive("Find the Seam", "Its crits make the target Bleed (18% of attack a second, 4 s).", bp=CRITS * debuff("Bleed", 4, 0.18)))
G(3, "TacticalHelmet", A(),
  Passive("Radio Check", "Every 8 s it calls a target: the enemy with the most HP is Armor broken 12% for 3 s.",
          bp=12 / 8 * debuff("ArmorBreak", 3, 0.12)))
G(3, "CombatMedicPouch", S("maxHp"),
  Passive("Field Dressing", "While below 50% HP, it regenerates 1.2% of its max HP a second.", bp=heal(LOW * 12 * 0.012)))
G(3, "MercenaryAssaultRifle", W("attackSpeed"),
  Passive("Three-Round Burst", "Each attack has an 18% chance to fire three 0.35x attack shots at random enemies.", bp=ATTACKS * 0.18 * hit(0.35 * 3 * 0.9)))
G(3, "ReinforcedTacticalArmor", A("damageReduction"),
  Passive("Last Plate", "The first time each wave it drops below 30% HP, a plate breaks off and strikes the front "
          "enemy for 0.35x attack, and it gets Guard 15% for 3 s.", bp=hit(0.35) + buff("Guard", 3, 0.15),
          note="a guess: about once a round"))
G(3, "CrossSkeletonsSkullMask", S("attack", "critDamage"),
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
G(4, "HydraRifle", W(),
  Passive("Tracer Paint", "Its first attack each wave breaks its target's armor 10% for 3.5 s.",
          bp=debuff("ArmorBreak", 3.5, 0.1, focus=True)))
G(4, "HydraBattleVest", A(),
  Passive("Rally Plate", "When it uses its ultimate, it gets a Shield of 6% of its max HP.", bp=shield(0.06)))
G(4, "OfficersInsignia", S("energyGain"),
  Passive("Chain of Command", "When another hero uses its ultimate, it gains 2.5 energy.", bp=OTHER_ULTS * energy(2.5)))
G(4, "HydraHeavyCannon", W("special"),
  Passive("Bore Charge", "Its ultimate also fires a shell: 0.4x attack to every enemy in place and 0.5x to the enemy with the most HP.", bp=hit(0.4, 3) + hit(0.5)))
G(4, "JobmastersSword", W("attackSpeed"),
  Passive("Parry", "When it's hit (at most once every 4 s), its next attack that lands Weakens its target 13% for "
          "2 s.", bp=12 / 4 * debuff("Weaken", 2, 0.13)))
G(4, "JobmastersShield", S("damageReduction", "dodge", always=True),
  Passive("Counter Read", "After it dodges, it strikes the attacker for 1.3x attack and gets a Shield of 6% of its max HP.", bp=DODGES * (hit(1.3) + shield(0.06))))
G(4, "ColdSoldiersMask", S("critChance", "dodge"),
  Passive("Cold Start", "In the first 5 s of each wave: +10% crit chance and 6% faster attacks.", points=stat("critChance", 0.1, 5 / 12) + stat("attackSpeed", 0.06, 5 / 12)))
G(4, "ColdSoldiersBionicArm", W("attackSpeed"),
  Passive("Bullet Catch", "When a ranged enemy's shot lands, half the time the arm catches it: half damage, and it "
          "throws it back for 1.5x attack.", bp=HITS * RANGED_HITS * 0.5 * (HIT_SIZE / 2 * SELF_HEAL + hit(1.5))),
  Ability("Dead-Stop Piston", "He braces (a Shield of 10% of his max HP), then punches the front enemy for 3x "
          "attack and breaks its armor: Armor break 20% for 3 s.", 18,
          shield(0.1) + hit(3) + debuff("ArmorBreak", 3, 0.2, focus=True),
          "The arm's plates shift and whir and its red star glows; the piston punch sends rings out."))

# ---------------------------------------------------------------- Act 5 · Red Skeleton
G(5, "HydraEnergyPistol", W(),
  Passive("Return Current", "Every 3rd attack gives it 2.5 energy.", bp=ATTACKS / 3 * energy(2.5)))
G(5, "ScientistsGoggles", S("critChance"),
  Passive("Weak Point", "Its attacks deal 20% more damage to enemies with a debuff.",
          points=0.2 * 0.5 * 0.55 * 100))
G(5, "ExperimentalCombatSuit", A(),
  Passive("Stress Test", "The first time each wave it drops below 60% HP, it gains 8 energy.", bp=energy(8)))
G(5, "TesseractPoweredRifle", W("special"),
  Passive("Overexposed", "Every 5 s, the enemy with the most HP Burns (18% of attack a second, 4 s).", bp=12 / 5 * debuff("Burn", 4, 0.18)))
G(5, "SuperSoldierArmor", A("attackSpeed"),
  Passive("Powered Joints", "Each hit it takes: +3% attack speed until the wave ends (up to 9%).",
          points=stat("attackSpeed", 0.065)))
G(5, "SuperSoldierSerum", S("maxHp", "attack"),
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
G(6, "SteelSledgehammer", W(),
  Passive("Ringing Blow", "Its crits Stun their target for 0.4 s.", bp=CRITS * debuff("Stun", 0.4)))
G(6, "ReinforcedSteelVest", A(),
  Passive("Angled Ribs", "Every hit it takes deals 0.14x its attack back to the attacker.", bp=HITS * hit(0.14)))
G(6, "HydraulicBracers", S("attack"),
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
G(7, "ShockBaton", W(),
  Passive("Static Build", "When any enemy falls, its next attack Seals its target for 1.2 s (no specials).", bp=TEAM_KILLS * debuff("Seal", 1.2)))
G(7, "InsulatedArmor", A(),
  Passive("Grounded", "It can't be Stunned.", bp=1.1, note="a guess: about 0.8 s of stun a round avoided"))
G(7, "HighVoltageCapacitor", S("energyGain"),
  Passive("Peak Charge", "Its first crit each wave gives it 7 energy.", bp=energy(7)))
G(7, "CondorsFlightHelmet", A("critChance"),
  Passive("Dive Sight", "For 4 s after its ultimate: +12% crit chance.", points=stat("critChance", 0.12, 4 / 12)))
G(7, "GravelmansSandstoneFist", W("critChance"),
  Passive("Grit in the Eyes", "Each attack has a 20% chance to Blind its target 20% for 2 s.", bp=ATTACKS * 0.2 * debuff("Blind", 2, 0.2)))
G(7, "CondorsMechanicalWings", A("dodge", always=True),
  Passive("Slipstream", "After it dodges, every hero gets Haste 9% for 3 s.", bp=DODGES * team("Haste", 3, 0.09)))
G(7, "GravelmansLivingSandCore", S("maxHp", "damageReduction"),
  Passive("Shifting Sands", "It regenerates 0.8% of its max HP a second.", bp=heal(12 * 0.008)))
G(7, "ElectricsLightningCore", S("attackSpeed", "special"),
  Passive("Arc Relay", "When any hero uses its ultimate, lightning jumps to three random enemies (one can be hit "
          "twice): 0.3x attack each.", bp=(OTHER_ULTS + 1) * hit(3 * 0.3 * 0.9)),
  Ability("Circuit Breaker", "The core discharges into the enemy with the most HP: 3.5x attack, and it's Sealed for "
          "4 s (no specials); every other hero gets 8 energy.", 20,
          hit(3.5) + debuff("Seal", 4) + energy(8, 3),
          "The core crackles; one thick yellow bolt slams the strongest enemy, and sparks jump back to the heroes."))

# ---------------------------------------------------------------- Act 8 · Stinger, Enigma, Dr. Squid
G(8, "RoboticClaw", W(),
  Passive("Grip Check", "Its first attack each wave Slows its target 20% for 2.5 s.",
          bp=debuff("Slow", 2.5, 0.2)))
G(8, "TitaniumPlating", A(),
  Passive("Panel Reset", "At the start of each wave and every 10 s, its panels reset: a Shield of 3% of its max HP.",
          bp=(1 + 12 / 10) * shield(0.03)))
G(8, "TargetingVisor", S("critChance"),
  Passive("Lock On", "Its first attack on each enemy is a crit.", bp=NEW_ENEMIES * 0.85 * hit(0.5)))
G(8, "StingersArmoredSuit", A("damageReduction"),
  Passive("Carapace Snap", "Every 4th hit it takes deals 0.4x its attack back to the attacker and Slows it 10% for "
          "2 s.", bp=HITS / 4 * (hit(0.4) + debuff("Slow", 2, 0.1))))
G(8, "EnigmasHolographicProjector", S("dodge", "energyGain"),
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

# ---------------------------------------------------------------- Act 9 · Mister Positive and the Symbiote: Chinatown
G(9, "InnerDemonMask", S("critDamage"),
  Passive("Bared Teeth", "Below 50% HP: +8% crit chance.", points=stat("critChance", 0.08, LOW)))
G(9, "CorruptedEnergyCrystal", S("energyGain", "special"),
  Passive("Fault Line", "When another hero uses its ultimate, the enemy with the most HP takes 0.55x attack.", bp=OTHER_ULTS * hit(0.55)))
G(9, "MisterPositivesDarkEnergyBlade", W("lifesteal"),
  Passive("Negative Edge", "Its first attack on each enemy Weakens it 15% for 3 s.",
          bp=NEW_ENEMIES * debuff("Weaken", 3, 0.15)))
G(9, "SymbiotesLivingArmor", A("lifesteal"),
  Passive("Feed and Cling", "It heals 4.5% of the damage it deals (lifesteal), and once a wave, when it would fall, it's left at 10% HP instead.", points=4.5 * LIFESTEAL, bp=FALL_SAVE, note="a guess: how often it saves the hero"),
  Ability("Black Graft", "Tendrils lash every enemy in place for 1.5x attack, then wrap the wearer: it heals 10% of "
          "its max HP and gets a Shield of 7%.", 20, hit(1.5, 3) + heal(0.1) + shield(0.07),
          "Black tendrils burst out of the armor, whip across the enemies and pull back around the wearer."))
# The chapter split (owner, 2026-12-24): chapter 9 had two places and became chapters 9 and 10. These are new.
G(9, "InnerDemonsDao", W(),
  Passive("Masked Rush", "Its first attack each wave also cuts every other enemy in place: 0.55x attack each.",
          bp=hit(0.55, 2)))
G(9, "InnerDemonSuit", A(),
  Passive("No Witnesses", "Each enemy it finishes gives it Guard 16% for 3 s.", bp=KILLS * buff("Guard", 3, 0.16)))
G(9, "DemonMaskStaff", W("critChance"),
  Passive("Hollow Eyes", "Its crits leave their target in Despair for 1.6 s (25% less damage, and its special charges at "
          "half speed).", bp=CRITS * debuff("Despair", 1.6)))
G(9, "MisterPositivesSuit", A("attack"),
  Passive("Light and Dark", "Above 50% HP, it deals 10% more damage. Below 50% HP, it takes 8% less damage.",
          points=stat("attack", 0.1, 1 - LOW) + stat("damageReduction", 0.08, LOW)))

# ---------------------------------------------------------------- Act 10 · Hob, Reptile and Green Imp: Oscorp
G(10, "OscorpPlasmaRifle", W(),
  Passive("Heat Sink", "Each enemy it finishes: +1% damage until the battle ends (up to 5%).", points=stat("attack", 0.045), note="about +4.5% on average over a battle"))
G(10, "OscorpExperimentalArmor", A(),
  Passive("Reactive Lining", "Every 4th hit it takes ends a debuff on it and heals it 1.2% of its max HP.", bp=HITS / 4 * (heal(0.012) + CLEANSE), note="a guess: what ending a debuff is worth"))
G(10, "HobsFlamingSword", W("critChance"),
  Passive("Wildfire", "Every 5th attack Burns its target (10% of attack a second, 4 s), and when a Burning enemy falls, every enemy in place Burns (10%, 3 s).", bp=ATTACKS / 5 * debuff("Burn", 4, 0.1) + BURNING_KILLS * debuff("Burn", 3, 0.1, enemies=3)))
G(10, "GreenImpsPumpkinBombs", W("special"),
  Passive("Three Mean Grins", "Its ultimate also throws three pumpkin bombs at random enemies, 0.9x attack each.",
          bp=hit(3 * 0.9 * 0.9)))
G(10, "GreenImpsGlider", S("attackSpeed", "dodge"),
  Passive("Pedal Down", "At the start of each wave: Haste 20% for 4 s and 8 energy.", bp=buff("Haste", 4, 0.2) + energy(8)),
  Ability("Buzzsaw Flyby", "The glider sweeps the line: 2x attack to every enemy in place, and the wearer rides the "
          "slipstream: Haste 20% for 3 s.", 20, hit(2, 3) + buff("Haste", 3, 0.2),
          "The glider screams across the line trailing buzzsaw blades, then swings back under the wearer in a green "
          "streak."))
# Added after the sheet (owner, 2026-12-13: an Epic armor for the last chapter, its own picture).
G(10, "ReptilesScalyPlate", A("damageReduction"),
  Passive("Shed Skin", "The first time each wave it drops below 50% HP, it sheds its outer scales: it ends one debuff "
          "on itself and gets a Shield of 3% of its max HP and Guard 10% for 3 s.",
          bp=CLEANSE + shield(0.03) + buff("Guard", 3, 0.1)))
# New with the chapter split (owner, 2026-12-24).
G(10, "OscorpKeycard", S("dodge"),
  Passive("Slip Past Security", "Each attack it dodges gives it 7 energy.", bp=DODGES * energy(7)))
G(10, "GreenImpsSerum", S("attack", "critDamage"),
  Passive("Mad Genius", "It deals 13% more damage, but takes 8% more damage.",
          points=stat("attack", 0.13) - stat("damageReduction", 0.08, BACK_DAMAGE),
          note="priced on a damage dealer, who takes a fifth of what a front hero does"))


# ---------------------------------------------------------------- Boss Rush (act 0)
# The owner's 40 Boss Rush pieces (2026-12-13), three Secret and one Divine per boss; Claude's passives
# and abilities (which piece is Divine is Claude's pick).
# Teflan
G(0, "MeridianRiftLance", W("special"),
  Passive("Rift Line", 'Every 4th attack pierces the line: 0.9x attack to every enemy behind its target. It also gives +4% attack.', bp=ATTACKS / 4 * hit(0.9, 1.5), points=stat("attack", 0.04)),
  Ability("Meridian Cut", "The lance tears a rift through the line: 1.4x attack to every enemy in place, and they're Armor broken 15% for 4 s.", 18,
          hit(1.4, 3) + debuff("ArmorBreak", 4, 0.15, enemies=3),
          'A pink meridian line splits the ground under the enemies and bursts up along its length.'), boss="Teflan")
G(0, "ContinentalAtlasCarapace", A("damageReduction"),
  Passive("Plate Tectonics", 'Each hit it takes: 2% less damage taken until the wave ends (up to 12%), and every 8th hit gives it a Shield of 3% of its max HP. It also gives +2% max HP.', points=stat("maxHp", 0.02) + stat("damageReduction", 0.085), bp=HITS / 8 * shield(0.03)),
  Ability("Continental Shelf", 'The carapace spreads its map over the team: every hero gets a Shield of 8% of its max HP and Guard 15% for 4 s.', 19,
          60 * 0.08 + team("Guard", 4, 0.15),
          'Glowing continents slide off the carapace and settle over each hero as plates.'), boss="Teflan")
G(0, "WorldlineSeveranceCannon", W("critDamage"),
  Passive("Severed Worldline", 'Its crits fire a severance beam: 0.9x attack to every enemy in place.', bp=CRITS * hit(0.9, 3)),
  Ability("Worldline Severance", 'The cannon charges and fires across the screen: every enemy on it takes 1.9x attack and is Weakened 20% for 4 s.', 26,
          hit(1.9, price.SCREEN) + debuff("Weaken", 4, 0.2, enemies=price.SCREEN),
          'The barrel glows white-pink and a beam cuts the whole screen in two.'), boss="Teflan")
G(0, "AbsoluteCosmosAstrolabe", S("critChance", "special"),
  Passive("Star Chart", 'At the start of each wave it charts the stars: every hero gets Might 8% for 6 s, and the enemy with the most HP is Armor broken 12% for 5 s.', bp=team("Might", 6, 0.08) + debuff("ArmorBreak", 5, 0.12, focus=True)),
  Ability("Absolute Cosmos", 'The astrolabe turns the cosmos: every enemy on the screen takes 2.2x attack, and every hero gets 5 energy and Haste 15% for 5 s.', 32,
          hit(2.2, price.SCREEN) + energy(5, 4) + team("Haste", 5, 0.15),
          'The rings of the astrolabe spin out over the field; stars rain on the enemies and orbit the heroes.'), boss="Teflan")
# Hargender
G(0, "AstralAxisHalberd", W("critDamage"),
  Passive("Axis Sweep", 'Each attack has a 15% chance to sweep every enemy in place for 0.7x attack. It also gives +5% attack.', bp=ATTACKS * 0.15 * hit(0.7, 3), points=stat("attack", 0.05)),
  Ability("Polar Alignment", 'The halberd aligns the poles: 2.4x attack to the front enemy and 2.4x to the back one, both Slowed 20% for 3 s.', 16,
          hit(4.8) + debuff("Slow", 3, 0.2, enemies=2),
          'The halberd spins on its axis; a gold pole of light slams down on the front enemy, then the back one.'), boss="Hargender")
G(0, "WorldMetricAegis", A("damageReduction"),
  Passive("Measured Guard", "When it's hit (at most once every 5 s), that hit is halved and it gets Guard 15% for 2 s. It also gives +3% max HP.", bp=12 / 5 * (heal(HIT_SIZE / 2) + buff("Guard", 2, 0.15)), points=stat("maxHp", 0.03)),
  Ability("World Metric", 'It measures the whole battlefield: every hero gets a Shield of 10% of its max HP, and every enemy in place is Weakened 15% for 4 s.', 22,
          60 * 0.1 + debuff("Weaken", 4, 0.15, enemies=3),
          'A grid of gold lines unrolls over the field; it hardens around the heroes and weighs on the enemies.'), boss="Hargender")
G(0, "InfiniteCoordinateEngine", S("attackSpeed", "special"),
  Passive("Coordinate Lock", 'Every 6 s it locks coordinates: the enemy with the most HP takes 1.2x attack and is Armor broken 12% for 3 s.', bp=12 / 6 * (hit(1.2) + debuff("ArmorBreak", 3, 0.12, focus=True))),
  Ability("Infinite Grid", 'A grid of light drops over the screen: every enemy on it takes 1.8x attack and is Slowed 15% for 3 s.', 20,
          hit(1.8, price.SCREEN) + debuff("Slow", 3, 0.15, enemies=price.SCREEN),
          'Crosshairs blink over every enemy, then a gold grid falls and locks them in its squares.'), boss="Hargender")
G(0, "AbsoluteMeasureOfCreation", W("attackSpeed"),
  Passive("Measure of All", 'Each attack: +3% damage until the wave ends (up to 24%), and every 5th attack also strikes the enemy behind its target for 0.5x attack.', points=stat("attack", 0.2), bp=ATTACKS / 5 * hit(0.5), note="about +20% on average over a wave"),
  Ability("Measure of Creation", 'It measures out creation: every enemy on the screen takes 2.5x attack, the one with the most HP 2.5x more, and the wearer gets Might 30% for 6 s.', 26,
          hit(2.5, price.SCREEN) + hit(2.5) + buff("Might", 6, 0.3),
          'A ruler of light the width of the screen comes down on the enemies, then marks the biggest twice.'), boss="Hargender")
# Gameon
G(0, "WorldHarvesterGlaive", W("lifesteal"),
  Passive("Reaping Arc", 'Its attacks on enemies below 40% HP deal 35% more damage and heal it 2% of its max HP. It also gives +3% attack.', points=stat("attack", 0.03) + stat("attack", 0.35, LOW_TARGETS), bp=ATTACKS * LOW_TARGETS * heal(0.02)),
  Ability("Planet Harvest", 'The glaive reaps the line: 1.5x attack to every enemy in place, then it heals 12% of its max HP.', 16,
          hit(1.5, 3) + heal(0.12),
          'The glaive swings a burning crescent across the line, and golden motes drift back into the wearer.'), boss="Gameon")
G(0, "SingularityCrucible", S("special", "energyGain"),
  Passive("Crucible Melt", 'When any enemy falls, the crucible flares: the enemy with the most HP Burns (35% of attack a second, 4 s).', bp=TEAM_KILLS * debuff("Burn", 4, 0.35)),
  Ability("Singularity Forge", 'The crucible collapses on the enemy with the most HP: 5x attack, then it bursts over every enemy in place: they Burn (40% of attack a second, 4 s).', 21,
          hit(5) + debuff("Burn", 4, 0.4, enemies=3),
          'A tiny sun drops onto the strongest enemy, then bursts into fire across the line.'), boss="Gameon")
G(0, "GenesisOfTheCollectedCosmos", W("special"),
  Passive("Collected Light", 'When an enemy it hit falls, it collects its light: every hero gets 3 energy, and it gets +3% damage until the battle ends (up to 15%).', bp=HIT_KILLS * energy(3, 4), points=stat("attack", 0.08), note="about +8% on average over a battle"),
  Ability("Genesis", 'A new cosmos bursts from the weapon: every enemy on the screen takes 3x attack and Burns (25% of attack a second, 4 s), and every hero heals 10% of its max HP.', 40,
          hit(3, price.SCREEN) + debuff("Burn", 4, 0.25, enemies=price.SCREEN) + 50 * 0.1,
          'The orb at the tip blooms into a galaxy that sweeps the screen in fire and gold.'), boss="Gameon")
G(0, "GalacticAssimilationAegis", A("energyGain"),
  Passive("Assimilate", 'Every 4th hit it takes is absorbed: it deals half damage and gives it 6 energy. It also gives +9% max HP.', bp=HITS / 4 * (heal(HIT_SIZE / 2) + energy(6)), points=stat("maxHp", 0.09)),
  Ability("Galactic Assimilation", "It drinks in the enemies' strength: every enemy in place is Weakened 15% for 4 s, and the wearer gets a Shield of 12% of its max HP and Guard 20% for 5 s.", 17,
          debuff("Weaken", 4, 0.15, enemies=3) + shield(0.12) + buff("Guard", 5, 0.2),
          'Red streams pull out of the enemies into the aegis, which swells and glows behind the wearer.'), boss="Gameon")
# Ezzon
G(0, "PlanetaryInquiryHalberd", W("critChance"),
  Passive("Inquiry", 'Its attacks deal 30% more damage to enemies with a debuff, and its first attack each wave Weakens its target 20% for 4 s. It also gives +3% attack.', points=stat("attack", 0.03) + 0.3 * 0.5 * 0.55 * 100, bp=debuff("Weaken", 4, 0.2)),
  Ability("Planetary Inquiry", "It interrogates the enemy with the most HP: 3x attack, and it's Armor broken 20% and Blinded 20% for 4 s.", 16,
          hit(3) + debuff("ArmorBreak", 4, 0.2, focus=True) + debuff("Blind", 4, 0.2),
          'A green octagon of light locks around the strongest enemy and the halberd drives through it.'), boss="Ezzon")
G(0, "OmniscannerAegis", A("damageReduction"),
  Passive("Omniscan", 'It takes 8% less damage from ranged enemies, and every 5th hit it takes Blinds the attacker 20% for 3 s. It also gives +4% max HP.', points=stat("maxHp", 0.04) + stat("damageReduction", 0.08, RANGED_HITS), bp=HITS / 5 * debuff("Blind", 3, 0.2)),
  Ability("Omniscan Pulse", 'A scanning pulse: every enemy on the screen is Blinded 15% for 4 s, and the wearer Taunts and gets Guard 20% for 4 s.', 18,
          debuff("Blind", 4, 0.15, enemies=price.SCREEN) + price.buff("Taunt", 4) + buff("Guard", 4, 0.2),
          'A green ring sweeps out from the aegis across the screen, and the enemies turn toward the wearer.'), boss="Ezzon")
G(0, "GenesisHorizonScepter", W("special"),
  Passive("Event Horizon", 'When any hero uses its ultimate, the horizon flares: every enemy in place takes 0.35x attack.', bp=(OTHER_ULTS + 1) * hit(0.35, 3)),
  Ability("Genesis Horizon", 'It opens a horizon behind the enemies: every enemy on the screen takes 2.6x attack and is Slowed 15% for 3 s, and every hero gets 6 energy.', 34,
          hit(2.6, price.SCREEN) + debuff("Slow", 3, 0.15, enemies=price.SCREEN) + energy(6, 4),
          'A green dawn line opens behind the enemies and drags at them as it flares.'), boss="Ezzon")
G(0, "EyeOfInfiniteWorlds", S("critChance", "dodge"),
  Passive("All-Seeing", '+6% crit chance, and its first attack on each enemy is a crit. It also gives +3% crit chance.', points=stat("critChance", 0.03) + stat("critChance", 0.06), bp=NEW_ENEMIES * 0.85 * hit(0.5)),
  Ability("Infinite Worlds", "The eye opens on every world: every enemy on the screen takes 1.8x attack and is Armor broken 15% for 4 s, and the wearer's next 3 attacks deal 60% more damage.", 22,
          hit(1.8, price.SCREEN) + debuff("ArmorBreak", 4, 0.15, enemies=price.SCREEN) + hit(3 * 0.6),
          'The eye opens wide; a green gaze sweeps every enemy and leaves a glowing mark on each.'), boss="Ezzon")
# Nezzran
G(0, "DimensionalEquationScepter", W("special"),
  Passive("Solve for X", 'Every 5th attack solves its target: it takes 0.8x attack more and is Armor broken 10% for 3 s. It also gives +3% attack.', bp=ATTACKS / 5 * (hit(0.8) + debuff("ArmorBreak", 3, 0.1, focus=True)), points=stat("attack", 0.03)),
  Ability("Dimensional Equation", 'It writes the equation across the line: 1.2x attack to every enemy in place, twice.', 16,
          hit(2.4, 3),
          'Blue symbols scroll over the enemies and explode in two waves of light.'), boss="Nezzran")
G(0, "InfiniteMatrixAegis", A("damageReduction"),
  Passive("Matrix Lattice", 'Every 5th hit it takes is halved, and the attacker is Slowed 20% for 3 s. It also gives +5% max HP.', bp=HITS / 5 * (heal(HIT_SIZE / 2) + debuff("Slow", 3, 0.2)), points=stat("maxHp", 0.05)),
  Ability("Infinite Matrix", 'A lattice of light locks the line: every enemy in place is Slowed 20% for 4 s, and every hero gets Guard 15% for 4 s.', 20,
          debuff("Slow", 4, 0.2, enemies=3) + team("Guard", 4, 0.15),
          'A blue cube lattice snaps shut over the enemies while blue panels light up on the heroes.'), boss="Nezzran")
G(0, "ParadoxEngine", S("attackSpeed", "energyGain"),
  Passive("Paradox Loop", 'Every 7 s, the enemy with the most HP is caught in a loop: Slowed 25% and Weakened 12% for 3 s.', bp=12 / 7 * (debuff("Slow", 3, 0.25) + debuff("Weaken", 3, 0.12))),
  Ability("Folded Second", 'Time folds back: every hero heals 6% of its max HP and gets 8 energy, and the enemy with the most HP is Stunned for 1.2 s.', 22,
          50 * 0.06 + energy(8, 4) + debuff("Stun", 1.2),
          "The engine's cube turns inside out; a blue ripple rewinds over the heroes and freezes the strongest enemy."), boss="Nezzran")
G(0, "TheFinalEquation", W("critChance"),
  Passive("Q.E.D.", 'Its crits also strike every enemy in place for 0.9x attack and give it 4 energy.', bp=CRITS * (hit(0.9, 3) + energy(4))),
  Ability("Proof Complete", 'It solves the battle: every enemy on the screen is Armor broken 20% for 4 s and takes 2x attack, then the enemy with the least HP takes 5x attack.', 32,
          debuff("ArmorBreak", 4, 0.2, enemies=price.SCREEN) + hit(2, price.SCREEN) + hit(5),
          'An equation writes itself across the sky, lines strike every enemy, and the answer lands on the weakest.'), boss="Nezzran")
# Onege
G(0, "GenomeFractureLance", W("critChance"),
  Passive("Fracture", 'Its attacks deal 25% more damage to Poisoned enemies, and its crits Poison their target (1.5% of its max HP a second, 4 s). It also gives +3% attack.', points=stat("attack", 0.03) + stat("attack", 0.25, POISONED), bp=CRITS * debuff("Poison", 4, 0.015)),
  Ability("Genome Fracture", "The lance splits the enemy with the most HP: 3.5x attack, and it's Poisoned (2% of its max HP a second, 5 s) and Weakened 20% for 4 s.", 15,
          hit(3.5) + debuff("Poison", 5, 0.02) + debuff("Weaken", 4, 0.2),
          'The lance strikes in a double helix of purple light that cracks open on the strongest enemy.'), boss="Onege")
G(0, "PlanetaryExaminationAegis", A("dodge"),
  Passive("Examined", "When it's hit, 30% of the time it Weakens the attacker 15% for 3 s and heals 2% of its max HP. It also gives +3% max HP.", bp=HITS * 0.3 * (debuff("Weaken", 3, 0.15) + heal(0.02)), points=stat("maxHp", 0.03)),
  Ability("Planetary Examination", 'It examines every enemy in place: each is Poisoned (1.5% of its max HP a second, 4 s) and Armor broken 15% for 4 s, and the wearer heals 8% of its max HP.', 19,
          debuff("Poison", 4, 0.015, enemies=3) + debuff("ArmorBreak", 4, 0.15, enemies=3) + heal(0.08),
          'Probe lights sweep over the enemies, leaving purple samples glowing on each.'), boss="Onege")
G(0, "GenesisProbeOfInfiniteWorlds", W("special"),
  Passive("Infinite Probe", 'Every 4th attack probes its target: a random curse for 4 s, Weaken 20%, Armor break 15%, Slow 25% or Moonless 15%.', bp=ATTACKS / 4 * curse([("Weaken", 0.2), ("ArmorBreak", 0.15), ("Slow", 0.25), ("Moonless", 0.15)], 4)),
  Ability("Probe of Infinite Worlds", 'Probes rain over the screen: every enemy on it takes 2x attack and is Moonless 15% and Weakened 15% for 4 s.', 33,
          hit(2, price.SCREEN) + debuff("Moonless", 4, 0.15, enemies=price.SCREEN) + debuff("Weaken", 4, 0.15, enemies=price.SCREEN),
          'Dozens of tiny purple probes streak down onto the enemies and pin glowing tags on each.'), boss="Onege")
G(0, "SingularitySpecimenVault", S("maxHp", "special"),
  Passive("Specimen Jar", 'When an enemy it hit falls, it bottles a sample: the enemy with the most HP is Poisoned (2% of its max HP a second, 4 s) and every hero heals 3% of its max HP. It also gives +5% max HP.', bp=HIT_KILLS * (debuff("Poison", 4, 0.02) + 50 * 0.03), points=stat("maxHp", 0.05)),
  Ability("Singularity Vault", 'The vault opens: every enemy on the screen is Poisoned (1.5% of its max HP a second, 5 s) and Weakened 20% for 5 s.', 20,
          debuff("Poison", 5, 0.015, enemies=price.SCREEN) + debuff("Weaken", 5, 0.2, enemies=price.SCREEN),
          "The vault's lid spirals open and purple vapor pours over every enemy."), boss="Onege")
# Zyraan
G(0, "StaffOfCosmicTrials", W("special"),
  Passive("Cosmic Trial", 'Its first attack each wave Stuns its target for 1.5 s, and its attacks on Stunned enemies deal 30% more damage. It also gives +2% attack.', bp=debuff("Stun", 1.5), points=stat("attack", 0.02) + stat("attack", 0.3, 0.1), note="a guess: about a tenth of its damage goes to Stunned enemies"),
  Ability("Trial by Cosmos", "It puts every enemy in place on trial: 1.5x attack each, and they're Stunned for 0.8 s.", 20,
          hit(1.5, 3) + debuff("Stun", 0.8, enemies=3),
          'Magenta rings drop around each enemy and clamp shut with a crack.'), boss="Zyraan")
G(0, "SingularityAegis", A("damageReduction"),
  Passive("Event Shell", "Once a wave, when it would fall, it's left at 15% HP instead, and the first time each wave it drops below 30% HP it gets Guard 20% for 3 s. It also gives +4% max HP.", bp=FALL_SAVE + buff("Guard", 3, 0.2), points=stat("maxHp", 0.04), note="a guess: how often it saves the hero"),
  Ability("Singularity Bulwark", 'It becomes the center of gravity: it Taunts for 5 s and gets a Shield of 15% of its max HP, and every enemy in place is Slowed 20% for 3 s.', 19,
          price.buff("Taunt", 5) + shield(0.15) + debuff("Slow", 3, 0.2, enemies=3),
          'The aegis folds into a dark magenta point that pulls the enemies in and wraps the wearer in a shell.'), boss="Zyraan")
G(0, "ZiransNullHalo", S("dodge", "damageReduction"),
  Passive("Null Field", "It can't be Stunned or Sealed, and after it dodges every hero gets Guard 12% for 3 s. It also gives +0.5% dodge.", bp=1.1 + 0.4 + DODGES * team("Guard", 3, 0.12), points=stat("dodge", 0.005), note="a guess: the stuns and Seals it avoids"),
  Ability("Null Halo", 'The halo nulls the field: every hero ends 2 debuffs and gets a Shield of 10% of its max HP, and every enemy in place is Sealed for 4 s.', 25,
          4 * 2 * CLEANSE + 60 * 0.1 + debuff("Seal", 4, enemies=3),
          'The halo spreads into a ring over the field, wiping the heroes clean and silencing the enemies.'), boss="Zyraan")
G(0, "SpearOfCosmicPerfection", W("critChance"),
  Passive("Perfect Form", 'Every 5th attack is perfect: a crit that deals 100% more damage and Stuns its target for 0.5 s.', bp=ATTACKS / 5 * (0.85 * hit(0.5) + hit(1.0 * 1.5) + debuff("Stun", 0.5))),
  Ability("Cosmic Perfection", "A perfect thrust: 4x attack to the front enemy, then 2.5x to every enemy in place, and they're Stunned for 1 s.", 32,
          hit(4) + hit(2.5, 3) + debuff("Stun", 1, enemies=3),
          'The spear flashes white and drives through the whole line in one magenta streak.'), boss="Zyraan")
# Tiamout
G(0, "HeraldOfTheInfinite", W("special"),
  Passive("Herald's Call", 'When it uses its ultimate, every other hero gets 5 energy and Might 8% for 4 s. It also gives +2% attack.', bp=energy(5, 3) + 0.75 * team("Might", 4, 0.08), points=stat("attack", 0.02)),
  Ability("Herald's Fanfare", 'It heralds the charge: every hero gets 6 energy and Haste 15% for 3 s.', 17,
          energy(6, 4) + team("Haste", 3, 0.15),
          'A crescent of teal light rings out from the blade and passes through every hero.'), boss="Tiamout")
G(0, "NexusOfAllVoices", S("energyGain", "maxHp"),
  Passive("Chorus", 'Every 8 s, every hero gets 3 energy and heals 1.5% of its max HP. It also gives +2% max HP.', bp=12 / 8 * (energy(3, 4) + 50 * 0.015), points=stat("maxHp", 0.02)),
  Ability("All Voices Answer", 'Every voice answers: every hero gets 10 energy, heals 8% of its max HP and ends a debuff.', 24,
          energy(10, 4) + 50 * 0.08 + 4 * CLEANSE,
          'Rings of gold and teal pulse out of the nexus and chime on every hero.'), boss="Tiamout")
G(0, "TheFirstVoiceOfCreation", W("attackSpeed"),
  Passive("First Word", 'At the start of each wave, every hero gets 4 energy and Haste 5% for 4 s.', bp=energy(4, 4) + team("Haste", 4, 0.05)),
  Ability("Voice of Creation", 'The first voice speaks: every enemy on the screen takes 2.5x attack and is Stunned for 0.8 s, and every hero gets Might 15% for 5 s.', 40,
          hit(2.5, price.SCREEN) + debuff("Stun", 0.8, enemies=price.SCREEN) + team("Might", 5, 0.15),
          'A golden word rings out from the scepter; the enemies reel and the heroes glow.'), boss="Tiamout")
G(0, "ArmorOfTheSilentCosmos", A("damageReduction"),
  Passive("Silence", 'Every 5th hit it takes Seals the attacker for 3 s (no specials) and gives it Guard 15% for 3 s. It also gives +7% max HP.', bp=HITS / 5 * (debuff("Seal", 3) + buff("Guard", 3, 0.15)), points=stat("maxHp", 0.07)),
  Ability("Silent Cosmos", 'Silence falls: every enemy on the screen is Sealed for 4 s and Weakened 15% for 4 s.', 15,
          debuff("Seal", 4, enemies=price.SCREEN) + debuff("Weaken", 4, 0.15, enemies=price.SCREEN),
          "The armor's gem dims, and a teal hush rolls over the screen, muting every enemy."), boss="Tiamout")
# Scataan
G(0, "ScepterOfCelestialConsensus", W("special"),
  Passive("Consensus", 'When any hero uses its ultimate, every hero heals 1.5% of its max HP. It also gives +6% attack.', bp=(OTHER_ULTS + 1) * 50 * 0.015, points=stat("attack", 0.06)),
  Ability("Celestial Consensus", 'The council agrees: every hero heals 10% of its max HP and gets Regen 1.5% a second for 4 s.', 17,
          50 * 0.1 + team("Regen", 4, 0.015),
          'A green-gold check mark lights over each hero and rains soft light.'), boss="Scataan")
G(0, "OmniversalApprovalEngine", S("maxHp", "special"),
  Passive("Approval Engine", 'Every 10 s, the hero with the least HP heals 8% of its max HP and gets a Shield of 6%. It also gives +2% max HP.', bp=12 / 10 * (heal(0.08) + shield(0.06)), points=stat("maxHp", 0.02)),
  Ability("Omniversal Approval", 'It approves every hero: each heals 12% of its max HP and gets Might 12% for 5 s.', 22,
          50 * 0.12 + team("Might", 5, 0.12),
          "The engine's check mark spins and stamps a glowing seal over every hero."), boss="Scataan")
G(0, "AbsoluteVerdictScepter", W("special"),
  Passive("One Above All", 'When any hero uses its ultimate, every hero gets a Shield of 2% of its max HP.', bp=(OTHER_ULTS + 1) * 60 * 0.02),
  Ability("Verdict of the One", 'The verdict is absolute: every enemy on the screen takes 3x attack, and every hero heals 10% of its max HP and gets a Shield of 6%.', 40,
          hit(3, price.SCREEN) + 50 * 0.1 + 60 * 0.06,
          'A towering green-gold scepter of light comes down on the enemies and its glow settles on the heroes.'), boss="Scataan")
G(0, "ArmorOfAbsoluteConsensus", A("damageReduction"),
  Passive("Shared Load", 'When another hero drops below 50% HP (once per hero each wave), it shares the load: that hero gets a Shield of 15% of its max HP and Guard 15% for 3 s. It also gives +8% max HP.', bp=0.3 * 60 * 0.15 + ALLY_LOW * buff("Guard", 3, 0.15), points=stat("maxHp", 0.08)),
  Ability("Unanimous Ward", 'Every hero gets a Shield of 10% of its max HP and Guard 15% for 4 s.', 18,
          60 * 0.1 + team("Guard", 4, 0.15),
          'Green plates fold out of the armor and fly to each hero, locking on with a stamp.'), boss="Scataan")
# Arish
G(0, "PlanetbreakerScepter", W("critDamage"),
  Passive("Crust Cracker", 'It deals 35% more damage to Elites and Bosses, and every 5th attack quakes every enemy in place for 0.3x attack. It also gives +2% attack.', points=stat("attack", 0.02) + stat("attack", 0.35, TOUGH), bp=ATTACKS / 5 * hit(0.3, 3)),
  Ability("Planetbreak", 'It brings the scepter down on the enemy with the most HP: 5.5x attack, and every enemy in place is Armor broken 10% for 3 s.', 16,
          hit(5.5) + debuff("ArmorBreak", 3, 0.1, enemies=3),
          "The scepter's red orb swells and slams down; the ground cracks open under the line."), boss="Arish")
G(0, "ArmorOfTheFinalVerdict", A("attack"),
  Passive("Final Appeal", "Once a wave, when it would fall, it's left at 15% HP instead, and the first time each wave it drops below 30% HP it strikes every enemy in place for 0.5x attack. It also gives +5% max HP.", bp=FALL_SAVE + hit(0.5, 3), points=stat("maxHp", 0.05), note="a guess: how often it saves the hero"),
  Ability("Final Verdict", 'The armor passes the final verdict: every enemy in place takes 2x attack and is in Despair 15% for 3 s (weaker, and its special charges slower).', 22,
          hit(2, 3) + debuff("Despair", 3, 0.15, enemies=3),
          "Red bars of light fall over the enemies like a cage, and the armor's crest flares."), boss="Arish")
G(0, "WorldSentenceCore", S("attack", "critChance"),
  Passive("Sentenced", 'Every 6 s, the enemy with the least HP takes 2x attack. It also gives +1% attack.', bp=12 / 6 * hit(2), points=stat("attack", 0.01)),
  Ability("World Sentence", 'The core sentences the world: every enemy on the screen takes 2.2x attack, and the enemy with the least HP takes 4x more.', 25,
          hit(2.2, price.SCREEN) + hit(4),
          'The core splits into four red points that strike every enemy, then converge on the weakest.'), boss="Arish")
G(0, "FinalJudgment", W("critChance"),
  Passive("Judgment Day", 'It deals 50% more damage to enemies below 40% HP, and when an enemy it hit falls every hero gets 2 energy.', points=stat("attack", 0.5, LOW_TARGETS), bp=HIT_KILLS * energy(2, 4)),
  Ability("Judgment Falls", 'Judgment falls on the screen: every enemy on it takes 3x attack and is in Despair 15% for 4 s.', 30,
          hit(3, price.SCREEN) + debuff("Despair", 4, 0.15, enemies=price.SCREEN),
          "The trident's prongs blaze red and a column of judgment slams down on every enemy."), boss="Arish")

# ---------------------------------------------------------------- Origin Boss (O2, Claude 2026-12-14)
# Each set plays like its boss and suits its origin's squads (the passive is 1.25x on them). Mystic squads are mostly
# Range and Support heroes, Skill's are Fighters, Tech's Range, Cosmic has no Supports, Mutant leans Range and Science
# has the most Tanks. The rarer pieces carry the boss's ultimate or twist as their ability.
BURNING_SHARE = 0.4  # share of its damage dealt to Burning enemies, with the Heart's own burns

# Dormama (Mystic): Burn, Seal and dark flame.
G(0, "DarkDimensionScepter", W("special"),
  Passive("Dark Kindling", "Its first attack on each enemy sets it Burning (25% of attack a second, 4 s).",
          bp=NEW_ENEMIES * debuff("Burn", 4, 0.25)), boss="Dormama", origin="Mystic")
G(0, "DreadLordsCuirass", A("damageReduction"),
  Passive("Dread Silence", "The first time each wave it drops below 50% HP, every enemy in place is Sealed for 3 s "
          "(no specials).", bp=debuff("Seal", 3, enemies=3)), boss="Dormama", origin="Mystic")
G(0, "EmberOfTheDarkDimension", S("critChance", "critDamage"),
  Passive("Ember Leap", "When a Burning enemy falls, its ember leaps to the enemy with the most HP (Burn, 35% of attack "
          "a second, 4 s), and it gets 6 energy.", bp=BURNING_KILLS * (debuff("Burn", 4, 0.35) + energy(6))),
  boss="Dormama", origin="Mystic")
G(0, "InfernalSovereignsCrown", A("energyGain"),
  Passive("Sovereign's Pyre", "When it uses its ultimate, every enemy in place Burns (20% of attack a second, 4 s), and "
          "every other hero gets 2 energy.", bp=debuff("Burn", 4, 0.2, enemies=3) + energy(2, 3)),
  Ability("Sovereign's Decree", "The crown decrees silence: every enemy in place is Sealed for 4 s (no specials), and "
          "every hero gets a Shield of 6% of its max HP.", 20,
          debuff("Seal", 4, enemies=3) + 60 * 0.06,
          "The crown's red gem flares; a ring of dark flame closes around the enemies and mutes them while violet "
          "plates rise around the heroes."), boss="Dormama", origin="Mystic")
G(0, "HeartOfTheDarkDimension", S("attack", "special"),
  Passive("Burning Realm", "Every 10 s, the realm burns every enemy in place (Burn, 20% of attack a second, 4 s), and it "
          "deals 15% more damage to Burning enemies.",
          bp=12 / 10 * debuff("Burn", 4, 0.2, enemies=3), points=stat("attack", 0.15, BURNING_SHARE)),
  Ability("Open the Gate", "A gate to the Dark Dimension tears open over the enemies and pours dark flame: every enemy "
          "on the screen takes 1.8x attack and Burns (35% of attack a second, 5 s).", 24,
          hit(1.8, price.SCREEN) + debuff("Burn", 5, 0.35, enemies=price.SCREEN),
          "Dormama's portal (his sheet's rift pieces) swirls open over the enemies and the heart's dark-flame stream "
          "pours across them."), boss="Dormama", origin="Mystic")

# Xu Wenxu (Skill): the first blow, dodges and counters, the ten rings.
G(0, "TenRingsWarlordBlade", W("critDamage"),
  Passive("Warlord's Opening", "At the start of each wave, its first 3 attacks deal 80% more damage.",
          bp=3 * hit(0.8)), boss="Xu Wenxu", origin="Skill")
G(0, "ImmortalWarlordsBattleArmor", A("dodge", always=True),
  Passive("Flowing Counter", "After it dodges, it gets Guard 20% for 3 s and counters the attacker for 0.6x attack.",
          bp=DODGES * (buff("Guard", 3, 0.2) + hit(0.6))), boss="Xu Wenxu", origin="Skill")
G(0, "ImmortalDynastyJadePendant", S("maxHp", "energyGain"),
  Passive("Undying Dynasty", "Once a wave, when it would fall, it's left at 25% HP instead and gets 6 energy.",
          bp=FALL_SAVE + energy(6), note="a guess: how often it saves the hero"), boss="Xu Wenxu", origin="Skill")
G(0, "CrimsonConquerorsGauntlet", A("critChance"),
  Passive("Conqueror's Wrath", "Each hit it takes gives it 3.5% more damage until the wave ends, up to 21%.",
          points=stat("attack", 0.71 * 0.21), note="about +15% on average over a wave"),
  Ability("Conqueror's Charge", "It drives the gauntlet into the front enemy: 2.5x attack, the enemy is Stunned for 1 s, "
          "and it gets Guard 20% for 4 s.", 18,
          hit(2.5) + debuff("Stun", 1) + buff("Guard", 4, 0.2),
          "The gauntlet's crimson glow flares; the wearer lunges and a red shockwave bursts from the fist."),
  boss="Xu Wenxu", origin="Skill")
G(0, "TheTenRingsOfImmortality", W("attackSpeed"),
  Passive("Tenth Ring", "Every 10th attack, the ten rings fly out: 1x attack to every enemy in place, and its next 3 "
          "attacks deal 40% more.", bp=ATTACKS / 10 * (hit(1, 3) + 3 * hit(0.4))),
  Ability("Ring Storm", "The ten rings storm the field: every enemy on the screen takes 1.5x attack and is Slowed 20% for "
          "3 s, and the wearer gets Guard 20% for 4 s.", 24,
          hit(1.5, price.SCREEN) + debuff("Slow", 3, 0.2, enemies=price.SCREEN) + buff("Guard", 4, 0.2),
          "The ten blue rings rise into a circle over the wearer, flare, fly out in two rows of five and end in a blue "
          "shockwave (Xu Wenxu's sheet: the ring circle and the shockwave crescents)."),
  boss="Xu Wenxu", origin="Skill")

# The Creator (Tech): reach to the back line, shields, the grid's Seal.
G(0, "ElasticDisruptor", W("critChance"),
  Passive("Full Extension", "Every 3rd attack stretches to the enemy at the back for 0.75x attack as well.",
          bp=ATTACKS / 3 * hit(0.75)), boss="The Creator", origin="Tech")
G(0, "MakersBlackCarapace", A("damageReduction"),
  Passive("Self-Repair", "When it's hit while it has no Shield (at most once every 6 s), it gets a Shield of 7% of its "
          "max HP.", bp=12 / 6 * shield(0.07)), boss="The Creator", origin="Tech")
G(0, "DimensionalCalculator", S("critChance", "special"),
  Passive("Calculated Follow-Up", "When another hero uses its ultimate, it follows up: 0.8x attack to the enemy with "
          "the most HP.", bp=OTHER_ULTS * hit(0.8)), boss="The Creator", origin="Tech")
G(0, "MakersCerebralHelmet", A("energyGain"),
  Passive("Precomputed Defense", "At the start of each wave, every hero gets a Shield of 5.5% of its max HP.",
          bp=60 * 0.055),
  Ability("Cerebral Lock", "It locks onto the enemy at the back: 3x attack, and it's Sealed for 4 s (no specials) and "
          "Armor broken 20% for 4 s.", 18,
          hit(3) + debuff("Seal", 4) + debuff("ArmorBreak", 4, 0.2, focus=True),
          "The visor's cyan slit flares; a targeting grid frames the enemy at the back and snaps shut on it."),
  boss="The Creator", origin="Tech")
G(0, "RealityRewriteEngine", S("special", "energyGain"),
  Passive("Rewrite Cycle", "Every 8 s, it rewrites the squad: every hero ends one debuff and gets 3 energy.",
          bp=12 / 8 * (4 * CLEANSE + energy(3, 4))),
  Ability("Grid Collapse", "Grid frames lock every enemy on the screen (Sealed for 3 s), then shatter: 1.8x attack to "
          "each, and every hero gets a Shield of 5% of its max HP.", 24,
          debuff("Seal", 3, enemies=price.SCREEN) + hit(1.8, price.SCREEN) + 60 * 0.05,
          "Drones fly out of the engine and lock each enemy in a square grid frame (The Creator's sheet), then the "
          "frames shatter in cyan shards while thin cyan barriers close over the heroes."),
  boss="The Creator", origin="Tech")

# Odin (Cosmic): the spear that returns, team auras and Might (Cosmic has no Supports).
G(0, "Gungnir", W("critDamage"),
  Passive("Return to Hand", "When an enemy it hit falls, Gungnir flies on to the enemy with the most HP: 1.6x attack.",
          bp=HIT_KILLS * hit(1.6)), boss="Odin", origin="Cosmic")
G(0, "AllFathersBattleplate", A("damageReduction"),
  Passive("All-Father's Shelter", "While it stands, every hero takes 3% less damage.", bp=team("Guard", 12, 0.03)),
  boss="Odin", origin="Cosmic")
G(0, "OdinsGoldenEyepatch", S("critChance", "critDamage"),
  Passive("Wisdom of the Eye", "Its crits give every hero 2.5 energy.", bp=CRITS * energy(2.5, 4),
          note="more with its CRIT"), boss="Odin", origin="Cosmic")
G(0, "Draupnir", S("attack", "energyGain"),
  Passive("Ninth Night", "Whenever any hero uses its ultimate, every hero gets 2% more damage until the wave ends, up to "
          "8%.", bp=team("Might", 12, 0.045), note="about +4.5% on average over a wave"),
  Ability("Ring of Plenty", "Draupnir drips its golden rings: every hero gets 6 energy and Might 12% for 5 s.", 20,
          energy(6, 4) + team("Might", 5, 0.12),
          "The ring spins and eight golden rings drop from it, one landing on each hero in a gold flash."),
  boss="Odin", origin="Cosmic")
G(0, "OdinforceHeart", S("maxHp", "attack"),
  Passive("Odinforce", "While it stands, every hero deals 5% more damage. It also gives +2% max HP.",
          bp=team("Might", 12, 0.05), points=stat("maxHp", 0.02)),
  Ability("Spear Rain", "Spears rain on every enemy on the screen for 1.8x attack, the great spear hits the enemy with "
          "the most HP for 3x more, and every hero gets Might 10% for 5 s.", 26,
          hit(1.8, price.SCREEN) + hit(3) + team("Might", 5, 0.1),
          "Odin's gold rune circle opens over the field, spears rain on the enemies, then the great spear falls on the "
          "biggest in a pillar of light (Odin's sheet)."),
  boss="Odin", origin="Cosmic")

# Mister Wicked (Mutant): curses and stolen life.
G(0, "EssexGeneticScepter", W("lifesteal"),
  Passive("Gene Splice", "Each attack has a 20% chance to curse its target for 3 s: Weakened 20%, Slowed 20%, Armor broken "
          "15% or Blinded 20%.",
          bp=ATTACKS * 0.2 * curse([("Weaken", 0.2), ("Slow", 0.2), ("ArmorBreak", 0.15), ("Blind", 0.2)], 3)),
  boss="Mister Wicked", origin="Mutant")
G(0, "SinistersCeremonialCuirass", A("lifesteal"),
  Passive("Harvested Vigor", "When an enemy it hit falls, it heals 7% of its max HP.", bp=HIT_KILLS * heal(0.07)),
  boss="Mister Wicked", origin="Mutant")
G(0, "EssexDnaSignet", S("critChance", "lifesteal"),
  Passive("DNA Sample", "Its first attack on each enemy takes a sample: it heals 2.5% of its max HP and gets 2 energy.",
          bp=NEW_ENEMIES * (heal(0.025) + energy(2))), boss="Mister Wicked", origin="Mutant")
G(0, "CrimsonGenomeGauntlet", W("critDamage"),
  Passive("Genome Rend", "Its crits rend the target's genes: it's Weakened 20% for 4 s, and the wearer heals 2% of its "
          "max HP.", bp=CRITS * (debuff("Weaken", 4, 0.2) + heal(0.02))),
  Ability("Gene Rip", "The claws rip into the enemy with the most HP: 2.2x attack, it's Weakened 20% and Armor broken "
          "15% for 4 s, and the wearer heals 5% of its max HP.", 18,
          hit(2.2) + debuff("Weaken", 4, 0.2) + debuff("ArmorBreak", 4, 0.15, focus=True) + heal(0.05),
          "The claws rake the strongest enemy in three red streaks, and red helix motes drift back into the wearer."),
  boss="Mister Wicked", origin="Mutant")
G(0, "ThePrimeGenome", S("lifesteal", "maxHp"),
  Passive("Prime Strain", "While it stands, every hero has 2.5% more lifesteal.", points=4 * 2.5 * LIFESTEAL),
  Ability("Helix Curse", "Helixes rise under the enemies: every enemy on the screen takes 1.6x attack and gets a random "
          "curse for 4 s: Weakened 25%, Slowed 25%, Armor broken 20%, Blinded 25% or Sealed.", 24,
          hit(1.6, price.SCREEN) + price.SCREEN * curse(
              [("Weaken", 0.25), ("Slow", 0.25), ("ArmorBreak", 0.2), ("Blind", 0.25), ("Seal", None)], 4),
          "Red helixes rise under every enemy and octagon frames close around them (Mister Wicked's sheet), each "
          "flashing the color of its curse."),
  boss="Mister Wicked", origin="Mutant")

# Elevated Evolusionary (Science): gravity Slows and stacks that grow over a fight.
G(0, "GravitonGauntlet", W("attackSpeed"),
  Passive("Heavy Hand", "Its first attack on each enemy Slows it 15% for 3 s.", bp=NEW_ENEMIES * debuff("Slow", 3, 0.15)),
  boss="Elevated Evolusionary", origin="Science")
G(0, "EvolutionaryCarapace", A("damageReduction"),
  Passive("Adaptive Plating", "Every 10 s in a fight, it adapts: 2.5% less damage taken until the battle ends, up to "
          "12.5%.", points=stat("damageReduction", 0.0625), note="about 6% on average over a battle"),
  boss="Elevated Evolusionary", origin="Science")
G(0, "GeneticReconstructor", S("maxHp", "energyGain"),
  Passive("Reconstruct", "The first time each wave it drops below 50% HP, it heals 8% of its max HP and ends 2 debuffs.",
          bp=heal(0.08) + 2 * CLEANSE), boss="Elevated Evolusionary", origin="Science")
G(0, "CrimsonGravitonScepter", W("special"),
  Passive("Graviton Crescent", "Every 4th attack throws a crescent through the line: 0.45x attack to every enemy in "
          "place.", bp=ATTACKS / 4 * hit(0.45, 3)),
  Ability("Gravity Well", "A gravity well opens among the enemies and collapses: every enemy in place takes 1.2x attack "
          "and is Slowed 20% for 3 s.", 20,
          hit(1.2, 3) + debuff("Slow", 3, 0.2, enemies=3),
          "The scepter's red orb drops among the enemies and swells into a dark well; chevrons drag them in, then it "
          "collapses."),
  boss="Elevated Evolusionary", origin="Science")
G(0, "SingularityOfPerfectEvolution", S("special", "attack"),
  Passive("Perfect Evolution", "When it uses its ultimate, it evolves: 6% more damage until the battle ends (up to 30%), "
          "and every other hero gets 3 energy.", points=stat("attack", 0.12), bp=energy(3, 3),
          note="about +12% on average over a battle"),
  Ability("Singularity", "It shares its perfect form: every hero gets Might 12% and Haste 10% for 5 s and a Shield of 4% "
          "of its max HP.", 24,
          team("Might", 5, 0.12) + team("Haste", 5, 0.1) + 60 * 0.04,
          "The singularity's DNA orb unfolds into a magenta ring that passes over each hero, leaving a glow and a thin "
          "shield."),
  boss="Elevated Evolusionary", origin="Science")

# ---------------------------------------------------------------- World Boss (W2, Claude 2026-12-14)
# Each set plays like its boss: Galaxus's hunger for energy and his titan size, Infinity's stars and galaxies, The Above
# All's light and creation. A World Boss fight is one long wave against one big enemy, so most of the 18 passives work in
# it (stacks over the battle, hits taken, ultimates, the same target, enemies bigger than the wearer, a revive); a few
# shine in the other modes instead (wave starts, splits to other enemies). 16 kinds of trigger across the 18.
# Share of a hero's damage dealt to enemies with more max HP than it (elites, bosses, big goons), measured in W11
# (tools/world_boss/balance.luau): 0.47 in story stages, 0.83 in Infinite, 0.97 to 1.0 in the boss modes.
BIGGER = 0.75
# Share of its best Unhit bonus a hero keeps on its damage, measured in W11: 0.21 in Origin Boss fights, 0.27 in
# Infinite, 0.36 in story stages, 0.55 in World Boss fights, 0.80 in Celestial Rush (the back line keeps a bit more).
UNHIT = 0.45
REVIVE = 2.0  # a guess: a once-a-battle revive at 30%, as a once-a-wave save (FALL_SAVE) and a bit more
STARS = 4  # Constellation: hits on the same enemy before its stars burst

# Galaxus: hunger for energy, devouring, the titan who grows.
G(0, "WorldDevourersScepter", W("energyGain"),
  Passive("Devouring Bite", "Every 4th attack bites: 0.5x attack more to its target, and it gets 3 energy.",
          bp=ATTACKS / 4 * (hit(0.5) + energy(3))),
  boss="Galaxus")
G(0, "PlanetbreakerGauntlet", W("critDamage"),
  Passive("Planetbreaker", "It deals 15% more damage to enemies with more max HP than it.",
          points=stat("attack", 0.15, BIGGER), note="W11: about 75% of its damage goes to bigger enemies"),
  boss="Galaxus")
G(0, "DevourersHelmet", A("energyGain"),
  Passive("Endless Hunger", "Each hit it takes gives it 1.5 energy, and every 6th hit it takes devours the attacker's "
          "strength: Weakened 15% for 4 s.", bp=HITS * energy(1.5) + HITS / 6 * debuff("Weaken", 4, 0.15)),
  Ability("World Feast", "A world rises over the enemies and the wearer drinks it in: every enemy in place takes 1.4x "
          "attack, and every hero gets 6 energy.", 20,
          hit(1.4, 3) + energy(6, 4),
          "Galaxus's Earth (his sheet, row 3) rises over the enemies and a purple beam draws it into the helmet's eyes as it "
          "cracks and shrinks; it bursts in purple rings over the enemies and motes drift to each hero."),
  boss="Galaxus")
G(0, "CosmicTitanChestplate", A("damageReduction"),
  Passive("Titan's Growth", "While it's below 50% HP, it takes 15% less damage and its attacks also strike every other "
          "enemy in place for 0.3x attack.",
          points=stat("damageReduction", 0.15, LOW), bp=ATTACKS * LOW * hit(0.3, 2)),
  Ability("Titan's Stand", "It swells to titan size for 5 s: it Taunts, takes 25% less damage (Guard), and its attacks "
          "also strike every other enemy in place for 0.4x attack.", 22,
          price.buff("Taunt", 5) + buff("Guard", 5, 0.25) + 4 * hit(0.4, 2),
          "The wearer grows (as Galaxus's Titan Form) with the three purple pillars (his sheet, row 3) rising behind it; "
          "each attack while it's big lands in a purple ground ring under the enemies."),
  boss="Galaxus")
G(0, "WorldHeartPendant", S("maxHp", "energyGain"),
  Passive("Heartbeat", "Whenever any hero uses its ultimate, the world's heart beats: every hero heals 2% of its max HP.",
          bp=(OTHER_ULTS + 1) * 50 * 0.02),
  Ability("Living World", "The world in the pendant blooms: every hero regenerates 2.5% of its max HP a second for 5 s "
          "and gets a Shield of 6% of its max HP, and the hero with the least HP gets 15 energy.", 26,
          team("Regen", 5, 0.025) + 60 * 0.06 + energy(15),
          "The pendant's blue-and-pink world swells and spins over the team, and green-blue light rains from it onto "
          "each hero."),
  boss="Galaxus")
G(0, "PowerCosmicRing", S("special", "attack"),
  Passive("Overflow", "When it uses its ultimate, the Power Cosmic overflows: every other hero gets 6 energy, and its "
          "next 3 attacks deal 60% more damage.", bp=energy(6, 3) + hit(3 * 0.6)),
  Ability("Power Cosmic", "The ring pours out the Power Cosmic: every enemy on the screen takes 2x attack, and the wearer "
          "takes it back in: 20 energy and Might 20% for 5 s.", 24,
          hit(2, price.SCREEN) + energy(20) + buff("Might", 5, 0.2),
          "The ring's gem flares; purple bolts (Galaxus's sheet, row 2) fan out over every enemy and the light streams "
          "back into the ring."),
  boss="Galaxus")

# Infinity: stars and constellations, galaxies and black holes.
G(0, "InfinityEdge", W("critChance"),
  Passive("Constellation", f"Each attack sets a star on its target. At the {STARS}th star the constellation bursts: 1x "
          "attack to that enemy, and its stars clear.", bp=ATTACKS / STARS * hit(1.0)),
  boss="Infinity")
G(0, "CelestialScepter", W("special"),
  Passive("Comet Trail", "For 6 s after its ultimate, each of its attacks also throws a comet at a random enemy for "
          "0.55x attack.", bp=5 * hit(0.55 * 0.9)),
  boss="Infinity")
G(0, "EternalGalaxyArmor", A("dodge", always=True),
  Passive("Starlight Body", "It dodges 1.5% more, and after it dodges, a star falls on the attacker for 0.8x attack and "
          "every hero gets 3 energy.", points=stat("dodge", 0.015), bp=DODGES * (hit(0.8) + energy(3, 4))),
  Ability("Black Hole", "A black hole opens among the enemies and collapses: every enemy in place takes 1x attack, then it "
          "bursts on the enemy with the most HP for 2.4x more, and that enemy is Armor broken 15% for 4 s.", 20,
          hit(1, 3) + hit(2.4) + debuff("ArmorBreak", 4, 0.15, focus=True),
          "Infinity's black holes (his sheet, row 3, large to small) swallow the line, then the star burst (row 4) "
          "flashes on the strongest enemy."),
  boss="Infinity")
G(0, "CrownOfTheCosmos", A("critChance"),
  Passive("Cosmic Order", "While it stands, every hero's ultimate deals 4% more damage.",
          points=4 * stat("special", 0.04)),
  Ability("Starfall", "Stars fall on every enemy on the screen: 1.2x attack each, and they're Blinded 15% for 3 s.", 20,
          hit(1.2, price.SCREEN) + debuff("Blind", 3, 0.15, enemies=price.SCREEN),
          "Stars (Infinity's sheet, rows 2 and 6) streak down onto every enemy, each landing in a small white burst."),
  boss="Infinity")
G(0, "OrbOfEternity", S("energyGain", "special"),
  Passive("Eternal Turn", "Every 10 s in a fight: 3% more damage and 3% faster energy until the battle ends, up to 6 "
          "times.", points=stat("attack", 0.09) + stat("energyGain", 0.09), note="about +9% of each on average over a battle"),
  Ability("Eternity", "Time turns over: every hero gets 15 energy and Haste 10% for 4 s.", 26,
          energy(15, 4) + team("Haste", 4, 0.1),
          "The orb's galaxy spins out into a ring of blue light that turns once around the team."),
  boss="Infinity")
G(0, "PendantOfTheInfinite", S("critChance", "critDamage"),
  Passive("Falling Star", "+5% crit chance, and each crit throws a falling star at a random enemy for 1.4x attack.",
          points=stat("critChance", 0.05), bp=CRITS * hit(1.4 * 0.9), note="more with its CRIT"),
  Ability("Supernova", "A star goes supernova over the enemies: every enemy on the screen takes 2.8x attack and is Armor "
          "broken 10% for 3 s.", 24,
          hit(2.8, price.SCREEN) + debuff("ArmorBreak", 3, 0.1, enemies=price.SCREEN, focus=True),
          "The pendant's star rises over the enemies, swells and bursts into Infinity's white star burst (row 4) with "
          "ripples running over the screen."),
  boss="Infinity")

# The Above All: light, creation and judgement.
G(0, "GenesisBlade", W("critDamage"),
  Passive("Act of Creation", "Each attack on the same enemy: 4% more damage, up to 20% (it starts over on a new enemy).",
          points=stat("attack", SAME_TARGET * 20 / 24)),
  boss="The Above All")
G(0, "StaffOfCreation", W("special"),
  Passive("Prism Ray", "Each attack has a 25% chance to split into three rays: two enemies near its target take 0.5x "
          "attack each.", bp=ATTACKS * 0.25 * hit(0.5, 2)),
  boss="The Above All")
G(0, "ArmorOfOmnipotence", A("damageReduction"),
  Passive("Undying Light", "Once a battle, when it falls, it rises again 3 s later with 30% of its max HP. It also gives "
          "+6% max HP.", bp=REVIVE, points=stat("maxHp", 0.06), note="a guess: what a revive is worth"),
  Ability("Pillars of Light", "Pillars of light rise under every enemy in place: 1.3x attack each, and they're Armor "
          "broken 15% for 4 s; the wearer Taunts for 3 s.", 22,
          hit(1.3, 3) + debuff("ArmorBreak", 4, 0.15, enemies=3) + price.buff("Taunt", 3),
          "Gold targets (The Above All's sheet, row 7) lock onto the enemies, then his pillars (row 3) rise under them."),
  boss="The Above All")
G(0, "CrownOfEternity", A("energyGain"),
  Passive("Eternal Reign", "At the start of each wave, every hero gets Might 10% for 5 s.", bp=team("Might", 5, 0.1)),
  Ability("Judgement", "Judgement falls on the enemy with the most HP: 3x attack, and it's Weakened 20% for 4 s; every "
          "hero gets 4 energy.", 20,
          hit(3) + debuff("Weaken", 4, 0.2) + energy(4, 4),
          "The sun burst (The Above All's sheet, row 3) opens over the strongest enemy and a tall gold pillar comes down "
          "on it."),
  boss="The Above All")
G(0, "HeartOfCreation", S("maxHp", "special"),
  Passive("Living Light", "While it stands, every hero regenerates 0.5% of its max HP a second. It also gives +5% max "
          "HP.", bp=team("Regen", 12, 0.005), points=stat("maxHp", 0.05)),
  Ability("Let There Be Light", "Light floods the field: every hero heals 10% of its max HP and gets Might 10% for 5 s, "
          "and every enemy on the screen is Blinded 20% for 3 s.", 26,
          50 * 0.1 + team("Might", 5, 0.1) + debuff("Blind", 3, 0.2, enemies=price.SCREEN),
          "The heart's orb rises and opens into a gold sun; its rays touch each hero and flash in the enemies' eyes."),
  boss="The Above All")
G(0, "RingOfAbsoluteInfinity", S("attack", "critChance"),
  Passive("Untouched", "For each second it isn't hit, it deals 3.5% more damage, up to 35%. It also gives +8% crit "
          "damage.", points=stat("attack", 0.35 * UNHIT) + stat("critDamage", 0.08),
          note="W11: a hero keeps about 45% of it"),
  Ability("Absolute Infinity", "Infinity folds over the screen: every enemy on it takes 3.5x attack, and every hero gets "
          "6 energy.", 30,
          hit(3.5, price.SCREEN) + energy(6, 4),
          "The ring's star flares and gold halos (The Above All's sheet, row 7) ripple out over every enemy, then "
          "collapse on them."),
  boss="The Above All")

# ---------------------------------------------------------------- Raids (RD2, Claude 2026-12-15)
# Each set plays like its raid boss (docs/RAIDS.md, "The four bosses"): Deceptive God's lies (Confuse, illusions, the
# rift), Mad Robot's machine (heat, beams, the lock, the reactor), Gauntlet Titan's stones and balance, Dr Demise's
# sorcery (lightning, rune circles, power at a price, the retort). A raid is one long wave against one boss whose
# ultimate hits every hero, so several passives answer bosses (specials, ranged hits, debuffs piling on a target); each
# set also works in Story and Infinite. Anyone can wear them, with no origin bonus. Designed in RD2, built in RD5, with
# 17 kinds of trigger across the 20 passives; 2 of the 8 weapons fire on every Nth
# attack.
RAIDS = ["Deceptive God", "Mad Robot", "Gauntlet Titan", "Dr Demise"]
# The limited events' bosses (docs/EMPEROR_GOD.md). Emperor God's five are Dr Demise's under other names.
EVENTS = ["Emperor God"]
# The guilds' bag (docs/GUILDS.md, owner 2026-12-30: one Secret, and a Mythic and a Legendary for each slot).
GUILD_BAGS = ["Silent King's Bag"]
# Infinite's secret boss (docs/BOSS_FIGHTS.md, owner 2026-12-30: three Legendary, two Mythic, two Secret, one Divine).
SECRET_BOSSES = ["Dunphy the Duck"]
# Guesses for the new parts, for RD11 to measure:
TRICKED = 0.5  # share of its damage dealt to Blinded or Confused enemies, with its own Kneel and a team that Blinds
SPECIAL_SHARE = 0.25  # share of the damage a hero takes that comes from enemy specials (more against a boss)
ENEMY_SPECIALS = 1.0  # enemy specials used a round (a raid boss uses his every 10 or 11 s)
MISSING = 0.35  # share of its HP a front hero is missing, on average over a fight
DEBUFFS = 2.0  # debuffs on its target, on average (a boss carries the whole team's)
ANY_SAVE = REVIVE  # a once-a-wave save for whichever hero would fall first: more often than the wearer's own


def confuse(seconds, strength, enemies=1):
    """Confuse: a Blind whose misses also hit the enemy beside it (the kit plan's price, KIT_PLAN.md)."""
    return debuff("Blind", seconds, strength, enemies=enemies) * 1.3


def overheat(step, cap, vent, blast, interval=1.2):
    """BP a round from Overheat: attacks speed up by `step` each up to `cap`, then a `vent` and a `blast`."""
    n = round(cap / step)
    seconds = sum(interval / (1 + step * k) for k in range(n)) + vent + interval / (1 + cap)
    extra = n + blast - seconds / interval  # its hits in a cycle, against a bare hero's
    return extra * 12 / seconds


STONE_BP = (hit(2) + hit(1.5) + debuff("Blind", 3, 0.3) + price.SELF_HEAL["Other"] * 0.05 + buff("Haste", 4, 0.3)
            + debuff("Seal", 3)) / 6  # one stone of the six, on average

# Deceptive God: illusions, lies and the mind gem.
G(0, "DeceptiveScepter", W("special"),
  Passive("Glorious Purpose", "It deals 30% more damage to Blinded or Confused enemies.",
          points=stat("attack", 0.3, TRICKED), note="a guess: half its damage lands on them"),
  Ability("Kneel", "The scepter's gem seizes the mind of the enemy with the most HP: it's Confused 50% for 4 s (half "
          "its attacks strike its own side, or miss when it's alone) and Weakened 20% for 4 s.", 20,
          confuse(4, 0.5) + debuff("Weaken", 4, 0.2),
          "The scepter charges in Deceptive God's blue swirl (his raid sheet, row 2), a blue bolt strikes the strongest "
          "enemy in his star burst, and the green ripple ring with its star (row 4) circles its head while it's "
          "Confused."),
  boss="Deceptive God")
G(0, "DeceptiveDagger", W("critDamage"),
  Passive("Hidden Blade", "Every 4 s, its next attack is a hidden stab: a sure crit, and the target Bleeds (8% of "
          "attack a second, 4 s).", bp=12 / 4 * (hit(0.5 * (1 - CRITS / ATTACKS)) + debuff("Bleed", 4, 0.08))),
  boss="Deceptive God")
G(0, "DeceptiveHelmet", A("dodge"),
  Passive("Silver Tongue", "Each hit it takes has a 20% chance to Confuse the attacker for 3 s: 25% of its attacks "
          "strike its own side (or miss when it's alone).", bp=HITS * 0.2 * confuse(3, 0.25)),
  Ability("Which One Is Real?", "Two illusions of the wearer step out beside it for 5 s: it Taunts, and it dodges 45% "
          "more as the blows strike the illusions.", 22,
          price.buff("Taunt", 5) + buff("Guard", 5, 0.45),
          "The green ripple with its star (Deceptive God's raid sheet, row 4) flashes at the wearer and two copies of it "
          "step out, its own sprite tinted like his green copies (row 3); a dodged blow flickers one, and at the end "
          "they break into green squares as his copies do."),
  boss="Deceptive God")
G(0, "DeceptiveCape", A("energyGain"),
  Passive("Trickster's Exit", "The first time each wave it drops below 40% HP, it slips away in an illusion: enemies "
          "can't attack it for 2 s, and it heals 4% of its max HP.",
          bp=heal(0.04) + heal(2 * HITS / 12 * HIT_SIZE), note="once a wave, priced as once a round"),
  boss="Deceptive God")
G(0, "DeceptiveCube", S("energyGain", "special"),
  Passive("Grand Deception", "Once a wave, when any hero would fall, it was only an illusion: that hero is left at 30% "
          "of its max HP, and the enemy that struck it is Confused 30% for 3 s.",
          bp=ANY_SAVE + confuse(3, 0.3), note="a guess: how often it saves a hero"),
  Ability("Rift of Lies", "A green rift tears open over the enemies, and a copy of the wearer steps out beside each "
          "enemy in place and strikes it: 1.3x attack each. Then the copies burst: those enemies are Blinded 25% for "
          "3 s.", 18,
          hit(1.3, 3) + debuff("Blind", 3, 0.25, enemies=3),
          "The two halves of the green rift (Deceptive God's raid sheet, row 4) open over the enemies; his green copies "
          "(row 3, the swing) step out by each one and swing, then dissolve into squares (row 3) with the blue star "
          "burst (row 2) on each."),
  boss="Deceptive God")

# Mad Robot: heat and venting, the beam, the lock, the reactor.
G(0, "MadRobotsShooter", W("critChance"),
  Passive("Overheat", "Each attack heats the shooter: 5% faster attacks, up to 50%. At 50% it overheats: it vents for "
          "1.5 s (no attacks), then fires a 4.5x attack blast at its target and cools down.",
          bp=overheat(0.05, 0.5, 1.5, 4.5)),
  Ability("Extinction Beam", "It charges for a moment, then a screen-long red beam sweeps the enemies: it burns away "
          "their Shields, then hits every enemy on the screen for 2.4x attack and Armor breaks them 10% for 4 s.", 24,
          hit(2.4, price.SCREEN) + debuff("ArmorBreak", 4, 0.1, enemies=price.SCREEN),
          "The twin orbs (Mad Robot's raid sheet, row 3) glow at the muzzle, the thin screen-long beam (row 4) fires, "
          "then the thick one (row 5) sweeps the enemies, with the big burst (row 6) on each."),
  boss="Mad Robot")
G(0, "MadRobotsSword", W("attackSpeed"),
  Passive("Red Edge", "Every 4th attack cuts through its target's armor: it's Armor broken 8% for 4 s.",
          bp=ATTACKS / 4 * debuff("ArmorBreak", 4, 0.08, focus=True)),
  boss="Mad Robot")
G(0, "MadRobotsPlate", A("damageReduction"),
  Passive("Deflector Plating", "Ranged attacks deal 22% less damage to it.",
          points=stat("damageReduction", 0.22, RANGED_HITS),
          note="40% of its hits; more against three of the four raid bosses"),
  Ability("Reactor Purge", "It vents its reactor: every enemy in place takes 1.6x attack, and it gets a Shield of 15% "
          "of its max HP.", 20,
          hit(1.6, 3) + shield(0.15),
          "The plate's red core flares, the twin bursts (Mad Robot's raid sheet, row 3) ring out around the wearer, the "
          "red debris (row 2) sprays over the enemies, and a red Shield hums on it."),
  boss="Mad Robot")
G(0, "MadRobotsHeart", S("attack", "energyGain"),
  Passive("Power Grid", "While it stands, every hero's energy charges 5% faster.", points=4 * stat("energyGain", 0.05)),
  Ability("Overload", "Its core overloads: it attacks 40% faster for 6 s, then vents a red blast: every enemy in place "
          "takes 1.5x attack.", 24,
          buff("Haste", 6, 0.4) + hit(1.5, 3),
          "Red sparks (Mad Robot's raid sheet, row 2) crackle around the wearer while it's fast; then the big burst "
          "(row 6) vents over the enemies in place with the spray of red shards."),
  boss="Mad Robot")
G(0, "MadRobotsCrown", A("energyGain"),
  Passive("Threat Assessment", "Every 8 s it scans the field and locks onto the enemy with the most HP: a red reticle "
          "marks it, and it's Armor broken 18% for 4 s.", bp=12 / 8 * debuff("ArmorBreak", 4, 0.18, focus=True)),
  Ability("System Reboot", "It reboots the team: every hero ends 2 debuffs and gets a Shield of 8% of its max HP.", 18,
          4 * 2 * CLEANSE + price.SHIELD * 0.08,
          "A red scan line (the thin beam, Mad Robot's raid sheet, row 6) runs over the team; each hero's debuffs fall "
          "away in red sparks as its Shield comes up."),
  boss="Mad Robot")

# Gauntlet Titan: the six stones, balance and the inevitable.
G(0, "TitansDualsword", W("attackSpeed"),
  Passive("Perfect Balance", "Above half HP it deals 15% more damage; below half, it takes 15% less.",
          points=stat("attack", 0.15, 1 - LOW) + stat("damageReduction", 0.15, LOW)),
  Ability("Twin Cleave", "It spins the dualsword through the line twice: every enemy in place takes 1.8x attack, "
          "twice.", 24,
          2 * hit(1.8, 3),
          "The wearer spins through the line twice, leaving the purple slash ring (Gauntlet Titan's raid sheet, row 4) "
          "on each enemy."),
  boss="Gauntlet Titan")
G(0, "TitansGauntlet", W("special"),
  Passive("The Six Stones", "Every 4th attack fires the next stone, in turn: Power (2x attack more), Space (also "
          "strikes the enemy at the back for 1.5x), Reality (Blinds the target 30% for 3 s), Soul (heals it 5% of its "
          "max HP), Time (Haste 30% for 4 s) and Mind (Seals the target for 3 s).", bp=ATTACKS / 4 * STONE_BP),
  Ability("Stones of Ruin", "The gold ring forms over the enemies and the six stones lodge in it; 2 s later it bursts: "
          "every enemy in place takes 3x attack, and the enemy with the most HP 2x more.", 24,
          hit(3, 3) + hit(2),
          "The gold ring (Gauntlet Titan's raid sheet, row 4) forms over the enemies, the six stones (row 3) fly into it "
          "(the ring set with the stones, row 4), the rainbow swirl (row 3) spins, then the rainbow blast (row 4) "
          "bursts on them."),
  boss="Gauntlet Titan")
G(0, "TitansPlate", A("damageReduction"),
  Passive("Inevitable", "It takes 1% less damage for each 4% of its HP it's missing, up to 20%.",
          points=stat("damageReduction", min(MISSING / 4, 0.2)), note="a guess: a front hero misses about 35% of its HP"),
  Ability("Titan's Challenge", "It slams the ground and roars: every enemy in place takes 1.2x attack and is Weakened "
          "15% for 4 s, and it Taunts for 4 s.", 26,
          hit(1.2, 3) + debuff("Weaken", 4, 0.15, enemies=3) + price.buff("Taunt", 4),
          "The wearer slams the ground; a purple crescent (Gauntlet Titan's raid sheet, row 2) runs through the line and "
          "purple star bursts (row 2) pop on each enemy."),
  boss="Gauntlet Titan")
G(0, "TitansHelmet", A("energyGain"),
  Passive("Unbowed", "While it stands, enemy specials deal 17% less damage to every hero.",
          bp=team("Guard", 12, 0.17 * SPECIAL_SHARE), note="a guess: a quarter of the damage heroes take is specials"),
  Ability("Restore Balance", "It restores the balance: every hero heals 10% of its max HP, and the hero with the least "
          "HP takes 30% less damage (Guard) for 4 s.", 18,
          price.HEAL * 0.1 + team("Guard", 4, 0.3) / 4,
          "The sparkle ring (Gauntlet Titan's raid sheet, row 2) opens over the team and purple and gold light falls on "
          "each hero; the gold ring (row 4) settles on the hero with the least HP."),
  boss="Gauntlet Titan")
G(0, "TitansGem", S("critChance", "critDamage"),
  Passive("Power Stone", "Every 2nd crit charges the stone to bursting: 2.5x attack more to the target, and it's Armor "
          "broken 15% for 4 s.", bp=CRITS / 2 * (hit(2.5) + debuff("ArmorBreak", 4, 0.15, focus=True)),
          note="more with its CRIT"),
  Ability("Overwhelming Power", "The stone's power floods the wearer for 6 s: it deals 50% more damage (Might) and "
          "attacks 20% faster (Haste).", 22,
          buff("Might", 6, 0.5) + buff("Haste", 6, 0.2),
          "The purple stone flares; purple dust (Gauntlet Titan's raid sheet, row 4) and sparks (row 2) swirl around "
          "the wearer while it's empowered."),
  boss="Gauntlet Titan")

# Dr Demise: lightning and rune circles, power at a price, the retort, the Doombot.
G(0, "DemisesGlove", W("critChance"),
  Passive("Emerald Lightning", "Each attack arcs to the enemy nearest its target for 0.35x attack (or strikes its "
          "target again when it's alone).", bp=ATTACKS * hit(0.35)),
  Ability("Doom's Dominion", "A great rune circle opens under the enemies and three lightning pillars march across it: "
          "every enemy on the screen takes 2.2x attack.", 20,
          hit(2.2, price.SCREEN),
          "The flat circle (Dr Demise's raid sheet, row 3) stretches under the enemies and lights into the circle with "
          "rising lightning; the three lightning pillars (row 3) march across it, with the green starburst (row 4) on "
          "each enemy."),
  boss="Dr Demise")
G(0, "DemisesStaff", W("special"),
  Passive("Forbidden Arts", "It deals 20% more damage, but each of its attacks burns 1% of its max HP (never below "
          "10%).", points=stat("attack", 0.2) - ATTACKS * price.SELF_HEAL["Other"] * 0.01 * POINTS_PER_BP),
  Ability("Rune Pillar", "A rune circle opens under the enemy with the most HP; 2 s later a lightning pillar erupts "
          "from it: 4.5x attack.", 12,
          hit(4.5),
          "The small rune circle (Dr Demise's raid sheet, row 3, first) opens under the strongest enemy; a lightning "
          "pillar (row 3) erupts from it and the sigil burst (row 4) flashes."),
  boss="Dr Demise")
G(0, "DemisesMask", A("lifesteal"),
  Passive("Doom's Retort", "Whenever an enemy uses its special, Doom answers: a lightning pillar strikes it for 2.2x "
          "attack and Armor breaks it 20% for 3 s, and every hero gets 2 energy.",
          bp=ENEMY_SPECIALS * (hit(2.2) + debuff("ArmorBreak", 3, 0.2, focus=True) + energy(2, 4)),
          note="a guess: one enemy special a round"),
  Ability("Doom Unleashed", "It rises in the great rune circle: lightning strikes every enemy on the screen for 1.5x "
          "attack, and every hero deals 20% more damage (Might) for 6 s.", 24,
          hit(1.5, price.SCREEN) + team("Might", 6, 0.2),
          "The great circle crowned with lightning (Dr Demise's raid sheet, row 4, first) spins under the wearer; green "
          "lightning (row 2) rains on every enemy and small runes (row 4) rise around each hero."),
  boss="Dr Demise")
G(0, "DemisesPlate", A("damageReduction"),
  Passive("Doombot", "Once a battle, when it falls, it was a Doombot all along: the real one steps in 2 s later with "
          "50% of its max HP. It also gives +4% max HP.", bp=REVIVE * 50 / 30, points=stat("maxHp", 0.04),
          note="a guess: what a revive is worth"),
  Ability("Force Field", "An emerald force field wraps the team: every hero gets a Shield of 11% of its max HP and "
          "Reflect 20% for 4 s.", 18,
          price.SHIELD * 0.11 + team("Reflect", 4, 0.2),
          "The big rune circle (Dr Demise's raid sheet, row 3) rises over each hero into an emerald dome that glows while "
          "its Shield holds."),
  boss="Dr Demise")
G(0, "DemisesAmulet", S("special", "critChance"),
  Passive("Emerald Malice", "It deals 9% more damage for each debuff on its target, up to 4.",
          points=stat("attack", 0.09 * DEBUFFS), note="a guess: 2 debuffs on its target on average"),
  Ability("Chains of Doom", "Emerald chains bind the enemy with the most HP for 4 s: it's Slowed 40% and Armor broken "
          "20%.", 14,
          debuff("Slow", 4, 0.4) + debuff("ArmorBreak", 4, 0.2, focus=True),
          "A green sigil (Dr Demise's raid sheet, row 3) closes on the strongest enemy and green lightning (row 2) binds "
          "it until the chains fade."),
  boss="Dr Demise")

# Emperor God: each of Dr Demise's five, the same numbers under another name, in ivory and gold.
EMPEROR_PIECES = {
    "DemisesGlove": ("EmperorsHand", "Golden Lightning", "Emperor's Dominion"),
    "DemisesStaff": ("EmperorsScepter", "Divine Arts", "Pillar of Judgement"),
    "DemisesMask": ("MaskOfTheEmperorGod", "Emperor's Retort", "Godhood Unleashed"),
    "DemisesPlate": ("EmperorsRegalia", "Immortal Emperor", "Golden Aegis"),
    "DemisesAmulet": ("GoldenCrescent", "Imperial Malice", "Chains of Heaven"),
}
EMPEROR_WORDS = (("Doom answers", "the Emperor answers"), ("it was a Doombot all along: the real one steps in",
                 "it was only a decoy: the real one steps in"), ("An emerald", "A golden"), ("Emerald", "Golden"),
                 ("emerald", "golden"))


def emperor_text(text):
    for old, new in EMPEROR_WORDS:
        text = text.replace(old, new)
    return text


for item in [i for i in ITEMS if i["boss"] == "Dr Demise"]:
    gear_id, passive_name, ability_name = EMPEROR_PIECES[item["id"]]
    source, move = item["passive"], item["ability"]
    G(0, gear_id, item["stats"], Passive(passive_name, emperor_text(source.text), points=source.points, note=source.note),
      Ability(ability_name, emperor_text(move.text), move.cooldown, move.bp,
              f"{move.name}'s scene (Dr Demise's set) with its green turned to ivory and gold."), boss="Emperor God")

# ---------------------------------------------------------------- Story Act 2 (Technological Warfare, Claude 2026-12-24)
# The owner's 63 pieces, seven for each of its nine chapters: the first two of a chapter's list are Rare, the next two
# Epic, then two Legendary and one Mythic (Claude's reading: the owner's tables give no rarity). A piece's act doesn't
# make it stronger (owner, 2026-12-10), so the budgets are Act 1's.
ACT2 = {1: "Klav", 2: "Mpaku", 3: "Death Monger", 4: "Whirlgust, Whip Hero", 5: "Beatle Hero, Phantom",
        6: "Barber, Yellowcoat", 7: "Snow Tempest, Titanium Guy, Red Dynamo",
        8: "Living Beam, Fire Force, Metal Monger", 9: "Radioactive Guy, Ezzkil Sten, Aldich Kian",
        10: "Canto"}
# Guesses for the new parts, for the balance pass:
STORY_SPECIALS = 2.0  # enemy specials used a round in a story stage (three enemies in place, each every 8 to 12 s)
ABOVE_75 = 0.3  # share of the hits a front hero takes while above 75% HP
ABOVE_75_BACK = 0.7  # share of a round a damage dealer behind a front hero stays above 75% HP
BELOW_30 = 0.2  # share of its damage dealt to enemies below 30% HP
NEXT_ALIVE = 0.9  # a late or second strike still finds its enemy
BATTLE_ROUNDS = 3  # rounds in a story battle, for what happens once at its start
LEAST_HP_SHARE = 0.55  # share of the enemies' damage that goes to the hero with the least HP
SHIELDED = 0.25  # share of a round a front hero keeps a small Shield up
LOW_HEROES = 0.6  # heroes below 40% HP at any time, on average, when the team needs it


def G2(chapter, gear_id, stats, passive, ability=None):
    """A piece of story Act 2. Its `act` is its chapter, as in GearDefinitions, where `storyAct` is 2."""
    G(chapter, gear_id, stats, passive, ability, story=2)


# --- Chapter 1 · Klav: sound and stolen vibranium
G2(1, "VibraniumPulseRifle", W(),
   Passive("Echo Round", "Every 4th attack echoes: 1 s later its target takes 0.5x attack.",
           bp=ATTACKS / 4 * hit(0.5) * NEXT_ALIVE))
G2(1, "VibraniumAegisArmor", A(),
   Passive("Sound Dampening", "Stun, Freeze and Slow last half as long on it.", bp=(1.1 + 0.2 + IMMUNE_SLOW) / 2,
           note="a guess: the holds it shakes off"))
G2(1, "SmugglersHeadset", S("dodge"),
   Passive("On Your Cue", "When another hero uses its ultimate, its next attack deals 37% more damage.",
           bp=OTHER_ULTS * hit(0.37)))
G2(1, "SonicAmplifier", S("special", "attack"),
   Passive("Turn It Up", "When another hero uses its ultimate, it deals 10% more damage for 4 s.",
           points=stat("attack", 0.1, OTHER_ULTS * 4 / 12 * 0.75), note="a guess: some of them overlap"))
G2(1, "ResonanceWarplate", A("energyGain"),
   Passive("Live Conduits", "Every 3rd hit it takes gives it 4 energy.", bp=HITS / 3 * energy(4)))
G2(1, "SonicRuptureGauntlet", W("critChance"),
   Passive("Shattering Note", "Its crits ring through the two enemies nearest the target: 0.5x attack each, and Armor "
           "broken 10% for 2 s.", bp=CRITS * NEXT_ALIVE * (hit(0.5, 2) + debuff("ArmorBreak", 2, 0.1, enemies=2))))
G2(1, "SingularityResonator", S("attack", "energyGain"),
   Passive("Standing Wave", "Every 6 s, a standing wave holds the enemy with the most HP: 0.45x attack, and it's "
           "Stunned for 0.4 s.", bp=12 / 6 * (hit(0.45) + debuff("Stun", 0.4))))
G2(1, "OmegaResonanceCannon", W("special"),
   Passive("Encore", "Its ultimate echoes: 2 s later every enemy in place takes 1.1x attack.", bp=hit(1.1, 3)),
   Ability("White Noise", "Two walls of sound roll over the line: every enemy in place takes 0.9x attack from each, "
           "and is Sealed for 3 s (no specials).", 22, hit(2 * 0.9, 3) + debuff("Seal", 3, enemies=3),
           "The cannon's white-hot chamber bursts: two walls of white sound rings roll over the line one after the "
           "other, and static crackles over every enemy as its voice is cut."))

# --- Chapter 2 · Mpaku: ironwood, snow and the mountain's great gorilla
G2(2, "IronwoodWarSpear", W(),
   Passive("Through the Ranks", "Every 4th attack also runs through the enemy behind the target: 0.45x attack.",
           bp=ATTACKS / 4 * hit(0.45)))
G2(2, "FrostguardCuirass", A(),
   Passive("Cold to the Touch", "The first enemy to hit it each wave is Slowed 25% for 2 s.",
           bp=debuff("Slow", 2, 0.25)))
G2(2, "MountainWarHorn", S("special"),
   Passive("Call to Arms", "At the start of each wave, every hero gets 2 energy.", bp=energy(2, 4)))
G2(2, "AvalancheFangPendant", S("attack", "critDamage"),
   Passive("Rolling Downhill", "When any enemy falls: +5% damage until the wave ends (up to 15%).",
           points=stat("attack", 0.15, 0.5), note="a guess: half of its best on average"))
G2(2, "MountainbreakerMaul", W("critDamage"),
   Passive("Bring Down the Mountain", "Each enemy it finishes brings rocks down on the next: the enemy at the front "
           "takes 1.2x attack and is Stunned for 0.4 s.", bp=KILLS * (hit(1.2) + debuff("Stun", 0.4))))
G2(2, "ApexWarMask", A("damageReduction"),
   Passive("Stare Down", "When it's hit (at most once every 3 s), the attacker is Weakened 15% for 2 s.",
           bp=12 / 3 * debuff("Weaken", 2, 0.15)))
G2(2, "HeartOfTheMountain", S("maxHp", "damageReduction"),
   Passive("Mountain's Shelter", "Every hero below 40% HP regenerates 1.3% of its max HP a second.",
           bp=heal(LOW_HEROES * 12 * 0.013), note="a guess: how many heroes are that low"))
G2(2, "GodpeakCleaver", W("special"),
   Passive("Opening Rite", "The first time it hits each enemy, it strikes again for 0.8x attack and Slows it 15% for "
           "1.5 s.", bp=NEW_ENEMIES * (hit(0.8) + debuff("Slow", 1.5, 0.15)),
           note="an ultimate that hits the whole line opens on all of it"),
   Ability("Godpeak Falls", "The mountain's peak drops on the line: every enemy in place takes 1.5x attack and is "
           "Frozen for 0.75 s.", 24, hit(1.5, 3) + debuff("Freeze", 0.75, enemies=3),
           "Snow blows across the screen, the crystal peak of a mountain drops on the line tip first and shatters, and "
           "its blue shards lock every enemy in ice."))

# --- Chapter 3 · Death Monger: kinetic charge, claws, and a throne's gold
G2(3, "KineticFang", W(),
   Passive("Stored Bite", "When it's hit (at most once every 4 s), its next attack deals 37% more damage.",
           bp=12 / 4 * hit(0.37)))
G2(3, "VibraniumAegis", A(),
   Passive("Perfect Weave", "While above 75% HP, it takes 10% less damage.",
           points=stat("damageReduction", 0.1, ABOVE_75)))
G2(3, "KineticBeads", S("critDamage"),
   Passive("Let It Out", "After its ultimate, its next attack deals 110% more damage.", bp=hit(1.1)))
G2(3, "PulseConduit", S("energyGain", "maxHp"),
   Passive("Shared Pulse", "Every 10 s, every other hero gets 3 energy.", bp=12 / 10 * energy(3, 3)))
G2(3, "Thunderclaw", W("attackSpeed"),
   Passive("Pounce", "Its first attack each wave also leaps at the enemy at the back: 1.65x attack.", bp=hit(1.65)))
G2(3, "TyrantsCarapace", A("energyGain"),
   Passive("Tyrant's Due", "When an enemy uses its special, it gains 4 energy and a Shield of 3.5% of its max HP.",
           bp=STORY_SPECIALS * (energy(4) + shield(0.035)), note="a guess: two enemy specials a round"))
G2(3, "HeartOfTheEclipse", S("damageReduction", "maxHp"),
   Passive("Totality", "Every 12 s the light goes out: every enemy in place misses 13% of its attacks (Blind) for 3 s.",
           bp=debuff("Blind", 3, 0.13, enemies=3)))
G2(3, "SpearOfTheEternalDawn", W("energyGain"),
   Passive("First Light", "Its first attack each wave deals 150% more damage, and its light heals every hero 3.5% of "
           "its max HP.", bp=hit(1.5) + 50 * 0.035),
   Ability("Daybreak", "The spear flies as the sun's first ray: every enemy in place takes 1.7x attack, and every hero "
           "heals 6% of its max HP.", 22, hit(1.7, 3) + 50 * 0.06,
           "The sun rises behind the heroes in a gold half-disc; the spear crosses the line as its first ray, and the "
           "light washes warm over the team."))

# --- Chapter 4 · Whirlgust and Whip Hero: forges, turbines and high voltage
G2(4, "ForgeGuardVest", A(),
   Passive("Heat Shield", "For 5 s after its ultimate, it takes 7% less damage.",
           points=stat("damageReduction", 0.07, 5 / 12)))
G2(4, "Rivetbreaker", W(),
   Passive("Impact Driver", "Every 4th attack deals 45% more damage.", bp=ATTACKS / 4 * hit(0.45)))
G2(4, "ForgeWeldingMask", S("damageReduction"),
   Passive("Arc Flash", "Its first attack each wave Blinds its target 25% for 2 s.", bp=debuff("Blind", 2, 0.25)))
G2(4, "ArcCapacitor", S("critChance", "critDamage"),
   Passive("Arc Jump", "Its crits arc to a second enemy for 1.1x attack.", bp=CRITS * hit(1.1)))
G2(4, "TitanframeArmor", A("attack"),
   Passive("Counterweight", "It deals 0.4% more damage for every 2% of HP it's missing (up to 20%).",
           points=stat("attack", 0.2, MISSING)))
G2(4, "CycloneBlades", W("critChance"),
   Passive("Spin Up", "Each attack: +2% attack speed until the wave ends (up to 12%).",
           points=stat("attackSpeed", 0.086)))
G2(4, "OverdriveReactor", S("attackSpeed", "lifesteal"),
   Passive("Overdrive", "While below 50% HP, it attacks 28% faster.", points=stat("attackSpeed", 0.28, LOW)))
G2(4, "ThunderlashGauntlets", W("attackSpeed"),
   Passive("Second Lash", "Each attack has a 30% chance that the other whip follows: 1.1x attack.",
           bp=ATTACKS * 0.3 * hit(1.1)),
   Ability("Whiplash", "One whip takes the front enemy and the other the back one: 2.1x attack each, and both are "
           "Stunned for 0.6 s.", 18, hit(2.1, 2) + debuff("Stun", 0.6, enemies=2),
           "Two live blue whips crack out, one round the front enemy and one round the back one; a jolt runs down both "
           "and they snap back."))

# --- Chapter 5 · Beatle Hero and Phantom: phasing, gravity and the space between
G2(5, "PhaseVisor", S("critChance"),
   Passive("See-Through", "It has 10% more crit chance against Elites and Bosses.",
           points=stat("critChance", 0.1, TOUGH)))
G2(5, "QuantumDagger", W(),
   Passive("In Two Places", "Every 5th attack also lands on another random enemy: 0.55x attack.",
           bp=ATTACKS / 5 * hit(0.55)))
G2(5, "PhaseStriders", A(),
   Passive("Head Start", "In the first 4 s of each wave, it attacks 12% faster.",
           points=stat("attackSpeed", 0.12, 4 / 12)))
G2(5, "PhaseweaveSuit", A("dodge"),
   Passive("Phase Out", "Every 6th hit passes through it and deals no damage.", bp=HITS / 6 * heal(HIT_SIZE)))
G2(5, "GravimetricGauntlet", W("special"),
   Passive("Collapse", "When any enemy falls, the space it leaves collapses onto the enemy at the front: 0.55x attack.",
           bp=TEAM_KILLS * hit(0.55)))
G2(5, "DimensionalAnchor", S("damageReduction", "energyGain"),
   Passive("Drop Anchor", "It can't be Stunned, Frozen or Slowed, and each time one is stopped it gains 6 energy.",
           bp=1.1 + 0.2 + IMMUNE_SLOW + 0.7 * energy(6), note="a guess: the holds it avoids"))
G2(5, "PhantomExosuit", A("dodge"),
   Passive("Phantom Double", "Every 6 s it leaves an afterimage that takes the next attack in its place.",
           bp=12 / 6 * heal(HIT_SIZE)))
G2(5, "RealitySeverer", W("critDamage"),
   Passive("One Clean Cut", "Every 8th attack deals 270% more damage.", bp=ATTACKS / 8 * hit(2.7)),
   Ability("Cut the World", "One cut through everything: every enemy on the screen takes 2.2x attack, and its armor is "
           "broken 10% for 3 s.", 26, hit(2.2, price.SCREEN) + debuff("ArmorBreak", 3, 0.1, enemies=price.SCREEN),
           "Everything goes still; a thin white line crosses the screen from edge to edge, the world slips along it for "
           "a moment, and it snaps back as the cut lands on everyone."))

# --- Chapter 6 · Barber and Yellowcoat: growing, shrinking and stingers
G2(6, "PymParticleCapsule", S("maxHp"),
   Passive("Crack the Capsule", "The first time each wave it drops below 40% HP, it gets a Shield of 6% of its max HP.",
           bp=shield(0.06)))
G2(6, "QuantumPulsePistol", W(),
   Passive("Quick Draw", "Its first attack each wave deals 110% more damage.", bp=hit(1.1)))
G2(6, "SizeShiftHelmet", A(),
   Passive("Shrink Down", "While below 50% HP, it has 7% more dodge chance.", points=stat("dodge", 0.07, LOW)))
G2(6, "MolecularWeaveSuit", A("lifesteal"),
   Passive("Reweave", "Every 8 s it mends: it ends a debuff on itself and heals 3.5% of its max HP.",
           bp=12 / 8 * (CLEANSE + heal(0.035))))
G2(6, "PymParticleRegulator", S("attack", "special"),
   Passive("Growth Dial", "At the start of each wave: +4% damage until the battle ends (up to 8%).",
           points=stat("attack", 0.074), note="about +7.4% on average over a battle"))
G2(6, "StingerGauntlet", W("attackSpeed"),
   Passive("Double Sting", "Each attack has a 25% chance to fire both emitters: 0.5x attack to its target and 0.5x to "
           "a second enemy.", bp=ATTACKS * 0.25 * hit(0.5, 2)))
G2(6, "ColossusExosuit", A("attack"),
   Passive("Grow Big", "Its ultimate makes it grow for 4 s: each attack also strikes every other enemy in place for "
           "0.37x attack.", bp=ATTACKS * 4 / 12 * hit(0.37, 2)))
G2(6, "QuantumHornetStinger", W("critChance"),
   Passive("Pressure Points", "Every 6th attack stings its target five more times for 0.4x attack.",
           bp=ATTACKS / 6 * hit(0.4, 5)),
   Ability("Shrink and Sting", "The wearer shrinks out of reach (enemies can't target it for 1.5 s) and stings five "
           "times: 1.1x attack each at random enemies.", 18,
           hit(1.1, 5) * 0.95 + heal(1.5 * HITS / 12 * HIT_SIZE),
           "Rings of red light close on the wearer and it shrinks out of sight; the golden stinger zigzags through the "
           "enemies with it, trailing gold specks, stings five times and flies home, and the wearer grows back in a "
           "gold burst."))

# --- Chapter 7 · Snow Tempest, Titanium Guy and Red Dynamo: cold, titanium and the old war's reactors
G2(7, "SteelCombatVest", A(),
   Passive("Fresh Plates", "At the start of each wave, it gets a Shield of 6% of its max HP.", bp=shield(0.06)))
G2(7, "PulseCarbine", W(),
   Passive("Heads Down", "Every 4th attack Weakens its target 10% for 2 s.",
           bp=ATTACKS / 4 * debuff("Weaken", 2, 0.1)))
G2(7, "FrostbittenUshanka", S("attackSpeed"),
   Passive("Cold Stare", "Its first attack on each enemy Slows it 10% for 2 s.",
           bp=NEW_ENEMIES * debuff("Slow", 2, 0.1)))
G2(7, "CryogenicCapacitor", S("energyGain", "special"),
   Passive("Cold Discharge", "Its ultimate also Freezes the enemy with the most HP for 0.8 s.",
           bp=debuff("Freeze", 0.8)))
G2(7, "TitaniumWarplate", A("damageReduction"),
   Passive("Titanium Frame", "It can't be Frozen or Slowed, and it has 4% more max HP.", bp=0.2 + IMMUNE_SLOW,
           points=stat("maxHp", 0.04), note="a guess: the holds it avoids"))
G2(7, "AbsoluteZeroCannon", W("attackSpeed"),
   Passive("Brittle Cold", "Every 6th attack Slows its target 20% for 2 s, and it deals 16% more damage to Slowed or "
           "Frozen enemies.", bp=ATTACKS / 6 * debuff("Slow", 2, 0.2), points=stat("attack", 0.16, 10 / 6 * 2 / 12),
           note="counting only its own Slows"))
G2(7, "DynamoReactor", S("energyGain", "attackSpeed"),
   Passive("Keep It Turning", "Each time it uses its ultimate, it keeps 16 energy for the next.", bp=energy(16)))
G2(7, "CrimsonOverlordArmor", A("damageReduction"),
   Passive("Return Volley", "Every 4th hit it takes fires its chest cannons: 0.55x attack to every enemy in place.",
           bp=HITS / 4 * hit(0.55, 3)),
   Ability("Crimson Curtain", "A curtain of red plates drops in front of the team: every hero takes 25% less damage "
           "(Guard) for 4 s and gets a Shield of 4% of its max HP.", 24, team("Guard", 4, 0.25) + price.SHIELD * 0.04,
           "A curtain of red plates unrolls from the top of the screen in front of the team and hums there, a gold star "
           "flaring on it for each hero, until the Guard ends."))

# --- Chapter 8 · Living Beam, Fire Force and Metal Monger: drones, lasers and a war for sale
G2(8, "HammerTacticalVest", A(),
   Passive("Field Plate", "The first hit it takes each wave deals no damage.", bp=heal(HIT_SIZE)))
G2(8, "HammerPulseCarbine", W(),
   Passive("Hot Reload", "Each enemy it finishes: its next 2 attacks deal 70% more damage.", bp=KILLS * hit(0.7, 2)))
G2(8, "ArmsDealersCase", S("attack"),
   Passive("Mint Condition", "While above 75% HP, it deals 7% more damage.",
           points=stat("attack", 0.07, ABOVE_75_BACK), note="a guess: how long a damage dealer stays that healthy"))
G2(8, "DroneCommandModule", S("attack", "critChance"),
   Passive("Drone Support", "Every 4 s, a drone shoots a random enemy for 0.55x attack.", bp=12 / 4 * hit(0.55)))
G2(8, "TitanAssaultPlating", A("attack"),
   Passive("Brace for It", "When an enemy special hits it, that hit deals only 40% of its damage.",
           bp=heal(HITS * HIT_SIZE * SPECIAL_SHARE * 0.6)))
G2(8, "FirepowerSiegeCannon", W("special"),
   Passive("Siege Fire", "Every 5th attack lobs a shell at the enemy at the back: 0.6x attack, and it Burns (15% of "
           "attack a second, 4 s).", bp=ATTACKS / 5 * (hit(0.6) + debuff("Burn", 4, 0.15))))
G2(8, "LivingLaserCore", S("attack", "special"),
   Passive("Light Sweep", "Every 5 s, a beam sweeps the line: 0.34x attack to every enemy in place.",
           bp=12 / 5 * hit(0.34, 3)))
G2(8, "IronMongerWarplate", A("energyGain"),
   Passive("Market Share", "When any enemy falls, it takes its cut: 4 energy, and it heals 2% of its max HP.",
           bp=TEAM_KILLS * (energy(4) + heal(0.02))),
   Ability("Everything Must Go", "The suit empties its racks: six rockets at random enemies for 1x attack each, then "
           "its chest cannon hits the enemy with the most HP for 3x.", 25, hit(1, 6) * 0.95 + hit(3),
           "Racks open on the suit: six rockets corkscrew up and drop on the enemies one by one, then the chest cannon "
           "fires one thick beam through the strongest."))

# --- Chapter 9 · Radioactive Guy, Ezzkil Sten and Aldich Kian: Extremis
G2(9, "ExtremisReactorCore", S("critDamage", "attack"),
   Passive("Runaway Heat", "It deals 1.7% more damage for each second it isn't hit (up to 17%).",
           points=stat("attack", 0.17, UNHIT)))
G2(9, "InfernoGauntlet", W("critChance"),
   Passive("Set Alight", "Its crits Burn their target (40% of attack a second, 4 s).",
           bp=CRITS * debuff("Burn", 4, 0.4)))
G2(9, "ExtremisOverlordArmor", A("lifesteal"),
   Passive("Too Hot to Touch", "When it's hit (at most once every 3 s), its attacker Burns (12% of attack a second, "
           "3 s). While below 50% HP, it regenerates 1.2% of its max HP a second.",
           bp=12 / 3 * debuff("Burn", 3, 0.12) + heal(LOW * 12 * 0.012)))
# New with the chapter split (owner, 2026-12-24). The Mythic's picture, a pair of molten dragon heads, is the owner's pick.
G2(9, "ExtremisInjector", W(),
   Passive("Hot Dose", "Every 5th attack heals it 2.2% of its max HP.", bp=ATTACKS / 5 * heal(0.022)))
G2(9, "ScorchedDogTags", S("maxHp"),
   Passive("Got Your Back", "When another hero drops below 50% HP (once per hero each wave), that hero regenerates 2.8% "
           "of its max HP a second for 4 s.", bp=ALLY_LOW * heal(0.028 * 4)))
G2(9, "SingedFieldJacket", A(),
   Passive("Nothing Left to Burn", "It can't be Burned or Poisoned.",
           bp=heal(BURN_COST), note="a guess: what Burns and Poisons cost a front hero a round"))
G2(9, "ContainmentVest", A("lifesteal"),
   Passive("Vent the Heat", "Every 6th hit it takes vents its heat: every enemy in place Burns (14% of attack a second, "
           "3 s).", bp=HITS / 6 * debuff("Burn", 3, 0.14, enemies=3)))
G2(9, "DragonfireFists", W("attackSpeed"),
   Passive("Second Bite", "Every 3rd attack, the other fist bites too: 0.55x attack to the target, and it Burns (15% of "
           "attack a second, 3 s).", bp=ATTACKS / 3 * (hit(0.55) + debuff("Burn", 3, 0.15))),
   Ability("Twin Dragon Dance", "The two dragons fly off the fists and cross the line one after the other, 1x attack to "
           "every enemy in place each, and leave it on fire: every enemy in place Burns (30% of attack a second, 4 s).",
           26, hit(1, 3) * 2 + debuff("Burn", 4, 0.3, enemies=3),
           "The fists roar and two molten dragons fly out of them. The first sweeps low through the enemies from the "
           "front, the second dives back over them, and where they cross, columns of fire shoot up under every enemy."))

# --- Chapter 10 · Canto: the Ten Rings
G2(10, "InitiatesSignet", S("energyGain"),
   Passive("First Lesson", "It starts each battle with 20 energy.", bp=energy(20) / BATTLE_ROUNDS,
           note="a guess: a battle of three rounds"))
G2(10, "JadeExecutionBlade", W(),
   Passive("Final Cut", "It deals 25% more damage to enemies below 30% HP.", points=stat("attack", 0.25, BELOW_30)))
G2(10, "InitiatesGi", A(),
   Passive("Block Drill", "Every 5th hit it takes deals half damage.", bp=HITS / 5 * heal(HIT_SIZE / 2)))
G2(10, "TenRingsSentinelArmor", A("damageReduction"),
   Passive("Sentinel's Oath", "While it stands, the hero with the least HP takes 8% less damage.",
           points=stat("damageReduction", 0.08, LEAST_HP_SHARE)))
G2(10, "SovereignsTenRings", S("special", "energyGain"),
   Passive("All Ten", "Its ultimate also sends out all ten rings: each strikes a random enemy for 0.35x attack.",
           bp=hit(0.35, 10) * 0.95),
   Ability("Ten as One", "The ten rings sweep the line as one, 2.4x attack to every enemy in place, then close around "
           "the team: every hero gets a Shield of 6% of its max HP.", 30, hit(2.4, 3) + price.SHIELD * 0.06,
           "Ten rings fly out spinning in a line and sweep over the enemies in one whirl of gold and blue light, then "
           "each hero is closed in a bright ring."))
# New with the chapter split (owner, 2026-12-24).
G2(10, "TempleGuardHalberd", W("critDamage"),
   Passive("Hold the Gate", "When an enemy uses its special, it answers with a 0.85x attack strike.",
           bp=STORY_SPECIALS * hit(0.85)))
G2(10, "JadeDragonStaff", W("energyGain"),
   Passive("Jade Spirit", "Every 7 s, the jade dragon strikes the enemy with the most HP for 0.9x attack and heals the "
           "hero with the least HP 2% of its max HP.", bp=12 / 7 * (hit(0.9) + heal(0.02))))
G2(10, "CantosRoyalRobe", A("energyGain"),
   Passive("Ring Ward", "At the start of each wave and each time it uses its ultimate, it gets a Shield of 5% of its max "
           "HP. While it has a Shield, it takes 8% less damage.", bp=shield(0.05) * 2,
           points=stat("damageReduction", 0.08, SHIELDED), note="a guess: how long the Shields last"))

# ---------------------------------------------------------------- Story Act 3 (Age of Evolution, Claude 2026-12-29)
# Each chapter drops 3 Epics, 2 Legendaries, 2 Mythics and 1 Secret (owner, 2026-12-29). An item sheet has seven of them, in
# this order: an Epic weapon, armor and accessory, a Legendary weapon and armor, a Mythic and the Secret. The eighth, a
# Mythic armor, is on two sheets of its own (Act_3/Mythic_armor, 2026-12-29). Names, stats, passives and abilities are
# Claude's. A piece's act doesn't make it stronger (owner, 2026-12-10).
ACT3 = {1: "Morphique", 2: "Senti Robot", 3: "Jugg Titan", 4: "Bladetooth, Professor Magnet",
        5: "Absorbing Guy, Abom", 6: "B-Bomb, Red Angry Hero", 7: "Wonder Skroll Lieutenant, Bokpai, Wonder Skroll",
        8: "Arkangel, Exudos, Crisis", 9: "Tyran, Aberrant Cro, Mole Guy & Gaginto",
        10: "Rama Tit, Red Centuri, Conqueror"}
# Guesses for the new parts, for the balance pass:
BUSY = 0.7  # share of a damage dealer's hits on enemies that are attacking another hero
WARMED = 0.75  # how much of its best a stack that fills over a wave holds on average
LEARNED = 0.133  # what +5% a special, up to 20%, averages over a battle (STORY_SPECIALS)
GROWN = 0.1  # what +2% for each enemy that falls, up to 16%, averages over a battle
TEAM_CRITS = 6  # crits the whole team lands a round
STRONGEST = 0.35  # the strongest hero's share of the team's damage
BURNING = 0.8  # share of its damage dealt to Burning enemies, with its own burns


def G3(chapter, gear_id, stats, passive, ability=None, planned=None):
    """A piece of story Act 3. Its `act` is its chapter, as in GearDefinitions, where `storyAct` is 3."""
    G(chapter, gear_id, stats, passive, ability, planned=planned, story=3)


# --- Chapter 1 · Morphique: disguises, doubles and the next step
G3(1, "BrotherhoodKnife", W("critDamage"),
   Passive("Knife in the Dark", "It deals 11% more damage to enemies that are attacking another hero.",
           points=stat("attack", 0.11, BUSY), note="a guess: how often its target is busy with someone else"))
G3(1, "BrotherhoodVest", A("lifesteal"),
   Passive("Rally the Cause", "Every 4th hit it takes, every hero gets 1.5 energy.", bp=HITS / 4 * energy(1.5, 4)))
G3(1, "PsionicCirclet", S("energyGain", "special"),
   Passive("Mind Static", "When an enemy uses its special, it's Weakened 20% for 2 s.",
           bp=STORY_SPECIALS * debuff("Weaken", 2, 0.2)))
G3(1, "CrescentReaper", W("attackSpeed"),
   Passive("Follow Through", "Each enemy it finishes: the swing carries on through every other enemy in place for 1.5x "
           "attack.", bp=KILLS * hit(1.5, 2)))
G3(1, "HornguardCarapace", A("attack"),
   Passive("Horns Out", "Every 3rd hit it takes, its horns answer: 0.9x attack to the attacker.",
           bp=HITS / 3 * hit(0.9)))
G3(1, "MetamorphBlades", W("critChance"),
   Passive("Two Faces", "Its attacks change shape in turn: one deals 45% more damage, the next heals it 0.9% of its max "
           "HP.", bp=ATTACKS / 2 * (hit(0.45) + heal(0.009))),
   Ability("Anyone Could Be Her", "Blue doubles of the wearer step out of the line: every enemy in place takes 1.5x "
           "attack and is Confused 15% for 3 s.", 22, hit(1.5, 3) + confuse(3, 0.15, enemies=3),
           "The wearer ripples blue and three running shapes break away from it (Morphique's sheet), one through each "
           "enemy, and a question of blue sparks turns over each head."))
G3(1, "CrownOfEvolution", S("special", "energyGain"),
   Passive("Rapid Mutation", "Every 5 s it mutates, in turn: it deals 25% more damage for 5 s, takes 12% less damage for "
           "5 s, or gets 7 energy.", points=stat("attack", 0.25, 1 / 3) + stat("damageReduction", 0.12, 1 / 3),
           bp=12 / 15 * energy(7)),
   Ability("The Next Step", "The whole team evolves: every hero gets Might 15% and Haste 10% for 5 s, and 2 energy.", 24,
           team("Might", 5, 0.15) + team("Haste", 5, 0.1) + energy(2, 4),
           "The crown's helix unwinds into the air over the team, turns once, and a strand of violet and blue light runs "
           "up through each hero."))
G3(1, "ShapeshiftersHide", A("dodge"),
   Passive("Borrowed Face", "Every 6th hit it takes lands on a double: it deals no damage, and the attacker is Confused "
           "15% for 3 s.", bp=HITS / 6 * (heal(HIT_SIZE) + confuse(3, 0.15))),
   Ability("Perfect Disguise", "It takes the strongest enemy's shape: 1.5x attack to the enemy with the most HP, then it "
           "Taunts and takes 35% less damage (Guard) for 4 s and sends 30% of it back (Reflect).", 22,
           hit(1.5) + price.buff("Taunt", 4) + buff("Guard", 4, 0.35) + buff("Reflect", 4, 0.3),
           "The wearer melts into blue and stands up as a dark copy of the enemy with the most HP."))

# --- Chapter 2 · Senti Robot: targets, orders and machines that learn
G3(2, "HunterRifle", W("critChance"),
   Passive("Target Lock", "Each attack on the same enemy: 2% faster attacks, up to 10% (it starts over on a new enemy).",
           points=stat("attackSpeed", 0.06), note="a guess: about +6% on average"))
G3(2, "HunterPlating", A("damageReduction"),
   Passive("Learning Curve", "Each hit it takes: 1% less damage taken until the wave ends, up to 6%.",
           points=stat("damageReduction", 0.06, WARMED)))
G3(2, "HunterVisor", S("critChance", "critDamage"),
   Passive("Weak Point Scan", "Every 6 s, the enemy with the most HP is Armor broken 13% for 2 s.",
           bp=12 / 6 * debuff("ArmorBreak", 2, 0.13, focus=True)))
G3(2, "HunterBeamCannon", W("special"),
   Passive("Clean Sweep", "Every 3rd attack is a beam that runs on through every enemy behind the target: 0.37x attack.",
           bp=ATTACKS / 3 * hit(0.37, 2)))
G3(2, "PrimeHunterArmor", A("energyGain"),
   Passive("Countermeasures", "When an enemy uses its special, it takes 14% less damage (Guard) for 3 s.",
           bp=STORY_SPECIALS * buff("Guard", 3, 0.14)))
G3(2, "AdaptiveCore", S("attack", "special"),
   Passive("Learned Behavior", "When an enemy uses its special, it learns: +5% damage until the battle ends, up to 20%.",
           points=stat("attack", LEARNED), note="a guess: about +13% on average over a battle"),
   Ability("Search and Destroy", "Every enemy on the screen is locked: 2x attack each, and their armor is broken 10% for "
           "3 s.", 24, hit(2, price.SCREEN) + debuff("ArmorBreak", 3, 0.1, enemies=price.SCREEN),
           "The core opens and gold reticles close on every enemy one after another; then a bolt drops on each (Senti "
           "Robot's sheet)."))
G3(2, "FinalDirective", W("critChance"),
   Passive("Termination Order", "It deals 40% more damage to enemies below 40% HP, and each enemy it finishes gives it "
           "Haste 20% for 4 s.", points=stat("attack", 0.4, LOW_TARGETS), bp=KILLS * buff("Haste", 4, 0.2)),
   Ability("Prime Directive", "One target, one order: the enemy with the most HP takes 5x attack, is Stunned for 0.75 s "
           "and its armor is broken 20% for 4 s.", 20,
           hit(5) + debuff("Stun", 0.75) + debuff("ArmorBreak", 4, 0.2, focus=True),
           "The screen dims to one lit enemy. The great sword hangs over it point down, glowing, and falls."))
G3(2, "OverseerWarplate", A("damageReduction"),
   Passive("Return Fire", "Every 3rd hit it takes deals half damage, and the armor fires back: 0.6x attack to the "
           "attacker.", bp=HITS / 3 * (heal(HIT_SIZE / 2) + hit(0.6))),
   Ability("Hunter Protocol", "It draws the fight to itself: it Taunts and takes 30% less damage (Guard) for 5 s, and gets "
           "10 energy.", 20, price.buff("Taunt", 5) + buff("Guard", 5, 0.3) + energy(10),
           "Three plates of purple light fold out round the wearer and lock, and its core flares."))

# --- Chapter 3 · Jugg Titan: weight, momentum and a serum that works too well
G3(3, "PistonHammer", W("attackSpeed"),
   Passive("Full Stroke", "Every 6th attack deals 40% more damage and Stuns its target for 0.3 s.",
           bp=ATTACKS / 6 * (hit(0.4) + debuff("Stun", 0.3))))
G3(3, "EnhancedCombatVest", A("attackSpeed"),
   Passive("Emergency Dose", "The first time each wave it drops below 50% HP, it regenerates 1.7% of its max HP a second "
           "for 4 s.", bp=heal(0.017 * 4)))
G3(3, "EnhancerSerum", S("attack", "attackSpeed"),
   Passive("Peak Hours", "In the first 5 s of each wave, it deals 18% more damage.",
           points=stat("attack", 0.18, 5 / 12)))
G3(3, "MagmaMace", W("special"),
   Passive("Cracked Ground", "Every 4th attack cracks the ground: 0.35x attack to every other enemy in place, and its "
           "target Burns (10% of attack a second, 3 s).",
           bp=ATTACKS / 4 * (hit(0.35, 2) + debuff("Burn", 3, 0.1))))
G3(3, "UnstoppableArmor", A("damageReduction"),
   Passive("Gather Momentum", "Each attack: +1.5% damage until the wave ends, up to 15%.",
           points=stat("attack", 0.15, WARMED)))
G3(3, "TitansRubyHeart", S("maxHp", "damageReduction"),
   Passive("Heavy Heartbeat", "Every 8 s its heart beats: it gets a Shield of 8% of its max HP, and its next attack deals "
           "80% more damage.", bp=12 / 8 * (shield(0.08) + hit(0.8))),
   Ability("Nothing Stops It", "The wearer runs straight through the line: every enemy in place takes 1.75x attack and is "
           "Stunned for 0.5 s.", 22, hit(1.75, 3) + debuff("Stun", 0.5, enemies=3),
           "The heart thumps, the ground shakes in rings, and a fist of orange force (Jugg Titan's sheet) barrels "
           "through the line and out the other side."))
G3(3, "CataclysmAxe", W("critDamage"),
   Passive("Molten Edge", "Every 3rd attack sets its target on fire (Burn, 15% of attack a second, 4 s), and it deals 12% "
           "more damage to Burning enemies.", bp=ATTACKS / 3 * debuff("Burn", 4, 0.15),
           points=stat("attack", 0.12, BURNING), note="a guess: its target Burns most of the time"),
   Ability("Split the Mountain", "The axe opens the ground under them: every enemy in place takes 2x attack, Burns (30% of "
           "attack a second, 4 s) and has its armor broken 10% for 3 s.", 24,
           hit(2, 3) + debuff("Burn", 4, 0.3, enemies=3) + debuff("ArmorBreak", 3, 0.1, enemies=3),
           "The axe comes down huge at the front; a glowing crack runs along the floor under every enemy and fire "
           "stands up out of it."))
G3(3, "LivingMagmaArmor", A("lifesteal"),
   Passive("Lava Skin", "When it's hit (at most once every 3 s), its attacker Burns (20% of attack a second, 3 s). While "
           "below 50% HP, it takes 10% less damage.",
           bp=12 / 3 * debuff("Burn", 3, 0.2), points=stat("damageReduction", 0.1, LOW)),
   Ability("Walking Volcano", "It Taunts and takes 25% less damage (Guard) for 4 s, and every enemy in place Burns (25% of "
           "attack a second, 4 s).", 20,
           price.buff("Taunt", 4) + buff("Guard", 4, 0.25) + debuff("Burn", 4, 0.25, enemies=3),
           "Cracks of fire open all over the wearer and embers pour off it onto the line."))

# --- Chapter 4 · Bladetooth and Professor Magnet: claws, and everything metal
G3(4, "MagneticLance", W("special"),
   Passive("Pulled In", "Every 5th attack is drawn on to the enemy at the back: 0.8x attack.",
           bp=ATTACKS / 5 * hit(0.8)))
G3(4, "ScrapIronPlate", A("damageReduction"),
   Passive("Scrap Collector", "When any enemy falls, its metal flies onto the plate: a Shield of 3% of its max HP.",
           bp=TEAM_KILLS * shield(0.03)))
G3(4, "LodestonePendant", S("damageReduction", "maxHp"),
   Passive("Return to Sender", "When a ranged enemy hits it, the shot flies back: 0.5x attack to that enemy.",
           bp=HITS * RANGED_HITS * hit(0.5)))
G3(4, "BladetoothsClaws", W("lifesteal"),
   Passive("Feral", "Its crits leave claw marks: its target Bleeds (30% of attack a second, 4 s), and it heals 2% of its "
           "max HP.", bp=CRITS * (debuff("Bleed", 4, 0.3) + heal(0.02))))
G3(4, "MagnetsRegalia", A("energyGain"),
   Passive("Iron Filings", "Every 5th hit it takes, filings burst out of it: every enemy in place has its armor broken 8% "
           "for 3 s.", bp=HITS / 5 * debuff("ArmorBreak", 3, 0.08, enemies=3)))
G3(4, "CrownOfPolarity", S("special", "energyGain"),
   Passive("North and South", "Every 6 s its poles switch, in turn: every enemy in place has its armor broken 10% for "
           "3 s, or every hero gets a Shield of 2.5% of its max HP.",
           bp=debuff("ArmorBreak", 3, 0.1, enemies=3) + price.SHIELD * 0.025),
   Ability("Iron Storm", "Every scrap of metal in the room flies: eight hits of 0.75x attack at random enemies, and every "
           "enemy in place has its armor broken 12% for 4 s.", 24,
           hit(0.75, 8) * 0.95 + debuff("ArmorBreak", 4, 0.12, enemies=3),
           "The crown rises, violet field lines arch over the screen, and shards of metal (Professor Magnet's sheet) "
           "stream along them into the enemies."))
G3(4, "PoleshiftBlade", W("attackSpeed"),
   Passive("Long Arm", "Each attack also throws a shard at the enemy at the back: 0.42x attack.",
           bp=ATTACKS * hit(0.42)),
   Ability("Crush the Field", "The enemies are dragged together and crushed: every enemy in place takes 2.4x attack and is "
           "Stunned for 0.75 s.", 26, hit(2.4, 3) + debuff("Stun", 0.75, enemies=3),
           "The blade stands in the middle of the line, its violet orb opens, metal plates slam in from both sides and "
           "close on the enemies."))
G3(4, "MagneticSovereignArmor", A("dodge"),
   Passive("Repulsion", "Each hit it takes has a 25% chance to throw the attacker back: 0.6x attack, and it's Stunned for "
           "0.5 s.", bp=HITS * 0.25 * (hit(0.6) + debuff("Stun", 0.5))),
   Ability("Magnetic Shell", "A field closes round the team: every hero takes 20% less damage (Guard) for 4 s and gets a "
           "Shield of 4% of its max HP.", 20, team("Guard", 4, 0.2) + price.SHIELD * 0.04,
           "Field lines arch from the wearer over each hero and plates of metal hang on them."))

# --- Chapter 5 · Absorbing Guy and Abom: radiation, and taking it in
G3(5, "GammaKnuckles", W("critDamage"),
   Passive("Bad Temper", "While below 50% HP, it deals 25% more damage.", points=stat("attack", 0.25, LOW)))
G3(5, "GammaHazardPlate", A("lifesteal"),
   Passive("Soak It Up", "Every 4th hit it takes heals it 3.3% of its max HP.", bp=HITS / 4 * heal(0.033)))
G3(5, "GammaShardNecklace", S("critChance", "attack"),
   Passive("Fallout", "When an enemy it hit falls, every enemy left in place is Poisoned (1% of its max HP a second, 4 s).",
           bp=HIT_KILLS * debuff("Poison", 4, 0.01, enemies=2)))
G3(5, "IrradiatedGauntlet", W("maxHp"),
   Passive("Half-Life", "Every 5th attack hits for 0.35x attack more, and its target is Poisoned (1% of its max HP a "
           "second, 6 s).", bp=ATTACKS / 5 * (hit(0.35) + debuff("Poison", 6, 0.01))))
G3(5, "GammaReactorPlate", A("attack"),
   Passive("Meltdown", "The first time each wave it drops below 50% HP, it melts down: 0.8x attack to every enemy in "
           "place.", bp=hit(0.8, 3)))
G3(5, "AbominableHeart", S("maxHp", "attack"),
   Passive("Bigger Every Time", "When any enemy falls: +2% damage until the battle ends, up to 16%, and it heals 1.5% of "
           "its max HP.", points=stat("attack", GROWN), bp=TEAM_KILLS * heal(0.015),
           note="a guess: about +10% on average over a battle"),
   Ability("Gamma Quake", "Something huge lands on the line: every enemy in place takes 1.85x attack and is Poisoned (1% "
           "of its max HP a second, 6 s).", 22, hit(1.85, 3) + debuff("Poison", 6, 0.01, enemies=3),
           "The heart beats green; two great stones with green cracks (Abom's sheet) come down on the line and green "
           "crystals burst up under the enemies."))
G3(5, "GammaKingsGauntlet", W("critDamage"),
   Passive("Twice the Fist", "Every 4th attack deals 110% more damage, and its target is Poisoned (1% of its max HP a "
           "second, 4 s).", bp=ATTACKS / 4 * (hit(1.1) + debuff("Poison", 4, 0.01))),
   Ability("Ground Zero", "The enemy with the most HP takes 4.5x attack, and the shock runs out: every enemy in place takes "
           "1.5x attack and is Poisoned (1% of its max HP a second, 6 s).", 26,
           hit(4.5) + hit(1.5, 3) + debuff("Poison", 6, 0.01, enemies=3),
           "The gauntlet drops out of the sky like a meteor onto the strongest enemy; a green dome swells out from it "
           "over the whole line and leaves the floor glowing."))
G3(5, "AbsorbingHide", A("damageReduction"),
   Passive("Hard as What Hits It", "Each hit it takes: 1.2% less damage taken until the wave ends, up to 12%.",
           points=stat("damageReduction", 0.12, WARMED)),
   Ability("Stone, Steel, Anything", "It turns to stone, then steel: it takes 40% less damage (Guard) and sends 40% of it "
           "back (Reflect) for 5 s.", 20, buff("Guard", 5, 0.4) + buff("Reflect", 5, 0.4),
           "The wearer turns gray as rock from the feet up, then a bright line runs over it and it shines like steel."))

# --- Chapter 6 · B-Bomb and Red Angry Hero: soldiers, heat and pressure
G3(6, "BreachingHammer", W("special"),
   Passive("Breach and Clear", "Its first attack each wave also hits every enemy in place for 0.55x attack.",
           bp=hit(0.55, 3)))
G3(6, "GammaTrooperArmor", A("dodge"),
   Passive("Dig In", "In the first 6 s of each wave, it takes 9% less damage.",
           points=stat("damageReduction", 0.09, 6 / 12)))
G3(6, "CommandersAmulet", S("special", "critChance"),
   Passive("Open Fire", "Each time it uses its ultimate, every other hero deals 8% more damage (Might) for 4 s.",
           bp=team("Might", 4, 0.08) * 0.75))
G3(6, "RedHotAxe", W("attackSpeed"),
   Passive("Running Hot", "For 5 s after its ultimate, it attacks 21% faster.",
           points=stat("attackSpeed", 0.21, 5 / 12)))
G3(6, "PressurePlateArmor", A("attack"),
   Passive("Under Pressure", "Each hit it takes: +1.5% damage until the wave ends, up to 15%.",
           points=stat("attack", 0.15, WARMED)))
G3(6, "RedlineCore", S("attack", "critDamage"),
   Passive("Chain Detonation", "Every 5th crit the team lands goes off: 0.9x attack to every enemy in place.",
           bp=TEAM_CRITS / 5 * hit(0.9, 3), note="a guess: six team crits a round"),
   Ability("Red Alert", "Five charges go off at random enemies for 1x attack each, and every enemy in place Burns (35% of "
           "attack a second, 4 s).", 24, hit(1, 5) * 0.95 + debuff("Burn", 4, 0.35, enemies=3),
           "A warning light turns over the screen; five round charges bounce into the line, blink faster and faster, and "
           "go off one after another in orange."))
G3(6, "AxeOfTheRedGeneral", W("critChance"),
   Passive("Rules of Engagement", "Its crits set their target on fire (Burn, 45% of attack a second, 4 s), and it deals "
           "20% more damage to Elites and Bosses.", bp=CRITS * debuff("Burn", 4, 0.45),
           points=stat("attack", 0.2, TOUGH)),
   Ability("Last Warning", "The axe falls three times, harder each time: every enemy in place takes 0.8x, 1x and 1.4x "
           "attack.", 22, hit(0.8 + 1 + 1.4, 3),
           "The axe hangs in the air over the line and comes down three times. Each landing is bigger: a ring of dust, a "
           "ring of sparks, then a wall of orange fire (Red Angry Hero's sheet)."))
G3(6, "SupergammaArmor", A("lifesteal"),
   Passive("Never Cools Down", "While below 50% HP, it deals 30% more damage and regenerates 1.3% of its max HP a second.",
           points=stat("attack", 0.3, LOW), bp=heal(LOW * 12 * 0.013)),
   Ability("Boiling Over", "For 6 s it deals 40% more damage (Might) and attacks 20% faster (Haste).", 20,
           buff("Might", 6, 0.4) + buff("Haste", 6, 0.2),
           "Steam bursts from the seams, the wearer glows orange at the edges, and the air shakes over it."))

# --- Chapter 7 · Wonder Skroll, his Lieutenant and Bokpai: faces and powers that belong to someone else
G3(7, "InfiltratorsKris", W("critChance"),
   Passive("Double Agent", "Its first attack each wave Confuses its target 20% for 3 s.", bp=confuse(3, 0.2)))
G3(7, "SkrollSkinsuit", A("dodge"),
   Passive("Stretch With It", "Every 3rd hit it takes deals half damage.", bp=HITS / 3 * heal(HIT_SIZE / 2)))
G3(7, "SkrollGenomeMedallion", S("energyGain", "special"),
   Passive("Copycat", "When another hero uses its ultimate, it gets 4 energy.", bp=OTHER_ULTS * energy(4)))
G3(7, "FrostclawGauntlet", W("critChance"),
   Passive("Cold Grip", "Each attack chills its target. The 5th chill Freezes it for 0.6 s (a Boss takes 1.2x attack "
           "instead).", bp=ATTACKS / 5 * debuff("Freeze", 0.6)))
G3(7, "CrystalbackArmor", A("damageReduction"),
   Passive("Ice Thorns", "Every 4th hit it takes, ice bites back: 0.5x attack to the attacker, and it's Slowed 17% for "
           "2 s.", bp=HITS / 4 * (hit(0.5) + debuff("Slow", 2, 0.17))))
G3(7, "FourfoldSigil", S("special", "attack"),
   Passive("Stolen Powers", "Every 4 s it borrows a power, in turn: Stone (a Shield of 6% of its max HP), Flame (1.1x "
           "attack to a random enemy), Ice (Freezes the enemy with the most HP for 0.55 s) and Force (7 energy).",
           bp=12 / 4 * (shield(0.06) + hit(1.1) + debuff("Freeze", 0.55) + energy(7)) / 4),
   Ability("All Four at Once", "Every enemy in place takes 1.2x attack, Burns (20% of attack a second, 4 s) and is Slowed "
           "20% for 2 s, and every hero gets a Shield of 2% of its max HP.", 26,
           hit(1.2, 3) + debuff("Burn", 4, 0.2, enemies=3) + debuff("Slow", 2, 0.2, enemies=3) + price.SHIELD * 0.02,
           "The sigil's four gems leave it one by one: a rock lands on the line, fire runs over it, ice closes on it, and "
           "a clear dome opens over the heroes."))
G3(7, "WonderFist", W("special"),
   Passive("Rock, Fire, Ice", "Every 2nd attack borrows the next power, in turn: Rock (90% more damage), Fire (Burn, 28% of "
           "attack a second, 3 s) and Ice (Slow 25%, 1.5 s).",
           bp=ATTACKS / 2 * (hit(0.9) + debuff("Burn", 3, 0.28) + debuff("Slow", 1.5, 0.25)) / 3),
   Ability("Wonder Punch", "The fist grows as big as a house: every enemy in place takes 2.8x attack and Burns (20% of "
           "attack a second, 4 s).", 24, hit(2.8, 3) + debuff("Burn", 4, 0.2, enemies=3),
           "The rock fist swells until it fills half the screen, catches fire, drives through the whole line (Wonder "
           "Skroll's sheet), and breaks up behind it in rock and ice."))
G3(7, "UnseenMantle", A("energyGain"),
   Passive("Force Bubble", "Every 10 s, the hero with the least HP gets a Shield of 18% of its max HP.",
           bp=12 / 10 * price.SHIELD / 4 * 0.18),
   Ability("Nobody There", "The wearer vanishes (enemies can't target it for 3 s) and heals 5% of its max HP, and every "
           "hero gets a Shield of 6% of its max HP.", 20,
           heal(3 * HITS / 12 * HIT_SIZE) + heal(0.05) + price.SHIELD * 0.06,
           "The wearer fades from the feet up until only its outline is left, and a clear bubble closes on each hero."))

# --- Chapter 8 · Arkangel, Exudos and Crisis: wings, the first one, and who gets to stay
G3(8, "CelestialKhopesh", W("lifesteal"),
   Passive("Cull the Weak", "Every 4th attack also cuts the enemy with the least HP: 0.65x attack.",
           bp=ATTACKS / 4 * hit(0.65)))
G3(8, "TempleGuardianCuirass", A("energyGain"),
   Passive("Still Standing", "At the start of each wave, it heals 6.5% of its max HP.", bp=heal(0.065)))
G3(8, "GeneSealPendant", S("maxHp", "lifesteal"),
   Passive("Natural Selection", "When an enemy it hit falls, it heals 4.4% of its max HP.",
           bp=HIT_KILLS * heal(0.044)))
G3(8, "ArkangelsWingblade", W("attackSpeed"),
   Passive("Loose Feathers", "Each attack has a 35% chance to shed a steel feather at a random enemy: 0.7x attack.",
           bp=ATTACKS * 0.35 * hit(0.7)))
G3(8, "HorsemansPlate", A("attack"),
   Passive("Ride Out", "Each time it uses its ultimate, it takes 28% less damage (Guard) for 3 s.",
           bp=buff("Guard", 3, 0.28)))
G3(8, "CrownOfTheFirstOne", S("attack", "maxHp"),
   Passive("Favor the Fittest", "Every 8 s, the hero with the most attack deals 25% more damage (Might) for 4 s.",
           bp=12 / 8 * price.TEAM["Might"] * STRONGEST * 0.25 * 4,
           note="a guess: the strongest hero deals about a third of the team's damage"),
   Ability("Only the Strong Remain", "Every enemy in place takes 2x attack, and the one with the least HP 3x more.", 24,
           hit(2, 3) + hit(3),
           "The crown rises and a core of blue light wakes behind it; giant blue fists (Crisis's sheet) drop on the line, "
           "the core flares, and one more, slower and bigger, drops on the weakest."))
G3(8, "ScepterOfEvolution", W("energyGain"),
   Passive("Rewritten", "Every 4th attack rewrites its target: 0.4x attack more, and it's Weakened 15% for 4 s.",
           bp=ATTACKS / 4 * (hit(0.4) + debuff("Weaken", 4, 0.15))),
   Ability("Rewrite the Code", "Every enemy in place takes 1.6x attack and falls into Despair for 4 s: 20% less damage, and "
           "its special charges at half speed.", 26, hit(1.6, 3) + debuff("Despair", 4, 0.2, enemies=3),
           "A tall helix of blue light rises under each enemy; its rungs flip one by one from blue to gray, and the "
           "helix snaps shut on them."))
G3(8, "CelestialColossusArmor", A("damageReduction"),
   Passive("Outgrow Them", "When any enemy falls: 2% more max HP until the battle ends, up to 20%. It also takes 3% less "
           "damage.", points=stat("maxHp", GROWN) + stat("damageReduction", 0.03),
           note="a guess: about +10% on average over a battle"),
   Ability("Stand of the Giant", "It Taunts and takes 30% less damage (Guard) for 5 s, and heals 5% of its max HP.", 20,
           price.buff("Taunt", 5) + buff("Guard", 5, 0.3) + heal(0.05),
           "The wearer swells to twice its size with blue light in the seams, and stamps."))

# --- Chapter 9 · Tyran, Aberrant Cro, Mole Guy & Gaginto: what lives under the floor
G3(9, "MoloidCleaver", W("critDamage"),
   Passive("From Below", "Every 6 s, something digs up under a random enemy: 0.85x attack.",
           bp=12 / 6 * hit(0.85)))
G3(9, "StonehideArmor", A("damageReduction"),
   Passive("Bedrock", "While below 50% HP, it takes 15% less damage.", points=stat("damageReduction", 0.15, LOW)))
G3(9, "EmeraldClawAmulet", S("lifesteal", "critChance"),
   Passive("Feeding Time", "Each crit heals it 4.5% of its max HP.", bp=CRITS * heal(0.045)))
G3(9, "VolcanicMaul", W("special"),
   Passive("Aftershock", "Every 4th attack: 1 s later the ground shakes, 0.33x attack to every enemy in place.",
           bp=ATTACKS / 4 * hit(0.33, 3)))
G3(9, "ThreeHeadedDragonMail", A("attack"),
   Passive("Three Mouths to Feed", "Every 4th hit it takes, all three heads bite: 0.4x attack each at random enemies.",
           bp=HITS / 4 * hit(0.4, 3)))
G3(9, "ScepterOfTheUnderground", W("energyGain"),
   Passive("Monster Call", "Every 7 s a giant hand comes up through the floor: 0.65x attack to every enemy in place.",
           bp=12 / 7 * hit(0.65, 3)),
   Ability("Gaginto Wakes", "The floor lifts and he comes up: every enemy in place takes 2.2x attack and is Stunned for "
           "0.5 s.", 26, hit(2.2, 3) + debuff("Stun", 0.5, enemies=3),
           "Dust falls and the floor bulges in green cracks, then jaws of rock and crystal (Mole Guy & Gaginto's sheet), "
           "one row out of the floor and one from above, close on the whole line and snap."))
G3(9, "HeartOfTheDeep", S("special", "attack"),
   Passive("King of Monsters", "While it stands, every hero deals 4.5% more damage.",
           points=4 * stat("attack", 0.045)),
   Ability("Wake the Deep", "Three tremors run through the line: every enemy in place takes 0.9x attack from each and is "
           "Slowed 25% for 3 s.", 28, 3 * hit(0.9, 3) + debuff("Slow", 3, 0.25, enemies=3),
           "The amulet's emerald opens like an eye. Three waves of rock roll through the line from the front, each "
           "higher than the last, with green light in the cracks."))
G3(9, "CrystalGolemArmor", A("lifesteal"),
   Passive("Crystal Growth", "Every 4 s a crystal grows on it: a Shield of 6% of its max HP.",
           bp=12 / 4 * shield(0.06)),
   Ability("Crystal Cavern", "Crystals break out all round: every enemy in place takes 1.1x attack, and every hero gets a "
           "Shield of 7% of its max HP.", 20, hit(1.1, 3) + price.SHIELD * 0.07,
           "Green crystals grow up from the floor in two rows, one under the enemies and one in front of the heroes."))

# --- Chapter 10 · Rama Tit, Red Centuri and Conqueror: stolen seconds
G3(10, "ChronalBlade", W("attackSpeed"),
   Passive("Lost Time", "Every 4th attack steals a second: its target is Slowed 10% for 2 s, and it attacks 5% faster for "
           "2 s.", bp=ATTACKS / 4 * debuff("Slow", 2, 0.1), points=stat("attackSpeed", 0.05, ATTACKS / 4 * 2 / 12)))
G3(10, "TimekeepersSuit", A("dodge"),
   Passive("Turn Back the Clock", "The first time each wave it drops below 50% HP, it heals 6.7% of its max HP.",
           bp=heal(0.067)))
G3(10, "WingsOfTimeAmulet", S("attackSpeed", "energyGain"),
   Passive("Time Flies", "At the start of each wave, every hero attacks 6% faster (Haste) for 3 s.",
           bp=team("Haste", 3, 0.06)))
G3(10, "CenturisWarAxe", W("critDamage"),
   Passive("Press the Advantage", "After each crit, its next attack deals 160% more damage.", bp=CRITS * hit(1.6)))
G3(10, "CenturisWarPlate", A("damageReduction"),
   Passive("Royal Guard", "When any hero uses its ultimate, it gets a Shield of 3.4% of its max HP.",
           bp=(OTHER_ULTS + 1) * shield(0.034)))
G3(10, "Chronosphere", S("energyGain", "attackSpeed"),
   Passive("Borrowed Time", "Every 6 s, every hero gets 3 energy.", bp=12 / 6 * energy(3, 4)),
   Ability("Stop the Clock", "Every enemy in place is stopped for 1.3 s (Time Stop: it can't act and takes 20% more "
           "damage).", 26, debuff("TimeStop", 1.3, 0.2, enemies=3),
           "The rings turn faster and faster and stop dead. The enemies' side goes gray behind a line of light and a clock "
           "(the Conqueror's sheet) hangs over it, still; the second hand ticks, and it bursts."))
G3(10, "EternitysEdge", W("special"),
   Passive("It Already Happened", "Every attack lands again 2 s later: 0.45x attack.",
           bp=ATTACKS * hit(0.45) * 0.93, note="a guess: its target is still there 93% of the time"),
   Ability("The Final Hour", "Every hour strikes at once: every enemy on the screen takes 2.2x attack, and every hero gets "
           "10 energy.", 30, hit(2.2, price.SCREEN) + energy(10, 4),
           "A great clock face opens behind the enemies. Twelve blades of light stand on its numbers, strike one after "
           "another round the dial, and close on the middle."))
G3(10, "ConquerorsChronalArmor", A("energyGain"),
   Passive("Future Self", "Once a wave, when it would fall, its future self steps in: it's left at 15% HP instead. Each "
           "time it uses its ultimate, it heals 7% of its max HP.", bp=FALL_SAVE + heal(0.07)),
   Ability("Paradox", "Time runs for one side only: every hero attacks 15% faster (Haste) for 5 s.", 20,
           team("Haste", 5, 0.15),
           "A ring of clock light turns backward round the team while the enemies' side turns gray for a blink."))

# ---------------------------------------------------------------- The guilds' bag (Claude, 2026-12-30)
# Silence and sound, after Dark Bolt. His own kit saves up quiet and stops one special a while (Not a Word) and echoes
# (One Word), so none of these does (Decided 8): they answer specials, cut enemies off mid-word and finish them.
EXECUTE = 0.36  # how often an enemy near its end is one it's hitting, and no boss (a guess)
HINDER = price.ENEMY["Seal"]  # a special a second later is a second Sealed

G(0, "KingsTuningFork", W("critChance"),
  Passive("Perfect Pitch", "Each crit rings out: two enemies near its target take 0.8x attack each.",
          bp=CRITS * hit(0.8, 2)), boss="Silent King's Bag")
G(0, "SoundproofPlate", A("damageReduction"),
  Passive("Dead Air", "Enemy specials deal 26% less damage to it.",
          points=stat("damageReduction", 0.26, SPECIAL_SHARE), note="a guess: a quarter of the damage it takes is specials"),
  boss="Silent King's Bag")
G(0, "RoyalEarpiece", S("energyGain", "special"),
  Passive("Listening In", "Whenever another hero uses its ultimate, it gets 5.5 energy.", bp=OTHER_ULTS * energy(5.5)),
  boss="Silent King's Bag")
G(0, "Shoutbreaker", W("attackSpeed"),
  Passive("Cut Off", "Each attack has a 25% chance to cut its target off: 1x attack more, and its special comes 1.2 s "
          "later.", bp=ATTACKS * 0.25 * (hit(1) + 1.2 * HINDER)),
  Ability("Wall of Sound", "The hammer comes down and a wall of sound rolls through the line: every enemy in place takes "
          "1.5x attack and is Stunned for 0.5 s.", 20,
          hit(1.5, 3) + debuff("Stun", 0.5, enemies=3),
          "The hammer drops into the ground in front of the wearer, and Dark Bolt's rings of sound roll out of it along "
          "the floor, lifting each enemy as they pass."), boss="Silent King's Bag")
G(0, "VowOfSilence", A("damageReduction"),
  Passive("Hold Your Breath", "Whenever an enemy uses its special, every hero gets a Shield of 5.5% of its max HP.",
          bp=ENEMY_SPECIALS * 60 * 0.055, note="a guess: one enemy special a round"),
  Ability("Silence Falls", "Everything goes quiet: every enemy in place is Sealed and Weakened 20% for 4 s.", 22,
          debuff("Seal", 4, enemies=3) + debuff("Weaken", 4, 0.2, enemies=3),
          "The color drains out of the field and a dark ring closes on every enemy at once, without a sound."),
  boss="Silent King's Bag")
G(0, "TheUnspoken", S("critDamage", "special"),
  Passive("Tip of the Tongue", "Every 6 s in a fight, its next attack deals 170% more damage.", bp=12 / 6 * hit(1.7)),
  Ability("Break the Silence", "Everything it never said, at once: every enemy in place takes 1.8x attack, and the one "
          "with the most HP takes 3.6x more.", 24,
          hit(1.8, 3) + hit(3.6),
          "The pendant's crack opens and a beam of white sound goes through the whole line, then folds together on the "
          "strongest enemy and bursts."), boss="Silent King's Bag")
G(0, "TheLastWord", W("critDamage"),
  Passive("End of Discussion", "An enemy it hits below 8% HP falls (not a Boss), and each enemy it finishes gives every "
          "hero 2 energy.", bp=0.08 * price.TEAM_RATE * 12 * EXECUTE + 1.5 * energy(2, 4),
          note="a guess: it finishes about 1.5 enemies a round"),
  Ability("And That's Final", "It's said once. Every enemy on the screen takes 2.6x attack and is Sealed for 3 s.", 26,
          hit(2.6, price.SCREEN) + debuff("Seal", 3, enemies=price.SCREEN),
          "The blade is raised and the field goes dark, but for its edge. It comes down once: one white line across the "
          "whole screen, and a moment later every enemy on it is thrown back by the sound."),
  boss="Silent King's Bag")

# Dunphy the Duck: his six shells, how he ducks, the rockets that go up now and come down later, and a duck's own calm:
# water off its back, paddling under the surface, a decoy, a nest egg.
G(0, "Quackshot", W("attackSpeed"),
  Passive("Empty the Drum", "Every 6th attack empties the drum: six more shots at random enemies, 0.25x attack each.",
          bp=ATTACKS / 6 * hit(0.25, 6)), boss="Dunphy the Duck")
G(0, "DownVest", A("damageReduction"),
  Passive("Off Its Back", "Water off a duck: it can't be Slowed, Weakened, Blinded or Armor broken, and it takes 3% less "
          "damage.", bp=IMMUNE_SLOW + 0.8, points=stat("damageReduction", 0.03), note="a guess: the debuffs it avoids"),
  boss="Dunphy the Duck")
G(0, "PowerTie", S("special", "energyGain"),
  Passive("Strictly Business", "After its ultimate, its next 3 attacks deal 80% more damage.", bp=hit(0.8, 3)),
  boss="Dunphy the Duck")
G(0, "WebbedWarBoots", A("dodge", True),
  Passive("Calm on Top", "+2% dodge. Under the surface it's paddling like mad: each dodge makes it attack 20% faster "
          "for 4 s.", bp=DODGES * buff("Haste", 4, 0.2), points=stat("dodge", 0.02)),
  Ability("Put Your Foot Down", "Both boots come down on the line: every enemy in place takes 1.7x attack and is Stunned "
          "for 0.4 s.", 20,
          hit(1.7, 3) + debuff("Stun", 0.4, enemies=3),
          "The boots drop out of the sky, ten times their size, and slap down on the whole line. The floor cracks and "
          "every enemy hops."), boss="Dunphy the Duck")
G(0, "DecoyDuck", S("maxHp", "damageReduction"),
  Passive("Sitting Duck", "At the start of each wave and every 8 s, it puts out a decoy that takes the next attack in its "
          "place.", bp=(1 + 12 / 8) * heal(HIT_SIZE)),
  Ability("It's a Trap", "The decoy waddles off and enemies can't target the wearer for 2 s. Then it goes off: 2.2x attack "
          "to every enemy in place.", 22,
          heal(2 * HITS / 12 * HIT_SIZE) + hit(2.2, 3),
          "The wearer steps out of sight and the wind-up duck rolls into the middle of the line, its red light blinking "
          "faster and faster. It goes off."), boss="Dunphy the Duck")
G(0, "MallardPlate", A("damageReduction"),
  Passive("Get Down!", "Whenever an enemy uses its special, it ducks: it takes 15% less damage for 4 s, and the next hit "
          "on it does nothing.",
          bp=ENEMY_SPECIALS * (heal(SPECIAL_SHARE * HITS * HIT_SIZE) + buff("Guard", 4, 0.15)),
          note="a guess: a quarter of the damage it takes is specials"),
  Ability("Shoulder Pods", "Every hero gets Guard (25% less damage, 4 s), and four rockets from the shoulders hit random "
          "enemies for 1.4x attack each.", 26,
          team("Guard", 4, 0.25) + hit(1.4, 4) * 0.95,
          "The armor's two pods open over the wearer's shoulders. Four rockets climb out of the top of the screen, and "
          "come down one after the other."), boss="Dunphy the Duck")
G(0, "NestEgg", S("energyGain", "maxHp"),
  Passive("Interest", "Every 10 s it pays out: every hero heals 4% of its max HP and gets 2.5 energy.",
          bp=12 / 10 * (price.HEAL * 0.04 + energy(2.5, 4))),
  Ability("It's Hatching", "The egg cracks open: every hero gets a Shield of 8% of its max HP and deals 20% more damage "
          "(Might) for 6 s.", 28,
          price.SHIELD * 0.08 + team("Might", 6, 0.2),
          "The egg settles in front of the team and shakes, light coming out of its cracks. It bursts, and the light goes "
          "to every hero."), boss="Dunphy the Duck")
G(0, "Quackmageddon", W("critDamage"),
  Passive("What Goes Up", "Every 4th attack sends a rocket up. 3 s later it comes down on the enemy with the most HP for 2x "
          "attack.", bp=ATTACKS / 4 * hit(2)),
  Ability("The Sky Is Falling", "Every enemy on the screen takes 4x attack and Burns (25% of attack a second, 4 s), and the "
          "one with the most HP takes 5x more.", 40,
          hit(4, price.SCREEN) + debuff("Burn", 4, 0.25, enemies=price.SCREEN) + hit(5),
          "The launcher empties itself into the sky and crosshairs open under every enemy. A curtain of rockets comes down "
          "across the whole screen, and the last one, the size of a car, lands on the strongest."), boss="Dunphy the Duck")

# ---------------------------------------------------------------- checks and the doc
def read_gear():
    path = os.path.join(ROOT, "src", "ReplicatedStorage", "Features", "Gear", "GearDefinitions.luau")
    text = open(path, encoding="utf-8").read()
    out = {}
    for m in re.finditer(r'\t(\w+) = \{\n\t\tname = "([^"]+)",\n\t\tslot = "(\w+)",\n\t\trarity = "(\w+)",\n'
                         r'\t\tact = (\d+),\n(?:\t\tstoryAct = (\d),\n)?\t\tmain = "(\w+)",\n(?:\t\tfavored = "(\w+)",\n)?(\t\talways = true,\n)?'
                         r'(?:\t\tpassive = \{\n\t\t\tname = "([^"]+)")?', text):
        stats = S(m.group(7), m.group(8), m.group(9) is not None)
        out[m.group(1)] = {"name": m.group(2), "slot": m.group(3), "rarity": m.group(4), "act": int(m.group(5)),
                           "story": int(m.group(6) or 1), "stats": stats, "passive": m.group(10), "ability": None}
    # Each piece's ability (its name and cooldown), inside the piece's entry.
    for m in re.finditer(r'\n\t(\w+) = \{\n(.*?)\n\t\},', text, re.S):
        a = re.search(r'\t\tability = \{\n\t\t\tname = "([^"]+)",\n\t\t\tcooldown = ([0-9.]+),', m.group(2))
        if a and m.group(1) in out:
            out[m.group(1)]["ability"] = (a.group(1), float(a.group(2)))
    return out


def pct(x):
    return f"{x * 100:.1f}".rstrip("0").rstrip(".") + "%"


def stat_points(rarity):
    """The points its main stat and each extra stat are worth at best S."""
    total, extras = RARITY_POINTS[rarity] * STAT_TOTAL[rarity], STAT_COUNT[rarity] - 1
    main = total * MAIN_SHARE[rarity]
    return main, (total - main) / extras if extras else 0


def stats_text(item, rarity):
    main, extra = stat_points(rarity)
    st, extras = item["stats"], STAT_COUNT[rarity] - 1
    text = f"+{pct(main * POINT[st['main']])} {STAT_NAME[st['main']]}"
    if extras:
        text += f", {extras} random ({'always' if st['always'] else 'often'} {STAT_NAME[st['favored']]})"
    return text


def check_stats(i, slot, rarity):
    st, pool = i["stats"], EXTRA_POOL[slot]
    if (st["favored"] is None) != (STAT_COUNT[rarity] == 1):
        return [f"{i['id']}: a {rarity} piece with favored stat {st['favored']}"]
    if st["favored"] and (st["favored"] not in pool or st["favored"] == st["main"]):
        return [f"{i['id']}: favored stat {st['favored']} isn't one of its extra stats"]
    if st["always"] and not st["favored"]:
        return [f"{i['id']}: always, with no favored stat"]
    return []


def piece(i, gear):
    """The game's entry for a piece, or a planned piece's name, slot and rarity."""
    if i["planned"]:
        name, slot, rarity = i["planned"]
        return gear.get(i["id"]) or {"name": name, "slot": slot, "rarity": rarity}
    return gear.get(i["id"])


def check(gear):
    problems = []
    built = [i for i in ITEMS if not i["planned"] or i["id"] in gear]
    if len(built) != len(gear) or {i["id"] for i in built} != set(gear):
        problems.append(f"the plan has {len(built)} built pieces, the game {len(gear)}")
    for i in ITEMS:
        if i["planned"] and i["id"] not in gear:
            # Designed, not built yet: only its budgets.
            rarity = i["planned"][2]
            problems += check_stats(i, i["planned"][1], rarity)
            r = i["passive"].points / (RARITY_POINTS[rarity] * PASSIVE_SHARE)
            if abs(r - 1) > TOLERANCE:
                problems.append(f"{i['id']}: passive {r:.2f} of its budget")
            if (rarity in ABILITY_BP) != (i["ability"] is not None):
                problems.append(f"{i['id']}: a {rarity} piece {'needs' if i['ability'] is None else 'has'} an ability")
            if i["ability"]:
                a = i["ability"]
                ra = a.bp / (ABILITY_BP[rarity] * a.cooldown / 12)
                if abs(ra - 1) > TOLERANCE:
                    problems.append(f"{i['id']}: ability {ra:.2f} of its budget")
            continue
        g = gear.get(i["id"])
        if not g:
            continue
        if i["origin"] and ORIGIN_BOSSES.get(i["boss"]) != i["origin"]:
            problems.append(f"{i['id']}: origin {i['origin']} isn't {i['boss']}'s")
        if (g["story"], g["act"]) != (i["story"], i["act"]):
            problems.append(f"{i['id']}: act {i['story']}-{i['act']} in the plan, {g['story']}-{g['act']} in the game")
        problems += check_stats(i, g["slot"], g["rarity"])
        if g["stats"] != i["stats"]:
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


def read_config():
    """GearConfig's stat numbers, to check this file's against."""
    path = os.path.join(ROOT, "src", "ReplicatedStorage", "Features", "Gear", "GearConfig.luau")
    text = open(path, encoding="utf-8").read()

    def table(name):
        return re.search(r"\t" + name + r" = \{(.*?)\n\t\}", text, re.S).group(1)

    def numbers(name):
        return {k: float(v) for k, v in re.findall(r"(\w+) = ([0-9.]+)", table(name))}

    pools = {k: re.findall(r'"(\w+)"', v) for k, v in re.findall(r"(\w+) = \{([^}]*)\}", table("EXTRA_POOL"))}
    return {"RARITY_POINTS": numbers("RARITY_POINTS"), "POINT": numbers("POINT"), "STAT_COUNT": numbers("STAT_COUNT"),
            "MAIN_SHARE": numbers("MAIN_SHARE"), "EXTRA_POOL": pools,
            "STAT_TOTAL": numbers("STAT_TOTAL"),
            "FAVORED_WEIGHT": float(re.search(r"\tFAVORED_WEIGHT = ([0-9.]+)", text).group(1))}


def check_config():
    return [f"{name}: {value} in GearConfig, {globals()[name]} in the plan"
            for name, value in read_config().items() if value != globals()[name]]


def doc_items(gear):
    out = []
    groups = [(f"Act {story}, chapter {act} · {title}", lambda i, story=story, act=act: (i["story"], i["act"]) == (story, act))
              for story, chapters in ((1, ACTS), (2, ACT2), (3, ACT3)) for act, title in chapters.items()]
    groups += [(f"Boss Rush {n} · {b}", lambda i, b=b: i["act"] == 0 and i["boss"] == b)
               for n, b in enumerate(BOSS_RUSH, 1)]
    groups += [(f"Origin Boss · {b} ({o}: passives 1.25x on a {o} hero)", lambda i, b=b: i["act"] == 0 and i["boss"] == b)
               for b, o in ORIGIN_BOSSES.items()]
    groups += [(f"World Boss · {b} (planned in W2, built in W6)", lambda i, b=b: i["act"] == 0 and i["boss"] == b)
               for b in WORLD_BOSSES]
    groups += [(f"Raid · {b} (planned in RD2, built in RD5)", lambda i, b=b: i["act"] == 0 and i["boss"] == b)
               for b in RAIDS]
    groups += [(f"Limited event · {b} (built in EG4)", lambda i, b=b: i["act"] == 0 and i["boss"] == b)
               for b in EVENTS]
    groups += [(f"Guilds · {b}", lambda i, b=b: i["act"] == 0 and i["boss"] == b) for b in GUILD_BAGS]
    groups += [(f"Secret boss · {b}", lambda i, b=b: i["act"] == 0 and i["boss"] == b) for b in SECRET_BOSSES]
    for heading, belongs in groups:
        out += [f"### {heading}", "",
                "| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |", "|---|---|---|---|---|---|"]
        for i in (i for i in ITEMS if belongs(i)):
            g, p = piece(i, gear), i["passive"]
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
        g, a = piece(i, gear), i["ability"]
        budget = ABILITY_BP[g["rarity"]] * a.cooldown / 12
        out += [f"#### {g['name']}: {a.name}", "",
                f"- **What it does at best S:** {a.text} Cooldown {a.cooldown:g} s.",
                f"- **Price:** {a.bp:.1f} BP of {budget:.1f} ({ABILITY_BP[g['rarity']]:g} BP a round over its "
                f"cooldown).",
                f"- **Look:** {a.look}", ""]
    return out


def doc_coverage(gear):
    main = {s: {"Weapon": 0, "Armor": 0, "Accessory": 0} for s in STAT_NAME}
    favored = {s: 0 for s in STAT_NAME}
    for i in ITEMS:
        main[i["stats"]["main"]][piece(i, gear)["slot"]] += 1
        if i["stats"]["favored"]:
            favored[i["stats"]["favored"]] += 1
    out = ["| Stat | Main on weapons | Main on armor | Main on accessories | Favored extra on | Can roll on |",
           "|---|---|---|---|---|---|"]
    for s, c in main.items():
        slots = ", ".join(slot.lower() for slot, pool in EXTRA_POOL.items() if s in pool)
        out.append(f"| {STAT_NAME[s]} | {c['Weapon']} | {c['Armor']} | {c['Accessory']} | {favored[s]} | {slots} |")
    return out


def doc_stats():
    out = ["| Rarity | Stats | Main stat | Each extra stat | In all |", "|---|---|---|---|---|"]
    for r, count in STAT_COUNT.items():
        main, extra = stat_points(r)
        out.append(f"| {r} | {count} | {main:.1f} points | {f'{extra:.1f} points' if count > 1 else 'none'} | "
                   f"{RARITY_POINTS[r] * STAT_TOTAL[r]:.1f} points |")
    return out


ROUND = 12 * (1 + 0.15 * 0.5) + 12 + 12 / POINTS_PER_BP  # a Rare hero's damage a round, in BP (kits.py)


def set_index(rarity, level=0):
    """A Rare hero's damage a round in a full set of one rarity at best S, against the same hero bare."""
    pts = RARITY_POINTS[rarity] * (1 + 0.1 * level)
    # The share of the three pieces' stats that attack: the weapon's main one, and of the random ones 5 in 7 on a
    # weapon and 4 in 7 on armor; about 6 in 10 on an accessory.
    main = MAIN_SHARE[rarity]
    offense = STAT_TOTAL[rarity] * (main + (1 - main) * (5 / 7 + 4 / 7) + 0.6) * pts / 100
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
                       ("COVERAGE", doc_coverage(gear)), ("SETS", doc_sets()), ("STATS", doc_stats())):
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
    misses = check(gear) + check_config()
    ratios = [i["passive"].points / (RARITY_POINTS[piece(i, gear)["rarity"]] * PASSIVE_SHARE) for i in ITEMS]
    print(f"{len(ITEMS)} pieces, passives at {min(ratios):.2f} to "
          f"{max(ratios):.2f} of budget; {len(misses)} problems")
    for m in misses:
        print("  " + m)
