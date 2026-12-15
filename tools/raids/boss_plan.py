"""Claude's plan for the four raid bosses (docs/RAIDS.md, batch RD1, 2026-12-15): their kits, how
dangerous each is against Boss Rush's ten Celestials (the Origin Bosses' yardstick), and their stats
at the owner's recommended powers.

    python tools/raids/boss_plan.py          prices every boss against the Celestials
    python tools/raids/boss_plan.py doc      also rewrites the generated parts of docs/RAIDS.md

How a boss is priced: the Origin Boss model (tools/origin_boss/boss_plan.py, imported, not copied),
with the raid bosses' new parts added below. A fight is two halves by the boss's HP; in each the
model works out the pressure the boss puts on a squad of four, how much longer the squad needs
(toughness) and how much of its damage is left (suppression). Danger is pressure times time, times
the boss's base attack and HP, against the Celestials' average. Every raid boss must land within 15%
of it, as every Origin Boss does. The new parts' numbers below are guesses, marked as such in the
doc; RD4's and RD11's real fights replace them, as O10's did for the Origin Bosses.
"""

import importlib.util
import math
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DOC = os.path.join(ROOT, "docs", "RAIDS.md")

_spec = importlib.util.spec_from_file_location(
    "origin_boss_plan", os.path.join(ROOT, "tools", "origin_boss", "boss_plan.py"))
origin = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(origin)

SQUAD = origin.SQUAD
HALF_SECONDS = origin.HALF_SECONDS
NORMAL_SHARE = origin.NORMAL_SHARE
ULT_SHARE = origin.ULT_SHARE
SQUAD_HITS = origin.SQUAD_HITS
BACK_TARGET = origin.BACK_TARGET
BAND = origin.BAND

# The new parts' guesses (RD4 and RD11 replace them with real fights).
HERO_HIT = 0.3  # a hero's normal hit, in multiples of the boss's attack at the recommended power
SHIELD_SOAK = 0.15  # the share of a boss's damage the heroes' Shields soak, on average
HEAL_BACK = 0.15  # the share of a boss's damage the heroes heal back, on average
ULT_CYCLE = 12.0  # seconds between one hero's ultimates (BattleConfig.ENERGY_FILL_SECONDS)
AOE_ULTS = 0.5  # the share of the heroes' ultimates that reach every enemy (and so every fake)
LOCK_TARGET = 1.3  # the squad's top damage dealer is usually a back-line hero, like BACK_TARGET
SNAP_RISK = 1.5  # damage taken by two heroes holding alone counts this much (they can fall)

# The raid fights' scale (proposal, RD1). Origin fights at their recommendation last about 25 to
# 30 s at 1x (ORIGIN_BALANCE.md); a raid aims at about 45 s, so its trait, three or four ultimates
# and its twist all show. So 1.6x the Origin HP and about 1/1.75 its attack: a team at the power
# wins a little more often than at an Origin Boss (AUTO RAID farms it). The attack grows from
# 95,000 to 225,000 power as the Origin Bosses' does from Hard to Nightmare (105 to 135).
REFERENCE_POWER = origin.REFERENCE_POWER
HP_SCALE = 48
ATTACK_LOW, ATTACK_HIGH = 60, 77
ATTACK_FROM, ATTACK_TO = 95000, 225000

# The owner's recommended powers (2026-12-15), by rung.
DIFFICULTIES = ["Normal", "Hard", "Nightmare"]
POWERS = {
    "DeceptiveGod": (30000, 60000, 120000),
    "MadRobot": (50000, 100000, 140000),
    "GauntletTitan": (70000, 140000, 180000),
    "DrDemise": (90000, 180000, 240000),
}

# Titan's six stones, in the order the gauntlet fires them (every 5th attack).
STONES = [
    ("Power", "purple", "hits for double damage"),
    ("Space", "blue", "also strikes the hero furthest back for his full attack"),
    ("Reality", "red", "Blinds the hero (50% of its attacks miss, 4 s)"),
    ("Soul", "orange", "heals him for 2% of his max HP"),
    ("Time", "green", "Slows the hero (40% slower attacks, 4 s)"),
    ("Mind", "yellow", "Seals the hero (no energy, 3 s)"),
]


