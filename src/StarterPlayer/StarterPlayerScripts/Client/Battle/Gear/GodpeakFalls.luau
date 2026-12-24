--!strict
-- Godpeak Cleaver: Godpeak Falls (GEAR_PLAN.md, "The Mythic abilities"; built by Claude, Act 2
-- 2026-12-24). The cleaver chops at the enemy line and snow blows across the whole screen. Out of it
-- the crystal peak of a mountain drops on the line tip first (KRAAAG!, the hits) and shatters: a
-- cluster of crystal where it struck, shards flying off, and ice closing over every enemy (the
-- Freeze). It lands early, since the Freeze is short and starts the moment the ability fires.
-- Pieces: the cleaver's own picture; Mpaku's peak and snow, drawn for this
-- (tools/gear/draw_pieces.py), and his ground burst; Snow Tempest's crystals, burst and shard.

local FighterScene = require(script.Parent.Parent.FighterScene)
local PetScene = require(script.Parent.Parent.Pets.PetScene)
local GearScene = require(script.Parent.GearScene)

type Scene = GearScene.Scene

-- The peak drops from FALL_FROM and strikes at LAND_AT; the ice holds for ICE_TIME.
local FALL_FROM = 0.04
local LAND_AT = 0.32
local ICE_TIME = 0.9
local FALLS = 1
local FREEZE = 2
-- Over the wearer's shoulder, in its widths across and heights up.
local RAISED = Vector2.new(0.3, 1.05)
local CLEAVER_HEIGHT = 0.7
-- The gusts: how high each blows (canvas heights), when it starts and how long it takes to cross.
local GUSTS = {
	{ y = 0.3, at = 0, time = 0.62 },
	{ y = 0.52, at = 0.06, time = 0.5 },
	{ y = 0.68, at = 0.16, time = 0.6 },
	{ y = 0.42, at = 0.34, time = 0.55 },
	{ y = 0.6, at = 0.46, time = 0.6 },
}
local SHARDS = 9
-- The peak's shadow is an oval in pixel steps: the width of each of its rows, back to front.
local SHADOW_ROWS = { 0.5, 0.82, 1, 0.82, 0.5 }

local GodpeakFalls = {
	borrow = {
		peak = { enemy = "MpakuBoss", piece = "peak", scale = 1.9 },
		snow = { enemy = "MpakuBoss", piece = "snow", scale = 1.7 },
		ground = { enemy = "MpakuBoss", piece = "slam", scale = 2 },
		crystal = { enemy = "SnowTempest", piece = "slam", scale = 1.35 },
		burst = { enemy = "SnowTempest", piece = "fan", scale = 2 },
		shard = { enemy = "SnowTempest", piece = "effect", scale = 0.75 },
		ice = { enemy = "SnowTempest", piece = "slam" },
	},
	word = "KRAAAG!",
	color = Color3.fromRGB(136, 208, 255),
}

