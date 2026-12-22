"""Claude's plan for the three World Bosses (docs/WORLD_BOSS.md, batch W1, 2026-12-14): their kits, how
long a fight with each lasts, how much damage a team gets in, and their attack.

    python tools/world_boss/boss_plan.py          prices the three bosses
    python tools/world_boss/boss_plan.py doc      also rewrites the generated parts of docs/WORLD_BOSS.md

Why a new model (the Origin Bosses' is tools/origin_boss/boss_plan.py): a World Boss fight has no win.
His HP is the shared pool (25 billion), so a fight lasts until the team falls (or the cap), and what a
fight is worth is the damage the team gets in before that. So the model plays each fight out, tenth
of a second by tenth of a second, against a standard team of four, and reports:

- the fight's length: when the last hero falls;
- its damage: the team's damage before then, in seconds of a full, unhindered team's damage (so 60
  means as much as four heroes deal in 60 s with nothing in their way).

The team: four even heroes, the front one hit first. Each deals 60% of its damage with normal attacks
and 40% with its ultimate, which fires when its energy reaches 100 (about every 12 s). Healing isn't
played out: it's inside the team's endurance, which is calibrated from a measured fight (O10's report:
a 40,240 team lost to Teflan, Celestial Rush's first boss, in 15.1 s at a known attack).

His attack follows the team's power, through BossScaling.forPower (the strength behind a power), so
every team meets him at the same relative strength and the model needs only one team. Each boss's
attack multiple is solved so that all three give the same damage, and the fight lasts about 75 s.
The model is good to about 20%; W11's real fights replace its guesses.
"""

import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DOC = os.path.join(ROOT, "docs", "WORLD_BOSS.md")

# The model's guesses (marked as such in the doc; W11's fights replace them).
SQUAD = 4
DT = 0.1
NORMAL_SHARE = 0.6  # a hero's damage from normal attacks; the rest is its ultimate
ENERGY_MAX = 100  # BattleConfig
ENERGY_RATE = ENERGY_MAX / 12  # BattleConfig.ENERGY_FILL_SECONDS: about 8.3 energy a second
CRIT_MULTIPLIER = 1.5  # BattleConfig
TARGET_SECONDS = 75  # a fight's length for any team (decided range: 60 to 90)
TANKY, FRAGILE = 2.0, 0.5  # a team twice as hard to kill, and half as hard, for the spread
CUT_IN = 2.0  # seconds of cut-in in O10's Teflan fight, taken off its 15.1 s

# The World Boss's shared rules as W1 priced him. The game's own have moved on since (WorldBossConfig,
# 2026-12-22: +50% every 5 s, attack 15x), so don't regenerate the doc's PRICE table from here.
RAMP_EVERY = 10  # seconds
RAMP_STEP = 0.25  # +25% of his damage each step, added up: x1.25 at 10 s, x2.5 at 60 s, x3 at 80 s
TWIST_AT = 40  # fight seconds
CAP = 180  # fight seconds
BASE_ATTACK = 58  # each boss's attack stat, as the Origin Bosses'

# O10's calibration fight (docs/ORIGIN_BALANCE.md, "Cross-mode checks"): Teflan, at Celestial Rush's
# scale (attack 85x base at 30k, his recommendation 350,000), beat a 40,240 team in 15.1 s.
POWER_CURVE = 1.3
TEFLAN_ATTACK = 52 * 85 * (350000 / 30000) ** (1 / POWER_CURVE) / (40240 / 30000) ** (1 / POWER_CURVE)
TEFLAN_SECONDS = 15.1 - CUT_IN


class Hero:
    def __init__(self, hp):
        self.hp = hp
        self.energy = 0.0
        self.stars = 0
        self.armor_break = 0.0  # seconds left
        self.alive = True