def raid_half(boss, second):
    """The Origin model's half, then the raid bosses' own parts on top."""
    base = dict(boss)
    raid = boss.get("raid", {})
    twist = raid.get("twist", {}) if second else {}
    # Doom Unleashed changes his ultimate for the second half.
    if twist.get("unleashed"):
        cooldown, hit, cost = twist["unleashed"]
        special = dict(boss["special"])
        special["cooldown"] = cooldown
        special["hit"] = hit
        base["special"] = special
    h = origin.half_of(base, second)
    attack = boss["attack"]
    crit = 1 + attack["crit"] * (origin.CRIT_MULTIPLIER - 1)
    rate = 1 / attack["interval"]
    special = base["special"]

    # Deceptive God's trait: a Confused hero swings at its own team.
    confuse = raid.get("confuse")
    if confuse:
        every, seconds, strength = confuse
        u = origin.uptime(rate / every, seconds)
        h.suppression *= 1 - NORMAL_SHARE * strength * u / SQUAD
        h.pressure += SQUAD_HITS / SQUAD * strength * u * HERO_HIT

    # Mad Robot's trait: every bolt goes to the locked hero, each one harder than the last. In his
    # Overload (second half) he attacks faster, the climb is steeper and higher, and he overheats.
    lock = raid.get("lock")
    if lock:
        period, step, cap = lock
        speed, busy = 0.0, 1.0
        overload = twist.get("overload")
        if overload:
            speed, step, cap, every, heat, taken = overload
            busy = 1 - heat / every
            h.toughness /= 1 + taken * heat / every
        bolts = max(1, round(period * (1 + speed) / attack["interval"]))
        ramp = sum(min(step * i, cap) for i in range(bolts)) / bolts
        h.pressure += rate * crit * ((1 + speed) * busy * LOCK_TARGET * (1 + ramp) - 1)

    # Mad Robot's ultimate burns through Shields.
    if special.get("pierce_shields"):
        h.pressure += special["hit"] * SQUAD * crit / special["cooldown"] * SHIELD_SOAK / (1 - SHIELD_SOAK)

    # Titan's trait: a stone every 5th attack, the six in turn.
    if raid.get("stones"):
        every = raid["stones"]
        per_stone = rate / every / len(STONES)  # each stone's firings a second
        h.pressure += per_stone * crit * (1.0 + BACK_TARGET)  # Power's double, Space's back hit
        blind = origin.uptime(per_stone, 4)
        slow = origin.uptime(per_stone, 4)
        seal = origin.uptime(per_stone, 3)
        h.suppression *= 1 - origin.status_suppression("Blind", 0.5, blind / SQUAD)
        h.suppression *= 1 - origin.status_suppression("Slow", 0.4, slow / SQUAD)
        h.suppression *= 1 - origin.status_suppression("Seal", 0, seal / SQUAD)
        heal = 0.02 * per_stone * HALF_SECONDS  # Soul's heals over a half, in max HP
        h.toughness *= (0.5 + heal) / 0.5

    # Titan's ultimate lands 3 s late: a team that shields in time soaks more of it.
    if special.get("delay"):
        h.pressure -= special["hit"] * SQUAD * crit / special["cooldown"] * 0.1

    # Dr Demise's trait: each hero ultimate that hits him draws a pillar on its caster.
    retort = raid.get("retort")
    if retort:
        hit, seal = retort
        ults = SQUAD / ULT_CYCLE
        h.pressure += ults * hit * crit
        # The Seal holds the caster's energy, so its next ultimate comes `seal` seconds later.
        h.suppression *= 1 - ULT_SHARE * (1 - ULT_CYCLE / (ULT_CYCLE + seal))

    # Dr Demise's Hex: healing and Shields on the heroes are halved while it lasts.
    hex_ = special.get("hex")
    if hex_:
        seconds, strength = hex_
        u = origin.every_uptime(special["cooldown"], seconds)
        h.amp *= 1 / (1 - (SHIELD_SOAK + HEAL_BACK) * strength * u)

    # Deceptive God's twist: the fakes, broken by hits or any ultimate that reaches them.
    fakes = twist.get("fakes")
    if fakes:
        count, hits, attack_share, reform, pushback = fakes
        to_fakes = count / (count + 1)
        normal_on_fakes = SQUAD_HITS * NORMAL_SHARE / (NORMAL_SHARE + ULT_SHARE) * to_fakes
        ult_breaks = SQUAD / ULT_CYCLE * AOE_ULTS  # ultimates a second that break every fake
        up = min(count * hits / max(normal_on_fakes, 0.1), 1 / max(ult_breaks, 0.01))
        cycle = up + reform
        wasted = NORMAL_SHARE * to_fakes * up / cycle
        h.toughness /= 1 - wasted
        h.pressure += count * attack_share * rate * crit * up / cycle
        # Breaking both snaps the illusion back on him: his Rift of Lies comes `pushback` s later.
        rift = special["hit"] * SQUAD * crit / special["cooldown"]
        h.pressure -= rift * min(pushback / cycle, 1)

    # Titan's twist: the snap. Two heroes are dust for a while; the others hold alone.
    snap = twist.get("snap")
    if snap:
        gone, seconds = snap
        left = (SQUAD - gone) / SQUAD
        h.extra_seconds += 0  # he fights on: the time is in toughness below
        lost = seconds * (1 - left)  # seconds of the squad's damage lost
        h.toughness *= (HALF_SECONDS + lost) / HALF_SECONDS
        # The damage taken in those seconds counts SNAP_RISK times.
        h.pressure *= (HALF_SECONDS + lost + seconds * (SNAP_RISK - 1)) / (HALF_SECONDS + lost)

    # Doom Unleashed: each of his faster ultimates costs him his own HP.
    if twist.get("unleashed"):
        cooldown, hit, cost = twist["unleashed"]
        casts = HALF_SECONDS * h.toughness / h.suppression / cooldown
        h.toughness *= max(0.5 - cost * casts, 0.2) / 0.5
    return h


