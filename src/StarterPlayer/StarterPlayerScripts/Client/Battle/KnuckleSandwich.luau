--!strict
-- Wonder Skroll's Knuckle Sandwich: he stretches one arm along the ground and one through the sky, over all of
-- them. The two rock fists, as big as he is, clap the whole line together, and they're flat.

local FX = require(script.Parent.FighterScene)
local SkinLooks = require(script.Parent.SkinLooks)

local KnuckleSandwich = {}

local OUT, STRETCH = 0.12, 0.34
local HOLD, SLAM = 0.14, 0.11
-- The second fist comes this much later.
local SECOND = 0.13
local FEET = Vector2.new(0.5, 1)
local LINKS = 12

type Reach = { sleeves: { ImageLabel }, fist: ImageLabel }

-- An arm that grows along `path` (0 is his shoulder, 1 where the fist stops).
local function stretch(h: Frame, sleeve: FX.Piece, fist: FX.Piece, path: (number) -> UDim2, back: boolean): Reach
	local art = FX.image("Fist", fist, 8, h)
	art.Position = path(0)
	if back then
		FX.swap(art, fist)
	end
	FX.grow(art, 0.7, 1.55, STRETCH, Enum.EasingStyle.Quad)
	local reach: Reach = { sleeves = {}, fist = art }
	FX.travel(h, STRETCH, function(t)
		if not art.Parent then
			return
		end
		art.Position = path(t)
		while #reach.sleeves < math.floor(t * LINKS) do
			local n = #reach.sleeves
			-- (Each link reaches a little into the next one.)
			local from, to = path(n / LINKS), path(math.min((n + 1.35) / LINKS, 1))
			table.insert(reach.sleeves, FX.stretch(h, "Sleeve", sleeve, from, to, 0.75, 6))
		end
	end)
	return reach
end

function KnuckleSandwich.play(scene: FX.Scene)
	local p = scene.pieces
	local sleeve, fist = p.sleeve, p.fist
	if sleeve == nil or fist == nil then
		FX.landAll(scene)
		return
	end
	local h = FX.holder(scene.effectLayer, "KnuckleSandwich", 3)
	local g = FX.holder(scene.groundLayer, "KnuckleSandwichFloor", 3)
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local x = (left + right) / 2
	local y = FX.middle(scene.targets).Y.Scale + 0.01
	local rounds = FX.rounds(scene)
	local ready = OUT + STRETCH + HOLD
	scene.holdPose(ready + SECOND + 0.9)

	local low = scene.onHero(SkinLooks.point(scene, "low", Vector2.new(0.35, 0.35)))
	local high = scene.onHero(SkinLooks.point(scene, "high", Vector2.new(0.15, 0.85)))
	local front = UDim2.fromScale(math.max(left - 0.11, low.X.Scale + 0.05), y)
	local behind = UDim2.fromScale(math.min(right + 0.11, 0.99), y)
	FX.pop(h, "Off", p.star, scene.hero.center, OUT - 0.06, { from = 0.3, to = 0.8, time = 0.26 })
	local arms: { Reach } = {}
	FX.after(h, OUT, function()
		table.insert(
			arms,
			stretch(h, sleeve, fist, function(t)
				-- Along the ground, and up at the end.
				local at = FX.lerp(low, front, t)
				return UDim2.fromScale(at.X.Scale, at.Y.Scale + 0.05 * math.sin(math.pi * t))
			end, false)
		)
		table.insert(
			arms,
			stretch(h, sleeve, fist, function(t)
				-- Over all of them, and down behind the last one.
				local at = FX.lerp(high, behind, 0.5 - math.cos(math.pi * t) / 2)
				return at - UDim2.fromScale(0, 0.46 * math.sin(math.pi * t))
			end, true)
		)
	end)

	local reach = math.max((right - left) / 2, 0.03)
	for i = 1, 2 do
		local t = ready + SECOND * (i - 1)
		local side = if i == 1 then -1 else 1
		local from = if i == 1 then front else behind
		local to = UDim2.fromScale(x + side * 0.032, y)
		FX.after(h, t, function()
			local arm = arms[i]
			if arm == nil then
				return
			end
			FX.beam(h, "Sleeve", sleeve, from, to, 0.75, 6, SLAM)
			FX.tween(arm.fist, SLAM, { Position = to }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		for _, hit in rounds[i] or {} do
			local spot = hit.spot
			local away = math.clamp((spot.center.X.Scale - from.X.Scale) / (to.X.Scale - from.X.Scale), 0, 1)
			FX.after(h, t + SLAM * away, function()
				hit.land()
				if i == 1 then
					-- They're all pushed into one another, and stay there until the other fist has gone.
					FX.carry(h, spot, 0.62, function(s)
						local pull = math.min(s / 0.15, 1) * math.min((1 - s) / 0.3, 1)
						return UDim2.fromScale((x - spot.feet.X.Scale) * 0.7 * pull, 0), 0
					end)
				end
			end)
			FX.pop(h, "Star", p.star, spot.center, t + SLAM * away, { from = 0.3, to = 0.8, time = 0.25, zIndex = 9 })
		end
	end

	-- Clap.
	local clap = ready + (if #rounds > 1 then SECOND else 0) + SLAM
	local middle = UDim2.fromScale(x, y)
	FX.after(h, clap, function()
		scene.impact(middle)
		for _, spot in scene.targets do
			if not spot.boss and FX.standing(spot) then
				FX.reshape(spot, 0.05, { wide = 0.4, tall = 1.18 })
				FX.after(h, 0.42, function()
					FX.reshape(spot, 0.3, {}, Enum.EasingStyle.Back)
				end)
			end
		end
	end)
	FX.pop(h, "Clap", p.star, middle, clap, { from = 0.4, to = 1.9 + reach * 2, time = 0.42, zIndex = 7 })
	FX.pop(h, "Crash", p.crash, UDim2.fromScale(x, floor + 0.02), clap + 0.02, {
		from = 0.3,
		to = 1.25,
		time = 0.6,
		zIndex = 9,
		anchor = FEET,
	})
	FX.pop(g, "Ring", p.ring, UDim2.fromScale(x, floor), clap, { from = 0.4, to = 1.6, time = 0.8 })
	for i = -2, 2 do
		if i ~= 0 then
			local to = UDim2.fromScale(x + 0.09 * i, floor + 0.02)
			FX.arc(h, "Rock", p.rocks, middle, to, 0.18 + 0.04 * math.abs(i), 0.6, clap, 200 * i / 2)
		end
	end
	-- He takes his hands back.
	FX.after(h, clap + 0.36, function()
		for i, arm in arms do
			local side = if i == 1 then -1 else 1
			FX.tween(arm.fist, 0.14, { Position = middle + UDim2.fromScale(0.09 * side, 0), ImageTransparency = 1 })
		end
		for _, art in h:GetChildren() do
			if art.Name == "Sleeve" then
				FX.tween(art, 0.14, { ImageTransparency = 1 })
			end
		end
	end)
end

return KnuckleSandwich
