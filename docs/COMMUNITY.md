# The community window and its secret code

The owner's request (2026-12-27): players who already got the event's cutscene get one popup on rejoining, about
joining our Discord, saying it has a unique code that's only revealed there. The code: NEWDISCORD, 150,000 gems.

## What a game may say (read 2026-12-27; check again before changing the words)

- **No invites or handles inside a game, for anyone.** Roblox's announcement of 2025-11-18 ended it from early 2026
  ("Age Checks to Access Chat, Studio Team Create, and Links on Roblox", DevForum 4079702). Its example of what's not
  allowed: "Join our Discord discord.gg/invitecode". `PolicyService`'s `AllowedExternalLinkReferences`, the old way
  to do it, now always comes back empty.
- **Allowed, in Roblox's own words there:** "Join us in our Community Server. Links on our game's page".
- Whether a game may name Discord without a link isn't said, so the window doesn't. Neither is a code for joining.
- The link itself is in the game page's Social Links ("OFFICIAL DISCORD"). Roblox only shows those to age-checked
  players (the announcement says 13+, the Community Standards 16+), so some players won't find it.

## How it works

- **Who and when:** a player whose save had seen the Emperor film (`doom.introSeen`) when this visit started, so never
  on the visit that plays it. Once (`rewards.communityShown`, saved as the window opens). Not after an idle rejoin,
  during the first mission, or if they've used the code; the first two get it on a later visit.
- It waits until nothing covers the battle: the loading screen, the offline gems, a menu. Only X, GOT IT! and ENTER CODE
  (MORE > CODES) close it, as it never comes back.
- **The code** is the one marked `community` in `Server/Rewards/RewardCodes`. It isn't sent to the CODES page's
  buttons; the client only hears what it pays. With no such code, or an expired one, the window isn't shown.
- **Files:** `Client/More/CommunityInvite.luau`, `RewardsProgress.view` and `.communityShown`,
  `tools/ui/make_community_icon.py`, `tools/tests/Community_Test.luau`.
- **In Studio** it shows on every start, after the film (`PlayerDataConfig.STUDIO_PREVIEW_COMMUNITY`).

## Status

Built 2026-12-27 and tested in Studio the same day: the window after the film, its buttons, waiting for the offline
gems, who gets it, once per save, the code paying once and staying off the CODES page. Not tested: a real rejoin on a
live server.
