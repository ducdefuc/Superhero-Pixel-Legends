--!strict
-- Abom's Temper Tantrum: he lies down and pounds the ground with both fists. Left, right, left, right ("Tantrum"),
-- every blow with its own crater and its own green wave through the line. When somebody hits him, he starts over
-- ("TantrumMore").

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)

-- (`stays`: he's still at it when the scene ends.)
local TemperTantrum = { noHits = true, onScreen = true, impactLater = true, stays = true }

-- UltimateCatalog's FINALES has it too: from the cue to his fist.
local POUND = 0.1
-- He's up again by then even if the battle never says so (HeroDefinitions' tantrum: 10 blows of 0.5 s).
local LONGEST = 8
local FEET = Vector2.new(0.5, 1)
local GREEN = Color3.fromRGB(186, 255, 74)

type Fit = { holder: Frame, flyer: FX.Flyer, poses: { FX.Pose }, home: () -> UDim2, show: () -> () }

local fits: SceneKeeper.Keeper<Fit> = SceneKeeper.new()

function TemperTantrum.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	TemperTantrum.clear(layer, source)
	scene.heal()
	local home = scene.home()
	local h = FX.holder(layer, "TemperTantrum", LONGEST + 0.5)
	local flyer = FX.flyer(h, scene.poses.attack, home)
	scene.setHidden(true, flyer)
	local fit: Fit = {
		holder = h,
		flyer = flyer,
		poses = { scene.poses.ultimate, scene.poses.attack },
		home = scene.home,
		show = function()
			scene.setHidden(false)
		end,
	}
	fits.keep(layer, source, fit)
	FX.after(h, if scene.waveOver then 0.9 else LONGEST, function()
		if fits.get(layer, source) == fit then
			TemperTantrum.release(layer, source)
		end
	end)
	-- It starts with a shout, and down he goes.
	FX.pop(h, "Shout", p.star, scene.onHero(Vector2.new(0.25, 0.85)), 0, { from = 0.2, to = 0.9, time = 0.35 })
	FX.hop(flyer, home, 0.28, 0.09)
	FX.after(h, 0.28, function()
		FX.showPose(flyer, scene.poses.ultimate)
	end)
	local g = FX.holder(scene.groundLayer, "TemperTantrumFloor", 1.4)
	FX.pop(g, "Down", p.ring, home, 0.28, { from = 0.3, to = 1.15, time = 0.45 })
	FX.pop(g, "Crack", p.crack, home, 0.28, { from = 0.3, to = 0.9, time = 0.9 })
end

local function pound(layer: Frame, ground: Frame, context: FX.Later, fit: Fit?)
	local p = context.pieces
	local blow = context.count or 1
	local loud = math.min(blow, 10) / 10
	local h = FX.holder(layer, "Pound", 1.3)
	local g = FX.holder(ground, "PoundFloor", 1.6)
	local home = context.home()
	local side = if blow % 2 == 1 then 1 else -1
	if fit then
		local flyer = fit.flyer
		FX.showPose(flyer, fit.poses[2])
		FX.hop(flyer, home, POUND, 0.03 + 0.03 * loud)
		FX.after(h, POUND, function()
			if flyer.frame.Parent then
				FX.showPose(flyer, fit.poses[1])
				flyer.picture.Rotation = 5 * side
				FX.tween(flyer.picture, 0.2, { Rotation = 0 }, Enum.EasingStyle.Back)
			end
		end)
	else
		context.strike()
	end
	-- His fist: one side, then the other.
	local fist = home + UDim2.fromScale(0.028 + 0.034 * side, 0.012 - 0.01 * side)
	FX.pop(g, "Crater", p.crater, fist, POUND, { from = 0.3, to = 0.55 + 0.25 * loud, time = 1.2 })
	FX.pop(h, "Up", p.spout, fist, POUND, {
		from = 0.3,
		to = 0.45 + 0.35 * loud,
		time = 0.34,
		zIndex = if side > 0 then 6 else 2,
		anchor = FEET,
	})
	local line = context.line()
	if #line == 0 then
		return
	end
	local left, right, floor = FX.span(line, context.hero)
	-- The wave runs out from him and through all of them.
	local wave = if blow % 2 == 1 then p.surge else p.wide
	local start, stop = home + UDim2.fromScale(0.05, 0.01), UDim2.fromScale(right + 0.1, floor + 0.02)
	if wave then
		FX.after(h, POUND * 0.6, function()
			local art = FX.image("Wave", wave, 5, h)
			art.AnchorPoint = FEET
			art.Position = start
			FX.grow(art, 0.3, 0.7 + 0.55 * loud, 0.2)
			FX.tween(art, 0.3, { Position = stop }, Enum.EasingStyle.Linear)
			FX.fade(art, 0.12, 0.2)
		end)
	end
	FX.pop(g, "Ring", p.ring, UDim2.fromScale((left + right) / 2, floor), POUND + 0.05, {
		from = 0.4,
		to = 0.9 + 0.5 * loud,
		time = 0.35,
	})
	for i, spot in line do
		FX.pop(h, "Spout", if i % 2 == blow % 2 then p.spout else p.eruption, spot.feet, POUND + 0.015 * i, {
			from = 0.3,
			to = 0.5 + 0.35 * loud,
			time = 0.36,
			zIndex = 7,
			anchor = FEET,
		})
		FX.after(h, POUND, function()
			FX.carry(h, spot, 0.3, function(s)
				local up = math.sin(s * math.pi)
				return UDim2.fromScale(0, -(0.03 + 0.05 * loud) * up), 12 * side * up
			end)
		end)
	end
	if blow == 1 then
		FX.after(h, POUND, function()
			context.impact(FX.middle(line))
		end)
	end
end

function TemperTantrum.update(layer: Frame, ground: Frame, context: FX.Later)
	local fit = fits.get(layer, context.source)
	if context.stage == "Tantrum" then
		pound(layer, ground, context, fit)
	elseif context.stage == "TantrumMore" then
		local h = FX.holder(layer, "Again", 0.9)
		local head = FX.on(context.hero, Vector2.new(0.1 + 0.12 * ((context.count or 1) % 3 - 1), 1.12))
		FX.pop(h, "Angry", context.pieces.star, head, 0, { from = 0.2, to = 0.6, time = 0.3, zIndex = 8 })
		FX.say(h, "AGAIN!", head - UDim2.fromScale(0, 0.03), 0.08, GREEN, 0.02, 0.6)
	else
		TemperTantrum.release(layer, context.source)
	end
end

-- He's done, or the wave is: he gets up.
function TemperTantrum.release(layer: Frame, source: number?)
	for _, fit in fits.take(layer, source) do
		fit.holder:Destroy()
		fit.show()
	end
end

TemperTantrum.clear = TemperTantrum.release

return TemperTantrum
