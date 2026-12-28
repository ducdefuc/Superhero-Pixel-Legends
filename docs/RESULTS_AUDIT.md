# Victory and defeat screens

**Superhero Pixel Legends · Studio review · 16 December 2026 · `e9ee845`**

The first changes I would ship are a reliable **Stop** for Story, clearer decisions around **Cash Out**, and an accurate account of **what you earned**. I would keep Infinite moving, offer direct retries for free attempts, and leave post-defeat revives out of all six modes. A revive would change the stakes most in the modes where a loss currently has a clear consequence.

## What players should be able to do

These are proposed controls. The sections below distinguish existing behavior from changes. **Infinite** means return to the ongoing Infinite run. **Setup** means stay in the current mode with the same boss, difficulty and squad selected.

| Mode and outcome | Primary action | Other useful actions | Automatic behavior |
| --- | --- | --- | --- |
| Story win | Next Stage when unlocked | Replay, Map, Infinite | Off / Next / Repeat. Stop Next at the end of the route. |
| Story loss | Retry | Edit Team, Map, Infinite | Stop and show the result. Offer an optional return to Infinite for idle play. |
| Infinite wave or boss win | Continue in place | Expand rewards or stats | Keep advancing without a modal. |
| Infinite loss | Restart from wave 1 | Review Run, Edit Team | Keep restarting without a prompt. |
| Origin win | Next available boss setup | Boss List, Infinite | No same-boss repeat after a paid win. |
| Origin loss | Retry same squad | Edit Squad, Infinite | Manual retry. |
| Celestial bosses 1–9 | Continue to next boss | Cash Out, abandon with warning | Continue after the existing break. Never automatically cash out. |
| Celestial defeat | Retry from Boss 1 | Edit Team, Leave | Wait for a decision. Fresh drops on retry. |
| Celestial clear or cash-out | Rush Summary | Craft if eligible, Infinite | Done for the day. |
| Solo raid win | Play Again | Setup, inspect unlock, Infinite | Same raid after 3s when enabled. |
| Solo raid loss | Retry | Edit Squad, Infinite | Stop the current repeat. |
| Party raid win or loss | Leader returns to lobby or requests rematch | Members ready up or leave | Leader's repeat only after wins, with 5s to opt out. |
| World Boss wipe or time limit | Fight Again while live | View Event, Infinite | Repeat while this boss remains available. |
| World Boss defeated or escaped | View Event / View Bags once paid | Infinite | Stop. Never carry repeat to the next boss. |

## Fixes to ship first

1. **Correct misleading results.** Infinite promises a checkpoint it does not grant. Story makes the first-clear bonus look like an extra payment. Origin offers a repeat setting that cannot trigger under its current cap.
2. **Prevent unwanted actions.** Stop Story from farming the last stage on Auto Next. Protect the decision that spends today's Celestial run. Make leaving a raid party explicit.
3. **Make the results readable.** Separate unlocks from countdowns, make the longest raid tips fit, and show World Boss progress and final payment on the result.
4. **Then shorten the way back into combat.** Add a real Origin retry, direct team editing, and optional party rematch requests. These require more validation than wording and layout fixes.

![Studio comparison of Story rewards, overlapping raid notices and two cropped defeat tips](results-audit/examples.jpg)

*Top left shows the first-clear reward. Top right shows the countdown printed over two unlocks. The bottom row shows where the tips for Dr Demise and Deceptive God cut off on a compact canvas.*

## Story

**Keep** the existing win screen with stars, objective checks, rewards, Map, Replay and conditional Next Stage. Keep Retry on defeat. Enemies can drop permanent gear during the fight. A lost stage can still show kept gear or sale proceeds.

**Change the reward breakdown.** I ran the server's Normal 1-1 first clear against empty test progress. The balance rose by **65 gems**, including 50 for first clear. The menu shows `+65` and `+50 1ST`. Use a single **65 gems total · includes 50 first clear** line, or two chips of 15 and 50. Keep sold gear separate. The issue is in presentation. The save received the correct amount.

**Make Auto Next predictable.** I observed the three-second timer send 1-1-1 to 1-1-2, then tested 1-9-7 with no following stage. Next invoked the same 1-9-7 fight again. Both Next and Repeat invoked the Infinite exit after a loss. The repeat hint leaves that exit unexplained.

