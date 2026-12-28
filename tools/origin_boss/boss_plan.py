"""Claude's plan for the six Origin Bosses (docs/ORIGIN_BOSS.md, batch O1, 2026-12-14): their kits,
how dangerous each is against Boss Rush's ten Celestials, and their stats on each tier.

    python tools/origin_boss/boss_plan.py          prices every boss against the Celestials
    python tools/origin_boss/boss_plan.py doc      also rewrites the generated parts of docs/ORIGIN_BOSS.md

How a boss is priced (a model, good to about 20%; batch O10 tunes it with real fights):

- A fight is two halves by the boss's HP: before its half-HP moment and after it. A Celestial turns
  Celestial there (BossRushConfig: 30% more damage, 20% faster attacks); an Origin Boss has its own
  twist instead.
- In each half the model works out three things against a standard squad of 4:
  - pressure: the damage the boss deals the squad a second, in multiples of its attack (its attacks,
    its trait, its ultimate, damage over time, and the damage-taken debuffs it puts on the heroes);
  - toughness: how much longer the squad needs to bring down that half (dodges, halved hits, damage
    cuts, shields, heals, clones to chew through);
  - suppression: how much of the squad's damage is left (Weaken, Slow, Blind, Seal, Despair...).
- A half lasts HALF_SECONDS x toughness / suppression (plus any seconds the boss can't be hurt), and
  the danger is the pressure times that, summed over both halves, times the boss's base attack and HP.
- The original comparison applies to base kits. O10 uses measured fights for the actual
  multipliers. Keep the table below in step with BossScaling and the two mode configs.
"""

import math
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DOC = os.path.join(ROOT, "docs", "ORIGIN_BOSS.md")

# The model's numbers (guesses, marked as such in the doc; O10's fights replace them).
SQUAD = 4  # heroes in the standard squad
HALF_SECONDS = 30.0  # a half of a fight at recommended power, before toughness and suppression
NORMAL_SHARE = 0.6  # the squad's damage from normal attacks; the rest is ultimates
ULT_SHARE = 1 - NORMAL_SHARE
SQUAD_HITS = 3.3  # hits the squad lands a second (four heroes at about one a 1.2 s)
BACK_TARGET = 1.3  # a hit on the back hero is worth this many on the front one (less HP and defense)
HERO_DODGE = 0.05  # the squad's average dodge (gear, pets, passives), which Odin's thrusts ignore
CRIT_MULTIPLIER = 1.5  # BattleConfig.CRIT_MULTIPLIER
BUFF_PRESENT = 0.4  # how often a hero has a buff a theft can take
THEFT_SUPPRESSION = 0.03  # what losing those buffs costs the squad's damage
ADAPT = 0.75  # how much of Recalculate's cut lands, with a squad that doesn't play around it
BAND = 0.15  # each boss within 15% of the Celestials' average

# The Celestial mode (BossRushConfig).
CELESTIAL_ATTACK = 0.3
CELESTIAL_SPEED = 0.2

# Status effects' usual numbers (StatusEffects.luau).
SECONDS = {"Burn": 5, "Poison": 6, "Wither": 4, "Stun": 1, "Slow": 4, "Weaken": 5, "ArmorBreak": 5,
           "Blind": 4, "Seal": 4, "Despair": 6, "Moonless": 6, "Flattened": 6, "Shield": 10,
           "Regen": 4, "Haste": 5, "Might": 5, "Guard": 5}
STRENGTH = {"Burn": 0.05, "Poison": 0.01, "Wither": 0.08, "Slow": 0.4, "Weaken": 0.25, "ArmorBreak": 0.2,
            "Blind": 0.5, "Despair": 0.25, "Moonless": 0.2, "Flattened": 0.2, "Shield": 0.2,
            "Regen": 0.03, "Haste": 0.3, "Might": 0.25, "Guard": 0.3}
# Red Witch's curses (HeroDefinitions CURSES): what each costs the squad, and Armor break's damage.
CURSES = ["Weaken", "Slow", "ArmorBreak", "Blind", "Seal"]
# Poison takes a share of max HP; against a hero it's worth about this many times the caster's attack
# a tick at full strength (capped at 60% of the attack a tick).
POISON_TICK = 0.3

# Story's inverse power curve is only used for the level label.
RECOMMENDED_POWER = 240
POWER_GROWTH = 1.056
POWER_SCALE = 0.38
POWER_CURVE = 1.3

