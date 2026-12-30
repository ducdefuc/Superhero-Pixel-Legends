"""Every hero's planned kit (docs/KIT_PLAN.md): base stats, ultimate, passive and their ascended
versions, each priced against its rarity's budget (price.py).

    python tools/kits/kits.py check     every kit's price against its budget, and the misses
    python tools/kits/kits.py doc       rewrites the generated part of docs/KIT_PLAN.md
    python tools/kits/kits.py stats     writes every hero's planned stats (ladder x build) into
                                        HeroDefinitions.luau, and the kit lab's KitLabData.luau

The kits themselves are in kits_rare_epic.py, kits_legendary_mythic.py, kits_secret_divine.py,
kits_new_heroes.py (to _n7), kits_act3_s4.py and kits_act3_s5.py.
"""

import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import price  # noqa: E402

# ---------------------------------------------------------------------------------------------------
# Base stats: a class's Rare stats, times its rarity's step, times the hero's build (KIT_PLAN.md,
# "Base stats").

TEMPLATE = {
    "Tank": {"hp": 1500, "atk": 52, "interval": 1.30, "crit": 0.08, "range": 6},
    "Fighter": {"hp": 1050, "atk": 64, "interval": 1.00, "crit": 0.15, "range": 6},
    "Range": {"hp": 760, "atk": 76, "interval": 1.20, "crit": 0.15, "range": 32},
    "Support": {"hp": 950, "atk": 54, "interval": 1.10, "crit": 0.10, "range": 30},
}
LADDER = {"Rare": 1.00, "Epic": 1.08, "Legendary": 1.17, "Mythic": 1.32, "Secret": 1.45, "Divine": 1.60}
ASCENDED_STATS = 1.10
# On top of the ladder for a player's own heroes, so a new pull beats a maxed hero of the rarity below
# (HeroStats.RARITY_STATS). Not in HeroDefinitions, so those heroes as enemies don't have it.
PLAYER_STATS = {"Legendary": 1.087, "Mythic": 1.35, "Secret": 1.75, "Divine": 1.85}


def player_step(rarity):
    return LADDER[rarity] * PLAYER_STATS.get(rarity, 1)


BUILDS = {
    "Standard": {},
    "Wall": {"hp": 1.10, "atk": 0.90},
    "Bruiser": {"hp": 0.92, "interval": 1.15},
    "Duelist": {"atk": 0.95, "crit": 0.22},
    "Speedster": {"hp": 0.95, "atk": 0.74, "interval": 0.72},
    "Brawler": {"hp": 1.15, "atk": 0.95},
    "Assassin": {"hp": 0.88, "atk": 1.10, "crit": 0.20},
    "Blaster": {"hp": 0.90, "range": 30},
    "Sniper": {"atk": 1.21, "interval": 1.45, "crit": 0.20},
    "Gunner": {"atk": 0.80, "interval": 0.95},
    "Caster": {"hp": 1.08, "atk": 0.95},
    "Melee": {"hp": 1.30, "atk": 0.90, "range": 6},
}
BUILD_TEXT = {
    "Standard": "the class's usual stats",
    "Wall": "+10% HP, -10% attack",
    "Bruiser": "-8% HP, attacks every 1.15 s",
    "Duelist": "-5% attack, 22% crit",
    "Speedster": "-5% HP, -26% attack, attacks every 0.72 s",
    "Brawler": "+15% HP, -5% attack",
    "Assassin": "-12% HP, +10% attack, 20% crit",
    "Blaster": "-10% HP, shoots from range 30",
    "Sniper": "+21% attack, attacks every 1.45 s, 20% crit",
    "Gunner": "-20% attack, attacks every 0.95 s",
    "Caster": "+8% HP, -5% attack",
    "Melee": "+30% HP, -10% attack, fights at range 6",
}


