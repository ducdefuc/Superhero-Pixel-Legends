--!strict
-- Thousandface's Trust No One: a ring of shards closes over the line and her face flickers over every enemy's.
-- They swing at each other. Then the ring bursts, there are three of her, and all three fire.

local BorrowedFace = require(script.Parent.BorrowedFace)
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local TweenService = game:GetService("TweenService")

local TrustNoOne = {}

local CLOSE, FACES, TURN = 0.34, 0.28, 0.62
local VOLLEY, FLIGHT = 0.2, 0.13

function TrustNoOne.play(scene: FX.Scene)
	local p = scene.pieces
	BorrowedFace.stop(scene.effectLayer, scene.source)
	local turned: { FX.Hit }, shots: { FX.Hit } = {}, {}
	for _, hit in scene.hits do
		table.insert(if hit.by then turned else shots, hit)
	end
	local h = FX.holder(scene.effectLayer, "TrustNoOne", 3)
	local g = FX.holder(scene.groundLayer, "TrustNoOneFloor", 3)
	scene.holdPose(0.5)
	local middle = FX.middle(scene.targets)
	local left, right = FX.span(scene.targets, scene.hero)
	local tint = FX.shade(g, Color3.fromRGB(12, 10, 40))
	FX.tween(tint, 0.25, { BackgroundTransparency = 0.42 })
	FX.pop(h, "Cast", p.star, scene.hero.center, 0, { from = 0.1, to = 0.5, time = 0.3, zIndex = 4 })

	-- The ring, wide enough for all of them.
	local burst = TURN + math.max(0.1 * #turned, 0.1) + 0.2
	local ring = p.ring
	if ring then
		local art = FX.image("Ring", ring, 6, h)
		art.Position = middle
		local wide = math.max((right - left + 0.16) / ring.size.X.Scale, 1.5)
		local tall = 1.55
		art.Size = UDim2.fromScale(ring.size.X.Scale * wide * 1.7, ring.size.Y.Scale * tall * 1.7)
		art.ImageTransparency = 1
		FX.tween(art, CLOSE, {
			Size = UDim2.fromScale(ring.size.X.Scale * wide, ring.size.Y.Scale * tall),
			ImageTransparency = 0,
		})
		local sway = SceneClock.tweenInfo(0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 6, true)
		TweenService:Create(art, sway, { Rotation = 5 }):Play()
		FX.tweenLater(burst, art, 0.2, {
			Size = UDim2.fromScale(ring.size.X.Scale * wide * 1.5, ring.size.Y.Scale * tall * 1.5),
			ImageTransparency = 1,
		})
	end

	-- Hers over theirs.
	for i, spot in scene.targets do
		local face = p.face
		if face then
			FX.after(h, FACES + 0.04 * (i - 1), function()
				local art = FX.image("Face", face, 7, h)
				art.Position = FX.on(spot, Vector2.new(0, 0.74))
				local fit = math.clamp(spot.height * 0.62 / face.size.Y.Scale, 0.6, 1.4)
				FX.grow(art, 0.4 * fit, fit, 0.12, Enum.EasingStyle.Back)
				local flicker =
					SceneClock.tweenInfo(0.07, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true)
				TweenService:Create(art, flicker, { ImageTransparency = 0.6 }):Play()
				FX.after(h, burst - FACES - 0.04 * (i - 1), function()
					art:Destroy()
				end)
			end)
		end
	end
	for i, hit in turned do
		local t = TURN + 0.1 * (i - 1)
		FX.turnOn(h, hit, t)
		FX.pop(h, "Hit", p.spark, hit.spot.center, t + 0.12, {
			from = 0.3,
			to = 0.95,
			time = 0.28,
			zIndex = 8,
			rotation = 40 * i,
		})
	end

	-- Three of her.
	FX.tweenLater(burst, tint, 0.3, { BackgroundTransparency = 1 })
	FX.pop(h, "Bits", p.bits, middle, burst, { from = 0.8, to = 3, time = 0.45, zIndex = 7 })
	local out = burst - 0.08
	local volleys = math.max(math.ceil(#shots / 3), 1)
	local over = out + 0.22 + VOLLEY * volleys + 0.3
	local muzzle = scene.heroFront
	FX.after(h, out, function()
		local squad = p.squad
		if squad == nil then
			return
		end
		scene.setHidden(true)
		local art = FX.image("Squad", squad, 5, h)
		art.AnchorPoint = Vector2.new(0.24, 1)
		art.Position = scene.home()
		local tall = scene.hero.height * 1.28 / squad.size.Y.Scale
		FX.grow(art, tall * 0.7, tall, 0.12, Enum.EasingStyle.Back)
		FX.after(h, over - out, function()
			art:Destroy()
			scene.setHidden(false)
		end)
	end)
	FX.pop(h, "Out", p.spark, scene.hero.center, out - 0.03, { from = 0.4, to = 1.7, time = 0.34, zIndex = 6 })
	FX.pop(h, "Again", p.spark, scene.hero.center, over - 0.05, { from = 0.4, to = 1.3, time = 0.3, zIndex = 6 })
	for volley = 1, volleys do
		local t = out + 0.2 + VOLLEY * (volley - 1)
		local target = shots[(volley - 1) * 3 + 1]
		if target == nil then
			break
		end
		local final = volley == volleys
		local at = target.spot.center
		local from = muzzle + UDim2.fromScale(scene.hero.width * 0.55, 0)
		FX.pop(h, "Muzzle", p.flash, from, t - 0.03, { from = 0.2, to = 0.5, time = 0.16, zIndex = 7 })
		FX.throw(h, "Shots", p.triple, from, at, FLIGHT, t, function()
			FX.pop(h, "Star", p.star, at, 0, {
				from = 0.2,
				to = if final then 1.05 else 0.55,
				time = if final then 0.55 else 0.26,
				zIndex = 8,
				rotation = 25 * volley,
			})
		end)
		for i = 1, 3 do
			local hit = shots[(volley - 1) * 3 + i]
			if hit then
				FX.after(h, t + FLIGHT + 0.04 * (i - 1), function()
					hit.land()
					if final and i == 1 then
						scene.impact(at)
						scene.knockBack(hit.target, 0.5)
					end
				end)
			end
		end
	end
end

return TrustNoOne