# O10. BossScaling, OriginBossConfig and BossRushConfig.
REFERENCE_POWER = 30000
HP_SCALE = 30
ATTACK_BY_BOSS = {"Xu Wenxu": 0.8, "Mister Wicked": 1.3, "Elevated Evolusionary": 1.15}
# On Nightmare only, on top of ATTACK_BY_BOSS.
NIGHTMARE_ATTACK = {"Xu Wenxu": 0.7, "Odin": 0.6, "Mister Wicked": 0.7, "Elevated Evolusionary": 0.7}
TIERS = [("Easy", 60000, 105), ("Hard", 250000, 105), ("Nightmare", 750000, 135)]
CELESTIAL_ATTACK_SCALE = 85


def uptime(per_second, seconds):
    """The share of the time an effect given `per_second` times a second for `seconds` is on."""
    if per_second <= 0:
        return 0.0
    return 1 - math.exp(-per_second * seconds)


def every_uptime(cooldown, seconds):
    """The share of the time an effect given every `cooldown` seconds for `seconds` is on."""
    return min(1.0, seconds / cooldown)


class Half:
    """What the model knows about one half of the fight."""

    def __init__(self):
        self.pressure = 0.0  # A a second, before the damage-taken debuffs on the heroes
        # Damage over time by effect: its strength, the share of time every hero has it (from the
        # boss's ultimate or twist) and the share the hero its attacks hit has it on top. The same effect
        # doesn't stack (StatusEffects): the stronger one counts.
        self.dot_sources = {}
        self.amp = 1.0  # damage the heroes take, from the boss's team debuffs
        self.toughness = 1.0
        self.suppression = 1.0
        self.extra_seconds = 0.0  # seconds the boss can't be hurt (and doesn't fight)

    def danger_seconds(self, hp_factor):
        return HALF_SECONDS * hp_factor * self.toughness / self.suppression + self.extra_seconds

    def add_dot(self, effect, strength, team=0.0, front=0.0):
        source = self.dot_sources.setdefault(effect, {"strength": 0.0, "team": 0.0, "front": 0.0})
        source["strength"] = max(source["strength"], dot_rate(effect, strength))
        source["team"] = 1 - (1 - source["team"]) * (1 - team)
        source["front"] = 1 - (1 - source["front"]) * (1 - front)

    def dots(self):
        total = 0.0
        for source in self.dot_sources.values():
            team = source["team"]
            total += source["strength"] * (SQUAD * team + (1 - team) * source["front"])
        return total

    def rate(self):
        return self.pressure * self.amp + self.dots()


def status_suppression(effect, strength, share):
    """What one debuff on `share` of the squad (on average over time) costs the squad's damage."""
    if effect in ("Weaken", "Slow"):
        return strength * share
    if effect == "Blind":
        return NORMAL_SHARE * strength * share
    if effect == "Seal":
        return ULT_SHARE * share
    if effect == "Despair":
        return 1 - (1 - strength * share) * (1 - ULT_SHARE * share)
    if effect == "Stun":
        return share
    if effect == "Flattened":
        return strength * share
    return 0.0


AMP_EFFECTS = ("ArmorBreak", "Moonless", "Flattened")
DOT_EFFECTS = ("Burn", "Wither", "Poison")


def dot_rate(effect, strength):
    if effect == "Poison":
        return POISON_TICK * strength / STRENGTH["Poison"]
    return strength


