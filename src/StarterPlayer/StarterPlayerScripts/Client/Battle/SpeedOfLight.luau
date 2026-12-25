--!strict
-- Quantum Light's Speed of Light: she turns into light and crosses the enemies there and back before
-- they can blink, then lets go of the light: a spark for every hero, who heals and speeds up.

local FX = require(script.Parent.FighterScene)

local SpeedOfLight = {}

local LEAVE = 0.3
local CROSS = 0.22
local TURN = 0.62
local GIFT = 1.06

function SpeedOfLight.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "SpeedOfLight", 2.7)
	scene.holdPose(1.7)
	local heart = scene.hero.center
	local line = FX.middle(scene.targets)
	local last = scene.targets[#scene.targets].center
	local out = UDim2.fromScale(math.min(last.X.Scale + 0.16, 1.1), line.Y.Scale + 0.03)

	-- She fills with light and is gone.
	for i = 1, 3 do
		FX.pop(h, "Gather", p.glint, scene.onHero(Vector2.new(0.28 * (i - 2), 0.35 + 0.2 * i)), 0.05 * i, { to = 1.3 })
	end
	FX.pop(h, "Star", p.star, heart, LEAVE - 0.14, { from = 0.1, to = 0.85, time = 0.4, zIndex = 5 })
	FX.after(h, LEAVE - 0.05, function()
		scene.fade(1, 0.06)
	end)

	-- Out through the line, low, and back through it, high.
	FX.throw(h, "Streak", p.streak, heart, out, CROSS, LEAVE, function() end)
	FX.after(h, LEAVE + CROSS * 0.6, function()
		local trail = FX.stretch(h, "Trail", p.beam, heart, out, 0.5, 3)
		FX.fade(trail, 0.3, 0.05)
	end)
	local span = math.max(out.X.Scale - heart.X.Scale, 0.01)
	for i, hit in scene.hits do
		local t = LEAVE + CROSS * math.clamp((hit.spot.center.X.Scale - heart.X.Scale) / span, 0, 1)
		FX.after(h, t, hit.land)
		FX.pop(h, "Burst", p.burst, hit.spot.center, t, { to = 0.95, time = 0.36, zIndex = 5 })
		-- The flash that Blinds it, as she comes back.
		FX.pop(
			h,
			"Dazzle",
			p.cross,
			hit.spot.center - UDim2.fromScale(0, hit.spot.height * 0.28),
			TURN + 0.05 + 0.02 * i,
			{ from = 0.3, to = 0.8, time = 0.42, zIndex = 6 }
		)
	end
	local high = out - UDim2.fromScale(0, 0.22)
	FX.throw(h, "Streak", p.streak, high, heart, CROSS, TURN, function()
		scene.fade(0, 0.05)
		FX.pop(h, "Return", p.flash, heart, 0, { from = 0.4, to = 0.9, time = 0.26, zIndex = 5, rotation = 180 })
	end)
	FX.after(h, TURN + 0.06, function()
		local trail = FX.stretch(h, "Trail", p.beam, high, heart, 0.4, 3)
		FX.fade(trail, 0.28, 0.04)
		scene.impact(line)
	end)

	FX.pop(h, "Ring", p.star, heart, GIFT - 0.1, { from = 0.2, to = 1.15, time = 0.5, zIndex = 2 })
	for i, hero in FX.living(scene) do
		FX.throw(h, "Gift", p.dart, heart, hero.center, 0.2, GIFT + 0.03 * i, function()
			FX.pop(h, "Shine", p.burst, hero.center, 0, { from = 0.2, to = 0.75, time = 0.4 })
			for j = 0, 2 do
				local at = FX.on(hero, Vector2.new(0.3 * (j - 1), 0.25 + 0.3 * j))
				FX.pop(h, "Mote", p.glint, at, 0.12 + 0.08 * j, { to = 1.1, time = 0.4 })
			end
		end)
	end
	FX.after(h, GIFT + 0.24, function()
		scene.heal()
	end)
end

return SpeedOfLight
