--!strict
-- Types shared by the server's battle and the client's battle screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local StatusEffects = require(script.Parent.StatusEffects)

export type Side = "Hero" | "Enemy"

export type FighterStats = {
	maxHp: number,
	attack: number,
	-- Seconds between attacks.
	attackInterval: number,
	-- In arena units. Up to BattleConfig.MELEE_RANGE is melee: the fighter dashes until its target is
	-- this close. Above it is ranged: the fighter shoots from its place at any distance.
	range: number,
	-- Walking speed in arena units per second. Not used in battle since 2026-12-11: enemies run in
	-- in BattleConfig.ENEMY_ENTER_TIME and dashes go at BattleConfig.DASH_SPEED.
	moveSpeed: number,
	-- Chance of a critical hit, 0 to 1.
	critChance: number,
}

-- What the client needs to draw one fighter.
export type FighterInfo = {
	ownerId: number?, -- Party raids only, also on the corresponding TeamMember.
	ownerGrade: number?,
	ownerEmblem: string?,
	ownerName: string?, -- Kept on the card if the player leaves mid-fight.
	id: number,
	side: Side,
	defId: string,
	-- Team slot for heroes, arrival order for enemies. The client uses it to pick a row.
	slot: number,
	x: number,
	hp: number,
	maxHp: number,
	ranged: boolean,
	-- Heroes' ultimate energy including any reserve above ENERGY_MAX. Always 0 for enemies.
	energy: number,
	-- Heroes only: the hero's level.
	level: number?,
	-- Heroes only: whether it ascended (its ascended name shows, HeroStats.displayName).
	ascended: boolean?,
	-- Heroes only: the skin it wears (Skins/SkinDefinitions), for its art and colors.
	skin: string?,
	-- The status effects it has (StatusEffects), if any.
	statuses: { StatusEffects.Effect }?,
	-- Heroes only: its worn pieces' abilities (GearDefinitions.Ability), weapon first, if any.
	abilities: { AbilityView }?,
	-- Infinity marks heroes independently of Infinity Edge marks on enemies.
	constellationStars: number?,
	-- World Boss gear visuals when joining an active battle.
	gearStars: number?,
	titanScale: number?,
}

-- One of a hero's abilities, for its square above the hero's card: the piece's slot and id, its
-- cooldown, and the seconds left until it's ready.
export type AbilityView = {
	slot: GearTypes.Slot,
	gearId: string,
	cooldown: number,
	timer: number,
}

-- A gear piece a hero wears into battle, for its passive: which piece (GearDefinitions) and its
-- quality (its grade).
export type WornPiece = {
	gearId: string,
	quality: number,
}

-- One hero in the team a battle is fought with, front slot first, with what its gear adds up to
-- and emblem (EmblemStats.heroBonus; none if left out), and the pieces it wears, weapon first (for
-- their passives; none if left out).
export type TeamMember = {
	ownerEmblem: string?,
	ownerId: number?,
	id: string,
	-- Its place in the line (BattleConfig.HERO_HOME_X, TeamSlots): 1 is the front.
	slot: number,
	level: number,
	grade: number,
	-- Ascended (docs/ASCENSION.md): x1.10 stats, its ascended passive and ultimate.
	ascended: boolean?,
	-- The skin it wears. Its stats are in `gear` already (GearTypes.Bonus.skin).
	skin: string?,
	gear: GearTypes.Bonus?,
	pieces: { WornPiece }?,
	-- The TEST LAB's allies (ALLIES on): they just stand in their places, with no attacks, ultimates,
	-- passive or gear abilities, so the tested hero is the one to watch (owner, 2026-12-15).
	idle: boolean?,
}

-- One of the arena's weekly rules (Features/Arena/ArenaWeeks): what changes for some heroes on both teams.
export type WeekRule = {
	id: string,
	name: string,
	text: string,
	-- Who gets it: heroes of this origin, heroes in a team-up, or every hero on a team with this class.
	origin: Origins.Origin?,
	teamUps: boolean?,
	teamWith: string?,
	-- What they get, each a share: energy charged, damage dealt, ultimate damage, max HP, healing and Shields
	-- received, chance to crit, lifesteal, and a Shield to start with (of max HP).
	energy: number?,
	damage: number?,
	special: number?,
	maxHp: number?,
	healing: number?,
	critChance: number?,
	lifesteal: number?,
	shield: number?,
}

