"""The Secret and Divine heroes' kits (docs/KIT_PLAN.md). See kits.py. These heroes don't ascend."""

from kitlib import H, P, U

# ----------------------------------------------------------------------------------------- Secret

H("Crisis", "Standard", "New",
  "New hero (stand-in: Hold the Line). Apocalypse (Crisis): only the strong survive, so he's the Tank who keeps "
  "the team standing when it's losing.",
  U("Survival of the Fittest", "Shakes the ground under every enemy on the screen: 3x attack, each held for 1 s. "
    "Every hero takes 30% less damage (Guard) for 5 s.",
    shape="screen", power=3, hold=1, hold_to="screen", team=[("Guard", 5, 0.3)]),
  "Big (Secret): his sheet's pieces. The sky darkens to a dusty red as he raises his arms; the ground splits "
  "across the whole screen, glowing cracks run under every enemy and the slabs heave and drop (each a hit), while "
  "a gold guard shimmers over the heroes.",
  P("The Strong Survive", "+10% max HP. Every hero below 50% HP takes 15% less damage. Once a battle, when he would "
    "fall, he's restored to 50% HP instead.", 30))

H("GodKiller", "Assassin", "Keep",
  "Necrosword Reaping (four shadow swords, each on the enemy with the least HP, and no healing for them) is Gorr "
  "(God Killer), it's on budget (0.95), and it suits a hunter of gods.",
  U("Necrosword Reaping", "Four shadow swords of 4x attack drop, each on the enemy with the least HP at that "
    "moment, and every enemy hit is Moonless for 6 s (20% more damage taken, no healing).",
    shape="hits_least", hits=4, power=4, enemy=[("Moonless", "hit", None, None)]),
  "Big (Secret): the redrawn sheet's Necrosword. The screen dims to black and violet, a rift tears open across the "
  "sky, and four giant shadow swords (about 3.5 of his heights) plunge out of it onto their targets.",
  P("Butcher of Gods", "He deals 40% more damage to Elites and Bosses, and has +5% crit chance. When an enemy he hit "
    "falls, a shadow strikes the enemy with the least HP for 100% of his attack.", 26.75))

H("Saber", "Duelist", "New",
  "New hero (stand-in: Finishing Blow). Blade (Saber): a sword, and the only hero whose ultimate can crit.",
  U("Daywalker Cross", "Two sword cuts in a cross through every enemy in place, 3.5x attack each, and they Bleed "
    "(15% of attack a second, 4 s). He heals 15% of his max HP.",
    shape="passes", hits=2, power=3.5, enemy=[("Bleed", "hit", 4, 0.15)], self_heal=0.15),
  "Big (Secret): his sheet's sword. The screen flashes dark red; two blood-red slashes as wide as the screen cut "
  "the battlefield in an X, glow for a beat, and the enemies bleed.",
  P("Daywalker", "His ultimate can crit, his crits deal 25% more, and he heals 15% of the damage he deals.", 28.5))

H("ProfessorMagnet", "Caster", "Retune",
  "The iron sphere crushing the front enemies is Magneto (Professor Magnet), but it was 0.86 of a Secret's "
  "budget; it breaks their armor now.",
  U("Iron Sphere", "Crushes the front enemies in a sphere of scrap metal: 4.2x attack, held for 1.5 s, and Armor "
    "broken 20% for 5 s.",
    shape="front", power=4.2, hold=1.5, enemy=[("ArmorBreak", "hit", 5, 0.2)]),
  "Kept as it is (the owner's review, 2026-12-13: good already, so no Big set piece): Iron Sphere's scrap sphere over the front enemies.",
  P("Master of Magnetism", "Ranged enemies deal 15% less damage to every hero. Every 4th attack sends metal shards "
    "through every enemy in place for 35%.", 32.1),
  # Owner, 2026-12-22: a new Secret Range beats a maxed Mythic Sniper (Hellene, Mad Robot) in the same gear.
  attack=1.12)

H("RedWitch", "Standard", "Retune",
  "Chaos Portal (the whole screen held 2 s) is Scarlet Witch (Red Witch) and near budget, but a long hold on every "
  "enemy is what bosses now shrug off. A shorter hold, and the chaos curses them.",
  U("Chaos Hex", "Chaos magic erupts under every enemy on the screen: 3.5x attack, each held for 1 s, and each gets a "
    "random curse for 4 s (Weaken, Slow, Armor break, Blind or Seal).",
    shape="screen", power=3.5, hold=1, hold_to="screen", extra=[(7.3, "a random curse on each")]),
  "Big (Secret): kept, the Chaos Portal filling the sky (3.8 of her heights) with its red veil over the screen, "
  "and the redrawn sheet's red chaos magic erupting under every enemy.",
  P("Chaos Magic", "Each attack has a 25% chance to hex its target with a random curse for 3 s (as Chaos Hex). Enemies with 2 or "
    "more debuffs take 12% more damage from every hero.", 29.6),
  attack=1.08)

