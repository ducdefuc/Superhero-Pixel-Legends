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


def H(hero_id, build, verdict, why, ult, look, passive, asc_ult=None, asc_passive=None):
    """One hero's kit. Secret and Divine heroes don't ascend, so they leave asc_ult and asc_passive out."""
    if hero_id in KITS:
        raise ValueError(f"{hero_id} has two kits")
    KITS[hero_id] = {"build": build, "verdict": verdict, "why": why, "ult": ult, "look": look,
                     "passive": passive, "asc_ult": asc_ult, "asc_passive": asc_passive}
