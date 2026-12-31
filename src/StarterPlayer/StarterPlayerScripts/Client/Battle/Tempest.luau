--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "Tempest", 5.3)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, SkinLooks.wash(scene, Color3.fromRGB(6, 9, 38)), 0.53, 4.68)
	for i = 0, 4 do
		local cloud = FX.image("Thunderhead", p.cloud, 2, h)
		cloud.Position = UDim2.fromScale(0.21 * i, 0.12)
		FX.grow(cloud, 0.1, 1.63, 0.32)
		FX.tween(cloud, 4.8, { Position = UDim2.fromScale(0.21 * i + 0.14, 0.14) })
		FX.fade(cloud, 0.35, 4.55)
	end
	for j = 0, 8 do
		FX.pop(h, "Twister", p.tornado, UDim2.fromScale(0.87 - 0.025 * j, 0.81), 0.16 + j * 0.48, {
			anchor = Vector2.new(0.5, 1),
			time = 0.65,
			from = 0.57,
			to = 1.04,
			rotation = if j % 2 == 0 then 11 else -9,
		})
	end
	for _, ally in scene.team do
		for j = 0, 5 do
			FX.pop(h, "Tailwind", p.wind, ally.feet, 0.16 + 0.79 * j, { to = 1.1, time = 0.62, rotation = 7 })
		end
	end
	for _, hit in scene.hits do
		FX.pop(h, "Thunder", p.sky, hit.spot.feet, 0.13, { anchor = Vector2.new(0.5, 1), time = 0.47, to = 1.38 })
		FX.pop(h, "Impact", p.ground, hit.spot.feet, 0.22, { time = 0.44 })
		FX.after(h, 0.25, function()
			hit.land()
			scene.impact(hit.spot.center)
			scene.heal()
		end)
	end
end
return m
