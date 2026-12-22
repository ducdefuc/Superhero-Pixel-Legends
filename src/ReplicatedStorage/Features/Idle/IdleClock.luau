--!strict
-- How long a player has gone without input, from Player.Idled. Its docs say two different things
-- about its `time`: the seconds since the last input, or since the event's own 2 minute mark. So the
-- first firing of an idle spell decides: a small number there means the 2 minutes still have to be
-- added.

local IdleConfig = require(script.Parent.IdleConfig)

export type Clock = {
	-- os.clock() of the last firing (nil before the first), and what to add to `time` in this spell.
	last: number?,
	add: number,
}

local IdleClock = {}

function IdleClock.new(): Clock
	return { last = nil, add = 0 }
end

-- Idled fired with `time` at `now` (os.clock()): the seconds since the player's last input.
function IdleClock.fired(clock: Clock, time: number, now: number): number
	local last = clock.last
	if last == nil or now - last > IdleConfig.IDLED_GAP then
		clock.add = if time < IdleConfig.FIRST_IDLED / 2 then IdleConfig.FIRST_IDLED else 0
	end
	clock.last = now
	return time + clock.add
end

return IdleClock
