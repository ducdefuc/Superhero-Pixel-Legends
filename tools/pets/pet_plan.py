"""Claude's plan for the 25 pets: each one's passive and skill (docs/PET_PLAN.md). The owner took the pets
off Codex and gave them to Claude on 2026-12-12, passives and skills both.

    python tools/pets/pet_plan.py          checks every pet against its budget
    python tools/pets/pet_plan.py doc      also rewrites the generated parts of docs/PET_PLAN.md

Skills are priced with the kit plan's price list (tools/kits/price.py, docs/KIT_PLAN.md "How a kit is
priced"), as the hero ultimates and the gear are: BP is damage in multiples of the team's average attack.
A passive is a team stat, priced in the gear's points (GearConfig.POINT) on one hero; it reaches all four.
"""

import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "kits"))
import price  # noqa: E402

POINTS_PER_BP = 4.5
HEROES = 4
POINT = {"attack": 0.01, "maxHp": 0.01, "energyGain": 0.01, "attackSpeed": 0.008, "critChance": 0.005,
         "damageReduction": 0.006, "critDamage": 0.02, "special": 0.01, "lifesteal": 0.003, "dodge": 0.004}
STAT_TEXT = {"attack": "attack", "maxHp": "max HP", "energyGain": "energy gain", "attackSpeed": "attack speed",
             "critChance": "crit chance", "damageReduction": "less damage taken", "critDamage": "crit damage",
             "special": "ultimate damage (special)", "lifesteal": "lifesteal", "dodge": "dodge"}
STAT_NAME = {"maxHp": "HP", "attack": "ATK", "attackSpeed": "SPEED", "critChance": "CRIT",
             "critDamage": "CRIT DMG", "energyGain": "ENERGY", "special": "SPECIAL", "lifesteal": "LIFESTEAL",
             "damageReduction": "DEFENSE", "dodge": "DODGE"}
RARITIES = ["Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine"]
# The passive's budget in points on each hero, by rarity (as before: docs/PETS.md).
PASSIVE = {"Rare": 5, "Epic": 8, "Legendary": 12, "Mythic": 16, "Secret": 20, "Divine": 25}
# Claude's proposal: a Rare pet's skill is worth 8 BP for a 15 s cooldown, times the rarity's step (as
# before), and more in proportion for a longer cooldown.
SKILL_RARE = 8.0
SKILL_STEP = {"Rare": 1, "Epic": 1.3, "Legendary": 1.7, "Mythic": 2.2, "Secret": 2.7, "Divine": 3.3}
TOLERANCE = 0.15
IN_REACH = price.IN_PLACE
VISIBLE = price.SCREEN
REVIVE = 4.0  # a fallen hero back on its feet (price.py prices Jean Gravy's the same)


def skill_budget(rarity, cooldown):
    return SKILL_RARE * SKILL_STEP[rarity] * cooldown / 15


# Pricers: each returns BP for one use of the skill.
def hit(power, enemies=1):
    return power * enemies


def debuff(effect, seconds, strength=None, enemies=1, focus=False):
    return price.enemy_effect(effect, enemies, seconds, strength, focus)


def team(effect, seconds, strength):
    return price.TEAM[effect] * strength * seconds


def heal(share):
    return 50 * share


def shield(share):
    return 60 * share


def energy(points):
    return 0.15 * points * HEROES


class Skill:
    def __init__(self, name, word, cooldown, text, bp, verdict, look):
        self.name, self.word, self.cooldown, self.text = name, word, cooldown, text
        self.bp, self.verdict, self.look = bp, verdict, look


PETS = []


def PET(pet_id, passive, skill, why):
    PETS.append({"id": pet_id, "passive": passive, "skill": skill, "why": why})


# ---------------------------------------------------------------- Rare
PET("PizzaDog", {"maxHp": 0.02, "lifesteal": 0.01},
    Skill("Slice Service", "ORDER UP!", 15, "Slices go to the two heroes with the least HP left (as a share of their "
          "max HP): each heals 20% of its max HP and regenerates 2.5% a second for 4 s.",
          (heal(0.2) + team("Regen", 4, 0.025)) * 2 / HEROES, "Reworked",
          "Kept, with slices only to the two most hurt heroes; a warm glow (Regen) stays on them."),
    "Food where it's needed: the variety pass (2026-12-12) took it off Phoenix's team heal; a big slice to the "
    "two most hurt heroes instead.")
