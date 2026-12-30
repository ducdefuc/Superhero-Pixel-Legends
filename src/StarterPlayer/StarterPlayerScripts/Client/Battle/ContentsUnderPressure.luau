--!strict
-- Cobalt Meltdown's Contents Under Pressure: he holds it in. The blue ring closes on him, and every hit he takes
-- makes him rounder and the fire round him bigger ("Pressure"). Then all of it goes off ("Blast").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local Art = require(script.Parent.FighterEffects)

local ContentsUnderPressure = { noHits = true, onScreen = true, impactLater = true }

-- He's as full as he gets after this many hits (HeroDefinitions' swell: 2.1x in steps of 0.35x).
local FULL = 6
-- UltimateCatalog's FINALES has it too.
local OFF = 0.14
-- It's gone by then even if the battle never says so (it goes on in the next wave).
local LONGEST = 20
local FEET = Vector2.new(0.5, 1)
local FIRE, LID = "PressureFire", "PressureLid"

type Can = { spot: FX.Spot, count: number }

local cans: SceneKeeper.Keeper<Can> = SceneKeeper.new()

-- How round he is with so many hits in him.
local function swell(can: Can, p: { [string]: FX.Piece })
	local full = math.min(can.count, FULL) / FULL
	FX.reshape(can.spot, 0.18, { wide = 1.08 + 0.34 * full, tall = 1.03 + 0.14 * full }, Enum.EasingStyle.Back)
	local fire = FX.pin(can.spot, FIRE, p.flames, 0.75 + 0.75 * full, Vector2.new(0, -0.04), 0)
	if fire then
		fire.AnchorPoint = FEET
		fire.ImageTransparency = 0.1
		FX.sway(fire, 0.16 - 0.07 * full, { ImageTransparency = 0.45 })
	end
	local lid = FX.pin(can.spot, LID, p.halo, 0.85 + 0.35 * full, Vector2.new(0, 0.05), 5)
	if lid then
		FX.sway(lid, 0.2 - 0.1 * full, { ImageTransparency = 0.55 })
	end
end

local function empty(can: Can)
	FX.unpin(can.spot, FIRE, 0.15)
	FX.unpin(can.spot, LID, 0.15)
	FX.reshape(can.spot, 0.12, {})
end

function ContentsUnderPressure.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	ContentsUnderPressure.release(layer, source)
	scene.holdPose(0.7)
	local h = FX.holder(layer, "ContentsUnderPressure", 1.6)
	local g = FX.holder(scene.groundLayer, "ContentsUnderPressureRing", 1.6)
	local home = scene.home()
	-- The ring closes, and he keeps it.
	for i = 0, 2 do
		FX.pop(g, "Ring", if i == 1 then p.ring else p.crown, home, 0.13 * i, {
			from = 1.9 - 0.3 * i,
			to = 0.55,
			time = 0.34,
		})
	end
	for i = 1, 6 do
		local turn = math.rad(60 * i)
		local from = scene.hero.center + UDim2.fromScale(math.cos(turn) * 0.11, math.sin(turn) * 0.19)
		FX.throw(h, "In", p.flame, from, scene.hero.center, 0.2, 0.05 * i, function() end)
	end
	FX.pop(h, "Shut", p.star, scene.hero.center, 0.42, { from = 1.3, to = 0.3, time = 0.3, zIndex = 7 })
	FX.after(h, 0.44, function()
		scene.heal()
		if not scene.waveOver and FX.standing(scene.hero) then
			local can: Can = { spot = scene.hero, count = 0 }
			cans.keep(layer, source, can)
			swell(can, p)
			SceneClock.delay(LONGEST, function()
				if cans.get(layer, source) == can then
					ContentsUnderPressure.release(layer, source)
				end
			end)
		end
	end)
end

