--!strict
-- Emerald Goliath's No-Fly Zone: his reactor and both cannons fire into one point in front of the team, and a
-- wall of green fire goes up there. Shots burn up in it ("WallBlock") and fists come out of it on fire
-- ("WallBurn"). At the end he pushes the whole thing through the enemies ("WallShove").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local NoFlyZone = { noHits = true, onScreen = true, impactLater = true }

local REACTOR = Vector2.new(0, 0.64)
local CANNONS = { Vector2.new(-0.24, 0.55), Vector2.new(0.4, 0.55) }
local FIRE, UP = 0.24, 0.16
-- How high it goes, in canvas heights.
local TALL = 0.64
local SHOT = 0.13
-- UltimateCatalog's FINALES has it too: when it gets to the line, and when it's through.
local REACH, THROUGH = 0.12, 0.3
-- It's down by then even if the battle never says so.
local LONGEST = 6

type Wall = { holder: Frame, ground: Frame, x: number, floor: number }

local walls: SceneKeeper.Keeper<Wall> = SceneKeeper.new()
-- The ones he is still firing up. They never come if the battle moves on first.
local coming: SceneKeeper.Keeper<{}> = SceneKeeper.new()

-- Three curtains, one behind the other.
local DEPTH = { Vector2.new(0.016, -0.035), Vector2.new(0, 0), Vector2.new(-0.016, 0.035) }

