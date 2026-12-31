--!strict
-- Mind Professor's Mind Lock (designed by Codex, batch 8): eyes shut, fingers at his temples, he
-- tunes in: glints pulse at his fingertips and slide together over his eyes while a dim ellipse
-- behind his head tips upright. It opens into a broad violet wave, three arcs one behind the other,
-- that spreads as it crosses to the enemies. As its leading edge passes through each enemy's
-- forehead, front to back, that enemy is hit and stunned: a jagged thought wave shows at its head
-- and goes flat, and a glowing brain rises out of it and stays over its head while it's held
-- (FighterView.setStunned). The first contact blooms violet behind the head (the impact). Then the
-- arcs peel upward and fade, and the glints go back into his fingertips.
-- Pieces: glint, ellipse, innerArc, middleArc, crest, waveform, bloom, brain (the brain is drawn
-- by BattleView).

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SkinLooks = require(script.Parent.SkinLooks)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- His fingertips and head middle in his ultimate pose (his widths across, heights up).
local TEMPLES = { Vector2.new(-0.25, 0.76), Vector2.new(0.25, 0.76) }
local HEAD = Vector2.new(0, 0.88)
-- The wave leaves his head at RELEASE_TIME; its leading edge passes through the first forehead at
-- FIRST_HIT and each next one HIT_GAP later. The two arcs behind it trail by these times.
local RELEASE_TIME = 0.38
local FIRST_HIT = 0.7
local HIT_GAP = 0.11
local TRAILS = { 0.14, 0.28 }
-- An enemy's forehead (its heights up), and how far past the last enemy the wave runs on (hero
-- heights) before the arcs peel up this far and fade.
local FOREHEAD = 0.8
local RUN_ON = 0.3
local PEEL = 0.35
-- The leading arc is its full size at the first contact, shrinking to this of it by the sixth.
local LAST_CREST = 1.1 / 1.6
-- The ellipse turns upright this far (degrees).
local UPRIGHT = -55

local MindLock = {}

local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