PET("AntTony", {"attack": 0.02, "critDamage": 0.06},
    Skill("Buzz Brigade", "BZZZ-ZIP!", 15, "Three 0.4x attack stings on every enemy in reach; each is Poisoned (1% "
          "of its max HP a second, 4 s) and Slowed 15% for 3 s.",
          hit(0.4 * 3, IN_REACH) + debuff("Poison", 4, 0.01, IN_REACH) + debuff("Slow", 3, 0.15, IN_REACH),
          "Retuned", "Kept; the swarm stays on them a moment (Slow)."),
    "Stings that land hard (crit damage), and a swarm that slows the line.")
PET("Lila", {"energyGain": 0.03, "special": 0.02},
    Skill("Heart Sync", "BEEP-BEAT!", 15, "Every hero gets 8 energy, heals 2% of its max HP and gets Might 10% for "
          "4 s.", energy(8) + heal(0.02) + team("Might", 4, 0.1), "Retuned",
          "Kept; the heartbeat pulse turns red on the heroes (Might)."),
    "The team's heartbeat: its 22.5 energy each was 1.9 times its price; now ultimates come sooner and hit "
    "harder, and the beat pumps them up.")
PET("Toofs", {"maxHp": 0.05},
    Skill("Spare Wheels", "HUB-LOCK!", 15, "A Shield of 13% of max HP on every hero for 6 s.", shield(0.13),
          "Retuned", "Kept."),
    "Kept as it was, a bigger shield to fit the new price.")
PET("Ground", {"attack": 0.05},
    Skill("Feedback Bark", "KRRR-EEP!", 15, "0.6x attack and a 0.6 s Stun on every enemy in reach, and the feedback "
          "Seals them for 3 s (no specials).",
          hit(0.6, IN_REACH) + debuff("Stun", 0.6, enemies=IN_REACH) + debuff("Seal", 3, enemies=IN_REACH),
          "Reworked", "Kept; a static crackle stays on the enemies (Seal)."),
    "The long stun was over the price and bosses shrug holds off now; a short stun and a Seal still stop them.")

# ---------------------------------------------------------------- Epic
PET("Morris", {"attackSpeed": 0.032, "critDamage": 0.08},
    Skill("Quill Drop", "FUFF-THUNK!", 15, "Three 2.5x attack quills on the back enemy in reach; it Withers (10% of "
          "attack a second, 4 s) and is Moonless for 5 s (20% more damage taken, no healing).",
          hit(7.5) + debuff("Wither", 4, 0.1) + debuff("Moonless", 5, 0.2), "Retuned",
          "Kept; the quills stay stuck in the enemy (Moonless)."),
    "Quills that stick: the back enemy can't heal and takes more from everyone.")
PET("Batty", {"dodge": 0.024, "damageReduction": 0.012},
    Skill("Ghost Step", "FOOOF!", 15, "Every enemy on the screen is Blinded 25% for 6 s.",
          debuff("Blind", 6, 0.25, VISIBLE), "Kept", "Kept."),
    "A ghost: the team is harder to hit (dodge), and the skill already fit.")
PET("InvincibleDog", {"maxHp": 0.06, "damageReduction": 0.012},
    Skill("Hold the Line", "STAY BACK!", 10, "Every hero takes 26% less damage (Guard) for 4 s.",
          team("Guard", 4, 0.26), "Kept", "Kept."),
    "On budget and right for it.")
PET("Toothlasher", {"attack": 0.06, "critChance": 0.01},
    Skill("Ram Check", "KLOK!", 12, "5x attack on the front enemy in reach, and its armor breaks 20% for 5 s.",
          hit(5) + debuff("ArmorBreak", 5, 0.2, focus=True), "Retuned", "Kept."),
    "The right idea; a harder ram.")
PET("Toothhustler", {"energyGain": 0.04, "attackSpeed": 0.032},
    Skill("Rainbow Relay", "GO-GO-GO!", 15, "Every hero gets Haste 22% for 5 s.", team("Haste", 5, 0.22),
          "Retuned", "Kept."),
    "The team speed-up (39% for 5 s) was 1.7 times its price; 22% fits.")

# ---------------------------------------------------------------- Legendary
PET("Jeffy", {"attack": 0.08, "lifesteal": 0.012},
    Skill("Snack Attack", "CHOMP-CHOMP!", 15, "A 7x attack bite on the enemy in reach with the least HP, then a 4x bite "
          "on the one with the least HP then; the snack heals every hero 5% of its max HP.",
          hit(7) + hit(4) + heal(0.05), "Retuned", "Kept; crumbs of green light fall on the heroes as they heal."),
    "A biter that was under its price (0.56): bigger bites, and it shares the snack (lifesteal, a heal).")
