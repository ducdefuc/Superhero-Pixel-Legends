# Boss fights: Dunphy the Duck, Grandganto, Apilfisk, Dwelleran, Hydra

Five bosses nobody can play (owner, 2026-12-30). Dunphy has 3 stages, the others 2. **Grandganto, Apilfisk, Dwelleran
and Hydra are the guilds' bosses, a week each in turn (`docs/GUILDS.md`, "The boss").** Dunphy is the secret boss that
can show up in Infinite (owner, 2026-12-30; "The secret boss" below). **They're neutral (owner, 2026-12-30): they have
no origin, so no hero is Strong or Weak against them and they aren't against any hero.** The stage designs, texts and
numbers are Claude's proposals, and so are the words on the screen (GOTCHA!, BLEEEH!, HEAD OFF!, ...).

- Texts and numbers: `src/ReplicatedStorage/Features/Bosses/BossFights.luau` (`plan(id, power?)` makes a fight).
- Rules in a battle: `src/ServerScriptService/Server/Battle/StagedBosses.luau`, on the raids' engine. Its header
  lists every cue the screen gets.
- On the screen: `src/StarterPlayer/StarterPlayerScripts/Client/Battle/Bosses/`. `BossFightScenes.luau` is what
  `BattleView` calls, `DunphyScenes`, `GrandgantoScenes`, `ApilfiskScenes`, `DwelleranScenes` and `HydraScenes`
  draw one boss each, and `FightKit.luau` has what they share. Their ultimates are entries in `OriginScenes.luau`,
  their sounds in `Features/Audio/HeroAudioMap.luau`.
- Checks: `tools/bosses/verify_boss_fights.luau` (rules), `tools/bosses/boss_fights_balance.luau` (difficulty),
  `tools/bosses/boss_fight_stage.luau` (plays a fight on the real battle screen, act by act and as slow as you
  like, or with everybody fighting on their own).

| Step | Status |
| --- | --- |
| Art cut, uploaded and wired | Done |
| Abilities, passives and stages on the server | Done, every rule check passes (2026-12-30) |
| Difficulty next to a Normal raid at 40,000 power | Measured, see below |
| Scenes, sounds and stage names on the screen | Done |
| Watched in a real fight | Done in Studio (2026-12-30): every scene of all five in slow motion, and each fight to its end at 2x or 3x with no errors. **Not checked: how the sounds sound, a phone's screen, and leaving and rejoining in the middle of a fight** |
| A mode | The four: guild bosses, done. Dunphy: the secret boss, done and tried in Studio (2026-12-30), see below |

## Worth knowing

- **Against a guild** they fight on both engines at once: a raid boss's kit (`battle.raid`) on a World Boss's shared HP
  (`battle.world`). Their second stage starts at 40 s instead of half HP, what goes by their HP goes by the team's own damage
  (`whole` in `StagedBosses`), their attack ramps instead of a Fury, and Hydra grows a Shield instead of healing. The texts
  of the four tell that fight. `BossFights.plan` still makes one with an HP bar of its own, for the checks.
- Neutral is `origin = nil`, in `BossFights.BOSSES` and `EnemyDefinitions`. `Origins.matchup` makes that Even both ways, and
  the panel at the top of the fight says NEUTRAL (`Origins.NEUTRAL` is its color).
- Masteros's Trophy Room collects origins, so a neutral boss doesn't go up on his wall and he adds no damage here.
- What stays on the screen (a stump, stolen souls, the shells, the dark) is built from the boss's state alone, so a
  rejoin should show it again.
- What an ultimate does to a boss (souls going back, a burned stump, a freed hero, a head cut off) shows when its hit lands,
  not when the server deals it: `BY_HIT` in `BossFightScenes.luau`.
- `FighterScene.reshape` squashes a fighter towards its feet now. Before, a squashed fighter went up to where its
  head was, because Roblox stops an AnchorPoint at 0 and 1. That fixed Round Table and Knuckle Sandwich too.
- In a fight of their own (`BossFights.plan`) that isn't the secret boss's, the screen shows the raids' LEAVE RAID and AUTO
  RAID buttons. Only the checks make one.

## The secret boss: Dunphy the Duck

The owner's words (2026-12-30): "I want him to be a random encounter secret boss", working like the one in a short video
of Anime Pixel Legends. From the video: 0.5% at the start of a wave, FIGHT or IGNORE, two settings, and a gear set of his
own that is the rarest in the game. From `docs/PLAN.md`: losing sends Infinite back to wave 1 (the best wave stays), and
MORE INFO stops the clock once. The owner's pieces: 3 Legendary, 2 Mythic, 2 Secret, 1 Divine. Everything marked (P) is
Claude's proposal.

**How it goes.** After a cleared Infinite wave he shows up with a chance of 0.5%. The battle stands still and a pop-up gives
the player 20 s (P): IGNORE (or the X, or no answer) and the run goes on, FIGHT! and the main team fights him. With a menu
open a small notice says he's waiting, for up to 60 s (P); the pop-up never opens over a menu. MORE INFO shows his kit, how to
beat him and his gear with its chances, and stops the clock once, for up to 90 s (P).

