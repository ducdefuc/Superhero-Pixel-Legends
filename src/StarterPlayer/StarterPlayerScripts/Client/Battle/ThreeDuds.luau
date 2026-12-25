--!strict
-- Metal Monger's Three Duds: six missiles out of his shoulder racks. Three blow up. Three stick in the
-- ground nose down and stay there, fizzing, until somebody's next ultimate lights them ("DudsLit") and
-- they go off after all ("Blast").

local BattleLayout = require(script.Parent.BattleLayout)
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local ThreeDuds = {}

-- His racks in his ultimate pose, in his widths across and heights up.
local RACKS = { Vector2.new(-0.24, 0.97), Vector2.new(0.24, 1) }
local LAUNCH, NEXT = 0.14, 0.065
local CLIMB, FALL = 0.24, 0.19
-- When the first good one hits, and the first dud; and the time between two.
local GOOD, BAD, GAP = 0.72, 0.8, 0.15
local HOT = Color3.fromRGB(255, 110, 80)
-- They're gone by then even if the battle never says so.
local LONGEST = 240

type Dud = { art: ImageLabel, at: UDim2 }
type Field = { holder: Frame, duds: { Dud } }

-- In the ground, and lit.
local planted: SceneKeeper.Keeper<Field> = SceneKeeper.new()
local lit: SceneKeeper.Keeper<Field> = SceneKeeper.new()

local function boom(h: Frame, g: Frame, p: { [string]: FX.Piece }, at: UDim2, delay: number, size: number)
	local up = at - UDim2.fromScale(0, 0.07 * size)
	FX.pop(h, "Blast", p.blast, up, delay, { from = 0.3, to = 1.2 * size, time = 0.2, zIndex = 6 })
	FX.pop(h, "Boom", p.boom, up, delay + 0.05, { from = 0.4, to = size, time = 0.6, zIndex = 7 })
	FX.pop(g, "Smoke", p.smoke, up - UDim2.fromScale(0, 0.05), delay + 0.3, { from = 0.7, to = 1.5 * size, time = 0.8 })
end

local function plant(field: Field, p: { [string]: FX.Piece }, at: UDim2, lean: number)
	local piece = p.dud
	if piece == nil or field.holder.Parent == nil then
		return
	end
	local art = FX.image("Dud", piece, 2, field.holder)
	-- Nose down: the picture points right, so its length is its height now.
	local tall = piece.size.X.Scale * BattleLayout.ASPECT
	art.Position = at - UDim2.fromScale(0, tall * 0.38)
	art.Rotation = 90 + lean
	FX.grow(art, 1.25, 0.85, 0.14, Enum.EasingStyle.Back)
	local shiver = SceneClock.tweenInfo(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(art, shiver, { Rotation = 90 + lean * 1.35 }):Play()
	table.insert(field.duds, { art = art, at = at })
	FX.pop(field.holder, "Thunk", p.puff, at, 0, { from = 0.3, to = 0.7, time = 0.34 })
end

function ThreeDuds.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "ThreeDuds", 2.9)
	local g = FX.holder(scene.groundLayer, "ThreeDudsSmoke", 2.9)
	scene.holdPose(1.5)
	local source = scene.source or 0
	for _, old in planted.take(scene.effectLayer, source) do
		old.holder:Destroy()
	end
	local field: Field = { holder = FX.holder(scene.effectLayer, "DudField", LONGEST), duds = {} }
	planted.keep(scene.effectLayer, source, field)

	-- All six up and off the screen.
	for i = 1, 6 do
		local rack = RACKS[(i - 1) % 2 + 1]
		local t = LAUNCH + NEXT * (i - 1)
		local from = scene.onHero(rack)
		FX.pop(h, "Flash", p.flash, from, t, { from = 0.4, to = 1.1, time = 0.16, zIndex = 4 })
		FX.pop(h, "Puff", p.puff, from - UDim2.fromScale(0.02, -0.02), t + 0.04, { from = 0.4, to = 0.9, time = 0.34 })
		FX.throw(h, "Up", p.rocket, from, from + UDim2.fromScale(0.13 + 0.02 * i, -0.75), CLIMB, t, function() end)
	end

	-- Three good ones, along the line.
	local count = #scene.targets
	local aims: { number } = {}
	for i = 1, 3 do
		aims[i] = math.clamp(math.round(1 + (count - 1) * (i - 1) / 2), 1, math.max(count, 1))
	end
	local landed: { [number]: boolean } = {}
	for i, index in aims do
		local spot = scene.targets[index]
		if spot == nil then
			continue
		end
		local t = GOOD + GAP * (i - 1)
		FX.throw(h, "Down", p.rocket, spot.feet - UDim2.fromScale(0.15, 0.85), spot.feet, FALL, t - FALL, function()
			-- It hits the ones around it too.
			for target = 1, count do
				if not landed[target] and (i == 3 or math.abs(target - index) <= (count - 1) / 4) then
					landed[target] = true
					for _, hit in FX.hitsOn(scene, target) do
						hit.land()
					end
				end
			end
			if i == 3 then
				scene.impact(spot.center)
			elseif scene.shake then
				scene.shake(0.45)
			end
		end)
		boom(h, g, p, spot.feet, t, if i == 3 then 1.25 else 0.95)
	end

	-- And three that don't.
	local front, back, floor = 1, 0, 0
	for _, spot in scene.targets do
		front = math.min(front, spot.feet.X.Scale)
		back = math.max(back, spot.feet.X.Scale)
		floor = math.max(floor, spot.feet.Y.Scale)
	end
	if back < front + 0.12 then
		front, back = front - 0.1, front + 0.1
	end
	for i = 1, 3 do
		local x = math.min(front + (back - front) * (i - 0.5) / 3 - 0.03, 0.95)
		-- In front of the line, where all three can be seen.
		local at = UDim2.fromScale(x, floor + 0.03 + 0.012 * (i % 2))
		FX.throw(h, "Dud", p.rocket, at - UDim2.fromScale(0.05, 0.9), at, FALL, BAD + GAP * (i - 1) - FALL, function()
			plant(field, p, at, if i == 2 then 7 else -9 + 2 * i)
		end)
	end