def run(boss, attack, endurance, record=False):
    """Plays one fight out. `attack` is his attack and `endurance` the team's HP, in the same units.
    Returns (seconds, damage), damage in seconds of a full team's damage."""
    heroes = [Hero(endurance / SQUAD) for _ in range(SQUAD)]
    a = boss["attack"]
    special = boss["special"]
    crit = 1 + a["crit"] * (CRIT_MULTIPLIER - 1)
    t = 0.0
    damage = 0.0
    attack_clock = 0.0
    attacks = 0
    special_clock = special["cooldown"] - special["first"]
    might = 0.0  # seconds of the team's Might left
    exposed = 0.0  # seconds of his Humbled left
    twin = None  # the Star Twin: {"hp", "attack_clock"} while it stands
    twin_back = None  # when it forms again
    judgement = None  # {"ends", "dealt"} while one charges
    next_judgement = TWIST_AT if boss.get("judgement") else None
    titan = False
    log = []

    def standing():
        return [h for h in heroes if h.alive]

    def hit(hero, amount):
        if not hero.alive:
            return
        amount *= 1 + (0.2 if hero.armor_break > 0 else 0)
        hero.hp -= amount
        if hero.hp <= 0:
            hero.alive = False

    def star(hero):
        hero.stars += 1
        if hero.stars >= boss["constellation"]["stars"]:
            hero.stars = 0
            hit(hero, boss["constellation"]["burst"] * attack * crit * ramp)

    while t < CAP:
        alive = standing()
        if not alive:
            break
        ramp = 1 + RAMP_STEP * int(t // RAMP_EVERY)
        twisted = t >= TWIST_AT

        # The twist, once, on the fight clock.
        if twisted and boss.get("titan") and not titan:
            titan = True
        if twisted and boss.get("twin") and twin is None and twin_back is None:
            twin = {"hp": boss["twin"]["hp"], "clock": 0.0}
        if twin_back is not None and t >= twin_back:
            twin = {"hp": boss["twin"]["hp"], "clock": 0.0}
            twin_back = None

        # The team's damage this tick: normal attacks, and an ultimate whenever a hero's energy is full.
        boost = (1.25 if might > 0 else 1.0) * (1.5 if exposed > 0 else 1.0)
        dealt = 0.0
        for h in alive:
            dealt += NORMAL_SHARE / SQUAD * DT
            h.energy += ENERGY_RATE * DT
            if h.energy >= ENERGY_MAX:
                h.energy -= ENERGY_MAX
                dealt += (1 - NORMAL_SHARE) / SQUAD * ENERGY_MAX / ENERGY_RATE
        dealt *= boost
        damage += dealt  # damage to the Star Twin counts as damage to him (decided in the kit)
        if twin is not None:
            twin["hp"] -= dealt * NORMAL_SHARE  # its share: the normal attacks, which hit the front enemy
            if twin["hp"] <= 0:
                twin = None
                twin_back = t + boss["twin"]["back"]
                might = boss["twin"]["might_seconds"]
        if judgement is not None:
            judgement["dealt"] += dealt / boost  # the bar fills with the team's damage before Humbled

        # His normal attacks: the front hero standing (and Titan Form's splash, Prism Light's split).
        attack_clock += DT
        if attack_clock >= a["interval"]:
            attack_clock -= a["interval"]
            attacks += 1
            front = alive[0]
            power = attack * crit * ramp
            hit(front, power)
            trait = boss.get("trait", {})
            if trait.get("drain") and attacks % trait["every"] == 0:
                front.energy = max(0.0, front.energy - trait["drain"])
            if boss.get("constellation"):
                star(front)
            if trait.get("split") and attacks % trait["every"] == 0:
                for h in alive[1:1 + trait["count"]]:
                    hit(h, trait["split"] * power)
            if titan:
                for h in alive[1:]:
                    hit(h, boss["titan"] * power)

        # The Star Twin's attacks: a share of his, his trait, no ultimate.
        if twin is not None:
            twin["clock"] += DT
            if twin["clock"] >= a["interval"]:
                twin["clock"] -= a["interval"]
                alive = standing()
                if alive:
                    hit(alive[0], boss["twin"]["attack"] * attack * crit * ramp)
                    star(alive[0])

        # His ultimate: a hit on every hero standing, and what comes with it.
        special_clock += DT
        if special_clock >= special["cooldown"]:
            special_clock -= special["cooldown"]
            for h in standing():
                hit(h, special["hit"] * attack * crit * ramp)
                if special.get("drain"):
                    h.energy = max(0.0, h.energy - special["drain"])
                if special.get("armor_break"):
                    h.armor_break = special["armor_break"]
                if special.get("star"):
                    star(h)

        # Final Judgement: every `every` s from the twist, a bar that fills with the team's damage.
        if next_judgement is not None and t >= next_judgement and judgement is None:
            judgement = {"ends": t + boss["judgement"]["seconds"], "dealt": 0.0}
            next_judgement += boss["judgement"]["every"]
        if judgement is not None and t >= judgement["ends"]:
            if judgement["dealt"] >= boss["judgement"]["bar"]:
                exposed = boss["judgement"]["humbled"]
                log.append((round(t), "broken"))
            else:
                for h in standing():
                    hit(h, boss["judgement"]["blow"] * attack * crit * ramp)
                log.append((round(t), "falls"))
            judgement = None

        for h in heroes:
            h.armor_break = max(0.0, h.armor_break - DT)
        might = max(0.0, might - DT)
        exposed = max(0.0, exposed - DT)
        t += DT
    if record:
        return t, damage, log
    return t, damage


def teflan_endurance():
    """The team's endurance, in attack units, from O10's Teflan fight (no ramp, no twist)."""
    teflan = {"attack": {"interval": 1.5, "crit": 0.12},
              "special": {"cooldown": 10, "first": 5, "hit": 1.3}}

    def seconds(endurance):
        global RAMP_STEP
        saved, RAMP_STEP = RAMP_STEP, 0.0
        try:
            return run(teflan, 1.0, endurance)[0]
        finally:
            RAMP_STEP = saved

    low, high = 1.0, 500.0
    for _ in range(60):
        mid = (low + high) / 2
        if seconds(mid) < TEFLAN_SECONDS:
            low = mid
        else:
            high = mid
    return (low + high) / 2 * TEFLAN_ATTACK  # in raw attack points at matched strength


# The three bosses (WORLD_BOSS.md, "The three bosses"). Texts are what the doc and the screen say.
BOSSES = [
    {
        "id": "Galaxus", "name": "Galaxus", "title": "THE DEVOURER OF WORLDS", "range": 30,
        "attack": {"interval": 1.5, "crit": 0.14},
        "attack_text": "Power Cosmic bolts from his hands (ranged).",
        "trait": {"drain": 25, "every": 3},
        "trait_name": "Hunger",
        "trait_text": "Every 3rd bolt devours 25 energy from the hero it hits (about 3 s of filling).",
        "special": {"cooldown": 11, "first": 6, "hit": 1.6, "drain": 15},
        "special_name": "Planet Eater",
        "special_text": "Every 11 s (first at 6 s): a world rises over the team and he drinks it, then hurls "
                        "the swallowed power back: 1.6x his attack to every hero, and 15 energy devoured from "
                        "each.",
        "titan": 0.4,
        "twist_name": "Titan Form",
        "twist_text": "He swells to his full size (1.3x bigger) and the Power Cosmic spills over: for the rest "
                      "of the fight every bolt also strikes every other hero for 40% of its damage.",
        "tip": "Hunger slows your ultimates, so heroes who hit hard with normal attacks shine here. Bring "
               "healing for Titan Form: from 40 s every bolt reaches the whole team.",
        "look": "Ultimate: the whole Earth (row 3, first piece) rises over the team; a beam (row 2, the long "
                "lance) runs from it to his raised hands while it cracks and shrinks (row 3: the half-eaten "
                "world, the small one, then the burst); he throws the power back and the purple rings (row "
                "3, the two ellipses) roll out under every hero. Hunger's bite: the purple crescents (row 2 "
                "right). Titan Form: the three pillars (row 3 right) rise behind him as he grows, and each "
                "splash lands as the ground ring (row 5 right).",
        "engine": ["energy devoured by a boss's hit and by his ultimate",
                   "an enemy's attacks that also strike every other hero (Titan Form; the heroes' giant form, "
                   "mirrored), and growing on the screen"],
    },
    {
        "id": "Infinity", "name": "Infinity", "title": "THE LIVING COSMOS", "range": 30,
        "attack": {"interval": 1.4, "crit": 0.14},
        "attack_text": "Comets thrown from his hands (ranged).",
        "constellation": {"stars": 4, "burst": 1.2},
        "trait_name": "Constellation",
        "trait_text": "Each comet sets a star on the hero it hits. At the 4th star the constellation closes "
                      "and bursts: 1.2x his attack to that hero, and its stars clear.",
        "special": {"cooldown": 11, "first": 6, "hit": 1.5, "star": True},
        "special_name": "Galaxy Collapse",
        "special_text": "Every 11 s (first at 6 s): a galaxy spins up over the team, collapses into a black "
                        "hole and explodes in a star burst: 1.5x his attack to every hero, and each gets a "
                        "star.",
        "twin": {"hp": 8.0, "attack": 0.4, "back": 15, "might_seconds": 8},
        "twist_name": "Star Twin",
        "twist_text": "The stars peel off his body into a twin of starlight, in front of him. It has the HP "
                      "your team deals in 8 s (its damage over the first 40 s), 40% of his attack and his "
                      "Constellation, and "
                      "no ultimate. Damage to the twin counts as damage to Infinity. When it falls its stars "
                      "burst over the team: Might (25% more damage) for 8 s. It forms again 15 s later.",
        "tip": "Break the Star Twin fast for its Might. A Taunt or quick heals keep the constellations off "
               "your damage dealers.",
        "look": "Ultimate: a galaxy spins up over the team (row 3: the big galaxy, then the smaller ones), "
                "is sucked into a black hole (row 3: the three black holes, large to small) and explodes "
                "as the white star burst (row 4, second piece) with the ripples (row 4, the ellipses). "
                "Constellation: over each hero the stars build up dot by dot (row 4 right: two dots, the "
                "line, the triangle, the diamond) and close into the circle before the burst. Star Twin: "
                "his own poses, pale blue and see-through, stepping out of the swirl (row 5).",
        "engine": ["stars counted on each hero, bursting at 4 and shown over the hero",
                   "the Star Twin (Clone Vats' addFighter, with HP from the team's own damage, its damage "
                   "counted for him, the team's Might when it falls, and forming again on a timer)"],
    },
    {
        "id": "TheAboveAll", "name": "The Above All", "title": "THE SOURCE OF ALL CREATION", "range": 30,
        "attack": {"interval": 1.5, "crit": 0.14},
        "attack_text": "Golden arrows of light (ranged).",
        "trait": {"split": 0.5, "every": 3, "count": 2},
        "trait_name": "Prism Light",
        "trait_text": "Every 3rd arrow splits in three: the hero it hits takes it, and the two heroes behind "
                      "take half each.",
        "special": {"cooldown": 11, "first": 6, "hit": 1.5, "armor_break": 4},
        "special_name": "Pillars of Creation",
        "special_text": "Every 11 s (first at 6 s): gold targets lock onto each hero, then pillars of light "
                        "rise under them: 1.5x his attack to every hero, and each is Armor broken (20% more "
                        "damage taken, 4 s).",
        "judgement": {"seconds": 8, "every": 30, "bar": 6.0, "humbled": 8, "blow": 3.0},
        "twist_name": "Final Judgement",
        "twist_text": "He rises and a gold JUDGEMENT bar opens over him for 8 s, and again every 30 s "
                      "after. It fills with the team's damage: fill it (what your team "
                      "deals in 6 s, by its damage over the first 40 s) and the judgement breaks: he's Humbled and takes 50% more damage for "
                      "8 s. Miss it, and the judgement falls: 3x his attack to every hero. He keeps "
                      "attacking while it charges.",
        "tip": "Keep your team standing for the judgements: a full team breaks them and earns 8 s of big "
               "damage. Late in the fight, with heroes down, the judgement is what ends it.",
        "look": "Ultimate: the gold targets (row 7, the reticles) lock onto each hero and turn, then the "
                "pillars of light (row 3, small to large) rise under them. Prism Light: the arrow (row 2) "
                "breaks into the three small bolts (row 2, the triple dash). Final Judgement: the sun burst "
                "(row 3) opens behind him as he rises; broken, the cracked sphere (row 3, second piece) "
                "shatters over him; fallen, the tall pillars come down on every hero with the figure's "
                "outline (row 4) flashing over each.",
        "engine": ["a split to the two heroes behind (Odin's pierce, with a count)",
                   "Final Judgement: a damage bar on a timer, with a reward and a blow (reusable for the "
                   "planned Secret bosses' break bar)"],
    },
]


def solve():
    """Each boss's attack multiple (at 30k, as BossScaling takes it), all giving the same damage, with
    the three fights averaging TARGET_SECONDS."""
    endurance = teflan_endurance()

    def attack_for(boss, target_damage):
        low, high = 1.0, 2000.0  # multiples of the base attack
        for _ in range(50):
            mid = (low + high) / 2
            if run(boss, BASE_ATTACK * mid, endurance)[1] > target_damage:
                low = mid
            else:
                high = mid
        return (low + high) / 2

    low, high = 10.0, 150.0
    for _ in range(40):
        target = (low + high) / 2
        multiples = [attack_for(b, target) for b in BOSSES]
        seconds = [run(b, BASE_ATTACK * m, endurance)[0] for b, m in zip(BOSSES, multiples)]
        if sum(seconds) / len(seconds) > TARGET_SECONDS:
            high = target  # fights too long: a smaller damage target, so a stronger boss
        else:
            low = target
    target = (low + high) / 2
    multiples = [attack_for(b, target) for b in BOSSES]
    return endurance, target, multiples


def report():
    endurance, target, multiples = solve()
    common = round(sum(multiples) / len(multiples))
    rows = []
    for boss, multiple in zip(BOSSES, multiples):
        by_boss = round(multiple / common, 2)
        attack = BASE_ATTACK * common * by_boss
        seconds, damage, log = run(boss, attack, endurance, record=True)
        tanky = run(boss, attack, endurance * TANKY)
        fragile = run(boss, attack, endurance * FRAGILE)
        no_twist = dict(boss)
        for key in ("titan", "twin", "judgement"):
            no_twist.pop(key, None)
        plain = run(no_twist, attack, endurance)
        rows.append({"boss": boss, "by_boss": by_boss, "seconds": seconds, "damage": damage,
                     "tanky": tanky, "fragile": fragile, "plain": plain, "log": log})
    return common, target, rows


def fmt(n):
    return f"{n:,.0f}"


def kits_text():
    out = []
    for boss in BOSSES:
        a = boss["attack"]
        out.append(f"#### {boss['name']}: {boss['title']}")
        out.append("")
        out.append(f"- **Attack:** every {a['interval']} s, {a['crit'] * 100:.0f}% crit, range {boss['range']}. "
                   f"{boss['attack_text']}")
        out.append(f"- **Trait, {boss['trait_name']}:** {boss['trait_text']}")
        out.append(f"- **Ultimate, {boss['special_name']}:** {boss['special_text']}")
        out.append(f"- **At {TWIST_AT} s, {boss['twist_name']}:** {boss['twist_text']}")
        out.append(f"- **Tip (on the screen):** {boss['tip']}")
        out.append(f"- **Look (W8 to W10):** {boss['look']}")
        out.append(f"- **New engine parts:** {'; '.join(boss['engine'])}.")
        out.append("")
    return "\n".join(out).rstrip()


def price_table():
    common, target, rows = report()
    out = [f"His attack at 30,000 power is **{common}x** his base attack ({BASE_ATTACK}), times each boss's "
           "multiple below, and grows with the team's power as `BossScaling.forPower` grows it.",
           "",
           "| Boss | Attack multiple | Fight (s) | Damage (s of a full team's) | Without the twist | "
           f"A team {TANKY:g}x as tough | {FRAGILE:g}x as tough |",
           "|---|---|---|---|---|---|---|"]
    for r in rows:
        out.append(f"| **{r['boss']['name']}** | {r['by_boss']:.2f} | {r['seconds']:.0f} | {r['damage']:.1f} | "
                   f"{r['plain'][0]:.0f} s, {r['plain'][1]:.1f} | {r['tanky'][0]:.0f} s, {r['tanky'][1]:.1f} | "
                   f"{r['fragile'][0]:.0f} s, {r['fragile'][1]:.1f} |")
    return "\n".join(out)


def replace_block(text, name, body):
    pattern = re.compile(rf"(<!-- {name} START -->).*?(<!-- {name} END -->)", re.S)
    if not pattern.search(text):
        raise SystemExit(f"{DOC} has no {name} block")
    return pattern.sub(lambda m: m.group(1) + "\n\n" + body + "\n\n" + m.group(2), text)


def main():
    common, target, rows = report()
    print(f"team endurance from Teflan: {teflan_endurance():,.0f} attack points (matched strength)")
    print(f"common attack multiple at 30k: {common}x base   target damage: {target:.1f} s of a full team's\n")
    for r in rows:
        print(f"{r['boss']['name']:14} x{r['by_boss']:.2f}  fight {r['seconds']:5.1f} s  damage {r['damage']:5.1f}"
              f"   no twist {r['plain'][0]:5.1f} s / {r['plain'][1]:5.1f}"
              f"   tanky {r['tanky'][0]:5.1f} s / {r['tanky'][1]:5.1f}"
              f"   fragile {r['fragile'][0]:5.1f} s / {r['fragile'][1]:5.1f}")
        if r["log"]:
            print(f"{'':14} judgements: {r['log']}")
    damages = [r["damage"] for r in rows]
    spread = max(damages) / min(damages) - 1
    print(f"\ndamage spread across the three: {spread * 100:.1f}%")
    if len(sys.argv) > 1 and sys.argv[1] == "doc":
        with open(DOC, encoding="utf8") as f:
            text = f.read()
        text = replace_block(text, "KITS", kits_text())
        text = replace_block(text, "PRICE", price_table())
        with open(DOC, "w", encoding="utf8", newline="\n") as f:
            f.write(text)
        print(f"wrote {DOC}")
    if spread > 0.10:
        sys.exit(1)


if __name__ == "__main__":
    main()
