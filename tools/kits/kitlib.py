"""What a kit is made of: the kit files (kits_*.py) fill KITS with H(...), and kits.py checks and writes them."""


class U:
    """An ultimate: its name, its rule in words, and its shape for price.price()."""

    def __init__(self, name, text, /, **spec):  # "/" lets a spec use the key "self"
        self.name, self.text, self.spec = name, text, spec


class P:
    """A passive (or the line ascension adds): name, rule in words, and its price in points."""

    def __init__(self, name, text, points):
        self.name, self.text, self.points = name, text, points


KITS = {}


def H(hero_id, build, verdict, why, ult, look, passive, asc_ult=None, asc_passive=None, attack=1):
    """One hero's kit. Secret and Divine heroes don't ascend, so they leave asc_ult and asc_passive out.
    attack: how many times its build's attack this one hero has."""
    if hero_id in KITS:
        raise ValueError(f"{hero_id} has two kits")
    KITS[hero_id] = {"build": build, "verdict": verdict, "why": why, "ult": ult, "look": look,
                     "passive": passive, "asc_ult": asc_ult, "asc_passive": asc_passive, "attack": attack}


def A(hero_id, kind, why, ult, look, line):
    """A hero's ascended kit from the 2026-12-15 design (docs/ASCENSION.md), which replaces the 2026-12-12
    plan's asc_ult and asc_passive. kind: "New" (a new move) or "Bigger" (the base move bigger, where
    nothing newer fits); why: what's new, or why the base move was kept; look: the scene, from the hero's
    ascended sheet; line: the one passive line ascension adds (a P priced in its own points: the base
    passive's points plus the line's make the ascended passive)."""
    if kind not in ("New", "Bigger"):
        raise ValueError(f"{hero_id}: kind {kind!r}")
    k = KITS[hero_id]
    if k.get("asc_kind"):
        raise ValueError(f"{hero_id} has two ascended kits")
    k.update(asc_ult=ult, asc_kind=kind, asc_why=why, asc_look=look, asc_line=line, asc_passive=None)
