--!strict
-- Radioactive Guy's Half-Life: his biggest sign opens over the line and a ring goes through it. Every
-- second after that it's back at half the size, and quieter (the battle's PoolTick), down to a single
-- click.

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)

local HalfLife = {}

local DARK = Color3.fromRGB(6, 30, 8)
local OPEN, FLASH = 0.12, 0.52
-- How far over the line's feet the sign hangs, in canvas heights.
local HIGH = 0.17

-- How often it has halved, by hero: it goes on in the next wave.
local halvings: SceneKeeper.Keeper<number> = SceneKeeper.new()

local function over(spots: { FX.Spot }, hero: FX.Spot): (UDim2, number)
	local left, right, floor = FX.span(spots, hero)
	return UDim2.fromScale((left + right) / 2, floor - HIGH), floor
end

function HalfLife.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	halvings.take(layer, source)
	halvings.keep(layer, source, 0)
	local h = FX.holder(layer, "HalfLife", 2.4)
	local g = FX.holder(scene.groundLayer, "HalfLifeFloor", 2.4)
	scene.holdPose(1.3)
	local shade = FX.shade(g, DARK)
	FX.tween(shade, 0.35, { BackgroundTransparency = 0.45 })
	FX.tweenLater(1, shade, 0.5, { BackgroundTransparency = 1 })
	local at, floor = over(scene.targets, scene.hero)
	local chest = scene.hero.center

	-- He opens up, and it opens with him: three signs, each a size up.
	FX.pop(h, "Core", p.star, chest, 0, { from = 0.2, to = 1, time = 0.4, zIndex = 6 })
	FX.pop(h, "Ball", p.pulse, chest, 0.06, { from = 0.4, to = 1.7, time = 0.4, zIndex = 5 })
	for i, piece in { p.sign1, p.sign2, p.sign3 } do
		local t = OPEN + 0.11 * (i - 1)
		FX.after(h, t, function()
			local art = FX.image("Sign", piece, 4 + i, h)
			art.Position = at
			art.Rotation = 45 * i
			local last = i == 3
			FX.grow(art, if last then 0.7 else 0.8, if last then 1.85 else 1.3, 0.16, Enum.EasingStyle.Back)
			FX.tween(art, if last then 0.8 else 0.2, { Rotation = 45 * i + (if last then 90 else 45) })
			FX.fade(art, if last then 0.35 else 0.08, if last then 0.5 else 0.1)
		end)
	end
	-- The ring, from him through the middle of it.
	FX.throw(h, "Ring", p.ring, chest, at, FLASH - OPEN - 0.18, OPEN + 0.18, function()
		FX.pop(h, "Through", p.ring, at, 0, { from = 0.8, to = 4.2, time = 0.4, zIndex = 8 })
	end, 0)
	FX.after(h, FLASH, function()
		scene.impact(at)
		for i, hit in scene.hits do
			FX.after(h, 0.02 * (i - 1), hit.land)
		end
	end)
	local side = UDim2.fromScale(0.07, 0)
	FX.throw(h, "Wave", p.wave, at + side, at + UDim2.fromScale(0.26, 0), 0.3, FLASH, function() end)
	FX.throw(h, "WaveL", p.waveL, at - side, at - UDim2.fromScale(0.26, 0), 0.3, FLASH, function() end, 0)
	for i = 0, 1 do
		FX.pop(g, "Field", p.field, UDim2.fromScale(at.X.Scale, floor), FLASH + 0.14 * i, {
			from = 0.5,
			to = 1.9,
			time = 0.6,
		})
	end
	for i, spot in scene.targets do
		FX.pop(h, "Burst", p.burst, spot.center, FLASH + 0.02 * i, { from = 0.3, to = 1, time = 0.5, zIndex = 8 })
		FX.pop(h, "Bits", p.bits, spot.center, FLASH + 0.1, { from = 0.5, to = 1.7, time = 0.5, zIndex = 9 })
	end
end

function HalfLife.update(layer: Frame, ground: Frame, context: FX.Later)
	local count = (halvings.get(layer, context.source) or 0) + 1
	halvings.take(layer, context.source)
	if not context.final then
		halvings.keep(layer, context.source, count)
	end
	if #context.spots == 0 then
		return
	end
	local p = context.pieces
	local at, floor = over(context.spots, context.hero)
	local h = FX.holder(layer, "HalfLifeTick", 1)
	local g = FX.holder(ground, "HalfLifeTickFloor", 1)
	if context.final then
		-- One click.
		FX.pop(h, "Click", p.twinkle or p.spark, at, 0, { from = 0.3, to = 1.1, time = 0.34, zIndex = 7 })
	else
		local first = count == 1
		FX.pop(h, "Sign", if first then p.sign2 else p.sign1, at, 0, {
			from = 0.4,
			to = if first then 1.35 else 0.95,
			time = if first then 0.6 else 0.45,
			zIndex = 6,
			rotation = 45 * count,
		})
		FX.pop(h, "Pulse", p.pulse, at, 0.08, { from = 0.5, to = if first then 2.3 else 1.4, time = 0.4, zIndex = 5 })
		FX.pop(g, "Field", p.field, UDim2.fromScale(at.X.Scale, floor), 0.05, {
			from = 0.4,
			to = if first then 1.3 else 0.8,
			time = 0.45,
		})
	end
	for _, spot in context.spots do
		FX.pop(h, "Spark", if count == 1 then p.burst else p.spark, spot.center, 0.03, {
			from = 0.3,
			to = if count == 1 then 0.6 elseif context.final then 0.7 else 1.1,
			time = 0.32,
			zIndex = 7,
		})
	end
end

-- The battle dropped what was left of it.
function HalfLife.release(layer: Frame, source: number?)
	halvings.take(layer, source)
end

HalfLife.clear = HalfLife.release

return HalfLife