def half_of(boss, second):
    """The model's view of one half of the fight with `boss`."""
    h = Half()
    attack = boss["attack"]
    special = boss["special"]
    trait = boss.get("trait", {})
    twist = boss.get("twist", {}) if second else {}
    celestial = second and boss.get("celestial", False)

    damage = 1.0
    speed = 1.0
    if celestial:
        damage *= 1 + CELESTIAL_ATTACK
        speed *= 1 + CELESTIAL_SPEED

    # Buffs the boss gives itself with its ultimate (the Celestials' Haste, Might, Guard...).
    for given in special.get("statuses", []):
        if given["to"] != "Self":
            continue
        effect = given["effect"]
        seconds = given.get("seconds", SECONDS.get(effect, 0))
        strength = given.get("strength", STRENGTH.get(effect, 0))
        u = every_uptime(special["cooldown"], seconds)
        if effect == "Might":
            damage *= 1 + strength * u
        elif effect == "Haste":
            speed *= 1 + strength * u
        elif effect == "Guard":
            h.toughness /= 1 - strength * u
        elif effect in ("Shield", "Regen"):
            per_use = strength if effect == "Shield" else strength * seconds
            casts = HALF_SECONDS / special["cooldown"]
            h.toughness *= (0.5 + per_use * casts) / 0.5

    # Evolution stacks (Elevated Evolusionary): the average over the half.
    evolve = boss.get("evolve")
    if evolve:
        if second and twist.get("evolve_max"):
            stacks = evolve["max"]
        else:
            stacks = sum(min(math.floor(t / evolve["every"]), evolve["max"]) for t in range(int(HALF_SECONDS)))
            stacks /= HALF_SECONDS
            if second:
                stacks = min(evolve["max"], stacks + HALF_SECONDS / evolve["every"])
        damage *= 1 + evolve["step"] * stacks

    if twist.get("might"):
        damage *= 1 + twist["might"]

    # Its attacks.
    rate = speed / attack["interval"]
    crit = 1 + attack["crit"] * (CRIT_MULTIPLIER - 1)
    normal = rate * crit * damage
    if attack.get("back"):
        normal *= BACK_TARGET
    if attack.get("true"):
        normal /= 1 - HERO_DODGE
    if attack.get("pierce"):
        every, power = attack["pierce"]
        normal += rate / every * power * crit * damage

    # Its trait: an effect on the hero its attacks hit.
    if trait:
        effect = trait["effect"]
        seconds = trait.get("seconds", SECONDS.get(effect, 0))
        strength = trait.get("strength", STRENGTH.get(effect, 0))
        per_second = rate * trait["chance"] if "chance" in trait else rate / trait.get("every", 1)
        u = uptime(per_second, seconds)
        if effect in AMP_EFFECTS:
            normal *= 1 + strength * u
        elif effect in DOT_EFFECTS:
            h.add_dot(effect, strength, front=u)
        elif effect == "Theft":
            h.suppression *= 1 - THEFT_SUPPRESSION
            # The Might it takes when the hit hero had a buff.
            might_u = min(1.0, BUFF_PRESENT * per_second * trait["might_seconds"])
            damage_bonus = trait["might"] * might_u
            normal *= 1 + damage_bonus
            damage *= 1 + damage_bonus
        else:
            h.suppression *= 1 - status_suppression(effect, strength, u / SQUAD)
    h.pressure += normal

    # Its ultimate.
    per_second = 1 / special["cooldown"]
    total_hit = special.get("hit", 0) * SQUAD + special.get("random", 0) + special.get("focus", 0)
    h.pressure += total_hit * crit * damage * per_second
    for given in special.get("statuses", []):
        if given["to"] == "Self":
            continue
        effect = given["effect"]
        seconds = given.get("seconds", SECONDS.get(effect, 0))
        strength = given.get("strength", STRENGTH.get(effect, 0))
        u = every_uptime(special["cooldown"], seconds)
        share = u / SQUAD if given["to"] in ("MostEnergy", "MostHp") else u
        if given["to"] == "MostEnergy" and effect == "Seal":
            share *= 1.5  # it holds back the ultimate about to fire
        if effect == "Curse":
            for curse in CURSES:
                curse_strength = STRENGTH.get(curse, 0)
                if curse in AMP_EFFECTS:
                    h.amp *= 1 + curse_strength * share / len(CURSES)
                else:
                    h.suppression *= 1 - status_suppression(curse, curse_strength, share / len(CURSES))
        elif effect in AMP_EFFECTS:
            h.amp *= 1 + strength * share
            if effect == "Flattened":
                h.suppression *= 1 - status_suppression(effect, strength, share)
        elif effect in DOT_EFFECTS:
            if given["to"] in ("MostEnergy", "MostHp"):
                h.add_dot(effect, strength, front=u)
            else:
                h.add_dot(effect, strength, team=u)
        else:
            h.suppression *= 1 - status_suppression(effect, strength, share)

    # Its dodge (Xu Wenxu): the squad's normal attacks miss.
    if boss.get("dodge"):
        h.toughness /= 1 - boss["dodge"] * NORMAL_SHARE

    # The half-HP twist.
    if twist.get("realm_burn"):
        # Every hero Burns all the time, at the twist's strength (stronger than his usual Burns).
        h.add_dot("Burn", twist["realm_burn"], team=1.0)
    if twist.get("ring_guard"):
        rings, every, power = twist["ring_guard"]
        halved = min(rings / every, SQUAD_HITS) / SQUAD_HITS
        h.toughness /= 1 - 0.5 * halved
        h.pressure += rings / every * power * damage
    if twist.get("recalculate"):
        h.toughness /= 1 - twist["recalculate"] * NORMAL_SHARE * ADAPT
    if twist.get("sleep"):
        seconds, heal = twist["sleep"]
        h.toughness *= (0.5 + heal) / 0.5
        h.extra_seconds += seconds  # it doesn't fight while it sleeps: no pressure for those seconds
    if twist.get("shield"):
        h.toughness *= (0.5 + twist["shield"]) / 0.5
    if twist.get("clones"):
        count, hp_share, attack_share = twist["clones"]
        extra = count * hp_share
        h.toughness *= (0.5 + extra) / 0.5
        alive = extra / (0.5 + extra)
        h.pressure += count * attack_share * rate * crit * alive
    return h


