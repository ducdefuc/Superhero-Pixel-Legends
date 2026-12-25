--!strict
-- Cyclone Ripper's Landfall: a storm rises at each end of the line and drags in everybody who isn't
-- there yet ("Pulled"). They saw through the enemies, a little closer with every cut ("StormCut"), and
-- crash together into one ("StormCrash").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local Landfall = { noHits = true, onScreen = true, impactLater = true }

local FEET = Vector2.new(0.5, 1)
local DARK = Color3.fromRGB(6, 26, 14)
local MERGE = 0.12
-- It's over by then even if the battle never says so.
local LONGEST = 4.5

type Storm = { art: ImageLabel, scale: UIScale, from: UDim2 }
type Front = { holder: Frame, ground: Frame, shade: Frame, storms: { Storm }, middle: UDim2 }

local fronts: SceneKeeper.Keeper<Front> = SceneKeeper.new()

local function rise(h: Frame, piece: FX.Piece, at: UDim2, delay: number): Storm
	local art = FX.image("Storm", piece, 6, h)
	art.AnchorPoint = FEET
	art.Position = at
	art.ImageTransparency = 1
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = art
	FX.tween(art, 0.15, { ImageTransparency = 0 }, nil, nil, delay)
	FX.tween(scale, 0.35, { Scale = 1.15 }, Enum.EasingStyle.Back, nil, delay)
	-- It never stands still.
	local whirl = SceneClock.tweenInfo(0.07, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(art, whirl, { Rotation = 4 }):Play()
	return { art = art, scale = scale, from = at }
end

function Landfall.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	Landfall.clearOne(layer, source)
	scene.holdPose(2.6)
	local h = FX.holder(layer, "Landfall", LONGEST)
	local g = FX.holder(scene.groundLayer, "LandfallGround", LONGEST)
	local shade = FX.shade(g, DARK)
	FX.tween(shade, 0.3, { BackgroundTransparency = 0.4 })
	FX.pop(h, "Raise", p.swirl, scene.hero.center, 0, { from = 0.4, to = 2.4, time = 0.45, rotation = 120 })

	local left, right, floor, count = 1, 0, 0, 0
	for _, spot in scene.screenEnemies or {} do
		left = math.min(left, spot.feet.X.Scale)
		right = math.max(right, spot.feet.X.Scale)
		floor += spot.feet.Y.Scale
		count += 1
	end
	if count == 0 then
		left, right, floor, count = 0.55, 0.9, scene.hero.feet.Y.Scale, 1
	end
	floor /= count
	left, right = math.max(left - 0.07, scene.hero.feet.X.Scale + 0.08), math.min(right + 0.07, 0.96)
	local front: Front = {
		holder = h,
		ground = g,
		shade = shade,
		storms = {},
		middle = UDim2.fromScale((left + right) / 2, floor + 0.01),
	}
	local first = p.s2 or p.s1
	if first then
		for i, x in { left, right } do
			table.insert(front.storms, rise(h, first, UDim2.fromScale(x, floor + 0.01), 0.06 * i))
		end
	end
	fronts.keep(layer, source, front)
end

local function pulled(layer: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	-- Head over heels, all the way in.
	local h = FX.holder(layer, "Pulled", 0.7)
	FX.carry(h, spot, 0.34, function(t)
		return UDim2.fromScale(0, -0.16 * math.sin(t * math.pi)), -360 * t
	end)
	FX.pop(h, "Gust", context.pieces.run, spot.center, 0, { from = 0.5, to = 1.2, time = 0.36 })
end

local function cut(layer: Frame, context: FX.Later)
	local front = fronts.get(layer, context.source)
	if front == nil or front.holder.Parent == nil then
		return
	end
	local p = context.pieces
	local count = context.count or 1
	local h, g = front.holder, front.ground
	local piece = if count >= 3 then p.s3 else p.s2
	for i, storm in front.storms do
		-- One step closer, one size bigger.
		if piece and storm.art.Image ~= piece.image then
			storm.art.Image = piece.image
			storm.art.Size = piece.size
		end
		local at = FX.lerp(storm.from, front.middle, 0.14 * count)
		FX.tween(storm.art, 0.3, { Position = at })
		storm.scale.Scale = 1.35
		FX.tween(storm.scale, 0.25, { Scale = 1.1 + 0.06 * count })
		local rim = at - UDim2.fromScale(0, storm.art.Size.Y.Scale * 0.45)
		FX.pop(
			h,
			"Teeth",
			p.teeth,
			rim,
			0,
			{ from = 1, to = 1.9, time = 0.34, zIndex = 7, rotation = 180 * i + 70 * count }
		)
	end
	local high = front.middle - UDim2.fromScale(0, 0.05 + 0.05 * (count % 3))
	local flat = p.flat
	if flat then
		-- The cut itself, from one storm to the other.
		local art = FX.image("Cut", flat, 5, h)
		art.Position = high
		art.Rotation = if count % 2 == 0 then 186 else -6
		FX.grow(art, 0.5, 2.1, 0.16, Enum.EasingStyle.Quart)
		FX.fade(art, 0.16, 0.12)
	end
	FX.pop(g, "Disc", p.disc, front.middle, 0, { from = 0.6, to = 1.7, time = 0.4 })
	FX.pop(h, "Hit", p.hit, high, 0.04, { from = 0.3, to = 1.1, time = 0.24, zIndex = 7, rotation = 40 * count })
end

local function crash(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local front = fronts.take(layer, context.source)[1]
	local spot = context.spots[1]
	local middle = if front then front.middle elseif spot then spot.feet else context.hero.feet
	local h = FX.holder(layer, "StormCrash", 1.8)
	local g = FX.holder(ground, "StormCrashGround", 1.8)
	if front then
		for _, storm in front.storms do
			FX.tween(storm.art, MERGE, { Position = middle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		FX.tween(front.shade, 0.5, { BackgroundTransparency = 1 }, nil, nil, 0.55)
		FX.after(h, MERGE, function()
			for _, storm in front.storms do
				storm.art:Destroy()
			end
		end)
		SceneClock.delay(1.2, function()
			front.holder:Destroy()
			front.ground:Destroy()
		end)
	end
	local up = middle - UDim2.fromScale(0, 0.16)
	local giant = p.s4
	FX.after(h, MERGE, function()
		context.impact(up)
		if giant then
			local art = FX.image("Giant", giant, 7, h)
			art.AnchorPoint = FEET
			art.Position = middle + UDim2.fromScale(0, 0.03)
			FX.grow(art, 0.7, 1.8, 0.24, Enum.EasingStyle.Back)
			local whirl = SceneClock.tweenInfo(0.07, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 8, true)
			TweenService:Create(art, whirl, { Rotation = 5 }):Play()
			FX.fade(art, 0.3, 0.65)
		end
	end)
	for i = 0, 2 do
		FX.pop(g, "Ring", p.disc, middle, MERGE + 0.12 * i, { from = 0.6, to = 2.4 - 0.3 * i, time = 0.5 })
	end
	FX.pop(h, "Star", p.star, up, MERGE, { from = 0.3, to = 2.2, time = 0.5, zIndex = 8 })
	for i = 1, 5 do
		local turn = math.rad(72 * i - 20)
		local out = up + UDim2.fromScale(math.cos(turn) * 0.17, math.sin(turn) * 0.2)
		FX.pop(
			h,
			"Hit",
			p.hit,
			out,
			MERGE + 0.04 * i,
			{ from = 0.3, to = 1.2, time = 0.34, zIndex = 8, rotation = 30 * i }
		)
		FX.pop(h, "Bits", p.bits, out, MERGE + 0.12 + 0.04 * i, { from = 0.6, to = 1.7, time = 0.5, zIndex = 8 })
	end
	FX.pop(h, "Fade", p.fade, middle, MERGE + 0.85, { anchor = FEET, from = 1.8, to = 1.3, time = 0.5, zIndex = 6 })
end

function Landfall.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "Pulled" then
		pulled(layer, context)
	elseif context.stage == "StormCut" then
		cut(layer, context)
	else
		crash(layer, ground, context)
	end
end

function Landfall.clearOne(layer: Frame, source: number?)
	for _, front in fronts.take(layer, source) do
		front.holder:Destroy()
		front.ground:Destroy()
	end
end

-- The wave is over, or he fell: the wind drops.
function Landfall.release(layer: Frame, source: number?)
	for _, front in fronts.take(layer, source) do
		if front.holder.Parent then
			FX.tween(front.shade, 0.35, { BackgroundTransparency = 1 })
			for _, storm in front.storms do
				FX.tween(storm.scale, 0.35, { Scale = 0.5 })
				FX.fade(storm.art, 0.3, 0.05)
			end
			SceneClock.delay(0.4, function()
				front.holder:Destroy()
				front.ground:Destroy()
			end)
		end
	end
end

function Landfall.clear(layer: Frame)
	Landfall.clearOne(layer)
end

return Landfall
