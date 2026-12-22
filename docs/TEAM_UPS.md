# Team-ups

Two heroes with a synergy fight better on the same team: both get a stat bonus, and the pair brings a
status effect. Built 2026-12-22.

## Decided (owner, 2026-12-22)

1. **Only these 23 pairs.** The other 42 heroes have no team-up.
2. **The effect is a stat and a status effect, nothing special:** no new mechanics, duo moves or scenes.
3. **Each pair gets about 20 to 30% of a stat that fits,** more for rarer pairs.

## The pairs

| Team-up | Heroes | Both get | When | Status effect |
|---|---|---|---|---|
| Force Family | Stretchy Hero (Legendary) + Invisible Hero (Secret) | +29% HP | wave start | Guard 30%, 8 s |
| Hot Rocks | Flame Hero (Legendary) + Rock Hero (Legendary) | +26% attack | every 3rd attack | Burn 20%, 5 s |
| Bark and Blast | Rocket Vermin (Rare) + Trunk (Rare) | +20% attack | wave start | Shield 12%, 10 s |
| Masters of Time | Wung (Rare) + Sorcerer Hero (Mythic) | +24% energy gain | every 4th attack | Slow 20%, 3 s |
| Tribal Might | Mpaku (Rare) + Akoya (Rare) | +20% HP | wave start | Might 20%, 8 s |
| Calm and Fury | Invisible Warrior (Rare) + Empathy Alien (Epic) | +21% HP | own ultimate | Might 15%, 5 s |
| Royal Siblings | Shukri (Epic) + Panther Hero (Legendary) | +24% attack speed | own ultimate | Haste 15%, 5 s |
| Old Comrades | Cold Soldier (Epic) + Shield Hero (Epic) | +23% attack | every 6th attack | Freeze, 1 s |
| Wild Cards | Gamble (Epic) + Beasto (Rare) | +21% attack | every 4th attack | Blind 20%, 3 s |
| Best Frenemies | Deathpool (Epic) + Claw Mutant (Legendary) | +24% attack speed | every 3rd attack | Bleed 20%, 4 s |
| Titan's Enforcers | Cull Obsi (Epic) + Ebony Mao (Legendary) | +24% HP | every 4th attack | Weaken 20%, 4 s |
| Till Death | Proxima Night (Epic) + Corve Glavius (Epic) | +23% attack | every 4th attack | Moonless 12%, 4 s |
| Armored Allies | Battle Machine (Epic) + Metal Hero (Legendary) | +24% special | every 4th attack | Armor break 12%, 4 s |
| Thunder and Lies | Thunder Hero (Mythic) + Deceptive God (Legendary) | +27% energy gain | every 4th attack | Confuse 25%, 3 s |
| Psychic Rapport | Laser Eye (Legendary) + Jean Gravy (Mythic) | +27% attack | own ultimate | Might 20%, 5 s |
| Mind Storm | Mind Professor (Mythic) + Storm Mutant (Mythic) | +29% energy gain | wave start | Haste 25%, 6 s |
| Unstoppable Force | Professor Magnet (Secret) + Jugg Titan (Legendary) | +29% HP | wave start | Reflect 50%, 10 s |
| Twin Chaos | Red Witch (Secret) + Speedy Silver (Epic) | +27% attack speed | every 4th attack | Armor break 15%, 4 s |
| Self-Repair | Oracle (Secret) + Mad Robot (Mythic) | +30% attack | own ultimate | Regen 4%, 5 s |
| Swamp Shock | Reptile (Rare) + Electric (Legendary) | +23% attack speed | every 6th attack | Stun, 1 s |
| Skull and Crossbones | Cross Skeleton (Rare) + Red Skeleton (Rare) | +20% attack | every 3rd attack | Burn 15%, 4 s |
| Smoke and Talons | Condor (Rare) + Enigma (Epic) | +21% attack | every 3rd attack | Bleed 15%, 4 s |
| Sinister Science | Dr Squid (Legendary) + Green Imp (Legendary) | +26% special | every 4th attack | Poison 1%, 4 s |

"Every nth attack" puts the effect on the enemy hit, and each hero counts its own attacks. "Wave start"
and "own ultimate" give it to both heroes. What each effect does is in `StatusEffects`.

## Proposals (Claude's)

The owner gave the pairs and the rules above; the rest is Claude's and can change:

- The names, which stat and which effect each pair has.
- **The size** climbs evenly with the two rarities added up (Rare 1 to Divine 6), from 20% for two Rares
  to 30% for a Mythic with a Secret (`TeamUps.share`).
- **Only attack, HP, attack speed, energy gain and special.** 20 to 30% crit, dodge, lifesteal or
  defense would be worth two to three times as much, and would run into their caps.
- **The stat lasts the whole battle,** also when the partner falls. The effect comes only from the heroes
  still standing.
- **Every mode counts them,** duels too, and a raid party's pair can belong to two players.
- Ascended heroes keep their team-up.

## How it works

- **Data:** `Features/TeamUps/TeamUpDefinitions`. To change a pair, change its entry; every menu's text
  comes from it.
- **Rules:** `Features/TeamUps/TeamUps`: which team-ups a team has, the size, the text.
- **Stat:** added with gear, emblem, Bond and pet (`HeroStats.addBonuses`), under the same caps. So it
  counts in team power, the POWER leaderboard and the World Boss's scaling. The HERO leaderboard ranks
  single heroes and leaves it out, and so does the attack the pet's skill goes by.
- **Effect:** a passive block each of the two heroes runs beside its own (`PassiveRunner.setup`). `Pair`
  in `Passives.Who` is the hero and its partner.
- **The same effect doesn't stack** (StatusEffects): when a hero's kit already gives a stronger one, the
  team-up only makes it last longer. Check the two kits before picking an effect.
- **Menus:** the TEAM-UP tab beside ULTIMATE and PASSIVE (`AbilitySwitch`; it says ON when the partner is
  on the team), the TEAM-UP tag on the team's cards (one color for each pair) and the line under them.
  In battle the name rises over both heroes at the start (hidden with DAMAGE NUMBERS off).
- **EQUIP BEST ignores them:** it takes the four strongest single heroes, as before.

## Checked (2026-12-22, Studio)

- `tools/team_ups/verify.luau` (run it in a playtest's Server): all pass. It checks the data, then
  fights with every pair: each stat against the same two heroes without the team-up, each effect from or
  on both heroes, a level-up in battle, and duels.
- **Balance:** a level 30 team with the pair, from wave 55 until it falls, 24 fights each way. A team-up
  adds 1.4 waves on average, from 0.1 (Armored Allies) to 4.1 (Royal Siblings). +20% attack and HP on
  the same two heroes adds 1.6. The noise is large, about 0.7 waves a pair, so the order between pairs
  isn't reliable. Freeze and Stun went from every 8th to every 6th attack after this run.
- **On easy waves** enemies often fall before a 3rd or 4th attack, so the attack effects mostly show on
  bosses and hard waves.
- Looked at: Heroes menu, hero details, player inspect, Origin Boss picker, summon preview, the battle.
- Not tried: a phone screen, and a raid or duel with two real players (both only simulated).