def stats(cls, rarity, build, attack=1):
    t, b, step = TEMPLATE[cls], BUILDS[build], LADDER[rarity]
    return {
        "hp": round(t["hp"] * step * b.get("hp", 1) / 10) * 10,
        "atk": round(t["atk"] * step * b.get("atk", 1) * attack),
        "interval": b.get("interval", t["interval"]),
        "crit": b.get("crit", t["crit"]),
        "range": b.get("range", t["range"]),
    }


# The fields of a hero's `stats` in HeroDefinitions.luau that come from the plan, and how each is
# written. moveSpeed isn't planned (battles don't use it) and stays as it is.
STAT_FIELDS = (
    ("maxHp", "hp", lambda v: str(int(v))),
    ("attack", "atk", lambda v: str(int(v))),
    ("attackInterval", "interval", lambda v: f"{v:g}"),
    ("critChance", "crit", lambda v: f"{v:g}"),
    ("range", "range", lambda v: str(int(v))),
)


def game_stats_match(defn, s):
    g = defn["stats"]
    return all(abs(g[field] - s[key]) < 1e-9 for field, key, _ in STAT_FIELDS)


def write_stats(heroes):
    """Sets every hero's stats in HeroDefinitions.luau to its planned ones. Returns the ids it changed."""
    path = price.DEFINITIONS
    text = open(path, encoding="utf-8").read()
    entry = re.compile(r"^\t([A-Za-z_][A-Za-z0-9_]*) = \{\n", re.M)
    changed = []
    for hid, d in heroes.items():
        s = stats(d["role"], d["rarity"], KITS[hid]["build"], KITS[hid]["attack"])
        m = re.search(r"^\t" + re.escape(hid) + r" = \{\n", text, flags=re.M)
        if not m:
            raise ValueError(f"{hid}: no entry in HeroDefinitions.luau")
        start = text.index("\n\t\tstats = {\n", m.end())
        following = entry.search(text, m.end())
        if following and following.start() < start:
            raise ValueError(f"{hid}: its entry has no stats block")
        end = text.index("\n\t\t},", start)
        block = text[start:end]
        for field, key, fmt in STAT_FIELDS:
            block, n = re.subn(r"(\n\t\t\t" + field + r" = )[^,\n]+,", lambda mm: mm.group(1) + fmt(s[key]) + ",", block)
            if n != 1:
                raise ValueError(f"{hid}: {field} appears {n} times in its stats")
        if block != text[start:end]:
            changed.append(hid)
            text = text[:start] + block + text[end:]
    open(path, "w", encoding="utf-8", newline="\n").write(text)
    return changed


from kitlib import KITS  # noqa: E402
import kits_rare_epic  # noqa: E402,F401
import kits_legendary_mythic  # noqa: E402,F401
import kits_secret_divine  # noqa: E402,F401
import kits_new_heroes  # noqa: E402,F401
import kits_new_heroes_n2  # noqa: E402,F401
import kits_new_heroes_n3  # noqa: E402,F401
import kits_new_heroes_n4  # noqa: E402,F401
import kits_new_heroes_n5  # noqa: E402,F401
import kits_new_heroes_n6  # noqa: E402,F401
import kits_new_heroes_n7  # noqa: E402,F401
import kits_act3_s4  # noqa: E402,F401
import kits_act3_s5  # noqa: E402,F401
import kits_new_secrets  # noqa: E402,F401
import ascended_rare_epic  # noqa: E402,F401  (A2: replaces the Rare and Epic ascended kits)
import ascended_legendary_mythic  # noqa: E402,F401  (A3: replaces the Legendary and Mythic ascended kits)

# ---------------------------------------------------------------------------------------------------

EFFECT_NAMES = {"ArmorBreak": "Armor break", "TimeStop": "Time stop"}


