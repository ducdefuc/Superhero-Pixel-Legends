--!strict
-- The status effects: one shared system for every buff and debuff a fighter can have (docs/PLAN.md,
-- "Status effects"). Ultimates, pets, and later passives and gear all give the same ones, and the
-- battle (BattleSim) applies the rules:
--
-- - Different effects stack. The same effect doesn't: a new one starts its timer over (never
--   shorter than what's left) and keeps the stronger of the two.
-- - Bosses can't be held (docs/KIT_PLAN.md, "Bosses can't be held"): a Freeze, Stun or Time stop on
--   one pushes its special back by as long instead (never past one full cooldown), and the screen
--   shows RESIST. Time stop's extra damage taken still lands. Elites can be held.
-- - Despair on an enemy (enemies have no energy) makes its special charge at half speed
--   (DESPAIR_SPECIAL_RATE).
-- - Burn, Poison, Bleed and Regen work once a second (TICK), the first time a second after they
--   start. Nothing dodges, soaks or doubles that damage, but what changes the damage a fighter
--   takes (Guard, Armor break, defense...) counts.
-- - A fighter that falls loses its effects, and a cleared wave ends the heroes' debuffs.
--
-- The numbers below are the usual strength, from the owner's prototype (Shield's size is Claude's
-- proposal); a hero or item can give a stronger one.

export type Effect =
	"Burn"
	| "Poison"
	| "Bleed"
	| "Freeze"
	| "Stun"
	| "Slow"
	| "Weaken"
	| "ArmorBreak"
	| "Confuse"
	| "Blind"
	| "Seal"
	| "Despair"
	| "Moonless"
	| "Hex"
	| "Flattened"
	| "TimeStop"
	| "Shield"
	| "Regen"
	| "Haste"
	| "Might"
	| "Guard"
	| "Taunt"
	| "Undying"
	| "Reflect"

