--!strict
-- The first volley hits each hero exactly once. If anyone survives the
-- server can send one more hit, aimed at the hero with the most HP left.
local FX = require(script.Parent.Parent.FighterScene)
local Kit = require(script.Parent.BossKit)
local ASPECT = require(script.Parent.Parent.BattleLayout).ASPECT
local RainOfGungnir = {}
local xy = UDim2.fromScale
local GOLD = Color3.fromRGB(255, 185, 31)
local colors = { GOLD, Color3.fromRGB(255, 236, 117), Color3.new(1, 1, 1) }
local LIFE = 2.78

-- Both spear images point down. Drive the tip along the flight path so
-- the spearhead, rather than the center of the image, makes contact.
local function plunge(front: Frame, hit: FX.Hit, art: FX.Piece, start: UDim2, time: number, onHit: (UDim2) -> ())
	local shaft = FX.image("Spear", art, 4, front)
	local length = art.size.Y.Scale * 0.47
	FX.travel(front, time, function(u)
		local dest = Kit.center(hit.spot)
		local tip = FX.lerp(start, dest, u * u)
		local angle = FX.angle(front, start, dest)
		local r = math.rad(angle)
		shaft.Rotation = angle - 90
		shaft.Position = tip - xy(length * math.cos(r) / ASPECT, length * math.sin(r))
		if u >= 1 then
			hit.land()
			onHit(dest)
			FX.fade(shaft, 0.12, 0.055)
		end
	end)
end

function RainOfGungnir.play(scene: FX.Scene, cast: Kit.Cast)
	local p = scene.pieces
	local sky = FX.holder(scene.groundLayer, "AsgardSky", LIFE)
	local front = FX.holder(scene.effectLayer, "RainOfGungnir", LIFE)
	scene.holdPose(1.7)
	Kit.wash(sky, Color3.fromRGB(21, 8, 36), 0.83, 1.98)
	local hand = scene.onHero(Vector2.new(-0.15, 1.05))
	local mid = FX.middle(scene.targets)
	local gate = xy(mid.X.Scale + 0.052, 0.32)
	local rune = FX.image("GungnirRune", Kit.sized(p.runeCircle, 0.47), 2, sky)
	rune.Position = hand
	FX.grow(rune, 0.06, 1, 0.49, Enum.EasingStyle.Back)
	FX.tween(rune, 0.46, { Position = gate })
	FX.tween(rune, 1.9, { Rotation = 215 }, Enum.EasingStyle.Linear)
	FX.fade(rune, 0.36, 1.4)
	if cast.awakened then
		Kit.hold(sky, "OuterRune", Kit.sized(p.runeCircle, 0.6), gate, 0.28, 1.57, { from = 0.52, spin = -138 })
	end
	Kit.embers(sky, gate, Vector2.new(0.31, 0.18), 28, colors, 0.24)
	Kit.burst(front, hand, 0.13, colors, 11)
	Kit.hold(
		front,
		"SpearFan",
		Kit.sized(p.spearFan, 0.255),
		gate + xy(0, 0.036),
		0.39,
		0.52,
		{ from = 0.08, out = 0.14 }
	)

	local count = scene.openingHits
	local finisher = scene.hits[count + 1]
	for i = 1, count do
		local hit = scene.hits[i]
		local x = (0.5 - (i - 0.5) / count) * 0.24
		local start = gate + xy(x, 0.035)
		FX.after(front, 0.67 + 0.089 * (i - 1), function()
			plunge(front, hit, Kit.sized(p.spear, 0.225), start, 0.238, function(pos)
				Kit.burst(front, pos, 0.14, colors, 10)
				FX.pop(front, "SpearFlash", Kit.sized(p.pillar, 0.21), pos + xy(0, hit.spot.height / 2), 0, {
					anchor = Vector2.new(0.5, 1),
					time = 0.29,
					from = 0.2,
				})
				if not finisher and i == count then
					scene.impact(pos)
				end
			end)
		end)
	end
	if finisher then
		-- The rune contracts to a single mark over the chosen fighter. The great spear lands by 1.48 s,
		-- inside the server's 1.5 s ULTIMATE_GAP (it landed at 1.73 before 2026-12-16, after the next
		-- cut-in could start).
		FX.after(front, 1.0, function()
			local mark = Kit.center(finisher.spot) - xy(0, 0.31)
			FX.tween(rune, 0.2, { Position = mark, Size = Kit.sized(p.runeCircle, 0.28).size })
			local lock = Kit.follow(front, finisher.spot, 1.01)
			Kit.hold(lock, "Sentence", Kit.sized(p.runeCircle, 0.17), xy(0.5, 0.5), 0, 0.62, { spin = -120 })
			Kit.burst(front, mark, 0.19, colors, 16)
		end)
		FX.after(front, 1.18, function()
			local start = Kit.center(finisher.spot) - xy(0, 0.36)
			local height = if cast.awakened then 0.52 else 0.43
			plunge(front, finisher, Kit.sized(p.greatSpear, height), start, 0.3, function(pos)
				local feet = pos + xy(0, finisher.spot.height / 2)
				FX.pop(
					front,
					"Gungnir",
					Kit.sized(p.slam, height),
					feet,
					0,
					{ anchor = Vector2.new(0.5, 1), from = 0.82, time = 0.46, zIndex = 5 }
				)
				FX.rise(
					front,
					"SunPillar",
					Kit.sized(p.pillar, height * 1.16),
					feet,
					0.07,
					{ rise = 0.09, hold = 0.14, sink = 0.29 },
					6
				)
				Kit.burst(front, pos, 0.32, colors, 22)
				Kit.embers(front, pos, Vector2.new(0.16, 0.16), 14, colors, 0)
				scene.impact(pos)
			end)
		end)
	end
	FX.after(front, if finisher then 1.83 else 1.27, scene.heal)
end
return RainOfGungnir
