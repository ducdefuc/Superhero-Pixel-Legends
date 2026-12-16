--!strict
-- Null Specter's Null Vendetta (AT1, ascended Invisible Warrior; docs/ASCENSION.md): in his throw
-- (the ultimate pose) he hurls both knives, a red-trailed pair, through the whole line to past the
-- back enemy; they turn and fly back through it to his hands. Each enemy takes a hit each way, a red
-- X cut flashing on it as the knives pass (the first pass's hit and the second's), and a burst marks
-- the turn at the back. His Taunt shows after it (its status icon); each knife he throws back while
-- he Taunts is his attack's slash. Pieces: knives, x, crescent, burst, spin.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene

local THROW = 0.12
local OUT_TIME = 0.4
local TURN = 0.1
local BACK_TIME = 0.4
-- The knives fly this far past the back enemy (canvas widths).
local PAST = 0.06

local NullVendetta = {}

function NullVendetta.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "NullVendetta", 2.5)
	if #scene.targets == 0 then
		return
	end
	scene.holdPose(THROW + OUT_TIME + TURN + BACK_TIME + 0.1)

	local start = scene.heroFront
	local farX = start.X.Scale
	local level = 0
	for _, spot in scene.targets do
		farX = math.max(farX, spot.center.X.Scale)
		level += spot.center.Y.Scale
	end
	level /= #scene.targets
	farX += PAST
	local from = UDim2.fromScale(start.X.Scale, level)
	local far = UDim2.fromScale(farX, level)
	local span = math.max(farX - start.X.Scale, 0.01)
	local turn = THROW + OUT_TIME

	-- The knives: out to past the back enemy, then turned round and back to his hands.
	local knives = pieces.knives
	if knives then
		FighterScene.after(holder, THROW, function()
			local pair = FighterScene.image("Knives", knives, 5, holder)
			pair.Position = from
			FighterScene.tween(pair, OUT_TIME, { Position = far }, Enum.EasingStyle.Linear)
			SceneClock.delay(OUT_TIME + TURN, function()
				pair.Rotation = 180
				FighterScene.tween(pair, BACK_TIME, { Position = from }, Enum.EasingStyle.Linear)
				FighterScene.fade(pair, 0.1, BACK_TIME - 0.05)
			end)
			SceneClock.delay(OUT_TIME + TURN + BACK_TIME + 0.1, pair.Destroy, pair)
		end)
	end
	FighterScene.pop(holder, "Burst", pieces.burst, far, turn, { from = 0.3, to = 0.8, time = 0.35, zIndex = 4 })

	-- Each enemy as the knives pass it, out and back: a red X, and that pass's hit.
	local first = true
	for index, spot in scene.targets do
		local share = math.clamp((spot.center.X.Scale - start.X.Scale) / span, 0, 1)
		local times = { THROW + OUT_TIME * share, turn + TURN + BACK_TIME * (1 - share) }
		local hits = FighterScene.hitsOn(scene, index)
		for pass, at in times do
			FighterScene.pop(
				holder,
				"Cut",
				if pass == 1 then pieces.x else pieces.crescent,
				spot.center,
				at,
				{ from = 0.4, to = 1, time = 0.35, zIndex = 6, rotation = if pass == 1 then 0 else 180 }
			)
			local hit = hits[pass]
			local isFirst = first and pass == 1
			FighterScene.after(holder, at, function()
				if hit then
					hit.land()
				end
				if isFirst then
					scene.impact(spot.center)
				end
			end)
		end
		first = false
		-- A hit past the two (none so far) lands with the return.
		for extra = 3, #hits do
			FighterScene.after(holder, times[2], hits[extra].land)
		end
	end
end

return NullVendetta
