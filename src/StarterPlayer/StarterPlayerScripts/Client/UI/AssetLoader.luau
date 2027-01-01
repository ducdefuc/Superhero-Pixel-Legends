--!strict
-- Loads the game's pictures in order of need (docs/CODEX_TALK.md, Problem 2). One preload of every
-- picture at join left a fresh player's recruits blank behind 2,877 other images, and grew to 6,000 and 480 MB, minutes
-- of a phone's connection. So nothing asks for every picture any more (owner, 2027-01-01), only for what's needed soon:
-- - `want` queues pictures at a level (UI first, then hero cards, the next fight, what the menus show).
--   They're preloaded in small batches, a few at once, most needed level first, and a queued
--   picture moves up when it's wanted at a higher level.
-- - `rush` and `need` send pictures straight away in their own request. `need` also waits for them,
--   up to a timeout. No new background batch starts while such a request is out or anyone is
--   waiting: on a slow line the next wave's enemies would share it with 64 menu pictures.
-- Any other picture loads as it's first shown, as Roblox does by itself, with nothing else in its way.

local ContentProvider = game:GetService("ContentProvider")

local AssetLoader = {}

-- The levels, most needed first.
AssetLoader.UI = 1
AssetLoader.CARDS = 2
AssetLoader.NEXT_FIGHT = 3
AssetLoader.BACKGROUND = 4
local LEVELS = 4

-- Pictures per background preload, and how many such batches can be out at once (guesses,
-- CODEX_TALK Problem 2). Every PreloadAsync call costs about 0.35 s however few pictures it has
-- (measured in Studio, 2026-12-21: 2 pictures 0.38 s, 128 pictures 0.45 s), so batches run side by
-- side. Urgent requests don't wait for them; these only bound how much runs beside them.
local BATCH = 16
local IN_FLIGHT = 4
-- A picture that fails or times out is asked for once more before it counts as failed.
local TRIES = 2

type State = "queued" | "loading" | "ready" | "failed"

local states: { [string]: State } = {}
-- The level each queued picture is queued at; a queue entry at another level is stale.
local levels: { [string]: number } = {}
local tries: { [string]: number } = {}
local queues: { { string } } = {}
local heads: { number } = {}
for level = 1, LEVELS do
	queues[level] = {}
	heads[level] = 1
end
-- Fired whenever pictures finish, and when a wait's time runs out.
local changed = Instance.new("BindableEvent")
-- Callers of `need` still waiting, and urgent requests still out: the background starts no new batch meanwhile.
local waiters = 0
local running = 0

local function enqueue(image: string, level: number)
	states[image] = "queued"
	levels[image] = level
	table.insert(queues[level], image)
end

-- Sends pictures in a request of their own, now (defined below).
local dispatch: (images: { string }) -> ()