def danger(boss, reference):
    """The boss's danger: its pressure over the whole fight, times its base attack."""
    hp_factor = boss["hp"] / reference["hp"]
    total = 0.0
    halves = []
    for second in (False, True):
        h = half_of(boss, second)
        seconds = h.danger_seconds(hp_factor)
        fighting = seconds - h.extra_seconds
        total += h.rate() * fighting
        halves.append((h, seconds))
    return total * boss["attack_stat"] / reference["attack"], halves


# Boss Rush's ten Celestials, as EnemyDefinitions has them (2026-12-14): the yardstick.
def celestial(name, hp, attack, interval, crit, trait, special):
    return {"name": name, "hp": hp, "attack_stat": attack, "celestial": True,
            "attack": {"interval": interval, "crit": crit}, "trait": trait, "special": special}


CELESTIALS = [
    celestial("Teflan", 5600, 52, 1.5, 0.12, {"effect": "ArmorBreak", "every": 3},
              {"cooldown": 10, "hit": 1.3, "statuses": [{"effect": "Weaken", "to": "Team", "seconds": 4}]}),
    celestial("Hargender", 5800, 53, 1.4, 0.12, {"effect": "Slow", "chance": 0.3},
              {"cooldown": 10, "hit": 1.4, "statuses": [{"effect": "Seal", "to": "MostEnergy"}]}),
    celestial("Gameon", 6000, 54, 1.5, 0.12, {"effect": "Poison", "chance": 0.35},
              {"cooldown": 11, "hit": 1.2, "statuses": [{"effect": "Moonless", "to": "Team"},
                                                        {"effect": "Shield", "to": "Self", "seconds": 8, "strength": 0.15}]}),
    celestial("Ezzon", 6100, 55, 1.5, 0.14, {"effect": "Blind", "every": 4, "seconds": 3, "strength": 0.3},
              {"cooldown": 10, "hit": 1.5, "statuses": [{"effect": "Despair", "to": "Team", "seconds": 4}]}),
    celestial("Nezzran", 6200, 56, 1.3, 0.14, {"effect": "Wither", "chance": 0.3},
              {"cooldown": 10, "hit": 1.3, "statuses": [{"effect": "Slow", "to": "Team", "seconds": 4},
                                                        {"effect": "Haste", "to": "Self", "seconds": 6, "strength": 0.3}]}),
    celestial("Onege", 6300, 57, 1.4, 0.15, {"effect": "Burn", "chance": 0.35},
              {"cooldown": 10, "hit": 1.4, "statuses": [{"effect": "ArmorBreak", "to": "Team", "seconds": 6}]}),
    celestial("Zyraan", 6400, 58, 1.4, 0.15, {"effect": "Stun", "every": 5, "seconds": 1},
              {"cooldown": 11, "hit": 1.6, "statuses": [{"effect": "Guard", "to": "Self", "seconds": 5, "strength": 0.3}]}),
    celestial("Tiamout", 6500, 59, 1.5, 0.15, {"effect": "Seal", "every": 5},
              {"cooldown": 10, "hit": 1.5, "statuses": [{"effect": "Despair", "to": "Team", "seconds": 4},
                                                        {"effect": "Might", "to": "Self", "seconds": 5}]}),
    celestial("Scataan", 6700, 60, 1.5, 0.16, {"effect": "Weaken", "chance": 0.3},
              {"cooldown": 11, "hit": 1.6, "statuses": [{"effect": "Moonless", "to": "Team"},
                                                        {"effect": "Regen", "to": "Self", "seconds": 4}]}),
    celestial("Arish", 7000, 62, 1.4, 0.18, {"effect": "ArmorBreak", "chance": 0.35},
              {"cooldown": 12, "hit": 2.0, "statuses": [{"effect": "Flattened", "to": "Team"},
                                                        {"effect": "Seal", "to": "MostEnergy"}]}),
]

