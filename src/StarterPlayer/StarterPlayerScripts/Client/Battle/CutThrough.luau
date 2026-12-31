--!strict
-- Living Beam's Cut Through: he crosses his arms, the lights on his shoulders flare, and one beam stands
-- between his hands and the front enemy. What's left of it goes on into the next one, a bit thinner each time
-- (the battle's "BeamOn", with how much is left in percent).

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)
local SkinLooks = require(script.Parent.SkinLooks)

local CutThrough = { noHits = true, onScreen = true, impactLater = true }

local LAMPS = { Vector2.new(-0.24, 0.63), Vector2.new(0.2, 0.68) }
local HANDS = Vector2.new(0.52, 0.52)
-- HeroDefinitions' `pierce.first`: the beam comes then.
local FIRST = 0.55
-- UltimateCatalog's LANDS has it too.
local REACH = 0.07

-- Where the beam has got to.
local tips: SceneKeeper.Keeper<UDim2> = SceneKeeper.new()

function CutThrough.play(scene: FX.Scene)
	local p = scene.pieces
	scene.holdPose(1.5)
	tips.take(scene.effectLayer, scene.source or 0)
	local h = FX.holder(scene.effectLayer, "CutThrough", 1.6)
	local hands = scene.onHero(SkinLooks.point(scene, "hands", HANDS))
	for i, at in LAMPS do
		local lamp = scene.onHero(at)
		FX.pop(h, "Lamp", p.spark, lamp, 0.09 * (i - 1), { from = 0.3, to = 1.15, time = 0.5, zIndex = 6 })
		-- Their light runs down his arms.
		FX.throw(h, "Run", p.dot, lamp, hands, 0.16, 0.18 + 0.06 * i, function() end)
	end
	for i = 0, 5 do
		local angle = math.rad(60 * i + 15)
		local from = hands + UDim2.fromScale(0.055 * math.cos(angle), 0.1 * math.sin(angle))
		FX.throw(h, "In", p.shard, from, hands, 0.2, 0.12 + 0.04 * i, function() end, 180)
	end
	local star = p.star
	if star then
		FX.after(h, 0.2, function()
			local art = FX.image("Core", star, 7, h)
			art.Position = hands
			FX.grow(art, 0.05, 0.62, FIRST - 0.2, Enum.EasingStyle.Quad)
			FX.fade(art, 0.2, FIRST - 0.1)
		end)
	end
end

function CutThrough.update(layer: Frame, _ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local left = math.clamp((context.count or 100) / 100, 0.02, 1)
	local last = tips.get(layer, context.source)
	local from = last or FX.on(context.hero, SkinLooks.point(context, "hands", HANDS))
	local at = FX.on(spot, Vector2.new(0, 0.52))
	tips.keep(layer, context.source, at)
	local h = FX.holder(layer, "BeamOn", 1.3)
	local piece = if left < 0.22 then p.thin or p.beam else p.beam
	if piece then
		local thick = if piece == p.beam then 0.42 + 1.15 * left else 1.2
		local art = FX.beam(h, "Beam", piece, from, at, thick, 7, REACH)
		-- It narrows until it breaks.
		FX.tweenLater(REACH + 0.17, art, 0.15, { Size = UDim2.fromScale(FX.length(h, from, at), 0) })
		FX.tweenLater(REACH + 0.2, art, 0.12, { ImageTransparency = 1 })
	end
	if last == nil then
		FX.pop(h, "Muzzle", p.fork, from, 0, { from = 0.4, to = 1.1, time = 0.3, zIndex = 8 })
		FX.after(h, REACH, function()
			context.impact(at)
		end)
	end
	local size = 0.55 + 0.75 * left
	FX.pop(h, "Star", p.star, at, REACH, { from = 0.2, to = 0.4 + 0.75 * left, time = 0.34, zIndex = 8 })
	FX.pop(h, "Burst", p.burst, at + UDim2.fromScale(0.02, 0), REACH + 0.03, {
		from = 0.4,
		to = size,
		time = 0.45,
		zIndex = 9,
	})
	FX.pop(h, "Bits", p.bits, at + UDim2.fromScale(0.045, 0), REACH + 0.08, {
		from = 0.4,
		to = size + 0.2,
		time = 0.35,
		zIndex = 8,
	})
	FX.after(h, REACH, function()
		FX.carry(h, spot, 0.26, function(t)
			return UDim2.fromScale(0.035 * left * math.sin(t * math.pi), 0), 10 * left * math.sin(t * math.pi)
		end)
	end)
	for i = -1, 1, 2 do
		FX.arc(h, "Shard", p.shard, at, spot.feet + UDim2.fromScale(0.03 * i, 0), 0.1, 0.42, REACH, 200 * i)
	end
end

function CutThrough.release(layer: Frame, source: number?)
	tips.take(layer, source)
end

function CutThrough.clear(layer: Frame, source: number?)
	tips.take(layer, source)
end

return CutThrough