-- The equipped pet a battle is fought with: which pet (PetDefinitions), its quality (0 to 1)
-- and its star level (0 to PetConfig.MAX_STARS).
export type BattlePet = {
	petId: string,
	quality: number,
	stars: number?,
}

-- The pet in a Snapshot: its skill's cooldown and the seconds left until it's ready.
export type PetView = {
	petId: string,
	quality: number,
	stars: number?,
	cooldown: number,
	timer: number,
}

-- A pet's team effects that last a while, each on its own timer, apart from the heroes' ultimates.
export type PetEffect = "DamageTaken" | "Dodge" | "Haste"

-- A story stage a battle is fought on (BattleService builds it from StoryDefinitions): its key and
-- difficulty, the enemies of each round (front first), and how many times their base HP and attack
-- they have at the stage's level (StoryRules.statScale).
-- A Boss Rush run (BossRushRules.plan) is one too, with `rush` set: a round per boss, each with its
-- own scales (`roundScales`, by round), and its rules (BossRushConfig): Celestial mode, Fury, the
-- survivors' heal between bosses and no revive.
export type StagePlan = {
	key: string,
	difficulty: string,
	rounds: { { string } },
	hpScale: number,
	attackScale: number,
	roundScales: { { hp: number, attack: number } }?,
	rush: boolean?,
	originBoss: string?,
	-- A raid (RaidsRules.plan): the raid boss's enemy id. His kit runs in BattleSim (tickRaid).
	raidBoss: string?,
	-- A World Boss fight (WorldBossRules.plan): the boss, his HP for the window and what's left of it
	-- (the shared pool), and an average team's damage a second at the team's power.
	worldBoss: string?,
	worldMaxHp: number?,
	worldHp: number?,
	teamDps: number?,
	-- The guild boss (GuildBoss.plan) is one too, with these: the level his HP is at, and what the damage to him is
	-- multiplied by. At 0 HP he comes back a level higher in the same fight.
	guildLevel: number?,
	guildTimes: number?,
}

