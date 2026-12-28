"""The price list for hero kits (docs/KIT_PLAN.md, "How a kit is priced").

An ultimate is priced in budget points (BP): multiples of the caster's own attack dealt as damage, in a
standard fight of 3 enemies in place (3.3 counting the ones still walking in) against a team of 4 that
deals about 6.5x one hero's attack a second. Effects are priced by what they are worth in that fight:
an enemy held for a second is worth as much as the team dealing 33% more damage for a second, and so on.
The numbers are a model, good to about 20%; the TEST LAB sims tune them (KIT_PLAN.md, "Testing").

    python tools/kits/price.py                 prices every ultimate in the game now
"""

import json
import os
import re
import sys

TEAM_RATE = 6.5  # the team's damage a second, in multiples of one hero's attack
IN_PLACE = 3.0
SCREEN = 3.3

# One enemy for one second, per 1.0 strength (Hold has no strength).
ENEMY = {
    "Hold": 2.0,
    "ArmorBreak": 2.15,
    "Moonless": 2.25,
    "Weaken": 2.16,
    "Despair": 2.16,
    "Slow": 2.175,
    "Blind": 2.16,
    "Seal": 0.3,
    "Burn": 1.0,
    "Wither": 1.0,
    "Poison": 15.0,
}
STRENGTH = {"ArmorBreak": 0.2, "Moonless": 0.2, "Weaken": 0.25, "Despair": 0.25, "Slow": 0.4, "Blind": 0.5,
            "Burn": 0.05, "Wither": 0.08, "Poison": 0.01, "Flattened": 0.2, "TimeStop": 0.2,
            "Might": 0.25, "Guard": 0.3, "Haste": 0.3, "Reflect": 0.3, "Shield": 0.2, "Regen": 0.03}
SECONDS = {"Burn": 5, "Poison": 6, "Wither": 4, "Freeze": 1.5, "Stun": 1, "Slow": 4, "Weaken": 5,
           "ArmorBreak": 5, "Blind": 4, "Seal": 4, "Despair": 6, "Moonless": 6, "Flattened": 6,
           "TimeStop": 5, "Shield": 10, "Regen": 4, "Haste": 5, "Might": 5, "Guard": 5, "Taunt": 5,
           "Undying": 3, "Reflect": 5}
# Damage-taken debuffs are worth more on the one enemy the team is hitting.
FOCUS = 1.5
# The whole team for one second, per 1.0 strength.
TEAM = {"Might": 6.5, "Guard": 6.5, "Haste": 9.3, "Reflect": 2.0, "Regen": 50.0}
# A buff on the caster alone, as a share of the team price.
SELF_SHARE = {"Tank": {"Might": 0.15, "Guard": 0.45, "Haste": 0.15, "Reflect": 0.45, "Regen": 0.4},
              "Other": {"Might": 0.27, "Guard": 0.15, "Haste": 0.27, "Reflect": 0.15, "Regen": 0.2}}
# The other parts, a second (Taunt, Undying) or a share of max HP (a Shield and a heal on each hero; a
# heal on the hero alone), and energy a point to each of the 3 other heroes.
TAUNT = 0.4
UNDYING = 1.5
UNDYING_SELF = 0.7
SHIELD = 60.0
SHIELD_SELF = 0.3
HEAL = 50.0
SELF_HEAL = {"Tank": 25.0, "Other": 12.0}
ENERGY = 0.15
# KitLab team probes on AUTO. Ultimate gifts are limited by the shared cast
# gap. Keep separate prices for self buffs, conditional refunds, gear and pets.
TEAM_ULT_HASTE = 5.5
TEAM_ULT_ENERGY = 0.08

BUDGET = {"Rare": 12, "Epic": 14, "Legendary": 16.5, "Mythic": 21, "Secret": 24.5, "Divine": 28}
ASCENDED_BUDGET = {"Rare": 14, "Epic": 16.5, "Legendary": 18.5, "Mythic": 24.5}
PASSIVE = {"Rare": 12, "Epic": 15, "Legendary": 18, "Mythic": 24, "Secret": 28, "Divine": 32}
ASCENDED_PASSIVE = {"Rare": 15, "Epic": 18, "Legendary": 21, "Mythic": 28}
SUPPORT_PASSIVE = 1.25


def passive_budget(rarity, cls, ascended=False):
    base = (ASCENDED_PASSIVE if ascended else PASSIVE)[rarity]
    return base * (SUPPORT_PASSIVE if cls == "Support" else 1)