export type Definition = {
	-- As the screen shows it.
	name: string,
	buff: boolean,
	-- How long it lasts.
	seconds: number,
	-- What `strength` means is in `text`: a share (0.25 is 25%). 0 for effects without one.
	strength: number,
	-- What it does, for the Help menu and the hero details. {strength} is filled in as a percent.
	text: string,
	-- The same in a few words, for a line that lists effects (an ultimate's text).
	brief: string,
	-- Its color: its icon's, and the color of the damage or healing it does.
	color: Color3,
}

local StatusEffects = {
	-- Seconds between two ticks of Burn, Poison, Bleed and Regen.
	TICK = 1,
	-- How fast an enemy's special charges while it's in Despair.
	DESPAIR_SPECIAL_RATE = 0.5,
	-- Poison loses at most this many times the caster's attack in one tick.
	POISON_CAP = 0.6,
	-- The order icons show in over the HP bar (debuffs first) and the Help menu lists them in.
	ORDER = {
		"Burn",
		"Poison",
		"Bleed",
		"Freeze",
		"Stun",
		"TimeStop",
		"Slow",
		"Weaken",
		"ArmorBreak",
		"Confuse",
		"Blind",
		"Seal",
		"Despair",
		"Moonless",
		"Hex",
		"Flattened",
		"Shield",
		"Regen",
		"Haste",
		"Might",
		"Guard",
		"Taunt",
		"Undying",
		"Reflect",
	} :: { Effect },
	DEFINITIONS = {
		Burn = {
			name = "Burn",
			buff = false,
			seconds = 5,
			strength = 0.05,
			text = "Takes {strength} of the caster's attack as fire damage every second",
			brief = "{strength} of attack a second",
			color = Color3.fromRGB(255, 140, 40),
		},
		Poison = {
			name = "Poison",
			buff = false,
			seconds = 6,
			strength = 0.01,
			text = "Loses {strength} of its max HP every second (at most 60% of the caster's attack a tick)",
			brief = "{strength} of max HP a second",
			color = Color3.fromRGB(120, 230, 70),
		},
		Bleed = {
			name = "Bleed",
			buff = false,
			seconds = 4,
			strength = 0.08,
			text = "Takes {strength} of the caster's attack every second",
			brief = "{strength} of attack a second",
			color = Color3.fromRGB(220, 30, 50),
		},
		Freeze = {
			name = "Freeze",
			buff = false,
			seconds = 1.5,
			strength = 0,
			text = "Frozen solid, can't act. A boss resists: its special comes later instead",
			brief = "can't act",
			color = Color3.fromRGB(140, 220, 255),
		},
		Stun = {
			name = "Stun",
			buff = false,
			seconds = 1,
			strength = 0,
			text = "Can't act. A boss resists: its special comes later instead",
			brief = "can't act",
			color = Color3.fromRGB(255, 220, 60),
		},
		Slow = {
			name = "Slow",
			buff = false,
			seconds = 4,
			strength = 0.4,
			text = "Attacks {strength} slower",
			brief = "{strength} slower attacks",
			color = Color3.fromRGB(150, 120, 220),
		},
		Weaken = {
			name = "Weaken",
			buff = false,
			seconds = 5,
			strength = 0.25,
			text = "Deals {strength} less damage",
			brief = "{strength} less damage",
			color = Color3.fromRGB(170, 170, 190),
		},
		ArmorBreak = {
			name = "Armor break",
			buff = false,
			seconds = 5,
			strength = 0.2,
			text = "Takes {strength} more damage",
			brief = "{strength} more damage taken",
			color = Color3.fromRGB(235, 110, 70),
		},
		Confuse = {
			name = "Confuse",
			buff = false,
			seconds = 4,
			strength = 0.3,
			text = "Redirects {strength} of normal attacks to a neighboring enemy",
			brief = "redirects {strength} of attacks",
			color = Color3.fromRGB(57, 201, 138),
		},
		Blind = {
			name = "Blind",
			buff = false,
			seconds = 4,
			strength = 0.5,
			text = "Misses {strength} of its normal attacks",
			brief = "misses {strength} of attacks",
			color = Color3.fromRGB(120, 120, 140),
		},
		Seal = {
			name = "Seal",
			buff = false,
			seconds = 4,
			strength = 0,
			text = "Can't gain energy or use its special",
			brief = "no energy or special",
			color = Color3.fromRGB(255, 200, 60),
		},
		Despair = {
			name = "Despair",
			buff = false,
			seconds = 6,
			strength = 0.25,
			text = "Deals {strength} less damage and can't gain energy (an enemy's special charges at half speed)",
			brief = "{strength} less damage, no energy",
			color = Color3.fromRGB(110, 120, 200),
		},
		Moonless = {
			name = "Moonless",
			buff = false,
			seconds = 6,
			strength = 0.2,
			text = "Takes {strength} more damage and can't be healed",
			brief = "no healing, {strength} more damage taken",
			color = Color3.fromRGB(150, 70, 220),
		},
		-- Dr Demise's Doom's Dominion (docs/RAIDS.md, RD4).
		Hex = {
			name = "Hex",
			buff = false,
			seconds = 5,
			strength = 0.5,
			text = "Healing and Shields it gets are cut by {strength}",
			brief = "{strength} less healing and Shields",
			color = Color3.fromRGB(110, 230, 120),
		},
		Flattened = {
			name = "Flattened",
			buff = false,
			seconds = 6,
			strength = 0.2,
			text = "Pressed flat into a drawing: takes {strength} more damage and attacks {strength} slower",
			brief = "{strength} more damage taken, {strength} slower attacks",
			color = Color3.fromRGB(240, 220, 160),
		},
		TimeStop = {
			name = "Time stop",
			buff = false,
			seconds = 5,
			strength = 0.2,
			text = "Can't act and takes {strength} more damage. A boss still takes the damage, and its special comes later",
			brief = "can't act, {strength} more damage taken",
			color = Color3.fromRGB(110, 230, 220),
		},
		Shield = {
			name = "Shield",
			buff = true,
			seconds = 10,
			strength = 0.2,
			text = "A barrier of {strength} of its max HP soaks up damage before HP",
			brief = "soaks {strength} of max HP",
			color = Color3.fromRGB(90, 190, 255),
		},
		Regen = {
			name = "Regen",
			buff = true,
			seconds = 4,
			strength = 0.03,
			text = "Heals {strength} of its max HP every second",
			brief = "heals {strength} of max HP a second",
			color = Color3.fromRGB(90, 240, 130),
		},
		Haste = {
			name = "Haste",
			buff = true,
			seconds = 5,
			strength = 0.3,
			text = "Attacks {strength} faster",
			brief = "{strength} faster attacks",
			color = Color3.fromRGB(80, 230, 255),
		},
		Might = {
			name = "Might",
			buff = true,
			seconds = 5,
			strength = 0.25,
			text = "Deals {strength} more damage",
			brief = "{strength} more damage",
			color = Color3.fromRGB(255, 90, 70),
		},
		Guard = {
			name = "Guard",
			buff = true,
			seconds = 5,
			strength = 0.3,
			text = "Takes {strength} less damage",
			brief = "{strength} less damage taken",
			color = Color3.fromRGB(200, 215, 240),
		},
		Taunt = {
			name = "Taunt",
			buff = true,
			seconds = 5,
			strength = 0,
			text = "Every enemy has to attack this fighter",
			brief = "enemies have to attack them",
			color = Color3.fromRGB(255, 70, 70),
		},
		Undying = {
			name = "Undying",
			buff = true,
			seconds = 3,
			strength = 0,
			text = "HP can't drop below 1",
			brief = "can't drop below 1 HP",
			color = Color3.fromRGB(255, 225, 110),
		},
		Reflect = {
			name = "Reflect",
			buff = true,
			seconds = 5,
			strength = 0.3,
			text = "Sends {strength} of the damage it takes back at the attacker",
			brief = "sends back {strength} of damage taken",
			color = Color3.fromRGB(220, 130, 255),
		},
	} :: { [Effect]: Definition },
	-- Effects the fighter can't act under (no moving, no attacking, no ultimate).
	HOLDS = { Freeze = true, Stun = true, TimeStop = true } :: { [Effect]: boolean },
}

-- Whether `name` is one of the effects.
function StatusEffects.isEffect(name: unknown): boolean
	return typeof(name) == "string" and (StatusEffects.DEFINITIONS :: any)[name] ~= nil
end

-- What the effect does at this strength (its usual one if left out), for the menus.
local function fill(text: string, effect: Effect, strength: number?): string
	local share = math.round((strength or StatusEffects.DEFINITIONS[effect].strength) * 1000) / 10
	local percent = if share == math.floor(share) then `{math.floor(share)}%` else `{share}%`
	-- A function, since "%" means something in a replacement string.
	return (string.gsub(text, "{strength}", function(): string
		return percent
	end))
end

function StatusEffects.describe(effect: Effect, strength: number?): string
	return fill(StatusEffects.DEFINITIONS[effect].text, effect, strength)
end

-- What it does in a few words ("20% more damage taken"), with this strength or its usual one.
function StatusEffects.brief(effect: Effect, strength: number?, onEnemy: boolean?): string
	if onEnemy and effect == "Despair" then
		return fill("{strength} less damage, specials charge at half speed", effect, strength)
	end
	return fill(StatusEffects.DEFINITIONS[effect].brief, effect, strength)
end

return StatusEffects