H("InvisibleHero", "Standard", "Retune",
  "Force Bubbles (a 25% shield on each hero) is Invisible Woman (Invisible Hero), but 0.61 of a Secret's budget. "
  "Stronger fields, and she turns the enemies' sight against them.",
  U("Force Fields", "Every hero gets a force field: a Shield of 30% of its max HP. She turns invisible light on the "
    "enemies: every enemy on the screen is Blinded 25% for 4 s.",
    shield=0.3, enemy=[("Blind", "screen", 4, 0.25)]),
  "Big (Secret): the redrawn sheet's force bubbles. A shimmering dome spans the whole heroes' side, the screen "
  "ripples with bent light, and a flare of it sweeps across the enemies' side (the Blind).",
  P("Unseen", "At the start of each wave every hero gets a force field: a Shield of 14% of its max HP. Her Shields "
    "are 10% stronger. While another hero is standing, enemies can't target her.", 38))

H("Oracle", "Standard", "Keep",
  "Radiant Aegis (the team deals 40% more and takes 30% less for 6 s) is exactly a Secret support's ultimate, and "
  "on budget.",
  U("Radiant Aegis", "Every hero deals 40% more damage (Might) and takes 30% less (Guard) for 6 s.",
    team=[("Guard", 6, 0.3), ("Might", 6, 0.4)]),
  "Big (Secret): the redrawn sheet's radiant light. A column of light breaks through the sky over the heroes, a "
  "huge halo opens behind them, and golden light washes across the screen.",
  P("Foresight", "When any hero uses its ultimate, it deals 10% more damage (Might) for 4 s. Every hero's ultimate "
    "deals 6% more.", 36.6))

# ----------------------------------------------------------------------------------------- Divine

H("GauntletTitan", "Standard", "Retune",
  "Gem Cataclysm fits Thanos (Gauntlet Titan) but was 0.78 of a Divine's budget, and he's a Tank now: the snap "
  "reaches the whole screen, and the gauntlet's light guards the team.",
  U("Snap", "Snaps his fingers: half the enemies on the screen (rounded up, the ones with the most HP first) lose "
    "half their HP; an Elite loses a quarter and a Boss a tenth. A World Boss, whose HP every server shares, takes "
    "7x attack instead. Every hero takes 30% less damage (Guard) for 5 s.",
    team=[("Guard", 5, 0.3)],
    extra=[(15, "half the enemies lose half their HP (a guess: two enemies of 15x attack)")]),
  "Big (Divine): the redrawn sheet's gauntlet. He raises it and the six gems flare; the screen freezes for a beat, "
  "and at the snap a gold and purple wave of gem light washes across the screen; half the enemies flake half "
  "away as it passes.",
  P("Infinity Stones", "At the start of each wave one stone glows, in turn, and its effect lasts the wave: Power "
    "(every hero deals 9% more damage), Space (every hero takes 9% less damage), Reality (every enemy is Blinded "
    "15%), Soul (every hero regenerates 0.5% of its max HP a second), Time (every hero attacks 9% faster), Mind "
    "(every hero charges energy 12% faster).", 31.6))

H("Athena", "Standard", "New",
  "New hero (stand-in: Finishing Blow). A goddess of war and wisdom: golden swords, and a team that fights better "
  "beside her.",
  U("Sword Sun", "Three volleys of golden swords rain on every enemy on the screen, 2.5x attack each volley; every "
    "hero deals 20% more damage (Might) for 5 s.",
    shape="screen", power=2.5, team=[("Might", 5, 0.2)], extra=[(2 * 2.5 * 3.3, "two more volleys")]),
  "Big (Divine): golden swords from her sheet. A golden sun ringed with swords rises over the battlefield and "
  "empties in three volleys over every enemy, the screen glowing gold.",
  P("Aegis of Wisdom", "Every hero takes 2.5% less damage, and when another hero uses its ultimate, a golden sword "
    "strikes the enemy at the back for 110% of her attack.", 31.5))