def enemy_effect(effect, enemies, seconds=None, strength=None, focus=False):
    s = seconds if seconds is not None else SECONDS.get(effect, 0)
    if effect in ("Stun", "Freeze", "Hold"):
        return ENEMY["Hold"] * enemies * s
    if effect == "TimeStop":
        st = strength if strength is not None else 0.2
        return (ENEMY["Hold"] + ENEMY["ArmorBreak"] * st * (FOCUS if focus else 1)) * enemies * s
    if effect == "Flattened":
        st = strength if strength is not None else 0.2
        return (ENEMY["ArmorBreak"] * st * (FOCUS if focus else 1) + ENEMY["Slow"] * st) * enemies * s
    if effect == "Seal":
        return ENEMY["Seal"] * enemies * s
    if effect == "Despair":
        # Weaken, and an enemy's special charges at half speed (KIT_PLAN.md, "Every status effect").
        st = strength if strength is not None else STRENGTH["Despair"]
        return (ENEMY["Despair"] * st + ENEMY["Seal"] / 2) * enemies * s
    st = strength if strength is not None else STRENGTH.get(effect, 0)
    v = ENEMY[effect] * st * enemies * s
    if focus and effect in ("ArmorBreak", "Moonless"):
        v *= FOCUS
    return v


def buff(effect, seconds=None, strength=None, cls="Other", self_only=False, *, team_ultimate=False):
    s = seconds if seconds is not None else SECONDS.get(effect, 0)
    if effect == "Taunt":
        return TAUNT * s
    if effect == "Undying":
        return (UNDYING_SELF if self_only else UNDYING) * s
    if effect == "Shield":
        st = strength if strength is not None else 0.2
        return SHIELD * st * (SHIELD_SELF if self_only else 1)
    st = strength if strength is not None else STRENGTH.get(effect, 0)
    rate = TEAM_ULT_HASTE if team_ultimate and effect == "Haste" else TEAM[effect]
    v = rate * st * s
    if self_only:
        v *= SELF_SHARE["Tank" if cls == "Tank" else "Other"][effect]
    return v


def targets(shape, hits=1):
    """How many enemies one use reaches, and how many times power it deals in all."""
    if shape in ("single", "back"):
        return 1, 1.0
    if shape in ("front", "all"):
        return IN_PLACE, IN_PLACE
    if shape == "screen":
        return SCREEN, SCREEN
    if shape == "hits_single":
        return 1, float(hits)
    if shape == "hits_least":
        return min(hits, 3), hits * 0.95
    if shape == "random":
        return min(hits, 3), hits * 0.9
    if shape == "sweep":
        return min(hits, 3), float(hits)
    if shape == "passes":
        return IN_PLACE, IN_PLACE * hits
    if shape == "ends":
        return min(hits, 2), float(hits)
    if shape == "none":
        return 0, 0.0
    raise ValueError(shape)


def price(u, cls="Other"):
    """u: shape, power, hits, splash, hold (seconds), hold_to ('hit'|'first'|'others'|'screen'),
    enemy [(effect, to, seconds, strength)] with to = hit|first|others|screen,
    team [(effect, seconds, strength)], self [(effect, seconds, strength)],
    heal, shield, self_heal (shares of max HP), energy (to each other hero), extra [(bp, note)].
    Returns (total, [(part, bp)])."""
    parts = []
    shape = u.get("shape", "none")
    n, mult = targets(shape, u.get("hits", 1))
    focus = shape in ("single", "hits_single")
    if u.get("splash") is not None:
        dmg = u.get("power", 0) + u["splash"] * (IN_PLACE - 1)
        n = IN_PLACE
    else:
        dmg = u.get("power", 0) * mult
    if dmg:
        parts.append(("damage", dmg))
    if u.get("hold"):
        hn = {"first": 1, "others": max(n - 1, 0), "screen": SCREEN}.get(u.get("hold_to", "hit"), n)
        parts.append(("hold", enemy_effect("Hold", hn, u["hold"])))
    for eff, to, sec, st in u.get("enemy", []):
        en = {"hit": n, "first": 1, "others": max(n - 1, 0), "screen": SCREEN}[to]
        parts.append((eff, enemy_effect(eff, en, sec, st, to == "first" or (to == "hit" and focus))))
    for eff, sec, st in u.get("team", []):
        parts.append(("team " + eff, buff(eff, sec, st, team_ultimate=True)))
    for eff, sec, st in u.get("self", []):
        parts.append(("self " + eff, buff(eff, sec, st, cls, True)))
    if u.get("heal"):
        parts.append(("heal", HEAL * u["heal"]))
    if u.get("shield"):
        parts.append(("shields", SHIELD * u["shield"]))
    if u.get("self_heal"):
        parts.append(("self heal", SELF_HEAL["Tank" if cls == "Tank" else "Other"] * u["self_heal"]))
    if u.get("energy"):
        parts.append(("energy", TEAM_ULT_ENERGY * u["energy"] * 3))
    for bp, note in u.get("extra", []):
        parts.append((note, bp))
    return sum(p for _, p in parts), parts


