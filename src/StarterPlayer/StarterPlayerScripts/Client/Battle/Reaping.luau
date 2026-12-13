--!strict
-- The sky splits above the enemy line. Each blade tracks the server's next weakest
-- target, so even if a shadow finishes someone off there is no phantom fifth sword.
local FX = require(script.Parent.FighterScene)
local Reaping = {}

function Reaping.play(scene: FX.Scene)
	local p = scene.pieces
	local ground = FX.holder(scene.groundLayer, "ReapingSky", 2.9)
	local front = FX.holder(scene.effectLayer, "Reaping", 2.9)
	local shade = FX.shade(ground, Color3.fromRGB(15, 3, 33))
	FX.tween(shade, 0.4, { BackgroundTransparency = 0.13 })
	scene.holdPose(2.35)
	local rift = FX.image("Rift", p.rift, 2, ground)
	rift.Position = UDim2.fromScale(0.58, 0.235)
	rift.Rotation = 9
	rift.Size = UDim2.fromScale(0.06, 0.018)
	FX.tween(rift, 0.54, { Size = UDim2.fromScale(1.05, 0.34) }, Enum.EasingStyle.Quart)
	for i = 1, 13 do
		local x = 0.16 + 0.063 * i
		FX.pop(
			ground,
			"RiftSpark",
			p.spark,
			UDim2.fromScale(x, 0.21 + 0.038 * math.sin(4 * i)),
			0.19 + i * 0.019,
			{ time = 0.51, from = 0.1, to = 0.35 + (i % 3) * 0.28, zIndex = 3 }
		)
	end
	for i, hit in scene.hits do
		local start = 0.52 + (i - 1) * 0.39
		local at = start + 0.23
		local feet = hit.spot.feet
		local center = hit.spot.center
		local origin = UDim2.fromScale(math.clamp(feet.X.Scale + (if i % 2 == 1 then -0.11 else 0.06), 0.24, 0.9), 0.21)
		FX.after(front, start, function()
			-- Orient the sheet's horizontal blade from the tear to the ground. Keep
			-- its tip pinned to the target regardless of canvas aspect ratio.
			local direction = feet - origin
			local half = p.blade.size.X.Scale / (2 * math.max(0.001, FX.length(front, origin, feet)))
			local offset = UDim2.fromScale(direction.X.Scale * half, direction.Y.Scale * half)
			local blade = FX.image("Necrosword", p.blade, 3, front)
			blade.Rotation = FX.angle(front, origin, feet)
			blade.Position = origin - offset
			local glint = FX.image("BladeTip", p.spark, 4, front)
			glint.Position = origin
			FX.tween(glint, 0.23, { Position = feet }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.fade(glint, 0.19, 0.23)
			FX.tween(blade, 0.23, { Position = feet - offset }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.fade(blade, 0.25, 0.35)
		end)
		FX.pop(ground, "Tear", p.spark, origin, start, { time = 0.48, zIndex = 3 })
		FX.pop(ground, "Spikes", p.spikes, feet, at, { anchor = Vector2.new(0.5, 0.91), time = 0.65, zIndex = 3 })
		FX.pop(
			front,
			"Burst",
			p.burst,
			center,
			at,
			{ to = if i == #scene.hits then 1.65 else 1, time = 0.46, zIndex = 4 }
		)
		FX.after(front, at, function()
			if i == #scene.hits then
				scene.impact(center)
			end
			hit.land()
		end)
	end
	FX.tweenLater(2.08, rift, 0.41, { Size = UDim2.fromScale(1, 0.001) })
	FX.tweenLater(2.15, shade, 0.54, { BackgroundTransparency = 1 })
end

return Reaping