REFERENCE = {
    "hp": sum(c["hp"] for c in CELESTIALS) / len(CELESTIALS),
    "attack": sum(c["attack_stat"] for c in CELESTIALS) / len(CELESTIALS),
}


# The six Origin Bosses (ORIGIN_BOSS.md, "The six bosses"). Base stats are for level 1, as the
# Celestials' are; the tiers grow them. Texts are what the doc and later the dossier say.
BOSSES = [
    {
        "id": "Dormama", "name": "Dormama", "origin": "Mystic", "title": "LORD OF THE DARK DIMENSION",
        "hp": 6600, "attack_stat": 58, "range": 30,
        "attack": {"interval": 1.5, "crit": 0.14},
        "attack_text": "Dark fireballs from the back (ranged).",
        "trait": {"effect": "Burn", "chance": 0.4, "strength": 0.15},
        "trait_name": "Dread Flame",
        "trait_text": "40% of his fireballs set the hero on fire: Burn for 15% of his attack a second, 5 s.",
        "special": {"cooldown": 10, "first": 5, "hit": 1.8,
                    "statuses": [{"effect": "Burn", "to": "Team", "seconds": 5, "strength": 0.15}]},
        "special_name": "Dark Dimension Gate",
        "special_text": "Every 10 s (first at 5 s): a portal tears open and pours dark flame over the squad: "
                        "1.8x his attack to every hero, and every hero Burns (15% of his attack a second, 5 s).",
        "twist": {"realm_burn": 0.25},
        "twist_name": "The Realm Spills Over",
        "twist_text": "The Dark Dimension floods the arena: for the rest of the fight the ground burns "
                      "under the squad, so every hero Burns all the time, and his flames grow hotter: 25% of "
                      "his attack a second (renewed every 3 s).",
        "tip": "He wins by attrition, not burst. Bring healers and cleansers, and kill him before the realm "
               "burns your squad down.",
        "look": "The portal grows from the sheet's rift pieces (row 3: the closed rift, the dark oval, the "
                "swirl), spews the long dark-flame stream across the squad (row 4), then the crystal flame "
                "pillars (row 4 right, row 5 left) burst up under each hero.",
        "engine": [],
    },
    {
        "id": "XuWenxu", "name": "Xu Wenxu", "origin": "Skill", "title": "THE IMMORTAL WARLORD",
        "hp": 6000, "attack_stat": 58, "range": 28,
        "attack": {"interval": 1.3, "crit": 0.18},
        "attack_text": "Thrown rings, from mid range.",
        "dodge": 0.25,
        "trait_name": "Warlord's Footwork",
        "trait_text": "He dodges 25% of the heroes' normal attacks (ultimates and passives always land).",
        "special": {"cooldown": 11, "first": 5, "hit": 0.6, "random": 4.0,
                    "statuses": [{"effect": "Slow", "to": "Team", "seconds": 3, "strength": 0.3}]},
        "special_name": "Ten Rings Barrage",
        "special_text": "Every 11 s (first at 5 s): his ten rings fly at random heroes, 0.4x his attack each "
                        "(4x in all), then a shockwave hits every hero for 0.6x and Slows them 30% for 3 s.",
        "twist": {"ring_guard": (10, 10, 0.4)},
        "twist_name": "Ring Guard",
        "twist_text": "The ten rings circle him, and again every 10 s after. Each hit on him knocks one "
                      "away and deals half, and the ring flies back at that hero for 0.4x his attack.",
        "tip": "Strip the rings with quick normal attacks, then fire your ultimates into an empty guard.",
        "look": "The rings rise into a circle over him (row 3: the ring circle, then the glowing circle), "
                "flare white (the circle with the burst), fly at the heroes in two rows of five (row 4 "
                "left), and the blue shockwave crescents (row 4 right) roll over the squad.",
        "engine": ["dodge on an enemy", "random hits on a boss ultimate", "Ring Guard"],
    },
    {
        "id": "TheCreator", "name": "The Creator", "origin": "Tech", "title": "THE MAKER OF WORLDS",
        "hp": 6800, "attack_stat": 60, "range": 30,
        "attack": {"interval": 1.5, "crit": 0.12, "back": True},
        "attack_text": "Stretching punches that reach the back line.",
        "trait_name": "Elastic Reach",
        "trait_text": "His punches stretch past the front line: they hit the hero furthest back. A hero with "
                      "Taunt still pulls them.",
        "special": {"cooldown": 11, "first": 6, "hit": 1.7,
                    "statuses": [{"effect": "Seal", "to": "Team", "seconds": 3}]},
        "special_name": "Reality Rewrite",
        "special_text": "Every 11 s (first at 6 s): drones lock each hero in a grid frame (Sealed for 3 s: no "
                        "energy), then the frames shatter: 1.7x his attack to every hero.",
        "twist": {"recalculate": 0.5},
        "twist_name": "Recalculate",
        "twist_text": "He starts calculating: every 8 s he works out what hurt him more in the last "
                      "8 s, ultimates or attacks, and takes 50% less of that kind for the next 8 s. His frame "
                      "glows blue against ultimates and gold against attacks.",
        "tip": "Protect the back line (a Taunt or shields on your Range heroes), and switch between "
               "ultimates and attacks to beat his calculations.",
        "look": "Drones fly out of the sheet's node pieces (row 3 left), snap into square frames over each "
                "hero (row 3: the frame, then the grid frame), the grid fills (row 4 left), and the frames "
                "shatter into the cyan shards (row 4 right).",
        "engine": ["attacks aimed at the back hero", "Recalculate"],
    },
    {
        "id": "Odin", "name": "Odin", "origin": "Cosmic", "title": "THE ALL-FATHER",
        "hp": 7400, "attack_stat": 56, "range": 8,
        "attack": {"interval": 1.6, "crit": 0.15, "pierce": (4, 0.8), "true": True},
        "attack_text": "Gungnir thrusts, up close.",
        "trait_name": "Gungnir",
        "trait_text": "His thrusts can't be dodged or Blinded, and every 4th one pierces: the hero behind the "
                      "target takes 0.8x his attack too.",
        "special": {"cooldown": 11, "first": 6, "hit": 1.3, "focus": 2.0,
                    "statuses": [{"effect": "ArmorBreak", "to": "MostHp", "seconds": 5}]},
        "special_name": "Rain of Gungnir",
        "special_text": "Every 11 s (first at 6 s): a gold rune circle opens over the field and spears rain on "
                        "the squad, 1.3x his attack to every hero; then the great spear lands on the hero "
                        "with the most HP for 2x more and Armor breaks it (20% more damage taken, 5 s).",
        "twist": {"sleep": (4, 0.1), "might": 0.25},
        "twist_name": "Odinsleep",
        "twist_text": "He falls into the Odinsleep for 4 s: he can't be hurt and heals 2.5% of his max "
                      "HP a second (10%). Then he wakes with Might (25% more damage) for the rest of the fight.",
        "tip": "Hold your ultimates while he sleeps: nothing lands. Keep your tank's HP topped up for the "
               "great spear.",
        "look": "The gold rune circle (row 3, second piece) opens over the field, the fan of spears (row 3 "
                "right) rains down on the squad, then the great spear (row 5 left) drops on one hero into the "
                "pillar of light (row 5 right).",
        "engine": ["attacks that can't be dodged or Blinded", "a pierce to the hero behind",
                   "a boss ultimate's extra hit on the hero with the most HP", "Odinsleep"],
    },
    {
        "id": "MisterWicked", "name": "Mister Wicked", "origin": "Mutant", "title": "THE GENE THIEF",
        "hp": 6200, "attack_stat": 58, "range": 28,
        "attack": {"interval": 1.4, "crit": 0.15},
        "attack_text": "DNA bolts, from range.",
        "trait": {"effect": "Theft", "every": 3, "might": 0.2, "might_seconds": 5},
        "trait_name": "Gene Theft",
        "trait_text": "Every 3rd bolt rips one buff off the hero it hits (the newest). If it took one, he gets "
                      "Might for 5 s (20% more damage).",
        "special": {"cooldown": 10, "first": 5, "hit": 1.6,
                    "statuses": [{"effect": "Curse", "to": "Team", "seconds": 4}]},
        "special_name": "Genome Rewrite",
        "special_text": "Every 10 s (first at 5 s): helixes rise under the squad and lock each hero in an "
                        "octagon: 1.6x his attack to every hero, and each gets a random curse for 4 s (Weaken, "
                        "Slow, Armor break, Blind or Seal).",
        "twist": {"clones": (2, 0.1, 0.35)},
        "twist_name": "Clone Vats",
        "twist_text": "Two clones step out in front of him, each with 10% of his max HP and 35% of his "
                      "attack. They fight like him but have no ultimate, and unlike him they can be Stunned.",
        "tip": "Spread your buffs out, and clear the clones fast with hits that reach every enemy.",
        "look": "Helix strands rise under each hero (row 3, small to large), octagon frames close around "
                "them (row 3: the frame, then the frame with the helix), and the red bursts (row 2) mark "
                "each curse.",
        "engine": ["ending a buff with a hit", "random curses from a boss ultimate", "Clone Vats"],
    },
    {
        "id": "ElevatedEvolusionary", "name": "Elevated Evolusionary", "origin": "Science",
        "title": "THE PERFECTIONIST",
        "hp": 6600, "attack_stat": 55, "range": 28,
        "attack": {"interval": 1.5, "crit": 0.14},
        "attack_text": "Graviton crescents, from range.",
        "evolve": {"every": 12, "step": 0.08, "max": 5},
        "trait_name": "Adaptive Evolution",
        "trait_text": "Every 12 s of fighting he evolves: 8% more damage each time, up to 40%.",
        "special": {"cooldown": 10, "first": 5, "hit": 1.6,
                    "statuses": [{"effect": "Slow", "to": "Team", "seconds": 4}]},
        "special_name": "Graviton Collapse",
        "special_text": "Every 10 s (first at 5 s): a gravity well opens among the squad, drags them in and "
                        "collapses: 1.6x his attack to every hero, and they're Slowed (40% slower attacks, 4 s).",
        "twist": {"evolve_max": True, "shield": 0.1},
        "twist_name": "Perfect Form",
        "twist_text": "He evolves all the way at once (40% more damage) and wraps himself in a Shield "
                      "of 10% of his max HP.",
        "tip": "He only gets stronger. Bring your hardest hitters and end it fast.",
        "look": "The dark orb (row 3) swells into the gravity well, the chevrons (row 3 right) drag the heroes "
                "toward it, and it collapses into the X slash.",
        "engine": ["evolution stacks"],
    },
]


