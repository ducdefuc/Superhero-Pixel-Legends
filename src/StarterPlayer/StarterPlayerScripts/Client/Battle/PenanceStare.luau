--!strict
-- The first hit is the stare. Chains fan out from that spot even if
-- the marked enemy falls. The others take the lashes only.
local FX = require(script.Parent.FighterScene)
local SkinLooks = require(script.Parent.SkinLooks)
local PenanceStare = {}

-- Short linked segments follow a bowed path. The bow pulls straight as
-- the end catches its target, keeping the links at their native scale.
local function lash(layer: Frame, p: { [string]: FX.Piece }, from: UDim2, to: UDim2, at: number, bend: number)
	local count = math.clamp(math.ceil(FX.length(layer, from, to) / p.chain.size.X.Scale), 2, 8)
	FX.after(layer, at - 0.25, function()
		local links: { ImageLabel } = {}
		for _ = 1, count do
			local link = FX.image("Link", p.chain, 3, layer)
			FX.fade(link, 0.19, 0.34)
			table.insert(links, link)
		end
		local tip = FX.image("ChainFlame", p.flame, 4, layer)
		FX.fade(tip, 0.14, 0.26)
		FX.travel(layer, 0.25, function(t)
			local prev = from
			for j, link in links do
				local u = j / count
				local nextPoint = FX.lerp(from, to, t * u)
					+ UDim2.fromScale(0, math.sin(u * math.pi) * bend * math.sin(math.pi * t))
				link.Position = FX.lerp(prev, nextPoint, 0.5)
				link.Rotation = FX.angle(layer, prev, nextPoint)
				link.Size = UDim2.fromScale(FX.length(layer, prev, nextPoint) * 1.06, p.chain.size.Y.Scale)
				prev = nextPoint
			end
			tip.Position = prev
		end)
	end)
end

function PenanceStare.play(scene: FX.Scene)
	local p = scene.pieces
	local sky = FX.holder(scene.groundLayer, "Penance", 2.57)
	local layer = FX.holder(scene.effectLayer, "PenanceStare", 2.57)
	scene.holdPose(1.95)
	local tint = FX.shade(sky, SkinLooks.wash(scene, Color3.fromRGB(57, 9, 3)))
	FX.tween(tint, 0.34, { BackgroundTransparency = 0.25 })
	FX.tweenLater(1.63, tint, 0.64, { BackgroundTransparency = 1 })
	local first = scene.hits[1]
	local mark = first.spot.center
	local gaze = scene.onHero(SkinLooks.point(scene, "gaze", Vector2.new(-0.044, 0.625)))
	local hand = scene.onHero(SkinLooks.point(scene, "hand", Vector2.new(0.47, 0.59)))
	local seal = FX.image("Sigil", p.sigil, 2, sky)
	seal.Position = mark
	FX.tween(seal, 1.52, { Rotation = 180 }, Enum.EasingStyle.Linear)
	FX.grow(seal, 0.05, 1.48, 0.54)
	FX.fade(seal, 0.45, 1.04)
	local eye = FX.image("PenanceEye", p.eye, 5, layer)
	eye.Position = gaze
	FX.grow(eye, 0.24, 0.8, 0.27)
	local above = mark - UDim2.fromScale(0, first.spot.height * 0.58)
	FX.tween(eye, 0.38, { Position = above }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.21)
	FX.tweenLater(0.57, eye, 0.23, { Position = mark }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	FX.fade(eye, 0.14, 0.79)
	FX.pop(layer, "Lash", p.lash, hand, 0.44, { time = 0.57 })
	lash(layer, p, hand, mark, 0.81, -0.19)
	FX.pop(layer, "Judgment", p.spark, mark, 0.79, { to = 2.15, time = 0.53, zIndex = 6 })
	FX.after(layer, 0.81, function()
		scene.impact(mark)
		first.land()
	end)
	local gap = math.min(0.118, 0.46 / math.max(1, #scene.hits - 2))
	for i, hit in scene.hits do
		local at = if i == 1 then 0.81 else 1.18 + (i - 2) * gap
		if i > 1 then
			lash(layer, p, mark, hit.spot.center, at, if i % 2 == 0 then -0.1 else 0.084)
			FX.after(layer, at, hit.land)
			FX.pop(layer, "Spark", p.spark, hit.spot.center, at, { time = 0.38, zIndex = 5 })
		end
		FX.pop(sky, "Scorch", p.ground, hit.spot.feet, at, { time = 0.87, zIndex = 3 })
		FX.rise(
			layer,
			"Hellfire",
			p.fire,
			hit.spot.feet,
			at,
			{ rise = 0.12, hold = 0.14, sink = 0.39 },
			2,
			if i == 1 then 1.44 else 0.72
		)
	end
end
return PenanceStare
