--!strict
-- Nightshift Patriot's Price Match: his shield goes down the line with a red crescent, comes back,
-- and goes again with three. Then he braces behind it and the ground erupts under all of them.

local FX = require(script.Parent.FighterScene)

local PriceMatch = {}

local FEET = Vector2.new(0.5, 1)
-- The two throws, there and back.
local THROWS = { { at = 0.2, there = 0.26, back = 0.2 }, { at = 0.86, there = 0.24, back = 0.2 } }
-- This share of the way there is up to the front of their line.
local OUT = 0.45
local SLAM = 1.52

function PriceMatch.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "PriceMatch", 2.9)
	local g = FX.holder(scene.groundLayer, "PriceMatchGround", 2.9)
	local body = FX.flyer(h, scene.poses.ultimate, scene.home())
	scene.setHidden(true, body)
	FX.follow(h, body, scene.home, 2.7)
	local function hand(): UDim2
		return FX.fromFeet(scene.home(), scene.hero.height, Vector2.new(0.5, 0.6))
	end

	local first, last = math.huge, 0
	for _, spot in scene.targets do
		first = math.min(first, spot.feet.X.Scale - spot.width / 2)
		last = math.max(last, spot.feet.X.Scale + spot.width / 2)
	end
	local level = hand().Y.Scale
	local far = UDim2.fromScale(math.min(last + 0.03, 1.02), level)
	-- The share of the way down the line that `x` is at (his line starts at its front).
	local function along(x: number): number
		return math.clamp((x - first) / math.max(far.X.Scale - first, 0.05), 0, 1)
	end

	-- Each pass's hits, by its number.
	local taken: { [number]: number } = {}
	local passes: { { FX.Hit } } = { {}, {}, {} }
	for _, hit in scene.hits do
		local pass = math.min((taken[hit.target] or 0) + 1, #passes)
		taken[hit.target] = pass
		table.insert(passes[pass], hit)
	end

	local finish = 0.5
	for number, throw in THROWS do
		local hits = passes[number]
		if #hits == 0 then
			continue
		end
		local away = if number == 1 then p.one else p.three
		FX.after(h, throw.at, function()
			FX.showPose(body, scene.poses.attack)
		end)
		if away then
			FX.after(h, throw.at, function()
				local art = FX.image("Shield", away, 5, h)
				FX.grow(art, 0.5, if number == 1 then 0.95 else 1.05, 0.12)
				local from, front = hand(), UDim2.fromScale(first, level)
				FX.travel(h, throw.there, function(t)
					art.Position = if t < OUT
						then FX.lerp(from, front, t / OUT)
						else FX.lerp(front, far, (t - OUT) / (1 - OUT))
				end)
				FX.after(h, throw.there, function()
					art:Destroy()
				end)
			end)
		end
		for _, hit in hits do
			local t = throw.at + throw.there * (OUT + (1 - OUT) * along(hit.spot.feet.X.Scale))
			FX.after(h, t, hit.land)
			FX.pop(h, "Spark", p.spark, hit.spot.center, t, {
				from = 0.3,
				to = 0.7 + 0.25 * number,
				time = 0.28,
				rotation = 25 * number,
				zIndex = 6,
			})
		end
		-- Off the edge of the screen's end and home again.
		local turn = throw.at + throw.there
		FX.pop(h, "Bounce", p.spark, far, turn, { to = 0.8, time = 0.2 })
		FX.after(h, turn, function()
			FX.throw(h, "Return", p.fly, far, hand(), throw.back, 0, function()
				FX.showPose(body, scene.poses.idle)
				FX.pop(h, "Catch", p.bits, hand(), 0, { to = 0.9, time = 0.24 })
			end)
		end)
		finish = turn + throw.back + 0.15
	end

	local hits = passes[3]
	if #hits > 0 then
		-- Down behind the shield, and up out of the ground.
		FX.after(h, SLAM - 0.14, function()
			FX.showPose(body, scene.poses.ultimate)
			FX.tween(body.picture, 0.12, { Position = UDim2.fromScale(0, -0.12) })
			FX.tweenLater(0.1, body.picture, 0.06, { Position = UDim2.fromScale(0, 0) })
		end)
		local wave = p.wave
		if wave then
			FX.after(h, SLAM, function()
				local under = scene.home() + UDim2.fromScale(scene.hero.width * 0.55, 0)
				FX.pop(h, "Slam", p.slam, under, 0, { anchor = FEET, from = 0.3, to = 0.9, time = 0.5, zIndex = 5 })
				local art = FX.image("Wave", wave, 5, h)
				art.Position = hand()
				FX.grow(art, 0.4, 1.15, 0.2)
				FX.tween(art, 0.26, { Position = far }, Enum.EasingStyle.Linear)
				FX.fade(art, 0.12, 0.2)
			end)
		end
		local rise = { rise = 0.12, hold = 0.24, sink = 0.24 }
		local middle = (math.min(first, last) + last) / 2
		local base = scene.targets[1].feet.Y.Scale + 0.015
		-- As long as their line.
		local size = math.clamp((last - first + 0.08) / (if p.ground then p.ground.size.X.Scale else 1), 0.8, 1.9)
		FX.rise(g, "Eruption", p.ground, UDim2.fromScale(middle, base), SLAM + 0.1, rise, 3, size)
		FX.after(h, SLAM + 0.12, function()
			scene.impact(FX.middle(scene.targets))
		end)
		for i, hit in hits do
			local t = SLAM + 0.05 + 0.18 * along(hit.spot.feet.X.Scale)
			FX.after(h, t, hit.land)
			FX.pop(h, "Burst", p.slam, hit.spot.feet, t, {
				anchor = FEET,
				from = 0.3,
				to = if i % 2 == 0 then 0.85 else 1.05,
				time = 0.46,
				zIndex = 6,
			})
			FX.pop(h, "Bits", p.bits, hit.spot.center, t + 0.05, { from = 0.4, to = 1.5, time = 0.4, zIndex = 7 })
		end
		finish = SLAM + 0.72
	end
	FX.after(h, finish, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return PriceMatch
