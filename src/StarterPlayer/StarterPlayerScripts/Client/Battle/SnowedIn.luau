--!strict
-- Polar Vortex's Snowed In: an ice tornado wanders through the line and grows as it goes, with frost
-- on the ground behind it. On its last gust (SnowedIn.tick, from the battle's PoolTick) the ring of
-- ice closes and the crystals shoot up round everyone.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local RunService = game:GetService("RunService")

local SnowedIn = {}

local STORM = "SnowedInTornado"
local FEET = Vector2.new(0.5, 1)
local START = 0.2
-- The scene seconds of its walk to the back and to the front again, and to its full size.
local WALK = 1.5
local GROW = 2.3
-- It's gone by then even if the battle never says it's over (a cut-in can hold the last gust up).
local LONGEST = 8
-- How far the line of enemies reaches from its last one, in canvas widths.
local LINE = 0.34

function SnowedIn.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "SnowedIn", 2.6)
	scene.holdPose(1.3)
	local hand = scene.onHero(Vector2.new(0.5, 0.6))
	FX.pop(h, "Breath", p.gust, hand, 0.04, { from = 0.3, to = 1.2, time = 0.34 })
	FX.pop(h, "Breath", p.flurry, hand, 0.1, { from = 0.4, to = 1.5, time = 0.4 })

	SnowedIn.clear(scene.effectLayer)
	local storm = FX.holder(scene.effectLayer, STORM, if scene.waveOver then 1.2 else LONGEST)
	local front, back = scene.targets[1].feet, scene.targets[1].feet
	for _, spot in scene.targets do
		if spot.feet.X.Scale < front.X.Scale then
			front = spot.feet
		end
		if spot.feet.X.Scale > back.X.Scale then
			back = spot.feet
		end
	end
	local pieces = { p.small, p.middle, p.tornado }
	FX.after(storm, START, function()
		local first = pieces[1] or p.tornado
		if first == nil then
			return
		end
		local twister = FX.image("Twister", first, 5, storm)
		twister.AnchorPoint = FEET
		local size = FX.grow(twister, 0.2, 1, 0.01)
		local stage, frost, clock = 1, 0, 0
		local from = scene.heroFront
		local connection: RBXScriptConnection
		connection = SceneClock.connect(RunService.Heartbeat, function(dt: number)
			if storm.Parent == nil then
				connection:Disconnect()
				return
			end
			clock += dt * SceneClock.rate()
			local grown = math.min(1, clock / GROW)
			local now = math.min(#pieces, 1 + math.floor(grown * #pieces))
			if now ~= stage and pieces[now] then
				stage = now
				twister.Image = pieces[now].image
				twister.Size = pieces[now].size
			end
			-- Out from his hands to the front enemy, then to and fro through the line.
			local out = math.min(1, clock / 0.3)
			local walk = 0.5 - 0.5 * math.cos(math.max(0, clock - 0.3) / WALK * math.pi)
			local at = FX.lerp(front, back, walk)
			local ground = FX.lerp(UDim2.fromScale(from.X.Scale, scene.hero.feet.Y.Scale), at, out)
			twister.Position = ground
				+ UDim2.fromScale(0.012 * math.sin(clock * 21), 0.012 + 0.012 * math.sin(clock * 9))
			twister.Rotation = 5 * math.sin(clock * 13)
			-- Each size takes over a little smaller than the last one ended.
			size.Scale = (0.85 + 0.35 * ((grown * #pieces) % 1)) * (0.92 + 0.08 * math.sin(clock * 30))
			if clock >= frost then
				frost = clock + 0.24
				FX.pop(storm, "Frost", p.crack, ground, 0, { from = 0.3, to = 0.75, time = 0.9, zIndex = 2 })
			end
		end)
	end)

	for i, hit in scene.hits do
		local t = START + 0.3 + 0.05 * (i - 1)
		FX.after(h, t, hit.land)
		FX.pop(h, "Gust", p.flurry, hit.spot.center, t, { to = 1.3, time = 0.36, zIndex = 6 })
		if i == 1 then
			FX.after(h, t, function()
				scene.impact(hit.spot.center)
			end)
		end
	end
end

-- Takes the tornado away (its time is over, or the wave ended first).
function SnowedIn.clear(layer: Frame)
	for _, child in layer:GetChildren() do
		if child.Name == STORM then
			child:Destroy()
		end
	end
end

-- One more gust hits `spots`; on the `final` one the ice closes in on them.
function SnowedIn.tick(layer: Frame, ground: Frame, p: { [string]: FX.Piece }, spots: { FX.Spot }, final: boolean)
	local h = FX.holder(layer, "SnowedInGust", if final then 1.7 else 0.7)
	for i, spot in spots do
		FX.pop(h, "Gust", if i % 2 == 0 then p.gust else p.flurry, spot.center, 0.02 * i, {
			from = 0.5,
			to = 1.15,
			time = 0.34,
			zIndex = 6,
		})
	end
	if not final then
		return
	end
	SnowedIn.clear(layer)
	if #spots == 0 then
		return
	end
	-- The ring closes round the line: one of them out in front of it, in the middle of an attack, only
	-- gets his own crystals.
	local right = 0
	for _, spot in spots do
		right = math.max(right, spot.feet.X.Scale)
	end
	local x, y, left, count = 0, 0, right, 0
	for _, spot in spots do
		if spot.feet.X.Scale > right - LINE then
			count += 1
			x += spot.feet.X.Scale
			y += spot.feet.Y.Scale
			left = math.min(left, spot.feet.X.Scale)
		end
	end
	local middle = UDim2.fromScale(x / count, y / count)
	local ring = p.ring
	if ring then
		-- Round all of them, closing.
		local wide = math.max(1, (right - left + 0.12) / ring.size.X.Scale)
		FX.pop(
			FX.holder(ground, "SnowedInRing", 1.2),
			"Ring",
			ring,
			middle,
			0,
			{ from = wide * 1.7, to = wide, time = 0.95 }
		)
	end
	FX.rise(h, "Forest", p.forest, middle, 0.12, { rise = 0.16, hold = 0.72, sink = 0.2 }, 3, 1.15)
	for i, spot in spots do
		local t = 0.1 + 0.035 * i
		FX.rise(
			h,
			"Crystal",
			if i % 2 == 0 and p.cluster then p.cluster else p.shard,
			spot.feet + UDim2.fromScale(0, 0.015),
			t,
			{ rise = 0.13, hold = 0.75, sink = 0.2 },
			6,
			0.85
		)
		FX.pop(h, "Flake", p.flake, spot.center - UDim2.fromScale(0, spot.height * 0.3), t + 0.1, {
			from = 0.2,
			to = 1,
			time = 0.5,
			zIndex = 7,
		})
	end
	FX.pop(
		h,
		"Shatter",
		p.shatter,
		middle - UDim2.fromScale(0, 0.12),
		0.14,
		{ from = 0.4, to = 1.5, time = 0.5, zIndex = 7 }
	)
end

return SnowedIn
