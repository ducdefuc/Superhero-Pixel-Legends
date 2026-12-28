--!strict
-- The arena's time on this server. Studio can move it on, so a playtest sees a whole season go by
-- (ArenaService.admin); the live game always goes by os.time.

local RunService = game:GetService("RunService")

local ArenaClock = {}

local offset = 0

function ArenaClock.now(): number
	return os.time() + offset
end

-- How far ahead of os.time it is, for the client's countdowns.
function ArenaClock.offset(): number
	return offset
end

-- Studio only: moves the clock on.
function ArenaClock.skip(seconds: number)
	if RunService:IsStudio() then
		offset += math.max(0, math.floor(seconds))
		-- For the screens (VipSeason.now).
		workspace:SetAttribute("ArenaClockOffset", offset)
	end
end

return ArenaClock
