--!strict
-- Senti Robot braces, scans the line, then sweeps the chest beam through
-- each lock. The contact follows the beam tip, including between rows.
local FX = require(script.Parent.FighterScene)
local SkinLooks = require(script.Parent.SkinLooks)
local SentinelBeam = {}
local CHEST = Vector2.new(0.064, 0.45)

function SentinelBeam.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "SentinelBeam", 2.4)
	local sky = FX.holder(scene.groundLayer, "Scanner", 2.4)
	local chest = scene.onHero(SkinLooks.point(scene, "chest", CHEST))
	local tint = FX.shade(sky, SkinLooks.wash(scene, Color3.fromRGB(39, 7, 47)))
	FX.tween(tint, 0.32, { BackgroundTransparency = 0.5 })
	scene.holdPose(1.97)
	local core = FX.image("Reactor", p.core, 5, layer)
	core.Position = chest
	FX.grow(core, 0.12, 1.18, 0.52)
	for i = 1, 10 do
		local a = i * math.pi * 0.2
		local from = chest + UDim2.fromScale(0.116 * math.cos(a), 0.206 * math.sin(a))
		FX.throw(layer, "Charge", p.streak, from, chest, 0.19, i * 0.036, function() end)
	end
	local count = #scene.hits
	local gap = math.min(0.179, 0.71 / math.max(1, count - 1))
	local last = 0.8 + (count - 1) * gap
	for i, hit in scene.hits do
		local lock = FX.image("Lock", p.lock, 2, layer)
		lock.Position = hit.spot.center
		lock.ImageTransparency = 1
		FX.tween(lock, 0.12, { ImageTransparency = 0.16 }, nil, nil, 0.09 + 0.37 * i / count)
		FX.tween(lock, 0.68, { Rotation = 180 })
		local at = 0.8 + (i - 1) * gap
		FX.tweenLater(at, lock, 0.09, { ImageTransparency = 1 })
		FX.pop(layer, "BeamContact", p.impact, hit.spot.center, at, { from = 0.35, to = 1.18, time = 0.48, zIndex = 4 })
		FX.after(layer, at, function()
			hit.land()
			if i == count then
				scene.impact(hit.spot.center)
			end
		end)
	end
	FX.after(layer, 0.55, function()
		local beam = FX.image("Beam", p.beam, 3, layer)
		local function point(at: UDim2)
			beam.Position = FX.lerp(chest, at, 0.5)
			beam.Rotation = FX.angle(layer, chest, at)
			beam.Size = UDim2.fromScale(FX.length(layer, chest, at), p.beam.size.Y.Scale)
		end
		local duration = last - 0.55
		FX.travel(layer, duration, function(t)
			local elapsed = t * duration
			if elapsed < 0.25 then
				point(FX.lerp(chest, scene.hits[1].spot.center, (elapsed / 0.25) ^ 2))
			else
				local step = (elapsed - 0.25) / gap
				local i = math.min(math.floor(step) + 1, count)
				point(FX.lerp(scene.hits[i].spot.center, scene.hits[math.min(i + 1, count)].spot.center, step % 1))
			end
		end)
		FX.fade(beam, 0.22, duration + 0.19)
	end)
	FX.pop(layer, "Ignition", p.star, chest, 0.49, { from = 0.18, to = 1.34, time = 0.49, zIndex = 6 })
	FX.fade(core, 0.25, last + 0.16)
	FX.tweenLater(last + 0.13, tint, 0.45, { BackgroundTransparency = 1 })
end
return SentinelBeam
