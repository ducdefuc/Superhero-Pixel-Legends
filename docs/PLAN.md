# Superhero Pixel Legends: execution plan

The plan for building Superhero Pixel Legends, based on the Anime Pixel Legends concept trailer
(the 26-second video from 2026-12-08). The trailer is a concept only, so every system here is built
from scratch in this repo.

**Who it's for:** a private birthday present, played mostly by one player on their own. It isn't
published publicly. (It was planned with nothing to sell; on 2026-12-16 the owner asked for a Robux
shop with Infinity Gems, see `docs/MONETIZATION.md`.) The birthday is more
than two months after 2026-12-08. The hero art comes from the owner, who has the rights to it.

## The game

A 2D pixel-art auto battler. The player builds a team of four superheroes, who fight waves of
villains on a side-view battle screen. Heroes attack on their own; the player taps a hero's card to
fire their ultimate when it's charged. Clearing waves gives gems, XP and hero XP scrolls. Gems buy
summons, which give new heroes or duplicates that make a hero stronger. Every 10 waves a villain
boss shows up. The goal is to beat your best wave, collect every hero and build the strongest team.

## Rules for the whole project

1. **The game stays private.** It uses hero art the owner provides and has the rights to, and it
   isn't made public. Heroes are named after their sheet files (`angry_hero.png` is Angry Hero).
2. **The server decides every outcome.** Battles, damage, rewards, summons and currencies are
   worked out on the server. The client only shows what happened and sends requests ("cast this
   ultimate", "summon x10"), which the server checks.
3. **Pixel art stays crisp and consistent.** Every battle image is redrawn onto one shared 1920×1080
   pixel grid (a hero is 180 grid pixels tall), so a pixel is the same size on every hero and effect
   (see `tools/sprites/README.md`). Images use `ResampleMode = Pixelated` on screens at least 1080
   tall, so pixels never blur; smaller screens have to shrink them and smooth them instead.
4. **Phone first.** Many Roblox players are on phones. Every screen is checked on a phone-sized
   landscape view in Studio before a step counts as done.

## What carries over from the trailer

| Trailer system | Superhero version | When |
|---|---|---|
| Wave battles, 4-hero team, best wave, boss every few waves | Same, against villain henchmen and villain bosses | First release |
| Ultimates with a full-width cut-in banner | Same, styled as a comic panel (halftone background, "KA-POW" style text) | First release |
| Summon: standard banner, x1/x10, odds page, pity, reveal animation | Same | First release |
| Rarities: Rare 3★, Epic 4★, Legendary 5★, Mythic 6★ (rainbow) | Same, plus Secret 7★ and Divine (7 galaxy stars) above Mythic (owner, 2026-12-10; see "Rarities") | First release |
| Duplicates: +1 grade (+5% HP/ATK) up to +5, then sell for 20 gems | Same up to +5 (since 2026-12-22 +3% for a Legendary and +2% for a Mythic or rarer); then a few gems back by rarity, 5 to 20 (owner, 2026-12-29), and a Mythic a mythic token too (10 craft any Mythic; owner, 2026-12-16) | First release |
| Hero levels from XP scrolls, team power, player level | Same | First release |
| 1x/2x/3x battle speed | Same, free | First release |
| Raid bosses: solo or party, Normal/Nightmare, gear drops, medals | Same, with party play from the start (see "Game modes") | Update 1 |
| Boss rush: 10 bosses in a row, gem pile, give up | Same (see "Game modes") | Update 2 |
| Not in the trailer | **World boss**, from the owner's list (see "Game modes") | Update 3 |
| Pets from eggs with team buffs ("King's Pride: +14.5% ATK") | **Sidekicks**: robot drones, hero pets, mini-mechs, with team buffs | Update 4 |
| Limited banners with timers, featured hero, paid gems, Robux shop | Limited banners themed as "crisis events"; no paid gems or Robux shop (the game is private) | Update 5 |
| Secret bosses with a break bar ("hit hard or stun it") | Same, as villain masterminds | Update 6 |
| Guilds, crests, awakening (+1 star), VIP, rewards, shop | Same | Later updates |

Numbers in this table come from the trailer's screens; they're starting values to tune in playtests.

**Added in this plan (not in the trailer), change any of them:** checkpoints every 10 waves so a loss
doesn't send you back to wave 1, the comic-panel style for ultimates, a free first summon and guided
first battle, 12 heroes for the first release, and developer tools. Story mode, the DPS dummy and
the World boss came later from the owner (see "Game modes").

## First release: what's in it

**In:**

- Endless wave mode with a 4-hero team, a villain boss every 10 waves, and the player's best wave saved.
- Ultimates: energy fills while a hero fights; tap the card at the bottom to fire it.
- Battle speed 1x, 2x, 3x.
- Standard summon banner: x1 (100 gems), x10 (1,000 gems), x50 (5,000 gems; 2026-12-13), odds page listing every hero, pity counter,
  reveal animation with a skip option.
- 12 or more heroes across the six rarities, each with a role and an ultimate (6 have art so far).
- Heroes menu: see owned heroes, pick the team of four, level heroes with XP scrolls, see grade (+1 to +5).
- Currencies: gems (earned in game only), XP scrolls (small, medium, large).
- Player level and XP bar (later used to unlock modes).
- Saved progress.
- Story mode: chapters of stages, each chapter a place in the city with its own background,
  villains and a boss at the end (this replaces the earlier plan of two districts). See "Game modes".
- The DPS dummy: a practice fight that measures the team's damage. See "Game modes".
- New players recruit ten heroes, choose four, defeat Dr Demise and equip a vest. Clearing
  Infinite Wave 5 pays 5,000 gems once (see "First-time tutorial").
- Developer tools: give gems, jump to a wave, reset data (Studio and developers only).

**Not in (later updates):** raids (with parties), boss rush, the World boss, sidekicks, limited
banners, secret bosses, guilds, crests, awakening, gear, VIP, daily rewards, codes. "The owner's
prototype" below says how each of these works there, and proposes moving some into this release.

**Never in:** ~~anything bought with Robux (the game is private)~~. Reversed by the owner on
2026-12-16: the Robux shop and Infinity Gems are in `docs/MONETIZATION.md`.

## Game modes

On 2026-12-09 the owner sent a screen recording of another pixel auto battler's mode menu, and a list
of modes to add: Story mode, Boss raids, Boss rush, World boss and a DPS dummy. The recording shows how
such modes usually work. Ours are built from scratch with our own heroes, villains, places and names.
Numbers below are starting values to tune in playtests, and the ones marked as proposals are mine.

**Owner's choices (2026-12-09):**
- Story mode and the DPS dummy go in the first release. Story mode replaces the earlier plan of two
  districts.
- Boss raids, Boss rush and World boss come right after the first release.
- Raids have party play from the start.
- The villain sheets in `src/assets/Bosses` are a mix: some are enemy bosses for these modes and some
  are playable heroes. Ask which, one sheet at a time, when each is added.

The Play menu lists the modes: a "Continue story" shortcut at the top, then Endless (today's wave
mode), Story, Raids, Boss rush, World boss and the DPS dummy. Modes that aren't built yet show as
"coming soon". The battle itself is the same server simulation (`BattleSim`) in every mode. Each mode
only changes which enemies come, when the fight ends and what it rewards.

### Story mode (first release)

- **Chapters:** each is a place in the city with its own background and villains. The New York
  background is the first.
- **Stages:** each chapter is a row of stages (the recording has 5 per chapter): normal stages,
  tougher "elite" stages, and a boss stage at the end. A stage is a fixed list of a few waves instead
  of the endless formula.
- **Unlocking:** clearing a stage unlocks the next one, and a chapter's boss stage unlocks the next
  chapter. "Continue story" jumps to the next stage not yet cleared.
- **Before a fight:** each stage shows the recommended team power next to yours, the enemies in it
  with any special trait (for example "heals a little every second" or "takes less damage"), and the
  rewards.
- **Rewards:** first-clear rewards (gems, XP scrolls), and a smaller chance of drops when a stage is
  replayed.
- **Stars:** up to 3 per stage. Proposal: 1 for clearing it, 1 if no hero falls, 1 for clearing it
  within a time limit. Star totals per chapter can give extra rewards.
- **Hard mode:** proposal: each chapter gets a Hard version with stronger enemies and better rewards,
  unlocked by clearing its Normal version. It could come after the first release if time is short.
- **Saved:** cleared stages, stars per stage, the chapters unlocked.
- **Built:** all of Acts 1 and 2, ten chapters each, with three difficulties: see "Story mode: Chapter 1", "Story
  mode: chapters 2 to 9", "Story mode: Act 2" and "Ten chapters an act" under the build order.

### DPS dummy (first release)

- A practice fight against a training dummy that doesn't die or hit back, for a fixed time
  (proposal: 30 seconds), with ultimates firing as normal.
- At the end it shows the team's total damage and damage per second, with each hero's share, so
  teams and ultimates can be compared.
- No rewards. Proposal: it keeps the best result.

### Boss raids (right after the first release)

Planned in full on 2026-12-15 in `docs/RAIDS.md`, which replaces this sketch (a party there makes
one team of four heroes between its members, not a team of four each).

- **Choosing a raid:** pick a raid boss, then a difficulty, from Normal up to the hardest. Each
  difficulty shows the boss's level, the recommended power, and the rewards: gems, XP scrolls, the
  odds of each gear rarity and the medals it always gives.
- **Play solo, create a party or find a party:** party members each bring their own team of four into
  one fight against the boss. The battle already keeps a list of participants for this (see
  "Battle"). Co-op battles have to be built first.
- **Auto raid:** an option to repeat a raid.
- **Gear:** raids drop gear, so the gear system has to be designed first (open question).

### Boss rush (right after the first release)

- 10 bosses in a row with one team. Each boss has its own trait and special move.
- **Rules that make it harder as it goes:**
  - A boss gets stronger at half HP.
  - It goes into a fury if the fight drags on.
  - Surviving heroes get part of their HP back between bosses.
- Gems pile up as you go, and you can give up to keep what you have. The best run is saved, and
  there's a bonus reward once per hour. (The one-time first full clear reward is gone: owner,
  2026-12-23.)
- **Built (2026-12-13) as Celestial Rush:** `src/ReplicatedStorage/Features/BossRush` (the ten
  Celestials, the rules' numbers, the drops), the run in `BattleSim`/`BattleService`, the pay in
  `Server/BossRush/BossRushProgress`, the menu in `Client/BossRush/BossRushMenu` (PLAY > BOSS RUSH),
  and its CELESTIAL CRAFTING window in `Client/BossRush/CelestialCrafting`.
  Owner's second pass (2026-12-13): recommended power 350,000 to 450,000 (1,000,000 to 1,500,000 since
  2026-12-22, `CONTENT_REBALANCE.md`); four pieces per boss
  (three Secret, one Divine) that a win only rarely drops; each win adds gems, ore and emblem
  tokens to the run's pile. Cashing out pays only the pile. Defeat pays nothing and allows a
  fresh attempt. Only cashing out or clearing spends the day. A full clear awards gear and a
  CELESTIAL SEED, and seeds craft a boss's Divine (`docs/GEAR_PLAN.md`, "Boss Rush"). The run is
  fought on the owner's Celestial arena (`src/assets/Boss_Rush/boss_rush_map.png`).

### World boss (right after the first release)

- **One shared boss:** a giant boss with a huge HP pool, shared by every server of the game.
- **Fighting it:** everyone can fight it as often as they like. It hits the whole team every few
  seconds, so a fight doesn't last forever, and each fight's damage adds to its total.
- **Leaderboard:** a damage leaderboard across all servers.
- **When it falls:** everyone gets loot by how much damage they did, and the top 10 get extra. If
  time runs out first it escapes, and the rewards are halved. A new boss comes after a timer.
- **Shared state:** needs data shared across servers. Proposal: MemoryStoreService for the HP and the
  leaderboard.
- **Its HP:** with only a few players, it has to be tuned so it can actually fall (open question).
- **Planned (2026-12-14):** the owner's version: Galaxus, Infinity and The Above All take turns, a
  new one every 4 hours, with a fixed 25 billion HP (scaled by hand over time), the reference
  screen's bags and odds, and loot bags as BAG items. The plan is `docs/WORLD_BOSS.md`; its batches
  (W1 to W11) are in `docs/BUILD_PLAN.md`. It replaces this sketch.

### Origin Boss (planned 2026-12-14)

- **The owner's mode:** six bosses, one per origin (Dormama, Xu Wenxu, The Creator, Odin, Mister
  Wicked, Elevated Evolusionary), fought only by a squad of 1 to 4 heroes of that origin. Always
  open, 3 wins a day for each boss. Each drops five pieces of its own (three Legendary, a Mythic and
  a Secret) that anyone can wear, with a stronger passive on a hero of the boss's origin. Each boss
  gets its own ultimate scene. Its ORIGIN BOSS card takes CRISIS RUSH's place in PLAY (proposal).
- **The plan:** `docs/ORIGIN_BOSS.md`; its batches (O1 to O10) are in `docs/BUILD_PLAN.md`.

## The owner's prototype (2026-12-09)

On 2026-12-09 the owner sent two screen recordings of their own working prototype of the game and
asked for everything it needs to go into this plan. The first recording opens every menu; the second
reads the whole Help menu, which explains most of the systems. This section lists them system by
system: what's already planned, what's new, and where the prototype goes against a decision already
made. As with the modes, ours are built with our own heroes, villains, places and names. Numbers are
the prototype's, as starting values to tune; ideas of mine are marked as proposals.

### Where it goes against decisions already made (the owner decides)

Until the owner says otherwise, the plan's decisions stand.

| The prototype | This plan today | Proposal |
|---|---|---|
| A Robux shop: paid gems (4 packs from R$79 to R$999, double on the first buy), paid x10 summons (800 paid gems: 1% Mythic, 20% Legendary), gamepasses (VIP, 3x speed, a bigger gear bag, more pet storage, skip the summon animation, and two more), bundles, hero skins and recolors, pet capsules, and vouchers that turn a pass into an item to gift, trade or sell | Nothing bought with Robux, because the game is private ("First release") | Keep it out. What the passes give can be free or earned: 3x speed and skipping the reveal are free already, bag and pet storage can be bought with gems, skins can be rewards |
| Systems that need other people in the server: the players list and its friend boost, duels and the arena, trading, the auction house, guilds, leaderboards, chat | Played mostly by one player | Build them only if others will play, last in the order below |
| Five classes: Ranged, Tank, Fighter, Healer, Support | Four: Tank, Fighter, Range, Support (Healer became Support on 2026-12-08) | Keep four |
| Hero levels up to 60, then 80 after awakening | Up to 100 | Take 60 and 80, with awakening |
| Summons: x1 100 gems, x10 1,000, x50 5,000 | Same (2026-12-13), plus Gold and Diamond banners | Done |
| Story stars: "3 stars = nobody falls" | Proposal: 1 for clearing, 1 if nobody falls, 1 within a time limit | My reading of the prototype: 3 stars if nobody falls, 2 if one falls, 1 for a clear |

### Battle

- **Origins (new; the owner's choice of 2026-12-09, in place of the prototype's elements).** Every
  hero and villain has one of six origins: Cosmic, Tech, Mutant, Skill, Science or Mystic. The owner
  sorted every sheet (table below).

  Origins counter each other in one ring (owner, 2026-12-10):

  ```
  Tech ──► Mutant ──► Skill ──► Science ──► Mystic ──► Cosmic ──┐
    ▲                                                           │
    └───────────────────────────────────────────────────────────┘
  ```

  Tech beats Mutant, Mutant beats Skill, Skill beats Science, Science beats Mystic, Mystic beats
  Cosmic and Cosmic beats Tech. So each origin beats one, loses to one, and is even with the other
  four, its own included. The numbers are the prototype's, as starting values: the winner deals 2x
  damage and takes half damage back, and origins count everywhere except Infinite (our endless wave
  mode; owner, 2026-12-10). The origin shows as an icon on the hero card, over the HP bar and in the
  hero's details, where tapping it opens the ring. Built and tested on 2026-12-10 (see "Origins"
  under the build order).

  | Origin | Heroes and villains (* = only a villain sheet so far, in `Bosses` or `Elites`) |
  |---|---|
  | Cosmic (15) | Conqueror, Corve Glaivus*, Cull Obsi*, Gauntlet Titan, God Killer, Hellene, Invisible Warrior, Metal Surfer*, Proxima Night*, Star Hero, Symbiote Father*, Symbiote Vigilante, Thunder Hero (sheet `thunder_god`), Trunk, Trunk King |
  | Tech (18) | Battle Machine, Condor*, Dr Squid*, Enigma*, Galaxy Lord, Giant Buster, Green Imp, Hob Imp* (sheet `hob`), Infinity Mad Robot*, Insect Man, Mad Robot, Metal Hero, Oracle, Red Skeleton, Rocket Vermin, Senti Robot*, Shukri, Zapper* |
  | Mutant (8) | Beasto, Claw Mutant, Deathpool, Laser Eye, Mind Professor, Professor Magnet, Steel Mutant, Storm Mutant |
  | Skill (17) | Agent Hero, Akoya, Arrow Hero, Bosspin*, Cold Soldier, Cowseye*, Cross Skeleton*, Dare Demon, Death Monger, Empathy Alien, Jobmaster*, Mpaku, Nicholas Furios, Panther Hero, Ring Hero, Stone Giant, Winged Hero |
  | Science (13) | Angry Hero, Electric*, Flame Hero, Gravelman*, Invisible Hero, Mister Positive*, Rino*, Rock Hero, Shield Hero, Speedy Silver, Spider Hero, Stinger*, Stretchy Hero |
  | Mystic (5) | Deceptive God, Dr Demise, Ebony Mao*, Red Witch, Sorcerer Hero |

  Every character sheet has an origin (checked against `src/assets` on 2026-12-10). The sheets in
  `Ascended_Heroes` are awakened forms of heroes in the table, so they share their hero's origin.
- **Status effects (new as one shared system).** Each effect shows as an icon over the fighter's HP
  bar. Different effects stack. The same effect doesn't: a new one restarts its timer and keeps the
  stronger of the two. Bosses can't be held: a Freeze, Stun or Time stop pushes a boss's special
  back instead (RESIST; `docs/KIT_PLAN.md`), and Despair slows an enemy's special. The numbers below are the
  usual strength; some heroes and items hit harder.

  | Debuff | What it does | Lasts |
  |---|---|---|
  | Burn | Takes 5% of the caster's attack as fire damage every second | 5 s |
  | Poison | Loses 1% of its max HP every second (at most 60% of the caster's attack a tick) | 6 s |
  | Bleed | Takes 8% of the caster's attack every second | 4 s |
  | Freeze | Frozen solid, can't act | 1.5 s |
  | Stun | Can't act | 1 s |
  | Slow | Attacks 40% slower | 4 s |
  | Weaken | Deals 25% less damage | 5 s |
  | Armor break | Takes 20% more damage | 5 s |
  | Blind | Misses 50% of its normal attacks | 4 s |
  | Seal | Can't gain energy or use its special | 4 s |
  | Despair | Deals 25% less damage and can't gain energy | 6 s |
  | Moonless | Takes 20% more damage and can't be healed | 6 s |
  | Flattened | Pressed flat into a drawing: takes 20% more damage and attacks 20% slower | 6 s |
  | Time stop | Can't act and takes 20% more damage | 5 s |

  | Buff | What it does | Lasts |
  |---|---|---|
  | Shield | A barrier soaks up damage before HP | 10 s |
  | Regen | Heals 3% of max HP every second | 4 s |
  | Haste | Attacks 30% faster | 5 s |
  | Might | Deals 25% more damage | 5 s |
  | Guard | Takes 30% less damage | 5 s |
  | Taunt | Every enemy has to attack this fighter | 5 s |
  | Undying | HP can't drop below 1 | 3 s |
  | Reflect | Sends 30% of the damage it takes back at the attacker | 5 s |

  Built on 2026-12-10 (see "Status effects: the shared system"). The ultimates' and pets' stuns,
  damage cuts, boosts, haste and shields use it now. Passives, gear and pets will give the rest.
- **Passives (new).** Every hero has a passive as well as its special (our ultimate), shown in the
  index and the hero's details. That's one passive to design per hero. Proposal: Codex writes the
  concepts, as it does for ultimates.
- **Heroes level by fighting (new).** Heroes in the team earn battle XP and level up during fights
  ("ORANGE NINJA LEVEL 52!"), as well as from XP scrolls (a large scroll is 6,000 XP there).
  Built on 2026-12-14 (owner: "so we dont just level from scrolls"). Every hero on the team, fallen
  ones too, gets `PlayerDataConfig.HERO_XP_SHARE` (0.5, Claude's proposal) of the player XP a
  cleared Infinite wave gives, so 3 x the wave number a wave (`Progress.teamXp`), and of a won story
  stage's XP (since 2026-12-23 not held down as its player XP is: "Story pays player XP at Infinite's
  rate"). A hero that levels mid-battle takes its new level at once, with no restart:
  HP and attack grow by the level's share and it keeps its share of HP (`BattleSim.setLevels`, the
  `HeroLevel` event). LEVEL n! rises over it, and its card shows the new LV. A story stage's results
  say which heroes levelled up. Boss Rush gives no hero XP (it gives no player XP either). The cap
  is still level 100 until awakening brings in the 60 and 80 caps.
- **AUTO and MANUAL:** like our AUTO button. In MANUAL a charged hero card says TAP: ULT!, and a
  Mythic gear piece's ability waits in a square above the card, showing its cooldown, until tapped.
  Duels always run on AUTO. In the arena the attacker picks AUTO or taps (`docs/ARENA.md`).
- **Speed and pause:** 2x is free and 3x is a pass (ours are all free). PAUSE, as ours.
- **Stats panel (new):** a STATS drop-down beside the battle with the team's damage dealt, taken
  and healed, damage per second and its peak, and a bar for each hero and the pet. The DPS dummy can
  use the same numbers.
- **On the battle screen:** WAVE n CLEARED! with what it paid (+55 gems, +1 ore); a line for each
  drop (+1 crest token "roll a crest in the Crests menu", food ingredients, scrolls); hero level-ups;
  "BOSS WAVE 35 / (boss) APPEARS!"; the boss's name over its HP bar; the screen darkens for a
  boss's special. The equipped pet stands with the team.

### Heroes

- **Team:** four slots named front left, front right, back left and back right; five saved teams
  (1 to 4, and a PvP team for duels and the arena); drag a hero onto a slot; search, filter by
  class and origin, sort by rarity; "owned 60/90".
- **Hero details:** level and level cap, class, HP, attack, power, grade, stars, passive, special,
  awakening, three gear slots and a crest; REMOVE, UPGRADE, AWAKEN and DETAILS buttons.
- **Awakening (a later update in this plan; this is how it works):** at level 60 a hero can awaken:
  HP and attack x1.2, 20 more levels (up to 80), a new special and a new name ("Phantom Knight
  awakens into Thousand Blades Knight"). It costs gems (10,000 there) and, for a Mythic, its own
  medal: standard-banner Mythics craft theirs with 650 ore, the others' medals drop from raid
  bosses. The index counts awakened heroes. Awakened specials, and maybe art, are new content for
  each hero (open question).
- **Index:** a tab per class, each hero's special and passive, and collection rewards: own 8 heroes
  for 500 gems, 16 for 1,500, 32 for 3,000 and an egg, 48 for 5,000 and 3 eggs, 56 for 8,000 and 5
  eggs, and all of them for 15,000, 5 eggs and a special pet.
- **Upgrade menu:** Crests, Awakening and the Kitchen.

### Gear (answers most of the open question about gear)

- **Slots:** three per hero.
- **Drops:** each story map's enemies drop that map's own gear, each raid boss its own set, event
  raid bosses limited pieces while their event runs, and the secret boss his own.
- **Rarities:** Common pieces have stats only; Epic and Legendary pieces also a passive; Mythic
  pieces also an ability (the square above the card). Limited and Secret pieces are kinds of their
  own.
- **Rolls:** every piece rolls its own stats, and its tier says how well: S is 90% of the best roll
  or more, A 70%, B 45%, C 20%, D under 20% (owner, 2026-12-12: no X grade above S).
- **Blacksmith:** crafts a story map's pieces from that map's fragments, rerolls a piece's stats
  ("reforge") and upgrades it up to +5, both with ore. Ore drops in story stages and Infinite waves,
  and salvaging gear gives some back.
- **Bag:** holds 100 pieces; once it's full, new drops are salvaged for gems. **Auto sell** is a
  grid of rarity × tier: new gear in an unticked box is sold the moment it drops, for gems and ore.
  Limited, secret, crafted and gifted pieces are never auto-sold. SELL ITEMS sells many pieces at
  once (a whole rarity, for example).

### Crests (built as emblems, 2026-12-10: "Emblems: rolling for each hero" below)

- Each hero can wear one crest. Pick a hero and roll for 1 crest token; the first crest goes
  straight on. A reroll replaces it, unless its rarity is ticked under AUTO SKIP, which keeps the
  old crest. AUTO keeps rolling.
- Odds: Common 88.9%, Epic 10%, Legendary 1%, Mythic 0.1%, Secret 0.001%; a Secret is guaranteed at
  10,000 rolls.
- Every enemy has a 20% chance to drop a crest token. ALL CRESTS lists them. What each crest does
  isn't in the recording (open question).

### Kitchen (new)

- Cook a food, 1 hour each, up to 5 in a queue. Ingredients (scallions, soy glaze...) drop in
  fights. What food does isn't shown (open question; proposal: a team buff for a while).

### Pets (the plan's sidekicks)

- **Eggs:** HATCH 1 or HATCH 10, opened at once. They come from Infinite waves, 3-star story maps,
  offline loot, daily rewards, the guild and collection rewards.
- **Buffs:** each pet rolls team buffs with a tier, like gear (a pet rolled A gives "+14.9% ATK,
  +14.5% max HP, +7.6% crit for your whole team"). One pet is equipped, and it stands with the team
  in battle.
- **Stars and storage:** spare copies fuse into stars. Storage holds 100 pets (200 with a pass); SELL
  PETS sells many at once.
- The plan's sidekicks (robot drones, hero pets, mini-mechs) are the superhero version of these.
- **Our pets:** the owner's 25 pets, each with a role (Attack, Defense or Support) that says which
  buffs it rolls. See "Pets: the owner's 25" below.

### Bag (inventory, new; the layout built 2026-12-10: "Bag: the layout" below)

- Tabs: all, eggs and bags, heroes, consumables, materials, gear; search; rarest first.
- Each item shows its rarity, how many you have, what it does, where it's found, a button to where
  it's used (OPEN MY TEAM for scrolls, OPEN BLACKSMITH for ore) and a TRADEABLE tag.

### Modes (adds to "Game modes")

- **Play menu:** the current wave with RETURN TO BATTLE, CONTINUE STORY, then Infinite, Raids, Boss
  rush, Elemental rush, World boss and the DPS dummy, and "coming soon: more modes". Ours already
  shows the first four, with Crisis Rush in place of Elemental rush.
- **Story mode:** "3-1 Village Gate" is chapter 3, stage 1; 65 stages in all. Each map is 10 levels
  harder than the last (10, 20 ... 90). MAP LOOT lists what a map drops; tapping a piece shows what
  it can roll. Maps drop their own gear and fragments, and 3-star maps drop eggs.
- **Elemental rush (new; Crisis Rush in our Play menu):** "extremely hard": five elemental bosses.
  Proposal for ours: six bosses, one for each origin. The owner's Origin Boss (2026-12-14) is
  that mode: see "Origin Boss" under "Game modes".
- **Raids:** wins are counted. Bosses drop their own gear set and some Mythics' medals; event raid
  bosses bring limited gear.
- **World boss:** once it's gone, a timer counts down to the next.
- **Secret boss (built 2026-12-30: Dunphy the Duck, `docs/BOSS_FIGHTS.md`, "The secret boss"):** can show up at the start of any wave. FIGHT him for a
  chance at his gear, or IGNORE him and carry on. He's very hard: losing to him in Infinite sends
  you back to wave 1 (your best wave stays). The countdown pauses once while you read his MORE
  INFO. The prototype doesn't mention a break bar.
- **Arena (new):** player against player with the PvP team, always on AUTO. Only the Help names it.

### Coming back every day (new)

- **Offline loot:** the team keeps earning gems, ore, tokens and eggs while you're away, for up to
  48 hours; the higher your best wave, the more (answers the open question on idle rewards).
- **Rewards:** MORE > REWARDS, with a count of rewards waiting (daily rewards among them).
- **Codes:** type a code for free gems; new codes come with updates.
- **Built (2026-12-13), and a second pass from the owner's video of another game's menus
  (2026-12-14):** MORE > REWARDS (`Features/Rewards/RewardsConfig`, `Server/Rewards`,
  `Client/More/RewardsPage`) has the login calendar, QUESTS (5 daily ones at 1,000 gems each, the
  owner's call in place of that game's random gem bag, and 3 WEEKLY ones that reset Monday 00:00 UTC,
  each set with an all-claimed bonus) and 57 ACHIEVEMENTS in 10 categories, among them story
  chapters and difficulties, Mythic/Secret/Divine heroes, gear and pets, Bond, Divine crafts,
  CELESTIAL SEEDS and Secret emblems (Claude's list and numbers, which the owner took).
  **The login calendar's seven days** (owner, 2026-12-28; `RewardsConfig.DAILY`): 2,000 gems, a random
  Legendary hero, 50,000 gems, 1 Lucky Recruit, 100,000 gems, 2 Lucky Recruits, a random Mythic hero.
  The heroes come from the STANDARD banner, never one at the top grade, and change neither pity nor the
  summon log (`Summoning.freeHero`). With every hero of the rarity maxed, the day pays 50,000 gems
  (Legendary) or 1 mythic token (Mythic) instead, Claude's proposal. The hero opens in the community
  reward's gift scene, pink for a Mythic. Tests: `tools/tests/Calendar_Test.luau`.
  SETTINGS (`Features/Settings/SettingsConfig`, `Client/More/SettingsPage`; opened from the HUD's
  gear, not from MORE, since 2026-12-23): GAME has BATTLE SPEED
  and AUTO (the battle's own, asked for like its buttons), INFINITE: RESTART AT WAVE (clear that
  wave and the run starts again at wave 1; the best wave stays), and switches for damage numbers,
  screen shake, flashes, comic words and ULTIMATE BANNERS; AUDIO has MUSIC, master, battle and menu
  volumes. There's no music yet: put a track's id in `Features/Audio/MusicCatalog` and SoundPlayer
  loops it at the MUSIC volume.

### Other players (only if others will play)

- **Players list:** everyone in the server with their level and power. Friend boost: +5% gems for
  each Roblox friend in the server, up to +20%, shown on the HUD. Tapping a player shows their level,
  team power, best wave, raid wins, duels won, lost and drawn, playtime, their team (grade, level,
  awakening, gear) and pet, with CHALLENGE and TRADE.
- **Duels** use each player's active team on AUTO on the Infinite map. Both players must be
  in Infinite when the challenge is sent and accepted. The server parks each wave while the
  duel runs. A player can decline, cancel a pending request, or confirm a forfeit during play.
  The current design gives players 25 seconds to accept and 90 seconds of fighting time.
  At time, the higher share of team HP remaining wins and equal shares draw. Disconnecting
  during play forfeits. Each player can leave the result screen independently. The duel
  grants no wave progress or rewards.
- **Trading** unlocks at player level 30 for both players in the same server (owner, 2026-12-17).
  Trade unopened Secret and Divine hero copies, unequipped gear and pets of any rarity, eggs and
  unopened World Boss loot bags. Requests can be turned off in Settings.
  The current design allows six slots per player, stack quantities and gifts. Both players lock
  their offers and confirm after a four-second review. Changes clear both approvals.
- **Auction house:** from player level 50. Bid gems, raising the top bid by 10%, 20% or 30%, or BUY
  NOW. Your gems are held while you're on top and come back if someone outbids you. One auction at
  a time, for 15 or 30 minutes or 1 or 2 hours, then a 15-minute wait. What you win and the gems
  from a sale wait in a MAIL tab. Replaced 2026-12-17 by the owner's spec: `docs/AUCTION_HOUSE.md`.
- **Guilds:** founding one costs 3,000 gems: a name of 3 to 18 letters (through Roblox's text
  filter, and it can't be changed), a banner colour, an emblem and its colour. Join one by its exact
  name. The leader invites players, sets who can join and ranks members. The guild boss is fought by
  everyone together, resets every day and changes every week; when it falls, every member claims a
  guild loot bag. The guild chest takes 1,000,000 gems to fill and each member opens it once a day.
  A guild loot bag gives one roll of the guild boss's drops, or can be traded unopened. The guild
  has its own chat channel. Replaced 2026-12-30 by the owner's spec: `docs/GUILDS.md`.
- **Leaderboards:** top players and speedruns.
- **Chat:** a button at the top left, next to Roblox's menu.

### Summoning (adds to "Summoning")

- **Limited banner:** a name, a timer ("ends in 2d 8h") and two featured Mythics with a team-up
  bonus when both are in one team.
- **Standard banner:** features one Mythic, which changes every 20 minutes and never twice in a row,
  shows the next one, and shows what the hero awakens into.
- **One pity for every banner:** a Mythic at 5,000 summons, shared by all banners, reset by any
  Mythic (ours works the same with one banner).
- **Also:** x50 summons; AUTO SUMMON repeats the last gem summon pressed; a FREE x10 button and a
  LUCK setting (neither explained: open question). The ALL FIGHTERS tab has the same odds as ours.

### HUD and menus

- Menu buttons down the left: PLAY, HEROES, BAG, PETS, GUILD, MORE, SHOP, each with a red dot when
  something waits; SUMMON with a LIMITED! tag at the bottom right. Ours has PLAY, HEROES, BAG, PETS and SUMMON.
- The wave panel also shows team power, and the Infinity Gem counter has a + that opens the shop.
- Hero cards show the element (our origin) and class icons, the crest, stars, level, HP and TAP: ULT!.
- **MORE:** Rewards, Codes, Settings (music, sound, speed, effects), Help, Leaderboards, Auction
  house and Friends (coming soon).
- **Help menu (new):** five tabs. START HERE: getting stronger, awakening medals, ore and fragments,
  pets and eggs, offline loot, codes, chat. FIGHTING: AUTO and MANUAL, elements (our origins), gear abilities, the
  secret boss. STATUS EFFECTS: the tables above. MODES: story, raids, guilds, loot bags. TRADING:
  trading and duels, the auction house, gamepass vouchers, selling in bulk. Each topic is one line
  with MORE INFO for a short page. Ours grows a topic at a time, as each system lands.

### Proposed order (mine; the owner decides)

This keeps the owner's choice of raids, boss rush and the World boss right after the first release.

| When | What | Why |
|---|---|---|
| First release (step 7) | Origins, the status-effect system, heroes levelling by fighting with the cap at 60, the stats panel, the bag, daily rewards, codes, offline loot, the Help menu | Origins and status effects change every hero and every fight, so they're cheaper to add before the balance pass. The rest is small and gives a solo player reasons to come back |
| Update 1, with raids | Gear (drops, rolls, bag, auto sell, blacksmith, abilities), awakening and medals, passives | Raids drop gear and medals; gear and passives both add power, so they're balanced together |
| Update 4 (sidekicks) | Pets, crests, the kitchen | |
| Update 5 (crisis events) | Limited banners with team-ups, the rotating featured Mythic, x50 and auto summon | |
| Update 6 (secret bosses) | The secret boss, Crisis Rush (the prototype's Elemental rush), the arena | |
| Only if others will play | Players list, duels, trading, auction house, guilds, leaderboards, chat | |
| Only if the Robux rule changes | The shop | The rule changed 2026-12-16: built as M1 to M6 (`MONETIZATION.md`) |

## The core loop

```
fight waves  ──►  earn gems, XP scrolls, player XP  ──►  summon heroes / level heroes
     ▲                                                              │
     └────────────────  stronger team reaches higher waves  ◄───────┘
```

## How the first-release systems work

### Battle

- The battle screen is a full-screen 2D layer in the player's UI, like the trailer: a background,
  four heroes on the left, enemies walking in from the right.
- The server runs each player's battle as a small simulation that ticks 10 times a second (faster at
  2x and 3x). Each fighter has HP, attack, attack speed, range (melee or ranged), and energy.
- Both teams stand in a line, each fighter in its own place; enemies walk in to theirs at the start
  of a wave. Each fighter attacks on its own rhythm: a melee fighter dashes to the nearest opponent,
  hits it and dashes back to its place, and a ranged one shoots from its place. So only the fighters
  that are attacking move, like in the trailer. Fighters attack the nearest opponent unless an
  ultimate says otherwise (for example "lowest HP" or "all enemies").
- The server sends the client a short list of what happened each tick (hit, crit, heal, ultimate,
  death, wave cleared, rewards). The client plays the animations, damage numbers and the cut-in.
- A wave is cleared when all its enemies are down. If all four heroes fall, the run restarts from a
  checkpoint wave (every 10 waves), so a loss never throws away much progress.
- Enemy HP and attack grow each wave from a formula in one config file, so balance changes don't
  need code changes.
- A battle keeps a list of participants from the start, even though only one player is in it, so
  co-op (raids, boss rush) can be added later without rewriting it.

### Heroes

Each hero is one entry in a definitions file: name, rarity, role, base stats, attack range, the
ultimate (name, target: single, all enemies, lowest-HP ally, all allies; effect: damage, heal,
shield, stun), and image ids.

The four classes match the art folders (`src/assets/Tanks`, `Fighters`, `Range`, `Support`):

| Class | Job | Example ultimate |
|---|---|---|
| Tank | Front of the team, high HP | Shield the whole team, or smash the enemies at the front |
| Fighter | Melee or short-range damage, fast attacks | Stun every enemy, or a flurry of hits |
| Range | Long-range damage | A beam on the strongest enemy, or hits on all of them |
| Support | Heals or buffs | Ultimates that help the team: heals, a revive, shields, a damage boost, energy; or hold the enemies up |

Stats from level and grade, for HP and attack: `stat = base × (1 + 0.1 × (level - 1)) × (1 + 0.05 × grade)`.
Team power is the sum of the four heroes' power, shown on the HUD. See "Step 4 results".

Some pairs of heroes are stronger on the same team: `docs/TEAM_UPS.md` (2026-12-22).

### Summoning

| Rarity | Stars | Odds (standard) |
|---|---|---|
| Rare | 3★ | 79.974% |
| Epic | 4★ | 15% |
| Legendary | 5★ | 5% |
| Mythic | 6★ | 0.02% |
| Secret | 7★ | 0.005% (1 in 20,000) |
| Divine | 7 galaxy stars | 0.001% (1 in 100,000) |

- The odds are for the whole rarity; each hero within a rarity is equally likely.
- Secret and Divine come from summons too, rarer than Mythic, their share taken from Rare (owner,
  2026-12-10; the numbers can change in the balance pass). See "Rarities".
- Pity: a counter goes up with every summon and gives a guaranteed Mythic when it fills (the trailer
  shows 5,000). Any Mythic resets it; a Secret or Divine doesn't.
- A new hero is added to the collection. A duplicate adds +1 grade up to +5. After that it
  gives a few gems back: Rare 5, Epic 10, Legendary 15, Mythic 20 (`SummonConfig.MAXED_GEMS`; owner,
  2026-12-29: "+10 or +20 at the most", more for a rarer hero, the amounts are Claude's). The same on
  every tier, and no gem boost counts. A Mythic gives a **mythic token** too (owner, 2026-12-16).
  Secret and Divine give neither: they stay items in the BAG. From 2026-12-16 to 2026-12-29 a maxed
  hero below Mythic gave nothing. 10 mythic tokens craft any Mythic the player picks, event Mythics too: the tokens show in
  the BAG (MISC), and USE opens CRAFT MYTHIC. A Mythic they already have gets +1 grade, like a
  duplicate, and one at +5 can't be picked. The server checks and spends the tokens (Summon
  remote's "Craft", `Summoning.craft`); a craft doesn't count toward pity and is logged as "Craft".
- **Lucky Recruits** (owner, 2026-12-27) are a BAG item that pays for an INFINITY recruit instead of
  Infinity Gems: `MONETIZATION.md`, "Lucky Recruits".
- All rolls happen on the server, and every summon is logged in the player's data so a support
  question ("I didn't get my hero") can be checked.

### Progression and currencies

- **Gems:** from waves (more for bosses) and first-time milestones (wave 10, 25, 50...).
- **XP scrolls:** small, medium, large; dropped by waves and bosses; spent in the Heroes menu.
- **Player XP:** from waves and Story wins, at about the same rate; player level shows on the HUD and will unlock modes later.
- The numbers are in "Step 3 results" below.

### Saving

Player data is saved with ProfileStore (loleris's saving module), which locks the data to one server
at a time so items can't be duplicated by joining two servers. Saved: gems, XP scrolls, player level and XP,
owned heroes (level, grade), team, best wave, current checkpoint, settings (battle speed, AUTO), the
pity counter and the summon log.

### Screens

Based on the trailer's layout:

- **HUD:** player level and XP bar (top left), wave / best wave / "boss in N" (top middle), gems
  (top right), team power and speed button, menu buttons on the left, the four hero cards along the
  bottom (HP, level, stars, "READY" when the ultimate is charged), Summon button under the gems
  (moved up from the bottom right in step 5, where it covered enemies).
- **Heroes menu:** collection grid, team slots, hero detail (stats, ultimate, level up, grade).
- **Summon menu:** banner, x1 and x10 buttons, pity counter, "All heroes" tab with odds and rules,
  auto-skip toggle.
- **Summon reveal:** card flip per hero, light rays, a bigger animation for Legendary, Mythic, Secret
  and Divine.
- Menu buttons for systems that aren't built yet stay hidden.

## Art

The owner provides the images; I cut them, upload them through Studio and wire them in. Hero sheets
live in `src/assets/` in one folder per class (`Tanks/angry_hero.png`, ...). The boss Demise and
the New York background were cut from `demise_villain.png` and `new-york.png`, which aren't in
`src/assets/` any more; the game keeps their uploaded images, and putting the files back lets them
be cut again.

**How each hero sheet is used:** the owner marks the pictures the game uses, always in this order:
the idle poses (first and second), the basic attack pose and its effect, the ultimate pose and its
effect, the getting-hit pose and the death pose. The ultimate's effect can come in pieces (Angry
Hero's has a burst, a crater, rocks, debris and dust), which the game animates. The card picture
(cut-ins, summon cards) is the first idle pose at full resolution, and the head icon (hero cards,
menus) is a square crop of its head and shoulders. `tools/sprites/` finds the pictures on each
sheet, lines every frame up by the feet and writes the images and the Luau module the game reads;
`tools/sprites/README.md` says how to add a hero.

| Hero | Class | Attack | Ultimate |
|---|---|---|---|
| Angry Hero | Tank | Melee, green slash on the target | Rage Smash: jumps onto the enemies at the front and smashes the ground under them |
| Rock Hero | Tank | Melee, orange crescent swoosh on the target | Boulder Crash: curls into a boulder and crashes down on the enemies at the front, stunning them |
| Shield Hero | Tank | Melee, blue crescent on the target | Shield Charge: charges into the enemies at the front behind his shield, knocking them back and stunning them |
| Symbiote Vigilante | Tank | Melee, black claw slash on the target | Tendril Eruption: from his place, sends spikes rippling along the ground, and tendrils burst up under every enemy on the screen, stunning them |
| Claw Mutant | Tank | Melee, silver three-claw slash on the target | Feral Lunge: leaps at the enemy with the most HP and carves a giant X into it (not in the test team yet) |
| Insect Man | Tank | Melee punch, yellow star burst on the target | Quantum Quake: grows giant and stomps, and a shockwave rolls through every enemy on the screen, stunning them without damage (not in the test team yet) |
| Steel Mutant | Tank | Melee punch, silver burst on the target | Titanium Haymaker: charges shoulder-first at the enemy with the most HP and lands one huge punch (not in the test team yet) |
| Gauntlet Titan | Tank | Melee punch, purple star burst on the target | Gem Cataclysm: six gems light up over his raised gauntlet and blast every enemy in the line |
| Giant Buster | Tank | Melee punch, orange burst on the target | Reactor Barrier: his chest reactor flares and an energy dome covers every hero, who take half damage for 5 seconds |
| Stone Giant | Tank | Melee club swing, white crescent on the target | Seismic Slam: leaps onto the enemies at the front with his club overhead and slams the ground, stunning them |
| Trunk King | Tank | Melee, brown crescent slash on the target | Thorn Lash: his vine arm lashes across the screen at the enemy at the back of the line, stunning it |
| Agent Hero | Fighter | Melee | Shock Chain: a baton tap, then a two-wire circuit closes down the line, stunning every enemy |
| Akoya | Fighter | Melee | Spear Storm: six spear thrusts at the enemy at the front, a gold fan folding into the finisher |
| Beasto | Fighter | Melee | Bounding Fury: bounds onto each enemy in turn, catching it between two paw crescents |
| Cold Soldier | Fighter | Melee | Iron Arm Shockwave: one metal-arm punch on the front enemy, pressure bands roll on through the rest |
| Dare Demon | Fighter | Melee | Billy Club Ricochet: his radar pulses, then his club bounces back and forth along the line six times |
| Death Monger | Fighter | Melee | Blade Volley: throws eight daggers and spears at random enemies |
| Deathpool | Fighter | Melee | Katana Cyclone: jumps into the middle of the enemies and spins with his katanas, then heals himself |
| God Killer | Fighter | Melee | Necrosword Reaping: four shadow swords drop, each on the enemy with the least HP |
| Invisible Warrior | Fighter | Melee | Unseen Frenzy: fades away and slashes the enemy with the most HP five times |
| Mpaku | Fighter | Melee | Great Ape Spirit: a giant ape spirit rises over him and pounds every enemy |
| Panther Hero | Fighter | Melee | Kinetic Burst: dashes up to every enemy in the line, front to back, and claws each one; the other heroes get energy |
| Ring Hero | Fighter | Melee | Ten Rings: throws ten rings, front to back along the line and round again |
| Speedy Silver | Fighter | Melee | Mach Blitz: vanishes and streaks through every enemy three times |
| Spider Hero | Fighter | Melee | Web Barrage: swings along a towline through the line, binding every enemy in a web |
| Star Hero | Fighter | Ranged | Binary Beam: a beam from her fist through the whole line |
| Thunder Hero | Fighter | Melee | Thunder Storm: a storm cloud gathers and lightning strikes every enemy on the screen |
| Trunk | Fighter | Melee | Root Snare: roots burst out of the ground under the enemies at the front, stunning them |
| Deceptive God | Support | Ranged, green bolt | Trickster's Mirage: a decoy beside every hero; enemy attacks miss 40% of the time for 5 seconds |
| Empathy Alien | Support | Ranged | Empathic Bloom: columns of light heal every hero |
| Invisible Hero | Support | Ranged | Force Bubbles: a bubble round every hero soaks 25% of their max HP for up to 6 seconds |
| Nicholas Furios | Support | Ranged | Field Orders: the team attacks 1.5x as fast for 6 seconds; the other heroes get energy |
| Oracle | Support | Ranged | Radiant Aegis: a halo of light over the team; every hero deals 1.3x damage and takes 0.7x for 6 seconds |
| Shukri | Support | Ranged | Pulse Overdrive: a lit hex tile under every hero and a power meter over them; the team deals 1.5x damage for 6 seconds |
| Sorcerer Hero | Support | Ranged | Time Loop: heals every hero and brings the fallen back |
| Stretchy Hero | Support | Melee, stretched punch | Elastic Wall: stretches a wall in front of the team; a brace in front of every hero, who take half damage |

- The team is the four redrawn Tanks. Rock Hero took the old Shield Hero block's slot, the redrawn
  Shield Hero the Spider Hero block's, and Symbiote Vigilante the Iron Hero block's, the last of the
  placeholder blocks. Claw Mutant, who came after the team was full, is in the hero list but not in
  the test team (owner's choice); he can be swapped in once the Heroes menu exists. The same goes
  for Insect Man and Steel Mutant.
- The sheets come in very different resolutions, so the cutting tool redraws every battle image onto
  one pixel grid: the screen is 1080 grid pixels tall and a hero 180 (360 and 60 until
  2026-12-09). New art at any resolution fits in; art much smaller than a 180-pixel hero has to be
  scaled up and shows less detail than the rest, so bigger sheets are better.
- The henchmen (Thug, Drone, Brute) are still colored blocks until there's art for them.
- Roblox shrinks any image bigger than 1024×1024; the cutting tool keeps every image inside that.
- Every image goes through Roblox moderation after upload, which can take a few minutes. Until then
  the hero is invisible and the background shows the placeholder block city.

## How it's built

- **Folders:** shared definitions and configs in `src/ReplicatedStorage/Features/<Feature>/`,
  server code in `src/ServerScriptService/Server/`, client code in
  `src/StarterPlayer/StarterPlayerScripts/Client/`. Each feature gets its own folder (Battle, Heroes,
  Enemies, Summon, Currency, PlayerData, Hud).
- **Battle simulation** is a plain module with no Roblox parts or UI in it, so it can be tested on its own
  and reused for co-op.
- **UI** is built in code with Roblox's normal UI objects, inside one 16:9 canvas that scales to fit
  any screen.
- **Assets:** `src/ReplicatedStorage/Features/Sprites/SpriteSheets.luau` (generated by
  `tools/sprites/build.py`) holds every image's Roblox asset id, so code never has raw ids in it.
- **Packages:** ProfileStore for saving: the official file, unchanged, in
  `src/ServerScriptService/Vendor/` (its license is in `docs/licenses/`), left out of linting and
  formatting. More only when a step needs one.

## Build order

Each step ends with something you can play in Studio.

| Step | What | Done when | Status |
|---|---|---|---|
| 0 | Repo and tools (Rojo, Wally, Selene, StyLua) | Project builds and syncs | Done |
| 1 | Battle prototype: 4 placeholder heroes against waves, damage numbers, wave counter | You can watch a team clear waves in Studio | Done, tested in Studio 2026-12-08 |
| 2 | Bosses every 10 waves, ultimates with READY cards and cut-in, speed button, checkpoints | A full 1 to 30 wave run feels like the trailer, with placeholder art | Done, tested in Studio 2026-12-08 |
| 3 | Saving: gems, XP scrolls, player level, best wave, heroes, team | Progress survives leaving and rejoining | Done, tested in Studio 2026-12-08 |
| 4 | Heroes menu: collection, team picker, level up with scrolls, grades, team power | You can change and level your team | Done, tested in Studio 2026-12-08 (swapping in a hero from outside the team tested with step 5) |
| 5 | Summoning: standard banner, odds, pity, duplicates, reveal, odds page | Summons work and a 1,000,000-roll test matches the odds | Done, tested in Studio 2026-12-09 |
| 6 | Your first art batch in game, HUD in the trailer's layout, phone layout check | Battle and menus look like the trailer on PC and phone | Started: the boss Demise and the New York background are in the battle; the redrawn heroes are coming in one at a time: Angry Hero, Rock Hero, Shield Hero, Symbiote Vigilante, Claw Mutant, Insect Man (2026-12-08), Steel Mutant, then Gauntlet Titan, Giant Buster, Stone Giant and Trunk King (2026-12-09): every Tank is in; then all 17 Fighters, then the 8 Supports (2026-12-09) |
| 7 | Content: Story mode (the first chapters with their stages, villains and bosses), the DPS dummy, a Play menu, 12+ heroes, enemy sets, balance pass | A new player can play for an hour without running out of things to do, and can clear the first story chapters | Started: Story mode's Act 1, all nine chapters (2026-12-11) |
| 8 | First-time flow (tutorial built 2026-12-22), sounds, developer tools, bug fixing, playtest with friends | Friends play without help; no data or reward bugs | Not started |
| 9 | First release: the birthday version | The player can join the private game and play | Not started |

Steps 1 and 2 don't need any art, so art can be made at the same time.

### Step 1 results

- **Built:** the server runs each player's battle 10 times a second
  (`src/ServerScriptService/Server/Battle/`) and sends the client what happened; the client draws a
  placeholder night city, the fighters as colored blocks in four rows, lunges, projectiles, damage
  numbers (big and yellow for crits), heal numbers, wave and defeat messages
  (`src/StarterPlayer/StarterPlayerScripts/Client/Battle/`). Heroes, enemies, waves and balance
  numbers are in `src/ReplicatedStorage/Features/`.
- **Also built early:** the checkpoint restart (wave 1, 11, 21...) and the server side of battle speed
  (1x, 2x, 3x). The speed button itself is part of step 2.
- **Tested:** a 20-minute run of the battle on its own and a playtest in Studio at 3x. The four
  placeholder heroes reach wave 12, fall at wave 11 or 12 and restart at wave 11. The server sends
  about 2 events per tick, never more than 10. No script errors.
- **Players don't get an avatar** (`CharacterAutoLoads` is off), since the whole game is on screen.
- **To look at again with real art:** melee fighters from both sides crowd onto the same spot, and
  damage numbers cover the names. (Done in the hero art step below.)

### Hero art in the battle (part of step 6)

- **Built:** the six heroes from the owner's sheets replace the placeholder heroes. Heroes play their
  idle frames on a loop, show the attack frame when they attack (melee heroes also lunge), flash red
  when hit, and lie in their death frame until the wave is cleared. Each hero's attack effect either
  flies to the target or bursts on it (see the Art section). The New York picture is the background,
  with the block city behind it in case the picture doesn't load. Team: Shield Hero, Green Rage Hero,
  Spider Hero, Iron Hero (`TEST_TEAM` in `BattleConfig`); Thunder Hero and Arrow Hero can be swapped in.
- **Formation:** slots 1 and 3 stand in the front row, 2 and 4 in the back row, so the two melee
  heroes at the front don't cover each other. While enemies walk in, each slot waits a step behind
  the one in front instead of everyone bunching up at the front line; a hero still walks up to the
  front line when that lets it reach an enemy. Hero names are hidden, since the art shows who is who.
- **Same pixel size everywhere:** at first each hero's pixels showed at a different size (from 1.6 to
  5.2 screen pixels at 1080p), because the sheets have different resolutions. Every battle image is
  now redrawn onto one 640×360 grid (chosen over a chunkier 480×270 after a side-by-side preview), so
  each pixel is 3×3 screen pixels at 1080p.
- **Tested:** the battle without graphics for 6 minutes, 3 runs for each of two teams (with Thunder
  and Arrow Hero in the second): both reach wave 13 and fall at 12 or 13, about the same as the
  placeholders. In Studio: every hero, frame and effect shows; no script errors.
- **Rarities** of the six heroes are placeholders until summoning needs them. (Summoning uses the
  rarities in `HeroDefinitions`; see "Step 5 results".)

### Step 2 results

- **Boss:** waves 10, 20, 30... are Demise with a Brute and a Drone in front of him. He's 1.5 times
  a hero's height, shoots green energy blasts from far away and gets stronger each time, the way
  every wave does. He arrives with a comic cut-in, and his HP shows in a big bar under the wave
  panel, which counts down "BOSS IN n" before that. Beating him is the checkpoint: after a defeat the
  run restarts at the wave after the last boss beaten ("BOSS DEFEATED!  CHECKPOINT: WAVE 11").
- **Ultimates:** energy fills in about 12 seconds of attacking, faster when the hero gets hit. Since
  2026-12-16 every hero starts a fight with half a bar (`ENERGY_START`, owner). The
  four hero cards along the bottom show HP, energy and a pulsing READY; tap a card to fire, or turn
  on AUTO. The fight stands still for 1 second (at the battle's speed since 2026-12-16) for a comic cut-in with
  the hero's card picture and the ultimate's name, then the ultimate hits with the hero's attack
  effect 2.5 times bigger, a flash and a screen shake. A tap while no enemy is on the screen yet
  waits and fires when one arrives.

  | Hero | Ultimate | What it does |
  |---|---|---|
  | Shield Hero | Shield Wall | The team takes half damage for 5 seconds (a bubble around each hero) |
  | Green Rage Hero | Rage Smash | 5 times its attack on every enemy near the front |
  | Spider Hero | Web Trap | Every enemy is stuck (no moving, no attacking) for 3 seconds, webbed and pale |
  | Iron Hero | Unibeam | 15 times its attack on the enemy with the most HP: the boss killer |
  | Thunder Hero | Thunder Storm | 4 times its attack on every enemy, lightning strikes down |
  | Arrow Hero | Arrow Rain | 8 arrows fall on random enemies, 2.5 times its attack each |

- **Speed button:** next to AUTO, goes 1x, 2x, 3x, 1x. Both are saved since step 3.
- **Layout (my proposal):** to fit the card bar along the bottom, as in the trailer, the background
  and the fighters are drawn 60 grid pixels higher. The very top of the sky (the moon and the spire
  tips) is cut off; the walkway is above the bar.
- **Movement fix:** ranged enemies used to stop and shoot from off the screen, and melee heroes
  never walked past the middle, so they would have stood still in a boss fight. Now enemies walk
  onto the screen before they attack, and heroes walk up to an enemy that stands still further away
  (a ranged enemy, the boss, or one stuck in a web), then back to their line when it falls.
- **Test team power:** enemies grow every wave and heroes can't level up until step 4, so the test
  team stops around wave 17 at normal strength. `TEST_TEAM_POWER` in `BattleConfig` (3.5 then, 3.8 since Angry Hero)
  stands in for hero levels so a 1 to 30 run can be played; it goes away in step 4.
- **Tested:** the battle without graphics, 10 runs with AUTO: every run gets through wave 30 in about
  8 minutes at 1x, with boss fights of about 16, 28 and 60 seconds. In half the runs the wave 30
  boss wins once and falls on the retry from wave 21. Without ultimates the team stops at wave 26.
  In Studio at 3x: a tap on a READY card fires the ultimate, the cut-ins, bubbles and webs show,
  AUTO and the speed button work, the boss bar follows Demise's HP, the run reached wave 30, lost to
  Demise once and restarted at wave 21. No script errors.
- **Known gap:** reopening the battle screen in the middle of a Shield Wall or Web Trap doesn't show
  the bubble or web (they still work). The screen only reopens after a reconnect, so this is rare.

### Redrawn heroes, starting with Angry Hero (part of step 6)

- **Replaced:** the owner redrew the heroes and sorted them into class folders. The six earlier
  heroes, their art and their uploads are gone from the game (the sections above describe them as
  they were). Classes are now Tank, Fighter, Range and Support (called Healer at first).
- **Angry Hero** (Tank, 1600 HP, 60 attack) is the front slot. He idles between his two idle poses,
  shows his attack pose and green slash when he hits, his getting-hit pose for a moment when hit,
  his ultimate pose during the cut-in, and lies in his death pose when he falls. His card and icon
  are made from his first idle pose.
- **Rage Smash** (same as before: 5 times his attack on every enemy near the front) is now one big
  ground smash in the middle of the enemies it hits: a crater opens in the ground, the green burst
  erupts from it, rock spikes shoot up and sink back, debris flies up and falls, dust rolls out.
- **Placeholders:** Shield Hero, Spider Hero and Iron Hero stay as colored blocks with their old
  stats and ultimates, so the team still has four heroes and a 1 to 30 run still works. Spider
  Hero's Web Trap now freezes and tints enemies without a web picture until a Web Trap hero has art.
  Thunder Storm and Arrow Rain have no hero right now; they stay for new heroes to use.
- **Balance:** Angry Hero hits softer than Green Rage Hero did, so at `TEST_TEAM_POWER` 3.5 four
  runs of ten got stuck on the wave 30 boss. It's 3.8 now: all ten runs get through wave 30 in
  about 9 minutes at 1x with AUTO (boss fights of about 13, 26 and 65 seconds), and in one run the
  wave 30 boss wins once first. Without ultimates the team stops at wave 27.
- **Tested in Studio:** Angry Hero's poses (idle, attack, hit, ultimate) all show, the Rage Smash
  cut-in shows his card picture, the smash plays with every piece where the hits land, and the
  hero card shows his icon. No script errors, and every image loads.

### Fighters keep their places, like the trailer (2026-12-08)

- **Why:** the owner's recording of the trailer showed both teams standing in their lines, with
  only the fighter that's attacking moving. Here every fighter walked up and stayed in the middle,
  so the whole screen moved at once.
- **Now:** each team stands in a line; enemies walk in to their places at the start of a wave (8
  apart from x 62, closer together when a big wave wouldn't fit before x 90). Each fighter has its
  own attack timer, which starts at a random point every wave and only runs while there's an
  opponent to attack. When it runs out, a melee fighter dashes to the nearest opponent (8 times its
  walking speed), hits it, stays 0.3 seconds and dashes back to its own place; a ranged fighter
  shoots from its place, at any distance. Enemies join the fight once they've reached their place:
  only then do they attack, can heroes hit them and can ultimates reach them. Rage Smash measures
  "the front" by the enemies' places, so a dashing enemy doesn't shift it. Numbers are in
  `BattleConfig` (`ENEMY_HOME_X`, `DASH_SPEED_MULTIPLIER`, since 2026-12-11 `DASH_SPEED`: see
  "Smoother, snappier fights", `STRIKE_PAUSE`); `HERO_MAX_X` and
  `ON_SCREEN_X` are gone. (Both teams' places changed on 2026-12-11: see "The battle line from
  the owner's prototype".)
- **Tested:** the battle without graphics: over 90 seconds of waves (walk-ins included), no
  fighter is out of its line 55% of the time, one or two are 37% of the time, and never more than
  four; every fighter waiting in its line stands exactly in its place. 10 runs with AUTO all get
  through wave 30 in about 8 minutes at 1x (boss fights of about 15, 29 and 57 seconds) with no
  defeats; without ultimates the team stops at wave 27, as before. In Studio: heroes and enemies
  dash in, hit and dash back; ranged blocks shoot from their places; no script errors.
- **Classes:** the owner renamed the Healer class and its folder to Support (`src/assets/Support`).

### Rock Hero (part of step 6, 2026-12-08)

- **Rock Hero** (Tank, 1800 HP, 50 attack, one attack every 1.4 seconds) is slot 2, where the
  Shield Hero block was. Like Angry Hero he idles between his two idle poses, shows his attack
  pose and orange crescent swoosh when he hits, his getting-hit pose when hit, his ultimate pose
  (curled up into a boulder) during the cut-in, and his death pose when he falls. His card and icon
  are made from his first idle pose. His stats and rarity (Epic) are placeholders.
- **Boulder Crash** (new): 3 times his attack on every enemy near the front (within 20 of the
  front enemy's place), and they're stunned for 2 seconds. He curls up, leaps off the top of the
  screen and drops straight down onto the middle of the enemies he hits, with speed streaks behind
  him. Where he lands the blast goes off, rocks fly out and dust rolls; the hits, damage numbers
  and stuns show as he lands. Then he bounces back to his place. Every piece is from his sheet (the
  marked "2" art; `ultimateEffects` in `tools/sprites/heroes.json`).
- **Shield Hero is gone** from the hero list. Shield Wall stays in the code for a new hero, like
  Thunder Storm and Arrow Rain.
- **For every hero:** an ultimate now restarts the hero's attack timer, so a melee hero doesn't
  dash off to attack while his ultimate is still playing. The pose shown during the cut-in holds
  until the ultimate itself arrives, so it no longer drops to the idle pose for a frame in between.
- **Balance** hasn't moved: 10 runs with AUTO all get through wave 30 in 7.5 to 8 minutes at 1x
  (boss fights of about 14, 29 and 55 seconds) with no defeats, and Boulder Crash goes off 16 to
  18 times a run. Without ultimates the team stops at wave 27.
- **Tested in Studio:** Boulder Crash recorded on its own at waves 9, 10 and 19: the cut-in with
  his card picture, the curl, the leap, the fall with streaks, the blast, rocks and dust, the hits
  and the bounce home. His idle and attack poses (with the swoosh) and his card icon show; his hit
  and death poses weren't caught on camera. No script errors.
- **Known gaps:** henchmen are still blocks, and a stun only tints fighters with art, so a stunned
  henchman just stops attacking (as with Web Trap). When one of the enemies hit has dashed over to
  the heroes, the boulder lands between it and the rest (Rage Smash does the same). With AUTO on,
  another charged hero's cut-in used to start about half a second after Boulder Crash and cover the
  landing; the next section fixes that.

### The wait after an ultimate, and Rage Smash goes to the enemies (2026-12-08)

- **The wait:** after an ultimate hits, the next cut-in waits 1.5 seconds (`ULTIMATE_GAP` in
  `BattleConfig`), so a hero who goes to the enemies is back in his place before another cut-in
  covers the screen. This is the same with AUTO and with taps: a card tapped during the wait is
  remembered and fires right after it. The fight goes on during the wait.
- **Same at every speed:** the cut-in and the wait run at 1x even when the speed button says 2x or
  3x, then the fight speeds up again. So an ultimate takes the same real time at every speed, and
  the battle goes the same way at every speed.
  - **Changed 2026-12-16 (owner: "a fight takes too long", `docs/CODEX_TALK.md`, Problem 1):**
    the cut-in, the wait and the ultimate's scene now run at the speed button's speed
    (`BattleSim.advance`, `Client/Battle/SceneClock`). Only a rush break and a revive offer stay
    at 1x. The battle still goes the same way at every speed: same ticks, same events.
- **The hero's own turn:** the ultimate takes the place of his next attack. His attack timer starts
  over and doesn't run out before the wait is over, and if he was dashing over to attack, he turns
  back.
- **Rage Smash** (same as before: 5 times his attack on every enemy near the front) is no longer
  played from afar. Angry Hero jumps from where he stands onto the middle of the enemies he hits,
  punching in his attack pose, lands in his ultimate pose, and the ground smash goes off under him
  (crater, green burst, rock spikes, debris, dust) as the hits and damage numbers show. Then he
  hops back to his place, standing. Boulder Crash and Rage Smash share the trip there and back
  (`HeroLeap` on the client), so the next hero with a close-up ultimate can use it too.
- **Balance:** 10 runs with AUTO at 1x all get through wave 30 in 7.8 to 8.3 minutes (boss fights
  of about 13, 26 to 32 and 51 to 63 seconds) with no defeats, and 67 to 71 ultimates a run. Two
  runs at 3x get through wave 30 in 4.7 minutes, with no defeats. Without ultimates the team stops
  at wave 27. In every run, no cut-in started sooner than 1.5 seconds after the last ultimate, and
  no hero attacked sooner than 1.5 seconds after his own ultimate.
- **Tested in Studio:** Rage Smash recorded from close to the enemies and from his place at the
  front of the line, and Boulder Crash again: each hero goes to the enemies, lands, hits and comes
  back. Boulder Crash tapped with a Rage Smash tapped 0.2 seconds after it: the Rage Smash cut-in
  started exactly 1.5 seconds after Boulder Crash hit, with Rock Hero back in his place. No script
  errors.

### Shield Hero (part of step 6, 2026-12-08)

- **Shield Hero** (Tank, 1700 HP, 50 attack, one attack every 1.2 seconds) is slot 3, where the
  Spider Hero block was. Like the other two he idles between his two idle poses, shows his attack
  pose (a shield punch) and blue crescent when he hits, his getting-hit pose when hit, his ultimate
  pose (a low lunge behind his shield) during the cut-in, and his death pose when he falls. His card
  and icon are made from his first idle pose. His stats and rarity (Legendary) are placeholders.
- **The sheet had no 1/2 marks**, so the effects were picked here: the blue crescent is his attack
  effect; Shield Charge uses the red-white-blue streak (trail), the red-blue star (burst), the big
  blue crescent (wave) and the dust cloud (dust). `ShieldHero` in `tools/sprites/heroes.json` has
  the part numbers.
- **Shield Charge** (new): 4 times his attack on every enemy near the front (within 20 of the front
  enemy's place), and they're stunned for 1.5 seconds: harder than Boulder Crash, shorter stun. He
  charges along the ground in his lunge pose with the streak behind him and stops with his shield
  against the front enemy. The star burst goes off there, the blue wave rolls on through the
  enemies behind, dust kicks up at his feet, and the hits show. Every enemy hit that's still
  standing is thrown back (with its HP bar), stays there a moment and slides back to its place
  over about a second. Then he hops back to his place. The knockback is only drawn: in the battle
  the enemies stay in their places, stunned.
- **Web Trap leaves the team** with the Spider Hero block. It stays in the code for a new hero,
  like Shield Wall, Thunder Storm and Arrow Rain.
- **Balance hasn't moved:** 10 runs with AUTO at 1x all get through wave 30 in 7.8 to 8.1 minutes
  (boss fights of about 14 to 21, 26 to 33 and 53 to 58 seconds) with no defeats. Two runs at 3x get
  through in 4.6 minutes with 15 Shield Charges each. Without ultimates the team stops at wave 27.
- **Tested in Studio:** Shield Hero stands in slot 3 with his card and icon, attacks with the shield
  punch and crescent, and his cut-in shows his card. Shield Charge recorded at wave 9: the charge,
  the burst, the wave rolling to the back enemy, the dust, three hits (two enemies fell) and the hop
  home. Checked frame by frame in the game: the trail shows behind him for the whole charge and
  goes at the impact, and the enemy left standing is thrown back 0.9 of its width and is back in
  its place 1.1 seconds later. No script errors.
- **Bigger hits (owner's request):** every redrawn hero's normal attack effect is 1.5 times bigger
  (`effectScale` in `heroes.json`: Angry Hero 1.2, Rock Hero and Shield Hero 0.9). The effects
  were cut again at the new size and uploaded, so their pixels still match the rest. Ultimates
  don't change. Checked in Studio: all three show bigger and load.
- **Then twice as tall (owner's request):** the hit effects are now also stretched to twice their
  height at the same width (`effectHeightScale` 2 in `heroes.json`, a new field the cutter applies
  before redrawing, so the grid pixels stay square). Checked in Studio: they show and load.

### Diagonal dashes and over-the-top ultimates (2026-12-08)

- **Dashes go to the target's row (owner's report: they only moved sideways).** The server's Move
  event now says which enemy a fighter is dashing at (`toward`) and how far along it is
  (`closeness`, 0 at home to 1 at the target, and back down on the way home). The client slides
  the fighter from its own row to the target's row by that much, and draws it in the target's
  row once it's more than halfway there. Checked in Studio: fighters change rows by up to 0.11 of
  the screen height while dashing, and the draw order swaps as they go. Balance is unchanged
  (6 AUTO runs: wave 30 cleared in 7.8–8.1 minutes, no defeats).
- **Ultimates go over the top (owner's request: "really overblown").** The owner picked all four
  ideas. Every ultimate now does all of this where it lands (`ultimateImpact` in `BattleView`):
  - the world zooms in 12% on the impact and back out, and shakes three times as hard for twice
    as long;
  - the screen flashes solid white, then the hero's color, and the scene dims under the effects for
    about a second;
  - two shockwave rings, one white and one in the hero's color, burst out across the screen;
  - a huge, tilted comic word with a thick outline and a shadow in the hero's color slams in;
  - ultimate damage numbers are much bigger and stay longer.
- **The words** are SMASH! (Rage Smash), CRASH! (Boulder Crash), WHAM! (Shield Charge),
  ZZZAP! (Unibeam), THWIP! (Web Trap), CLANG! (Shield Wall, which goes off on the heroes),
  KRA-KOOM! (Thunder Storm) and THWACK! (Arrow Rain). Leap ultimates go off when the hero lands,
  Unibeam where the beam hits, and the rest in the middle of the enemies.
- Checked in Studio with AUTO on: all four heroes' words showed, and each impact gave its zoom,
  rings, dim and huge numbers. No script errors.

### Symbiote Vigilante (part of step 6, 2026-12-08)

- **Symbiote Vigilante** (Tank, 1750 HP, 55 attack, one attack every 1.3 seconds) is slot 4, where
  the Iron Hero block was, so the team is now four Tanks. Like the others he idles between his two
  idle poses, shows his attack pose and a black claw slash when he hits, his getting-hit pose when
  hit, his ultimate pose (roaring, claws out) during the cut-in, and his death pose when he falls.
  His card and icon are made from his first idle pose. His stats and rarity (Epic) are placeholders.
- **The sheet had no 1/2 marks**, so the effects were picked here (owner: "you pick them"): the big
  claw sweep is his attack effect (`effectScale` 0.9, `effectHeightScale` 2); Tendril Eruption uses
  the spike cluster (spikes), the ground tendril cluster (tendrils), the tall tendril (tall), the
  ground burst (burst) and the black drops (splatter). `SymbioteVigilante` in
  `tools/sprites/heroes.json` has the part numbers.
- **Tendril Eruption** (new, picked by the owner, who wanted it to hit everyone): 3.5 times his
  attack on every enemy on the screen, and they're stunned for 2 seconds. Unlike every other
  ultimate it also reaches enemies still walking in to their places (a stunned one stops where it
  is); only enemies not yet on the screen are missed. He stays in his place in his ultimate pose; a
  row of spikes pops up along the ground from his feet to the front enemy, then the hits and stuns
  show as tendrils burst up under every enemy hit, a tall tendril and the ground burst go off in the
  middle of them and black drops fly. Its word is SHRAKK!. The client code is `TendrilEruption`.
- **Iron Hero is gone** from the hero list. Unibeam stays in the code for a new hero, like Shield
  Wall, Web Trap, Thunder Storm and Arrow Rain.
- **Balance:** losing Unibeam (the boss killer) makes boss fights longer: 10 runs with AUTO at 1x
  all get through wave 30 with no defeats, but in 9.1 to 9.5 minutes instead of about 8 (boss fights
  of about 22, 42 and 85 seconds, against 14, 29 and 55 before). Tendril Eruption hits about 3
  enemies a time, and in 9 of the 10 runs it also caught enemies walking in (up to 12 times a run).
  Without ultimates the team still stops at wave 27. `TEST_TEAM_POWER` is unchanged at 3.8.
- **Tested in Studio:** his card icon shows on the bar; Tendril Eruption tapped at wave 9: the cut-in
  with his card picture, the spike ripple from his place to the front enemy, the tendrils, burst and
  drops coming up where it hit, SHRAKK! and the damage number, and the enemy it hit fell. No script
  errors, and his images load. After the change to hit everyone, recorded again: four enemies hit at
  once with tendrils under each, three fell, and the Brute that survived was stunned for 2 seconds.

### Claw Mutant (part of step 6, 2026-12-08)

- **Claw Mutant** (Tank, 1500 HP, 60 attack, one attack every second, 15% crits: the fastest and
  most fragile tank) is in the hero list but **not in the test team**: the owner chose to keep the
  team as it is. Like the others he has two idle poses, an attack pose with a silver three-claw
  slash, his ultimate pose (lunging, claws out), a getting-hit pose and a death pose; his card and
  icon are made from his first idle pose. His stats and rarity (Legendary) are placeholders. His
  sheet is a `.webp`, which the cutter reads like the `.png` sheets.
- **The sheet had no 1/2 marks**, so the effects were picked here (owner: "you pick them"): the
  three-claw slash is his attack effect; Feral Lunge uses the big claw slash (slash), the
  gold-trimmed slash (goldSlash), the X slash (x), the gold burst (burst) and the silver shards
  (shards). `ClawMutant` in `tools/sprites/heroes.json` has the part numbers.
- **Feral Lunge** (new, picked by the owner): 15 times his attack on the enemy with the most HP,
  the team's boss killer like the old Unibeam. He leaps at it with his claws out, lands just in
  front of it, two claw slashes rake across it (silver, then gold), a giant X is carved into it
  with the gold burst behind, shards fly, the hit shows and SLASH! slams in. Then he hops back.
  The client code is `FeralLunge`; the leap is `HeroLeap`'s jump.
- **Balance, if he joins the team** (5 AUTO runs each, not the current team): in Shield Hero's
  slot or Angry Hero's, every run gets through wave 30 with no defeats in 8.3 to 8.8 minutes, and
  the wave 30 boss fight drops from about 85 to about 65 to 73 seconds. Each Feral Lunge does about
  3,400 damage, 16 to 21 a run.
- **Tested in Studio:** his images load and his impact was played on the live battle screen and
  recorded: the two slashes, the X with the burst behind it and the shards. Since he isn't in the
  team, the whole ultimate in a real battle (cut-in, leap and hit) hasn't been seen yet.

### Insect Man (part of step 6, 2026-12-08)

- **Insect Man** (Tank, 1650 HP, 55 attack, one attack every 1.1 seconds, quick on his feet) is in
  the hero list but **not in the starting team** (owner's choice). He has two idle poses, a punch
  with a yellow star burst on the target, his ultimate pose (grown giant, twice as tall as the
  others), a getting-hit pose and a death pose; his card and icon are made from his first idle pose.
  His stats and rarity (Epic) are placeholders. The owner renamed his sheet from `nsect_man.webp` to
  `Tanks/insect_man.png`.
- **The sheet had no 1/2 marks**, so the effects were picked here (owner: "you pick them"): the
  star burst is his attack effect; Quantum Quake uses the red explosion (slam), the red rings
  (rings), the red glowing oval (wave), the ground crack (crack), the rock burst (rocks) and the
  dust cloud (dust). `InsectMan` in `tools/sprites/heroes.json` has the part numbers.
- **Quantum Quake** (new, picked by the owner, who wanted it to stun only, with no damage): every
  enemy on the screen, including ones still walking in, is stunned for 2.5 seconds, longer than the
  other tanks' stuns since it does no damage. He stays in his place, grown giant, and stomps: a red
  blast and rings at his feet, and a red shockwave rolls along the ground; as it reaches each enemy
  the ground cracks under it, rocks burst up, dust puffs and its stun shows. Its word is KA-THOOM!.
  The client code is `QuantumQuake`. Since it sends no hits, the client learns which enemies it
  reached from their stuns. (Since T2, 2026-12-12, it does 1.5x damage and stuns for 1.5 seconds.
  Until 2026-12-24 the client never showed those hits, so an enemy it had hit stayed on the screen
  after falling, wave after wave. Now each hit lands as the shockwave reaches its enemy, in duels
  too, and every leap ultimate's hits show by `SCENE_TIMEOUT` at the latest.)
- **No balance runs** (owner, 2026-12-08: balancing waits until more heroes and levelling are in).
- **Tested in HeroLab** (a local copy of the place for hero work, nothing saved): his images load.
  A test battle run on its own stunned all three enemies on the screen for 2.5 seconds with no
  hits. With the owner's OK, he was put in the starting team of HeroLab's in-Studio copy only (not
  the file) for one playtest and his ultimate was fired and recorded twice: the cut-in with his
  card, the giant stomp, shockwave, cracks, rocks, dust and KA-THOOM!, and five enemies stunned
  (two still walking in at the edge of the screen) and held still. No script errors.

### Steel Mutant (part of step 6, 2026-12-09)

- **Steel Mutant** (Tank, 1900 HP, 58 attack, one attack every 1.5 seconds: the biggest and slowest
  tank) is in the hero list but **not in the starting team** (owner's choice). He has two idle
  poses, a punch with a silver burst on the target, his ultimate pose (charging shoulder-first), a
  getting-hit pose and a death pose; his card and icon are made from his first idle pose. His stats
  and rarity (Legendary) are placeholders. Sheet: `Tanks/steel_mutant.png`.
- **The sheet had no 1/2 marks**, so the effects were picked here (owner: "you pick them"): the
  silver punch burst is his attack effect; Titanium Haymaker uses the speed streaks (trail), the
  big silver punch wave (wave), the giant gold burst (burst), the silver blast with gold rays
  (blast), the steel shards (shards) and the big dust cloud (dust). `SteelMutant` in
  `tools/sprites/heroes.json` has the part numbers.
- **Titanium Haymaker** (new, picked by the owner): 15 times his attack on the enemy with the most
  HP, a second boss killer like Claw Mutant's Feral Lunge. He charges at it shoulder-first along
  the ground with his streaks behind him (HeroLeap's charge), lands in front of it on his punch,
  the punch wave slams through it, the giant gold burst flares with the silver blast behind, shards
  fly and dust puffs at its feet, the hit shows and KA-POW! slams in. Then he hops back. The client
  code is `TitaniumHaymaker`. The Heroes menu describes it like Feral Lunge.
- **No balance runs** (owner: balancing waits until more heroes and levelling are in).
- **Tested in HeroLab:** a test battle run on its own (wave 10) aimed it at Demise, the enemy with
  the most HP, for 3,161 damage. With the owner's OK he was put in the starting team of HeroLab's
  in-Studio copy only (not the file) for one playtest, and his ultimate was fired and recorded: the
  cut-in with his card, the charge, the hit for 3,380 that killed the enemy with the most HP, the
  burst, blast, dust and KA-POW!, and the hop back. His card icon showed on the bar. No script
  errors.

### Gauntlet Titan, Giant Buster, Stone Giant and Trunk King (part of step 6, 2026-12-09)

- **The last four Tank sheets** (`Tanks/gauntlet_titan.png`, `giant_buster.webp`, `stone_giant.png`,
  `trunk_king.webp`) are in, so every Tank is now in the game. Like the others, each has two idle
  poses, an attack pose, an ultimate pose, a getting-hit pose and a death pose, and a card and icon
  made from the first idle pose. Their stats and rarities are placeholders. None of them is in a
  starting team; players get them from summons.
- **The sheets had no 1/2 marks**, so the effects were picked here, as with the tanks before them.
  `GauntletTitan`, `GiantBuster`, `StoneGiant` and `TrunkKing` in `tools/sprites/heroes.json` have the
  part numbers. Stone Giant's attack effect is a bolt he shoots, so it isn't stretched twice as tall
  (`effectHeightScale` 1).

  | Hero | Stats (HP, attack, seconds per attack) | Ultimate | What it does |
  |---|---|---|---|
  | Gauntlet Titan (Legendary) | 1850, 62, 1.4 | Gem Cataclysm | 4 times his attack on every enemy in the line, no stun. He stays in his place with his gauntlet raised; six gems (purple, blue, red, green, orange, yellow) light up in an arc over it, shoot over to the enemies and burst there: a rainbow burst, a purple ring and a spark on every enemy hit. KA-BLAM! |
  | Giant Buster (Legendary) | 2000, 50, 1.5 | Reactor Barrier | The team takes half damage for 5 seconds (the old Shield Wall's rule, which no hero had). His chest reactor flares, two rings pulse out and a see-through hex dome covers every hero while it lasts. VWOOM! |
  | Stone Giant (Epic) | 1700, 52, 1.3; ranged (range 30) | Seismic Slam | 3 times his attack on the enemies at the front, within 30 of the front enemy (wider than the other tanks' 20), stunned for 1.5 seconds. He leaps onto them with his blaster over his head and slams down: cracks and a glowing ring on the ground, an energy pillar and a white blast, ground spikes, flying rocks and dust. KRUNCH! |
  | Trunk King (Epic) | 1800, 54, 1.3 | Thorn Lash | 8 times his attack on the enemy furthest back in the line, stunned for 2 seconds if it's still standing: the only ultimate aimed at the back. He stays in his place with his vine arm flung out; a lash of wood whips across to it, and a crescent slash, a wooden burst, thorn spikes, wood chips, leaves and dust go off on it. THWAKK! |

- **Stone Giant is the first ranged tank** (until his redraw, below, made him melee): he shoots from his place instead of dashing in. A team
  picked for the player still puts him in front with the other tanks (it sorts by class).
- **Code:** the server reuses the old rules where it can (Gem Cataclysm hits like Thunder Storm,
  Reactor Barrier is Shield Wall, Seismic Slam is Boulder Crash's rule with its own reach and stun);
  Thorn Lash is new in `BattleSim`. The client code is `GemCataclysm`, `ReactorBarrier`,
  `SeismicSlam` and `ThornLash`; Seismic Slam's leap is `HeroLeap`'s jump, and the domes are drawn
  by `FighterView.setShield`. The Heroes menu describes all four.
- **Cut and uploaded:** the cutter's earlier output wasn't on this machine, so every hero whose sheet
  is in `src/assets/` was cut again; all 63 earlier images came out byte for byte the same as their
  uploads. Demise and the New York background (sources gone) weren't cut, and
  `SpriteSheets.luau` only gained the four new heroes, so their entries are unchanged.
- **No balance runs** (owner: balancing waits until more heroes and levelling are in). A battle of
  the four on their own (level 1, AUTO, the stand-in boost) went through wave 29 with no defeats; all
  four ultimates went off 14 to 20 times. Heroes took 56 damage a hit on average under Reactor
  Barrier against 91 without it, and Thorn Lash hit the enemy furthest back 10 times out of 10.
- **Tested in Studio**, on a test data store (`HeroTest_20261209`) so the owner's save wasn't
  touched, with the four put in the battle's team in Studio's copy of `BattleService` only (both
  undone after): their images and card icons load, Stone Giant shoots his bolts, and each ultimate
  was caught on the screen: the Seismic Slam cut-in with his card, the domes over the team, the gems
  over Gauntlet Titan's fist on their way to the enemies, Thorn Lash's slash and burst on its target
  (1,645 damage) and Seismic Slam's landing (598 damage, eruption and rings). No script errors. The
  only image that didn't load is Rock Hero's `rocks` piece from an earlier upload
  (`rbxassetid://135456268504291`), which needs uploading again.

### The Fighters (part of step 6, 2026-12-09)

- **All 17 sheets in `src/assets/Fighters/` are in:** Agent Hero, Akoya, Beasto, Cold Soldier
  (`cold_solider.png`), Dare Demon, Death Monger, Deathpool, God Killer, Invisible Warrior
  (`invisible-warrior.png`), Mpaku, Panther Hero, Ring Hero, Speedy Silver, Spider Hero, Star Hero,
  Thunder Hero and Trunk. Each has its idle, attack, ultimate, hit and death poses and a card and
  icon, like the tanks. Stats and rarities are placeholders, and none is in a starting team.
- **Effects picked here** (no marks on the sheets); the part numbers are in `tools/sprites/heroes.json`.
  Hit effects are drawn twice as tall (`effectHeightScale` 2) except Star Hero's, which is a shot.
  God Killer's, Trunk's, Speedy Silver's and Mpaku's pieces were drawn small on their sheets and are
  scaled up.

  | Hero | Rarity | Ultimate | Rule |
  |---|---|---|---|
  | Agent Hero | Rare | Shock Chain | 2.5x to every enemy, stunned 1.5 s |
  | Akoya | Epic | Spear Storm | 6 hits of 2.2x, each on the enemy at the front |
  | Beasto | Epic | Bounding Fury | 3.5x to every enemy |
  | Cold Soldier | Rare | Iron Arm Shockwave | 7x to the front enemy, 2x to the rest |
  | Dare Demon | Rare | Billy Club Ricochet | 6 hits of 2x, bouncing back and forth along the line |
  | Death Monger | Legendary | Blade Volley | 8 hits of 2x on random enemies (Arrow Rain's rule) |
  | Deathpool | Legendary | Katana Cyclone | 3x to every enemy, then heals 30% of his HP |
  | God Killer | Legendary | Necrosword Reaping | 4 hits of 4x, each on the enemy with the least HP |
  | Invisible Warrior | Epic | Unseen Frenzy | 5 hits of 3x, each on the enemy with the most HP |
  | Mpaku | Epic | Great Ape Spirit | 4x to every enemy |
  | Panther Hero | Legendary | Kinetic Burst | 4.5x to the enemies at the front; the other heroes get 20 energy |
  | Ring Hero | Rare | Ten Rings | 10 hits of 1.3x, front to back and round again |
  | Speedy Silver | Legendary | Mach Blitz | 1.6x to every enemy, 3 times |
  | Spider Hero | Rare | Web Barrage | 1.5x to every enemy, stunned 2.5 s in webs |
  | Star Hero | Epic | Binary Beam | 4x to every enemy (she is ranged) |
  | Thunder Hero | Legendary | Thunder Storm | 4x to every enemy on the screen |
  | Trunk | Rare | Root Snare | 3x to the enemies at the front, stunned 2.5 s (Boulder Crash's rule) |

- **Thunder Storm now hits every enemy on the screen**, not just the ones already fighting, so it
  joins Tendril Eruption and Quantum Quake as the ultimates that reach enemies still walking in.
- **Code:** each Fighter's ultimate is a scene module in `Client/Battle/` (`ShockChain`,
  `SpearStorm`, ...) built on `FighterScene`. `BattleView` holds the ultimate's hits (and Deathpool's
  heal) and hands them to the scene, which lands each one when its animation gets there; anything
  it hasn't landed after 3 seconds lands anyway, so a broken scene can't hold up a battle.
  Multi-hit ultimates re-pick their target on every hit on the server, so a target that falls is
  skipped. `FighterView.fade` fades a hero out (Unseen Frenzy), and a revived hero is fully visible
  again.
- **Summon odds shift:** these are the first Rare heroes, so the Rare chance (80%) now goes to them
  instead of passing on to the other rarities. Most summons will now give a Fighter.
- **No balance runs** (owner's rule). Each Fighter in a team with Giant Buster, Angry Hero and Rock
  Hero (level 1, AUTO) reached waves 22 to 24 in a server test with no defeats, and every ultimate
  went off 10 or 11 times. A check of every ultimate hit found no target-choice mistakes: Spear
  Storm always on the front enemy, Unseen Frenzy on the most HP, Reaping on the least, Iron Arm's
  splash smaller than its punch. Deathpool healed himself, Panther Hero gave energy, and Shock Chain,
  Web Barrage and Root Snare stunned.
- **Tested in Studio** on the test data store (`HeroTest_20261209`), with the test team set in
  Studio's copy of `BattleService` only (both undone after): every Fighter's images and card load,
  each of the 17 ultimates was caught mid-animation on the screen, the Heroes menu counts 28 heroes,
  and the longest description (Kinetic Burst) fits on two lines. No script errors from this work.
  Rock Hero's `rocks` piece (`rbxassetid://135456268504291`) still doesn't load and needs
  uploading again.
- **Owner's sheet changes, left out:** `Tanks/stone_giant.png` was replaced with a new design (a
  rock giant with a club; redone in the next section) and `Range/storm_mutant.png` changed.

### Stone Giant redrawn (part of step 6, 2026-12-09)

- **New sheet:** `Tanks/stone_giant.png` is now a rock giant with a club instead of a blaster. It is
  cut again with the same six poses (two idles, the club swing, the leap with the club overhead,
  hurt, down) and a new card and icon; all 11 images are uploaded again, and the old energy-pillar
  piece is gone.
- **He's melee now:** with no gun to shoot, he walks up and swings his club like the other tanks
  (range 6, hit effect a white crescent drawn twice as tall). His stats and Seismic Slam's rule
  (3x to the enemies at the front within 30, stunned 1.5 s) are unchanged.
- **Seismic Slam's pieces** are the new sheet's: cracks, a ring of rubble, a white blast, ground
  rays rising as the spikes, rocks and dust, plus a new `swoosh`: the club's arc sweeping down into
  the ground where he lands. A sheet without a pillar simply has none.
- **Tested in Studio** on the test data store, with him in the team in Studio's copy of
  `BattleService` only (undone after): his images and card load, his club swing lands its crescent
  on the target, and Seismic Slam was caught in the air with the club overhead, on landing, and
  after, with all seven pieces on the screen. No new errors.


### The Supports (part of step 6, 2026-12-09)

- **All 8 sheets in `src/assets/Support/` are in:** Deceptive God, Empathy Alien, Invisible Hero,
  Nicholas Furios, Oracle, Shukri, Sorcerer Hero and Stretchy Hero, with the same six poses, card and
  icon as the others. Stats and rarities are placeholders, and none is in a starting team. All but
  Stretchy Hero shoot from their place (range 30); he punches with a stretched arm (melee, range 6,
  hit effect twice as tall).
- **What Supports do:** their ultimates help the team or hold the enemies up. Effects and rules were
  picked here; the part numbers are in `tools/sprites/heroes.json`.

  | Hero | Rarity | Ultimate | Rule |
  |---|---|---|---|
  | Deceptive God | Legendary | Trickster's Mirage | no damage; enemy attacks on the team miss 40% of the time for 5 s (changed in the fifth rework batch) |
  | Empathy Alien | Rare | Empathic Bloom | every living hero gets 30% of their max HP back |
  | Invisible Hero | Epic | Force Bubbles | no damage; every living hero gets a bubble soaking 25% of their max HP, for up to 6 s (changed in the fifth rework batch) |
  | Nicholas Furios | Epic | Field Orders (was Orbital Strike) | no damage; the team attacks 1.5x as fast for 6 s; the other living heroes get 15 energy (changed in the fifth rework batch) |
  | Oracle | Legendary | Mind Gem Beam | 8x to the enemy with the most HP (Unibeam's rule) |
  | Shukri | Epic | Pulse Overdrive | the heroes deal 1.5x damage for 6 s |
  | Sorcerer Hero | Legendary | Time Loop | every hero gets 25% of their max HP back; fallen ones come back in their place with that much |
  | Stretchy Hero | Rare | Elastic Wall | the team takes half damage for 5 s (Shield Wall's rule) |

- **New rules:** a team damage boost (`TeamBoost` event; the battle keeps `boostTimer` and
  `boostDamage` like the shield) and a revive in the middle of a wave. Heals and revives from an
  ultimate, and the team shield or boost it raises, now wait for its scene to show them, like a
  hit; once the wave is cleared they show at once.
- **Code:** each Support's ultimate is a scene module like the Fighters' (`Mirage`,
  `EmpathicBloom`, `ForceBubbles`, `OrbitalStrike`, `MindBeam`, `PulseOverdrive`, `TimeLoop`,
  `ElasticWall`). Scenes that may have no enemy hits say `noHits`. A stun without damage (Force
  Bubbles) counts as a hit that only stuns, so it lands with its bubble. The Pulse Overdrive glyph
  under each hero is `FighterView.setBoost`.
- **Fixed on the way:** the web drawn over stuck enemies was set by Web Barrage and never reset, so
  a later stun could show an old web. Each hero ultimate now sets it again.
- **Names:** "Vibranium Volley" (Death Monger) is now "Blade Volley", and the Supports' names
  avoid Marvel terms too.
- **No balance runs** (owner's rule). A server test checked each rule: Empathic Bloom healed 30%,
  Time Loop brought a fallen hero back at home with 25%, Pulse Overdrive hits went from about 253 to
  386 and the boost ended after 6 s, Force Bubbles stunned without damage, Orbital Strike gave the
  others 15 energy, Mind Gem Beam hit one target for 8x, and Elastic Wall's shield halved damage for
  5 s.
- **Tested in Studio** on the test data store, with the test teams set and energy filled at once
  in Studio's copies only (all undone after): all eight ultimates were caught on the screen, from
  the cut-in to the hits, heals, revives, domes and glyphs. No script errors from this work; Rock
  Hero's `rocks` piece still doesn't load.

### Attack effects brought up to standard (part of step 6, 2026-12-09)

- **The problem:** the 47 heroes added after the first seven Tanks didn't match them. Their melee
  hits came out 0.4 to 0.8 times the hero's height against 0.7 to 1.3 for the first Tanks, and the
  ranged shots 0.05 to 0.3 times, with nothing on the target when they landed. Several picks were
  small or flat pieces that go soft when scaled up.
- **Owner's choices:** melee hits match the first Tanks (about as tall as the hero); a ranged
  attack is a bigger shot plus a burst on the target, like a melee hit; the effects are re-picked
  from each sheet where a better piece exists; only the attacks for now (the 47 ultimates get the
  same treatment later, hero by hero).
- **Sizes are set by the hero now, not by the sheet:** `effectHeight` / `effectWidth` and the new
  `hitEffect` / `hitEffectHeight` in `tools/sprites/heroes.json` (see `tools/sprites/README.md`).
  Melee: 1.0 times the hero's height, drawn twice as tall as the sheet has it (Stretchy Hero's thin
  crescent once). Ranged: the shot 0.8 of the hero's height wide (0.45 for Oracle's orb and Green
  Imp's pumpkin), the burst 0.9 tall. The first seven Tanks are unchanged.
- **Re-picked:** Akoya (gold star burst), Deathpool (red slash), God Killer (bigger dark crescent),
  Invisible Warrior (red-orange burst), Spider Hero and Stretchy Hero (fuller crescents); shots
  swapped for bigger ones for Empathy Alien, Invisible Hero (force blast only), Conqueror, Dr Demise,
  Flame Hero, Galaxy Lord, Laser Eye, Mad Robot and Metal Hero (repulsor only). Every ranged hero
  got a burst from its own sheet in its own colors. Shukri's and Metal Hero's bursts reuse a piece
  of their ultimate (the sheets have no other); that can change when the ultimates are redone.
- **Game:** a ranged hero's shot now bursts on the target when it lands
  (`FighterView.hitEffect`, `SpriteSheets` `hitEffect`).
- **Fixed on the way:** Thunder Hero's sheet was renamed `Fighters/thunder_god.png`, which stopped
  the cut step; `heroes.json` points at the new name. Rocket Vermin is cut from his redrawn sheet
  (the new `Range/rocket_vermin.png`, owner's choice): same poses, a new shot and burst, and his
  Grenade Barrage pieces pointed at the closest pieces of the new sheet until the ultimates are
  redone. `build.py record` writes `asset-ids.json` with LF line endings like the rest.
- **Uploaded:** 83 images (47 attack effects, 26 bursts, Rocket Vermin's 10); every other image
  came out byte for byte the same as its upload.
- **Tested in Studio** on the Studio test save (`STUDIO_TEST_SAVE`, nothing kept), with test teams
  set through the Heroes menu's request: all 83 new images load, and Akoya's, Deathpool's and
  Thunder Hero's hits, Laser Eye's, Oracle's, Rocket Vermin's and Metal Hero's shots and bursts were
  caught on the screen at the right size. No script errors.
- **Still open:** the 18 Ranged heroes' ultimates have no animation yet (only the server side), and
  the ultimates pass is next.

### Tank ultimates redone (part of step 6, 2026-12-09)

- **The problem:** the four new Tanks' ultimates didn't match the first seven. Their pieces came
  out small or faint (Stone Giant's were tiny and grey), the hero didn't act the move out, and they
  ran on the older one-off code instead of the scene modules the first Tanks use.
- **Owner's choices:** Gauntlet Titan gets a custom **Snap** (a huge screen effect, then the enemies
  glitch out as if they vanish; the comic word is SNAP!, the name stays Gem Cataclysm); Giant
  Buster a **reactor overload**; Stone Giant a **mountain-breaker**; Trunk King a **whip combo**.
  The server side (damage, stun, shield) is unchanged; only what you see changed.
- **Sizes per piece:** `ultimateEffectHeights` / `ultimateEffectWidths` in
  `tools/sprites/heroes.json` size each ultimate piece against the hero (see
  `tools/sprites/README.md`), and the four Tanks' pieces were re-picked from their sheets.
- **Gauntlet Titan, Snap** (`GemCataclysm.luau`): a glow swells at his gauntlet, the six gems appear
  one by one and orbit it faster and faster, then pull in; on the snap the screen flickers in the
  gem colors with glitch bars, a rainbow nova bursts and gold and purple rings sweep out; then each
  enemy glitches (split red and cyan copies, sliced and shifted, flickering out) while purple dust
  drifts off it, and its hit lands as the glitch ends (`FighterView.glitch`).
- **Giant Buster, reactor overload** (`ReactorBarrier.luau`): his reactor swells and spins while
  lightning crackles over his armor and a blue ring glows at his feet; it overloads in a flash,
  beams shoot from his chest to each teammate, hex shards fly in around every hero with a blue
  pulse, and the domes go up.
- **Stone Giant, mountain-breaker** (`SeismicSlam.luau`): he leaps high with his club raised and
  brings it down in front of the front enemy; the ground cracks open with a crater, a blast, flying
  boulders and rocks and dust rolling both ways; then a wave of stone spikes runs along the ground
  and bursts up under each enemy in turn (its hit and stun land then), and he hops home.
- **Trunk King, whip combo** (`ThornLash.luau`): a vine whip cracks out from his fist to the enemy
  at the back and lashes it three times, wood chips flying; the third lash is a huge crescent with
  the hit, thorn spikes burst up under it and hold it while it's stunned, and leaves drift down.
- **Scene helpers:** `FighterScene.rise` (a piece rising out of the ground and sinking back),
  `FighterScene.arc` (a piece thrown in an arc, spinning) and the scene's `glitch`.
- **Uploaded:** 45 images (the four Tanks' ultimate pieces).

### Five more ultimates redone (part of step 6, 2026-12-09)

- **Owner's list and concepts:** Death Monger leaps into the air up close and throws the daggers;
  Deathpool teleports to every enemy one by one; Metal Hero fires a beam from his chest; Dr Demise
  brings down a giant green meteor; Mad Robot fires a giant beam from his chest. Each fits what the
  ultimate already does in battle, so the server side is unchanged.
- **Death Monger, Blade Volley** (`DaggerVolley.luau`): he leaps high up close to the enemies with a
  gold streak behind him and, hanging at the top, flings daggers and spears down at them one after
  another, each trailing gold and bursting on its enemy as its hit lands; a ring of light on the
  last, then he drops home.
- **Deathpool, Katana Cyclone** (`KatanaCyclone.luau`): he vanishes in a red and white swirl and
  blinks from enemy to enemy, front to back, in a red streak, popping up beside each one (on the
  ground, then in the air) and slashing it as its hit lands, a big X on the last; then home, where
  he heals as before.
- **Metal Hero, Pulse Barrage** (`PulseBarrage.luau`, new): his jets lift him off the ground with
  thrust rings dropping away, sparks stream into his chest, and a blue beam fires from it into the
  toughest enemy, swelling and blasting it once per hit; then he sets down.
- **Dr Demise, Emerald Hex** (`EmeraldHex.luau`, new): green fire and runes on his raised hands, a
  rune circle opens in the sky and a giant green meteor falls out of it onto the middle of the
  enemies: a pillar of green fire, the ground erupting, a shockwave ring, flying rock, and green
  fire under each enemy as the blast reaches it (its hit).
- **Mad Robot, Annihilation Ray** (`AnnihilationRay.luau`, new): his chest core charges while the
  ground cracks and rocks lift around him, then a giant red beam blasts from his chest into the
  toughest enemy, flickering as it holds, with a huge explosion (the hit), cracks under the enemy
  and smaller explosions until it dies down.
- Metal Hero, Dr Demise and Mad Robot had no animation before (only the general flash); their comic
  words are ZZZAP!, KA-BOOOM! and VRAAAAM!. `FighterScene.fromFeet` places a point on a pose from
  its feet in hero heights (a chest, a hand).
- **Uploaded:** 49 images (these five heroes' ultimate pieces).

### Oracle, Panther Hero, Red Witch and Sorcerer Hero ultimates redone (part of step 6, 2026-12-09)

- **Owner's list:**
  - Oracle is a Support, so his ultimate should buff the team.
  - Panther Hero goes up close to each enemy and claws them one by one.
  - Red Witch opens a huge portal.
  - Sorcerer Hero's ultimate showed a burn on his teammates. It should be a star or a glow instead.
- **Owner's choices:**
  - Oracle: power and protection together.
  - Red Witch: every enemy on the screen.
  - Panther Hero: every enemy in the line.
- **Rules changed:**
  - **Oracle:** Mind Gem Beam (8x on the enemy with the most HP) became **Radiant Aegis**. For 6
    seconds the team deals 1.3x damage and takes 0.7x. It sets both the boost and the shield, so it
    shows both events, `TeamBoost` and `TeamShield`.
  - **Red Witch:** Chaos Hex (6x and a 2.5-second stun on the enemy at the back) became **Chaos
    Portal**: 3x her attack and a 2-second stun on every enemy on the screen. Like Tendril Eruption and Time Rift, it also reaches enemies still
    walking in.
  - **Panther Hero:** Kinetic Burst went from 4.5x on the enemies at the front to 3.5x on every enemy
    in the line. The other heroes still get 20 energy.
  - **Sorcerer Hero:** Time Loop is unchanged in battle; only its look changed.
  - The kinds `MindBeam` and `ChaosHex` are gone, along with `MindBeam.luau`. The Heroes-menu
    descriptions (`HeroStats`) follow the new rules.
- **Oracle, Radiant Aegis** (`RadiantAegis.luau`, new; word SHINE ON!):
  - Sparks of light stream into the gem on his forehead, and a beam shoots up from it into a golden
    halo that opens over the team.
  - A column of light comes down from the halo onto each hero, back to front, with a flash, a ring on
    the ground, a shield badge floating up and falling sparkles.
  - Every hero then gets a golden dome and a glyph under their feet for as long as it lasts.
  - `FighterView.setShield` takes a transparency for the dome. Oracle's is 0.72, so the heroes stay
    clearly visible under his paler dome.
- **Panther Hero, Kinetic Burst** (`KineticBurst.luau`, rewritten; word VRRRMM!):
  - A purple ring closes in at his feet with chevrons.
  - He dashes to each enemy in turn, front to back, leaving purple afterimages and a streak, and
    claws it as its hit lands. The claw marks change from enemy to enemy, and there's a big X on the
    last one.
  - Then he hops home and releases the energy in a spiky ring, with sparks flying to each teammate.
- **Red Witch, Chaos Portal** (`ChaosPortal.luau`, new; word RRRIIIP!):
  - Chaos swirls at her hand, and she flings a ball of it into the sky.
  - A huge red portal tears open there over a spinning sigil, and the screen tints red.
  - Chaos lightning strikes from the portal into each enemy, front to back, as its hit and stun land.
  - The portal then collapses in a flash.
- **Sorcerer Hero, Time Loop** (`TimeLoop.luau`): the flame pillar on each hero was replaced by a
  glowing star that grows and turns, with sparkles rising. The rings, the portal and the mandala
  stay.
- **Pieces:** Oracle and Red Witch got new pieces from their sheets. Sorcerer Hero lost his pillar
  and got the glow and sparkles. The portal is cut at 3.8 hero heights so it fills the sky behind
  the enemies.
- **Uploaded:** 35 images: 34 pieces, then the portal again at its bigger size.
- **Tested in Studio** (owned-everything test save, team Panther Hero, Red Witch, Oracle, Sorcerer
  Hero):
  - **Radiant Aegis:** the beam, the halo, a column on each hero, then the domes and glyphs.
  - **Chaos Portal:** the fireball, the portal, the red tint and the bolts. Three enemies were hit and
    stunned, then the collapse.
  - **Time Loop:** rings, star glows and sparkles, with no flame.
  - **Kinetic Burst:** with three enemies in their places, he dashed through all three (969, 1027,
    1027) and was home about half a second later. Like every ultimate apart from the "whole screen"
    ones, it only reaches enemies that have reached their places. When it fires early in a wave, it
    claws just the ones there.

### Agent Hero, Akoya, Beasto and Cold Soldier ultimates redone (part of step 6, 2026-12-09)

The first batch directed by Codex (`gpt-6.2-sol`, high): it wrote each concept from the hero's sheet
and Claude built it as written. The brief is `build/codex-batch4-brief.md` and Codex's answer is
`build/codex-batch4.md`.

- **Owner's list:** the four Fighters with no notes, so the rules stay and only the looks change.
- **Agent Hero, Shock Chain** (`ShockChain.luau`, rewritten; word KZZ-TAK!):
  - Glints slide down her crossed batons, and current forks where they cross.
  - She hops in and taps the front enemy with her lead baton (its hit and stun).
  - Two lines of current then close a circuit down the line, one at the shoulders and one at the
    hips, with a bright pin riding each growing end. Each enemy's hit and stun land as the pins
    reach it, with a flash on its body and a mark at its feet.
  - On the last contact every link flares, then they collapse, and she hops home.
  - An electric clamp (`stuck`) stays on each stunned enemy for as long as the stun lasts.
- **Akoya, Spear Storm** (`SpearStorm.luau`, rewritten; word SHHK-KLANG!):
  - A glint runs up her spear and gold gathers under her heel, then she steps into reach.
  - Five thrusts: two measured ones, then three fast jabs (low, level, high). Each is its own hit,
    with its own silver thrust shape and a gold spark.
  - Each thrust leaves a gold blade behind her grip, so a five-blade fan opens behind her.
  - The fan folds into one line and she drives the finisher through (the impact), with a gold bloom
    behind the enemy.
  - When the front enemy falls, she steps on to the next one.
- **Beasto, Bounding Fury** (`BoundingFury.luau`, rewritten; word RRRAWR!):
  - Hooks flex at his paws and a ring tightens at his feet as he launches.
  - He bounds onto each enemy, front to back, high and low in turn. On each landing, two blue
    crescents close in from either side like paws catching it (its hit), with a flash and dust
    kicked back.
  - The last bound is the highest: its hooks open wider and a spiked rim bursts round his feet (the
    impact).
  - Codex made it clearly unlike Kinetic Burst, which has the same rule: it's built on vertical
    leaps and two-paw catches, with no dash and no afterimages.
- **Cold Soldier, Iron Arm Shockwave** (`ArmShockwave.luau`, rewritten; word KLANG-DOOM!):
  - Silver bands lock down his metal arm, shoulder, elbow and knuckles, each with a glint.
  - Two low steps take him in, and he plants his boots with a skid and dust.
  - One punch into the front enemy (the 7x hit and the impact), with a blue-white flash and a broad
    silver blast.
  - Three curved bands then roll on through the line at rib height. The leading one pinches thin as
    it passes through each enemy behind (its 2x hit, with a glint).
- **Pieces:** 30 new pieces, all chosen by Codex from the four sheets.
- **Tested in Studio** on the test save with the four in the team:
  - Shock Chain hit and stunned all six enemies for 1.5 s.
  - Spear Storm landed six hits, moving on to the next enemy as each fell.
  - Bounding Fury hit all six.
  - Iron Arm Shockwave hit 1701 on the front enemy and about 470 on each of the five behind.

### Spider Hero, Deceptive God, Invisible Hero and Nicholas Furios ultimates redone (part of step 6, 2026-12-09)

The second batch directed by Codex (`gpt-6.2-sol`, high): it wrote each concept from the hero's sheet
and Claude built it as written. The brief is `build/codex-batch5-brief.md` and Codex's answer is
`build/codex-batch5.md`.

- **Owner's list:** Spider Hero (Fighter, no note), and three Supports noted "supports needs team
  effects, not offensive abilities": Deceptive God, Empathy Alien and Invisible Hero. The owner then
  swapped Empathy Alien for Nicholas Furios, who also gets a team effect instead of his missiles.
- **Rule changes** (the owner picked each one):

  | Hero | Before | Now |
  |---|---|---|
  | Spider Hero, Web Barrage | 1.5x to every enemy, stunned 2.5 s | unchanged |
  | Deceptive God, Trickster's Mirage | 1.8x to every enemy, stunned 2 s | no damage; for 5 s every enemy attack on a hero has a 40% chance to hit an illusion and miss (MISS shows) |
  | Invisible Hero, Force Bubbles | every enemy in reach stuck 3 s | no damage; every living hero gets a bubble that soaks damage up to 25% of their max HP, for up to 6 s, and pops when used up |
  | Nicholas Furios, Orbital Strike -> **Field Orders** | 5 hits of 2x on random enemies; the others get 15 energy | no damage; for 6 s every hero attacks 1.5x as fast; the others still get 15 energy |

  - Codex named Nick's new ultimate. The kind `OrbitalStrike` is gone (now `FieldOrders`), along
    with `OrbitalStrike.luau`.
  - **New battle state** (`BattleSim`): the battle's `dodgeTimer`/`dodgeChance` and
    `hasteTimer`/`hasteRate`, and each fighter's `barrier`/`barrierMax`/`barrierTimer`. The dodge
    roll comes first in `dealDamage` and leaves ultimates alone; the bubble soaks after Shield
    Wall's cut. The haste speeds up the heroes' attack timers, which only run while an enemy is in
    reach, like everyone's.
  - **New events** (`BattleTypes`): `TeamDodge`, `TeamHaste`, `Miss` (an attack hit an illusion)
    and `Barrier` (a bubble went up, soaked a hit, or popped; `blocked` when it soaked the whole
    hit, which then has no `Hit`).
  - The Heroes-menu descriptions (`HeroStats`) follow the new rules.
- **Art that stays on the heroes** (`FighterView`, from Codex's notes):
  - **Decoys** (`setDecoy`, `decoyMiss`): a pale green copy of each hero's idle pose slides out
    beside them, a little forward and higher, swaying. On a miss it slips toward the attacker, folds
    away with a wink and MISS, then forms again.
  - **Bubbles** (`setBubble`, `squeezeBubble`, `popBubble`): a round shell that breathes, dents and
    flares on each soaked hit, and pops into four rim arcs when it breaks or runs out.
  - **Receivers** (`setReceiver`, `pingReceiver`): three cyan arcs at each hero's back shoulder,
    lit in turn, sweeping bright with each of that hero's attacks.
  - Spider Hero's binding sits on the enemy's hips (`setStunned` takes a place), cinches on, and
    flexes and collapses when the stun ends.
- **Spider Hero, Web Barrage** (`WebBarrage.luau`, rewritten; word THWIP-THWIP!):
  - Glints and web loops tighten at his wrists. He leaps and fires a towline that catches on a
    knot high over the enemy line, then swings along it, front to back.
  - At each enemy a web dart hits its hips (its hit and stun), the binding cinches on and a web
    pins flat under its feet.
  - At the last one he dips and kicks a crossband into the binding, and a broad web stamp snaps
    open on the floor (the impact). He reels in the line and springs home.
- **Deceptive God, Trickster's Mirage** (`Mirage.luau`, rewritten; word NOW YOU SEE ME!):
  - A gold diamond spins up on his staff gem, slides to his open palm and opens wide.
  - A green veil sweeps along the team, back to front, its reflection skimming the floor.
  - The veil breaks into curls as the decoys slide out; each winks, and the diamond flashes (the
    impact) and narrows away.
- **Invisible Hero, Force Bubbles** (`ForceBubbles.luau`, rewritten; word BLOOP!):
  - A film grows at each palm. They meet at her emblem and stretch into a broad lens with its
    reflection on the floor.
  - She pinches a seed off the lens for each living hero. They float out on shallow arcs, the
    farthest first, all arriving together, and snap into the bubbles (the impact).
  - The lens flattens and goes back into her palms.
- **Nicholas Furios, Field Orders** (`FieldOrders.luau`, new; word MOVE OUT!):
  - Signal arcs light at his radio and his ID card slides up over him.
  - The radio checks in with each living hero, back to front: a cyan fan over their shoulder and an
    echo along the floor.
  - On the order (the impact) every receiver lights up, and a small card rises over each teammate
    as they get their energy.
- **Pieces:** 25 new pieces, all chosen by Codex from the four sheets.
- **Tested in Studio** on the test save with the four in the team:
  - **Web Barrage:** hit and stunned every enemy in its place in order (3 in one run, 5 in another),
    with the towline, pins, stamp and bindings.
  - **Trickster's Mirage:** 10 of 21 enemy attacks missed in a server-side sample (48%; the rule is
    40%), and MISS showed on the decoys in play.
  - **Force Bubbles:** bubbles of 25% max HP on each living hero. Hits were soaked whole, one broke
    through when the bubble ran out (it took 78, the hero 6), and the bubbles popped at 6 s.
  - **Field Orders:** the other heroes got their 15 energy, and with an enemy in reach the heroes'
    attack timers ran exactly 1.5x as fast.

### Shukri, Stretchy Hero, Arrow Hero and Battle Machine ultimates redone (part of step 6, 2026-12-09)

The third batch directed by Codex (`gpt-6.2-sol`, high). The brief is `build/codex-batch6-brief.md`
and Codex's answer `build/codex-batch6.md`.

- **Owner's list:** Shukri and Stretchy Hero (Supports, both noted "supports needs team effects, not
  offensive abilities"), Arrow Hero and Battle Machine (Range, no note).
- **No rule changes.** Shukri's and Stretchy Hero's ultimates were already team effects (the team
  deals 1.5x damage for 6 s; the team takes half damage for 5 s), so only their looks changed, and
  their looks no longer fire anything at the enemies. Arrow Hero keeps 6x on the front enemy and
  1.5x on each one behind it; Battle Machine keeps three passes of 1.3x along the line.
- **Art that stays on the heroes** (`FighterView`, from Codex's notes):
  - **Pulse Overdrive** (`setBoost` with a meter, `pingBoost`): a lit hex tile under each hero's
    boots, slowly brightening and dimming, and a three-cell power meter over the head. The meter
    flares and a glint crosses it each time that hero lands a boosted hit; when the boost ends the
    meter flattens and the tile fades. Radiant Aegis keeps its glyph.
  - **Elastic Wall** (`setShield` with a brace, `pressBrace`): a see-through blue crescent standing
    in front of each hero, flexing at the top. A hit on the hero presses it back with a flash; when
    the shield ends it folds down and fades. Reactor Barrier keeps its dome.
- **Shukri, Pulse Overdrive** (`PulseOverdrive.luau`, rewritten; word POWER UP!):
  - The lights in her two gauntlets swell in turn inside thin rims, then glide down and meet
    between her boots, where a big purple disc opens on the floor.
  - A scan light runs along the team's feet to the front, unfolding a hex tile under each hero.
  - All the tiles light together and the meters rise over the heads with a glint (the impact). Her
    disc shrinks back and her gauntlets wink out.
- **Stretchy Hero, Elastic Wall** (`ElasticWall.luau`, rewritten; word BOING!):
  - His palms light and two straps of blue light draw out of his gloves. They reach past the team
    and pull open a tall crescent in front of the front hero, with a ring flattening under it.
  - The wall bows forward and springs back; the braces spring up on every hero and a shield badge
    flashes in the wall (the impact).
  - The wall folds flat and its tips zip back along the straps into his gloves. The straps follow
    his gloves every frame, because he fights up close and can be walking while he holds the pose.
- **Arrow Hero, Explosive Arrow** (`ExplosiveArrow.luau`, new; word KRAK-BOOM!):
  - A purple glint runs along the drawn arrow to its fire tip and the fuse flares. He lets go (his
    attack pose) and one flaming arrow with a purple streak flies into the front enemy.
  - A big orange blast and smoke (the 6x hit, the impact). Out of the top of the blast a hot
    fragment arcs to each enemy behind, the farther ones higher, landing its 1.5x hit with a small
    flash and a puff. The smoke drifts apart.
- **Battle Machine, Full Arsenal** (`FullArsenal.luau`, new; word BRA-KA-BOOM!):
  - A light circles his shoulder gatling, his forearm muzzles blink and his shoulder racks flash.
  - Pass 1: a gatling bullet with two tracers runs along a low lane through every enemy. Pass 2:
    the near and far forearm cannons take turns, a heavy shell bursting on each chest. Pass 3:
    missiles from the two racks in turn climb, turn over in a puff and dive onto each enemy, the
    first one the biggest fireball (the impact), and smoke settles behind the line.
  - Each enemy's first, second and third hit land in passes 1, 2 and 3.
- **Pieces:** 31 new pieces, all chosen by Codex from the four sheets.
- **Tested in Studio** on the test save with the four in the team:
  - **Explosive Arrow:** 1636 on the front enemy and 471 and 421 on the two behind it, each as its
    fragment arrived.
  - **Full Arsenal:** 14 hits on six enemies across the three passes; enemies that fell after the
    first or second pass weren't fired at again.
  - **Pulse Overdrive:** the tiles and meters went up on all four heroes. The meters flared on
    boosted hits (6 glints in one run: 4 from the boost going up, 2 from hits).
  - **Elastic Wall:** the braces went up on all four heroes and flashed on 7 of the 8 hits that
    landed on shielded heroes in the window. Enemy hits on the team were halved (a Brute's 41 and
    43, against 95 and 96 earlier without it).

### Conqueror, Flame Hero, Galaxy Lord and Green Imp ultimates redone (part of step 6, 2026-12-09)

The fourth batch directed by Codex (`gpt-6.2-sol`, high). The brief is `build/codex-batch7-brief.md`
and Codex's answer `build/codex-batch7.md`.

- **Owner's list:** four Range heroes with no notes, so Codex designed each from the sheet. None
  of them had a scene before (a generic flash on every hit).
- **No rule changes.** Time Rift: 3x to every enemy on the screen, stunned 2 s. Fire Tornado: 6
  hits of 1.8x along the line and round again. Twin Blasters: 6 hits of 1.8x on the front enemy.
  Pumpkin Bombs: 6 hits of 2.1x on random enemies.
- **Art that stays on the enemies:** Time Rift's frozen enemies get a stopped clock off the back
  shoulder with a tick ring behind it (`FighterView.setStunned` with a ring). The ring ticks into
  line as the stun starts; when it ends the ring turns a quarter on and both shrink away.
- **Conqueror, Time Rift** (`TimeRift.luau`; word KRR-TICK!):
  - Floating at home, his belt light swells and glints climb to his palms while a tick ring turns
    and tightens at his forward palm.
  - A cyan cursor with a violet echo leaves his palm, goes up over the team and passes over each
    enemy front to back.
  - Under each enemy a blue oval opens on the floor and two upright rift edges pull apart behind
    it, then snap shut on its hit and stun, with a flash (the front one the biggest: the impact).
  - The cursor runs on past the line and folds into a glint; the light sinks back into his belt.
- **Flame Hero, Fire Tornado** (`FireTornado.luau`; word FWOORL!):
  - He hops straight up with his arms flung up; sparks from his hands feed a spinning coil over
    his head, which sails over the team and comes down on the first enemy as a small funnel.
  - One tornado makes all six hits: its tip plants at each enemy's feet, squashing and springing
    back, with a curl of fire at the shins, a flash on the ribs and a hot footprint.
  - Going down the line it's towed along the floor; going back to the front it shrinks and lifts
    over the line; on the same enemy twice it bounces up and plants again.
  - The last hit opens the full tornado, its crown flaring, with a ring of fire (the impact); then
    its tip pulls up as it squeezes away and three wisps peel off.
- **Galaxy Lord, Twin Blasters** (`TwinBlasters.luau`; word KA-CHAK!):
  - Blue and amber charge at his two barrels, then three pairs of shots, the pose kicking back
    with each.
  - The upper gun's blue bolt climbs over the team's heads and hooks down into the enemy's
    shoulder with a blue splash; the lower gun's amber slug runs along the floor at the team's
    boots and hooks up into its ribs, sparks kicking down and a blue ripple on the floor.
  - The last slug is bigger, kicks harder and bursts in a plasma bloom (the impact). Smoke slips
    back from the lower barrel.
- **Green Imp, Pumpkin Bombs** (`PumpkinBombs.luau`; word KRA-KOOM!):
  - On his glider he lifts off and rocks back, a green jet wash flickering under it.
  - Two handfuls of three throws, the glider's nose dipping each time. Each pumpkin tumbles over
    the team, rights itself and plants at its enemy's toes with a skid, blinks twice and blows up
    in a yellow flash and an orange blast, smoke rolling away behind the enemy.
  - The last is the big jagged blast (the impact). A second or third pumpkin on one enemy plants
    beside the first.
- **Pieces:** 38 new pieces, all chosen by Codex from the four sheets.
- **Tested in Studio** on the test save with the four in the team:
  - **Time Rift:** all five enemies on the screen were hit, including two still walking in; the one
    that survived (a Brute) got the stopped clock, which went away when its stun ended 2 s later.
  - **Fire Tornado:** six hits along three enemies and round again, the funnel planting on each.
  - **Twin Blasters:** shots in both lanes seen. An enemy that has walked up to the team gets the
    shots straight in, with no lanes to run.
  - **Pumpkin Bombs:** six bombs on four enemies, two of them on the same Drone, planted side by
    side.

### Sharper heroes: the pixel grid grew from 360 to 1080 (2026-12-09)

- **Why:** the owner found every hero blurry in game, Hellene most of all, though the sheets are
  sharp. The 640×360 grid made a hero 60 pixels tall, so the cut kept only about a quarter of each
  sheet's detail (Conqueror 18%); thin lines and faces averaged into mush. The owner chose a hero
  180 pixels tall (screen 1080) over 90 (screen 540) after a side-by-side.
- **What changed:**
  - `pixelGrid` is now 1080/180, and every battle image was cut and uploaded again (550 images).
  - Insect Man and Trunk King have poses too big for one 1024-pixel image, so a fighter's frames can
    now spread over several images.
  - The boss Demise has no source sheet any more, so its old cut was blown up 3x, pixel for pixel; it
    looks blockier than the rest until a new sheet comes. The New York background is the same
    640×360 picture as before.
  - The hero cards bar is a sixth of the screen, as before, now written so it doesn't depend on the
    grid.
  - On screens under 1080 tall the battle images are smoothed instead of blocky, because they have
    to shrink there.

### Hellene, Laser Eye, Mind Professor and Professor Magnet ultimates redone (part of step 6, 2026-12-09)

The fifth batch directed by Codex (`gpt-6.2-sol`, high). The brief is `build/codex-batch8-brief.md`
and Codex's answer `build/codex-batch8.md`.

- **Owner's list:** four Range heroes with no notes, so Codex designed each from the sheet. None
  of them had a scene before (a generic flash on every hit). The owner also said Hellene's model
  wasn't good: she was too small, because her tall headdress counted toward her height. She's
  now drawn 1.3 times bigger (`displayScale` 1.3), so her body matches the other heroes and the
  headdress stands above them.
- **No rule changes.** Blade Field: 4x to every enemy on the screen. Optic Blast: 3x to every
  enemy. Mind Lock: 1.5x to every enemy, stunned 3 s. Iron Sphere: 4x to the enemies at the front,
  stunned 1.5 s.
- **Art that stays on the enemies:** Mind Lock's stunned enemies get a glowing brain over their
  heads, clear of the name and HP bar, breathing slowly; when the stun ends it narrows, lifts
  and fades. Iron Sphere's get two steel plates pinned at their boots over a violet ring that
  pulses; when it ends the ring pinches out and the plates spring away. `FighterView.setStunned`
  now takes one stun-art table (a web, Web Barrage's binding, Time Rift's clock, the brain or the
  weights) instead of separate arguments.
- **Hellene, Blade Field** (`BladeField.luau`; word SHRRAANG!):
  - She floats up with light in her palms while a fan of blades opens behind her headdress.
  - The fan folds as her palm sends a green glint over the team; it becomes a black sword that
    turns point-down and plants at the front of the enemy line.
  - A dark seam runs under the line; under each enemy, front to back, a green ring lights and a
    row of swords rises out of the floor (its hit), with a green flash at its shins. The last is
    the tall row with the ring flared wide (the impact).
  - The rows sink back to front, the sword folds into a glint and she comes down.
- **Laser Eye, Optic Blast** (`OpticBlast.luau`; word VZIP-KRAK!):
  - Hand at his visor, a glint runs to the lens, a red ring tightens onto it and the ruby light
    squeezes to a slit.
  - The slit fires one length of beam (a tail, a white core and an arrow head) that shears off the
    visor, rocking him back, and drives through the line in a straight line.
  - As its head passes each enemy (its hit) the beam pinches thin and opens again, ripples run
    off, a hollow red ring opens and red light flicks across the floor. The last pops a white
    star (the impact). The beam draws its tail in and pinches out; the slit closes into a glint.
- **Mind Professor, Mind Lock** (`MindLock.luau`; word NNNG-KT!):
  - Eyes shut, glints pulse at his fingertips and slide together over his eyes while an ellipse
    behind his head tips upright.
  - It opens into a violet wave of three arcs that spreads as it crosses to the enemies. As its
    edge passes each forehead (its hit and stun) a jagged thought wave shows there and goes
    flat, and the brain rises out of it. The first contact blooms violet (the impact).
  - The arcs peel up and fade, and the glints go back into his fingertips.
- **Professor Magnet, Iron Sphere** (`IronSphere.luau`; word KLANG-GNNK!):
  - His palms light and pull scrap in from above and below his hands; it packs into a bundle, a
    small ball and then the spinning scrap sphere.
  - He hoists it over the team to hang over the front enemies, a violet field ring turning behind
    it, then reverses its spin and it flattens into a disc that feeds two plates out over each
    enemy, and pinches out.
  - The plates drop onto each enemy's boots in turn (its hit and stun): a big violet flare on the
    front one (the impact), a spark on the others.
- **Pieces:** 41 new pieces, all chosen by Codex from the four sheets, and Hellene's body sheet and
  attack effects cut again at her new size.
- **Tested in Studio** on the test save with the four in the team:
  - **Blade Field:** six enemies hit, the sword rows rising under each.
  - **Optic Blast:** four to six enemies hit along one straight beam.
  - **Mind Lock:** four enemies hit and three stunned for 3 s, each with the brain over its head.
  - **Iron Sphere:** five enemies hit and the Brute stunned, with the plates and ring at its boots
    until it died.

### Red Skeleton, Rocket Vermin, Storm Mutant and Winged Hero ultimates redone (part of step 6, 2026-12-09)

The sixth batch directed by Codex (`gpt-6.2-sol`, high). The brief is `build/codex-batch9-brief.md`
and Codex's answer `build/codex-batch9.md`. Built on the new 1080-pixel grid, so the pieces are cut
three times finer than the earlier batches' first cuts.

- **Owner's list:** four Range heroes by name and ultimate (Cube Surge, Grenade Barrage, Thunder
  Squall, Wing Storm), with no notes, so Codex designed each from the sheet. None of them had a
  scene before (a generic flash on every hit). Codex kept the names.
- **No rule changes.** Cube Surge: 4 hits of 3.5x, each on the enemy with the least HP left.
  Grenade Barrage: 3x to the enemies near the front. Thunder Squall: 7 hits of 1.8x on random
  enemies. Wing Storm: 2.8x to every enemy in reach.
- **Red Skeleton, Cube Surge** (`CubeSurge.luau`; word KLIK-KRACK!):
  - He holds the cube up while three glints rise from his open palm into it and a tilted ring
    turns behind it and tightens.
  - Four times, the cube sheds a copy that swings up over the team and flies above that hit's
    enemy, leaving two echoes. It splits into four small cubes that jump out to a square's corners
    and snap shut on the enemy (its hit), with a white-blue burst, glints kicking back out and a
    blue lattice under its feet. The fourth is the wider square and the impact.
  - The ring pinches into the cube and a last glint drops back into his palm.
- **Rocket Vermin, Grenade Barrage** (`GrenadeBarrage.luau`; word CHUNK-BOOM!):
  - The scope blinks and the launcher's four chambers light one by one. He fires one quad flash
    and squashes down with the kick.
  - One cluster round (a blue core in a spinning orange casing) climbs over the front enemy; the
    casing breaks off in sprays of chips and lets go one grenade per enemy, which slides over the
    line and dives for its enemy's ribs.
  - Front to back each airbursts (its hit), with a flat blue pressure ring underneath and smoke
    rolling off behind. The front one is the heavy airburst with two puffs (the impact). A puff
    slips up from the launcher at the end.
- **Storm Mutant, Thunder Squall** (`ThunderSquall.luau`; word SHHH-KRAK!):
  - She rises with a wind curl spinning at each palm, gold glints passing between her hands and a
    wind spiral opening under her.
  - Seven gusts: each spinning curl, trailed by two wind streaks, arcs over the team (odd ones on a
    low lane, even ones higher and turning the other way), bends down beside its enemy, near side
    then far side, and a gold zigzag cracks sideways into it (its hit) with a star. The wind blows
    on through and a spiral skates under its feet.
  - The last gust is the broad curl with a forked bolt and a big white-gold burst (the impact).
    Her palm curls unravel into streaks and she settles.
- **Winged Hero, Wing Storm** (`WingStorm.luau`; word SKRREE!):
  - He rises with glints running out along his wings and a blue ripple under him. Both pistols
    flash and he dips with one wingbeat.
  - Two white wakes peel off his wing tips and race along two tracks over the enemy line. As
    their crests pass each enemy, two white cuts cross at its ribs (its hit), a gold feather fan
    opens down behind it and a ripple spreads underfoot. The last enemy gets longer cuts, the
    widest fan and a gold burst (the impact).
  - The wakes curl on past the line and fade, and he settles onto a last ripple.
- **Pieces:** 30 new pieces, all chosen by Codex from the four sheets; the old pieces they replace
  are no longer used. Uploaded and recorded (`build/batch9-uploads.json`); the luau step had no
  warnings.
- **Tested in Studio** on the test save with the four in the team:
  - **Cube Surge:** 4 hits on 3 enemies, the weakest finished first and one hit twice, a square
    closing on each.
  - **Grenade Barrage:** four enemies at the front hit, one grenade each. The capture was too
    sparse to show the launch, so it was checked from the client while it played: the chambers,
    the tilted quad flash, the spinning round, the chips and the grenades spreading all showed.
  - **Thunder Squall:** 7 hits on 5 enemies, some twice, each with its own gust and bolt.
  - **Wing Storm:** four enemies in reach hit front to back. The two wakes run 0.25 hero heights
    apart (Codex's spacing), so they overlap and read as one layered crescent.
  - No script errors.

### Step 3 results (2026-12-08)

- **Saving:** each player's save is loaded with ProfileStore when they join and saved every few
  minutes, when they leave and when the server shuts down, locked to one server at a time. If a
  save can't be loaded (Roblox's data service is down, say), the player is kicked with "Your
  progress couldn't be loaded. Please rejoin in a moment." instead of playing on an empty save that
  would overwrite theirs. The server makes every change; the client only gets the numbers it shows.
  Code: `src/ServerScriptService/Server/PlayerData/` (`PlayerDataService` loads and saves,
  `Progress` works out rewards and levels); config and types in
  `src/ReplicatedStorage/Features/PlayerData/`.
- **Starting heroes (a stand-in, replaced in step 5):** a new save owns the current four (Angry Hero,
  Rock Hero, Shield Hero, Symbiote Vigilante) at level 1, and they're its team. The owner's plan: during onboarding
  every player gets 10 free recruits, and those decide their starting team. That replaces the
  stand-in with summoning (step 5) and the first-time flow (step 8).
- **Rewards** (my proposal, owner: "use your numbers"; all in `PlayerDataConfig`):

  | Cleared | Gems | Player XP | XP scrolls |
  |---|---|---|---|
  | A wave | 5 | 10 × the wave number | 1 small |
  | A boss wave (every 10th) | 50 instead of 5 | 10 × the wave number | 1 small, 1 medium |
  | Wave 10, 25, 50, 100 for the first time | +100, +200, +300, +500 | | |

  Going from level n to n + 1 takes 100 × n XP. One run from wave 1 through the wave 30 boss reaches level 10.
- **Coming back:** the battle starts at the save's checkpoint (the wave after the last boss beaten)
  with the saved team, speed and AUTO. A team hero that's no longer in the game is left out; if none
  is left, the starting four fight.
- **HUD:** player level and an XP bar top left, gems top right, "BEST n" beside the wave panel. When
  a wave pays out, "+gems" pops up under the counter, and LEVEL UP! under the level. XP scrolls
  aren't shown yet (Heroes menu, step 4), and hero levels and grades are saved but don't change the
  battle until step 4.
- **Tested in Studio** (API access on, so this used the place's real data store): played to wave 33
  at 3x with AUTO. The wave 30 boss paid +50 gems and LEVEL UP! (level 9 to 10), waves 31 and 32
  +5 each. Then stopped the playtest and started a new one (leaving and rejoining): 595 gems, best
  wave 32, level 10 with the XP bar at 78%, 3x and AUTO came back, and the battle started at wave
  31. No script errors.
- **The owner's own save** in this place now holds that test progress (level 10, 595 gems, best
  wave 32). Players who join later start fresh; see the open question about test saves.

### Step 4 results (2026-12-08)

- **Heroes menu:** the HEROES button under the level panel opens it, and the battle keeps going
  behind it. Code: `src/StarterPlayer/StarterPlayerScripts/Client/Heroes/HeroesMenu.luau`.
  - **Index** (owner: "like a classic index"): every hero in the game, best rarity first, with its
    stars (Rare 3, Epic 4, Legendary 5, Mythic 6) and level. Heroes the player doesn't own yet are
    dark silhouettes with their name and stars, marked LOCKED. The header says COLLECTED n/m.
  - **Team:** four slots, front first. Tap a slot, then a hero you own, to put it there; a hero
    already in the team trades places. Changes apply when the menu closes: if the team or its
    heroes' levels changed, the wave being fought starts over with it and TEAM UPDATED /
    RESTARTING THE WAVE shows (owner's choice). In the break after a cleared wave it starts the
    next wave instead, and after a defeat the checkpoint, as it would anyway. Closing without
    changes doesn't restart anything.
  - **Hero details:** picture, stars and grade (+0 until summoning gives duplicates), rarity and
    class, level and XP bar, HP, attack, attacks per second, crit chance, power, melee or ranged,
    and the ultimate in a few words. LEVEL UP spends XP scrolls; the header shows how many of each
    the player has.
- **Levels** (my numbers; the owner left balancing for later): a small scroll is worth 100 hero XP,
  a medium one 1,000 and a large one 10,000. Going from level n to n + 1 takes 100 × n, up to level
  100. LEVEL UP uses scrolls smallest first, only as many as the next level takes, and XP left over
  stays with the hero. HP and attack are `base × (1 + 0.1 × (level - 1)) × (1 + 0.05 × grade)`;
  attack speed, range and crits don't change. Code: `src/ReplicatedStorage/Features/Heroes/HeroStats.luau`
  and `Progress.levelUpHero`.
- **Power:** a hero's power is a tenth of its HP plus twice its damage per second (crits counted).
  Team power shows under the HEROES button and in the menu.
- **Battle:** heroes fight with their level and grade, and the hero cards show LV n. The stand-in
  boost (every hero ×3.8, `TEST_TEAM_POWER`) stays on top until the balance pass, because the
  owner chose to leave balancing for later ("we still have A ton of heroes to add + leveling
  systems etc."). So levels make the team stronger than before, and new heroes don't get
  wave-reach playtests for now.
- **Saves:** heroes now keep the XP they've gathered toward their next level; saves from step 3 get
  it (0) when they load. The server checks every team it's sent: heroes the player owns, each
  once, and a full team (or every owned hero, for a player with fewer than four).
- **Swapping in a hero from outside the team** waited for summoning (the owner chose not to add a
  developer command for it) and was tested in step 5. Swapping heroes within the team was tested
  here.
- **Tested in Studio:** the menu opened with the index showing Claw Mutant locked, COLLECTED 4/5 and
  team power 1,032. LEVEL UP on Angry Hero took him to level 2 with one small scroll: HP 1,600 to
  1,760, attack 60 to 66, power 257 to 283. Moving Rock Hero to the front and closing the menu
  showed TEAM UPDATED, restarted the wave and put the cards in the new order with their levels.
  After leaving and rejoining, the order and the level were still there. Closing the menu without
  changes didn't restart the wave. No script errors. The owner's save keeps Angry Hero at level 2
  from this test; the team order was put back.

### Step 5 results

- **Summon menu:** a SUMMON button under the gems opens it over the battle, which keeps going. Two
  tabs:
  - **BANNER:** the standard banner with the three best heroes, each rarity's odds, the pity
    counter ("LEGENDARY GUARANTEED IN 4,990 SUMMONS" and a bar), SUMMON x1 (60 gems) and x10 (600
    gems), and SKIP REVEAL. Buttons go grey when the gems don't cover them.
  - **ALL HEROES:** every hero by rarity with its chance (Angry Hero 8.33%, Rock Hero 37.5%...),
    each rarity's chance, and the rules: equal odds within a rarity, empty rarities passing their
    odds on, pity, duplicates and prices.
- **Odds** (owner's choice for rarities with no heroes yet: pass their odds on). The planned odds
  are Rare 79.98%, Epic 15%, Legendary 5%, Mythic 0.02%. A rarity with no heroes yet hands its
  chance to the rarities that have heroes, in proportion, so every summon gives a hero. With
  today's heroes (no Rare or Mythic) that's Epic 75% and Legendary 25%. Once Rare and Mythic heroes
  are added, the planned odds apply by themselves. Every hero of a rarity is equally likely.
- **Pity** (owner: 5,000 like the trailer): every summon adds 1 (an x10 adds 10, the free recruits
  too). The 5,000th summon without a Mythic is a Mythic, and any Mythic, lucky or not, empties the
  counter. While there's no Mythic hero, pity gives the best rarity there is (Legendary now), and the
  menu says so.
- **Duplicates:** a hero the player already has adds a grade, up to +5 (+5% HP and attack each;
  since 2026-12-22 +3% for a Legendary and +2% for a Mythic or rarer, `HeroStats.GRADE_BONUS`).
  After +5 it was sold for 20 gems; since 2026-12-29 it gives 5 to 20 gems by its rarity, and
  a Mythic a mythic token too (see "Summoning" above).
- **Free recruits** (owner: build them now): a new save starts with no heroes and opens on a
  welcome screen: WELCOME, HERO! / 10 FREE RECRUITS / RECRUIT!. That's one free x10 that always gives
  at least 4 different heroes (when a summon is needed for that, it skips heroes already
  recruited), and the 4 most powerful become the team, tanks in front and ranged heroes at the back.
  The battle starts when the reveal closes. Saves from before step 5 already have heroes and skip
  this. The stand-in starting team is gone.
- **Reveal:** light rays turn behind one card at a time. The card pops in, flips, and shows the
  hero's picture, name and stars, with NEW!, GRADE +n or +20 GEMS. A Legendary or Mythic card
  shakes and glows in its color first (and the rays turn that color), then flips with a flash and
  LEGENDARY! or MYTHIC! under the card. A pity summon is marked GUARANTEED. Tap for the next card,
  or SKIP. After an x10 (or with SKIP REVEAL on), all the results show at once with OK. The free
  recruits' results mark the team heroes TEAM.
- **Grades in battle:** closing the Summon menu sends the team to the server like the Heroes menu
  does. If a team hero got a grade, the wave restarts with TEAM UPDATED, the same rule as levels.
- **Server and saves:** the server does every roll (`src/ServerScriptService/Server/Summon/`:
  `Summoning` works out summons on plain save data, `SummonService` takes requests on the Summon
  remote). It checks the price, and a request it can't do gets "Refused". The save gains the pity
  counter and a summon log: the latest 200 summons (an x10 is one entry) with the time, kind,
  gems, heroes and what each did, so a support question can be checked. The numbers are in
  `src/ReplicatedStorage/Features/Summon/SummonConfig.luau`; the odds the server rolls and the
  odds page shows come from the same `SummonOdds`.
- **Odds test** (1,000,000 rolls each): with today's heroes, Epic 75.00% and Legendary 25.00%
  (chi-square 3.94 over the five heroes, 4 degrees of freedom: a normal result). With stand-in Rare
  and Mythic heroes added for the test only: Rare 79.98%, Epic 15.02%, Legendary 4.99%, Mythic
  0.0194% (194 against 200 expected), all within 1 standard deviation.
- **Logic tests** (on test saves, 26 checks, all pass): prices; refusing 59 and 599 gems and an
  x5; pity at 5,000 and its reset; the 1st copy NEW, the 2nd to 6th +1 grade each, the 7th sold for
  20 gems; the log trimmed to 200; the free recruits only once, and 10,000 simulated new players
  all got at least 4 different heroes and a full team.
- **Tested in Studio** on a separate test store (`SummonTest_20261209`, with 5,000 starting gems,
  set in Studio only and undone after, so the owner's save wasn't touched): the welcome screen
  showed and the battle waited. RECRUIT revealed 10 cards (Symbiote Vigilante up to +3, Rock Hero
  up to +3, then Claw Mutant and Angry Hero as the 9th and 10th, which the 4-different rule made
  new). The battle started with the best four. After rejoining it went straight to battle. x1 cost
  60 gems and showed GRADE +4. An x10 with SKIP REVEAL showed all 10 with Shield Hero NEW! and three
  Rock Heroes past +5 sold. Closing the menu restarted the wave with TEAM UPDATED (team power
  1,130 to 1,196). Putting Shield Hero into slot 4 from the Heroes menu worked. A Legendary showed
  its shake, glow and LEGENDARY!. The pity counter read 4,978 after 22 summons. No script errors.
- **Shared menu pieces:** the colors, labels, buttons and hero pictures the menus are built from
  moved to `Client/UI/MenuKit.luau`, used by the Heroes menu, the Summon menu and the reveal.

### Origins (a first-release system, built early on 2026-12-10)

- **Built:** the ring from "Origins" above, with the owner's sorting.
  - `src/ReplicatedStorage/Features/Origins/Origins.luau` holds the ring, who beats whom, the 2x and
    half numbers (`STRONG_DAMAGE`, `WEAK_DAMAGE`) and each origin's color.
  - Every one of the 54 heroes has its origin in `HeroDefinitions` (Tech 11, Mutant 8, Skill 13,
    Science 8, Mystic 4, Cosmic 10).
  - Enemies can have one (`origin` in `EnemyDefinitions`), but the Infinite henchmen and Demise have
    none yet: they aren't on the owner's sheets, and origins don't count in Infinite anyway.
    A fighter with no origin is even with everyone.
- **In battle:** a hit whose origin beats the target's deals 2x, and one whose origin loses deals
  half. This applies to every hit: attacks, ultimates and splash. It's worked out after the Mirage
  miss and before the team boost, rounded, never below 1.
  - Whether origins count is set per battle (`BattleSim.new`'s `origins`). BattleService makes
    Infinite battles with it off (owner, 2026-12-10); the modes still to come turn it on.
  - The snapshot tells the client (`origins`), and a Hit carries `matchup` ("Strong" or "Weak") when
    it counted.
- **On screen:**
  - The origin icon is on the hero cards in battle (after the class icon), the team slots and hero
    tiles in the Heroes menu (under the class icon), the dossier picture's corner, and a new ORIGIN
    column in the hero's details (CLASS | ORIGIN | RANGE | GRADE).
  - Tapping the dossier's or the details' origin opens the ring (`Client/UI/OriginRing.luau`). The
    six icons sit around it with arrows. The picked origin is gold, with a green arrow to the one it
    beats and a red one from the one that beats it, and the middle says BEATS and WEAK TO. The
    footer gives the 2x and half rule and says origins don't count in Infinite. Tapping another
    icon shows that one.
  - Where origins count, each fighter's origin shows left of its HP bar. A Strong hit's number is
    big with a red STRONG! above it; a Weak hit's is small and grey with WEAK.
- **Proposals of mine (the owner decides):** the six icons (`tools/ui/make_icons.py`: chip, helix,
  shuriken, flask, eye, ringed planet), the ring window, the STRONG!/WEAK numbers, and leaving the
  Infinite enemies without origins.
- **Tested in Studio** on the Studio test save:
  - The ring matches the owner's list: each origin has 1 strong, 1 weak and 4 even matchups.
  - The same battle (same seed) with origins on and off hit for the same damage where the matchup
    was even, and 2x or half where it wasn't (658 to 1,316, 417 to 209, 30 to 15), with no
    mismatches. With origins off, no hit had a matchup.
  - Infinite in Play showed no origin icons over HP bars and no STRONG/WEAK.
  - One playtest with origins on and the henchmen given test origins, both undone after (Brute
    Tech, Demise Mutant, Drone Skill, Thug Science), showed the HP-bar icons, STRONG! 646 and a grey
    WEAK 124.
  - In the menus: the icons are on every card, the ring opens from the dossier and from the
    details (over the details), switching and closing work. The side names first overlapped their
    icons and now sit beside them.
  - No script errors.

### Rarities (the owner's sheet, built 2026-12-10)

- **The owner's sheet** sorts every character by origin into six rarities, worst to best: Rare 3★,
  Epic 4★, Legendary 5★, Mythic 6★, Secret 7★ and Divine (🌌). The heroes' rarities were placeholders
  until now. The heroes, by their names in the game:

  | Origin | Rare | Epic | Legendary | Mythic | Secret | Divine |
  |---|---|---|---|---|---|---|
  | Cosmic | Trunk, Invisible Warrior | Symbiote Vigilante | Star Hero, Trunk King | Conqueror, Hellene, Thunder Hero | God Killer | Gauntlet Titan |
  | Tech | Rocket Vermin, Red Skeleton, Galaxy Lord | Insect Man, Shukri, Battle Machine | Green Imp, Metal Hero, Giant Buster | Oracle, Mad Robot | | |
  | Mutant | Beasto | Deathpool | Claw Mutant, Steel Mutant, Laser Eye | Storm Mutant | Professor Magnet, Mind Professor | |
  | Skill | Agent Hero, Akoya, Arrow Hero, Nicholas Furios, Dare Demon, Mpaku | Death Monger, Cold Soldier, Winged Hero, Empathy Alien | Panther Hero, Stone Giant | Ring Hero | | |
  | Science | | Shield Hero, Speedy Silver | Spider Hero, Flame Hero, Stretchy Hero, Rock Hero | Angry Hero, Invisible Hero | | |
  | Mystic | | | Deceptive God | Sorcerer Hero | Dr Demise, Red Witch | |

  That's Rare 12, Epic 11, Legendary 15, Mythic 10, Secret 5 and Divine 1: all 54 heroes.
- **Villain sheets on the owner's sheet:** it also rates 22 characters that aren't playable heroes.
  They are written down here and not used in code; if one becomes a hero, it takes this rarity (see
  the open question about the Bosses sheets).
  - Cosmic: Corve Glavius, Cull Obsi, Proxima Night (Epic); Metal Surfer (Mythic); Symbiote Father
    (Divine).
  - Tech: Condor, Zapper (Rare); Enigma, Hob Imp (Epic); Dr Squid, Senti Robot (Legendary); Infinity
    Mad Robot (Divine).
  - Skill: Cowseye, Cross Skeleton (Rare); Jobmaster, Bosspin (Epic).
  - Science: Stinger, Rino (Rare); Gravelman, Mister Positive (Epic); Electric (Legendary).
  - Mystic: Ebony Mao (Legendary).
- **Built:**
  - `HeroDefinitions`: the `Rarity` type has Secret and Divine, and every hero has the sheet's
    rarity. `HeroStats.STARS` gives Secret and Divine 7 stars (`MAX_STARS` 7).
  - Summons (`SummonConfig`): Secret 0.005% and Divine 0.001%, taken from Rare's share, which is
    79.974% now (owner: "rarer than Mythic"; the numbers can change in the balance pass). Every
    rarity has heroes now, so the planned odds apply as they are and no rarity passes its odds on.
  - Pity still gives a Mythic (owner). `SummonConfig.PITY_RARITY` says which rarity, and
    `SummonOdds.pityRarity` (in place of the old best-rarity rule, which would have picked Divine)
    falls back to the best rarity below it only if it has no heroes. Any Mythic empties the
    counter; a Secret or Divine doesn't (my choice: they don't make a Mythic any closer).
  - Rarity doesn't change stats: it only sets the stars and the summon odds. But with Rare and
    Mythic heroes in, 80% of summons now give a Rare, including a new player's free recruits.
- **On screen:**
  - Star rows are built for 7. A 7-star row's stars are narrower so the row keeps its width; rows of
    3 to 6 stars look as before (`MenuKit.showStars`, `MenuKit.starWidth`). Divine's stars are a
    violet galaxy star (`UiIcons.DivineStar`, `icon_star_divine` in `tools/ui/make_icons.py`).
    This covers the battle cards, the Heroes menu (tiles, team slots, dossier, details), the
    banner, DROP RATES and the reveal.
  - Colors: Secret green, Divine cyan (`MenuKit.RARITY_COLORS`, `SuperheroTheme.COLORS.Rarity`).
  - The Heroes menu's rarity filter has DIVINE and SECRET; the index sorts them first.
  - The banner's rate chips shrink to fit six. DROP RATES lists Divine and Secret first, with their
    stars.
  - The reveal gives Secret and Divine the big reveal (the shake, the glow and the silhouette), with
    SECRET FILE UNSEALED!! or DIVINE LIGHT DESCENDS!! before the hero and SECRET!!! or DIVINE!!!!
    over it.
- **Proposals of mine (the owner decides):** the Secret and Divine colors, the galaxy star, the
  reveal callouts, and pity not resetting on a Secret or Divine.
- **Tested in Studio:**
  - Logic on the server, on a made-up save (9 checks, all pass): the odds add up to 1 and are the
    planned ones; 12/11/15/10/5/1 heroes per rarity; all 54 can be summoned; the 5,000th summon gave
    a Mythic (Thunder Hero), marked as pity, and emptied the counter; every Mythic in 300,000 summons
    emptied it, and the 8 Secrets and 5 Divines didn't.
  - 3,000,000 rolls: Rare 2,399,171 (2,399,220 expected), Epic 449,973 (450,000), Legendary
    150,068 (150,000), Mythic 580 (600), Secret 169 (150), Divine 39 (30). All are within 2
    standard deviations.
  - In Play: the index shows Gauntlet Titan first with 7 galaxy stars, then the Secrets with 7 gold
    stars; the dossier shows the DIVINE badge and 7 galaxy stars. The banner shows six rate chips,
    and DROP RATES shows Divine 0.001% and Secret 0.005% with Gauntlet Titan and the five Secrets
    at 0.001% each.
  - A reveal of Gauntlet Titan and God Killer, played on the screen only (no summon was sent and the
    save didn't change): DIVINE!!!! with 7 galaxy stars and a cyan rift, SECRET!!! in green with 7
    stars, and the results with both 7-star rows fitting. The callouts before each hero weren't
    caught on a screenshot.
  - Not checked on screen: the hero details and the battle cards with 7 stars (the playtest window
    closed). They use the same star code as the dossier.
  - No script errors.

### Pets: the owner's 25 (2026-12-10)

- **The pets:** the owner made 25 pet sheets (`src/assets/Pets/`), each with three poses and its
  effects, and gave each a rarity. The owner left their roles to me: each is Attack, Defense or
  Support, chosen from what the pet is and what its effects show.

  | Rarity | Attack | Defense | Support |
  |---|---|---|---|
  | Rare | Ant Tony, Ground | Toofs | Pizza Dog, Lila |
  | Epic | Morris, Toothlasher | Batty, Invincible Dog | Toothhustler |
  | Legendary | Jeffy, Locked | Baby Trunk, Cosmoze | Alliloki, Locky |
  | Mythic | Geese, Fenris, Hell Dino | Behemoth | Throggy |
  | Secret | Fon Fong Fan | Grand Protector | |
  | Divine | Allyoth | | Phoenix |

  That's 11 Attack, 7 Defense and 7 Support. Every rarity from Rare to Mythic has all three, so any
  egg can give any kind.
- **What a role gives:** Attack pets make the team hit harder and their skills hit enemies; Defense
  pets make it last longer and their skills shield it; Support pets heal it, charge its ultimates or
  speed it up. Each pet's own passive and skill are in `docs/PETS.md` (owner and Codex, 2026-12-10).
- **Built:** `Pets/PetDefinitions` lists every pet by id with its name, rarity, role and sheet, and
  a line on why it has its role. Nothing reads it yet: eggs, equipping and buffs come with the pet
  system (Update 4).
- **The plan to build them:** `docs/PETS.md`, a playbook like the ultimates' (2026-12-10). The owner
  decided: each pet has its own passive and its own skill, which fires by itself on a cooldown;
  grades D to S rolled at hatching; eggs only drop (boss waves and first-time milestones). Codex
  designed every pet's passive and skill and their look (`docs/PET_CONCEPTS.md`); Claude builds them
  in batches. The owner added `src/assets/Pets/eggs.png`, an egg for each rarity with its effects.

### Pets: step 1, data and rules (2026-12-10)

- **What it is:** the first of the seven steps in `docs/PETS.md`. The owner said to start it after
  reading the plan, which takes its proposals (grades, egg odds, copies, selling) as the starting
  values.
- **Built** (all in `src/ReplicatedStorage/Features/Pets/`; nothing in the game reads them yet):
  - `PetDefinitions`: each of the 25 pets has its passive (team stats at grade S) and its skill: a
    name, a comic word, a cooldown and one or more steps. A step either hits enemies (a target such
    as every enemy in reach, the front one or the one with the most HP; damage times the team's
    average attack; hits; a stun) or helps the team (heal, energy, shield, damage taken, dodge,
    haste, for some seconds). Cosmoze's shared-out shield and Phoenix's revive have fields of their
    own. Each skill has a sentence with a slot for each number, for the menus. All of it is Codex's
    design, as summed up in "The 25 pets" in `docs/PETS.md`.
  - `PetConfig`: the grade bands (S from 90% quality, A 70%, B 45%, C 20%, D below), a pet's
    strength at the worst quality (half), the egg odds, an egg per boss wave and per first-time
    milestone (10, 25, 50, 100), HATCH 10, storage 100, and the sell prices.
  - `PetStats`: a pet's strength and grade from its quality, its passive and skill at that quality,
    and the menu text for both ("+3% attack, +1% crit chance"; "3 stings of 0.5x the team's average
    attack on every enemy").
- **My choice:** a grade also scales stuns (Ground's 1.5 s stun is 0.75 s at the worst D), since a
  stun's length is its strength. How long shields and buffs last doesn't scale.
- **Tested in Studio** (in Edit, on the synced modules; no playtest, no save touched): 25 pets, 5
  Rare, 5 Epic, 6 Legendary, 5 Mythic, 2 Secret, 2 Divine; 11 Attack, 7 Defense, 7 Support. Every
  passive spends exactly its rarity's budget. Every skill step is complete (a target, something to
  do, seconds for timed effects). The egg odds add up to 1. The grade bands fall where they should,
  and 1,000,000 rolls gave S 100,284, A 199,394, B 249,633, C 250,680 and D 200,009 (10/20/25/25/20%
  expected). The worst-quality numbers came out as planned (Invincible Dog 0.87x, Toothhustler
  1.195x, Toofs 5% for 6 s, Phoenix's revive halved), and scaling leaves the definitions as they
  are. All 50 skill texts (each pet at S and at D) read correctly, with every number filled in. The
  skills' sums against the budget were checked by hand (Codex's sums, all 25 fit).
- **Next:** step 2, the save, eggs and hatching on the server.

### Pets: step 2, save, eggs and hatching (2026-12-10)

- **What it is:** the second step in `docs/PETS.md`, all on the server. Nothing shows on screen
  yet: the egg on WAVE CLEARED, the Pets menu and the hatch reveal are step 6.
- **The save** (`PlayerDataTypes`, `Progress`): `eggs`, `pets` (each with its own number, which pet
  it is and its quality from 0 to 1), `equippedPet` (0 for none), `nextPetId` and `petLog` (the
  latest 200 hatches and sales, for support questions). Old saves get them empty when they load,
  and an equipped pet the player doesn't own is taken off. The client is told the eggs, pets and
  equipped pet with the rest of its numbers.
- **Eggs** (`Progress.clearWave`): one for every boss wave cleared, and one more the first time
  waves 10, 25, 50 and 100 are cleared (the milestone-gem waves). `WaveRewards` says how many, and
  how many of them were the milestone's.
- **Hatching, equipping, selling** (`Server/Pets/Hatching`, plain data like `Summoning`):
  - Hatch 1 or 10, or as many as there are eggs or room in storage (100). Each egg rolls its rarity
    by the egg odds, then one of that rarity's pets, each equally likely, then its quality. Refused
    with no eggs or no room; eggs are never lost.
  - The player's first pet is equipped straight away (my choice: a new player gets its help
    without opening a menu).
  - Equip any pet the player owns.
  - Sell any number of pets at once for the rarity's gems. Refused, with nothing sold, if any of
    them is the equipped pet, isn't owned or is listed twice. A pet's number is never reused.
- **The remote** (`Server/Pets/PetService`, `Remotes/Pets`): "Hatch" (1 or 10), "Equip" (a pet's
  number) and "Sell" (a list of numbers). It answers "Hatched" with the results (each pet's number,
  id, quality, grade and whether it was equipped), "Equipped", "Sold" with the gems, or "Refused".
  The server checks every value the client sends.
- **Studio test save:** also owns all 25 pets at grade S and starts with 20 eggs.
- **Tested in Studio** (in a playtest on the test save; nothing was kept):
  - Logic on made-up saves (all pass): the new save fields; an equipped pet that isn't owned is
    taken off, and new numbers never repeat an old one; a first run from wave 1 to 100 gives 14
    eggs (2 at waves 10, 50 and 100, 1 at every other boss wave and at wave 25); replaying a boss
    wave gives its egg but not the milestone's again; hatching with no eggs, a wrong count, 10 from
    15 eggs, 10 from 5 eggs, into the last free slot, and with storage full (refused, eggs kept);
    the first pet equipped and the next ones not; equipping a pet the player doesn't own refused;
    selling the equipped pet, one twice, an unknown one or none refused with nothing changed; a
    sale of three giving the right gems and logged; the test save's pets and eggs, given once.
  - 1,000,000 eggs: Rare 550,255 (550,000 expected), Epic 279,700 (280,000), Legendary 130,240
    (130,000), Mythic 34,896 (35,000), Secret 3,985 (4,000), Divine 924 (1,000), all within 3
    standard deviations, and every pet as likely as the others of its rarity.
  - Through the remote from the client: HATCH 10 gave 10 pets from 20 eggs (Alliloki C, equipped,
    Batty A, Toofs B, Pizza Dog D, Ant Tony A, Locked D, Invincible Dog D, Lila S, Ground C, Lila
    S), and the screen's numbers followed (10 eggs, 35 pets). Equip worked; selling Batty and Toofs
    gave 30 gems. A hatch of 3, selling the equipped or an already-sold pet, equipping "abc" or 1.5,
    selling `{"x"}` and an unknown action were all refused.
  - No script errors. The output had a warning about asset 203785492 ("Asset type does not match"),
    which nothing in the repo uses.
- **Next:** step 3, pets in battle on the server (the passive and the skills in `BattleSim`).

### Pets: step 3, pets in battle (2026-12-10)

- **What it is:** the third step in `docs/PETS.md`, on the server. The equipped pet fights with the
  team, but nothing of it shows yet apart from its hits' damage numbers: its look, its skills'
  scenes and its HUD card come in steps 4 and 5. Only a player who hatched (no menu yet) or the
  test save after an Equip has a pet equipped.
- **Into the battle** (`BattleService`, `Progress.battlePet`): a battle starts with the equipped
  pet and its quality. Equipping another pet restarts the wave being fought with it, like a team
  change ("TEAM UPDATED"), and so does a player's first hatched pet, which is equipped by itself
  (my choice, the same as for heroes). Equipping the same pet again changes nothing.
- **The passive** (`BattleSim.spawnTeam`): the heroes' attack, max HP, attack speed, crit chance
  and energy gain go up for the whole battle, and the damage they take goes down.
  - Energy gain counts for the energy heroes charge by attacking and getting hit, not for energy
    handed out by skills and ultimates, so a skill's "gets 22.5 energy" is exactly that. (My call.)
  - Attack speed also charges ultimates faster, as the orders' haste already does: each attack
    charges as much as before, and there are more of them. (My call.)
- **The skill:**
  - It starts each battle (and each restart) on a full cooldown. Its timer runs only while enemies
    are on the screen and no ultimate is playing, and carries over from wave to wave.
  - A ready skill waits until it has something to do. A skill that starts on enemies needs one it
    can reach; a team skill fires as soon as an enemy is on the screen.
  - Each skill works by the rules in `PetDefinitions`: targets (every enemy in reach or on the
    screen, front, back, least HP, most HP, least HP of those hit), the team's average attack
    before the passive, no crits, half stuns on bosses, heals, energy, shields, effects, a second
    step after its delay, and Phoenix's revive once a wave.
  - Two enemies at the same spot are taken front place first, then the one that came in first.
- **The pet's effects and shields** have timers of their own, apart from the heroes' ultimates:
  - Its damage taken multiplies with Shield Wall's.
  - Its dodge and Trickster's Mirage are two chances to miss.
  - Its haste multiplies with the orders'.
  - A new effect from the pet starts over with the new number and time.
  - Its shields stack on a hero, and the oldest is used first. A force bubble soaks a hit before
    the pet's shields. (My call.)
  - A second step still waiting lands even if the wave ends meanwhile. Behemoth's second plate
    landed early in the next wave, 3.0 s after the first, as the break is 1.5 s.
- **New events** (`BattleTypes`): `PetSkill`, `PetStep` (the step and its targets), `PetEffect`,
  `PetShield`, and `Hit` with `pet = true` from source 0. The snapshot has the pet with its
  cooldown and timer. The pet's effects have events of their own, so the client won't show Shield
  Wall's look for Invincible Dog's skill.
- **Tested in Studio** (in a playtest on the test save; nothing was kept):
  - The passive for all 25 pets at S, D and halfway: every hero's stats against a battle without a
    pet (Invincible Dog at S: front hero 4,750 to 5,035 max HP), enemies untouched, the team's
    average attack.
  - Every skill, at S and D, with AUTO off and on, 150 s from wave 9 (647 fires, 849 steps): each
    hit's target and damage against the state just before it, stuns (bosses half), heals, energy,
    shields (Cosmoze's share and cap), effects and their on events, second steps 3.0 s after the
    first, and the timer every tick (it ran only when it should, and no two fires came closer than
    the cooldown). All pass.
  - The effects in the fight, 300 s each: damage taken during Invincible Dog's and Grand
    Protector's effects and with a damage-cut passive (mean within 1% of the expected multiplier);
    misses with Batty (26.6% against 26%) and Alliloki (18.6% against 17%), also on top of
    Trickster's Mirage; attack timers with Toothhustler's and Throggy's haste, also on top of the
    orders; energy per attack with energy gain; shields used oldest first, blocked hits with no hit
    after them, a force bubble and a pet shield on one hit. All pass.
  - Phoenix at S and D: the hero who fell last gets back up (17.6% of max HP with two standing at
    S, 8.8% at D), the others get the revive's heal and energy, only once a wave, and again in the
    next wave (capped with three standing). Real deaths count in order.
  - A ready Toothlasher waited from tick 8 (enemies on screen) to tick 32 (first one in reach).
    Restarts after a defeat or a team or pet change give the pet a full cooldown and drop its
    effects and waiting steps. Taking the pet off puts the stats back.
  - From the client: Equip Toothlasher answered "Equipped", the wave restarted with it (12/12 s),
    the same Equip again restarted nothing, and its skill fired at 12.5 s and 26.5 s on today's
    screen with no script errors.
- **Seen in testing:** with AUTO on, the timer waits through so many ultimates that a 15 s skill
  fired every 20 to 28 s (15 to 17 s with AUTO off, where only wave breaks pause it). A proposal if
  that's too slow: keep the timer running while an ultimate's animation plays (the fight goes on
  then) and only hold a ready skill until it's over.
- **Next:** step 4, the pet art (cutting the 25 sheets and the eggs).
- **Names:** the pets are named after their files, like the heroes. The owner renamed two files to
  match their list (`baby_trunk.png`, `throggy.png`); Toothhustler is spelled as its file (the list's
  "toothustler" was a typo). Baby Trunk's sheet was a WebP image under a .png name, and is a real
  PNG now, with the same pixels.

### Pets: step 4, the pet art (2026-12-10)

- **What it is:** the fourth step in `docs/PETS.md`: the 25 pets' poses and the eggs, cut, checked
  and uploaded, and in `SpriteSheets` for the client. Nothing shows in the game yet: the pet on the
  battle screen and its HUD tile come in step 5, and the Pets menu and hatching in step 6.
- **Codex's follow-up** (GPT-6.2-Sol, high; its answer is Part C of `docs/PET_CONCEPTS.md`) settled
  what its Part A left open:
  - **Sizes:** 0.45 hero heights (81 grid pixels), and 0.58 (104) for the bigger ones: Toofs,
    both rams, Fenris, Hell Dino, Behemoth, Grand Protector, Fon Fong Fan and Allyoth.
  - **Fliers:** Behemoth, Grand Protector, Allyoth and Phoenix hover over a shadow.
  - **Poses:** idle 1 and 2 and action 3 on every sheet, except Allyoth (idle 2 and 4, action 5)
    and Jeffy (action 4, plus his belly-slide, 6).
  - **The eggs' hatch pieces:** each rarity's ground glow and one or two pieces of its own (Rare
    and Epic shards, a Legendary flash, a Mythic flame, Secret's orbit and squares, Divine's
    galaxy and wings), with how big the reveal shows each one.
- **The tools** (`tools/sprites`):
  - `heroes.json` has a `pets` group (`idle`, `action`, `poses`, `height`, `flies`, and later the
    skills' pieces, `skillEffects`), `petSize` (0.45 hero heights, no idle pose wider than 1.05)
    and `eggs`.
  - `build.py` cuts pets onto the same pixel grid as the heroes. Their images start with `Pet`
    (`PetJeffy.png`), so a pet can't share a hero's file name.
  - The cut also writes two new check pictures:
    - `pets-preview.png`: every frame.
    - `pets-lineup.png`: each pet at x = 6.5 behind the back hero, at 1080p size.
- **Menu pictures** (at the sheet's resolution, like the heroes' cards):
  - Each pet gets a square portrait from the head end of its first idle pose, for the HUD tile and
    the Pets menu. Pets face right, so that's the top right of the pose.
  - It also gets its second idle pose as drawn, for the hatch reveal.
  - The eggs are cut as drawn.
- **`SpriteSheets`:**
  - `pets`, by pet id: frames, `idle`, `action`, `poses`, `bodySize`, `flies`, `skillEffects`
    (empty until step 5), `portrait` and `picture`.
  - `eggs`: `plain`, and `rarities` with each rarity's `egg`, `pieces` and `pieceHeights`.
- **The plain egg** (the one in the bag and the drops): the sheet has none, so I drew a stand-in to
  Codex's look:
  - the Rare egg's rounded shape in warm ivory with cream shading;
  - the Rare egg's own paw, in taupe;
  - a smooth shell with a bare base (no crystals).

  It's `src/assets/Pets/egg_plain.png`, made by `tools/sprites/plain_egg.py`. A drawing saved over
  that file replaces it at the next cut.
- **Checked:**
  - Every frame is whole, with its feet on the cell's bottom line (`pets-preview.png`).
  - The sizes next to the back hero (`pets-lineup.png`):
    - Behemoth and Grand Protector reach the 1.05 width cap (189 pixels), so they come out 89 and
      92 pixels tall instead of 104. Allyoth, at 184 wide, just fits.
    - Baby Trunk, the thinnest, is 52 pixels wide.
  - Every portrait shows the pet's face.
  - All 97 images (25 frame sheets, 25 portraits, 25 pictures, the 7 eggs and 15 hatch pieces)
    uploaded and loaded in Studio. The luau step has 0 warnings, and no hero image changed.
- **Next:** step 5, the pets' skills on screen, in batches. The first batch also builds the pet in
  the battle (idling, hovering, acting) and its HUD tile, and adds the pets' images to the
  battle's preload.

### Pets: step 5, the Rare batch (2026-12-10)

- **What it is:** the first batch of step 5 in `docs/PETS.md`: the five Rare pets' skills on the
  battle screen, plus what every pet needs to show up there.
- **For every pet** (`Client/Battle/Pets`, `BattleView`, `BattleHud`):
  - `PetView`: the equipped pet stands at x = 6.5 behind the back hero, idles between its two poses,
    hovers if it flies, and switches to its action pose for its skill.
  - `PetScene`: what the skill scenes share. `BattleView` holds back the skill's work (hits, stuns,
    heals, energy, shields) until the scene reaches each fighter, and lands anything left after a
    timeout.
  - `PetMarkers`: Toofs' shield disk at a hero's hip while the shield holds. It jolts on a soaked hit
    and spins away when the shield is gone.
  - The HUD's pet tile, left of the hero cards: portrait, name, grade, rarity, and a cooldown strip
    with the seconds left.
  - The pets' images are in the battle's preload.
- **The five skills,** one module each, from Codex's concepts. The part numbers came from a short
  Codex follow-up (`build/codex-pets-rare-brief.md`, `build/codex-pets-rare.md`). The pieces are
  under each pet's `skillEffects` in `heroes.json` (uploads in `build/pets-skills-rare-uploads.json`):
  - Pizza Dog, `SliceService`: a pizza flips from its muzzle and fans into slices that arc to each
    hero, with a sparkle on each catch and a paw stamp as it lands. ORDER UP!
  - Ant Tony, `BuzzBrigade`: four ants loop out to the enemies in reach, with a sting spark on each
    sting and an amber oval under the swarm. BZZZ-ZIP!
  - Lila, `HeartSync`: a disk glows at her wrist, then hearts fly to each hero, with an oval under
    each catch. BEEP-BEAT!
  - Toofs, `SpareWheels`: a hub flash, then wheels roll to each hero and lock into a shield disk,
    with brake dust under him. HUB-LOCK!
  - Ground, `FeedbackBark`: a waveform jitters at its muzzle, then a sound front arcs over the
    heroes and through the enemies, with an oval under each one it hits and a small waveform over
    each stunned enemy. KRRR-EEP!
- **Checked** (Studio, test save, each pet equipped in turn):
  - **Passives,** on `BattleSim` against no pet, at grade S and D: Pizza Dog +4%/+2% attack speed,
    Ant Tony +3% attack and +1 crit chance (half at D), Lila +5%/+2.5% energy gain, Toofs +5%/+2.5%
    max HP, Ground +5%/+2.5% attack. A (the pet's attack) is the team's average before the passive.
  - **Skills,** headless, at S and D (D is half):
    - Pizza Dog heals 12% and gives 7.5 energy; Lila heals 4% and gives 22.5.
    - Toofs' shields are 10% of max HP, soak hits and end at 6 s.
    - Ant Tony stings every enemy in reach three times at about 0.5A (±10% spread).
    - Ground hits every enemy in reach for about 0.5A and stuns for 1.5 s; a boss for 0.75 s (also
      seen live on Demise, wave 30).
    - Pet hits never crit.
  - **The timer:** the first fire 15 s in, then every 15 s while enemies are on screen. It waits
    between waves and carries over. The fight kept going while each skill played.
  - **The look,** recorded live: every beat shows, the word shows once at the strongest beat,
    pieces reach every hero or enemy, and the pet stays behind the back hero without covering him.
    Ground's muzzle wave and sound front are too quick for the video (about 10 frames a second),
    so they were frozen on screen and looked at there.
  - The HUD tile counts down and fills. In the video its seconds looked cut in half; a screenshot
    shows them whole, so that's the video's scaling.
  - No script errors. The asset 203785492 warning from step 2 is still there (nothing in the repo
    uses it).
- **Next:** the Epic batch (Morris, Batty, Invincible Dog, Toothlasher, Toothhustler).

### Pets: step 6, the Pets menu and hatching (2026-12-10)

- **What it is:** step 6 in `docs/PETS.md`, done before the rest of step 5 (owner, 2026-12-10), so
  players can hatch, equip and sell their own pets.
- **The PETS button** (`BattleHud`): a third tile on the left rail under HEROES, green
  (`slice_tile_emerald`, added to `tools/ui/make_ui_sprites.py` and uploaded), with the plain egg as
  its emblem and the red dot while eggs wait. PLAY, HEROES, PETS and SUMMON each close the others.
- **The egg drop** (`BattleHud.eggsDropped`): when a wave's rewards have eggs, the plain egg pops up
  beside the wave banner, hops once with "+1 EGG" ("MILESTONE BONUS!" under it for a milestone's),
  then flies into the PETS tile, which bumps.
- **The Pets menu** (`Client/Pets/PetsMenu`):
  - The top bar: the eggs waiting, HATCH x1, HATCH x10 (it shows the real count when fewer eggs or
    less room are left, and goes grey under 2), "PETS 25/100" (red when full), and the gems.
  - The grid, five across: the equipped pet first, then by rarity, grade and name. A tile has the
    portrait, the rarity on its rim and glow, the grade letter, the role (ATK, DEF, SUP) and a check
    when equipped.
  - The details: the pet's second idle pose hovering on a disc of its rarity's light, its grade,
    name, rarity, role, its team passive and its skill (name, cooldown, what it does) with the
    numbers at its grade (`PetStats`), then EQUIP (EQUIPPED for the equipped one) and SELL with the
    gems it gives. SELL asks "SURE?" and sells on a second tap within 3 seconds. The equipped pet
    can't be sold.
  - The buttons wait for the server's answer. "+40 GEMS" and "EQUIPPED!" pop up when it comes.
- **The hatch reveal** (`Client/Pets/PetHatchReveal`), in Codex's look:
  - The rarity's egg drops onto a comic-halftone pedestal, and its glow lights the pedestal.
  - It rocks twice. Big rarities (Legendary and up) shake the screen and tint the backdrop. Mythic's
    flame grows behind the shell as the seams brighten; Secret's orbit spins round it.
  - It cracks at the paw mark with a flash, a ring and sparks: Rare's chips burst, Epic's shards fan
    upward, Legendary's flash flares, Mythic's flame flares out, Secret's orbit breaks into squares,
    Divine's galaxy spins open and its wings swing out.
  - The rarity is stamped at the crack (RARE to DIVINE!!!!) and moves up, and the pet pops up in its
    second idle pose. Under the pedestal: its name with the grade beside it, its rarity and role,
    and its team passive. EQUIPPED! shows for the first pet a player hatches.
  - HATCH x10 plays the eggs faster, a tap for the next, with SKIP, then all ten as cards with
    CONTINUE. Afterwards the menu selects the best pet hatched.
- **Shared** (`MenuKit`): the grade colors (S gold, A pink, B purple, C blue, D steel, the HUD tile's
  colors now), the role colors, and the rarity stamps.
- **Proposals** (mine): the grade and role colors, the sort order, the two-tap SELL, HATCH x10's
  real count, and the egg flying into the PETS tile (Codex's drop tucks into a reward row, which
  the HUD doesn't have).
- **Checked** (Studio, test save):
  - Lint is clean.
  - The PETS tile shows with its red dot (20 eggs), and the menu opens on it.
  - The menu shows 20 eggs, 25/100 and the gems. The grid has all 25 at S in order, and the details
    show the passive and skill at S (Jeffy: +9% attack, +1.5% crit chance; a bite of 5.1x, then
    2.55x).
  - The owner played the same playtest: a HATCH x10 went through. 10 pets joined (35/100), the
    eggs went down, the first one hatched (Cosmoze, grade B) was equipped. It shows checked first in
    the grid, on the HUD's pet tile, and standing with the team. The wave 10 boss and milestone eggs
    arrived. A late-loading picture showed blank for a moment, then filled in.
  - No script errors. The asset 203785492 warning from step 2 is still there.
- **Not checked by Claude yet:** the reveal frame by frame for each rarity, SELL on screen, the
  egg drop, a full storage and a mobile-sized screen. (EQUIP was checked on screen with the next
  change.)
- **Next:** the Epic batch (step 5).

### Pets: hero-sized, in the fifth spot (2026-12-10)

- **What it is:** the owner, from a playtest screenshot: the pets were too small, "they should be
  same size as our characters", and the open spot behind the team is where a fifth unit belongs.
- **The size** (`tools/sprites/heroes.json`): `petSize.height` 0.45 → 1 hero height for every pet.
  Codex's bigger pets went to 1.25 first; the owner then asked for all at 1.0. The width cap went
  1.05 → 1.5 hero heights (the widest heroes are 1.41), and the big fliers come out 0.7 to 0.85
  tall under it. All 25 pets' battle sheets were cut again and uploaded. Their skill pieces didn't
  change: they're sized in hero heights.
- **The spot** (`PetView`; moved to 17.5, then to the front at 43.5 on 2026-12-11, see "The battle line from the owner's
  prototype"): x = 6 in the front row, the next spot after the heroes' 38, 30, 22 and
  14 (front and back rows in turn), drawn with the front row, so in front of the back hero. A pet
  too wide for it moves right until its left edge is 0.5 from the screen's. On a 16:9 screen the
  left rail ends above a pet's head, so it doesn't cover it. The cut's `pets-lineup.png` shows the
  same spot.
- **Proposals** (mine): the 1.5 width cap, and moving a wide pet right rather than shrinking it
  more.
- **Why the pets don't look pixelated** (the owner asked):
  - At the game's pixel grid they're pixel art about as fine as the heroes'. Most sheets are drawn
    big and shrink to fit; Pizza Dog, Lila, Ground, the Tooth twins, Fon Fong Fan, Phoenix and the
    big fliers are drawn small and grow 1.4x to 2.25x.
  - Their sheets are shaded softly, with many in-between tones and thinner outlines, where the
    heroes use flat colours and thick dark outlines. Soft shading reads as an illustration.
  - Below a 1080-pixel-tall window the game smooths all battle art as it shrinks it
    (`BattleLayout.resampleMode`, so thin lines don't flicker). The owner's Studio window is about
    755 tall, so every pixel there is blurred, the heroes' too. Switching the sprites to sharp
    pixels in a playtest brought back Toofs' stair-steps.
  - The cut grows art with Scale2x, which rounds the stair-steps on the pets that grow a little.
    (The first version of this write-up said those pets' pixels came out chunkier: wrong.)
  - Two looks were mocked up (`build/pet-pixel-options.png`): 16 colours with hard steps (loses
    colour: Fon Fong Fan's purple shorts go grey) and 2x2 chunky pixels (clearly blocky, at twice
    the heroes' pixel size). Nothing is changed until the owner picks.
- **Checked** (Studio, test save, a 1615x753 window):
  - Lint is clean. The lineup shows each pet at hero height in front of the back hero.
  - Behemoth (the widest flier) hovers in the fifth spot with its shadow, about hero-sized, with
    Death Monger behind it.
  - Pizza Dog stands as tall as the heroes where the owner circled. Its skill still lines up: it
    leaps, the pizza flips out of its muzzle, the slices reach the heroes and the heals land.
  - Toofs fits the spot, at 1.25 first and then at hero height. At 1.25 his hub lit inside his
    wheel, the spare wheels rolled off his axle at the size of the wheel drawn on him, and HUB-LOCK!
    put the disks on the heroes.
  - EQUIP in the Pets menu on screen: EQUIPPED! pops, the tile gets its check, the button greys,
    SELL is disabled, and the wave restarts with the new pet.
  - No script errors (the asset 203785492 warning from step 2 is still there).
- **Not checked:** Lila's, Ant Tony's and Ground's skills at the new size, Jeffy's leap and belly
  slide, and a phone-sized screen.
- **Next:** the Epic batch (step 5).

### Gear: the item system (2026-12-10)

- **What it is:** the owner's 81 items, nine for each of story mode's nine acts, as gear heroes
  wear. How gear drops waits for story mode (owner), so for now only Studio's test save has any.
- **The owner's answers (2026-12-10):**
  - Every piece has stats, a passive, and (Mythic and up) an ability. This pass builds the stats.
    The passives and abilities come later, designed by Codex.
  - A piece's act doesn't make it stronger: only its rarity and grade do (the owner first said 5%
    an act, then "no scale").
  - Until story mode, only the test save gets gear.
- **The pieces** (`Features/Gear/GearDefinitions`): name, slot (weapon, armor or accessory), rarity
  (Rare to Mythic so far), act, and which stats it raises. The CORE slot is now ACCESSORY (owner).
  Typos fixed in the names (proposals, easy to change back): Jacker → Jacket, Gauntles →
  Gauntlets, Amor → Armor, "fight helmet" → Flight Helmet (a guess), crossskeleton's → Cross
  Skeleton's, dr.squid's → Dr. Squid's.
- **Stats** (`GearConfig`, `GearStats`; my proposals, starting values for the balance pass):
  - *How a piece's points are shared out changed on 2026-12-22: one stat on a Rare piece up to six on a
    Divine one, the extra ones random. See "Gear stats by rarity, and reforges that roll them". The
    second point below is the old way.*
  - A piece is worth points by rarity: Rare 10, Epic 15, Legendary 22, Mythic 30 (Secret 38,
    Divine 46 for later).
  - A weapon puts them into attack (weight 1) and one extra stat that fits it (0.3). Armor puts
    them into health (1) and one extra (0.3). An accessory has two stats that fit it (0.65 each).
  - A point is 1% attack, health or energy gain, 0.8% attack speed, 0.5% crit chance or 0.6% less
    damage taken. So a Rare weapon at its best roll gives +10% attack, a Mythic one +30%.
  - **Grades:** a piece rolls a quality like a pet: S from 0.9, A 0.7, B 0.45, C 0.2, D below.
    There's no X grade (owner, 2026-12-12; it was a perfect roll, 1% of drops). Its stats are 50% of
    the best at quality 0 and 100% at 1.
- **In battle** (`HeroStats`, `BattleSim`): a hero's gear adds up and raises its health, attack,
  attack speed and crit chance (so the menus and power show them too), and its energy gain and the
  damage it takes count in battle. The pet's passive multiplies on top. Attacks sped up by gear
  charge as much energy each, so ultimates charge faster too. Power counts the damage cut as extra
  health.
- **Save and server** (`Progress`, `Gear/Armory`, `Gear/GearService`, the Gear remote):
  - The save holds the gear (id, piece, quality, and which hero wears it; "" in the bag), the next
    id and a log of gains and sales.
  - A hero wears one piece per slot. Equipping takes the piece off another hero if needed, and
    puts the hero's old piece back in the bag. Worn pieces can't be sold. Selling gives gems: Rare
    10, Epic 20, Legendary 40, Mythic 100. The bag holds 100.
  - Loading a save puts a piece back in the bag if it's gone from the game, its hero isn't owned,
    or its hero already wears one in that slot.
  - The test save gets every piece, with the grades X, S, A, B, C and D in turn.
  - `Armory.give` and `Armory.rollQuality` are ready for story mode's drops.
  - Like a level-up, new gear joins the battle when the Heroes menu closes (the wave restarts if a
    hero's gear changed).
- **Icons** (`tools/sprites`): each act's sheet is cut into one atlas of its nine pieces
  (`Gear1.png` to `Gear9.png`), so nine uploads cover all 81. `SpriteSheets.gear` has each piece's
  square on its atlas.
- **The menus:**
  - The hero's details: the GEAR row shows the piece worn in each slot (its picture, its grade, and
    its rarity on the bar), a + for an empty slot, and "1 / 3 EQUIPPED". The stats and power
    include gear. The EMBLEM slot stays locked (crests, later; built since as emblems). A hero not recruited yet can't
    wear gear.
  - The gear picker (`Client/Heroes/GearPicker`), opened from a slot: the slot's pieces, the
    hero's own first, then the bag, then other heroes' ("ON AKOYA"), by rarity and grade. The
    details show the piece's picture on its rarity's light, its grade, rarity, act, stats at its
    grade, "PASSIVE: COMING SOON" (and "ABILITY: COMING SOON" for Mythic), who wears it, EQUIP or
    UNEQUIP, and SELL with a second tap.
  - Grade X is mint green (`MenuKit.GRADE_COLORS`).
- **Checked** (Studio, test save):
  - Lint is clean. No script errors (the asset 203785492 warning is still there).
  - The test save gets all 81 pieces, every one different, with grades spread evenly (X 14, S 14,
    A 14, B 13, C 13, D 13).
  - The rules, run on a copy of a save:
    - Equipping a second weapon swaps the first back to the bag.
    - A piece another hero wears moves over.
    - Worn pieces and repeated ids can't be sold, and a Rare sells for 10.
    - The log records the sale.
    - Loading repairs a bad save (a duplicate slot, an unknown piece, a hero not owned, a quality
      over 1, the next id).
  - The remote: junk requests are refused; equip, unequip and sell answer and update the gems and
    the bag.
  - The battle: closing the Heroes menu with no gear change doesn't restart the wave; a gear change
    does ("TEAM UPDATED"). Deathpool's HP went 4750 → 5677 with a grade C Symbiote's Living Armor
    (+19.5%) and back to 4750 without it.
  - The details show "2 / 3 EQUIPPED", the worn pieces with their grades, a + for the empty armor
    slot, and attack 76 → 99 with an X Bionic Arm (+30%).
  - The picker: the hero's weapon first with its check, then by rarity and grade.
    - EQUIP swaps the weapon in, and "EQUIPPED!" pops.
    - SELL asks "SURE?", and the second tap sells: "+100 GEMS", the bag goes 80 → 79.
    - A worn piece's SELL shows WORN.
  - The atlas pictures can show blank for a moment the first time they're used, while they load.
- **Not checked:** the damage cut and energy gain measured in a fight, the EMBLEM and "recruit
  first" toasts, a full bag, and a phone-sized screen.
- **Not done:** drops (story mode), passives and abilities (Codex), the blacksmith, auto sell, and
  SELL ITEMS for many pieces at once.

### Status effects: the shared system (2026-12-10)

- **Built:** the 22 effects from "Status effects" above, with the plan's numbers, as one system.
  - `Features/Battle/StatusEffects.luau` holds each effect: its name, whether it's a buff, its usual
    seconds and strength, its color and its line of text. It also holds the rules' numbers: a tick
    every second, bosses shake off Freeze and Stun twice as fast, and Poison's cap.
  - `BattleSim` keeps each fighter's effects. The same effect again starts its timer over (never
    shorter than what's left) and keeps the stronger. Different effects stack:
    - Might, Weaken and Despair multiply the damage dealt.
    - Guard, Armor break, Moonless, Flattened and Time stop multiply the damage taken.
    - Haste, Slow and Flattened multiply the attack speed.
  - What the other effects do:
    - Freeze, Stun and Time stop stop a fighter from acting.
    - Seal and Despair stop energy, and Seal also stops the ultimate.
    - Moonless stops every heal: Regen, lifesteal, and the ultimates' and pets' heals.
    - Blind misses half the normal attacks.
    - Taunt pulls the enemies' attacks (the nearest taunting fighter first).
    - Undying holds HP at 1.
    - Reflect sends 30% of the HP lost back at the attacker.
    - Burn, Bleed and Poison deal damage every second, and Regen heals every second.
    - Shield soaks damage before HP, after Force Bubbles and the pets' shields.
- **Moved onto it:**
  - Every ultimate stun (Spider Hero's webs and the others).
  - Giant Buster's Reactor Barrier and Stretchy Hero's Elastic Wall give Guard.
  - Shukri's Pulse Overdrive gives Might.
  - Oracle's Radiant Aegis gives both Guard and Might.
  - Nicholas Furios's Field Orders gives Haste.
  - The pets' stuns, damage cuts (Guard) and haste. Their shields show the Shield icon.
  - The old events (`TeamShield`, `TeamBoost`, `TeamHaste`, `Stun`, `PetShield` and the rest) still
    come, for their art. A new `Status` event turns each icon on and off. A `Hit` from Burn, Poison,
    Bleed or Reflect carries `status`, and a Blind miss carries `blind`.
- **Changes in how things play** (the owner decides):
  - A boss now shakes off an ultimate's stun twice as fast, as the plan says for every stun.
  - Two damage cuts no longer multiply: Reactor Barrier and a pet's damage cut on the same hero
    give the stronger one.
  - A team buff reaches the heroes alive when it's given, not one revived later.
  - Enemies' attacks speed up and slow down with effects too, and the pets' hits count the enemy's
    damage-taken effects.
- **On screen:**
  - A row of icons over each fighter's HP bar, in a fixed order. For block enemies it's over the
    name, and for a boss it's over the head. A new icon pops in.
  - Each icon is a 16x16 pixel badge: a red rim for a debuff and a green one for a buff
    (`tools/ui/make_icons.py`, `UiIcons.Status`).
  - A new debuff says its name in its color over the fighter. Stun doesn't, because it has its art.
  - A frozen fighter stands still, tinted icy blue. A time-stopped one is teal.
  - Burn, Poison, Bleed and Reflect damage shows in the effect's color, with no attack.
  - A hit a shield soaks whole says BLOCKED, and one that Undying holds says UNDYING.
  - On an ultimate's targets, the icon shows when the hit lands. On heroes, it shows when the scene
    gives out its heals and shields. A pet's effects show when its skill reaches the fighter.
- **Proposals of mine** (the owner decides):
  - Shield's usual size: 20% of max HP (the plan gives none).
  - Burn, Poison and Bleed ignore dodge, shields and origins, but count the damage-taken effects.
  - A cleared wave ends the heroes' debuffs. Their buffs run on.
  - A fighter's effects end when it falls.
  - A Blind miss still gives the attacker energy.
  - Reflect damage isn't reflected back.
  - The icons, the names popping up, and the tints.
- **For tests:**
  - `BattleSim.applyStatus` gives a fighter an effect.
  - In Studio only, `ServerStorage.BattleTest` (a BindableFunction made by `BattleService`) reaches
    the running battle. A test script can't reach it any other way, because it gets its own copy of
    every module. The calls are `Invoke("Fighters", player)` and
    `Invoke("Status", player, fighterId, effect, seconds?, strength?, sourceId?)`.
- **Tested in Studio** (the test save):
  - Lint is clean.
  - The rules, on test battles in edit mode:
    - Burn ticked 5 times and ended. A stronger Burn was kept over a weaker one.
    - A boss's Stun and Freeze lasted half as long, and its Time stop didn't.
    - Frozen and time-stopped enemies didn't move or attack.
    - The same battle (same seed) with and without an effect: Might ×1.25, Weaken and Despair ×0.75,
      Armor break and Moonless ×1.2, Guard ×0.7, Weaken with Armor break ×0.9 (to the point).
    - In 12 s, 12 attacks plain, 15 with Haste, 7 with Slow and 10 with Flattened.
    - Blind made 15 of 30 attacks miss.
    - Seal and Despair kept energy still, and a sealed hero at full energy didn't fire.
    - Regen healed 108 a second (3% of 3,610). Under Moonless it healed nothing.
    - With Taunt on the back hero, 13 of 14 enemy attacks went to it.
    - Undying held a hero at 1 HP through 4 hits, and it fell after.
    - Reflect sent 8 of each 26 back.
    - A small Shield blocked 5 hits whole (shown as hits for 0), then let damage through, and its
      icon went off.
    - Poison ticked 128 (capped at 60% of the caster's attack), and Bleed 17 (8% of 213).
    - A cleared wave ended Weaken and kept Might. A fallen enemy's effects ended. The snapshot
      carries the effects.
    - Reactor Barrier, Pulse Overdrive, Field Orders, the Web stuns and the pets Invincible Dog,
      Toothhustler, Ground and Toofs gave the right effects.
  - In a playtest:
    - All 22 icons came on over the right fighters, sharp and in order.
    - The names popped up, the frozen hero was icy blue and the time-stopped one teal.
    - BLOCKED was blue, UNDYING showed on enemies held at 1 HP, and a boss's five icons sat over
      its head.
    - Every `Status` event arrived. No script errors (the asset 203785492 warning is still there).
  - Seen once and not reproduced: in one screenshot, a frozen hero's and a time-stopped hero's HP
    bars were missing. A watcher on every HP bar through the same steps and a wave clear never saw a
    hero's bar hide.
- **Not checked:** an icon waiting for an ultimate's hit to land (no ultimate gives the new
  effects yet), and a phone-sized screen.
- **Not done:**
  - Nothing in the game gives Burn, Poison, Bleed, Freeze, Slow, Weaken, Armor break, Blind, Seal,
    Despair, Moonless, Flattened, Time stop, Regen, Taunt, Undying or Reflect yet. Who gives which
    (passives, gear passives and abilities, pets, new ultimates) is still to design, probably by
    Codex. (Done the same day for heroes, pets and enemies: next section.)
  - Trickster's Mirage and the pets' dodge stay outside the system, because no effect matches them.
    (Mirage and the two dodge pets give Blind now: next section.)

### Status effects: who gives them (2026-12-10)

The owner asked Claude, not Codex, to review every hero and pet for the status effects, then said
"Build all of it". `docs/STATUS_EFFECTS_REVIEW.md` has every pick and why.

- **Built:**
  - **Ultimates:** an optional `statuses` list on each ultimate in `HeroDefinitions`
    (`UltimateStatus`). Each entry has the effect, who gets it (`Hit`: each enemy hit; `FirstHit` /
    `OtherHits`; `Self`; `Team`; `Screen`: every enemy on the screen), and its seconds and strength
    if not the usual. `BattleSim.useUltimate` gives the `Hit` ones after each hit, the rest at the
    end. 34 heroes changed.
  - **Rule changes:**
    - Rock Hero and Stone Giant have no `seconds`, so no stun. They give Flattened and Slow instead.
    - Conqueror's Time Rift holds with Time stop (`hold = "TimeStop"`).
    - Deceptive God's Mirage gives Blind 40% to every enemy on the screen. The decoys stay as art,
      and the battle-wide `dodgeChance` is gone.
    - Empathy Alien heals 18% and gives Regen.
    - Stretchy Hero gives the team Guard 30% and Reflect 30%.
    - Cold Soldier: Freeze on the front enemy, Slow on the rest.
    - Symbiote: power 3, stun 1.5 s.
    - Mind Professor: stun 2 s, and Despair.
    - Stuns went from 13 ultimates to 10.
  - **Pets:** a `status` on a skill step (`PetStatus`), given to each enemy the step strikes, or each
    hero. The grade scales its strength. Ten pets changed.
    - Batty's and Alliloki's dodge became Blind on every enemy on the screen: a step on
      `AllVisible` with no damage. The pets' `dodge` field stays, but no pet uses it now.
    - Geese weakens instead of stunning.
    - Skill texts name the effect, with `{1.status.seconds}` and `{1.status.strength}`.
  - **Enemies** (`EnemyDefinitions`):
    - `attackStatus`: the Thug makes heroes Bleed on a quarter of its attacks, the Drone gives Blind
      30% for 3 s on every 4th attack, and the Brute gives Armor break on every hit.
    - A boss `special`: every 10 s, Demise gives Seal to the hero with the most energy and Despair
      to the team for 4 s. A Sealed Demise holds its special until the Seal ends.
    - The special sends an `Ultimate` event for the enemy, which the screen already shows as a
      flash and a shake.
    - These chances and numbers are Claude's proposals.
  - **Menus:** `HeroStats.describeUltimate` adds a line per effect ("Each enemy hit gets Burn for 5s
    (5% of attack a second)"), from the new `StatusEffects.brief`.
  - **Screen:**
    - Time stop shows the hold art the way a stun does (Time Rift's stopped clock).
    - The frozen and time-stopped tints now show over a stun's.
    - A blinded attack on a hero with a decoy hits the decoy.
    - A leaping hero's own effects show as he lands. In a scene, everyone else's show when the scene
      says.
  - **Fixed:** `StatusEffects.describe` broke on the `%` in its text (it had no users yet).
- **Changed in play:**
  - Enemies now debuff the heroes.
  - The boss is harder: Despair stops the team's energy for 4 of every 10 s.
  - Mirage no longer covers enemies that walk in after it.
- **Tested in Studio** (a playtest on the test save):
  - Lint is clean.
  - Each of the 34 changed heroes fired once in a test battle (wave 9, 4 enemies):
    - Every effect landed on the right fighters.
    - Rock Hero, Stone Giant and Conqueror sent no stuns.
    - Conqueror's Time stop lasted 2 s, Symbiote's stun 1.5 s and Mind Professor's 2 s.
    - Deceptive God's decoys came on.
  - The ten pets at grade S:
    - Each effect landed: Batty's Blind 26%, Alliloki's 17%, Geese's Weaken 25%, no stuns.
    - The texts read right at grades S and D.
  - The enemies over 40 s a wave:
    - The Thug's Bleed came on about a quarter of its attacks, the Drone's Blind on every 4th, the
      Brute's Armor break on every hit.
    - Demise's special came every 10 s, with Seal on the hero with the most energy each time.
    - A Sealed Demise waited until the Seal ended.
  - The real battle (team Deathpool, Speedy Silver, Panther Hero, Death Monger):
    - The enemies' Bleed, Armor break and Blind came on, and so did the boss's Seal and Despair.
    - So did Speedy's Haste, Panther's Reflect, Deathpool's Undying and Death Monger's Bleed.
    - Time stop's icon and teal tint came on and went off cleanly.
    - No script errors.
  - All 54 ultimate texts. The longest is Cold Soldier's, 160 characters.
- **Not checked:**
  - Time Rift's clock on screen (Conqueror isn't in the test team).
  - A blinded attack hitting Mirage's decoy.
  - The long ultimate texts on screen: the labels shrink text to fit, so they may read small.
  - A phone-sized screen.
- **Not done:**
  - The balance pass.
  - Seal comes only from Demise.
  - The ten heroes still on the friend's look (the review lists them).
  - The unused ultimate kinds (`WebTrap`, `Unibeam`, `ArrowRain`, `ShieldWall`) stay:
    `HeroDefinitions` keeps them for new heroes.

### Emblems: rolling for each hero (2026-12-10)

The owner added 14 emblems (`src/assets/Emblems/Emblems_batch_1.png`) with a reference sheet of
stats, and asked for them in Heroes > UPGRADE, which now holds ASCENSIONS and EMBLEMS, and from
the hero details' EMBLEM slot. Their picks: emblems work as the plan's crests (roll per hero with
tokens), and ASCENSIONS stays a placeholder for now. Then, from a recording of how they wanted it,
UPGRADE became a screen of its own between the Heroes menu and the systems (see Built).

- **Built:**
  - `Features/Emblems`: `EmblemDefinitions` (the 14, by rarity: Spider-Man, Captain America and Iron
    Man Rare; Thor, S.H.I.E.L.D. and HYDRA Epic; Fantastic Four, Thanos and Thunderbolts Legendary;
    Guardians of the Galaxy, Doom's Team and Brotherhood Mythic; X-Men and Avengers Divine),
    `EmblemConfig` (the odds and numbers) and `EmblemStats` (what an emblem adds, and a hero's gear
    and emblem together).
  - The stats are the reference sheet's, each emblem given the reference emblem of its rarity
    whose stats fit its theme (Captain America is Will of Fire's +15% HP, the Avengers Celestial
    Sovereign's six stats). Speed is ATK SPEED, defense DEFENSE and special SPECIAL. They're fixed
    (no grade), and stronger than gear: a Mythic emblem is about three perfect Mythic pieces.
  - Rolling (`Server/Emblems`, Emblems remote): one token a roll, the plan's crest odds with
    Secret's going to Divine (Rare 88.899%, Epic 10%, Legendary 1%, Mythic 0.1%, Divine 0.001%,
    even within a rarity), and a Divine guaranteed after 10,000 rolls without one. The first emblem
    goes straight on; after that a roll replaces it unless its rarity is ticked under AUTO SKIP.
    AUTO rolls every 0.3 s until a roll is kept, the tokens run out or it's stopped.
  - Tokens: each enemy in a cleared wave drops one with a 20% chance (the plan's), shown as
    "+n EMBLEM TOKENS" by the HEROES tile. Studio's test save gets 1,000, admin mode 100,000.
  - The save keeps each hero's emblem, the tokens, AUTO SKIP's ticks and the rolls since the last
    Divine; loading drops an emblem whose hero isn't owned or that's gone from the game.
  - The emblem counts in the battle, power, team power and every stat sheet, and a new one
    restarts the wave when the Heroes menu closes, as gear does.
  - The EMBLEMS page (`Client/Heroes/EmblemsPage`): PICK A HERO (team first, each tile with its
    emblem), the hero's emblem with its stats, ROLL and AUTO, the tokens, AUTO SKIP with each
    rarity's odds, the pity count and ALL EMBLEMS (a card per emblem with its chance and stats, and
    WORN on the hero's). Legendary and better rolls get their rarity stamp.
  - AUTO's window (`Client/Heroes/EmblemAutoModal`) has replaced AUTO SKIP: ROLL UNTIL rolls to a rarity
    or better, or to one emblem (owner, 2026-12-28: "it would be nice to have auto roll stop on a
    specific emblem aswell"). PICK ONE EMBLEM opens a picker of all 14; the one picked shows on the
    button with its chance, and START reads ALREADY EQUIPPED if the hero wears it. On the way the hero
    keeps only a rarer emblem than its own, and it also stops when that one is rarer than the emblem
    picked, as rolling on would swap it away. The target (a rarity or an emblem id) goes with each roll
    (`EmblemStats.hitsTarget`, `EmblemRolls.roll`); `tools/tests/Emblems_Test.luau` checks it.
  - INSTANT CREST ROLL has the same picker behind STOP ON ONE EMBLEM (owner, 2026-12-28): it stops by the
    same rules and the rolls left cost nothing. ANY EMBLEM in the picker takes the pick off again, and
    without one it does every roll and keeps the best, as before (`EmblemRolls.instant`).
  - The hero details' EMBLEM slot shows the hero's emblem on its rarity's bar (+ when it has none)
    and opens EMBLEMS on that hero.
  - The screens: Heroes > UPGRADE opens the UPGRADE window (`Client/Heroes/UpgradeHub`), a card for
    each system: ASCENSIONS (COMING SOON, and a COMING SOON! pop when tapped) and EMBLEMS (the token
    count, and a red dot while a team hero has no emblem and there's a token). Each card has a flat
    pixel icon in its own colors, at the owner's ask: Spark tinted yellow, like a star, for
    ASCENSIONS, and for EMBLEMS a crimson crest shield with a gold star drawn in Spark's style
    (`icon_emblem` in `tools/ui/make_icons.py`, `UiIcons.Emblem`). EMBLEMS opens the
    EMBLEMS window. Each window's back arrow goes to the screen before: EMBLEMS to UPGRADE (or to
    the hero details, when it came from the EMBLEM slot) and UPGRADE to the Heroes menu. Every X
    and the shade close the whole menu. `HeroesMenu` shows one screen at a time. (Since changed:
    UPGRADE is a pop-up over the Heroes window; see "Heroes: the UPGRADE pop-up, INDEX badges and
    the COLLECTED bar".)
  - Art: `tools/sprites` cuts the sheet into one atlas (`Emblems.png`, `SpriteSheets.emblems`).
- **Checked** (Studio, test save):
  - Lint and format are clean. No script errors (the asset 203785492 warning is still there).
  - The rules on a test save: no roll without tokens or for a hero not owned; the first roll goes
    on; with every rarity ticked 50 rolls change nothing; 100,000 rolls gave Rare 89,045, Epic
    9,849, Legendary 1,009, Mythic 85, Divine 12 (ten from the pity); the pity roll is a Divine and
    resets the count; loading drops bad emblems and unknown ticks; wave 12 drops 1.16 tokens on
    average; the battle team carries the emblem's stats.
  - On screen: ROLL gave Captain America (+15% HEALTH); with RARE ticked, AUTO rolled until it kept
    S.H.I.E.L.D.; ALL EMBLEMS shows all 14; the EMBLEM slot opens the page on its hero; with Iron
    Man, Deathpool's attack went 76 → 84 and power 301 → 319, and team power 1,189 → 1,207.
  - A new upload shows blank until Roblox's moderation passes it (a few minutes).
  - The screens: HEROES > UPGRADE > EMBLEMS and back > back to the Heroes menu; the ASCENSIONS pop;
    the token count updating with the window open; DETAILS > EMBLEM slot > ROLL > back landed on the
    details with the new emblem (Spider-Man, ATK SPEED 1.05 → 1.14/s, power 301 → 315); X on
    UPGRADE and on EMBLEMS close the menu and HEROES opens it again; the "+1 EMBLEM TOKEN" pop.
- **Not checked:** a Mythic or Divine roll on screen (their stamp), and a phone-sized screen.
- **Not done:** ascending (the ASCENSIONS card says COMING SOON).

### Bag: the layout (2026-12-10)

The owner asked for "a bag system". Their picks: the tabs ALL, EGGS, SCROLLS, GEAR and MISC; the
layout first, with what you can do with an item (sell, use, go to where it's used) planned later;
and they'll send art for the scrolls and emblem tokens.

- **Built:**
  - A BAG tile on the left rail, in the plan's order: PLAY, HEROES, BAG, PETS (ADMIN under them).
    Its satchel icon (`icon_bag` in `tools/ui/make_icons.py`) and amber skin (`slice_tile_amber` in
    `tools/ui/make_ui_sprites.py`) are Claude's stand-ins.
  - The BAG window (`Client/Bag/BagMenu`): the five tabs, a search box, RAREST FIRST, and a count
    (GEAR n / 100 on ALL and GEAR, the total on the others). Left, a grid: an item that stacks is one
    tile with how many you have (shown only when you have some); gear is one tile a piece, with its
    grade and the hero wearing it. Right, the chosen tile's details: picture, name, rarity and
    kind (a piece's slot and grade), ABOUT (a piece's STATS), FOUND IN, and YOU HAVE n (a piece's
    WORN BY or IN THE BAG), and the button that "Bag: USE and EQUIP" below added.
  - The items (`Features/Bag/BagItems`): Egg (EGGS); Small, Medium and Large Scroll (SCROLLS);
    Emblem Token (MISC). Each has its words, where it's found, and how many you have. Their
    rarities are Claude's proposals: Egg, Small Scroll Rare; Medium Scroll, Emblem Token Epic;
    Large Scroll Legendary. Sorting is rarest first, then eggs, scrolls, gear, the rest, then
    grade and name.
  - Art: the egg uses the PETS tile's egg. The scrolls show their letter (S, M, L) on their
    rarity's color, and the emblem token the EMBLEMS card's crest, until the owner's art comes.
    Setting an item's `icon` in `BagItems` swaps the stand-in out.
- **Checked** (Studio, test save): the BAG tile opens it; ALL showed the 81 test pieces rarest
  first (Cold Soldier's Bionic Arm, Mythic X, first) with its stats and IN THE BAG; EGGS showed 20
  eggs, SCROLLS 3 small scrolls (the S stand-in), MISC 1,004 emblem tokens; searching "arm" left 9
  pieces; X closes it and HEROES opens after; opening any menu closes the BAG. No script errors.
- **Not checked:** a phone-sized screen, and the medium and large scroll stand-ins on screen (the
  test save had none of either).
- **Not done:** selling from the BAG, and the owner's art.

### Bag: USE and EQUIP (2026-12-10)

The owner asked for USE on items, and for gear "EQUIP -> CHOOSE HERO (new screen) -> (new screen)
for what replaces or what is equipped". For what USE does, they picked doing it right there.

- **Built:**
  - The details' button under YOU HAVE: USE on items, EQUIP on gear (worn pieces too).
  - **Egg:** USE hatches one (the server's "Hatch" with 1) and the PETS hatch reveal plays over the
    BAG, which is still there after. A full pet storage pops PET STORAGE FULL instead.
  - **CHOOSE HERO** (`Client/Bag/HeroChooser`), for scrolls, emblem tokens and gear. It shows what's
    being used and how many are left, then the player's heroes, the team first (TEAM tag), each with
    its level. Its back arrow goes to the BAG.
    - **Scroll:** tap a hero to pick it, then USE (as often as you like) at the bottom bar, which
      shows its XP and what one scroll adds. Each USE is the new PlayerData "UseScroll" (hero, kind):
      `Progress.useScroll` gives one scroll's XP to that hero, levelling it as far as it reaches. It
      pops +XP and LEVEL UP!. Heroes at the top level show MAX.
    - **Emblem token:** the corner shows each hero's emblem. Tapping a hero opens EMBLEMS on it
      (`HeroesMenu.openEmblemsFrom`); EMBLEMS' back arrow then comes back to CHOOSE HERO, and its X
      closes everything.
    - **Gear:** the corner shows what each hero wears in the piece's slot. Tapping a hero opens the
      compare screen.
  - **The compare screen** (`Client/Bag/GearCompare`): the hero and its POWER before > after, NOW
    WEARING (or NOTHING IN THIS SLOT) next to the NEW piece, each with its grade, rarity and stats,
    and the hero's HEALTH, ATTACK, ATK SPEED and CRIT RATE (and any other stat that changes) before >
    after in green or red. The stats count gear, the emblem and the equipped pet, as the hero details
    do. Notes say when the old piece goes back in the bag or the piece comes off another hero. The
    button says EQUIP, REPLACE, or WORN when the hero has it on already. It sends the Gear remote's
    "Equip"; once the server says Equipped, the BAG shows again on the piece with EQUIPPED!.
  - Closing the BAG sends SetTeam, so the battle picks up new levels and gear, as closing HEROES
    does. The shared pieces (pictures, pop-ups, the comic stage) moved to `Client/Bag/BagArt`.
  - The items' ABOUT texts now say what USE does.
- **Checked** (Studio, test save):
  - A small scroll on Deathpool took it from LV 1 to LV 2 (0 / 200 XP after), and the count dropped
    by one.
  - EQUIP of Cold Soldier's Bionic Arm on Deathpool (nothing in the slot): power 331 > 407, ATTACK
    83 > 108. EQUIPPED! showed, and the tile said ON DEATHPOOL.
  - Then Cowseye's Adamantium Sai on Deathpool: the arm under NOW WEARING, REPLACE, power 407 > 405;
    after it, only the Sai was worn and the arm was back in the bag.
  - An egg's USE played the hatch reveal (a Pizza Dog, equipped as the first pet) and came back to
    the BAG.
  - An emblem token on Speedy Silver opened EMBLEMS on it. After a roll, its back arrow came back to
    CHOOSE HERO with the new emblem in Speedy Silver's corner.
  - Back arrows on each screen, and X on the compare screen, which closes all of it. No script
    errors.
- **Not checked:** a medium or large scroll (none on the test save), a hero at MAX, pet storage
  full, gear that comes off another hero, and a phone-sized screen.

### Heroes: drag and drop, SWAP, and stray taps (2026-12-10)

The owner asked for drag and drop on the team, for "swap -> choose hero to swap out", and for menus
to stop closing when a tap misses a button.

- **Built:**
  - **Stray taps** (`SuperheroTheme.modal`, so every menu): a see-through catcher behind each
    window's contents takes taps on its empty spots, which used to fall through to the shade behind
    the window and close the menu. A tap outside the window still closes it.
  - **Drag and drop** (HEROES, TEAM page):
    - A grid hero dropped on a team slot takes that slot, and the hero there goes back to the roster.
      Dropped on an open slot, it joined at the end, since the team had no gaps (changed the next
      day: heroes keep their places, below).
    - A slot's hero dropped on another slot swaps places with it.
    - A slot's hero dropped on the grid comes off the team. The last hero stays.
    - While dragging, a picture of the hero follows the pointer, the slot it would land in lights up
      gold, and the hint line says what letting go does.
    - The mouse drags after 8 pixels of movement. A finger lifts a grid hero after holding it still
      for 0.25 s; a finger that moves sooner scrolls the grid instead. A finger drags a slot's hero
      straight away. A plain tap still just picks the hero.
  - **SWAP:** when the team is full, the dossier's EQUIP button is SWAP (amber) and the hero
    details' button is SWAP INTO TEAM, where they used to say TEAM FULL. It went to the team, where
    every slot showed SWAP OUT and a tap swapped (replaced the next day by the SWAP screen, below).
  - The old hint "TAP A SLOT, THEN A HERO, TO SWAP YOUR TEAM" (which never worked) is gone.
- **Checked** (Studio, test save, with the mouse):
  - A tap between the team and the dossier no longer closes HEROES. Three taps on empty spots of the
    BAG left it open. A tap outside the window still closed HEROES.
  - Gauntlet Titan dragged from the grid onto BACK 1 took Speedy Silver's place.
  - Deathpool dragged from FRONT 1 onto BACK 2 swapped with Death Monger.
  - Panther Hero dragged from FRONT 2 onto the grid came off (3 / 4), and God Killer dragged onto
    the open slot filled it.
  - SWAP on Dr Demise, then a tap on Death Monger: Dr Demise in FRONT 1. SWAP INTO TEAM on Mind
    Professor's details came back to the team with every slot on SWAP OUT; CANCEL left the team as
    it was.
  - The console showed no errors.
- **Not checked:** touch (the hold to lift, and scrolling the grid with a finger) has not been
  tried on a phone or the device emulator.

### Heroes: fixed places, their names, and the SWAP screen (2026-12-11)

The owner: SWAP should "pop up a new screen"; heroes got pushed along when one came off the team,
and "they should be" fixed to their positions; the places should be FRONT RIGHT, FRONT LEFT, BACK
RIGHT, BACK LEFT, "not 1 and 2"; and front is "based on the enemies", the heroes hit first, "not
front of the screen".

- **Built:**
  - **Places** (`Features/Heroes/TeamSlots`): the team is now one entry per place, with "" for an
    open place. Taking a hero off leaves its place open, and the others stay where they are.
    - **Server:** `Progress.setTeam` takes teams with open places (1 to 4 heroes) and saves them
      padded to 4. `Progress.battleTeam` gives each hero its place (`TeamMember.slot`), and the
      battle stands it there (`BattleSim.spawnTeam`), so an open place is an empty spot in the line.
      Old saves (lists with no gaps) read as before.
    - **Battle screen:** the cards along the bottom fill from the left in place order, with no gap.
  - **Names:** the enemies reach whoever stands closest first (`nearestOpponent`), and place 1 is
    the closest (x 38), then 2 (x 30), 3 and 4. So place 1 is FRONT RIGHT, 2 FRONT LEFT, 3 BACK
    RIGHT and 4 BACK LEFT. Place 1 is further right on the screen and on the lower row, which is
    the heroes' right side as they face the enemies. The old FRONT 1 / BACK 1 / FRONT 2 / BACK 2
    came from the screen's two rows. The team cards in HEROES show the names (the front two in
    gold), the roster's team badges show FR, FL, BR, BL, and the drag hint names the place.
  - **HEROES:** EQUIP puts a hero in the first open place. A hero dragged onto an open place goes
    exactly there, and a team hero dragged onto an open place moves there.
  - **The SWAP screen** (`Client/Heroes/TeamSwap`): SWAP, or SWAP INTO TEAM in the hero details,
    opens it over HEROES:
    - the hero going in (SWAP IN, level, rarity, class, power);
    - the team, place by place, each with its level and power;
    - tap one to mark it SWAP OUT, which shows TEAM POWER before > after; SWAP does it.
    - The new hero takes that place, the screen closes onto the team (the details too, if it came
      from there), and SWAPPED IN! pops. X, or a tap outside the pop-up, closes only the pop-up.
  - The in-place SWAP mode (SWAP OUT tags on the team, CANCEL) is gone.
- **Checked** (Studio, test save, with the mouse):
  - REMOVE on Speedy Silver (FRONT LEFT) left FRONT LEFT open, and the others didn't move. In the
    battle, the three heroes stood at x 38, 22 and 14, with nobody at 30, and the bottom bar showed
    three cards side by side.
  - EQUIP then put Gauntlet Titan in FRONT LEFT.
  - SWAP on Dr Demise opened the screen. Picking Panther Hero (BACK RIGHT) showed 1,168 > 1,101
    (-67). SWAP put Dr Demise in BACK RIGHT, and TEAM POWER read 1,101.
  - SWAP INTO TEAM in Mind Professor's details opened the screen over them. X closed only the pop-up
    and the team was unchanged. A second time, Mind Professor swapped in for Deathpool in FRONT
    RIGHT, and the details closed onto the team.
  - Dragging Gauntlet Titan off left FRONT LEFT open. Death Monger dragged there from BACK LEFT
    moved, leaving BACK LEFT open. God Killer dragged onto BACK LEFT landed there.
  - A tap outside the pop-up closed only the pop-up. No script errors.
- **Not checked:** touch, a phone-sized screen, and loading an old save made before the change
  (the test save is new every playtest).
- **Flipped** (the owner said yes, same day): the team cards in HEROES and on the SWAP screen are
  laid out as the battle shows the line, left to right BACK LEFT, BACK RIGHT, FRONT LEFT, FRONT
  RIGHT, the front nearest the enemies on the right. Checked: a hero dragged onto the leftmost card
  went into BACK LEFT, swapping out the rightmost card replaced the FRONT RIGHT hero, and the battle
  stood the four heroes at x 38, 30, 22 and 14 as before. The battle's cards along the bottom still
  go FRONT RIGHT first, from the left.
- **Proposal:** the badges FR / FL / BR / BL are mine.

### Admin mode, for testing (2026-12-10)

The owner asked for "an admin toggle ... where i get access to everything". Their picks: it works
in Studio and in the live game for their account only, on a throwaway save; it covers everything
maxed, endless currency, battle tools and a status effect tester; and it's an ADMIN button with a
panel.

- **Who gets it:**
  - `AdminConfig.USER_IDS` (server only) lists the owner's Roblox user id, 1357751905: the account
    logged in to Studio. Since 2026-12-25 it also lists the co-owner's, 243799076 (JoyousColumpus).
  - In Studio every player gets it.
  - The server checks every command, whatever a client sends.
- **Built:**
  - **ADMIN button:** under PETS on the battle screen, only for those players. It turns gold
    ("ADMIN ON") while admin mode is on.
  - **ADMIN MODE** (the panel's top row):
    - On swaps in a throwaway save, and the battle starts over from it. The save has the player's
      team, checkpoint, best wave and level, and on top of that:
      - every hero at level 100 and +5
      - every pet at grade S
      - one of every gear piece at X
      - 10,000,000 gems, 10,000 eggs and 10,000 scrolls of each size
    - Off brings the player's own save back untouched, and the battle starts over from its
      checkpoint.
    - The throwaway save stays in the server's memory until the player leaves, so turning it on
      again picks up where it was. It's never saved.
    - MAX ALL maxes everything again and refills the gems, eggs and scrolls.
  - **BATTLE:**
    - A wave number and GO.
    - BOSS: the boss of the wave being fought, or of the next one between waves.
    - FULL ENERGY charges every hero's ultimate.
    - CLEAR WAVE fells every enemy (not during an ultimate's cut-in).
    - UNKILLABLE: heroes don't drop below 1 HP.
  - **STATUS EFFECTS:**
    - Pick who (all heroes, all enemies, the front enemy or one hero), then one of the 22 effects,
      at its usual length and strength.
    - Burn, Poison and Bleed go by the attack of a fighter on the other side.
    - CLEAR ALL takes every effect off everyone.
  - While admin mode is off, the battle and status tools are covered and the server refuses them,
    so nothing they do reaches a real save.
  - **Code:**
    - Server: `Server/Admin/AdminService` and `AdminConfig`, and the `Admin` remote.
    - Saves: `PlayerDataService.useAdminSave` and `ownSave`, and `Progress.maxEverything`.
    - Battle: `BattleService.restartFromSave` and `admin`; `BattleSim.jumpTo`, `fillEnergy`,
      `clearEnemies`, `testStatus`, `clearStatuses` and the battle's `unkillable` flag.
    - Client: `Client/Admin/AdminPanel`, `BattleHud.showAdmin` and `setAdminOn`.
- **Tested in Studio** (a playtest on the test save):
  - Lint is clean.
  - The ADMIN button showed, and the panel opened from it.
  - Admin mode on: 10,000,000 gems, every hero at level 100 and +5, the same team, the battle on
    the same checkpoint.
  - All 22 effects landed from the tester (on 7 enemies or 4 heroes).
  - The battle tools:
    - Jumps to waves 21, 33 and 50 worked.
    - BOSS during the break after wave 33 went to wave 40.
    - CLEAR WAVE cleared wave 33.
    - FULL ENERGY charged the four heroes.
    - CLEAR ALL took the effects off.
  - UNKILLABLE at wave 3000: the heroes went down to 1 HP and none fell in 12 s. With it off, all
    four fell.
  - Admin mode off:
    - The test save came back as it was: level 1 heroes, its own gems and best wave.
    - The battle went back to its checkpoint.
    - The tools answered "TURN ADMIN MODE ON FIRST".
  - No script errors.
- **Not checked:**
  - The live game: the button for the owner's user id hasn't been seen outside Studio.
  - That other players don't get the button (Studio gives it to everyone).
  - A phone-sized screen.
- **Notes:**
  - In Studio the throwaway save sits on top of Studio's test save, which is thrown away anyway.
  - A save with no team yet (a new player before the free recruits) stops the battle when admin mode
    turns off, and the screen keeps its last frame.

### Story mode: Chapter 1 (2026-12-11)

The owner's plan: Act 1, STREET LEGENDS, has nine chapters (1 STREET JUSTICE, 2 CRIMINAL EMPIRE,
3 WAR FOR HIRE, 4 HYDRA RISING, 5 HYDRA SUPREMACY, 6 HEAVY HITTERS, 7 HIGH VOLTAGE, 8 MECHANICAL
MADNESS, 9 OSCORP NIGHTMARES). Each chapter's stages follow the owner's sketch, read as a path left
to right (chapter 9 is chapters 9 and 10 since 2026-12-24: "Ten chapters an act"): chapters 1 to 3 goons, goons, boss; 4 to 6 goons, goons, elite, goons, boss; 7 and 8
goons, elite, goons, elite, goons, boss; 9 goons, elite, goons, boss, elite, elite, boss (43
stages). Every stage has 3 rounds:

- a goon stage has 3 to 5 goons a round, fewer early on;
- an elite stage has 3 to 5 goons in rounds 1 and 2, then 2 goons and the elite;
- a boss stage has 3 to 5 goons in rounds 1 and 2, then the boss alone.

The whole act has three difficulties, Normal, Hard and Nightmare: the same stages, tougher, with more
loot and better drops. Chapter 1 came first (owner: get one chapter right first); chapters 2 to 9
followed once the owner added their art ("Story mode: chapters 2 to 9"). A chapter that isn't
playable shows on the map, locked, as COMING SOON.

- **Where:** `src/ReplicatedStorage/Features/Story/`. StoryDefinitions has the acts, chapters,
  stages, rounds and map spots. StoryConfig has every number. StoryRules works out unlocking, stars,
  pay and gear, and `problems()` checks every stage against the owner's rules (it finds none).
  `src/ServerScriptService/Server/Story/StoryProgress.luau` pays a finished stage into the save
  (`story`: best stars by difficulty and stage key, such as `"1-1-3"`).
- **Chapter 1:**
  - The background is Hell's Kitchen (`src/assets/Story_Mode/Act_1/Chapter_1/chapter1_map.png`).
  - The goons: Street Punk (may bleed you), Bruiser (armor break every 3rd hit), and Lookout
    (ranged; 1 s after taking his spot, then every 8 s, gives every enemy Might).
  - The boss is Cowseye, drawn from `chapter1_boss.png` (the owner's new name for
    `chapter1_elite.webp`; the cut is the same). He bleeds with every 3rd attack, and
    4 s in, then every 9 s, throws cards at every hero (1.2 times a hit, and Bleed).
  - An enemy's special can come early (`first` in EnemyDefinitions; the rest wait their
    `cooldown`). An enemy's timer only runs once it has walked in, which takes about 3 s. On
    Normal a Lookout lives a second or two after that and Cowseye about 6 s, so with only the
    cooldown neither ever used his special.
  - The stages: 1-1 KITCHEN MARKET (level 1), 1-2 WEST 47TH (level 3), 1-3 DEAD-EYE DEAL (level 5,
    the boss).
- **The fight:**
  - A stage is fought in the player's battle in place of Infinite (BattleSim with a StagePlan), and
    Infinite's wave rewards stop meanwhile.
  - Between rounds there's the usual wave break: the heroes heal 30%, and fallen heroes come back.
  - Clearing round 3 wins. If every hero falls, the stage is lost; there's no checkpoint.
  - Origins count. Leaving goes back to Infinite at its checkpoint.
- **Stars:** 1 for the win, 1 if no hero fell, and 1 for winning within the time limit (45 s for
  goons, 55 for an elite, 60 for a boss, in battle seconds). A stage keeps its best.
- **Unlocking:**
  - A stage needs the one before it won. A chapter's first stage needs the chapter before it cleared
    on the same difficulty.
  - Per act (owner, 2026-12-15): an act's Hard opens once every Normal stage in it is won, and its
    Nightmare once every Hard stage in it is. Story is one climb (owner, 2026-12-22): the next act's
    Normal opens once this act's Nightmare is cleared (`StoryConfig.NEXT_ACT_AFTER`).
- **Pay:**
  - Every win pays gems (15 for goons, 25 elite, 40 boss), XP (20 plus 10 a level) and 2 small
    scrolls; a boss also pays 1 medium scroll. All of it is doubled on Hard and tripled on Nightmare.
  - The first win of a stage adds 50, 80 or 150 gems (times the same).
  - The first 3 stars on a stage give an egg, and so does the first boss win on each difficulty.
  - Emblem tokens drop from the enemies, as in Infinite.
  - Gear drops from the enemies as they fall, any of the chapter's nine pieces on any of its stages
    (the pieces whose `act` is the chapter), and goes straight to the bag. Changed on 2026-12-11:
    see "Story mode: gear drops from the enemies" below for the chances. (At first a win dropped a
    piece 10, 20 or 30% of the time, and goon and elite stages only Rare and Epic ones.)
- **Power by act** (StoryConfig.ACT_POWER), the recommended team power from a difficulty's first
  stage to its last:
  - Act 1 (2026-12-22, `CONTENT_REBALANCE.md`): Normal 2K to 60K, Hard 60K to 140K, Nightmare 140K to
    250K. It was 2K to 40K, 40K to 100K and 100K to 200K.
  - Acts 2 to 5 go on from there and never drop back (the owner's ranges of 2026-12-24): act 2, built
    ("Story mode: Act 2" below), is 250K to 750K; act 3 750K to 1.45M, act 4 1.45M to 2.35M and act 5
    2.35M to 3.5M aren't built yet ("Story over five acts" there has every step).
  - A stage keeps its place in its difficulty's range by its own level (1 to 54 in act 1), by ratio,
    so boss stages still stand out. The enemies' level is the level that recommends that power
    (StoryRules.level); enemies grow like waves do: HP times 1.08 and attack times 1.05 a level.
  - XP follows the stage's own level times the difficulty's 1x/2x/3x, like the rest of the pay.
- **Screens:**
  - The PLAY menu's story banner shows the next stage and the stars so far. PLAY STORY opens the act
    select ("Story mode: Act 2" below), and an act there opens the STORY menu, laid out like the
    owner's first reference:
    - the chapters down the left;
    - the chapter's map, with its path, nodes, ELITE and BOSS tags, NEXT, locks and stars;
    - NORMAL, HARD and NIGHTMARE;
    - the stage: your power against the recommended power, the enemies, the pay, the first-clear
      bonus, the gear chance and pieces, the star rules, the best stars and FIGHT.
  - In the battle, the wave panel shows STAGE 1-3, ROUND n/3 and the difficulty. Each round has a
    banner, and the boss has his cut-in.
  - The result panel shows the stars as they're earned, which of the three were met, what it gave,
    and NEXT, REPLAY, MAP and INFINITE.
- **Balance (headless fights):**
  - A fresh team (4 Rare heroes at level 1, power 985) gets 3 stars on every Chapter 1 stage on
    Normal (15 to 25 s) and on Hard (24 to 47 s), and loses on Nightmare.
  - The boss stage is won up to about enemy level 30 at power 985, 40 at 1,870, 50 at 2,855 and 55
    at 3,840.
  - The recommended power is fitted to that: 240 at level 1, times 1.056 a level.
- **Tested in Studio (2026-12-11):**
  - `problems()` finds nothing, and the headless fights above.
  - Played on screen with the main place's test team (power 1,189):
    - PLAY menu banner, then the STORY menu, then FIGHT 1-1, NEXT to 1-2 and NEXT to 1-3:
      3 stars each on Normal (15, 18 and 23 s).
    - The result panels paid as above: the first-clear gems, an egg for the first 3 stars,
      2 eggs and a medium scroll for the boss, emblem tokens and LEVEL UP. NEXT was hidden
      after the boss.
    - The map turned gold with 9/9 stars, and Hard opened while Nightmare stayed locked. Hard
      1-1 was won in 25 s.
    - INFINITE went back to New York at the checkpoint.
    - Round banners, ROUND CLEARED, Cowseye's cut-in, BOSS ROUND! and his HP bar all showed.
    - No errors in the console.
  - Fixed while testing:
    - The ROUND 1 banner never showed, because a stage starts with a snapshot.
    - The Lookout and Cowseye fell before their specials; with `first` both now use them.
    - A stage result stayed open over a new fight started some other way.
  - After the fix, headless fights on Normal: the Lookout calls once or twice a stage and
    Cowseye throws once, with the same times and stars. Hard 1-3 now takes about 58 s for a
    level-1 team against the 60 s star, and one in three runs lost a hero.
- **Claude's proposals (the owner decides):**
  - The stage names and levels, the goons' names, the enemies and their stats.
  - 4 and then 5 goons in the first two rounds of elite and boss stages.
  - Cowseye drawn from `chapter1_elite.webp`.
  - The difficulties' +20 and +40 levels and their pay (times 2 and times 3), and every reward and
    drop rate. XP grows with the stage's level, so Hard 1-1 pays 460 XP against Normal's 30:
    maybe too much.
  - Origins counting in story mode, and fallen heroes coming back between rounds.
  - Hard and Nightmare opening chapter by chapter.
- **Villains for chapters 2 to 9:** in the game now ("Story mode: chapters 2 to 9").

### Story mode: chapters 2 to 9 (2026-12-11)

The owner added the art for the rest of Act 1: in `src/assets/Story_Mode/Act_1/Chapter_2` to
`Chapter_9`, each chapter's map, goons, elites, bosses and item sheet (the item sheets moved there
from `src/assets/Items`). All nine chapters can be played now, 43 stages. (Chapter 9 was split on 2026-12-24 and the
act has 46 stages: "Ten chapters an act".)

- **The chapters** (goons: the tank, the damage dealer, the support; levels on Normal):

  | Chapter | Map | Goons | Stages |
  |---|---|---|---|
  | 2 CRIMINAL EMPIRE | Midtown | Bodyguard, Mob Gunman, Mob Doctor | PLAZA STEPS (6), VELVET ROPE (7), THE PENTHOUSE (9, boss Bosspin) |
  | 3 WAR FOR HIRE | Docks | Riot Trooper, Grenadier, Field Medic | CONTAINER YARD (10), PIER 9 (11), CROSSFIRE (13, boss Cross Skeleton) |
  | 4 HYDRA RISING | Hydra base | Hydra Heavy, Hydra Trooper, Hydra Officer | OUTER GATE (14), BARRACKS (15), TRAINING HALL (16, elite Jobmaster), ARMORY (17), COLD STORAGE (19, boss Cold Soldier) |
  | 5 HYDRA SUPREMACY | Hydra lab | Hydra Brute, Hydra Gunner, Hydra Scientist | CLEAN ROOM (20), SERUM VATS (21), TEST SUBJECT (22, elite Super Soldier), CONTAINMENT (23), CUBE CHAMBER (25, boss Red Skeleton) |
  | 6 HEAVY HITTERS | Foundry | Steel Brute, Baton Thug, Engineer | LOADING DOCK (26), SMELTER (27), SHOCKWAVE (28, elite Zapper), PRESS LINE (29), STAMPEDE (31, boss Rino) |
  | 7 HIGH VOLTAGE | Power station | Volt Heavy, Volt Trooper, Shock Drone | SUBSTATION (32), HIGH WIRE (33, elite Condor), TRANSFORMER ROW (34), SANDSTORM (35, elite Gravelman), COOLING TOWERS (36), OVERLOAD (38, boss Electric) |
  | 8 MECHANICAL MADNESS | Robotics lab | War Mech, Servo Bot, Repair Bot | ASSEMBLY LINE (39), STING OPERATION (40, elite Stinger), SERVO BAY (41), SMOKE AND MIRRORS (42, elite Enigma), REACTOR HALL (43), EIGHT ARMS (45, boss Dr. Squid) |
  | 9 OSCORP NIGHTMARES | Chinatown, then Oscorp's lab | Demon Brute, Demon Blade, Demon Adept; in the lab Oscorp Mutant, Oscorp Trooper, Oscorp Scientist | DRAGON GATE (46), INNER DEMONS (47, elite Mister Positive), LANTERN STREET (48), BLACK TIDE (50, boss Symbiote), SPECIMEN WING (51, elite Gecko), GLIDER HANGAR (52, elite Hob), PUMPKIN NIGHT (54, boss Green Imp) |

- **Levels:** one more a stage, two more before a boss, on from chapter 1's 5. Act 1 ends at 54. These
  set each stage's place in its act's power climb (see Power by act above), not its enemies' level.
- **Rounds:** the owner's rules, as in chapter 1 (`problems()` finds nothing). A chapter's goon
  stages grow from 3, 4 and 5 goons to tougher mixes with two tanks or two supports. The elite's
  round is the elite, the damage dealer and the support; a ranged elite (Enigma, Hob) stands behind
  a tank and the damage dealer instead.
- **Specials:** every elite and boss has one (EnemyDefinitions says what each does), and each
  chapter's support buffs its crew (Regen, a Shield, Haste and Guard, Might and Regen ...); the
  Shock Drone blinds instead. The battle shows them with the sheets' pieces: a buff at every
  enemy's feet, a card that flies at each hero, a fan in front of the enemy, and the new `slam`,
  which comes down at each hero's feet (`tools/sprites/README.md`, "Enemies").
- **Maps:** each chapter's map is its battle background and its map in the story menu. Chapter 9's
  last three stages are in Oscorp's lab (a stage's own `background`); choosing one switches the map.
- **Gear:** each chapter drops the nine pieces of its own item sheet (since 2026-12-11 from the
  enemies as they fall, all nine on every stage: see the next section).
- **Sprites:** 46 enemies and 9 maps cut, 242 images uploaded. Cold Soldier, Red Skeleton and Green
  Imp are playable heroes too, so as bosses their ids are `ColdSoldierBoss`, `RedSkeletonBoss` and
  `GreenImpBoss` (an enemy with a hero's id would overwrite the hero's images).
- **Balance (headless fights on Normal, at each stage's recommended power, with three teams: four
  Rare fighters; two Rare fighters with a support and a ranged hero; an Epic tank, fighter, support
  and ranged hero):**
  - At first the late elites and bosses were too strong (9-5 and 9-7 were lost): their stats grew
    chapter by chapter on top of the level growth. Now the bosses are about as strong as Cowseye (the
    Symbiote a little more), the elites like chapters 4 to 7's, the goons like chapter 1's by role,
    the supports with two buffs a little weaker, and Green Imp's volley only Burns.
  - Now all three teams win every stage. Goon stages give 3 stars through chapter 8, and 2 or 3 after
    that. Elite stages give 2 or 3 stars through chapter 8, and 1 or 2 in chapter 9. Boss stages
    give 3 stars through chapter 7, then 1 or 2: they take 75 to 115 s, and one or two heroes may
    fall.
  - The recommended power grows slower than the enemies past about level 40: even chapter 1's own
    boss stage, moved to level 54, takes 66 to 88 s at it. And on Hard and Nightmare from chapter 5
    on, the recommended power is more than four level-100 Rare or Epic heroes without gear have.
- **Tested in Studio (2026-12-11):**
  - `problems()` finds nothing; 43 stages; all 261 new images load.
  - The STORY menu lists the nine chapters (129 stars). Chapter 9's map shows its ELITE and BOSS
    tags, and choosing 9-7 switches to Oscorp's lab with its enemies.
  - Played 1-1 to 2-3 at 3x on auto, 3 stars each: NEXT after chapter 1's boss goes on to 2-1, on
    the Midtown map. Bosspin's HP bar shows, and his stomp lands at each hero's feet.
  - No script errors (the old asset 203785492 warning is still there).
- **Claude's proposals (the owner decides):**
  - Every name that isn't on the sheets: the stage names, the goons' names, and Gecko for the
    lizard elite.
  - Which villain is an elite and which a boss, and where. (Chapter 9's two bosses were the other
    way round at first; the owner swapped them, see the next section.)
  - The levels, every stat and special, and the round mixes.
  - Whether the recommended power should grow faster, and whether Hard and Nightmare in the later
    chapters are meant as endgame.

### Story mode: gear drops from the enemies, and chapter 9's bosses swapped (2026-12-11)

- **The owner**, with a screenshot of 1-3's details (5 pieces of gear shown) and a recording of
  their prototype: "So for all items that are within a chapter, those are possible drops. Right now
  there seems to be only 5." Also: "on act 9 the green_imp and symbiote_vigilante should be swapped
  around", and "look at the video snippets on how items are getting dropped". A sentence that
  starts "Also make items" was cut off: asked the owner what it meant.
- **Why only 5:** the stage details had room for 5 pictures, and goon and elite stages only dropped
  their chapter's Rare and Epic pieces. On Normal a Mythic couldn't drop at all (weight 0).
- **What the prototype shows:** when an enemy falls, a piece of gear pops out of it in a square
  framed in its rarity's color, with a puff of dust, and hangs above it; the STAGE CLEAR panel lists
  what dropped. Its Commons are sold on the spot ("AUTO SOLD"); our gear has no Commons, so nothing
  is sold here.
- **Built:**
  - Any of the chapter's nine pieces can drop on any of its stages (`StoryRules.chapterGear`).
  - Each enemy that falls may drop one (`StoryRules.dropChances`, `StoryProgress.rollDrop`), by
    the owner's table from their prototype (sent the same day, replacing Claude's first numbers):

    | | Boss | Elite | Goon |
    |---|---|---|---|
    | Normal | Mythic 0.1%, Legendary 5%, Epic 5% | Legendary 5%, Epic 5% | Epic 5%, Rare 30% |
    | Hard | Mythic 0.2%, Legendary 15%, Epic 10% | Mythic 0.05%, Legendary 10%, Epic 10% | Legendary 1%, Epic 10%, Rare 25% |
    | Nightmare | Mythic 0.3%, Legendary 25%, Epic 15% | Mythic 0.2%, Legendary 15%, Epic 15% | Mythic 0.01%, Legendary 3%, Epic 15% |

    - The prototype's table says Common where this says Rare: its lowest rarity is Common and ours
      (on the item sheets) is Rare (Claude's reading).
    - One roll an enemy, so at most one piece: on Normal a boss drops something 10.1% of the time.
      A piece of that rarity from the chapter, or of the best rarity below it the chapter has.
    - The prototype's "every win also drops fragments and ore" isn't in: we have neither. (Ore
      came later, with each chapter's crafting material: see "Gear: power up, reforge, craft and
      auto sell".)
  - The piece goes to the bag the moment it drops (`PlayerDataService.storyDrop`), so it's kept
    even if the stage is lost or left. A full bag sells it on the spot for what the bag's SELL would
    give (10, 20, 40 or 100 gems by rarity), logged as a sale (`Armory.sellDrop`), as the
    prototype's AUTO SOLD does (the owner chose it over losing the piece, 2026-12-11).
  - The battle shows it: the server sends "GearDrop" (the enemy, the piece, the gems it was sold
    for, 0 if kept); once the enemy falls on screen the piece pops up out of it in a small square
    framed in its rarity's color, with a puff of dust, hangs a moment, then jumps in an arc into the
    HUD's BAG tile, whose icon bumps (`Effects.loot`, `BattleHud.bumpBag`). The owner asked for
    smaller icons that jump into the bag (2026-12-11): the square went from 9% to 5.5% of the
    screen's height. A sold one doesn't go to the bag: it says "SOLD +10" under it in the gems'
    color and fades where it is.
  - The result panel lists the stage's drops in a row of their own under what the win paid, win or
    lose, the rarest first (eight at most, then "+N MORE"); a loss with drops says the gear is kept.
    The panel is a little taller for the row. Pieces a full bag sold are in the note ("BAG FULL:
    3 PIECES SOLD FOR +30 GEMS"), not the row.
  - The stage details show all nine pieces in two rows, the rarest first, and the chances in two
    lines: the stage's boss or elite, then its goons, each rarity's letter and chance in its color
    ("BOSS: M 0.1% L 5% E 5%", "GOONS: E 5% R 30%").
  - Chapter 9: the Symbiote is now the first boss (9-4 BLACK TIDE, level 50, in Chinatown) and
    Green Imp the last (9-7 PUMPKIN NIGHT, level 54, in Oscorp's lab, after Hob's GLIDER HANGAR).
    Their stats didn't change.
- **Tested in Studio:**
  - `problems()` finds nothing; every chapter's pool has 9 pieces. A million rolls for each
    difficulty and boss, elite and goon on 9-4 match the owner's table (Normal boss: Mythic 0.098%,
    Legendary 5.02%, Epic 5.05%), and every piece of the rolled rarities drops.
  - Headless fights at the recommended power, three teams, four seeds each: 9-4 (Symbiote) won in
    76 to 107 s, 0 or 1 hero falling; 9-7 (Green Imp) won in 76 to 115 s, 0 to 2 falling. About the
    same as before the swap, the last boss still the hardest.
  - On screen: 1-1's details show its nine pieces and "GOONS: E 5% R 30%"; 9-4 shows BLACK TIDE
    with the Symbiote and 9-7 PUMPKIN NIGHT with Green Imp on the lab map. Nightmare's longest
    lines fit. Playing 1-1 at the owner's rates, goons dropped 4 and 7 pieces in two runs (4.2 on
    average), each popping out of its goon; the result panel listed all 7 in their row.
  - The full bag: replayed 1-1 at 3x from the test save's 81 pieces until the bag held 100. In that
    run 2 pieces went in, the next ones popped out with "SOLD +10", the gems went up, and the
    result said "BAG FULL: 3 PIECES SOLD FOR +30 GEMS". No script errors.
  - The jump: followed a goon's drop on screen: it popped up to 37 px, hung half a second, arced up
    and across and landed on the BAG tile, whose icon bumped (scale 1.3). A sold one (sent by hand)
    stayed put with "SOLD +10" and faded. No script errors.
  - Not seen on screen: a loss with drops, and "+N MORE".
- **To watch:** at these rates a chapter 1 stage on Normal drops about 4 pieces, so the bag (100)
  fills in about 25 stages; from then on drops are sold until the player makes room.
- **Claude's proposals (the owner decides):** reading Common as Rare, one roll an enemy, keeping
  drops on a loss, and the eight-piece limit on the result panel.

### The battle line from the owner's prototype (2026-12-11)

- **The owner:**
  - First: the enemy positions "should be exactly like our heroes but basically mirrored".
  - Then, with a recording of their prototype: "everything is like fixed, pay attention to the
    spacing as well. thats how i want it".
- **The prototype** (measured from a still of its recording, on our 0 to 100 line):
  - Each team is a tight group in fixed places, and the middle between the teams is empty.
  - The heroes and pet stand at 17.4, 23.6, 30.1, 36.7 and 43.8, about 6.5 apart, taking turns on
    the lower and upper rows.
  - Five enemies stand at 69.9, 75.6, 80.8, 86.1 and 91.4, about 5.5 apart, the front one on the
    upper row.
  - Melee fighters still run in to hit and come back. The heights of the rows match ours.
- **Before:**
  - The heroes stood at 38, 30, 22 and 14 (8 apart), with the pet behind at 6.
  - The enemies stood at 62, 70, 78 and 86, the first on the lower row; a fifth went to 90.
- **Now:**
  - **Pet to the front** (the owner's, later on 2026-12-11): the back looked empty with no pet, so
    the pet moved in front of the heroes, and the owner then sent a still of the prototype as the
    look they want. The places and rows below match it exactly. (In between, the teams were moved
    10 left and 4.5 right from circles on a screenshot; the still replaced that.)
  - **Heroes** (`BattleConfig.HERO_HOME_X`): places 1 to 4 at 37, 30.5, 24 and 17.5. Places 1 and
    3 on the upper row, 2 and 4 on the lower one (`FighterView`'s `rowOf`), so the line takes
    turns from the pet. Each spot's row is the same as before; place 1 (FRONT RIGHT) moved from the
    lower row to the upper one.
  - **The pet** (`PetView`'s `PET_X`, and `tools/sprites/build.py`'s line-up): at 43.5, in
    front of the heroes (6.5 ahead of place 1), on the lower row, as in the prototype. The owner
    first kept it behind the heroes, then moved it to the front because the back looked empty with
    no pet (2026-12-11).
  - **Enemies** (`BattleConfig.ENEMY_HOME_X`): the nth of a wave takes the nth place, at 70, 75.5,
    81, 86 and 91.5. The first is on the upper row, then they take turns (`FighterView`'s `rowOf`).
  - **Bigger waves:** Infinite has 6 from wave 16 and 8 from wave 26. They keep 70 and 91.5 and
    spread out evenly between them. That's Claude's proposal: the prototype's recording shows five.
- **Checked:**
  - Every wave size from 1 to 8 worked out with the game's rules matches the prototype's places to
    within half a unit.
  - Lint is clean.
  - On screen, not yet: the owner's playtest was still running.
- **Not changed:** enemies still walk in from off the right edge (about 3 s). The prototype's run
  in within about half a second.

### Gear: power up, reforge, craft and auto sell (2026-12-11)

- **The owner:** "In UPGRADES add a gear tab. Gear tab should have: power up, reforge, craft".
  - Power up to level 5 with diamonds; after that, limit break +1 with a copy of the same gear;
    max level 10.
  - Reforge with ore, a new currency from story mode, to roll the grade (D to S).
  - Craft: each chapter has its own crafting material from story mode, which works as a pity: pieces
    can be crafted up to Legendary, Mythic and up can't.
  - Auto sell for gear.
- **Asked, and the owner's answers** (each was Claude's recommended option):
  - Reforge: each reforge shows the new grade next to the old one, and the player keeps the one
    they pick. The ore is spent either way.
  - Craft: the player picks the exact piece. Its cost is fixed by rarity, and its grade is rolled as
    a drop's is.
  - Auto sell: tick boxes for each rarity and grade. X is never sold, and Mythic can't be ticked.
  - A level gives +10% of the piece's stats, so a +10 piece has double its stats.
  - "Diamonds" read as gems, the game's only currency, whose icon is a diamond (Claude's reading).
- **Built** (the second pass below changed the costs, moved AUTO SELL to the BAG, added AUTO
  REFORGE and act tabs, and gave GEAR a blacksmith look):
  - **Where:** Heroes > UPGRADE has a third card, GEAR (an anvil), with the ore count and a red
    dot while a reforge waits for its choice. GEAR (`GearPage`) has four tabs: POWER UP, REFORGE,
    CRAFT and AUTO SELL, the gems and ore at the top, a grid of pieces on the left (`GearTile`)
    and the picked piece's details on the right. In the BAG, ore and the nine materials are under
    MISC; their OPEN goes to GEAR on REFORGE, or on CRAFT on the material's chapter, and GEAR's
    back arrow comes back to the BAG.
  - **Levels:** a piece has a level, 0 to 10 (`GearSave.level`), shown as "+N" on its picture
    and after its name everywhere gear is shown (BAG, gear picker, compare screen). Stats are
    times 1 + 10% a level (`GearStats.levelScale`). A level changes the team's gear, so the wave
    restarts when the menu closes, as for any gear change.
  - **Power up** (`Forge.powerUp`): levels 1 to 5 cost gems, the rarity's price times the level
    being bought (`GearConfig.POWER_UP_GEMS`): a Rare's five levels cost 10, 20, 30, 40 and 50
    (150 in all). Levels 6 to 10 are limit breaks: each uses up one spare copy, the same piece,
    not worn, not locked and not waiting on a reforge, the lowest level and worst grade first
    (`GearUpgrade.spareCopy`), shown before the tap. No gems. It goes in the gear log as
    "LimitBreak".
  - **Reforge** (`Forge.reforge`, `Forge.choose`): costs ore by rarity (`GearConfig.REFORGE_ORE`).
    The new grade is a fresh roll, D 20%, C 25%, B 25%, A 20%, S 10%, never X. The screen shows
    NOW and NEW ROLL side by side, and KEEP OLD or TAKE NEW decides. The new roll spins first (owner,
    2026-12-22: "i want it to be the numbers/stats aswell"): its grade, its percentage and its stats with
    their numbers, for 0.45 s. Then the stats land one by one from the top, 0.09 s apart, and the grade
    last (`REFORGE_FLICKER`, `REFORGE_LAND_STEP` in `GearPage`). A tap on either button while it spins
    lands it at once instead of choosing. In AUTO the STATS card shows each roll with its grade (dimmed
    if it wasn't kept) for 0.2 s, and its stats spin until the next one lands. The waiting choice is in
    the save, so it survives leaving the game; no other reforge can start until it's made.
  - **Craft** (`Forge.craft`): nine materials, one for each Act 1 chapter, which only that
    chapter's wins give (`GearMaterials`). A chapter strip picks the chapter; its nine pieces show
    their costs, Rare 20, Epic 60, Legendary 150 (`GearConfig.CRAFT_MATERIALS`). Mythics say DROP
    ONLY. A crafted piece goes to the bag ("Craft" in the gear log); a full bag can't craft.
  - **Auto sell** (a pass from 2026-12-24 to 2027-01-01, free since: "Selling gear" below;
    `AutoSellGrid`, `Forge.setAutoSell`): rows Rare, Epic and Legendary, columns D
    to S; tapping a row's name or a column's letter ticks the whole row or column. A ticked drop is
    sold the moment it drops, for the bag's SELL price (`GearUpgrade.autoSells`, in
    `PlayerDataService.storyDrop`, before the bag-full check). The battle's drop says "SOLD +N",
    and the result panel says "AUTO SOLD: N PIECES FOR +X GEMS".
  - **Story wins** pay ore and the chapter's material (`StoryConfig.WIN_ORE`, `WIN_MATERIALS`,
    times the difficulty's reward scale): ore 3, 5 or 10 and material 2, 4 or 8 for goons, elite
    and boss stages on Normal. The stage details and the result panel show both.
  - **Server:** `ForgeService` on the `Forge` remote ("PowerUp", "Reforge", "Choose", "Craft",
    "AutoSell"), the rules in `Forge` and `GearUpgrade`. The save gained `ore`, `materials`,
    `gearAutoSell` and the waiting reforge; `Progress.normalize` clamps levels and drops unknown
    materials, boxes and stale reforges. The test save and the admin refill give ore and every
    material.
  - **Icons** (`tools/ui/make_icons.py`, uploaded): the GEAR card's anvil, ore (a rock with amber
    crystals) and one for each material.
- **Tested in Studio:**
  - Rules, on a fresh test save: power up 1 to 5 cost 10, 20, 30, 40 and 50 gems; at 5 the next
    step needs a copy, refused without one; with one, +6 used the copy and no gems; with no copy
    left it's refused, and at 10 it's MAX. Too few gems is refused. Stats at +6 are 1.6 times
    +0. Reforge spent the ore and was refused while a choice waited; KEEP OLD kept the grade, TAKE
    NEW took the roll. A Mythic can't be crafted; a Rare cost 20 material. Bad auto sell boxes
    (Mythic, X) are refused; Rare D is sold, Rare X and S kept. `normalize` clamped a level of 99
    to 10 and cleared a stale reforge.
  - Story wins: 1-1, 1-6 and 1-9 goon stages paid 3 ore and 2 of their own chapter's material on
    Normal, 9 and 6 on Nightmare; a loss paid nothing.
  - On screen: UPGRADE's three cards; GEAR's four tabs; a power up (the badge, pip and tile went
    to +1, the button greyed when gems ran short); a reforge from D (NEW ROLL S, then TAKE NEW);
    a Legendary crafted (the material went 500 to 350, the bag 81 to 82); auto sell boxes ticked
    and kept after the server's answer. BAG > MISC lists ore and the materials in chapter order;
    ore's OPEN went to REFORGE, Mob Coin's to CRAFT on chapter 2, and the back arrow came back to
    the BAG. No script errors.
  - Not tested on screen: an auto-sold drop in a real story run, and the result panel's ore and
    material chips.
- **Claude's proposals (the owner decides):**
  - The numbers: gems to power up, ore to reforge, material to craft, and what wins pay. On
    Normal a win pays about 5 ore and 4 material on average, so a Legendary takes about 39 wins of
    its chapter (13 on Nightmare) and a Rare about 5.
  - The materials' names, looks and colors (one for each chapter's place and villains). A Codex
    naming pass, or the owner's art, could replace them.
  - A limit break takes no gems, only the copy. Selling still gives gems only, no ore.
  - The reforge odds are the drop odds (uniform), and REFORGE can't roll X.

### Gear, second pass: costs, auto reforge, acts, auto sell in the BAG, the forge look (2026-12-11)

- **The owner:**
  - "make upgrade 160 -> 320 -> 480 -> 640 -> 800": power up's gem levels, the same for every
    rarity. Claude read the trailing arrow as nothing more: levels 6 to 10 stay limit breaks.
  - "reforge 50 ore", with "a auto spin option (make it the same way we have made for emblems)".
  - Craft "works, but keep in mind that we need to able to scale it when we add more acts".
  - "auto sell should not be here, it should be in bag somewhere".
  - "change the ui a bit, so its not just our classic boring ui. maybe have a blacksmith theme".
- **Built:**
  - **Costs** (`GearConfig`): `POWER_UP_GEMS` is now the list 160, 320, 480, 640, 800 (2,400 from
    +0 to +5), and `REFORGE_ORE` is 50, for any rarity (by rarity from 2026-12-14).
  - **AUTO REFORGE** (`ReforgeAutoModal`, like `EmblemAutoModal`): REFORGE has AUTO beside its
    button. It opens AUTO REFORGE: GRADE C OR BETTER, B OR BETTER, A OR BETTER or GRADE S (grades
    the piece already has are dimmed), "50 ORE A ROLL", the ore the player has, and START. The
    GEAR screen then rolls every 0.35 seconds (`GearConfig.AUTO_REFORGE_INTERVAL`); AUTO turns into
    STOP, and the cost row counts the rolls. Each roll is one request ("AutoReforge",
    `Forge.autoReforge`): it costs 50 ore and keeps the roll only if it's better, so the piece never
    gets worse and no KEEP OLD / TAKE NEW waits. It stops at the grade, when the ore runs out, on
    STOP, on a tab change, when the GEAR screen closes, or if the server refuses. Picking another
    piece while it runs says STOP AUTO FIRST. The emblems' second tab (an instant roll for a
    gamepass) isn't copied.
  - **Acts** (`GearMaterials.gearChapter`, `acts`, `forAct`): which act and chapter a piece belongs
    to is answered in one place (Act 1's pieces only store their chapter), and
    `StoryRules.chapterGear` uses it. CRAFT now has a row of act tabs over the chapter strip, both
    built from the materials, so a new act's materials bring their tab and chapters. The BAG's
    materials open CRAFT on their act and chapter.
  - **AUTO SELL in the BAG** (a gamepass from 2026-12-24 to 2027-01-01: "Selling gear" below): GEAR lost its AUTO SELL tab. The BAG's GEAR tab has an AUTO SELL
    button where the other tabs say RAREST FIRST; it opens an AUTO SELL screen with the same grid,
    whose back arrow returns to the BAG.
  - **The forge look** (`ForgeTheme`, Claude's design): the GEAR window and AUTO REFORGE have an
    iron frame with brass rivets and a brass title plaque, soot inside, a glow breathing along the
    bottom and a few embers drifting up. The panels are riveted iron plates. The buttons are hot
    metal (orange) when they can be used and cold iron when they can't; AUTO, KEEP OLD and the act
    tabs are brass. The tabs have icons: a hammer (POWER UP), a flame (REFORGE) and the anvil
    (CRAFT). A power up or craft swings a hammer onto the piece's picture, with sparks and a jolt;
    a reforge throws sparks; an auto roll that improves the grade throws more.
  - **Art** (uploaded): `tools/ui/make_ui_sprites.py` draws three button slices (ember, iron,
    brass) and the iron plate (`UiIcons.Slices.Buttons.Ember/Iron/Brass`, `Panels.Forge`);
    `make_icons.py` draws the hammer and the flame (`UiIcons.Hammer`, `Flame`).
- **Checked:** selene (no errors or warnings) and stylua. **Not tested in Studio yet:** both Studio
  windows were in a playtest Claude didn't start, so nothing above has been run.
- **Claude's proposals (the owner decides):**
  - The forge look as a whole, its colors and effects. It is only on GEAR and AUTO REFORGE.
  - AUTO REFORGE keeps only better rolls (rather than asking each time), and stops at S: X can't be
    rolled.
  - An instant reforge (a number of rolls at once, for a gamepass) like the emblems' second tab.

### Gear, third pass: reforge odds, story ore and material (2026-12-11)

- **The owner:** "Change the reforge rates S: 0.2% A: 4.8% B:15% C 30% D 50%", and "wire in so each
  chapter material + ore is dropped from subsequent story mode", with a video of the rates in a
  game whose chapters have five stages (goons, goons, elite, elite, boss).
- **Built:**
  - **Reforge odds** (`GearConfig.REFORGE_ODDS`, `GearUpgrade.reforgeQuality`): a reforge, and each
    AUTO REFORGE roll, first picks a grade by those odds, then a quality anywhere inside that grade's
    band. It never rolls X. Drops keep the old odds (the plain bands). REFORGE shows the new odds.
  - **Story ore and material** (`StoryConfig.WIN_MATERIALS`, `WIN_ORE`, `ORE_CHAPTERS_PER_STEP`,
    `BOSS_FIRST_CLEAR_MATERIALS`, `StoryRules.winPay`). Read from the video, on Normal (replaced on
    2026-12-14, see "Gear: reforge by rarity, story ore and material rebalanced"):
    - Material by stage: 3, 4, 5, 6, then 10 for the boss, the same in every chapter.
    - Ore by stage: 2, 3, 4, 5, 6, plus 1 for every two chapters before this one.
    - Hard doubles both, Nightmare triples them (each difficulty's `rewardScale`).
    - A boss's first win on a difficulty pays double material.
    All 25 stages readable in the video match this. The chapters are counted through every act
    (`StoryRules.chapterIndex`), so a new act keeps raising the ore.
  - **Our chapters** have 3, 5, 6 or 7 stages, not 5. Each stage takes the step of its place in its
    chapter (`StoryRules.payStep`), and a boss always takes the boss step (chapter 9 has two).
  - **On screen:** the stage details' loot grid is now two rows of six. After the chapter's nine
    pieces come the chapter's material and ore, each with its count, as in the video. The result
    panel already showed both.
- **Checked:**
  - selene (no errors or warnings) and stylua.
  - The reforge roll's source run in Studio for a million rolls: S 0.20%, A 4.80%, B 14.99%,
    C 29.90%, D 50.11%, never X.
  - The pay formula against the video's numbers.
  - **Not tested in a playtest yet:** the main place was in the owner's playtest.
- **Claude's choice (the owner decides):** the mapping of our 3, 6 and 7 stage chapters onto the
  video's five steps.

### Smoother, snappier fights (2026-12-11)

- **The owner:** "why do i feel like our fighting isnt as smooth as theirs", with recordings of
  another pixel auto battler at 1x. Their characters have about as few poses as ours: the smoothness
  is in how they move and in the effects. Their dashes are near blinks (half the screen in one or two
  frames) with trails; hits stop for a moment; slashes sweep.
- **Built:**
  - **Gliding** (`FighterView.moveTo`, `glide`): the server sends a fighter's place once a step
    (10 a second). Each fighter now glides along the places it gets, MOVE_BUFFER (0.04 s) behind,
    drawn every frame. Before, each place started its own 0.1 s tween, so a late step stopped the
    fighter and steps that came together made it jump. The server sends the real seconds per step
    with each batch (`BattleService`), as an ultimate's animation runs at 1x at any speed.
  - **Hit stop** (`FighterView.hitStop`, `BattleView` HIT_STOP_TIME, CRIT_STOP_TIME): a normal hit
    freezes the attacker and the target for 0.07 s (0.11 s on a crit, never under 0.035 s), and the
    target shakes. A melee hit lands as the lunge reaches the target (LUNGE_OUT_TIME), which starts
    as the dash lands.
  - **Blink dashes** (`BattleConfig.DASH_SPEED`, the owner's choice): melee fighters cover any
    distance in one step, both ways, instead of going at 8 times their walking speed (about half a
    second each way). The client draws the step with a fast start and a soft landing
    (DASH_EASE_POWER). This changes balance: a melee fighter's trip (dash, hit, STRIKE_PAUSE, dash
    back) now takes about 0.5 s, so its attackInterval sets its rhythm again; before, the trip of a
    back-row melee hero took longer than its interval.
  - **Dash dust and afterimages** (`kickDust`, `trail`): a puff of dust as a dash sets off. Speedsters
    also leave a trail of fading afterimages tinted with their color, laid by distance so a blink
    still leaves one. The owner found them too much on everyone and kept them for speedsters only:
    `speedster = true` in `HeroDefinitions` (Speedy Silver so far; the owner says when a new hero is
    one).
  - **Sweeping hits** (`Effects.strike`): a normal hit's effect swings in as it grows and drifts on in
    the hit's direction, instead of only growing in place. Ultimates are unchanged.
  - **Enemies run in** (`BattleConfig.ENEMY_ENTER_DISTANCE`, `ENEMY_ENTER_TIME`; the owner: "the
    enemy walk up to their positions are way to slow, it should be pretty much instant", with a
    recording at 1x and 2x): each enemy appears 32 right of its place, so the wave's line comes in
    together from the right edge, and runs in in 0.4 battle seconds, fast at first and slowing as it
    gets there. They used to walk in at their walking speed from x 106 on, 7 apart: 3 to 8 seconds,
    in which neither side could attack. `moveSpeed` is no longer used in battle.
- **Checked:** selene and stylua. In a playtest (before blink dashes): no script errors; over 8
  seconds the effects all fired, and fighters' places sampled every frame showed no stops mid-move.

### Heroes: the UPGRADE pop-up, INDEX badges and the COLLECTED bar (2026-12-11)

- **The owner:** "For upgrade menu make the popup menu not be a standlalone menu, it should still be
  a popup menu but it should keep heroes tab open", "For index menu fix the placement of badges",
  "For index menu, make COLLECTED bar cooler".
- **Built:**
  - **UPGRADE is a pop-up** (`UpgradeHub`, `HeroesMenu.showScreen`): the UPGRADE tab opens it over
    the Heroes window, which stays open behind it on the page it was on. X, or a tap outside it,
    closes just the pop-up; it has no back arrow now. EMBLEMS and GEAR are still screens of their
    own, and their back arrows go back to the Heroes window with the pop-up over it. This replaces
    "UPGRADE became a screen of its own" above.
  - **INDEX badges** (`buildGridTile`): the team badge (✓ FR and so on) sat on the heroes' heads and
    the emblem on their bodies. Now each hero stands on the card's floor (the art's box takes the
    art's own shape, from `SpriteSheets`), at most 0.72 of the card tall, and the badges sit in a row
    in the corner above its head: the team badge, then the emblem. The TEAM grid's cards are
    unchanged.
  - **The COLLECTED bar** (`Client/Heroes/CollectionBar`, Claude's design): a gold star on a turning
    sunburst, COLLECTED and the count, then a bar of one cell per hero. Owned heroes light the cells
    from the left, the commonest first and the rarest last, each in its rarity's color (Secret's and
    Divine's shimmer like their card rims), with a shine running over the lit part; the percent at
    the end. Opening INDEX fills it from empty, the cells popping in as the count climbs. A full
    collection says COMPLETE! and turns the rim gold.
- **Checked:** selene and stylua. In a playtest on the test save: the pop-up over TEAM, a tap outside
  and X close only it, EMBLEMS' back arrow returns to it; INDEX's fill animation and its full state
  (54/54, COMPLETE!); the badges end above the art on every team hero's card. The final badge row
  (team badge and emblem side by side) was measured, not seen with an emblem on screen, because the
  owner was using the playtest by then.
- **Second pass, the same day.** The owner, on the TEAM roster's cards: "change the BR,BL,FL,FR to
  just be a checkmark now and move it to top right corner. This is to big and covers to much", "for
  emblems, can you move it just under the origin", "change so its 5 hereoes instead of 6"; and on
  INDEX: "We honestly dont need any status of what we have at all (only that we own it)".
  - TEAM roster: 5 cards a row (`GRID_COLUMNS`). A hero on the team gets a small square emerald
    checkmark in the card's top right corner; the place's name (FR and so on) is gone from it. The
    emblem sits under the origin icon, in the column of role and origin icons.
  - INDEX cards: no team badge, no emblem and no level. The owned line says OWNED or NOT RECRUITED (or READY TO USE since 2026-12-22, see "Secret and Divine hero items").
    The badge row above the art is gone, and the art may be 0.9 of the card tall again (still
    standing on the card's floor).
  - Checked in a playtest: 5 a row; checkmarks on Deathpool and Death Monger; Deathpool's emblem
    under its origin; their INDEX cards say OWNED with no badges.

### Pets: the owner's redrawn bodies, with the old skill pieces (2026-12-11)

- **The owner:** redrew 18 of the 25 pet sheets "because the style was not consistent" (thick ink
  outlines, flat shading, the same 1229x819 sheet with three poses on top and a few effects under
  them). The other seven (Alliloki, Batty, Cosmoze, Geese, Jeffy, Locky, Throggy) stay as they are.
  `goliath.png` and `toothlaser.png` were typos for Behemoth and Toothlasher (the owner renamed
  them back). "Replace the models and keep the effects the same", and the owner reviews each pet
  by hand for any that need redoing.
- **Built:**
  - The 18 pets' poses come from the new sheets: parts 1 and 2 idle, 3 the action pose. Pizza Dog's
    second idle pose takes its tail-wag lines along (`[5, 1, 2, 4]`, action 6).
  - Their skill pieces still come from the old sheets, kept in `src/assets/Pets/old_effects/` and
    named in each pet's `effectsSheet` in `heroes.json` (its source, alpha and dilate). `build.py`
    numbers that sheet's parts on their own, so the Rare batch's part numbers and Codex's concepts
    for the other batches (which name pieces on the old sheets) still hold. A piece cut from an
    `effectsSheet` must have a height or width, or the cut stops (otherwise it would follow the new
    body's scale).
  - Cut and uploaded: 54 images (each pet's battle sheet, portrait and picture). The 24 skill pieces
    of the Rare batch came out byte for byte the same, so they kept their uploads.
- **Checked:** `pets-preview.png` (every frame whole, Pizza Dog's wag lines with its second pose)
  and `pets-lineup.png` (every pet sized against a hero). The luau step gave no warnings.
- **For the owner's review:** Grand Protector is now drawn standing coiled but still `flies`
  (hovers over a shadow). The skill pieces are in the old style, and Codex's looks for the unbuilt
  batches were written for the old bodies.

### Admin mode: the TEST LAB (2026-12-11)

- **The owner:** "Can you create me fast way so i can test with a dummy/multiple dummies for all
  pets and characters 1 by 1". The design is Claude's (proposal).
- **Built:**
  - A TEST LAB button in the admin panel's BATTLE row (covered while admin mode is off). It closes
    the panel and opens the lab's bar over the battle, under the PAUSE row
    (`Client/Admin/TestLab`).
  - The bar: < and > step through every hero (Tanks, Fighters, Ranges, Supports, each by name) or
    every pet (Rare to Divine, each by name), with the portrait, name, place in the list and the
    ultimate or skill. Below: HEROES or PETS, 1, 3 or 5 dummies, ALLIES (heroes only), REPEAT,
    FIRE! and EXIT. Keys: left and right step, up and down switch heroes and pets, space fires, R
    is REPEAT, and 1, 3 and 5 set the dummies. Steps sent within 0.2 s go as one.
  - The lab battle (`BattleSim.startLab`, `BattleService.lab`, the `Lab` command on the `Admin`
    remote): wave 1 against Street Punk dummies, standing in their places from the start so every
    ultimate reaches all of them. They never attack and never fall: a hit that would fell one fills
    it up again, and each has 60 times the heroes' average attack in HP, so hits show on the bars.
    A hero stands in the front place at its admin-save level, alone or with the save's team behind
    it (ALLIES); a pet comes at grade S with the save's team. AUTO goes off, and the pet's timer
    doesn't run by itself, so only the subject fires: 1 s after it loads, again on FIRE! (the hero
    is charged and asked for, the pet's timer set to 0), and with REPEAT every time 2.5 s pass with
    nothing playing.
  - EXIT, a jump to a wave or the boss, or turning admin mode off ends the lab: the battle starts
    over on the save's checkpoint with its team, pet and AUTO, and the bar goes (`State` says
    whether the lab runs). Changing the team or pet meanwhile waits for it to end. CLEAR WAVE is
    refused while it runs, so a lab pays nothing: no wave is ever cleared.
- **Checked in a playtest:** Angry Hero against 5 dummies with REPEAT fired its ultimate 3 times in
  12 s; Pizza Dog with the team fired once by itself and once for each FIRE!; no dummy fell or hit
  back, and a dummy at 1 HP filled up again. The keys switched to PETS, stepped to Pizza Dog and
  set 1 dummy. EXIT and turning admin mode off each closed the bar and started the save's
  checkpoint again with its AUTO. CLEAR WAVE was refused in the lab, and an unknown hero or 9
  dummies were ignored.
- **Not covered:** revives (Phoenix's, a Support's) need a hero down, and dummies never hit back.
- **The team switches (2026-12-15):** the owner: "i also want us to have so you only test the hero
  you have active, if i press allies on then i basically want them to idle ... U can add a seperate
  toggle for team asecnion", then "i should be able to activiate/idle them".
  - With ALLIES on, a third row shows TEAM IDLE / TEAM ACTIVE (key I) and TEAM ASCEND (key T).
  - TEAM IDLE is the default: the allies stand in their places with no attacks, energy,
    ultimates, passive or gear abilities (`TeamMember.idle`), so the tested hero is the one to
    watch. TEAM ACTIVE lets them fight as before.
  - TEAM ASCEND puts every ally that can ascend in its ascended form; off, they're in base form,
    whatever the save has. ASCEND does the same for the tested hero (off is now its base form,
    even if the save's has ascended).
  - Checked in a playtest: idle allies landed no hits in 8 s while the tested hero fought; active
    ones fought and charged. The test save's team is all Divines, which don't ascend, so TEAM
    ASCEND changed nothing there.

### Heroes: the final roster's art, class changes and the vault (2026-12-12)

- **The owner:** the characters in `src/assets/Heroes/<class>/` are the official ones, Secrets and
  Divines aside ("we're going to change their models"); many were redrawn "so we can get
  consistency". Answers, 2026-12-12: `panther.png` is Panther Hero's new look; heroes left out get
  vaulted, not deleted; a hero in another class's folder has changed class; `engima` is Enigma, and
  `invisible_guy` is Invisible Warrior.
- **What the folder holds** (70 sheets, all PNG):
  - 28 heroes' sheets, byte for byte the same as before. `heroes.json` points at their new paths.
  - 19 heroes redrawn on the 1229x819 layout of the redrawn pets: Claw Mutant, Giant Buster, Death
    Monger, Akoya, Mpaku, Trunk, Battle Machine, Flame Hero, Green Imp, Hellene, Mad Robot, Storm
    Mutant, Arrow Hero, Red Skeleton, Rocket Vermin, Deceptive God, Stretchy Hero, Invisible Hero,
    Invisible Warrior, and Panther Hero's new look. Some are new designs (Death Monger and Panther
    Hero carry spears, Flame Hero is a blue suit with fire, Claw Mutant a tank top and jeans), and
    their effect pieces are new too: some ultimates' pieces are gone (Giant Buster's beam, Flame
    Hero's tornadoes, Mpaku's gorilla spirit). They aren't wired yet: each ultimate names pieces of
    its old sheet, so they wait for the heroes' kits to be redone. The game keeps their last cut.
  - 22 characters that aren't heroes yet: 14 new (Condor, Cross Skeleton, Dr Squid, Job Master, Mr
    Positive, Stinger, Cowseye, Electric, Zapper, Enigma, Bosspin, Gravelman, Reptile, Rino) and 8
    older sheets (America Maria, Magika, Rowg, Gamble, Skull Rider, Wung, and Jean Gravy and Jugg
    Titan redrawn).
  - Mind Professor (a Secret) is in it, unchanged; the other Secrets and Divines aren't.
- **Built:**
  - Renamed `invisible_guy.png` to `invisible_warrior.png` and `engima.png` to `enigma.png`.
  - Classes: Claw Mutant is a Fighter; Beasto, Mpaku, Trunk and Invisible Warrior are Tanks. Only
    the class changed: their stats and ultimates are still their old class's until their kits are
    redone (a note above each in `HeroDefinitions`).
  - The vault: `Features/Heroes/HeroVault.luau` holds Trunk King's definition, moved out of
    `HeroDefinitions`, so the game treats it as gone (no summons, not in the INDEX, TEAM list, test
    save or TEST LAB; a saved team fights without it). Its art, ultimate kind and scene, sounds and
    bond titles stay, and so does a save's level, grade, bond and emblem for it. Gear a vaulted hero
    wore goes back to the bag (`Progress.normalize`). To bring one back, move its entry back.
- **Checked in a playtest:** 53 heroes, Trunk King in no summon pool and not on the test save; a
  built save that owned Trunk King at level 40, in front, wearing a piece, kept the level, got the
  piece back in the bag and fielded the other three with the front place open; the best team left
  it out. The INDEX showed 53 / 53 and its CLASS filter follows the new classes.
- **Next:** the heroes' kits, class by class (owner, 2026-12-12): every hero gets a passive and its
  ultimate is reviewed against the status effects and stats. The plan is `docs/HERO_KITS.md`.

### Heroes: all 88 in the game, without the pixel filter (2026-12-12)

- **The owner:** "replace all character models and add all our new ones (vault those who doesnt
  exist anymore. Also no filter when doing cutout. Ignore abilities for now". Before that: "Then
  lets do no filter at all", after comparing the art with no filter, the filter and a stronger one.
  The final list is 88 characters in `src/assets/Heroes/<class>/<rarity>/` (Rare 20, Epic 20,
  Legendary 21, Mythic 13, Secret 7, Divine 7), Secrets and Divines included.
- **No pixel filter:** `"filter": false` in `pixelGrid` (`tools/sprites/heroes.json`). Battle images
  (fighters, pets, effects) are only resized, smoothly; `SpriteSheets.pixelFilter` is false, so
  `BattleLayout.resampleMode` draws them smoothly on every screen. Backgrounds, menu pictures and
  kept cuts (Trunk King, Demise) are as before. 936 images changed and were uploaded.
- **The roster:**
  - 27 heroes kept their art (new paths only). 26 got their redrawn poses from the new sheets
    (Gauntlet Titan's ultimate pose is the snap). Their attack, hit and ultimate effect pieces still
    come from their old sheets, kept in `src/assets/Heroes_old_effects/` and named by
    `effectsSheet` (sized against the old sheet's body), so every ultimate looks as before. Their
    head icon and card now come from the new first idle pose.
  - 35 new heroes, with the owner's names, rarities, classes and origins. The ones drawn on a story
    enemy's sheet reuse that enemy's part numbers. Until their kits are made they have stand-in
    ultimates of the generic kinds (Tanks and Supports ShieldWall, Fighters Unibeam, Range
    ArrowRain, stronger with rarity) and their class's average stats at their rarity; sounds and
    bond titles use the defaults.
  - Rarities moved to the owner's list: Symbiote Vigilante Legendary, Invisible Hero Secret, Oracle
    Secret, Dr Demise Divine, Mind Professor Mythic. Classes and origins already matched.
  - Nothing more to vault: every current hero is in the final list (Trunk King stays vaulted).
- **One height for everyone** (owner, 2026-12-12: "Lets do everyone the same, i will later hand
  pick which ones need to be larger after i do manual review"): the 13 heroes with a `displayScale`
  (Angry Hero, Rock Hero, Shield Hero, Symbiote Vigilante, Claw Mutant, Insect Man, Steel Mutant,
  Gauntlet Titan, Giant Buster, Stone Giant, Beasto, Mpaku, Hellene; 1.05x to 1.3x) lost it, so
  every hero's body is 180 grid pixels tall and its effects shrank with it. 114 images re-uploaded.
  The lineup is `build/sizing/lineup.png`. Story enemies and bosses keep their sizes.
- **The owner's size review** (2026-12-12): "these characters are slightly small and needs to get
  slightly bigger to match others", then, with a line drawn at Wung's head: "make the top of their
  heads this big (when no accessories are included)". The rule: the top of the head, leaving out
  horns, crowns, tails, tentacles, flames and antennae, is 180 grid pixels above the feet, like a
  hero at 1x. `displayScale`: Hellene 1.304, Dr Squid 1.24, Deceptive God 1.247, Skull Rider 1.239,
  Stinger 1.216, Proxima Night 1.17, Shukri 1.152 (to the top of her head, not her piled-up
  braids), Empathy Alien 1.145, Magika 1.083, Metal Surfer 1.135 (owner: "Dont include his surfboard
  in that measure": 180 from where his front foot stands on the board, which adds 24 below). The check is `build/sizing/headline.png`. Head tops were read by eye, so they
  are within a couple of pixels.
- **Naturally bigger heroes** (owner, 2026-12-12, "some characters that are naturally bigger"):
  `displayScale` 1.2 for Rino, Reptile, Bosspin, Cull Obsi, Rock Hero, Steel Mutant, Symbiote
  Vigilante, Senti Robot, Giant Buster, Jugg Titan, Angry Hero, Crisis, Onslay and Gauntlet Titan;
  1.1 for Mpaku, Invisible Warrior, Beasto, Gravelman, Mad Robot, Conqueror and Infinity Mad Robot.
  122 images re-uploaded; the check is `build/sizing/big21.png`.
  Then (owner): Onslay 1.15, Rino 1.1, Infinity Mad Robot stays 1.1, and Metal Surfer down to 1.07.
  Then: Symbiote Father, God Killer, Oracle, Professor Magnet and Red Witch 1.1; Hellene 1.05x
  smaller (1.304 to 1.242).
- **Depth** (owner, 2026-12-12, asked why heroes looked bigger in some places, then "Yes, add
  depth"): the battle never sized fighters by place; the difference was the heroes' own sizes. Now
  fighters on the upper row (farther from the camera) are drawn at 0.92 of their size
  (`BattleLayout.ROW_SCALE`), for heroes and enemies alike, with everything sized from the fighter
  (effects, shields, auras); HP plates keep their size, the pet stays on the lower row at full
  size, and a dash to the other row keeps its own row's size. Checked in a playtest: the upper
  row's boxes are exactly 0.92 of the lower row's.
- **More sizes** (owner): Reptile 1.05x smaller (1.143), Rino 1.05x bigger (1.155), Hellene 1.05x
  smaller (1.183), Proxima Night 1.05x smaller (1.114), Rocket Vermin 1.15x smaller (0.87).
- **Stone Giant redrawn** (owner, 2026-12-12: "I also changed the stone giant model"): new sheet
  at `src/assets/Heroes/Tanks/Legendary/stone_giant.png` (1229x819; poses 1-2 idle, 3 attack, 4 the
  club slam as the ultimate pose, 5 hit, 6 death). Like the other redrawn heroes his effects stay
  the old sheet's (`src/assets/Heroes_old_effects/StoneGiant.png`, from git's
  `src/assets/Tanks/stone_giant.png`); the new sheet's own orange effect pieces wait for his kit.
  Then (owner): Stone Giant 1.45x.
- **Place names swapped** (owner, 2026-12-12: "our FL, FR, and FL are reversed, same for the
  back"): `TeamSlots.NAMES` is now FRONT LEFT, FRONT RIGHT, BACK LEFT, BACK RIGHT for places 1-4
  (short FL, FR, BL, BR). Only the names changed: the places, their spots in the battle and the
  card order in HEROES and SWAP are the same, so place 1 (the rightmost card, furthest right in
  the battle) is now called FRONT LEFT. The notes above that say place 1 is FRONT RIGHT are older.
- **Next:** the kits (`docs/HERO_KITS.md`), whose rules wait for the owner's approval.

### Pets: step 5, the Epic batch (2026-12-13)

- **What it is:** batch P1 in `docs/BUILD_PLAN.md`: the five Epic pets' skill scenes, built by
  Claude in Codex's looks (`docs/PET_CONCEPTS.md`, Part B); the skills' numbers are Claude's plan
  (`docs/PET_PLAN.md`), already in `PetDefinitions`.
- **For every pet:** `PetView.move` sends the pet across the field and back (a tweened `Shift`,
  its flier shadow goes too); with a hop of the same length it leaps. Scenes get `moveTo`, `home`
  and `feetNow`. The pet still faces right on the way back.
- **The pieces:** numbered on each pet's `old_effects` sheet (Batty's own sheet), under
  `skillEffects` in `heroes.json`; 28 images, uploads in `build/p1_uploads.json`.
- **The five scenes** (`Client/Battle/Pets`, registered in `BattleView`'s `PET_SCENES`):
  - Morris, `QuillDrop`: wings open and a hop; three quills (tan, blue, tan) loft over the back
    enemy and hang tip down over a gold oval, then drop one after another, a gold glint on each hit;
    a loose feather and dust as it lands. FUFF-THUNK!
  - Batty, `GhostStep`: Codex's look was a team dodge; the plan's skill Blinds the enemies, so
    Batty swims through the enemy line in its stretched pose with a ghost trail, pale mist at each
    enemy's feet and a little ghost in each face as it passes, then floats home. FOOOF!
  - Invincible Dog, `HoldTheLine`: a crouch, a vault ahead of the team into a burst of dust with a
    red ring flat on the ground for the Guard's length, a bark (gold sound brackets), a white glint
    on each hero, nearest first, then a spring home. STAY BACK!
  - Toothlasher, `RamCheck`: a hoof scrape, a low leap at the front enemy, a blue-white starburst,
    a ring on the ground and a silver crescent skidding off the contact, then a hop home. KLOK!
  - Toothhustler, `RainbowRelay`: a rainbow star between its horns, a leap, and a rainbow pulled
    from its horns back over the team, touching down on each hero in turn with a blue oval and a
    rainbow fan. GO-GO-GO!
- **Checked** (Studio, TEST LAB): each pet against 1, 3 and 5 dummies, each fired; no client or
  server errors. One video per scene: every beat shows, the word once, the statuses' markers
  (Bleed and Moonless, Blind, Guard, Armor Break, Haste) on the right fighters, the pet home at the
  end, and the heroes kept fighting while the scenes played.
- **Next:** the Legendary batch, P2 (Jeffy, Alliloki, Baby Trunk, Locked, Locky, Cosmoze).

### Pets: step 5, the Legendary batch (2026-12-13)

- **What it is:** batch P2 in `docs/BUILD_PLAN.md`: the six Legendary pets' skill scenes, built by
  Claude. Jeffy's, Locked's and Locky's looks are Codex's (`docs/PET_CONCEPTS.md`, Part B);
  Alliloki's is Codex's turned to the reworked skill; Baby Trunk's and Cosmoze's skills were
  reworked with a "New" look in `docs/PET_PLAN.md`, drawn by Claude.
- **The pieces:** numbered on Baby Trunk's and Locked's `old_effects` sheets and the other four's
  own sheets, under `skillEffects` in `heroes.json`; 38 images, uploads in `build/p2_uploads.json`.
- **The six scenes** (`Client/Battle/Pets`, registered in `BattleView`'s `PET_SCENES`). These
  skills have two or three steps, and each scene lands each step's contacts on its own beat:
  - Jeffy, `SnackAttack`: a crouch, a leap at the weakest enemy with a big blue splash and an oval,
    a short second hop for a smaller splash on the next weakest, a belly slide home, and green
    crumbs falling on every hero with a green ring as they heal. CHOMP-CHOMP!
  - Alliloki, `LookOverThere`: a leap forward that shakes out a see-through green decoy, which
    stands out front on a green oval and winks; green wisps fly from it to each enemy and its smoke
    hangs on them (Despair), while gold-green stars fly back to the heroes (energy). PSST!
  - Baby Trunk, `RootWall`: a stamp in a fan of roots and dirt; roots burst up in front of each
    enemy in reach, nearest first, and an arched root wraps its legs for the hold; leaves float
    back to every hero with a green glow and ring (Regen). TWIG-LOCK!
  - Locked, `BellowsBreath`: an inhale, a flap up and forward, a narrow streak across the enemies in
    reach for the first breath, a recoil, then a broad flame for the second with a burst on each
    (Burn), and a glide home with a violet crescent. FUFF-FWOOSH!
  - Locky, `PocketOutlet`: the clasp lights and a blue portal turns in front of Locky; a floor
    outlet opens under each hero, nearest first, and sends a star and a spray of light up into it,
    then zips shut. PLUG IN!
  - Cosmoze, `PsiPush`: a violet orb at its helmet; a violet beam on a violet disk holds the back
    enemy for the stun's 2 s with pebbles drifting up around it; then a psychic ring ripples out
    across the screen with a wave and sparkle on each enemy (Weaken). PSI-CLICK!
- **Checked** (Studio, TEST LAB): each pet against 1, 3 and 5 dummies, each fired; no client or
  server errors. One video per scene; two fixes after the first videos: Baby Trunk's roots were
  hidden behind the enemies (now drawn in front of their legs), and Alliloki's decoy overlapped it
  (now further out front). Every beat shows, the word once, the status markers on the right
  fighters, the pet home at the end, and the fight kept going.
- **Next:** the Mythic batch, P3 (Geese, Throggy, Fenris, Hell Dino, Behemoth).

### Pets: step 5, the Mythic batch (2026-12-13)

- **What it is:** batch P3 in `docs/BUILD_PLAN.md`: the five Mythic pets' skill scenes, built by
  Claude. Geese's, Fenris's and Hell Dino's looks are Codex's (`docs/PET_CONCEPTS.md`, Part B);
  Throggy's is Codex's hammer charge turned to the reworked storm; Behemoth's skill was reworked
  with a "New" look in `docs/PET_PLAN.md`, drawn by Claude.
- **The pieces:** numbered on Geese's and Throggy's own sheets and on Fenris's, Hell Dino's and
  Behemoth's `old_effects` sheets, under `skillEffects` in `heroes.json`; 31 images, uploads in
  `build/p3_uploads.json`.
- **The five scenes** (`Client/Battle/Pets`, registered in `BattleView`'s `PET_SCENES`):
  - Geese, `GrabBag`: the cat sits, bounds forward in its tentacle pose, and a pink tentacle
    unspools from its mouth to the enemy with the most HP, a hooked tip on the end (stretched and
    turned each frame, so it follows the enemy). It cinches with a pink star over a dark swirl (the
    hit and Weaken), then reels back with a glowing bundle on the tip, the stolen special (Seal).
    YOINK-SNAP!
  - Throggy, `ThunderCroak`: a crouch and a jump with the hammer crackling; the croak sends a flash
    up, and a bolt comes down on every enemy on the screen, nearest first, bursting at its feet;
    then a cyan ring, a star and a speed streak on each hero (Haste). KA-CHARGE!
  - Fenris, `TwoWolfHunt`: a green spirit wolf rises out of its shoulders; the black wolf leaps at
    the front enemy (a slash, a burst and a green ring) while the spirit's head arcs to the back one
    for a second burst (Bleed and Slow on both); a hop home in dust. GRR-RAAH!
  - Hell Dino, `FurnaceRoar`: a duck, then the roar: nested crescents burst from its jaws over a
    hot glow, and their front edge rolls across the screen; each enemy it passes gets a gold star,
    rubble and an orange ring (Armor break). BRAAARR!
  - Behemoth, `SpikedPlating`: it bunches and lunges, plates peel off its back and fly to the
    heroes, nearest first, and snap shut in front of each under a blue hex shell with a ring
    underfoot (Guard); a gold chevron hangs over it while they hold. Its second step, two seconds
    later, is the module's `step`: the plates flip open into spikes with a spray of shards
    (Reflect). KLIK-KLANK!
- **Checked** (Studio, TEST LAB): each pet against 1, 3 and 5 dummies, each fired twice; no client
  or server errors. One video per scene: every beat shows, the word once, the status markers on the
  right fighters (Weaken, Haste, Bleed, Slow, Armor Break, Guard, Reflect; Geese's Seal lands, but
  its marker wasn't clear in the video's frames), the pet home at the end, and the fight kept going.
- **Next:** the Secret and Divine batch, P4 (Grand Protector, Fon Fong Fan, Allyoth, Phoenix).

### Pets: step 5, the Secret and Divine batch (2026-12-13)

- **What it is:** batch P4 in `docs/BUILD_PLAN.md`: the Secret and Divine pets' skill scenes,
  built by Claude in Codex's looks (`docs/PET_CONCEPTS.md`, Part B). With it every pet's skill has
  its own scene, and step 5 of the pets is done.
- **The pieces:** numbered on the four pets' own sheets, under `skillEffects` in `heroes.json`
  (with their heights and widths); 25 images, uploads in `build/p4_uploads.json`.
- **Revives:** `BattleView` now marks a contact whose Heal brought a fallen hero back
  (`revived = true` on `PetScene`'s Contact), so a scene can tell the revived hero from the others.
- **The four scenes** (`Client/Battle/Pets`, registered in `BattleView`'s `PET_SCENES`):
  - Grand Protector, `Breakwater`: a water spiral at the dragon's mouth, then a wave rises under
    each hero, nearest first, and folds into a clear hex dome over them with a ripple underfoot
    (Guard). HUSH-WHOOM! Its second step is the module's `step`: the domes sink into a splash and
    a drop on each hero (the delayed Guard).
  - Fon Fong Fan, `JadeLattice`: a jade orb gathers at the jaws, then a hop and a green shot to the
    focus, where a lattice cracks over it with a spark (Armor break). KRAK-SPLIT! Jade crescents
    fly from it to the others, each bursting in green with a ring underfoot (Slow).
  - Allyoth, `Stormmouth`: a dark storm bank spreads from its mouth across the enemies, a purple
    bolt and ring on each as it passes (Despair); then it surges to the gulp target, a swirl closes
    on it with a star, and it drifts home. GULP-BOOM! With no enemy left for the gulp, the word
    goes on the first one the storm hit.
  - Phoenix, `SecondSunrise`: a rear and a dive, a star arcs to the fallen hero; a golden oval
    opens under them, a fire pillar rises and the emblem spreads, and they stand back up. RISE UP!
    Sparks arc to the heroes still standing with a ring under each (the heal and energy), a feather
    falls, and Phoenix rises home. With nobody down, the same scene plays on Phoenix's own spot
    without the pillar.
- **Checked** (Studio): each pet in the TEST LAB against 1, 3 and 5 dummies, each fired twice; no
  client or server errors. One video per scene: every beat shows, the word once, the status
  markers on the right fighters (Guard, Armor Break, Slow, Despair), the domes' step about three
  seconds later, the pet home at the end, and the fight kept going. The TEST LAB's dummies don't
  attack, so Phoenix's revive was checked in a real fight instead (admin mode, UNKILLABLE off,
  wave 97): a hero went down, Phoenix brought them back with RISE UP!, the pillar and the sparks.

### Gear: the Mythic abilities in battle (2026-12-13)

- **What it is:** batch G1 in `docs/BUILD_PLAN.md`, build step 3 of `docs/GEAR_PLAN.md`: the ten
  Mythic pieces' abilities work in battle, with a square for each above its wearer's card. Their
  scenes are G2 and G3; until then an ability says its name over the hero when it fires. Built by
  Claude before T4 (the plan had it after; Codex is doing T4), and it doesn't touch the Tanks' kits.
- **The abilities:** each Mythic piece has an `ability` in `GearDefinitions` (its name, cooldown
  and effects, written with the passives' effects, as `GEAR_PLAN.md` describes them).
  `PassiveRunner.ability` carries them out. The piece's grade scales them as it scales its
  passive. One new strike target, `AllEnemies` (every enemy on the screen), for Blue Room.
- **In battle** (`BattleSim`):
  - each worn ability's timer starts full each battle, runs while enemies are on the screen and no
    ultimate cut-in shows, waits while its wearer is down, and carries over from wave to wave;
  - a ready one fires when its square was tapped, or by itself with AUTO, once its wearer is free:
    standing in its place, able to act, not Sealed, with an enemy in reach, no ultimate still playing
    out, and 1.5 s after its own last ability;
  - with several ready, weapon first, then armor, then accessory;
  - its effects land at once and the wearer keeps fighting;
  - new events `GearAbility` (it fired) and `AbilityTimer` (sent as `PetTimer` is), and the
    snapshot gives each hero's abilities.
- **Tapping:** a new `BattleRequest`, `"Ability"` with the hero's id and the piece's slot
  (`BattleSim.requestAbility`). It counts only when that ability is ready, and not while paused.
- **On screen** (`Client/Battle/AbilitySquares.luau`): above each hero's card a row of squares,
  one per worn Mythic piece. Each square has the piece's art, a shade that drains with the seconds
  left and the seconds, and a gold rim and glow when it's ready. A tap on a ready square fires it.
  `BattleHud` only gained `cardRoot`, since the owner's UI worktree works on it.
  - 2026-12-13, the owner's sketch: the squares were too big (0.3 of the card's width, centered
    above it). They're now small slots (0.11 of the card's width, about the ULT! badge's height) on
    the card's top edge from its left corner, 3 px over the edge; still one per worn ability piece and
    nothing for a hero without one.
- **The gear picker:** the ABILITY line now gives the ability's name and cooldown
  (`GearStats.describeAbility` also gives its full text at the piece's grade). Effects on the
  enemies a many-enemy strike hit now read "on each enemy hit" instead of "on that enemy".
- **`gear_plan.py`** also checks that each piece's ability name and cooldown match the plan.
- **A fix found in testing:** the timers first stopped for as long as any ultimate played out, not
  only its cut-in. In a 40 s fight at wave 39 they ran about half the time, and Blue Room (30 s)
  didn't fire in 70 s. Now they stop only for the cut-in, as the plan says, and an ability waits for
  an ultimate to end before it fires.
- **Checked** (Studio), headless fights at wave 39:
  - with AUTO, all ten fired, and again about one cooldown later;
  - each firing's hits, statuses (Bleed, Seal, Stun, Armor break, Slow, Taunt, Guard, Reflect,
    Shield, Haste), heal and energy matched its effects;
  - in MANUAL nothing fired by itself; a tap before the ability was ready, or on another slot, was
    refused, and a tap when it was ready fired it on the next tick;
  - grade D halved the strengths and the Seal's length and kept the cooldowns;
  - a fallen wearer's timer waited, and the TEST LAB ran none.

  On screen, with six Mythic pieces on three heroes (test save, admin mode): the squares counted
  down and glowed when ready. A click on one fired that ability only, and AUTO fired the others
  weapon first. No client or server errors.

### Gear: ability scenes, the first five (2026-12-13)

- **What it is:** batch G2 in `docs/BUILD_PLAN.md`, the first half of `docs/GEAR_PLAN.md` build
  step 4: scenes for Snap Decision, Protection Racket, Bunker Buster, Dead-Stop Piston and Blue Room
  (the first five in the plan's order; G3 has the other five). Built by Claude.
- **The art:** each scene shows the piece itself (its gear icon) and borrows the rest from heroes'
  sheets (Deathpool, Bosspin Hero, Oracle, Sorcerer Hero, Insect Man, Jugg Titan, Cold Soldier, Red
  Skeleton), so nothing new was uploaded. The comic words are Codex's from `GEAR_CONCEPTS.md`.
  `GEAR_PLAN.md` build step 4 lists each scene's pieces.
- **The hits wait for the scene:** the server still applies the effects at once. It now sends an
  `AbilityStep` event before each effect and an `AbilityEnd` after the last
  (`PassiveRunner.run` gained an `onEffect` callback for this). `BattleView` holds an ability's
  hits, statuses, heals and shields back, step by step, as it holds a pet's skill, and the scene lands
  each one when its animation reaches that fighter; whatever isn't landed after 3 s lands then. The
  pets' hold code became shared (`holdInStep`, `heldSteps`), and the pets play as before.
- **The code:** `Client/Battle/Gear/`: `GearScene.luau` (the scene type, the borrowed pieces, the
  piece's icon popped, thrown or flown, and finding a step's contacts), `AbilityScenes.luau` (which
  piece plays which scene) and one module per scene. An ability without a scene shows its effects
  at once, as before.
- **A proposal:** the ability's name still shows over the hero when it fires, with the comic word
  on the enemies, so you can tell which ability it was.
- **Checked** (Studio, test save, admin mode, wave 21 and up):
  - in a real fight with the four weapons worn and AUTO on, each fired and played with no errors,
    and the wave went on normally after it; taps in MANUAL fired Bunker Buster and Snap Decision;
  - each scene played again with the battle paused and seven enemies on screen, timing each
    landing: every hit and status landed when its animation reached that fighter (the nearest enemy
    first where the scene sweeps), the word showed once, and no borrowed piece was missing;
  - Blue Room fired in a real fight with the Tesseract worn;
  - one video per scene was checked frame by frame.

### Gear: ability scenes, the other five (2026-12-13)

- **What it is:** batch G3 in `docs/BUILD_PLAN.md`, the second half of `docs/GEAR_PLAN.md` build
  step 4: scenes for Spiked Plates, Circuit Breaker, Four-Point Lock, Buzzsaw Flyby and Black Graft.
  With G2's five, every Mythic ability has its scene. Built by Claude.
- **The art:** the piece's own icon, and the rest borrowed from heroes' and pets' sheets (Behemoth,
  Rino Hero, Electric Hero, Sorcerer Hero, Dr Squid Hero, Toofs, Green Imp, Corve Glavius, Symbiote
  Vigilante, Empathy Alien), so nothing new was uploaded. `GEAR_PLAN.md` build step 4 lists each
  scene's pieces.
- **The words:** Codex's from `GEAR_CONCEPTS.md` for Four-Point Lock, Buzzsaw Flyby and Black Graft.
  His words for Rino's and Electric's earlier abilities (GRR-CLANK!, ZIKKA-ZAK!) go on Spiked Plates
  and Circuit Breaker (a proposal).
- **The code:** five new modules in `Client/Battle/Gear/`, listed in `AbilityScenes.luau`. No
  server or engine change: they land their steps through G2's `AbilityStep` hold.
- **Checked** (Studio, test save, admin mode, waves 15 to 37):
  - the five pieces worn on Azure Marvel and Symbiote Father; each fired from a tap in MANUAL in a
    real fight and played with no errors, landing every step;
  - one video per scene, checked frame by frame with an on-screen clock. Three pieces were fixed
    and checked again: Spiked Plates' spikes (moved off the HP bars onto the shoulders), Circuit
    Breaker's strike, seal and sparks (larger, with a flash on each hero), and Black Graft's
    tendrils (off the ground layer, where enemy sprites hid them, and wider around the wearer).
  - The TEST LAB can't show them: it holds the ability timers on purpose (it's for ultimates and
    pets).

### Heroes: Big set pieces for Dr Demise and Professor Magnet (2026-12-13)

- **What it is:** the owner first kept both heroes' old scenes (good already), then asked for the
  Big set pieces their kit plans had (`KIT_PLAN.md`, their "Look" lines). Rules and numbers are
  unchanged; each scene keeps its kind (`EmeraldHex`, `IronSphere`), so nothing else was rewired.
  Built by Claude.
- **Doom's Judgement** (`EmeraldHex.luau`, about 2.5 s): a dark green veil; green fire and sigils
  on his hands; the redrawn sheet's rune circle (3.8 of his heights) opens in the sky with an inner
  ring turning against it and lightning round its rim; the old sheet's meteor falls out of its
  middle; on landing a crown of emerald fire, a flash, a ring of runes across the ground and flying
  rock; a pillar of green fire under every enemy on the screen as the blast reaches it (its hit);
  the circle spins shut and embers drift down. New word: KRA-THOOOM!
- **Iron Sphere** (`IronSphere.luau`, about 2.4 s): a violet veil; three magnetic waves ripple out
  from his hands; scrap (girders, plates, bent pieces) flies in from every edge to a knot, then the
  redrawn sheet's sphere (3.6 of his heights) over the front enemies, kept wholly on the screen; it
  lifts, slams down and bursts apart, each struck enemy's hit front to back. The plates at the
  boots (BattleView's stun art) are unchanged.
- **The art:** 34 new pieces (18 Dr Demise, mostly from his redrawn sheet through `extraEffects`;
  16 Professor Magnet from his redrawn sheet), uploaded through the main place.
- **Checked** (main place, synced): StyLua and Selene; the TEST LAB fired both against 1, 3 and 5
  dummies with the team behind, no errors or warnings; one video each, checked frame by frame.
  Fixed after the videos: the landing flashes were softened (both had filled the screen) and the
  sphere's top was kept off the canvas edge.

### Infinite: random waves, heroes as enemies and bosses, and the scaling (2026-12-13)

- **What it is:** the owner asked to fix Infinite and scale it properly: random enemies, the wave
  sizes below, a random boss every 10th wave up to Mythic, and Secret and Divine bosses from wave
  120. The owner's answers: the bosses can be any of the 88 heroes; the normal enemies are fully
  mixed, heroes and goons ("This mode just wants variety"); the scale should match the prototype,
  where a proper squad at 134k power gets to wave 124 and earns 4,248 gems an hour. Built by
  Claude. This replaces the old waves (Demise behind henchmen; 6 enemies from wave 16 and 8 from
  wave 26, in "The battle line from the owner's prototype").
- **Wave sizes** (`BattleConfig.WAVE_SIZES`): 2 enemies at waves 1 and 2, 3 at waves 3 and 4, 4 at
  waves 5 to 7 and 5 from wave 8. A boss wave is 4 enemies and the boss.
- **Who comes** (`Waves.enemiesFor`, rolled with the battle's own random, so every run differs):
  - Each normal place is a hero fighting as an enemy half the time (`HERO_FOE_SHARE`, Claude's
    proposal), otherwise one of 30 story goons (`INFINITE_GOONS`). No hero comes twice in a wave.
  - Heroes come up to Mythic before wave 120 and at any rarity from then on
    (`TOP_RARITIES_FROM_WAVE`). The cap covers the heroes that aren't the boss too (proposal: the
    owner said it for bosses).
  - The melee enemies stand in front (sorted by range) and the boss at the back.
  - Demise, Thug, Drone and Brute aren't in any wave now; their definitions stay.
- **Heroes as enemies** (`EnemyDefinitions` makes `Foe_<id>` and `Boss_<id>` from
  `HeroDefinitions` when it loads; the numbers are proposals):
  - A hero foe has the hero's stats at ×0.4 HP and ×0.5 attack, its origin and attack effect,
    and its sheet mirrored to face the heroes.
  - A hero boss has ×4 HP and ×0.8 attack, and a special made from its ultimate every 10 s (the
    first at 4 s), fired as its ultimate with a cut-in ("Bosses' ultimates"). The ultimate's hold and debuffs go on the heroes (one hero for single-target
    shapes, the team otherwise; holds of 1 to 1.5 s; up to 3 statuses, none past 6 s). Its buffs go
    to the enemies (more damage: Might, less taken: Guard, attack speed: Haste, a shield: Shield,
    healing: Regen). A damaging ultimate also hits every hero for 1.2 (Rare) to 1.7 (Divine) times
    the boss's attack.
  - The boss cut-in and the boss bar show the hero's name and picture, mirrored.
- **Scaling** (`BattleConfig.WAVE_GROWTH`; story stages keep theirs): fitted to the reference
  game's leaderboard after power moved onto its scale (next entry): 134.8k team power gets to wave
  124, 370.6k to 134, 618.5k to 149, 654.2k to 156, 939.5k to 159 and 992.7k to 164 (the owner's
  recording, 2026-12-13). Enemy HP and attack grow by 1.073 and 1.0455 a wave up to wave 39 (as
  before), 1.06 and 1.0375 from wave 40, and 1.105 and 1.065 from wave 115. Headless walls of the
  proper squad (Gauntlet Titan, Athena, Dr Demise, Oracle), from wave 1 with two retries at a
  checkpoint, over two to four seeds:

  | Team | Power | Wall |
  |---|---|---|
  | Four Rare heroes, level 1 | 1,806 | 29 to 38 |
  | The squad, level 1 | 3,051 | 49 |
  | Level 25, grade 1 | 15,956 | 77 to 79 |
  | Level 50, grade 2 | 34,705 | 89 |
  | Level 50, grade 2, Legendary gear +5 | 68,743 | 108 to 109 |
  | Level 100, grade 5, no gear | 91,015 | 107 to 108 |
  | Level 75, grade 3, Legendary gear +5 | 115,285 | 118 to 119 |
  | Level 100, grade 5, Mythic gear +5 | 206,160 | 129 to 132 |
  | Level 100, grade 5, Mythic gear +10 | 260,003 | 134 to 135 |
  | Maxed: that, a Secret emblem, Bond 10 and the best pet | 501,186 | 145 to 147 |
  | Four Divine heroes maxed the same way (two fighters, no support) | 589,952 | 146 |

  So 134.8k gets to about wave 122. Teams with little gear for their level fall a little short of
  their power (gear's energy and special count for more in a fight than in the power number).
- **Gems** (`PlayerDataConfig.waveGems`, replaces `BOSS_GEMS`; retuned the same day from the
  owner's recordings of the reference game): 6 + 1.6 × the wave for a wave, ×2 for a boss wave.
  The reference game pays in a straight line (13 on wave 4, 21 on 9, about 155 on 95, 190 on 117,
  196 on 121; bosses about twice: 29 on wave 5, 46 on 10, 390 on 120). Ours: 8 on wave 1, 20 on 9,
  the wave 10 boss 44, 158 on 95, the wave 120 boss 396, 200 on 121. Since 2026-12-22 each wave past
  100 adds 3% (110 pays 237, 149 pays 604, bosses twice that; not the offline gems:
  `CONTENT_REBALANCE.md`, CB7). The first-time milestones are
  unchanged. Its 4,248 an hour is the offline rate (see Offline rewards); while playing at 2x its
  waves take about 9 s, so its 134.8k team earned about 65,000 to 80,000 an hour on waves 94 to 97.
  At that pace, gems an hour by the wave farmed: wave 10 about 9,000, 50 about 34,000, 95 about
  63,000, 124 about 82,000. Our waves near a team's wall take 30 to 40 s, so ours earn about a
  quarter of that there (headless, at 2x: 10,600 for four Rare heroes at level 1, about 20,000 for
  115k to 206k, 8,600 for the maxed squad, whose waves are the slowest).
- **Bosses every 5 waves** (`BattleConfig.BOSS_EVERY`, owner, 2026-12-13; was 10), as in the
  reference game. The checkpoints follow (1, 6, 11...), and a pet egg came from every boss, so
  twice as many eggs from bosses (a 5% chance since 2026-12-22: "Egg rate" in `PETS.md`). Walls with it (headless, seeds 303/404, 2 retries a checkpoint; before, with
  bosses every 10): four Rare heroes at level 1 (1,806) 29/34 (37/29); level 50 (34,705) 84/84
  (89); level 75, Legendary +5 (115,285) 118/114 (118); level 100, Mythic +5 (206,160) 129/129
  (132/129); maxed (501,186) 144/139 (147/145); four Divine heroes maxed (589,952) 144/139 (146).
  So about the same, a few waves lower at the top: twice as many boss waves to get past. The
  134.8k team still lands around wave 120 (the reference game: 124).
- **Faster waves** (`BattleConfig.WAVE_HP_TIMES` 0.25 and `WAVE_ATTACK_TIMES` 2.5, 2026-12-13):
  every Infinite enemy has a quarter of the HP and 2.5 times the attack, so waves end 3 to 4 times
  sooner for about the same wall. The last 10 waves before the wall, at 1x, before -> now: four Rare
  heroes at level 1 19 s -> 10 s (wall 29/34 -> 39/34); level 50 30 s -> 14 s (84 -> 93/89);
  115,285 power 54 s -> 19 s (118/114 -> 114/114); 206,160 74 s -> 18 s (129 -> 124); maxed
  100 s -> 32 s (144/139 -> 134/139). At 2x that's about 10 s a wave around 115k, near the
  reference game's 9 s, so about 60,000 gems an hour there instead of 20,000. A x4 attack lost the
  top teams 5 to 10 waves; 0.3 HP with x2 attack kept them but was half as fast.
- **No checkpoints** (`BattleConfig.CHECKPOINTS` false, owner, 2026-12-13, as in the reference
  game): a defeat sends the run back to wave 1. Coming back to the game or leaving story mode
  resumes the run at its next wave (owner): the save keeps it, and a defeat puts it back to 1. One run from wave 1, three seeds: 34/34/34, level 50 84/89/84, 115k 114, 206k
  124/123/124, maxed 134: the same walls as with checkpoints.
- **Offline rewards** (`PlayerDataConfig.offlineGems`): when a player comes back after at least 5
  minutes, they get 21 normal waves' gems an hour at their best wave, for up to 48 hours (4,284 an
  hour at best wave 124; the reference game 4,248). The save keeps `lastSeen`. A
  "WELCOME BACK!" window (`Client/Battle/OfflineReward`, 2026-12-22) shows the gems, the team, the
  time away out of 48 hours, the rate and any gem boost; the gems are paid on joining, so COLLECT
  only flies them to the counter.
- **Summons** (`SummonConfig`), the reference game's prices and odds:
  - Normal: 100 a pull (x1 100, x10 1,000, x50 5,000), Secret 0.002%, Divine 0.0001%.
  - Gold: 1,500 a pull, Mythic 0.15%, Secret 0.015%, Legendary 9.85% (the owner checked), Rare
    59.98% (what makes 100%), pity +15 a pull.
  - Diamond: 7,500 a pull, Mythic 0.5%, Secret 0.05%, Legendary 19.5%, pity +75 a pull.
  - **Recruit menu layout** (owner, 2026-12-23, after the reference game's; the art stayed ours):
    one tab a banner, the limited one under its own title and STANDARD. The FEATURED banner is gone:
    STANDARD features its rotating Mythic (half of its Mythics, the server refuses the old
    "Featured" pool). The banner fills the page, with its timer and the Mythic pity top right. LUCK
    opens the NORMAL / GOLD / DIAMOND picker with each one's prices, pity and rates; SHOW ODDS
    (once the DROP RATES tab) lists every hero's chance, for gem or INFINITY recruits. The INFINITY
    x1 and x10 have their own card beside x1, x10 and x50; SKIP ANIMATION and AUTO RECRUIT are under
    the page. AUTO RECRUIT moves on 0.5 seconds after a hero has fully opened, and the
    lineup counts down from 3. CANCEL AUTO lets the recruit that's opening finish by itself (owner,
    2026-12-28; before, each hero left took a tap): the button reads STOPPING... until the lineup, which
    then waits for COLLECT!.
    Code: `Client/Summon` (`SummonMenu`, `SummonBanners`, `SummonPanels`).
  - **Hidden AUTO RECRUIT** (owner, 2026-12-27, a player's idea: "keep summoning characters while
    farming other stuff"; part of the Skip Recruit Animation pass). While AUTO RECRUIT runs, HIDE AUTO
    is bottom right on the reveal and the results screen (`SummonReveal`), not in the recruit menu
    (owner). Without the pass it has SKIP ROLL's lock, and buying it from there hides the run at once.
    It closes the menu and the recruit repeats every 3 seconds, as fast as with SKIP, with no reveal and
    no lineup. Each run starts in the open. A small plate over the RECRUIT portal (`AutoChip`) shows the
    best pull and how many came, with STOP. When it ends it says why (OUT OF GEMS, BANNER ENDED, AUTO
    STOPPED) until OK. A tap on it lists what the whole run gave (`AutoResults`, counted by `AutoTally`):
    one spot per hero with how many times it came, best first, 50 to a page. Every menu can be used
    meanwhile; in the recruit menu the recruits rest and AUTO RECRUIT is a red STOP. A Secret or Divine
    still plays its cinematic, once no other reveal is open, and is only counted after it. Grades for
    team heroes reach an Infinite battle between two waves (`SummonMenu.syncTeam`), so no wave starts
    over. Switching admin mode ends it, as the save changes.
  - A 2,000-pull test of each: 0, 7 and 33 Mythics.
- **Emblem tokens:** the rolls per wave follow its size (`Progress.clearWave`).
- **Checked** (main place, synced and hash-checked against disk): StyLua and Selene; wave sizes;
  the rarity cap (no Secret or Divine before wave 120; 290 of 2,000 rolled bosses at wave 120);
  all 88 boss forms fought headless, each special fired, no errors; a playtest with admin mode at
  waves 120 and 130: the boss cut-in (Green Imp, mirrored), the boss bar with the hero's picture,
  mirrored hero foes among the goons, and the loss at wave 130 sending the team back to 121. No
  script errors.

### Power on the reference game's scale (2026-12-13)

- **What it is:** the owner's reference game shows about 2,000 power for a new team and about
  1,000,000 for one fully maxed, gear and pets still to come here included; ours showed about 1,000
  and topped out near 74,000. The owner chose to rescale the number and keep the fights as they are,
  with about 600,000 for a team maxed on what's in the game today. Built by Claude.
- **The curve** (`HeroStats.POWER_SCALE` 0.38, `POWER_CURVE` 1.3): a hero's power is 0.38 ×
  (its strength)^1.3, its strength being the old power number (`HeroStats.strength`: a tenth of its
  HP plus twice its damage a second). A team's power is still the sum of its heroes'. Now:

  | Team | Strength (the old power) | Power |
  |---|---|---|
  | A new team (best 4 of the free recruits, level 1), on average | 998 | about 2,000 |
  | Four Rare heroes, level 1 | 927 | 1,806 |
  | The proper squad, level 100, grade 5, Mythic gear +10 | 42,338 | 260,003 |
  | That, with a Secret emblem, Bond 10 and the best pet | 70,109 | 501,186 |
  | Four Divine heroes maxed the same way | 79,659 | 589,952 |

  1,000,000 then needs about half as much strength again as today's maxed team: room for Secret and
  Divine gear and stronger pets (proposal; their numbers aren't planned yet). (Changed by the owner,
  2026-12-22: no ceiling, and power counts abilities too, `CONTENT_REBALANCE.md`.)
- **The pet counts:** the equipped pet's passive is in every power number now (the battle HUD, the
  Heroes menu and its team, the SWAP screen, the story menu and the best-team pick), as it already
  was in the hero detail and the gear compare (`EmblemStats.heroBonuses` takes it). The story
  menu's own number now counts Bond too.
- **Story:** the recommended power converts with the curve (`StoryRules.recommendedPower`: four even
  heroes sharing the old recommendation): 300 at level 1, 1,200 at 20, 4,900 at 40, 20,000 at 60
  and 84,000 at 80. Story fights are unchanged.
- **Infinite** was re-fitted to the new scale: "Infinite: random waves", Scaling and Gems.
- **Checked** (main place, synced and hash-checked): StyLua and Selene on all of `src`; the wave
  bands and gems worked out by hand matched the game's; the walls above with the game's own code;
  the battle HUD showed the new number (3,604 for four Divine heroes at level 1); no script errors.

### Bosses' ultimates (2026-12-13)

- **What it is:** the owner asked for bosses to ult. Every boss's special is now its ultimate: the
  Infinite hero bosses' (made from the hero's ultimate, "Infinite: random waves") and the story
  bosses'. The owner chose a cut-in and a boss blast for every boss now, over each boss playing its
  hero's own scene mirrored (the scenes are drawn left to right; each would need reworking). Built
  by Claude; the wait rules, the colors and the bigger shot are Claude's proposals.
- **In the battle** (`BattleSim`'s useSpecial and fireSpecial): a charged boss waits for its turn
  (no other ultimate playing, back in its place, a hero to hit). Then the fight stands still for its
  cut-in (`ULTIMATE_PAUSE`, 1 s), as for a hero's ultimate, and it goes off; its blast plays out
  before the next cut-in (`ULTIMATE_GAP`). The heroes' ultimates wait while a boss is charged, so a
  team that keeps charging can't hold it off (headless: 0.17 s of waiting on average, 2.7 s at
  most). What a special does and how often are unchanged. Other enemies' specials (the Lookout's
  call for backup) have no cut-in.
- **On screen:**
  - The cut-in comes from the right like the boss's arrival: the name of its hero's ultimate over
    the boss's name, its card mirrored (BOSS ULTIMATE for a story boss). The boss holds its
    ultimate pose.
  - Its shots fly at every hero (a hero boss's attack shot at 1.6 times its size; story bosses keep
    their cards and slams). As they land, an ultimate's impact goes off on the heroes: the zoom,
    shake, flashes, rings and the comic word of the hero's ultimate (POW! for a story boss). A
    support hero's boss form, whose ultimate only helps its own side, has the impact there.
  - A hero boss no longer borrows its sheet's `card`, `fan` or `slam` pieces (Gamble's, Hellene's,
    Giant Buster's and others were made for their own scenes).
  - The boss bar has a meter under the HP (`BossCharge` events): violet while the ultimate charges,
    orange when it's ready. It starts at 60% (the first comes at 4 s of a 10 s cooldown), and a
    hold that pushes the special back shows on it.
- **Checked** (main place, synced and hash-checked): StyLua and Selene; all 99 bosses (88 hero
  forms and the 11 story bosses) fought headless for a minute each: every ultimate had its 1 s
  cut-in, nothing hit during it, 3 or 4 a minute, and the heroes still fired 9 to 12; Infinite boss
  waves 10, 50, 120 and 150; the boss bar's meter built off-screen and run through a charge. Not
  yet seen in a playtest: Studio was in use.

### PLAYERS and STATS beside the battle (2026-12-14)

- **What it is:** the owner sent a recording of the reference game's PLAYERS list, player card and
  STATS drop-down and asked for them. The owner chose the list with an INSPECT card (CHALLENGE and
  TRADE say COMING SOON until duels and trading are built), no friend boost and no title line, and
  the STATS panel as planned in "The owner's prototype". Built by Claude; the layout is Claude's.
- **Where:** the top-right corner (`BattleLayout.topRight`), rearranged after the reference game's
  (owner, 2026-12-23): the gems with a SETTINGS gear beside them (no longer a tile in MORE), and under
  them PLAYERS (with how many are in the server and the friends bonus, "+n% FRIEND BOOST") with
  STATS as an icon beside it. ADMIN, for those who have it, is under STATS, then FREE HERO (while a
  limited event runs, LIMITED EVENT! has its place and FREE HERO is under that). The
  FRIENDS button is gone: INVITE FRIENDS is at the foot of the PLAYERS list. One drop-down is open
  at a time.
- **PLAYERS** (`Client/Players/PlayersList`, `Server/Players/PlayersService`, the `Players` remote):
  IN THIS SERVER (n), a row each (you first, then the strongest team) with the player's picture in
  their VIP border, their crown and name, VIP level, level and team power. Yours has a YOU tag. The
  rows have a plain thin outline (owner, 2026-12-22: no brown for your own row, and no metal frames).
  Tapping a row opens CHALLENGE, TRADE and INSPECT (only INSPECT on your own). The server sends
  everyone's card when the list opens and every 5 s while it's open (at most once a second for each
  player).
- **The player card** (`Client/Players/PlayerCard`, `PlayerDataTypes.PlayerCard`): the lead hero's
  picture, name, level and @username; TEAM POWER (as the battle screen counts it), BEST WAVE and
  PLAYTIME; the four heroes with their grade, stars, level, three gear pieces (grade and +level) and
  emblem; the pet with its stars, grade and passive. Raid wins and duels aren't on it until those
  exist.
- **INSPECT on a piece of gear** (`Client/Players/GearDetails`; the owner, 2026-12-23: the old one
  "looks to cheap", and it should show "the item source (where to get)"): a bigger window with the
  picture, the grade and roll as a bar, and every stat with its icon on the left; the name, slot,
  level and wearer, the passive and ability, and WHERE TO GET on the right. WHERE TO GET is a poster
  of the map and boss that give the piece: the mode, the chapter or boss, how to win it and the best
  difficulty, and what crafts it if anything does. It's worked out from the modes' own drop tables
  (`Features/Gear/GearSources`), so it follows any change to them. The text is as big as fits; on a
  phone a long passive and ability scroll and the poster stays. HERO, EMBLEM and PET keep the shared
  layout (`Client/Players/PlayerInspect`).
- **Your icon** (2026-12-22, asked for by the owner): on your own card, tapping the portrait (CHANGE
  LOOK) opens CHOOSE YOUR LOOK (`Client/Players/HeroIconPicker`). Its HERO tab has the heroes you own,
  in the art of the form you have them in; BORDER and CROWN are for VIPs (`docs/MONETIZATION.md`, "VIP
  levels"). The window stays open while you pick. The hero is saved (`iconHero`, checked by
  `Progress.setIconHero`) and shows on your row and your card for everyone. TEAM LEADER, the default,
  follows the team's first hero as before. Everyone always has a picture (the owner, 2026-12-25): an
  open first place is skipped for the next hero on the team, and a player with no heroes yet gets
  `PlayerDataConfig.DEFAULT_ICON_HERO` (Arrow Hero, a proposal). Stored leaderboard cards without a
  picture get one the same way when they're read.
- **Playtime** is new in the save (`playtime`, seconds): `PlayerDataService` counts the time each
  player is here into their own save every minute and when they leave (admin mode's save doesn't
  get it).
- **STATS** (`Client/Battle/BattleStats`): this wave's DEALT, TAKEN and HEALED tabs, a bar for each
  hero and the pet with its amount and share, and the team's damage per second and its peak (the
  most in one second). It's added up on the screen from the battle's events (Hit, Heal), in battle
  seconds, so 2x speed, pauses and the breaks between waves don't change it. A new wave starts it
  over.
- **Checked:** StyLua and Selene; a playtest on the main place: the list, a row's INSPECT and the
  card, STATS on each tab during waves, no new errors. Only one player was in the server, so other
  players' rows and cards weren't seen.

### Gear: reforge by rarity, story ore and material rebalanced (2026-12-14)

- **The owner:** "Fix balancing for drops and rewards scaling for ore and chapter specific
  materials. I got it wrong the first time", and reforge "should not be 50 all the way, it should
  scale depending on item rarity": 15, 30, 60, 150, 300, 500.
- **Reforge** (`GearConfig.REFORGE_ORE`, `GearUpgrade.reforgeCost`): Rare 15, Epic 30, Legendary
  60, Mythic 150, Secret 300, Divine 500 ore a roll. REFORGE, AUTO REFORGE and its "n ORE A ROLL"
  line show the piece's own cost.
- **The owner's answers** to the pace (Claude's options):
  - **Story ore:** one reforge of what a difficulty usually drops takes about 2 wins. Ore by step
    is 5, 6, 7, 9, 12 (`StoryConfig.WIN_ORE`), plus 1 for every chapter before this one
    (`ORE_PER_CHAPTER`). Each difficulty has its own `oreScale`: Normal x1, Hard x2.5, Nightmare x5,
    steeper than gems' x1/x2/x3 because the harder difficulties drop pricier gear. Normal pays about
    8 ore a win in chapter 1 and 16 in chapter 9, Hard 20 to 41, and Nightmare 40 to 82. A Mythic
    reforge takes about 4 Nightmare wins in chapter 1 and 2 in chapter 9, and grade A (about 20
    rolls) about 40 wins.
  - **Material:** a chapter's Legendary craft (150) takes about 8 Normal wins, 4 on Hard and 3 on
    Nightmare, and a Rare (20) about 1. Material by step is 11, 13, 15, 19, 30
    (`StoryConfig.WIN_MATERIALS`), about 19 a Normal win, times the difficulty's `rewardScale`. A
    boss's first win still pays double.
  - **Boss Rush ore** stays as it was (10 to 28 a boss, 190 for a full clear, 200 for the first).
- **Checked:** StyLua and Selene, and the pay of every chapter and difficulty worked out from the
  formula. Not playtested.

### Secret and Divine hero items (2026-12-16)

- Every Secret or higher recruit gives one item in BAG > HEROES, including duplicates at max
  grade. Only unopened copies are marked tradeable. Trading unlocks at level 30.
- USE ONE consumes a copy to unlock the hero at level 1 or add one grade up to +5. KEEP ITEM
  cancels. Existing roster heroes stay bound. New players still get four playable starters.
- Every copy is the same, however it was pulled (owner, 2026-12-22: "remove the paid tracking").
  Before that the save kept Infinity and Double Luck pulls apart; `Progress.normalize` adds those old
  `paid` counts to the rest. Direct trades don't check `IsPaidItemTradingAllowed`: the owner's legal
  team handles that side (owner, 2026-12-22).
- Where they went (owner, 2026-12-22: "i missed the fact that secret and divins becomes bag items so
  i thought he dissapeared"): INDEX tags a hero with copies in the BAG IN BAG x2, and one not unlocked
  yet shows in color with READY TO USE instead of the padlock. TEAM's first card is one shared SECRET &
  DIVINE card, a big bag with how many copies there are in all; a tap opens BAG > HEROES. It's gone at 0, and
  filters don't hide it. A locked hero's details say IN BAG and the team button is USE IN BAG.
- Tested in Studio with the cases in `tools/tests/Summoning_Test.luau` and a temporary test save.
  Confirmed cancel, unlock, grade up and keeping a max-grade copy.
- **Skins are items too** (owner, 2026-12-27): the Emperor God skin is a sealed copy in BAG > HEROES that can be used,
  traded or auctioned (`EMPEROR_GOD.md`, "The skin is an item").

### Chat line for Secret and Divine recruits (2026-12-23)

- **The owner:** "can we add chat announcements for when secret and divines are pulled". Everyone in
  the same server sees a chat line, such as "[DIVINE] Duc recruited GAUNTLET TITAN!": neon purple for
  Secret, a gold tag and a blue name for Divine. Every other rarity stays silent.
- **What counts:** every real recruit: x1, x10, x50, AUTO RECRUIT, a new player's free recruits and
  the INFINITY tier. Using a hero item from the BAG, crafting a Mythic, FREE HERO, trades and anything
  on admin mode's throwaway save don't.
- **When:** the server queues the Secrets and Divines it rolled (`Server/Summon/PullAnnouncer`), and
  the player's reveal says "Revealed" once a cinematic has shown its hero (SKIP never skips those).
  The server then announces the next one in its queue, so an x10 with three says them one reveal at
  a time. "Revealed" names nothing, so a client can't invent a pull. What was never shown goes out
  when the player leaves or recruits again.
- **The line** is made in `Client/Summon/PullChat` with `TextChannel:DisplaySystemMessage`, which only
  works on a client.
- **Every server hears it** (owner, 2026-12-31: "make the pull announcements global, not only local server"), and a hero won
  from an event's boss too. `Server/Summon/GlobalPulls` tells the player's own server at once and the others with
  MessagingService, a second or two later. One that's lost isn't sent again. Studio sends and hears nothing: its recruits
  aren't real, and live players would read them. A server from before that publish says and hears only its own.
- Tests: `tools/tests/PullAnnouncer_Test.luau`, `GlobalPulls_Test.luau`. To force a rarity in a playtest, change the odds
  before the first roll on a banner: `SummonOdds` keeps each banner's roll table once it's made.
- **Not built (proposal):** the same line for Secret and Divine pets.

### Story pays player XP at Infinite's rate (2026-12-23)

- **The owner:** first "remove player xp gain from there. only infinite should give player xp", then
  "it can still give, but make it only give the same rate as infinte". This replaces the player XP half
  of "Best farm per mode" below: Story is no longer the best place for player XP.
- **Before**, the best an hour of Story paid was 0.7 to 1.0 times Infinite for Rare teams up to level
  50, 1.6 to 2.0 times for maxed Rares up to well-built Legendaries, and 2.9 to 5.8 times for stronger
  teams, which win the last stages in about 7 seconds.
- **Now** a win pays the player the same line as before (60 + 30 x the stage's level), but never more
  than `StoryConfig.PLAYER_XP_MAX` (660, what a level 20 stage pays), times the difficulty's
  `playerXpScale` (1 / 1.2 / 1.3, was 2 on Hard and 3 on Nightmare). So 1-1-1 pays 90 / 108 / 117, and
  every stage from 1-5-1 on pays 660 / 792 / 858. Infinite is unchanged (6 x the wave), and VIP's boost
  is the same in both.
- **Hero XP is unchanged:** half of the old XP, still times 2 and 3 on Hard and Nightmare
  (`StoryRules.winPay` gives it as `heroXp`). Gems, ore, materials, scrolls and drops are unchanged.
- **Measured** (the squads and method of `tools/battle/farm.luau`, plus two weaker Rare teams, 4 runs
  each; 2x speed, 5 s between fights, no passes). Player XP an hour, Story at its best stage:

  | Squad | Infinite | Story | Story / Infinite |
  |---|---|---|---|
  | Rares, level 10 | 124K | 85K | 0.69 |
  | Rares, level 25 | 162K | 125K | 0.77 |
  | RareMid | 199K | 176K | 0.88 |
  | RareMax | 274K | 259K | 0.95 |
  | EpicMax | 288K | 263K | 0.91 |
  | LegendaryNew | 251K | 249K | 0.99 |
  | LegendaryBuilt | 305K | 290K | 0.95 |
  | LegendaryMax | 307K | 270K | 0.88 |
  | LegendaryMaxDivineGear | 276K | 298K | 1.08 |
  | MythicNew | 249K | 277K | 1.12 |
  | MythicMax | 252K | 289K | 1.15 |
  | SecretNew | 236K | 306K | 1.30 |
  | SecretMax | 221K | 306K | 1.38 |
  | DivineNew | 362K | 276K | 0.76 |
  | DivineMax | 353K | 318K | 0.90 |

  The average is 0.98. One number a stage can't match every team: Secrets are slow in Infinite's last
  waves, Divines are fast there. The best Story stage is mostly around 1-5-1 on Normal; farming the
  hardest stage a team wins pays less.
- **SKIP FIGHT pays no player XP** (owner, asked the same day: "Yes, stop it"). It wins with no fight
  and had no daily limit then, so its player XP went around the cap: 20 skips in a row paid 13,740 XP
  in 2.3 s from a script. Everything else it paid stays, hero XP too. The results screen says so ("NO
  FIGHT, NO PLAYER XP"); the pass's text in the shop and on Roblox leaves it out (owner, the same day).
  It also has a daily limit now (next section). BEAT FLOOR still pays player XP: it costs Infinity Gems,
  works once a stage and at most 10 times a day.
- **Tested in Studio** (main place): `tools/tests/StoryPay_Test.luau` (the pay cases), and real Normal wins from
  1-1-1 to 1-5-4 on admin's save (VIP adds 4%): 94 XP on the first, 687 from 1-5-1 on, with the results
  screen and the player level right.

### SKIP FIGHT has 20 uses a day (2026-12-23)

- **The owner:** "thats so stupid because then they can farm gear with just skipping non stop", then
  "yes make it 20 skips/day". A skip rolls the stage's full drops and pays its gems, ore, materials,
  scrolls and hero XP, and nothing limited it.
- **The rule:** `ShopConfig.SKIPS_PER_DAY` (20) a player a UTC day, counted over every stage and
  difficulty together, on the server (`Server/Shop/StageSkips`, saved as `skipDay` and `skipsUsed`).
  BEAT FLOOR keeps its own 10 a day.
- **On screen:** the map's button says SKIP 20/20 and turns gray at 0/20, where a tap says NO SKIPS LEFT
  TODAY: 20 MORE AT MIDNIGHT UTC. The results screen says how many are left, and the shop's text for the
  pass says 20 TIMES A DAY.
- **On Roblox:** the pass's own page said "with full pay and drops. No daily limit."; changed with Open
  Cloud on 2026-12-23 to "an instant win at your best stars, 20 times a day."
- Tests: `tools/tests/StoryPay_Test.luau`.

### Ore cut and reforge pity by rarity (2026-12-16)

- **The owner:** "we're kinda giving too much": act 1's last boss should pay 10 ore a clear on
  Normal, 20 on Hard and 30 on Nightmare, everything else scaled to match, and Story should be the
  best ore farm ("you can nerf other places"). Reforge prices stay. Reforge gets a pity for each
  rarity: "Mythic pity 23/500 … Secret item stays 0/500", and "they don't have a shared pity pool".
- **Story** (`StoryConfig.WIN_ORE` 2.5, 3, 3.5, 4.5, 6; `ORE_PER_CHAPTER` 0.5): half the old steps and
  chapter growth. On 2026-12-24 the owner made act 5 Nightmare's last boss the highest at 100
  (`StoryConfig.TOP_ORE`) and had act 1 cut, "so we can have a more even chart". Every difficulty of
  every act is now one even step of about 6.4 at the last boss (`StoryRules.oreTimes`):

  | Last boss | Normal | Hard | Nightmare |
  |---|---|---|---|
  | Act 1 | 10 | 16 (was 20) | 23 (was 30) |
  | Act 2 | 29 | 36 | 42 |
  | Act 3 | 49 | 55 | 61 |
  | Act 4 | 68 | 74 | 81 |
  | Act 5 | 87 | 94 | 100 |

  Act 1 pays, first stage to last boss:

  | Chapter | Normal | Hard | Nightmare |
  |---|---|---|---|
  | 1 | 3 to 6 | 4 to 10 | 6 to 14 |
  | 5 | 5 to 8 | 7 to 13 | 10 to 18 |
  | 9 | 7 to 10 | 11 to 16 | 15 to 23 |

  A Mythic reforge (150) is 7 clears of act 1's last boss on Nightmare, or 4 of act 2's. Story still
  leads (`tools/battle/farm.luau`, ore an hour against the best raid): EpicMax 2.9K to 0.5K, MythicMax
  4.6K to 0.9K, DivineMax 8.2K to 2.3K.
- **The other modes** pay less ore a minute than Story (proposal, owner: "you can nerf other places"):
  - Raids: 2 / 4 / 5 a win (was 6 / 14 / 28), times the ladder (up to x1.5). A raid is short, so
    this keeps the top Nightmare raid near 18 ore a minute, against about 36 for Story's last boss
    (about 28 since act 1's cut on 2026-12-24).
  - Origin Boss: 10 / 18 / 27 a win (was 20 / 45 / 90).
  - Celestial Rush: 3 to 8 a boss, 57 a full run (was 10 to 28, 190). The first full clear still
    pays 200 once.
  - World Boss bags: 150 ore each (was 500).
  - Achievements and the day 5 login reward keep their ore: they're paid once.
- **Reforge pity** (`GearConfig.REFORGE_PITY` 500, `Forge.rollQuality`): the save's `reforgePity`
  counts reforges since the last S for each rarity on its own. The 500th reforge of a rarity without
  an S rolls an S; any S of that rarity, lucky or guaranteed, empties that rarity's count only.
  AUTO REFORGE's rolls count. The REFORGE tab shows the piece's rarity's count, such as
  "MYTHIC S PITY 23/500". `Progress.normalize` keeps whole counts below 500 for known rarities.
- **The REFORGE tab's title** is just "REFORGE ODDS" now: the grade is already in the piece's grade
  bar, and the pity needs the room.
- **Tested in Studio** (main place, test save):
  - Rules (`Forge`, a stub roll that never lands S): 23 Mythic reforges left Mythic at 23 and Secret
    at 0; the 500th rolled an S and Mythic went back to 0; a lucky Secret S emptied Secret only; a
    plain REFORGE counts too. `normalize` turned Mythic 812.7 into 499 and dropped an unknown rarity,
    a negative count and a string; an old save without `reforgePity` got an empty one.
  - Pay: Story 1-1-1 3 / 5 / 8, 1-1-3 6 / 12 / 18, 1-9-1 7 / 13 / 20, 1-9-7 10 / 20 / 30; raids
    2/4/5, 2/5/6, 3/5/7, 3/6/8 up the ladder; Origin 10 / 18 / 27; a full Celestial Rush 57; a World
    Boss bag 150.
  - On screen: REFORGE showed "DIVINE S PITY 0/500"; one REFORGE (500 ore) and KEEP OLD made it
    1/500 and kept the S; the Secret piece still showed 0/500. No script errors.

### A rarer pull is always one to equip (2026-12-22)

- **Why (owner):** a player with four Secrets saw less power than one with +5 ascended Legendaries
  and Mythics. "When a player pulls a higher rarity then that is something they want to equip", without
  needing 5 more copies first. The owner gave the scaling as example powers; the numbers are Claude's.
- **What changed:** a player's hero has more HP and attack by rarity (Legendary x1.087, Mythic x1.35,
  Secret x1.75, Divine x1.85; `HeroStats.RARITY_STATS`), and a duplicate adds less for the rarer ones
  (Legendary 3%, Mythic, Secret and Divine 2%, was 5%; `HeroStats.GRADE_BONUS`). The recruit rules and
  the Mythic crafter say the new shares.
- **Power counts everything (owner, the same day):** ultimates, passives, gear abilities and the pet's
  skill are in the number too, and the 1,000,000 ceiling is gone. How it works, how it fits real fights
  and what it means for the modes: `docs/CONTENT_REBALANCE.md`.
- **Average power at level 100 before that,** every hero in the same gear (+60% HP and attack, 20%
  defense, +15% crit chance and attack speed). It's how the scaling was fitted to the owner's examples,
  with Secret at x1.6 and Divine at x1.7; today's powers are in `CONTENT_REBALANCE.md`, "The new power":

  | Hero | Owner's example | Before the scaling | After it |
  |---|---|---|---|
  | Legendary, new | 33K | 29.7K | 33.1K |
  | Legendary, +5 and ascended | 45K | 45.0K | 45.0K |
  | Mythic, new | 43K | 32.2K | 47.6K |
  | Mythic, +5 and ascended | 55K | 48.7K | 61.0K |
  | Secret, new | 65K | 37.2K | 68.5K |
  | Secret, +5 | 75K | 49.7K | 77.5K |
  | Divine, new | 85K | 46.1K | 91.9K |
  | Divine, +5 | 95K | 61.6K | 104.0K |

  A new Mythic is above the example on purpose: at 43K it would lose to a maxed Legendary (45K). The
  rarities above it moved up with it.
- **Within a class** the rarer new pull has more power in every pair: Mythic over Legendary 72 of 72,
  Secret over Mythic 25 of 25, Divine over Secret 13 of 13. Across classes it's 172 of 273, 73 of 91 and
  43 of 49, as Supports show less power than Fighters.
- **What didn't change:** Rare and Epic heroes (a maxed Epic still has more power than a new Legendary
  of its class), and the same heroes as enemies and bosses. Nobody's hero got weaker.
- **Power of a maxed team on the old formula** (Bond 10, X-Men emblems, a 5-star S Fon Fong Fan, +10 S
  gear), before and after the scaling. On the new one, four maxed Divines in Divine gear show about
  3,650,000:

  | Team | Mythic gear | Divine gear |
  |---|---|---|
  | 4 Divines | 503,068 -> 849,251 | 672,402 -> 1,135,114 |
  | 4 Secrets | 418,374 -> 652,747 | 558,848 -> 871,918 |
  | 4 Mythics | 434,366 -> 543,394 | 580,416 -> 726,108 |
  | 4 Legendaries | 384,560 -> 384,580 | 515,537 -> 515,569 |

- **Fights:** in `KIT_BALANCE.md`, "New and maxed". New Secrets don't beat maxed Mythics as clearly in a
  fight as in power.

### Gear stats by rarity, and reforges that roll them (2026-12-22)

- **The owner:** items get stats by rarity (Rare 1, Epic 2, Legendary 3, Mythic 4, Secret 5, Divine 6),
  and "right now reforge doesn't really do anything except up a %, I want it to have a bit of
  randomization in it as well for different numbers". The owner's answers: a reforge changes the
  numbers and which extra stats a piece has, a piece is worth the same in total as before, and there's
  no stat lock for now.
- **The rules and numbers** are in `docs/GEAR_PLAN.md`, "Stats and rolls". Reforge odds, prices, the S
  pity, auto sell, passives and abilities are unchanged.
- **Main stats are lower** on Epic and rarer pieces, since the total is split over more stats: a best
  Mythic weapon gives 20.6% attack and three extras (it was 30% and one). A Rare piece's one stat is
  higher (13%, was 10% and a second stat). The full-set table moves a little: Rare 1.35x, Epic 1.57x,
  Legendary 1.91x, Mythic 3.18x at +0 (they were 1.36, 1.55, 1.85 and 3.02).
- **Code:** `GearRolls` rolls a piece's stats, `GearSave.rolls` keeps them, and `StatChips` shows them
  in the BAG, the hero's gear picker and the forge. The BAG's compare screen has room for all ten stats.
- **Tested in Studio** (main place, test save): `tools/tests/GearStats_Test.luau` (12 cases), and the
  trade, auction, leaderboard, VIP and duel tests again (72 cases). The World Boss and raid gear scripts
  pass (`verify_w6.luau`; `verify_gear.luau`, after a fix to the script's own dice roll). 15 bad forge
  requests were refused and spent no ore. Seen on screen: the BAG with 1 to 6 stats, REFORGE, TAKE NEW, AUTO REFORGE to grade
  A, POWER UP, CRAFT, the gear picker, the compare screen with all ten stats changing, the trade window,
  the auction's details and sell form, and a player's gear in PLAYERS; the picker and the reforge choice
  also at a small phone's size. Not tested: a trade or an auction between two real players.
- **Checked everywhere gear is used** (2026-12-22, same day): fights, POWER, saves, drops, parties, duels,
  trades, the auction, the leaderboards, the boss and story previews, and the scripts in `tools`.
  - POWER in random full sets against the old stats was Rare and Epic +1 to 2%, Legendary -1 to -2%, Mythic
    -2 to -3%, Secret -5 to -6%, Divine -4 to -5%. The points were the same, but POWER doesn't count energy
    gain and counts special for little, and more of them now go to stats like those. So
    `GearConfig.STAT_TOTAL` is now by rarity (the owner: "fix whatever u need"): 1.3 for Rare and Epic, then
    1.35, 1.37, 1.44 and 1.39. Every rarity is now within about 2% at +0, +5 and +10. An average team's
    damage in 90 World Boss fights a rarity is within 1 to 2.5% of before.
  - Story fights at the recommended power: 337 of 344 won (336 with the old stats).
  - Fixed: the ore's text in the BAG, and three measuring scripts (`origin_boss/balance.luau`,
    `world_boss/balance.luau`, `world_boss/verify_w5.luau`) that set a piece's quality to 1 but kept its old
    rolls. Code that changes `quality` on an owned piece must also set `rolls` (or clear it). The three
    also looked for their gear in the test save, which holds only the first 100 of the 190 pieces, so
    their teams were missing some; they now give each hero its exact pieces.
  - Origin Boss, five benchmark teams, 30 fights a tier: the same wins with the old and the new stats,
    but for one (28 of 30, was 26). Best-roll Mythic kits show 2 to 6% more POWER than with the old stats.
  - Out of date before this, fixed too: `raids/verify.luau` (a solo raid follows the active team),
    `raids/verify_party.luau` (3x speed needs a pass), `origin_boss/verify.luau` (heroes start with 50
    energy) and the World Boss's `TEAM_DPS_AT_30K` (22,123, was 20,954).

### Selling gear, and AUTO SELL as a pass (2026-12-24)

- **Asked for by the owner:** "Make autosell the monetization. Rework the normal sell to be like the pet
  sellings monetzation (but its free)".
- **Selling by hand is free** and works like MY PETS. The BAG's GEAR tab has SEARCH, AUTO SELL, SELL and
  MULTI SELL. SELL sells the piece shown and asks "SURE?" first (3 seconds). MULTI SELL gives every
  piece a tick box and shows a row of rarities (`Client/UI/RarityTicks`, shared with the Pets menu): a tap
  on one ticks all of that rarity and scrolls to it, a second tap unticks them. With a search, the row
  covers only what it finds; pieces ticked before stay ticked. MULTI SELL becomes CANCEL, and SELL takes
  AUTO SELL's place too, with the count and the gems. Worn gear can't be ticked ("TAKE IT OFF FIRST").
- **Locked gear can't be sold** either ("UNLOCK IT FIRST"; owner, 2026-12-28): `GEAR_PLAN.md`,
  "Decided", item 12.
- **After a sale** the piece that takes the sold one's place is chosen, not the best piece at the top, so
  quick taps can't sell a top piece.
- **AUTO SELL is free for everyone since 2027-01-01** (owner; `MONETIZATION.md`, "The split"). The rest of this point is how it was until then.
- **AUTO SELL needed the Auto Sell Gear pass** (R$ 39). Without it the button has a lock,
  and a tap opens the purchase there. The server refuses the boxes (`Forge.setAutoSell`), and
  `GearUpgrade.autoSells` sells nothing, in every mode. Boxes ticked before the pass existed stay in the
  save and work again once the pass is owned. Drops into a full bag are still sold for everyone.
- **Tested in Studio:** `tools/tests/GearSell_Test.luau` (5 tests), `tools/world_boss/verify_w4.luau` and
  `tools/origin_boss/verify.luau`. On screen: one piece and 19 Epics sold, "SURE?" running out, CANCEL, a
  worn piece, a search with ticks, AUTO SELL locked and unlocked, MULTI SELL for pets, the shop card, and
  the BAG on the smallest phone. Bad requests to the server were refused.
- **Not tested:** buying the pass (Roblox says the owner's account owns it) and a real gift.

### CODES AVAILABLE! on MORE (2027-01-01)

- **The owner:** "add a codes available! if they havent claimed them all animated label in the more button". It's the hopping
  red tag of the SHOP's NEW SKINS! (`Client/UI/HopTag`), on the battle screen's MORE tile (`CODES_TAG` in `BattleHud`).
- **When it shows:** while a code on the CODES page isn't used yet and the player's level is high enough for it
  (`RewardsView.codesWaiting`, Claude's choice: most codes need level 40, and below it the tag would never go away). Not during
  the free recruits and the first mission. The community server's secret code doesn't count.
- **Checked in Studio:** claiming WELCOME at level 7 takes the tag away at once; `Community_Test` passes (4); seen on a computer
  and with the battle screen at 800x360. Not published.

### XP scrolls cut (2027-01-01)

- **The owner:** "waaay to much XP scrolls are given", then, with 8,183 small, 4,815 medium and 45 large ones unused after 10
  hours of play (6.1M XP, 12 heroes from level 1 to 100), and a first cut to about a third shown: "i still think its to
  much", "with this much i will never run out".
- **What was wrong:** Infinite paid 1 medium (1,000 XP) on a boss wave and, since 2026-12-16, 1 more on every wave from 50 on: a
  hero maxed (495,000 XP) every 40 to 55 minutes, AFK too. An easy Story boss, won in seconds, paid up to 430K an hour, and
  the secret boss's 2 large up to 80K.
- **Now (Claude's numbers):** Infinite pays 1 small a wave, boss waves too. Story pays 1 small a win on every stage and
  difficulty: scrolls don't climb with the rest of its pay. Raids pay 1 / 1 / 2 small (were 3 small / 1 medium / 2 medium). The
  secret boss pays 3 medium (was 2 large).
- **Scroll XP an hour**, with `tools/battle/farm.luau`'s squads at 2x, without the secret boss:

  | Squad | Infinite before | Infinite now | Raids' best now | Hours for one hero in Infinite |
  |---|---|---|---|---|
  | Rares, level 50 | 549K | 88K | none | 0.9 to 5.6 |
  | Legendaries +3 | 762K | 88K | 21K | 0.65 to 5.6 |
  | Legendaries, max | 706K | 77K | 47K | 0.7 to 6.4 |
  | Mythics, max | 585K | 63K | 34K | 0.85 to 7.9 |
  | Secrets, max | 532K | 56K | 49K | 0.9 to 8.8 |
  | Divines, max | 790K | 82K | 55K | 0.6 to 6.0 |

  Story's best is 35K to 46K.
- **Checked in Studio** (not published): waves 1 to 114 pay 114 small and no medium; `StoryPay_Test`, `SecretBoss_Test`, `HeroPass_Test`
  and `tools/raids/verify.luau` pass; Infinite's run summary leaves the medium tile out when there are none.
- **Heroes on the team still level by fighting**, so scrolls are for catching up the ones on the bench.
- **Not changed:** the scrolls players have, and the large ones that come once or by the week (Bond, guild, arena, quests, the
  HERO PASS). The LEVEL UP window's hint and the BAG's "found" lines name the right places now.

### Best farm per mode (2026-12-16)

- **Changed on 2026-12-23:** Story now pays player XP at about Infinite's rate ("Story pays player XP
  at Infinite's rate"). The hero XP it pays is unchanged.
- **The owner's rule:** Story is the best farm for materials (ore) and XP, Infinite for gems,
  emblems and scrolls, and the modes for items. Story dropping the most gear is right; the modes
  lead on the high tiers (Mythic and rarer). Other places still pay a little of everything: "we
  don't wanna exclude things".
- **Before**, per minute at 2x (estimates from the measured fight times plus loading; Story
  Nightmare boss stage and Nightmare Dr Demise raid at about 40 s each, Infinite wave 90 at about
  5.5 s): player XP Story 2,500 / Infinite 9,900; scroll XP Story 5,400 / Infinite 3,300 / raids
  30,000; gems Infinite 2,000 / Rush 1,400 / raids 720; Mythic gear Story 1 in about 3 hours, raids
  1 in about 2.
- **Changes** (Claude's numbers):
  - XP: Story's `WIN_XP` 20 to 60 and `XP_PER_LEVEL` 10 to 30 (3x); Infinite's
    `XP_PER_WAVE_NUMBER` 10 to 6. About 7,600 and 5,900 a minute.
  - Scrolls: Story pays 1 small a win (times the difficulty's scale; was 2) and a boss's 1 medium
    is no longer scaled. Infinite pays a medium scroll on every wave from wave 50
    (`WAVE_MEDIUM_FROM`, gone since 2027-01-01: "XP scrolls cut"), on top of the boss waves'. Raids pay 3 small / 1 medium / 2 medium (were
    1 medium / 1 large / 2 large). About Infinite 14,000, raids 3,000, Story 2,000 scroll XP a
    minute.
  - Gems: raids halved (30 / 70 / 160); Celestial Rush about 0.6x (120 to 440 a boss, 2,820 a full
    run; was 4,700). Infinite unchanged.
  - High-tier items: raid Mythic odds tripled (0.15% / 0.3% / 0.6% a piece). Origin Boss, Rush and
    World Boss odds unchanged (Origin is capped at one win an hour a boss; Secret and Divine only
    come from the modes already). Story's drop table (the owner's) unchanged.
- **Tested in Studio** (main place): Story 1-1-1 and 1-9-7 pay XP 90 / 1,680 on Normal and 270 /
  5,040 on Nightmare, 1 or 3 small scrolls and 1 medium on the boss. Infinite waves 49, 50, 51, 55
  and 90 pay 0, 2, 1, 2 and 2 medium scrolls (wave 50 and 55 are boss waves). Dr Demise pays 45 /
  105 / 240 gems and 3 small / 1 medium / 2 medium. A full Rush pays 2,820 gems. 200,000 Nightmare
  rolls: Mythic 1.24% to 1.86% a win by boss. No script errors.

### Slower player levels (2026-12-16)

- **The owner:** player levels came too fast ("slower for sure"); level 50 should take about 5 hours
  of play, then 2.5 hours (same day). A model of a new player grinding Story and Infinite at 2x (four Rare starters, the
  measured fight times and Infinite walls) had them at level 50 after 53 minutes, 100 after 2.5
  hours and about 700 after 100 hours, with nothing to use player level for past the level 50
  achievement.
- **The curve** (`PlayerDataConfig.xpToNext`): 12 x level squared to the next level (was 100 x
  level; 27 x level squared for 5 hours first). Level 1 needs 12, 10 needs 1,200, 50 needs 30,000 and
  100 needs 120,000. The same model: level 10 after about 4 minutes, 25 after 31, 50 after 2.5 hours,
  75 after 7.3 and 100 after about 17. (Before 2026-12-23, when Story's player XP came down to
  Infinite's rate; not modelled again since.) The planned trading (level 25) and auction house (level 50)
  come at about half an hour and 2.5 hours.
- Hero levels keep their own curve (`HeroStats.XP_PER_LEVEL`, 100 x level): the same model maxes a
  team of four at level 100 in about 2.5 to 4 hours, and the owner is happy with that. Saves keep
  their level; only the next levels cost more.
- **Tested in Studio** (12 x level squared): `xpToNext` gives 12, 1,200, 30,000 and 120,000 for
  levels 1, 10, 50 and 100; the model's 2.5 hours of XP (483,588) takes a new save to level 49, 95%
  of the way to 50; the first stage's 90 XP takes a new save to level 3; a save at level 200 stays
  there. The HUD showed "30 / 108 XP" at level 3. No script errors.

### Status colors (2026-12-18)

- **The owner:** every status effect needs its own color, and the texts and descriptions that name
  one should show it in that color. The owner approved the palette below ("Yes, build it").
- **The colors** (`StatusEffects.<effect>.color`, also the icon tint): each one reads on the dark
  navy panels and differs from the others and from white. The closest pairs (still apart) are
  Freeze and Haste, Confuse and Reflect, Stun and Undying, Hex and Regen.

  | Debuffs | | Buffs | |
  |---|---|---|---|
  | Burn | 255, 140, 40 | Shield | 60, 160, 255 |
  | Poison | 175, 230, 40 | Regen | 120, 250, 150 |
  | Bleed | 235, 30, 65 | Haste | 40, 215, 255 |
  | Freeze | 175, 235, 255 | Might | 255, 100, 45 |
  | Stun | 255, 230, 60 | Guard | 175, 198, 240 |
  | Time stop | 60, 235, 210 | Taunt | 255, 95, 125 |
  | Slow | 175, 140, 255 | Undying | 255, 245, 170 |
  | Weaken | 170, 160, 125 | Reflect | 235, 155, 255 |
  | Armor break | 255, 170, 130 | | |
  | Confuse | 255, 100, 215 | | |
  | Blind | 130, 140, 170 | | |
  | Seal | 255, 185, 40 | | |
  | Despair | 105, 120, 250 | | |
  | Moonless | 165, 80, 245 | | |
  | Hex | 40, 195, 100 | | |
  | Flattened | 225, 195, 150 | | |

- **How text names an effect:** with a capital, as its name or one of the forms in
  `StatusEffects` `FORMS` ("Stuns", "Burning", "Armor break", "Time stopped"). A lowercase word stays
  plain on purpose: "the ground burns" isn't Burn. A kit's team boost, cut and haste are written as
  the effects they are: "Every hero gets Might and Guard for 6s (20% more damage, 15% less damage
  taken)". Old wording was brought in line in `HeroStats`, `Passives`, `PetDefinitions` and three
  boss tips (for example "breaks armor by 20%" is now "gives it 20% Armor break").
- **The helper:** `StatusEffects.richText(text, upper?)` wraps each named effect in a RichText
  `<font color>` tag (and puts the text in capitals when `upper` is set). It keeps tags and entities
  already in the text, leaves a name inside another color tag alone and escapes a stray `<`, `>` or
  `&`. `StatusEffects.escape` escapes a plain name. `StatusEffects.hex` gives an effect's color.
- **Where it shows:** every screen with ability text turns on `RichText` and goes through the helper:
  the hero dossier (`AbilitySwitch`, so the Heroes menu, hero details and the recruit preview), the
  BAG and GEAR pages, the gear picker, the gear preview, pets (skill), Boss Rush, Origin Boss and
  Raids (boss info, traits, specials, tips and their gear drops), player inspect and the auction
  forms. `AbilitySwitch` measures `ContentText`, so the tags don't count toward the scroll height.
- **Left out:** pet passives (stat lines that never name an effect), battle popups (one color each)
  and the admin TEST LAB.
- **Tested in Studio:** all 733 texts (88 heroes with their ascended lines, every gear piece, pet
  and boss text) went through the helper in both cases with matched tags and unchanged words, and
  every effect a kit gives is named in its text (two known exceptions: Infinity Mad Robot's Blind
  is in its passive, and Job Master's copied Armor break comes from the copied ultimate). In a
  playtest the dossier (Job Master's COPYCAT COMBO, Red Witch's CHAOS MAGIC), the BAG, two pet skills
  and the Raid I INTEL showed the names in color with no raw tags and nothing cut off. No script
  errors.
- **Tap a name to read it** (the owner, same day, instead of a STATUS EFFECTS page: "make it so its
  clickable, and if they click they can read what it does"). `Client/UI/StatusTip.luau`: tapping a
  colored name opens a small tip above it (below when there's no room) with the effect's icon, its
  name in its color, BUFF or DEBUFF and what it does (`StatusEffects.<effect>.tip`). A tap anywhere
  closes it, a tap on another name opens that one, and it goes when the label changes or its menu
  closes. The tip has no numbers on purpose: the text the name is in gives them ("20% Armor
  break"), so the tip says what the effect is ("Takes more damage").
  - A label can't make one word a button, so `StatusTip.attach(label)` listens for taps on the
    whole label and finds the word from its layout: `StatusEffects.find` gives where each name is in
    the label's `ContentText`, and `TextService` measures which line each name wraps onto and where
    it starts and ends there (with the label's alignment, padding and, for a `TextScaled` label, the
    size it drew at). A press that moves (a scroll) opens nothing. Every label above that goes
    through `richText` is attached.
  - A tap's position and a label's `AbsolutePosition` both count from below the top bar, even in a
    ScreenGui that ignores the inset, so no inset is added (an inset put every tap 58 px off).
  - **Tested in Studio:** in the Heroes dossier, tapping ARMOR on Job Master's COPYCAT COMBO and
    BREAK wrapped onto the next line each opened the ARMOR BREAK tip over that word, and a tap on
    another name switched to it. The BAG, pets and boss screens, closing on scroll, and the navy
    background fix are not tested yet: the main place's Studio closed during the test.

### First-time tutorial (2026-12-26)

New players get the first mission. The server keeps their checkpoint in SaveData.tutorial.

1. **Pick.** `Client/Tutorial/PickScene.luau`. The ten free reveals lead directly to a four-hero
   picker: four spots on the floor that the heroes land on, everyone recruited in a row below, and
   the team power. The places match the Heroes menu. Tap a hero on the team to take them off or
   choose the next place. Other heroes stay where they are. Quick Pick fills all four with the
   strongest team.
2. **Boss.** `Client/Tutorial/OpeningFilm.luau` plays Dr Demise's entrance over the arena (6.4
   seconds, it can't be skipped); the server holds the fight until the client says it's over
   (`EntranceDone`), at most 45 seconds. Only the boss bar and the four cards show until the gear is
   taken. He's drawn 1.55 times as big. His HP is nine times the team's combined attack, he uses 10%
   of his base attack and he can't seal heroes. At 40% HP, or after 6 seconds of fighting, nobody
   starts a new attack; once all four are home he throws the team back and the fight stands still: one hero's card stays lit (`starId`, the strongest attacker who isn't
   a Support) and only their ultimate counts. After 10 seconds without a tap it casts itself. He
   can't drop under 40% HP before it. The fight gives no ordinary Infinite rewards or checkpoint.
3. **Gear.** `Client/Tutorial/GearScene.luau`, over the same arena. VICTORY: the four heroes level
   up one after another (a jump, a light pillar, LEVEL UP! and their own power gain), then all at once
   as the team power climbs. Then the Reinforced Crowbar and the Vigilante Vest drop in (owner,
   2026-12-26: a weapon as well), and the player picks who wears both: the hero with their gear
   slots, attack, HP and power before and after, and EQUIP. The hero who gains the most power starts
   chosen. The server grants and equips both pieces together, then holds Infinite
   (`GEAR_MAX`, 6 seconds at most) while they fly into their slots and the numbers climb.
4. **Goal.** Infinite begins with a BEAT WAVE 5! band that doesn't block taps. Then two tips
   (`Client/Tutorial/ButtonTips.luau`) point at the 2X SPEED button and the AUTO button until each
   is on; the fight goes on and nothing is blocked. AUTO starts off, so the player's tap turns it
   on. Clearing Wave 5 ends the tips and pays the existing 5,000 gems once alongside normal wave
   rewards.
5. **Ready.** `Client/Tutorial/ReadyScene.luau`: YOU'RE READY TO EXPLORE!, with STORY recommended
   (opens the map on the next stage), RECRUIT and KEEP FIGHTING. It waits until no menu, reveal or
   other mode is open, and comes back on the next join until something is chosen. Then the tutorial
   is Done.

The Emperor God film doesn't play for a brand-new player. It comes on their next join
(`EmperorIntro.eligible`).

Client/Tutorial/FirstMission.luau renders the mission. Features/Tutorial/TutorialConfig.luau
sets the reward, gear, boss and timing. The Studio cases in tools/tests/Tutorial_Test.luau
cover checkpoint recovery, team validation, the opening fight and one-time rewards.

#### Previous tutorial (2026-12-22)

Only saves already marked Pending get the old tips and their original payout. The welcome
and ten individual reveals still apply to new players.

1. **WELCOME, HERO!** (`Summon/SummonMenu.luau`): LET'S GO! closes it and lights up the RECRUIT
   portal. Tapping the portal calls the 10 free recruits. They're always shown one by one, with no
   SKIP, even with the Skip Recruit Animation pass (owner, 2026-12-22).
2. **Six tips** once the first fight is on screen, each lighting up one part of it: YOUR TEAM,
   ULTIMATES, AUTO MODE, HEROES, MORE TO PLAY and FREE REWARDS. NEXT or a tap on the lit part goes on;
   SKIP TIPS goes straight to the reward. The battle keeps going behind them. AUTO MODE (owner,
   2026-12-24) lights up the AUTO button: a tap on it turns AUTO on for real, shows it green for a
   moment and goes on; NEXT leaves AUTO as it is.
3. **YOU'RE READY!**: START PLAYING pays `TutorialConfig.REWARD_GEMS` and the gems fly to the counter.

- **Original eligibility.** Saves that took their free recruits under the old flow (`SaveData.tutorial` goes "" ->
  "Pending" -> "Done"). Older saves stay "" and get neither the tips nor the gems.
- **Paid once:** the server pays only from "Pending" (`Progress.finishTutorial`). A player who leaves
  halfway sees the tips again on their next visit and is paid then.
- **Where:** `Client/Tutorial/Tutorial.luau` (the steps, texts and layout),
  `Features/Tutorial/TutorialConfig.luau` (the reward). `Client/UI/GemFlight.luau` is the flying
  gems, shared with the offline reward.
- **To see the current onboarding in Studio**, set `PlayerDataConfig.STUDIO_NEW_PLAYER` to true and press Play. Set it
  back to false afterwards. `tools/tests/Tutorial_Test.luau` checks who gets it and the payment.

### Bond without titles and borders (2026-12-24)

The owner took the Bond titles (levels 5 and 10) and borders (levels 7 and 10) out. Level 5 now gives
only +5% HP and ATK, level 7 gives 50 emblem tokens, and level 10 only +10% HP and ATK and +3% energy.
The other levels are as they were (`BondConfig.MILESTONES`).

- The BOND screen has no title and border buttons, so its list of levels is taller. The player's level
  panel always has its gold rim.
- What older saves had equipped is dropped when they load (`Progress.normalize`). Heroes already past
  level 7 don't get its tokens afterwards. New heroes no longer need titles.
- `tools/tests/Bond_Test.luau` checks the pay, the stats and an older save.

### LEAVE row clear of PAUSE (2026-12-24)

The owner found LEAVE STAGE / AUTO: REPEAT lying over PAUSE on their phone. The row
(`placeModeBar` in `BattleHud.luau`, shared by Story, Raids, Origin Boss, World Boss and Boss Rush)
was never narrower than the level box, even with less room than that before PAUSE. Now it always
stops short of PAUSE. Where that makes it narrower than the level box, the buttons' words go on two
lines, and the hint under the row stays inside the row's width.

### Story mode: Act 2 (2026-12-24)

Act 2, TECHNOLOGICAL WARFARE, after act 1's Nightmare. It was built with nine chapters and has ten and 46 stages since
the same day ("Ten chapters an act" below, which replaces chapter 9 in the table here). The owner gave the
cast of each chapter (their "stage 1 to 9"), the origins, 63 items (7 a chapter) and the art in
`src/assets/Story_Mode/Act_2`, and the powers of acts 2 to 5 the same day (`CONTENT_REBALANCE.md`,
"Story over five acts"). Its rules are act 1's (chapter 1's section above).

- **The chapters** (goons: the fighter, the tank, the support; in brackets each stage's level, which sets
  its place in the act's powers):

  | Chapter | Map | Goons | Stages |
  |---|---|---|---|
  | 1 SONIC HEIST | `VibraniumVault` | Vibranium Smuggler, Smuggler Enforcer, Arms Dealer | VAULT DOORS (55), CRYSTAL STORE (56), THE SOUND CANNON (58, boss Klav) |
  | 2 THE MOUNTAIN THRONE | `JabariGate` | Jabari Warrior, Jabari Brute, Jabari Shaman | SNOWBOUND PASS (59), IRONWOOD GATE (60), THE GREAT GORILLA (62, boss Mpaku) |
  | 3 THE USURPER | `WakandanGate` | Rogue Wakandan Soldier, Vibranium Guardian, Wakandan Technician | DUSK PATROL (63), CRYSTAL SPIRE (64), GOLDEN CLAWS (66, boss Death Monger) |
  | 4 LIVE WIRE | `TurbinePlant` | Industrial Trooper, Powered Exosuit, Armor Engineer | LOADING DOCK (67), TURBINE HALL (68), EYE OF THE STORM (69, elite Whirlgust), COIL DECK (70), CRACK OF THE WHIP (72, boss Whip Hero) |
  | 5 PHASE SHIFT | `QuantumLab` | Phase Operative, Quantum Guardian, Quantum Technician | PARTICLE HALL (73), FLICKER ROOM (74), BEATLE STRIKE (75, elite Beatle Hero), BROKEN CORE (76), OUT OF PHASE (78, boss Phantom) |
  | 6 SMALL WARS | `PymReactor` | Pym Soldier, Enlarged Trooper, Pym Scientist | SHRINK CHAMBER (79), GROWTH TANKS (80), SWARM WARNING (81, elite Barber), RED REACTOR (82), THE BIG STING (84, boss Yellowcoat) |
  | 7 COLD WAR MACHINES | `ArmsFactory` | Armored Soldier, Heavy Assault Armor, Energy Technician | ASSEMBLY LINE (85), COLD SNAP (86, elite Snow Tempest), WEAPONS FLOOR (87), TITANIUM WALL (88, elite Titanium Guy), REACTOR ROW (89), RED THUNDER (91, boss Red Dynamo) |
  | 8 HOSTILE TAKEOVER | `DroneFactory` | Hammer Combat Drone, Heavy Hammer Drone, Maintenance Drone | DRONE BAY (92), LASER GRID (93, elite Living Beam), TEST RANGE (94), FIREPOWER DEMO (95, elite Fire Force), HEAVY DIVISION (96), THE LAST BID (98, boss Metal Monger) |
  | 9 MASTER OF THE RINGS | `ExtremisLab`, then `TenRingsTemple` | Extremis Soldier, Brute and Scientist; in the temple Ten Rings Warrior, Guardian and Mystic | INJECTION WARD (99), FALLOUT (100, elite Radioactive Guy), STOLEN ARMOR (101, elite Ezzkil Sten), MELTDOWN (103, boss Aldich Kian), JADE COURTYARD (105), THE TEN RINGS (107, boss Canto) |

- **Act select (owner, 2026-12-24: "a menu before the story mode that display act 1-5 (3-5 coming soon)"):**
  `Client/Story/ActSelect.luau`. PLAY STORY opens it, before the map.
  - Five comic covers side by side. The open one shows the act's map, three of its villains in their
    ultimate poses, its stars on each difficulty, the next stage and ENTER ACT. The others are narrow
    strips, and a tap opens one.
  - It opens on the act with the next stage, or with the stage being fought (IN BATTLE). ENTER goes to that
    stage. An act just opened says NEW!.
  - A locked act shows its villains as dark shapes and what opens it. LOOK INSIDE shows its map.
  - Acts 3 to 5 say COMING SOON under hazard tape, on maps from other modes under a half-clear black (owner,
    2026-12-24: a black-out, not grey, and only on the acts that aren't in the game).
  - The covers have the riveted metal frames of the newer menus: gold on the open one, steel on the others.
  - The map's "<" tab goes back to the covers, and the covers' to PLAY. A result's MAP still opens the map.
  - A new act needs its cover in `COVERS` (map, color, villains) besides its place in `StoryDefinitions.ACTS`.
  - Check it with `tools/verify_act_select.luau` in a playtest (client).
  - Claude's proposals: which villains and maps are on the covers, the colors and the wording.
- **Two acts in the menus:**
  - The map has arrows for the act above its chapters too. The last Nightmare win's button is VIEW ACT 2.
  - PLAY's story card follows the climb: Normal, Hard and Nightmare of an act, then the next act. (Before,
    it followed Normal only and then said ALL STAGES CLEARED!) With every stage won it shows the story's
    last boss.
  - CRAFT has a tab for each act. BAG > MISC lists the materials by act, then chapter; it sorted by chapter
    alone, which would have mixed the two acts.
- **Pay in a straight line (owner, 2026-12-24: "scale it linearly"; `StoryRules.winPay`):** act 1 pays 1,
  2 and 3 times its Normal pay. Act 2 climbs from 3 to 4 times on Normal, to 5 on Hard and to 6 on
  Nightmare, and act 5 ends at 15. It counts for gems, hero XP, small scrolls and the
  first-clear gems, on what act 1's last stages pay. Material counted too until 2026-12-29. Now every act pays
  act 1's: 11 to 30 a win, 2 times on Hard and 3 on Nightmare (owner: "we cant keep scaling the story item
  crafting. 98 for 1 fight is literally 2 whole items"), because the craft prices are the same in every act. The
  story menu's plate says 1X, 2X and 3X in every act too ("UP TO" from act 2 on, where only the material is that
  much more than on Normal). Ore climbs slower: 29 / 36 / 42 at act 2's last
  boss, and 100 at act 5 Nightmare's. Player XP stays at act 1 Nightmare's 858 at most (Infinite's
  rate), and the drop chances are unchanged, so act 2 Normal's are lower than act 1 Nightmare's. That's
  for the owner to judge.
- **Achievements** (proposal): chapters 3 and 6 of act 2, the whole act on each difficulty, and all its stars. `RewardsConfig.STAR_MEASURES` counts each act's stars on their own, so a new act never moves an
  older one's goal.
- **Gear:** seven pieces a chapter, 63 in all (80 since chapter 10 and the third Rare), and a material for each chapter (Vibranium Shard, Ironwood
  Splinter, Kinetic Bead, Turbine Blade, Phase Prism, Pym Dust, Titanium Ingot, Targeting Chip, Ring
  Fragment; `GearMaterials`, icons from `tools/ui/make_icons.py`). See `GEAR_PLAN.md`, "Story Act 2".
- **The maps' floors:** the owner saw heroes "flying" on five maps. Their floors began 68 to 74% of the way
  down, and the upper row stands at 69%. The cut now raises those five floors
  (`tools/sprites/README.md`, "Where a map's floor begins"). No map had to be drawn again.
- **Red splashes** of four enemies are red again since 2026-12-24 (owner), like the rest of the red art
  (`stash/blood/README.md`).
- **Testing it:** in admin mode, `Remotes.Admin:FireServer("StoryOpen", 2)` from the client's command bar
  wins every stage before act 2 on the throwaway save, so act 2 starts fresh. Without a number it wins
  every stage. Scripts: `tools/battle/verify_rebalance.luau` (powers and unlocks),
  `tools/battle/story_act.luau` (every stage at its recommended power), `tools/battle/story_reach.luau`
  (how far each team gets) and `tools/gear/verify_act2.luau`.
- **Tested in Studio (2026-12-24):**
  - Every enemy's attack and special on its own map; all ten maps with both rows filled.
  - Real stages played: 2-1-1, 2-1-3, 2-2-1 and 2-5-5, with AUTO going on from chapter 1's boss into
    chapter 2. SKIP, BEAT and a craft too. Locked stages are refused.
  - The Story menu, a win card, PLAY, BAG, CRAFT and the achievements at phone and computer size.
  - The balance: `CONTENT_REBALANCE.md`, "Act 2, measured".
- **Claude's proposals (the owner decides):**
  - The chapters' and stages' names, every stat and special, the round mixes and the levels.
  - The order inside chapters 7, 8 and 9, taken from the numbers in the art's file names. In chapter 9 the
    Extremis half comes first and Canto is the last boss; the owner's table names the Ten Rings first.
  - Chapter 6's elite is Barber, as in the owner's table (`BarberElite`). It was called Vasp Hero for part of
    2026-12-24, until the owner told the two apart: the purple one is Barber, the yellow one Vasp Hero, who is in no
    stage.
- **First hit bursts (owner, 2026-12-24: "fix the hitburst"):** the first time a picture shows it takes
  about 0.33 s to appear, though it's preloaded, and a hit burst lasts 0.3 s, so 15 of 29 first bursts were
  never seen. `Client/Battle/WarmPictures.luau` now shows a one-pixel, nearly clear copy of each of a
  fight's pictures until it has loaded, in every mode. `WaveCleared` names the next wave's enemies
  (`coming`), so theirs load during the break.
- **Five redrawn (owner, 2026-12-24: "Some where not following our style"):** Metal Monger, Titanium Guy,
  Whirlgust, Whip Hero and Beatle Hero have new sheets, under their old file names.
  - The owner: the effects needn't change "as long as the color is not completly different". Whirlgust and
    Beatle Hero keep theirs. Metal Monger (gunfire and rockets), Whip Hero (steel whips, blue sparks) and
    Titanium Guy (his fists are arm cannons now) use their new sheets'.
  - Sizes and stats are as before. Metal Monger's and Titanium Guy's attacks sound like a gun and a blaster
    instead of a punch.
  - Metal Monger shoots from a distance now (`range` 32). Titanium Guy still fires from up close, in front
    of his two soldiers (owner, 2026-12-24: "what u think is best"). Metal Monger's fight stays as hard as it
    was: `CONTENT_REBALANCE.md`, "Act 2, measured".
  - A shot's picture faces the way its shooter does and tilts 30 degrees at most (`MAX_SHOT_TILT` in
    `Battle/Effects.luau`), for every fighter. At a hero right in front of him his bullets pointed straight
    down.
  - Everything Must Go and Whiplash still play the first sheets' bursts (`gearBlast`, `gearBurst`), so the
    gear looks as it did. The sheets those come from are in `src/assets/Story_Mode/Act_2/Old_effects/`.
- **Chapter 9 had six stages before the split below (owner, 2026-12-24: "stage 2-9-6 elite is not apart of that story", "that storyline
  doesnt have an elite"):**
  - Ezzkil Sten is 2-9-3's elite now, in the Extremis lab with Extremis goons, in place of the goon stage
    BURNING HALLS. The old 2-9-6 is gone and Canto went from 2-9-7 to 2-9-6. The temple is stages 5 and 6.
  - The act's powers still end where they did. JADE COURTYARD's level went from 104 to 105, to keep the steps even.
  - Saves from before are moved over once as they load (`SaveData.storyLayout`, `Progress.normalize`): a win over
    Ezzkil Sten or Canto goes with him, so nobody has Canto as beaten who only beat the old 2-9-6.
    `tools/tests/StoryLayout_Test.luau` checks it.
- **For act 3's art:** a map's floor should begin about 61 to 66% of the way down its picture.

### Ten chapters an act (2026-12-24)

Chapter 9 was in two places in both acts: Chinatown and Oscorp, the Extremis lab and the temple. The owner made each
place a chapter of its own ("Would it be smarter to make 10 chapters instead of 9", then "lets do it"). Both acts now
have 10 chapters and 46 stages: 138 stars a difficulty, 414 an act.

- **The chapters** (in brackets each stage's level; **new** stages are goon stages between two old ones):

  | Chapter | Map | Stages |
  |---|---|---|
  | 1-9 CHINATOWN DEMONS | `Chinatown` | DRAGON GATE (46), INNER DEMONS (47, elite Mister Positive), LANTERN STREET (48), BLACK TIDE (50, boss Symbiote) |
  | 1-10 OSCORP NIGHTMARES | `OscorpLab` | **new** SECURITY LOBBY (50.5), SPECIMEN WING (51, elite), **new** HYBRID LAB (51.5), GLIDER HANGAR (52, elite Hob), **new** EXECUTIVE FLOOR (53), PUMPKIN NIGHT (54, boss Green Imp) |
  | 2-9 EXTREMIS OUTBREAK | `ExtremisLab` | INJECTION WARD (99), FALLOUT (100, elite Radioactive Guy), **new** BURNING HALLS (100.5), STOLEN ARMOR (101, elite Ezzkil Sten), **new** CORE ACCESS (102), MELTDOWN (103, boss Aldich Kian) |
  | 2-10 MASTER OF THE RINGS | `TenRingsTemple` | **new** THOUSAND STEPS (104), JADE COURTYARD (105), **new** INCENSE HALL (106), THE TEN RINGS (107, boss Canto) |

- **Older stages kept their level,** and with it their power and their enemies.
- **Gear:** 15 new pieces, 8 in act 1 and 7 in act 2, so every new chapter drops 7 to 9. The owner approved the art and
  picked the Mythic, the Dragonfire Fists. The old chapter 9's pieces went to the chapter whose villain carries them. Two
  new materials: Mask Shard (1-9) and Extremis Ember (2-9). See `GEAR_PLAN.md`, "Chapters 9 and 10". Later that day the
  owner settled on 8 pieces a chapter, with one Rare for each slot: act 1 lost its fourth Rare, and players' copies
  become one that stays; act 2 got one more a chapter (`GEAR_PLAN.md`, "Three Rares a chapter").
- **Pay:** chapter 10 pays ore like chapter 9 (`StoryConfig.ORE_CHAPTERS`), so the last bosses still pay 10 / 16 / 23 ore
  in act 1 and 29 / 36 / 42 in act 2. A stage's place in its chapter sets its other pay (`StoryRules.payStep`), so
  some moved stages pay a little more or less than before.
- **Saves** move over once as they load (`SaveData.storyLayout` 2, `Progress.normalize`). A new goon stage takes the
  stars of the old stage after it, so a finished act stays finished and nobody is locked out of a stage they had won.
  Those players get no first-clear gems for it. A save starts with as much of a new material as it had of the old one.
- **When publishing: restart all servers.** An older server deletes what it doesn't know as a save loads. A player who goes
  from a new server back to one still on an older version would lose their chapter 10 wins and the two new materials for
  good, and the older code can't be changed to prevent it. The same goes for any later change to the story's numbering.
- **Achievements** count the chapters and stars from the story (`RewardsConfig`), so they followed by themselves.
- **Tested in Studio:** `tools/tests/StoryLayout_Test.luau` (layout and saves), `tools/tests/StoryPay_Test.luau`,
  `tools/gear/verify_act2.luau` and `tools/battle/verify_rebalance.luau`; 480 fights on the four chapters at the
  recommended power, AUTO on, all won; the ability scene, the story map and CRAFT at computer size, the last two at
  phone size too. Stages that don't exist are refused.
- **Claude's proposals (the owner decides):** the new stages' names and levels, how stars and materials move, and the new
  pieces' names, rarities, stats and passives.
- **Acts 3 to 5:** plan ten chapters with one place, one gang and one story each.

## After the first release

The three boss modes come first: the owner wants them right after the first release. Their order
among themselves, and the order of the rest, is a suggestion, decided after seeing how the first
release is played. "The owner's prototype" has a proposed order for the systems it adds.

1. **Boss raids:** raid villains with difficulties from Normal up, played solo or in a party from the
   start, with gear drops and medals. Needs the gear system and co-op battles. See "Game modes".
2. **Boss rush:** 10 bosses in a row, gems pile up, give up to keep what you have. See "Game modes".
3. **World boss:** one giant boss shared by every server, with a damage leaderboard and loot by
   damage. See "Game modes".
4. **Sidekicks:** rolled from capsules with gems, one equipped at a time, each with a team buff.
5. **Crisis events:** limited banners with a timer and featured hero, paid for with gems earned in
   the game.
6. **Secret bosses:** a villain mastermind appears on a set wave; a break bar that heavy hits and stuns fill.
7. **Guilds, crests, awakening, VIP, daily rewards, codes.**

## Open questions

Decide these before the step that needs them:

| Question | Needed by |
|---|---|
| The next heroes (art, names, roles, ultimates). (The heroes' rarities are answered: the owner's sheet, 2026-12-10, in "Rarities".) | Step 7 |
| Henchmen art: Thug, Drone and Brute are still blocks (no wave uses them since 2026-12-13: "Infinite: random waves") | Step 6 |
| Story mode: the shape is answered (Act 1, ten chapters, the owner's stage layouts and round rules, Normal, Hard and Nightmare: "Story mode: Chapter 1"). Chapters 2 to 9 are in (Claude's proposals for their names, stats and levels are in "Story mode: chapters 2 to 9"). Still open: whether Hard should be harder for a new team (a fresh team clears Chapter 1 on Hard with 3 stars; +30 and +60 levels would make Hard need some levelling), and whether the recommended power should grow faster past level 40 | Before the release |
| Which sheets in `src/assets/Bosses` are enemy bosses and which are playable heroes (owner: some of each; ask one sheet at a time). The rarity sheet gives 22 villain sheets a rarity (see "Rarities"): are some of them meant to be summonable heroes? | Step 7 |
| Gear: the slots and stats are answered (see "Gear: the item system"), and story stages drop it (proposal in "Story mode: Chapter 1"); still open: each piece's passive and the Mythic abilities (Codex) | The release passives go in |
| Parties: answered 2026-12-15 (the same server, up to 4 players, who make one team of four heroes and pick one pet): see `docs/RAIDS.md` | Boss raids |
| World boss: answered 2026-12-14 (25 billion HP, scaled by hand; a new boss every 4 hours; the reference screen's rewards): see `docs/WORLD_BOSS.md` | World boss |
| Test saves: start the first release on a new data store name, so the owner's test progress (and anyone else's from testing) doesn't carry over? | Step 9 |
| The balance pass: hero levels, scroll income and the stand-in ×3.8 boost (owner: later, once more heroes and levelling are in) | Step 7 |
| Rewards while offline: the prototype has them (up to 48 hours); how much they give | The release they go in |
| Origins: are the prototype's numbers right (2x damage, half taken back)? (They don't count in Infinite: owner, 2026-12-10.) And which origin does each Infinite henchman and Demise get, for the modes where origins count? | The balance pass |
| The prototype's Robux shop: in or out? The plan says nothing is bought with Robux, because the game is private | Answered 2026-12-16 (owner): in, with Infinity Gems (`MONETIZATION.md`) |
| The systems that need other players (duels, trading, auction house, guilds, leaderboards, chat; the players list is in, 2026-12-14): build them? | After the first release |
| The proposed order in "The owner's prototype": which systems go in the first release | Before step 7 |
| Passives: one per hero; does Codex write the concepts, as for ultimates? | The release passives go in |
| Awakening: a new special for every hero, and new art for the awakened form or the same art? `src/assets/Ascended_Heroes` already has awakened sheets for 9 heroes (Angry Hero, Arrow Hero, Deceptive God, Metal Hero, Shield Hero, Shukri, Storm Mutant, Thunder Hero, Winged Hero) | Update 1 |
| Kitchen: what food does (crests are built as emblems, with the owner's stats) | Update 4 |
| Summoning: what the prototype's FREE x10 button and LUCK setting do | Update 5 |

## Risks

| Risk | What we do about it |
|---|---|
| Art takes longer than code | Placeholder art from day one; the first art batch is small |
| Item or gem duplication | Server decides everything; ProfileStore session locks; summon log |
| Many battles running on one server | Simple 10-ticks-a-second simulation; measure server load in step 2 with 20+ test battles |
| Copyright takedown | The game stays private and the owner has the rights to the art (rule 1) |
| Not finished for the birthday | Build order puts a playable battle first; each step ends playable |
