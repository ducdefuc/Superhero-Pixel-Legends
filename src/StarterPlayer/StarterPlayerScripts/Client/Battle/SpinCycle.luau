--!strict
-- Whirlgust's Spin Cycle: he spins up into a tornado and runs into the line. The enemies go round
-- inside it, bump into each other, and drop back into their places.

local FX = require(script.Parent.FighterScene)

local SpinCycle = {}

local FEET = Vector2.new(0.5, 1)
local START, THERE = 0.14, 0.4
-- How long they go round.
local ROUND = 0.62
local TURNS = 1.5
-- The tornado's pictures take turns this fast.
local FRAME = 0.07

function SpinCycle.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "SpinCycle", 2.4)
	local g = FX.holder(scene.groundLayer, "SpinCycleGround", 2.4)
	local home = scene.home()
	local feet = FX.middleFeet(scene)
	local body = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, body)

	-- Round and round, until he's all wind.
	FX.pop(h, "Swirl", p.swirl, scene.hero.center, 0, { from = 0.4, to = 1.8, time = 0.32, rotation = 90 })
	FX.pop(h, "Spin", p.spin, scene.hero.center, 0.05, { from = 0.5, to = 1.4, time = 0.26, rotation = 200 })
	FX.after(h, START, function()
		body.frame.Visible = false
	end)
	local frames: { FX.Piece } = {}
	for _, name in { "tornado", "tornado2", "tornado", "lean" } do
		if p[name] then
			table.insert(frames, p[name])
		end
	end
	local drop = THERE + ROUND
	if #frames > 0 then
		FX.after(h, START, function()
			local art = FX.image("Tornado", p.small or frames[1], 6, h)
			art.AnchorPoint = FEET
			art.Position = home
			local scale = FX.grow(art, 0.5, 1, THERE - START, Enum.EasingStyle.Quad)
			FX.tween(art, THERE - START, { Position = feet }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.tweenLater(THERE - START, scale, 0.2, { Scale = 1.5 }, Enum.EasingStyle.Back)
			FX.travel(h, drop - START, function(t)
				local clock = t * (drop - START)
				local frame = if clock < 0.12 and p.small
					then p.small
					else frames[math.floor(clock / FRAME) % #frames + 1]
				if art.Image ~= frame.image then
					art.Image = frame.image
					art.Size = frame.size
				end
				if t >= 1 then
					art:Destroy()
				end
			end)
		end)
	end
	-- His two saws go round with them.
	for i = 0, 3 do
		FX.pop(g, "Orbit", p.orbit, feet - UDim2.fromScale(0, 0.06), THERE + 0.15 * i, {
			from = 0.7,
			to = 1.25,
			time = 0.24,
			rotation = 45 * i,
		})
	end

	local count = #scene.targets
	local middle = feet - UDim2.fromScale(0, 0.13)
	for index, spot in scene.targets do
		local phase = (index - 1) / math.max(count, 1)
		FX.after(h, THERE - 0.03, function()
			FX.carry(h, spot, ROUND, function(t)
				local turn = (t * TURNS + phase) * math.pi * 2
				local at = middle + UDim2.fromScale(math.cos(turn) * 0.085, math.sin(turn) * 0.05 + 0.08)
				-- Up quickly, and down quickly at the end.
				local share = math.clamp(math.min(t / 0.18, (1 - t) / 0.16), 0, 1)
				share = share * share * (3 - 2 * share)
				return FX.lerp(UDim2.new(), at - spot.feet, share), 720 * t
			end)
		end)
		FX.after(h, drop, function()
			for _, hit in FX.hitsOn(scene, index) do
				hit.land()
			end
		end)
		FX.pop(h, "Burst", p.burst, spot.center, drop, { from = 0.3, to = 1.1, time = 0.4, zIndex = 7 })
		FX.pop(
			h,
			"Bits",
			p.bits,
			spot.feet,
			drop + 0.05,
			{ anchor = FEET, from = 0.6, to = 1.4, time = 0.45, zIndex = 7 }
		)
	end
	-- A spark each time two of them meet: the more there are, the more often.
	local bumps = math.clamp(count * 2 - 1, 1, 7)
	for i = 1, bumps do
		local turn = i * 2.4
		local at = middle + UDim2.fromScale(math.cos(turn) * 0.06, math.sin(turn) * 0.07 + 0.02)
		FX.pop(h, "Bump", p.spark, at, THERE + 0.08 + (ROUND - 0.2) * i / bumps, {
			from = 0.4,
			to = 1.1,
			time = 0.2,
			zIndex = 8,
			rotation = 70 * i,
		})
	end
	FX.after(h, drop, function()
		scene.impact(FX.middle(scene.targets))
	end)
	FX.pop(h, "Fade", p.fade, feet, drop, { anchor = FEET, from = 1.4, to = 1.1, time = 0.4, zIndex = 6 })

	-- And there he is again, a little dizzy.
	FX.after(h, drop + 0.04, function()
		local front = UDim2.fromScale(math.max(home.X.Scale, scene.enemyFront - scene.hero.width * 0.6), feet.Y.Scale)
		body.frame.Position = front
		body.frame.Visible = true
		FX.hop(body, scene.home(), 0.34, 0.1)
	end)
	FX.after(h, drop + 0.4, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return SpinCycle