local function raise(
	layer: Frame,
	ground: Frame,
	source: number,
	p: { [string]: FX.Piece },
	x: number,
	floor: number
): Wall
	NoFlyZone.clear(layer, source)
	local h = FX.holder(layer, "NoFlyZone", LONGEST)
	local g = FX.holder(ground, "NoFlyZoneFloor", LONGEST)
	local wall: Wall = { holder = h, ground = g, x = x, floor = floor }
	walls.keep(layer, source, wall)
	for i, at in DEPTH do
		local piece = if i == 2 then p.wall or p.ray else p.ray or p.wall
		if piece == nil then
			continue
		end
		local foot = UDim2.fromScale(x + at.X, floor + at.Y)
		FX.after(h, 0.03 * (i - 1), function()
			local art = FX.beam(h, "Curtain", piece, foot, foot - UDim2.fromScale(0, TALL), 0.75, 3 + i, UP)
			art.ImageTransparency = 0.05
			-- It never stands still.
			local flicker =
				SceneClock.tweenInfo(0.09 + 0.02 * i, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(art, flicker, { ImageTransparency = 0.38 }):Play()
		end)
	end
	local ring = p.ring
	if ring then
		local art = FX.image("Ring", ring, 5, g)
		art.Position = UDim2.fromScale(x, floor)
		FX.grow(art, 0.15, 0.62, UP + 0.1, Enum.EasingStyle.Back)
		local glow = SceneClock.tweenInfo(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		TweenService:Create(art, glow, { ImageTransparency = 0.5 }):Play()
	end
	return wall
end

-- Between the front hero and the first enemy, nearer the heroes.
local function place(team: { FX.Spot }, first: number): number
	local front = 0
	for _, spot in team do
		front = math.max(front, spot.feet.X.Scale + spot.width / 2)
	end
	return front + math.max(first - front, 0) * 0.42
end

function NoFlyZone.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	scene.holdPose(1.2)
	local h = FX.holder(layer, "NoFlyZoneStart", 1.8)
	local reactor = scene.onHero(REACTOR)
	FX.pop(h, "Reactor", p.reactor, reactor, 0, { from = 0.2, to = 1, time = FIRE + 0.2, zIndex = 7 })
	for _, at in CANNONS do
		FX.pop(h, "Ball", p.ball, scene.onHero(at), 0.06, { from = 0.2, to = 1.2, time = FIRE + 0.1, zIndex = 6 })
	end
	if scene.waveOver then
		return
	end
	local enemies = scene.screenEnemies or {}
	local left, _, floor = FX.span(enemies, scene.hero)
	local x = place(FX.living(scene), left)
	local point = UDim2.fromScale(x, floor - 0.13)
	FX.after(h, FIRE, function()
		-- Three beams into one.
		local bars = p.merge or p.bars
		if bars then
			local art = FX.beam(h, "Beams", bars, scene.onHero(CANNONS[2]), point, 1.1, 5, 0.09)
			FX.fade(art, 0.16, 0.34)
		end
	end)
	local token = {}
	coming.keep(layer, source, token)
	FX.after(h, FIRE + 0.09, function()
		if coming.get(layer, source) == token then
			raise(layer, scene.groundLayer, source, p, x, floor)
		end
		scene.heal()
	end)
	FX.pop(h, "Star", p.star, point, FIRE + 0.08, { from = 0.3, to = 1.5, time = 0.36, zIndex = 8 })
	for i = -2, 2 do
		local to = UDim2.fromScale(x + 0.035 * i, floor + 0.02)
		FX.arc(h, "Ember", p.ember, point, to, 0.12, 0.5, FIRE + 0.1, 180)
	end
end

-- Where the line from `from` to `to` goes through it.
local function through(wall: Wall, from: UDim2, to: UDim2): UDim2
	local whole = to.X.Scale - from.X.Scale
	local share = if math.abs(whole) < 0.01 then 0.5 else math.clamp((wall.x - from.X.Scale) / whole, 0, 1)
	return UDim2.fromScale(wall.x, FX.lerp(from, to, share).Y.Scale)
end

local function blocked(layer: Frame, context: FX.Later, wall: Wall?)
	local spot, origin = context.spots[1], context.origin
	if spot == nil or origin == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "WallBlock", 0.9)
	local from = FX.on(origin, Vector2.new(-0.5, 0.6))
	local at = if wall then through(wall, from, spot.center) else FX.lerp(from, spot.center, 0.6)
	FX.throw(h, "Shot", context.shot or p.ember, from, at, SHOT, 0, function()
		FX.pop(h, "Flare", p.flare, at, 0, { from = 0.3, to = 0.95, time = 0.34, zIndex = 8 })
		FX.pop(h, "Spark", p.spark, at, 0.04, { from = 0.5, to = 1.3, time = 0.32, zIndex = 9, rotation = 45 })
		FX.arc(h, "Ember", p.ember, at, UDim2.fromScale(at.X.Scale + 0.03, at.Y.Scale + 0.12), 0.05, 0.4, 0.02, 160)
	end)
end

local function burned(layer: Frame, context: FX.Later, wall: Wall?)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.riding(layer, spot, "WallBurn", 0.8)
	FX.pop(h, "Flare", p.flare, spot.center, 0, { from = 0.4, to = 1.1, time = 0.45, zIndex = 7 })
	FX.pop(
		h,
		"Ember",
		p.ember,
		FX.on(spot, Vector2.new(0.1, 0.8)),
		0.08,
		{ from = 0.5, to = 1.2, time = 0.4, zIndex = 8 }
	)
	if wall then
		local on = FX.holder(layer, "WallPassed", 0.6)
		FX.pop(
			on,
			"Flare",
			p.flare,
			UDim2.fromScale(wall.x, spot.center.Y.Scale),
			0,
			{ from = 0.3, to = 0.8, time = 0.3, zIndex = 8 }
		)
	end
end

local function shove(layer: Frame, context: FX.Later, wall: Wall?)
	local p = context.pieces
	local line = context.line()
	local left, right, floor = FX.span(line, context.hero)
	local h = FX.holder(layer, "WallShove", 1.4)
	context.strike()
	for _, at in CANNONS do
		FX.pop(h, "Push", p.push, FX.on(context.hero, at), 0, { from = 0.3, to = 0.9, time = 0.3, zIndex = 6 })
	end
	if wall and wall.holder.Parent then
		-- To the first enemy by REACH, and on through all of them.
		local first = UDim2.fromScale(math.max(left - wall.x - 0.02, 0.05), 0)
		local last = UDim2.fromScale(math.max(right - wall.x + 0.12, 0.1), 0)
		for _, holder in { wall.holder, wall.ground } do
			FX.tween(holder, REACH, { Position = first }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.tweenLater(REACH, holder, THROUGH - REACH, { Position = last }, Enum.EasingStyle.Linear)
			FX.after(holder, THROUGH, function()
				for _, art in holder:GetChildren() do
					if art:IsA("ImageLabel") then
						local copy = art:Clone()
						copy.Position += last
						copy.Parent = h
						FX.fade(copy, 0.2, 0)
					end
				end
				holder:Destroy()
			end)
		end
	end
	local middle = UDim2.fromScale((left + right) / 2, floor - 0.1)
	FX.after(h, REACH + 0.04, function()
		context.impact(middle)
	end)
	for i, spot in line do
		local share = (spot.center.X.Scale - left) / math.max(right - left, 0.01)
		local t = REACH + (THROUGH - REACH) * 0.6 * share
		FX.pop(h, "Boom", if i % 2 == 0 then p.flare else p.star, spot.center, t, {
			from = 0.3,
			to = if i % 2 == 0 then 1.4 else 1.5,
			time = 0.45,
			zIndex = 8,
			rotation = 30 * i,
		})
		FX.after(h, t, function()
			FX.carry(h, spot, 0.3, function(s)
				return UDim2.fromScale(0.035 * math.sin(s * math.pi), 0), 14 * math.sin(s * math.pi)
			end)
		end)
	end
	FX.pop(h, "Cloud", p.boom, middle, REACH + 0.06, { from = 0.4, to = 1.25, time = 0.6, zIndex = 7 })
end

function NoFlyZone.update(layer: Frame, _ground: Frame, context: FX.Later)
	local wall = walls.get(layer, context.source)
	if context.stage == "WallBlock" then
		blocked(layer, context, wall)
	elseif context.stage == "WallBurn" then
		burned(layer, context, wall)
	elseif context.stage == "WallShove" then
		walls.take(layer, context.source)
		shove(layer, context, wall)
	else
		NoFlyZone.release(layer, context.source)
	end
end

-- It burns down.
function NoFlyZone.release(layer: Frame, source: number?)
	coming.take(layer, source)
	for _, wall in walls.take(layer, source) do
		for _, holder in { wall.holder, wall.ground } do
			if holder.Parent then
				for _, art in holder:GetChildren() do
					if art:IsA("ImageLabel") then
						-- (Its flicker holds the picture's own fade.)
						FX.tween(art, 0.25, { Size = UDim2.fromScale(art.Size.X.Scale, 0) })
					end
				end
				FX.after(holder, 0.25, function()
					holder:Destroy()
				end)
			end
		end
	end
end

function NoFlyZone.clear(layer: Frame, source: number?)
	coming.take(layer, source)
	for _, wall in walls.take(layer, source) do
		wall.holder:Destroy()
		wall.ground:Destroy()
	end
end

return NoFlyZone