# ---------------------------------------------------------------------------------------------------
# Reading the game's HeroDefinitions.luau (a plain Luau table) and pricing the ultimates in it now.

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DEFINITIONS = os.path.join(ROOT, "src", "ReplicatedStorage", "Features", "Heroes", "HeroDefinitions.luau")


def read_heroes(path=DEFINITIONS):
    src = open(path, encoding="utf-8").read()
    start = src.index("local HeroDefinitions: { [string]: HeroDefinition } = {")
    body = re.sub(r"--[^\n]*", "", src[src.index("= {", start) + 2:])
    tok_re = re.compile(r'\s*(?:(\d+\.?\d*)|("(?:[^"\\]|\\.)*")|([A-Za-z_][A-Za-z_0-9.]*)|(.))')
    toks, pos = [], 0
    while pos < len(body):
        m = tok_re.match(body, pos)
        if not m or m.end() == pos:
            break
        pos = m.end()
        if m.group(1):
            toks.append(("num", float(m.group(1))))
        elif m.group(2):
            toks.append(("str", m.group(2)[1:-1]))
        elif m.group(3):
            toks.append(("id", m.group(3)))
        elif m.group(4) and not m.group(4).isspace():
            toks.append(("p", m.group(4)))
    i = 0

    def value():
        nonlocal i
        t = toks[i]
        if t == ("p", "{"):
            return table()
        if t == ("p", "-"):
            i += 1
            return -value()
        i += 1
        if t[0] in ("num", "str"):
            return t[1]
        if t[1] in ("true", "false"):
            return t[1] == "true"
        if i < len(toks) and toks[i] == ("p", "("):
            depth = 0
            while True:
                tt = toks[i]
                i += 1
                depth += tt == ("p", "(")
                depth -= tt == ("p", ")")
                if depth == 0:
                    break
            return t[1]
        return t[1]

    def table():
        nonlocal i
        i += 1
        d, arr = {}, []
        while toks[i] != ("p", "}"):
            if toks[i][0] == "id" and toks[i + 1] == ("p", "="):
                k = toks[i][1]
                i += 2
                d[k] = value()
            else:
                arr.append(value())
            if toks[i] in (("p", ","), ("p", ";")):
                i += 1
        i += 1
        return arr if arr and not d else d

    return table()


# The game's ultimate shapes (HeroDefinitions.UltimateShape) as the price list's.
SHAPE = {"None": "none", "One": "single", "Front": "front", "InPlace": "all", "Screen": "screen",
         "Focus": "hits_single", "Weakest": "hits_least", "Random": "random", "Sweep": "sweep",
         "Passes": "passes", "Ends": "ends", "FirstTwo": "ends"}
# Return: every enemy the returning glaive hits (Corve Glavius); Finisher: the one enemy a finisher hits.
TO = {"Hit": "hit", "FirstHit": "first", "OtherHits": "others", "Screen": "screen", "Return": "hit", "Finisher": "first"}