def now_text(defn):
    u = defn["ultimate"]
    bits = []
    if u.get("power"):
        bits.append(f"{u['power']:g}x" + (f" x{u['hits']:g} hits" if u.get("hits") else ""))
    for key, label in (("seconds", " s"), ("reach", " reach"), ("heal", " heal"), ("selfHeal", " heal"),
                       ("energy", " energy"), ("splash", "x splash"), ("absorb", " absorb")):
        if u.get(key) and key != "reach":
            bits.append(f"{u[key]:g}{label}")
    if u.get("damageTaken"):
        bits.append(f"-{round((1 - u['damageTaken']) * 100)}% damage taken")
    if u.get("damageDealt"):
        bits.append(f"+{round((u['damageDealt'] - 1) * 100)}% damage")
    if u.get("attackSpeed"):
        bits.append(f"+{round((u['attackSpeed'] - 1) * 100)}% attack speed")
    for st in u.get("statuses", []):
        bits.append(f"{EFFECT_NAMES.get(st['effect'], st['effect'])} to {st['to'].lower()}")
    return f"{u['name']} ({u['kind']}: {', '.join(bits) or 'no numbers'})"


def ratio_text(total, budget):
    return f"{total:.1f} of {budget:g}"


def asc_passive_points(k):
    """The ascended passive's points: the base passive plus the line ascension adds (the 2026-12-15 design),
    or the 2026-12-12 plan's whole ascended passive."""
    if k.get("asc_line"):
        return k["passive"].points + k["asc_line"].points
    return k["asc_passive"].points


def check(heroes):
    misses = []
    for hid, d in heroes.items():
        if hid not in KITS:
            misses.append(f"{hid}: no kit")
            continue
        k, r, cls = KITS[hid], d["rarity"], d["role"]
        rows = [("ultimate", price.price(k["ult"].spec, cls)[0], price.BUDGET[r]),
                ("passive", k["passive"].points, price.passive_budget(r, cls))]
        if r in price.ASCENDED_BUDGET:
            rows.append(("ascended ultimate", price.price(k["asc_ult"].spec, cls)[0], price.ASCENDED_BUDGET[r]))
            rows.append(("ascended passive", asc_passive_points(k), price.passive_budget(r, cls, True)))
        for what, got, budget in rows:
            if abs(got / budget - 1) > 0.15:
                misses.append(f"{hid} {what}: {got:.1f} of {budget:g} ({got / budget:.2f})")
        if not game_stats_match(d, stats(cls, r, k["build"], k["attack"])):
            misses.append(f"{hid}: its stats in the game aren't the plan's (python tools/kits/kits.py stats)")
    for hid in KITS:
        if hid not in heroes:
            misses.append(f"{hid}: kit for a hero not in the game")
    return misses


def hero_block(hid, d):
    k, r, cls = KITS[hid], d["rarity"], d["role"]
    s = stats(cls, r, k["build"], k["attack"])
    extra = f"; {(k['attack'] - 1) * 100:+.0f}% attack of its own" if k["attack"] != 1 else ""
    now_total = price.price(price.current_spec(d), cls)[0]
    ult_total = price.price(k["ult"].spec, cls)[0]
    g = d["stats"]
    now_stats = ("in the game" if game_stats_match(d, s) else
                 f"now {round(g['maxHp'])} HP, {round(g['attack'])} attack, every {g['attackInterval']:g} s")
    lines = [
        f"#### {d['name']} (`{hid}`): {r} {cls}, {d['origin']}",
        "",
        f"- **Verdict: {k['verdict']}.** {k['why']}",
        f"- **Now:** {now_text(d)}, worth {ratio_text(now_total, price.BUDGET[r])}.",
        f"- **Stats** ({k['build']}: {BUILD_TEXT[k['build']]}{extra}): {s['hp']} HP, {s['atk']} attack, "
        f"an attack every {s['interval']:g} s, {round(s['crit'] * 100)}% crit, range {s['range']} "
        f"({now_stats}).",
        f"- **Ultimate: {k['ult'].name}** ({ratio_text(ult_total, price.BUDGET[r])}). {k['ult'].text}",
        f"- **Look:** {k['look']}",
        f"- **Passive: {k['passive'].name}** ({ratio_text(k['passive'].points, price.passive_budget(r, cls))}). "
        f"{k['passive'].text}",
    ]
    if r in price.ASCENDED_BUDGET and k.get("asc_line"):
        a, line = k["asc_ult"], k["asc_line"]
        a_total = price.price(a.spec, cls)[0]
        kind = "a new move" if k["asc_kind"] == "New" else "the base move, bigger"
        name = d.get("ascendedName")
        lines.append(f"- **Ascended{' as ' + name if name else ''}: {a.name}** "
                     f"({ratio_text(a_total, price.ASCENDED_BUDGET[r])}; {kind}). {a.text}")
        lines.append(f"  - *Why:* {k['asc_why']}")
        lines.append(f"  - *Look:* {k['asc_look']}")
        lines.append(f"- **Ascended passive: {k['passive'].name} + {line.name}** "
                     f"({ratio_text(asc_passive_points(k), price.passive_budget(r, cls, True))}). {line.text}")
    elif r in price.ASCENDED_BUDGET:
        a = k["asc_ult"]
        a_total = price.price(a.spec, cls)[0]
        ap = k["asc_passive"]
        lines.append(f"- **Ascended ultimate: {a.name}** ({ratio_text(a_total, price.ASCENDED_BUDGET[r])}). {a.text}")
        label = "Ascended passive" if ap.name.endswith(", ascended") else f"Ascended passive: {ap.name}"
        lines.append(f"- **{label}** ({ratio_text(ap.points, price.passive_budget(r, cls, True))}). {ap.text}")
    lines.append("")
    return lines


