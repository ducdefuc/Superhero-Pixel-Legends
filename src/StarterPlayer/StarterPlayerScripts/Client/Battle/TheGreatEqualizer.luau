--!strict
-- Pale Horseman's The Great Equalizer: he leaves the ground, and a tornado of feathers walks through the line
-- three times. One blade comes down on the weakest of them. Then the same one on everybody else.

local FX = require(script.Parent.FighterScene)

local TheGreatEqualizer = {}

local RISE, PASS = 0.24, 0.3
local FALL = 0.13
local FEET = Vector2.new(0.5, 1)

-- A blade out of the sky into the fighter.
local function judge(h: Frame, p: { [string]: FX.Piece }, spot: FX.Spot, t: number, scale: number)
	local blade = p.blade
	if blade then
		FX.after(h, t, function()
			local art = FX.image("Blade", blade, 9, h)
			art.Rotation = 90
			art.Size = UDim2.fromScale(blade.size.X.Scale * scale, blade.size.Y.Scale * scale)
			local over = spot.center - UDim2.fromScale(0, 0.62)
			art.Position = over
			FX.tween(art, FALL, { Position = spot.center }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.fade(art, 0.25, FALL + 0.16)
		end)
	end
	FX.pop(h, "Burst", p.burst, spot.center, t + FALL, { from = 0.25, to = 0.62 * scale, time = 0.45, zIndex = 8 })
	FX.pop(h, "Fan", p.fan, spot.feet, t + FALL + 0.03, {
		from = 0.4,
		to = 0.65 * scale,
		time = 0.45,
		zIndex = 7,
		anchor = FEET,
	})
end

function TheGreatEqualizer.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "TheGreatEqualizer", 3)
	local g = FX.holder(scene.groundLayer, "TheGreatEqualizerSky", 3)
	local home = scene.home()
	local high = UDim2.fromScale(0, 0.11)
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local tint = FX.shade(g, Color3.fromRGB(20, 8, 38))
	FX.tween(tint, 0.3, { BackgroundTransparency = 0.4 })

	-- What came when: the passes, the weakest one, and the others.
	local passes: { { FX.Hit } }, one: { FX.Hit }, rest: { FX.Hit } = { {}, {}, {} }, {}, {}
	for _, hit in scene.hits do
		local pass = hit.pass or 1
		if pass == 4 then
			table.insert(one, hit)
		elseif pass >= 5 then
			table.insert(rest, hit)
		else
			table.insert(passes[math.clamp(pass, 1, 3)], hit)
		end
	end

	-- Off the ground.
	local flyer = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	FX.tween(flyer.frame, RISE, { Position = home - high }, Enum.EasingStyle.Back)
	if p.whirl then
		local art = FX.image("Whirl", p.whirl, 3, h)
		art.Position = home - UDim2.fromScale(0, 0.045)
		art.Size = UDim2.fromScale(p.whirl.size.X.Scale * 0.8, p.whirl.size.Y.Scale * 0.34)
		FX.grow(art, 0.3, 1.1, RISE)
		FX.fade(art, 0.3, RISE)
	end
	FX.pop(h, "Swarm", p.swarm, scene.hero.center, 0.05, { from = 0.4, to = 1.3, time = 0.45, zIndex = 5 })

	-- The tornado: there, back, and there again.
	local front, behind = scene.heroFront.X.Scale + 0.03, math.min(right + 0.13, 1)
	local ways = { { front, behind }, { behind, left - 0.1 }, { left - 0.1, behind } }
	local tornado = p.tornado
	local art: ImageLabel? = nil
	if tornado then
		local made = FX.image("Tornado", tornado, 7, h)
		made.AnchorPoint = FEET
		made.Size = UDim2.fromScale(tornado.size.X.Scale * 0.92, tornado.size.Y.Scale * 0.92)
		made.Position = UDim2.fromScale(front, floor + 0.02)
		made.Visible = false
		FX.after(h, RISE - 0.08, function()
			made.Visible = true
		end)
		art = made
	end
	for i, way in ways do
		local t = RISE + PASS * (i - 1)
		FX.after(h, t, function()
			if art and tornado then
				FX.tween(art, PASS, { Position = UDim2.fromScale(way[2], floor + 0.02) }, Enum.EasingStyle.Linear)
				FX.tween(art, PASS / 2, { Rotation = if i == 2 then -9 else 9 }, Enum.EasingStyle.Sine)
				-- It spins: narrow, and wide again.
				for turn = 0, 2 do
					local wide = if turn % 2 == 0 then 0.6 else 0.95
					FX.tweenLater(PASS / 3 * turn, art, PASS / 3, {
						Size = UDim2.fromScale(tornado.size.X.Scale * wide, tornado.size.Y.Scale * 0.92),
					}, Enum.EasingStyle.Sine)
				end
			end
		end)
		local whole = way[2] - way[1]
		for _, hit in passes[i] do
			local share = math.clamp((hit.spot.center.X.Scale - way[1]) / whole, 0, 1)
			local at = t + PASS * share
			FX.after(h, at, function()
				hit.land()
				FX.carry(h, hit.spot, 0.26, function(s)
					return UDim2.fromScale(0, -0.04 * math.sin(s * math.pi)), 16 * math.sin(s * math.pi * 2)
				end)
			end)
			FX.pop(
				h,
				"Cut",
				p.arc,
				hit.spot.center,
				at,
				{ from = 0.3, to = 0.6, time = 0.22, zIndex = 8, rotation = 90 * i }
			)
		end
	end
	local gone = RISE + PASS * 3
	if art then
		FX.fade(art, 0.16, gone - 0.04)
	end
	FX.pop(
		h,
		"Bits",
		p.bits,
		UDim2.fromScale(behind, floor - 0.12),
		gone,
		{ from = 0.6, to = 2, time = 0.4, zIndex = 7 }
	)

	-- One of them.
	local judged = gone + 0.12
	for _, hit in one do
		judge(h, p, hit.spot, judged, 1.15)
		FX.after(h, judged + FALL, function()
			hit.land()
			if #rest == 0 then
				scene.impact(hit.spot.center)
			end
		end)
	end
	-- And all the others, down to where that one is.
	local even = judged + FALL + 0.24
	for _, hit in rest do
		judge(h, p, hit.spot, even, 1)
		FX.after(h, even + FALL, hit.land)
	end
	if #rest > 0 then
		FX.after(h, even + FALL, function()
			scene.impact(FX.middle(scene.targets))
		end)
	end
	local over = even + FALL + 0.3
	FX.tweenLater(over, tint, 0.3, { BackgroundTransparency = 1 })
	FX.tweenLater(over, flyer.frame, 0.2, { Position = home }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	FX.after(h, over + 0.2, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return TheGreatEqualizer
