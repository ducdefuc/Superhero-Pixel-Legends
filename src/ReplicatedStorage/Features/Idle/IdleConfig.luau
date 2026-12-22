--!strict
-- The idle rejoin (docs/IDLE_REJOIN.md). Roblox disconnects a player after 20 minutes without input
-- and that can't be turned off, so the game rejoins them just before and carries on what was running.

return {
	-- Seconds without input from which the server looks for a good moment to rejoin (between waves, a
	-- fight that just ended, between two recruits).
	READY_AFTER = 17 * 60,
	-- From here an Infinite wave, a story stage or a solo raid is cut short for it: the kick at 20
	-- minutes would end it anyway, and a failed teleport still has time for another go.
	FORCE_AFTER = 18.5 * 60,

	-- Player.Idled first fires about this long after the last input, then every 30 seconds.
	FIRST_IDLED = 2 * 60,
	-- No Idled for this long means the player was back in between.
	IDLED_GAP = 75,

	-- How often the server looks. The shortest good moment, the break between two waves, lasts half a
	-- second at 3x speed.
	CHECK_EVERY = 0.2,
	-- Seconds before another go when a teleport fails, and when one was accepted but the player is
	-- still here.
	RETRY_AFTER = 10,
	STUCK_AFTER = 30,

	-- What was running is only taken up again this soon after the rejoin was asked for, in seconds.
	RESUME_WITHIN = 5 * 60,
}