PET("Alliloki", {"energyGain": 0.08, "dodge": 0.016},
    Skill("Look Over There", "PSST!", 15, "Every hero gets 10 energy, and every enemy on the screen Despairs 15% for "
          "5 s (deals 15% less, and its special charges at half speed).",
          energy(10) + debuff("Despair", 5, 0.15, VISIBLE), "Reworked",
          "Kept; the trick's green smoke hangs on the enemies (Despair)."),
    "A trickster: its skill (25.5 energy each and a Blind) was 1.7 times its price; the trick now makes the "
    "enemies fight worse.")
PET("BabyTrunk", {"maxHp": 0.12},
    Skill("Root Wall", "TWIG-LOCK!", 15, "Roots burst up and hold every enemy in reach for 1 s, and every hero "
          "regenerates 2% of its max HP a second for 7 s.",
          debuff("Stun", 1, enemies=IN_REACH) + team("Regen", 7, 0.02), "Reworked",
          "New: roots burst from the ground and wrap the enemies in reach; green leaves glow on the heroes (Regen)."),
    "A young tree: roots that hold the line and sap that mends the team. The variety pass (2026-12-12) took it off "
    "Shields and Guard, which six of the seven Defense pets gave.")
PET("Locked", {"attack": 0.08, "attackSpeed": 0.032},
    Skill("Bellows Breath", "FUFF-FWOOSH!", 15, "Two breaths on every enemy in reach: 1.2x attack, then 2.4x and Burn "
          "(15% of attack a second, 5 s).", hit(3.6, IN_REACH) + debuff("Burn", 5, 0.15, IN_REACH), "Retuned",
          "Kept."),
    "The right idea, under its price (0.55); hotter breaths.")
PET("Locky", {"energyGain": 0.06, "special": 0.06},
    Skill("Pocket Outlet", "PLUG IN!", 12, "Every hero gets 18 energy.", energy(18), "Retuned", "Kept."),
    "40.8 energy to every hero every 12 s was 2.2 times its price; 18 fits, and the passive now powers "
    "ultimates up (special).")
PET("Cosmoze", {"maxHp": 0.08, "damageReduction": 0.024},
    Skill("Psi-Push", "PSI-CLICK!", 15, "Telekinesis lifts the back enemy in reach for 2 s, and a psychic wave "
          "Weakens every enemy on the screen 30% for 4 s.",
          debuff("Stun", 2) + debuff("Weaken", 4, 0.3, VISIBLE), "Reworked",
          "New: a violet glow lifts the back enemy off its feet; a psychic ring ripples out over the screen."),
    "A space dog with telekinesis: the variety pass (2026-12-12) took it off Shields; it pushes the enemies "
    "around instead, on other targets than Baby Trunk's roots.")

# ---------------------------------------------------------------- Mythic
PET("Geese", {"attack": 0.12, "dodge": 0.016},
    Skill("Grab Bag", "YOINK-SNAP!", 15, "13x attack on the enemy in reach with the most HP; it's Weakened 30% for 5 s "
          "and Sealed for 4 s (the geese run off with its special).",
          hit(13) + debuff("Weaken", 5, 0.3) + debuff("Seal", 4), "Retuned",
          "Kept; the geese flap off with a glowing bundle (Seal)."),
    "Thieves: the team slips away (dodge), and they steal the big enemy's special.")
PET("Throggy", {"energyGain": 0.10, "special": 0.06},
    Skill("Thunder Croak", "KA-CHARGE!", 15, "Lightning strikes every enemy on the screen for 2x attack, and every hero "
          "gets Haste 20% for 5 s.", hit(2, VISIBLE) + team("Haste", 5, 0.2), "Reworked",
          "Kept: the hammer's charge, now croaked up into the sky; the lightning comes down on the enemies."),
    "A thunder frog: its passive keeps charging ultimates (energy gain); the variety pass (2026-12-12) gave the "
    "skill the storm instead of more energy, which six of the seven Support pets gave.")
PET("Fenris", {"attack": 0.12, "critDamage": 0.08},
    Skill("Two-Wolf Hunt", "GRR-RAAH!", 15, "6x attack on the front enemy in reach and 6x on the back one (one enemy "
          "alone takes both); each Withers (12% of attack a second, 4 s) and is Slowed 30% for 4 s.",
          hit(12) + debuff("Wither", 4, 0.12, 2) + debuff("Slow", 4, 0.3, 2), "Retuned",
          "Kept; the bitten enemies limp (Slow)."),
    "Wolves hamstring their prey; it was under its price (0.56).")
