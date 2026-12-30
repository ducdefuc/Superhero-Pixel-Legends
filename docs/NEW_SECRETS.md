# Two new Secrets: Dark Bolt and Masteros

The owner named them, their rarity and their origins (2026-12-30), and changed the origins the same day: Dark Bolt is
Cosmic, Masteros Science. The kits are Claude's proposals. The five bosses
that came with them are in `docs/BOSS_FIGHTS.md`.

- Kits and numbers: `tools/kits/kits_new_secrets.py` (`doc` prints the kits below; in brackets: points used, of the
  budget). `kits.py` takes their stats from it.
- In the game: `Features/Heroes/HeroDefinitions.luau`; scenes `OneWord.luau`, `UntilSomethingBreaks.luau` and
  `TrophyRoom.luau` in `Client/Battle/`.
- Skins: Silent Seraph (Dark Bolt) and Trophy King (Masteros), +25%, in `Features/Skins/SkinDefinitions.luau`.
- Checks: `tools/kits/verify_new_secrets.luau`, on a Studio playtest's server.

| Step | Status |
| --- | --- |
| Art, kits, scenes, sounds and skins | Done |
| Rule checks | Done, all pass (2026-12-30) |
| Watched in a battle | One Word, Until Something Breaks and a trophy going up, in Studio (2026-12-30), no errors. Not checked: the skins in a battle, how the sounds sound |
| Recruiting | **Masteros only comes from the HERO PASS** (owner, 2026-12-30; `docs/HERO_PASS.md`), so seven Secrets share the banners' chance. Whoever bought it has him in their recruits too, as the eighth, so that he can reach +5. **Dark Bolt only comes from guilds** (owner, 2026-12-30): tier 30 of the guild pass, or 0.05% in a Silent King's Bag (`docs/GUILDS.md`) |
| Selling or giving the skins | Silent Seraph is tier 30 of the guild pass's ELITE row, in season 1. Trophy King is tier 30 of the HERO PASS |

## The kits

### Dark Bolt (`DarkBolt`): Secret Range, Cosmic

He has said one word since the war. It was "no", and there used to be a mountain there.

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
