--!strict
-- Speedy Silver's Mach Blitz: he's gone in a blur, an afterimage left where he stood; a streak
-- of him races through the enemies' line from front to back, again and again (one run per pass,
-- each enemy's hit landing as he passes it, with a flash). Then he's back in his place. Pieces:
-- runner, streak, afterimage, burst.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene

local RUN_TIME = 0.24
local RUN_GAP = 0.05
-- How far before the front enemy each run starts and past the back one it ends, in canvas widths.
local RUN_MARGIN = 0.1

local MachBlitz = {}

function MachBlitz.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "MachBlitz", 3.5)
	FighterScene.pop(holder, "Afterimage", pieces.afterimage, scene.hero.center, 0, { from = 1, to = 1, time = 0.5 })
	-- The hits in runs: the battle hits the line front to back once per pass.
	local runs: { { FighterScene.Hit } } = {}
	local last = math.huge
	for _, hit in scene.hits do
		if hit.target <= last then
			table.insert(runs, {})
		end
		table.insert(runs[#runs], hit)
		last = hit.target
	end
	local startX, endX, y = math.huge, -math.huge, 0
	for _, spot in scene.targets do
		startX = math.min(startX, spot.feet.X.Scale)
		endX = math.max(endX, spot.feet.X.Scale)
		y += spot.feet.Y.Scale
	end
	startX -= RUN_MARGIN
	endX += RUN_MARGIN
	y /= #scene.targets
	-- One moving copy for all passes so the plate disappears with him between runs.
	local runner = pieces.runner
	local startAt = UDim2.fromScale(startX, y)
	local scale = scene.hero.height * 0.8 / runner.size.Y.Scale
	local flyer = FighterScene.flyer(holder, {
		image = runner.image,
		rectOffset = Vector2.zero,
		rectSize = Vector2.zero,
		size = UDim2.fromScale(runner.size.X.Scale * scale, runner.size.Y.Scale * scale),
	}, startAt)
	flyer.frame.Visible = false
	scene.setHidden(true, flyer)
	for number, run in runs do
		local start = (number - 1) * (RUN_TIME + RUN_GAP)
		FighterScene.after(holder, start, function()
			flyer.frame.Position = startAt
			flyer.frame.Visible = true
			FighterScene.tween(flyer.frame, RUN_TIME, { Position = UDim2.fromScale(endX, y) }, Enum.EasingStyle.Linear)
			FighterScene.after(holder, RUN_TIME, function()
				flyer.frame.Visible = false
			end)
			local streak = pieces.streak
			if streak then
				local trail = FighterScene.image("Streak", streak, 3, holder)
				trail.AnchorPoint = Vector2.new(1, 1)
				trail.Position = UDim2.fromScale(startX, y - 0.02)
				FighterScene.tween(
					trail,
					RUN_TIME,
					{ Position = UDim2.fromScale(endX, y - 0.02) },
					Enum.EasingStyle.Linear
				)
				FighterScene.fade(trail, RUN_TIME / 2, RUN_TIME)
			end
		end)
		for _, hit in run do
			local share = (hit.spot.feet.X.Scale - startX) / (endX - startX)
			local at = start + share * RUN_TIME
			FighterScene.pop(holder, "Burst", pieces.burst, hit.spot.center, at, { time = 0.25 })
			SceneClock.delay(at, function()
				if number == 1 and hit == run[1] then
					scene.impact(hit.spot.center)
				end
				hit.land()
			end)
		end
	end
	SceneClock.delay(#runs * (RUN_TIME + RUN_GAP), function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return MachBlitz
