--!strict
-- The team's places in the battle line (BattleConfig.HERO_HOME_X), and the team that fills them.
--
-- A team is a list with one entry per place, place 1 first: a hero id, or OPEN ("") for a place
-- nobody stands in. Heroes keep their place: taking one off the team leaves its place open, and the
-- others stay where they are (owner, 2026-12-11). Saves from before that are lists with no gaps,
-- shorter when places were empty, and read the same way (their heroes in places 1, 2...).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)

local TeamSlots = {}

TeamSlots.SIZE = #BattleConfig.HERO_HOME_X

-- A place nobody stands in.
TeamSlots.OPEN = ""

-- How many teams a player can save (the Heroes menu's team tabs 1 to 4, owner 2026-12-16). One of
-- them is the active team, the one that fights (SaveData.team).
TeamSlots.PRESETS = 4

-- The places' names. Front is the enemies' side (owner, 2026-12-11): they come from the right, and
-- whoever stands closest to them gets hit first, so place 1 (the furthest right, BattleConfig) is
-- the front, then place 2. Left and right were the screen's at first; the owner swapped them
-- (2026-12-12: "our FL, FR, and FL are reversed, same for the back"), so place 1, the furthest right
-- on the screen and on the upper row, is FRONT LEFT. (Rows: places 1 and 3 stand on the upper row, 2
-- and 4 on the lower one; BattleLayout.ROW_FEET_Y, FighterView's rowOf.)
TeamSlots.NAMES = { "FRONT LEFT", "FRONT RIGHT", "BACK LEFT", "BACK RIGHT" }
-- Short forms, for small badges.
TeamSlots.SHORT = { "FL", "FR", "BL", "BR" }

-- The team with exactly one entry per place (OPEN where nobody stands).
function TeamSlots.padded(team: { string }): { string }
	local places = table.create(TeamSlots.SIZE, TeamSlots.OPEN)
	for index = 1, TeamSlots.SIZE do
		local heroId = team[index]
		if heroId then
			places[index] = heroId
		end
	end
	return places
end

-- The heroes on the team, front first, without the open places.
function TeamSlots.members(team: { string }): { string }
	local members = {}
	for index = 1, math.min(#team, TeamSlots.SIZE) do
		local heroId = team[index]
		if heroId ~= TeamSlots.OPEN then
			table.insert(members, heroId)
		end
	end
	return members
end

-- How many heroes are on the team.
function TeamSlots.count(team: { string }): number
	return #TeamSlots.members(team)
end

-- The first place nobody stands in, or nil when the team is full.
function TeamSlots.firstOpen(team: { string }): number?
	for index = 1, TeamSlots.SIZE do
		local heroId = team[index]
		if heroId == nil or heroId == TeamSlots.OPEN then
			return index
		end
	end
	return nil
end

return TeamSlots
