--!strict
-- Mister Wicked sends a strand to each fighter. The two halves of the
-- octagon close on the growing helix, then each curse goes off in turn.
local FX = require(script.Parent.Parent.FighterScene)
local Kit = require(script.Parent.BossKit)

local GenomeRewrite = {}
local xy = UDim2.fromScale
local center = xy(0.5, 0.5)
local colors = { Color3.fromRGB(253, 21, 53), Color3.fromRGB(255, 190, 207), Color3.fromRGB(205, 59, 255) }
local LIFE = 2.45

local function trap(layer: Frame, p: { [string]: FX.Piece }, height: number)
	local strand = FX.image("Strand", Kit.sized(p.helixSmall, height * 0.28), 2, layer)
	strand.AnchorPoint = Vector2.new(0.5, 1)
	strand.Position = center + xy(0, height * 0.5)
	FX.tween(strand, 0.42, { Size = Kit.sized(p.helixLarge, height).size }, Enum.EasingStyle.Linear)
	FX.after(layer, 0.12, function()
		strand.Image = p.helix.image
	end)
	FX.after(layer, 0.25, function()
		strand.Image = p.helixLarge.image
	end)
	for side = -1, 1, 2 do
		local art = if side < 0 then p.octTop else p.octBottom
		local half = FX.image("Clasp", Kit.sized(art, height * 0.43), 3, layer)
		half.AnchorPoint = Vector2.new(0.5, if side < 0 then 1 else 0)
		half.Position = center + xy(0, side * height * 0.39)
		half.ImageTransparency = 1
		FX.tweenLater(
			0.2,
			half,
			0.24,
			{ Position = center, ImageTransparency = 0 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		FX.after(layer, 0.45, function()
			half:Destroy()
		end)
	end
	FX.after(layer, 0.45, function()
		strand:Destroy()
		local seal = FX.image("LockedHelix", Kit.sized(p.octHelix, height), 4, layer)
		seal.Position = center
		FX.grow(seal, 1.18, 1, 0.12)
		FX.tweenLater(0.16, seal, 0.12, { Size = xy(seal.Size.X.Scale * 0.28, height * 1.12) })
	end)
end

function GenomeRewrite.play(scene: FX.Scene, cast: Kit.Cast)
	local p = scene.pieces
	local sky = FX.holder(scene.groundLayer, "GenomeSky", LIFE)
	local front = FX.holder(scene.effectLayer, "GenomeRewrite", LIFE)
	scene.holdPose(1.5)
	Kit.wash(sky, Color3.fromRGB(30, 0, 20), 0.83, 1.74)
	local hands = { scene.onHero(Vector2.new(-0.45, 0.75)), scene.onHero(Vector2.new(0.45, 0.75)) }
	for i, hand in hands do
		Kit.hold(front, "Gene", Kit.sized(p.burst, 0.11), hand, 0, 0.55, { from = 0.1 })
		Kit.embers(front, hand, Vector2.new(0.06, 0.05), 8, colors, 0)
		if cast.awakened then
			local strand = FX.image("CloneStrand", Kit.sized(p.helixLarge, 0.47), 2, sky)
			strand.Position = hand
			strand.Rotation = if i == 1 then -22 else 22
			FX.grow(strand, 0.05, 1, 0.45)
			FX.tween(strand, 0.84, { Position = hand - xy(0, 0.14), Rotation = -strand.Rotation })
			FX.fade(strand, 0.45, 0.54)
		end
	end

	for i, hit in scene.hits do
		local spot = hit.spot
		local hand = hands[(i - 1) % 2 + 1]
		local launch = 0.17 + 0.11 * (i - 1)
		local arrive = launch + 0.36
		local height = math.clamp(spot.height * 1.38, 0.19, 0.26)
		FX.after(front, launch, function()
			local seed = FX.image("Seed", Kit.sized(p.helixSmall, 0.1), 5, front)
			FX.travel(front, 0.36, function(u)
				local feet = Kit.center(spot) + xy(0, spot.height * 0.5)
				seed.Position = FX.lerp(hand, feet, u) - xy(0, math.sin(u * math.pi) * (0.13 + 0.04 * (i % 2)))
				seed.Rotation = -360 * u
				if u >= 1 then
					seed:Destroy()
				end
			end)
		end)
		FX.after(front, arrive, function()
			local carrier = Kit.follow(front, spot, 0.74)
			trap(carrier, p, height)
			FX.after(carrier, 0.74, function()
				local pos = Kit.center(spot)
				carrier:Destroy()
				FX.pop(
					front,
					"Curse",
					Kit.sized(p.burst, height * 1.34),
					pos,
					0,
					{ from = 0.3, time = 0.42, zIndex = 6 }
				)
				Kit.burst(front, pos, height * 0.9, colors, 13)
				hit.land()
				if i == #scene.hits then
					scene.impact(pos)
					scene.heal()
				end
			end)
		end)
	end
end

return GenomeRewrite
