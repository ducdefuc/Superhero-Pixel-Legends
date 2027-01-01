# New Secrets: Dark Bolt, Masteros and Happy Homan

The owner named them, their rarity and their origins (2026-12-30), and changed the origins the same day: Dark Bolt is
Cosmic, Masteros Science. The kits are Claude's proposals. The five bosses
that came with them are in `docs/BOSS_FIGHTS.md`.

**Happy Homan** (`HappyHogan`, 2026-12-31) is the New Year event's own hero, with a Secret's strength but LIMITED on every screen
(`docs/NEW_YEAR_EVENT.md`). The owner gave him his name, Support and Skill, and changed his ultimate the same day: only thrown
burgers ("skip the big last burger"), and in his New Year skin fireworks and crackers ("Not the giant clock"). The rest is
Claude's proposal.

- Kits and numbers: `tools/kits/kits_new_secrets.py` (`doc` prints the kits below; in brackets: points used, of the
  budget). `kits.py` takes their stats from it.
- In the game: `Features/Heroes/HeroDefinitions.luau`; scenes `OneWord.luau`, `UntilSomethingBreaks.luau`,
  `TrophyRoom.luau`, `LunchIsOnMe.luau` and `NobodySkipsLunch.luau` in `Client/Battle/`.
- Skins: Silent Seraph (Dark Bolt), Trophy King (Masteros) and Happy New Homan (Happy Homan), +25%, in
  `Features/Skins/SkinDefinitions.luau`.
- Happy Homan's box and his firecrackers are drawn by `tools/skins/make_happy_hogan_pieces.py`.
- Checks: `tools/kits/verify_new_secrets.luau`, on a Studio playtest's server.

| Step | Status |
| --- | --- |
| Art, kits, scenes, sounds and skins | Done |
| Rule checks | Done, all pass (2026-12-30; with Happy Homan 2026-12-31) |
| Watched in a battle | One Word, Until Something Breaks and a trophy going up, in Studio (2026-12-30), no errors. Not checked: those two's skins in a battle, how the sounds sound. Happy Homan: both looks' ultimates filmed in the TEST LAB (2026-12-31), no errors; not watched on their own: Head of Security's bouncer, and how his sounds sound |
| Recruiting | **Masteros only comes from the HERO PASS** (owner, 2026-12-30; `docs/HERO_PASS.md`), so seven Secrets share the banners' chance. Whoever bought it has him in their recruits too, as the eighth, so that he can reach +5. **Dark Bolt only comes from guilds** (owner, 2026-12-30): tier 30 of the guild pass, or 0.05% in a Silent King's Bag (`docs/GUILDS.md`). **Happy Homan only comes from the New Year event:** his bundle, or 1 in 2,000,000 fireworks (`docs/NEW_YEAR_EVENT.md`). **Once a player owns one of the three, he's in their recruits too** (owner, 2027-01-01; `SummonOdds.openedFor`), sharing the Secrets' chance like the others. Owning is having him on the roster: a sealed copy counts once it's used. It's a hidden change: no text, screen or update log announces it. The odds page lists him for that player, because it always shows the odds the roll uses |
| Selling or giving the skins | Silent Seraph is tier 30 of the guild pass's ELITE row, in season 1. Trophy King is tier 30 of the HERO PASS. Happy New Homan is sold in the New Year event |

## The kits

### Dark Bolt (`DarkBolt`): Secret Range, Cosmic

He has said one word since the war. It was "no", and there used to be a mountain there.

His attack is 115 since 2026-12-31 (owner: "raise dark bolt slightly"), from 110: new, he had up to 3.2% less power than a maxed
Hellene or Mad Robot, against the rule `tools/kits/verify_rarity.luau` checks. 114 is the least that passes.

- **Ultimate: One Word** (24.6 of 24.5). Says one word: 2.7x attack to every enemy on the screen. It comes back as an
  echo every 2 s, three times, each half as strong as the one before. If another hero uses its ultimate while it's
  still in the air, the next echo is as loud as the word was.
  - *Look:* Big: everything goes quiet first: the sound rings on his suit close and the field goes dark. Then he opens
    his mouth. The sheet's biggest wave stands as high as the sky, three more behind it, and rolls over the whole
    line. The echoes come back from the edge of the screen, smaller and fainter, or as big as the word if a friend
    sang along.
- **Passive: Not a Word** (28.2 of 28). Every second he keeps quiet makes his next One Word 1% stronger, up to 40%.
  And every 45 s, from the start of the battle, the next enemy special (a boss's ultimate, if there's a boss) stops in
  its throat and doesn't happen.

### Masteros (`Masteros`): Secret Tank, Science

Old age hasn't made him weaker. It has made him less patient.

- **Ultimate: Until Something Breaks** (23.0 of 24.5). Slams both fists into the ground until something breaks: up to
  5 times, 1.15x attack to every enemy in place each time. He stops as soon as an enemy falls, and every slam he
  didn't need gives him 12 energy back. He Taunts for 4 s and takes 40% less damage for 4 s (Guard).
  - *Look:* Big: every slam opens the ground wider than the one before: a small green flame, cracked rocks, bursts to
    both sides, a pillar, and with the fifth the sheet's giant eruption, higher than the heroes and as wide as the
    line. When something falls he stops with his fists in the air.
- **Passive: Trophy Room** (27.8 of 28). The first enemy of each origin to fall goes up on his wall, for the whole
  battle (a boss does when it has lost a quarter of its HP). Against an origin on the wall every hero deals 10% more
  damage, and it has no upper hand over anybody: its hits are never Strong, and nobody's hits on it are Weak. (An enemy
  with no origin, like the five neutral bosses, doesn't go up.)

### Happy Homan (`HappyHogan`): LIMITED Support, Skill (a Secret's strength)

Head of security, retired boxer, and the only one on the team who remembers that everybody has to eat.

- **Ultimate: Lunch Is on Me** (24.1 of 24.5). Throws burgers, 4 times, at every enemy in place at once: 0.55x attack
  each time. Every hero gets one too: it heals 12% of max HP and gives 20% Might for 5 s. A box of 5 more stays with
  the team, in the next waves too. Every 1.5 s a hero below 80% HP eats one and heals 8% of max HP. If nobody is, he
  throws it at a random enemy for 1x attack.
  - *Look:* Big: a cardboard box as high as his chest slams down in front of him, and a burger flies out to every
    hero. Then he throws, arm up and over, four times in a second and a half, a burger at every enemy each time, and
    lettuce comes down after the last. (No giant one: owner, 2026-12-31.) The box stays, and gets emptier with every
    burger. In his New Year skin he throws fireworks and strings of firecrackers in turn.
- **Passive: Nobody Skips Lunch** (34.5 of 35). Every 5 s the hero with the least HP gets a burger (the one with the
  most attack, if nobody is hurt): it heals 5% of max HP and gives 20% Might for 3 s. Head of Security: the first time
  each wave a hero drops below 35% HP, that hero gets a Shield of 15% of its max HP and the enemy at the front is
  Stunned for 1 s.