def danger(boss, reference):
    hp_factor = boss["hp"] / reference["hp"]
    total = 0.0
    halves = []
    for second in (False, True):
        h = raid_half(boss, second)
        seconds = h.danger_seconds(hp_factor)
        fighting = seconds - h.extra_seconds
        total += h.rate() * fighting
        halves.append((h, seconds))
    return total * boss["attack_stat"] / reference["attack"], halves


# The four raid bosses (RAIDS.md, "The four bosses"). Base stats are for level 1, as the
# Celestials' and Origin Bosses' are; the owner's powers grow them.
BOSSES = [
    {
        "id": "DeceptiveGod", "name": "Deceptive God", "origin": "Mystic", "title": "THE GOD OF LIES",
        "hp": 6600, "attack_stat": 58, "range": 30,
        "attack": {"interval": 1.3, "crit": 0.14},
        "attack_text": "Blue scepter bolts, from the back (ranged).",
        "special": {"cooldown": 10, "first": 5, "hit": 1.8,
                    "statuses": [{"effect": "Blind", "to": "Team", "seconds": 3, "strength": 0.3}]},
        "raid": {"confuse": (3, 3, 0.3),
                 "twist": {"fakes": (2, 10, 0.5, 10, 3)}},
        "trait_name": "Silver Tongue",
        "trait_text": "Every 3rd bolt Confuses the hero it hits for 3 s: 30% of its normal attacks strike "
                      "the nearest other hero instead, at its own damage (a hero alone just misses).",
        "special_name": "Rift of Lies",
        "special_text": "Every 10 s (first at 5 s): a rift tears open over the team and a copy of him "
                        "steps out beside each hero and strikes: 1.8x his attack to every hero, then the "
                        "copies burst in their faces: every hero is Blinded for 3 s (30% of its attacks miss).",
        "twist_name": "Which One Is Real?",
        "twist_text": "He vanishes in a green ripple and three of him step out in a row, the real one "
                      "among two fakes, trading places every 8 s; the heroes aim at them as at any "
                      "enemies. A fake has his look and his bolts at 50% of his attack (with Silver "
                      "Tongue), takes no damage, and breaks after 10 normal hits or at once when any "
                      "ultimate reaches it. When the second one breaks, the illusion snaps back on him: "
                      "his Rift of Lies comes 3 s later. 10 s after, two new fakes step out.",
        "tip": "Bring ultimates that hit every enemy: they break both fakes at once and push his "
               "Rift of Lies back. A single-target ultimate may land on a fake and break only it.",
        "look": "Bolts: the scepter charges in its blue swirl (row 2, third piece), fires the orb that "
                "stretches into the long bolt (row 2), and bursts in the blue star. Rift of Lies: the "
                "two halves of the green rift (row 4) open over the team; a green copy (row 3, the "
                "casting and scepter-swing copies) steps out by each hero and swings, then dissolves "
                "into green squares (row 3, the last two copies) with the blue star burst on each "
                "hero. The twist: the green ripple with the star (row 4) where he stands, then three "
                "of him in his own colors; a broken fake dissolves like the copies; when the second "
                "breaks, the green ripple closes back in on him.",
        "new_pieces": "A small question-mark pop over each body when they trade places (proposal), "
                      "drawn in the sheet's green.",
        "engine": ["Confuse on a hero (its swing hits the nearest other hero)",
                   "Which One Is Real? (fakes that take no damage and break after hits or any "
                   "ultimate, trading places, and the snap-back that delays his ultimate)"],
    },
    {
        "id": "MadRobot", "name": "Mad Robot", "origin": "Tech", "title": "THE EXTINCTION ENGINE",
        "hp": 6800, "attack_stat": 58, "range": 30,
        "attack": {"interval": 1.5, "crit": 0.15},
        "attack_text": "Red repulsor bolts, from range.",
        "special": {"cooldown": 11, "first": 6, "hit": 1.5, "pierce_shields": True, "statuses": []},
        "raid": {"lock": (8, 0.1, 0.5),
                 "twist": {"overload": (0.5, 0.2, 1.0, 15, 3, 0.4)}},
        "trait_name": "Threat Assessment",
        "trait_text": "He locks onto the hero that dealt him the most damage in the last 8 s (a red "
                      "reticle over it) and sends every bolt at it, each one 10% harder than the last, "
                      "up to 50%. He picks again every 8 s (the front hero first, before anyone has hit "
                      "him), or when it falls. A hero with Taunt still pulls his bolts, and the climb.",
        "special_name": "Extinction Beam",
        "special_text": "Every 11 s (first at 6 s): his hands charge for a second, then the screen-long beam "
                        "sweeps the team: it burns away every Shield it touches, then hits every hero for "
                        "1.5x his attack.",
        "twist_name": "Overload",
        "twist_text": "His core overloads and his bolts become twin beams: 50% faster attacks, and "
                      "Threat Assessment climbs twice as fast and twice as high (20% a bolt, up to "
                      "100%). Every 15 s he overheats for 3 s: he vents, can't attack or use his "
                      "ultimate, and takes 40% more damage.",
        "tip": "Shield and heal whoever he hunts, and save your ultimates for when he overheats.",
        "look": "Bolts: the red bolts (row 2) with the small burst on the hero. Threat Assessment: a "
                "red reticle over the locked hero (new piece). Extinction Beam: the twin orbs (row 3) "
                "glow in his hands, the thin screen-long beam (row 4) fires, then the thick one (row 5) "
                "sweeps across the team, with the big burst (row 6) on each hero and the shards of the "
                "broken Shields. Overload: the twin beams (row 3) replace his bolts, and the forked beam "
                "(row 3) flicks between two heroes when he picks again; overheating, the spray of red "
                "shards (rows 2 and 6, right) vents from him.",
        "new_pieces": "The red target reticle, drawn in the sheet's red and white.",
        "engine": ["Threat Assessment (bolts at the top damage dealer, climbing)",
                   "a boss ultimate that ends Shields before it hits",
                   "Overload (a faster attack, a steeper climb, overheat windows that take more damage)"],
    },
    {
        "id": "GauntletTitan", "name": "Gauntlet Titan", "origin": "Cosmic", "title": "THE INEVITABLE",
        "hp": 7400, "attack_stat": 62, "range": 20,
        "attack": {"interval": 1.6, "crit": 0.15},
        "attack_text": "Purple power blasts from the gauntlet, from mid range.",
        "special": {"cooldown": 11, "first": 6, "hit": 2.2, "delay": 3, "statuses": []},
        "raid": {"stones": 5, "twist": {"snap": (2, 10)}},
        "trait_name": "The Six Stones",
        "trait_text": "Every 5th blast fires the next stone of the six, in turn: Power hits for double; "
                      "Space also strikes the hero furthest back; Reality Blinds (50%, 4 s); Soul heals "
                      "him 2% of his max HP; Time Slows (40%, 4 s); Mind Seals (3 s). The next stone "
                      "glows on his gauntlet.",
        "special_name": "Stones of Ruin",
        "special_text": "Every 11 s (first at 6 s): the gold ring forms over the team and the six stones "
                        "lodge in it, glowing over the heroes. 3 s later it closes and bursts: 2.2x his "
                        "attack to every hero. Shields given in those 3 s count.",
        "twist_name": "The Snap",
        "twist_text": "He raises the gauntlet and snaps: the screen goes white, and two heroes at random "
                      "turn to dust. For 10 s they're gone (they can't act or be hit, and his attacks "
                      "and Stones of Ruin pass to the others). Then they come back with the HP they "
                      "had, or at once if the others all fall.",
        "tip": "Keep every hero able to stand alone for 10 s, and shield the team when the ring forms.",
        "look": "Blasts: the purple bolts (row 2) with the purple burst; a stone's blast carries its "
                "stone (row 3, the six stones) and bursts in its color. Stones of Ruin: the gold ring "
                "(row 4) forms over the team, the six stones fly into it (the ring set with the stones, "
                "row 4), the rainbow pinwheel spins (row 3), then the rainbow blast (row 4, first) "
                "bursts on every hero. The Snap: his snap pose (row 1, fifth), a white screen, the "
                "purple slash ring (row 4) around each chosen hero, then the dust (row 4) as it fades; "
                "the dust gathers back when they return.",
        "new_pieces": "A dust-to-hero dissolve: the hero's own sprite breaking into the sheet's purple "
                      "dust (built from the sprite in the scene, not drawn).",
        "engine": ["The Six Stones (a turn of six effects on every 5th attack)",
                   "a boss ultimate that lands 3 s after it's cast",
                   "The Snap (heroes sent away for a while, then back)"],
    },
    {
        "id": "DrDemise", "name": "Dr Demise", "origin": "Mystic", "title": "THE IRON SORCERER",
        "hp": 6800, "attack_stat": 60, "range": 30,
        "attack": {"interval": 1.5, "crit": 0.16},
        "attack_text": "Green lightning, from range.",
        "special": {"cooldown": 11, "first": 5, "hit": 1.5, "hex": (5, 0.5), "statuses": []},
        "raid": {"retort": (1.0, 3),
                 "twist": {"unleashed": (5, 1.4, 0.01)}},
        "trait_name": "Doom's Retort",
        "trait_text": "Each hero ultimate that hits him opens a rune circle under the hero that cast it, "
                      "and 2 s later a lightning pillar strikes it: 1.0x his attack, and it's Sealed "
                      "for 3 s (no energy). Once per hero every 4 s.",
        "special_name": "Doom's Dominion",
        "special_text": "Every 11 s (first at 5 s): one great rune circle opens under the whole team "
                        "and three lightning pillars march across it, from the front hero to the back "
                        "one: 1.5x his attack to every hero as they pass, and every hero is Hexed for "
                        "5 s: healing and Shields it gets are halved.",
        "twist_name": "Doom Unleashed",
        "twist_text": "He rises in the great circle and stops holding back: Doom's Dominion comes every "
                      "5 s instead of 11, for 1.4x his attack (still Hexing), and each cast burns 1% of "
                      "his own max HP.",
        "tip": "Every ultimate has a price: spread them out so the pillars don't stack, and bring "
               "Shields that land between his casts. At half HP, outlast the storm: it burns him too.",
        "look": "Lightning: the green bolts (row 2) branching into the burst. Doom's Retort: the small "
                "rune circle (row 3, first) under the caster, a lightning pillar (row 3, right) and the "
                "sigil burst (row 4) for the Seal. Doom's Dominion: the flat circle (row 3) stretches "
                "under the whole team and lights into the circle with rising lightning (row 3); the "
                "three lightning pillars (row 3) march across it from front to back, with the green "
                "starburst (row 4) on each hero they pass. Hexed heroes keep a small fading rune (row "
                "4) over them. Doom Unleashed: he rises, and the great circle crowned with lightning "
                "(row 4, first) spins under him for the rest of the fight.",
        "new_pieces": "None: the sheet has every piece.",
        "engine": ["Doom's Retort (a pillar on the caster of each ultimate that hits him)",
                   "Hex (a new status: healing and Shields received halved)",
                   "Doom Unleashed (a faster ultimate that costs him HP)"],
    },
]


