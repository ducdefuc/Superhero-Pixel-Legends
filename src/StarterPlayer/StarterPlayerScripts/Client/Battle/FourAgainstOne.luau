--!strict
-- Fourfold Emperor's Four Against One: the arm sweeps them off their feet, the fire spiral walks through them, and
-- the blue dome slams down over the line. Then the fist with all four powers round it goes in, and bounces back off
-- the inside.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local BattleLayout = require(script.Parent.BattleLayout)
local SkinLooks = require(script.Parent.SkinLooks)

local FourAgainstOne = {}

-- When each of the four starts, and how long it's on its way.
local ARM, SWEEP = 0.2, 0.22
local FIRE, WALK = 0.56, 0.34
local DOME, SHUT = 0.98, 0.12
local ROCK, IN = 1.24, 0.12
local BOUNCE = 0.24
local FEET = Vector2.new(0.5, 1)

function FourAgainstOne.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "FourAgainstOne", 3)
	local g = FX.holder(scene.groundLayer, "FourAgainstOneFloor", 3)
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local x = (left + right) / 2
	local low, high = left - 0.12, right + 0.12
	local rounds = FX.rounds(scene)
	-- (Whoever falls early misses the rest: what has nobody to hit doesn't play.)
	local count = math.min(#rounds, 4)
	scene.holdPose(math.min(ROCK + IN + BOUNCE + 0.5, if count < 3 then DOME + 0.2 else 9))
	FX.pop(h, "Four", p.four, scene.hero.center, 0, { from = 0.3, to = 1.15, time = 0.45, zIndex = 5 })
	FX.pop(h, "Four", p.four, scene.hero.center, 0.12, { from = 0.5, to = 0.8, time = 0.35, zIndex = 5, rotation = 90 })

	local function finish(at: UDim2, t: number)
		FX.after(h, t, function()
			scene.impact(at)
		end)
	end

	-- One: the arm, low along the ground.
	local arm = p.arm
	if arm then
		FX.after(h, ARM, function()
			local art = FX.image("Arm", arm, 8, h)
			local y = floor - 0.05
			art.Position = UDim2.fromScale(low - 0.08, y)
			FX.tween(art, SWEEP, { Position = UDim2.fromScale(high - 0.06, y) }, Enum.EasingStyle.Linear)
			FX.fade(art, 0.1, SWEEP)
			if p.sleeve then
				FX.beam(
					h,
					"Sleeve",
					p.sleeve,
					scene.onHero(Vector2.new(0.35, 0.5)),
					UDim2.fromScale(high - 0.16, y),
					1.1,
					7,
					SWEEP,
					nil
				)
			end
		end)
		FX.after(h, ARM + SWEEP + 0.06, function()
			local sleeve = h:FindFirstChild("Sleeve")
			if sleeve then
				FX.tween(sleeve, 0.1, { ImageTransparency = 1 })
			end
		end)
	end
	for i, hit in rounds[1] do
		local spot = hit.spot
		local t = ARM + SWEEP * math.clamp((spot.feet.X.Scale - low) / (high - low), 0, 1)
		FX.after(h, t, function()
			hit.land()
			FX.carry(h, spot, 0.3, function(s)
				return UDim2.fromScale(0, -0.06 * math.sin(s * math.pi)), 40 * math.sin(s * math.pi)
			end)
		end)
		FX.pop(h, "Hit", p.star, spot.feet - UDim2.fromScale(0, 0.04), t, {
			from = 0.3,
			to = 0.9,
			time = 0.28,
			zIndex = 9,
			rotation = 40 * i,
		})
	end
	if count == 1 then
		finish(FX.middle(scene.targets), ARM + SWEEP)
		return
	end

	-- Two: the fire.
	local spiral = p.spiral
	if spiral then
		FX.after(h, FIRE, function()
			local art = FX.image("Spiral", spiral, 7, h)
			art.AnchorPoint = FEET
			art.Position = UDim2.fromScale(low, floor + 0.02)
			art.Size = UDim2.fromScale(spiral.size.X.Scale, 0)
			FX.tween(art, 0.08, { Size = UDim2.fromScale(spiral.size.X.Scale * 1.05, spiral.size.Y.Scale * 1.1) })
			FX.tween(art, WALK, { Position = UDim2.fromScale(high, floor + 0.02) }, Enum.EasingStyle.Linear)
			FX.travel(h, WALK, function(s)
				-- It turns: its left side in front, then its right one.
				if math.floor(s * 8) % 2 == 1 then
					FX.swap(art, spiral)
				else
					art.ImageRectOffset, art.ImageRectSize = Vector2.zero, Vector2.zero
				end
			end)
			FX.fade(art, 0.12, WALK)
		end)
	end
	for _, hit in rounds[2] do
		local spot = hit.spot
		local t = FIRE + WALK * math.clamp((spot.feet.X.Scale - low) / (high - low), 0, 1)
		FX.after(h, t, function()
			hit.land()
			FX.carry(h, spot, 0.3, function(s)
				return UDim2.fromScale(0, -0.09 * math.sin(s * math.pi)), 360 * s
			end)
		end)
		FX.pop(h, "Burn", p.meteor, spot.center, t, {
			from = 0.2,
			to = 0.6,
			time = 0.3,
			zIndex = 8,
			rotation = -90,
		})
	end
	if count == 2 then
		finish(FX.middle(scene.targets), FIRE + WALK)
		return
	end

	-- Three: nobody gets out.
	local wide = math.max(right - left + 0.18, 0.34)
	local tall = math.min(wide * BattleLayout.ASPECT * 0.62, 0.56)
	local foot = UDim2.fromScale(x, floor + 0.035)
	local shell: ImageLabel? = nil
	if p.dome then
		local dome = p.dome
		FX.after(h, DOME, function()
			local art = FX.image("Dome", dome, 6, h)
			art.AnchorPoint = FEET
			art.Size = UDim2.fromScale(wide, tall)
			art.Position = foot - UDim2.fromScale(0, 0.7)
			art.ImageTransparency = 0.2
			FX.tween(art, SHUT, { Position = foot }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			shell = art
		end)
	end
	FX.pop(g, "Slam", p.ring, foot, DOME + SHUT, { from = 0.4, to = 1.5, time = 0.5, anchor = Vector2.new(0.5, 0.8) })
	Art.wash(g, SkinLooks.wash(scene, Color3.fromRGB(14, 8, 34)), 0.5, ROCK + IN + BOUNCE + 0.35)

	-- Four: rock, with the other three round it. In, against the far wall, and back.
	local middle = UDim2.fromScale(x, floor - tall * 0.4)
	local far = UDim2.fromScale(x + wide * 0.27, middle.Y.Scale - 0.02)
	local first, second = ROCK + IN, ROCK + IN + BOUNCE
	if p.combo then
		local combo = p.combo
		FX.after(h, ROCK, function()
			local art = FX.image("Combo", combo, 9, h)
			art.Position = scene.onHero(Vector2.new(0.4, 0.6))
			FX.grow(art, 0.4, 0.95, IN)
			FX.tween(art, IN, { Position = middle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.tweenLater(IN, art, 0.08, { Position = far }, Enum.EasingStyle.Linear)
			FX.after(h, IN + 0.08, function()
				if shell and shell.Parent then
					shell.ImageTransparency = 0
					FX.tween(shell, 0.12, { ImageTransparency = 0.2 })
				end
				if count > 3 then
					FX.swap(art, combo)
					FX.tween(art, BOUNCE - 0.08, { Position = middle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end
				FX.fade(art, 0.08, BOUNCE - 0.1)
			end)
		end)
	end
	FX.pop(h, "Wall", p.star, far, ROCK + IN + 0.08, { from = 0.3, to = 1.4, time = 0.26, zIndex = 10 })
	for _, hit in rounds[3] do
		FX.after(h, first, hit.land)
		FX.pop(h, "Hit", p.star, hit.spot.center, first, { from = 0.3, to = 1, time = 0.24, zIndex = 8 })
	end
	local open = if count > 3 then second else first + 0.1
	for _, hit in rounds[4] or {} do
		local spot = hit.spot
		FX.after(h, second, function()
			hit.land()
			FX.carry(h, spot, 0.5, function(s)
				return UDim2.fromScale(0, -0.12 * math.sin(s * math.pi)), 28 * math.sin(s * math.pi)
			end)
		end)
	end
	finish(middle, open)
	FX.after(h, open + 0.05, function()
		if shell then
			shell:Destroy()
		end
	end)
	FX.pop(h, "Boom", p.boom, middle, open, { from = 0.3, to = 1.9, time = 0.8, zIndex = 11 })
	FX.pop(g, "Out", p.ring, foot, open, { from = 0.6, to = 2.4, time = 0.7, anchor = Vector2.new(0.5, 0.8) })
	for i = -3, 3 do
		local share = i / 3
		local from = UDim2.fromScale(x + share * wide / 2, floor - tall * (1 - share * share) * 0.9)
		local to = UDim2.fromScale(from.X.Scale + 0.08 * share, floor + 0.02)
		FX.arc(h, "Bit", p.four, from, to, 0.08, 0.55, open + 0.03, 220 * share)
	end
end

return FourAgainstOne