- **Win:** 500 gems and 3 medium scrolls (P; 2 large until 2027-01-01, `PLAN.md`, "XP scrolls cut"), one roll for his gear, and Infinite goes on at the wave it was at.
- **Loss, or LEAVE FIGHT:** Infinite starts at wave 1 again. The best wave stays. REVIVE is offered as in a raid.
- The result goes away by itself after 12 s (P), so an idle player's run goes on. Leaving the game in the middle of his fight
  keeps the wave.
- **SETTINGS:** AUTO FIGHT SECRET BOSS (his fight starts without asking) and IGNORE SECRET BOSS (he never shows up). Both are
  off at first, and turning one on turns the other off (P).
- He doesn't show up in the tutorial, in the TEST LAB, or while another player waits for this one (a raid party, a duel).

**His gear** (`docs/GEAR_PLAN.md`, "Secret boss · Dunphy the Duck"), one piece at most per win, the owner's example's chances:
Divine 0.001%, each Secret 0.005%, each Mythic 0.033%, each Legendary 9.97%. What multiplies a raid's drops multiplies his. With
a full bag the piece is kept and goes in when there's room.

**How strong he is** (owner, 2026-12-30: he grows with the player's power and you probably lose a lot without the right setup, a
healer; but past a certain point, a team full of Secrets say, it's basically a win every time). As strong as the team's power
makes him, `BossFights.SCALE.DunphyBoss`, 84 / 50. His attack stops growing at 80,000 power (`SecretBoss.STRONGEST`, P); his HP
goes on growing, so a strong team still sees all three parts. Wins out of 16 fights each, AUTO plays:

| Team | Power | Tank and healer | Healer, no tank | Tank, no healer | Neither |
| --- | --- | --- | --- | --- | --- |
| Rares, level 5 or 40 | 3,000 / 15,000 | 100% | 50% | 6% | 0% |
| Epics, level 50 | 22,000 | 100% | 100% | 68% | 56% |
| Legendaries, level 60 | 38,000 | 93% | 100% | 12% | 87% |
| Mythics, level 60 | 67,000 | 100% | 100% | 0% | 0% |
| Mythics, level 100 | 130,000 | 100% | 100% | 25% | 6% |
| Mythics with gear | 350,000 | 100% | 100% | 100% | 100% |
| Secrets, level 40, no gear | 70,000 | 87% | 75% | 56% | 56% |
| Secrets, level 60, no gear | 110,000 | 100% | 100% | 100% | 93% |
| Secrets, level 100, with or without gear | 220,000 and up | 100% | 100% | 100% | 100% |
| Divines, level 100, and maxed teams | 280,000 and up | 100% | 100% | 100% | 100% |

A healer has to heal at that level: DeceptiveGod and an unascended TyranHero are supports but don't heal enough, and with them a
Legendary team loses most fights. Deathpool heals himself, which is why Epics get by without a healer. Three heroes at level 5
without a healer never won.

| Where | What |
| --- | --- |
| `Features/SecretBoss/SecretBoss.luau` | Every number above, the drop roll |
| `Server/SecretBoss/SecretBossOffer.luau`, `SecretBossProgress.luau` | The clock; the pay, the drop, back to wave 1 |
| `BattleService.luau` (`rollSecret`, `startSecretBoss`, `secretOver`) | When he shows up, his fight |
| `Client/SecretBoss/` | The pop-up, MORE INFO, the result, RUN AWAY? |
| `tools/tests/SecretBoss_Test.luau`, `tools/gear/verify_secret_boss.luau`, `tools/bosses/secret_boss_balance.luau` | The rules, his gear, how strong he is |

**To see him:** admin mode, SECRET BOSS, then CLEAR WAVE. The remote's "RaidForce" with a piece's id makes the next win drop it.

**Played with these numbers (2026-12-30):** four Divine attackers without a healer or gear, 380,768 power: three wins out of
three with AUTO on (76 s each, cut-ins counted, nobody fell); two losses out of two when nobody pressed an ultimate and AUTO was
off. His pop-up and his clock also wait for the loading screen and the title screen now (`ClearScreen.starting`).

**Tried in Studio (2026-12-30):** every button, both clocks, a win with a full bag and with room, a win behind an open menu, a
loss, running away, a revive, AUTO FIGHT, the five ability scenes, and the smallest phone. Over 204 cleared waves he came by
himself once. **Not checked: how the sounds sound, rejoining in the middle of his fight, and IGNORE SECRET BOSS over many
waves.**

## Difficulty of a fight of their own (40,000 power, 12 fights each, AUTO plays)

Against a guild: `docs/GUILDS.md`, "Status", and `tools/guild/boss_balance.luau`. Dunphy: "The secret boss" above.

| Boss | Matched team: won, seconds, heroes fallen | Only Skill heroes: won, seconds, heroes fallen |
| --- | --- | --- |
| Grandganto | 100%, 40 s, 0 | 100%, 39 s, 0.4 |
| Apilfisk | 100%, 37 s, 0 | 100%, 32 s, 0 |
| Dwelleran | 100%, 34 s, 0 | 100%, 32 s, 0.2 |
| Hydra | 100%, 34 s, 0 | 100%, 34 s, 0 |
| *Raid: Deceptive God* | 100%, 32 s, 0 | 100%, 32 s, 0.5 |
| *Raid: Emperor God* | 100%, 36 s, 0.1 | 100%, 36 s, 1.2 |

Measured again when they became neutral. Hydra was Mutant before, which is Strong against Skill, and a team of only Skill
heroes lost to it every time.
