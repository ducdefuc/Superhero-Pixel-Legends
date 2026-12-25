--!strict
-- Every hero in the game, by id. The id is also the hero's key in Sprites/SpriteSheets, which holds
-- its art. A hero's rarity decides how often summoning gives it (SummonOdds).
--
-- The owner's final roster of 88 heroes is in src/assets/Heroes/<class>/<rarity>/ (2026-12-12), and
-- each hero's rarity, class and origin here follow it. Heroes taken out of the game wait in
-- HeroVault. Players get heroes from summons (a new player's first team is the best four of their
-- free recruits).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local Passives = require(ReplicatedStorage.Features.Heroes.Passives)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)

-- Worst to best, as the owner sorted the heroes (2026-12-10). Secret and Divine are above Mythic.
export type Rarity = "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret" | "Divine"
-- The four classes, after the art folders. Supports stand behind the line and help the team with
-- their ultimates (heals, shields, a damage boost, a revive), or hold the enemies up.
export type Role = "Tank" | "Fighter" | "Range" | "Support"
-- How the hero's attack effect shows: "Projectile" flies from the hero to the target and the hit
-- lands when it arrives; "Impact" bursts on the target when the hit lands.
export type AttackEffect = "Projectile" | "Impact"

-- Which scene the client shows for an ultimate (Client/Battle: BattleView, FighterScene and a module
-- per scene) and its sounds (HeroAudioMap). What the ultimate does is in its other fields: `shape`
-- says which enemies it reaches (BattleSim picks its targets by it) and the numbers what it does to
-- them and to the team. A scene shows the hits the server sends, one by one as its animation
-- reaches them, so a kind can go with another shape whose look still fits it (check it in the TEST
-- LAB). ShieldWall, ReactorBarrier, WebTrap, Unibeam and ArrowRain have no hero right now; they stay
-- for new heroes to use. The scenes, by the shape each was made for:
-- None: ShieldWall (a shield over every hero); ReactorBarrier (the hero's reactor flares and an
--   energy dome pops up over every hero); ElasticWall (he stretches into a wall; a brace in front
--   of every hero); PulseOverdrive; RadiantAegis (a halo in the sky shines light down on every
--   hero); ShieldOfTheSeraphim; FieldOrders; EmpathicBloom; PhoenixForce; TimeLoop; Mirage (a decoy beside every hero, which an enemy
--   attack that misses hits); ForceBubbles (a bubble on every hero); SandGiant (he rises out of the
--   sand as a giant, who stays for his `giant` seconds).
-- One: Unibeam; FeralLunge (he leaps at the enemy and carves an X into it); TitaniumHaymaker (he
--   charges shoulder-first at it and lands one huge punch); AnnihilationRay; ThornLash (his arm
--   lashes out across the screen to the enemy at the back). With a splash: ArmShockwave;
--   ExplosiveArrow (an arrow bursting on the front enemy); KingpinsCrush (he grabs the front enemy
--   and hurls it back through the line).
-- Front: RageSmash; GrenadeBarrage; BoulderCrash; ShieldCharge (he charges into them and knocks
--   them back); BusterBarrier (he slams the ground, and a rock wall rises in front of every hero);
--   RootSnare; IronSphere (a ball of scrap metal crushing them); GreatApeSlam (he leaps
--   and slams his club, the ground cracking under them); TailSweep (his tail sweeps through them).
-- InPlace: SeismicSlam (he leaps onto them and slams the ground, an energy pillar erupting under
--   him); UnstoppableCharge (he charges through the whole line, a heavy impact on the back one); BoundingFury; DestroyersSpin (he spins through them with both knives, an X cut on
--   each); RhinoCharge (he charges horn first through the line, the front one stunned); ChainHammer
--   (his hammer swings out on its chain through the line, then crashes down on the front one); BinaryBeam;
--   OpticBlast; WingStorm; KatanaCyclone; KineticBurst (shield pulse);
--   ShockChain (Widow's Line), TalonDive; WebBarrage (web shots, and
--   each enemy stuck under a web); MindLock (every enemy's mind held still); WebTrap; VibroShockwave
--   (Zapper's vibro-blast rolls through the line, shaking every enemy).
-- Screen: SurvivalOfTheFittest (the ground splits beneath the enemy line), GemCataclysm (Snap),
--   TendrilEruption (spikes race along the ground from the hero and tendrils burst up under
--   every enemy, while he stays in his place); TimeRift (rifts opening under every enemy);
--   ChaosPortal (a huge portal tears open over the enemies and strikes every one); QuantumQuake (he
--   grows giant and stomps, and a shockwave rolls along the ground through every enemy);
--   ThunderStorm (a storm cloud rolls over them and lightning strikes each); BladeField (blades
--   burst up under every enemy); PowerCosmic (he surfs low across the screen on his board, blasting
--   every enemy he passes); EmeraldHex (a meteor out of a rune circle in the sky, the ground
--   erupting under every enemy); PsionicCataclysm (the sky turns red and violet and three
--   screen-tall psionic waves sweep the battlefield, a pass each).
-- Focus: SpearStorm; TwinBlasters; PulseBarrage; CubeSurge. Weakest: Reaping; ArrowRain (Cowseye's
--   Bullseye keeps the stand-in's falling knives).
-- Passes: MachBlitz (a run through the line each pass); FullArsenal (bullets and missiles sweeping
--   the line). Sweep: Ricochet; TenRings; FireTornado (a fire tornado sweeping the line);
--   ChainLightning (a bolt jumping from enemy to enemy along the line).
-- Random: FishbowlDrones; ArrowRain; DaggerVolley; PumpkinBombs; ThunderSquall; RoyalFlush (charged cards, each
--   showing the suit it drew); DebrisStorm (debris torn up and hurled with his mind).
export type UltimateKind =
	"ShieldWall"
	| "RageSmash"
	| "BoulderCrash"
	| "ShieldCharge"
	| "TendrilEruption"
	| "FeralLunge"
	| "QuantumQuake"
	| "TitaniumHaymaker"
	| "GemCataclysm"
	| "SurvivalOfTheFittest"
	| "ReactorBarrier"
	| "SeismicSlam"
	| "ThornLash"
	| "ShockChain"
	| "TalonDive"
	| "DetonatorPunch"
	| "VenomTail"
	| "DarkforceSlash"
	| "StarPortalBarrage"
	| "GlaiveCrescent"
	| "CopycatCombo"
	| "StarlightSpears"
	| "SpearStorm"
	| "BoundingFury"
	| "ArmShockwave"
	| "Ricochet"
	| "DaggerVolley"
	| "KatanaCyclone"
	| "Reaping"
	| "DestroyersSpin"
	| "GreatApeSlam"
	| "TailSweep"
	| "RhinoCharge"
	| "KingpinsCrush"
	| "ChainHammer"
	| "SandGiant"
	| "BusterBarrier"
	| "UnstoppableCharge"
	| "KineticBurst"
	| "PowerDrain"
	| "TentacleRampage"
	| "LimboStep"
	| "DaywalkerCross"
	| "KingInBlack"
	| "SwordSun"
	| "AntimatterBurst"
	| "InfinityAnnihilation"
	| "TenRings"
	| "MachBlitz"
	| "WebBarrage"
	| "BinaryBeam"
	| "RootSnare"
	| "Mirage"
	| "ForceBubbles"
	| "RadiantAegis"
	| "ElasticWall"
	| "ShieldOfTheSeraphim"
	| "FishbowlDrones"
	| "FieldOrders"
	| "EmpathicBloom"
	| "PhoenixForce"
	| "TimeLoop"
	| "PulseOverdrive"
	| "ExplosiveArrow"
	| "FullArsenal"
	| "TimeRift"
	| "EmeraldHex"
	| "FireTornado"
	| "TwinBlasters"
	| "PumpkinBombs"
	| "BladeField"
	| "OpticBlast"
	| "AnnihilationRay"
	| "PulseBarrage"
	| "MindLock"
	| "IronSphere"
	| "CubeSurge"
	| "ChaosPortal"
	| "GrenadeBarrage"
	| "ThunderSquall"
	| "WingStorm"
	| "VibroShockwave"
	| "RoyalFlush"
	| "DebrisStorm"
	| "ChainLightning"
	| "PowerCosmic"
	| "PsionicCataclysm"
	| "SentinelBeam"
	| "PenanceStare"
	| "WebTrap"
	| "Unibeam"
	| "ThunderStorm"
	| "ArrowRain"
	-- The ascended ultimates (docs/ASCENSION.md; each with its hero's build batch).
	-- AT1: AlphaInstinct (Wildheart Alpha leaps into the line, the ground erupting and a shock ring
	--   rolling out, a claw flash on each enemy); NullVendetta (Null Specter's knives cross the line
	--   and come back, a red X on each enemy each way); RoarOfTheJabari (Apex Warchief's club raises a
	--   rock ridge under the front enemies, then the great ape spirit rises behind him and roars a
	--   ring over the line); AcidMire (Drakescale's claws rake the ground and an acid pool spreads
	--   under the enemy line, bubbling up under each enemy it burns); IronhornCharge (Ironhorn
	--   Colossus charges through the line and back, gold cracks and rocks bursting under each enemy);
	--   WorldrootCocoon (a glowing tree rises behind the team, its branches wrap every hero, roots
	--   cage the front enemy and thorn vines lash the line).
	| "AlphaInstinct"
	| "NullVendetta"
	| "RoarOfTheJabari"
	| "AcidMire"
	| "IronhornCharge"
	| "WorldrootCocoon"
	-- Ascended Epic Tanks (AT2).
	| "Bounty"
	| "ObsidianEruption"
	| "DuneTitan"
	| "PymPunch"
	| "Worthy"
	-- Ascended Legendary and Mythic Tanks (AT3).
	| "UnibeamOverdrive"
	| "CrimsonEarthbreaker"
	| "ClobberinTime"
	| "Steelquake"
	| "TectonicMace"
	| "Devour"
	| "Worldbreaker"
	-- Ascended Rare Fighters (AF1).
	| "RedRoomProtocol"
	| "VibraniumResonance"
	| "TalonCyclone"
	| "DeadMansSwitch"
	| "LightsOut"
	| "VenomBurst"
	-- Ascended Epic Fighters (AF2).
	| "WinterProtocol"
	| "BerserkerFrenzy"
	| "Shatterweb"
	| "PhotonCaptain"
	| "VibraniumAbsorption"
	| "DevouringVortex"
	| "KrakenProtocol"
	| "LimboGates"
	| "RingDominion"
	| "Ragnarok"
	| "GhostIaido"
	| "NovaOutlaw"
	| "MissileSwarm"
	| "TesseractCage"
	| "TrickShot"
	| "Resonance"
	| "Warforge"
	| "AllIn"
	| "ShieldDive"
	| "CrimsonGaze"
	| "NanoArsenal"
	| "VoidWhisper"
	| "SovereignStorm"
	| "Firestorm"
	| "HallowOverlord"
	| "TemporalEcho"
	| "ArmyOfHel"
	| "DominionOmega"
	| "Tempest"
	| "CometRun"
	| "ContainmentGrid"
	| "HellfireJudgment"
	| "Overmind"
	| "DirectorsStrike"
	| "SlingRingSanctuary"
	| "EdenLullaby"
	| "IllusionDome"
	| "SpiritOfBast"
	| "Yggdrasil"
	| "BoundlessDome"
	| "DreadPact"
	| "PhoenixEternal"
	| "Paragon"
	| "ImmortalZeal"
	| "Mimic"
	| "ConvergingSpears"
	| "HarvestMoon"
	| "MaximumMayhem"
	| "FrozenMoment"
	| "YinAndYang"

-- A status effect an ultimate gives (see StatusEffects), on top of what its kind does. `to` says who
-- gets it:
--   "Hit": every enemy the ultimate hits, as each hit lands.
--   "FirstHit": the first enemy it hits (the front one, for ArmShockwave); "OtherHits": the rest.
--   "Self": the hero who fired it. "Team": every living hero.
--   "Screen": every enemy on the screen, including the ones still walking in.
--   "InPlace": every enemy in place, whichever its shape hits (Roar of the Jabari hits the front
--   enemies and cows them all).
-- `seconds` and `strength` are the effect's usual ones if left out. Burn, Poison and Bleed go by the
-- hero's attack. (docs/STATUS_EFFECTS_REVIEW.md has why each hero has its own.)
export type UltimateStatus = {
	effect: StatusEffects.Effect,
	-- OpeningHit applies only to the initial combo before a burst.
	before: boolean?, -- Apply a line or screen effect before resolving damage.
	to: "Hit"
		| "OpeningHit"
		| "LastPass"
		| "OddHit"
		| "FirstHit"
		| "OtherHits"
		| "Self"
		| "Team"
		| "Screen"
		| "Return"
		| "Finisher"
		| "InPlace",
	seconds: number?,
	strength: number?,
}

-- A stat buff an ultimate gives the hero himself (Ultimate.selfBuffs): `stat` by `value` for
-- `seconds`, as a passive's Buff does: dodge (0.2 is 20% of attacks dodged), critChance (added),
-- damage (deals more), damageTaken (takes more; negative for less), attackSpeed or lifesteal.
export type UltimateBuff = {
	stat: "dodge" | "critChance" | "damage" | "damageTaken" | "attackSpeed" | "lifesteal",
	value: number,
	seconds: number,
}

-- Which enemies an ultimate reaches: the price list's shapes (docs/KIT_PLAN.md, "How a kit is
-- priced"). BattleSim picks its targets by it, front to back by places in the line. Only enemies
-- that have walked to their place in the line count (see BattleConfig), except on "Screen". Without
-- power or hpLoss it deals no damage, but its hold and the statuses that go to the enemies it hits still
-- land on each enemy it reaches.
--   "None": no enemy; what it does is for the team (its numbers) or in its statuses.
--   "One": one enemy, the one `pick` picks. With `splash`, every other enemy in place takes splash
--     times attack too (the ones behind it, when it picks the front one).
--   "Front": every enemy within `reach` of the front enemy.
--   "InPlace": every enemy in place.
--   "Screen": every enemy on the screen, even ones still walking in (with `byPosition`, front to
--     back by where they stand right now instead).
--   "Focus": `hits` hits, each on the enemy `pick` picks at that moment. The front or back one stays
--     it until it falls, and then the rest go to the next; the one with the most HP can change as
--     the hits land.
--   "Weakest": `hits` hits, each on the enemy with the least HP left at that moment.
--   "Random": `hits` hits, each on a random enemy still standing.
--   "Sweep": `hits` hits, each on the next enemy standing along the line from the last one hit. At
--     the back it starts over at the front, or with `bounce` turns around (and at the front again).
--   "Passes": `hits` runs through the line, each hitting every enemy still standing.
export type UltimateShape =
	"None"
	| "One"
	| "Front"
	| "InPlace"
	| "Screen"
	| "Focus"
	| "Weakest"
	| "Random"
	| "Sweep"
	| "Passes"
	| "Rings"

-- Which enemy a "One" or "Focus" ultimate picks of the ones still standing: the front one, the back
-- one, or the one with the most or the least HP left (the front one of those on a tie).
-- The suit a hit of a `suits` ultimate drew (Ultimate.suits).
export type UltimateSuit = "Hearts" | "Diamonds" | "Clubs" | "Spades"

export type UltimatePick = "Front" | "Back" | "MostHp" | "LeastHp"

export type Ultimate = {
	name: string,
	-- The scene the client shows (UltimateKind). What the ultimate does is in the fields below.
	kind: UltimateKind,
	-- Which enemies it reaches (UltimateShape).
	shape: UltimateShape,
	-- "One" and "Focus": which enemy (UltimatePick). The front one if left out.
	pick: UltimatePick?,
	-- Damage of each hit, as a multiple of the hero's attack. 0 for ultimates that deal no damage.
	power: number,
	-- How long its hold, the team's buffs, the decoys and the bubbles last.
	seconds: number?,
	-- "Front": how far behind the front enemy's place it reaches.
	reach: number?,
	-- "Focus", "Weakest", "Random" and "Sweep": how many hits. "Passes" and "Screen": how many runs.
	hits: number?,
	-- "Sweep": turns around at either end of the line instead of starting over at the front.
	bounce: boolean?,
	-- "Screen": hits the enemies front to back by where they stand right now, not by their places
	-- in the line (they differ only when one walking in or dashing has passed another). Thunder
	-- Storm and Blade Field always hit that way; the owner kept both orders (2026-12-12).
	byPosition: boolean?,
	-- "One": damage to every other enemy in place, as a multiple of attack.
	splash: number?,
	-- After the opening hits, hit each surviving enemy in place once more. The
	-- return runs back to front and gives Return statuses. The burst runs front to back.
	returnPower: number?,
	burstPower: number?,
	burstDoubleOn: StatusEffects.Effect?,
	-- A sweep can alternate its normal strikes with a weaker strike that heals.
	evenStrike: { power: number, heal: number }?,
	forceEvery: number?, -- Next N attacks trigger the hero's every-Nth attack passive.
	hpCost: number?, -- Fraction of max HP, leaves at least one.
	burstPoison: boolean?, -- Consume the final target's remaining ticks.
	-- Each ring reaches one more place. Armor break builds within a single cast.
	ringBreak: { seconds: number, strength: number }?,
	growth: number?,
	lastHold: boolean?,
	markArmor: { seconds: number, strength: number }?,
	sanctuary: { seconds: number, heal: number }?,
	teamSteal: { seconds: number, value: number }?,
	reviveAll: number?,
	whisper: { seconds: number, power: number, bossPower: number }?,
	chargeBolts: boolean?,
	tornado: number?,
	field: { { effect: StatusEffects.Effect, seconds: number, strength: number? } }?,
	timeLoop: { seconds: number, share: number }?,
	army: { seconds: number, lifetime: number }?,
	lightningGap: number?,
	board: number?,
	flare: number?,
	teamDodge: { value: number, seconds: number }?,
	-- Per-pass damage, adjacent echoes, a weighted hand, or a locked single-target combo.
	pulses: { number }?,
	resonance: { seconds: number, share: number }?,
	hands: { { name: string, weight: number, power: number } }?,
	blades: { power: number, finish: number }?,
	-- Ground effects use fighting seconds. A growing zone's first pulse is its cast.
	zone: { seconds: number, slow: number, eruption: number?, growth: number? }?,
	devour: { below: number, bossPower: number }?,
	-- Roll separately for every surviving enemy hit. The status event
	-- carries the result to the client like any other on-hit status.
	curse: { pool: { Passives.CurseOption }, seconds: number }?,
	-- Pick one stone after the hits. It lasts this wave or until the next roll.
	randomStones: { Passives.Stone }?,
	-- Sweep and Random can finish on the front survivor even if earlier hits missed it.
	-- Only this hit can earn the refund or apply Finisher statuses.
	finisher: { pick: UltimatePick, power: number, stun: number?, energyOnKill: number? }?,
	-- Resolve the enemies in place again after this many seconds of fighting in this wave.
	delayedBlast: {
		line: boolean?,
		originals: boolean?,
		seconds: number,
		power: number,
		shatter: { seconds: number, strength: number }?,
		kinetic: { bonus: number, energy: number }?,
	}?,
	-- Additional strikes scale with missing health at the start of the cast.
	missingHits: { step: number, max: number }?,
	-- Strongest enemy is restrained before the opening beam.
	seize: { seconds: number, armor: number, duration: number }?,
	-- A follow-up picks again after the opening damage. A pin keeps all hits on one enemy.
	followUp: { hits: number, power: number, pick: UltimatePick, distinct: boolean?, pin: number?, seal: number? }?,
	drain: { seconds: number, perEnemy: number }?,
	-- On the primary target's death during this window, pay every other living hero.
	bounty: { seconds: number, energy: number }?,
	-- Independent charges for each living hero, including the caster.
	teamEmpower: { attacks: number, value: number }?,
	-- Hold the chosen enemy, then cut it and splash the others after the hold's
	-- fighting time. A resisted hold still schedules the cut.
	limbo: { seconds: number, seal: number }?,
	-- Focus keeps hitting the selected enemy until it falls, even if the HP ranking changes.
	lockTarget: boolean?,
	-- A pool on the enemy line (Drakescale's Acid Mire): every `every` seconds of fighting time after
	-- the cast, `ticks` times, every enemy in place then (also those that walked in since) takes
	-- `power` times attack and gets `effect` at `strength` until the pool dries up. The cast's own
	-- hits are its first second.
	pool: { ticks: number, every: number, power: number, effect: StatusEffects.Effect?, strength: number? }?,
	-- Passive blocks that come with the ultimate (Wildheart Alpha's claw on each dodge): the hero runs
	-- them beside its passive, and each has an `afterUltimate` condition, so it works only for those
	-- seconds after the cast. The ultimate's text says them; the passive's doesn't.
	blocks: { Passives.Block }?,
	-- A hit on an enemy below `below` of its max HP (as the hit lands) deals `times` the damage
	-- (Cowseye's Bullseye: double below 30%). Any ultimate's hits can use it.
	lowHp: { below: number, times: number }?,
	-- Each hit draws a random suit, rolled by the server and sent with the hit (Gamble's Royal
	-- Flush, UltimateSuit): Hearts heals the living hero with the least HP (as a share) `heal` of its
	-- max HP, Diamonds gives the enemy hit Armor break and Clubs Burn (each its strength and seconds),
	-- Spades deals `spades` times the damage.
	suits: {
		heal: number,
		diamonds: { strength: number, seconds: number },
		clubs: { strength: number, seconds: number },
		spades: number,
	}?,
	-- Screen: pick the half with the highest current HP, then remove this share of each
	-- target's HP. Shields can absorb the loss and it cannot finish an enemy. A World Boss's HP is
	-- the pool every server shares, so he takes a hit of `worldBoss` times attack instead.
	hpLoss: { normal: number, elite: number, boss: number, worldBoss: number }?,
	-- What holds each enemy it hits for `seconds`, after the hit: a Stun, or Conqueror's Time stop.
	-- None if left out.
	hold: StatusEffects.Effect?,
	-- Which of the enemies it hits the hold goes to, as a status's `to` (UltimateStatus): "Hit" (each,
	-- the default), "FirstHit" (the first one it hits: Rhino Charge stuns only the front enemy) or
	-- "OtherHits" (the rest).
	holdTo: ("Hit" | "FirstHit" | "OtherHits")?,
	-- What it does for the team, after its hits, in this order:
	-- The heroes deal damageDealt times the damage while it lasts (a Might; Pulse Overdrive's art).
	damageDealt: number?,
	-- The heroes take damageTaken times the damage while it lasts (a Guard; Shield Wall's art).
	damageTaken: number?,
	-- The heroes attack attackSpeed times as fast while it lasts (a Haste; the orders' art).
	attackSpeed: number?,
	-- Every hero has a decoy beside him while it lasts (Mirage's art; what makes the enemies miss and
	-- hit the decoys is the Blind in its statuses).
	decoys: boolean?,
	-- Every living hero gets a force bubble that soaks up absorb times their max HP of damage, until
	-- it's used up or seconds run out.
	absorb: number?,
	-- Remove all debuffs from living heroes before healing them.
	cleanse: boolean?,
	-- Every living hero gets heal times their max HP back.
	heal: number?,
	-- Restore lost HP from this many fighting seconds ago, at most back to wave start.
	rewind: number?,
	-- After the team heal, revive the earliest fallen hero at this share of max HP.
	reviveFirst: number?,
	-- The hero himself gets selfHeal times his max HP back.
	selfHeal: number?,
	-- Energy every other living hero gets.
	energy: number?,
	statuses: { UltimateStatus }?,
	-- Stat buffs the hero himself gets after its hits, each for its seconds of fighting time: what a
	-- passive's Buff gives (Passives), for the stats no status effect covers (Beasto's dodge).
	selfBuffs: { UltimateBuff }?,
	-- The hero grows into a giant for this many seconds of fighting time: each of his attacks lands
	-- on every other enemy in place too, for the same damage (Gravelman's Sand Giant). The screen
	-- shows him bigger meanwhile. Firing it again while he's a giant starts the seconds over.
	giant: number?,
}

export type HeroDefinition = {
	name: string,
	rarity: Rarity,
	role: Role,
	-- Who wins against whom in battle (see Origins), as the owner sorted the heroes.
	origin: Origins.Origin,
	-- Its class's Rare stats, times its rarity's step, times its build (docs/KIT_PLAN.md, "Base stats"),
	-- written by `python tools/kits/kits.py stats`: change a hero's build in tools/kits, not here.
	stats: BattleTypes.FighterStats,
	attackEffect: AttackEffect,
	-- A speedster leaves a trail of afterimages when it dashes. The owner says which heroes are
	-- speedsters (Speedy Silver, 2026-12-11).
	speedster: boolean?,
	-- Rare to Mythic heroes only: the hero's name once it ascends, which replaces its name everywhere
	-- it shows (owner, 2026-12-15; docs/ASCENDED_NAMES.md). HeroStats.displayName picks it.
	ascendedName: string?,
	-- Fired from the hero's card when its energy is full.
	ultimate: Ultimate,
	-- Its ultimate once it ascends (docs/ASCENSION.md: each hero gets its own in its build batch).
	-- Until then HeroStats.ultimateOf gives a stand-in: the base ultimate's damage raised to the
	-- next rarity's budget.
	ascendedUltimate: Ultimate?,
	-- What the hero does by itself in every battle (Passives; the server runs it). Each hero gets its
	-- own with its kit batch (docs/KIT_PLAN.md, docs/HERO_KITS.md).
	passive: Passives.Passive?,
	-- The ultimate cut-in's color; for a hero without art yet also the block's and its projectile's.
	color: Color3,
}

-- The Titan cycles through these by wave. The Robot draws one per ultimate.
local INFINITY_STONES: { Passives.Stone } = {
	{
		name = "Power Stone",
		effects = { { kind = "Aura", stat = "damage", value = 0.09 } },
	},
	{
		name = "Space Stone",
		effects = { { kind = "Aura", stat = "damageTaken", value = -0.09 } },
	},
	{
		name = "Reality Stone",
		effects = {
			{
				kind = "Status",
				effect = "Blind",
				to = "AllEnemies",
				strength = 0.15,
				seconds = 600,
			},
		},
	},
	{ name = "Soul Stone", effects = { { kind = "Aura", stat = "regen", value = 0.005 } } },
	{
		name = "Time Stone",
		effects = { { kind = "Aura", stat = "attackSpeed", value = 0.09 } },
	},
	{ name = "Mind Stone", effects = { { kind = "Aura", stat = "energy", value = 0.12 } } },
}

local CURSES: { Passives.CurseOption } = {
	{ effect = "Weaken" },
	{ effect = "Slow" },
	{ effect = "ArmorBreak" },
	{ effect = "Blind" },
	{ effect = "Seal" },
}

local HeroDefinitions: { [string]: HeroDefinition } = {
	AngryHero = {
		name = "Angry Hero",
		ascendedName = "Primal Worldbreaker",
		rarity = "Mythic",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Rage Smash",
			kind = "RageSmash",
			shape = "Front",
			power = 5,
			reach = 20,
			statuses = {
				{ effect = "Taunt", to = "Self", seconds = 5 },
				{ effect = "Guard", to = "Self", strength = 0.4, seconds = 5 },
			},
		},
		ascendedUltimate = {
			name = "Worldbreaker",
			kind = "Worldbreaker",
			shape = "Screen",
			hits = 3,
			power = 1.2,
			growth = 0.4,
			hold = "Stun",
			seconds = 0.5,
			lastHold = true,
			statuses = {
				{ effect = "Taunt", to = "Self", seconds = 5 },
				{
					effect = "Guard",
					to = "Self",
					strength = 0.3,
					seconds = 5,
				},
			},
		},
		passive = {
			name = "The Madder He Gets",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.5, max = 0.4, scaling = "MissingHp" } },
				},
				{
					on = "Always",
					when = { selfBelow = 0.3 },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.2 } },
				},
			},
			ascended = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.5, max = 0.4, scaling = "MissingHp" } },
				},
				{
					on = "Always",
					when = { selfBelow = 0.3 },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.2 } },
				},
				{
					on = "Always",
					when = { selfBelow = 0.3 },
					label = "Gamma Healing",
					effects = {
						{ kind = "Regen", share = 0.03 },
					},
				},
			},
		},
		color = Color3.fromRGB(110, 200, 60),
		stats = {
			maxHp = 1820,
			attack = 69,
			attackInterval = 1.15,
			range = 6,
			moveSpeed = 10,
			critChance = 0.08,
		},
	},
	-- His kit (T3, 2026-12-12): he clobbers the enemies at the front and flattens them (Flattened: they
	-- take more damage and attack slower), and his rock skin hits flattened enemies harder.
	RockHero = {
		name = "Rock Hero",
		ascendedName = "Monolith Champion",
		rarity = "Legendary",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Boulder Crash",
			kind = "BoulderCrash",
			shape = "Front",
			power = 2.5,
			reach = 20,
			statuses = { { effect = "Flattened", to = "Hit", seconds = 4 } },
		},
		ascendedUltimate = {
			name = "Clobberin' Time",
			kind = "ClobberinTime",
			shape = "Focus",
			pick = "Front",
			hits = 2,
			power = 2,
			burstPower = 1.5,
			statuses = { { effect = "Flattened", to = "InPlace", strength = 0.2, seconds = 4 } },
		},
		passive = {
			name = "Rock Skin",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Mod", stat = "damageTaken", value = -0.06 },
						{ kind = "Mod", stat = "damage", value = 0.3, when = { targetHas = { "Flattened" } } },
					},
				},
			},
			ascended = {
				{
					on = "Always",
					effects = {
						{ kind = "Mod", stat = "damageTaken", value = -0.06 },
						{ kind = "Mod", stat = "damage", value = 0.3, when = { targetHas = { "Flattened" } } },
					},
				},
				{
					on = "Timer",
					seconds = 10,
					label = "Shake It Off",
					effects = { { kind = "Cleanse", to = "Self", count = 1 } },
				},
			},
		},
		color = Color3.fromRGB(235, 130, 40),
		stats = {
			maxHp = 1930,
			attack = 55,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 9,
			critChance = 0.08,
		},
	},
	-- His kit (T2, 2026-12-12): he leads the charge. His shield slams into the enemies at the front,
	-- stunning the front one, and the team speeds up behind him (Haste); his passive throws his shield
	-- through the whole line every 4th attack.
	ShieldHero = {
		name = "Shield Hero",
		ascendedName = "Vanguard Prime",
		rarity = "Epic",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Shield Charge",
			kind = "ShieldCharge",
			shape = "Front",
			power = 2,
			reach = 20,
			seconds = 1,
			hold = "Stun",
			holdTo = "FirstHit",
			statuses = { { effect = "Haste", to = "Team", seconds = 4, strength = 0.25 } },
		},
		ascendedUltimate = {
			name = "Worthy",
			kind = "Worthy",
			shape = "InPlace",
			power = 2.3,
			hold = "Stun",
			holdTo = "FirstHit",
			seconds = 1,
			finisher = { pick = "MostHp", power = 3.5 },
			teamEmpower = { attacks = 2, value = 0.4 },
		},
		passive = {
			name = "Shield Bounce",
			blocks = {
				{ on = "Attack", every = 4, effects = { { kind = "Strike", to = "AllInPlace", power = 0.5 } } },
			},
			ascended = {
				{ on = "Attack", every = 4, effects = { { kind = "Strike", to = "AllInPlace", power = 0.5 } } },
				{
					on = "Timer",
					seconds = 10,
					label = "Lightning Call",
					effects = {
						{ kind = "Strike", to = "MostHp", power = 0.6 },
					},
				},
			},
		},
		color = Color3.fromRGB(40, 90, 200),
		stats = {
			maxHp = 1620,
			attack = 56,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 11,
			critChance = 0.08,
		},
	},
	-- His kit (T3, 2026-12-12): tendrils burst up under every enemy on the screen, holding each for a
	-- moment and Poisoning it; his attacks Poison too, and an enemy he hit falling heals him.
	SymbioteVigilante = {
		name = "Symbiote Vigilante",
		ascendedName = "Voidbound Symbiote",
		rarity = "Legendary",
		role = "Tank",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Tendril Eruption",
			kind = "TendrilEruption",
			shape = "Screen",
			power = 2,
			seconds = 1,
			hold = "Stun",
			statuses = { { effect = "Poison", to = "Hit", seconds = 6, strength = 0.01 } },
		},
		ascendedUltimate = {
			name = "Devour",
			kind = "Devour",
			shape = "InPlace",
			power = 2.3,
			devour = { below = 0.25, bossPower = 4 },
			selfHeal = 0.15,
			statuses = {
				{ effect = "Poison", to = "Hit", strength = 0.015, seconds = 4 },
				{
					effect = "Taunt",
					to = "Self",
					seconds = 4,
				},
			},
		},
		passive = {
			name = "We Are Venom",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Poison", to = "Target", strength = 0.01, seconds = 3 } },
				},
				{ on = "Kill", by = "Hit", effects = { { kind = "Heal", to = "Self", share = 0.08 } } },
			},
			ascended = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Poison", to = "Target", strength = 0.01, seconds = 3 } },
				},
				{ on = "Kill", by = "Hit", effects = { { kind = "Heal", to = "Self", share = 0.08 } } },
				{
					on = "AllyBelow",
					share = 0.3,
					others = true,
					once = "Wave",
					label = "Lethal Protector",
					effects = { { kind = "Status", effect = "Taunt", to = "Self", seconds = 3 } },
				},
			},
		},
		color = Color3.fromRGB(90, 100, 170),
		stats = {
			maxHp = 1610,
			attack = 61,
			attackInterval = 1.15,
			range = 6,
			moveSpeed = 10,
			critChance = 0.08,
		},
	},
	-- A Fighter since 2026-12-12 (owner), a Brawler (more HP, a little less attack). His ultimate is
	-- the team's boss killer: one huge hit on the enemy with the most HP, like the old Iron Hero's
	-- Unibeam.
	ClawMutant = {
		name = "Claw Mutant",
		ascendedName = "Berserker Prime",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = {
			name = "Feral Lunge",
			kind = "FeralLunge",
			shape = "One",
			pick = "MostHp",
			power = 17,
			statuses = {
				{ effect = "Bleed", to = "Hit", strength = 0.16, seconds = 4 },
				{
					effect = "Regen",
					to = "Self",
					seconds = 4,
				},
			},
		},
		ascendedUltimate = {
			kind = "BerserkerFrenzy",
			name = "Berserker Frenzy",
			shape = "Sweep",
			bounce = true,
			hits = 8,
			power = 1.5,
			missingHits = { step = 0.1, max = 5 },
			statuses = { { effect = "Bleed", to = "Hit", strength = 0.08, seconds = 4 } },
			finisher = { pick = "MostHp", power = 5 },
		},
		passive = {
			name = "Berserker",
			blocks = {
				{ on = "Always", effects = { { kind = "Regen", share = 0.015 } } },
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.25 },
						{ kind = "Mod", stat = "attackSpeed", value = 0.1 },
					},
				},
			},
			ascended = {
				{ on = "Always", effects = { { kind = "Regen", share = 0.015 } } },
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.25 },
						{ kind = "Mod", stat = "attackSpeed", value = 0.1 },
					},
				},
				{
					on = "Crit",
					label = "Adamantium Edge",
					effects = {
						{
							kind = "Status",
							effect = "Bleed",
							to = "Target",
							strength = 0.08,
							seconds = 4,
							cue = "Carve",
						},
					},
				},
			},
		},
		color = Color3.fromRGB(245, 190, 30),
		stats = {
			maxHp = 1410,
			attack = 71,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- A Bruiser (less HP, quicker attacks). His kit (T2, 2026-12-12): he grows giant and stomps, a
	-- shockwave hurting and stunning every enemy on the screen; his passive shrinks him when he's hurt
	-- badly, so attacks miss him.
	InsectMan = {
		name = "Insect Man",
		ascendedName = "Microverse Giant",
		rarity = "Epic",
		role = "Tank",
		origin = "Tech",
		attackEffect = "Impact",
		ultimate = {
			name = "Quantum Quake",
			kind = "QuantumQuake",
			shape = "Screen",
			power = 1.5,
			seconds = 1.5,
			hold = "Stun",
		},
		ascendedUltimate = {
			name = "Pym Punch",
			kind = "PymPunch",
			shape = "One",
			pick = "MostHp",
			power = 5,
			splash = 1.2,
			seconds = 1,
			hold = "Stun",
			statuses = { { effect = "ArmorBreak", to = "FirstHit", seconds = 4, strength = 0.2 } },
		},
		passive = {
			name = "Shrink",
			blocks = {
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "dodge", value = 0.2 } },
				},
			},
			ascended = {
				{
					on = "Always",
					when = { selfBelow = 0.5 },
					effects = { { kind = "Mod", stat = "dodge", value = 0.2 } },
				},
				{
					on = "Timer",
					seconds = 12,
					label = "Ant Swarm",
					effects = { { kind = "Status", effect = "ArmorBreak", to = "Target", seconds = 3, strength = 0.1 } },
				},
			},
		},
		color = Color3.fromRGB(200, 40, 50),
		stats = {
			maxHp = 1490,
			attack = 56,
			attackInterval = 1.15,
			range = 6,
			moveSpeed = 12,
			critChance = 0.08,
		},
	},
	-- His kit (T3, 2026-12-12): one huge punch on the enemy with the most HP (Armor break), and he draws
	-- the enemies onto himself (Taunt); the first hit he takes each wave turns him to steel (Guard and
	-- Might).
	SteelMutant = {
		name = "Steel Mutant",
		ascendedName = "Steelborn Behemoth",
		rarity = "Legendary",
		role = "Tank",
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = {
			name = "Titanium Haymaker",
			kind = "TitaniumHaymaker",
			shape = "One",
			pick = "MostHp",
			power = 12,
			statuses = {
				{ effect = "ArmorBreak", to = "Hit", seconds = 5, strength = 0.2 },
				{ effect = "Taunt", to = "Self", seconds = 4 },
			},
		},
		ascendedUltimate = {
			name = "Steelquake",
			kind = "Steelquake",
			shape = "Rings",
			hits = 3,
			power = 1.6,
			ringBreak = { seconds = 5, strength = 0.08 },
			statuses = {
				{ effect = "Taunt", to = "Self", seconds = 4 },
				{
					effect = "Guard",
					to = "Self",
					strength = 0.2,
					seconds = 3,
				},
			},
		},
		passive = {
			name = "Organic Steel",
			blocks = {
				{
					on = "Hit",
					once = "Wave",
					effects = {
						{ kind = "Status", effect = "Guard", to = "Self", strength = 0.4, seconds = 4 },
						{ kind = "Status", effect = "Might", to = "Self", strength = 0.2, seconds = 4 },
					},
				},
			},
			ascended = {
				{
					on = "Hit",
					once = "Wave",
					effects = {
						{ kind = "Status", effect = "Guard", to = "Self", strength = 0.4, seconds = 4 },
						{ kind = "Status", effect = "Might", to = "Self", strength = 0.2, seconds = 4 },
					},
				},
				{
					on = "Hit",
					label = "Steelborn",
					when = { afterFirstHit = 4 },
					effects = {
						{ kind = "Status", effect = "ArmorBreak", to = "Attacker", seconds = 2, strength = 0.1 },
					},
				},
			},
		},
		color = Color3.fromRGB(150, 165, 190),
		stats = {
			maxHp = 1760,
			attack = 61,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 9,
			critChance = 0.08,
		},
	},
	GauntletTitan = {
		name = "Gauntlet Titan",
		rarity = "Divine",
		role = "Tank",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Snap",
			kind = "GemCataclysm",
			shape = "Screen",
			power = 0,
			hpLoss = { normal = 0.5, elite = 0.25, boss = 0.1, worldBoss = 7 },
			statuses = { { effect = "Guard", to = "Team", strength = 0.3, seconds = 5 } },
		},
		passive = {
			name = "Infinity Stones",
			blocks = {
				{
					on = "WaveStart",
					effects = {
						{
							kind = "Stones",
							stones = INFINITY_STONES,
						},
					},
				},
			},
		},
		color = Color3.fromRGB(150, 80, 210),
		stats = {
			maxHp = 2400,
			attack = 83,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 9,
			critChance = 0.08,
		},
	},
	-- His kit (T3, 2026-12-12): the team's wall. He slams the ground, hurting the enemies at the front,
	-- and rock walls rise in front of every hero (the team's Guard) while he Taunts; when he drops below
	-- half HP a fresh layer of armor deploys (a Shield), once a wave.
	GiantBuster = {
		name = "Giant Buster",
		ascendedName = "Titanfall Buster",
		rarity = "Legendary",
		role = "Tank",
		origin = "Tech",
		attackEffect = "Impact",
		ultimate = {
			name = "Buster Barrier",
			kind = "BusterBarrier",
			shape = "Front",
			power = 1.5,
			reach = 20,
			seconds = 5,
			damageTaken = 0.65,
			statuses = { { effect = "Taunt", to = "Self", seconds = 5 } },
		},
		ascendedUltimate = {
			name = "Unibeam Overdrive",
			kind = "UnibeamOverdrive",
			shape = "Passes",
			hits = 3,
			power = 1,
			finisher = { pick = "MostHp", power = 2.5, stun = 1 },
			statuses = {
				{ effect = "Taunt", to = "Self", seconds = 4 },
				{
					effect = "Guard",
					to = "Self",
					seconds = 4,
					strength = 0.3,
				},
			},
		},
		passive = {
			name = "Modular Armor",
			blocks = {
				{
					on = "HpBelow",
					share = 0.5,
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.3, seconds = 10 } },
				},
				{ on = "Always", effects = { { kind = "Mod", stat = "damageTaken", value = -0.05 } } },
			},
			ascended = {
				{
					on = "HpBelow",
					share = 0.5,
					effects = { { kind = "Status", effect = "Shield", to = "Self", strength = 0.3, seconds = 10 } },
				},
				{ on = "Always", effects = { { kind = "Mod", stat = "damageTaken", value = -0.05 } } },
				{ on = "Always", label = "Arc Plating", effects = { { kind = "ShieldReflect", value = 0.4 } } },
			},
		},
		color = Color3.fromRGB(220, 50, 40),
		stats = {
			maxHp = 1930,
			attack = 55,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 8,
			critChance = 0.08,
		},
	},
	-- His kit (T3, 2026-12-12): he leaps and slams the ground, rock spikes rising under every enemy in
	-- place (Slow), and Taunts; his club Slows whatever it hits.
	StoneGiant = {
		name = "Stone Giant",
		ascendedName = "Tectonic Giant",
		rarity = "Legendary",
		role = "Tank",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Seismic Slam",
			kind = "SeismicSlam",
			shape = "InPlace",
			power = 3,
			statuses = {
				{ effect = "Slow", to = "Hit", seconds = 3, strength = 0.3 },
				{ effect = "Taunt", to = "Self", seconds = 4 },
			},
		},
		ascendedUltimate = {
			name = "Tectonic Mace",
			kind = "TectonicMace",
			shape = "InPlace",
			power = 0.6,
			zone = { seconds = 4, slow = 0.2, growth = 0.2 },
			statuses = { { effect = "Taunt", to = "Self", seconds = 5 } },
		},
		passive = {
			name = "Mountain's Weight",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Slow", to = "Target", strength = 0.15, seconds = 2 } },
				},
			},
			ascended = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Slow", to = "Target", strength = 0.15, seconds = 2 } },
				},
				{
					on = "Attack",
					label = "Molten Core",
					when = { targetHas = { "Slow" } },
					effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.05, seconds = 3 } },
				},
			},
		},
		color = Color3.fromRGB(80, 170, 255),
		stats = {
			maxHp = 1610,
			attack = 61,
			attackInterval = 1.15,
			range = 6,
			moveSpeed = 9,
			critChance = 0.08,
		},
	},
	-- The batons strike the line. Only the finishing strike at the back stuns.
	AgentHero = {
		name = "Agent Hero",
		ascendedName = "Crimson Shadow",
		rarity = "Rare",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Widow's Line",
			kind = "ShockChain",
			shape = "InPlace",
			power = 1.5,
			finisher = { pick = "Back", power = 5, stun = 1.5 },
		},
		ascendedUltimate = {
			name = "Red Room Protocol",
			kind = "RedRoomProtocol",
			shape = "InPlace",
			power = 1.2,
			forceEvery = 3,
			statuses = { { effect = "Slow", to = "Hit", seconds = 3, strength = 0.25 } },
		},
		passive = {
			name = "Widow's Bite",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.8 },
						{
							kind = "Mod",
							stat = "damage",
							value = 0.8,
							when = { targetHas = { "Stun", "Freeze", "Slow" } },
						},
					},
				},
			},
			ascended = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.8 },
						{
							kind = "Mod",
							stat = "damage",
							value = 0.8,
							when = { targetHas = { "Stun", "Freeze", "Slow" } },
						},
					},
				},
				{
					on = "HpBelow",
					share = 0.4,
					label = "Vanish",
					effects = {
						{ kind = "Buff", stat = "dodge", value = 1, seconds = 2 },
					},
				},
			},
		},
		color = Color3.fromRGB(40, 170, 255),
		stats = {
			maxHp = 1050,
			attack = 61,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.22,
		},
	},
	-- Her ultimate is a flurry on the enemy at the front: six spear thrusts, moving on to the next
	-- enemy if that one falls.
	Akoya = {
		name = "Akoya",
		ascendedName = "Vibranium Lancer",
		rarity = "Rare",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Spear Storm",
			kind = "SpearStorm",
			shape = "Focus",
			pick = "Front",
			power = 1.6,
			hits = 6,
			statuses = { { effect = "ArmorBreak", to = "Hit", strength = 0.2, seconds = 5 } },
		},
		ascendedUltimate = {
			name = "Vibranium Resonance",
			kind = "VibraniumResonance",
			shape = "Focus",
			pick = "Front",
			hits = 5,
			power = 1.6,
			burstPower = 1.2,
			statuses = { { effect = "ArmorBreak", to = "OpeningHit", seconds = 5, strength = 0.2 } },
		},
		passive = {
			name = "Spear Through",
			blocks = {
				{ on = "Attack", every = 4, effects = { { kind = "Strike", to = "Behind", power = 1 } } },
			},
			ascended = {
				{ on = "Attack", every = 4, effects = { { kind = "Strike", to = "Behind", power = 1 } } },
				{
					on = "AllyBelow",
					others = true,
					share = 0.3,
					label = "Loyal",
					effects = { { kind = "Status", effect = "Might", to = "Self", seconds = 4, strength = 0.2 } },
				},
			},
		},
		color = Color3.fromRGB(240, 190, 60),
		stats = {
			maxHp = 1050,
			attack = 64,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- A Tank since 2026-12-12 (owner), a Bruiser (less HP, quicker attacks). His kit (T1, 2026-12-12):
	-- he bounds from enemy to enemy clawing each, then draws them onto himself (Taunt) and, agile as
	-- ever, dodges some of their attacks; his passive springs him back the first time he's hurt badly.
	Beasto = {
		name = "Beasto",
		ascendedName = "Wildheart Alpha",
		rarity = "Rare",
		role = "Tank",
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = {
			name = "Bounding Fury",
			kind = "BoundingFury",
			shape = "InPlace",
			power = 2.5,
			statuses = { { effect = "Taunt", to = "Self", seconds = 4 } },
			selfBuffs = { { stat = "dodge", value = 0.2, seconds = 4 } },
		},
		-- Ascended (AT1, docs/ASCENSION.md): he crashes into the line, Taunts and dodges, and claws back at
		-- every attack he slips while it lasts.
		ascendedUltimate = {
			name = "Alpha Instinct",
			kind = "AlphaInstinct",
			shape = "InPlace",
			power = 2,
			statuses = { { effect = "Taunt", to = "Self", seconds = 5 } },
			selfBuffs = { { stat = "dodge", value = 0.2, seconds = 5 } },
			blocks = {
				{
					on = "Dodge",
					when = { afterUltimate = 5 },
					loud = false,
					effects = { { kind = "Strike", to = "Attacker", power = 1.2 } },
				},
			},
		},
		passive = {
			name = "Bounce Back",
			blocks = {
				{
					on = "HpBelow",
					share = 0.5,
					effects = {
						{ kind = "Heal", to = "Self", share = 0.15 },
						{ kind = "Buff", stat = "dodge", value = 0.25, seconds = 3 },
					},
				},
			},
			-- Ascended: the base passive and one line (docs/ASCENSION.md, A2).
			ascended = {
				{
					on = "HpBelow",
					share = 0.5,
					effects = {
						{ kind = "Heal", to = "Self", share = 0.15 },
						{ kind = "Buff", stat = "dodge", value = 0.25, seconds = 3 },
					},
				},
				{
					on = "Dodge",
					label = "Wildheart",
					loud = false,
					effects = { { kind = "Stack", stat = "damage", value = 0.03, max = 0.15, scope = "Wave" } },
				},
			},
		},
		color = Color3.fromRGB(40, 90, 230),
		stats = {
			maxHp = 1380,
			attack = 52,
			attackInterval = 1.15,
			range = 6,
			moveSpeed = 12,
			critChance = 0.08,
		},
	},
	-- His ultimate is one huge punch on the enemy at the front, and its shockwave hurts every enemy
	-- behind it for less.
	ColdSoldier = {
		name = "Cold Soldier",
		ascendedName = "Cryo Revenant",
		rarity = "Epic",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Iron Arm Shockwave",
			kind = "ArmShockwave",
			shape = "One",
			pick = "Front",
			power = 5,
			splash = 1.5,
			statuses = {
				{ effect = "Freeze", to = "FirstHit", seconds = 1.5 },
				{ effect = "Slow", to = "OtherHits", strength = 0.25, seconds = 3 },
			},
		},
		ascendedUltimate = {
			name = "Winter Protocol",
			kind = "WinterProtocol",
			shape = "One",
			pick = "Front",
			power = 4,
			splash = 1,
			forceEvery = 5,
			statuses = {
				{ effect = "Freeze", to = "FirstHit", seconds = 1.5 },
				{ effect = "Slow", to = "OtherHits", strength = 0.25, seconds = 3 },
			},
		},
		passive = {
			name = "Bionic Arm",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Mod", stat = "damage", value = 1 },
						{ kind = "Crit", when = { targetHas = { "Slow", "Freeze" } } },
					},
				},
			},
			ascended = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Mod", stat = "damage", value = 1 },
						{ kind = "Crit", when = { targetHas = { "Slow", "Freeze" } } },
					},
				},
				{ on = "Always", label = "Cryo", effects = { { kind = "Immune", list = { "Freeze", "Slow" } } } },
			},
		},
		color = Color3.fromRGB(170, 190, 210),
		stats = {
			maxHp = 1130,
			attack = 69,
			attackInterval = 1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	-- His ultimate throws his baton, which bounces back and forth along the enemies' line.
	DareDemon = {
		name = "Dare Demon",
		ascendedName = "Crimson Vigil",
		rarity = "Rare",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Billy Club Ricochet",
			kind = "Ricochet",
			shape = "Sweep",
			power = 1.3,
			hits = 6,
			bounce = true,
			statuses = { { effect = "Blind", to = "Hit", strength = 0.25, seconds = 3 } },
		},
		ascendedUltimate = {
			name = "Lights Out",
			kind = "LightsOut",
			shape = "Sweep",
			hits = 6,
			power = 1.2,
			bounce = true,
			statuses = { { effect = "Blind", to = "Screen", before = true, seconds = 3, strength = 0.3 } },
		},
		passive = {
			name = "Radar Sense",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Immune", list = { "Blind" } },
						{ kind = "Mod", stat = "damage", value = 0.4, when = { targetHas = { "Blind" } } },
					},
				},
			},
			ascended = {
				{
					on = "Always",
					effects = {
						{ kind = "Immune", list = { "Blind" } },
						{ kind = "Mod", stat = "damage", value = 0.4, when = { targetHas = { "Blind" } } },
					},
				},
				{
					on = "Always",
					label = "Without Fear",
					effects = { { kind = "Immune", list = { "Weaken", "Despair" } } },
				},
			},
		},
		color = Color3.fromRGB(200, 20, 40),
		stats = {
			maxHp = 1050,
			attack = 61,
			attackInterval = 1,
			range = 6,
			moveSpeed = 13,
			critChance = 0.22,
		},
	},
	-- His ultimate throws eight blades at random enemies.
	DeathMonger = {
		name = "Death Monger",
		ascendedName = "Grim Harvester",
		rarity = "Epic",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Blade Volley",
			kind = "DaggerVolley",
			shape = "Random",
			power = 2,
			hits = 8,
			statuses = { { effect = "Bleed", to = "Hit", strength = 0.08, seconds = 4 } },
		},
		ascendedUltimate = {
			name = "Harvest Moon",
			kind = "HarvestMoon",
			shape = "Random",
			hits = 4,
			power = 1.5,
			burstPower = 2,
			burstDoubleOn = "Bleed",
			statuses = { { effect = "Bleed", to = "OpeningHit", strength = 0.08, seconds = 4 } },
		},
		passive = {
			name = "Bloodletter",
			blocks = {
				{
					on = "Crit",
					effects = { { kind = "Status", effect = "Bleed", to = "Target", strength = 0.08, seconds = 4 } },
				},
				{
					on = "Always",
					when = { targetHas = { "Bleed" } },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
			},
			ascended = {
				{
					on = "Crit",
					effects = { { kind = "Status", effect = "Bleed", to = "Target", strength = 0.08, seconds = 4 } },
				},
				{
					on = "Always",
					when = { targetHas = { "Bleed" } },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
				{
					on = "Kill",
					label = "Kill Scars",
					effects = { { kind = "Stack", stat = "damage", value = 0.01, max = 0.05, scope = "Battle" } },
				},
			},
		},
		color = Color3.fromRGB(240, 180, 40),
		stats = {
			maxHp = 1130,
			attack = 66,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.22,
		},
	},
	-- He spins through the line, then heals and gains Undying.
	Deathpool = {
		name = "Deathpool",
		ascendedName = "Mayhem Maximus",
		rarity = "Epic",
		role = "Fighter",
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = {
			name = "Katana Cyclone",
			kind = "KatanaCyclone",
			shape = "InPlace",
			power = 3,
			selfHeal = 0.3,
			statuses = { { effect = "Undying", to = "Self", seconds = 3 } },
		},
		ascendedUltimate = {
			name = "Katana Cyclone: Maximum Mayhem",
			kind = "MaximumMayhem",
			shape = "Random",
			hits = 6,
			power = 1.2,
			burstPower = 1.5,
			selfHeal = 0.25,
			statuses = { { effect = "Undying", to = "Self", seconds = 3 } },
		},
		passive = {
			name = "Healing Factor",
			blocks = {
				{ on = "Always", effects = { { kind = "Stat", stat = "critDamage", value = 0.15 } } },
				{ on = "Crit", effects = { { kind = "Heal", to = "Self", share = 0.04 } } },
				{ on = "Fall", uses = 2, effects = { { kind = "Revive", seconds = 5, share = 0.2 } } },
			},
			ascended = {
				{ on = "Always", effects = { { kind = "Stat", stat = "critDamage", value = 0.15 } } },
				{ on = "Crit", effects = { { kind = "Heal", to = "Self", share = 0.04 } } },
				{ on = "Fall", uses = 2, effects = { { kind = "Revive", seconds = 5, share = 0.2 } } },
				{
					on = "Revived",
					label = "Back for More",
					effects = { { kind = "Status", effect = "Might", to = "Self", strength = 0.25, seconds = 6 } },
				},
			},
		},
		color = Color3.fromRGB(210, 30, 40),
		stats = {
			maxHp = 1300,
			attack = 66,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- An Assassin (less HP, more attack and crits). His ultimate finishes enemies off: four swords, each on the enemy
	-- with the least HP left.
	GodKiller = {
		name = "God Killer",
		rarity = "Secret",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Necrosword Reaping",
			kind = "Reaping",
			shape = "Weakest",
			power = 4,
			hits = 4,
			statuses = { { effect = "Moonless", to = "Hit" } },
		},
		passive = {
			name = "Butcher of Gods",
			blocks = {
				{ on = "Always", effects = { { kind = "Stat", stat = "critChance", value = 0.05 } } },
				{
					on = "Always",
					when = { targetTough = true },
					effects = { { kind = "Mod", stat = "damage", value = 0.4 } },
				},
				{ on = "Kill", by = "Hit", effects = { { kind = "Strike", to = "LeastHp", power = 1 } } },
			},
		},
		color = Color3.fromRGB(130, 90, 180),
		stats = {
			maxHp = 1340,
			attack = 102,
			attackInterval = 1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.2,
		},
	},
	-- A Tank since 2026-12-12 (owner), a Bruiser. His kit (T1, 2026-12-12): a spin with both knives
	-- through every enemy that makes them Bleed, then he holds their attention (Taunt) and sends back
	-- some of what they deal him (Reflect); his passive hits back whoever hits him.
	InvisibleWarrior = {
		name = "Invisible Warrior",
		ascendedName = "Null Specter",
		rarity = "Rare",
		role = "Tank",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Destroyer's Spin",
			kind = "DestroyersSpin",
			shape = "InPlace",
			power = 2.5,
			statuses = {
				{ effect = "Bleed", to = "Hit", seconds = 4, strength = 0.08 },
				{ effect = "Taunt", to = "Self", seconds = 5 },
				{ effect = "Reflect", to = "Self", seconds = 5, strength = 0.3 },
			},
		},
		-- Ascended (AT1): both knives through the line and back, then he Taunts and throws a knife back at
		-- every hit he takes while he does (Grudge with no limit).
		ascendedUltimate = {
			name = "Null Vendetta",
			kind = "NullVendetta",
			shape = "Passes",
			hits = 2,
			power = 1.2,
			statuses = {
				{ effect = "Bleed", to = "Hit", seconds = 4, strength = 0.08 },
				{ effect = "Taunt", to = "Self", seconds = 5 },
			},
			blocks = {
				{
					on = "Hit",
					when = { afterUltimate = 5, selfHas = { "Taunt" } },
					loud = false,
					effects = { { kind = "Strike", to = "Attacker", power = 0.5 } },
				},
			},
		},
		passive = {
			name = "Grudge",
			blocks = {
				{ on = "Hit", cooldown = 1, effects = { { kind = "Strike", to = "Attacker", power = 0.3 } } },
			},
			-- Ascended: the base passive and one line (docs/ASCENSION.md, A2).
			ascended = {
				{ on = "Hit", cooldown = 1, effects = { { kind = "Strike", to = "Attacker", power = 0.3 } } },
				{ on = "Hit", once = "Wave", label = "Null", effects = { { kind = "Halve", share = 0 } } },
			},
		},
		color = Color3.fromRGB(220, 60, 40),
		stats = {
			maxHp = 1380,
			attack = 52,
			attackInterval = 1.15,
			range = 6,
			moveSpeed = 11,
			critChance = 0.08,
		},
	},
	-- A Tank since 2026-12-12 (owner). His kit (T1, 2026-12-12): he leaps and slams his club into the
	-- enemies at the front, which then hit softer (Weaken), and draws them onto himself (Taunt); his
	-- passive sometimes grabs an enemy that hits him and holds it (a Stun).
	Mpaku = {
		name = "Mpaku",
		ascendedName = "Apex Warchief",
		rarity = "Rare",
		role = "Tank",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Great Ape Slam",
			kind = "GreatApeSlam",
			shape = "Front",
			power = 2,
			reach = 20,
			statuses = {
				{ effect = "Weaken", to = "Hit", seconds = 4, strength = 0.2 },
				{ effect = "Taunt", to = "Self", seconds = 3 },
			},
		},
		-- Ascended (AT1): the club slam on the front enemies, then the great ape spirit's roar cows every
		-- enemy in place (Weaken, and Seal: their specials stop).
		ascendedUltimate = {
			name = "Roar of the Jabari",
			kind = "RoarOfTheJabari",
			shape = "Front",
			power = 2,
			reach = 20,
			statuses = {
				{ effect = "Weaken", to = "InPlace", seconds = 4, strength = 0.2 },
				{ effect = "Seal", to = "InPlace", seconds = 3 },
				{ effect = "Taunt", to = "Self", seconds = 3 },
			},
		},
		passive = {
			name = "Gorilla Grip",
			blocks = {
				{
					on = "Hit",
					when = { chance = 0.15 },
					effects = { { kind = "Status", effect = "Stun", to = "Attacker", seconds = 1 } },
				},
			},
			-- Ascended: the base passive and one line (docs/ASCENSION.md, A2).
			ascended = {
				{
					on = "Hit",
					when = { chance = 0.15 },
					effects = { { kind = "Status", effect = "Stun", to = "Attacker", seconds = 1 } },
				},
				{
					on = "Timer",
					seconds = 10,
					label = "Chest Beat",
					effects = { { kind = "Status", effect = "Taunt", to = "Self", seconds = 2 } },
				},
			},
		},
		color = Color3.fromRGB(150, 190, 230),
		stats = {
			maxHp = 1500,
			attack = 52,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 10,
			critChance = 0.08,
		},
	},
	-- His ultimate claws every enemy, one after another, and gives every other hero some energy, so
	-- their ultimates come sooner.
	PantherHero = {
		name = "Panther Hero",
		ascendedName = "Vibranium Monarch",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Kinetic Burst",
			kind = "KineticBurst",
			shape = "InPlace",
			power = 3,
			energy = 22,
			statuses = { { effect = "Reflect", to = "Self", strength = 0.3, seconds = 5 } },
		},
		ascendedUltimate = {
			kind = "VibraniumAbsorption",
			name = "Vibranium Absorption",
			shape = "None",
			power = 0,
			delayedBlast = { seconds = 3, power = 2, kinetic = { bonus = 0.4, energy = 12 } },
			statuses = { { to = "Self", effect = "Taunt", seconds = 3 } },
		},
		passive = {
			name = "Kinetic Release",
			blocks = {
				{
					on = "Hit",
					every = 12,
					effects = {
						{
							kind = "Charge",
							effects = {
								{ kind = "Strike", to = "AllInPlace", power = 1 },
								{ kind = "Energy", to = "Team", amount = 5 },
							},
						},
					},
				},
			},
			ascended = {
				{
					on = "Hit",
					label = "King's Rally",
					every = 12,
					effects = {
						{
							kind = "Charge",
							effects = {
								{ kind = "Strike", to = "AllInPlace", power = 1 },
								{ kind = "Energy", to = "Team", amount = 5 },
								{
									kind = "Status",
									effect = "Might",
									to = "Team",
									seconds = 3,
									strength = 0.05,
									cue = "Rally",
								},
							},
						},
					},
				},
			},
		},
		color = Color3.fromRGB(150, 70, 255),
		stats = {
			maxHp = 1230,
			attack = 71,
			attackInterval = 1,
			range = 6,
			moveSpeed = 13,
			critChance = 0.22,
		},
	},
	-- His ultimate fires ten rings, one at each enemy in turn from the front.
	RingHero = {
		name = "Ring Hero",
		ascendedName = "Ten-Ring Emperor",
		rarity = "Mythic",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Ten Rings",
			kind = "TenRings",
			shape = "Sweep",
			power = 1.3,
			hits = 10,
			statuses = { { effect = "Slow", to = "Hit", strength = 0.4, seconds = 4 } },
		},
		ascendedUltimate = {
			kind = "RingDominion",
			name = "Ten-Ring Dominion",
			shape = "Screen",
			power = 1.65,
			hits = 3,
			statuses = {
				{ effect = "Guard", to = "Team", strength = 0.2, seconds = 4, before = true },
				{ effect = "Slow", to = "Hit", strength = 0.3, seconds = 3 },
			},
		},
		passive = {
			name = "The Ten Rings",
			blocks = {
				{ on = "Attack", every = 10, effects = { { kind = "Strike", to = "AllInPlace", power = 1 } } },
				{ on = "Always", effects = { { kind = "Stat", stat = "dodge", value = 0.04 } } },
			},
			ascended = {
				{ on = "Attack", every = 10, effects = { { kind = "Strike", to = "AllInPlace", power = 1 } } },
				{ on = "Always", effects = { { kind = "Stat", stat = "dodge", value = 0.04 } } },
				{
					on = "AnyKill",
					when = { fallenHad = "Slow", ownStatus = true },
					label = "Returning Ring",
					effects = { { kind = "Energy", amount = 5, cue = "Ring" } },
				},
			},
		},
		color = Color3.fromRGB(255, 150, 30),
		stats = {
			maxHp = 1390,
			attack = 80,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.22,
		},
	},
	-- The fastest hero: weak hits, but many of them. His ultimate runs through the whole line three
	-- times, hitting every enemy each time.
	SpeedySilver = {
		name = "Speedy Silver",
		ascendedName = "Hypersonic Blur",
		rarity = "Epic",
		role = "Fighter",
		origin = "Science",
		attackEffect = "Impact",
		speedster = true,
		ultimate = {
			name = "Mach Blitz",
			kind = "MachBlitz",
			shape = "Passes",
			power = 1.3,
			hits = 3,
			statuses = { { effect = "Haste", to = "Self", strength = 0.3, seconds = 4 } },
		},
		ascendedUltimate = {
			name = "Frozen Moment",
			kind = "FrozenMoment",
			shape = "Sweep",
			hits = 8,
			power = 1,
			statuses = {
				{ effect = "Stun", to = "Screen", before = true, seconds = 1 },
				{ effect = "Haste", to = "Self", strength = 0.3, seconds = 3 },
			},
		},
		passive = {
			name = "First to Move",
			blocks = {
				{
					on = "Always",
					when = { waveTime = 5 },
					effects = { { kind = "Mod", stat = "attackSpeed", value = 0.4 } },
				},
			},
			ascended = {
				{
					on = "Always",
					when = { waveTime = 5 },
					effects = { { kind = "Mod", stat = "attackSpeed", value = 0.4 } },
				},
				{ on = "Timer", seconds = 10, label = "Afterimage", effects = { { kind = "Afterimage" } } },
			},
		},
		color = Color3.fromRGB(60, 170, 255),
		stats = {
			maxHp = 1080,
			attack = 51,
			attackInterval = 0.72,
			range = 6,
			moveSpeed = 16,
			critChance = 0.15,
		},
	},
	-- His ultimate webs every enemy: a little damage, and they're stuck for longer than any other
	-- stun.
	SpiderHero = {
		name = "Spider Hero",
		ascendedName = "Multiverse Webslinger",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Web Barrage",
			kind = "WebBarrage",
			shape = "InPlace",
			power = 2.25,
			seconds = 2,
			hold = "Stun",
		},
		ascendedUltimate = {
			kind = "Shatterweb",
			name = "Shatterweb",
			shape = "InPlace",
			power = 1,
			hold = "Stun",
			seconds = 1,
			delayedBlast = { seconds = 1, power = 3.2, shatter = { seconds = 4, strength = 0.1 } },
		},
		passive = {
			name = "Spider-Sense",
			blocks = {
				{ on = "Always", effects = { { kind = "Stat", stat = "dodge", value = 0.07 } } },
				{
					on = "Dodge",
					effects = {
						{
							kind = "Charge",
							effects = {
								{ kind = "Status", effect = "Slow", to = "Target", strength = 0.2, seconds = 2 },
							},
						},
					},
				},
			},
			ascended = {
				{ on = "Always", effects = { { kind = "Stat", stat = "dodge", value = 0.07 } } },
				{
					on = "Dodge",
					effects = {
						{
							kind = "Charge",
							effects = {
								{ kind = "Status", effect = "Slow", to = "Target", strength = 0.2, seconds = 2 },
							},
						},
					},
				},
				{
					on = "Dodge",
					label = "Cosmic Sense",
					effects = { { kind = "Strike", to = "Attacker", power = 1, cue = "Shard" } },
				},
			},
		},
		color = Color3.fromRGB(230, 40, 50),
		stats = {
			maxHp = 1230,
			attack = 71,
			attackInterval = 1,
			range = 6,
			moveSpeed = 13,
			critChance = 0.22,
		},
	},
	-- The Fighter who shoots: photon blasts from her place. Her ultimate is a beam through every enemy
	-- in the line.
	StarHero = {
		name = "Star Hero",
		ascendedName = "Photon Captain",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Binary Beam",
			kind = "BinaryBeam",
			shape = "InPlace",
			power = 4.5,
			statuses = {
				{ effect = "Burn", to = "Hit", strength = 0.1, seconds = 5 },
				{ effect = "Haste", to = "Self", strength = 0.3, seconds = 4 },
			},
		},
		ascendedUltimate = {
			kind = "PhotonCaptain",
			name = "Binary Beam: Photon Captain",
			shape = "InPlace",
			power = 2.4,
			returnPower = 2.4,
			statuses = {
				{ effect = "Burn", to = "Hit", strength = 0.1, seconds = 5 },
				{ effect = "Haste", to = "Self", strength = 0.3, seconds = 4 },
			},
		},
		passive = {
			name = "Binary Afterglow",
			blocks = {
				{
					on = "Attack",
					when = { afterUltimate = 5 },
					effects = { { kind = "Strike", to = "OthersInPlace", power = 0.4 } },
				},
			},
			ascended = {
				{
					on = "Attack",
					when = { afterUltimate = 5 },
					effects = { { kind = "Strike", to = "OthersInPlace", power = 0.4 } },
				},
				{
					on = "Hit",
					when = { specialHit = true },
					label = "Photon Absorption",
					effects = { { kind = "Halve", share = 0.7, cue = "Photon" }, { kind = "Energy", amount = 10 } },
				},
			},
		},
		color = Color3.fromRGB(255, 200, 40),
		stats = {
			maxHp = 1110,
			attack = 75,
			attackInterval = 1,
			range = 30,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- His storm strikes every enemy on the screen, even ones still walking in.
	ThunderHero = {
		name = "Thunder Hero",
		ascendedName = "Ragnarok Thunderlord",
		rarity = "Mythic",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Thunder Storm",
			kind = "ThunderStorm",
			shape = "Screen",
			byPosition = true,
			power = 5,
			hold = "Stun",
			seconds = 0.5,
			statuses = { { effect = "Might", to = "Self", strength = 0.25, seconds = 5 } },
		},
		ascendedUltimate = {
			kind = "Ragnarok",
			name = "Thunder Storm: Ragnarok",
			shape = "Screen",
			hits = 2,
			power = 2.2,
			hold = "Stun",
			lastHold = true,
			seconds = 0.5,
			followUp = { hits = 3, power = 1.5, pick = "MostHp", distinct = true },
			statuses = { { effect = "Might", to = "Self", strength = 0.25, seconds = 5 } },
		},
		passive = {
			name = "Mjolnir",
			blocks = {
				{
					on = "Attack",
					every = 5,
					effects = {
						{ kind = "Strike", to = "AllInPlace", power = 0.6 },
						{ kind = "Strike", to = "Target", power = 0.6 },
					},
				},
				{ on = "Always", effects = { { kind = "Immune", list = { "Stun" } } } },
			},
			ascended = {
				{
					on = "Attack",
					label = "Bifrost Mark",
					every = 5,
					effects = {
						{ kind = "Strike", to = "AllInPlace", power = 0.6 },
						{ kind = "Strike", to = "Target", power = 0.6 },
						{ kind = "Mark", value = 0.5 },
					},
				},
				{ on = "Always", effects = { { kind = "Immune", list = { "Stun" } } } },
			},
		},
		color = Color3.fromRGB(70, 150, 255),
		stats = {
			maxHp = 1590,
			attack = 80,
			attackInterval = 1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	-- A Tank since 2026-12-12 (owner), a Wall (more HP, less attack). His kit (T1, 2026-12-12): roots
	-- burst up under the enemies at the front and hold them a moment, and bark covers him (a Shield);
	-- his passive wraps a hero who's hurt badly in bark.
	Trunk = {
		name = "Trunk",
		ascendedName = "Worldroot Guardian",
		rarity = "Rare",
		role = "Tank",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Root Snare",
			kind = "RootSnare",
			shape = "Front",
			power = 1.5,
			reach = 20,
			seconds = 1,
			hold = "Stun",
			statuses = { { effect = "Shield", to = "Self", strength = 0.15 } },
		},
		-- Ascended (AT1): the bark covers the whole team; roots cage the front enemy and thorns rake the
		-- line.
		ascendedUltimate = {
			name = "Worldroot Cocoon",
			kind = "WorldrootCocoon",
			shape = "InPlace",
			power = 1.2,
			seconds = 1.5,
			hold = "Stun",
			holdTo = "FirstHit",
			statuses = { { effect = "Shield", to = "Team", strength = 0.12 } },
		},
		passive = {
			name = "Bark Shield",
			blocks = {
				{
					on = "AllyBelow",
					others = true,
					share = 0.3,
					effects = {
						{ kind = "Status", effect = "Shield", to = "Ally", strength = 0.15, seconds = 10 },
					},
				},
			},
			-- Ascended: the base passive and one line (docs/ASCENSION.md, A2).
			ascended = {
				{
					on = "AllyBelow",
					others = true,
					share = 0.3,
					effects = {
						{ kind = "Status", effect = "Shield", to = "Ally", strength = 0.15, seconds = 10 },
					},
				},
				{
					on = "Fall",
					label = "Sapling",
					effects = { { kind = "Status", effect = "Regen", to = "Team", seconds = 5, strength = 0.03 } },
				},
			},
		},
		color = Color3.fromRGB(130, 160, 60),
		stats = {
			maxHp = 1650,
			attack = 47,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 10,
			critChance = 0.08,
		},
	},
	-- The Supports (src/assets/Support/).
	-- Conjures illusions of the team that enemy attacks hit instead.
	DeceptiveGod = {
		name = "Deceptive God",
		ascendedName = "Mirage Allfather",
		rarity = "Legendary",
		role = "Support",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Trickster's Mirage",
			kind = "Mirage",
			shape = "None",
			power = 0,
			seconds = 5,
			decoys = true,
			statuses = { { effect = "Blind", to = "Screen", strength = 0.5, seconds = 5 } },
		},
		ascendedUltimate = {
			kind = "Yggdrasil",
			name = "Yggdrasil",
			shape = "None",
			power = 0,
			statuses = {
				{ to = "Team", effect = "Might", strength = 0.2, seconds = 5 },
				{ to = "Team", effect = "Regen", strength = 0.02, seconds = 5 },
				{ to = "Screen", effect = "Slow", strength = 0.25, seconds = 4 },
			},
		},
		passive = {
			name = "Mischief",
			blocks = {
				{
					on = "Timer",
					seconds = 5,
					effects = {
						{ kind = "Status", effect = "Blind", to = "RandomEnemy", strength = 0.3, seconds = 3 },
					},
				},
			},
			ascended = {
				{
					on = "Timer",
					seconds = 5,
					effects = {
						{ kind = "Status", effect = "Blind", to = "RandomEnemy", strength = 0.3, seconds = 3 },
					},
				},
				{
					on = "Timer",
					seconds = 6,
					label = "Mirage Guard",
					effects = { { kind = "MirageGuard", to = "LeastHpHero" } },
				},
			},
		},
		color = Color3.fromRGB(60, 170, 60),
		stats = {
			maxHp = 1110,
			attack = 63,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	-- The team healer.
	EmpathyAlien = {
		name = "Empathy Alien",
		ascendedName = "Eden Empath",
		rarity = "Epic",
		role = "Support",
		origin = "Skill",
		attackEffect = "Projectile",
		ultimate = {
			name = "Empathic Bloom",
			kind = "EmpathicBloom",
			shape = "None",
			power = 0,
			heal = 0.18,
			statuses = { { effect = "Regen", to = "Team" } },
		},
		ascendedUltimate = {
			kind = "EdenLullaby",
			name = "Eden Lullaby",
			shape = "InPlace",
			power = 0,
			hold = "Stun",
			seconds = 1.5,
			heal = 0.1,
			statuses = { { to = "Team", effect = "Regen", strength = 0.02, seconds = 3 } },
		},
		passive = {
			name = "Soothe",
			blocks = {
				{
					on = "AllyBelow",
					share = 0.4,
					cooldown = 10,
					effects = {
						{ kind = "Status", effect = "Regen", to = "Ally", strength = 0.03, seconds = 3 },
					},
				},
				{
					on = "Timer",
					seconds = 10,
					effects = { { kind = "Status", effect = "Stun", to = "MostHp", seconds = 1 } },
				},
			},
			ascended = {
				{
					on = "AllyBelow",
					share = 0.4,
					cooldown = 10,
					effects = {
						{ kind = "Status", effect = "Regen", to = "Ally", strength = 0.03, seconds = 3 },
					},
				},
				{
					on = "Timer",
					label = "Gentle Waking",
					seconds = 10,
					effects = {
						{
							kind = "Status",
							effect = "Stun",
							wake = { seconds = 3, strength = 0.1 },
							cue = "Soothe",
							to = "MostHp",
							seconds = 1,
						},
					},
				},
			},
		},
		color = Color3.fromRGB(90, 200, 90),
		stats = {
			maxHp = 1030,
			attack = 58,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	-- Puts a force field around every hero and Blinds enemies on screen.
	InvisibleHero = {
		name = "Invisible Hero",
		rarity = "Secret",
		role = "Support",
		origin = "Science",
		attackEffect = "Projectile",
		ultimate = {
			name = "Force Fields",
			kind = "ForceBubbles",
			shape = "None",
			power = 0,
			seconds = 6,
			absorb = 0.3,
			statuses = { { effect = "Blind", to = "Screen", seconds = 4, strength = 0.25 } },
		},
		passive = {
			name = "Unseen",
			blocks = {
				{
					on = "WaveStart",
					effects = { { kind = "Status", effect = "Shield", to = "Team", strength = 0.14, seconds = 30 } },
				},
				{ on = "Always", effects = { { kind = "ShieldPower", value = 0.1 }, { kind = "Untargetable" } } },
			},
		},
		color = Color3.fromRGB(90, 170, 255),
		stats = {
			maxHp = 1380,
			attack = 78,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	-- His orders speed up the team's attacks and charge up their ultimates.
	NicholasFurios = {
		name = "Nicholas Furios",
		ascendedName = "Shadow Director",
		rarity = "Rare",
		role = "Support",
		origin = "Skill",
		attackEffect = "Projectile",
		ultimate = {
			name = "Field Orders",
			kind = "FieldOrders",
			shape = "None",
			power = 0,
			seconds = 4,
			attackSpeed = 1.3,
			energy = 16,
		},
		ascendedUltimate = {
			kind = "DirectorsStrike",
			name = "Director's Strike",
			shape = "Focus",
			pick = "MostHp",
			power = 1.5,
			hits = 3,
			lockTarget = true,
			markArmor = { seconds = 5, strength = 0.25 },
			energy = 18,
		},
		passive = {
			name = "Marked Target",
			blocks = {
				{
					on = "Attack",
					effects = {
						{ kind = "Status", effect = "ArmorBreak", to = "Target", strength = 0.08, seconds = 3 },
					},
				},
				{ on = "BattleStart", effects = { { kind = "Energy", to = "Team", amount = 10 } } },
			},
			ascended = {
				{
					on = "Attack",
					effects = {
						{ kind = "Status", effect = "ArmorBreak", to = "Target", strength = 0.08, seconds = 3 },
					},
				},
				{ on = "BattleStart", effects = { { kind = "Energy", to = "Team", amount = 10 } } },
				{
					on = "Timer",
					seconds = 15,
					label = "Eyes Everywhere",
					effects = {
						{
							kind = "Status",
							to = "MostHp",
							effect = "ArmorBreak",
							strength = 0.08,
							seconds = 3,
							cue = "DroneMark",
						},
					},
				},
			},
		},
		color = Color3.fromRGB(200, 40, 40),
		stats = {
			maxHp = 950,
			attack = 54,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	-- Makes the whole team stronger and tougher for a while.
	Oracle = {
		name = "Oracle",
		rarity = "Secret",
		role = "Support",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Radiant Aegis",
			kind = "RadiantAegis",
			shape = "None",
			power = 0,
			seconds = 6,
			damageDealt = 1.4,
			damageTaken = 0.7,
		},
		passive = {
			name = "Foresight",
			blocks = {
				{
					on = "AnyUltimate",
					effects = { { kind = "Status", effect = "Might", to = "Caster", strength = 0.1, seconds = 4 } },
				},
				{ on = "Always", effects = { { kind = "Aura", stat = "special", value = 0.06 } } },
			},
		},
		color = Color3.fromRGB(255, 200, 40),
		stats = {
			maxHp = 1380,
			attack = 78,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 10,
			critChance = 0.1,
		},
	},
	-- Boosts the whole team's damage for a while.
	Shukri = {
		name = "Shukri",
		ascendedName = "Circuit Sovereign",
		rarity = "Epic",
		role = "Support",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Pulse Overdrive",
			kind = "PulseOverdrive",
			shape = "None",
			power = 0,
			seconds = 5,
			damageDealt = 1.25,
			statuses = { { effect = "Shield", to = "Team", strength = 0.10, seconds = 10 } },
		},
		ascendedUltimate = {
			kind = "SpiritOfBast",
			name = "Spirit of Bast",
			shape = "InPlace",
			power = 1.5,
			energy = 17,
			statuses = { { to = "Team", effect = "Might", strength = 0.2, seconds = 5 } },
		},
		passive = {
			name = "Kimoyo Tech",
			blocks = {
				{
					on = "Timer",
					seconds = 8,
					effects = {
						{ kind = "Status", effect = "Shield", to = "LeastHpHero", strength = 0.1, seconds = 10 },
					},
				},
				{ on = "Always", effects = { { kind = "Aura", stat = "special", value = 0.05 } } },
			},
			ascended = {
				{
					on = "Timer",
					seconds = 8,
					effects = {
						{ kind = "Status", effect = "Shield", to = "LeastHpHero", strength = 0.1, seconds = 10 },
					},
				},
				{ on = "Always", effects = { { kind = "Aura", stat = "special", value = 0.05 } } },
				{
					on = "WouldFall",
					once = "Battle",
					anyHero = true,
					label = "Bast's Blessing",
					effects = { { kind = "Restore", share = 0.2, cue = "Blessing" } },
				},
			},
		},
		color = Color3.fromRGB(160, 80, 240),
		stats = {
			maxHp = 1030,
			attack = 58,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 12,
			critChance = 0.1,
		},
	},
	-- Heals the team and brings fallen heroes back.
	SorcererHero = {
		name = "Sorcerer Hero",
		ascendedName = "Archmage of Aeons",
		rarity = "Mythic",
		role = "Support",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = { name = "Time Loop", kind = "TimeLoop", shape = "None", power = 0, rewind = 5, energy = 15 },
		ascendedUltimate = {
			kind = "DreadPact",
			name = "Dread Pact",
			shape = "Screen",
			power = 0,
			hold = "Stun",
			holdTo = "FirstHit",
			seconds = 1.5,
			statuses = {
				{ to = "Hit", effect = "Weaken", strength = 0.25, seconds = 5 },
				{ to = "Team", effect = "Might", strength = 0.35, seconds = 5 },
			},
			teamSteal = { seconds = 5, value = 0.15 },
			energy = 12,
			hpCost = 0.15,
		},
		passive = {
			name = "Eye of Agamotto",
			blocks = {
				{ on = "WouldFall", anyHero = true, once = "Wave", effects = { { kind = "Undying", seconds = 2 } } },
				{ on = "Always", effects = { { kind = "Aura", stat = "damageTaken", value = -0.03 } } },
			},
			ascended = {
				{ on = "WouldFall", anyHero = true, once = "Wave", effects = { { kind = "Undying", seconds = 2 } } },
				{ on = "Always", effects = { { kind = "Aura", stat = "damageTaken", value = -0.03 } } },
				{
					on = "WaveStart",
					loud = false,
					label = "Mirror Sigil",
					effects = { { kind = "MirrorSigil", value = 0.5 } },
				},
			},
		},
		color = Color3.fromRGB(255, 160, 40),
		stats = {
			maxHp = 1250,
			attack = 71,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	-- The only melee Support: he punches with a stretched arm, and his ultimate shields the team.
	StretchyHero = {
		name = "Stretchy Hero",
		ascendedName = "Boundless Genius",
		rarity = "Legendary",
		role = "Support",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Elastic Wall",
			kind = "ElasticWall",
			shape = "None",
			power = 0,
			seconds = 5,
			damageTaken = 0.65,
			heal = 0.05,
			statuses = { { effect = "Reflect", to = "Team", strength = 0.3, seconds = 5 } },
		},
		ascendedUltimate = {
			kind = "BoundlessDome",
			name = "Elastic Wall: Boundless Dome",
			shape = "None",
			power = 0,
			heal = 0.04,
			statuses = {
				{ to = "Team", effect = "Guard", strength = 0.35, seconds = 5 },
				{ to = "Team", effect = "Reflect", strength = 0.3, seconds = 5 },
			},
			delayedBlast = { seconds = 5, power = 1, line = true },
		},
		passive = {
			name = "Rubber Body",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Aura", stat = "reflect", value = 0.15 },
						{ kind = "HoldTime", value = 0.5, list = { "Stun", "Freeze", "Slow" } },
					},
				},
			},
			ascended = {
				{
					on = "Always",
					effects = {
						{ kind = "Aura", stat = "reflect", value = 0.15 },
						{ kind = "HoldTime", value = 0.5, list = { "Stun", "Freeze", "Slow" } },
					},
				},
				{ on = "WaveStart", loud = false, label = "Bounce Back", effects = { { kind = "BounceBack" } } },
			},
		},
		color = Color3.fromRGB(40, 100, 230),
		stats = {
			maxHp = 1440,
			attack = 57,
			attackInterval = 1.1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	-- The Range heroes (src/assets/Range/). They fire from far back.
	-- An arrow that bursts on the front enemy and rocks the rest of the line.
	ArrowHero = {
		name = "Arrow Hero",
		ascendedName = "Ghost Archer",
		rarity = "Rare",
		role = "Range",
		origin = "Skill",
		attackEffect = "Projectile",
		ultimate = {
			name = "Explosive Arrow",
			kind = "ExplosiveArrow",
			shape = "One",
			pick = "Front",
			power = 6,
			splash = 2,
			statuses = { { effect = "Burn", to = "Hit", strength = 0.1, seconds = 5 } },
		},
		ascendedUltimate = {
			kind = "GhostIaido",
			name = "Ghost Iaido",
			shape = "InPlace",
			power = 2,
			statuses = { { effect = "Bleed", to = "Hit", strength = 0.08, seconds = 4 } },
			delayedBlast = { seconds = 1, power = 2.5, originals = true },
		},
		passive = {
			name = "Trick Arrows",
			blocks = {
				{
					on = "Attack",
					every = 5,
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.6 },
						{ kind = "Strike", to = "OthersInPlace", power = 0.3 },
					},
				},
			},
			ascended = {
				{
					on = "Attack",
					every = 5,
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.6 },
						{ kind = "Strike", to = "OthersInPlace", power = 0.3 },
					},
				},
				{
					on = "Attack",
					first = true,
					label = "Iaido Draw",
					effects = {
						{ kind = "Mod", stat = "damage", value = 1 },
						{
							kind = "Status",
							effect = "Bleed",
							strength = 0.08,
							seconds = 4,
							to = "Target",
							cue = "Draw",
						},
					},
				},
			},
		},
		color = Color3.fromRGB(140, 60, 200),
		stats = {
			maxHp = 760,
			attack = 76,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Empties every gun and missile pod into the line.
	BattleMachine = {
		name = "Battle Machine",
		ascendedName = "Warforge Titan",
		rarity = "Epic",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Full Arsenal",
			kind = "FullArsenal",
			shape = "Passes",
			power = 1.1,
			hits = 3,
			statuses = { { effect = "ArmorBreak", to = "Hit", strength = 0.15, seconds = 4 } },
		},
		ascendedUltimate = {
			kind = "Warforge",
			name = "Full Arsenal: Warforge",
			shape = "Passes",
			hits = 3,
			power = 1.1,
			statuses = { { effect = "ArmorBreak", to = "Hit", strength = 0.15, seconds = 4 } },
			finisher = { pick = "MostHp", power = 3 },
		},
		passive = {
			name = "Suppressing Fire",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Weaken", to = "Target", strength = 0.1, seconds = 2 } },
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "attackSpeed", value = 0.03 } } },
			},
			ascended = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Weaken", to = "Target", strength = 0.1, seconds = 2 } },
				},
				{ on = "Always", effects = { { kind = "Stat", stat = "attackSpeed", value = 0.03 } } },
				{
					on = "AnyUltimate",
					others = true,
					label = "Covering Fire",
					effects = { { kind = "Strike", to = "MostHp", power = 0.25, cue = "Cover" } },
				},
			},
		},
		color = Color3.fromRGB(110, 110, 120),
		stats = {
			maxHp = 820,
			attack = 82,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Tears rifts in time under every enemy on the screen: time stops for them (20% more damage taken).
	Conqueror = {
		name = "Conqueror",
		ascendedName = "Tyrant of Ages",
		rarity = "Mythic",
		role = "Range",
		origin = "Cosmic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Time Rift",
			kind = "TimeRift",
			shape = "Screen",
			power = 3,
			seconds = 1.5,
			hold = "TimeStop",
		},
		ascendedUltimate = {
			kind = "TemporalEcho",
			name = "Temporal Echo",
			shape = "Screen",
			power = 2.5,
			timeLoop = { seconds = 4, share = 0.35 },
			statuses = { { effect = "TimeStop", to = "Hit", strength = 0.2, seconds = 1 } },
		},
		passive = {
			name = "Temporal Acceleration",
			blocks = {
				{ on = "AnyUltimate", effects = { { kind = "Energy", to = "NotCaster", amount = 3 } } },
			},
			ascended = {
				{ on = "AnyUltimate", effects = { { kind = "Energy", to = "NotCaster", amount = 3 } } },
				{
					on = "Timer",
					seconds = 15,
					label = "Time Slip",
					effects = {
						{
							kind = "Status",
							to = "MostHp",
							effect = "TimeStop",
							strength = 0.2,
							seconds = 0.5,
							cue = "TimeSlip",
						},
					},
				},
			},
		},
		color = Color3.fromRGB(70, 90, 230),
		stats = {
			maxHp = 1080,
			attack = 95,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Green hexfire erupting under the whole line. The id keeps its old spelling: saves, trades and
	-- auction lots hold him under it.
	DrDemice = {
		name = "Dr Demise",
		rarity = "Divine",
		role = "Range",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Doom's Judgement",
			kind = "EmeraldHex",
			shape = "Screen",
			power = 5,
			statuses = {
				{ effect = "Weaken", to = "Hit", strength = 0.3, seconds = 5 },
				{ effect = "Seal", to = "Hit", seconds = 4 },
			},
		},
		passive = {
			name = "Sorcery and Science",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Immune", debuffs = true },
						{ kind = "Stat", stat = "critChance", value = 0.03 },
					},
				},
				{
					on = "Attack",
					every = 2,
					offset = 1,
					effects = {
						{ kind = "Status", effect = "Weaken", to = "Target", strength = 0.15, seconds = 2 },
					},
				},
				{ on = "Attack", every = 2, offset = 2, effects = { { kind = "Mod", stat = "damage", value = 0.5 } } },
			},
		},
		color = Color3.fromRGB(60, 190, 70),
		stats = {
			maxHp = 1310,
			attack = 116,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- A fire tornado that sweeps the line again and again, and every enemy it touches Burns.
	FlameHero = {
		name = "Flame Hero",
		ascendedName = "Supernova Inferno",
		rarity = "Legendary",
		role = "Range",
		origin = "Science",
		attackEffect = "Projectile",
		ultimate = {
			name = "Fire Tornado",
			kind = "FireTornado",
			shape = "Sweep",
			power = 2.4,
			hits = 6,
			statuses = { { effect = "Burn", to = "Hit", strength = 0.15, seconds = 5 } },
		},
		ascendedUltimate = {
			kind = "Firestorm",
			name = "Firestorm",
			shape = "InPlace",
			power = 1.1,
			tornado = 2.4,
			statuses = { { effect = "Burn", to = "Hit", strength = 0.15, seconds = 5 } },
		},
		passive = {
			name = "Flame On",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.05, seconds = 4 } },
				},
				{
					on = "Always",
					when = { targetHas = { "Burn" } },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
			},
			ascended = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.05, seconds = 4 } },
				},
				{
					on = "Always",
					when = { targetHas = { "Burn" } },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
				{
					on = "Timer",
					seconds = 6,
					label = "Wildfire",
					effects = { { kind = "Wildfire", strength = 0.08, seconds = 3 } },
				},
			},
		},
		color = Color3.fromRGB(255, 130, 30),
		stats = {
			maxHp = 890,
			attack = 71,
			attackInterval = 0.95,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Both blasters, flat out, into the front enemy.
	GalaxyLord = {
		name = "Galaxy Lord",
		ascendedName = "Nova Outlaw",
		rarity = "Rare",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Twin Blasters",
			kind = "TwinBlasters",
			shape = "Focus",
			pick = "Front",
			power = 1.7,
			hits = 7,
		},
		ascendedUltimate = {
			kind = "NovaOutlaw",
			name = "Twin Blasters: Nova Outlaw",
			shape = "Focus",
			pick = "Front",
			hits = 6,
			power = 1.7,
			burstPower = 1.3,
		},
		passive = {
			name = "Awesome Mix",
			blocks = {
				{
					on = "WaveStart",
					effects = { { kind = "Status", effect = "Haste", to = "Team", strength = 0.15, seconds = 3 } },
				},
			},
			ascended = {
				{
					on = "WaveStart",
					effects = { { kind = "Status", effect = "Haste", to = "Team", strength = 0.15, seconds = 3 } },
				},
				{ on = "WaveStart", label = "Jet Dodge", effects = { { kind = "JetDodge" } } },
			},
		},
		color = Color3.fromRGB(60, 150, 255),
		stats = {
			maxHp = 760,
			attack = 61,
			attackInterval = 0.95,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Lobs pumpkin bombs from his glider at random enemies, Poisoning each one hit.
	GreenImp = {
		name = "Green Imp",
		ascendedName = "Hallow Overlord",
		rarity = "Legendary",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Pumpkin Bombs",
			kind = "PumpkinBombs",
			shape = "Random",
			power = 2.1,
			hits = 6,
			statuses = { { effect = "Poison", to = "Hit", strength = 0.02, seconds = 6 } },
		},
		ascendedUltimate = {
			kind = "HallowOverlord",
			name = "Pumpkin Bombs: Hallow Overlord",
			shape = "Random",
			hits = 15,
			power = 1.15,
			field = { { effect = "Poison", seconds = 4, strength = 0.015 } },
		},
		passive = {
			name = "Goblin Formula",
			blocks = {
				{
					on = "AnyKill",
					when = { fallenHad = "Poison" },
					effects = {
						{ kind = "Status", effect = "Poison", to = "AllInPlace", strength = 0.015, seconds = 4 },
					},
				},
				{
					on = "Always",
					when = { targetHas = { "Poison" } },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
			},
			ascended = {
				{
					on = "AnyKill",
					when = { fallenHad = "Poison" },
					effects = {
						{ kind = "Status", effect = "Poison", to = "AllInPlace", strength = 0.015, seconds = 4 },
					},
				},
				{
					on = "Always",
					when = { targetHas = { "Poison" } },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
				{
					on = "Timer",
					seconds = 10,
					label = "Glider Swoop",
					effects = { { kind = "Strike", to = "LeastHp", power = 0.6, cue = "Swoop" } },
				},
			},
		},
		color = Color3.fromRGB(130, 170, 50),
		stats = {
			maxHp = 890,
			attack = 89,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Black blades bursting up under every enemy on the screen: Bleed, and wounds that don't heal (Moonless).
	Hellene = {
		name = "Hellene",
		ascendedName = "Helheim Empress",
		rarity = "Mythic",
		role = "Range",
		origin = "Cosmic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Blade Field",
			kind = "BladeField",
			shape = "Screen",
			byPosition = true,
			power = 4.5,
			statuses = {
				{ effect = "Bleed", to = "Hit", strength = 0.12, seconds = 5 },
				{ effect = "Moonless", to = "Hit", strength = 0.2, seconds = 4 },
			},
		},
		ascendedUltimate = {
			kind = "ArmyOfHel",
			name = "Army of Hel",
			shape = "Screen",
			power = 3.5,
			army = { seconds = 6, lifetime = 4 },
			statuses = { { effect = "Moonless", to = "Hit", strength = 0.2, seconds = 4 } },
			finisher = { pick = "MostHp", power = 3 },
		},
		passive = {
			name = "Goddess of Death",
			blocks = {
				{
					on = "AnyKill",
					effects = {
						{ kind = "Strike", to = "LeastHp", power = 1.05 },
						{ kind = "Status", effect = "Moonless", to = "Struck", strength = 0.08, seconds = 2 },
					},
				},
			},
			ascended = {
				{
					on = "AnyKill",
					effects = {
						{ kind = "Strike", to = "LeastHp", power = 1.05 },
						{ kind = "Status", effect = "Moonless", to = "Struck", strength = 0.08, seconds = 2 },
					},
				},
				{
					on = "HpBelow",
					share = 0.5,
					once = "Wave",
					label = "Thorn Crown",
					effects = {
						{
							kind = "Status",
							to = "AllInPlace",
							effect = "Moonless",
							strength = 0.1,
							seconds = 3,
							cue = "Crown",
						},
					},
				},
			},
		},
		color = Color3.fromRGB(40, 150, 80),
		stats = {
			maxHp = 1000,
			attack = 121,
			attackInterval = 1.45,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
	-- Fires a length of beam from his visor that drives through the whole line.
	LaserEye = {
		name = "Laser Eye",
		ascendedName = "Crimson Gaze",
		rarity = "Legendary",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		-- A full-power beam through the line that knocks the front enemy off its feet.
		ultimate = {
			name = "Optic Blast",
			kind = "OpticBlast",
			shape = "InPlace",
			power = 5,
			hold = "Stun",
			holdTo = "FirstHit",
			seconds = 1,
		},
		ascendedUltimate = {
			kind = "CrimsonGaze",
			name = "Optic Blast: Crimson Gaze",
			shape = "Passes",
			hits = 3,
			power = 1,
			pulses = { 1, 1.5, 2.2 },
			lastHold = true,
			hold = "Stun",
			holdTo = "FirstHit",
			seconds = 1,
			statuses = { { effect = "ArmorBreak", to = "LastPass", strength = 0.15, seconds = 3 } },
		},
		passive = {
			name = "Field Leader",
			blocks = {
				{ on = "Always", effects = { { kind = "Aura", stat = "damage", value = 0.02 } } },
				{
					on = "OwnUltimate",
					effects = { { kind = "Status", effect = "Might", to = "Team", strength = 0.08, seconds = 4 } },
				},
			},
			ascended = {
				{ on = "Always", effects = { { kind = "Aura", stat = "damage", value = 0.02 } } },
				{
					on = "OwnUltimate",
					effects = { { kind = "Status", effect = "Might", to = "Team", strength = 0.08, seconds = 4 } },
				},
				{
					on = "WaveStart",
					label = "Opening Orders",
					effects = {
						{
							kind = "Status",
							effect = "Might",
							to = "Team",
							seconds = 5,
							strength = 0.04,
							cue = "Orders",
						},
					},
				},
			},
		},
		color = Color3.fromRGB(230, 40, 60),
		stats = {
			maxHp = 890,
			attack = 89,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- One huge ray at the toughest enemy, breaking its armor: a boss killer.
	MadRobot = {
		name = "Mad Robot",
		ascendedName = "Dominion Omega",
		rarity = "Mythic",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Annihilation Ray",
			kind = "AnnihilationRay",
			shape = "One",
			pick = "MostHp",
			power = 18,
			statuses = { { effect = "ArmorBreak", to = "Hit", strength = 0.25, seconds = 5 } },
		},
		ascendedUltimate = {
			kind = "DominionOmega",
			name = "Legion of Ultron",
			shape = "Random",
			hits = 12,
			power = 1.3,
			finisher = { pick = "MostHp", power = 8 },
			statuses = { { effect = "ArmorBreak", to = "Finisher", strength = 0.25, seconds = 5 } },
		},
		passive = {
			name = "Self-Upgrade",
			blocks = {
				{
					on = "OwnUltimate",
					effects = {
						{ kind = "Stack", stat = "damage", value = 0.06, max = 0.3, scope = "Battle" },
						{ kind = "Stack", stat = "energy", value = 0.02, max = 0.1, scope = "Battle" },
					},
				},
			},
			ascended = {
				{
					on = "OwnUltimate",
					effects = {
						{ kind = "Stack", stat = "damage", value = 0.06, max = 0.3, scope = "Battle" },
						{ kind = "Stack", stat = "energy", value = 0.02, max = 0.1, scope = "Battle" },
					},
				},
				{
					on = "AnyUltimate",
					others = true,
					label = "Learning Machine",
					effects = { { kind = "Empower", attacks = 1, value = 0.3, refresh = true, cue = "Learn" } },
				},
			},
		},
		color = Color3.fromRGB(230, 40, 40),
		stats = {
			maxHp = 1000,
			attack = 121,
			attackInterval = 1.45,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
	-- Flies up and pounds the toughest enemy with repulsor blasts.
	MetalHero = {
		name = "Metal Hero",
		ascendedName = "Arc Paragon",
		rarity = "Legendary",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Pulse Barrage",
			kind = "PulseBarrage",
			shape = "Focus",
			pick = "MostHp",
			lockTarget = true,
			power = 2.8,
			hits = 6,
		},
		ascendedUltimate = {
			kind = "NanoArsenal",
			name = "Nano Arsenal",
			shape = "Focus",
			pick = "MostHp",
			hits = 5,
			power = 1.8,
			lockTarget = true,
			blades = { power = 1.5, finish = 4 },
			statuses = { { effect = "ArmorBreak", to = "OpeningHit", strength = 0.15, seconds = 4 } },
		},
		passive = {
			name = "Arc Reactor",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Stat", stat = "energy", value = 0.1 },
						{ kind = "Stat", stat = "special", value = 0.08 },
						{ kind = "Target", pick = "MostHp" },
					},
				},
			},
			ascended = {
				{
					on = "Always",
					effects = {
						{ kind = "Stat", stat = "energy", value = 0.1 },
						{ kind = "Stat", stat = "special", value = 0.08 },
						{ kind = "Target", pick = "MostHp" },
					},
				},
				{
					on = "Kill",
					by = "Ultimate",
					label = "Reactor Surge",
					effects = {
						{ kind = "Energy", amount = 12, cue = "Reactor" },
					},
				},
			},
		},
		color = Color3.fromRGB(80, 220, 255),
		stats = {
			maxHp = 960,
			attack = 84,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Holds every enemy's mind still.
	MindProfessor = {
		name = "Mind Professor",
		ascendedName = "Psionic Overmind",
		rarity = "Mythic",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = {
			name = "Mind Lock",
			kind = "MindLock",
			shape = "InPlace",
			power = 1.5,
			seconds = 1.5,
			hold = "Stun",
			statuses = { { effect = "Despair", to = "Hit", strength = 0.2, seconds = 4 } },
		},
		ascendedUltimate = {
			kind = "Overmind",
			name = "Overmind",
			shape = "Screen",
			power = 2,
			teamDodge = { value = 0.2, seconds = 5 },
			statuses = { { effect = "Despair", to = "Hit", strength = 0.2, seconds = 4 } },
		},
		passive = {
			name = "Cerebro",
			blocks = {
				{ on = "Always", effects = { { kind = "Aura", stat = "energy", value = 0.06 } } },
			},
			ascended = {
				{ on = "Always", effects = { { kind = "Aura", stat = "energy", value = 0.06 } } },
				{ on = "Timer", seconds = 8, label = "Foresight", effects = { { kind = "Foresight", seconds = 2 } } },
			},
		},
		color = Color3.fromRGB(170, 70, 240),
		stats = {
			maxHp = 1080,
			attack = 95,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Pulls scrap into a ball over the front of the line and pins the enemies there with its plates.
	ProfessorMagnet = {
		name = "Professor Magnet",
		rarity = "Secret",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = {
			name = "Iron Sphere",
			kind = "IronSphere",
			shape = "Front",
			power = 4.2,
			reach = 20,
			seconds = 1.5,
			hold = "Stun",
			statuses = { { effect = "ArmorBreak", to = "Hit", strength = 0.2, seconds = 5 } },
		},
		passive = {
			name = "Master of Magnetism",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Aura", stat = "enemyDamage", value = -0.15, when = { attackerRanged = true } },
					},
				},
				{ on = "Attack", every = 4, effects = { { kind = "Strike", to = "AllInPlace", power = 0.35 } } },
			},
		},
		color = Color3.fromRGB(170, 60, 220),
		stats = {
			maxHp = 1190,
			attack = 117,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Beams from his gun into the strongest enemy, and the order to attack.
	RedSkeleton = {
		name = "Red Skeleton",
		ascendedName = "Crimson Tyrant",
		rarity = "Rare",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Cube Surge",
			kind = "CubeSurge",
			shape = "Focus",
			pick = "MostHp",
			lockTarget = true,
			power = 2,
			hits = 3,
			statuses = { { effect = "Might", to = "Team", strength = 0.2, seconds = 4 } },
		},
		ascendedUltimate = {
			kind = "TesseractCage",
			name = "Tesseract Cage",
			shape = "Focus",
			pick = "MostHp",
			lockTarget = true,
			hits = 2,
			power = 2,
			seize = { seconds = 2, duration = 4, armor = 0.25 },
			statuses = { { effect = "Might", to = "Team", strength = 0.15, seconds = 4 } },
		},
		passive = {
			name = "Cube Hunger",
			blocks = {
				{ on = "Kill", effects = { { kind = "Energy", to = "Self", amount = 20 } } },
				{
					on = "Always",
					when = { targetBelow = 0.5 },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
			},
			ascended = {
				{ on = "Kill", effects = { { kind = "Energy", to = "Self", amount = 20 } } },
				{
					on = "Always",
					when = { targetBelow = 0.5 },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
				{
					on = "Timer",
					seconds = 10,
					label = "Tesseract Pulse",
					effects = {
						{ kind = "Energy", amount = 3, cue = "Cube" },
					},
				},
			},
		},
		color = Color3.fromRGB(60, 160, 255),
		stats = {
			maxHp = 760,
			attack = 76,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Tears a huge chaos portal open over the enemies, striking and stunning every one on the screen.
	RedWitch = {
		name = "Red Witch",
		rarity = "Secret",
		role = "Range",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Chaos Hex",
			kind = "ChaosPortal",
			shape = "Screen",
			power = 3.5,
			seconds = 1,
			hold = "Stun",
			curse = { pool = CURSES, seconds = 4 },
		},
		passive = {
			name = "Chaos Magic",
			blocks = {
				{
					on = "Attack",
					when = { chance = 0.25 },
					effects = { { kind = "Curse", seconds = 3, pool = CURSES } },
				},
				{
					on = "Always",
					effects = {
						{ kind = "Aura", stat = "enemyDamageTaken", value = 0.12, when = { targetDebuffs = 2 } },
					},
				},
			},
		},
		color = Color3.fromRGB(220, 30, 70),
		stats = {
			maxHp = 1100,
			attack = 119,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- A spray of grenades over the front of the line.
	RocketVermin = {
		name = "Rocket Vermin",
		ascendedName = "Warhead Vermin",
		rarity = "Rare",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Grenade Barrage",
			kind = "GrenadeBarrage",
			shape = "Front",
			power = 3,
			reach = 20,
			statuses = { { effect = "ArmorBreak", to = "Hit", strength = 0.15, seconds = 4 } },
		},
		ascendedUltimate = {
			kind = "MissileSwarm",
			name = "Missile Swarm",
			shape = "Random",
			hits = 9,
			power = 1.3,
			statuses = { { effect = "ArmorBreak", to = "Hit", strength = 0.15, seconds = 4 } },
		},
		passive = {
			name = "Big Guns",
			blocks = {
				{ on = "Attack", every = 4, effects = { { kind = "Strike", to = "AllInPlace", power = 0.35 } } },
			},
			ascended = {
				{
					on = "Attack",
					every = 4,
					alsoFirst = true,
					label = "Locked and Loaded",
					effects = { { kind = "Strike", to = "AllInPlace", power = 0.35, cue = "Rocket" } },
				},
			},
		},
		color = Color3.fromRGB(255, 140, 40),
		stats = {
			maxHp = 760,
			attack = 61,
			attackInterval = 0.95,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Calls down lightning on random enemies, and the winds Slow each one hit.
	StormMutant = {
		name = "Storm Mutant",
		ascendedName = "Tempest Queen",
		rarity = "Mythic",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = {
			name = "Thunder Squall",
			kind = "ThunderSquall",
			shape = "Random",
			power = 2.2,
			hits = 9,
			statuses = { { effect = "Slow", to = "Hit", strength = 0.25, seconds = 3 } },
		},
		ascendedUltimate = {
			kind = "Tempest",
			name = "Tempest",
			shape = "Random",
			hits = 11,
			power = 1.2,
			lightningGap = 0.5,
			statuses = {
				{ effect = "Slow", to = "Screen", strength = 0.15, seconds = 5, before = true },
				{ effect = "Haste", to = "Team", seconds = 5, strength = 0.25 },
			},
		},
		passive = {
			name = "Lightning Storm",
			blocks = {
				{ on = "Timer", seconds = 3, effects = { { kind = "Strike", to = "Random", power = 1.2 } } },
			},
			ascended = {
				{ on = "Timer", seconds = 3, effects = { { kind = "Strike", to = "Random", power = 1.2 } } },
				{
					on = "Timer",
					waveTicks = 5,
					seconds = 1,
					label = "Storm Front",
					effects = {
						{ kind = "StormFront", power = 0.5 },
					},
				},
			},
		},
		color = Color3.fromRGB(200, 220, 255),
		stats = {
			maxHp = 1000,
			attack = 80,
			attackInterval = 0.95,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- A storm of steel feathers over the whole line.
	WingedHero = {
		name = "Winged Hero",
		ascendedName = "Sky Crusader",
		rarity = "Epic",
		role = "Range",
		origin = "Skill",
		attackEffect = "Projectile",
		ultimate = {
			name = "Wing Storm",
			kind = "WingStorm",
			shape = "InPlace",
			power = 3.7,
			statuses = { { effect = "Slow", to = "Hit", strength = 0.25, seconds = 3 } },
		},
		ascendedUltimate = {
			kind = "ShieldDive",
			name = "Shield Dive",
			shape = "One",
			pick = "Front",
			power = 6.5,
			splash = 3,
			hold = "Stun",
			seconds = 1,
			holdTo = "FirstHit",
			statuses = {
				{ effect = "Slow", to = "OtherHits", strength = 0.25, seconds = 3 },
				{ effect = "Guard", to = "Self", strength = 0.25, seconds = 4 },
			},
		},
		passive = {
			name = "Gaining Altitude",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.03, max = 0.18, scaling = "Unhit" } },
				},
			},
			ascended = {
				{
					on = "Always",
					effects = { { kind = "Mod", stat = "damage", value = 0.03, max = 0.18, scaling = "Unhit" } },
				},
				{
					on = "Always",
					label = "Sky Cover",
					effects = {
						{ kind = "Aura", stat = "damageTaken", value = -0.05, to = "LeastHpHero" },
					},
				},
			},
		},
		color = Color3.fromRGB(220, 60, 60),
		stats = {
			maxHp = 820,
			attack = 66,
			attackInterval = 0.95,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- The 35 heroes added with the owner's final roster (2026-12-12). Their ultimates are stand-ins of the
	-- generic kinds (ShieldWall for tanks and supports, Unibeam for fighters, ArrowRain for ranged),
	-- until their kits are made (docs/HERO_KITS.md).
	AmericaMaria = {
		name = "America Maria",
		ascendedName = "Stellar Paragon",
		rarity = "Epic",
		role = "Fighter",
		origin = "Mystic",
		attackEffect = "Impact",
		ultimate = {
			name = "Star Portal Barrage",
			kind = "StarPortalBarrage",
			shape = "Random",
			power = 2.5,
			hits = 4,
			burstPower = 1.5,
		},
		ascendedUltimate = {
			name = "Star Portal Barrage: Paragon",
			kind = "Paragon",
			shape = "Random",
			power = 2.3,
			hits = 5,
			burstPower = 2,
		},
		passive = {
			name = "Portal Opener",
			blocks = {
				{
					on = "Always",
					when = { firstHit = true },
					effects = { { kind = "Mod", stat = "damage", value = 1.2 } },
				},
			},
			ascended = {
				{
					on = "Always",
					when = { firstHit = true },
					effects = { { kind = "Mod", stat = "damage", value = 1.2 } },
				},
				{
					on = "FirstContact",
					label = "Star Trail",
					effects = { { kind = "Heal", to = "Self", share = 0.02 } },
				},
			},
		},
		color = Color3.fromRGB(70, 150, 230),
		stats = {
			maxHp = 1300,
			attack = 66,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	Athena = {
		name = "Athena",
		rarity = "Divine",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Sword Sun",
			kind = "SwordSun",
			shape = "Screen",
			hits = 3,
			power = 2.5,
			statuses = { { effect = "Might", to = "Team", strength = 0.2, seconds = 5 } },
		},
		passive = {
			name = "Aegis of Wisdom",
			blocks = {
				{ on = "Always", effects = { { kind = "Aura", stat = "damageTaken", value = -0.025 } } },
				{ on = "AnyUltimate", others = true, effects = { { kind = "Strike", to = "Back", power = 1.1 } } },
			},
		},
		color = Color3.fromRGB(235, 200, 90),
		stats = {
			maxHp = 1680,
			attack = 102,
			attackInterval = 1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	AzureMarvel = {
		name = "Azure Marvel",
		rarity = "Divine",
		role = "Fighter",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Antimatter Burst",
			kind = "AntimatterBurst",
			shape = "InPlace",
			power = 7,
			statuses = { { effect = "ArmorBreak", to = "Hit", strength = 0.2, seconds = 5 } },
		},
		passive = {
			name = "Photon Orbs",
			blocks = {
				{ on = "Timer", seconds = 2, effects = { { kind = "Strike", to = "Random", power = 0.8 } } },
				{ on = "Always", label = "Annihilate", effects = { { kind = "Execute", share = 0.12 } } },
			},
		},
		color = Color3.fromRGB(60, 140, 255),
		stats = {
			maxHp = 1930,
			attack = 97,
			attackInterval = 1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	-- A Wall. His kit (T2, 2026-12-12): a heavyweight who crushes the front. He grabs the front enemy
	-- and hurls it through the line (it lands stunned, and every enemy behind it is hit), then draws
	-- the enemies onto himself (Taunt); his passive halves every 5th hit he takes.
	BosspinHero = {
		name = "Bosspin",
		ascendedName = "Crime Emperor",
		rarity = "Epic",
		role = "Tank",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Kingpin's Crush",
			kind = "KingpinsCrush",
			shape = "One",
			pick = "Front",
			power = 6,
			splash = 2.5,
			seconds = 1.5,
			hold = "Stun",
			holdTo = "FirstHit",
			statuses = { { effect = "Taunt", to = "Self", seconds = 4 } },
		},
		ascendedUltimate = {
			name = "Price on Your Head",
			kind = "Bounty",
			shape = "One",
			pick = "MostHp",
			power = 6,
			splash = 1.5,
			bounty = { seconds = 6, energy = 20 },
			statuses = {
				{ effect = "ArmorBreak", to = "FirstHit", seconds = 6, strength = 0.25 },
				{ effect = "Taunt", to = "Self", seconds = 4 },
			},
		},
		passive = {
			name = "Heavyweight",
			blocks = {
				{ on = "Hit", every = 5, effects = { { kind = "Halve" } } },
			},
			ascended = {
				{ on = "Hit", every = 5, effects = { { kind = "Halve" } } },
				{
					on = "Attack",
					every = 6,
					label = "Gold Cane",
					effects = { { kind = "Status", effect = "Weaken", to = "Target", seconds = 2, strength = 0.1 } },
				},
			},
		},
		color = Color3.fromRGB(235, 230, 215),
		stats = {
			maxHp = 1780,
			attack = 51,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 11,
			critChance = 0.08,
		},
	},
	CondorHero = {
		name = "Condor",
		ascendedName = "Stormwing Ace",
		rarity = "Rare",
		role = "Fighter",
		origin = "Tech",
		attackEffect = "Impact",
		ultimate = {
			name = "Talon Dive",
			kind = "TalonDive",
			shape = "InPlace",
			power = 1,
			finisher = { pick = "LeastHp", power = 7, energyOnKill = 30 },
		},
		ascendedUltimate = {
			name = "Talon Cyclone",
			kind = "TalonCyclone",
			shape = "Passes",
			hits = 3,
			power = 1,
			finisher = { pick = "LeastHp", power = 4, energyOnKill = 30 },
		},
		passive = {
			name = "Circling",
			blocks = {
				{ on = "Timer", seconds = 6, effects = { { kind = "Strike", to = "LeastHp", power = 1.5 } } },
			},
			ascended = {
				{ on = "Timer", seconds = 6, effects = { { kind = "Strike", to = "LeastHp", power = 1.5 } } },
				{
					on = "Kill",
					by = "Hit",
					label = "Scavenger",
					effects = { { kind = "Energy", to = "Self", amount = 2 } },
				},
			},
		},
		color = Color3.fromRGB(110, 130, 90),
		stats = {
			maxHp = 920,
			attack = 70,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.2,
		},
	},
	CorveGlavius = {
		name = "Corve Glavius",
		ascendedName = "Eternal Glaivemaster",
		rarity = "Epic",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Glaive Crescent",
			kind = "GlaiveCrescent",
			shape = "InPlace",
			power = 3,
			returnPower = 1.5,
			statuses = { { effect = "Bleed", to = "Return", strength = 0.08, seconds = 4 } },
		},
		ascendedUltimate = {
			name = "Immortal Zeal",
			kind = "ImmortalZeal",
			shape = "Passes",
			power = 1.8,
			hits = 2,
			statuses = {
				{ effect = "Bleed", to = "Hit", strength = 0.08, seconds = 4 },
				{
					effect = "Undying",
					to = "Self",
					seconds = 4,
				},
			},
			selfBuffs = { { stat = "lifesteal", value = 0.25, seconds = 4 } },
		},
		passive = {
			name = "Black Order Zeal",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Stack", stat = "damage", value = 0.08, max = 0.4, scope = "Target" } },
				},
				{ on = "WouldFall", once = "Wave", effects = { { kind = "Undying", seconds = 2 } } },
			},
			ascended = {
				{
					on = "Attack",
					label = "Eternal Zeal",
					effects = {
						{ kind = "Stack", stat = "damage", value = 0.08, max = 0.4, scope = "Target", retain = 0.5 },
					},
				},
				{ on = "WouldFall", once = "Wave", effects = { { kind = "Undying", seconds = 2 } } },
			},
		},
		color = Color3.fromRGB(200, 160, 70),
		stats = {
			maxHp = 1000,
			attack = 76,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.2,
		},
	},
	CowseyeHero = {
		name = "Cowseye",
		ascendedName = "Dead Center",
		rarity = "Rare",
		role = "Range",
		origin = "Skill",
		attackEffect = "Projectile",
		-- Bullseye keeps the stand-in Barrage's falling knives (ArrowRain): the owner found them good
		-- (2026-12-13).
		ultimate = {
			name = "Bullseye",
			kind = "ArrowRain",
			shape = "Weakest",
			power = 2.3,
			hits = 5,
			lowHp = { below = 0.3, times = 2 },
		},
		ascendedUltimate = {
			kind = "TrickShot",
			name = "Trick Shot",
			shape = "Sweep",
			bounce = true,
			hits = 6,
			power = 1.4,
			growth = 0.21,
			lowHp = { below = 0.3, times = 2 },
		},
		passive = {
			name = "Ricochet Shot",
			blocks = {
				{ on = "Always", effects = { { kind = "Stat", stat = "critChance", value = 0.02 } } },
				{ on = "Crit", effects = { { kind = "Strike", to = "RandomOther", power = 1 } } },
			},
			ascended = {
				{ on = "Always", effects = { { kind = "Stat", stat = "critChance", value = 0.02 } } },
				{ on = "Crit", effects = { { kind = "Strike", to = "RandomOther", power = 1 } } },
				{
					on = "Crit",
					label = "Target Lock",
					effects = {
						{
							kind = "Status",
							effect = "ArmorBreak",
							to = "Target",
							seconds = 2,
							strength = 0.05,
							cue = "TargetLock",
						},
					},
				},
			},
		},
		color = Color3.fromRGB(60, 60, 90),
		stats = {
			maxHp = 760,
			attack = 92,
			attackInterval = 1.45,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
	Crisis = {
		name = "Crisis",
		rarity = "Secret",
		role = "Tank",
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = {
			name = "Survival of the Fittest",
			kind = "SurvivalOfTheFittest",
			shape = "Screen",
			power = 3,
			hold = "Stun",
			seconds = 1,
			statuses = { { effect = "Guard", to = "Team", strength = 0.3, seconds = 5 } },
		},
		passive = {
			name = "The Strong Survive",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Stat", stat = "maxHp", value = 0.1 },
						{ kind = "Aura", stat = "damageTaken", value = -0.15, to = "Below", share = 0.5 },
					},
				},
				{ on = "WouldFall", once = "Battle", effects = { { kind = "Restore", share = 0.5 } } },
			},
		},
		color = Color3.fromRGB(60, 90, 220),
		stats = {
			maxHp = 2180,
			attack = 75,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 10,
			critChance = 0.08,
		},
	},
	CrossSkeletonHero = {
		name = "Cross Skeleton",
		ascendedName = "Skullbreaker",
		rarity = "Rare",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Detonator Punch",
			kind = "DetonatorPunch",
			shape = "One",
			pick = "Front",
			power = 4,
			delayedBlast = { seconds = 2, power = 2.5 },
		},
		ascendedUltimate = {
			name = "Dead Man's Switch",
			kind = "DeadMansSwitch",
			shape = "InPlace",
			power = 4.5,
			hpCost = 0.15,
			statuses = { { effect = "Burn", to = "Hit", strength = 0.1, seconds = 5 } },
		},
		passive = {
			name = "Short Fuse",
			blocks = {
				{
					on = "HpBelow",
					share = 0.5,
					effects = {
						{ kind = "Strike", to = "AllInPlace", power = 1.5 },
						{ kind = "Status", effect = "Might", to = "Self", strength = 0.3, seconds = 5 },
					},
				},
			},
			ascended = {
				{
					on = "HpBelow",
					share = 0.5,
					effects = {
						{ kind = "Strike", to = "AllInPlace", power = 1.5 },
						{ kind = "Status", effect = "Might", to = "Self", strength = 0.3, seconds = 5 },
					},
				},
				{
					on = "Attack",
					label = "Live Wire",
					when = { selfBelow = 0.5 },
					effects = {
						{ kind = "Mod", stat = "damage", value = 0.1 },
					},
				},
			},
		},
		color = Color3.fromRGB(120, 120, 110),
		stats = {
			maxHp = 1210,
			attack = 61,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- A Bruiser. His kit (T2, 2026-12-12): a chain hammer and a hide like rock. The hammer swings on its
	-- chain through the whole line, cracking their armor (Armor break), and crashes down on the front
	-- enemy, stunning it; his passive hardens his hide every 8 s (Guard).
	CullObsi = {
		name = "Cull Obsi",
		ascendedName = "Obsidian Dread",
		rarity = "Epic",
		role = "Tank",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Chain Hammer",
			kind = "ChainHammer",
			shape = "InPlace",
			power = 2.5,
			seconds = 1.5,
			hold = "Stun",
			holdTo = "FirstHit",
			statuses = { { effect = "ArmorBreak", to = "Hit", seconds = 4, strength = 0.15 } },
		},
		ascendedUltimate = {
			name = "Obsidian Eruption",
			kind = "ObsidianEruption",
			shape = "InPlace",
			power = 1,
			delayedBlast = { seconds = 4, power = 2.5 },
			statuses = {
				{ effect = "Guard", to = "Self", seconds = 4, strength = 0.35 },
				{ effect = "Taunt", to = "Self", seconds = 4 },
			},
			blocks = {
				{
					on = "Hit",
					when = { afterUltimate = 4 },
					loud = false,
					effects = { { kind = "Status", effect = "Burn", to = "Attacker", strength = 0.1, seconds = 3 } },
				},
			},
		},
		passive = {
			name = "Obsidian Hide",
			blocks = {
				{
					on = "Timer",
					seconds = 8,
					effects = { { kind = "Status", effect = "Guard", to = "Self", strength = 0.25, seconds = 3 } },
				},
			},
			ascended = {
				{
					on = "Timer",
					seconds = 8,
					effects = { { kind = "Status", effect = "Guard", to = "Self", strength = 0.25, seconds = 3 } },
				},
				{
					on = "Timer",
					seconds = 8,
					label = "Molten Hide",
					effects = { { kind = "Status", effect = "Burn", to = "AllInPlace", seconds = 3, strength = 0.05 } },
				},
			},
		},
		color = Color3.fromRGB(150, 130, 70),
		stats = {
			maxHp = 1490,
			attack = 56,
			attackInterval = 1.15,
			range = 6,
			moveSpeed = 11,
			critChance = 0.08,
		},
	},
	DrSquidHero = {
		name = "Dr Squid",
		ascendedName = "Kraken Overlord",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Tech",
		attackEffect = "Impact",
		ultimate = {
			name = "Tentacle Rampage",
			kind = "TentacleRampage",
			shape = "Screen",
			power = 1.6,
			hits = 2,
			hold = "Stun",
			holdTo = "FirstHit",
			seconds = 1.5,
			statuses = { { effect = "ArmorBreak", to = "Hit", strength = 0.15, seconds = 4 } },
		},
		ascendedUltimate = {
			kind = "KrakenProtocol",
			name = "Kraken Protocol",
			shape = "InPlace",
			power = 2.4,
			seize = { seconds = 1.5, armor = 0.2, duration = 4 },
			followUp = { hits = 3, power = 1.5, pick = "LeastHp" },
			statuses = { { effect = "Guard", to = "Self", strength = 0.3, seconds = 4 } },
		},
		passive = {
			name = "Eight Limbs",
			blocks = {
				{
					on = "Hit",
					cooldown = 4,
					effects = { { kind = "Halve" }, { kind = "Strike", to = "Attacker", power = 0.8 } },
				},
			},
			ascended = {
				{
					on = "Hit",
					cooldown = 4,
					effects = { { kind = "Halve" }, { kind = "Strike", to = "Attacker", power = 0.8 } },
				},
				{
					on = "AllyBelow",
					others = true,
					share = 0.3,
					label = "Long Reach",
					effects = { { kind = "Status", to = "Ally", effect = "Shield", strength = 0.08, cue = "Catch" } },
				},
			},
		},
		color = Color3.fromRGB(120, 140, 80),
		stats = {
			maxHp = 1410,
			attack = 71,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	-- Hurls debris at random enemies with his mind while he whispers to them: Despair on each one hit.
	EbonyMao = {
		name = "Ebony Mao",
		ascendedName = "Void Whisperer",
		rarity = "Legendary",
		role = "Range",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Debris Storm",
			kind = "DebrisStorm",
			shape = "Random",
			power = 2,
			hits = 7,
			statuses = { { effect = "Despair", to = "Hit", strength = 0.2, seconds = 3 } },
		},
		ascendedUltimate = {
			kind = "VoidWhisper",
			name = "Void Whisper",
			shape = "One",
			pick = "MostHp",
			power = 0,
			whisper = { seconds = 3, power = 4.5, bossPower = 9 },
			splash = 2.5,
			statuses = { { effect = "Despair", to = "OtherHits", strength = 0.2, seconds = 3 } },
		},
		passive = {
			name = "Silver Tongue",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = { { kind = "Status", effect = "Despair", to = "Target", strength = 0.2, seconds = 3 } },
				},
			},
			ascended = {
				{
					on = "Attack",
					every = 4,
					effects = { { kind = "Status", effect = "Despair", to = "Target", strength = 0.2, seconds = 3 } },
				},
				{
					on = "Hit",
					when = { chance = 0.2 },
					label = "Debris Ring",
					effects = {
						{
							kind = "Status",
							to = "Attacker",
							effect = "Despair",
							strength = 0.15,
							seconds = 2,
							cue = "Debris",
						},
					},
				},
			},
		},
		color = Color3.fromRGB(190, 190, 200),
		stats = {
			maxHp = 960,
			attack = 84,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- Lightning that jumps along the enemy line and back (`bounce`), stunning the first enemy it strikes.
	ElectricHero = {
		name = "Electric",
		ascendedName = "Voltage Sovereign",
		rarity = "Legendary",
		role = "Range",
		origin = "Science",
		attackEffect = "Projectile",
		ultimate = {
			name = "Chain Lightning",
			kind = "ChainLightning",
			shape = "Sweep",
			power = 2,
			hits = 8,
			bounce = true,
			hold = "Stun",
			holdTo = "FirstHit",
			seconds = 0.5,
		},
		ascendedUltimate = {
			kind = "SovereignStorm",
			name = "Sovereign Storm",
			shape = "Random",
			hits = 6,
			power = 2,
			chargeBolts = true,
			statuses = { { effect = "Slow", to = "InPlace", seconds = 3, strength = 0.2, before = true } },
		},
		passive = {
			name = "Static Charge",
			blocks = {
				{
					on = "AnyUltimate",
					effects = { { kind = "Stack", stat = "attackSpeed", value = 0.05, max = 0.25, scope = "Wave" } },
				},
			},
			ascended = {
				{
					on = "AnyUltimate",
					effects = {
						{
							kind = "Stack",
							staticCharge = true,
							stat = "attackSpeed",
							value = 0.05,
							max = 0.25,
							scope = "Wave",
						},
					},
				},
				{
					on = "Fall",
					label = "Last Spark",
					effects = {
						{ kind = "Status", to = "AllInPlace", effect = "Stun", seconds = 1, cue = "LastSpark" },
					},
				},
			},
		},
		color = Color3.fromRGB(250, 220, 60),
		stats = {
			maxHp = 890,
			attack = 71,
			attackInterval = 0.95,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	EnigmaHero = {
		name = "Enigma",
		ascendedName = "Phantasm Architect",
		rarity = "Epic",
		role = "Support",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Fishbowl Drones",
			kind = "FishbowlDrones",
			shape = "Random",
			power = 2,
			hits = 4,
			statuses = { { effect = "Weaken", to = "Screen", strength = 0.25, seconds = 4 } },
		},
		ascendedUltimate = {
			kind = "IllusionDome",
			name = "Illusion Dome",
			shape = "Random",
			power = 1.5,
			hits = 4,
			field = { { effect = "Confuse", strength = 0.3, seconds = 4 } },
		},
		passive = {
			name = "Smoke and Mirrors",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Blind", to = "Target", strength = 0.15, seconds = 2 } },
				},
			},
			ascended = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Blind", to = "Target", strength = 0.15, seconds = 2 } },
				},
				{
					on = "AllyBelow",
					once = "Wave",
					share = 0.3,
					label = "Smoke Screen",
					effects = { { kind = "AllyDodge", to = "Ally", value = 0.4, seconds = 3, cue = "Smoke" } },
				},
			},
		},
		color = Color3.fromRGB(90, 170, 90),
		stats = {
			maxHp = 1030,
			attack = 58,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	Gamble = {
		name = "Gamble",
		ascendedName = "Royal Gambit",
		rarity = "Epic",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		-- Charged cards at random enemies, each a random suit the server draws.
		ultimate = {
			name = "Royal Flush",
			kind = "RoyalFlush",
			shape = "Random",
			power = 2,
			hits = 5,
			suits = {
				heal = 0.04,
				diamonds = { strength = 0.15, seconds = 3 },
				clubs = { strength = 0.05, seconds = 5 },
				spades = 2,
			},
		},
		ascendedUltimate = {
			kind = "AllIn",
			name = "All In",
			shape = "Random",
			hits = 5,
			power = 1,
			hands = {
				{ name = "High Card", weight = 60, power = 2.5 },
				{ name = "Pair", weight = 70, power = 3.5 },
				{ name = "Two Pair", weight = 36, power = 4 },
				{ name = "Three of a Kind", weight = 20, power = 5 },
				{ name = "Flush", weight = 10, power = 6.5 },
				{ name = "Full House", weight = 3, power = 8 },
				{ name = "Royal Flush", weight = 1, power = 12 },
			},
		},
		passive = {
			name = "Kinetic Charge",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Stack", stat = "damage", value = 0.07, max = 0.35, scope = "Wave" } },
				},
			},
			ascended = {
				{
					on = "Attack",
					effects = { { kind = "Stack", stat = "damage", value = 0.07, max = 0.35, scope = "Wave" } },
				},
				{
					on = "Kill",
					by = "Hit",
					label = "Card Trick",
					effects = {
						{ kind = "Strike", to = "Near", power = 0.3, cue = "CardTrick" },
					},
				},
			},
		},
		color = Color3.fromRGB(230, 70, 200),
		stats = {
			maxHp = 820,
			attack = 82,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	-- His kit (T2, 2026-12-12): a man of sand. He grows into a giant of sand for 5 s, whose fists come
	-- down on every enemy at once (`giant`), taking less damage (Guard) and drawing the enemies onto
	-- himself (Taunt); his passive lets shots pass through him.
	GravelmanHero = {
		name = "Gravelman",
		ascendedName = "Dune Titan",
		rarity = "Epic",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Sand Giant",
			kind = "SandGiant",
			shape = "None",
			power = 0,
			giant = 5,
			statuses = {
				{ effect = "Guard", to = "Self", seconds = 5, strength = 0.35 },
				{ effect = "Taunt", to = "Self", seconds = 5 },
			},
		},
		ascendedUltimate = {
			name = "Sand Giant: Dune Titan",
			kind = "DuneTitan",
			shape = "One",
			pick = "Front",
			power = 0,
			giant = 5,
			hold = "Stun",
			seconds = 1,
			statuses = {
				{ effect = "Guard", to = "Self", seconds = 5, strength = 0.35 },
				{ effect = "Taunt", to = "Self", seconds = 5 },
			},
		},
		passive = {
			name = "Sand Body",
			blocks = {
				{
					on = "Always",
					when = { attackerRanged = true },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.25 } },
				},
			},
			ascended = {
				{
					on = "Always",
					when = { attackerRanged = true },
					effects = { { kind = "Mod", stat = "damageTaken", value = -0.25 } },
				},
				{
					on = "Hit",
					when = { attackerRanged = true, chance = 0.2 },
					label = "Sandblast",
					effects = { { kind = "Status", effect = "Blind", to = "Attacker", strength = 0.2, seconds = 2 } },
				},
			},
		},
		color = Color3.fromRGB(210, 180, 110),
		stats = {
			maxHp = 1620,
			attack = 56,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 11,
			critChance = 0.08,
		},
	},
	InfinityMadRobot = {
		name = "Infinity Mad Robot",
		rarity = "Divine",
		role = "Fighter",
		origin = "Tech",
		attackEffect = "Impact",
		ultimate = {
			name = "Infinity Annihilation",
			kind = "InfinityAnnihilation",
			shape = "Random",
			hits = 6,
			power = 3,
			finisher = { pick = "Front", power = 6 },
			randomStones = INFINITY_STONES,
			statuses = { { effect = "Might", to = "Self", strength = 0.2, seconds = 6 } },
		},
		passive = {
			name = "Gem Wheel",
			blocks = {
				{
					on = "Attack",
					every = 6,
					offset = 1,
					label = "Power",
					loud = false,
					effects = { { kind = "Mod", stat = "damage", value = 0.5 } },
				},
				{
					on = "Attack",
					every = 6,
					offset = 2,
					label = "Space",
					loud = false,
					effects = { { kind = "Strike", to = "OthersInPlace", power = 0.4 } },
				},
				{
					on = "Attack",
					every = 6,
					offset = 3,
					label = "Reality",
					loud = false,
					effects = { { kind = "Status", effect = "Blind", to = "Target", strength = 0.15, seconds = 2 } },
				},
				{
					on = "Attack",
					every = 6,
					offset = 4,
					label = "Soul",
					loud = false,
					effects = { { kind = "Heal", to = "Self", share = 0.03 } },
				},
				{
					on = "Attack",
					every = 6,
					offset = 5,
					label = "Time",
					loud = false,
					effects = { { kind = "Status", effect = "Slow", to = "Target", strength = 0.15, seconds = 2 } },
				},
				{
					on = "Attack",
					every = 6,
					offset = 6,
					label = "Mind",
					loud = false,
					effects = { { kind = "Energy", to = "Self", amount = 5 } },
				},
			},
		},
		color = Color3.fromRGB(220, 60, 70),
		stats = {
			maxHp = 1680,
			attack = 102,
			attackInterval = 1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	JeanGravy = {
		name = "Jean Gravy",
		ascendedName = "Phoenix Eternal",
		rarity = "Mythic",
		role = "Support",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = {
			name = "Phoenix Force",
			kind = "PhoenixForce",
			shape = "None",
			power = 0,
			heal = 0.15,
			reviveFirst = 0.4,
			statuses = {
				{ effect = "Guard", to = "Team", strength = 0.25, seconds = 5 },
				{ effect = "Burn", to = "Screen", strength = 0.15, seconds = 5 },
			},
		},
		ascendedUltimate = {
			kind = "PhoenixEternal",
			name = "Phoenix Force: Eternal",
			shape = "Screen",
			power = 2,
			heal = 0.18,
			reviveAll = 0.3,
			cleanse = true,
			statuses = { { to = "Hit", effect = "Burn", strength = 0.15, seconds = 5 } },
		},
		passive = {
			name = "Rebirth",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "Aura", stat = "damageTaken", value = -0.2, to = "LeastHpHero" } },
				},
				{ on = "Attack", effects = { { kind = "Status", effect = "Burn", to = "Target" } } },
				{ on = "Fall", once = "Battle", effects = { { kind = "Revive", seconds = 3, share = 0.5 } } },
			},
			ascended = {
				{
					on = "Always",
					effects = { { kind = "Aura", stat = "damageTaken", value = -0.2, to = "LeastHpHero" } },
				},
				{ on = "Attack", effects = { { kind = "Status", effect = "Burn", to = "Target" } } },
				{ on = "Fall", once = "Battle", effects = { { kind = "Revive", seconds = 3, share = 0.5 } } },
				{
					on = "Revived",
					rebirthOnly = true,
					label = "Ashes",
					effects = {
						{ kind = "Heal", share = 0.2, to = "Team", cue = "Ashes" },
					},
				},
			},
		},
		color = Color3.fromRGB(240, 90, 180),
		stats = {
			maxHp = 1250,
			attack = 71,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	JobMasterHero = {
		name = "Job Master",
		ascendedName = "Grand Mimic",
		rarity = "Epic",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Copycat Combo",
			kind = "CopycatCombo",
			shape = "Sweep",
			power = 1.5,
			hits = 4,
			bounce = true,
			finisher = { pick = "Front", power = 6 },
			statuses = { { effect = "ArmorBreak", to = "Finisher", strength = 0.15, seconds = 4 } },
		},
		ascendedUltimate = { -- With no prior allied cast, use his original combo.
			name = "Mimic",
			kind = "Mimic",
			shape = "Sweep",
			power = 1.5,
			hits = 4,
			bounce = true,
			finisher = { pick = "Front", power = 6 },
			statuses = { { effect = "ArmorBreak", to = "Finisher", strength = 0.15, seconds = 4 } },
		},
		passive = {
			name = "Photographic Reflexes",
			blocks = {
				{ on = "AnyUltimate", others = true, effects = { { kind = "Empower", attacks = 2, value = 0.5 } } },
			},
			ascended = {
				{ on = "AnyUltimate", others = true, effects = { { kind = "Empower", attacks = 2, value = 0.5 } } },
				{
					on = "Hit",
					label = "Mirror Guard",
					every = 8,
					effects = {
						{ kind = "Halve" },
						{ kind = "Strike", to = "Attacker", power = 1 },
					},
				},
			},
		},
		color = Color3.fromRGB(235, 235, 240),
		stats = {
			maxHp = 1130,
			attack = 66,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.22,
		},
	},
	-- His kit (T3, 2026-12-12): nothing stops him. He charges through the whole line to the back,
	-- hitting every enemy in place and the back one hardest (finisher), and takes less damage after
	-- (Guard); his passive makes him immune to every hold and Slow.
	JuggTitan = {
		name = "Jugg Titan",
		ascendedName = "Gemforged Juggernaut",
		rarity = "Legendary",
		role = "Tank",
		origin = "Mystic",
		attackEffect = "Impact",
		ultimate = {
			name = "Unstoppable Charge",
			kind = "UnstoppableCharge",
			shape = "InPlace",
			power = 2,
			finisher = { pick = "Back", power = 4 },
			statuses = { { effect = "Guard", to = "Self", seconds = 5, strength = 0.4 } },
		},
		ascendedUltimate = {
			name = "Crimson Earthbreaker",
			kind = "CrimsonEarthbreaker",
			shape = "InPlace",
			power = 2,
			finisher = { pick = "Back", power = 4 },
			zone = { seconds = 3, slow = 0.2, eruption = 1.2 },
			statuses = { { effect = "Guard", to = "Self", seconds = 4, strength = 0.3 } },
		},
		passive = {
			name = "Unstoppable",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Immune", list = { "Stun", "Freeze", "Slow", "TimeStop" } },
						{ kind = "Stat", stat = "maxHp", value = 0.08 },
						{ kind = "Mod", stat = "damageTaken", value = -0.04 },
					},
				},
			},
			ascended = {
				{
					on = "Always",
					effects = {
						{ kind = "Immune", list = { "Stun", "Freeze", "Slow", "TimeStop" } },
						{ kind = "Stat", stat = "maxHp", value = 0.08 },
						{ kind = "Mod", stat = "damageTaken", value = -0.04 },
					},
				},
				{ on = "Resist", label = "Can't Stop Me", effects = { { kind = "Energy", to = "Self", amount = 4 } } },
			},
		},
		color = Color3.fromRGB(170, 50, 40),
		stats = {
			maxHp = 1930,
			attack = 55,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 9,
			critChance = 0.08,
		},
	},
	Magika = {
		name = "Magika",
		ascendedName = "Queen of Limbo",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Mystic",
		attackEffect = "Impact",
		ultimate = {
			name = "Limbo Step",
			kind = "LimboStep",
			shape = "One",
			pick = "MostHp",
			power = 8,
			splash = 2,
			limbo = { seconds = 2, seal = 4 },
		},
		ascendedUltimate = {
			kind = "LimboGates",
			name = "Limbo Gates",
			shape = "Random",
			power = 1.5,
			hits = 6,
			followUp = { hits = 5, power = 1.5, pick = "MostHp", pin = 1, seal = 4 },
		},
		passive = {
			name = "Stepping Discs",
			blocks = {
				{ on = "Attack", every = 5, effects = { { kind = "Strike", to = "Back", power = 1.6 } } },
			},
			ascended = {
				{
					on = "Attack",
					label = "Soul Cut",
					every = 5,
					effects = {
						{ kind = "Strike", to = "Back", power = 1.6 },
						{ kind = "Status", effect = "Seal", seconds = 1.5, to = "Struck", cue = "Seal" },
					},
				},
			},
		},
		color = Color3.fromRGB(80, 200, 255),
		stats = {
			maxHp = 1080,
			attack = 82,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.2,
		},
	},
	-- Surfs low across the whole screen on his board, blasting every enemy he passes: Slow on each one.
	MetalSurfer = {
		name = "Metal Surfer",
		ascendedName = "Herald of Worlds",
		rarity = "Mythic",
		role = "Range",
		origin = "Cosmic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Power Cosmic",
			kind = "PowerCosmic",
			shape = "Screen",
			power = 4,
			statuses = { { effect = "Slow", to = "Hit", strength = 0.3, seconds = 4 } },
		},
		ascendedUltimate = {
			kind = "CometRun",
			name = "Comet Run",
			shape = "Passes",
			hits = 3,
			power = 1.3,
			board = 1.2,
			statuses = { { effect = "Slow", to = "Hit", seconds = 3, strength = 0.25 } },
		},
		passive = {
			name = "Herald",
			blocks = {
				{
					on = "Kill",
					effects = { { kind = "Stack", stat = "damage", value = 0.05, max = 0.3, scope = "Wave" } },
				},
				{ on = "AnyKill", effects = { { kind = "Energy", to = "Self", amount = 6 } } },
			},
			ascended = {
				{
					on = "Kill",
					effects = { { kind = "Stack", stat = "damage", value = 0.05, max = 0.3, scope = "Wave" } },
				},
				{ on = "AnyKill", effects = { { kind = "Energy", to = "Self", amount = 6 } } },
				{
					on = "AnyKill",
					label = "Mark for Galactus",
					effects = {
						{
							kind = "Status",
							to = "MostHp",
							effect = "ArmorBreak",
							strength = 0.06,
							seconds = 3,
							cue = "Herald",
						},
					},
				},
			},
		},
		color = Color3.fromRGB(200, 215, 235),
		stats = {
			maxHp = 1000,
			attack = 100,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	MisterPositiveHero = {
		name = "Mister Positive",
		ascendedName = "Duality Eclipse",
		rarity = "Epic",
		role = "Fighter",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Darkforce Slash",
			kind = "DarkforceSlash",
			shape = "InPlace",
			power = 2.8,
			statuses = { { effect = "Despair", to = "Hit", strength = 0.2, seconds = 4 } },
		},
		ascendedUltimate = {
			name = "Yin and Yang",
			kind = "YinAndYang",
			shape = "Sweep",
			hits = 6,
			power = 2.3,
			evenStrike = { power = 0.5, heal = 0.06 },
			statuses = { { effect = "Despair", to = "OddHit", seconds = 3, strength = 0.2 } },
		},
		passive = {
			name = "Two Faces",
			blocks = {
				{
					on = "Crit",
					effects = { { kind = "Status", effect = "Despair", to = "Target", strength = 0.15, seconds = 2 } },
				},
				{
					on = "Always",
					when = { targetHas = { "Despair", "Weaken" } },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
			},
			ascended = {
				{
					on = "Crit",
					effects = { { kind = "Status", effect = "Despair", to = "Target", strength = 0.15, seconds = 2 } },
				},
				{
					on = "Always",
					when = { targetHas = { "Despair", "Weaken" } },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
				{
					on = "AnyKill",
					label = "Eclipse",
					when = { fallenHad = "Despair" },
					effects = { { kind = "Heal", to = "LeastHpHero", share = 0.05 } },
				},
			},
		},
		color = Color3.fromRGB(240, 240, 240),
		stats = {
			maxHp = 1130,
			attack = 69,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	Onslay = {
		name = "Onslay",
		rarity = "Divine",
		role = "Range",
		origin = "Mutant",
		attackEffect = "Projectile",
		ultimate = {
			name = "Psionic Cataclysm",
			kind = "PsionicCataclysm",
			shape = "Screen",
			power = 2.2,
			hits = 3,
			statuses = { { effect = "Despair", to = "Hit", strength = 0.2, seconds = 5 } },
		},
		passive = {
			name = "Psionic Dread",
			blocks = {
				{
					on = "Always",
					effects = { { kind = "DespairStops" }, { kind = "Stat", stat = "special", value = 0.08 } },
				},
			},
		},
		color = Color3.fromRGB(210, 60, 200),
		stats = {
			maxHp = 1220,
			attack = 147,
			attackInterval = 1.45,
			range = 32,
			moveSpeed = 10,
			critChance = 0.2,
		},
	},
	ProximaNight = {
		name = "Proxima Night",
		ascendedName = "Midnight Spear",
		rarity = "Epic",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "Starlight Spears",
			kind = "StarlightSpears",
			shape = "Passes",
			power = 1.6,
			hits = 3,
		},
		ascendedUltimate = {
			name = "Converging Spears",
			kind = "ConvergingSpears",
			shape = "Focus",
			pick = "LeastHp",
			lockTarget = true,
			power = 2.8,
			hits = 4,
			lowHp = { below = 0.3, times = 2 },
			burstPower = 1.5,
		},
		passive = {
			name = "Hunter's Spear",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Target", pick = "LeastHp" },
						{ kind = "Mod", stat = "damage", value = 0.25, when = { targetBelow = 0.5 } },
					},
				},
			},
			ascended = {
				{
					on = "Always",
					effects = {
						{ kind = "Target", pick = "LeastHp" },
						{ kind = "Mod", stat = "damage", value = 0.25, when = { targetBelow = 0.5 } },
					},
				},
				{
					on = "Kill",
					by = "Hit",
					label = "Midnight Hunt",
					effects = {
						{ kind = "Empower", attacks = 1, value = 0.5, refresh = true },
					},
				},
			},
		},
		color = Color3.fromRGB(80, 150, 255),
		stats = {
			maxHp = 1000,
			attack = 76,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.2,
		},
	},
	-- His kit (T1, 2026-12-12): a Tank that lasts by healing himself. His tail sweeps the enemies at
	-- the front and slows them, and he regenerates for a while (Regen); his passive regenerates him
	-- while he's below half HP.
	Reptile = {
		name = "Reptile",
		ascendedName = "Drakescale",
		rarity = "Rare",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Tail Sweep",
			kind = "TailSweep",
			shape = "Front",
			power = 2,
			reach = 20,
			statuses = {
				{ effect = "Slow", to = "Hit", seconds = 3, strength = 0.25 },
				{ effect = "Regen", to = "Self", seconds = 4, strength = 0.03 },
			},
		},
		-- Ascended (AT1): an acid pool under the enemy line for 4 s that burns and breaks armor, also on
		-- the enemies that walk in, while he regenerates.
		ascendedUltimate = {
			name = "Acid Mire",
			kind = "AcidMire",
			shape = "InPlace",
			power = 0.6,
			pool = { ticks = 4, every = 1, power = 0.6, effect = "ArmorBreak", strength = 0.15 },
			statuses = { { effect = "Regen", to = "Self", seconds = 4, strength = 0.03 } },
		},
		passive = {
			name = "Regrowth",
			blocks = {
				{ on = "Always", when = { selfBelow = 0.5 }, effects = { { kind = "Regen", share = 0.03 } } },
			},
			-- Ascended: the base passive and one line (docs/ASCENSION.md, A2).
			ascended = {
				{ on = "Always", when = { selfBelow = 0.5 }, effects = { { kind = "Regen", share = 0.03 } } },
				{
					on = "Hit",
					when = { chance = 0.15 },
					label = "Acid Blood",
					effects = {
						{ kind = "Status", effect = "ArmorBreak", to = "Attacker", seconds = 3, strength = 0.1 },
					},
				},
			},
		},
		color = Color3.fromRGB(70, 160, 60),
		stats = {
			maxHp = 1500,
			attack = 52,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 11,
			critChance = 0.08,
		},
	},
	-- A Wall. His kit (T1, 2026-12-12): armor and a charge. He charges through the line, stunning the
	-- front enemy, and his armor takes less damage for a while (Guard); his passive makes his first
	-- attack each wave a charge that stuns.
	RinoHero = {
		name = "Rino",
		ascendedName = "Ironhorn Colossus",
		rarity = "Rare",
		role = "Tank",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Rhino Charge",
			kind = "RhinoCharge",
			shape = "InPlace",
			power = 2.5,
			seconds = 1.5,
			hold = "Stun",
			holdTo = "FirstHit",
			statuses = { { effect = "Guard", to = "Self", seconds = 3, strength = 0.3 } },
		},
		-- Ascended (AT1, kept and bigger): the charge goes through the line and back.
		ascendedUltimate = {
			name = "Rhino Charge: Ironhorn",
			kind = "IronhornCharge",
			shape = "Passes",
			hits = 2,
			power = 1.4,
			seconds = 1.5,
			hold = "Stun",
			holdTo = "FirstHit",
			statuses = { { effect = "Guard", to = "Self", seconds = 4, strength = 0.3 } },
		},
		passive = {
			name = "Battering Ram",
			blocks = {
				{
					on = "Attack",
					first = true,
					effects = {
						{ kind = "Mod", stat = "damage", value = 1 },
						{ kind = "Status", effect = "Stun", to = "Target", seconds = 1.5 },
					},
				},
			},
			-- Ascended: the base passive and one line (docs/ASCENSION.md, A2).
			ascended = {
				{
					on = "Attack",
					first = true,
					effects = {
						{ kind = "Mod", stat = "damage", value = 1 },
						{ kind = "Status", effect = "Stun", to = "Target", seconds = 1.5 },
					},
				},
				{
					on = "Attack",
					first = true,
					label = "Gold Cracks",
					loud = false,
					effects = { { kind = "Status", effect = "ArmorBreak", to = "Target", seconds = 3, strength = 0.1 } },
				},
			},
		},
		color = Color3.fromRGB(130, 130, 140),
		stats = {
			maxHp = 1650,
			attack = 47,
			attackInterval = 1.3,
			range = 6,
			moveSpeed = 11,
			critChance = 0.08,
		},
	},
	Rowg = {
		name = "Rowg",
		ascendedName = "Power Devourer",
		rarity = "Legendary",
		role = "Fighter",
		origin = "Mutant",
		attackEffect = "Impact",
		ultimate = {
			name = "Power Drain",
			kind = "PowerDrain",
			shape = "One",
			pick = "MostHp",
			power = 8,
			heal = 0.1,
			statuses = { { effect = "Weaken", to = "Hit", strength = 0.3, seconds = 5 } },
		},
		ascendedUltimate = {
			kind = "DevouringVortex",
			name = "Devouring Vortex",
			shape = "InPlace",
			power = 1,
			pool = { ticks = 3, every = 1, power = 1, effect = "Weaken", strength = 0.25 },
			heal = 0.05,
			drain = { seconds = 6, perEnemy = 0.1 },
		},
		passive = {
			name = "Leech Touch",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "Stat", stat = "lifesteal", value = 0.2 },
						{ kind = "Mod", stat = "damage", value = 0.2, when = { targetBigger = true } },
					},
				},
			},
			ascended = {
				{
					on = "Always",
					effects = {
						{ kind = "Stat", stat = "lifesteal", value = 0.2 },
						{ kind = "Mod", stat = "damage", value = 0.2, when = { targetBigger = true } },
					},
				},
				{
					on = "Kill",
					by = "Hit",
					label = "Stolen Strength",
					effects = { { kind = "Stack", stat = "damage", value = 0.03, max = 0.15, scope = "Wave" } },
				},
			},
		},
		color = Color3.fromRGB(90, 210, 70),
		stats = {
			maxHp = 1410,
			attack = 71,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	Saber = {
		name = "Saber",
		rarity = "Secret",
		role = "Fighter",
		origin = "Skill",
		attackEffect = "Impact",
		ultimate = {
			name = "Daywalker Cross",
			kind = "DaywalkerCross",
			shape = "Passes",
			hits = 2,
			power = 3.5,
			selfHeal = 0.15,
			statuses = { { effect = "Bleed", to = "Hit", strength = 0.15, seconds = 4 } },
		},
		passive = {
			name = "Daywalker",
			blocks = {
				{
					on = "Always",
					effects = {
						{ kind = "UltimateCrits" },
						{ kind = "Stat", stat = "critDamage", value = 0.25 },
						{ kind = "Stat", stat = "lifesteal", value = 0.15 },
					},
				},
			},
		},
		color = Color3.fromRGB(210, 40, 50),
		stats = {
			maxHp = 1520,
			attack = 88,
			attackInterval = 1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.22,
		},
	},
	SentiRobot = {
		name = "Senti Robot",
		ascendedName = "Overseer Prime",
		rarity = "Mythic",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Sentinel Beam",
			kind = "SentinelBeam",
			shape = "InPlace",
			power = 5,
			statuses = {
				{ effect = "ArmorBreak", to = "Hit", strength = 0.2, seconds = 4 },
				{
					effect = "Seal",
					to = "Hit",
					seconds = 3,
				},
			},
		},
		ascendedUltimate = {
			kind = "ContainmentGrid",
			name = "Containment Grid",
			shape = "Passes",
			hits = 2,
			power = 2.8,
			field = { { effect = "Seal", seconds = 4 }, { effect = "ArmorBreak", seconds = 4, strength = 0.15 } },
		},
		passive = {
			name = "Target Lock",
			blocks = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Strike", to = "AllInPlace", power = 0.5 },
						{ kind = "Status", effect = "Seal", to = "MostHp", seconds = 2 },
					},
				},
			},
			ascended = {
				{
					on = "Attack",
					every = 4,
					effects = {
						{ kind = "Strike", to = "AllInPlace", power = 0.5 },
						{ kind = "Status", effect = "Seal", to = "MostHp", seconds = 2 },
					},
				},
				{
					on = "Always",
					when = { targetHas = { "Seal" } },
					label = "Mutant Hunter",
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
			},
		},
		color = Color3.fromRGB(220, 80, 180),
		stats = {
			maxHp = 1080,
			attack = 95,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	SkullRider = {
		name = "Skull Rider",
		ascendedName = "Hellfire Avenger",
		rarity = "Mythic",
		role = "Range",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Penance Stare",
			kind = "PenanceStare",
			shape = "One",
			pick = "MostHp",
			power = 14,
			splash = 2,
			statuses = {
				{ effect = "Burn", to = "FirstHit", strength = 0.2, seconds = 5 },
				{ effect = "Despair", to = "FirstHit", strength = 0.25, seconds = 5 },
			},
		},
		ascendedUltimate = {
			kind = "HellfireJudgment",
			name = "Hellfire Judgment",
			shape = "Random",
			hits = 10,
			power = 1.4,
			flare = 0.5,
			statuses = {
				{ to = "Screen", effect = "Burn", strength = 0.15, seconds = 5, before = true },
				{ to = "Screen", effect = "Stun", seconds = 1, before = true },
			},
		},
		passive = {
			name = "Hellfire",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.08, seconds = 4 } },
				},
				{
					on = "AnyKill",
					when = { fallenHad = "Burn" },
					effects = { { kind = "Strike", to = "AllInPlace", power = 1 } },
				},
			},
			ascended = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Burn", to = "Target", strength = 0.08, seconds = 4 } },
				},
				{
					on = "AnyKill",
					when = { fallenHad = "Burn" },
					effects = { { kind = "Strike", to = "AllInPlace", power = 1 } },
				},
				{
					on = "AllyFall",
					label = "Spirit of Vengeance",
					effects = {
						{
							kind = "Status",
							to = "Self",
							effect = "Might",
							strength = 0.25,
							seconds = 8,
							cue = "Vengeance",
						},
					},
				},
			},
		},
		color = Color3.fromRGB(255, 140, 40),
		stats = {
			maxHp = 1000,
			attack = 100,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
	StingerHero = {
		name = "Stinger",
		ascendedName = "Deathstinger",
		rarity = "Rare",
		role = "Fighter",
		origin = "Science",
		attackEffect = "Impact",
		ultimate = {
			name = "Venom Tail",
			kind = "VenomTail",
			shape = "Focus",
			pick = "MostHp",
			lockTarget = true,
			power = 2.5,
			hits = 3,
			statuses = {
				{ effect = "Poison", to = "Hit", strength = 0.02, seconds = 6 },
				{ effect = "Weaken", to = "Hit", strength = 0.25, seconds = 5 },
			},
		},
		ascendedUltimate = {
			name = "Venom Burst",
			kind = "VenomBurst",
			shape = "Focus",
			pick = "MostHp",
			lockTarget = true,
			hits = 2,
			power = 2.5,
			burstPoison = true,
			statuses = {
				{ effect = "Poison", to = "InPlace", before = true, strength = 0.02, seconds = 6 },
				{ effect = "Weaken", to = "Hit", strength = 0.25, seconds = 5 },
			},
		},
		passive = {
			name = "Neurotoxin",
			blocks = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Poison", to = "Target", strength = 0.015, seconds = 3 } },
				},
			},
			ascended = {
				{
					on = "Attack",
					effects = { { kind = "Status", effect = "Poison", to = "Target", strength = 0.015, seconds = 3 } },
				},
				{
					on = "AnyKill",
					label = "Venom Feast",
					when = { fallenHad = "Poison" },
					effects = { { kind = "Heal", to = "Self", share = 0.04 } },
				},
			},
		},
		color = Color3.fromRGB(60, 190, 80),
		stats = {
			maxHp = 1050,
			attack = 64,
			attackInterval = 1,
			range = 6,
			moveSpeed = 12,
			critChance = 0.15,
		},
	},
	SymbioteFather = {
		name = "Symbiote Father",
		rarity = "Divine",
		role = "Fighter",
		origin = "Cosmic",
		attackEffect = "Impact",
		ultimate = {
			name = "King in Black",
			kind = "KingInBlack",
			shape = "Screen",
			power = 5,
			statuses = {
				{ effect = "Blind", to = "Hit", strength = 0.35, seconds = 5 },
				{ effect = "Bleed", to = "Hit", strength = 0.08, seconds = 4 },
			},
		},
		passive = {
			name = "Hive Mind",
			blocks = {
				{
					on = "AnyKill",
					effects = {
						{ kind = "Stack", stat = "damage", value = 0.03, max = 0.15, scope = "Battle", team = true },
					},
				},
			},
		},
		color = Color3.fromRGB(170, 30, 50),
		stats = {
			maxHp = 1930,
			attack = 97,
			attackInterval = 1,
			range = 6,
			moveSpeed = 11,
			critChance = 0.15,
		},
	},
	Wung = {
		name = "Wung",
		ascendedName = "Seraph Warden",
		rarity = "Rare",
		role = "Support",
		origin = "Mystic",
		attackEffect = "Projectile",
		ultimate = {
			name = "Shield of the Seraphim",
			kind = "ShieldOfTheSeraphim",
			shape = "None",
			power = 0,
			seconds = 4,
			damageTaken = 0.8,
			cleanse = true,
			heal = 0.1,
		},
		ascendedUltimate = {
			kind = "SlingRingSanctuary",
			name = "Sling Ring Sanctuary",
			shape = "None",
			power = 0,
			sanctuary = { seconds = 2, heal = 0.2 },
			cleanse = true,
			heal = 0.05,
			statuses = { { to = "Team", effect = "Guard", strength = 0.2, seconds = 4 } },
		},
		passive = {
			name = "Ward of Kamar-Taj",
			blocks = {
				{
					on = "Timer",
					seconds = 5,
					effects = {
						{ kind = "Status", effect = "Regen", to = "LeastHpHero", strength = 0.02, seconds = 3 },
					},
				},
			},
			ascended = {
				{
					on = "Timer",
					seconds = 5,
					effects = {
						{ kind = "Status", effect = "Regen", to = "LeastHpHero", strength = 0.02, seconds = 3 },
					},
				},
				{
					on = "Timer",
					seconds = 8,
					label = "Mandala",
					effects = {
						{ kind = "Cleanse", to = "Team", count = 1, cue = "Mandala" },
					},
				},
			},
		},
		color = Color3.fromRGB(250, 170, 50),
		stats = {
			maxHp = 950,
			attack = 54,
			attackInterval = 1.1,
			range = 30,
			moveSpeed = 11,
			critChance = 0.1,
		},
	},
	ZapperHero = {
		name = "Zapper",
		ascendedName = "Quakebolt",
		rarity = "Rare",
		role = "Range",
		origin = "Tech",
		attackEffect = "Projectile",
		ultimate = {
			name = "Vibro Shockwave",
			kind = "VibroShockwave",
			shape = "InPlace",
			power = 2,
			statuses = { { effect = "Slow", to = "Hit", strength = 0.3, seconds = 3 } },
		},
		ascendedUltimate = {
			kind = "Resonance",
			name = "Resonance",
			shape = "InPlace",
			power = 1.5,
			statuses = { { effect = "Slow", to = "Hit", strength = 0.25, seconds = 4 } },
			resonance = { seconds = 4, share = 0.1 },
		},
		passive = {
			name = "Vibro Gauntlets",
			blocks = {
				{ on = "Attack", effects = { { kind = "Strike", to = "Behind", power = 0.25 } } },
			},
			ascended = {
				{ on = "Attack", effects = { { kind = "Strike", to = "Behind", power = 0.25 } } },
				{
					on = "Attack",
					label = "Aftershock",
					when = { targetHas = { "Slow" } },
					effects = { { kind = "Mod", stat = "damage", value = 0.15 } },
				},
			},
		},
		color = Color3.fromRGB(240, 190, 40),
		stats = {
			maxHp = 760,
			attack = 76,
			attackInterval = 1.2,
			range = 32,
			moveSpeed = 10,
			critChance = 0.15,
		},
	},
}

return HeroDefinitions
