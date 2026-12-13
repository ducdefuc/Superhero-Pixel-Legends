--!strict
-- Enigma projects a glitched orb. Four drones fan out above the team and
-- fire in server order. Smoke spreads even to enemies the beams missed.
local FighterScene = require(script.Parent.FighterScene)
local BattleLayout = require(script.Parent.BattleLayout)

local FishbowlDrones = {}
local FIRST_SHOT = 0.68
local GAP = 0.17

-- Stepped edges and two bands of colour keep the haze in the sprite grid.
local function smoke(holder: Frame, spot: FighterScene.Spot)
	for i = -1, 1 do
		local offset = Vector2.new(i * 0.31, 0.12)
		local puff = Instance.new("CanvasGroup")
		puff.Name = "Smoke"
		puff.BackgroundTransparency = 1
		puff.AnchorPoint = Vector2.new(0.5, 0.5)
		puff.Position = FighterScene.on(spot, offset)
		puff.Size = UDim2.fromScale(0.8 * spot.height / BattleLayout.ASPECT, 0.58 * spot.height)
		puff.GroupTransparency = 0.32
		puff.Parent = holder
		for j, width in { 0.44, 0.78, 1, 1, 0.82, 0.52 } do
			local row = Instance.new("Frame")
			row.BorderSizePixel = 0
			row.BackgroundColor3 = if j < 3 then Color3.fromRGB(90, 230, 146) else Color3.fromRGB(19, 139, 92)
			row.Position = UDim2.fromScale((1 - width) / 2, (j - 1) / 6)
			row.Size = UDim2.new(width, 0, 1 / 6, 1)
			row.Parent = puff
		end
		FighterScene.grow(puff, 0.23, 1, 0.27)
		FighterScene.tween(
			puff,
			0.84,
			{ Position = FighterScene.on(spot, Vector2.new(i * 0.52, if i == 0 then 0.88 else 0.56)) }
		)
		FighterScene.tweenLater(0.22, puff, 0.61, { GroupTransparency = 1 })
	end
end

function FishbowlDrones.play(scene: FighterScene.Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "FishbowlDrones", 2.6)
	-- Keep the projection above the HP bar even in the lower row.
	local origin =
		UDim2.fromScale(scene.hero.feet.X.Scale, math.min(0.395, scene.hero.feet.Y.Scale - scene.hero.height * 1.79))
	local finale = FIRST_SHOT + GAP * (#scene.hits - 1)
	scene.holdPose(finale + 0.38)
	local orb = FighterScene.image("Illusion", pieces.orb, 4, holder)
	orb.Position = origin
	local scale = FighterScene.grow(orb, 0.05, 0.86, 0.29, Enum.EasingStyle.Back)
	for _, at in { 0.22, 0.42, finale } do
		FighterScene.after(holder, at, function()
			orb.Image = pieces.glitch.image
		end)
		FighterScene.after(holder, at + 0.075, function()
			orb.Image = pieces.orb.image
		end)
	end
	FighterScene.tweenLater(finale + 0.09, scale, 0.24, { Scale = 0.01 })
	FighterScene.fade(orb, 0.2, finale + 0.1)
	for index, hit in scene.hits do
		local at = FIRST_SHOT + (index - 1) * GAP
		local launch = 0.15 + index * 0.055
		local x = math.clamp(
			origin.X.Scale + 0.06 + (index - 1) * 0.084,
			0.12,
			math.min(0.78, math.max(0.12 + (#scene.hits - 1) * 0.077, scene.enemyFront - 0.055))
				- (#scene.hits - index) * 0.077
		)
		local perch = UDim2.fromScale(x, if index % 2 == 0 then 0.35 else 0.425)
		FighterScene.after(holder, launch, function()
			local drone = FighterScene.image("Drone", pieces.drone, 3, holder)
			drone.Position = origin
			FighterScene.grow(drone, 0.08, 1, 0.2)
			FighterScene.tween(drone, at - launch - 0.06, { Position = perch }, Enum.EasingStyle.Back)
			FighterScene.after(holder, at - launch, function()
				local to = hit.spot.center
				drone.Rotation = FighterScene.angle(holder, perch, to)
				drone.Image = pieces.firing.image
				local beam = FighterScene.stretch(holder, "DroneBeam", pieces.beam, perch, to, 0.36, 2)
				FighterScene.fade(beam, 0.14, 0.08)
				hit.land()
				if index == #scene.hits then
					scene.impact(to)
				end
				FighterScene.tweenLater(
					0.11,
					drone,
					0.32,
					{ Position = perch - UDim2.fromScale(0.04, 0.09), ImageTransparency = 1 }
				)
			end)
		end)
		FighterScene.pop(
			holder,
			"BeamImpact",
			pieces.burst,
			hit.spot.center,
			at,
			{ from = 0.25, to = 1.15, time = 0.36, zIndex = 5 }
		)
	end
	FighterScene.after(holder, finale - 0.06, function()
		-- Release the queued Weaken icons on enemies that no beam hit.
		scene.heal()
		for _, spot in scene.screenEnemies or scene.targets do
			smoke(holder, spot)
		end
	end)
end
return FishbowlDrones
