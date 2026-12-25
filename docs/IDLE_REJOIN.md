# Idle rejoin

Roblox disconnects a player after 20 minutes without input, and a game can't turn that off. The game
is made to be left running, so it teleports an idle player into the same place again shortly before,
and what was running goes on. Asked for by the owner on 2026-12-22: Infinite, Story's AUTO, AUTO RAID
and AUTO RECRUIT. Built by Claude the same day.

## What happens

| Time without input | What happens |
|---|---|
| 17 min (`READY_AFTER`) | The server looks for a good moment: between two waves, a fight that ended, between two recruits |
| 18.5 min (`FORCE_AFTER`) | An Infinite wave, a story stage or a solo raid is cut short for it |
| 20 min | Roblox's own kick, if every try failed or the fight couldn't be cut short |

Any input before the rejoin calls it off. A failed teleport is tried again (`RETRY_AFTER`). A line above
the hero cards says IDLE: REJOINING SOON until then, and REJOINED: YOU WERE IDLE for a few seconds after
(`BattleHud.idleNotice`).

| What was running | After the rejoin |
|---|---|
| Infinite | Its next wave, from the save. A wave cut short starts over |
| Story, AUTO NEXT or REPEAT | The next stage, or the same one. Infinite after a loss, with a full gear bag or at the end of the route, where AUTO stops anyway |
| AUTO RAID, solo | The same raid with the same team. Infinite after a loss or with a full gear bag |
| AUTO RECRUIT, gem tiers | The recruit menu opens and the same recruit repeats, if it can be paid for. On LIMITED it stops if another event's banner has taken over |
| AUTO RECRUIT, INFINITY tier | Stops: it spends Infinity Gems, so only the player starts it again |
| Boss Rush, Origin Boss, World Boss | Never cut short. The rejoin waits for the end, then Infinite. World Boss's AUTO doesn't carry over |
| Raid parties, challenges, trades, a paused battle | Left alone, so Roblox's kick comes as before |

Admin mode's throwaway save ends with the visit, so nothing started on it carries over.

## How it works

- `Features/Idle/IdleConfig`: the times. `IdleClock`: idle seconds from `Player.Idled`, whose docs
  say two different things about where its time starts.
- `Client/Idle/IdleWatch`: only the client gets `Player.Idled` and knows Story's AUTO and AUTO RECRUIT.
  It tells the server over the `Idle` remote, and holds AUTO RECRUIT between two recruits meanwhile.
- `Server/Idle/AutoRejoin`: picks the moment (`BattleService.idleState`) and calls `TeleportAsync` on
  this same place. A client can't claim to have been idle for longer than it has been in the server.
- `Server/Idle/ResumeData`: what to go on with (`BattleService.resumePoint`), sent as teleport data. It
  only counts from this game and for 5 minutes, and starting the fight or the recruit checks it like
  any other request.

## Testing

- `tools/tests/IdleRejoin_Test.luau`: the rules.
- In a Studio playtest, set the `TestIdle` attribute on the player (client side) to 1021 for a rejoin at
  the next good moment, or 1111 for one at once. Studio opens the new server by itself, but with a new
  throwaway save, so waves, stages, gems and AUTO RAID's switch start over there.
- Checked in Studio on 2026-12-22: the rejoin itself, Story on REPEAT, a raid cut short, the recruit hold
  and its release, a Boss Rush run left alone until it ended, both lines in Infinite, bad requests on
  the remote, and Story on REPEAT with the save loading 9 seconds late, as a real one can. AUTO RECRUIT in two halves, as the new throwaway save has no gems: the recruit arrives on
  the new server, and that message starts recruiting on a save with gems.
- **Not checked yet:** that the rejoin really starts Roblox's 20 minutes over. Only the live game can
  show that: leave a player alone for at least 40 minutes. AUTO RAID and AUTO RECRUIT going on with a
  real save can be seen there too.
