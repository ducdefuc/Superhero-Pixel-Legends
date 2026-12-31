--!strict
-- When each limited event runs: one start and one end for everything in it. Its recruit banner reads
-- them (SummonConfig.EVENT_BANNERS), and its boss and shop will too, so all of it opens and closes at
-- the same second on every server. Bringing an event back is a change of dates here.
--
-- Times are UTC epoch seconds: compare them with workspace:GetServerTimeNow() (SummonOdds.now).

export type Window = {
	startsAt: number,
	-- The first second after the event.
	endsAt: number,
}

local DAY = 24 * 60 * 60

-- `days` days from 00:00 UTC on a date.
local function window(year: number, month: number, day: number, days: number): Window
	local startsAt = DateTime.fromUniversalTime(year, month, day).UnixTimestamp
	return { startsAt = startsAt, endsAt = startsAt + days * DAY }
end

local LimitedEvents: { [string]: Window } = {
	AsgardianRivals = window(2026, 12, 13, 14),
	-- docs/EMPEROR_GOD.md. The dates are a proposal until the owner confirms them: 14 days from the
	-- second ASGARDIAN RIVALS ends.
	EmperorGod = window(2026, 12, 27, 14),
	-- docs/NEW_YEAR_EVENT.md. 7 January is its last day (owner).
	NewYear = window(2026, 12, 31, 8),
}

return LimitedEvents
