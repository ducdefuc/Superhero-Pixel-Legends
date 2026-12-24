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
	-- What it does without numbers, for the tip a tap on its name opens (StatusTip): the text the
	-- name is in gives the numbers.
	tip: string,
	-- Its color: its icon's, the color of the damage or healing it does, and the color of its name in
	-- the menus' text (StatusEffects.richText). Each one reads on the navy panels and stands apart
	-- from the others and from white (owner, 2026-12-18).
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
			tip = "Takes fire damage every second: a share of the caster's attack.",
			color = Color3.fromRGB(255, 140, 40),
		},
		Poison = {
			name = "Poison",
			buff = false,
			seconds = 6,
			strength = 0.01,
			text = "Loses {strength} of its max HP every second (at most 60% of the caster's attack a tick)",
			brief = "{strength} of max HP a second",
			tip = "Loses a share of its max HP every second (at most 60% of the caster's attack each time).",
			color = Color3.fromRGB(175, 230, 40),
		},
		-- Players see "Wither" (owner, 2026-12-24: no blood in the game); the old look is in stash/blood.
		Bleed = {
			name = "Wither",
			buff = false,
			seconds = 4,
			strength = 0.08,
			text = "Takes {strength} of the caster's attack every second",
			brief = "{strength} of attack a second",
			tip = "Takes damage every second: a share of the caster's attack.",
			color = Color3.fromRGB(178, 120, 40),
		},
		Freeze = {
			name = "Freeze",
			buff = false,
			seconds = 1.5,
			strength = 0,
			text = "Frozen solid, can't act. A boss resists: its special comes later instead",
			brief = "can't act",
			tip = "Frozen solid: can't attack or use its special. A boss resists: its special comes later instead.",
			color = Color3.fromRGB(175, 235, 255),
		},
		Stun = {
			name = "Stun",
			buff = false,
			seconds = 1,
			strength = 0,
			text = "Can't act. A boss resists: its special comes later instead",
			brief = "can't act",
			tip = "Can't attack or use its special. A boss resists: its special comes later instead.",
			color = Color3.fromRGB(255, 230, 60),
		},
		Slow = {
			name = "Slow",
			buff = false,
			seconds = 4,
			strength = 0.4,
			text = "Attacks {strength} slower",
			brief = "{strength} slower attacks",
			tip = "Attacks slower.",
			color = Color3.fromRGB(175, 140, 255),
		},
		Weaken = {
			name = "Weaken",
			buff = false,
			seconds = 5,
			strength = 0.25,
			text = "Deals {strength} less damage",
			brief = "{strength} less damage",
			tip = "Deals less damage.",
			color = Color3.fromRGB(170, 160, 125),
		},
		ArmorBreak = {
			name = "Armor break",
			buff = false,
			seconds = 5,
			strength = 0.2,
			text = "Takes {strength} more damage",
			brief = "{strength} more damage taken",
			tip = "Takes more damage.",
			color = Color3.fromRGB(255, 170, 130),
		},
		Confuse = {
			name = "Confuse",
			buff = false,
			seconds = 4,
			strength = 0.3,
			text = "Redirects {strength} of normal attacks to a neighboring enemy",
			brief = "redirects {strength} of attacks",
			tip = "Some of its normal attacks hit the nearest fighter on its own side instead (alone, it just misses).",
			color = Color3.fromRGB(255, 100, 215),
		},
		Blind = {
			name = "Blind",
			buff = false,
			seconds = 4,
			strength = 0.5,
			text = "Misses {strength} of its normal attacks",
			brief = "misses {strength} of attacks",
			tip = "Misses some of its normal attacks.",
			color = Color3.fromRGB(130, 140, 170),
		},
		Seal = {
			name = "Seal",
			buff = false,
			seconds = 4,
			strength = 0,
			text = "Can't gain energy or use its special",
			brief = "no energy or special",
			tip = "Can't gain energy or use its special.",
			color = Color3.fromRGB(255, 185, 40),
		},
		Despair = {
			name = "Despair",
			buff = false,
			seconds = 6,
			strength = 0.25,
			text = "Deals {strength} less damage and can't gain energy (an enemy's special charges at half speed)",
			brief = "{strength} less damage, no energy",
			tip = "Deals less damage and can't gain energy. An enemy's special charges at half speed.",
			color = Color3.fromRGB(105, 120, 250),
		},
		Moonless = {
			name = "Moonless",
			buff = false,
			seconds = 6,
			strength = 0.2,
			text = "Takes {strength} more damage and can't be healed",
			brief = "no healing, {strength} more damage taken",
			tip = "Takes more damage and can't be healed.",
			color = Color3.fromRGB(165, 80, 245),
		},
		-- Dr Demise's Doom's Dominion (docs/RAIDS.md, RD4).
		Hex = {
			name = "Hex",
			buff = false,
			seconds = 5,
			strength = 0.5,
			text = "Healing and Shields it gets are cut by {strength}",
			brief = "{strength} less healing and Shields",
			tip = "Healing and Shields it gets are weaker.",
			color = Color3.fromRGB(40, 195, 100),
		},
		Flattened = {
			name = "Flattened",
			buff = false,
			seconds = 6,
			strength = 0.2,
			text = "Pressed flat into a drawing: takes {strength} more damage and attacks {strength} slower",
			brief = "{strength} more damage taken, {strength} slower attacks",
			tip = "Pressed flat into a drawing: takes more damage and attacks slower.",
			color = Color3.fromRGB(225, 195, 150),
		},
		TimeStop = {
			name = "Time stop",
			buff = false,
			seconds = 5,
			strength = 0.2,
			text = "Can't act and takes {strength} more damage. A boss still takes the damage, and its special comes later",
			brief = "can't act, {strength} more damage taken",
			tip = "Can't act and takes more damage. A boss still takes the damage, and its special comes later.",
			color = Color3.fromRGB(60, 235, 210),
		},
		Shield = {
			name = "Shield",
			buff = true,
			seconds = 10,
			strength = 0.2,
			text = "A barrier of {strength} of its max HP soaks up damage before HP",
			brief = "soaks {strength} of max HP",
			tip = "A barrier that soaks up damage before HP.",
			color = Color3.fromRGB(60, 160, 255),
		},
		Regen = {
			name = "Regen",
			buff = true,
			seconds = 4,
			strength = 0.03,
			text = "Heals {strength} of its max HP every second",
			brief = "heals {strength} of max HP a second",
			tip = "Heals a share of its max HP every second.",
			color = Color3.fromRGB(120, 250, 150),
		},
		Haste = {
			name = "Haste",
			buff = true,
			seconds = 5,
			strength = 0.3,
			text = "Attacks {strength} faster",
			brief = "{strength} faster attacks",
			tip = "Attacks faster.",
			color = Color3.fromRGB(40, 215, 255),
		},
		Might = {
			name = "Might",
			buff = true,
			seconds = 5,
			strength = 0.25,
			text = "Deals {strength} more damage",
			brief = "{strength} more damage",
			tip = "Deals more damage.",
			color = Color3.fromRGB(255, 100, 45),
		},
		Guard = {
			name = "Guard",
			buff = true,
			seconds = 5,
			strength = 0.3,
			text = "Takes {strength} less damage",
			brief = "{strength} less damage taken",
			tip = "Takes less damage.",
			color = Color3.fromRGB(175, 198, 240),
		},
		Taunt = {
			name = "Taunt",
			buff = true,
			seconds = 5,
			strength = 0,
			text = "Every enemy has to attack this fighter",
			brief = "enemies have to attack them",
			tip = "Every enemy has to attack this fighter.",
			color = Color3.fromRGB(255, 95, 125),
		},
		Undying = {
			name = "Undying",
			buff = true,
			seconds = 3,
			strength = 0,
			text = "HP can't drop below 1",
			brief = "can't drop below 1 HP",
			tip = "HP can't drop below 1.",
			color = Color3.fromRGB(255, 245, 170),
		},
		Reflect = {
			name = "Reflect",
			buff = true,
			seconds = 5,
			strength = 0.3,
			text = "Sends {strength} of the damage it takes back at the attacker",
			brief = "sends back {strength} of damage taken",
			tip = "Sends a share of the damage it takes back at the attacker.",
			color = Color3.fromRGB(235, 155, 255),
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

-- The effect's color as RichText writes it: "#FF8C28".
function StatusEffects.hex(effect: Effect): string
	local color = StatusEffects.DEFINITIONS[effect].color
	return string.format(
		"#%02X%02X%02X",
		math.round(color.R * 255),
		math.round(color.G * 255),
		math.round(color.B * 255)
	)
end

-- The words that name each effect in a text: its name and the forms a sentence bends it into
-- ("Stunned", "Burns"). Only a capitalized word counts (or one all in capitals), so a plain word
-- stays plain: "the ground burns" isn't Burn, "every hero Burns" is. Text that names an effect writes
-- it this way (docs/PLAN.md, "Status colors").
local FORMS: { [Effect]: { string } } = {
	Burn = { "Burn", "Burns", "Burning", "Burned" },
	Poison = { "Poison", "Poisons", "Poisoned", "Poisoning" },
	Bleed = { "Wither", "Withers", "Withering", "Withered" },
	Freeze = { "Freeze", "Freezes", "Frozen", "Freezing" },
	Stun = { "Stun", "Stuns", "Stunned", "Stunning" },
	Slow = { "Slow", "Slows", "Slowed", "Slowing" },
	Weaken = { "Weaken", "Weakens", "Weakened" },
	ArmorBreak = { "Armor break", "Armor Break", "Armor-broken", "Armor broken" },
	Confuse = { "Confuse", "Confuses", "Confused" },
	Blind = { "Blind", "Blinds", "Blinded" },
	Seal = { "Seal", "Seals", "Sealed" },
	Despair = { "Despair", "Despairs", "Despairing" },
	Moonless = { "Moonless" },
	Hex = { "Hex", "Hexes", "Hexed", "Hexing" },
	Flattened = { "Flattened", "Flatten", "Flattens" },
	TimeStop = { "Time stop", "Time Stop", "Time stopped", "Time-stopped" },
	Shield = { "Shield", "Shields", "Shielded" },
	Regen = { "Regen" },
	Haste = { "Haste", "Hastes", "Hasted" },
	Might = { "Might" },
	Guard = { "Guard", "Guards", "Guarded" },
	Taunt = { "Taunt", "Taunts", "Taunted", "Taunting" },
	Undying = { "Undying" },
	Reflect = { "Reflect", "Reflects", "Reflected", "Reflecting" },
}

type Form = { word: string, hex: string, effect: Effect }

-- Every form, by its first letter, longest first (so "Burning" wins over "Burn").
local formsByLetter: { [string]: { Form } } = {}
local seen: { [string]: boolean } = {}
for _, effect in StatusEffects.ORDER do
	local hex = StatusEffects.hex(effect)
	for _, form in FORMS[effect] do
		for _, word in { form, string.upper(form) } do
			if not seen[word] then
				seen[word] = true
				local letter = string.sub(word, 1, 1)
				local list = formsByLetter[letter] or {}
				formsByLetter[letter] = list
				table.insert(list, { word = word, hex = hex, effect = effect })
			end
		end
	end
end
for _, list in formsByLetter do
	table.sort(list, function(a, b)
		return #a.word > #b.word
	end)
end

-- The effect a word at `at` in `text` names, if any: its form there (the word, its color, the effect).
local function formAt(text: string, at: number): Form?
	local list = formsByLetter[string.sub(text, at, at)]
	if list == nil then
		return nil
	end
	for _, form in list do
		local word = form.word
		if string.sub(text, at, at + #word - 1) == word and not string.find(text, "^%w", at + #word) then
			return form
		end
	end
	return nil
end

-- `text` as RichText, with every effect it names in that effect's color ("<font color=...>Burn</font>"),
-- in capitals if `upper` (outside the tags). Tags already in the text stay as they are, and a name
-- already inside a <font> keeps that color. A stray <, > or & is escaped. The label needs RichText.
function StatusEffects.richText(text: string, upper: boolean?): string
	local out: { string } = {}
	local fonts = 0
	local at = 1
	local length = #text
	while at <= length do
		local char = string.sub(text, at, at)
		local tag = if char == "<" then string.match(text, "^</?%a[^<>]*>", at) else nil
		local entity = if char == "&" then string.match(text, "^&#?%w+;", at) else nil
		if tag then
			if string.match(tag, "^<font[%s>]") then
				fonts += 1
			elseif tag == "</font>" then
				fonts = math.max(fonts - 1, 0)
			end
			table.insert(out, tag)
			at += #tag
		elseif entity then
			table.insert(out, entity)
			at += #entity
		elseif char == "<" or char == ">" or char == "&" then
			table.insert(out, if char == "<" then "&lt;" elseif char == ">" then "&gt;" else "&amp;")
			at += 1
		elseif string.find(char, "%w") then
			-- A whole word (or a name of two words) at once.
			local form = if fonts == 0 then formAt(text, at) else nil
			local word: string
			if form then
				word = form.word
				local shown = if upper then string.upper(word) else word
				table.insert(out, `<font color="{form.hex}">{shown}</font>`)
			else
				word = string.match(text, "^%w+", at) :: string
				table.insert(out, if upper then string.upper(word) else word)
			end
			at += #word
		else
			table.insert(out, char)
			at += 1
		end
	end
	return table.concat(out)
end

export type Found = { effect: Effect, first: number, last: number }

-- Every effect plain `text` (a label's ContentText) names and where: the same words richText colors,
-- for the tip a tap on one opens (StatusTip).
function StatusEffects.find(text: string): { Found }
	local found: { Found } = {}
	local at = 1
	while true do
		local first = string.find(text, "%w", at)
		if first == nil then
			break
		end
		local form = formAt(text, first)
		local word = if form then form.word else string.match(text, "^%w+", first) :: string
		if form then
			table.insert(found, { effect = form.effect, first = first, last = first + #word - 1 })
		end
		at = first + #word
	end
	return found
end

-- Plain `text` made safe for a RichText label next to richText's (a name with "&" in it), with no
-- colors: <, > and & escaped.
function StatusEffects.escape(text: string): string
	return (string.gsub(text, "[<>&]", { ["<"] = "&lt;", [">"] = "&gt;", ["&"] = "&amp;" }))
end

return StatusEffects
