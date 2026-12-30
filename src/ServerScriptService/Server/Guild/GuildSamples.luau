--!strict
-- Studio only: test guilds for the stand-in store, so a playtest has a skyline and a ladder without anyone else around
-- (docs/GUILDS.md). They never reach the real stores.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildBanners = require(ReplicatedStorage.Features.Guild.GuildBanners)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local ArenaSamples = require(script.Parent.Parent.Arena.ArenaSamples)
local LeaderboardStore = require(script.Parent.Parent.Leaderboard.LeaderboardStore)
local GuildStore = require(script.Parent.GuildStore)

local GuildSamples = {}

local NAMES = {
	"Test Titans",
	"Night Watch",
	"Pixel Patrol",
	"Doom Breakers",
	"Skyline Six",
	"Iron Accord",
	"Star Wardens",
	"Test Closed",
	"Test Full",
	"Test Request",
	"Thunder Row",
	"Last Signal",
	"Cape Union",
	"Rooftop Club",
}
local FIRST_ID = 9.1e12

-- A made-up player.
function GuildSamples.person(random: Random, index: number): GuildRules.Given
	local ids: { string } = {}
	for heroId in HeroDefinitions do
		table.insert(ids, heroId)
	end
	table.sort(ids)
	return {
		person = {
			userId = FIRST_ID + index,
			name = `TEST {index}`,
			power = math.floor(500 * 1.09 ^ random:NextInteger(0, 90)),
			level = random:NextInteger(3, 60),
			icon = { heroId = ids[random:NextInteger(1, #ids)] },
		},
		valor = random:NextInteger(20, 900),
		counts = {},
		week = 0,
		signal = 0,
	}
end

-- Fills the stand-in store; returns everyone in it.
function GuildSamples.fill(store: GuildStore.Store): { GuildTypes.Person }
	local random = Random.new(11)
	local now = store.now()
	local clock = GuildRules.clock(now)
	local player = 0
	local people: { GuildTypes.Person } = {}
	local function nextPerson(): GuildRules.Given
		player += 1
		local new = GuildSamples.person(random, player)
		table.insert(people, new.person)
		return new
	end
	for index, name in NAMES do
		local founder = nextPerson()
		local guild = GuildRules.new(`Sample{index}`, name, {
			cloth = GuildBanners.COLORS[(index * 3) % #GuildBanners.COLORS + 1].id,
			emblem = GuildBanners.EMBLEMS[(index * 5) % #GuildBanners.EMBLEMS + 1],
			ink = GuildBanners.COLORS[(index * 3 + 5) % #GuildBanners.COLORS + 1].id,
		}, founder.person, now)
		guild.xp = random:NextInteger(0, 9000) * index // 2
		local size = if name == "Test Full" then GuildConfig.SLOTS else random:NextInteger(2, 26)
		for _ = 2, size do
			local new = nextPerson()
			GuildRules.join(guild, new.person, now)
			new.signal = if random:NextNumber() < 0.4 then clock.day else 0
			GuildRules.give(guild, { new }, now)
			local member = GuildRules.member(guild, new.person.userId)
			if member then
				member.seen = now - random:NextInteger(0, 5 * GuildConfig.DAY)
			end
		end
		local boss = random:NextInteger(1, 14)
		guild.boss.level = boss
		guild.boss.hp = math.floor(GuildRules.bossHp(boss) * random:NextNumber(0.1, 1))
		guild.race.dealt = math.floor(GuildRules.bossHp(boss) * random:NextNumber(0.4, 3))
		guild.join = if name == "Test Closed" then "Closed" elseif name == "Test Request" then "Request" else "Open"
		guild.leastPower = if index % 5 == 0 then 5000 else 0
		GuildStore.create(store, guild)
	end
	return people
end

-- Their player cards, for MEMBERS: a team each, without gear.
function GuildSamples.cards(people: { GuildTypes.Person }, boards: LeaderboardStore.Store)
	local random = Random.new(5)
	for _, person in people do
		local team = {}
		for _, placed in ArenaSamples.team(random, person.level).heroes do
			table.insert(team, placed.hero)
		end
		boards.backend.setCard(person.userId, {
			player = {
				userId = person.userId,
				name = person.name,
				displayName = person.name,
				level = person.level,
				power = person.power,
				bestWave = person.level * random:NextInteger(2, 9),
				raidsWon = random:NextInteger(0, 80),
				playtime = person.level * random:NextInteger(1000, 6000),
				icon = person.icon or { heroId = team[1].heroId },
				team = team,
				vip = 0,
			},
			heroes = {},
			seen = os.time(),
		})
	end
end

return GuildSamples