def doc(heroes):
    out = []
    for r in price.RARITIES:
        out.append(f"### {r}")
        out.append("")
        b = f"Ultimate {price.BUDGET[r]:g}, passive {price.PASSIVE[r]:g} ({price.PASSIVE[r] * 1.25:g} for a Support)"
        if r in price.ASCENDED_BUDGET:
            b += (f"; ascended: ultimate {price.ASCENDED_BUDGET[r]:g}, passive {price.ASCENDED_PASSIVE[r]:g} "
                  f"({price.ASCENDED_PASSIVE[r] * 1.25:g} for a Support)")
        out.append(f"Budgets: {b}. Stats: {LADDER[r]:g}x the class's Rare stats.")
        out.append("")
        for cls in price.CLASSES:
            for hid, d in sorted(heroes.items(), key=lambda kv: kv[1]["name"]):
                if d["rarity"] == r and d["role"] == cls:
                    out.extend(hero_block(hid, d))
    return out


def summary(heroes):
    """The verdict table: one row per hero."""
    out = ["| Hero | Rarity | Class | Verdict | Now | Planned | Ascended |", "|---|---|---|---|---|---|---|"]
    for r in price.RARITIES:
        for cls in price.CLASSES:
            for hid, d in sorted(heroes.items(), key=lambda kv: kv[1]["name"]):
                if d["rarity"] != r or d["role"] != cls:
                    continue
                k = KITS[hid]
                now = price.price(price.current_spec(d), cls)[0] / price.BUDGET[r]
                new = price.price(k["ult"].spec, cls)[0] / price.BUDGET[r]
                asc = (price.price(k["asc_ult"].spec, cls)[0] / price.ASCENDED_BUDGET[r]
                       if r in price.ASCENDED_BUDGET else None)
                out.append(f"| {d['name']} | {r} | {cls} | {k['verdict']} | {d['ultimate']['name']} {now:.2f} | "
                           f"{k['ult'].name} {new:.2f} | " + (f"{k['asc_ult'].name} {asc:.2f}" if asc else "none") + " |")
    return out


# A hero's damage in one 12 s round (one ultimate), in multiples of a Rare's attack: its normal attacks
# (a Fighter's 12 a round, with crits), its ultimate's budget and its passive's (4.5 points = 1 BP a round),
# times its rarity's stats. The Rare is 1.00.
ROUND_ATTACKS = 12 * (1 + 0.15 * 0.5)  # 0.15 crit chance, crits deal 1.5x
POINTS_PER_BP = 4.5
ODDS = {"Rare": "80%", "Epic": "15%", "Legendary": "5%", "Mythic": "1 in 5,000", "Secret": "1 in 20,000",
        "Divine": "1 in 100,000"}


