--!strict
-- The five boss-fight bosses (docs/BOSS_FIGHTS.md): Dunphy the Duck in three parts, the other four in two.
-- They fight on the raids' engine (BattleSim: battle.raid, StagedBosses). The four are the guilds' bosses, one a week
-- (Features/Guild/GuildBoss makes their fights); Dunphy is Infinite's secret boss (Features/SecretBoss).
-- `plan` makes a fight of any of them alone, for the checks and for looking at them.
-- Their looks are SpriteSheets.enemies[id], their stats and ultimates' clocks EnemyDefinitions[id], the
-- numbers of their abilities KITS here (the texts say the same ones; tools/bosses/verify_boss_fights.luau
-- checks the rules against them).
local BattleTypes = require(script.Parent.Parent.Battle.BattleTypes)
local BossScaling = require(script.Parent.Parent.Battle.BossScaling)
local Origins = require(script.Parent.Parent.Origins.Origins)
local RaidsDefinitions = require(script.Parent.Parent.Raids.RaidsDefinitions)

-- A raid's Boss, but these five have no origin (owner, 2026-12-30): they're neutral, so no hero is Strong or Weak
-- against them, and they aren't against any hero.
export type Boss = {
	id: string,
	name: string,
	title: string,
	hero: string,
	origin: Origins.Origin?,
	background: string,
	story: string,
	tip: string,
	traitName: string,
	trait: string,
	specialName: string,
	special: string,
	twistName: string,
	twist: string,
	last: { name: string, text: string, specialName: string }?,
	event: string?,
	items: { RaidsDefinitions.Piece },
}

local BossFights = {}

-- A part's start: how long nothing hurts the boss while its name shows.
BossFights.SWITCH = 1.5
-- Against a guild a boss's HP is millions, shared by everybody. What a kit takes a share of his HP for is there a share
-- of what the team deals in this many seconds (about what a fight of its own lasts), from this second of the fight on
-- by its own damage.
BossFights.SHARED_BAR = 34
BossFights.SHARED_FROM = 5

-- Shares are of 1 (0.3 is 30%), powers multiples of the boss's attack, times seconds of the fight.
BossFights.KITS = {
	DunphyBoss = {
		-- His HP stops at each of these, and the next part starts.
		LINES = { 0.6, 0.25 },
		-- Six in the Chamber (parts 1 and 2).
		SHOTS = 6,
		SHOT_EVERY = 0.7,
		SHOT_HIT = 0.7,
		RELOAD = 3,
		RELOAD_TAKEN = 0.3,
		-- Flying South: when the rockets come down, and what they do.
		DROP_AFTER = 1.5,
		DROP_HIT = 1.6,
		DROP_BURN = 3,
		-- Duck!: the rest of the ultimate he ducks passes over him too, but nothing after DUCK_SECONDS.
		DUCK_EVERY = 7,
		DUCK_SECONDS = 2.5,
		-- Sitting Duck.
		LAST_TAKEN = 0.2,
		MARK_EVERY = 3,
		MARK_DELAY = 2,
		MARK_HIT = 2.2,
		MARK_NEAR = 0.8,
		-- Quackmageddon: its waves, seconds after the cast.
		WAVES = { 0.9, 1.7, 2.5 },
		WAVE_HIT = 0.9,
		LAST_COOLDOWN = 9,
	},
	GrandgantoBoss = {
		LINES = { 0.5 },
		-- Staring Contest.
		OPEN = 6,
		BLINK = 3,
		OPEN_CUT = 0.25,
		BLINK_TAKEN = 0.35,
		STARE_STUN = 2,
		-- Come Closer.
		GRAB_FIRST = 2,
		GRAB_EVERY = 9,
		GRAB_SECONDS = 6,
		GRAB_HITS = 10,
		SQUEEZE = 0.25,
		THROW = 1.5,
	},
	ApilfiskBoss = {
		LINES = { 0.5 },
		-- Thick Hide (all the fight).
		HIDE = 0.4,
		HIDE_OPEN = 2,
		-- Swallowed Whole.
		SWALLOW_FIRST = 3,
		SWALLOW_EVERY = 12,
		SWALLOW_SECONDS = 6,
		DIGEST = 0.03,
		INSIDE_HIT = 2.5,
	},
	DwelleranBoss = {
		LINES = { 0.5 },
		-- Soul Food.
		BITE_EVERY = 4,
		SOULS = 6,
		SOUL_CUT = 0.08,
		SOUL_CLAW = 0.08,
		SHAKE = 2,
		-- Dinner Is Served.
		DINNER = 1.6,
		DINNER_SOUL = 0.15,
		-- After Dark.
		DARK_MISS = 0.5,
		DARK_HIT = 0.4,
		LIGHT = 4,
		LIGHT_TAKEN = 0.2,
	},
	HydraBoss = {
		LINES = { 0.5 },
		-- Two More.
		HEADS = 3,
		MOST_HEADS = 6,
		HEAD_HIT = 0.36,
		CUT_AT = 0.08,
		STUMP = 3,
		-- All Together Now.
		TOGETHER = 0.36,
		TOGETHER_BURN = 4,
		-- The Immortal Head.
		LAST_HEAD_HIT = 0.44,
		REGROW_EVERY = 6,
		REGROW = 0.5,
		CHOKE_AT = 0.2,
		CHOKE = 1.5,
	},
}

