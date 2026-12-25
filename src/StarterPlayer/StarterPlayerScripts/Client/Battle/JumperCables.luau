--!strict
-- Whip Hero's Jumper Cables: both whips fly out, each coils round one of the two front enemies, and
-- he hooks them to each other. The current stays between them for the ultimate's 4 seconds and jumps
-- across at every hit (the "Wired" cue in FighterEffects). A lone enemy gets both whips.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local JumperCables = {}

local OUT = { 0.16, 0.36 }
local FLIGHT = 0.15
local HOOK = 0.92
-- The wire's 4 seconds, from the cast.
local STAYS = 4
-- Where he holds the whips in his ultimate pose: his heights from his feet.
local HANDS = { Vector2.new(0.36, 0.74), Vector2.new(0.36, 0.5) }

-- Whether the fighter is down or gone.
local function fallen(spot: FX.Spot): boolean
	local root, plate = spot.root, spot.overhead
	return (root ~= nil and root.Parent == nil) or (plate ~= nil and not plate.Visible)
end

-- A line of `piece` from `from` to `to` that a caller can lengthen.
local function reach(line: ImageLabel, h: Frame, from: UDim2, to: UDim2)
	line.Position = FX.lerp(from, to, 0.5)
	line.Size = UDim2.fromScale(FX.length(h, from, to), line.Size.Y.Scale)
	line.Rotation = FX.angle(h, from, to)
end

-- The cable between two wired enemies, until one of them falls.
local function wire(scene: FX.Scene, a: FX.Spot, b: FX.Spot)
	local p = scene.pieces
	if p.cable == nil then
		return
	end
	local h = FX.holder(scene.effectLayer, "JumperCable", STAYS - HOOK)
	local line = FX.stretch(h, "Cable", p.cable, a.center, b.center, 1.1, 5)
	local info = SceneClock.tweenInfo(0.09, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true)
	TweenService:Create(line, info, { ImageTransparency = 0.3 }):Play()
	local spark = p.spark
	local nextSpark = 0
	local connection: RBXScriptConnection
	connection = SceneClock.connect(RunService.Heartbeat, function()
		if h.Parent == nil or fallen(a) or fallen(b) then
			connection:Disconnect()
			h:Destroy()
			return
		end
		-- A spark runs along it now and then.
		local now = SceneClock.clock()
		if spark and now >= nextSpark then
			nextSpark = now + 0.42
			local size = UDim2.fromScale(spark.size.X.Scale * 0.45, spark.size.Y.Scale * 0.45)
			FX.throw(h, "Run", { image = spark.image, size = size }, a.center, b.center, 0.26, 0, function() end, 180)
		end
	end)
end

function JumperCables.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "JumperCables", 2.7)
	local home = scene.home()
	local stand = home + UDim2.fromScale(0.03, 0)
	local body = FX.flyer(h, scene.poses.attack, home)
	scene.setHidden(true, body)
	FX.tween(body.frame, 0.14, { Position = stand })
	FX.pop(h, "Ready", p.crossed, scene.hero.center, 0, { from = 0.4, to = 0.95, time = 0.24, zIndex = 6 })
	FX.after(h, OUT[1], function()
		FX.showPose(body, scene.poses.ultimate)
	end)

	local height = scene.hero.height
	local whips: { { art: ImageLabel, hand: UDim2, tip: UDim2 } } = {}
	for i, hit in scene.hits do
		local spot = hit.spot
		local hand = FX.fromFeet(stand, height, HANDS[math.min(i, #HANDS)])
		-- Two whips on one enemy take it high and low.
		local tip = spot.center
		if #scene.targets == 1 and #scene.hits > 1 then
			tip += UDim2.fromScale(0, spot.height * (if i == 1 then -0.16 else 0.16))
		end
		local t = OUT[i] or (OUT[2] + 0.1 * (i - 2))
		FX.after(h, t, function()
			local piece = p.whip
			if piece == nil then
				return
			end
			local art = FX.stretch(h, "Whip", piece, hand, hand + UDim2.fromScale(0.01, 0), 1.15, 5)
			table.insert(whips, { art = art, hand = hand, tip = tip })
			FX.travel(h, FLIGHT, function(share)
				if art.Parent then
					reach(art, h, hand, FX.lerp(hand, tip, math.max(share, 0.05)))
				end
			end)
		end)
		FX.after(h, t + FLIGHT, hit.land)
		FX.pop(h, "Bite", p.spark, tip, t + FLIGHT, { from = 0.4, to = 1.05, time = 0.24, zIndex = 6 })
		-- It coils round the enemy and stays on until he hooks them up.
		FX.after(h, t + FLIGHT + 0.04, function()
			local loop = p.loop
			if loop == nil then
				return
			end
			local coil = FX.image("Coil", loop, 6, h)
			coil.Position = tip
			coil.Rotation = -60
			FX.grow(coil, 1.5, 0.95, 0.16, Enum.EasingStyle.Back)
			FX.tween(coil, 0.2, { Rotation = 0 })
			FX.fade(coil, 0.14, HOOK - t - FLIGHT)
		end)
	end

	-- He yanks, the whips let go, and the two are hooked to each other.
	FX.after(h, HOOK - 0.14, function()
		FX.tween(body.frame, 0.12, { Position = home }, Enum.EasingStyle.Back)
		for _, whip in whips do
			FX.travel(h, 0.14, function(share)
				if whip.art.Parent then
					reach(
						whip.art,
						h,
						FX.lerp(home, stand, 1) + (whip.hand - stand),
						FX.lerp(whip.tip, whip.hand, share * 0.95)
					)
				end
			end)
			FX.fade(whip.art, 0.06, 0.1)
		end
	end)
	local first, second = scene.targets[1], scene.targets[2]
	local middle = FX.middle(scene.targets)
	FX.after(h, HOOK, function()
		scene.impact(middle)
		if first and second and not scene.waveOver and not fallen(first) and not fallen(second) then
			wire(scene, first, second)
		end
	end)
	for i, spot in scene.targets do
		FX.pop(
			h,
			"Shock",
			p.burst,
			spot.center,
			HOOK + 0.03 * (i - 1),
			{ from = 0.3, to = 0.95, time = 0.4, zIndex = 6 }
		)
	end
	if second then
		FX.pop(h, "Hook", p.joined, middle, HOOK - 0.02, { from = 0.4, to = 0.95, time = 0.32, zIndex = 7 })
	else
		FX.pop(h, "Hook", p.crossed, middle, HOOK - 0.02, { from = 0.4, to = 1.35, time = 0.42, zIndex = 7 })
	end
	FX.after(h, HOOK + 0.4, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return JumperCables