def attack_scale(power):
    """The base attack multiple at a power: 60 up to 95,000, rising to 77 at 225,000 (proposal)."""
    t = min(max((power - ATTACK_FROM) / (ATTACK_TO - ATTACK_FROM), 0), 1)
    return ATTACK_LOW + (ATTACK_HIGH - ATTACK_LOW) * t


def stat_scale(power):
    strength = (power / REFERENCE_POWER) ** (1 / origin.POWER_CURVE)
    return HP_SCALE * strength, attack_scale(power) * strength


def check():
    celestial = [origin.danger(c, origin.REFERENCE)[0] for c in origin.CELESTIALS]
    average = sum(celestial) / len(celestial)
    rows = []
    ok = True
    for boss in origin.BOSSES:
        rows.append(("Origin", boss["name"], origin.danger(boss, origin.REFERENCE)[0] / average, None))
    for boss in BOSSES:
        d, (first, second) = danger(boss, origin.REFERENCE)
        lift = (second[0].rate() * (second[1] - second[0].extra_seconds)) / (
            first[0].rate() * (first[1] - first[0].extra_seconds))
        ratio = d / average
        ok = ok and abs(ratio - 1) <= BAND
        rows.append(("Raid", boss["name"], ratio, lift))
    return rows, ok


def fmt(n):
    return f"{n:,.0f}"