PET("HellDino", {"attack": 0.16},
    Skill("Furnace Roar", "BRAAARR!", 15, "4x attack on every enemy on the screen, and the roar cracks their armor: "
          "Armor break 20% for 4 s.", hit(4, VISIBLE) + debuff("ArmorBreak", 4, 0.2, VISIBLE), "Reworked",
          "Kept; the enemies' outlines crack orange (Armor break)."),
    "A roar that cracks armor, so the team hits harder: the variety pass (2026-12-12) took it off Locked's Burn and "
    "Ground's Seal.")
PET("Behemoth", {"maxHp": 0.10, "damageReduction": 0.036},
    Skill("Spiked Plating", "KLIK-KLANK!", 15, "Its plates close over the team: every hero takes 50% less damage "
          "(Guard) for 2 s. Then they open into spikes: every hero sends 60% of the damage it takes back at its "
          "attacker (Reflect) for 8 s.", team("Guard", 2, 0.5) + team("Reflect", 8, 0.6), "Reworked",
          "New: grey plates snap shut over the heroes, then flip open into spikes."),
    "Armor that bites back: the variety pass (2026-12-12) took it off Shields; two phases, a short wall and then "
    "long spikes.")

# ---------------------------------------------------------------- Secret
PET("GrandProtector", {"maxHp": 0.12, "damageReduction": 0.048},
    Skill("Breakwater", "HUSH-WHOOM!", 15, "Every hero takes 48% less damage (Guard) for 3 s, then 30% less for 6 s.",
          team("Guard", 3, 0.48) + team("Guard", 6, 0.3), "Kept", "Kept."),
    "On budget and right for it.")
PET("FonFongFan", {"attack": 0.14, "critDamage": 0.12},
    Skill("Jade Lattice", "KRAK-SPLIT!", 20, "10x attack on the enemy in reach with the most HP, whose armor breaks 25% "
          "for 5 s; then the lattice cracks through every enemy in reach for 4x and Slows them 20% for 3 s.",
          hit(10) + debuff("ArmorBreak", 5, 0.25, focus=True) + hit(4, IN_REACH)
          + debuff("Slow", 3, 0.2, IN_REACH), "Retuned", "Kept; the jade cracks stay glowing under them (Slow)."),
    "A martial artist's lattice, under its price (0.65); harder strikes.")

# ---------------------------------------------------------------- Divine
PET("Allyoth", {"attack": 0.18, "lifesteal": 0.021},
    Skill("Stormmouth", "GULP-BOOM!", 15, "4x attack on every enemy on the screen, which Despairs 20% for 4 s; then a "
          "6x gulp on the one it hit with the least HP left.",
          hit(4, VISIBLE) + debuff("Despair", 4, 0.2, VISIBLE) + hit(6), "Retuned",
          "Kept; a dark storm hangs over the enemies (Despair)."),
    "A god of the deep, under its price (0.52): a storm that breaks their will, and the team feeds (lifesteal).")
PET("Phoenix", {"energyGain": 0.15, "special": 0.10},
    Skill("Second Sunrise", "RISE UP!", 15, "Every hero heals 20% of its max HP, gets 15 energy and Regen 1% of max HP "
          "a second for 5 s. If a hero is down (once a wave), the one who fell last rises with 25% of its max HP.",
          heal(0.2) + energy(15) + team("Regen", 5, 0.01) + REVIVE, "Reworked",
          "Kept; the rising sun's glow stays on the heroes (Regen)."),
    "Its heal and 49.5 energy each were 1.6 times its price before the revive; the revive now has a fixed "
    "25% and the rest fits.")


# ---------------------------------------------------------------- checks and the doc
def read_pets():
    path = os.path.join(ROOT, "src", "ReplicatedStorage", "Features", "Pets", "PetDefinitions.luau")
    text = open(path, encoding="utf-8").read()
    out = {}
    for m in re.finditer(r'\n\t(\w+) = \{\n\t\tname = "([^"]+)",\n\t\trarity = "(\w+)",\n\t\trole = "(\w+)",', text):
        out[m.group(1)] = {"name": m.group(2), "rarity": m.group(3), "role": m.group(4)}
    return out


def passive_points(p):
    return sum(v / POINT[s] for s, v in p.items())


def pct(x):
    return f"{x * 100:.1f}".rstrip("0").rstrip(".") + "%"


