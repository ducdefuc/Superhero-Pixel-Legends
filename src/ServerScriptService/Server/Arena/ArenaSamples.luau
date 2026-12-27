--!strict
-- Studio only: test players for the arena's stand-in store, so a playtest has rivals and a ladder without anyone else
-- around. They're called TEST 1, TEST 2, ... and never reach the real stores (docs/ARENA.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local ArenaStore = require(script.Parent.ArenaStore)

local ArenaSamples = {}

local COUNT = 160
local FIRST_ID = 9e12
local LAST_STEP = HeroStats.MAX_LEVEL + SummonConfig.MAX_GRADE + 1

-- Four different heroes. `step` is their level, then a grade each, then ascended.
function ArenaSamples.team(random: Random, step: number): ArenaTeams.Team
	local ids: { string } = {}
	for heroId in HeroDefinitions do
		table.insert(ids, heroId)
	end
	table.sort(ids)
	random:Shuffle(ids)
	local heroes: { ArenaTeams.Placed } = {}
	for slot = 1, TeamSlots.SIZE do
		local heroId = ids[slot]
		table.insert(heroes, {
			slot = slot,
			hero = {
				heroId = heroId,
				level = math.clamp(step, 1, HeroStats.MAX_LEVEL),
				grade = math.clamp(step - HeroStats.MAX_LEVEL, 0, SummonConfig.MAX_GRADE),
				ascended = if step >= LAST_STEP and HeroStats.canAscend(heroId) then true else nil,
				skin = nil,
				bondLevel = 1,
				emblem = nil,
				gear = {},
			},
		})
	end
	return { heroes = heroes, pet = nil }
end

-- Fills the store with test players from level 1 to the strongest there are, on every rank of this season.
function ArenaSamples.fill(store: ArenaStore.Store, season: number)
	local random = Random.new(7)
	local highest = ArenaConfig.RANKS[#ArenaConfig.RANKS].from + 400
	for index = 1, COUNT do
		local share = (index - 1) / (COUNT - 1)
		local team = ArenaSamples.team(random, math.round(1 + share * (LAST_STEP - 1)))
		local userId = FIRST_ID + index
		local points = math.floor(highest * math.clamp(share + random:NextNumber(-0.2, 0.1), 0, 1) / 5) * 5
		ArenaStore.note(store, userId, season, points, {
			userId = userId,
			name = `TEST {index}`,
			displayName = `TEST {index}`,
			level = math.round(1 + share * 60),
			icon = { heroId = team.heroes[1].hero.heroId },
			title = nil,
			season = season,
			points = points,
			team = team,
			seen = os.time(),
		})
		ArenaStore.send(store, userId, true)
		-- They're not on this server.
		store.here[userId] = nil
	end
end

return ArenaSamples
