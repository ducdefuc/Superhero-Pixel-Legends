--!strict
-- Dormama's Dark Dimension Gate (docs/ORIGIN_BOSS.md): a rift tears open in front of him, widens to
-- the dark oval, then to the full portal with the fire swirl turning in it. The portal spews the
-- long dark-flame stream over the squad, and a crystal flame pillar bursts up under each hero, front
-- to back: that's where his hit lands (and the Burn it gives). Past half HP (The Realm Spills
-- Over) the wash is darker, the pillars are taller and a small flame stays at each hero's feet.

local FX = require(script.Parent.Parent.FighterScene)
local BossKit = require(script.Parent.BossKit)

local DarkDimensionGate = {}

local xy = UDim2.fromScale
local linear = Enum.EasingStyle.Linear

local LIFE = 2.4
local VOID = Color3.fromRGB(26, 6, 38)
local VIOLET = Color3.fromRGB(196, 86, 255)
local GOLD = Color3.fromRGB(255, 196, 64)
local EMBER = Color3.fromRGB(255, 120, 32)
local WHITE = Color3.new(1, 1, 1)

-- The portal's height, in canvas heights.
local GATE = 0.25
-- The stream's thickness.
local STREAM = 0.15
-- When the stream leaves the portal, and how long it takes to cross the squad.
local STREAM_AT = 0.7
local STREAM_TIME = 0.3
-- When the first pillar bursts, and the gap to the next.
local PILLAR_AT = 1.02
local PILLAR_GAP = 0.08

function DarkDimensionGate.play(scene: FX.Scene, cast: BossKit.Cast)
	local pieces = scene.pieces
	local sky = FX.holder(scene.groundLayer, "DarkDimensionSky", LIFE)
	local front = FX.holder(scene.effectLayer, "DarkDimensionGate", LIFE)
	scene.holdPose(1.6)
	BossKit.wash(sky, VOID, if cast.awakened then 0.82 else 0.68, 1.55)

	local y, frontX, backX = BossKit.line(scene)
	local hand = scene.heroFront
	-- Between his hand and the squad, at the height between his chest and theirs.
	local gate = xy(math.max(hand.X.Scale - 0.08, frontX + 0.07), (hand.Y.Scale + y) / 2)
	local tip = xy(backX - 0.1, y)

	-- The gate opens: the crack, the dark oval, the portal, and the swirl turning in it.
	BossKit.hold(front, "Rift", BossKit.sized(pieces.rift, GATE * 0.7), gate, 0, 0.3, { from = 0.2, out = 0.1 })
	BossKit.hold(front, "Oval", BossKit.sized(pieces.oval, GATE * 0.88), gate, 0.2, 0.3, { from = 0.25, out = 0.12 })
	BossKit.hold(front, "Portal", BossKit.sized(pieces.portal, GATE), gate, 0.36, 1.3, {
		from = 0.55,
		spin = 30,
		out = 0.26,
		zIndex = 2,
	})
	BossKit.hold(front, "Swirl", BossKit.sized(pieces.swirl, GATE * 0.86), gate, 0.5, 1.12, {
		from = 0.2,
		spin = -560,
		out = 0.26,
	})
	FX.after(front, 0.5, function()
		BossKit.burst(front, gate, 0.17, { VIOLET, WHITE, VIOLET }, 14)
	end)
	BossKit.embers(front, gate, Vector2.new(0.09, 0.12), 14, { VIOLET, GOLD, EMBER }, 0.4)

	-- The stream grows out of the portal to past the back hero, then thins away.
	local stream = pieces.stream
	FX.after(front, STREAM_AT, function()
		local piece = BossKit.sized(stream, STREAM)
		local length = FX.length(front, gate, tip)
		local label = FX.image("Stream", piece, 4, front)
		label.Rotation = FX.angle(front, gate, tip)
		label.Position = gate
		label.Size = xy(0, STREAM)
		FX.tween(label, STREAM_TIME, { Position = FX.lerp(gate, tip, 0.5), Size = xy(length, STREAM) }, linear)
		FX.tweenLater(STREAM_TIME + 0.34, label, 0.24, { Size = xy(length, 0), ImageTransparency = 1 })
	end)
	BossKit.embers(
		front,
		FX.lerp(gate, tip, 0.5),
		Vector2.new(math.abs(gate.X.Scale - tip.X.Scale) * 0.85, 0.06),
		18,
		{ VIOLET, GOLD, EMBER },
		STREAM_AT + 0.12
	)

	-- A pillar under each hero, front to back, as the stream passes over them.
	local order = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].center.X.Scale > scene.targets[b].center.X.Scale
	end)
	local tall = if cast.awakened then 1.2 else 0.95
	for place, index in order do
		local spot = scene.targets[index]
		local last = place == #order
		local at = PILLAR_AT + (place - 1) * PILLAR_GAP
		FX.rise(
			front,
			"Pillar",
			BossKit.sized(pieces.pillar, spot.height * tall),
			spot.feet + xy(0, 0.012),
			at,
			{ rise = 0.13, hold = 0.3, sink = 0.2 },
			5
		)
		FX.after(front, at + 0.07, function()
			for _, hit in FX.hitsOn(scene, index) do
				hit.land()
			end
			BossKit.burst(front, spot.center, if last then 0.2 else 0.13, { GOLD, VIOLET, WHITE }, 10)
			if last then
				scene.impact(FX.middle(scene.targets))
			end
		end)
		if cast.awakened then
			FX.pop(front, "Flame", BossKit.sized(pieces.flame, spot.height * 0.42), spot.feet, at + 0.4, {
				from = 0.3,
				time = 0.8,
				anchor = Vector2.new(0.5, 1),
				zIndex = 4,
			})
		end
	end
	-- Lands anything still waiting (a hero who fell before the cast reached him).
	FX.after(front, PILLAR_AT + #order * PILLAR_GAP + 0.2, function()
		FX.landAll(scene)
	end)
	-- Also shows heals that heroes' passives gave during the cast.
	FX.after(front, 1.7, scene.heal)
end

return DarkDimensionGate
