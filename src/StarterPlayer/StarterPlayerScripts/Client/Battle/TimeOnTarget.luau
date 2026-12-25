--!strict
-- Fire Force's Time on Target: six missiles, one after another, the first almost straight up and the
-- last nearly flat. Then nothing. Then six points of light come together over the line, and all of
-- them land at the same moment (the battle's blast).

local BattleLayout = require(script.Parent.BattleLayout)
local FX = require(script.Parent.FighterScene)

local TimeOnTarget = { noHits = true, onScreen = true, impactLater = true }

local FEET = Vector2.new(0.5, 1)
local GLARE = Color3.fromRGB(255, 176, 96)
-- Each missile's path, in degrees above the ground, and the tubes they leave from.
local PATHS = { 84, 71, 58, 45, 32, 19 }
local TUBES = { Vector2.new(-0.28, 0.93), Vector2.new(-0.05, 0.96) }
local FIRST, NEXT = 0.12, 0.13
local FAR = 0.95
local LIGHTS = 1.28
-- UltimateCatalog's FINALES has it too: how long the battle's hits wait for them.
local DROP = 0.16

-- `length` canvas widths from `from`, at `angle` degrees above the ground.
local function along(from: UDim2, angle: number, length: number): UDim2
	local turn = math.rad(angle)
	return from + UDim2.fromScale(math.cos(turn) * length, -math.sin(turn) * length * BattleLayout.ASPECT)
end

function TimeOnTarget.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "TimeOnTarget", 2.6)
	scene.holdPose(FIRST + NEXT * #PATHS + 0.35)
	for i, angle in PATHS do
		local t = FIRST + NEXT * (i - 1)
		local tube = scene.onHero(TUBES[i % 2 + 1])
		FX.pop(h, "Launch", p.muzzle, tube, t, { from = 0.5, to = 1.2, time = 0.2, zIndex = 4, rotation = -angle })
		FX.pop(h, "Smoke", p.smoke, along(tube, angle, -0.02), t + 0.04, {
			from = 0.2,
			to = 0.42,
			time = 0.7,
			zIndex = 3,
			rotation = 60 * i,
		})
		local rocket = p.rocket
		if rocket == nil then
			continue
		end
		FX.after(h, t, function()
			local art = FX.image("Missile", rocket, 6, h)
			art.Position = along(tube, angle, 0.03)
			art.Rotation = -angle
			FX.grow(art, 0.7, 1.05, 0.12)
			FX.tween(art, 0.46, { Position = along(tube, angle, FAR) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.after(h, 0.46, function()
				art:Destroy()
			end)
		end)
	end
	local star = p.star
	if scene.waveOver or star == nil then
		return
	end
	-- The six again, far up: they come together over the line.
	local over = FX.middle(scene.screenEnemies or {})
	local meet = UDim2.fromScale(math.clamp(over.X.Scale, 0.45, 0.85), 0.2)
	for i = 1, #PATHS do
		FX.after(h, LIGHTS + 0.03 * i, function()
			local side = (i - 3.5) / 2.5
			local art = FX.image("Light", star, 6, h)
			art.Position = meet + UDim2.fromScale(0.2 * side, -0.14 + 0.05 * math.abs(side))
			art.Rotation = 25 * i
			FX.grow(art, 0.05, 0.34, 0.12)
			local left = 1.7 - LIGHTS - 0.03 * i
			FX.tween(
				art,
				left,
				{ Position = FX.lerp(art.Position, meet, 0.55) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			FX.after(h, left, function()
				art:Destroy()
			end)
		end)
	end
end

-- All of them at once, each still on its own path.
function TimeOnTarget.update(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local spots = context.spots
	if #spots == 0 then
		return
	end
	local h = FX.holder(layer, "TimeOnTargetBlast", 2)
	local g = FX.holder(ground, "TimeOnTargetFloor", 2)
	for i, angle in PATHS do
		local spot = spots[(i - 1) % #spots + 1]
		-- (With fewer enemies than missiles they land next to each other.)
		local at = spot.center + UDim2.fromScale(0.02 * ((i % 3) - 1), 0)
		local from = along(at, 180 - angle, 0.42)
		FX.throw(h, "Missile", p.rocket, from, at, DROP, 0, function() end)
	end
	local middle = FX.middle(spots)
	FX.after(h, DROP, function()
		context.impact(middle)
		local glare = FX.shade(g, GLARE)
		glare.BackgroundTransparency = 0.35
		FX.tween(glare, 0.4, { BackgroundTransparency = 1 })
	end)
	FX.pop(h, "Star", p.star, middle, DROP, { from = 0.5, to = 2.9, time = 0.34, zIndex = 9 })
	for i, spot in spots do
		local t = DROP + 0.025 * (i - 1)
		FX.pop(h, "Boom", p.boom, spot.center, t, {
			from = 0.3,
			to = if spot.boss then 1.35 else 1,
			time = 0.7,
			zIndex = 6 + i % 2,
			rotation = if i % 2 == 0 then -14 else 8,
		})
		FX.pop(h, "Sparks", p.sparks, spot.center - UDim2.fromScale(0, 0.08), t + 0.05, {
			from = 0.6,
			to = 1.7,
			time = 0.5,
			zIndex = 8,
			rotation = -60 + 40 * i,
		})
		FX.pop(h, "Smoke", p.smoke, spot.feet, t + 0.35, {
			anchor = FEET,
			from = 0.6,
			to = 1,
			time = 0.9,
			zIndex = 5,
			rotation = 0,
		})
	end
end

return TimeOnTarget
