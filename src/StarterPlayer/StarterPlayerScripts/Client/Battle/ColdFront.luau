--!strict
-- Snow Tempest's Cold Front: a splinter of ice drives into the line and is a bigger wedge at every
-- enemy it goes through, until the whole of it stands up as a wall of spikes.

local FX = require(script.Parent.FighterScene)

local ColdFront = {}

local START = 0.26
local DRIVE = 0.72
local FEET = Vector2.new(0.5, 1)

function ColdFront.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "ColdFront", 2.8)
	local g = FX.holder(scene.groundLayer, "ColdFrontIce", 2.8)
	scene.holdPose(1.5)
	local wedges = { p.first, p.second, p.third, p.wall }
	local front = scene.heroFront
	FX.pop(h, "Breath", p.glint, front, 0.04, { from = 0.2, to = 1.2, time = 0.26, zIndex = 5 })
	FX.pop(h, "Breath", p.chips, front, 0.12, { from = 0.3, to = 0.9, time = 0.3 })

	-- The way through them, front to back.
	local first, last = front.X.Scale, scene.hits[#scene.hits].spot.center.X.Scale
	local length = math.max(last - first, 0.05)
	local function shareOf(spot: FX.Spot): number
		return math.clamp((spot.center.X.Scale - first) / length, 0.05, 1)
	end
	FX.after(h, START, function()
		local wedge = FX.image("Wedge", wedges[1] or p.glint, 5, h)
		local scale = FX.grow(wedge, 1, 1, 0.01)
		local place = 0
		FX.travel(h, DRIVE, function(t)
			-- It grows on the way to the next enemy, and with each one it goes through.
			local nextHit = scene.hits[place + 1]
			while nextHit and t >= shareOf(nextHit.spot) - 0.001 do
				place += 1
				local spot = nextHit.spot
				local number = place
				nextHit.land()
				local piece = wedges[math.min(number + 1, #wedges)]
				if piece then
					wedge.Image = piece.image
					wedge.Size = piece.size
				end
				FX.pop(
					h,
					"Chips",
					p.chips,
					spot.center,
					0,
					{ from = 0.4, to = 0.9 + 0.2 * number, time = 0.36, zIndex = 6 }
				)
				FX.rise(
					h,
					"Trail",
					p.cluster,
					spot.feet,
					0.02,
					{ rise = 0.12, hold = math.max(0.1, 0.55 - 0.08 * number), sink = 0.12 },
					4,
					0.7 + 0.1 * math.min(number, 4)
				)
				if number == #scene.hits then
					FX.fade(wedge, 0.16, 0.05)
				end
				nextHit = scene.hits[place + 1]
			end
			local from, to = front, front
			for i, hit in scene.hits do
				if t <= shareOf(hit.spot) or i == #scene.hits then
					to = hit.spot.center
					break
				end
				from = hit.spot.center
			end
			local span = math.max(to.X.Scale - from.X.Scale, 0.01)
			local x = first + length * t
			wedge.Position = UDim2.fromScale(
				x,
				from.Y.Scale + (to.Y.Scale - from.Y.Scale) * math.clamp((x - from.X.Scale) / span, 0, 1)
			)
			scale.Scale = 1 + 0.12 * math.sin(t * 40)
		end)
	end)

	-- All of it stands up at once.
	local stand = START + DRIVE + 0.1
	local middle = FX.middleFeet(scene)
	FX.after(h, stand, function()
		scene.impact(FX.middle(scene.targets))
	end)
	FX.pop(g, "Frost", p.shatter, middle, stand, { from = 0.4, to = 2, time = 0.8 })
	for i, spot in scene.targets do
		local number = math.min(i, 4)
		local t = stand + 0.03 * (i - 1)
		FX.rise(
			h,
			"Spikes",
			if i % 2 == 0 and p.crystals then p.crystals else p.spikes,
			spot.feet + UDim2.fromScale(0, 0.01),
			t,
			{ rise = 0.14, hold = 0.5, sink = 0.2 },
			6,
			0.62 + 0.09 * number
		)
		FX.pop(h, "Glint", p.glint, spot.center, t + 0.2, { to = 0.9, time = 0.3, zIndex = 7 })
		FX.pop(
			h,
			"Shatter",
			p.shatter,
			spot.feet,
			t + 0.68,
			{ anchor = FEET, from = 0.6, to = 1, time = 0.34, zIndex = 6 }
		)
	end
end

return ColdFront
