--!strict
-- The guild screens' words: what happened in the log, how a guild takes members, roles, perks and boosts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = SuperheroTheme.COLORS

local GuildText = {}

GuildText.JOIN = {
	Open = { name = "OPEN", about = "ANYONE CAN JOIN", color = C.EmeraldLight },
	Request = { name = "ASK TO JOIN", about = "YOU OR AN OFFICER LETS THEM IN", color = C.AmberLight },
	Closed = { name = "INVITE ONLY", about = "ONLY PLAYERS YOU INVITE", color = C.SteelLight },
} :: { [string]: { name: string, about: string, color: Color3 } }

GuildText.ROLE = {
	Leader = C.GoldLight,
	Officer = C.CyanLight,
	Member = C.SteelLight,
} :: { [string]: Color3 }

local MONTHS = { "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC" }

-- The days from `from` to right before `to` (UTC, as the weeks go): "JAN 4 - 10", "JAN 25 - FEB 1".
function GuildText.dates(from: number, to: number): string
	local first = DateTime.fromUnixTimestamp(from):ToUniversalTime()
	local last = DateTime.fromUnixTimestamp(to - 1):ToUniversalTime()
	local month = if last.Month == first.Month then "" else `{MONTHS[last.Month]} `
	return `{MONTHS[first.Month]} {first.Day} - {month}{last.Day}`
end

-- "1ST", "2ND", "11TH".
function GuildText.place(place: number): string
	local ten = place % 100
	local ending = if ten >= 11 and ten <= 13 then "TH" else ({ "ST", "ND", "RD" })[place % 10] or "TH"
	return `{place}{ending}`
end

-- How a race ended: `row` of GuildConfig.RACE.
function GuildText.raceOver(row: number): string
	return if row == 1
		then "YOUR GUILD WON THE GUILD RACE!"
		elseif row < #GuildConfig.RACE then `YOUR GUILD CAME {GuildConfig.RACE[row].name} IN THE GUILD RACE!`
		else "THE GUILD RACE IS OVER!"
end

local LOG: { [string]: (name: string, other: string, number: string) -> string } = {
	Founded = function(name)
		return `{name} CREATED THE GUILD`
	end,
	Joined = function(name)
		return `{name} JOINED`
	end,
	Left = function(name)
		return `{name} LEFT`
	end,
	Removed = function(name, other)
		return `{other} REMOVED {name}`
	end,
	Leader = function(name)
		return `{name} IS THE LEADER NOW`
	end,
	Officer = function(name)
		return `{name} IS AN OFFICER NOW`
	end,
	Demoted = function(name)
		return `{name} IS A MEMBER AGAIN`
	end,
	Perk = function(name, other, number)
		return `{name} UPGRADED {other} TO {number}`
	end,
	Boost = function(name, other)
		return `{name} STARTED A BOOST: {other}`
	end,
	Level = function(_, _, number)
		return `THE GUILD REACHED LEVEL {number}!`
	end,
	Boss = function(name, _, number)
		return `{name} BROUGHT DOWN THE BOSS, LEVEL {number}!`
	end,
}

function GuildText.log(entry: GuildTypes.Entry): string
	local line = LOG[entry.kind]
	return if line
		then line(entry.name, entry.other or "", if entry.number then tostring(entry.number) else "")
		else entry.name
end

-- What a perk does, with %s where its number goes.
local PERKS: { [string]: string } = {
	Room = "%s MEMBER SLOTS",
	Gems = "%s GEMS FROM FIGHTS FOR EVERY MEMBER",
	Ore = "%s ORE FOR EVERY MEMBER",
	Drops = "%s GEAR DROPS FOR EVERY MEMBER",
	BossDamage = "%s DAMAGE TO THE GUILD BOSS",
	Fights = "%s BOSS FIGHTS A DAY",
}

-- A perk's bonus at `rank`: "+12%" or "+8".
function GuildText.bonus(perk: GuildConfig.Perk, rank: number): string
	local value = perk.step * rank
	return if perk.step >= 1 then `+{math.round(value)}` else `+{math.round(value * 100)}%`
end

function GuildText.perk(perk: GuildConfig.Perk, rank: number): string
	return string.format(PERKS[perk.id] or "%s", GuildText.bonus(perk, rank))
end

-- A long number short: "12.4M", "980K". Damage and HP.
function GuildText.short(value: number): string
	for _, step in { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e4, "K" } } :: { { any } } do
		local size, letter = step[1] :: number, step[2] :: string
		if value >= size then
			local shown = value / (if letter == "K" then 1e3 else size)
			return (
				string.format(if shown >= 100 or letter == "K" then "%.0f" else "%.1f", math.floor(shown * 10) / 10)
			) .. letter
		end
	end
	return SuperheroTheme.withCommas(math.floor(value))
end

return GuildText
