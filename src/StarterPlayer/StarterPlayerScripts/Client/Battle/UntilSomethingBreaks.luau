--!strict
-- Masteros's Until Something Breaks: he slams the ground with both fists. Then harder. The first one is a green flame,
-- the fifth the whole ground coming up, four of him high. When something falls he's done ("Broke").

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)

local UntilSomethingBreaks = {}

local FIRST, GAP = 0.34, 0.37
-- How long his fists take down from the top.
local DOWN = 0.09
local FEET = Vector2.new(0.5, 1)
local GREEN, PALE = Color3.fromRGB(10, 34, 4), Color3.fromRGB(226, 255, 170)

local function slamAt(slam: number): number
	return FIRST + GAP * (slam - 1)
end

function UntilSomethingBreaks.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "UntilSomethingBreaks", 3)
	local g = FX.holder(scene.groundLayer, "UntilSomethingBreaksFloor", 3.4)
	local home = scene.home()
	local tall = scene.hero.height
	local flyer = FX.flyer(h, scene.poses.attack, home)
	scene.setHidden(true, flyer)
	scene.heal()

	-- The hits of each slam, and which one is the last.
	local slams: { { FX.Hit } } = {}
	local last = 1
	for _, hit in scene.hits do
		local slam = hit.pass or 1
		slams[slam] = slams[slam] or {}
		table.insert(slams[slam], hit)
		last = math.max(last, slam)
	end
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local middle = UDim2.fromScale((left + right) / 2, floor + 0.015)
	local ends = slamAt(last)
	Art.wash(g, GREEN, 0.38, ends + 0.7)

	-- What comes up under them, a size bigger every time.
	local function erupt(slam: number, t: number)
		local function up(name: string, piece: FX.Piece?, x: number, size: number, time: number, zIndex: number)
			FX.pop(h, name, piece, UDim2.fromScale(x, middle.Y.Scale), t, {
				from = 0.25,
				to = size,
				time = time,
				zIndex = zIndex,
				anchor = FEET,
			})
		end
		local x = middle.X.Scale
		if slam == 1 then
			up("Flame", p.flame, x, 1.2, 0.42, 6)
		elseif slam == 2 then
			up("Ground", p.ground, x, 1.25, 0.45, 3)
			up("Rubble", p.rubble, x, 1.1, 0.5, 6)
		elseif slam == 3 then
			up("RockL", p.rockLeft, left - 0.01, 1.35, 0.5, 6)
			up("RockR", p.rockRight, right + 0.01, 1.35, 0.5, 6)
			up("Flame", p.flame, x, 1.7, 0.42, 3)
		elseif slam == 4 then
			up("Cracks", p.cracks, x, 1.5, 0.6, 6)
			up("Pillar", p.pillar, x, 1.45, 0.6, 3)
		else
			up("Giant", p.giant, x, 1.6, 1.05, 3)
			up("PillarL", p.pillar, left - 0.05, 1.05, 0.7, 2)
			up("PillarR", p.pillar, right + 0.05, 1.05, 0.7, 2)
			up("Cracks", p.cracks, x, 1.7, 1, 7)
			-- (Only the skin's has them: the six stones, up out of it.)
			for i = 1, 6 do
				local gem = p["gem" .. i]
				local to = UDim2.fromScale(x + 0.085 * (i - 3.5), floor)
				FX.arc(h, "Gem", gem, UDim2.fromScale(x, floor - 0.2), to, 0.34, 0.9, t + 0.05, 260 * (i - 3.5))
			end
		end
		for i = 1, slam + 1 do
			local side = if i % 2 == 0 then 1 else -1
			local out = UDim2.fromScale(x + side * (0.05 + 0.035 * i), floor + 0.02)
			FX.arc(h, "Rock", p.rock, UDim2.fromScale(x, floor), out, 0.12 + 0.04 * slam, 0.55, t, 200 * side)
		end
	end

	for slam = 1, last do
		local t = slamAt(slam)
		local rise = 0.05 + 0.035 * slam
		-- Up...
		FX.after(h, t - GAP + 0.1, function()
			FX.showPose(flyer, scene.poses.attack)
			FX.tween(flyer.frame, GAP - 0.1 - DOWN, { Position = home - UDim2.fromScale(0, rise) })
			FX.tween(flyer.picture, GAP - 0.1 - DOWN, { Rotation = -12 })
		end)
		-- ...and down.
		FX.after(h, t - DOWN, function()
			FX.showPose(flyer, scene.poses.ultimate)
			FX.tween(flyer.picture, DOWN, { Rotation = 0 })
			FX.tween(flyer.frame, DOWN, { Position = home }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		local fists = home + UDim2.fromScale(0.03, 0.01)
		FX.pop(g, "Fists", p.ground, fists, t, { from = 0.3, to = 0.4 + 0.12 * slam, time = 0.4, anchor = FEET })
		FX.pop(h, "Spark", p.spark, fists, t, { from = 0.4, to = 1 + 0.3 * slam, time = 0.25, zIndex = 5 })
		-- It runs over to them.
		FX.throw(
			h,
			"Wave",
			p.wave,
			fists - UDim2.fromScale(0, tall * 0.2),
			middle - UDim2.fromScale(0, tall * 0.2),
			0.08,
			t,
			function() end
		)
		erupt(slam, t + 0.07)
		FX.after(h, t + 0.08, function()
			for _, hit in slams[slam] or {} do
				hit.land()
				local spot = hit.spot
				FX.carry(h, spot, 0.3, function(s)
					local up = math.sin(s * math.pi)
					return UDim2.fromScale(0, -(0.02 + 0.022 * slam) * up), (if slam % 2 == 0 then 8 else -8) * up
				end)
			end
			if slam == last then
				scene.impact(FX.middle(scene.targets))
			elseif scene.shake then
				scene.shake(0.25 + 0.12 * slam)
			end
		end)
	end

	-- What broke.
	for i, hit in slams[last] or {} do
		FX.pop(h, "Boom", p.boom, hit.spot.center, ends + 0.1, {
			from = 0.3,
			to = if hit.spot.boss then 1.1 else 0.6,
			time = 0.45,
			zIndex = 8,
			rotation = 25 * i,
		})
	end
	FX.pop(
		g,
		"Left",
		p.cracks,
		middle + UDim2.fromScale(0, 0.02),
		ends + 0.1,
		{ from = 0.8, to = 1, time = 1.6, anchor = FEET }
	)
	FX.after(h, ends + 0.55, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

-- "Broke": it took him `count` slams.
function UntilSomethingBreaks.update(layer: Frame, _ground: Frame, context: FX.Later)
	local h = FX.holder(layer, "Broke", 3.4)
	local at = context.home() - UDim2.fromScale(0, context.hero.height * 1.3 + 0.04)
	FX.say(h, "THAT'LL DO.", at, 0.085, PALE, slamAt(context.count or 1) + 0.5, 1)
end

return UntilSomethingBreaks