def level_for_power(power):
    """The story level (with fractions) whose recommendation matches this power."""
    strength = 4 * ((power / 4) / POWER_SCALE) ** (1 / POWER_CURVE)
    steps = math.log(strength / RECOMMENDED_POWER) / math.log(POWER_GROWTH)
    return 1 + max(steps, 0)


def stat_scale(power, attack_scale):
    strength = (power / REFERENCE_POWER) ** (1 / POWER_CURVE)
    return HP_SCALE * strength, attack_scale * strength


def check():
    celestial_dangers = [danger(c, REFERENCE)[0] for c in CELESTIALS]
    average = sum(celestial_dangers) / len(celestial_dangers)
    rows = []
    ok = True
    for c, d in zip(CELESTIALS, celestial_dangers):
        rows.append(("Celestial", c["name"], d / average, None))
    for boss in BOSSES:
        d, halves = danger(boss, REFERENCE)
        first, second = halves
        lift = (second[0].rate() * (second[1] - second[0].extra_seconds)) / (
            first[0].rate() * (first[1] - first[0].extra_seconds))
        ratio = d / average
        inside = abs(ratio - 1) <= BAND
        ok = ok and inside
        rows.append(("Origin", boss["name"], ratio, lift))
    return rows, ok, average


def celestial_lift():
    lifts = []
    for c in CELESTIALS:
        _, (first, second) = danger(c, REFERENCE)
        lifts.append((second[0].rate() * second[1]) / (first[0].rate() * first[1]))
    return sum(lifts) / len(lifts)