-- One arc of the wave, over the fighters so it shows on the enemies: from his head through each forehead (its front edge on them at `times`), on
-- past the last, then up and away. It's `start` of its size at his head, `sizes[k]` at points[k].
local function sendArc(
	layer: Frame,
	name: string,
	piece: Piece?,
	points: { UDim2 },
	times: { number },
	sizes: { number },
	start: number,
	peelAt: number,
	height: number,
	transparency: number
)
	if piece == nil then
		return
	end
	local function sized(scale: number): UDim2
		return UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
	end
	FighterScene.after(layer, times[1], function()
		local label = FighterScene.image(name, piece, 2, layer)
		label.AnchorPoint = Vector2.new(1, 0.5)
		label.Position = points[1]
		label.Size = sized(start)
		label.ImageTransparency = transparency
		for leg = 1, #points - 1 do
			SceneClock.delay(times[leg] - times[1], function()
				if label.Parent then
					FighterScene.tween(
						label,
						times[leg + 1] - times[leg],
						{ Position = points[leg + 1], Size = sized(sizes[leg + 1]) },
						if leg == 1 then Enum.EasingStyle.Quad else Enum.EasingStyle.Linear
					)
				end
			end)
		end
		local last = points[#points]
		FighterScene.tweenLater(peelAt - times[1], label, 0.2, {
			Position = last - UDim2.fromScale(0, PEEL * height),
			ImageTransparency = 1,
		})
		SceneClock.delay(peelAt - times[1] + 0.2, label.Destroy, label)
	end)
end

function MindLock.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local head = scene.onHero(SkinLooks.point(scene, "head", HEAD))
	local temples = {
		scene.onHero(SkinLooks.point(scene, "backTemple", TEMPLES[1])),
		scene.onHero(SkinLooks.point(scene, "frontTemple", TEMPLES[2])),
	}

	local order = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local count = #order
	local lastHit = FIRST_HIT + math.max(0, count - 1) * HIT_GAP
	local peelAt = lastHit + 0.06
	local backAt = math.max(1.49, peelAt + 0.24 + TRAILS[2])
	local doneTime = backAt + 0.29
	local holder = FighterScene.holder(scene.effectLayer, "MindLock", doneTime + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "MindLockWave", doneTime + 0.3)
	scene.holdPose(doneTime)

	-- Tuning in: two pulses at his fingertips, the glints sliding together over his eyes, the
	-- ellipse behind his head tipping upright.
	for _, temple in temples do
		for _, at in { 0.08, 0.23 } do
			FighterScene.pop(holder, "Pulse", pieces.glint, temple, at, { from = 0.4, to = 1, time = 0.14, zIndex = 5 })
		end
	end
	local glint = pieces.glint
	if glint then
		for _, temple in temples do
			FighterScene.after(holder, 0.23, function()
				local label = FighterScene.image("Glint", glint, 5, holder)
				label.Position = temple
				label.Size = UDim2.fromScale(glint.size.X.Scale * 0.8, glint.size.Y.Scale * 0.8)
				FighterScene.tween(label, 0.15, { Position = head }, Enum.EasingStyle.Sine)
				FighterScene.tweenLater(0.13, label, 0.04, { ImageTransparency = 1 })
				SceneClock.delay(0.17, label.Destroy, label)
			end)
		end
	end
	local ellipse = pieces.ellipse
	if ellipse then
		FighterScene.after(ground, 0.05, function()
			local label = FighterScene.image("Ellipse", ellipse, 1, ground)
			label.Position = head
			label.ImageTransparency = 0.6
			FighterScene.tween(
				label,
				RELEASE_TIME - 0.05,
				{ Rotation = UPRIGHT, ImageTransparency = 0.1 },
				Enum.EasingStyle.Sine
			)
			FighterScene.tweenLater(RELEASE_TIME - 0.05, label, 0.12, {
				Size = UDim2.fromScale(ellipse.size.X.Scale * 1.5, ellipse.size.Y.Scale * 1.5),
				ImageTransparency = 1,
			})
			SceneClock.delay(RELEASE_TIME + 0.07, label.Destroy, label)
		end)
	end
	-- The glints go back into his fingertips at the end.
	if glint then
		for _, temple in temples do
			FighterScene.after(holder, backAt, function()
				local label = FighterScene.image("Back", glint, 5, holder)
				label.Position = head
				label.ImageTransparency = 0.4
				label.Size = UDim2.fromScale(glint.size.X.Scale * 0.7, glint.size.Y.Scale * 0.7)
				FighterScene.tween(label, 0.2, { Position = temple }, Enum.EasingStyle.Sine)
				FighterScene.tweenLater(0.2, label, 0.09, { Size = UDim2.fromScale(0, 0) })
				SceneClock.delay(0.29, label.Destroy, label)
			end)
		end
	end
	if count == 0 then
		return
	end

	-- The wave: three arcs on one path, the leading one through each forehead on its hit.
	local points = { head }
	local times = { RELEASE_TIME }
	local sizes = { 1 }
	for rank, index in order do
		table.insert(points, onSpot(scene.targets[index], Vector2.new(0, FOREHEAD)))
		table.insert(times, FIRST_HIT + (rank - 1) * HIT_GAP)
		table.insert(sizes, 1 + (LAST_CREST - 1) * math.min(rank - 1, 5) / 5)
	end
	local last = scene.targets[order[count]]
	table.insert(points, onSpot(last, Vector2.new(0, FOREHEAD)) + UDim2.fromScale(RUN_ON * height / ASPECT, 0))
	table.insert(times, peelAt)
	table.insert(sizes, sizes[#sizes])
	sendArc(holder, "Crest", pieces.crest, points, times, sizes, 0.35, peelAt, height, 0.05)
	for k, name in { "middleArc", "innerArc" } do
		local trailed = {}
		for i, t in times do
			trailed[i] = t + TRAILS[k]
		end
		sendArc(holder, name, pieces[name], points, trailed, sizes, 0.35, peelAt + TRAILS[k], height, 0.25 + 0.15 * k)
	end

	-- Each contact: the hit and stun, and the thought wave at its head going flat.
	for rank, index in order do
		local spot = scene.targets[index]
		local hitAt = FIRST_HIT + (rank - 1) * HIT_GAP
		local forehead = onSpot(spot, Vector2.new(0, FOREHEAD))
		FighterScene.after(holder, hitAt, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if rank == 1 then
				scene.impact(forehead)
			end
			if rank == count then
				FighterScene.landAll(scene)
			end
		end)
		local waveform = pieces.waveform
		if waveform then
			FighterScene.after(holder, hitAt, function()
				local label = FighterScene.image("Thought", waveform, 4, holder)
				label.Position = forehead
				label.ScaleType = Enum.ScaleType.Stretch
				label.ImageTransparency = 0.05
				FighterScene.tweenLater(0.04, label, 0.08, {
					Size = UDim2.fromScale(waveform.size.X.Scale, waveform.size.Y.Scale * 0.04 / 0.32),
				}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				FighterScene.tweenLater(0.12, label, 0.08, { ImageTransparency = 1 })
				SceneClock.delay(0.2, label.Destroy, label)
			end)
		end
		if rank == 1 then
			FighterScene.pop(
				ground,
				"Bloom",
				pieces.bloom,
				forehead,
				hitAt,
				{ from = 0.3, to = 1, time = 0.45, zIndex = 1 }
			)
		end
	end
end

return MindLock
