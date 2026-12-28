--!strict
-- Whether a limited event (LimitedEvents) runs now, and how long it still does. Its banner, boss, shop tab
-- and LIMITED EVENT button all read the same second. `now` is the server's time (epoch seconds; the clock if nil).
local LimitedEvents = require(script.Parent.LimitedEvents)

local EventClock = {}

-- Seconds until the event ends; 0 before it starts and once it's over.
function EventClock.left(event: string, now: number?): number
	local window = LimitedEvents[event]
	local time = now or workspace:GetServerTimeNow()
	if window == nil or time < window.startsAt then
		return 0
	end
	return math.max(0, window.endsAt - time)
end

-- Whether it has begun, also once it's over.
function EventClock.started(event: string, now: number?): boolean
	local window = LimitedEvents[event]
	return window ~= nil and (now or workspace:GetServerTimeNow()) >= window.startsAt
end

function EventClock.on(event: string, now: number?): boolean
	return EventClock.left(event, now) > 0
end

-- A countdown's text: "13D 06H 24M" with days left, "05H 12M 08S" under a day, "12M 08S" under an hour.
function EventClock.text(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local days, hours, minutes = s // 86400, (s % 86400) // 3600, (s % 3600) // 60
	if days > 0 then
		return string.format("%dD %02dH %02dM", days, hours, minutes)
	elseif hours > 0 then
		return string.format("%02dH %02dM %02dS", hours, minutes, s % 60)
	end
	return string.format("%02dM %02dS", minutes, s % 60)
end

-- Only its two biggest parts ("13D 06H"), for a small plate: all three are too small to read on a phone.
function EventClock.short(seconds: number): string
	local text = EventClock.text(seconds)
	return text:match("^%S+ %S+") or text
end

return EventClock