- Add an Off / Next / Repeat switch on the result with a visible **Stop** next to the countdown. Stop cancels the queued action and leaves the result open. A manual selection takes precedence.
- Wait for fresh unlock information. If the next stage is locked, missing or unavailable, stop and show Map. Offer **View Hard** or **View Nightmare** only after the act-wide requirement is met. Never change difficulty automatically.
- On defeat show **Retry**, **Edit Team** and Map. A test loss at 36s displayed a red X against a 45s target. Use **Time star requires a win** or mute the row. The time target awards a star and does not end the fight.
- Let players inspect the gear row, including the overflow beyond eight icons. Distinguish auto-sold from bag-full sales. Pause unattended farming on a full bag and offer **Manage Bag**.

Evidence from [StoryMenu 2706–2826](../src/StarterPlayer/StarterPlayerScripts/Client/Story/StoryMenu.luau#L2706-L2826), [StoryMenu 2864–2892](../src/StarterPlayer/StarterPlayerScripts/Client/Story/StoryMenu.luau#L2864-L2892), [StoryProgress 127–164](../src/ServerScriptService/Server/Story/StoryProgress.luau#L127-L164) and [StoryRules 116–151](../src/ReplicatedStorage/Features/Story/StoryRules.luau#L116-L151).

## Infinite

The current banner is the right amount of interruption. A wave clears, the next starts, and a defeat restarts the run. A separate Next, Replay, Leave or Auto Next button at every wave would slow down the main idle loop.

**Fix the checkpoint message.** In Studio, clearing boss wave 50 displayed **CHECKPOINT: WAVE 51**. The running game had checkpoints disabled. The restart function returned 1 for a loss on 54, and the defeat banner showed **BACK TO WAVE 1**. Switching modes can preserve the next wave. Losing resets it.

Show **Next wave 51** unless checkpoints are enabled. On a wipe, add the wave reached and personal best to a nonblocking **Run Summary**. Keep the last summary accessible from Stats with boss kills, earned resources and an Edit Team shortcut. Current Stats reset each wave, so capture the run totals before restarting. Avoid a continue that preserves the lost wave.

Evidence from [BattleView 3273–3279](../src/StarterPlayer/StarterPlayerScripts/Client/Battle/BattleView.luau#L3273-L3279), [BattleConfig 52–59](../src/ReplicatedStorage/Features/Battle/BattleConfig.luau#L52-L59), [Waves 40–44](../src/ReplicatedStorage/Features/Battle/Waves.luau#L40-L44), [Progress 510–514](../src/ServerScriptService/Server/PlayerData/Progress.luau#L510-L514), [Progress 563–567](../src/ServerScriptService/Server/PlayerData/Progress.luau#L563-L567) and [BattleStats 2–12](../src/StarterPlayer/StarterPlayerScripts/Client/Battle/BattleStats.luau#L2-L12).

![Celestial defeat and cash-out, Origin defeat and a live World Boss defeat in Studio](results-audit/loops.jpg)

*The Celestial gear icon appears after both endings. Neither grants the item. On the lower row, Origin Retry opens setup while World Boss Fight Again starts another attempt.*

## Origin Fight

**Victory.** The panel already shows tier, fight time, first win, unlock, rewards, drop grade and the hourly reminder. One paid win uses that boss's allowance across every tier. In a server test, a loss left one win, a victory left zero, and Hard was unavailable until the following hour. The in-fight Auto switch requires a win with wins remaining to repeat. That path cannot follow a normal paid win.

- Remove same-boss Auto. Replace it with **Next Available Boss** on victory, opening that boss's setup with its own eligible origin squad. When none remain, show **Boss List** and the time until reset. Do not silently fight a different boss.
- On the first Easy win say **Hard unlocked · playable next hour**. Calculate reset from server time, including a fight crossing the hour. A refused or already-paid win should give a reason and a route back.
- Keep the item name and grade visible after selling. The sale value currently replaces the name. Use a second line for **Auto-sold** or **Bag full · sold**. Say **No gear this win** when the roll misses.

**Defeat.** I clicked Retry and got the boss setup with a separate Fight button. Keep this useful path as **Edit Squad**. Give **Retry** its own direct action using the last boss, tier and squad, revalidated by the server. Keep the boss-specific counter tip. Free attempts make a revive redundant.

Evidence from [OriginBossMenu 3475–3491](../src/StarterPlayer/StarterPlayerScripts/Client/OriginBoss/OriginBossMenu.luau#L3475-L3491), [OriginBossMenu 3664–3735](../src/StarterPlayer/StarterPlayerScripts/Client/OriginBoss/OriginBossMenu.luau#L3664-L3735), [BattleView 5815–5825](../src/StarterPlayer/StarterPlayerScripts/Client/Battle/BattleView.luau#L5815-L5825), [OriginBossConfig 5](../src/ReplicatedStorage/Features/OriginBoss/OriginBossConfig.luau#L5), [OriginBossRules 110–125](../src/ReplicatedStorage/Features/OriginBoss/OriginBossRules.luau#L110-L125) and [OriginBossProgress 60–104](../src/ServerScriptService/Server/OriginBoss/OriginBossProgress.luau#L60-L104).

## Celestial Rush

**Between bosses.** The ten-second break already advances automatically. The HUD shows the currency pile and warns that Cash Out ends today's run without gear. One click invoked the bank callback. Leaving mid-run takes a second tap, but the generic **Tap Again** does not say what is lost.

- Put **Continue** beside **Cash Out** to skip the wait voluntarily. Keep the timer and make the upcoming boss visible. A skip needs server support. Give pending gear a persistent tray with names and grades.
- Before spending the day, show the actual amounts and item names. For the tested three-boss pile, use **Keep 780 gems, 36 ore and 3 emblem tokens? You give up Meridian Rift Lance and finish today's run.** Offer **Cash Out** and **Keep Fighting**. Hold the break on the server while the decision is open, or expire the prompt when the break ends and reject a late confirmation. Never bank the next boss by mistake.
- Mid-run **Abandon** should state that the pile and pending gear are lost and the daily attempt stays available. The header in [BattleService 25–32](../src/ServerScriptService/Server/Battle/BattleService.luau#L25-L32) still describes a bank on leave. The active leave path abandons the unpaid attempt.

**Defeat.** Keep free Retry from boss 1. I clicked Leave with a drop, saw a generic warning and item icon, cancelled, then verified Retry invoked a fresh start. Settlement already excludes the item. Rename **Unclaimed Gear** to **Lost This Attempt** so it cannot be confused with a claimable reward. Use the actual display name in the warning.

> You dropped Meridian Rift Lance. This attempt ended without a clear, so the item was lost. Leave Celestial Rush? You can still retry today.

Use **Stay** and **Leave** for that prompt. Include all names or the first plus a count with an expandable list. Apply it to Leave, X and outside taps. Retry must clear all drops. Avoid automatic retries and revives that would obscure the end of the attempt.

**Cash-out and full clear.** Both spend the day until 00:00 UTC. Show time remaining. Cash-out lists kept currencies and explicitly forfeited gear. A full clear shows kept gear with grade, sale details, bonus and seed progress toward crafting. Offer **Craft** when eligible. Keep **View Rush**, and ensure closing that view after settlement returns to Infinite. The current Rush close callback only changes the selected tab, so test this path for a stranded battle.

Evidence from [BattleHud 566–591](../src/StarterPlayer/StarterPlayerScripts/Client/Battle/BattleHud.luau#L566-L591), [BattleView 1436–1465](../src/StarterPlayer/StarterPlayerScripts/Client/Battle/BattleView.luau#L1436-L1465), [BossRushMenu 2580–2642](../src/StarterPlayer/StarterPlayerScripts/Client/BossRush/BossRushMenu.luau#L2580-L2642), [BossRushMenu 2868–2910](../src/StarterPlayer/StarterPlayerScripts/Client/BossRush/BossRushMenu.luau#L2868-L2910), [BattleService 467–488](../src/ServerScriptService/Server/Battle/BattleService.luau#L467-L488), [BattleSim 6128–6135](../src/ServerScriptService/Server/Battle/BattleSim.luau#L6128-L6135) and [BossRushProgress 40–97](../src/ServerScriptService/Server/BossRush/BossRushProgress.luau#L40-L97).

## Raid Battle

**Keep the loot treatment.** The raid result is the clearest example for the rest of the game. It distinguishes a miss, an item in the bag, an auto-sale, a full-bag sale and a held roll. Show **Manage Bag** for held gear and explain that freeing space allows delivery. Each party member sees their own rewards. Held rolls retain their grade when [the bag has room](../src/ServerScriptService/Server/Gear/Armory.luau#L65-L76).

**Fix two visible layout defects.** The green unlock bar occupies 69.8–78.6% of the content height. The countdown or notice uses 73.0–79.8% in the same column. A first win with repeat on draws both over each other. Put the countdown inside **Stop Repeat (3s)** and reserve a separate row for unlocks and stop reasons. Test full-bag stops on an unlock too.

| Boss defeat tip | 390 px high play area | 712 px high play area |
| --- | --- | --- |
| Deceptive God | Clipped | Fits |
| Mad Robot | Fits | Fits |
| Gauntlet Titan | Fits | Fits |
| Dr Demise | Clipped | Fits |

All four tips use fixed 16 px text. Lead with a short instruction such as **Hit both fakes with one area ultimate**. Put the full explanation behind **Boss Intel**. Test the final line, including on a phone.

### Solo

- Keep **Play Again** on wins and **Retry** on losses. Rename **Raids** to **Setup** because it returns to the selected boss. Replace the lifetime wins chip on defeat with remaining boss HP at defeat once the server supplies it. Put Edit Squad beside Retry.
- Repeat the same boss and difficulty after a win. On a first unlock offer **View Hard** or **View Next Boss**, with setup before starting. Never automatically move to a harder farm.
- The saved Auto switch and an active countdown are different states. Enabling Auto after a result only saves the preference. Show **Repeat after next win** when idle or offer **Start Repeat** to enter a fight explicitly. Distinguish a stopped run from the saved preference on defeat and bag-full results.

### Party

- The leader gets **Back to Lobby** and the repeat control. A member sees **Waiting for the leader**, even while the next raid is counting down. Replace that line during a countdown with the boss, difficulty and time to start. Show the same stop reason to everyone.
- Preserve the leader-only switch. The combat mode bar offers Auto Raid to guests even though the server restricts it. Show read-only party repeat status there. Personal combat Auto remains independent.
- A guest's back arrow currently sends Leave. X and outside taps also use the leave path. Require an explicit **Leave Party** decision. A departure can interrupt the whole group's repeat.
- For a manual rematch, offer **Request Rematch** to the leader and **Ready / Leave** to guests. Keep the current lobby route for roster changes. Revalidate members, readiness, equipment and bag capacity. A loss, departure or full bag must stop the current automatic sequence. Avoid paid revives or unilateral restarts in a shared fight.

Evidence from [RaidsMenu 1305–1363](../src/StarterPlayer/StarterPlayerScripts/Client/Raids/RaidsMenu.luau#L1305-L1363), [RaidsMenu 1466–1559](../src/StarterPlayer/StarterPlayerScripts/Client/Raids/RaidsMenu.luau#L1466-L1559), [RaidsMenu 2364–2414](../src/StarterPlayer/StarterPlayerScripts/Client/Raids/RaidsMenu.luau#L2364-L2414), [BattleService 797–872](../src/ServerScriptService/Server/Battle/BattleService.luau#L797-L872), [RaidParty 198–233](../src/ServerScriptService/Server/Raids/RaidParty.luau#L198-L233), [RaidParty 314–349](../src/ServerScriptService/Server/Raids/RaidParty.luau#L314-L349), [RaidParty 551–569](../src/ServerScriptService/Server/Raids/RaidParty.luau#L551-L569), [RaidsProgress 139–153](../src/ServerScriptService/Server/Raids/RaidsProgress.luau#L139-L153) and the [raid rules](RAIDS.md#auto-raid-decided-3).

## World Boss

**Keep the four distinct outcomes.** A team wipe and the 180-second cap both allow another attempt when the event is live. A global kill or escape closes it. Studio showed Fight Again and Auto Fight while live, then disabled controls labelled Defeated or Escaped when closed. The player's credited damage still counts after a personal loss.

**Restore the event context.** The current result shows only damage this fight. The [World Boss plan](WORLD_BOSS.md#L268) also calls for total damage, rank and bags. The server already supplies fight damage, event total and damage-based bag count, and the watched event supplies personal damage, rank and any confirmed payout.

- Show **This fight**, **Event total**, **Current rank** and **Projected bags**. Show distance to the next damage threshold. For example, 20M total is two damage bags with 5M to the next one. Show potential rank extras separately. If the player falls outside the displayed ranks, avoid inventing an exact rank.
- Keep the two-second repeat only for the same live event. Offer **Stop**, **Fight Again** and **View Event**. On a closed event replace the two disabled controls with **View Event**, a next-spawn timer and **Infinite**.
- A global kill or escape can precede final settlement. Show **Final ranks pending** until the matching payment arrives. The separate payout toast disappears after 3.4s and the result's payment callback currently does nothing. Update the open receipt with the paid count, including zero, and offer **View Bags** when available. Gear belongs on the bag-opening reveal.
- Keep old results tied to their event window. Never carry a countdown or payment into a new boss. A revive would complicate contribution accounting when another attempt is already free.

Evidence from [WorldBossMenu 696–708](../src/StarterPlayer/StarterPlayerScripts/Client/WorldBoss/WorldBossMenu.luau#L696-L708), [WorldBossMenu 955–1028](../src/StarterPlayer/StarterPlayerScripts/Client/WorldBoss/WorldBossMenu.luau#L955-L1028), [WorldBossMenu 1199–1267](../src/StarterPlayer/StarterPlayerScripts/Client/WorldBoss/WorldBossMenu.luau#L1199-L1267), [BattleService 365–389](../src/ServerScriptService/Server/Battle/BattleService.luau#L365-L389), [WorldBossConfig 62–72](../src/ReplicatedStorage/Features/WorldBoss/WorldBossConfig.luau#L62-L72), [WorldBossProgress 88–100](../src/ServerScriptService/Server/WorldBoss/WorldBossProgress.luau#L88-L100) and [LootReveal 140–174](../src/StarterPlayer/StarterPlayerScripts/Client/WorldBoss/LootReveal.luau#L140-L174).

## Results behind menus

Built 2026-12-28 (owner: "when auto-replaying a stage, having the results screen pop up and obstruct the screen every
time gets annoying when I'm looking through other menus at the same time"). Same rule in Story, the raids and World Boss:

- **AUTO on and a menu open:** the result stays off the screen and the next fight starts behind the menu, on the same
  countdown as before. The menu stays open on its page. "A menu" is what `RevivePrompt.covered` counts, as for REVIVE.
- **AUTO stopped** (a loss, a full bag, the end of the route, or switched off): the last result shows once the menus are
  closed. It also shows then if the next fight is late.
- **No menu open, or AUTO off:** the result shows at once, as before. A raid's dropped hero always shows.
- Where: `StoryMenu.showResult` (`hold`) and `releaseResult`; `waits` and `release` in `RaidsMenu` and `WorldBossMenu`;
  the loop in `BattleView` that lets a waiting result go.
- **Checked:** `tools/verify_results.luau` covers all three modes. In Studio on 2026-12-28: Story with HEROES, the map
  and the raids window open, a solo AUTO RAID with the SHOP and the event's window open, World Boss with the BAG open,
  and a lost stage behind HEROES. Not tested with players: a party's AUTO RAID.
- **With the arena,** the same day: two stages behind HEROES, the result once it closed, and a fight in the arena started
  with AUTO: REPEAT on. The fight ran to its own result, and no stage's result showed over it.

## Shared rules and release checks

Give the main action a consistent position. Name the exit destination. Reserve red for losing something or leaving a group. Keep combat Auto separate from repeating fights. An optional **Details** view can hold item grades, sale reasons and combat stats. Cancel a solo countdown when players open details. A party member opening details must still see the shared timer.

| Check before shipping | Expected result |
| --- | --- |
| Story initial clear, replay, loss with loot, final stage and slow progress update | Gems reconcile with the balance. Losing retains earned drops. Next never silently repeats. |
| Infinite boss win, switch modes, then wipe | Returning resumes the saved wave. Defeat resets to 1. Messages agree with both. |
| Origin loss, victory and hour rollover | Direct retry validates the same squad. Only eligible bosses are offered. |
| Rush leave, late cash-out tap, loss with two drops, retry, clear and UTC reset | No stale cash-out. No item survives a failed attempt. Only cash-out or clear spends the day. |
| Raid first unlock with repeat, long tips, full bag, host change and guest departure | Text stays readable. One payment per player. No repeat after a stop. |
| World Boss wipe, cap, defeat, escape, delayed payment and rollover | Damage persists. Correct event gets the final receipt. No new boss starts automatically. |
| Rapid double tap, manual action at zero, refused request, new battle while result opens | One action takes effect. Stale timers expire. A refusal restores controls with a reason. |

## How this was checked

I used one local Studio client connected to Rojo 34874 with a throwaway save. I checked the six modes in [PlayMenu 690–764](../src/StarterPlayer/StarterPlayerScripts/Client/Play/PlayMenu.luau#L690-L764) using their actual menus, HUD and controlled result data. I inspected the rendered text, tested selected buttons and timers with captured callbacks, and checked the server rules. I ran Story, Origin and Celestial settlement functions against temporary tables. The two screenshots group independent test panels together for comparison. Their sample drops do not represent measured drop rates.

The desktop viewport was 1914 × 712. I also used 16:9 result canvases 350 and 390 pixels high inside Studio. The tip table uses Roblox's text-fit check. Physical touch input, multi-client party timing, live cross-server settlement and a complete playthrough of every boss remain unverified. These are review findings and proposed changes. Gameplay and saves were left unchanged.
