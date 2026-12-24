--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "TrickShot", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(12, 13, 20), 0.38, 1.22)
	local from = scene.heroFront
	FX.pop(h, "Deal", p.card, from, 0, { time = 0.22 })
	for i, hit in scene.hits do
		local pos = hit.spot.center
		local start = from
		local t = 0.12 + 0.188 * (i - 1)
		local apex = FX.lerp(start, pos, 0.5) + UDim2.fromScale(0, if i % 2 == 0 then 0.09 else -0.14)
		FX.pop(h, "Lock", p.lock, pos, t, { from = 1.45, to = 0.9, time = 0.34 })
		FX.after(h, t, function()
			local trail = FX.stretch(h, "Angle", p.trail, start, pos, 0.79, 2)
			if i % 2 == 1 then
				trail.Rotation += 180
			end
			FX.fade(trail, 0.15, 0.04)
			local card = FX.image("Ricochet", p.shot, 4, h)
			card.Position = start
			card.Rotation = FX.angle(h, start, apex)
			FX.grow(card, 0.57 + i * 0.1, 0.69 + i * 0.1, 0.12)
			FX.tween(card, 0.087, { Position = apex })
			FX.tween(
				card,
				0.089,
				{ Position = pos, Rotation = FX.angle(h, apex, pos) },
				Enum.EasingStyle.Linear,
				nil,
				0.087
			)
			FX.after(h, 0.177, function()
				card:Destroy()
				hit.land()
				local last = i == #scene.hits
				FX.pop(
					h,
					"Pop",
					if last then p.burst else p.hit,
					pos,
					0,
					{ to = 0.65 + i * 0.135, time = if last then 0.55 else 0.2 }
				)
				if last then
					scene.impact(pos)
				end
			end)
		end)
		from = pos
	end
end
return m