function GodpeakFalls.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "GodpeakFalls", 2.2)
	local ground = FighterScene.holder(scene.groundLayer, "GodpeakFallsGround", 2.2)
	local contacts = GearScene.contacts(scene, FALLS)
	local function raised(): UDim2
		return FighterScene.on(scene.hero, RAISED)
	end
	-- Where the tip strikes: the ground in the middle of the line.
	local function foot(): UDim2
		local middle = GearScene.middleOf(scene, contacts)
		local y = 0
		for _, contact in contacts do
			y += contact.spot.feet.Y.Scale
		end
		return UDim2.fromScale(middle.X.Scale, if #contacts > 0 then y / #contacts else scene.hero.feet.Y.Scale)
	end

	-- The chop, and the snow.
	scene.attackPose(0.35)
	GearScene.popIcon(holder, scene, raised, CLEAVER_HEIGHT, 0, LAND_AT + 0.15, { from = 0.5, zIndex = 7 })
	local pale = FighterScene.shade(ground, Color3.fromRGB(206, 230, 255))
	FighterScene.tween(pale, 0.15, { BackgroundTransparency = 0.62 })
	FighterScene.tweenLater(0.75, pale, 0.4, { BackgroundTransparency = 1 })
	local snow = pieces.snow
	if snow then
		for index, gust in GUSTS do
			FighterScene.after(holder, gust.at, function()
				local label = FighterScene.image("Snow", snow, if index % 2 == 0 then 4 else 9, holder)
				label.Position = UDim2.fromScale(-0.25, gust.y)
				label.ImageTransparency = 0.15
				FighterScene.tween(
					label,
					gust.time,
					{ Position = UDim2.fromScale(1.25, gust.y + 0.05) },
					Enum.EasingStyle.Linear
				)
				task.delay(gust.time, label.Destroy, label)
			end)
		end
	end

	-- The peak: its shadow spreads on the ground, it drops, and breaks.
	local peak = pieces.peak
	if peak then
		local shadow = Instance.new("Frame")
		shadow.Name = "Shadow"
		shadow.AnchorPoint = Vector2.new(0.5, 0.5)
		shadow.BackgroundTransparency = 1
		shadow.Position = foot()
		shadow.Size = UDim2.fromScale(0.02, 0.01)
		shadow.ZIndex = 3
		shadow.Parent = ground
		for index, width in SHADOW_ROWS do
			local row = Instance.new("Frame")
			row.Name = "Row"
			row.AnchorPoint = Vector2.new(0.5, 0)
			row.BackgroundColor3 = Color3.fromRGB(12, 22, 44)
			row.BackgroundTransparency = 0.45
			row.BorderSizePixel = 0
			row.Position = UDim2.fromScale(0.5, (index - 1) / #SHADOW_ROWS)
			row.Size = UDim2.fromScale(width, 1 / #SHADOW_ROWS)
			row.Parent = shadow
		end
		FighterScene.tween(shadow, LAND_AT, { Size = UDim2.fromScale(peak.size.X.Scale, 0.05) })
		task.delay(LAND_AT + 0.05, shadow.Destroy, shadow)

		FighterScene.after(holder, FALL_FROM, function()
			local label = FighterScene.image("Peak", peak, 6, holder)
			label.AnchorPoint = Vector2.new(0.5, 1)
			local fall = LAND_AT - FALL_FROM
			PetScene.every(label, fall, function(t: number)
				local share = t / fall
				local at = foot()
				-- From just above the screen, faster and faster.
				label.Position = UDim2.fromScale(at.X.Scale, at.Y.Scale * share * share)
			end)
			FighterScene.tweenLater(fall, label, 0.14, { ImageTransparency = 1 })
			task.delay(fall + 0.14, label.Destroy, label)
		end)
	end
	FighterScene.after(holder, LAND_AT, function()
		local at = foot()
		scene.word(at - UDim2.fromScale(0, 0.42))
		FighterScene.pop(ground, "Ground", pieces.ground, at + UDim2.fromScale(0, 0.03), 0, {
			from = 0.5,
			to = 1,
			time = 0.5,
			anchor = Vector2.new(0.5, 1),
			zIndex = 2,
		})
		FighterScene.pop(holder, "Crystal", pieces.crystal, at + UDim2.fromScale(0, 0.02), 0, {
			from = 0.6,
			to = 1,
			time = 0.5,
			anchor = Vector2.new(0.5, 1),
			zIndex = 5,
		})
		FighterScene.pop(holder, "Burst", pieces.burst, at - UDim2.fromScale(0, 0.12), 0, {
			from = 0.3,
			to = 1.1,
			time = 0.32,
			zIndex = 8,
		})
		-- Shards fly off to both sides.
		for index = 1, SHARDS do
			local side = (index - (SHARDS + 1) / 2) / ((SHARDS - 1) / 2)
			FighterScene.arc(
				holder,
				"Shard",
				pieces.shard,
				at - UDim2.fromScale(0, 0.15),
				at + UDim2.fromScale(side * 0.19, 0.01),
				0.12 + 0.05 * (index % 3),
				0.42 + 0.04 * (index % 2),
				0,
				side * 420
			)
		end
	end)

	-- Ice closes over each enemy, from the middle out.
	local ice = pieces.ice
	for index, at in PetScene.byDistance(contacts, foot(), LAND_AT, LAND_AT + 0.08) do
		local contact = contacts[index]
		local spot = contact.spot
		if ice then
			PetScene.popOn(holder, "Ice", PetScene.scaled(ice, spot.width * 1.15 / ice.size.X.Scale), function()
				return spot.feet + UDim2.fromScale(0, 0.012)
			end, at + 0.03, { from = 0.3, to = 1, time = ICE_TIME, anchor = Vector2.new(0.5, 1), zIndex = 7 })
		end
		task.delay(at, function()
			contact.land()
			GearScene.landOn(scene, FREEZE, contact.id)
		end)
	end
end

return GodpeakFalls