def passive_text(p):
    parts = []
    for s, v in p.items():
        parts.append(f"{pct(v)} {STAT_TEXT[s]}" if s == "damageReduction" else f"+{pct(v)} {STAT_TEXT[s]}")
    return ", ".join(parts)


def check(pets):
    problems = []
    if {p["id"] for p in PETS} != set(pets):
        problems.append(f"the plan has {len(PETS)} pets, the game {len(pets)}")
    for p in PETS:
        d = pets.get(p["id"])
        if not d:
            continue
        rp = passive_points(p["passive"]) / PASSIVE[d["rarity"]]
        if abs(rp - 1) > TOLERANCE:
            problems.append(f"{p['id']}: passive {rp:.2f} of its budget")
        s = p["skill"]
        rs = s.bp / skill_budget(d["rarity"], s.cooldown)
        if abs(rs - 1) > TOLERANCE:
            problems.append(f"{p['id']}: skill {rs:.2f} of its budget")
    return problems


def doc_pets(pets):
    out = []
    for r in RARITIES:
        rows = [p for p in PETS if pets[p["id"]]["rarity"] == r]
        out += [f"### {r}", ""]
        for p in rows:
            d, s = pets[p["id"]], p["skill"]
            out += [f"#### {d['name']} ({d['role']})", "",
                    f"- **Why:** {p['why']}",
                    f"- **Passive** (every hero, all battle): {passive_text(p['passive'])}. "
                    f"({passive_points(p['passive']):.1f} of {PASSIVE[r]} points.)",
                    f"- **Skill: {s.name}** ({s.word}), every {s.cooldown:g} s. {s.verdict}. {s.text} "
                    f"({s.bp:.1f} of {skill_budget(r, s.cooldown):.1f} BP.)",
                    f"- **Look:** {s.look}", ""]
    return out


def doc_coverage():
    counts = {s: 0 for s in STAT_NAME}
    for p in PETS:
        for s in p["passive"]:
            counts[s] += 1
    before = {"attack": 11, "maxHp": 7, "attackSpeed": 8, "critChance": 6, "damageReduction": 5, "energyGain": 7}
    out = ["| Stat | Pets | Before |", "|---|---|---|"]
    for s, n in counts.items():
        out.append(f"| {STAT_NAME[s]} | {n} | {before.get(s, 0)} |")
    return out


ROUND = 12 * (1 + 0.15 * 0.5)  # a Rare hero's normal attacks a round, in BP (tools/kits/kits.py)
LADDER = {"Rare": 1.0, "Epic": 1.08, "Legendary": 1.17, "Mythic": 1.32, "Secret": 1.45, "Divine": 1.6}


def doc_power():
    out = ["| Rarity | Pet a round (BP) | A hero of its rarity a round (BP) | Pet against that hero |", "|---|---|---|---|"]
    for r in RARITIES:
        pet = PASSIVE[r] * HEROES / POINTS_PER_BP + skill_budget(r, 15) * 12 / 15
        hero = LADDER[r] * (ROUND + price.BUDGET[r] + price.PASSIVE[r] / POINTS_PER_BP)
        out.append(f"| {r} | {pet:.1f} | {hero:.1f} | {pet / hero:.2f} |")
    return out


def write_doc(pets):
    path = os.path.join(ROOT, "docs", "PET_PLAN.md")
    text = open(path, encoding="utf-8").read()
    for tag, lines in (("PETS", doc_pets(pets)), ("COVERAGE", doc_coverage()), ("POWER", doc_power())):
        start, end = f"<!-- {tag} START -->", f"<!-- {tag} END -->"
        block = start + "\n\n" + "\n".join(lines).rstrip() + "\n\n" + end
        text, n = re.subn(re.escape(start) + r".*?" + re.escape(end), lambda _: block, text, flags=re.S)
        if n != 1:
            raise SystemExit(f"docs/PET_PLAN.md has no {tag} markers")
    open(path, "w", encoding="utf-8", newline="\n").write(text)


if __name__ == "__main__":
    pets = read_pets()
    if len(sys.argv) > 1 and sys.argv[1] == "doc":
        write_doc(pets)
    misses = check(pets)
    rs = [p["skill"].bp / skill_budget(pets[p["id"]]["rarity"], p["skill"].cooldown) for p in PETS]
    rp = [passive_points(p["passive"]) / PASSIVE[pets[p["id"]]["rarity"]] for p in PETS]
    print(f"{len(PETS)} pets; passives {min(rp):.2f} to {max(rp):.2f}, skills {min(rs):.2f} to {max(rs):.2f} of "
          f"budget; {len(misses)} problems")
    for m in misses:
        print("  " + m)
