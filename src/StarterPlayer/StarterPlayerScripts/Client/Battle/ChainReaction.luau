--!strict
-- Fallout Behemoth's Chain Reaction: he presses his hands together and lets one bright spark go. Where
-- it hits it splits in two, and those split again, until the last eight go off in pillars of light.

local FX = require(script.Parent.FighterScene)

local ChainReaction = {}

local FEET = Vector2.new(0.5, 1)
local DARK = Color3.fromRGB(8, 26, 4)
local HANDS = Vector2.new(0.05, 0.52)
local LET_GO = 0.42
-- When each round lands, and how long its sparks fly.
local LANDS = { 0.6, 0.92, 1.2, 1.46 }
local FLIGHTS = { 0.18, 0.26, 0.23, 0.21 }

function ChainReaction.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "ChainReaction", 2.9)
	local g = FX.holder(scene.groundLayer, "ChainReactionFloor", 2.9)
	scene.holdPose(LANDS[4] + 0.3)
	local shade = FX.shade(g, DARK)
	FX.tween(shade, 0.4, { BackgroundTransparency = 0.45 })
	FX.tweenLater(LANDS[4] + 0.2, shade, 0.5, { BackgroundTransparency = 1 })

	-- It's pressed together from both sides...
	local hands = scene.onHero(HANDS)
	FX.throw(
		h,
		"In",
		p.inL,
		hands - UDim2.fromScale(0.13, 0),
		hands - UDim2.fromScale(0.03, 0),
		0.24,
		0,
		function() end,
		0
	)
	FX.throw(
		h,
		"In",
		p.inR,
		hands + UDim2.fromScale(0.13, 0),
		hands + UDim2.fromScale(0.03, 0),
		0.24,
		0,
		function() end,
		0
	)
	FX.pop(h, "Lock", p.lock2, hands, 0.04, { from = 1.4, to = 0.5, time = 0.4, zIndex = 5, rotation = 30 })
	FX.pop(h, "Core", p.core, hands, 0.2, { from = 0.2, to = 1.05, time = 0.32, zIndex = 6 })
	FX.pop(h, "Go", p.star, hands, LET_GO - 0.04, { from = 0.3, to = 1.4, time = 0.26, zIndex = 7 })

	local rounds: { { FX.Hit } } = { {}, {}, {}, {} }
	for _, hit in scene.hits do
		table.insert(rounds[math.clamp(hit.pass or 1, 1, 4)], hit)
	end
	local final = 1
	for round, hits in rounds do
		if #hits > 0 then
			final = round
		end
	end
	local pillars: { [number]: boolean } = {}
	for round, hits in rounds do
		local lands, flight = LANDS[round], FLIGHTS[round]
		for i, hit in hits do
			-- Each comes out of the one it split from.
			local parent = if round > 1 then rounds[round - 1][math.ceil(i / 2)] else nil
			local from = if parent then parent.spot.center else hands
			local spread = if round > 1 then 0.018 * ((i % 3) - 1) else 0
			local to = hit.spot.center + UDim2.fromScale(spread, 0.02 * ((i % 2) * 2 - 1) * (round - 1) / 3)
			local t = lands + 0.022 * (i - 1)
			if round == 1 then
				FX.throw(h, "Seed", p.dart or p.seed, from, to, flight, t - flight, function() end)
			else
				-- (Two of one: one goes up and over, the other low.)
				local height = if i % 2 == 0 then 0.17 - 0.02 * round else 0.08
				FX.arc(h, "Split", p.seed or p.dot, from, to, height, flight + 0.05, t - flight, 200)
				FX.arc(h, "Tail", p.dot, from, to, height, flight + 0.05, t - flight + 0.04, 0)
			end
			FX.after(h, t, function()
				hit.land()
				if round == final and i == 1 then
					scene.impact(FX.middle(scene.targets))
				end
			end)
			FX.pop(h, "Star", p.star, to, t, {
				from = 0.3,
				to = if round == 1 then 1.5 elseif round == 4 then 0.8 else 1.1,
				time = 0.3,
				zIndex = 7,
				rotation = 40 * i,
			})
			if round < 4 then
				FX.pop(h, "Split", p.segments, to, t + 0.02, {
					from = 0.2,
					to = 1.1 - 0.15 * round,
					time = 0.36,
					zIndex = 6,
					rotation = 30 * i,
				})
			elseif not pillars[hit.target] then
				-- The last eight.
				pillars[hit.target] = true
				FX.pop(h, "Pillar", p.pillar, hit.spot.feet + UDim2.fromScale(0, 0.02), t, {
					anchor = FEET,
					from = 0.3,
					to = if hit.spot.boss then 1.35 else 1,
					time = 0.7,
					zIndex = 8,
				})
				FX.pop(g, "Floor", p.floor, hit.spot.feet, t, { from = 0.4, to = 1.15, time = 0.7 })
				FX.pop(h, "Bits", p.bits, hit.spot.center, t + 0.1, { from = 0.6, to = 1.6, time = 0.5, zIndex = 9 })
			end
		end
	end
	if #rounds[4] > 0 then
		local middle = FX.middle(scene.targets)
		FX.pop(h, "Sign", p.disc, middle - UDim2.fromScale(0, 0.06), LANDS[4] + 0.05, {
			from = 0.3,
			to = 1.35,
			time = 0.75,
			zIndex = 5,
		})
	end
end

return ChainReaction
