"""The new heroes' kits (docs/NEW_HEROES.md), batch by batch: the six of N1, approved by the owner on
2026-12-24."""

import price
from kitlib import A, H, P, U

# Their kits are written out in docs/NEW_HEROES.md, not in the generated part of KIT_PLAN.md.
IDS = {"AgentSister", "ArrowApprentice", "RedProtector", "Elektri", "AngryWoman", "QuantumLight"}
POINTS = 4.5  # passive points for 1 BP a round
WAVE = 1.5  # rounds a wave lasts, for once-a-wave effects
SPECIALS = 1.3  # enemy specials a round (their cooldowns average 9 to 10 s; a guess)
FINISHES = 0.8  # enemies one hero finishes a round (tools/gear/gear_plan.py, KILLS)
BLOCKED_HIT = price.SELF_HEAL["Tank"] * 0.05  # one enemy hit is about 5% of a front hero's max HP
FALL_SAVE = 1.6  # a once-a-wave save of the front hero from falling (gear_plan.py)

# ------------------------------------------------------------------------------------------- Rare

GADGETS = 12 / 5  # gadgets a round
H("AgentSister", "Standard", "New",
  "The other half of Agent Hero's family, so she mustn't fight like her: Agent Hero stuns and goes for the back "
  "with her batons. She's the one with a pistol, a sharp tongue and a vest full of pockets.",
  U("Bullets and Batons", "Empties her pistol along the line: six shots of 1x attack, front to back and again. Then "
    "she crosses her batons and the shock jumps through the line: 2x attack to every enemy in place.",
    shape="sweep", hits=6, power=1, extra=[(2 * 3, "the baton shock on every enemy in place")]),
  "New: the pistol's muzzle flash and bullet streaks run down the line, then the sheet's crossed batons burst in "
  "the big cyan blast.",
  P("So Many Pockets", "Every 5 s she pulls a gadget from her vest, in turn: a flashbang (Blinds her target 30% for "
    "2 s), then a shock disc (100% of her attack to it).",
    GADGETS * (price.enemy_effect("Blind", 1, 2, 0.3) + 1) / 2 * POINTS))
A("AgentSister", "New",
  "The ascended sheet has no pistol: her hands and batons are pure lightning. So she fights up close, and leaves "
  "a charge in everyone she touches.",
  U("Loose Ends", "Dashes through the line and back, her lightning batons cutting a giant X: 1.7x attack to every "
    "enemy in place each way. The charge stays in them for 6 s: each enemy that falls discharges into the others "
    "in place for 1.2x attack.",
    shape="passes", hits=2, power=1.7, extra=[(1.5 * 2 * 1.2, "about 1.5 enemies fall in 6 s and discharge into 2")]),
  "Two teal dashes cross into the sheet's giant lightning X; sparks crawl over the charged enemies, and each one "
  "that falls bursts into the branching bolts.",
  P("One More Pocket", "Each gadget comes with a stim shot: she heals 2.5% of her max HP.",
    GADGETS * price.SELF_HEAL["Other"] * 0.025 * POINTS))

TRICKS = 12 / 0.95 / 5  # trick arrows a round (a Gunner shoots every 0.95 s)
H("ArrowApprentice", "Gunner", "New",
  "Arrow Hero's student: the same trick arrows, but she never labelled hers. His 5th shot always explodes; hers is "
  "a surprise. Her sheet draws the three kinds: shock, bomb and triple.",
  U("Meet in the Middle", "A shock arrow hits the enemy at the back (3x attack, stunned for 1.5 s) and a bomb arrow "
    "the one in front (3x). Lightning and fire meet in between: 1x attack to every enemy in place.",
    shape="all", power=1, hold=1.5, hold_to="first", extra=[(3, "the shock arrow at the back"),
                                                         (3, "the bomb arrow in front")]),
  "New: the blue arrow and the orange one fly together and split; the two bursts run towards each other and end in "
  "the sheet's mixed fire-and-lightning blast.",
  P("Unlabelled Arrows", "Every 5th shot is a trick arrow, and she never knows which: shock (its target is stunned "
    "for 0.6 s), bomb (50% of her attack to every other enemy in place) or triple (two more arrows of 50% at it).",
    TRICKS * (price.enemy_effect("Stun", 1, 0.6) + 0.5 * 2 + 2 * 0.5) / 3 * POINTS))
