--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "Ragnarok", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	local mid = FX.middle(scene.targets)
	local sky = UDim2.fromScale(mid.X.Scale - 0.08, 0.235)
	Art.wash(h, SkinLooks.wash(scene, Color3.fromRGB(13, 10, 42)), 0.72, 1.36)
	-- The thin outer ring refracts the colors of the bridge around the gold seal.
	local rim = Art.spin(h, p.gate, sky, 1.22, -125, 1.24)
	local spectrum = Instance.new("UIGradient")
	local bridge = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 117)),
		ColorSequenceKeypoint.new(0.24, Color3.fromRGB(255, 174, 40)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(65, 255, 170)),
		ColorSequenceKeypoint.new(0.75, Color3.fromRGB(61, 175, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(202, 75, 255)),
	})
	spectrum.Color = SkinLooks.rim(scene, bridge)
	spectrum.Parent = rim
	Art.spin(h, p.gate, sky, 1.03, 145, 1.16)
	FX.pop(h, "Summon", p.sun, sky, 0.18, { to = 0.84, time = 0.82 })
	for _, spot in scene.targets do
		FX.pop(h, "Rune", p.rune, spot.feet, 0.08, { to = 0.74, time = 1.14 })
	end
	local hammer = 0
	for _, hit in scene.hits do
		local pos = hit.spot.center
		if hit.pass == 4 then
			hammer += 1
			local from = UDim2.fromScale(pos.X.Scale, 0.16)
			local t = 0.83 + 0.109 * (hammer - 1)
			FX.pop(h, "Portal", p.rune, from, t - 0.11, { to = 0.92 })
			FX.throw(h, "Hammer", p.hammer, from, pos, 0.22, t, function()
				hit.land()
				FX.pop(h, "Impact", p.pillar, hit.spot.feet, 0, { anchor = Vector2.new(0.5, 1), time = 0.5, to = 1.39 })
			end, 0)
		else
			local t = if hit.pass == 2 then 0.62 else 0.29
			local delay = t + 0.147 * hit.target / #scene.targets
			FX.throw(h, "Arc", p.arc, sky, pos, 0.13, delay - 0.13, function()
				hit.land()
				FX.pop(
					h,
					"Lightning",
					p.bolt,
					hit.spot.feet,
					0,
					{ anchor = Vector2.new(0.5, 1), time = 0.26, to = 1.38 }
				)
				FX.pop(h, "Flare", p.flash, pos, 0, { time = 0.24, to = 0.66 })
			end)
		end
	end
	FX.after(h, 1.21, function()
		scene.impact(mid)
		scene.heal()
		FX.pop(h, "Rise", p.pillar, scene.hero.feet, 0, { anchor = Vector2.new(0.5, 1), time = 0.56, to = 1.67 })
	end)
end
return m
