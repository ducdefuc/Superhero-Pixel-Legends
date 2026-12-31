--!strict
-- Hellene's Blade Field (designed by Codex, batch 8): she floats up at home, light gathering in her
-- palms, while a fan of blades opens behind her headdress. The fan folds as her forward palm sends
-- a green glint over the team; past it the glint becomes a black sword that turns point-down and
-- plants at the front of the enemy line. A dark seam runs from it under the line, and under each
-- enemy in turn, front to back, a green ring lights and a rank of swords rises out of the floor:
-- that enemy's hit, with a green flash at its shins. The last rank is the tall one, with the ring
-- flared wide and the impact. Then the light gutters, the ranks sink back to front, the sword folds
-- into a glint and she comes down.
-- Pieces: glint, fan, sword, seam, footRing, rank, highRank, flash.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SkinLooks = require(script.Parent.SkinLooks)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- Her palms and crown in her ultimate pose (her widths across, heights up).
local BACK_HAND = Vector2.new(-0.5, 0.65)
local FRONT_HAND = Vector2.new(0.45, 0.66)
local CROWN = Vector2.new(0, 0.95)
-- How high she floats (her heights), and when the glint leaves her palm, turns into the sword
-- and plants it.
local LIFT = 0.12
local RELEASE_TIME = 0.36
local TURN_TIME = 0.56
local PLANT_TIME = 0.7
-- The glint clears the team's heads by this much (hero heights); the sword plants this far in front
-- of the front enemy's feet and drops from this high.
local OVER_TEAM = 0.4
local PLANT_AHEAD = 0.42
local SWORD_DROP = 0.5
-- The hits: the first at FIRST_HIT, then HIT_GAP apart; each rank starts rising RANK_LEAD before.
local FIRST_HIT = 0.84
local HIT_GAP = 0.11
local RANK_LEAD = 0.1
-- The finisher's ring and flash against their pieces' own sizes, and the floor's seams squashed flat.
local FLARE_RING = 1.45 / 1.1
local FINISH_FLASH = 0.78 / 0.54
local SEAM_FLAT = 0.35

local BladeField = {}

-- A point on `spot`, `at` its heights across (forward is plus) and up.
local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

-- A flat piece lying on the floor at `at`, opening from its middle after `delay` and gone at
-- `gone`, `scale` its own size across and `flat` of its height.
local function lay(
	holder: Frame,
	name: string,
	piece: Piece?,
	at: UDim2,
	delay: number,
	gone: number,
	scale: number,
	flat: number,
	transparency: number
)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		local made = FighterScene.image(name, piece, 1, holder)
		made.Position = at
		made.ImageTransparency = transparency
		made.Size = UDim2.fromScale(0, piece.size.Y.Scale * flat * scale)
		FighterScene.tween(made, 0.1, {
			Size = UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * flat * scale),
		}, Enum.EasingStyle.Back)
		FighterScene.tweenLater(gone - delay - 0.2, made, 0.2, { ImageTransparency = 1 })
		SceneClock.delay(gone - delay, made.Destroy, made)
	end)
end

