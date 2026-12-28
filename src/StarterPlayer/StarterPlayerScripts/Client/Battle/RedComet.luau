--!strict
-- Scarlet Bulwark's Red Comet: he throws his shield out of sight, and it comes back down on the
-- strongest enemy as a comet. The fire rolls over the others, and the shield flies back to his arm.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)

local RedComet = {}

local FEET = Vector2.new(0.5, 1)
local THROW = 0.16
local DROP = 0.7
local LAND = 1.0
local RETURN = 1.62

function RedComet.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "RedComet", 2.9)
	local g = FX.holder(scene.groundLayer, "CometCrater", 2.9)
	local home = scene.home()
	local main = scene.hits[1]
	local ground = main.spot.feet
	local body = FX.flyer(h, scene.poses.attack, home)
	scene.setHidden(true, body)
	Art.wash(h, Color3.fromRGB(34, 18, 6), 0.5, LAND + 0.1)

	local hand = FX.fromFeet(home, scene.hero.height, Vector2.new(0.4, 0.75))
	local sky = UDim2.fromScale((hand.X.Scale + ground.X.Scale) / 2, -0.35)
	FX.pop(h, "Heat", p.burst, hand, 0.05, { from = 0.2, to = 0.7, time = 0.24 })
	FX.throw(h, "Up", p.spin, hand, sky, 0.36, THROW, function() end, 900)
	for i = 1, 3 do
		FX.throw(h, "Ember", p.streak, hand, FX.lerp(hand, sky, 0.7), 0.26, THROW + 0.05 * i, function() end)
	end

	-- Its light on the ground under the enemy it's coming for.
	for i = 0, 2 do
		FX.pop(g, "Glow", p.wave, ground, 0.42 + 0.15 * i, { from = 0.9 - 0.2 * i, to = 0.35, time = 0.2 })
	end
	FX.after(h, DROP, function()
		local comet = FX.image("Comet", p.comet, 6, h)
		comet.AnchorPoint = FEET
		comet.Position = UDim2.fromScale(ground.X.Scale, -0.1)
		FX.grow(comet, 0.8, 1.25, LAND - DROP)
		FX.tween(comet, LAND - DROP, { Position = ground }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.after(h, LAND - DROP, function()
			comet:Destroy()
		end)
	end)
	FX.after(h, LAND, function()
		main.land()
		scene.impact(main.spot.center)
	end)
	FX.pop(g, "Crater", p.crater, ground, LAND + 0.1, { anchor = Vector2.new(0.5, 0.9), to = 1.1, time = 1.4 })
	FX.pop(h, "Slam", p.slam, ground, LAND, { anchor = FEET, from = 0.3, to = 1.15, time = 0.62, zIndex = 6 })
	FX.pop(g, "FireRing", p.wave, ground, LAND, { from = 0.3, to = 2, time = 0.7 })
	FX.pop(h, "Rocks", p.rocks, ground, LAND + 0.05, { anchor = FEET, from = 0.6, to = 1.7, time = 0.5, zIndex = 5 })
	for i, hit in scene.hits do
		if i == 1 then
			continue
		end
		local distance = math.abs(hit.spot.feet.X.Scale - ground.X.Scale)
		local t = LAND + 0.06 + distance * 0.7
		FX.after(h, t, hit.land)
		FX.pop(h, "Fire", p.burst, hit.spot.center, t, { from = 0.3, to = 0.95, time = 0.4, zIndex = 5 })
	end

	-- Back to his arm, and he sets himself behind it.
	local arm = FX.fromFeet(home, scene.hero.height, Vector2.new(0.25, 0.55))
	FX.throw(h, "Return", p.shield, main.spot.center, arm, 0.24, RETURN, function()
		FX.pop(h, "Catch", p.block, arm, 0, { from = 0.6, to = 1, time = 0.3, zIndex = 6 })
		FX.showPose(body, scene.poses.ultimate)
		FX.pop(g, "Guard", p.wave, home, 0, { from = 0.2, to = 1, time = 0.55 })
		scene.heal()
	end, -1080)
	FX.after(h, RETURN + 0.7, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return RedComet