def danger_table():
    rows, _ = check()
    out = ["| Boss | Danger (Celestials' average = 1.00) | Second half against the first |",
           "|---|---|---|"]
    for kind, name, ratio, lift in rows:
        if kind == "Raid":
            out.append(f"| **{name}** | **{ratio:.2f}** | {lift:.2f}x |")
    origins = [r[2] for r in rows if r[0] == "Origin"]
    out.append(f"| The six Origin Bosses | {min(origins):.2f} to {max(origins):.2f} | |")
    out.append(f"| The ten Celestials | 0.63 to 1.48 | {origin.celestial_lift():.2f}x on average |")
    return "\n".join(out)


def tier_table():
    out = ["| Boss | | Normal | Hard | Nightmare |", "|---|---|---|---|---|"]
    for boss in BOSSES:
        powers = POWERS[boss["id"]]
        out.append(f"| **{boss['name']}** | Power | " + " | ".join(fmt(p) for p in powers) + " |")
        out.append("| | Level shown | " + " | ".join(f"{origin.level_for_power(p):.0f}" for p in powers) + " |")
        cells = []
        for p in powers:
            hp, attack = stat_scale(p)
            cells.append(f"{fmt(boss['hp'] * hp)} / {fmt(boss['attack_stat'] * attack)}")
        out.append("| | HP / attack | " + " | ".join(cells) + " |")
    hp, attack = origin.stat_scale(95000, 105)
    out.append("")
    out.append(f"For scale, an Origin Boss on Hard (95,000) has 30x HP and 105x attack at 30,000 grown "
               f"to {hp:.0f}x and {attack:.0f}x: Dormama has {fmt(6600 * hp)} HP and {fmt(58 * attack)} "
               f"attack there. A raid boss at the same power has {stat_scale(95000)[0]:.0f}x and "
               f"{stat_scale(95000)[1]:.0f}x.")
    return "\n".join(out)


