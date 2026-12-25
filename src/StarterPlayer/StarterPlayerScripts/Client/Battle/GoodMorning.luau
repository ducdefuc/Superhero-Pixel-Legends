--!strict
-- Sentri's passive, Good Morning: the sun comes up behind the team, a step every 2 s (the battle's "SunStep",
-- 0 as a wave starts), a bigger one each time. At each step its light reaches the enemies. Total Eclipse takes
-- it away for a while (hide).

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local GoodMorning = {}

-- Where it comes from, where it is at each step, and how big.
local DOWN = Vector2.new(0.13, 0.9)
local PATH = {
	Vector2.new(0.15, 0.6),
	Vector2.new(0.18, 0.49),
	Vector2.new(0.215, 0.39),
	Vector2.new(0.255, 0.31),
	Vector2.new(0.3, 0.25),
}
local SIZE = { 1.2, 1.05, 1.15, 1, 0.95 }
local CLIMB = 0.35

type Sun = { ground: Frame, art: ImageLabel, step: number, hidden: boolean }

local suns: SceneKeeper.Keeper<Sun> = SceneKeeper.new()
-- What hides a hero's sun, for as long as it's on the screen (a sun that comes up meanwhile is hidden too).
local covers: SceneKeeper.Keeper<Frame> = SceneKeeper.new()

local function pieceOf(p: { [string]: FX.Piece }, step: number): FX.Piece?
	return p["sun" .. math.clamp(step, 1, 5)]
end

-- Where the sun is at `step`.
function GoodMorning.at(step: number): UDim2
	local at = PATH[math.min(step, 5)] or DOWN
	return UDim2.fromScale(at.X, at.Y)
end

-- The step a hero's sun is on now.
function GoodMorning.step(layer: Frame, source: number): number
	local sun = suns.get(layer, source)
	return if sun then sun.step else 0
end

local function show(sun: Sun, p: { [string]: FX.Piece }, from: number)
	local piece = pieceOf(p, sun.step)
	if piece == nil then
		return
	end
	local art = sun.art
	art.Image = piece.image
	local size = SIZE[math.max(sun.step, 1)]
	art.Size = UDim2.fromScale(piece.size.X.Scale * size, piece.size.Y.Scale * size)
	art.Visible = sun.step > 0 and not sun.hidden
	if sun.step ~= from then
		art.Position = GoodMorning.at(from)
		FX.tween(art, CLIMB, { Position = GoodMorning.at(sun.step) }, Enum.EasingStyle.Back)
	end
end

function GoodMorning.update(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local step = context.count or 0
	local sun = suns.get(layer, context.source)
	if step == 0 then
		-- The last wave's sun goes down.
		if sun and sun.step > 0 then
			GoodMorning.release(layer, context.source)
		end
		return
	end
	if sun == nil or sun.ground.Parent == nil then
		local piece = pieceOf(p, 1)
		if piece == nil then
			return
		end
		local g = Instance.new("Frame")
		g.Name = "GoodMorning"
		g.BackgroundTransparency = 1
		g.Size = UDim2.fromScale(1, 1)
		g.ZIndex = 0
		g.Parent = ground
		local art = FX.image("Sun", piece, 1, g)
		-- It never stands still.
		local turn = SceneClock.tweenInfo(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		art.Rotation = -7
		TweenService:Create(art, turn, { Rotation = 7 }):Play()
		local cover = covers.get(layer, context.source)
		sun = { ground = g, art = art, step = 0, hidden = cover ~= nil and cover.Parent ~= nil }
		suns.keep(layer, context.source, sun)
	end
	local now = sun :: Sun
	local from = now.step
	now.step = step
	show(now, p, from)
	if now.hidden then
		return
	end
	-- Its light goes out over the whole field.
	local g = FX.holder(ground, "SunLight", 1)
	local at = GoodMorning.at(step)
	FX.pop(g, "Rays", p.rays, at, 0.08, { from = 0.4, to = 0.8 + 0.22 * step, time = 0.55, zIndex = 1 })
	if step ~= from then
		FX.pop(g, "Step", p.glints, at, 0.02, { from = 0.5, to = 1 + 0.25 * step, time = 0.45, zIndex = 2 })
	end
	for i, spot in context.line() do
		local h = FX.riding(layer, spot, "SunLight", 0.7)
		FX.pop(h, "Light", p.flare, FX.on(spot, Vector2.new(0, 0.62)), 0.03, {
			from = 0.2,
			to = 0.42 + 0.06 * step,
			time = 0.34,
			zIndex = 4,
			rotation = 20 * i,
		})
	end
end

-- Total Eclipse: the sun is gone behind `cover`, or back (nil).
function GoodMorning.hide(layer: Frame, source: number, cover: Frame?)
	covers.take(layer, source)
	if cover then
		covers.keep(layer, source, cover)
	end
	local hidden = cover ~= nil
	local sun = suns.get(layer, source)
	if sun then
		sun.hidden = hidden
		sun.art.Visible = sun.step > 0 and not hidden
	end
end

-- It goes down.
function GoodMorning.release(layer: Frame, source: number?)
	for _, sun in suns.take(layer, source) do
		if sun.ground.Parent then
			FX.tween(
				sun.art,
				0.4,
				{ Position = sun.art.Position + UDim2.fromScale(-0.04, 0.3), ImageTransparency = 1 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			FX.after(sun.ground, 0.42, function()
				sun.ground:Destroy()
			end)
		end
	end
end

function GoodMorning.clear(layer: Frame, source: number?)
	for _, sun in suns.take(layer, source) do
		sun.ground:Destroy()
	end
end

return GoodMorning
