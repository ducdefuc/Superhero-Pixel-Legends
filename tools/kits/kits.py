"""Every hero's planned kit (docs/KIT_PLAN.md): base stats, ultimate, passive and their ascended
versions, each priced against its rarity's budget (price.py).

    python tools/kits/kits.py check     every kit's price against its budget, and the misses
    python tools/kits/kits.py doc       rewrites the generated part of docs/KIT_PLAN.md

The kits themselves are in kits_rare_epic.py, kits_legendary_mythic.py and kits_secret_divine.py.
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


def stats(cls, rarity, build):
    t, b, step = TEMPLATE[cls], BUILDS[build], LADDER[rarity]
    return {
        "hp": round(t["hp"] * step * b.get("hp", 1) / 10) * 10,
        "atk": round(t["atk"] * step * b.get("atk", 1)),
        "interval": b.get("interval", t["interval"]),
        "crit": b.get("crit", t["crit"]),
        "range": b.get("range", t["range"]),
    }


from kitlib import KITS  # noqa: E402
import kits_rare_epic  # noqa: E402,F401
import kits_legendary_mythic  # noqa: E402,F401
import kits_secret_divine  # noqa: E402,F401

# ---------------------------------------------------------------------------------------------------

EFFECT_NAMES = {"ArmorBreak": "Armor break", "TimeStop": "Time stop"}


def now_text(defn):
    u = defn["ultimate"]
    bits = []
    if u.get("power"):
        bits.append(f"{u['power']:g}x" + (f" x{u['hits']:g} hits" if u.get("hits") else ""))
    for key, label in (("seconds", " s"), ("reach", " reach"), ("heal", " heal"), ("energy", " energy"),
                       ("splash", "x splash"), ("absorb", " absorb")):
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
            rows.append(("ascended passive", k["asc_passive"].points, price.passive_budget(r, cls, True)))
        for what, got, budget in rows:
            if abs(got / budget - 1) > 0.15:
                misses.append(f"{hid} {what}: {got:.1f} of {budget:g} ({got / budget:.2f})")
    for hid in KITS:
        if hid not in heroes:
            misses.append(f"{hid}: kit for a hero not in the game")
    return misses


def hero_block(hid, d):
    k, r, cls = KITS[hid], d["rarity"], d["role"]
    s = stats(cls, r, k["build"])
    now_total = price.price(price.current_spec(d), cls)[0]
    ult_total = price.price(k["ult"].spec, cls)[0]
    lines = [
        f"#### {d['name']} (`{hid}`): {r} {cls}, {d['origin']}",
        "",
        f"- **Verdict: {k['verdict']}.** {k['why']}",
        f"- **Now:** {now_text(d)}, worth {ratio_text(now_total, price.BUDGET[r])}.",
        f"- **Stats** ({k['build']}: {BUILD_TEXT[k['build']]}): {s['hp']} HP, {s['atk']} attack, "
        f"an attack every {s['interval']:g} s, {round(s['crit'] * 100)}% crit, range {s['range']} "
        f"(now {round(d['stats']['maxHp'])} HP, {round(d['stats']['attack'])} attack, "
        f"every {d['stats']['attackInterval']:g} s).",
        f"- **Ultimate: {k['ult'].name}** ({ratio_text(ult_total, price.BUDGET[r])}). {k['ult'].text}",
        f"- **Look:** {k['look']}",
        f"- **Passive: {k['passive'].name}** ({ratio_text(k['passive'].points, price.passive_budget(r, cls))}). "
        f"{k['passive'].text}",
    ]
    if r in price.ASCENDED_BUDGET:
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
    step = LADDER[rarity] * (ASCENDED_STATS if ascended else 1)
    return step * (ROUND_ATTACKS + ult + passive / POINTS_PER_BP)


def ladder():
    base = damage_index("Rare")
    out = ["| Rarity | Summon odds | Stats | Ultimate (BP) | Passive (points) | Damage a round | Ascended: stats, "
           "ultimate, passive | Ascended damage a round |", "|---|---|---|---|---|---|---|---|"]
    for r in price.RARITIES:
        row = (f"| {r} | {ODDS[r]} | {LADDER[r]:.2f}x | {price.BUDGET[r]:g} | {price.PASSIVE[r]:g} | "
               f"{damage_index(r) / base:.2f} |")
        if r in price.ASCENDED_BUDGET:
            row += (f" {LADDER[r] * ASCENDED_STATS:.2f}x, {price.ASCENDED_BUDGET[r]:g}, {price.ASCENDED_PASSIVE[r]:g} | "
                    f"{damage_index(r, True) / base:.2f} |")
        else:
            row += " doesn't ascend | |"
        out.append(row)
    return out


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
    if len(sys.argv) > 1 and sys.argv[1] == "doc":
        write_doc(heroes)
    misses = check(heroes)
    print(f"{len(KITS)} kits; {len(misses)} off their budget by more than 15%")
    for m in misses:
        print("  " + m)