function ContentsUnderPressure.update(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	if context.stage == "Pressure" then
		local can = cans.get(layer, context.source)
		if can == nil then
			can = { spot = context.hero, count = 0 }
			cans.keep(layer, context.source, can :: Can)
		end
		local mine = can :: Can
		mine.count = context.count or mine.count + 1
		swell(mine, p)
		local h = FX.riding(layer, context.hero, "Pressure", 0.6)
		FX.pop(h, "Ring", p.halo, context.hero.center, 0, { from = 1.9, to = 0.8, time = 0.3, zIndex = 6 })
		FX.pop(h, "Star", p.star, FX.on(context.hero, Vector2.new(0.3, 0.6)), 0, {
			from = 0.3,
			to = 0.5 + 0.05 * mine.count,
			time = 0.25,
			zIndex = 7,
		})
		return
	end

	-- Bang.
	local count = 0
	for _, can in cans.take(layer, context.source) do
		count = math.max(count, can.count)
		empty(can)
	end
	local full = math.min(count, FULL) / FULL
	local h = FX.holder(layer, "PressureOff", 2)
	local g = FX.holder(ground, "PressureOffFloor", 2)
	local home = context.home()
	if context.alive then
		context.strike()
		FX.pop(g, "Crown", p.crown, home, 0, { from = 0.4, to = 1.7 + 0.6 * full, time = 0.7 })
		FX.pop(h, "Geyser", p.geyser, home + UDim2.fromScale(0, 0.02), 0.03, {
			from = 0.3,
			to = 1.15 + 0.35 * full,
			time = 0.75,
			zIndex = 2,
			anchor = FEET,
		})
	end
	if #context.spots == 0 then
		return
	end
	Art.wash(g, Color3.fromRGB(4, 24, 48), 0.5, OFF + 0.4)
	local left, right, floor = FX.span(context.spots, context.hero)
	local middle = UDim2.fromScale((left + right) / 2, floor + 0.02)
	FX.after(h, OFF, function()
		context.impact(middle - UDim2.fromScale(0, 0.15))
	end)
	-- It runs through the ground to them.
	for i = 1, 3 do
		local at = FX.lerp(home, UDim2.fromScale(left, floor), i / 4)
		FX.pop(h, "Ridge", if i % 2 == 0 then p.fan else p.spout, at, OFF * i / 4, {
			from = 0.3,
			to = 0.55 + 0.1 * i,
			time = 0.45,
			zIndex = 5,
			anchor = FEET,
		})
	end
	FX.pop(h, "Biggest", p.geyser, middle, OFF, {
		from = 0.25,
		to = 1.45 + 0.55 * full,
		time = 0.95,
		zIndex = 5,
		anchor = FEET,
	})
	FX.pop(g, "Floor", p.ridge, middle, OFF, { from = 0.4, to = 1.8, time = 1.1 })
	local kinds = { p.spire, p.spout, p.fan }
	for i, spot in context.spots do
		FX.pop(h, "Up", kinds[(i - 1) % #kinds + 1], spot.feet + UDim2.fromScale(0, 0.012), OFF + 0.02 * i, {
			from = 0.3,
			to = 1 + 0.35 * full,
			time = 0.7,
			zIndex = 7,
			anchor = FEET,
		})
		FX.pop(h, "Star", p.star, spot.center, OFF, { from = 0.4, to = 1.2, time = 0.3, zIndex = 8 })
		FX.after(h, OFF, function()
			FX.carry(h, spot, 0.55, function(s)
				return UDim2.fromScale(0, -0.12 * math.sin(s * math.pi)), 20 * math.sin(s * math.pi)
			end)
		end)
	end
	for i = -3, 3 do
		if i ~= 0 then
			local to = middle + UDim2.fromScale(0.08 * i, 0.01)
			local height = 0.24 + 0.04 * math.abs(i)
			FX.arc(h, "Rock", p.rock, middle - UDim2.fromScale(0, 0.1), to, height, 0.75, OFF, 260 * i / 3)
		end
	end
end

-- He fell, or the fight is over: it goes flat.
function ContentsUnderPressure.release(layer: Frame, source: number?)
	for _, can in cans.take(layer, source) do
		empty(can)
	end
end

ContentsUnderPressure.clear = ContentsUnderPressure.release

return ContentsUnderPressure
