--!strict
-- Hive Baron's Liquidation: one dart, then two, then four at once from all his stingers. Then a gold
-- hexagon closes round every enemy and its account with him, as big as what it pays.

local FX = require(script.Parent.FighterScene)

local Liquidation = {}

-- The darts in each volley, and when it goes.
local VOLLEYS = { { count = 1, at = 0.2 }, { count = 2, at = 0.46 }, { count = 4, at = 0.76 } }
local STAGGER = 0.035
local FLIGHT = 0.15
local CLOSE = 1.2
local SEAL = 0.34
-- His four stingers' tips in his ultimate pose, in his widths across and heights up.
local TIPS = { Vector2.new(0.42, 1.02), Vector2.new(0.46, 0.72), Vector2.new(-0.1, 1), Vector2.new(-0.42, 0.78) }

function Liquidation.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Liquidation", 2.8)
	scene.holdPose(1.7)

	-- The darts come first; the closing of the accounts is its own pass.
	local darts: { FX.Hit }, closing: { FX.Hit } = {}, {}
	for _, hit in scene.hits do
		table.insert(if hit.pass == 2 then closing else darts, hit)
	end

	local index = 0
	for number, volley in VOLLEYS do
		for i = 1, volley.count do
			index += 1
			local hit = darts[index]
			if hit == nil then
				break
			end
			local t = volley.at + STAGGER * (i - 1)
			local tip = scene.onHero(TIPS[(i - 1) % #TIPS + 1])
			local to = hit.spot.center + UDim2.fromScale(0, 0.02 * ((i % 3) - 1))
			FX.pop(h, "Muzzle", p.spark, tip, t, { from = 0.3, to = 0.9, time = 0.18, zIndex = 5 })
			FX.throw(h, "Dart", if number == 1 then p.one else p.dart, tip, to, FLIGHT, t, function()
				hit.land()
				FX.pop(h, "Prick", if number == #VOLLEYS then p.prick else p.star, to, 0, {
					from = 0.3,
					to = if number == #VOLLEYS then 0.7 else 0.9,
					time = 0.26,
					zIndex = 5,
				})
			end)
		end
	end

	-- (Everyone paid up already: the last dart was the end of it.)
	if #closing == 0 then
		FX.after(h, VOLLEYS[#VOLLEYS].at + FLIGHT + 0.1, function()
			scene.impact(FX.middle(scene.targets))
		end)
		return
	end
	local most = 1
	for _, hit in closing do
		most = math.max(most, hit.damage or 1)
	end
	local flash = scene.onHero(Vector2.new(0.05, 0.55))
	FX.pop(h, "Core", p.core, flash, CLOSE - 0.1, { from = 0.4, to = 1.8, time = 0.4, zIndex = 5 })
	for i, hit in closing do
		local spot = hit.spot
		-- What it pays, next to the biggest account.
		local share = math.sqrt((hit.damage or most) / most)
		local t = CLOSE + 0.03 * (i - 1)
		local ring = p.ring
		if ring then
			FX.after(h, t, function()
				local art = FX.image("Ring", ring, 5, h)
				art.Position = spot.center
				art.Rotation = -60
				art.ImageTransparency = 0.5
				FX.grow(art, 1.9, 0.7 + 0.35 * share, SEAL, Enum.EasingStyle.Quart)
				FX.tween(art, SEAL, { Rotation = 0, ImageTransparency = 0 })
				FX.after(h, SEAL, function()
					art:Destroy()
				end)
			end)
		end
		FX.after(h, t + SEAL, hit.land)
		FX.pop(h, "Seal", p.seal, spot.center, t + SEAL, {
			from = 0.2,
			to = 0.3 + 0.6 * share,
			time = 0.55,
			zIndex = 6,
		})
		FX.pop(h, "Coins", p.bits, spot.center, t + SEAL + 0.06, {
			from = 0.5,
			to = 1 + share,
			time = 0.5,
			zIndex = 7,
			rotation = 30 * i,
		})
	end
	FX.after(h, CLOSE + SEAL, function()
		scene.impact(FX.middle(scene.targets))
	end)
end

return Liquidation
