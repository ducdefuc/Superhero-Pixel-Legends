--!strict
-- Cold Soldier's Iron Arm Shockwave (designed by Codex, batch 4): in his punch pose (his ultimate
-- pose) silver bands lock down his metal arm, shoulder, elbow, knuckles, each with a glint. He
-- closes in with two low steps, plants his boots (a skid and dust behind his heel) and drives one
-- punch into the enemy at the front: its big hit and the impact, a blue-white flash at the knuckles
-- and a broad silver blast. The blow sends three curved pressure bands on through the line at rib
-- height; the leading one pinches thin as it passes through each enemy behind (its smaller hit,
-- with a glint) and opens again between them. The bands fade past the last enemy and he hops home.
-- Pieces: latch, rearBand, middleBand, crest, bootScrape, dust, punchFlash, punchShape.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

-- His arm in his punch pose, shoulder to knuckles, and his rear heel, in his heights from his feet.
local ARM = { Vector2.new(0.02, 0.62), Vector2.new(0.2, 0.62), Vector2.new(0.4, 0.62) }
local HEEL = Vector2.new(-0.22, 0.02)
-- When each lock on the arm closes.
local LOCK_TIMES = { 0.04, 0.14, 0.28 }
local CHARGE_TIME = 0.36
-- Two low steps take him in by STEPPED; a short step forward lands the punch at PUNCH.
local STEP_TIME = 0.17
local STEP_HEIGHT = 0.04
local STEPPED = 0.7
local PUNCH = 0.78
-- The punch's last step forward, in his heights.
local LUNGE = 0.08
-- He stops this share of the way from touching the front enemy to standing on it.
local OVERLAP = 0.1
-- The time between the bands reaching each enemy behind, smaller on a long line so it fits in
-- LINE_TIME.
local HIT_GAP = 0.13
local LINE_TIME = 0.72
-- The bands behind the leading one, how much later they follow and how see-through they are.
local TRAILS = {
	{ piece = "middleBand", lag = 0.045, transparency = 0.35 },
	{ piece = "rearBand", lag = 0.09, transparency = 0.6 },
}
-- The leading band pinches to this share of its width as it passes through an enemy.
local PINCH = 1 / 3
local PINCH_TIME = 0.03
-- Where the bands run on each enemy (its heights from its feet), and how far past the last they go
-- (his heights).
local RIB = 0.6
local OVERSHOOT = 0.35
local FADE_TIME = 0.29
local HOME_TIME = 0.36

local ArmShockwave = {}