def kits_text():
    out = []
    for boss in BOSSES:
        a = boss["attack"]
        stats = (f"HP {fmt(boss['hp'])}, attack {boss['attack_stat']}, an attack every {a['interval']} s, "
                 f"{a['crit'] * 100:.0f}% crit, range {boss['range']} (level 1; the owner's powers grow "
                 f"HP and attack)")
        out.append(f"#### {boss['name']} ({boss['origin']}): {boss['title']}")
        out.append("")
        out.append(f"- **Stats:** {stats}. {boss['attack_text']}")
        out.append(f"- **Trait, {boss['trait_name']}:** {boss['trait_text']}")
        out.append(f"- **Ultimate, {boss['special_name']}:** {boss['special_text']}")
        out.append(f"- **At half HP, {boss['twist_name']}:** {boss['twist_text']}")
        out.append(f"- **Dossier tip:** {boss['tip']}")
        out.append(f"- **Look (RD9, RD10):** {boss['look']}")
        out.append(f"- **New pieces:** {boss['new_pieces']}")
        out.append(f"- **New engine parts:** {'; '.join(boss['engine'])}.")
        out.append("")
    return "\n".join(out).rstrip()


def replace_block(text, name, body):
    pattern = re.compile(rf"(<!-- {name} START -->).*?(<!-- {name} END -->)", re.S)
    if not pattern.search(text):
        raise SystemExit(f"{DOC} has no {name} block")
    return pattern.sub(lambda m: m.group(1) + "\n\n" + body + "\n\n" + m.group(2), text)


def main():
    rows, ok = check()
    for kind, name, ratio, lift in rows:
        mark = "" if kind == "Origin" or abs(ratio - 1) <= BAND else "  <-- outside the band"
        extra = f"   second half {lift:.2f}x" if lift is not None else ""
        print(f"{kind:7} {name:24} {ratio:5.2f}{extra}{mark}")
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