function BladeField.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local home = scene.home()
	local up = UDim2.fromScale(0, -LIFT * height)
	local hands = {
		scene.onHero(SkinLooks.point(scene, "backHand", BACK_HAND)) + up,
		scene.onHero(SkinLooks.point(scene, "frontHand", FRONT_HAND)) + up,
	}
	local palm = hands[2]
	local crown = scene.onHero(SkinLooks.point(scene, "crown", CROWN)) + up

	-- The enemies front to back across the screen.
	local order = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local count = #order
	local lastHit = FIRST_HIT + math.max(0, count - 1) * HIT_GAP
	local closeAt = math.max(1.32, lastHit + 0.18)
	local doneTime = closeAt + 0.53
	local holder = FighterScene.holder(scene.effectLayer, "BladeField", doneTime + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "BladeFieldFloor", doneTime + 0.3)

	-- She floats up at home, holds there through the field and comes down as it sinks.
	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	local frame = flyer.frame
	FighterScene.tween(frame, 0.36, { Position = home + up }, Enum.EasingStyle.Sine)
	FighterScene.after(holder, closeAt, function()
		FighterScene.tween(frame, 0.4, { Position = home }, Enum.EasingStyle.Sine)
	end)
	FighterScene.after(holder, doneTime, function()
		frame:Destroy()
		scene.setHidden(false)
	end)
	SceneClock.delay(doneTime + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)

	-- Light gathers in her palms while the fan of blades opens behind her crown, then folds.
	for _, hand in hands do
		FighterScene.pop(holder, "Palm", pieces.glint, hand, 0.05, { from = 0.3, to = 0.8, time = 0.4, zIndex = 5 })
	end
	local fan = pieces.fan
	if fan then
		FighterScene.after(ground, 0, function()
			local label = FighterScene.image("Fan", fan, 1, ground)
			label.AnchorPoint = Vector2.new(0.5, 0.7)
			label.Position = crown - up
			label.ImageTransparency = 0.1
			label.Size = UDim2.fromScale(fan.size.X.Scale * 0.15, fan.size.Y.Scale * 0.8)
			FighterScene.tween(label, 0.36, { Position = crown, Size = fan.size }, Enum.EasingStyle.Back)
			FighterScene.tweenLater(RELEASE_TIME, label, 0.14, {
				Size = UDim2.fromScale(0, fan.size.Y.Scale * 0.9),
				ImageTransparency = 1,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			SceneClock.delay(RELEASE_TIME + 0.14, label.Destroy, label)
		end)
	end
	if count == 0 then
		return
	end

	-- The glint flies over the team, becomes the sword and plants it at the front of the line.
	local first = scene.targets[order[1]]
	local plant = UDim2.fromScale(first.feet.X.Scale - PLANT_AHEAD * height / ASPECT, first.feet.Y.Scale)
	local top = crown.Y.Scale
	for _, spot in scene.team do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
	end
	local turnAt = plant - UDim2.fromScale(0, SWORD_DROP * height)
	local apex = UDim2.fromScale((palm.X.Scale + turnAt.X.Scale) / 2, top - OVER_TEAM * height)
	local glint = pieces.glint
	if glint then
		FighterScene.after(holder, RELEASE_TIME, function()
			local label = FighterScene.image("Glint", glint, 5, holder)
			label.Position = palm
			label.Size = UDim2.fromScale(glint.size.X.Scale * 0.8, glint.size.Y.Scale * 0.8)
			local half = (TURN_TIME - RELEASE_TIME) / 2
			FighterScene.tween(label, half, { Position = apex }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			FighterScene.tween(label, TURN_TIME - RELEASE_TIME, { Rotation = 360 }, Enum.EasingStyle.Linear)
			FighterScene.tweenLater(
				half,
				label,
				half,
				{ Position = turnAt },
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.In
			)
			SceneClock.delay(TURN_TIME - RELEASE_TIME, label.Destroy, label)
		end)
	end
	local sword = pieces.sword
	local plantedSword: ImageLabel? = nil
	if sword then
		FighterScene.after(ground, TURN_TIME, function()
			local label = FighterScene.image("Sword", sword, 3, ground)
			label.AnchorPoint = Vector2.new(0.5, 0.85)
			label.Position = turnAt
			label.Rotation = 90
			label.Size = UDim2.fromScale(sword.size.X.Scale * 0.5, sword.size.Y.Scale * 0.5)
			FighterScene.tween(label, 0.06, { Rotation = 180, Size = sword.size }, Enum.EasingStyle.Back)
			FighterScene.tween(
				label,
				PLANT_TIME - TURN_TIME,
				{ Position = plant },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			plantedSword = label
		end)
	end
	FighterScene.pop(holder, "Plant", pieces.glint, plant, PLANT_TIME, { from = 0.6, to = 1.4, time = 0.3, zIndex = 4 })
	lay(ground, "Seam", pieces.seam, plant, PLANT_TIME, closeAt + 0.2, 0.8, SEAM_FLAT, 0.1)

	-- Under each enemy, front to back: the seam reaches it, its ring lights and its rank rises.
	for rank, index in order do
		local spot = scene.targets[index]
		local hitAt = FIRST_HIT + (rank - 1) * HIT_GAP
		local finisher = rank == count
		local riseAt = hitAt - RANK_LEAD
		local sinkAt = closeAt + (count - rank) * 0.05
		lay(ground, "Seam", pieces.seam, spot.feet, riseAt - 0.04, closeAt + 0.2, 1, SEAM_FLAT, 0.1)
		local ring = pieces.footRing
		if ring then
			FighterScene.after(ground, riseAt, function()
				local label = FighterScene.image("FootRing", ring, 2, ground)
				label.Position = onSpot(spot, Vector2.new(0, 0.02))
				label.ImageTransparency = 0.05
				label.Size = UDim2.fromScale(ring.size.X.Scale * 0.2, ring.size.Y.Scale * 0.2)
				FighterScene.tween(label, RANK_LEAD, { Size = ring.size }, Enum.EasingStyle.Back)
				if finisher then
					FighterScene.tweenLater(RANK_LEAD, label, 0.12, {
						Size = UDim2.fromScale(ring.size.X.Scale * FLARE_RING, ring.size.Y.Scale * FLARE_RING),
					}, Enum.EasingStyle.Back)
				end
				FighterScene.tweenLater(sinkAt - riseAt, label, 0.25, { ImageTransparency = 1 })
				SceneClock.delay(sinkAt - riseAt + 0.25, label.Destroy, label)
			end)
		end
		FighterScene.rise(
			ground,
			"Rank",
			if finisher then pieces.highRank or pieces.rank else pieces.rank,
			onSpot(spot, Vector2.new(0.08, 0)),
			riseAt,
			{ rise = RANK_LEAD, hold = sinkAt - hitAt, sink = 0.22 },
			3
		)
		FighterScene.after(holder, hitAt, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if finisher then
				scene.impact(spot.center)
				FighterScene.landAll(scene)
			end
		end)
		local size = if finisher then FINISH_FLASH else 1
		FighterScene.pop(holder, "Breach", pieces.flash, onSpot(spot, Vector2.new(0, 0.22)), hitAt, {
			from = size * 0.4,
			to = size,
			time = 0.3,
			zIndex = 4,
		})
	end

	-- The light gutters: the sword folds into a glint at the last ring, and a last gleam at her palm.
	FighterScene.after(ground, closeAt + 0.1, function()
		local label = plantedSword
		if label and label.Parent then
			FighterScene.tween(label, 0.18, {
				Size = UDim2.fromScale(0, label.Size.Y.Scale * 0.6),
				ImageTransparency = 1,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			SceneClock.delay(0.18, label.Destroy, label)
		end
	end)
	local last = scene.targets[order[count]]
	FighterScene.pop(holder, "Fold", pieces.glint, onSpot(last, Vector2.new(0, 0.05)), closeAt + 0.25, {
		from = 1.2,
		to = 0.3,
		time = 0.25,
		zIndex = 4,
	})
	FighterScene.pop(holder, "Gleam", pieces.glint, palm - up, closeAt + 0.36, {
		from = 0.4,
		to = 0.9,
		time = 0.2,
		zIndex = 5,
	})
end

return BladeField