def current_spec(defn):
    """The game's ultimate now, as a price() spec."""
    u = defn["ultimate"]
    shape = u["shape"]
    spec = {"shape": SHAPE[shape], "power": u.get("power", 0), "hits": u.get("hits", 1)}
    if shape == "One" and u.get("pick") == "Back":
        spec["shape"] = "back"
    if u.get("splash") is not None:
        spec["splash"] = u["splash"]
    # A hit below a share of HP deals more (Cowseye's Bullseye, double below 30%): the plan's worth.
    if u.get("lowHp"):
        spec.setdefault("extra", []).append((1.6, "double below 30% HP"))
    # A random suit on each hit (Gamble's Royal Flush): the plan's worth a card (hearts 0.5, diamonds
    # 0.9675, clubs 0.25, spades 1.8 at its numbers), times the cards.
    if u.get("suits"):
        cards = u.get("hits", 1)
        spec.setdefault("extra", []).append((cards * (0.5 + 0.9675 + 0.25 + 1.8) / 4, "a random suit on each card"))
    # More passes over the whole screen (Athena's volleys, Onslay's waves): each one more is the screen's
    # damage again.
    if shape == "Screen" and u.get("hits", 1) > 1:
        more = int(u["hits"]) - 1
        spec.setdefault("extra", []).append((more * spec["power"] * SCREEN, f"{more} more passes over the screen"))

    # Chaos Hex uses the plan's 7.3 BP for a four-second curse on every enemy on screen.
    if u.get("curse") and u["curse"]["pool"] == "CURSES":
        n, _ = targets(spec["shape"], spec["hits"])
        bp = 7.3 * (u["curse"]["seconds"] / 4) * (n / SCREEN)
        spec.setdefault("extra", []).append((bp, "a random curse on each"))
    # One more hit on the back enemy (Jugg Titan's charge): its damage on one enemy.
    if u.get("backHit"):
        spec.setdefault("extra", []).append((u["backHit"], f"{u['backHit']:g}x more to the back enemy"))
    if u.get("hold") and u.get("seconds"):
        to = "screen" if shape == "Screen" else "hit"
        if u.get("holdTo") in ("FirstHit", "OtherHits"):
            to = TO[u["holdTo"]]
        if u["hold"] == "TimeStop":
            spec.setdefault("enemy", []).append(("TimeStop", to, u["seconds"], None))
        else:
            spec["hold"] = u["seconds"]
            spec["hold_to"] = to
    if u.get("damageTaken") is not None:
        spec.setdefault("team", []).append(("Guard", u.get("seconds", 5), 1 - u["damageTaken"]))
    if u.get("damageDealt") is not None:
        spec.setdefault("team", []).append(("Might", u.get("seconds", 5), u["damageDealt"] - 1))
    if u.get("attackSpeed") is not None:
        spec.setdefault("team", []).append(("Haste", u.get("seconds", 5), u["attackSpeed"] - 1))
    if u.get("energy") is not None:
        spec["energy"] = u["energy"]
    if u.get("cleanse"):
        spec.setdefault("extra", []).append((2, "team cleanse"))
    if u.get("heal") is not None:
        spec["heal"] = u["heal"]
    if u.get("rewind"):
        spec.setdefault("extra", []).extend([(12.5, "HP rewind"), (4.8, "recent revives")])
    if u.get("reviveFirst"):
        spec.setdefault("extra", []).append((10 * u["reviveFirst"], "one revive"))
    if u.get("absorb") is not None:
        spec["shield"] = u["absorb"]
    if u.get("selfHeal") is not None:
        spec["self_heal"] = u["selfHeal"]
    # The hero's own stat buffs (selfBuffs), priced as the status effect worth the same on him: a
    # dodge as a Guard 1.5 times as strong (a point is 0.4% dodge against 0.6% defense), a crit
    # chance as a Might of half its size (a crit deals about 1.5x).
    for b in u.get("selfBuffs", []):
        stat, value, secs = b["stat"], b["value"], b["seconds"]
        row = {"dodge": ("Guard", secs, 1.5 * value), "damageTaken": ("Guard", secs, -value),
               "damage": ("Might", secs, value), "attackSpeed": ("Haste", secs, value),
               "critChance": ("Might", secs, 0.5 * value)}[stat]
        spec.setdefault("self", []).append(row)
    # A giant form (Gravelman's Sand Giant): each attack in its seconds also hits the other enemies in
    # place, its attacks' worth again on each (the attacks it makes in that time, at its interval).
    if u.get("giant"):
        attacks = u["giant"] / defn["stats"]["attackInterval"]
        spec.setdefault("extra", []).append((attacks * (IN_PLACE - 1), f"{u['giant']:g} s of attacks on every enemy"))
    for st in u.get("statuses", []):
        row = (st["effect"], st.get("seconds"), st.get("strength"))
        if st["to"] == "Self":
            spec.setdefault("self", []).append(row)
        elif st["to"] == "Team":
            spec.setdefault("team", []).append(row)
        else:
            spec.setdefault("enemy", []).append((st["effect"], TO[st["to"]], st.get("seconds"), st.get("strength")))
    return spec


RARITIES = ["Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine"]
CLASSES = ["Tank", "Fighter", "Range", "Support"]

if __name__ == "__main__":
    heroes = read_heroes(sys.argv[1] if len(sys.argv) > 1 else DEFINITIONS)
    for r in RARITIES:
        for cls in CLASSES:
            for hid, d in sorted(heroes.items()):
                if d["rarity"] != r or d["role"] != cls:
                    continue
                total, parts = price(current_spec(d), cls)
                detail = ", ".join(f"{n} {v:.1f}" for n, v in parts)
                print(f"{r[:3]} {cls[:4]} {hid:18} {d['ultimate']['name'][:20]:20} "
                      f"{total:5.1f}/{BUDGET[r]:4} = {total / BUDGET[r]:4.2f}  [{detail}]")
