--!strict
-- What a guild is made of (docs/GUILDS.md). The Guild is the shared record every server changes through GuildRules;
-- Card, Detail and View are what the screens get of it. A player's own part is PlayerDataTypes.GuildSave.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local GuildBanners = require(script.Parent.GuildBanners)
local GuildConfig = require(script.Parent.GuildConfig)

type CardIcon = PlayerDataTypes.CardIcon

export type Banner = GuildBanners.Banner
export type Role = GuildConfig.Role
export type Join = GuildConfig.Join

-- A player as their server knows them now.
export type Person = { userId: number, name: string, power: number, level: number, icon: CardIcon? }

export type Member = {
	name: string,
	role: Role,
	power: number,
	level: number,
	icon: CardIcon?,
	joined: number,
	seen: number,
	-- VALOR given to this guild in all, and in the guild's week.
	valor: number,
	weekValor: number,
	-- The day (RewardsConfig.dayOf) they last lit the signal.
	signal: number,
	-- Damage to the boss this season, and the best fight.
	dealt: number,
	best: number,
}

export type Request = { userId: number, name: string, power: number, level: number, icon: CardIcon?, at: number }

-- Something that happened: `kind` says what (GuildText.log writes it out).
export type Entry = { at: number, kind: string, name: string, other: string?, number: number? }

export type Boss = {
	-- The season (GuildRules.clock) all of it belongs to.
	season: number,
	level: number,
	-- HP left at this level.
	hp: number,
}

-- The guild's damage in the week's race (GuildConfig.RACE), and in the last one it was in.
export type Race = { week: number, dealt: number, lastWeek: number, lastDealt: number }

-- A race counted: how many guilds were in it, the first ones in order, and the least damage in the first `share` percent.
export type Cut = { share: number, dealt: number }
export type Standings = { at: number, final: boolean, guilds: number, places: { string }, cuts: { Cut } }

-- Where the player's guild stands in the race going on. `place` is 0 behind the first GuildConfig.RACE_PLACES.
export type Standing = { place: number, share: number }

export type Guild = {
	id: string,
	name: string,
	banner: Banner,
	founded: number,
	join: Join,
	leastPower: number,
	-- By user id, as text: the stores keep no other keys.
	members: { [string]: Member },
	requests: { Request },
	-- When each invited player was invited.
	invites: { [string]: number },
	-- VALOR in all: the guild's level.
	xp: number,
	perks: { [string]: number },
	-- When each boost ends.
	boosts: { [string]: number },
	-- The week (RewardsConfig.weekOf) `weekly` counts, and the members its goals were set for.
	week: number,
	weekSize: number,
	weekly: { [string]: number },
	boss: Boss,
	race: Race,
	log: { Entry },
}

-- A guild on the skyline and in the race.
export type Card = {
	id: string,
	name: string,
	banner: Banner,
	level: number,
	members: number,
	slots: number,
	join: Join,
	leastPower: number,
	power: number,
	bossLevel: number,
	-- Damage in the race of `raceWeek`.
	raceWeek: number,
	raced: number,
	leader: string,
}

export type MemberView = {
	userId: number,
	name: string,
	role: Role,
	power: number,
	level: number,
	icon: CardIcon?,
	seen: number,
	online: boolean,
	valor: number,
	weekValor: number,
	lit: boolean,
	dealt: number,
}

-- A guild looked at from outside: its card and who's in it.
export type Detail = { card: Card, founded: number, members: { MemberView } }

-- The player's own guild.
export type View = {
	card: Card,
	founded: number,
	members: { MemberView },
	-- Only for the leader and officers.
	requests: { Request },
	xp: number,
	perks: { [string]: number },
	boosts: { [string]: number },
	week: number,
	weekSize: number,
	weekly: { [string]: number },
	boss: { season: number, level: number, hp: number, maxHp: number },
	log: { Entry },
	-- Members who lit the signal today.
	lit: number,
}

return {}
