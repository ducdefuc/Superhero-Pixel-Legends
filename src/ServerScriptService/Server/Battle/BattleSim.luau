--!strict
-- One player's wave battle, worked out one tick at a time. It holds no Roblox instances:
-- BattleService calls step() on a timer and sends the events it returns to the player's client.
--
-- Both teams stand in a line, each fighter in its own place (enemies walk in to theirs first).
-- Every fighter has its own attack timer. When it runs out, a ranged fighter shoots the nearest
-- opponent from its place; a melee fighter dashes to the nearest opponent, hits it, stays a moment
-- and dashes back to its place. So only the fighters that are attacking move, each on its own
-- rhythm. A wave is cleared when every enemy is down; the run restarts from the last checkpoint
-- when every hero is down. Every BOSS_EVERY waves the boss comes (see Waves).
--
-- A story stage (BattleService gives it a StagePlan) is a fixed list of rounds instead: each round
-- is a wave with the plan's enemies at the plan's strength, and the stage ends after its last round
-- is cleared (won) or when every hero is down (lost), with a StageOver event; there's no restart.
-- It keeps the battle seconds it took (not counting wave breaks and ultimate cut-ins) and how many
-- times a hero fell, for its stars (StoryRules.stars).
--
-- The heroes' HP and attack come from their level and grade (HeroStats), and their gear raises
-- their stats (GearStats): HP, attack, attack speed and crit chance, and the energy they charge and
-- a cut in the damage they take. When the player changes the team, levels its heroes or changes
-- their gear, the wave starts over with it (changeTeam).
--
-- Heroes fill their energy by attacking and by getting hit. A hero with full energy fires its
-- ultimate when the player taps its card (requestUltimate) or when AUTO is on. The fight then
-- stands still for ULTIMATE_PAUSE while the client shows the cut-in, and then the ultimate hits.
--
-- In a battle where origins count, every hit (attacks and ultimates, both ways) is worth more or
-- less by the attacker's and target's origins (see Origins). They don't count in Infinite.
--
-- Status effects (StatusEffects: Burn, Stun, Guard, Haste...) sit on each fighter, each on its own
-- timer, and every rule they have runs here: what they do to attacks, damage, healing, energy and
-- targets, their ticks, bosses shaking off Freeze and Stun, and a cleared wave ending the heroes'
-- debuffs. Ultimates give them (the ones their numbers say, such as the team's Guard, Might and
-- Haste and their holds, and the list in their `statuses`), and so do pets' skills, enemies' attacks
-- and the boss's special (EnemyDefinitions). The team ultimates' own events (TeamShield, TeamBoost,
-- TeamDodge, TeamHaste, Stun) still come for their art.
--
-- An ultimate's `shape` says which enemies it reaches and its numbers what it does (useUltimate);
-- its kind only picks the scene the client shows (HeroDefinitions).
--
-- The equipped pet stands with the team but isn't a fighter: it can't be hit. Its passive raises the
-- heroes' stats for the whole battle, and its skill fires by itself every cooldown without stopping
-- the fight (PetDefinitions says what skills do). The skill's timer runs only while enemies are on
-- the screen and no ultimate plays, and carries over from wave to wave. The pet's team effects and
-- shields have timers of their own, apart from the heroes' ultimates.
--
-- A worn Mythic (or rarer) piece's ability (GearDefinitions.Ability) is a hero's own on its own
-- cooldown, one for each such piece: it fires its effects when the player taps its square (requestAbility)
-- or by itself with AUTO, without stopping the fight (docs/GEAR_PLAN.md, "Abilities in battle"). Its
-- timer starts full each battle, runs only while enemies are on the screen, no ultimate cut-in shows
-- and the wearer stands, and carries over from wave to wave. A hero fires one at a time, weapon first, and
-- only from its place.
--
-- A World Boss fight (a plan with `worldBoss`, docs/WORLD_BOSS.md) is one boss with the shared HP:
-- his HP is what's left of the window's pool, the damage the team deals him (and his Star Twin) is
-- tallied for BattleService to send (worldTake), other servers' damage lowers him (worldSync), and
-- the fight ends when he falls, the team falls, CAP fight seconds pass or the window closes
-- (worldEnd). His damage ramps up and his twist comes at TWIST_AT (tickWorld, WorldBossConfig).
--
-- Admin mode's TEST LAB (startLab) is a battle for looking at one hero's ultimate or one pet's skill:
-- dummies that never attack or fall stand in their places, and the subject fires when the lab says
-- (labFire, or again and again with REPEAT). jumpTo ends it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TutorialConfig = require(ReplicatedStorage.Features.Tutorial.TutorialConfig)
local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BossRushConfig = require(ReplicatedStorage.Features.BossRush.BossRushConfig)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local Passives = require(ReplicatedStorage.Features.Heroes.Passives)
local Mimic = require(script.Parent.Mimic)
local PassiveRunner = require(script.Parent.PassiveRunner)
local StagedBosses = require(script.Parent.StagedBosses)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local RaidsConfig = require(ReplicatedStorage.Features.Raids.RaidsConfig)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)
local WorldBossConfig = require(ReplicatedStorage.Features.WorldBoss.WorldBossConfig)

type BattleEvent = BattleTypes.BattleEvent
type FighterInfo = BattleTypes.FighterInfo
type FighterStats = BattleTypes.FighterStats
type GearBonus = GearTypes.Bonus
type Side = BattleTypes.Side
type Snapshot = BattleTypes.Snapshot
type TeamMember = BattleTypes.TeamMember
type BattlePet = BattleTypes.BattlePet
type PetEffect = BattleTypes.PetEffect
type UltimateStatus = HeroDefinitions.UltimateStatus
type SkillStep = PetDefinitions.SkillStep
type SkillTarget = PetDefinitions.SkillTarget
type Effect = StatusEffects.Effect

-- Distances smaller than this count as "already there", so rounding never leaves a fighter
-- stepping a tiny bit every tick instead of attacking.
local CLOSE_ENOUGH = 0.05
-- Rounding: a timer this close to 0 has run out.
local TIMER_DONE = 1e-9
-- The arena's IRON WALLS Shield lasts the whole fight, or until it's used up.
local WEEK_SHIELD_SECONDS = 600
-- A blast carried into a new wave lands this long after it starts (a boss's banner is gone by then),
-- and waits at most CARRY_WAIT seconds more for all of it to be in place.
local CARRY_DELAY = 1.5
local CARRY_WAIT = 3
-- How many of a battle's hardest hits are kept (Battle.records).
local RECORDS = 3
-- Duds in the ground blow this long after the ultimate that sets them off (Ultimate.duds).
local DUD_DELAY = 0.5
-- The first hero's solo, and the seconds between two (Ultimate.solos).
local SOLO_FIRST = 0.35
local SOLO_GAP = 0.45
-- A hero that grew 25% (Passives' Grow) is drawn 15% bigger.
local GROWN_SIZE = 0.6
-- Perpetual Motion's wheel turns round this far behind the last enemy's place (studs).
local WHEEL_PAST = 6
-- On Loan: the seconds a ring flies from the hero it guarded to the enemy. Cut Through: a beam with less
-- power than this left is spent.
local RING_FLIGHT = 0.3
local BEAM_SPENT = 0.05
-- Do Not Touch: the seconds from the last crack in the crystal until it goes off. They Were Never Tombs: the
-- seconds from the cast to the first ship's first shot.
local CRYSTAL_BREAKS = 0.15
local SHIPS_ARRIVE = 0.9
-- Lunch Is on Me: the first burger leaves the box once the scene is over.
local BOX_OPENS = 2.6

-- After one of a hero's abilities fires, its next waits this many seconds (the scene it plays).
local ABILITY_SCENE = 1.5
-- The order a hero's ready abilities fire in.
local SLOT_ORDER: { [GearTypes.Slot]: number } = { Weapon = 1, Armor = 2, Accessory = 3 }
-- The raid bosses' kits' numbers (RaidsConfig), and the event boss's, Emperor God.
local RAID = RaidsConfig.KITS
local EMPEROR = RAID.EMPEROR

-- Admin mode's TEST LAB (startLab): one hero or pet against dummies, to look at its ultimate or
-- skill. The dummies are this enemy (it has art), standing in their places from the start. They
-- never attack and never fall: a hit that would fell one fills it up again. Each has this many times
-- the heroes' average attack in HP, so a hit shows on its bar.
local LAB_DUMMY = "StreetPunk"
local LAB_DUMMY_HITS = 60
-- The subject fires this many seconds after the lab loads, and with REPEAT on it fires again after
-- this many seconds with nothing playing (no cut-in, ultimate or pet skill under way).
local LAB_FIRST_FIRE = 1
local LAB_REPEAT_GAP = 2.5

-- What the TEST LAB is testing: a hero (alone in the front place, or with the team behind it) or a
-- pet (with the team), against 1 to 5 dummies. `fireIn` counts down to its next firing (nil: none
-- coming); it only runs while nothing plays.
export type Lab = {
	kind: "Hero" | "Pet",
	id: string,
	dummies: number,
	repeats: boolean,
	fireIn: number?,
}

-- What a fighter is doing. Enemies start out running in to their place ("Entering"); after that a
-- fighter waits in its place ("Home") until its attack is ready. A melee fighter then dashes to
-- its target ("Dashing"), hits it, stays by it for STRIKE_PAUSE ("Striking") and dashes back to
-- its place ("Returning"). Ranged fighters never leave their place.
type Action = "Entering" | "Home" | "Dashing" | "Striking" | "Returning"

-- A shield a pet gave a hero: the damage it can still soak, and the seconds it has left.
type Shield = {
	amount: number,
	timer: number,
}

-- A worn piece's ability in a battle (GearDefinitions.Ability).
type AbilityRun = {
	slot: GearTypes.Slot,
	gearId: string,
	cooldown: number,
	-- Its effects at the piece's grade (Passives.scaledEffects).
	effects: { Passives.Effect },
	-- Seconds until it's ready.
	timer: number,
	-- Its square was tapped while it was ready: it fires as soon as it can.
	requested: boolean,
	-- What the screen was last told about the timer (AbilityTimer), as for the pet's.
	shownSeconds: number,
	shownRunning: boolean?,
}

-- One status effect on a fighter (see StatusEffects).
type OriginFight = {
	view: BattleTypes.OriginState,
	nextPulse: number,
	ultDamage: number,
	otherDamage: number,
	spawnClones: boolean,
}

-- A raid's boss and his kit's state (docs/RAIDS.md, RD4; tickRaid). Times are battle seconds.
type RaidRun = {
	boss: Fighter,
	view: BattleTypes.RaidState,
	-- Deceptive God: the fakes standing, the hits each has taken, when they next trade places with
	-- him, when new ones step out (after both broke), and that they step out after this step.
	fakes: { Fighter },
	fakeHits: { [Fighter]: number },
	swapAt: number,
	reformAt: number,
	spawnFakes: boolean,
	-- Mad Robot keeps the last eight seconds of hits even when his lock falls early.
	dealt: { { time: number, hero: Fighter, amount: number } },
	lock: Fighter?,
	bolts: number,
	pickAt: number,
	heatAt: number,
	heatUntil: number,
	-- Gauntlet Titan: the Stones of Ruin waiting to burst (when), and the heroes his Snap turned to
	-- dust and when they come back.
	ruins: { number },
	dust: { Fighter },
	dustUntil: number,
	-- Dr Demise: when each hero may draw another pillar, and the pillars waiting to strike.
	retortReady: { [Fighter]: number },
	pillars: { { hero: Fighter, at: number } },
}

-- Emperor God's state (docs/EMPEROR_GOD.md, tickEmperor), kept on him; what the screen shows of it is in
-- his RaidState. Times are battle seconds.
type EmperorRun = {
	-- A part is starting: until safeUntil nothing hurts him, he does nothing and no hero casts.
	still: boolean,
	safeUntil: number,
	-- The share of his HP this part ends at (0 in the last).
	line: number,
	-- What the damage he takes is multiplied by: his seals, or his broken ring.
	taken: number,
	-- His ultimate's clock: "Own" runs as any boss's, "Count" follows the diamonds, "Stopped" stands still.
	clock: "Own" | "Count" | "Stopped",
	-- How long that clock is from one ultimate to the next, in this part.
	cooldown: number,
	-- The hits on the seal now breaking, and when the broken ring stops hurting him and closes again.
	sealHits: number,
	openUntil: number,
	reformAt: number,
	-- When the next diamond lights, until when an ultimate stopped the count, and that all are lit.
	lightAt: number,
	heldUntil: number,
	judging: boolean,
	-- The hero his next comet falls on (part 3).
	aim: Fighter?,
	-- Each hero's last ultimate that was counted (Fighter.casts), so one with many hits counts once.
	counted: { [Fighter]: number },
}

type Status = {
	wake: { owner: Fighter, strength: number, seconds: number }?,
	applied: number?,
	-- Seconds left.
	timer: number,
	-- The effect's strength (a share, such as 0.3 for Guard's 30%). For Burn, Poison and Bleed the
	-- damage a tick does, for Regen the healing, and for Shield the damage it can still soak.
	value: number,
	-- Who gave it, if a fighter did: Burn, Poison and Bleed damage counts as theirs.
	source: Fighter?,
	-- Burn, Poison, Bleed and Regen: seconds until the next tick.
	tick: number,
}

type Fighter = {
	ownerId: number?,
	originFight: OriginFight?,
	statusSequence: number,
	id: number,
	side: Side,
	defId: string,
	-- Heroes only: it ascended, so it fights with its ascended passive and ultimate
	-- (HeroStats.ultimateOf, PassiveRunner.setup).
	ascended: boolean?,
	-- Heroes only: the skin it wears, for the client. Its stats are in the member's gear bonus.
	skin: string?,
	observed: { id: number, move: HeroDefinitions.Ultimate }?,
	-- Heroes only: a TEST LAB ally that just stands there (TeamMember.idle).
	idle: boolean?,
	slot: number,
	x: number,
	-- The fighter's place in its team's line.
	homeX: number,
	hp: number,
	maxHp: number,
	attack: number,
	attackInterval: number,
	range: number,
	ranged: boolean,
	critChance: number,
	-- Seconds until the next attack is ready. It only counts down while there's an opponent to
	-- attack, so every fighter starts a wave at a different moment of its rhythm.
	cooldown: number,
	action: Action,
	-- Who a dashing fighter is going for.
	target: Fighter?,
	-- For the client, which draws the teams in rows: who the fighter last dashed at (it heads back
	-- from them afterwards), and where its last dash tick left it and how close to its strike spot
	-- that was (0 at its place, 1 there). See moveEvent.
	towardId: number?,
	leaveX: number,
	leaveCloseness: number,
	-- Seconds of STRIKE_PAUSE left.
	strikeTimer: number,
	-- An entering enemy: where it appeared, and how many seconds it has been running in.
	enterX: number,
	enterTime: number,
	alive: boolean,
	-- Heroes only. A cast costs ENERGY_MAX. Up to ENERGY_RESERVE carries over.
	energy: number,
	-- First fighting second ready to cast. Break AUTO ties in team order.
	readySince: number?,
	-- Its status effects (StatusEffects), each on its own timer.
	statuses: { [Effect]: Status },
	-- Whether the screen was told it has a Shield: a Shield effect, a force bubble or a pet's shield
	-- (they all show as the Shield icon).
	shieldShown: boolean,
	-- Heroes only: the damage their force bubble (Force Bubbles) can still soak, what it started
	-- with, and the seconds it has left.
	barrier: number,
	barrierMax: number,
	barrierTimer: number,
	-- Heroes only: the seconds of fighting time left of a giant form from its ultimate
	-- (Ultimate.giant), while which its attacks hit every enemy in place. 0 when it isn't one.
	giantTimer: number,
	-- The mark is independent of other armor breaks.
	bounty: { source: number, expires: number, energy: number }?,
	-- The chestplate's splash is a separate, grade-scaled gear strike.
	titan: { timer: number, power: number }?,
	gearStars: number?,
	bifrost: number?,
	kineticHits: number?,
	turned: boolean?,
	-- `quiet`: it left by itself (Ultimate.vanish), so its scene shows it, not a portal.
	sanctuary: { owner: Fighter, remaining: number, quiet: boolean? }?,
	-- Charged by an ultimate (Ultimate.discharge): what it does to the others if it falls in time.
	charged: { source: Fighter, untilTime: number, power: number }?,
	-- Raids: one of Deceptive God's fakes (it takes no damage: RaidRun), a hero Gauntlet Titan's Snap
	-- turned to dust (it can't act, be hit or gain energy, and isn't down), and Mad Robot
	-- overheating (he can't act and takes more damage).
	raidFake: boolean?,
	dust: boolean?,
	venting: boolean?,
	-- Emperor God's three parts, on him alone.
	emperor: EmperorRun?,
	-- A boss-fight boss's parts and abilities, on him alone (StagedBosses), and how much less damage a hero
	-- deals for the pieces of soul Dwelleran bit off it.
	staged: any,
	soulCut: number?,
	-- Heroes only: how many ultimates it has used in this fight.
	casts: number?,
	mirageGuard: Fighter?,
	bounceBack: { owner: Fighter, spent: boolean }?,
	mirrorSigil: { owner: Fighter, spent: boolean, share: number }?,
	resonance: { source: Fighter, untilTime: number, share: number }?,
	-- Wired to another enemy by an ultimate (Ultimate.wire): it takes a share of this one's damage.
	wired: { partner: Fighter, source: Fighter, untilTime: number, share: number }?,
	-- Tied to every other enemy in `with` the same way (Ultimate.wire with `all`).
	tied: { with: { Fighter }, source: Fighter, untilTime: number, share: number }?,
	-- Another hero takes the hits meant for this one (Passives' Shelter), `less` weaker.
	shelter: { by: Fighter, remaining: number, less: number }?,
	-- How much more damage this hero deals until the wave ends (Passives' Promote).
	promoted: number?,
	-- Drawn at another size while an effect with a `size` lasts (Passives, UltimateStatus): the scale, its
	-- seconds, and the effect it goes by (cleansed, it's back to its size at once).
	sized: { scale: number, timer: number, effect: Effect }?,
	-- A hero is buzzing round its head (Ultimate.swat): each attack it misses gets it hit. `battle` is
	-- that hero's (in a duel each side has its own), whose clock `untilTime` goes by.
	swatted: { source: Fighter, battle: Battle, untilTime: number, power: number }?,
	-- Until this battle second it makes no attacks of its own (the hero of a `swat`).
	busyUntil: number?,
	-- The enemy this hero holds in front of him: the hits meant for him land on it (Ultimate.grab).
	cover: Fighter?,
	-- Its next attack goes through a rift instead (Ultimate.doors). `battle` as in `swatted`.
	door: { source: Fighter, battle: Battle, untilTime: number, power: number }?,
	-- It fell to a hit this much bigger than the HP it had left (Passives' CarryOver).
	overkill: number?,
	-- The HP each hero has taken from it so far, by the hero's fighter id (Payout, Ultimate.cashOut).
	takenFrom: { [number]: number }?,
	-- A hero's payout that found no enemy left: the next one adds it (Payout).
	unpaid: number?,
	-- What passives built up on it this wave (Passives): how much less damage it deals (Trim), and
	-- its chills so far (Chill).
	trim: number?,
	chills: number?,
	-- Its doses (Dose), and what each takes off the damage it deals.
	doses: number?,
	doseCut: number?,
	-- It bowed, and deals this much less damage until it falls (Passives' Bow).
	bowed: number?,
	-- Heroes only: the max HP it began the battle with, and the share it has grown since (Grow).
	grown: { base: number, share: number }?,
	-- Heroes only: the hero's level (0 for enemies).
	level: number,
	-- From its definition; nil for enemies without one, which are even with everyone.
	origin: Origins.Origin?,
	-- Heroes only: what the pet's passive and their gear multiply the energy they charge by (1
	-- without either), and their attack interval before their gear's and the pet's attack speed.
	-- That interval sets the energy an attack charges, so faster attacks charge ultimates faster, as
	-- with the orders' haste.
	energyRate: number,
	-- The share more healing and Shields it gets (the arena's FIELD MEDICS week).
	healing: number?,
	chargeInterval: number,
	-- Heroes only: the share of damage their defense cuts (gear and the pet's passive, capped).
	damageCut: number,
	-- Heroes only (enemies have the plain values): how many times their damage a crit does, how many
	-- times their damage their ultimates do (special), the share of the damage they deal that heals
	-- them, and the chance an enemy's attack misses them (HeroStats.sheet).
	critDamage: number,
	special: number,
	lifesteal: number,
	dodge: number,
	-- Heroes only: the shields pets gave them, oldest first (the oldest soaks damage first), and when
	-- they fell (the battle's count of falls at the time, 0 if never), for Phoenix's revive.
	shields: { Shield },
	fellAt: number,
	-- Enemies only: how many attacks it has made (for an effect its attacks give every few
	-- attacks), and the seconds until its special, if it has one (EnemyDefinitions).
	attacks: number,
	specialTimer: number,
	-- Bosses only: what the screen was last told of its special's charge (BossCharge), its whole
	-- seconds left and how fast it charges (-1 before the first report).
	chargeShown: number,
	chargePace: number,
	-- Heroes with a passive: its state (PassiveRunner).
	passive: any?,
	-- Heroes only: the id of its team-up while its partner is on the team (TeamUps).
	teamUp: string?,
	-- Heroes only: its worn pieces' abilities, weapon first, and the seconds until the next may fire
	-- (ABILITY_SCENE).
	abilities: { AbilityRun },
	abilityGap: number,
	-- A Boss Rush boss's Celestial mode and Fury (tickRush): what its damage and its attack speed
	-- are multiplied by (1 for everyone else).
	rushDamage: number,
	rushSpeed: number,
	-- A World Boss's seconds left of Humbled (The Above All's broken JUDGEMENT): he takes HUMBLED
	-- more damage.
	humbled: number?,
	-- The guild boss: what the damage he takes is multiplied by (his guild's BOSS BREAKER).
	guildTimes: number?,
}

-- "ReviveOffer": the whole team fell and the battle stands still, waiting for a paid REVIVE
-- (BattleSim.revive) until its timer runs out (docs/MONETIZATION.md).
type Phase = "Fighting" | "WaveBreak" | "Defeated" | "Over" | "ReviveOffer"

-- A step of the pet's skill that lands later (its `delay`).
type PendingStep = {
	index: number,
	timer: number,
	-- The enemies the skill's earlier steps hit (LeastHpHit picks from them).
	hit: { [Fighter]: boolean },
}

-- The equipped pet in a battle.
type PetRun = {
	petId: string,
	quality: number,
	stars: number,
	-- Its passive and skill at its grade and stars (PetStats).
	passive: PetDefinitions.Passive,
	skill: PetDefinitions.Skill,
	-- Seconds until the skill is ready.
	timer: number,
	-- The team's average attack before the passive, counting heroes who have fallen. The skill's
	-- damage multiplies it.
	attack: number,
	pending: { PendingStep },
	-- The wave Phoenix's revive was last used in (0 if never).
	revivedWave: number,
	-- The pet's team effects: the seconds each has left (for their art; DamageTaken is a Guard and
	-- Haste a Haste status effect on each hero), and the dodge chance meanwhile.
	damageTakenTimer: number,
	dodgeTimer: number,
	dodge: number,
	hasteTimer: number,
	-- What the screen was last told about the timer (PetTimer): its whole seconds left, and whether
	-- it was counting down (nil before the first report).
	shownSeconds: number,
	shownRunning: boolean?,
}

-- An ultimate waiting for its cut-in to finish: a hero's, or a boss's special (useSpecial).
type CutIn = {
	fighter: Fighter,
	timer: number,
}

-- A World Boss fight (BattleTypes.StagePlan's worldBoss): the boss, his state for the screen, the
-- damage dealt him not yet taken by BattleService (worldTake), Infinity's Star Twin (and the seconds
-- until it forms again), each hero's stars (Constellation), The Above All's JUDGEMENT (seconds left of
-- the open bar, its fill and the fill it needs, and the fight second the next opens), and how the
-- fight ended ("Fell", "Defeated", "Time" or "Closed").
type WorldRun = {
	boss: Fighter,
	view: BattleTypes.WorldState,
	unsent: number,
	teamDps: number,
	twin: Fighter?,
	twinTimer: number,
	stars: { [Fighter]: number },
	judgementTimer: number,
	judgementFill: number,
	judgementNeed: number,
	nextJudgement: number,
	-- Seconds until the screen is told the fill and damage again (they change with every hit).
	tellTimer: number,
	told: boolean,
	ending: string?,
}

-- How an arena fight differs from a challenge (docs/ARENA.md): origins count, the week's rule holds for both
-- teams, and side a may tap its own ultimates (AUTO off; gear abilities fire by themselves either way). Every hero's
-- health is times `health`, so the fight lasts longer.
export type DuelRules = { origins: boolean?, week: BattleTypes.WeekRule?, manual: boolean?, health: number? }

export type Battle = {
	opening: boolean?,
	awaitingUltimate: boolean?,
	-- When the first mission decided to hold for the tap: at BOSS_HOLD or PROMPT_AT.
	holdFrom: number?,
	-- The hero whose ultimate the first mission teaches, and the seconds it has held for the tap
	-- (nil until it does).
	starId: number?,
	held: number?,
	-- Paired AUTO fights share fighters but each has its own team effects and pet clock.
	rival: Battle?,
	-- The arena's weekly rule (spawnTeam).
	week: BattleTypes.WeekRule?,
	-- What the arena multiplies every hero's health by (DuelRules).
	health: number?,
	team: { TeamMember },
	rng: Random,
	-- Whether origins make hits worth more or less (see Origins). Not in Infinite.
	origins: boolean,
	wave: number,
	phase: Phase,
	-- Seconds left in the current wave break or defeat pause.
	phaseTimer: number,
	fighters: { Fighter },
	nextId: number,
	-- Fire ultimates as soon as they're charged.
	auto: boolean,
	ownerAuto: { [number]: boolean }?, -- Party members control their own heroes.
	-- Infinite: the wave break going on ends with the run starting over at wave 1, not the next wave
	-- (SETTINGS' INFINITE: RESTART AT WAVE; BattleService sets it as the wave is cleared).
	restartNext: boolean?,
	-- Infinite: the next wave's enemies, front first, and its boss, picked as the wave before it starts
	-- (comingWave).
	coming: { wave: number, enemies: { string }, boss: string? }?,
	-- Heroes (by fighter id) whose card was tapped: each fires as soon as it can.
	requested: { [number]: boolean },
	cutIn: CutIn?,
	-- Seconds until the next cut-in may start, while the last ultimate's animation plays.
	ultimateGap: number,
	-- Transient effects belong to a wave. A shade never enters the fighter roster.
	rangeEffects: {
		army: { hero: Fighter, remaining: number, lifetime: number }?,
		servants: { { hero: Fighter, unit: Fighter, remaining: number, timer: number, power: number? } },
		loops: { { hero: Fighter, unit: Fighter, remaining: number, share: number, hits: { number } } },
		fields: { { hero: Fighter, remaining: number, effect: Effect, strength: number?, seen: { [number]: boolean } } },
		storms: {
			{
				hero: Fighter,
				timer: number,
				gap: number,
				left: number,
				power: number,
				finish: number?,
				burn: number?,
			}
		},
		-- Wingmen (Ultimate.wingmen): each bird's enemy and seconds to its next dive (`diving`: it's on
		-- its way), then the flight's.
		flocks: {
			{
				hero: Fighter,
				remaining: number,
				power: number,
				finish: number,
				flight: number?,
				birds: { { target: Fighter?, timer: number, diving: boolean, left: number } },
			}
		},
		-- High Five (Ultimate.escort), and Inside Job (Ultimate.inside): the enemy he's in, the seconds to
		-- the next sting or the way out, the stings left, and the refuge that ends as he comes out.
		escorts: { { hero: Fighter, remaining: number, power: number } },
		insiders: {
			{
				hero: Fighter,
				target: Fighter,
				timer: number,
				gap: number,
				left: number,
				job: { seconds: number, stings: number, power: number, burst: number, splash: number },
				refuge: { owner: Fighter, remaining: number, quiet: boolean? },
			}
		},
		-- Everybody Solos: the heroes still to play. Borrowed Armor: the enemy held (or a boss that
		-- wasn't). Double Exposure: the second one. Landfall: the cuts left.
		solos: { { hero: Fighter, timer: number, power: number, queue: { Fighter }, played: number } },
		grabs: { { hero: Fighter, target: Fighter, timer: number, power: number, splash: number } },
		doubles: { { hero: Fighter, remaining: number } },
		landfalls: {
			{
				hero: Fighter,
				timer: number,
				left: number,
				storm: {
					cuts: number,
					every: number,
					power: number,
					crash: number,
					each: number,
					max: number,
				},
			}
		},
		-- Spontaneous Combustion (Ultimate.blaze): the runs left, and the refuge that ends as he's back.
		-- The Drop (Ultimate.beats): the beats played. Pre-Emptive Strike (Ultimate.firstShots).
		blazes: {
			{
				hero: Fighter,
				remaining: number,
				timer: number,
				gap: number,
				left: number,
				power: number,
				heal: number,
				refuge: { owner: Fighter, remaining: number, quiet: boolean? },
			}
		},
		beats: {
			{
				hero: Fighter,
				timer: number,
				played: number,
				song: { count: number, power: number, first: number, gap: number, quicker: number, hold: number },
			}
		},
		watches: { { hero: Fighter, remaining: number, power: number } },
		-- Rolling Blackout (Ultimate.blackout): the switches left, and the place of the last one. Belly Flop
		-- (Ultimate.flop): the seconds he's still up, and the refuge that ends as he lands. No-Fly Zone
		-- (Ultimate.wall).
		blackouts: {
			{
				hero: Fighter,
				timer: number,
				left: number,
				lastX: number,
				dark: { count: number, power: number, first: number, every: number },
			}
		},
		flops: {
			{
				hero: Fighter,
				timer: number,
				flop: { seconds: number, share: number, stun: number, taunt: number },
				refuge: { owner: Fighter, remaining: number, quiet: boolean? },
			}
		},
		walls: { { hero: Fighter, remaining: number, power: number, share: number } },
		-- Give and Take (Ultimate.giveTake), Cut Through (Ultimate.pierce) with the power left in the beam and
		-- whom it has hit, and the two walls of Nowhere to Duck (Ultimate.rows), `stage` the last one shown.
		giveTakes: { { hero: Fighter, time: number, taken: boolean, giveTake: any } },
		beams: { { hero: Fighter, timer: number, left: number, power: number, gap: number, hit: { [Fighter]: boolean } } },
		rows: { { hero: Fighter, time: number, stage: number, rows: { power: number, first: number, second: number } } },
		-- Do Not Touch (Ultimate.monolith): the damage the crystal still takes, and once it's broken the seconds
		-- until it goes off. They Were Never Tombs (Ultimate.fleet): the seconds to the next shot, and the shots
		-- so far.
		monoliths: {
			{
				hero: Fighter,
				remaining: number,
				left: number,
				whole: number,
				breaks: number?,
				burst: number,
				heal: number,
			}
		},
		fleets: {
			{
				hero: Fighter,
				timer: number,
				shots: number,
				fleet: { ships: number, seconds: number, power: number, heal: number },
			}
		},
		-- Temper Tantrum (Ultimate.tantrum): the blows still to come and the ones so far, and how many of them
		-- the hits he took have added. Higher Ground (Ultimate.lift).
		tantrums: {
			{
				hero: Fighter,
				timer: number,
				gap: number,
				left: number,
				done: number,
				added: number,
				power: number,
				more: number,
			}
		},
		lifts: { { hero: Fighter, remaining: number } },
	}?,
	-- These go on in the next wave: Shared Drive (Ultimate.network), Zero-Day (Ultimate.exploit), and
	-- Perpetual Motion's wheels (Ultimate.wheel): the pass each is on, the seconds of it so far (0: it's
	-- at the hero), how far along it was, and whom it hit on this pass.
	network: { hero: Fighter, remaining: number }?,
	exploit: { hero: Fighter, remaining: number }?,
	-- On Loan (Ultimate.loan), one for each hero who cast it (two players' in a raid): the rings left, and
	-- the ones on their way back into an enemy.
	loans: {
		{
			hero: Fighter,
			left: number,
			cut: number,
			power: number,
			back: { { target: Fighter, remaining: number } },
		}
	},
	wheels: {
		{
			hero: Fighter,
			wheel: { passes: number, power: number, first: number, quicker: number },
			pass: number,
			time: number,
			at: number,
			hit: { [Fighter]: boolean },
		}
	},
	-- Life Insurance (Ultimate.insure): one for each hero it covers. They go on in the next wave.
	policies: { { hero: Fighter, holder: Fighter, remaining: number, below: number, heal: number, energy: number } },
	-- Lunch Is on Me (Ultimate.crate): each hero's box, the burgers left in it and the seconds to the next.
	boxes: {
		{
			hero: Fighter,
			timer: number,
			left: number,
			crate: { burgers: number, every: number, below: number, heal: number, power: number },
		}
	},
	-- What lands later in the wave: a delayed blast, a Limbo cut (`cut`) or a pool's next tick (`pool`:
	-- the ticks left after this one, their gap, and the effect it gives).
	blasts: {
		{
			hero: Fighter,
			timer: number,
			power: number,
			cut: { target: Fighter, splash: number, seal: number }?,
			shatter: { seconds: number, strength: number }?,
			originals: { Fighter }?,
			kinetic: { bonus: number, energy: number }?,
			drain: { perEnemy: number, seconds: number, seen: { [number]: boolean }, count: number }?,
			zone: {
				remaining: number,
				slow: number,
				growth: number?,
				pulse: number,
				affected: { [number]: boolean },
			}?,
			pool: {
				left: number,
				every: number,
				effect: Effect?,
				strength: number?,
				finish: { effect: Effect, seconds: number }?,
				halves: boolean?,
				-- What the next echo's power becomes when another hero uses its ultimate (Ultimate.pool.echo).
				echo: number?,
			}?,
			-- The hero's called missiles land with it, this many times as hard (delayedBlast.calls).
			calls: number?,
			-- The enemy that fell charged (Ultimate.discharge).
			discharge: Fighter?,
			-- Grows with every hit the team lands until it falls (delayedBlast.swell).
			swell: { perHit: number, max: number, hits: number, taken: boolean? }?,
			-- It isn't lost when the wave ends first (delayedBlast.carries). Then `waits` is set: the most
			-- seconds it hangs over the next wave for all of it to be in place.
			carries: boolean?,
			waits: number?,
			-- It hits every enemy on the screen, and then the hero's sun is at its highest.
			screen: boolean?,
			noon: boolean?,
			-- Its power is split evenly between them.
			split: boolean?,
			-- One of the `originals` below this share of its HP just falls (delayedBlast.fells).
			fells: number?,
			-- Duds (Ultimate.duds): it waits, through waves too, until a hero uses an ultimate.
			fuse: boolean?,
		}
	},
	-- The planted shield (Ultimate.plant): whose it is, and the enemy hits it still blocks.
	planted: { hero: Fighter, left: number }?,
	-- Seconds left of Shield Wall's art and of Pulse Overdrive's (their Guard and Might are status
	-- effects on each hero).
	shieldTimer: number,
	boostTimer: number,
	-- Seconds left of Trickster's Mirage's art, the decoys (the Blind it gives is a status effect on
	-- each enemy).
	dodgeTimer: number,
	-- Seconds left of the orders' art (their Haste is a status effect on each hero).
	hasteTimer: number,
	-- The pet the battle is fought with, as chosen (changeTeam compares it), and the pet itself.
	petChoice: BattlePet?,
	pet: PetRun?,
	-- Only teams with Time Loop keep a short history of HP changes.
	history: { seconds: number, samples: { [Fighter]: { { time: number, hp: number } } } }?,
	-- How many heroes have fallen in this battle, to tell who fell last.
	falls: number,
	-- The hardest hits the team has landed in the battle, hardest first (RECORDS at most; Klav plays them).
	records: { number },
	-- Whether a fall of the whole team can wait on a paid REVIVE: only battles a player is in (set by
	-- BattleService and RaidParty; never the kit lab's).
	revivable: boolean,
	-- Paid revives this run has had. Infinite's count starts again whenever a defeat starts the run
	-- over (back to wave 1, or with checkpoints on, to the last one), and at each new checkpoint
	-- reached (`reviveCheckpoint`). See BattleSim.reviveCost.
	revives: number,
	reviveCheckpoint: number,
	-- Events from outside a step (BattleSim.applyStatus), sent with the next step's.
	queued: { BattleEvent },
	-- Admin mode's UNKILLABLE (BattleService): heroes don't drop below 1 HP.
	unkillable: boolean,
	-- The story stage being fought (nil in Infinite), and the battle seconds it has taken so far.
	plan: BattleTypes.StagePlan?,
	elapsed: number,
	-- Admin mode's TEST LAB, while it runs (startLab); nil otherwise.
	lab: Lab?,
	-- A Boss Rush run's boss being fought (nil otherwise): whether it turned Celestial, its Fury
	-- level (0 before it) and the battle seconds it has been fought (BossRushConfig).
	rush: BattleTypes.RushView?,
	originBoss: Fighter?,
	raid: RaidRun?,
	world: WorldRun?,
}

local BattleSim = {}
-- What batch N6's lasting ultimates do. In a table, not as locals: Luau allows a script 200 of those, and
-- this one is close.
local Lasting = {}

local function emit(events: { BattleEvent }, event: BattleEvent)
	table.insert(events, event)
end

-- The fighter's status effects in StatusEffects.ORDER, as the screen shows them (nil for none).
local function statusList(fighter: Fighter): { Effect }?
	local list = {}
	for _, effect in StatusEffects.ORDER do
		local shown = if effect == "Shield" then fighter.shieldShown else fighter.statuses[effect] ~= nil
		if shown then
			table.insert(list, effect)
		end
	end
	return if #list > 0 then list else nil
end

-- The hero's abilities as the screen shows them (nil for none).
local function abilityViews(fighter: Fighter): { BattleTypes.AbilityView }?
	if #fighter.abilities == 0 then
		return nil
	end
	local list = {}
	for _, ability in fighter.abilities do
		table.insert(
			list,
			{ slot = ability.slot, gearId = ability.gearId, cooldown = ability.cooldown, timer = ability.timer }
		)
	end
	return list
end

-- The scale the fighter is drawn at: Titan's Stand's, an effect's with a `size`, and what it has grown.
local function drawnScale(fighter: Fighter): number
	local sized, grown = fighter.sized, fighter.grown
	return (if fighter.titan then WorldBossConfig.TITAN_SCALE else 1)
		* (if sized then sized.scale else 1)
		* (if grown then 1 + GROWN_SIZE * grown.share else 1)
end

local function info(fighter: Fighter): FighterInfo
	return {
		ownerId = fighter.ownerId,
		id = fighter.id,
		side = fighter.side,
		defId = fighter.defId,
		slot = fighter.slot,
		x = fighter.x,
		hp = fighter.hp,
		maxHp = fighter.maxHp,
		ranged = fighter.ranged,
		energy = math.floor(fighter.energy),
		level = if fighter.side == "Hero" then fighter.level else nil,
		ascended = fighter.ascended,
		skin = fighter.skin,
		statuses = statusList(fighter),
		abilities = abilityViews(fighter),
		gearStars = fighter.gearStars,
		titanScale = if fighter.titan or fighter.sized or fighter.grown then drawnScale(fighter) else nil,
	}
end

-- A random wait of up to one attack, so fighters don't all attack in step.
local function randomCooldown(battle: Battle, fighter: Fighter): number
	return battle.rng:NextNumber() * fighter.attackInterval
end

-- Adds a fighter at x whose place in the line is homeX. A fighter that isn't in its place yet
-- runs in to it first.
local function addFighter(
	battle: Battle,
	side: Side,
	defId: string,
	slot: number,
	x: number,
	homeX: number,
	stats: FighterStats,
	hpScale: number,
	attackScale: number
): Fighter
	local maxHp = math.round(stats.maxHp * hpScale)
	local fighter: Fighter = {
		statusSequence = 0,
		id = battle.nextId,
		side = side,
		defId = defId,
		slot = slot,
		x = x,
		homeX = homeX,
		hp = maxHp,
		maxHp = maxHp,
		attack = stats.attack * attackScale,
		attackInterval = stats.attackInterval,
		range = stats.range,
		ranged = stats.range > BattleConfig.MELEE_RANGE,
		critChance = stats.critChance,
		cooldown = 0,
		action = if math.abs(x - homeX) <= CLOSE_ENOUGH then "Home" else "Entering",
		target = nil,
		strikeTimer = 0,
		enterX = x,
		enterTime = 0,
		towardId = nil,
		leaveX = x,
		leaveCloseness = 0,
		alive = true,
		energy = 0,
		statuses = {},
		shieldShown = false,
		barrier = 0,
		barrierMax = 0,
		barrierTimer = 0,
		giantTimer = 0,
		level = 0,
		origin = nil,
		energyRate = 1,
		chargeInterval = stats.attackInterval,
		damageCut = 0,
		critDamage = BattleConfig.CRIT_MULTIPLIER,
		special = 1,
		lifesteal = 0,
		dodge = 0,
		shields = {},
		fellAt = 0,
		attacks = 0,
		specialTimer = 0,
		chargeShown = -1,
		chargePace = -1,
		passive = nil,
		abilities = {},
		abilityGap = 0,
		rushDamage = 1,
		rushSpeed = 1,
	}
	fighter.cooldown = randomCooldown(battle, fighter)
	battle.nextId += 1
	table.insert(battle.fighters, fighter)
	return fighter
end

-- Whether the fighter is a boss (EnemyDefinitions' boss).
local function isBoss(fighter: Fighter): boolean
	if fighter.side ~= "Enemy" then
		return false
	end
	local definition = EnemyDefinitions[fighter.defId]
	return definition ~= nil and definition.boss == true
end

-- The strength of the fighter's effect (0 without it).
local function strengthOf(fighter: Fighter, effect: Effect): number
	local status = fighter.statuses[effect]
	return if status then status.value else 0
end

-- Freeze, Stun and Time stop: no moving, no attacking, no ultimate. Nothing holds a boss
-- (applyStatus).
local function canAct(fighter: Fighter): boolean
	if fighter.sanctuary or fighter.dust or fighter.venting then
		return false
	end
	if fighter.originFight and fighter.originFight.view.sleeping then
		return false
	end
	local parted = fighter.emperor or fighter.staged
	if parted and (parted.still or fighter.statuses.Stun) then
		-- A part of his is starting, or his seals just broke or he choked (the one Stun a boss doesn't resist).
		return false
	end
	if isBoss(fighter) then
		return true
	end
	for effect in StatusEffects.HOLDS do
		if fighter.statuses[effect] then
			return false
		end
	end
	return true
end

-- Moonless: can't be healed.
local function canHeal(fighter: Fighter): boolean
	return not fighter.dust and fighter.statuses.Moonless == nil
end

-- What healing and Shields the fighter gets are multiplied by: Hex, and the arena's FIELD MEDICS week.
local function healScale(fighter: Fighter): number
	return (1 - strengthOf(fighter, "Hex")) * (1 + (fighter.healing or 0))
end

-- Seal and Despair: can't gain energy.
local function canGainEnergy(fighter: Fighter): boolean
	return fighter.statuses.Seal == nil and fighter.statuses.Despair == nil
end

-- What the damage the fighter deals is multiplied by: Might, Weaken and Despair, and a Boss Rush
-- boss's Celestial mode and Fury.
local function damageDealtScale(fighter: Fighter): number
	return fighter.rushDamage
		* (1 + strengthOf(fighter, "Might"))
		* (1 - strengthOf(fighter, "Weaken"))
		* (1 - (fighter.trim or 0))
		* (1 - (fighter.doses or 0) * (fighter.doseCut or 0))
		* (1 - (fighter.bowed or 0))
		* (1 - (fighter.soulCut or 0))
		* (1 - strengthOf(fighter, "Despair"))
end

-- What the damage the fighter takes is multiplied by: Guard, Armor break, Moonless, Flattened and
-- Time stop, and a hero's defense (gear and the pet's passive, capped: HeroStats.sheet).
local function damageTakenScale(fighter: Fighter): number
	return (if fighter.humbled then 1 + WorldBossConfig.HUMBLED else 1)
		* (fighter.guildTimes or 1)
		* (if fighter.venting then 1 + RAID.VENT_TAKEN else 1)
		* (if fighter.emperor then fighter.emperor.taken elseif fighter.staged then fighter.staged.taken else 1)
		* (1 - strengthOf(fighter, "Guard"))
		* (1 + strengthOf(fighter, "ArmorBreak"))
		* (1 + strengthOf(fighter, "Moonless"))
		* (1 + strengthOf(fighter, "Flattened"))
		* (1 + strengthOf(fighter, "TimeStop"))
		* (1 - fighter.damageCut)
end

-- How fast the fighter's attack timer runs: Haste, Slow and Flattened, a hero's passives, and a
-- Boss Rush boss's Celestial mode and Fury.
local function attackRate(battle: Battle, fighter: Fighter): number
	return fighter.rushSpeed
		* (1 + strengthOf(fighter, "Haste"))
		* math.max(0, 1 - strengthOf(fighter, "Slow"))
		* math.max(0, 1 - strengthOf(fighter, "Flattened"))
		* PassiveRunner.speedScale(battle, fighter)
end

-- Tells the screen whether the fighter has a Shield (the effect, a force bubble or a pet's shield),
-- when that changes.
local function syncShield(fighter: Fighter, events: { BattleEvent })
	local up = fighter.alive and (fighter.statuses.Shield ~= nil or fighter.barrier > 0 or #fighter.shields > 0)
	if up ~= fighter.shieldShown then
		fighter.shieldShown = up
		emit(events, { kind = "Status", id = fighter.id, effect = "Shield", active = up })
	end
end

-- How a status effect is given (all optional): how long (its usual time if left out), how strong
-- (its usual strength), who gives it, and for Burn, Poison and Bleed the attack they go by (the
-- giver's if left out; the pet gives its own). `force` holds a boss too (Emperor God's broken ring).
type StatusOptions = {
	force: boolean?,
	seconds: number?,
	strength: number?,
	source: Fighter?,
	attack: number?,
}

local TICKING: { [Effect]: boolean } = { Burn = true, Poison = true, Bleed = true, Regen = true }

-- Gives the fighter a status effect. The same effect again starts its timer over (never shorter than
-- what's left) and keeps the stronger of the two. Returns whether it took (a fallen fighter gets
-- none).
local function applyStatus(target: Fighter, effect: Effect, events: { BattleEvent }, options: StatusOptions?): boolean
	if not target.alive or target.dust then
		return false
	end
	local definition = StatusEffects.DEFINITIONS[effect]
	local given: StatusOptions = options or {}
	if target.staged and given.source and StagedBosses.ducking(target, given.source) then
		return false
	end
	if PassiveRunner.immune(target, effect) then
		PassiveRunner.resisted(target, events)
		-- A hero's passive shrugs it off (Jugg Titan can't be held, Dr Demise takes no debuffs).
		emit(events, { kind = "Resist", id = target.id })
		return false
	end
	local seconds = (given.seconds or definition.seconds) * PassiveRunner.holdScale(target, effect)
	if seconds <= 0 then
		return false
	end
	local bounce = target.bounceBack
	if (effect == "Stun" or effect == "Freeze") and bounce and not bounce.spent and bounce.owner.alive then
		bounce.spent = true
		emit(events, { kind = "FighterProc", source = bounce.owner.id, target = target.id, cue = "Bounce" })
		emit(events, { kind = "Resist", id = target.id })
		return false
	end
	if StatusEffects.HOLDS[effect] and isBoss(target) and not given.force then
		-- A boss resists a hold: its special comes that much later (never more than one full
		-- cooldown away). Time stop's extra damage taken still lands; Freeze and Stun do nothing else.
		local enemy = EnemyDefinitions[target.defId]
		local special = if enemy then enemy.special else nil
		if special then
			local parted = target.emperor or target.staged
			local cooldown = if parted then parted.cooldown else special.cooldown
			target.specialTimer = math.min(target.specialTimer + seconds, cooldown)
		end
		emit(events, { kind = "Resist", id = target.id })
		if effect ~= "TimeStop" then
			return false
		end
	end
	local strength = given.strength or definition.strength
	local source = given.source
	if effect == "Shield" then
		-- A passive can make the Shields a hero gives stronger (Invisible Hero's), and Hex weaker.
		strength *= (1 + PassiveRunner.shieldPower(source)) * healScale(target)
	end
	local attack = given.attack or (if source then source.attack else 0)
	local value = strength
	if effect == "Burn" or effect == "Bleed" then
		value = math.max(1, math.round(attack * strength))
	elseif effect == "Poison" then
		value = target.maxHp * strength
		if attack > 0 then
			value = math.min(value, attack * StatusEffects.POISON_CAP)
		end
		value = math.max(1, math.round(value))
	elseif effect == "Regen" or effect == "Shield" then
		value = math.max(1, math.round(target.maxHp * strength))
	end
	target.statusSequence += 1
	local current = target.statuses[effect]
	if current then
		current.applied = target.statusSequence
		current.timer = math.max(current.timer, seconds)
		if value > current.value then
			current.value = value
			current.source = source
		end
	else
		target.statuses[effect] = {
			applied = target.statusSequence,
			timer = seconds,
			value = value,
			source = source,
			tick = StatusEffects.TICK,
		}
	end
	-- The Stun event first: the screen's ultimates go by it to tell which enemies a stun reaches.
	if effect == "Stun" and current == nil then
		emit(events, { kind = "Stun", id = target.id, active = true })
	end
	if effect == "Shield" then
		syncShield(target, events)
	else
		emit(events, { kind = "Status", id = target.id, effect = effect, active = true })
	end
	return true
end

-- The fighter is drawn at `scale` for `seconds`, or until `effect` ends. Galaxus has a size of his own
-- (his Titan Form).
local function resize(fighter: Fighter, effect: Effect, scale: number, seconds: number, events: { BattleEvent })
	if not fighter.alive or fighter.defId == "Galaxus" then
		return
	end
	fighter.sized = { scale = scale, timer = seconds, effect = effect }
	emit(events, { kind = "Grow", id = fighter.id, scale = drawnScale(fighter) })
end

local function unsize(fighter: Fighter, events: { BattleEvent })
	if fighter.sized then
		fighter.sized = nil
		emit(events, { kind = "Grow", id = fighter.id, scale = drawnScale(fighter) })
	end
end

-- The fighter grows for good (Passives' Grow): `value` of its first max HP more, up to `max` in all, and
-- that much HP with it.
local function grow(fighter: Fighter, value: number, max: number, events: { BattleEvent })
	local grown = fighter.grown or { base = fighter.maxHp, share = 0 }
	if not fighter.alive or grown.share >= max - TIMER_DONE then
		return
	end
	grown.share = math.min(max, grown.share + value)
	fighter.grown = grown
	local maxHp = math.round(grown.base * (1 + grown.share))
	fighter.hp += maxHp - fighter.maxHp
	fighter.maxHp = maxHp
	emit(events, { kind = "Grow", id = fighter.id, scale = drawnScale(fighter), hp = fighter.hp, maxHp = maxHp })
end

-- Takes the effect off the fighter.
local function endStatus(fighter: Fighter, effect: Effect, events: { BattleEvent })
	if fighter.statuses[effect] == nil then
		return
	end
	fighter.statuses[effect] = nil
	if effect == "Shield" then
		syncShield(fighter, events)
	else
		emit(events, { kind = "Status", id = fighter.id, effect = effect, active = false })
	end
	if effect == "Stun" and fighter.alive then
		emit(events, { kind = "Stun", id = fighter.id, active = false })
	end
end

-- Active heroes, front slot first. Dust still counts for defeat and revival checks.
local function livingHeroes(battle: Battle): { Fighter }
	local heroes = {}
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" and fighter.alive and not fighter.dust then
			table.insert(heroes, fighter)
		end
	end
	return heroes
end

-- The hero ids of a team, for its team-ups (TeamUps).
local function teamIds(team: { TeamMember }): { string }
	local ids = {}
	for _, member in team do
		table.insert(ids, member.id)
	end
	return ids
end

local function spawnTeam(battle: Battle)
	-- What the arena's weekly rule gives a hero it's for, on top of its finished stats: a stat's cap doesn't hold
	-- it back, and both teams get it.
	local function applyWeek(hero: Fighter, week: BattleTypes.WeekRule)
		local with = week.teamWith == nil
		for _, member in battle.team do
			with = with or HeroDefinitions[member.id].role == week.teamWith
		end
		if not with or (week.origin and hero.origin ~= week.origin) or (week.teamUps and hero.teamUp == nil) then
			return
		end
		hero.energyRate *= 1 + (week.energy or 0)
		hero.attack *= 1 + (week.damage or 0)
		hero.special *= 1 + (week.special or 0)
		hero.critChance += week.critChance or 0
		hero.lifesteal += week.lifesteal or 0
		hero.healing = week.healing
		hero.maxHp = math.round(hero.maxHp * (1 + (week.maxHp or 0)))
		hero.hp = hero.maxHp
		if week.shield then
			applyStatus(hero, "Shield", battle.queued, { strength = week.shield, seconds = WEEK_SHIELD_SECONDS })
		end
	end

	local pet = battle.pet
	local passive = if pet then pet.passive else nil
	local totalAttack = 0
	local ids = teamIds(battle.team)
	for _, member in battle.team do
		assert(HeroDefinitions[member.id], `Unknown hero id "{member.id}" in the team`)
		-- Each hero stands in its own place; an open place stays empty (TeamSlots).
		local slot = member.slot
		-- The hero's stat sheet: its gear, the pet's passive and its team-up add to every stat, each
		-- capped, and what's past a cap gives some ATK or HP (HeroStats.sheet, the STATS panel).
		local gear = member.gear
		local bonus = HeroStats.addBonuses(gear :: any, passive :: any, TeamUps.bonus(ids, member.id))
		local sheet = HeroStats.sheet(member.id, member.level, member.grade, bonus, member.ascended)
		local stats = HeroStats.stats(member.id, member.level, member.grade, bonus, member.ascended)
		-- The stand-in boost on top of the levels, until balancing (see BattleConfig).
		local power = BattleConfig.TEST_TEAM_POWER
		-- The pet's skill goes by the team's attack before its passive and the team-ups.
		totalAttack += HeroStats.stats(member.id, member.level, member.grade, gear, member.ascended).attack * power
		local x = BattleConfig.HERO_HOME_X[slot]
		local hero = addFighter(battle, "Hero", member.id, slot, x, x, stats, power, power)
		hero.level = member.level
		hero.ownerId = member.ownerId
		hero.ascended = member.ascended
		hero.skin = member.skin
		hero.idle = member.idle
		hero.origin = HeroDefinitions[member.id].origin
		hero.energy = BattleConfig.ENERGY_START
		-- Attacks sped up charge as much energy each, so they charge ultimates faster.
		hero.chargeInterval = HeroDefinitions[member.id].stats.attackInterval
		hero.energyRate = 1 + sheet.energyGain.value
		hero.damageCut = sheet.defense.value
		hero.critDamage = sheet.critDamage.value
		hero.special = sheet.special.value
		hero.lifesteal = sheet.lifesteal.value
		hero.dodge = sheet.dodge.value
		-- Its passive, its gear's and its team-up's, and the stats their "Always" blocks give. A TEST
		-- LAB ally that idles has none.
		if not member.idle then
			local teamUp = TeamUps.activeFor(ids, member.id)
			hero.teamUp = if teamUp then teamUp.id else nil
			PassiveRunner.setup(hero, member.pieces, teamUp)
		end
		-- Its pieces' abilities, each on a full cooldown, weapon first.
		for _, piece in if member.idle then {} else member.pieces or {} do
			local definition = GearDefinitions[piece.gearId]
			local ability = if definition then definition.ability else nil
			if definition and ability then
				table.insert(hero.abilities, {
					slot = definition.slot,
					gearId = piece.gearId,
					cooldown = ability.cooldown,
					effects = Passives.scaledEffects(ability.effects, GearStats.strength(piece.quality)),
					timer = ability.cooldown,
					requested = false,
					shownSeconds = -1,
					shownRunning = nil,
				})
			end
		end
		table.sort(hero.abilities, function(a, b)
			return SLOT_ORDER[a.slot] < SLOT_ORDER[b.slot]
		end)
		if battle.health then
			hero.maxHp = math.round(hero.maxHp * battle.health)
			hero.hp = hero.maxHp
		end
		if battle.week then
			applyWeek(hero, battle.week)
		end
	end
	if pet then
		pet.attack = if #battle.team > 0 then totalAttack / #battle.team else 0
	end
	PassiveRunner.battleStart(battle)
end

-- The place in the enemies' line of the enemy that arrives `order`th, out of `count`
-- (BattleConfig.ENEMY_HOME_X), evenly squeezed between its first and last when there are more
-- enemies than places.
local function enemyHomeX(order: number, count: number): number
	local homes = BattleConfig.ENEMY_HOME_X
	if count <= #homes then
		return homes[order]
	end
	local front, back = homes[1], homes[#homes]
	return front + (order - 1) * (back - front) / (count - 1)
end

-- Keep the last known HP at the start of the rewind window and every
-- change since. Cut-ins and wave breaks don't advance battle.elapsed.
local function rememberHp(battle: Battle)
	local history = battle.history
	if not history then
		return
	end
	local cutoff = battle.elapsed - history.seconds + TIMER_DONE
	for hero, changes in history.samples do
		local last = changes[#changes]
		if last.hp ~= hero.hp then
			if last.time == battle.elapsed then
				last.hp = hero.hp
			else
				table.insert(changes, { time = battle.elapsed, hp = hero.hp })
			end
		end
		while #changes > 1 and changes[2].time <= cutoff do
			table.remove(changes, 1)
		end
	end
end

local function rewindTeam(battle: Battle, seconds: number, events: { BattleEvent })
	local history = battle.history
	if not history then
		return
	end
	local cutoff = battle.elapsed - seconds + TIMER_DONE
	-- Emit in formation order even if several heroes come back together.
	for _, hero in battle.fighters do
		local changes = history.samples[hero]
		if not changes then
			continue
		end
		local prior = changes[1].hp
		for i = 2, #changes do
			if changes[i].time > cutoff then
				break
			end
			prior = changes[i].hp
		end
		if not hero.alive then
			-- Down at both ends, but revived and felled again inside the window.
			if prior == 0 then
				for i = #changes, 1, -1 do
					if changes[i].time <= cutoff then
						break
					end
					if changes[i].hp > 0 then
						prior = changes[i].hp
						break
					end
				end
			end
			if prior > 0 then
				PassiveRunner.reviveHero(battle, hero, prior / hero.maxHp, events)
			end
		elseif prior > hero.hp and canHeal(hero) then
			hero.hp = math.min(hero.hp + math.round((prior - hero.hp) * healScale(hero)), hero.maxHp)
			emit(events, { kind = "Heal", id = hero.id, hp = hero.hp, revived = false, x = hero.x })
		end
	end
end

local function leaveSanctuary(fighter: Fighter, events: { BattleEvent })
	local refuge = fighter.sanctuary
	if refuge then
		fighter.sanctuary = nil
		if refuge.quiet then
			return
		end
		emit(events, { kind = "FighterProc", source = refuge.owner.id, target = fighter.id, cue = "PortalReturn" })
	end
end

-- The enemies of a wave, or of a stage's round, front first, and an Infinite boss wave's boss.
-- Infinite picks them at random the first time it's asked for a wave, and keeps them for its start.
local function comingWave(battle: Battle, wave: number): ({ string }, string?)
	if battle.plan then
		return battle.plan.rounds[wave] or {}, nil
	elseif battle.lab or battle.rival then
		return {}, nil
	end
	local coming = battle.coming
	if coming and coming.wave == wave then
		return coming.enemies, coming.boss
	end
	local enemies, boss = Waves.enemiesFor(wave, battle.rng)
	battle.coming = { wave = wave, enemies = enemies, boss = boss }
	return enemies, boss
end

-- Drops what was still to land. With `carry` (the battle goes on with another wave), a blast that
-- carries over waits for that wave.
local function dropBlasts(battle: Battle, carry: boolean)
	local kept = {}
	for _, blast in battle.blasts do
		if carry and blast.fuse then
			table.insert(kept, blast)
		elseif carry and blast.carries then
			-- (One that already missed a whole wave falls as soon as this one stands.)
			blast.timer = if blast.waits then 0 else CARRY_DELAY
			blast.waits = CARRY_WAIT
			table.insert(kept, blast)
		end
	end
	battle.blasts = kept
end

local function startWave(battle: Battle, wave: number, events: { BattleEvent })
	battle.rangeEffects = nil
	battle.planted = nil
	-- What carries over was kept when the last wave ended.
	for i = #battle.blasts, 1, -1 do
		if battle.blasts[i].waits == nil and not battle.blasts[i].fuse then
			table.remove(battle.blasts, i)
		end
	end
	for _, fighter in battle.fighters do
		if battle.rival and fighter.side == "Enemy" then
			continue
		end
		fighter.kineticHits = nil
		fighter.mirageGuard = nil
		fighter.mirrorSigil = nil
		fighter.bounceBack = nil
		fighter.busyUntil = nil
		fighter.cover = nil
		unsize(fighter, events)
		leaveSanctuary(fighter, events)
	end
	-- Drop the enemies that fell in the last wave; fallen heroes stay until they're revived.
	local kept = {}
	for _, fighter in battle.fighters do
		if battle.rival or fighter.side == "Hero" or fighter.alive then
			table.insert(kept, fighter)
		end
	end
	battle.fighters = kept
	local window = 0
	for _, member in battle.team do
		window = math.max(window, HeroStats.ultimateOf(member.id, member.ascended).rewind or 0)
	end
	battle.history = nil
	if window > 0 then
		local samples = {}
		for _, hero in kept do
			if hero.side == "Hero" then
				samples[hero] = { { time = battle.elapsed, hp = hero.hp } }
			end
		end
		battle.history = { seconds = window, samples = samples }
	end
	battle.wave = wave
	battle.phase = "Fighting"
	if battle.rival then
		PassiveRunner.waveStart(battle, events)
		return
	end
	-- Infinite: the revives start again at each new checkpoint reached.
	if battle.plan == nil then
		local checkpoint = Waves.checkpointFor(wave)
		if checkpoint ~= battle.reviveCheckpoint then
			battle.reviveCheckpoint = checkpoint
			battle.revives = 0
		end
	end
	-- Infinite's enemies are picked by now, so the boss wave's cut-in can name its boss.
	local plan, lab = battle.plan, battle.lab
	local enemyIds, bossId = comingWave(battle, wave)
	battle.coming = nil
	emit(events, { kind = "WaveStart", wave = wave, boss = bossId, coming = (comingWave(battle, wave + 1)) })

	-- A fresh start for every hero's rhythm, so they don't all go at the first enemy together.
	for _, fighter in battle.fighters do
		fighter.cooldown = randomCooldown(battle, fighter)
	end

	if lab then
		-- The TEST LAB's dummies, already in their places, with HP by the heroes' attack.
		local definition = EnemyDefinitions[LAB_DUMMY]
		local attack = 0
		local heroes = livingHeroes(battle)
		for _, hero in heroes do
			attack += hero.attack
		end
		attack = if #heroes > 0 then attack / #heroes else 1
		local hpScale = math.max(1, attack * LAB_DUMMY_HITS) / definition.stats.maxHp
		for order = 1, lab.dummies do
			local homeX = enemyHomeX(order, lab.dummies)
			local fighter = addFighter(battle, "Enemy", LAB_DUMMY, order, homeX, homeX, definition.stats, hpScale, 0)
			fighter.origin = definition.origin
			emit(events, { kind = "Spawn", fighter = info(fighter) })
		end
		PassiveRunner.waveStart(battle, events)
		return
	end

	local hpScale, attackScale = Waves.statScale(wave)
	if plan then
		hpScale, attackScale = plan.hpScale, plan.attackScale
		-- A Boss Rush boss has its own (BossRushRules.plan).
		local roundScale = if plan.roundScales then plan.roundScales[wave] else nil
		if roundScale then
			hpScale, attackScale = roundScale.hp, roundScale.attack
		end
	end
	-- A Boss Rush boss starts plain: no Celestial mode or Fury yet.
	battle.originBoss = nil
	battle.raid = nil
	battle.world = nil
	battle.rush = if plan and plan.rush then { celestial = false, fury = 0, seconds = 0 } else nil
	for order, enemyId in enemyIds do
		local definition = EnemyDefinitions[enemyId]
		assert(definition, `Unknown enemy id "{enemyId}" in wave {wave}`)
		local homeX = enemyHomeX(order, #enemyIds)
		local x = homeX + BattleConfig.ENEMY_ENTER_DISTANCE
		local fighter = addFighter(battle, "Enemy", enemyId, order, x, homeX, definition.stats, hpScale, attackScale)
		fighter.origin = definition.origin
		if battle.opening then
			-- A single opening opponent scaled to the selected squad, including duplicate grades.
			local total = 0
			for _, member in battle.fighters do
				if member.side == "Hero" then
					total += member.attack
				end
			end
			fighter.maxHp = math.max(1, math.round(total * TutorialConfig.BOSS_HP_PER_TEAM_ATTACK))
			fighter.attack = definition.stats.attack * TutorialConfig.BOSS_ATTACK_SCALE
			fighter.hp = fighter.maxHp
		end
		if plan and plan.originBoss == enemyId then
			battle.originBoss = fighter
			fighter.originFight = {
				view = { twisted = false, rings = 0, evolution = 0, resistance = "", sleeping = false, fury = 0 },
				nextPulse = 0,
				ultDamage = 0,
				otherDamage = 0,
				spawnClones = false,
			}
		end
		-- (The guild boss fights with a raid boss's kit on the World Boss's shared HP.)
		local shared = plan ~= nil and plan.worldBoss == enemyId and StagedBosses.has(enemyId)
		if plan and (plan.raidBoss == enemyId or shared) then
			battle.raid = {
				boss = fighter,
				view = {
					twisted = false,
					fury = 0,
					fakes = 0,
					lock = 0,
					climb = 0,
					overheated = false,
					stone = 1,
					dust = {},
					part = 1,
					tribute = 0,
					seals = 0,
					open = false,
					lit = 0,
				},
				fakes = {},
				fakeHits = {},
				swapAt = math.huge,
				reformAt = math.huge,
				spawnFakes = false,
				dealt = {},
				lock = nil,
				bolts = 0,
				pickAt = 0,
				heatAt = math.huge,
				heatUntil = 0,
				ruins = {},
				dust = {},
				dustUntil = 0,
				retortReady = {},
				pillars = {},
			}
			if enemyId == "EmperorGodBoss" then
				fighter.emperor = {
					still = false,
					safeUntil = 0,
					line = EMPEROR.LINES[1],
					taken = 1,
					clock = "Own",
					cooldown = if definition.special then definition.special.cooldown else 0,
					sealHits = 0,
					openUntil = math.huge,
					reformAt = math.huge,
					lightAt = math.huge,
					heldUntil = 0,
					judging = false,
					aim = nil,
					counted = {},
				}
			end
			StagedBosses.start(
				battle,
				battle.raid,
				if definition.special then definition.special.cooldown else 0,
				if shared then plan.teamDps or WorldBossConfig.TEAM_DPS_AT_30K else nil
			)
		end
		if plan and plan.worldBoss == enemyId then
			-- The shared pool: his HP for the window, and what's left of it.
			local maxHp = plan.worldMaxHp or fighter.maxHp
			fighter.maxHp = maxHp
			fighter.hp = math.clamp(plan.worldHp or maxHp, 1, maxHp)
			fighter.guildTimes = plan.guildTimes
			battle.world = {
				boss = fighter,
				view = {
					ramp = 1,
					twisted = false,
					dealt = 0,
					judgement = -1,
					judgementLeft = 0,
					humbled = false,
					level = plan.guildLevel,
				},
				unsent = 0,
				teamDps = plan.teamDps or WorldBossConfig.TEAM_DPS_AT_30K,
				twin = nil,
				twinTimer = 0,
				stars = {},
				judgementTimer = 0,
				judgementFill = 0,
				judgementNeed = 0,
				nextJudgement = WorldBossConfig.TWIST_AT,
				tellTimer = 0,
				told = true,
				ending = nil,
			}
		end
		local special = definition.special
		if special then
			fighter.specialTimer = special.first or special.cooldown
		end
		emit(events, { kind = "Spawn", fighter = info(fighter) })
	end
	PassiveRunner.waveStart(battle, events)
end

local function anyAlive(battle: Battle, side: Side): boolean
	for _, fighter in battle.fighters do
		if fighter.alive and fighter.side == side then
			return true
		end
	end
	return false
end

-- Whether the fighter is in the fight: heroes always are, enemies once they've run in to their
-- place. Only fighters in the fight attack and can be attacked.
local function inFight(fighter: Fighter): boolean
	return fighter.alive and fighter.action ~= "Entering"
end

-- The opponent in the fight closest to the fighter. That's usually the front of the other line,
-- or an opponent that has just dashed in. An opponent with Taunt comes first: the closest of those.
-- A hero's passive can pick another (the enemy with the least or most HP), and can keep enemies off
-- a hero while another stands (PassiveRunner).
local function nearestOpponent(battle: Battle, fighter: Fighter): Fighter?
	if fighter.side == "Hero" and fighter.passive then
		local candidates = {}
		for _, other in battle.fighters do
			if other.side ~= fighter.side and inFight(other) then
				table.insert(candidates, other)
			end
		end
		local picked = PassiveRunner.pickTarget(fighter, candidates)
		if picked then
			return picked
		end
	end
	-- Mad Robot's Threat Assessment: his bolts go to his lock, unless a hero with Taunt pulls them.
	local raid = battle.raid
	local lock = if raid and raid.boss == fighter then raid.lock else nil
	if lock and inFight(lock) and not PassiveRunner.hidden(battle, lock) then
		local taunted = false
		for _, other in battle.fighters do
			if
				other.side == "Hero"
				and inFight(other)
				and other.statuses.Taunt ~= nil
				and not PassiveRunner.hidden(battle, other)
			then
				taunted = true
				break
			end
		end
		if not taunted then
			return lock
		end
	end
	-- Emperor God's Last Decree: his comets fall on a random hero, Taunt or not (tickEmperor picks).
	local aim = if fighter.emperor then fighter.emperor.aim else nil
	if aim and inFight(aim) and not PassiveRunner.hidden(battle, aim) then
		return aim
	end
	local nearest: Fighter? = nil
	local nearestGap = math.huge
	local nearestTaunts = false
	local back = not battle.rival and fighter.side == "Enemy" and EnemyDefinitions[fighter.defId].targetBack
	for _, other in battle.fighters do
		if other.side ~= fighter.side and inFight(other) and not PassiveRunner.hidden(battle, other) then
			local gap = if back then -other.slot else math.abs(other.x - fighter.x)
			local taunts = other.statuses.Taunt ~= nil
			if (taunts and not nearestTaunts) or (taunts == nearestTaunts and gap < nearestGap) then
				nearest = other
				nearestGap = gap
				nearestTaunts = taunts
			end
		end
	end
	return nearest
end

-- Living enemies an ultimate can hit: the ones that have taken their place in the line.
local function enemiesInReach(battle: Battle): { Fighter }
	local enemies = {}
	for _, fighter in battle.fighters do
		if fighter.side == "Enemy" and inFight(fighter) then
			table.insert(enemies, fighter)
		end
	end
	return enemies
end

local function isAt(fighter: Fighter, x: number): boolean
	return math.abs(x - fighter.x) <= CLOSE_ENOUGH
end

-- Moves the fighter toward x, as far as `speed` allows this tick. Returns whether it moved.
local function moveToward(fighter: Fighter, x: number, speed: number, dt: number): boolean
	local offset = x - fighter.x
	if math.abs(offset) <= CLOSE_ENOUGH then
		return false
	end
	fighter.x += math.sign(offset) * math.min(speed * dt, math.abs(offset))
	return true
end

local function gainEnergy(fighter: Fighter, amount: number, events: { BattleEvent })
	if fighter.side ~= "Hero" or not fighter.alive or fighter.idle or fighter.dust or not canGainEnergy(fighter) then
		return
	end
	local before = math.floor(fighter.energy)
	fighter.energy = math.min(fighter.energy + amount, BattleConfig.ENERGY_MAX + BattleConfig.ENERGY_RESERVE)
	local after = math.floor(fighter.energy)
	if after ~= before then
		emit(events, { kind = "Energy", id = fighter.id, energy = after })
	end
end

-- The attacker's attack times multiplier, give or take DAMAGE_SPREAD.
local function rollDamage(battle: Battle, attacker: Fighter, multiplier: number): number
	local spread = 1 + (battle.rng:NextNumber() * 2 - 1) * BattleConfig.DAMAGE_SPREAD
	return math.max(1, math.round(attacker.attack * spread * multiplier))
end

-- The damage the pet's shields on a fighter can still soak.
local function shieldTotal(fighter: Fighter): number
	local total = 0
	for _, shield in fighter.shields do
		total += shield.amount
	end
	return total
end

-- The pet's shields on the fighter soak up to `damage`, oldest first; a used-up shield is gone.
-- Returns what they soaked.
local function soakShields(fighter: Fighter, damage: number): number
	local soaked = 0
	while soaked < damage and #fighter.shields > 0 do
		local shield = fighter.shields[1]
		local taken = math.min(shield.amount, damage - soaked)
		shield.amount -= taken
		soaked += taken
		if shield.amount <= 0 then
			table.remove(fighter.shields, 1)
		end
	end
	return soaked
end

local function rangeEffects(battle: Battle)
	if not battle.rangeEffects then
		battle.rangeEffects = {
			servants = {},
			loops = {},
			fields = {},
			storms = {},
			flocks = {},
			escorts = {},
			insiders = {},
			solos = {},
			grabs = {},
			doubles = {},
			landfalls = {},
			blazes = {},
			beats = {},
			watches = {},
			blackouts = {},
			flops = {},
			walls = {},
			giveTakes = {},
			beams = {},
			rows = {},
			monoliths = {},
			fleets = {},
			tantrums = {},
			lifts = {},
		}
	end
	return battle.rangeEffects
end

-- The fighter falls: it loses its effects (the screen drops their icons with it).
local function fall(battle: Battle, fighter: Fighter, events: { BattleEvent })
	fighter.alive = false
	leaveSanctuary(fighter, events)
	fighter.mirageGuard = nil
	fighter.wired = nil
	fighter.tied = nil
	fighter.swatted = nil
	fighter.busyUntil = nil
	fighter.cover = nil
	fighter.door = nil
	local bounty = fighter.bounty
	if bounty then
		fighter.bounty = nil
		local paid = {}
		for _, ally in livingHeroes(battle) do
			if ally.id ~= bounty.source and not ally.idle and canGainEnergy(ally) then
				gainEnergy(ally, bounty.energy, events)
				table.insert(paid, ally.id)
			end
		end
		emit(events, { kind = "Bounty", source = bounty.source, target = fighter.id, active = false, paid = paid })
	end
	fighter.hp = 0
	if fighter.bifrost then
		fighter.bifrost = nil
		emit(events, { kind = "FighterProc", source = fighter.id, target = fighter.id, cue = "Unmark" })
	end
	battle.requested[fighter.id] = nil
	table.clear(fighter.statuses)
	fighter.shieldShown = false
	if fighter.titan or fighter.sized then
		fighter.titan = nil
		fighter.sized = nil
		emit(events, { kind = "Grow", id = fighter.id, scale = drawnScale(fighter) })
	end
	if fighter.gearStars and fighter.gearStars > 0 then
		fighter.gearStars = nil
		emit(events, { kind = "Stars", id = fighter.id, count = 0 })
	end
	if fighter.giantTimer > 0 then
		-- A giant who falls shrinks back as he goes down.
		fighter.giantTimer = 0
		emit(events, { kind = "Giant", id = fighter.id, active = false })
	end
	if fighter.side == "Hero" then
		battle.falls += 1
		fighter.fellAt = battle.falls
	end
	emit(events, { kind = "Death", id = fighter.id })
end

-- Only visible changes travel to the client. Timers stay on the server.
local function tellOrigin(boss: Fighter, state: OriginFight, events: { BattleEvent })
	emit(events, { kind = "OriginState", id = boss.id, state = table.clone(state.view) })
end

local function realmBurn(battle: Battle, boss: Fighter, events: { BattleEvent })
	for _, hero in livingHeroes(battle) do
		applyStatus(hero, "Burn", events, { source = boss, seconds = 5, strength = 0.25 })
	end
end

-- Trigger directly on HP loss so later strikes of the same combo see the new defense.
local function twist(battle: Battle, boss: Fighter, state: OriginFight, events: { BattleEvent })
	local view = state.view
	if view.twisted or boss.hp > boss.maxHp * 0.5 or not boss.alive then
		return
	end
	view.twisted = true
	local id = boss.defId
	if id == "Dormama" then
		realmBurn(battle, boss, events)
		state.nextPulse = battle.elapsed + 3
	elseif id == "XuWenxu" then
		view.rings = 10
		state.nextPulse = battle.elapsed + 10
	elseif id == "TheCreator" then
		state.nextPulse = battle.elapsed + 8
	elseif id == "Odin" then
		view.sleeping = true
		state.nextPulse = battle.elapsed + 4
		applyStatus(boss, "Regen", events, { source = boss, seconds = 4, strength = 0.025 })
	elseif id == "MisterWicked" then
		state.spawnClones = true
	elseif id == "ElevatedEvolusionary" then
		view.evolution = 5
		applyStatus(boss, "Shield", events, { source = boss, seconds = math.huge, strength = 0.1 })
	end
	tellOrigin(boss, state, events)
end

-- Don't append to the fighter array while an attack is iterating over it.
local function spawnClones(battle: Battle, boss: Fighter, state: OriginFight, events: { BattleEvent })
	state.spawnClones = false
	local stats = EnemyDefinitions.WickedClone.stats
	for i = 1, 2 do
		local x = boss.homeX - i * 6
		local clone = addFighter(
			battle,
			"Enemy",
			"WickedClone",
			i + 1,
			x,
			x,
			stats,
			boss.maxHp * 0.1 / stats.maxHp,
			boss.attack * 0.35 / stats.attack
		)
		clone.origin = boss.origin
		emit(events, { kind = "Spawn", fighter = info(clone) })
	end
end

-- Raids (docs/RAIDS.md, RD4): the raid boss's state goes to the screen when it changes (RaidState),
-- and each moment of his kit as a cue, with the fighters it's about (RaidCue).
local function tellRaid(raid: RaidRun, events: { BattleEvent })
	local view = table.clone(raid.view)
	view.dust = table.clone(raid.view.dust)
	view.staged = StagedBosses.copy(view.staged)
	emit(events, { kind = "RaidState", id = raid.boss.id, state = view })
end

local function raidCue(raid: RaidRun, events: { BattleEvent }, what: string, targets: { Fighter }?, name: string?)
	local ids: { number }? = nil
	if targets then
		local list = {}
		for _, fighter in targets do
			table.insert(list, fighter.id)
		end
		ids = list
	end
	emit(events, { kind = "RaidCue", id = raid.boss.id, what = what, targets = ids, name = name })
end

-- The Snap ends: the heroes come back with the HP they had.
local function dustBack(raid: RaidRun, events: { BattleEvent })
	if #raid.dust == 0 then
		return
	end
	local back = raid.dust
	raid.dust = {}
	raid.view.dust = {}
	for _, hero in back do
		hero.dust = nil
	end
	raidCue(raid, events, "DustBack", back)
	tellRaid(raid, events)
end

-- Emperor God's kit, worked out again when his part, his seals or the count change: the damage he takes
-- and which clock his ultimate runs on. No Verdict while his ring is broken; in part 3 the diamonds are
-- the clock, until all are lit.
local function emperorSet(battle: Battle, raid: RaidRun, emperor: EmperorRun)
	local view = raid.view
	emperor.taken = if view.open then 1 + EMPEROR.BROKEN_TAKEN else 1 - EMPEROR.SEAL_GUARD * view.seals
	if view.part == 1 or emperor.judging then
		emperor.clock = "Own"
	elseif view.part == 2 then
		emperor.clock = if view.seals > 0 then "Own" else "Stopped"
	else
		emperor.clock = if battle.elapsed + TIMER_DONE < emperor.heldUntil then "Stopped" else "Count"
	end
end

-- His HP reached this part's line (applyLoss stops it there): the next part starts. Nothing hurts him for
-- SWITCH seconds while its name shows. An ultimate used before the switch no longer counts after it.
local function emperorPart(battle: Battle, raid: RaidRun, emperor: EmperorRun, events: { BattleEvent })
	local boss = raid.boss
	local view = raid.view
	if not boss.alive or emperor.line <= 0 or boss.hp > math.ceil(boss.maxHp * emperor.line) then
		return
	end
	view.part += 1
	view.twisted = true
	emperor.line = EMPEROR.LINES[view.part] or 0
	emperor.still = true
	emperor.safeUntil = battle.elapsed + EMPEROR.SWITCH
	emperor.sealHits = 0
	emperor.openUntil = math.huge
	emperor.reformAt = math.huge
	view.open = false
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" then
			emperor.counted[fighter] = fighter.casts or 0
		end
	end
	if view.part == 2 then
		view.seals = EMPEROR.SEALS
		emperor.cooldown = EMPEROR.SEALED_COOLDOWN
		boss.specialTimer = math.min(boss.specialTimer, EMPEROR.SEALED_FIRST)
	else
		-- The ring is gone for good, and a Verdict still on its way with it.
		view.seals = 0
		emperor.cooldown = EMPEROR.LIGHTS * EMPEROR.LIGHT_EVERY
		view.tribute = 0
		raid.ruins = {}
		endStatus(boss, "Stun", events)
	end
	emperorSet(battle, raid, emperor)
	raidCue(raid, events, "Part")
	tellRaid(raid, events)
end

-- A hero's ultimate reached him (its first hit, or its control if it does no damage): in part 2 it breaks
-- a seal, in part 3 it puts out a lit diamond and stops the count. Once a cast.
-- `normal` is a normal attack's hit instead: SEAL_HITS of them break a seal.
local function emperorTook(
	battle: Battle,
	raid: RaidRun,
	emperor: EmperorRun,
	hero: Fighter,
	normal: boolean,
	events: { BattleEvent }
)
	if emperor.still then
		return
	end
	local boss = raid.boss
	local view = raid.view
	local now = battle.elapsed
	if normal then
		if view.seals == 0 then
			return
		end
		emperor.sealHits += 1
		if emperor.sealHits < EMPEROR.SEAL_HITS then
			return
		end
	else
		local cast = hero.casts or 0
		if emperor.counted[hero] == cast then
			return
		end
		emperor.counted[hero] = cast
	end
	if view.seals > 0 then
		view.seals -= 1
		emperor.sealHits = 0
		raidCue(raid, events, "SealBroke", { hero })
		if view.seals == 0 then
			view.open = true
			emperor.openUntil = now + EMPEROR.BROKEN_SECONDS
			emperor.reformAt = now + EMPEROR.REFORM
			raidCue(raid, events, "RingBroke")
			applyStatus(boss, "Stun", events, { seconds = EMPEROR.BROKEN_STUN, force = true })
		end
	elseif view.lit > 0 and not emperor.judging then
		view.lit -= 1
		-- The stops don't add up: a second one only moves the end of the first.
		local untilTime = now + EMPEROR.HOLD
		emperor.lightAt += untilTime - math.max(emperor.heldUntil, now)
		emperor.heldUntil = untilTime
		raidCue(raid, events, "PutOut", { hero })
	else
		return
	end
	emperorSet(battle, raid, emperor)
	tellRaid(raid, events)
end

-- The raid boss reached half HP: his twist (RAIDS.md, "The four bosses"). Deceptive God's fakes step
-- out after this step (spawnFakes), as the vat clones do.
local function raidTwist(battle: Battle, raid: RaidRun, events: { BattleEvent })
	local boss = raid.boss
	local view = raid.view
	if boss.emperor then
		emperorPart(battle, raid, boss.emperor, events)
		return
	elseif boss.staged then
		StagedBosses.part(battle, raid, events)
		return
	end
	if view.twisted or boss.hp > boss.maxHp * 0.5 or not boss.alive then
		return
	end
	view.twisted = true
	local now = battle.elapsed
	local id = boss.defId
	if id == "RaidDeceptiveGod" then
		raid.spawnFakes = true
	elseif id == "RaidMadRobot" then
		-- Overload: hot for HEAT_EVERY - HEAT_SECONDS, then venting for HEAT_SECONDS (tickRaid).
		raid.heatAt = now + RAID.HEAT_EVERY - RAID.HEAT_SECONDS
		raidCue(raid, events, "Overload")
	elseif id == "RaidGauntletTitan" then
		-- The Snap: two heroes at random turn to dust, always leaving one standing.
		local standing = livingHeroes(battle)
		for _ = 1, math.min(RAID.SNAP_COUNT, #standing - 1) do
			local hero = table.remove(standing, battle.rng:NextInteger(1, #standing))
			hero.dust = true
			table.insert(raid.dust, hero)
			table.insert(view.dust, hero.id)
		end
		raid.dustUntil = now + RAID.SNAP_SECONDS
		raidCue(raid, events, "Snap", raid.dust)
	elseif id == "RaidDrDemise" then
		-- Doom Unleashed: his next Doom's Dominion comes on the faster clock (fireSpecial).
		boss.specialTimer = math.min(boss.specialTimer, RAID.UNLEASHED_COOLDOWN)
		raidCue(raid, events, "Unleashed")
	end
	tellRaid(raid, events)
end

-- Fighters jump to their places (Deceptive God and his fakes); the screen moves them there.
local function placeAt(fighter: Fighter, x: number, events: { BattleEvent })
	fighter.homeX = x
	fighter.x = x
	emit(events, { kind = "Move", id = fighter.id, x = math.round(x * 10) / 10 })
end

-- Which One Is Real?: two fakes with his look, his HP shown and half his attack step out in a row
-- with him, the real one at a random place among them.
local function spawnFakes(battle: Battle, raid: RaidRun, events: { BattleEvent })
	raid.spawnFakes = false
	local boss = raid.boss
	if not boss.alive then
		return
	end
	local stats = EnemyDefinitions.RaidDeceptiveFake.stats
	local count = RAID.FAKES + 1
	local places = {}
	for order = 1, count do
		table.insert(places, enemyHomeX(order, count))
	end
	placeAt(boss, table.remove(places, battle.rng:NextInteger(1, #places)), events)
	local made = {}
	for index, x in places do
		local fake = addFighter(
			battle,
			"Enemy",
			"RaidDeceptiveFake",
			index + 1,
			x,
			x,
			stats,
			boss.maxHp / stats.maxHp,
			boss.attack * RAID.FAKE_ATTACK / stats.attack
		)
		fake.hp = boss.hp
		fake.origin = boss.origin
		fake.critChance = boss.critChance
		fake.raidFake = true
		fake.rushDamage, fake.rushSpeed = boss.rushDamage, boss.rushSpeed
		raid.fakeHits[fake] = 0
		table.insert(raid.fakes, fake)
		table.insert(made, fake)
		emit(events, { kind = "Spawn", fighter = info(fake) })
	end
	raid.swapAt = battle.elapsed + RAID.SWAP_EVERY
	raid.view.fakes = #raid.fakes
	raidCue(raid, events, "Fakes", made)
	tellRaid(raid, events)
end

-- He and the fakes still standing trade places.
local function swapPlaces(battle: Battle, raid: RaidRun, events: { BattleEvent })
	local group = { raid.boss }
	for _, fake in raid.fakes do
		if fake.alive then
			table.insert(group, fake)
		end
	end
	if #group < 2 then
		return
	end
	local places = {}
	for _, fighter in group do
		table.insert(places, fighter.homeX)
	end
	-- A single cycle guarantees that nobody stays in the same place.
	for i = #places, 2, -1 do
		local j = battle.rng:NextInteger(1, i - 1)
		places[i], places[j] = places[j], places[i]
	end
	for index, fighter in group do
		placeAt(fighter, places[index], events)
	end
	raidCue(raid, events, "Swap", group)
end

-- A hit on a fake: it takes no damage, and breaks after FAKE_HITS hits or at once when an ultimate
-- reaches it (a status tick doesn't count). When the second breaks, the illusion snaps back on him:
-- his Rift of Lies comes SNAPBACK seconds later, and new fakes step out REFORM seconds after.
local function fakeHit(
	battle: Battle,
	raid: RaidRun,
	fake: Fighter,
	events: { BattleEvent },
	sourceId: number,
	crit: boolean,
	ultimate: boolean,
	pet: boolean?,
	status: Effect?,
	passive: boolean?
): number
	emit(events, {
		kind = "Hit",
		source = sourceId,
		target = fake.id,
		damage = 0,
		crit = crit,
		hp = fake.hp,
		ultimate = ultimate,
		pet = pet,
		status = status,
		passive = passive,
	})
	if status or not fake.alive or (not ultimate and (passive or pet)) then
		return 0
	end
	local hits = (raid.fakeHits[fake] or 0) + 1
	raid.fakeHits[fake] = hits
	if not ultimate and hits < RAID.FAKE_HITS then
		return 0
	end
	fall(battle, fake, events)
	raidCue(raid, events, "FakeBroke", { fake })
	local standing = 0
	for _, other in raid.fakes do
		if other.alive then
			standing += 1
		end
	end
	raid.view.fakes = standing
	if standing == 0 then
		raid.fakes = {}
		raid.fakeHits = {}
		raid.swapAt = math.huge
		raid.boss.specialTimer += RAID.SNAPBACK
		raid.reformAt = battle.elapsed + RAID.REFORM
		raidCue(raid, events, "Snapback")
	end
	tellRaid(raid, events)
	return 0
end

-- Damage on the raid boss from a hero: Mad Robot notes it (Threat Assessment), Dr Demise answers each of
-- its ultimates that hits him (Doom's Retort: a pillar on the caster RETORT_DELAY later), and Emperor
-- God's seals and diamonds count it (`extra`: a pet's or a passive's hit, which never does).
local function raidTook(
	battle: Battle,
	raid: RaidRun,
	sourceId: number,
	lost: number,
	ultimate: boolean,
	status: Effect?,
	extra: boolean,
	events: { BattleEvent }
)
	if sourceId == raid.boss.id then
		return
	end
	local hero: Fighter? = nil
	for _, fighter in battle.fighters do
		if fighter.id == sourceId then
			hero = if fighter.side == "Hero" then fighter else nil
			break
		end
	end
	if raid.boss.staged then
		StagedBosses.took(battle, raid, hero, lost, ultimate, not status and not extra, events)
		return
	end
	if hero == nil then
		return
	end
	local id = raid.boss.defId
	local emperor = raid.boss.emperor
	if emperor then
		if not status and not extra then
			emperorTook(battle, raid, emperor, hero, not ultimate, events)
		end
	elseif id == "RaidMadRobot" and lost > 0 then
		table.insert(raid.dealt, { time = battle.elapsed, hero = hero, amount = lost })
	elseif
		id == "RaidDrDemise"
		and not status
		and ultimate
		and hero.alive
		and battle.elapsed + TIMER_DONE >= (raid.retortReady[hero] or 0)
	then
		raid.retortReady[hero] = battle.elapsed + RAID.RETORT_EVERY
		table.insert(raid.pillars, { hero = hero, at = battle.elapsed + RAID.RETORT_DELAY })
		raidCue(raid, events, "Retort", { hero })
	end
end

local ringReturn: (Battle, Fighter, Fighter, { BattleEvent }) -> ()

-- A World Boss fight's damage: what the boss or his Star Twin lost counts for him (on the shared
-- HP, for BattleService to send, and in an open JUDGEMENT bar). The twin's damage comes off his HP
-- too, never more than he has left; it can fell him.
local function worldTook(battle: Battle, world: WorldRun, target: Fighter, lost: number, events: { BattleEvent })
	local boss = world.boss
	local counted = lost
	if target ~= boss then
		if not boss.alive then
			return
		end
		counted = math.min(lost, boss.hp)
		boss.hp -= counted
		emit(events, { kind = "WorldHp", id = boss.id, hp = boss.hp, maxHp = boss.maxHp })
		if boss.hp <= 0 then
			fall(battle, boss, events)
		end
	end
	if counted <= 0 then
		return
	end
	world.unsent += counted
	world.view.dealt += counted
	if world.judgementTimer > 0 then
		world.judgementFill += counted
	end
	world.told = false
end

-- The target loses `damage` HP, all that changes it already counted: a Hit event, then its fall or
-- the energy the damage charges. Undying keeps it at 1 HP, and so does admin mode's UNKILLABLE for
-- heroes; a hero's passive may save it from falling (PassiveRunner.wouldFall). `passive` marks a
-- passive's hit, for the screen. Returns the HP it lost.
-- A duel reuses the hero rules from each side's point of view. Flipping is
-- synchronous and involutive. References held by passives, casts and projectiles
-- keep pointing at the same live fighters. No PvE wave or rewards run here.
function BattleSim.flipDuel(battle: Battle)
	for _, unit in battle.fighters do
		unit.side = if unit.side == "Hero" then "Enemy" else "Hero"
		unit.x = BattleConfig.ARENA_WIDTH - unit.x
		unit.homeX = BattleConfig.ARENA_WIDTH - unit.homeX
	end
end

-- A charged enemy fell (Ultimate.discharge): a moment later its charge jumps to the others.
local DISCHARGE_DELAY = 0.12
local function discharge(battle: Battle, fallen: Fighter)
	local charged = fallen.charged
	fallen.charged = nil
	if charged and battle.elapsed < charged.untilTime then
		table.insert(
			battle.blasts,
			{ hero = charged.source, timer = DISCHARGE_DELAY, power = charged.power, discharge = fallen }
		)
	end
end

-- Notes what a hero's damage took from an enemy (in a duel, from a hero of the other side).
local function noteTaken(target: Fighter, sourceId: number, lost: number)
	if lost <= 0 then
		return
	end
	local taken = target.takenFrom
	if taken == nil then
		taken = {}
		target.takenFrom = taken
	end
	local list = taken :: { [number]: number }
	list[sourceId] = (list[sourceId] or 0) + lost
end

-- The guild boss's HP at this level is gone: he stands up again a level higher, and what's over goes on into it. Returns
-- the damage left for his new HP.
local function riseGuildBoss(battle: Battle, world: WorldRun, sourceId: number, damage: number, events: { BattleEvent })
	local boss, view = world.boss, world.view
	while damage >= boss.hp do
		damage -= boss.hp
		noteTaken(boss, sourceId, boss.hp)
		worldTook(battle, world, boss, boss.hp, events)
		view.level = (view.level or 1) + 1
		boss.maxHp = GuildRules.bossHp(view.level :: number)
		boss.hp = boss.maxHp
	end
	emit(events, { kind = "WorldHp", id = boss.id, hp = boss.hp, maxHp = boss.maxHp, level = view.level })
	return damage
end

local function applyLoss(
	battle: Battle,
	target: Fighter,
	damage: number,
	events: { BattleEvent },
	sourceId: number,
	crit: boolean,
	ultimate: boolean,
	matchup: Origins.Matchup?,
	pet: boolean?,
	status: Effect?,
	passive: boolean?,
	arrives: boolean?
): number
	local defender = battle.rival
	if defender and target.side == "Enemy" then
		-- Death prevention, damage energy, revival and ally falls belong to the
		-- defender, kill triggers to the attacker.
		local alive = target.alive
		local had = target.statuses
		if damage >= target.hp then
			had = table.clone(had)
		end
		BattleSim.flipDuel(battle)
		local lost =
			applyLoss(defender, target, damage, events, sourceId, crit, ultimate, matchup, pet, status, passive)
		BattleSim.flipDuel(battle)
		if alive and not target.alive then
			PassiveRunner.fell(battle, target, sourceId, had, events, ultimate)
			discharge(battle, target)
		elseif alive and lost > 0 then
			PassiveRunner.enemyHurt(battle, target, events)
		end
		return lost
	end
	if target.dust then
		return 0
	end
	if target.kineticHits then
		damage = 0
	end
	if target.side == "Hero" and not status then
		-- (It grows with a World Boss's damage, so that ends the fight for him too.)
		local world = battle.world
		local ramp = if world then world.view.ramp - 1 else 0
		local cap = PassiveRunner.hitCap(target, 1 + ramp * WorldBossConfig.HIT_CAP_GROWTH)
		if damage > cap then
			damage = cap
			emit(events, { kind = "FighterProc", source = target.id, target = target.id, cue = "BuiltDifferent" })
		end
	end
	local lateBy = if arrives or damage <= 0 or target.side ~= "Hero" then 0 else PassiveRunner.lateBy(target)
	if lateBy > 0 then
		-- It reaches him later (Phantom). The hit itself has landed.
		PassiveRunner.putOff(target, {
			left = lateBy,
			damage = damage,
			source = sourceId,
			crit = crit,
			ultimate = ultimate,
			matchup = matchup,
			pet = pet,
			status = status,
			passive = passive,
		})
		emit(events, {
			kind = "Hit",
			source = sourceId,
			target = target.id,
			damage = 0,
			late = damage,
			crit = crit,
			hp = target.hp,
			ultimate = ultimate,
			matchup = matchup,
			pet = pet,
			status = status,
			passive = passive,
		})
		return math.min(damage, target.hp)
	end
	if battle.lab and target.side == "Enemy" then
		-- A TEST LAB dummy takes the whole hit, and a hit that would fell it fills it up again.
		local left = target.hp - damage
		target.hp = if left <= 0 then target.maxHp else left
		noteTaken(target, sourceId, damage)
		emit(events, {
			kind = "Hit",
			source = sourceId,
			target = target.id,
			damage = damage,
			crit = crit,
			hp = target.hp,
			ultimate = ultimate,
			matchup = matchup,
			pet = pet,
			status = status,
			passive = passive,
		})
		PassiveRunner.enemyHurt(battle, target, events)
		return damage
	end
	local raid = battle.raid
	if raid and target.raidFake then
		return fakeHit(battle, raid, target, events, sourceId, crit, ultimate, pet, status, passive)
	end
	local state = target.originFight
	local counter: Fighter? = nil
	if state then
		local view = state.view
		if view.sleeping then
			damage = 0
		elseif view.rings > 0 and damage > 0 and not status then
			view.rings -= 1
			damage = math.max(1, math.round(damage * 0.5))
			tellOrigin(target, state, events)
			for _, source in battle.fighters do
				if source.id == sourceId and source.side == "Hero" then
					counter = source
					break
				end
			end
		elseif view.resistance == (if ultimate then "Ultimate" else "Attack") then
			damage = math.round(damage * 0.5)
		end
	end
	local holds = target.statuses.Undying ~= nil or (battle.unkillable and target.side == "Hero")
	local floor = if holds then math.min(1, target.hp) else 0
	local opener = battle.awaitingUltimate and target.side == "Enemy"
	if opener then
		floor = math.max(floor, math.min(target.hp, math.ceil(target.maxHp * TutorialConfig.BOSS_HOLD)))
	end
	if target.staged then
		damage = StagedBosses.incoming(battle, target, sourceId, damage, crit, ultimate)
	end
	local parted = target.emperor or target.staged
	if parted then
		-- His HP stops where his next part starts, and nothing hurts him while it does.
		floor = if parted.still
			then target.hp
			else math.max(floor, math.min(math.ceil(target.maxHp * parted.line), target.hp))
	end
	local world = battle.world
	local shown: number? = nil
	if
		world
		and world.view.level
		and target == world.boss
		and battle.phase == "Fighting"
		and damage >= target.hp
		and not (parted and parted.still)
	then
		shown = damage
		damage = riseGuildBoss(battle, world, sourceId, damage, events)
	end
	local hp = math.max(target.hp - damage, floor)
	if hp <= 0 then
		hp = PassiveRunner.wouldFall(battle, target, events, sourceId) or 0
	end
	local lost = math.max(0, target.hp - hp)
	target.overkill = if hp <= 0 then math.max(0, damage - target.hp) else nil
	target.hp = hp
	if opener and hp <= floor and battle.holdFrom == nil then
		battle.holdFrom = battle.elapsed
	end
	if target.side == "Enemy" or battle.rival then
		noteTaken(target, sourceId, lost)
	end
	emit(events, {
		kind = "Hit",
		source = sourceId,
		target = target.id,
		-- The last hits before the first ultimate still show their number, not BLOCKED.
		damage = if opener then damage else shown or lost,
		crit = crit,
		hp = hp,
		ultimate = ultimate,
		matchup = matchup,
		pet = pet,
		status = status,
		passive = passive,
		arrives = arrives,
	})
	if world and lost > 0 and battle.phase == "Fighting" and (target == world.boss or target == world.twin) then
		worldTook(battle, world, target, lost, events)
	end
	if raid and target == raid.boss and battle.phase == "Fighting" then
		raidTook(battle, raid, sourceId, shown or lost, ultimate, status, (pet or passive) == true, events)
	end
	if hp <= 0 then
		-- What it had as it fell (Skull Rider's hellfire goes off for a Burning enemy).
		local had = table.clone(target.statuses)
		local active = battle.rangeEffects
		local army = active and active.army
		if active and army and target.side == "Enemy" and not isBoss(target) then
			table.insert(active.servants, { hero = army.hero, unit = target, remaining = army.lifetime, timer = 0.35 })
			emit(events, { kind = "FighterProc", source = army.hero.id, target = target.id, cue = "Shade" })
		end
		fall(battle, target, events)
		PassiveRunner.fell(battle, target, sourceId, had, events, ultimate)
		if target.side == "Enemy" then
			discharge(battle, target)
		end
	elseif lost > 0 then
		if state then
			if state.view.twisted and target.defId == "TheCreator" then
				if ultimate then
					state.ultDamage += lost
				else
					state.otherDamage += lost
				end
			end
			twist(battle, target, state, events)
		end
		if raid and target == raid.boss then
			raidTwist(battle, raid, events)
		end
		local rate = target.energyRate * PassiveRunner.energyScale(battle, target)
		gainEnergy(target, lost / target.maxHp * BattleConfig.ENERGY_FROM_DAMAGE * rate, events)
		PassiveRunner.hurt(battle, target, events)
		PassiveRunner.enemyHurt(battle, target, events)
	end
	if counter and counter.alive then
		ringReturn(battle, target, counter, events)
	end
	return lost
end

-- Remaining damage and whether a bubble or pet shield already reports a full block.
local function absorbDamage(
	attacker: Fighter,
	target: Fighter,
	damage: number,
	events: { BattleEvent }
): (number, boolean, number)
	-- Force Bubbles, then the pet's shields, then a Shield effect: each soaks what it can. The bubble
	-- pops when it's used up.
	local bubbleSoak = math.min(target.barrier, damage)
	if bubbleSoak > 0 then
		target.barrier -= bubbleSoak
		if target.barrier <= 0 then
			target.barrier = 0
			target.barrierTimer = 0
		end
	end
	local shieldSoak = if #target.shields > 0 then soakShields(target, damage - bubbleSoak) else 0
	local statusSoak = 0
	local shield = target.statuses.Shield
	if shield and damage - bubbleSoak - shieldSoak > 0 then
		statusSoak = math.min(shield.value, damage - bubbleSoak - shieldSoak)
		shield.value -= statusSoak
		if shield.value <= 0 then
			target.statuses.Shield = nil
		end
	end
	damage -= bubbleSoak + shieldSoak + statusSoak
	-- A hit they soak whole has no Hit event (blocked), so these say who attacked.
	if bubbleSoak > 0 then
		emit(events, {
			kind = "Barrier",
			id = target.id,
			amount = target.barrier,
			max = target.barrierMax,
			source = attacker.id,
			blocked = damage <= 0,
		})
	end
	if shieldSoak > 0 then
		emit(events, {
			kind = "PetShield",
			id = target.id,
			amount = shieldTotal(target),
			source = attacker.id,
			blocked = damage <= 0,
		})
	end
	if bubbleSoak + shieldSoak + statusSoak > 0 then
		syncShield(target, events)
	end
	-- Arc Plating uses only the hero's own shield, including its last absorbed hit.
	return damage,
		damage <= 0 and bubbleSoak + shieldSoak > 0,
		if shield and shield.source == target then statusSoak else 0
end

-- A hero lost HP: every enemy in place loses a share of it (Passives' Misery), soaked by its Shields and
-- changed by nothing else. It goes through applyLoss, so it never comes back. In a duel `battle` is whoever's
-- hit it was, and the hero's own side is the other one.
function Lasting.misery(battle: Battle, hero: Fighter, lost: number, events: { BattleEvent })
	local side = if hero.side == "Hero" then battle else battle.rival
	if side == nil then
		return
	end
	if side ~= battle then
		BattleSim.flipDuel(battle)
	end
	local share = PassiveRunner.misery(hero)
	local amount = math.round(lost * share)
	if share > 0 and amount > 0 then
		emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "Misery" })
		for _, enemy in enemiesInReach(side) do
			if enemy.alive and not enemy.sanctuary and not enemy.dust then
				local left, blocked = absorbDamage(hero, enemy, amount, events)
				PassiveRunner.dealt(side, hero, enemy, events)
				if not blocked then
					applyLoss(side, enemy, left, events, hero.id, false, false, nil, nil, nil, true)
				end
			end
		end
	end
	if side ~= battle then
		BattleSim.flipDuel(battle)
	end
end

-- Echo actual loss to just the next occupied place on each side.
-- Echoes respect shields and cannot trigger each other. Periodic status
-- damage and reflected damage are not attacks.
local function loseHp(
	battle: Battle,
	target: Fighter,
	damage: number,
	events: { BattleEvent },
	sourceId: number,
	crit: boolean,
	ultimate: boolean,
	matchup: Origins.Matchup?,
	pet: boolean?,
	status: Effect?,
	passive: boolean?
): number
	local echo = target.resonance
	local wire = target.wired
	local tied = target.tied
	local lost = applyLoss(battle, target, damage, events, sourceId, crit, ultimate, matchup, pet, status, passive)
	local active = battle.rangeEffects
	if active and not status and lost > 0 then
		for _, loop in active.loops do
			if loop.unit == target and loop.remaining > TIMER_DONE then
				table.insert(loop.hits, lost)
			end
		end
	end
	if echo and not status and lost > 0 and battle.elapsed < echo.untilTime then
		local left: Fighter? = nil
		local right: Fighter? = nil
		for _, other in enemiesInReach(battle) do
			if other == target then
				continue
			end
			if other.homeX < target.homeX then
				if not left or left.homeX < other.homeX then
					left = other
				end
			elseif not right or right.homeX > other.homeX then
				right = other
			end
		end
		local source = echo.source
		for _, neighbor in { left, right } do
			if neighbor and neighbor.alive then
				local amount, blocked =
					absorbDamage(source, neighbor, math.max(1, math.round(lost * echo.share)), events)
				if not blocked then
					emit(events, {
						kind = "FighterProc",
						source = source.id,
						target = neighbor.id,
						cue = "Echo",
						origin = target.id,
					})
					PassiveRunner.dealt(battle, source, neighbor, events)
					applyLoss(battle, neighbor, amount, events, source.id, false, false, nil, nil, nil, true)
				end
			end
		end
	end
	-- Jumper Cables: whatever one of two wired enemies loses, the other takes a share of. The share goes
	-- through applyLoss, so it never comes back over the wire.
	-- (In a duel the partner may have left the battlefield: nothing reaches it there.)
	local partner = if wire then wire.partner else nil
	if
		wire
		and partner
		and lost > 0
		and battle.elapsed < wire.untilTime
		and partner.alive
		and not partner.sanctuary
		and not partner.dust
	then
		local source = wire.source
		local amount, blocked = absorbDamage(source, partner, math.max(1, math.round(lost * wire.share)), events)
		if not blocked then
			emit(
				events,
				{ kind = "FighterProc", source = source.id, target = partner.id, cue = "Wired", origin = target.id }
			)
			applyLoss(battle, partner, amount, events, source.id, false, false, nil, nil, nil, true)
		end
	end
	-- Group Hug: the same, with every other enemy it's tied to.
	if tied and lost > 0 and battle.elapsed < tied.untilTime then
		for _, other in tied.with do
			if other ~= target and other.alive and not other.sanctuary and not other.dust then
				local source = tied.source
				local amount, blocked = absorbDamage(source, other, math.max(1, math.round(lost * tied.share)), events)
				if not blocked then
					emit(events, {
						kind = "FighterProc",
						source = source.id,
						target = other.id,
						cue = "Hugged",
						origin = target.id,
					})
					applyLoss(battle, other, amount, events, source.id, false, false, nil, nil, nil, true)
				end
			end
		end
	end
	if lost > 0 and not status and (target.side == "Hero" or battle.rival) then
		Lasting.misery(battle, target, lost, events)
	end
	return lost
end

-- An enemy's hit for `damage` is about to land on a hero: another hero's Father Figure takes its share
-- of it (PassiveRunner.protector), cut by his own defense instead of the target's and soaked by his
-- own Shields. Then the heroes Shared Drive wired together split what's left evenly, the same way. It's
-- plain damage: no dodge, no hit passives and no Reflect of theirs. Returns what's left for the target.
-- `side` is the heroes' battle (the rival's in a duel).
local function shareHit(
	battle: Battle,
	side: Battle,
	attacker: Fighter,
	target: Fighter,
	damage: number,
	events: { BattleEvent }
): number
	if side ~= battle then
		BattleSim.flipDuel(battle)
	end
	local guard, share = PassiveRunner.protector(side, target)
	local network = side.network
	local others = {}
	for _, hero in if network then livingHeroes(side) else {} do
		if hero ~= target and not hero.sanctuary then
			table.insert(others, hero)
		end
	end
	if side ~= battle then
		BattleSim.flipDuel(battle)
	end
	local scale = damageTakenScale(target)
	if scale <= 0 then
		return damage
	end
	local function take(hero: Fighter, amount: number)
		local his = math.max(1, math.round(amount / scale * damageTakenScale(hero)))
		local left, blocked = absorbDamage(attacker, hero, his, events)
		if not blocked then
			loseHp(battle, hero, left, events, attacker.id, false, false, nil, nil, nil, true)
		end
	end
	local moved = math.floor(damage * share)
	if guard and moved > 0 then
		emit(events, { kind = "FighterProc", source = guard.id, target = target.id, cue = "FatherFigure" })
		take(guard, damage * share)
		damage -= moved
	end
	local part = damage / (#others + 1)
	if network and #others > 0 and part >= 1 then
		for _, hero in others do
			emit(events, {
				kind = "FighterProc",
				source = network.hero.id,
				target = hero.id,
				cue = "SharedHit",
				origin = target.id,
			})
			take(hero, part)
		end
		damage = math.round(part)
	end
	return damage
end

-- An enemy's hit for `damage` is about to land on a hero: one of the rings on loan catches some of it
-- and sets off for the enemy (Ultimate.loan). Returns what's left. `side` is the heroes' battle.
function Lasting.lend(side: Battle, attacker: Fighter, target: Fighter, damage: number, events: { BattleEvent }): number
	local loan = nil
	for _, each in side.loans do
		if each.left > 0 and each.hero.alive then
			loan = each
			break
		end
	end
	if loan == nil then
		return damage
	end
	loan.left -= 1
	table.insert(loan.back, { target = attacker, remaining = RING_FLIGHT })
	emit(events, {
		kind = "FighterProc",
		source = loan.hero.id,
		target = target.id,
		cue = "LoanRing",
		origin = attacker.id,
		count = loan.left,
	})
	return math.max(1, math.round(damage * (1 - loan.cut)))
end

-- Reflect sent a hit back while it's dark (delayedBlast.noon): the screen shows who did it.
function Lasting.shadow(side: Battle, attacker: Fighter, target: Fighter, events: { BattleEvent })
	for _, blast in side.blasts do
		if blast.noon then
			emit(events, {
				kind = "FighterProc",
				source = blast.hero.id,
				target = attacker.id,
				cue = "ShadowStrike",
				origin = target.id,
			})
			return
		end
	end
end

-- The wall in front of a team, if one stands (Ultimate.wall). Nil for a battle that isn't there.
function Lasting.wallOf(side: Battle?): any
	local active = if side then side.rangeEffects else nil
	for _, wall in if active then active.walls else {} do
		if wall.hero.alive and wall.remaining > TIMER_DONE then
			return wall
		end
	end
	return nil
end

-- The crystal in front of a team, if one stands (Ultimate.monolith). A broken one takes nothing more.
function Lasting.crystalOf(side: Battle): any
	local active = side.rangeEffects
	for _, crystal in if active then active.monoliths else {} do
		if crystal.hero.alive and not crystal.hero.dust and not crystal.breaks then
			return crystal
		end
	end
	return nil
end

-- A hit landed: it turns the dynamos, the other side's too in a duel (Passives' Dynamo).
function Lasting.turnDynamos(battle: Battle, events: { BattleEvent })
	PassiveRunner.blow(battle, events)
	local rival = battle.rival
	if rival then
		BattleSim.flipDuel(battle)
		PassiveRunner.blow(rival, events)
		BattleSim.flipDuel(battle)
	end
end

-- A hit landed on a hero: it goes into what he's holding in (delayedBlast.swell with `taken`), and sets off a
-- tantrum again (Ultimate.tantrum). `side` is his battle, nil for an enemy that's no rival.
function Lasting.tookHit(side: Battle?, hero: Fighter, events: { BattleEvent })
	if side == nil then
		return
	end
	for _, blast in side.blasts do
		local swell = blast.swell
		if swell and swell.taken and blast.hero == hero and swell.hits * swell.perHit < swell.max - TIMER_DONE then
			swell.hits += 1
			emit(events, {
				kind = "FighterProc",
				source = hero.id,
				target = hero.id,
				cue = "Pressure",
				count = swell.hits,
			})
		end
	end
	local active = side.rangeEffects
	for _, run in if active then active.tantrums else {} do
		if run.hero == hero and run.added < run.more then
			run.added += 1
			run.left += 1
			emit(events, {
				kind = "FighterProc",
				source = hero.id,
				target = hero.id,
				cue = "TantrumMore",
				count = run.added,
			})
		end
	end
end

-- Whether the heroes of a battle are off the ground (Ultimate.lift), and whose doing that is. Nil for a battle
-- that isn't there.
function Lasting.liftOf(side: Battle?): Fighter?
	local active = if side then side.rangeEffects else nil
	for _, lift in if active then active.lifts else {} do
		if lift.remaining > TIMER_DONE then
			return lift.hero
		end
	end
	return nil
end

-- A hit landed. A hero's makes a swelling blast bigger (Ms. Wonder's Go Big; the screen grows it with
-- each hit that still counts), and its crit may set off another hero's passive (AllyCrit).
local function hitLanded(battle: Battle, attacker: Fighter, target: Fighter, crit: boolean, events: { BattleEvent })
	Lasting.turnDynamos(battle, events)
	Lasting.tookHit(if target.side == "Hero" then battle else battle.rival, target, events)
	if attacker.side ~= "Hero" then
		return
	end
	for _, blast in battle.blasts do
		local swell = blast.swell
		if swell and not swell.taken and swell.hits * swell.perHit < swell.max - TIMER_DONE then
			swell.hits += 1
			emit(events, {
				kind = "FighterProc",
				source = blast.hero.id,
				target = target.id,
				cue = "Swell",
				count = swell.hits,
			})
		end
	end
	if crit then
		PassiveRunner.allyCrit(battle, attacker, events)
	end
end

-- Keeps a hero's hit if it's one of the hardest of the battle (Battle.records). What Klav plays back
-- never comes through here, so it isn't recorded again.
local function recordHit(battle: Battle, damage: number)
	local records = battle.records
	local place = 1
	while records[place] and records[place] >= damage do
		place += 1
	end
	if place <= RECORDS then
		table.insert(records, place, damage)
		records[RECORDS + 1] = nil
	end
end

-- One hit from the attacker on the target (an attack, an ultimate's hit, or with `passive` a
-- passive's hit). Returns whether it landed (a miss doesn't).
local function dealDamage(
	battle: Battle,
	attacker: Fighter,
	target: Fighter,
	damage: number,
	crit: boolean,
	ultimate: boolean,
	events: { BattleEvent },
	passive: boolean?
): boolean
	local pet = battle.pet
	local enemy = if attacker.side == "Enemy" then EnemyDefinitions[attacker.defId] else nil
	local trueHits = enemy and enemy.trueHits
	if enemy and (target.sanctuary or target.dust) then
		return false
	end
	if target.originFight and target.originFight.view.sleeping then
		loseHp(battle, target, 0, events, attacker.id, false, ultimate, nil, nil, nil, passive)
		return false
	end
	-- Somebody is curled up around the hero (Duck and Cover): the hit is his now. (Without his own cover, or two
	-- of them would pass it round for ever.)
	local shelter = target.shelter
	if shelter and attacker.side ~= target.side then
		local by = shelter.by
		if by.alive and not by.sanctuary and not by.dust and not target.sanctuary and not target.dust then
			local his = by.shelter
			by.shelter = nil
			emit(events, {
				kind = "FighterProc",
				source = by.id,
				target = target.id,
				cue = "Sheltered",
				origin = attacker.id,
			})
			local softer = math.max(1, math.round(damage * (1 - shelter.less)))
			dealDamage(battle, attacker, by, softer, crit, ultimate, events, passive)
			by.shelter = his
			return false
		end
	end
	-- Zero-Day: every ultimate hit of the team is a crit too.
	if ultimate and not crit and battle.exploit and attacker.side == "Hero" then
		crit = true
		damage = math.round(damage * attacker.critDamage)
	end
	-- An ultimate goes over a duck's head, and in the dark half the attacks miss (StagedBosses).
	if target.staged and not passive and StagedBosses.dodges(battle, target, attacker, ultimate, events) then
		emit(events, { kind = "Miss", source = attacker.id, target = target.id, ducked = ultimate or nil })
		return false
	end
	-- Only ordinary attacks check Blind and the warlord's footwork.
	if not ultimate and not passive and not trueHits then
		if target.side == "Enemy" and not battle.rival then
			local dodge = EnemyDefinitions[target.defId].dodge
			if dodge and battle.rng:NextNumber() < dodge then
				emit(events, { kind = "Miss", source = attacker.id, target = target.id })
				return false
			end
		end
		local confusion = attacker.statuses.Confuse
		if confusion and confusion.source and battle.rng:NextNumber() < confusion.value then
			emit(events, { kind = "Miss", source = attacker.id, target = target.id, blind = true })
			-- Use the nearest occupied place. A lone attacker can still miss. A Confused hero's swing
			-- goes to its own team (a raid boss's Silver Tongue), an enemy's to its own side.
			local neighbor: Fighter? = nil
			local allies = if attacker.side == "Hero" then livingHeroes(battle) else enemiesInReach(battle)
			for _, other in allies do
				if
					other ~= attacker
					and not other.dust
					and (
						not neighbor
						or math.abs(other.homeX - attacker.homeX) < math.abs(neighbor.homeX - attacker.homeX)
					)
				then
					neighbor = other
				end
			end
			if neighbor then
				local owner = confusion.source
				emit(events, {
					kind = "FighterProc",
					source = owner.id,
					target = neighbor.id,
					origin = attacker.id,
					cue = "Confuse",
				})
				local amount = math.max(1, math.round(damage * damageDealtScale(attacker) * damageTakenScale(neighbor)))
				local remaining, blocked = absorbDamage(owner, neighbor, amount, events)
				if not blocked then
					loseHp(battle, neighbor, remaining, events, owner.id, false, false, nil, nil, nil, true)
				end
			end
			return false
		end
		local blind = strengthOf(attacker, "Blind")
		if blind > 0 and battle.rng:NextNumber() < blind then
			emit(events, { kind = "Miss", source = attacker.id, target = target.id, blind = true })
			return false
		end
	end
	-- A ranged enemy's attack burns up in the wall (No-Fly Zone).
	if not ultimate and not passive and attacker.ranged then
		local wall = Lasting.wallOf(if target.side == "Hero" then battle else battle.rival)
		if wall then
			emit(events, {
				kind = "FighterProc",
				source = wall.hero.id,
				target = target.id,
				cue = "WallBlock",
				origin = attacker.id,
			})
			emit(events, { kind = "Miss", source = attacker.id, target = target.id })
			return false
		end
	end
	-- A melee enemy swings at the air under their feet (Higher Ground).
	if not ultimate and not passive and not attacker.ranged then
		local lifter = Lasting.liftOf(if target.side == "Hero" then battle else battle.rival)
		if lifter then
			emit(events, {
				kind = "FighterProc",
				source = lifter.id,
				target = target.id,
				cue = "LiftMiss",
				origin = attacker.id,
			})
			emit(events, { kind = "Miss", source = attacker.id, target = target.id })
			return false
		end
	end
	-- A pet's dodge: the attack may hit an illusion instead. It or the hero's own dodge stat can make
	-- it miss.
	if target.side == "Hero" and not ultimate and not trueHits and not (passive and attacker.defId == "XuWenxu") then
		-- An afterimage intercepts one ordinary attack. Special attacks and
		-- guaranteed hits follow their normal rules.
		if not passive and attacker.side == "Enemy" and PassiveRunner.consumeAfterimage(target, events) then
			emit(events, { kind = "Miss", source = attacker.id, target = target.id })
			PassiveRunner.dodged(battle, target, attacker, events)
			return false
		end
		local petDodge = if pet and pet.dodgeTimer > 0 then pet.dodge else 0
		local missChance = 1 - (1 - petDodge) * (1 - target.dodge) * (1 - PassiveRunner.dodge(battle, target))
		if missChance > 0 and battle.rng:NextNumber() < missChance then
			emit(events, { kind = "Miss", source = attacker.id, target = target.id })
			PassiveRunner.dodged(battle, target, attacker, events)
			return false
		end
	end
	-- An enemy's attack or special landing on a hero counts for its passive (Bosspin halves every
	-- 5th hit).
	local defender = if target.side == "Enemy" then battle.rival else nil
	local enemyHit = (attacker.side == "Enemy" and target.side == "Hero") or defender ~= nil
	local defense = 1
	-- The heroes hit have beaten the attacker's origin before (Trophy Room).
	local beaten = enemyHit and defender == nil and PassiveRunner.hasTrophy(battle, attacker.origin)
	if defender then
		if target.sanctuary or target.dust then
			return false
		end
		BattleSim.flipDuel(battle)
		local dodged = false
		if not ultimate and not (passive and attacker.defId == "XuWenxu") then
			local allyPet = defender.pet
			local roll = if allyPet and allyPet.dodgeTimer > 0 then allyPet.dodge else 0
			local miss = 1 - (1 - roll) * (1 - target.dodge) * (1 - PassiveRunner.dodge(defender, target))
			dodged = (not passive and PassiveRunner.consumeAfterimage(target, events))
				or (miss > 0 and battle.rng:NextNumber() < miss)
		end
		if dodged then
			emit(events, { kind = "Miss", source = attacker.id, target = target.id })
			PassiveRunner.dodged(defender, target, attacker, events)
		else
			defense = PassiveRunner.damageScale(defender, attacker, target, ultimate)
				* PassiveRunner.beforeHit(defender, target, attacker, ultimate)
			beaten = PassiveRunner.hasTrophy(defender, attacker.origin)
		end
		BattleSim.flipDuel(battle)
		if dodged then
			return false
		end
		damage = math.max(1, math.round(damage * defense))
	end
	-- The enemy he holds in front of him takes the hit (Borrowed Armor), as if it were his own.
	local cover = target.cover
	if enemyHit and cover and cover.alive and cover ~= attacker then
		emit(events, {
			kind = "FighterProc",
			source = target.id,
			target = cover.id,
			cue = "ArmorHit",
			origin = attacker.id,
		})
		emit(events, { kind = "Miss", source = attacker.id, target = target.id })
		local amount = math.max(1, math.round(damage * damageDealtScale(attacker) * damageTakenScale(cover)))
		if defender then
			BattleSim.flipDuel(battle)
		end
		local left, stopped = absorbDamage(target, cover, amount, events)
		if not stopped then
			loseHp(defender or battle, cover, left, events, target.id, false, false, nil, nil, nil, true)
		end
		if defender then
			BattleSim.flipDuel(battle)
		end
		return false
	end
	local mirage = target.mirageGuard
	if enemyHit and mirage then
		target.mirageGuard = nil
		emit(events, {
			kind = "FighterProc",
			source = mirage.id,
			target = target.id,
			-- (His own is Mole Guy shouting DUCK!)
			cue = if mirage == target then "Ducked" else "MirageBlock",
			origin = attacker.id,
		})
		emit(events, { kind = "Miss", source = attacker.id, target = target.id })
		return false
	end
	-- A planted shield (Red Protector's) stops the hit whole, whoever it's for.
	local side = defender or battle
	local planted = side.planted
	if enemyHit and planted then
		planted.left -= 1
		if planted.left <= 0 then
			side.planted = nil
		end
		emit(events, {
			kind = "FighterProc",
			source = planted.hero.id,
			target = target.id,
			cue = "PlantBlock",
			count = planted.left,
		})
		emit(events, { kind = "Miss", source = attacker.id, target = target.id })
		return false
	end
	-- The crystal takes it (Do Not Touch), as if it were a hit on the hero it grew from.
	local crystal = if enemyHit then Lasting.crystalOf(side) else nil
	if crystal then
		local amount = math.max(1, math.round(damage * damageDealtScale(attacker) * damageTakenScale(crystal.hero)))
		crystal.left -= amount
		emit(events, {
			kind = "FighterProc",
			source = crystal.hero.id,
			target = target.id,
			cue = "CrystalHit",
			origin = attacker.id,
			-- (How much of it is still whole, in percent.)
			count = math.max(0, math.ceil(100 * crystal.left / crystal.whole)),
		})
		emit(events, { kind = "Miss", source = attacker.id, target = target.id })
		if crystal.left <= 0 then
			crystal.breaks = CRYSTAL_BREAKS
		end
		return false
	end
	if enemyHit and not defender then
		damage = math.max(1, math.round(damage * PassiveRunner.beforeHit(battle, target, attacker, ultimate)))
	end
	local matchup: Origins.Matchup = if battle.origins then Origins.matchup(attacker.origin, target.origin) else "Even"
	if
		(matchup == "Strong" and beaten)
		or (matchup == "Weak" and attacker.side == "Hero" and PassiveRunner.hasTrophy(battle, target.origin))
	then
		matchup = "Even"
	end
	if matchup ~= "Even" then
		damage = math.max(1, math.round(damage * Origins.damageMultiplier(matchup)))
	end
	-- A hero's special raises its ultimates' damage.
	if ultimate and attacker.side == "Hero" and attacker.special ~= 1 then
		damage = math.max(1, math.round(damage * attacker.special))
	end
	-- Status effects on both (Might, Weaken, Guard, Armor break...), the target's defense, and the
	-- heroes' passives (their own damage changes and their auras).
	damage = math.max(
		1,
		math.round(
			damage
				* damageDealtScale(attacker)
				* damageTakenScale(target)
				* PassiveRunner.damageScale(battle, attacker, target, ultimate)
		)
	)
	-- Only landed attacks charge the suit. A dodge never enters this branch.
	if enemyHit and target.kineticHits then
		target.kineticHits += 1
		emit(
			events,
			{ kind = "FighterProc", source = target.id, target = target.id, cue = "Absorb", count = target.kineticHits }
		)
		damage = 0
	elseif attacker.side == "Hero" and target.bifrost then
		damage = math.round(damage * (1 + target.bifrost))
		target.bifrost = nil
		emit(events, { kind = "FighterProc", source = attacker.id, target = target.id, cue = "Unmark" })
	end
	local mirror = target.mirrorSigil
	if enemyHit and ultimate and damage > 0 and mirror and not mirror.spent and mirror.owner.alive then
		mirror.spent = true
		local back = math.floor(damage * mirror.share)
		damage -= back
		emit(events, {
			kind = "FighterProc",
			source = mirror.owner.id,
			target = attacker.id,
			origin = target.id,
			cue = "MirrorSigil",
		})
		if back > 0 and attacker.alive then
			local amount, stopped = absorbDamage(mirror.owner, attacker, back, events)
			if not stopped then
				loseHp(battle, attacker, amount, events, mirror.owner.id, false, false, nil, nil, "Reflect")
			end
		end
	end
	if enemyHit and damage > 0 then
		damage = Lasting.lend(side, attacker, target, damage, events)
		damage = shareHit(battle, side, attacker, target, damage, events)
	end
	local blocked, soaked
	damage, blocked, soaked = absorbDamage(attacker, target, damage, events)
	if enemyHit and soaked > 0 then
		local share = PassiveRunner.shieldReflect(target)
		if share > 0 and attacker.alive then
			local back = math.max(1, math.round(soaked * share * damageTakenScale(attacker)))
			loseHp(battle, attacker, back, events, target.id, false, false, nil, nil, "Reflect")
		end
	end
	if damage <= 0 then
		if not blocked then
			-- Only the Shield effect soaked it: a Hit for 0, so the attack still shows (BLOCKED).
			loseHp(battle, target, 0, events, attacker.id, crit, ultimate, nil, nil, nil, passive)
		end
		PassiveRunner.dealt(battle, attacker, target, events)
		hitLanded(battle, attacker, target, crit, events)
		if enemyHit then
			if defender then
				BattleSim.flipDuel(battle)
			end
			PassiveRunner.afterHit(defender or battle, target, attacker, events)
			if defender then
				BattleSim.flipDuel(battle)
			end
		end
		return true
	end
	-- Reflect sends a share of what the target takes back at the attacker (even if this fells it): the
	-- Reflect effect's, or a hero's reflect aura's (Stretchy Hero), whichever is stronger.
	local reflectStatus = target.statuses.Reflect
	local reflect = if reflectStatus then reflectStatus.value else 0
	if enemyHit then
		if defender then
			BattleSim.flipDuel(battle)
		end
		reflect = math.max(reflect, PassiveRunner.reflect(defender or battle, target))
		if defender then
			BattleSim.flipDuel(battle)
		end
	end
	-- Noted before the hit, so "when an enemy it hit falls" counts the hit that fells it.
	PassiveRunner.dealt(battle, attacker, target, events)
	hitLanded(battle, attacker, target, crit, events)
	if attacker.side == "Hero" then
		recordHit(battle, damage)
	end
	local lost = loseHp(
		battle,
		target,
		damage,
		events,
		attacker.id,
		crit,
		ultimate,
		if matchup ~= "Even" then matchup else nil,
		nil,
		nil,
		passive
	)
	-- Lifesteal: the hero heals by its share of the damage it dealt (its own, and the team's auras').
	local steal = if attacker.side == "Hero" then attacker.lifesteal + PassiveRunner.lifesteal(battle, attacker) else 0
	if steal > 0 and attacker.alive and attacker.hp < attacker.maxHp and canHeal(attacker) then
		local healed = math.max(1, math.round(lost * steal * healScale(attacker)))
		attacker.hp = math.min(attacker.hp + healed, attacker.maxHp)
		emit(events, { kind = "Heal", id = attacker.id, hp = attacker.hp, revived = false, x = attacker.x })
	end
	if reflect > 0 and lost > 0 and attacker.alive then
		local back = math.max(1, math.round(lost * reflect * damageTakenScale(attacker)))
		if enemyHit and reflectStatus then
			Lasting.shadow(defender or battle, attacker, target, events)
		end
		loseHp(battle, attacker, back, events, target.id, false, false, nil, nil, "Reflect")
	end
	-- A hero's Execute (Azure Marvel's Annihilate): the enemy it left low falls.
	if attacker.side == "Hero" and target.alive and PassiveRunner.executes(attacker, target, events) then
		loseHp(battle, target, target.hp, events, attacker.id, false, ultimate, nil, nil, nil, true)
	end
	if enemyHit then
		if defender then
			BattleSim.flipDuel(battle)
		end
		PassiveRunner.afterHit(defender or battle, target, attacker, events)
		if defender then
			BattleSim.flipDuel(battle)
		end
	end
	return true
end

ringReturn = function(battle, boss, hero, events)
	dealDamage(battle, boss, hero, rollDamage(battle, boss, 0.4), false, false, events, true)
end

-- A passive's hit (PassiveRunner): `power` times the hero's attack on the target. It can't miss or
-- crit.
local function passiveStrike(battle: Battle, hero: Fighter, target: Fighter, power: number, events: { BattleEvent })
	if not target.alive or power <= 0 then
		return
	end
	dealDamage(battle, hero, target, rollDamage(battle, hero, power), false, false, events, true)
end

-- A fallen enemy pays out (Passives' Payout): `amount` HP off the target, soaked by its Shields and
-- changed by nothing else.
local function payOut(
	battle: Battle,
	hero: Fighter,
	fallen: Fighter,
	target: Fighter,
	amount: number,
	events: { BattleEvent },
	cue: string?
)
	emit(events, {
		kind = "FighterProc",
		source = hero.id,
		target = target.id,
		cue = cue or "Payout",
		origin = fallen.id,
	})
	local left, blocked = absorbDamage(hero, target, amount, events)
	PassiveRunner.dealt(battle, hero, target, events)
	if not blocked then
		loseHp(battle, target, left, events, hero.id, false, false, nil, nil, nil, true)
	end
end

-- What the passives act with (PassiveRunner).
PassiveRunner.bind({
	emit = emit,
	applyStatus = applyStatus,
	endStatus = endStatus,
	strike = passiveStrike,
	payOut = payOut,
	arrive = function(battle: Battle, hero: Fighter, blow: PassiveRunner.Blow, events: { BattleEvent })
		local had = table.clone(hero.statuses)
		applyLoss(
			battle,
			hero,
			blow.damage,
			events,
			blow.source,
			blow.crit,
			blow.ultimate,
			blow.matchup,
			blow.pet,
			blow.status,
			blow.passive,
			true
		)
		-- In a duel it's the other side's kill: their passives hear of it now. (Damage over time never
		-- counts as one there.)
		local rival = battle.rival
		if rival and not hero.alive and not blow.status then
			BattleSim.flipDuel(battle)
			PassiveRunner.fell(rival, hero, blow.source, had, events, blow.ultimate)
			discharge(rival, hero)
			BattleSim.flipDuel(battle)
		end
	end,
	resize = resize,
	grow = grow,
	gainEnergy = gainEnergy,
	canHeal = canHeal,
	healScale = healScale,
	enemiesInReach = enemiesInReach,
	nearestOpponent = nearestOpponent,
	livingHeroes = livingHeroes,
	isBoss = isBoss,
})
-- And what the boss-fight bosses do.
StagedBosses.bind({
	emit = emit,
	applyStatus = applyStatus,
	endStatus = endStatus,
	rollDamage = rollDamage,
	dealDamage = dealDamage,
	drainHp = function(battle: Battle, hero: Fighter, amount: number, events: { BattleEvent }, source: Fighter)
		applyLoss(battle, hero, amount, events, source.id, false, false, nil, nil, nil, true)
	end,
	livingHeroes = livingHeroes,
	nearestOpponent = nearestOpponent,
	hidden = PassiveRunner.hidden,
	cue = raidCue,
	tell = tellRaid,
})

-- An enemy's attack that lands may give the hero its effect (EnemyDefinitions' attackStatus).
-- A World Boss devours a hero's energy (Galaxus's Hunger and Planet Eater), never below 0.
local function drainEnergy(hero: Fighter, amount: number, events: { BattleEvent })
	if hero.side ~= "Hero" or not hero.alive or hero.energy <= 0 then
		return
	end
	hero.energy = math.max(0, hero.energy - amount)
	emit(events, { kind = "Energy", id = hero.id, energy = math.floor(hero.energy) })
end

-- Infinity's Constellation (his Star Twin's too): a star on the hero, and at the definition's count
-- they burst on it for `burst` times the attacker's attack and clear.
local function addStar(battle: Battle, attacker: Fighter, hero: Fighter, events: { BattleEvent })
	local world = battle.world
	local definition = EnemyDefinitions[attacker.defId]
	local constellation = if definition then definition.constellation else nil
	if world == nil or constellation == nil or not hero.alive or hero.side ~= "Hero" then
		return
	end
	local count = (world.stars[hero] or 0) + 1
	if count >= constellation.stars then
		world.stars[hero] = 0
		emit(events, { kind = "Stars", id = hero.id, count = 0 })
		local crit = battle.rng:NextNumber() < attacker.critChance
		dealDamage(
			battle,
			attacker,
			hero,
			rollDamage(battle, attacker, constellation.burst * (if crit then attacker.critDamage else 1)),
			crit,
			false,
			events,
			true
		)
	else
		world.stars[hero] = count
		emit(events, { kind = "Stars", id = hero.id, count = count })
	end
end

local function attackStatus(battle: Battle, attacker: Fighter, target: Fighter, events: { BattleEvent })
	local definition = EnemyDefinitions[attacker.defId]
	local given = if definition then definition.attackStatus else nil
	if given == nil or not target.alive then
		return
	end
	local every = given.every
	local takes = if every then attacker.attacks % every == 0 else battle.rng:NextNumber() < (given.chance or 1)
	if takes then
		applyStatus(
			target,
			given.effect,
			events,
			{ seconds = given.seconds, strength = given.strength, source = attacker }
		)
	end
end

-- How much harder the raid boss's attack hits, as it starts (it counts the bolt): Mad Robot's climb
-- (each bolt since he last picked a little harder, wherever it goes), Gauntlet Titan's Power stone and
-- Emperor God's bolts, harder in each part.
local function raidBoltScale(battle: Battle, attacker: Fighter, events: { BattleEvent }): number
	local raid = battle.raid
	if raid == nil or raid.boss ~= attacker then
		return 1
	end
	local view = raid.view
	local id = attacker.defId
	if id == "RaidMadRobot" then
		local step = if view.twisted then RAID.OVERLOAD_CLIMB else RAID.CLIMB
		local cap = if view.twisted then RAID.OVERLOAD_CAP else RAID.CLIMB_CAP
		local climb = math.min(step * raid.bolts, cap)
		raid.bolts += 1
		if climb ~= view.climb then
			view.climb = climb
			tellRaid(raid, events)
		end
		return 1 + climb
	elseif
		id == "RaidGauntletTitan"
		and (attacker.attacks + 1) % RAID.STONE_EVERY == 0
		and RAID.STONES[view.stone] == "Power"
	then
		return 2
	elseif attacker.emperor then
		return EMPEROR.BOLT_HIT[view.part]
	elseif attacker.staged then
		return StagedBosses.attack(raid)
	end
	return 1
end

-- Gauntlet Titan's Six Stones: his every STONE_EVERYth blast fires the next stone, in turn (Power
-- doubled it already: raidBoltScale). Space and Soul go off even if the blast missed. Emperor God's
-- Tribute, and in his last part the pick of another hero for each comet.
local function raidAfterBolt(
	battle: Battle,
	attacker: Fighter,
	target: Fighter,
	landed: boolean,
	events: { BattleEvent }
)
	local raid = battle.raid
	local emperor = attacker.emperor
	if raid and emperor then
		local view = raid.view
		if view.part == 3 then
			-- The next comet picks its hero anew (tickEmperor).
			emperor.aim = nil
		elseif
			view.part == 1
			and landed
			and attacker.attacks % EMPEROR.TRIBUTE_EVERY == 0
			and target.alive
			and target.energy >= 1
		then
			-- Tribute: a hero with an empty bar pays nothing, and it isn't counted.
			drainEnergy(target, EMPEROR.TRIBUTE_ENERGY, events)
			view.tribute = math.min(view.tribute + 1, EMPEROR.TRIBUTE_CAP)
			raidCue(raid, events, "Tribute", { target })
			tellRaid(raid, events)
		end
		return
	elseif raid and attacker.staged then
		StagedBosses.attacked(battle, raid, target, landed, events)
		return
	end
	if
		raid == nil
		or raid.boss ~= attacker
		or attacker.defId ~= "RaidGauntletTitan"
		or attacker.attacks % RAID.STONE_EVERY ~= 0
	then
		return
	end
	local view = raid.view
	local stone = RAID.STONES[view.stone]
	view.stone = view.stone % #RAID.STONES + 1
	raidCue(raid, events, "Stone", { target }, stone)
	if stone == "Space" then
		-- Also the hero furthest back, for his attack: an extra hit that can't miss.
		local back: Fighter? = nil
		for _, hero in livingHeroes(battle) do
			if not PassiveRunner.hidden(battle, hero) and (back == nil or hero.slot > back.slot) then
				back = hero
			end
		end
		if back then
			local crit = battle.rng:NextNumber() < attacker.critChance
			local damage = rollDamage(battle, attacker, if crit then attacker.critDamage else 1)
			dealDamage(battle, attacker, back, damage, crit, false, events, true)
		end
	elseif stone == "Soul" then
		if attacker.alive and attacker.hp < attacker.maxHp and canHeal(attacker) then
			local healed = math.round(attacker.maxHp * RAID.SOUL_HEAL * healScale(attacker))
			attacker.hp = math.min(attacker.maxHp, attacker.hp + math.max(1, healed))
			emit(events, { kind = "Heal", id = attacker.id, hp = attacker.hp, revived = false, x = attacker.x })
		end
	elseif landed and target.alive then
		if stone == "Reality" then
			applyStatus(
				target,
				"Blind",
				events,
				{ seconds = RAID.BLIND.seconds, strength = RAID.BLIND.strength, source = attacker }
			)
		elseif stone == "Time" then
			applyStatus(
				target,
				"Slow",
				events,
				{ seconds = RAID.SLOW.seconds, strength = RAID.SLOW.strength, source = attacker }
			)
		elseif stone == "Mind" then
			applyStatus(target, "Seal", events, { seconds = RAID.SEAL_SECONDS, source = attacker })
		end
	end
	tellRaid(raid, events)
end

-- The fighter's attack missed while a hero buzzes round its head (Ultimate.swat): it gets stung.
local function swatBack(battle: Battle, attacker: Fighter, events: { BattleEvent })
	local swat = attacker.swatted
	if swat == nil or not attacker.alive then
		return
	end
	local hero, home = swat.source, swat.battle
	if home.elapsed >= swat.untilTime or not hero.alive or hero.dust then
		attacker.swatted = nil
		return
	end
	-- (In a duel the attack was the other side's.)
	if home ~= battle then
		BattleSim.flipDuel(battle)
	end
	emit(events, { kind = "FighterProc", source = hero.id, target = attacker.id, cue = "Swat" })
	dealDamage(home, hero, attacker, rollDamage(home, hero, swat.power), false, true, events)
	if home ~= battle then
		BattleSim.flipDuel(battle)
	end
end

-- The rift waiting for the fighter's next attack (Ultimate.doors), if it's still there. It's used up.
local function takeDoor(attacker: Fighter): any
	local door = attacker.door
	attacker.door = nil
	if door == nil or door.battle.elapsed >= door.untilTime or not door.source.alive or door.source.dust then
		return nil
	end
	return door
end

-- Its attack went into the rift, and the hero's fist comes out behind it.
local function doorBack(battle: Battle, door: any, attacker: Fighter, events: { BattleEvent })
	local home: Battle = door.battle
	if not attacker.alive or not door.source.alive then
		return
	end
	-- (In a duel the attack was the other side's.)
	if home ~= battle then
		BattleSim.flipDuel(battle)
	end
	dealDamage(home, door.source, attacker, rollDamage(home, door.source, door.power), false, true, events)
	if home ~= battle then
		BattleSim.flipDuel(battle)
	end
end

-- The fighter reached through the wall in front of the other team to attack: it burns (No-Fly Zone).
function Lasting.wallBurn(battle: Battle, attacker: Fighter, events: { BattleEvent })
	-- (In a duel the attack is the other side's.)
	local home = if attacker.side == "Enemy" then battle else battle.rival
	local wall = Lasting.wallOf(home)
	if home == nil or wall == nil or attacker.ranged or not attacker.alive then
		return
	end
	if home ~= battle then
		BattleSim.flipDuel(battle)
	end
	emit(events, { kind = "FighterProc", source = wall.hero.id, target = attacker.id, cue = "WallBurn" })
	dealDamage(home, wall.hero, attacker, rollDamage(home, wall.hero, wall.power), false, true, events)
	if home ~= battle then
		BattleSim.flipDuel(battle)
	end
end

-- An enemy is about to attack: whoever watches for that hits it first (Ultimate.firstShots). Returns
-- whether it still stands.
local function firstShot(battle: Battle, attacker: Fighter, events: { BattleEvent }): boolean
	-- (In a duel the attack is the other side's.)
	local home = if attacker.side == "Enemy" then battle else battle.rival
	local active = if home then home.rangeEffects else nil
	if home == nil or active == nil or #active.watches == 0 then
		return true
	end
	if home ~= battle then
		BattleSim.flipDuel(battle)
	end
	for _, watch in active.watches do
		local hero = watch.hero
		if attacker.alive and hero.alive and not hero.dust and watch.remaining > TIMER_DONE then
			emit(events, { kind = "FighterProc", source = hero.id, target = attacker.id, cue = "FirstShot" })
			dealDamage(home, hero, attacker, rollDamage(home, hero, watch.power), false, true, events)
		end
	end
	if home ~= battle then
		BattleSim.flipDuel(battle)
	end
	return attacker.alive
end

-- The fighter's attack lands on the target (or misses), for `power` times its damage (1 if left out).
local function strike(battle: Battle, attacker: Fighter, target: Fighter, events: { BattleEvent }, power: number?)
	if not firstShot(battle, attacker, events) then
		return
	end
	local roll = battle.rng:NextNumber()
	local chance = attacker.critChance + PassiveRunner.critChance(battle, attacker, target)
	local crit = roll < chance
	-- A hero's passive can change this attack (every 5th deals more, a sure crit...).
	local scale, sureCrit = PassiveRunner.beforeAttack(battle, attacker, target, events)
	crit = crit or sureCrit or (battle.exploit ~= nil and attacker.side == "Hero")
	if not crit and roll < chance + PassiveRunner.borrowedCrit(battle, attacker) then
		-- Only a crit thanks to the others (Open Source).
		crit = true
		emit(events, { kind = "FighterProc", source = attacker.id, target = target.id, cue = "OpenSource" })
	end
	scale *= raidBoltScale(battle, attacker, events) * (power or 1)
	local damage = rollDamage(battle, attacker, (if crit then attacker.critDamage else 1) * scale)
	attacker.attacks += 1
	local before = #events
	local door = takeDoor(attacker)
	local landed = false
	if door then
		emit(events, {
			kind = "FighterProc",
			source = door.source.id,
			target = attacker.id,
			cue = "WrongDoor",
			origin = target.id,
		})
		emit(events, { kind = "Miss", source = attacker.id, target = target.id })
	else
		landed = dealDamage(battle, attacker, target, damage, crit, false, events)
	end
	local missed = false
	for index = before + 1, #events do
		local event: any = events[index]
		missed = missed or (not landed and event.kind == "Miss" and event.source == attacker.id)
	end
	if landed and attacker.side == "Enemy" then
		attackStatus(battle, attacker, target, events)
		local definition = EnemyDefinitions[attacker.defId]
		local every = definition.stealEvery
		if every and target.alive and attacker.attacks % every == 0 then
			local newest: Effect? = nil
			local stamp = -1
			for effect, status in target.statuses do
				if StatusEffects.DEFINITIONS[effect].buff and (status.applied or 0) > stamp then
					newest = effect
					stamp = status.applied or 0
				end
			end
			if newest then
				endStatus(target, newest, events)
				applyStatus(attacker, "Might", events, { source = attacker, seconds = 5, strength = 0.2 })
			end
		end
		local pierce = definition.attackPierce
		if pierce and attacker.attacks % pierce.every == 0 then
			-- The heroes behind the target, nearest first (The Above All's Prism Light reaches two).
			local behind: { Fighter } = {}
			for _, other in livingHeroes(battle) do
				if other.slot > target.slot and not PassiveRunner.hidden(battle, other) then
					table.insert(behind, other)
				end
			end
			table.sort(behind, function(a: Fighter, b: Fighter): boolean
				return a.slot < b.slot
			end)
			local count = math.min(pierce.count or 1, #behind)
			if attacker.defId == "TheAboveAll" then
				-- The primary arrow is already in flight. Name exactly the heroes
				-- it splits toward, including any whose shields absorb the hit.
				local targets = {}
				for index = 1, count do
					table.insert(targets, behind[index].id)
				end
				emit(events, { kind = "PrismLight", source = attacker.id, target = target.id, behind = targets })
			end
			for index = 1, count do
				dealDamage(
					battle,
					attacker,
					behind[index],
					rollDamage(battle, attacker, pierce.power),
					false,
					false,
					events,
					true
				)
			end
		end
		local drain = definition.attackDrain
		if drain and attacker.attacks % drain.every == 0 then
			-- Use the landed bolt count even when the target has no energy left.
			emit(events, { kind = "Hunger", source = attacker.id, target = target.id })
			drainEnergy(target, drain.amount, events)
		end
		if definition.constellation then
			addStar(battle, attacker, target, events)
		end
		-- Galaxus's Titan Form: every bolt also strikes every other hero for TITAN_SPLASH of it.
		local world = battle.world
		if world and world.boss == attacker and world.view.twisted and attacker.defId == "Galaxus" then
			for _, other in livingHeroes(battle) do
				if other ~= target and not PassiveRunner.hidden(battle, other) then
					local splash = math.max(1, math.round(damage * WorldBossConfig.TITAN_SPLASH))
					dealDamage(battle, attacker, other, splash, crit, false, events, true)
				end
			end
		end
	end
	raidAfterBolt(battle, attacker, target, landed, events)
	-- A giant's attack (Ultimate.giant) lands on every other enemy in place too, each for the same
	-- damage. Those are extra hits, not attacks: they can't miss and don't count for its passive, and
	-- the screen bursts its hit effect on each (as a passive's hit).
	if landed and attacker.giantTimer > 0 then
		for _, enemy in enemiesInReach(battle) do
			if enemy ~= target and enemy.alive then
				dealDamage(battle, attacker, enemy, damage, crit, false, events, true)
			end
		end
	end
	local active = battle.rangeEffects
	if active and attacker.side == "Hero" and attacker.alive then
		-- Double Exposure: the second one makes the same attack on the enemy at the back.
		for _, double in active.doubles do
			local back: Fighter? = nil
			for _, enemy in enemiesInReach(battle) do
				if not enemy.sanctuary and not enemy.dust and (back == nil or enemy.homeX > back.homeX) then
					back = enemy
				end
			end
			if back and double.hero == attacker and double.remaining > TIMER_DONE then
				emit(events, { kind = "FighterProc", source = attacker.id, target = back.id, cue = "Double" })
				dealDamage(battle, attacker, back, damage, crit, false, events, true)
			end
		end
	end
	if landed and active and attacker.side == "Hero" then
		for _, escort in active.escorts do
			if target.alive and escort.remaining > TIMER_DONE then
				emit(events, {
					kind = "FighterProc",
					source = escort.hero.id,
					target = target.id,
					cue = "HighFive",
					origin = attacker.id,
				})
				local fist = rollDamage(battle, escort.hero, escort.power)
				dealDamage(battle, escort.hero, target, fist, false, true, events)
			end
		end
	end
	local energyPerAttack = attacker.chargeInterval
		/ BattleConfig.ENERGY_FILL_SECONDS
		* BattleConfig.ENERGY_MAX
		* attacker.energyRate
		* PassiveRunner.energyScale(battle, attacker)
	gainEnergy(attacker, energyPerAttack, events)
	PassiveRunner.afterAttack(battle, attacker, target, crit, landed, events)
	if missed then
		swatBack(battle, attacker, events)
	end
	if not door then
		Lasting.wallBurn(battle, attacker, events)
	end
	if door then
		doorBack(battle, door, attacker, events)
	end
end

-- Moves the fighter toward x at `speed` and notes it for a Move event if it moved.
local function travel(fighter: Fighter, x: number, speed: number, dt: number, moved: { Fighter })
	if moveToward(fighter, x, speed, dt) then
		table.insert(moved, fighter)
	end
end

-- One tick of a melee fighter's dash. It hits the target on the first tick it starts within range,
-- so the client has already moved it there when the hit shows. If the target falls on the way, it
-- goes for the nearest opponent instead, or back to its place when there's none.
local function dash(battle: Battle, fighter: Fighter, dt: number, events: { BattleEvent }, moved: { Fighter })
	local target = fighter.target
	-- A revival can hide Invisible Hero again during an enemy's dash.
	if target == nil or not inFight(target) or PassiveRunner.hidden(battle, target) then
		target = nearestOpponent(battle, fighter)
		fighter.target = target
	end
	if target == nil then
		fighter.action = "Returning"
		return
	end
	if math.abs(target.x - fighter.x) <= fighter.range + CLOSE_ENOUGH then
		strike(battle, fighter, target, events)
		fighter.action = "Striking"
		fighter.target = nil
		fighter.strikeTimer = BattleConfig.STRIKE_PAUSE
		return
	end
	-- Heroes come at their target from the left, enemies from the right.
	local side = if fighter.side == "Hero" then -1 else 1
	travel(fighter, target.x + side * fighter.range, BattleConfig.DASH_SPEED, dt, moved)
end

-- How fast an enemy's special charges now. Despair: an enemy has no energy, so its special charges
-- slower instead (or not at all while a hero's passive says so: Onslay's Psionic Dread).
local function specialPace(battle: Battle, fighter: Fighter): number
	if fighter.statuses.Seal then
		return 0
	end
	if fighter.statuses.Despair then
		return if PassiveRunner.despairStops(battle) then 0 else StatusEffects.DESPAIR_SPECIAL_RATE
	end
	return 1
end

-- Resolve the entire cast in the same tick as a hero ultimate. The scene plays these
-- contacts in order, including full blocks. Target choices are locked before hits give
-- energy or trigger passives. Area attacks still reach hidden heroes, aimed ones don't.
local function fireCelestial(
	battle: Battle,
	boss: Fighter,
	heroes: { Fighter },
	base: number,
	events: { BattleEvent },
	misses: (Fighter) -> boolean
)
	local id = boss.defId
	local rush = battle.rush
	local cast = { awakened = rush ~= nil and rush.celestial, count = 0 }
	emit(events, { kind = "Ultimate", id = boss.id, celestial = cast })
	table.sort(heroes, function(a, b)
		return a.slot < b.slot
	end)

	local function smite(hero: Fighter, power: number): boolean
		if not hero.alive or misses(hero) then
			return false
		end
		local before = hero.hp
		local crit = battle.rng:NextNumber() < boss.critChance
		local damage = rollDamage(battle, boss, power * (if crit then boss.critDamage else 1))
		dealDamage(battle, boss, hero, damage, crit, true, events)
		return hero.hp < before
	end

	local function give(target: Fighter, effect: Effect, seconds: number?, strength: number?): boolean
		if target.side == "Hero" and misses(target) then
			return false
		end
		return applyStatus(target, effect, events, { source = boss, seconds = seconds, strength = strength })
	end

	local charged: Fighter? = nil
	local echoes = {}
	local finish = 0.95 + 0.8 * (1 - boss.hp / boss.maxHp)
	for _, hero in heroes do
		if not PassiveRunner.hidden(battle, hero) and (not charged or hero.energy > charged.energy) then
			charged = hero
		end
		if hero.energy >= BattleConfig.ENERGY_MAX / 2 then
			table.insert(echoes, hero)
		end
	end

	if id == "Ezzon" then
		local visible = {}
		for _, hero in heroes do
			if not PassiveRunner.hidden(battle, hero) then
				table.insert(visible, hero)
			end
		end
		table.sort(visible, function(a, b)
			if a.attack == b.attack then
				return a.slot < b.slot
			end
			return a.attack > b.attack
		end)
		for index = 1, math.min(2, #visible) do
			local hero = visible[index]
			smite(hero, if index == 1 then base else 1.7)
			give(hero, "Despair", 4)
		end
		return
	end

	for index, hero in heroes do
		if id == "Teflan" then
			smite(hero, if hero.statuses.ArmorBreak then 1.75 else base)
			give(hero, "Weaken", 4)
		elseif id == "Hargender" then
			-- Leave the heaviest pan until last.
			if hero ~= charged then
				smite(hero, base)
			end
		elseif id == "Gameon" then
			if smite(hero, base) then
				cast.count += 1
			end
			give(hero, "Moonless")
		elseif id == "Nezzran" then
			smite(hero, base)
			if give(hero, "Slow") then
				cast.count += 1
			end
		elseif id == "Onege" then
			smite(hero, base + 0.25 * (index - 1))
			give(hero, "ArmorBreak", 6)
		elseif id == "Zyraan" then
			local heavy = hero.hp > hero.maxHp / 2
			if heavy then
				cast.count += 1
			end
			smite(hero, if heavy then 1.75 else base)
		elseif id == "Tiamout" then
			smite(hero, base)
			give(hero, "Despair", 4)
		elseif id == "Scataan" then
			smite(hero, base)
			give(hero, "Moonless")
			if hero.alive and hero.hp < hero.maxHp / 2 then
				cast.count += 1
			end
		elseif id == "Arish" then
			smite(hero, base)
		end
	end

	if id == "Hargender" and charged then
		smite(charged, 2.3)
		give(charged, "Seal")
	elseif id == "Gameon" and cast.count > 0 then
		give(boss, "Shield", 8, 0.04 * cast.count)
	elseif id == "Nezzran" and cast.count > 0 then
		give(boss, "Haste", 6, 0.08 * cast.count)
	elseif id == "Zyraan" and cast.count > 0 then
		give(boss, "Guard", 5, 0.08 * cast.count)
	elseif id == "Tiamout" then
		for _, hero in echoes do
			smite(hero, 0.6)
		end
		give(boss, "Might")
	elseif id == "Scataan" and cast.count > 0 then
		give(boss, "Regen")
	elseif id == "Arish" then
		for _, hero in heroes do
			smite(hero, finish)
			give(hero, "Flattened")
		end
		if charged then
			give(charged, "Seal")
		end
	end
end

local ORIGIN_CURSES: { Passives.CurseOption } =
	{ { effect = "Weaken" }, { effect = "Slow" }, { effect = "ArmorBreak" }, { effect = "Blind" }, { effect = "Seal" } }

-- Emperor God's four diamonds are lit: Doom's Judgement falls on every hero and Weakens it, and the
-- count starts over with the diamonds dark.
-- His count starts over, whether Doom's Judgement fell or stopped in his throat (Hush).
function Lasting.countAgain(battle: Battle, raid: RaidRun, emperor: EmperorRun, events: { BattleEvent })
	emperor.judging = false
	emperor.lightAt = battle.elapsed + EMPEROR.LIGHT_EVERY
	raid.view.lit = 0
	emperorSet(battle, raid, emperor)
	tellRaid(raid, events)
end

local function doomsJudgement(
	battle: Battle,
	raid: RaidRun,
	emperor: EmperorRun,
	misses: (Fighter) -> boolean,
	events: { BattleEvent }
)
	local boss = raid.boss
	local heroes = livingHeroes(battle)
	raidCue(raid, events, "Judgement", heroes)
	for _, hero in heroes do
		if misses(hero) then
			continue
		end
		local crit = battle.rng:NextNumber() < boss.critChance
		local damage = rollDamage(battle, boss, EMPEROR.JUDGEMENT_HIT * (if crit then boss.critDamage else 1))
		dealDamage(battle, boss, hero, damage, crit, true, events)
		applyStatus(
			hero,
			"Weaken",
			events,
			{ seconds = EMPEROR.WEAKEN.seconds, strength = EMPEROR.WEAKEN.strength, source = boss }
		)
	end
	Lasting.countAgain(battle, raid, emperor, events)
end

-- An enemy's special goes off: its hit on every hero, then its effects. Its timer starts over.
local function fireSpecial(battle: Battle, fighter: Fighter, events: { BattleEvent })
	local definition = EnemyDefinitions[fighter.defId]
	local move = if definition then definition.special else nil
	if move == nil or not fighter.alive then
		return
	end
	local raid = if battle.raid and battle.raid.boss == fighter then battle.raid else nil
	-- Doom Unleashed: Doom's Dominion on its faster clock, a little weaker, and it burns him.
	local unleashed = raid ~= nil and raid.view.twisted and fighter.defId == "RaidDrDemise"
	fighter.specialTimer = if unleashed
		then RAID.UNLEASHED_COOLDOWN
		elseif fighter.emperor then fighter.emperor.cooldown
		elseif fighter.staged then fighter.staged.cooldown
		else move.cooldown
	local heroes = livingHeroes(battle)
	if #heroes == 0 then
		return
	end
	if isBoss(fighter) then
		-- Like a hero's ultimate, it plays out before the next cut-in.
		battle.ultimateGap = BattleConfig.ULTIMATE_GAP
	end
	-- Not a Word: it stops in its throat.
	if PassiveRunner.hush(battle, fighter, events) then
		if raid and fighter.emperor and raid.view.part == 3 then
			Lasting.countAgain(battle, raid, fighter.emperor, events)
		end
		return
	end
	local dodged: { [Fighter]: boolean } = {}
	local function misses(target: Fighter): boolean
		if target.sanctuary or target.dust or dodged[target] then
			return true
		end
		if not PassiveRunner.jetDodge(target) then
			return false
		end
		dodged[target] = true
		emit(events, { kind = "Miss", source = fighter.id, target = target.id })
		emit(events, { kind = "FighterProc", source = target.id, target = target.id, cue = "Jet" })
		PassiveRunner.dodged(battle, target, fighter, events)
		return true
	end
	if battle.rush and move.hit then
		fireCelestial(battle, fighter, heroes, move.hit, events, misses)
		PassiveRunner.enemySpecial(battle, fighter, events)
		-- As with a hero scene, don't launch a basic attack through the cast.
		fighter.cooldown = math.max(fighter.cooldown, BattleConfig.ULTIMATE_GAP * attackRate(battle, fighter))
		return
	end
	emit(events, { kind = "Ultimate", id = fighter.id })
	if battle.originBoss == fighter or raid or (battle.world and battle.world.boss == fighter) then
		fighter.cooldown = math.max(fighter.cooldown, BattleConfig.ULTIMATE_GAP * attackRate(battle, fighter))
	end
	if raid and fighter.emperor and raid.view.part == 3 then
		doomsJudgement(battle, raid, fighter.emperor, misses, events)
		PassiveRunner.enemySpecial(battle, fighter, events)
		return
	elseif raid and fighter.staged and StagedBosses.cast(battle, raid, misses, events) then
		PassiveRunner.enemySpecial(battle, fighter, events)
		return
	end
	if move.sealFirst then
		for _, hero in heroes do
			if misses(hero) then
				continue
			end
			applyStatus(hero, "Seal", events, { seconds = move.sealFirst, source = fighter })
		end
	end
	local random = move.random
	if random then
		for _ = 1, random.count do
			if #heroes == 0 then
				break
			end
			local picked = heroes[battle.rng:NextInteger(1, #heroes)]
			if misses(picked) then
				continue
			end
			local crit = battle.rng:NextNumber() < fighter.critChance
			dealDamage(
				battle,
				fighter,
				picked,
				rollDamage(battle, fighter, random.hit * (if crit then fighter.critDamage else 1)),
				crit,
				true,
				events
			)
			heroes = livingHeroes(battle)
		end
	end
	if move.breakShields then
		-- Extinction Beam: every Shield it touches burns away first (the effect, a force bubble, the
		-- pet's shields).
		local burned = {}
		for _, hero in heroes do
			if misses(hero) or not (hero.statuses.Shield or hero.barrier > 0 or #hero.shields > 0) then
				continue
			end
			endStatus(hero, "Shield", events)
			if hero.barrier > 0 then
				hero.barrier = 0
				hero.barrierTimer = 0
				emit(events, { kind = "Barrier", id = hero.id, amount = 0, max = hero.barrierMax })
			end
			if #hero.shields > 0 then
				hero.shields = {}
				emit(events, { kind = "PetShield", id = hero.id, amount = 0 })
			end
			syncShield(hero, events)
			table.insert(burned, hero)
		end
		if raid and #burned > 0 then
			raidCue(raid, events, "ShieldsBurned", burned)
		end
	end
	local hit = if unleashed then RAID.UNLEASHED_HIT else move.hit
	if hit and move.delay and raid then
		-- Stones of Ruin and Emperor's Verdict: the ring forms now and bursts `delay` seconds later
		-- (tickRaid).
		table.insert(raid.ruins, battle.elapsed + move.delay)
		hit = nil
	end
	if hit then
		-- Like an ultimate's hit: it can't miss, and each hero gets its own roll.
		for _, hero in heroes do
			if misses(hero) then
				continue
			end
			local crit = battle.rng:NextNumber() < fighter.critChance
			local damage = rollDamage(battle, fighter, (if crit then fighter.critDamage else 1) * hit)
			dealDamage(battle, fighter, hero, damage, crit, true, events)
		end
		heroes = livingHeroes(battle)
	end
	-- World Bosses: Planet Eater devours energy, Galaxy Collapse sets a star on each hero.
	local drain = move.drain
	if drain then
		for _, hero in heroes do
			if misses(hero) then
				continue
			end
			drainEnergy(hero, drain, events)
		end
	end
	if move.stars then
		for _, hero in heroes do
			if misses(hero) then
				continue
			end
			for _ = 1, move.stars do
				addStar(battle, fighter, hero, events)
			end
		end
		heroes = livingHeroes(battle)
	end
	if move.focus then
		local most: Fighter? = nil
		for _, hero in heroes do
			if not PassiveRunner.hidden(battle, hero) and (not most or hero.hp > most.hp) then
				most = hero
			end
		end
		if most and not misses(most) then
			local crit = battle.rng:NextNumber() < fighter.critChance
			dealDamage(
				battle,
				fighter,
				most,
				rollDamage(battle, fighter, move.focus * (if crit then fighter.critDamage else 1)),
				crit,
				true,
				events
			)
			applyStatus(most, "ArmorBreak", events, { source = fighter, seconds = 5 })
		end
	end
	if move.curseSeconds then
		for _, hero in heroes do
			if misses(hero) then
				continue
			end
			PassiveRunner.curse(battle, fighter, hero, ORIGIN_CURSES, move.curseSeconds, events)
		end
	end
	for _, given in move.statuses do
		local options = { seconds = given.seconds, strength = given.strength, source = fighter }
		if given.to == "Allies" then
			for _, ally in battle.fighters do
				if ally.side == "Enemy" and ally.alive then
					applyStatus(ally, given.effect, events, options)
				end
			end
		elseif #heroes == 0 then
			continue
		elseif given.to == "MostEnergy" then
			-- The front one of those with the most.
			local most: Fighter? = nil
			for _, hero in heroes do
				if not PassiveRunner.hidden(battle, hero) and (not most or hero.energy > most.energy) then
					most = hero
				end
			end
			if most and not misses(most) then
				applyStatus(most, given.effect, events, options)
			end
		else
			for _, hero in heroes do
				if misses(hero) then
					continue
				end
				applyStatus(hero, given.effect, events, options)
			end
		end
	end
	PassiveRunner.enemySpecial(battle, fighter, events)
	if unleashed and fighter.alive then
		-- Doom Unleashed burns UNLEASHED_COST of his own max HP each cast; it can fell him.
		local cost = math.max(1, math.round(fighter.maxHp * RAID.UNLEASHED_COST))
		applyLoss(battle, fighter, cost, events, fighter.id, false, false, nil, nil, nil, true)
	end
end

-- Whether the fighter is a boss whose special is charged and could start its cut-in now, but for
-- another ultimate (useSpecial).
local function bossCharged(battle: Battle, fighter: Fighter): boolean
	if not (fighter.alive and isBoss(fighter) and canAct(fighter)) or battle.lab then
		return false
	end
	if fighter.emperor and fighter.emperor.clock ~= "Own" then
		return false
	end
	local special = EnemyDefinitions[fighter.defId].special
	return special ~= nil
		and fighter.specialTimer <= TIMER_DONE
		and fighter.action == "Home"
		and fighter.statuses.Seal == nil
		and nearestOpponent(battle, fighter) ~= nil
end

-- Counts down an enemy's special while it fights (EnemyDefinitions), not while it's Sealed and
-- slower in Despair (specialPace), and uses it when it's ready (fireSpecial): an Ultimate event, then
-- its effects. A boss's waits for its cut-in first.
local function useSpecial(battle: Battle, fighter: Fighter, dt: number, events: { BattleEvent })
	local definition = if fighter.side == "Enemy" then EnemyDefinitions[fighter.defId] else nil
	local move = if definition then definition.special else nil
	if move == nil or fighter.statuses.Seal or (fighter.emperor and fighter.emperor.clock ~= "Own") then
		return
	end
	fighter.specialTimer -= dt * specialPace(battle, fighter)
	if fighter.specialTimer > 0 then
		return
	end
	if not isBoss(fighter) then
		fireSpecial(battle, fighter, events)
		return
	end
	-- A boss's special is its ultimate: the fight stands still for its cut-in (UltimateStart), as for
	-- a hero's, and then it goes off (BattleSim.step). It waits, charged, while another ultimate
	-- plays, while it's on its way to attack or back, and while there's no hero to hit; the heroes'
	-- ultimates wait for it meanwhile (startReadyUltimate).
	fighter.specialTimer = 0
	if battle.cutIn or battle.ultimateGap > 0 or not bossCharged(battle, fighter) then
		return
	end
	battle.cutIn = { fighter = fighter, timer = BattleConfig.ULTIMATE_PAUSE }
	emit(events, { kind = "UltimateStart", id = fighter.id })
end

local function act(battle: Battle, fighter: Fighter, dt: number, events: { BattleEvent }, moved: { Fighter })
	if fighter.turned or not canAct(fighter) then
		return
	end
	if fighter.action == "Entering" then
		-- Fast at first, slowing as it gets there.
		fighter.enterTime += dt
		local share = fighter.enterTime / BattleConfig.ENEMY_ENTER_TIME
		if share >= 1 - TIMER_DONE then
			share = 1
		end
		local eased = 1 - (1 - share) ^ 2
		local x = fighter.enterX + (fighter.homeX - fighter.enterX) * eased
		if x ~= fighter.x then
			fighter.x = x
			table.insert(moved, fighter)
		end
		if share >= 1 then
			fighter.x = fighter.homeX
			fighter.action = "Home"
		end
		return
	end
	if battle.lab and (fighter.side == "Enemy" or fighter.idle) then
		-- TEST LAB dummies just stand there, and so do the tested hero's allies.
		return
	end

	local opponent = nearestOpponent(battle, fighter)
	local canSwing = false
	if opponent then
		-- Haste, Slow and Flattened change how fast the attack timer runs. It may run past 0 by up to
		-- this tick's worth, which the next attack's timer starts with, so a fighter attacks every
		-- attackInterval even when that isn't a whole number of ticks (2026-12-12: before, every
		-- attack came a tick late). A fighter kept from attacking longer doesn't save up attacks.
		local step = dt * attackRate(battle, fighter)
		canSwing = step > 0 -- A venting shooter has to wait even if a melee dash used up the cooldown.
		local busyUntil = fighter.busyUntil
		if busyUntil and battle.elapsed < busyUntil - TIMER_DONE then
			canSwing = false
		end
		-- The first mission is about to hold for the tap: nobody sets off on a new attack.
		if battle.awaitingUltimate and battle.holdFrom then
			canSwing = false
		end
		fighter.cooldown = math.max(fighter.cooldown - step, -step)
		-- Dr Demise's ordinary special would seal the very ultimate being taught.
		if not battle.opening then
			useSpecial(battle, fighter, dt, events)
		end
		if not fighter.alive or battle.cutIn then
			-- A reflected special may have felled the attacker. A boss can also start a cut-in: the fight stands still from here.
			return
		end
	end
	-- The attack's timer restarts as it begins, so a dash doesn't slow a fighter's rhythm down
	-- (unless the trip takes longer than its attackInterval).
	if fighter.action == "Home" and opponent and canSwing and fighter.cooldown <= TIMER_DONE then
		fighter.cooldown += fighter.attackInterval
		if fighter.ranged then
			strike(battle, fighter, opponent, events)
		else
			fighter.action = "Dashing"
			fighter.target = opponent
		end
	end

	if fighter.action == "Dashing" then
		dash(battle, fighter, dt, events, moved)
	elseif fighter.action == "Striking" then
		fighter.strikeTimer -= dt
		if fighter.strikeTimer <= 0 then
			fighter.action = "Returning"
		end
	end
	if fighter.action == "Returning" then
		travel(fighter, fighter.homeX, BattleConfig.DASH_SPEED, dt, moved)
		if isAt(fighter, fighter.homeX) then
			fighter.action = "Home"
		end
	end
end

-- Counts down one of the pet's team effects. Returns its new timer.
local function countDownPetEffect(timer: number, effect: PetEffect, dt: number, events: { BattleEvent }): number
	if timer <= 0 then
		return 0
	end
	timer -= dt
	if timer <= 0 then
		emit(events, { kind = "PetEffect", effect = effect, active = false })
		return 0
	end
	return timer
end

-- One tick of Burn, Poison or Bleed (damage) or Regen (healing) on the fighter.
local function tickEffect(battle: Battle, fighter: Fighter, effect: Effect, status: Status, events: { BattleEvent })
	if effect == "Regen" then
		if canHeal(fighter) and fighter.hp < fighter.maxHp then
			fighter.hp =
				math.min(fighter.maxHp, fighter.hp + math.max(1, math.round(status.value * healScale(fighter))))
			emit(events, { kind = "Heal", id = fighter.id, hp = fighter.hp, revived = false, x = fighter.x })
		end
		return
	end
	local damage = math.max(1, math.round(status.value * damageTakenScale(fighter)))
	local source = status.source
	loseHp(battle, fighter, damage, events, if source then source.id else 0, false, false, nil, nil, effect)
end

-- An enemy's Freeze ran out: the hero who froze it may have a passive for that (Thaw). In a duel each
-- side counts down its own fighters, so the freezer is on the other one.
local function thaw(battle: Battle, fighter: Fighter, source: Fighter?, events: { BattleEvent })
	if source == nil or not source.alive or source.side == fighter.side then
		return
	end
	local rival = battle.rival
	if source.side == "Hero" then
		PassiveRunner.thawed(battle, source, fighter, events)
	elseif rival then
		BattleSim.flipDuel(battle)
		PassiveRunner.thawed(rival, source, fighter, events)
		BattleSim.flipDuel(battle)
	end
end

-- Counts down the fighter's status effects, with their ticks, in StatusEffects.ORDER.
local function tickFighterStatuses(battle: Battle, fighter: Fighter, dt: number, events: { BattleEvent })
	local sleep = fighter.statuses.Stun
	local waking = if sleep then sleep.wake else nil
	for _, effect in StatusEffects.ORDER do
		local status = fighter.statuses[effect]
		if status == nil then
			continue
		end
		status.timer -= dt
		if TICKING[effect] then
			status.tick -= dt
			while status.tick <= TIMER_DONE and fighter.alive and fighter.statuses[effect] == status do
				status.tick += StatusEffects.TICK
				tickEffect(battle, fighter, effect, status, events)
			end
		end
		if not fighter.alive then
			return
		end
		if status.timer <= TIMER_DONE and fighter.statuses[effect] == status then
			endStatus(fighter, effect, events)
			if effect == "Freeze" then
				thaw(battle, fighter, status.source, events)
				if not fighter.alive then
					return
				end
			end
		end
	end
	if waking and not fighter.statuses.Stun then
		applyStatus(
			fighter,
			"Weaken",
			events,
			{ source = waking.owner, strength = waking.strength, seconds = waking.seconds }
		)
	end
end

-- Counts down every fighter's status effects, and Shield Wall's, Pulse Overdrive's and the orders'
-- art, Trickster's Mirage, the pet's effects and shields, and force bubbles.
local function tickStatuses(battle: Battle, dt: number, events: { BattleEvent })
	local teamId = if battle.rival and battle.fighters[1] then battle.fighters[1].id else nil
	if battle.shieldTimer > 0 then
		battle.shieldTimer -= dt
		if battle.shieldTimer <= 0 then
			battle.shieldTimer = 0
			emit(events, { kind = "TeamShield", active = false, id = teamId })
		end
	end
	if battle.boostTimer > 0 then
		battle.boostTimer -= dt
		if battle.boostTimer <= 0 then
			battle.boostTimer = 0
			emit(events, { kind = "TeamBoost", active = false, id = teamId })
		end
	end
	if battle.dodgeTimer > 0 then
		battle.dodgeTimer -= dt
		if battle.dodgeTimer <= 0 then
			battle.dodgeTimer = 0
			emit(events, { kind = "TeamDodge", active = false, id = teamId })
		end
	end
	if battle.hasteTimer > 0 then
		battle.hasteTimer -= dt
		if battle.hasteTimer <= 0 then
			battle.hasteTimer = 0
			emit(events, { kind = "TeamHaste", active = false, id = teamId })
		end
	end
	local pet = battle.pet
	if pet then
		pet.damageTakenTimer = countDownPetEffect(pet.damageTakenTimer, "DamageTaken", dt, events)
		pet.dodgeTimer = countDownPetEffect(pet.dodgeTimer, "Dodge", dt, events)
		pet.hasteTimer = countDownPetEffect(pet.hasteTimer, "Haste", dt, events)
	end
	for _, fighter in battle.fighters do
		if battle.rival and fighter.side == "Enemy" then
			continue
		end
		if #fighter.shields > 0 then
			local kept = {}
			for _, shield in fighter.shields do
				shield.timer -= dt
				if shield.timer > 0 then
					table.insert(kept, shield)
				end
			end
			if #kept < #fighter.shields then
				fighter.shields = kept
				emit(events, { kind = "PetShield", id = fighter.id, amount = shieldTotal(fighter) })
				syncShield(fighter, events)
			end
		end
	end
	for _, fighter in battle.fighters do
		if battle.rival and fighter.side == "Enemy" then
			continue
		end
		if fighter.barrierTimer > 0 then
			fighter.barrierTimer -= dt
			if fighter.barrierTimer <= 0 then
				fighter.barrierTimer = 0
				fighter.barrier = 0
				emit(events, { kind = "Barrier", id = fighter.id, amount = 0, max = fighter.barrierMax })
				syncShield(fighter, events)
			end
		end
	end
	for _, fighter in battle.fighters do
		if battle.rival and fighter.side == "Enemy" then
			continue
		end
		-- A hero turned to dust is out of the fight: its effects wait for it.
		if fighter.alive and not fighter.dust and next(fighter.statuses) ~= nil then
			tickFighterStatuses(battle, fighter, dt, events)
		end
	end
end

-- Counts down the heroes' giant forms (Ultimate.giant) in fighting time, as their passives' buffs
-- are: not during cut-ins or wave breaks.
local function tickGiants(battle: Battle, dt: number, events: { BattleEvent })
	for _, fighter in battle.fighters do
		if battle.rival and fighter.side == "Enemy" then
			continue
		end
		local refuge = fighter.sanctuary
		if refuge then
			refuge.remaining -= dt
			if refuge.remaining <= TIMER_DONE then
				leaveSanctuary(fighter, events)
			end
		end
		local titan = fighter.titan
		if titan then
			titan.timer -= dt
			if titan.timer <= TIMER_DONE then
				fighter.titan = nil
				emit(events, { kind = "Grow", id = fighter.id, scale = drawnScale(fighter) })
			end
		end
		local sized = fighter.sized
		if sized then
			sized.timer -= dt
			if sized.timer <= TIMER_DONE or fighter.statuses[sized.effect] == nil then
				unsize(fighter, events)
			end
		end
		if fighter.giantTimer > 0 then
			fighter.giantTimer -= dt
			if fighter.giantTimer <= TIMER_DONE then
				fighter.giantTimer = 0
				emit(events, { kind = "Giant", id = fighter.id, active = false })
			end
		end
	end
end

-- Charged and free to fire: Seal stops a hero's ultimate, and so does anything it can't act under.
local function isCharged(fighter: Fighter): boolean
	return fighter.side == "Hero"
		and fighter.alive
		and fighter.energy >= BattleConfig.ENERGY_MAX
		and fighter.kineticHits == nil -- a second cast cannot overwrite a pending release
		and fighter.statuses.Seal == nil
		and canAct(fighter)
end

function BattleSim.autoFor(battle: Battle, ownerId: number?): boolean
	local owners = battle.ownerAuto
	if owners and ownerId then
		return owners[ownerId] == true
	end
	return battle.auto
end

-- Taps still come first. AUTO serves the longest-ready hero, front first for
-- ties. Track readiness during the gap so fast front slots cannot starve the back.
local function startReadyUltimate(battle: Battle, events: { BattleEvent })
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" then
			fighter.readySince = if isCharged(fighter) then fighter.readySince or battle.elapsed else nil
		end
	end
	if battle.ultimateGap > 0 or #enemiesInReach(battle) == 0 then
		return
	end
	local parted = if battle.raid then battle.raid.boss.emperor or battle.raid.boss.staged else nil
	if parted and parted.still then
		-- Nothing hurts Emperor God while his next part starts, so no ultimate is wasted on it.
		return
	end
	for _, fighter in battle.fighters do
		if bossCharged(battle, fighter) then
			-- A charged boss goes first (useSpecial), so a team that keeps charging can't hold it off.
			return
		end
	end
	local chosen: Fighter? = nil
	for _, fighter in battle.fighters do
		if isCharged(fighter) and battle.requested[fighter.id] then
			chosen = fighter
			break
		end
	end
	if chosen == nil and (battle.auto or battle.ownerAuto) then
		local oldest = math.huge
		for _, fighter in battle.fighters do
			local since = fighter.readySince
			if fighter.side == "Hero" and since and since < oldest and BattleSim.autoFor(battle, fighter.ownerId) then
				chosen = fighter
				oldest = since
			end
		end
	end
	if chosen then
		chosen.readySince = nil
		battle.requested[chosen.id] = nil
		battle.cutIn = { fighter = chosen, timer = BattleConfig.ULTIMATE_PAUSE }
		emit(events, { kind = "UltimateStart", id = chosen.id })
	end
end

-- The suits a `suits` ultimate's hits draw from, each as likely (Ultimate.suits).
local SUITS: { HeroDefinitions.UltimateSuit } = { "Hearts", "Diamonds", "Clubs", "Spades" }

-- A `snap` blast lands this long after the cast's own effects have run out.
local SNAP_DELAY = 0.05

-- Which enemy a "One" or "Focus" ultimate picks (UltimatePick): whether a beats b. Of the enemies
-- still standing, front to back, the first that no other beats (the front one of those on a tie).
local PICKS: { [HeroDefinitions.UltimatePick]: (Fighter, Fighter) -> boolean } = {
	Front = function(a: Fighter, b: Fighter): boolean
		return a.homeX < b.homeX
	end,
	Back = function(a: Fighter, b: Fighter): boolean
		return a.homeX > b.homeX
	end,
	MostHp = function(a: Fighter, b: Fighter): boolean
		return a.hp > b.hp
	end,
	LeastHp = function(a: Fighter, b: Fighter): boolean
		return a.hp < b.hp
	end,
}

-- Front to back, by places in the line (which an enemy that happens to be dashing or still walking
-- in keeps), so the client can show the hits in the order they land.
local function byPlace(enemies: { Fighter }): { Fighter }
	table.sort(enemies, function(a, b)
		return a.homeX < b.homeX
	end)
	return enemies
end

local function applyFields(battle: Battle, targets: { Fighter }, events: { BattleEvent })
	local active = battle.rangeEffects
	if not active then
		return
	end
	for _, field in active.fields do
		for _, unit in targets do
			if not field.seen[unit.id] then
				field.seen[unit.id] = true
				applyStatus(
					unit,
					field.effect,
					events,
					{ source = field.hero, seconds = field.remaining, strength = field.strength }
				)
			end
		end
	end
end

local function screenLine(battle: Battle): { Fighter }
	local line = {}
	for _, unit in battle.fighters do
		if unit.side == "Enemy" and unit.alive and unit.x <= BattleConfig.ARENA_WIDTH then
			table.insert(line, unit)
		end
	end
	return byPlace(line)
end

-- How long before its hit a bird sets off (the screen shows its dive), and the flock's flight from the
-- moment it forms up.
local DIVE_SECONDS = 0.25
local FLIGHT_SECONDS = 0.75

-- One step of a flock (Ultimate.wingmen). Returns whether it's done.
local function tickFlock(battle: Battle, flock: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter = flock.hero
	if not hero.alive or hero.dust then
		emit(events, { kind = "Wingmen", source = hero.id, stage = "Leave", targets = {} })
		return true
	end
	local line = byPlace(enemiesInReach(battle))
	local function bite(enemy: Fighter, power: number)
		dealDamage(battle, hero, enemy, rollDamage(battle, hero, power), false, true, events)
	end
	local flight: number? = flock.flight
	if flight then
		flight -= dt
		flock.flight = flight
		if flight > TIMER_DONE then
			return false
		end
		for _, enemy in line do
			if enemy.alive then
				bite(enemy, flock.finish)
			end
		end
		return true
	end
	flock.remaining -= dt
	for index, bird in flock.birds do
		if bird.left <= 0 then
			continue
		end
		bird.timer -= dt
		if not bird.diving and bird.timer <= DIVE_SECONDS + TIMER_DONE then
			local prey: Fighter? = bird.target
			if prey == nil or not prey.alive or table.find(line, prey) == nil then
				-- The one with the fewest birds on it, front first.
				prey = nil
				local fewest = math.huge
				for _, enemy in line do
					local count = 0
					for _, other in flock.birds do
						if other ~= bird and other.target == enemy then
							count += 1
						end
					end
					if enemy.alive and count < fewest then
						prey, fewest = enemy, count
					end
				end
				bird.target = prey
			end
			if prey then
				bird.diving = true
				emit(events, {
					kind = "Wingmen",
					source = hero.id,
					stage = "Dive",
					bird = index,
					targets = { prey.id },
				})
			end
		end
		if bird.timer <= TIMER_DONE then
			local prey: Fighter? = bird.target
			if bird.diving and prey then
				if not prey.alive then
					-- Another bird or hero got it on the way down: it swerves to the front one.
					prey = line[1]
				end
				if prey and prey.alive then
					bite(prey, flock.power)
				end
			end
			bird.diving = false
			bird.left -= 1
			bird.timer += 1
		end
	end
	-- Nobody to fly through yet: they keep circling.
	if flock.remaining <= TIMER_DONE and #line > 0 then
		local targets = {}
		for _, enemy in line do
			if enemy.alive then
				table.insert(targets, enemy.id)
			end
		end
		if #targets > 0 then
			flock.flight = FLIGHT_SECONDS
			emit(events, { kind = "Wingmen", source = hero.id, stage = "Flight", targets = targets })
		end
	end
	return false
end

-- One step of an Inside Job (Ultimate.inside). Returns whether it's over.
local function tickInside(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter, target: Fighter, job = run.hero, run.target, run.job
	local function say(cue: string, enemy: Fighter, count: number)
		emit(events, { kind = "FighterProc", source = hero.id, target = enemy.id, cue = cue, count = count })
	end
	local function hit(enemy: Fighter, power: number)
		dealDamage(battle, hero, enemy, rollDamage(battle, hero, power), false, true, events)
	end
	if not hero.alive or hero.dust then
		-- (0: he doesn't come out, he falls.)
		say("InsideOut", target, 0)
		return true
	end
	local function sting(enemy: Fighter)
		run.left -= 1
		say("InsideSting", enemy, job.stings - run.left)
		hit(enemy, job.power)
	end
	run.timer -= dt
	if target.alive then
		if run.timer > TIMER_DONE then
			return false
		end
		-- He makes no attacks in there, but charges up as if he did.
		gainEnergy(
			hero,
			run.gap
				/ BattleConfig.ENERGY_FILL_SECONDS
				* BattleConfig.ENERGY_MAX
				* hero.energyRate
				* PassiveRunner.energyScale(battle, hero),
			events
		)
		if run.left > 0 then
			sting(target)
			run.timer += run.gap
			if target.alive then
				return false
			end
		end
	end
	-- Out: with time up, or because it fell around him.
	if hero.sanctuary == run.refuge then
		hero.sanctuary = nil
	end
	local whole = target.alive
	say("InsideOut", target, if whole then 1 else 2)
	local function richest(): Fighter?
		local best: Fighter? = nil
		for _, enemy in byPlace(enemiesInReach(battle)) do
			if best == nil or enemy.hp > best.hp then
				best = enemy
			end
		end
		return best
	end
	while run.left > 0 do
		local next = richest()
		if next == nil then
			break
		end
		sting(next)
	end
	-- The big hit is for the one he was in, or if that fell for the one with the most HP.
	local main = if whole then target else richest()
	if main then
		hit(main, job.burst)
	end
	for _, enemy in byPlace(enemiesInReach(battle)) do
		if enemy ~= main and enemy.alive then
			hit(enemy, job.splash)
		end
	end
	return true
end

-- Everybody Solos (Ultimate.solos): the next hero's extra attack. Returns whether all have played.
local function tickSolos(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	run.timer -= dt
	if run.timer > TIMER_DONE then
		return false
	end
	run.timer += SOLO_GAP
	while #run.queue > 0 do
		local hero: Fighter = table.remove(run.queue, 1)
		-- (One that can't act sits out, and nobody waits for it.)
		local target = if hero.alive and canAct(hero) then nearestOpponent(battle, hero) else nil
		if target then
			run.played += 1
			emit(events, {
				kind = "FighterProc",
				source = run.hero.id,
				target = hero.id,
				cue = "Solo",
				count = run.played,
				origin = target.id,
			})
			strike(battle, hero, target, events, run.power)
			break
		end
	end
	return #run.queue == 0
end

-- The enemy with the most HP of those a hero can reach, the front one on a tie.
local function richestInReach(battle: Battle): Fighter?
	local best: Fighter? = nil
	for _, enemy in byPlace(enemiesInReach(battle)) do
		if not enemy.sanctuary and not enemy.dust and (best == nil or enemy.hp > best.hp) then
			best = enemy
		end
	end
	return best
end

-- Borrowed Armor (Ultimate.grab): with the time up, the plasma. Returns whether it's over.
local function tickGrab(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter, target: Fighter = run.hero, run.target
	if not hero.alive or hero.dust then
		hero.cover = nil
		return true
	end
	if not target.alive then
		hero.cover = nil
	end
	run.timer -= dt
	if run.timer > TIMER_DONE then
		return false
	end
	hero.cover = nil
	local main = if target.alive then target else richestInReach(battle)
	if main then
		emit(events, { kind = "FighterProc", source = hero.id, target = main.id, cue = "PointBlank" })
		dealDamage(battle, hero, main, rollDamage(battle, hero, run.power), false, true, events)
		for _, enemy in byPlace(enemiesInReach(battle)) do
			if enemy ~= main and enemy.alive then
				dealDamage(battle, hero, enemy, rollDamage(battle, hero, run.splash), false, true, events)
			end
		end
	end
	return true
end

-- Landfall (Ultimate.landfall): the next cut, or the crash. Returns whether it's over.
local function tickLandfall(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	run.timer -= dt
	if run.timer > TIMER_DONE then
		return false
	end
	local hero: Fighter, storm = run.hero, run.storm
	local line = byPlace(enemiesInReach(battle))
	local crash = run.left <= 0
	local power = if crash then storm.crash + math.min(storm.max, storm.each * math.max(0, #line - 1)) else storm.power
	run.timer += storm.every
	run.left -= 1
	if line[1] then
		emit(events, {
			kind = "FighterProc",
			source = hero.id,
			target = line[1].id,
			cue = if crash then "StormCrash" else "StormCut",
			count = storm.cuts - run.left,
		})
	end
	for _, enemy in line do
		if enemy.alive then
			dealDamage(battle, hero, enemy, rollDamage(battle, hero, power), false, true, events)
		end
	end
	return crash
end

-- Spontaneous Combustion's end: the hero is himself again and heals.
local function blazeOver(run: any, events: { BattleEvent })
	local hero: Fighter = run.hero
	if hero.sanctuary == run.refuge then
		hero.sanctuary = nil
	end
	if not hero.alive or hero.dust then
		return
	end
	emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "FireBack" })
	if hero.hp < hero.maxHp and canHeal(hero) then
		hero.hp = math.min(hero.maxHp, hero.hp + math.round(hero.maxHp * run.heal * healScale(hero)))
		emit(events, { kind = "Heal", id = hero.id, hp = hero.hp, revived = false, x = hero.x })
	end
end

-- One step of it (Ultimate.blaze): he runs through the line as fire. Returns whether it's over.
local function tickBlaze(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter = run.hero
	if not hero.alive or hero.dust then
		blazeOver(run, events)
		return true
	end
	run.remaining -= dt
	run.timer -= dt
	if run.left > 0 and run.timer <= TIMER_DONE then
		run.timer += run.gap
		run.left -= 1
		-- He makes no attacks as fire, but charges up as if he did.
		gainEnergy(
			hero,
			run.gap
				/ BattleConfig.ENERGY_FILL_SECONDS
				* BattleConfig.ENERGY_MAX
				* hero.energyRate
				* PassiveRunner.energyScale(battle, hero),
			events
		)
		emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "FireRun" })
		for _, enemy in byPlace(enemiesInReach(battle)) do
			if enemy.alive then
				dealDamage(battle, hero, enemy, rollDamage(battle, hero, run.power), false, true, events)
			end
		end
	end
	if run.remaining > TIMER_DONE then
		return false
	end
	blazeOver(run, events)
	return true
end

-- Belly Flop's end: the hero is back within reach, on the enemy line or, when the wave ended under him,
-- just on his feet.
function Lasting.flopOver(run: any, landed: boolean, events: { BattleEvent })
	local hero: Fighter = run.hero
	if hero.sanctuary == run.refuge then
		hero.sanctuary = nil
	end
	if hero.alive and not hero.dust then
		emit(events, {
			kind = "FighterProc",
			source = hero.id,
			target = hero.id,
			cue = if landed then "FlopLand" else "FlopBack",
		})
	end
end

-- Damage by the hero's size: `share` of his max HP, as an ultimate's hit.
function Lasting.weigh(battle: Battle, hero: Fighter, share: number): number
	return rollDamage(battle, hero, share * hero.maxHp / hero.attack)
end

-- Up he goes (Ultimate.flop), and down he comes. Returns whether that's done.
function Lasting.tickFlop(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter, flop = run.hero, run.flop
	run.timer -= dt
	if hero.alive and not hero.dust and run.timer > TIMER_DONE then
		return false
	end
	Lasting.flopOver(run, true, events)
	if not hero.alive or hero.dust then
		return true
	end
	for _, enemy in byPlace(enemiesInReach(battle)) do
		if enemy.alive then
			dealDamage(battle, hero, enemy, Lasting.weigh(battle, hero, flop.share), false, true, events)
		end
		if enemy.alive then
			applyStatus(enemy, "Stun", events, { seconds = flop.stun + dt, source = hero })
		end
	end
	applyStatus(hero, "Taunt", events, { seconds = flop.taunt + dt, source = hero })
	return true
end

-- The wall (Ultimate.wall): once its time is up he shoves it through the line. Returns whether it's gone.
function Lasting.tickWall(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter = run.hero
	run.remaining -= dt
	local stands = hero.alive and not hero.dust
	if stands and run.remaining > TIMER_DONE then
		return false
	end
	emit(events, {
		kind = "FighterProc",
		source = hero.id,
		target = hero.id,
		cue = if stands then "WallShove" else "WallDown",
	})
	for _, enemy in if stands then byPlace(enemiesInReach(battle)) else {} do
		if enemy.alive then
			dealDamage(battle, hero, enemy, Lasting.weigh(battle, hero, run.share), false, true, events)
		end
	end
	return true
end

-- The crystal goes back into the hero (Ultimate.monolith): it still stood.
function Lasting.crystalBack(run: any, events: { BattleEvent })
	local hero: Fighter = run.hero
	emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "CrystalBack" })
	if hero.hp < hero.maxHp and canHeal(hero) then
		hero.hp = math.min(hero.maxHp, hero.hp + math.round(hero.maxHp * run.heal * healScale(hero)))
		emit(events, { kind = "Heal", id = hero.id, hp = hero.hp, revived = false, x = hero.x })
	end
end

-- The crystal in front of the team: broken, it goes off a moment later. Returns whether it's gone.
function Lasting.tickCrystal(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter = run.hero
	if not hero.alive or hero.dust then
		emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "CrystalGone" })
		return true
	end
	local breaks: number? = run.breaks
	if breaks then
		run.breaks = breaks - dt
		if run.breaks > TIMER_DONE then
			return false
		end
		emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "CrystalBurst" })
		for _, enemy in byPlace(enemiesInReach(battle)) do
			if enemy.alive then
				dealDamage(battle, hero, enemy, rollDamage(battle, hero, run.burst), false, true, events)
			end
		end
		return true
	end
	run.remaining -= dt
	if run.remaining > TIMER_DONE then
		return false
	end
	Lasting.crystalBack(run, events)
	return true
end

-- The living hero with the least HP heals `share` of its max HP. Returns it, or nil if nobody needs it.
function Lasting.mend(battle: Battle, share: number, events: { BattleEvent }): Fighter?
	local lowest: Fighter? = nil
	for _, ally in livingHeroes(battle) do
		if
			ally.hp < ally.maxHp
			and canHeal(ally)
			and (lowest == nil or ally.hp / ally.maxHp < lowest.hp / lowest.maxHp)
		then
			lowest = ally
		end
	end
	if lowest then
		lowest.hp =
			math.min(lowest.maxHp, lowest.hp + math.max(1, math.round(lowest.maxHp * share * healScale(lowest))))
		emit(events, { kind = "Heal", id = lowest.id, hp = lowest.hp, revived = false, x = lowest.x })
	end
	return lowest
end

-- The ships fire one after the other (Ultimate.fleet). Returns whether they're gone.
function Lasting.tickFleet(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter, fleet = run.hero, run.fleet
	local gone = not hero.alive or hero.dust == true
	run.timer -= dt
	if not gone and run.timer <= TIMER_DONE then
		local line = {}
		for _, enemy in enemiesInReach(battle) do
			if not enemy.sanctuary and not enemy.dust then
				table.insert(line, enemy)
			end
		end
		if #line == 0 then
			-- Nobody to shoot at yet: they hold it.
			run.timer = 0
			return false
		end
		local target = line[battle.rng:NextInteger(1, #line)]
		run.timer += 1 / fleet.ships
		run.shots += 1
		local before = #events + 1
		local mended = Lasting.mend(battle, fleet.heal, events)
		-- (Before the heal, which the screen shows with it.)
		table.insert(events, before, {
			kind = "FighterProc",
			source = hero.id,
			target = target.id,
			cue = "ShipShot",
			count = (run.shots - 1) % fleet.ships + 1,
			origin = if mended then mended.id else nil,
		})
		dealDamage(battle, hero, target, rollDamage(battle, hero, fleet.power), false, true, events)
	end
	if not gone and run.shots < fleet.ships * fleet.seconds then
		return false
	end
	emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "ShipsLeave" })
	return true
end

-- The next burger leaves the box (Ultimate.crate): a hero who needs it eats it, or an enemy gets it. With nobody
-- hungry and nobody in place it waits. Returns whether the box is gone.
function Lasting.tickBox(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter, crate = run.hero, run.crate
	if not hero.alive or hero.dust then
		emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "BoxGone" })
		return true
	end
	run.timer -= dt
	if run.timer > TIMER_DONE then
		return false
	end
	local hungry = false
	for _, ally in livingHeroes(battle) do
		hungry = hungry or (ally.hp < ally.maxHp * crate.below and canHeal(ally))
	end
	local before = #events + 1
	local target: Fighter? = if hungry then Lasting.mend(battle, crate.heal, events) else nil
	local fed = target ~= nil
	if not fed then
		local line = {}
		for _, enemy in enemiesInReach(battle) do
			if not enemy.sanctuary and not enemy.dust then
				table.insert(line, enemy)
			end
		end
		target = if #line > 0 then line[battle.rng:NextInteger(1, #line)] else nil
	end
	if target == nil then
		run.timer = 0
		return false
	end
	run.timer += crate.every
	run.left -= 1
	-- (Before the heal, which the screen shows with it.)
	table.insert(events, before, {
		kind = "FighterProc",
		source = hero.id,
		target = target.id,
		cue = if fed then "BoxFeed" else "BoxThrow",
		count = run.left,
	})
	if not fed then
		dealDamage(battle, hero, target, rollDamage(battle, hero, crate.power), false, true, events)
	end
	return run.left <= 0
end

-- A hero's policy (Ultimate.insure): it pays when the hero needs it, or a little at the end. Returns whether
-- it's over.
function Lasting.tickPolicy(policy: any, dt: number, events: { BattleEvent }): boolean
	local holder: Fighter = policy.holder
	policy.remaining -= dt
	local cue: string? = nil
	if not holder.alive or holder.dust then
		cue = "PolicyGone"
	elseif holder.hp < holder.maxHp * policy.below and canHeal(holder) then
		cue = "PolicyPaid"
		holder.hp = math.min(holder.maxHp, holder.hp + math.round(holder.maxHp * policy.heal * healScale(holder)))
	elseif policy.remaining <= TIMER_DONE then
		cue = "PolicyOver"
	end
	if cue == nil then
		return false
	end
	emit(events, { kind = "FighterProc", source = policy.hero.id, target = holder.id, cue = cue })
	if cue == "PolicyPaid" then
		emit(events, { kind = "Heal", id = holder.id, hp = holder.hp, revived = false, x = holder.x })
	elseif cue == "PolicyOver" then
		gainEnergy(holder, policy.energy, events)
	end
	return true
end

-- The attack the enemy is about to make starts over, and if it's on its way it turns back.
function Lasting.unmake(enemy: Fighter)
	enemy.cooldown = math.max(enemy.cooldown, enemy.attackInterval)
	if enemy.action == "Dashing" then
		enemy.action = "Returning"
		enemy.target = nil
	end
end

-- Each enemy in `line` spends its next attack on the one with the most HP, or on the one beside it
-- (Ultimate.accuse). `land` is the hit; the enemy that dealt it goes with it.
function Lasting.accuse(line: { Fighter }, at: string, land: (from: Fighter, target: Fighter) -> ())
	local accused: Fighter? = nil
	for _, enemy in if at == "MostHp" then line else {} do
		if accused == nil or enemy.hp > accused.hp then
			accused = enemy
		end
	end
	for i, enemy in line do
		local target = accused or line[i + 1] or line[i - 1]
		if enemy == accused or target == nil then
			continue
		end
		Lasting.unmake(enemy)
		land(enemy, target)
	end
end

-- The next enemy down the line goes out (Ultimate.blackout). Returns whether it was the last.
function Lasting.tickBlackout(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	run.timer -= dt
	if run.timer > TIMER_DONE then
		return false
	end
	local hero: Fighter, dark = run.hero, run.dark
	run.timer += dark.every
	run.left -= 1
	local first: Fighter? = nil
	local target: Fighter? = nil
	for _, enemy in byPlace(enemiesInReach(battle)) do
		if not enemy.sanctuary and not enemy.dust then
			first = first or enemy
			if target == nil and enemy.homeX > run.lastX then
				target = enemy
			end
		end
	end
	target = target or first
	if target then
		run.lastX = target.homeX
		emit(events, {
			kind = "FighterProc",
			source = hero.id,
			target = target.id,
			cue = "SwitchOff",
			count = dark.count - run.left,
		})
		dealDamage(battle, hero, target, rollDamage(battle, hero, dark.power), false, true, events)
		if target.alive then
			applyStatus(target, "Stun", events, { seconds = dark.every + dt, source = hero })
		end
	end
	return run.left <= 0
end

-- The wheel rolls on (Ultimate.wheel), and hits whoever it gets to. Returns whether it's gone.
function Lasting.tickWheel(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter, wheel = run.hero, run.wheel
	if not hero.alive or hero.dust then
		return true
	end
	local line = byPlace(enemiesInReach(battle))
	if run.time <= 0 then
		local home = run.pass % 2 == 0
		if home and run.pass >= wheel.passes then
			return true
		elseif home and #line == 0 then
			-- Nobody to roll at: he holds it until someone is in place.
			return false
		end
		run.pass += 1
		run.at = if home then 0 else 1
		table.clear(run.hit)
		emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "WheelPass", count = run.pass })
	end
	run.time += dt
	local out = run.pass % 2 == 1
	local part = math.min(1, run.time / (wheel.first - wheel.quicker * (run.pass - 1)))
	local before, now = run.at, if out then part else 1 - part
	run.at = now
	local far = if #line > 0 then line[#line].homeX + WHEEL_PAST else hero.homeX
	for i = 1, #line do
		local enemy = line[if out then i else #line + 1 - i]
		local place = (enemy.homeX - hero.homeX) / (far - hero.homeX)
		local reached = if out then before < place and place <= now else before > place and place >= now
		if reached and enemy.alive and not run.hit[enemy] then
			run.hit[enemy] = true
			dealDamage(battle, hero, enemy, rollDamage(battle, hero, wheel.power), false, true, events)
		end
	end
	if part >= 1 then
		run.time = 0
	end
	return false
end

-- The rings on their way back land, each on the enemy it caught or, if that one is gone, the front one.
-- Returns whether the loan is over: the hero fell, or the last ring is home.
function Lasting.tickLoan(battle: Battle, loan: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter = loan.hero
	for i = #loan.back, 1, -1 do
		local ring = loan.back[i]
		ring.remaining -= dt
		if ring.remaining <= TIMER_DONE and hero.alive then
			table.remove(loan.back, i)
			local target: Fighter? = ring.target
			if target and (not target.alive or target.sanctuary or target.dust) then
				target = byPlace(enemiesInReach(battle))[1]
			end
			if target then
				dealDamage(battle, hero, target, rollDamage(battle, hero, loan.power), false, true, events)
			end
		end
	end
	return not hero.alive or hero.dust == true or (loan.left <= 0 and #loan.back == 0)
end

-- The right hand gives (Ultimate.giveTake).
function Lasting.give(battle: Battle, run: any, events: { BattleEvent })
	local hero: Fighter, hands = run.hero, run.giveTake
	if not hero.alive or hero.dust then
		return
	end
	for _, ally in livingHeroes(battle) do
		emit(events, { kind = "FighterProc", source = hero.id, target = ally.id, cue = "HandGive" })
		applyStatus(ally, "Might", events, { seconds = hands.seconds, strength = hands.might, source = hero })
		if ally ~= hero then
			gainEnergy(ally, hands.energy, events)
		end
	end
end

-- The left hand takes, then the right one gives (Ultimate.giveTake). Returns whether both are done.
function Lasting.tickHands(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter, hands = run.hero, run.giveTake
	run.time += dt
	if not hero.alive or hero.dust then
		return true
	end
	if not run.taken and run.time + TIMER_DONE >= hands.take then
		run.taken = true
		for _, enemy in screenLine(battle) do
			emit(events, { kind = "FighterProc", source = hero.id, target = enemy.id, cue = "HandTake" })
			applyStatus(
				enemy,
				"Weaken",
				events,
				{ seconds = hands.seconds + dt, strength = hands.weaken, source = hero }
			)
			-- (Like a hold a boss resists: never more than one full cooldown away.)
			local definition = EnemyDefinitions[enemy.defId]
			local special = if definition then definition.special else nil
			if special then
				local parted = enemy.emperor or enemy.staged
				local cooldown = if parted then parted.cooldown else special.cooldown
				enemy.specialTimer = math.max(enemy.specialTimer, math.min(enemy.specialTimer + hands.delay, cooldown))
			end
		end
	end
	if run.time + TIMER_DONE < hands.give then
		return false
	end
	Lasting.give(battle, run, events)
	return true
end

-- The beam goes on into the next enemy (Ultimate.pierce). Returns whether it's spent.
function Lasting.tickBeam(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter = run.hero
	run.timer -= dt
	if not hero.alive or hero.dust then
		return true
	elseif run.timer > TIMER_DONE then
		return false
	end
	local target: Fighter? = nil
	for _, enemy in screenLine(battle) do
		if not run.hit[enemy] and not enemy.sanctuary and not enemy.dust then
			target = enemy
			break
		end
	end
	if target == nil then
		return true
	end
	run.hit[target] = true
	run.timer += run.gap
	emit(events, {
		kind = "FighterProc",
		source = hero.id,
		target = target.id,
		cue = "BeamOn",
		count = math.max(1, math.round(100 * run.left / run.power)),
	})
	-- What it takes to fell this one, with its Shields.
	local shield = target.statuses.Shield
	local needs = target.hp + target.barrier + shieldTotal(target) + (if shield then shield.value else 0)
	dealDamage(battle, hero, target, rollDamage(battle, hero, run.left), false, true, events)
	local over = if target.alive then 0 else target.overkill or 0
	run.left *= over / (needs + over)
	return run.left < BEAM_SPENT
end

-- He pounds the ground again (Ultimate.tantrum), and doesn't do anything else meanwhile. Returns whether he has
-- calmed down, or has fallen.
function Lasting.tickTantrum(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter = run.hero
	if not hero.alive or hero.dust then
		return true
	end
	hero.busyUntil = battle.elapsed + 2 * dt
	run.timer -= dt
	if run.timer > TIMER_DONE then
		return false
	end
	run.timer += run.gap
	run.left -= 1
	run.done += 1
	emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "Tantrum", count = run.done })
	for _, enemy in byPlace(enemiesInReach(battle)) do
		if enemy.alive then
			dealDamage(battle, hero, enemy, rollDamage(battle, hero, run.power), false, true, events)
		end
	end
	return run.left <= 0
end

-- The next wall of beams sweeps over the screen (Ultimate.rows). Returns whether it was the second.
function Lasting.tickRows(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	local hero: Fighter, rows = run.hero, run.rows
	run.time += dt
	if not hero.alive or hero.dust then
		return true
	elseif run.time + TIMER_DONE < (if run.stage == 0 then rows.first else rows.second) then
		return false
	end
	run.stage += 1
	emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "RowSweep", count = run.stage })
	for place, enemy in screenLine(battle) do
		if (place % 2 == 1) == (run.stage == 1) then
			dealDamage(battle, hero, enemy, rollDamage(battle, hero, rows.power), false, true, events)
		else
			emit(
				events,
				{ kind = "FighterProc", source = hero.id, target = enemy.id, cue = "RowMiss", count = run.stage }
			)
		end
	end
	return run.stage >= 2
end

-- What goes on in the next wave too, in fighting time: Shared Drive, Zero-Day, On Loan, the wheels and Life
-- Insurance.
function Lasting.tick(battle: Battle, dt: number, events: { BattleEvent })
	local function over(hero: Fighter, cue: string)
		emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = cue })
	end
	local network, exploit = battle.network, battle.exploit
	if network then
		network.remaining -= dt
		if network.remaining <= TIMER_DONE then
			battle.network = nil
			over(network.hero, "DriveOff")
		end
	end
	if exploit then
		exploit.remaining -= dt
		if exploit.remaining <= TIMER_DONE then
			battle.exploit = nil
			over(exploit.hero, "HoleClosed")
		end
	end
	for i = #battle.loans, 1, -1 do
		local loan = battle.loans[i]
		if Lasting.tickLoan(battle, loan, dt, events) then
			table.remove(battle.loans, i)
			over(loan.hero, "LoanOver")
		end
	end
	for i = #battle.wheels, 1, -1 do
		if Lasting.tickWheel(battle, battle.wheels[i], dt, events) then
			table.remove(battle.wheels, i)
		end
	end
	for i = #battle.policies, 1, -1 do
		if Lasting.tickPolicy(battle.policies[i], dt, events) then
			table.remove(battle.policies, i)
		end
	end
	for i = #battle.boxes, 1, -1 do
		if Lasting.tickBox(battle, battle.boxes[i], dt, events) then
			table.remove(battle.boxes, i)
		end
	end
end

-- The team is gone: nothing of its ultimates lasts.
function Lasting.drop(battle: Battle)
	battle.rangeEffects = nil
	battle.network, battle.exploit = nil, nil
	table.clear(battle.loans)
	table.clear(battle.wheels)
	table.clear(battle.policies)
	table.clear(battle.boxes)
	table.clear(battle.blasts)
end

-- The wave is over: whoever is still fire or in the air is back at once, and what else lasted in it ends.
local function endRange(battle: Battle, events: { BattleEvent })
	local active = battle.rangeEffects
	if active then
		for _, run in active.blazes do
			blazeOver(run, events)
		end
		for _, run in active.flops do
			Lasting.flopOver(run, false, events)
		end
		for _, run in active.walls do
			emit(events, { kind = "FighterProc", source = run.hero.id, target = run.hero.id, cue = "WallDown" })
		end
		for _, run in active.giveTakes do
			Lasting.give(battle, run, events)
		end
		for _, run in active.monoliths do
			if run.breaks or not run.hero.alive or run.hero.dust then
				emit(events, { kind = "FighterProc", source = run.hero.id, target = run.hero.id, cue = "CrystalGone" })
			else
				Lasting.crystalBack(run, events)
			end
		end
		for _, run in active.fleets do
			emit(events, { kind = "FighterProc", source = run.hero.id, target = run.hero.id, cue = "ShipsLeave" })
		end
		for _, run in active.tantrums do
			emit(events, { kind = "FighterProc", source = run.hero.id, target = run.hero.id, cue = "TantrumOver" })
		end
		for _, run in active.lifts do
			emit(events, { kind = "FighterProc", source = run.hero.id, target = run.hero.id, cue = "LiftDown" })
		end
	end
	battle.rangeEffects = nil
end

-- The Drop (Ultimate.beats): the next beat, the last one with the silence after it. Returns whether that
-- was it.
local function tickBeats(battle: Battle, run: any, dt: number, events: { BattleEvent }): boolean
	run.timer -= dt
	if run.timer > TIMER_DONE then
		return false
	end
	local hero: Fighter, song = run.hero, run.song
	run.timer += song.gap - song.quicker * run.played
	run.played += 1
	local last = run.played >= song.count
	emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "Beat", count = run.played })
	for _, enemy in byPlace(enemiesInReach(battle)) do
		if enemy.alive then
			dealDamage(battle, hero, enemy, rollDamage(battle, hero, song.power), false, true, events)
		end
		if last and enemy.alive then
			applyStatus(enemy, "Stun", events, { seconds = song.hold + dt, source = hero })
		end
	end
	return last
end

-- Resolve only on fighting steps. No additional deaths or rewards for a shade.
local function tickRange(battle: Battle, dt: number, events: { BattleEvent })
	local active = battle.rangeEffects
	if not active then
		return
	end
	local function cue(hero: Fighter, target: Fighter, name: string, origin: Fighter?)
		emit(events, {
			kind = "FighterProc",
			source = hero.id,
			target = target.id,
			cue = name,
			origin = if origin then origin.id else nil,
		})
	end
	local army = active.army
	if army then
		army.remaining -= dt
		if army.remaining <= TIMER_DONE then
			active.army = nil
		end
	end
	for i = #active.fields, 1, -1 do
		local field = active.fields[i]
		field.remaining -= dt
		if field.remaining <= TIMER_DONE then
			table.remove(active.fields, i)
		end
	end
	if #active.fields > 0 then
		applyFields(battle, enemiesInReach(battle), events)
	end
	for i = #active.loops, 1, -1 do
		local loop = active.loops[i]
		loop.remaining -= dt
		local unit = loop.unit
		if loop.remaining <= TIMER_DONE or not unit.alive then
			table.remove(active.loops, i)
			if unit.alive then
				cue(loop.hero, unit, "Rewind")
				-- Replay actual HP losses once, without reapplying damage modifiers or recording echoes.
				for _, lost in loop.hits do
					if not unit.alive then
						break
					end
					local amount, blocked =
						absorbDamage(loop.hero, unit, math.max(1, math.round(lost * loop.share)), events)
					if not blocked then
						applyLoss(battle, unit, amount, events, loop.hero.id, false, true, nil)
					end
				end
			end
		end
	end
	for i = #active.servants, 1, -1 do
		local servant = active.servants[i]
		local hero, unit = servant.hero, servant.unit
		local power = servant.power
		servant.remaining -= dt
		servant.timer -= dt
		if servant.remaining <= TIMER_DONE or (power and not unit.alive) then
			table.remove(active.servants, i)
			if power then
				unit.turned = nil
				if unit.alive then
					cue(hero, unit, "Boulder")
					dealDamage(battle, hero, unit, rollDamage(battle, hero, power), false, true, events)
				end
			else
				-- (Only for the screen: the shade is spent.)
				cue(hero, unit, "ShadeGone")
			end
		elseif servant.timer <= TIMER_DONE and (not power or (unit.turned and canAct(unit))) then
			for _, victim in byPlace(enemiesInReach(battle)) do
				if victim ~= unit then
					servant.timer += unit.attackInterval
					cue(hero, victim, if power then "Betray" else "ShadeHit", unit)
					dealDamage(battle, hero, victim, math.max(1, math.round(unit.attack)), false, true, events)
					break
				end
			end
		end
	end
	for i = #active.storms, 1, -1 do
		local storm = active.storms[i]
		storm.timer -= dt
		if storm.timer > TIMER_DONE then
			continue
		end
		storm.left -= 1
		storm.timer += storm.gap
		local hero = storm.hero
		local function stormStrike(unit: Fighter, power: number, name: string)
			cue(hero, unit, name)
			dealDamage(battle, hero, unit, rollDamage(battle, hero, power), false, true, events)
		end
		if storm.finish then
			local line = byPlace(enemiesInReach(battle))
			for _, unit in line do
				if unit.alive then
					stormStrike(unit, storm.power, "Twister")
					applyStatus(unit, "Burn", events, { source = hero, strength = storm.burn, seconds = 5 })
				end
			end
			if storm.left == 0 then
				for _, unit in line do
					if unit.alive then
						stormStrike(unit, storm.finish, "FireSweep")
					end
				end
			end
		else
			local line = screenLine(battle)
			if #line > 0 then
				stormStrike(line[battle.rng:NextInteger(1, #line)], storm.power, "Lightning")
			end
		end
		if storm.left <= 0 then
			table.remove(active.storms, i)
		end
	end
	for i = #active.flocks, 1, -1 do
		if tickFlock(battle, active.flocks[i], dt, events) then
			table.remove(active.flocks, i)
		end
	end
	for i = #active.escorts, 1, -1 do
		local escort = active.escorts[i]
		escort.remaining -= dt
		if escort.remaining <= TIMER_DONE then
			table.remove(active.escorts, i)
		end
	end
	for i = #active.insiders, 1, -1 do
		if tickInside(battle, active.insiders[i], dt, events) then
			table.remove(active.insiders, i)
		end
	end
	for i = #active.solos, 1, -1 do
		if tickSolos(battle, active.solos[i], dt, events) then
			table.remove(active.solos, i)
		end
	end
	for i = #active.grabs, 1, -1 do
		if tickGrab(battle, active.grabs[i], dt, events) then
			table.remove(active.grabs, i)
		end
	end
	for i = #active.doubles, 1, -1 do
		local double = active.doubles[i]
		double.remaining -= dt
		if double.remaining <= TIMER_DONE or not double.hero.alive then
			table.remove(active.doubles, i)
		end
	end
	for i = #active.landfalls, 1, -1 do
		if tickLandfall(battle, active.landfalls[i], dt, events) then
			table.remove(active.landfalls, i)
		end
	end
	for i = #active.blazes, 1, -1 do
		if tickBlaze(battle, active.blazes[i], dt, events) then
			table.remove(active.blazes, i)
		end
	end
	for i = #active.beats, 1, -1 do
		if tickBeats(battle, active.beats[i], dt, events) then
			table.remove(active.beats, i)
		end
	end
	for i = #active.watches, 1, -1 do
		local watch = active.watches[i]
		watch.remaining -= dt
		if watch.remaining <= TIMER_DONE then
			table.remove(active.watches, i)
		end
	end
	for i = #active.blackouts, 1, -1 do
		if Lasting.tickBlackout(battle, active.blackouts[i], dt, events) then
			table.remove(active.blackouts, i)
		end
	end
	for i = #active.flops, 1, -1 do
		if Lasting.tickFlop(battle, active.flops[i], dt, events) then
			table.remove(active.flops, i)
		end
	end
	for i = #active.walls, 1, -1 do
		if Lasting.tickWall(battle, active.walls[i], dt, events) then
			table.remove(active.walls, i)
		end
	end
	for i = #active.giveTakes, 1, -1 do
		if Lasting.tickHands(battle, active.giveTakes[i], dt, events) then
			table.remove(active.giveTakes, i)
		end
	end
	for i = #active.beams, 1, -1 do
		if Lasting.tickBeam(battle, active.beams[i], dt, events) then
			table.remove(active.beams, i)
		end
	end
	for i = #active.rows, 1, -1 do
		if Lasting.tickRows(battle, active.rows[i], dt, events) then
			table.remove(active.rows, i)
		end
	end
	for i = #active.monoliths, 1, -1 do
		if Lasting.tickCrystal(battle, active.monoliths[i], dt, events) then
			table.remove(active.monoliths, i)
		end
	end
	for i = #active.fleets, 1, -1 do
		if Lasting.tickFleet(battle, active.fleets[i], dt, events) then
			table.remove(active.fleets, i)
		end
	end
	for i = #active.tantrums, 1, -1 do
		local run = active.tantrums[i]
		if Lasting.tickTantrum(battle, run, dt, events) then
			table.remove(active.tantrums, i)
			emit(events, { kind = "FighterProc", source = run.hero.id, target = run.hero.id, cue = "TantrumOver" })
		end
	end
	for i = #active.lifts, 1, -1 do
		local lift = active.lifts[i]
		lift.remaining -= dt
		if lift.remaining <= TIMER_DONE then
			table.remove(active.lifts, i)
			emit(events, { kind = "FighterProc", source = lift.hero.id, target = lift.hero.id, cue = "LiftDown" })
		end
	end
	if
		not active.army
		and #active.storms + #active.fields + #active.loops + #active.servants + #active.flocks == 0
		and #active.escorts + #active.insiders == 0
		and #active.solos + #active.grabs + #active.doubles + #active.landfalls == 0
		and #active.blazes + #active.beats + #active.watches == 0
		and #active.blackouts + #active.flops + #active.walls == 0
		and #active.giveTakes + #active.beams + #active.rows == 0
		and #active.monoliths + #active.fleets == 0
		and #active.tantrums + #active.lifts == 0
	then
		battle.rangeEffects = nil
	end
end

-- Only called on fighting ticks. Keep cast order when several blasts land together.
-- A late arrival contributes once, for the remaining duration of the original buff.
local function drainLine(
	hero: Fighter,
	drain: { perEnemy: number, seconds: number, seen: { [number]: boolean }, count: number },
	enemies: { Fighter },
	events: { BattleEvent }
)
	local before = drain.count
	for _, enemy in enemies do
		if not drain.seen[enemy.id] then
			drain.seen[enemy.id] = true
			drain.count += 1
		end
	end
	if hero.alive and drain.count > before then
		applyStatus(
			hero,
			"Might",
			events,
			{ source = hero, seconds = drain.seconds, strength = drain.count * drain.perEnemy }
		)
	end
end

local function tickBlasts(battle: Battle, dt: number, events: { BattleEvent })
	local i = 1
	while i <= #battle.blasts do
		local blast = battle.blasts[i]
		if blast.fuse then
			i += 1
			continue
		end
		local zone = blast.zone
		if zone then
			zone.remaining -= dt
			-- Late arrivals get only the remaining slow. Don't reapply on every frame.
			if zone.remaining > TIMER_DONE then
				for _, enemy in enemiesInReach(battle) do
					if not zone.affected[enemy.id] then
						zone.affected[enemy.id] = true
						applyStatus(
							enemy,
							"Slow",
							events,
							{ source = blast.hero, strength = zone.slow, seconds = zone.remaining + dt }
						)
					end
				end
			end
		end
		blast.timer -= dt
		if blast.timer > TIMER_DONE then
			i += 1
			continue
		end
		local waits = blast.waits
		if waits then
			local here, coming = #enemiesInReach(battle), 0
			for _, fighter in battle.fighters do
				if fighter.side == "Enemy" and fighter.alive then
					coming += 1
				end
			end
			if here == 0 or (here < coming and waits > TIMER_DONE) then
				blast.waits = waits - dt
				i += 1
				continue
			end
		end
		table.remove(battle.blasts, i)
		local enemies = if blast.screen then screenLine(battle) else byPlace(enemiesInReach(battle))
		local cut = blast.cut
		if cut then
			-- The original enemy owns the main hit even if its HP rank changed.
			-- If it fell in Limbo, the others still take only splash damage.
			local target = cut.target
			local hero = blast.hero
			emit(events, { kind = "LimboCut", source = hero.id, target = target.id })
			if target.alive then
				dealDamage(battle, hero, target, rollDamage(battle, hero, blast.power), false, true, events)
				-- Status timers are advanced later in this very step. Leave the
				-- full duration on the fresh seal after that tick.
				applyStatus(target, "Seal", events, { seconds = cut.seal + dt, source = hero })
			end
			for _, enemy in enemies do
				if enemy ~= target and enemy.alive and cut.splash > 0 then
					dealDamage(battle, hero, enemy, rollDamage(battle, hero, cut.splash), false, true, events)
				end
			end
			continue
		end
		local fallen = blast.discharge
		if fallen then
			for _, enemy in enemies do
				if enemy ~= fallen and enemy.alive then
					emit(events, {
						kind = "FighterProc",
						source = blast.hero.id,
						target = enemy.id,
						cue = "Discharge",
						origin = fallen.id,
					})
					dealDamage(
						battle,
						blast.hero,
						enemy,
						rollDamage(battle, blast.hero, blast.power),
						false,
						true,
						events
					)
				end
			end
			continue
		end
		local shatter = blast.shatter
		local originals = blast.originals
		if originals then
			enemies = {}
			for _, trapped in originals do
				if trapped.alive then
					table.insert(enemies, trapped)
				end
			end
		end
		local targets = {}
		for _, enemy in enemies do
			table.insert(targets, enemy.id)
		end
		if zone then
			local ended = zone.remaining <= TIMER_DONE
			local growth = zone.growth
			zone.pulse += 1
			emit(
				events,
				{ kind = "ZonePulse", source = blast.hero.id, pulse = zone.pulse, ended = ended, targets = targets }
			)
			-- A growing zone already delivered its first hit on cast. A delayed
			-- eruption deals its one hit only when the zone ends.
			if not ended or not growth then
				local power = blast.power + (zone.pulse - 1) * (growth or 0)
				for _, enemy in enemies do
					if enemy.alive then
						dealDamage(
							battle,
							blast.hero,
							enemy,
							rollDamage(battle, blast.hero, power),
							false,
							true,
							events
						)
					end
				end
			end
			if not ended then
				blast.timer += 1
				table.insert(battle.blasts, i, blast)
				i += 1
			end
			continue
		end
		local pool = blast.pool
		if pool then
			-- A pool's tick: every enemy in place now, also those that walked in since the cast. Its
			-- effect lasts until the pool dries up (the next ticks renew it).
			emit(events, {
				kind = "PoolTick",
				source = blast.hero.id,
				targets = targets,
				final = pool.left == 0,
				loud = if pool.echo then math.round(100 * blast.power / pool.echo) else nil,
			})
			local drain = blast.drain
			if drain then
				drain.seconds -= pool.every
				drainLine(blast.hero, drain, enemies, events)
			end
			for _, enemy in enemies do
				if enemy.alive then
					dealDamage(
						battle,
						blast.hero,
						enemy,
						rollDamage(battle, blast.hero, blast.power),
						false,
						true,
						events
					)
				end
				if enemy.alive and pool.effect then
					applyStatus(enemy, pool.effect, events, {
						seconds = pool.every * pool.left + pool.every + dt,
						strength = pool.strength,
						source = blast.hero,
					})
				end
				local finish = pool.finish
				if finish and pool.left == 0 and enemy.alive and not enemy.sanctuary then
					applyStatus(enemy, finish.effect, events, { seconds = finish.seconds + dt, source = blast.hero })
				end
			end
			if pool.left > 0 then
				table.insert(battle.blasts, i, {
					hero = blast.hero,
					timer = pool.every,
					drain = drain,
					power = blast.power * (if pool.halves then 0.5 else 1),
					carries = blast.carries,
					screen = blast.screen,
					pool = {
						left = pool.left - 1,
						every = pool.every,
						effect = pool.effect,
						strength = pool.strength,
						finish = pool.finish,
						halves = pool.halves,
						echo = pool.echo,
					},
				})
				i += 1
			end
			continue
		end
		local kinetic = blast.kinetic
		if kinetic then
			blast.power += (blast.hero.kineticHits or 0) * kinetic.bonus
			blast.hero.kineticHits = nil
		end
		local swell = blast.swell
		if swell then
			blast.power += math.min(swell.max, swell.hits * swell.perHit)
		end
		if blast.split and #enemies > 0 then
			blast.power /= #enemies
		end
		emit(events, { kind = "DelayedBlast", source = blast.hero.id, targets = targets })
		local fells = blast.fells
		for _, enemy in enemies do
			if fells and enemy.alive and enemy.hp < enemy.maxHp * fells and not isBoss(enemy) then
				-- The sentence (Last Rites). (Nothing reaches a rival who is out of the fight for now.)
				if not enemy.sanctuary and not enemy.dust then
					loseHp(battle, enemy, enemy.hp, events, blast.hero.id, false, true, nil)
				end
			elseif enemy.alive then
				dealDamage(battle, blast.hero, enemy, rollDamage(battle, blast.hero, blast.power), false, true, events)
				if shatter and enemy.alive then
					applyStatus(
						enemy,
						"ArmorBreak",
						events,
						{ seconds = shatter.seconds + dt, strength = shatter.strength, source = blast.hero }
					)
				end
			end
		end
		if blast.noon then
			PassiveRunner.noon(blast.hero, events)
		end
		if blast.calls then
			PassiveRunner.landMissiles(battle, blast.hero, blast.calls, events)
		end
		if kinetic then
			for _, ally in livingHeroes(battle) do
				if ally ~= blast.hero then
					gainEnergy(ally, kinetic.energy, events)
				end
			end
		end
	end
end

local function restoreTeam(battle: Battle, hero: Fighter, ultimate: HeroDefinitions.Ultimate, events: { BattleEvent })
	-- Cleanse first so Moonless cannot block the heal on the same cast.
	if ultimate.cleanse then
		for _, fighter in livingHeroes(battle) do
			PassiveRunner.cleanse(fighter, events, nil)
		end
	end
	local refuge = ultimate.sanctuary
	if refuge then
		local lowest: Fighter? = nil
		for _, ally in livingHeroes(battle) do
			if not lowest or ally.hp / ally.maxHp < lowest.hp / lowest.maxHp then
				lowest = ally
			end
		end
		if lowest then
			lowest.sanctuary = { owner = hero, remaining = refuge.seconds }
			emit(events, { kind = "FighterProc", source = hero.id, target = lowest.id, cue = "Portal" })
			if canHeal(lowest) then
				lowest.hp =
					math.min(lowest.maxHp, lowest.hp + math.round(lowest.maxHp * refuge.heal * healScale(lowest)))
				emit(events, { kind = "Heal", id = lowest.id, hp = lowest.hp, revived = false, x = lowest.x })
			end
		end
	end
	local heal = ultimate.heal
	if heal then
		for _, fighter in livingHeroes(battle) do
			-- (Worked out before the healing; applyStatus makes a Shield weaker under Hex, as this is already.)
			local scale = healScale(fighter)
			local extra = fighter.maxHp * heal * scale - (fighter.maxHp - fighter.hp)
			if ultimate.overflow and extra > 0 and scale > 0 and canHeal(fighter) then
				applyStatus(fighter, "Shield", events, { strength = extra / fighter.maxHp / scale, source = hero })
			end
			if fighter.hp < fighter.maxHp and canHeal(fighter) then
				fighter.hp = math.min(fighter.maxHp, fighter.hp + math.round(fighter.maxHp * heal * healScale(fighter)))
				emit(events, { kind = "Heal", id = fighter.id, hp = fighter.hp, revived = false, x = fighter.x })
			end
		end
	end
	-- Heal survivors before the revival. Team statuses and energy also reach the revived hero.
	local all = ultimate.reviveAll
	if all then
		for _, ally in battle.fighters do
			if ally.side == "Hero" and not ally.alive then
				PassiveRunner.reviveHero(battle, ally, all, events)
			end
		end
	end
	local share = ultimate.reviveFirst
	if share then
		local first: Fighter? = nil
		for _, fighter in battle.fighters do
			if fighter.side == "Hero" and not fighter.alive and (first == nil or fighter.fellAt < first.fellAt) then
				first = fighter
			end
		end
		if first then
			PassiveRunner.reviveHero(battle, first, share, events)
		end
	end
end

-- Fires the hero's ultimate: its `shape` picks the enemies it reaches, and its numbers say what it
-- does to them and to the team (HeroDefinitions.Ultimate). Mimic resolves the last allied cast first.
local function useUltimate(battle: Battle, hero: Fighter, events: { BattleEvent })
	local ultimate = HeroStats.ultimateOf(hero.defId, hero.ascended)
	hero.casts = (hero.casts or 0) + 1
	-- A fighter persists across waves. Restarting spawns a new team with no
	-- memory. Store the resolved cast, never a request, a boss or a pet skill.
	local copied: number? = nil
	if ultimate.kind == "Mimic" and hero.observed then
		local move = Mimic.copy(hero.observed.move)
		if move then
			copied = hero.observed.id
			ultimate = move
		end
	end
	for _, ally in battle.fighters do
		if
			ally.side == "Hero"
			and ally ~= hero
			and ally.ascended
			and HeroStats.ultimateOf(ally.defId, true).kind == "Mimic"
		then
			ally.observed = { id = hero.id, move = ultimate }
		end
	end
	hero.energy = math.max(0, hero.energy - BattleConfig.ENERGY_MAX)
	-- The ultimate takes the hero's turn: his attack timer starts over, and doesn't run out before
	-- the ultimate has played out (ULTIMATE_GAP), so he doesn't run off to attack while the client
	-- still shows him flying to the enemies and back.
	hero.cooldown = math.max(hero.attackInterval, BattleConfig.ULTIMATE_GAP)
	if hero.action == "Dashing" then
		-- He was on his way to attack: the ultimate takes that attack's place, and he heads back.
		hero.action = "Returning"
		hero.target = nil
	end
	battle.ultimateGap = BattleConfig.ULTIMATE_GAP
	emit(events, { kind = "Energy", id = hero.id, energy = math.floor(hero.energy) })
	-- In a duel the rival's Dark Bolt can stop it in the hero's throat (Not a Word).
	local rival = battle.rival
	if rival then
		BattleSim.flipDuel(battle)
		local hushed = PassiveRunner.hush(rival, hero, events)
		BattleSim.flipDuel(battle)
		if hushed then
			return
		end
	end
	-- Draw once for the cast. The client sees the same hand that dealt the damage.
	local handName: string? = nil
	local burst = ultimate.burstPower
	local hands = ultimate.hands
	if hands then
		local total = 0
		for _, hand in hands do
			total += hand.weight
		end
		local roll = battle.rng:NextInteger(1, total)
		for _, hand in hands do
			roll -= hand.weight
			if roll <= 0 then
				handName = hand.name
				burst = hand.power
				break
			end
		end
	end
	if battle.awaitingUltimate then
		battle.awaitingUltimate = nil
	end
	emit(events, { kind = "Ultimate", id = hero.id, copied = copied, hand = handName })
	-- The duds an earlier ultimate left in the ground go off after all, a moment later.
	for _, blast in battle.blasts do
		if blast.fuse then
			blast.fuse = nil
			blast.carries = true
			blast.timer = DUD_DELAY
			emit(events, { kind = "FighterProc", source = blast.hero.id, target = hero.id, cue = "DudsLit" })
		end
		-- One Word is still in the air: the next echo is as loud as the word was.
		local word = if blast.pool then blast.pool.echo else nil
		if word and blast.hero ~= hero and blast.power < word then
			blast.power = word
			emit(events, { kind = "FighterProc", source = blast.hero.id, target = hero.id, cue = "EchoUp" })
		end
	end
	-- Passives that fire on an ultimate, before its hits (Oracle's Might counts for them).
	PassiveRunner.ultimate(battle, hero, events)
	-- Phoenix restores the team before the dive, so the revived allies are present for its hits.
	if ultimate.reviveAll then
		restoreTeam(battle, hero, ultimate, events)
	end
	-- Ultimates never crit, unless the hero's passive says its can (Saber's).
	local canCrit = PassiveRunner.ultimateCrits(hero)

	-- The enemies in place, front to back.
	local targets = byPlace(enemiesInReach(battle))
	local statuses: { UltimateStatus } = ultimate.statuses or {}
	local army = ultimate.army
	if army then
		rangeEffects(battle).army = { hero = hero, remaining = army.seconds, lifetime = army.lifetime }
	end
	if ultimate.field then
		for _, field in ultimate.field do
			table.insert(
				rangeEffects(battle).fields,
				{ hero = hero, remaining = field.seconds, effect = field.effect, strength = field.strength, seen = {} }
			)
		end
		applyFields(battle, targets, events)
	end
	local teamDodge = ultimate.teamDodge
	if teamDodge then
		for _, ally in livingHeroes(battle) do
			PassiveRunner.buff(ally, "dodge", teamDodge.value, teamDodge.seconds)
		end
	end
	local gap = ultimate.lightningGap
	if gap or ultimate.tornado then
		table.insert(rangeEffects(battle).storms, {
			hero = hero,
			timer = gap or 1,
			gap = gap or 1,
			left = if gap then (ultimate.hits or 1) - 1 else 2,
			power = ultimate.power,
			finish = ultimate.tornado,
			burn = if statuses[1] then statuses[1].strength else nil,
		})
	end
	-- He's gone before his hits land, and back `vanish` seconds later.
	local vanish = ultimate.vanish
	if vanish then
		hero.sanctuary = { owner = hero, remaining = vanish, quiet = true }
	end
	-- Price Match: the whole cast hits as hard as the team's best attack would.
	local boost = 1
	local match = ultimate.match
	if match then
		local best = hero
		for _, ally in livingHeroes(battle) do
			if ally.attack > best.attack then
				best = ally
			end
		end
		boost = math.clamp(best.attack / hero.attack, 1, 1 + match)
		if boost > 1 then
			emit(events, { kind = "FighterProc", source = hero.id, target = best.id, cue = "PriceMatch" })
		end
	end
	boost *= PassiveRunner.breakSilence(hero)
	-- Flash Point: a share of the HP he has left goes into it, and it hits harder the more he had.
	local heat = 0
	local fuel = ultimate.fuel
	if fuel then
		heat = math.min(fuel.max, fuel.each * math.floor(10 * hero.hp / hero.maxHp + 1e-6))
		local cost = math.min(hero.hp - 1, math.round(hero.hp * fuel.cost))
		if cost > 0 then
			hero.hp -= cost
			emit(events, { kind = "HpCost", id = hero.id, hp = hero.hp, damage = cost })
			PassiveRunner.hurt(battle, hero, events)
		end
	end
	local function applyGiven(fighter: Fighter, given: UltimateStatus)
		local seconds = given.seconds
		if vanish and given.to == "Self" then
			seconds = (seconds or StatusEffects.DEFINITIONS[given.effect].seconds) + vanish
		end
		local took =
			applyStatus(fighter, given.effect, events, { seconds = seconds, strength = given.strength, source = hero })
		if took and given.size then
			resize(
				fighter,
				given.effect,
				given.size,
				seconds or StatusEffects.DEFINITIONS[given.effect].seconds,
				events
			)
		end
	end
	-- Blind must be active for Radar Sense. Venom is applied before the stings.
	for _, given in statuses do
		if not given.before then
			continue
		end
		if given.to == "Team" then
			for _, ally in livingHeroes(battle) do
				applyGiven(ally, given)
			end
		elseif given.to == "InPlace" then
			for _, enemy in targets do
				applyGiven(enemy, given)
			end
		elseif given.to == "Screen" then
			for _, enemy in battle.fighters do
				if enemy.side == "Enemy" and enemy.alive and enemy.x <= BattleConfig.ARENA_WIDTH then
					applyGiven(enemy, given)
				end
			end
		end
	end
	local function give(fighter: Fighter, to: string)
		for _, given in statuses do
			if given.to == to and not given.before then
				applyGiven(fighter, given)
			end
		end
	end
	-- The ultimate's hold (Stun, Time stop) on the enemy, for its seconds, if its holdTo says this hit
	-- (the `first` one or not) gets it.
	local function hold(enemy: Fighter, first: boolean)
		local effect = ultimate.hold
		local to = ultimate.holdTo or "Hit"
		if effect and (to == "Hit" or (to == "FirstHit") == first) then
			applyStatus(enemy, effect, events, { seconds = ultimate.seconds or 0, source = hero })
		end
	end
	-- Resolve again after every heal. The most injured hero may have changed.
	local function healLowest(share: number, strikeIndex: number?)
		if share <= 0 then
			return
		end
		local lowest: Fighter? = nil
		for _, fighter in livingHeroes(battle) do
			if
				fighter.hp < fighter.maxHp
				and canHeal(fighter)
				and (lowest == nil or fighter.hp / fighter.maxHp < lowest.hp / lowest.maxHp)
			then
				lowest = fighter
			end
		end
		if lowest then
			lowest.hp = math.min(lowest.maxHp, lowest.hp + math.round(lowest.maxHp * share * healScale(lowest)))
			emit(
				events,
				{ kind = "Heal", id = lowest.id, hp = lowest.hp, revived = false, x = lowest.x, strike = strikeIndex }
			)
		end
	end
	local crystals = ultimate.crystals
	if crystals then
		local count = PassiveRunner.takeSplinters(hero)
		heat += math.min(crystals.max, crystals.each * count)
		emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "Garden", count = count })
	end
	local hits = 0
	local pass: number? = nil
	local passFirst = false
	-- The enemy that deals the hit being resolved, and how often the ultimate's own hits come (accuse).
	local dealer: Fighter? = nil
	local times = 1
	-- More hits of the same blow are coming (Ultimate.alone): only the last one holds, or a boss's special
	-- would be put off once for each.
	local more = false
	local function tagHit(before: number, target: Fighter)
		if not pass then
			return
		end
		for index = before + 1, #events do
			local event: any = events[index]
			local kind = event.kind
			-- A hit that's blocked whole is still in its scene, so it needs its pass too.
			if
				event.source == hero.id
				and (
					(kind == "Hit" and event.ultimate and event.target == target.id)
					or (kind == "Barrier" and event.blocked and event.id == target.id)
					or (kind == "Miss" and event.target == target.id)
				)
			then
				event.pass = pass
				event.from = if dealer then dealer.id else nil
				return
			end
		end
	end
	-- Every enemy it reached, for its finisher, and how often each was hit (Ultimate.often).
	local struck: { Fighter } = {}
	local landed: { [Fighter]: number } = {}
	-- What the ultimate does to an enemy it reaches: its hit (none with no power), then the effects
	-- that go to each enemy it hits and its hold (so the client shows them all when the hit lands).
	local function hit(target: Fighter, multiplier: number?, isBurst: boolean?)
		-- An earlier hit can trigger Hellfire and clear a later target
		-- from the splash or burst before its turn in the snapshot.
		if not target.alive then
			return
		end
		table.insert(struck, target)
		local power = (multiplier or ultimate.power) * boost
		local lowHp = ultimate.lowHp
		if not isBurst and lowHp and target.hp < target.maxHp * lowHp.below then
			power *= lowHp.times
		end
		local suits = ultimate.suits
		local suit: HeroDefinitions.UltimateSuit? = nil
		if suits then
			suit = SUITS[battle.rng:NextInteger(1, #SUITS)]
			if suit == "Spades" then
				power *= suits.spades
			end
		end
		local before = #events
		if power > 0 then
			local crit = canCrit
				and battle.rng:NextNumber() < hero.critChance + PassiveRunner.borrowedCrit(battle, hero)
			local damage = rollDamage(battle, hero, power * (if crit then hero.critDamage else 1))
			dealDamage(battle, hero, target, damage, crit, true, events)
		elseif target.raidFake and battle.raid then
			-- A control-only ultimate also reveals a fake, even without damage.
			fakeHit(battle, battle.raid, target, events, hero.id, false, true, nil, nil, nil)
		elseif target.emperor and battle.raid then
			-- And it breaks one of Emperor God's seals, or puts out a diamond.
			emperorTook(battle, battle.raid, target.emperor, hero, false, events)
		elseif target.staged and battle.raid then
			StagedBosses.took(battle, battle.raid, hero, 0, true, true, events)
		end
		tagHit(before, target)
		if suits and suit then
			-- The suit goes with the hit's event, so the scene shows it on that card.
			for index = before + 1, #events do
				local event: any = events[index]
				if event.kind == "Hit" and event.source == hero.id and event.target == target.id then
					event.suit = suit
					break
				end
			end
			if suit == "Hearts" then
				healLowest(suits.heal)
			elseif target.alive and (suit == "Diamonds" or suit == "Clubs") then
				local given = if suit == "Diamonds" then suits.diamonds else suits.clubs
				applyStatus(
					target,
					if suit == "Diamonds" then "ArmorBreak" else "Burn",
					events,
					{ seconds = given.seconds, strength = given.strength, source = hero }
				)
			end
		end
		hits += 1
		if ultimate.doses then
			PassiveRunner.dose(hero, target, events)
		end
		if not ultimate.board or (pass or 0) <= 3 then
			give(target, "Hit")
		end
		if pass and pass == ultimate.hits then
			give(target, "LastPass")
		end
		if pass == nil then
			give(target, "OpeningHit")
		end
		give(target, if hits == 1 then "FirstHit" else "OtherHits")
		landed[target] = (landed[target] or 0) + 1
		if landed[target] == ultimate.often then
			give(target, "Often")
		end
		if not more and (not ultimate.lastHold or pass == ultimate.hits) then
			hold(target, if ultimate.pulses then passFirst else hits == 1)
		end
		local curse = ultimate.curse
		if curse then
			PassiveRunner.curse(battle, hero, target, curse.pool, curse.seconds, events)
		end
	end
	-- The enemies still standing, front to back.
	local function standing(): { Fighter }
		local list = {}
		for _, enemy in targets do
			if enemy.alive then
				table.insert(list, enemy)
			end
		end
		return list
	end
	-- Of the enemies still standing, the one `better` picks over all others.
	local function pick(better: (Fighter, Fighter) -> boolean): Fighter?
		local best: Fighter? = nil
		for _, enemy in standing() do
			if best == nil or better(enemy, best) then
				best = enemy
			end
		end
		return best
	end
	-- Hits each enemy of the list still standing, in order.
	local function hitAll(enemies: { Fighter }, power: number?)
		for _, enemy in enemies do
			if enemy.alive then
				hit(enemy, power)
			end
		end
	end
	-- `hits` times, the enemy `better` picks then (one that falls hands the rest on to the next).
	local function hitPicked(better: (Fighter, Fighter) -> boolean)
		local target: Fighter? = nil
		local mark = ultimate.markArmor
		if mark then
			target = pick(better)
			if target then
				applyStatus(
					target,
					"ArmorBreak",
					events,
					{ source = hero, seconds = mark.seconds, strength = mark.strength }
				)
			end
		end
		local shatter = ultimate.shatter
		for step = 1, times * (ultimate.hits or 1) do
			if not ultimate.lockTarget or not target or not target.alive then
				target = pick(better)
			end
			if target == nil then
				break
			end
			if shatter then
				-- Odd passes are the throws, even ones what each throw shatters over.
				pass = 2 * step - 1
			end
			hit(target)
			if shatter then
				pass = 2 * step
				hitAll(standing(), shatter)
			end
		end
		if ultimate.burstPoison and target and target.alive then
			local poison = target.statuses.Poison
			if poison then
				-- Keep the status through damage so a lethal burst triggers Venom Feast.
				-- Match the capped and rounded damage of each remaining tick.
				local ticks =
					math.max(0, 1 + math.floor((poison.timer - poison.tick + TIMER_DONE) / StatusEffects.TICK))
				if ticks > 0 then
					local damage = ticks * math.max(1, math.round(poison.value * damageTakenScale(target)))
					local before = #events
					pass = 2
					PassiveRunner.dealt(battle, hero, target, events)
					loseHp(battle, target, damage, events, hero.id, false, true, nil)
					tagHit(before, target)
				end
				if target.alive then
					endStatus(target, "Poison", events)
				end
			end
		end
	end
	-- Gives every living hero the effect for the ultimate's seconds.
	local function teamStatus(effect: Effect, strength: number)
		for _, fighter in livingHeroes(battle) do
			applyStatus(
				fighter,
				effect,
				events,
				{ seconds = ultimate.seconds or 0, strength = strength, source = hero }
			)
		end
	end

	-- `amount` HP off the enemy, soaked by its Shields and changed by nothing else (Greatest Hits,
	-- Liquidation). Nothing reaches a rival who is out of the fight for now.
	local function exact(enemy: Fighter, amount: number)
		if not enemy.alive or enemy.sanctuary or enemy.dust or amount <= 0 then
			return
		end
		local before = #events
		local left, blocked = absorbDamage(hero, enemy, math.max(1, math.round(amount)), events)
		PassiveRunner.dealt(battle, hero, enemy, events)
		if not blocked then
			loseHp(battle, enemy, left, events, hero.id, false, true, nil)
		end
		tagHit(before, enemy)
	end

	-- Greatest Hits: the hardest hits of the battle again, the hardest last. What isn't recorded yet is
	-- his own attack.
	local replay = ultimate.replay
	if replay then
		local discs = {}
		for i = 1, replay.hits do
			discs[i] = math.min(battle.records[i] or hero.attack, replay.max * hero.attack * hero.special)
		end
		table.sort(discs)
		for i, amount in discs do
			pass = i
			local target = pick(PICKS.MostHp)
			if target then
				exact(target, amount)
			end
		end
		pass = replay.hits + 1
	end

	-- They turn on each other before the hero's own hits.
	local accuse = ultimate.accuse
	if accuse then
		local line = {}
		for _, enemy in targets do
			if enemy.alive and not enemy.sanctuary and not enemy.dust then
				table.insert(line, enemy)
			end
		end
		pass = 1
		if #line < 2 then
			times = accuse.alone
		else
			Lasting.accuse(line, accuse.at, function(from: Fighter, target: Fighter)
				dealer = from
				hit(target, accuse.power)
			end)
			dealer = nil
		end
		pass = 2
	end

	local shape = ultimate.shape
	local screen: { Fighter }? = nil
	if shape == "One" then
		local target = pick(PICKS[ultimate.pick or "Front"])
		local whisper = ultimate.whisper
		if target and whisper then
			local boulder = whisper.power
			if isBoss(target) then
				-- A lone boss takes the debris that would have hit two other enemies.
				boulder = whisper.bossPower + (if #targets == 1 then 2 * (ultimate.splash or 0) else 0)
				applyStatus(target, "Despair", events, { source = hero, seconds = whisper.seconds, strength = 0.4 })
			else
				target.turned = true
			end
			local servants = rangeEffects(battle).servants
			for i = #servants, 1, -1 do
				if servants[i].unit == target and servants[i].power then
					table.remove(servants, i)
				end
			end
			table.insert(servants, {
				hero = hero,
				unit = target,
				remaining = whisper.seconds,
				timer = 0.3,
				power = boulder,
			})
			emit(events, { kind = "FighterProc", source = hero.id, target = target.id, cue = "Whisper" })
		end
		local limbo = ultimate.limbo
		if target and limbo then
			local held = applyStatus(target, "Stun", events, { seconds = limbo.seconds, source = hero })
			emit(events, { kind = "Limbo", source = hero.id, target = target.id, held = held })
			table.insert(battle.blasts, {
				hero = hero,
				timer = limbo.seconds,
				power = ultimate.power,
				cut = { target = target, splash = ultimate.splash or 0, seal = limbo.seal },
			})
		elseif target then
			-- Mark before damage so a lethal cane strike also earns the bounty.
			local bounty = ultimate.bounty
			if bounty then
				target.bounty = { source = hero.id, expires = battle.elapsed + bounty.seconds, energy = bounty.energy }
				emit(events, { kind = "Bounty", source = hero.id, target = target.id, active = true })
			end
			hit(target)
			-- The splash goes on through the rest of the line.
			local splash = ultimate.splash
			if splash then
				for _, enemy in standing() do
					if enemy ~= target then
						hit(enemy, splash)
					end
				end
			end
		end
	elseif shape == "Front" then
		-- The enemies within reach of the front of their line. Measured by places in the line, so an
		-- enemy that happens to be dashing doesn't move the front.
		local frontX = math.huge
		for _, enemy in targets do
			frontX = math.min(frontX, enemy.homeX)
		end
		local front = {}
		for _, enemy in targets do
			if enemy.homeX <= frontX + (ultimate.reach or 0) then
				table.insert(front, enemy)
			end
		end
		hitAll(front)
	elseif shape == "InPlace" then
		local grip = ultimate.seize
		if grip then
			local victim = pick(PICKS.MostHp)
			if victim then
				applyStatus(victim, "Stun", events, { seconds = grip.seconds, source = hero })
				applyStatus(
					victim,
					"ArmorBreak",
					events,
					{ seconds = grip.duration, strength = grip.armor, source = hero }
				)
			end
			for _, enemy in targets do
				pass = if enemy == victim then 2 else 1
				hit(enemy)
			end
		else
			local places = ultimate.placePower
			local crowd = ultimate.crowd
			local same = if crowd
				then ultimate.power + math.min(crowd.max, crowd.each * (#targets - 1))
				else ultimate.power + heat
			for place, enemy in targets do
				local count = if #targets == 1 then ultimate.alone or 1 else 1
				for i = 1, count do
					if enemy.alive then
						more = i < count
						hit(enemy, if places then places[math.min(place, #places)] else same)
					end
				end
			end
		end
	elseif shape == "Screen" then
		-- Unlike the other shapes it also reaches the enemies still walking in to their places (a
		-- stunned one stops where it is).
		local onScreen = {}
		screen = onScreen
		for _, fighter in battle.fighters do
			if fighter.side == "Enemy" and fighter.alive and fighter.x <= BattleConfig.ARENA_WIDTH then
				table.insert(onScreen, fighter)
			end
		end
		-- HP loss ranks current HP. Other screen attacks use places or current positions.
		local loop = ultimate.timeLoop
		if loop then
			for _, unit in onScreen do
				table.insert(
					rangeEffects(battle).loops,
					{ hero = hero, unit = unit, remaining = loop.seconds, share = loop.share, hits = {} }
				)
			end
		end
		local loss = ultimate.hpLoss
		if loss then
			-- Snapshot targets and amounts before the first hit. Ties go front to back.
			table.sort(onScreen, function(a, b)
				if a.hp ~= b.hp then
					return a.hp > b.hp
				end
				return if a.homeX == b.homeX then a.id < b.id else a.homeX < b.homeX
			end)
			local losses: { number } = {}
			for i = 1, math.ceil(#onScreen / 2) do
				local target = onScreen[i]
				local def = EnemyDefinitions[target.defId]
				local share = if def and def.boss
					then loss.boss
					elseif def and def.elite then loss.elite
					else loss.normal
				losses[i] = math.ceil(target.hp * share)
			end
			-- HP loss has no attack roll, crit, origin multiplier, lifesteal or reflect. A World Boss
			-- takes a normal hit instead: his HP is the pool every server shares.
			local world = battle.world
			for i, amount in losses do
				local target = onScreen[i]
				if world and target == world.boss then
					hit(target, loss.worldBoss)
					continue
				end
				local remaining, blocked = absorbDamage(hero, target, amount, events)
				if not blocked then
					local lost = math.min(remaining, math.max(0, target.hp - 1))
					loseHp(battle, target, lost, events, hero.id, false, true, nil)
				end
			end
		else
			if ultimate.byPosition then
				table.sort(onScreen, function(a, b)
					return a.x < b.x
				end)
			else
				byPlace(onScreen)
			end
			-- Keep the same screen snapshot for each pass. hitAll skips the fallen.
			for step = 1, ultimate.hits or 1 do
				pass = step
				hitAll(onScreen, ultimate.power + (pass - 1) * (ultimate.growth or 0))
			end
		end
	elseif shape == "Focus" then
		local grip = ultimate.seize
		local blades = ultimate.blades
		if grip or blades then
			local focus = pick(PICKS.MostHp)
			if focus then
				if grip then
					applyStatus(focus, "Stun", events, { seconds = grip.seconds, source = hero })
					applyStatus(
						focus,
						"ArmorBreak",
						events,
						{ seconds = grip.duration, strength = grip.armor, source = hero }
					)
				end
				for _ = 1, ultimate.hits or 1 do
					if not focus.alive then
						break
					end
					hit(focus)
				end
				if blades then
					pass = 2
					for _, enemy in standing() do
						if enemy ~= focus then
							hit(enemy, blades.power)
						end
					end
					pass = 3
					local final = if focus.alive then focus else pick(PICKS.MostHp)
					if final then
						hit(final, blades.finish)
					end
				end
			end
		else
			hitPicked(PICKS[ultimate.pick or "Front"])
		end
	elseif shape == "Weakest" then
		hitPicked(PICKS.LeastHp)
	elseif shape == "Random" then
		local amount = if gap then 1 else ultimate.hits or 1
		if ultimate.chargeBolts then
			amount += PassiveRunner.staticCharges(hero)
		end
		for _ = 1, amount do
			local line = if gap or ultimate.flare then screenLine(battle) else standing()
			if #line == 0 then
				break
			end
			local victim = line[battle.rng:NextInteger(1, #line)]
			hit(victim, ultimate.power + (if victim.statuses.Burn then ultimate.flare or 0 else 0))
		end
	elseif shape == "Ends" then
		local line = standing()
		if #line > 0 then
			hit(line[#line])
			local front = standing()[1]
			if front then
				hit(front)
			end
		end
	elseif shape == "FirstTwo" then
		local line = standing()
		for place = 1, 2 do
			local enemy = line[math.min(place, #line)]
			if enemy then
				hit(enemy)
			end
		end
	elseif shape == "CountIn" then
		local volleys = ultimate.hits or 1
		for volley = 1, volleys do
			pass = volley
			local line = standing()
			for bolt = 1, volley do
				-- The last volley goes at one enemy, the others along the line.
				local enemy = if volley == volleys then pick(PICKS.MostHp) else line[math.min(bolt, #line)]
				if enemy then
					hit(enemy)
				end
			end
		end
	elseif shape == "Doubling" then
		for round = 1, ultimate.hits or 1 do
			pass = round
			for _ = 1, 2 ^ (round - 1) do
				local line = standing()
				if #line == 0 then
					break
				end
				hit(line[battle.rng:NextInteger(1, #line)])
			end
		end
	elseif shape == "Rings" then
		-- Reach is by original place. A casualty cannot pull the fourth enemy into ring three.
		local armor = ultimate.ringBreak
		for ring = 1, ultimate.hits or 1 do
			pass = ring
			for place = 1, math.min(ring, #targets) do
				local enemy = targets[place]
				hit(enemy)
				if armor and enemy.alive then
					applyStatus(
						enemy,
						"ArmorBreak",
						events,
						{ source = hero, seconds = armor.seconds, strength = armor.strength * (ring - place + 1) }
					)
				end
			end
		end
	elseif shape == "Passes" then
		local untilFall = ultimate.untilFall
		local steps = ultimate.hits or 1
		for step = 1, steps do
			pass = step
			local pulses = ultimate.pulses
			local line = standing()
			for index, enemy in line do
				passFirst = index == 1
				hit(enemy, if pulses then pulses[step] else nil)
			end
			if untilFall and #standing() < #line then
				-- Something broke. That will do.
				emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "Broke", count = step })
				if step < steps then
					gainEnergy(hero, (steps - step) * untilFall.energy, events)
				end
				break
			end
		end
		if ultimate.board then
			local line = screenLine(battle)
			pass = 4
			hitAll(line, ultimate.board)
			pass = 5
			for i = #line, 1, -1 do
				hit(line[i], ultimate.board)
			end
		end
	elseif shape == "Sweep" then
		-- Each hit goes to the next enemy standing along the line from the last one hit (by places),
		-- so one that falls is simply skipped. At the back it starts over at the front, or with
		-- `bounce` turns around (and at the front again).
		local lastX = -math.huge
		local forward = true
		local swings = ultimate.hits or 1
		local missing = ultimate.missingHits
		if missing then
			swings += math.clamp(
				math.floor((hero.maxHp - hero.hp) / (hero.maxHp * missing.step) + 1e-6),
				0,
				missing.max
			)
		end
		for _ = 1, swings do
			local line = standing()
			if #line == 0 then
				break
			end
			local function nextAlong(ahead: boolean): Fighter?
				local found: Fighter? = nil
				for _, enemy in line do
					local beyond = if ahead then enemy.homeX > lastX else enemy.homeX < lastX
					if beyond and (found == nil or math.abs(enemy.homeX - lastX) < math.abs(found.homeX - lastX)) then
						found = enemy
					end
				end
				return found
			end
			local target = nextAlong(forward)
			if target == nil then
				if not ultimate.bounce then
					target = line[1]
				else
					forward = not forward
					-- With one enemy left it takes every bounce.
					target = nextAlong(forward) or line[1]
				end
			end
			local even = ultimate.evenStrike
			if even then
				pass = hits + 1
				local white = pass % 2 == 0
				hit(target, if white then even.power else ultimate.power)
				if white then
					healLowest(even.heal, pass)
				elseif target.alive then
					give(target, "OddHit")
				end
			else
				hit(target, ultimate.power + (ultimate.growth or 0) * hits)
			end
			lastX = target.homeX
		end
	end

	-- Liquidation: every enemy pays back a share of what he has taken from it, the opening hits included.
	local closing = ultimate.cashOut
	if closing then
		pass = 2
		for _, enemy in standing() do
			local taken = enemy.takenFrom
			local due = math.min(
				closing.share * (if taken then taken[hero.id] or 0 else 0),
				closing.max * hero.attack * hero.special
			)
			exact(enemy, due)
		end
	end

	-- The Great Equalizer: the weakest one is struck, then every other one is brought down to it.
	local even = ultimate.equalize
	if even then
		local weakest: Fighter? = nil
		local others = {}
		for _, enemy in standing() do
			if not enemy.sanctuary and not enemy.dust then
				table.insert(others, enemy)
				if weakest == nil or enemy.hp / enemy.maxHp < weakest.hp / weakest.maxHp then
					weakest = enemy
				end
			end
		end
		if weakest then
			local alone = #others == 1
			pass = 4
			hit(weakest, if alone then even.max else even.strike)
			pass = 5
			local left = if weakest.alive then weakest.hp / weakest.maxHp else 0
			for _, enemy in others do
				if enemy ~= weakest and enemy.alive then
					-- (With nothing left of the weakest one there's no share to stop at.)
					local most = even.max * hero.attack * hero.special
					exact(enemy, if left > 0 then math.min(most, enemy.hp - left * enemy.maxHp) else most)
				end
			end
		end
	end

	-- Follow-ups resolve against surviving targets after the first phase.
	-- The pin stays on one enemy. Hammers use distinct targets and reach entrants.
	local follow = ultimate.followUp
	if follow then
		pass = 4 -- after up to three opening passes
		local used: { [Fighter]: boolean } = {}
		local pinned: Fighter? = nil
		local better = PICKS[follow.pick]
		for _ = 1, follow.hits do
			local best = pinned
			if best == nil then
				for _, enemy in screen or targets do
					if enemy.alive and not used[enemy] and (best == nil or better(enemy, best)) then
						best = enemy
					end
				end
			end
			if best == nil or not best.alive then
				break
			end
			if follow.pin and not pinned then
				pinned = best
				applyStatus(best, "Stun", events, { seconds = follow.pin, source = hero })
				if follow.seal then
					applyStatus(best, "Seal", events, { seconds = follow.seal, source = hero })
				end
			end
			if follow.distinct then
				used[best] = true
			end
			hit(best, follow.power)
			if follow.whileKills and best.alive then
				give(best, "Finisher")
				break
			end
		end
	end
	local back = ultimate.returnPower
	if back then
		for i = #targets, 1, -1 do
			local enemy = targets[i]
			if enemy.alive then
				hit(enemy, back)
				if enemy.alive then
					give(enemy, "Return")
				end
			end
		end
	end
	if burst then
		local effect = ultimate.burstDoubleOn
		-- How many of the earlier hits each enemy took (burstPerHit), before the burst adds its own.
		local taken: { [Fighter]: number } = {}
		for _, enemy in struck do
			taken[enemy] = (taken[enemy] or 0) + 1
		end
		for _, enemy in standing() do
			-- Mark empowered contacts separately so the client sees the same
			-- result even if the status expires or the target falls on impact.
			local doubled = effect ~= nil and enemy.statuses[effect] ~= nil
			pass = if doubled then 3 else 2
			local power = burst + (ultimate.burstPerHit or 0) * (taken[enemy] or 0)
			hit(enemy, if doubled then 2 * power else power, true)
			if enemy.alive then
				give(enemy, "Burst")
			end
		end
	end

	-- Apply after the entire opening wave, so it cannot echo into itself.
	local resonance = ultimate.resonance
	if resonance then
		for _, enemy in struck do
			if enemy.alive then
				enemy.resonance =
					{ source = hero, untilTime = battle.elapsed + resonance.seconds, share = resonance.share }
			end
		end
	end
	local loose = ultimate.discharge
	if loose then
		for _, enemy in struck do
			if enemy.alive then
				enemy.charged = {
					source = hero,
					untilTime = battle.elapsed + loose.seconds,
					power = loose.power,
				}
			end
		end
	end
	local wire = ultimate.wire
	if wire and wire.all then
		local knot = {}
		for _, enemy in struck do
			if enemy.alive then
				table.insert(knot, enemy)
			end
		end
		for _, enemy in knot do
			enemy.tied = { with = knot, source = hero, untilTime = battle.elapsed + wire.seconds, share = wire.share }
		end
	end
	local first, second = struck[1], struck[2]
	if wire and not wire.all and first and second and first ~= second and first.alive and second.alive then
		local untilTime = battle.elapsed + wire.seconds
		first.wired = { partner = second, source = hero, untilTime = untilTime, share = wire.share }
		second.wired = { partner = first, source = hero, untilTime = untilTime, share = wire.share }
	end
	local wingmen = ultimate.wingmen
	if wingmen then
		-- They set off one after the other, so their dives don't fall together.
		local birds = {}
		for i = 1, wingmen.birds do
			table.insert(birds, { timer = 0.9 * i / wingmen.birds, diving = false, left = wingmen.seconds })
		end
		table.insert(rangeEffects(battle).flocks, {
			hero = hero,
			remaining = wingmen.seconds,
			power = wingmen.power,
			finish = wingmen.finish,
			birds = birds,
		})
	end
	local escort = ultimate.escort
	if escort then
		table.insert(rangeEffects(battle).escorts, { hero = hero, remaining = escort.seconds, power = escort.power })
	end
	local swat = ultimate.swat
	if swat then
		local untilTime = battle.elapsed + swat.seconds
		hero.busyUntil = untilTime
		for _, enemy in targets do
			if enemy.alive then
				enemy.swatted = { source = hero, battle = battle, untilTime = untilTime, power = swat.power }
			end
		end
	end
	local inside = ultimate.inside
	if inside then
		local victim = pick(PICKS.MostHp)
		if victim then
			-- (The refuge outlasts the job, which ends it: tickInside.)
			local refuge = { owner = hero, remaining = inside.seconds + 1, quiet = true }
			local every = inside.seconds / (inside.stings + 1)
			hero.sanctuary = refuge
			table.insert(rangeEffects(battle).insiders, {
				hero = hero,
				target = victim,
				timer = every,
				gap = every,
				left = inside.stings,
				job = inside,
				refuge = refuge,
			})
			emit(events, { kind = "FighterProc", source = hero.id, target = victim.id, cue = "InsideIn" })
		end
	end
	local blaze = ultimate.blaze
	if blaze and hero.alive then
		-- (The refuge outlasts the fire, which ends it: blazeOver. The runs are done a moment before that.)
		local refuge = { owner = hero, remaining = blaze.seconds + 1, quiet = true }
		local every = 0.9 * blaze.seconds / blaze.runs
		hero.sanctuary = refuge
		table.insert(rangeEffects(battle).blazes, {
			hero = hero,
			remaining = blaze.seconds,
			timer = every,
			gap = every,
			left = blaze.runs,
			power = blaze.power,
			heal = blaze.heal,
			refuge = refuge,
		})
	end
	local song = ultimate.beats
	if song then
		table.insert(rangeEffects(battle).beats, { hero = hero, timer = song.first, played = 0, song = song })
	end
	local shots = ultimate.firstShots
	if shots then
		table.insert(rangeEffects(battle).watches, { hero = hero, remaining = shots.seconds, power = shots.power })
	end
	local network = ultimate.network
	if network then
		battle.network = { hero = hero, remaining = network.seconds }
	end
	-- (Its own hits were before it, so they're no crits.)
	local exploit = ultimate.exploit
	if exploit then
		battle.exploit = { hero = hero, remaining = exploit.seconds }
	end
	local loan = ultimate.loan
	if loan and hero.alive then
		-- His next cast fills his own up again; the rings on their way still land.
		local flying = {}
		for i, each in battle.loans do
			if each.hero == hero then
				flying = each.back
				table.remove(battle.loans, i)
				break
			end
		end
		table.insert(
			battle.loans,
			{ hero = hero, left = loan.rings, cut = loan.cut, power = loan.power, back = flying }
		)
	end
	local giveTake = ultimate.giveTake
	if giveTake and hero.alive then
		table.insert(rangeEffects(battle).giveTakes, { hero = hero, time = 0, taken = false, giveTake = giveTake })
	end
	local pierce = ultimate.pierce
	if pierce and hero.alive then
		table.insert(rangeEffects(battle).beams, {
			hero = hero,
			timer = pierce.first,
			left = pierce.power,
			power = pierce.power,
			gap = pierce.gap,
			hit = {},
		})
	end
	local rows = ultimate.rows
	if rows and hero.alive then
		table.insert(rangeEffects(battle).rows, { hero = hero, time = 0, stage = 0, rows = rows })
	end
	local dark = ultimate.blackout
	if dark then
		table.insert(
			rangeEffects(battle).blackouts,
			{ hero = hero, timer = dark.first, left = dark.count, lastX = -math.huge, dark = dark }
		)
	end
	local wheel = ultimate.wheel
	if wheel and hero.alive then
		table.insert(battle.wheels, { hero = hero, wheel = wheel, pass = 0, time = 0, at = 0, hit = {} })
	end
	local flop = ultimate.flop
	if flop and hero.alive then
		-- (The refuge outlasts the flight, which ends it: flopOver.)
		local refuge = { owner = hero, remaining = flop.seconds + 1, quiet = true }
		hero.sanctuary = refuge
		table.insert(rangeEffects(battle).flops, { hero = hero, timer = flop.seconds, flop = flop, refuge = refuge })
	end
	local crystal = ultimate.monolith
	if crystal and hero.alive then
		local standingOnes = rangeEffects(battle).monoliths
		for i = #standingOnes, 1, -1 do
			if standingOnes[i].hero == hero then
				table.remove(standingOnes, i)
			end
		end
		local whole = hero.maxHp * crystal.share
		table.insert(standingOnes, {
			hero = hero,
			remaining = crystal.seconds,
			left = whole,
			whole = whole,
			burst = crystal.burst,
			heal = crystal.heal,
		})
	end
	local fleet = ultimate.fleet
	if fleet and hero.alive then
		-- New ships take the place of the ones still there.
		local flying = rangeEffects(battle).fleets
		for i = #flying, 1, -1 do
			if flying[i].hero == hero then
				table.remove(flying, i)
			end
		end
		table.insert(flying, { hero = hero, timer = SHIPS_ARRIVE, shots = 0, fleet = fleet })
	end
	local tantrum = ultimate.tantrum
	if tantrum and hero.alive then
		-- (A new one starts over.)
		local runs = rangeEffects(battle).tantrums
		for i = #runs, 1, -1 do
			if runs[i].hero == hero then
				table.remove(runs, i)
			end
		end
		local every = tantrum.seconds / tantrum.blows
		table.insert(runs, {
			hero = hero,
			timer = every,
			gap = every,
			left = tantrum.blows,
			done = 0,
			added = 0,
			power = tantrum.power,
			more = tantrum.more,
		})
	end
	local lift = ultimate.lift
	if lift then
		table.insert(rangeEffects(battle).lifts, { hero = hero, remaining = lift })
	end
	if ultimate.unmake then
		for _, enemy in struck do
			if enemy.alive then
				Lasting.unmake(enemy)
			end
		end
	end
	local hoard = ultimate.hoard
	if hoard and #struck > 0 then
		for _, ally in livingHeroes(battle) do
			emit(events, {
				kind = "FighterProc",
				source = hero.id,
				target = ally.id,
				cue = "Hoard",
				count = #struck,
			})
			applyStatus(ally, "Shield", events, { strength = hoard * #struck, source = hero })
		end
	end
	local insure = ultimate.insure
	if insure then
		for _, ally in livingHeroes(battle) do
			-- A new policy takes the place of the one it still has.
			for i = #battle.policies, 1, -1 do
				if battle.policies[i].holder == ally and battle.policies[i].hero == hero then
					table.remove(battle.policies, i)
				end
			end
			table.insert(battle.policies, {
				hero = hero,
				holder = ally,
				remaining = insure.seconds,
				below = insure.below,
				heal = insure.heal,
				energy = insure.energy,
			})
		end
	end
	local crate = ultimate.crate
	if crate and hero.alive then
		-- A new box takes the place of the one he still has.
		for i = #battle.boxes, 1, -1 do
			if battle.boxes[i].hero == hero then
				table.remove(battle.boxes, i)
			end
		end
		table.insert(battle.boxes, { hero = hero, timer = BOX_OPENS, left = crate.burgers, crate = crate })
	end
	if ultimate.busy then
		hero.busyUntil = battle.elapsed + ultimate.busy
	end
	local wall = ultimate.wall
	if wall and hero.alive then
		table.insert(
			rangeEffects(battle).walls,
			{ hero = hero, remaining = wall.seconds, power = wall.power, share = wall.share }
		)
	end
	local solos = ultimate.solos
	if solos then
		table.insert(rangeEffects(battle).solos, {
			hero = hero,
			timer = SOLO_FIRST,
			power = solos.power,
			queue = livingHeroes(battle),
			played = 0,
		})
	end
	local duds = ultimate.duds
	if duds then
		table.insert(battle.blasts, { hero = hero, timer = 0, power = duds.power, fuse = true })
	end
	local grab = ultimate.grab
	local held = if grab then richestInReach(battle) else nil
	if grab and held then
		local lifted = not isBoss(held) and applyStatus(held, "Stun", events, { seconds = grab.seconds, source = hero })
		if lifted then
			hero.cover = held
		else
			applyStatus(hero, "Guard", events, { seconds = grab.seconds, strength = grab.guard, source = hero })
		end
		table.insert(rangeEffects(battle).grabs, {
			hero = hero,
			target = held,
			timer = grab.seconds,
			power = grab.power,
			splash = grab.splash,
		})
		emit(events, {
			kind = "FighterProc",
			source = hero.id,
			target = held.id,
			cue = "Grab",
			count = if lifted then 1 else 0,
		})
	end
	local double = ultimate.double
	if double then
		table.insert(rangeEffects(battle).doubles, { hero = hero, remaining = double.seconds })
	end
	local doors = ultimate.doors
	if doors then
		for _, enemy in standing() do
			enemy.door = {
				source = hero,
				battle = battle,
				untilTime = battle.elapsed + doors.seconds,
				power = doors.power,
			}
		end
	end
	local storm = ultimate.landfall
	if storm then
		for _, enemy in battle.fighters do
			if enemy.side == "Enemy" and enemy.alive and enemy.action == "Entering" then
				enemy.x = enemy.homeX
				enemy.action = "Home"
				emit(events, { kind = "FighterProc", source = hero.id, target = enemy.id, cue = "Pulled" })
				emit(events, { kind = "Move", id = enemy.id, x = math.round(enemy.x * 10) / 10 })
			end
		end
		table.insert(
			rangeEffects(battle).landfalls,
			{ hero = hero, timer = storm.every, left = storm.cuts, storm = storm }
		)
	end
	-- Every enemy in place, whichever the shape hit (Roar of the Jabari cows them all).
	for _, enemy in targets do
		if enemy.alive then
			give(enemy, "InPlace")
		end
	end
	-- A pool (Acid Mire): the cast's hits were its first second, the rest tick on in the wave. Its
	-- effect on the enemies the cast hit lasts until it dries up.
	local pool = ultimate.pool
	if pool and pool.ticks > 1 then
		if pool.effect then
			for _, enemy in struck do
				if enemy.alive then
					applyStatus(
						enemy,
						pool.effect,
						events,
						{ seconds = pool.every * pool.ticks, strength = pool.strength, source = hero }
					)
				end
			end
		end
		local siphon = ultimate.drain
		local drain = if siphon
			then { perEnemy = siphon.perEnemy, seconds = siphon.seconds, seen = {}, count = 0 }
			else nil
		if drain then
			drainLine(hero, drain, struck, events)
		end
		table.insert(battle.blasts, {
			hero = hero,
			drain = drain,
			timer = pool.every,
			power = pool.power * boost,
			pool = {
				left = pool.ticks - 2,
				every = pool.every,
				effect = pool.effect,
				strength = pool.strength,
				finish = pool.finish,
				halves = pool.halves,
				echo = if pool.echo then ultimate.power * boost else nil,
			},
			carries = pool.carries,
			screen = pool.screen,
		})
	end

	local zone = ultimate.zone
	if zone and #struck > 0 then
		local affected = {}
		for _, enemy in standing() do
			affected[enemy.id] = true
			applyStatus(enemy, "Slow", events, { source = hero, strength = zone.slow, seconds = zone.seconds })
		end
		table.insert(battle.blasts, {
			hero = hero,
			timer = if zone.growth then 1 else zone.seconds,
			power = zone.eruption or ultimate.power,
			zone = {
				remaining = zone.seconds,
				slow = zone.slow,
				growth = zone.growth,
				pulse = if zone.growth then 1 else 0,
				affected = affected,
			},
		})
	end
	local devour = ultimate.devour
	if devour then
		local victim = pick(PICKS.LeastHp)
		if victim and victim.hp < victim.maxHp * devour.below then
			pass = 2
			local before = #events
			if isBoss(victim) then
				dealDamage(battle, hero, victim, rollDamage(battle, hero, devour.bossPower), false, true, events)
			else
				loseHp(battle, victim, victim.hp, events, hero.id, false, true, nil)
			end
			tagHit(before, victim)
		end
	end
	-- The charge belongs to the wave. Its original target plays no part in the blast.
	local delayed = ultimate.delayedBlast
	if delayed and (#struck > 0 or delayed.kinetic or delayed.line) then
		local shatter = delayed.shatter
		if delayed.kinetic then
			hero.kineticHits = 0
		end
		if delayed.calls then
			PassiveRunner.callMissiles(hero)
		end
		local swell = delayed.swell
		table.insert(battle.blasts, {
			hero = hero,
			timer = delayed.seconds + (if delayed.snap then SNAP_DELAY else 0),
			power = delayed.power,
			swell = if swell then { perHit = swell.perHit, max = swell.max, hits = 0, taken = swell.taken } else nil,
			carries = delayed.carries,
			screen = delayed.screen,
			split = delayed.split,
			noon = delayed.noon,
			calls = delayed.calls,
			kinetic = delayed.kinetic,
			shatter = shatter,
			originals = if shatter or delayed.originals then struck else nil,
			fells = delayed.fells,
		})
	end
	local finish = ultimate.finisher
	if finish then
		local better = PICKS[finish.pick]
		local target: Fighter? = nil
		local candidates = if shape == "Sweep" or shape == "Random" then targets else struck
		for _, enemy in candidates do
			if enemy.alive and (target == nil or better(enemy, target)) then
				target = enemy
			end
		end
		if target then
			local crit = canCrit
				and battle.rng:NextNumber() < hero.critChance + PassiveRunner.borrowedCrit(battle, hero)
			local damage = rollDamage(battle, hero, finish.power * (if crit then hero.critDamage else 1))
			local before = #events
			pass = (pass or 1) + 1
			dealDamage(battle, hero, target, damage, crit, true, events)
			tagHit(before, target)
			if target.alive then
				give(target, "Finisher")
			end
			if not target.alive and finish.energyOnKill then
				gainEnergy(hero, finish.energyOnKill, events)
			elseif target.alive and finish.stun then
				applyStatus(target, "Stun", events, { seconds = finish.stun, source = hero })
			end
		end
	end

	-- Draw after the finish so neither the beams nor the spear get the new aura.
	local stones = ultimate.randomStones
	if stones and #stones > 0 then
		PassiveRunner.activateStone(battle, hero, stones[battle.rng:NextInteger(1, #stones)], events)
	end

	-- What it does for the team, after its hits.
	local teamId = if battle.rival then hero.id else nil
	local plant = ultimate.plant
	if plant and hero.alive then
		battle.planted = { hero = hero, left = plant.hits }
	end
	local light = ultimate.classLight
	if light then
		for _, ally in livingHeroes(battle) do
			local role = HeroDefinitions[ally.defId].role
			if role == "Tank" then
				applyStatus(ally, "Guard", events, { seconds = light.seconds, strength = light.guard, source = hero })
			elseif role == "Fighter" then
				applyStatus(ally, "Might", events, { seconds = light.seconds, strength = light.might, source = hero })
			elseif role == "Range" then
				applyStatus(ally, "Haste", events, { seconds = light.seconds, strength = light.haste, source = hero })
			else
				gainEnergy(ally, light.energy, events)
			end
		end
	end
	local damageDealt = ultimate.damageDealt
	if damageDealt then
		-- Every hero's Might (damageDealt 1.5 is a 50% Might), and Pulse Overdrive's art.
		if battle.boostTimer <= 0 then
			emit(events, { kind = "TeamBoost", active = true, id = teamId })
		end
		battle.boostTimer = ultimate.seconds or 0
		teamStatus("Might", damageDealt - 1)
	end
	local damageTaken = ultimate.damageTaken
	if damageTaken then
		-- Every hero's Guard (damageTaken 0.5 is a 50% Guard), and Shield Wall's art.
		if battle.shieldTimer <= 0 then
			emit(events, { kind = "TeamShield", active = true, id = teamId })
		end
		battle.shieldTimer = ultimate.seconds or 0
		teamStatus("Guard", 1 - damageTaken)
	end
	local attackSpeed = ultimate.attackSpeed
	if attackSpeed then
		-- Every hero's Haste (attackSpeed 1.5 is a 50% Haste), and the orders' art.
		if battle.hasteTimer <= 0 then
			emit(events, { kind = "TeamHaste", active = true, id = teamId })
		end
		battle.hasteTimer = ultimate.seconds or 0
		teamStatus("Haste", attackSpeed - 1)
	end
	if ultimate.decoys then
		-- The decoys' art; what makes the enemies miss is the Blind in its statuses.
		if battle.dodgeTimer <= 0 then
			emit(events, { kind = "TeamDodge", active = true, id = teamId })
		end
		battle.dodgeTimer = ultimate.seconds or 0
	end
	local absorb = ultimate.absorb
	if absorb then
		for _, fighter in battle.fighters do
			if fighter.side == "Hero" and fighter.alive and not fighter.dust then
				fighter.barrierMax =
					math.round(fighter.maxHp * absorb * (1 + PassiveRunner.shieldPower(hero)) * healScale(fighter))
				fighter.barrier = fighter.barrierMax
				fighter.barrierTimer = ultimate.seconds or 0
				emit(events, { kind = "Barrier", id = fighter.id, amount = fighter.barrier, max = fighter.barrierMax })
				syncShield(fighter, events)
			end
		end
	end
	if not ultimate.reviveAll then
		restoreTeam(battle, hero, ultimate, events)
	end
	if ultimate.rewind then
		rewindTeam(battle, ultimate.rewind, events)
	end
	if hero.alive and ultimate.forceEvery then
		PassiveRunner.forceEvery(hero, ultimate.forceEvery)
	end
	if hero.alive and ultimate.hpCost then
		-- A cost can trigger Short Fuse but gives no damage energy and cannot be lethal.
		local cost = math.min(hero.hp - 1, math.round(hero.maxHp * ultimate.hpCost))
		if cost > 0 then
			hero.hp -= cost
			emit(events, { kind = "HpCost", id = hero.id, hp = hero.hp, damage = cost })
			PassiveRunner.hurt(battle, hero, events)
		end
	end
	local selfHeal = ultimate.selfHeal
	if selfHeal and hero.alive and hero.hp < hero.maxHp and canHeal(hero) then
		hero.hp = math.min(hero.maxHp, hero.hp + math.round(hero.maxHp * selfHeal * healScale(hero)))
		emit(events, { kind = "Heal", id = hero.id, hp = hero.hp, revived = false, x = hero.x })
	end
	local energy = ultimate.energy
	if energy then
		for _, fighter in battle.fighters do
			if fighter ~= hero and fighter.side == "Hero" and fighter.alive then
				gainEnergy(fighter, energy, events)
			end
		end
	end
	-- The stat buffs on the hero himself (Beasto's dodge), counted down by his passive's runner.
	if hero.alive then
		for _, buff in ultimate.selfBuffs or {} do
			PassiveRunner.buff(hero, buff.stat, buff.value, buff.seconds)
		end
	end
	-- A giant form (Gravelman's Sand Giant): for its seconds his attacks hit every enemy in place. A
	-- second one while he's still a giant starts the seconds over.
	local giant = ultimate.giant
	if giant and giant > 0 and hero.alive then
		if hero.giantTimer <= 0 then
			emit(events, { kind = "Giant", id = hero.id, active = true })
		end
		hero.giantTimer = giant
	end
	-- The effects on the hero himself, the team and the screen (each enemy hit got its own in hit).
	give(hero, "Self")
	for _, fighter in livingHeroes(battle) do
		give(fighter, "Team")
		local pact = ultimate.teamSteal
		if pact then
			PassiveRunner.buff(fighter, "lifesteal", pact.value, pact.seconds)
		end
		local charge = ultimate.teamEmpower
		if charge then
			PassiveRunner.empower(fighter, charge.attacks, charge.value)
		end
	end
	for _, fighter in battle.fighters do
		if fighter.side == "Enemy" and fighter.alive and fighter.x <= BattleConfig.ARENA_WIDTH then
			give(fighter, "Screen")
		end
	end
end

-- The equipped pet in a new battle, or nil if the pet isn't known. Like every battle, it starts on
-- a full cooldown.
local function newPetRun(choice: BattlePet): PetRun?
	if PetDefinitions[choice.petId] == nil then
		return nil
	end
	local stars = choice.stars or 0
	local skill = PetStats.skill(choice.petId, choice.quality, stars)
	return {
		petId = choice.petId,
		quality = choice.quality,
		stars = stars,
		passive = PetStats.passive(choice.petId, choice.quality, stars),
		skill = skill,
		timer = skill.cooldown,
		attack = 0,
		pending = {},
		revivedWave = 0,
		damageTakenTimer = 0,
		dodgeTimer = 0,
		dodge = 0,
		hasteTimer = 0,
		shownSeconds = -1,
		shownRunning = nil,
	}
end

-- Sorts enemies front to back by where they stand (`x`) or by their places in the line (`homeX`).
-- Two at the same spot go by their places, then by the order they came in, so the order is always
-- the same.
local function sortFrontToBack(enemies: { Fighter }, by: "x" | "homeX")
	table.sort(enemies, function(a, b)
		local aAt, bAt = if by == "x" then a.x else a.homeX, if by == "x" then b.x else b.homeX
		if aAt ~= bAt then
			return aAt < bAt
		elseif a.homeX ~= b.homeX then
			return a.homeX < b.homeX
		end
		return a.id < b.id
	end)
end

-- Living enemies on the screen, the ones still walking in too, front to back.
local function enemiesOnScreen(battle: Battle): { Fighter }
	local enemies = {}
	for _, fighter in battle.fighters do
		if fighter.side == "Enemy" and fighter.alive and fighter.x <= BattleConfig.ARENA_WIDTH then
			table.insert(enemies, fighter)
		end
	end
	sortFrontToBack(enemies, "x")
	return enemies
end

-- The enemies a step of the pet's skill can pick from, front to back so that ties go to the front:
-- the ones on the screen for AllVisible, the living ones an earlier step hit for LeastHpHit, and
-- otherwise the ones in reach (by places in the line, so a dashing enemy doesn't move the front).
local function petCandidates(battle: Battle, target: SkillTarget, hit: { [Fighter]: boolean }): { Fighter }
	if target == "AllVisible" then
		return enemiesOnScreen(battle)
	end
	local enemies = {}
	if target == "LeastHpHit" then
		for _, fighter in battle.fighters do
			if fighter.alive and hit[fighter] then
				table.insert(enemies, fighter)
			end
		end
	else
		enemies = enemiesInReach(battle)
	end
	sortFrontToBack(enemies, "homeX")
	return enemies
end

-- Of the candidates (front to back), the one a single-target step goes for.
local function pickTarget(target: SkillTarget, candidates: { Fighter }): Fighter
	local best = candidates[1]
	for index = 2, #candidates do
		local enemy = candidates[index]
		local better = if target == "Back"
			then enemy.homeX > best.homeX
			elseif target == "LeastHp" or target == "LeastHpHit" then enemy.hp < best.hp
			elseif target == "MostHp" then enemy.hp > best.hp
			else false
		if better then
			best = enemy
		end
	end
	return best
end

-- One hit from the pet's skill. Pet hits never crit and can't be dodged (only heroes dodge or have
-- shields), but the enemy's status effects (Guard, Armor break...) count.
local function petHit(battle: Battle, enemy: Fighter, damage: number, events: { BattleEvent })
	damage = math.max(1, math.round(damage * damageTakenScale(enemy)))
	Lasting.turnDynamos(battle, events)
	loseHp(battle, enemy, damage, events, 0, false, false, nil, true, nil)
end

-- Stuns an enemy for `seconds` (a boss resists: its special comes later instead, StatusEffects).
local function petStun(enemy: Fighter, seconds: number, events: { BattleEvent })
	if seconds > 0 then
		applyStatus(enemy, "Stun", events, { seconds = seconds })
	end
end

-- Gives the fighter the step's effect (PetDefinitions' status). Burn, Poison and Bleed go by the
-- team's average attack.
local function petStatus(pet: PetRun, step: SkillStep, fighter: Fighter, events: { BattleEvent })
	local given = step.status
	if given then
		applyStatus(
			fighter,
			given.effect,
			events,
			{ seconds = given.seconds, strength = given.strength, attack = pet.attack }
		)
	end
end

-- A step on enemies: `hits` times, each picking its target as it lands, so a hit after a kill goes
-- to the next enemy. Each hit is `damage` times the team's average attack, give or take
-- DAMAGE_SPREAD, then the stun.
local function enemyStep(
	battle: Battle,
	pet: PetRun,
	step: SkillStep,
	hit: { [Fighter]: boolean },
	events: { BattleEvent },
	targets: { number }
)
	local function strikeOnce(enemy: Fighter)
		hit[enemy] = true
		if not table.find(targets, enemy.id) then
			table.insert(targets, enemy.id)
		end
		if step.damage then
			local spread = 1 + (battle.rng:NextNumber() * 2 - 1) * BattleConfig.DAMAGE_SPREAD
			petHit(battle, enemy, math.max(1, math.round(pet.attack * spread * step.damage)), events)
		end
		petStun(enemy, step.stun or 0, events)
		petStatus(pet, step, enemy, events)
	end
	for _ = 1, step.hits or 1 do
		local candidates = petCandidates(battle, step.target, hit)
		if #candidates == 0 then
			break
		end
		if step.target == "AllInReach" or step.target == "AllVisible" then
			for _, enemy in candidates do
				strikeOnce(enemy)
			end
		else
			strikeOnce(pickTarget(step.target, candidates))
		end
	end
end

-- Starts one of the pet's team effects, or starts it over with this step's number if it's going.
-- DamageTaken and Haste only time their art here: what they do is a status effect on each hero
-- (teamStep).
local function startPetEffect(pet: PetRun, effect: PetEffect, value: number, seconds: number, events: { BattleEvent })
	local going
	if effect == "DamageTaken" then
		going = pet.damageTakenTimer > 0
		pet.damageTakenTimer = seconds
	elseif effect == "Dodge" then
		going = pet.dodgeTimer > 0
		pet.dodge = value
		pet.dodgeTimer = seconds
	else
		going = pet.hasteTimer > 0
		pet.hasteTimer = seconds
	end
	if not going and seconds > 0 then
		emit(events, { kind = "PetEffect", effect = effect, active = true })
	end
end

-- A step on the team: these heroes heal, get energy, get shields and get the timed effects.
local function teamStep(pet: PetRun, step: SkillStep, heroes: { Fighter }, events: { BattleEvent }, targets: { number })
	for _, hero in heroes do
		table.insert(targets, hero.id)
	end
	local heal = step.heal
	if heal then
		for _, hero in heroes do
			if hero.hp < hero.maxHp and canHeal(hero) then
				hero.hp = math.min(hero.maxHp, hero.hp + math.round(hero.maxHp * heal * healScale(hero)))
				emit(events, { kind = "Heal", id = hero.id, hp = hero.hp, revived = false, x = hero.x })
			end
		end
	end
	local energy = step.energy
	if energy then
		for _, hero in heroes do
			gainEnergy(hero, energy, events)
		end
	end
	local seconds = step.seconds or 0
	if (step.shield or step.shieldPool) and seconds > 0 then
		local before: { [Fighter]: number } = {}
		for _, hero in heroes do
			before[hero] = shieldTotal(hero)
		end
		local function addShield(hero: Fighter, amount: number)
			amount *= healScale(hero)
			if amount >= 1 then
				table.insert(hero.shields, { amount = amount, timer = seconds })
			end
		end
		local shield = step.shield
		if shield then
			for _, hero in heroes do
				addShield(hero, math.round(hero.maxHp * shield))
			end
		end
		local shieldPool = step.shieldPool
		if shieldPool then
			-- Shared out to the heroes with the least HP left (as a share of their max HP) first,
			-- until each has the cap in shields.
			local pool = 0
			for _, hero in heroes do
				pool += hero.maxHp * shieldPool
			end
			pool = math.round(pool)
			local order = table.clone(heroes)
			table.sort(order, function(a, b)
				local shareA, shareB = a.hp / a.maxHp, b.hp / b.maxHp
				if shareA ~= shareB then
					return shareA < shareB
				end
				return a.slot < b.slot
			end)
			for _, hero in order do
				local room = math.round(hero.maxHp * (step.shieldCap or 1)) - shieldTotal(hero)
				local given = math.min(room, pool)
				if given >= 1 then
					addShield(hero, given)
					pool -= given
				end
			end
		end
		for _, hero in heroes do
			local total = shieldTotal(hero)
			if total ~= before[hero] then
				emit(events, { kind = "PetShield", id = hero.id, amount = total })
				syncShield(hero, events)
			end
		end
	end
	local damageTaken = step.damageTaken
	if damageTaken then
		startPetEffect(pet, "DamageTaken", damageTaken, seconds, events)
		-- damageTaken 0.74 is a 26% Guard.
		for _, hero in heroes do
			applyStatus(hero, "Guard", events, { seconds = seconds, strength = 1 - damageTaken })
		end
	end
	if step.dodge then
		startPetEffect(pet, "Dodge", step.dodge, seconds, events)
	end
	local haste = step.haste
	if haste then
		startPetEffect(pet, "Haste", haste, seconds, events)
		-- haste 1.39 is a 39% Haste.
		for _, hero in heroes do
			applyStatus(hero, "Haste", events, { seconds = seconds, strength = haste - 1 })
		end
	end
	for _, hero in heroes do
		petStatus(pet, step, hero, events)
	end
end

-- One step of the pet's skill lands: a PetStep event, then what it does. `revive` is the hero
-- Phoenix's revive brings back with this step, if any.
local function runPetStep(
	battle: Battle,
	pet: PetRun,
	index: number,
	hit: { [Fighter]: boolean },
	events: { BattleEvent },
	revive: Fighter?
)
	local step = pet.skill.steps[index]
	local targets: { number } = {}
	emit(events, { kind = "PetStep", pet = pet.petId, step = index, targets = targets })
	if step.target ~= "Team" and step.target ~= "MostHurt" then
		enemyStep(battle, pet, step, hit, events, targets)
		return
	end
	local heroes = livingHeroes(battle)
	if step.target == "MostHurt" then
		-- The `count` heroes with the least HP left, as a share of their max HP (ties: front first).
		table.sort(heroes, function(a, b)
			local shareA, shareB = a.hp / a.maxHp, b.hp / b.maxHp
			if shareA ~= shareB then
				return shareA < shareB
			end
			return a.homeX > b.homeX
		end)
		for extra = #heroes, (step.count or 1) + 1, -1 do
			table.remove(heroes, extra)
		end
	end
	local rule = pet.skill.revive
	if revive and rule then
		-- The fallen hero gets back up in their place, with HP for each hero standing and no energy,
		-- and the heroes standing get the revive's heal and energy in place of this step's (and
		-- still its status effect).
		local share = math.min(rule.hpPerHero * #heroes, rule.hpCap)
		PassiveRunner.reviveHero(battle, revive, share, events)
		table.insert(targets, revive.id)
		step = { target = "Team", heal = rule.heal, energy = rule.energy, status = step.status }
	end
	teamStep(pet, step, heroes, events, targets)
end

-- The pet fires its skill: each step lands now, or after its delay.
local function firePetSkill(battle: Battle, pet: PetRun, events: { BattleEvent })
	emit(events, { kind = "PetSkill", pet = pet.petId })
	-- Phoenix's revive, once a wave: the hero who fell last, if a hero is down.
	local fallen: Fighter? = nil
	if pet.skill.revive and pet.revivedWave ~= battle.wave then
		for _, fighter in battle.fighters do
			if fighter.side == "Hero" and not fighter.alive and (fallen == nil or fighter.fellAt > fallen.fellAt) then
				fallen = fighter
			end
		end
		if fallen then
			pet.revivedWave = battle.wave
		end
	end
	local hit: { [Fighter]: boolean } = {}
	for index, step in pet.skill.steps do
		local delay = step.delay or 0
		if delay > 0 then
			table.insert(pet.pending, { index = index, timer = delay, hit = hit })
		else
			runPetStep(battle, pet, index, hit, events, if index == 1 then fallen else nil)
		end
	end
end

-- Whether the pet's skill has something to do: one that starts on enemies needs an enemy it can
-- reach. One for the team always has.
local function petHasWork(battle: Battle, pet: PetRun): boolean
	local first = pet.skill.steps[1]
	if first == nil then
		return false
	elseif first.target == "Team" or first.target == "MostHurt" then
		return #livingHeroes(battle) > 0
	end
	return #petCandidates(battle, first.target, {}) > 0
end

-- The pet's skill timer. It runs only while enemies are on the screen and no ultimate is playing,
-- and carries over from wave to wave. A ready skill waits until it has something to do.
local function tickPetTimer(battle: Battle, dt: number, events: { BattleEvent })
	local pet = battle.pet
	if pet == nil or battle.cutIn ~= nil or battle.ultimateGap > 0 or #enemiesOnScreen(battle) == 0 then
		return
	end
	-- In the TEST LAB the timer only runs out when the lab fires the skill (fireLab).
	if battle.lab == nil then
		pet.timer = math.max(0, pet.timer - dt)
	end
	if pet.timer <= TIMER_DONE and petHasWork(battle, pet) then
		firePetSkill(battle, pet, events)
		pet.timer = pet.skill.cooldown
	end
end

-- Whether the heroes' ability timers run now (a fallen wearer's waits, too): enemies on the screen,
-- no ultimate cut-in (the fight stands still then; while the ultimate plays out it goes on, and so do
-- the timers), and not in the TEST LAB (it's for ultimates and pets).
local function abilityClockRuns(battle: Battle): boolean
	return battle.phase == "Fighting" and battle.cutIn == nil and battle.lab == nil and #enemiesOnScreen(battle) > 0
end

-- The worn pieces' abilities: their timers count down, and a ready one fires when its square was
-- tapped (or with AUTO) once the wearer can: standing in its place, free to act and not Sealed, with
-- an enemy in reach, no ultimate still playing out, and not still playing its own last one.
local function tickAbilities(battle: Battle, dt: number, events: { BattleEvent })
	local runs = abilityClockRuns(battle)
	local inReach = #enemiesInReach(battle) > 0
	for _, hero in battle.fighters do
		if hero.side ~= "Hero" or #hero.abilities == 0 or not hero.alive or hero.dust then
			continue
		end
		hero.abilityGap = math.max(0, hero.abilityGap - dt)
		if runs then
			for _, ability in hero.abilities do
				ability.timer = math.max(0, ability.timer - dt)
			end
		end
		local free = runs
			and inReach
			and battle.ultimateGap <= 0
			and hero.abilityGap <= 0
			and hero.action == "Home"
			and canAct(hero)
			and hero.statuses.Seal == nil
		if not free then
			continue
		end
		for _, ability in hero.abilities do
			-- A duel's screen has no ability squares, so there they fire by themselves, AUTO or not.
			local fires = ability.requested or battle.rival ~= nil or BattleSim.autoFor(battle, hero.ownerId)
			if ability.timer <= TIMER_DONE and fires then
				ability.requested = false
				ability.timer = ability.cooldown
				hero.abilityGap = ABILITY_SCENE
				emit(events, { kind = "GearAbility", id = hero.id, slot = ability.slot, gearId = ability.gearId })
				PassiveRunner.ability(battle, hero, ability.effects, events)
				emit(events, { kind = "AbilityEnd", id = hero.id })
				break
			end
		end
	end
end

-- Tells the screen about each ability's timer (AbilityTimer) when its whole seconds left change or it
-- stops or starts counting down, as reportPetTimer does the pet's.
local function reportAbilityTimers(battle: Battle, events: { BattleEvent })
	local runs = abilityClockRuns(battle)
	for _, hero in battle.fighters do
		for _, ability in hero.abilities do
			local running = runs and hero.alive
			local seconds = math.ceil(ability.timer - TIMER_DONE)
			if seconds ~= ability.shownSeconds or running ~= ability.shownRunning then
				ability.shownSeconds = seconds
				ability.shownRunning = running
				emit(events, {
					kind = "AbilityTimer",
					id = hero.id,
					slot = ability.slot,
					timer = ability.timer,
					running = running,
				})
			end
		end
	end
end

-- The steps of the pet's skill that land later. They run before the statuses count down, so a step
-- that takes over from an effect ending in the same tick (Grand Protector's) keeps it going.
local function tickPetSteps(battle: Battle, dt: number, events: { BattleEvent })
	local pet = battle.pet
	if pet == nil or #pet.pending == 0 then
		return
	end
	local due = {}
	local waiting = {}
	for _, pending in pet.pending do
		pending.timer -= dt
		table.insert(if pending.timer <= TIMER_DONE then due else waiting, pending)
	end
	pet.pending = waiting
	for _, pending in due do
		runPetStep(battle, pet, pending.index, pending.hit, events, nil)
	end
end

-- Tells the screen about the pet's timer (PetTimer) when its whole seconds left change or it stops
-- or starts counting down (the same rule as tickPetTimer: enemies on the screen and no ultimate
-- playing). The screen counts down between reports by itself.
local function reportPetTimer(battle: Battle, events: { BattleEvent })
	local pet = battle.pet
	if pet == nil then
		return
	end
	local running = battle.phase == "Fighting" and battle.cutIn == nil and battle.ultimateGap <= 0
	if running then
		running = false
		for _, fighter in battle.fighters do
			if fighter.side == "Enemy" and fighter.alive and fighter.x <= BattleConfig.ARENA_WIDTH then
				running = true
				break
			end
		end
	end
	local seconds = math.ceil(pet.timer - TIMER_DONE)
	if seconds ~= pet.shownSeconds or running ~= pet.shownRunning then
		pet.shownSeconds = seconds
		pet.shownRunning = running
		emit(events, { kind = "PetTimer", timer = pet.timer, running = running })
	end
end

-- Tells the screen how each boss's special charges (BossCharge), for the meter on its bar: when its
-- whole seconds left change, or it stops, starts or changes pace, as reportPetTimer does the pet's.
local function reportBossCharges(battle: Battle, events: { BattleEvent })
	for _, fighter in battle.fighters do
		if not (fighter.alive and isBoss(fighter)) then
			continue
		end
		local special = EnemyDefinitions[fighter.defId].special
		if special == nil then
			continue
		end
		-- The same rules as useSpecial's (act calls it while the boss has a hero to fight).
		local pace = 0
		if
			battle.phase == "Fighting"
			and battle.cutIn == nil
			and battle.lab == nil
			and fighter.action ~= "Entering"
			and canAct(fighter)
			and nearestOpponent(battle, fighter) ~= nil
		then
			pace = specialPace(battle, fighter)
			local emperor = fighter.emperor
			if emperor and emperor.clock ~= "Own" then
				-- Doom's Judgement charges at the diamonds' pace (tickEmperor keeps its seconds).
				pace = if emperor.clock == "Count" then 1 else 0
			end
		end
		local seconds = math.max(0, math.ceil(fighter.specialTimer - TIMER_DONE))
		if seconds ~= fighter.chargeShown or pace ~= fighter.chargePace then
			fighter.chargeShown = seconds
			fighter.chargePace = pace
			emit(events, {
				kind = "BossCharge",
				id = fighter.id,
				timer = math.max(fighter.specialTimer, 0),
				cooldown = if battle.raid
						and battle.raid.boss == fighter
						and battle.raid.view.twisted
						and fighter.defId == "RaidDrDemise"
					then RAID.UNLEASHED_COOLDOWN
					elseif fighter.emperor then fighter.emperor.cooldown
					elseif fighter.staged then fighter.staged.cooldown
					else special.cooldown,
				pace = pace,
			})
		end
	end
end

-- The TEST LAB fires its subject: a hero's ultimate gets charged and asked for (it starts once
-- nothing else plays), a pet's skill fires on the next tick. Returns whether there was one to fire.
local function fireLab(battle: Battle, events: { BattleEvent }): boolean
	local lab = battle.lab
	if lab == nil or battle.phase ~= "Fighting" then
		return false
	end
	if lab.kind == "Pet" then
		local pet = battle.pet
		if pet == nil then
			return false
		end
		pet.timer = 0
		return true
	end
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" and fighter.alive and fighter.defId == lab.id then
			fighter.energy = math.max(fighter.energy, BattleConfig.ENERGY_MAX)
			emit(events, { kind = "Energy", id = fighter.id, energy = math.floor(fighter.energy) })
			battle.requested[fighter.id] = true
			return true
		end
	end
	return false
end

-- Whether nothing plays in the TEST LAB: no ultimate asked for, in its cut-in or playing, and no pet
-- skill waiting to fire or with steps still to land.
local function labQuiet(battle: Battle): boolean
	if battle.cutIn ~= nil or battle.ultimateGap > 0 or next(battle.requested) ~= nil then
		return false
	end
	for _, blast in battle.blasts do
		-- (Duds in the ground wait for the next ultimate, so it can't wait for them.)
		if not blast.fuse then
			return false
		end
	end
	local pet = battle.pet
	return pet == nil or (#pet.pending == 0 and pet.timer > TIMER_DONE)
end

-- The TEST LAB's own timer: the first firing after it loads, and with REPEAT on the next one after
-- a quiet gap.
local function tickLab(battle: Battle, dt: number, events: { BattleEvent })
	local lab = battle.lab
	if lab == nil or lab.fireIn == nil or not labQuiet(battle) then
		return
	end
	local left = (lab.fireIn :: number) - dt
	if left > TIMER_DONE then
		lab.fireIn = left
		return
	end
	fireLab(battle, events)
	lab.fireIn = if lab.repeats then LAB_REPEAT_GAP else nil
end

local function clearWave(battle: Battle, events: { BattleEvent })
	local rush = battle.plan ~= nil and battle.plan.rush == true
	battle.phase = "WaveBreak"
	battle.phaseTimer = if rush then BossRushConfig.BREAK else BattleConfig.WAVE_BREAK
	emit(events, { kind = "WaveCleared", wave = battle.wave, coming = (comingWave(battle, battle.wave + 1)) })
	-- Boss Rush: the heroes still standing heal SURVIVOR_HEAL, and the fallen stay down.
	local heal = if rush then BossRushConfig.SURVIVOR_HEAL else BattleConfig.HEAL_ON_WAVE_CLEAR
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" then
			leaveSanctuary(fighter, events)
			-- A cleared wave ends the heroes' debuffs; their buffs run on.
			for _, effect in StatusEffects.ORDER do
				if fighter.statuses[effect] and not StatusEffects.DEFINITIONS[effect].buff then
					endStatus(fighter, effect, events)
				end
			end
			if not fighter.alive then
				if not rush then
					PassiveRunner.reviveHero(battle, fighter, heal, events, true)
				end
			else
				fighter.hp = math.min(fighter.hp + math.round(fighter.maxHp * heal), fighter.maxHp)
				fighter.target = nil
				fighter.action = if isAt(fighter, fighter.homeX) then "Home" else "Returning"
				emit(events, { kind = "Heal", id = fighter.id, hp = fighter.hp, revived = false, x = fighter.x })
			end
		end
	end
end

-- A story stage ends: won or lost, it stands still from now on. `banked`: a Boss Rush run the
-- player quit after a win (BattleSim.bank).
local function finishStage(battle: Battle, won: boolean, events: { BattleEvent }, banked: boolean?)
	battle.phase = "Over"
	battle.requested = {}
	local world = battle.world
	if world and world.ending == nil then
		world.ending = if won then "Fell" else "Defeated"
	end
	emit(events, {
		kind = "StageOver",
		won = won,
		seconds = math.round(battle.elapsed * 10) / 10,
		falls = battle.falls,
		banked = banked,
		ending = if world then world.ending else nil,
	})
end

-- Every hero is down for good: a stage ends lost; Infinite pauses, then starts again from its
-- checkpoint.
local function loseFight(battle: Battle, events: { BattleEvent })
	if battle.plan then
		finishStage(battle, false, events)
	else
		battle.phase = "Defeated"
		battle.phaseTimer = BattleConfig.DEFEAT_PAUSE
		local restartWave = Waves.checkpointFor(battle.wave)
		emit(events, {
			kind = "Defeat",
			wave = battle.wave,
			restartWave = restartWave,
			coming = (comingWave(battle, restartWave)),
		})
	end
end

-- One clock for Fury across both boss modes. Cut-ins don't count.
local function furyAt(seconds: number): number
	if seconds + TIMER_DONE < BossRushConfig.FURY_AFTER then
		return 0
	end
	return 1 + math.floor((seconds + TIMER_DONE - BossRushConfig.FURY_AFTER) / BossRushConfig.FURY_STEP)
end

local function furyScale(level: number): (number, number)
	if level == 0 then
		return 1, 1
	end
	return 1 + BossRushConfig.FURY_ATTACK + (level - 1) * BossRushConfig.FURY_STEP_ATTACK, 1 + BossRushConfig.FURY_SPEED
end

local function tickOrigin(battle: Battle, boss: Fighter, events: { BattleEvent })
	local state = boss.originFight
	if not state or not boss.alive then
		return
	end
	local view = state.view
	local id = boss.defId
	local now = battle.elapsed
	twist(battle, boss, state, events)
	local changed = false
	local fury = furyAt(now)
	if fury > view.fury then
		view.fury = fury
		emit(events, { kind = "Fury", id = boss.id, level = fury })
		changed = true
	end
	if id == "ElevatedEvolusionary" and not view.twisted then
		local stacks = math.min(5, math.floor((now + TIMER_DONE) / 12))
		if stacks ~= view.evolution then
			view.evolution = stacks
			changed = true
		end
	end
	if view.twisted and now + TIMER_DONE >= state.nextPulse then
		if id == "Dormama" then
			realmBurn(battle, boss, events)
			state.nextPulse += 3
		elseif id == "XuWenxu" then
			view.rings = 10
			state.nextPulse += 10
			changed = true
		elseif id == "TheCreator" then
			view.resistance = if state.ultDamage > state.otherDamage
				then "Ultimate"
				elseif state.otherDamage > state.ultDamage then "Attack"
				else ""
			state.ultDamage, state.otherDamage = 0, 0
			state.nextPulse += 8
			changed = true
		elseif view.sleeping then
			view.sleeping = false
			applyStatus(boss, "Might", events, { source = boss, strength = 0.25, seconds = math.huge })
			changed = true
		end
	end
	local damage, speed = furyScale(fury)
	boss.rushDamage = damage * (1 + 0.08 * view.evolution)
	boss.rushSpeed = speed
	if changed then
		tellOrigin(boss, state, events)
	end
end

-- Stones of Ruin bursts: SPECIAL.hit times his attack on every hero still here, as his ultimate's hit.
-- So does Emperor's Verdict: harder for each Tribute, which it spends, and the hero with the most HP as
-- it bursts is Stunned.
local function ruinBurst(battle: Battle, raid: RaidRun, events: { BattleEvent })
	local boss = raid.boss
	local view = raid.view
	local special = EnemyDefinitions[boss.defId].special
	local hit = if special then special.hit or 0 else 0
	local heroes = livingHeroes(battle)
	local kneels: Fighter? = nil
	if boss.emperor then
		hit *= 1 + EMPEROR.TRIBUTE_BONUS * view.tribute
		for _, hero in heroes do
			if not PassiveRunner.hidden(battle, hero) and (kneels == nil or hero.hp > kneels.hp) then
				kneels = hero
			end
		end
	end
	raidCue(raid, events, if boss.emperor then "Verdict" else "Ruin", heroes)
	for _, hero in heroes do
		local crit = battle.rng:NextNumber() < boss.critChance
		local damage = rollDamage(battle, boss, hit * (if crit then boss.critDamage else 1))
		dealDamage(battle, boss, hero, damage, crit, true, events)
	end
	if boss.emperor then
		if kneels and kneels.alive then
			raidCue(raid, events, "Kneel", { kneels })
			applyStatus(kneels, "Stun", events, { seconds = EMPEROR.VERDICT_STUN, source = boss })
		end
		if view.tribute > 0 then
			view.tribute = 0
			tellRaid(raid, events)
		end
	end
end

-- The bursts whose time has come.
local function tickRuins(battle: Battle, raid: RaidRun, events: { BattleEvent })
	local index = 1
	while index <= #raid.ruins do
		if battle.elapsed + TIMER_DONE >= raid.ruins[index] then
			table.remove(raid.ruins, index)
			ruinBurst(battle, raid, events)
		else
			index += 1
		end
	end
end

-- Emperor God's clock: his Verdicts bursting, a part's start ending, his broken ring closing again, and in
-- part 3 the hero his next comet falls on and the diamonds. Returns whether his state changed.
local function tickEmperor(battle: Battle, raid: RaidRun, emperor: EmperorRun, events: { BattleEvent }): boolean
	local boss = raid.boss
	local view = raid.view
	local now = battle.elapsed
	local changed = false
	tickRuins(battle, raid, events)
	if emperor.still then
		if now + TIMER_DONE < emperor.safeUntil then
			return false
		end
		emperor.still = false
		emperor.lightAt = if view.part == 3 then now + EMPEROR.LIGHT_EVERY else math.huge
	end
	if view.part == 2 then
		if view.open and now + TIMER_DONE >= emperor.openUntil then
			view.open = false
			changed = true
		end
		if view.seals == 0 and now + TIMER_DONE >= emperor.reformAt then
			view.seals = EMPEROR.SEALS
			emperor.sealHits = 0
			emperor.reformAt = math.huge
			boss.specialTimer = math.min(boss.specialTimer, EMPEROR.SEALED_FIRST)
			raidCue(raid, events, "RingClosed")
			changed = true
		end
	elseif view.part == 3 then
		local aim = emperor.aim
		if aim == nil or not inFight(aim) or PassiveRunner.hidden(battle, aim) then
			local choices = {}
			for _, hero in livingHeroes(battle) do
				if not PassiveRunner.hidden(battle, hero) then
					table.insert(choices, hero)
				end
			end
			emperor.aim = if #choices > 0 then choices[battle.rng:NextInteger(1, #choices)] else nil
		end
		if not emperor.judging then
			if now + TIMER_DONE >= emperor.lightAt then
				view.lit += 1
				emperor.lightAt += EMPEROR.LIGHT_EVERY
				raidCue(raid, events, "Light")
				changed = true
			end
			if view.lit >= EMPEROR.LIGHTS then
				-- All lit: Doom's Judgement comes as any boss's ultimate, cut-in first (useSpecial), and
				-- nothing puts a diamond out any more.
				emperor.judging = true
				boss.specialTimer = 0
			else
				boss.specialTimer = (EMPEROR.LIGHTS - view.lit - 1) * EMPEROR.LIGHT_EVERY + emperor.lightAt - now
			end
		end
	end
	emperorSet(battle, raid, emperor)
	return changed
end

-- A raid's clock (fight seconds: cut-ins don't count): his Fury as the Origin Bosses', his twist at
-- half HP, and his kit's timers: Deceptive God's fakes trading places and stepping out again, Mad
-- Robot's picks and overheats, Gauntlet Titan's Stones of Ruin and the Snap's end, Dr Demise's
-- pillars, Emperor God's parts (tickEmperor).
local function tickRaid(battle: Battle, events: { BattleEvent })
	local raid = battle.raid
	if raid == nil or not raid.boss.alive then
		return
	end
	local boss = raid.boss
	local view = raid.view
	local now = battle.elapsed
	local id = boss.defId
	raidTwist(battle, raid, events)
	local changed = false
	-- (A guild boss's damage ramps instead: tickWorld.)
	local ramps = battle.world ~= nil
	local fury = if ramps then 0 else furyAt(now)
	if fury > view.fury then
		view.fury = fury
		emit(events, { kind = "Fury", id = boss.id, level = fury })
		changed = true
	end
	local damage, speed = furyScale(fury)
	if id == "RaidDeceptiveGod" then
		if #raid.fakes > 0 and now + TIMER_DONE >= raid.swapAt then
			raid.swapAt = now + RAID.SWAP_EVERY
			swapPlaces(battle, raid, events)
		end
		if now + TIMER_DONE >= raid.reformAt then
			raid.reformAt = math.huge
			raid.spawnFakes = true
		end
	elseif id == "RaidMadRobot" then
		-- Threat Assessment: every PICK_EVERY seconds, or when his lock falls, the hero that dealt him
		-- the most over the last window. Resolve ties front first.
		local lock = raid.lock
		if now + TIMER_DONE >= raid.pickAt or not (lock and lock.alive and not lock.dust) then
			local totals: { [Fighter]: number } = {}
			local recent = {}
			for _, hit in raid.dealt do
				if hit.time > now - RAID.PICK_EVERY + TIMER_DONE then
					table.insert(recent, hit)
					totals[hit.hero] = (totals[hit.hero] or 0) + hit.amount
				end
			end
			raid.dealt = recent
			local picked: Fighter? = nil
			local most = -1
			for _, hero in livingHeroes(battle) do
				local dealt = totals[hero] or 0
				if dealt > most then
					picked, most = hero, dealt
				end
			end
			raid.pickAt = now + RAID.PICK_EVERY
			raid.bolts = 0
			if view.climb ~= 0 then
				view.climb = 0
				changed = true
			end
			if picked ~= lock then
				raid.lock = picked
				view.lock = if picked then picked.id else 0
				if picked then
					raidCue(raid, events, "Lock", { picked })
				end
				changed = true
			end
		end
		if view.twisted then
			-- Overload: faster bolts, and his overheats.
			speed *= 1 + RAID.OVERLOAD_SPEED
			if boss.venting then
				if now + TIMER_DONE >= raid.heatUntil then
					boss.venting = nil
					raid.heatAt = now + RAID.HEAT_EVERY - RAID.HEAT_SECONDS
					view.overheated = false
					raidCue(raid, events, "Cooled")
					changed = true
				end
			elseif now + TIMER_DONE >= raid.heatAt then
				boss.venting = true
				raid.heatUntil = now + RAID.HEAT_SECONDS
				view.overheated = true
				raidCue(raid, events, "Overheat")
				changed = true
			end
		end
	elseif id == "RaidGauntletTitan" then
		tickRuins(battle, raid, events)
		-- The Snap ends after SNAP_SECONDS, or at once if every other hero fell.
		if #raid.dust > 0 and (now + TIMER_DONE >= raid.dustUntil or #livingHeroes(battle) == 0) then
			dustBack(raid, events)
		end
	elseif id == "RaidDrDemise" then
		local index = 1
		while index <= #raid.pillars do
			local pillar = raid.pillars[index]
			if now + TIMER_DONE >= pillar.at then
				table.remove(raid.pillars, index)
				local hero = pillar.hero
				if hero.alive and not hero.dust then
					raidCue(raid, events, "Pillar", { hero })
					local crit = battle.rng:NextNumber() < boss.critChance
					local hit = rollDamage(battle, boss, RAID.RETORT_HIT * (if crit then boss.critDamage else 1))
					if dealDamage(battle, boss, hero, hit, crit, true, events) and hero.alive then
						applyStatus(hero, "Seal", events, { seconds = RAID.RETORT_SEAL, source = boss })
					end
				end
			else
				index += 1
			end
		end
	end
	if boss.emperor and tickEmperor(battle, raid, boss.emperor, events) then
		changed = true
	end
	if boss.staged and StagedBosses.tick(battle, raid, events) then
		changed = true
	end
	if not ramps then
		boss.rushDamage = damage
		boss.rushSpeed = speed
	end
	for _, fake in raid.fakes do
		fake.rushDamage, fake.rushSpeed = damage, speed
	end
	if changed then
		tellRaid(raid, events)
	end
end

-- A Boss Rush boss's Celestial mode and Fury (BossRushConfig): it turns Celestial once at half HP,
-- and flies into a Fury after FURY_AFTER battle seconds, stronger every FURY_STEP after that. What
-- they add goes on its rushDamage and rushSpeed.
local function tickRush(battle: Battle, dt: number, events: { BattleEvent })
	local rush = battle.rush
	if rush == nil then
		return
	end
	rush.seconds += dt
	for _, fighter in battle.fighters do
		if fighter.side ~= "Enemy" or not fighter.alive or not isBoss(fighter) then
			continue
		end
		if not rush.celestial and fighter.hp <= fighter.maxHp * BossRushConfig.CELESTIAL_AT then
			rush.celestial = true
			emit(events, { kind = "Celestial", id = fighter.id })
		end
		local fury = furyAt(rush.seconds)
		if fury > rush.fury then
			rush.fury = fury
			emit(events, { kind = "Fury", id = fighter.id, level = fury })
		end
		local damage, speed = furyScale(fury)
		if rush.celestial then
			damage *= 1 + BossRushConfig.CELESTIAL_ATTACK
			speed *= 1 + BossRushConfig.CELESTIAL_SPEED
		end
		fighter.rushDamage = damage
		fighter.rushSpeed = speed
	end
end

-- How often, at most, the screen is told a World Boss fight's damage and JUDGEMENT fill.
local WORLD_TELL_EVERY = 0.5
-- How far in front of Infinity his Star Twin stands.
local TWIN_GAP = 9

local function tellWorld(world: WorldRun, events: { BattleEvent })
	world.told = true
	world.tellTimer = WORLD_TELL_EVERY
	emit(events, { kind = "WorldState", id = world.boss.id, state = table.clone(world.view) })
end

-- Infinity's Star Twin steps out of him: HP of TWIN_HP_SECONDS of the team's damage (tickWorld), and
-- TWIN_ATTACK of his attack (his ramp too).
local function formTwin(battle: Battle, world: WorldRun, events: { BattleEvent })
	local boss = world.boss
	local definition = EnemyDefinitions.InfinityTwin
	local stats = definition.stats
	local hp = math.max(1, WorldBossConfig.TWIN_HP_SECONDS * world.teamDps)
	local twin = addFighter(
		battle,
		"Enemy",
		"InfinityTwin",
		2,
		boss.x,
		boss.homeX - TWIN_GAP,
		stats,
		hp / stats.maxHp,
		boss.attack * WorldBossConfig.TWIN_ATTACK / stats.attack
	)
	twin.origin = definition.origin
	twin.rushDamage = boss.rushDamage
	world.twin = twin
	emit(events, { kind = "Spawn", fighter = info(twin) })
	emit(events, { kind = "WorldTwist", id = twin.id, what = "StarTwin" })
end

-- A World Boss fight's clock (fight seconds: cut-ins don't count): his ramp, his twist at TWIST_AT
-- (Galaxus's Titan Form, Infinity's Star Twin, The Above All's Final Judgement), Humbled running out,
-- and the screen updates (WorldState).
local function tickWorld(battle: Battle, dt: number, events: { BattleEvent })
	local world = battle.world
	if world == nil or battle.phase ~= "Fighting" then
		return
	end
	local boss = world.boss
	if not boss.alive then
		return
	end
	local view = world.view
	local seconds = battle.elapsed + TIMER_DONE
	local urgent = false
	local ramp = 1 + WorldBossConfig.RAMP_STEP * math.floor(seconds / WorldBossConfig.RAMP_EVERY)
	if ramp ~= view.ramp then
		view.ramp = ramp
		urgent = true
	end
	boss.rushDamage = ramp
	local twin = world.twin
	if twin and twin.alive then
		twin.rushDamage = ramp
	end
	local humbled = boss.humbled
	if humbled then
		humbled -= dt
		if humbled <= TIMER_DONE then
			boss.humbled = nil
			view.humbled = false
			urgent = true
		else
			boss.humbled = humbled
		end
	end
	if not view.twisted and seconds >= WorldBossConfig.TWIST_AT then
		view.twisted = true
		-- The twists go by the team's own damage a second over the fight so far (W11, owner
		-- 2026-12-14), so a full team can break a JUDGEMENT whatever its heroes; the average for its
		-- power (the plan's) only if it dealt nothing.
		local own = view.dealt / math.max(battle.elapsed, 1)
		if own > 0 then
			world.teamDps = own
		end
		urgent = true
		if boss.defId == "Galaxus" then
			emit(events, { kind = "WorldTwist", id = boss.id, what = "TitanForm" })
			emit(events, { kind = "Grow", id = boss.id, scale = WorldBossConfig.TITAN_SCALE })
		elseif boss.defId == "Infinity" then
			formTwin(battle, world, events)
		end
	end
	if view.twisted and boss.defId == "Infinity" then
		twin = world.twin
		if twin and not twin.alive then
			-- The twin fell: the team is lifted (Might), and it forms again TWIN_BACK later.
			world.twin = nil
			world.twinTimer = WorldBossConfig.TWIN_BACK
			emit(events, { kind = "WorldTwist", id = boss.id, what = "TwinFell" })
			for _, hero in livingHeroes(battle) do
				applyStatus(hero, "Might", events, {
					seconds = WorldBossConfig.TWIN_MIGHT_SECONDS,
					strength = WorldBossConfig.TWIN_MIGHT,
				})
			end
		elseif twin == nil then
			world.twinTimer -= dt
			if world.twinTimer <= TIMER_DONE then
				formTwin(battle, world, events)
			end
		end
	end
	if view.twisted and boss.defId == "TheAboveAll" then
		if world.judgementTimer > 0 then
			world.judgementTimer -= dt
			if world.judgementFill >= world.judgementNeed then
				-- Broken in time: he's Humbled.
				world.judgementTimer = 0
				view.judgement = -1
				view.judgementLeft = 0
				boss.humbled = WorldBossConfig.HUMBLED_SECONDS
				view.humbled = true
				urgent = true
				emit(events, { kind = "WorldTwist", id = boss.id, what = "JudgementBroken" })
			elseif world.judgementTimer <= TIMER_DONE then
				-- Missed: his judgement falls on every hero.
				world.judgementTimer = 0
				view.judgement = -1
				view.judgementLeft = 0
				urgent = true
				emit(events, { kind = "WorldTwist", id = boss.id, what = "JudgementFalls" })
				for _, hero in livingHeroes(battle) do
					local damage = rollDamage(battle, boss, WorldBossConfig.JUDGEMENT_BLOW)
					dealDamage(battle, boss, hero, damage, false, true, events)
				end
			else
				view.judgement = math.min(world.judgementFill / world.judgementNeed, 1)
				view.judgementLeft = world.judgementTimer
				world.told = false
			end
		elseif seconds >= world.nextJudgement then
			world.nextJudgement += WorldBossConfig.JUDGEMENT_EVERY
			world.judgementTimer = WorldBossConfig.JUDGEMENT_SECONDS
			world.judgementFill = 0
			world.judgementNeed = math.max(1, WorldBossConfig.JUDGEMENT_BAR_SECONDS * world.teamDps)
			view.judgement = 0
			view.judgementLeft = WorldBossConfig.JUDGEMENT_SECONDS
			urgent = true
			emit(events, { kind = "WorldTwist", id = boss.id, what = "Judgement" })
		end
	end
	world.tellTimer -= dt
	if urgent or (not world.told and world.tellTimer <= 0) then
		tellWorld(world, events)
	end
end

-- The damage dealt to the World Boss since the last call, for BattleService to send (0 outside a
-- World Boss fight).
function BattleSim.worldTake(battle: Battle): number
	local world = battle.world
	if world == nil then
		return 0
	end
	local amount = world.unsent
	world.unsent = 0
	return amount
end

-- The shared HP left (`left`, after the damage sent so far) is lower than the fight thinks: other
-- players' damage. He drops to it (less what's still unsent), and falls if nothing is left. The
-- events wait in the battle's queue.
function BattleSim.worldSync(battle: Battle, left: number)
	local world = battle.world
	if world == nil or battle.phase ~= "Fighting" or not world.boss.alive then
		return
	end
	local boss = world.boss
	local hp = math.max(0, math.floor(left) - world.unsent)
	if hp >= boss.hp then
		return
	end
	boss.hp = hp
	emit(battle.queued, { kind = "WorldHp", id = boss.id, hp = hp, maxHp = boss.maxHp })
	if hp <= 0 then
		fall(battle, boss, battle.queued)
		finishStage(battle, true, battle.queued)
	end
end

-- The guild boss's level and HP left after the damage sent so far, when others got him further than this fight thinks.
-- The events wait in the battle's queue.
function BattleSim.guildSync(battle: Battle, level: number, left: number)
	local world = battle.world
	if world == nil or battle.phase ~= "Fighting" or not world.boss.alive then
		return
	end
	local boss, view = world.boss, world.view
	local newLevel, hp = GuildRules.afterHit(level, left, world.unsent)
	local mine = view.level or 1
	if newLevel < mine or (newLevel == mine and hp >= boss.hp) then
		return
	end
	view.level = newLevel
	boss.maxHp = GuildRules.bossHp(newLevel)
	boss.hp = hp
	emit(battle.queued, { kind = "WorldHp", id = boss.id, hp = hp, maxHp = boss.maxHp, level = newLevel })
end

-- Ends a World Boss fight from outside (the window closed: "Closed"). The events wait in the queue.
function BattleSim.worldEnd(battle: Battle, ending: string)
	local world = battle.world
	if world == nil or battle.phase ~= "Fighting" then
		return
	end
	world.ending = ending
	finishStage(battle, false, battle.queued)
end

-- How a World Boss fight ended (nil while it goes on, or outside one).
function BattleSim.worldEnding(battle: Battle): string?
	local world = battle.world
	return if world then world.ending else nil
end

-- The guild boss's level now: every time he goes down he stands up a level higher. Nil in any other fight.
function BattleSim.guildLevel(battle: Battle): number?
	return if battle.world then battle.world.view.level else nil
end

function BattleSim.snapshot(battle: Battle): Snapshot
	local fighters = {}
	for _, fighter in battle.fighters do
		if fighter.alive or fighter.side == "Hero" then
			local snapshot = info(fighter)
			if battle.world then
				snapshot.constellationStars = battle.world.stars[fighter]
			end
			table.insert(fighters, snapshot)
		end
	end
	local pet = battle.pet
	local plan = battle.plan
	local coming: { string } = if battle.coming then table.clone(battle.coming.enemies) else {}
	if plan then
		for round = battle.wave + 1, #plan.rounds do
			for _, enemyId in plan.rounds[round] do
				if not table.find(coming, enemyId) then
					table.insert(coming, enemyId)
				end
			end
		end
	end
	return {
		wave = battle.wave,
		coming = coming,
		opening = battle.opening,
		fighters = fighters,
		origins = battle.origins,
		pet = if pet
			then {
				petId = pet.petId,
				quality = pet.quality,
				stars = pet.stars,
				cooldown = pet.skill.cooldown,
				timer = pet.timer,
			}
			else nil,
		stage = if plan
			then {
				key = plan.key,
				difficulty = plan.difficulty,
				rounds = #plan.rounds,
				rush = if battle.rush then table.clone(battle.rush) else nil,
				originBoss = plan.originBoss,
				originState = if battle.originBoss and battle.originBoss.originFight
					then table.clone(battle.originBoss.originFight.view)
					else nil,
				raidBoss = plan.raidBoss,
				raidState = if battle.raid
					then (function(view: BattleTypes.RaidState): BattleTypes.RaidState
						local copy = table.clone(view)
						copy.dust = table.clone(view.dust)
						copy.staged = StagedBosses.copy(view.staged)
						return copy
					end)(battle.raid.view)
					else nil,
				worldBoss = plan.worldBoss,
				worldState = if battle.world then table.clone(battle.world.view) else nil,
			}
			else nil,
	}
end

local function restart(battle: Battle, wave: number, events: { BattleEvent })
	battle.restartNext = nil
	Lasting.drop(battle)
	table.clear(battle.records)
	battle.fighters = {}
	battle.requested = {}
	battle.cutIn = nil
	battle.ultimateGap = 0
	battle.shieldTimer = 0
	battle.boostTimer = 0
	battle.dodgeTimer = 0
	battle.hasteTimer = 0
	-- Like a new battle, the pet starts on a full cooldown with no effects going.
	battle.pet = if battle.petChoice then newPetRun(battle.petChoice) else nil
	if battle.plan and wave == 1 then
		-- A story stage starting over counts its time and falls from nothing again.
		battle.elapsed = 0
		battle.falls = 0
	end
	spawnTeam(battle)
	battle.wave = wave
	emit(events, { kind = "Reset", snapshot = BattleSim.snapshot(battle) })
	startWave(battle, wave, events)
end

-- A new battle for this team (slot 1 first), already on `firstWave` (1 if not given). `origins`
-- says whether origins count in it (see Origins); they don't in Infinite. `pet` is the equipped pet,
-- if there is one. With a `plan` it's that story stage, from its first round.
function BattleSim.new(
	team: { TeamMember },
	rng: Random,
	firstWave: number?,
	origins: boolean?,
	pet: BattlePet?,
	plan: BattleTypes.StagePlan?,
	duelOffset: number?,
	opening: boolean?,
	week: BattleTypes.WeekRule?,
	health: number?
): Battle
	local battle: Battle = {
		week = week,
		health = health,
		team = team,
		rng = rng,
		origins = origins == true,
		wave = 0,
		phase = "Fighting",
		phaseTimer = 0,
		fighters = {},
		nextId = 1 + (duelOffset or 0),
		auto = duelOffset ~= nil,
		requested = {},
		cutIn = nil,
		ultimateGap = 0,
		blasts = {},
		loans = {},
		wheels = {},
		policies = {},
		boxes = {},
		shieldTimer = 0,
		boostTimer = 0,
		dodgeTimer = 0,
		hasteTimer = 0,
		petChoice = pet,
		pet = if pet then newPetRun(pet) else nil,
		falls = 0,
		records = {},
		revivable = false,
		revives = 0,
		reviveCheckpoint = 0,
		queued = {},
		unkillable = false,
		plan = plan,
		elapsed = 0,
		lab = nil,
		rush = nil,
	}
	spawnTeam(battle)
	if opening then
		local boss = BattleConfig.HERO_BOSS_PREFIX .. TutorialConfig.BOSS_HERO
		battle.opening = true
		battle.awaitingUltimate = true
		battle.unkillable = true
		battle.coming = { wave = 1, enemies = { boss }, boss = boss }
		-- The strongest attacker's ultimate is the one taught: a support's wouldn't hit him.
		local star: Fighter? = nil
		local best = -1
		for _, fighter in battle.fighters do
			if fighter.side == "Hero" then
				local support = HeroDefinitions[fighter.defId].role == "Support"
				local worth = if support then 0 else fighter.attack
				if worth > best then
					star, best = fighter, worth
				end
				fighter.energy = TutorialConfig.OTHERS_ENERGY
			end
		end
		if star then
			star.energy = BattleConfig.ENERGY_MAX
			battle.starId = star.id
		end
	end
	if not duelOffset then
		startWave(battle, if plan then 1 else firstWave or 1, {})
	end
	return battle
end

-- Whether two heroes' gear adds up to the same (no gear is the same as gear that adds nothing).
local function sameGear(a: GearBonus?, b: GearBonus?): boolean
	local left = (a or {}) :: { [string]: number }
	local right = (b or {}) :: { [string]: number }
	for _, stat in GearStats.STAT_ORDER do
		if (left[stat] or 0) ~= (right[stat] or 0) then
			return false
		end
	end
	return true
end

-- Whether two heroes wear the same pieces at the same grades (for their passives).
local function samePieces(a: { BattleTypes.WornPiece }?, b: { BattleTypes.WornPiece }?): boolean
	local left, right = a or {}, b or {}
	if #left ~= #right then
		return false
	end
	for index, piece in left do
		if piece.gearId ~= right[index].gearId or piece.quality ~= right[index].quality then
			return false
		end
	end
	return true
end

local function sameTeam(a: { TeamMember }, b: { TeamMember }): boolean
	if #a ~= #b then
		return false
	end
	for index, member in a do
		local other = b[index]
		if
			other.id ~= member.id
			or other.slot ~= member.slot
			or other.level ~= member.level
			or other.grade ~= member.grade
			or (other.ascended == true) ~= (member.ascended == true)
			or other.skin ~= member.skin
			or (other.idle == true) ~= (member.idle == true)
		then
			return false
		end
		if not sameGear(member.gear, other.gear) or not samePieces(member.pieces, other.pieces) then
			return false
		end
	end
	return true
end

local function samePet(a: BattlePet?, b: BattlePet?): boolean
	if a == nil or b == nil then
		return a == b
	end
	return a.petId == b.petId and a.quality == b.quality and (a.stars or 0) == (b.stars or 0)
end

-- The player changed the team or the equipped pet, or levelled up its heroes: the wave being fought
-- starts over with the new team (during the break after a cleared wave, the next wave; after a
-- defeat, the checkpoint, as it would anyway). A story stage starts over from its first round
-- instead, so its stars count the new team's whole fight; a finished one just keeps the team for
-- later. Returns what happened: nothing if the team and the pet are the same.
function BattleSim.changeTeam(battle: Battle, team: { TeamMember }, pet: BattlePet?): { BattleEvent }
	local events: { BattleEvent } = {}
	if sameTeam(battle.team, team) and samePet(battle.petChoice, pet) then
		return events
	end
	battle.team = team
	battle.petChoice = pet
	if
		battle.phase == "Over"
		or battle.originBoss
		or battle.raid
		or battle.world
		or (battle.plan and battle.plan.rush)
	then
		-- A finished story stage, or a Boss Rush run (it can't start over): the next one starts with
		-- them.
		return events
	end
	local wave = if battle.plan
		then 1
		elseif battle.phase == "WaveBreak" then (if battle.restartNext then 1 else battle.wave + 1)
		elseif battle.phase == "Defeated" then Waves.checkpointFor(battle.wave)
		else battle.wave
	restart(battle, wave, events)
	emit(events, { kind = "TeamChanged", wave = wave })
	return events
end

-- Heroes that levelled up by fighting (Progress.teamXp) take their new level in the battle at once,
-- without the wave starting over as changeTeam would: HP and attack grow as much as the level grows
-- them, and a hero keeps its share of HP. Only a higher level for the same hero in the same place
-- counts; anything else waits for changeTeam. Returns the events (HeroLevel).
function BattleSim.setLevels(battle: Battle, team: { TeamMember }): { BattleEvent }
	local events: { BattleEvent } = {}
	if battle.lab or #team ~= #battle.team then
		return events
	end
	local pet = battle.pet
	local passive = if pet then pet.passive else nil
	local power = BattleConfig.TEST_TEAM_POWER
	local ids = teamIds(battle.team)
	for index, member in battle.team do
		local other = team[index]
		if
			other.id ~= member.id
			or other.slot ~= member.slot
			or other.grade ~= member.grade
			or (other.ascended == true) ~= (member.ascended == true)
			or other.skin ~= member.skin
			or other.level <= member.level
		then
			continue
		end
		local bonus = HeroStats.addBonuses(member.gear :: any, passive :: any, TeamUps.bonus(ids, member.id))
		local before = HeroStats.stats(member.id, member.level, member.grade, bonus, member.ascended)
		local after = HeroStats.stats(member.id, other.level, member.grade, bonus, member.ascended)
		if pet and #battle.team > 0 then
			-- The pet's skill goes by the team's attack before its passive (spawnTeam).
			local plainBefore = HeroStats.stats(member.id, member.level, member.grade, member.gear, member.ascended)
			local plainAfter = HeroStats.stats(member.id, other.level, member.grade, member.gear, member.ascended)
			pet.attack += (plainAfter.attack - plainBefore.attack) * power / #battle.team
		end
		member.level = other.level
		for _, fighter in battle.fighters do
			if fighter.side == "Hero" and fighter.defId == member.id and fighter.slot == member.slot then
				-- Scaled, so what its passive and statuses added at the start grows with it.
				local hpGrowth = after.maxHp / math.max(before.maxHp, 1)
				fighter.attack *= after.attack / math.max(before.attack, 1)
				local maxHp = math.round(fighter.maxHp * hpGrowth)
				if fighter.alive then
					fighter.hp = math.clamp(math.round(fighter.hp * hpGrowth), 1, maxHp)
				end
				fighter.maxHp = maxHp
				if fighter.grown then
					fighter.grown.base *= hpGrowth
				end
				fighter.level = other.level
				emit(events, {
					kind = "HeroLevel",
					id = fighter.id,
					level = other.level,
					hp = fighter.hp,
					maxHp = maxHp,
				})
			end
		end
	end
	return events
end

-- The player tapped a hero's card. If the hero's ultimate is charged, it fires as soon as an enemy
-- is in reach and no other ultimate is showing. Returns whether the tap counted.
function BattleSim.requestUltimate(battle: Battle, fighterId: number, ownerId: number?): boolean
	if battle.awaitingUltimate and (battle.held == nil or fighterId ~= battle.starId) then
		return false
	end
	for _, fighter in battle.fighters do
		if fighter.id == fighterId and fighter.ownerId == ownerId and isCharged(fighter) then
			battle.requested[fighterId] = true
			return true
		end
	end
	return false
end

-- The player tapped one of a hero's ability squares (the piece in `slot`). If it's ready, it fires as
-- soon as the hero can (tickAbilities). Returns whether the tap counted.
function BattleSim.requestAbility(battle: Battle, fighterId: number, slot: string, ownerId: number?): boolean
	for _, fighter in battle.fighters do
		if fighter.id == fighterId and fighter.ownerId == ownerId and fighter.alive then
			for _, ability in fighter.abilities do
				if ability.slot == slot and ability.timer <= TIMER_DONE then
					ability.requested = true
					return true
				end
			end
		end
	end
	return false
end

-- True while an ultimate plays: during its cut-in the fight stands still, and while its animation
-- plays (ULTIMATE_GAP) the fight goes on. These ticks run at the battle's speed like any other
-- (advance), and the client plays the cut-in and the ultimate's scene at that speed too
-- (Client/Battle/SceneClock), so a fight is the same at every speed, only quicker. They ran at 1x
-- until 2026-12-16, when that made AUTO boss fights at 2x play mostly at 1x (docs/CODEX_TALK.md).
function BattleSim.ultimatePlaying(battle: Battle): boolean
	return battle.cutIn ~= nil or battle.ultimateGap > 0
end

-- True during a Boss Rush break between bosses (BossRushConfig.BREAK). BattleService runs these
-- ticks at 1x speed too, so the time to CASH OUT is the same real time at every battle speed.
function BattleSim.rushBreak(battle: Battle): boolean
	return battle.phase == "WaveBreak" and battle.plan ~= nil and battle.plan.rush == true
end

-- Gives the fighter with this id a status effect (StatusEffects), as a hero, pet or item would:
-- `seconds` long and at `strength` (its usual ones if left out), from the fighter with sourceId (for
-- Burn, Poison and Bleed, which go by its attack). For Studio tests until something in the game
-- gives the new effects. Its events come with the next step's. Returns whether it took.
function BattleSim.applyStatus(
	battle: Battle,
	fighterId: number,
	effect: Effect,
	seconds: number?,
	strength: number?,
	sourceId: number?
): boolean
	local target: Fighter? = nil
	local source: Fighter? = nil
	for _, fighter in battle.fighters do
		if fighter.id == fighterId then
			target = fighter
		end
		if fighter.id == sourceId then
			source = fighter
		end
	end
	if target == nil or not StatusEffects.isEffect(effect) then
		return false
	end
	return applyStatus(target, effect, battle.queued, { seconds = seconds, strength = strength, source = source })
end

-- Admin mode's tools (BattleService). Their events go out with the next step's, unless
-- BattleService sends them first; jumpTo returns its own.

-- Starts the battle over on `wave` with this team and pet.
function BattleSim.jumpTo(battle: Battle, wave: number, team: { TeamMember }, pet: BattlePet?): { BattleEvent }
	local events: { BattleEvent } = {}
	battle.team = team
	battle.petChoice = pet
	-- What was waiting is about fighters that are gone now. A TEST LAB ends.
	battle.queued = {}
	battle.lab = nil
	restart(battle, wave, events)
	return events
end

-- Starts admin mode's TEST LAB: the battle starts over on wave 1 with this team and pet against
-- the lab's dummies, which never attack or fall. Nothing fires by itself (AUTO is BattleService's
-- to turn off): the subject fires once after LAB_FIRST_FIRE, and again every LAB_REPEAT_GAP with
-- REPEAT on, or when labFire asks. jumpTo ends it.
function BattleSim.startLab(battle: Battle, lab: Lab, team: { TeamMember }, pet: BattlePet?): { BattleEvent }
	local events: { BattleEvent } = {}
	battle.team = team
	battle.petChoice = pet
	battle.queued = {}
	battle.lab = lab
	lab.fireIn = LAB_FIRST_FIRE
	restart(battle, 1, events)
	return events
end

-- Fires the TEST LAB's subject now (its events go out with the next step). With REPEAT on, the next
-- one comes a quiet LAB_REPEAT_GAP after it. Returns whether there was one to fire.
function BattleSim.labFire(battle: Battle): boolean
	local lab = battle.lab
	if lab == nil then
		return false
	end
	lab.fireIn = if lab.repeats then LAB_REPEAT_GAP else nil
	return fireLab(battle, battle.queued)
end

-- Turns the TEST LAB's REPEAT on or off without starting it over.
function BattleSim.setLabRepeat(battle: Battle, on: boolean)
	local lab = battle.lab
	if lab == nil then
		return
	end
	lab.repeats = on
	if on and lab.fireIn == nil then
		lab.fireIn = LAB_REPEAT_GAP
	elseif not on then
		lab.fireIn = nil
	end
end

-- Charges every living hero's ultimate. Returns how many heroes it charged.
function BattleSim.fillEnergy(battle: Battle): number
	local count = 0
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" and fighter.alive and not fighter.idle then
			fighter.energy = math.max(fighter.energy, BattleConfig.ENERGY_MAX)
			emit(battle.queued, { kind = "Energy", id = fighter.id, energy = math.floor(fighter.energy) })
			count += 1
		end
	end
	return count
end

-- Every living enemy falls, so the next step clears the wave. Not while an ultimate's cut-in shows
-- or between waves. Returns whether it did.
function BattleSim.clearEnemies(battle: Battle): boolean
	if battle.phase ~= "Fighting" or battle.cutIn ~= nil then
		return false
	end
	local any = false
	for _, fighter in battle.fighters do
		if fighter.side == "Enemy" and fighter.alive then
			fall(battle, fighter, battle.queued)
			any = true
		end
	end
	return any
end

-- The status tester: gives `effect`, at its usual length and strength, to every living hero
-- ("Heroes"), every living enemy ("Enemies"), the enemy in front ("FrontEnemy") or the fighter with
-- that id. Burn, Poison and Bleed go by the attack of a living fighter on the other side. Returns
-- how many took it.
function BattleSim.testStatus(battle: Battle, effect: Effect, target: string | number): number
	if not StatusEffects.isEffect(effect) then
		return 0
	end
	local targets: { Fighter } = {}
	local front: Fighter? = nil
	for _, fighter in battle.fighters do
		if not fighter.alive then
			continue
		end
		local side = fighter.side
		if
			(target == "Heroes" and side == "Hero")
			or (target == "Enemies" and side == "Enemy")
			or target == fighter.id
		then
			table.insert(targets, fighter)
		elseif target == "FrontEnemy" and side == "Enemy" and (front == nil or fighter.x < front.x) then
			front = fighter
		end
	end
	if front then
		table.insert(targets, front)
	end
	local count = 0
	for _, fighter in targets do
		local source: Fighter? = nil
		for _, other in battle.fighters do
			if other.alive and other.side ~= fighter.side then
				source = other
				break
			end
		end
		if applyStatus(fighter, effect, battle.queued, { source = source }) then
			count += 1
		end
	end
	return count
end

-- Takes every effect off every fighter. Returns how many it took off.
function BattleSim.clearStatuses(battle: Battle): number
	local count = 0
	for _, fighter in battle.fighters do
		for _, effect in StatusEffects.ORDER do
			if fighter.statuses[effect] then
				endStatus(fighter, effect, battle.queued)
				count += 1
			end
		end
	end
	return count
end

-- A Move event for a fighter that moved this tick. The battle is one line, but the client draws
-- each team in two rows, so a dash also says who it's aimed at (toward) and how far along it is
-- (closeness: 0 at the fighter's place, 1 at its strike spot); the client moves the fighter that
-- far over to the target's row. On the way back it gets closer to 0 again.
local function moveEvent(fighter: Fighter): BattleEvent
	local x = math.round(fighter.x * 10) / 10
	local fromHome = math.abs(fighter.x - fighter.homeX)
	if fighter.action == "Dashing" and fighter.target then
		local target = fighter.target
		local side = if fighter.side == "Hero" then -1 else 1
		local goal = math.abs(target.x + side * fighter.range - fighter.homeX)
		local closeness = if goal <= CLOSE_ENOUGH then 1 else math.clamp(fromHome / goal, 0, 1)
		fighter.towardId = target.id
		fighter.leaveX = fighter.x
		fighter.leaveCloseness = closeness
		return {
			kind = "Move",
			id = fighter.id,
			x = x,
			toward = target.id,
			closeness = math.round(closeness * 100) / 100,
		}
	elseif fighter.action == "Returning" and fighter.towardId then
		-- Back from where the dash ended, at the closeness it had there.
		local leftFrom = math.abs(fighter.leaveX - fighter.homeX)
		local share = if leftFrom <= CLOSE_ENOUGH then 0 else math.clamp(fromHome / leftFrom, 0, 1)
		local closeness = math.round(fighter.leaveCloseness * share * 100) / 100
		return { kind = "Move", id = fighter.id, x = x, toward = fighter.towardId, closeness = closeness }
	end
	return { kind = "Move", id = fighter.id, x = x }
end

-- CASH OUT in a Boss Rush run: after a boss's fall, before the next one comes (its WaveBreak),
-- the run ends there, banked. Returns whether it did; its StageOver comes with the next step.
function BattleSim.bank(battle: Battle): boolean
	local plan = battle.plan
	if plan == nil or not plan.rush or battle.phase ~= "WaveBreak" then
		return false
	end
	finishStage(battle, false, battle.queued, true)
	return true
end

-- Revives (docs/MONETIZATION.md): what the battle's next REVIVE costs in Infinity Gems, or nil if it
-- can't have one. Only player battles can (`revivable`), never the World Boss or the TEST LAB, and
-- no run more than #ShopConfig.REVIVE_COSTS times (`revives`).
function BattleSim.reviveCost(battle: Battle): number?
	if not battle.revivable or battle.world or battle.lab then
		return nil
	end
	return ShopConfig.REVIVE_COSTS[battle.revives + 1]
end

-- Whether the whole team is down and the battle is waiting on a REVIVE.
function BattleSim.reviveOffered(battle: Battle): boolean
	return battle.phase == "ReviveOffer"
end

-- REVIVE, once paid for (BattleService takes the Infinity Gems): every fallen hero gets back up at
-- full HP where they stand, and the fight goes on. False if the battle isn't waiting on one.
function BattleSim.revive(battle: Battle): boolean
	if battle.phase ~= "ReviveOffer" then
		return false
	end
	battle.revives += 1
	battle.phase = "Fighting"
	battle.phaseTimer = 0
	local events = battle.queued
	for _, fighter in battle.fighters do
		-- Heroes a raid boss's Snap took (`dust`) come back with his fall, as always.
		if fighter.side == "Hero" and not fighter.alive and fighter.dust == nil then
			PassiveRunner.reviveHero(battle, fighter, 1, events, true)
		end
	end
	emit(events, { kind = "ReviveOver", revived = true, used = battle.revives })
	return true
end

-- GIVE UP on the REVIVE: the battle is lost on its next step. False if it wasn't waiting on one.
function BattleSim.declineRevive(battle: Battle): boolean
	if battle.phase ~= "ReviveOffer" then
		return false
	end
	battle.phaseTimer = 0
	return true
end

-- Whether the first mission can hold here: every hero back in place, so nobody stands frozen at
-- Dr Demise's side (or it has waited long enough for that).
local function openingSettled(battle: Battle): boolean
	if battle.held ~= nil or battle.elapsed >= (battle.holdFrom or 0) + TutorialConfig.SETTLE then
		return true
	end
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" and fighter.alive and fighter.action ~= "Home" then
			return false
		end
	end
	return true
end

-- Advances the battle by dt seconds and returns what happened, in order.
function BattleSim.step(battle: Battle, dt: number): { BattleEvent }
	local events: { BattleEvent } = battle.queued
	battle.queued = {}
	if battle.opening then
		if battle.phase == "WaveBreak" then
			return events
		end
		local star = battle.starId
		if battle.holdFrom == nil and battle.awaitingUltimate and battle.elapsed >= TutorialConfig.PROMPT_AT then
			battle.holdFrom = battle.elapsed
		end
		if battle.awaitingUltimate and star and battle.holdFrom and openingSettled(battle) then
			if battle.held == nil then
				battle.held = 0
				for _, fighter in battle.fighters do
					if fighter.id == star then
						fighter.energy = BattleConfig.ENERGY_MAX
					end
				end
				emit(events, { kind = "OpeningPrompt", id = star })
			end
			-- The tap's cut-in clears the request before the ultimate itself goes off.
			if not battle.requested[star] and battle.cutIn == nil then
				battle.held = (battle.held or 0) + dt
				if (battle.held or 0) < TutorialConfig.AUTO_AFTER then
					return events
				end
				battle.requested[star] = true
			end
		end
	end
	local moved: { Fighter } = {}
	-- The wait after an ultimate, while its scene plays (ultimatePlaying).
	battle.ultimateGap = math.max(0, battle.ultimateGap - dt)

	if battle.phase == "Fighting" then
		local cutIn = battle.cutIn
		if cutIn == nil then
			battle.elapsed += dt
			-- The cap is a hard boundary. No projectile, passive, pet or attack may land
			-- on an already completed fight, including later in this very step.
			local world = battle.world
			if world and battle.elapsed + TIMER_DONE >= WorldBossConfig.CAP then
				battle.elapsed = WorldBossConfig.CAP
				world.ending = "Time"
				tellWorld(world, events)
				finishStage(battle, false, events)
				Lasting.drop(battle)
				return events
			end
		end
		if cutIn then
			cutIn.timer -= dt
			-- TIMER_DONE: ten 0.1 s steps leave a hair above 0, which used to cost an 11th tick.
			if cutIn.timer <= TIMER_DONE then
				battle.cutIn = nil
				if cutIn.fighter.side == "Enemy" then
					fireSpecial(battle, cutIn.fighter, events)
				else
					useUltimate(battle, cutIn.fighter, events)
					if battle.raid and battle.raid.boss.staged then
						StagedBosses.heroCast(battle, battle.raid, cutIn.fighter, events)
					end
				end
			end
		else
			-- Expire before any damage this step. Cut-ins don't advance fighting time.
			for _, enemy in battle.fighters do
				local bounty = enemy.bounty
				if bounty and battle.elapsed + TIMER_DONE >= bounty.expires then
					enemy.bounty = nil
					emit(events, { kind = "Bounty", source = bounty.source, target = enemy.id, active = false })
				end
			end
			tickRange(battle, dt, events)
			Lasting.tick(battle, dt, events)
			tickBlasts(battle, dt, events)
			tickPetSteps(battle, dt, events)
			tickStatuses(battle, dt, events)
			PassiveRunner.tick(battle, dt, events)
			tickGiants(battle, dt, events)
			tickLab(battle, dt, events)
			tickRush(battle, dt, events)
			tickWorld(battle, dt, events)
			if battle.originBoss then
				tickOrigin(battle, battle.originBoss, events)
			end
			tickRaid(battle, events)
			startReadyUltimate(battle, events)
			if battle.cutIn == nil then
				tickPetTimer(battle, dt, events)
				tickAbilities(battle, dt, events)
				for _, fighter in battle.fighters do
					if battle.cutIn then
						-- A boss started its cut-in: the fight stands still from there.
						break
					end
					if fighter.alive then
						act(battle, fighter, dt, events, moved)
					end
				end
			end
		end
		local main = battle.originBoss
		if main and main.alive and main.originFight and main.originFight.spawnClones then
			spawnClones(battle, main, main.originFight, events)
		end
		local raid = battle.raid
		if raid and raid.spawnFakes and battle.phase == "Fighting" then
			spawnFakes(battle, raid, events)
		end
		rememberHp(battle)
		local plan = battle.plan
		local world = battle.world
		if
			(battle.originBoss and not battle.originBoss.alive)
			or (raid and not raid.boss.alive)
			or (world and not world.boss.alive)
			or not anyAlive(battle, "Enemy")
		then
			endRange(battle, events)
			dropBlasts(battle, plan == nil or battle.wave < #plan.rounds)
			if raid then
				-- His fakes vanish with him, and the heroes the Snap took come back for the win.
				for _, fake in raid.fakes do
					if fake.alive then
						fall(battle, fake, events)
					end
				end
				raid.fakes = {}
				dustBack(raid, events)
				StagedBosses.over(raid, events)
			end
			if plan and battle.wave >= #plan.rounds then
				finishStage(battle, true, events)
			else
				clearWave(battle, events)
			end
		elseif not anyAlive(battle, "Hero") and not PassiveRunner.reviving(battle) then
			Lasting.drop(battle)
			-- (A hero about to get back up from its passive holds the defeat off.) A battle that can
			-- still have a paid revive waits for it first.
			local cost = BattleSim.reviveCost(battle)
			if cost then
				battle.phase = "ReviveOffer"
				battle.phaseTimer = ShopConfig.REVIVE_WAIT
				battle.requested = {}
				emit(events, {
					kind = "ReviveOffer",
					cost = cost,
					used = battle.revives,
					most = #ShopConfig.REVIVE_COSTS,
					seconds = ShopConfig.REVIVE_WAIT,
				})
			else
				loseFight(battle, events)
			end
		end
	elseif battle.phase == "ReviveOffer" then
		battle.phaseTimer -= dt
		if battle.phaseTimer <= TIMER_DONE then
			emit(events, { kind = "ReviveOver", revived = false, used = battle.revives })
			loseFight(battle, events)
		end
	elseif battle.phase == "WaveBreak" then
		tickPetSteps(battle, dt, events)
		tickStatuses(battle, dt, events)
		-- Heroes that were out attacking dash back to their places while the next wave gets ready.
		for _, fighter in battle.fighters do
			if fighter.alive and fighter.side == "Hero" and fighter.action == "Returning" then
				travel(fighter, fighter.homeX, BattleConfig.DASH_SPEED, dt, moved)
				if isAt(fighter, fighter.homeX) then
					fighter.action = "Home"
				end
			end
		end
		battle.phaseTimer -= dt
		if battle.phaseTimer <= 0 then
			if battle.restartNext then
				restart(battle, 1, events)
			else
				startWave(battle, battle.wave + 1, events)
			end
		end
	elseif battle.phase == "Defeated" then
		battle.phaseTimer -= dt
		if battle.phaseTimer <= 0 then
			-- Infinite starting over is a new run, with its revives back (a stage's defeat ends it).
			battle.revives = 0
			restart(battle, Waves.checkpointFor(battle.wave), events)
		end
	end

	for _, fighter in moved do
		if fighter.alive then
			emit(events, moveEvent(fighter))
		end
	end
	reportPetTimer(battle, events)
	reportAbilityTimers(battle, events)
	if not battle.opening then
		reportBossCharges(battle, events)
	end
	return events
end

-- When the server falls behind, a battle catches up at most this many ticks in one frame and
-- skips the rest, instead of piling up work.
local MAX_TICKS_PER_FRAME = 8

function BattleSim.advance(
	run: { battle: Battle, owed: number, speed: number },
	deltaTime: number
): ({ BattleEvent }, number)
	local tickLength = 1 / BattleConfig.TICK_RATE
	-- A Boss Rush break between bosses and the wait for a REVIVE last the same real time at every
	-- speed. Ultimates go at the battle's speed (ultimatePlaying).
	local rate = if BattleSim.rushBreak(run.battle) or BattleSim.reviveOffered(run.battle) then 1 else run.speed
	run.owed += deltaTime * rate
	local events: { BattleTypes.BattleEvent } = {}
	local ticks = 0
	while run.owed >= tickLength and ticks < MAX_TICKS_PER_FRAME do
		run.owed -= tickLength
		ticks += 1
		local stepEvents = BattleSim.step(run.battle, tickLength)
		table.move(stepEvents, 1, #stepEvents, #events + 1, events)
	end
	if run.owed >= tickLength then
		run.owed = 0
	end
	return events, tickLength / rate
end

-- Each side owns the front of its fighter list. Coordinates in outbound
-- moves are always relative to the moving hero's own side. Without `rules` it's
-- a challenge: origins off and both sides on AUTO.
function BattleSim.duel(
	a: { TeamMember },
	b: { TeamMember },
	petA: BattlePet?,
	petB: BattlePet?,
	rng: Random,
	rules: DuelRules?
)
	local given: DuelRules = rules or {}
	local left = BattleSim.new(a, rng, nil, given.origins, petA, nil, 0, nil, given.week, given.health)
	local right = BattleSim.new(b, rng, nil, given.origins, petB, nil, #a, nil, given.week, given.health)
	left.auto = given.manual ~= true
	BattleSim.flipDuel(right)
	table.move(right.fighters, 1, #b, #a + 1, left.fighters)
	table.move(left.fighters, 1, #a, #b + 1, right.fighters)
	left.rival, right.rival = right, left
	startWave(left, 1, left.queued)
	BattleSim.flipDuel(left)
	startWave(right, 1, right.queued)
	BattleSim.flipDuel(left)
	local roster: { FighterInfo } = {}
	for _, side in { left, right } do
		for i = 1, #side.team do
			table.insert(roster, info(side.fighters[i]))
		end
		BattleSim.flipDuel(side)
	end
	return left, roster
end

function BattleSim.duelStep(left: Battle, dt: number, secondFirst: boolean)
	local right = assert(left.rival, "Missing opponent")
	local events: { BattleEvent } = {}
	local function turn(side: Battle)
		if side == right then
			BattleSim.flipDuel(left)
		end
		table.move(side.queued, 1, #side.queued, #events + 1, events)
		table.clear(side.queued)
		side.elapsed += dt
		side.ultimateGap = math.max(0, side.ultimateGap - dt)
		for _, unit in side.fighters do
			local bounty = unit.bounty
			if unit.side == "Enemy" and bounty and side.elapsed >= bounty.expires then
				unit.bounty = nil
			end
		end
		tickRange(side, dt, events)
		Lasting.tick(side, dt, events)
		tickBlasts(side, dt, events)
		tickPetSteps(side, dt, events)
		tickStatuses(side, dt, events)
		PassiveRunner.tick(side, dt, events)
		tickGiants(side, dt, events)
		-- Only one team starts a cut-in per tick. The other gets first
		-- priority on the next tick, without advancing during the scene.
		if not left.cutIn and not right.cutIn then
			startReadyUltimate(side, events)
		end
		if not side.cutIn then
			tickPetTimer(side, dt, events)
			tickAbilities(side, dt, events)
			local moved: { Fighter } = {}
			for i = 1, #side.team do
				local hero = side.fighters[i]
				if hero.alive then
					act(side, hero, dt, events, moved)
				end
			end
			for _, hero in moved do
				if hero.alive then
					emit(events, moveEvent(hero))
				end
			end
		end
		rememberHp(side)
		if side == right then
			BattleSim.flipDuel(left)
		end
	end
	-- Pause both clocks for a cut-in. An interrupted caster cannot fire.
	local casting = if left.cutIn then left elseif right.cutIn then right else nil
	if casting and casting.cutIn then
		local cast = casting.cutIn
		cast.timer -= dt
		if cast.timer <= TIMER_DONE then
			casting.cutIn = nil
			if casting == right then
				BattleSim.flipDuel(left)
			end
			if cast.fighter.alive then
				useUltimate(casting, cast.fighter, events)
			end
			if casting == right then
				BattleSim.flipDuel(left)
			end
		end
	else
		turn(if secondFirst then right else left)
		turn(if secondFirst then left else right)
	end
	local a = anyAlive(left, "Hero") or PassiveRunner.reviving(left)
	BattleSim.flipDuel(left)
	local b = anyAlive(right, "Hero") or PassiveRunner.reviving(right)
	BattleSim.flipDuel(left)
	return events, a, b
end

return BattleSim
