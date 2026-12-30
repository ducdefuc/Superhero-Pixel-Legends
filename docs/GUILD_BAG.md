# Guild pass swap, the Dark Bolt bag and the guild ladder's prizes

The owner's request of 2026-12-30, **built the same day**. How it works now is in `docs/GUILDS.md` ("THE GUILD RACE", "The bag",
"The guild pass", "Opening the season"), and the seven pieces are in `docs/GEAR_PLAN.md` ("Guilds"). This page keeps the request, what
Claude proposed, and what still waits for the owner.

## What the owner asked for

> guild pass hero, and skin switch around. so free tier gets the hero itself.
> Make the jump between 29 and 30 huge (so its not easy to get the secret hero)
> The hero to put: dark bolt.
> We also need a guild themed bags, the theme is black bolt.
> the boss fights should also be guild accumulations and guilds vs guilds

"Black bolt" is the game's hero Dark Bolt, id `DarkBolt`.

The bag's odds, exactly as given (they add up to 100 with ore as the rest):

| Reward | Odds |
| --- | --- |
| Dark Bolt | 0.05% |
| Secret item | 0.3% |
| Mythic weapon | 3% |
| Mythic armor | 3% |
| Mythic accessory | 3% |
| Mythic token | 8% |
| Legendary weapon | 10% |
| Legendary armor | 10% |
| Legendary accessory | 10% |
| 100 emblem tokens | 20% |
| 2,000 ore | 32.65% (the rest) |

What the owner answered when asked:

- **Guild vs guild:** one ladder with prizes. Every guild races on the same weekly boss and the best places get bags.
- **Items:** 7 new ones: 1 Secret, 3 Mythic and 3 Legendary (weapon, armor, accessory of each). Claude designs names,
  stats and passives. **ElevenLabs draws them.**
- **Where bags come from:** the pass, some milestones, the guild shop (limited amounts) and the global ladder's rewards.
- **Dark Bolt:** only from guilds. He leaves the recruit pools.

## Claude's proposals, built and waiting for the owner's OK

- ELITE's tier 30 is Dark Bolt's own skin, Silent Seraph (`DarkBoltSecret`).
- Tier 29 to 30 costs **2,500 VALOR** instead of 100 (`LAST_VALOR`): a member who does everything gets there around day 26.
- The names THE SILENT KING (season 1) and Silent King's Bag, and the seven pieces: names, stats, passives, abilities.
- How many bags: 10 in the pass's free row; 1, 2, 3 and 5 at guild levels 5, 10, 20 and 30 (level 25 gives 5 Mythic tokens
  now); 1 for every 5th level the boss loses, instead of a Lucky Recruit; 150 tokens in the shop, 3 a week.
- No bags in ELITE's row and none for Robux.
- The ladder pays **by the week**, by the guild's total damage: 5, 3, 2 and 1 bags for the places up to 1, 3, 10 and 25, with
  tokens. Each member needs 3 fights that week. It replaced the season's ladder by boss level.
- The achievement for owning every hero counts only the heroes that can be recruited, so it doesn't ask for Dark Bolt.

## Status

| Part | State |
| --- | --- |
| Pass swap and tier 30's price | done |
| Dark Bolt out of recruiting | done |
| The bag, its odds and its screen | done |
| The 7 items | done: drawn, in the game, checked by `tools/gear/verify_silent_king.luau`, and a scene for each of the four abilities |
| Bags in the pass, milestones, crates and shop | done |
| Ladder prizes | done: THE GUILD RACE |
| Tests, Studio, docs | done; what wasn't tested is in `GUILDS.md`, "Status" |

## Still waiting for the owner

- Whether the guild boss's level goes on when a new boss arrives on Monday (it does now).
- Whether Masteros gets a trophy from a boss without an origin (he gets none now).
