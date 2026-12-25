--!strict
-- Gamma Justicar's Fourth Wall: she walks up to the player, punches the screen until it cracks and
-- climbs out of the picture. Nothing can touch her there. A second later she comes back in through
-- the top, on everyone's heads.

local FX = require(script.Parent.FighterScene)

local FourthWall = {}

local FEET = Vector2.new(0.5, 1)
local PUNCH = 0.4
local GONE = 0.62
local LAND = 1.28
local AFTERSHOCK = 1.62

function FourthWall.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "FourthWall", 2.95)
	local g = FX.holder(scene.groundLayer, "Landing", 2.95)
	local home = scene.home()
	local glass = UDim2.fromScale(0.49, 0.52)
	local body = FX.flyer(h, scene.poses.attack, home)
	body.frame.ZIndex = 7
	scene.setHidden(true, body)

	-- Up to the glass: she grows as she comes nearer.
	local size = scene.poses.attack.size
	FX.tween(body.frame, 0.3, {
		Position = UDim2.fromScale(0.4, 0.86),
		Size = UDim2.fromScale(size.X.Scale * 2, size.Y.Scale * 2),
	}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	FX.pop(
		h,
		"Fist",
		p.fist,
		glass - UDim2.fromScale(0.04, 0),
		PUNCH - 0.08,
		{ from = 0.8, to = 1.6, time = 0.18, zIndex = 8 }
	)
	FX.after(h, PUNCH, function()
		if scene.shake then
			scene.shake(0.8)
		end
	end)
	-- The cracks stay on the screen until she's back.
	FX.pop(h, "Wall", p.wall, glass, PUNCH, { from = 0.4, to = 1.9, time = 1.7, zIndex = 8 })
	FX.pop(h, "Flash", p.burst, glass, PUNCH, { from = 0.4, to = 2.2, time = 0.24, zIndex = 9 })
	FX.after(h, GONE - 0.12, function()
		FX.tween(body.frame, 0.12, {
			Position = UDim2.fromScale(0.44, 1.35),
			Size = UDim2.fromScale(size.X.Scale * 3, size.Y.Scale * 3),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.tween(body.picture, 0.12, { ImageTransparency = 1 })
	end)
	-- Her health bar goes with her.
	FX.after(h, GONE, function()
		body.frame.Visible = false
	end)
	for i = 1, 4 do
		FX.arc(
			h,
			"Chip",
			if i % 2 == 0 then p.rock else p.stone,
			glass,
			UDim2.fromScale(glass.X.Scale + 0.13 * (i - 2.5), 1.05),
			0.12,
			0.7,
			PUNCH + 0.03 * i,
			240 * (i - 2.5)
		)
	end

	-- In from the top.
	local middle = FX.middleFeet(scene)
	FX.pop(g, "Shadow", p.seal, middle, LAND - 0.42, { from = 1.4, to = 0.5, time = 0.42 })
	FX.after(h, LAND - 0.2, function()
		FX.showPose(body, scene.poses.ultimate)
		body.frame.Visible = true
		body.frame.ZIndex = 4
		body.frame.Size = scene.poses.ultimate.size
		body.frame.Position = UDim2.fromScale(middle.X.Scale, -0.05)
		body.picture.ImageTransparency = 0
		FX.tween(body.frame, 0.2, { Position = middle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	FX.after(h, LAND, function()
		scene.impact(middle - UDim2.fromScale(0, 0.12))
	end)
	FX.pop(g, "Fissure", p.fissure, middle, LAND, { from = 0.3, to = 1.6, time = 1.2 })
	FX.pop(g, "Ring", p.ring, middle, LAND, { from = 0.2, to = 1.35, time = 0.55 })
	FX.pop(h, "Slam", p.slam, middle, LAND, { anchor = FEET, from = 0.3, to = 1.1, time = 0.55, zIndex = 5 })

	-- Every enemy's first hit is the landing, its second the aftershock.
	local struck: { [number]: number } = {}
	for _, hit in scene.hits do
		local pass = (struck[hit.target] or 0) + 1
		struck[hit.target] = pass
		local away = math.abs(hit.spot.feet.X.Scale - middle.X.Scale)
		local t = (if pass == 1 then LAND else AFTERSHOCK) + away * 0.4
		FX.after(h, t, hit.land)
		if pass == 1 then
			FX.pop(h, "Jets", p.jets, hit.spot.feet, t, { anchor = FEET, from = 0.4, to = 1, time = 0.38, zIndex = 5 })
		else
			FX.pop(
				h,
				"Flare",
				p.flare,
				hit.spot.feet,
				t,
				{ anchor = FEET, from = 0.4, to = 1.15, time = 0.42, zIndex = 5 }
			)
		end
	end
	FX.pop(h, "Spikes", p.spikes, middle, AFTERSHOCK, { anchor = FEET, from = 0.4, to = 1.9, time = 0.45, zIndex = 4 })
	FX.after(h, AFTERSHOCK + 0.2, function()
		FX.showPose(body, scene.poses.idle)
		FX.hop(body, scene.home(), 0.36, 0.24)
	end)
	FX.after(h, AFTERSHOCK + 0.56, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return FourthWall