-- All but Dunphy are the guilds' bosses (Features/Guild/GuildBoss), and their texts tell a guild's fight: `twist` starts
-- after WorldBossConfig.TWIST_AT seconds, which the screens say with it.
BossFights.BOSSES = {
	{
		id = "DunphyBoss",
		name = "Dunphy the Duck",
		title = "LICENSE TO BILL",
		hero = "",
		background = "ArmsFactory",
		story = "He built the armor himself, because nobody sells one with webbed boots. Do not mention soup.",
		tip = "Count his shots: he takes more damage while he reloads, and he can't duck then either. Open with a cheap ultimate so he ducks that one.",
		traitName = "Six in the Chamber",
		trait = "He fires six quick shots, 0.7x his attack each, then reloads for 3 s: no shots, and he takes 30% more damage.",
		specialName = "Flying South",
		special = "Every 11 s (first at 6 s): his rockets fly up out of sight and come down 1.5 s later: 1.6x his attack to every hero, and Burn for 3 s.",
		twistName = "Duck!",
		twist = "From 60% of his HP the next ultimate that comes at him goes over his head and does nothing. After that he needs 7 s before he can duck again. He can't duck while he reloads.",
		last = {
			name = "Sitting Duck",
			text = "From a quarter of his HP he's out of bullets and can't duck any more: he takes 20% more damage. Every 3 s a crosshair marks a hero, and 2 s later a rocket hits it for 2.2x his attack and the heroes next to it for 0.8x. Quackmageddon comes every 9 s: three waves of rockets, 0.9x his attack each, on every hero.",
			specialName = "Quackmageddon",
		},
		items = {
			{ id = "Quackmageddon", rarity = "Divine" },
			{ id = "MallardPlate", rarity = "Secret" },
			{ id = "NestEgg", rarity = "Secret" },
			{ id = "WebbedWarBoots", rarity = "Mythic" },
			{ id = "DecoyDuck", rarity = "Mythic" },
			{ id = "Quackshot", rarity = "Legendary" },
			{ id = "DownVest", rarity = "Legendary" },
			{ id = "PowerTie", rarity = "Legendary" },
		},
	},
	{
		id = "GrandgantoBoss",
		name = "Grandganto",
		title = "THE EYE THAT NEVER BLINKS",
		hero = "",
		background = "OriginDormamaMap",
		story = "It has watched this world through the cracks for a thousand years. It has notes.",
		tip = "It does blink. Keep your ultimates for those 3 seconds, and keep hitting it when it grabs somebody: that's what makes it let go.",
		traitName = "Staring Contest",
		trait = "The eye is open for 6 s, then it blinks for 3 s. Open: it takes 25% less damage, and a hero that uses its ultimate is Stunned for 2 s by the stare. Blinking: it takes 35% more damage.",
		specialName = "Arms Race",
		special = "Every 11 s rifts open under the whole team and the arms come out swinging: 1.7x its attack to every hero, and Slow (30%, 4 s).",
		twistName = "Come Closer",
		twist = "The eye stays shut: no stare, no guard. Every 9 s an arm grabs the hero with the most energy for up to 6 s: 0.25x its attack every second, then a throw for 1.5x. 10 hits on Grandganto, or another hero's ultimate, make it let go. The last hero standing is never grabbed.",
		items = {},
	},
	{
		id = "ApilfiskBoss",
		name = "Apilfisk",
		title = "THE BATTERY EATER",
		hero = "",
		background = "SkrollShip",
		story = "It swims from star to star and eats anything with a charge. It smells of every one of them.",
		tip = "Bring critical hits: one opens its hide for everybody. A hero with a strong attack does the most from the inside.",
		traitName = "Thick Hide",
		trait = "Hits that aren't critical or from an ultimate do 40% less. A critical hit opens the hide for 2 s, and everything goes through.",
		specialName = "Morning Breath",
		special = "Every 11 s it breathes out: 1.6x its attack to every hero, and it eats 15 energy from each.",
		twistName = "Swallowed Whole",
		twist = "Every 12 s it swallows the hero it's attacking for 6 s. In there nothing else can hit that hero, but it loses 3% of its max HP a second. Its attacks from the inside don't care about the hide and hit for 2.5x. The last hero standing is never swallowed.",
		items = {},
	},
	{
		id = "DwelleranBoss",
		name = "Dwelleran",
		title = "WHAT WAITS BEHIND THE GATE",
		hero = "",
		background = "TenRingsTemple",
		story = "The gate was never there to keep people out.",
		tip = "Early on, use ultimates to shake the souls loose. After dark, use them one at a time: each one lights the place up for 4 seconds.",
		traitName = "Soul Food",
		trait = "Every 4th claw bites a piece off the hero's soul, up to 6 in all. For each piece the hero deals 8% less damage and the claws hit 8% harder. Every ultimate that hits it shakes two pieces loose.",
		specialName = "Dinner Is Served",
		special = "Every 11 s jaws come out of the dark at the whole team: 1.6x its attack to every hero, and 0.15x more for each piece of soul it holds.",
		twistName = "After Dark",
		twist = "The souls fly back and the lights go out: half of the heroes' normal attacks miss, and its claws hit 40% harder. Every ultimate a hero uses lights the place up for 4 s: nothing misses, and it takes 20% more damage.",
		items = {},
	},
	{
		id = "HydraBoss",
		name = "Hydra",
		title = "CUT ONE OFF, SEE WHAT HAPPENS",
		hero = "",
		background = "MoloidKingdom",
		story = "Many heroes have beaten one of its heads. That was the problem.",
		tip = "Have an ultimate ready for when a head comes off: fire on the stump keeps it from growing two back.",
		traitName = "Two More",
		trait = "Three heads, each breathing fire at a different hero for 0.36x its attack. Hurt it enough and one comes off, and 3 s later two grow back, up to 6 in all. An ultimate that hits it in those 3 s burns the stump: only one grows back.",
		specialName = "All Together Now",
		special = "Every 11 s every head breathes at once: 0.36x its attack for each head to every hero, and Burn for 4 s.",
		twistName = "The Immortal Head",
		twist = "No more heads come off, and they breathe for 0.44x. Every 6 s it grows a Shield of half of the damage it took in that time. If your team hit clearly harder than usual, it chokes on it instead: no Shield, and Stunned for 1.5 s.",
		items = {},
	},
} :: { Boss }