end

local function blow(layer: Frame, ground: Frame, context: FX.Later)
	local field = lit.take(layer, context.source)[1] or planted.take(layer, context.source)[1]
	local places: { UDim2 } = {}
	if field then
		for _, dud in field.duds do
			table.insert(places, dud.at)
		end
		field.holder:Destroy()
	end
	if #context.spots == 0 then
		return
	end
	if #places == 0 then
		for _, spot in context.spots do
			table.insert(places, spot.feet)
		end
	end
	local h = FX.holder(layer, "DudsBlow", 1.7)
	local g = FX.holder(ground, "DudsSmoke", 1.7)
	for i, at in places do
		boom(h, g, context.pieces, at, 0.05 * (i - 1), 1.15)
	end
	context.impact(FX.middle(context.spots))
end

function ThreeDuds.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage ~= "DudsLit" then
		blow(layer, ground, context)
		return
	end
	-- Somebody's ultimate: they light up after all.
	local field = planted.take(layer, context.source)[1]
	if field == nil then
		return
	end
	lit.keep(layer, context.source, field)
	local p = context.pieces
	for _, dud in field.duds do
		FX.tween(dud.art, 0.35, { ImageColor3 = HOT })
		local shake = SceneClock.tweenInfo(0.04, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true)
		TweenService:Create(dud.art, shake, { Rotation = 180 - dud.art.Rotation }):Play()
		local tail = dud.at - UDim2.fromScale(0, dud.art.Size.X.Scale * BattleLayout.ASPECT * 0.8)
		for i = 0, 2 do
			FX.pop(field.holder, "Fuse", p.flash, tail, 0.13 * i, { from = 0.3, to = 0.7 + 0.25 * i, time = 0.2 })
		end
	end
end

-- The fight is over. (Between waves they stay where they are.)
function ThreeDuds.release(layer: Frame, source: number?)
	for _, keeper in { planted, lit } do
		for _, field in keeper.take(layer, source) do
			for _, dud in field.duds do
				if dud.art.Parent then
					FX.fade(dud.art, 0.3, 0)
				end
			end
			SceneClock.delay(0.35, field.holder.Destroy, field.holder)
		end
	end
end

function ThreeDuds.clear(layer: Frame)
	for _, keeper in { planted, lit } do
		for _, field in keeper.take(layer) do
			field.holder:Destroy()
		end
	end
end

return ThreeDuds
