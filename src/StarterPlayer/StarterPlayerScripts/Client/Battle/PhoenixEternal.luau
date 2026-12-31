--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)
local m = { noHits = true }
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "PhoenixEternal", 2.86)
	local p = scene.pieces
	scene.holdPose(1.45)
	local back = FX.holder(scene.groundLayer, "Sunrise", 2.63)
	local team = FX.living(scene)
	local center = FX.middle(team)
	local sky = UDim2.fromScale(math.clamp(center.X.Scale + 0.096, 0.34, 0.48), 0.36)
	Art.wash(h, SkinLooks.wash(scene, Color3.fromRGB(92, 11, 0)), 0.55, 1.74)
	FX.pop(h, "Rising", p.rise, scene.hero.feet, 0, { anchor = Vector2.new(0.5, 1), time = 0.67, to = 1.32 })
	FX.throw(h, "Ascend", p.phoenix, scene.hero.center, sky, 0.31, 0.06, function()
		FX.pop(h, "Eternal", p.wings, sky, 0, { from = 0.5, to = 1.34, time = 1.01, zIndex = 3 })
	end, 0)
	for i, spot in team do
		local pos = spot.feet
		FX.throw(h, "Songbird", p.bird, sky, spot.center, 0.28, 0.44 + 0.05 * i, function()
			FX.pop(back, "Rebirth", p.fire, pos, 0, { anchor = Vector2.new(0.5, 1), time = 0.8 })
			FX.pop(h, "Embers", p.ember, spot.center, 0, { time = 0.55 })
		end)
	end
	FX.after(h, 0.87, scene.heal)
	local enemies = scene.targets
	local first = if enemies[1] then enemies[1].center else UDim2.fromScale(0.62, 0.67)
	local last = if enemies[#enemies] then enemies[#enemies].center else UDim2.fromScale(0.9, 0.67)
	FX.throw(h, "Dive", p.dive, sky, first, 0.27, 0.87, function()
		FX.throw(h, "Swoop", p.swoop, first, last + UDim2.fromScale(0.117, 0), 0.47, 0, function() end, 0)
	end, 0)
	for i, hit in scene.hits do
		local t = 1.13 + 0.34 * (i - 1) / math.max(1, #scene.hits - 1)
		FX.pop(h, "Ignite", p.burst, hit.spot.center, t, { to = 1.27, time = 0.51 })
		FX.pop(back, "Fire", p.fire, hit.spot.feet, t, { anchor = Vector2.new(0.5, 1), time = 1.11 })
		FX.after(h, t, function()
			hit.land()
			if i == #scene.hits then
				scene.impact(hit.spot.center)
			end
		end)
	end
end
return m
