--!strict
-- Elektri's No Witnesses: she cuts through the whole line in one dash, then vanishes and comes out
-- of the dark behind the weakest enemy. If it falls she vanishes again, and the next one is hers.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)

local NoWitnesses = {}

local DASH = 0.16
local DASH_TIME = 0.3
local HUNT = 0.82
local HUNT_GAP = 0.33

function NoWitnesses.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "NoWitnesses", 2.95)
	local home = scene.home()
	local body = FX.flyer(h, scene.poses.attack, home)
	scene.setHidden(true, body)

	-- The dash hits each enemy once. The first enemy struck again is where the hunt starts.
	local seen: { [number]: boolean } = {}
	local opening = 0
	for _, hit in scene.hits do
		if seen[hit.target] then
			break
		end
		seen[hit.target] = true
		opening += 1
	end
	local hunts = #scene.hits - opening
	Art.wash(h, Color3.fromRGB(12, 13, 20), 0.62, HUNT + HUNT_GAP * hunts + 0.1)

	local last = scene.targets[#scene.targets]
	local past = UDim2.fromScale(last.feet.X.Scale + last.width * 0.7, home.Y.Scale)
	local reach = math.max(past.X.Scale - home.X.Scale, 0.01)
	FX.pop(h, "Glint", p.glint, scene.heroFront, 0.02, { to = 1.6, time = 0.2 })
	FX.after(h, DASH, function()
		FX.tween(body.frame, DASH_TIME, { Position = past }, Enum.EasingStyle.Linear)
	end)
	for i = 1, opening do
		local hit = scene.hits[i]
		local t = DASH + DASH_TIME * math.clamp((hit.spot.feet.X.Scale - home.X.Scale) / reach, 0, 1)
		FX.after(h, t, hit.land)
		FX.pop(
			h,
			"Slash",
			if i % 2 == 0 then p.double else p.slash,
			hit.spot.center,
			t,
			{ to = 1.05, time = 0.32, rotation = if i % 2 == 0 then 160 else -18, zIndex = 5 }
		)
	end
	local middle = FX.middle(scene.targets)
	FX.pop(h, "Whirl", p.whirl, middle, DASH + DASH_TIME, { from = 0.5, to = 1.1, time = 0.4, rotation = -12 })
	FX.after(h, DASH + DASH_TIME + 0.06, function()
		FX.tween(body.picture, 0.12, { ImageTransparency = 1 })
	end)
	if hunts == 0 then
		FX.after(h, DASH + DASH_TIME, function()
			scene.impact(middle)
		end)
	end

	for i = 1, hunts do
		local hit = scene.hits[opening + i]
		local spot = hit.spot
		local t = HUNT + HUNT_GAP * (i - 1)
		-- Behind it, on the side away from her team, and a step above the ground.
		local behind = spot.feet + UDim2.fromScale(spot.width * 0.45, -0.02)
		FX.after(h, t - 0.07, function()
			FX.showPose(body, scene.poses.ultimate)
			-- She faces back toward it.
			body.picture.ImageRectOffset += Vector2.new(body.picture.ImageRectSize.X, 0)
			body.picture.ImageRectSize = Vector2.new(-body.picture.ImageRectSize.X, body.picture.ImageRectSize.Y)
			body.frame.Position = behind
			FX.tween(body.picture, 0.06, { ImageTransparency = 0 })
		end)
		FX.pop(h, "Dash", p.dash, spot.center + UDim2.fromScale(0.03, 0), t, { to = 0.9, time = 0.2, rotation = 180 })
		FX.pop(h, "Cross", p.cross, spot.center, t + 0.06, { from = 0.6, to = 1.15, time = 0.42, zIndex = 6 })
		FX.pop(h, "Hit", p.hit, spot.center, t + 0.08, { to = 0.95, time = 0.24, zIndex = 5 })
		FX.after(h, t + 0.06, function()
			hit.land()
			if i == hunts then
				scene.impact(spot.center)
			end
		end)
		FX.after(h, t + 0.16, function()
			FX.tween(body.picture, 0.08, { ImageTransparency = 1 })
		end)
	end
	local over = HUNT + HUNT_GAP * hunts + 0.05
	FX.after(h, over, function()
		FX.showPose(body, scene.poses.idle)
		body.frame.Position = scene.home()
		FX.tween(body.picture, 0.14, { ImageTransparency = 0 })
	end)
	FX.after(h, over + 0.15, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return NoWitnesses