def damage_index(rarity, ascended=False):
    ult = (price.ASCENDED_BUDGET if ascended else price.BUDGET)[rarity]
    passive = (price.ASCENDED_PASSIVE if ascended else price.PASSIVE)[rarity]
    step = player_step(rarity) * (ASCENDED_STATS if ascended else 1)
    return step * (ROUND_ATTACKS + ult + passive / POINTS_PER_BP)


def ladder():
    base = damage_index("Rare")
    out = ["| Rarity | Summon odds | Stats | Ultimate (BP) | Passive (points) | Damage a round | Ascended: stats, "
           "ultimate, passive | Ascended damage a round |", "|---|---|---|---|---|---|---|---|"]
    for r in price.RARITIES:
        row = (f"| {r} | {ODDS[r]} | {player_step(r):.2f}x | {price.BUDGET[r]:g} | {price.PASSIVE[r]:g} | "
               f"{damage_index(r) / base:.2f} |")
        if r in price.ASCENDED_BUDGET:
            row += (f" {player_step(r) * ASCENDED_STATS:.2f}x, {price.ASCENDED_BUDGET[r]:g}, {price.ASCENDED_PASSIVE[r]:g} | "
                    f"{damage_index(r, True) / base:.2f} |")
        else:
            row += " doesn't ascend | |"
        out.append(row)
    return out


# ---------------------------------------------------------------------------------------------------
# What the kit lab (Server/Battle/KitLab.luau) checks heroes against, written as a Luau module so the
# lab and the plan can't drift apart.

LAB_DATA = os.path.join(price.ROOT, "src", "ServerScriptService", "Server", "Battle", "KitLabData.luau")


def luau(value, indent=1):
    """A Python value as a Luau literal (dicts with string keys, numbers, strings)."""
    if isinstance(value, dict):
        tabs = "\t" * indent
        lines = ["{"]
        for k, v in value.items():
            key = k if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", k) else f'["{k}"]'
            lines.append(f"{tabs}{key} = {luau(v, indent + 1)},")
        lines.append("\t" * (indent - 1) + "}")
        return "\n".join(lines)
    if isinstance(value, str):
        return f'"{value}"'
    if isinstance(value, float):
        return f"{round(value, 6):g}"
    return str(value)