-- The story stage in a Snapshot: which stage on which difficulty, and how many rounds it has (the
-- snapshot's wave is the round). In a Boss Rush run, `rush` is set, with the state of its rules
-- for the boss being fought (RushView).
export type OriginState = {
	twisted: boolean,
	rings: number,
	evolution: number,
	resistance: string,
	sleeping: boolean,
	fury: number,
}

-- A raid boss's state, for the screen (docs/RAIDS.md, RD4; RD9 and RD10 draw it): whether his
-- half-HP twist came, his Fury level, how many of Deceptive God's fakes stand, Mad Robot's lock (the
-- hero's fighter id, 0 for none), how much harder its climb makes his bolts now (0.1 is 10%) and
-- whether he's overheating, Gauntlet Titan's next stone (1 to 6: Power, Space, Reality, Soul, Time,
-- Mind) and the heroes his Snap turned to dust (fighter ids). Emperor God's (docs/EMPEROR_GOD.md): the
-- part he's in (1 to 3; always 1 for the others), the Tributes on his next Verdict, the seals standing,
-- whether his broken ring leaves him open, and the diamonds lit for Doom's Judgement.
export type RaidState = {
	twisted: boolean,
	fury: number,
	fakes: number,
	lock: number,
	climb: number,
	overheated: boolean,
	stone: number,
	dust: { number },
	part: number,
	tribute: number,
	seals: number,
	open: boolean,
	lit: number,
	-- The boss-fight bosses' (BossFights, StagedBosses).
	staged: StagedState?,
}

-- What the five boss-fight bosses add to their RaidState (docs/BOSS_FIGHTS.md). `count`: Dunphy's shots left
-- (0 while he reloads), the hits until Grandganto lets go, Dwelleran's pieces of soul, Hydra's heads. `up`:
-- Dunphy can duck, Grandganto's eye is open, Apilfisk's hide is shut, it's dark round Dwelleran, a head of
-- Hydra's is off. `held`: the hero a crosshair is on, one an arm holds, or one that's swallowed (fighter ids),
-- and for Dwelleran the hero each piece of soul is from, oldest first.
export type StagedState = {
	count: number,
	up: boolean,
	held: { number },
}

-- A World Boss fight's state, for the screen: his ramp (what his damage is multiplied by), whether
-- his 40 s twist came, the damage this fight dealt him, The Above All's JUDGEMENT bar (its fill, 0
-- to 1, or -1 when none is open, and its seconds left), and whether he's Humbled.
export type WorldState = {
	ramp: number,
	twisted: boolean,
	dealt: number,
	judgement: number,
	judgementLeft: number,
	humbled: boolean,
	-- The guild boss's level.
	level: number?,
}

export type StageView = {
	key: string,
	difficulty: string,
	rounds: number,
	rush: RushView?,
	originBoss: string?,
	originState: OriginState?,
	raidBoss: string?,
	raidState: RaidState?,
	worldBoss: string?,
	worldState: WorldState?,
}

-- A Boss Rush run in a Snapshot: whether the boss being fought is Celestial, its Fury level (0
-- before its Fury), and the seconds it has been fought.
export type RushView = {
	celestial: boolean,
	fury: number,
	seconds: number,
}

-- The whole battle at one moment: sent when the screen opens and after a defeat restarts the run.
-- Fallen heroes are included with hp 0, so a later revive has something to show.
export type Snapshot = {
	opening: boolean?,
	partyId: number?, -- Matches the RaidParty event with the member names.
	-- The wave, or in a story stage the round.
	wave: number,
	fighters: { FighterInfo },
	-- Whether origins count in this battle (they don't in Infinite).
	origins: boolean,
	-- The equipped pet, if there is one.
	pet: PetView?,
	-- The story stage, in story mode (nil in Infinite).
	stage: StageView?,
	-- The fight's number, for the client to say "Loaded" with (BattleService); nil in a party's raid.
	load: number?,
	-- The enemies still to come, in the order they do: the stage's later rounds, or Infinite's next wave. The client
	-- has their pictures ready by then.
	coming: { string }?,
}

-- What happened during one tick of the battle.
-- Hit: ultimate is true for hits from an ultimate (the client shows the ultimate's effect instead of
-- the normal attack). matchup says the attacker's origin beat the target's (Strong) or lost to it
-- (Weak), and is left out when neither or when origins don't count. pet is true for a hit from the
-- pet's skill; its source is 0, as the pet isn't a fighter. status is set for damage from a status
-- effect: a tick of Burn, Poison or Bleed (source is who gave it, 0 if they're gone), or what
-- Reflect sent back (source is the fighter that reflected it). There's no attack to show for those.
-- Energy: a hero's energy changed (whole numbers only).
-- UltimateStart: a hero fires its ultimate; the fight stands still while the client shows the
-- cut-in, then Ultimate comes, followed by what it does (Hit, TeamShield, Stun). A boss's special is
-- its ultimate: it has the same cut-in, and its Ultimate is followed by its Hit on each hero and its
-- Status effects. Another enemy's special has no cut-in, just its Ultimate.
-- BossCharge: the seconds left until a boss's special is ready (of its cooldown), and how fast that
-- counts down now (0 while it's stopped, less than 1 in Despair). Sent as PetTimer is, for the meter
-- on the boss's bar.
-- TeamShield: Shield Wall's art went up or came down; what it does is a Guard on each hero (a
-- Status). TeamBoost and TeamHaste are the same for Pulse Overdrive (Might) and the orders (Haste).
-- Stun: a fighter got stunned (a Stun status effect), or got free.
-- TeamDodge: Trickster's Mirage started or ended (enemy attacks may hit an illusion and miss).
-- Miss: an enemy attack hit an illusion instead of the hero, or (blind) a blinded fighter missed.
-- Status: a fighter got a status effect (StatusEffects), had it started over, or lost it. The
-- effects' rules all run in the battle; this is for the icons over the HP bar. Stun also still comes
-- as its own event, which the stun art goes by.
-- Barrier: a hero's force bubble (Force Bubbles) went up, soaked damage, or popped: amount is what
-- it can still soak (0 when it's gone), max what it started with. source is the attacker when a hit
-- made the change; blocked says the bubble soaked all of it (there's no Hit event for it then).
-- TeamChanged: the player changed the team (or levelled its heroes) and wave restarted with it; it
-- comes after the Reset and WaveStart of that restart.
-- PetSkill: the pet fired its skill (its timer starts over). PetStep: one of the skill's steps
-- lands, and what follows it (Hit, Stun, Heal, Energy, PetShield, PetEffect) is that step's work.
-- targets are the fighters it reached: the enemies it hit, or the heroes it helped. A step with a
-- delay comes in a later tick.
-- PetEffect: one of the pet's team effects started or ended (it can run at the same time as a
-- hero's ultimate's).
-- PetShield: the shield a pet gave a hero changed: it went up, soaked damage or ran out. amount is
-- what it can still soak (0 when it's gone). source and blocked are as for Barrier. A force bubble
-- soaks a hit before the pet's shield does.
-- PetTimer: the seconds left until the pet's skill is ready, and whether it's counting down (it
-- stops while no enemy is on the screen and while an ultimate plays). Sent when the whole seconds
-- change or it stops or starts, so the screen counts down in between by itself.
-- GearAbility: one of a hero's worn pieces fired its ability (GearDefinitions.Ability); what follows
-- until its AbilityEnd is its work. Each of its effects starts with an AbilityStep (the effect's
-- number in the ability), then that effect's Hit, Status, Heal and Energy events, so its scene can
-- show each part where it lands. Its timer starts over.
-- AbilityTimer: the seconds left until one of a hero's abilities is ready, and whether it's counting
-- down (it stops while no enemy is on the screen, during an ultimate's cut-in and while the hero is
-- down). Sent as PetTimer is.
-- StageOver: a story stage ended, won (its last round cleared) or lost (every hero down), after
-- `seconds` of battle (wave breaks and ultimate cut-ins don't count) with `falls` heroes fallen. In
-- a story stage, WaveStart and WaveCleared are its rounds, and the last round's clear is StageOver
-- instead; there's no Defeat. A Boss Rush run ends the same way (won: all ten bosses beaten), or
-- with `banked` when the player quit after a win (CASH OUT).
-- Move: the fighter's new place on the battle line. A dash (and the way back from one) also says
-- which opponent it's aimed at (toward) and how far along it is (closeness: 0 at the fighter's own
-- place, 1 where it strikes), so the client can move it over to the opponent's row.
export type BattleEvent =
	{ kind: "Spawn", fighter: FighterInfo }
	| { kind: "Move", id: number, x: number, toward: number?, closeness: number? }
	| {
		kind: "Hit",
		source: number,
		target: number,
		damage: number,
		crit: boolean,
		hp: number,
		ultimate: boolean,
		matchup: Origins.Matchup?,
		pet: boolean?,
		status: StatusEffects.Effect?,
		-- A hero's passive dealt it (an extra hit), not an attack: no attack to show.
		passive: boolean?,
		-- The suit a `suits` ultimate's hit drew (Gamble's cards; HeroDefinitions.UltimateSuit).
		suit: string?,
		-- Attack pass for multi-stage scenes, even when enemies fall between passes.
		pass: number?,
		-- The enemy that dealt this hit of the hero's ultimate (Ultimate.accuse).
		from: number?,
		-- This much damage is on its way and lands later (Phantom); `damage` is 0 now. `arrives`: this
		-- is such damage landing, long after its attack.
		late: number?,
		arrives: boolean?,
	}
	| { kind: "Death", id: number }
	| { kind: "Energy", id: number, energy: number }
	| { kind: "UltimateStart", id: number }
	-- The first mission: the fight holds until this hero's ultimate (TutorialConfig.PROMPT_AT).
	| { kind: "OpeningPrompt", id: number }
	-- For a Celestial, the phase at cast and the number of heroes powering its self-buff.
	| { kind: "Ultimate", id: number, hand: string?, copied: number?, celestial: { awakened: boolean, count: number }? }
	-- The target list is resolved when the delayed hit lands, even if its carrier fell.
	| { kind: "Limbo", source: number, target: number, held: boolean }
	| { kind: "LimboCut", source: number, target: number }
	-- (`decoy`: the gear piece that stands beside the hero instead.)
	| { kind: "Afterimage", id: number, active: boolean, decoy: string? }
	| { kind: "AttackCharge", id: number, remaining: number }
	-- HP a fighter spends itself. `quiet`: it doesn't flinch, as it pays with every swing (Runs Hot).
	| { kind: "HpCost", id: number, hp: number, damage: number, quiet: boolean? }
	| { kind: "ZonePulse", source: number, targets: { number }, pulse: number, ended: boolean }
	| { kind: "DelayedBlast", source: number, targets: { number } }
	| { kind: "Bounty", source: number, target: number, active: boolean, paid: { number }? }
	-- One tick of a pool ultimate (Acid Mire): the enemies it reaches this tick. `loud`: an echo of One Word, in
	-- percent of the word.
	| { kind: "PoolTick", source: number, final: boolean?, loud: number?, targets: { number } }
	-- The Wingmen's flock: one bird sets off for its enemy ("Dive"; its hit follows in a quarter
	-- second), all form up for the flight through the enemies in place ("Flight"), or they leave because
	-- their hero fell ("Leave").
	| { kind: "Wingmen", source: number, stage: string, bird: number?, targets: { number } }
	| { kind: "TeamShield", active: boolean, id: number? }
	| { kind: "TeamBoost", active: boolean, id: number? }
	| { kind: "TeamDodge", active: boolean, id: number? }
	| { kind: "TeamHaste", active: boolean, id: number? }
	-- (`ducked`: an ultimate that went over Dunphy's head.)
	| { kind: "Miss", source: number, target: number, blind: boolean?, pass: number?, ducked: boolean? }
	| { kind: "Status", id: number, effect: StatusEffects.Effect, active: boolean }
	-- (`pass` on a Miss or a Barrier: the pass of the ultimate's hit that was blocked, as on a Hit.)
	| { kind: "Barrier", id: number, amount: number, max: number, source: number?, blocked: boolean?, pass: number? }
	| { kind: "Stun", id: number, active: boolean }
	-- A hero's giant form from its ultimate (Ultimate.giant) began or ended: the screen shows him
	-- bigger while it lasts.
	| { kind: "Giant", id: number, active: boolean }
	-- A boss resisted a hold (Freeze, Stun, Time stop), or a hero's passive shrugged off an effect:
	-- the screen shows RESIST.
	| { kind: "Resist", id: number }
	-- A hero's passive fired: the screen says its name over the hero (or `text`, such as the
	-- Infinity Stone that glows this wave).
	| { kind: "Passive", id: number, text: string? }
	| { kind: "Heal", id: number, hp: number, revived: boolean, x: number, strike: number? }
	-- A hero levelled up by fighting (BattleSim.setLevels): its new level, HP and max HP.
	| { kind: "HeroLevel", id: number, level: number, hp: number, maxHp: number }
	| { kind: "PetSkill", pet: string }
	| { kind: "PetStep", pet: string, step: number, targets: { number } }
	| { kind: "PetEffect", effect: PetEffect, active: boolean }
	| { kind: "PetShield", id: number, amount: number, source: number?, blocked: boolean? }
	| { kind: "PetTimer", timer: number, running: boolean }
	| { kind: "BossCharge", id: number, timer: number, cooldown: number, pace: number }
	| { kind: "GearAbility", id: number, slot: GearTypes.Slot, gearId: string }
	| { kind: "AbilityStep", id: number, step: number }
	| { kind: "AbilityEnd", id: number }
	| { kind: "AbilityTimer", id: number, slot: GearTypes.Slot, timer: number, running: boolean }
	-- `boss`: on an Infinite boss wave, the boss's enemy id (its cut-in names it).
	-- `coming`: the next wave's enemy ids, so the client can have their pictures ready.
	| { kind: "WaveStart", wave: number, boss: string?, coming: { string } }
	| { kind: "WaveCleared", wave: number, coming: { string } }
	| { kind: "Defeat", wave: number, restartWave: number, coming: { string } }
	-- Revives (docs/MONETIZATION.md): the whole team fell and the battle waits up to `seconds` for a
	-- REVIVE costing `cost` Infinity Gems (`used` of `most` revives had so far); then how it ended.
	| { kind: "ReviveOffer", cost: number, used: number, most: number, seconds: number }
	| { kind: "ReviveOver", revived: boolean, used: number }
	| { kind: "Reset", snapshot: Snapshot }
	| { kind: "TeamChanged", wave: number }
	-- A World Boss fight says how it ended (`ending`: "Fell", "Defeated", "Time" or "Closed").
	| { kind: "StageOver", won: boolean, seconds: number, falls: number, banked: boolean?, ending: string? }
	-- Boss Rush: the boss (fighter `id`) turned Celestial at half HP, or flew into its Fury (or a
	-- stronger one: `level` 1 first, BossRushConfig).
	| { kind: "OriginState", id: number, state: OriginState }
	-- Raids (RD4): the raid boss's state changed (RaidState), and a moment of his kit for the screen
	-- (RD9 and RD10 draw them), with the fighters it's about: "Fakes" (the fakes stepping out),
	-- "Swap" (him and his fakes trading places), "FakeBroke", "Snapback" (the second fake broke),
	-- "Lock" (Mad Robot's new lock), "ShieldsBurned", "Overload", "Overheat", "Cooled", "Stone"
	-- (`name`: the stone fired), "Ruin" (Stones of Ruin bursting), "Snap" (the heroes turned to dust),
	-- "DustBack", "Retort" (a rune circle under the caster), "Pillar" (it strikes) and "Unleashed".
	-- Emperor God's: "Tribute" (the hero who paid), "Verdict" (his seal bursting on the heroes), "Kneel"
	-- (the hero it Stuns), "Part" (his next part starts), "SealBroke", "RingBroke", "RingClosed", "Light"
	-- and "PutOut" (a diamond), and "Judgement" (Doom's Judgement landing on the heroes).
	-- The boss-fight bosses' are listed in StagedBosses.
	| { kind: "RaidState", id: number, state: RaidState }
	| { kind: "RaidCue", id: number, what: string, targets: { number }?, name: string? }
	| { kind: "Celestial", id: number }
	| { kind: "Fury", id: number, level: number }
	-- World Boss (W5): his state changed (WorldState); his HP changed outside a hit (other servers'
	-- damage, or damage to Infinity's Star Twin, which counts as his); a hero's stars (Infinity's
	-- Constellation, 0 after a burst); a twist's moment for a banner ("TitanForm", "StarTwin",
	-- "TwinFell", "Judgement", "JudgementBroken", "JudgementFalls"); a fighter grows on the screen.
	| { kind: "WorldState", id: number, state: WorldState }
	| { kind: "WorldHp", id: number, hp: number, maxHp: number, level: number? }
	| { kind: "FighterProc", source: number, target: number, cue: string, count: number?, origin: number? }
	| { kind: "Stars", id: number, count: number }
	| { kind: "Hunger", source: number, target: number }
	| { kind: "PrismLight", source: number, target: number, behind: { number } }
	| { kind: "WorldTwist", id: number, what: string }
	-- (`hp` and `maxHp`: it grew for good, and has more HP with it.)
	| { kind: "Grow", id: number, scale: number, hp: number?, maxHp: number? }

return {}
