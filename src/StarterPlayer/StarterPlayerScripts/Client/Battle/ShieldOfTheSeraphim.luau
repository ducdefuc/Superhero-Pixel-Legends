--!strict
-- The seals on Wung's hands open a gate. Its rim expands over the living
-- formation, and the light returns through each hero as the ward takes hold.
local FighterScene = require(script.Parent.FighterScene)
local BattleLayout = require(script.Parent.BattleLayout)

local ShieldOfTheSeraphim = { noHits = true }
local WARD_AT = 0.81

function ShieldOfTheSeraphim.play(scene: FighterScene.Scene)
	local pieces = scene.pieces
	local team = FighterScene.living(scene)
	local holder = FighterScene.holder(scene.effectLayer, "ShieldOfTheSeraphim", 2.3)
	local ground = FighterScene.holder(scene.groundLayer, "SeraphimGate", 2.3)
	local hero = scene.hero
	scene.holdPose(1.48)
	for i, offset in { Vector2.new(-0.39, 0.83), Vector2.new(0.42, 0.60) } do
		local seal = FighterScene.image("HandSeal", pieces.seal, 4, holder)
		seal.ImageTransparency = 0.18
		seal.Position = FighterScene.fromFeet(hero.feet, hero.height, offset)
		FighterScene.grow(seal, 0.08, 1, 0.26, Enum.EasingStyle.Back)
		FighterScene.tween(seal, 0.7, { Rotation = if i == 1 then 160 else -160 })
		FighterScene.fade(seal, 0.22, 0.52)
	end
	local gate = FighterScene.image("Gate", pieces.gate, 2, holder)
	gate.Position = FighterScene.fromFeet(hero.feet, hero.height, Vector2.new(0.5, 0.58))
	local scale = FighterScene.grow(gate, 0.01, 1, 0.34)
	FighterScene.tween(gate, 0.52, { Rotation = -42 })
	FighterScene.tweenLater(0.41, scale, 0.32, { Scale = 0.05 })
	FighterScene.fade(gate, 0.22, 0.51)

	-- Span the living team, including formations with two rows.
	local left, right, bottom, top = 1, 0, 0, 1
	for _, spot in team do
		local margin = spot.height * 0.9 / BattleLayout.ASPECT
		left = math.min(left, spot.feet.X.Scale - margin)
		right = math.max(right, spot.feet.X.Scale + margin)
		top = math.min(top, spot.feet.Y.Scale - spot.height * 1.25)
		bottom = math.max(bottom, spot.feet.Y.Scale)
	end
	local base = UDim2.fromScale((left + right) / 2, bottom)
	local width = right - left
	FighterScene.after(ground, 0.32, function()
		local ring = FighterScene.image("WardCircle", pieces.ring, 1, ground)
		ring.Position = base
		ring.Size = UDim2.fromScale(width * 1.04, hero.height * 0.43)
		FighterScene.grow(ring, 0.05, 1, 0.41, Enum.EasingStyle.Back)
		FighterScene.fade(ring, 0.42, 1.08)
	end)
	-- Only the ring sits on the floor. The front of the dome is clearest
	-- across the team and brightest along the rim at their feet.
	FighterScene.after(holder, 0.32, function()
		local dome = FighterScene.image("TeamDome", pieces.dome, 1, holder)
		dome.AnchorPoint = Vector2.new(0.5, 1)
		dome.Position = base
		dome.ImageTransparency = 0.27
		local glass = Instance.new("UIGradient")
		glass.Rotation = 90
		glass.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.15, 0.64),
			NumberSequenceKeypoint.new(0.65, 0.5),
			NumberSequenceKeypoint.new(0.9, 0.38),
			NumberSequenceKeypoint.new(1, 0),
		})
		glass.Parent = dome
		dome.Size = UDim2.fromScale(width, 0)
		FighterScene.tween(dome, WARD_AT - 0.32, { Size = UDim2.fromScale(width, bottom - top) }, Enum.EasingStyle.Back)
		FighterScene.fade(dome, 0.56, 0.94)
	end)
	FighterScene.after(holder, WARD_AT, function()
		scene.heal()
		scene.impact(FighterScene.middle(team))
	end)
	for _, spot in team do
		FighterScene.rise(
			holder,
			"HealingLight",
			pieces.heal,
			spot.feet,
			WARD_AT - 0.12,
			{ rise = 0.18, hold = 0.38, sink = 0.25 },
			3,
			1.48
		)
		for i = 1, 3 do
			local offset = Vector2.new((i - 2) * 0.34, if i == 2 then 0.62 else 0.28)
			FighterScene.after(holder, WARD_AT + (i - 1) * 0.12, function()
				local star = FighterScene.image("HealSpark", pieces.star, 5, holder)
				star.Position = FighterScene.on(spot, offset)
				FighterScene.grow(star, 0.1, 0.84, 0.18, Enum.EasingStyle.Back)
				FighterScene.tween(
					star,
					0.56,
					{ Rotation = 100, Position = FighterScene.on(spot, offset + Vector2.new(0.04, 0.51)) }
				)
				FighterScene.fade(star, 0.34, 0.23)
			end)
		end
	end
end
return ShieldOfTheSeraphim
