--!strict
-- Razor Hornet's Close Shave: everything goes quiet and she's gone. A ring of stings hangs round the
-- strongest enemy, turning slowly, then snaps shut on it, and the double star bursts over the line.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local BuzzCut = require(script.Parent.BuzzCut)

local CloseShave = {}

local RING = 0.34
local SNAP = 1.02
local GAP = 0.06
local FLIGHT = 0.09
-- The ring's radius in canvas heights, and how far it turns before it snaps.
local RADIUS = 0.25
local TURN = 80

function CloseShave.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "CloseShave", 2.95)
	local body = FX.flyer(h, scene.poses.ultimate, scene.home())
	local size = body.frame.Size
	scene.setHidden(true, body)
	local dot: ImageLabel? = nil
	FX.after(h, 0.08, function()
		dot = BuzzCut.shrink(h, scene, body, p.prick)
		local light = dot
		if light then
			FX.tweenLater(0.2, light, 0.14, { ImageTransparency = 1 })
		end
	end)
	Art.wash(h, Color3.fromRGB(18, 4, 30), 0.62, SNAP + 0.24)

	local stings = math.min(scene.openingHits, #scene.hits)
	local prey = scene.hits[1].spot.center
	local ring: { { art: ImageLabel, angle: number } } = {}
	local function place(angle: number, radius: number): UDim2
		local a = math.rad(angle)
		return prey + UDim2.fromScale(math.cos(a) * radius * 9 / 16, math.sin(a) * radius)
	end
	FX.after(h, RING, function()
		local piece = p.sting
		if piece == nil then
			return
		end
		for i = 1, stings do
			local angle = 360 / stings * (i - 1) - 90
			local art = FX.image("Waiting", piece, 5, h)
			art.ImageTransparency = 1
			FX.tween(art, 0.12, { ImageTransparency = 0 }, nil, nil, 0.05 * (i - 1))
			table.insert(ring, { art = art, angle = angle })
		end
		FX.travel(h, SNAP - RING, function(t)
			for _, sting in ring do
				if sting.art.Parent then
					-- They come out of nowhere, hang there, and draw back a little before they strike.
					local angle = sting.angle + TURN * t
					local radius = RADIUS * (1 + 0.35 * (1 - math.min(1, t * 4)) + 0.2 * math.max(0, t - 0.8) * 5)
					sting.art.Position = place(angle, radius)
					sting.art.Rotation = angle + 180
				end
			end
		end)
	end)

	for i = 1, stings do
		local hit = scene.hits[i]
		local t = SNAP + GAP * (i - 1)
		FX.after(h, t, function()
			local sting = ring[i]
			local from = place(i * 72 - 90, RADIUS)
			if sting then
				from = sting.art.Position
				sting.art:Destroy()
			end
			FX.throw(h, "Sting", p.sting, from, hit.spot.center, FLIGHT, 0, function()
				hit.land()
				FX.pop(h, "Snap", p.snap, hit.spot.center, 0, {
					from = 0.4,
					to = 0.55 + 0.07 * i,
					time = 0.22,
					rotation = 72 * i,
					zIndex = 6,
				})
			end)
		end)
	end

	-- One star, then the second out of it.
	local burst = SNAP + GAP * stings + 0.16
	local bursts = #scene.hits - stings
	FX.pop(h, "Star", p.single, prey, burst - 0.08, { from = 0.2, to = 0.9, time = 0.24, zIndex = 6 })
	FX.pop(h, "Stars", p.double, prey, burst + 0.04, { from = 0.4, to = 1.5, time = 0.6, zIndex = 7 })
	FX.pop(h, "Shards", p.shards, prey, burst + 0.05, { from = 0.4, to = 2.6, time = 0.55, zIndex = 6 })
	FX.after(h, burst, function()
		scene.impact(prey)
	end)
	for i = 1, bursts do
		local hit = scene.hits[stings + i]
		local t = burst + 0.1 * math.abs(hit.spot.center.X.Scale - prey.X.Scale) / 0.2
		FX.after(h, t, hit.land)
		FX.pop(
			h,
			"Hit",
			p.snap,
			hit.spot.center,
			t,
			{ from = 0.3, to = 0.8, time = 0.36, rotation = 50 * i, zIndex = 5 }
		)
	end
	FX.after(h, burst + 0.42, function()
		if dot then
			dot.ImageTransparency = 0
			dot.Position = prey - UDim2.fromScale(0, 0.2)
		end
		BuzzCut.regrow(h, scene, body, size, dot, p.prick, 0)
	end)
end

return CloseShave
