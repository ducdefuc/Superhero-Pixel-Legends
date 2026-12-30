--!strict
-- Perfect Organism's Heart to Heart: the golden core leaves its chest and hangs over the enemies, with the claws
-- round it. It beats three times, and every beat is a bigger wave of gold. The third one fills the sky. Then the
-- heart flies back in.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)

local HeartToHeart = {}

local TAKE, FLY = 0.16, 0.24
-- When it beats after it's there, and how big that beat's wave is.
local BEATS = { { 0.14, 0.9 }, { 0.46, 1.3 }, { 0.98, 2.1 } }
local HOME = 0.24
local CHEST = Vector2.new(0.02, 0.66)
local HANG = 0.3

function HeartToHeart.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "HeartToHeart", 3)
	local g = FX.holder(scene.groundLayer, "HeartToHeartSky", 3)
	local core = p.core
	if core == nil then
		FX.landAll(scene)
		return
	end
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local chest = scene.onHero(CHEST)
	local at = UDim2.fromScale((left + right) / 2, floor - HANG)
	local there = TAKE + FLY
	local rounds = FX.rounds(scene)
	local beats = math.min(#rounds, #BEATS)
	local done = there + BEATS[beats][1]
	scene.holdPose(done + 0.7)
	Art.wash(g, Color3.fromRGB(28, 14, 34), 0.55, done + 0.4)

	-- Out it comes.
	FX.pop(h, "Open", p.jaws, chest, 0, { from = 0.2, to = 0.6, time = 0.4, zIndex = 6 })
	local art = FX.image("Core", core, 9, h)
	art.Position = chest
	local size = FX.grow(art, 0.2, 0.7, TAKE)
	FX.tweenLater(TAKE, art, FLY, { Position = at }, Enum.EasingStyle.Back)
	FX.tweenLater(TAKE, size, FLY, { Scale = 1.1 })
	-- The claws close round it.
	local claws: { ImageLabel } = {}
	for i, piece in { p.left, p.right } do
		local side = if i == 1 then -1 else 1
		FX.after(h, there - 0.08, function()
			local claw = FX.image("Claw", piece, 8, h)
			claw.Position = at + UDim2.fromScale(0.14 * side, 0)
			claw.ImageTransparency = 1
			FX.tween(claw, 0.14, { Position = at + UDim2.fromScale(0.036 * side, 0), ImageTransparency = 0 })
			table.insert(claws, claw)
		end)
	end

	for i = 1, beats do
		local t, wave = there + BEATS[i][1], BEATS[i][2]
		local last = i == beats
		-- It holds its breath, and then.
		FX.tweenLater(t - 0.1, size, 0.1, { Scale = 0.8 })
		FX.tweenLater(t, size, 0.1, { Scale = 1.2 + 0.25 * i }, Enum.EasingStyle.Back)
		FX.tweenLater(t + 0.16, size, 0.14, { Scale = 1.1 })
		FX.after(h, t, function()
			for k, claw in claws do
				local side = if k == 1 then -1 else 1
				local open = 0.05 + 0.02 * i
				FX.tween(claw, 0.08, { Position = at + UDim2.fromScale(open * side, 0) })
				FX.tweenLater(0.12, claw, 0.16, { Position = at + UDim2.fromScale(0.036 * side, 0) })
			end
			if last then
				scene.impact(at + UDim2.fromScale(0, 0.1))
			end
		end)
		FX.pop(h, "Beat", if i == 1 then p.spark elseif i == 2 then p.whirl else p.nova, at, t, {
			from = 0.3,
			to = if i == 1 then 1.6 else wave,
			time = 0.36 + 0.12 * i,
			zIndex = 7,
			rotation = 25 * i,
		})
		if last then
			FX.pop(h, "Heart", p.heart, at, t + 0.02, { from = 0.5, to = 1.7, time = 0.7, zIndex = 6 })
		end
		FX.pop(g, "Ring", p.whirl, UDim2.fromScale(at.X.Scale, floor), t, { from = 0.3, to = wave, time = 0.4 })
		for k, hit in rounds[i] do
			local away = math.abs(hit.spot.center.X.Scale - at.X.Scale)
			local reach = t + math.min(away * 0.25, 0.08)
			FX.after(h, reach, function()
				hit.land()
				local push = 0.006 + 0.007 * i
				local way = if hit.spot.center.X.Scale < at.X.Scale then -1 else 1
				FX.carry(h, hit.spot, 0.18 + 0.06 * i, function(s)
					local out = math.sin(s * math.pi)
					return UDim2.fromScale(push * way * out, -0.02 * i * out), 6 * i * way * out
				end)
			end)
			FX.pop(h, "Hit", p.spark, hit.spot.center, reach, {
				from = 0.4,
				to = 0.8 + 0.2 * i,
				time = 0.3,
				zIndex = 9,
				rotation = 40 * k,
			})
		end
	end

	-- And home.
	local back = done + 0.34
	FX.after(h, back - 0.04, function()
		for _, claw in claws do
			FX.tween(claw, 0.14, { ImageTransparency = 1 })
		end
		FX.tween(size, HOME, { Scale = 0.55 })
		FX.tween(art, HOME, { Position = scene.onHero(CHEST) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	FX.after(h, back + HOME - 0.04, function()
		art:Destroy()
		scene.heal()
		local shut = scene.onHero(CHEST)
		FX.pop(h, "Shut", p.jaws, shut, 0, { from = 0.8, to = 0.35, time = 0.3, zIndex = 8 })
		FX.pop(h, "Glow", p.spark, shut, 0.04, { from = 0.3, to = 1.2, time = 0.4, zIndex = 9 })
	end)
end

return HeartToHeart