H("AzureMarvel", "Brawler", "New",
  "New hero (stand-in: Finishing Blow). A cosmic powerhouse: one huge antimatter burst, photon orbs, and what "
  "they leave standing, they wipe out.",
  U("Antimatter Burst", "An antimatter burst through every enemy in place: 7x attack, Armor break 20% for 5 s.",
    shape="all", power=7, enemy=[("ArmorBreak", "hit", 5, 0.2)]),
  "Big (Divine): a blue antimatter burst from the sheet's pose. An antimatter star swells over the battlefield "
  "until it fills the sky, then collapses and bursts through every enemy in a blue-white flash.",
  P("Photon Orbs", "Every 2 s a photon orb flies at a random enemy for 80% of attack. Annihilate: an enemy he or "
    "his orbs hit below 12% of its HP is wiped out (not a Boss).", 34.6))

H("InfinityMadRobot", "Standard", "New",
  "New hero (stand-in: Finishing Blow). Ultron with the stones (Infinity Mad Robot): every stone's power at once.",
  U("Infinity Annihilation", "Six gem beams of 3x attack at random enemies, then a spear thrust of 6x at the front "
    "one; a random stone adds its effect (as Infinity Stones), and he deals 20% more damage (Might) for 6 s.",
    shape="random", hits=6, power=3, self=[("Might", 6, 0.2)],
    extra=[(6, "spear thrust"), (3, "a random stone's effect")]),
  "Big (Divine): his sheet's gem wheel and spear. The gem wheel grows behind him until it fills the sky, six "
  "beams in the gems' colors fire from it across the screen, then the spear thrust cuts the line in a flash.",
  P("Gem Wheel", "His attacks turn the gem wheel, one gem each, in turn: Power (50% more damage), Space (40% of his "
    "attack to every other enemy in place), Reality (Blind 15% for 2 s), Soul (he heals 3% of his max HP), Time "
    "(Slow 15% for 2 s), Mind (5 energy).", 33.4))

H("SymbioteFather", "Brawler", "New",
  "New hero (stand-in: Finishing Blow). Knull (Symbiote Father): the god of the symbiotes, and every fall feeds "
  "the hive.",
  U("King in Black", "Darkness swallows every enemy on the screen: 5x attack, they're Blinded 35% for 5 s, and "
    "they Bleed (8% of attack a second, 4 s).",
    shape="screen", power=5, enemy=[("Blind", "hit", 5, 0.35), ("Bleed", "hit", None, None)]),
  "Big (Divine): his sheet's black symbiote tendrils. Darkness creeps in from the edges and swallows the whole "
  "screen; giant tendrils rise out of it over every enemy, only their outlines and his eyes showing, before it "
  "lifts.",
  P("Hive Mind", "Each enemy that falls gives every hero 3% more damage until the battle ends (up to 15% more).",
    35))

H("DrDemice", "Caster", "Retune",
  "Emerald Hex (4x to every enemy in place, Weaken) is Doctor Doom (Dr Demice), but 0.72 of a Divine's budget. "
  "It reaches the whole screen now and stops their specials.",
  U("Doom's Judgement", "Emerald sorcery strikes every enemy on the screen: 5x attack, Weaken 30% for 5 s, and "
    "Sealed for 4 s (no specials).",
    shape="screen", power=5, enemy=[("Weaken", "hit", 5, 0.3), ("Seal", "hit", 4, None)]),
  "Kept as it is (the owner's review, 2026-12-13: good already, so no Big rework): Emerald Hex's rune circle in the sky, the giant "
  "meteor and the ground eruption.",
  P("Sorcery and Science", "Debuffs can't touch him. His attacks alternate between sorcery (Weaken the target 15% "
    "for 2 s) and science (50% more damage). +3% crit chance.", 32.75))

H("Onslay", "Sniper", "New",
  "New hero (stand-in: Barrage). Onslaught (Onslay): psionic waves that crush the enemies' will.",
  U("Psionic Cataclysm", "Three psionic waves sweep the whole screen, 2.2x attack each, and every enemy Despairs "
    "20% for 5 s.",
    shape="screen", power=2.2, enemy=[("Despair", "hit", 5, 0.2)], extra=[(2 * 2.2 * 3.3, "two more waves")]),
  "Big (Divine) (the owner's review, 2026-12-13: needs a look of its own): his sheet's psionic waves. The sky turns red and violet and the screen ripples; three psionic "
  "waves, each as tall as the screen, sweep across the whole battlefield.",
  P("Psionic Dread", "While he stands, an enemy in Despair can't charge its special at all (Despair alone halves "
    "it), and his ultimate deals 8% more.", 28.3))
