--!strict
-- Lotus Executioner's Blade Lotus: she opens a flower of blades in the air and throws the petals one
-- by one. Each stays in the enemy it hits, until she calls them all back at once.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)

local BladeLotus = {}

local LEAP = 0.06
local FIRST = 0.46
local GAP = 0.1
local FLIGHT = 0.1

function BladeLotus.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "BladeLotus", 2.95)
	local home = scene.home()
	local height = scene.hero.height
	local thrown = math.min(scene.openingHits, #scene.hits)
	local rips = #scene.hits - thrown
	-- Over the ground in front of them.
	local perch = UDim2.fromScale(
		math.max(home.X.Scale, scene.enemyFront - scene.hero.width * 0.75),
		home.Y.Scale - height * 0.55
	)
	local heart = perch - UDim2.fromScale(0, height * 0.5)
	local call = FIRST + GAP * thrown + 0.16
	local rip = call + 0.16
	Art.wash(h, Color3.fromRGB(12, 13, 20), 0.6, rip + 0.05)

	local body = FX.flyer(h, scene.poses.idle, home)
	scene.setHidden(true, body)
	FX.after(h, LEAP, function()
		FX.showPose(body, scene.poses.ultimate)
		FX.tween(body.frame, 0.28, { Position = perch }, Enum.EasingStyle.Quart)
	end)
	FX.after(h, 0.24, function()
		local flower = FX.image("Lotus", p.lotus, 3, h)
		flower.Position = heart
		FX.grow(flower, 0.1, 0.95, 0.2, Enum.EasingStyle.Back)
		FX.tween(flower, call - 0.24, { Rotation = 420 }, Enum.EasingStyle.Linear)
		FX.fade(flower, 0.2, call - 0.44)
	end)

	-- The blades left in each enemy.
	local stuck: { { art: ImageLabel, at: UDim2 } } = {}
	local count: { [number]: number } = {}
	for i = 1, thrown do
		local hit = scene.hits[i]
		local spot = hit.spot
		local nth = count[hit.target] or 0
		count[hit.target] = nth + 1
		local at = spot.center
			+ UDim2.fromScale(spot.width * 0.16 * ((nth % 3) - 1), spot.height * (0.12 * (nth % 2) - 0.08 * (nth // 2)))
		local t = FIRST + GAP * (i - 1)
		FX.throw(h, "Sai", p.sai, heart, at, FLIGHT, t, function()
			hit.land()
			FX.pop(h, "Prick", p.spark, at, 0, { to = 0.7, time = 0.2, zIndex = 6 })
			local art = FX.image("Stuck", p.sai, 5, h)
			art.Position = at
			art.Rotation = FX.angle(h, heart, at)
			table.insert(stuck, { art = art, at = at })
			if i == thrown and rips == 0 then
				scene.impact(spot.center)
			end
		end)
	end

	-- They all come home.
	FX.after(h, call, function()
		for _, blade in stuck do
			blade.art:Destroy()
			FX.throw(h, "Return", p.sai, blade.at, heart, 0.17, 0, function() end, 540)
		end
	end)
	FX.pop(h, "Petals", p.ring, heart, call + 0.1, { from = 1.5, to = 0.7, time = 0.34 })
	local middle = FX.middle(scene.targets)
	if rips > 0 then
		FX.after(h, rip, function()
			scene.impact(middle)
		end)
		FX.pop(h, "Cross", p.cross, middle, rip, { from = 0.4, to = 1.2, time = 0.5, zIndex = 5 })
	end
	for i = 1, rips do
		local hit = scene.hits[thrown + i]
		local t = rip + 0.05 * (i - 1)
		-- The more blades it held, the bigger the cut.
		local size = 0.7 + 0.18 * math.min(count[hit.target] or 0, 4)
		FX.after(h, t, hit.land)
		FX.pop(h, "Rip", p.x, hit.spot.center, t, { from = 0.4, to = size, time = 0.46, zIndex = 6 })
		FX.pop(h, "Petal", p.petal, hit.spot.center, t + 0.08, {
			to = 0.6 * size,
			time = 0.36,
			rotation = 180 + 35 * i,
			zIndex = 5,
		})
	end
	FX.after(h, rip + 0.36, function()
		FX.showPose(body, scene.poses.idle)
		FX.tween(body.frame, 0.26, { Position = scene.home() }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	FX.after(h, rip + 0.64, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return BladeLotus
