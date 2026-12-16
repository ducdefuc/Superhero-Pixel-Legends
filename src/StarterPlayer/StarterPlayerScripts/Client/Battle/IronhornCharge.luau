--!strict
-- Ironhorn Colossus's Rhino Charge: Ironhorn (AT1, ascended Rino, kept and bigger;
-- docs/ASCENSION.md): Rhino Charge there and back. Horn lowered (the ultimate pose), he charges
-- through the whole line, a gold chevron of air in front and a gold flame trail behind; gold cracks
-- split the ground and gold-cracked rocks burst up under each enemy as he tramples it (the front one
-- rammed hardest: it's the one stunned). Past the back enemy he skids round in a cloud of dust and
-- charges back through them all to his place, a second burst on each. His Guard shows after it
-- (its status icon). Pieces: push, trail, crack, rocks, burst, burst2, dust.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Flyer = FighterScene.Flyer
type Spot = FighterScene.Spot

local CHARGE_TIME = 0.3
-- How fast he charges, in canvas widths a second, and the least time a run takes.
local CHARGE_SPEED = 1.5
local MIN_RUN = 0.3
-- He turns this far (his widths) past the back enemy.
local OVERRUN = 0.6
local TURN_TIME = 0.15
-- The push and the trail ride this high on him (his heights).
local RIDE_LEVEL = 0.4

local IronhornCharge = {}

-- Shows the flyer's pose facing left (`back`) or right.
local function face(flyer: Flyer, back: boolean)
	local picture = flyer.picture
	local size = picture.ImageRectSize
	local facingBack = size.X < 0
	if facingBack ~= back then
		picture.ImageRectOffset += Vector2.new(size.X, 0)
		picture.ImageRectSize = Vector2.new(-size.X, size.Y)
	end
end

function IronhornCharge.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "IronhornCharge", 3)
	local ground = FighterScene.holder(scene.groundLayer, "IronhornChargeGround", 3)
	local home = scene.home()
	if #scene.targets == 0 then
		return
	end

	-- Front to back.
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local last: Spot = scene.targets[order[#order]]
	local stop = UDim2.fromScale(last.feet.X.Scale + scene.hero.width * OVERRUN, home.Y.Scale)
	local distance = math.max(stop.X.Scale - home.X.Scale, 0.01)
	local run = math.max(MIN_RUN, distance / CHARGE_SPEED)
	local turnEnd = CHARGE_TIME + run + TURN_TIME
	-- When his horn passes the canvas X `x` on the way out, and on the way back.
	local function outAt(x: number): number
		local front = x - scene.hero.width * 0.45
		return CHARGE_TIME + run * math.clamp((front - home.X.Scale) / distance, 0, 1)
	end
	local function backAt(x: number): number
		local front = x + scene.hero.width * 0.45
		return turnEnd + run * math.clamp((stop.X.Scale - front) / distance, 0, 1)
	end

	-- He paws the ground.
	scene.holdPose(CHARGE_TIME + 0.05)
	FighterScene.pop(ground, "Dust", pieces.dust, home - UDim2.fromScale(scene.hero.width * 0.35, 0), 0.05, {
		anchor = Vector2.new(0.6, 1),
		from = 0.5,
		to = 1,
		time = 0.45,
	})

	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	local riders: { ImageLabel } = {}
	-- The push in front of his horn and the trail behind him ride with him; `back` turns them round.
	local function ride(back: boolean)
		for _, art in riders do
			art:Destroy()
		end
		table.clear(riders)
		local frameSize = flyer.frame.Size
		local function add(name: string, piece: FighterScene.Piece?, x: number, anchorX: number, zIndex: number)
			if piece == nil then
				return
			end
			local art = FighterScene.image(name, piece, zIndex, flyer.frame)
			art.AnchorPoint = Vector2.new(if back then 1 - anchorX else anchorX, 0.5)
			art.Size = UDim2.fromScale(piece.size.X.Scale / frameSize.X.Scale, piece.size.Y.Scale / frameSize.Y.Scale)
			art.Position = UDim2.fromScale(if back then 1 - x else x, 1 - RIDE_LEVEL)
			art.Rotation = if back then 180 else 0
			art.ImageTransparency = 0.15
			FighterScene.grow(art, 0.5, 1, 0.1)
			FighterScene.tweenLater(run, art, 0.12, { ImageTransparency = 1 })
			table.insert(riders, art)
		end
		add("Trail", pieces.trail, 0.25, 1, 3)
		add("Push", pieces.push, 0.85, 0.3, 5)
	end
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.setHidden(true, flyer)
		flyer.frame.Visible = true
		FighterScene.tween(flyer.frame, run, { Position = stop }, Enum.EasingStyle.Linear)
		ride(false)
	end)
	-- He skids round past the back enemy and charges back.
	FighterScene.pop(ground, "Dust", pieces.dust, stop, CHARGE_TIME + run - 0.05, {
		anchor = Vector2.new(0.5, 1),
		from = 0.5,
		to = 1.2,
		time = 0.5,
	})
	FighterScene.after(holder, turnEnd, function()
		face(flyer, true)
		FighterScene.tween(flyer.frame, run, { Position = home }, Enum.EasingStyle.Linear)
		ride(true)
	end)

	-- Each enemy as his horn passes it, out and back.
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local hits = FighterScene.hitsOn(scene, index)
		local out = outAt(spot.feet.X.Scale - spot.width * 0.3)
		local returning = backAt(spot.feet.X.Scale + spot.width * 0.3)
		local first = number == 1
		FighterScene.pop(holder, "Burst", if first then pieces.burst else pieces.burst2, spot.center, out, {
			from = 0.3,
			to = if first then 1.15 else 1,
			time = if first then 0.5 else 0.35,
			zIndex = 6,
		})
		FighterScene.pop(ground, "Crack", pieces.crack, spot.feet, out, { from = 0.5, to = 1, time = 1.2 })
		FighterScene.rise(
			holder,
			"Rocks",
			pieces.rocks,
			spot.feet,
			out + 0.02,
			{ rise = 0.1, hold = 0.3, sink = 0.2 },
			3,
			0.7
		)
		FighterScene.pop(
			holder,
			"Burst",
			pieces.burst2,
			spot.center,
			returning,
			{ from = 0.3, to = 0.9, time = 0.35, zIndex = 6 }
		)
		FighterScene.after(holder, out, function()
			if hits[1] then
				hits[1].land()
			end
			if first then
				scene.impact(spot.center)
			end
		end)
		FighterScene.after(holder, returning, function()
			for pass = 2, #hits do
				hits[pass].land()
			end
		end)
	end

	-- Home: he skids to a stop in his place.
	local arrive = turnEnd + run
	FighterScene.pop(ground, "Dust", pieces.dust, home, arrive - 0.05, {
		anchor = Vector2.new(0.4, 1),
		from = 0.5,
		to = 1,
		time = 0.45,
	})
	FighterScene.after(holder, arrive, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	SceneClock.delay(arrive + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return IronhornCharge
