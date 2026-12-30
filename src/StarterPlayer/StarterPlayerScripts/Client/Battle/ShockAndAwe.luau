--!strict
-- Scorched General's Shock and Awe: both fists into the ground. Fire goes up in front of him, then further, then
-- under them, and then the two biggest eruptions over the whole line. When the smoke's gone they're still staring.
-- One that stands alone is hit by the last small ones too: they come up under its feet.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)

local ShockAndAwe = {}

local LIFT, SLAM = 0.2, 0.1
local STEP = 0.11
local STEPS = 4
-- Between the last of the small ones and the big ones: nothing at all.
local BREATH = 0.2
local FEET = Vector2.new(0.5, 1)

function ShockAndAwe.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "ShockAndAwe", 3)
	local g = FX.holder(scene.groundLayer, "ShockAndAweFloor", 3)
	local home = scene.home()
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local flyer = FX.flyer(h, scene.poses.attack, home)
	scene.setHidden(true, flyer)

	-- Up on his toes, and down.
	FX.tween(flyer.frame, LIFT, { Position = home - UDim2.fromScale(0, 0.1) })
	FX.after(h, LIFT, function()
		FX.showPose(flyer, scene.poses.ultimate)
		FX.tween(flyer.frame, SLAM, { Position = home }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	local start = LIFT + SLAM
	local fists = home + UDim2.fromScale(0.04, 0.012)
	FX.pop(g, "Lava", p.lava, fists, start, { from = 0.3, to = 0.85, time = 1.6 })
	FX.pop(g, "Ring", p.ring, fists, start, { from = 0.3, to = 1.1, time = 0.4 })
	FX.pop(h, "First", p.jet, fists, start, { from = 0.3, to = 0.6, time = 0.4, zIndex = 6, anchor = FEET })

	-- Shock: each one further, and bigger.
	local middle = UDim2.fromScale((left + right) / 2, floor + 0.02)
	local kinds = { p.jet, p.column, p.jet, p.triple }
	local early = if #scene.targets == 1 then math.min(#scene.hits - 1, STEPS - 1) else 0
	for i = 1, STEPS do
		local t = start + STEP * i
		local at = FX.lerp(fists, middle, math.min(1, i / (STEPS - math.max(early - 1, 0))))
		local hit = if i > STEPS - early then scene.hits[i - (STEPS - early)] else nil
		if hit then
			FX.after(h, t, function()
				hit.land()
				FX.carry(h, hit.spot, STEP * 0.9, function(s)
					return UDim2.fromScale(0, -0.05 * math.sin(s * math.pi)), 7 * (if i % 2 == 0 then 1 else -1)
				end)
			end)
		end
		FX.pop(h, "Up", kinds[i], at, t, {
			from = 0.25,
			to = 0.55 + 0.14 * i,
			time = 0.42,
			zIndex = 5,
			anchor = FEET,
		})
		FX.pop(g, "Burn", p.lava, at, t, { from = 0.3, to = 0.5 + 0.08 * i, time = 1 })
		FX.pop(h, "Rocks", p.rocks, at - UDim2.fromScale(0, 0.12), t + 0.04, { from = 0.4, to = 0.8, time = 0.35 })
	end
	local all = start + STEP * STEPS
	for _, spot in if early > 0 then {} else scene.targets do
		FX.after(h, all, function()
			-- They look down.
			FX.carry(h, spot, BREATH, function(s)
				return UDim2.fromScale(0.003 * math.sin(s * 60), 0), 0
			end)
		end)
	end

	-- Awe.
	local boom = all + BREATH
	Art.wash(g, Color3.fromRGB(60, 18, 0), 0.62, boom + 0.55)
	FX.after(h, boom, function()
		scene.impact(middle - UDim2.fromScale(0, 0.2))
	end)
	FX.pop(h, "Mountain", p.mountain, middle, boom, { from = 0.2, to = 1.75, time = 1, zIndex = 6, anchor = FEET })
	FX.pop(h, "Triple", p.triple, middle, boom + 0.07, { from = 0.2, to = 2.15, time = 1, zIndex = 5, anchor = FEET })
	FX.pop(h, "Star", p.star, middle - UDim2.fromScale(0, 0.12), boom, { from = 0.4, to = 2, time = 0.35, zIndex = 9 })
	FX.pop(g, "Wide", p.wide, middle, boom, { from = 0.4, to = 2.3, time = 0.7 })
	for i, hit in scene.hits do
		if i <= early then
			continue
		end
		local spot = hit.spot
		local t = boom + 0.02 * (i - 1 - early)
		FX.after(h, t, function()
			hit.land()
			FX.carry(h, spot, 0.62, function(s)
				return UDim2.fromScale(0, -0.2 * math.sin(s * math.pi)), 32 * math.sin(s * math.pi * 2)
			end)
		end)
		FX.pop(h, "Column", p.column, spot.feet + UDim2.fromScale(0, 0.012), t, {
			from = 0.25,
			to = 0.85,
			time = 0.6,
			zIndex = 7,
			anchor = FEET,
		})
	end
	for i = -3, 3 do
		if i ~= 0 then
			local to = middle + UDim2.fromScale(0.085 * i, 0)
			local height = 0.36 + 0.05 * math.abs(i)
			FX.arc(h, "Rock", p.rocks, middle, to, height, 0.85, boom, 110 * i)
		end
	end
	-- The smoke goes up slowly.
	for i = -1, 1 do
		FX.after(h, boom + 0.55, function()
			if p.smoke and p.dust then
				local art = FX.image("Smoke", if i == 0 then p.smoke else p.dust, 8, h)
				art.AnchorPoint = FEET
				art.Position = middle + UDim2.fromScale(0.13 * i, 0.01)
				art.ImageTransparency = 0.1
				FX.grow(art, 0.7, 1.35, 0.5)
				FX.tween(art, 0.9, { Position = art.Position - UDim2.fromScale(0, 0.12) })
				FX.fade(art, 0.6, 0.3)
			end
		end)
	end
	FX.after(h, boom + 0.75, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return ShockAndAwe