-- Every boss that fights on the raids' engine: the raids' own, the events' and these five.
BossFights.byId = table.clone(RaidsDefinitions.byId :: any) :: { [string]: Boss }
for _, boss in BossFights.BOSSES do
	BossFights.byId[boss.id] = boss
end

-- How strong each is, as multiples of its stats at 30,000 power (BossScaling). The guilds' four are a first guess,
-- measured with tools/bosses/boss_fights_balance.luau to be about as hard as a raid on Normal at its power.
-- Dunphy is the secret boss and harder (tools/bosses/secret_boss_balance.luau): on AUTO a team with a tank and a healer
-- beats him, one without a healer mostly loses, until his attack stops growing (SecretBoss.STRONGEST).
BossFights.POWER = 40000
BossFights.SCALE = {
	DunphyBoss = { hp = 84, attack = 50 },
	GrandgantoBoss = { hp = 54, attack = 45 },
	ApilfiskBoss = { hp = 54, attack = 45 },
	DwelleranBoss = { hp = 58, attack = 50 },
	HydraBoss = { hp = 54, attack = 45 },
} :: { [string]: { hp: number, attack: number } }

-- A fight with one of the five at a team's power: the boss alone.
function BossFights.plan(id: string, power: number?): BattleTypes.StagePlan
	local scale = BossFights.SCALE[id]
	local hp, attack = BossScaling.forPower(power or BossFights.POWER, scale.hp, scale.attack)
	return {
		key = "Raid",
		raidBoss = id,
		difficulty = "Normal",
		rounds = { { id } },
		hpScale = hp,
		attackScale = attack,
	}
end

return BossFights
