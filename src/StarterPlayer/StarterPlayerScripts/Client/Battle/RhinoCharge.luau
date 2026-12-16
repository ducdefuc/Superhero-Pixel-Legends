--!strict
-- Rino's Rhino Charge (T1, 2026-12-12): he paws the ground, dust kicking up behind him, then lowers
-- his horn (his charge pose, the ultimate pose) and charges straight through the whole line, speed
-- lines streaming behind him and a white push of air in front. The front enemy takes a huge burst as
-- his horn rams it (the impact; it's the one stunned); each enemy after it takes a burst as he
-- tramples through, and a trail of dust rolls along the ground behind him. Past the back enemy he
-- skids to a stop in a cloud of dust and rocks, then runs home. His Guard shows after it (its status
-- icon). Pieces: lines, push, burst, burst2, burst3, dust, trail, skid, rock.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local CHARGE_TIME = 0.4
-- How fast he charges, in canvas widths a second, and the least time the charge takes.
local CHARGE_SPEED = 1.3
local MIN_RUN = 0.3
-- He stops this far (his widths) past the back enemy.
local OVERRUN = 0.6
-- The push and the lines sit this high on him (his heights).
local PUSH_LEVEL = 0.4
local SKID_TIME = 0.25
local HOME_TIME = 0.35
local HOME_LIFT = 0.3

local RhinoCharge = {}

function RhinoCharge.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "RhinoCharge", 3)
	local ground = FighterScene.holder(scene.groundLayer, "RhinoChargeGround", 3)
	local home = scene.home()
	local height = scene.hero.height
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
	local back: Spot = scene.targets[order[#order]]
	local stop = UDim2.fromScale(back.feet.X.Scale + scene.hero.width * OVERRUN, home.Y.Scale)
	local distance = math.max(stop.X.Scale - home.X.Scale, 0.01)
	local run = math.max(MIN_RUN, distance / CHARGE_SPEED)
	-- When his front (horn) reaches the canvas X `x`.
	local function reach(x: number): number
		local front = x - scene.hero.width * 0.45
		return CHARGE_TIME + run * math.clamp((front - home.X.Scale) / distance, 0, 1)
	end

	-- He paws the ground: dust kicks up behind him.
	scene.holdPose(CHARGE_TIME + 0.05)
	FighterScene.pop(ground, "Dust", pieces.dust, home - UDim2.fromScale(scene.hero.width * 0.3, 0), 0.05, {
		anchor = Vector2.new(0.6, 1),
		from = 0.5,
		to = 1,
		time = 0.45,
	})
	FighterScene.pop(ground, "Dust", pieces.dust, home - UDim2.fromScale(scene.hero.width * 0.4, 0), 0.22, {
		anchor = Vector2.new(0.6, 1),
		from = 0.6,
		to = 1.1,
		time = 0.45,
	})

	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
		FighterScene.tween(flyer.frame, run, { Position = stop }, Enum.EasingStyle.Linear)
		-- The push in front of his horn and the lines behind him ride with him.
		local frameSize = flyer.frame.Size
		local function ride(name: string, piece: FighterScene.Piece?, x: number, anchorX: number, zIndex: number)
			if piece == nil then
				return
			end
			local art = FighterScene.image(name, piece, zIndex, flyer.frame)
			art.AnchorPoint = Vector2.new(anchorX, 0.5)
			art.Size = UDim2.fromScale(piece.size.X.Scale / frameSize.X.Scale, piece.size.Y.Scale / frameSize.Y.Scale)
			art.Position = UDim2.fromScale(x, 1 - PUSH_LEVEL)
			art.ImageTransparency = 0.2
			FighterScene.grow(art, 0.5, 1, 0.1)
			FighterScene.tweenLater(run, art, 0.12, { ImageTransparency = 1 })
		end
		ride("Lines", pieces.lines, 0.2, 1, 3)
		ride("Push", pieces.push, 0.85, 0.3, 5)
	end)

	-- A trail of dust rolls along behind him.
	local trail = pieces.trail
	if trail then
		local puffs = math.clamp(math.floor(distance / trail.size.X.Scale * 2), 2, 6)
		for step = 1, puffs do
			local share = step / (puffs + 1)
			local at = UDim2.fromScale(home.X.Scale + distance * share, home.Y.Scale)
			FighterScene.pop(ground, "Trail", trail, at, CHARGE_TIME + run * share, {
				anchor = Vector2.new(0.5, 1),
				from = 0.5,
				to = 0.9,
				time = 0.6,
			})
		end
	end

	-- Each enemy as his horn reaches it: the front one rammed hardest.
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local at = reach(spot.feet.X.Scale - spot.width * 0.3)
		local first = number == 1
		FighterScene.pop(
			holder,
			"Burst",
			if first then pieces.burst elseif number % 2 == 0 then pieces.burst2 else pieces.burst3,
			spot.center,
			at,
			{ from = 0.3, to = if first then 1.15 else 1, time = if first then 0.5 else 0.35, zIndex = 6 }
		)
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if first then
				scene.impact(spot.center)
			end
		end)
	end

	-- He skids to a stop past the back enemy, rocks flying, then runs home.
	local halt = CHARGE_TIME + run
	FighterScene.pop(ground, "Skid", pieces.skid, stop, halt - 0.05, {
		anchor = Vector2.new(0.5, 1),
		from = 0.5,
		to = 1.1,
		time = 0.6,
	})
	for side = -1, 1, 2 do
		local from = stop - UDim2.fromScale(0, height * 0.15)
		local to = UDim2.fromScale(stop.X.Scale + 0.05 * side, stop.Y.Scale)
		FighterScene.arc(holder, "Rock", pieces.rock, from, to, 0.1, 0.45, halt - 0.03, 200 * side)
	end
	local leave = halt + SKID_TIME
	FighterScene.after(holder, leave, function()
		FighterScene.showPose(flyer, scene.poses.idle)
		FighterScene.hop(flyer, home, HOME_TIME, height * HOME_LIFT)
	end)
	FighterScene.after(holder, leave + HOME_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	SceneClock.delay(leave + HOME_TIME + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return RhinoCharge