def fmt(n):
    return f"{n:,.0f}"


def danger_table():
    rows, _, _ = check()
    lift = celestial_lift()
    out = ["| Boss | Danger (Celestials' average = 1.00) | Second half against the first |", "|---|---|---|"]
    for kind, name, ratio, boss_lift in rows:
        if kind == "Origin":
            out.append(f"| **{name}** | **{ratio:.2f}** | {boss_lift:.2f}x |")
    low = min(r[2] for r in rows if r[0] == "Celestial")
    high = max(r[2] for r in rows if r[0] == "Celestial")
    out.append(f"| The ten Celestials | {low:.2f} to {high:.2f} | {lift:.2f}x on average (the Celestial mode) |")
    return "\n".join(out)


def tier_table():
    out = ["| Tier | Recommended power | Display level | HP x | Base attack x |", "|---|---|---|---|---|"]
    for name, power, attack_scale in TIERS:
        hp, attack = stat_scale(power, attack_scale)
        out.append(f"| {name} | {fmt(power)} | {level_for_power(power):.0f} | {hp:,.0f} | {attack:.1f} |")
    out.append("")
    out.append("| Boss | Base HP | Base attack | Easy HP / attack | Hard HP / attack | Nightmare HP / attack |")
    out.append("|---|---|---|---|---|---|")
    for boss in BOSSES:
        cells = []
        for tier, power, attack_scale in TIERS:
            factor = ATTACK_BY_BOSS.get(boss["name"], 1)
            if tier == "Nightmare":
                factor *= NIGHTMARE_ATTACK.get(boss["name"], 1)
            hp, attack = stat_scale(power, attack_scale * factor)
            cells.append(f"{fmt(boss['hp'] * hp)} / {fmt(boss['attack_stat'] * attack)}")
        out.append(f"| {boss['name']} | {fmt(boss['hp'])} | {boss['attack_stat']} | " + " | ".join(cells) + " |")
    first, last = CELESTIALS[0], CELESTIALS[-1]
    hp_first, attack_first = stat_scale(1000000, CELESTIAL_ATTACK_SCALE)
    hp_last, attack_last = stat_scale(1500000, CELESTIAL_ATTACK_SCALE)
    out.append("")
    out.append(f"For scale, Boss Rush's first Celestial ({first['name']}, 1,000,000) has "
               f"{fmt(first['hp'] * hp_first)} HP and {fmt(first['attack_stat'] * attack_first)} attack, and its last "
               f"({last['name']}, 1,500,000) {fmt(last['hp'] * hp_last)} and {fmt(last['attack_stat'] * attack_last)}.")
    return "\n".join(out)


