# The creator campaign on Discord

The owner's request (2027-01-02): a campaign for our Discord members, "post a video, gain views - payment". The same day: "can we
not give them in game stuff instead?" So members make videos, all the views count together, and each goal unlocks a code that
everyone can use. Every number, name and date here is Claude's proposal until the owner says yes.

## The deal

| All views together | The code gives everyone |
|---|---|
| 50,000 | 20 Medium Scrolls (20,000 hero XP) |
| 150,000 | 50 Medium Scrolls (50,000 hero XP) |
| 300,000 | 100 Medium Scrolls (100,000 hero XP: a new hero from level 1 to 45) |

| The creator gets, on Discord | For |
|---|---|
| The CREATOR role | One approved video |
| The TOP CREATOR role | 10,000 views on one video |
| Their video pinned, and their name in the next update log | The most viewed video |

Videos sent in 4 to 17 January 2027; the last count is on 24 January 2027; each code works for 14 days.

## Why a code for everyone, and not items for each creator

Read on 2027-01-02 in Roblox's "Promo Offers for Virtual Rewards" (en.help.roblox.com/hc/en-us/articles/10549651908244). A
developer may give in-game rewards for something outside Roblox without a contract only if:

- the reward only works in our own game;
- it has no value in Robux: not something sold for Robux, nor a currency that can be got with Robux;
- how to redeem it is public, and there are no codes made for one person;
- nobody has to trade or do anything in return to redeem it;
- all of that is said wherever the offer is promoted.

Sending a creator items with the admin panel's GIVE because they got views is a trade, and not public. A code that everyone can
use fits. That's Claude's reading of the page, not an answer from Roblox.

**Why Medium Scrolls:** nothing sold for Robux gives them. Gems, ore and emblem tokens are in the R$ bundles, Large Scrolls and
mythic tokens in the HERO PASS, and eggs in the Doom Token shop, whose tokens are sold. Heroes, skins and passes are sold or can be
traded for what is.

**Not inside the game:** the campaign stays on Discord. The codes themselves are normal ones on the CODES page.

**Other ways to pay, not chosen:** Robux from the group is out (Roblox's Community Standards: group payouts are only for
developing content). Money is possible: $1 per 1,000 views is what most Roblox campaigns on Content Rewards pay
(contentrewards.com/articles/how-to-promote-a-roblox-game).

## Post 1: the announcement

```
CREATOR CAMPAIGN: MAKE VIDEOS, UNLOCK REWARDS FOR EVERYONE

Make a video about Superhero Pixel Legends. All our views count together, and every goal unlocks a free code for every player.

THE GOALS
50,000 views: 20 Medium Scrolls
150,000 views: 50 Medium Scrolls
300,000 views: 100 Medium Scrolls, enough to take a new hero from level 1 to 45

FOR CREATORS
One approved video: the CREATOR role
10,000 views on one video: the TOP CREATOR role
The most viewed video: pinned here, with your name in the next update log

HOW TO JOIN
1. Post a new, public video on TikTok, YouTube or Instagram Reels between 4 and 17 January
2. Say the game's name, Superhero Pixel Legends, in the video and in the title or caption
3. Write "Made for the game's creator campaign" in the video and the caption
4. Send the link in the submissions channel

Last day to send a video: 17 January. Last count: 24 January.

RULES
Your own gameplay and your own edit, no reuploads
At least 15 seconds, and mostly about our game
No bought views, bots or view trading: those videos don't count
No exploits, no "free Robux" claims, nothing that breaks the rules of Roblox or the app

ABOUT THE CODES
Free for every player, whether you made a video or not. Nothing to buy. They only work in Superhero Pixel Legends, have no Robux value and last 14 days. Enter them in MORE > CODES.
```

## Post 2: pinned in the submissions channel

```
SEND YOUR VIDEO

Copy this, fill it in, one message per video:

Video link:
App (TikTok, YouTube or Instagram):
Date posted:
Does it say it was made for the creator campaign? (yes/no)

A mod marks it APPROVED or tells you what to fix. Don't post private info here.
```

## Post 3: ideas for videos, a day later

```
NEED AN IDEA?

Your luckiest recruit, with your real reaction
Your favorite ultimate, or your top 5
A new account: how far can you get in one hour?
One hero class only: can it beat a boss?
Your best team, and why it works

Show the best moment in the first 2 seconds.
```

## Post 4: when a goal is reached

```
GOAL REACHED: [VIEWS] VIEWS

Thank you to everyone who made a video!

NEW CODE
[CODE]: [COUNT] Medium Scrolls. Enter it in MORE > CODES before [DATE].
Free for every player. It only works in Superhero Pixel Legends and has no Robux value.

Next goal: [NEXT] views
```

## Running it

1. Make two channels, one for announcements and one for submissions, and the two roles.
2. Keep a list: Discord name, link, date sent, approved or not, views.
3. Within a day of each video: check that it's public, names the game and says it's for the campaign.
4. Post the total every 2 or 3 days. Leave out videos with odd views: all in one hour, or nearly no likes and comments.
5. When a goal is reached: add its line to `Server/Rewards/RewardCodes.luau` (`reward = { medium = 20 }`, with `expires` 14 days
   on), publish, try the code, then send post 4. Don't add a code before its goal: the CODES page lists it at once.

**Did it work?** Compare new players per day on the Creator Dashboard for 4 to 24 January with the two weeks before.

## Status

| What | State |
|---|---|
| The plan and the posts | Changed from money to in-game rewards 2027-01-02. The owner hasn't said yes to the numbers, and nothing is posted |
| The codes | Not in the game yet: each is added when its goal is reached |
