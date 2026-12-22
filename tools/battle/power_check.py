"""Checks PowerConfig.luau (what the power number counts besides stats) against the budgets the kits, gear
and pets are designed to: tools/kits/price.py, tools/gear/gear_plan.py and tools/pets/pet_plan.py.

    python tools/battle/power_check.py
"""

import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
for part in ("kits", "gear", "pets"):
    sys.path.insert(0, os.path.join(ROOT, "tools", part))
import gear_plan  # noqa: E402
import pet_plan  # noqa: E402
import price  # noqa: E402

ROUND = 12  # seconds


def read():
    path = os.path.join(ROOT, "src", "ReplicatedStorage", "Features", "Heroes", "PowerConfig.luau")
    text = open(path, encoding="utf-8").read()
    tables = {name: {k: float(v) for k, v in re.findall(r"(\w+) = ([0-9.]+)", body)}
              for name, body in re.findall(r"\n\t([A-Z_]+) = \{([^}]*)\}", text)}
    numbers = {name: float(value) for name, value in re.findall(r"\n\t([A-Z_]+) = ([0-9.]+),", text)}
    return tables | numbers


def planned():
    skill = {r: pet_plan.skill_budget(r, ROUND) for r in pet_plan.RARITIES}
    return {
        "ROUND_HITS": 12 * (1 + 0.15 * 0.5),
        "POINTS_PER_HIT": gear_plan.POINTS_PER_BP,
        "ULTIMATE": price.BUDGET,
        "ASCENDED_ULTIMATE": price.ASCENDED_BUDGET,
        "PASSIVE": price.PASSIVE,
        "ASCENDED_PASSIVE": price.ASCENDED_PASSIVE,
        "SUPPORT_PASSIVE": price.SUPPORT_PASSIVE,
        "GEAR_PASSIVE": {r: p * gear_plan.PASSIVE_SHARE for r, p in gear_plan.RARITY_POINTS.items()},
        "GEAR_ABILITY": gear_plan.ABILITY_BP,
        "PET_SKILL": skill,
        "PET_SHARED_BY": pet_plan.HEROES,
    }


def same(a, b):
    if isinstance(a, dict) and isinstance(b, dict):
        return a.keys() == b.keys() and all(abs(a[k] - b[k]) < 1e-6 for k in a)
    return not isinstance(a, dict) and not isinstance(b, dict) and abs(a - b) < 1e-6


def main():
    game, plan = read(), planned()
    problems = [f"{name}: {game.get(name)} in PowerConfig, {value} in the plans"
                for name, value in plan.items() if name not in game or not same(game[name], value)]
    problems += [f"{name}: not checked" for name in game if name not in plan]
    print("\n".join(problems) or f"OK: PowerConfig's {len(plan)} numbers match the plans")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
