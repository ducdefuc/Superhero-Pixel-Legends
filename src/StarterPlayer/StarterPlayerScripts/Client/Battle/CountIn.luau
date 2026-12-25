--!strict
-- Beatle Hero's Count-In: one, two, three, four. A bolt on the first beat, two on the second, three
-- on the third, and on the fourth four at once that run together into one big cluster.

local Effects = require(script.Parent.Effects)
local FX = require(script.Parent.FighterScene)

local CountIn = {}

local FIRST, BEAT = 0.3, 0.33
local FLIGHT = 0.13
-- (The fourth is the ultimate's big word.)
local COUNT = { "ONE", "TWO", "THREE" }
-- Her hands in her ultimate pose, in her widths across and heights up.
local HANDS = { Vector2.new(0.42, 0.56), Vector2.new(0.18, 0.53) }
-- Where the last four start from, round her hands, and how far along they've run together.
local SPREAD =
	{ Vector2.new(0.02, -0.13), Vector2.new(0.05, -0.045), Vector2.new(0.05, 0.045), Vector2.new(0.02, 0.13) }
local JOIN, JOINED = 0.13, 0.55

function CountIn.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "CountIn", 2.7)
	local g = FX.holder(scene.groundLayer, "CountInGlow", 2.7)
	scene.holdPose(FIRST + 3 * BEAT + 0.6)

	local volleys: { { FX.Hit } } = { {}, {}, {}, {} }
	local final = 1
	for _, hit in scene.hits do
		local volley = math.clamp(hit.pass or 1, 1, #volleys)
		table.insert(volleys[volley], hit)
		final = math.max(final, volley)
	end

	for beat = 1, final do
		local t = FIRST + BEAT * (beat - 1)
		local hits = volleys[beat]
		-- Her wings light up wider on each beat, and she counts.
		FX.pop(g, "Beat", p.star, scene.hero.center, t - 0.05, { from = 0.5, to = 0.8 + 0.35 * beat, time = 0.32 })
		FX.after(h, t - 0.06, function()
			local word = COUNT[beat]
			if word == nil then
				return
			end
			Effects.impactWord(
				h,
				word,
				scene.color,
				UDim2.fromScale(0.16 + 0.15 * beat, scene.hero.center.Y.Scale - 0.24),
				true
			)
		end)
		for _, hand in HANDS do
			FX.pop(
				h,
				"Muzzle",
				p.spark,
				scene.onHero(hand),
				t - 0.02,
				{ from = 0.4, to = 0.8 + 0.1 * beat, time = 0.18 }
			)
		end
		if beat < #volleys then
			for i, hit in hits do
				local to = hit.spot.center
				FX.throw(
					h,
					"Bolt",
					p.bolt,
					scene.onHero(HANDS[(i - 1) % 2 + 1]),
					to,
					FLIGHT,
					t + 0.025 * (i - 1),
					function()
						hit.land()
						FX.pop(h, "Pop", p.pop, to, 0, { from = 0.4, to = 0.9, time = 0.26, zIndex = 5 })
						if beat == final and i == #hits then
							scene.impact(to)
						end
					end
				)
			end
			continue
		end
		local first = hits[1]
		if first == nil then
			continue
		end
		local hands = scene.onHero(HANDS[1])
		local to = first.spot.center
		local join = FX.lerp(hands, to, JOINED)
		for _, from in SPREAD do
			FX.throw(h, "Four", p.bolt, hands + UDim2.fromScale(from.X, from.Y), join, JOIN, t, function() end)
		end
		FX.throw(h, "Cluster", p.cluster or p.bolt, join, to, FLIGHT * 0.7, t + JOIN, function()
			scene.impact(to)
			FX.pop(h, "Burst", p.burst, to, 0, { from = 0.3, to = 1.75, time = 0.55, zIndex = 6 })
			FX.pop(h, "Bits", p.bits, to, 0.06, { from = 0.6, to = 2.4, time = 0.55, zIndex = 7 })
			for i, hit in hits do
				if hit.target == first.target then
					FX.after(h, 0.045 * (i - 1), hit.land)
				else
					-- It fell before all four were in: the rest go on to the next.
					FX.throw(h, "Stray", p.bolt, to, hit.spot.center, 0.1, 0.03 * i, function()
						hit.land()
						FX.pop(h, "Pop", p.pop, hit.spot.center, 0, { to = 0.9, time = 0.26, zIndex = 5 })
					end)
				end
			end
		end)
	end
end

return CountIn