-- Preloads `images` (all marked "loading") and settles each as soon as PreloadAsync reports on it:
-- ready, or failed after its last try. A picture to try again goes straight out again in a request
-- of its own, without waiting for the rest of this one: someone may be waiting for it, and the
-- background starts nothing while they are.
-- Through throwaway image labels: preloading bare ids fails for the game's own private uploads,
-- even though they show fine.
local function preload(images: { string }, level: number)
	local labels = table.create(#images)
	for _, image in images do
		local label = Instance.new("ImageLabel")
		label.Image = image
		table.insert(labels, label)
	end
	-- The pictures this request has settled. Once one is, its retry may be loading in another
	-- request, so this one must leave it alone.
	local settled: { [string]: boolean } = {}
	local again: { string } = {}
	local function settle(image: string, success: boolean, why: string)
		if settled[image] or states[image] ~= "loading" then
			return
		end
		settled[image] = true
		if success then
			states[image] = "ready"
		else
			tries[image] = (tries[image] or 0) + 1
			if tries[image] < TRIES then
				levels[image] = math.min(level, levels[image] or level)
				states[image] = "queued"
				-- Pictures that fail together go out again together.
				table.insert(again, image)
				if #again == 1 then
					task.defer(function()
						local retry = again
						again = {}
						dispatch(retry)
					end)
				end
			else
				states[image] = "failed"
				warn(`[AssetLoader] image {image} didn't load ({why})`)
			end
		end
		changed:Fire()
	end
	local results: { [string]: Enum.AssetFetchStatus } = {}
	local ok, problem = pcall(function()
		ContentProvider:PreloadAsync(labels, function(image: string, status: Enum.AssetFetchStatus)
			results[image] = status
			if status == Enum.AssetFetchStatus.Success then
				settle(image, true, "")
			elseif status == Enum.AssetFetchStatus.Failure or status == Enum.AssetFetchStatus.TimedOut then
				settle(image, false, status.Name)
			end
		end)
	end)
	for _, label in labels do
		label:Destroy()
	end
	if not ok then
		warn(`[AssetLoader] a preload failed: {problem}`)
	end
	for _, image in images do
		local status = results[image]
		-- PreloadAsync has returned, so a picture it didn't report on has been dealt with.
		local success = ok and (status == nil or status == Enum.AssetFetchStatus.Success)
		settle(image, success, if status then status.Name else "error")
	end
end

-- The next background batch: queued pictures from the most needed level that has any.
local function nextBatch(): ({ string }, number)
	for level = 1, LEVELS do
		local queue = queues[level]
		local batch = {}
		while heads[level] <= #queue and #batch < BATCH do
			local image = queue[heads[level]]
			heads[level] += 1
			if states[image] == "queued" and levels[image] == level then
				states[image] = "loading"
				table.insert(batch, image)
			end
		end
		if heads[level] > #queue then
			table.clear(queue)
			heads[level] = 1
		end
		if #batch > 0 then
			return batch, level
		end
	end
	return {}, LEVELS
end

-- Keeps up to IN_FLIGHT background batches out, starting none while anything urgent is loading.
local function work()
	while running < IN_FLIGHT and waiters == 0 do
		local batch, level = nextBatch()
		if #batch == 0 then
			return
		end
		running += 1
		task.spawn(function()
			preload(batch, level)
			running -= 1
			work()
		end)
	end
end

-- Sends the pictures that aren't loading yet in a request of their own, now.
function dispatch(images: { string })
	local mine = {}
	for _, image in images do
		local state = states[image]
		if image ~= "" and (state == nil or state == "queued") then
			states[image] = "loading"
			levels[image] = levels[image] or 1
			table.insert(mine, image)
		end
	end
	if #mine == 0 then
		return
	end
	waiters += 1
	task.spawn(function()
		preload(mine, 1)
		waiters -= 1
		work()
	end)
end

-- Queues pictures to preload at `level`. One already queued lower down moves up; one loading or
-- loaded stays as it is.
function AssetLoader.want(images: { string }, level: number)
	for _, image in images do
		if image ~= "" then
			local state = states[image]
			if state == nil or (state == "queued" and level < (levels[image] or LEVELS)) then
				enqueue(image, level)
			end
		end
	end
	work()
end

-- Preloads these pictures now, ahead of everything queued, without waiting for them.
function AssetLoader.rush(images: { string })
	dispatch(images)
end

-- Preloads these pictures now and waits until each has loaded or failed, or `timeout` seconds have
-- passed. Returns the ones that aren't ready (empty when they all are).
function AssetLoader.need(images: { string }, timeout: number): { string }
	dispatch(images)
	local deadline = os.clock() + math.max(timeout, 0)
	local timer = task.delay(math.max(timeout, 0), function()
		changed:Fire()
	end)
	local missing: { string } = {}
	waiters += 1
	while true do
		table.clear(missing)
		local pending = false
		for _, image in images do
			local state = states[image]
			if image ~= "" and state ~= "ready" then
				table.insert(missing, image)
				if state ~= "failed" then
					pending = true
				end
			end
		end
		if not pending or os.clock() >= deadline then
			break
		end
		changed.Event:Wait()
	end
	waiters -= 1
	if coroutine.status(timer) ~= "dead" then
		task.cancel(timer)
	end
	-- Not at once: a caller that needs something else next asks for it before the background goes on.
	task.defer(work)
	return missing
end

-- How far these pictures have got, each from 0 to 1: the share that's settled (loaded, or failed
-- for good) and the share that loaded.
function AssetLoader.progress(images: { string }): (number, number)
	local total, settled, ready = 0, 0, 0
	for _, image in images do
		if image ~= "" then
			total += 1
			local state = states[image]
			if state == "ready" then
				ready += 1
				settled += 1
			elseif state == "failed" then
				settled += 1
			end
		end
	end
	if total == 0 then
		return 1, 1
	end
	return settled / total, ready / total
end

-- Waits until `label` shows its picture (a preloaded picture can be dropped from memory again until
-- it's shown), or `timeout` seconds have passed. True if it shows.
function AssetLoader.shown(label: ImageLabel, timeout: number): boolean
	local deadline = os.clock() + timeout
	while not label.IsLoaded and label.Parent and os.clock() < deadline do
		task.wait()
	end
	return label.IsLoaded
end

return AssetLoader
