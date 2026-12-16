--!strict
-- Battle Machine's Full Arsenal (designed by Codex, batch 6): locked in his firing stance, he works
-- through the suit's weapons one after another, one pass along the enemy line each. A light circles
-- his shoulder gatling, his two forearm muzzles blink and his raised racks flash. Pass 1, the
-- gatling: a bullet with two tracers drops into a low lane and runs through every enemy, a spark on
-- each. Pass 2, the forearm cannons: near and far barrels take turns, a heavy shell into each
-- enemy's chest with a burst. Pass 3, the racks: missiles from each rack in turn climb, turn over
-- in a puff of smoke and dive onto each enemy, the first one the biggest fireball (the impact), and
-- smoke settles behind the line. Each enemy's three hits are its entries in the three passes.
-- Pieces: pin, muzzle, bullet, tracer, nearShell, farShell, burst, missile, puff, fireball, smoke.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Hit = FighterScene.Hit
type Piece = FighterScene.Piece

-- His weapons in his ultimate pose (his widths across, heights up): the shoulder gatling's face,
-- the near (front) and far forearm muzzles, and the tips of the two raised racks.
local GATLING = Vector2.new(-0.33, 0.82)
local NEAR_MUZZLE = Vector2.new(0.62, 0.53)
local FAR_MUZZLE = Vector2.new(0.15, 0.48)
local FRONT_RACK = Vector2.new(0.5, 0.75)
local BACK_RACK = Vector2.new(-0.68, 0.64)
local CHARGE_TIME = 0.36
-- Each pass: its first contact, the most time between contacts, and the span all of them fit in.
local PASSES = {
	{ first = 0.58, cap = 0.075, window = 0.3 },
	{ first = 1.18, cap = 0.085, window = 0.28 },
	{ first = 1.78, cap = 0.1, window = 0.32 },
}
-- Where each pass strikes an enemy (its heights up).
local LOW_LANE = 0.3
local SHELL_UP = 0.62
local MISSILE_UP = 0.52
-- The gatling bullet's two tracers trail it by these times, and it runs on this far past the last.
local TRACER_LAG = { 0.04, 0.08 }
local RUN_ON = 0.35
-- A shell flies this long; a missile climbs this long to a turn this far before and above its
-- enemy (hero heights), then dives for DIVE_TIME.
local SHELL_TIME = 0.25
local CLIMB_TIME = 0.2
local DIVE_TIME = 0.12
local TURN_BACK = 0.45
local TURN_UP = 0.9
-- Sizes against the pieces' own.
local SPARK = 0.29 / 0.58
local BURST = 0.71 / 1.05
local LATER_FIREBALL = 0.9 / 1.35

local FullArsenal = {}

-- A point on `spot`, `at` its heights across (forward is plus) and up.
local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

-- The time between contacts in a pass of `count`.
local function gapOf(pass: { first: number, cap: number, window: number }, count: number): number
	return math.min(pass.cap, pass.window / math.max(1, count - 1))
end

