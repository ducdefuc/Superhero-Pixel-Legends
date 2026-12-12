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
    "Bleed": 1.0,
    "Poison": 15.0,
}
STRENGTH = {"ArmorBreak": 0.2, "Moonless": 0.2, "Weaken": 0.25, "Despair": 0.25, "Slow": 0.4, "Blind": 0.5,
            "Burn": 0.05, "Bleed": 0.08, "Poison": 0.01, "Flattened": 0.2, "TimeStop": 0.2,
            "Might": 0.25, "Guard": 0.3, "Haste": 0.3, "Reflect": 0.3, "Shield": 0.2, "Regen": 0.03}
SECONDS = {"Burn": 5, "Poison": 6, "Bleed": 4, "Freeze": 1.5, "Stun": 1, "Slow": 4, "Weaken": 5,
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


def buff(effect, seconds=None, strength=None, cls="Other", self_only=False):
    s = seconds if seconds is not None else SECONDS.get(effect, 0)
    if effect == "Taunt":
        return 0.4 * s
    if effect == "Undying":
        return (0.7 if self_only else 1.5) * s
    if effect == "Shield":
        st = strength if strength is not None else 0.2
        return 60.0 * st * (0.3 if self_only else 1)
    st = strength if strength is not None else STRENGTH.get(effect, 0)
    v = TEAM[effect] * st * s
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
    if shape == "none":
        return 0, 0.0
    raise ValueError(shape)


def price(u, cls="Other"):
    """u: shape, power, hits, splash, hold (seconds), hold_to ('hit'|'first'|'screen'),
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
        hn = {"first": 1, "screen": SCREEN}.get(u.get("hold_to", "hit"), n)
        parts.append(("hold", enemy_effect("Hold", hn, u["hold"])))
    for eff, to, sec, st in u.get("enemy", []):
        en = {"hit": n, "first": 1, "others": max(n - 1, 0), "screen": SCREEN}[to]
        parts.append((eff, enemy_effect(eff, en, sec, st, to == "first" or (to == "hit" and focus))))
    for eff, sec, st in u.get("team", []):
        parts.append(("team " + eff, buff(eff, sec, st)))
    for eff, sec, st in u.get("self", []):
        parts.append(("self " + eff, buff(eff, sec, st, cls, True)))
    if u.get("heal"):
        parts.append(("heal", 50.0 * u["heal"]))
    if u.get("shield"):
        parts.append(("shields", 60.0 * u["shield"]))
    if u.get("self_heal"):
        parts.append(("self heal", (25.0 if cls == "Tank" else 12.0) * u["self_heal"]))
    if u.get("energy"):
        parts.append(("energy", 0.15 * u["energy"] * 3))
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


SHAPE = {
    "Unibeam": "single", "FeralLunge": "single", "TitaniumHaymaker": "single", "AnnihilationRay": "single",
    "RageSmash": "front", "GrenadeBarrage": "front", "BoulderCrash": "front", "ShieldCharge": "front",
    "SeismicSlam": "front", "RootSnare": "front", "IronSphere": "front", "TendrilEruption": "screen",
    "TimeRift": "screen", "ChaosPortal": "screen", "ThunderStorm": "screen", "BladeField": "screen",
    "GemCataclysm": "all", "BoundingFury": "all", "ApeSpirit": "all", "BinaryBeam": "all",
    "EmeraldHex": "all", "OpticBlast": "all", "WingStorm": "all", "ShockChain": "all", "WebBarrage": "all",
    "MindLock": "all", "MachBlitz": "passes", "FullArsenal": "passes", "KatanaCyclone": "all",
    "KineticBurst": "all", "ArmShockwave": "single", "ExplosiveArrow": "single", "SpearStorm": "hits_single",
    "TwinBlasters": "hits_single", "UnseenFrenzy": "hits_single", "PulseBarrage": "hits_single",
    "Reaping": "hits_least", "CubeSurge": "hits_least", "Ricochet": "sweep", "TenRings": "sweep",
    "FireTornado": "sweep", "ThornLash": "back", "ArrowRain": "random", "DaggerVolley": "random",
    "PumpkinBombs": "random", "ThunderSquall": "random",
}
HOLDS = {"BoulderCrash", "ShieldCharge", "SeismicSlam", "RootSnare", "IronSphere", "TendrilEruption", "TimeRift",
         "ChaosPortal", "ShockChain", "WebBarrage", "MindLock", "ThornLash", "QuantumQuake", "WebTrap"}
SCREEN_HOLDS = {"QuantumQuake", "TimeRift", "ChaosPortal", "TendrilEruption", "WebTrap"}
TO = {"Hit": "hit", "FirstHit": "first", "OtherHits": "others", "Screen": "screen"}


def current_spec(defn):
    """The game's ultimate now, as a price() spec."""
    u, k = defn["ultimate"], defn["ultimate"]["kind"]
    spec = {"shape": SHAPE.get(k, "none"), "power": u.get("power", 0), "hits": u.get("hits", 1)}
    if k in ("ArmShockwave", "ExplosiveArrow"):
        spec["splash"] = u.get("splash", 0)
    if k in HOLDS and u.get("seconds"):
        if u.get("hold") == "TimeStop":
            spec.setdefault("enemy", []).append(("TimeStop", "screen", u["seconds"], None))
        else:
            spec["hold"] = u["seconds"]
            if k in SCREEN_HOLDS:
                spec["hold_to"] = "screen"
    if k in ("ShieldWall", "ReactorBarrier", "ElasticWall", "RadiantAegis"):
        spec.setdefault("team", []).append(("Guard", u.get("seconds", 5), 1 - u.get("damageTaken", 1)))
    if k in ("PulseOverdrive", "RadiantAegis"):
        spec.setdefault("team", []).append(("Might", u.get("seconds", 5), u.get("damageDealt", 1) - 1))
    if k == "FieldOrders":
        spec.setdefault("team", []).append(("Haste", u.get("seconds", 5), u.get("attackSpeed", 1) - 1))
    if k in ("FieldOrders", "KineticBurst"):
        spec["energy"] = u.get("energy", 0)
    if k in ("EmpathicBloom", "TimeLoop"):
        spec["heal"] = u.get("heal", 0)
    if k == "TimeLoop":
        spec.setdefault("extra", []).append((4.0, "revive"))
    if k == "ForceBubbles":
        spec["shield"] = u.get("absorb", 0)
    if k == "KatanaCyclone":
        spec["self_heal"] = u.get("heal", 0)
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
