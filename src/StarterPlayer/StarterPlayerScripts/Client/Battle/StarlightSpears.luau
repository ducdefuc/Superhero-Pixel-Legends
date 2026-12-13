--!strict
-- Each spear flies through the line in one pass. The three launch heights
-- converge on the first enemy, then the points follow the living targets.
local FX = require(script.Parent.FighterScene)
local StarlightSpears = {}

function StarlightSpears.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "StarlightSpears", 2.85)
	local h = scene.hero.height
	local flyer = FX.flyer(layer, scene.poses.ultimate, scene.home())
	scene.setHidden(true, flyer)
	local stance = FX.fromFeet(FX.strikeFeet(scene, scene.targets[1], 0), h, Vector2.new(-0.68, 0))
	FX.hop(flyer, stance, 0.32, h * 0.4)
	local focus = FX.fromFeet(stance, h, Vector2.new(0.56, 0.5))
	FX.pop(layer, "Crest", p.crest, focus, 0.22, { time = 0.72 })
	local passes: { { FX.Hit } } = {}
	local previous = math.huge
	for _, hit in scene.hits do
		if hit.target <= previous then
			table.insert(passes, {})
		end
		table.insert(passes[#passes], hit)
		previous = hit.target
	end
	local spears = { p.swift, p.spear, p.comet }
	for i, run in passes do
		local delay = 0.53 + (i - 1) * 0.38
		local start = focus + UDim2.fromScale(0, (i - 2) * h * 0.4)
		FX.pop(layer, "Star", p.star, start, delay - 0.18, { time = 0.28, zIndex = 6 })
		FX.after(layer, delay, function()
			FX.showPose(flyer, scene.poses.attack)
			FX.after(layer, 0.17, function()
				FX.showPose(flyer, scene.poses.ultimate)
			end)
			local spear = FX.image("Spear", spears[i], 5, layer)
			spear.AnchorPoint = Vector2.new(0.98, 0.5)
			local last = run[#run].spot
			local finish = FX.on(last, Vector2.new(1.32, 0.5))
			local nextHit = 1
			FX.travel(layer, 0.66, function(t)
				local step = t * (#run + 1)
				local j = math.min(math.floor(step) + 1, #run + 1)
				local from = if j == 1 then start else run[j - 1].spot.center
				local to = if j > #run then finish else run[j].spot.center
				spear.Position = FX.lerp(from, to, step - j + 1)
				spear.ImageTransparency = math.clamp((t - 0.86) / 0.14, 0, 1)
				while nextHit <= #run and nextHit <= step do
					local hit = run[nextHit]
					hit.land()
					local big = i == #passes and nextHit == #run
					FX.pop(
						layer,
						"Starlight",
						if big then p.burst else p.flash,
						hit.spot.center,
						0,
						{ time = if big then 0.46 else 0.24, zIndex = 6 }
					)
					if big then
						scene.impact(hit.spot.center)
					end
					nextHit += 1
				end
				if t == 1 then
					spear:Destroy()
				end
			end)
		end)
	end
	local back = 1.2 + (#passes - 1) * 0.38
	FX.after(layer, back, function()
		FX.showPose(flyer, scene.poses.idle)
		FX.hop(flyer, scene.home(), 0.36, h * 0.32)
	end)
	FX.after(layer, back + 0.38, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end
return StarlightSpears
