--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "ArmyOfHel", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, SkinLooks.wash(scene, Color3.fromRGB(1, 21, 12)), 0.76, 1.62)
	local crown = scene.hero.center - UDim2.fromScale(0, scene.hero.height * 0.55)
	FX.pop(h, "Crown", p.crown, crown, 0.05, { to = 1.39, time = 1.36 })
	local mid = FX.middle(scene.targets)
	for i, hit in scene.hits do
		local pos = hit.spot.feet
		if hit.pass == 2 then
			local sword = FX.image("Judgment", p.sword, 6, h)
			sword.Position = pos - UDim2.fromScale(0, 1.36)
			sword.Rotation = 180
			FX.tweenLater(
				0.92,
				sword,
				0.31,
				{ Position = hit.spot.center },
				Enum.EasingStyle.Quart,
				Enum.EasingDirection.In
			)
			FX.fade(sword, 0.28, 1.35)
			FX.after(h, 1.23, function()
				hit.land()
				scene.impact(hit.spot.center)
			end)
			FX.pop(h, "Pyre", p.fire, pos, 1.2, { to = 2.27, time = 0.65, anchor = Vector2.new(0.5, 1) })
		else
			local t = 0.28 + 0.058 * i
			FX.pop(h, "Hellgate", p.fire, pos, t - 0.19, { time = 0.86, to = 1.63 })
			FX.pop(
				h,
				"Blades",
				if i % 2 == 1 then p.fan else p.blades,
				pos,
				t,
				{ time = 0.88, anchor = Vector2.new(0.5, 1), from = 0.03, to = 1.09 }
			)
			FX.after(h, t + 0.13, hit.land)
			FX.throw(
				h,
				"Ghost",
				p.shot,
				hit.spot.center,
				mid - UDim2.fromScale(0, 0.35),
				0.27,
				t + 0.33,
				function() end
			)
		end
	end
end
return m
