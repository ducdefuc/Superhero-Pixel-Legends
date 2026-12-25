--!strict
-- Ms. Wonder's Go Big: she shouts, and a tiny fist of light shows up over the enemies. Every hit her
-- team lands makes it a size bigger (the battle's "Swell"), until it comes down ("Blast") and the
-- crystals burst out of the ground.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local GoBig = { noHits = true, onScreen = true, impactLater = true }

local FEET = Vector2.new(0.5, 1)
-- It has all its hits at this count (BattleSim's swell: 3x in steps of 0.2x).
local FULL = 15
local DROP = 0.1
-- How far over their heads it hangs, in canvas heights from her middle.
local HIGH = 0.31
-- It's gone by then even if the battle never says so.
local LONGEST = 24

type Fist = { holder: Frame, art: ImageLabel, scale: UIScale, at: UDim2, size: number }

local fists: SceneKeeper.Keeper<Fist> = SceneKeeper.new()

-- The picture for so many hits, and its scale. Each picture takes over near the last one's size.
local function look(p: { [string]: FX.Piece }, count: number): (FX.Piece?, number)
	if count < 4 then
		return p.tiny, 0.9 + 0.17 * count
	elseif count < 8 then
		return p.small, 1.1 + 0.16 * (count - 4)
	end
	return p.fist, 0.72 + 0.075 * (math.min(count, FULL) - 8)
end

local function raise(layer: Frame, source: number, p: { [string]: FX.Piece }, at: UDim2): Fist?
	for _, old in fists.take(layer, source) do
		old.holder:Destroy()
	end
	local piece, size = look(p, 0)
	if piece == nil then
		return nil
	end
	local holder = FX.holder(layer, "GoBigFist", LONGEST)
	local art = FX.image("Fist", piece, 6, holder)
	art.Position = at
	local fist = {
		holder = holder,
		art = art,
		scale = FX.grow(art, 0.1, size, 0.2, Enum.EasingStyle.Back),
		at = at,
		size = size,
	}
	fists.keep(layer, source, fist)
	local info = SceneClock.tweenInfo(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(art, info, { Position = at - UDim2.fromScale(0, 0.022) }):Play()
	return fist
end

function GoBig.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "GoBig", 1.6)
	scene.holdPose(1.2)
	local enemies = scene.screenEnemies or {}
	local over = FX.middle(enemies)
	local at =
		UDim2.fromScale(if #enemies > 0 then math.min(over.X.Scale, 0.82) else 0.7, scene.hero.center.Y.Scale - HIGH)
	local hands = scene.onHero(Vector2.new(0, 1.12))
	FX.pop(h, "Shout", p.star, hands, 0.05, { from = 0.2, to = 0.8, time = 0.32 })
	FX.pop(h, "Bits", p.bits, hands, 0.1, { from = 0.4, to = 1.3, time = 0.45 })
	FX.throw(h, "Spark", p.bits, hands, at, 0.22, 0.14, function()
		FX.pop(h, "Here", p.star, at, 0, { from = 0.2, to = 0.75, time = 0.3 })
		raise(scene.effectLayer, scene.source or 0, p, at)
	end, 240)
end

-- The battle's word on the fist: one hit bigger, or down on `context.spots`.
function GoBig.update(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local fist = fists.get(layer, context.source)
	if context.stage == "Swell" then
		if fist == nil or fist.holder.Parent == nil then
			-- The cast wasn't on this screen.
			local spot = context.spots[1] or context.hero
			fist = raise(
				layer,
				context.source,
				p,
				UDim2.fromScale(spot.center.X.Scale, context.hero.center.Y.Scale - HIGH)
			)
		end
		if fist == nil then
			return
		end
		local piece, size = look(p, context.count or 1)
		if piece then
			fist.art.Image = piece.image
			fist.art.Size = piece.size
			fist.scale.Scale = size * 1.18
			FX.tween(fist.scale, 0.14, { Scale = size }, Enum.EasingStyle.Back)
			fist.size = size
		end
		FX.pop(fist.holder, "Swell", p.star, fist.at, 0, {
			from = 0.3,
			to = 0.5 + 0.06 * (context.count or 1),
			time = 0.2,
			zIndex = 5,
		})
		return
	end

	-- Down it comes, as big as it got.
	local size = 0.75
	local from = UDim2.fromScale(FX.middle(context.spots).X.Scale, context.hero.center.Y.Scale - HIGH)
	for _, old in fists.take(layer, context.source) do
		if old.holder.Parent then
			from = old.at
			local width = old.art.Size.X.Scale * old.size
			size = if p.fist then math.clamp(width / p.fist.size.X.Scale, 0.45, 1.25) else size
			old.holder:Destroy()
		end
	end
	if #context.spots == 0 then
		return
	end
	local h = FX.holder(layer, "GoBigSlam", 1.6)
	local g = FX.holder(ground, "GoBigGround", 1.6)
	local x, y = 0, 0
	for _, spot in context.spots do
		x += spot.feet.X.Scale / #context.spots
		y += spot.feet.Y.Scale / #context.spots
	end
	local under = UDim2.fromScale(x, y)
	local fall = p.fall
	if fall then
		local art = FX.image("Fall", fall, 7, h)
		art.AnchorPoint = FEET
		FX.grow(art, size, size, 0.01)
		art.Position = UDim2.fromScale(from.X.Scale, from.Y.Scale + 0.1)
		FX.tween(art, DROP, { Position = under }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.after(h, DROP, function()
			art:Destroy()
		end)
	end
	FX.after(h, DROP, function()
		context.impact(under - UDim2.fromScale(0, 0.1))
	end)
	FX.pop(g, "Fan", p.fan, under, DROP, { anchor = FEET, from = 0.3, to = 1.5 * size + 0.4, time = 0.8 })
	FX.pop(h, "Crystals", p.crystals, under, DROP, {
		anchor = FEET,
		from = 0.5,
		to = 0.35 + 0.85 * size,
		time = 0.8,
		zIndex = 6,
	})
	for i, spot in context.spots do
		FX.pop(h, "Spikes", if i % 2 == 0 then p.bloom else p.spikes, spot.feet, DROP + 0.03 * i, {
			anchor = FEET,
			from = 0.2,
			to = 0.45 + 0.4 * size,
			time = 0.7,
			zIndex = 7,
		})
	end
	FX.pop(
		h,
		"Bits",
		p.bits,
		under - UDim2.fromScale(0, 0.16),
		DROP + 0.05,
		{ from = 0.5, to = 2.2, time = 0.6, zIndex = 8 }
	)
	FX.pop(h, "Crumble", p.crumble, under - UDim2.fromScale(0, 0.1), DROP + 0.6, { from = 0.9, to = size, time = 0.5 })
end

-- The fight is over: the fist falls apart. (After a wave it waits for the next.)
function GoBig.release(layer: Frame, source: number?)
	for _, fist in fists.take(layer, source) do
		if fist.holder.Parent then
			FX.tween(fist.scale, 0.4, { Scale = fist.size * 0.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.tween(fist.art, 0.4, { Rotation = 50 })
			FX.fade(fist.art, 0.3, 0.1)
			SceneClock.delay(0.45, fist.holder.Destroy, fist.holder)
		end
	end
end

function GoBig.clear(layer: Frame)
	for _, fist in fists.take(layer) do
		fist.holder:Destroy()
	end
end

return GoBig
