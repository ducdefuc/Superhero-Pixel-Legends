--!strict
-- Elevated Evolusionary throws a singularity into the formation. Only the
-- sprites move toward it. The simulation keeps each hero's battle position.
local FX = require(script.Parent.Parent.FighterScene)
local Kit = require(script.Parent.BossKit)
local ASPECT = require(script.Parent.Parent.BattleLayout).ASPECT

local GravitonCollapse = {}
local xy = UDim2.fromScale
local colors = { Color3.fromRGB(177, 88, 255), Color3.fromRGB(255, 118, 255), Color3.fromRGB(249, 231, 255) }
local LIFE = 2.38
local PULL = 0.76
local COLLAPSE = 1.39

-- All the particles fall on the same beat, through two spiral arms.
local function spiral(layer: Frame, at: UDim2, direction: number)
	local motes: { Frame } = {}
	for i = 1, 28 do
		motes[i] = Kit.pixel(layer, at, if i % 3 == 0 then 0.011 else 0.006, colors[i % 3 + 1], 4)
	end
	FX.travel(layer, COLLAPSE - 0.51, function(u)
		for i, mote in motes do
			local t = i / #motes
			local angle = (i % 2 + t + direction * 2.6 * u * u) * math.pi
			local radius = (0.16 + 0.31 * t) * (1 - u * u)
			mote.Position = at + xy(math.cos(angle) * radius / ASPECT, math.sin(angle) * radius * 0.7)
			mote.Rotation = math.deg(angle)
			mote.BackgroundTransparency = math.max(0, 1 - 5 * u)
			if u >= 1 then
				mote:Destroy()
			end
		end
	end)
end

function GravitonCollapse.play(scene: FX.Scene, cast: Kit.Cast)
	local p = scene.pieces
	local sky = FX.holder(scene.groundLayer, "GravitySky", LIFE)
	local front = FX.holder(scene.effectLayer, "GravitonCollapse", LIFE)
	scene.holdPose(1.46)
	Kit.wash(sky, Color3.fromRGB(13, 0, 38), 0.89, 1.63)

	local hand = scene.onHero(Vector2.new(-0.49, 0.71))
	local at = FX.middle(scene.targets) - xy(0, 0.045)
	if #scene.targets == 1 then
		at += xy(0.083, 0)
	end
	local size = if cast.awakened then 0.56 else 0.46
	local orb = FX.image("Orb", Kit.sized(p.orb, 0.17), 5, front)
	orb.Position = hand
	FX.grow(orb, 0.04, 1, 0.21, Enum.EasingStyle.Back)
	Kit.burst(front, hand, 0.15, colors, 12)
	FX.tweenLater(0.18, orb, 0.33, { Position = at, Rotation = -185 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	FX.after(front, 0.51, function()
		local well = FX.image("GravityWell", Kit.sized(p.well, size), 2, sky)
		well.Position = at
		FX.tween(well, COLLAPSE - 0.51, { Rotation = -305 }, Enum.EasingStyle.Linear)
		local scale = FX.grow(well, 0.24, 1, 0.43)
		FX.tweenLater(0.68, scale, 0.2, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.tween(orb, 0.52, { Size = Kit.sized(p.orb, 0.24).size, Rotation = 95 })
		FX.tweenLater(0.59, orb, 0.28, { Size = xy(0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		spiral(front, at, 1)
		if cast.awakened then
			spiral(sky, at, -1)
			Kit.hold(sky, "OuterWell", Kit.sized(p.well, 0.7), at, 0, 0.86, { spin = 165, zIndex = 1, out = 0.22 })
		end
	end)

	for side = -1, 1, 2 do
		local art = if side < 0 then p.chevronsRight else p.chevronsLeft
		for i = 0, 1 do
			FX.after(front, 0.58 + i * 0.225, function()
				local arrow = FX.image("GravityPull", Kit.sized(art, 0.136), 3, front)
				arrow.Position = at + xy(side * 0.23, 0)
				FX.grow(arrow, 0.2, 1, 0.13)
				FX.tween(arrow, 0.49, { Position = at }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				FX.fade(arrow, 0.15, 0.34)
			end)
		end
	end
	FX.after(front, PULL, function()
		for i, spot in scene.targets do
			-- Boss knockback runs to the left for positive distances.
			local dx = Kit.center(spot).X.Scale - at.X.Scale
			scene.knockBack(i, math.clamp(0.46 * dx / math.max(spot.width, 0.001), -1, 1))
		end
	end)
	FX.after(front, COLLAPSE, function()
		FX.pop(front, "Collapse", Kit.sized(p.xSlash, size * 1.35), at, 0, { from = 0.09, time = 0.52, zIndex = 6 })
		Kit.burst(front, at, 0.49, colors, 32)
		for _, hit in scene.hits do
			hit.land()
		end
		scene.impact(at)
		scene.heal()
	end)
end

return GravitonCollapse