def kits_text():
    out = []
    for boss in BOSSES:
        a = boss["attack"]
        stats = (f"HP {fmt(boss['hp'])}, attack {boss['attack_stat']}, an attack every {a['interval']} s, "
                 f"{a['crit'] * 100:.0f}% crit, range {boss['range']} (level 1; the tiers grow HP and attack)")
        out.append(f"#### {boss['name']} ({boss['origin']}): {boss['title']}")
        out.append("")
        out.append(f"- **Stats:** {stats}. {boss['attack_text']}")
        out.append(f"- **Trait, {boss['trait_name']}:** {boss['trait_text']}")
        out.append(f"- **Ultimate, {boss['special_name']}:** {boss['special_text']}")
        out.append(f"- **At half HP, {boss['twist_name']}:** {boss['twist_text']}")
        out.append(f"- **Dossier tip:** {boss['tip']}")
        out.append(f"- **Look (O7 to O9):** {boss['look']}")
        engine = ", ".join(boss["engine"]) if boss["engine"] else "none (Burn on a timer, from the twist hook)"
        out.append(f"- **New engine parts:** {engine}.")
        out.append("")
    return "\n".join(out).rstrip()


def replace_block(text, name, body):
    pattern = re.compile(rf"(<!-- {name} START -->).*?(<!-- {name} END -->)", re.S)
    if not pattern.search(text):
        raise SystemExit(f"{DOC} has no {name} block")
    return pattern.sub(lambda m: m.group(1) + "\n\n" + body + "\n\n" + m.group(2), text)


def main():
    rows, ok, _ = check()
    print(f"Celestials' average lift at half HP: {celestial_lift():.2f}x")
    for kind, name, ratio, lift in rows:
        mark = "" if kind == "Celestial" or abs(ratio - 1) <= BAND else "  <-- outside the band"
        extra = f"   second half {lift:.2f}x" if lift is not None else ""
        print(f"{kind:9} {name:24} {ratio:5.2f}{extra}{mark}")
    print()
    print(tier_table())
    if len(sys.argv) > 1 and sys.argv[1] == "doc":
        with open(DOC, encoding="utf8") as f:
            text = f.read()
        text = replace_block(text, "KITS", kits_text())
        text = replace_block(text, "DANGER", danger_table())
        text = replace_block(text, "TIERS", tier_table())
        with open(DOC, "w", encoding="utf8", newline="\n") as f:
            f.write(text)
        print(f"\nwrote {DOC}")
    if not ok:
        sys.exit(1)


if __name__ == "__main__":
    main()
