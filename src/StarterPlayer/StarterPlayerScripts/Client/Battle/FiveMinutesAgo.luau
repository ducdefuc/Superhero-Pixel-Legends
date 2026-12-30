--!strict
-- Red Centuri's Five Minutes Ago: he just stands there. A crosshair closes on every enemy, and one after the other
-- the arrows come out of nowhere behind them. Only then does he raise his arm and fire.

local FX = require(script.Parent.FighterScene)

local FiveMinutesAgo = {}

local AIM = 0.46
local FLY, EACH = 0.13, 0.07
local CENTER = Vector2.new(0.5, 0.5)

function FiveMinutesAgo.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "FiveMinutesAgo", 3)
	local count = #scene.hits
	-- (He doesn't move a muscle.)
	for i, hit in scene.hits do
		local spot = hit.spot
		local t = 0.03 * (i - 1)
		-- The crosshair: wide, closer, locked.
		if p.reticle then
			local ring = p.reticle
			FX.after(h, t, function()
				local art = FX.image("Reticle", ring, 7, h)
				art.AnchorPoint = CENTER
				art.Position = spot.center
				art.ImageTransparency = 1
				local size = FX.grow(art, 2.4, 0.85, AIM - 0.12)
				FX.tween(art, 0.12, { ImageTransparency = 0 })
				FX.tween(art, AIM - 0.12, { Rotation = 90 })
				FX.after(h, AIM - 0.1, function()
					if p.lock then
						art.Image = p.lock.image
						art.Size = p.lock.size
					end
					size.Scale = 1.05
					FX.tween(size, 0.1, { Scale = 0.85 })
				end)
				FX.after(h, AIM + FLY + EACH * (count - 1), function()
					art:Destroy()
				end)
			end)
		end
		FX.pop(h, "Locked", p.aim, spot.center, t + AIM - 0.1, { from = 1.2, to = 0.6, time = 0.2, zIndex = 8 })

		-- And there they are. From behind.
		local go = AIM + EACH * (i - 1)
		for k = -1, 1 do
			local from = UDim2.fromScale(1.12, spot.center.Y.Scale - 0.04 + 0.05 * k)
			local to = spot.center + UDim2.fromScale(0.004, 0.018 * k)
			FX.throw(h, "Arrow", p.arrow, from, to, FLY, go + 0.018 * (k + 1), function()
				if k ~= -1 then
					return
				end
				hit.land()
				if i == count then
					scene.impact(FX.middle(scene.targets))
				end
				FX.carry(h, spot, 0.36, function(s)
					return UDim2.fromScale(-0.025 * math.sin(s * math.pi), 0), -14 * math.sin(s * math.pi)
				end)
				-- What it was about to do never happened.
				FX.pop(h, "Never", p.broken, spot.center, 0.03, { from = 0.9, to = 1.2, time = 0.3, zIndex = 7 })
				FX.pop(h, "Bits", p.bits, spot.center, 0.12, { from = 0.8, to = 1.7, time = 0.4, zIndex = 7 })
			end)
		end
		FX.pop(h, "Nova", p.nova, spot.center, go + FLY, {
			from = 0.3,
			to = 1.15,
			time = 0.4,
			zIndex = 9,
			rotation = 25 * i,
		})
		FX.pop(h, "Wave", p.wave, spot.center - UDim2.fromScale(0.02, 0), go + FLY + 0.02, {
			from = 0.4,
			to = 0.8,
			time = 0.3,
			zIndex = 6,
			rotation = 180,
		})
	end

	-- Now he fires them.
	local now = AIM + EACH * count + FLY + 0.42
	local hand = scene.onHero(Vector2.new(0.5, 0.62))
	FX.after(h, now - 0.08, function()
		scene.holdPose(0.55)
	end)
	FX.pop(h, "Gate", p.gate, hand + UDim2.fromScale(0.055, 0), now, { from = 0.2, to = 0.85, time = 0.5, zIndex = 6 })
	FX.throw(h, "Volley", p.volley, hand, hand + UDim2.fromScale(0.09, 0), 0.14, now + 0.08, function() end)
	FX.pop(h, "Gone", p.bits, hand + UDim2.fromScale(0.085, 0), now + 0.26, { from = 0.5, to = 1.1, time = 0.35 })
end

return FiveMinutesAgo
