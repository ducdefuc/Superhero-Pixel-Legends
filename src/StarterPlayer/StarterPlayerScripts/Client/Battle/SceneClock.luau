--!strict
-- The clock ultimates play on (docs/CODEX_TALK.md, Problem 1). The server runs an ultimate's
-- cut-in and the gap after it at the battle's speed, so the client plays them at that speed too:
-- BattleView starts every cut-in and ultimate scene inside SceneClock.run(speed, ...), and every
-- timer the scene starts through this module (and every timer those timers start, however deep)
-- goes `speed` times as fast. Outside run() the rate is 1, so the same code (shared helpers such as
-- FighterScene, Effects and FighterView, gear and pet scenes, normal attacks that already divide by
-- the speed themselves) behaves exactly as it did with task.delay and TweenInfo.new.
--
-- The rate belongs to the thread: run() sets it for its own thread while fn runs, and delay(),
-- spawn() and connect() hand the rate they were called with to the new thread they start, so a
-- cast keeps the speed it began with even if the player changes it halfway (the next cast takes
-- the new one).

local SceneClock = {}

local rates: { [thread]: number } = setmetatable({}, { __mode = "k" }) :: any

-- How many times as fast as written the calling scene runs (1 outside run()).
function SceneClock.rate(): number
	return rates[coroutine.running()] or 1
end

-- `seconds` as written, in real seconds at the calling scene's rate.
function SceneClock.seconds(seconds: number): number
	return seconds / SceneClock.rate()
end

-- Runs fn with every SceneClock timer it starts going `rate` times as fast.
function SceneClock.run(rate: number, fn: () -> ())
	local thread = coroutine.running()
	local before = rates[thread]
	rates[thread] = if rate > 0 and rate ~= 1 then rate else nil
	local ok, problem = pcall(fn)
	rates[thread] = before
	if not ok then
		error(problem, 0)
	end
end

-- fn wrapped to run at `rate` in whatever thread calls it.
local function carry<A...>(rate: number, fn: (A...) -> ()): (A...) -> ()
	if rate == 1 then
		return fn
	end
	return function(...: A...)
		local thread = coroutine.running()
		local before = rates[thread]
		rates[thread] = rate
		fn(...)
		rates[thread] = before
	end
end

-- task.delay on the scene's clock.
function SceneClock.delay<A...>(seconds: number, fn: (A...) -> (), ...: A...): thread
	local rate = SceneClock.rate()
	return task.delay(seconds / rate, carry(rate, fn), ...)
end

-- task.spawn that keeps the scene's clock in the new thread.
function SceneClock.spawn<A...>(fn: (A...) -> (), ...: A...): thread
	return task.spawn(carry(SceneClock.rate(), fn), ...)
end

-- task.defer that keeps the scene's clock in the new thread.
function SceneClock.defer<A...>(fn: (A...) -> (), ...: A...): thread
	return task.defer(carry(SceneClock.rate(), fn), ...)
end

-- task.wait on the scene's clock: returns the seconds waited as written (scene seconds).
function SceneClock.wait(seconds: number?): number
	local rate = SceneClock.rate()
	return task.wait((seconds or 0) / rate) * rate
end

-- TweenInfo.new on the scene's clock: the tween's time and its delay go `rate` times as fast.
function SceneClock.tweenInfo(
	time: number?,
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?,
	repeatCount: number?,
	reverses: boolean?,
	delayTime: number?
): TweenInfo
	local rate = SceneClock.rate()
	return TweenInfo.new(
		(time or 1) / rate,
		style or Enum.EasingStyle.Quad,
		direction or Enum.EasingDirection.Out,
		repeatCount or 0,
		reverses or false,
		(delayTime or 0) / rate
	)
end

-- signal:Connect with the scene's clock kept in the handler (Heartbeat loops, Tween.Completed).
function SceneClock.connect<A...>(signal: RBXScriptSignal<A...>, fn: (A...) -> ()): RBXScriptConnection
	return signal:Connect(carry(SceneClock.rate(), fn))
end

-- os.clock on the scene's clock, for scenes that time themselves frame by frame: the scene seconds
-- since `start` (an earlier SceneClock.clock()) are SceneClock.clock() - start in the same scene.
-- Read it in a handler from connect(), or in the scene's own thread, so the rate carries.
function SceneClock.clock(): number
	return os.clock() * SceneClock.rate()
end

return SceneClock
