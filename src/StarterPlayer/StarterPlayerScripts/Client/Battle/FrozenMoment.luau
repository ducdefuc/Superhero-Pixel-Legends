--!strict
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local m = {}
function m.ghost(root: Frame, piece: FX.Piece?)
	local old = root:FindFirstChild("SpeedEcho")
	if old then
		old:Destroy()
	end
	if not piece then
		return
	end
	local echo = FX.image("SpeedEcho", piece, 1, root)
	echo.Position = UDim2.fromScale(-0.15, 0.5)
	echo.Size = UDim2.fromScale(1.13, 1)
	echo.ImageTransparency = 0.36
	echo.ImageColor3 = Color3.fromRGB(102, 218, 255)
	game:GetService("TweenService")
		:Create(
			echo,
			SceneClock.tweenInfo(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ ImageTransparency = 0.64 }
		)
		:Play()
end
function m.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "FrozenMoment", 2)
	local home = scene.home()
	local body = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, body)
	FX.pop(h, "Rush", p.rush, scene.hero.center, 0, { time = 0.28, to = 1.18 })
	-- The stationary speed lines release together, including over late arrivals.
	for i, spot in scene.screenEnemies or scene.targets do
		local lines = FX.image("FrozenWind", p.wind, 1, h)
		lines.Position = spot.center
		lines.ImageTransparency = 0.48
		lines.Rotation = if i % 2 == 0 then 180 else 0
		FX.grow(lines, 0.4, 1.26, 0.11, Enum.EasingStyle.Quad)
		FX.fade(lines, 0.18, 0.91)
	end
	local path = { home }
	for i, hit in scene.hits do
		local offset = UDim2.fromScale(if i % 2 == 0 then 0.042 else -0.042, if i % 2 == 0 then -0.085 else 0.018)
		table.insert(path, hit.spot.feet + offset)
	end
	table.insert(path, home)
	local contact = 1
	local height = UDim2.fromScale(0, scene.hero.height * 0.52)
	-- Drive all contacts with one clock, including frames that span two dashes.
	FX.travel(h, 1, function(t)
		local distance = t * (#path - 1)
		local part = math.min(math.floor(distance) + 1, #path - 1)
		local from, to = path[part], path[part + 1]
		body.frame.Position = FX.lerp(from, to, distance - part + 1)
		while contact <= distance and contact <= #scene.hits do
			local hit = scene.hits[contact]
			hit.land()
			local pos = hit.spot.center
			local start, finish = path[contact] - height, path[contact + 1] - height
			local back = finish.X.Scale < start.X.Scale
			local trail = FX.stretch(
				h,
				"Blur",
				if back then p.back else p.streak,
				if back then finish else start,
				if back then start else finish,
				0.64,
				2
			)
			FX.fade(trail, 0.19, 0.025)
			FX.pop(
				h,
				"Cross",
				p.cross,
				pos,
				0,
				{ time = 0.26, to = 1.07, rotation = if contact % 2 == 0 then 17 else -12, zIndex = 5 }
			)
			FX.pop(h, "Flash", p.spark, pos, 0.045, { time = 0.19, to = 0.74 })
			contact += 1
		end
		if t == 1 then
			body.frame:Destroy()
			scene.setHidden(false)
			scene.impact(FX.middle(scene.targets))
			scene.heal()
		end
	end)
end
return m