def lab_data(heroes):
    base = damage_index("Rare")
    data = {
        "TEMPLATE": {cls: {"maxHp": t["hp"], "attack": t["atk"], "attackInterval": t["interval"],
                           "critChance": t["crit"], "range": t["range"]} for cls, t in TEMPLATE.items()},
        "STEP": {r: float(player_step(r)) for r in price.RARITIES},
        "TARGET": {r: damage_index(r) / base for r in price.RARITIES},
        "ASCENDED_STEP": {r: player_step(r) * ASCENDED_STATS for r in price.ASCENDED_BUDGET},
        "ASCENDED_TARGET": {r: damage_index(r, True) / base for r in price.ASCENDED_BUDGET},
        "PASSIVE": {r: float(price.PASSIVE[r]) for r in price.RARITIES},
        "SUPPORT_PASSIVE": price.SUPPORT_PASSIVE,
        "POINTS_PER_BP": POINTS_PER_BP,
        "ENEMY": {k: float(v) for k, v in price.ENEMY.items()},
        "TEAM": {k: float(v) for k, v in price.TEAM.items()},
        "SELF_SHARE": price.SELF_SHARE,
        "TEAM_ULT_HASTE": price.TEAM_ULT_HASTE,
        "TEAM_ULT_ENERGY": price.TEAM_ULT_ENERGY,
        "TAUNT": price.TAUNT,
        "UNDYING": price.UNDYING,
        "UNDYING_SELF": price.UNDYING_SELF,
        "SHIELD": price.SHIELD,
        "SHIELD_SELF": price.SHIELD_SELF,
        "HEAL": price.HEAL,
        "SELF_HEAL": price.SELF_HEAL,
        "BUILD": {hid: KITS[hid]["build"] for hid in sorted(heroes)},
    }
    notes = {
        "TEMPLATE": "Each class's Rare stats (KIT_PLAN.md, \"Base stats\"): the lab's stand-ins.",
        "STEP": "Each rarity's stat step.",
        "TARGET": "Each rarity's damage a round, a Rare's being 1 (KIT_PLAN.md, \"The power ladder\").",
        "ASCENDED_STEP": "Ascended stats and damage targets by original rarity, including the intermediate Legendary step.",
        "PASSIVE": "Each rarity's passive budget in points (a Support's is SUPPORT_PASSIVE times it); "
                   "POINTS_PER_BP points are worth 1 BP a round.",
        "ENEMY": "The price list (KIT_PLAN.md, \"How a kit is priced\"): an effect on one enemy for one "
                 "second at strength 1, in BP; on the team (TEAM) or the hero alone (SELF_SHARE of TEAM); "
                 "the other parts.",
        "BUILD": "Each hero's build.",
    }
    lines = ["--!strict",
             "-- Generated by `python tools/kits/kits.py stats` (and `doc`) from tools/kits/kits.py and price.py:",
             "-- don't edit. What the kit lab (KitLab) checks the heroes against.", "",
             "return {"]
    for k, v in data.items():
        if k in notes:
            words, line = notes[k].split(), "\t--"
            for w in words:
                if len(line) + 1 + len(w) > 100:
                    lines.append(line)
                    line = "\t--"
                line += " " + w
            lines.append(line)
        lines.append(f"\t{k} = {luau(v, 2)},")
    lines.append("}")
    return "\n".join(lines) + "\n"


def write_lab_data(heroes):
    open(LAB_DATA, "w", encoding="utf-8", newline="\n").write(lab_data(heroes))


def lab_data_current(heroes):
    return os.path.exists(LAB_DATA) and open(LAB_DATA, encoding="utf-8").read() == lab_data(heroes)


def write_doc(heroes):
    path = os.path.join(price.ROOT, "docs", "KIT_PLAN.md")
    text = open(path, encoding="utf-8").read()
    for tag, lines in (("LADDER", ladder()), ("KITS", doc(heroes)), ("SUMMARY", summary(heroes))):
        start, end = f"<!-- {tag} START -->", f"<!-- {tag} END -->"
        block = start + "\n\n" + "\n".join(lines).rstrip() + "\n\n" + end
        text = re.sub(re.escape(start) + r".*?" + re.escape(end), lambda _: block, text, flags=re.S)
    open(path, "w", encoding="utf-8", newline="\n").write(text)


if __name__ == "__main__":
    heroes = price.read_heroes()
    command = sys.argv[1] if len(sys.argv) > 1 else "check"
    if command == "stats":
        changed = write_stats(heroes)
        print(f"stats written: {len(changed)} heroes changed in HeroDefinitions.luau")
        heroes = price.read_heroes()
    if command in ("stats", "doc"):
        write_lab_data(heroes)
    if command == "doc":
        # The new heroes' kits are written out in docs/NEW_HEROES.md instead, Story Act 3's in
        # docs/ACT3_HEROES.md and the two new Secrets' in docs/NEW_SECRETS.md.
        batches = (kits_new_heroes_n2, kits_new_heroes_n3, kits_new_heroes_n4, kits_new_heroes_n5,
                   kits_new_heroes_n6, kits_new_heroes_n7, kits_act3_s4, kits_act3_s5, kits_new_secrets)
        new = kits_new_heroes.IDS.union(*(batch.HEROES for batch in batches))
        write_doc({hid: d for hid, d in heroes.items() if hid not in new})
    misses = check(heroes)
    if not lab_data_current(heroes):
        misses.append("KitLabData.luau isn't the plan's (python tools/kits/kits.py stats)")
    print(f"{len(KITS)} kits; {len(misses)} off their budget by more than 15%")
    for m in misses:
        print("  " + m)
