--!strict
-- What one AUTO RECRUIT run has given, hero by hero, so a run of thousands stays small: the plate over the
-- RECRUIT portal shows the best of it (Client/Summon/AutoChip) and a tap lists it all (AutoResults).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)

type SummonResult = SummonTypes.SummonResult

-- One hero's recruits in the run.
export type Entry = {
	heroId: string,
	count: number,
	-- They joined the collection in this run.
	new: boolean,
	-- The grade they reached in it, 0 without one.
	grade: number,
	-- Mythic tokens they gave.
	tokens: number,
	-- Sealed in the BAG (Secret and Divine).
	items: number,
}

export type Tally = {
	total: number,
	heroes: { [string]: Entry },
	-- How many of each of KINDS came.
	counts: { [string]: number },
	-- The gems its duplicates at the top grade gave back.
	gems: number,
}

-- What a summary names, best first: one of them, and more.
local KINDS = {
	{ id = "Divine", one = "DIVINE", more = "DIVINE" },
	{ id = "Secret", one = "SECRET", more = "SECRET" },
	{ id = "Mythic", one = "MYTHIC", more = "MYTHIC" },
	{ id = "New", one = "NEW", more = "NEW" },
	{ id = "Grade", one = "GRADE UP", more = "GRADES UP" },
	{ id = "Token", one = "TOKEN", more = "TOKENS" },
}

local AutoTally = {}

function AutoTally.new(): Tally
	return { total = 0, heroes = {}, counts = {}, gems = 0 }
end

-- Adds one recruit's results.
function AutoTally.add(tally: Tally, results: { SummonResult })
	local counts = tally.counts
	tally.total += #results
	for _, result in results do
		local rarity = HeroDefinitions[result.heroId].rarity
		counts[rarity] = (counts[rarity] or 0) + 1
		counts[result.outcome] = (counts[result.outcome] or 0) + 1
		tally.gems += result.gems or 0
		local entry = tally.heroes[result.heroId]
		if entry == nil then
			entry = { heroId = result.heroId, count = 0, new = false, grade = 0, tokens = 0, items = 0 }
			tally.heroes[result.heroId] = entry
		end
		entry.count += 1
		if result.outcome == "New" then
			entry.new = true
		elseif result.outcome == "Grade" then
			entry.grade = math.max(entry.grade, result.grade)
		elseif result.outcome == "Token" then
			entry.tokens += 1
		elseif result.outcome == "Item" then
			entry.items += 1
		end
	end
end

-- Whether `a` is the better pull: the rarer hero, then a new one, then one that gave something.
local function better(a: Entry, b: Entry): boolean
	local heroA, heroB = HeroDefinitions[a.heroId], HeroDefinitions[b.heroId]
	local rankA = table.find(SummonConfig.RARITY_ORDER, heroA.rarity) or 0
	local rankB = table.find(SummonConfig.RARITY_ORDER, heroB.rarity) or 0
	if rankA ~= rankB then
		return rankA > rankB
	elseif a.new ~= b.new then
		return a.new
	end
	local gaveA, gaveB = a.grade > 0 or a.tokens > 0, b.grade > 0 or b.tokens > 0
	if gaveA ~= gaveB then
		return gaveA
	elseif heroA.name ~= heroB.name then
		return heroA.name < heroB.name
	end
	return a.heroId < b.heroId
end

-- Every hero of the run, best first.
function AutoTally.sorted(tally: Tally): { Entry }
	local entries = {}
	for _, entry in tally.heroes do
		table.insert(entries, entry)
	end
	table.sort(entries, better)
	return entries
end

-- The best pull, nil before the first.
function AutoTally.best(tally: Tally): Entry?
	local best: Entry? = nil
	for _, entry in tally.heroes do
		if best == nil or better(entry, best) then
			best = entry
		end
	end
	return best
end

-- What a hero's recruits came to: the outcome that colors its strip, and the strip's words.
function AutoTally.outcome(entry: Entry): (SummonTypes.Outcome, string)
	local tokens = `{entry.tokens} TOKEN{if entry.tokens == 1 then "" else "S"}`
	if entry.items > 0 then
		return "Item", "IN BAG"
	elseif entry.new then
		return "New", if entry.grade > 0 then `NEW! +{entry.grade}` else "NEW HERO!"
	elseif entry.tokens > 0 then
		return "Token", if entry.grade > 0 then `+{entry.grade}, {tokens}` else `+{tokens}`
	elseif entry.grade > 0 then
		return "Grade", `GRADE +{entry.grade}`
	end
	return "Maxed", "MAXED"
end

-- The run in one line: "1,250 RECRUITED • 2 MYTHIC • 1 NEW • +640 GEMS".
function AutoTally.summary(tally: Tally, withCommas: (number) -> string): string
	local parts = { `{withCommas(tally.total)} RECRUITED` }
	for _, kind in KINDS do
		local count = tally.counts[kind.id] or 0
		if count > 0 then
			table.insert(parts, `{withCommas(count)} {if count == 1 then kind.one else kind.more}`)
		end
	end
	if tally.gems > 0 then
		table.insert(parts, `+{withCommas(tally.gems)} GEMS`)
	end
	return table.concat(parts, " • ")
end

return AutoTally