A("ArrowApprentice", "New",
  "The ascended sheet has no trick arrows left: energy arrows rain from the sky, and then burst up out of the "
  "ground. So her arrows count twice.",
  U("Rain Check", "Fires eight arrows into the sky, which come down on random enemies for 1x attack each. They stay "
    "in the ground, and 2 s later they all go off: 2.2x attack to every enemy in place.",
    shape="random", hits=8, power=1, extra=[(2.2 * 3, "the arrows in the ground go off")]),
  "Purple arrows rain down in the sheet's falling volleys and stand in the ground, humming; then the fan of five "
  "bursts up in the wide purple eruption.",
  P("Show-Off", "Each trick arrow gives her 2 energy.", TRICKS * 2 * price.ENERGY * POINTS))

# ------------------------------------------------------------------------------------------- Epic

H("RedProtector", "Wall", "New",
  "Shield Hero's old rival, and a father before he's a soldier. Shield Hero charges and leads; he stands in the way.",
  U("Not on My Watch", "Leaps and slams his shield into the ground: 2.5x attack to the front enemies, and he Taunts "
    "for 3 s. The shield stays planted in front of the team and blocks the next 4 enemy hits on any hero.",
    shape="front", power=2.5, self=[("Taunt", 3, None)], extra=[(4 * BLOCKED_HIT, "4 enemy hits blocked")]),
  "New: he drops shield first into the sheet's gold and dust burst, the ground cracks, and the shield stands there; "
  "each block rings and flashes, and the 4th sends it back to his arm.",
  P("Father Figure", "He takes 20% of the damage the other heroes would take.", 15))
A("RedProtector", "New",
  "The ascended sheet sets the shield on fire: it falls out of the sky, craters the ground and bounces on. He "
  "throws it away and holds the enemies with his bare hands.",
  U("Red Comet", "Hurls his burning shield into the sky and Taunts for 3 s. It comes down on the enemy with the most "
    "HP for 6x attack and bounces through every other enemy in place for 2.5x; they all Burn (10% of attack a "
    "second, 5 s). It lands back on his arm, still glowing: a Shield of 12% of his max HP.",
    shape="single", power=6, splash=2.5, enemy=[("Burn", "hit", 5, 0.1)],
    self=[("Taunt", 3, None), ("Shield", None, 0.12)]),
  "The bare-handed pose from his sheet; the shield falls with its trail of fire into the biggest crater, then "
  "skips from enemy to enemy, each crater smaller, and back to him.",
  P("War Story", "At the start of each wave he starts telling one of his war stories: he Taunts for 3 s.",
    price.TAUNT * 3 / WAVE * POINTS))

H("Elektri", "Assassin", "New",
  "An assassin: she strikes whoever is looking the other way, and nobody is left to tell.",
  U("No Witnesses", "Throws her sai through the line: 1.5x attack to every enemy in place. Then she strikes the enemy "
    "with the least HP for 5.5x; if it falls she strikes the next one, up to 4 in all. The one that survives keeps "
    "her sai in it and Withers (15% of attack a second, 5 s).",
    shape="all", power=1.5, extra=[(5.5 * 0.95, "the first strike"), (5.5 * 0.75, "about 0.75 more strikes"),
                                   (0.15 * 5, "the Wither on the survivor")]),
  "New: the sai fly out in red arcs; she flickers from enemy to enemy, a red crescent on each, faster every time.",
  P("Unseen Blade", "She deals 18% more damage to enemies that are attacking another hero.", 18 * 0.85))
A("Elektri", "New",
  "The ascended sheet multiplies her sai: two, three, then four in a ring, opening like a flower. The base move "
  "hunts one enemy at a time; this one closes on them all.",
  U("Blade Lotus", "Six sai bloom around the enemies and stab in: 1.1x attack each, at random enemies. Then she cuts "
    "a giant X and rips them out: 1.2x attack to every enemy in place, plus 1.1x for each sai in it, and they Wither "
    "(8% of attack a second, 4 s).",
    shape="random", hits=6, power=1.1, extra=[(1.2 * 3, "the X"), (6 * 0.9 * 1.1, "each sai ripped out"),
                                              (0.08 * 4 * 3, "the Wither")]),
  "The sheet's rings of sai open over the line like petals and close one by one; the huge red X lands and all six "
  "fly back to her.",
  P("Red Mist", "When an enemy falls to her, she vanishes for 1 s: no enemy can attack her.",
    FINISHES * price.buff("Guard", 1, 1, "Other", True) * POINTS))

# ------------------------------------------------------------------------------------- Legendary