-- Sends a band along `path` (its points and the time it reaches each, from now), then fades it.
-- When `pinch` is set the band squeezes thin at each point but the first and last.
local function band(
	holder: Frame,
	piece: Piece,
	path: { UDim2 },
	times: { number },
	transparency: number,
	pinch: boolean
)
	local label = FighterScene.image("Band", piece, 4, holder)
	label.Position = path[1]
	label.ImageTransparency = transparency
	local full = label.Size
	local thin = UDim2.fromScale(full.X.Scale * PINCH, full.Y.Scale)
	for leg = 2, #path do
		local leave = times[leg - 1]
		local arrive = times[leg]
		FighterScene.after(holder, leave, function()
			FighterScene.tween(label, arrive - leave, { Position = path[leg] }, Enum.EasingStyle.Linear)
		end)
		if pinch and leg < #path then
			FighterScene.after(holder, arrive - PINCH_TIME, function()
				FighterScene.tween(label, PINCH_TIME, { Size = thin }, Enum.EasingStyle.Quad)
			end)
			FighterScene.after(holder, arrive, function()
				FighterScene.tween(label, 0.05, { Size = full }, Enum.EasingStyle.Quad)
			end)
		end
	end
	local finish = times[#times]
	-- It starts fading once it has opened again past the last enemy.
	FighterScene.after(holder, finish - FADE_TIME + 0.05, function()
		FighterScene.tween(label, FADE_TIME - 0.05, { ImageTransparency = 1, Size = thin }, Enum.EasingStyle.Linear)
	end)
	SceneClock.delay(finish + 0.05, label.Destroy, label)
end

function ArmShockwave.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ArmShockwave", 3.5)
	local ground = FighterScene.holder(scene.groundLayer, "ArmShockwaveGround", 3.5)
	local home = scene.home()
	local height = scene.hero.height
	local count = #scene.targets
	if count == 0 then
		return
	end

	-- The front enemy takes the punch; the rest, front to back, the bands.
	local order: { number } = {}
	for index = 2, count do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	table.insert(order, 1, 1)
	local gap = math.min(HIT_GAP, LINE_TIME / math.max(1, count - 1))
	local function hitTime(number: number): number
		return PUNCH + (number - 1) * gap
	end
	local last = hitTime(count)

	-- The locks close down his arm.
	scene.holdPose(CHARGE_TIME + 0.05)
	local lockBands = { pieces.rearBand, pieces.middleBand, pieces.crest }
	for joint, at in LOCK_TIMES do
		local point = FighterScene.fromFeet(home, height, ARM[joint])
		FighterScene.pop(holder, "Latch", pieces.latch, point, at, { from = 0.4, to = 1.3, time = 0.18, zIndex = 6 })
		local piece = lockBands[joint]
		if piece then
			FighterScene.after(holder, at, function()
				local lock = FighterScene.image("Lock", piece, 5, holder)
				lock.Position = point
				local size = lock.Size
				lock.Size = UDim2.fromScale(size.X.Scale * 0.5, size.Y.Scale * 0.5)
				FighterScene.tween(lock, 0.08, { Size = UDim2.fromScale(size.X.Scale * 0.15, size.Y.Scale * 0.45) })
				FighterScene.fade(lock, 0.1, 0.06)
				SceneClock.delay(0.17, lock.Destroy, lock)
			end)
		end
	end

	-- Two low steps in, then the plant.
	local front: Spot = scene.targets[1]
	local stance = FighterScene.strikeFeet(scene, front, OVERLAP)
	local punchFeet = FighterScene.fromFeet(stance, height, Vector2.new(LUNGE, 0))
	stance = FighterScene.fromFeet(stance, height, Vector2.new(-LUNGE, 0))
	local midway = FighterScene.lerp(home, stance, 0.5)
	local flyer = FighterScene.flyer(holder, scene.poses.idle, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.setHidden(true, flyer)
		flyer.frame.Visible = true
		FighterScene.hop(flyer, midway, STEP_TIME, height * STEP_HEIGHT)
	end)
	FighterScene.after(holder, CHARGE_TIME + STEP_TIME, function()
		FighterScene.hop(flyer, stance, STEPPED - CHARGE_TIME - STEP_TIME, height * STEP_HEIGHT)
	end)
	FighterScene.pop(
		ground,
		"BootScrape",
		pieces.bootScrape,
		FighterScene.fromFeet(stance, height, HEEL),
		STEPPED - 0.02,
		{ from = 0.6, to = 1, time = 0.3, anchor = Vector2.new(0.5, 1) }
	)
	FighterScene.pop(
		ground,
		"Dust",
		pieces.dust,
		FighterScene.fromFeet(stance, height, HEEL),
		STEPPED,
		{ from = 0.4, to = 0.9, time = 0.4, anchor = Vector2.new(0.5, 1) }
	)

	-- The punch.
	FighterScene.after(holder, STEPPED, function()
		FighterScene.showPose(flyer, scene.poses.ultimate)
		FighterScene.tween(
			flyer.frame,
			PUNCH - STEPPED,
			{ Position = punchFeet },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end)
	local knuckles = FighterScene.fromFeet(punchFeet, height, ARM[3])
	local contact = FighterScene.on(front, Vector2.new(-0.15, RIB))
	FighterScene.after(holder, PUNCH, function()
		for _, hit in FighterScene.hitsOn(scene, 1) do
			hit.land()
		end
		scene.impact(front.center)
		local piece = pieces.punchShape
		if piece then
			local blast = FighterScene.image("PunchShape", piece, 3, holder)
			blast.AnchorPoint = Vector2.new(0.85, 0.5)
			blast.Position = contact
			FighterScene.grow(blast, 0.5, 1, 0.08)
			FighterScene.fade(blast, 0.18, 0)
			SceneClock.delay(0.2, blast.Destroy, blast)
		end
	end)
	FighterScene.pop(
		holder,
		"PunchFlash",
		pieces.punchFlash,
		knuckles,
		PUNCH,
		{ from = 0.3, to = 1.2, time = 0.3, zIndex = 6 }
	)
	FighterScene.pop(
		ground,
		"PunchDust",
		pieces.dust,
		FighterScene.fromFeet(punchFeet, height, HEEL),
		PUNCH,
		{ from = 0.5, to = 1.2, time = 0.5, anchor = Vector2.new(0.5, 1) }
	)

	-- The bands, from his knuckles through each enemy behind and on past the last.
	local path = { knuckles }
	local times = { PUNCH }
	for number = 2, count do
		local index = order[number]
		local spot: Spot = scene.targets[index]
		local at = hitTime(number)
		table.insert(path, FighterScene.on(spot, Vector2.new(0, RIB)))
		table.insert(times, at)
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)
		FighterScene.pop(
			holder,
			"Glint",
			pieces.latch,
			FighterScene.on(spot, Vector2.new(0, RIB)),
			at,
			{ from = 0.5, to = 1.4, time = 0.2, rotation = 90, zIndex = 6 }
		)
	end
	local beyond = path[#path]
	local past = FighterScene.fromFeet(beyond, height, Vector2.new(OVERSHOOT, 0))
	table.insert(path, UDim2.fromScale(math.min(0.98, past.X.Scale), beyond.Y.Scale))
	table.insert(times, last + FADE_TIME)
	local crest = pieces.crest
	if crest then
		local leading = table.clone(times)
		for leg, at in leading do
			leading[leg] = at - PUNCH
		end
		FighterScene.after(holder, PUNCH, function()
			band(holder, crest, path, leading, 0, true)
		end)
	end
	for _, trail in TRAILS do
		local piece = pieces[trail.piece]
		if piece then
			local trailing = table.clone(times)
			for leg, at in trailing do
				trailing[leg] = at - PUNCH
			end
			FighterScene.after(holder, PUNCH + trail.lag, function()
				band(holder, piece, path, trailing, trail.transparency, false)
			end)
		end
	end

	-- He drops his arm and hops home.
	local back = math.max(1.1, last + 0.1)
	FighterScene.after(holder, back, function()
		FighterScene.showPose(flyer, scene.poses.idle)
		FighterScene.hop(flyer, scene.home(), HOME_TIME, height * 0.1)
	end)
	FighterScene.after(holder, back + HOME_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
		FighterScene.pop(
			holder,
			"Wrist",
			pieces.latch,
			FighterScene.fromFeet(home, height, ARM[3]),
			0,
			{ from = 1, to = 0.3, time = 0.3, zIndex = 6 }
		)
	end)
	-- If the scene is cut short, he still shows again.
	SceneClock.delay(back + HOME_TIME + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return ArmShockwave
