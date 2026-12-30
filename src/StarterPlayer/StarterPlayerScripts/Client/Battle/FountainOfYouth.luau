--!strict
-- Evergreen Caesar's Fountain of Youth: the drill fortress rises between the lines and goes down into the ground.
-- For a moment nothing happens. Then green geysers along the whole line, the tallest up to the sky, and it comes
-- down on the heroes as soft green light.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)

local FountainOfYouth = {}

local BUILD, STAND, DIVE = 0.2, 0.2, 0.16
local QUIET = 0.26
local FEET = Vector2.new(0.5, 1)

function FountainOfYouth.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "FountainOfYouth", 3)
	local g = FX.holder(scene.groundLayer, "FountainOfYouthFloor", 3)
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local front = scene.hero.feet.X.Scale
	for _, spot in FX.living(scene) do
		front = math.max(front, spot.feet.X.Scale)
	end
	local site = UDim2.fromScale(math.clamp((front + left) / 2, 0.34, 0.62), floor + 0.02)
	local dive = 0.08 + BUILD + STAND
	local up = dive + DIVE + QUIET
	scene.holdPose(up + 0.8)

	-- The fortress.
	FX.rise(h, "Fortress", p.fortress, site, 0.08, { rise = BUILD, hold = STAND, sink = DIVE }, 5, 1.05)
	FX.pop(h, "Lights", p.twinkle, site - UDim2.fromScale(0, 0.2), 0.08 + BUILD, { from = 0.3, to = 1.4, time = 0.3 })
	if p.bit then
		-- Its tip jumps out and goes in first.
		FX.after(h, dive - 0.12, function()
			local art = FX.image("Bit", p.bit, 6, h)
			art.Position = site - UDim2.fromScale(0, 0.24)
			art.Rotation = 90
			FX.tween(art, 0.1, { Position = site - UDim2.fromScale(0, 0.36), Rotation = 135 })
			FX.tweenLater(0.12, art, 0.1, {
				Position = site,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.fade(art, 0.06, 0.2)
		end)
	end
	FX.pop(h, "In", p.burst, site - UDim2.fromScale(0, 0.03), dive + DIVE - 0.06, {
		from = 0.3,
		to = 0.95,
		time = 0.35,
		zIndex = 7,
	})
	FX.pop(g, "Pit", p.pit, site, dive + 0.06, { from = 0.5, to = 0.8, time = 1.2, anchor = FEET })
	-- It's found something down there.
	for i = 1, 3 do
		local at = FX.lerp(site, UDim2.fromScale(left, floor + 0.01), i / 3)
		FX.pop(g, "Under", p.drops, at, dive + DIVE + QUIET * i / 4, { from = 0.2, to = 0.7, time = 0.3 })
	end

	local middle = UDim2.fromScale((left + right) / 2, floor + 0.02)
	FX.after(h, up, function()
		scene.impact(middle - UDim2.fromScale(0, 0.18))
	end)
	Art.wash(g, Color3.fromRGB(4, 36, 14), 0.42, up + 0.5)
	FX.pop(g, "Row", p.row, middle, up, { from = 0.5, to = 1.7, time = 0.9, anchor = FEET })
	FX.pop(h, "Eruption", p.eruption, middle, up, { from = 0.3, to = 1.25, time = 0.8, zIndex = 6, anchor = FEET })
	if p.geyser then
		-- The tallest one: out of the top of the picture.
		local spring = p.geyser
		FX.after(h, up, function()
			local art = FX.image("Tallest", spring, 5, h)
			art.AnchorPoint = FEET
			art.Position = middle
			art.Size = UDim2.fromScale(spring.size.X.Scale * 1.5, 0.05)
			FX.tween(art, 0.14, { Size = UDim2.fromScale(spring.size.X.Scale * 1.5, 1.05) })
			FX.tweenLater(0.5, art, 0.25, {
				Size = UDim2.fromScale(spring.size.X.Scale * 0.6, 0.9),
				ImageTransparency = 1,
			})
		end)
	end
	for i, hit in scene.hits do
		local spot = hit.spot
		local t = up + 0.03 * (i - 1)
		FX.after(h, t, function()
			hit.land()
			FX.carry(h, spot, 0.6, function(s)
				return UDim2.fromScale(0, -0.16 * math.sin(s * math.pi)), 24 * math.sin(s * math.pi * 2)
			end)
		end)
		FX.rise(h, "Geyser", p.geyser, spot.feet + UDim2.fromScale(0, 0.015), t - 0.02, {
			rise = 0.1,
			hold = 0.32,
			sink = 0.22,
		}, 7, 0.95 + 0.12 * (i % 3))
		FX.pop(h, "Star", p.burst, spot.center, t, { from = 0.3, to = 0.95, time = 0.35, zIndex = 8 })
	end

	-- What went up comes down, over here.
	local rain = up + 0.34
	for i, spot in FX.living(scene) do
		for k = 1, 3 do
			local at = spot.center + UDim2.fromScale(0.018 * (k - 2), 0)
			FX.throw(
				h,
				"Rain",
				p.drops,
				at - UDim2.fromScale(0, 0.55 + 0.05 * k),
				at,
				0.24,
				rain + 0.05 * k + 0.02 * i,
				function() end,
				40
			)
		end
		local on = FX.riding(scene.effectLayer, spot, "FountainRain", 3)
		FX.pop(on, "Light", p.twinkle, spot.center, rain + 0.32, { from = 0.4, to = 1.7, time = 0.6, zIndex = 7 })
		FX.pop(g, "Pool", p.pit, spot.feet, rain + 0.3, { from = 0.2, to = 0.38, time = 0.6, anchor = FEET })
	end
	FX.after(h, rain + 0.32, scene.heal)
end

return FountainOfYouth
