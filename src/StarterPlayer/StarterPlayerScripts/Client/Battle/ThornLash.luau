--!strict
-- Trunk King's Thorn Lash, the whip combo: he flings his vine arm out (his ultimate pose) and a
-- whip of vine cracks across the screen from his spiked fist to the enemy at the back. It lashes
-- that enemy three times, from above, from below and then a huge crescent, wood chips flying off
-- each one; the hit lands on the last (a battle with several hits lands one on each lash). Thorn
-- spikes burst up under it and hold it while it's stunned, a crater opens at its feet, dust puffs
-- out and leaves drift down. He stays in his place. Pieces: vine, streaks, lash, sweep, crescent,
-- burst, chip, splinter, crater, ring, spikes, dust, leaf, leafSmall.

local TweenService = game:GetService("TweenService")

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene

-- The spiked fist at the end of his outstretched arm in his ultimate pose, from his feet, in his
-- widths across and his heights up.
local FIST = Vector2.new(1.55, 0.5)
-- The whip reaches the enemy this long after it starts; its vine is made of pieces this share of
-- their width apart, waving this far (canvas heights) off the straight line.
local EXTEND_TIME = 0.18
local VINE_SPACING = 0.7
local VINE_WAVE = 0.012
-- The three lashes, from the start.
local LASHES = { EXTEND_TIME, EXTEND_TIME + 0.22, EXTEND_TIME + 0.44 }
local SPIKE_TIMES = { rise = 0.08, hold = 1.3, sink = 0.25 }
local LEAVES = 6
local LEAF_FALL = 0.18
local LEAF_TIME = 1.2
local POSE_TIME = 1

local ThornLash = {}

-- Wood chips flying off a lash.
local function chips(holder: Frame, scene: Scene, at: UDim2, delay: number, random: Random)
	for chip = 1, 3 do
		local piece = if chip == 2 then scene.pieces.splinter else scene.pieces.chip
		local away = UDim2.fromScale(random:NextNumber(0.02, 0.09), random:NextNumber(-0.02, 0.06))
		FighterScene.arc(
			holder,
			"Chip",
			piece,
			at,
			at + away,
			random:NextNumber(0.05, 0.1),
			random:NextNumber(0.35, 0.5),
			delay,
			random:NextNumber(-360, 360)
		)
	end
end

function ThornLash.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ThornLash", 2.6)
	local ground = FighterScene.holder(scene.groundLayer, "ThornLashGround", 2.6)
	scene.holdPose(POSE_TIME)
	local random = Random.new()
	local target = scene.targets[1]
	local center = target.center
	local fist = scene.onHero(FIST)
	local last = LASHES[#LASHES]

	-- The vine whips out from his fist to the enemy, piece by piece, and pulls back after the last
	-- lash.
	local vine = pieces.vine
	if vine then
		local length = FighterScene.length(holder, fist, center)
		local count = math.max(1, math.ceil(length / (vine.size.X.Scale * VINE_SPACING)))
		local angle = FighterScene.angle(holder, fist, center)
		for index = 1, count do
			local share = (index - 0.5) / count
			local wave = math.sin(index * 1.7) * VINE_WAVE
			local position = FighterScene.lerp(fist, center, share) + UDim2.fromScale(0, wave)
			FighterScene.after(holder, EXTEND_TIME * share, function()
				local part = FighterScene.image("Vine", vine, 2, holder)
				part.Position = position
				part.Rotation = angle + math.sin(index * 2.3) * 8
				FighterScene.grow(part, 0.6, 1, 0.06)
				-- Back from the enemy to his fist.
				FighterScene.fade(part, 0.08, last + 0.12 + (1 - share) * 0.15 - EXTEND_TIME * share)
			end)
		end
	end
	FighterScene.throw(holder, "Streaks", pieces.streaks, fist, center, EXTEND_TIME, 0, function() end)

	-- The three lashes.
	local hits = FighterScene.hitsOn(scene, 1)
	local lashes = {
		{ piece = pieces.lash, rotation = -25, from = 0.5, to = 1.15 },
		{ piece = pieces.sweep, rotation = 15, from = 0.5, to = 1.15 },
		{ piece = pieces.crescent, rotation = 0, from = 0.4, to = 1.3 },
	}
	for number, lash in lashes do
		local time = LASHES[number]
		FighterScene.pop(
			holder,
			"Lash",
			lash.piece,
			center,
			time,
			{ from = lash.from, to = lash.to, time = 0.3, rotation = lash.rotation, zIndex = 4 }
		)
		chips(holder, scene, center, time, random)
		FighterScene.after(holder, time, function()
			-- One hit on each lash, the rest on the last.
			local upTo = if number == #lashes then #hits else math.min(number, #hits - 1)
			for index = 1, upTo do
				hits[index].land()
			end
		end)
	end
	FighterScene.pop(holder, "Burst", pieces.burst, center, last, { from = 0.3, to = 1.2, time = 0.45, zIndex = 5 })
	FighterScene.after(holder, last, function()
		scene.impact(center)
	end)

	-- The thorns burst up under it and hold it.
	local feet = target.feet + UDim2.fromScale(0, 0.005)
	FighterScene.pop(ground, "Crater", pieces.crater, feet, last, { from = 0.3, to = 1.1, time = 1.2, zIndex = 1 })
	FighterScene.pop(ground, "Ring", pieces.ring, feet, last, { from = 0.3, to = 1.5, time = 0.5, zIndex = 2 })
	FighterScene.rise(holder, "Spikes", pieces.spikes, feet, last + 0.04, SPIKE_TIMES, 3)
	for _, side in { -1, 1 } do
		FighterScene.pop(
			holder,
			"Dust",
			pieces.dust,
			feet + UDim2.fromScale(side * target.width * 0.5, 0),
			last + 0.06,
			{ from = 0.4, to = 1.2, time = 0.6, anchor = Vector2.new(0.5, 1), zIndex = 5 }
		)
	end

	-- Leaves drift down around it, swaying.
	for leaf = 1, LEAVES do
		local piece = if leaf % 2 == 0 then pieces.leafSmall else pieces.leaf
		if piece then
			local start = center + UDim2.fromScale(random:NextNumber(-0.06, 0.06), -random:NextNumber(0.08, 0.16))
			FighterScene.after(holder, last + random:NextNumber(0, 0.4), function()
				local frame = Instance.new("Frame")
				frame.Name = "Leaf"
				frame.BackgroundTransparency = 1
				frame.AnchorPoint = Vector2.new(0.5, 0.5)
				frame.Size = piece.size
				frame.Position = start
				frame.ZIndex = 5
				frame.Parent = holder
				local art = FighterScene.image("Art", piece, 5, frame)
				art.Position = UDim2.fromScale(0.5, 0.5)
				art.Size = UDim2.fromScale(1, 1)
				FighterScene.tween(
					frame,
					LEAF_TIME,
					{ Position = start + UDim2.fromScale(0, LEAF_FALL) },
					Enum.EasingStyle.Linear
				)
				-- Swaying side to side, tilting as it goes.
				local sway =
					SceneClock.tweenInfo(LEAF_TIME / 4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true)
				local side = if random:NextNumber() < 0.5 then -1 else 1
				TweenService
					:Create(art, sway, { Position = UDim2.fromScale(0.5 + side * 1.5, 0.5), Rotation = side * 40 })
					:Play()
				FighterScene.fade(art, LEAF_TIME * 0.4, LEAF_TIME * 0.6)
				SceneClock.delay(LEAF_TIME, frame.Destroy, frame)
			end)
		end
	end
end

return ThornLash