-- Sends `piece` along `points` (canvas spots), reaching points[k + 1] at times[k + 1], turned along
-- each leg; it starts at points[1] at times[1].
local function run(holder: Frame, name: string, piece: Piece?, points: { UDim2 }, times: { number })
	if piece == nil or #points < 2 then
		return
	end
	FighterScene.after(holder, times[1], function()
		local label = FighterScene.image(name, piece, 3, holder)
		label.Position = points[1]
		for leg = 1, #points - 1 do
			local start = times[leg] - times[1]
			local duration = times[leg + 1] - times[leg]
			SceneClock.delay(start, function()
				if label.Parent then
					label.Rotation = FighterScene.angle(holder, points[leg], points[leg + 1])
					FighterScene.tween(label, duration, { Position = points[leg + 1] }, Enum.EasingStyle.Linear)
				end
			end)
		end
		local total = times[#times] - times[1]
		FighterScene.tweenLater(total - 0.08, label, 0.08, { ImageTransparency = 1 })
		SceneClock.delay(total, label.Destroy, label)
	end)
end

function FullArsenal.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "FullArsenal", 3)
	local ground = FighterScene.holder(scene.groundLayer, "FullArsenalSmoke", 3)
	local gatling = scene.onHero(GATLING)
	local muzzles = { scene.onHero(NEAR_MUZZLE), scene.onHero(FAR_MUZZLE) }
	local racks = { scene.onHero(FRONT_RACK), scene.onHero(BACK_RACK) }
	local shells = { pieces.nearShell, pieces.farShell }

	-- Each pass's entries, front to back: the enemy and its hit for that pass.
	local entries: { { { spot: Spot, hit: Hit } } } = { {}, {}, {} }
	for index, spot in scene.targets do
		for pass, hit in FighterScene.hitsOn(scene, index) do
			if entries[pass] then
				table.insert(entries[pass], { spot = spot, hit = hit })
			end
		end
	end
	local lastPass = 0
	local lastHit = CHARGE_TIME
	for pass = 1, 3 do
		local count = #entries[pass]
		if count > 0 then
			lastPass = pass
			lastHit = PASSES[pass].first + (count - 1) * gapOf(PASSES[pass], count)
		end
	end
	-- The impact: the first missile, or the first contact of the last pass if no missile flies.
	local impactPass = if #entries[3] > 0 then 3 else lastPass
	scene.holdPose(math.max(1.16, lastHit + 0.1))

	-- The charge: a light circles the gatling, the muzzles blink, the racks flash.
	FighterScene.after(holder, 0, function()
		local pin = pieces.pin
		if pin == nil then
			return
		end
		local label = FighterScene.image("GatlingLight", pin, 4, holder)
		label.Position = gatling
		label.Size = UDim2.fromScale(pin.size.X.Scale * SPARK, pin.size.Y.Scale * SPARK)
		FighterScene.tween(label, CHARGE_TIME, { Rotation = 360 }, Enum.EasingStyle.Linear)
		FighterScene.fade(label, 0.1, CHARGE_TIME - 0.1)
		SceneClock.delay(CHARGE_TIME, label.Destroy, label)
	end)
	FighterScene.pop(holder, "Blink", pieces.muzzle, muzzles[1], 0.18, { time = 0.14, from = 0.3, zIndex = 4 })
	FighterScene.pop(holder, "Blink", pieces.muzzle, muzzles[2], 0.27, { time = 0.14, from = 0.3, zIndex = 4 })
	for _, rack in racks do
		FighterScene.pop(
			holder,
			"RackFlash",
			pieces.pin,
			rack,
			0.34,
			{ from = SPARK * 0.3, to = SPARK, time = 0.2, zIndex = 4 }
		)
	end

	-- Pass 1, the gatling: one bullet through every enemy along a low lane.
	local first = entries[1]
	if #first > 0 then
		local gap = gapOf(PASSES[1], #first)
		local points, times = { gatling }, { CHARGE_TIME }
		for j, entry in first do
			local contact = onSpot(entry.spot, Vector2.new(0, LOW_LANE))
			local at = PASSES[1].first + (j - 1) * gap
			table.insert(points, contact)
			table.insert(times, at)
			FighterScene.after(holder, at, function()
				entry.hit.land()
				if impactPass == 1 and j == 1 then
					scene.impact(contact)
				end
			end)
			local spark = if impactPass == 1 and j == 1 then 1 else SPARK
			FighterScene.pop(
				holder,
				"Spark",
				pieces.pin,
				contact,
				at,
				{ from = spark * 0.4, to = spark, time = 0.2, zIndex = 4 }
			)
		end
		local last = first[#first].spot
		table.insert(points, onSpot(last, Vector2.new(RUN_ON, LOW_LANE)))
		table.insert(times, times[#times] + 0.08)
		FighterScene.pop(holder, "GatlingFlash", pieces.muzzle, gatling, CHARGE_TIME, { time = 0.2, zIndex = 4 })
		run(holder, "Bullet", pieces.bullet, points, times)
		for _, lag in TRACER_LAG do
			local late = {}
			for k, t in times do
				late[k] = t + lag
			end
			run(holder, "Tracer", pieces.tracer, points, late)
		end
	end

	-- Pass 2, the forearm cannons: near and far barrels take turns, a shell into each chest.
	local second = entries[2]
	if #second > 0 then
		local gap = gapOf(PASSES[2], #second)
		for j, entry in second do
			local barrel = 2 - j % 2
			local contact = onSpot(entry.spot, Vector2.new(0, SHELL_UP))
			local at = PASSES[2].first + (j - 1) * gap
			FighterScene.pop(
				holder,
				"CannonFlash",
				pieces.muzzle,
				muzzles[barrel],
				at - SHELL_TIME,
				{ time = 0.16, zIndex = 4 }
			)
			FighterScene.throw(
				holder,
				"Shell",
				shells[barrel],
				muzzles[barrel],
				contact,
				SHELL_TIME,
				at - SHELL_TIME,
				function()
					entry.hit.land()
					if holder.Parent == nil then
						return
					end
					local big = impactPass == 2 and j == 1
					if big then
						scene.impact(contact)
					end
					local size = if big then 1 else BURST
					FighterScene.pop(
						holder,
						"Burst",
						pieces.burst,
						contact,
						0,
						{ from = size * 0.4, to = size, time = 0.3, zIndex = 4 }
					)
				end
			)
		end
	end

	-- Pass 3, the racks: a missile from each rack in turn climbs, turns over and dives.
	local third = entries[3]
	if #third > 0 then
		local gap = gapOf(PASSES[3], #third)
		for j, entry in third do
			local rack = racks[2 - j % 2]
			local contact = onSpot(entry.spot, Vector2.new(0, MISSILE_UP))
			local turn = onSpot(entry.spot, Vector2.new(-TURN_BACK, MISSILE_UP + TURN_UP))
			local at = PASSES[3].first + (j - 1) * gap
			local launch = at - CLIMB_TIME - DIVE_TIME
			FighterScene.pop(holder, "RackFlash", pieces.muzzle, rack, launch, { time = 0.16, zIndex = 4 })
			run(holder, "Missile", pieces.missile, { rack, turn, contact }, { launch, launch + CLIMB_TIME, at })
			FighterScene.pop(
				holder,
				"TurnPuff",
				pieces.puff,
				turn,
				launch + CLIMB_TIME,
				{ from = 0.5, to = 1.3, time = 0.5, zIndex = 2 }
			)
			FighterScene.after(holder, at, function()
				entry.hit.land()
				if j == 1 then
					scene.impact(contact)
				end
			end)
			local size = if j == 1 then 1 else LATER_FIREBALL
			FighterScene.pop(
				holder,
				"Fireball",
				pieces.fireball,
				contact,
				at,
				{ from = size * 0.3, to = size, time = 0.45, zIndex = 4 }
			)
			local smoke = pieces.smoke
			if j == 1 and smoke then
				FighterScene.after(ground, at, function()
					local label = FighterScene.image("Settle", smoke, 1, ground)
					label.AnchorPoint = Vector2.new(0.5, 1)
					label.Position = onSpot(entry.spot, Vector2.new(0.5, 0))
					label.Size = UDim2.fromScale(smoke.size.X.Scale, smoke.size.Y.Scale * 0.6)
					label.ImageTransparency = 0.3
					FighterScene.grow(label, 0.5, 1.2, 0.4)
					FighterScene.tween(label, 0.7, {
						Position = onSpot(entry.spot, Vector2.new(0.9, 0.05)),
						ImageTransparency = 1,
					}, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
					SceneClock.delay(0.7, label.Destroy, label)
				end)
			end
		end
	end

	-- A last puff rolls off the weapon fired last.
	local lastWeapon = if lastPass == 3
		then racks[2 - #third % 2]
		elseif lastPass == 2 then muzzles[2 - #second % 2]
		else gatling
	FighterScene.pop(
		holder,
		"Vent",
		pieces.puff,
		lastWeapon,
		lastHit + 0.05,
		{ from = 0.4, to = 1.2, time = 0.4, zIndex = 4 }
	)
end

return FullArsenal