H("AngryWoman", "Standard", "New",
  "Angry Hero gets stronger the angrier he is. She's a lawyer who keeps her temper: her power is control, and she "
  "answers what the enemies do. Her double-fist slam is the gavel.",
  U("Order in the Court", "Slams both fists down like a gavel, twice: 2x attack to every enemy in place each time. "
    "Silence in the court: they're Sealed for 4 s (no specials), and she Taunts for 3 s.",
    shape="passes", hits=2, power=2, enemy=[("Seal", "hit", 4, None)], self=[("Taunt", 3, None)]),
  "New: two ground slams, the second with the sheet's big rock burst and cracks; the green ring rolls out and a "
  "seal mark closes over each enemy.",
  P("Objection!", "When an enemy uses its special, she objects: 120% of her attack, and it's Weakened 15% for 3 s. "
    "While she's above 50% HP she keeps her cool: she takes 5% less damage.",
    SPECIALS * (1.2 + price.enemy_effect("Weaken", 1, 3, 0.15)) * POINTS + 5 / 0.6 * 0.7))
A("AngryWoman", "New",
  "She's the one hero who knows she's in a game. She leaves the picture and comes back down into it; the ascended "
  "sheet has the eruption for it.",
  U("Fourth Wall", "Winks at you and jumps right out of the picture: no enemy can touch her for 1 s. She crashes back "
    "through it onto the enemy line: 3x attack to every enemy in place, stunned for 0.5 s. Then the ground erupts "
    "for 1.5x, and she Taunts for 4 s.",
    shape="all", power=3, hold=0.5, self=[("Taunt", 4, None)], extra=[(1.5 * 3, "the eruption")]),
  "She jumps past the top edge; a crack snaps across the picture where she left; she lands in the sheet's tall "
  "green eruption, rocks flying, and the rings roll out.",
  P("Billable Hours", "Each objection gives her 3 energy.", SPECIALS * 3 * price.ENERGY * POINTS))

# ---------------------------------------------------------------------------------------- Mythic

H("QuantumLight", "Standard", "New",
  "She can turn into any kind of light. The other Mythic Supports save the team (Jean Gravy, Sorcerer Hero); she "
  "makes one hero shine and the whole team fast.",
  U("Speed of Light", "Turns into pure light and crosses the battlefield: 1.2x attack to every enemy on the screen, "
    "Blinded 20% for 4 s. On the way back she passes through the team: every hero heals 10% of its max HP and "
    "attacks 25% faster (Haste) for 5 s.",
    shape="screen", power=1.2, enemy=[("Blind", "hit", 4, 0.2)], heal=0.1, team=[("Haste", 5, 0.25)]),
  "New: she bursts into the sheet's star, a beam of its long segments crosses the screen and turns; each hero "
  "flashes cyan as it goes through.",
  P("Entangled Light", "A thread of light links her to the hero with the most attack: while she stands, it deals 18% "
    "more damage, and when it uses its ultimate every hero heals 5% of its max HP. If it falls, the thread moves to "
    "the next one.",
    18 + price.HEAL * 0.05 * POINTS))
CLASS_LIGHT = (price.buff("Guard", 5, 0.3, "Tank", True) + price.buff("Might", 5, 0.3, "Other", True)
               + price.TEAM_ULT_HASTE * 0.3 * 5 * price.SELF_SHARE["Other"]["Haste"] + price.TEAM_ULT_ENERGY * 15)
A("QuantumLight", "New",
  "The ascended sheet splits her light: cyan and violet beams spreading and meeting. So every class gets the light "
  "it needs, which no other hero's ultimate does.",
  U("Full Spectrum", "She becomes a star over the battlefield and her light splits, a color for each class, for 5 s: "
    "Tanks take 30% less damage, Fighters deal 30% more, Range heroes attack 30% faster, and Supports get 15 energy "
    "at once. Then the star bursts: 2.4x attack to every enemy on the screen, Blinded 20% for 4 s.",
    shape="screen", power=2.4, enemy=[("Blind", "hit", 4, 0.2)],
    extra=[(CLASS_LIGHT, "each class's light (a team with one of each)")]),
  "Big: the screen goes dark and she rises as the sheet's huge star; four colored beams fan out to the heroes, then "
  "the violet and cyan lances meet on the enemy line and the whole screen flashes white.",
  P("Superposition", "Once a wave, when the linked hero would fall, it turns to light instead: it's left at 1 HP and "
    "can't drop below it (Undying) for 1.5 s.", FALL_SAVE * 0.7 * POINTS))
