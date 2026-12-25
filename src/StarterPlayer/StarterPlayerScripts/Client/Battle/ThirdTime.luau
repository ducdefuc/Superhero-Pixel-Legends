--!strict
-- Winged Juan's Third Time's the Charm: the first flight through the line wobbles, the way back is
-- straight, and the third is a comet that comes down on the last of them.

local FX = require(script.Parent.FighterScene)

local ThirdTime = {}

local FEET = Vector2.new(0.5, 1)
-- When each flight starts and how long it takes.
local FLIGHTS = { { at = 0.12, time = 0.46 }, { at = 0.72, time = 0.27 }, { at = 1.34, time = 0.3 } }
-- The third one's dive comes first, and is this share of its time.
local DIVE = 0.4

local function face(body: FX.Flyer, pose: FX.Pose, left: boolean)
	FX.showPose(body, pose)
	if left then
		local size = body.picture.ImageRectSize
		body.picture.ImageRectOffset += Vector2.new(size.X, 0)
		body.picture.ImageRectSize = Vector2.new(-size.X, size.Y)
	end
end

function ThirdTime.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "ThirdTime", 2.95)
	local g = FX.holder(scene.groundLayer, "ThirdTimeGround", 2.95)
	local home = scene.home()
	local height = scene.hero.height
	local chest = UDim2.fromScale(0, -height * 0.5)
	local body = FX.flyer(h, scene.poses.idle, home)
	scene.setHidden(true, body)

	local first, last = scene.targets[1], scene.targets[1]
	for _, spot in scene.targets do
		if spot.feet.X.Scale > last.feet.X.Scale then
			last = spot
		end
		if spot.feet.X.Scale < first.feet.X.Scale then
			first = spot
		end
	end
	local level = home.Y.Scale - 0.04
	local far = UDim2.fromScale(math.min(last.feet.X.Scale + last.width, 1.02), level)
	local near = UDim2.fromScale(home.X.Scale, level)
	local reach = math.max(far.X.Scale - near.X.Scale, 0.05)

	-- One flight: `path` gives his feet at a share of it; the hits land as he passes their enemy.
	local function fly(number: number, path: (number) -> UDim2, trail: FX.Piece?, turned: boolean, size: number)
		local flight = FLIGHTS[number]
		FX.after(h, flight.at, function()
			face(body, scene.poses.ultimate, turned)
			local puff = 0
			FX.travel(h, flight.time, function(t)
				local feet = path(t)
				body.frame.Position = feet
				if trail and t >= puff then
					puff = t + 0.2
					FX.pop(h, "Trail", trail, feet + chest + UDim2.fromScale(if turned then 0.04 else -0.04, 0), 0, {
						from = 0.8,
						to = size,
						time = 0.2,
						rotation = if turned then 180 else 0,
						zIndex = 3,
					})
				end
			end)
		end)
	end

	-- The first: up and down, tipping over.
	fly(1, function(t)
		body.picture.Rotation = 24 * math.sin(t * 15) * (1 - t * 0.3)
		return FX.lerp(home, far, t) - UDim2.fromScale(0, 0.075 * math.abs(math.sin(t * 9.5)))
	end, p.speed, false, 1)
	FX.after(h, FLIGHTS[1].at + FLIGHTS[1].time, function()
		-- Whoa: he spins to a stop.
		FX.tween(body.picture, 0.12, { Rotation = 360 })
		FX.after(h, 0.13, function()
			body.picture.Rotation = 0
		end)
	end)
	-- The second: straight back.
	fly(2, function(t)
		return FX.lerp(far, near, t)
	end, p.line, true, 1.5)

	-- The third: up, and down on them as a comet.
	local top = UDim2.fromScale(near.X.Scale + 0.03, level - 0.42)
	FX.after(h, FLIGHTS[2].at + FLIGHTS[2].time + 0.02, function()
		face(body, scene.poses.ultimate, false)
		FX.tween(body.frame, 0.26, { Position = top }, Enum.EasingStyle.Quart)
		FX.pop(h, "Climb", p.pair, near + chest, 0, { to = 1, time = 0.24, rotation = -90 })
	end)
	local third = FLIGHTS[3]
	local entry = UDim2.fromScale(first.feet.X.Scale - first.width * 0.6, level)
	FX.after(h, third.at, function()
		local comet = p.comet and FX.image("Comet", p.comet, 3, h)
		local head = p.head and FX.image("Head", p.head, 5, h)
		if comet then
			FX.grow(comet, 0.5, 1.15, 0.12)
		end
		if head then
			FX.grow(head, 0.5, 1.3, 0.12)
		end
		FX.travel(h, third.time, function(t)
			local feet
			if t < DIVE then
				feet = FX.lerp(top, entry, t / DIVE)
			else
				feet = FX.lerp(entry, far, (t - DIVE) / (1 - DIVE))
			end
			body.frame.Position = feet
			local at = feet + chest
			if comet then
				-- Its tail points up and back, then swings level behind him.
				local lay = math.clamp((t - DIVE * 0.6) / 0.25, 0, 1)
				comet.Rotation = 14 - 32 * lay
				comet.Position = at - UDim2.fromScale(comet.Size.X.Scale * 0.42, 0.05 * (1 - lay))
			end
			if head then
				head.Rotation = if t < DIVE then 32 else 0
				head.Position = at + UDim2.fromScale(0.015, 0)
			end
			if t >= 1 then
				if comet then
					FX.fade(comet, 0.18, 0)
				end
				if head then
					FX.fade(head, 0.12, 0)
				end
			end
		end)
	end)

	local struck: { [number]: number } = {}
	for i, hit in scene.hits do
		local pass = (struck[hit.target] or 0) + 1
		struck[hit.target] = pass
		local flight = FLIGHTS[math.min(pass, #FLIGHTS)]
		local share = math.clamp((hit.spot.feet.X.Scale - near.X.Scale) / reach, 0, 1)
		local t
		if pass == 1 then
			t = flight.at + flight.time * share
		elseif pass == 2 then
			t = flight.at + flight.time * (1 - share)
		else
			local along =
				math.clamp((hit.spot.feet.X.Scale - entry.X.Scale) / math.max(far.X.Scale - entry.X.Scale, 0.01), 0, 1)
			t = flight.at + flight.time * (DIVE + (1 - DIVE) * along)
		end
		FX.after(h, t, hit.land)
		if pass == 1 then
			FX.pop(
				h,
				"Graze",
				p.small,
				hit.spot.center,
				t,
				{ to = 0.9, time = 0.22, rotation = 30 * (-1) ^ i, zIndex = 5 }
			)
		elseif pass == 2 then
			FX.pop(h, "Cut", p.slash, hit.spot.center, t, { to = 1.05, time = 0.26, rotation = 180, zIndex = 5 })
		else
			FX.pop(h, "Smash", p.burst, hit.spot.center, t, { from = 0.3, to = 1.1, time = 0.4, zIndex = 6 })
			FX.pop(h, "Star", p.star, hit.spot.center, t + 0.05, { to = 1, time = 0.3, zIndex = 7 })
		end
	end

	local finish = third.at + third.time
	local ground = UDim2.fromScale(math.min(far.X.Scale - 0.03, 0.96), last.feet.Y.Scale)
	FX.after(h, finish, function()
		scene.impact(FX.middle(scene.targets))
	end)
	FX.pop(h, "Ground", p.ground, ground, finish, { anchor = FEET, from = 0.3, to = 1.5, time = 0.55, zIndex = 6 })
	FX.pop(g, "Ring", p.ring, ground, finish, { from = 0.3, to = 1.25, time = 0.6 })
	FX.after(h, finish + 0.4, function()
		FX.showPose(body, scene.poses.idle)
		FX.hop(body, scene.home(), 0.38, 0.2)
	end)
	FX.after(h, finish + 0.8, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return ThirdTime
